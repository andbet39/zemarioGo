@tool
class_name TerrainBlock
extends StaticBody3D
## Piattaforma o muro su griglia. L'origine è l'angolo in alto a sinistra:
## la y del nodo è la superficie su cui si cammina.

enum Style { GRASS, DUNGEON }

const CELL := 2.0
const DEPTH := 4.0
## Il fronte sta a z = 1, vicino al piano di gioco, così non copre l'eroe.
const CENTER_Z := -1.0
const CAP_HEIGHT := 0.35
const TOP_COLORS := { Style.GRASS: Color("6fae4f"), Style.DUNGEON: Color("9aa1ab") }
const BODY_COLORS := { Style.GRASS: Color("8a5f3c"), Style.DUNGEON: Color("565c68") }

@export var cells := Vector2i(4, 1):
	set(value):
		cells = value.max(Vector2i.ONE)
		_rebuild()
@export var style := Style.GRASS:
	set(value):
		style = value
		_rebuild()

var _shape: CollisionShape3D
var _body: MeshInstance3D
var _cap: MeshInstance3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	if _shape == null:
		_shape = CollisionShape3D.new()
		_shape.shape = BoxShape3D.new()
		add_child(_shape)
		_body = _add_box()
		_cap = _add_box()
	var size := Vector3(cells.x * CELL, cells.y * CELL, DEPTH)
	(_shape.shape as BoxShape3D).size = size
	_shape.position = Vector3(size.x / 2.0, -size.y / 2.0, CENTER_Z)
	_place_box(_cap, 0.0, Vector3(size.x, CAP_HEIGHT, DEPTH), TOP_COLORS[style])
	_place_box(_body, CAP_HEIGHT, Vector3(size.x, size.y - CAP_HEIGHT, DEPTH), BODY_COLORS[style])


func _add_box() -> MeshInstance3D:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = StandardMaterial3D.new()
	add_child(box)
	return box


func _place_box(box: MeshInstance3D, top: float, size: Vector3, color: Color) -> void:
	(box.mesh as BoxMesh).size = size
	(box.material_override as StandardMaterial3D).albedo_color = color
	box.position = Vector3(size.x / 2.0, -top - size.y / 2.0, CENTER_Z)
