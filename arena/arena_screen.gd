extends CanvasLayer
## Vita, barra del boss, consigli, pausa e risultato.

const INK := Color(1.0, 0.86, 0.66)
const DARK := Color(0.05, 0.02, 0.09, 0.8)
const BAR := Vector2(560.0, 14.0)
const ArenaTouch := preload("res://arena/arena_touch.gd")
const KEYS := "WASD muoviti     J spada     K martello     Spazio schivata"
const FINGERS := "A sinistra ti muovi. A destra spada, martello e schivata"
const RULE := "Esci dai segni. Fai finire la carica contro una colonna."
const NAME := "Boss di prova"
## Prima che le voci si possano premere: chi sta ancora schivando non salta il risultato.
const HOLD_SECONDS := 0.45

var arena: Node3D

var _hearts := HeartRow.new()
var _bar := Control.new()
var _clock: Label
var _hint: Label
var _title: Label
var _lines: Label
var _shade := ColorRect.new()
var _life := 1.0
var _trail := 1.0
var _menu: Menu
## Le prime due voci cambiano fra pausa e risultato.
var _resume: Button
var _again: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hearts.position = Vector2(28, 24)
	_hearts.points = arena.hero.health.points
	_hearts.max_points = arena.hero.health.max_points
	add_child(_hearts)
	arena.hero.health.changed.connect(_hearts.show_life)
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	arena.boss.health.changed.connect(func(points: int, most: int) -> void: _life = float(points) / most)
	_label(NAME, 24, 0.0, 18.0)
	_clock = _label("", 24, 0.0, 18.0)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.offset_right = -28.0
	_hint = _label("", 24, 1.0, -96.0)
	_shade.color = Color(0.03, 0.01, 0.06, 0.62)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)
	_title = _label("", 72, 0.5, -170.0)
	_lines = _label("", 30, 0.5, -50.0)
	var fingers := ArenaTouch.new()
	fingers.arena = arena
	add_child(fingers)
	_menu = Menu.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.offset_left = -110.0
	_menu.offset_top = 80.0
	_menu.visible = false
	add_child(_menu)
	_resume = _menu.add("Riprendi", func() -> void: pause(false))
	_again = _menu.add("Ricomincia", func() -> void: arena.again.call_deferred())
	_menu.add("Torna al titolo", func() -> void:
		_menu.visible = false
		arena.leave())


func _label(text: String, points: int, anchor: float, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.09))
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchor_right = 1.0
	label.anchor_top = anchor
	label.anchor_bottom = anchor
	label.offset_top = y
	add_child(label)
	return label


func _process(delta: float) -> void:
	_trail = move_toward(_trail, _life, delta * 0.25)
	_bar.queue_redraw()
	_clock.text = _words(arena.time)
	# Con i tasti a schermo l'angolo è della pausa.
	_clock.offset_right = -120.0 if RoomManager.touch.in_use else -28.0
	if arena.time > 7.0:
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.0, delta)
	_hint.text = TouchPad.words(KEYS, FINGERS) + "\n" + RULE
	# Il telefono in verticale copre tutto con un avviso: lo scontro aspetta.
	if arena.fighting and not get_tree().paused and RoomManager.touch.in_use and TouchPad.is_upright(get_viewport().get_visible_rect().size):
		pause(true)


func _unhandled_input(event: InputEvent) -> void:
	var paused := get_tree().paused
	if arena.fighting and (event.is_action_pressed("pause") or paused and event.is_action_pressed("ui_cancel")):
		pause(not paused)
		get_viewport().set_input_as_handled()


func _draw_bar() -> void:
	var at := Vector2((_bar.size.x - BAR.x) / 2.0, 54.0)
	_bar.draw_rect(Rect2(at - Vector2.ONE * 3.0, BAR + Vector2.ONE * 6.0), DARK)
	_bar.draw_rect(Rect2(at, Vector2(BAR.x * _trail, BAR.y)), Color(1.0, 0.85, 0.6, 0.7))
	var tint := Color(1.0, 0.78, 0.25) if arena.boss.open else Color(0.86, 0.22, 0.2)
	_bar.draw_rect(Rect2(at, Vector2(BAR.x * _life, BAR.y)), tint)
	for i in [1, 2]:
		_bar.draw_rect(Rect2(at + Vector2(BAR.x * i / 3.0 - 1.0, 0.0), Vector2(2.0, BAR.y)), DARK)


func pause(on: bool) -> void:
	get_tree().paused = on
	_shade.visible = on
	_title.text = "Pausa" if on else ""
	_open_menu(on)


func _open_menu(on: bool) -> void:
	_menu.visible = on
	if on:
		_menu.focus_first()


func show_result(won: bool, record: float, best: bool) -> void:
	_hint.visible = false
	await get_tree().create_timer(1.1).timeout
	_shade.visible = true
	_title.text = "Vittoria" if won else "Sconfitta"
	var lines: Array[String] = ["Tempo  %s        Colpi subiti  %d" % [_words(arena.time), arena.hero.hits_taken]]
	if best:
		lines.append("Nuovo record!" if record > 0.0 else "Primo record!")
	elif record > 0.0:
		lines.append("Record  %s" % _words(record))
	if not won:
		lines.append("Al boss restava il %d%%" % ceili(100.0 * arena.boss.health.points / arena.boss.health.max_points))
	_lines.text = "\n".join(lines)
	_resume.visible = false
	_again.text = "Riprova"
	await get_tree().create_timer(HOLD_SECONDS).timeout
	_open_menu(true)


func _words(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
