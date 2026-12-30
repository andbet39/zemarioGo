class_name Checkpoint
extends Area3D
## Braciere sacro: toccarlo cura, salva e fa ripartire da qui. Con un `flag`, una volta acceso resta acceso.

const GATHER := preload("res://visual/fx/gather.tscn")
const LIT_ENERGY := 3.6
const HINT_TRAVEL := "In pausa, accanto al fuoco, puoi viaggiare"
const HINT_CHANGE := "In pausa, accanto al fuoco, puoi cambiare personaggio"
## Lo sa chi ha cambiato almeno una volta dal menu.
const KNOWS_CHANGE := "seen/cambio"

@export var entry_id := "checkpoint"
## Il progresso che lo ricorda acceso. Vuoto: arde solo finché si riparte da qui.
@export var flag := ""

var is_lit := false

@onready var _fire: Fire = $Fire


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	is_lit = _begins_lit()
	_show_fire(is_lit)


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero != null and hero.is_alive():
		_touched(hero)


func _begins_lit() -> bool:
	if flag != "" and GameState.has_flag(flag):
		return true
	return GameState.checkpoint_entry == entry_id and GameState.checkpoint_room == _room()


func _touched(hero: Hero) -> void:
	_rest(hero)
	if not is_lit:
		_kindle()
		RoomManager.hud.show_hint("Il fuoco ti ricorda: ripartirai da qui")
	# Finché c'è un'avventura mai vista, il fuoco dice come arrivarci.
	if Places.first_new() != "":
		RoomManager.hud.show_hint(HINT_TRAVEL)
	else:
		_explain_change()


## Il Mago passa al comando da solo: come tornare ad Arthur, e viceversa, lo dice il fuoco.
func _explain_change() -> void:
	if Character.available().size() > 1 and not GameState.has_flag(KNOWS_CHANGE):
		RoomManager.hud.show_hint(HINT_CHANGE)


## Cura e fa ripartire da qui.
func _rest(hero: Hero) -> void:
	hero.health.reset()
	GameState.set_checkpoint(_room(), entry_id)


## Prende fuoco adesso, davanti a chi gioca.
func _kindle() -> void:
	is_lit = true
	_show_fire(true)
	var burst: Node3D = GATHER.instantiate()
	burst.position = Vector3(0, 2.2, 0.3)
	add_child(burst)
	Sound.play(&"checkpoint")
	if flag != "":
		GameState.set_flag(flag)


func _show_fire(on: bool) -> void:
	_fire.set_lit(on, LIT_ENERGY)


func _room() -> String:
	return RoomManager.current_room.scene_file_path if RoomManager.current_room != null else ""
