extends TestCase
## L'alba: chi la può aspettare, la scena, il ritorno al fuoco e il titolo che resta al mattino.

const HALL := "res://rooms/d2.tscn"
const WOOD := "res://rooms/bosco.tscn"
const MISSION := "res://rooms/faro_scogliera.tscn"
const ROOMS: Array[String] = ["radura", "bosco", "passo", "d1", "d2", "d3", "torre", "mura", "cripta"]
## Le righe su fondo nero, che finiscono da sole e portano al gioco.
const BLACK: Array[String] = ["res://ui/prologue.tscn", "res://ui/dawn.tscn", "res://ui/another_night.tscn"]
const MENUS: Array[String] = ["res://ui/ending.tscn", "res://ui/realm_map.tscn"]
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1560, 720)]


func test_offered_only_when_ready() -> void:
	check(await _offered(32, true, WOOD, 0.0), "accanto al fuoco, con 32 stelle e la campana")
	var menu := RoomManager.pause_menu
	eq(menu.dawn_button.text, "Aspetta l'alba", "la voce")
	eq(menu.dawn_button.get_index(), menu.sky_button.get_index() + 1, "subito dopo Il cielo")
	check(not await _offered(31, true, WOOD, 0.0), "con 31 no")
	check(not await _offered(40, false, WOOD, 0.0), "senza campana no")
	check(not await _offered(32, true, WOOD, 4.0), "lontano dal fuoco no")
	check(await _offered(32, true, MISSION, 0.0), "anche in una missione")
	GameState.set_flag(StarSky.DAWN)
	RoomManager.resume()
	RoomManager.pause()
	check(RoomManager.pause_menu.dawn_button.visible, "e si può rivedere")


func test_the_whole_dawn() -> void:
	_prepare(32)
	await RoomManager.go_to(HALL, "checkpoint", true)
	await frames(5)
	GameState.deaths = 4
	RoomManager.hero.health.damage(1)
	var before: Array = GameState._flags.keys()
	RoomManager.pause()
	RoomManager.pause_menu.dawn_button.pressed.emit()
	await _until_screen(Sunrise)
	check(not get_tree().paused, "il gioco non è più in pausa")
	eq(saved().deaths, 4, "si salva prima di cominciare")
	_sunrise().skip()
	await frames(3)
	eq(_sunrise().heading(), "Venne il mattino", "titolo")
	eq(_buttons().map(func(button: Button) -> String: return button.text), ["Torna al fuoco"], "un pulsante solo")
	eq(get_viewport().gui_get_focus_owner(), _sunrise().back_button, "ed è scelto")
	check(StarSky.DAWN in saved().flags, "l'alba è salvata")
	_sunrise().back_button.pressed.emit()
	await _until_screen(AnotherNight)
	eq((RoomManager.screen as AnotherNight).lines(), ["Poi venne un'altra notte, come deve essere."] as Array[String], "la riga su nero")
	eq(Backdrop.shown_dawn, 0.0, "il mattino è passato")
	(RoomManager.screen as AnotherNight).skip()
	await _until_playing()
	eq(RoomManager.current_room.scene_file_path, HALL, "stessa stanza")
	check(RoomManager.near_fire(), "stesso fuoco")
	eq([Backdrop.shown_night, Backdrop.shown_dawn], [1.0, 0.0], "di notte")
	eq(GameState._flags.keys(), before + [StarSky.DAWN], "gli stessi progressi, più uno")
	eq(GameState.deaths, 4, "la partita continua")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "vita piena")


## Guardata fino in fondo, senza toccare niente.
func test_the_sky_turns_and_the_sun_rises() -> void:
	await _open(40)
	var sunrise := _sunrise()
	var sky := _sky()
	var giants := sunrise.find_children("*", "Colossus", true, false)
	eq([_backdrop().night, _backdrop().dawn, sky.turn, sky.strength], [1.0, 0.0, 0.0, 1.0], "notte piena")
	eq(sky.lit_ids().size(), 40, "con tutte le sue stelle")
	check(giants.all(func(giant: Colossus) -> bool: return giant.sleep == 1.0), "il colosso dorme")
	var said: Array[String] = []
	var dawn_at := -1.0
	var awake_at := -1.0
	for i in 60 * 45:
		if sunrise._words.modulate.a > 0.5 and sunrise._words.text not in said:
			said.append(sunrise._words.text)
			if said.size() == 1:
				eq(_backdrop().night, 1.0, "la prima riga è ancora di notte")
		if dawn_at < 0.0 and _backdrop().dawn == 1.0:
			dawn_at = sky.turn / 25.0
		if awake_at < 0.0 and giants[0].sleep < 1.0:
			awake_at = sky.turn / 25.0
		if sunrise._panel.visible:
			break
		check(not GameState.has_flag(StarSky.DAWN), "prima dei conti non è segnata")
		if not failures.is_empty():
			return
		await get_tree().physics_frame
	eq(said, sunrise.lines(), "le tre righe, in ordine")
	check(dawn_at > 0.0 and dawn_at <= 0.5, "i colori del mattino arrivano entro la metà: %.2f" % dawn_at)
	check(awake_at > 0.5 and awake_at < 0.9, "il colosso si sveglia verso la fine: %.2f" % awake_at)
	_check_morning("alla fine")
	check(GameState.has_flag(StarSky.DAWN), "segnata con i conti")


