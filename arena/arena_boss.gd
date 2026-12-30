extends Node3D
## Il boss provvisorio dell'arena: uno scheletro ingrandito. Tutto ciò che fa male è annunciato da un segno; toccarlo non ferisce.
##
## I segni sono sempre quelli. Cambiano ordine e combinazioni, entro regole fisse:
## - ogni segno esce una volta prima che uno si ripeta, e mai due volte di fila;
## - una combinazione lascia sempre un posto sicuro raggiungibile.

signal tick(delta: float)
signal defeated
signal phase_changed(phase: int)
signal stunned(on: bool)

const Mark := preload("res://arena/mark.gd")
const MODEL := preload("res://KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Warrior.glb")
const AXE := preload("res://KayKit_Adventurers_2.0_FREE/Assets/gltf/axe_2handed.gltf")
const EYES := preload("res://world/scenery/materials/enemy_eyes.tres")
const DUST := preload("res://visual/fx/dust.tscn")
const STARS := preload("res://visual/fx/stars.tscn")

const RADIUS := 1.1
const SIZE := 1.75
const POINTS := 110
const PHASES := 3
const WALK_SPEED := 4.4
## Quanto si avvicina prima di attaccare, e per quanto tempo al massimo.
const CLOSE := 3.4
const CHASE_SECONDS := 1.7
const CIRCLE := 4.2
const CONE_REACH := 9.0
const CONE_HALF := deg_to_rad(52.0)
const CHARGE_HALF := 1.5
const CHARGE_SPEED := 27.0
const RING_SAFE := 3.7
const RING_REACH := 30.0
const STONE := 2.5
const STUN_SECONDS := 3.2
## Da scoperto ogni colpo vale doppio.
const STUN_FACTOR := 2
## Quanto prima dell'impatto comincia il gesto.
const SWING := 0.62

var arena: Node3D
var facing := Vector3.LEFT
var health := Health.new()
var visual := CharacterVisual.new()
var phase := 1
var open := false

var _bag: Array[StringName] = []
var _last := &""
var _stars: Node3D
var _pause := 0.0


func _ready() -> void:
	health.max_points = POINTS
	add_child(health)
	visual.model = MODEL
	visual.scale = Vector3.ONE * SIZE
	add_child(visual)
	visual.attach(Hero.HAND, AXE)
	for eyes: MeshInstance3D in visual.find_children("*_Eyes", "MeshInstance3D", true, false):
		eyes.material_override = EYES


func is_alive() -> bool:
	return health.points > 0


