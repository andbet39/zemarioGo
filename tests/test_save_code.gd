extends TestCase


func test_code_round_trip() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	var code := GameState.export_code()
	check(code.begins_with("TRAMONTO1.") and code.length() < 1500, "lungo %d" % code.length())
	GameState.new_game()
	check(GameState.import_code(code), "importato")
	eq(GameState.count_flags("ember/"), 18, "faville")
	eq([GameState.checkpoint_room, GameState.deaths, GameState.play_time], ["res://rooms/bosco.tscn", 12, 2710.5], "resto della partita")
	GameState.new_game()
	check(GameState.load_game() and GameState.has_flag("boss"), "anche su disco")


func test_code_survives_spaces_and_line_breaks() -> void:
	GameState.set_flag("sword")
	var code := GameState.export_code()
	GameState.new_game()
	check(GameState.import_code("  " + code.insert(20, "\n").insert(40, " ") + "\n"), "spazi e a capo")
	check(GameState.has_flag("sword"), "progressi")


func test_bad_code_leaves_the_game_alone() -> void:
	GameState.set_flag("sword")
	var code := GameState.export_code()
	GameState.flush()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	for bad: String in ["", "ciao", code.left(-5), code.replace("TRAMONTO1", "TRAMONTO9"), "TRAMONTO1.AAAA.00000000", code.erase(30), code + code]:
		check(not GameState.import_code(bad), "rifiutato: " + bad.left(20))
	check(GameState.has_flag("sword"), "in memoria")
	eq(FileAccess.get_file_as_string(GameState.save_path), before, "su disco")


## Impronta giusta, contenuto sbagliato: non è una partita.
func test_well_made_code_with_wrong_data_is_refused() -> void:
	for data: Dictionary in [{}, {"flags": 3}, {"flags": [], "deaths": [1]}, {"flags": [], "time": "ieri"}, {"flags": [], "room": 5}]:
		check(SaveCode.unpack(SaveCode.pack(data)).is_empty(), "rifiutato: %s" % data)


func test_code_keeps_fields_from_a_newer_game() -> void:
	write_save(JSON.stringify({"version": 9, "flags": ["futuro/x"], "novita": 1}))
	GameState.load_game()
	var code := GameState.export_code()
	GameState.new_game()
	check(GameState.import_code(code), "importato")
	eq([saved().version, saved().get("novita")], [9.0, 1.0], "niente si perde per strada")
