extends TestCase

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const GROUND := 0.1


## Bersaglio finto: registra i colpi e risponde come gli si chiede.
class Dummy extends Node3D:
	var hits: Array[Hit] = []
	var answer := Hit.Result.HURT

	func _init(at: Vector3) -> void:
		position = at
		var box := Hurtbox.new()
		box.target = self
		box.collision_layer = 16
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		box.add_child(shape)
		add_child(box)

	func take_hit(hit: Hit) -> Hit.Result:
		hits.append(hit)
		return answer


var hero: Hero


func test_sword_hits_once_for_1() -> void:
	await _arena()
	var dummy := _dummy(1.2)
	await _tap("sword", 40)
	eq(dummy.hits.size(), 1, "colpi")
	if dummy.hits.size() == 1:
		eq(dummy.hits[0].damage, 1, "danno")
		eq(dummy.hits[0].type, Hit.Type.SWORD, "tipo")
		check(absf(dummy.hits[0].source_x - hero.position.x) < 0.01, "origine del colpo")


func test_sword_only_hits_in_front() -> void:
	await _arena()
	var behind := _dummy(-1.4)
	await _tap("sword", 40)
	eq(behind.hits.size(), 0, "alle spalle")
	hero.facing = -1
	await _tap("sword", 40)
	eq(behind.hits.size(), 1, "dopo essersi girato")


func test_hits_target_already_inside() -> void:
	await _arena()
	var dummy := _dummy(0.6)
	await frames(20)
	eq(dummy.hits.size(), 0, "la spada ferma non colpisce")
	await _tap("sword", 40)
	eq(dummy.hits.size(), 1, "colpi")


func test_no_sword_no_attack() -> void:
	await _arena()
	hero.has_sword = false
	hero.has_hammer = false
	var dummy := _dummy(1.2)
	await _tap("sword", 40)
	await _tap("hammer", 60)
	eq(dummy.hits.size(), 0, "colpi")


func test_sword_works_in_air() -> void:
	await _arena()
	hero.position.y = 8.0
	var dummy := _dummy(1.2)
	dummy.position.y = 7.5
	await _tap("sword", 12)
	eq(dummy.hits.size(), 1, "colpi")


func test_sword_does_not_slow_the_run() -> void:
	await _arena()
	Input.action_press("move_right")
	await frames(10)
	await _tap("sword", 5)
	eq(hero.velocity.x, hero.run_speed, "velocità")
	check(hero.visual.is_action_playing(), "il fendente continua in corsa")


func test_hammer_hits_for_2() -> void:
	await _arena()
	var dummy := _dummy(1.2)
	await _tap("hammer", 60)
	eq(dummy.hits.size(), 1, "colpi")
	if dummy.hits.size() == 1:
		eq(dummy.hits[0].damage, 2, "danno")
		eq(dummy.hits[0].type, Hit.Type.HAMMER, "tipo")


func test_hammer_stops_the_hero() -> void:
	await _arena()
	Input.action_press("move_right")
	await frames(10)
	await _tap("hammer", 12)
	var x := hero.position.x
	Input.action_press("jump")
	await frames(15)
	eq(hero.position.x, x, "fermo durante il colpo")
	check(hero.is_on_floor(), "non salta durante il colpo")
	await frames(25)
	check(hero.position.x > x + 1.0, "poi riparte")


func test_hammer_not_in_air() -> void:
	await _arena()
	hero.position.y = 10.0
	var dummy := _dummy(1.2)
	dummy.position.y = 9.0
	await _tap("hammer", 25)
	eq(dummy.hits.size(), 0, "colpi")
	check(not hero.visual.is_action_playing(), "nessuna animazione")


func test_mashing_never_overlaps() -> void:
	await _arena()
	var boxes: Array[Node] = hero.find_children("*", "Hitbox", true, false)
	eq(boxes.size(), 2, "aree d'attacco")
	var used := {}
	for i in 60:
		for action: String in ["sword", "hammer"]:
			if i % 2 == 0:
				Input.action_press(action)
			else:
				Input.action_release(action)
		await frames(1)
		var active := boxes.filter(func(b: Hitbox) -> bool: return b.is_active())
		check(active.size() <= 1, "frame %d: due aree attive" % i)
		for box: Hitbox in active:
			used[box] = true
	check(used.size() > 0, "almeno un attacco è partito")


func test_hurt_then_invulnerable_1s() -> void:
	await _arena()
	var e := Hit.new(1, Hit.Type.ENEMY, hero.position.x + 1.0)
	eq(hero.take_hit(e), Hit.Result.HURT, "primo")
	eq(hero.health.points, 5, "vita")
	eq(hero.take_hit(e), Hit.Result.IGNORED, "subito dopo")
	check(hero.is_invulnerable(), "invulnerabile")
	await frames(55)
	eq(hero.take_hit(e), Hit.Result.IGNORED, "dopo 0,9 s")
	await frames(6)
	eq(hero.take_hit(e), Hit.Result.HURT, "dopo 1 s")


