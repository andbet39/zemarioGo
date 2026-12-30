extends Node
## Progressi della partita e salvataggio. Autoload GameState.
##
## Identificativi: sword, hammer, heart, heart_cripta, rock_*, passo_armored, boss, ember/<stanza>/<nome>, visited/<stanza>.
## Una volta pubblicati non si cambiano: stanno nei salvataggi di chi gioca (tests/fixtures/published.json).
##
## Accanto alla partita: .bak è quella del passo prima, .v1 quella della prima versione del gioco, .rotto un file illeggibile.

signal flag_set(id: String)

const BASE_POINTS := 6
const HEART_POINTS := 2
## Quante faville ci sono in tutto il mondo.
const EMBERS := 18
const HEARTS := 2
## I cuori che contano nel finale: quelli delle avventure nuove allungano la vita e basta.
const POC_HEARTS: Array[String] = ["heart", "heart_cripta"]
const SAVE_VERSION := 2
const FIRST_CHARACTER := "arthur"
const KNOWN_FIELDS: Array[String] = ["version", "character", "flags", "room", "entry", "deaths", "time", "water"]
const WATER_LEVELS := 3

var save_path := "user://save.json"
var save_enabled := true

var checkpoint_room := ""
var checkpoint_entry := ""
var deaths := 0
## Secondi di gioco, senza menu e pause.
var play_time := 0.0
## Chi si sta usando.
var character := FIRST_CHARACTER
## A che livello le campane hanno lasciato l'acqua della città: 0 alta, 1 media, 2 bassa.
var water := 0

var _flags: Dictionary[String, bool] = {}
var _version := SAVE_VERSION
## Campi scritti da una versione più nuova del gioco: non li capiamo, ma tornano nel file come erano.
var _unknown := {}
## C'è qualcosa di nuovo da scrivere a fine fotogramma.
var _pending := false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		flush()


func new_game() -> void:
	flush()
	_flags.clear()
	checkpoint_room = ""
	checkpoint_entry = ""
	deaths = 0
	play_time = 0.0
	character = FIRST_CHARACTER
	water = 0
	_version = SAVE_VERSION
	_unknown = {}


func has_flag(id: String) -> bool:
	return _flags.has(id)


func set_flag(id: String) -> void:
	if has_flag(id):
		return
	_flags[id] = true
	_save_soon()
	flag_set.emit(id)


## Quanti progressi cominciano con `prefix`.
func count_flags(prefix: String) -> int:
	return _flags.keys().filter(func(id: String) -> bool: return id.begins_with(prefix)).size()


func max_points() -> int:
	return BASE_POINTS + HEART_POINTS * count_flags("heart")


func poc_hearts() -> int:
	return POC_HEARTS.filter(has_flag).size()


func set_checkpoint(room: String, entry: String) -> void:
	checkpoint_room = room
	checkpoint_entry = entry
	_save_soon()


func set_water(index: int) -> void:
	water = clampi(index, 0, WATER_LEVELS - 1)
	_save_soon()


func has_save() -> bool:
	flush()
	return _readable_path() != ""


func load_game() -> bool:
	flush()
	var path := _readable_path()
	if path == "":
		return false
	var data := _read(path)
	if not data.has("version") and not FileAccess.file_exists(save_path + ".v1"):
		DirAccess.copy_absolute(path, save_path + ".v1")
	_restore(data)
	return true


## La partita in una riga di testo, da copiare altrove.
func export_code() -> String:
	return SaveCode.pack(_data())


## Mette la partita di un codice al posto di questa. Se il codice non è valido non cambia niente.
func import_code(code: String) -> bool:
	var data := SaveCode.unpack(code)
	if data.is_empty():
		return false
	_restore(data)
	save_game()
	return true


func _restore(data: Dictionary) -> void:
	new_game()
	for id: Variant in data.flags:
		_flags[str(id)] = true
	checkpoint_room = str(data.get("room", ""))
	checkpoint_entry = str(data.get("entry", ""))
	deaths = int(data.get("deaths", 0))
	play_time = float(data.get("time", 0.0))
	character = str(data.get("character", FIRST_CHARACTER))
	var level: Variant = data.get("water")
	water = clampi(int(level), 0, WATER_LEVELS - 1) if level is float or level is int else 0
	_version = maxi(int(data.get("version", 0)), SAVE_VERSION)
	for field: String in data:
		if field not in KNOWN_FIELDS:
			_unknown[field] = data[field]


## Un braciere o un nemico battuto segnano più progressi nello stesso istante, e ogni scrittura costa
## qualche millesimo: si scrive una volta sola, alla fine di questo fotogramma.
func _save_soon() -> void:
	if not _pending:
		_pending = true
		flush.call_deferred()


## Scrive subito ciò che è rimasto in sospeso.
func flush() -> void:
	if _pending:
		save_game()


func save_game() -> void:
	_pending = false
	if not save_enabled:
		return
	# Prima un file provvisorio, poi il cambio di nome: un'interruzione non rovina la partita.
	var draft := save_path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		push_warning("Salvataggio non riuscito: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(_data()))
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + (".rotto" if _read(save_path).is_empty() else ".bak"))
	DirAccess.rename_absolute(draft, save_path)


func _data() -> Dictionary:
	var data := _unknown.duplicate(true)
	data.merge({
		"version": _version, "character": character, "flags": _flags.keys(),
		"room": checkpoint_room, "entry": checkpoint_entry, "deaths": deaths, "time": play_time, "water": water,
	}, true)
	return data


## La partita, o la sua copia se la partita manca o è rovinata; vuoto se non c'è niente da riprendere.
func _readable_path() -> String:
	for path: String in [save_path, save_path + ".bak"]:
		if not _read(path).is_empty():
			return path
	return ""


## Contenuto di un salvataggio; vuoto se manca o non è leggibile.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = json.data
	if data is Dictionary and data.get("flags") is Array:
		return data
	return {}
