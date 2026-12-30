extends Jumper
## Le scorciatoie si aprono da un lato solo; le Cisterne sono buie ma si leggono.

const MARKET := "res://rooms/citta_mercato.tscn"
const ROOFS := "res://rooms/citta_tetti.tscn"
const SQUARE := "res://rooms/citta_piazza.tscn"
const CISTERNS := "res://rooms/citta_cisterne.tscn"
const LIGHT_REACH := 7.0


## La scala di corda si scioglie dai Tetti; prima, dal Mercato, non c'è salto che ci arrivi.
func test_ladder_from_above_first() -> void:
	for level in [0, 1]:
		GameState.new_game()
		GameState.water = level
		await _alone(MARKET, Water.DRY_ENTRY)
		var from := await _leaps(36, 58, 4.0, func(at: Vector3) -> bool: return at.y > 7.0)
		check(from.is_empty(), "a livello %d si sale da %s" % [level, from])
	await _alone(ROOFS, "checkpoint")
	var stop: HitSwitch = RoomManager.current_room.find_child("Fermo", true, false)
	stop.take_hit(Hit.new(1, Hit.Type.SWORD, stop.position.x - 1.0))
	check(GameState.has_flag("citta/scala"), "un colpo la scioglie")
	await _alone(MARKET, Water.DRY_ENTRY)
	check((RoomManager.current_room.find_child("Scala", true, false) as RopeLadder).is_down(), "giù, per sempre")


func test_shortcut_from_inside_first() -> void:
	GameState.water = 2
	await _alone(SQUARE, "from_cisterne")
	check(not _grate().is_open, "chiusa")
	await _alone(CISTERNS, "checkpoint")
	var bolt: HitSwitch = RoomManager.current_room.find_child("Chiavistello", true, false)
	bolt.take_hit(Hit.new(1, Hit.Type.SWORD, bolt.position.x - 1.0))
	await _alone(SQUARE, "from_cisterne")
	check(_grate().is_open, "aperta da dentro")


## Al braciere delle Cisterne si arriva a ogni livello, e da lì si richiama l'acqua bassa.
func test_pocket_is_a_way_out() -> void:
	for level in [0, 1]:
		GameState.new_game()
		GameState.water = level
		await _alone(CISTERNS, "checkpoint")
		await frames(90)
		var hero := RoomManager.hero
		eq(hero.health.points, hero.health.max_points, "a livello %d si sta all'asciutto" % level)
		var bell: WaterBell = RoomManager.current_room.find_child("Rossa", true, false)
		bell.take_hit(Hit.new(1, Hit.Type.SWORD, bell.position.x - 1.0))
		eq(GameState.water, 2, "la rossa la riporta giù")


## Chi tiene premuto il passo contro l'acqua, dalla sacca, ha il tempo di accorgersene: mezzo cuore ogni tanto, non tutti.
func test_walking_out_of_the_pocket_is_no_trap() -> void:
	for level in [0, 1]:
		for key: String in ["move_left", "move_right"]:
			await _into_the_pocket(level)
			var lost := await _lost_walking(key, 150)
			check(lost in [1, 2], "a livello %d con %s: persi %d punti" % [level, key, lost])


## Si torna ben dentro la sacca, fermi un attimo; chi ricade subito non paga ma resta protetto.
func test_a_fall_gives_time_to_think() -> void:
	await _into_the_pocket(0)
	var hero := RoomManager.hero
	hero.appear(Vector3(55.5, -10.0, 0.0), 1)
	Input.action_press("move_right")
	for i in 60:
		await frames(1)
		if not hero.is_unhurt():
			break
	var back := hero.position.x
	check(back > 46.4 and back < 54.6, "si riparte da %.2f" % back)
	await frames(15)
	check(absf(hero.position.x - back) < 0.05, "un quarto di secondo fermo")
	var points := hero.health.points
	Input.action_release("move_right")
	hero.appear(Vector3(57.0, -10.0, 0.0), 1)
	hero.set_invulnerable(0.8)
	await frames(3)
	check(hero.position.x < 54.6, "ricaduto, è di nuovo dentro")
	eq(hero.health.points, points, "senza pagare")
	check(hero.is_invulnerable(), "e ancora protetto")


