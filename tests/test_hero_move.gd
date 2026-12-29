extends TestCase

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")

var hero: Hero


func test_full_jump_clears_step_of_4() -> void:
	check(await _jump_height(60) >= 4.1, "salto pieno")


func test_short_press_jumps_lower() -> void:
	var height := await _jump_height(3)
	check(height > 0.5 and height < 2.6, "salto breve: %.2f" % height)


func test_running_jump_clears_gap_of_6() -> void:
	check(await _run_and_jump_over(6.0), "vuoto da 6")


func test_cannot_clear_gap_of_8() -> void:
	check(not await _run_and_jump_over(8.0), "vuoto da 8")


func test_coyote_jump() -> void:
	check(await _jump_after_edge(5), "5 frame dopo il bordo deve saltare")
	check(not await _jump_after_edge(10), "10 frame dopo il bordo non deve saltare")


func test_jump_buffer() -> void:
	check(await _jump_before_landing(5), "5 frame prima di toccare terra deve saltare")
	check(not await _jump_before_landing(10), "10 frame prima non deve saltare")


func test_stays_on_plane() -> void:
	_floor(0, 0, 60)
	_hero(2, 0.1)
	Input.action_press("move_right")
	for i in 120:
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 10:
			Input.action_release("jump")
		await frames(1)
	check(hero.position.x > 10.0, "si è mosso")
	eq(hero.position.z, 0.0, "z")


func test_control_disabled_ignores_input() -> void:
	_floor(0, 0, 20)
	_hero(6, 0.1)
	hero.control_enabled = false
	await frames(10)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(30)
	eq(hero.position.x, 6.0, "x")
	check(hero.is_on_floor(), "resta a terra")


func _floor(x: float, y: float, width: float) -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(roundi(width / 2.0), 1)
	block.position = Vector3(x, y, 0)
	add_child(block)


func _hero(x: float, y: float) -> void:
	hero = HERO.instantiate()
	hero.position = Vector3(x, y, 0)
	add_child(hero)


## Svuota la scena, per provare due casi nello stesso test.
func _reset() -> void:
	for action in ["move_right", "jump"]:
		Input.action_release(action)
	for child in get_children():
		child.free()
	await frames(2)


func _jump_height(hold_frames: int) -> float:
	_floor(0, 0, 20)
	_hero(6, 0.1)
	await frames(10)
	var ground := hero.position.y
	var top := ground
	Input.action_press("jump")
	for i in 90:
		if i == hold_frames:
			Input.action_release("jump")
		await frames(1)
		top = maxf(top, hero.position.y)
	return top - ground


func _run_and_jump_over(gap: float) -> bool:
	_floor(0, 0, 20)
	_floor(20 + gap, 0, 20)
	_hero(8, 0.1)
	await frames(10)
	Input.action_press("move_right")
	for i in 180:
		if hero.position.x > 19.85:
			Input.action_press("jump")
		await frames(1)
		if hero.is_on_floor() and hero.position.x > 20 + gap - 0.5:
			return hero.position.y > -0.1
	return false


func _jump_after_edge(delay: int) -> bool:
	await _reset()
	_floor(0, 0, 10)
	_hero(6, 0.1)
	await frames(10)
	Input.action_press("move_right")
	for i in 120:
		if not hero.is_on_floor():
			break
		await frames(1)
	await frames(delay)
	Input.action_press("jump")
	await frames(2)
	return hero.velocity.y > 5.0


func _jump_before_landing(lead: int) -> bool:
	# Prima misura quanti passi dura la caduta, poi la ripete premendo in anticipo.
	await _reset()
	_floor(0, 0, 20)
	_hero(6, 6)
	var fall := 0
	while fall < 120 and not hero.is_on_floor():
		await frames(1)
		fall += 1
	await _reset()
	_floor(0, 0, 20)
	_hero(6, 6)
	await frames(fall - lead)
	Input.action_press("jump")
	for i in lead + 5:
		await frames(1)
		if hero.velocity.y > 5.0:
			return true
	return false
