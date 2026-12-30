extends TestCase
## La mappa del regno e i viaggi dai bracieri.

const WOOD := "res://rooms/bosco.tscn"
const HALL := "res://rooms/d2.tscn"
const TOWER := "res://rooms/torre.tscn"
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1560, 720)]
const FARO_FIRES: Array[String] = ["faro/scogliera_b", "faro/scogliera_c", "faro/scala_1", "faro/scala_2", "faro/scala_3", "faro/lanterna"]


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


func test_mission_pause_has_its_own_map() -> void:
	GameState.set_flag("notte")
	await RoomManager.go_to("res://rooms/faro_scala.tscn", "from_scogliera", true)
	RoomManager.pause()
	await frames(2)
	var maps := RoomManager.pause_menu.find_children("*", "WorldMap", true, false)
	check(maps.size() == 1 and maps[0] is MissionMap, "nella missione la mappa della missione")
	RoomManager.resume()
	await RoomManager.go_to(WOOD, "checkpoint", true)
	RoomManager.pause()
	await frames(2)
	maps = RoomManager.pause_menu.find_children("*", "WorldMap", true, false)
	check(maps.size() == 1 and not maps[0] is MissionMap, "nel vecchio mondo la sua")
	RoomManager.resume()


## Ogni missione ha la sua mappa, con tutte le sue stanze e i fuochi dove stanno davvero.
func test_mission_maps_match_the_rooms() -> void:
	for mission: String in Places.LIST:
		if Places.LIST[mission].done == "":
			continue
		check(mission in MissionMap.LIST, "manca la mappa di " + mission)
		var rooms: Dictionary = MissionMap.LIST[mission].rooms
		for file in DirAccess.get_files_at("res://rooms"):
			if file.begins_with(mission + "_") and file.ends_with(".tscn"):
				check(file.get_basename() in rooms, "manca la stanza " + file)
		for id: String in rooms:
			var made: Node = load("res://rooms/%s.tscn" % id).instantiate()
			eq(rooms[id].bounds, made.bounds, "misure di " + id)
			var fires := {}
			for fire: Checkpoint in made.find_children("*", "Checkpoint", true, false):
				fires[fire.flag] = Vector2(fire.position.x, fire.position.y)
			eq(rooms[id].fires, fires, "bracieri di " + id)
			made.free()


func test_mission_map_shows_where_you_are() -> void:
	var map := MissionMap.new("faro")
	add_child(map)
	var area: Rect2 = MissionMap.LIST.faro.rooms.faro_scala.area
	var low := map.spot("faro_scala", Vector2(2, 0))
	var high := map.spot("faro_scala", Vector2(17, 30))
	check(area.has_point(low) and area.has_point(high), "dentro la stanza")
	check(high.y < low.y and high.x > low.x, "in alto è in alto")
	check(area.has_point(map.spot("faro_scala", Vector2(2, -90))), "chi cade resta sulla mappa")
	eq(map.lit(), 1, "il primo braciere è sempre acceso")
	GameState.set_flag("faro/scala_1")
	eq(map.lit(), 2, "e poi quelli accesi")
	eq(map.total(), 7, "su sette")


func test_first_night_fire_explains_travel() -> void:
	GameState.set_flag("notte")
	await RoomManager.go_to(WOOD, "checkpoint", true)
	await frames(10)
	eq(RoomManager.hud.hint_text(), Checkpoint.HINT_TRAVEL, "la prima volta")
	GameState.set_flag("seen/faro")
	await RoomManager.go_to("res://rooms/d2.tscn", "checkpoint", true)
	await frames(10)
	check(RoomManager.hud.hint_text() != Checkpoint.HINT_TRAVEL, "chi ha già viaggiato lo sa")


func test_new_place_starts_at_once() -> void:
	GameState.set_flag("notte")
	for id: String in FARO_FIRES:
		GameState.set_flag(id)
	await RoomManager.open_realm()
	_map().choose("faro")
	check(not _map().fire_list.visible, "senza lista")
	await _arrived()
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [Places.LIST.faro.room, "start"], "dall'inizio")


func test_one_lit_fire_starts_at_once() -> void:
	for id: String in ["notte", "seen/faro"]:
		GameState.set_flag(id)
	await RoomManager.open_realm()
	_map().choose("faro")
	check(not _map().fire_list.visible, "senza lista")
	await _arrived()
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [Places.LIST.faro.room, "start"], "come sempre")


