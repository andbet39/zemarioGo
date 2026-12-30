extends MeshInstance3D
## La scia di una lama vera: un nastro fra due punti dell'arma, ricostruito a ogni fotogramma e ammorbidito fra uno e l'altro.

const SHADER := preload("res://arena/fx/trail.gdshader")
const NOISE := preload("res://assets/arena/noise.png")
const KEEP := 0.24
## Quanti pezzi fra due fotogrammi: un colpo gira anche venti gradi per volta.
const FINE := 4

var on := false
var look := ShaderMaterial.new()

var _shape := ImmediateMesh.new()
var _points: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _times: Array[float] = []
var _strength: Array[float] = []
var _time := 0.0
var _run := 0.0


func _init(tint: Color) -> void:
	look.shader = SHADER
	look.render_priority = 3
	look.set_shader_parameter("noise", NOISE)
	look.set_shader_parameter("tint", tint)
	mesh = _shape
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	top_level = true


## Dove sono adesso la base e la punta della lama.
func feed(base: Vector3, tip: Vector3, delta: float) -> void:
	_time += delta
	if on or not _points.is_empty():
		if not _tips.is_empty():
			_run += _tips[-1].distance_to(tip)
		_points.append(base)
		_tips.append(tip)
		_times.append(_time)
		_strength.append(1.0 if on else 0.0)
	while not _times.is_empty() and _times[0] < _time - KEEP:
		_points.pop_front()
		_tips.pop_front()
		_times.pop_front()
		_strength.pop_front()
	if not on and not _strength.any(func(s: float) -> bool: return s > 0.0):
		_points.clear()
		_tips.clear()
		_times.clear()
		_strength.clear()
	_draw_ribbon()


func _draw_ribbon() -> void:
	_shape.clear_surfaces()
	var n := _points.size()
	if n < 3:
		return
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n - 1:
		for k in FINE:
			var t := float(k) / FINE
			var a := _curve(_points, i, t)
			var b := _curve(_tips, i, t)
			var age := 1.0 - (_time - lerpf(_times[i], _times[i + 1], t)) / KEEP
			var tint := Color(1.0, 1.0, 1.0, lerpf(_strength[i], _strength[i + 1], t))
			for side in 2:
				_shape.surface_set_color(tint)
				_shape.surface_set_uv(Vector2(age, side))
				_shape.surface_set_uv2(Vector2(_run * 0.1 + age * 3.0, 0.0))
				_shape.surface_add_vertex(b if side == 1 else a)
	_shape.surface_end()


func _curve(p: Array[Vector3], i: int, t: float) -> Vector3:
	return p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], t)
