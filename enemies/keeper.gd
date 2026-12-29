class_name Keeper
extends Enemy
## Il guardiano del faro. Compare in uno dei suoi posti, lancia braci e poi si inginocchia a riaccendere
## il suo lume: solo allora lo si può colpire. A vita finita non muore: si arrende.

signal appeared(post: float)
signal yielded

enum State { ASLEEP, GONE, STANDING, KNEELING, YIELDED }

const STAFF := preload("res://KayKit_Adventurers_2.0_FREE/Assets/gltf/staff.gltf")
const ORB := preload("res://enemies/soul_orb.tscn")
const POP := preload("res://visual/fx/orb_pop.tscn")
const SPARKS := preload("res://visual/fx/sparks.tscn")
const RIGHT_HAND := &"handslot.r"

## Quanto ci mette il lume a volare al posto nuovo: chi guarda sa dove comparirà.
const GONE_SECONDS := 0.6
const WAKE_SECONDS := 1.1
const FIRST_EMBER := 0.55
const NEXT_EMBER := 0.7
## Dal gesto alla brace.
const WINDUP := 0.22
const THROW_SECONDS := 0.62
const REST_SECONDS := 0.5
const OPEN_SECONDS := 2.5
## Quanta vita può costargli una sola apertura.
const OPENING_COST := 3
const PHASE_TWO := 4
const ORB_SPEED := 7.0
const MOUTH := Vector3(0.9, 1.5, 0.0)
## In ginocchio il modello scende di quanto si piegano le gambe.
const KNEEL_DROP := 0.22
## Non compare addosso a chi gioca.
const NEAR := 3.0

## Dove può comparire.
@export var posts: Array[float] = []
## Si leva nella seconda fase.
@export var wind: WindZone

var phase := 1

var _state := State.ASLEEP
var _time := 0.0
var _thrown := 0
var _wound_up := false
var _post := 0.0
## Sotto questa vita l'apertura finisce.
var _floor := 0
var _ward_power := 0.0
var _ward_flash := 0.0
var _clock := 0.0

@onready var _lamp: Node3D = $Lamp
@onready var _lamp_light: OmniLight3D = $Lamp/Light
@onready var _ward: MeshInstance3D = $Ward
@onready var _shade: CPUParticles3D = $Shade


func _ready() -> void:
	super()
	visual.attach(RIGHT_HAND, STAFF)
	_post = position.x
	_lamp.top_level = true
	_lamp.global_position = _lamp_goal()
	_lamp_light.shadow_enabled = not Backdrop.is_simple_renderer()
	_kneel_down()
	_set_wind(false)


func is_open() -> bool:
	return _state == State.KNEELING


func is_standing() -> bool:
	return _state == State.STANDING


## Si accorge di chi è entrato.
func wake() -> void:
	if _state != State.ASLEEP:
		return
	_stand_up()
	# Prima di cominciare si guarda intorno.
	_time = -WAKE_SECONDS
	Sound.play(&"lume", -2.0, 0.0)


func take_hit(hit: Hit) -> Hit.Result:
	if not is_alive() or _state in [State.ASLEEP, State.GONE]:
		return Hit.Result.IGNORED
	if _state != State.KNEELING:
		_parry(hit)
		return Hit.Result.BLOCKED
	var result := super(Hit.new(mini(hit.damage, health.points - _floor), hit.type, hit.source_x))
	if not is_alive():
		return result
	if phase == 1 and health.points <= PHASE_TWO:
		phase = 2
		_set_wind(true)
		SideCamera.shake_from(self, 0.2, 0.5)
	if health.points <= _floor:
		_vanish()
	return result


func _parry(hit: Hit) -> void:
	_ward_flash = 1.0
	var side := signf(hit.source_x - global_position.x)
	var sparks: CPUParticles3D = SPARKS.instantiate()
	sparks.position = position + (Vector3(0.0, body_height, 0.4) if hit.type == Hit.Type.STOMP else Vector3(side * 0.9, 1.2, 0.5))
	sparks.direction.x *= side
	get_parent().add_child(sparks)
	Sound.play(&"clang", -5.0)


func _think(delta: float) -> void:
	velocity.x = 0.0
	_time += delta
	match _state:
		State.GONE:
			if _time >= GONE_SECONDS:
				_appear()
		State.STANDING:
			_look_at_hero()
			_cast()
		State.KNEELING:
			if _time >= OPEN_SECONDS:
				_vanish()


func _look_at_hero() -> void:
	var hero := _hero()
	if hero != null and absf(hero.global_position.x - global_position.x) > 0.3:
		facing = 1 if hero.global_position.x > global_position.x else -1


func _cast() -> void:
	var next := FIRST_EMBER + NEXT_EMBER * _thrown
	if _thrown < phase + 1:
		if not _wound_up and _time >= next - WINDUP:
			_wound_up = true
			visual.play_action(&"Attack_Dart", THROW_SECONDS, true)
			Sound.play(&"charge", -8.0)
		if _time >= next:
			_wound_up = false
			_thrown += 1
			_throw_ember()
	elif _time >= next - NEXT_EMBER + REST_SECONDS:
		_state = State.KNEELING
		_time = 0.0
		_floor = maxi(health.points - OPENING_COST, 0)
		_kneel_down()
		Sound.play(&"flame_out", -4.0)


