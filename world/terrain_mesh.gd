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
const BRICK := [Color("5c6078"), Color("6a6c82"), Color("50546c"), Color("726c80"), Color("64607a"), Color("565f74")]
const SLAB := [Color("8a8798"), Color("7c7e94"), Color("989098"), Color("747a90")]
const TRIM := [Color("a39a9c"), Color("938b94"), Color("aaa3a2")]
const MOSS := Color("55704e")
const BRICK_DEEP := Color("16162a")
## La città: calcare rosato, bordo d'avorio, alghe dove l'acqua alta arriva.
const LIME := [Color("d9c7a8"), Color("cdb795"), Color("e4d6bb"), Color("c4ad8e"), Color("d3bfa6"), Color("dccab4")]
const IVORY := [Color("ece0c8"), Color("e2d3b6"), Color("f0e7d4")]
const LIME_DEEP := Color("3b3346")
const ALGAE := Color(0.13, 0.36, 0.36)
const SEAWEED := Color(0.24, 0.52, 0.36)
## Quanto è alta la fascia di tessere che segna un livello dell'acqua.
const BAND := 0.5
## Altezza della fascia scolpita sotto le lastre, sui blocchi abbastanza grandi.
const FRIEZE := 0.8
const SKULL := preload("res://assets/crypt/block_skull.glb")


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
	var stain := FastNoiseLite.new()
	stain.seed = seed_value
	stain.frequency = 0.09
	# Nucleo scuro: è la malta che si vede tra le pietre.
	var core := Vector3(size.x - 0.24, size.y - 0.2, front - back - 0.24)
	painter.chamfer_box(Vector3(size.x / 2.0, -size.y / 2.0, (front + back) / 2.0), core, 0.02, BRICK_DEEP, BRICK_DEEP)
	var top := 0.35
	if size.y >= 2.0 and size.x >= 4.0:
		_frieze(painter, random, stain, size.x, top, front)
		_side_stones(painter, random, stain, size.x, top, FRIEZE, back, front, 1.0)
		top += FRIEZE
	# Nei muri alti il buio cresce più piano: non sono terreno che sprofonda.
	var gloom := minf(1.0, 4.0 / size.y)
	while top < size.y - 0.05:
		var tall := random.randf_range(0.5, 1.05)
		if size.y - top - tall < 0.4:
			tall = size.y - top
		tall = minf(tall, 1.2)
		_course(painter, random, stain, size.x, top, tall, front, gloom)
		_side_stones(painter, random, stain, size.x, top, tall, back, front, gloom)
		top += tall
	_slabs(painter, random, stain, size.x, back, front)
	return painter.commit()


## Conci chiari, lastricato e, per ogni livello d'acqua che attraversa il blocco, una fascia di tessere del suo colore:
## finisce esattamente dove arriverà l'acqua. `top_y` è la quota della superficie nella stanza.
static func city(size: Vector2, back: float, front: float, seed_value: int, top_y: float) -> ArrayMesh:
	var painter := MeshPainter.new()
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var stain := FastNoiseLite.new()
	stain.seed = seed_value
	stain.frequency = 0.22
	var core := Vector3(size.x - 0.2, size.y - 0.2, front - back - 0.24)
	painter.chamfer_box(Vector3(size.x / 2.0, -size.y / 2.0 - 0.05, (front + back) / 2.0), core, 0.02, LIME_DEEP, LIME_DEEP)
	var top := 0.58
	while top < size.y - 0.05:
		var tall := random.randf_range(0.7, 1.05)
		if size.y - top - tall < 0.4:
			tall = size.y - top
		var x := 0.0
		while x < size.x - 0.01:
			var wide := random.randf_range(0.9, 2.2)
			if size.x - x - wide < 0.6:
				wide = size.x - x
			var center := Vector3(x + wide / 2.0, -top - tall / 2.0, front - 0.48 + random.randf_range(-0.05, 0.05))
			_lime(painter, random, stain, center, Vector3(wide - 0.06, tall - 0.06, 0.96), LIME, top_y)
			x += wide
		for side: float in [0.45, size.x - 0.45]:
			for k in 3:
				_lime(painter, random, stain, Vector3(side, -top - tall / 2.0, front - 1.5 - k), Vector3(0.92, tall - 0.06, 0.94), LIME, top_y)
		top += tall
	# Il lastricato, e davanti il bordo d'avorio.
	for line: Vector2 in [Vector2(back, back + 1.2), Vector2(back + 1.2, back + 2.4), Vector2(back + 2.4, front - 0.42)]:
		_paving(painter, random, stain, size.x, line, 0.16, 0.32, LIME, top_y)
	_paving(painter, random, stain, size.x, Vector2(front - 0.44, front + 0.08), 0.17, 0.36, IVORY, top_y)
	_paving(painter, random, stain, size.x, Vector2(front - 0.3, front + 0.02), 0.46, 0.24, LIME, top_y)
	for level in Water.HEIGHTS.size():
		var y := Water.HEIGHTS[level] - top_y
		if y < -0.55 and y - BAND > -size.y:
			_band(painter, random, size.x, y, front, Water.COLORS[level])
	return painter.commit()


