class_name GrassPatch
extends RefCounted
## Ciuffi d'erba sparsi su una superficie.

const MATERIAL := preload("res://world/scenery/materials/grass.tres")

static var _tuft: ArrayMesh


## Erba alta dietro l'eroe, corta sul bordo davanti, rada dove si cammina.
static func scatter(width: float, back: float, front: float, density: int, seed_value: int) -> MultiMesh:
	var count := int(width * density)
	if count == 0:
		return null
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var patch := MultiMesh.new()
	patch.transform_format = MultiMesh.TRANSFORM_3D
	patch.use_colors = true
	patch.mesh = _tuft_mesh()
	patch.instance_count = count
	for i in count:
		var at := Vector3(random.randf_range(0.05, width - 0.05), -0.03, 0.0)
		var height := 0.0
		if random.randf() < 0.72:
			at.z = random.randf_range(back + 0.1, -0.75)
			height = random.randf_range(0.45, 1.0) * lerpf(1.0, 0.6, inverse_lerp(back, -0.75, at.z))
		else:
			at.z = random.randf_range(front - 0.35, front + 0.02)
			height = random.randf_range(0.2, 0.42)
		var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(0.9, height, 0.9))
		patch.set_instance_transform(i, Transform3D(basis, at))
		var shade := random.randf_range(0.7, 1.15)
		patch.set_instance_color(i, Color(shade * random.randf_range(0.9, 1.25), shade, shade * random.randf_range(0.8, 1.1)))
	return patch


## Cinque lame a ventaglio, alte 1.
static func _tuft_mesh() -> ArrayMesh:
	if _tuft != null:
		return _tuft
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angle := TAU * i / 5.0 + 0.4
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x) * 0.055
		var tall := 0.7 + 0.3 * float((i * 3) % 5) / 4.0
		var base := out * 0.05
		var middle := out * 0.12 + Vector3.UP * tall * 0.55
		var tip := out * 0.26 + Vector3.UP * tall
		_blade_point(builder, base - side, 0.0)
		_blade_point(builder, base + side, 0.0)
		_blade_point(builder, middle + side * 0.7, 0.55)
		_blade_point(builder, base - side, 0.0)
		_blade_point(builder, middle + side * 0.7, 0.55)
		_blade_point(builder, middle - side * 0.7, 0.55)
		_blade_point(builder, middle - side * 0.7, 0.55)
		_blade_point(builder, middle + side * 0.7, 0.55)
		_blade_point(builder, tip, 1.0)
	_tuft = builder.commit()
	return _tuft


static func _blade_point(builder: SurfaceTool, at: Vector3, height: float) -> void:
	builder.set_uv(Vector2(0.0, height))
	builder.set_normal(Vector3.UP)
	builder.add_vertex(at)
