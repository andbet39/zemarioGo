extends Node
## Costruisce con soli blocchi le piante di tools/rooms/layouts.json e fa percorrere
## all'eroe vero ogni strada, saltando con tre anticipi diversi.
## Argomenti: una o più stanze. Blocchi: [nome, x, y, celle x, celle y].

const EARLY := [0.3, 0.8, 1.3]
const MAX_FRAMES := 900


func _ready() -> void:
	var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/rooms/layouts.json"))
	var broken := false
	for room in OS.get_cmdline_user_args().slice(1):
		var world := Node3D.new()
		add_child(world)
		for data: Array in layouts[room].blocks:
			var block: TerrainBlock = load("res://world/terrain_block.tscn").instantiate()
			block.cells = Vector2i(data[3], data[4])
			block.position = Vector3(data[1], data[2], 0.0)
			block.grass_density = 0
			world.add_child(block)
		for route: Dictionary in layouts[room].routes:
			var results: Array[String] = []
			for early: float in EARLY:
				results.append(await _walk(world, route, early))
			broken = broken or results.any(func(text: String) -> bool: return text != "ok")
			print("%s %s: %s" % [room, route.name, ", ".join(results)])
		world.free()
	get_tree().quit(1 if broken else 0)


func _walk(world: Node3D, route: Dictionary, early: float) -> String:
	var hero: Hero = load("res://hero/hero.tscn").instantiate()
	hero.position = Vector3(route.from[0], route.from[1] + 0.05, 0.0)
	world.add_child(hero)
	var result := "ok"
	for leg: Array in route.to:
		if not await _reach(hero, Vector2(leg[0], leg[1]), early):
			result = "fermo a (%.1f, %.1f)" % [hero.position.x, hero.position.y]
			break
	for action in ["jump", "move_left", "move_right"]:
		Input.action_release(action)
	hero.free()
	await get_tree().physics_frame
	return result


func _reach(hero: Hero, goal: Vector2, early: float) -> bool:
	for i in MAX_FRAMES:
		var side := signf(goal.x - hero.position.x)
		Input.action_release("move_left" if side > 0.0 else "move_right")
		Input.action_press("move_right" if side > 0.0 else "move_left")
		var at := hero.position
		var ahead := Vector3(side * (0.5 + early), 0.0, 0.0)
		var wall := _hit(at + Vector3.UP * 0.3, ahead) or _hit(at + Vector3.UP * 1.6, ahead)
		var hole := not _hit(at + Vector3(side * early, 0.3, 0.0), Vector3.DOWN * 1.3)
		var climb := wall and goal.y >= at.y - 0.5
		var leap := hole and goal.y >= at.y - 2.5
		if hero.is_on_floor() and (climb or leap):
			Input.action_press("jump")
		elif hero.velocity.y <= 0.0:
			Input.action_release("jump")
		await get_tree().physics_frame
		if hero.is_on_floor() and absf(at.x - goal.x) < 0.6 and absf(at.y - goal.y) < 0.3:
			return true
		if at.y < -14.0:
			return false
	return false


func _hit(from: Vector3, along: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, from + along, 1)
	return not get_viewport().world_3d.direct_space_state.intersect_ray(query).is_empty()
