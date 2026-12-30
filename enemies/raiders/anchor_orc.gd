class_name AnchorOrc
extends Enemy
## Orco dell'ancora: colpi lenti e larghi. Schianta l'ancora, un'onda corre sul pavimento e lui resta incastrato:
## si salta l'onda e lo si colpisce mentre tira.

const WAVE := preload("res://enemies/shockwave.tscn")
const GLINT := preload("res://visual/fx/glint.tscn")
const REACH := 5.0
## Il punto della clip in cui l'ancora tocca terra.
const IMPACT := 0.6
const RAISE_SECONDS := 1.0
const STUCK_SECONDS := 1.5
const PULL_SECONDS := 0.45
const REST_SECONDS := 0.9
const STRIKE_X := 2.5
const STRIKE_SECONDS := 0.1
const STRIKE_DAMAGE := 2
const WAVE_SPEED := 8.0

enum State { GUARD, RAISE, STUCK, PULL, REST }

@export var speed := 1.7
@export var sight := Vector2(9.0, 3.2)

var _state := State.GUARD
var _time := 0.0

@onready var _body: RaiderVisual = $Visual
@onready var _anchor_box: Hitbox = $AnchorBox


## Vero finché l'ancora è incastrata: è il momento buono.
func is_open() -> bool:
	return _state == State.STUCK


func _think(delta: float) -> void:
	_time += delta
	velocity.x = 0.0
	match _state:
		State.GUARD:
			_guard()
		State.RAISE:
			if _time >= RAISE_SECONDS:
				_slam()
		State.STUCK:
			if _time >= STUCK_SECONDS:
				_go(State.PULL)
				_body.resume((1.0 - IMPACT) / PULL_SECONDS)
		State.PULL:
			if _time >= PULL_SECONDS:
				_go(State.REST)
		State.REST:
			if _time >= REST_SECONDS:
				_go(State.GUARD)
	if velocity.x != 0.0:
		visual.set_base(&"Walking_A", 0.8)
	else:
		visual.set_base(&"Idle_B")


func _go(state: State) -> void:
	_state = state
	_time = 0.0


## Va incontro a chi vede, e se non vede nessuno torna al suo posto.
func _guard() -> void:
	var hero := _hero()
	var goal := home_x
	if hero != null and hero.is_alive():
		var away := hero.global_position - global_position
		if absf(away.x) < sight.x and absf(away.y) < sight.y:
			goal = hero.global_position.x
			if absf(away.x) <= REACH:
				facing = 1 if away.x > 0.0 else -1
				_raise()
				return
	if absf(goal - global_position.x) > 0.2:
		facing = 1 if goal > global_position.x else -1
		if not _is_blocked(facing, speed):
			velocity.x = facing * speed


func _raise() -> void:
	_go(State.RAISE)
	visual.play_action(&"Attack_Warrior", RAISE_SECONDS / IMPACT, true)
	Sound.play(&"orc_growl", -3.0)
	var glint: Node3D = GLINT.instantiate()
	glint.position = Vector3(-facing * 0.9, body_height + 1.0, 1.0)
	add_child(glint)


func _slam() -> void:
	_go(State.STUCK)
	_body.hold()
	Sound.play(&"slam")
	SideCamera.shake_from(self, 0.32, 0.35)
	_anchor_box.position.x = STRIKE_X * facing
	_anchor_box.activate(STRIKE_DAMAGE, Hit.Type.ENEMY, STRIKE_SECONDS)
	var wave: Shockwave = WAVE.instantiate()
	wave.direction = facing
	wave.speed = WAVE_SPEED
	wave.position = position + Vector3((STRIKE_X + 0.4) * facing, 0.05, 0.0)
	get_parent().add_child(wave)


## Mentre carica non si interrompe; incastrato, sussulta senza lasciare l'ancora.
func _flinch() -> void:
	if _state in [State.GUARD, State.REST]:
		super()


func _die() -> void:
	_anchor_box.deactivate()
	Sound.play(&"orc_growl", 2.0)
	super()
