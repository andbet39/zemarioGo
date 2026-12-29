class_name HeartRow
extends Control
## La vita dell'eroe: ogni cuore vale due punti. Disegnata senza immagini.

const SIZE := 38.0
const STEP := 45.0
const FULL := Color(1.0, 0.47, 0.5)
const SHINE := Color(1.0, 0.82, 0.8)
const EMPTY := Color(0.16, 0.08, 0.2, 0.85)
const EDGE := Color(0.05, 0.02, 0.08, 0.95)

var points := 6
var max_points := 6

var _time := 0.0
var _shake := 0.0
var _pop := 0.0


## Cuori pieni, mezzi e vuoti.
func counts() -> Vector3i:
	return Vector3i(points / 2, points % 2, (max_points - points) / 2)


func show_life(p_points: int, p_max: int) -> void:
	if p_points < points:
		_shake = 1.0
	elif p_points > points or p_max > max_points:
		_pop = 1.0
	points = p_points
	max_points = p_max
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var low := points <= 2 and points > 0
	if _shake > 0.0 or _pop > 0.0 or low:
		_shake = maxf(_shake - delta * 2.5, 0.0)
		_pop = maxf(_pop - delta * 2.0, 0.0)
		queue_redraw()


func _draw() -> void:
	var beat := maxf(sin(_time * 7.0), 0.0) * 0.12 if points <= 2 else 0.0
	for i in max_points / 2:
		var filled := clampi(points - i * 2, 0, 2)
		var at := Vector2(i * STEP + SIZE / 2.0, SIZE / 2.0)
		at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 7.0
		var grow := 1.0 + (beat if filled > 0 else 0.0) + _pop * 0.35 * sin(_pop * PI)
		_heart(at, SIZE * 0.5 * grow + 3.5, EDGE, 2)
		_heart(at, SIZE * 0.5 * grow, EMPTY, 2)
		if filled > 0:
			_heart(at, SIZE * 0.5 * grow, FULL.lerp(Color.WHITE, _shake * 0.7), filled)
			draw_circle(at + Vector2(-0.45, -0.38) * SIZE * 0.5 * grow, SIZE * 0.085, SHINE)


## `half`: 2 il cuore intero, 1 solo la metà sinistra.
func _heart(at: Vector2, radius: float, color: Color, half: int) -> void:
	var shape := PackedVector2Array()
	for k in 33:
		var t := PI + TAU * k / 32.0 if half == 2 else PI + PI * k / 32.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		shape.append(at + Vector2(x, y) / 16.0 * radius)
	draw_colored_polygon(shape, color)
