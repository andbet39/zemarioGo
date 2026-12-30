extends TestCase
## Le regole della città, controllate sulle stanze che ci sono: non si resta mai bloccati.

const WHO: Array[String] = ["arthur", "mago"]
const NEAR := 1.6
## Quanto lontano arriva il dardo del Mago.
const DART := 9


func test_fires_are_always_dry() -> void:
	for room in _rooms():
		check(room.entry(Water.DRY_ENTRY).name == Water.DRY_ENTRY, room.name + ": manca il posto asciutto")
		for node: Node3D in room.find_children("*", "Checkpoint", true, false) + [room.entry(Water.DRY_ENTRY)]:
			for level in 3:
				check(_depth(room, node.position, level) <= Water.DAMP, "%s/%s a livello %d" % [room.name, node.name, level])


func test_every_fire_leads_to_a_bell() -> void:
	for who in WHO:
		var graph := CityGraph.build(who)
		check(graph.fires().size() >= 6, "bracieri: %d" % graph.fires().size())
		for id in CityRoutes.rooms():
			for level in 3:
				_rings(graph, id + "/" + Water.DRY_ENTRY, level)
		for fire in graph.fires():
			for level in 3:
				_rings(graph, fire, level)


func _rings(graph: CityGraph, place: String, level: int) -> void:
	var found := graph.reach(place, level, graph.given(place)).keys().any(func(state: Array) -> bool: return state[1] != level)
	check(found, "da %s a livello %d nessuna campana (%s)" % [place, level, graph.who])


func test_bells_stand_above_their_water() -> void:
	for room in _rooms():
		for bell: WaterBell in room.find_children("*", "WaterBell", true, false):
			var ground := bell.position.y - 3.72
			check(_solid(room, Vector3(bell.position.x, ground - 0.1, 0.0)), "%s/%s: niente sotto" % [room.name, bell.name])
			for step in range(-DART, DART + 1):
				var at := Vector3(bell.position.x + step, ground, 0.0)
				if _solid(room, at + Vector3.DOWN * 0.1):
					check(_depth(room, at, bell.level) <= Water.DAMP, "%s/%s: a %d metri ci si bagna" % [room.name, bell.name, step])


func test_doors_match() -> void:
	var rooms := {}
	for room in _rooms():
		rooms[room.scene_file_path] = room
	for room in _rooms():
		for way: RoomExit in room.find_children("*", "RoomExit", true, false):
			var other: Room = rooms.get(way.target_room)
			check(other != null, "%s/%s: %s non c'è" % [room.name, way.name, way.target_room])
			if other == null:
				continue
			var entry := other.entry(way.target_entry)
			eq(entry.name, StringName(way.target_entry), "%s/%s: ingresso" % [room.name, way.name])
			eq(entry.position.y, way.position.y, "%s/%s: stessa quota" % [room.name, way.name])
			for level in 3:
				eq(Water.floods(room, way.position, level), Water.floods(other, entry.position, level), "%s/%s a livello %d" % [room.name, way.name, level])


func test_routes_tell_the_truth() -> void:
	for room in _rooms():
		var id := room.scene_file_path.get_file().get_basename()
		var spots := CityRoutes.spots(room)
		var reached := {}
		for route in CityRoutes.of(id, room):
			for end: Array in [[route.start, route.from], [route.end, _last(route.to)]]:
				check(end[0] in spots, "%s, %s: %s non c'è" % [id, route.name, end[0]])
				if end[0] in spots and end[1] is Array:
					var at: Vector3 = spots[end[0]].position
					if spots[end[0]] is BreakableRock:
						at += Vector3(1.0, -4.0, 0.0)
					# Campane e stelle stanno in alto: conta il terreno sotto.
					var high := at.y - float(end[1][1])
					check(absf(at.x - end[1][0]) <= (2.4 if spots[end[0]] is BreakableRock else NEAR) and high > -0.1 and high < 4.0, "%s, %s: %s non è in %s" % [id, route.name, end[0], end[1]])
			reached[route.end] = true
		for star: Dictionary in _plan(id).get("stars", []):
			reached[star.name] = true
		for spot in spots:
			if spots[spot] is RoomExit or spots[spot] is Star or spots[spot] is HitSwitch or spots[spot] is WaterBell or spots[spot] is BreakableRock:
				check(spot in reached, "%s: nessuna strada arriva a %s" % [id, spot])


func _last(points: Array) -> Variant:
	return points.back()


