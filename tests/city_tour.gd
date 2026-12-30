class_name CityTour
extends CityRoutes
## Gioca la città da solo: il grafo dice da che parte andare, l'eroe vero ci va, suona, spezza e raccoglie con i suoi
## tasti. I predoni spariscono all'ingresso di ogni stanza (hanno le loro prove), il Campanaro si combatte.

const ROCKS: Array[String] = ["rock_cisterne", "rock_archivio"]
const STRIKES := 6

## Con chi si gioca. L'altro serve solo per ciò che lui non può fare.
var who := "arthur"
## Dove si è arrivati, come lo chiama il grafo.
var place := ""
## Secondi passati in ogni stanza.
var spent := {}
var problems: PackedStringArray = []

var _graph: CityGraph
var _anyone: CityGraph


func start(character: String) -> void:
	who = character
	# Tutte le piante subito: mentre il gioco carica le stanze in sottofondo non se ne devono aprire altre.
	for room in CityRoutes.rooms():
		_routes(room)
	_graph = CityGraph.build(who)
	_anyone = CityGraph.build()
	early = 0.8
	_be(who)
	place = CityGraph.START
	await RoomManager.go_to("res://rooms/citta_approdo.tscn", "start", true)
	_calm()


## Le tre catene, fino alla porta del Campanile.
func reach_the_tower() -> void:
	if await travel(_graph, _graph.is_goal, ROCKS):
		await _through()


## Lo scontro, con i tentativi che servono; poi la salita, con la sua stella, e la prima ora.
func win_the_tower() -> String:
	var story := ""
	for i in 4:
		var player := RingerPlayer.new()
		add_child(player)
		story += await player.fight() + "; "
		player.queue_free()
		if GameState.has_flag(RingerArena.FLAG):
			break
		await _playing()
	if not GameState.has_flag(RingerArena.FLAG):
		problems.append("Campanaro: " + story)
		return story
	await _climb()
	return story


## Una stella della città, da dove si è adesso.
func take(id: String) -> void:
	var room := id.get_slice("/", 1)
	var spot := id.get_slice("/", 2)
	if GameState.has_flag(id):
		return
	if room == "citta_archivio" and spot == "mosaico":
		await _solve_mosaic()
	for alone: bool in [true, false]:
		var graph := _graph if alone else _anyone
		for route in _routes(room):
			if route.end != spot or alone and route.get("who", who) != who:
				continue
			var needs: Array = route.get("needs", [])
			var levels: Array = route.levels
			var wanted := func(state: Array) -> bool:
				return state[0] == room + "/" + route.start and float(state[1]) in levels and needs.all(func(flag: String) -> bool: return GameState.has_flag(flag) or graph.has_flag(state, flag))
			var closed: Array[String] = []
			if alone and who != "arthur":
				closed = ROCKS
			if graph.way(place, wanted, closed).is_empty():
				continue
			await travel(graph, wanted, closed)
			_be(route.get("who", who))
			var stuck := await walk(route)
			_be(who)
			if not GameState.has_flag(id):
				problems.append("%s: non presa, %s" % [id, stuck])
			place = room + "/" + (spot if _returns(room, spot) else String(route.start))
			return
	await _take_with_lume(room, spot, id)


## Va dove `wanted` dice, passo dopo passo.
func travel(graph: CityGraph, wanted: Callable, closed: Array = []) -> bool:
	# Dopo ogni passo si rifanno i conti: conta com'è davvero la partita.
	for i in 200:
		var path := graph.way(place, wanted, closed)
		if path.is_empty():
			problems.append("da %s non c'è strada" % place)
			return false
		if path.size() == 1:
			return true
		if not await _step(path[0], path[1]):
			return false
	problems.append("gira in tondo a " + place)
	return false


func _step(from: Array, to: Array) -> bool:
	if from[0] == to[0]:
		return await _use(from[0].get_slice("/", 1), to[1])
	var room: String = from[0].get_slice("/", 0)
	var node := RoomManager.current_room.find_child(from[0].get_slice("/", 1), true, false)
	if node is RoomExit and to[0].get_slice("/", 0) != room:
		await _through()
		return true
	for route in _routes(room):
		if route.start == from[0].get_slice("/", 1) and room + "/" + route.end == to[0] and float(from[1]) in route.levels:
			_be(route.get("who", who))
			var began := GameState.play_time
			var stuck := await walk(route)
			_be(who)
			spent[room] = spent.get(room, 0.0) + GameState.play_time - began
			if stuck != "":
				problems.append("%s, %s, livello %d: %s" % [room, route.name, from[1], stuck])
				return false
			place = to[0]
			return true
	problems.append("nessuna strada da %s a %s" % [from[0], to[0]])
	return false


## L'uscita in fondo alla strada: di solito ci si è già dentro.
func _through() -> void:
	var name_of_way := place.get_slice("/", 1)
	if not RoomManager.transitioning and place.get_slice("/", 0) in RoomManager.current_room.scene_file_path:
		var way: RoomExit = RoomManager.current_room.find_child(name_of_way, true, false)
		RoomManager.go_to(way.target_room, way.target_entry)
	await _playing()
	_calm()
	var room := RoomManager.current_room
	# Dove si è finiti: all'ingresso, o al posto asciutto se quello era sott'acqua.
	var near := INF
	for entry: RoomEntry in room.find_children("*", "RoomEntry", true, false):
		var away := entry.position.distance_to(RoomManager.hero.position)
		if away < near:
			near = away
			place = "%s/%s" % [room.scene_file_path.get_file().get_basename(), entry.name]


