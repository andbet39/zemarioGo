extends Node
## Percorre tutte le strade delle stanze indicate, con tre anticipi di salto.
## Argomenti: una o più stanze.


func _ready() -> void:
	GameState.save_enabled = false
	for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss", "faro/cancello", "faro/guardiano"]:
		GameState.set_flag(id)
	var bot := RouteBot.new()
	add_child(bot)
	var broken := false
	for room in OS.get_cmdline_user_args().slice(1):
		await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
		for node in get_tree().get_nodes_in_group("enemies"):
			node.free()
		for way in RoomManager.current_room.find_children("*", "RoomExit", true, false) + RoomManager.current_room.find_children("*", "EndTrigger", true, false):
			way.free()
		for route: Dictionary in RouteBot.routes(room):
			var results: PackedStringArray = []
			for early: float in [0.3, 0.8, 1.3]:
				bot.early = early
				var stuck: String = await bot.walk(route)
				results.append("ok" if stuck == "" else stuck)
				broken = broken or stuck != ""
			print("%s %s: %s" % [room, route.name, ", ".join(results)])
	get_tree().quit(1 if broken else 0)
