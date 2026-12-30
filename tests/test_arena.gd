extends TestCase
## L'arena vista dall'alto: si apre dal titolo, non tocca la partita, si rifà subito, si gioca anche con le dita.

const PATH := "res://arena/arena.tscn"
const Mark := preload("res://arena/mark.gd")


func test_title_opens_it_and_back() -> void:
	await RoomManager.show_title()
	(RoomManager.screen as TitleScreen).arena_button.pressed.emit()
	await _until(func() -> bool: return _arena() != null and not RoomManager.transitioning)
	check(_arena() != null, "si apre")
	_arena().leave()
	await _until(func() -> bool: return RoomManager.screen is TitleScreen and not RoomManager.transitioning)
	check(RoomManager.screen is TitleScreen, "si torna al titolo")


func test_saved_game_is_untouched() -> void:
	GameState.set_flag("sword")
	GameState.set_checkpoint("res://tests/fixtures/room_a.tscn", "checkpoint")
	var before := saved()
	await _play()
	_arena().keep_record = false
	_arena().hero.take_hit(Vector3.ZERO, 99)
	await frames(5)
	check(not _arena().fighting, "finita")
	eq(saved(), before, "la partita è quella di prima")
	check(GameState.save_enabled, "e si può ancora salvare")


func test_again_starts_fresh() -> void:
	await _play()
	var first := _arena()
	first.keep_record = false
	first.hero.take_hit(Vector3.ZERO, 99)
	await frames(3)
	first.again()
	await frames(2)
	check(_arena() != null and not is_instance_valid(first), "un'arena nuova")
	check(_arena().hero.is_alive() and _arena().time == 0.0, "da capo")


func test_pause_stops_the_fight_and_resumes() -> void:
	await _play()
	_key(KEY_ESCAPE)
	await frames(2)
	check(get_tree().paused, "in pausa")
	var time: float = _arena().time
	await frames(15)
	eq(_arena().time, time, "il tempo è fermo")
	_key(KEY_ESCAPE)
	await frames(3)
	check(not get_tree().paused and _arena().time > time, "riprende")


func test_thumb_moves_in_every_direction() -> void:
	await _play()
	var start: Vector3 = _arena().hero.position
	_touch(0, Vector2(200, 500), true)
	_drag(0, Vector2(270, 430))
	await frames(12)
	var gone: Vector3 = _arena().hero.position - start
	check(gone.x > 0.4 and gone.z < -0.4, "in diagonale")
	_touch(1, RoomManager.touch.center("jump"), true)
	await frames(3)
	check(_arena().hero.is_dodging(), "schiva con l'altro pollice")
	_touch(1, RoomManager.touch.center("jump"), false)
	_touch(0, Vector2(270, 430), false)
	await frames(2)
	for way: StringName in [&"move_right", &"arena_up", &"jump"]:
		check(not Input.is_action_pressed(way), "%s lasciato" % way)
	_key(KEY_D)


## Quello che si vede è quello che colpisce.
func test_marks_cover_what_they_draw() -> void:
	var cone := _mark(Mark.Kind.CONO, 9.0, PI / 4.0)
	check(cone.contains(Vector3(0, 0, 5)) and not cone.contains(Vector3(0, 0, -2)) and not cone.contains(Vector3(5, 0, 1)), "cono")
	var strip := _mark(Mark.Kind.STRISCIA, 10.0, 1.5)
	check(strip.contains(Vector3(1, 0, 9)) and not strip.contains(Vector3(2, 0, 5)) and not strip.contains(Vector3(0, 0, 11)), "striscia")
	var ring := _mark(Mark.Kind.ANELLO, 30.0, 3.7)
	check(ring.contains(Vector3(6, 0, 0)) and not ring.contains(Vector3(2, 0, 2)), "anello")
	for mark: Mark in [cone, strip, ring]:
		mark.free()


func test_charge_stops_at_the_pillar() -> void:
	await _play()
	var pillar: Node3D = _arena().pillars[0]
	var way := pillar.position.normalized()
	var stop: Dictionary = _arena().charge_end(Vector3.ZERO, way, 1.1)
	check(stop.pillar == pillar and stop.length < pillar.position.length(), "contro la colonna")
	_arena().break_pillar(pillar)
	stop = _arena().charge_end(Vector3.ZERO, way, 1.1)
	check(stop.pillar == null and stop.length > 12.0, "caduta la colonna, fino al bordo")


func _mark(kind: Mark.Kind, reach: float, width: float) -> Mark:
	var mark := Mark.new()
	mark.kind = kind
	mark.reach = reach
	mark.width = width
	return mark


func _play() -> void:
	RoomManager.screen = load(PATH).instantiate()
	RoomManager.add_child(RoomManager.screen)
	await _until(func() -> bool: return _arena().fighting)


func _arena() -> Node:
	return RoomManager.screen if is_instance_valid(RoomManager.screen) and RoomManager.screen.scene_file_path == PATH else null


func _until(done: Callable) -> void:
	for i in 400:
		if done.call():
			return
		await get_tree().physics_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = get_viewport().get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(event)
