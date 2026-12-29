extends Node3D
## Una finestra del vecchio mondo: finché c'era il sole ne entrava la luce, di notte entra la luna.

const MOON := Color(0.42, 0.58, 1.0)
const MOON_ENERGY := 0.7

@onready var _pool: SpotLight3D = $Pool


func _ready() -> void:
	if Backdrop.is_night():
		_pool.light_color = MOON
		_pool.light_energy *= MOON_ENERGY
