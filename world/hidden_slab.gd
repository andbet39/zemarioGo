class_name HiddenSlab
extends StaticBody3D
## Pietra che esiste solo alla luce del lume: larga 4, per qualche secondo ci si sale. Poi torna polvere.
## Da nascosta resta un luccichio: si deve sospettare che lì ci sia qualcosa. L'origine è al centro della superficie.

const GROUP := &"hidden_slab"
const HERO_LAYER := 2
## Nell'ultimo secondo lampeggia: è il momento di andarsene.
const WARN_SECONDS := 1.0
const FORM_SPEED := 3.2

var _left := 0.0
var _power := 0.0

@onready var _solid: CollisionShape3D = $Solid
@onready var _light: OmniLight3D = $Light
@onready var _motes: CPUParticles3D = $Motes
@onready var _parts := $Model.find_children("*", "MeshInstance3D", true, false)


func _ready() -> void:
	add_to_group(GROUP)
	for part: MeshInstance3D in _parts:
		part.material_override = preload("res://world/hidden_slab_glow.tres") if String(part.name).ends_with("_glow") else preload("res://world/hidden_slab.tres")
	_show_power()


func is_solid() -> bool:
	return not _solid.disabled


## La tiene presente per almeno `seconds` da adesso.
func reveal(seconds: float) -> void:
	if _left <= 0.0:
		Sound.play(&"reveal", -6.0)
	_left = maxf(_left, seconds)


func _physics_process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		_solid.disabled = true
	elif _solid.disabled and not _is_occupied():
		_solid.disabled = false


## Vero se l'eroe è dentro la pietra: formarsi adesso lo incastrerebbe.
func _is_occupied() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _solid.shape
	query.transform = _solid.global_transform
	query.collision_mask = HERO_LAYER
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _process(delta: float) -> void:
	var goal := 0.0
	if _left > WARN_SECONDS:
		goal = 1.0
	elif _left > 0.0:
		goal = 0.45 + 0.55 * absf(cos(_left * PI * 4.0))
	_power = move_toward(_power, goal, FORM_SPEED * delta * (3.0 if _left > 0.0 and _left <= WARN_SECONDS else 1.0))
	_show_power()


func _show_power() -> void:
	for part: MeshInstance3D in _parts:
		part.set_instance_shader_parameter(&"power", _power)
	_light.light_energy = 2.2 * _power
	_light.visible = _power > 0.01
	_motes.emitting = _power < 0.5
