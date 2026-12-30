extends Node
## Gioca l'arena da solo, dai tasti veri: esce dai segni che ha visto da almeno `reflex` secondi, altrimenti va a colpire.
## Argomenti: riflessi=<secondi> partite=<quante> martello colonne foto=<cartella>
## Serve a sapere se c'è sempre un posto sicuro: chi esce dai segni non deve subire quasi nulla, chi abusa del martello sì.

const ARENA := "res://arena/arena.tscn"
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"arena_up", &"arena_down", &"jump", &"sword", &"hammer"]
const RUN := 8.5

var played := 0
var wins := 0
var hits := 0
var seconds := 0.0
var by_kind := {}
var shots := {}
var stuns := 0

var reflex := 0.25
var rounds := 1
var hammer := false
## Si mette dietro una colonna, perché la carica ci finisca contro.
var lure := false
var folder := ""
var arena: Node

var _names: Array[String] = ["cerchio", "cono", "striscia", "anello"]
var _press := 0


func _ready() -> void:
	for word in OS.get_cmdline_user_args().slice(1):
		var parts := word.split("=")
		match parts[0]:
			"riflessi": reflex = float(parts[1])
			"partite": rounds = int(parts[1])
			"martello": hammer = true
			"colonne": lure = true
			"foto": folder = parts[1]
	RoomManager.screen = load(ARENA).instantiate()
	RoomManager.add_child(RoomManager.screen)


## Ogni partita è un'arena nuova.
func _join() -> void:
	arena = RoomManager.screen
	arena.keep_record = false
	arena.ended.connect(_on_ended)
	arena.hero.hurt.connect(_on_hurt)
	arena.placed.connect(_on_placed)
	arena.boss.stunned.connect(func(on: bool) -> void:
		if on:
			stuns += 1
			_shoot("stordito", 0.9))


func _physics_process(_delta: float) -> void:
	for key in KEYS:
		Input.action_release(key)
	if arena != RoomManager.screen:
		_join()
	if not arena.fighting:
		return
	var hero: Node3D = arena.hero
	var marks: Array[Node] = get_tree().get_nodes_in_group("marks").filter(func(m: Node) -> bool: return m.time >= reflex and _is_live(m))
	var boss_gap: Vector3 = arena.boss.position - hero.position
	boss_gap.y = 0.0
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
	if lure and not arena.boss.open and boss_gap.length() > 3.0:
		var spot := _behind_pillar(hero.position)
		if spot.distance_to(hero.position) > 0.4 and not _is_bad(hero.position + (spot - hero.position).normalized() * 0.7, marks, 0.35):
			_walk(spot - hero.position)
		return
	var close: float = boss_gap.length() - arena.boss.RADIUS
	if close > 1.3:
		var next: Vector3 = hero.position + boss_gap.normalized() * 0.7
		if not _is_bad(next, marks, 0.35):
			_walk(boss_gap)
	if close < 1.8:
		_press += 1
		if _press % 3 == 0:
			Input.action_press("hammer" if hammer or arena.boss.open else "sword")


func _behind_pillar(from: Vector3) -> Vector3:
	var best := from
	var least := 99.0
	for pillar: Node3D in arena.pillars:
		if not pillar.visible:
			continue
		var spot: Vector3 = pillar.position + (pillar.position - arena.boss.position).normalized() * 2.4
		spot = arena.keep_inside(Vector3(spot.x, 0.0, spot.z), 0.45, true)
		if spot.distance_to(from) < least:
			least = spot.distance_to(from)
			best = spot
	return best


## Una carica resta pericolosa finché il boss non è passato.
func _is_live(mark: Node) -> bool:
	return not mark.done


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
			var id := _names[mark.kind]
			by_kind[id] = by_kind.get(id, 0) + 1
			return


func _on_placed(mark: Node3D) -> void:
	var id := _names[mark.kind]
	_shoot(id if arena.boss.phase < 3 else id + "_fase3", mark.seconds * 0.6)


func _shoot(id: String, wait: float) -> void:
	if folder == "" or shots.has(id):
		return
	shots[id] = true
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, id])


func _on_ended(won: bool) -> void:
	played += 1
	wins += int(won)
	hits += arena.hero.hits_taken
	seconds += arena.time
	print("%s  %5.1f s  colpi %d  fase %d  boss %d" % ["vinta" if won else "persa", arena.time, arena.hero.hits_taken, arena.boss.phase, arena.boss.health.points])
	if folder != "":
		await get_tree().create_timer(1.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/risultato.png" % folder)
	if played >= rounds:
		print("riflessi %.2f: vinte %d su %d, colpi a partita %.1f, durata media %.0f s, presi da %s, stordimenti %d" % [reflex, wins, played, float(hits) / played, seconds / played, by_kind, stuns])
		set_physics_process(false)
		RoomManager.reset.call_deferred()
		await get_tree().process_frame
		Sound.silence()
		get_tree().quit()
		return
	arena.again.call_deferred()
