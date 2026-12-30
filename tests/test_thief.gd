extends TestCase
## Il goblin ladro: afferra la stella, scappa per strade asciutte e non la fa mai perdere.

const ROOM := "res://tests/fixtures/citta_b.tscn"
const FLAG := "stella/citta_b/rubata"
const HIGH := 0
const MID := 1
const LOW := 2

var hero: Hero
var thief: Thief
var star: Star


func test_thief_grabs_and_runs() -> void:
	await _enter(MID)
	hero.appear(Vector3(thief.position.x - Thief.GRAB_DISTANCE - 0.4, 0.0, 0.0), 1)
	await frames(60)
	check(not star.is_carried(), "da lontano aspetta")
	hero.appear(Vector3(thief.position.x - Thief.GRAB_DISTANCE + 0.3, 0.0, 0.0), 1)
	await _until(thief.flees_with_star, 60)
	check(thief.flees_with_star(), "la afferra")
	var fastest := 0.0
	var before := thief.position
	var start := absf(thief.position.x - hero.position.x)
	for i in 60:
		await frames(1)
		fastest = maxf(fastest, absf(thief.position.x - before.x) * 60.0)
		before = thief.position
	check(absf(thief.position.x - hero.position.x) > start + 4.0, "si allontana")
	check(fastest > 6.5 and fastest <= Thief.SPEED + 0.05, "corre a %.2f" % fastest)
	check(Thief.SPEED < hero.run_speed, "più lento dell'eroe")
	check(star.global_position.distance_to(thief.global_position) < 3.0, "con la stella addosso")


func test_carried_star_is_not_for_taking() -> void:
	await _steal(MID)
	hero.set_invulnerable(5.0)
	hero.appear(star.global_position + Vector3(0.0, 0.2, 0.0), 1)
	star._on_body_entered(hero)
	check(not GameState.has_flag(FLAG), "in mano al ladro non si prende")


func test_reached_he_drops_it() -> void:
	for touch: bool in [true, false]:
		await _steal(MID)
		if touch:
			hero.appear(thief.position, 1)
		else:
			thief.take_hit(Hit.new(1, Hit.Type.SWORD, thief.position.x - 1.0))
		await frames(2)
		check(not star.is_carried(), "la lascia (toccato %s)" % touch)
		await frames(40)
		if not GameState.has_flag(FLAG):
			check(not Water.here().wets(star.global_position - Vector3(0.0, Star.HEIGHT, 0.0)), "all'asciutto")
			hero.appear(Vector3(star.global_position.x, star.global_position.y - Star.HEIGHT, 0.0), 1)
			await frames(10)
		check(GameState.has_flag(FLAG), "l'eroe la prende (toccato %s)" % touch)


## Anche se l'eroe è già lì quando cade: non deve uscire e rientrare.
func test_dropped_on_the_hero() -> void:
	await _steal(MID)
	thief.set_physics_process(false)
	hero.set_invulnerable(5.0)
	await frames(30)
	hero.appear(Vector3(star.position.x, 0.0, 0.0), 1)
	await frames(20)
	check(star.overlaps_body(hero), "già a contatto")
	check(not GameState.has_flag(FLAG), "ma è ancora del ladro")
	star.drop(hero.position)
	await frames(30)
	check(GameState.has_flag(FLAG), "presa stando fermi")


func test_star_survives_the_water() -> void:
	await _steal(LOW)
	await _until(func() -> bool: return thief.position.y < -4.0, 300)
	check(thief.position.y < -4.0, "è sceso nella vasca: %s" % thief.position)
	var lost := thief.position
	var spots := thief.spots.values()
	thief.process_mode = Node.PROCESS_MODE_DISABLED
	Water.here().ring(HIGH)
	await frames(200)
	check(not is_instance_valid(thief), "annegato")
	check(not star.is_carried(), "la stella è libera")
	var ground := star.global_position - Vector3(0.0, Star.HEIGHT, 0.0)
	check(not Water.here().wets(ground), "all'asciutto: %s" % ground)
	check(spots.any(func(spot: Vector2) -> bool: return spot.distance_to(Vector2(ground.x, ground.y)) < 0.2) or absf(ground.x - 22.0) < 0.2, "dove si può stare: %s" % ground)
	check(absf(ground.x - lost.x) < 12.0, "il più vicino a %s: %s" % [lost, ground])


