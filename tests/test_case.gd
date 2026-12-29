class_name TestCase
extends Node
## Base dei test: ogni metodo test_* gira su un'istanza nuova.

var failures: PackedStringArray = []


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)


func eq(got: Variant, want: Variant, msg: String) -> void:
	check(got == want, "%s: atteso %s, ottenuto %s" % [msg, want, got])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Mette al posto della partita uno dei salvataggi di tests/fixtures/saves.
func install_save(file: String) -> void:
	write_save(FileAccess.get_file_as_string("res://tests/fixtures/saves/" + file))


func write_save(text: String) -> void:
	GameState.flush()
	var file := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Ciò che c'è adesso nel file della partita.
func saved() -> Dictionary:
	GameState.flush()
	return JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path))
