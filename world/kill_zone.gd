class_name KillZone
extends Area3D
## Il fondo dei vuoti: chi ci cade perde mezzo cuore e torna sull'ultimo terreno sicuro.
## La crea Room, sotto tutta la stanza.

## Quanto sporge da ogni lato: chi esce dal tetto della Torre cade per 50 metri, e intanto va lontano.
const BEYOND := 60.0


static func under(bounds: Rect2) -> KillZone:
	var zone := KillZone.new()
	zone.name = "KillZone"
	zone.collision_layer = 0
	zone.collision_mask = 2
	zone.monitorable = false
	zone.position = Vector3(bounds.get_center().x, bounds.position.y - 4.0, 0.0)
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	(solid.shape as BoxShape3D).size = Vector3(bounds.size.x + BEYOND * 2.0, 4.0, 6.0)
	zone.add_child(solid)
	zone.body_entered.connect(zone._on_body_entered)
	return zone


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero != null and not RoomManager.transitioning:
		hero.fall()
