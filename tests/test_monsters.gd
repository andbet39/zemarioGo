extends TestCase
## Mago e predone.

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")

var hero: Hero


func test_mage_warns_then_fires_at_hero() -> void:
	var mage := _spawn("mage", 16.0)
	_hero(8.0)
	await frames(6)
	check(mage.is_casting(), "carica")
	eq(_orbs().size(), 0, "prima avvisa")
	await frames(60)
	eq(_orbs().size(), 1, "poi lancia")
	check(_orbs()[0].velocity.x < 0.0, "verso l'eroe")


func test_orb_hurts_hero_and_is_gone() -> void:
	_spawn("mage", 14.0)
	_hero(8.0)
	await frames(170)
	eq(hero.health.points, 5, "un punto di danno")


func test_sword_destroys_orb() -> void:
	_floor()
	var orb: SoulOrb = load("res://enemies/soul_orb.tscn").instantiate()
	orb.position = Vector3(8, 1.2, 0)
	add_child(orb)
	eq(orb.take_hit(Hit.new(1, Hit.Type.SWORD, 7.0)), Hit.Result.HURT, "colpita")
	await frames(2)
	check(not is_instance_valid(orb), "svanita")


func test_orb_stops_at_walls() -> void:
	_floor()
	var wall: TerrainBlock = BLOCK.instantiate()
	wall.position = Vector3(10, 4, 0)
	wall.cells = Vector2i(1, 2)
	add_child(wall)
	var orb: SoulOrb = load("res://enemies/soul_orb.tscn").instantiate()
	orb.position = Vector3(7, 1.2, 0)
	orb.velocity = Vector3(6, 0, 0)
	add_child(orb)
	await frames(60)
	check(not is_instance_valid(orb), "si spegne sul muro")


func test_mage_ignores_far_hero() -> void:
	var mage := _spawn("mage", 30.0)
	_hero(5.0)
	await frames(60)
	check(not mage.is_casting() and _orbs().is_empty(), "troppo lontano")


func test_rogue_warns_then_leaps() -> void:
	var rogue := _spawn("rogue", 13.0)
	_hero(8.0)
	hero.set_invulnerable(60.0)
	await frames(8)
	var x := rogue.position.x
	await frames(8)
	check(absf(rogue.position.x - x) < 0.1 and rogue.is_on_floor(), "si accuccia")
	var highest := 0.0
	for i in 50:
		await frames(1)
		highest = maxf(highest, rogue.position.y)
	check(highest > 1.2, "salta: %.1f" % highest)
	check(rogue.position.x < 10.5, "arriva vicino: %.1f" % rogue.position.x)


func test_rogue_does_not_leap_into_void() -> void:
	var rogue := _spawn("rogue", 3.0)
	_hero(8.0)
	hero.position = Vector3(-3, 1, 0)
	hero.gravity_down = 0.0
	hero.gravity_up = 0.0
	hero.set_invulnerable(60.0)
	for i in 180:
		await frames(1)
		if rogue.position.y < -1.0:
			break
	check(rogue.position.y > -0.5, "resta sul terreno")


func test_both_can_be_stomped() -> void:
	for kind in ["mage", "rogue"]:
		var enemy := _spawn(kind, 10.0)
		var before := enemy.health.points
		enemy.take_hit(Hit.new(1, Hit.Type.STOMP, 10.0))
		eq(enemy.health.points, before - 1, kind)
		enemy.free()


func _floor() -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(20, 1)
	block.grass_density = 0
	add_child(block)


func _spawn(kind: String, x: float) -> Enemy:
	_floor()
	var enemy: Enemy = load("res://enemies/%s.tscn" % kind).instantiate()
	enemy.position = Vector3(x, 0.05, 0)
	enemy.drop_chance = 0.0
	add_child(enemy)
	return enemy


func _hero(x: float) -> void:
	hero = HERO.instantiate()
	hero.position = Vector3(x, 0.05, 0)
	add_child(hero)


func _orbs() -> Array:
	return find_children("*", "SoulOrb", true, false)
