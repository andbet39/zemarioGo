extends CanvasLayer
## Vita, furia, barra del boss, serie, numeri dei colpi, parole grandi, pausa e risultato.
## Sotto a tutto l'obiettivo: colori che si separano, onda che piega l'immagine, grigio quando si perde.

const INK := Color(1.0, 0.86, 0.66)
const DARK := Color(0.05, 0.02, 0.09, 0.82)
const BAR := Vector2(600.0, 16.0)
const ArenaTouch := preload("res://arena/arena_touch.gd")
const LENS := preload("res://arena/fx/lens.gdshader")
const VEIL := preload("res://arena/fx/veil.gdshader")
const KEYS := "WASD muoviti     J spada, tieni premuto     K martello     Spazio schivata"
const FINGERS := "A sinistra ti muovi. A destra spada, martello e schivata"
const RULE := "Esci dai segni rossi. Il martello lancia gli scheletri addosso al boss."
const WORDS := {8: "Niente male", 16: "Feroce", 28: "Spietato", 45: "Inarrestabile", 70: "Leggenda"}
const RANK_TINTS := {"S": Color(1.0, 0.82, 0.3), "A": Color(0.55, 0.85, 1.0), "B": Color(0.75, 0.95, 0.65), "C": Color(0.8, 0.75, 0.85)}
## Prima che le voci si possano premere: chi sta ancora schivando non salta il risultato.
const HOLD_SECONDS := 0.45
## Un corpo solo per tutte le scritte disegnate, poi si scala: nel browser ogni corpo nuovo costa uno scatto.
const TYPE := 64
const NUMBER_SECONDS := 0.75

var arena: Node3D

var _hearts := HeartRow.new()
var _hud := Control.new()
var _hint: Label
var _title: Label
var _lines: Label
var _shade := ColorRect.new()
var _lens := ColorRect.new()
var _veil := ColorRect.new()
var _glass := ShaderMaterial.new()
var _edge := ShaderMaterial.new()
var _font: Font
var _menu: Menu
## Le prime due voci cambiano fra pausa e risultato.
var _resume: Button
var _again: Button

var _life := 1.0
var _trail := 1.0
var _begun := -1.0
var _numbers: Array[Dictionary] = []
var _word := ""
var _word_tint := INK
var _word_time := 9.0
var _word_seconds := 1.0
var _card := ""
var _card_time := 0.0
var _pop := 0.0
var _split := 0.0
var _flash_tint := Color.TRANSPARENT
var _flash_left := 0.0
var _flash_seconds := 1.0
var _wave := -1.0
var _gray := 0.0
var _gray_goal := 0.0
var _open := false
var _now := 0.0
var _result := {}
var _result_time := 0.0
var _warm := 4


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_lens()
	_font = ThemeDB.fallback_font
	_hearts.position = Vector2(28, 24)
	_hearts.points = arena.hero.health.points
	_hearts.max_points = arena.hero.health.max_points
	add_child(_hearts)
	arena.hero.health.changed.connect(_hearts.show_life)
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	arena.boss.health.changed.connect(func(points: int, most: int) -> void: _life = float(points) / most)
	_hint = _label("", 24, 1.0, -96.0)
	_hint.modulate.a = 0.0
	_shade.color = Color(0.03, 0.01, 0.06, 0.62)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)
	_title = _label("", 72, 0.5, -250.0)
	_lines = _label("", 28, 0.5, -20.0)
	_font = _title.get_theme_font("font")
	var over := Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_rank.bind(over))
	over.name = "Over"
	add_child(over)
	var fingers := ArenaTouch.new()
	fingers.arena = arena
	add_child(fingers)
	_menu = Menu.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.offset_left = -110.0
	_menu.offset_top = 110.0
	_menu.visible = false
	add_child(_menu)
	_resume = _menu.add("Riprendi", func() -> void: pause(false))
	_again = _menu.add("Ricomincia", func() -> void: arena.again.call_deferred())
	_menu.add("Torna al titolo", func() -> void:
		_menu.visible = false
		arena.leave())
	_hearts.visible = false


## L'obiettivo sta sotto le scritte e sopra il mondo.
func _build_lens() -> void:
	var under := CanvasLayer.new()
	under.layer = 5
	add_child(under)
	_glass.shader = LENS
	_lens.material = _glass
	_edge.shader = VEIL
	_veil.material = _edge
	for sheet: ColorRect in [_lens, _veil]:
		sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.add_child(sheet)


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


# --- Quello che chiede l'arena ---

func begin() -> void:
	_begun = 0.0
	_hearts.visible = true


