class_name CityGraph
extends RefCounted
## La città come un grafo: uno stato è dove si sta, a che livello è l'acqua e che cosa si è già fatto.
## I passi sono le strade di layouts.json (che l'eroe vero percorre nelle altre prove), le uscite, le campane e gli
## interruttori delle scene. Le stelle non cambiano lo stato: sono facoltative.

const CHAINS: Array[String] = ["citta/catena_tetti", "citta/catena_giardino", "citta/catena_cisterne"]
const GATE := "citta/cancello"
const START := "citta_approdo/start"

## Con chi si gioca; vuoto vuol dire che si può cambiare quando si vuole.
var who := ""

## Posto -> [{to, levels, needs}].
var _roads: Dictionary[String, Array] = {}
## Uscita -> ingresso, e se ci si arriva sott'acqua a un certo livello.
var _doors: Dictionary[String, String] = {}
var _deep: Dictionary[String, Array] = {}
## Campana -> [livello, bavaglio]; interruttore o masso -> progresso.
var _bells: Dictionary[String, Array] = {}
var _switches: Dictionary[String, String] = {}
var _fires: Array[String] = []
var _flags: Array[String] = []


static func build(with := "") -> CityGraph:
	var graph := CityGraph.new()
	graph.who = with
	for flag in CHAINS + [GATE, WaterBell.RED]:
		graph._bit(flag)
	for id in CityRoutes.rooms():
		graph._read(id)
	return graph


func fires() -> Array[String]:
	return _fires


## Ciò che ha già fatto chi si trova lì: al Campanile si arriva solo con le tre catene spezzate.
func given(place: String) -> Array[String]:
	return CHAINS if place.begins_with("citta_campanile") else [] as Array[String]


func bells() -> Array[String]:
	var all: Array[String] = []
	all.assign(_bells.keys())
	return all


## Tutti gli stati raggiungibili da un posto. La chiave è lo stato, il valore quello da cui ci si è arrivati.
func reach(place: String, level: int, flags: Array, closed: Array = []) -> Dictionary:
	var mask := 0
	for flag: String in flags:
		mask |= _bit(flag)
	return _spread([[_dry(place, level), level, _settle(mask)]], closed)


## Gli stati da attraversare per andare da un posto, con i progressi e l'acqua della partita in corso, a uno che piace a
## `wanted`. Il primo è dove si sta; vuoto se non ci si arriva.
func way(place: String, wanted: Callable, closed: Array = []) -> Array[Array]:
	var mask := 0
	for flag in _flags:
		if GameState.has_flag(flag):
			mask |= _bit(flag)
	var here := [place, GameState.water, _settle(mask)]
	var seen := _spread([here], closed)
	var path: Array[Array] = []
	for state: Array in seen:
		if wanted.call(state):
			var step: Variant = state
			while step != null:
				path.push_front(step)
				step = seen[step]
			break
	return path


## Vero se da lì si arriva ancora alla porta del Campanile.
func can_finish(place: String, level: int, flags: Array) -> bool:
	return reach(place, level, flags).keys().any(is_goal)


func is_goal(state: Array) -> bool:
	return state[0] == "citta_piazza/VersoCampanile" and state[2] & _bit(GATE) != 0


func has_flag(state: Array, flag: String) -> bool:
	return state[2] & _bit(flag) != 0


## Gli stati raggiungibili da cui la fine non si raggiunge più.
func traps(place: String, level: int, flags: Array) -> Array:
	var seen := reach(place, level, flags)
	var back := {}
	for state: Array in seen:
		for next in _next(state, []):
			if next not in back:
				back[next] = []
			back[next].append(state)
	var good := {}
	var open: Array = seen.keys().filter(is_goal)
	for state: Array in open:
		good[state] = true
	while not open.is_empty():
		for from: Array in back.get(open.pop_back(), []):
			if from not in good:
				good[from] = true
				open.append(from)
	return seen.keys().filter(func(state: Array) -> bool: return state not in good)


