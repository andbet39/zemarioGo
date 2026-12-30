class_name Floater
extends AnimatableBody3D
## Ciò che galleggia sale e scende con l'acqua e porta chi ci sta sopra. L'origine è al centro della superficie.

const HERO_LAYER := 2
const DEPTH := 2.4
const BOB := 0.05
## Quanto l'eroe può affondarci prima che lo si consideri dentro: camminarci sopra non conta.
const GRIP := 0.25

@export var model: PackedScene
@export var size := Vector2(3.0, 0.7)
## Quanto la superficie sta sopra l'acqua.
@export var above := 0.35
## Dove si posa quando l'acqua se ne va.
@export var rest_y := -100.0

var _time := randf() * TAU
var _shape: Node3D
var _solid: CollisionShape3D
## Il cuore della zattera: chi lo tocca c'è finito dentro.
var _core := BoxShape3D.new()


func _ready() -> void:
	_solid = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, DEPTH)
	_solid.shape = box
	_solid.position.y = -size.y / 2.0
	add_child(_solid)
	_core.size = Vector3(size.x - 0.2, size.y - GRIP - 0.05, DEPTH)
	_shape = model.instantiate()
	add_child(_shape)
	if Water.here() != null:
		# Un corpo legato alla fisica si sposterebbe solo al passo dopo, e di scatto.
		sync_to_physics = false
		position = _goal()
		sync_to_physics = true
		reset_physics_interpolation()


func is_solid() -> bool:
	return not _solid.disabled


func _physics_process(delta: float) -> void:
	if Water.here() == null:
		return
	_time += delta
	# Tutto in una volta: un corpo legato alla fisica dimentica il primo spostamento se ne arriva un secondo.
	position = _goal()
	var afloat := position.y > rest_y
	_shape.rotation.z = lerpf(_shape.rotation.z, 0.022 * sin(_time * 0.9) if afloat else 0.03, 0.05)
	# Scendendo sulla testa dell'eroe, o salendo contro un soffitto, lo incastrerebbe: finché c'è lui, cede.
	_solid.disabled = _is_occupied()


## Dove deve stare adesso.
func _goal() -> Vector3:
	return Vector3(position.x, _height(), position.z)


func _height() -> float:
	return maxf(Water.here().level + above + BOB * sin(_time * 1.3), rest_y)


func _is_occupied() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _core
	query.transform.origin = Vector3(global_position.x, position.y - GRIP - _core.size.y / 2.0, global_position.z)
	query.collision_mask = HERO_LAYER
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
