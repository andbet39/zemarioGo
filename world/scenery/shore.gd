@tool
class_name Shore
extends MeshInstance3D
## Riva erbosa dietro il piano di gioco, che scende dolcemente nel lago.

const MATERIAL := preload("res://world/scenery/materials/painted.tres")
const COLORS := [Color("33503f"), Color("3f5c44"), Color("2c4640"), Color("4a5c44")]
const CLIFF := Color("1a1228")

@export var width := 120.0:
	set(value):
		width = value
		_rebuild()
@export var depth := 13.0:
	set(value):
		depth = value
		_rebuild()
@export var drop := 1.6:
	set(value):
		drop = value
		_rebuild()
@export var random_seed := 3:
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
	noise.frequency = 0.06
	var columns := int(width / 2.0)
	var lines := 7
	var grid: Array[PackedVector3Array] = []
	for j in lines + 1:
		var line := PackedVector3Array()
		var share := float(j) / lines
		for i in columns + 1:
			var x := i * 2.0
			var reach := depth * (1.0 + noise.get_noise_1d(x) * 0.7)
			var y := -drop * share * share + (noise.get_noise_2d(x * 2.0, share * 60.0) * 0.45 if j > 0 else 0.0)
			line.append(Vector3(x + (random.randf_range(-0.5, 0.5) if j > 0 else 0.0), y, -reach * share))
		grid.append(line)
	for j in lines:
		for i in columns:
			painter.triangle(grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], Vector3.UP, COLORS[random.randi() % COLORS.size()])
			painter.triangle(grid[j][i], grid[j + 1][i + 1], grid[j + 1][i], Vector3.UP, COLORS[random.randi() % COLORS.size()])
	painter.quad(Vector3(0, 0, 0), Vector3(width, 0, 0), Vector3(width, -8, 0), Vector3(0, -8, 0), Vector3.BACK, CLIFF)
	mesh = painter.commit()
	material_override = MATERIAL
