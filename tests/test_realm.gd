extends TestCase
## La mappa del regno e i viaggi dai bracieri.

const WOOD := "res://rooms/bosco.tscn"


func test_travel_only_near_a_fire_and_only_at_night() -> void:
	for night: bool in [false, true]:
		GameState.new_game()
		if night:
			GameState.set_flag("notte")
		await RoomManager.go_to(WOOD, "checkpoint", true)
		await frames(10)
		check(await _travel_shown() == night, "accanto al fuoco, notte %s" % night)
		RoomManager.hero.appear(Vector3(11.5, 0, 0), 1)
		await frames(5)
		check(not await _travel_shown(), "lontano dal fuoco, notte %s" % night)


func test_leave_mission_only_inside_a_mission() -> void:
	GameState.set_flag("notte")
	await RoomManager.go_to(WOOD, "checkpoint", true)
	check(not await _shown("leave_button"), "nel vecchio mondo no")
	await RoomManager.go_to("res://tests/fixtures/faro_a.tscn", "", true)
	check(await _shown("leave_button"), "in missione sempre")
	RoomManager.pause()
	RoomManager.pause_menu.leave_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is RealmMap and not RoomManager.transitioning)
	check(RoomManager.screen is RealmMap and not get_tree().paused, "si torna alla mappa")


func test_travel_puts_the_hero_at_the_entry_healed() -> void:
	GameState.set_flag("notte")
	await RoomManager.open_realm()
	_map().choose("faro")
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	var place: Dictionary = Places.LIST["faro"]
	eq(RoomManager.current_room.scene_file_path, place.room, "stanza")
	var entry := RoomManager.current_room.entry(place.entry)
	check(absf(RoomManager.hero.position.x - entry.position.x) < 0.6, "all'ingresso")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "vita piena")
	check(GameState.has_flag("seen/faro"), "non è più nuovo")
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [place.room, place.entry], "chi chiude qui riparte da qui")


func test_back_returns_to_the_last_fire_with_progress() -> void:
	for id in ["notte", "sword"]:
		GameState.set_flag(id)
	GameState.set_checkpoint(WOOD, "checkpoint")
	await RoomManager.open_realm()
	_map().back_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	eq(RoomManager.current_room.scene_file_path, WOOD, "stesso fuoco")
	check(RoomManager.hero.has_sword, "stessi progressi")


func test_dark_places_cannot_be_chosen() -> void:
	await RoomManager.open_realm()
	check(_map().button_of("faro").disabled, "spento")
	_map().choose("faro")
	await frames(40)
	check(RoomManager.screen is RealmMap, "si resta sulla mappa")


func test_map_works_with_keys_and_touch() -> void:
	GameState.set_flag("notte")
	GameState.set_checkpoint(WOOD, "checkpoint")
	await RoomManager.open_realm()
	await frames(3)
	eq(get_viewport().gui_get_focus_owner(), _map().button_of("faro"), "il fuoco va sul luogo nuovo")
	var screen := get_viewport().get_visible_rect()
	for id: String in Places.LIST:
		var area := _map().button_of(id).get_global_rect()
		check(area.size.x >= 88.0 and area.size.y >= 88.0, id + ": abbastanza grande per un dito")
		check(screen.encloses(area), id + ": dentro lo schermo")
	for action in ["ui_left", "ui_down", "ui_right", "ui_up"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		Input.parse_input_event(event)
		await frames(2)
		check(get_viewport().gui_get_focus_owner() is Button, "fuoco dopo " + action)
	check(_map().back_button.focus_mode == Control.FOCUS_ALL, "anche Indietro si raggiunge")


func test_mission_pause_hides_the_old_map() -> void:
	GameState.set_flag("notte")
	await RoomManager.go_to("res://tests/fixtures/faro_a.tscn", "", true)
	RoomManager.pause()
	await frames(2)
	check(RoomManager.pause_menu.find_children("*", "WorldMap", true, false).is_empty(), "la mappa delle stanze qui non serve")
	RoomManager.resume()
	await RoomManager.go_to(WOOD, "checkpoint", true)
	RoomManager.pause()
	await frames(2)
	eq(RoomManager.pause_menu.find_children("*", "WorldMap", true, false).size(), 1, "nel vecchio mondo sì")
	RoomManager.resume()


func test_first_night_fire_explains_travel() -> void:
	GameState.set_flag("notte")
	await RoomManager.go_to(WOOD, "checkpoint", true)
	await frames(10)
	eq(RoomManager.hud.hint_text(), Checkpoint.HINT_TRAVEL, "la prima volta")
	GameState.set_flag("seen/faro")
	await RoomManager.go_to("res://rooms/d2.tscn", "checkpoint", true)
	await frames(10)
	check(RoomManager.hud.hint_text() != Checkpoint.HINT_TRAVEL, "chi ha già viaggiato lo sa")


func _map() -> RealmMap:
	return RoomManager.screen as RealmMap


func _travel_shown() -> bool:
	return await _shown("travel_button")


func _shown(button: String) -> bool:
	RoomManager.pause()
	await frames(2)
	var shown: bool = RoomManager.pause_menu.get(button).visible
	RoomManager.resume()
	await frames(1)
	return shown


func _until(done: Callable) -> void:
	for i in 400:
		if done.call():
			return
		await get_tree().physics_frame
