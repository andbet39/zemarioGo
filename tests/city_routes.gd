class_name CityRoutes
extends RouteBot
## Le strade della città: ognuna dice a quali livelli vale, che cosa serve e chi la percorre. L'eroe vero le fa tutte.
## Tappe in più: {"on": galleggiante}, {"toss": anemone}, {"take": stella}, {"cast": verso} per il lume del Mago.

const STEER_FRAMES := 240
const ALWAYS: Array[String] = ["sword", "hammer", "notte", "mago", "faro/acceso", "seen/cambio"]
const KINDS := ["RoomEntry", "RoomExit", "Checkpoint", "WaterBell", "HitSwitch", "Star", "BreakableRock"]
## Quanto si può essere lontani dal posto a cui la strada dice di arrivare.
const NEAR := 1.6


static func rooms() -> PackedStringArray:
	var found: PackedStringArray = []
	for file in ResourceLoader.list_directory("res://rooms/"):
		if file.begins_with("citta_") and file.ends_with(".tscn"):
			found.append(file.get_basename())
	return found


## Le strade di una stanza; quelle con "back" valgono anche al ritorno. Da un'uscita si torna dal suo ingresso.
static func of(id: String, room: Room) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for route: Dictionary in RouteBot.routes(id):
		all.append(route)
		if not route.get("back", false):
			continue
		var home := route.duplicate()
		home.erase("back")
		home.name = route.name + ", ritorno"
		home.start = route.end
		home.end = route.start
		var points: Array = route.to.duplicate()
		points.reverse()
		home.from = points.pop_front()
		var way := room.find_child(route.end, true, false) as RoomExit
		if way != null:
			home.start = door(room, way)
			var entry := room.entry(home.start)
			home.from = [entry.position.x, entry.position.y]
		points.append(route.from)
		home.to = points
		all.append(home)
	return all


## L'ingresso che sta alla stessa porta di un'uscita: quello da cui si arriva dalla stanza dove porta.
static func door(room: Room, way: RoomExit) -> String:
	var name_of_entry := "from_" + way.target_room.get_file().get_basename().trim_prefix("citta_")
	return name_of_entry if room.entry(name_of_entry).name == name_of_entry else ""


## I nodi con un nome a cui le strade si riferiscono.
static func spots(room: Room) -> Dictionary[String, Node3D]:
	var found: Dictionary[String, Node3D] = {}
	for node in room.find_children("*", "Node3D", true, false):
		var script: Script = node.get_script()
		while script != null and script.get_global_name() not in KINDS:
			script = script.get_base_script()
		if script != null and (String(node.name) not in found or node is RoomEntry):
			found[String(node.name)] = node
	return found


## Tutte le strade di queste stanze, a ogni livello, con entrambi i personaggi.
func walk_city(names: PackedStringArray, only := "", levels := [0, 1, 2]) -> PackedStringArray:
	var failed: PackedStringArray = []
	for id in names:
		var plan: Room = load("res://rooms/%s.tscn" % id).instantiate()
		var routes := CityRoutes.of(id, plan)
		# Le stanze vicine si caricherebbero in sottofondo mentre qui se ne aprono e chiudono decine: meglio averle già.
		for way: RoomExit in plan.find_children("*", "RoomExit", true, false):
			RoomManager._scene(way.target_room)
		plan.free()
		for level: int in levels:
			for route in routes:
				if float(level) not in route.levels or only != "" and only not in route.name:
					continue
				for who: String in ["arthur", "mago"]:
					if route.get("who", who) != who:
						continue
					# Corsa e salto sono gli stessi: ad Arthur i salti troppo presto e troppo tardi, ad Ambrosius quelli giusti.
					var moments := [0.3, 0.8, 1.3] if route.has("who") else [0.3, 1.3] if who == "arthur" else [0.8]
					for moment: float in moments:
						early = moment
						await _open(id, level, route, who)
						var stuck := await walk(route)
						if stuck == "" and RoomManager.hero.health.points < RoomManager.hero.health.max_points:
							stuck = "arriva ferito"
						if stuck != "":
							_opened = []
							failed.append("%s, livello %d, %s, %s (%.1f): %s" % [id, level, route.name, who, early, stuck])
							break
	return failed


