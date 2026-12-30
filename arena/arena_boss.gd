extends Node3D
## Il Divoratore di Soli. Poche mosse, enormi, tutte annunciate dal segno a terra; toccarlo non ferisce.
##
## Ogni colpo riempie la barra della guardia: rotta quella crolla in ginocchio e tutto vale doppio.
## I suoi colpi travolgono anche i suoi scheletri, e gli scheletri lanciati addosso lo feriscono.

signal tick(delta: float)
signal defeated
signal phase_changed(phase: int)
signal opened(on: bool)

const Fx := preload("res://arena/fx/fx.gd")
const Mark := preload("res://arena/mark.gd")
const Trail := preload("res://arena/fx/trail.gd")
const MODEL := preload("res://assets/arena/devourer.glb")
const LOOK := preload("res://arena/fx/boss.gdshader")
const SUN := preload("res://arena/fx/sun.gdshader")
const FLAME := preload("res://arena/fx/flame.gdshader")
const BEAM := preload("res://arena/fx/beam.gdshader")
const NAME := "Il Divoratore di Soli"

const RADIUS := 1.5
const POINTS := 4600
const PHASES := 3
const GUARD := 100.0
const WALK_SPEED := 4.6
## Quanto si avvicina prima di attaccare, e per quanto tempo al massimo.
const CLOSE := 4.6
const CHASE_SECONDS := 1.5
const LOOPS: Array[StringName] = [&"Attesa", &"Passo", &"InAria", &"Turbine", &"Scoperto", &"Eclissi"]
const CHOP_REACH := 13.0
const CHOP_HALF := 1.45
const SWEEP_REACH := 6.6
const SWEEP_HALF := 1.35
const SLAM := 4.6
const WHIRL := 4.3
const WHIRL_SPEED := 5.2
const OPEN_SECONDS := 3.6
const STAR := 2.5

var arena: Node3D
var facing := Vector3.BACK
var health := Health.new()
var phase := 1
var open := false
var guard := GUARD
## Quanto brucia: sale a ogni fase.
var fury := 0.25
## Nelle scene comanda la regia.
var directed := false

var _root: Node3D
var _bones: Skeleton3D
var _player: AnimationPlayer
var _look := ShaderMaterial.new()
var _sun := ShaderMaterial.new()
var _flame := ShaderMaterial.new()
var _beam := ShaderMaterial.new()
var _sun_part: MeshInstance3D
var _beams := Node3D.new()
var _trail := Trail.new(Fx.FIRE)
var _lamp := OmniLight3D.new()
var _hit := 0.0
var _fury := 0.25
var _turn := 0.0
var _now := 0.0
var _marks: Array[Mark] = []
var _bag: Array[StringName] = []
var _last := &""
var _broken := false
var _dying := false
## Mentre salta o fluttua non può cadere: la guardia rotta aspetta che torni a terra.
var _steady := false
var _summon_wait := 0.0
var _step_wait := 0.0
var _axe := -1
var _chest := -1
var _axe_base := Vector3.ZERO
var _axe_tip := Vector3.ZERO


func _ready() -> void:
	health.max_points = POINTS
	add_child(health)
	_root = MODEL.instantiate()
	add_child(_root)
	_bones = _root.find_children("*", "Skeleton3D", true, false)[0]
	_player = _root.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in LOOPS:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for look: ShaderMaterial in [_look, _sun, _flame]:
		look.set_shader_parameter("noise", Fx.NOISE)
	_look.shader = LOOK
	_sun.shader = SUN
	_flame.shader = FLAME
	_beam.shader = BEAM
	_beam.render_priority = 6
	for part: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		part.extra_cull_margin = 14.0
		match String(part.name):
			"Boss_Sun":
				part.material_override = _sun
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_sun_part = part
			"Boss_Flame":
				part.material_override = _flame
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_:
				part.material_override = _look
	_axe = _bones.find_bone("handslot.r")
	_chest = _bones.find_bone("chest")
	# La lama nello spazio della mano: il manico corre in avanti nella posa di riposo.
	var rest := _bones.get_bone_global_rest(_axe)
	_axe_base = rest.affine_inverse() * (rest.origin + Vector3(0.0, 0.2, 1.3))
	_axe_tip = rest.affine_inverse() * (rest.origin + Vector3(0.0, 0.5, 3.75))
	add_child(_trail)
	# Una luce sola che copre tutta l'arena: nessun oggetto passa mai dal buio alla luce, e il browser non ricompila niente.
	_lamp.light_color = Color(1.0, 0.5, 0.18)
	_lamp.omni_range = 34.0
	_lamp.omni_attenuation = 1.7
	add_child(_lamp)
	_build_beams()
	_turn = atan2(facing.x, facing.z)
	play(&"Attesa")


