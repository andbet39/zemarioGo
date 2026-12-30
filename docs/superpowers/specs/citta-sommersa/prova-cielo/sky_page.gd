class_name SkyPage
extends Control
## Prova della pagina "Il cielo".
const INK := Color(1, 0.72, 0.42)
const REWARDS := {
	"spada": "A vita piena la spada lancia una falce di luce e il dardo trapassa il primo nemico.",
	"corona": "Un cuore in più.",
	"torre": "La mappa mostra il punto esatto delle stelle che mancano.",
	"lanterna": "Il lume resta sospeso, e rivela, per il doppio del tempo.",
	"campana": "Un mantello di stelle.",
}
var buttons: Dictionary[String, Button] = {}
var _title: Label
var _where: Label
var _reward: Label
var chosen := "spada"

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color(0.015, 0.02, 0.075, 0.96)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	add_child(Dust.new())
	var heading := Label.new()
	heading.text = "Il cielo"
	heading.add_theme_font_size_override("font_size", 50)
	heading.position = Vector2(84, 40)
	add_child(heading)
	var total := 0
	for id: String in StarSky.LIST:
		total += StarSky.LIST[id].stars.filter(func(s: Array) -> bool: return GameState.has_flag(s[0])).size()
	var count := Label.new()
	count.text = "%d stelle su 40" % total
	count.position = Vector2(86, 106)
	count.modulate = INK
	add_child(count)
	for id: String in StarSky.LIST:
		var b := Patch.new(id)
		b.focus_entered.connect(_show.bind(id))
		add_child(b)
		buttons[id] = b
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -104
	box.offset_left = 84
	box.offset_right = -84
	add_child(box)
	_where = Label.new()
	_where.add_theme_font_size_override("font_size", 25)
	box.add_child(_where)
	_reward = Label.new()
	_reward.add_theme_font_size_override("font_size", 23)
	box.add_child(_reward)
	buttons["spada"].grab_focus.call_deferred()

func _process(_d: float) -> void:
	var s := get_viewport().get_visible_rect().size
	var area := Rect2(40, 40, s.x - 80, s.y - 160)
	for id in buttons:
		var side := minf(s.x * 0.245, 300.0)
		buttons[id].size = Vector2(side, side * 0.92)
		buttons[id].position = area.position + StarSky.LIST[id].page * area.size - buttons[id].size / 2.0

func _show(id: String) -> void:
	chosen = id
	var c: Dictionary = StarSky.LIST[id]
	var rooms := {}
	for star: Array in c.stars:
		if not GameState.has_flag(star[0]):
			var room: String = star[0].get_slice("/", 1)
			var n: String = {"radura": "Radura", "bosco": "Bosco", "passo": "Passo", "d1": "Catacombe", "d2": "Martello", "d3": "Trono", "torre": "Torre", "mura": "Mura", "cripta": "Cripta", "faro_scogliera": "Scogliera", "faro_scala": "Scala", "faro_lanterna": "Lanterna"}.get(room, "sotto il lago")
			rooms[n] = rooms.get(n, 0) + 1
	var text: Array = []
	for n: String in rooms:
		text.append(n if rooms[n] == 1 else "%s (%d)" % [n, rooms[n]])
	_where.text = "%s:  completa" % c.name if text.is_empty() else "%s:  mancano  %s" % [c.name, "  ·  ".join(text)]
	_reward.text = REWARDS[id]
	_reward.modulate = Color(1, 0.86, 0.6) if text.is_empty() else Color(1, 1, 1, 0.6)

class Patch extends Button:
	var id := ""
	var _time := 0.0
	func _init(p: String) -> void:
		id = p
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(grab_focus)
	func _process(d: float) -> void:
		_time += d
		queue_redraw()
	func _draw() -> void:
		var c: Dictionary = StarSky.LIST[id]
		var mid := Vector2(size.x / 2.0, size.y * 0.43)
		var k := size.y * 0.33
		var spots: Array[Vector2] = []
		var got := 0
		for star: Array in c.stars:
			spots.append(mid + Vector2(star[1].x, -star[1].y) * k)
			got += int(GameState.has_flag(star[0]))
		var full: bool = got == c.stars.size()
		for l: Array in c.lines:
			var both := GameState.has_flag(c.stars[l[0]][0]) and GameState.has_flag(c.stars[l[1]][0])
			var a := spots[l[0]]
			var b := spots[l[1]]
			var way := (b - a).normalized() * 11.0
			draw_line(a + way, b - way, Color(1, 0.8, 0.55, (0.9 if full else 0.55) if both else 0.14), 2.0 if full else 1.5, true)
		for i in spots.size():
			if GameState.has_flag(c.stars[i][0]):
				_star(spots[i], 15.0 + 1.5 * sin(_time * 2.0 + i))
			else:
				draw_arc(spots[i], 5.5, 0, TAU, 20, Color(0.75, 0.82, 1.0, 0.65), 1.5, true)
		var font := get_theme_default_font()
		var ink := Color(1, 0.94, 0.82) if has_focus() else Color(1, 0.86, 0.7, 0.8)
		_words(font, c.name, 26, size.y - 34.0, ink)
		_words(font, "%d / %d" % [got, c.stars.size()], 20, size.y - 10.0, Color(INK, ink.a))
		if has_focus():
			for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := size / 2.0 + way * (size / 2.0 - Vector2(4, 2))
				draw_polyline([corner - Vector2(way.x * 18, 0), corner, corner - Vector2(0, way.y * 18)], INK, 2.5, true)
	func _star(at: Vector2, r: float) -> void:
		draw_circle(at, r * 0.75, Color(1, 0.75, 0.42, 0.13))
		var shape := PackedVector2Array()
		for k in 8:
			shape.append(at + Vector2.UP.rotated(TAU * k / 8.0) * (r if k % 2 == 0 else r * 0.24))
		draw_colored_polygon(shape, Color(1, 0.9, 0.68))
	func _words(font: Font, text: String, points: int, y: float, ink: Color) -> void:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(font, Vector2((size.x - wide) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


class Dust extends Control:
	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 260:
			var at := Vector2(rng.randf(), rng.randf()) * size
			draw_circle(at, rng.randf_range(0.6, 1.5), Color(0.72, 0.8, 1.0, rng.randf_range(0.12, 0.5)))
