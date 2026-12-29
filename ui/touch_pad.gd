class_name TouchPad
extends CanvasLayer
## Tasti semitrasparenti per chi gioca con le dita. Compaiono al primo tocco, spariscono appena si usa
## la tastiera o il gamepad. Premono le stesse azioni dei tasti veri: l'eroe non si accorge di nulla.

const INK := Color(1.0, 0.86, 0.66)
const SHADE := Color(0.06, 0.02, 0.1)
const STEEL := Color(0.95, 0.93, 0.97)
const BRONZE := Color(0.9, 0.66, 0.42)
## Centro rispetto all'angolo basso (o alto, per la pausa) del proprio lato, e raggio.
const BUTTONS := {
	"left": {"at": Vector2(108, -104), "radius": 66.0, "action": &"move_left"},
	"right": {"at": Vector2(256, -104), "radius": 66.0, "action": &"move_right"},
	"jump": {"at": Vector2(-108, -104), "radius": 70.0, "action": &"jump"},
	"sword": {"at": Vector2(-258, -90), "radius": 60.0, "action": &"sword"},
	"hammer": {"at": Vector2(-190, -222), "radius": 56.0, "action": &"hammer"},
	"pause": {"at": Vector2(-62, 58), "radius": 34.0, "action": &""},
}
## Un dito impreciso conta lo stesso.
const REACH := 1.35

## Vero mentre si gioca con le dita.
var in_use := false:
	set(value):
		if value == in_use:
			return
		in_use = value
		changed.emit()

signal changed

## Dito -> tasto che sta premendo.
var _fingers: Dictionary[int, String] = {}
var _sheet: Control
var _turn: Control
var _time := 0.0


## Il testo giusto per come si sta giocando.
static func words(keys: String, touch: String) -> String:
	return touch if RoomManager.touch.in_use else keys


static func is_upright(size: Vector2) -> bool:
	return size.y > size.x


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sheet = _full(_draw_buttons)
	_turn = _full(_draw_turn)
	_turn.mouse_filter = Control.MOUSE_FILTER_STOP
	var words_label := Label.new()
	words_label.text = "Gira il telefono"
	words_label.add_theme_font_size_override("font_size", 84)
	words_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words_label.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	words_label.offset_top = 220
	_turn.add_child(words_label)
	_refresh()


func is_shown() -> bool:
	return in_use and _is_playing() and not _turn.visible


func visible_buttons() -> Array[String]:
	var names: Array[String] = []
	for id: String in BUTTONS:
		if id in ["sword", "hammer"] and not GameState.has_flag(id):
			continue
		names.append(id)
	return names


func center(id: String) -> Vector2:
	var at: Vector2 = BUTTONS[id].at
	var size := get_viewport().get_visible_rect().size
	return Vector2(at.x if at.x > 0.0 else size.x + at.x, at.y if at.y > 0.0 else size.y + at.y)


func radius(id: String) -> float:
	return BUTTONS[id].radius


func _is_playing() -> bool:
	return RoomManager.current_room != null and RoomManager.screen == null and not is_instance_valid(RoomManager.pause_menu)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		in_use = true
		_refresh()
		if not event.pressed:
			_hold(event.index, "")
		elif is_shown():
			var id := _button_at(event.position)
			if id == "pause":
				RoomManager.pause()
				_refresh()
			else:
				_hold(event.index, id)
	elif event is InputEventScreenDrag:
		# Il dito può scivolare da un tasto all'altro; se esce dal tasto, lo tiene ancora premuto.
		if is_shown() and event.index in _fingers:
			var id := _button_at(event.position)
			if id not in ["", "pause"]:
				_hold(event.index, id)
	elif event is InputEventKey and event.pressed or event is InputEventJoypadButton and event.pressed \
			or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		in_use = false
		_refresh()


func _button_at(at: Vector2) -> String:
	var best := ""
	var nearest := INF
	for id in visible_buttons():
		var away := at.distance_to(center(id)) / radius(id)
		if away < REACH and away < nearest:
			best = id
			nearest = away
	return best


