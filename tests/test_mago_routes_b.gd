extends TestCase
## Le stesse strade con il Mago: torna da solo nei luoghi che Arthur ha già aperto.

const ROOMS := "d1,d2,d3,torre,cripta,faro_scogliera,faro_scala,faro_lanterna"


func test_every_route_is_walkable_by_the_mage() -> void:
	for id in ["sword", "hammer", "heart", "rock_bosco", "rock_d1", "rock_d2", "passo_armored", "boss", "faro/cancello", "faro/guardiano", "mago"]:
		GameState.set_flag(id)
	GameState.character = "mago"
	var bot := RouteBot.new()
	add_child(bot)
	for stuck in await bot.walk_rooms(ROOMS.split(",")):
		check(false, stuck)
	eq(RoomManager.hero.character.id, "mago", "era proprio lui")
