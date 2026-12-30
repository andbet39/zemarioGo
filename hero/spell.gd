class_name Spell
extends Node3D
## Luce lanciata dal bastone: vola dritta e si ferma contro muri, bersagli o a fine corsa.
## Finché nessuno la lancia non fa niente: così si può preparare all'avvio (FxWarmup).

const WALLS := 1
const TARGETS := 16
const RADIUS := 0.3
const POP := preload("res://visual/fx/orb_pop.tscn")
## La traiettoria vera parte dal corpo; ciò che si vede parte dalla punta del bastone e la raggiunge in un attimo.
const HEIGHT := 1.3
const TIP := Vector3(1.3, 0.65, 0.5)
const SETTLE_SECONDS := 0.14

@export var speed := 18.0
@export var reach := 9.0
@export var damage := 1
## Da dove parte ciò che si vede, rispetto al centro della traiettoria.
@export var tip := TIP

var direction := 1
var flying := false

var _covered := 0.0
var _gone := false

@onready var _model: Node3D = $Model
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	_light.visible = false
	set_physics_process(false)


func launch(hero: Hero) -> void:
	direction = hero.facing
	position = hero.position + Vector3(0.0, HEIGHT, 0.0)
	# Nella stanza e non nel gioco: chi cambia stanza se le lascia alle spalle.
	var home: Node = RoomManager.current_room if hero == RoomManager.hero else hero.get_parent()
	home.add_child(self)
	_light.visible = true
	flying = true
	set_physics_process(true)
	_model.scale.x = direction
	_model.position = Vector3(tip.x * direction, tip.y, tip.z)
	create_tween().tween_property(_model, "position", Vector3.ZERO, SETTLE_SECONDS)


func _physics_process(delta: float) -> void:
	if flying:
		_fly(delta)


func _fly(delta: float) -> void:
	for target in _touched():
		if _meets(target):
			return
	var step := minf(speed * delta, reach - _covered)
	var ahead := Vector3(direction * (step + RADIUS), 0.0, 0.0)
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + ahead, WALLS))
	if not wall.is_empty():
		flying = false
		_strikes(wall.collider)
		return
	position.x += direction * step
	_covered += step
	if _covered >= reach:
		flying = false
		_ends()


## Chi si può colpire ed è a contatto.
func _touched() -> Array[Hurtbox]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	(query.shape as SphereShape3D).radius = RADIUS
	query.transform.origin = global_position
	query.collision_mask = TARGETS
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var found: Array[Hurtbox] = []
	for contact in get_world_3d().direct_space_state.intersect_shape(query):
		if contact.collider is Hurtbox:
			found.append(contact.collider)
	return found


## Vero se il bersaglio la ferma.
func _meets(_target: Hurtbox) -> bool:
	return false


func _strikes(_wall: Object) -> void:
	_ends()


## Fine della corsa.
func _ends() -> void:
	pop()


func _hit() -> Hit:
	return Hit.new(damage, Hit.Type.SPELL, global_position.x - direction * 0.5)


func pop() -> void:
	if _gone:
		return
	_gone = true
	flying = false
	var burst: Node3D = POP.instantiate()
	burst.position = position + Vector3(0.0, 0.0, 0.3)
	get_parent().add_child(burst)
	queue_free()
