class_name NightOnly
extends Node3D
## Ciò che c'è solo di notte. Di giorno i figli spariscono prima ancora di svegliarsi.


func _enter_tree() -> void:
	if not Backdrop.night_in(owner as Room):
		for child in get_children():
			child.free()
