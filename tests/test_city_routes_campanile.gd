extends TestCase
## L'eroe vero percorre ogni strada di questa stanza della città, a ogni livello dell'acqua a cui vale.


func test_every_route_is_walkable() -> void:
	var bot := CityRoutes.new()
	add_child(bot)
	for stuck in await bot.walk_city(["citta_campanile"], OS.get_environment("ONLY")):
		check(false, stuck)
