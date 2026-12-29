class_name Backdrop
extends Node3D
## Cielo, sole, lago e colosso. Il sole è fermo da cent'anni: solo il finale lo fa tramontare.

const NIGHT_SUN := 0.55
const MOONLIGHT := Color(0.46, 0.58, 1.0)
const NIGHT_FILL := Color(0.4, 0.5, 1.0)
const NIGHT_FOG := Color(0.07, 0.09, 0.26)
## Nel browser non c'è la nebbia che si accende al sole: la imita quella semplice, più densa e calda.
const WEB_FOG := Color(0.62, 0.25, 0.34)
const WEB_FOG_DENSITY := 0.0095
const NIGHT_AMBIENT := Color(0.24, 0.3, 0.7)

## Da 0 (tramonto) a 1 (notte).
var night := 0.0:
	set(value):
		night = value
		_apply()

var _day := {}

@onready var _sun: DirectionalLight3D = $Sun
@onready var _fill: DirectionalLight3D = $Fill
@onready var _world: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	if is_simple_renderer():
		_world.environment = _world.environment.duplicate()
		_world.environment.volumetric_fog_enabled = false
		_world.environment.fog_light_color = WEB_FOG
		_world.environment.fog_density = WEB_FOG_DENSITY


## Vero nel browser, dove Godot usa un motore grafico più semplice.
static func is_simple_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _exit_tree() -> void:
	if night > 0.0:
		RenderingServer.global_shader_parameter_set(&"dusk_night", 0.0)


## Il colosso abbassa la testa e chiude gli occhi, lui e il suo riflesso.
func put_colossus_to_sleep(seconds: float) -> void:
	for giant: Colossus in find_children("*", "Colossus", true, false):
		create_tween().tween_property(giant, "sleep", 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _apply() -> void:
	if _day.is_empty():
		_world.environment = _world.environment.duplicate()
		var air := _world.environment
		# Il cielo cambia a ogni fotogramma: i riflessi devono seguirlo senza ricalcoli lunghi.
		air.sky = air.sky.duplicate()
		air.sky.radiance_size = Sky.RADIANCE_SIZE_256
		air.sky.process_mode = Sky.PROCESS_MODE_REALTIME
		_day = {
			"sun": _sun.light_energy, "sun_color": _sun.light_color, "fill": _fill.light_energy, "fill_color": _fill.light_color,
			"fog": air.fog_light_color, "ambient": air.ambient_light_color, "haze": _sun.light_volumetric_fog_energy,
		}
	RenderingServer.global_shader_parameter_set(&"dusk_night", night)
	# Il sole si spegne mentre passa l'orizzonte, poi la stessa luce torna azzurra: è la luna.
	var gone := smoothstep(0.1, 0.6, night)
	var moon := smoothstep(0.6, 1.0, night)
	_sun.light_energy = _day.sun * (1.0 - gone) + NIGHT_SUN * moon
	_sun.light_color = _day.sun_color.lerp(MOONLIGHT, smoothstep(0.55, 0.65, night))
	_sun.light_volumetric_fog_energy = _day.haze * (1.0 - gone)
	_fill.light_energy = _day.fill
	_fill.light_color = _day.fill_color.lerp(NIGHT_FILL, night)
	_world.environment.fog_light_color = _day.fog.lerp(NIGHT_FOG, night)
	_world.environment.ambient_light_color = _day.ambient.lerp(NIGHT_AMBIENT, night)
