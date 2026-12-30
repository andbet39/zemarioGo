class_name PauseMenu
extends CanvasLayer
## Il gioco fermo e scurito: mappa, comandi, opzioni e, di notte, il cielo.

const CONTROLS := "A D  muoviti     Spazio  salta     "
const PAD_CONTROLS := "gamepad:  levetta  ·  A  ·  X  ·  Y"

var resume_button: Button
var title_button: Button
## Verso la mappa del regno, accanto a un fuoco.
var travel_button: Button
## Verso la mappa del regno, da dentro una missione.
var leave_button: Button
## Verso la pagina delle costellazioni, di notte.
var sky_button: Button
var sky_page: SkyPage
## Verso l'alba, accanto a un fuoco, quando il cielo è pronto.
var dawn_button: Button

## Passa a un compagno liberato, accanto a un fuoco.
var character_button: Button

var _menu: Menu
var _options: Options


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.015, 0.08, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	create_tween().tween_property(shade, "color:a", 0.78, 0.15)

	var heading := Label.new()
	heading.text = "Pausa"
	heading.add_theme_font_size_override("font_size", 54)
	heading.position = Vector2(84, 64)
	add_child(heading)

	_menu = Menu.new()
	_menu.position = Vector2(80, 190)
	add_child(_menu)
	resume_button = _menu.add("Riprendi", _close)
	var mission := Places.of_room(RoomManager.current_room.scene_file_path)
	var next := _next_character()
	character_button = _menu.add("Gioca con %s" % Character.make(next).title, _change_character.bind(next))
	character_button.visible = next != GameState.character and RoomManager.near_fire()
	travel_button = _menu.add("Viaggia", _go_to_realm)
	travel_button.visible = mission == "" and Places.can_travel("regno") and RoomManager.near_fire()
	leave_button = _menu.add("Lascia la missione", _go_to_realm)
	leave_button.visible = mission != ""
	sky_button = _menu.add("Il cielo", _open_sky)
	sky_button.visible = Backdrop.night_in(RoomManager.current_room)
	dawn_button = _menu.add("Aspetta l'alba", _wait_for_dawn)
	dawn_button.visible = StarSky.dawn_ready() and RoomManager.near_fire()
	_menu.add("Opzioni", _open_options)
	title_button = _menu.add("Torna al titolo", _leave)

	_options = Options.new()
	_options.position = _menu.position
	_options.visible = false
	_options.closed.connect(_close_options)
	add_child(_options)

	_add_map(mission)
	_add_controls()
	sky_page = SkyPage.new()
	sky_page.visible = false
	sky_page.closed.connect(_close_sky)
	add_child(sky_page)
	add_child(ScreenButton.new())

	_menu.focus_first()
	Sound.play(&"ui_accept", -8.0, 0.0)


func _add_map(mission: String) -> void:
	var map: WorldMap = WorldMap.new() if mission == "" else MissionMap.new(mission)
	map.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	map.offset_left = -WorldMap.SIZE.x * WorldMap.CELL - 60
	map.offset_top = -WorldMap.SIZE.y * WorldMap.CELL / 2.0 - 30
	add_child(map)

	var found := Label.new()
	# Nelle missioni contano i bracieri; nel vecchio mondo le faville, che di notte sono stelle.
	var count := "Faville  %d / %d" % [GameState.count_flags("ember/"), GameState.EMBERS]
	if Backdrop.is_night():
		count = "Stelle  %d / %d" % [StarSky.lit(), StarSky.ids().size()]
	if map is MissionMap:
		count = "Bracieri  %d / %d" % [map.lit(), map.total()]
	found.text = "%s        Tempo  %s" % [count, Ending.clock(GameState.play_time)]
	found.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	found.offset_left = map.offset_left
	found.offset_top = map.offset_top + WorldMap.SIZE.y * WorldMap.CELL + 26
	add_child(found)


func _add_controls() -> void:
	var controls := Label.new()
	controls.visible = not RoomManager.touch.in_use
	controls.text = CONTROLS + RoomManager.hero.character.controls + "\n" + PAD_CONTROLS
	controls.add_theme_font_size_override("font_size", 21)
	controls.modulate.a = 0.75
	controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 84
	controls.offset_top = -96
	add_child(controls)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _options.visible:
			_close_options()
		elif sky_page.visible:
			_close_sky()
		else:
			_close()


func _close() -> void:
	RoomManager.resume()


## Il prossimo fra quelli che si possono scegliere; lo stesso, se è solo.
func _next_character() -> String:
	var ids := Character.available()
	return ids[(ids.find(GameState.character) + 1) % ids.size()]


func _change_character(id: String) -> void:
	RoomManager.resume()
	GameState.set_flag(Checkpoint.KNOWS_CHANGE)
	RoomManager.change_character(id)


func _go_to_realm() -> void:
	RoomManager.resume()
	RoomManager.open_realm()


func _wait_for_dawn() -> void:
	RoomManager.resume()
	RoomManager.wait_for_dawn()


func _leave() -> void:
	GameState.save_game()
	RoomManager.resume()
	RoomManager.show_title()


func _open_options() -> void:
	_menu.visible = false
	_options.visible = true
	_options.focus_first()


func _close_options() -> void:
	_options.visible = false
	_menu.visible = true
	_menu.focus_first()


func _open_sky() -> void:
	_menu.visible = false
	sky_page.visible = true
	sky_page.focus_first()


func _close_sky() -> void:
	sky_page.visible = false
	_menu.visible = true
	_menu.focus(sky_button)