## Suona una campana, tira una leva o spacca un masso, con le armi vere.
func _use(spot: String, level: int) -> bool:
	var node: Node3D = RoomManager.current_room.find_child(spot, true, false)
	var action := "sword"
	var done := func() -> bool: return GameState.water == level and Water.here().target() == Water.HEIGHTS[level]
	var x := node.position.x
	if node is HitSwitch:
		var flag: String = node.flag
		done = func() -> bool: return GameState.has_flag(flag)
	elif node is BreakableRock:
		var flag: String = node.flag
		done = func() -> bool: return GameState.has_flag(flag)
		x += node.cells.x
		action = "hammer"
		_be("arthur")
	var ok := await _strike(action, x, done)
	_be(who)
	if not ok:
		problems.append("%s non risponde ai colpi, l'eroe è a %s" % [node.name, RoomManager.hero.position])
	while Water.here().is_moving():
		await get_tree().physics_frame
	return ok


func _strike(action: String, x: float, done: Callable) -> bool:
	for i in STRIKES:
		var hero := RoomManager.hero
		if absf(x - hero.position.x) > 0.3:
			hero.facing = 1 if x > hero.position.x else -1
		Input.action_press(action)
		for k in 3:
			await get_tree().physics_frame
		Input.action_release(action)
		for k in 45:
			await get_tree().physics_frame
		if done.call():
			return true
	return false


## Le campane dell'Archivio, nell'ordine dei mosaici.
func _solve_mosaic() -> void:
	var names: Array[String] = ["Oro", "Azzurra", "Rossa"]
	for level in MosaicPuzzle.ORDER:
		var spot := "citta_archivio/" + names[level]
		if not await travel(_anyone, func(state: Array) -> bool: return state[0] == spot):
			return
		await _strike("sword", (RoomManager.current_room.find_child(names[level], true, false) as Node3D).position.x, func() -> bool: return true)
		while Water.here().is_moving():
			await get_tree().physics_frame
	if not GameState.has_flag(MosaicPuzzle.FLAG):
		problems.append("la nicchia non si apre")


## Quelle che vogliono la pietra del lume: lancio e salto li dicono le piante.
func _take_with_lume(room: String, spot: String, id: String) -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/rooms/layouts.json"))[room]
	for data: Dictionary in plan.get("stars", []):
		if data.name != spot or not data.has("cast"):
			continue
		await travel(_anyone, func(state: Array) -> bool: return state[0] == room + "/checkpoint")
		_be("mago")
		var hero := RoomManager.hero
		hero.appear(Vector3(data.from[0], data.from[1], 0.0), int(data.cast))
		for i in 5:
			await get_tree().physics_frame
		await _cast(int(data.cast))
		await walk({"from": data.from, "to": [[data.slab[0] - 0.4 * data.cast, data.slab[1]]]})
		await _take(RoomManager.current_room.find_child(spot, true, false))
		release()
		_be(who)
		place = room + "/checkpoint"
	if not GameState.has_flag(id):
		problems.append(id + ": non presa")


func _climb() -> void:
	var hero := RoomManager.hero
	var room := RoomManager.current_room
	var raft: TowerRaft = room.find_child("Zattera", true, false)
	var bell: FallenBell = room.find_child("CampanaCaduta", true, false)
	hero.appear(Vector3(bell.position.x - 1.8, 0.0, 0.0), 1)
	await _strike("sword", bell.position.x, func() -> bool: return Water.here().is_moving())
	await _hop(func() -> float: return raft.position.x)
	while raft.position.y < 11.4 and Water.here().is_moving():
		await get_tree().physics_frame
	# Dal bordo della zattera, come farebbe chiunque.
	for i in 40:
		_steer(raft.position.x - 1.1)
		await get_tree().physics_frame
	await _hop(func() -> float: return 17.2)
	await _hop(func() -> float: return raft.position.x)
	while Water.here().is_moving():
		await get_tree().physics_frame
	if hero.position.y < 25.0:
		problems.append("in cima non ci arriva: %s" % hero.position)
		return
	var great: GreatBell = room.find_child("CampanaGrande", true, false)
	await _reach(func() -> Vector2: return Vector2(33.4, 26.0))
	release()
	await _strike("sword", great.position.x, func() -> bool: return GameState.has_flag(GreatBell.FLAG))
	for i in 900:
		if RoomManager.screen is RealmMap and not RoomManager.transitioning:
			return
		await get_tree().physics_frame
	problems.append("la prima ora non porta alla mappa")


## Un salto fin sopra una x che può muoversi.
func _hop(goal: Callable) -> void:
	var hero := RoomManager.hero
	Input.action_press("jump")
	for i in 150:
		var x: float = goal.call()
		_steer(x)
		await get_tree().physics_frame
		if hero.velocity.y <= 0.0:
			Input.action_release("jump")
		if i > 10 and hero.is_on_floor() and absf(x - hero.position.x) < 0.8:
			break
	release()


## Vero se da quel posto parte una strada: allora il grafo lo conosce.
func _returns(room: String, spot: String) -> bool:
	return _routes(room).any(func(route: Dictionary) -> bool: return route.start == spot)


var _plans := {}


func _routes(room: String) -> Array[Dictionary]:
	if room not in _plans:
		var plan: Room = load("res://rooms/%s.tscn" % room).instantiate()
		_plans[room] = CityRoutes.of(room, plan)
		plan.free()
	return _plans[room]


func _be(character: String) -> void:
	if GameState.character == character:
		return
	GameState.character = character
	if RoomManager.hero != null:
		RoomManager.equip_hero()


func _calm() -> void:
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Ringer:
			enemy.free()


func _playing() -> void:
	for i in 900:
		await get_tree().physics_frame
		if RoomManager.current_room != null and not RoomManager.transitioning and RoomManager.hero.is_alive() and RoomManager.hero.control_enabled:
			return
	problems.append("non si torna a giocare")
