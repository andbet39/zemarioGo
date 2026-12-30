class_name Ringer
extends Enemy
## Il Campanaro: orco enorme che combatte con il battaglio. Insegue, schianta, e ogni tanto suona la campana caduta:
## l'acqua invade la torre. I colpi gli rimbalzano, salvo un attimo dopo ogni schianto e quando la campana, suonata da
## altri accanto a lui, lo stordisce.

## Ha suonato: l'acqua sale. `last` è falso se sta per suonare ancora.
signal tolled(last: bool)
## Comincia a caricare il colpo sulla campana: mancano `seconds`.
signal tolling(seconds: float, last: bool)
signal phase_changed(phase: int)

enum State { ASLEEP, WAKE, STALK, RAISE, SLAMMED, RECOVER, TO_BELL, TOLL, WAIT, STUNNED, LEAP }

const WAVE := preload("res://enemies/shockwave.tscn")
const GLINT := preload("res://visual/fx/glint.tscn")
const SPARKS := preload("res://visual/fx/sparks.tscn")
const STARS := preload("res://visual/fx/stars.tscn")
const WAKE_SECONDS := 1.3
const REACH := 4.2
## Il punto della clip in cui il battaglio tocca terra.
const IMPACT := 0.6
const RAISE_SECONDS := 0.9
const EXPOSED_SECONDS := 0.45
const RECOVER_SECONDS := 0.75
## Anche se non raggiunge nessuno, dopo un po' schianta lo stesso: corre l'onda.
const STALK_SECONDS := 2.4
const TOLL_SECONDS := 1.2
## Quanto resta accanto alla campana dopo aver suonato: l'acqua sale, sta su e si ritira.
const FLOOD_SECONDS := 5.7
const PAUSE_SECONDS := 2.0
const STUN_SECONDS := 2.6
const STUN_COST := 4
const LEAP_SECONDS := 0.75
const PHASE_TWO := 12
const PHASE_THREE := 6
const SPEED: Array[float] = [3.2, 3.6, 4.0]
## Schianti fra una suonata e l'altra.
const SLAMS: Array[int] = [2, 2, 2]
const STRIKE_X := 2.6
const STRIKE_SECONDS := 0.1
const STRIKE_DAMAGE := 2
const WAVE_SPEED := 9.0
const BESIDE := 2.6

## Quanto può allontanarsi dalla campana.
@export var bell_x := 0.0
@export var room_half_width := 5.6

var phase := 1

var _state := State.ASLEEP
var _time := 0.0
var _slams := 0
var _tolls := 0
## Appena stordito sta in guardia: la campana non lo sorprende finché non ha schiantato di nuovo.
var _wary := false
## Sotto questa vita lo stordimento finisce.
var _floor := 0
var _stars: Node3D
var _leap_to := 0.0

@onready var _body: RaiderVisual = $Visual
@onready var _club: Hitbox = $ClubBox


func _ready() -> void:
	super()
	visual.set_base(&"Idle_B")


func is_awake() -> bool:
	return _state not in [State.ASLEEP, State.WAKE]


func is_stunned() -> bool:
	return _state == State.STUNNED and is_alive()


## L'attimo dopo lo schianto, con il battaglio a terra.
func is_exposed() -> bool:
	return _state == State.SLAMMED


## Sta suonando, o aspetta che l'acqua torni giù.
func is_ringing() -> bool:
	return _state in [State.TO_BELL, State.TOLL, State.WAIT]


func wake() -> void:
	if _state == State.ASLEEP:
		_go(State.WAKE)
		visual.play_action(&"Hit_B", WAKE_SECONDS)
		Sound.play(&"orc_growl", 2.0)
		SideCamera.shake_from(self, 0.25, 0.8)