func is_alive() -> bool:
	return health.points > 0


## Dopo la morte nessuna mossa rimasta a metà può rimetterlo in piedi.
func play(clip: StringName, blend := 0.12, speed := 1.0) -> void:
	if not _dying:
		_player.play(clip, blend, speed)


func clip_seconds(clip: StringName) -> float:
	return _player.get_animation(clip).length


func chest() -> Vector3:
	return _bones.global_transform * (_bones.get_bone_global_pose(_chest) * Vector3(0.0, 0.2, 0.0))


## Il centro della lama.
func blade() -> Vector3:
	return _bones.global_transform * (_bones.get_bone_global_pose(_axe) * _axe_base.lerp(_axe_tip, 0.6))


func _process(delta: float) -> void:
	_now += delta
	_turn = lerp_angle(_turn, atan2(facing.x, facing.z), 1.0 - exp(-9.0 * delta))
	rotation.y = _turn
	_hit = maxf(_hit - delta * 8.0, 0.0)
	_fury = lerpf(_fury, minf(fury + (0.35 if open else 0.0), 1.0), 1.0 - exp(-3.0 * delta))
	_summon_wait -= delta
	_look.set_shader_parameter("now", _now)
	_look.set_shader_parameter("hit", _hit)
	_look.set_shader_parameter("fury", _fury)
	_sun.set_shader_parameter("now", _now)
	_sun.set_shader_parameter("power", (1.0 + _fury * 0.5) * (0.92 + 0.08 * sin(_now * 6.0)))
	_flame.set_shader_parameter("now", _now)
	_flame.set_shader_parameter("power", 0.9 + _fury * 0.45)
	_beam.set_shader_parameter("now", _now)
	var hand := _bones.global_transform * _bones.get_bone_global_pose(_axe)
	_trail.feed(hand * _axe_base, hand * _axe_tip, delta)
	_lamp.global_position = chest() + facing * 1.2
	_lamp.light_energy = 1.6 + _fury * 1.8 + _hit
	if randf() < delta * (5.0 + 22.0 * _fury) and visible and is_alive():
		arena.fx.ember(chest() + Vector3.UP * randf_range(-1.0, 1.4), 0.9, 1, Fx.FIRE, 2.6, 1.3, 0.09)
	tick.emit(delta)


## Vero se il colpo è arrivato.
func take_hit(damage: int, weight: float) -> bool:
	if not is_alive() or not arena.fighting or directed:
		return false
	_hit = 1.0
	if not open:
		guard = maxf(guard - weight, 0.0)
		if guard <= 0.0:
			_broken = true
	health.damage(damage)
	if not is_alive():
		_trail.on = false
		_drop_marks()
		defeated.emit()
	return true


# --- Lo scontro ---

func fight() -> void:
	play(&"Attesa")
	await _wait(0.5)
	while _going():
		var now := clampi(PHASES - (health.points * PHASES - 1) / POINTS, 1, PHASES)
		if now > phase:
			phase = now
			await _next_phase()
			continue
		if _broken:
			await _collapse(OPEN_SECONDS)
			continue
		await _approach()
		if _going() and not _broken:
			await _attack(_pick())
		_trail.on = false
		if _going() and not _broken:
			play(&"Attesa", 0.2)
			await _wait([0.75, 0.55, 0.40][phase - 1])


