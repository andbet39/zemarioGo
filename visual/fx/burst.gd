extends CPUParticles3D
## Sbuffo di particelle che parte da solo e sparisce quando ha finito.


func _ready() -> void:
	emitting = true
	finished.connect(queue_free)
