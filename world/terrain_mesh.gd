class_name TerrainMesh
extends RefCounted
## Aspetto dei blocchi di terreno: roccia con il bordo erboso, oppure muratura.
## Le coordinate sono quelle di TerrainBlock: x da 0 alla larghezza, y da 0 in giù,
## z dal retro (back) al fronte (front).

const ROCK := [Color("6a4a5c"), Color("5a3f56"), Color("755160"), Color("4b3650")]
const SOIL := Color("7d5145")
const ROCK_DEEP := Color("140f22")
const GRASS_COOL := Color("3f6350")
const GRASS_WARM := Color("728650")
const BRICK := [Color("5c6078"), Color("6a6c82"), Color("50546c"), Color("726c80")]
const SLAB := [Color("83839a"), Color("747890"), Color("8d8898")]
const MOSS := Color("55704e")
const BRICK_DEEP := Color("16162a")


static func grass(size: Vector2, back: float, front: float, seed_value: int) -> ArrayMesh:
	var painter := MeshPainter.new()
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.35
	_cliff(painter, random, noise, size, back, front)
	_grass_top(painter, random, noise, size, back, front)
	_grass_lip(painter, random, noise, size, back, front)
	return painter.commit()


static func dungeon(size: Vector2, back: float, front: float, seed_value: int) -> ArrayMesh:
	var painter := MeshPainter.new()
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	# Nucleo scuro: è la malta che si vede tra le pietre.
	var core := Vector3(size.x - 0.2, size.y - 0.2, front - back - 0.2)
	painter.chamfer_box(Vector3(size.x / 2.0, -size.y / 2.0, (front + back) / 2.0), core, 0.02, BRICK_DEEP, BRICK_DEEP)
	var rows := maxi(roundi((size.y - 0.35) / 0.82), 1)
	var row_height := (size.y - 0.35) / rows
	for row in rows:
		var y := -0.35 - row_height * (row + 0.5)
		var x := -random.randf_range(0.0, 0.8)
		while x < size.x:
			var width := random.randf_range(1.0, 2.0)
			var left := maxf(x, 0.0)
			var right := minf(x + width, size.x)
			if size.x - right < 0.45:
				right = size.x
			x = right
			if right - left > 0.15:
				var bump := random.randf_range(-0.06, 0.06)
				var brick := Vector3(right - left - 0.07, row_height - 0.07, 0.5)
				_stone(painter, random, Vector3((left + right) / 2.0, y, front - 0.25 + bump), brick, BRICK, -y)
		for side: float in [0.25, size.x - 0.25]:
			var z := back
			while z < front - 0.4:
				var depth := minf(random.randf_range(0.9, 1.7), front - 0.4 - z)
				if depth > 0.15:
					_stone(painter, random, Vector3(side, y, z + depth / 2.0), Vector3(0.54, row_height - 0.07, depth - 0.07), BRICK, -y)
				z += maxf(depth, 0.16)
	# Lastre di pavimento, con un piccolo sbalzo.
	var slabs := maxi(roundi(size.x / 1.9), 1)
	var slab_width := (size.x + 0.16) / slabs
	for i in slabs:
		for part: Vector2 in [Vector2(back, back + 1.9), Vector2(back + 1.9, front + 0.14)]:
			var drop := random.randf_range(0.0, 0.035)
			var center := Vector3(-0.08 + slab_width * (i + 0.5), -0.17 - drop, (part.x + part.y) / 2.0)
			var slab := Vector3(slab_width - 0.05, 0.34, part.y - part.x - 0.05)
			var color: Color = SLAB[random.randi() % SLAB.size()]
			if random.randf() < 0.22:
				color = color.lerp(MOSS, 0.6)
			painter.chamfer_box(center, slab, 0.06, color, color.lightened(0.16))
	return painter.commit()


static func _stone(painter: MeshPainter, random: RandomNumberGenerator, center: Vector3, size: Vector3, colors: Array, depth: float) -> void:
	var color: Color = colors[random.randi() % colors.size()]
	if random.randf() < 0.1:
		color = color.lerp(MOSS, 0.5)
	color = color.lerp(BRICK_DEEP, smoothstep(0.5, 6.0, depth) * 0.9)
	painter.chamfer_box(center, size, 0.07, color, color.lightened(0.12))


## Punto e direzione verso l'esterno lungo il contorno visibile: lato sinistro,
## fronte, lato destro.
static func _outline(size: Vector2, back: float, front: float, spacing: float) -> Array[Array]:
	var depth := front - back
	var side_steps := maxi(roundi(depth / spacing), 2)
	var front_steps := maxi(roundi(size.x / spacing), 2)
	var points: Array[Array] = []
	for i in side_steps:
		points.append([Vector2(0.0, back + depth * i / side_steps), Vector2(-1, 0)])
	for i in front_steps + 1:
		var normal := Vector2(0, 1)
		if i == 0:
			normal = Vector2(-0.8, 0.8)
		elif i == front_steps:
			normal = Vector2(0.8, 0.8)
		points.append([Vector2(size.x * i / front_steps, front), normal])
	for i in range(side_steps - 1, -1, -1):
		points.append([Vector2(size.x, back + depth * i / side_steps), Vector2(1, 0)])
	return points


