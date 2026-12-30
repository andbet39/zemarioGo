extends TestCase
## L'eroe vero percorre ogni strada della Piazza con acqua alta e media; quelle con acqua bassa stanno nel file accanto,
## perché insieme durerebbero troppo.


func test_every_route_is_walkable() -> void:
	var bot := CityRoutes.new()
	add_child(bot)
	for stuck in await bot.walk_city(["citta_piazza"], OS.get_environment("ONLY"), [0, 1]):
		check(false, stuck)
