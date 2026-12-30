class_name TowerRaft
extends Floater
## La zattera del campanile. Finché c'è il Campanaro pende dalle catene; poi cade, e quando la campana caduta riempie la
## torre sale fino in cima scansando le travi. L'origine è al centro della superficie.

## Un palmo sotto la cella: la zattera arriva appena più alta del suo pavimento, e si scende camminando.
const TOP := 25.75
const UP_SECONDS := 24.0
const DOWN_SECONDS := 12.0
const FALL_SECONDS := 1.1
const FLOOR := 0.73

## Altezza della superficie -> x: la strada fra le travi.
@export var turns: Array[Vector2] = []
@export var bell: FallenBell


func _ready() -> void:
	if GameState.has_flag(RingerArena.FLAG):
		rest_y = FLOOR
	super()
	GameState.flag_set.connect(_on_flag)
	bell.rung.connect(_on_rung)


## Dove sta a una certa altezza.
func path_x(height: float) -> float:
	for i in range(1, turns.size()):
		if height < turns[i].x:
			var part := clampf(inverse_lerp(turns[i - 1].x, turns[i].x, height), 0.0, 1.0)
			return lerpf(turns[i - 1].y, turns[i].y, smoothstep(0.0, 1.0, part))
	return turns.back().y


## Riempie la torre, o la svuota se è piena o si sta riempiendo.
func call_water() -> void:
	var water := Water.here()
	if water.target() < TOP:
		water.fill(TOP, UP_SECONDS)
	else:
		water.fill(Water.HEIGHTS[GameState.water], DOWN_SECONDS)
	water.carrier = self


## Una bomba rimasta accesa non conta: la salita la comincia chi gioca.
func _on_rung(by_hero: bool) -> void:
	if by_hero and GameState.has_flag(RingerArena.FLAG):
		call_water()


func _on_flag(id: String) -> void:
	if id != RingerArena.FLAG:
		return
	var fall := create_tween()
	fall.tween_property(self, "rest_y", FLOOR, FALL_SECONDS).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Sound.play(&"chain_break", -3.0)


func _goal() -> Vector3:
	var height := _height()
	return Vector3(path_x(height), height, position.z)


func _physics_process(delta: float) -> void:
	super(delta)
	var water := Water.here()
	if water != null and water.carrier == self and not water.is_moving() and water.target() < TOP:
		water.carrier = null
