class_name Colossus
extends Node3D
## Il colosso nel lago: respira piano e segue l'eroe con lo sguardo.

const EYES := preload("res://world/scenery/materials/colossus_eyes.tres")
const BONE := preload("res://world/scenery/materials/colossus_bone.tres")

## Si addormenta nel finale, e da allora dorme.
var sleep := 0.0:
	set(value):
		sleep = value
		_light()

## Quanto apre gli occhi nel sonno.
var peek := 0.0:
	set(value):
		peek = value
		_light()

## Quanto alza la testa verso le stelle.
var gaze_up := 0.0:
	set(value):
		gaze_up = value
		_light()

@onready var _visual: CharacterVisual = $Visual

var _eyes: StandardMaterial3D
var _tracker: HeadTracker


func _ready() -> void:
	_visual.set_base(&"Idle_A", 0.07)
	for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = EYES if "Eyes" in mesh.name else BONE
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skeleton: Skeleton3D = _visual.find_children("*", "Skeleton3D", true, false)[0]
	_tracker = HeadTracker.new()
	skeleton.add_child(_tracker)


func eye_light() -> float:
	return (_eyes if _eyes != null else EYES as StandardMaterial3D).emission_energy_multiplier


func wink(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "peek", 1.0, 0.25)
	tween.tween_interval(seconds)
	tween.tween_property(self, "peek", 0.0, 0.5)


## Apre gli occhi, alza la testa e resta a guardare le stelle.
func gaze(seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "sleep", 0.0, seconds * 0.5)
	tween.tween_property(self, "gaze_up", 1.0, seconds)


func _light() -> void:
	if _eyes == null:
		# Una copia: gli altri occhi del gioco restano accesi.
		_eyes = EYES.duplicate()
		for mesh: MeshInstance3D in _visual.find_children("*Eyes*", "MeshInstance3D", true, false):
			mesh.material_override = _eyes
	var closed := minf(sleep, 1.0 - peek)
	_eyes.emission_energy_multiplier = lerpf((EYES as StandardMaterial3D).emission_energy_multiplier, 0.0, closed)
	_eyes.albedo_color = (EYES as StandardMaterial3D).albedo_color.lerp(Color(0.02, 0.02, 0.05), closed)
	_tracker.bow = lerpf(lerpf(HeadTracker.BOW, HeadTracker.SLEEPING_BOW, sleep), HeadTracker.STARS_BOW, gaze_up)


## Aggiunge all'animazione la rotazione della testa verso l'eroe.
class HeadTracker extends SkeletonModifier3D:
	const BOW := 0.30
	const SLEEPING_BOW := 0.62
	const STARS_BOW := -0.22
	const MAX_YAW := 0.7

	var bow := BOW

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
		skeleton.set_bone_pose_rotation(bone, pose * Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, bow))
