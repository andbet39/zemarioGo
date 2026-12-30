class_name Hud
extends CanvasLayer
## Tutto ciò che si vede sopra il gioco: vita, armi, suggerimenti, iscrizioni, nomi dei luoghi, vita del boss.

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzàèéìòùÈ0123456789.,:;'!?()/·«» "
const HINT_SECONDS := 4.0
const TITLE_SECONDS := 2.6

var hearts: HeartRow
var kit: KitIcons
var gauge: WaterGauge

var _vignette: ShaderMaterial
var _hint: PanelContainer
var _hint_label: Label
var _hint_left := 0.0
var _lore: Control
var _lore_label: Label
var _lore_text := ""
var _title: Control
var _title_label: Label
var _title_tween: Tween
var _boss: Control
var _boss_name: Label
var _boss_bar: ColorRect
var _boss_ghost: ColorRect
var _hero: Hero


func _ready() -> void:
	layer = 40
	_build()


func follow(hero: Hero) -> void:
	_hero = hero
	RoomManager.touch.changed.connect(_make_room_for_fingers)
	_make_room_for_fingers()
	hero.health.changed.connect(_on_life)
	hero.hurt.connect(_on_hurt)
	_on_life(hero.health.points, hero.health.max_points)
	GameState.flag_set.connect(func(_id: String) -> void: kit.refresh())
	kit.refresh()


## Con i tasti a schermo le iscrizioni si stringono per stare in mezzo.
func _make_room_for_fingers() -> void:
	_lore_label.custom_minimum_size.x = 540 if RoomManager.touch.in_use else 760
	_lore.reset_size()
	_lore.offset_left = 0.0
	_lore.offset_right = 0.0
	kit.queue_redraw()


func show_hint(text: String) -> void:
	_hint_label.text = text
	_hint_left = HINT_SECONDS


func hide_hint() -> void:
	_hint_left = 0.0


func hint_text() -> String:
	return _hint_label.text if _hint_left > 0.0 else ""


func show_lore(text: String) -> void:
	_lore_text = text
	_lore_label.text = text


func lore_text() -> String:
	return _lore_text


## Il nome del luogo, grande, quando ci si arriva.
func show_title(text: String) -> void:
	_title_label.text = text
	if _title_tween != null:
		_title_tween.kill()
	_title.modulate.a = 0.0
	_title_label.add_theme_constant_override("outline_size", 10)
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "modulate:a", 1.0, 0.8).set_delay(0.3)
	_title_tween.tween_property(_title, "modulate:a", 0.0, 1.2).set_delay(TITLE_SECONDS)


func show_boss(title: String, health: Health) -> void:
	_boss_name.text = title
	_boss.visible = true
	_boss.modulate.a = 0.0
	create_tween().tween_property(_boss, "modulate:a", 1.0, 0.8)
	_boss_bar.size.x = 0.0
	_boss_ghost.size.x = 0.0
	create_tween().tween_property(_boss_bar, "size:x", 520.0, 1.0)
	create_tween().tween_property(_boss_ghost, "size:x", 520.0, 1.0)
	health.changed.connect(_on_boss_life)


func hide_boss() -> void:
	if _boss.visible:
		var tween := create_tween()
		tween.tween_property(_boss, "modulate:a", 0.0, 0.8)
		tween.tween_callback(_boss.hide)


func is_boss_shown() -> bool:
	return _boss.visible


## L'indicatore dell'acqua: solo nelle stanze della città.
func show_gauge(on: bool) -> void:
	gauge.visible = on


## Pulisce ciò che riguarda la stanza appena lasciata.
func clear_room() -> void:
	show_lore("")
	show_gauge(false)
	_boss.visible = false


func _process(delta: float) -> void:
	_hint_left = maxf(_hint_left - delta, 0.0)
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_left > 0.0 and _lore_text == "" else 0.0, delta * 3.0)
	_lore.modulate.a = move_toward(_lore.modulate.a, 1.0 if _lore_text != "" else 0.0, delta * 3.0)
	var hurt: float = _vignette.get_shader_parameter("hurt")
	if hurt > 0.0:
		_vignette.set_shader_parameter("hurt", maxf(hurt - delta * 2.2, 0.0))