## Vero se le catene si possono spezzare in quest'ordine, partendo dall'inizio.
func in_order(quarters: Array) -> bool:
	var from: Array = [[START, 0, 0]]
	for i in quarters.size():
		var later := quarters.slice(i + 1)
		var chain: String = quarters[i]
		from = _spread(from, later).keys().filter(func(state: Array) -> bool: return has_flag(state, chain))
		if from.is_empty():
			return false
	return _spread(from, []).keys().any(is_goal)


func _spread(from: Array, closed: Array) -> Dictionary:
	var seen := {}
	for state: Array in from:
		seen[state] = null
	# In ordine di distanza: risalendo di stato in stato si trova la strada più corta.
	var open := from.duplicate()
	var i := 0
	while i < open.size():
		var state: Array = open[i]
		i += 1
		for next: Array in _next(state, closed):
			if next not in seen:
				seen[next] = state
				open.append(next)
	return seen


func _next(state: Array, closed: Array) -> Array:
	var place: String = state[0]
	var level: int = state[1]
	var mask: int = state[2]
	var found := []
	for road: Dictionary in _roads.get(place, []):
		if level in road.levels and mask & road.needs == road.needs:
			found.append([road.to, level, mask])
	if place in _doors:
		found.append([_dry(_doors[place], level), level, mask])
	if place in _bells:
		var bell: Array = _bells[place]
		if bell[1] == "" or mask & _bit(bell[1]) != 0:
			found.append([place, bell[0], mask | (_bit(WaterBell.RED) if bell[0] == 2 else 0)])
	if place in _switches and _switches[place] not in closed:
		found.append([place, level, _settle(mask | _bit(_switches[place]))])
	return found


func _settle(mask: int) -> int:
	return mask | _bit(GATE) if CHAINS.all(func(chain: String) -> bool: return mask & _bit(chain) != 0) else mask


func _dry(place: String, level: int) -> String:
	return place.get_slice("/", 0) + "/" + Water.DRY_ENTRY if level in _deep.get(place, []) else place


func _bit(flag: String) -> int:
	if flag not in _flags:
		_flags.append(flag)
	return 1 << _flags.find(flag)


func _read(id: String) -> void:
	var room: Room = load("res://rooms/%s.tscn" % id).instantiate()
	var spots := CityRoutes.spots(room)
	for name_of_spot in spots:
		var node := spots[name_of_spot]
		var place := id + "/" + name_of_spot
		if node is RoomEntry:
			_deep[place] = range(3).filter(func(level: int) -> bool: return Water.floods(room, node.position, level))
		elif node is RoomExit:
			_doors[place] = "%s/%s" % [node.target_room.get_file().get_basename(), node.target_entry]
		elif node is WaterBell:
			_bells[place] = [node.level, node.gagged_until]
		elif node is HitSwitch or node is BreakableRock:
			_switches[place] = node.flag
	for fire: Checkpoint in room.find_children("*", "Checkpoint", true, false):
		_fires.append(id + "/" + fire.entry_id)
	var routes := CityRoutes.of(id, room)
	for route in routes:
		if who != "" and route.get("who", who) != who:
			continue
		# Una stella da cui nessuna strada riparte è un vicolo che non serve a finire.
		if route.end in spots and spots[route.end] is Star and not routes.any(func(other: Dictionary) -> bool: return other.start == route.end):
			continue
		# L'enigma dell'Archivio apre solo una stella.
		var needs := 0
		for flag: String in route.get("needs", []):
			needs |= _bit(flag)
		# A un masso si arriva da due lati: finché è intero, dall'altra parte non si passa.
		if spots.get(route.start) is BreakableRock:
			needs |= _bit(spots[route.start].flag)
		var from: String = id + "/" + route.start
		if from not in _roads:
			_roads[from] = []
		_roads[from].append({"to": id + "/" + route.end, "levels": route.levels.map(func(level: float) -> int: return int(level)), "needs": needs})
	room.free()
