class_name WaterGauge
extends Control
## Tre tacche accanto ai cuori: dove sta l'acqua adesso. I colori sono quelli di fasce e campane; le onde,
## tre, due o una, lo dicono anche a chi i colori non li distingue.

const BAR := Vector2(44, 13)
const GAP := 3.0
const EDGE := 5.0
const ARROW := 13.0
const DARK := Color(0.05, 0.03, 0.10)
const POINTER := Color(0.75, 1.0, 0.98)

var _time := 0.0


## Tutto ciò che disegna, sullo schermo.
func area() -> Rect2:
	return Rect2(global_position - Vector2.ONE * EDGE, Vector2(BAR.x + ARROW, BAR.y * 3.0 + GAP * 2.0) + Vector2.ONE * EDGE * 2.0)


## La tacca accesa: il livello chiamato dalle campane.
func shown() -> int:
	return GameState.water


## Dove punta la freccia, fra 0 e 2: segue l'acqua vera mentre si muove.
func arrow() -> float:
	if Water.here() == null:
		return shown()
	var top := Water.HEIGHTS[0]
	return clampf((top - Water.here().level) / (top - Water.HEIGHTS[2]) * 2.0, 0.0, 2.0)


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-Vector2.ONE * EDGE, area().size), Color(DARK, 0.5))
	var moving := Water.here() != null and Water.here().is_moving()
	for i in 3:
		var box := Rect2(Vector2(0.0, i * (BAR.y + GAP)), BAR)
		var here := i == shown()
		var color := Water.COLORS[i]
		draw_rect(box, Color(DARK, 0.75))
		if here:
			draw_rect(box, Color(color, 0.55 + 0.45 * sin(_time * 14.0) if moving else 1.0))
		draw_rect(box, Color(color, 0.95 if here else 0.5), false, 1.5)
		for k in 3 - i:
			var wave := PackedVector2Array()
			for n in 13:
				wave.append(box.position + Vector2(7.0 + n * 2.5, BAR.y / 2.0 + (k - (2 - i) / 2.0) * 3.8 + sin(n * 1.05)))
			draw_polyline(wave, Color(DARK, 1.0) if here else Color(color, 0.75), 1.3, true)
	var y := arrow() * (BAR.y + GAP) + BAR.y / 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(BAR.x + 3, y), Vector2(BAR.x + ARROW, y - 6), Vector2(BAR.x + ARROW, y + 6)]), POINTER)
