extends TestCase
## Le strade di layouts.json percorse dall'eroe nelle stanze vere, senza nemici e con i passaggi aperti.

const ROOMS := "d1,d2,d3,torre"


func test_every_route_is_walkable() -> void:
	for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d2", "passo_armored", "boss"]:
		GameState.set_flag(id)
	var bot := RouteBot.new()
	add_child(bot)
	for room in ROOMS.split(","):
		await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
		for node in get_tree().get_nodes_in_group("enemies"):
			node.free()
		# Le uscite porterebbero altrove a metà strada.
		for way in RoomManager.current_room.find_children("*", "RoomExit", true, false):
			way.free()
		for route: Dictionary in RouteBot.routes(room):
			for early: float in [0.3, 0.8, 1.3]:
				bot.early = early
				var stuck: String = await bot.walk(route)
				check(stuck == "", "%s, %s (anticipo %.1f): %s" % [room, route.name, early, stuck])