static func _paving(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, width: float, line: Vector2, y: float, tall: float, colors: Array, top_y: float) -> void:
	var x := 0.0
	while x < width - 0.01:
		var wide := random.randf_range(1.0, 1.9)
		if width - x - wide < 0.7:
			wide = width - x
		var center := Vector3(x + wide / 2.0, -y - random.randf_range(0.0, 0.02), (line.x + line.y) / 2.0)
		_lime(painter, random, stain, center, Vector3(wide - 0.05, tall, line.y - line.x - 0.05), colors, top_y, 0.05)
		x += wide


## Due file di tessere, con la cima alla quota dell'acqua.
static func _band(painter: MeshPainter, random: RandomNumberGenerator, width: float, y: float, front: float, sign_color: Color) -> void:
	var x := 0.05
	while x < width - 0.07:
		var wide := minf(random.randf_range(0.3, 0.52), width - 0.05 - x)
		for row in 2:
			var color := sign_color.darkened(random.randf_range(0.0, 0.2)) if random.randf() < 0.6 else sign_color.lightened(random.randf_range(0.05, 0.25))
			var center := Vector3(x + wide / 2.0, y - BAND * (0.25 + 0.5 * row), front + 0.05 + random.randf_range(0.0, 0.03))
			painter.chamfer_box(center, Vector3(wide - 0.04, BAND / 2.0 - 0.04, 0.12), 0.02, color, color.lightened(0.12))
		x += wide


## Una pietra della città: sotto il pelo dell'acqua alta è più scura e verde d'alghe.
static func _lime(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, center: Vector3, size: Vector3, colors: Array, top_y: float, bevel := 0.07) -> void:
	var color: Color = colors[random.randi() % colors.size()]
	color = color.darkened(random.randf_range(0.0, 0.08))
	var damp := stain.get_noise_3d(center.x, top_y + center.y, center.z)
	var wet := smoothstep(0.0, 1.0, (Water.HEIGHTS[0] + 0.25 - top_y - center.y + 0.6 * damp) / 0.7)
	color = color.lerp(color.lerp(ALGAE, 0.62).lerp(SEAWEED, clampf(damp * 1.4, 0.0, 0.7)), wet)
	painter.chamfer_box(center, size, bevel, color, color.lightened(0.12))


## Un corso di pietre sul fronte: larghezze diverse, ogni tanto due sottili sovrapposte.
static func _course(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, width: float, top: float, tall: float, front: float, gloom: float) -> void:
	var x := 0.0
	while x < width - 0.01:
		var wide := random.randf_range(0.7, 2.5)
		if width - x - wide < 0.5:
			wide = width - x
		var parts := [Vector2(top, tall)]
		if tall > 0.8 and random.randf() < 0.35:
			parts = [Vector2(top, tall * 0.5), Vector2(top + tall * 0.5, tall * 0.5)]
		for part: Vector2 in parts:
			var bump := random.randf_range(-0.1, 0.08)
			var tilt := random.randf_range(0.0, 0.05)
			var center := Vector3(x + wide / 2.0, -part.x - part.y / 2.0, front - 0.25 + bump)
			_stone(painter, random, stain, center, Vector3(wide - 0.06 - tilt, part.y - 0.06 - tilt, 0.5), BRICK, center.y * gloom)
		x += wide


static func _side_stones(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, width: float, top: float, tall: float, back: float, front: float, gloom: float) -> void:
	for side: float in [0.25, width - 0.25]:
		var z := back
		while z < front - 0.45:
			var deep := random.randf_range(0.8, 1.8)
			if front - 0.4 - z - deep < 0.4:
				deep = front - 0.4 - z
			var center := Vector3(side + random.randf_range(-0.04, 0.04), -top - tall / 2.0, z + deep / 2.0)
			_stone(painter, random, stain, center, Vector3(0.5, tall - 0.07, deep - 0.07), BRICK, center.y * gloom)
			z += deep


