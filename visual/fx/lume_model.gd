extends Node3D
## Il lume: un cuore di luce dentro due cerchi che girano.


func _process(delta: float) -> void:
	$RingA.rotation += Vector3(1.9, 1.1, 0.0) * delta
	$RingB.rotation += Vector3(-1.2, 0.4, 1.7) * delta
