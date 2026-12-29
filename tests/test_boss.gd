extends TestCase

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const START := 20.0

var hero: Hero
var boss: Boss


func test_asleep_until_woken() -> void:
	await _spawn(false)
	_hero(START - 3.0)
	eq(boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0)), Hit.Result.IGNORED, "sul trono non si tocca")
	await frames(120)
	check(not boss.active and not boss.is_attacking(), "dorme")
	eq(hero.health.points, 6, "eroe illeso")
	boss.wake()
	await frames(150)
	check(boss.active, "sveglio")


func test_invulnerable_with_shield() -> void:
	await _spawn()
	eq(boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.BLOCKED, "spada")
	eq(boss.take_hit(Hit.new(1, Hit.Type.STOMP, 0.0)), Hit.Result.BLOCKED, "salto")
	eq(boss.health.points, boss.health.max_points, "vita piena")


func test_hammer_stuns_4s_then_shield_returns() -> void:
	await _spawn()
	eq(boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0)), Hit.Result.BLOCKED, "martello")
	await _game_seconds(3.9)
	check(not boss.shield_up, "ancora stordito a 3,9 s")
	await _game_seconds(0.2)
	check(boss.shield_up, "scudo di nuovo su a 4,1 s")


func test_takes_damage_only_while_stunned() -> void:
	await _spawn()
	boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	eq(boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.HURT, "stordito")
	eq(boss.health.points, boss.health.max_points - 1, "ferito")
	await _game_seconds(4.2)
	eq(boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.BLOCKED, "protetto")


func test_one_stun_is_worth_one_third_at_most() -> void:
	await _spawn()
	boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	for i in 20:
		boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	eq(boss.health.points, 16, "si riprende dopo un terzo di vita")
	check(boss.shield_up, "scudo di nuovo su")
	eq(boss.phase, 2, "seconda fase")


func test_alternates_slash_and_slam() -> void:
	await _spawn()
	_hero(START - 3.0)
	hero.set_invulnerable(60.0)
	var seen: Array[StringName] = []
	boss.attacked.connect(func(kind: StringName) -> void: seen.append(kind))
	for i in 900:
		await frames(1)
		hero.position.x = boss.position.x - 3.0
		if seen.size() >= 4:
			break
	eq(seen, [&"slash", &"slam", &"slash", &"slam"], "attacchi")


func test_shockwave_hits_who_stays_down() -> void:
	_floor()
	_wave(4.0)
	_hero(10.0)
	await frames(60)
	eq(hero.health.points, 4, "a terra")


func test_shockwave_can_be_jumped() -> void:
	_floor()
	_wave(4.0)
	_hero(10.0)
	await frames(20)
	Input.action_press("jump")
	await frames(40)
	Input.action_release("jump")
	eq(hero.health.points, 6, "in salto")


func test_falling_stone_warns_first() -> void:
	_floor()
	_hero(10.0)
	var stone: FallingStone = load("res://enemies/falling_stone.tscn").instantiate()
	stone.position = Vector3(10, 11, 0)
	add_child(stone)
	await frames(30)
	eq(hero.health.points, 6, "prima avvisa")
	await frames(60)
	eq(hero.health.points, 5, "poi cade")


func test_killed_in_three_cycles() -> void:
	await _spawn()
	var dead := [false]
	boss.defeated.connect(func() -> void: dead[0] = true)
	for cycle in 3:
		check(not dead[0], "vivo al ciclo %d" % (cycle + 1))
		boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
		for i in 9:
			boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	check(dead[0], "sconfitto")


## Tempo di gioco: con il rallentatore un passo dura meno.
func _game_seconds(seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().physics_frame
		seconds -= get_physics_process_delta_time()


func _floor() -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(20, 1)
	block.grass_density = 0
	add_child(block)


func _spawn(awake := true) -> void:
	_floor()
	boss = load("res://enemies/boss.tscn").instantiate()
	boss.position = Vector3(START, 0.05, 0)
	add_child(boss)
	if awake:
		boss.start_fight()
	await frames(2)


func _hero(x: float) -> void:
	hero = HERO.instantiate()
	hero.position = Vector3(x, 0.05, 0)
	add_child(hero)


func _wave(x: float) -> void:
	var wave: Shockwave = load("res://enemies/shockwave.tscn").instantiate()
	wave.position = Vector3(x, 0, 0)
	wave.direction = 1
	add_child(wave)
