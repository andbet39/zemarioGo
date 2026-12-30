class_name Bomber
extends Enemy
## Goblin bombarolo: si tiene a distanza, prende una bomba dalla gerla e la lancia dove sta l'eroe.

const BOMB := preload("res://enemies/raiders/bomb.tscn")
const GLINT := preload("res://visual/fx/glint.tscn")
const WARN_SECONDS := 0.6
const EVERY_SECONDS := 2.4
const THROW_SECONDS := 0.9
const HAND := Vector3(0.5, 1.8, 0.0)

@export var sight := Vector2(11.0, 7.0)
## Più vicino di così indietreggia, se può.
@export var shy := 3.5
@export var speed := 2.6

var _warned := -1.0
var _pause_left := 0.0
var _bomb_in_hand: Node3D


func _ready() -> void:
	super()
	_bomb_in_hand = visual.find_children("*_Tool", "MeshInstance3D", true, false)[0]


func _think(delta: float) -> void:
	velocity.x = 0.0
	_pause_left -= delta
	var hero := _hero()
	if _warned >= 0.0:
		visual.set_base(&"Idle_B")
		_warned += delta
		if _warned >= WARN_SECONDS:
			_warned = -1.0
			if hero != null:
				_throw(hero.global_position)
		return
	_bomb_in_hand.visible = _pause_left < 0.5
	var away := hero.global_position - global_position if hero != null else Vector3.INF
	if hero == null or not hero.is_alive() or absf(away.x) > sight.x or absf(away.y) > sight.y:
		visual.set_base(&"Idle_B")
		return
	facing = 1 if away.x > 0.0 else -1
	if absf(away.x) < shy and not _is_blocked(-facing, speed):
		velocity.x = -facing * speed
		visual.set_base(&"Walking_A", 1.2)
	else:
		visual.set_base(&"Idle_B")
	if _pause_left <= 0.0:
		_warned = 0.0
		_pause_left = EVERY_SECONDS
		velocity.x = 0.0
		_bomb_in_hand.visible = true
		visual.play_action(&"Throw", THROW_SECONDS, true)
		Sound.play(&"goblin_laugh", -4.0)
		var glint: Node3D = GLINT.instantiate()
		glint.position = Vector3(-facing * 0.5, body_height + 0.4, 0.8)
		add_child(glint)


func _throw(to: Vector3) -> void:
	_bomb_in_hand.visible = false
	var bomb: Bomb = BOMB.instantiate()
	get_parent().add_child(bomb)
	bomb.throw(position + HAND * Vector3(facing, 1.0, 1.0), to)


## Colpito mentre prepara il lancio, perde il tempo.
func _flinch() -> void:
	super()
	_warned = -1.0
