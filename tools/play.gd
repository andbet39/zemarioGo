extends RouteBot
## Gioca da solo il giro intero, dai tasti: nuova partita, spada, martello, Re, cuore, Passo, finale.
## Poi il faro: fiamma, raffiche, guardiano e lume. Stampa tempo, vita e morti di ogni stanza.
## Serve a sapere che si può finire e quanto è duro. Con "faro" gioca solo la missione, da una partita finita;
## con "citta" la città, dal faro acceso alla prima ora: conosce già la strada, e combatte solo il Campanaro.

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

const COAST := "faro_scogliera"
const STAIR := "faro_scala"
const LANTERN := "faro_lanterna"

var _swing_wait := 0
var _hold := 0
var _last := 0
var _frames := 0
var _long := 0
var _lost := 0
## Secondi passati in ogni stanza della città.
var _spent := {}


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.save_path = "user://play_%d.json" % OS.get_process_id()
	early = 0.6
	if "faro" in OS.get_cmdline_user_args():
		for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss", "notte"]:
			GameState.set_flag(id)
		await _lighthouse()
		await _finish()
		return
	if "citta" in OS.get_cmdline_user_args():
		await _city()
		await _finish()
		return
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
			if Time.get_ticks_msec() > ToolRunner.limit_seconds * 800.0:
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
	print("FINALE: %s  tempo %s  morti %d  notte %s" % [RoomManager.screen is Ending, Ending.clock(GameState.play_time), GameState.deaths, RoomManager.screen is Ending and (RoomManager.screen as Ending).night_falls])
	# Chi ha battuto il Re, dopo il finale trova la mappa del regno al buio.
	if RoomManager.screen is Ending and (RoomManager.screen as Ending).night_falls:
		await _lighthouse()
	await _finish()


func _finish() -> void:
	print("Fotogrammi: %d, lunghi %d" % [_frames, _long])
	DirAccess.remove_absolute(GameState.save_path)
	Sound.silence()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()


func _city() -> void:
	for id in ["sword", "hammer", "heart", "boss", "notte", "mago", "faro/acceso", "seen/cambio"]:
		GameState.set_flag(id)
	var tour := CityTour.new()
	add_child(tour)
	await tour.start("mago" if "mago" in OS.get_cmdline_user_args() else "arthur")
	var start := GameState.play_time
	_spent = {"in corso": true}
	await tour.reach_the_tower()
	var story := await tour.win_the_tower()
	_spent.erase("in corso")
	for room: String in _spent:
		print("%-16s %5.1f s  vita persa %d" % [room, _spent[room][0], _spent[room][1]])
	print("Campanaro: vita %s" % story)
	print("FINALE della città: %s  tempo %s  morti %d  %s" % [Places.state("citta") == Places.State.DONE, Ending.clock(GameState.play_time - start), GameState.deaths, ", ".join(tour.problems)])


var _points_before := 0


func _physics_process(delta: float) -> void:
	if "in corso" not in _spent or RoomManager.current_room == null or RoomManager.hero == null:
		return
	var room := RoomManager.current_room.scene_file_path.get_file().get_basename()
	if room not in _spent:
		_spent[room] = [0.0, 0]
	_spent[room][0] += delta
	_spent[room][1] += maxi(_points_before - _points(), 0)
	_points_before = _points()


## La missione del faro, dalla mappa del regno fino al faro acceso.
func _lighthouse() -> void:
	var start := GameState.play_time
	if RoomManager.screen is Ending:
		await _until(func() -> bool: return not RoomManager.transitioning)
		(RoomManager.screen as Ending).skip()
		(RoomManager.screen as Ending).wait_button.pressed.emit()
		await _until(func() -> bool: return RoomManager.screen is Dawn and not RoomManager.transitioning)
		(RoomManager.screen as Dawn).skip()
		await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	await RoomManager.open_realm()
	(RoomManager.screen as RealmMap).choose("faro")
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	var stuck := ""
	for stage: Array in [[COAST, "avanti", [88, 0]], [STAIR, "salita", [12, 30]], [LANTERN, "", [29, 0]]]:
		var from := GameState.play_time
		stuck = await _carry(stage[0], stage[1], stage[2])
		release()
		await _settle()
		print("%-15s %5.1f s  vita %d/%d  morti %d  fiamma persa %d  %s" % [stage[0], GameState.play_time - from, _points(), GameState.max_points(), GameState.deaths, _lost, stuck])
		if stuck != "":
			break
	if stuck == "":
		Input.action_press("hammer")
		for i in 3:
			await get_tree().physics_frame
		Input.action_release("hammer")
		for i in 900:
			await get_tree().physics_frame
			if RoomManager.screen is RealmMap:
				break
	print("FINALE del faro: %s  tempo %s  morti %d" % [Places.state("faro") == Places.State.DONE and RoomManager.screen is RealmMap, Ending.clock(GameState.play_time - start), GameState.deaths])


