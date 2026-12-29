class_name ToolRunner
extends Node
## Avvia uno degli attrezzi di questa cartella: res://tools/run.tscn -- <nome> <argomenti>

## Un attrezzo che si pianta non deve restare aperto per sempre.
const LIMIT_SECONDS := 100.0


func _ready() -> void:
	get_tree().create_timer(LIMIT_SECONDS, true, false, true).timeout.connect(func() -> void:
		push_error("Tempo scaduto")
		get_tree().quit(1))
	var tool: Node = load("res://tools/%s.gd" % OS.get_cmdline_user_args()[0]).new()
	add_child(tool)


## Aggiunge una stanza a `parent` e aspetta che l'eroe ci sia. I flag "a,b" sono progressi già ottenuti.
static func open_room(parent: Node, path: String) -> Hero:
	GameState.save_enabled = false
	for id in OS.get_environment("FLAGS").split(",", false):
		GameState.set_flag(id)
	parent.add_child(load(path).instantiate())
	var tree := parent.get_tree()
	while tree.get_first_node_in_group("hero") == null:
		await tree.process_frame
	await tree.physics_frame
	return tree.get_first_node_in_group("hero") as Hero
