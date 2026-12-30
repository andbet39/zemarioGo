extends TestCase
## L'elenco delle stelle: tutto il resto del cielo lo legge da qui.


func test_forty_stars_in_five() -> void:
	var ids := StarSky.ids()
	eq(ids.size(), 40, "stelle")
	var once := {}
	for id in ids:
		once[id] = true
	eq(once.size(), 40, "senza doppioni")
	eq(StarSky.LIST.values().map(func(c: Dictionary) -> int: return c.stars.size()), [8, 8, 8, 4, 12], "per costellazione")
	eq(_starting("ember/").size(), 18, "faville")
	eq(_starting("stella/").size() - _starting("stella/citta_").size(), 10, "cadute")
	eq(_starting("stella/citta_").size(), 12, "della città")


func test_every_published_ember_is_a_star() -> void:
	var published: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/published.json"))
	var embers: Array = published.flags.filter(func(id: String) -> bool: return id.begins_with("ember/"))
	eq(embers.size(), 18, "faville pubblicate")
	for id: String in embers:
		check(StarSky.has(id), "%s non è in cielo" % id)


func test_old_save_has_eighteen_stars() -> void:
	install_save("v1_tutto.json")
	check(GameState.load_game(), "si carica")
	eq(StarSky.lit(), 18, "accese")
	GameState.set_flag("stella/futura/ignota")
	eq(StarSky.lit(), 18, "una stella che non conosciamo non conta")


func test_the_sum_of_the_design() -> void:
	eq(StarSky.ids().filter(StarSky.is_open).size(), 25, "aperte senza campana")
	eq(_starting("ember/").size() + _starting("stella/citta_").size(), 30, "faville e città")
	eq(_in_room("bosco"), ["ember/bosco/gradino", "ember/bosco/grotta", "ember/bosco/mensola", "stella/bosco/ossa"], "nel Bosco")
	eq(_in_room("faro_scogliera"), ["stella/faro_scogliera/scoglio"], "sulla Scogliera")
	GameState.set_flag(StarSky.BELL)
	eq(StarSky.ids().filter(StarSky.is_open).size(), 28, "con la campana si aprono le tre del lago")
	eq(_in_room("faro_scogliera"), ["stella/faro_scogliera/scoglio", "stella/faro_scogliera/riva"], "anche quella sotto il lago")


func test_the_city_opens_with_the_lighthouse() -> void:
	eq(_in_room("citta_tetti"), [], "faro spento")
	GameState.set_flag("faro/acceso")
	eq(_in_room("citta_tetti"), ["stella/citta_tetti/cupola", "stella/citta_tetti/gronda"], "faro acceso")
	eq(StarSky.ids().filter(StarSky.is_open).size(), 37, "tutte meno le tre del lago")


func test_dawn_needs_stars_and_bell() -> void:
	var ids := StarSky.ids()
	_light(ids.slice(0, 31))
	GameState.set_flag(StarSky.BELL)
	check(not StarSky.dawn_ready(), "31 e la campana")
	GameState.new_game()
	_light(ids.slice(0, 32))
	check(not StarSky.dawn_ready(), "32 senza campana")
	GameState.set_flag(StarSky.BELL)
	check(StarSky.dawn_ready(), "32 e la campana")


func test_places_split_the_sky() -> void:
	eq([StarSky.in_place("regno").y, StarSky.in_place("faro").y, StarSky.in_place("citta").y], [24, 4, 12], "totali")
	_light(["ember/d1/lastra", "stella/faro_scala/ruota"])
	eq([StarSky.in_place("regno"), StarSky.in_place("faro")], [Vector2i(1, 24), Vector2i(1, 4)], "accese e totali")


func test_the_crown_gives_one_heart() -> void:
	var before := [GameState.max_points(), GameState.poc_hearts()]
	var crown := _stars_of("corona")
	_light(crown.slice(1))
	StarSky.settle()
	eq(GameState.max_points(), before[0], "ne manca una")
	_light(crown.slice(0, 1))
	eq(StarSky.constellation_of(crown[0]), "corona", "di chi è")
	check(StarSky.is_complete("corona"), "completa")
	StarSky.settle()
	StarSky.settle()
	eq([GameState.max_points(), GameState.poc_hearts()], [before[0] + 2, before[1]], "un cuore, una volta sola")
	GameState.new_game()
	_light(crown)
	# Una stanza avviata da sola basta a far vestire l'eroe, senza caricare le vicine.
	add_child(load("res://rooms/radura.tscn").instantiate())
	await frames(2)
	eq(RoomManager.hero.health.max_points, before[0] + 2, "l'eroe lo ha appena entra in una stanza")


func test_lines_join_real_stars() -> void:
	for id: String in StarSky.LIST:
		var c: Dictionary = StarSky.LIST[id]
		var joined := {}
		for line: Array in c.lines:
			for i: int in line:
				check(i >= 0 and i < c.stars.size(), "%s: la stella %d non c'è" % [id, i])
				joined[i] = true
		eq(joined.size(), c.stars.size(), "%s: stelle con una linea" % id)


func _starting(prefix: String) -> Array:
	return StarSky.ids().filter(func(id: String) -> bool: return id.begins_with(prefix))


func _stars_of(constellation: String) -> Array:
	return StarSky.LIST[constellation].stars.map(func(star: Dictionary) -> String: return star.id)


func _in_room(room: String) -> Array:
	return StarSky.in_room(room).map(func(star: Dictionary) -> String: return star.id)


func _light(ids: Array) -> void:
	for id: String in ids:
		GameState.set_flag(id)
