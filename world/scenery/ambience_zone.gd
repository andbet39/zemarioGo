class_name AmbienceZone
extends Area3D
## Quando l'eroe entra, l'aria cambia: luce ambiente, nebbia e luce di riempimento.
## All'uscita tornano i valori di prima.

## Nel browser: quanta della nebbia calda di fuori resta al chiuso.
const INDOOR_FOG := 0.12

@export var ambient_color := Color(0.2, 0.22, 0.46)
@export var ambient_energy := 0.5
@export var haze_density := 0.02
@export var fill_energy := 0.2
@export var seconds := 0.8
@export var world_environment: WorldEnvironment
@export var fill: DirectionalLight3D
## Dentro non deve accendere la nebbia: arriverebbe da sopra il tetto.
@export var sun: DirectionalLight3D

var _outside: Dictionary
var _outside_fill: float
var _outside_haze: float
var _tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	# Una copia, per non modificare la risorsa condivisa con le altre stanze.
	world_environment.environment = world_environment.environment.duplicate()
	var environment := world_environment.environment
	for property in ["ambient_light_color", "ambient_light_energy", _haze()]:
		_outside[property] = environment.get(property)
	_outside_fill = fill.light_energy
	_outside_haze = sun.light_volumetric_fog_energy
	body_entered.connect(func(_body: Node3D) -> void: _go({
		"ambient_light_color": ambient_color,
		"ambient_light_energy": ambient_energy,
		_haze(): INDOOR_FOG if Backdrop.is_simple_renderer() else haze_density,
	}, fill_energy, 0.0))
	body_exited.connect(func(_body: Node3D) -> void: _go(_outside, _outside_fill, _outside_haze))


## La nebbia che questo motore grafico sa fare.
func _haze() -> String:
	return "fog_light_energy" if Backdrop.is_simple_renderer() else "volumetric_fog_density"


func _go(air: Dictionary, fill_value: float, sun_haze: float) -> void:
	if not is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for property: String in air:
		_tween.tween_property(world_environment.environment, property, air[property], seconds)
	_tween.tween_property(fill, "light_energy", fill_value, seconds)
	_tween.tween_property(sun, "light_volumetric_fog_energy", sun_haze, seconds)
