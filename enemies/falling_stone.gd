class_name FallingStone
extends Node3D
## Concio che si stacca dalla volta: prima cade la polvere e l'ombra si allarga, poi arriva lui.

const WARN_SECONDS := 0.8
const GRAVITY := 60.0
const REACH := 1.0
const HERO_HEIGHT := 2.2
const DUST := preload("res://visual/fx/dust.tscn")
const CHUNK := preload("res://assets/world/rock_chunk.glb")

@export var damage := 1

var _age := 0.0
var _speed := 0.0
var _floor_y := 0.0

@onready var _stone: Node3D = $Stone
@onready var _shadow: MeshInstance3D = $Shadow


func _ready() -> void:
	var from := global_position
	var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, 1))
	_floor_y = found.position.y if not found.is_empty() else from.y - 12.0
	_shadow.global_position = Vector3(from.x, _floor_y + 0.03, 0.0)
	_sprinkle()
	Sound.play(&"crumble", -6.0)


func _physics_process(delta: float) -> void:
	_age += delta
	var near := clampf(_age / WARN_SECONDS, 0.0, 1.0)
	_shadow.scale = Vector3.ONE * lerpf(0.3, 1.0, near)
	if _age < WARN_SECONDS:
		_stone.position = Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.04), 0.0)
		return
	_speed += GRAVITY * delta
	_stone.position.y -= _speed * delta
	_stone.rotation.z += delta * 2.0
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	if hero != null:
		var away := _stone.global_position - hero.global_position
		if absf(away.x) < REACH and away.y < HERO_HEIGHT + 0.4 and away.y > -0.4:
			hero.take_hit(Hit.new(damage, Hit.Type.ENEMY, global_position.x))
	if _stone.global_position.y <= _floor_y + 0.4:
		_shatter()


func _sprinkle() -> void:
	var dust: Node3D = DUST.instantiate()
	dust.position = position + Vector3(0.0, -0.6, 0.3)
	get_parent().add_child.call_deferred(dust)


func _shatter() -> void:
	for i in 5:
		var chunk := Flung.throw(get_parent(), CHUNK, Vector3(position.x, _floor_y + 0.4, 0.4), 1)
		chunk.velocity = Vector3(randf_range(-6.0, 6.0), randf_range(4.0, 9.0), randf_range(0.0, 4.0))
		chunk.scale = Vector3.ONE * randf_range(0.5, 1.0)
	var dust: Node3D = DUST.instantiate()
	dust.position = Vector3(position.x, _floor_y + 0.1, 0.3)
	get_parent().add_child(dust)
	Sound.play(&"rock_break", -8.0)
	SideCamera.shake_from(self, 0.12, 0.15)
	queue_free()