## Fascia scolpita: cornice, dentelli e, a intervalli irregolari, un teschio in rilievo.
static func _frieze(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, width: float, top: float, front: float) -> void:
	var x := 0.0
	var until_skull := random.randi_range(0, 1)
	while x < width - 0.01:
		var wide := random.randf_range(1.5, 2.6)
		if width - x - wide < 1.0:
			wide = width - x
		var middle := x + wide / 2.0
		_stone(painter, random, stain, Vector3(middle, -top - 0.08, front - 0.12), Vector3(wide - 0.04, 0.16, 0.5), TRIM, -0.2, 0.04)
		_stone(painter, random, stain, Vector3(middle, -top - FRIEZE + 0.08, front - 0.2), Vector3(wide - 0.04, 0.14, 0.5), BRICK, -0.6, 0.04)
		if until_skull == 0 and wide < 2.45:
			_relief(painter, Vector3(middle, -top - 0.42, front + 0.06))
			for side: float in [-1.0, 1.0]:
				var room := wide / 2.0 - 0.45
				if room > 0.2:
					_stone(painter, random, stain, Vector3(middle + side * (0.45 + room / 2.0), -top - 0.42, front - 0.27), Vector3(room - 0.06, 0.46, 0.4), BRICK, -0.4)
			until_skull = random.randi_range(2, 4)
		else:
			var teeth := maxi(roundi(wide / 0.42), 2)
			for i in teeth:
				if random.randf() < 0.12:
					continue
				var tooth := Vector3(x + wide * (i + 0.5) / teeth, -top - 0.34 - random.randf_range(0.0, 0.03), front - 0.24)
				_stone(painter, random, stain, tooth, Vector3(wide / teeth * 0.56, 0.36, 0.4), TRIM, -0.4, 0.05)
			until_skull = maxi(until_skull - 1, 0)
		x += wide


static func _relief(painter: MeshPainter, at: Vector3) -> void:
	var arrays := ForestLayer.mesh_of(SKULL).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in range(0, order.size(), 3):
		painter.triangle(points[order[k]] + at, points[order[k + 1]] + at, points[order[k + 2]] + at, normals[order[k]], colors[order[k]])


## Lastre di pavimento irregolari, con un piccolo sbalzo, qualche scheggiatura e muschio che pende.
static func _slabs(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, width: float, back: float, front: float) -> void:
	for line: Vector2 in [Vector2(back, back + 1.3), Vector2(back + 1.3, back + 2.5), Vector2(back + 2.5, front + 0.16)]:
		var x := -0.08
		while x < width + 0.07:
			var wide := random.randf_range(1.0, 2.5)
			if width + 0.08 - x - wide < 0.7:
				wide = width + 0.08 - x
			var chip := random.randf_range(0.05, 0.16) if random.randf() < 0.25 else random.randf_range(0.0, 0.04)
			var center := Vector3(x + wide / 2.0, -0.17 - random.randf_range(0.0, 0.035), (line.x + line.y - chip) / 2.0)
			var color := _tint(random, stain, center, SLAB)
			var damp := stain.get_noise_2d(center.x * 1.7, center.z * 1.7 + 40.0)
			color = color.lerp(MOSS, clampf(damp * 2.2, 0.0, 0.65))
			painter.chamfer_box(center, Vector3(wide - 0.05, 0.34, line.y - line.x - chip - 0.05), 0.06, color, color.lightened(0.17))
			if damp > 0.08 and line.y > front:
				for i in random.randi_range(2, 4):
					var from := center + Vector3(random.randf_range(-0.45, 0.4) * wide, 0.1, (line.y - line.x - chip) / 2.0 + 0.01)
					var span := random.randf_range(0.12, 0.3)
					var drip := Vector3(span / 2.0, -random.randf_range(0.3, 0.7), 0.02)
					painter.triangle(from, from + Vector3(span, 0, 0), from + drip, Vector3.BACK, MOSS.darkened(random.randf_range(0.0, 0.3)))
			x += wide


static func _tint(random: RandomNumberGenerator, stain: FastNoiseLite, at: Vector3, colors: Array) -> Color:
	var color: Color = colors[random.randi() % colors.size()]
	var mood := stain.get_noise_2d(at.x, at.y + at.z)
	return color.lerp(Color("5a4668") if mood > 0.0 else Color("4c6470"), clampf(absf(mood) * 0.9, 0.0, 0.4))


## depth: quota rispetto alla superficie; più si scende, più la pietra sprofonda nel buio.
static func _stone(painter: MeshPainter, random: RandomNumberGenerator, stain: FastNoiseLite, center: Vector3, size: Vector3, colors: Array, depth: float, bevel := 0.07) -> void:
	var color := _tint(random, stain, center, colors)
	if random.randf() < 0.08:
		color = color.lerp(MOSS, 0.5)
	color = color.lerp(BRICK_DEEP, smoothstep(0.6, 7.0, -depth) * 0.85)
	painter.chamfer_box(center, size, bevel, color, color.lightened(0.14))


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
