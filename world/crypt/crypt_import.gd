@tool
extends EditorScenePostImport
## Assegna i materiali ai pezzi della cripta in base allo strato: *_stone, *_glow, *_glass, *_pane (vetro chiaro).

const MATERIALS := {
	"stone": "res://world/scenery/materials/painted.tres",
	"glow": "res://world/scenery/materials/flame.tres",
	"glass": "res://world/scenery/materials/glass.tres",
	"pane": "res://world/scenery/materials/pane.tres",
}


func _post_import(scene: Node) -> Object:
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var layer := String(part.name).get_slice("_", String(part.name).get_slice_count("_") - 1)
		part.mesh.surface_set_material(0, load(MATERIALS[layer]))
		if layer != "stone":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return scene
