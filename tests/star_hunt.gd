class_name StarHunt
extends TestCase
## Come si cercano le stelle cadute: con il lume si prendono, senza non c'è salto che basti.
## Le stanze le dicono i file che la estendono; posti e lanci stanno in tools/rooms/layouts.json.

const PROGRESS := ["sword", "hammer", "boss", "notte", "mago", "faro/cancello", "faro/scala_1", "faro/scala_2", "faro/scala_3",
	"faro/guardiano", "faro/lanterna", "faro/acceso", "rock_bosco", "rock_d1", "rock_d2", "passo_armored"]
## Quanto lontano dalla stella, di lato, si cercano gli appoggi.
const AROUND := 12
## Quanto sopra e sotto.
const ABOVE := 12.0
const BELOW := 14.0
const JUMP_FRAMES := 60


func rooms() -> PackedStringArray:
	return []


func test_reached_with_lume() -> void:
	for room in rooms():
		var stars: Array = _stars(room)
		check(not stars.is_empty(), room + ": nessuna stella nelle piante")
		for data: Dictionary in stars:
			var star := await _enter(room, "mago", data.name)
			if star == null:
				check(false, room + ": manca la stella " + data.name)
				continue
			var flag := star.flag()
			var at := star.position
			var hero := RoomManager.hero
			hero.appear(Vector3(data.from[0], data.from[1], 0.0), int(data.cast))
			await frames(5)
			Input.action_press("hammer")
			await frames(3)
			Input.action_release("hammer")
			await frames(60)
			var bot := RouteBot.new()
			add_child(bot)
			# Si sale poco prima del centro della lastra, dalla parte da cui si arriva.
			var stuck := await bot.walk({"from": data.from, "to": [[data.slab[0] - 0.4 * data.cast, data.slab[1]]]})
			eq(stuck, "", room + ": sulla lastra")
			check(not GameState.has_flag(flag), room + ": presa prima di saltare")
			var way := "move_left" if at.x < hero.position.x else "move_right"
			Input.action_press("jump")
			Input.action_press(way)
			await frames(45)
			Input.action_release("jump")
			Input.action_release(way)
			await frames(20)
			check(GameState.has_flag(flag), room + ": non presa dalla lastra")
			bot.free()


func test_never_without_lume() -> void:
	for room in rooms():
		for data: Dictionary in _stars(room):
			var star := await _enter(room, "arthur", data.name)
			if star == null:
				check(false, room + ": manca la stella " + data.name)
				continue
			await _jump_from_everywhere(room, star.flag(), star.position)


## Da ogni appoggio attorno alla stella, un punto al metro: salto lungo a sinistra, a destra e da fermo.
func _jump_from_everywhere(room: String, flag: String, at: Vector3) -> void:
	var hero := RoomManager.hero
	var tries := 0
	for step in range(-AROUND, AROUND + 1):
		var x := at.x + step
		for ground in _grounds(x, at.y):
			for way: String in ["move_left", "move_right", ""]:
				hero.appear(Vector3(x, ground, 0.0), 1)
				hero.health.reset()
				await frames(3)
				await _jump(way, at.y - BELOW)
				tries += 1
				if GameState.has_flag(flag):
					check(false, "%s: presa senza lume da (%.1f, %.1f)" % [room, x, ground])
					return
	check(tries > 30, "%s: solo %d salti provati" % [room, tries])


## Il salto più lungo, finché non si torna a terra o si cade sotto `bottom`.
func _jump(way: String, bottom: float) -> void:
	var hero := RoomManager.hero
	Input.action_press("jump")
	if way != "":
		Input.action_press(way)
	var airborne := false
	for i in JUMP_FRAMES:
		await get_tree().physics_frame
		if not hero.is_on_floor():
			airborne = true
		elif airborne:
			break
		if hero.position.y < bottom:
			break
	Input.action_release("jump")
	if way != "":
		Input.action_release(way)


## Le quote su cui si può stare in piedi a questa x, dalla più alta.
func _grounds(x: float, height: float) -> Array[float]:
	var found: Array[float] = []
	var space := get_viewport().world_3d.direct_space_state
	var bottom := height - BELOW
	var y := height + ABOVE
	while y > bottom:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y, 0.0), Vector3(x, bottom, 0.0), 1))
		if hit.is_empty():
			break
		var ground: float = hit.position.y
		if hit.normal.y > 0.9 and not _solid(Vector3(x, ground + 0.9, 0.0)):
			found.append(ground)
		y = ground - 0.5
	return found


func _solid(at: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = 1
	return not get_viewport().world_3d.direct_space_state.intersect_point(query, 1).is_empty()


## La stanza di notte, senza mostri e senza uscite; restituisce la stella `wanted`.
func _enter(room: String, who: String, wanted: String) -> SkyPiece:
	RoomManager.reset()
	GameState.new_game()
	for id: String in PROGRESS:
		GameState.set_flag(id)
	GameState.character = who
	await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
	for node in get_tree().get_nodes_in_group("enemies"):
		node.free()
	for way in RoomManager.current_room.find_children("*", "RoomExit", true, false):
		way.free()
	return RoomManager.current_room.find_child(wanted, true, false) as SkyPiece


func _stars(room: String) -> Array:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/rooms/layouts.json"))[room]
	return plan.get("stars", [])
