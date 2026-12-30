class_name RingerPlayer
extends Node
## Un giocatore finto per il Campanaro: preme i tasti veri e tutto ciò che vede è vecchio di 24 passi.
## Salta le onde, sale sulle sporgenze quando arriva l'acqua, suona la campana e colpisce quando lui è stordito.

const REFLEX := 24
const FOUR_MINUTES := 14400

var _seen: Array[Dictionary] = []
var _held := {}
var _swing := 0
var _clock := 0
var _raise_at := -1


## Gioca lo scontro dall'ingresso alla fine. "vince ..." oppure come è andata.
func fight() -> String:
	_seen = []
	var hero := RoomManager.hero
	var arena: RingerArena = RoomManager.current_room.find_child("Arena", true, false)
	var ringer := arena.ringer
	hero.appear(Vector3(15.6, 0.0, 0.0), 1)
	var result := "tempo scaduto"
	for i in FOUR_MINUTES:
		await get_tree().physics_frame
		if GameState.has_flag(RingerArena.FLAG):
			result = "vince in %d s con %d punti" % [i / 60, hero.health.points]
			break
		if not hero.is_alive():
			result = "perde in %d s, lui a %d" % [i / 60, ringer.health.points]
			break
		_seen.append(_look(arena))
		if _seen.size() > REFLEX:
			_act(hero, arena, _seen.pop_front())
	for action in _held.keys():
		_press(action, false)
	for i in 200:
		await get_tree().physics_frame
	while RoomManager.transitioning:
		await get_tree().physics_frame
	return result


func _look(arena: RingerArena) -> Dictionary:
	var ringer := arena.ringer
	var waves := RoomManager.current_room.find_children("*", "Shockwave", true, false).map(func(n: Shockwave) -> Array: return [n.position.x, n.direction])
	var bombs := RoomManager.current_room.find_children("*", "Bomb", true, false).map(func(n: Bomb) -> Vector3: return n.position)
	var goblins := get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Bomber and n.is_alive()).map(func(n: Bomber) -> Vector3: return n.position)
	return {"goblins": goblins, "x": ringer.position.x, "stunned": ringer.is_stunned(), "raising": ringer._state == Ringer.State.RAISE, "tolling": ringer._state == Ringer.State.TOLL,
		"facing": ringer.facing, "flood": Water.here().target() > 1.0 or Water.here().level > 0.6, "waves": waves, "bombs": bombs,
		"ledges": arena.ledges.map(func(ledge: FallingLedge) -> Array: return [ledge.position.x, ledge.is_steady()])}


func _act(hero: Hero, arena: RingerArena, now: Dictionary) -> void:
	var bell := arena.bell.position.x
	var x := hero.position.x
	var goal := x
	var up := false
	var hit := false
	var look := 0
	if now.tolling or now.flood:
		var best := 0.0
		for ledge: Array in now.ledges:
			if ledge[1] and (best == 0.0 or absf(ledge[0] - x) < absf(best - x)):
				best = ledge[0]
		if best != 0.0:
			goal = best
			# Da sotto si salta fuori e poi si rientra: si parte da fianco.
			up = hero.position.y < 2.9 and absf(x - best) < 5.0 and absf(x - best) > 1.6
			if hero.position.y < 2.0 and absf(x - best) < 1.6:
				goal = best + 3.4 * signf(bell - best)
	elif now.stunned:
		var side := signf(x - now.x) if x != now.x else 1.0
		goal = now.x + side * 1.9
		look = -int(side)
		hit = absf(x - now.x) < (2.6 if hero.character.id == "arthur" else 9.0)
	else:
		# Aspetta di là dalla campana, e la suona quando lui è vicino.
		var side := 1.0 if now.x < bell else -1.0
		goal = bell + side * 2.0
		look = -int(side)
		hit = absf(now.x - bell) < 3.3 and absf(x - bell) < 2.6
		# Quando alza il battaglio si allontana, e conta: sa quando partirà l'onda e quando gli arriverà.
		if now.raising and _raise_at < 0:
			_raise_at = _clock
		if not now.raising and _clock - _raise_at > 50:
			_raise_at = -1
		if _raise_at >= 0:
			var from_him := absf(x - now.x)
			goal = clampf(now.x + signf(x - now.x) * 5.6, 15.0, 39.0)
			hit = false
			var wave_starts := _raise_at + 54 - REFLEX
			var arrives := wave_starts + (from_him - 3.0) / 9.0 * 60.0
			up = from_him > 4.5 and _clock > arrives - 20 and _clock < arrives - 6
	# Dalle bombe ci si scosta, senza cadere dalla sporgenza.
	if not now.stunned:
		for bomb: Vector3 in now.bombs:
			if absf(bomb.x - x) < 2.4 and absf(bomb.y - hero.position.y) < 3.0:
				goal = x + (3.0 if x >= bomb.x else -3.0)
				if now.tolling or now.flood:
					goal = clampf(goal, 34.4, 37.6) if x > bell else clampf(goal, 16.4, 19.6)
	# Un goblin a portata si colpisce, senza andargli addosso.
	for goblin: Vector3 in now.goblins:
		var away := goblin.x - x
		if absf(goblin.y - hero.position.y) < 1.2 and absf(away) < 2.8 and not now.stunned:
			hit = true
			look = 1 if away > 0.0 else -1
			goal = x if absf(away) > 1.5 else x - 1.0 * look
	# Se lui sta in mezzo lo si scavalca.
	if not now.tolling and not now.flood and not now.stunned and _raise_at < 0 and (now.x - x) * (goal - x) > 0.0 and absf(now.x - x) < 3.4 and absf(goal - x) > absf(now.x - x):
		up = true
	_clock += 1
	var way := goal - x
	_press("move_right", way > 0.35)
	_press("move_left", way < -0.35)
	if absf(way) <= 0.35 and look != 0 and hero.facing != look:
		_press("move_right" if look > 0 else "move_left", true)
	_press("jump", up)
	_swing += 1
	_press("sword", hit and _swing % 24 < 3)


func _press(action: String, on: bool) -> void:
	if _held.get(action, false) == on:
		return
	_held[action] = on
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)
