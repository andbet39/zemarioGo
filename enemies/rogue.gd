class_name Rogue
extends Enemy
## Scheletro predone: corre avanti e indietro; quando vede l'eroe si accuccia e gli balza addosso.

const BLADE := preload("res://KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Blade.gltf")
const GLINT := preload("res://visual/fx/glint.tscn")
const RIGHT_HAND := &"handslot.r"
const CROUCH_SECONDS := 0.45
const REST_SECONDS := 0.85
const LEAP_SPEED := 15.0
const LEAP_SECONDS := 2.0 * LEAP_SPEED / GRAVITY
const LEAP_MIN := 2.0
const LEAP_MAX := 6.0

enum State { PROWL, CROUCH, LEAP, REST }

@export var speed := 4.0
@export var sight := Vector2(6.5, 3.0)

var _state := State.PROWL
var _time := 0.0


func _ready() -> void:
	super()
	visual.attach(RIGHT_HAND, BLADE)


func _think(delta: float) -> void:
	_time += delta
	match _state:
		State.PROWL:
			patrol(speed)
			visual.set_base(&"Running_A" if velocity.x != 0.0 else &"Idle_A", 0.9)
			if is_on_floor() and _can_leap():
				_go(State.CROUCH)
				visual.play_action(&"PickUp", CROUCH_SECONDS)
				var glint: Node3D = GLINT.instantiate()
				glint.position = Vector3(facing * 0.5, 1.5, 1.0)
				add_child(glint)
				Sound.play(&"charge", -5.0)
		State.CROUCH:
			velocity.x = 0.0
			visual.set_base(&"Idle_A")
			if _time >= CROUCH_SECONDS:
				var reach := _reach()
				if _lands(reach):
					velocity = Vector3(reach / LEAP_SECONDS, LEAP_SPEED, 0.0)
					_go(State.LEAP)
					visual.set_base(&"Jump_Idle")
					visual.play_action(&"Attack_Sword", 0.45, true)
					Sound.play(&"leap")
				else:
					_go(State.REST)
		State.LEAP:
			if _time > 0.1 and is_on_floor():
				_go(State.REST)
				visual.play_action(&"Jump_Land", 0.3)
				_leave(DUST, 0.1)
		State.REST:
			velocity.x = 0.0
			visual.set_base(&"Idle_A")
			if _time >= REST_SECONDS:
				_go(State.PROWL)


func _go(state: State) -> void:
	_state = state
	_time = 0.0


## Vede l'eroe davanti o vicino e sa di atterrare sul terreno.
func _can_leap() -> bool:
	var hero := _hero()
	if hero == null or not hero.is_alive():
		return false
	var offset := hero.global_position - global_position
	if absf(offset.x) > sight.x or absf(offset.y) > sight.y:
		return false
	facing = 1 if offset.x > 0.0 else -1
	return _lands(_reach())


## Quanto saltare per cadere sull'eroe.
func _reach() -> float:
	var hero := _hero()
	return facing * clampf(absf(hero.global_position.x - global_position.x) if hero != null else 0.0, LEAP_MIN, LEAP_MAX)


func _lands(reach: float) -> bool:
	if zone_half_width > 0.0 and absf(global_position.x + reach - home_x) > zone_half_width:
		return false
	var from := global_position + Vector3(reach, 0.5, 0.0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
