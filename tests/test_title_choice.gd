extends TestCase
## Il personaggio scelto nella schermata principale.

const ROOM := "res://tests/fixtures/room_a.tscn"


func test_last_used_is_on_the_shore() -> void:
	var title := await _start("mago")
	eq(title.choice.chosen, "mago", "scelto")
	eq(_shown(title), Character.make("mago").model, "figura")
	eq(title.continue_button.text, "Continua come Ambrosius", "voce")


func test_keys_change_who_continues() -> void:
	var title := await _start()
	eq(title.continue_button.text, "Continua come Arthur", "voce prima")
	await _key(KEY_RIGHT)
	eq(title.choice.chosen, "mago", "destra")
	eq(_shown(title), Character.make("mago").model, "figura")
	eq(title.continue_button.text, "Continua come Ambrosius", "voce dopo")
	check(title.continue_button.has_focus(), "la voce scelta resta quella")
	await _key(KEY_RIGHT)
	eq(title.choice.chosen, "arthur", "dopo l'ultimo si ricomincia")
	await _key(KEY_LEFT)
	eq(title.choice.chosen, "mago", "sinistra")


func test_arrows_change_too() -> void:
	var title := await _start()
	eq(title.choice.arrows.size(), 2, "due frecce")
	for arrow: Button in title.choice.arrows:
		eq(arrow.focus_mode, Control.FOCUS_NONE, "la tastiera non ci passa")
	check(title.choice.arrows[0].global_position.x < title.choice.arrows[1].global_position.x, "sinistra e destra")
	title.choice.arrows[1].pressed.emit()
	eq(title.choice.chosen, "mago", "toccata la freccia")


## La telecamera va avanti e indietro: su uno schermo stretto la figura arriva quasi al bordo.
func test_words_and_arrows_never_leave_the_screen() -> void:
	var title := await _start("mago")
	var screen := title.get_viewport().get_visible_rect()
	for part: float in [0.0, 0.25, 0.75]:
		title._time = TitleScreen.DRIFT_SECONDS * part
		await frames(2)
		for piece: Control in title.choice.get_children():
			check(screen.encloses(piece.get_global_rect()), "%s a %s del giro: %s" % [piece.get_class(), part, piece.get_global_rect()])


## Su un tablet la telecamera oscilla meno, così la freccia di destra non finisce addosso alla figura.
func test_arrows_stay_beside_the_figure_on_a_tablet() -> void:
	var before := get_window().size
	get_window().size = Vector2i(1024, 768)
	var title := await _start()
	eq(title.get_viewport().get_visible_rect().size, Vector2(1280, 960), "schermo 4:3")
	for part: float in [0.25, 0.75]:
		title._time = TitleScreen.DRIFT_SECONDS * part
		await frames(2)
		var figure := title.get_viewport().get_camera_3d().unproject_position(title.get_node("Knight").global_position).x
		var sides := title.choice.arrows.map(func(arrow: Button) -> float: return absf(arrow.get_global_rect().get_center().x - figure))
		check(absf(sides[0] - sides[1]) < 8.0, "a %s del giro, alla stessa distanza: %s" % [part, sides])
	get_window().size = before


func test_continue_uses_and_saves_the_choice() -> void:
	var title := await _start()
	await _key(KEY_RIGHT)
	eq(saved().character, "arthur", "guardare non cambia la partita")
	title.continue_button.pressed.emit()
	eq(saved().character, "mago", "salvato subito")
	await _playing()
	eq(RoomManager.hero.character.id, "mago", "si gioca con lui")
	eq(RoomManager.current_room.scene_file_path, ROOM, "dall'ultimo fuoco")


## La levetta manda un evento a ogni piccolo movimento.
func test_held_stick_changes_once() -> void:
	var title := await _start()
	var seen := [0]
	title.choice.changed.connect(func() -> void: seen[0] += 1)
	for value: float in [0.55, 0.7, 0.9, 1.0, 1.0, 0.95]:
		await _stick(value)
	eq(seen[0], 1, "tenuta di lato")
	await _stick(0.0)
	await _stick(1.0)
	eq(seen[0], 2, "spinta di nuovo")
	await _stick(0.0)


func test_options_do_not_change_it() -> void:
	var title := await _start()
	title._open(true)
	title._options.import_button.grab_focus()
	await _key(KEY_RIGHT)
	eq(title.choice.chosen, "arthur", "scelto")
	check(not title.choice.is_visible_in_tree(), "nascosta con le Opzioni")
	title._open(false)
	check(title.choice.is_visible_in_tree(), "torna con il menu")


func test_hidden_while_confirming() -> void:
	var title := await _start()
	title.new_button.pressed.emit()
	await _key(KEY_RIGHT)
	check(title.confirm.visible, "chiede conferma")
	check(not title.choice.is_visible_in_tree(), "nascosta")
	eq(title.choice.chosen, "arthur", "scelto")


## Mentre la partita parte non si cambia più: si vedrebbe un personaggio e si giocherebbe con l'altro.
func test_arrows_rest_while_the_game_starts() -> void:
	var title := await _start()
	title.continue_button.pressed.emit()
	title.choice.arrows[1].pressed.emit()
	eq(title.choice.chosen, "arthur", "scelto")
	await _playing()


