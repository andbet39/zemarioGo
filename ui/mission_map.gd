class_name MissionMap
extends WorldMap
## Mappa di una missione: le stanze già viste in proporzione, i bracieri accesi e spenti, la meta e dove si trova l'eroe.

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
}
## L'eroe resta sempre dentro il disegno della stanza, anche mentre cade.
const MARGIN := 0.12

var _mission: Dictionary


func _init(mission: String) -> void:
	super()
	_mission = LIST.get(mission, {"rooms": {}, "ways": [], "goal": {}})


## Dove cade sulla mappa, in caselle, un punto della stanza in metri.
func spot(room: String, at: Vector2) -> Vector2:
	var data: Dictionary = _mission.rooms[room]
	var area: Rect2 = data.area
	var bounds: Rect2 = data.bounds
	var part := (at - bounds.position) / bounds.size
	var point := area.position + Vector2(part.x, 1.0 - part.y) * area.size
	return point.clamp(area.position + Vector2.ONE * MARGIN, area.end - Vector2.ONE * MARGIN)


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
	var font := get_theme_default_font()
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
		var area := Rect2(data.area.position * CELL, data.area.size * CELL)
		draw_rect(area, PAPER if room != here else Color(INK, 0.2))
		draw_rect(area, INK, false, 2.0)
		draw_string(font, area.position + Vector2(8, 22), data.name, HORIZONTAL_ALIGNMENT_LEFT, area.size.x - 10, 17, Color(1, 0.93, 0.84))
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
			_beacon(spot(room, _mission.goal.at) * CELL - Vector2(0, 14), GameState.has_flag(_mission.goal.flag))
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
