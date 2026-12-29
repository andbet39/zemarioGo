extends Node
## Avvia uno degli attrezzi di questa cartella: res://tools/run.tscn -- <nome> <argomenti>


func _ready() -> void:
	var tool: Node = load("res://tools/%s.gd" % OS.get_cmdline_user_args()[0]).new()
	add_child(tool)
