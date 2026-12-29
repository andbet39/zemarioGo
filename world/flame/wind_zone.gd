class_name WindZone
extends Area3D
## Raffiche a ritmo regolare: calma, avviso, raffica. Non fanno male e non spingono: spengono la fiamma
## di chi è allo scoperto. L'origine è in basso al centro della zona.

signal warned
signal blew

## Altezze dai piedi che devono essere entrambe coperte: gambe e testa.
const COVER: Array[float] = [0.8, 1.7]
## Un attimo di tolleranza: chi sta per arrivare al riparo ce la fa.
const EXPOSED_SECONDS := 0.12
const WORLD_LAYER := 1
## Alla prima raffica l'avviso è cortissimo: nessuno la evita, e da lì in poi si sa che cosa fa.
const FIRST_WARNING := 0.25

@export var period := 4.0
@export var warning := 1.0
@export var gust := 1.2
## Verso in cui soffia: -1 a sinistra, 1 a destra.
@export var direction := -1
## Da quanto lontano ripara un ostacolo.
@export var reach := 4.0
## La prima volta che si entra arriva subito: insegna che cosa fa.
@export var gust_on_first_entry := false
@export var size := Vector2(20, 10)

## La forza del vento dove sta l'eroe, con il segno del verso: la leggono erba, foglie e fiamme.
static var now := 0.0
static var _blowing: WindZone

var _time := 0.0
var _phase := &"calm"
var _hero: Hero
var _exposed := 0.0
var _entered := false

@onready var _specks: WindSpecks = $Specks


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 4.0)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)
	_specks.zone = self
	body_entered.connect(_on_entered)
	body_exited.connect(func(body: Node3D) -> void:
		if body == _hero:
			_hero = null)


func _exit_tree() -> void:
	if _blowing == self:
		_blowing = null
		_set_now(0.0)


## `&"calm"`, `&"warning"` o `&"gust"`.
func phase() -> StringName:
	return _phase


## Vero se controvento, sia all'altezza delle gambe sia a quella della testa, c'è qualcosa di solido.
func is_sheltered(feet: Vector3) -> bool:
	return COVER.all(func(height: float) -> bool: return is_covered(feet + Vector3(0.0, height, 0.0)))


func is_covered(point: Vector3) -> bool:
	var from := Vector3(point.x, point.y, 0.0)
	# Il vento nasce sul bordo della zona: ciò che sta oltre non ripara.
	var edge := global_position.x - direction * size.x / 2.0
	var length := minf(reach, absf(edge - point.x))
	var ray := PhysicsRayQueryParameters3D.create(from, from - Vector3(direction * length, 0.0, 0.0), WORLD_LAYER)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _physics_process(delta: float) -> void:
	if RoomManager.transitioning:
		_time = 0.0
		_phase = &"calm"
	else:
		_time = fmod(_time + delta, period)
		_follow_phase()
	_blow(delta)


func _follow_phase() -> void:
	var calm := period - warning - gust
	var next := &"calm" if _time < calm else (&"warning" if _time < calm + warning else &"gust")
	if next == _phase:
		return
	_phase = next
	if next == &"warning":
		warned.emit()
		_sound(&"wind_warn", -7.0)
	elif next == &"gust":
		blew.emit()
		_sound(&"gust", -3.0)


func _sound(id: StringName, volume_db: float) -> void:
	if _hero != null:
		Sound.play(id, volume_db)


func _blow(delta: float) -> void:
	if _hero != null:
		_blowing = self
	if _blowing != self:
		return
	var goal := 0.0
	if _hero != null and _phase == &"warning":
		goal = lerpf(0.2, 0.5, (_time - (period - warning - gust)) / warning)
	elif _hero != null and _phase == &"gust":
		goal = 1.0
	_set_now(move_toward(now, goal * direction, delta * (6.0 if goal > absf(now) else 2.0)))
	if _hero == null or not _hero.flame.is_lit:
		_exposed = 0.0
		return
	var sheltered := is_sheltered(_hero.global_position)
	_hero.flame.wind = now * (0.18 if sheltered else 1.0)
	if _phase != &"gust" or sheltered or _beside_fire():
		_exposed = 0.0
		return
	_exposed += delta
	if _exposed >= EXPOSED_SECONDS:
		_hero.flame.put_out()


## Accanto a un braciere acceso la fiamma si riaccenderebbe subito: lì il vento non la tocca.
func _beside_fire() -> bool:
	return get_tree().get_nodes_in_group("ignitable").any(func(node: Node) -> bool: return node is MissionBrazier and node.warms(_hero))


func _on_entered(body: Node3D) -> void:
	if not body is Hero:
		return
	_hero = body
	if gust_on_first_entry and not _entered and not RoomManager.transitioning:
		_time = period - gust - FIRST_WARNING
	_entered = true


static func _set_now(strength: float) -> void:
	now = strength
	RenderingServer.global_shader_parameter_set(&"wind_now", strength)