func test_choosing_a_fire() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint(HALL, "checkpoint")
	await RoomManager.open_realm()
	check(not _map().fire_list.visible, "la lista compare solo scegliendo")
	_map().choose("regno")
	await frames(2)
	check(_map().fire_list.visible and not RoomManager.transitioning, "la lista, senza partire")
	eq(_entries().map(func(entry: Button) -> String: return entry.text), ["Bosco", "Sala del Martello", "Torre"], "i fuochi accesi")
	eq(_focused_text(), "Sala del Martello", "il fuoco va sull'ultimo usato")
	await _press("ui_down")
	eq(_focused_text(), "Torre", "si scende alla torre")
	await _press("ui_accept")
	await _arrived()
	eq(RoomManager.current_room.scene_file_path, TOWER, "stanza")
	var entry := RoomManager.current_room.entry("checkpoint")
	check(absf(RoomManager.hero.position.x - entry.position.x) < 0.6, "al fuoco")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "vita piena")
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [TOWER, "checkpoint"], "chi chiude qui riparte da qui")


func test_first_fire_is_chosen_when_the_last_is_not_offered() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint("res://rooms/radura.tscn", "start")
	await RoomManager.open_realm()
	_map().choose("regno")
	eq(_focused_text(), "Bosco", "il primo della lista")


func test_unlit_fire_is_refused() -> void:
	GameState.set_flag("notte")
	await RoomManager.open_realm()
	var unlit: Dictionary = Places.LIST.regno.fires[3]
	eq(unlit.name, "Torre", "la torre è spenta")
	await RoomManager.travel("regno", unlit)
	check(RoomManager.screen is RealmMap and GameState.checkpoint_room == "", "non si parte")


func test_cancel_closes_the_list_first() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint(WOOD, "checkpoint")
	await RoomManager.open_realm()
	for way: String in ["ui_cancel", "pause"]:
		_map().choose("regno")
		await frames(2)
		for button: Button in [_map().button_of("regno"), _map().button_of("faro"), _map().back_button]:
			eq(button.focus_mode, Control.FOCUS_NONE, "con la lista aperta non si raggiunge")
		for side: String in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_down", "ui_down"]:
			await _press(side)
			check(_focus() in _entries(), "il fuoco resta nella lista, " + side)
		await _press(way)
		check(not _map().fire_list.visible and not RoomManager.transitioning, way + ": chiude la lista")
		eq(_focus(), _map().button_of("regno"), way + ": il fuoco torna sul luogo")
		eq(_map().back_button.focus_mode, Control.FOCUS_ALL, way + ": e tutto si raggiunge di nuovo")
	await _press("ui_cancel")
	await _arrived()
	eq(RoomManager.current_room.scene_file_path, WOOD, "il secondo torna al gioco")


func test_a_tap_outside_closes_the_list() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	await RoomManager.open_realm()
	for finger: bool in [false, true]:
		_map().choose("regno")
		await frames(2)
		var under := _map().back_button.get_global_rect().get_center()
		await _tap(under, finger)
		await frames(5)
		check(not _map().fire_list.visible, "dito %s: la lista si chiude" % finger)
		check(RoomManager.screen is RealmMap and not RoomManager.transitioning, "dito %s: senza premere ciò che sta sotto" % finger)


func test_a_tap_on_a_fire_starts_from_it() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	await RoomManager.open_realm()
	_map().choose("regno")
	await frames(2)
	await _tap(_entries()[2].get_global_rect().get_center(), true)
	check(RoomManager.transitioning, "si parte")
	await _press("ui_cancel")
	check(_map() == null or _map().fire_list.visible, "partito il viaggio, niente altro risponde")
	await _arrived()
	eq(RoomManager.current_room.scene_file_path, TOWER, "dalla torre")


func test_list_fits() -> void:
	for id: String in ["notte", "seen/faro"] + FARO_FIRES:
		GameState.set_flag(id)
	await RoomManager.open_realm()
	_map().choose("faro")
	var window := get_window().size
	for size in SCREENS:
		get_window().size = size
		await frames(3)
		var screen := get_viewport().get_visible_rect()
		var back := _map().back_button.get_global_rect()
		eq(_entries().size(), 7, "sette fuochi")
		check(screen.encloses(_map().fire_list.get_global_rect()), "%s: lista fuori dallo schermo" % size)
		for entry: Button in _entries():
			var area := entry.get_global_rect()
			check(screen.encloses(area), "%s: %s fuori dallo schermo, %s" % [size, entry.text, area])
			check(not area.intersects(back), "%s: %s copre Torna al fuoco" % [size, entry.text])
			check(area.size.y >= back.size.y, "%s: %s più bassa delle altre voci" % [size, entry.text])
		for id: String in Places.LIST:
			check(_map().fire_list.get_index() > _map().button_of(id).get_index(), "la lista sta sopra i luoghi")
	get_window().size = window


