@tool
class_name TerrainBlock
extends StaticBody3D
## Piattaforma o muro su griglia. L'origine è l'angolo in alto a sinistra:
## la y del nodo è la superficie su cui si cammina.

enum Style { GRASS, DUNGEON, CITY }

const CELL := 2.0
## Il fronte sta a z = 1, vicino al piano di gioco, così non copre l'eroe.
const FRONT := 1.0
const BACK := -3.0
const MATERIAL := preload("res://world/scenery/materials/painted.tres")

@export var cells := Vector2i(4, 1):
	set(value):
		cells = value.max(Vector2i.ONE)
		_rebuild()
@export var style := Style.GRASS:
	set(value):
		style = value
		_rebuild()
## Fili d'erba per unità di larghezza; 0 per una superficie spoglia.
@export_range(0, 40) var grass_density := 16:
	set(value):
		grass_density = value
		_rebuild()

var _shape: CollisionShape3D
var _mesh: MeshInstance3D
var _grass: MultiMeshInstance3D


func _ready() -> void:
	_rebuild()


## Ingombro della parte solida che si vede, senza i fili d'erba.
func visual_aabb() -> AABB:
	return _mesh.get_aabb()


func _rebuild() -> void:
	if not is_node_ready():
		return
	if _shape == null:
		_shape = CollisionShape3D.new()
		_shape.shape = BoxShape3D.new()
		add_child(_shape)
		_mesh = MeshInstance3D.new()
		_mesh.material_override = MATERIAL
		add_child(_mesh)
		_grass = MultiMeshInstance3D.new()
		add_child(_grass)
	var size := Vector2(cells) * CELL
	(_shape.shape as BoxShape3D).size = Vector3(size.x, size.y, FRONT - BACK)
	_shape.position = Vector3(size.x / 2.0, -size.y / 2.0, (FRONT + BACK) / 2.0)
	var seed_value := hash([cells, roundi(position.x), roundi(position.y)])
	if style == Style.GRASS:
		_mesh.mesh = TerrainMesh.grass(size, BACK, FRONT, seed_value)
		_grass.multimesh = GrassPatch.scatter(size.x, BACK, FRONT, grass_density, seed_value)
		_grass.material_override = GrassPatch.MATERIAL
	elif style == Style.CITY:
		_mesh.mesh = TerrainMesh.city(size, BACK, FRONT, seed_value, position.y)
		_grass.multimesh = null
	else:
		_mesh.mesh = TerrainMesh.dungeon(size, BACK, FRONT, seed_value)
		_grass.multimesh = null
