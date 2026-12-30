extends Node3D
## L'eroe visto dall'alto. Tre fendenti in fila tenendo premuta la spada, il martello che fa volare i mostri,
## la schivata; a furia piena il martello diventa un colpo solo che svuota l'arena.

signal hurt

const Arthur := preload("res://hero/characters/arthur.gd")
const Look := preload("res://arena/arena_visual.gd")
const Fx := preload("res://arena/fx/fx.gd")
const Trail := preload("res://arena/fx/trail.gd")

const RADIUS := 0.45
const RUN_SPEED := 9.0
const ACCELERATION := 110.0
## `half` è metà dell'arco che colpisce, `lunge` lo scatto in avanti, `tilt` e `flip` come gira la luce.
const COMBO: Array[Dictionary] = [
	{"clip": &"Spada_1", "seconds": 0.32, "hit": 0.09, "reach": 2.7, "half": 1.7, "damage": 14, "lunge": 9.0, "tilt": 0.30, "flip": 1.0},
	{"clip": &"Spada_2", "seconds": 0.32, "hit": 0.09, "reach": 2.7, "half": 1.7, "damage": 14, "lunge": 9.0, "tilt": -0.30, "flip": -1.0},
	{"clip": &"Spada_3", "seconds": 0.50, "hit": 0.25, "reach": 3.4, "half": PI, "damage": 30, "lunge": 7.0, "tilt": 0.06, "flip": 1.0},
]
const HAMMER := {"clip": &"Martello", "seconds": 0.68, "hit": 0.31, "reach": 3.7, "half": PI, "damage": 42, "lunge": 11.0}
const FURY := {"clip": &"Furia", "seconds": 1.55, "hit": 0.84, "reach": 9.0, "half": PI, "damage": 190, "lunge": 4.0}
## Oltre questo tempo dall'ultimo fendente la serie ricomincia.
const COMBO_WINDOW := 0.40
## Il colpo si gira da solo verso il nemico più vicino entro questa distanza.
const AIM_REACH := 5.0
const AIM_ANGLE := 2.0
const BUFFER := 0.18
const DODGE_SECONDS := 0.30
const DODGE_SPEED := 19.0
const DODGE_SAFE := 0.32
const DODGE_WAIT := 0.42
const SAFE_SECONDS := 1.1
const POINTS := 10
const FULL_FURY := 100.0

var arena: Node3D
var velocity := Vector3.ZERO
var facing := Vector3.RIGHT
var health := Health.new()
var visual := Look.new()
var hits_taken := 0
var fury := 0.0
## Nella scena finale nessuno lo muove.
var posing := false

var _ring := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _trail := Trail.new(Fx.COLD)
var _move := {}
var _move_time := 0.0
var _hit_done := false
var _step := 0
var _since := 9.0
var _queued := &""
var _queue_left := 0.0
var _dodge_left := 0.0
var _dodge_wait := 0.0
var _dodge_queue := 0.0
var _dodge_way := Vector3.ZERO
var _dodge_paid := false
var _safe_left := 0.0
var _push_left := 0.0
var _step_wait := 0.0
var _ghost_wait := 0.0


func _ready() -> void:
	health.max_points = POINTS
	add_child(health)
	visual.model = Character.make("arthur").model
	add_child(visual)
	_dress()
	_build_ring()
	_lamp.position = Vector3(0.0, 2.6, 0.8)
	_lamp.light_color = Color(0.55, 0.75, 1.0)
	_lamp.light_energy = 1.1
	_lamp.omni_range = 6.5
	add_child(_lamp)
	add_child(_trail)


func is_alive() -> bool:
	return health.points > 0


func is_dodging() -> bool:
	return _dodge_left > 0.0


func can_dodge() -> bool:
	return _dodge_wait <= 0.0 and _dodge_left <= 0.0 and _push_left <= 0.0 and not is_furious()


## Durante la Furia niente lo tocca.
func is_furious() -> bool:
	return _move == FURY


func is_fury_ready() -> bool:
	return fury >= FULL_FURY


