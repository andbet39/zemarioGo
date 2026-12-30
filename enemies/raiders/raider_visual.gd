class_name RaiderVisual
extends CharacterVisual
## I predoni usano le animazioni KayKit su corpi con altre proporzioni, dipinti sui vertici.

const LOOK := preload("res://enemies/raiders/raider.tres")

## Spalle larghe: le animazioni devono solo girare le ossa, non rimetterle dove stanno in un corpo normale.
@export var broad := false

static var _turning: AnimationLibrary


func _build() -> void:
	super()
	for mesh: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		if not mesh.name.ends_with("_Eyes"):
			mesh.material_override = LOOK
	if broad:
		_tree.remove_animation_library(&"")
		_tree.add_animation_library(&"", _only_turns())


## Ferma l'azione nella posa in cui è, senza fermare lampo e gambe.
func hold() -> void:
	_tree.set("parameters/action_speed/scale", 0.0)


## Fa ripartire l'azione fermata.
func resume(speed := 1.0) -> void:
	_tree.set("parameters/action_speed/scale", speed)


## Le stesse animazioni senza gli spostamenti delle ossa, tranne il bacino.
static func _only_turns() -> AnimationLibrary:
	if _turning != null:
		return _turning
	_turning = AnimationLibrary.new()
	for clip in library().get_animation_list():
		var copy: Animation = library().get_animation(clip).duplicate(true)
		for track in range(copy.get_track_count() - 1, -1, -1):
			var bone := String(copy.track_get_path(track).get_concatenated_subnames())
			if copy.track_get_type(track) == Animation.TYPE_POSITION_3D and bone not in ["hips", "root"]:
				copy.remove_track(track)
		_turning.add_animation(clip, copy)
	return _turning
