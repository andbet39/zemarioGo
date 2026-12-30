extends Camera3D
## Dall'alto e vicina durante lo scontro; bassa e in movimento nelle scene. I colpi la scuotono, quelli grandi la spingono dentro.

## Più a picco quando l'eroe è dietro al boss, così non lo copre.
const PITCH := deg_to_rad(54.0)
const STEEP := deg_to_rad(68.0)
const NEAREST := 22.5
const FARTHEST := 40.0
const MARGIN := 4.2
## Quanto il centro pende verso il boss.
const LEAN := 0.40
const HEAD := 3.4
const FOLLOW := 6.0
const ZOOM := 2.6
const FOV := 34.0
const CALM := 1.9

var arena: Node3D
## 1 normale, meno di 1 più vicino, più di 1 più largo.
var zoom := 1.0

## L'inquadratura della scena, e quanto pesa rispetto a quella dello scontro.
var shot_from := Vector3.ZERO
var shot_look := Vector3.ZERO
var shot_fov := 40.0
var shot_weight := 0.0

var _center := Vector3.ZERO
var _distance := 30.0
var _pitch := PITCH
var _trauma := 0.0
var _kick := 0.0
var _clock := 0.0
var _noise := FastNoiseLite.new()
var _glide: Tween


func _ready() -> void:
	fov = FOV
	far = 220.0
	_noise.frequency = 1.0
	_center = arena.hero.position.lerp(arena.boss.position, LEAN)
	_apply()


## `strength` da 0 a 1; si somma, così la confusione si sente.
func shake(strength: float) -> void:
	_trauma = minf(maxf(_trauma, strength * 0.6) + strength * 0.5, 1.0)


## Un colpo d'occhio in avanti.
func kick(degrees: float) -> void:
	_kick = maxf(_kick, degrees)


func cut(from: Vector3, look: Vector3, wide := 40.0) -> void:
	_stop()
	shot_from = from
	shot_look = look
	shot_fov = wide
	shot_weight = 1.0


func glide(from: Vector3, look: Vector3, wide: float, seconds: float) -> void:
	_stop()
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if shot_weight <= 0.01:
		shot_from = position
		shot_look = _center + Vector3.UP
		shot_fov = fov
		shot_weight = 1.0
	_glide.tween_property(self, "shot_from", from, seconds)
	_glide.tween_property(self, "shot_look", look, seconds)
	_glide.tween_property(self, "shot_fov", wide, seconds)


## Torna sullo scontro.
func release(seconds: float) -> void:
	_stop()
	_glide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_property(self, "shot_weight", 0.0, seconds)


func _stop() -> void:
	if _glide != null:
		_glide.kill()


func _process(delta: float) -> void:
	# Trema in tempo vero, anche mentre il gioco è fermo sul colpo.
	var real: float = delta / maxf(Engine.time_scale, 0.001)
	_clock += real
	_trauma = maxf(_trauma - real * CALM, 0.0)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-real * 8.0))
	# Il boss è alto cinque metri: visto da qui la testa sta più a nord dei piedi.
	var gap: Vector3 = arena.boss.position + Vector3(0.0, 0.0, -HEAD) - arena.hero.position
	gap.y = 0.0
	var behind := smoothstep(-1.0, 5.0, arena.boss.position.z - arena.hero.position.z) * smoothstep(9.0, 4.0, absf(gap.x))
	_pitch = lerpf(_pitch, lerpf(PITCH, STEEP, behind), 1.0 - exp(-3.0 * delta))
	var goal: Vector3 = arena.hero.position + gap * LEAN
	goal.y = 0.0
	_center = _center.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	var size := get_viewport().get_visible_rect().size
	var slope := tan(deg_to_rad(FOV / 2.0))
	var side := maxf(LEAN, 1.0 - LEAN)
	var wide := (absf(gap.x) * side + MARGIN) / (slope * size.x / size.y)
	var deep := (absf(gap.z) * side * sin(_pitch) + MARGIN) / slope
	var need := clampf(maxf(wide, deep), NEAREST, FARTHEST) * zoom
	_distance = lerpf(_distance, need, 1.0 - exp(-ZOOM * delta))
	_apply()


func _apply() -> void:
	var game := Transform3D(Basis(Vector3.RIGHT, -_pitch), _center + Vector3.UP + Vector3(0.0, sin(_pitch), cos(_pitch)) * _distance)
	var pose := game
	fov = FOV
	if shot_weight > 0.0:
		var scene := Transform3D(Basis.IDENTITY, shot_from).looking_at(shot_look)
		pose = game.interpolate_with(scene, shot_weight)
		fov = lerpf(FOV, shot_fov, shot_weight)
	fov = maxf(fov - _kick, 8.0)
	var power := _trauma * _trauma
	if power > 0.0:
		var t := _clock * 24.0
		var reach := 0.028 * (0.4 + 0.6 * (1.0 - shot_weight))
		pose.basis = pose.basis * Basis.from_euler(Vector3(_noise.get_noise_1d(t), _noise.get_noise_1d(t + 90.0), 1.6 * _noise.get_noise_1d(t + 180.0)) * power * reach * 1.6)
		pose.origin += Vector3(_noise.get_noise_1d(t + 300.0), _noise.get_noise_1d(t + 400.0), _noise.get_noise_1d(t + 500.0)) * power * 1.3
	transform = pose
