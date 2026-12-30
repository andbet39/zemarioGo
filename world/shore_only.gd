class_name ShoreOnly
extends Node3D
## La riva che affiora quando il lago si abbassa. Finché non è suonata la prima ora non c'è.


func _enter_tree() -> void:
	if not GameState.has_flag(StarSky.BELL):
		for child in get_children():
			child.free()
