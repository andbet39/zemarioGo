class_name ToolRunner
extends Node
## Avvia uno degli attrezzi di questa cartella: res://tools/run.tscn -- <nome> <argomenti>

## Un attrezzo che si pianta non deve restare aperto per sempre. Sono secondi veri, anche quando il gioco corre.
## LIMIT=300 ne concede di più a chi deve giocare in tempo reale.
static var limit_seconds := float(OS.get_environment("LIMIT")) if OS.has_environment("LIMIT") else 100.0


func _ready() -> void:
	var tool: Node = load("res://tools/%s.gd" % OS.get_cmdline_user_args()[0]).new()
	add_child(tool)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > limit_seconds * 1000.0:
		push_error("Tempo scaduto")
		get_tree().quit(1)


## Aggiunge una stanza a `parent` e aspetta che l'eroe ci sia. FLAGS=a,b sono progressi già ottenuti, WHO=mago chi si usa,
## WATER=2 a che livello è l'acqua della città.
static func open_room(parent: Node, path: String) -> Hero:
	GameState.save_enabled = false
	for id in OS.get_environment("FLAGS").split(",", false):
		GameState.set_flag(id)
	if OS.has_environment("WHO"):
		GameState.character = OS.get_environment("WHO")
	GameState.water = int(OS.get_environment("WATER"))
	parent.add_child(load(path).instantiate())
	var tree := parent.get_tree()
	while tree.get_first_node_in_group("hero") == null:
		await tree.process_frame
	await tree.physics_frame
	return tree.get_first_node_in_group("hero") as Hero
