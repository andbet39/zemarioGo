class_name WaterBell
extends Node3D
## Campana d'acqua: colpita con qualunque arma suona la sua nota e porta l'acqua di tutta la città al suo livello.
## L'origine è il perno a cui è appesa.

## Ha suonato la sua nota, anche se l'acqua era già lì.
signal rung(level: int)

const RED := "citta/rossa"
const NOTES: Array[StringName] = [&"bell_gold", &"bell_azure", &"bell_red"]
const MODELS: Array[PackedScene] = [
	preload("res://assets/city/bell_gold.glb"),
	preload("res://assets/city/bell_azure.glb"),
	preload("res://assets/city/bell_red.glb"),
]
const GAG := preload("res://assets/city/gag.glb")
const REST_SECONDS := 0.5
const SWING := 0.42
const GAGGED_SWING := 0.08
const ENERGY := 1.3

## Il livello che chiama: 0 alta, 1 media, 2 bassa.
@export_range(0, 2) var level := 0
## Se c'è, i goblin l'hanno imbavagliata: finché manca questo progresso non suona.
@export var gagged_until := ""

var _swing := 0.0
var _time := 100.0
var _model: Node3D
var _gag: Node3D

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_model = MODELS[level].instantiate()
	add_child(_model)
	_light.light_color = Water.COLORS[level]
	# La campana pende dietro il piano di gioco: il bersaglio sta davanti, dove arrivano i colpi.
	$Zone.position.z = -position.z
	if is_gagged():
		_gag = GAG.instantiate()
		_gag.name = "Gag"
		add_child(_gag)
		GameState.flag_set.connect(_on_flag)
	_glow(0.0)


func is_gagged() -> bool:
	return gagged_until != "" and not GameState.has_flag(gagged_until)


func take_hit(hit: Hit) -> Hit.Result:
	# Se le bombe la suonassero, un goblin potrebbe sommergere chi gioca.
	if hit.type in [Hit.Type.ENEMY, Hit.Type.BLAST] or _time < REST_SECONDS:
		return Hit.Result.IGNORED
	_time = 0.0
	_swing = signf(global_position.x - hit.source_x) * (GAGGED_SWING if is_gagged() else SWING)
	if is_gagged():
		Sound.play(&"bell_dull", -3.0)
		return Hit.Result.BLOCKED
	Sound.play(NOTES[level], 0.0, 0.0)
	SideCamera.shake_from(self, 0.08, 0.2)
	if level == Water.HEIGHTS.size() - 1:
		GameState.set_flag(RED)
	if Water.here() != null:
		Water.here().ring(level)
	rung.emit(level)
	return Hit.Result.HURT


func _on_flag(_id: String) -> void:
	if _gag != null and not is_gagged():
		_gag.free()
		_gag = null


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.z = _swing * exp(-_time * 0.8) * sin(_time * 5.2)
	if _gag != null:
		_gag.rotation.z = _model.rotation.z
	_glow(0.0 if is_gagged() else 5.0 * exp(-_time * 2.0))


func _glow(more: float) -> void:
	_light.light_energy = (0.3 if is_gagged() else ENERGY) + more