## Da qualunque situazione in cui ci si può cacciare si arriva ancora in fondo.
func test_never_stuck() -> void:
	for who in WHO:
		var graph := CityGraph.build(who)
		check(graph.can_finish(CityGraph.START, 0, []), "si finisce con " + who)
		_none(graph.traps(CityGraph.START, 0, []), "partendo dall'Approdo con " + who)
		for fire in graph.fires():
			for level in 3:
				_none(graph.traps(fire, level, graph.given(fire)), "ripartendo da %s a livello %d con %s" % [fire, level, who])


func _none(stuck: Array, what: String) -> void:
	var places := {}
	for state: Array in stuck:
		places["%s a livello %d" % [state[0], state[1]]] = true
	check(stuck.is_empty(), "%s: %d situazioni senza uscita: %s" % [what, stuck.size(), ", ".join(places.keys().slice(0, 6))])


func test_all_six_orders() -> void:
	var chains := CityGraph.CHAINS
	for who in WHO:
		var graph := CityGraph.build(who)
		for order: Array in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
			var quarters := order.map(func(i: int) -> String: return chains[i])
			check(graph.in_order(quarters), "%s con %s" % [quarters, who])


func test_archive_is_optional() -> void:
	for who in WHO:
		var graph := CityGraph.build(who)
		var archive := graph._doors.keys().filter(func(door: String) -> bool: return graph._doors[door].begins_with("citta_archivio"))
		eq(archive.size(), 2, "due porte")
		for door: String in archive:
			graph._doors.erase(door)
		check(graph.can_finish(CityGraph.START, 0, []), "senza Archivio, con " + who)


## Ogni stella ha una strada che ci arriva a piedi, dall'inizio, senza viaggiare fra i fuochi.
func test_every_star_can_be_walked_to() -> void:
	var graph := CityGraph.build()
	var seen := graph.reach(CityGraph.START, 0, []).keys()
	for room in _rooms():
		var id := room.scene_file_path.get_file().get_basename()
		for route in CityRoutes.of(id, room):
			if not route.end in CityRoutes.spots(room) or not CityRoutes.spots(room)[route.end] is Star:
				continue
			var needs: Array = route.get("needs", []).filter(func(flag: String) -> bool: return flag != MosaicPuzzle.FLAG)
			check(seen.any(func(state: Array) -> bool:
				return state[0] == id + "/" + route.start and float(state[1]) in route.levels and needs.all(func(flag: String) -> bool: return graph.has_flag(state, flag))), "%s/%s: nessuno ci arriva a piedi" % [id, route.end])


## La rossa della Piazza è imbavagliata: finché non se ne suona una altrove, di lì l'acqua bassa non si chiama.
func test_red_needs_a_red() -> void:
	var graph := CityGraph.build()
	var others := graph.bells().filter(func(bell: String) -> bool: return graph._bells[bell][0] == 2 and not bell.begins_with("citta_piazza"))
	check(others.size() >= 3, "altre rosse: %s" % [others])
	for bell in others:
		graph._bells.erase(bell)
	for state: Array in graph.reach("citta_piazza/checkpoint", 1, []):
		check(state[1] != 2, "acqua bassa da " + state[0])


var _made: Array[Room] = []


func _rooms() -> Array[Room]:
	if _made.is_empty():
		for id in CityRoutes.rooms():
			_made.append(load("res://rooms/%s.tscn" % id).instantiate())
	return _made


func _exit_tree() -> void:
	for room in _made:
		room.free()


func _plan(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/rooms/layouts.json"))[id]


func _depth(room: Room, at: Vector3, level: int) -> float:
	for pocket: AirPocket in room.find_children("*", "AirPocket", true, false):
		if absf(at.x - pocket.position.x) <= pocket.size.x / 2.0 and at.y >= pocket.position.y - 0.2 and at.y <= pocket.position.y + pocket.size.y:
			return 0.0
	return Water.HEIGHTS[level] - at.y


## Le stanze non sono nell'albero: terreno e impalcati si confrontano con le loro misure.
func _solid(room: Room, at: Vector3) -> bool:
	for block: TerrainBlock in room.find_children("*", "TerrainBlock", true, false):
		if absf(block.position.z) < 0.001 and Rect2(block.position.x, block.position.y - block.cells.y * 2.0, block.cells.x * 2.0, block.cells.y * 2.0).has_point(Vector2(at.x, at.y)):
			return true
	for ledge: Ledge in room.find_children("*", "Ledge", true, false):
		var wide := ledge.size.x * ledge.pieces
		if absf(at.x - ledge.position.x) < wide / 2.0 and at.y < ledge.position.y and at.y > ledge.position.y - ledge.size.y:
			return true
	return false
