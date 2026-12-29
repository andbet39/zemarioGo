@tool
class_name ForestLayer
extends Node3D
## Sparge modelli KayKit in un'area, sempre allo stesso modo per lo stesso seme.
## Serve per il bosco dietro il piano di gioco e per le sagome in primo piano.

## Quanto le radici stanno sotto il bordo dell'inquadratura.
const ROOT_MARGIN := 0.02

@export var models: Array[PackedScene]:
	set(value):
		models = value
		_rebuild()
## x e z dell'area: position è l'angolo in fondo a sinistra.
@export var area := Rect2(0, -10, 40, 5):
	set(value):
		area = value
		_rebuild()
@export var count := 20:
	set(value):
		count = value
		_rebuild()
## Intervalli di x da lasciare liberi, per aprire la vista.
@export var clearings: Array[Vector2]:
	set(value):
		clearings = value
		_rebuild()
@export var scale_range := Vector2(1.0, 1.5):
	set(value):
		scale_range = value
		_rebuild()
@export var material: Material:
	set(value):
		material = value
		_rebuild()
@export var random_seed := 1:
	set(value):
		random_seed = value
		_rebuild()
@export var cast_shadow := true
## Per il primo piano: scende con la telecamera, così le radici restano sotto il bordo dell'inquadratura.
@export var below_view := false

var _places: PackedVector3Array
var _rest_height := 0.0


func _ready() -> void:
	_rebuild()
	_rest_height = position.y
	# Dopo la telecamera, che si muove nello stesso passo.
	process_physics_priority = 1
	set_physics_process(below_view and not Engine.is_editor_hint())


## Mai più in alto di dove è stato messo: salendo esce dall'inquadratura.
func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Il punto più lontano dello strato è quello che vede il bordo più in basso.
	var distance := camera.global_position.z - area.position.y
	var bottom := camera.global_position.y - distance * tan(deg_to_rad(camera.fov / 2.0))
	position.y = minf(_rest_height, bottom - ROOT_MARGIN)


func places() -> PackedVector3Array:
	return _places


func _rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children(true):
		if child is MultiMeshInstance3D:
			child.free()
	_places.clear()
	if models.is_empty():
		return
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var groups: Array[Array] = []
	groups.resize(models.size())
	for i in count:
		# Una posizione per fascia, così non si formano né buchi né mucchi casuali.
		var x := area.position.x + area.size.x * (i + random.randf()) / count
		var at := Vector3(x, 0.0, random.randf_range(area.position.y, area.end.y))
		var size := random.randf_range(scale_range.x, scale_range.y)
		var turn := random.randf() * TAU
		var tint := random.randf_range(0.75, 1.2)
		var model := random.randi() % models.size()
		if clearings.any(func(gap: Vector2) -> bool: return x > gap.x and x < gap.y):
			continue
		_places.append(at)
		groups[model].append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at), Color(tint, tint, tint)])
	for i in models.size():
		if not groups[i].is_empty():
			_add_group(mesh_of(models[i]), groups[i])


func _add_group(mesh: Mesh, items: Array) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = items.size()
	for i in items.size():
		multi.set_instance_transform(i, items[i][0])
		multi.set_instance_color(i, items[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, false, Node.INTERNAL_MODE_BACK)


static func mesh_of(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var found: Mesh = (root as MeshInstance3D).mesh if root is MeshInstance3D else (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	root.free()
	return found
