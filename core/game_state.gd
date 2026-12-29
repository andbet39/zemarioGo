extends Node
## Progressi della partita e salvataggio. Autoload GameState.
##
## Identificativi: sword, hammer, heart, heart_cripta, rock_*, passo_armored, boss, ember/<stanza>/<nome>, visited/<stanza>.

signal flag_set(id: String)

const BASE_POINTS := 6
const HEART_POINTS := 2
## Quante faville ci sono in tutto il mondo.
const EMBERS := 18
const HEARTS := 2

var save_path := "user://save.json"
var save_enabled := true

var checkpoint_room := ""
var checkpoint_entry := ""
var deaths := 0
## Secondi di gioco, senza menu e pause.
var play_time := 0.0

var _flags: Dictionary[String, bool] = {}


func new_game() -> void:
	_flags.clear()
	checkpoint_room = ""
	checkpoint_entry = ""
	deaths = 0
	play_time = 0.0


func has_flag(id: String) -> bool:
	return _flags.has(id)


func set_flag(id: String) -> void:
	if has_flag(id):
		return
	_flags[id] = true
	save_game()
	flag_set.emit(id)


## Quanti progressi cominciano con `prefix`.
func count_flags(prefix: String) -> int:
	return _flags.keys().filter(func(id: String) -> bool: return id.begins_with(prefix)).size()


func max_points() -> int:
	return BASE_POINTS + HEART_POINTS * count_flags("heart")


func set_checkpoint(room: String, entry: String) -> void:
	checkpoint_room = room
	checkpoint_entry = entry
	save_game()


func has_save() -> bool:
	return not _read().is_empty()


func load_game() -> bool:
	var data := _read()
	if data.is_empty():
		return false
	new_game()
	for id: Variant in data.flags:
		_flags[str(id)] = true
	checkpoint_room = str(data.get("room", ""))
	checkpoint_entry = str(data.get("entry", ""))
	deaths = int(data.get("deaths", 0))
	play_time = float(data.get("time", 0.0))
	return true


func save_game() -> void:
	if not save_enabled:
		return
	# Prima un file provvisorio, poi il cambio di nome: un'interruzione non rovina la partita.
	var draft := save_path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		push_warning("Salvataggio non riuscito: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({
		"flags": _flags.keys(), "room": checkpoint_room, "entry": checkpoint_entry, "deaths": deaths, "time": play_time,
	}))
	file.close()
	DirAccess.rename_absolute(draft, save_path)


## Contenuto del salvataggio; vuoto se manca o non è leggibile.
func _read() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK:
		return {}
	var data: Variant = json.data
	if data is Dictionary and data.get("flags") is Array:
		return data
	return {}
