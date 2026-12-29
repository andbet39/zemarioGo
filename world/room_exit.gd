@tool
class_name RoomExit
extends Area3D
## Uscita verso un'altra stanza: larga 1, alta `height`, con l'origine in basso al centro.

@export_file("*.tscn") var target_room: String
@export var target_entry: String
@export var height := 12.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	(solid.shape as BoxShape3D).size = Vector3(1.0, height, 4.0)
	solid.position.y = height / 2.0
	add_child(solid)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero != null and hero.is_alive():
		RoomManager.go_to(target_room, target_entry)
