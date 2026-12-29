extends TestCase
## Il guardiano del faro: si colpisce solo quando si inginocchia al suo lume, e alla fine non muore.

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const WIND := preload("res://world/flame/wind_zone.tscn")
const KEEPER := preload("res://enemies/keeper.tscn")
const POSTS: Array[float] = [11.0, 18.0, 25.0]

var hero: Hero
var keeper: Keeper


func test_untouchable_until_he_kneels() -> void:
	await _fight()
	check(not keeper.is_open(), "comincia chiuso")
	while not keeper.is_open():
		for type: Hit.Type in [Hit.Type.SWORD, Hit.Type.HAMMER, Hit.Type.STOMP, Hit.Type.SPELL]:
			check(keeper.take_hit(Hit.new(1, type, 0.0)) != Hit.Result.HURT, "colpito da chiuso")
		await frames(1)
	eq(keeper.health.points, 9, "vita intera")


func test_sleeping_he_ignores_everything() -> void:
	_arena()
	await frames(30)
	eq(keeper.take_hit(Hit.new(3, Hit.Type.HAMMER, 0.0)), Hit.Result.IGNORED, "non è ancora cominciata")
	eq(_embers(), 0, "e non attacca")


func test_sword_hammer_and_stomp_work_when_open() -> void:
	await _fight()
	await _until_open()
	eq(keeper.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.HURT, "spada")
	await _until_closed()
	await _until_open()
	eq(keeper.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0)), Hit.Result.HURT, "martello")
	eq(keeper.health.points, 6, "tre in tutto")
	await _until_closed()
	await _until_open()
	_put_hero(keeper.position + Vector3(0, 4.0, 0))
	await frames(30)
	eq(keeper.health.points, 5, "salto in testa")


func test_closed_stomp_bounces_without_harm() -> void:
	await _fight()
	while not (keeper.is_standing()):
		await frames(1)
	_put_hero(keeper.position + Vector3(0, 3.2, 0))
	hero.velocity.y = -10.0
	var bounced := false
	for i in 20:
		await frames(1)
		bounced = bounced or hero.velocity.y > 5.0
	check(bounced, "rimbalza")
	eq(keeper.health.points, 9, "illeso")


func test_never_twice_at_the_same_post() -> void:
	await _fight()
	var seen: Array[float] = [keeper.position.x]
	keeper.appeared.connect(func(post: float) -> void: seen.append(post))
	while seen.size() < 21:
		await frames(1)
	for i in range(1, seen.size()):
		check(seen[i] in POSTS, "posto %s" % seen[i])
		check(seen[i] != seen[i - 1], "giro %d: ancora %s" % [i, seen[i]])


func test_he_never_appears_on_top_of_the_hero() -> void:
	await _fight()
	_put_hero(Vector3(18, 0, 0))
	var posts: Array[float] = []
	keeper.appeared.connect(func(post: float) -> void: posts.append(post))
	while posts.size() < 5:
		await frames(1)
	check(18.0 not in posts, "%s" % [posts])


func test_one_opening_costs_three_at_most() -> void:
	await _fight()
	await _until_open()
	for i in 6:
		keeper.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	eq(keeper.health.points, 6, "tre e basta")
	check(not keeper.is_open(), "si rialza")


func test_second_phase_brings_three_embers_and_wind() -> void:
	await _fight()
	eq(keeper.phase, 1, "prima fase")
	eq(await _embers_until_open(), 2, "due braci")
	check(not keeper.wind.can_process(), "aria ferma")
	_strike(3)
	await _until_closed()
	await _until_open()
	_strike(3)
	eq([keeper.health.points, keeper.phase], [3, 2], "seconda fase")
	eq(await _embers_until_open(), 3, "tre braci")
	check(keeper.wind.can_process() and keeper.wind.visible, "vento")


func test_he_yields_instead_of_dying() -> void:
	await _fight()
	var times := [0]
	keeper.yielded.connect(func() -> void: times[0] += 1)
	for i in 3:
		await _until_open()
		_strike(3)
	eq(keeper.health.points, 0, "vita finita")
	await frames(240)
	check(is_instance_valid(keeper), "è ancora qui")
	eq(times[0], 1, "si arrende una volta")
	check(not keeper.wind.can_process(), "il vento cala")
	hero.set("_invulnerable_left", 0.0)
	var life := hero.health.points
	hero.appear(keeper.position, 1)
	await frames(30)
	eq(hero.health.points, life, "toccarlo non fa male")
	eq(_embers(), 0, "niente braci")


func test_opening_is_long_enough() -> void:
	await _fight()
	await _until_open()
	var steps := 0
	while keeper.is_open():
		steps += 1
		await frames(1)
	var far := (POSTS[2] - POSTS[0]) / hero.run_speed + 2.0 * Hero.sword_attack.seconds
	check(steps / 60.0 > far, "aperto %.2f s, servono %.2f" % [steps / 60.0, far])


func _arena() -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(20, 1)
	block.position.x = -4.0
	block.grass_density = 0
	add_child(block)
	hero = HERO.instantiate()
	hero.position = Vector3(2, 0.05, 0)
	add_child(hero)
	hero.set_invulnerable(10000.0)
	var wind: WindZone = WIND.instantiate()
	wind.position = Vector3(18, 0, 0)
	add_child(wind)
	keeper = KEEPER.instantiate()
	keeper.position = Vector3(18, 0.05, 0)
	keeper.posts = POSTS
	keeper.wind = wind
	add_child(keeper)


func _fight() -> void:
	_arena()
	await frames(5)
	keeper.wake()
	await frames(2)


## Ricomparire toglie la protezione: qui le braci non devono contare.
func _put_hero(at: Vector3) -> void:
	hero.appear(at, 1)
	hero.set_invulnerable(10000.0)


func _strike(points: int) -> void:
	for i in points:
		keeper.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))


func _until_open() -> void:
	for i in 900:
		if keeper.is_open():
			return
		await frames(1)
	check(false, "non si inginocchia mai")


func _until_closed() -> void:
	while keeper.is_open():
		await frames(1)


## Quante braci lancia da adesso alla prossima apertura.
func _embers_until_open() -> int:
	var thrown := [0]
	var count := func(node: Node) -> void: thrown[0] += int(node is SoulOrb)
	child_entered_tree.connect(count)
	await _until_closed()
	await _until_open()
	child_entered_tree.disconnect(count)
	return thrown[0]


func _embers() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is SoulOrb).size()
