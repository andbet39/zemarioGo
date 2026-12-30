extends TestCase
## Le stelle raccolte nel cielo delle stanze: dal salvataggio, appena prese e quando una figura è completa.

const WOOD_STAR := "stella/bosco/ossa"
const WOOD_STAR_AT := Vector3(21.6, 8.0, 0.0)
const WOOD_EMBER := "ember/bosco/gradino"
const WOOD_EMBER_AT := Vector3(34.0, 4.2, 0.0)
const SCREENS: Array[Vector2i] = [Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1560, 720)]
## Quanto ci mette una stella presa ad accendersi in cielo.
const RISE_FRAMES := 96
const PAGE_HINT := "In pausa, la pagina «Il cielo» dice dove cercare le altre"


func test_no_field_at_sunset() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	await _enter("radura")
	check(_field() == null, "al tramonto il cielo è quello di prima")
	GameState.set_flag(WOOD_STAR)
	eq(RoomManager.hud.hint_text(), "", "e nessuno parla di stelle")


func test_eighteen_from_an_old_save() -> void:
	install_save("v1_tutto.json")
	check(GameState.load_game(), "si carica")
	GameState.set_flag("notte")
	await _enter("bosco")
	eq(_field().lit_ids().size(), 18, "le faville di chi ha già finito")


func test_night_without_embers() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	eq(_field().lit_ids(), [] as Array[String], "cielo vuoto")
	await frames(5)
	eq(_skies().map(func(sky: MeshInstance3D) -> int: return sky.mesh.get_surface_count()), [0, 0], "niente da disegnare")


func test_a_star_rises_then_shines() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	await _take(WOOD_STAR, WOOD_STAR_AT)
	check(WOOD_STAR not in _field().lit_ids(), "sta ancora salendo")
	await frames(RISE_FRAMES)
	check(WOOD_STAR in _field().lit_ids(), "accesa al suo posto")
	eq(_field().get_child_count(), 2, "quella che saliva non c'è più")


func test_leaving_while_it_rises() -> void:
	for way: String in ["go_to", "respawn"]:
		RoomManager.reset()
		GameState.new_game()
		GameState.set_flag("notte")
		await _enter("bosco")
		await _take(WOOD_STAR, WOOD_STAR_AT)
		await frames(1)
		if way == "respawn":
			await RoomManager.respawn()
		else:
			await _enter("passo")
		check(WOOD_STAR in saved().flags, way + ": salvata")
		check(RoomManager.current_room.name != &"Bosco", way + ": altra stanza")
		check(WOOD_STAR in _field().lit_ids(), way + ": già accesa")
		await frames(RISE_FRAMES)
		eq(_field().lit_ids(), [WOOD_STAR] as Array[String], way + ": una volta sola")


func test_ember_at_night_rises_too() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	await _take(WOOD_EMBER, WOOD_EMBER_AT)
	check(WOOD_EMBER not in _field().lit_ids(), "sta ancora salendo")
	await frames(RISE_FRAMES)
	check(WOOD_EMBER in _field().lit_ids(), "accesa al suo posto")


## La seconda presa mentre la prima è ancora in viaggio.
func test_two_rise_together() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	GameState.set_flag(WOOD_EMBER)
	await frames(RISE_FRAMES / 2)
	GameState.set_flag(WOOD_STAR)
	await frames(RISE_FRAMES / 2)
	eq(_field().lit_ids(), [WOOD_EMBER] as Array[String], "la prima è arrivata, la seconda no")
	await frames(RISE_FRAMES / 2)
	eq(_field().lit_ids().size(), 2, "arrivate tutte e due")


func test_complete_constellation_is_told() -> void:
	GameState.set_flag("notte")
	var crown: Array = StarSky.LIST.corona.stars.map(func(star: Dictionary) -> String: return star.id)
	for id: String in crown.slice(0, 6):
		GameState.set_flag(id)
	await _enter("bosco")
	var hero := RoomManager.hero
	var before := hero.health.max_points
	hero.health.damage(3)
	GameState.set_flag(crown[6])
	check(_title() != "La Corona è completa", "ne manca una")
	eq([hero.health.points, hero.health.max_points], [before - 3, before], "ancora nessun premio")
	GameState.set_flag(crown[7])
	eq(_title(), "La Corona è completa", "titolo")
	eq(RoomManager.hud.hint_text(), StarSky.LIST.corona.reward, "il premio")
	eq([hero.health.points, hero.health.max_points], [before + 2, before + 2], "un cuore in più e vita piena")


