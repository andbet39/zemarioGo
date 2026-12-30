extends TestCase
## Suonata la prima ora il lago si abbassa ovunque, e in tre vecchie stanze affiora una riva con una stella.

## Stanza: dove affiora, a che quota, le sponde (x, y) da una parte e dall'altra.
const SHORES := {
	"radura": [Vector2(34, 38), -3.0, Vector2(32, 0), Vector2(40, 0)],
	"mura": [Vector2(6, 10), -2.0, Vector2(4, 0), Vector2(12, 2)],
	"faro_scogliera": [Vector2(60, 64), -3.0, Vector2(58, 0), Vector2(66, 0)],
}

var hero: Hero


func test_nothing_changes_before() -> void:
	for id: String in SHORES:
		await _open(id, false)
		var middle := _middle(id)
		check(_ground(middle).is_empty(), id + ": sotto non c'è niente")
		check(not _has_star(), id + ": nessuna stella")
		check(absf(_lake() - Backdrop.LAKE) < 0.001, id + ": il lago di sempre")
		var life := hero.health.points
		_fall_at(id, middle)
		await frames(90)
		eq(hero.health.points, life - 1, id + ": si cade come prima")


func test_shore_catches_and_lets_out() -> void:
	for id: String in SHORES:
		for who in ["arthur", "mago"]:
			for side in [-1, 1]:
				await _open(id, true, who)
				var what := "%s, %s, %s" % [id, who, "a sinistra" if side < 0 else "a destra"]
				var life := hero.health.points
				_fall_at(id, _middle(id))
				await frames(60)
				eq(hero.health.points, life, what + ": non costa niente")
				check(hero.is_on_floor() and absf(hero.position.y - SHORES[id][1]) < 0.1, "%s: in piedi sulla riva, %s" % [what, hero.position])
				check(GameState.has_flag("stella/%s/riva" % id), what + ": stella presa")
				var bank: Vector2 = SHORES[id][2 if side < 0 else 3]
				check(await _climb(side, bank), "%s: risalito, %s" % [what, hero.position])


func test_lake_is_low_everywhere() -> void:
	var seen := 0
	for file in DirAccess.get_files_at("res://rooms"):
		if not file.ends_with(".tscn") or file.begins_with("citta_") or file == "test_room.tscn":
			continue
		if not "backdrop.tscn" in FileAccess.get_file_as_string("res://rooms/" + file):
			continue
		await _open(file.get_basename(), true)
		var backdrop := RoomManager.current_room.get_node_or_null("Backdrop")
		if backdrop == null:
			continue
		seen += 1
		check(absf(_lake() + 4.4) < 0.001, "%s: lago a %.2f" % [file, _lake()])
		check(absf(backdrop.get_node("Reflection").position.y + 8.8) < 0.001, file + ": riflesso")
		for side in ["Far", "Reflection"]:
			check(not backdrop.get_node(side).has_node("Islets"), "%s: isolotti a mezz'aria in %s" % [file, side])
	check(seen >= 7, "solo %d stanze guardate" % seen)


func test_forty_reachable_after() -> void:
	GameState.new_game()
	for id in ["notte", StarSky.LIGHTHOUSE, StarSky.BELL]:
		GameState.set_flag(id)
	eq(StarSky.ids().size(), 40, "quaranta")
	eq(StarSky.ids().filter(StarSky.is_open).size(), 40, "tutte aperte")
	for constellation: String in StarSky.LIST:
		for star: Dictionary in StarSky.LIST[constellation].stars:
			check(star.at != Vector2.ZERO, star.id + " ha un posto")


func _open(id: String, rung: bool, who := "arthur") -> void:
	GameState.new_game()
	for flag: String in ["sword", "hammer", "notte", "mago", "faro/acceso", "seen/cambio"] + ([StarSky.BELL] if rung else []):
		GameState.set_flag(flag)
	GameState.character = who
	await RoomManager.go_to("res://rooms/%s.tscn" % id, "", true)
	hero = RoomManager.hero


## Nel vuoto, venendo dalla sponda di sinistra: è lì che si torna se si cade.
func _fall_at(id: String, x: float) -> void:
	hero.appear(Vector3(x, 1.0, 0.0), 1)
	hero.last_safe_position = Vector3(SHORES[id][2].x, SHORES[id][2].y, 0.0)
	hero.set("_invulnerable_left", 0.0)


func _middle(id: String) -> float:
	return (SHORES[id][0].x + SHORES[id][0].y) / 2.0


func _lake() -> float:
	return RoomManager.current_room.get_node("Backdrop/Lake").position.y


func _has_star() -> bool:
	return RoomManager.current_room.find_children("*", "Star", true, false).any(func(star: Star) -> bool: return star.flag().ends_with("/riva"))


func _ground(x: float) -> Dictionary:
	return hero.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 1.0, 0.0), Vector3(x, -9.0, 0.0), 1))


## Rincorsa dalla parte opposta, poi un salto verso la sponda.
func _climb(side: int, bank: Vector2) -> bool:
	var way := "move_right" if side > 0 else "move_left"
	Input.action_press("jump")
	await frames(6)
	Input.action_press(way)
	await frames(34)
	Input.action_release("jump")
	Input.action_release(way)
	await frames(30)
	return hero.is_on_floor() and absf(hero.position.y - bank.y) < 0.15 and (hero.position.x - _middle(_id())) * side > 1.5


func _id() -> String:
	return RoomManager.current_room.scene_file_path.get_file().get_basename()