func _throw_ember() -> void:
	var hero := _hero()
	if hero == null or not hero.is_alive():
		return
	var orb: SoulOrb = ORB.instantiate()
	orb.position = position + Vector3(MOUTH.x * facing, MOUTH.y, 0.0)
	var way := hero.global_position + Vector3(0.0, 1.1, 0.0) - global_position - Vector3(MOUTH.x * facing, MOUTH.y, 0.0)
	way.z = 0.0
	orb.velocity = way.normalized() * ORB_SPEED
	get_parent().add_child(orb)
	Sound.play(&"orb")


## Svanisce, e il suo lume vola dove ricomparirà.
func _vanish() -> void:
	_burst(position)
	Sound.play(&"orb_pop", -4.0)
	_state = State.GONE
	_time = 0.0
	visual.stop_action()
	visual.visible = false
	_shade.emitting = false
	_post = _next_post()
	position.x = _post
	reset_physics_interpolation()


func _next_post() -> float:
	var others := posts.filter(func(x: float) -> bool: return absf(x - _post) > 0.1)
	if others.is_empty():
		return _post
	var hero := _hero()
	var clear := others.filter(func(x: float) -> bool: return hero == null or absf(hero.global_position.x - x) > NEAR)
	return (others if clear.is_empty() else clear).pick_random()


func _appear() -> void:
	_burst(position)
	_stand_up()
	appeared.emit(_post)


func _stand_up() -> void:
	_state = State.STANDING
	_time = 0.0
	_thrown = 0
	_wound_up = false
	_shade.emitting = true
	_look_at_hero()
	visual.visible = true
	visual.position.y = 0.0
	visual.set_base(&"Idle_B")


func _kneel_down() -> void:
	visual.set_base(&"Kneel")
	create_tween().tween_property(visual, "position:y", -KNEEL_DROP, 0.12)


func _burst(at: Vector3) -> void:
	var burst: Node3D = POP.instantiate()
	burst.position = at + Vector3(0.0, 1.1, 0.4)
	get_parent().add_child(burst)


func _set_wind(on: bool) -> void:
	if wind != null:
		wind.visible = on
		wind.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## In ginocchio non fa male a toccarlo; quando non c'è, non si tocca affatto.
func _touch_hero() -> void:
	if _state not in [State.STANDING, State.KNEELING]:
		return
	var usual := contact_damage
	contact_damage = usual if _state == State.STANDING else 0
	super()
	contact_damage = usual


## Non muore: l'ombra lo lascia e resta un vecchio stanco, in ginocchio accanto al suo lume.
func _die() -> void:
	_state = State.YIELDED
	_corpse_left = INF
	_shade.emitting = false
	_set_wind(false)
	visual.stop_action()
	_kneel_down()
	for node in get_parent().get_children():
		if node is SoulOrb:
			(node as SoulOrb).take_hit(null)
	RoomManager.slow_motion(0.25, 0.9)
	Sound.play(&"reveal", 0.0, 0.0)
	yielded.emit()


## Dove deve stare il lume: alto mentre combatte, a terra quando si spegne.
func _lamp_goal() -> Vector3:
	if _state in [State.STANDING, State.GONE]:
		return global_position + Vector3(-0.9 * facing, 2.9 + sin(_clock * 1.8) * 0.12, 0.3)
	return global_position + Vector3(1.0 * facing, 0.55, 0.5)


func _process(delta: float) -> void:
	_clock += delta
	_lamp.global_position = _lamp.global_position.lerp(_lamp_goal(), 1.0 - exp(-7.0 * delta))
	var flicker := 1.0 + sin(_clock * 7.0) * 0.06
	var goal := 3.8
	if _state == State.KNEELING:
		# Quasi spento, tossisce.
		flicker = 0.45 + 0.4 * absf(sin(_clock * 11.0) * sin(_clock * 4.3))
		goal = 1.8
	elif _state in [State.ASLEEP, State.YIELDED]:
		goal = 2.6
	_lamp_light.light_energy = lerpf(_lamp_light.light_energy, goal * flicker, 1.0 - exp(-10.0 * delta))
	_lamp.scale = Vector3.ONE * lerpf(_lamp.scale.x, 0.55 * flicker if _state == State.KNEELING else 0.9, 1.0 - exp(-10.0 * delta))
	_ward_power = move_toward(_ward_power, 1.0 if _state == State.STANDING else 0.0, delta * 5.0)
	_ward_flash = move_toward(_ward_flash, 0.0, delta * 4.0)
	_ward.visible = _ward_power > 0.01 or _clock < 0.5
	_ward.set_instance_shader_parameter(&"power", _ward_power)
	_ward.set_instance_shader_parameter(&"hit", _ward_flash)