## Le altre figure hanno altri premi: la vita resta com'è.
func test_other_constellations_do_not_heal() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	RoomManager.hero.health.damage(3)
	for star: Dictionary in StarSky.LIST.spada.stars:
		GameState.set_flag(star.id)
	eq(_title(), "La Spada è completa", "titolo")
	eq(RoomManager.hud.hint_text(), StarSky.LIST.spada.reward, "il premio")
	eq(RoomManager.hero.health.points, RoomManager.hero.health.max_points - 3, "stessa vita")


func test_first_star_tells_about_the_page() -> void:
	GameState.set_flag("notte")
	await _enter("bosco")
	GameState.set_flag(WOOD_EMBER)
	eq(RoomManager.hud.hint_text(), "", "una favilla non basta")
	GameState.set_flag(WOOD_STAR)
	eq(RoomManager.hud.hint_text(), PAGE_HINT, "alla prima stella caduta")
	for letter in PAGE_HINT:
		check(letter in Hud.LETTERS, "lettera non preparata: " + letter)
	RoomManager.hud.hide_hint()
	GameState.set_flag("stella/d1/volta")
	eq(RoomManager.hud.hint_text(), "", "alla seconda no")


func test_nothing_rises_without_a_living_hero() -> void:
	GameState.set_flag("notte")
	GameState.set_flag(WOOD_EMBER)
	await _enter("bosco")
	RoomManager.hero.health.damage(100)
	GameState.set_flag(WOOD_STAR)
	eq([_field().get_child_count(), RoomManager.hud.hint_text()], [2, ""], "eroe a terra")
	RoomManager.reset()
	GameState.set_flag("stella/d1/volta")
	RoomManager.go_to("res://rooms/bosco.tscn", "", true)
	GameState.set_flag("stella/d3/trono")
	while RoomManager.transitioning:
		await get_tree().physics_frame
	eq(_field().lit_ids().size(), 4, "la stanza dopo le mostra tutte")
	eq(_field().get_child_count(), 2, "già accese")
	RoomManager.go_to("res://rooms/passo.tscn", "", true)
	GameState.set_flag("stella/torre/tetto")
	eq([_field().get_child_count(), RoomManager.hud.hint_text()], [2, ""], "stanza che cambia")


func test_lines_join_two_lit_stars() -> void:
	GameState.set_flag("notte")
	var sword: Array = StarSky.LIST.spada.stars.map(func(star: Dictionary) -> String: return star.id)
	GameState.set_flag(sword[0])
	GameState.set_flag(sword[2])
	await _enter("bosco")
	eq(_quads(), 2, "due stelle lontane, nessuna linea")
	GameState.set_flag(sword[1])
	await frames(RISE_FRAMES)
	eq(_quads(), 5, "tre stelle e due linee")
	var thin := _width(_quads() - 1)
	for id: String in sword:
		GameState.set_flag(id)
	await frames(RISE_FRAMES)
	eq(_quads(), 8 + 7, "tutta la spada")
	check(_width(_quads() - 1) > thin * 1.5, "completa si vede di più")


func test_the_sky_follows_the_camera() -> void:
	# Senza finestra vera lo schermo è quadrato, e il cielo si stringerebbe.
	var window := get_window().size
	get_window().size = Vector2i(1280, 720)
	GameState.set_flag("notte")
	GameState.set_flag(WOOD_EMBER)
	await _enter("bosco")
	RoomManager.hero.appear(WOOD_EMBER_AT, 1)
	await frames(40)
	check(_field().global_position.distance_to(RoomManager.camera.global_position) < 0.2, "ferme sullo schermo come la luna")
	var at := _middle(_skies()[0])
	var spot := StarField.place(StarSky.LIST.spada.sky + StarSky.LIST.spada.stars[2].spot * StarSky.LIST.spada.scale)
	check(at.distance_to(spot) < 0.1, "al suo posto")
	check(absf(spot.length() - 240.0) < 0.01, "a 240 metri")
	get_window().size = window


## Su uno schermo stretto il cielo si stringe: nessuna stella resta fuori dai lati.
func test_every_star_fits_every_screen() -> void:
	GameState.set_flag("notte")
	for id in StarSky.ids():
		GameState.set_flag(id)
	await _enter("radura")
	RoomManager.hero.appear(Vector3(28.0, 0.0, 0.0), 1)
	var window := get_window().size
	for size in SCREENS:
		get_window().size = size
		await frames(3)
		RoomManager.camera.snap()
		await frames(2)
		var screen := get_viewport().get_visible_rect()
		var faces := _skies()[0].mesh.get_faces()
		var outside := 0
		for i in range(0, faces.size(), 3):
			if not screen.has_point(RoomManager.camera.unproject_position(_skies()[0].global_transform * faces[i].lerp(faces[i + 1], 0.5))):
				outside += 1
		eq([faces.size() / 6 > 40, outside], [true, 0], "%s: pezzi di cielo fuori" % size)
	get_window().size = window


