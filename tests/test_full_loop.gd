extends TestCase
## La partita dall'inizio alla fine, nelle stanze vere e con colpi veri. Gli spostamenti lunghi usano go_to.

const FLAGS := ["sword", "hammer", "heart", "rock_bosco", "rock_d2", "passo_armored", "boss"]


func test_loop_from_new_game_to_ending() -> void:
	await RoomManager.start_new_game()
	_calm()
	await _stand(25.0, 0.0, 10)
	check(RoomManager.hero.has_sword, "spada")
	await _go("bosco", "from_radura")
	await _stand(8.0, 0.0, 5)
	eq(GameState.checkpoint_room, "res://rooms/bosco.tscn", "fuoco del bosco")
	await _go("passo", "from_bosco")
	check(not _gate("Cancello").is_open, "il cancello del Passo è chiuso")
	await _go("d2", "from_d1")
	await _stand(10.0, 0.0, 10)
	check(RoomManager.hero.has_hammer, "martello")
	await _stand(18.6, 0.0, 5)
	await _strike("hammer")
	check(GameState.has_flag("rock_d2"), "masso della sala")
	await _stand(29.0, 0.0, 5)
	eq(GameState.checkpoint_room, "res://rooms/d2.tscn", "fuoco della sala")
	await _go("bosco", "from_d3")
	await _stand(38.8, 6.0, 5)
	await _strike("hammer")
	check(GameState.has_flag("rock_bosco"), "masso del bosco")
	await _stand(45.0, 6.0, 10)
	check(GameState.has_flag("heart") and RoomManager.hero.health.max_points == 8, "cuore")
	await _go("passo", "from_bosco")
	var guard: Armored = RoomManager.current_room.get_node("Actors/Guardiano")
	guard.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	while guard.is_alive():
		guard.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await frames(90)
	check(_gate("Cancello").is_open, "cancello aperto")
	RoomManager.hero.appear(Vector3(38.0, 0.0, 0.0), 1)
	for i in 300:
		await get_tree().physics_frame
		if RoomManager.screen is Ending and not RoomManager.transitioning:
			break
	check(RoomManager.screen is Ending, "finale")


func test_without_hammer_nothing_opens() -> void:
	GameState.set_flag("sword")
	for data: Array in [["bosco", 38.8, 6.0], ["d2", 18.6, 0.0], ["d1", 48.8, 6.0], ["passo", 20.0, 0.0]]:
		await _go(data[0], "")
		RoomManager.hero.set_invulnerable(30.0)
		await _stand(data[1], data[2], 3)
		for i in 4:
			await _strike("sword")
		await _strike("hammer")
	var guard: Armored = RoomManager.current_room.get_node("Actors/Guardiano")
	guard.take_hit(Hit.new(1, Hit.Type.STOMP, 0.0))
	check(guard.shield_up, "lo scudo regge")
	for id in ["rock_bosco", "rock_d1", "rock_d2", "passo_armored"]:
		check(not GameState.has_flag(id), id)


func test_quit_and_continue_at_every_flag() -> void:
	GameState.set_checkpoint("res://rooms/bosco.tscn", "checkpoint")
	for id: String in FLAGS:
		GameState.set_flag(id)
		RoomManager.reset()
		GameState.new_game()
		check(GameState.load_game(), "si ricarica dopo " + id)
		await RoomManager.start_from_save()
		check(GameState.has_flag(id), "ricorda " + id)
		eq(RoomManager.current_room.scene_file_path, "res://rooms/bosco.tscn", "stanza dopo " + id)
		eq(RoomManager.hero.has_sword, GameState.has_flag("sword"), "spada dopo " + id)
		eq(RoomManager.hero.has_hammer, GameState.has_flag("hammer"), "martello dopo " + id)
		eq(RoomManager.current_room.has_node("Actors/Masso"), not GameState.has_flag("rock_bosco"), "masso dopo " + id)
		eq(RoomManager.current_room.has_node("Actors/Cuore"), true, "cuore dopo " + id)


func _go(room: String, entry: String) -> void:
	await RoomManager.go_to("res://rooms/%s.tscn" % room, entry, false)
	if room != "passo":
		_calm()


func _calm() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.free()


func _stand(x: float, y: float, steps: int) -> void:
	RoomManager.hero.appear(Vector3(x, y, 0.0), 1)
	await frames(steps)
	for i in 120:
		if RoomManager.hero.control_enabled and Engine.time_scale == 1.0:
			return
		await get_tree().physics_frame


