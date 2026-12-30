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


## Un colpo e va in pezzi; il martello invece lo fa volare, e se incontra il boss lo ferisce.
func test_hammer_throws_skeletons_at_the_boss() -> void:
	await _play()
	var arena := _arena()
	var near := _skeleton(arena.hero.position + Vector3(0.0, 0.0, -1.6))
	arena.strike(arena.hero.position, Vector3.FORWARD, arena.hero.COMBO[0])
	check(near not in arena.mobs, "un fendente basta")
	eq(arena.kills, 1, "contato")
	var bowl := _skeleton(arena.boss.position + Vector3(0.0, 0.0, 5.0))
	var life: int = arena.boss.health.points
	arena.strike(bowl.position + Vector3(0.0, 0.0, 1.5), Vector3.FORWARD, arena.hero.HAMMER)
	await _until(func() -> bool: return arena.mobs.is_empty() or arena.boss.health.points < life)
	check(arena.boss.health.points < life, "lanciato contro il boss")


## La guardia rotta lo mette in ginocchio, e lì ogni colpo vale il doppio.
func test_broken_guard_opens_the_boss() -> void:
	await _play()
	var arena := _arena()
	arena.boss.take_hit(10, 999.0)
	await _until(func() -> bool: return arena.boss.open)
	check(arena.boss.open, "in ginocchio")
	var life: int = arena.boss.health.points
	arena.hit_boss(100, 0.0, Vector3.UP, true)
	check(life - arena.boss.health.points > 180, "danni doppi")


## I colpi del boss travolgono anche i suoi.
func test_boss_blows_smash_his_own() -> void:
	await _play()
	var arena := _arena()
	var fool := _skeleton(Vector3(8.0, 0.0, 0.0))
	arena.mark(Mark.Kind.CERCHIO, fool.position, Vector3.BACK, 2.0, 0.0, 0.05, 2)
	await frames(8)
	check(not is_instance_valid(fool) or not fool.is_up(), "travolto")


func test_fury_clears_the_arena_and_hurts_nobody_twice() -> void:
	await _play()
	var arena := _arena()
	arena.hero.gain(999.0)
	check(arena.hero.is_fury_ready(), "furia piena")
	for i in 4:
		_skeleton(arena.hero.position + Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, i))
	arena.strike(arena.hero.position, Vector3.FORWARD, arena.hero.FURY)
	check(arena.mobs.all(func(m: Node3D) -> bool: return not m.is_up() or m.position.distance_to(arena.hero.position) > 8.0), "nessuno in piedi")
	eq(arena.kills, 4, "ognuno una volta sola")


## Il rallentatore non deve restare addosso al resto del gioco.
func test_slow_motion_never_leaks_out() -> void:
	await _play()
	_arena().slow(0.2, 5.0)
	await frames(3)
	check(Engine.time_scale < 0.9, "rallenta")
	await RoomManager.reset()
	eq(Engine.time_scale, 1.0, "fuori dall'arena il tempo è normale")


## Il record nuovo non cancella quello della prova vecchia.
func test_record_keeps_the_others() -> void:
	await _play()
	var arena := _arena()
	arena.record_path = "user://arene_prova.json"
	var file := FileAccess.open(arena.record_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"scheletro": 61.5}))
	file.close()
	arena._write_record({"score": 5, "time": 9.0})
	eq(arena._records().get("scheletro"), 61.5, "quello vecchio")
	eq(int(arena._record().score), 5, "quello nuovo")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arena.record_path))


## Uno scheletro già in piedi.
func _skeleton(at: Vector3) -> Node3D:
	var arena := _arena()
	var mob: Node3D = arena.Mob.new()
	mob.arena = arena
	mob.position = at
	mob.fallen.connect(func(gone: Node3D) -> void: arena.mobs.erase(gone))
	arena.mobs.append(mob)
	arena.add_child(mob)
	mob._go(mob.State.INSEGUE)
	return mob


func _mark(kind: Mark.Kind, reach: float, width: float) -> Mark:
	var mark := Mark.new()
	mark.kind = kind
	mark.reach = reach
	mark.width = width
	return mark


func _play() -> void:
	RoomManager.screen = load(PATH).instantiate()
	RoomManager.screen.intro = false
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
