class_name StarField
extends Node3D
## Le stelle raccolte, nel cielo dietro le stanze di notte: ferme sullo schermo come la luna, e capovolte nel lago.

## Più lontano di ogni montagna, così colosso e faro le coprono.
const FAR := 240.0
## Il lago copre ciò che è già disegnato dietro di lui: di tanto la copia si finge più vicina, per venire subito dopo.
const AFTER_LAKE := 140.0
## Il perno del cielo che gira: così alto che le stelle scorrono di lato, senza tramontare né uscire subito in cima.
const POLE := Vector2(0.0, 60.0)
const STAR_SIZE := 3.4
## Le figure sono disegnate per 16:9: su uno schermo più stretto si avvicinano, altrimenti quelle ai lati non si vedrebbero.
const FULL_ASPECT := 16.0 / 9.0
## Le linee si fermano prima di toccare le stelle.
const LINE_GAP := 2.2
const LINE_WIDTH := 0.09
const LINE_LIGHT := 0.4
const FULL_LINE_WIDTH := 0.16
const FULL_LINE_LIGHT := 1.0

## La stella appena presa sale davanti a noi, poi si allontana verso il suo posto.
const RISE_HEIGHT := 5.0
const RISE_SIZE := 1.1
const RISE_SECONDS := 0.55
const AWAY_SECONDS := 0.9

const CORNERS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]

## Resta sempre in vita: se sparisse con l'ultima stella, il browser ricompilerebbe il programma a ogni stanza.
static var look := _look()

## Quanto si vedono: 0 = spente. Con `turn`, i gradi di cui il cielo è girato, serve all'alba.
var strength := 1.0:
	set(value):
		strength = value
		_material.set_shader_parameter(&"strength", value)
var turn := 0.0:
	set(value):
		turn = value
		_sky.basis = Basis(place(POLE) / FAR, deg_to_rad(turn))
		_mirror.basis = Basis.FLIP_Y * _sky.basis

var _lit: Array[String] = []
var _squeeze := 1.0
var _material: ShaderMaterial = look.duplicate()
var _sky := MeshInstance3D.new()
var _mirror := MeshInstance3D.new()


## Da gradi (destra, alto) al posto in cielo, a partire dalla telecamera. `squeeze` stringe verso il centro.
static func place(sky: Vector2, squeeze := 1.0) -> Vector3:
	var side := deg_to_rad(sky.x)
	var height := deg_to_rad(sky.y)
	return Vector3(sin(side) * cos(height) * squeeze, sin(height), -cos(side) * cos(height)).normalized() * FAR


## Una stella sola, larga due metri: quella che sale, e quella che prepara la scheda grafica.
static func star_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_star(tool, Vector3.ZERO, Basis.IDENTITY, 0.0)
	return tool.commit()


static func _look() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/scenery/shaders/star.gdshader")
	return material


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for sky: MeshInstance3D in [_sky, _mirror]:
		sky.material_override = _material
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sky)
	_mirror.sorting_offset = AFTER_LAKE
	turn = 0.0


func _ready() -> void:
	_lit.assign(StarSky.ids().filter(GameState.has_flag))
	_squeeze = _screen_squeeze()
	_build()
	_follow()


func _process(_delta: float) -> void:
	_follow()
	if _squeeze != _screen_squeeze():
		_squeeze = _screen_squeeze()
		_build()


func _screen_squeeze() -> float:
	var size := get_viewport().get_visible_rect().size
	return minf(size.x / size.y / FULL_ASPECT, 1.0)


## Le stelle disegnate adesso.
func lit_ids() -> Array[String]:
	return _lit.duplicate()


## Una stella appena presa lascia `from`, si alza e va ad accendersi al suo posto.
func rise(id: String, from: Vector3) -> void:
	var star := MeshInstance3D.new()
	star.mesh = star_mesh()
	star.material_override = look
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	star.top_level = true
	star.position = from
	star.scale = Vector3.ONE * RISE_SIZE
	add_child(star)
	var top := from + Vector3(0.0, RISE_HEIGHT, 0.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(star, "position", top, RISE_SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_method(_send_away.bind(star, top, _place_of(id)), 0.0, 1.0, AWAY_SECONDS).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(star.queue_free)
	tween.tween_callback(_light.bind(id))


## Direzione e grandezza cambiano per come si vedono a schermo: andando dritta così lontano, dopo un istante
## sarebbe già piccola come le altre. La telecamera intanto si muove, e il posto in cielo con lei.
func _send_away(way: float, star: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var start := from - global_position
	var distance := lerpf(start.length(), FAR, way)
	star.position = global_position + start.normalized().slerp(to / FAR, way) * distance
	star.scale = Vector3.ONE * distance * lerpf(RISE_SIZE / start.length(), STAR_SIZE / FAR, way)


func _light(id: String) -> void:
	_lit.append(id)
	_build()


func _follow() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.get_global_transform_interpolated().origin


func _place_of(id: String) -> Vector3:
	var constellation: Dictionary = StarSky.LIST[StarSky.constellation_of(id)]
	for star: Dictionary in constellation.stars:
		if star.id == id:
			return place(constellation.sky + star.spot * constellation.scale, _squeeze)
	return Vector3.ZERO


## Rifà la maglia: tutte le stelle accese e le linee fra due di loro.
func _build() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for constellation: Dictionary in StarSky.LIST.values():
		var ids: Array = constellation.stars.map(func(star: Dictionary) -> String: return star.id)
		var spots: Array = ids.map(_place_of)
		var full := ids.all(_lit.has)
		for i in ids.size():
			if ids[i] in _lit:
				_add_star(tool, spots[i], Basis.looking_at(spots[i]) * STAR_SIZE, fposmod(i * 0.37 + spots[i].x * 0.71, 1.0))
		for line: Array in constellation.lines:
			if ids[line[0]] in _lit and ids[line[1]] in _lit:
				_add_line(tool, spots[line[0]], spots[line[1]], full)
	_sky.mesh = tool.commit()
	_mirror.mesh = _sky.mesh


static func _add_star(tool: SurfaceTool, at: Vector3, frame: Basis, beat: float) -> void:
	for corner in CORNERS:
		tool.set_uv(corner)
		tool.set_color(Color(beat, 0.0, 0.0))
		tool.add_vertex(at + frame * Vector3(corner.x, corner.y, 0.0))


static func _add_line(tool: SurfaceTool, from: Vector3, to: Vector3, full: bool) -> void:
	var middle := (from + to) / 2.0
	var half := (to - from) / 2.0
	half -= half.normalized() * LINE_GAP
	var side := half.cross(middle).normalized() * (FULL_LINE_WIDTH if full else LINE_WIDTH)
	for corner in CORNERS:
		tool.set_uv(corner)
		tool.set_color(Color(0.0, FULL_LINE_LIGHT if full else LINE_LIGHT, 0.0))
		tool.add_vertex(middle + half * corner.x + side * corner.y)
