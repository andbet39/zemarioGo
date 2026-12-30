extends Camera3D
## Dall'alto, inclinata: tiene insieme eroe e boss. Si allarga nei colpi grandi, si stringe quando il boss è scoperto.

const PITCH := deg_to_rad(56.0)
const NEAREST := 29.0
const FARTHEST := 44.0
const MARGIN := 4.5
## Quanto il centro pende verso il boss.
const LEAN := 0.42
const FOLLOW := 6.0
const ZOOM := 2.6

var arena: Node3D
## 1 normale, meno di 1 più vicino, più di 1 più largo.
var zoom := 1.0

var _center := Vector3.ZERO
var _distance := 34.0
var _strength := 0.0
var _seconds := 1.0
var _left := 0.0


func _ready() -> void:
	fov = 34.0
	rotation.x = -PITCH
	_center = arena.hero.position.lerp(arena.boss.position, LEAN)
	_apply()


func shake(strength: float, seconds: float) -> void:
	if _left > 0.0 and strength < _strength * _left / _seconds:
		return
	_strength = strength
	_seconds = seconds
	_left = seconds


func _physics_process(delta: float) -> void:
	var gap: Vector3 = arena.boss.position - arena.hero.position
	var goal: Vector3 = arena.hero.position + gap * LEAN
	goal.y = 0.0
	_center = _center.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	var size := get_viewport().get_visible_rect().size
	var slope := tan(deg_to_rad(fov / 2.0))
	var far := maxf(LEAN, 1.0 - LEAN)
	var wide := (absf(gap.x) * far + MARGIN) / (slope * size.x / size.y)
	var deep := (absf(gap.z) * far * sin(PITCH) + MARGIN) / slope
	var need := clampf(maxf(wide, deep), NEAREST, FARTHEST) * zoom
	_distance = lerpf(_distance, need, 1.0 - exp(-ZOOM * delta))
	_left = maxf(_left - delta, 0.0)
	_apply()


func _apply() -> void:
	position = _center + Vector3(0.0, 1.0, 0.0) + Vector3(0.0, sin(PITCH), cos(PITCH)) * _distance
	if _left > 0.0:
		var now := _strength * _left / _seconds
		position += Vector3(randf_range(-now, now), 0.0, randf_range(-now, now))