func _until(ready: Callable) -> void:
	for i in 900:
		if ready.call():
			return
		await get_tree().physics_frame


## Percorre una strada portando la fiamma: nei ripari aspetta che la raffica passi,
## e se la perde torna a riprenderla all'ultimo fuoco acceso.
func _carry(room_id: String, route_name: String, last: Array) -> String:
	var legs: Array = []
	for route: Dictionary in routes(room_id):
		if route.name == route_name:
			legs = route.to.duplicate()
	legs.append(last)
	var i := 0
	while i < legs.size():
		if Time.get_ticks_msec() > ToolRunner.limit_seconds * 800.0:
			return "tempo scaduto verso %s" % [legs[i]]
		if room_id not in RoomManager.current_room.scene_file_path:
			return ""
		var leg: Array = legs[i]
		if not await _reach(func() -> Vector2: return Vector2(leg[0], leg[1])):
			var at := RoomManager.hero.position
			if RoomManager.hero.is_alive():
				return "fermo a (%.1f, %.1f) verso %s" % [at.x, at.y, leg]
			await _settle()
			i = 0
			continue
		if RoomManager.transitioning or room_id not in RoomManager.current_room.scene_file_path:
			return ""
		await _wait_for_calm()
		if room_id != LANTERN and not RoomManager.hero.flame.is_lit and i > 0 and _lit_fire_behind(legs, i) >= 0:
			_lost += 1
			var back := _lit_fire_behind(legs, i)
			while i > back:
				i -= 1
				leg = legs[i]
				await _reach(func() -> Vector2: return Vector2(leg[0], leg[1]))
			release()
			for k in 50:
				await get_tree().physics_frame
			await _wait_for_calm()
		i += 1
	return ""


## La tappa più vicina, tornando indietro, con un braciere acceso; -1 se non ce n'è.
func _lit_fire_behind(legs: Array, from: int) -> int:
	for i in range(from, -1, -1):
		for fire: MissionBrazier in RoomManager.current_room.find_children("*", "MissionBrazier", true, false):
			if fire.is_burning() and fire.global_position.distance_to(Vector3(legs[i][0], legs[i][1], 0.0)) < 1.0:
				return i
	return -1


## Al riparo o accanto a un fuoco si riparte solo quando la raffica è appena finita.
func _wait_for_calm() -> void:
	var hero := RoomManager.hero
	if not hero.flame.is_lit:
		return
	for wind: WindZone in RoomManager.current_room.find_children("*", "WindZone", true, false):
		if not wind.visible or not wind.overlaps_body(hero):
			continue
		if not (wind.is_sheltered(hero.global_position) or RoomManager.near_fire()):
			return
		release()
		# Prima si pensa a chi attacca.
		for i in 900:
			if not _fight():
				break
			await get_tree().physics_frame
		release()
		while wind.phase() == &"calm":
			await get_tree().physics_frame
		while wind.phase() != &"calm":
			await get_tree().physics_frame


## Il guardiano: si schivano le braci e si colpisce solo quando si inginocchia.
func _duel(keeper: Keeper) -> bool:
	var hero := RoomManager.hero
	if not hero.control_enabled:
		return true
	if not keeper.is_alive():
		_move(0.0)
		return true
	if _threat() and hero.is_on_floor():
		Input.action_press("jump")
		_hold = 14
	_hold -= 1
	if _hold == 0:
		Input.action_release("jump")
	var gap := keeper.global_position.x - hero.global_position.x
	var side := signf(gap)
	if not keeper.is_open():
		_move(-side if absf(gap) < 3.5 else (side if absf(gap) > 6.0 else 0.0))
		return true
	if absf(gap) > SWORD_REACH - 0.2 or hero.facing != int(side):
		_move(side)
		return true
	_move(0.0)
	if _swing_wait <= 0:
		Input.action_press("sword")
		_swing_wait = 24
	return true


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
	var arena := RoomManager.current_room.get_node_or_null("Actors/Arena") as KeeperArena
	if arena != null and arena.started and arena.keeper != null and is_instance_valid(arena.keeper):
		return _duel(arena.keeper)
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
