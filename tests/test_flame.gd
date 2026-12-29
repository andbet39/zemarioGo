extends TestCase

const ROOM := "res://tests/fixtures/faro_a.tscn"
const NEXT := "res://tests/fixtures/faro_b.tscn"
const OUTSIDE := "res://tests/fixtures/room_a.tscn"
const A := 8.0
const B := 14.0

var hero: Hero
var flame: CarriedFlame


func test_flame_travels_from_brazier_to_brazier() -> void:
	await _enter()
	check(not flame.is_lit, "si parte senza")
	hero.health.damage(2)
	await _walk_to(A)
	check(flame.is_lit, "presa dal primo braciere")
	eq(hero.health.points, hero.health.max_points, "curato")
	await _walk_to(B)
	check(_brazier("BraciereB").is_burning(), "acceso il secondo")
	check(GameState.has_flag("faro/scogliera_b") and "faro/scogliera_b" in saved().flags, "progresso salvato")
	eq([GameState.checkpoint_room, GameState.checkpoint_entry], [ROOM, "b"], "si riparte da lì")
	check(flame.is_lit, "la fiamma resta")


func test_cold_brazier_without_flame_does_nothing() -> void:
	await _enter()
	await _walk_to(B)
	check(not _brazier("BraciereB").is_burning(), "resta spento")
	eq(GameState.checkpoint_entry, "", "nessun punto di ripresa")
	eq(RoomManager.hud.hint_text(), "Serve una fiamma", "suggerimento")


func test_a_hit_puts_it_out() -> void:
	await _enter()
	flame.light()
	check(flame.is_lit, "accesa prima")
	hero.set("_invulnerable_left", 0.0)
	hero.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0))
	check(not flame.is_lit, "spenta")


func test_an_ignored_hit_does_not() -> void:
	await _enter()
	flame.light()
	check(flame.is_lit, "accesa prima")
	hero.set_invulnerable(1.0)
	hero.take_hit(Hit.new(1, Hit.Type.ENEMY, 0.0))
	check(flame.is_lit, "ancora accesa")


func test_a_fall_puts_it_out() -> void:
	await _enter()
	flame.light()
	check(flame.is_lit, "accesa prima")
	hero.fall()
	check(not flame.is_lit, "spenta")


func test_lit_brazier_stays_lit_and_restarts_there() -> void:
	await _enter()
	await _walk_to(A)
	await _walk_to(B)
	RoomManager.reset()
	GameState.new_game()
	check(GameState.load_game(), "partita salvata")
	await RoomManager.start_from_save()
	check(_brazier("BraciereB").is_burning(), "ancora acceso")
	check(absf(RoomManager.hero.position.x - B) < 0.5, "si riparte da lì, non da %.1f" % RoomManager.hero.position.x)
	await frames(10)
	check(RoomManager.hero.flame.is_lit, "con la fiamma in spalla")


func test_lock_opens_in_any_order() -> void:
	var needs: Array[String] = ["faro/scala_1", "faro/scala_2", "faro/scala_3"]
	for order: Array in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
		GameState.new_game()
		var lock := BrazierLock.new()
		lock.needs = needs
		lock.opens = "faro/cancello"
		add_child(lock)
		for i in 3:
			check(not GameState.has_flag("faro/cancello"), "%s: chiuso prima del passo %d" % [order, i])
			GameState.set_flag(needs[order[i]])
		check(GameState.has_flag("faro/cancello"), "%s: aperto" % [order])
		lock.free()


## Chi ha chiuso il gioco subito dopo l'ultimo braciere non deve trovare il cancello chiuso per sempre.
func test_lock_opens_for_braziers_lit_before() -> void:
	GameState.set_flag("faro/scala_1")
	var lock := BrazierLock.new()
	lock.needs = ["faro/scala_1"] as Array[String]
	lock.opens = "faro/cancello"
	add_child(lock)
	check(GameState.has_flag("faro/cancello"), "aperto")


func test_flame_crosses_the_mission_but_not_the_world() -> void:
	await _enter()
	flame.light()
	check(flame.is_lit, "accesa prima")
	await RoomManager.go_to(NEXT, "left")
	check(flame.is_lit, "stessa missione: resta")
	await RoomManager.go_to(OUTSIDE, "left")
	check(not flame.is_lit, "fuori dalla missione: spenta")


func test_restarting_after_death_puts_it_out() -> void:
	GameState.set_checkpoint(NEXT, "left")
	await _enter()
	flame.light()
	check(flame.is_lit, "accesa prima")
	await RoomManager.respawn()
	check(not flame.is_lit, "spenta")


## Chi la perde accanto al fuoco la riprende senza uscire e rientrare, ma non si cura di nuovo.
func test_losing_it_beside_the_fire_gives_it_back() -> void:
	await _enter()
	await _walk_to(A)
	hero.set_invulnerable(0.0)
	hero.health.damage(1)
	hero.hurt.emit()
	check(not flame.is_lit, "spenta")
	await frames(60)
	check(flame.is_lit, "ripresa")
	eq(hero.health.points, hero.health.max_points - 1, "nessuna cura in più")


func _enter() -> void:
	await RoomManager.go_to(ROOM, "start", true)
	hero = RoomManager.hero
	flame = hero.flame


func _walk_to(x: float) -> void:
	hero.position = Vector3(x, 0.05, 0.0)
	hero.reset_physics_interpolation()
	await frames(6)


func _brazier(id: String) -> MissionBrazier:
	return RoomManager.current_room.get_node(id)