func test_blinking_ends_visible() -> void:
	await _arena()
	hero.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0))
	var hidden := 0
	for i in 60:
		await frames(1)
		hidden += int(not hero.visual.visible)
	check(hidden > 10, "lampeggia")
	await frames(5)
	check(hero.visual.visible, "alla fine si vede")


func test_knockback_away_from_source() -> void:
	await _arena()
	var x := hero.position.x
	Input.action_press("move_right")
	hero.take_hit(Hit.new(1, Hit.Type.ENEMY, x + 1.0))
	await frames(10)
	check(hero.position.x < x - 0.5, "spinto a sinistra: %.2f" % (hero.position.x - x))
	check(hero.position.y > 0.3, "e in alto")
	await frames(30)
	check(hero.velocity.x > 0.0, "poi riprende il controllo")


func test_hurt_cancels_attack() -> void:
	await _arena()
	var dummy := _dummy(1.2)
	await _tap("hammer", 10)
	hero.take_hit(Hit.new(1, Hit.Type.ENEMY, hero.position.x + 1.0))
	await frames(50)
	eq(dummy.hits.size(), 0, "colpi")


func test_died_emitted_once() -> void:
	await _arena()
	var deaths := [0]
	hero.died.connect(func() -> void: deaths[0] += 1)
	eq(hero.take_hit(Hit.new(99, Hit.Type.ENEMY, 0.0)), Hit.Result.HURT, "colpo mortale")
	eq(hero.health.points, 0, "la vita non va sotto zero")
	eq(hero.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0)), Hit.Result.IGNORED, "da morto")
	hero.health.damage(1)
	eq(deaths[0], 1, "morti")
	Input.action_press("move_right")
	await frames(60)
	eq(hero.velocity.x, 0.0, "da morto non cammina")
	hero.health.reset()
	eq(hero.health.points, 6, "vita piena")
	hero.health.damage(6)
	eq(deaths[0], 2, "dopo il ripristino può morire di nuovo")


func test_heal_stops_at_max() -> void:
	await _arena()
	hero.health.damage(1)
	hero.health.heal(5)
	eq(hero.health.points, 6, "vita")


func test_bounce() -> void:
	await _arena()
	hero.bounce()
	await frames(1)
	check(hero.velocity.y > 12.0, "rimbalzo: %.1f" % hero.velocity.y)


func test_freeze_suspends_hero_then_resumes() -> void:
	await _arena()
	Input.action_press("move_right")
	await frames(10)
	hero.freeze(0.1)
	var x := hero.position.x
	await frames(5)
	eq(hero.position.x, x, "fermo")
	await frames(6)
	check(hero.position.x > x, "riparte")


func test_weapon_is_lit_like_hero() -> void:
	await _arena()
	await _tap("hammer", 5)
	_check_lit("durante il martello")
	await frames(60)
	_check_lit("dopo il martello")


func test_shows_the_weapon_in_use() -> void:
	await _arena()
	check(_in_hand().begins_with("sword"), "riposo: %s" % _in_hand())
	await _tap("hammer", 5)
	check(_in_hand().begins_with("hammer"), "martello: %s" % _in_hand())
	await frames(60)
	check(_in_hand().begins_with("sword"), "dopo: %s" % _in_hand())
	hero.has_sword = false
	hero.has_hammer = false
	eq(_in_hand(), "", "senza armi")


func test_shake_ends_where_it_started() -> void:
	var target := Node3D.new()
	add_child(target)
	var cameras: Array[SideCamera] = []
	for i in 2:
		var camera := SideCamera.new()
		camera.target = target
		add_child(camera)
		cameras.append(camera)
	cameras[0].shake(0.3, 0.2)
	var moved := 0.0
	for i in 10:
		await frames(1)
		moved = maxf(moved, cameras[0].position.distance_to(cameras[1].position))
	check(moved > 0.05 and moved < 0.6, "si è mossa di %.2f" % moved)
	await frames(5)
	eq(cameras[0].position, cameras[1].position, "posizione finale")


func _arena() -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(30, 1)
	block.position.x = -30.0
	block.grass_density = 0
	add_child(block)
	hero = HERO.instantiate()
	hero.position = Vector3(0, GROUND, 0)
	add_child(hero)
	hero.has_sword = true
	hero.has_hammer = true
	await frames(10)


func _dummy(offset: float) -> Dummy:
	var dummy := Dummy.new(Vector3(hero.position.x + offset, 1.0, 0.0))
	add_child(dummy)
	return dummy


func _tap(action: String, then_wait: int) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(then_wait)


func _in_hand() -> String:
	var holder := _holder("handslot.r")
	return String(holder.get_child(0).name) if holder != null else ""


func _holder(bone: String) -> BoneAttachment3D:
	for holder: BoneAttachment3D in hero.find_children("*", "BoneAttachment3D", true, false):
		if holder.bone_name == bone:
			return holder
	return null


func _check_lit(when: String) -> void:
	var count := 0
	for holder in hero.find_children("*", "BoneAttachment3D", true, false):
		for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			count += 1
			eq(mesh.layers, 3, "%s: %s" % [when, mesh.name])
	check(count > 0, "%s: c'è un'arma" % when)
