class_name FallingLedge
extends AnimatableBody3D
## Sporgenza della torre, larga 4. Quando il Campanaro fa tremare tutto cede, e dopo un po' torna al suo posto.
## L'origine è al centro della superficie.

const MODEL := preload("res://assets/world/crumbling_slab.glb")
const DUST := preload("res://visual/fx/dust.tscn")
const SIZE := Vector3(4.0, 0.6, 2.6)
const FALL_SECONDS := 0.7
const GONE_SECONDS := 4.0

enum State { STILL, SHAKING, GONE }

var _state := State.STILL
var _time := 0.0
var _shake := 0.0
var _model: Node3D
var _solid := CollisionShape3D.new()


func _ready() -> void:
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = SIZE
	_solid.shape = box
	_solid.position.y = -SIZE.y / 2.0
	add_child(_solid)
	_model = MODEL.instantiate()
	add_child(_model)


func is_solid() -> bool:
	return _state != State.GONE


## Intera e ferma: ci si può contare.
func is_steady() -> bool:
	return _state == State.STILL


## Fra quanto ci si potrà contare: subito se è ferma, mai se sta per cedere.
func back_in() -> float:
	match _state:
		State.STILL:
			return 0.0
		State.GONE:
			return GONE_SECONDS - _time
	return INF


## Trema per `seconds`, poi cede.
func drop(seconds: float) -> void:
	if _state != State.STILL:
		return
	_state = State.SHAKING
	_time = 0.0
	_shake = seconds
	Sound.play(&"crumble", -2.0)


func _physics_process(delta: float) -> void:
	_time += delta
	match _state:
		State.SHAKING:
			_model.position = Vector3(randf_range(-0.07, 0.07), randf_range(-0.05, 0.0), 0.0)
			if _time >= _shake:
				_give_way()
		State.GONE:
			if _time < FALL_SECONDS:
				_model.position.y = -20.0 * _time * _time
				_model.rotation.z = 0.35 * _time
			else:
				_model.visible = false
			if _time >= GONE_SECONDS:
				_come_back()


func _give_way() -> void:
	_state = State.GONE
	_time = 0.0
	_solid.disabled = true
	var dust: Node3D = DUST.instantiate()
	dust.position = position
	get_parent().add_child(dust)


func _come_back() -> void:
	_state = State.STILL
	_solid.disabled = false
	_model.transform = Transform3D.IDENTITY.scaled(Vector3.ONE * 0.05)
	_model.visible = true
	create_tween().tween_property(_model, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
