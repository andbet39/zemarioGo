class_name GiantChain
extends Node3D
## Una delle tre catene che chiudono il cancello del Campanile. Spezzata da un argano lontano, la prima volta che si
## torna in Piazza la si vede cadere; poi resta a terra. L'origine è il gancio da cui pende.

const MODEL := preload("res://assets/city/giant_chain.glb")
## Si aggiunge al nome del progresso quando la si è vista cadere.
const SEEN := "_vista"
const WAIT_SECONDS := 0.9
const FALL_SECONDS := 0.7

@export var flag := ""
## Quanto scende, da terra in giù si nasconde.
@export var drop := 9.0
@export var tilt := 0.0

var _shape: Node3D


func _ready() -> void:
	_shape = MODEL.instantiate()
	_shape.rotation_degrees.z = tilt
	add_child(_shape)
	if not GameState.has_flag(flag):
		return
	if GameState.has_flag(flag + SEEN):
		_lie()
	else:
		RoomManager.room_changed.connect(_fall.unbind(1), CONNECT_ONE_SHOT)


func has_fallen() -> bool:
	return _shape.position.y < -0.5


func _lie() -> void:
	_shape.position.y = -drop
	_shape.rotation_degrees.z = 82.0


func _fall() -> void:
	GameState.set_flag(flag + SEEN)
	await get_tree().create_timer(WAIT_SECONDS).timeout
	if not is_inside_tree():
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_shape, "position:y", -drop, FALL_SECONDS)
	tween.tween_property(_shape, "rotation_degrees:z", 82.0, FALL_SECONDS)
	Sound.play(&"chain_break")
	await tween.finished
	SideCamera.shake_from(self, 0.35, 0.5)
