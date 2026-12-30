class_name StarField
extends Node3D
## Prova: le stelle raccolte nel cielo, ferme sullo schermo come la luna.
const FAR := 240.0
var _mesh: MeshInstance3D

static func place(sky: Vector2) -> Vector3:
	var az := deg_to_rad(sky.x)
	var el := deg_to_rad(sky.y)
	return Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)) * FAR

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for mirror in [1.0, -1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lines := SurfaceTool.new()
		lines.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any_line := false
		for id: String in StarSky.LIST:
			var c: Dictionary = StarSky.LIST[id]
			var spots: Array[Vector3] = []
			var full := true
			for star: Array in c.stars:
				spots.append(place(c.sky + star[1] * c.scale) * Vector3(1, mirror, 1))
				full = full and GameState.has_flag(star[0])
			for i in spots.size():
				if GameState.has_flag(c.stars[i][0]):
					_quad(tool, spots[i], 3.4)
			for l: Array in c.lines:
				if GameState.has_flag(c.stars[l[0]][0]) and GameState.has_flag(c.stars[l[1]][0]):
					any_line = true
					_line(lines, spots[l[0]], spots[l[1]], 0.16 if full else 0.09, 1.0 if full else 0.4)
		var mesh := tool.commit()
		if any_line:
			lines.commit(mesh)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = preload("res://world/scenery/shaders/star.gdshader")
			m.set_shader_parameter(&"line", s == 1)
			node.set_surface_override_material(s, m)
		add_child(node)

func _quad(tool: SurfaceTool, at: Vector3, size: float) -> void:
	var right := Vector3.UP.cross(-at.normalized()).normalized() * size
	var up := Vector3.UP * size
	var seed_ := fposmod(at.x * 0.37 + at.y * 0.71, 1.0)
	for k in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		tool.set_uv(Vector2(k[0], k[1]))
		tool.set_color(Color(seed_, 1, 1))
		tool.add_vertex(at + right * k[0] + up * k[1])

func _line(tool: SurfaceTool, a: Vector3, b: Vector3, w: float, alpha: float) -> void:
	var way := (b - a).normalized()
	a += way * 2.2
	b -= way * 2.2
	var side := way.cross(-a.normalized()).normalized() * w
	for v: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
		tool.set_uv(Vector2.ZERO)
		tool.set_color(Color(0, alpha, 1))
		tool.add_vertex(v)

func _process(_d: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position
