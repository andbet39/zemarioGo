extends Node3D
## L'eroe visto dall'alto: si muove in ogni direzione, due colpi e una schivata al posto del salto.
## Personaggio, armi, tempi dei colpi, vita e animazioni sono quelli del gioco.

signal hurt
signal struck(heavy: bool)

const Arthur := preload("res://hero/characters/arthur.gd")
const DUST := preload("res://visual/fx/dust.tscn")
const SLASH := preload("res://visual/fx/slash.gd")

const RADIUS := 0.45
const RUN_SPEED := 8.5
const ACCELERATION := 95.0
## Con la spada si combatte in movimento, un po' più lenti. Il martello inchioda.
const SWORD_PACE := 0.65
const SWORD_REACH := 1.9
const HAMMER_REACH := 2.3
const HAMMER_DAMAGE := 3
const HALF_ANGLE := 1.25
## Entro questa distanza dal corpo del boss il colpo si gira da solo verso di lui.
const AIM_REACH := 3.2
const AIM_ANGLE := 1.9
const BUFFER := 0.14
const DODGE_SECONDS := 0.28
const DODGE_SPEED := 17.0
const DODGE_SAFE := 0.26
const DODGE_WAIT := 0.85
const SAFE_SECONDS := 1.0
const POINTS := 8

var arena: Node3D
var velocity := Vector3.ZERO
var facing := Vector3.RIGHT
var health := Health.new()
var visual := CharacterVisual.new()
var hits_taken := 0

var _tumble := Node3D.new()
var _ring := MeshInstance3D.new()
var _attack: Hero.Attack
var _attack_time := 0.0
var _hit_done := false
var _queued: Hero.Attack
var _queue_left := 0.0
var _dodge_left := 0.0
var _dodge_wait := 0.0
var _dodge_queue := 0.0
var _dodge_way := Vector3.ZERO
var _safe_left := 0.0
var _push_left := 0.0
var _freeze_left := 0.0
var _step_wait := 0.0


func _ready() -> void:
	health.max_points = POINTS
	add_child(health)
	add_child(_tumble)
	visual.model = Character.make("arthur").model
	_tumble.add_child(visual)
	_dress()
	_build_ring()


func is_alive() -> bool:
	return health.points > 0


func is_dodging() -> bool:
	return _dodge_left > 0.0


func can_dodge() -> bool:
	return _dodge_wait <= 0.0 and _push_left <= 0.0 and not is_rooted()


## Fermo per tutta la martellata.
func is_rooted() -> bool:
	return _attack != null and _attack.heavy


func _physics_process(delta: float) -> void:
	_read()
	if _freeze_left > 0.0:
		_freeze_left -= delta
		if _freeze_left <= 0.0:
			visual.set_paused(false)
		return
	_safe_left = maxf(_safe_left - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_push_left = maxf(_push_left - delta, 0.0)
	visual.visible = _safe_left <= 0.0 or is_dodging() or not is_alive() or fmod(_safe_left, 0.14) < 0.09
	if is_alive():
		_dodge(delta)
		_fight(delta)
	_move(delta)
	_animate(delta)


func _read() -> void:
	_queue_left -= get_physics_process_delta_time()
	_dodge_queue -= get_physics_process_delta_time()
	if not arena.fighting:
		return
	if Input.is_action_just_pressed("jump"):
		_dodge_queue = BUFFER
	for attack: Hero.Attack in [Hero.sword_attack, Hero.hammer_attack]:
		if Input.is_action_just_pressed(attack.action):
			_queued = attack
			_queue_left = BUFFER


func _wish() -> Vector3:
	if not arena.fighting or not is_alive():
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "arena_up", "arena_down")
	return Vector3(stick.x, 0.0, stick.y)


func _dodge(delta: float) -> void:
	if _dodge_left > 0.0:
		_dodge_left -= delta
		if _dodge_left <= 0.0:
			_dodge_wait = DODGE_WAIT
	elif _dodge_queue > 0.0 and can_dodge():
		_dodge_queue = 0.0
		# La spada si interrompe, il martello no: è il suo prezzo.
		_attack = null
		_dress()
		visual.stop_action()
		_dodge_way = _wish().normalized() if _wish().length() > 0.2 else facing
		facing = _dodge_way
		_dodge_left = DODGE_SECONDS
		_safe_left = maxf(_safe_left, DODGE_SAFE)
		Sound.play(&"jump", -6.0)
		_puff(0.6)


func _fight(delta: float) -> void:
	if _attack != null:
		_attack_time += delta
		if not _hit_done and _attack_time >= _attack.strike_from:
			_hit_done = true
			_strike()
		if _attack_time >= _attack.seconds:
			_attack = null
			_dress()
	if _attack == null and _queue_left > 0.0 and not is_dodging() and _push_left <= 0.0:
		_queue_left = 0.0
		_attack = _queued
		_attack_time = 0.0
		_hit_done = false
		_aim()
		_dress()
		visual.play_action(_attack.clip, _attack.seconds, true)
		if _attack.heavy:
			Sound.play(&"swing_heavy", -4.0)


## Guarda dove si vuole andare; se il boss è a portata, e non alle spalle, guarda lui.
func _aim() -> void:
	if _wish().length() > 0.2:
		facing = _wish().normalized()
	var to_boss: Vector3 = arena.boss.position - position
	to_boss.y = 0.0
	if to_boss.length() - arena.boss.RADIUS < AIM_REACH and facing.angle_to(to_boss) < AIM_ANGLE:
		facing = to_boss.normalized()


