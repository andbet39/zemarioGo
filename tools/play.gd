extends RouteBot
## Gioca da solo il giro intero, dai tasti: nuova partita, spada, martello, Re, cuore, Passo, finale.
## Stampa tempo, vita e morti di ogni stanza. Serve a sapere che si può finire e quanto è duro.

const SWORD_REACH := 2.0
const TRIP := [
	["radura", "avanti", [59, 0]],
	["bosco", "Radura-D1", [38, -8]],
	["d1", "avanti", [55, 0]],
	["d2", "avanti", [43, 0]],
	["d3", "", [33, 0]],
	["bosco", "cuore", null],
	["bosco", "cuore ritorno", null],
	["bosco", "Radura-Passo", [55, 0]],
	["passo", "avanti", [39, 0]],
]

var _swing_wait := 0
var _hold := 0
var _last := 0
var _frames := 0
var _long := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.save_path = "user://play_%d.json" % OS.get_process_id()
	early = 0.6
	await RoomManager.start_new_game()
	var deaths := 0
	for stage: Array in TRIP:
		var tries := 0
		while tries < 8:
			tries += 1
			var start := GameState.play_time
			var from := RoomManager.current_room
			var stuck := await _stage(stage)
			release()
			await _settle()
			print("%-7s %-14s %5.1f s  vita %d/%d  morti %d  %s" % [stage[0], stage[1], GameState.play_time - start, _points(), GameState.max_points(), GameState.deaths, stuck])
			if Time.get_ticks_msec() > 80000:
				get_tree().quit()
				return
			if stuck == "" and GameState.deaths == deaths:
				break
			deaths = GameState.deaths
			if RoomManager.current_room != from and not await _back_to(stage[0]):
				break
	for i in 400:
		await get_tree().physics_frame
		if RoomManager.screen is Ending:
			break
	print("Fotogrammi: %d, lunghi %d" % [_frames, _long])
	print("FINALE: %s  tempo %s  morti %d  notte %s" % [RoomManager.screen is Ending, Ending.clock(GameState.play_time), GameState.deaths, RoomManager.screen is Ending and (RoomManager.screen as Ending).night_falls])
	DirAccess.remove_absolute(GameState.save_path)
	Sound.silence()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()


## Con la finestra aperta segnala i fotogrammi oltre 16,7 ms e dove accadono.
func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var now := Time.get_ticks_usec()
	var spent := (now - _last) / 1000.0
	_last = now
	_frames += 1
	if spent > 16.7 and _frames > 3 and RoomManager.hero != null:
		_long += 1
		var at := RoomManager.hero.position
		print("lungo %.0f ms in %s a (%.0f, %.0f)%s" % [spent, RoomManager.current_room.name if RoomManager.current_room != null else "-", at.x, at.y, " durante il cambio" if RoomManager.transitioning else ""])


func _points() -> int:
	return RoomManager.hero.health.points if RoomManager.hero != null else 0


func _settle() -> void:
	for i in 400:
		await get_tree().physics_frame
		if not RoomManager.transitioning and (RoomManager.hero == null or RoomManager.hero.is_alive()):
			return


## Dopo una morte si riparte dal fuoco: torna alla stanza dove si era.
func _back_to(room: String) -> bool:
	var here := RoomManager.current_room.scene_file_path.get_file().get_basename()
	if here == room:
		return true
	var path := {"d3": {"d2": [43, 0]}, "passo": {"bosco": [55, 0], "d2": [43, 0]}, "d1": {"bosco": [38, -8]}, "d2": {"d1": [55, 0], "bosco": [38, -8]}}
	if not path.has(room) or not path[room].has(here):
		return false
	var goal: Array = path[room][here]
	await _reach(func() -> Vector2: return Vector2(goal[0], goal[1]))
	release()
	await _settle()
	return RoomManager.current_room.scene_file_path.get_file().get_basename() == room


func _stage(stage: Array) -> String:
	var legs: Array = []
	for route: Dictionary in routes(stage[0]):
		if route.name == stage[1]:
			legs = route.to.duplicate()
	if stage[2] != null:
		if not legs.is_empty() and legs.back()[0] > stage[2][0] - 3:
			legs.pop_back()
		legs.append(stage[2])
	var room := RoomManager.current_room
	for leg: Array in legs:
		if RoomManager.current_room != room:
			break
		if not await _reach(func() -> Vector2: return Vector2(leg[0], leg[1])):
			var at := RoomManager.hero.position
			return "fermo a (%.1f, %.1f) verso %s" % [at.x, at.y, leg]
	return ""


