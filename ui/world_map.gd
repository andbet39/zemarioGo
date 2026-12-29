class_name WorldMap
extends Control
## Mappa del mondo: le stanze già viste, i passaggi, i fuochi e le faville trovate.

## Posto sulla mappa, in caselle, e faville di ogni stanza.
const ROOMS := {
	"radura": {"area": Rect2(0, 0, 3.0, 1), "embers": 2, "fire": false},
	"bosco": {"area": Rect2(3.5, 0, 2.9, 1.3), "embers": 3, "fire": true},
	"passo": {"area": Rect2(6.9, 0, 2.3, 1), "embers": 1, "fire": false},
	"d1": {"area": Rect2(3.9, 2.0, 2.8, 0.9), "embers": 2, "fire": false},
	"d2": {"area": Rect2(7.2, 2.0, 2.3, 0.9), "embers": 1, "fire": true},
	"d3": {"area": Rect2(7.9, 3.4, 1.9, 0.9), "embers": 0, "fire": false},
	"torre": {"area": Rect2(10.0, 0.2, 1.3, 2.7), "embers": 3, "fire": false},
	"mura": {"area": Rect2(2.2, -1.4, 4.9, 0.9), "embers": 3, "fire": false},
	"cripta": {"area": Rect2(4.4, 3.4, 2.7, 0.9), "embers": 3, "fire": false},
}
## Passaggi fra due stanze: da punto a punto, in caselle.
const WAYS := [
	["radura", "bosco", Vector2(3.0, 0.5), Vector2(3.5, 0.5)],
	["bosco", "passo", Vector2(6.4, 0.5), Vector2(6.9, 0.5)],
	["bosco", "d1", Vector2(5.8, 1.3), Vector2(5.8, 2.0)],
	["d1", "d2", Vector2(6.7, 2.45), Vector2(7.2, 2.45)],
	["d2", "d3", Vector2(8.7, 2.9), Vector2(8.7, 3.4)],
	["d2", "torre", Vector2(9.5, 2.45), Vector2(10.0, 2.45)],
	["radura", "mura", Vector2(2.6, 0.0), Vector2(2.6, -0.5)],
	["mura", "passo", Vector2(7.0, -0.5), Vector2(7.0, 0.0)],
	["d1", "cripta", Vector2(5.4, 2.9), Vector2(5.4, 3.4)],
]
## Dal trono al bosco si torna per una strada sola.
const SHORTCUT := [Vector2(8.7, 4.3), Vector2(8.7, 4.7), Vector2(3.65, 4.7), Vector2(3.65, 1.3)]
const CELL := 58.0
const SIZE := Vector2(11.3, 6.2)
## Le Mura stanno sopra la prima fila.
const ORIGIN := Vector2(0, 1.4)
const INK := Color(1, 0.72, 0.42)
const PAPER := Color(1, 0.62, 0.38, 0.13)
const NAMES := {
	"radura": "Radura", "bosco": "Bosco", "passo": "Passo", "d1": "Catacombe",
	"d2": "Martello", "d3": "Trono", "torre": "Torre",
	"mura": "Mura", "cripta": "Cripta",
}

var _time := 0.0


static func is_visited(room: String) -> bool:
	return GameState.has_flag("visited/" + room)


func _init() -> void:
	custom_minimum_size = SIZE * CELL
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(ORIGIN * CELL)
	var font := get_theme_default_font()
	for way: Array in WAYS:
		if is_visited(way[0]) or is_visited(way[1]):
			var both := is_visited(way[0]) and is_visited(way[1])
			draw_line(way[2] * CELL, way[3] * CELL, Color(INK, 0.9 if both else 0.35), 5.0)
	if GameState.has_flag("boss"):
		for i in SHORTCUT.size() - 1:
			draw_dashed_line(SHORTCUT[i] * CELL, SHORTCUT[i + 1] * CELL, Color(INK, 0.7), 3.0, 9.0)
	var here := ""
	if RoomManager.current_room != null:
		here = RoomManager.current_room.scene_file_path.get_file().get_basename()
	for room: String in ROOMS:
		if not is_visited(room):
			continue
		var data: Dictionary = ROOMS[room]
		var area := Rect2(data.area.position * CELL, data.area.size * CELL)
		draw_rect(area, PAPER if room != here else Color(INK, 0.28 + 0.1 * sin(_time * 4.0)))
		draw_rect(area, INK, false, 2.0)
		draw_string(font, area.position + Vector2(8, 22), NAMES[room], HORIZONTAL_ALIGNMENT_LEFT, area.size.x - 10, 17, Color(1, 0.93, 0.84))
		var found := GameState.count_flags("ember/%s/" % room)
		for i: int in data.embers:
			_diamond(area.position + Vector2(15 + 16 * i, area.size.y - 13), 6.0, i < found)
		if data.fire:
			_flame(area.end - Vector2(16, 9))


func _diamond(at: Vector2, size_px: float, full: bool) -> void:
	var points := PackedVector2Array([at + Vector2(0, -size_px * 1.3), at + Vector2(size_px, 0), at + Vector2(0, size_px * 1.3), at + Vector2(-size_px, 0)])
	if full:
		draw_colored_polygon(points, Color(1, 0.8, 0.4))
	else:
		points.append(points[0])
		draw_polyline(points, Color(1, 0.8, 0.4, 0.5), 1.5)


func _flame(at: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-7, -8), at + Vector2(-1, -20), at + Vector2(7, -8), at + Vector2(6, 0)]), Color(1, 0.45, 0.2))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 0), at + Vector2(-3, -5), at + Vector2(0, -11), at + Vector2(3, -5), at + Vector2(3, 0)]), Color(1, 0.88, 0.5))
