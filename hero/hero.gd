class_name Hero
extends CharacterBody3D
## L'eroe: corsa, salto, attacchi e colpi subiti. I valori si regolano dall'editor.

signal died()
## Caduto in un vuoto e riportato sul terreno sicuro.
signal fell()
signal hurt()

## Fa combaciare i passi dell'animazione con la velocità di corsa.
const RUN_ANIMATION_SPEED := 1.6
const LAND_SECONDS := 0.25

const DUST := preload("res://visual/fx/dust.tscn")
const HAND := &"handslot.r"
const BACK := &"chest"

const BOUNCE_SPEED := 14.0
const KNOCKBACK := Vector2(7.0, 8.0)
const STUN_SECONDS := 0.2
const PARRIED_PUSH := Vector2(7.0, 0.0)
const PARRIED_STUN_SECONDS := 0.12
const PARRIED_FREEZE := 0.05
const HURT_INVULNERABLE_SECONDS := 1.0
const BLINK_SECONDS := 0.07
## Quanto prima della fine di un attacco si può premere il successivo.
const ATTACK_BUFFER := 0.1
## Ogni quanto si ricorda il terreno sicuro, e quanto dev'essere largo.
const SAFE_CHECK_SECONDS := 0.2
const SAFE_HALF_WIDTH := 1.0
const STEP_SECONDS := 0.27
## Oltre questa velocità l'atterraggio alza la polvere.
const HARD_LANDING := 20.0
const NIGHT_LIGHT := 1.5


## Tempi e forza di un attacco. `strike_from` e `strike_to`: quando la zona d'attacco è attiva.
class Attack:
	var action: StringName
	var clip: StringName
	var type: Hit.Type
	var damage: int
	var seconds: float
	var strike_from: float
	var strike_to: float
	## Sospensione di chi colpisce e chi è colpito: dà peso al colpo.
	var freeze: float
	## Pesante: si parte solo da terra e si sta fermi fino alla fine.
	var heavy: bool

	func _init(p_action: StringName, p_clip: StringName, p_type: Hit.Type, p_damage: int, p_seconds: float, p_from: float, p_to: float, p_freeze: float, p_heavy := false) -> void:
		action = p_action
		clip = p_clip
		type = p_type
		damage = p_damage
		seconds = p_seconds
		strike_from = p_from
		strike_to = p_to
		freeze = p_freeze
		heavy = p_heavy


static var sword_attack := Attack.new(&"sword", &"Attack_Sword", Hit.Type.SWORD, 1, 0.35, 0.08, 0.20, 0.04)
static var hammer_attack := Attack.new(&"hammer", &"Attack_Hammer", Hit.Type.HAMMER, 2, 0.70, 0.35, 0.50, 0.07, true)

@export_group("Corsa")
@export var run_speed := 8.5
## Secondi per passare da fermo a piena velocità, e viceversa.
@export var acceleration_time := 0.08

@export_group("Salto")
@export var jump_speed := 21.0
@export var gravity_up := 50.0
@export var gravity_down := 75.0
@export var max_fall := 30.0
## Quanto si può ancora saltare dopo aver lasciato il bordo.
@export var coyote_time := 0.1
## Quanto prima di toccare terra si può premere il salto.
@export var jump_buffer := 0.1
## Velocità che resta quando si rilascia il tasto durante la salita.
@export_range(0.0, 1.0) var jump_cut := 0.45

@export_group("Armi")
@export var has_sword := false:
	set(value):
		has_sword = value
		_dress()
@export var has_hammer := false:
	set(value):
		has_hammer = value
		_dress()

## Chi è adesso: modello, armi e colpi.
var character := Character.make(Character.FIRST)
var facing := 1
var control_enabled := true
## Con i comandi sospesi l'eroe può correre da solo, per esempio attraversando un'uscita.
var auto_direction := 0
## Dove torna chi cade in un vuoto.
var last_safe_position := Vector3.ZERO

var _coyote_left := 0.0
var _buffer_left := 0.0
var _jump_held := false
var _was_grounded := true
var _landing := false

