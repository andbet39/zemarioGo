class_name PublishedNames
extends Node
## I nomi che stanno già nei salvataggi di chi gioca: progressi e ingressi delle stanze.
## Da attrezzo (tools/published.sh) aggiunge i nuovi a FILE; non ne toglie mai.

const FILE := "res://tests/fixtures/published.json"
const ROOMS := "res://rooms/"
## Progressi che non stanno in una stanza ma nel codice.
const IN_CODE: Array[String] = ["notte", "mago", "seen/cambio", "heart_corona", "alba", "citta/ladro", "citta/rossa"]


## {"flags": [String], "entries": {"<stanza>": [String]}}, letti dalle stanze come sono adesso.
static func collect() -> Dictionary:
	var flags: Dictionary[String, bool] = {}
	var entries := {}
	for id in IN_CODE:
		flags[id] = true
	for id: String in Places.LIST:
		if Places.LIST[id].done != "":
			flags[Places.LIST[id].done] = true
			flags["seen/" + id] = true
	for file in DirAccess.get_files_at(ROOMS):
		if not file.ends_with(".tscn") or file.begins_with("test_room"):
			continue
		var name_of_room := file.get_basename()
		var room: Node = load(ROOMS + file).instantiate()
		flags["visited/" + name_of_room] = true
		for ember: Ember in room.find_children("*", "Ember", true, false):
			flags[ember.flag()] = true
		for star: Star in room.find_children("*", "Star", true, false):
			flags[star.flag()] = true
		for pickup: Pickup in room.find_children("*", "Pickup", true, false):
			flags[pickup.flag if pickup.flag != "" else pickup.item] = true
		for rock: BreakableRock in room.find_children("*", "BreakableRock", true, false):
			if rock.flag != "":
				flags[rock.flag] = true
		for fire: Checkpoint in room.find_children("*", "Checkpoint", true, false):
			if fire.flag != "":
				flags[fire.flag] = true
		for hit: HitSwitch in room.find_children("*", "HitSwitch", true, false):
			flags[hit.flag] = true
		for chain: GiantChain in room.find_children("*", "GiantChain", true, false):
			flags[chain.flag + GiantChain.SEEN] = true
		for gate: Gate in room.find_children("*", "Gate", true, false):
			if gate.open_flag != "":
				flags[gate.open_flag] = true
		for enemy: Enemy in room.find_children("*", "Enemy", true, false):
			if enemy.defeat_flag != "":
				flags[enemy.defeat_flag] = true
		var ways: Array = room.find_children("*", "RoomEntry", true, false).map(func(way: Node) -> String: return String(way.name))
		ways.sort()
		entries[name_of_room] = ways
		room.free()
	var ids := flags.keys()
	ids.sort()
	return {"flags": ids, "entries": entries}


func _ready() -> void:
	var known := {"flags": [], "entries": {}}
	if FileAccess.file_exists(FILE):
		known = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var now := collect()
	var added := _join(known.flags, now.flags)
	for room: String in now.entries:
		if room not in known.entries:
			known.entries[room] = []
		added += _join(known.entries[room], now.entries[room])
	var out := FileAccess.open(FILE, FileAccess.WRITE)
	out.store_string(JSON.stringify(known, "\t") + "\n")
	out.close()
	print("Nomi pubblicati: %d progressi, %d nomi nuovi" % [known.flags.size(), added])
	get_tree().quit()


func _join(into: Array, names: Array) -> int:
	var before := into.size()
	for id: String in names:
		if id not in into:
			into.append(id)
	into.sort()
	return into.size() - before