func _physics_process(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			visual.set_paused(false)
	var yaw := atan2(facing.x, facing.z)
	visual.turn_to(visual.rotation.y + wrapf(yaw - visual.rotation.y, -PI, PI))
	tick.emit(delta)


func take_hit(damage: int, _heavy: bool) -> bool:
	if not is_alive() or not arena.fighting:
		return false
	health.damage(damage * (STUN_FACTOR if open else 1))
	visual.flash()
	Sound.play(&"hit")
	_pause = 0.05
	visual.set_paused(true)
	if not is_alive():
		_die()
	return true


## Il ciclo dello scontro.
func fight() -> void:
	Sound.play(&"roar", 0.0, 0.0)
	await _wait(0.9)
	while _going():
		var now := clampi(PHASES - (health.points * PHASES - 1) / POINTS, 1, PHASES)
		if now > phase:
			phase = now
			await _next_phase()
			continue
		await _approach()
		if _going():
			await _attack(_draw())
		if _going():
			visual.set_base(&"Idle_A")
			await _wait([1.0, 0.8, 0.6][phase - 1])


func _going() -> bool:
	return is_alive() and arena.fighting


## Aspetta contando i passi di fisica; se il boss sparisce, chi aspetta sparisce con lui.
func _wait(seconds: float) -> void:
	while seconds > 0.0 and _going():
		seconds -= await tick


func _next_phase() -> void:
	phase_changed.emit(phase)
	visual.set_base(&"Idle_A")
	visual.play_action(&"Hit_B", 0.8)
	Sound.play(&"roar", 0.0, 0.0)
	arena.camera.shake(0.3, 0.7)
	await _wait(1.3)


## Un sacchetto: si pesca finché è vuoto, poi si rimescola.
func _draw() -> StringName:
	if _bag.is_empty():
		_bag = [&"cerchio", &"cono", &"carica", &"anello"]
		_bag.shuffle()
		if _bag.back() == _last:
			_bag.reverse()
	_last = _bag.pop_back()
	return _last


func _attack(kind: StringName) -> void:
	match kind:
		&"cerchio":
			await _leap()
			if phase >= 2 and _going():
				await _leap()
		&"cono":
			await _cleave(phase >= 2)
		&"carica":
			var hit_pillar := await _charge()
			if phase >= 2 and not hit_pillar and _going():
				await _charge()
		&"anello":
			await _quake(phase >= 2)


func _to_hero() -> Vector3:
	var gap: Vector3 = arena.hero.position - position
	gap.y = 0.0
	return gap


func _look_at_hero() -> void:
	if _to_hero().length() > 0.1:
		facing = _to_hero().normalized()


func _approach() -> void:
	var left := CHASE_SECONDS
	while left > 0.0 and _going() and _to_hero().length() > CLOSE:
		var delta: float = await tick
		left -= delta
		_look_at_hero()
		visual.set_base(&"Walking_A", 1.3)
		position = arena.keep_inside(position + facing * WALK_SPEED * (1.0 + 0.15 * (phase - 1)) * delta, RADIUS, false)
	visual.set_base(&"Idle_A")
	_look_at_hero()


## A ogni fase i segni si riempiono un po' più in fretta.
func _hurry(seconds: float) -> float:
	return seconds * [1.0, 0.92, 0.84][phase - 1]


func _mark(kind: Mark.Kind, at: Vector3, way: Vector3, reach: float, width: float, seconds: float, damage := 2) -> Mark:
	var mark := Mark.new()
	mark.kind = kind
	mark.at = Vector3(at.x, 0.0, at.z)
	mark.way = way
	mark.reach = reach
	mark.width = width
	mark.seconds = seconds
	mark.damage = damage
	arena.place(mark)
	return mark


## CERCHIO: salta dov'è l'eroe.
func _leap() -> void:
	_look_at_hero()
	var goal: Vector3 = arena.keep_inside(arena.hero.position, RADIUS, false)
	var seconds := _hurry(1.25)
	var mark := _mark(Mark.Kind.CERCHIO, goal, Vector3.BACK, CIRCLE, 0.0, seconds)
	_burst_hits(mark, goal)
	_stone_later()
	visual.play_action(&"Jump_Start", seconds - SWING)
	await _wait(seconds - SWING)
	if not _going():
		return
	Sound.play(&"leap")
	visual.set_base(&"Jump_Idle")
	var from := position
	var time := 0.0
	while time < SWING and _going():
		time += await tick
		var t := clampf(time / SWING, 0.0, 1.0)
		position = from.lerp(goal, t) + Vector3(0.0, 4.5 * sin(PI * t), 0.0)
	position = goal
	visual.set_base(&"Idle_A")
	visual.play_action(&"Jump_Land", 0.35)
	_slam(1.6)
	await _wait(0.45)


## CONO: un colpo largo davanti; dalla seconda fase anche alle spalle, subito dopo.
func _cleave(twice: bool) -> void:
	_look_at_hero()
	var way := facing
	var seconds := _hurry(1.15)
	var front := _mark(Mark.Kind.CONO, position, way, CONE_REACH, CONE_HALF, seconds)
	_burst_hits(front, position)
	_stone_later()
	await _swing(seconds, &"Attack_Warrior", 0.6)
	if not twice or not _going():
		return
	seconds = _hurry(0.95)
	facing = -way
	var back := _mark(Mark.Kind.CONO, position, -way, CONE_REACH, CONE_HALF, seconds)
	_burst_hits(back, position)
	await _swing(seconds, &"Attack_Warrior", 0.6)


## STRISCIA: carica. Contro una colonna resta stordito; restituisce vero se è successo.
func _charge() -> bool:
	_look_at_hero()
	var way := facing
	var stop: Dictionary = arena.charge_end(position, way, RADIUS)
	var length: float = stop.length
	var seconds := _hurry(1.1)
	var from := position
	var mark := _mark(Mark.Kind.STRISCIA, from, way, length + RADIUS, CHARGE_HALF, seconds)
	mark.linger = length / CHARGE_SPEED
	# Raschia il terreno.
	visual.set_base(&"Walking_A", 2.6)
	Sound.play(&"charge")
	await _wait(seconds)
	if not _going():
		return false
	visual.set_base(&"Running_A", 2.0)
	var done := 0.0
	while done < length and _going():
		done = minf(done + CHARGE_SPEED * float(await tick), length)
		position = from + way * done
		# Ferisce ciò che travolge, e solo dentro la striscia.
		var gap := _to_hero()
		if is_instance_valid(mark) and mark.contains(arena.hero.position) and absf(gap.dot(way)) < RADIUS + 0.5:
			arena.hero.take_hit(position - way, mark.damage)
	visual.set_base(&"Idle_A")
	if not _going():
		return false
	if stop.pillar == null:
		_slam(1.0)
		await _wait(0.7)
		return false
	arena.break_pillar(stop.pillar)
	Sound.play(&"rock_break")
	_slam(1.6)
	await _stun()
	return true


## ANELLO: tutta l'arena tranne i suoi piedi. Dalla seconda fase, subito dopo, i suoi piedi.
func _quake(twice: bool) -> void:
	_look_at_hero()
	var seconds := _hurry(1.75)
	var ring := _mark(Mark.Kind.ANELLO, position, Vector3.BACK, RING_REACH, RING_SAFE, seconds)
	_burst_hits(ring, position)
	arena.camera.zoom = 1.3
	await _swing(seconds, &"Attack_Hammer", 0.55)
	arena.camera.zoom = 1.0
	if not twice or not _going():
		return
	seconds = _hurry(1.1)
	var circle := _mark(Mark.Kind.CERCHIO, position, Vector3.BACK, RING_SAFE + 0.9, 0.0, seconds)
	_burst_hits(circle, position)
	await _swing(seconds, &"Attack_Hammer", 0.55)


## Il gesto finisce insieme al segno: `impact` è il punto della clip in cui l'arma arriva.
func _swing(seconds: float, clip: StringName, impact: float) -> void:
	visual.set_base(&"Idle_A")
	await _wait(seconds - SWING)
	if not _going():
		return
	visual.play_action(clip, SWING / impact, true)
	Sound.play(&"swing_heavy", -2.0)
	await _wait(SWING)
	if _going():
		_slam(1.3)
		await _wait(0.2)


## Terza fase: mentre attacca, una pietra cade dov'è l'eroe. Toglie la metà. Mai insieme all'anello.
func _stone_later() -> void:
	if phase < 3:
		return
	await _wait(0.5)
	if not _going():
		return
	var at: Vector3 = arena.hero.position
	var mark := _mark(Mark.Kind.CERCHIO, at, Vector3.BACK, STONE, 0.0, 1.15, 1)
	_burst_hits(mark, at)
	arena.drop_stone(at, 1.15)


func _burst_hits(mark: Mark, from: Vector3) -> void:
	mark.burst.connect(func() -> void:
		if mark.contains(arena.hero.position):
			arena.hero.take_hit(from, mark.damage))


func _stun() -> void:
	open = true
	stunned.emit(true)
	arena.camera.zoom = 0.8
	visual.play_action(&"Hit_B", 0.8)
	visual.set_base(&"Kneel")
	visual.position.y = -0.22 * SIZE
	_stars = STARS.instantiate()
	_stars.position.y = 3.6
	_stars.scale = Vector3.ONE * 1.4
	add_child(_stars)
	await _wait(STUN_SECONDS)
	open = false
	stunned.emit(false)
	arena.camera.zoom = 1.0
	visual.position.y = 0.0
	if is_instance_valid(_stars):
		_stars.queue_free()


func _slam(size: float) -> void:
	Sound.play(&"slam", -1.0)
	arena.camera.shake(0.28, 0.3)
	var dust: Node3D = DUST.instantiate()
	dust.position = position + Vector3(0.0, 0.2, 0.0)
	dust.scale = Vector3.ONE * size
	arena.add_child(dust)


func _die() -> void:
	open = false
	position.y = 0.0
	visual.position.y = 0.0
	if is_instance_valid(_stars):
		_stars.queue_free()
	visual.set_base(&"Death_A_Pose")
	visual.play_action(&"Death_A", 1.4)
	Sound.play(&"bones")
	defeated.emit()
