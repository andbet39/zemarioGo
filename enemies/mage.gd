class_name Mage
extends Enemy
## Scheletro mago: resta al suo posto, carica una brace sul bastone e la lancia verso l'eroe.
## La brace si può schivare, saltare o spegnere con la spada.

const STAFF := preload("res://KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Staff.gltf")
const ORB := preload("res://enemies/soul_orb.tscn")
const EMBER := preload("res://assets/world/soul_orb.glb")
const RIGHT_HAND := &"handslot.r"
const CAST_SECONDS := 1.0
const RELEASE_SECONDS := 0.75
const MOUTH := Vector3(0.8, 1.7, 0.0)

@export var sight := Vector2(12.0, 7.0)
@export var orb_speed := 6.0
@export var pause_seconds := 1.5

var _cast_time := -1.0
var _pause_left := 0.0
var _ember: Node3D


func _ready() -> void:
	super()
	visual.attach(RIGHT_HAND, STAFF)


func is_casting() -> bool:
	return _cast_time >= 0.0


func _think(delta: float) -> void:
	velocity.x = 0.0
	visual.set_base(&"Idle_B")
	var hero := _hero()
	if is_casting():
		_cast(delta, hero)
		return
	_pause_left -= delta
	if hero == null or not hero.is_alive():
		return
	var offset := hero.global_position - global_position
	if absf(offset.x) > sight.x or absf(offset.y) > sight.y:
		return
	facing = 1 if offset.x > 0.0 else -1
	if _pause_left <= 0.0:
		_cast_time = 0.0
		visual.play_action(&"Throw", CAST_SECONDS, true)
		Sound.play(&"charge", -4.0)
		_ember = EMBER.instantiate()
		_ember.position = Vector3(MOUTH.x * facing, MOUTH.y + 0.7, 0.3)
		_ember.scale = Vector3.ONE * 0.1
		add_child(_ember)


func _cast(delta: float, hero: Hero) -> void:
	_cast_time += delta
	if _ember != null:
		_ember.scale = Vector3.ONE * clampf(_cast_time / RELEASE_SECONDS, 0.1, 1.0)
		if _cast_time >= RELEASE_SECONDS:
			_drop_ember()
			if hero != null:
				_fire(hero)
	if _cast_time >= CAST_SECONDS:
		_cast_time = -1.0
		_pause_left = pause_seconds


func _fire(hero: Hero) -> void:
	var orb: SoulOrb = ORB.instantiate()
	orb.position = position + Vector3(MOUTH.x * facing, MOUTH.y, 0.0)
	var way := hero.global_position + Vector3(0.0, 1.1, 0.0) - global_position - Vector3(MOUTH.x * facing, MOUTH.y, 0.0)
	way.z = 0.0
	orb.velocity = way.normalized() * orb_speed
	get_parent().add_child(orb)
	Sound.play(&"orb")


## Chi lo colpisce mentre carica gli fa perdere la brace.
func _flinch() -> void:
	super()
	_cast_time = -1.0
	_pause_left = pause_seconds * 0.5
	_drop_ember()


func _die() -> void:
	_drop_ember()
	super()


func _drop_ember() -> void:
	if _ember != null:
		_ember.queue_free()
		_ember = null
