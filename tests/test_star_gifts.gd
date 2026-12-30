extends TestCase
## I premi delle costellazioni: falce di luce, dardo che trapassa, lume lungo, mantello di stelle.

const ROOM := "res://tests/fixtures/faro_a.tscn"
const BLOCK := preload("res://world/terrain_block.tscn")
const ROCK := preload("res://world/breakable_rock.tscn")
const SLAB := preload("res://world/hidden_slab.tscn")
const CLOAK := "res://visual/star_cloak.tres"


## Bersaglio finto: registra i colpi.
class Dummy extends Node3D:
	var hits: Array[Hit] = []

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
		return Hit.Result.HURT


## Presa dalla falce, si butta sotto la lama ancora attiva.
class Lunger extends Dummy:
	func take_hit(hit: Hit) -> Hit.Result:
		position.x -= 1.5
		return super(hit)


var hero: Hero


func test_sickle_reaches_five_metres() -> void:
	await _enter("arthur", ["spada"])
	var near := _dummy(4.5)
	await _tap("sword", 40)
	eq(near.hits.size(), 1, "a 4,5")
	if near.hits.size() == 1:
		eq([near.hits[0].damage, near.hits[0].type], [1, Hit.Type.SPELL], "danno e tipo")
	near.free()
	var far := _dummy(7.0)
	await _tap("sword", 40)
	eq(far.hits.size(), 0, "a 7")
	eq(_count("Sickle"), 0, "spenta a fine corsa")


func test_sword_and_sickle_do_not_add_up() -> void:
	await _enter("arthur", ["spada"])
	var near := _dummy(1.3)
	await _tap("sword", 40)
	eq(near.hits.size(), 1, "colpi")
	if near.hits.size() == 1:
		eq(near.hits[0].type, Hit.Type.SWORD, "vince la lama")


## Correndo, la lama arriva su chi la falce ha già preso, o il contrario.
func test_sword_and_sickle_do_not_add_up_while_running() -> void:
	await _enter("arthur", ["spada"])
	var from := hero.position
	for i in 16:
		var distance := 2.4 + i * 0.1
		hero.appear(from, 1)
		Input.action_press("move_right")
		await frames(10)
		# La distanza si conta dal momento del colpo, 0,08 s dopo il tasto.
		Input.action_press("sword")
		await frames(2)
		Input.action_release("sword")
		await frames(3)
		var dummy := _dummy(distance)
		await frames(25)
		Input.action_release("move_right")
		eq(dummy.hits.size(), 1, "a %.1f" % distance)
		dummy.free()
		await frames(10)


## L'altro ordine: prima la falce, poi la lama. Da fermi non capita, perciò si muove il bersaglio.
func test_blade_skips_whom_the_sickle_took() -> void:
	await _enter("arthur", ["spada"])
	var lunger := Lunger.new(Vector3(hero.position.x + 2.7, 1.0, 0.0))
	RoomManager.current_room.add_child(lunger)
	await _tap("sword", 40)
	eq(lunger.hits.size(), 1, "colpi")
	if not lunger.hits.is_empty():
		eq(lunger.hits[0].type, Hit.Type.SPELL, "lo prende la falce")
	check(lunger.position.x < hero.position.x + 1.5, "ed è finito sotto la lama")


func test_no_sickle_when_hurt_or_incomplete() -> void:
	await _enter("arthur", ["spada"])
	var dummy := _dummy(4.5)
	hero.health.damage(1)
	check(not hero.is_unhurt(), "ferito")
	await _tap("sword", 40)
	eq(dummy.hits.size(), 0, "con mezzo cuore in meno")
	hero.health.reset()
	check(hero.is_unhurt(), "sano")
	GameState.new_game()
	for star: Dictionary in StarSky.LIST.spada.stars.slice(0, 7):
		GameState.set_flag(star.id)
	await _tap("sword", 40)
	eq(dummy.hits.size(), 0, "con sette stelle")


func test_shield_and_walls_stop_it() -> void:
	await _enter("arthur", ["spada"])
	var guard := _enemy("armored", hero.position.x + 3.5) as Armored
	var behind := _dummy(5.0)
	await _tap("sword", 40)
	check(guard.shield_up, "lo scudo regge")
	eq(guard.health.points, guard.health.max_points, "illeso")
	eq(behind.hits.size(), 0, "dietro lo scudo")
	guard.free()
	# Anche uno scudo già a portata di spada: la falce non gli passa attraverso.
	guard = _enemy("armored", hero.position.x + 1.6) as Armored
	await _tap("sword", 40)
	eq(behind.hits.size(), 0, "dietro lo scudo vicino")
	guard.free()
	hero.appear(Vector3(3, 0, 0), 1)
	await frames(5)
	var wall: TerrainBlock = BLOCK.instantiate()
	wall.cells = Vector2i(1, 2)
	wall.position = Vector3(hero.position.x + 2.0, 4.0, 0.0)
	RoomManager.current_room.add_child(wall)
	behind.position.x = hero.position.x + 4.8
	await frames(5)
	await _tap("sword", 40)
	eq(behind.hits.size(), 0, "dietro il muro")
	wall.free()
	var rock: BreakableRock = ROCK.instantiate()
	rock.position = Vector3(hero.position.x + 3.0, 4.0, 0.0)
	RoomManager.current_room.add_child(rock)
	await frames(5)
	await _tap("sword", 40)
	check(is_instance_valid(rock) and not rock.is_queued_for_deletion(), "masso intero")


