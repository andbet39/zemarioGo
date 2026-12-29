extends TestCase

const STATE := preload("res://core/game_state.gd")


func test_every_heart_adds_one() -> void:
	eq(GameState.max_points(), 6, "tre cuori")
	GameState.set_flag("heart")
	eq(GameState.max_points(), 8, "quattro")
	GameState.set_flag("heart_cripta")
	eq(GameState.max_points(), 10, "cinque")


func test_round_trip() -> void:
	GameState.set_flag("sword")
	GameState.deaths = 3
	GameState.play_time = 125.5
	GameState.set_checkpoint("res://rooms/bosco.tscn", "checkpoint")
	var other := _other()
	check(other.load_game(), "si carica")
	check(other.has_flag("sword") and not other.has_flag("hammer"), "progressi")
	eq(other.deaths, 3, "morti")
	eq(other.play_time, 125.5, "tempo")
	eq(other.checkpoint_room + "#" + other.checkpoint_entry, "res://rooms/bosco.tscn#checkpoint", "checkpoint")
	other.free()


func test_set_flag_saves_immediately() -> void:
	GameState.set_flag("rock_d2")
	var other := _other()
	check(other.load_game() and other.has_flag("rock_d2"), "salvato subito")
	other.free()


func test_missing_file() -> void:
	check(not GameState.has_save(), "nessun salvataggio")
	check(not GameState.load_game(), "nulla da caricare")


func test_corrupt_file_is_ignored() -> void:
	for text in ["", "{", "[]", "{\"flags\":3}"]:
		var file := FileAccess.open(GameState.save_path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		check(not GameState.has_save() and not GameState.load_game(), "ignorato: '%s'" % text)
		GameState.new_game()
		check(not GameState.has_flag("sword"), "si ricomincia")


func test_save_disabled_writes_nothing() -> void:
	GameState.save_enabled = false
	GameState.set_flag("sword")
	check(not FileAccess.file_exists(GameState.save_path), "nessun file")


func test_max_points() -> void:
	eq(GameState.max_points(), 6, "senza cuore")
	GameState.set_flag("heart")
	eq(GameState.max_points(), 8, "con il cuore")


func test_count_flags() -> void:
	GameState.set_flag("ember/a")
	GameState.set_flag("ember/b")
	GameState.set_flag("ember/b")
	GameState.set_flag("sword")
	eq(GameState.count_flags("ember/"), 2, "faville")


func test_runner_never_uses_real_save() -> void:
	check(GameState.save_path != "user://save.json", GameState.save_path)


func _other() -> Node:
	var other: Node = STATE.new()
	other.save_path = GameState.save_path
	return other
