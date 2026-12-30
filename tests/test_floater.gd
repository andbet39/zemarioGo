extends TestCase
## Ciò che galleggia segue l'acqua, porta l'eroe e non lo incastra mai.

const ROOM := "res://tests/fixtures/citta_a.tscn"
const RAFT := preload("res://assets/city/raft.glb")
const HIGH := 0
const MID := 1
const LOW := 2
const BED := -9.3

var hero: Hero


func test_floater_follows_and_rests() -> void:
	await _enter(MID, "start")
	var raft := _raft(23.0)
	await frames(5)
	check(absf(raft.position.y - (Water.HEIGHTS[MID] + 0.35)) <= 0.06, "a galla: %s" % raft.position.y)
	Water.here().ring(LOW)
	await frames(200)
	check(is_equal_approx(raft.position.y, BED), "si posa sul fondo: %s" % raft.position.y)
	Water.here().ring(HIGH)
	await frames(200)
	check(absf(raft.position.y - (Water.HEIGHTS[HIGH] + 0.35)) <= 0.06, "e riparte: %s" % raft.position.y)


## Entrando nella stanza è già al suo posto: arrivarci di scatto spazzerebbe via chi c'è.
func test_floater_starts_afloat() -> void:
	await _enter(MID, "start")
	check(absf(_raft(23.0).position.y - (Water.HEIGHTS[MID] + 0.35)) <= 0.06, "subito a galla")


func test_floater_carries_the_hero() -> void:
	await _enter(MID, "start")
	var raft := _raft(23.0)
	hero.appear(Vector3(23.0, raft.position.y, 0.0), 1)
	await frames(20)
	Water.here().ring(HIGH)
	await frames(200)
	eq(hero.health.points, hero.health.max_points, "asciutto")
	check(hero.is_on_floor() and absf(hero.position.y - raft.position.y) < 0.15, "in piedi sulla zattera: %s" % hero.position)


func test_floater_never_traps_who_is_under() -> void:
	await _enter(HIGH, "sacca")
	var raft := _raft(28.0)
	Water.here().ring(LOW)
	await frames(200)
	check(is_equal_approx(raft.position.y, BED), "arrivata in fondo: %s" % raft.position.y)
	check(not _is_stuck(), "non è dentro un solido")
	await _walk("move_left", 25.8)
	await frames(5)
	check(raft.is_solid(), "e quando esce la zattera torna solida")


func test_floater_never_traps_under_a_ceiling() -> void:
	await _enter(MID, "start")
	var raft := _raft(23.0)
	var ceiling: TerrainBlock = preload("res://world/terrain_block.tscn").instantiate()
	ceiling.cells = Vector2i(3, 1)
	ceiling.position = Vector3(20.0, 0.0, 0.0)
	RoomManager.current_room.add_child(ceiling)
	hero.appear(Vector3(23.0, raft.position.y, 0.0), 1)
	hero.last_safe_position = Vector3(4, 0, 0)
	await frames(20)
	Water.here().ring(HIGH)
	await frames(260)
	check(not _is_stuck(), "non è dentro un solido")
	eq(hero.health.points, hero.health.max_points - 1, "è caduto in acqua, una volta")
	await _walk("move_left", hero.position.x - 1.0)


func _enter(level: int, entry: String) -> void:
	GameState.set_water(level)
	await RoomManager.go_to(ROOM, entry, true)
	hero = RoomManager.hero
	hero.set_invulnerable(0.0)


func _raft(x: float) -> Floater:
	var raft := Floater.new()
	raft.model = RAFT
	raft.size = Vector2(3.0, 0.7)
	raft.above = 0.35
	raft.rest_y = BED
	raft.position.x = x
	RoomManager.current_room.add_child(raft)
	return raft


func _walk(action: String, to: float) -> void:
	Input.action_press(action)
	for i in 60:
		await get_tree().physics_frame
		if hero.position.x < to:
			break
	Input.action_release(action)
	check(hero.position.x < to, "cammina: %s" % hero.position)


## Vero se il corpo dell'eroe, appena ristretto, tocca un solido.
func _is_stuck() -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.25
	body.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = hero.global_position + Vector3(0.0, 1.1, 0.0)
	query.collision_mask = 1
	return not hero.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