func _going() -> bool:
	return is_alive() and arena.fighting


## Aspetta contando i fotogrammi. Falso se nel frattempo è finita, o se la guardia si è rotta.
func _wait(seconds: float) -> bool:
	while seconds > 0.0:
		seconds -= await tick
		if not _going() or _broken and not _steady:
			_trail.on = false
			return false
	return true


## Si pesca da un sacchetto; la prima mossa di ogni fase è quella nuova.
func _pick() -> StringName:
	if _summon_wait <= 0.0 and arena.mobs.size() <= 2 + phase:
		_summon_wait = 15.0
		return &"evoca"
	if _bag.is_empty():
		_bag = [&"mannaia", &"falciata", &"balzo"]
		if phase >= 2:
			_bag.append(&"turbine")
		if phase >= 3:
			_bag.append(&"eclissi")
		_bag.shuffle()
		if _bag.back() == _last:
			_bag.reverse()
	_last = _bag.pop_back()
	return _last


func _attack(kind: StringName) -> void:
	match kind:
		&"mannaia":
			await _chop()
		&"falciata":
			await _sweep()
		&"balzo":
			await _leap()
			if phase >= 3 and _going() and not _broken:
				await _leap()
		&"turbine":
			await _whirl()
		&"evoca":
			await _summon()
		&"eclissi":
			await _eclipse()


func _to_hero() -> Vector3:
	var gap: Vector3 = arena.hero.position - position
	gap.y = 0.0
	return gap


func _look_at_hero() -> void:
	if _to_hero().length() > 0.1:
		facing = _to_hero().normalized()


func _put(kind: Mark.Kind, at: Vector3, way: Vector3, reach: float, width: float, seconds: float, damage: int, linger := 0.0) -> Mark:
	var mark: Mark = arena.mark(kind, at, way, reach, width, seconds, damage, linger)
	_marks.append(mark)
	return mark


func _drop_marks() -> void:
	for mark in _marks:
		if is_instance_valid(mark) and not mark.full:
			mark.cancel()
	_marks.clear()


func _approach() -> void:
	var left := CHASE_SECONDS
	if _to_hero().length() <= CLOSE:
		_look_at_hero()
		return
	play(&"Passo", 0.15, 1.3)
	while left > 0.0 and _going() and not _broken and _to_hero().length() > CLOSE:
		var delta: float = await tick
		left -= delta
		_look_at_hero()
		_step_wait -= delta
		if _step_wait <= 0.0:
			_step_wait = 0.40
			Sound.play(&"stomp", -9.0, 0.1)
			arena.camera.shake(0.10)
			arena.fx.dust(position + facing * 0.8, 4, 0.6, 2.0)
		position = arena.keep_inside(position + facing * WALK_SPEED * (1.0 + 0.12 * (phase - 1)) * delta, RADIUS, false)


