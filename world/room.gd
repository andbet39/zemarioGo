class_name Room
extends Node3D
## Una stanza del mondo: limiti della telecamera, punti d'arrivo e contenuto.
## Avviata da sola nell'editor (F6) funziona lo stesso, senza toccare il salvataggio.

@export var bounds := Rect2(-2, -5, 44, 17)
## Nome mostrato la prima volta che si entra.
@export var title := ""
@export var music := &"surface"
## Al chiuso i suoni rimbombano.
@export var interior := false


func _ready() -> void:
	add_child(KillZone.under(bounds))
	if RoomManager.current_room == null and not RoomManager.transitioning:
		RoomManager.adopt.call_deferred(self)


## L'ingresso con quel nome; se non c'è, il primo della stanza.
func entry(id: String) -> RoomEntry:
	var entries := find_children("*", "RoomEntry", true, false)
	for found: RoomEntry in entries:
		if found.name == id:
			return found
	return entries[0] if not entries.is_empty() else null
