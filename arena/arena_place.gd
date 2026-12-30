extends Node3D
## Il posto dello scontro: un disco di pietra sospeso sulla lava. Le lastre, le rune e il centro che esplode vengono da
## tools/blender/make_arena_place.py. `heat` è quanto è arrabbiato il boss: scalda le fughe, le rune e l'abisso.

const Fx := preload("res://arena/fx/fx.gd")
const FLOOR := preload("res://assets/arena/floor.glb")
const CRUST := preload("res://assets/arena/crust.glb")
const BURST := preload("res://assets/arena/burst.glb")
const FLOOR_LOOK := preload("res://arena/fx/floor.gdshader")
const LAVA := preload("res://arena/fx/lava.gdshader")
const ECLIPSE := preload("res://arena/fx/eclipse.gdshader")
const SUN := preload("res://arena/fx/sun.gdshader")
const FLAME := preload("res://arena/fx/flame.gdshader")
const RIBS := preload("res://assets/world/giant_ribs.glb")
const GATE := preload("res://assets/world/skull_gate.glb")
const HAND := preload("res://assets/world/giant_hand.glb")
const BASALT := preload("res://assets/world/basalt.glb")
const KING := preload("res://assets/crypt/king_statue.glb")
const CHAINS := preload("res://assets/crypt/chains.glb")
const BRAZIER := preload("res://assets/crypt/brazier.glb")
const NIGHT := Color(0.050, 0.022, 0.075)

var heat := 0.25
## 0 la notte, 1 il sole è tornato.
var dawn := 0.0
var air := Environment.new()

var _heat := 0.25
var _wave := 200.0
var _now := 0.0
## Il disegno del browser rende i viola scuri molto più carichi.
var _dark := 0.42 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
var _stone := ShaderMaterial.new()
var _lava := ShaderMaterial.new()
var _deep := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _flame := ShaderMaterial.new()
var _crust: Node3D
var _burst: Node3D
var _moon := DirectionalLight3D.new()


func _ready() -> void:
	_light()
	for look: ShaderMaterial in [_stone, _lava, _deep, _sky, _flame]:
		look.set_shader_parameter("noise", Fx.NOISE)
	_stone.shader = FLOOR_LOOK
	_lava.shader = LAVA
	_deep.shader = LAVA
	_deep.set_shader_parameter("scale", 0.013)
	_deep.set_shader_parameter("far", 120.0)
	_deep.set_shader_parameter("dim", 0.20)
	_sky.shader = ECLIPSE
	_sky.render_priority = -10
	_flame.shader = FLAME
	_dress(_stand(FLOOR, Vector3.ZERO), _stone)
	_crust = _stand(CRUST, Vector3.ZERO)
	_dress(_crust, _stone)
	_burst = _stand(BURST, Vector3.ZERO)
	_dress(_burst, _stone)
	_burst.visible = false
	var disc := CylinderMesh.new()
	disc.top_radius = 14.4
	disc.bottom_radius = 14.4
	disc.height = 0.02
	disc.radial_segments = 48
	_shape(disc, _lava, Vector3(0.0, -0.42, 0.0))
	var abyss := PlaneMesh.new()
	abyss.size = Vector2.ONE * 260.0
	_shape(abyss, _deep, Vector3(0.0, -24.0, 0.0))
	var sky := QuadMesh.new()
	sky.size = Vector2.ONE * 105.0
	_shape(sky, _sky, Vector3(0.0, 27.0, -105.0))
	_surround()


## Il centro è ancora intero: da qui salterà fuori.
func seal() -> void:
	_crust.visible = false
	_burst.visible = true


