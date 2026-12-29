extends TestCase


func test_rock_block_fits_cell() -> void:
	_fits("res://assets/world/rock_block.glb", AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2)), 0.15)


func test_gate_fits_opening() -> void:
	_fits("res://assets/world/gate.glb", AABB(Vector3(-1, 0, -0.5), Vector3(2, 4, 1)), 0.1)


func test_platforms_match_their_solid() -> void:
	_fits("res://assets/world/crumbling_slab.glb", AABB(Vector3(-2, -0.6, -1.35), Vector3(4, 0.6, 2.7)), 0.12)


func test_hammer_size() -> void:
	var box := _aabb("res://assets/props/hammer.glb")
	check(box.size.y > 1.6 and box.size.y < 2.0, "lunghezza %.2f" % box.size.y)
	check(box.position.y < -0.3 and box.end.y > 1.2, "impugnatura all'origine")


func test_every_piece_has_materials() -> void:
	for folder in ["crypt", "world"]:
		for file in ResourceLoader.list_directory("res://assets/%s" % folder):
			if file.ends_with(".glb"):
				for part: MeshInstance3D in _parts("res://assets/%s/%s" % [folder, file]):
					var material := part.mesh.surface_get_material(0)
					check(material != null and material.resource_path.begins_with("res://world/scenery/materials/"), "%s: %s" % [file, part.name])


func _fits(path: String, want: AABB, tolerance: float) -> void:
	var got := _aabb(path)
	var off := maxf((got.position - want.position).abs()[(got.position - want.position).abs().max_axis_index()],
		(got.end - want.end).abs()[(got.end - want.end).abs().max_axis_index()])
	check(off <= tolerance, "%s: %s, scarto %.2f" % [path.get_file(), got, off])


func _aabb(path: String) -> AABB:
	var box := AABB()
	var first := true
	for part: MeshInstance3D in _parts(path):
		var local := part.transform * part.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


func _parts(path: String) -> Array[Node]:
	var scene: Node = load(path).instantiate()
	add_child(scene)
	return scene.find_children("*", "MeshInstance3D", true, false)
