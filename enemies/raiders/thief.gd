class_name Thief
extends Enemy
## Goblin ladro: non attacca. Afferra la stella sotto gli occhi di chi arriva e scappa fra pochi nascondigli, un po'
## più lento dell'eroe. Raggiunto o colpito, la lascia. L'acqua gli chiude alcune strade e gliene apre altre.

const SPEED := 7.0
const GRAB_DISTANCE := 6.5
const GRAB_HEIGHT := 3.0
const FEAR := Vector2(6.0, 4.5)
const TOUCH := 0.95
const GRAB_SECONDS := 0.55
const DAZED_SECONDS := 1.3
## Quanto sta fermo in un nascondiglio prima di guardarsi di nuovo attorno.
const CALM_SECONDS := 0.35
const HOP_UP := 4.2
const HOP_ACROSS := 8.0
const HOP_SECONDS := 0.5
## Quanto l'acqua che sale deve stare ancora sotto un posto perché lui ci passi.
const FLOOD_MARGIN := 1.5
## Quanto pesa passare accanto all'eroe: lo fa solo se non ha altra strada.
const DANGER := 40.0
## Sotto questo punteggio un nascondiglio è peggio di quello in cui sta.
const NOT_WORTH := -8.0

enum State { WAIT, GRAB, RUN, HIDE, DAZED }

## La stella che ruba; senza, scappa e basta.
@export var star: Star
## Dove può mettere i piedi. In `ways` e `hideouts` valgono anche i nomi dei galleggianti della stanza.
@export var spots: Dictionary[String, Vector2] = {}
## Coppie di posti fra cui passa: camminando se c'è terreno, altrimenti saltando.
@export var ways: Array = []
@export var hideouts: Array[String] = []

var _state := State.WAIT
var _time := 0.0
var _here := ""
var _path: Array[String] = []
var _from := Vector3.ZERO
var _along := 0.0
## Le coppie già guardate: vero se fra loro si cammina.
var _walks: Dictionary[String, bool] = {}
var _floats: Dictionary[String, Node3D] = {}


func _ready() -> void:
	super()
	for floater: Floater in get_parent().find_children("*", "Floater", true, false):
		_floats[String(floater.name)] = floater
	for id in _places():
		if _here == "" or _spot(id).distance_to(position) < _spot(_here).distance_to(position):
			_here = id


func _physics_process(delta: float) -> void:
	if not is_alive() or _freeze_left > 0.0:
		super(delta)
		return
	_time += delta
	match _state:
		State.WAIT:
			_wait()
		State.GRAB:
			if _time >= GRAB_SECONDS:
				if _can_take():
					star.carry(self)
				_flee()
		State.RUN:
			_run(delta)
		State.HIDE:
			_hide()
		State.DAZED:
			visual.set_base(&"Idle_A")
			if _time >= DAZED_SECONDS:
				_flee()
	visual.set_facing(facing)
	_touch_hero()


func flees_with_star() -> bool:
	return is_instance_valid(star) and star.is_carried()


func take_hit(hit: Hit) -> Hit.Result:
	var result := super(hit)
	if result == Hit.Result.HURT:
		Sound.play(&"goblin_cry")
	return result


## Sorpreso dall'acqua: la stella resta dove si può prendere.
func drown() -> void:
	_let_go()
	super()


func _die() -> void:
	_let_go()
	super()


func _go(state: State) -> void:
	_state = state
	_time = 0.0


func _can_take() -> bool:
	return is_instance_valid(star) and not star.is_queued_for_deletion()


func _wait() -> void:
	if not _can_take():
		_go(State.HIDE)
		return
	visual.set_base(&"Idle_B")
	if _hero_within(Vector2(GRAB_DISTANCE, GRAB_HEIGHT)):
		_go(State.GRAB)
		visual.play_action(&"PickUp", GRAB_SECONDS)
		Sound.play(&"goblin_laugh")


func _hide() -> void:
	position = _spot(_here)
	visual.set_base(&"Idle_A")
	var hero := _hero()
	if hero != null:
		facing = 1 if hero.global_position.x > global_position.x else -1
	if _time > CALM_SECONDS and (_hero_within(FEAR) or not _is_dry(_here)):
		_time = 0.0
		_flee()


## Basta toccarlo: si spaventa e lascia ciò che porta. Il salto in testa vale come per tutti.
func _touch_hero() -> void:
	super()
	var hero := _hero()
	if not is_alive() or not flees_with_star() or hero == null or not hero.is_alive():
		return
	var away := hero.global_position - global_position
	if absf(away.x) < TOUCH and away.y < body_height and away.y > -HERO_HEIGHT:
		_let_go()
		Sound.play(&"goblin_cry", -2.0)
		visual.play_action(&"Hit_A", 0.5)
		_go(State.DAZED)


## Posa la stella sul terreno asciutto più vicino: quello che ha sotto i piedi, o il posto più comodo.
func _let_go() -> void:
	if not flees_with_star():
		return
	if _state != State.RUN or _walks_between(_here, _path[0]):
		if _state == State.RUN and not _wets(position):
			star.drop(position)
			return
	var best := ""
	for id in _places():
		if _is_dry(id) and (best == "" or _spot(id).distance_to(position) < _spot(best).distance_to(position)):
			best = id
	star.drop(_spot(best), _floats.get(best)) if best != "" else star.drop(Water.here().dry_spot())


func _hero_within(reach: Vector2) -> bool:
	var hero := _hero()
	if hero == null or not hero.is_alive():
		return false
	var away := hero.global_position - global_position
	return absf(away.x) < reach.x and absf(away.y) < reach.y


