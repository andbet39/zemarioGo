extends CPUParticles3D
## Sbuffo di particelle, con eventuali figli, che parte da solo e sparisce quando ha finito.


func _ready() -> void:
	emitting = true
	for child in get_children():
		(child as CPUParticles3D).emitting = true
	finished.connect(queue_free)