var _attack: Attack
var _attack_time := 0.0
var _struck := false
var _queued: Attack
var _queue_left := 0.0

var _freeze_left := 0.0
var _stun_left := 0.0
var _invulnerable_left := 0.0
var _blinking := false
var _safe_wait := 0.0
var _step_wait := 0.0
var _fall_speed := 0.0

@onready var visual: CharacterVisual = $Visual
@onready var health: Health = $Health
@onready var flame: CarriedFlame = $CarriedFlame
@onready var _key_light: OmniLight3D = $KeyLight
@onready var _day_light := _key_light.light_energy
## Nello stesso ordine dei colpi del personaggio.
@onready var _hitboxes: Array[Hitbox] = [$SwordBox, $HammerBox]


func _ready() -> void:
	add_to_group("hero")
	health.died.connect(_die)
	for i in _hitboxes.size():
		_hitboxes[i].landed.connect(_on_landed.bind(i))
	_dress()


func _physics_process(delta: float) -> void:
	_read_buttons()
	if _freeze_left > 0.0:
		_freeze_left -= delta
		if _freeze_left <= 0.0:
			visual.set_paused(false)
		return
	_tick_hurt(delta)
	_fight(delta)
	_run(delta)
	_jump(delta)
	var gravity := gravity_up if velocity.y > 0.0 else gravity_down
	velocity.y = maxf(velocity.y - gravity * delta, -max_fall)
	if not is_on_floor():
		_fall_speed = -velocity.y
	move_and_slide()
	_tread(delta)
	_remember_ground(delta)
	_animate()
	# L'erba si piega dove passa l'eroe.
	RenderingServer.global_shader_parameter_set(&"hero_position", global_position)


## Diventa un altro personaggio, sul posto.
func set_character(id: String) -> void:
	_cancel_attack()
	var changed := Character.make(id)
	if changed.id != character.id:
		character = changed
		visual.change_model(character.model)
	_dress()


## Di notte la luce che lo accompagna si abbassa: lo disegnano la luna e i fuochi.
func dim(on: bool) -> void:
	_key_light.light_energy = NIGHT_LIGHT if on else _day_light


func hitbox(attack: Attack) -> Hitbox:
	return _hitboxes[character.attacks.find(attack)]


func is_alive() -> bool:
	return health.points > 0


## Vero a vita piena.
func is_unhurt() -> bool:
	return health.points >= health.max_points


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func set_invulnerable(seconds: float) -> void:
	_invulnerable_left = maxf(_invulnerable_left, seconds)


func take_hit(hit: Hit) -> Hit.Result:
	if is_invulnerable() or not is_alive():
		return Hit.Result.IGNORED
	_cancel_attack()
	push_from(hit.source_x, KNOCKBACK, STUN_SECONDS)
	visual.play_action(&"Hit_A", 0.3)
	visual.flash()
	set_invulnerable(HURT_INVULNERABLE_SECONDS)
	_blinking = true
	hurt.emit()
	Sound.play(&"hurt")
	SideCamera.shake_from(self, 0.18, 0.2)
	health.damage(hit.damage)
	return Hit.Result.HURT


## Caduta in un vuoto: costa mezzo cuore e riporta sul terreno sicuro. Con `spared` riporta e basta.
func fall(spared := false) -> void:
	if not is_alive():
		return
	if spared:
		var left := _invulnerable_left
		appear(last_safe_position, facing)
		set_invulnerable(left)
		_blinking = true
		return
	hurt.emit()
	Sound.play(&"hurt")
	health.damage(1)
	appear(last_safe_position, facing)
	if is_alive():
		set_invulnerable(HURT_INVULNERABLE_SECONDS)
		_blinking = true
		fell.emit()


## Lanciato in alto di `height`, qualunque cosa stesse facendo: la caduta di prima non conta.
func toss(height: float) -> void:
	velocity.y = sqrt(2.0 * gravity_up * height)
	_jump_held = false
	_coyote_left = 0.0


