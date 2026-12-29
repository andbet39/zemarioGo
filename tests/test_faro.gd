extends TestCase
## Le stanze del faro: ripari, bracieri, iscrizioni, massi.

const COAST := "res://rooms/faro_scogliera.tscn"
const STAIR := "res://rooms/faro_scala.tscn"
const LANTERN := "res://rooms/faro_lanterna.tscn"
const STEP := 0.5
## (periodo - raffica) * corsa * margine = (4,0 - 1,2) * 8,5 * 0,7
const LONGEST_EXPOSED := 16.7
## 15 secondi a 8,5 unità al secondo, con lo stesso margine.
const LONGEST_WAY_BACK := 89.0


func test_every_exposed_stretch_fits_in_a_calm() -> void:
	await _enter(COAST)
	for route: Dictionary in RouteBot.routes("faro_scogliera"):
		var longest := _longest_exposed(route)
		check(longest > 5.0 and longest <= LONGEST_EXPOSED, "%s: %.1f" % [route.name, longest])


func test_braziers_are_close_enough() -> void:
	await _enter(COAST)
	var way: Array[float] = []
	for fire: MissionBrazier in _all("MissionBrazier"):
		way.append(fire.position.x)
	way.sort()
	for i in way.size() - 1:
		check(way[i + 1] - way[i] <= LONGEST_WAY_BACK, "fra %.0f e %.0f" % [way[i], way[i + 1]])
	# Dall'ultimo fuoco della costa al primo della Scala.
	var left: float = (_all("RoomExit")[0] as Node3D).position.x - way[-1]
	await _enter(STAIR)
	check(left + (_node("Braciere1") as Node3D).position.x <= LONGEST_WAY_BACK, "dalla costa al primo piano")


func test_first_gust_teaches_without_hurting() -> void:
	await _enter(COAST)
	RoomManager.hero.appear(Vector3(6, 0, 0), 1)
	await frames(10)
	check(RoomManager.hero.flame.is_lit, "presa la fiamma")
	Input.action_press("move_right")
	await frames(75)
	Input.action_release("move_right")
	check(not RoomManager.hero.flame.is_lit, "spenta anche correndo")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "nessun danno")


func test_inscription_text() -> void:
	await _enter(COAST)
	eq(_all("Stele").map(func(s: Node) -> String: return s.text), ["Cent'anni ho tenuto acceso un lume sotto il sole.\nNessuno se n'è mai accorto."], "Scogliera")
	await _enter(STAIR)
	eq(_all("Stele").map(func(s: Node) -> String: return s.text), ["Un masso ferma il vento.\nToglilo, e dovrai fermarlo tu."], "Scala")
	await _enter(LANTERN)
	eq(_all("Stele").map(func(s: Node) -> String: return s.text), ["Se leggi questo, la notte è venuta.\nSpegni pure me, ma non il lume."], "Lanterna")


func test_missions_are_always_at_night() -> void:
	await _enter(COAST)
	eq(Backdrop.shown_night, 1.0, "anche senza il progresso")


func test_rock_shelters_the_whole_floor() -> void:
	await _enter(STAIR)
	for k in [1, 2, 3]:
		var fire: Node3D = _node("Braciere%d" % k)
		var wind: WindZone = _node("Vento%d" % k)
		check(wind.is_sheltered(fire.global_position), "piano %d: al riparo" % k)
		_node("Masso%d" % k).free()
		await frames(3)
		check(not wind.is_sheltered(fire.global_position), "piano %d: scoperto senza masso" % k)


func test_stairs_solvable_with_every_rock_already_broken() -> void:
	await _enter(STAIR)
	for k in [1, 2, 3]:
		_node("Masso%d" % k).free()
	await frames(3)
	for route: Dictionary in RouteBot.routes("faro_scala"):
		var longest := _longest_exposed(route)
		check(longest > 6.0 and longest <= LONGEST_EXPOSED, "%s: %.1f" % [route.name, longest])


func test_rocks_return_until_the_gate_opens() -> void:
	await _enter(STAIR)
	(_node("Masso1") as BreakableRock).take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	await frames(3)
	check(_node("Masso1") == null, "rotto")
	await _enter(COAST)
	await _enter(STAIR)
	check(_node("Masso1") != null, "rientrando torna")
	GameState.set_flag("faro/cancello")
	await _enter(COAST)
	await _enter(STAIR)
	check(_node("Masso1") == null and _node("Masso3") == null, "a cancello aperto la strada resta libera")


func test_lit_braziers_stay_when_leaving() -> void:
	await _enter(STAIR)
	(_node("Braciere2") as MissionBrazier).ignite()
	await _enter(COAST)
	await _enter(STAIR)
	eq([1, 2, 3].map(func(k: int) -> bool: return (_node("Braciere%d" % k) as MissionBrazier).is_burning()), [false, true, false], "solo il secondo")


