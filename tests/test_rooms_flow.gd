extends TestCase

const A := "res://tests/fixtures/room_a.tscn"
const B := "res://tests/fixtures/room_b.tscn"

var changes := 0


func test_exit_moves_hero_to_entry() -> void:
	await _start()
	RoomManager.hero.position.x = 18.0
	Input.action_press("move_right")
	await _until(func() -> bool: return RoomManager.current_room.scene_file_path == B)
	Input.action_release("move_right")
	await frames(3)
	eq(RoomManager.current_room.scene_file_path, B, "stanza")
	check(absf(RoomManager.hero.position.x - 2.0) < 1.0, "ingresso: x = %.1f" % RoomManager.hero.position.x)
	eq(RoomManager.hero.facing, 1, "verso")


func test_camera_is_on_hero_right_after_change() -> void:
	await _start()
	await RoomManager.go_to(B, "right")
	var hero := RoomManager.hero.position
	check(RoomManager.camera.view_rect().has_point(Vector2(hero.x, hero.y)), "inquadrato subito")
	check(RoomManager.camera.current, "è la telecamera attiva")


func test_only_one_world_environment() -> void:
	await _start()
	await RoomManager.go_to(B, "left")
	eq(get_tree().root.find_children("*", "WorldEnvironment", true, false).size(), 1, "un solo ambiente")
	eq(get_tree().get_nodes_in_group("hero").size(), 1, "un solo eroe")


func test_health_kept_between_rooms() -> void:
	await _start()
	RoomManager.hero.health.damage(2)
	await RoomManager.go_to(B, "left")
	eq(RoomManager.hero.health.points, 4, "vita conservata")


func test_enemies_return_unless_flagged() -> void:
	await _start(B)
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.take_hit(Hit.new(9, Hit.Type.SWORD, 0.0))
	await RoomManager.go_to(A, "start")
	await RoomManager.go_to(B, "left")
	await frames(2)
	var names := get_tree().get_nodes_in_group("enemies").map(func(e: Node) -> String: return e.name)
	eq(names, ["Ghost"], "torna solo quello comune")


func test_death_respawns_full_health() -> void:
	await _start()
	GameState.set_flag("sword")
	GameState.set_checkpoint(B, "right")
	RoomManager.hero.health.damage(99)
	await _until(func() -> bool: return RoomManager.current_room.scene_file_path == B and not RoomManager.transitioning, 200)
	eq(RoomManager.current_room.scene_file_path, B, "stanza del checkpoint")
	eq(RoomManager.hero.health.points, 6, "vita piena")
	eq(GameState.deaths, 1, "morti")
	check(GameState.has_flag("sword"), "progressi conservati")
	await frames(3)
	eq(RoomManager.hero.visual.base, &"Idle_A", "è di nuovo in piedi")


func test_fall_costs_one_and_returns_to_safe() -> void:
	await _start()
	RoomManager.hero.position.x = 15.0
	await frames(30)
	RoomManager.hero.position = Vector3(23, 1, 0)
	await _until(func() -> bool: return RoomManager.hero.health.points == 5)
	await frames(5)
	eq(RoomManager.hero.health.points, 5, "costa mezzo cuore")
	check(absf(RoomManager.hero.position.x - 15.0) < 0.5 and RoomManager.hero.is_on_floor(), "sul terreno sicuro: %s" % RoomManager.hero.position)


func test_fall_with_last_point_is_one_death() -> void:
	await _start()
	RoomManager.hero.health.damage(5)
	RoomManager.hero.position = Vector3(23, 1, 0)
	await frames(260)
	eq(GameState.deaths, 1, "una sola morte")
	eq(RoomManager.hero.health.points, 6, "ripartito")


