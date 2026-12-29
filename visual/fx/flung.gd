class_name Flung
extends Node3D
## Un oggetto che vola via ad arco verso la telecamera, girando su se stesso, e sparisce.

const SECONDS := 1.1
const GRAVITY := 26.0

var velocity := Vector3(4.0, 10.0, 6.0)
var spin := Vector3(7.0, 3.0, 9.0)

var _age := 0.0


## Lancia `scene` dal punto `at`; `direction` è il verso orizzontale.
static func throw(parent: Node, scene: PackedScene, at: Vector3, direction: int) -> Flung:
	var flung := Flung.new()
	flung.velocity.x *= direction
	flung.spin.z *= -direction
	flung.position = at
	var item := scene.instantiate()
	flung.add_child(item)
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 3
	parent.add_child(flung)
	return flung


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= GRAVITY * delta
	position += velocity * delta
	rotation += spin * delta
	if _age >= SECONDS:
		queue_free()
