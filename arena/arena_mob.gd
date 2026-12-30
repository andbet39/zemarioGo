extends Node3D
## Uno scheletro dell'orda. Facile da solo: un colpo e va in pezzi. Chi vola addosso agli altri se li porta dietro.
##
## FANTE cammina e graffia, CORRIDORE scatta in linea retta, BRACE ha il fuoco dentro: colpito vola via e scoppia,
## e lo scoppio ferisce anche il boss.

signal fallen(mob: Node3D)

enum Kind { FANTE, CORRIDORE, BRACE }
enum State { SORGE, INSEGUE, COLPISCE, SCATTA, MICCIA, VOLA, ADORA }

const Fx := preload("res://arena/fx/fx.gd")
const Mark := preload("res://arena/mark.gd")
const SHADER := preload("res://arena/fx/mob.gdshader")
const COLORS := preload("res://KayKit_Skeletons_1.1_FREE/texture/skeleton_texture.png")
const MINION := preload("res://assets/arena/minion.glb")
const RUNNER := preload("res://assets/arena/runner.glb")
const MOVES := preload("res://assets/arena/horde_moves.glb")
const EYES := preload("res://world/scenery/materials/enemy_eyes.tres")
const RADIUS := 0.5
const SPEED: Array[float] = [3.5, 5.4, 5.0]
const RISE_SECONDS := 1.05
const CLAW_REACH := 1.35
const CLAW_SECONDS := 0.62
const DASH_LENGTH := 6.0
const DASH_SECONDS := 0.65
const DASH_SPEED := 17.0
const BLAST := 2.9
const FUSE := 0.85
const GRAVITY := 24.0

static var _moves: AnimationLibrary
static var _looks: Array[ShaderMaterial] = []
static var _lit: ShaderMaterial

var arena: Node3D
var kind := Kind.FANTE
var state := State.SORGE
var facing := Vector3.BACK
var velocity := Vector3.ZERO
var wait := 0.0

var _time := 0.0
var _way := Vector3.ZERO
var _mark: Mark
var _hit_done := false
var _player: AnimationPlayer
var _body: MeshInstance3D
var _turn := 0.0
var _flown: Array[Node3D] = []


static func moves() -> AnimationLibrary:
	if _moves == null:
		var scene: Node = MOVES.instantiate()
		_moves = (scene.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).get_animation_library(&"").duplicate()
		scene.free()
		for clip: StringName in [&"Barcollo", &"Volo", &"Adora"]:
			_moves.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return _moves


## I materiali sono di tutti: un'orda intera costa come uno solo.
static func looks() -> Array[ShaderMaterial]:
	if _looks.is_empty():
		for burning: float in [0.0, 0.0, 1.0, 1.0]:
			var look := ShaderMaterial.new()
			look.shader = SHADER
			look.set_shader_parameter("colors", COLORS)
			look.set_shader_parameter("noise", Fx.NOISE)
			look.set_shader_parameter("burning", burning)
			_looks.append(look)
		_lit = _looks[3]
	return _looks


func _ready() -> void:
	var root: Node3D = (MINION if kind == Kind.FANTE else RUNNER).instantiate()
	add_child(root)
	_body = root.find_child("Mob_Body", true, false)
	_body.material_override = looks()[kind]
	(root.find_child("Mob_Eyes", true, false) as MeshInstance3D).material_override = EYES
	_player = AnimationPlayer.new()
	root.add_child(_player)
	_player.add_animation_library(&"", moves())
	_player.play(&"Risveglio", 0.0, moves().get_animation(&"Risveglio").length / RISE_SECONDS)
	_turn = atan2(facing.x, facing.z)
	rotation.y = _turn
	wait = randf_range(0.0, 0.6)


func is_up() -> bool:
	return state != State.VOLA


func is_attacking() -> bool:
	return state in [State.COLPISCE, State.SCATTA, State.MICCIA]


func _process(delta: float) -> void:
	_time += delta
	wait -= delta
	match state:
		State.SORGE:
			if _time >= RISE_SECONDS:
				_go(State.INSEGUE)
		State.INSEGUE:
			_chase(delta)
		State.COLPISCE:
			if not _hit_done and _time >= CLAW_SECONDS:
				_hit_done = true
				Sound.play(&"swing", -13.0, 0.2)
				arena.fx.slash(position + Vector3.UP * 0.9, _turn, 0.2, 1.0, 1.7, Fx.BLOOD, 2.4, 0.2, 0.5)
			if _time >= 0.95:
				wait = randf_range(0.5, 1.2)
				_go(State.INSEGUE)
		State.SCATTA:
			_rush(delta)
		State.MICCIA:
			scale = Vector3.ONE * (1.0 + 0.10 * sin(_time * _time * 60.0) * _time)
			if _time >= FUSE:
				explode()
				return
		State.VOLA:
			_fly(delta)
			return
	_turn = lerp_angle(_turn, atan2(facing.x, facing.z), 1.0 - exp(-12.0 * delta))
	rotation.y = _turn


func _go(next: State) -> void:
	state = next
	_time = 0.0
	_hit_done = false
	match next:
		State.INSEGUE:
			_player.play(&"Barcollo", 0.15, randf_range(0.9, 1.1) * SPEED[kind] / 4.0)
		State.ADORA:
			_player.play(&"Adora", 0.2)
		State.COLPISCE:
			_player.play(&"Zampata", 0.08)
		State.MICCIA:
			_player.play(&"Adora", 0.1, 2.2)
		State.VOLA:
			_player.play(&"Volo", 0.05, 1.6)