## Compare in un punto, fermo e senza strascichi di ciò che stava facendo.
func appear(at: Vector3, direction: int) -> void:
	_cancel_attack()
	position = at + Vector3(0.0, 0.05, 0.0)
	last_safe_position = at
	velocity = Vector3.ZERO
	facing = direction
	auto_direction = 0
	_stun_left = 0.0
	_freeze_left = 0.0
	_buffer_left = 0.0
	_queue_left = 0.0
	_invulnerable_left = 0.0
	_blinking = false
	_was_grounded = true
	visual.visible = true
	visual.set_paused(false)
	if is_alive():
		visual.stop_action()
	visual.set_facing(facing)
	reset_physics_interpolation()


## Spinge l'eroe lontano da `source_x` e gli toglie i comandi per `stun` secondi.
func push_from(source_x: float, speed: Vector2, stun: float) -> void:
	var away := signf(global_position.x - source_x)
	if away == 0.0:
		away = -facing
	velocity = Vector3(away * speed.x, speed.y, 0.0)
	_stun_left = stun
	_jump_held = false


## Rimbalzo dopo un salto in testa.
func bounce() -> void:
	velocity.y = BOUNCE_SPEED
	Sound.play(&"stomp")
	_coyote_left = 0.0
	_jump_held = false


## Sospende l'eroe per qualche istante, senza toccare il resto del gioco.
func freeze(seconds: float) -> void:
	_freeze_left = maxf(_freeze_left, seconds)
	visual.set_paused(true)


## I tasti si leggono anche mentre l'eroe è sospeso, così nessuna pressione va persa.
func _read_buttons() -> void:
	if not _can_command():
		return
	if Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer
	for attack in character.attacks:
		if Input.is_action_just_pressed(attack.action):
			_queued = attack
			_queue_left = ATTACK_BUFFER


func _can_command() -> bool:
	return control_enabled and is_alive()


## Durante un colpo pesante e subito dopo un colpo l'eroe non risponde ai comandi.
func _can_move() -> bool:
	return _can_command() and _stun_left <= 0.0 and (_attack == null or not _attack.heavy)


func _tick_hurt(delta: float) -> void:
	_stun_left = maxf(_stun_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	if _blinking:
		_blinking = is_invulnerable() and is_alive()
		visual.visible = not _blinking or fmod(_invulnerable_left, BLINK_SECONDS * 2.0) > BLINK_SECONDS


func _fight(delta: float) -> void:
	if _attack != null:
		_attack_time += delta
		if not _struck and _attack_time >= _attack.strike_from:
			_strike()
		if _attack_time >= _attack.seconds:
			_attack = null
			_dress()
	if _attack == null and _queue_left > 0.0 and _can_move() and character.owns(self, _queued):
		if not _queued.heavy or is_on_floor():
			_start(_queued)
	_queue_left -= delta


func _start(attack: Attack) -> void:
	_attack = attack
	_attack_time = 0.0
	_struck = false
	_queue_left = 0.0
	_landing = false
	_dress()
	visual.play_action(attack.clip, attack.seconds, true)
	if attack.heavy:
		Sound.play(&"swing_heavy", -4.0)


func _strike() -> void:
	_struck = true
	character.strike(self, _attack)


func _cancel_attack() -> void:
	if _attack == null:
		return
	hitbox(_attack).deactivate()
	_attack = null
	_queue_left = 0.0
	visual.stop_action()
	_dress()


func _on_landed(result: Hit.Result, target: Node, index: int) -> void:
	if result == Hit.Result.IGNORED:
		return
	var attack := character.attacks[index]
	var pause := attack.freeze
	if result == Hit.Result.BLOCKED and not attack.heavy:
		# Parato: si rimbalza indietro, così si capisce che il colpo è arrivato ma non è servito.
		pause = PARRIED_FREEZE
		push_from((target as Node3D).global_position.x, PARRIED_PUSH, PARRIED_STUN_SECONDS)
	freeze(pause)
	if target.has_method("freeze"):
		target.freeze(pause)


func _dress() -> void:
	if is_node_ready():
		character.dress(self, _attack)


## Passi e atterraggi: suono e un po' di polvere.
func _tread(delta: float) -> void:
	if not is_on_floor() or not is_alive():
		_step_wait = 0.0
		return
	if not _was_grounded:
		Sound.play(&"land", -9.0 if _fall_speed < HARD_LANDING else -4.0)
		if _fall_speed >= HARD_LANDING:
			_puff(0.7)
	if absf(velocity.x) < run_speed * 0.6:
		_step_wait = 0.0
		return
	_step_wait -= delta
	if _step_wait <= 0.0:
		_step_wait = STEP_SECONDS
		Sound.play(&"step", -14.0, 0.18)
		_puff(0.32)


func _puff(size: float) -> void:
	var dust: Node3D = DUST.instantiate()
	dust.position = position + Vector3(-facing * 0.3 if size < 0.5 else 0.0, 0.05, 0.1)
	dust.scale = Vector3.ONE * size
	get_parent().add_child(dust)


## Il terreno sicuro è largo e fermo: né un bordo, né qualcosa che si muove o crolla.
func _remember_ground(delta: float) -> void:
	_safe_wait -= delta
	if _safe_wait > 0.0 or not is_on_floor() or not is_alive():
		return
	_safe_wait = SAFE_CHECK_SECONDS
	for side: float in [-SAFE_HALF_WIDTH, SAFE_HALF_WIDTH]:
		var from := global_position + Vector3(side, 0.3, 0.0)
		var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7, 1))
		if found.is_empty() or not found.collider is TerrainBlock:
			return
	last_safe_position = global_position