func _strike(action: String) -> void:
	Input.action_press(action)
	await frames(3)
	Input.action_release(action)
	await frames(50)


func _gate(gate_name: String) -> Gate:
	return RoomManager.current_room.get_node("Actors/" + gate_name)


## Dal finale al faro acceso, per le schermate vere: mattino che non viene, mappa, tre stanze, mappa illuminata.
func test_loop_from_ending_to_lit_lighthouse() -> void:
	for id: String in FLAGS:
		GameState.set_flag(id)
	await RoomManager.finish()
	(RoomManager.screen as Ending).skip()
	(RoomManager.screen as Ending).wait_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Dawn and not RoomManager.transitioning)
	(RoomManager.screen as Dawn).skip()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	check(GameState.has_flag("notte"), "è notte")
	await RoomManager.open_realm()
	(RoomManager.screen as RealmMap).choose("faro")
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	eq(RoomManager.current_room.scene_file_path, "res://rooms/faro_scogliera.tscn", "la costa")
	_calm()
	await _stand(6.0, 0.0, 10)
	check(RoomManager.hero.flame.is_lit, "la fiamma")
	RoomManager.hero.appear(Vector3(84.5, 0, 0), 1)
	Input.action_press("move_right")
	await _until(func() -> bool: return "faro_scala" in RoomManager.current_room.scene_file_path and not RoomManager.transitioning)
	Input.action_release("move_right")
	check(RoomManager.hero.flame.is_lit, "la fiamma passa di stanza in stanza")
	_calm()
	for spot: Vector2 in [Vector2(23, 0), Vector2(13, 10), Vector2(23, 20)]:
		await _stand(spot.x, spot.y, 10)
	check(_gate("Cancello").is_open, "tre fuochi aprono il cancello")
	RoomManager.hero.appear(Vector3(16, 30, 0), -1)
	Input.action_press("move_left")
	await _until(func() -> bool: return "faro_lanterna" in RoomManager.current_room.scene_file_path and not RoomManager.transitioning)
	Input.action_release("move_left")
	await _stand(4.0, 0.0, 10)
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], ["res://rooms/faro_lanterna.tscn", "lanterna"], "braciere della Lanterna")
	await _stand(9.5, 0.0, 5)
	RoomManager.hero.set_invulnerable(1000.0)
	var keeper: Keeper = RoomManager.current_room.get_node("Actors/Guardiano")
	for i in 3000:
		if not keeper.is_alive():
			break
		if keeper.is_open():
			keeper.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
		await frames(1)
	await _until(func() -> bool: return RoomManager.hero.character.id == "mago")
	eq(RoomManager.hero.character.id, "mago", "il Mago")
	RoomManager.hero.appear(Vector3(28.5, 0, 0), 1)
	await frames(5)
	await _strike("hammer")
	await _until(func() -> bool: return RoomManager.screen is RealmMap and not RoomManager.transitioning)
	check(RoomManager.screen is RealmMap, "la mappa")
	eq(Places.state("faro"), Places.State.DONE, "faro completato")


## Chi chiude il gioco dopo un progresso qualsiasi ritrova la mappa e un fuoco da cui ripartire.
func test_quit_and_continue_at_every_new_flag() -> void:
	for id: String in FLAGS:
		GameState.set_flag(id)
	GameState.set_checkpoint("res://rooms/faro_scogliera.tscn", "start")
	for id: String in ["notte", "seen/faro", "faro/scogliera_b", "faro/scogliera_c", "faro/scala_1", "faro/scala_2", "faro/scala_3", "faro/cancello", "faro/lanterna", "faro/guardiano", "mago", "faro/acceso", "heart_lume"]:
		GameState.set_flag(id)
		RoomManager.reset()
		GameState.new_game()
		check(GameState.load_game(), "si ricarica dopo " + id)
		await RoomManager.start_from_save()
		check(GameState.has_flag(id), "ricorda " + id)
		check(Places.can_travel("faro") and Places.can_travel("regno"), "la mappa dopo " + id)
		var fires := RoomManager.current_room.find_children("*", "MissionBrazier", true, false)
		check(fires.any(func(fire: MissionBrazier) -> bool: return fire.is_burning()), "un fuoco acceso dopo " + id)
	eq(Places.state("faro"), Places.State.DONE, "alla fine")


func _until(ready: Callable) -> void:
	for i in 900:
		if ready.call():
			return
		await frames(1)