## La strada giusta: si suona la rossa e si esce, anche senza aspettare che l'acqua finisca di scendere.
func test_ring_red_and_walk_out() -> void:
	for wait in [0, 20, 60, 100]:
		await _into_the_pocket(0)
		var bell: WaterBell = RoomManager.current_room.find_child("Rossa", true, false)
		RoomManager.hero.appear(Vector3(bell.position.x - 1.2, -10.0, 0.0), 1)
		bell.take_hit(Hit.new(1, Hit.Type.SWORD, bell.position.x - 1.0))
		await frames(wait)
		var lost := await _lost_walking("move_right", 300)
		check(lost <= 2, "dopo %d passi si perdono %d punti" % [wait, lost])
		check(RoomManager.hero.position.x > 56.5, "dopo %d passi si è ancora a %s" % [wait, RoomManager.hero.position])


func _into_the_pocket(level: int) -> void:
	GameState.new_game()
	GameState.water = level
	await _alone(CISTERNS, "checkpoint")
	await frames(20)


## I punti persi tenendo premuto, o tutti se si muore.
func _lost_walking(key: String, steps: int) -> int:
	var hero := RoomManager.hero
	var least := hero.health.points
	Input.action_press(key)
	for i in steps:
		await frames(1)
		if not hero.is_alive():
			least = 0
			break
		least = mini(least, hero.health.points)
		if hero.position.x > 56.5:
			break
	Input.action_release(key)
	return hero.health.max_points - least


## Il masso della stella e quello dell'Archivio: Arthur col martello, Ambrosius con le armi dei predoni.
func test_rock_opens_for_both() -> void:
	GameState.set_flag("hammer")
	GameState.water = 2
	await _alone(CISTERNS, "checkpoint")
	for data: Array in [["MassoArchivio", 62.8, 1], ["MassoStella", 87.2, -1]]:
		RoomManager.hero.appear(Vector3(data[1], -10.0, 0.0), data[2])
		await frames(5)
		Input.action_press("hammer")
		await frames(3)
		Input.action_release("hammer")
		await frames(60)
		check(_gone(data[0]), data[0] + " con il martello")
	for data: Array in [["MassoArchivio", 62.8, "Bomber"], ["MassoStella", 87.2, "Charger"]]:
		GameState.new_game()
		GameState.water = 2
		GameState.character = "mago"
		await RoomManager.go_to(CISTERNS, "checkpoint", true)
		var hero := RoomManager.hero
		for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy.get_script().get_global_name() != data[2] or absf(enemy.position.x - data[1]) > 14.0:
				enemy.free()
		for i in 1200:
			if _gone(data[0]):
				break
			if i % 60 == 0:
				hero.appear(Vector3(data[1], -10.0, 0.0), 1)
				hero.set_invulnerable(5.0)
			# Chi rimanda la bomba con un colpo la fa scoppiare contro il masso.
			for bomb: Bomb in RoomManager.current_room.find_children("*", "Bomb", true, false):
				if bomb.position.y < -8.0 and absf(bomb.velocity.x) < 11.0:
					bomb.take_hit(Hit.new(1, Hit.Type.SWORD, bomb.position.x - 1.0))
			await get_tree().physics_frame
		check(_gone(data[0]), "%s con %s" % [data[0], data[2]])


## Al buio ogni nemico e ogni bordo di vuoto ha una luce vicina.
func test_dark_is_readable() -> void:
	GameState.water = 2
	await RoomManager.go_to(CISTERNS, "checkpoint", true)
	var room := RoomManager.current_room
	var lights: Array[Vector3] = []
	for light: OmniLight3D in room.find_children("*", "OmniLight3D", true, false):
		if light.is_visible_in_tree() and light.light_energy > 0.0:
			lights.append(light.global_position)
	var places: Dictionary[String, Vector3] = {}
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		places[enemy.name] = enemy.global_position
	var before := true
	for i in range(8, 220):
		var x := i / 2.0
		var ground := _grounds(x, -9.0).any(func(y: float) -> bool: return y > -10.6)
		if ground != before and not _solid(Vector3(x, -9.0, 0.0)):
			places["bordo a %.1f" % x] = Vector3(x, -10.0, 0.0)
		before = ground
	check(places.size() >= 8, "posti: %s" % [places.keys()])
	for id in places:
		var near := INF
		for light in lights:
			near = minf(near, Vector2(light.x, light.y).distance_to(Vector2(places[id].x, places[id].y)))
		check(near <= LIGHT_REACH, "%s: la luce più vicina è a %.1f" % [id, near])


func _alone(room: String, entry: String) -> void:
	await RoomManager.go_to(room, entry, true)
	for node: Node in get_tree().get_nodes_in_group("enemies") + RoomManager.current_room.find_children("*", "RoomExit", true, false):
		node.free()


func _grate() -> Gate:
	return RoomManager.current_room.find_child("Grata", true, false)


func _gone(rock: String) -> bool:
	return GameState.has_flag("rock_archivio" if rock == "MassoArchivio" else "rock_cisterne")