static func _cliff(painter: MeshPainter, random: RandomNumberGenerator, noise: FastNoiseLite, size: Vector2, back: float, front: float) -> void:
	var outline := _outline(size, back, front, 0.85)
	var rows := maxi(roundi((size.y - 0.1) / 0.75), 2)
	var grid: Array[PackedVector3Array] = []
	for row in rows + 1:
		var line := PackedVector3Array()
		for i in outline.size():
			var at: Vector2 = outline[i][0]
			var normal: Vector2 = outline[i][1]
			var y := -0.1 - (size.y - 0.1) * row / rows
			if row > 0 and row < rows:
				y += random.randf_range(-0.2, 0.2)
			var relief := noise.get_noise_3d(at.x * 1.6, y * 2.4, at.y * 1.6) * 0.38 - 0.12 + random.randf_range(-0.06, 0.06)
			var slide := 0.0 if i == 0 or i == outline.size() - 1 else random.randf_range(-0.18, 0.18)
			var tangent := Vector2(-normal.y, normal.x)
			var place := at + normal * clampf(relief, -0.32, 0.1) + tangent * slide
			line.append(Vector3(place.x, y, place.y))
		grid.append(line)
	for row in rows:
		for i in outline.size() - 1:
			var normal: Vector2 = (outline[i][1] as Vector2) + (outline[i + 1][1] as Vector2)
			var outward := Vector3(normal.x, 0.0, normal.y)
			var depth := size.y * (row + 0.5) / rows
			for half in 2:
				var color: Color = ROCK[random.randi() % ROCK.size()]
				color = color.lerp(SOIL, 0.65 * (1.0 - smoothstep(0.3, 1.5, depth)))
				color = color.lerp(ROCK_DEEP, smoothstep(0.8, 5.5, depth) * 0.93)
				if half == 0:
					painter.triangle(grid[row][i], grid[row][i + 1], grid[row + 1][i + 1], outward, color)
				else:
					painter.triangle(grid[row][i], grid[row + 1][i + 1], grid[row + 1][i], outward, color)
	painter.quad(Vector3(0, -size.y, back), Vector3(size.x, -size.y, back), Vector3(size.x, -size.y, front), Vector3(0, -size.y, front), Vector3.DOWN, ROCK_DEEP)


static func _grass_tint(random: RandomNumberGenerator, noise: FastNoiseLite, x: float, z: float) -> Color:
	var warmth := noise.get_noise_2d(x * 0.7, z * 1.4) + 0.5 + random.randf_range(-0.08, 0.08)
	return GRASS_COOL.lerp(GRASS_WARM, clampf(warmth, 0.0, 1.0))


static func _grass_top(painter: MeshPainter, random: RandomNumberGenerator, noise: FastNoiseLite, size: Vector2, back: float, front: float) -> void:
	var columns := maxi(roundi(size.x), 1)
	var lines := 4
	for i in columns:
		for j in lines:
			var x0 := size.x * i / columns
			var x1 := size.x * (i + 1) / columns
			var z0 := lerpf(back, front, float(j) / lines)
			var z1 := lerpf(back, front, float(j + 1) / lines)
			var a := Vector3(x0, 0, z0)
			var b := Vector3(x1, 0, z0)
			var c := Vector3(x1, 0, z1)
			var d := Vector3(x0, 0, z1)
			painter.triangle(a, b, c, Vector3.UP, _grass_tint(random, noise, x0, z0))
			painter.triangle(a, c, d, Vector3.UP, _grass_tint(random, noise, x0, z0))


## Orlo d'erba che ricade a punte sul bordo.
static func _grass_lip(painter: MeshPainter, random: RandomNumberGenerator, noise: FastNoiseLite, size: Vector2, back: float, front: float) -> void:
	var outline := _outline(size, back, front, 0.3)
	var rings: Array[PackedVector3Array] = []
	for i in outline.size():
		var at: Vector2 = outline[i][0]
		var normal: Vector2 = outline[i][1]
		var drop := 0.34 + noise.get_noise_2d(at.x * 5.0, at.y * 5.0) * 0.3
		if i % 2 == 0:
			drop += random.randf_range(0.12, 0.34)
		drop = clampf(drop, 0.14, 0.85)
		var out := func(distance: float, y: float) -> Vector3:
			var p := at + normal * distance
			return Vector3(p.x, y, p.y)
		rings.append(PackedVector3Array([out.call(0.0, 0.0), out.call(0.11, -0.05), out.call(0.16, -0.16), out.call(0.1, -drop)]))
	for i in rings.size() - 1:
		var normal: Vector2 = (outline[i][1] as Vector2) + (outline[i + 1][1] as Vector2)
		var outward := Vector3(normal.x, 0.6, normal.y)
		for ring in 3:
			var at: Vector2 = outline[i][0]
			var color := _grass_tint(random, noise, at.x, at.y)
			color = color.lightened(0.08) if ring < 2 else color.darkened(0.3)
			painter.quad(rings[i][ring], rings[i + 1][ring], rings[i + 1][ring + 1], rings[i][ring + 1], outward, color)
