class_name Pickup
extends Area3D
## Spada, martello o cuore: si prende passandoci, una volta sola in tutta la partita.
## La scenografia (la mano, il forziere) resta al suo posto anche dopo.

const LOOKS: Dictionary[String, PackedScene] = {
	"sword": preload("res://world/pickup_sword.tscn"),
	"hammer": preload("res://world/pickup_hammer.tscn"),
	"heart": preload("res://world/pickup_heart.tscn"),
}
const HINTS: Dictionary[String, String] = {
	"sword": "Spada: premi J (X sul gamepad)",
	"hammer": "Martello: premi K (Y sul gamepad)",
	"heart": "Un cuore in più!",
}
const TOUCH_HINTS: Dictionary[String, String] = {
	"sword": "Spada: tocca il tasto con la lama",
	"hammer": "Martello: tocca il tasto sopra la spada",
	"heart": "Un cuore in più!",
}
const GATHER := preload("res://visual/fx/gather.tscn")

@export_enum("sword", "hammer", "heart") var item := "sword"
## Progresso che ricorda di averlo preso; vuoto = il nome dell'oggetto.
@export var flag := ""
## Alto quanto il passaggio, così non lo si può scavalcare.
@export var trigger_height := 4.0

var taken := false

var _time := 0.0
var _look: Node3D
var _item: Node3D
var _rest_y := 0.0


func _ready() -> void:
	if flag == "":
		flag = item
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	(solid.shape as BoxShape3D).size = Vector3(1.0, trigger_height, 2.0)
	solid.position.y = trigger_height / 2.0
	add_child(solid)
	_look = LOOKS[item].instantiate()
	add_child(_look)
	_item = _look.get_node("Item")
	_rest_y = _item.position.y
	if GameState.has_flag(flag):
		taken = true
		_item.free()
		if _look.has_node("Shaft"):
			_look.get_node("Shaft").free()
		_open_lid(0.0)
		return
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if taken:
		return
	_time += delta
	_item.position.y = _rest_y + 0.12 * sin(_time * 2.2)
	_item.rotation.y += delta * 0.9


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero == null or taken:
		return
	taken = true
	GameState.set_flag(flag)
	RoomManager.equip_hero()
	if item == "heart":
		hero.health.reset()
	RoomManager.hud.show_hint(TouchPad.words(HINTS[item], TOUCH_HINTS[item]))
	RoomManager.slow_motion(0.3, 0.55)
	Sound.play(&"pickup", 0.0, 0.0)
	_celebrate()


## L'oggetto sale, si illumina e sparisce.
func _celebrate() -> void:
	_open_lid(0.35)
	var burst: Node3D = GATHER.instantiate()
	burst.position = position + Vector3(0.0, _rest_y, 0.4)
	get_parent().add_child(burst)
	var tween := create_tween().set_parallel()
	tween.tween_property(_item, "position:y", _rest_y + 1.6, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_item, "rotation:y", _item.rotation.y + TAU, 0.6)
	tween.tween_property(_item, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.45)
	tween.chain().tween_callback(_item.queue_free)
	if _look.has_node("Shaft"):
		var shaft := _look.get_node("Shaft")
		tween.tween_callback(shaft.queue_free).set_delay(0.5)


func _open_lid(seconds: float) -> void:
	if not _look.has_node("Lid"):
		return
	var lid: Node3D = _look.get_node("Lid")
	if seconds <= 0.0:
		lid.rotation.x = -1.9
	else:
		create_tween().tween_property(lid, "rotation:x", -1.9, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