func test_gate_needs_all_three() -> void:
	await _enter(STAIR)
	for k in [3, 1]:
		(_node("Braciere%d" % k) as MissionBrazier).ignite()
	await frames(3)
	check(not (_node("Cancello") as Gate).is_open, "due non bastano")
	(_node("Braciere2") as MissionBrazier).ignite()
	await frames(3)
	check((_node("Cancello") as Gate).is_open and GameState.has_flag("faro/cancello"), "tre sì")


## Il tratto scoperto più lungo di una strada, un passo alla volta.
func _longest_exposed(route: Dictionary) -> float:
	var longest := 0.0
	var length := 0.0
	var at := Vector2(route.from[0], route.from[1])
	for leg: Variant in route.to:
		var goal := Vector2(leg[0], leg[1])
		var steps := maxi(ceili(at.distance_to(goal) / STEP), 1)
		for i in steps:
			var here := at.lerp(goal, (i + 1.0) / steps)
			length = 0.0 if _is_safe(Vector3(here.x, here.y, 0.0)) else length + at.distance_to(goal) / steps
			longest = maxf(longest, length)
		at = goal
	return longest


func _is_safe(feet: Vector3) -> bool:
	for fire: MissionBrazier in _all("MissionBrazier"):
		if fire.global_position.distance_to(feet) < 1.0:
			return true
	for wind: WindZone in _all("WindZone"):
		var area := Rect2(wind.global_position.x - wind.size.x / 2.0, wind.global_position.y, wind.size.x, wind.size.y)
		if area.has_point(Vector2(feet.x, feet.y)):
			return wind.is_sheltered(feet)
	return true


func _enter(room: String, with_enemies := false) -> void:
	await RoomManager.go_to(room, "", true)
	if not with_enemies:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			enemy.free()
	await frames(3)


func _all(kind: String) -> Array[Node]:
	return RoomManager.current_room.find_children("*", kind, true, false)


func _node(id: String) -> Node:
	return RoomManager.current_room.find_child(id, true, false)


## Un salto vero dal bordo: il vuoto è troppo largo per chiunque. Il lume invece ci arriva.
func test_beacon_is_out_of_reach_for_a_jump() -> void:
	for flag: String in ["mago", "faro/guardiano", "faro/lanterna"]:
		GameState.set_flag(flag)
	GameState.character = "mago"
	await _enter(LANTERN)
	var hero := RoomManager.hero
	var fallen := [false]
	hero.fell.connect(func() -> void: fallen[0] = true)
	hero.appear(Vector3(22, 0, 0), 1)
	Input.action_press("move_right")
	var farthest := 0.0
	for i in 200:
		if hero.position.x > 29.6:
			Input.action_press("jump")
		farthest = maxf(farthest, hero.position.x)
		await frames(1)
		if fallen[0]:
			break
	for action: String in ["move_right", "jump"]:
		Input.action_release(action)
	check(fallen[0] and farthest < 39.6, "caduto, arrivato a %.1f" % farthest)
	check(not _beacon().is_burning(), "spento")
	check(_beacon().glass_glow() < 0.3, "la lente spenta è buia")
	await _cast_lume()
	check(_beacon().is_burning(), "acceso dal lume")
	await frames(120)
	check(_beacon().glass_glow() > 1.0, "la lente accesa brilla")


func test_yielding_frees_the_mage_and_switches() -> void:
	await _enter(LANTERN, true)
	RoomManager.hero.appear(Vector3(9, 0, 0), 1)
	await frames(20)
	check(not (_node("Ingresso") as Gate).is_open, "arena chiusa")
	await _beat_the_keeper()
	check(GameState.has_flag("faro/guardiano") and GameState.has_flag("mago"), "progressi subito")
	check("faro/guardiano" in saved().flags and "mago" in saved().flags, "e salvati")
	for i in 400:
		if RoomManager.hud.lore_text() != "":
			break
		await frames(1)
	eq(RoomManager.hud.lore_text(), KeeperArena.LINE, "la sua riga")
	await frames(320)
	eq(RoomManager.hero.character.id, "mago", "tocca a lui")
	eq(RoomManager.hud.kit.shown, "mago", "e si vedono i suoi incantesimi")
	check(_node("Guardiano") == null, "è lui, non ce n'è un altro")
	check((_node("Ingresso") as Gate).is_open, "si può uscire")
	check(RoomManager.hero.control_enabled, "comandi liberi")
	check("Lume" in RoomManager.hud.hint_text(), "impara il lume: %s" % RoomManager.hud.hint_text())