## La campana gli rimbomba accanto. Non lo ferma se è appena successo o se è in aria.
func stun() -> void:
	if not is_awake() or not is_alive() or _state in [State.STUNNED, State.LEAP]:
		return
	if _wary:
		_deflect(Hit.new(0, Hit.Type.STOMP, global_position.x))
		return
	_wary = true
	_go(State.STUNNED)
	_floor = maxi(health.points - STUN_COST, 0)
	_club.deactivate()
	_body.resume()
	visual.stop_action()
	visual.play_action(&"Hit_B", 0.6)
	visual.set_base(&"Idle_B")
	Sound.play(&"orc_growl", -2.0)
	_stars = STARS.instantiate()
	_stars.position.y = body_height + 0.4
	add_child(_stars)


func take_hit(hit: Hit) -> Hit.Result:
	if not is_alive() or not is_awake():
		return Hit.Result.IGNORED
	if not is_stunned() and not is_exposed():
		_deflect(hit)
		return Hit.Result.BLOCKED
	var most := health.points - _floor if is_stunned() else health.points
	var result := super(Hit.new(mini(hit.damage, most), hit.type, hit.source_x))
	if not is_alive():
		return result
	var now := 3 if health.points <= PHASE_THREE else 2 if health.points <= PHASE_TWO else 1
	if now > phase:
		phase = now
		# Ogni fase nuova comincia con l'acqua.
		_slams = SLAMS[phase - 1]
		phase_changed.emit(phase)
	if is_stunned() and health.points <= _floor:
		_shake_off()
	return result


func _deflect(hit: Hit) -> void:
	var side := signf(hit.source_x - global_position.x)
	var sparks: CPUParticles3D = SPARKS.instantiate()
	sparks.position = position + (Vector3(0.0, body_height, 0.4) if hit.type == Hit.Type.STOMP else Vector3(side * half_width, 1.6, 0.6))
	sparks.direction.x *= side
	get_parent().add_child(sparks)
	Sound.play(&"clang", -5.0)


func _think(delta: float) -> void:
	_time += delta
	velocity.x = 0.0
	match _state:
		State.WAKE:
			if _time >= WAKE_SECONDS:
				_go(State.STALK)
		State.STALK:
			_stalk()
		State.RAISE:
			if _time >= RAISE_SECONDS:
				_slam()
		State.SLAMMED:
			if _time >= EXPOSED_SECONDS:
				_go(State.RECOVER)
				_body.resume((1.0 - IMPACT) / 0.4)
		State.RECOVER:
			if _time >= RECOVER_SECONDS:
				_go(_after_blow())
		State.TO_BELL:
			_go_to_bell()
		State.TOLL:
			if _time >= TOLL_SECONDS:
				_toll()
		State.WAIT:
			_wait()
		State.STUNNED:
			if _time >= STUN_SECONDS:
				_shake_off()
		State.LEAP:
			velocity.x = (_leap_to - position.x) / maxf(LEAP_SECONDS - _time, delta) if _time < LEAP_SECONDS else 0.0
			if _time > 0.2 and is_on_floor():
				_land()
	if _state == State.LEAP:
		visual.set_base(&"Jump_Idle")
	elif velocity.x != 0.0:
		visual.set_base(&"Walking_A", 1.1)
	else:
		visual.set_base(&"Idle_B")


func _go(state: State) -> void:
	_state = state
	_time = 0.0


## Dopo abbastanza schianti va a suonare; se no torna a inseguire.
func _after_blow() -> State:
	return State.TO_BELL if _slams >= SLAMS[phase - 1] else State.STALK


func _stalk() -> void:
	var hero := _hero()
	if hero == null or not hero.is_alive():
		return
	var away := hero.global_position.x - global_position.x
	if absf(away) > 0.3:
		facing = 1 if away > 0.0 else -1
	if absf(away) <= REACH or _time >= STALK_SECONDS:
		_raise(State.RAISE, RAISE_SECONDS)
		return
	_walk()


## Cammina verso dove guarda, senza infilarsi sotto le sporgenze.
func _walk() -> void:
	var speed := SPEED[phase - 1]
	if facing * (global_position.x - bell_x) < room_half_width and not _is_blocked(facing, speed):
		velocity.x = facing * speed


