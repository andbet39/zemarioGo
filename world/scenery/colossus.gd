class_name Colossus
extends Node3D
## Il colosso nel lago: respira piano e segue l'eroe con lo sguardo.

const EYES := preload("res://world/scenery/materials/colossus_eyes.tres")
const BONE := preload("res://world/scenery/materials/colossus_bone.tres")

@onready var _visual: CharacterVisual = $Visual


func _ready() -> void:
	_visual.set_base(&"Idle_A", 0.07)
	for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = EYES if "Eyes" in mesh.name else BONE
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skeleton: Skeleton3D = _visual.find_children("*", "Skeleton3D", true, false)[0]
	skeleton.add_child(HeadTracker.new())


## Aggiunge all'animazione la rotazione della testa verso l'eroe.
class HeadTracker extends SkeletonModifier3D:
	const BOW := 0.30
	const MAX_YAW := 0.7

	var _yaw := 0.0

	func _process_modification_with_delta(delta: float) -> void:
		var skeleton := get_skeleton()
		var bone := skeleton.find_bone("head")
		var goal := 0.0
		var hero: Node3D = get_tree().get_first_node_in_group("hero")
		if hero != null:
			var to_hero := skeleton.global_basis.inverse() * (hero.global_position - skeleton.global_position)
			goal = clampf(atan2(to_hero.x, to_hero.z), -MAX_YAW, MAX_YAW)
		_yaw = lerpf(_yaw, goal, 1.0 - exp(-0.8 * delta))
		var pose := skeleton.get_bone_pose_rotation(bone)
		skeleton.set_bone_pose_rotation(bone, pose * Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, BOW))