## La mannaia: la scure spacca il pavimento e le lance corrono in fila. Dalla seconda fase sono tre file.
func _chop() -> void:
	_look_at_hero()
	var speed := 1.0 + 0.12 * (phase - 1)
	play(&"Mannaia", 0.15, speed)
	Sound.play(&"arena_growl", -4.0, 0.1)
	var impact := 1.0 / speed
	var fan: Array[float] = [0.0]
	if phase > 1:
		fan.append_array([-0.62, 0.62])
	var marks: Array[Mark] = []
	for turn in fan:
		marks.append(_put(Mark.Kind.STRISCIA, position, facing.rotated(Vector3.UP, turn), CHOP_REACH, CHOP_HALF, impact, 2, 0.16))
	# Per un attimo segue ancora con gli occhi, poi il colpo è deciso.
	var left := impact * 0.35
	while left > 0.0:
		left -= get_process_delta_time()
		_look_at_hero()
		for i in marks.size():
			if is_instance_valid(marks[i]):
				marks[i].way = facing.rotated(Vector3.UP, fan[i])
				marks[i]._settle()
		if not await _wait(0.001):
			return _drop_marks()
	if not await _wait(impact * 0.65 - 0.14):
		return _drop_marks()
	_trail.on = true
	Sound.play(&"swing_heavy", -2.0)
	if not await _wait(0.14):
		return _drop_marks()
	var at := position + facing * 3.6
	Sound.play(&"arena_quake", 0.0)
	Sound.play(&"rock_break", -3.0)
	arena.fx.explode(at + Vector3.UP * 0.3, 2.0)
	arena.fx.crack(at, 4.6, Fx.FIRE, 4.5)
	arena.fx.debris(at, 16, 11.0, 0.42, facing * 0.5)
	for turn in fan:
		arena.fx.lance_row(position + facing * 1.6, facing.rotated(Vector3.UP, turn), CHOP_REACH - 1.6)
	arena.place.pulse(at)
	arena.camera.shake(0.85)
	arena.camera.kick(2.0)
	await _wait(0.12)
	_trail.on = false
	await _wait(0.65)


## Falciata, e dalla seconda fase il rovescio che torna indietro.
func _sweep() -> void:
	_look_at_hero()
	play(&"Falciata", 0.15)
	Sound.play(&"arena_growl", -5.0, 0.1)
	_put(Mark.Kind.CONO, position, facing, SWEEP_REACH, SWEEP_HALF, 0.80, 2)
	if not await _wait(0.68):
		return _drop_marks()
	_trail.on = true
	Sound.play(&"arena_scythe", -1.0)
	if not await _wait(0.12):
		return _drop_marks()
	_scythe(1.0)
	await _wait(0.2)
	_trail.on = false
	if phase == 1:
		await _wait(0.45)
		return
	if not await _wait(0.12):
		return
	play(&"Rovescio", 0.12)
	var turn := clampf(facing.signed_angle_to(_to_hero(), Vector3.UP), -0.9, 0.9)
	facing = facing.rotated(Vector3.UP, turn)
	_put(Mark.Kind.CONO, position, facing, SWEEP_REACH + 0.6, SWEEP_HALF + 0.2, 0.56, 2)
	if not await _wait(0.44):
		return _drop_marks()
	_trail.on = true
	Sound.play(&"arena_scythe", -1.0)
	if not await _wait(0.12):
		return _drop_marks()
	_scythe(-1.0)
	await _wait(0.2)
	_trail.on = false
	await _wait(0.4)


func _scythe(flip: float) -> void:
	arena.fx.slash(position + Vector3.UP * 1.1, atan2(facing.x, facing.z), 0.0, flip, SWEEP_REACH, Fx.FIRE, SWEEP_HALF * 2.2, 0.34, 0.55)
	for i in 5:
		var way := facing.rotated(Vector3.UP, (i / 4.0 - 0.5) * SWEEP_HALF * 1.7)
		arena.fx.spark(position + way * 5.2 + Vector3.UP * 0.3, way + Vector3.UP * 0.4, 6, Fx.FIRE, 13.0, 0.5)
		arena.fx.dust(position + way * 4.6, 2, 0.8, 4.0)
	arena.camera.shake(0.55)


