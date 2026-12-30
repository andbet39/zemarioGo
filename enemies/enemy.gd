class_name Enemy
extends CharacterBody3D
## Base dei mostri: vita, contatto con l'eroe, salto in testa, morte.
## Ogni mostro aggiunge il proprio comportamento in _think().

signal defeated()
signal drowned()

const GRAVITY := 60.0
const HERO_HALF_WIDTH := 0.4
const HERO_HEIGHT := 2.2
## Un salto in testa perdona un po' di mira.
const STOMP_MARGIN := 0.2
## Sopra questa parte dell'altezza i piedi dell'eroe sono «sulla testa».
const STOMP_FROM := 0.6
const STOMP_SAFE_SECONDS := 0.15
const CORPSE_SECONDS := 1.0
const FALL_SECONDS := 0.6
const EYES := preload("res://world/scenery/materials/enemy_eyes.tres")
const DUST := preload("res://visual/fx/dust.tscn")
const HEART := preload("res://world/heart_drop.tscn")
const BUBBLES := preload("res://visual/fx/bubbles.tscn")

## Progresso da ricordare quando muore. Vuoto: ritorna ogni volta che si rientra nella stanza.
@export var defeat_flag := ""
@export var contact_damage := 1
@export_range(0.0, 1.0) var drop_chance := 0.25
## Distanza massima dal punto di partenza; 0 = nessun limite.
@export var zone_half_width := 0.0
@export var body_height := 2.2
@export var half_width := 0.4
@export var facing := -1
@export var can_drown := true

var home_x := 0.0

var _freeze_left := 0.0
var _corpse_left := 0.0

@onready var health: Health = $Health
@onready var visual: CharacterVisual = $Visual


func _ready() -> void:
	if defeat_flag != "" and GameState.has_flag(defeat_flag):
		queue_free()
	add_to_group("enemies")
	home_x = global_position.x
	health.died.connect(_die)
	for eyes: MeshInstance3D in visual.find_children("*_Eyes", "MeshInstance3D", true, false):
		eyes.material_override = EYES


func _physics_process(delta: float) -> void:
	if _freeze_left > 0.0:
		_freeze_left -= delta
		if _freeze_left <= 0.0:
			visual.set_paused(false)
		return
	if is_alive():
		_think(delta)
		visual.set_facing(facing)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		_corpse_left -= delta
		if _corpse_left <= 0.0:
			queue_free()
	velocity.y -= GRAVITY * delta
	move_and_slide()
	if is_alive():
		_touch_hero()


## Comportamento del mostro: decide velocity.x, facing e animazioni.
func _think(_delta: float) -> void:
	pass


func is_alive() -> bool:
	return health.points > 0


func top_y() -> float:
	return global_position.y + body_height


func take_hit(hit: Hit) -> Hit.Result:
	if not is_alive():
		return Hit.Result.IGNORED
	visual.flash()
	if hit.type != Hit.Type.STOMP:
		Sound.play(&"hit")
	health.damage(hit.damage)
	if is_alive():
		_flinch()
	return Hit.Result.HURT


func _flinch() -> void:
	visual.play_action(&"Hit_A", 0.3, true)


## Sospende il mostro per qualche istante, senza toccare il resto del gioco.
func freeze(seconds: float) -> void:
	_freeze_left = maxf(_freeze_left, seconds)
	visual.set_paused(true)


## Cammina avanti e indietro: si gira ai bordi, ai muri e a fine zona.
func patrol(speed: float) -> void:
	if is_on_floor() and _is_blocked(facing, speed):
		facing = -facing
	velocity.x = 0.0 if _is_blocked(facing, speed) else facing * speed


## Vero se verso `direction` c'è un muro, un vuoto o la fine della zona.
func _is_blocked(direction: int, speed: float) -> bool:
	var step := speed * get_physics_process_delta_time()
	if zone_half_width > 0.0 and direction * (global_position.x - home_x) + step > zone_half_width:
		return true
	if test_move(global_transform.translated(Vector3(0.0, 0.1, 0.0)), Vector3(direction * (step + 0.1), 0.0, 0.0)):
		return true
	var ahead := global_position + Vector3(direction * (half_width + 0.1), 0.3, 0.0)
	var ray := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3(0.0, -0.9, 0.0), collision_mask)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _hero() -> Hero:
	return get_tree().get_first_node_in_group("hero") as Hero


## L'unico punto in cui si decide tra salto in testa e danno da contatto. Il salto viene prima.
func _touch_hero() -> void:
	var hero := _hero()
	if hero == null or not hero.is_alive():
		return
	var away := absf(hero.global_position.x - global_position.x)
	var feet := hero.global_position.y - global_position.y
	if feet > body_height or feet < -HERO_HEIGHT or away > half_width + HERO_HALF_WIDTH + STOMP_MARGIN:
		return
	if hero.velocity.y < 0.0 and feet > body_height * STOMP_FROM:
		hero.bounce()
		hero.set_invulnerable(STOMP_SAFE_SECONDS)
		take_hit(Hit.new(1, Hit.Type.STOMP, hero.global_position.x))
	elif away < half_width + HERO_HALF_WIDTH and contact_damage > 0:
		hero.take_hit(Hit.new(contact_damage, Hit.Type.ENEMY, global_position.x))


func _die() -> void:
	_corpse_left = CORPSE_SECONDS
	visual.set_base(&"Death_A_Pose")
	visual.play_action(&"Death_A", FALL_SECONDS)
	_leave(DUST, 0.3)
	Sound.play(&"bones", -2.0)
	if randf() < drop_chance:
		_leave(HEART, body_height * 0.5)
	if defeat_flag != "":
		GameState.set_flag(defeat_flag)
	defeated.emit()


## L'acqua profonda se lo porta via in una nuvola di bolle. Non è battuto: rientrando nella stanza c'è di nuovo.
func drown() -> void:
	_leave(BUBBLES, body_height * 0.5)
	Sound.play(&"bubbles", -2.0)
	drowned.emit()
	queue_free()


## Lascia una scena accanto al mostro, a `height` da terra.
func _leave(scene: PackedScene, height: float) -> void:
	var node: Node3D = scene.instantiate()
	node.position = position + Vector3(0.0, height, 0.3 if scene == DUST else 0.0)
	get_parent().add_child(node)
