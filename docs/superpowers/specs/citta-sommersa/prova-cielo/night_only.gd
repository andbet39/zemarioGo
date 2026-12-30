class_name NightOnly
extends Node3D
func _enter_tree() -> void:
	if not Backdrop.night_in(owner as Room):
		for child in get_children():
			child.free()