## L'alba gira il cielo e lo spegne: nel lago deve succedere la stessa cosa.
func test_the_sky_turns_and_fades() -> void:
	GameState.set_flag("notte")
	GameState.set_flag(WOOD_EMBER)
	await _enter("bosco")
	var field := _field()
	var before := _middle(_skies()[0])
	field.turn = 25.0
	field.strength = 0.25
	var after := _middle(_skies()[0])
	var pole := StarField.place(StarField.POLE)
	eq(snappedf(rad_to_deg((before.slide(pole.normalized())).angle_to(after.slide(pole.normalized()))), 0.1), 25.0, "gradi attorno al perno")
	check(after.y > 0.0 and before.distance_to(after) > 40.0, "si vede girare, e resta sopra l'orizzonte")
	check(_middle(_skies()[1]).distance_to(after * Vector3(1, -1, 1)) < 0.1, "nel lago è capovolto")
	for sky in _skies():
		eq((sky.material_override as ShaderMaterial).get_shader_parameter(&"strength"), 0.25, "più debole")
	await _enter("passo")
	eq([_field().strength, _field().turn], [1.0, 0.0], "la stanza dopo ha il suo cielo intero")


## Nel browser il primo oggetto con uno shader nuovo ferma il gioco: si preparano anche a cielo vuoto.
func test_star_shaders_are_ready_from_the_start() -> void:
	await RoomManager.go_to("res://rooms/radura.tscn", "", true)
	var ready := {}
	for card: MeshInstance3D in RoomManager.hero.get_node("FxWarmup").find_children("*", "MeshInstance3D", true, false):
		var material := card.material_override as ShaderMaterial
		if material != null:
			ready[material.shader.resource_path.get_file()] = true
	check(ready.has("star.gdshader"), "stelle in cielo e che salgono")
	check(ready.has("star_near.gdshader"), "stella caduta")


## Il lume è il centro della caccia alle stelle. In volo sta sempre nella sua luce, e per il browser un oggetto illuminato
## vuole un programma diverso da quello di uno al buio; l'onda compare solo quando si ferma.
func test_the_lume_is_ready_from_the_start() -> void:
	await RoomManager.go_to("res://rooms/radura.tscn", "", true)
	var hero := RoomManager.hero
	var lit := {}
	for part: GeometryInstance3D in hero.get_node("FxWarmup").find_children("*", "GeometryInstance3D", true, false):
		if part.is_visible_in_tree() and part.layers & hero._key_light.light_cull_mask != 0:
			lit[_look(part)] = true
	var lume: Lume = load("res://hero/lume.tscn").instantiate()
	add_child(lume)
	var parts := lume.find_children("*", "GeometryInstance3D", true, false)
	check(parts.size() > 4 and lume._wave in parts, "il lume e la sua onda")
	for part: GeometryInstance3D in parts:
		check(lit.has(_look(part)), "%s non è pronto" % part.name)
	lume.free()


## Il materiale con cui si disegna.
func _look(part: GeometryInstance3D) -> Material:
	if part.material_override != null:
		return part.material_override
	return (part.mesh as Mesh).surface_get_material(0)


func _enter(room: String) -> void:
	await RoomManager.go_to("res://rooms/%s.tscn" % room, "", true)
	for node in get_tree().get_nodes_in_group("enemies"):
		node.free()


## Ci passa sopra davvero.
func _take(id: String, at: Vector3) -> void:
	RoomManager.hero.appear(at, 1)
	for i in 10:
		await get_tree().physics_frame
		if GameState.has_flag(id):
			return
	check(false, id + ": non presa")


func _field() -> StarField:
	var found := RoomManager.current_room.find_children("*", "StarField", true, false)
	return found[0] if not found.is_empty() else null


## Il cielo e la sua copia nel lago.
func _skies() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	found.assign(_field().get_children().slice(0, 2))
	return found


## Quanti riquadri, fra stelle e linee.
func _quads() -> int:
	return _skies()[0].mesh.get_faces().size() / 6


## Quanto è largo un riquadro: il lato corto.
func _width(quad: int) -> float:
	var faces := _skies()[0].mesh.get_faces().slice(quad * 6, quad * 6 + 6)
	return minf(faces[0].distance_to(faces[1]), faces[1].distance_to(faces[2]))


## Il centro di ciò che si vede, rispetto alla telecamera.
func _middle(sky: MeshInstance3D) -> Vector3:
	var sum := Vector3.ZERO
	var faces := sky.mesh.get_faces()
	for corner in faces:
		sum += sky.global_transform * corner - _field().global_position
	return sum / faces.size()


func _title() -> String:
	return RoomManager.hud._title_label.text
