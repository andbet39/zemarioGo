class_name EndTrigger
extends Area3D
## Oltre l'ultimo cancello la storia finisce. Di notte è già finita: da qui si guarda il regno.


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	body_entered.connect(func(body: Node3D) -> void:
		if body is Hero and (body as Hero).is_alive():
			if Backdrop.is_night():
				RoomManager.open_realm()
			else:
				RoomManager.finish())
