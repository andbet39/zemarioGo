class_name Hero
extends CharacterBody3D
## L'eroe: corsa e salto. I valori si regolano dall'editor.

## Fa combaciare i passi dell'animazione con la velocità di corsa.
const RUN_ANIMATION_SPEED := 1.6
const LAND_SECONDS := 0.25

@export_group("Corsa")
@export var run_speed := 8.5
## Secondi per passare da fermo a piena velocità, e viceversa.
@export var acceleration_time := 0.08

@export_group("Salto")
@export var jump_speed := 21.0
@export var gravity_up := 50.0
@export var gravity_down := 75.0
@export var max_fall := 30.0
## Quanto si può ancora saltare dopo aver lasciato il bordo.
@export var coyote_time := 0.1
## Quanto prima di toccare terra si può premere il salto.
@export var jump_buffer := 0.1
## Velocità che resta quando si rilascia il tasto durante la salita.
@export_range(0.0, 1.0) var jump_cut := 0.45

var facing := 1
var control_enabled := true

var _coyote_left := 0.0
var _buffer_left := 0.0
var _jump_held := false
var _was_grounded := true

@onready var visual: CharacterVisual = $Visual


func _ready() -> void:
	add_to_group("hero")
	# KeyLight illumina solo il livello 2: l'eroe si stacca sempre dallo sfondo.
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 3


func _physics_process(delta: float) -> void:
	_run(delta)
	_jump(delta)
	var gravity := gravity_up if velocity.y > 0.0 else gravity_down
	velocity.y = maxf(velocity.y - gravity * delta, -max_fall)
	move_and_slide()
	_animate()
	# L'erba si piega dove passa l'eroe.
	RenderingServer.global_shader_parameter_set(&"hero_position", global_position)


func _run(delta: float) -> void:
	var direction := signf(Input.get_axis("move_left", "move_right")) if control_enabled else 0.0
	if direction != 0.0:
		facing = int(direction)
	velocity.x = move_toward(velocity.x, direction * run_speed, run_speed / acceleration_time * delta)


func _jump(delta: float) -> void:
	var grounded := is_on_floor()
	if grounded:
		_coyote_left = coyote_time
	if control_enabled and Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer
	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = jump_speed
		_buffer_left = 0.0
		_coyote_left = 0.0
		_jump_held = true
	if not grounded:
		_coyote_left -= delta
	_buffer_left -= delta
	if _jump_held and not (control_enabled and Input.is_action_pressed("jump")):
		if velocity.y > 0.0:
			velocity.y *= jump_cut
		_jump_held = false
	if velocity.y <= 0.0:
		_jump_held = false


func _animate() -> void:
	visual.set_facing(facing)
	var grounded := is_on_floor()
	var running := absf(velocity.x) > 0.5
	if not grounded:
		visual.set_base(&"Jump_Idle")
	elif running:
		visual.set_base(&"Running_A", RUN_ANIMATION_SPEED)
	else:
		visual.set_base(&"Idle_A")
	# L'atterraggio è solo estetico: si interrompe appena ci si muove.
	if grounded and not _was_grounded and not running:
		visual.play_action(&"Jump_Land", LAND_SECONDS)
	elif running or not grounded:
		visual.stop_action()
	_was_grounded = grounded
