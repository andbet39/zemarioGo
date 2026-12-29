@tool
class_name Ridge
extends MeshInstance3D
## Profilo di colline sfaccettate, per lo sfondo lontano.

const MATERIAL := preload("res://world/scenery/materials/painted.tres")

@export var width := 300.0:
	set(value):
		width = value
		_rebuild()
@export var height := 14.0:
	set(value):
		height = value
		_rebuild()
@export var step := 7.0:
	set(value):
		step = maxf(value, 0.5)
		_rebuild()
@export var color := Color("3a2748"):
	set(value):
		color = value
		_rebuild()
@export var random_seed := 1:
	set(value):
		random_seed = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	var painter := MeshPainter.new()
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var noise := FastNoiseLite.new()
	noise.seed = random_seed
	noise.frequency = 0.012
	var rows: Array[PackedVector3Array] = []
	var columns := int(width / step) + 1
	for row in 4:
		var line := PackedVector3Array()
		for i in columns:
			var x := (i - columns / 2.0) * step
			var top := height * (0.45 + 0.75 * absf(noise.get_noise_1d(x) * 2.0))
			var share: float = [1.0, 0.62, 0.28, -0.15][row]
			var jitter := random.randf_range(-0.3, 0.3) * step if row > 0 else 0.0
			line.append(Vector3(x + jitter, top * share + (random.randf_range(-0.08, 0.08) * height if row < 3 else 0.0), row * step * 0.8))
		rows.append(line)
	for row in 3:
		for i in columns - 1:
			var outward := Vector3(0, 0.6, 1)
			painter.triangle(rows[row][i], rows[row][i + 1], rows[row + 1][i + 1], outward, color.lightened(random.randf() * 0.12))
			painter.triangle(rows[row][i], rows[row + 1][i + 1], rows[row + 1][i], outward, color.darkened(random.randf() * 0.15))
	mesh = painter.commit()
	material_override = MATERIAL
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
