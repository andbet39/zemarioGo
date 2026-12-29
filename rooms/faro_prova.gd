extends Room
## Da togliere con la stanza: notte, mare e nebbia montati a mano, solo per provare fiamma e vento.

const PIECES := {
	"faro_tower": preload("res://assets/world/faro_tower.glb"),
	"wreck": preload("res://assets/world/wreck.glb"),
	"basalt": preload("res://assets/world/basalt.glb"),
	"basalt_arch": preload("res://assets/world/basalt_arch.glb"),
}
const MIST := preload("res://world/scenery/shaders/mist.gdshader")


func _ready() -> void:
	for side in ["Far", "Reflection"]:
		var far: Node3D = $Backdrop.get_node(side)
		for gone in ["FarTrees", "HillsNear", "GiantSword", "Islets"]:
			far.get_node(gone).free()
		far.get_node("Colossus").position.x = 92.0
		for p: Array in [
			["faro_tower", Vector3(35, -1.6, -48), 0.0, 0.43],
			["wreck", Vector3(6, -1.7, -25), 14.0, 0.72],
			["basalt_arch", Vector3(64, -1.4, -30), -12.0, 1.0],
			["basalt", Vector3(21, -1.6, -34), 20.0, 1.1],
			["basalt", Vector3(-21, -1.6, -28), -30.0, 1.7],
			["basalt", Vector3(50, -1.6, -58), 60.0, 1.8],
			["basalt", Vector3(-9, -1.6, -60), 10.0, 2.2],
		]:
			_put(far, p[0], p[1], p[2], p[3])
	for p: Array in [[-3.0, -3.2, 0.0, 0.95], [10.0, -4.2, 40.0, 0.9], [33.0, -3.6, 170.0, 0.9], [45.0, -4.6, 25.0, 0.95], [68.0, -3.0, -20.0, 1.1]]:
		_put(self, "basalt", Vector3(p[0], p[1], -8), p[2], p[3])
	_mist(Vector3(36, 0.6, -9.5), Vector2(120, 4.5), 0.42, 0.5, Color(0.30, 0.37, 0.66))
	_mist(Vector3(36, 1.6, -21), Vector2(150, 7), 0.5, 0.35, Color(0.25, 0.30, 0.58))
	_mist(Vector3(36, 3.0, -43), Vector2(190, 11), 0.55, 0.25, Color(0.22, 0.25, 0.52))
	var backdrop: Backdrop = $Backdrop
	backdrop.night = 1.0
	backdrop.put_colossus_to_sleep(0.01)
	var air: Environment = backdrop.get_node("WorldEnvironment").environment
	air.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	air.volumetric_fog_density = 0.003
	backdrop.get_node("Sun").light_energy = 1.25
	backdrop.get_node("Sun").light_volumetric_fog_energy = 0.12
	super()
	RoomManager.room_changed.connect(func(_room: Room) -> void: RoomManager.hero.get_node("KeyLight").light_energy = 1.5, CONNECT_ONE_SHOT)


func _put(parent: Node, piece: String, at: Vector3, turn: float, size: float) -> void:
	var node: Node3D = PIECES[piece].instantiate()
	node.position = at
	node.rotation_degrees.y = turn
	node.scale = Vector3.ONE * size
	parent.add_child(node)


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