func test_leaving_puts_everything_back() -> void:
	await _steal(MID)
	await RoomManager.go_to(ROOM, "start", true)
	_find()
	check(star.position.is_equal_approx(Vector3(10.0, 1.2, 0.0)), "la stella è al suo posto: %s" % star.position)
	check(is_equal_approx(thief.position.x, 8.0), "e il ladro pure: %s" % thief.position)
	check(not GameState.has_flag(FLAG), "non è di nessuno")


func test_thief_leaves_the_sky_alone() -> void:
	GameState.set_flag(FLAG)
	await _enter(MID)
	await frames(2)
	var before: Dictionary = GameState._flags.duplicate()
	hero.appear(Vector3(4.0, 0.0, 0.0), 1)
	var run := 0.0
	for i in 200:
		await frames(1)
		run = maxf(run, absf(thief.position.x - 8.0))
	check(not thief.flees_with_star(), "niente in mano")
	check(run > 3.0, "scappa lo stesso")
	eq(GameState._flags, before, "progressi intatti")


func test_thief_stays_dry() -> void:
	for level in [HIGH, MID, LOW]:
		await _steal(level)
		hero.set_invulnerable(60.0)
		var deepest := -100.0
		var seen := {}
		for i in 20 * 60:
			if i % 45 == 0:
				hero.set_invulnerable(60.0)
				hero.appear(_beside(thief.position, level, i % 90 == 0), 1)
			await frames(1)
			if not is_instance_valid(thief):
				break
			deepest = maxf(deepest, Water.here().depth(thief.position))
			seen[roundi(thief.position.x / 6.0)] = true
		check(is_instance_valid(thief) and deepest <= Water.DAMP, "livello %d: bagnato di %.2f" % [level, deepest])
		check(seen.size() >= 4, "livello %d: gira per la stanza (%d posti)" % [level, seen.size()])


## Senza zattera l'acqua alta divide la stanza: lui resta dalla sua parte.
func test_deep_water_stops_him() -> void:
	await _enter(HIGH)
	thief.ways = thief.ways.filter(func(way: Array) -> bool: return "Zattera" not in way)
	hero.set_invulnerable(60.0)
	var far := 0.0
	for i in 600:
		if i % 90 == 0:
			hero.appear(Vector3(4.0 if i % 180 == 0 else 12.0, 0.0, 0.0), 1)
		await frames(1)
		far = maxf(far, thief.position.x)
	check(far < 16.0, "arrivato a %.1f" % far)


## L'acqua che sale mentre corre gli cambia la strada, non lo annega.
func test_thief_outruns_the_flood() -> void:
	await _steal(LOW)
	await _until(func() -> bool: return thief.position.y < -4.0, 300)
	Water.here().ring(HIGH)
	await frames(220)
	check(is_instance_valid(thief), "si è salvato")
	if is_instance_valid(thief):
		check(not Water.here().wets(thief.position), "ed è all'asciutto: %s" % thief.position)


func _enter(level: int) -> void:
	GameState.set_water(level)
	await RoomManager.go_to(ROOM, "start", true)
	hero = RoomManager.hero
	_find()


func _find() -> void:
	thief = RoomManager.current_room.get_node("Ladro")
	star = RoomManager.current_room.get_node_or_null("rubata")


## Entra e gli va incontro finché non scappa con la stella.
func _steal(level: int) -> void:
	GameState._flags.erase(FLAG)
	await _enter(level)
	hero.appear(Vector3(4.0, 0.0, 0.0), 1)
	await _until(thief.flees_with_star, 90)
	check(thief.flees_with_star(), "livello %d: rubata" % level)


## Un posto asciutto vicino a `at`, dove mettere l'eroe che insegue: il più vicino, o il secondo.
func _beside(at: Vector3, level: int, first: bool) -> Vector3:
	var stands: Array[Vector3] = [Vector3(-2, 0, 0), Vector3(4, 0, 0), Vector3(12, 0, 0), Vector3(31, 0, 0), Vector3(38, 0, 0)]
	if level != HIGH:
		stands.append_array([Vector3(20, -5, 0), Vector3(24, -5, 0)])
	stands.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(at) < b.distance_to(at))
	return stands[0 if first else 1]


func _until(done: Callable, most: int) -> void:
	for i in most:
		if done.call():
			return
		await frames(1)