func _on_life(points: int, max_points: int) -> void:
	hearts.show_life(points, max_points)
	gauge.position.x = hearts.position.x + max_points / 2 * HeartRow.STEP + 16.0
	_vignette.set_shader_parameter("weak", 1.0 if points in [1, 2] else 0.0)


func _on_hurt() -> void:
	_vignette.set_shader_parameter("hurt", 1.0)


func _on_boss_life(points: int, max_points: int) -> void:
	var width := 520.0 * points / max_points
	create_tween().tween_property(_boss_bar, "size:x", width, 0.1)
	create_tween().tween_property(_boss_ghost, "size:x", width, 0.6).set_delay(0.35)


func _build() -> void:
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://ui/vignette.gdshader")
	_vignette.set_shader_parameter("hurt", 0.0)
	var shade := ColorRect.new()
	shade.material = _vignette
	_full(shade)
	add_child(shade)

	hearts = HeartRow.new()
	hearts.position = Vector2(30, 26)
	add_child(hearts)
	kit = KitIcons.new()
	kit.position = Vector2(32, 78)
	add_child(kit)
	gauge = WaterGauge.new()
	gauge.position = Vector2(0, 26)
	gauge.visible = false
	add_child(gauge)

	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", _panel(Color(0.06, 0.03, 0.1, 0.78), 22, 10))
	_hint.modulate.a = 0.0
	_hint_label = Label.new()
	_hint.add_child(_hint_label)
	_bottom(_hint, -92)
	add_child(_hint)

	_lore = PanelContainer.new()
	_lore.add_theme_stylebox_override("panel", _panel(Color(0.04, 0.02, 0.07, 0.72), 46, 20))
	_lore.modulate.a = 0.0
	_lore_label = Label.new()
	_lore_label.custom_minimum_size.x = 760
	_lore_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lore_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.72))
	_lore.add_child(_lore_label)
	_bottom(_lore, -46)
	add_child(_lore)

	_title = VBoxContainer.new()
	(_title as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.offset_top = 150
	_title.modulate.a = 0.0
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 58)
	_title.add_child(_title_label)
	var line := ColorRect.new()
	line.color = Color(1, 0.72, 0.42, 0.9)
	line.custom_minimum_size = Vector2(260, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title.add_child(line)
	add_child(_title)

	_boss = Control.new()
	_boss.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss.offset_left = -260
	_boss.offset_top = -86
	_boss.visible = false
	_boss_name = Label.new()
	_boss_name.position = Vector2(0, -2)
	_boss.add_child(_boss_name)
	var back := _bar(Color(0.05, 0.02, 0.08, 0.85), Vector2(-4, 34), Vector2(528, 18))
	_boss.add_child(back)
	_boss_ghost = _bar(Color(1, 0.86, 0.66), Vector2(0, 38), Vector2(520, 10))
	_boss.add_child(_boss_ghost)
	_boss_bar = _bar(Color(0.35, 0.82, 0.9), Vector2(0, 38), Vector2(520, 10))
	_boss.add_child(_boss_bar)
	add_child(_boss)
	_prepare_letters()


## Disegna una volta, quasi invisibili, tutte le lettere nelle misure che si useranno:
## prepararle mentre si gioca costerebbe un fotogramma lungo.
func _prepare_letters() -> void:
	var sheet := Control.new()
	sheet.modulate.a = 0.004
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for size: Vector2i in [Vector2i(26, 6), Vector2i(58, 10)]:
		var label := Label.new()
		label.text = LETTERS
		label.add_theme_font_size_override("font_size", size.x)
		label.add_theme_constant_override("outline_size", size.y)
		sheet.add_child(label)
	add_child(sheet)
	sheet.create_tween().tween_callback(sheet.queue_free).set_delay(0.5)


func _bar(color: Color, at: Vector2, size: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = at
	bar.size = size
	return bar


func _bottom(control: Control, offset: float) -> void:
	control.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.offset_bottom = offset
	control.offset_top = offset


func _panel(color: Color, wide: float, tall: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color(1, 0.72, 0.42, 0.55)
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.content_margin_left = wide
	box.content_margin_right = wide
	box.content_margin_top = tall
	box.content_margin_bottom = tall
	return box


static func _full(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