func test_lighting_the_beacon_completes_the_place() -> void:
	for flag: String in ["notte", "mago", "faro/guardiano", "faro/lanterna"]:
		GameState.set_flag(flag)
	GameState.character = "mago"
	await _enter(LANTERN)
	await _cast_lume()
	eq(Places.state("faro"), Places.State.DONE, "faro completato")
	check("faro/acceso" in saved().flags, "salvato subito")
	check(RoomManager.screen == null, "prima si guarda")
	for i in 700:
		if RoomManager.screen is RealmMap:
			break
		await frames(1)
	check(RoomManager.screen is RealmMap, "poi la mappa")


func test_quit_after_the_fight_can_still_finish() -> void:
	for flag: String in ["notte", "sword", "hammer", "mago", "faro/guardiano", "faro/lanterna"]:
		GameState.set_flag(flag)
	GameState.set_checkpoint(LANTERN, "lanterna")
	await RoomManager.start_from_save()
	await frames(10)
	check(_node("Guardiano") == null, "il guardiano non c'è più")
	check((_node("Ingresso") as Gate).is_open, "arena aperta")
	eq(RoomManager.hero.character.id, "arthur", "si riprende con Arthur")
	RoomManager.pause()
	check(RoomManager.pause_menu.character_button.visible, "al braciere si cambia")
	RoomManager.pause_menu.character_button.pressed.emit()
	RoomManager.hero.appear(Vector3(12, 0, 0), 1)
	await frames(30)
	check((_node("Ingresso") as Gate).is_open, "e l'arena non si richiude")
	await _cast_lume()
	check(_beacon().is_burning(), "si finisce")


func test_dying_in_the_fight_restarts_at_the_near_fire() -> void:
	await _enter(LANTERN, true)
	var hero := RoomManager.hero
	hero.appear(Vector3(1, 0, 0), 1)
	await frames(5)
	hero.flame.light()
	hero.appear(Vector3(4, 0, 0), 1)
	await frames(10)
	check(GameState.has_flag("faro/lanterna"), "braciere acceso")
	hero.appear(Vector3(9, 0, 0), 1)
	await frames(30)
	hero.health.damage(99)
	await frames(200)
	eq(RoomManager.current_room.scene_file_path, LANTERN, "stessa stanza")
	check(absf(RoomManager.hero.position.x - 4.0) < 0.5, "al braciere, non a %.1f" % RoomManager.hero.position.x)
	check((_node("Ingresso") as Gate).is_open, "si può rientrare")
	eq((_node("Guardiano") as Keeper).health.points, 9, "di nuovo intero")


func test_arthur_gets_a_hint_at_the_edge() -> void:
	for flag: String in ["mago", "faro/guardiano"]:
		GameState.set_flag(flag)
	await _enter(LANTERN)
	RoomManager.hero.appear(Vector3(29, 0, 0), 1)
	await frames(10)
	var hint: String = RoomManager.hud.hint_text()
	check("Solo il Mago può arrivarci" in hint and "in pausa" in hint, "dice chi serve e come cambiare: " + hint)


func test_a_lit_beacon_stays_lit() -> void:
	for flag: String in ["mago", "faro/guardiano", "faro/acceso"]:
		GameState.set_flag(flag)
	await _enter(LANTERN)
	check(_beacon().is_burning(), "acceso")
	await frames(500)
	check(RoomManager.screen == null, "la festa si fa una volta sola")


func test_stairs_and_lantern_are_connected() -> void:
	GameState.set_flag("faro/cancello")
	await _enter(STAIR)
	var way: Array = _all("RoomExit").map(func(e: RoomExit) -> String: return e.target_room)
	check(LANTERN in way, "dalla Scala: %s" % [way])
	await RoomManager.go_to(LANTERN, "from_scala")
	RoomManager.hero.appear(Vector3(1, 0, 0), -1)
	Input.action_press("move_left")
	for i in 300:
		if RoomManager.current_room.scene_file_path == STAIR and not RoomManager.transitioning:
			break
		await frames(1)
	Input.action_release("move_left")
	eq(RoomManager.current_room.scene_file_path, STAIR, "e ritorno")


func _beat_the_keeper() -> void:
	var keeper := _node("Guardiano") as Keeper
	RoomManager.hero.set_invulnerable(10000.0)
	for i in 3000:
		if not keeper.is_alive():
			return
		if keeper.is_open():
			keeper.take_hit(Hit.new(3, Hit.Type.HAMMER, 0.0))
		await frames(1)
	check(false, "non si arrende")


func _beacon() -> Beacon:
	return _all("Beacon")[0] as Beacon


## Anche a due passi dal bordo: nessuno deve cercare il punto esatto.
func _cast_lume() -> void:
	RoomManager.hero.appear(Vector3(28, 0, 0), 1)
	await frames(5)
	Input.action_press("hammer")
	await frames(2)
	Input.action_release("hammer")
	await frames(90)
