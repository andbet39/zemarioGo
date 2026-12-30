extends Jumper
## La Piazza: le tre catene, il cancello, il balcone.

const SQUARE := "res://rooms/citta_piazza.tscn"
const ORDERS := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]


func test_gate_needs_three_chains() -> void:
	for order: Array in ORDERS:
		GameState.new_game()
		await RoomManager.go_to(SQUARE, "asciutto", true)
		for i in 3:
			check(not _gate().is_open, "%s: chiuso con %d" % [order, i])
			GameState.set_flag(CityGraph.CHAINS[order[i]])
			await frames(2)
		check(_gate().is_open, "%s: aperto con tre" % [order])
	await RoomManager.go_to(SQUARE, "asciutto", true)
	check(_gate().is_open, "anche tornandoci")


func test_chain_falls_once() -> void:
	GameState.set_flag("citta/catena_tetti")
	await RoomManager.go_to(SQUARE, "asciutto", true)
	check(not _chain().has_fallen(), "la si trova ancora appesa")
	await frames(130)
	check(_chain().has_fallen(), "e la si vede cadere")
	var others := _chains().filter(func(chain: GiantChain) -> bool: return chain.has_fallen())
	eq(others.size(), 1, "solo lei")
	await RoomManager.go_to(SQUARE, "asciutto", true)
	check(_chain().has_fallen(), "poi è già a terra")


## Al balcone dei Tetti si sale solo dalla zattera, con l'acqua alta.
func test_balcony_only_by_raft() -> void:
	for level in 3:
		GameState.water = level
		await RoomManager.go_to(SQUARE, "asciutto", true)
		for node: Node in get_tree().get_nodes_in_group("enemies") + RoomManager.current_room.find_children("*", "RoomExit", true, false):
			node.free()
		# Con l'acqua alta si prova da terra: la zattera è proprio il modo giusto.
		if level == 0:
			RoomManager.current_room.find_child("Zattera", true, false).free()
			await frames(2)
		var from := await _leaps(1, 26, 0.0, func(at: Vector3) -> bool: return at.x < 8.5 and at.y > 1.0)
		check(from.is_empty(), "a livello %d ci si arriva da %s" % [level, from])


func _gate() -> Gate:
	return RoomManager.current_room.find_child("Cancello", true, false)


func _chains() -> Array:
	return RoomManager.current_room.find_children("*", "GiantChain", true, false)


func _chain() -> GiantChain:
	return _chains().filter(func(chain: GiantChain) -> bool: return chain.flag == "citta/catena_tetti")[0]