## Il balzo: sparisce in alto e ricade dove il cerchio si è fermato.
func _leap() -> void:
	_look_at_hero()
	_steady = true
	play(&"Balzo", 0.12)
	Sound.play(&"arena_growl", -4.0, 0.1)
	var land := position
	await _wait(0.5)
	if not _going():
		_steady = false
		return
	Sound.play(&"leap", -1.0)
	arena.fx.dust(position, 10, 1.1, 6.0)
	arena.fx.debris(position, 10, 8.0, 0.35)
	arena.fx.crack(position, 3.0, Fx.FIRE, 2.5)
	arena.camera.shake(0.45)
	var from := position
	var air := 1.15 if phase < 3 else 0.95
	land = arena.keep_inside(arena.hero.position, 3.6, false)
	var mark := _put(Mark.Kind.CERCHIO, land, Vector3.BACK, SLAM, 0.0, air, 2)
	var left := air
	while left > 0.0 and _going():
		var delta: float = await tick
		left -= delta
		var t := 1.0 - maxf(left, 0.0) / air
		if t > 0.15 and _player.current_animation == &"Balzo":
			play(&"InAria", 0.15)
		if t < 0.5:
			# Per metà del volo il cerchio insegue ancora.
			land = land.move_toward(arena.keep_inside(arena.hero.position, 3.6, false), 7.0 * delta)
			if is_instance_valid(mark):
				mark.at = land
				mark._settle()
		position = from.lerp(land, smoothstep(0.0, 1.0, t))
		position.y = 9.0 * 4.0 * t * (1.0 - t) * (1.0 - t * 0.25)
		if (land - from).length() > 0.5:
			facing = (land - from).normalized()
	position = Vector3(land.x, 0.0, land.z)
	if _going():
		play(&"Schianto", 0.04)
		_impact(position, SLAM)
	_steady = false
	await _wait(0.7)


func _impact(at: Vector3, radius: float) -> void:
	Sound.play(&"arena_quake", 1.0)
	Sound.play(&"slam", -1.0)
	arena.fx.shock(at, radius * 2.0, Fx.FIRE, 0.55)
	arena.fx.shock(at, radius * 1.2, Fx.GOLD, 0.35)
	arena.fx.crack(at, radius * 1.25, Fx.FIRE, 5.0)
	arena.fx.lance_ring(at, radius * 0.82, 14, 1.0, 0.85)
	arena.fx.debris(at, 22, 12.0, 0.45)
	arena.fx.dust(at, 14, 1.4, 11.0)
	arena.fx.spark(at + Vector3.UP * 0.4, Vector3.UP, 40, Fx.FIRE, 17.0, 0.95, 0.13, 0.6)
	arena.fx.flash(at + Vector3.UP * 2.0, Fx.FIRE, 7.0, 0.45, 18.0)
	arena.place.pulse(at)
	arena.camera.shake(1.0)
	arena.camera.kick(3.0)
	arena.ripple(at)


## Il turbine: gira come una trottola e insegue, piano. Travolge i suoi. Alla fine gli gira la testa.
func _whirl() -> void:
	_look_at_hero()
	_steady = true
	play(&"TurbineVia", 0.15)
	Sound.play(&"arena_growl", -2.0, 0.1)
	var spin := 3.6 + 0.6 * (phase - 2)
	var mark := _put(Mark.Kind.CERCHIO, position, facing, WHIRL, 0.0, 0.8, 1, spin)
	mark.follow = self
	mark.follow_seconds = 99.0
	await _wait(0.75)
	play(&"Turbine", 0.08, 1.25)
	_trail.on = true
	var left := spin
	var beat := 0.0
	var speed := 0.0
	while left > 0.0 and _going():
		var delta: float = await tick
		left -= delta
		beat -= delta
		speed = move_toward(speed, WHIRL_SPEED + 0.6 * (phase - 2), 9.0 * delta)
		var way := _to_hero().normalized()
		position = arena.keep_inside(position + way * speed * delta, RADIUS, false)
		if beat <= 0.0:
			beat = 0.24
			Sound.play(&"arena_scythe", -7.0, 0.12)
			arena.camera.shake(0.18)
			arena.fx.slash(position + Vector3.UP * randf_range(0.6, 1.8), randf() * TAU, randf_range(-0.1, 0.1), 1.0, WHIRL, Fx.FIRE, TAU * 0.8, 0.3, 0.4)
			var edge := blade()
			arena.fx.spark(Vector3(edge.x, 0.3, edge.z), Vector3.UP, 7, Fx.GOLD, 11.0, 0.9)
			arena.fx.dust(position, 5, 0.9, 7.0)
	_trail.on = false
	_steady = false
	if is_instance_valid(mark):
		mark.queue_free()
	if _going():
		await _collapse(1.7, false)


