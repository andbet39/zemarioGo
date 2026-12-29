class_name Health
extends Node
## Punti vita. Per l'eroe un punto vale mezzo cuore.

signal changed(points: int, max_points: int)
## Parte una volta sola, fino a reset().
signal died()

@export var max_points := 1

var points := 0


func _ready() -> void:
	points = max_points


func damage(n: int) -> void:
	if points <= 0:
		return
	_set_points(points - n)
	if points == 0:
		died.emit()


func heal(n: int) -> void:
	_set_points(points + n)


## Cambia il massimo; i punti in più di quello si perdono.
func set_max(value: int) -> void:
	max_points = value
	_set_points(points)


func reset() -> void:
	_set_points(max_points)


func _set_points(value: int) -> void:
	points = clampi(value, 0, max_points)
	changed.emit(points, max_points)
