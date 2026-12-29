extends TestCase
## Le stanze del faro: ripari, bracieri, iscrizioni, massi.

const COAST := "res://rooms/faro_scogliera.tscn"
const STAIR := "res://rooms/faro_scala.tscn"
const STEP := 0.5
## (periodo - raffica) * corsa * margine = (4,0 - 1,2) * 8,5 * 0,7
const LONGEST_EXPOSED := 16.7
## 15 secondi a 8,5 unità al secondo, con lo stesso margine.
const LONGEST_WAY_BACK := 89.0


func test_every_exposed_stretch_fits_in_a_calm() -> void:
	await _enter(COAST)
	for route: Dictionary in RouteBot.routes("faro_scogliera"):
		var longest := _longest_exposed(route)
		check(longest > 5.0 and longest <= LONGEST_EXPOSED, "%s: %.1f" % [route.name, longest])


func test_braziers_are_close_enough() -> void:
	await _enter(COAST)
	var way: Array[float] = []
	for fire: MissionBrazier in _all("MissionBrazier"):
		way.append(fire.position.x)
	way.sort()
	for i in way.size() - 1:
		check(way[i + 1] - way[i] <= LONGEST_WAY_BACK, "fra %.0f e %.0f" % [way[i], way[i + 1]])
	# Dall'ultimo fuoco della costa al primo della Scala.
	var left: float = (_all("RoomExit")[0] as Node3D).position.x - way[-1]
	await _enter(STAIR)
	check(left + (_node("Braciere1") as Node3D).position.x <= LONGEST_WAY_BACK, "dalla costa al primo piano")


func test_first_gust_teaches_without_hurting() -> void:
	await _enter(COAST)
	RoomManager.hero.appear(Vector3(6, 0, 0), 1)
	await frames(10)
	check(RoomManager.hero.flame.is_lit, "presa la fiamma")
	Input.action_press("move_right")
	await frames(75)
	Input.action_release("move_right")
	check(not RoomManager.hero.flame.is_lit, "spenta anche correndo")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "nessun danno")


func test_inscription_text() -> void:
	await _enter(COAST)
	eq(_all("Stele").map(func(s: Node) -> String: return s.text), ["Cent'anni ho tenuto acceso un lume sotto il sole.\nNessuno se n'è mai accorto."], "Scogliera")
	await _enter(STAIR)
	eq(_all("Stele").map(func(s: Node) -> String: return s.text), ["Un masso ferma il vento.\nToglilo, e dovrai fermarlo tu."], "Scala")


func test_missions_are_always_at_night() -> void:
	await _enter(COAST)
	eq(Backdrop.shown_night, 1.0, "anche senza il progresso")


func test_rock_shelters_the_whole_floor() -> void:
	await _enter(STAIR)
	for k in [1, 2, 3]:
		var fire: Node3D = _node("Braciere%d" % k)
		var wind: WindZone = _node("Vento%d" % k)
		check(wind.is_sheltered(fire.global_position), "piano %d: al riparo" % k)
		_node("Masso%d" % k).free()
		await frames(3)
		check(not wind.is_sheltered(fire.global_position), "piano %d: scoperto senza masso" % k)


func test_stairs_solvable_with_every_rock_already_broken() -> void:
	await _enter(STAIR)
	for k in [1, 2, 3]:
		_node("Masso%d" % k).free()
	await frames(3)
	for route: Dictionary in RouteBot.routes("faro_scala"):
		var longest := _longest_exposed(route)
		check(longest > 6.0 and longest <= LONGEST_EXPOSED, "%s: %.1f" % [route.name, longest])


func test_rocks_return_until_the_gate_opens() -> void:
	await _enter(STAIR)
	(_node("Masso1") as BreakableRock).take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	await frames(3)
	check(_node("Masso1") == null, "rotto")
	await _enter(COAST)
	await _enter(STAIR)
	check(_node("Masso1") != null, "rientrando torna")
	GameState.set_flag("faro/cancello")
	await _enter(COAST)
	await _enter(STAIR)
	check(_node("Masso1") == null and _node("Masso3") == null, "a cancello aperto la strada resta libera")


func test_lit_braziers_stay_when_leaving() -> void:
	await _enter(STAIR)
	(_node("Braciere2") as MissionBrazier).ignite()
	await _enter(COAST)
	await _enter(STAIR)
	eq([1, 2, 3].map(func(k: int) -> bool: return (_node("Braciere%d" % k) as MissionBrazier).is_burning()), [false, true, false], "solo il secondo")


func test_gate_needs_all_three() -> void:
	await _enter(STAIR)
	for k in [3, 1]:
		(_node("Braciere%d" % k) as MissionBrazier).ignite()
	await frames(3)
	check(not (_node("Cancello") as Gate).is_open, "due non bastano")
	(_node("Braciere2") as MissionBrazier).ignite()
	await frames(3)
	check((_node("Cancello") as Gate).is_open and GameState.has_flag("faro/cancello"), "tre sì")


## Il tratto scoperto più lungo di una strada, un passo alla volta.
func _longest_exposed(route: Dictionary) -> float:
	var longest := 0.0
	var length := 0.0
	var at := Vector2(route.from[0], route.from[1])
	for leg: Variant in route.to:
		var goal := Vector2(leg[0], leg[1])
		var steps := maxi(ceili(at.distance_to(goal) / STEP), 1)
		for i in steps:
			var here := at.lerp(goal, (i + 1.0) / steps)
			length = 0.0 if _is_safe(Vector3(here.x, here.y, 0.0)) else length + at.distance_to(goal) / steps
			longest = maxf(longest, length)
		at = goal
	return longest


func _is_safe(feet: Vector3) -> bool:
	for fire: MissionBrazier in _all("MissionBrazier"):
		if fire.global_position.distance_to(feet) < 1.0:
			return true
	for wind: WindZone in _all("WindZone"):
		var area := Rect2(wind.global_position.x - wind.size.x / 2.0, wind.global_position.y, wind.size.x, wind.size.y)
		if area.has_point(Vector2(feet.x, feet.y)):
			return wind.is_sheltered(feet)
	return true


func _enter(room: String) -> void:
	await RoomManager.go_to(room, "", true)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.free()
	await frames(3)


func _all(kind: String) -> Array[Node]:
	return RoomManager.current_room.find_children("*", kind, true, false)


func _node(id: String) -> Node:
	return RoomManager.current_room.find_child(id, true, false)
