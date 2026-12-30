class_name MissionMap
extends WorldMap
## Mappa di una missione: le stanze già viste in proporzione, i bracieri accesi e spenti, le stelle, la meta e dove si trova l'eroe.

## Per ogni stanza: posto sulla mappa in caselle, misure vere (le stesse della scena), bracieri (progresso -> posto in metri,
## senza nome quello sempre acceso) e piani (da x a x, altezza). La meta è ciò che conclude la missione.
const LIST := {
	"faro": {
		"rooms": {
			"faro_scogliera": {
				"name": "Scogliera", "area": Rect2(0.6, 4.45, 5.58, 1.35), "bounds": Rect2(-2, -5, 90, 17),
				"fires": {"": Vector2(6, 0), "faro/scogliera_b": Vector2(44, 0), "faro/scogliera_c": Vector2(80, 0)}, "floors": [],
			},
			"faro_scala": {
				"name": "Scala", "area": Rect2(6.7, 2.82, 2.6, 2.98), "bounds": Rect2(-2, -5, 42, 48),
				"fires": {"faro/scala_1": Vector2(23, 0), "faro/scala_2": Vector2(13, 10), "faro/scala_3": Vector2(23, 20)},
				"floors": [Vector3(-2, 40, 0), Vector3(-2, 28, 10), Vector3(8, 40, 20), Vector3(-2, 28, 30)],
			},
			"faro_lanterna": {
				"name": "Lanterna", "area": Rect2(7.0, 1.0, 2.98, 1.24), "bounds": Rect2(-2, -5, 48, 20),
				"fires": {"faro/lanterna": Vector2(4, 0)}, "floors": [],
			},
		},
		"ways": [
			["faro_scogliera", "faro_scala", Vector2(6.18, 5.45), Vector2(6.7, 5.45)],
			["faro_scala", "faro_lanterna", Vector2(7.6, 2.82), Vector2(7.6, 2.24)],
		],
		"goal": {"room": "faro_lanterna", "at": Vector2(39, 0), "flag": "faro/acceso"},
	},
	"citta": {
		"rooms": {
			"citta_approdo": {"name": "Approdo", "area": Rect2(0.4, 2.3, 2.09, 0.83), "bounds": Rect2(0, -12.6, 58, 23), "fires": {"": Vector2(6, 0)}, "floors": []},
			"citta_mercato": {"name": "Mercato", "area": Rect2(2.85, 2.2, 2.16, 0.94), "bounds": Rect2(0, -9.6, 60, 26), "fires": {}, "floors": []},
			"citta_piazza": {"name": "Piazza delle maree", "area": Rect2(5.4, 2.3, 3.02, 0.94), "bounds": Rect2(0, -12.6, 84, 26), "fires": {"fuoco/citta_piazza": Vector2(23.6, 0)}, "floors": []},
			"citta_tetti": {"name": "Tetti", "area": Rect2(3.6, 0.85, 3.24, 0.97), "bounds": Rect2(0, -7.4, 90, 27), "fires": {"fuoco/citta_tetti": Vector2(6.4, 8)}, "floors": []},
			"citta_giardino": {"name": "Giardino", "area": Rect2(2.6, 3.65, 2.74, 0.9), "bounds": Rect2(0, -12.6, 76, 25), "fires": {"fuoco/citta_giardino": Vector2(48.4, 0)}, "floors": []},
			"citta_cantiere": {"name": "Cantiere", "area": Rect2(7.9, 3.7, 2.74, 0.97), "bounds": Rect2(0, -12.6, 76, 27), "fires": {"fuoco/citta_cantiere": Vector2(14.6, 0)}, "floors": []},
			"citta_cisterne": {"name": "Cisterne", "area": Rect2(5.3, 5.05, 4.03, 0.76), "bounds": Rect2(0, -13.6, 112, 21), "fires": {"fuoco/citta_cisterne": Vector2(48.4, -10)}, "floors": []},
			"citta_archivio": {"name": "Archivio", "area": Rect2(2.2, 4.95, 2.16, 0.9), "bounds": Rect2(0, -12.6, 60, 25), "fires": {}, "floors": []},
			"citta_campanile": {"name": "Campanile", "area": Rect2(8.8, 0.93, 1.89, 2.07), "bounds": Rect2(0, -5, 42, 46), "fires": {"fuoco/citta_campanile": Vector2(7, 0)}, "floors": [Vector3(30, 40, 26)]},
		},
		"ways": [
			["citta_piazza", "citta_campanile", Vector2(8.42, 2.78), Vector2(8.80, 2.78)],
			["citta_approdo", "citta_mercato", Vector2(2.49, 2.62), Vector2(2.85, 2.74)],
			["citta_mercato", "citta_piazza", Vector2(5.01, 2.92), Vector2(5.40, 2.91)],
			["citta_mercato", "citta_tetti", Vector2(3.93, 2.20), Vector2(3.74, 1.82)],
			["citta_tetti", "citta_piazza", Vector2(6.12, 1.82), Vector2(6.12, 2.30)],
			["citta_approdo", "citta_giardino", Vector2(2.20, 3.13), Vector2(2.60, 4.31)],
			["citta_piazza", "citta_giardino", Vector2(5.76, 3.24), Vector2(5.34, 4.17)],
			["citta_piazza", "citta_cantiere", Vector2(8.14, 3.24), Vector2(8.12, 3.70)],
			["citta_cantiere", "citta_cisterne", Vector2(8.98, 4.67), Vector2(9.01, 5.05)],
			["citta_piazza", "citta_cisterne", Vector2(6.48, 3.24), Vector2(6.49, 5.05)],
			["citta_giardino", "citta_archivio", Vector2(2.89, 4.55), Vector2(2.88, 4.95)],
			["citta_archivio", "citta_cisterne", Vector2(4.36, 5.68), Vector2(5.30, 5.61)],
		],
		"goal": {"room": "citta_campanile", "at": Vector2(38, 28), "flag": StarSky.BELL},
	},
}

