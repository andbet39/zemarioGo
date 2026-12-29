class_name Checkpoint
extends Area3D
## Braciere sacro: toccarlo cura, salva e fa ripartire da qui.

const GATHER := preload("res://visual/fx/gather.tscn")
const LIT_ENERGY := 3.6

@export var entry_id := "checkpoint"

var is_lit := false

@onready var _fire: Fire = $Fire


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	is_lit = GameState.checkpoint_entry == entry_id and GameState.checkpoint_room == _room()
	_fire.set_lit(is_lit, LIT_ENERGY)


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero == null or not hero.is_alive():
		return
	hero.health.reset()
	GameState.set_checkpoint(_room(), entry_id)
	if is_lit:
		return
	is_lit = true
	_fire.set_lit(true, LIT_ENERGY)
	var burst: Node3D = GATHER.instantiate()
	burst.position = Vector3(0, 2.2, 0.3)
	add_child(burst)
	Sound.play(&"checkpoint")
	RoomManager.hud.show_hint("Il fuoco ti ricorda: ripartirai da qui")


func _room() -> String:
	return RoomManager.current_room.scene_file_path if RoomManager.current_room != null else ""