func burst() -> void:
	seal()
	var player: AnimationPlayer = _burst.find_children("*", "AnimationPlayer")[0]
	player.play(&"Esplode")
	player.animation_finished.connect(func(_clip: StringName) -> void: _burst.visible = false, CONNECT_ONE_SHOT)
	_crust.visible = true
	_crust.position.y = -0.9
	create_tween().tween_property(_crust, "position:y", 0.0, 2.2).set_delay(2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Il sole libero sale dal punto dove il boss è caduto e torna in cielo.
func burst_sun(at: Vector3) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.2
	ball.height = 2.4
	var look := ShaderMaterial.new()
	look.shader = SUN
	look.set_shader_parameter("noise", Fx.NOISE)
	look.set_shader_parameter("power", 1.6)
	var sun := _shape(ball, look, at + Vector3.UP * 4.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(sun, "position", Vector3(0.0, 27.0, -98.0), 2.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sun, "scale", Vector3.ONE * 9.0, 2.4)
	tween.chain().tween_callback(sun.queue_free)


## Un'onda di calore che corre nelle fughe.
func pulse(at: Vector3) -> void:
	_wave = 0.0
	for look: ShaderMaterial in [_stone, _lava]:
		look.set_shader_parameter("wave_at", Vector2(at.x, at.z))


func _process(delta: float) -> void:
	_now += delta
	_wave += delta * 26.0
	_heat = lerpf(_heat, heat, 1.0 - exp(-2.0 * delta))
	for look: ShaderMaterial in [_stone, _lava, _deep, _sky, _flame]:
		look.set_shader_parameter("now", _now)
	for look: ShaderMaterial in [_stone, _lava]:
		look.set_shader_parameter("heat", _heat)
		look.set_shader_parameter("wave", _wave)
	_deep.set_shader_parameter("heat", 0.15 + _heat * 0.45)
	_sky.set_shader_parameter("dawn", dawn)
	_moon.light_color = Color(0.62, 0.70, 1.0).lerp(Color(1.0, 0.80, 0.55), dawn)
	_moon.light_energy = lerpf(1.15, 2.2, dawn)
	air.ambient_light_color = Color(0.42, 0.40, 0.68).lerp(Color(0.95, 0.68, 0.45), maxf(dawn, _heat * 0.25))
	air.background_color = (NIGHT * _dark).lerp(Color(0.62, 0.30, 0.20), dawn)


func _light() -> void:
	var world := WorldEnvironment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = NIGHT
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.46, 0.42, 0.85)
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	air.tonemap_white = 5.0
	air.glow_enabled = true
	air.glow_intensity = 0.55
	air.glow_strength = 1.0
	air.glow_bloom = 0.03
	air.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	air.glow_hdr_threshold = 1.0
	world.environment = air
	add_child(world)
	_moon.rotation_degrees = Vector3(-52.0, 148.0, 0.0)
	_moon.shadow_enabled = true
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_moon.directional_shadow_max_distance = 62.0
	add_child(_moon)
	# Una luce fioca dal lato della camera, senza ombre: i musi non restano neri.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-38.0, -22.0, 0.0)
	fill.light_color = Color(1.0, 0.62, 0.48)
	fill.light_energy = 0.42
	add_child(fill)


func _surround() -> void:
	_stand(RIBS, Vector3(0.0, -7.0, -25.0), 0.0, 1.55)
	_stand(GATE, Vector3(0.0, -5.0, -40.0), 0.0, 2.6)
	for side: float in [-1.0, 1.0]:
		_stand(KING, Vector3(side * 23.0, -6.0, -13.0), -side * 1.05, 1.35)
		_stand(HAND, Vector3(side * 20.0, -6.5, 7.0), -side * 1.3, 1.7)
		_stand(BASALT, Vector3(side * 30.0, -13.0, -4.0), side * 0.6, 1.4)
		_stand(BASALT, Vector3(side * 25.0, -17.0, 18.0), side * 1.8, 1.5)
		_stand(BASALT, Vector3(side * 17.0, -13.0, -36.0), side * 2.6, 1.7)
	_stand(BASALT, Vector3(2.0, -19.0, 27.0), 0.4, 1.4)
	var tongues := _tongues()
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0
		var at := Vector3(sin(turn), 0.0, cos(turn)) * 14.75
		_stand(BRAZIER, at + Vector3.UP * 0.3, turn, 0.75)
		var fire := _shape(tongues, _flame, at + Vector3.UP * 1.75)
		fire.rotation.y = turn * 3.0
		fire.scale = Vector3(0.75, 0.95, 0.75)
	for i in 6:
		var turn := TAU * (i + 0.25) / 6.0
		_stand(CHAINS, Vector3(sin(turn), 0.0, cos(turn)) * 16.6 + Vector3.DOWN * 9.0, turn, 1.1)


func _stand(scene: PackedScene, at: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var piece: Node3D = scene.instantiate()
	piece.position = at
	piece.rotation.y = turn
	piece.scale = Vector3.ONE * size
	add_child(piece)
	return piece


func _dress(piece: Node3D, look: Material) -> void:
	for part: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		part.material_override = look
		part.extra_cull_margin = 30.0


func _shape(shape: Mesh, look: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = look
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Tre lingue di fuoco: rosso del colore l'altezza, verde un numero a caso, come le vuole flame.gdshader.
static func _tongues() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 9
	var rings := 7
	var first := 0
	for k in 4:
		var turn := TAU * k / 3.0
		var foot := Vector3(sin(turn), 0.0, cos(turn)) * (0.0 if k == 3 else 0.26)
		var tall := 1.75 if k == 3 else 1.1
		var wide := 0.42 if k == 3 else 0.28
		for r in rings + 1:
			var t := float(r) / rings
			var radius := wide * (sin(PI * minf(t * 0.75 + 0.22, 1.0))) * (1.0 - t * 0.35)
			for s in sides:
				var a := TAU * s / sides
				tool.set_color(Color(t, k / 4.0, 0.0))
				tool.set_normal(Vector3(sin(a), 0.25, cos(a)).normalized())
				tool.add_vertex(foot * (1.0 - t * 0.6) + Vector3(sin(a) * radius, t * tall, cos(a) * radius))
		for r in rings:
			for s in sides:
				var a := first + r * sides + s
				var b := first + r * sides + (s + 1) % sides
				for i: int in [a, a + sides, b, b, a + sides, b + sides]:
					tool.add_index(i)
		first += (rings + 1) * sides
	return tool.commit()