func _raise(state: State, seconds: float) -> void:
	_go(state)
	_body.resume()
	visual.play_action(&"Attack_Warrior", seconds / IMPACT, true)
	Sound.play(&"orc_growl", -3.0)
	var glint: Node3D = GLINT.instantiate()
	glint.position = Vector3(-facing * 0.9, body_height + 1.0, 1.0)
	add_child(glint)


func _slam() -> void:
	_slams += 1
	_wary = false
	_go(State.SLAMMED)
	_body.hold()
	Sound.play(&"slam", 2.0)
	SideCamera.shake_from(self, 0.4, 0.4)
	_club.position.x = STRIKE_X * facing
	_club.activate(STRIKE_DAMAGE, Hit.Type.ENEMY, STRIKE_SECONDS)
	for way: int in ([facing, -facing] if phase == 3 else [facing]):
		var wave: Shockwave = WAVE.instantiate()
		wave.direction = way
		wave.speed = WAVE_SPEED
		wave.damage = 1
		wave.position = position + Vector3((STRIKE_X + 0.4 if way == facing else 1.4) * way, 0.05, 0.0)
		get_parent().add_child(wave)


func _go_to_bell() -> void:
	# Le si mette accanto, dalla parte in cui già si trova.
	var side := 1.0 if global_position.x >= bell_x else -1.0
	var goal := bell_x + side * BESIDE
	if absf(goal - global_position.x) > 0.25 and _time < 4.0:
		facing = 1 if goal > global_position.x else -1
		velocity.x = facing * SPEED[phase - 1] * 1.3
		return
	facing = -int(side)
	_tolls = 2 if phase == 3 else 1
	_begin_toll()


func _begin_toll() -> void:
	_raise(State.TOLL, TOLL_SECONDS)
	tolling.emit(TOLL_SECONDS, _tolls == 1)


func _toll() -> void:
	_tolls -= 1
	_slams = 0
	_body.hold()
	_go(State.WAIT)
	tolled.emit(_tolls == 0)


## Aspetta che l'acqua torni giù, e forse la richiama.
func _wait() -> void:
	if _time < FLOOD_SECONDS:
		return
	if _tolls == 0:
		# Un respiro: chi scende dalla sporgenza deve poter passare.
		_body.resume()
		_go(State.RECOVER)
	elif _time >= FLOOD_SECONDS + PAUSE_SECONDS:
		_begin_toll()


## Si riprende e balza via dalla campana: non ci si fa cogliere due volte di fila.
func _shake_off() -> void:
	_drop_stars()
	_go(State.LEAP)
	var side := 1.0 if global_position.x < bell_x else -1.0
	_leap_to = bell_x + side * room_half_width
	facing = int(side)
	velocity.y = GRAVITY * LEAP_SECONDS / 2.0
	visual.stop_action()
	Sound.play(&"leap")


func _land() -> void:
	Sound.play(&"slam", -4.0)
	SideCamera.shake_from(self, 0.25, 0.3)
	_leave(DUST, 0.2)
	_go(_after_blow())


func _drop_stars() -> void:
	if is_instance_valid(_stars):
		_stars.queue_free()


## Stordito non fa male a toccarlo, e nemmeno quando balza via, perché chi lo ha appena colpito gli sta addosso,
## o mentre suona, perché per cambiare sporgenza gli si deve passare davanti.
func _touch_hero() -> void:
	var usual := contact_damage
	contact_damage = 0 if _state in [State.STUNNED, State.LEAP, State.TOLL, State.WAIT, State.ASLEEP, State.WAKE] else usual
	super()
	contact_damage = usual


## Mentre carica non si interrompe; stordito sussulta.
func _flinch() -> void:
	if is_stunned():
		super()


func _die() -> void:
	_drop_stars()
	_body.resume()
	_club.deactivate()
	RoomManager.slow_motion(0.25, 0.9)
	Sound.play(&"orc_growl", 3.0)
	super()
	_corpse_left = 3.0
