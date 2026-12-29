class_name Gate
extends StaticBody3D
## Grata che occupa 2 x 4 unità, con l'origine in basso al centro. Si apre quando arriva `open_flag`.

const RISE := 3.8
const OPEN_SECONDS := 0.8
const CLOSE_SECONDS := 0.22

@export var open_flag := ""
@export var starts_open := false

var is_open := false

var _tween: Tween

@onready var _bars: Node3D = $Bars
@onready var _solid: CollisionShape3D = $Solid


func _ready() -> void:
	if starts_open or (open_flag != "" and GameState.has_flag(open_flag)):
		is_open = true
		_solid.disabled = true
		_bars.position.y = RISE
	GameState.flag_set.connect(_on_flag_set)


func bars_height() -> float:
	return _bars.position.y


func open() -> void:
	if is_open:
		return
	is_open = true
	_solid.set_deferred("disabled", true)
	Sound.play(&"gate_open")
	_move(RISE, OPEN_SECONDS, Tween.TRANS_SINE)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_solid.set_deferred("disabled", false)
	_move(0.0, CLOSE_SECONDS, Tween.TRANS_QUAD)
	_tween.tween_callback(func() -> void:
		Sound.play(&"gate_close")
		SideCamera.shake_from(self, 0.25, 0.25))


func _on_flag_set(id: String) -> void:
	if id == open_flag:
		open()


func _move(height: float, seconds: float, curve: Tween.TransitionType) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_bars, "position:y", height, seconds).set_trans(curve).set_ease(Tween.EASE_IN)
