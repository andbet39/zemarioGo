extends Node3D
## Stelle che girano sopra la testa di chi è stordito.

const COUNT := 5
const RADIUS := 0.95
const COLOR := Color(1.0, 0.82, 0.35)

var _time := 0.0


func _ready() -> void:
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.26, 0.26, 0.08)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.albedo_color = COLOR * 1.8
	mesh.material = material
	for i in COUNT:
		# Due triangoli incrociati fanno una stella.
		var star := Node3D.new()
		for turn: float in [0.0, PI]:
			var part := MeshInstance3D.new()
			part.mesh = mesh
			part.rotation.z = turn
			part.position.y = 0.04 if turn == 0.0 else -0.04
			star.add_child(part)
		add_child(star)


func _process(delta: float) -> void:
	_time += delta
	for i in get_child_count():
		var angle := _time * 3.5 + TAU * i / COUNT
		var star := get_child(i) as Node3D
		star.position = Vector3(cos(angle) * RADIUS, 0.12 * sin(_time * 5.0 + i), sin(angle) * RADIUS * 0.6)
		star.rotation.z = _time * 4.0
