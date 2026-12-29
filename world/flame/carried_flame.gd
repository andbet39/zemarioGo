class_name CarriedFlame
extends Node3D
## La fiamma che l'eroe porta con sé: lo segue sopra la spalla con un leggero ritardo e gli fa luce.
## Si spegne quando lui viene colpito o cade; il vento la spegne da fuori (WindZone).

signal lit
signal went_out

const ENERGY := 2.5
const REACH := 7.0
const SHOULDER := Vector3(-0.75, 2.35, 0.55)
const FOLLOW := 9.0
## Quanto si piega per ogni unità al secondo di corsa.
const LEAN := 0.075
## Quanto il vento trascina le scintille.
const SPARK_DRIFT := 16.0
## All'avvio resta accesa per poco, minuscola: la scheda grafica la prepara e la prima vera non fa scatti.
const WARM_SECONDS := 0.4
const WARM_POWER := 0.012

var is_lit := false
## Il vento che la piega adesso, con il segno del verso: WindZone lo ripete a ogni passo.
var wind := 0.0

var _power := 0.0
var _lean := 0.0
var _time := 0.0
var _warm := WARM_SECONDS
var _change: Tween

@onready var hero: Hero = get_parent()
@onready var _light: OmniLight3D = $Light
@onready var _flame: MeshInstance3D = $Flame
@onready var _halo: MeshInstance3D = $Halo
@onready var _sparks: GPUParticles3D = $Sparks
@onready var _smoke: CPUParticles3D = $Smoke
@onready var _spark_motion: ParticleProcessMaterial = _sparks.process_material


func _ready() -> void:
	top_level = true
	hero.hurt.connect(put_out)
	_light.omni_range = REACH
	# Nel browser ogni ombra ridisegna la scena: lì la fiamma illumina e basta.
	_light.shadow_enabled = not Backdrop.is_simple_renderer()
	_show_power()


func light() -> void:
	if is_lit:
		return
	is_lit = true
	_sparks.scale = Vector3.ONE
	_sparks.emitting = true
	Sound.play(&"flame_on", -4.0)
	_fade(1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lit.emit()


func put_out() -> void:
	if not is_lit:
		return
	is_lit = false
	_sparks.emitting = false
	Sound.play(&"flame_out", -2.0)
	# Un filo di fumo dove ardeva: si deve vedere che è successo.
	_smoke.gravity.x = wind * 7.0
	_smoke.restart()
	_fade(0.0, 0.25)
	went_out.emit()


## Ferma il cambio precedente: accendere e spegnere di seguito non deve lasciare la fiamma a metà.
func _fade(goal: float, seconds: float) -> PropertyTweener:
	if _change != null:
		_change.kill()
	_change = create_tween()
	return _change.tween_property(self, "_power", goal, seconds)


func _process(delta: float) -> void:
	_time += delta
	_warm_up(delta)
	var bob := Vector3(sin(_time * 1.7) * 0.06, sin(_time * 2.6) * 0.09, 0.0)
	var goal := hero.get_global_transform_interpolated().origin + Vector3(SHOULDER.x * hero.facing, SHOULDER.y, SHOULDER.z) + bob
	if global_position.distance_to(goal) > 8.0:
		global_position = goal
	var before := global_position
	global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	var speed := (global_position.x - before.x) / maxf(delta, 0.001)
	_lean = lerpf(_lean, clampf(-speed * LEAN + wind * 1.1, -1.25, 1.25), 1.0 - exp(-8.0 * delta))
	_spark_motion.gravity.x = wind * SPARK_DRIFT
	wind = move_toward(wind, 0.0, delta * 2.0)
	_show_power()


func _warm_up(delta: float) -> void:
	if _warm <= 0.0:
		return
	_warm -= delta
	if not is_lit:
		_sparks.scale = Vector3.ONE * 0.001
		_sparks.emitting = _warm > 0.0
		_smoke.scale = Vector3.ONE * (0.001 if _warm > 0.0 else 1.0)
		if not _smoke.emitting and _warm > 0.0:
			_smoke.restart()


func _show_power() -> void:
	var power := maxf(_power, WARM_POWER) if _warm > 0.0 else _power
	var flicker := 1.0 + sin(_time * 9.0) * 0.05 + sin(_time * 23.0) * 0.035 + sin(_time * 3.1) * 0.06
	_light.light_energy = ENERGY * power * flicker
	_light.visible = power > 0.01
	_flame.visible = power > 0.01
	_halo.visible = power > 0.01
	_flame.scale = Vector3.ONE * maxf(power, 0.01) * lerpf(1.0, flicker, 0.6)
	_halo.scale = Vector3.ONE * maxf(power, 0.01) * flicker
	_flame.set_instance_shader_parameter(&"lean", _lean)
