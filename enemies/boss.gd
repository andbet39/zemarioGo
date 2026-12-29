class_name Boss
extends Armored
## Il Re che non dorme. Con lo scudo è intoccabile; il martello lo stordisce e lo scopre per 4 secondi.
## Ogni terzo di vita perso cambia fase: più veloce, onde da due lati, poi pietre dalla volta.

signal attacked(kind: StringName)
signal awakened()

const STUN_SECONDS := 4.0
const PHASES := 3
const CROWN := preload("res://assets/world/king_crown.glb")
const HEAD := &"head"
const CROWN_ON_HEAD := Transform3D(Basis(Vector3(1, 0, 0), -0.12), Vector3(0.0, 0.72, -0.02))
const WAVE := preload("res://enemies/shockwave.tscn")
const STONE := preload("res://enemies/falling_stone.tscn")
const STARS := preload("res://visual/fx/stars.tscn")
const LIT_EYES := preload("res://world/scenery/materials/colossus_eyes.tres")
const DARK_EYES := preload("res://world/scenery/materials/dark_eyes.tres")
const SLAM_SECONDS := 1.3
const SLAM_IMPACT := 0.72
## Il risveglio: gli occhi si accendono, poi il balzo giù dal trono.
const STARE_SECONDS := 1.0
const LEAP_SECONDS := 0.7
const DEATH_SECONDS := 2.4

## Dove siede rispetto al punto in cui combatte. Zero: comincia già in piedi.
@export var throne := Vector3.ZERO
## Altezza della volta da cui cadono le pietre.
@export var ceiling_y := 11.5

var active := false
var phase := 1

var _slamming := false
var _next_slam := false
var _stars: Node3D
var _phase_floor := 0
## Martellate che mancano per spezzare lo scudo: una in più a ogni fase.
var _blows_left := 1


func _ready() -> void:
	super()
	var helmet := visual.find_child("*_Helmet", true, false) as Node3D
	if helmet != null:
		helmet.visible = false
	visual.attach(HEAD, CROWN, CROWN_ON_HEAD)
	_set_eyes(DARK_EYES)
	_phase_floor = _floor_of(1)
	if throne != Vector3.ZERO:
		visual.position = throne
		visual.frontal = true
		visual.set_facing(facing)
		visual.rotation.y = 0.0
		visual.clear(LEFT_HAND)
		visual.set_guard(false)
		visual.set_base(&"Throne")


## Si sveglia, scende dal trono e comincia lo scontro.
func wake() -> void:
	_set_eyes(LIT_EYES)
	Sound.play(&"roar", 0.0, 0.0)
	SideCamera.shake_from(self, 0.12, 1.0)
	awakened.emit()
	await get_tree().create_timer(STARE_SECONDS, false).timeout
	if throne != Vector3.ZERO:
		visual.set_base(&"Jump_Idle")
		visual.frontal = false
		var tween := create_tween()
		tween.tween_method(func(t: float) -> void:
			visual.position = throne.lerp(Vector3.ZERO, t) + Vector3(0.0, 4.0 * sin(PI * t), 0.0), 0.0, 1.0, LEAP_SECONDS)
		await tween.finished
	_land()
	start_fight()


func start_fight() -> void:
	active = true
	visual.position = Vector3.ZERO
	_set_eyes(LIT_EYES)
	raise_shield()
	_pause_left = pause_seconds


func is_stunned() -> bool:
	return _stagger_left > 0.0


func take_hit(hit: Hit) -> Hit.Result:
	if not active:
		return Hit.Result.IGNORED
	if shield_up and hit.type == Hit.Type.HAMMER and _blows_left > 1:
		_blows_left -= 1
		_dent(hit)
		return Hit.Result.BLOCKED
	var result := super(hit)
	if result == Hit.Result.HURT and is_alive() and health.points <= _phase_floor:
		_next_phase()
	return result


## Un solo stordimento non può togliere più di un terzo della vita.
func _next_phase() -> void:
	# I colpi in più non contano: la vita si ferma alla soglia.
	health.heal(_phase_floor - health.points)
	phase += 1
	_phase_floor = _floor_of(phase)
	pause_seconds *= 0.75
	speed *= 1.25
	_recover()
	# Due mezzi cuori: chi se li va a prendere rischia qualcosa.
	for side: float in [-1.0, 1.0]:
		var heart: Node3D = HEART.instantiate()
		var at := position.x + side * 3.0
		if zone_half_width > 0.0:
			at = clampf(at, home_x - zone_half_width + 5.0, home_x + zone_half_width - 7.0)
		heart.position = Vector3(at, position.y + 1.5, 0.0)
		get_parent().add_child(heart)
	Sound.play(&"roar", -2.0, 0.0)
	SideCamera.shake_from(self, 0.3, 0.6)


