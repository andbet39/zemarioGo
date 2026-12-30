extends Node3D
## Tutti gli effetti dell'arena. Le forme vengono da Blender, il movimento dagli shader: qui si dice solo cosa, dove e quanto.
##
## Freddo è l'eroe, caldo è il nemico: azzurro e bianco non fanno mai male.

const Swarm := preload("res://arena/fx/swarm.gd")
const NOISE := preload("res://assets/arena/noise.png")
const CRACK := preload("res://assets/arena/crack.png")
const BITS := preload("res://assets/arena/bits.glb")
const LANCE := preload("res://assets/arena/lance.glb")
const METEOR := preload("res://assets/arena/meteor.glb")
const FLAME := preload("res://arena/fx/flame.gdshader")
const METEOR_LOOK := preload("res://arena/fx/meteor.gdshader")

const COLD := Color(0.30, 0.72, 1.0)
const ICE := Color(0.75, 0.93, 1.0)
const FIRE := Color(1.0, 0.45, 0.10)
const BLOOD := Color(1.0, 0.20, 0.06)
const GOLD := Color(1.0, 0.78, 0.30)
const DUST := Color(0.115, 0.095, 0.135)
const LAMPS := 3

## Il tempo degli effetti: rallenta e si ferma con il gioco.
var now := 0.0

var sparks: Swarm
var embers: Swarm
var souls: Swarm
var chips: Swarm
var bones: Swarm
var skulls: Swarm
var fire: Swarm
var smoke: Swarm
var shocks: Swarm
var cracks: Swarm
var slashes: Swarm
var lances: Array[Swarm] = []

var _swarms: Array[Swarm] = []
var _lamps: Array[OmniLight3D] = []
var _lamp_left: Array[float] = []
var _lamp_seconds: Array[float] = []
var _lamp_power: Array[float] = []
var _falling: Array[Dictionary] = []
var _rocks: Array[MeshInstance3D] = []
var _rock_look := ShaderMaterial.new()


func _ready() -> void:
	var noise := {"noise": NOISE}
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 2.0
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	var bits := _meshes(BITS)
	sparks = _swarm(card, preload("res://arena/fx/spark.gdshader"), 640, 4)
	embers = _swarm(card, preload("res://arena/fx/ember.gdshader"), 220, 4)
	souls = _swarm(card, preload("res://arena/fx/ember.gdshader"), 96, 5, {"homing": 1.0, "energy": 2.4})
	chips = _swarm(bits["Chip"], preload("res://arena/fx/piece.gdshader"), 200, 0, {"hot": 1.0})
	bones = _swarm(bits["Bone"], preload("res://arena/fx/piece.gdshader"), 120, 0)
	skulls = _swarm(bits["Skull"], preload("res://arena/fx/piece.gdshader"), 20, 0)
	fire = _swarm(_ball(), preload("res://arena/fx/fireball.gdshader"), 72, 0, noise)
	smoke = _swarm(card, preload("res://arena/fx/smoke.gdshader"), 110, 1, noise)
	shocks = _swarm(flat, preload("res://arena/fx/shock.gdshader"), 24, 0, noise)
	cracks = _swarm(flat, preload("res://arena/fx/crack.gdshader"), 14, -3, {"crack": CRACK})
	slashes = _swarm(_crescent(), preload("res://arena/fx/slash.gdshader"), 16, 3, noise)
	var kinds := _meshes(LANCE)
	for key: String in kinds:
		lances.append(_swarm(kinds[key], preload("res://arena/fx/lance.gdshader"), 26, 0))
	for lance in lances:
		lance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in LAMPS:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 11.0
		lamp.omni_attenuation = 1.3
		lamp.light_energy = 0.0
		add_child(lamp)
		_lamps.append(lamp)
		_lamp_left.append(0.0)
		_lamp_seconds.append(1.0)
		_lamp_power.append(0.0)
	_rock_look.shader = METEOR_LOOK
	_rock_look.set_shader_parameter("noise", NOISE)