func _die() -> void:
	visual.play_action(&"Death_A", visual.library().get_animation(&"Death_A").length)
	Sound.play(&"death", 0.0, 0.0)
	died.emit()


func _run(delta: float) -> void:
	if _stun_left > 0.0:
		return
	var direction := signf(Input.get_axis("move_left", "move_right")) if _can_move() else 0.0
	if not control_enabled and is_alive():
		direction = auto_direction
	# Durante un attacco non ci si gira: il colpo va dove è partito.
	if direction != 0.0 and _attack == null:
		facing = int(direction)
	for box: Hitbox in _hitboxes:
		box.position.x = absf(box.position.x) * facing
	velocity.x = move_toward(velocity.x, direction * run_speed, run_speed / acceleration_time * delta)


func _jump(delta: float) -> void:
	var grounded := is_on_floor()
	if grounded:
		_coyote_left = coyote_time
	# Chi un anemone sta già lanciando più forte non deve frenarsi con un salto.
	if _buffer_left > 0.0 and _coyote_left > 0.0 and _can_move() and velocity.y < jump_speed:
		velocity.y = jump_speed
		Sound.play(&"jump", -8.0)
		_buffer_left = 0.0
		_coyote_left = 0.0
		_jump_held = true
	if not grounded:
		_coyote_left -= delta
	_buffer_left -= delta
	if _jump_held and not (_can_command() and Input.is_action_pressed("jump")):
		if velocity.y > 0.0:
			velocity.y *= jump_cut
		_jump_held = false
	if velocity.y <= 0.0:
		_jump_held = false


func _animate() -> void:
	visual.set_facing(facing)
	if not is_alive():
		visual.set_base(&"Death_A_Pose")
		return
	var grounded := is_on_floor()
	var running := absf(velocity.x) > 0.5
	if not grounded:
		visual.set_base(&"Jump_Idle")
	elif running:
		visual.set_base(&"Running_A", RUN_ANIMATION_SPEED)
	else:
		visual.set_base(&"Idle_A")
	# L'atterraggio è solo estetico: si interrompe appena ci si muove.
	if grounded and not _was_grounded and not running and not visual.is_action_playing():
		visual.play_action(&"Jump_Land", LAND_SECONDS)
		_landing = true
	elif _landing and (running or not grounded):
		visual.stop_action()
		_landing = false
	_was_grounded = grounded
