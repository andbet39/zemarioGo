class_name Backdrop
extends Node3D
## Cielo, sole, lago e colosso. Il sole è fermo da cent'anni: solo il finale lo fa tramontare.
## Da quel momento le stanze del mondo sono di notte. Il mattino si vede solo nell'alba e nel titolo di chi l'ha aspettata.

const NIGHT_SUN := 0.55
## Nelle stanze la luna è più forte che nel finale: deve disegnare i bordi di chi si muove al buio.
const ROOM_MOON := 1.25
const ROOM_HAZE := 0.12
const ROOM_FOG_DENSITY := 0.003
## I nemici stanno anche su questo livello di luce: di notte una luna di fronte li stacca dal fondo.
const ENEMY_LAYER := 4
const ENEMY_MOON := 0.85
const MOONLIGHT := Color(0.46, 0.58, 1.0)
const NIGHT_FILL := Color(0.4, 0.5, 1.0)
const NIGHT_FOG := Color(0.07, 0.09, 0.26)
## Nel browser non c'è la nebbia che si accende al sole: la imita quella semplice, più densa e calda.
const WEB_FOG := Color(0.62, 0.25, 0.34)
const WEB_FOG_DENSITY := 0.0095
const NIGHT_AMBIENT := Color(0.24, 0.3, 0.7)
const DAWN_SUN := Color(1.0, 0.80, 0.56)
const DAWN_AMBIENT := Color(0.55, 0.62, 0.92)
const DAWN_FOG := Color(0.86, 0.66, 0.62)
## Il sole del mattino è più debole di quello del tramonto e l'aria più pulita, altrimenti il colosso si perde nel chiarore.
const DAWN_LIGHT := 0.3
const DAWN_HAZE := 0.25
const DAWN_FOG_DENSITY := 0.0022

## Dove sta il lago di sempre, rispetto al fondale.
const LAKE := -1.4
## Dove sta dopo che è suonata la prima ora.
const LAKE_LOW := -4.4
## La riva di fango che si scopre sotto le colline lontane quando il lago scende: comincia poco sopra il suo pelo.
const MUD_TOP := -1.3
const MUD_COLOR := Color(0.10, 0.08, 0.17)

## Per le torri: fra le altezze `x` e `y` della telecamera lo sfondo sale con lei, fino a `z`. Da lassù, se no, il
## pavimento nasconderebbe il lago.
@export var climb := Vector3.ZERO

## Notte e mattino che gli shader stanno mostrando: i parametri globali non si possono rileggere.
static var shown_night := 0.0
static var shown_dawn := 0.0

## Da 0 (tramonto) a 1 (notte).
var night := 0.0:
	set(value):
		night = value
		_apply()

## Da 0 (tramonto) a 1 (mattino). La notte lo copre: si vede man mano che lei se ne va.
var dawn := 0.0:
	set(value):
		dawn = value
		_apply()

var _day := {}
var _low := 0.0
var _nod: Tween
var _mud: Array[MeshInstance3D] = []

@onready var _sun: DirectionalLight3D = $Sun
@onready var _fill: DirectionalLight3D = $Fill
@onready var _world: WorldEnvironment = $WorldEnvironment


func _ready() -> void:
	if is_simple_renderer():
		_world.environment = _world.environment.duplicate()
		_world.environment.volumetric_fog_enabled = false
		_world.environment.fog_light_color = WEB_FOG
		_world.environment.fog_density = WEB_FOG_DENSITY
	$FarBeam.visible = GameState.has_flag("faro/acceso")
	if get_parent() is Room and night_in(get_parent()):
		settle_night()
	if get_parent() is Room and GameState.has_flag(StarSky.BELL):
		set_lake(LAKE_LOW)
	_low = position.y
	set_process(climb.z != 0.0)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		position.y = _low + climb.z * smoothstep(climb.x, climb.y, camera.global_position.y)


## Vero dopo che il mattino non è venuto.
static func is_night() -> bool:
	return GameState.has_flag("notte")


## Le missioni sono sempre di notte, anche avviate da sole nell'editor.
static func night_in(room: Room) -> bool:
	return is_night() or room != null and Places.of_room(room.scene_file_path) != ""


## Vero nel browser, dove Godot usa un motore grafico più semplice.
static func is_simple_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Porta il lago a un'altra quota, misurata dal fondale. Lago e immagine capovolta si muovono insieme:
## lo specchio sta a metà fra i due mondi.
func set_lake(height: float) -> void:
	if _mud.is_empty():
		_bare_the_shore()
	$Lake.position.y = height
	$Reflection.position.y = height * 2.0
	for mud in _mud:
		# Solo la parte fuori dall'acqua: quella sotto, nello specchio, spunterebbe in cielo.
		var tall := maxf(MUD_TOP - height, 0.01)
		mud.scale.y = tall
		mud.position.y = MUD_TOP - tall / 2.0


## Il lago si ritira piano fino alla quota della prima ora.
func lower_lake(seconds: float) -> void:
	create_tween().tween_method(set_lake, $Lake.position.y, LAKE_LOW, seconds).set_trans(Tween.TRANS_SINE)


## Il colosso si sveglia e guarda le stelle.
func gaze(seconds: float) -> void:
	for giant: Colossus in find_children("*", "Colossus", true, false):
		giant.gaze(seconds)


