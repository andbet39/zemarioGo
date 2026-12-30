extends TestCase
## Il Campanaro si batte giocando: un giocatore finto, con i riflessi lenti, vince con entrambi i personaggi.

const TOWER := "res://rooms/citta_campanile.tscn"


func test_arthur_can_win() -> void:
	await _beat("arthur")


func test_mago_can_win() -> void:
	await _beat("mago")


func _beat(who: String) -> void:
	var player := RingerPlayer.new()
	add_child(player)
	var wins := 0
	var story: PackedStringArray = []
	# Chi gioca può perdere e riprovare: uno scontro giusto si vince almeno due volte su tre.
	for i in 3:
		seed(11 + i)
		GameState.new_game()
		for flag in ["sword", "hammer", "notte", "mago", "faro/acceso", "citta/cancello", "seen/cambio"]:
			GameState.set_flag(flag)
		GameState.character = who
		await RoomManager.go_to(TOWER, "checkpoint", true)
		var result := await player.fight()
		story.append(result)
		wins += int(result.begins_with("vince"))
		if wins == 2:
			break
	check(wins >= 2, "%s: %s" % [who, "; ".join(story)])
