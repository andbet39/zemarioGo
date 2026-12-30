extends TestCase
## I luoghi della mappa del regno.


func test_states_follow_progress() -> void:
	eq(Places.state("faro"), Places.State.DARK, "prima della notte")
	GameState.set_flag("notte")
	eq([Places.state("faro"), Places.title("faro")], [Places.State.OPEN, "Il faro spento"], "di notte")
	GameState.set_flag("faro/acceso")
	eq([Places.state("faro"), Places.title("faro")], [Places.State.DONE, "Il faro"], "faro acceso")


func test_late_players_find_new_places_open() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	GameState.set_flag("notte")
	eq(Places.state("faro"), Places.State.OPEN, "raggiungibile")
	check(Places.is_new("faro"), "segnato come nuovo")
	GameState.set_flag("seen/faro")
	check(not Places.is_new("faro"), "dopo il primo viaggio non più")


func test_done_places_stay_reachable() -> void:
	for id in ["notte", "faro/acceso"]:
		GameState.set_flag(id)
	check(Places.can_travel("faro"), "ci si torna")
	check(not Places.is_new("faro"), "ma non è nuovo")


func test_every_place_leads_to_a_real_entry() -> void:
	for id: String in Places.LIST:
		var place: Dictionary = Places.LIST[id]
		check(ResourceLoader.exists(place.room), id + ": stanza")
		var room: Room = load(place.room).instantiate()
		var entry := room.entry(place.entry)
		check(entry != null and entry.name == place.entry, id + ": ingresso " + place.entry)
		if id != "regno":
			eq(Places.of_room(place.room), id, id + ": prefisso della stanza")
		room.free()


func test_every_fire_is_real() -> void:
	for id: String in Places.LIST:
		for fire: Dictionary in Places.LIST[id].fires:
			var room: Room = load(fire.room).instantiate()
			var entry := room.entry(fire.entry)
			check(entry != null and entry.name == fire.entry, "%s: ingresso %s" % [fire.name, fire.entry])
			var found := room.find_children("*", "Checkpoint", true, false).any(func(brazier: Checkpoint) -> bool:
				return brazier.entry_id == fire.entry and brazier.flag == fire.flag)
			check(found, "%s: nessun braciere con ingresso %s e progresso '%s'" % [fire.name, fire.entry, fire.flag])
			room.free()


func test_only_lit_fires_are_offered() -> void:
	GameState.set_flag("notte")
	eq(_names("regno"), ["Bosco", "Sala del Martello"], "all'inizio della notte")
	GameState.set_flag("fuoco/torre")
	eq(_names("regno"), ["Bosco", "Sala del Martello", "Torre"], "con la torre")
	eq(_names("faro"), ["Riva"], "nel faro, solo la riva")
	for brazier: String in ["scogliera_b", "scogliera_c", "scala_1", "scala_2", "scala_3", "lanterna"]:
		GameState.set_flag("faro/" + brazier)
	eq(_names("faro"), ["Riva", "Scogliera", "Porta della torre", "Scala, in basso", "Scala, a metà", "Scala, in alto", "Lanterna"], "tutti")


func _names(id: String) -> Array:
	return Places.fires(id).map(func(fire: Dictionary) -> String: return fire.name)