## Prima della prima riga, durante, mentre il cielo gira, mentre il colosso si sveglia, all'ultima riga.
func test_skipping_at_any_moment() -> void:
	for wait: int in [0, 120, 500, 1080, 1300]:
		await _open(32)
		await frames(wait)
		_sunrise().skip()
		_sunrise().skip()
		check(_sunrise()._panel.visible and _sunrise().back_button.has_focus(), "dopo %d passi: i conti" % wait)
		check(GameState.has_flag(StarSky.DAWN), "dopo %d passi: segnata" % wait)
		await frames(40)
		_check_morning("dopo %d passi" % wait)
		await frames(240)
		_check_morning("dopo %d passi, e resta così" % wait)
		check(_sunrise()._words.modulate.a == 0.0, "dopo %d passi: nessuna riga sotto i conti" % wait)


func test_every_device_can_skip() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = Vector2(640, 300)
	var finger := InputEventScreenTouch.new()
	finger.position = Vector2(640, 300)
	for event: InputEvent in [key, pad, mouse, finger]:
		await _open(32)
		await frames(125)
		check(not _sunrise()._panel.visible, "%s: ancora in corso" % event.get_class())
		for down: bool in [true, false]:
			event.pressed = down
			Input.parse_input_event(event.duplicate())
			await frames(2)
		check(RoomManager.screen is Sunrise and _sunrise()._panel.visible, "%s: salta ai conti" % event.get_class())
		check(not RoomManager.transitioning, "%s: e non preme altro" % event.get_class())


func test_the_last_line_needs_forty() -> void:
	await _open(39)
	eq(_sunrise().lines(), ["Arthur aspettò il mattino.", "E il mattino venne."] as Array[String], "con 39")
	await _open(40)
	eq(_sunrise().lines(), ["Arthur aspettò il mattino.", "E il mattino venne.", "In cielo non manca più nessuna stella."] as Array[String], "con 40")


func test_who_waited() -> void:
	for who: String in ["mago", "arthur"]:
		for full: bool in [false, true]:
			_prepare(40 if full else 32)
			GameState.set_flag("mago")
			GameState.character = who
			await RoomManager.wait_for_dawn()
			var figure: CharacterVisual = _sunrise().get_node("Knight")
			eq(figure.model, Character.make(who).model, who + ": sulla riva")
			eq(_sunrise().lines()[0], "%s aspettò il mattino." % ("Ambrosius" if who == "mago" else "Arthur"), who + ": nella riga")
			var cape: MeshInstance3D = figure.find_children("*_Cape", "MeshInstance3D", true, false)[0]
			eq(cape.material_override, CharacterVisual.STAR_CLOAK if full else null, "%s: mantello di stelle solo con La Campana" % who)


func test_quitting_before_the_sun() -> void:
	await _open(32)
	await frames(600)
	RoomManager.reset()
	GameState.new_game()
	check(GameState.load_game() and StarSky.lit() == 32, "la partita c'è")
	check(not GameState.has_flag(StarSky.DAWN), "il sole non è sorto")
	await RoomManager.wait_for_dawn()
	check(RoomManager.screen is Sunrise, "la scena si può rifare")


func test_waiting_needs_a_ready_sky() -> void:
	_prepare(31)
	await RoomManager.wait_for_dawn()
	check(RoomManager.screen == null, "con 31 stelle non succede niente")
	_prepare(32)
	RoomManager.go_to(WOOD, "checkpoint", true)
	await RoomManager.wait_for_dawn()
	await _until_playing()
	check(RoomManager.screen == null and RoomManager.current_room != null, "né mentre si cambia stanza")


