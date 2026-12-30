extends TestCase
## Il Campanaro, nella sua torre: lo stordisce solo la campana, e resta sempre un posto asciutto.

const TOWER := "res://rooms/citta_campanile.tscn"
const FAR := 6.0

var hero: Hero
var ringer: Ringer
var bell: FallenBell
var arena: RingerArena


func test_blocked_unless_stunned_or_slammed() -> void:
	await _open()
	eq(ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.IGNORED, "prima di cominciare non si tocca")
	await _fight()
	var shut := 0
	var slams := 0
	var was_open := false
	for i in 1800:
		_guard_hero(arena.ledges[0].position if ringer.is_ringing() else Vector3(ringer.position.x - 3.0, 0.0, 0.0))
		if ringer.is_exposed():
			if not was_open:
				slams += 1
				eq(ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.HURT, "dopo lo schianto")
		else:
			shut += int(ringer.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0)) == Hit.Result.BLOCKED)
		was_open = ringer.is_exposed()
		if slams >= 3:
			break
		await frames(1)
	eq(slams, 3, "si espone a ogni schianto")
	eq(ringer.health.points, 15, "solo lì perde vita")
	check(shut > 60, "in ogni altro momento rimbalza")


func test_exposed_only_a_moment() -> void:
	await _fight()
	while not ringer.is_exposed():
		_guard_hero(Vector3(ringer.position.x - 3.0, 0.0, 0.0))
		await frames(1)
	var steps := 0
	while ringer.is_exposed():
		steps += 1
		await frames(1)
	check(absf(steps / 60.0 - 0.45) < 0.05, "esposto %.2f s" % [steps / 60.0])


func test_stun_costs_four_at_most() -> void:
	for type: Hit.Type in [Hit.Type.HAMMER, Hit.Type.SWORD, Hit.Type.SPELL]:
		await _fight()
		_near(true)
		_toll()
		check(ringer.is_stunned(), "stordito")
		for i in 10:
			ringer.take_hit(Hit.new(3, type, 0.0))
		eq(ringer.health.points, 14, "quattro e basta")
		check(not ringer.is_stunned(), "si riprende")
		await frames(2)
		_toll()
		check(not ringer.is_stunned(), "e non si fa stordire di fila")


func test_stun_wears_off() -> void:
	await _fight()
	_near(true)
	_toll()
	var steps := 0
	while ringer.is_stunned() and steps < 400:
		steps += 1
		await frames(1)
	check(absf(steps / 60.0 - 2.6) < 0.1, "stordito %.2f s" % [steps / 60.0])


func test_bell_far_from_him_does_nothing() -> void:
	await _fight()
	_near(false)
	var level := GameState.water
	_toll()
	check(not ringer.is_stunned(), "troppo lontano")
	eq(GameState.water, level, "e non muove l'acqua")
	check(not Water.here().is_moving(), "nemmeno qui")


func test_bomb_can_ring_it() -> void:
	await _fight()
	_near(true)
	var bomb: Bomb = Bomber.BOMB.instantiate()
	RoomManager.current_room.add_child(bomb)
	var rung := []
	bell.rung.connect(func(by_hero: bool) -> void: rung.append(by_hero))
	bomb.throw(Vector3(bell.position.x, 0.4, 0.0), Vector3(bell.position.x, 0.4, 0.0))
	for i in 200:
		await frames(1)
		if not rung.is_empty():
			break
	eq(rung, [false], "la bomba la suona")
	check(ringer.is_stunned(), "e lo stordisce")


func test_phases_at_twelve_and_six() -> void:
	await _fight()
	eq(ringer.phase, 1, "comincia da solo")
	eq(_bombers(), 0, "senza goblin")
	await _hurt_to(12)
	eq(ringer.phase, 2, "a dodici")
	await frames(150)
	eq(_bombers(), 1, "arriva un bombarolo")
	for bomber: Node in get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Bomber):
		(bomber as Bomber).take_hit(Hit.new(9, Hit.Type.SWORD, 0.0))
	await frames(11 * 60)
	eq(_bombers(), 0, "per un po' è solo")
	await frames(3 * 60)
	eq(_bombers(), 1, "poi ne arriva un altro")
	await _hurt_to(6)
	eq(ringer.phase, 3, "a sei")


## Un minuto di terza fase: quando l'acqua è alta c'è sempre dove stare, ed è un posto che si raggiunge.
func test_always_a_dry_ledge() -> void:
	await _fight()
	await _hurt_to(6)
	var surges := 0
	var was_high := false
	var fallen := {}
	for i in 3600:
		_guard_hero(arena.ledges[0].position)
		var high := Water.here().target() > 1.0
		if high and not was_high:
			surges += 1
		was_high = high
		for ledge in arena.ledges:
			if not ledge.is_solid():
				fallen[ledge.name] = true
		if high or Water.here().level > 1.0:
			var dry := arena.ledges.filter(func(ledge: FallingLedge) -> bool: return ledge.is_solid() and not Water.here().is_deep(ledge.position))
			if dry.is_empty():
				check(false, "passo %d: nessun posto asciutto" % i)
				return
		await frames(1)
	check(surges >= 4, "ha suonato %d volte" % surges)
	eq(fallen.size(), 2, "cedono tutte e due, una alla volta")