func _process(delta: float) -> void:
	now += delta
	for swarm in _swarms:
		swarm.tick(now)
	for i in LAMPS:
		_lamp_left[i] = maxf(_lamp_left[i] - delta, 0.0)
		var left := _lamp_left[i] / _lamp_seconds[i]
		_lamps[i].light_energy = _lamp_power[i] * left * left
	_rock_look.set_shader_parameter("now", now)
	for i in range(_falling.size() - 1, -1, -1):
		_fall(_falling[i], delta)
		if _falling[i].left <= 0.0:
			_falling[i].rock.visible = false
			_falling[i].land.call()
			_falling.remove_at(i)


# --- Un effetto per volta ---

## Una spruzzata di scintille attorno a `way`; `spread` 1 è in ogni direzione.
func spark(at: Vector3, way: Vector3, count: int, tint: Color, speed := 12.0, spread := 0.6, size := 0.10, seconds := 0.45) -> void:
	for i in count:
		var fly := (way.normalized() * (1.0 - spread * 0.5) + _any() * spread).normalized() * speed * randf_range(0.35, 1.2)
		sparks.add(now, seconds * randf_range(0.5, 1.3), at, fly, size * randf_range(0.6, 1.3), tint.lerp(Color.WHITE, randf() * 0.3), 16.0, 2.2)


func ember(at: Vector3, radius: float, count: int, tint := FIRE, up := 2.4, seconds := 2.0, size := 0.09) -> void:
	for i in count:
		var off := _any() * radius
		off.y = absf(off.y) * 0.5
		embers.add(now + randf() * 0.25, seconds * randf_range(0.6, 1.3), at + off, Vector3(randf_range(-1, 1), up * randf_range(0.4, 1.4), randf_range(-1, 1)), size * randf_range(0.5, 1.6), tint, -0.6, 0.7)


func dust(at: Vector3, count: int, size := 0.8, speed := 3.0, tint := DUST, seconds := 0.9) -> void:
	for i in count:
		var a := TAU * (i + randf()) / count
		var way := Vector3(sin(a), 0.0, cos(a))
		smoke.add(now, seconds * randf_range(0.7, 1.2), at + way * size * 0.4 + Vector3.UP * 0.25, way * speed * randf_range(0.6, 1.2) + Vector3.UP * randf_range(0.3, 1.1), size * randf_range(0.7, 1.2), tint * randf_range(0.85, 1.2), -0.3, 2.6, randf_range(-0.8, 0.8))


func shock(at: Vector3, radius: float, tint: Color, seconds := 0.5) -> void:
	shocks.add(now, seconds, Vector3(at.x, 0.12 + randf() * 0.03, at.z), Vector3.ZERO, radius, tint)


func crack(at: Vector3, radius: float, tint := FIRE, seconds := 4.0) -> void:
	cracks.add(now, seconds, Vector3(at.x, 0.05 + randf() * 0.015, at.z), Vector3.ZERO, radius, tint)


## Schegge di pavimento.
func debris(at: Vector3, count: int, speed := 8.0, size := 0.32, way := Vector3.ZERO) -> void:
	for i in count:
		var fly := (_any() * Vector3(1, 0, 1) + way) * speed * randf_range(0.3, 0.9) + Vector3.UP * speed * randf_range(0.5, 1.25)
		chips.add(now, randf_range(1.2, 2.2), at + Vector3.UP * 0.1, fly, size * randf_range(0.4, 1.4), Color.WHITE, 22.0, 0.0, randf_range(4, 14))


## Uno scheletro che va in pezzi.
func shatter(at: Vector3, way: Vector3, power := 7.0) -> void:
	for i in 6:
		var fly := way * power * randf_range(0.4, 1.1) + _any() * 3.2 + Vector3.UP * randf_range(2.0, 6.5)
		bones.add(now, randf_range(1.0, 1.9), at + Vector3.UP * randf_range(0.2, 1.3) + _any() * 0.25, fly, randf_range(0.55, 1.0), Color.WHITE, 21.0, 0.0, randf_range(8, 20))
	skulls.add(now, 2.3, at + Vector3.UP * 1.5, way * power * randf_range(0.5, 1.0) + Vector3.UP * randf_range(5.0, 8.5), 1.0, Color.WHITE, 21.0, 0.0, randf_range(8, 15))
	dust(at + Vector3.UP * 0.5, 3, 0.55, 2.0, Color(0.22, 0.21, 0.25), 0.5)


