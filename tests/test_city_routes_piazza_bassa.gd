extends TestCase
## L'eroe vero percorre ogni strada della Piazza con acqua bassa.


func test_every_route_is_walkable() -> void:
	var bot := CityRoutes.new()
	add_child(bot)
	for stuck in await bot.walk_city(["citta_piazza"], OS.get_environment("ONLY"), [2]):
		check(false, stuck)
