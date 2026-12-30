class_name KitIcons
extends Control
## Sotto i cuori: le armi trovate con il loro tasto e quante faville sono raccolte; di notte, quante stelle sono accese.

const EDGE := Color(0.05, 0.02, 0.08, 0.9)
const KEYS: Dictionary[String, String] = {"sword": "J", "hammer": "K"}
const LIGHT := Color(1.0, 0.72, 0.32)
const TEXT := Color(1, 0.93, 0.84, 0.85)

var count := 0
## Di chi sono le icone disegnate.
var shown := ""

var _pop := 0.0


func refresh() -> void:
	var before := count
	count = StarSky.lit() if Backdrop.night_in(RoomManager.current_room) else GameState.count_flags("ember/")
	if count > before:
		_pop = 1.0
	shown = GameState.character
	queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 1.6, 0.0)
		queue_redraw()


func _draw() -> void:
	var x := 14.0
	var owned := Character.owned_actions(GameState.character)
	for action: String in KEYS:
		if action in owned:
			RoomManager.hero.character.draw_icon(self, action, Vector2(x, 15), 0.5, 1.0, EDGE)
			_text(Vector2(x + 18, 26), TouchPad.words(KEYS[action], ""))
			x += 55.0
	if count > 0:
		var s := 1.0 + _pop * 0.6
		var at := Vector2(x, 15)
		for grow: float in [3.0, 0.0]:
			var shape := PackedVector2Array([Vector2(0, -12 - grow), Vector2(7 + grow, 0), Vector2(0, 12 + grow), Vector2(-7 - grow, 0)])
			for k in shape.size():
				shape[k] = at + shape[k] * s
			draw_colored_polygon(shape, EDGE if grow > 0.0 else LIGHT)
		_text(Vector2(x + 14, 24), str(count))


func _text(at: Vector2, text: String) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, EDGE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
