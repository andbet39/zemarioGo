extends TestCase
## Le regole che ogni stanza vera deve rispettare.

const ROOMS := ["radura", "bosco", "passo", "d1", "d2", "d3", "torre", "mura", "cripta", "faro_scogliera", "faro_scala", "faro_lanterna",
	"citta_approdo", "citta_mercato", "citta_piazza", "citta_tetti", "citta_giardino", "citta_cantiere", "citta_cisterne", "citta_archivio", "citta_campanile"]
const ONE_WAY := ["d3#from_d3"]


func test_every_exit_leads_to_real_entry() -> void:
	for room in _rooms():
		for way: RoomExit in _all(room, "RoomExit"):
			check(ResourceLoader.exists(way.target_room), "%s/%s: manca %s" % [room.name, way.name, way.target_room])
			if ResourceLoader.exists(way.target_room):
				var other: Room = load(way.target_room).instantiate()
				var names := other.find_children("*", "RoomEntry", true, false).map(func(e: Node) -> String: return e.name)
				check(way.target_entry in names, "%s/%s: manca l'ingresso %s" % [room.name, way.name, way.target_entry])
				other.free()


func test_exits_are_two_way() -> void:
	var links := {}
	for room in _rooms():
		for way: RoomExit in _all(room, "RoomExit"):
			links["%s>%s" % [_id(room), way.target_room.get_file().get_basename()]] = way.target_entry
	for link: String in links:
		var ends := link.split(">")
		if "%s#%s" % [ends[0], links[link]] not in ONE_WAY:
			check("%s>%s" % [ends[1], ends[0]] in links, "manca il ritorno di %s" % link)


func test_entries_are_safe() -> void:
	for room in _rooms():
		for entry: RoomEntry in _all(room, "RoomEntry"):
			var at := entry.position
			var where := "%s/%s" % [room.name, entry.name]
			check(_ground(room, at) and _ground(room, at + Vector3(0.5, 0, 0)) and _ground(room, at - Vector3(0.5, 0, 0)), where + ": niente terreno")
			for way: RoomExit in _all(room, "RoomExit"):
				if absf(way.position.y - at.y) < 3.0:
					check(absf(way.position.x - at.x) >= 2.0, where + ": troppo vicino all'uscita")
			for enemy: Enemy in _all(room, "Enemy"):
				if absf(enemy.position.y - at.y) < 4.0:
					check(absf(enemy.position.x - at.x) >= 5.0, where + ": troppo vicino a " + enemy.name)


func test_blockers_have_no_gap() -> void:
	for room in _rooms():
		for gate: Gate in _all(room, "Gate"):
			check(_solid(room, gate.position + Vector3(0, -0.4, 0)) and _solid(room, gate.position + Vector3(0, 4.4, 0)), "%s/%s" % [room.name, gate.name])
		for rock: BreakableRock in _all(room, "BreakableRock"):
			var below := rock.position + Vector3(1, -rock.cells.y * 2.0 - 0.4, 0)
			check(_solid(room, rock.position + Vector3(1, 0.4, 0)) and _solid(room, below), "%s/%s" % [room.name, rock.name])


func test_room_covers_camera() -> void:
	for room in _rooms():
		check(room.bounds.size.x >= 22.0 and room.bounds.size.y >= 12.0, room.name)
		check(room.title != "", room.name + " senza nome")


func test_everything_on_plane() -> void:
	for room in _rooms():
		for kind in ["Enemy", "Pickup", "RoomEntry", "Checkpoint", "Gate", "Ember", "Star", "Lift", "CrumblingSlab"]:
			for node: Node3D in _all(room, kind):
				check(absf(node.position.z) < 0.001, "%s/%s ha z = %.1f" % [room.name, node.name, node.position.z])


func test_no_upside_down_sky() -> void:
	# Dove si vede sotto il livello del lago serve un fondale di terra o di pietra.
	for room in _rooms():
		# Nella città il lago del fondale scende insieme all'acqua della stanza.
		if not _all(room, "Water").is_empty():
			continue
		var blocks := _all(room, "TerrainBlock").filter(func(b: TerrainBlock) -> bool: return b.position.z < -3.0)
		check(not blocks.is_empty() or room.name in ["Radura", "Passo", "Mura", "Faro_scogliera", "Faro_lanterna"], room.name + " senza fondale")


