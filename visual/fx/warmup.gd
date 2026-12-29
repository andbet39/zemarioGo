extends Node3D
## Mostra per un istante, minuscolo e dentro l'eroe, ogni effetto del combattimento. Così la scheda
## grafica lo prepara all'avvio e il primo colpo non fa singhiozzare il gioco.

const SCENES: Array[PackedScene] = [
	preload("res://visual/fx/slash.tscn"),
	preload("res://visual/fx/dust.tscn"),
	preload("res://visual/fx/sparks.tscn"),
	preload("res://visual/fx/glint.tscn"),
	preload("res://visual/fx/gather.tscn"),
	preload("res://visual/fx/orb_pop.tscn"),
	preload("res://visual/fx/stars.tscn"),
]


func _ready() -> void:
	scale = Vector3.ONE * 0.001
	for scene in SCENES:
		var effect: Node3D = scene.instantiate()
		for particles: CPUParticles3D in ([effect] + effect.get_children()).filter(func(n: Node) -> bool: return n is CPUParticles3D):
			particles.local_coords = true
		add_child(effect)
