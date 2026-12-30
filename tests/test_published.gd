extends TestCase
## Chi gioca già ha questi nomi nel suo salvataggio: se uno sparisce, sparisce un suo progresso.


func test_no_published_name_disappears() -> void:
	var now := PublishedNames.collect()
	for id: String in _published().flags:
		check(id in now.flags, "sparito: " + id)
	for room: String in _published().entries:
		for entry: String in _published().entries[room]:
			check(entry in now.entries.get(room, []), "sparito l'ingresso %s/%s" % [room, entry])


## Quando la città si pubblica questi nomi entrano nei salvataggi: l'attrezzo li deve trovare tutti.
func test_the_city_names_are_all_collected() -> void:
	var now := PublishedNames.collect()
	var wanted: Array[String] = ["seen/citta", "citta/ladro", "citta/rossa", "citta/scala", "citta/scorciatoia", "citta/mosaico", "citta/campanaro", "citta/campana",
		"rock_cisterne", "rock_archivio"]
	for chain in CityGraph.CHAINS:
		wanted.append_array([chain, chain + GiantChain.SEEN])
	for star: Dictionary in StarSky.LIST.campana.stars:
		wanted.append(star.id)
	for room in ["radura", "mura", "faro_scogliera"]:
		wanted.append("stella/%s/riva" % room)
	for fire: Dictionary in Places.LIST.citta.fires:
		if fire.flag != "":
			wanted.append(fire.flag)
	for room in CityRoutes.rooms():
		wanted.append("visited/" + room)
	for id in wanted:
		check(id in now.flags, "manca " + id)
	# E nessun progresso della città scritto nel codice resta fuori.
	for id in _city_flags():
		check(id in now.flags, "manca %s, che è nel codice" % id)


func _city_flags() -> Array[String]:
	var found: Array[String] = []
	var quoted := RegEx.create_from_string("\"(citta/[a-z_]+)\"")
	for folder in ["core", "world/city", "world/water", "world", "rooms", "enemies/raiders", "ui"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd") or file.ends_with(".tscn"):
				for hit in quoted.search_all(FileAccess.get_file_as_string("res://%s/%s" % [folder, file])):
					found.append(hit.get_string(1))
	check(found.size() > 10, "solo %d nomi nel codice" % found.size())
	return found


func test_every_old_save_loads_whole() -> void:
	var files := DirAccess.get_files_at("res://tests/fixtures/saves")
	eq(files.size(), 6, "salvataggi della POC e della missione del faro")
	for file in files:
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/" + file))
		install_save(file)
		check(GameState.load_game(), file)
		for id: String in old.flags:
			check(GameState.has_flag(id), "%s ha perso %s" % [file, id])
		eq([GameState.checkpoint_room, GameState.checkpoint_entry, GameState.deaths, GameState.play_time], [old.room, old.entry, int(old.deaths), old.time], file)


## Ogni progresso di questi salvataggi deve stare nell'elenco dei nomi da non cambiare mai, e portare in una stanza vera.
func test_every_name_in_the_saves_is_published() -> void:
	for file in DirAccess.get_files_at("res://tests/fixtures/saves"):
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/" + file))
		for id: String in old.flags:
			check(id in _published().flags, "%s: %s non è fra i nomi pubblicati" % [file, id])
		# Chi ha appena cominciato non ha ancora toccato un fuoco.
		check(old.room == "" or old.entry in _published().entries.get(old.room.get_file().get_basename(), []), "%s: ingresso %s" % [file, old.entry])


func test_lighthouse_saves_resume_where_they_were() -> void:
	for data: Array in [["v2_faro.json", "faro_scala", "arthur"], ["v2_mago.json", "faro_lanterna", "mago"]]:
		install_save(data[0])
		RoomManager.reset()
		check(GameState.load_game(), data[0])
		await RoomManager.start_from_save()
		eq([RoomManager.current_room.scene_file_path.get_file(), RoomManager.hero.character.id], [data[1] + ".tscn", data[2]], data[0])


func test_project_name_never_changes() -> void:
	eq(ProjectSettings.get_setting("application/config/name"), "Il tramonto eterno", "cartella dei salvataggi")


func _published() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PublishedNames.FILE))
