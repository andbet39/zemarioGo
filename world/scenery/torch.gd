class_name Torch
extends Node3D
## Torcia a muro con luce tremolante.

@export var energy := 3.2

var _time := randf() * 100.0

@onready var _light: OmniLight3D = $Light


func _process(delta: float) -> void:
	_time += delta
	var flicker := sin(_time * 9.0) * 0.08 + sin(_time * 23.0) * 0.05 + sin(_time * 3.1) * 0.08
	_light.light_energy = energy * (1.0 + flicker)