func number(at: Vector3, value: int, big: bool, points := false) -> void:
	if _numbers.size() > 28:
		_numbers.pop_front()
	_numbers.append({"at": at, "text": str(value), "big": big, "points": points, "time": 0.0, "side": randf_range(-1.0, 1.0)})


func word(text: String, tint: Color, seconds: float) -> void:
	_word = text
	_word_tint = tint
	_word_time = 0.0
	_word_seconds = seconds


func title_card(text: String) -> void:
	_card = text
	_card_time = 0.0


func hide_card() -> void:
	_card = ""


func bump() -> void:
	_pop = 1.0
	if WORDS.has(arena.combo):
		word(WORDS[arena.combo], Color(1.0, 0.80, 0.35), 0.8)


func hurt() -> void:
	_split = 1.0
	flash(Color(0.9, 0.05, 0.05, 0.35), 0.25)


func flash(tint: Color, seconds: float) -> void:
	_flash_tint = tint
	_flash_left = seconds
	_flash_seconds = seconds


func ripple(at: Vector3) -> void:
	_wave = 0.0
	_split = maxf(_split, 0.7)
	var size := get_viewport().get_visible_rect().size
	var where: Vector2 = arena.camera.unproject_position(at) / size if not arena.camera.is_position_behind(at) else Vector2.ONE * 0.5
	_glass.set_shader_parameter("wave_at", where)
	_glass.set_shader_parameter("ratio", size.x / size.y)


func lose() -> void:
	_gray_goal = 0.85


func show_open(on: bool) -> void:
	_open = on


# --- Ogni fotogramma ---

func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.001)
	var paused := get_tree().paused
	if not paused:
		_now += real
		_trail = move_toward(_trail, _life, real * 0.22)
		_pop = maxf(_pop - real * 5.0, 0.0)
		_split = maxf(_split - real * 3.2, 0.0)
		_flash_left = maxf(_flash_left - real, 0.0)
		_gray = move_toward(_gray, _gray_goal, real * 0.8)
		_word_time += real
		_card_time += real
		if _wave >= 0.0:
			_wave += real * 1.6
			if _wave > 1.4:
				_wave = -1.0
		if _begun >= 0.0:
			_begun += real
		for i in range(_numbers.size() - 1, -1, -1):
			_numbers[i].time += real
			if _numbers[i].time > NUMBER_SECONDS:
				_numbers.remove_at(i)
	if not _result.is_empty():
		_result_time += real
	_glass.set_shader_parameter("split", _split * _split)
	_glass.set_shader_parameter("gray", _gray)
	_glass.set_shader_parameter("wave", _wave)
	_glass.set_shader_parameter("flash", Color(_flash_tint, _flash_tint.a * _flash_left / _flash_seconds))
	# I primi fotogrammi si vede comunque: prepara lo shader. Poi solo quando serve, che copiare lo schermo costa.
	_warm -= 1
	_lens.visible = _warm > 0 or _split > 0.0 or _gray > 0.0 or _wave >= 0.0 or _flash_left > 0.0
	var low: bool = arena.hero.health.points <= 3 and arena.fighting
	_edge.set_shader_parameter("danger", 1.0 if low else 0.0)
	_edge.set_shader_parameter("fury", 1.0 if arena.hero.is_fury_ready() and arena.fighting else 0.0)
	_edge.set_shader_parameter("now", _now)
	_hearts.visible = arena.fighting and not arena.boss.directed
	_hud.queue_redraw()
	(get_node("Over") as Control).queue_redraw()
	_hint.text = TouchPad.words(KEYS, FINGERS) + "\n" + RULE
	_hint.modulate.a = clampf(minf(_begun * 2.0, 9.0 - _begun), 0.0, 1.0) if _begun >= 0.0 and arena.fighting and not arena.boss.directed else 0.0
	# Il telefono in verticale copre tutto con un avviso: lo scontro aspetta.
	if arena.fighting and not paused and RoomManager.touch.in_use and TouchPad.is_upright(get_viewport().get_visible_rect().size):
		pause(true)


func _unhandled_input(event: InputEvent) -> void:
	var paused := get_tree().paused
	if arena.fighting and (event.is_action_pressed("pause") or paused and event.is_action_pressed("ui_cancel")):
		pause(not paused)
		get_viewport().set_input_as_handled()


## Una scritta con il bordo, alta `size` pixel, con il centro (o il lato) in `at`.
func _write(on: Control, text: String, at: Vector2, size: float, tint: Color, align := 0.5, turn := 0.0) -> void:
	if tint.a <= 0.01 or size < 1.0:
		return
	var k := size / TYPE
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE).x
	on.draw_set_transform(at, turn, Vector2.ONE * k)
	var from := Vector2(-wide * align, TYPE * 0.35)
	on.draw_string_outline(_font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE, 18, Color(0.05, 0.02, 0.09, tint.a * 0.9))
	on.draw_string(_font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE, tint)
	on.draw_set_transform(Vector2.ZERO)


