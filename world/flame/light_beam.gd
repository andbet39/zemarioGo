class_name LightBeam
extends Node3D
## Il fascio di un faro: due lame di luce che girano e un bagliore quando puntano chi guarda.

const SHADER := preload("res://world/flame/beam.gdshader")
const HALO := preload("res://world/flame/halo_far.gdshader")
const TILT := 0.05

## 0 spento, 1 acceso.
@export_range(0.0, 1.0) var power := 1.0
@export var length := 80.0
@export var width := 6.0
@export var flare := 34.0
## Quanto si vedono le lame: di meno quando il faro è a un passo da chi gioca.
@export var blade := 1.0
## Secondi per un giro.
@export var turn_seconds := 13.0
@export var start_turn := 2.6

var _blades: ShaderMaterial
var _shine: ShaderMaterial

@onready var _pivot := Node3D.new()


func _ready() -> void:
	_pivot.rotation.y = start_turn
	add_child(_pivot)
	_blades = ShaderMaterial.new()
	_blades.shader = SHADER
	var cone := CylinderMesh.new()
	cone.top_radius = width * 0.08
	cone.bottom_radius = width
	cone.height = length
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 32
	for side: float in [0.0, PI]:
		var turn := Basis(Vector3.UP, side)
		_pivot.add_child(_mesh(cone, _blades, Transform3D(turn * Basis(Vector3.BACK, PI / 2.0 - TILT), turn * Vector3(length / 2.0, -length / 2.0 * TILT, 0))))
	var quad := QuadMesh.new()
	quad.size = Vector2(flare, flare)
	_shine = ShaderMaterial.new()
	_shine.shader = HALO
	_shine.set_shader_parameter(&"rays", 1.3)
	add_child(_mesh(quad, _shine, Transform3D(Basis(), Vector3(0, 0, 2))))
	_process(0.0)


func _process(delta: float) -> void:
	_pivot.rotation.y += delta * TAU / turn_seconds
	var camera := get_viewport().get_camera_3d()
	var seen := 0.0
	if camera != null:
		var to_eye := (camera.global_position - global_position).normalized()
		seen = pow(maxf(_pivot.global_basis.x.normalized().dot(to_eye), 0.0), 60.0)
	_blades.set_shader_parameter(&"strength", power * blade * lerpf(1.25, 0.4, seen))
	_shine.set_shader_parameter(&"strength", power * (0.65 + 2.2 * seen))


## Dove punta adesso una delle due lame, sul piano orizzontale.
func aim() -> Vector3:
	return _pivot.global_basis.x.normalized()


func _mesh(mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = at
	return node