# ---------------------------------------------------------------- strade

func _places() -> Array[String]:
	var all: Array[String] = []
	all.assign(spots.keys() + _floats.keys())
	return all


func _spot(id: String) -> Vector3:
	return _floats[id].position if id in _floats else Vector3(spots[id].x, spots[id].y, 0.0)


func _wets(at: Vector3) -> bool:
	return Water.here() != null and Water.here().wets(at)


func _is_dry(id: String) -> bool:
	return id in _floats or not _wets(_spot(id))


## Vero se l'acqua, salendo, non c'è ancora arrivata: per passarci di corsa basta, per restarci no.
func _is_dry_yet(id: String) -> bool:
	var water := Water.here()
	return water != null and water.is_moving() and water.depth(_spot(id), water.level + FLOOD_MARGIN) <= Water.DAMP


## Fra due posti si cammina se sono alla stessa quota, con il terreno sotto e nessun muro in mezzo.
func _walks_between(a: String, b: String) -> bool:
	if a in _floats or b in _floats or spots[a].y != spots[b].y:
		return false
	var pair := a + ">" + b if a < b else b + ">" + a
	if pair not in _walks:
		var from := _spot(a) + Vector3.UP * 0.5
		var to := _spot(b) + Vector3.UP * 0.5
		var clear := not _ray(from, to)
		for i in ceili(from.distance_to(to)):
			var at := from.move_toward(to, float(i))
			clear = clear and _ray(at, at + Vector3.DOWN)
		_walks[pair] = clear
	return _walks[pair]


func _ray(from: Vector3, to: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _can_pass(a: String, b: String) -> bool:
	var step := _spot(b) - _spot(a)
	return (_is_dry(b) or _is_dry_yet(b)) and step.y <= HOP_UP and (_walks_between(a, b) or absf(step.x) <= HOP_ACROSS)


## Va al nascondiglio più lontano dall'eroe, evitando se può di passargli accanto.
func _flee() -> void:
	var cost: Dictionary[String, float] = {_here: 0.0}
	var before: Dictionary[String, String] = {}
	var open: Array[String] = [_here]
	while not open.is_empty():
		open.sort_custom(func(a: String, b: String) -> bool: return cost[a] < cost[b])
		var at: String = open.pop_front()
		for way: Array in ways:
			if at not in way:
				continue
			var next: String = way[1] if way[0] == at else way[0]
			if not _can_pass(at, next):
				continue
			var price := cost[at] + _spot(at).distance_to(_spot(next)) + _danger(at, next)
			if not cost.has(next) or price < cost[next]:
				cost[next] = price
				before[next] = at
				if next not in open:
					open.append(next)
	var hero := _hero()
	var best := ""
	var score := -INF
	for id in _shelters(cost):
		var worth := (_spot(id).distance_to(hero.global_position) if hero != null else 0.0) - cost[id] * 0.35
		if worth > score:
			score = worth
			best = id
	if best == "" or score < NOT_WORTH and _state == State.HIDE and _is_dry(_here):
		_go(State.HIDE)
		return
	_path.clear()
	var step := best
	while step != _here:
		_path.push_front(step)
		step = before[step]
	_go(State.RUN)
	_begin_step()
	if flees_with_star():
		Sound.play(&"goblin_laugh", -5.0)


## I nascondigli che può raggiungere. Se l'acqua sta per prenderlo e non ne ha, gli va bene qualunque posto asciutto.
func _shelters(cost: Dictionary[String, float]) -> Array[String]:
	var good: Array[String] = hideouts.filter(func(id: String) -> bool: return id != _here and cost.has(id) and _is_dry(id))
	if good.is_empty() and not _is_dry(_here):
		good.assign(cost.keys().filter(func(id: String) -> bool: return id != _here and _is_dry(id)))
	return good


func _danger(a: String, b: String) -> float:
	var hero := _hero()
	if hero == null:
		return 0.0
	var from := _spot(a)
	var to := _spot(b)
	var at := hero.global_position
	var beside := at.x > minf(from.x, to.x) - 1.5 and at.x < maxf(from.x, to.x) + 1.5
	return DANGER if beside and absf(at.y - (from.y + to.y) / 2.0) < 3.2 else 0.0


func _begin_step() -> void:
	_from = position
	_along = 0.0
	var ahead := _spot(_path[0]).x - position.x
	if absf(ahead) > 0.05:
		facing = 1 if ahead > 0.0 else -1
	if not _walks_between(_here, _path[0]):
		Sound.play(&"jump", -14.0, 0.2)


func _run(delta: float) -> void:
	var to := _spot(_path[0])
	var walking := _walks_between(_here, _path[0])
	var seconds := maxf(absf(to.x - _from.x), 0.1) / SPEED
	if not walking:
		seconds = maxf(seconds, HOP_SECONDS)
	_along = minf(_along + delta / seconds, 1.0)
	position = _from.lerp(to, _along)
	if walking:
		visual.set_base(&"Running_A", 1.7)
	else:
		position.y += 4.0 * _along * (1.0 - _along) * (1.1 + maxf(to.y - _from.y, 0.0) * 0.45)
		visual.set_base(&"Jump_Idle")
	if _along < 1.0:
		return
	_here = _path.pop_front()
	if _path.is_empty():
		_go(State.HIDE)
	elif _can_pass(_here, _path[0]):
		_begin_step()
	else:
		# L'acqua gli ha cambiato le strade mentre correva.
		_flee()
