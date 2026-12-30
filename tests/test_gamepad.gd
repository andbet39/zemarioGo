extends TestCase
## Col gamepad le voci si premono con il tasto in basso (A, o la croce), che è anche quello del salto.
## Quello a destra (B, o il cerchio) torna indietro.

const WOOD := "res://rooms/bosco.tscn"
const HALL := "res://rooms/d2.tscn"
const TOWER := "res://rooms/torre.tscn"


func test_the_pause_menu() -> void:
	await _play(WOOD, ["notte"])
	RoomManager.pause()
	await frames(2)
	RoomManager.pause_menu.sky_button.grab_focus()
	await _a()
	check(RoomManager.pause_menu.sky_page.visible, "A apre la pagina del cielo")


func test_the_fire_list() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint(HALL, "checkpoint")
	await RoomManager.open_realm()
	var map := RoomManager.screen as RealmMap
	map.button_of("regno").grab_focus()
	await _a()
	check(map.fire_list.visible, "A sul luogo apre la lista")
	if not map.fire_list.visible:
		return
	(map.fire_list.get_children().back() as Button).grab_focus()
	await _a()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	eq(GameState.checkpoint_room, TOWER, "A sul fuoco parte")


func test_back_to_the_fire_after_the_dawn() -> void:
	for id: String in ["sword", "hammer", "boss", "notte", StarSky.BELL] + StarSky.ids().slice(0, StarSky.DAWN_STARS):
		GameState.set_flag(id)
	await RoomManager.wait_for_dawn()
	(RoomManager.screen as Sunrise).skip()
	await frames(3)
	await _a()
	await _until(func() -> bool: return RoomManager.screen is AnotherNight and not RoomManager.transitioning)


## Chi chiude la pausa con A non deve ritrovarsi in aria.
func test_resuming_does_not_jump() -> void:
	await _play(WOOD)
	var hero := RoomManager.hero
	check(hero.is_on_floor(), "si parte da terra")
	var height := hero.position.y
	RoomManager.pause()
	await frames(2)
	eq(get_viewport().gui_get_focus_owner(), RoomManager.pause_menu.resume_button, "la pausa si apre su Riprendi")
	_pad(true)
	await frames(6)
	_pad(false)
	var highest := height
	for i in 20:
		await get_tree().physics_frame
		highest = maxf(highest, hero.position.y)
	check(RoomManager.pause_menu == null and not get_tree().paused, "A riprende il gioco")
	check(highest < height + 0.05, "l'eroe è saltato di %.2f" % (highest - height))
	# Lo stesso tasto, a gioco ripreso, salta: altrimenti la prova sopra non direbbe niente.
	_pad(true)
	await frames(10)
	check(hero.position.y > height + 0.5, "in gioco A salta")
	_pad(false)


## Il primo finale: chi arriva saltando non lo butta via, poi A lo salta come Invio.
func test_the_first_ending() -> void:
	await RoomManager.finish()
	var ending := RoomManager.screen as Ending
	await _a()
	check(not ending._over, "nei primi due secondi no")
	await frames(150)
	await _a()
	check(ending._over, "poi sì")


func test_b_closes_the_fire_list_first() -> void:
	for id: String in ["notte", "fuoco/torre"]:
		GameState.set_flag(id)
	GameState.set_checkpoint(HALL, "checkpoint")
	await RoomManager.open_realm()
	var map := RoomManager.screen as RealmMap
	map.choose("regno")
	await frames(2)
	check(map.fire_list.visible, "la lista è aperta")
	await _b()
	check(not map.fire_list.visible, "B chiude la lista")
	check(RoomManager.screen == map and not RoomManager.transitioning, "e resta sulla mappa")
	eq(get_viewport().gui_get_focus_owner(), map.button_of("regno"), "il fuoco torna sul luogo")
	await _b()
	await _until(func() -> bool: return RoomManager.current_room != null and not RoomManager.transitioning)
	eq(RoomManager.current_room.scene_file_path if RoomManager.current_room != null else "", HALL, "il secondo torna al gioco")


func test_b_goes_back_from_the_sky_and_from_the_pause() -> void:
	await _play(WOOD, ["notte"])
	RoomManager.pause()
	await frames(2)
	var menu := RoomManager.pause_menu
	menu.sky_button.grab_focus()
	await _a()
	check(menu.sky_page.visible, "la pagina è aperta")
	await _b()
	check(not menu.sky_page.visible and RoomManager.pause_menu == menu and get_tree().paused, "B torna alla pausa")
	eq(get_viewport().gui_get_focus_owner(), menu.sky_button, "sulla voce da cui si era partiti")
	await _b()
	check(RoomManager.pause_menu == null and not get_tree().paused, "B chiude la pausa")


func test_b_does_nothing_while_playing() -> void:
	await _play(WOOD, ["notte"])
	var at := RoomManager.hero.position
	await _b()
	await frames(20)
	check(RoomManager.pause_menu == null and not get_tree().paused, "non apre la pausa")
	check(RoomManager.screen == null and not RoomManager.transitioning, "e non porta altrove")
	check(RoomManager.hero.position.distance_to(at) < 0.01 and RoomManager.hero.is_on_floor(), "l'eroe resta dov'è")


func test_the_keyboard_still_goes_back() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	check(event.is_action("ui_cancel"), "Esc")


func test_the_keyboard_still_presses() -> void:
	for key: Key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		check(event.is_action("ui_accept"), "manca %s" % OS.get_keycode_string(key))


func _play(room: String, flags: Array = []) -> void:
	for id: String in ["sword", "hammer"] + flags:
		GameState.set_flag(id)
	await RoomManager.go_to(room, "checkpoint", true)
	await frames(30)


## Un tasto di un gamepad vero: quello in basso, se non si dice altro.
func _pad(down: bool, button := JOY_BUTTON_A) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


func _a() -> void:
	_pad(true)
	_pad(false)
	await frames(2)


func _b() -> void:
	_pad(true, JOY_BUTTON_B)
	_pad(false, JOY_BUTTON_B)
	await frames(2)


func _until(done: Callable) -> void:
	for i in 600:
		if done.call():
			return
		await get_tree().physics_frame
	check(false, "non arriva mai")
