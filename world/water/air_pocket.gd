class_name AirPocket
extends Node3D
## Sacca d'aria: qui l'acqua non entra, a nessun livello. L'origine è in basso al centro.

const GROUP := &"air_pocket"

@export var size := Vector2(6, 4)


func _ready() -> void:
	add_to_group(GROUP)


func holds(at: Vector3) -> bool:
	var away := at - global_position
	return absf(away.x) <= size.x / 2.0 and away.y >= -0.2 and away.y <= size.y
