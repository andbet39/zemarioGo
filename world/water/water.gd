class_name Water
extends Node3D
## L'acqua di una stanza della città: mostra il livello scelto dalle campane, uguale in tutta la città.
## Fino alle ginocchia si cammina; dove è profonda vale come una caduta, e i mostri annegano.

signal moved(index: int)

## Alta, media, bassa: le stesse quote in ogni stanza, così le due porte di un passaggio coincidono.
const HEIGHTS: Array[float] = [-0.6, -5.6, -10.6]
## Gli stessi colori di campane, fasce sui muri e indicatore.
const COLORS: Array[Color] = [Color("f0b43c"), Color("35a8e0"), Color("e0483c")]
const DEEP := 1.0
const SECONDS := 3.0
const SURGE_SECONDS := 0.7
const EBB_SECONDS := 1.0
## Sta davanti al fronte dei muri: la stanza è tagliata come un acquario.
const FRONT := 1.75
const BACK := -11.0
## Il fondo di un pozzo, contro il suo muro.
const WELL_BACK := -4.6
## Quanto i fogli d'acqua escono dai lati e dal fondo della stanza.
const BEYOND := 50.0
const BELOW := 10.0
## Un posto resta asciutto se l'acqua lo bagna al massimo così.
const DAMP := 0.3
const SPOTS := 40
## Chi cade in acqua riparte da un posto asciutto almeno per questo tratto attorno: non dal filo di una sacca d'aria.
const FOOTING := 1.5
## Dopo una caduta resta fermo un attimo, e per un po' ricadere non costa: chi tiene premuto fa in tempo ad accorgersene.
const DAZED_SECONDS := 0.35
const SPARED_SECONDS := 1.5
## L'ingresso di ogni stanza dove non arriva mai.
const DRY_ENTRY := "asciutto"
const TOP := preload("res://world/water/shaders/water_top.gdshader")
const CUT := preload("res://world/water/shaders/water_cut.gdshader")
const LINE := preload("res://world/water/shaders/water_line.gdshader")
const SPLASH := preload("res://visual/fx/splash.tscn")

static var _here: Water

## Se c'è, da x a x: un pozzo in cui l'acqua sale da sola sopra quella della città, che resta com'è.
@export var shaft := Vector2.ZERO

var level := 0.0
## Se c'è, chi cade torna sopra di lui: è la zattera che sale nella torre.
var carrier: Node3D

var _from := 0.0
var _to := 0.0
var _seconds := SECONDS
var _time := SECONDS
## Quanto resta su prima di ritirarsi, quando non l'ha chiamata una campana.
var _hold := 0.0
## Terreno calpestato, dal più vecchio al più recente.
var _trail: Array[Vector3] = []
var _settled := false
var _spared := 0.0
var _top: MeshInstance3D
var _cut: MeshInstance3D
var _line: MeshInstance3D
## I fogli del solo pozzo: superficie, taglio, filo.
var _well: Array[MeshInstance3D] = []
var _bounds := Rect2(-2, -14, 44, 30)
var _backdrop: Backdrop


## L'acqua della stanza in cui si è; null fuori dalla città.
static func here() -> Water:
	return _here


func _enter_tree() -> void:
	_here = self


func _exit_tree() -> void:
	if _here == self:
		_here = null


func _ready() -> void:
	var room := owner as Room if owner != null else get_parent() as Room
	if room != null:
		_bounds = room.bounds
		_backdrop = room.get_node_or_null("Backdrop") as Backdrop
	level = HEIGHTS[GameState.water]
	_from = level
	_to = level
	var wide := _bounds.size.x + BEYOND * 2.0
	var tall := _bounds.size.y + BELOW
	_top = _sheet(PlaneMesh.new(), Vector2(wide, FRONT - BACK), TOP, -4)
	_cut = _sheet(QuadMesh.new(), Vector2(wide, tall), CUT, 8)
	_line = _sheet(QuadMesh.new(), Vector2(wide, 0.09), LINE, 9)
	(_cut.material_override as ShaderMaterial).set_shader_parameter(&"height", tall)
	if shaft != Vector2.ZERO:
		var inside := shaft.y - shaft.x
		_well = [_sheet(PlaneMesh.new(), Vector2(inside, FRONT - WELL_BACK), TOP, -4), _sheet(QuadMesh.new(), Vector2(inside, tall), CUT, 8), _sheet(QuadMesh.new(), Vector2(inside, 0.09), LINE, 9)]
	_place()


## Vero se in quella stanza, al livello `index`, a `at` l'acqua è troppo alta. Vale anche prima che la stanza sia aperta.
static func floods(room: Room, at: Vector3, index: int) -> bool:
	for pocket: AirPocket in room.find_children("*", "AirPocket", true, false):
		if pocket.covers(at - pocket.position):
			return false
	return HEIGHTS[index] - at.y > DEEP


## L'ingresso da usare davvero: chi ha chiamato l'acqua ed è uscito subito arriva nel posto sempre asciutto.
static func safe_entry(room: Room, id: String) -> String:
	if room.find_children("*", "Water", true, false).is_empty():
		return id
	var at := room.entry(id)
	return DRY_ENTRY if at != null and floods(room, at.position, GameState.water) else id


## Una campana chiama il livello `index`: vale in tutta la città, e da subito.
func ring(index: int) -> void:
	if index == GameState.water and _to == HEIGHTS[index]:
		return
	GameState.set_water(index)
	_go(HEIGHTS[index], SECONDS)
	moved.emit(index)


