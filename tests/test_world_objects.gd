extends TestCase

const ROOM := "res://tests/fixtures/room_a.tscn"


func test_pickup_sets_flag_and_is_gone_on_return() -> void:
	await _start()
	_add_pickup("sword", 8.0)
	await _walk_to(8.0)
	check(GameState.has_flag("sword"), "flag")
	check(RoomManager.hero.has_sword, "spada in mano")
	var again := _add_pickup("sword", 12.0)
	await frames(2)
	check(again.taken and again.find_child("Item", true, false) == null, "non ricompare")


func test_pickup_cannot_be_jumped_over() -> void:
	await _start()
	_add_pickup("sword", 9.0)
	_block(Vector3(6, 8, 0), Vector2i(4, 2))
	RoomManager.hero.position.x = 5.0
	Input.action_press("move_right")
	await frames(8)
	Input.action_press("jump")
	await frames(60)
	_release()
	check(GameState.has_flag("sword"), "raccolta anche saltando")


func test_heart_raises_max_and_heals() -> void:
	await _start()
	RoomManager.hero.health.damage(3)
	_add_pickup("heart", 8.0)
	await _walk_to(8.0)
	eq([RoomManager.hero.health.points, RoomManager.hero.health.max_points], [8, 8], "vita")


func test_ember_counts_once() -> void:
	await _start()
	var ember: Ember = load("res://world/ember.tscn").instantiate()
	ember.position = Vector3(8, 1, 0)
	ember.name = "prova"
	RoomManager.current_room.add_child(ember)
	ember.owner = RoomManager.current_room
	await _walk_to(8.0)
	eq(GameState.count_flags("ember/"), 1, "favilla presa")
	check(GameState.has_flag("ember/room_a/prova"), "identificativo")


func test_rock_ignores_sword_breaks_with_hammer() -> void:
	await _start()
	var rock := _add_rock()
	eq(rock.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.BLOCKED, "spada")
	eq(rock.take_hit(Hit.new(1, Hit.Type.STOMP, 0.0)), Hit.Result.BLOCKED, "salto")
	check(not GameState.has_flag("rock_x"), "ancora intero")
	await _walk_to(10.0, 60)
	check(RoomManager.hero.position.x < 8.0, "blocca il passaggio")
	eq(rock.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0)), Hit.Result.HURT, "martello")
	check(GameState.has_flag("rock_x"), "flag")
	await _walk_to(12.0)
	check(RoomManager.hero.position.x > 11.0, "passaggio libero")


func test_real_hammer_breaks_rock() -> void:
	await _start()
	_add_rock()
	RoomManager.hero.has_hammer = true
	RoomManager.hero.position.x = 6.6
	await frames(3)
	Input.action_press("hammer")
	await frames(60)
	_release()
	check(GameState.has_flag("rock_x"), "martellata vera")


func test_broken_rock_stays_broken() -> void:
	await _start()
	GameState.set_flag("rock_x")
	var rock := _add_rock()
	await frames(2)
	check(not is_instance_valid(rock), "non ricompare")


func test_gate_opens_on_flag() -> void:
	await _start()
	var gate := _add_gate()
	await _walk_to(12.0, 60)
	check(not gate.is_open and RoomManager.hero.position.x < 8.3, "chiuso: x = %.2f" % RoomManager.hero.position.x)
	GameState.set_flag("g")
	check(gate.is_open, "aperto")
	await frames(60)
	await _walk_to(12.0)
	check(RoomManager.hero.position.x > 11.0, "si passa")
	var other := _add_gate()
	await frames(2)
	check(other.is_open and other.bars_height() > 3.5, "al rientro è già aperto")


func test_checkpoint_saves_and_heals() -> void:
	await _start()
	RoomManager.hero.health.damage(4)
	var checkpoint: Checkpoint = load("res://world/checkpoint.tscn").instantiate()
	checkpoint.entry_id = "right"
	checkpoint.position = Vector3(8, 0, 0)
	RoomManager.current_room.add_child(checkpoint)
	await _walk_to(8.0)
	eq(RoomManager.hero.health.points, 6, "vita piena")
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [ROOM, "right"], "checkpoint")
	check(checkpoint.is_lit, "acceso")