func test_foreground_stays_below_view() -> void:
	# Davanti al piano di gioco la vegetazione ha le radici in vista, se non segue la telecamera.
	for room in _rooms():
		for layer: ForestLayer in _all(room, "ForestLayer"):
			eq(layer.below_view, layer.area.position.y > TerrainBlock.FRONT, "%s/%s" % [room.name, layer.name])


func test_embers_and_names() -> void:
	var embers := 0
	var flags := {}
	for room in _rooms():
		embers += _all(room, "Ember").size()
		for rock: BreakableRock in _all(room, "BreakableRock"):
			if rock.flag == "" and rock.gone_flag != "":
				continue
			check(rock.flag.begins_with("rock_") and rock.flag not in flags, "flag del masso %s" % rock.flag)
			flags[rock.flag] = true
	eq(embers, GameState.EMBERS, "faville nel mondo")


func test_stars_are_where_the_sky_says() -> void:
	var at := {}
	for constellation: String in StarSky.LIST:
		for star: Dictionary in StarSky.LIST[constellation].stars:
			at[star.id] = star.at
	var placed := {}
	for room in _rooms():
		for piece: Node in _all(room, "Ember") + _all(room, "Star"):
			var id: String = piece.flag()
			var spot: Vector3 = (piece as Node3D).position
			check(id in at and Vector2(spot.x, spot.y).is_equal_approx(at[id]), "%s in (%.1f, %.1f)" % [id, spot.x, spot.y])
			placed[id] = true
	for id in StarSky.ids():
		check(id in placed, "%s non è in nessuna stanza" % id)
	eq(placed.size(), 40, "quaranta in tutto")


func test_embers_touch_nothing_solid() -> void:
	for room in _rooms():
		for ember: Ember in _all(room, "Ember"):
			check(not _solid(room, ember.position), "%s/%s è dentro un muro" % [room.name, ember.name])


func test_d2_order() -> void:
	var room: Room = _rooms().filter(func(r: Room) -> bool: return _id(r) == "d2")[0]
	var hammer: float = _all(room, "Pickup")[0].position.x
	var rock: float = _all(room, "BreakableRock")[0].position.x
	var fire: float = _all(room, "Checkpoint")[0].position.x
	var way: float = _all(room, "RoomExit").filter(func(e: RoomExit) -> bool: return "d3" in e.target_room)[0].position.x
	check(hammer < rock and rock < fire and fire < way, "martello, masso, checkpoint, uscita")


func _rooms() -> Array[Room]:
	var rooms: Array[Room] = []
	for room: String in ROOMS:
		var path := "res://rooms/%s.tscn" % room
		check(ResourceLoader.exists(path), "manca " + path)
		if ResourceLoader.exists(path):
			var made: Room = load(path).instantiate()
			rooms.append(made)
			_made.append(made)
	return rooms


var _made: Array[Room] = []


func _exit_tree() -> void:
	for room in _made:
		if is_instance_valid(room):
			room.free()


func _all(room: Node, kind: String) -> Array[Node]:
	return room.find_children("*", "", true, false).filter(func(n: Node) -> bool: return _is(n, kind))


func _is(node: Node, kind: String) -> bool:
	var script: Script = node.get_script()
	while script != null:
		if script.get_global_name() == kind:
			return true
		script = script.get_base_script()
	return false


func _id(room: Room) -> String:
	return room.scene_file_path.get_file().get_basename()


## Le stanze non sono nell'albero: i blocchi si confrontano con le loro misure.
func _solid(room: Room, at: Vector3) -> bool:
	return _all(room, "TerrainBlock").any(func(b: TerrainBlock) -> bool:
		var area := Rect2(b.position.x, b.position.y - b.cells.y * 2.0, b.cells.x * 2.0, b.cells.y * 2.0)
		return absf(b.position.z) < 0.001 and area.has_point(Vector2(at.x, at.y)))


func _ground(room: Room, at: Vector3) -> bool:
	return _solid(room, at + Vector3(0, -0.5, 0)) and not _solid(room, at + Vector3(0, 0.5, 0))
