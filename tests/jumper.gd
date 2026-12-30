class_name Jumper
extends TestCase
## Prova tutti i salti possibili da tutti gli appoggi: serve a sapere che un posto non si raggiunge.

## Quanto sopra e sotto un punto si cercano gli appoggi.
const ABOVE := 12.0
const BELOW := 14.0
const JUMP_FRAMES := 60
const WAYS: Array[String] = ["move_left", "move_right", ""]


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


## Salta da ogni appoggio fra `x_from` e `x_to`, uno al metro. Dice da dove si arriva in piedi in un posto che piace a `there`.
func _leaps(x_from: int, x_to: int, height: float, there: Callable) -> Array[Vector2]:
	var hero := RoomManager.hero
	var found: Array[Vector2] = []
	var tries := 0
	for x in range(x_from, x_to + 1):
		for ground in _grounds(x, height):
			if there.call(Vector3(x, ground, 0.0)):
				continue
			for way in WAYS:
				hero.appear(Vector3(x, ground, 0.0), 1)
				hero.health.reset()
				await frames(3)
				await _jump(way, height - BELOW)
				tries += 1
				if hero.is_on_floor() and there.call(hero.position):
					found.append(Vector2(x, ground))
	check(tries > 30, "solo %d salti provati" % tries)
	return found
