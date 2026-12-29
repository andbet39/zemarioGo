class_name Stele
extends Area3D
## Lapide con un'iscrizione: si legge quando ci si ferma davanti.

@export_multiline var text := ""


func _ready() -> void:
	body_entered.connect(func(body: Node3D) -> void:
		if body is Hero and RoomManager.hud != null:
			RoomManager.hud.show_lore(text))
	body_exited.connect(func(body: Node3D) -> void:
		if body is Hero and RoomManager.hud != null and RoomManager.hud.lore_text() == text:
			RoomManager.hud.show_lore(""))