## Dall'editor o dal controllo della versione web: si vede tutta, ma la partita vera non si tocca.
func test_opened_alone_writes_nothing() -> void:
	GameState.set_flag("sword")
	GameState.flush()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	GameState.new_game()
	var alone: Sunrise = load("res://ui/sunrise.tscn").instantiate()
	add_child(alone)
	await frames(2)
	alone.skip()
	await frames(5)
	check(alone._panel.visible, "i conti si vedono")
	check(RoomManager.screen == null and not GameState.has_flag(StarSky.DAWN), "nessuna alba segnata")
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "partita intatta")
	alone.back_button.pressed.emit()
	await _until_screen(AnotherNight)
	(RoomManager.screen as AnotherNight).skip()
	await _until_playing()
	GameState.flush()
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "nemmeno tornando a giocare")
	alone.free()


## Finiscono senza che nessuno tocchi niente: aperte da sole non devono lasciare una partita vuota su quella vera.
func test_black_screens_opened_alone_write_nothing() -> void:
	for path in BLACK:
		_plant()
		var before := FileAccess.get_file_as_string(GameState.save_path)
		GameState.new_game()
		var alone: Prologue = load(path).instantiate()
		add_child(alone)
		await _until_playing()
		GameState.flush()
		eq(FileAccess.get_file_as_string(GameState.save_path), before, path + ": partita intatta")
		alone.free()


func test_black_screens_still_save_in_the_game() -> void:
	var rooms: Array[String] = ["radura", "bosco", "d2"]
	for i in BLACK.size():
		_plant()
		await RoomManager.show_screen(BLACK[i])
		await _until_playing()
		check("visited/" + rooms[i] in saved().flags, "%s: si salva dove si arriva, %s" % [BLACK[i], saved().flags])
		eq("sword" in saved().flags, i > 0, BLACK[i] + ": solo il prologo ricomincia da capo")
		eq("notte" in saved().flags, i == 1, BLACK[i] + ": la notte comincia solo dopo il finale")


## Finale e mappa del regno: il pulsante già scelto comincia una partita, e aperte da sole è vuota.
func test_menus_opened_alone_write_nothing() -> void:
	for path in MENUS:
		_plant()
		var before := FileAccess.get_file_as_string(GameState.save_path)
		GameState.new_game()
		add_child(load(path).instantiate())
		await _press_chosen(path)
		GameState.flush()
		eq(FileAccess.get_file_as_string(GameState.save_path), before, path + ": partita intatta")
		for left in get_children():
			left.free()


func test_menus_still_save_in_the_game() -> void:
	for path in MENUS:
		_plant()
		# Il Re è vivo: così il pulsante già scelto è lo stesso di quando il finale si apre da solo.
		GameState._flags.erase("boss")
		if path == MENUS[0]:
			await RoomManager.finish()
		else:
			await RoomManager.open_realm()
		await _press_chosen(path)
		check("visited/d2" in saved().flags and "sword" in saved().flags, "%s: si salva dove si arriva, %s" % [path, saved().flags])
		eq(saved().deaths, 7, path + ": la stessa partita")


## Preme con il tasto vero ciò che la schermata propone, e aspetta di giocare.
func _press_chosen(path: String) -> void:
	await frames(2)
	for ending: Ending in get_tree().root.find_children("*", "Ending", true, false):
		ending.skip()
		await frames(2)
	check(get_viewport().gui_get_focus_owner() is Button, path + ": un pulsante è già scelto")
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		Input.parse_input_event(key)
	await _until_playing()


## Nel browser il primo pezzo d'erba lontano dalle luci ferma il gioco, ed entra in campo a metà scena:
## lo si disegna subito, ma da lì non si deve vedere niente.
func test_the_end_of_the_scene_is_drawn_first_in_the_dark() -> void:
	for alone: bool in [false, true]:
		var how := "da sola" if alone else "dal gioco"
		_prepare(32)
		var sunrise := await _just_opened(alone)
		var from_the_end := 0
		var from_the_start := 0
		for i in 60:
			var at_the_start := _looks_from(sunrise, Sunrise.NIGHT_VIEW, Sunrise.NIGHT_TILT)
			if not _is_dark(sunrise):
				check(at_the_start, "%s: al fotogramma %d si vede da %s" % [how, i, sunrise._camera.position])
			elif at_the_start:
				from_the_start += 1
			elif _looks_from(sunrise, Sunrise.DAWN_VIEW, Sunrise.DAWN_TILT):
				from_the_end += 1
			await get_tree().process_frame
		check(from_the_end >= 2, "%s: al buio si guarda da dove si finirà, %d fotogrammi" % [how, from_the_end])
		check(from_the_start >= 1, "%s: e da dove si comincia, %d" % [how, from_the_start])
		check(not _is_dark(sunrise), how + ": poi si vede")
		check(sunrise._story.is_running(), how + ": e la scena va")
		if alone:
			sunrise.free()