var _mission: Dictionary


func _init(mission: String) -> void:
	super()
	_mission = LIST.get(mission, {"rooms": {}, "ways": [], "goal": {}})


func _data(room: String) -> Dictionary:
	return _mission.rooms[room]


## In alto a destra: in basso ci sono i bracieri. Dove c'è la meta, sotto di lei.
func _in_row(room: String, i: int) -> Vector2:
	var area: Rect2 = _data(room).area
	var at := Vector2(area.end.x, area.position.y) + Vector2(-15 - 16 * i, 16) / CELL
	if room == _mission.goal.room and Rect2(at * CELL - Vector2(8, 8), Vector2(16, 16)).intersects(goal_place()):
		at.y = goal_place().end.y / CELL + 20.0 / CELL
	return at


## Ogni braciere sta nel suo punto esatto: è il nome che si sposta.
func fire_places(room: String, _signs: Array[Dictionary]) -> Array[Rect2]:
	var places: Array[Rect2] = []
	for flag: String in _data(room).fires:
		places.append(Rect2(spot(room, _data(room).fires[flag]) * CELL - Vector2(8, 21), Vector2(16, 22)))
	return places


## Il cerchio della meta.
func goal_place() -> Rect2:
	var at := spot(_mission.goal.room, _mission.goal.at) * CELL - Vector2(0, 14)
	return Rect2(at - Vector2(9, 9), Vector2(18, 18))


func total() -> int:
	return _fires().size()


func lit() -> int:
	return _fires().filter(_burns).size()


func _fires() -> Array:
	var all := []
	for room: String in _mission.rooms:
		all.append_array(_mission.rooms[room].fires.keys())
	return all


func _burns(flag: String) -> bool:
	return flag == "" or GameState.has_flag(flag)


func _draw() -> void:
	for way: Array in _mission.ways:
		if is_visited(way[0]) or is_visited(way[1]):
			draw_line(way[2] * CELL, way[3] * CELL, Color(INK, 0.9 if is_visited(way[0]) and is_visited(way[1]) else 0.35), 5.0)
	var here := ""
	if RoomManager.current_room != null:
		here = RoomManager.current_room.scene_file_path.get_file().get_basename()
	for room: String in _mission.rooms:
		if not is_visited(room):
			continue
		var data: Dictionary = _mission.rooms[room]
		var area := room_place(room)
		var signs := marks(room)
		draw_rect(area, PAPER if room != here else Color(INK, 0.2))
		draw_rect(area, INK, false, 2.0)
		_draw_name(room, signs)
		for floor_line: Vector3 in data.floors:
			var from := spot(room, Vector2(floor_line.x, floor_line.z))
			var to := spot(room, Vector2(floor_line.y, floor_line.z))
			draw_line(from * CELL, to * CELL, Color(INK, 0.4), 2.0)
		for flag: String in data.fires:
			var at := spot(room, data.fires[flag]) * CELL
			if _burns(flag):
				_flame(at)
			else:
				_cold(at)
		if room == _mission.goal.room:
			_beacon(goal_place().get_center(), GameState.has_flag(_mission.goal.flag))
		_draw_marks(signs)
	if here in _mission.rooms and is_visited(here) and RoomManager.hero != null:
		var hero := RoomManager.hero.position
		_you(spot(here, Vector2(hero.x, hero.y)) * CELL - Vector2(0, 9))


## Un braciere ancora spento.
func _cold(at: Vector2) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-7, -8), at + Vector2(-1, -20), at + Vector2(7, -8), at + Vector2(6, 0), at + Vector2(-6, 0)]), Color(1, 0.72, 0.5, 0.55), 1.5)


## La meta: un cerchio vuoto, poi una luce con i raggi.
func _beacon(at: Vector2, burning: bool) -> void:
	if not burning:
		draw_arc(at, 8.0, 0.0, TAU, 24, Color(1, 0.72, 0.5, 0.7), 2.0)
		return
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		draw_line(at + way * 10.0, at + way * (15.0 + 2.0 * sin(_time * 3.0)), Color(1, 0.88, 0.5), 2.0)
	draw_circle(at, 7.0, Color(1, 0.88, 0.5))


## Dove si trova chi gioca.
func _you(at: Vector2) -> void:
	var size_px := 7.0 + 1.5 * sin(_time * 4.0)
	draw_circle(at, size_px + 3.0, Color(0.08, 0.04, 0.16, 0.9))
	draw_circle(at, size_px, Color(0.75, 0.95, 1.0))
