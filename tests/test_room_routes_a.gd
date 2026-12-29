extends TestCase
## Le strade di layouts.json percorse dall'eroe nelle stanze vere, senza nemici e con i passaggi aperti.

const ROOMS := "radura,bosco,passo,mura"


func test_every_route_is_walkable() -> void:
	for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss"]:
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


func test_closed_gate_and_rock_stop_the_hero() -> void:
	GameState.set_flag("sword")
	for data: Array in [["passo", 27.0, 30.6], ["bosco", 38.8, 40.2]]:
		await RoomManager.go_to("res://rooms/%s.tscn" % data[0], "", true)
		for node in get_tree().get_nodes_in_group("enemies"):
			node.free()
		var hero := RoomManager.hero
		hero.appear(Vector3(data[1], 0.0 if data[0] == "passo" else 6.0, 0.0), 1)
		Input.action_press("move_right")
		var farthest := 0.0
		for i in 300:
			if i % 40 == 0:
				Input.action_press("jump")
			elif i % 40 == 25:
				Input.action_release("jump")
			if i % 30 == 10:
				Input.action_press("sword")
			elif i % 30 == 12:
				Input.action_release("sword")
			await frames(1)
			farthest = maxf(farthest, hero.position.x)
		for action in ["move_right", "jump", "sword"]:
			Input.action_release(action)
		check(farthest < data[2], "%s: arrivato a x = %.1f" % [data[0], farthest])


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
