class_name TitleScreen
extends Node3D
## La prima schermata: il colosso davanti al sole che non tramonta mai.

const DRIFT := 2.6
const DRIFT_SECONDS := 70.0

var continue_button: Button
var new_button: Button
var cancel_button: Button
var confirm: Control

var _menu: Menu
var _sure: Menu
var _options: Options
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
	_build()


func _process(delta: float) -> void:
	_time += delta
	_camera.position = _start + Vector3(sin(_time * TAU / DRIFT_SECONDS) * DRIFT, sin(_time * 0.23) * 0.12, 0.0)


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# Un'ombra a sinistra: il testo si legge anche sul cielo chiaro.
	layer.add_child(Menu.shade(Control.PRESET_LEFT_WIDE, 760.0, 0.72))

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

	_menu = _column(layer, -330)
	continue_button = _menu.add("Continua", _continue)
	continue_button.visible = GameState.has_save()
	new_button = _menu.add("Nuova partita", _new)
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
	cancel_button = _sure.add("Annulla", func() -> void: _swap(_sure, _menu))
	_sure.add("Ricomincia da capo", _start_new)

	_options = Options.new()
	_place(_options, -330)
	_options.visible = false
	_options.closed.connect(_open.bind(false))
	layer.add_child(_options)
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


func _continue() -> void:
	if GameState.load_game():
		RoomManager.start_from_save()


func _new() -> void:
	if GameState.has_save():
		_swap(_menu, _sure)
	else:
		_start_new()


func _start_new() -> void:
	RoomManager.show_screen("res://ui/prologue.tscn")


func _open(options: bool) -> void:
	_swap(_menu if options else _options, _options if options else _menu)


func _swap(from: Menu, to: Menu) -> void:
	from.visible = false
	to.visible = true
	to.focus_first()
