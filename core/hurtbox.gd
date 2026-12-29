class_name Hurtbox
extends Area3D
## La zona in cui si può essere colpiti. Passa i colpi a `target`, che ha take_hit(hit).

@export var target: Node


func _init() -> void:
	# Il livello di collisione si imposta nella scena: assegnarlo qui lo cancellerebbe.
	monitoring = false


func receive(hit: Hit) -> Hit.Result:
	return target.take_hit(hit)