## La stanza si rifà solo quando cambia qualcosa di ciò che la compone.
var _opened := []
## Vero appena un anemone lo ha lanciato.
var _from_anemone := false


func _open(id: String, level: int, route: Dictionary, who: String) -> void:
	var needs: Array = route.get("needs", [])
	var star := "stella/%s/%s" % [id, route.end]
	GameState.character = who
	var key := [id, level, needs]
	if key == _opened and not GameState.has_flag(star):
		RoomManager.equip_hero()
		return
	_opened = key
	# Chi è morto sta ancora tornando al fuoco.
	while RoomManager.transitioning or RoomManager.hero != null and not RoomManager.hero.is_alive():
		await get_tree().physics_frame
	GameState.new_game()
	GameState.character = who
	for flag: String in ALWAYS + needs:
		GameState.set_flag(flag)
	GameState.water = level
	await RoomManager.go_to("res://rooms/%s.tscn" % id, "asciutto", true)
	for node in get_tree().get_nodes_in_group("enemies"):
		node.free()
	for way in RoomManager.current_room.find_children("*", "RoomExit", true, false):
		way.free()


func _leg(leg: Variant) -> bool:
	if not leg is Dictionary:
		await _rise(leg)
		return await super(leg)
	var room := RoomManager.current_room
	if leg.has("on"):
		var raft := room.find_child(leg.on, true, false) as Node3D
		return await _reach(func() -> Vector2: return Vector2(raft.position.x, raft.position.y))
	if leg.has("toss"):
		return await _toss(room.find_child(leg.toss, true, false))
	if leg.has("take"):
		return await _take(room.find_child(leg.take, true, false))
	if leg.has("cast"):
		return await _cast(int(leg.cast))
	return await super(leg)


func _steer(x: float) -> void:
	var away := x - RoomManager.hero.position.x
	Input.action_release("move_left" if away > 0.0 else "move_right")
	if absf(away) > 0.25:
		Input.action_press("move_right" if away > 0.0 else "move_left")
	else:
		Input.action_release("move_right" if away > 0.0 else "move_left")


## Lanciato da un anemone verso un posto alto e vicino, prima sale dritto: di lato ci finirebbe sotto.
func _rise(leg: Array) -> void:
	var hero := RoomManager.hero
	var x := hero.position.x
	while _from_anemone and absf(leg[0] - x) < 4.0 and hero.velocity.y > 1.0 and hero.position.y < leg[1] + 0.1:
		_steer(x)
		await get_tree().physics_frame
	_from_anemone = false


## Cade sull'anemone e si fa lanciare. Da terra ci si salta dal bordo, come farebbe chiunque.
func _toss(anemone: Anemone) -> bool:
	var hero := RoomManager.hero
	for i in STEER_FRAMES:
		if not is_instance_valid(anemone) or not hero.is_alive():
			return false
		_steer(anemone.position.x)
		var side := signf(anemone.position.x - hero.position.x)
		var hole := not _hit(hero.position + Vector3(side * early, 0.3, 0.0), Vector3.DOWN * 1.3)
		if hero.is_on_floor() and (hole or _hit(hero.position + Vector3.UP * 0.3, Vector3(side * (0.5 + early), 0.0, 0.0))) and absf(anemone.position.x - hero.position.x) > 1.0:
			Input.action_press("jump")
		elif hero.velocity.y <= 0.0:
			Input.action_release("jump")
		var before := hero.velocity.y
		await get_tree().physics_frame
		if hero.velocity.y - before > 18.0 and hero.velocity.y > 22.0:
			_from_anemone = true
			return true
	return false


## In volo o saltando, finché la stella non è presa.
func _take(star: Star) -> bool:
	var hero := RoomManager.hero
	var flag := star.flag()
	var at := star.position
	for i in STEER_FRAMES:
		if not hero.is_alive():
			return false
		_steer(at.x)
		if hero.is_on_floor() and absf(at.x - hero.position.x) < 3.2:
			Input.action_press("jump")
		await get_tree().physics_frame
		if GameState.has_flag(flag):
			return true
	return false


func _cast(side: int) -> bool:
	release()
	RoomManager.hero.facing = side
	await get_tree().physics_frame
	Input.action_press("hammer")
	for i in 3:
		await get_tree().physics_frame
	Input.action_release("hammer")
	for i in 50:
		await get_tree().physics_frame
	return true
