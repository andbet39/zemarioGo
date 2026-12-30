extends TestCase
## I due orchi: lo sfondatore si fa sbattere contro un muro, quello dell'ancora si colpisce quando resta incastrato.

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const ROCK := preload("res://world/breakable_rock.tscn")
const CHARGER := preload("res://enemies/raiders/charger.tscn")
const ANCHOR := preload("res://enemies/raiders/anchor_orc.tscn")
const REFLEXES := 24
## In quanto si deve vincere, e quanto può costare.
const MOST_SECONDS := 25.0
const MOST_LOST := 2

var hero: Hero


func test_charge_bounces_front_hits() -> void:
	var orc := await _charging()
	eq(orc.take_hit(_sword(orc.position.x + orc.facing * 2.0)), Hit.Result.BLOCKED, "davanti")
	eq(orc.take_hit(Hit.new(2, Hit.Type.HAMMER, orc.position.x + orc.facing * 2.0)), Hit.Result.BLOCKED, "anche il martello")
	eq(orc.health.points, 5, "intero")
	eq(orc.take_hit(_sword(orc.position.x - orc.facing * 2.0)), Hit.Result.HURT, "da dietro")
	eq(orc.health.points, 4, "ferito")


func test_charge_is_announced() -> void:
	_arena()
	var orc: Charger = _add(CHARGER, 20.0)
	_hero(10.5)
	hero.set_invulnerable(60.0)
	var steps := 0
	while not orc.is_charging() and steps < 200:
		steps += 1
		await frames(1)
	check(steps >= 47 and steps <= 56, "raschia per %d passi" % steps)
	var from := orc.position.x
	await frames(30)
	check(absf(absf(orc.position.x - from) - 5.5) < 0.4, "poi corre a 11: %.1f in mezzo secondo" % absf(orc.position.x - from))


func test_wall_stuns_two_seconds() -> void:
	var orc := await _charging()
	hero.set_invulnerable(60.0)
	for i in 200:
		if orc.is_open():
			break
		await frames(1)
	check(orc.is_open(), "sbatte")
	eq(orc.take_hit(_sword(orc.position.x + orc.facing * 2.0)), Hit.Result.HURT, "colpito davanti")
	eq(orc.take_hit(_sword(orc.position.x - orc.facing * 2.0)), Hit.Result.HURT, "e da dietro")
	var steps := 0
	while orc.is_open():
		steps += 1
		await frames(1)
	check(absi(steps - 120) <= 3, "stordito %d passi" % steps)


func test_charge_breaks_rocks() -> void:
	_arena()
	var rock: BreakableRock = ROCK.instantiate()
	rock.flag = "rock_prova"
	rock.position = Vector3(13.0, 4.0, 0.0)
	add_child(rock)
	var orc: Charger = _add(CHARGER, 20.0)
	_hero(10.5)
	hero.set_invulnerable(60.0)
	for i in 200:
		await frames(1)
		if orc.position.x < 11.0:
			break
	check(GameState.has_flag("rock_prova"), "il masso cede")
	check(orc.position.x < 11.0, "e lui prosegue: %.1f" % orc.position.x)


func test_charge_stops_at_the_edge() -> void:
	_floor(0, 0, 24)
	var orc: Charger = _add(CHARGER, 9.0)
	_hero(1.0)
	hero.set_invulnerable(60.0)
	var charges := 0
	var before := false
	for i in 500:
		await frames(1)
		charges += 1 if orc.is_charging() and not before else 0
		before = orc.is_charging()
		if i == 200:
			hero.appear(Vector3(20.0, 0.0, 0.0), 1)
	check(charges >= 2, "ha caricato %d volte" % charges)
	check(orc.position.y > -0.1 and orc.position.x > 0.0 and orc.position.x < 24.0, "non cade: %s" % orc.position)


func test_anchor_wave_can_be_jumped() -> void:
	for jump: bool in [true, false]:
		_arena()
		var orc: AnchorOrc = _add(ANCHOR, 16.0)
		_hero(8.0)
		orc.speed = 0.0
		orc.set("_state", AnchorOrc.State.RAISE)
		for i in 120:
			await frames(1)
			var waves := find_children("*", "Shockwave", true, false)
			if jump and not waves.is_empty() and waves[0].position.x - hero.position.x < 2.6 and hero.is_on_floor():
				Input.action_press("jump")
		Input.action_release("jump")
		eq(hero.health.points, 6 if jump else 4, "saltando %s" % jump)
		for node in get_children():
			node.free()


