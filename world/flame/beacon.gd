class_name Beacon
extends Node3D
## La grande lente in cima al faro. È oltre un vuoto che nessuno salta: la accende il lume.
## L'origine è dove si ferma il lume lanciato dal bordo, un po' prima della lente. Acceso una volta, resta acceso per sempre.

const FLAG := "faro/acceso"
const HINT_ARTHUR := "Solo il Mago può arrivarci: cambia personaggio in pausa, accanto al fuoco"
const HINT_LUME := "Lume: premi K (Y sul gamepad)"
const HINT_LUME_TOUCH := "Lume: tocca il tasto sopra il dardo"
const HINT_REACH := 11.7
## Quanto si guarda prima di tornare alla mappa, e quando il colosso apre un occhio.
const WATCH_SECONDS := 6.0
const WINK_AFTER := 2.6
const WINK_SECONDS := 1.5
const KINDLE_SECONDS := 2.2
const GLOW := 9.0
const RAY := 26.0
const GLASS := preload("res://world/scenery/materials/glass.tres")
const GLASS_DARK := 0.16
const GLASS_LIT := 1.5
const GATHER := preload("res://visual/fx/gather.tscn")

var _power := 0.0
var _burning := false
var _near := false
var _glass: ShaderMaterial

@onready var _flame: MeshInstance3D = $Lens/Flame
@onready var _halo: MeshInstance3D = $Lens/Halo
@onready var _light: OmniLight3D = $Lens/Light
@onready var _beam: LightBeam = $Lens/Beam
@onready var _rays: Array[SpotLight3D] = [$Lens/RayA, $Lens/RayB]
@onready var _sparks: CPUParticles3D = $Lens/Sparks


func _ready() -> void:
	add_to_group("ignitable")
	_glass = (GLASS as ShaderMaterial).duplicate()
	for mesh: MeshInstance3D in $Lens/Model.find_children("*_glass", "MeshInstance3D", true, false):
		mesh.material_override = _glass
	var shadows := not Backdrop.is_simple_renderer()
	_light.shadow_enabled = shadows
	for ray in _rays:
		ray.shadow_enabled = shadows
	if GameState.has_flag(FLAG):
		_burning = true
		_power = 1.0
		_sparks.emitting = true
	_show_power()


## Quanto brilla la lente: finché nessuno la accende è vetro scuro.
func glass_glow() -> float:
	return _glass.get_shader_parameter(&"strength")


func is_burning() -> bool:
	return _burning


func ignite() -> void:
	if _burning:
		return
	_burning = true
	GameState.set_flag(FLAG)
	RoomManager.hud.hide_hint()
	create_tween().tween_property(self, "_power", 1.0, KINDLE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_sparks.emitting = true
	var burst: Node3D = GATHER.instantiate()
	burst.position = _flame.position
	$Lens.add_child(burst)
	Sound.play(&"checkpoint", 0.0, 0.0)
	Sound.play(&"lume", 0.0, 0.0)
	Sound.music(&"ending", 2.0)
	SideCamera.shake_from(self, 0.12, 1.6)
	_celebrate()


## Il fascio attraversa il lago, il colosso apre un occhio, poi si torna alla mappa del regno.
func _celebrate() -> void:
	var hero := RoomManager.hero
	hero.control_enabled = false
	hero.set_invulnerable(WATCH_SECONDS * 2.0)
	RoomManager.camera.pull_back(33.0, 3.2, 3.5)
	await get_tree().create_timer(WINK_AFTER, false).timeout
	var backdrop := RoomManager.current_room.get_node_or_null("Backdrop") as Backdrop
	if backdrop != null:
		backdrop.wink(WINK_SECONDS)
	await get_tree().create_timer(WATCH_SECONDS - WINK_AFTER, false).timeout
	RoomManager.open_realm()


## Chi arriva sul bordo capisce chi serve, o che cosa premere.
func _physics_process(_delta: float) -> void:
	var hero := RoomManager.hero
	var near := not _burning and hero != null and GameState.has_flag("mago") and absf(hero.global_position.x - global_position.x) < HINT_REACH
	if near and not _near:
		RoomManager.hud.show_hint(TouchPad.words(HINT_LUME, HINT_LUME_TOUCH) if hero.character.id == "mago" else HINT_ARTHUR)
	_near = near


func _process(_delta: float) -> void:
	_show_power()


func _show_power() -> void:
	_glass.set_shader_parameter(&"strength", lerpf(GLASS_DARK, GLASS_LIT, _power))
	var on := _power > 0.01
	for part: Node3D in [_flame, _halo, _light, _beam, _rays[0], _rays[1]]:
		part.visible = on
	if not on:
		return
	_flame.scale = Vector3.ONE * maxf(_power, 0.05)
	_halo.scale = Vector3.ONE * maxf(_power, 0.05)
	_light.light_energy = GLOW * _power
	_beam.power = _power
	# Due fasci veri seguono le lame: quando passano sulla sala, le colonne gettano ombre che corrono.
	for i in 2:
		_rays[i].light_energy = RAY * _power
		var way := _beam.aim() * (1.0 if i == 0 else -1.0)
		_rays[i].look_at(_rays[i].global_position + way + Vector3.DOWN * LightBeam.TILT)