func test_stele_shows_text_only_when_near() -> void:
	await _start()
	var stele: Stele = load("res://world/stele.tscn").instantiate()
	stele.text = "Qui dorme il re."
	stele.position = Vector3(8, 0, 0)
	RoomManager.current_room.add_child(stele)
	await _walk_to(8.0)
	eq(RoomManager.hud.lore_text(), "Qui dorme il re.", "si legge")
	await _walk_to(16.0)
	eq(RoomManager.hud.lore_text(), "", "sparisce")


func test_slab_crumbles_and_returns() -> void:
	await _start()
	var slab: CrumblingSlab = load("res://world/crumbling_slab.tscn").instantiate()
	slab.position = Vector3(23, 0, 0)
	RoomManager.current_room.add_child(slab)
	var hero := RoomManager.hero
	hero.position = Vector3(23, 0.1, 0)
	await frames(15)
	check(hero.is_on_floor(), "all'inizio regge")
	var safe := hero.last_safe_position
	check(safe.x < 20.0, "non è terreno sicuro")
	await frames(60)
	check(not hero.is_on_floor() or hero.position.x < 20.0, "poi cede")
	await frames(240)
	check(slab.is_solid(), "ricompare")


func test_lift_carries_hero() -> void:
	await _start()
	var lift: Lift = load("res://world/lift.tscn").instantiate()
	lift.position = Vector3(23, 0, 0)
	lift.travel = Vector3(0, 6, 0)
	RoomManager.current_room.add_child(lift)
	RoomManager.hero.position = Vector3(23, 0.1, 0)
	var highest := 0.0
	for i in 400:
		await frames(1)
		highest = maxf(highest, RoomManager.hero.position.y)
	check(highest > 5.5, "sale con la piattaforma: %.1f" % highest)
	check(absf(RoomManager.hero.position.x - 23.0) < 0.2, "resta sopra")


func test_hud_shows_half_hearts() -> void:
	await _start()
	RoomManager.hero.health.damage(1)
	eq(RoomManager.hud.hearts.counts(), Vector3i(2, 1, 0), "2 pieni, 1 mezzo, 0 vuoti")
	RoomManager.hero.health.damage(3)
	eq(RoomManager.hud.hearts.counts(), Vector3i(1, 0, 2), "1 pieno, 2 vuoti")


func test_hint_disappears() -> void:
	await _start()
	RoomManager.hud.show_hint("Prova")
	eq(RoomManager.hud.hint_text(), "Prova", "compare")
	await frames(300)
	eq(RoomManager.hud.hint_text(), "", "sparisce")


func _start() -> void:
	RoomManager.start_room = ROOM
	await RoomManager.go_to(ROOM, "start", true)
	await frames(2)


func _add_pickup(item: String, x: float) -> Pickup:
	var pickup: Pickup = load("res://world/pickup.tscn").instantiate()
	pickup.item = item
	pickup.position = Vector3(x, 0, 0)
	RoomManager.current_room.add_child(pickup)
	return pickup


func _add_rock() -> BreakableRock:
	var rock: BreakableRock = load("res://world/breakable_rock.tscn").instantiate()
	rock.flag = "rock_x"
	rock.cells = Vector2i(1, 2)
	rock.position = Vector3(8, 4, 0)
	RoomManager.current_room.add_child(rock)
	return rock


func _add_gate() -> Gate:
	var gate: Gate = load("res://world/gate.tscn").instantiate()
	gate.open_flag = "g"
	gate.position = Vector3(9, 0, 0)
	RoomManager.current_room.add_child(gate)
	return gate


func _block(at: Vector3, cells: Vector2i) -> void:
	var block: TerrainBlock = load("res://world/terrain_block.tscn").instantiate()
	block.cells = cells
	block.position = at
	RoomManager.current_room.add_child(block)


func _walk_to(x: float, limit := 240) -> void:
	for i in limit:
		if absf(RoomManager.hero.position.x - x) < 0.4:
			break
		_release()
		Input.action_press("move_right" if x > RoomManager.hero.position.x else "move_left")
		await frames(1)
	_release()
	await frames(10)


func _release() -> void:
	for action in ["move_left", "move_right", "jump", "hammer"]:
		Input.action_release(action)