## Anche stordendolo a metà di una suonata: la sporgenza che sta già cedendo cede, ma l'altra aspetta che torni.
func test_a_dry_ledge_even_after_a_stun() -> void:
	# Da quanto carica il colpo, e su quale sporgenza sta chi gioca.
	for case: Vector2i in [Vector2i(5, 0), Vector2i(45, 1)]:
		var wait := case.x
		var side := case.y
		await _fight()
		await _hurt_to(6)
		for i in 6000:
			if ringer._state == Ringer.State.TOLL and ringer._tolls == 2 and not ringer._wary:
				break
			_guard_hero(arena.ledges[side].position)
			await frames(1)
		hero.appear(Vector3(bell.position.x + (5.0 if side == 0 else -5.0), 0.0, 0.0), 1)
		await frames(wait)
		_toll()
		check(ringer.is_stunned(), "stordito a metà della suonata")
		await frames(2)
		eq(bell._warning, 0.0, "la campana non annuncia più niente")
		for k in 4:
			ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
			await frames(21)
		var bare := 0
		for i in 700:
			hero.set_invulnerable(100.0)
			hero.health.reset()
			if Water.here().level > 1.0 and not arena.ledges.any(func(ledge: FallingLedge) -> bool: return ledge.is_solid()):
				bare += 1
			await frames(1)
		eq(bare, 0, "colpo a %d, lato %d: passi con l'acqua alta e nessuna sporgenza" % [wait, side])


## Chi cade in acqua mentre una manca e l'altra trema torna su quella che trema, non nel vuoto.
func test_refuge_is_never_a_missing_ledge() -> void:
	await _fight()
	_guard_hero(arena.ledges[0].position)
	arena.ledges[1].drop(2.0)
	await frames(5)
	arena.ledges[0].drop(0.1)
	await frames(20)
	check(not arena.ledges[0].is_solid(), "la prima è caduta")
	eq(Water.here().dry_spot().x, arena.ledges[1].position.x, "si torna sulla seconda")


## Ogni fase nuova comincia con l'acqua: per quanto si sia bravi, la si vede.
func test_every_new_phase_opens_with_the_flood() -> void:
	await _fight()
	var floods := [0]
	ringer.tolled.connect(func(_last: bool) -> void: floods[0] += 1)
	await _hurt_to(12)
	var before: int = floods[0]
	for i in 420:
		_guard_hero(arena.ledges[0].position)
		await frames(1)
	eq(floods[0], before + 1, "una volta nella seconda")
	await _hurt_to(6)
	before = floods[0]
	for i in 900:
		_guard_hero(arena.ledges[0].position)
		await frames(1)
	check(floods[0] >= before + 2, "due nella terza")


## Con l'acqua alta si sta fermi su una sporgenza: lì una bomba non si potrebbe schivare.
func test_no_bombs_during_the_flood() -> void:
	await _fight()
	await _hurt_to(12)
	var thrown := {"alta": 0, "bassa": 0}
	RoomManager.current_room.child_entered_tree.connect(func(node: Node) -> void:
		if node is Bomb:
			thrown["alta" if Water.here().target() > 1.0 else "bassa"] += 1)
	for i in 3000:
		_guard_hero(arena.ledges[0].position)
		await frames(1)
	eq(thrown.alta, 0, "con l'acqua alta")
	check(thrown.bassa >= 4, "con l'acqua bassa ne lancia: %d" % thrown.bassa)


## Battuto dalla campana sta in guardia: suonarla ancora non serve finché non ha dato un altro schianto.
func test_stun_needs_a_new_slam() -> void:
	await _fight()
	_near(true)
	_toll()
	check(ringer.is_stunned(), "la prima volta sì")
	while ringer._state in [Ringer.State.STUNNED, Ringer.State.LEAP]:
		await frames(1)
	await frames(40)
	_near(true)
	_toll()
	check(not ringer.is_stunned(), "subito dopo no")
	ringer._slam()
	await frames(40)
	_near(true)
	_toll()
	check(ringer.is_stunned(), "dopo uno schianto sì")


## Mentre suona ha le mani occupate: per cambiare sporgenza gli si passa davanti senza pagare.
func test_he_can_be_passed_while_he_rings() -> void:
	await _fight()
	hero.appear(arena.ledges[0].position, 1)
	while ringer._state != Ringer.State.TOLL:
		_guard_hero(arena.ledges[0].position)
		await frames(1)
	hero.set("_invulnerable_left", 0.0)
	var life := hero.health.points
	hero.appear(Vector3(ringer.position.x, 0.0, 0.0), 1)
	await frames(20)
	eq(hero.health.points, life, "illeso")


## Chi lo ha appena colpito gli sta addosso: quando balza via non deve pagarla.
func test_leap_does_not_hurt() -> void:
	await _fight()
	_near(true)
	_toll()
	hero.appear(Vector3(bell.position.x, 0.0, 0.0), 1)
	hero.set("_invulnerable_left", 0.0)
	var life := hero.health.points
	for i in 4:
		ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await frames(44)
	eq(hero.health.points, life, "illeso")


