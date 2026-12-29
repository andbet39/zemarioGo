class_name MeshPainter
extends RefCounted
## Costruisce mesh a facce piatte con un colore per faccia.

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func triangle(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-10:
		return
	if normal.dot(outward) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = normal.normalized()
	for point: Vector3 in [a, b, c]:
		_tool.set_color(color)
		_tool.set_normal(normal)
		_tool.add_vertex(point)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, color: Color) -> void:
	triangle(a, b, c, outward, color)
	triangle(a, c, d, outward, color)


## Scatola con gli spigoli smussati.
func chamfer_box(center: Vector3, size: Vector3, bevel: float, color: Color, edge_color: Color) -> void:
	var h := size / 2.0
	var i := h - Vector3.ONE * bevel
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var outward := Vector3.ZERO
			outward[axis] = side
			var corners: Array[Vector3] = []
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = side * h[axis]
				p[u] = s.x * i[u]
				p[v] = s.y * i[v]
				corners.append(center + p)
			quad(corners[0], corners[1], corners[2], corners[3], outward, color)
			for other: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[axis] = side * h[axis]
				a[u] = other * i[u]
				var b := Vector3.ZERO
				b[axis] = side * i[axis]
				b[u] = other * h[u]
				var along := Vector3.ZERO
				along[v] = i[v]
				var out := Vector3.ZERO
				out[axis] = side
				out[u] = other
				quad(center + a - along, center + a + along, center + b + along, center + b - along, out, edge_color)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				triangle(center + s * Vector3(h.x, i.y, i.z), center + s * Vector3(i.x, h.y, i.z), center + s * Vector3(i.x, i.y, h.z), s, edge_color)


func commit() -> ArrayMesh:
	return _tool.commit()
