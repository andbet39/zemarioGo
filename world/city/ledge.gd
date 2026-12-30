class_name Ledge
extends StaticBody3D
## Appoggio sottile: un'asse appesa, un impalcato, un relitto incagliato. L'origine è al centro della superficie.

const DEPTH := 2.4

@export var model: PackedScene
## Larghezza e spessore di un pezzo.
@export var size := Vector2(2.4, 0.15)
## Quanti pezzi, uno accanto all'altro.
@export var pieces := 1


func _ready() -> void:
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x * pieces, size.y, DEPTH)
	solid.shape = box
	solid.position.y = -size.y / 2.0
	add_child(solid)
	for i in pieces:
		var piece: Node3D = model.instantiate()
		piece.position.x = (i - (pieces - 1) / 2.0) * size.x
		add_child(piece)
