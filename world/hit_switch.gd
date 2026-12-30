class_name HitSwitch
extends Node3D
## Leva, argano, catena: un colpo qualunque la fa scattare, una volta per sempre. L'origine è a terra.

const SIZE := Vector3(1.6, 2.2, 1.2)
## Quanto si inclina quando scatta.
const THROWN := 0.6
const THROW_SECONDS := 0.35

@export var flag := ""
@export var model: PackedScene

var _shape: Node3D


func _ready() -> void:
	_shape = model.instantiate()
	add_child(_shape)
	if is_thrown():
		_shape.rotation.z = -THROWN
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	zone.target = self
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	solid.shape = box
	solid.position = Vector3(0.0, SIZE.y / 2.0, -position.z)
	zone.add_child(solid)
	add_child(zone)


func is_thrown() -> bool:
	return GameState.has_flag(flag)


func take_hit(hit: Hit) -> Hit.Result:
	if hit.type in [Hit.Type.ENEMY, Hit.Type.BLAST] or is_thrown():
		return Hit.Result.IGNORED
	Sound.play(&"clang")
	SideCamera.shake_from(self, 0.12, 0.2)
	create_tween().tween_property(_shape, "rotation:z", -THROWN, THROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	GameState.set_flag(flag)
	return Hit.Result.HURT
