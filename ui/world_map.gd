class_name WorldMap
extends Control
## Mappa del mondo: le stanze già viste, i passaggi, i fuochi, le faville e di notte le stelle, trovate e da trovare.

## Posto sulla mappa, in caselle, misure vere (le stesse della scena) e faville di ogni stanza.
const ROOMS := {
	"radura": {"area": Rect2(0, 0, 3.0, 1), "bounds": Rect2(-2, -5, 60, 17), "embers": 2},
	"bosco": {"area": Rect2(3.5, 0, 2.9, 1.3), "bounds": Rect2(-2, -12, 56, 26), "embers": 3},
	"passo": {"area": Rect2(6.9, 0, 2.3, 1), "bounds": Rect2(-2, -5, 44, 17), "embers": 1},
	"d1": {"area": Rect2(3.9, 2.0, 2.8, 0.9), "bounds": Rect2(-2, -5, 56, 17), "embers": 2},
	"d2": {"area": Rect2(7.2, 2.0, 2.3, 0.9), "bounds": Rect2(-2, -5, 44, 22), "embers": 1},
	"d3": {"area": Rect2(7.9, 3.4, 1.9, 0.9), "bounds": Rect2(-2, -5, 34, 22), "embers": 0},
	"torre": {"area": Rect2(10.0, 0.2, 1.3, 2.7), "bounds": Rect2(-3, -5, 28, 61), "embers": 3},
	"mura": {"area": Rect2(2.2, -1.4, 4.9, 0.9), "bounds": Rect2(-2, -5, 56, 28), "embers": 3},
	"cripta": {"area": Rect2(4.4, 3.4, 2.7, 0.9), "bounds": Rect2(-2, -5, 66, 24), "embers": 3},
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
const STAR_INK := Color(1, 0.9, 0.68)
## Ciò che si segna resta sempre dentro il disegno della stanza, anche l'eroe mentre cade.
const MARGIN := 0.12
## La costellazione che mostra dove sono di preciso le stelle che mancano.
const GUIDE := "torre"
const NAME_SIZE := 17
const NAMES := {
	"radura": "Radura", "bosco": "Bosco", "passo": "Passo", "d1": "Catacombe",
	"d2": "Martello", "d3": "Trono", "torre": "Torre",
	"mura": "Mura", "cripta": "Cripta",
}

var _time := 0.0


static func is_visited(room: String) -> bool:
	return GameState.has_flag("visited/" + room)


## Il nome breve di una stanza, del vecchio mondo o di una missione.
static func room_name(room: String) -> String:
	var mission := Places.of_room(room)
	return NAMES[room] if mission == "" else MissionMap.LIST[mission].rooms[room].name


## Una stella a quattro punte, come quelle del cielo; `waist` è quanto resta larga fra una punta e l'altra.
static func star_shape(at: Vector2, radius: float, waist := 0.24) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(TAU * i / 8.0) * (radius if i % 2 == 0 else radius * waist))
	return points


func _init() -> void:
	custom_minimum_size = SIZE * CELL
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Dove cade sulla mappa, in caselle, un punto della stanza in metri.
func spot(room: String, at: Vector2) -> Vector2:
	var area: Rect2 = _data(room).area
	var bounds: Rect2 = _data(room).bounds
	var part := (at - bounds.position) / bounds.size
	var point := area.position + Vector2(part.x, 1.0 - part.y) * area.size
	return point.clamp(area.position + Vector2.ONE * MARGIN, area.end - Vector2.ONE * MARGIN)


## Le stelle di una stanza che si possono cercare: `id`, `found`, `at` in caselle, ed `exact` se `at` è il punto vero
## e non un posto nella fila. In fila prima le faville e poi le stelle cadute, e di ognuna prima quelle trovate.
func marks(room: String) -> Array[Dictionary]:
	var stars := StarSky.in_room(room)
	var guided := StarSky.is_complete(GUIDE)
	var all: Array[Dictionary] = []
	var row := 0
	var night := Backdrop.is_night() or Places.of_room(room) != ""
	for family: String in ["ember/", "stella/"] if night else ["ember/"]:
		for found: bool in [true, false]:
			for star in stars:
				if not star.id.begins_with(family) or GameState.has_flag(star.id) != found:
					continue
				# Quelle senza ancora un posto nella stanza restano in fila.
				var exact: bool = guided and not found and star.at != Vector2.ZERO
				all.append({"id": star.id, "found": found, "at": spot(room, star.at) if exact else _in_row(room, row), "exact": exact})
				row += int(not exact)
	return all


## Il riquadro di una stanza, in punti come quelli qui sotto.
func room_place(room: String) -> Rect2:
	var area: Rect2 = _data(room).area
	return Rect2(area.position * CELL, area.size * CELL)