func test_anchor_opens_only_when_stuck() -> void:
	_arena()
	var orc: AnchorOrc = _add(ANCHOR, 16.0)
	_hero(12.0)
	hero.set_invulnerable(60.0)
	var steps := 0
	while not orc.is_open() and steps < 200:
		eq(find_children("*", "Shockwave", true, false).size(), 0, "nessuna onda prima dello schianto")
		steps += 1
		await frames(1)
	check(steps >= 58, "l'ha annunciato: %d passi" % steps)
	eq(find_children("*", "Shockwave", true, false).size(), 1, "con lo schianto parte l'onda")
	steps = 0
	while orc.is_open():
		steps += 1
		orc.position.x = 16.0
		await frames(1)
	check(absi(steps - 90) <= 3, "incastrato %d passi" % steps)


func test_both_heroes_win() -> void:
	for who: String in ["arthur", "mago"]:
		for kind: PackedScene in [CHARGER, ANCHOR]:
			GameState.set_flag("mago")
			_arena()
			var orc: Enemy = _add(kind, 18.0)
			_hero(9.0)
			hero.set_character(who)
			hero.has_sword = true
			var seconds := await _duel(orc)
			var label := "%s contro %s" % [who, kind.resource_path.get_file()]
			check(not is_instance_valid(orc) or not orc.is_alive(), "%s: non lo batte" % label)
			check(seconds < MOST_SECONDS, "%s: %.0f secondi" % [label, seconds])
			check(hero.health.points >= hero.health.max_points - MOST_LOST, "%s: resta con %d" % [label, hero.health.points])
			for action in ["jump", "move_left", "move_right", "sword"]:
				Input.action_release(action)
			for node in get_children():
				node.free()


## Chi gioca con riflessi lenti: vede lo stato dell'orco com'era 24 passi fa. Salta ciò che arriva e colpisce quando è aperto.
func _duel(orc: Enemy) -> float:
	var seen: Array[bool] = []
	var swing := 0
	var hold := 0
	var steps := 0
	var reach := 1.9 if hero.character.id == "arthur" else 5.0
	while is_instance_valid(orc) and orc.is_alive() and hero.is_alive() and steps < MOST_SECONDS * 60.0:
		steps += 1
		seen.append(orc.is_open())
		var open := seen[maxi(0, seen.size() - 1 - REFLEXES)]
		var gap := orc.position.x - hero.position.x
		var danger: bool = orc is Charger and orc.is_charging() and orc.facing * gap < 0.0 and absf(gap) < 5.0
		for wave: Shockwave in find_children("*", "Shockwave", true, false):
			danger = danger or absf(wave.position.x - hero.position.x) < 2.6
		if danger and hero.is_on_floor():
			Input.action_press("jump")
			hold = 20
		hold -= 1
		if hold == 0:
			Input.action_release("jump")
		var go := 0.0
		if danger and orc is Charger:
			go = signf(gap)
		elif open:
			go = signf(gap) if absf(gap) > reach else 0.0
		elif orc is AnchorOrc and absf(gap) < 5.6:
			go = -signf(gap)
		elif absf(gap) > 8.0:
			go = signf(gap)
		_steer(go)
		swing -= 1
		if swing == 20:
			Input.action_release("sword")
		if open and absf(gap) <= reach + 0.3 and swing <= 0:
			hero.facing = int(signf(gap))
			Input.action_press("sword")
			swing = 26
		await frames(1)
	return steps / 60.0


func _steer(go: float) -> void:
	for pair: Array in [["move_left", go < 0.0], ["move_right", go > 0.0]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


## Uno sfondatore già in corsa verso l'eroe, che sta a sinistra.
func _charging() -> Charger:
	_arena()
	var orc: Charger = _add(CHARGER, 14.0)
	_hero(6.0)
	hero.set_invulnerable(60.0)
	for i in 120:
		if orc.is_charging():
			break
		await frames(1)
	await frames(3)
	check(orc.is_charging(), "in corsa")
	return orc


## Trenta unità di pavimento fra due muri.
func _arena() -> void:
	_floor(0, 0, 30)
	_floor(-4, 6, 4)
	_floor(30, 6, 4)


func _floor(x: float, y: float, width: int) -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(width / 2, 4 if y > 0.0 else 1)
	block.position = Vector3(x, y, 0.0)
	block.grass_density = 0
	add_child(block)


func _add(scene: PackedScene, x: float) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position.x = x
	enemy.drop_chance = 0.0
	add_child(enemy)
	return enemy


func _hero(x: float) -> void:
	hero = HERO.instantiate()
	hero.position.x = x
	add_child(hero)


func _sword(from: float) -> Hit:
	return Hit.new(1, Hit.Type.SWORD, from)
