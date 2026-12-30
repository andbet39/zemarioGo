class_name FallenBell
extends Node3D
## La campana caduta nella torre. Non chiama nessun livello: chi la suona, eroe, bomba o Campanaro, la fa solo
## rimbombare. Che cosa succede poi lo decide la torre. L'origine è a terra.

## Ha rimbombato, e se è stato chi gioca.
signal rung(by_hero: bool)

const MODEL := preload("res://assets/city/fallen_bell.glb")
const LIGHT_COLOR := Color("6ff5e6")
const REST_SECONDS := 0.5
const SIZE := Vector3(2.8, 2.6, 1.6)
const ENERGY := 1.6

## Vibra ancora: i colpi le passano accanto.
var humming := false

var _time := 100.0
## Da 0 a 1: il Campanaro sta per colpirla.
var _warning := 0.0
var _model: Node3D

@onready var _light := OmniLight3D.new()


func _ready() -> void:
	_model = MODEL.instantiate()
	add_child(_model)
	_light.position = Vector3(0.0, 1.8, 2.4)
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 9.0
	_light.light_volumetric_fog_energy = 0.0
	add_child(_light)
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	zone.target = self
	var box := BoxShape3D.new()
	box.size = SIZE
	var shape := CollisionShape3D.new()
	shape.shape = box
	# La campana sta dietro il piano di gioco, il bersaglio davanti: ci si passa e la si colpisce.
	shape.position = Vector3(0.0, SIZE.y / 2.0, -position.z)
	zone.add_child(shape)
	add_child(zone)


func take_hit(hit: Hit) -> Hit.Result:
	if hit.type in [Hit.Type.ENEMY, Hit.Type.STOMP] or humming or _time < REST_SECONDS:
		return Hit.Result.IGNORED
	toll()
	rung.emit(hit.type != Hit.Type.BLAST)
	return Hit.Result.HURT


## Il rimbombo, chiunque l'abbia colpita.
func toll() -> void:
	_time = 0.0
	_warning = 0.0
	Sound.play(&"bell_great", -2.0, 0.0)
	SideCamera.shake_from(self, 0.14, 0.4)


## Si accende mentre qualcuno sta per colpirla.
func warn(amount: float) -> void:
	_warning = amount


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.z = 0.07 * exp(-_time * 1.6) * sin(_time * 24.0)
	_light.light_energy = ENERGY + 7.0 * exp(-_time * 1.8) + _warning * (4.0 + 2.0 * sin(_warning * 40.0))
