extends TestCase
## Il Mago: dardo, lume, lastre nascoste e il cambio di personaggio ai fuochi.

const ROOM := "res://tests/fixtures/faro_a.tscn"
const NEXT := "res://tests/fixtures/faro_b.tscn"
const SLAB := preload("res://world/hidden_slab.tscn")
const BRAZIER := preload("res://world/flame/mission_brazier.tscn")
const ROCK := preload("res://world/breakable_rock.tscn")
const ORB := preload("res://enemies/soul_orb.tscn")
const FIRE := 8.0

var hero: Hero


func test_mago_only_after_being_freed() -> void:
	eq(Character.available(), ["arthur"] as Array[String], "prima")
	GameState.set_flag("mago")
	eq(Character.available(), ["arthur", "mago"] as Array[String], "dopo")
	eq(Character.make("mago").id, "mago", "esiste")
	await RoomManager.go_to(ROOM, "", true)
	GameState.new_game()
	RoomManager.change_character("mago")
	eq(GameState.character, "arthur", "chi non è libero non si sceglie")


func test_same_run_and_jump() -> void:
	var jumps: Array[Vector2] = []
	for who: String in ["arthur", "mago"]:
		await _enter(who)
		hero.appear(Vector3(-2, 0, 0), 1)
		Input.action_press("move_right")
		await frames(20)
		var from := hero.position.x
		var top := 0.0
		Input.action_press("jump")
		await frames(3)
		while not hero.is_on_floor():
			top = maxf(top, hero.position.y)
			await frames(1)
		jumps.append(Vector2(hero.position.x - from, top))
		for action: String in ["move_right", "jump"]:
			Input.action_release(action)
	check(jumps[0].y > 3.0, "salta davvero")
	check(absf(jumps[0].x - jumps[1].x) < 0.05 and absf(jumps[0].y - jumps[1].y) < 0.05, "%s e %s" % jumps)


func test_dart_hits_far_and_stops_at_range() -> void:
	await _enter()
	var near := _enemy("minion", hero.position.x + 7.0)
	await _tap("sword", 60)
	eq(near.health.points, near.health.max_points - 1, "a 7")
	near.free()
	var far := _enemy("minion", hero.position.x + 11.0)
	await _tap("sword", 80)
	eq(far.health.points, far.health.max_points, "a 11")
	eq(_count("Dart"), 0, "spento a fine corsa")


func test_dart_stops_at_the_first() -> void:
	await _enter()
	var first := _enemy("minion", hero.position.x + 3.0)
	var second := _enemy("minion", hero.position.x + 5.0)
	await _tap("sword", 60)
	eq(first.health.points, first.health.max_points - 1, "il primo")
	eq(second.health.points, second.health.max_points, "il secondo")


func test_shield_stops_dart_and_lume() -> void:
	await _enter()
	var guard := _enemy("armored", hero.position.x + 4.0) as Armored
	var cold := _brazier(hero.position.x + 6.5)
	await _tap("sword", 60)
	await _tap("hammer", 120)
	check(guard.shield_up, "lo scudo regge")
	eq(guard.health.points, guard.health.max_points, "illeso")
	check(not cold.is_burning(), "il lume non passa oltre")


func test_dart_pops_enemy_embers() -> void:
	await _enter()
	var orb: SoulOrb = ORB.instantiate()
	orb.position = hero.position + Vector3(6.0, 1.3, 0.0)
	RoomManager.current_room.add_child(orb)
	await _tap("sword", 40)
	check(not is_instance_valid(orb), "spenta")


func test_mago_cannot_break_rocks() -> void:
	await _enter()
	var rock: BreakableRock = ROCK.instantiate()
	rock.position = Vector3(10, 4, 0)
	RoomManager.current_room.add_child(rock)
	var cold := _brazier(13.0)
	await _tap("sword", 60)
	await _tap("hammer", 120)
	check(is_instance_valid(rock) and not rock.is_queued_for_deletion(), "intero")
	check(not cold.is_burning(), "e ferma il lume")


func test_lume_lights_a_brazier_across_a_gap() -> void:
	await _enter()
	var cold := _brazier(27.0)
	hero.appear(Vector3(18.5, 0, 0), 1)
	await _tap("hammer", 120)
	check(cold.is_burning(), "acceso da lontano")
	check(not hero.flame.is_lit, "la fiamma resta laggiù")


func test_only_one_lume_at_a_time() -> void:
	await _enter()
	await _tap("hammer", 40)
	eq(_count("Lume"), 1, "il primo")
	await _tap("hammer", 20)
	eq(_count("Lume"), 1, "il secondo prende il suo posto")
	await frames(180)
	eq(_count("Lume"), 0, "poi si spegne")


