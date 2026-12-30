class_name SideCamera
extends Camera3D
## Telecamera laterale: segue il bersaglio con morbidezza e resta nei limiti della stanza.

const DISTANCE := 22.0
const FOLLOW_SPEED := Vector2(8.0, 5.0)
const LOOK_AHEAD := 2.5
const LOOK_AHEAD_SPEED := 2.5
const HEIGHT_OFFSET := 3.0
## Ritardo massimo: verso l'alto quando si sale, verso il basso quando si cade.
const MAX_LAG_RISING := 3.5
const MAX_LAG_FALLING := 1.5
const GLANCE_OUT_SECONDS := 0.7
const GLANCE_BACK_SECONDS := 0.9

@export var target: Node3D
@export var bounds := Rect2(-1000, -1000, 2000, 2000)

var _center := Vector2.ZERO
## La vista a cui si torna dopo un'occhiata: distanza e alzo.
var _usual := Vector2(DISTANCE, 0.0)
var _view_tween: Tween
## Quanto è lontana e quanto guarda più in alto del solito: cambia solo nei momenti da guardare.
var _distance := DISTANCE
var _lift := 0.0
var _look_ahead := 0.0
var _shake_strength := 0.0
var _shake_seconds := 0.0
var _shake_left := 0.0


func _ready() -> void:
	fov = 30.0
	if target != null:
		snap()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var hero := target as Hero
	var direction := hero.facing if hero != null else 0
	_look_ahead = lerpf(_look_ahead, direction * LOOK_AHEAD, 1.0 - exp(-LOOK_AHEAD_SPEED * delta))
	var goal := _goal()
	_center.x = lerpf(_center.x, goal.x, 1.0 - exp(-FOLLOW_SPEED.x * delta))
	_center.y = lerpf(_center.y, goal.y, 1.0 - exp(-FOLLOW_SPEED.y * delta))
	_center.y = clampf(_center.y, goal.y - MAX_LAG_RISING, goal.y + MAX_LAG_FALLING)
	_shake_left = maxf(_shake_left - delta, 0.0)
	_apply()


## Scossa che si spegne in `seconds` secondi.
func shake(strength: float, seconds: float) -> void:
	_shake_strength = strength
	_shake_seconds = seconds
	_shake_left = seconds


## Si allontana e si alza piano, per far guardare qualcosa di grande.
func pull_back(distance: float, lift: float, seconds: float) -> void:
	_new_view_tween()
	_move_view(distance, lift, seconds)


## Da quanto lontano si guarda questa stanza, e quanto più in alto: subito, e dopo ogni occhiata si torna qui.
func set_view(distance: float, lift: float) -> void:
	if _view_tween != null:
		_view_tween.kill()
	_usual = Vector2(distance, lift)
	_distance = distance
	_lift = lift


## Si allontana per `seconds`, poi torna alla vista della stanza. Un'occhiata nuova allunga quella di prima.
func glance(distance: float, lift: float, seconds: float) -> void:
	_new_view_tween()
	_move_view(distance, lift, GLANCE_OUT_SECONDS)
	_view_tween.chain().tween_interval(seconds - GLANCE_OUT_SECONDS)
	_view_tween.chain()
	_move_view(_usual.x, _usual.y, GLANCE_BACK_SECONDS)


## Distanza e alzo di adesso.
func view() -> Vector2:
	return Vector2(_distance, _lift)


func _new_view_tween() -> void:
	if _view_tween != null:
		_view_tween.kill()
	_view_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _move_view(distance: float, lift: float, seconds: float) -> void:
	_view_tween.tween_property(self, "_distance", distance, seconds)
	_view_tween.tween_property(self, "_lift", lift, seconds)


## Scuote la telecamera che sta inquadrando `node`, se è una di queste.
static func shake_from(node: Node, strength: float, seconds: float) -> void:
	var camera := node.get_viewport().get_camera_3d() as SideCamera
	if camera != null:
		camera.shake(strength, seconds)


## Si porta subito sul bersaglio, senza scivolare.
func snap() -> void:
	_look_ahead = 0.0
	_center = _goal()
	_apply()
	if is_inside_tree():
		reset_physics_interpolation()


## Area del piano di gioco inquadrata.
func view_rect() -> Rect2:
	var half := _half_view()
	return Rect2(Vector2(position.x, position.y) - half, half * 2.0)


func _goal() -> Vector2:
	return Vector2(target.global_position.x + _look_ahead, target.global_position.y + HEIGHT_OFFSET + _lift)


func _apply() -> void:
	var half := _half_view()
	_center.x = _clamp_axis(_center.x, bounds.position.x, bounds.end.x, half.x)
	_center.y = _clamp_axis(_center.y, bounds.position.y, bounds.end.y, half.y)
	position = Vector3(_center.x, _center.y, _distance)
	if _shake_left > 0.0:
		var fade := _shake_strength * _shake_left / _shake_seconds
		position += Vector3(randf_range(-fade, fade), randf_range(-fade, fade), 0.0)


func _clamp_axis(value: float, low: float, high: float, half: float) -> float:
	if high - low <= half * 2.0:
		return (low + high) / 2.0
	return clampf(value, low + half, high - half)


func _half_view() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var half_height := _distance * tan(deg_to_rad(fov / 2.0))
	return Vector2(half_height * size.x / size.y, half_height)
