extends TestCase

const HERO := preload("res://hero/hero.tscn")
const ARMORED := preload("res://enemies/armored.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const START := 20.0

var hero: Hero
var armored: Armored


func test_shield_blocks_sword_and_stomp_from_both_sides() -> void:
	await _spawn()
	for x: float in [START - 1.0, START + 1.0]:
		eq(armored.take_hit(Hit.new(1, Hit.Type.SWORD, x)), Hit.Result.BLOCKED, "spada")
		eq(armored.take_hit(Hit.new(1, Hit.Type.STOMP, x)), Hit.Result.BLOCKED, "salto")
	eq(armored.health.points, 4, "vita intatta")
	check(armored.shield_up, "scudo intatto")


func test_hammer_breaks_shield_without_damage() -> void:
	await _spawn()
	var broken := [0]
	armored.shield_broken.connect(func() -> void: broken[0] += 1)
	check(_holds_shield(), "ha lo scudo in mano")
	eq(armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START - 1.0)), Hit.Result.BLOCKED, "martello")
	eq(armored.shield_up, false, "scudo rotto")
	eq(armored.health.points, 4, "vita")
	eq(broken[0], 1, "segnale")
	await frames(2)
	check(not _holds_shield(), "lo scudo non è più in mano")


func test_after_break_sword_and_stomp_hurt() -> void:
	await _spawn()
	armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START))
	eq(armored.take_hit(Hit.new(1, Hit.Type.SWORD, START)), Hit.Result.HURT, "spada")
	eq(armored.take_hit(Hit.new(1, Hit.Type.STOMP, START)), Hit.Result.HURT, "salto")
	eq(armored.health.points, 2, "vita")


func test_break_staggers() -> void:
	await _spawn()
	_hero(START - 5.0)
	armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START))
	await frames(5)
	var x := armored.position.x
	await frames(40)
	check(absf(armored.position.x - x) < 0.05, "barcolla sul posto")
	await frames(40)
	check(armored.position.x < x - 0.3, "poi torna ad avanzare")


func test_blocked_stomp_bounces_hero_unhurt() -> void:
	await _spawn()
	_hero(START, 5.0)
	var bounced := false
	for i in 60:
		await frames(1)
		if hero.velocity.y > 10.0:
			bounced = true
			break
	check(bounced, "rimbalzo")
	eq(hero.health.points, 6, "vita dell'eroe")
	eq(armored.health.points, 4, "vita del corazzato")


func test_blocked_sword_pushes_hero_back() -> void:
	await _spawn()
	armored.speed = 0.0
	armored.attack_range = 0.0
	_hero(START - 1.6)
	hero.has_sword = true
	await frames(5)
	var x := hero.position.x
	Input.action_press("sword")
	await frames(40)
	var back := x - hero.position.x
	check(back >= 0.7 and back <= 1.3, "arretra di %.2f" % back)
	eq(hero.health.points, 6, "vita dell'eroe")


func test_blocked_sword_pushes_running_hero_too() -> void:
	await _spawn()
	armored.speed = 0.0
	armored.attack_range = 0.0
	_hero(START - 4.0)
	hero.has_sword = true
	Input.action_press("move_right")
	await frames(12)
	Input.action_press("sword")
	var went_back := false
	for i in 25:
		await frames(1)
		went_back = went_back or hero.velocity.x < 0.0
	check(went_back, "respinto anche in corsa")
	eq(hero.health.points, 6, "nessun danno: non finisce addosso al nemico")


func test_walks_to_hero_in_zone() -> void:
	await _spawn()
	_hero(START - 5.5)
	await frames(60)
	eq(armored.facing, -1, "lo guarda")
	check(armored.position.x < START - 1.2, "avanza: %.2f" % armored.position.x)


func test_attack_is_telegraphed() -> void:
	await _spawn()
	_hero(START - 2.3)
	var started := -1
	var hurt := -1
	for i in 120:
		await frames(1)
		if started < 0 and armored.is_attacking():
			started = i
		if hero.health.points < 6:
			hurt = i
			break
	check(started >= 0, "attacca")
	check(hurt >= 0, "l'ascia raggiunge chi resta fermo")
	check(hurt - started >= 33, "preavviso di %d passi" % (hurt - started))
	eq(hero.health.points, 5, "un punto")


func test_damage_lands_when_axe_is_down() -> void:
	await _spawn()
	_hero(START - 2.3)
	var skeleton: Skeleton3D = armored.visual.find_children("*", "Skeleton3D", true, false)[0]
	var hand := skeleton.find_bone("handslot.r")
	for i in 120:
		await frames(1)
		if hero.health.points < 6:
			break
	eq(hero.health.points, 5, "colpito")
	var height := skeleton.get_bone_global_pose(hand).origin.y
	check(height < 0.9, "l'ascia è ancora a %.2f da terra" % height)


func test_attack_can_be_dodged() -> void:
	await _spawn()
	_hero(START - 2.3)
	for i in 60:
		await frames(1)
		if armored.is_attacking():
			break
	check(armored.is_attacking(), "attacca")
	await frames(15)
	Input.action_press("move_left")
	await frames(45)
	eq(hero.health.points, 6, "schivato")


func test_direction_is_locked_during_attack() -> void:
	await _spawn()
	_hero(START - 2.3)
	for i in 60:
		await frames(1)
		if armored.is_attacking():
			break
	hero.position.x = START + 2.3
	await frames(20)
	eq(armored.facing, -1, "resta girato dov'era")
	await frames(40)
	eq(hero.health.points, 6, "chi gli passa dietro si salva")


func test_never_leaves_zone() -> void:
	await _spawn()
	_hero(START - 9.0)
	var far := 0.0
	for i in 600:
		await frames(1)
		far = maxf(far, absf(armored.position.x - START))
	check(far <= armored.zone_half_width, "massima distanza %.2f" % far)


func test_returns_home() -> void:
	await _spawn()
	_hero(START - 5.5)
	await frames(90)
	check(armored.position.x < START - 1.5, "si era spostato")
	hero.position.x = 2.0
	await frames(180)
	check(absf(armored.position.x - START) < 0.2, "è tornato: %.2f" % armored.position.x)


func test_can_be_killed() -> void:
	await _spawn()
	armored.drop_chance = 0.0
	armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START))
	armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START))
	armored.take_hit(Hit.new(2, Hit.Type.HAMMER, START))
	eq(armored.health.points, 0, "vita")
	await frames(70)
	check(not is_instance_valid(armored), "sparisce")


func _spawn() -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(20, 1)
	block.grass_density = 0
	add_child(block)
	armored = ARMORED.instantiate()
	armored.position = Vector3(START, 0.05, 0)
	add_child(armored)
	await frames(5)


func _hero(x: float, y := 0.05) -> void:
	hero = HERO.instantiate()
	hero.position = Vector3(x, y, 0)
	add_child(hero)


func _holds_shield() -> bool:
	for holder: BoneAttachment3D in armored.find_children("*", "BoneAttachment3D", true, false):
		if holder.bone_name == "handslot.l":
			return true
	return false
