extends TestCase
## I pezzi fatti in Blender devono arrivare nel gioco già con i materiali giusti.

const FOLDER := "res://assets/crypt/"


func test_every_piece_gets_its_materials() -> void:
	var found := 0
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != "glb":
			continue
		found += 1
		var root: Node = load(FOLDER + file).instantiate()
		add_child(root)
		for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var layer := String(part.name).get_slice("_", String(part.name).get_slice_count("_") - 1)
			var material := part.mesh.surface_get_material(0)
			eq(material.resource_path.get_file(), {"stone": "painted.tres", "glow": "flame.tres", "glass": "glass.tres"}[layer], "%s %s" % [file, part.name])
			eq(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, layer == "stone", "ombra di " + part.name)
	check(found >= 25, "pezzi: %d" % found)
