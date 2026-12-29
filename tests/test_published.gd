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
	eq(files.size(), 4, "salvataggi della POC")
	for file in files:
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/" + file))
		install_save(file)
		check(GameState.load_game(), file)
		for id: String in old.flags:
			check(GameState.has_flag(id), "%s ha perso %s" % [file, id])
		eq([GameState.checkpoint_room, GameState.checkpoint_entry, GameState.deaths, GameState.play_time], [old.room, old.entry, int(old.deaths), old.time], file)


func test_project_name_never_changes() -> void:
	eq(ProjectSettings.get_setting("application/config/name"), "Il tramonto eterno", "cartella dei salvataggi")


func _published() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PublishedNames.FILE))
