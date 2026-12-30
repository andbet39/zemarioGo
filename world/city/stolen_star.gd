class_name StolenStar
extends Node3D
## Il furto dell'Approdo: un goblin afferra la stella sotto gli occhi di chi arriva e scappa, una volta sola.
## Si guarda e basta: la stella vera è nel Mercato. L'origine è a terra, dove sta il ladro.

const FLAG := "citta/ladro"
const GOBLIN := preload("res://assets/raiders/thief.glb")
const STAR := preload("res://world/scenery/shaders/star_near.gdshader")
const SIZE := 0.86
const SEEN_FROM := 8.0
const GRAB_SECONDS := 0.55
const SPEED := 9.5
const HOP := 1.6

## Dove passa, visto da qui; alla fine è sparito.
@export var way: Array[Vector2] = []

var _visual: RaiderVisual
var _star: MeshInstance3D
var _time := -1.0
var _step := 0
var _along := 0.0


func _ready() -> void:
	if GameState.has_flag(FLAG):
		queue_free()
		return
	_visual = RaiderVisual.new()
	_visual.model = GOBLIN
	_visual.scale = Vector3.ONE * SIZE
	add_child(_visual)
	_visual.set_facing(-1)
	_visual.set_base(&"Idle_B")
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 2.6
	var look := ShaderMaterial.new()
	look.shader = STAR
	_star = MeshInstance3D.new()
	_star.mesh = card
	_star.material_override = look
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.position = Vector3(-1.0, Star.HEIGHT, 0.0)
	add_child(_star)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.75, 0.85, 1.0)
	glow.light_energy = 2.4
	glow.position.z = 0.6
	_star.add_child(glow)


func is_running() -> bool:
	return _time >= GRAB_SECONDS


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if _time < 0.0:
		var hero := RoomManager.hero
		if is_instance_valid(hero) and hero.is_alive() and absf(hero.global_position.x - global_position.x) < SEEN_FROM:
			_time = 0.0
			_visual.play_action(&"PickUp", GRAB_SECONDS)
			Sound.play(&"goblin_laugh")
			GameState.set_flag(FLAG)
		return
	_time += delta
	if not is_running():
		return
	_run(delta)
	_star.position = _star.position.lerp(_visual.position + Star.ON_BACK, 1.0 - exp(-14.0 * delta))


func _run(delta: float) -> void:
	if _step >= way.size():
		queue_free()
		return
	var from := way[_step - 1] if _step > 0 else Vector2.ZERO
	var to := way[_step]
	_along = minf(_along + delta * SPEED / maxf(absf(to.x - from.x), 0.5), 1.0)
	var at := from.lerp(to, _along)
	var hops := from.y != to.y or _step > 0 and _step < way.size() - 1
	if hops:
		at.y += 4.0 * _along * (1.0 - _along) * HOP
	_visual.position = Vector3(at.x, at.y, 0.0)
	_visual.set_facing(1 if to.x > from.x else -1)
	_visual.set_base(&"Jump_Idle" if hops else &"Running_A", 1.0 if hops else 1.9)
	if _along >= 1.0:
		_along = 0.0
		_step += 1
		if _step < way.size():
			Sound.play(&"jump", -14.0, 0.2)
