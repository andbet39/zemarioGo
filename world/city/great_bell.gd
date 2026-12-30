class_name GreatBell
extends Node3D
## La campana grande, in cima al campanile. La prima volta suona la prima ora: il lago si abbassa in tutto il regno e
## il colosso guarda le stelle. Dopo, svuota e riempie la torre. L'origine è il perno.

const FLAG := StarSky.BELL
const LINE := "Suonò la prima ora, dopo cent'anni."
const MODEL := preload("res://assets/city/great_bell.glb")
const REST_SECONDS := 0.5
const SWING := 0.30
## Dalla campana al lago che si muove, e quanto ci mette.
const LAKE_AFTER := 1.6
const LAKE_SECONDS := 4.0
const GAZE_SECONDS := 3.0
const WATCH_SECONDS := 9.0
const SIZE := Vector3(4.4, 4.6, 1.6)
## Quanto sta sopra il pavimento il perno.
const HANG := 5.9
const LIGHT_COLOR := Color(1.0, 0.78, 0.45)

@export var raft: TowerRaft

var _time := 100.0
var _model: Node3D

@onready var _light := OmniLight3D.new()


func _ready() -> void:
	_model = MODEL.instantiate()
	add_child(_model)
	_light.position = Vector3(0.0, -2.6, 3.4)
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 12.0
	_light.light_volumetric_fog_energy = 0.0
	add_child(_light)
	var zone := Hurtbox.new()
	zone.collision_layer = 16
	zone.collision_mask = 0
	zone.target = self
	var box := BoxShape3D.new()
	box.size = SIZE
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(0.0, SIZE.y / 2.0 - HANG, -position.z)
	zone.add_child(shape)
	add_child(zone)


func take_hit(hit: Hit) -> Hit.Result:
	if hit.type in [Hit.Type.ENEMY, Hit.Type.BLAST, Hit.Type.STOMP] or _time < REST_SECONDS:
		return Hit.Result.IGNORED
	_time = 0.0
	Sound.play(&"bell_great", 3.0, 0.0)
	SideCamera.shake_from(self, 0.2, 1.0)
	if GameState.has_flag(FLAG):
		raft.call_water()
	else:
		# Prima di tutto si salva: chi chiude il gioco adesso ha già finito.
		GameState.set_flag(FLAG)
		_first_hour()
	return Hit.Result.HURT


func _first_hour() -> void:
	var hero := RoomManager.hero
	hero.control_enabled = false
	hero.set_invulnerable(WATCH_SECONDS * 2.0)
	Sound.music(&"ending", 2.0)
	RoomManager.hud.show_lore(LINE)
	RoomManager.camera.pull_back(33.0, 2.0, 3.5)
	await get_tree().create_timer(LAKE_AFTER, false).timeout
	var backdrop: Backdrop = RoomManager.current_room.get_node("Backdrop")
	backdrop.lower_lake(LAKE_SECONDS)
	backdrop.gaze(GAZE_SECONDS)
	Sound.play(&"water_down")
	await get_tree().create_timer(WATCH_SECONDS - LAKE_AFTER, false).timeout
	RoomManager.hud.show_lore("")
	RoomManager.open_realm()


func _process(delta: float) -> void:
	_time += delta
	_model.rotation.z = SWING * exp(-_time * 0.35) * sin(_time * 2.6)
	_light.light_energy = 2.4 + 9.0 * exp(-_time * 0.9)
