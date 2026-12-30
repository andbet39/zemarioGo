extends Node
## Gioca l'arena da solo, dai tasti veri: esce dai segni che ha visto da almeno `riflessi` secondi, altrimenti va a colpire il più vicino.
## Argomenti: riflessi=<secondi> partite=<quante> fase=<1-3> entrata vince perde foto=<cartella> ogni=<secondi> per=<secondi>
## Serve a sapere se lo scontro è giusto: chi ha riflessi buoni vince, chi li ha lenti fatica, e nessuna mossa è inevitabile.

const ARENA := "res://arena/arena.tscn"
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"arena_up", &"arena_down", &"jump", &"sword", &"hammer"]
const RUN := 9.0

var played := 0
var wins := 0
var hits := 0
var seconds := 0.0
var scores: Array[int] = []
var most_mobs := 0
var by_kind := {}

var reflex := 0.3
var rounds := 1
var from_phase := 1
var intro := false
var quick_win := false
var quick_loss := false
var folder := ""
var every := 0.5
var until := 0.0
var arena: Node

var _names: Array[String] = ["cerchio", "cono", "striscia", "anello"]
var _press := 0
var _clock := 0.0
var _next_shot := 0.0
var _shots := 0
var _swing := 0


func _ready() -> void:
	for word in OS.get_cmdline_user_args().slice(1):
		var parts := word.split("=")
		match parts[0]:
			"riflessi": reflex = float(parts[1])
			"partite": rounds = int(parts[1])
			"fase": from_phase = int(parts[1])
			"entrata": intro = true
			"vince": quick_win = true
			"perde": quick_loss = true
			"foto": folder = parts[1]
			"ogni": every = float(parts[1])
			"per": until = float(parts[1])
	process_priority = -10
	RoomManager.screen = load(ARENA).instantiate()
	RoomManager.screen.intro = intro
	RoomManager.add_child(RoomManager.screen)


## Ogni partita è un'arena nuova.
func _join() -> void:
	arena = RoomManager.screen
	arena.keep_record = false
	arena.ended.connect(_on_ended)
	arena.hero.hurt.connect(_on_hurt)
	var most: int = arena.boss.POINTS
	if from_phase > 1:
		arena.boss.health.damage(roundi(most * (from_phase - 1) / 3.0) + 5)
	if quick_win:
		arena.boss.health.damage(arena.boss.health.points - 60)


func _process(delta: float) -> void:
	for key in KEYS:
		Input.action_release(key)
	if arena != RoomManager.screen:
		_join()
	_clock += delta / maxf(Engine.time_scale, 0.001)
	if folder != "" and _clock >= _next_shot:
		_next_shot += every
		_shoot("%03d_%05.1f" % [_shots, _clock])
		_shots += 1
	if until > 0.0 and _clock > until:
		_quit()
		return
	if not arena.fighting:
		return
	if quick_loss and arena.time > 4.0:
		arena.hero.take_hit(arena.boss.position, 99)
		return
	most_mobs = maxi(most_mobs, arena.mobs.size())
	var hero: Node3D = arena.hero
	var marks: Array[Node] = get_tree().get_nodes_in_group("marks").filter(func(m: Node) -> bool: return m.time >= reflex and not m.done and m.damage > 0 or m.damage == 0 and m.time >= reflex)
	if _is_bad(hero.position, marks, 0.35):
		var goal := _nearest_safe(hero.position, marks)
		_walk(goal - hero.position)
		var soonest := 99.0
		for mark in marks:
			if mark.contains(hero.position, 0.0):
				soonest = minf(soonest, mark.left())
		if hero.position.distance_to(goal) / RUN > soonest - 0.05:
			Input.action_press("jump")
		return
	var goal := Vector3.ZERO
	var close := 99.0
	for one: Dictionary in arena.targets():
		var gap: Vector3 = one.at - hero.position
		gap.y = 0.0
		# Il boss vale più dei mostri: ci si torna appena si può.
		var far: float = gap.length() - one.radius - (2.5 if one.radius > 1.0 else 0.0)
		if far < close:
			close = far
			goal = gap
	if goal == Vector3.ZERO:
		return
	if goal.length() > (3.0 if arena.boss.position.distance_to(hero.position + goal) < 0.6 else 1.8) and not _is_bad(hero.position + goal.normalized() * 0.7, marks, 0.35):
		_walk(goal)
	if goal.length() < 3.6:
		_swing += 1
		if hero.is_fury_ready() or _swing % 240 < 12:
			Input.action_press("hammer") if _swing % 3 == 0 else null
		else:
			Input.action_press("sword")


func _is_bad(at: Vector3, marks: Array[Node], margin: float) -> bool:
	return marks.any(func(m: Node) -> bool: return m.contains(at, margin))


func _nearest_safe(from: Vector3, marks: Array[Node]) -> Vector3:
	for step in range(1, 40):
		var best := Vector3.INF
		for k in 24:
			var at := from + Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * step * 0.5
			if arena.keep_inside(at, 0.45, true).distance_to(at) > 0.05 or _is_bad(at, marks, 0.5):
				continue
			if at.distance_to(arena.boss.position) < best.distance_to(arena.boss.position):
				best = at
		if best != Vector3.INF:
			return best
	return from


func _walk(way: Vector3) -> void:
	if way.length() < 0.05:
		return
	way = way.normalized()
	Input.action_press("move_right" if way.x > 0.0 else "move_left", absf(way.x))
	Input.action_press("arena_down" if way.z > 0.0 else "arena_up", absf(way.z))


func _on_hurt() -> void:
	for mark in get_tree().get_nodes_in_group("marks"):
		if mark.full and mark.contains(arena.hero.position, 1.0):
			var id: String = _names[mark.kind] + str(mark.damage)
			by_kind[id] = by_kind.get(id, 0) + 1
			return
	by_kind["altro"] = by_kind.get("altro", 0) + 1


func _shoot(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, id], 0.85)


func _on_ended(won: bool) -> void:
	played += 1
	wins += int(won)
	hits += arena.hero.hits_taken
	seconds += arena.time
	scores.append(arena.score)
	print("%s  %5.1f s  colpi %d  fase %d  boss %d  punti %d  uccisi %d  serie %d  perfette %d" % ["vinta" if won else "persa", arena.time, arena.hero.hits_taken, arena.boss.phase, arena.boss.health.points, arena.score, arena.kills, arena.best_combo, arena.perfects])
	if folder != "":
		until = _clock + 13.0
		return
	if played >= rounds:
		print("riflessi %.2f: vinte %d su %d, colpi a partita %.1f, durata media %.0f s, mostri insieme %d, presi da %s" % [reflex, wins, played, float(hits) / played, seconds / played, most_mobs, by_kind])
		_quit()
		return
	await get_tree().create_timer(0.3, false).timeout
	_again.call_deferred()


func _again() -> void:
	arena.again()
	RoomManager.screen.intro = false


func _quit() -> void:
	set_process(false)
	RoomManager.reset.call_deferred()
	await get_tree().process_frame
	Sound.silence()
	get_tree().quit()
