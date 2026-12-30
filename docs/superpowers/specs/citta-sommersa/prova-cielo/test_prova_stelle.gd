extends TestCase
const STARS := {
	"bosco": {"from": [28.5, 0], "cast": -1, "to": [[25.0, 3.3], [21.8, 0]]},
	"d1": {"from": [22.0, 0], "cast": -1, "to": [[18.8, 3.3], [15.4, 0]]},
	"d3": {"from": [14.6, 0], "cast": 1, "to": [[18.4, 3.3], [22.0, 0]]},
	"torre": {"from": [0.8, 42], "cast": 1, "to": [[4.2, 45.3], [1.2, 42]]},
	"faro_scogliera": {"from": [1.2, 0], "cast": 1, "to": [[5.0, 3.3], [2.4, 0]]},
	"faro_scala": {"from": [14.6, 30], "cast": 1, "to": [[17.0, 33.3], [14.2, 30]]},
	"faro_lanterna": {"from": [0.0, 0], "cast": 1, "to": [[3.4, 3.3], [0.6, 0]]},
}

func _enter(room: String, who: String) -> Ember:
	for id in ["sword", "hammer", "boss", "notte", "mago", "faro/cancello", "faro/scala_1", "faro/scala_2", "faro/scala_3", "faro/guardiano", "faro/lanterna", "faro/acceso", "rock_bosco", "rock_d1", "rock_d2", "passo_armored"]:
		GameState.set_flag(id)
	GameState.character = who
	await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
	for node in get_tree().get_nodes_in_group("enemies"):
		node.free()
	for way in RoomManager.current_room.find_children("*", "RoomExit", true, false):
		way.free()
	return RoomManager.current_room.find_child("stellaprova", true, false)

func test_reached_with_lume() -> void:
	for room: String in STARS:
		if OS.has_environment("SOLO"):
			continue
		RoomManager.reset()
		GameState.new_game()
		var star := await _enter(room, "mago")
		var data: Dictionary = STARS[room]
		var flag := star.flag()
		var hero := RoomManager.hero
		hero.appear(Vector3(data.from[0], data.from[1], 0), data.cast)
		await frames(5)
		Input.action_press("hammer")
		await frames(3)
		Input.action_release("hammer")
		await frames(60)
		var bot := RouteBot.new()
		add_child(bot)
		var stuck := await bot.walk({"name": "s", "from": data.from, "to": [data.to[0]]})
		# Dalla lastra: salto verso la stella.
		Input.action_press("jump")
		var way: String = "move_left" if star.position.x < hero.position.x else "move_right"
		Input.action_press(way)
		for i in 45:
			await frames(1)
		Input.action_release("jump")
		Input.action_release(way)
		await frames(20)
		print(room, " lume: preso=", GameState.has_flag(flag), " ", stuck)
		check(GameState.has_flag(flag), room)

func test_never_without_lume() -> void:
	for room: String in STARS:
		if OS.get_environment("SOLO") != room:
			continue
		RoomManager.reset()
		GameState.new_game()
		var star := await _enter(room, "arthur")
		var flag := star.flag()
		var at := star.position
		var hero := RoomManager.hero
		var tries := 0
		var near := 99.0
		for k in 41:
			var x := at.x - 20.0 + k
			# Il punto d'appoggio più alto sotto la stella a questa x, più quelli sotto.
			var y := at.y + 3.0
			while y > at.y - 14.0:
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, 0), Vector3(x, at.y - 14.0, 0), 1)
				var hit := get_viewport().world_3d.direct_space_state.intersect_ray(q)
				if hit.is_empty():
					break
				var ground: float = hit.position.y
				if hit.normal.y > 0.9 and not _solid(Vector3(x, ground + 0.9, 0)):
					for way: String in ["move_left", "move_right", ""]:
						for wait: int in [0, 14]:
							hero.appear(Vector3(x, ground, 0), 1)
							hero.health.reset()
							await frames(3)
							Input.action_press("jump")
							if wait == 0 and way != "":
								Input.action_press(way)
							for i in 50:
								if i == wait and way != "":
									Input.action_press(way)
								await frames(1)
								near = minf(near, hero.position.distance_to(at))
							Input.action_release("jump")
							if way != "":
								Input.action_release(way)
							tries += 1
				y = ground - 2.5
			if GameState.has_flag(flag):
				check(false, "%s: preso senza lume da x=%.1f" % [room, x])
				break
		print(room, " senza lume: preso=", GameState.has_flag(flag), " tentativi ", tries, " distanza minima %.1f" % near)

func _solid(at: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = at
	q.collision_mask = 1
	return not get_viewport().world_3d.direct_space_state.intersect_point(q, 1).is_empty()
