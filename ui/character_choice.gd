class_name CharacterChoice
extends Control
## Chi riprende la partita, scelto nel titolo: veste la figura sulla riva e le mette accanto frecce, nome e comandi.
## Si cambia con sinistra e destra, oppure toccando le frecce.

signal changed

## Metri: dalla figura al centro di ogni freccia, e altezze da terra di frecce e scritte.
const ARROW_SIDE := 1.62
const ARROW_HEIGHT := 1.1
const WORDS_HEIGHT := 2.75
## Dove sta la prima sagoma, e di quanto si spostano a sinistra le altre. Accanto al fuoco una figura nera stona.
const SHADE_PLACE := Vector3(10.75, 0, -1.3)
const SHADE_STEP := 1.7
const SHADE_YAW := PI * 0.92
const SHADE_COLOR := Color(0.035, 0.02, 0.07)
const PREPARE_SECONDS := 0.4

## Chi si vede. Può essere un nome che questa versione non conosce: allora la figura è Arthur.
var chosen: String
## Sinistra e destra. Vuoto se non c'è niente da scegliere.
var arrows: Array[Button] = []
## Chi non è ancora libero: si vede solo la forma.
var shades: Array[CharacterVisual] = []

var _figure: CharacterVisual
var _ids: Array[String]
var _name: Label
var _controls: Label


func _init(figure: CharacterVisual, ids: Array[String], current: String) -> void:
	_figure = figure
	_ids = ids
	chosen = current
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ids.size() > 1:
		for way: int in [-1, 1]:
			var arrow := Arrow.new(way)
			arrow.pressed.connect(step.bind(way))
			add_child(arrow)
			arrows.append(arrow)
		_name = _label(34)
		_controls = _label(21)
	_dress()


## Disegna per un istante gli altri, minuscoli e dentro la figura, mentre lo schermo è ancora nero.
## Così il browser li prepara adesso e il primo cambio non fa scatti (come FxWarmup per i colpi).
func _ready() -> void:
	for id in _ids:
		if _ids.size() > 1 and id != Character.make(chosen).id:
			var other: Node3D = Character.make(id).model.instantiate()
			other.scale = Vector3.ONE * 0.001
			_figure.add_child(other)
			get_tree().create_timer(PREPARE_SECONDS).timeout.connect(other.queue_free)


## Passa al personaggio accanto: -1 a sinistra, 1 a destra. In fondo all'elenco si ricomincia.
func step(way: int) -> void:
	# Mentre la partita parte si è già scelto.
	if RoomManager.transitioning:
		return
	var shown := Character.make(chosen).id
	chosen = _ids[posmod(_ids.find(shown) + way, _ids.size())]
	_dress()
	Sound.play(&"ui_move", -6.0, 0.0)
	changed.emit()


## Mette sulla riva le sagome di `ids`, accanto alla figura.
func show_locked(ids: Array[String]) -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = SHADE_COLOR
	for id in ids:
		var shade := CharacterVisual.new()
		shade.model = Character.make(id).model
		shade.position = SHADE_PLACE + Vector3.LEFT * SHADE_STEP * shades.size()
		_figure.add_sibling(shade)
		shade.rotation.y = SHADE_YAW
		shade.turn_to(SHADE_YAW)
		for mesh: MeshInstance3D in shade.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = ink
		shades.append(shade)


func _dress() -> void:
	var character := Character.make(chosen)
	_figure.change_model(character.model)
	if _name != null:
		_name.text = character.title
		_controls.text = character.controls


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 9)
	add_child(label)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if arrows.is_empty() or not is_visible_in_tree():
		return
	# La levetta tenuta di lato manda molti eventi: conta solo quello che la fa scattare.
	if Input.is_action_just_pressed_by_event(&"ui_left", event):
		step(-1)
	elif Input.is_action_just_pressed_by_event(&"ui_right", event):
		step(1)


## La telecamera del titolo si muove piano: frecce e scritte seguono la figura.
func _process(_delta: float) -> void:
	if arrows.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	var ground := _figure.global_position
	for i in arrows.size():
		var beside := ground + Vector3(ARROW_SIDE * (-1 if i == 0 else 1), ARROW_HEIGHT, 0)
		_put(arrows[i], camera.unproject_position(beside) - Vector2(0, arrows[i].size.y / 2.0))
	var above := camera.unproject_position(ground + Vector3.UP * WORDS_HEIGHT)
	_put(_name, above - Vector2(0, 84))
	_put(_controls, above - Vector2(0, 38))
	# I tasti non servono a chi gioca con le dita, nemmeno prima che tocchi lo schermo.
	_controls.visible = not (RoomManager.touch.in_use or DisplayServer.is_touchscreen_available())


## Centra `piece` sotto il punto `top`, senza uscire dallo schermo: su quelli stretti la figura arriva quasi al bordo.
func _put(piece: Control, top: Vector2) -> void:
	piece.reset_size()
	piece.position = (top - Vector2(piece.size.x / 2.0, 0)).clamp(Vector2.ZERO, size - piece.size)


## Un triangolo su un tondo scuro, da toccare con il mouse o con il dito.
class Arrow:
	extends Button

	const SIDE := 76.0

	var _way: int


	func _init(way: int) -> void:
		_way = way
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(SIDE, SIDE)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())


	func _draw() -> void:
		var bright := is_hovered() or button_pressed
		var middle := size / 2.0
		draw_circle(middle, 28.0, Color(TouchPad.SHADE, 0.6 if bright else 0.42))
		draw_colored_polygon([
			middle + Vector2(14 * _way, 0), middle + Vector2(-8 * _way, -15), middle + Vector2(-8 * _way, 15),
		], Color(TouchPad.INK, 1.0 if bright else 0.85))