func test_dart_goes_through_one() -> void:
	await _enter("mago", ["spada"])
	var row: Array[Enemy] = []
	for x: float in [3.0, 5.0, 7.0]:
		row.append(_enemy("minion", hero.position.x + x))
	await _tap("sword", 60)
	eq(row.map(_lost), [1, 1, 0], "danni in fila")
	for enemy in row:
		enemy.free()
	var guard := _enemy("armored", hero.position.x + 3.0) as Armored
	var behind := _enemy("minion", hero.position.x + 5.0)
	await _tap("sword", 60)
	check(guard.shield_up, "lo scudo regge")
	eq(_lost(behind), 0, "lo scudo lo ferma")
	guard.free()
	behind.free()
	hero.health.damage(1)
	var first := _enemy("minion", hero.position.x + 3.0)
	var second := _enemy("minion", hero.position.x + 5.0)
	await _tap("sword", 60)
	eq([_lost(first), _lost(second)], [1, 0], "da ferito si ferma al primo")


func test_lume_lasts_twice() -> void:
	for complete: bool in [false, true]:
		GameState.new_game()
		await _enter("mago", ["lanterna"] if complete else [])
		var hover := 2.4 if complete else 1.2
		var solid := 10.0 if complete else 5.0
		var slab: HiddenSlab = SLAB.instantiate()
		slab.position = hero.position + Vector3(9.0, 5.0, 0.0)
		RoomManager.current_room.add_child(slab)
		await _tap("hammer", 0)
		var lume: Lume = null
		while lume == null or lume.flying:
			await frames(1)
			lume = get_tree().get_first_node_in_group(Lume.GROUP)
		var hovering := 0
		while get_tree().get_first_node_in_group(Lume.GROUP) != null:
			await frames(1)
			hovering += 1
		check(absf(hovering / 60.0 - hover) < 0.1, "sospeso %.2f s invece di %.1f" % [hovering / 60.0, hover])
		var held := 0
		while slab.is_solid():
			await frames(1)
			held += 1
		check(absf(held / 60.0 - solid) < 0.1, "lastra %.2f s invece di %.1f" % [held / 60.0, solid])
		slab.free()


func test_cloak_for_both() -> void:
	await _enter("arthur", [])
	_check_cape("Knight_Cape", false)
	for star: Dictionary in StarSky.LIST.campana.stars:
		GameState.set_flag(star.id)
	RoomManager.equip_hero()
	_check_cape("Knight_Cape", true)
	RoomManager.change_character("mago")
	_check_cape("Mage_Cape", true)
	RoomManager.change_character("arthur")
	_check_cape("Knight_Cape", true)
	hero.visual.flash()
	_check_cape("Knight_Cape", true)
	check(_cape("Knight_Cape").material_overlay != null, "il lampo si vede sopra il mantello")
	hero.visual.wear_stars(false)
	_check_cape("Knight_Cape", false)


func test_title_wears_the_cloak() -> void:
	for star: Dictionary in StarSky.LIST.campana.stars:
		GameState.set_flag(star.id)
	GameState.set_flag("sword")
	GameState.save_game()
	GameState.flush()
	await RoomManager.show_title()
	var title := RoomManager.screen as TitleScreen
	var knight: CharacterVisual = title.get_node("Knight")
	check((knight.find_child("Knight_Cape", true, false) as MeshInstance3D).material_override == load(CLOAK), "la figura ha il mantello")
	var shade: MeshInstance3D = title.choice.shades[0].find_child("Mage_Cape", true, false)
	check(shade.material_override != load(CLOAK), "la sagoma resta nera")


func test_same_jump_with_every_gift() -> void:
	var jumps: Array[Vector2] = []
	for gifts: Array in [[], StarSky.LIST.keys()]:
		GameState.new_game()
		await _enter("arthur", gifts)
		hero.appear(Vector3(-2, 0, 0), 1)
		Input.action_press("move_right")
		await frames(20)
		var speed := hero.velocity.x
		var top := 0.0
		Input.action_press("jump")
		await frames(3)
		while not hero.is_on_floor():
			top = maxf(top, hero.position.y)
			await frames(1)
		jumps.append(Vector2(speed, top))
		Input.action_release("move_right")
		Input.action_release("jump")
	eq(StarSky.lit(), 40, "tutte le stelle")
	check(jumps[0].y > 3.0, "salta davvero")
	check(jumps[0].distance_to(jumps[1]) < 0.01, "%s e %s" % jumps)


func _enter(who: String, constellations: Array) -> void:
	for flag: String in ["sword", "hammer", "mago"]:
		GameState.set_flag(flag)
	for constellation: String in constellations:
		for star: Dictionary in StarSky.LIST[constellation].stars:
			GameState.set_flag(star.id)
	GameState.character = who
	await RoomManager.go_to(ROOM, "", true)
	hero = RoomManager.hero
	await frames(5)


func _tap(action: String, then_wait: int) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(then_wait)


func _dummy(offset: float) -> Dummy:
	var dummy := Dummy.new(Vector3(hero.position.x + offset, 1.0, 0.0))
	RoomManager.current_room.add_child(dummy)
	return dummy


## Un mostro che non si muove: qui conta solo se viene colpito.
func _enemy(kind: String, x: float) -> Enemy:
	var enemy: Enemy = load("res://enemies/%s.tscn" % kind).instantiate()
	enemy.position = Vector3(x, 0.05, 0.0)
	RoomManager.current_room.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy


func _lost(enemy: Enemy) -> int:
	return enemy.health.max_points - enemy.health.points


func _count(type: String) -> int:
	return RoomManager.current_room.find_children("*", type, true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


func _cape(mesh: String) -> MeshInstance3D:
	return hero.visual.find_child(mesh, true, false)


func _check_cape(mesh: String, starry: bool) -> void:
	var cape := _cape(mesh)
	check(cape != null, "%s c'è" % mesh)
	if cape != null:
		var want: Material = load(CLOAK) if starry else null
		check(cape.material_override == want, "%s: stelle %s" % [mesh, "attese" if starry else "di troppo"])
