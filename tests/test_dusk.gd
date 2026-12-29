extends TestCase
## Il sole che tramonta davvero.


func test_night_turns_the_sun_off_and_resets() -> void:
	var backdrop: Backdrop = load("res://world/scenery/backdrop.tscn").instantiate()
	var shared: Environment = load("res://world/scenery/twilight.tres")
	var fog := shared.fog_light_color
	add_child(backdrop)
	var sun: DirectionalLight3D = backdrop.get_node("Sun")
	var day := sun.light_energy
	backdrop.night = 1.0
	check(sun.light_energy < day * 0.4, "sole spento")
	eq(shared.fog_light_color, fog, "l'aria delle altre stanze non cambia")
	backdrop.night = 0.0
	eq(sun.light_energy, day, "di nuovo tramonto")


func test_colossus_sleeps() -> void:
	var backdrop: Backdrop = load("res://world/scenery/backdrop.tscn").instantiate()
	add_child(backdrop)
	await frames(2)
	var giants := backdrop.find_children("*", "Colossus", true, false)
	check(giants.size() >= 2, "il colosso e il suo riflesso")
	backdrop.put_colossus_to_sleep(0.1)
	await frames(20)
	for giant: Colossus in giants:
		check(giant.eye_light() < 0.05, "occhi chiusi")
	var other: Backdrop = load("res://world/scenery/backdrop.tscn").instantiate()
	add_child(other)
	await frames(2)
	check((other.find_children("*", "Colossus", true, false)[0] as Colossus).eye_light() > 1.0, "gli altri restano svegli")
