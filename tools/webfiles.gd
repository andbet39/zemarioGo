extends Node
## Scrive in export_presets.cfg l'elenco dei file che servono al gioco: parte da scene e script nostri e segue
## ciò che ognuno usa. Le stanze "_prova" non si pubblicano. Il resto dei pacchetti KayKit rimane fuori, così la versione web pesa poco.

const FOLDERS := ["arena", "rooms", "ui", "core", "hero", "enemies", "world", "visual", "assets/audio"]
const KINDS := ["tscn", "tres", "gd", "gdshader", "gdshaderinc", "ogg"]
const PRESET := "res://export_presets.cfg"


func _ready() -> void:
	var todo: Array[String] = ["res://icon.svg"]
	for folder: String in FOLDERS:
		_collect("res://" + folder, todo)
	var wanted: Dictionary[String, bool] = {}
	var names := RegEx.create_from_string("\"(res://[^\"]+\\.\\w+)\"")
	while not todo.is_empty():
		var path: String = todo.pop_back()
		if path in wanted or not FileAccess.file_exists(path):
			continue
		wanted[path] = true
		for used in ResourceLoader.get_dependencies(path):
			# "uid::tipo::percorso" oppure solo il percorso.
			var file := used.get_slice("::", used.get_slice_count("::") - 1)
			todo.append(ResourceUID.ensure_path(file) if file.begins_with("uid://") else file)
		if path.get_extension() == "gd":
			for found in names.search_all(FileAccess.get_file_as_string(path)):
				todo.append(found.get_string(1))
	var files := wanted.keys()
	files.sort()
	var list := ", ".join(files.map(func(f: String) -> String: return "\"%s\"" % f))
	var text := FileAccess.get_file_as_string(PRESET)
	var line := RegEx.create_from_string("export_files=PackedStringArray\\([^)]*\\)")
	var out := FileAccess.open(PRESET, FileAccess.WRITE)
	out.store_string(line.sub(text, "export_files=PackedStringArray(%s)" % list))
	out.close()
	print("File per il web: %d" % files.size())
	get_tree().quit()


func _collect(folder: String, into: Array[String]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in KINDS and not file.begins_with("test_room") and not "_prova" in file:
			into.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		_collect(folder.path_join(inner), into)