## I muri della Torre finiscono alla quota del tetto: ci si cammina sopra, e fuori ci sono 50 metri di caduta
## in cui tenendo premuto si va lontano.
func test_walking_off_the_tower_roof_comes_back() -> void:
	for id: String in ["sword", "hammer", "boss", "notte"]:
		GameState.set_flag(id)
	for walk: Array in [[4.6, KEY_A], [20.4, KEY_D]]:
		await RoomManager.go_to("res://rooms/torre.tscn", "checkpoint", true)
		var hero := RoomManager.hero
		var bounds := RoomManager.current_room.bounds
		hero.appear(Vector3(walk[0], 42.0, 0.0), 1)
		await frames(5)
		check(hero.is_on_floor(), "si parte dal tetto")
		var fell := [false]
		var on_fall := func() -> void: fell[0] = true
		hero.fell.connect(on_fall)
		_key(walk[1], true)
		var lowest := hero.position.y
		for i in 600:
			await get_tree().physics_frame
			lowest = minf(lowest, hero.position.y)
			if fell[0]:
				break
		_key(walk[1], false)
		hero.fell.disconnect(on_fall)
		var way := OS.get_keycode_string(walk[1])
		check(fell[0], "%s: cade per sempre, è a %s" % [way, hero.position])
		check(lowest < bounds.position.y, "%s: è caduto fuori dalla stanza, fino a %.1f" % [way, lowest])
		await frames(30)
		check(hero.is_on_floor() and absf(hero.position.y - 42.0) < 0.2, "%s: di nuovo sul tetto, %s" % [way, hero.position])
		eq(hero.health.points, hero.health.max_points - 1, way + ": costa mezzo cuore")


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func test_second_exit_during_fade_ignored() -> void:
	await _start()
	RoomManager.room_changed.connect(_count)
	RoomManager.go_to(B, "left")
	RoomManager.go_to(A, "start")
	await frames(60)
	RoomManager.room_changed.disconnect(_count)
	eq(changes, 1, "cambi")
	eq(RoomManager.current_room.scene_file_path, B, "vince la prima")


func test_no_damage_during_fade() -> void:
	await _start()
	RoomManager.go_to(B, "left")
	await frames(3)
	eq(RoomManager.hero.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0)), Hit.Result.IGNORED, "colpo durante il velo")
	await frames(60)


func test_missing_room_falls_back_to_start() -> void:
	RoomManager.start_room = A
	GameState.set_flag("hammer")
	GameState.set_checkpoint("res://rooms/che_non_esiste.tscn", "boh")
	await RoomManager.start_from_save()
	eq(RoomManager.current_room.scene_file_path, A, "stanza iniziale")
	check(RoomManager.hero.has_hammer, "progressi intatti")


func test_missing_entry_uses_first_entry() -> void:
	await _start(A, "inesistente")
	check(absf(RoomManager.hero.position.x - 4.0) < 0.5, "x = %.1f" % RoomManager.hero.position.x)


func test_adopted_room_does_not_touch_save() -> void:
	GameState.set_flag("heart")
	GameState.flush()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	var room: Room = load(A).instantiate()
	add_child(room)
	await frames(3)
	eq(RoomManager.current_room, room, "stanza adottata")
	check(RoomManager.hero.has_sword and RoomManager.hero.has_hammer, "armi in mano")
	GameState.set_flag("prova")
	await frames(2)
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "salvataggio identico")


func _start(room := A, entry := "start") -> void:
	RoomManager.start_room = A
	await RoomManager.go_to(room, entry, true)
	await frames(2)


func _until(done: Callable, limit := 120) -> void:
	for i in limit:
		if done.call():
			return
		await frames(1)


func _count(_room: Room) -> void:
	changes += 1


## Due stanze in sottofondo che compilano script si possono aspettare a vicenda per sempre:
## tutti gli script devono essere pronti prima del primo caricamento parallelo.
func test_scripts_are_ready_before_background_loading() -> void:
	var seen: Dictionary[String, bool] = {}
	for file in DirAccess.get_files_at("res://rooms"):
		if file.ends_with(".tscn"):
			_collect("res://rooms/" + file, seen)
	var cold := seen.keys().filter(func(path: String) -> bool: return path.ends_with(".gd") and not ResourceLoader.has_cached(path))
	check(seen.size() > 20 and cold.is_empty(), "ancora da compilare: %s" % [cold])


func _collect(path: String, seen: Dictionary[String, bool]) -> void:
	if path in seen:
		return
	seen[path] = true
	if path.ends_with(".tscn"):
		for dependency in ResourceLoader.get_dependencies(path):
			_collect(dependency.get_slice("::", 2) if "::" in dependency else dependency, seen)
