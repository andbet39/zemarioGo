class_name Menu
extends VBoxContainer
## Colonna di pulsanti che si usa da tastiera, gamepad o mouse, con i suoi suoni.

var _quiet := true


func _init() -> void:
	add_theme_constant_override("separation", 4)


func add(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(func() -> void: Sound.play(&"ui_accept", -4.0, 0.0))
	button.pressed.connect(action)
	_wire(button)
	return button


## Una voce che si regola con sinistra e destra, da 0 a 10.
func add_level(text: String, value: float, changed: Callable) -> Button:
	var level := LevelButton.new()
	level.caption = text
	level.level = roundi(value * 10.0)
	level.changed = changed
	level.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wire(level)
	return level


## Mette il fuoco sul primo pulsante visibile, senza far rumore.
func focus_first() -> void:
	for button in get_children():
		if button is Button and button.visible:
			focus(button)
			break


## Mette il fuoco su un pulsante, senza far rumore.
func focus(button: Button) -> void:
	_quiet = true
	button.grab_focus()
	_quiet = false


func _wire(button: Button) -> void:
	button.focus_entered.connect(func() -> void:
		if not _quiet:
			Sound.play(&"ui_move", -10.0, 0.0))
	button.mouse_entered.connect(button.grab_focus)
	add_child(button)


## Un'ombra sfumata su un lato dello schermo, perché il testo si legga su qualunque sfondo.
static func shade(side: Control.LayoutPreset, reach: float, strength: float) -> TextureRect:
	var dark := Color(0.04, 0.012, 0.08, strength)
	var gradient := Gradient.new()
	gradient.set_color(0, dark)
	gradient.set_color(1, Color(dark, 0.0))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	var rect := TextureRect.new()
	rect.texture = fill
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(side)
	if side == Control.PRESET_BOTTOM_WIDE:
		fill.fill_from = Vector2(0, 1)
		fill.fill_to = Vector2(0, 0)
		rect.offset_top = -reach
	else:
		rect.offset_right = reach
	return rect


class LevelButton extends Button:
	var caption := ""
	var changed: Callable
	var level := 10:
		set(value):
			level = clampi(value, 0, 10)
			text = "%s   %s%s" % [caption, "•".repeat(level), "·".repeat(10 - level)]

	func _ready() -> void:
		level = level
		# Con il mouse: un clic alza, dopo il massimo si ricomincia da zero.
		pressed.connect(func() -> void: _change((level + 1) % 11))

	func _gui_input(event: InputEvent) -> void:
		for step: Array in [["ui_left", -1], ["ui_right", 1]]:
			if event.is_action_pressed(step[0], true):
				_change(level + step[1])
				accept_event()

	func _change(value: int) -> void:
		level = value
		changed.call(level / 10.0)
		Sound.play(&"ui_move", -6.0, 0.0)
