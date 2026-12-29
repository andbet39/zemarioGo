extends TestCase
## Chi gioca già ha questi nomi nel suo salvataggio: se uno sparisce, sparisce un suo progresso.


func test_no_published_name_disappears() -> void:
	var now := PublishedNames.collect()
	for id: String in _published().flags:
		check(id in now.flags, "sparito: " + id)
	for room: String in _published().entries:
		for entry: String in _published().entries[room]:
			check(entry in now.entries.get(room, []), "sparito l'ingresso %s/%s" % [room, entry])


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
