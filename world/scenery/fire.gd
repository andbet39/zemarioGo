class_name Fire
extends Node3D
## Fuoco con luce tremolante: torce, bracieri, candele.

@export var energy := 3.2
@export var reach := 9.0
## Senza fiamma resta solo la luce: per le candele, che la fiamma l'hanno già nel modello.
@export var flame := true

var _time := randf() * 100.0

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_light.omni_range = reach
	$Flame.visible = flame
	$Flame.emitting = flame


## Accende o spegne dopo l'avvio.
func set_lit(on: bool, p_energy: float) -> void:
	energy = p_energy if on else 0.0
	$Flame.visible = on and flame
	$Flame.emitting = on and flame


func _process(delta: float) -> void:
	_time += delta
	var flicker := sin(_time * 9.0) * 0.08 + sin(_time * 23.0) * 0.05 + sin(_time * 3.1) * 0.08
	_light.light_energy = energy * (1.0 + flicker)
