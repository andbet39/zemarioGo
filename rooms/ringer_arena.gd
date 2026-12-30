class_name RingerArena
extends Area3D
## Lo scontro con il Campanaro alla base del campanile: chiude la grata, chiama l'acqua quando lui suona, manda i
## goblin e fa cedere le sporgenze, una alla volta. Lui battuto, la torre è di chi gioca.

const FLAG := "citta/campanaro"
const RINGER_NAME := "Il Campanaro"
const FLOOD := 1.6
const HOLD_SECONDS := 4.0
## Da quanto vicino il rimbombo lo stordisce.
const STUN_REACH := 3.5
const BOMBER := preload("res://enemies/raiders/bomber.tscn")
const GOBLIN_SECONDS := 12.0
const GOBLIN_SIGHT := Vector2(24.0, 8.0)
const GOBLIN_HEIGHT := 9.0
const RUN_SECONDS := 1.1
## Durante lo scontro si vede tutta l'arena, e solo quella.
const FRAME := Vector2(13.0, 41.0)
const VIEW := Vector2(29.0, -0.6)

@export var ringer: Ringer
@export var bell: FallenBell
@export var entrance: Gate
@export var ledges: Array[FallingLedge] = []

var started := false

var _over := false
var _usual_bounds := Rect2()
var _goblin: Bomber
var _goblin_left := INF
## La sporgenza caduta alla prima delle due suonate, se è caduta.
var _first_down: FallingLedge
var _warning: Tween

@onready var _refuge := Node3D.new()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	add_child(_refuge)
	if GameState.has_flag(FLAG):
		_over = true
		return
	body_entered.connect(_on_body_entered)
	bell.rung.connect(_on_rung)
	ringer.tolling.connect(_on_tolling)
	ringer.tolled.connect(_on_tolled)
	ringer.phase_changed.connect(_on_phase)
	ringer.defeated.connect(_on_defeated)


func _on_body_entered(body: Node3D) -> void:
	if started or not body is Hero:
		return
	started = true
	entrance.close()
	Sound.music(&"ringer", 0.8)
	RoomManager.hud.show_boss(RINGER_NAME, ringer.health)
	RoomManager.camera.pull_back(VIEW.x, VIEW.y, 1.2)
	_usual_bounds = RoomManager.camera.bounds
	RoomManager.camera.bounds = Rect2(FRAME.x, _usual_bounds.position.y, FRAME.y - FRAME.x, _usual_bounds.size.y)
	ringer.wake()


func _physics_process(delta: float) -> void:
	if not started or _over:
		return
	bell.humming = ringer.is_stunned()
	_offer_refuge()
	if is_instance_valid(_goblin):
		# Con l'acqua alta si sta fermi su una sporgenza: lì una bomba non si potrebbe schivare.
		_goblin.sight = Vector2.ZERO if ringer.is_ringing() else GOBLIN_SIGHT
	if _goblin_left < INF:
		_goblin_left -= delta
		if _goblin_left <= 0.0:
			_call_goblin()


## Chi finisce in acqua torna sulla sporgenza intera più vicina, o su quella che trema se è l'unica: la grata è chiusa
## e fuori non si passa.
func _offer_refuge() -> void:
	var hero := RoomManager.hero
	var best: FallingLedge = null
	var whole := ledges.filter(func(ledge: FallingLedge) -> bool: return ledge.is_steady())
	for ledge: FallingLedge in whole if not whole.is_empty() else ledges.filter(func(ledge: FallingLedge) -> bool: return ledge.is_solid()):
		if best == null or absf(ledge.global_position.x - hero.global_position.x) < absf(best.global_position.x - hero.global_position.x):
			best = ledge
	if best != null:
		_refuge.global_position = best.global_position
		Water.here().carrier = _refuge


func _on_rung(_by_hero: bool) -> void:
	if started and not _over and absf(ringer.global_position.x - bell.global_position.x) <= STUN_REACH:
		ringer.stun()
		if ringer.is_stunned() and _warning != null:
			_warning.kill()
			bell.warn(0.0)


func _on_tolling(seconds: float, last: bool) -> void:
	_warning = create_tween()
	_warning.tween_method(bell.warn, 0.0, 1.0, seconds)
	if ringer.phase == 3:
		# Prima cede la più lontana da chi gioca, poi l'altra: c'è sempre il tempo di cambiare posto.
		var hero_x := RoomManager.hero.global_position.x
		var sorted := ledges.duplicate()
		sorted.sort_custom(func(a: FallingLedge, b: FallingLedge) -> bool: return absf(a.global_position.x - hero_x) > absf(b.global_position.x - hero_x))
		var next: FallingLedge = sorted[0]
		if last and _first_down != null:
			next = _other(_first_down)
		# Se lo si è stordito a metà di una suonata, l'altra può mancare ancora: allora questa resta su.
		var safe := _other(next).back_in() < seconds
		if safe:
			next.drop(seconds)
		_first_down = next if safe and not last else null


func _other(ledge: FallingLedge) -> FallingLedge:
	return ledges[1] if ledge == ledges[0] else ledges[0]


func _on_tolled(_last: bool) -> void:
	bell.toll()
	Water.here().surge(FLOOD, HOLD_SECONDS)


func _on_phase(phase: int) -> void:
	SideCamera.shake_from(self, 0.2, 0.5)
	Sound.play(&"roar", -4.0)
	if phase == 2:
		_goblin_left = 0.6


## Cade dall'alto su una sporgenza, quella più lontana da chi gioca.
func _call_goblin() -> void:
	_goblin_left = INF
	var hero_x := RoomManager.hero.global_position.x
	var ledge := ledges[0] if absf(ledges[0].global_position.x - hero_x) > absf(ledges[1].global_position.x - hero_x) else ledges[1]
	_goblin = BOMBER.instantiate()
	_goblin.position = ledge.global_position + Vector3.UP * GOBLIN_HEIGHT
	_goblin.zone_half_width = 1.2
	_goblin.drop_chance = 1.0
	_goblin.defeated.connect(_goblin_gone)
	_goblin.drowned.connect(_goblin_gone)
	RoomManager.current_room.add_child(_goblin)
	Sound.play(&"goblin_laugh")


func _goblin_gone() -> void:
	_goblin = null
	if not _over:
		_goblin_left = GOBLIN_SECONDS


## Il progresso lo segna lui stesso cadendo: chi chiude il gioco adesso trova la torre libera.
func _on_defeated() -> void:
	_over = true
	bell.humming = false
	RoomManager.hud.hide_boss()
	RoomManager.camera.pull_back(CityRoom.VIEW.x, CityRoom.VIEW.y, 2.0)
	Sound.music(&"city", 3.0)
	Sound.play(&"victory")
	RoomManager.camera.bounds = _usual_bounds
	Water.here().carrier = null
	if is_instance_valid(_goblin) and _goblin.is_alive():
		_run_away(_goblin)
	entrance.open()


## Senza il capo i goblin se la danno a gambe, verso chi guarda.
func _run_away(goblin: Bomber) -> void:
	Sound.play(&"goblin_cry")
	goblin.remove_from_group("enemies")
	goblin.process_mode = Node.PROCESS_MODE_DISABLED
	var away := 1.0 if goblin.position.x > bell.global_position.x else -1.0
	var from := goblin.position
	var flight := create_tween()
	flight.tween_method(func(part: float) -> void:
		goblin.position = from + Vector3(away * 9.0 * part, 14.0 * part - 16.0 * part * part, 9.0 * part)
		goblin.rotation.z = -away * TAU * part, 0.0, 1.0, RUN_SECONDS)
	flight.tween_callback(goblin.queue_free)
