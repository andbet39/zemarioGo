extends TestCase

const HERO := preload("res://hero/hero.tscn")
const MINION := preload("res://enemies/minion.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")

var hero: Hero
var minion: Minion


func test_turns_at_edge_and_wall() -> void:
	# Piattaforma di 8 unità: a sinistra un muro, a destra il vuoto.
	_floor(0, 0, 8)
	_floor(-2, 4, 2)
	_floor(-2, 2, 2)
	_spawn(4)
	var turns := 0
	var last := minion.facing
	var low := 100.0
	var high := -100.0
	for i in 600:
		await frames(1)
		low = minf(low, minion.position.x)
		high = maxf(high, minion.position.x)
		if minion.facing != last:
			turns += 1
			last = minion.facing
	check(minion.position.y > -0.1, "mai caduto")
	check(turns >= 2, "si è girato %d volte" % turns)
	check(low < 1.0 and high > 6.5, "percorre la piattaforma: da %.1f a %.1f" % [low, high])


func test_stays_in_zone() -> void:
	_floor(0, 0, 40)
	_spawn(20, 3.0)
	var far := 0.0
	for i in 400:
		await frames(1)
		far = maxf(far, absf(minion.position.x - 20.0))
	check(far <= 3.0, "massima distanza %.2f" % far)
	check(far > 2.5, "usa la zona: %.2f" % far)


func test_stomp_kills_and_bounces() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	minion.speed = 0.0
	_hero(10, 5)
	check(await _until_dead(60), "il Minion muore")
	check(hero.velocity.y > 10.0, "rimbalzo: %.1f" % hero.velocity.y)
	eq(hero.health.points, 6, "vita dell'eroe")


func test_stomp_at_max_fall_speed() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	minion.speed = 0.0
	_hero(10, 14)
	check(await _until_dead(90), "il Minion muore")
	eq(hero.health.points, 6, "vita dell'eroe")


func test_stomp_on_moving_minion_border() -> void:
	# Cade sul bordo del Minion, non al centro.
	_floor(0, 0, 20)
	_spawn(10)
	minion.speed = 0.0
	_hero(10.7, 5)
	check(await _until_dead(60), "il Minion muore")
	eq(hero.health.points, 6, "vita dell'eroe")


func test_side_contact_hurts_hero() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	_hero(8, 0.1)
	minion.facing = -1
	await frames(60)
	eq(hero.health.points, 5, "vita dell'eroe")
	eq(minion.health.points, 1, "vita del Minion")
	check(hero.position.x < 8.0, "l'eroe è spinto via")


func test_stomp_wins_over_contact() -> void:
	for order in 2:
		_floor(0, 0, 20)
		_spawn(9.5 if order == 0 else 10.5)
		minion.speed = 0.0
		var first := minion
		_spawn(10.5 if order == 0 else 9.5)
		minion.speed = 0.0
		_hero(10, 5)
		await frames(50)
		eq(hero.health.points, 6, "ordine %d: vita dell'eroe" % order)
		check(first.health.points + minion.health.points < 2, "ordine %d: almeno uno muore" % order)
		for child in get_children():
			child.free()
		await frames(2)


func test_sword_kills() -> void:
	_floor(0, 0, 20)
	_spawn(12)
	minion.speed = 0.0
	_hero(10.5, 0.1)
	hero.has_sword = true
	await frames(5)
	Input.action_press("sword")
	check(await _until_dead(30), "il Minion muore")
	eq(hero.health.points, 6, "vita dell'eroe")


func test_disappears_after_death() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	var defeats := [0]
	minion.defeated.connect(func() -> void: defeats[0] += 1)
	await frames(5)
	eq(minion.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.HURT, "colpo mortale")
	eq(minion.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.IGNORED, "da morto")
	await frames(50)
	check(is_instance_valid(minion), "resta a terra per un po'")
	await frames(20)
	check(not is_instance_valid(minion), "poi sparisce")
	eq(defeats[0], 1, "segnale")


func test_drop_heals_one_point() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	minion.drop_chance = 1.0
	_hero(4, 0.1)
	await frames(5)
	hero.health.damage(3)
	minion.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await frames(60)
	var hearts := find_children("*", "HeartDrop", true, false)
	eq(hearts.size(), 1, "cuori")
	if hearts.size() == 1:
		check(absf(hearts[0].position.y) < 0.6, "è a terra: %.2f" % hearts[0].position.y)
		hero.position.x = hearts[0].position.x
		await frames(10)
		eq(hero.health.points, 4, "vita")
		await frames(30)
		eq(find_children("*", "HeartDrop", true, false).size(), 0, "raccolto")


func test_no_drop_by_chance_zero() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	await frames(5)
	minion.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await frames(5)
	eq(find_children("*", "HeartDrop", true, false).size(), 0, "cuori")


func test_dead_enemy_does_not_hurt() -> void:
	_floor(0, 0, 20)
	_spawn(10)
	await frames(5)
	minion.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	_hero(10, 0.1)
	await frames(40)
	eq(hero.health.points, 6, "vita dell'eroe")


func _floor(x: float, y: float, width: float) -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(roundi(width / 2.0), 1)
	block.grass_density = 0
	block.position = Vector3(x, y, 0)
	add_child(block)


func _spawn(x: float, zone := 0.0) -> void:
	minion = MINION.instantiate()
	minion.position = Vector3(x, 0.05, 0)
	minion.drop_chance = 0.0
	minion.zone_half_width = zone
	add_child(minion)


func _hero(x: float, y: float) -> void:
	hero = HERO.instantiate()
	hero.position = Vector3(x, y, 0)
	add_child(hero)


func _until_dead(limit: int) -> bool:
	for i in limit:
		if minion.health.points <= 0:
			return true
		await frames(1)
	return false
