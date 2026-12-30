extends TestCase
## Il bombarolo e le sue bombe: feriscono tutti, si spengono in acqua, si rispediscono.

const ROOM := "res://tests/fixtures/citta_a.tscn"
const BOMB := preload("res://enemies/raiders/bomb.tscn")
const BOMBER := preload("res://enemies/raiders/bomber.tscn")
const MINION := preload("res://enemies/minion.tscn")
const BELL := preload("res://world/water/water_bell.tscn")
const HIGH := 0
const MID := 1
const LOW := 2
## Dalla mano allo scoppio, con un po' di margine.
const FUSE := 100

var hero: Hero


func test_bomb_hurts_everyone() -> void:
	await _enter(MID, "start")
	hero.appear(Vector3(1.0, 0.0, 0.0), 1)
	await frames(40)
	var minion: Minion = MINION.instantiate()
	minion.speed = 0.0
	minion.drop_chance = 0.0
	minion.get_node("Health").max_points = 5
	_add(minion, Vector3(3.4, 0.0, 0.0))
	_bomb(Vector3(2.2, 0.5, 0.0))
	await frames(FUSE)
	eq(hero.health.points, hero.health.max_points - 1, "all'eroe un punto")
	eq(minion.health.points, 3, "al mostro due")


func test_bomb_breaks_the_rock() -> void:
	await _enter(LOW, "fondo")
	_bomb(Vector3(30.9, -9.5, 0.0))
	await frames(FUSE)
	check(GameState.has_flag("rock_citta_prova"), "il masso cede")


func test_bomb_dies_in_water() -> void:
	await _enter(MID, "start")
	var bomb := _bomb(Vector3(23.0, -8.0, 0.0))
	hero.set_invulnerable(0.0)
	var blasts := 0
	for i in FUSE:
		await frames(1)
		blasts += RoomManager.current_room.find_children("Blast*", "", false, false).size()
	check(not is_instance_valid(bomb), "sparita")
	eq(blasts, 0, "senza scoppio")


func test_bomb_does_not_ring_the_water() -> void:
	await _enter(MID, "start")
	var bell: WaterBell = BELL.instantiate()
	bell.level = LOW
	_add(bell, Vector3(3.0, 3.0, -1.5))
	_bomb(Vector3(3.0, 1.5, 0.0))
	await frames(FUSE)
	eq(GameState.water, MID, "acqua ferma")
	eq(bell.take_hit(Hit.new(2, Hit.Type.BLAST, 0.0)), Hit.Result.IGNORED, "sorda agli scoppi")


func test_bomb_can_be_sent_back() -> void:
	# arma: [chi, tasto, a che distanza dalla bomba]
	for weapon: Array in [["arthur", "sword", 1.3], ["arthur", "hammer", 1.3], ["mago", "sword", 3.0]]:
		GameState.set_flag("mago")
		GameState.character = weapon[0]
		await _enter(MID, "start")
		RoomManager.equip_hero()
		hero.appear(Vector3(-3.0, 0.0, 0.0), 1)
		var bomber: Bomber = BOMBER.instantiate()
		bomber.drop_chance = 0.0
		_add(bomber, Vector3(6.0, 0.0, 0.0))
		bomber.set_physics_process(false)
		await frames(20)
		_bomb(Vector3(-3.0 + weapon[2], 0.6, 0.0))
		await frames(4)
		var press := InputEventAction.new()
		press.action = weapon[1]
		press.pressed = true
		Input.parse_input_event(press)
		await frames(3)
		Input.action_release(weapon[1])
		await frames(90)
		check(not is_instance_valid(bomber) or not bomber.is_alive(), "%s: lo batte in un colpo" % [weapon])
		eq(hero.health.points, hero.health.max_points, "%s: chi la rispedisce non si fa male" % [weapon])


## Rispedita contro un muro, scoppia vicino a chi l'ha colpita senza fargli niente.
func test_returned_bomb_spares_the_hero() -> void:
	await _enter(MID, "start")
	var bomb := _bomb(hero.position + Vector3(1.0, 0.5, 0.0))
	await frames(5)
	eq(bomb.take_hit(Hit.new(1, Hit.Type.SWORD, hero.position.x)), Hit.Result.HURT, "colpita")
	bomb.velocity = Vector3.ZERO
	await frames(FUSE)
	check(not is_instance_valid(bomb), "scoppiata")
	eq(hero.health.points, hero.health.max_points, "l'eroe è intero")


func test_rock_still_resists_swords() -> void:
	await _enter(LOW, "fondo")
	var rock: BreakableRock = RoomManager.current_room.get_node("Masso")
	for type: Hit.Type in [Hit.Type.SWORD, Hit.Type.SPELL, Hit.Type.ENEMY]:
		eq(rock.take_hit(Hit.new(1, type, 20.0)), Hit.Result.BLOCKED, "tipo %d" % type)
	eq(rock.take_hit(Hit.new(1, Hit.Type.HAMMER, 20.0)), Hit.Result.HURT, "il martello sì")


## Vede da 11, avvisa per 0,6 secondi e lancia ogni 2,4: la bomba arriva dove stava l'eroe.
func test_bomber_warns_and_throws() -> void:
	await _enter(MID, "start")
	hero.appear(Vector3(-5.0, 0.0, 0.0), 1)
	var bomber: Bomber = BOMBER.instantiate()
	_add(bomber, Vector3(7.0, 0.0, 0.0))
	await frames(120)
	eq(_bombs().size(), 0, "da 12 non lancia")
	hero.appear(Vector3(-2.0, 0.0, 0.0), 1)
	hero.set_invulnerable(60.0)
	var throws: Array[int] = []
	var seen := {}
	for i in 420:
		await frames(1)
		for bomb in _bombs():
			if not seen.has(bomb.get_instance_id()):
				seen[bomb.get_instance_id()] = true
				throws.append(i)
	check(throws.size() >= 2, "lanci: %s" % [throws])
	if throws.size() >= 2:
		check(throws[0] >= 34, "prima avvisa: %d passi" % throws[0])
		check(absi(throws[1] - throws[0] - 144) <= 4, "ogni 2,4 secondi: %d passi" % (throws[1] - throws[0]))


func test_bomb_lands_where_it_was_thrown() -> void:
	await _enter(MID, "start")
	hero.set_invulnerable(60.0)
	for to: Vector3 in [Vector3(-3.0, 0.0, 0.0), Vector3(6.5, 0.0, 0.0)]:
		var bomb: Bomb = BOMB.instantiate()
		RoomManager.current_room.add_child(bomb)
		bomb.throw(Vector3(2.0, 1.7, 0.0), to)
		var landed := Vector3.INF
		for i in 80:
			await frames(1)
			if not is_instance_valid(bomb):
				break
			if bomb.is_on_floor():
				landed = bomb.position
				break
		check(absf(landed.x - to.x) < 0.6, "cade a %.1f invece di %.1f" % [landed.x, to.x])


func _bombs() -> Array[Node]:
	return RoomManager.current_room.get_children().filter(func(node: Node) -> bool: return node is Bomb)


func _bomb(at: Vector3) -> Bomb:
	var bomb: Bomb = BOMB.instantiate()
	RoomManager.current_room.add_child(bomb)
	bomb.throw(at, at)
	return bomb


func _add(node: Node3D, at: Vector3) -> void:
	node.position = at
	RoomManager.current_room.add_child(node)


func _enter(level: int, entry: String) -> void:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	GameState.set_water(level)
	await RoomManager.go_to(ROOM, entry, true)
	hero = RoomManager.hero
	await frames(35)
