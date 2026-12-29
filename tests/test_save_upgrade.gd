extends TestCase
## Il salvataggio cambia nel tempo e a volte si rovina: chi gioca non deve accorgersene.


func test_first_upgrade_keeps_a_copy() -> void:
	install_save("v1_meta.json")
	var before := FileAccess.get_file_as_string(GameState.save_path)
	GameState.load_game()
	GameState.set_flag("notte")
	eq(_text(".v1"), before, "copia della POC")
	eq(saved().get("version"), 2.0, "versione")
	eq(saved().get("character"), "arthur", "personaggio")


func test_the_copy_of_the_poc_is_made_once() -> void:
	install_save("v1_meta.json")
	var before := FileAccess.get_file_as_string(GameState.save_path)
	GameState.load_game()
	install_save("v1_inizio.json")
	GameState.load_game()
	eq(_text(".v1"), before, "resta la prima")


func test_broken_save_comes_back_from_the_copy() -> void:
	GameState.set_flag("sword")
	await frames(2)
	GameState.set_flag("hammer")
	await frames(2)
	write_save("{rotto")
	check(GameState.has_save() and GameState.load_game(), "recuperato")
	check(GameState.has_flag("sword"), "al più si perde l'ultimo passo")


func test_missing_save_comes_back_from_the_copy() -> void:
	GameState.set_flag("sword")
	await frames(2)
	GameState.set_flag("hammer")
	await frames(2)
	DirAccess.remove_absolute(GameState.save_path)
	check(GameState.load_game() and GameState.has_flag("sword"), "chiuso a metà del cambio di nome")


func test_broken_save_without_copy_is_set_aside() -> void:
	write_save("{rotto")
	GameState.new_game()
	GameState.save_game()
	eq(_text(".rotto"), "{rotto", "messo da parte")
	check(GameState.has_save(), "la partita nuova c'è")


func test_broken_file_never_replaces_the_good_copy() -> void:
	GameState.set_flag("sword")
	await frames(2)
	GameState.set_flag("hammer")
	await frames(2)
	write_save("{rotto")
	GameState.save_game()
	var copy: Variant = JSON.parse_string(_text(".bak"))
	check(copy is Dictionary and "sword" in copy.flags, "copia ancora buona")


func test_newer_save_keeps_what_we_do_not_know() -> void:
	write_save(JSON.stringify({"version": 9, "flags": ["sword", "futuro/x"], "room": "", "entry": "", "deaths": 0, "time": 0.0, "novita": {"a": 1}}))
	GameState.load_game()
	GameState.set_flag("hammer")
	check("futuro/x" in saved().flags, "progresso sconosciuto")
	eq(saved().get("novita"), {"a": 1.0}, "campo sconosciuto")
	eq(saved().get("version"), 9.0, "la versione non torna indietro")


func test_character_is_remembered() -> void:
	GameState.set("character", "mago")
	GameState.save_game()
	GameState.set("character", "arthur")
	GameState.load_game()
	eq(GameState.get("character"), "mago", "chi si stava usando")


func test_new_game_forgets_the_old_one() -> void:
	write_save(JSON.stringify({"version": 9, "character": "mago", "flags": ["sword"], "novita": 1}))
	GameState.load_game()
	GameState.new_game()
	GameState.save_game()
	eq([saved().get("version"), saved().get("character"), saved().has("novita")], [2.0, "arthur", false], "tutto daccapo")


func test_new_heart_adds_life_but_not_to_the_ending() -> void:
	for id in ["heart", "heart_cripta", "heart_lume"]:
		GameState.set_flag(id)
	eq([GameState.max_points(), GameState.poc_hearts()], [12, 2], "vita e conti")
	var ending: Ending = load("res://ui/ending.gd").new()
	eq(ending.stats()["Cuori antichi"], "2 / 2", "nel finale")
	ending.free()


func _text(suffix: String) -> String:
	var path := GameState.save_path + suffix
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
