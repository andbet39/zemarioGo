extends TestCase
## Ciò che compare solo di notte: al tramonto le stanze restano come erano.

const ROOMS: Array[String] = ["bosco", "d1", "d3", "torre", "mura", "cripta", "faro_scogliera", "faro_scala", "faro_lanterna"]
## Le stanze del faro sono sempre di notte.
const WORLD: Array[String] = ["radura", "bosco", "passo", "d1", "d2", "d3", "torre", "mura", "cripta"]


func test_sunset_rooms_are_unchanged() -> void:
	for room in WORLD:
		await _enter(room)
		var here := RoomManager.current_room
		eq(here.find_children("*", "Star", true, false).size(), 0, room + ": stelle al tramonto")
		var night := here.get_node_or_null("Notte")
		eq(night.get_child_count() if night != null else 0, 0, room + ": lastre o fuochi al tramonto")
		if room == "cripta":
			check(here.find_child("LastraDelLume", true, false) is HiddenSlab, "nella Cripta la pietra del lume resta")


func test_new_fires_stay_lit() -> void:
	GameState.set_flag("notte")
	await _enter("mura")
	var fire := _fire()
	check(fire != null and not fire.is_lit, "alle Mura c'è un fuoco spento")
	if fire == null:
		return
	await _touch(fire)
	check(fire.is_lit, "acceso al tocco")
	await _enter("bosco")
	await _touch(_fire())
	await _enter("mura")
	check(_fire().is_lit, "ancora acceso dopo aver toccato un altro fuoco")
	check(GameState.has_flag("fuoco/mura"), "segnato")


func test_new_fire_saves_and_heals() -> void:
	GameState.set_flag("notte")
	for room: String in ["mura", "torre", "cripta"]:
		await _enter(room)
		var fire := _fire()
		check(fire != null, room + ": nessun fuoco")
		if fire == null:
			continue
		check(not RoomManager.near_fire(), room + ": da spento non è un fuoco")
		RoomManager.hero.health.damage(2)
		await _touch(fire)
		eq([GameState.checkpoint_room.get_file(), GameState.checkpoint_entry], [room + ".tscn", "checkpoint"], room + ": si riparte da qui")
		eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, room + ": curato")
		check(RoomManager.near_fire(), room + ": accanto al fuoco")
		await RoomManager.go_to(GameState.checkpoint_room, GameState.checkpoint_entry, true)
		check(RoomManager.hero.position.distance_to(_fire().position) < 0.5, room + ": l'ingresso è al fuoco")


func _enter(room: String) -> void:
	await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
	for node in get_tree().get_nodes_in_group("enemies"):
		node.free()


func _fire() -> Checkpoint:
	return RoomManager.current_room.find_child("Fuoco", true, false) as Checkpoint


func _touch(fire: Checkpoint) -> void:
	RoomManager.hero.appear(fire.position, 1)
	await frames(10)
