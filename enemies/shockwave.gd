class_name Shockwave
extends Node3D
## Onda d'urto che corre sul pavimento: alta una unità, si salta. Si spegne contro i muri o ai vuoti.

const HIT_HEIGHT := 1.0
const HALF_WIDTH := 0.6
const HERO_HALF_WIDTH := 0.4
const SHARDS := preload("res://assets/world/shards.glb")
const DUST := preload("res://visual/fx/dust.tscn")
const TRAIL_STEP := 1.0

@export var direction := 1
@export var speed := 9.0
@export var damage := 2
@export var seconds := 2.6

var _age := 0.0
var _since_trail := TRAIL_STEP


func _ready() -> void:
	Sound.play(&"wave", -3.0)


func _physics_process(delta: float) -> void:
	_age += delta
	position.x += direction * speed * delta
	_since_trail += speed * delta
	if _since_trail >= TRAIL_STEP:
		_since_trail = 0.0
		_raise_shards()
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	if hero != null:
		var away := hero.global_position - global_position
		if absf(away.x) < HALF_WIDTH + HERO_HALF_WIDTH and away.y < HIT_HEIGHT and away.y > -2.0:
			hero.take_hit(Hit.new(damage, Hit.Type.ENEMY, global_position.x - direction))
	if _age > seconds or _blocked():
		queue_free()


## Le lastre si alzano dove passa l'onda e ricadono subito.
func _raise_shards() -> void:
	var shards: Node3D = SHARDS.instantiate()
	shards.position = position + Vector3(0.0, -1.0, 0.2)
	shards.scale = Vector3(direction, 1.0, 1.0) * Vector3(1.1, 1.15, 1.1)
	get_parent().add_child(shards)
	var tween := shards.create_tween()
	tween.tween_property(shards, "position:y", position.y - 0.05, 0.07).set_ease(Tween.EASE_OUT)
	tween.tween_property(shards, "position:y", position.y - 1.3, 0.28).set_ease(Tween.EASE_IN).set_delay(0.08)
	tween.tween_callback(shards.queue_free)
	var dust: Node3D = DUST.instantiate()
	dust.position = position + Vector3(0.0, 0.1, 0.4)
	dust.scale = Vector3.ONE * 0.7
	get_parent().add_child(dust)


func _blocked() -> bool:
	var space := get_world_3d().direct_space_state
	var here := global_position + Vector3(0.0, 0.5, 0.0)
	var wall := PhysicsRayQueryParameters3D.create(here, here + Vector3(direction * 0.7, 0.0, 0.0), 1)
	var ground := PhysicsRayQueryParameters3D.create(here, here + Vector3.DOWN * 1.2, 1)
	return not space.intersect_ray(wall).is_empty() or space.intersect_ray(ground).is_empty()
