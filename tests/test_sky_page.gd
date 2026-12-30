extends TestCase
## La pagina "Il cielo" della pausa e le stelle segnate sulle mappe.

const WOOD := "res://rooms/bosco.tscn"
const MISSION := "res://tests/fixtures/faro_a.tscn"
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1560, 720)]
const FINGER := 88.0

var _window := Vector2i.ZERO


func test_page_only_at_night() -> void:
	await _pause(WOOD)
	check(not RoomManager.pause_menu.sky_button.visible, "al tramonto no")
	RoomManager.resume()
	GameState.set_flag("notte")
	await _pause(WOOD)
	check(RoomManager.pause_menu.sky_button.visible, "di notte sì")
	RoomManager.reset()
	GameState.new_game()
	await _pause(MISSION)
	var menu := RoomManager.pause_menu
	check(menu.sky_button.visible, "in missione è sempre notte")
	check(menu.sky_button.get_index() > menu.travel_button.get_index() and menu.sky_button.get_index() > menu.leave_button.get_index(), "dopo Viaggia e Lascia")


func test_every_constellation_can_be_chosen() -> void:
	var page := await _open_page()
	eq(page.patches.keys(), StarSky.LIST.keys(), "una figura per costellazione")
	eq(_focus(), page.patches["spada"], "si parte dalla prima")
	var seen: Array[Control] = [_focus()]
	var next := 0
	while next < seen.size():
		for way: String in ["ui_right", "ui_left", "ui_up", "ui_down"]:
			seen[next].grab_focus()
			await _press(way)
			check(_focus() == page.back_button or _focus() in page.patches.values(), "%s porta fuori dalla pagina" % way)
			if _focus() not in seen:
				seen.append(_focus())
		next += 1
	eq(seen.size(), 6, "cinque figure e Torna")
	for size in SCREENS:
		await _resize(size)
		var screen := get_viewport().get_visible_rect()
		for button: Button in page.patches.values() + [page.back_button]:
			var area := button.get_global_rect()
			check(area.size.x >= FINGER and area.size.y >= FINGER, "%s: piccolo per un dito, %s" % [size, area])
			check(screen.encloses(area), "%s: fuori dallo schermo, %s" % [size, area])
	_restore_window()


## Figure, scritte e pulsanti non si coprono, qualunque figura sia scelta e comunque vada la ricerca.
func test_nothing_covers_anything() -> void:
	for lit: int in [0, 40]:
		RoomManager.reset()
		GameState.new_game()
		_light(StarSky.ids().slice(0, lit))
		var page := await _open_page()
		for size in SCREENS:
			await _resize(size)
			var screen := get_viewport().get_visible_rect()
			for constellation: String in page.patches:
				page.patches[constellation].grab_focus()
				await frames(1)
				var pieces := RoomManager.pause_menu.find_children("*", "Button", true, false) + page.find_children("*", "Label", true, false)
				pieces = pieces.filter(func(piece: Control) -> bool: return piece.is_visible_in_tree())
				eq(pieces.size(), 11, "figure, Torna, schermo intero e quattro scritte")
				for i in pieces.size():
					var area: Rect2 = pieces[i].get_global_rect()
					check(screen.encloses(area), "%s, %s: fuori dallo schermo" % [size, pieces[i]])
					for other: Control in pieces.slice(i + 1):
						check(not area.intersects(other.get_global_rect()), "%s, %s: %s sopra %s" % [size, constellation, pieces[i], other])
	_restore_window()


func test_a_click_chooses() -> void:
	var page := await _open_page()
	await _click(page.patches["campana"])
	eq(_focus(), page.patches["campana"], "la figura toccata")
	eq(page.where_text(), "La Campana:  sotto il lago", "e ciò che le manca")


func test_says_where_to_look() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	var page := await _open_page()
	eq(_where(page, "lanterna"), "La Lanterna:  mancano  Scogliera  ·  Scala  ·  Lanterna  ·  sotto il lago", "nessuna")
	eq(_where(page, "corona"), "La Corona:  mancano  Catacombe  ·  Trono", "due")
	eq(_where(page, "campana"), "La Campana:  sotto il lago", "tutta nella città")
	_light(["stella/d1/volta", "stella/bosco/ossa"])
	eq(_where(page, "corona"), "La Corona:  manca  Trono", "una sola")
	eq(_where(page, "spada"), "La Spada:  sotto il lago", "una sola, e non ancora aperta")
	_light(["stella/d3/trono"])
	eq(_where(page, "corona"), "La Corona:  completa", "tutte")


## Nove stanze non stanno in una riga: finché sono tante si dice solo dove.
func test_where_stays_short() -> void:
	GameState.set_flag("faro/acceso")
	var page := await _open_page()
	eq(_where(page, "campana"), "La Campana:  12 nella città", "tutte")
	eq(_where(page, "corona"), "La Corona:  mancano  Catacombe (3)  ·  Martello  ·  Cripta (3)  ·  Trono", "quattro stanze si dicono")
	for size in SCREENS:
		await _resize(size)
		for constellation: String in page.patches:
			_where(page, constellation)
			await frames(1)
			check(get_viewport().get_visible_rect().encloses(page._where.get_global_rect()), "%s, %s: riga fuori dallo schermo" % [size, constellation])
	_restore_window()