## Esplosione: lampo, palle di fuoco, fumo, scintille, onda e crepe.
func explode(at: Vector3, size: float, lit := true) -> void:
	var ground := Vector3(at.x, 0.0, at.z)
	fire.add(now, 0.55, at + Vector3.UP * size * 0.25, Vector3.UP * 1.5, size * 0.78, Color.WHITE, 0.0, 1.0)
	for i in 5:
		var a := TAU * (i + randf() * 0.7) / 5.0
		var way := Vector3(sin(a), randf_range(0.2, 0.9), cos(a))
		fire.add(now + randf() * 0.05, randf_range(0.42, 0.75), at + way * size * 0.32, way * size * 2.3, size * randf_range(0.34, 0.55), Color.WHITE, -2.0, 4.0)
	dust(ground, 6, size * 0.55, size * 2.0, Color(0.055, 0.035, 0.055), 1.2)
	spark(at, Vector3.UP, roundi(10 + size * 5), FIRE, 7.0 + size * 3.2, 0.95, 0.12, 0.6)
	ember(at, size * 0.7, roundi(size * 4), FIRE, 3.0)
	shock(at, size * 1.7, FIRE, 0.42)
	if size > 1.5:
		crack(at, size * 1.25, FIRE, 3.2)
		debris(ground, roundi(size * 3), 6.0 + size, 0.26)
	if lit:
		flash(at + Vector3.UP * 1.5, FIRE, 5.0, 0.4, 5.0 + size * 2.5)


## Un fendente. `turn` è la direzione, `tilt` l'inclinazione, `flip` il verso, `arc` quanto gira.
func slash(at: Vector3, turn: float, tilt: float, flip: float, radius: float, tint: Color, arc := 3.4, seconds := 0.26, wide := 0.62) -> void:
	slashes.add(now, seconds, at, Vector3(turn, tilt, flip), radius, tint, arc, wide)


## Una fila di lance da `from` lungo `way`: `after` è quando sbuca la prima, `pace` i secondi fra una e l'altra.
func lance_row(from: Vector3, way: Vector3, length: float, pace := 0.018, stay := 0.9, wide := 0.9) -> void:
	var side := way.cross(Vector3.UP)
	var steps := roundi(length / 0.95)
	for i in steps:
		var t := float(i) / maxi(steps - 1, 1)
		var size := lerpf(0.62, 1.12, t) * randf_range(0.85, 1.12)
		var at := from + way * (0.6 + i * 0.95) + side * randf_range(-wide, wide) * 0.55
		if Vector2(at.x, at.z).length() < 13.6:
			lances[i % lances.size()].plant(now + i * pace, stay + t * 0.12, Vector3(at.x, 0.0, at.z), way * 0.28, size, randf() * TAU)


## Una corona di lance attorno a un punto.
func lance_ring(at: Vector3, radius: float, count: int, size := 0.9, stay := 0.8) -> void:
	for i in count:
		var a := TAU * (i + randf() * 0.4) / count
		var way := Vector3(sin(a), 0.0, cos(a))
		lances[i % lances.size()].plant(now + randf() * 0.05, stay * randf_range(0.85, 1.1), Vector3(at.x, 0.0, at.z) + way * radius, way * 0.45, size * randf_range(0.7, 1.15), randf() * TAU)


## Le anime di chi è caduto tornano all'eroe.
func soul(at: Vector3, count: int, tint := COLD) -> void:
	for i in count:
		souls.add(now + i * 0.03, randf_range(0.55, 0.85), at + Vector3.UP * 0.9, _any() * 3.0 + Vector3.UP * 3.0, randf_range(0.16, 0.26), tint, 0.0, 2.0)


