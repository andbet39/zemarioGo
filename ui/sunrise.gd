class_name Sunrise
extends Ending
## L'alba, il finale vero: con abbastanza stelle in cielo, chi aspetta sulla riva vede venire il mattino.

const DAWN_SECONDS := 14.0
const SKY_TURN := 25.0
## Tutti i cuori del gioco, anche quelli che il primo finale non conta.
const ALL_HEARTS := 4
## All'inizio si guarda in su, dove ci stanno tutte le costellazioni e il colosso ne copre il meno possibile.
## Alla fine il sole gli sorge accanto, e l'arco resta dietro i conti.
const NIGHT_VIEW := Vector3(12.0, 4.0, 27.0)
const NIGHT_TILT := 6.5
const DAWN_VIEW := Vector3(4.0, 4.9, 24.0)
const DAWN_TILT := 1.5

var _sky: StarField


func heading() -> String:
	return "Venne il mattino"


func stats() -> Dictionary:
	return {
		"Tempo": clock(GameState.play_time),
		"Cadute in battaglia": str(GameState.deaths),
		"Cuori antichi": "%d / %d" % [GameState.count_flags("heart"), ALL_HEARTS],
		"Stelle": "%d / %d" % [StarSky.lit(), StarSky.ids().size()],
		"Costellazioni": "%d / %d" % [StarSky.LIST.keys().filter(StarSky.is_complete).size(), StarSky.LIST.size()],
	}


## Le righe della scena: la prima di notte, le altre a sole sorto.
func lines() -> Array[String]:
	var all: Array[String] = ["%s aspettò il mattino." % Character.make(GameState.character).title, "E il mattino venne."]
	if StarSky.lit() == StarSky.ids().size():
		all.append("In cielo non manca più nessuna stella.")
	return all


func _ready() -> void:
	# Avviata da sola dall'editor non c'è una partita in memoria: tornando al fuoco ne scriverebbe una vuota su quella vera.
	if RoomManager.screen != self:
		GameState.save_enabled = false
	# Il cielo del mattino è chiaro: i numeri hanno bisogno di più buio dietro.
	_shade_reach = 1050.0
	super()


func _skips(event: InputEvent) -> bool:
	return super(event) or event.is_pressed() and (event is InputEventJoypadButton \
			or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)


func _play() -> void:
	Sound.music(&"ending", 2.5)
	_knight.change_model(Character.make(GameState.character).model)
	_knight.wear_stars(StarSky.is_complete("campana"))
	_knight.position.x = EDGE_X
	_knight.rotation.y = PI
	_knight.turn_to(PI)
	_sky = StarField.new()
	add_child(_sky)
	_backdrop.night = 1.0
	_backdrop.put_colossus_to_sleep(0.0)
	_camera.position = NIGHT_VIEW
	_camera.rotation_degrees.x = NIGHT_TILT

	var words := lines()
	_story = create_tween()
	_story.tween_interval(1.4)
	_say(words[0])
	_story.tween_property(_sky, "turn", SKY_TURN, DAWN_SECONDS).set_trans(Tween.TRANS_SINE)
	_story.parallel().tween_property(_camera, "position", DAWN_VIEW, DAWN_SECONDS).set_trans(Tween.TRANS_SINE)
	_story.parallel().tween_property(_camera, "rotation_degrees:x", DAWN_TILT, DAWN_SECONDS).set_trans(Tween.TRANS_SINE)
	# La notte se ne va piano: prima si guarda il cielo che gira, poi il sole.
	_story.parallel().tween_property(_backdrop, "night", 0.0, DAWN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_story.parallel().tween_property(_sky, "strength", 0.0, DAWN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_story.parallel().tween_property(_backdrop, "dawn", 1.0, DAWN_SECONDS * 0.5)
	_story.parallel().tween_callback(_backdrop.wake_colossus.bind(DAWN_SECONDS * 0.3)).set_delay(DAWN_SECONDS * 0.7)
	for text: String in words.slice(1):
		_say(text)
	_story.tween_callback(_show_panel)


func _settle() -> void:
	_sky.turn = SKY_TURN
	_sky.strength = 0.0
	_backdrop.night = 0.0
	_backdrop.dawn = 1.0
	_backdrop.wake_colossus(0.5)
	_camera.position = DAWN_VIEW
	_camera.rotation_degrees.x = DAWN_TILT


## L'alba è vista quando compaiono i conti: chi esce prima la può rifare. Aperta da sola non segna niente.
func _show_panel() -> void:
	super()
	if RoomManager.screen == self:
		GameState.set_flag(StarSky.DAWN)


func _fill_menu() -> void:
	back_button = _menu.add("Torna al fuoco", RoomManager.show_screen.bind("res://ui/another_night.tscn"))