## L'acqua invade la stanza fino a `height`, ci resta `seconds` e si ritira.
func surge(height: float, seconds: float) -> void:
	_go(height, SURGE_SECONDS)
	_hold = seconds


## Riempie, o svuota, la stanza fino a `height` in `seconds`.
func fill(height: float, seconds: float) -> void:
	_go(height, seconds)


## Il livello verso cui sta andando.
func target() -> float:
	return _to


func is_moving() -> bool:
	return _time < _seconds


## Vero se a `at` l'acqua, al livello `height`, è troppo alta per starci in piedi.
func is_deep(at: Vector3, height := level) -> bool:
	return depth(at, height) > DEEP


## Vero se a `at` ci si bagna, o ci si bagnerà al livello verso cui l'acqua sta andando.
func wets(at: Vector3) -> bool:
	return depth(at, maxf(level, _to)) > DAMP


## L'ultimo posto calpestato che resterà asciutto; se non ce n'è, quello che lo è sempre.
func dry_spot() -> Vector3:
	if is_instance_valid(carrier):
		return Vector3(carrier.global_position.x, carrier.global_position.y, 0.0)
	for i in range(_trail.size() - 1, -1, -1):
		if [0.0, -FOOTING, FOOTING].all(func(x: float) -> bool: return not wets(_trail[i] + Vector3(x, 0.0, 0.0))):
			return _trail[i]
	var room := get_parent() as Room
	var entry := room.entry(DRY_ENTRY) if room != null else null
	return entry.position if entry != null else _trail[0]


func splash(x: float) -> void:
	Sound.play(&"splash", -3.0)
	var drops: Node3D = SPLASH.instantiate()
	drops.position = Vector3(x, level, 0.4)
	add_child(drops)


func _go(height: float, seconds: float) -> void:
	Sound.play(&"water_up" if height > level else &"water_down", -4.0)
	_from = level
	_to = height
	_seconds = seconds
	_time = 0.0
	_hold = 0.0


## Quanto l'acqua, al livello `height`, sta sopra `at`; mai niente dentro una sacca d'aria.
func depth(at: Vector3, height := level) -> float:
	for pocket: AirPocket in get_tree().get_nodes_in_group(AirPocket.GROUP):
		if pocket.holds(at):
			return 0.0
	return (height if _in_well(at.x) else minf(height, HEIGHTS[GameState.water])) - at.y


func _in_well(x: float) -> bool:
	return shaft == Vector2.ZERO or x > shaft.x and x < shaft.y


func _physics_process(delta: float) -> void:
	if is_moving():
		_time = minf(_time + delta, _seconds)
		level = lerpf(_from, _to, smoothstep(0.0, 1.0, _time / _seconds)) if is_moving() else _to
		_place()
	elif _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			_go(HEIGHTS[GameState.water], EBB_SECONDS)
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.can_drown and enemy.is_alive() and not enemy.is_queued_for_deletion() and is_deep(enemy.global_position):
			# Chi nella pianta sta sott'acqua non c'è: sparisce prima che si veda.
			if _settled:
				enemy.drown()
			else:
				enemy.queue_free()
	_settled = true
	_spared = maxf(_spared - delta, 0.0)
	_watch_hero()


func _watch_hero() -> void:
	var hero := RoomManager.hero
	if not is_instance_valid(hero) or RoomManager.transitioning or not hero.is_alive():
		return
	if _trail.is_empty() or _trail.back() != hero.last_safe_position:
		_trail.append(hero.last_safe_position)
		if _trail.size() > SPOTS:
			_trail.remove_at(1)
	if is_deep(hero.global_position):
		splash(hero.global_position.x)
		hero.last_safe_position = dry_spot()
		hero.fall(_spared > 0.0)
		hero.push_from(hero.global_position.x, Vector2.ZERO, DAZED_SECONDS)
		if _spared <= 0.0:
			_spared = SPARED_SECONDS


func _place() -> void:
	var x := _bounds.get_center().x
	var lake := level if _well.is_empty() else minf(level, HEIGHTS[GameState.water])
	_top.position = Vector3(x, lake, (FRONT + BACK) / 2.0)
	_cut.position = Vector3(x, lake - (_cut.mesh as QuadMesh).size.y / 2.0, FRONT)
	_line.position = Vector3(x, lake, FRONT + 0.02)
	if _backdrop != null:
		_backdrop.set_lake(lake - 0.05)
	if not _well.is_empty():
		_place_well(lake)


## Nel pozzo il taglio arriva solo fino all'acqua della città: più giù c'è già il suo.
func _place_well(lake: float) -> void:
	var x := (shaft.x + shaft.y) / 2.0
	var bottom := maxf(lake, HEIGHTS[0])
	for sheet in _well:
		sheet.visible = level > bottom
	var tall := maxf(level - bottom, 0.01)
	(_well[1].mesh as QuadMesh).size.y = tall
	(_well[1].material_override as ShaderMaterial).set_shader_parameter(&"height", tall)
	_well[0].position = Vector3(x, level, (FRONT + WELL_BACK) / 2.0)
	_well[1].position = Vector3(x, level - tall / 2.0, FRONT + 0.01)
	_well[2].position = Vector3(x, level, FRONT + 0.03)


func _sheet(mesh: PrimitiveMesh, size: Vector2, shader: Shader, priority: int) -> MeshInstance3D:
	mesh.set("size", size)
	var look := ShaderMaterial.new()
	look.shader = shader
	look.render_priority = priority
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh
	sheet.material_override = look
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	return sheet