func _bar(at: Vector2, size: Vector2, full: float, tint: Color, ghost := -1.0) -> void:
	_hud.draw_rect(Rect2(at - Vector2.ONE * 3.0, size + Vector2.ONE * 6.0), DARK)
	if ghost > full:
		_hud.draw_rect(Rect2(at, Vector2(size.x * ghost, size.y)), Color(1.0, 0.88, 0.62, 0.75))
	_hud.draw_rect(Rect2(at, Vector2(size.x * full, size.y)), tint)
	_hud.draw_rect(Rect2(at, Vector2(size.x * full, size.y * 0.35)), Color(1.0, 1.0, 1.0, 0.18))


func _draw_hud() -> void:
	var size := _hud.size
	for one in _numbers:
		_draw_number(one)
	if _begun >= 0.0 and arena.fighting:
		_draw_boss(size)
		_draw_fury()
		_draw_combo(size)
	_draw_words(size)


func _draw_number(one: Dictionary) -> void:
	var camera: Camera3D = arena.camera
	if camera.is_position_behind(one.at):
		return
	var t: float = one.time / NUMBER_SECONDS
	var at := camera.unproject_position(one.at) + Vector2(one.side * 46.0 * t, -84.0 * (1.0 - pow(1.0 - t, 2.5)))
	var pop := 1.0 + 1.1 * maxf(1.0 - t * 7.0, 0.0)
	var tint := Color(1.0, 0.80, 0.25) if one.big else Color(1.0, 1.0, 1.0)
	if one.points:
		tint = Color(0.60, 0.88, 1.0)
	tint.a = 1.0 - smoothstep(0.6, 1.0, t)
	_write(_hud, one.text, at, (46.0 if one.big else (22.0 if one.points else 30.0)) * pop, tint, 0.5, one.side * 0.12)


func _draw_boss(size: Vector2) -> void:
	var wide := minf(BAR.x, size.x - 640.0)
	var at := Vector2((size.x - wide) / 2.0, 50.0)
	var boss: Node3D = arena.boss
	_write(_hud, boss.NAME, Vector2(size.x / 2.0, 28.0), 26.0, INK)
	var beat := 0.5 + 0.5 * sin(_now * 14.0)
	var tint := Color(1.0, 0.75, 0.2).lerp(Color.WHITE, beat * 0.4) if _open else Color(0.90, 0.20, 0.12)
	_bar(at, Vector2(wide, BAR.y), _life, tint, _trail)
	for i in [1, 2]:
		_hud.draw_rect(Rect2(at + Vector2(wide * i / 3.0 - 1.5, -3.0), Vector2(3.0, BAR.y + 6.0)), Color(0.05, 0.02, 0.09))
	# La guardia: si svuota a colpi, poi crolla.
	var most: float = boss.GUARD * (1.0 + 0.25 * (boss.phase - 1))
	var guard: float = 0.0 if _open else clampf(boss.guard / most, 0.0, 1.0)
	_bar(at + Vector2(wide * 0.2, BAR.y + 9.0), Vector2(wide * 0.6, 6.0), guard, Color(0.95, 0.88, 0.70))
	if _open:
		_write(_hud, "Danni doppi!", Vector2(size.x / 2.0, at.y + 52.0), 28.0 + 4.0 * beat, Color(1.0, 0.82, 0.3))


func _draw_fury() -> void:
	var hero: Node3D = arena.hero
	var full: float = hero.fury / hero.FULL_FURY
	var ready: bool = hero.is_fury_ready()
	var beat := 0.5 + 0.5 * sin(_now * 9.0)
	var tint := Color(0.25, 0.62, 1.0).lerp(Color(0.85, 0.97, 1.0), beat if ready else 0.0)
	_bar(Vector2(30.0, 76.0), Vector2(218.0, 12.0), full, tint)
	if ready:
		_write(_hud, TouchPad.words("K  Furia!", "Martello: Furia!"), Vector2(30.0, 110.0), 26.0 + 3.0 * beat, Color(0.72, 0.93, 1.0), 0.0)


