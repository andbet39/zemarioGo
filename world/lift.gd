class_name Lift
extends AnimatableBody3D
## Piattaforma larga 4 appesa a catene: va e viene tra dove si trova e `travel`, con una sosta ai due capi.
## L'origine è al centro della superficie.

@export var travel := Vector3(0, 6, 0)
@export var speed := 3.0
@export var wait_seconds := 1.6
## Parte del giro da cui comincia, da 0 a 1: per non averne due uguali vicine.
@export_range(0.0, 1.0) var phase := 0.0

var _start: Vector3
var _time := 0.0


func _ready() -> void:
	_start = position
	_time = phase * _lap()


func start_position() -> Vector3:
	return _start


## Secondi che restano alla sosta di partenza; 0 se è già in viaggio.
func time_to_leave() -> float:
	return maxf(wait_seconds - _time, 0.0)


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, _lap())
	var ride := _ride()
	var t := _time
	var along := 0.0
	if t < wait_seconds:
		along = 0.0
	elif t < wait_seconds + ride:
		along = (t - wait_seconds) / ride
	elif t < wait_seconds * 2.0 + ride:
		along = 1.0
	else:
		along = 1.0 - (t - wait_seconds * 2.0 - ride) / ride
	position = _start + travel * smoothstep(0.0, 1.0, along)


func _ride() -> float:
	return travel.length() / speed


func _lap() -> float:
	return (_ride() + wait_seconds) * 2.0