func _fight() -> bool:
	var hero := RoomManager.hero
	_swing_wait -= 1
	var king := RoomManager.current_room.get_node_or_null("Actors/Re") as Boss
	if king != null and king.active and Engine.get_physics_frames() % 180 == 0:
		print("        Re: vita %d fase %d, eroe %d" % [king.health.points, king.phase, hero.health.points])
	for action in ["sword", "hammer"]:
		if _swing_wait < 20:
			Input.action_release(action)
	var foe: Node3D = null
	var reach := 7.0
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var gap := enemy.global_position - hero.global_position
		if enemy.is_alive() and absf(gap.y) < 2.6 and absf(gap.x) < reach and absf(enemy.global_position.z) < 0.5:
			foe = enemy
			reach = absf(gap.x)
	if foe is Boss and (foe as Boss).shield_up and hero.health.points < 6:
		for heart: HeartDrop in RoomManager.current_room.find_children("*", "HeartDrop", true, false):
			if absf(heart.position.x - hero.position.x) > 0.4:
				_move(signf(heart.position.x - hero.position.x))
				return true
	for rock: BreakableRock in RoomManager.current_room.find_children("*", "BreakableRock", true, false):
		var gap := rock.global_position + Vector3(1, -rock.cells.y * 2.0, 0) - hero.global_position
		if absf(gap.x) < 3.2 and absf(gap.y) < 1.0 and foe == null:
			foe = rock
			reach = absf(gap.x) - 0.9
	# Il Re dorme finché non ci si avvicina: aspettarlo fermi nell'arena.
	if RoomManager.current_room.has_node("Actors/Re") and hero.position.x > 14.0 and foe == null and not GameState.has_flag("boss"):
		_move(-1.0)
		return true
	if foe == null:
		return false
	var side := signf(foe.global_position.x - hero.global_position.x)
	if foe is BreakableRock:
		side = signf(foe.global_position.x + 1.0 - hero.global_position.x)
	var wave := _threat() or king != null and king._slamming and king._attack_time > Boss.SLAM_IMPACT - 0.12 and reach < 6.0
	for stone: FallingStone in RoomManager.current_room.find_children("*", "FallingStone", true, false):
		if absf(stone.position.x - hero.position.x) < 1.5:
			_move(signf(hero.position.x - stone.position.x + 0.01))
			return true
	if wave and hero.is_on_floor():
		Input.action_press("jump")
		_hold = 12
	_hold -= 1
	if _hold == 0:
		Input.action_release("jump")
	var shielded := foe is BreakableRock or foe is Armored and (foe as Armored).shield_up
	if shielded and not hero.has_hammer:
		return false
	if foe is Armored and (foe as Armored).is_attacking() and shielded and reach < 4.5:
		# Con le spalle al cancello si scavalca il nemico.
		if hero.is_on_wall() and hero.is_on_floor():
			Input.action_press("jump")
			_hold = 22
		_move(side if _hold > 0 and hero.position.y > 0.6 or hero.is_on_wall() else -side)
		return true
	if reach > SWORD_REACH:
		# Fra noi c'è un vuoto o un gradino: si passa saltando come sempre.
		var step := Vector3(side * 1.4, 0.0, 0.0)
		if not hero.is_on_floor() or not _hit(hero.position + step + Vector3.UP * 0.3, Vector3.DOWN * 1.3) or _hit(hero.position + Vector3.UP * 0.3, step):
			return false
		_move(side)
		return true
	if hero.facing != int(side):
		_move(side)
		return true
	_move(0.0)
	if _swing_wait <= 0:
		Input.action_press("hammer" if shielded else "sword")
		_swing_wait = 24
	return true


## Un'onda, un sasso o un globo in arrivo.
func _threat() -> bool:
	var hero := RoomManager.hero
	for node in RoomManager.current_room.find_children("*", "Area3D", true, false):
		if node is Shockwave or node is SoulOrb:
			var gap: Vector3 = node.global_position - hero.global_position
			if absf(gap.x) < 3.0 and absf(gap.y) < 2.0:
				return true
	return false


func _move(side: float) -> void:
	for data: Array in [["move_left", side < 0.0], ["move_right", side > 0.0]]:
		if data[1]:
			Input.action_press(data[0])
		else:
			Input.action_release(data[0])
