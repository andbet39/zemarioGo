class_name ScreenButton
extends Button
## Il pulsante nell'angolo in alto a destra che allarga il gioco a tutto schermo e lo rimpicciolisce.
## Si usa con il mouse o con il dito; da tastiera e gamepad c'è la voce nelle Opzioni.

const SIDE := 68.0
const MARGIN := 28.0

var _full := false


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Schermo intero"
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -MARGIN - SIDE
	offset_right = -MARGIN
	offset_top = MARGIN
	offset_bottom = MARGIN + SIDE


func _ready() -> void:
	visible = Settings.can_go_fullscreen()
	_full = Settings.is_fullscreen()
	pressed.connect(func() -> void:
		Sound.play(&"ui_accept", -4.0, 0.0)
		Settings.toggle_fullscreen())


## Dallo schermo intero si esce anche con i tasti del browser o del sistema: l'icona segue.
func _process(_delta: float) -> void:
	if _full != Settings.is_fullscreen():
		_full = not _full
		queue_redraw()


func _draw() -> void:
	var bright := is_hovered() or button_pressed
	var middle := size / 2.0
	var ink := Color(TouchPad.INK, 1.0 if bright else 0.7)
	draw_circle(middle, SIDE / 2.0, Color(TouchPad.SHADE, 0.55 if bright else 0.35))
	# Quattro angoli: verso fuori per allargare, verso dentro per rimpicciolire.
	var tip := 6.0 if _full else 16.0
	var arm := 10.0 if _full else -10.0
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner := middle + way * tip
		draw_polyline([corner + Vector2(way.x * arm, 0), corner, corner + Vector2(0, way.y * arm)], ink, 4.0, true)
