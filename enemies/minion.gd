class_name Minion
extends Enemy
## Scheletro semplice: cammina avanti e indietro.

## Fa combaciare i passi dell'animazione con la velocità.
const WALK_ANIMATION_SPEED := 1.5

@export var speed := 2.5


func _think(_delta: float) -> void:
	patrol(speed)
	if velocity.x != 0.0:
		visual.set_base(&"Walking_A", WALK_ANIMATION_SPEED)
	else:
		visual.set_base(&"Idle_A")
