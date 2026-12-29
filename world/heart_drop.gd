class_name HeartDrop
extends CharacterBody3D
## Mezzo cuore lasciato da un nemico: cade, pulsa e dopo un po' sparisce.

const HEAL := 1
const GRAVITY := 40.0
const POP_SPEED := 9.0
const SECONDS := 8.0
const WARNING_SECONDS := 2.0

var _age := 0.0

@onready var _model: Node3D = $Model


func _ready() -> void:
	velocity.y = POP_SPEED
	$Pickup.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= GRAVITY * delta
	move_and_slide()
	_model.position.y = 0.35 + 0.08 * sin(_age * 4.0)
	_model.rotation.y = sin(_age * 2.0) * 0.5
	_model.scale = Vector3.ONE * (1.0 + 0.12 * maxf(sin(_age * 7.0), 0.0))
	# Prima di sparire lampeggia.
	_model.visible = _age < SECONDS - WARNING_SECONDS or fmod(_age, 0.2) < 0.13
	if _age >= SECONDS:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	var hero := body as Hero
	if hero != null and hero.is_alive():
		hero.health.heal(HEAL)
		Sound.play(&"heart", -3.0)
		queue_free()
