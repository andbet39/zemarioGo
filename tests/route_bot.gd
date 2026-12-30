class_name RouteBot
extends Node
## Guida l'eroe vero lungo le strade di tools/rooms/layouts.json, premendo i tasti come un giocatore.
## Una tappa è un punto [x, y] oppure {"ride": nome} per salire su una piattaforma mobile e farsi portare.

const MAX_FRAMES := 900

## Quanto prima del bordo si salta.
var early := 0.8


static func routes(room: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/rooms/layouts.json"))[room].routes


## Tutte le strade di queste stanze, con tre anticipi del salto. Restituisce quelle su cui si è fermato.
func walk_rooms(rooms: PackedStringArray) -> PackedStringArray:
	var failed: PackedStringArray = []
	for room in rooms:
		await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
		for node in get_tree().get_nodes_in_group("enemies"):
			node.free()
		# Le uscite porterebbero altrove a metà strada.
		for way in RoomManager.current_room.find_children("*", "RoomExit", true, false) + RoomManager.current_room.find_children("*", "EndTrigger", true, false):
			way.free()
		for route: Dictionary in RouteBot.routes(room):
			for moment: float in [0.3, 0.8, 1.3]:
				early = moment
				var stuck := await walk(route)
				if stuck != "":
					failed.append("%s, %s (anticipo %.1f): %s" % [room, route.name, early, stuck])
	return failed


## Vuoto se la strada si percorre, altrimenti dove si è fermato.
func walk(route: Dictionary) -> String:
	var hero := RoomManager.hero
	hero.appear(Vector3(route.from[0], route.from[1], 0.0), 1)
	hero.health.reset()
	await get_tree().physics_frame
	var result := ""
	for leg: Variant in route.to:
		var there: bool = await _leg(leg)
		if not there:
			result = "fermo a (%.1f, %.1f) andando a %s" % [hero.position.x, hero.position.y, leg]
			break
	release()
	return result


func _leg(leg: Variant) -> bool:
	return await _ride(leg.ride) if leg is Dictionary else await _reach(func() -> Vector2: return Vector2(leg[0], leg[1]))


func release() -> void:
	for action in ["jump", "move_left", "move_right"]:
		Input.action_release(action)


## Aspetta che la piattaforma sia ferma vicino, ci sale e resta sopra fino all'altro capo.
func _ride(lift_name: String) -> bool:
	release()
	var lift := RoomManager.current_room.find_child(lift_name, true, false) as Lift
	var start := lift.start_position()
	for i in MAX_FRAMES * 2:
		await get_tree().physics_frame
		if lift.position.distance_to(start) < 0.05 and lift.time_to_leave() > 1.3:
			break
	if not await _reach(func() -> Vector2: return Vector2(lift.position.x, lift.position.y)):
		return false
	release()
	for i in MAX_FRAMES * 2:
		await get_tree().physics_frame
		if lift.position.distance_to(start + lift.travel) < 0.05:
			return absf(RoomManager.hero.position.y - lift.position.y) < 0.3
	return false


func _reach(target: Callable) -> bool:
	var hero := RoomManager.hero
	var room := RoomManager.current_room
	var left := MAX_FRAMES
	while left > 0:
		left -= 1
		if RoomManager.current_room != room or RoomManager.transitioning:
			return true
		if _fight():
			left += 1
			await get_tree().physics_frame
			continue
		var goal: Vector2 = target.call()
		var side := signf(goal.x - hero.position.x)
		Input.action_release("move_left" if side > 0.0 else "move_right")
		Input.action_press("move_right" if side > 0.0 else "move_left")
		var at := hero.position
		var ahead := Vector3(side * (0.5 + early), 0.0, 0.0)
		var wall := _hit(at + Vector3.UP * 0.3, ahead) or _hit(at + Vector3.UP * 1.6, ahead)
		var hole := not _hit(at + Vector3(side * early, 0.3, 0.0), Vector3.DOWN * 1.3)
		var climb := (wall or absf(goal.x - at.x) < 5.2 and goal.y > at.y + 1.0) and goal.y >= at.y - 0.5
		var leap := hole and goal.y >= at.y - 2.5
		# Una pedana sopra la testa si prende di lato: prima ci si scosta.
		if hero.is_on_floor() and goal.y > at.y + 1.0 and _hit(at + Vector3.UP * 2.0, Vector3.UP * 3.0):
			climb = false
		if hero.is_on_floor() and goal.y > at.y + 1.0 and _is_under(goal):
			await _step_aside(-side)
			continue
		if hero.is_on_floor() and (climb or leap):
			Input.action_press("jump")
		elif hero.velocity.y <= 0.0:
			Input.action_release("jump")
		await get_tree().physics_frame
		if hero.is_on_floor() and absf(at.x - goal.x) < 0.9 and absf(at.y - goal.y) < 0.4:
			return true
		if not hero.is_alive():
			return false
	return false


## Vero se proprio la pedana da raggiungere fa da soffitto.
func _is_under(goal: Vector2) -> bool:
	var above := _collider(RoomManager.hero.position + Vector3.UP * 2.0, Vector3.UP * 3.0)
	return above != null and above == _collider(Vector3(goal.x, goal.y + 0.3, 0.0), Vector3.DOWN)


## Fino a uscire da sotto la pedana.
func _step_aside(side: float) -> void:
	Input.action_release("jump")
	Input.action_release("move_right" if side < 0.0 else "move_left")
	Input.action_press("move_left" if side < 0.0 else "move_right")
	for i in 36:
		await get_tree().physics_frame
		if not _hit(RoomManager.hero.position + Vector3(side * 1.4, 0.3, 0.0), Vector3.DOWN * 1.3):
			break


## Chi gioca davvero qui affronta i mostri; vero se per questo fotogramma ha già deciso i tasti.
func _fight() -> bool:
	return false


func _hit(from: Vector3, along: Vector3) -> bool:
	return _collider(from, along) != null


func _collider(from: Vector3, along: Vector3) -> Object:
	var query := PhysicsRayQueryParameters3D.create(from, from + along, 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(query).get("collider")