## Pianta la scure e richiama i morti.
func _summon() -> void:
	play(&"Evocazione", 0.15)
	Sound.play(&"arena_growl", 0.0, 0.05)
	if not await _wait(0.7):
		return
	arena.fx.crack(position + facing * 1.5, 3.6, Fx.FIRE, 4.0)
	arena.fx.shock(position, 9.0, Fx.BLOOD, 0.8)
	arena.fx.debris(position + facing * 1.5, 8, 7.0, 0.3)
	arena.place.pulse(position)
	arena.camera.shake(0.45)
	Sound.play(&"slam", -4.0)
	if not await _wait(0.3):
		return
	arena.summon([5, 6, 7][phase - 1], [0.0, 0.34, 0.42][phase - 1])
	Sound.play(&"arena_raise", -2.0, 0.05)
	await _wait(1.0)


## L'eclissi: si solleva e il cielo cade a pezzi.
func _eclipse() -> void:
	_steady = true
	play(&"EclissiVia", 0.15)
	Sound.play(&"roar", -1.0, 0.0)
	arena.fx.shock(position, 8.0, Fx.GOLD, 0.8)
	var left := 1.1
	while left > 0.0 and _going():
		var delta: float = await tick
		left -= delta
		position.y = lerpf(1.6, 0.0, smoothstep(0.0, 1.0, left / 1.1))
	play(&"Eclissi", 0.2)
	left = 5.0
	var beat := 0.0
	var count := 0
	while left > 0.0 and _going():
		var delta: float = await tick
		left -= delta
		beat -= delta
		_look_at_hero()
		position.y = 1.6 + 0.25 * sin(left * 3.0)
		if beat <= 0.0:
			beat = 0.36
			count += 1
			var at: Vector3 = arena.hero.position + arena.hero.velocity * 0.45
			if count % 3 != 0:
				at = Vector3(randfn(0.0, 1.0), 0.0, randfn(0.0, 1.0)) * 5.5
			_star(at.limit_length(arena.RADIUS - 1.0))
	if _going():
		var mark := _put(Mark.Kind.CERCHIO, Vector3(position.x, 0.0, position.z), Vector3.BACK, SLAM, 0.0, 0.85, 2)
		mark.smash = true
		await _wait(0.6)
	if not _going():
		_steady = false
		return
	play(&"EclissiFine", 0.1)
	left = 0.2
	while left > 0.0:
		left -= await tick
		position.y = maxf(1.6 * left / 0.2, 0.0)
	position.y = 0.0
	if _going():
		_impact(position, SLAM)
	_steady = false
	await _wait(0.8)


func _star(at: Vector3) -> void:
	var seconds := 1.15
	var mark := _put(Mark.Kind.CERCHIO, at, Vector3.BACK, STAR, 0.0, seconds, 1)
	# Il segno può sparire prima che il sasso arrivi: allora cade senza scoppiare.
	var target: WeakRef = weakref(mark)
	arena.fx.meteor(at, seconds, 1.0, func() -> void:
		if target.get_ref() == null:
			return
		Sound.play(&"blast", -7.0, 0.15)
		arena.fx.explode(at + Vector3.UP * 0.4, 1.9)
		arena.camera.shake(0.35))


## In ginocchio. Se la guardia si è rotta è una festa: rallentatore, scintille, tutto vale doppio.
func _collapse(seconds: float, shattered := true) -> void:
	_drop_marks()
	_trail.on = false
	_broken = false
	open = true
	opened.emit(true)
	play(&"Crollo", 0.1)
	if shattered:
		Sound.play(&"shield_break", 1.0, 0.0)
		arena.guard_broken(chest())
	await _wait(0.85)
	if _going():
		play(&"Scoperto", 0.15)
	await _wait(seconds)
	open = false
	guard = GUARD * (1.0 + 0.25 * (phase - 1)) if shattered else guard
	_broken = false
	opened.emit(false)
	if not _going():
		return
	play(&"Rialzo", 0.12)
	await _wait(0.45)
	if shattered and _going():
		arena.fx.shock(position, 6.0, Fx.FIRE, 0.45)
		if _to_hero().length() < 5.0:
			arena.hero.shove(position, 17.0)
	await _wait(0.4)


