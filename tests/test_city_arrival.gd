extends TestCase
## Arrivare nella città: quando si apre, dove si finisce se l'acqua si muove, il furto all'Approdo.

const PIER := "res://rooms/citta_approdo.tscn"
const MARKET := "res://rooms/citta_mercato.tscn"
const SQUARE := "res://rooms/citta_piazza.tscn"


## Chi suona l'oro ed esce subito da una porta a -5 arriverebbe sott'acqua.
func test_ring_and_leave() -> void:
	GameState.set_water(1)
	await RoomManager.go_to(SQUARE, "from_mercato", true)
	Water.here().ring(0)
	await frames(5)
	await RoomManager.go_to(MARKET, "from_piazza")
	var hero := RoomManager.hero
	var dry := RoomManager.current_room.entry(Water.DRY_ENTRY).position
	check(hero.position.distance_to(dry) < 1.0, "all'asciutto: %s" % hero.position)
	await frames(60)
	eq(hero.health.points, hero.health.max_points, "vita intatta")
	eq(int(saved().water), 0, "livello salvato")


## La primissima posizione dell'eroe conta quanto le altre: riprendendo la partita non è mai stato altrove.
func test_resuming_under_water() -> void:
	GameState.set_water(0)
	await RoomManager.go_to(MARKET, "from_piazza", true)
	await frames(30)
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points, "vita intatta")
	check(RoomManager.hero.position.distance_to(RoomManager.current_room.entry(Water.DRY_ENTRY).position) < 1.0, "all'asciutto")


func test_dry_doors_stay_as_they_are() -> void:
	GameState.set_water(1)
	await RoomManager.go_to(MARKET, "from_piazza", true)
	check(RoomManager.hero.position.distance_to(RoomManager.current_room.entry("from_piazza").position) < 1.0, "alla porta")


func test_dying_while_it_rises() -> void:
	GameState.set_water(2)
	await RoomManager.go_to(SQUARE, "checkpoint", true)
	await frames(20)
	var hero := RoomManager.hero
	hero.appear(Vector3(40, -10, 0), 1)
	await frames(10)
	hero.health.points = 1
	Water.here().ring(0)
	for i in 600:
		await get_tree().physics_frame
		if not hero.is_alive():
			break
	check(not hero.is_alive(), "l'acqua lo ha preso")
	for i in 300:
		await get_tree().physics_frame
		if hero.is_alive() and not RoomManager.transitioning:
			break
	await frames(30)
	eq(GameState.water, 0, "livello nuovo")
	check(hero.position.distance_to(RoomManager.current_room.entry("checkpoint").position) < 1.0, "al braciere: %s" % hero.position)
	eq(hero.health.points, hero.health.max_points, "vita piena")


func test_city_opens_with_the_lighthouse() -> void:
	GameState.set_flag("notte")
	eq(Places.state("citta"), Places.State.DARK, "faro spento")
	check(not Places.is_new("citta"), "non chiama")
	GameState.set_flag("faro/acceso")
	eq([Places.state("citta"), Places.title("citta")], [Places.State.OPEN, "La città sommersa"], "faro acceso")
	check(Places.is_new("citta"), "è nuova")
	eq(Places.first_new(), "citta", "e chiama")
	await RoomManager.open_realm()
	(RoomManager.screen as RealmMap).choose("citta")
	for i in 200:
		await get_tree().physics_frame
		if RoomManager.current_room != null and not RoomManager.transitioning:
			break
	eq(RoomManager.current_room.scene_file_path, PIER, "ci si arriva")
	GameState.set_flag("citta/campana")
	eq([Places.state("citta"), Places.title("citta")], [Places.State.DONE, "La città"], "conclusa")


## Chi aveva già acceso il faro la trova aperta senza fare altro.
func test_open_for_those_who_lit_it_before() -> void:
	install_save("v2_mago.json")
	GameState.load_game()
	GameState.set_flag("faro/acceso")
	GameState.save_game()
	GameState.new_game()
	GameState.load_game()
	check(Places.is_new("citta"), "aperta e nuova")


func test_the_thief_was_seen_once() -> void:
	await RoomManager.go_to(PIER, "start", true)
	var thief := _stolen()
	check(thief != null, "la prima volta c'è")
	if thief == null:
		return
	RoomManager.hero.appear(thief.position - Vector3(5, 0, 0), 1)
	await frames(10)
	check(GameState.has_flag("citta/ladro"), "visto")
	await RoomManager.go_to(MARKET, "from_approdo")
	await RoomManager.go_to(PIER, "start", true)
	await frames(3)
	check(_stolen() == null, "la seconda volta no")
	eq(GameState.count_flags("stella/"), 0, "quella dell'Approdo non si prende")
	await RoomManager.go_to(MARKET, "from_approdo")
	var stars := RoomManager.current_room.find_children("*", "Star", true, false).map(func(star: Star) -> String: return star.flag())
	eq(stars, ["stella/citta_mercato/rubata"], "quella vera è nel Mercato")


func _stolen() -> StolenStar:
	var found := RoomManager.current_room.find_children("*", "StolenStar", true, false)
	return found[0] if not found.is_empty() else null
