extends Node3D
## Prova di coerenza visiva: la stanza di prova con il martello in mano al cavaliere.

@export var in_hand: PackedScene


func _ready() -> void:
	var visual: CharacterVisual = $Hero/Visual
	visual.attach(&"handslot.r", in_hand)
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 3
