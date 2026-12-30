extends TestCase
## Titolo, pausa e finale, usati solo con i pulsanti.


func test_continue_hidden_without_valid_save() -> void:
	await RoomManager.show_title()
	check(not _title().continue_button.visible, "senza salvataggio non si continua")
	var file := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	file.store_string("{rotto")
	file.close()
	await RoomManager.show_title()
	check(not _title().continue_button.visible, "con un salvataggio rovinato nemmeno")
	GameState.set_flag("sword")
	await RoomManager.show_title()
	check(_title().continue_button.visible, "con un salvataggio buono sì")


func test_new_game_asks_before_overwriting() -> void:
	GameState.set_flag("sword")
	GameState.set_checkpoint("res://tests/fixtures/room_a.tscn", "checkpoint")
	await RoomManager.show_title()
	var title := _title()
	title.new_button.pressed.emit()
	check(title.confirm.visible, "chiede conferma")
	title.cancel_button.pressed.emit()
	check(not title.confirm.visible, "annullato")
	check(GameState.load_game() and GameState.has_flag("sword"), "il salvataggio c'è ancora")


func test_new_game_starts_after_prologue() -> void:
	RoomManager.start_room = "res://tests/fixtures/room_a.tscn"
	await RoomManager.show_title()
	_title().new_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Prologue)
	check(RoomManager.screen is Prologue, "prologo")
	(RoomManager.screen as Prologue).skip()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	check(RoomManager.current_room != null and RoomManager.screen == null, "si gioca")
	RoomManager.start_room = "res://rooms/radura.tscn"


func test_pause_stops_game_and_time() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	await frames(10)
	_press("pause")
	await frames(5)
	check(get_tree().paused and RoomManager.pause_menu != null, "in pausa")
	var time := GameState.play_time
	await frames(20)
	eq(GameState.play_time, time, "il tempo è fermo")
	RoomManager.pause_menu.resume_button.pressed.emit()
	await frames(5)
	check(not get_tree().paused and RoomManager.pause_menu == null, "si riprende")
	await frames(5)
	check(GameState.play_time > time, "il tempo riparte")


func test_pause_key_closes_too() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	await frames(10)
	_press("pause")
	await frames(5)
	_press("pause")
	await frames(5)
	check(not get_tree().paused, "lo stesso tasto riprende")


func test_pause_ignored_during_fade() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	RoomManager.go_to("res://tests/fixtures/room_b.tscn", "", false)
	await frames(1)
	_press("pause")
	await frames(3)
	check(not get_tree().paused, "niente pausa mentre si cambia stanza")
	await _until(func() -> bool: return not RoomManager.transitioning)


func test_pause_back_to_title() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	await frames(10)
	_press("pause")
	await frames(3)
	RoomManager.pause_menu.title_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is TitleScreen)
	check(RoomManager.screen is TitleScreen, "titolo")
	check(RoomManager.current_room == null and not get_tree().paused, "partita chiusa")


func test_ending_shows_stats() -> void:
	GameState.play_time = 125.0
	GameState.deaths = 3
	GameState.set_flag("heart")
	GameState.set_flag("ember/bosco/x")
	await RoomManager.finish()
	var texts := _ending().stats()
	eq(texts, {"Tempo": "2:05", "Cadute in battaglia": "3", "Cuori antichi": "1 / 2", "Faville": "1 / %d" % GameState.EMBERS}, "conti")


func test_night_falls_only_without_the_king() -> void:
	await RoomManager.finish()
	check(not _ending().night_falls, "il Re è vivo: il sole resta")
	RoomManager.reset()
	GameState.set_flag("boss")
	await RoomManager.finish()
	check(_ending().night_falls, "senza il Re viene la notte")


func test_ending_restart_starts_new_game() -> void:
	RoomManager.start_room = "res://tests/fixtures/room_a.tscn"
	GameState.set_flag("boss")
	GameState.set_flag("sword")
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	_ending().restart_button.pressed.emit()
	_ending().confirm_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	check(not GameState.has_flag("sword"), "progressi vuoti")
	eq(RoomManager.current_room.scene_file_path, "res://tests/fixtures/room_a.tscn", "si parte dall'inizio")
	RoomManager.start_room = "res://rooms/radura.tscn"


func test_unfinished_ending_goes_back_to_the_game() -> void:
	GameState.set_flag("sword")
	GameState.set_checkpoint("res://tests/fixtures/room_a.tscn", "checkpoint")
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	_ending().back_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	check(GameState.has_flag("sword"), "i progressi restano")


func test_every_screen_has_focus() -> void:
	await RoomManager.show_title()
	check(get_viewport().gui_get_focus_owner() is Button, "titolo")
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	check(get_viewport().gui_get_focus_owner() is Button, "finale")
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	await frames(5)
	_press("pause")
	await frames(3)
	check(get_viewport().gui_get_focus_owner() is Button, "pausa")


func test_settings_are_remembered() -> void:
	Settings.path = "user://test_settings_%d.cfg" % OS.get_process_id()
	Settings.set_volume("Music", 0.4)
	Settings.set_volume("Effects", 0.0)
	Settings.volumes.clear()
	Settings.load_all()
	eq(Settings.volume("Music"), 0.4, "musica")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "effetti muti")
	Settings.set_volume("Music", 1.0)
	Settings.set_volume("Effects", 1.0)
	DirAccess.remove_absolute(Settings.path)


