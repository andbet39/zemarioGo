class_name KitIcons
extends Control
## Sotto i cuori: le armi trovate con il loro tasto e le faville raccolte.

const EDGE := Color(0.05, 0.02, 0.08, 0.9)
const STEEL := Color(0.9, 0.88, 0.92)
const BRONZE := Color(0.85, 0.6, 0.35)
const LIGHT := Color(1.0, 0.72, 0.32)
const TEXT := Color(1, 0.93, 0.84, 0.85)

var embers := 0
var _pop := 0.0


func refresh() -> void:
	var count: int = GameState.count_flags("ember/")
	if count > embers:
		_pop = 1.0
	embers = count
	queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 1.6, 0.0)
		queue_redraw()


func _draw() -> void:
	var x := 14.0
	if GameState.has_flag("sword"):
		_line([Vector2(x - 8, 24), Vector2(x + 11, 5)], 5.0, STEEL)
		_line([Vector2(x - 9, 15), Vector2(x + 1, 25)], 4.0, BRONZE)
		_text(Vector2(x + 14, 26), TouchPad.words("J", ""))
		x += 52.0
	if GameState.has_flag("hammer"):
		_line([Vector2(x - 9, 27), Vector2(x + 7, 8)], 4.0, BRONZE)
		_line([Vector2(x - 2, 2), Vector2(x + 13, 15)], 11.0, STEEL)
		_text(Vector2(x + 18, 26), TouchPad.words("K", ""))
		x += 58.0
	if embers > 0:
		var s := 1.0 + _pop * 0.6
		var at := Vector2(x, 15)
		for grow: float in [3.0, 0.0]:
			var shape := PackedVector2Array([Vector2(0, -12 - grow), Vector2(7 + grow, 0), Vector2(0, 12 + grow), Vector2(-7 - grow, 0)])
			for k in shape.size():
				shape[k] = at + shape[k] * s
			draw_colored_polygon(shape, EDGE if grow > 0.0 else LIGHT)
		_text(Vector2(x + 14, 24), str(embers))


func _line(points: PackedVector2Array, width: float, color: Color) -> void:
	draw_line(points[0], points[1], EDGE, width + 5.0, true)
	draw_line(points[0], points[1], color, width, true)


func _text(at: Vector2, text: String) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, EDGE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
