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


func test_shield_needs_one_more_blow_each_phase() -> void:
	await _spawn()
	for blows in [1, 2, 3]:
		eq(boss.phase, blows, "fase")
		for i in blows:
			check(boss.shield_up, "fase %d: scudo su prima del colpo %d" % [blows, i + 1])
			boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
		check(boss.is_stunned(), "fase %d: stordito dopo %d colpi" % [blows, blows])
		for i in 8:
			boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	check(not boss.is_alive(), "sconfitto")


## Dopo ogni colpo del Re ci deve stare una martellata intera, con il tempo di reagire.
func test_last_phase_still_leaves_room_for_a_hammer_blow() -> void:
	await _spawn()
	var first := boss.pause_seconds
	while boss.phase < Boss.PHASES:
		for i in boss.phase:
			boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
		for i in 20:
			boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	check(boss.pause_seconds < first, "più incalzante che all'inizio")
	check(boss.pause_seconds >= Hero.hammer_attack.seconds + 0.2, "pausa di %.2f s" % boss.pause_seconds)


func test_each_phase_leaves_two_half_hearts() -> void:
	await _spawn()
	boss.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	for i in 8:
		boss.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await frames(2)
	eq(find_children("*", "HeartDrop", true, false).size(), 2, "cuori")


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
		for i in cycle + 1:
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


func test_arena_closes_then_opens_shortcut() -> void:
	var room := await _arena()
	var entrance: Gate = room.get_node("Actors/Ingresso")
	var shortcut: Gate = room.get_node("Actors/Scorciatoia")
	check(entrance.is_open and not shortcut.is_open, "si entra, non si esce dall'altra parte")
	RoomManager.hero.appear(Vector3(9.5, 0, 0), 1)
	await frames(20)
	check(not entrance.is_open, "l'ingresso si chiude")
	await _game_seconds(4.0)
	check(RoomManager.hud.is_boss_shown(), "si vede la vita del Re")
	var king: Boss = room.get_node("Actors/Re")
	RoomManager.hero.set_invulnerable(60.0)
	for i in 3:
		for j in i + 1:
			king.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
		for j in 8:
			king.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
		await _game_seconds(1.2)
	await _game_seconds(BossArena.CALM_SECONDS + 2.0)
	check(GameState.has_flag("boss"), "Re sconfitto")
	check(entrance.is_open and shortcut.is_open, "cancelli aperti")
	check(not RoomManager.hud.is_boss_shown(), "la barra sparisce")


func test_no_safe_corner_in_the_arena() -> void:
	var room := await _arena()
	RoomManager.hero.appear(Vector3(9.5, 0, 0), 1)
	await frames(10)
	RoomManager.hero.appear(Vector3(6.6, 0, 0), 1)
	RoomManager.hero.set_invulnerable(60.0)
	var hits := [0]
	(room.get_node("Actors/Re") as Boss).attacked.connect(func(_kind: StringName) -> void: hits[0] += 1)
	await _game_seconds(16.0)
	check(hits[0] > 0, "il Re arriva anche vicino al cancello")


func test_death_resets_fight() -> void:
	GameState.set_checkpoint("res://rooms/d2.tscn", "checkpoint")
	var room := await _arena()
	RoomManager.hero.appear(Vector3(9.5, 0, 0), 1)
	await _game_seconds(4.0)
	RoomManager.hero.take_hit(Hit.new(99, Hit.Type.SWORD, 0.0))
	for i in 300:
		await get_tree().physics_frame
		if RoomManager.current_room != room and not RoomManager.transitioning:
			break
	eq(RoomManager.current_room.scene_file_path, "res://rooms/d2.tscn", "si riparte dal checkpoint")
	check(not RoomManager.hud.is_boss_shown(), "niente barra")
	eq(Sound.playing_music(), &"dungeon", "la musica torna calma")
	room = await _arena()
	var king: Boss = room.get_node("Actors/Re")
	check(not king.active and king.health.points == king.health.max_points, "il Re dorme di nuovo")


func test_defeated_boss_does_not_return() -> void:
	GameState.set_flag("boss")
	var room := await _arena()
	check(room.get_node_or_null("Actors/Re") == null, "trono vuoto")
	check((room.get_node("Actors/Scorciatoia") as Gate).is_open, "scorciatoia aperta")
	RoomManager.hero.appear(Vector3(9.5, 0, 0), 1)
	await frames(30)
	check((room.get_node("Actors/Ingresso") as Gate).is_open, "l'ingresso non si chiude")


func _arena() -> Room:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	await RoomManager.go_to("res://rooms/d3.tscn", "from_d2", true)
	await frames(10)
	return RoomManager.current_room
