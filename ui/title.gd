class_name TitleScreen
extends Node3D
## La prima schermata: il colosso davanti al sole che non tramonta mai, o al mattino per chi l'ha visto venire.

const DRIFT := 2.6
const DRIFT_SECONDS := 70.0
## Metri da lasciare a destra della figura: la freccia e un po' d'aria.
const RIGHT_SPACE := 2.4

var continue_button: Button
var new_button: Button
var arena_button: Button
var cancel_button: Button
var confirm_button: Button
var confirm: Control
## Avviso di codice non valido.
var code_notice: Label
## Con chi si riprende la partita.
var choice: CharacterChoice

var _menu: Menu
var _sure: Menu
var _options: Options
var _code_menu: Menu
var _code_field: LineEdit
## Cosa fare se si accetta di perdere la partita salvata, e da dove lo si è chiesto.
var _agreed: Callable
var _asked_from: Menu
var _time := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _start := _camera.position


func _ready() -> void:
	if RoomManager.screen == null:
		RoomManager.screen = self
	_camera.make_current()
	Sound.music(&"title", 2.5)
	Sound.set_echo(0.0)
	# Più a destra che nel gioco: a sinistra c'è il titolo.
	for sword: Node3D in $Backdrop.find_children("GiantSword", "Node3D", true, false):
		sword.position.x += 15.0
	var knight: CharacterVisual = $Knight
	knight.rotation.y = PI * 0.86
	knight.turn_to(PI * 0.86)
	# La partita si legge subito, per sapere chi c'è, ma riparte solo con "Continua".
	# Senza una partita quello che è rimasto in memoria non conta.
	if GameState.load_game():
		var free := Character.available()
		choice = CharacterChoice.new(knight, free, GameState.character)
		choice.show_locked(Character.ALL.keys().filter(func(id: String) -> bool: return id not in free))
		knight.wear_stars(StarSky.is_complete("campana"))
		if GameState.has_flag(StarSky.DAWN):
			($Backdrop as Backdrop).settle_dawn()
	else:
		choice = CharacterChoice.new(knight, [Character.FIRST], Character.FIRST)
	_build()


func _process(delta: float) -> void:
	_time += delta
	_camera.position = _start + Vector3(sin(_time * TAU / DRIFT_SECONDS) * _drift(), sin(_time * 0.23) * 0.12, 0.0)


