class_name BrazierLock
extends Node
## Quando ci sono tutti i progressi `needs`, in qualunque ordine, segna anche `opens`: di solito apre un Gate.

@export var needs: Array[String] = []
@export var opens := ""


func _ready() -> void:
	GameState.flag_set.connect(_check)
	# Anche per chi ha chiuso il gioco un attimo dopo l'ultimo braciere.
	_check()


func _check(_id := "") -> void:
	if needs.all(GameState.has_flag):
		GameState.set_flag(opens)