func raise_shield() -> void:
	super()
	_blows_left = phase


## Lo scudo ha retto, ma si sente che cede: scintille, schianto e il Re arretra.
func _dent(hit: Hit) -> void:
	_leave_sparks(hit)
	visual.flash()
	Sound.play(&"clang", 1.0)
	Sound.play(&"crumble", -2.0)
	SideCamera.shake_from(self, 0.2, 0.2)
	if not is_attacking():
		visual.play_action(&"Block", BLOCK_SECONDS, true)


func _floor_of(p: int) -> int:
	return health.max_points * (PHASES - p) / PHASES


func on_shield_broken() -> void:
	_stagger_left = STUN_SECONDS
	_set_eyes(DARK_EYES)
	visual.play_action(&"Hit_B", 0.9)
	_stars = STARS.instantiate()
	_stars.position = Vector3(0.0, body_height + 0.35, 0.3)
	add_child(_stars)
	RoomManager.slow_motion(0.35, 0.35)


func _recover() -> void:
	_stagger_left = 0.0
	if _stars != null:
		_stars.queue_free()
		_stars = null
	_set_eyes(LIT_EYES)
	raise_shield()
	_pause_left = 0.6
	# Una spinta: chi gli è addosso deve allontanarsi.
	var hero := _hero()
	if hero != null and hero.is_alive() and absf(hero.global_position.x - global_position.x) < 4.0:
		hero.push_from(global_position.x, Vector2(15.0, 9.0), 0.3)
		_leave(DUST, 0.2)


func _think(delta: float) -> void:
	if not active:
		velocity.x = 0.0
		return
	if is_stunned():
		velocity.x = 0.0
		visual.set_base(&"Idle_B")
		_stagger_left -= delta
		if _stagger_left <= 0.0:
			_recover()
		return
	super(delta)


## Stordito o addormentato non fa male a toccarlo.
func _touch_hero() -> void:
	if not active:
		return
	var usual := contact_damage
	contact_damage = 0 if is_stunned() else usual
	super()
	contact_damage = usual


func _start_attack() -> void:
	_slamming = _next_slam
	_next_slam = not _next_slam
	attacked.emit(&"slam" if _slamming else &"slash")
	if not _slamming:
		super()
		return
	velocity.x = 0.0
	_attack_time = 0.0
	_struck = false
	visual.play_action(&"Attack_Hammer", SLAM_SECONDS, true)


func _swing(delta: float) -> void:
	if not _slamming:
		super(delta)
		return
	visual.set_base(&"Idle_A")
	if _attack_time < GLINT_SECONDS and _attack_time + delta >= GLINT_SECONDS:
		_glint()
	_attack_time += delta
	if not _struck and _attack_time >= SLAM_IMPACT:
		_struck = true
		_slam()
	if _attack_time >= SLAM_SECONDS:
		_attack_time = -1.0
		_pause_left = pause_seconds


func _slam() -> void:
	_land()
	for way: int in ([facing] if phase == 1 else [facing, -facing]):
		var wave: Shockwave = WAVE.instantiate()
		wave.direction = way
		wave.speed = 9.0 + (phase - 1)
		wave.damage = attack_damage
		wave.position = position + Vector3(way * 2.0, 0.0, 0.0)
		wave.position.y = position.y - 0.02
		get_parent().add_child(wave)
	if phase == PHASES:
		_drop_stones()


## Tre pietre: una dov'è l'eroe, le altre ai lati.
func _drop_stones() -> void:
	var hero := _hero()
	var at := hero.global_position.x if hero != null else global_position.x
	for offset: float in [0.0, -4.5, 4.5]:
		if absf(at + offset - home_x) > zone_half_width and zone_half_width > 0.0:
			continue
		var stone: Node3D = STONE.instantiate()
		stone.position = Vector3(at + offset, ceiling_y, 0.0)
		get_parent().add_child(stone)


func _land() -> void:
	_leave(DUST, 0.2)
	Sound.play(&"slam")
	SideCamera.shake_from(self, 0.3, 0.3)


func _die() -> void:
	if _stars != null:
		_stars.queue_free()
		_stars = null
	super()
	_corpse_left = DEATH_SECONDS
	visual.play_action(&"Death_A", DEATH_SECONDS * 0.7)
	RoomManager.slow_motion(0.2, 1.1)
	Sound.play(&"victory", 0.0, 0.0)
	# Gli occhi si spengono per ultimi.
	_set_eyes(LIT_EYES)
	get_tree().create_timer(DEATH_SECONDS * 0.75, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_set_eyes(DARK_EYES))


func _set_eyes(material: Material) -> void:
	for eyes: MeshInstance3D in visual.find_children("*_Eyes", "MeshInstance3D", true, false):
		eyes.material_override = material
