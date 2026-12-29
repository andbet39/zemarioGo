extends TestCase
## Il vecchio mondo dopo la notte.

const ROOMS: Array[String] = ["radura", "bosco", "passo", "d1", "d2", "d3", "torre", "mura", "cripta"]


func _enter(room: String) -> Backdrop:
	await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
	return RoomManager.current_room.get_node("Backdrop")


func test_rooms_are_dark_only_after_the_night() -> void:
	for room in ROOMS:
		eq((await _enter(room)).night, 0.0, room + " al tramonto")
	GameState.set_flag("notte")
	for room in ROOMS:
		eq((await _enter(room)).night, 1.0, room + " di notte")


func test_title_and_ending_keep_their_sunset() -> void:
	GameState.set_flag("notte")
	for screen: String in ["title", "ending"]:
		await RoomManager.show_screen("res://ui/%s.tscn" % screen)
		eq((RoomManager.screen.get_node("Backdrop") as Backdrop).night, 0.0, screen)


func test_night_survives_changing_room() -> void:
	GameState.set_flag("notte")
	await _enter("radura")
	await _enter("bosco")
	eq(Backdrop.shown_night, 1.0, "ancora notte")
	await RoomManager.show_title()
	eq(Backdrop.shown_night, 0.0, "il titolo torna al tramonto")


func test_indoor_air_goes_back_to_night() -> void:
	GameState.set_flag("notte")
	var backdrop := await _enter("cripta")
	await frames(20)
	var world: WorldEnvironment = backdrop.get_node("WorldEnvironment")
	check(not world.environment.ambient_light_color.is_equal_approx(Backdrop.NIGHT_AMBIENT), "dentro c'è l'aria della cripta")
	RoomManager.hero.set_physics_process(false)
	RoomManager.hero.position = Vector3(0, 300, 0)
	await frames(20)
	check(world.environment.ambient_light_color.is_equal_approx(Backdrop.NIGHT_AMBIENT), "fuori c'è quella della notte")


func test_still_night_does_not_redraw_the_sky() -> void:
	GameState.set_flag("notte")
	var backdrop := await _enter("bosco")
	var sky := (backdrop.get_node("WorldEnvironment") as WorldEnvironment).environment.sky
	check(sky.process_mode != Sky.PROCESS_MODE_REALTIME, "cielo calcolato una volta sola")


func test_windows_turn_to_moonlight() -> void:
	for scene: String in ["res://world/scenery/window_light.tscn", "res://world/crypt/rose_light.tscn"]:
		GameState.new_game()
		var day: Node3D = load(scene).instantiate()
		add_child(day)
		var warm: Color = (day.get_node("Pool") as SpotLight3D).light_color
		check(warm.r > warm.b, "di sole")
		GameState.set_flag("notte")
		var night: Node3D = load(scene).instantiate()
		add_child(night)
		var cold: Color = (night.get_node("Pool") as SpotLight3D).light_color
		check(cold.b > cold.r, "di luna")


func test_beam_appears_when_the_lighthouse_is_lit() -> void:
	GameState.set_flag("notte")
	check(not (await _enter("bosco")).get_node("FarBeam").visible, "faro spento")
	GameState.set_flag("faro/acceso")
	check((await _enter("bosco")).get_node("FarBeam").visible, "faro acceso")


func test_the_colossus_winks_and_sleeps_again() -> void:
	GameState.set_flag("notte")
	var backdrop := await _enter("bosco")
	var giant: Colossus = backdrop.find_children("*", "Colossus", true, false)[0]
	check(giant.eye_light() < 0.05, "dorme")
	backdrop.wink(0.2)
	await frames(24)
	check(giant.eye_light() > 1.0, "apre gli occhi")
	await frames(60)
	check(giant.eye_light() < 0.05, "si riaddormenta")


func test_the_hero_lamp_is_softer_at_night() -> void:
	await _enter("bosco")
	var lamp: OmniLight3D = RoomManager.hero.get_node("KeyLight")
	var day := lamp.light_energy
	GameState.set_flag("notte")
	await _enter("bosco")
	check(lamp.light_energy < day, "di notte illuminano fuochi e luna")


func test_enemies_get_a_moon_of_their_own() -> void:
	var enemy: Node3D = load("res://enemies/armored.tscn").instantiate()
	add_child(enemy)
	var mesh: MeshInstance3D = enemy.find_children("*", "MeshInstance3D", true, false)[0]
	check(mesh.layers & Backdrop.ENEMY_LAYER != 0, "il corazzato è sul livello dei nemici")
	check((await _enter("passo")).get_node_or_null("EnemyMoon") == null, "di giorno non serve")
	GameState.set_flag("notte")
	var moon: DirectionalLight3D = (await _enter("passo")).get_node_or_null("EnemyMoon")
	check(moon != null and moon.light_cull_mask == Backdrop.ENEMY_LAYER, "di notte illumina solo loro")
