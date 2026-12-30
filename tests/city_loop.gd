class_name CityLoop
extends TestCase
## La città intera, da quando si apre al mattino vero: tre catene, il Campanaro, la prima ora, le dodici stelle, l'alba.

const BEFORE := ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss", "notte", "mago", "faro/acceso", "faro/guardiano", "faro/lanterna", "seen/cambio"]


func play(who: String) -> void:
	for flag: String in BEFORE:
		GameState.set_flag(flag)
	GameState.character = who
	eq(Places.state("citta"), Places.State.OPEN, "la città è aperta")
	var tour := CityTour.new()
	add_child(tour)
	await tour.start(who)
	await tour.reach_the_tower()
	eq(tour.problems, PackedStringArray(), "fino al Campanile")
	eq(RoomManager.current_room.scene_file_path, "res://rooms/citta_campanile.tscn", "alla torre")
	if not tour.problems.is_empty():
		return
	var story := await tour.win_the_tower()
	eq(tour.problems, PackedStringArray(), "la torre: " + story)
	check(RoomManager.screen is RealmMap, "la mappa del regno")
	eq(Places.state("citta"), Places.State.DONE, "la città è conclusa")
	if not tour.problems.is_empty():
		return
	check("stella/citta_campanile/salita" in saved().flags, "la stella della salita")
	await tour.start(who)
	for star: Dictionary in StarSky.LIST.campana.stars:
		await tour.take(star.id)
	eq(tour.problems, PackedStringArray(), "le stelle")
	eq(StarSky.in_place("citta"), Vector2i(12, 12), "dodici")
	check(StarSky.is_complete("campana"), "la Campana è completa")
	await _dawn()


## Le stelle fuori dalla città hanno le loro prove: qui bastano i loro nomi.
func _dawn() -> void:
	for id in StarSky.ids():
		if StarSky.lit() == StarSky.DAWN_STARS - 1:
			break
		GameState.set_flag(id)
	check(not StarSky.dawn_ready(), "a trentuno non ancora")
	for id in StarSky.ids():
		if StarSky.lit() == StarSky.DAWN_STARS:
			break
		GameState.set_flag(id)
	check(StarSky.dawn_ready(), "a trentadue sì")
	await RoomManager.go_to("res://rooms/d2.tscn", "checkpoint", true)
	await frames(5)
	RoomManager.pause()
	RoomManager.pause_menu.dawn_button.pressed.emit()
	for i in 900:
		if RoomManager.screen is Sunrise and not RoomManager.transitioning:
			break
		await frames(1)
	check(RoomManager.screen is Sunrise, "l'alba")
	(RoomManager.screen as Sunrise).skip()
	await frames(5)
	check(StarSky.DAWN in saved().flags, "salvata")
