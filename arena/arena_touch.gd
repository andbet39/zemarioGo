extends Control
## I comandi dell'arena per chi gioca con le dita: a sinistra una leva che nasce sotto il pollice, a destra gli
## stessi tasti del gioco, con la schivata al posto del salto. Premono le azioni dei tasti veri.

const REACH := 92.0
const HOME := Vector2(190, -170)
## La leva nasce in questa parte dello schermo, a sinistra.
const STICK_SIDE := 0.45
const WAYS: Array[StringName] = [&"move_left", &"move_right", &"arena_up", &"arena_down"]
const BUTTONS: Array[String] = ["jump", "sword", "hammer", "pause"]

var arena: Node3D

var _stick := -1
var _from := Vector2.ZERO
var _tilt := Vector2.ZERO
## Dito -> tasto.
var _fingers: Dictionary[int, String] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	_let_go()


func is_shown() -> bool:
	return RoomManager.touch.in_use and arena.fighting and not get_tree().paused


func _process(_delta: float) -> void:
	if not is_shown():
		_let_go()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			_lift(event.index)
		elif arena.fighting and not get_tree().paused:
			_land(event.index, event.position)
	elif event is InputEventScreenDrag and event.index == _stick:
		_lean(event.position)


func _land(finger: int, at: Vector2) -> void:
	var pad := RoomManager.touch
	for id in BUTTONS:
		if at.distance_to(pad.center(id)) < pad.radius(id) * TouchPad.REACH:
			if id == "pause":
				arena.screen.pause(true)
			else:
				_fingers[finger] = id
				Input.action_press(TouchPad.BUTTONS[id].action)
			return
	if _stick < 0 and at.x < size.x * STICK_SIDE:
		_stick = finger
		_from = at
		_lean(at)


func _lift(finger: int) -> void:
	if finger == _stick:
		_stick = -1
		_tilt = Vector2.ZERO
		_push()
	elif finger in _fingers:
		var id: String = _fingers[finger]
		_fingers.erase(finger)
		if id not in _fingers.values():
			Input.action_release(TouchPad.BUTTONS[id].action)


func _lean(at: Vector2) -> void:
	# Chi va oltre il bordo si porta dietro la leva: tornare indietro risponde subito.
	var way := at - _from
	if way.length() > REACH:
		_from = at - way.limit_length(REACH)
	_tilt = (at - _from) / REACH
	_push()


func _push() -> void:
	for i in 4:
		var strength := maxf([-_tilt.x, _tilt.x, -_tilt.y, _tilt.y][i], 0.0)
		if strength > 0.0:
			Input.action_press(WAYS[i], strength)
		else:
			Input.action_release(WAYS[i])


func _let_go() -> void:
	for finger: int in _fingers.keys():
		_lift(finger)
	if _stick >= 0:
		_lift(_stick)


func _draw() -> void:
	# Non si nasconde il nodo: nascosto non sentirebbe il primo tocco.
	if not is_shown():
		return
	var held := _stick >= 0
	var home := _from if held else Vector2(HOME.x, size.y + HOME.y)
	_disc(home, REACH, held, 0.18)
	_disc(home + _tilt * REACH, 40.0, held, 0.4)
	var pad := RoomManager.touch
	for id in BUTTONS:
		var down := id in _fingers.values()
		var at := pad.center(id)
		var r := pad.radius(id)
		_disc(at, r * (0.94 if down else 1.0), down, 0.3)
		var s := r / 66.0
		var ink := Color(TouchPad.INK, 1.0 if down else 0.68)
		match id:
			"sword", "hammer":
				Character.make(Character.FIRST).draw_icon(self, id, at, s, ink.a)
			"pause":
				for x: float in [-11.0, 11.0]:
					draw_line(at + Vector2(x, -17) * s, at + Vector2(x, 17) * s, ink, 11.0 * s, true)
			"jump":
				# Una capriola: un giro quasi intero, con la punta.
				draw_arc(at, 21.0 * s, deg_to_rad(-200.0), deg_to_rad(50.0), 28, ink, 7.0 * s, true)
				var tip := at + Vector2.from_angle(deg_to_rad(68.0)) * 21.0 * s
				var on := Vector2.from_angle(deg_to_rad(150.0))
				draw_colored_polygon(PackedVector2Array([tip + on * 15.0 * s, tip - on * 6.0 * s + on.orthogonal() * 14.0 * s, tip - on * 6.0 * s - on.orthogonal() * 14.0 * s]), ink)


func _disc(at: Vector2, r: float, held: bool, shade: float) -> void:
	draw_circle(at, r, Color(TouchPad.INK.lerp(TouchPad.SHADE, 0.35), 0.42) if held else Color(TouchPad.SHADE, shade))
	draw_arc(at, r, 0.0, TAU, 48, Color(TouchPad.INK, 0.95 if held else 0.5), 3.0, true)
