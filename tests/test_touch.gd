extends TestCase
## I tasti a schermo: compaiono con il tocco, muovono l'eroe vero, spariscono con la tastiera.

const ROOM := "res://tests/fixtures/room_a.tscn"


func test_hidden_until_someone_touches() -> void:
	await _play()
	check(not _pad().is_shown(), "senza tocco non ci sono")
	_touch(0, Vector2(640, 200), true)
	await frames(2)
	check(_pad().is_shown(), "al primo tocco compaiono")
	_key(KEY_D)
	await frames(2)
	check(not _pad().is_shown(), "con la tastiera spariscono")


func test_run_and_jump_together() -> void:
	await _play()
	var start := RoomManager.hero.position
	_touch(0, _pad().center("right"), true)
	await frames(20)
	check(RoomManager.hero.position.x > start.x + 1.0, "corre")
	_touch(1, _pad().center("jump"), true)
	await frames(8)
	check(RoomManager.hero.position.y > start.y + 0.8, "salta")
	check(RoomManager.hero.velocity.x > 5.0, "mentre corre")
	_touch(1, _pad().center("jump"), false)
	_touch(0, _pad().center("right"), false)
	await frames(2)
	check(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("jump"), "tasti lasciati")


func test_finger_slides_from_one_arrow_to_the_other() -> void:
	await _play()
	_touch(0, _pad().center("right"), true)
	await frames(2)
	_drag(0, _pad().center("left"))
	await frames(2)
	check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "dall'altra parte")
	_touch(0, _pad().center("left"), false)


func test_two_fingers_on_one_button_release_once() -> void:
	await _play()
	for finger in 2:
		_touch(finger, _pad().center("right"), true)
	await frames(2)
	_touch(0, _pad().center("right"), false)
	await frames(2)
	check(Input.is_action_pressed("move_right"), "un dito c'è ancora")
	_touch(1, _pad().center("right"), false)
	await frames(2)
	check(not Input.is_action_pressed("move_right"), "nessun dito")


func test_weapons_appear_when_found() -> void:
	await _play()
	_touch(0, Vector2(640, 200), true)
	_touch(0, Vector2(640, 200), false)
	await frames(2)
	check("sword" not in _pad().visible_buttons() and "hammer" not in _pad().visible_buttons(), "senza armi")
	GameState.set_flag("sword")
	check("sword" in _pad().visible_buttons() and "hammer" not in _pad().visible_buttons(), "solo la spada")
	RoomManager.equip_hero()
	_touch(0, _pad().center("sword"), true)
	await frames(3)
	check(RoomManager.hero._attack == Hero.sword_attack, "colpisce")
	_touch(0, _pad().center("sword"), false)


func test_pause_button_lets_go_of_everything() -> void:
	await _play()
	_touch(0, _pad().center("right"), true)
	await frames(2)
	_touch(1, _pad().center("pause"), true)
	await frames(3)
	check(get_tree().paused, "in pausa")
	check(not _pad().is_shown(), "i tasti spariscono sotto il menu")
	check(not Input.is_action_pressed("move_right"), "e non restano premuti")
	RoomManager.resume()
	await frames(3)
	check(_pad().is_shown(), "poi tornano")


func test_holding_an_arrow_survives_the_door() -> void:
	await _play()
	_touch(0, _pad().center("right"), true)
	await frames(2)
	await RoomManager.go_to("res://tests/fixtures/room_b.tscn", "", false)
	check(Input.is_action_pressed("move_right"), "chi corre continua a correre")
	_touch(0, _pad().center("right"), false)


func test_words_follow_the_hands() -> void:
	eq(TouchPad.words("Premi J", "Tocca la spada"), "Premi J", "tastiera")
	RoomManager.touch.in_use = true
	eq(TouchPad.words("Premi J", "Tocca la spada"), "Tocca la spada", "tocco")


func test_inscriptions_stay_between_the_buttons() -> void:
	await _play()
	RoomManager.touch.in_use = true
	RoomManager.hud.show_lore("Mille soldati difesero queste mura dalla notte.")
	await frames(3)
	var panel := RoomManager.hud._lore.get_global_rect()
	check(panel.position.x >= _pad().center("right").x + _pad().radius("right"), "a destra delle frecce")
	check(panel.end.x <= _pad().center("sword").x - _pad().radius("sword"), "a sinistra della spada")


func test_buttons_never_overlap() -> void:
	for id in ["sword", "hammer"]:
		GameState.set_flag(id)
	await _play()
	RoomManager.touch.in_use = true
	var names := _pad().visible_buttons()
	eq(names.size(), 6, "tutti")
	for a: String in names:
		for b: String in names:
			if a < b:
				check(_pad().center(a).distance_to(_pad().center(b)) > _pad().radius(a) + _pad().radius(b), "%s e %s" % [a, b])


func test_sideways_only() -> void:
	check(TouchPad.is_upright(Vector2(390, 844)), "telefono in piedi")
	check(not TouchPad.is_upright(Vector2(844, 390)), "telefono di lato")


func test_render_scale() -> void:
	eq(Settings.render_scale(720.0, true), 1.0, "schermo piccolo: tutto")
	eq(Settings.render_scale(1600.0, true), 0.5, "telefono molto fitto: metà")
	check(Settings.render_scale(1600.0, false) > 0.5, "un computer regge di più")


func _play() -> void:
	await RoomManager.go_to(ROOM, "", true)
	await frames(10)


func _pad() -> TouchPad:
	return RoomManager.touch


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = get_tree().root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = get_tree().root.get_final_transform() * at
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
