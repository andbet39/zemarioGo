class_name SoulOrb
extends Area3D
## Brace lanciata dal mago: vola dritta, ferisce, si spegne contro i muri o con un colpo di spada.

const SECONDS := 4.0
const SPARKS := preload("res://visual/fx/orb_pop.tscn")

@export var damage := 1

var velocity := Vector3.ZERO

var _age := 0.0
var _gone := false

@onready var _model: Node3D = $Model


func _ready() -> void:
	body_entered.connect(func(_body: Node3D) -> void: _pop())


func _physics_process(delta: float) -> void:
	_age += delta
	position += velocity * delta
	_model.rotation += Vector3(3.0, 5.0, 0.0) * delta
	_model.scale = Vector3.ONE * (1.0 + 0.12 * sin(_age * 18.0))
	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox != null and hurtbox.target is Hero:
			if hurtbox.receive(Hit.new(damage, Hit.Type.ENEMY, global_position.x)) == Hit.Result.HURT:
				_pop()
			return
	if _age > SECONDS:
		_pop()


func take_hit(_hit: Hit) -> Hit.Result:
	_pop()
	return Hit.Result.HURT


func _pop() -> void:
	if _gone:
		return
	_gone = true
	var burst: Node3D = SPARKS.instantiate()
	burst.position = position + Vector3(0.0, 0.0, 0.3)
	get_parent().add_child.call_deferred(burst)
	Sound.play(&"orb_pop", -4.0)
	queue_free()
