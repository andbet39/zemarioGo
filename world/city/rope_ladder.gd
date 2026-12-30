class_name RopeLadder
extends Node3D
## Scala di assi appese a due corde. Finché manca `flag` è arrotolata in alto; poi le assi scendono, per sempre.
## L'origine è dov'è legata, `planks` sono le assi viste da lì, dalla più alta.

const PLANK := preload("res://assets/city/ladder_plank.glb")
const ROLL := preload("res://assets/city/barrel.glb")
const DROP_SECONDS := 0.45

@export var flag := ""
@export var planks: Array[Vector2] = []

var _roll: Node3D


func _ready() -> void:
	if is_down():
		_unroll(0.0)
		return
	_roll = ROLL.instantiate()
	_roll.scale = Vector3(0.7, 0.5, 0.5)
	_roll.position = Vector3(0.0, -0.1, -0.6)
	add_child(_roll)
	GameState.flag_set.connect(_on_flag)


func is_down() -> bool:
	return GameState.has_flag(flag)


func _on_flag(_id: String) -> void:
	if _roll != null and is_down():
		_roll.queue_free()
		_roll = null
		_unroll(DROP_SECONDS)


func _unroll(seconds: float) -> void:
	for i in planks.size():
		var plank := Ledge.new()
		plank.model = PLANK
		plank.position = Vector3(planks[i].x, planks[i].y, 0.0)
		add_child(plank)
		if seconds > 0.0:
			plank.position.y = 0.0
			create_tween().tween_property(plank, "position:y", planks[i].y, seconds * (i + 1)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