func test_skipping_in_the_first_frames() -> void:
	for wait in 8:
		_prepare(32)
		var sunrise := await _just_opened(false)
		for i in wait:
			await get_tree().process_frame
		sunrise.skip()
		check(sunrise._panel.visible and sunrise.back_button.has_focus(), "al fotogramma %d: i conti" % wait)
		check(GameState.has_flag(StarSky.DAWN), "al fotogramma %d: segnata" % wait)
		await frames(60)
		check(not _is_dark(sunrise), "al fotogramma %d: si vede" % wait)
		check(_looks_from(sunrise, Sunrise.DAWN_VIEW, Sunrise.DAWN_TILT), "al fotogramma %d: da %s" % [wait, sunrise._camera.position])
		_check_morning("al fotogramma %d" % wait)


## L'alba appena messa in scena, senza aspettare che finisca di comparire.
func _just_opened(alone: bool) -> Sunrise:
	if alone:
		var sunrise: Sunrise = load("res://ui/sunrise.tscn").instantiate()
		add_child(sunrise)
		return sunrise
	RoomManager.wait_for_dawn()
	while not RoomManager.screen is Sunrise:
		await get_tree().process_frame
	return _sunrise()


func _looks_from(sunrise: Sunrise, view: Vector3, tilt: float) -> bool:
	return sunrise._camera.position.is_equal_approx(view) and is_equal_approx(sunrise._camera.rotation_degrees.x, tilt)


## Vero se la scena è tutta coperta di nero. Il velo di chi cambia schermata non conta: comincia subito ad andarsene.
func _is_dark(sunrise: Sunrise) -> bool:
	return sunrise.find_children("*", "ColorRect", true, false).any(func(cover: ColorRect) -> bool:
		return cover.is_visible_in_tree() and cover.color.a == 1.0 and cover.get_global_rect().encloses(get_viewport().get_visible_rect()))


func test_numbers() -> void:
	_prepare(32)
	GameState.play_time = 125.0
	GameState.deaths = 3
	for id: String in ["heart", "heart_cripta", "heart_lume"]:
		GameState.set_flag(id)
	await RoomManager.wait_for_dawn()
	eq(_sunrise().stats(), {"Tempo": "2:05", "Cadute in battaglia": "3", "Cuori antichi": "3 / 4", "Stelle": "32 / 40", "Costellazioni": "4 / 5"}, "conti")


func test_title_at_dawn() -> void:
	GameState.set_flag(StarSky.DAWN)
	await RoomManager.show_title()
	eq([_backdrop().dawn, _backdrop().night, Backdrop.shown_dawn], [1.0, 0.0, 1.0], "chi ha visto l'alba")
	var sky := (_backdrop().get_node("WorldEnvironment") as WorldEnvironment).environment.sky
	check(sky.process_mode != Sky.PROCESS_MODE_REALTIME, "il cielo fermo si calcola una volta sola")
	RoomManager.reset()
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(GameState.save_path + suffix)
	check(GameState.has_flag(StarSky.DAWN), "l'alba è rimasta solo in memoria")
	await RoomManager.show_title()
	eq([_backdrop().dawn, Backdrop.shown_dawn], [0.0, 0.0], "senza una partita è il tramonto")


func test_rooms_stay_dark() -> void:
	GameState.set_flag("notte")
	GameState.set_flag(StarSky.DAWN)
	await RoomManager.show_title()
	eq(Backdrop.shown_dawn, 1.0, "il titolo è all'alba")
	for room in ROOMS:
		await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
		var backdrop: Backdrop = RoomManager.current_room.get_node("Backdrop")
		eq([backdrop.night, backdrop.dawn, Backdrop.shown_night, Backdrop.shown_dawn], [1.0, 0.0, 1.0, 0.0], room)


## Il mattino pesa solo quanto la notte se n'è andata.
func test_night_hides_the_dawn() -> void:
	var backdrop: Backdrop = load("res://world/scenery/backdrop.tscn").instantiate()
	add_child(backdrop)
	var sun: DirectionalLight3D = backdrop.get_node("Sun")
	var world: WorldEnvironment = backdrop.get_node("WorldEnvironment")
	var sunset := sun.light_color
	backdrop.night = 1.0
	var moonlit: Array = [sun.light_color, sun.light_energy, world.environment.fog_light_color, world.environment.ambient_light_color]
	backdrop.dawn = 1.0
	eq([sun.light_color, sun.light_energy, world.environment.fog_light_color, world.environment.ambient_light_color], moonlit, "di notte non cambia niente")
	backdrop.night = 0.0
	check(sun.light_color.is_equal_approx(Backdrop.DAWN_SUN), "sole del mattino")
	check(world.environment.fog_light_color.is_equal_approx(Backdrop.DAWN_FOG), "aria del mattino")
	check(world.environment.ambient_light_color.is_equal_approx(Backdrop.DAWN_AMBIENT), "luce del mattino")
	backdrop.dawn = 0.0
	eq(sun.light_color, sunset, "di nuovo tramonto")
	backdrop.dawn = 1.0
	backdrop.free()
	eq(Backdrop.shown_dawn, 0.0, "e non resta a chi viene dopo")


