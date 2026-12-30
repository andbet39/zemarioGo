class_name SkyPiece
extends Area3D
## Ciò che è sceso dal cielo e si raccoglie toccandolo: dondola, e una volta preso non torna.

const GATHER := preload("res://visual/fx/gather.tscn")

var _time := randf() * 10.0

@onready var _model: Node3D = $Model


func _ready() -> void:
	if GameState.has_flag(flag()):
		queue_free()
	body_entered.connect(_on_body_entered)


## La famiglia del nome nel salvataggio: la dice chi estende.
func prefix() -> String:
	return ""


## Ogni pezzo si riconosce dalla stanza e dal nome del nodo.
func flag() -> String:
	var room := owner.scene_file_path.get_file().get_basename() if owner != null else "fuori"
	return "%s/%s/%s" % [prefix(), room, name]


func _process(delta: float) -> void:
	_time += delta
	_model.position.y = 0.12 * sin(_time * 2.4)
	_model.rotation.y = _time * 1.6


func _on_body_entered(body: Node3D) -> void:
	if not body is Hero or is_queued_for_deletion():
		return
	GameState.set_flag(flag())
	var burst: Node3D = GATHER.instantiate()
	burst.position = position + Vector3(0.0, 0.0, 0.3)
	get_parent().add_child(burst)
	Sound.play(&"ember", -2.0, 0.03)
	queue_free()