## Quanto può oscillare la telecamera senza portare la figura e la sua freccia contro il bordo destro.
func _drift() -> float:
	var knight: Node3D = $Knight
	var screen := get_viewport().get_visible_rect().size
	var half_width := tan(deg_to_rad(_camera.fov / 2.0)) * screen.aspect() * (_start.z - knight.position.z)
	return clampf(half_width - (knight.position.x - _start.x) - RIGHT_SPACE, 0.0, DRIFT)


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# Un'ombra a sinistra: il testo si legge anche sul cielo chiaro. Quello del mattino lo è di più.
	layer.add_child(Menu.shade(Control.PRESET_LEFT_WIDE, 760.0, 0.86 if Backdrop.shown_dawn > 0.0 else 0.72))

	var name_label := Label.new()
	name_label.text = "Il tramonto\neterno"
	name_label.add_theme_font_size_override("font_size", 92)
	name_label.add_theme_constant_override("line_spacing", -18)
	name_label.add_theme_constant_override("outline_size", 10)
	name_label.position = Vector2(78, 58)
	layer.add_child(name_label)
	var line := ColorRect.new()
	line.color = Color(1, 0.72, 0.42, 0.9)
	line.position = Vector2(84, 290)
	line.size = Vector2(300, 2)
	layer.add_child(line)

	layer.add_child(choice)
	_menu = _column(layer, -330)
	_menu.visibility_changed.connect(func() -> void: choice.visible = _menu.visible)
	continue_button = _menu.add("Continua", _continue)
	continue_button.visible = GameState.has_save()
	if not choice.arrows.is_empty():
		_name_continue()
		choice.changed.connect(_name_continue)
	new_button = _menu.add("Nuova partita", _new)
	arena_button = _menu.add("Arena (prova)", func() -> void: RoomManager.show_screen("res://arena/arena.tscn"))
	_menu.add("Opzioni", _open.bind(true))
	# In un browser si chiude la pagina.
	if not OS.has_feature("web"):
		_menu.add("Esci", func() -> void:
			Sound.silence()
			get_tree().quit())

	_sure = _column(layer, -330)
	_sure.visible = false
	confirm = _sure
	var question := Label.new()
	question.text = "La partita salvata andrà persa."
	_sure.add_child(question)
	cancel_button = _sure.add("Annulla", func() -> void: _swap(_sure, _asked_from))
	confirm_button = _sure.add("", func() -> void: _agreed.call())

	_options = Options.new()
	_options.can_import = true
	_options.import_asked.connect(_ask_code)
	_place(_options, -330)
	_options.visible = false
	_options.closed.connect(_open.bind(false))
	layer.add_child(_options)
	_code_menu = _column(layer, -330)
	_code_menu.visible = false
	var request := Label.new()
	request.text = "Incolla il codice della partita."
	_code_menu.add_child(request)
	_code_field = LineEdit.new()
	_code_field.custom_minimum_size.x = 520
	_code_field.text_submitted.connect(try_code)
	_code_menu.add_child(_code_field)
	_code_menu.add("Riprendi", func() -> void: try_code(_code_field.text))
	_code_menu.add("Annulla", func() -> void: _swap(_code_menu, _options))
	code_notice = Label.new()
	code_notice.text = "Questo codice non è valido"
	code_notice.visible = false
	layer.add_child(code_notice)
	code_notice.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	code_notice.offset_left = 78
	code_notice.offset_top = -380
	layer.add_child(ScreenButton.new())
	_menu.focus_first()


func _column(layer: CanvasLayer, top: float) -> Menu:
	var menu := Menu.new()
	_place(menu, top)
	layer.add_child(menu)
	return menu


func _place(menu: Menu, top: float) -> void:
	menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	menu.offset_left = 78
	menu.offset_top = top


func _name_continue() -> void:
	continue_button.text = "Continua come %s" % Character.make(choice.chosen).title


func _continue() -> void:
	if not GameState.load_game():
		return
	# Si scrive subito: chi chiude il gioco un attimo dopo ritrova chi aveva scelto.
	if choice.chosen != GameState.character:
		GameState.character = choice.chosen
		GameState.save_game()
	RoomManager.start_from_save()


func _new() -> void:
	_replace_game(_menu, "Ricomincia da capo", _start_new)


## Fa `action`, chiedendo prima se c'è una partita che andrebbe persa.
func _replace_game(from: Menu, words: String, action: Callable) -> void:
	if not GameState.has_save():
		action.call()
		return
	_asked_from = from
	_agreed = action
	confirm_button.text = words
	_swap(from, _sure)


func _ask_code() -> void:
	if OS.has_feature("web"):
		var code := Options.browser_prompt("Incolla qui il codice della partita")
		if code != "":
			try_code(code)
		return
	_code_field.clear()
	_swap(_options, _code_menu)
	_code_field.grab_focus()


## Prima si guarda se il codice è buono, poi si chiede di perdere la partita che c'è.
func try_code(code: String) -> void:
	code_notice.visible = SaveCode.unpack(code).is_empty()
	if code_notice.visible:
		return
	_replace_game(_code_menu if _code_menu.visible else _options, "Riprendi da questo codice", func() -> void:
		if GameState.import_code(code):
			RoomManager.start_from_save())


func _start_new() -> void:
	RoomManager.show_screen("res://ui/prologue.tscn")


func _open(options: bool) -> void:
	_swap(_menu if options else _options, _options if options else _menu)


func _swap(from: Menu, to: Menu) -> void:
	code_notice.visible = false
	from.visible = false
	to.visible = true
	to.focus_first()