## `id` vuoto: il dito si è alzato.
func _hold(finger: int, id: String) -> void:
	var old: String = _fingers.get(finger, "")
	if old == id:
		return
	if id == "":
		_fingers.erase(finger)
	else:
		_fingers[finger] = id
	if old != "" and old not in _fingers.values():
		Input.action_release(BUTTONS[old].action)
	if id != "":
		Input.action_press(BUTTONS[id].action)


func _let_go() -> void:
	for finger: int in _fingers.keys():
		_hold(finger, "")


func _process(delta: float) -> void:
	_time += delta
	_refresh()


func _refresh() -> void:
	var size := get_viewport().get_visible_rect().size
	var upright := is_upright(size) and (in_use or DisplayServer.is_touchscreen_available())
	if upright and not _turn.visible:
		RoomManager.pause()
	_turn.visible = upright
	_sheet.visible = is_shown()
	if not _sheet.visible:
		_let_go()
	if _sheet.visible:
		_sheet.queue_redraw()
	if _turn.visible:
		_turn.queue_redraw()


func _full(drawing: Callable) -> Control:
	var control := Control.new()
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.draw.connect(drawing)
	add_child(control)
	return control


func _draw_buttons() -> void:
	for id in visible_buttons():
		var held := id in _fingers.values()
		var at := center(id)
		var r := radius(id) * (0.94 if held else 1.0)
		var ink := Color(INK, 0.95 if held else 0.5)
		_sheet.draw_circle(at, r, Color(INK.lerp(SHADE, 0.35), 0.42) if held else Color(SHADE, 0.3))
		_sheet.draw_arc(at, r, 0.0, TAU, 48, ink, 3.0, true)
		_draw_icon(id, at, r / 66.0, 1.0 if held else 0.68)


func _draw_icon(id: String, at: Vector2, s: float, alpha: float) -> void:
	var ink := Color(INK, alpha)
	match id:
		"left", "right":
			var way := -1.0 if id == "left" else 1.0
			_sheet.draw_colored_polygon(_shape(at, s, [Vector2(24 * way, 0), Vector2(-14 * way, -25), Vector2(-14 * way, 25)]), ink)
		"jump":
			_sheet.draw_colored_polygon(_shape(at, s, [Vector2(0, -28), Vector2(26, 0), Vector2(10, 0), Vector2(10, 24), Vector2(-10, 24), Vector2(-10, 0), Vector2(-26, 0)]), ink)
		"sword":
			_stroke(at, s, Vector2(-14, 14), Vector2(24, -24), 9.0, Color(STEEL, alpha))
			_stroke(at, s, Vector2(-21, 3), Vector2(-3, 21), 7.0, Color(BRONZE, alpha))
			_stroke(at, s, Vector2(-25, 25), Vector2(-15, 15), 7.0, Color(BRONZE, alpha))
		"hammer":
			_stroke(at, s, Vector2(-24, 26), Vector2(9, -9), 7.0, Color(BRONZE, alpha))
			_stroke(at, s, Vector2(-8, -24), Vector2(24, 8), 21.0, Color(STEEL, alpha))
		"pause":
			for x: float in [-11.0, 11.0]:
				_stroke(at, s, Vector2(x, -17), Vector2(x, 17), 11.0, ink)


func _shape(at: Vector2, s: float, points: Array) -> PackedVector2Array:
	return PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return at + p * s))


func _stroke(at: Vector2, s: float, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	_sheet.draw_line(at + from * s, at + to * s, color, width * s, true)


## Un telefono che si corica, su fondo scuro.
func _draw_turn() -> void:
	var size := _turn.size
	_turn.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.04))
	var lean := smoothstep(0.2, 0.8, fmod(_time, 2.4) / 1.6) * PI / 2.0
	_turn.draw_set_transform(size / 2.0, lean)
	_turn.draw_rect(Rect2(-90, -170, 180, 340), INK, false, 10.0)
	_turn.draw_line(Vector2(-26, 142), Vector2(26, 142), INK, 8.0)
	_turn.draw_set_transform(Vector2.ZERO)