func gain(amount: float) -> void:
	if is_furious() or not is_alive():
		return
	var before := is_fury_ready()
	fury = minf(fury + amount, FULL_FURY)
	if is_fury_ready() and not before:
		Sound.play(&"arena_ready", -2.0, 0.0)
		arena.fx.shock(position, 3.0, Fx.COLD, 0.5)
		arena.fx.spark(position + Vector3.UP, Vector3.UP, 24, Fx.ICE, 9.0, 0.8)


func _process(delta: float) -> void:
	_read(delta)
	_safe_left = maxf(_safe_left - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_push_left = maxf(_push_left - delta, 0.0)
	_since += delta
	visual.visible = _safe_left <= 0.0 or is_dodging() or is_furious() or not is_alive() or fmod(_safe_left, 0.14) < 0.09
	if is_alive() and not posing:
		_dodge(delta)
		_fight(delta)
	_walk(delta)
	_animate(delta)


func _read(delta: float) -> void:
	_queue_left -= delta
	_dodge_queue -= delta
	if not arena.fighting:
		return
	if Input.is_action_just_pressed("jump"):
		_dodge_queue = BUFFER
	if Input.is_action_just_pressed("hammer"):
		_queued = &"hammer"
		_queue_left = BUFFER
	elif Input.is_action_pressed("sword") and (_queue_left <= 0.0 or _queued == &"sword"):
		# Tenuta premuta, la spada continua.
		_queued = &"sword"
		_queue_left = BUFFER


func _wish() -> Vector3:
	if not arena.fighting or not is_alive() or posing:
		return Vector3.ZERO
	var stick := Input.get_vector("move_left", "move_right", "arena_up", "arena_down")
	return Vector3(stick.x, 0.0, stick.y)


func _dodge(delta: float) -> void:
	if _dodge_left > 0.0:
		_dodge_left -= delta
		_leave_ghosts(delta, Fx.COLD)
		if _dodge_left <= 0.0:
			_dodge_wait = DODGE_WAIT
	elif _dodge_queue > 0.0 and can_dodge():
		_dodge_queue = 0.0
		_drop_move()
		_dodge_way = _wish().normalized() if _wish().length() > 0.2 else facing
		facing = _dodge_way
		_dodge_left = DODGE_SECONDS
		_dodge_paid = false
		_safe_left = maxf(_safe_left, DODGE_SAFE)
		visual.play_move(&"Capriola", DODGE_SECONDS)
		Sound.play(&"arena_dash", -7.0, 0.1)
		arena.fx.dust(position, 5, 0.55, 3.0)


func _leave_ghosts(delta: float, tint: Color) -> void:
	_ghost_wait -= delta
	if _ghost_wait <= 0.0:
		_ghost_wait = 0.045
		visual.leave_ghost(tint)


func _fight(delta: float) -> void:
	if not _move.is_empty():
		_move_time += delta
		if _move == FURY or _move == HAMMER and not _hit_done or _move == COMBO[2]:
			_leave_ghosts(delta, Fx.COLD)
		if not _hit_done and _move_time >= _move.hit:
			_hit_done = true
			_strike()
		if _move_time >= _move.seconds or _move.has("tilt") and _hit_done and _queue_left > 0.0 and _move_time >= _move.seconds * 0.82:
			_since = 0.0
			_drop_move(false)
	if _move.is_empty() and _queue_left > 0.0 and not is_dodging() and _push_left <= 0.0:
		_queue_left = 0.0
		_start(_queued)


func _start(what: StringName) -> void:
	if what == &"hammer":
		_move = FURY if is_fury_ready() else HAMMER
		_step = 0
	else:
		if _since > COMBO_WINDOW:
			_step = 0
		_move = COMBO[_step]
		_step = (_step + 1) % COMBO.size()
	_move_time = 0.0
	_hit_done = false
	_aim()
	_dress()
	_trail.on = _move == HAMMER or _move == FURY
	# I primi due fendenti lasciano correre le gambe.
	visual.play_move(_move.clip, _move.seconds, _move == COMBO[0] or _move == COMBO[1])
	if _move == FURY:
		fury = 0.0
		_safe_left = FURY.seconds
		Sound.play(&"arena_fury", 0.0, 0.0)
		arena.fury_begins()
	elif _move == HAMMER:
		Sound.play(&"swing_heavy", -5.0)


func _drop_move(stop := true) -> void:
	if _move.is_empty():
		return
	_move = {}
	_trail.on = false
	if stop:
		visual.stop_action()
	_dress()


## Guarda dove si vuole andare; se c'è un nemico a portata, e non alle spalle, guarda lui.
func _aim() -> void:
	if _wish().length() > 0.2:
		facing = _wish().normalized()
	var best := AIM_REACH
	var goal := Vector3.ZERO
	for one: Dictionary in arena.targets():
		var gap: Vector3 = one.at - position
		gap.y = 0.0
		var far: float = gap.length() - one.radius
		if far < best and facing.angle_to(gap) < AIM_ANGLE and gap.length() > 0.05:
			best = far
			goal = gap.normalized()
	if goal != Vector3.ZERO:
		facing = goal


func _strike() -> void:
	var chest := position + Vector3.UP * 0.95
	if _move == FURY:
		arena.fury_lands(position)
		arena.strike(position, facing, FURY)
		return
	if _move == HAMMER:
		var at := position + facing * 1.6
		var found: bool = arena.strike(position + facing * 0.9, facing, HAMMER)
		Sound.play(&"slam", -4.0)
		arena.fx.shock(at, 4.0, Fx.COLD, 0.4)
		arena.fx.shock(at, 2.4, Fx.ICE, 0.28)
		arena.fx.crack(at, 2.3, Color(0.25, 0.6, 1.0), 2.2)
		arena.fx.dust(at, 8, 0.7, 5.0)
		arena.fx.debris(at, 9, 7.0, 0.24)
		arena.fx.spark(at, Vector3.UP, 16, Fx.ICE, 11.0, 0.8)
		arena.fx.flash(at + Vector3.UP, Fx.COLD, 3.5, 0.25, 9.0)
		arena.camera.shake(0.5 if found else 0.3)
		return
	var last: bool = _move == COMBO[2]
	Sound.play(&"arena_slash", -5.0 if not last else -2.0, 0.1)
	var turn := atan2(facing.x, facing.z)
	var arc: float = TAU * 0.97 if last else 3.5
	arena.fx.slash(chest, turn + (PI if last else 0.0), _move.tilt, _move.flip, _move.reach + 0.25, Fx.COLD, arc, 0.34 if last else 0.24, 0.5 if last else 0.62)
	if last:
		arena.fx.slash(chest + Vector3.UP * 0.35, turn, -0.12, _move.flip, _move.reach - 0.5, Fx.ICE, TAU * 0.9, 0.28, 0.4)
		arena.fx.dust(position, 7, 0.5, 5.0)
	arena.strike(position, facing, _move)


## Un segno, un artiglio o un'esplosione lo ha preso.
func take_hit(from: Vector3, damage: int) -> void:
	if not is_alive() or not arena.fighting:
		return
	if is_dodging() and not _dodge_paid:
		_dodge_paid = true
		arena.perfect_dodge(position)
	if _safe_left > 0.0:
		return
	hits_taken += 1
	_drop_move()
	var away := position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -facing
	velocity = away * 14.0
	_push_left = 0.24
	_safe_left = SAFE_SECONDS
	visual.play_move(&"Sbalzo", 0.42)
	visual.flash()
	Sound.play(&"hurt")
	arena.fx.spark(position + Vector3.UP, away, 14, Fx.BLOOD, 11.0, 0.7)
	arena.hero_hurt()
	hurt.emit()
	health.damage(damage)
	if not is_alive():
		visual.play_action(&"Death_A", 0.8)
		Sound.play(&"death", 0.0, 0.0)


## Il ruggito del boss: spinge via, non ferisce.
func shove(from: Vector3, speed: float) -> void:
	var away := position - from
	away.y = 0.0
	velocity = (away.normalized() if away.length() > 0.1 else Vector3.BACK) * speed
	_push_left = 0.35
	_safe_left = maxf(_safe_left, 0.6)
	_drop_move()


func celebrate() -> void:
	posing = true
	_drop_move()
	_safe_left = 0.0
	visual.play_move(&"Trionfo", 2.4)


func _walk(delta: float) -> void:
	if is_dodging():
		velocity = _dodge_way * DODGE_SPEED * lerpf(0.55, 1.15, _dodge_left / DODGE_SECONDS)
	elif _push_left > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, 46.0 * delta)
	elif not _move.is_empty():
		# Lo scatto porta verso il nemico, poi ci si ferma sul colpo.
		var on: float = 1.0 if _move_time < _move.hit else 0.0
		var pace: float = _move.lunge * on * _room_ahead()
		var steer := _wish() * RUN_SPEED * (0.55 if _move.has("tilt") else 0.12)
		velocity = velocity.move_toward(facing * pace + steer * (1.0 - on * 0.6), ACCELERATION * 1.6 * delta)
	else:
		velocity = velocity.move_toward(_wish() * RUN_SPEED, ACCELERATION * delta)
		if _wish().length() > 0.2:
			facing = _wish().normalized()
	position = arena.keep_inside(position + velocity * delta, RADIUS, true)