func test_spells_work_in_the_air() -> void:
	await _enter()
	Input.action_press("jump")
	await frames(6)
	await _tap("hammer", 16)
	check(not hero.is_on_floor(), "ancora in aria")
	eq(_count("Lume"), 1, "partito")
	Input.action_release("jump")


func test_hidden_slab_holds_for_five_seconds() -> void:
	await _enter()
	var slab := _slab(Vector3(12, 5, 0))
	await frames(5)
	check(not slab.is_solid(), "nascosta")
	slab.reveal(5.0)
	await frames(2)
	check(slab.is_solid(), "alla luce")
	await frames(286)
	check(slab.is_solid(), "a 4,8 s")
	await frames(24)
	check(not slab.is_solid(), "a 5,2 s")


func test_lume_reveals_the_slabs_around() -> void:
	await _enter()
	var near := _slab(Vector3(11, 4, 0))
	var far := _slab(Vector3(32, 4, 0))
	await _tap("hammer", 60)
	check(near.is_solid(), "vicina")
	check(not far.is_solid(), "lontana")


func test_slab_never_traps_the_hero() -> void:
	await _enter()
	var slab := _slab(hero.position + Vector3(0, 1.2, 0))
	slab.reveal(5.0)
	await frames(10)
	check(not slab.is_solid(), "aspetta che esca")
	hero.appear(hero.position + Vector3(7, 0, 0), 1)
	await frames(5)
	check(slab.is_solid(), "poi si forma")


func test_change_only_near_a_fire_and_life_stays() -> void:
	await _enter("arthur")
	RoomManager.pause()
	check(not RoomManager.pause_menu.character_button.visible, "lontano dal fuoco")
	RoomManager.resume()
	hero.appear(Vector3(FIRE, 0, 0), 1)
	await frames(5)
	hero.health.damage(2)
	check(hero.flame.is_lit, "con la fiamma")
	RoomManager.pause()
	check(RoomManager.pause_menu.character_button.visible, "accanto al fuoco")
	RoomManager.pause_menu.character_button.pressed.emit()
	eq(hero.character.id, "mago", "cambiato")
	eq(saved().character, "mago", "salvato subito")
	eq(hero.health.points, hero.health.max_points - 2, "stessa vita")
	check(not hero.flame.is_lit, "fiamma spenta")
	check(not get_tree().paused, "si riprende a giocare")


func test_nobody_to_choose_at_first() -> void:
	await _enter("arthur", ["sword", "hammer"])
	hero.appear(Vector3(FIRE, 0, 0), 1)
	await frames(5)
	RoomManager.pause()
	check(not RoomManager.pause_menu.character_button.visible, "Arthur è solo")
	RoomManager.resume()


func test_character_is_remembered_and_new_game_is_arthur() -> void:
	await _enter("arthur")
	RoomManager.change_character("mago")
	GameState.new_game()
	check(GameState.load_game(), "si riprende")
	await RoomManager.go_to(NEXT, "", true)
	eq(RoomManager.hero.character.id, "mago", "ricordato")
	await RoomManager.start_new_game()
	eq(RoomManager.hero.character.id, "arthur", "nuova partita")
	eq(Character.owned_actions(GameState.character), [] as Array[String], "senza armi")


func test_icons_and_touch_buttons_follow_the_character() -> void:
	await _enter()
	eq(Character.owned_actions("mago"), ["sword", "hammer"] as Array[String], "dardo e lume")
	var shown := RoomManager.touch.visible_buttons()
	check("sword" in shown and "hammer" in shown, "tasti a schermo")
	RoomManager.pause()
	var words := RoomManager.pause_menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(words.any(func(text: String) -> bool: return "dardo" in text and "lume" in text and "spada" not in text), "comandi del Mago: %s" % [words])
	RoomManager.resume()


func _enter(who := "mago", flags := ["sword", "hammer", "mago"]) -> void:
	for flag: String in flags:
		GameState.set_flag(flag)
	GameState.character = who
	await RoomManager.go_to(ROOM, "", true)
	hero = RoomManager.hero
	await frames(5)


func _tap(action: String, then_wait: int) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(then_wait)


## Un mostro che non si muove: qui conta solo se viene colpito.
func _enemy(kind: String, x: float) -> Enemy:
	var enemy: Enemy = load("res://enemies/%s.tscn" % kind).instantiate()
	enemy.position = Vector3(x, 0.05, 0.0)
	RoomManager.current_room.add_child(enemy)
	enemy.set_physics_process(false)
	return enemy


func _brazier(x: float) -> MissionBrazier:
	var cold: MissionBrazier = BRAZIER.instantiate()
	cold.position = Vector3(x, 0, 0)
	cold.entry_id = "prova"
	RoomManager.current_room.add_child(cold)
	return cold


func _slab(at: Vector3) -> HiddenSlab:
	var slab: HiddenSlab = SLAB.instantiate()
	slab.position = at
	RoomManager.current_room.add_child(slab)
	return slab