func _strike() -> void:
	var heavy := _attack.heavy
	if heavy:
		Sound.play(&"slam", -5.0)
		_puff(1.0, facing * 1.7)
	else:
		Sound.play(&"swing", -5.0, 0.12)
		_slash()
	var to_boss: Vector3 = arena.boss.position - position
	to_boss.y = 0.0
	var gap: float = to_boss.length() - arena.boss.RADIUS
	if gap > (HAMMER_REACH if heavy else SWORD_REACH) or facing.angle_to(to_boss) > HALF_ANGLE:
		return
	if arena.boss.take_hit(HAMMER_DAMAGE if heavy else _attack.damage, heavy):
		_freeze_left = _attack.freeze
		visual.set_paused(true)
		struck.emit(heavy)
		arena.camera.shake(0.14 if heavy else 0.05, 0.15)


## La stessa scia del gioco, coricata: dall'alto si vede tutto l'arco.
func _slash() -> void:
	var holder := Node3D.new()
	holder.position.y = 1.0
	holder.rotation.y = atan2(-facing.z, facing.x)
	add_child(holder)
	var slash: MeshInstance3D = SLASH.new()
	# Coricata, e girata perché la metà dell'arco stia davanti.
	slash.rotation = Vector3(-PI / 2.0, -deg_to_rad(35.0), 0.0)
	slash.scale = Vector3.ONE * 1.25
	holder.add_child(slash)
	slash.tree_exited.connect(holder.queue_free)


## Un segno, o una carica, lo ha preso.
func take_hit(from: Vector3, damage: int) -> void:
	if _safe_left > 0.0 or not is_alive() or not arena.fighting:
		return
	hits_taken += 1
	_attack = null
	_dress()
	var away := position - from
	away.y = 0.0
	velocity = (away.normalized() if away.length() > 0.1 else -facing) * 11.0
	_push_left = 0.22
	_safe_left = SAFE_SECONDS
	visual.play_action(&"Hit_A", 0.3)
	visual.flash()
	Sound.play(&"hurt")
	arena.camera.shake(0.3, 0.25)
	hurt.emit()
	health.damage(damage)
	if not is_alive():
		visual.play_action(&"Death_A", 0.8)
		Sound.play(&"death", 0.0, 0.0)


func _move(delta: float) -> void:
	if is_dodging():
		velocity = _dodge_way * DODGE_SPEED
	elif _push_left <= 0.0:
		var pace := RUN_SPEED
		if is_rooted():
			pace = 0.0
		elif _attack != null:
			pace *= SWORD_PACE
		velocity = velocity.move_toward(_wish() * pace, ACCELERATION * delta)
		if _attack == null and _wish().length() > 0.2:
			facing = _wish().normalized()
	else:
		velocity = velocity.move_toward(Vector3.ZERO, 40.0 * delta)
	position = arena.keep_inside(position + velocity * delta, RADIUS, true)


func _animate(delta: float) -> void:
	var yaw := atan2(facing.x, facing.z)
	visual.turn_to(visual.rotation.y + wrapf(yaw - visual.rotation.y, -PI, PI))
	# La capriola: un giro intero attorno alla vita.
	var turn := 1.0 - _dodge_left / DODGE_SECONDS if is_dodging() else 0.0
	var spin := Basis(Vector3.UP.cross(_dodge_way).normalized(), turn * TAU) if turn > 0.0 else Basis.IDENTITY
	var waist := Vector3(0.0, 0.9, 0.0)
	_tumble.transform = Transform3D(spin, waist - spin * waist)
	(_ring.material_override as ShaderMaterial).set_shader_parameter("ready", 1.0 - _dodge_wait / DODGE_WAIT if not is_dodging() else 0.0)
	_ring.visible = is_alive()
	if not is_alive():
		visual.set_base(&"Death_A_Pose")
		return
	var speed := velocity.length()
	if speed > 1.0 and _push_left <= 0.0:
		visual.set_base(&"Running_A", 1.6 * clampf(speed / RUN_SPEED, 0.5, 1.0))
		_step_wait -= delta
		if _step_wait <= 0.0 and not is_dodging():
			_step_wait = 0.27
			Sound.play(&"step", -16.0, 0.18)
			_puff(0.3)
	else:
		visual.set_base(&"Idle_A")


func _dress() -> void:
	var swinging := _attack == Hero.hammer_attack
	visual.attach(Hero.HAND, Arthur.HAMMER if swinging else Arthur.SWORD)
	if swinging:
		visual.clear(Hero.BACK)
	else:
		visual.attach(Hero.BACK, Arthur.HAMMER, Arthur.HAMMER_ON_BACK)


func _puff(size: float, offset := Vector3.ZERO) -> void:
	var dust: Node3D = DUST.instantiate()
	dust.position = position + offset + Vector3(0.0, 0.1, 0.0)
	dust.scale = Vector3.ONE * size
	arena.add_child(dust)


## Un cerchietto ai piedi: dice dove sei nella confusione e quando la schivata è pronta.
func _build_ring() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	_ring.mesh = plane
	_ring.position.y = 0.1
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = preload("res://arena/feet.gdshader")
	look.render_priority = 1
	_ring.material_override = look
	add_child(_ring)
