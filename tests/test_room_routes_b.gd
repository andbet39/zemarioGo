extends TestCase
## Le strade di layouts.json percorse dall'eroe nelle stanze vere, senza nemici e con i passaggi aperti.

const ROOMS := "d1,d2,d3,torre,cripta,faro_scogliera,faro_scala"


func test_every_route_is_walkable() -> void:
	for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss", "faro/cancello"]:
		GameState.set_flag(id)
	var bot := RouteBot.new()
	add_child(bot)
	for room in ROOMS.split(","):
		await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
		for node in get_tree().get_nodes_in_group("enemies"):
			node.free()
		# Le uscite porterebbero altrove a metà strada.
		for way in RoomManager.current_room.find_children("*", "RoomExit", true, false) + RoomManager.current_room.find_children("*", "EndTrigger", true, false):
			way.free()
		for route: Dictionary in RouteBot.routes(room):
			for early: float in [0.3, 0.8, 1.3]:
				bot.early = early
				var stuck: String = await bot.walk(route)
				check(stuck == "", "%s, %s (anticipo %.1f): %s" % [room, route.name, early, stuck])


func test_arrivals_stay_where_they_are() -> void:
	for room in ROOMS.split(","):
		var path := "res://rooms/%s.tscn" % room
		var probe: Room = load(path).instantiate()
		var names := probe.find_children("*", "RoomEntry", true, false).map(func(e: Node) -> String: return e.name)
		probe.free()
		for entry: String in names:
			# Eroe nuovo ogni volta, come quando si riprende la partita.
			RoomManager.reset()
			await RoomManager.go_to(path, entry, true)
			await frames(30)
			eq(RoomManager.current_room.scene_file_path, path, "%s/%s: si resta nella stanza" % [room, entry])
			var at := RoomManager.current_room.entry(entry).position
			check(RoomManager.hero.position.distance_to(at) < 0.3, "%s/%s: fermo all'ingresso, non a %s" % [room, entry, RoomManager.hero.position])