func _chase(delta: float) -> void:
	var gap: Vector3 = arena.hero.position - position
	gap.y = 0.0
	var far := gap.length()
	if not arena.fighting or not arena.hero.is_alive():
		if arena.boss.is_alive():
			_go(State.ADORA)
		return
	if far > 0.1:
		facing = gap / far
	if kind == Kind.BRACE and far < 1.9:
		_mark = arena.mark(Mark.Kind.CERCHIO, position, Vector3.BACK, BLAST, 0.0, FUSE + 0.05, 0)
		_mark.smash = false
		_body.material_override = _lit
		Sound.play(&"fuse", -6.0)
		_go(State.MICCIA)
		return
	var ready: bool = wait <= 0.0 and arena.may_attack()
	if ready and kind == Kind.FANTE and far < 1.75:
		var at := position + facing * 0.95
		_mark = arena.mark(Mark.Kind.CERCHIO, at, facing, CLAW_REACH, 0.0, CLAW_SECONDS, 1)
		_mark.smash = false
		_go(State.COLPISCE)
		return
	if ready and kind == Kind.CORRIDORE and far < 6.0 and far > 2.0:
		_way = facing
		_mark = arena.mark(Mark.Kind.STRISCIA, position, _way, DASH_LENGTH, 0.75, DASH_SECONDS, 1, DASH_LENGTH / DASH_SPEED)
		_mark.smash = false
		_player.play(&"Zampata", 0.08, 0.9)
		_go_rush()
		return
	# Chi non può colpire gira attorno: non si accalcano tutti addosso.
	var way := facing
	if far < (3.0 if not ready else 1.3):
		way = facing.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 == 0 else -1.0) * 0.5 - facing * (0.4 if far < 2.2 else 0.0)
	velocity = velocity.lerp((way + arena.apart(self) * 1.3) * SPEED[kind], 1.0 - exp(-7.0 * delta))
	position = arena.keep_inside(position + velocity * delta, RADIUS, true)


func _go_rush() -> void:
	state = State.SCATTA
	_time = 0.0
	_hit_done = false


func _rush(delta: float) -> void:
	facing = _way
	if _time < DASH_SECONDS:
		return
	if not _hit_done:
		_hit_done = true
		Sound.play(&"arena_dash", -12.0, 0.2)
		arena.fx.dust(position, 4, 0.5, 2.0)
		arena.fx.slash(position + Vector3.UP * 0.9 + _way, _turn, 0.3, -1.0, 1.8, Fx.BLOOD, 2.6, 0.3, 0.5)
	position = arena.keep_inside(position + _way * DASH_SPEED * delta, RADIUS, true)
	if _time >= DASH_SECONDS + DASH_LENGTH / DASH_SPEED:
		wait = randf_range(1.2, 2.2)
		_go(State.INSEGUE)


## Colpito. Con poca forza va in pezzi dov'è; con tanta vola, e chi incontra vola con lui.
func hit(way: Vector3, force: float, up := 4.0) -> void:
	if state == State.VOLA:
		return
	if is_instance_valid(_mark) and not _mark.full:
		_mark.cancel()
	scale = Vector3.ONE
	if kind == Kind.BRACE:
		_body.material_override = _lit
		force = maxf(force, 14.0)
		up = maxf(up, 6.0)
	if force < 9.0:
		_break(way * force)
		return
	_go(State.VOLA)
	velocity = way * force + Vector3.UP * up


func _fly(delta: float) -> void:
	velocity.y -= GRAVITY * delta
	position += velocity * delta
	rotate_y(delta * 12.0)
	if kind == Kind.BRACE or randf() < delta * 30.0:
		arena.fx.ember(position + Vector3.UP, 0.4, 1, Fx.FIRE if kind == Kind.BRACE else Fx.COLD, 1.0, 0.5, 0.12)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	for other: Node3D in arena.mobs.duplicate():
		if other == self or other in _flown or not other.is_up() or other.state == State.SORGE and other._time < 0.5:
			continue
		if other.position.distance_to(position) < 1.35:
			_flown.append(other)
			arena.bowled(other)
			other.hit((flat.normalized() + (other.position - position).normalized() * 0.5).normalized(), flat.length() * 0.8, 5.0)
	var boss: Node3D = arena.boss
	if boss.is_alive() and Vector2(position.x - boss.position.x, position.z - boss.position.z).length() < boss.RADIUS + 0.7 and absf(position.y - boss.position.y) < 4.5:
		if kind == Kind.BRACE:
			explode()
		else:
			arena.hit_boss(22, 9.0, position + Vector3.UP, false)
			_break(-flat.normalized() * 4.0)
		return
	var out: bool = Vector2(position.x, position.z).length() > arena.RADIUS + 0.6
	if position.y <= 0.0 and not out and velocity.y < 0.0:
		if kind == Kind.BRACE:
			explode()
		else:
			position.y = 0.0
			_break(flat * 0.5)
	elif position.y < -9.0:
		# Caduto nella lava.
		arena.fx.ember(position, 1.0, 5)
		_leave()


func explode() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_mark):
		_mark.queue_free()
	var at := position
	_leave()
	arena.blast(at, BLAST)


func _break(way: Vector3) -> void:
	var power := way.length()
	arena.fx.shatter(position, way / power if power > 0.1 else Vector3.ZERO, clampf(power, 3.0, 11.0))
	Sound.play(&"bones", -7.0, 0.16)
	_leave()


func _leave() -> void:
	fallen.emit(self)
	queue_free()
