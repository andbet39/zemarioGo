class_name CrumblingSlab
extends AnimatableBody3D
## Lastra larga 4 che trema e cede poco dopo che ci si sale. Dopo un po' ritorna.
## L'origine è al centro della superficie.

const HOLD_SECONDS := 0.55
const FALL_SECONDS := 0.8
const RETURN_SECONDS := 2.0
const DUST := preload("res://visual/fx/dust.tscn")

enum State { STILL, SHAKING, FALLING, GONE }

var _state := State.STILL
var _time := 0.0
var _speed := 0.0

@onready var _model: Node3D = $Model
@onready var _solid: CollisionShape3D = $Solid
@onready var _top: Area3D = $Top


func is_solid() -> bool:
	return _state in [State.STILL, State.SHAKING]


func _physics_process(delta: float) -> void:
	_time += delta
	match _state:
		State.STILL:
			for body in _top.get_overlapping_bodies():
				if body is Hero and (body as Hero).is_on_floor():
					_go(State.SHAKING)
					Sound.play(&"crumble", -4.0)
		State.SHAKING:
			_model.position = Vector3(randf_range(-0.05, 0.05), randf_range(-0.04, 0.0), 0.0)
			if _time >= HOLD_SECONDS:
				_go(State.FALLING)
				_solid.disabled = true
				_speed = 0.0
				var dust: Node3D = DUST.instantiate()
				dust.position = position
				get_parent().add_child(dust)
		State.FALLING:
			_speed += 40.0 * delta
			_model.position.y -= _speed * delta
			_model.rotation.z += 0.35 * delta
			if _time >= FALL_SECONDS:
				_go(State.GONE)
				_model.visible = false
		State.GONE:
			if _time >= RETURN_SECONDS:
				_model.transform = Transform3D.IDENTITY
				_model.visible = true
				_model.scale = Vector3.ONE * 0.05
				create_tween().tween_property(_model, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_solid.disabled = false
				_go(State.STILL)


func _go(state: State) -> void:
	_state = state
	_time = 0.0
