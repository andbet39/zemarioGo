extends MultiMeshInstance3D
## Uno sciame di pezzi tutti uguali in un disegno solo. Ogni pezzo si scrive una volta, quando nasce: poi lo muove la scheda grafica.
## Quando sono finiti i posti si riusa il più vecchio. La scheda di ogni pezzo è spiegata in swarm.gdshaderinc.

var look: ShaderMaterial

var _next := 0
var _busy_until := 0.0


func _init(shape: Mesh, shader: Shader, count: int, priority: int, values := {}) -> void:
	look = ShaderMaterial.new()
	look.shader = shader
	look.render_priority = priority
	for key: String in values:
		look.set_shader_parameter(key, values[key])
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = count
	for i in count:
		multimesh.set_instance_transform(i, Transform3D(Vector3.ZERO, Vector3(-99.0, 1.0, 0.0), Vector3.ZERO, Vector3.ZERO))
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# I pezzi li sposta lo shader: il motore non sa dove sono, quindi non deve scartarli.
	custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	visible = false


func add(birth: float, seconds: float, at: Vector3, speed: Vector3, size: float, tint: Color, gravity := 0.0, drag := 0.0, turn := 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(speed, Vector3(birth, seconds, size), Vector3(gravity, drag, turn), at))
	multimesh.set_instance_color(_next, Color(tint.r, tint.g, tint.b, randf()))
	_next = (_next + 1) % multimesh.instance_count
	_busy_until = maxf(_busy_until, birth + seconds)


## Uguale, ma l'alfa del colore resta quella del modello (le lance ci tengono la brace).
func plant(birth: float, seconds: float, at: Vector3, lean: Vector3, size: float, turn: float) -> void:
	multimesh.set_instance_color(_next, Color.WHITE)
	multimesh.set_instance_transform(_next, Transform3D(lean, Vector3(birth, seconds, size), Vector3(0.0, 0.0, turn), at))
	_next = (_next + 1) % multimesh.instance_count
	_busy_until = maxf(_busy_until, birth + seconds)


func tick(now: float) -> void:
	visible = now < _busy_until
	if visible:
		look.set_shader_parameter("now", now)