func test_stars_under_each_name() -> void:
	GameState.set_flag("notte")
	await RoomManager.open_realm()
	eq(_under("regno"), "0 / 24", "nel regno nessuna")
	eq(_under("faro"), "un luogo nuovo", "un luogo nuovo lo dice ancora")
	var mine: Array = StarSky.ids().filter(func(id: String) -> bool: return StarSky.constellation_of(id) in StarSky.PLACES.regno)
	for id: String in mine.slice(0, 18):
		GameState.set_flag(id)
	eq(_under("regno"), "18 / 24", "le stelle del regno")
	GameState.set_flag("seen/faro")
	eq(_under("faro"), "0 / 4", "le stelle del faro")
	GameState.set_flag("faro/acceso")
	eq(_under("faro"), "acceso  ·  0 / 4", "missione finita")


func test_unknown_last_fire() -> void:
	for id: String in ["notte", "seen/faro", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint("res://rooms/che_non_esiste.tscn", "checkpoint")
	await RoomManager.open_realm()
	eq(_focus(), _map().button_of("regno"), "la mappa si apre")
	_map().choose("regno")
	eq(_focused_text(), "Bosco", "dal primo")
	await _press("ui_accept")
	await _arrived()
	eq(RoomManager.current_room.scene_file_path, WOOD, "e si parte")


## I bracieri di una missione non coprono mai un nome.
func test_mission_fires_stay_clear_of_the_names() -> void:
	for id: String in ["notte", "faro/acceso"]:
		GameState.set_flag(id)
	for mission: String in MissionMap.LIST:
		var map := MissionMap.new(mission)
		add_child(map)
		for room: String in MissionMap.LIST[mission].rooms:
			var signs := map.marks(room)
			var words := map.name_place(room, signs)
			var fires := map.fire_places(room, signs)
			eq(fires.size(), MissionMap.LIST[mission].rooms[room].fires.size(), room + ": bracieri")
			check(map.room_place(room).encloses(words), "%s: il nome esce" % room)
			for fire in fires:
				check(not words.intersects(fire), "%s: un fuoco copre il nome" % room)
			for mark in signs:
				check(not words.intersects(WorldMap.mark_place(mark)), "%s: una stella copre il nome" % room)
		map.queue_free()


func _entries() -> Array:
	return _map().fire_list.get_children()


func _under(id: String) -> String:
	return (_map().button_of(id) as RealmMap.PlaceButton).under()


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _focused_text() -> String:
	return (_focus() as Button).text if _focus() is Button else ""


func _arrived() -> void:
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
	await frames(2)


func _tap(at: Vector2, finger: bool) -> void:
	var window := get_viewport().get_screen_transform() * at
	for down: bool in [true, false]:
		var event: InputEvent
		if finger:
			event = InputEventScreenTouch.new()
		else:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
		event.position = window
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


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


## La meta di una missione si vede da sola: né le stelle in fila né il nome della stanza le stanno sopra.
func test_goal_stands_clear() -> void:
	for id: String in ["notte", "faro/acceso"]:
		GameState.set_flag(id)
	for mission: String in MissionMap.LIST:
		var map: MissionMap = MissionMap.new(mission)
		add_child(map)
		var room: String = MissionMap.LIST[mission].goal.room
		var signs := map.marks(room)
		check(not signs.is_empty(), mission + ": nessuna stella da guardare")
		check(not map.name_place(room, signs).intersects(map.goal_place()), mission + ": il nome tocca la meta")
		for mark in signs:
			check(not WorldMap.mark_place(mark).intersects(map.goal_place()), "%s: %s sta sulla meta" % [mission, mark.id])
			check(map.room_place(room).encloses(WorldMap.mark_place(mark)), "%s: %s esce dal riquadro" % [mission, mark.id])
			check(not map.name_place(room, signs).intersects(WorldMap.mark_place(mark)), "%s: %s sta sul nome" % [mission, mark.id])
		map.queue_free()