## Quanto scatto serve: niente se il nemico è già addosso.
func _room_ahead() -> float:
	var best := 9.0
	for one: Dictionary in arena.targets():
		var gap: Vector3 = one.at - position
		gap.y = 0.0
		if gap.length() > 0.05 and facing.angle_to(gap) < 0.9:
			best = minf(best, gap.length() - one.radius)
	return clampf((best - 0.9) / 1.4, 0.0, 1.0) if best < 6.0 else 0.45


func _animate(delta: float) -> void:
	visual.face(atan2(facing.x, facing.z))
	var hand := visual.bones().global_transform * visual.bones().get_bone_global_pose(visual.bones().find_bone(Hero.HAND))
	_trail.feed(hand * Vector3(0.0, 0.45, 0.0), hand * Vector3(0.0, 1.5, 0.0), delta)
	(_ring.material_override as ShaderMaterial).set_shader_parameter("ready", 1.0 - _dodge_wait / DODGE_WAIT if not is_dodging() else 0.0)
	_ring.visible = is_alive() and not posing
	_lamp.light_energy = 1.1 + (1.2 + 0.5 * sin(Time.get_ticks_msec() * 0.012) if is_fury_ready() else 0.0)
	if is_fury_ready() and randf() < delta * 26.0:
		arena.fx.ember(position + Vector3.UP * 0.4, 0.6, 1, Fx.COLD, 3.0, 0.7, 0.10)
	if not is_alive():
		visual.set_base(&"Death_A_Pose")
		return
	var speed := velocity.length()
	if speed > 1.0 and _push_left <= 0.0 and _wish().length() > 0.1:
		visual.set_base(&"Running_A", 1.7 * clampf(speed / RUN_SPEED, 0.5, 1.0))
		_step_wait -= delta
		if _step_wait <= 0.0 and not is_dodging():
			_step_wait = 0.26
			Sound.play(&"step", -18.0, 0.18)
	else:
		visual.set_base(&"Idle_A")


func _dress() -> void:
	var swinging := _move == HAMMER or _move == FURY
	visual.attach(Hero.HAND, Arthur.HAMMER if swinging else Arthur.SWORD)
	if swinging:
		visual.clear(Hero.BACK)
	else:
		visual.attach(Hero.BACK, Arthur.HAMMER, Arthur.HAMMER_ON_BACK)


## Un cerchietto ai piedi: dice dove sei nella confusione e quando la schivata è pronta.
func _build_ring() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.2
	_ring.mesh = plane
	_ring.position.y = 0.12
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = preload("res://arena/feet.gdshader")
	look.render_priority = 1
	_ring.material_override = look
	add_child(_ring)
