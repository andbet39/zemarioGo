class_name Armored
extends Enemy
## Scheletro corazzato: finché ha lo scudo, solo il martello gli fa qualcosa.
## Avanza verso l'eroe nella sua zona e colpisce dopo un caricamento ben visibile.

signal shield_broken()

const SHIELD := preload("res://KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Shield_Large_A.gltf")
const AXE := preload("res://KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Axe.gltf")
const SPARKS := preload("res://visual/fx/sparks.tscn")
const GLINT := preload("res://visual/fx/glint.tscn")
const LEFT_HAND := &"handslot.l"
const RIGHT_HAND := &"handslot.r"
const WALK_ANIMATION_SPEED := 1.2
const IMPACT_LENGTH := 0.12
## Quando l'ascia è alzata un bagliore avvisa del colpo, anche se l'elmo la nasconde.
const GLINT_SECONDS := 0.16
const STAGGER_SECONDS := 0.8
const BLOCK_SECONDS := 0.35
## Quanto più in alto o in basso può stare l'eroe perché il corazzato lo consideri.
const SIGHT_HEIGHT := 3.5

@export var speed := 2.0
@export var attack_range := 2.5
@export var attack_damage := 1
@export var attack_seconds := 1.0
## Riposo tra un attacco e il successivo.
@export var pause_seconds := 1.0
@export var weapon := AXE
## Dall'inizio del caricamento al colpo.
@export var attack_impact_seconds := 0.60

var shield_up := true

var _attack_time := -1.0
var _struck := false
var _pause_left := 0.0
var _stagger_left := 0.0

@onready var _axe_box: Hitbox = $AxeBox


func _ready() -> void:
	super()
	visual.attach(RIGHT_HAND, weapon)
	raise_shield()


func is_attacking() -> bool:
	return _attack_time >= 0.0


func raise_shield() -> void:
	shield_up = true
	visual.attach(LEFT_HAND, SHIELD)
	visual.set_guard(true)


func take_hit(hit: Hit) -> Hit.Result:
	if not is_alive() or not shield_up:
		return super(hit)
	if hit.type == Hit.Type.HAMMER:
		_break_shield(hit)
	else:
		_parry(hit)
	return Hit.Result.BLOCKED


## Per i mostri che reagiscono alla rottura in modo diverso.
func on_shield_broken() -> void:
	_stagger_left = STAGGER_SECONDS
	visual.play_action(&"Hit_B", STAGGER_SECONDS, true)


func _parry(hit: Hit) -> void:
	_leave_sparks(hit)
	Sound.play(&"clang", -3.0)
	# Il caricamento deve restare leggibile: se sta attaccando non alza lo scudo.
	if not is_attacking():
		visual.play_action(&"Block", BLOCK_SECONDS, true)


func _break_shield(hit: Hit) -> void:
	shield_up = false
	_stop_attack()
	visual.clear(LEFT_HAND)
	visual.set_guard(false)
	visual.flash()
	_leave_sparks(hit)
	var away := -1 if hit.source_x > global_position.x else 1
	Flung.throw(get_parent(), SHIELD, position + Vector3(0.0, 1.2, 0.6), away)
	Sound.play(&"shield_break")
	SideCamera.shake_from(self, 0.25, 0.25)
	on_shield_broken()
	shield_broken.emit()


func _leave_sparks(hit: Hit) -> void:
	var side := signf(hit.source_x - global_position.x)
	var sparks: CPUParticles3D = SPARKS.instantiate()
	if hit.type == Hit.Type.STOMP:
		sparks.position = position + Vector3(0.0, body_height, 0.4)
		sparks.direction = Vector3.UP
	else:
		sparks.position = position + Vector3(side * 0.7, 1.2, 0.5)
		sparks.direction.x *= side
	get_parent().add_child(sparks)


## Chi sta caricando non si interrompe: il lampo basta a dire che il colpo è entrato.
func _flinch() -> void:
	if not is_attacking() and _stagger_left <= 0.0:
		super()


func _die() -> void:
	_stop_attack()
	super()


func _think(delta: float) -> void:
	velocity.x = 0.0
	if _stagger_left > 0.0:
		_stagger_left -= delta
		visual.set_base(&"Idle_A")
		return
	if is_attacking():
		_swing(delta)
		return
	_pause_left -= delta
	var hero := _hero()
	if hero != null and hero.is_alive() and _sees(hero):
		var offset := hero.global_position.x - global_position.x
		if absf(offset) > 0.2:
			facing = int(signf(offset))
		if absf(offset) > attack_range * 0.8:
			_walk()
		if absf(offset) <= attack_range and _pause_left <= 0.0 and is_on_floor():
			_start_attack()
	elif absf(home_x - global_position.x) > 0.1:
		facing = int(signf(home_x - global_position.x))
		_walk()
	if velocity.x != 0.0:
		visual.set_base(&"Walking_A", WALK_ANIMATION_SPEED)
	else:
		visual.set_base(&"Idle_A")


func _sees(hero: Hero) -> bool:
	var inside := zone_half_width <= 0.0 or absf(hero.global_position.x - home_x) <= zone_half_width
	return inside and absf(hero.global_position.y - global_position.y) < SIGHT_HEIGHT


func _walk() -> void:
	if not _is_blocked(facing, speed):
		velocity.x = facing * speed


func _start_attack() -> void:
	velocity.x = 0.0
	_attack_time = 0.0
	_struck = false
	_axe_box.position.x = absf(_axe_box.position.x) * facing
	visual.play_action(&"Attack_Warrior", attack_seconds, true)


## Il verso resta quello dell'inizio: passargli dietro è un modo per salvarsi.
func _swing(delta: float) -> void:
	visual.set_base(&"Idle_A")
	if _attack_time < GLINT_SECONDS and _attack_time + delta >= GLINT_SECONDS:
		_glint()
	_attack_time += delta
	if not _struck and _attack_time >= attack_impact_seconds:
		_struck = true
		Sound.play(&"swing_heavy")
		_axe_box.activate(attack_damage, Hit.Type.ENEMY, IMPACT_LENGTH)
	if _attack_time >= attack_seconds:
		_attack_time = -1.0
		_pause_left = pause_seconds


func _glint() -> void:
	var glint: Node3D = GLINT.instantiate()
	glint.position = Vector3(-facing * 0.75, body_height + 0.05, 1.0)
	add_child(glint)
	Sound.play(&"charge", -4.0)


func _stop_attack() -> void:
	if is_attacking():
		_attack_time = -1.0
		_axe_box.deactivate()
		visual.stop_action()