func test_screen_button_on_every_menu() -> void:
	await RoomManager.show_title()
	await _check_screen_button(RoomManager.screen, "titolo")
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	check(get_tree().root.find_children("*", "ScreenButton", true, false).is_empty(), "non mentre si gioca")
	RoomManager.pause()
	await _check_screen_button(RoomManager.pause_menu, "pausa")
	RoomManager.resume()


func _check_screen_button(menu: Node, place: String) -> void:
	await frames(3)
	var found := menu.find_children("*", "ScreenButton", true, false)
	eq(found.size(), 1, "pulsanti in " + place)
	if found.is_empty():
		return
	var button: ScreenButton = found[0]
	var area := button.get_global_rect()
	check(button.is_visible_in_tree(), place + ": si vede")
	check(get_viewport().get_visible_rect().encloses(area), place + ": dentro lo schermo")
	check(not button.has_focus() and get_viewport().gui_get_focus_owner() != null, place + ": il fuoco resta sul menu")
	for other: Control in menu.find_children("*", "Button", true, false) + menu.find_children("*", "WorldMap", true, false):
		if other != button and other.is_visible_in_tree():
			check(not area.intersects(other.get_global_rect()), "%s: sopra %s" % [place, other.name])


func test_map_knows_every_room() -> void:
	var total := 0
	for room: String in WorldMap.ROOMS:
		check(ResourceLoader.exists("res://rooms/%s.tscn" % room), room)
		var made: Node = load("res://rooms/%s.tscn" % room).instantiate()
		var embers := made.find_children("*", "Ember", true, false).size()
		eq(WorldMap.ROOMS[room].embers, embers, "faville di " + room)
		total += embers
		made.free()
	eq(total, GameState.EMBERS, "totale")


func test_map_bounds_match_rooms() -> void:
	for room: String in WorldMap.ROOMS:
		var made: Node = load("res://rooms/%s.tscn" % room).instantiate()
		eq(WorldMap.ROOMS[room].get("bounds"), made.bounds, "misure di " + room)
		made.free()


func test_rooms_appear_on_map_once_visited() -> void:
	await RoomManager.go_to("res://rooms/radura.tscn", "", true)
	check(WorldMap.is_visited("radura") and not WorldMap.is_visited("bosco"), "solo la Radura")


func test_code_buttons() -> void:
	await RoomManager.show_title()
	var options: Options = RoomManager.screen.find_children("*", "Options", true, false)[0]
	eq([options.copy_button.visible, options.import_button.visible], [false, true], "titolo senza partita")
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	RoomManager.pause()
	await frames(2)
	options = RoomManager.pause_menu.find_children("*", "Options", true, false)[0]
	eq([options.copy_button.visible, options.import_button.visible], [true, false], "pausa")
	RoomManager.resume()


## Nel titolo il codice deve contenere la partita salvata, non una vuota.
func test_title_copies_the_saved_game() -> void:
	install_save("v1_tutto.json")
	GameState.new_game()
	await RoomManager.show_title()
	var options: Options = RoomManager.screen.find_children("*", "Options", true, false)[0]
	eq(SaveCode.unpack(options.code()).get("flags", []).size(), 36, "progressi nel codice")


func test_resume_from_a_code() -> void:
	GameState.set_flag("hammer")
	GameState.set_checkpoint("res://tests/fixtures/room_a.tscn", "checkpoint")
	var code := GameState.export_code()
	GameState.new_game()
	GameState.set_flag("sword")
	await RoomManager.show_title()
	var title := _title()
	title.try_code("ciao")
	check(title.code_notice.visible and not title.confirm.visible, "codice sbagliato: solo un avviso")
	title.try_code(code)
	check(title.confirm.visible, "c'è già una partita: chiede")
	title.cancel_button.pressed.emit()
	check(GameState.load_game() and GameState.has_flag("sword") and not GameState.has_flag("hammer"), "annullato: tutto come prima")
	title.try_code(code)
	title.confirm_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	check(GameState.has_flag("hammer") and not GameState.has_flag("sword"), "si gioca la partita del codice")


## Dopo un codice annullato, "Nuova partita" deve tornare a fare la sua cosa.
func test_new_game_after_a_cancelled_code() -> void:
	GameState.set_flag("sword")
	var code := GameState.export_code()
	await RoomManager.show_title()
	_title().try_code(code)
	_title().cancel_button.pressed.emit()
	_title().new_button.pressed.emit()
	_title().confirm_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Prologue)
	check(RoomManager.screen is Prologue, "prologo")


## La voce scelta si sposta a destra: la più lunga non deve uscire dal suo riquadro.
func test_chosen_words_fit() -> void:
	GameState.set_flag("sword")
	await RoomManager.show_title()
	for button: Button in RoomManager.screen.find_children("*", "Button", true, false):
		if button is ScreenButton:
			continue
		var words := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
		check(words + button.get_theme_stylebox("hover").get_minimum_size().x <= button.get_combined_minimum_size().x + 1.0, "tagliato: " + button.text)


func _title() -> TitleScreen:
	return RoomManager.screen as TitleScreen


func _ending() -> Ending:
	return RoomManager.screen as Ending


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


func _until(done: Callable) -> void:
	for i in 400:
		if done.call():
			return
		await get_tree().physics_frame


## Aperta da sola (dall'editor o dal controllo della versione web) scriveva una partita vuota su quella vera.
func test_ending_opened_alone_leaves_the_save_alone() -> void:
	GameState.set_flag("sword")
	GameState.flush()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	GameState.new_game()
	var alone: Node = load("res://ui/ending.tscn").instantiate()
	add_child(alone)
	await frames(2)
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "partita intatta")
	alone.free()