static func mark_place(mark: Dictionary) -> Rect2:
	return Rect2(mark.at * CELL - Vector2(8, 8), Vector2(16, 16))


## Vero se nella stanza arde un fuoco da cui si può ripartire: quelli della notte, solo da accesi.
func has_fire(room: String) -> bool:
	return Places.fires("regno").any(func(fire: Dictionary) -> bool: return fire.room.get_file().get_basename() == room)


## Il fuoco sta in basso a destra; se lì c'è il segno di una stella, un po' più a sinistra, o una riga più su.
func fire_place(room: String, signs: Array[Dictionary]) -> Rect2:
	var area := room_place(room)
	var corner := Rect2(area.end - Vector2(23, 29), Vector2(14, 20))
	# Si conta dall'angolo, così il posto di sempre resta quello al decimo di punto.
	for up in range(0, int(area.size.y - 29.0), 20):
		for left in range(0, int(area.size.x - 23.0), 4):
			var place := Rect2(corner.position - Vector2(left, up), corner.size)
			if not signs.any(func(mark: Dictionary) -> bool: return place.intersects(mark_place(mark))):
				return place
	return corner


## Lo spazio delle fiamme disegnate nella stanza.
func fire_places(room: String, signs: Array[Dictionary]) -> Array[Rect2]:
	var places: Array[Rect2] = []
	if has_fire(room):
		places.append(fire_place(room, signs))
	return places


## Il nome sta in alto a sinistra; se lì c'è il punto esatto di una stella, nel primo posto libero.
func name_place(room: String, signs: Array[Dictionary]) -> Rect2:
	var area := room_place(room)
	var words := Vector2(get_theme_default_font().get_string_size(room_name(room), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x, 16)
	var taken := signs.map(func(mark: Dictionary) -> Rect2: return mark_place(mark).grow_side(SIDE_RIGHT, 4.0))
	taken.append_array(fire_places(room, signs))
	for y: float in [9.0, area.size.y - 22.0]:
		for x in range(8, int(area.size.x - words.x) - 2, 4):
			var place := Rect2(area.position + Vector2(x, y), words)
			if not taken.any(place.intersects):
				return place
	return Rect2(area.position + Vector2(8, 9), words)


## Posto e misure di una stanza.
func _data(room: String) -> Dictionary:
	return ROOMS[room]


## Il posto numero `i` della fila dei segni.
func _in_row(room: String, i: int) -> Vector2:
	var area: Rect2 = _data(room).area
	return Vector2(area.position.x, area.end.y) + Vector2(15 + 16 * i, -13) / CELL


func _draw() -> void:
	draw_set_transform(ORIGIN * CELL)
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
		var area := room_place(room)
		var signs := marks(room)
		draw_rect(area, PAPER if room != here else Color(INK, 0.28 + 0.1 * sin(_time * 4.0)))
		draw_rect(area, INK, false, 2.0)
		_draw_name(room, signs)
		if has_fire(room):
			var fire := fire_place(room, signs)
			_flame(Vector2(fire.get_center().x, fire.end.y))
		_draw_marks(signs)


func _draw_name(room: String, signs: Array[Dictionary]) -> void:
	var at := name_place(room, signs).position + Vector2(0, 13)
	draw_string(get_theme_default_font(), at, room_name(room), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, Color(1, 0.93, 0.84))


func _draw_marks(signs: Array[Dictionary]) -> void:
	for mark in signs:
		var at: Vector2 = mark.at * CELL
		if mark.exact:
			_ring(at)
		elif mark.id.begins_with("ember/"):
			_diamond(at, 6.0, mark.found)
		else:
			_star(at, 7.0, mark.found)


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


## Una stella caduta, più piena che in cielo: così piccola, il solo contorno sembrerebbe una stella accesa.
func _star(at: Vector2, size_px: float, full: bool) -> void:
	var points := star_shape(at, size_px, 0.45)
	if full:
		draw_colored_polygon(points, STAR_INK)
	else:
		points.append(points[0])
		draw_polyline(points, Color(STAR_INK, 0.5), 1.5)


## Il punto esatto di una stella che manca.
func _ring(at: Vector2) -> void:
	var beat := 0.5 + 0.5 * sin(_time * 4.0)
	draw_circle(at, 8.0, Color(0.08, 0.04, 0.16, 0.7))
	draw_circle(at, 1.8, STAR_INK)
	draw_arc(at, 4.5 + 2.5 * beat, 0.0, TAU, 24, Color(STAR_INK, 1.0 - 0.3 * beat), 1.8, true)
