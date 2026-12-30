class_name Anemone
extends Node3D
## Anemone che lancia in alto chi gli sale sopra, ma solo con i piedi nell'acqua e la corolla fuori: ogni livello ne
## sveglia una fila diversa. All'asciutto si affloscia. L'origine è alla base.

const BODY := preload("res://assets/city/anemone_body.glb")
const CROWN := preload("res://assets/city/anemone_crown.glb")
## Quanta acqua vuole sopra la base: di meno è all'asciutto, di più è sommerso.
const LEAST := 0.1
const MOST := 1.0
const CROWN_HEIGHT := 0.95
## Alta abbastanza da prendere al volo anche chi cade più forte.
const ZONE := Vector3(2.0, 1.2, 2.0)
## Quanto resta giù dopo un lancio.
const REST_SECONDS := 0.2
const LIGHT := Color(0.45, 1.0, 0.92)

@export var height := 8.0

var _crown: Node3D
var _glow: OmniLight3D
var _zone: Area3D
var _open := 0.0
var _rest := 0.0
var _squash := 0.0
var _time := randf() * TAU


func _ready() -> void:
	add_child(BODY.instantiate())
	_crown = CROWN.instantiate()
	_crown.position.y = CROWN_HEIGHT
	add_child(_crown)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.0, 1.9, 0.9)
	_glow.light_color = LIGHT
	_glow.omni_range = 4.5
	_glow.light_volumetric_fog_energy = 0.0
	add_child(_glow)
	_zone = Area3D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 2
	_zone.monitorable = false
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ZONE
	solid.shape = box
	solid.position.y = CROWN_HEIGHT + 0.35
	_zone.add_child(solid)
	add_child(_zone)
	_open = 1.0 if is_awake() else 0.0
	_pose()


func is_awake() -> bool:
	if Water.here() == null:
		return false
	var wet := Water.here().depth(global_position)
	return wet >= LEAST and wet <= MOST


func _physics_process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0 or not is_awake():
		return
	for body in _zone.get_overlapping_bodies():
		var hero := body as Hero
		if hero != null and hero.is_alive() and hero.velocity.y <= 0.0:
			_rest = REST_SECONDS
			_squash = 1.0
			hero.toss(height)
			Sound.play(&"bubbles", -2.0)
			Sound.play(&"jump", -5.0)


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if is_awake() else 0.0, delta * 1.6)
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	_pose()


## Sveglio è largo e respira; addormentato è un mucchietto chiuso.
func _pose() -> void:
	var breath := 0.05 * sin(_time * 1.7) * _open
	var wide := lerpf(0.55, 1.0, _open) + breath + 0.25 * _squash
	_crown.scale = Vector3(wide, maxf(lerpf(0.35, 1.15, _open) - breath - 0.8 * _squash, 0.15), wide)
	_glow.light_energy = 1.9 * _open + 2.5 * _squash