func test_lake_stars_after_the_bell() -> void:
	GameState.set_flag(StarSky.BELL)
	var page := await _open_page()
	eq(_where(page, "lanterna"), "La Lanterna:  mancano  Scogliera (2)  ·  Scala  ·  Lanterna", "la riva è aperta")
	_light(["stella/faro_scogliera/scoglio", "stella/faro_scala/ruota", "stella/faro_lanterna/cima"])
	eq(_where(page, "lanterna"), "La Lanterna:  manca  Scogliera", "resta quella della riva")


func test_back_closes_only_the_page() -> void:
	for way: String in ["ui_cancel", "pause", "Torna"]:
		var page := await _open_page()
		var menu := RoomManager.pause_menu
		check(page.is_visible_in_tree() and not menu.resume_button.is_visible_in_tree(), way + ": la pagina al posto del menu")
		if way == "Torna":
			await _click(page.back_button)
		else:
			await _press(way)
		check(get_tree().paused and RoomManager.pause_menu == menu, way + ": si resta in pausa")
		check(not page.visible, way + ": pagina chiusa")
		eq(_focus(), menu.sky_button, way + ": il fuoco torna sulla voce")
		await _press("ui_cancel")
		check(not get_tree().paused and RoomManager.pause_menu == null, way + ": poi si riprende il gioco")


func test_marks_beside_embers() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	var map := _map()
	eq(_found(map.marks("bosco")), [3, 3], "Bosco al tramonto")
	GameState.set_flag("notte")
	eq(_found(map.marks("bosco")), [3, 4], "Bosco di notte")
	eq(_found(map.marks("radura")), [2, 2], "quella sotto il lago non si segna")
	eq(_found(_map("faro").marks("faro_scogliera")), [0, 1], "Scogliera")


## Prima le prese e poi quelle che mancano: al tramonto la fila si riempie da sinistra, come sempre.
func test_marks_fill_from_the_left() -> void:
	_light(["ember/bosco/mensola"])
	var marks := _map().marks("bosco")
	eq(marks.map(func(mark: Dictionary) -> bool: return mark.found), [true, false, false], "piene a sinistra")
	check(marks[0].at.x < marks[1].at.x and marks[1].at.x < marks[2].at.x, "una accanto all'altra")


func test_tower_shows_the_exact_spot() -> void:
	GameState.set_flag("notte")
	_light(["ember/bosco/gradino", "ember/bosco/grotta", "ember/bosco/mensola"])
	var map := _map()
	var row := _mark(map.marks("bosco"), "ember/bosco/mensola")
	eq(_mark(map.marks("bosco"), "stella/bosco/ossa").y, row.y, "in fila con le altre")
	_light(StarSky.LIST.torre.stars.map(func(star: Dictionary) -> String: return star.id))
	eq(_mark(map.marks("bosco"), "stella/bosco/ossa"), map.spot("bosco", Vector2(21.6, 8.0)), "nel punto esatto")
	eq(_mark(map.marks("bosco"), "ember/bosco/mensola"), row, "le altre restano dov'erano")
	var mission := _map("faro")
	eq(_mark(mission.marks("faro_scala"), "stella/faro_scala/ruota"), mission.spot("faro_scala", Vector2(14.2, 37.8)), "anche in missione")


## Con i punti esatti il nome e il fuoco si spostano: nessun segno li copre, qualunque stella manchi.
func test_exact_spots_cover_nothing() -> void:
	var guide: Array = StarSky.LIST.torre.stars.map(func(star: Dictionary) -> String: return star.id)
	for bell: bool in [false, true]:
		for room: String in WorldMap.ROOMS.keys() + MissionMap.LIST.faro.rooms.keys():
			var map := _map(Places.of_room(room))
			GameState.new_game()
			_light(["notte"] + guide + ([StarSky.BELL] if bell else []))
			var missing := StarSky.in_room(room).filter(func(star: Dictionary) -> bool: return not GameState.has_flag(star.id))
			for some in 1 << missing.size():
				GameState.new_game()
				_light(["notte"] + guide + ([StarSky.BELL] if bell else []))
				for i in missing.size():
					if some & (1 << i):
						GameState.set_flag(missing[i].id)
				_check_map_room(map, room, "%s, mancano %d" % [room, missing.size()])


func _check_map_room(map: WorldMap, room: String, place: String) -> void:
	var marks := map.marks(room)
	var pieces: Array[Rect2] = [map.name_place(room, marks)]
	if map.has_fire(room):
		pieces.append(map.fire_place(room, marks))
	for mark in marks:
		pieces.append(WorldMap.mark_place(mark))
	var area := map.room_place(room)
	for i in pieces.size():
		check(area.encloses(pieces[i]), "%s: %s esce dalla stanza %s" % [place, pieces[i], area])
		for other in pieces.slice(i + 1):
			# Due stelle vicine nella stanza sono vicine anche sulla mappa.
			if i < pieces.size() - marks.size():
				check(not pieces[i].intersects(other), "%s: %s copre %s" % [place, other, pieces[i]])


