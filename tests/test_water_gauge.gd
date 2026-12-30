extends TestCase
## L'indicatore dell'acqua accanto ai cuori: solo in città, e senza coprire niente.

const ROOM := "res://tests/fixtures/citta_a.tscn"
const SCREENS: Array[Vector2i] = [Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1560, 720)]


func test_gauge_only_in_the_city() -> void:
	await RoomManager.go_to(ROOM, "", true)
	RoomManager.hud.show_gauge(true)
	check(RoomManager.hud.gauge.visible, "in città")
	await RoomManager.go_to("res://rooms/bosco.tscn", "", true)
	check(not RoomManager.hud.gauge.visible, "nel Bosco no")


func test_gauge_fits() -> void:
	await RoomManager.go_to(ROOM, "", true)
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	var hud := RoomManager.hud
	hud.show_gauge(true)
	var window := get_window().size
	for size in SCREENS:
		get_window().size = size
		for fingers: bool in [false, true]:
			RoomManager.touch.in_use = fingers
			for hearts in range(3, 7):
				hud.hearts.show_life(hearts * 2, hearts * 2)
				RoomManager.hero.health.changed.emit(hearts * 2, hearts * 2)
				await frames(2)
				var place := hud.gauge.area()
				var what := "%s, %d cuori" % [size, hearts]
				check(hud.gauge.get_viewport_rect().encloses(place), "sullo schermo: " + what)
				check(place.position.x >= hud.hearts.position.x + hearts * HeartRow.STEP, "non copre i cuori: " + what)
				check(place.end.y <= hud.kit.position.y, "né le armi: " + what)
	get_window().size = window


func test_gauge_says_where_the_water_is() -> void:
	GameState.set_water(1)
	await RoomManager.go_to(ROOM, "", true)
	RoomManager.hud.show_gauge(true)
	var gauge := RoomManager.hud.gauge
	eq(gauge.shown(), 1, "media")
	Water.here().ring(2)
	eq(gauge.shown(), 2, "la campana si vede subito")
	check(gauge.arrow() < 1.5, "la freccia segue l'acqua vera: %s" % gauge.arrow())
	await frames(190)
	check(absf(gauge.arrow() - 2.0) < 0.01, "e arriva: %s" % gauge.arrow())