## Finché lui è stordito la campana vibra già: i dardi di Ambrosius le passano accanto e arrivano a lui.
func test_darts_reach_him_past_the_bell() -> void:
	await _fight()
	_near(true)
	_toll()
	await frames(40)
	eq(bell.take_hit(Hit.new(1, Hit.Type.SPELL, 0.0)), Hit.Result.IGNORED, "la campana non li ferma")
	while ringer.is_stunned():
		await frames(1)
	await frames(2)
	eq(bell.take_hit(Hit.new(1, Hit.Type.SPELL, 0.0)), Hit.Result.HURT, "poi torna a suonare")


## Chi finisce in acqua durante lo scontro torna su una sporgenza, non fuori dalla grata chiusa.
func test_falling_keeps_you_in_the_fight() -> void:
	await _fight()
	hero.appear(Vector3(24.0, 0.0, 0.0), 1)
	hero.set("_invulnerable_left", 0.0)
	Water.here().surge(1.6, 2.0)
	var life := hero.health.points
	await frames(60)
	eq(hero.health.points, life - 1, "costa un punto")
	check(hero.position.y > 2.5 and hero.position.x > 14.0, "si torna su una sporgenza: %s" % hero.position)


func test_dying_restarts_in_front() -> void:
	GameState.set_flag("fuoco/citta_campanile")
	await _fight()
	GameState.checkpoint_room = TOWER
	GameState.checkpoint_entry = "checkpoint"
	ringer.health.damage(5)
	hero.set("_invulnerable_left", 0.0)
	hero.take_hit(Hit.new(99, Hit.Type.ENEMY, 0.0))
	await frames(30)
	while RoomManager.transitioning or not RoomManager.hero.is_alive():
		await frames(1)
	await frames(10)
	_find()
	check(hero.position.x < 12.0, "davanti all'arena")
	eq(hero.health.points, hero.health.max_points, "vita piena")
	eq(ringer.health.points, 18, "e anche lui")
	check(arena.entrance.is_open, "la grata è aperta")


func test_quit_right_after_victory() -> void:
	await _fight()
	ringer.health.damage(17)
	_near(true)
	_toll()
	ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	check("citta/campanaro" in saved().flags, "salvato subito")
	await RoomManager.go_to(TOWER, "checkpoint", true)
	check(RoomManager.current_room.find_children("*", "Ringer", true, false).all(func(n: Node) -> bool: return n.is_queued_for_deletion()), "lui non c'è")
	await frames(2)
	_find()
	check(arena.entrance.is_open, "la grata è aperta")
	hero.appear(Vector3(20.0, 0.0, 0.0), 1)
	await frames(60)
	check(arena.entrance.is_open, "e resta aperta")


func test_goblins_run_when_he_falls() -> void:
	await _fight()
	await _hurt_to(12)
	await frames(150)
	eq(_bombers(), 1, "c'è un goblin")
	await _hurt_to(0)
	await frames(150)
	eq(_bombers(), 0, "scappato")
	check(arena.entrance.is_open, "la grata si riapre")
	check(not RoomManager.hud.is_boss_shown(), "niente barra")


func _open() -> void:
	GameState.new_game()
	for flag in ["sword", "hammer", "notte", "faro/acceso", "citta/cancello"]:
		GameState.set_flag(flag)
	await RoomManager.go_to(TOWER, "checkpoint", true)
	_find()


func _find() -> void:
	hero = RoomManager.hero
	arena = RoomManager.current_room.find_child("Arena", true, false)
	ringer = arena.ringer
	bell = arena.bell


func _fight() -> void:
	await _open()
	hero.appear(Vector3(18.0, 0.0, 0.0), 1)
	hero.set_invulnerable(10000.0)
	for i in 300:
		await frames(1)
		if ringer.is_awake():
			return
	check(false, "non si sveglia")


## L'eroe fermo dove serve, senza che i colpi contino.
func _guard_hero(at: Vector3) -> void:
	if hero.position.distance_to(at) > 1.0:
		hero.appear(at, 1)
	hero.set_invulnerable(10000.0)


## Lo mette accanto alla campana, o lontano.
func _near(close: bool) -> void:
	ringer.position.x = bell.position.x + (2.5 if close else FAR)


func _toll() -> void:
	bell.take_hit(Hit.new(1, Hit.Type.SWORD, bell.position.x - 1.0))


func _bombers() -> int:
	return get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Bomber and n.is_alive()).size()


## Lo ferisce come si fa giocando, uno stordimento dopo l'altro.
func _hurt_to(points: int) -> void:
	for i in 2400:
		_guard_hero(arena.ledges[0].position)
		if not is_instance_valid(ringer) or ringer.health.points <= points:
			return
		_near(true)
		_toll()
		if ringer.is_stunned() or ringer.is_exposed():
			ringer.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
		await frames(1)
	check(false, "non scende a %d" % points)