func soul_target(at: Vector3) -> void:
	souls.look.set_shader_parameter("target", at)


## Una luce che si accende e si spegne: si usa la più scarica.
func flash(at: Vector3, tint: Color, power: float, seconds: float, reach := 11.0) -> void:
	var best := 0
	for i in LAMPS:
		if _lamps[i].light_energy < _lamps[best].light_energy:
			best = i
	_lamps[best].position = at
	_lamps[best].light_color = tint
	_lamps[best].omni_range = reach
	_lamp_power[best] = power
	_lamp_left[best] = seconds
	_lamp_seconds[best] = seconds


## Un pezzo di sole che cade su `at` fra `seconds` secondi, poi chiama `land`.
func meteor(at: Vector3, seconds: float, size: float, land: Callable) -> void:
	var rock: MeshInstance3D = null
	for old in _rocks:
		if not old.visible:
			rock = old
			break
	if rock == null:
		rock = MeshInstance3D.new()
		rock.mesh = _meshes(METEOR)["Meteor"]
		rock.material_override = _rock_look
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)
		_rocks.append(rock)
	rock.visible = false
	rock.scale = Vector3.ONE * size
	var from := at + Vector3(randf_range(-7, 7), 26.0, randf_range(-15, -6))
	_falling.append({"rock": rock, "from": from, "to": at + Vector3.UP * 0.4, "left": seconds, "size": size, "land": land, "puff": 0.0})


const FALL := 0.62

func _fall(one: Dictionary, delta: float) -> void:
	one.left -= delta
	if one.left > FALL:
		return
	var rock: MeshInstance3D = one.rock
	rock.visible = true
	var t := 1.0 - maxf(one.left, 0.0) / FALL
	rock.position = one.from.lerp(one.to, t * t * 0.45 + t * 0.55)
	rock.rotate_x(delta * 9.0)
	rock.rotate_z(delta * 5.0)
	one.puff -= delta
	if one.puff <= 0.0:
		one.puff = 0.035
		var back: Vector3 = (one.from - one.to).normalized()
		fire.add(now, 0.42, rock.position + back * one.size * 0.7, back * 5.0, one.size * 0.85, Color.WHITE, 0.0, 1.0)
		spark(rock.position, back, 2, FIRE, 9.0, 0.5, 0.12, 0.5)


## Via tutto ciò che cade: lo scontro è finito.
func clear_sky() -> void:
	for one in _falling:
		one.rock.visible = false
	_falling.clear()


## Un assaggio di ogni effetto sotto la dissolvenza, minuscolo: così il browser prepara ogni shader prima dello scontro.
func warm_up(at: Vector3) -> void:
	for swarm in _swarms:
		swarm.add(now, 0.5, at, Vector3.ZERO, 0.002, Color.WHITE, 1.0, 0.0)
	meteor(at, 0.3, 0.002, func() -> void: pass)
	flash(at, FIRE, 0.01, 0.5, 40.0)


# --- Forme ---

func _swarm(shape: Mesh, shader: Shader, count: int, priority: int, values := {}) -> Swarm:
	var swarm := Swarm.new(shape, shader, count, priority, values)
	add_child(swarm)
	_swarms.append(swarm)
	return swarm


static func _any() -> Vector3:
	return Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()


static func _meshes(scene: PackedScene) -> Dictionary:
	var out := {}
	var root := scene.instantiate()
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		out[String(part.name)] = part.mesh
	root.free()
	return out


static func _ball() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 11
	return ball


## Una falce piatta: UV.x lungo l'arco, UV.y dal dentro al filo. Le misure le dà lo shader.
static func _crescent() -> Mesh:
	var steps := 40
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for i in steps + 1:
		for k in 5:
			points.append(Vector3.ZERO)
			uvs.append(Vector2(float(i) / steps, k / 4.0))
	for i in steps:
		for k in 4:
			var a := i * 5 + k
			index.append_array([a, a + 5, a + 1, a + 1, a + 5, a + 6])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shape
