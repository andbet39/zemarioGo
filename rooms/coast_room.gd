class_name CoastRoom
extends Room
## Una stanza sulla costa del faro: mare aperto, relitto, archi di basalto, banchi di nebbia, e la torre che si avvicina.

const PIECES := {
	"faro_tower": preload("res://assets/world/faro_tower.glb"),
	"wreck": preload("res://assets/world/wreck.glb"),
	"basalt": preload("res://assets/world/basalt.glb"),
	"basalt_arch": preload("res://assets/world/basalt_arch.glb"),
}
const MIST := preload("res://world/scenery/shaders/mist.gdshader")
## Ciò che c'è in acqua: pezzo, posto rispetto allo sfondo, giro, grandezza.
const AT_SEA := [
	["wreck", Vector3(6, -1.7, -25), 14.0, 0.72], ["basalt_arch", Vector3(64, -1.4, -30), -12.0, 1.0],
	["basalt", Vector3(21, -1.6, -34), 20.0, 1.1], ["basalt", Vector3(-21, -1.6, -28), -30.0, 1.7],
	["basalt", Vector3(50, -1.6, -58), 60.0, 1.8], ["basalt", Vector3(-9, -1.6, -60), 10.0, 2.2],
	["basalt", Vector3(92, -1.6, -40), 80.0, 1.6],
]
const TOWER_SIZE := 0.46
## La lanterna in cima alla torre, nelle misure del modello.
const LAMP_HEIGHT := 36.8

@export var show_tower := true
@export var colossus_x := 92.0
## Quota del primo banco di nebbia.
@export var mist_height := 0.6

var _towers: Array[Node3D] = []


func _ready() -> void:
	var backdrop: Backdrop = $Backdrop
	# Il faro qui è vicino e vero: quello all'orizzonte non serve.
	backdrop.get_node("FarBeam").visible = false
	for side in ["Far", "Reflection"]:
		var far: Node3D = backdrop.get_node(side)
		for gone in ["FarTrees", "HillsNear", "GiantSword", "Islets"]:
			# Con il lago basso gli isolotti li ha già tolti lo sfondo.
			if far.has_node(gone):
				far.get_node(gone).free()
		(far.get_node("Colossus") as Node3D).position.x = colossus_x
		for p: Array in AT_SEA:
			_put(far, p[0], p[1], p[2], p[3])
		if show_tower:
			_towers.append(_put(far, "faro_tower", Vector3(35, -1.6, -60), 0.0, TOWER_SIZE))
	if show_tower and GameState.has_flag("faro/acceso"):
		var beam := LightBeam.new()
		beam.length = 150.0
		beam.width = 13.0
		beam.flare = 34.0
		beam.position.y = LAMP_HEIGHT
		_towers[0].add_child(beam)
	var middle := bounds.get_center().x
	_mist(Vector3(middle, mist_height, -9.5), Vector2(bounds.size.x + 50.0, 4.5), 0.42, 0.5, Color(0.30, 0.37, 0.66))
	_mist(Vector3(middle, mist_height + 1.0, -21), Vector2(bounds.size.x + 80.0, 7), 0.5, 0.35, Color(0.25, 0.30, 0.58))
	_mist(Vector3(middle, mist_height + 2.4, -43), Vector2(bounds.size.x + 130.0, 11), 0.55, 0.25, Color(0.22, 0.25, 0.52))
	super()


## Camminando verso il faro la torre cresce, come se la strada portasse davvero fin lì.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _towers.is_empty() or camera == null:
		return
	var way := clampf((camera.global_position.x - bounds.position.x - 10.0) / (bounds.size.x - 20.0), 0.0, 1.0)
	for tower in _towers:
		tower.position.x = camera.global_position.x - ($Backdrop as Node3D).position.x + lerpf(9.0, 4.5, way)
		tower.position.z = lerpf(-66.0, -27.0, way)


func _put(parent: Node, piece: String, at: Vector3, turn: float, size: float) -> Node3D:
	var node: Node3D = PIECES[piece].instantiate()
	node.position = at
	node.rotation_degrees.y = turn
	node.scale = Vector3.ONE * size
	parent.add_child(node)
	return node


func _mist(at: Vector3, size: Vector2, density: float, drift: float, color: Color) -> void:
	var veil := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	veil.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = MIST
	material.set_shader_parameter(&"density", density)
	material.set_shader_parameter(&"drift", drift)
	material.set_shader_parameter(&"color", color)
	veil.material_override = material
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.position = at
	add_child(veil)