## Gli isolotti resterebbero a mezz'aria, e sotto le colline serve una riva.
func _bare_the_shore() -> void:
	for side in ["Far", "Reflection"]:
		var far := get_node(side)
		if far.has_node("Islets"):
			far.get_node("Islets").free()
		var box := BoxMesh.new()
		box.size = Vector3(520, 1, 4)
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.albedo_color = MUD_COLOR
		var mud := MeshInstance3D.new()
		mud.mesh = box
		mud.material_override = look
		mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mud.position = Vector3(40, 0, -106)
		far.add_child(mud)
		_mud.append(mud)


func _exit_tree() -> void:
	if night > 0.0:
		_show_night(0.0)
	if dawn > 0.0:
		_show_dawn(0.0)


## Mattino fermo, per il titolo: il cielo si calcola una volta sola.
func settle_dawn() -> void:
	dawn = 1.0
	_world.environment.sky.process_mode = Sky.PROCESS_MODE_QUALITY


## Notte ferma: il cielo si calcola una volta sola e il colosso dorme già.
func settle_night() -> void:
	night = 1.0
	_world.environment.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	_world.environment.volumetric_fog_density = ROOM_FOG_DENSITY
	_sun.light_energy = ROOM_MOON
	_sun.light_volumetric_fog_energy = ROOM_HAZE
	for giant: Colossus in find_children("*", "Colossus", true, false):
		if GameState.has_flag(StarSky.BELL):
			giant.sleep = 0.0
			giant.gaze_up = 1.0
		else:
			giant.sleep = 1.0
	add_child(_enemy_moon())
	add_child(StarField.new())


func _enemy_moon() -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.name = "EnemyMoon"
	moon.rotation_degrees = Vector3(-32, -28, 0)
	moon.light_color = Color(0.78, 0.86, 1.0)
	moon.light_energy = ENEMY_MOON
	moon.light_cull_mask = ENEMY_LAYER
	moon.light_volumetric_fog_energy = 0.0
	moon.light_specular = 0.35
	return moon


## Il colosso apre gli occhi per un istante, poi torna a dormire.
func wink(seconds: float) -> void:
	for giant: Colossus in find_children("*", "Colossus", true, false):
		giant.wink(seconds)


static func _show_night(value: float) -> void:
	shown_night = value
	RenderingServer.global_shader_parameter_set(&"dusk_night", value)


static func _show_dawn(value: float) -> void:
	shown_dawn = value
	RenderingServer.global_shader_parameter_set(&"dusk_dawn", value)


## Il colosso abbassa la testa e chiude gli occhi, lui e il suo riflesso.
func put_colossus_to_sleep(seconds: float) -> void:
	_move_colossus(1.0, seconds)


## Rialza la testa e riapre gli occhi.
func wake_colossus(seconds: float) -> void:
	_move_colossus(0.0, seconds)


func _move_colossus(sleep: float, seconds: float) -> void:
	# Chi salta la scena a metà del gesto ne comincia un altro: il primo non deve riportarlo indietro.
	if _nod != null:
		_nod.kill()
	_nod = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for giant: Colossus in find_children("*", "Colossus", true, false):
		_nod.tween_property(giant, "sleep", sleep, seconds)


func _apply() -> void:
	if _day.is_empty():
		_world.environment = _world.environment.duplicate()
		var air := _world.environment
		# Il cielo cambia a ogni fotogramma: i riflessi devono seguirlo senza ricalcoli lunghi.
		air.sky = air.sky.duplicate()
		air.sky.radiance_size = Sky.RADIANCE_SIZE_256
		air.sky.process_mode = Sky.PROCESS_MODE_REALTIME
		_day = {
			"sun": _sun.light_energy, "sun_color": _sun.light_color, "fill": _fill.light_energy, "fill_color": _fill.light_color,
			"fog": air.fog_light_color, "ambient": air.ambient_light_color, "haze": _sun.light_volumetric_fog_energy,
			"fog_density": air.fog_density,
		}
	_show_night(night)
	_show_dawn(dawn)
	var morning := dawn * (1.0 - night)
	# Il sole si spegne mentre passa l'orizzonte, poi la stessa luce torna azzurra: è la luna.
	var gone := smoothstep(0.1, 0.6, night)
	var moon := smoothstep(0.6, 1.0, night)
	_sun.light_energy = _day.sun * lerpf(1.0, DAWN_LIGHT, morning) * (1.0 - gone) + NIGHT_SUN * moon
	_sun.light_color = _day.sun_color.lerp(DAWN_SUN, morning).lerp(MOONLIGHT, smoothstep(0.55, 0.65, night))
	_sun.light_volumetric_fog_energy = _day.haze * lerpf(1.0, DAWN_HAZE, morning) * (1.0 - gone)
	_fill.light_energy = _day.fill
	_fill.light_color = _day.fill_color.lerp(NIGHT_FILL, night)
	_world.environment.fog_light_color = _day.fog.lerp(NIGHT_FOG, night).lerp(DAWN_FOG, morning)
	_world.environment.fog_density = lerpf(_day.fog_density, DAWN_FOG_DENSITY, morning)
	_world.environment.ambient_light_color = _day.ambient.lerp(NIGHT_AMBIENT, night).lerp(DAWN_AMBIENT, morning)
