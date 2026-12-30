extends Node
## Apre una stanza per giocarla davvero, senza toccare i salvataggi.
## Argomenti: stanza, livello dell'acqua (0 alta, 1 media, 2 bassa), progressi già ottenuti.

## Ciò che ha già chi arriva in città.
const USUAL: Array[String] = ["sword", "hammer", "notte", "faro/acceso", "seen/citta"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	GameState.save_enabled = false
	GameState.new_game()
	for id in USUAL + Array(args.slice(2)):
		GameState.set_flag(id)
	if OS.has_environment("WHO"):
		GameState.set_flag("mago")
		GameState.character = OS.get_environment("WHO")
	GameState.water = int(args[1]) if args.size() > 1 else 0
	var room: String = "res://rooms/%s.tscn" % args[0].trim_prefix("res://rooms/").trim_suffix(".tscn")
	await RoomManager.go_to(room, "checkpoint", true)
	get_window().title = "Prova: " + args[0]