## Su un telefono i tasti non servono, nemmeno prima del primo tocco.
func test_no_keys_for_who_plays_with_fingers() -> void:
	var title := await _start()
	check(title.choice._controls.visible, "con la tastiera si vedono")
	RoomManager.touch.in_use = true
	await frames(2)
	check(not title.choice._controls.visible, "si gioca con le dita")
	RoomManager.touch.in_use = false
	Input.emulate_touch_from_mouse = true
	check(DisplayServer.is_touchscreen_available(), "schermo da toccare")
	await frames(2)
	check(not title.choice._controls.visible, "lo schermo si tocca, ma nessuno l'ha ancora toccato")
	Input.emulate_touch_from_mouse = false


## Il browser prepara i materiali di un personaggio la prima volta che lo disegna: meglio mentre il titolo si apre.
func test_the_others_are_drawn_once_while_opening() -> void:
	await _start()
	var title: TitleScreen = load("res://ui/title.tscn").instantiate()
	add_child(title)
	eq(_hidden_mages(title), 1, "Ambrosius, minuscolo dentro Arthur")
	await frames(60)
	eq(_hidden_mages(title), 0, "poi sparisce")


func _hidden_mages(title: TitleScreen) -> int:
	return title.get_node("Knight").get_children().filter(func(node: Node) -> bool:
		return node.scene_file_path == Character.make("mago").model.resource_path and (node as Node3D).scale.x < 0.01).size()


## Copiare il codice rilegge la partita dal file.
func test_copying_the_code_keeps_the_choice() -> void:
	var title := await _start()
	await _key(KEY_RIGHT)
	check(title._options.code() != "", "c'è un codice")
	title.continue_button.pressed.emit()
	await _playing()
	eq(RoomManager.hero.character.id, "mago", "si gioca con lui")


func test_new_game_is_always_arthur() -> void:
	RoomManager.start_room = ROOM
	var title := await _start("mago")
	title.new_button.pressed.emit()
	title.confirm_button.pressed.emit()
	await _until(func() -> bool: return RoomManager.screen is Prologue)
	(RoomManager.screen as Prologue).skip()
	await _playing()
	eq(RoomManager.hero.character.id, "arthur", "eroe")
	eq(Character.owned_actions("arthur"), [] as Array[String], "senza armi")
	RoomManager.start_room = "res://rooms/radura.tscn"


## Un personaggio che questa versione non conosce si vede come Arthur, ma nel file resta lui.
func test_unknown_character_survives() -> void:
	var title := await _start("ranger")
	eq(_shown(title), Character.make("arthur").model, "figura")
	eq(title.continue_button.text, "Continua come Arthur", "voce")
	title.continue_button.pressed.emit()
	await _playing()
	eq(saved().character, "ranger", "nel file")


## Si vede Arthur, quindi il primo passo deve portare a un altro.
func test_first_step_from_an_unknown_character_shows() -> void:
	var title := await _start("ranger")
	await _key(KEY_RIGHT)
	eq(title.choice.chosen, "mago", "destra")


## Chi non è ancora libero si intravede e basta: né nome né scelta.
func test_locked_friend_is_a_dark_shape() -> void:
	var title := await _start("arthur", ["sword"])
	eq(title.choice.shades.size(), 1, "una sagoma")
	for shade: CharacterVisual in title.choice.shades:
		eq(shade.model, Character.make("mago").model, "di Ambrosius")
		check(shade.is_visible_in_tree(), "si vede")
		var meshes := shade.find_children("*", "MeshInstance3D", true, false)
		check(not meshes.is_empty(), "ha un corpo")
		for mesh: MeshInstance3D in meshes:
			var ink := mesh.material_override as StandardMaterial3D
			check(ink != null and ink.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "tutta scura: " + mesh.name)
	check(title.choice.arrows.is_empty(), "niente frecce")
	eq(title.continue_button.text, "Continua", "voce")
	for label: Label in title.find_children("*", "Label", true, false):
		check("Ambrosius" not in label.text, "il nome non si dice")


func test_nothing_to_choose_when_alone() -> void:
	var title := await _start("arthur", ["sword"])
	await _key(KEY_RIGHT)
	eq(title.choice.chosen, "arthur", "scelto")


func test_no_shapes_once_free() -> void:
	var title := await _start()
	eq(title.choice.shades.size(), 0, "sagome")


## Quello che è rimasto in memoria da prima non vale se non c'è una partita da riprendere.
func test_without_a_save_only_arthur() -> void:
	for text: String in ["", "{rotto"]:
		GameState.save_enabled = false
		GameState.set_flag("mago")
		GameState.character = "mago"
		if text != "":
			write_save(text)
		await RoomManager.show_title()
		var title := RoomManager.screen as TitleScreen
		eq(_shown(title), Character.make("arthur").model, "figura")
		check(title.choice.shades.is_empty() and title.choice.arrows.is_empty(), "nessun altro")
		check(not title.continue_button.visible, "non si continua")


## Una partita salvata, poi il gioco riaperto da capo sul titolo.
func _start(who := "arthur", flags: Array[String] = ["sword", "hammer", "mago"]) -> TitleScreen:
	for id in flags:
		GameState.set_flag(id)
	GameState.set_checkpoint(ROOM, "checkpoint")
	GameState.character = who
	GameState.save_game()
	GameState.new_game()
	await RoomManager.show_title()
	return RoomManager.screen as TitleScreen


func _shown(title: TitleScreen) -> PackedScene:
	return (title.get_node("Knight") as CharacterVisual).model


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func _stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	Input.parse_input_event(event)
	await frames(1)


func _playing() -> void:
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)


func _until(done: Callable) -> void:
	for i in 400:
		if done.call():
			return
		await get_tree().physics_frame