func _count(type: String) -> int:
	return RoomManager.current_room.find_children("*", type, true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


## Un secondo cuore, su una nicchia della Cripta che da terra non si raggiunge.
func test_crypt_niche_unreachable_without_lume() -> void:
	await _enter_crypt()
	var heart: Pickup = RoomManager.current_room.find_child("CuoreDelLume", true, false)
	check(heart != null, "il cuore c'è")
	var highest := 0.0
	for x: float in [57.0, 58.5, 60.0]:
		hero.appear(Vector3(x, 0, 0), 1)
		await frames(5)
		Input.action_press("jump")
		Input.action_press("move_right")
		for i in 70:
			highest = maxf(highest, hero.position.y)
			await frames(1)
		Input.action_release("jump")
		Input.action_release("move_right")
		await frames(10)
	check(highest > 3.5 and highest < heart.position.y - 1.5, "un salto arriva a %.1f" % highest)
	check(not GameState.has_flag("heart_lume"), "non preso")


func test_crypt_niche_reached_with_lume() -> void:
	await _enter_crypt()
	var points := GameState.max_points()
	hero.appear(Vector3(56.4, 0, 0), 1)
	await frames(5)
	await _tap("hammer", 70)
	var slab: HiddenSlab = RoomManager.current_room.find_children("*", "HiddenSlab", true, false)[0]
	check(slab.is_solid(), "la lastra è apparsa")
	var bot := RouteBot.new()
	add_child(bot)
	eq(await bot.walk({"name": "nicchia", "from": [56.4, 0], "to": [[58.6, 3.2], [62.5, 7]]}), "", "si sale")
	await frames(20)
	check(GameState.has_flag("heart_lume"), "preso")
	eq(GameState.max_points(), points + 2, "un cuore in più")


func test_crypt_heart_does_not_count_for_the_ending() -> void:
	GameState.set_flag("heart_lume")
	eq([GameState.poc_hearts(), GameState.max_points()], [0, 8], "dà vita, ma non è fra i cuori antichi")


func _enter_crypt() -> void:
	for flag: String in ["sword", "hammer", "mago", "heart_cripta", "notte"]:
		GameState.set_flag(flag)
	GameState.character = "mago"
	await RoomManager.go_to("res://rooms/cripta.tscn", "", true)
	hero = RoomManager.hero
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.free()
	await frames(5)


## Il Mago non rompe gli scudi: il corazzato della Cripta si deve poter superare lo stesso.
func test_crypt_armored_can_be_avoided() -> void:
	for flag: String in ["sword", "hammer", "mago"]:
		GameState.set_flag(flag)
	GameState.character = "mago"
	await RoomManager.go_to("res://rooms/cripta.tscn", "", true)
	hero = RoomManager.hero
	var guard: Armored = RoomManager.current_room.find_children("*", "Armored", true, false)[0]
	hero.appear(Vector3(27.6, 0, 0), 1)
	Input.action_press("move_right")
	for i in 420:
		var gap := guard.global_position.x - hero.position.x
		# Si salta il corazzato, e poco dopo la sbarra di pietra.
		var bar := hero.position.x > 32.2 and hero.position.x < 34.0
		if (gap > 0.0 and gap < 3.6 or bar) and hero.is_on_floor():
			Input.action_press("jump")
		elif hero.velocity.y < 0.0:
			Input.action_release("jump")
		if hero.position.x > 37.5:
			break
		await frames(1)
	Input.action_release("move_right")
	Input.action_release("jump")
	check(hero.position.x > 37.5, "passato, arrivato a %.1f" % hero.position.x)
	check(guard.is_alive(), "senza batterlo")
	check(hero.health.points >= hero.health.max_points - 2, "vita %d su %d" % [hero.health.points, hero.health.max_points])


## Chi riprende la partita con Arthur dopo aver liberato il Mago deve capire come si cambia.
func test_fires_explain_the_switch_until_it_is_used() -> void:
	await _enter("arthur")
	var fire := _brazier(12.0)
	fire.ignite()
	hero.appear(Vector3(12, 0, 0), 1)
	await frames(10)
	eq(RoomManager.hud.hint_text(), Checkpoint.HINT_CHANGE, "la prima volta")
	RoomManager.pause()
	RoomManager.pause_menu.character_button.pressed.emit()
	await frames(5)
	eq(hero.character.id, "mago", "cambiato")
	RoomManager.hud.hide_hint()
	hero.appear(Vector3(3, 0, 0), 1)
	await frames(10)
	hero.appear(Vector3(12, 0, 0), 1)
	await frames(10)
	check(RoomManager.hud.hint_text() != Checkpoint.HINT_CHANGE, "chi l'ha già fatto lo sa")