func _draw_combo(size: Vector2) -> void:
	var right := size.x - 30.0
	# Con i tasti a schermo l'angolo è della pausa.
	var top := 26.0 if not RoomManager.touch.in_use else 120.0
	_write(_hud, str(arena.score), Vector2(right, top + 6.0), 30.0, INK, 1.0)
	_write(_hud, _words(arena.time), Vector2(right, top + 36.0), 20.0, Color(INK, 0.75), 1.0)
	if arena.combo < 2:
		return
	var heat := clampf(arena.combo / 45.0, 0.0, 1.0)
	var tint := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.62, 0.15), heat)
	var grow := 1.0 + _pop * 0.45
	_write(_hud, "%d" % arena.combo, Vector2(right - 54.0, top + 100.0), (56.0 + 26.0 * heat) * grow, tint, 1.0, -0.06)
	_write(_hud, "colpi", Vector2(right, top + 112.0), 20.0, tint, 1.0)
	_write(_hud, "x%d" % arena._worth(), Vector2(right, top + 88.0), 26.0, Color(1.0, 0.85, 0.4), 1.0)
	_hud.draw_rect(Rect2(Vector2(right - 150.0, top + 144.0), Vector2(150.0 * clampf(arena._combo_left / arena.COMBO_SECONDS, 0.0, 1.0), 4.0)), tint)


func _draw_words(size: Vector2) -> void:
	if _card != "" and _card_time < 2.6:
		var t := _card_time
		var shown := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(2.1, 2.6, t))
		var slide := 40.0 * exp(-t * 7.0)
		var mid := Vector2(size.x / 2.0, size.y * 0.80)
		_hud.draw_rect(Rect2(0.0, mid.y - 62.0 * shown, size.x, 124.0 * shown), Color(0.03, 0.01, 0.05, 0.66 * shown))
		for y: float in [-62.0, 62.0]:
			_hud.draw_rect(Rect2(size.x * 0.5 * (1.0 - shown), mid.y + y * shown - 1.5, size.x * shown, 3.0), Color(1.0, 0.45, 0.12, shown))
		_write(_hud, _card.to_upper(), mid + Vector2(slide, 0.0), 62.0 + 40.0 * exp(-t * 11.0), Color(1.0, 0.80, 0.52, shown))
	if _word_time < _word_seconds:
		var t := _word_time / _word_seconds
		var tint := _word_tint.lerp(Color.WHITE, maxf(1.0 - t * 5.0, 0.0))
		tint.a = 1.0 - smoothstep(0.7, 1.0, t)
		_write(_hud, _word, Vector2(size.x / 2.0, size.y * 0.27), 58.0 * (1.0 + 1.2 * exp(-_word_time * 16.0)) + 6.0 * t, tint, 0.5, -0.025)


func _draw_rank(on: Control) -> void:
	if _result.is_empty() or not _result.won or not _shade.visible:
		return
	var t := _result_time
	if t <= 0.0:
		return
	var tint: Color = RANK_TINTS[_result.rank]
	var at := Vector2(on.size.x / 2.0, on.size.y / 2.0 - 100.0)
	var hit := smoothstep(0.25, 0.42, t)
	_write(on, _result.rank, at, 150.0 * (1.0 + 2.6 * (1.0 - hit)), Color(tint, hit), 0.5, -0.10 * hit)


# --- Pausa e risultato ---

func pause(on: bool) -> void:
	# In pausa il tempo è quello vero: il rallentatore riprende dopo.
	Engine.time_scale = 1.0
	get_tree().paused = on
	_shade.visible = on
	_title.text = "Pausa" if on else ""
	_open_menu(on)


func _open_menu(on: bool) -> void:
	_menu.visible = on
	if on:
		_menu.focus_first()


func show_result(won: bool, result: Dictionary, wait: float) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	_result = result
	_result_time = 0.0
	_shade.visible = true
	_shade.color.a = 0.42 if won else 0.62
	_title.text = "Vittoria" if won else "Sconfitta"
	var lines: Array[String] = ["%d punti" % arena.score, "Tempo %s     Abbattuti %d     Serie %d" % [_words(arena.time), arena.kills, arena.best_combo]]
	if result.best:
		lines.append("Nuovo record!" if result.old > 0 else "Primo record!")
	elif result.old > 0:
		lines.append("Record %d" % result.old)
	if not won:
		lines.append("Al boss restava il %d%%" % ceili(100.0 * arena.boss.health.points / arena.boss.health.max_points))
	_lines.text = "\n".join(lines)
	if not won:
		_title.offset_top = -190.0
		_lines.offset_top = -70.0
	_resume.visible = false
	_again.text = "Riprova"
	if won:
		await get_tree().create_timer(0.42, true, false, true).timeout
		Sound.play(&"slam", -4.0)
		arena.camera.shake(0.5)
	await get_tree().create_timer(HOLD_SECONDS, true, false, true).timeout
	_open_menu(true)


func _words(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
