extends TestCase
## Battuto il Campanaro: la torre si riempie, si sale, e in cima suona la prima ora.

const TOWER := "res://rooms/citta_campanile.tscn"

var hero: Hero
var raft: TowerRaft
var bell: FallenBell
var great: GreatBell


func test_tower_fills_and_carries() -> void:
	for who in ["arthur", "mago"]:
		await _open(who)
		await _board()
		var life := hero.health.points
		for i in 26 * 60:
			await frames(1)
			_stay()
		check(raft.position.y > 25.5, "%s: la zattera è in cima, a %.1f" % [who, raft.position.y])
		check(hero.position.y > 25.5, "%s: e lui con lei, a %.1f" % [who, hero.position.y])
		eq(hero.health.points, life, who + ": senza farsi male")
		await _walk_to(33.0)
		check(hero.position.y > 25.9 and hero.position.x > 31.0, "%s: scende nella cella, %s" % [who, hero.position])


func test_who_falls_is_put_back() -> void:
	await _open()
	await _board()
	for i in 10 * 60:
		await frames(1)
		_stay()
	var life := hero.health.points
	hero.position.x = 36.0
	hero.position.y = raft.position.y - 0.5
	await frames(40)
	eq(hero.health.points, life - 1, "costa un punto")
	check(hero.position.distance_to(raft.position) < 2.0, "di nuovo sulla zattera: %s, lei %s" % [hero.position, raft.position])
	await frames(120)
	eq(hero.health.points, life - 1, "uno solo")


## Si salta giù dalla zattera a metà, si prende e si torna, giocando.
func test_star_on_the_way() -> void:
	for over: bool in [false, true]:
		await _open("arthur", [StarSky.BELL] if over else [])
		await _board()
		var life := hero.health.points
		while raft.position.y < 11.4:
			await frames(1)
			_stay()
		await _jump_to(17.2)
		check(GameState.has_flag("stella/citta_campanile/salita"), "presa, missione %s" % ("finita" if over else "in corso"))
		await _jump_to(raft.position.x)
		await frames(20)
		check(hero.is_on_floor() and absf(hero.position.x - raft.position.x) < 1.6 and absf(hero.position.y - raft.position.y) < 0.3, "di nuovo a bordo: %s, lei %s" % [hero.position, raft.position])
		eq(hero.health.points, life, "senza farsi male")


func test_climb_restarts() -> void:
	await _open()
	await _board()
	for i in 12 * 60:
		await frames(1)
		_stay()
	GameState.set_checkpoint(TOWER, "checkpoint")
	hero.set("_invulnerable_left", 0.0)
	hero.take_hit(Hit.new(99, Hit.Type.ENEMY, 0.0))
	await frames(30)
	while RoomManager.transitioning or not RoomManager.hero.is_alive():
		await frames(1)
	_find()
	check(hero.position.x < 12.0, "davanti al braciere")
	check(Water.here().level < 0.0, "torre asciutta")
	check(raft.position.y < 1.0, "zattera a terra")
	await _board()
	await frames(300)
	check(Water.here().level > 2.0, "la campana la riempie di nuovo")


## Una bomba rimasta accesa quando il Campanaro cade non fa partire la salita: la torre la riempie chi gioca.
func test_a_leftover_bomb_does_not_start_the_climb() -> void:
	await _open()
	bell.take_hit(Hit.new(1, Hit.Type.BLAST, bell.position.x - 1.0))
	await frames(10)
	check(Water.here().target() < 0.0, "la torre resta asciutta")


func test_water_goes_down_and_up_again() -> void:
	await _open()
	raft.call_water()
	await frames(600)
	raft.call_water()
	eq(Water.here().target(), Water.HEIGHTS[0], "scende")
	await frames(13 * 60)
	eq(Water.here().carrier, null, "a terra non serve più")
	raft.call_water()
	eq(Water.here().target(), TowerRaft.TOP, "e risale")


func test_first_hour() -> void:
	for type: Hit.Type in [Hit.Type.SWORD, Hit.Type.HAMMER, Hit.Type.SPELL]:
		await _open()
		eq(great.take_hit(Hit.new(1, type, great.position.x - 1.0)), Hit.Result.HURT, "suona")
		check(StarSky.BELL in saved().flags, "salvata subito")
	eq(RoomManager.hud.lore_text(), GreatBell.LINE, "la riga")
	eq(GreatBell.LINE, "Suonò la prima ora, dopo cent'anni.", "esatta")
	check(not hero.control_enabled, "si guarda")
	var backdrop: Backdrop = RoomManager.current_room.get_node("Backdrop")
	await frames(7 * 60)
	check(absf(backdrop.get_node("Lake").position.y - Backdrop.LAKE_LOW) < 0.01, "il lago è sceso a %.2f" % backdrop.get_node("Lake").position.y)
	for giant: Colossus in backdrop.find_children("*", "Colossus", true, false):
		check(giant.sleep < 0.05 and giant.eye_light() > 0.5, "occhi aperti")
	for i in 600:
		if RoomManager.screen is RealmMap:
			break
		await frames(1)
	check(RoomManager.screen is RealmMap, "poi la mappa del regno")


