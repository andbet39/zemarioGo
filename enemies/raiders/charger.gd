class_name Charger
extends Enemy
## Orco sfondatore: raschia il piede e carica a testa bassa. In corsa, davanti, i colpi rimbalzano; spacca i massi.
## Lo si salta e lo si fa sbattere contro un muro: resta stordito e allora ogni colpo fa male.

const GLINT := preload("res://visual/fx/glint.tscn")
const SPARKS := preload("res://visual/fx/sparks.tscn")
const STARS := preload("res://visual/fx/stars.tscn")
const SCRAPE_SECONDS := 0.8
const CHARGE_SPEED := 11.0
const CHARGE_SECONDS := 1.6
const STUN_SECONDS := 2.0
const REST_SECONDS := 0.9
const DUST_SECONDS := 0.12
## A testa bassa è più facile da saltare.
const LOW_HEIGHT := 2.3
const LEAN := 0.42

enum State { GUARD, SCRAPE, CHARGE, STUNNED, REST }

@export var speed := 2.0
@export var sight := Vector2(10.0, 3.2)

var _state := State.GUARD
var _time := 0.0
var _dust_left := 0.0
var _stars: Node3D

@onready var _tall := body_height


## Vero finché è stordito.
func is_open() -> bool:
	return _state == State.STUNNED


func is_charging() -> bool:
	return _state == State.CHARGE


func take_hit(hit: Hit) -> Hit.Result:
	var from := signf(hit.source_x - global_position.x)
	if is_alive() and is_charging() and (hit.type == Hit.Type.STOMP or from == facing):
		var sparks: CPUParticles3D = SPARKS.instantiate()
		sparks.position = position + Vector3(facing * 1.1, 1.8, 0.6)
		sparks.direction.x *= facing
		get_parent().add_child(sparks)
		Sound.play(&"clang", -3.0)
		return Hit.Result.BLOCKED
	return super(hit)


func _think(delta: float) -> void:
	_time += delta
	velocity.x = 0.0
	match _state:
		State.GUARD:
			_guard()
		State.SCRAPE:
			# Pesta il piede sul posto.
			visual.set_base(&"Walking_A", 2.4)
			if _time >= SCRAPE_SECONDS:
				_go(State.CHARGE)
				visual.set_base(&"Running_A", 1.9)
		State.CHARGE:
			_charge(delta)
		State.STUNNED:
			visual.set_base(&"Idle_B")
			if _time >= STUN_SECONDS:
				_drop_stars()
				_go(State.REST)
		State.REST:
			visual.set_base(&"Idle_B")
			if _time >= REST_SECONDS:
				_go(State.GUARD)
	body_height = LOW_HEIGHT if is_charging() else _tall
	visual.rotation.x = move_toward(visual.rotation.x, LEAN if _state in [State.SCRAPE, State.CHARGE] else 0.0, 3.0 * delta)


func _go(state: State) -> void:
	_state = state
	_time = 0.0


## Aspetta al suo posto; appena vede qualcuno, lo punta.
func _guard() -> void:
	var hero := _hero()
	if hero != null and hero.is_alive():
		var away := hero.global_position - global_position
		if absf(away.x) < sight.x and absf(away.y) < sight.y:
			facing = 1 if away.x > 0.0 else -1
			_go(State.SCRAPE)
			Sound.play(&"orc_growl")
			var glint: Node3D = GLINT.instantiate()
			glint.position = Vector3(facing * 0.6, body_height + 0.3, 1.0)
			add_child(glint)
			return
	if absf(home_x - global_position.x) > 0.2 and not _is_blocked(1 if home_x > global_position.x else -1, speed):
		facing = 1 if home_x > global_position.x else -1
		velocity.x = facing * speed
		visual.set_base(&"Walking_A", 0.9)
	else:
		visual.set_base(&"Idle_B")


func _charge(delta: float) -> void:
	var step := Vector3(facing * (CHARGE_SPEED * delta + 0.1), 0.0, 0.0)
	var struck := KinematicCollision3D.new()
	if test_move(global_transform.translated(Vector3(0.0, 0.1, 0.0)), step, struck):
		var wall := struck.get_collider()
		if wall is BreakableRock:
			wall.take_hit(Hit.new(ceili(CHARGE_SPEED), Hit.Type.BLAST, global_position.x))
		else:
			_crash()
	elif _time >= CHARGE_SECONDS or _is_blocked(facing, CHARGE_SPEED):
		# Davanti c'è il vuoto, o la sua zona finisce: pianta i piedi.
		_go(State.REST)
	else:
		velocity.x = facing * CHARGE_SPEED
		_dust_left -= delta
		if _dust_left <= 0.0:
			_dust_left = DUST_SECONDS
			_leave(DUST, 0.2)


func _crash() -> void:
	_go(State.STUNNED)
	visual.play_action(&"Hit_B", 0.6)
	Sound.play(&"slam")
	SideCamera.shake_from(self, 0.35, 0.35)
	_leave(DUST, 1.2)
	_stars = STARS.instantiate()
	_stars.position.y = _tall + 0.4
	add_child(_stars)


func _drop_stars() -> void:
	if is_instance_valid(_stars):
		_stars.queue_free()


## Chi sta raschiando o caricando non si interrompe.
func _flinch() -> void:
	if _state not in [State.SCRAPE, State.CHARGE]:
		super()


func _die() -> void:
	_drop_stars()
	Sound.play(&"orc_growl", 2.0)
	super()
