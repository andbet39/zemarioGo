extends TestCase
## Dopo il finale: chi aspetta il mattino riparte di notte, con tutto quello che aveva.

const WOOD := "res://rooms/bosco.tscn"


func test_wait_button_only_when_night_fell() -> void:
	await RoomManager.finish()
	check(_ending().wait_button == null, "il Re è vivo: niente mattino da aspettare")
	RoomManager.reset()
	GameState.set_flag("boss")
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	eq(_ending().wait_button.text, "Aspetta il mattino", "dopo il Re")
	eq(get_viewport().gui_get_focus_owner(), _ending().wait_button, "è il primo")


func test_waiting_leads_to_the_wood_at_night() -> void:
	for id in ["boss", "sword", "hammer", "heart", "ember/bosco/x"]:
		GameState.set_flag(id)
	GameState.deaths = 4
	await _wait_for_dawn()
	eq(_dawn().lines(), ["Arthur aspettò il mattino.", "Il mattino non venne."], "le due righe")
	check(not GameState.has_flag("notte"), "la notte comincia dopo le righe")
	_dawn().skip()
	await _until_playing()
	eq(RoomManager.current_room.scene_file_path, WOOD, "nel bosco")
	check(GameState.has_flag("notte") and Backdrop.shown_night == 1.0, "di notte")
	eq(RoomManager.hero.health.points, 8, "vita piena")
	check(RoomManager.hero.has_sword and RoomManager.hero.has_hammer and GameState.has_flag("ember/bosco/x"), "tutto come prima")
	eq(GameState.deaths, 4, "la partita continua")


func test_restart_is_still_there() -> void:
	GameState.set_flag("boss")
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	check(_ending().restart_button.is_visible_in_tree(), "si può ancora ricominciare")
	for button: Control in _ending().find_children("*", "Button", true, false):
		check(get_viewport().get_visible_rect().encloses(button.get_global_rect()), "dentro lo schermo: " + (button as Button).text)


func test_finished_poc_save_reaches_the_night() -> void:
	install_save("v1_dopo_il_re.json")
	check(GameState.load_game(), "si legge")
	var flags := GameState.count_flags("")
	await RoomManager.go_to("res://rooms/passo.tscn", "", true)
	RoomManager.hero.appear(Vector3(38, 0, 0), 1)
	await _until(func() -> bool: return RoomManager.screen is Ending and not RoomManager.transitioning)
	_ending().skip()
	await frames(3)
	_ending().wait_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Dawn and not RoomManager.transitioning)
	_dawn().skip()
	await _until_playing()
	eq(RoomManager.current_room.scene_file_path, WOOD, "nel bosco")
	check(GameState.count_flags("") > flags, "nessun progresso perso")
	RoomManager.reset()
	check(GameState.load_game() and GameState.has_flag("notte"), "e la notte è salvata")


func test_pass_gate_opens_the_map_at_night() -> void:
	for id in ["sword", "hammer", "boss", "passo_armored", "notte"]:
		GameState.set_flag(id)
	await RoomManager.go_to("res://rooms/passo.tscn", "", true)
	RoomManager.hero.appear(Vector3(38, 0, 0), 1)
	await _until(func() -> bool: return RoomManager.screen != null and not RoomManager.transitioning)
	check(RoomManager.screen is RealmMap, "la mappa, non di nuovo il finale")


func test_quitting_during_the_lines_loses_nothing() -> void:
	for id in ["boss", "sword"]:
		GameState.set_flag(id)
	await _wait_for_dawn()
	RoomManager.reset()
	GameState.new_game()
	check(GameState.load_game() and GameState.has_flag("boss") and GameState.has_flag("sword"), "progressi salvi")
	check(not GameState.has_flag("notte"), "la notte non è cominciata")
	await RoomManager.finish()
	_ending().skip()
	check(_ending().wait_button != null, "il finale si può rifare")


func _wait_for_dawn() -> void:
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	_ending().wait_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Dawn and not RoomManager.transitioning)


func _ending() -> Ending:
	return RoomManager.screen as Ending


func _dawn() -> Dawn:
	return RoomManager.screen as Dawn


func _until_playing() -> void:
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)


func _until(done: Callable) -> void:
	for i in 600:
		if done.call():
			return
		await get_tree().physics_frame


## Qui passa chi ha finito il gioco: un dito fuori posto non deve cancellargli la partita.
func test_restart_from_the_ending_asks_first() -> void:
	for id in ["boss", "sword"]:
		GameState.set_flag(id)
	await RoomManager.finish()
	_ending().skip()
	await frames(3)
	_ending().restart_button.pressed.emit()
	await frames(60)
	check(RoomManager.screen is Ending and "boss" in saved().flags, "chiede, e intanto non tocca niente")
	check(_ending().cancel_button.is_visible_in_tree() and not _ending().wait_button.is_visible_in_tree(), "la domanda")
	eq(get_viewport().gui_get_focus_owner(), _ending().cancel_button, "il primo è Annulla")
	_ending().cancel_button.pressed.emit()
	await frames(3)
	check(_ending().wait_button.is_visible_in_tree(), "si torna indietro")
	_ending().restart_button.pressed.emit()
	_ending().confirm_button.pressed.emit()
	await _until_playing()
	check(not GameState.has_flag("boss"), "con il sì si ricomincia")


## I pulsanti restano vivi durante la dissolvenza: il secondo tocco non conta.
func test_new_game_during_a_change_is_ignored() -> void:
	for id in ["boss", "sword"]:
		GameState.set_flag(id)
	await RoomManager.finish()
	_ending().skip()
	_ending().wait_button.pressed.emit()
	await frames(5)
	RoomManager.start_new_game()
	await frames(5)
	check(GameState.has_flag("sword") and "sword" in saved().flags, "la partita resta")
