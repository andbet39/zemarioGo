extends TestCase
## I pezzi della città: ci sono tutti, sono leggeri, e dicono i livelli dell'acqua con i colori delle campane.

const PIECES: Array[String] = [
	"striped_arch", "column", "dome", "balustrade", "steps", "sunken_door", "bell_gold", "bell_azure", "bell_red", "bell_frame", "gag",
	"raft", "boat", "barrel", "winch", "giant_chain", "ladder_plank", "raider_tent", "crates", "banner", "lantern", "bomb",
	"arcade_row", "palace_wall", "basin_wall", "skyline", "far_city", "campanile_far",
	"coral", "seaweed", "anemone_body", "anemone_crown", "barnacles", "broken_mosaic", "glow_creature", "ship_tilted", "ship_upright", "mast",
	"cistern_vault", "cistern_column", "book_shelf", "mosaic_spada", "mosaic_corona", "mosaic_torre", "mosaic_lanterna", "mosaic_campana",
	"tower_wall", "fallen_bell", "great_bell", "gutter", "copper_roof", "clapper",
]
const MOST := 12000


func test_every_piece_is_there() -> void:
	for id in PIECES:
		var path := "res://assets/city/%s.glb" % id
		if not ResourceLoader.exists(path):
			check(false, id + " manca")
			continue
		var piece: Node3D = load(path).instantiate()
		var triangles := 0
		for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			triangles += mesh.mesh.get_faces().size() / 3
			check(mesh.mesh.surface_get_material(0).resource_path.begins_with("res://world/"), id + ": materiale del gioco")
		check(triangles > 0 and triangles <= MOST, "%s: %d triangoli" % [id, triangles])
		piece.free()


## Il terreno della città porta la fascia di ogni livello che lo attraversa, alla quota giusta e nel colore della sua campana.
func test_blocks_show_every_level_they_cross() -> void:
	var block: TerrainBlock = load("res://world/terrain_block.tscn").instantiate()
	block.style = TerrainBlock.Style.CITY
	block.cells = Vector2i(4, 7)
	block.position.y = 0.0
	add_child(block)
	for level in 3:
		eq(_band(block, level), level < 3, "fascia %d" % level)
	block.position.y = -5.0
	block.cells = block.cells
	for level in 3:
		eq(_band(block, level), level > 0, "più in basso, fascia %d" % level)


func _band(block: TerrainBlock, level: int) -> bool:
	var arrays: Array = (block.get_child(1) as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in points.size():
		var off := block.position.y + points[i].y - Water.HEIGHTS[level]
		var hue := absf(wrapf(colors[i].h - Water.COLORS[level].h, -0.5, 0.5))
		if off < 0.05 and off > -0.55 and points[i].z > TerrainBlock.FRONT and hue < 0.03 and colors[i].s > 0.6:
			return true
	return false
