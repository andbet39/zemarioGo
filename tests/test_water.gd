extends TestCase
## L'acqua della città: tre livelli, cadute, mostri che annegano, sacche d'aria, lago e riflesso.

const ROOM := "res://tests/fixtures/citta_a.tscn"
const HIGH := 0
const MID := 1
const LOW := 2


func test_level_is_saved() -> void:
	GameState.set_water(LOW)
	eq(int(saved().water), LOW, "nel file")
	GameState.water = HIGH
	GameState.load_game()
	eq(GameState.water, LOW, "ricaricato")
	GameState.new_game()
	eq(GameState.water, HIGH, "partita nuova")
	for wrong: Variant in [7, -1, "x", null]:
		write_save(JSON.stringify({"version": 2, "flags": [], "water": wrong}))
		check(GameState.load_game(), "si carica")
		check(GameState.water in [HIGH, MID, LOW], "%s diventa un livello vero" % [wrong])


func test_old_saves_start_high() -> void:
	for file in DirAccess.get_files_at("res://tests/fixtures/saves"):
		GameState.water = LOW
		install_save(file)
		check(GameState.load_game(), file)
		eq(GameState.water, HIGH, file)


func test_moves_in_three_seconds() -> void:
	await _enter("start", HIGH)
	eq(_water().level, Water.HEIGHTS[HIGH], "si parte alta")
	_water().ring(MID)
	eq(GameState.water, MID, "salvato subito")
	var steps := 0
	var last := _water().level
	while _water().is_moving() and steps < 400:
		await get_tree().physics_frame
		check(_water().level <= last, "sempre in discesa")
		last = _water().level
		steps += 1
	check(absi(steps - 180) <= 2, "tre secondi: %d passi" % steps)
	eq(_water().level, Water.HEIGHTS[MID], "arrivata")


func test_last_bell_wins() -> void:
	await _enter("start", HIGH)
	_water().ring(MID)
	await frames(60)
	_water().ring(HIGH)
	eq(GameState.water, HIGH, "salvato l'ultimo")
	var last := _water().level
	for i in 200:
		await get_tree().physics_frame
		check(absf(_water().level - last) < 0.2, "niente salti")
		last = _water().level
	eq(last, Water.HEIGHTS[HIGH], "vince l'ultima")


func test_knee_deep_is_fine_deep_is_a_fall() -> void:
	await _enter("mezzo", MID)
	var hero := RoomManager.hero
	var life := hero.health.points
	_water().fill(-5.0 + 0.9, 0.2)
	await frames(40)
	eq(hero.health.points, life, "fino alle ginocchia si cammina")
	_water().fill(-5.0 + 1.1, 0.2)
	await frames(40)
	eq(hero.health.points, life - 1, "profonda: mezzo cuore, una volta sola")
	check(not _water().is_deep(hero.position), "e si torna all'asciutto")


## Il terreno calpestato per ultimo sta per sparire: si torna su quello prima.
func test_returns_where_it_will_stay_dry() -> void:
	await _enter("start", MID)
	var hero := RoomManager.hero
	for at: Vector3 in [Vector3(4, 0, 0), Vector3(14, -5, 0)]:
		hero.appear(at, 1)
		await frames(20)
	_water().ring(HIGH)
	await frames(190)
	eq(hero.health.points, hero.health.max_points - 1, "una caduta sola")
	check(absf(hero.position.y) < 0.2 and absf(hero.position.x - 4.0) < 1.5, "sulla riva: %s" % hero.position)


func test_without_memories_goes_to_the_dry_place() -> void:
	await _enter("mezzo", MID)
	_water().ring(HIGH)
	await frames(190)
	check(RoomManager.hero.position.distance_to(Vector3(4, 0, 0)) < 0.5, "ingresso asciutto: %s" % RoomManager.hero.position)


func test_monsters_drown() -> void:
	await _enter("start", MID)
	var enemy: Enemy = _skeleton()
	check(enemy != null, "c'è")
	var drowned := [0]
	enemy.drowned.connect(func() -> void: drowned[0] += 1)
	_water().ring(HIGH)
	await frames(190)
	check(_skeleton() == null, "annegato")
	eq(drowned[0], 1, "una volta")
	check(not GameState.has_flag("citta/scheletro_prova"), "non è battuto")
	await _enter("start", HIGH)
	check(_skeleton() == null, "ad acqua alta non c'è")
	await _enter("start", MID)
	check(_skeleton() != null, "ad acqua media è tornato")


func test_pocket_stays_dry() -> void:
	await _enter("sacca", HIGH)
	var hero := RoomManager.hero
	await frames(30)
	eq(hero.health.points, hero.health.max_points, "si respira")
	for level: float in Water.HEIGHTS:
		check(not _water().is_deep(Vector3(28, -10, 0), level), "sacca")
	check(_water().is_deep(Vector3(23, -10, 0), Water.HEIGHTS[HIGH]), "fuori è profondo")
	hero.appear(Vector3(23, -10, 0), 1)
	hero.last_safe_position = Vector3(28, -10, 0)
	await frames(10)
	check(hero.position.x > 25.0 or hero.position.y > -1.0, "chi esce dalla sacca torna all'asciutto")


func test_lake_and_mirror_move_together() -> void:
	for index in 3:
		await _enter("start", index)
		var backdrop: Backdrop = RoomManager.current_room.get_node("Backdrop")
		var lake := (backdrop.get_node("Lake") as Node3D).position.y
		var mirror := (backdrop.get_node("Reflection") as Node3D).position.y
		check(absf(lake - Water.HEIGHTS[index]) < 0.1, "il lago è l'acqua della stanza")
		check(absf(mirror - lake * 2.0) <= 0.101, "e il riflesso lo segue")


func test_surge_comes_and_goes() -> void:
	await _enter("start", MID)
	_water().surge(-2.0, 1.0)
	await frames(75)
	eq(_water().level, -2.0, "su")
	eq(GameState.water, MID, "non si salva")
	await frames(150)
	eq(_water().level, Water.HEIGHTS[MID], "e torna com'era")


func test_outside_the_city_there_is_no_water() -> void:
	await _enter("start", MID)
	await RoomManager.go_to("res://rooms/bosco.tscn", "", true)
	check(Water.here() == null, "nel Bosco")


func _enter(entry: String, level: int) -> void:
	GameState.set_water(level)
	await RoomManager.go_to(ROOM, entry, true)
	RoomManager.hero.set_invulnerable(0.0)


func _water() -> Water:
	return Water.here()


func _skeleton() -> Enemy:
	return RoomManager.current_room.get_node_or_null("Scheletro") as Enemy