## Tutte le voci insieme: sette, perché Viaggia e Lascia la missione non ci sono mai tutte e due.
func test_full_pause_menu_fits() -> void:
	var window := get_window().size
	check(await _offered(32, true, WOOD, 0.0), "pronti")
	GameState.set_flag("mago")
	RoomManager.resume()
	RoomManager.pause()
	for size in SCREENS:
		get_window().size = size
		await frames(2)
		var menu := RoomManager.pause_menu
		var entries := menu._menu.get_children().filter(func(button: Control) -> bool: return button.visible)
		eq(entries.size(), 7, "%s: voci" % size)
		var controls: Array = menu.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text.begins_with(PauseMenu.CONTROLS))
		eq(controls.size(), 1, "la riga dei comandi")
		var map: Control = menu.find_children("*", "WorldMap", true, false)[0]
		for button: Button in entries:
			var area := button.get_global_rect()
			check(get_viewport().get_visible_rect().encloses(area), "%s: fuori dallo schermo, %s" % [size, button.text])
			check(area.end.y <= controls[0].get_global_rect().position.y, "%s: sui comandi, %s" % [size, button.text])
			check(not area.intersects(map.get_global_rect()), "%s: sulla mappa, %s" % [size, button.text])
	get_window().size = window


## Una partita con le prime `stars` stelle e la campana già suonata.
func _prepare(stars: int, bell := true) -> void:
	RoomManager.reset()
	GameState.new_game()
	for id: String in ["sword", "hammer", "boss", "notte"] + StarSky.ids().slice(0, stars):
		GameState.set_flag(id)
	if bell:
		GameState.set_flag(StarSky.BELL)


## Una partita avanti, già nel file.
func _plant() -> void:
	RoomManager.reset()
	GameState.save_enabled = true
	GameState.new_game()
	for id: String in ["sword", "hammer", "boss"]:
		GameState.set_flag(id)
	GameState.deaths = 7
	GameState.set_checkpoint(HALL, "checkpoint")
	GameState.flush()


func _open(stars: int) -> void:
	_prepare(stars)
	await RoomManager.wait_for_dawn()


## Vero se la pausa la offre, a `away` metri dal fuoco. La pausa resta aperta.
func _offered(stars: int, bell: bool, room: String, away: float) -> bool:
	_prepare(stars, bell)
	await RoomManager.go_to(room, "checkpoint" if room == WOOD else "scogliera_a", true)
	await frames(5)
	RoomManager.hero.appear(RoomManager.hero.position + Vector3(away, 0, 0), 1)
	await frames(5)
	RoomManager.pause()
	return RoomManager.pause_menu.dawn_button.visible


func _check_morning(moment: String) -> void:
	eq([_backdrop().night, _backdrop().dawn, _sky().turn, _sky().strength], [0.0, 1.0, 25.0, 0.0], moment + ": mattino")
	eq([Backdrop.shown_night, Backdrop.shown_dawn], [0.0, 1.0], moment + ": negli shader")
	for giant: Colossus in _sunrise().find_children("*", "Colossus", true, false):
		check(giant.sleep < 0.01 and giant.eye_light() > 1.0, "%s: il colosso è sveglio, %.2f" % [moment, giant.sleep])


func _sunrise() -> Sunrise:
	return RoomManager.screen as Sunrise


func _backdrop() -> Backdrop:
	return RoomManager.screen.get_node("Backdrop")


func _sky() -> StarField:
	return RoomManager.screen.find_children("*", "StarField", true, false)[0]


func _buttons() -> Array:
	return _sunrise().find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return not button is ScreenButton)


func _until_screen(kind: GDScript) -> void:
	await _until(func() -> bool: return is_instance_of(RoomManager.screen, kind) and not RoomManager.transitioning)


func _until_playing() -> void:
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)


func _until(done: Callable) -> void:
	# Il prologo da solo dura più di 800 passi.
	for i in 1200:
		if done.call():
			return
		await get_tree().physics_frame
	check(false, "non arriva mai")
