extends TestCase
## Le campane chiamano l'acqua, con qualunque arma; il bavaglio, gli interruttori e l'occhiata della telecamera.

const ROOM := "res://tests/fixtures/citta_a.tscn"
const BELL := preload("res://world/water/water_bell.tscn")
const HIGH := 0
const MID := 1
const LOW := 2
const AT := 5.8


func test_every_weapon_rings() -> void:
	# arma: [chi, tasto, da quanto lontano, se ha la falce]
	for weapon: Array in [["arthur", "sword", 1.3, false], ["arthur", "hammer", 1.3, false], ["arthur", "sword", 4.6, true], ["mago", "sword", 6.0, false]]:
		await _enter(MID, weapon[0], weapon[3])
		_bell(LOW)
		await _use(weapon[1], weapon[2])
		eq(GameState.water, LOW, "%s" % [weapon])


func test_lume_passes_through() -> void:
	await _enter(MID, "mago")
	_bell(LOW)
	await _use("hammer", 6.0)
	eq(GameState.water, MID, "il lume non suona")


func test_bomb_does_not_ring() -> void:
	await _enter(MID)
	eq(_bell(LOW).take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0)), Hit.Result.IGNORED, "colpo di un mostro")
	eq(GameState.water, MID, "acqua ferma")


func test_each_bell_calls_its_level() -> void:
	await _enter(MID)
	for from in 3:
		for to in 3:
			GameState.set_water(from)
			Water.here().fill(Water.HEIGHTS[from], 0.02)
			await frames(5)
			var bell := _bell(to)
			eq(bell.take_hit(_sword()), Hit.Result.HURT, "suona")
			await frames(190)
			eq(Water.here().level, Water.HEIGHTS[to], "da %d a %d" % [from, to])
			eq(GameState.water, to, "salvato")
			bell.free()


func test_a_bell_rests_between_tolls() -> void:
	await _enter(MID)
	var bell := _bell(LOW)
	bell.take_hit(_sword())
	eq(bell.take_hit(_sword()), Hit.Result.IGNORED, "subito dopo no")
	await frames(40)
	eq(bell.take_hit(_sword()), Hit.Result.HURT, "poi sì")


func test_red_bell_is_remembered() -> void:
	await _enter(MID)
	_bell(HIGH).take_hit(_sword())
	check(not GameState.has_flag("citta/rossa"), "le altre no")
	_bell(LOW).take_hit(_sword())
	check(GameState.has_flag("citta/rossa"), "la rossa sì")


func test_gagged_until_another_red() -> void:
	await _enter(MID)
	var bell := _bell(LOW, "citta/rossa")
	check(bell.is_gagged(), "imbavagliata")
	eq(bell.take_hit(_sword()), Hit.Result.BLOCKED, "sorda")
	eq(GameState.water, MID, "acqua ferma")
	check(not GameState.has_flag("citta/rossa"), "e non si è liberata da sola")
	await frames(40)
	GameState.set_flag("citta/rossa")
	await frames(2)
	check(not bell.is_gagged() and bell.get_node_or_null("Gag") == null, "il bavaglio non c'è più")
	eq(bell.take_hit(_sword()), Hit.Result.HURT, "suona")
	eq(GameState.water, LOW, "e chiama l'acqua")


func test_bell_without_water_does_not_break() -> void:
	await RoomManager.go_to("res://tests/fixtures/faro_a.tscn", "", true)
	eq(_bell(LOW).take_hit(_sword()), Hit.Result.HURT, "suona e basta")


func test_glance_comes_back() -> void:
	await _enter(MID)
	var camera := RoomManager.camera
	camera.set_view(25.0, -2.2)
	eq(camera.view(), Vector2(25.0, -2.2), "subito")
	camera.glance(31.0, -4.2, 2.6)
	await _seconds(1.2)
	check(camera.view().distance_to(Vector2(31.0, -4.2)) < 0.01, "lontana: %s" % camera.view())
	camera.glance(31.0, -4.2, 2.6)
	await _seconds(2.0)
	check(camera.view().distance_to(Vector2(31.0, -4.2)) < 0.01, "il secondo rintocco la trattiene: %s" % camera.view())
	await _seconds(2.0)
	check(camera.view().distance_to(Vector2(25.0, -2.2)) < 0.01, "e torna: %s" % camera.view())
	camera.glance(31.0, -4.2, 2.6)
	await RoomManager.go_to("res://rooms/bosco.tscn", "", true)
	await _seconds(4.0)
	eq(camera.view(), Vector2(SideCamera.DISTANCE, 0.0), "fuori dalla città la vista è quella di sempre")


func test_switch_works_once() -> void:
	await _enter(MID)
	var switch := _switch()
	check(not switch.is_thrown(), "da scattare")
	eq(switch.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0)), Hit.Result.IGNORED, "i mostri no")
	var times := [0]
	GameState.flag_set.connect(func(id: String) -> void: times[0] += int(id == "citta/prova"))
	eq(switch.take_hit(_sword()), Hit.Result.HURT, "scatta")
	eq(switch.take_hit(_sword()), Hit.Result.IGNORED, "una volta")
	eq(times[0], 1, "segnato una volta")
	await _enter(MID)
	switch = _switch()
	check(switch.is_thrown(), "tornando è già scattato")
	eq(switch.take_hit(_sword()), Hit.Result.IGNORED, "e resta così")


func _enter(level: int, who := "arthur", sickle := false) -> void:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	GameState.set_flag("mago")
	if sickle:
		for star: Dictionary in StarSky.LIST.spada.stars:
			GameState.set_flag(star.id)
	GameState.character = who
	GameState.set_water(level)
	await RoomManager.go_to(ROOM, "", true)
	await frames(5)


## Appesa come sotto il suo arco, dietro il piano di gioco.
func _bell(level: int, gagged := "") -> WaterBell:
	var bell: WaterBell = BELL.instantiate()
	bell.level = level
	bell.gagged_until = gagged
	bell.position = Vector3(AT, 3.72, -1.7)
	RoomManager.current_room.add_child(bell)
	return bell


func _switch() -> HitSwitch:
	var switch := HitSwitch.new()
	switch.flag = "citta/prova"
	switch.model = preload("res://assets/city/raft.glb")
	RoomManager.current_room.add_child(switch)
	return switch


func _use(action: String, away: float) -> void:
	RoomManager.hero.appear(Vector3(AT - away, 0, 0), 1)
	await frames(5)
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(60)


func _sword() -> Hit:
	return Hit.new(1, Hit.Type.SWORD, 0.0)


func _seconds(seconds: float) -> void:
	await frames(roundi(seconds * 60.0))