## La scena si deve vedere: niente colonne o campana davanti alla testa del colosso, e il lago sopra il pavimento.
func test_the_finale_can_be_seen() -> void:
	await _open()
	Water.here().fill(TowerRaft.TOP, 0.1)
	Water.here().carrier = raft
	hero.appear(Vector3(33.0, 26.0, 0.0), 1)
	RoomManager.camera.snap()
	great.take_hit(Hit.new(1, Hit.Type.SWORD, great.position.x - 1.0))
	await frames(8 * 60)
	var camera := RoomManager.camera
	var backdrop: Backdrop = RoomManager.current_room.get_node("Backdrop")
	var giant: Colossus = backdrop.find_children("*", "Colossus", true, false).filter(func(one: Node3D) -> bool: return one.global_basis.y.y > 0.0)[0]
	var skeleton: Skeleton3D = giant.find_children("*", "Skeleton3D", true, false)[0]
	var head := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin)
	check(camera.is_position_in_frustum(head), "la testa è inquadrata: %s" % head)
	# Dove la linea dallo sguardo alla testa passa per il piano della cella.
	var through := camera.global_position.lerp(head, inverse_lerp(camera.global_position.z, head.z, -3.8))
	check(through.x > 22.0 and through.x < 31.0, "fra le colonne: %s" % through)
	check(through.y > 27.4 and through.y < 34.0, "sopra la balaustra: %s" % through)
	var shore := Vector3(through.x, backdrop.get_node("Lake").global_position.y, -100.0)
	through = camera.global_position.lerp(shore, inverse_lerp(camera.global_position.z, shore.z, -4.5))
	check(through.y > 26.0, "il lago si vede oltre il pavimento: %s" % through)


func test_quit_during_the_finale() -> void:
	await _open()
	GameState.set_checkpoint(TOWER, "checkpoint")
	great.take_hit(Hit.new(1, Hit.Type.SWORD, great.position.x - 1.0))
	await frames(60)
	RoomManager.reset()
	GameState.load_game()
	eq(Places.state("citta"), Places.State.DONE, "conclusa")
	eq(Places.LIST.citta.title_done, "La città", "con il suo nome")
	await RoomManager.start_from_save()
	_find()
	check(hero.position.x < 12.0 and hero.control_enabled, "dal braciere, e si gioca")


func test_no_bell_before_the_ringer_falls() -> void:
	await _open("arthur", [], false)
	raft.bell.rung.emit(true)
	check(Water.here().target() < 0.0, "finché c'è lui la torre non si riempie")
	check(raft.position.y > 8.0, "e la zattera è appesa")


func test_bells_still_work_after() -> void:
	await _open("arthur", [StarSky.BELL])
	await RoomManager.go_to("res://rooms/citta_piazza.tscn", "asciutto", true)
	var azure: WaterBell = RoomManager.current_room.find_child("Azzurra", true, false)
	azure.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	eq(GameState.water, 1, "le campane chiamano ancora")
	await _open("arthur", [StarSky.BELL])
	great.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	check(hero.control_enabled, "niente più scena")
	eq(Water.here().target(), TowerRaft.TOP, "ma la torre si riempie, per chi è rimasto su")


func test_shores_on_the_realm_map() -> void:
	var heights: Array[float] = []
	for low: bool in [false, true]:
		GameState.new_game()
		for flag: String in ["notte", "faro/acceso"] + ([StarSky.BELL] if low else []):
			GameState.set_flag(flag)
		var map: RealmMap = load("res://ui/realm_map.tscn").instantiate()
		add_child(map)
		await frames(2)
		heights.append(map.sea_level())
		check(map.button_of("citta") != null and not map.button_of("citta").disabled, "la città si sceglie")
		map.free()
	check(absf(heights[0] - heights[1] - 0.6) < 0.001, "il mare scende: %s" % [heights])


func _open(who := "arthur", more: Array = [], beaten := true) -> void:
	GameState.new_game()
	for flag: String in ["sword", "hammer", "notte", "mago", "faro/acceso", "citta/cancello", "seen/cambio"] + more:
		GameState.set_flag(flag)
	if beaten:
		GameState.set_flag(RingerArena.FLAG)
	GameState.character = who
	await RoomManager.go_to(TOWER, "checkpoint", true)
	_find()


func _find() -> void:
	hero = RoomManager.hero
	raft = RoomManager.current_room.find_child("Zattera", true, false)
	bell = RoomManager.current_room.find_child("CampanaCaduta", true, false)
	great = RoomManager.current_room.find_child("CampanaGrande", true, false)


## Suona la campana caduta e corre sulla zattera.
func _board() -> void:
	hero.appear(Vector3(bell.position.x - 1.6, 0.0, 0.0), 1)
	bell.take_hit(Hit.new(1, Hit.Type.SWORD, bell.position.x - 1.0))
	await _jump_to(raft.position.x)
	check(hero.position.y > 0.6, "a bordo: %s" % hero.position)


## Fermo sulla zattera, come chi non tocca niente.
func _stay() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")


func _walk_to(x: float) -> void:
	var way := "move_right" if x > hero.position.x else "move_left"
	Input.action_press(way)
	for i in 120:
		await frames(1)
		if absf(hero.position.x - x) < 0.3:
			break
	Input.action_release(way)
	await frames(15)


func _jump_to(x: float) -> void:
	Input.action_press("jump")
	await _walk_to(x)
	Input.action_release("jump")
	for i in 90:
		if hero.is_on_floor():
			return
		await frames(1)