## I fuochi della notte accesi si vedono sulla mappa come quelli di Bosco e Martello.
func test_lit_night_fires_show_on_the_map() -> void:
	var map := _map()
	eq(_burning(map), ["bosco", "d2"], "al tramonto come sempre")
	_light(["notte"])
	eq(_burning(map), ["bosco", "d2"], "di notte, spenti")
	_light(["fuoco/mura", "fuoco/torre", "fuoco/cripta"])
	eq(_burning(map), ["bosco", "d2", "torre", "mura", "cripta"], "accesi")
	eq(_burning(_map("faro")), [], "le missioni hanno i loro bracieri")


## Anche le fiamme nuove trovano un posto libero, con le stelle in fila o nel punto esatto.
func test_night_fires_cover_nothing() -> void:
	var guide: Array = StarSky.LIST.torre.stars.map(func(star: Dictionary) -> String: return star.id)
	for extra: Array in [[], guide, [StarSky.BELL], guide + [StarSky.BELL]]:
		for room: String in ["mura", "torre", "cripta"]:
			var map := _map()
			var base: Array = ["notte", "fuoco/" + room] + extra
			GameState.new_game()
			_light(base)
			var missing := StarSky.in_room(room).filter(func(star: Dictionary) -> bool: return not GameState.has_flag(star.id))
			for some in 1 << missing.size():
				GameState.new_game()
				_light(base)
				for i in missing.size():
					if some & (1 << i):
						GameState.set_flag(missing[i].id)
				check(map.has_fire(room), room + ": acceso")
				_check_map_room(map, room, "%s, prese %d" % [room, some])


func _burning(map: WorldMap) -> Array:
	var rooms: Array = WorldMap.ROOMS.keys() if not map is MissionMap else MissionMap.LIST.faro.rooms.keys()
	return rooms.filter(map.has_fire)


## Anche la stella della riva, quando il lago si abbassa, ha il suo punto esatto.
func test_shore_star_has_its_spot() -> void:
	for id: String in ["notte", StarSky.BELL]:
		GameState.set_flag(id)
	var map := _map()
	var before := _mark(map.marks("radura"), "stella/radura/riva")
	check(before.is_finite(), "aperta dalla campana")
	_light(["ember/radura/isola", "ember/radura/sul_vuoto"])
	_light(StarSky.LIST.torre.stars.map(func(star: Dictionary) -> String: return star.id))
	eq(_mark(map.marks("radura"), "stella/radura/riva"), map.spot("radura", Vector2(36.0, -1.85)), "sulla riva")


func test_counts() -> void:
	install_save("v1_tutto.json")
	GameState.load_game()
	await _pause(WOOD)
	check(_says("Faville  18 / 18"), "al tramonto le faville")
	RoomManager.resume()
	GameState.set_flag("stella/bosco/ossa")
	eq(RoomManager.hud.kit.count, 18, "e accanto alle armi anche")
	GameState.set_flag("notte")
	eq(RoomManager.hud.kit.count, 19, "di notte le stelle")
	await _pause(WOOD)
	check(_says("Stelle  19 / 40"), "e la pausa le conta tutte")
	RoomManager.resume()
	await _pause("res://rooms/faro_scala.tscn")
	check(_says("Bracieri  1 / 7"), "in missione la pausa conta i bracieri")


func _pause(room: String) -> void:
	await RoomManager.go_to(room, "", true)
	await frames(5)
	RoomManager.pause()
	await frames(2)


## Dalla pausa, premendo la voce.
func _open_page() -> SkyPage:
	await _pause(MISSION)
	RoomManager.pause_menu.sky_button.pressed.emit()
	await frames(2)
	return RoomManager.pause_menu.sky_page


func _where(page: SkyPage, constellation: String) -> String:
	page.back_button.grab_focus()
	page.patches[constellation].grab_focus()
	return page.where_text()


func _light(ids: Array) -> void:
	for id: String in ids:
		GameState.set_flag(id)


func _map(mission := "") -> WorldMap:
	var map: WorldMap = WorldMap.new() if mission == "" else MissionMap.new(mission)
	add_child(map)
	return map


## Trovate e segnate.
func _found(marks: Array[Dictionary]) -> Array[int]:
	return [marks.filter(func(mark: Dictionary) -> bool: return mark.found).size(), marks.size()]


func _mark(marks: Array[Dictionary], id: String) -> Vector2:
	for mark in marks:
		if mark.id == id:
			return mark.at
	return Vector2.INF


func _says(words: String) -> bool:
	return RoomManager.pause_menu.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return words in label.text)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _resize(size: Vector2i) -> void:
	if _window == Vector2i.ZERO:
		_window = get_window().size
	get_window().size = size
	await frames(2)


func _restore_window() -> void:
	get_window().size = _window


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
	await frames(2)


func _click(button: Button) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = down
		get_viewport().push_input(event, true)
	await frames(2)