func _next_phase() -> void:
	_drop_marks()
	_broken = false
	open = false
	guard = GUARD * (1.0 + 0.25 * (phase - 1))
	directed = true
	fury = [0.25, 0.6, 1.0][phase - 1]
	_bag = []
	_last = &""
	phase_changed.emit(phase)
	await roar()
	directed = false
	_bag.append(&"turbine" if phase == 2 else &"eclissi")
	_summon_wait = 0.0 if phase == 2 else 6.0


## Il ruggito: l'onda che spinge via tutto.
func roar() -> void:
	_steady = true
	_look_at_hero()
	play(&"Ruggito", 0.12)
	var left := 0.66
	while left > 0.0:
		left -= await tick
	Sound.play(&"arena_roar", 2.0, 0.0)
	arena.camera.shake(1.0)
	arena.ripple(chest())
	arena.place.pulse(position)
	for i in 3:
		arena.fx.shock(position, 9.0 + i * 3.0, [Fx.GOLD, Fx.FIRE, Fx.BLOOD][i], 0.6 + i * 0.22)
	arena.fx.explode(chest() + facing * 0.5, 1.6)
	arena.fx.dust(position, 14, 1.4, 14.0)
	arena.fx.ember(position, 4.0, 40, Fx.FIRE, 5.0, 2.2, 0.13)
	if arena.fighting:
		arena.hero.shove(position, 20.0)
	left = 1.15
	while left > 0.0:
		left -= await tick
		if randf() < 0.2:
			arena.camera.shake(0.35)
	_steady = false


# --- La fine ---

## Il sole che si libera: raggi dal petto, poi niente più ossa.
func fall_apart() -> void:
	play(&"Morte", 0.15)
	_dying = true
	_beams.visible = true
	create_tween().tween_method(func(v: float) -> void: _beam.set_shader_parameter("power", v), 0.0, 1.0, 1.6).set_delay(1.2)


func dissolve(seconds: float) -> void:
	_beams.visible = false
	_sun_part.visible = false
	create_tween().tween_method(func(v: float) -> void: _look.set_shader_parameter("gone", v), 0.12, 1.0, seconds)
	create_tween().tween_method(func(v: float) -> void: _flame.set_shader_parameter("power", v), 1.0, -1.0, seconds * 0.4)
	create_tween().tween_property(_lamp, "omni_attenuation", 6.0, seconds)
	await get_tree().create_timer(seconds, false).timeout
	visible = false


## I raggi partono dal sole nel petto e si aprono a ventaglio in tutte le direzioni.
func _build_beams() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		var way := Vector3(randfn(0, 1), randfn(0.2, 1), randfn(0, 1)).normalized()
		var side := way.cross(Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))).normalized()
		var long := randf_range(7.0, 14.0)
		var wide := randf_range(0.5, 1.3)
		var corners := [[-0.12, 0.2, 0.0, 0.0], [0.12, 0.2, 1.0, 0.0], [wide, long, 1.0, 1.0], [-0.12, 0.2, 0.0, 0.0], [wide, long, 1.0, 1.0], [-wide, long, 0.0, 1.0]]
		var tint := Color(randf(), 0, 0)
		for c: Array in corners:
			tool.set_color(tint)
			tool.set_uv(Vector2(c[2], c[3]))
			tool.add_vertex(way * c[1] + side * c[0])
	var rays := MeshInstance3D.new()
	rays.mesh = tool.commit()
	rays.material_override = _beam
	rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beams.add_child(rays)
	var holder := BoneAttachment3D.new()
	holder.bone_name = "chest"
	_bones.add_child(holder)
	holder.add_child(_beams)
	_beams.visible = false
