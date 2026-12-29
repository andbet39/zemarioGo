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
	GameState.flush()
	var other := _other()
	check(other.load_game(), "si carica")
	check(other.has_flag("sword") and not other.has_flag("hammer"), "progressi")
	eq(other.deaths, 3, "morti")
	eq(other.play_time, 125.5, "tempo")
	eq(other.checkpoint_room + "#" + other.checkpoint_entry, "res://rooms/bosco.tscn#checkpoint", "checkpoint")
	other.free()


func test_set_flag_saves_within_the_frame() -> void:
	GameState.set_flag("rock_d2")
	await get_tree().process_frame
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


## Accendere un braciere segna due o tre progressi nello stesso istante: il disco si tocca una volta sola.
func test_progress_of_one_moment_is_written_once() -> void:
	GameState.set_flag("a")
	await frames(2)
	GameState.set_flag("b")
	GameState.set_flag("c")
	GameState.set_checkpoint("res://rooms/bosco.tscn", "checkpoint")
	await frames(2)
	eq(saved().flags, ["a", "b", "c"], "tutto scritto")
	eq(saved().entry, "checkpoint", "anche il fuoco")
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path + ".bak"))
	eq(before.flags, ["a"], "la copia è quella del momento prima")


## Chi chiude, ricarica o ricomincia nello stesso istante non perde l'ultimo progresso.
func test_pending_progress_is_never_lost() -> void:
	GameState.set_flag("a")
	GameState.set_flag("b")
	check(GameState.has_save(), "c'è già una partita")
	GameState.new_game()
	eq(saved().flags, ["a", "b"], "ricominciando")
	check(GameState.load_game() and GameState.has_flag("b"), "e si riprende")
	await frames(3)
	eq(saved().flags, ["a", "b"], "niente si sovrascrive dopo")
	GameState.set_flag("c")
	GameState.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	# Dal file com'è: saved() scriverebbe da sé ciò che è in sospeso.
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))
	eq(on_disk.flags, ["a", "b", "c"], "chiudendo la finestra")
