class_name Ending
extends Node3D
## Oltre il cancello. Se il Re è caduto il sole tramonta davvero; altrimenti resta dov'è.

const WALK_SECONDS := 4.4
const EDGE_X := 5.2
const SUNSET_SECONDS := 15.0
const EMBER := preload("res://assets/world/ember.glb")

var night_falls := false
## Porta nella notte. C'è solo se il Re è caduto.
var wait_button: Button
var restart_button: Button
var cancel_button: Button
var confirm_button: Button
var back_button: Button

## Fin dove arriva l'ombra dietro i conti.
var _shade_reach := 820.0
var _panel: Control
var _menu: Menu
var _sure: Menu
var _words: Label
var _story: Tween
var _over := false
var _time := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _knight: CharacterVisual = $Knight
@onready var _backdrop: Backdrop = $Backdrop


## "2:05"
static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


## Il titolo sopra i conti.
func heading() -> String:
	return "Venne la notte" if night_falls else "Il sole è ancora lì"


func stats() -> Dictionary:
	return {
		"Tempo": clock(GameState.play_time),
		"Cadute in battaglia": str(GameState.deaths),
		"Cuori antichi": "%d / %d" % [GameState.poc_hearts(), GameState.HEARTS],
		"Faville": "%d / %d" % [GameState.count_flags("ember/"), GameState.EMBERS],
	}


func _ready() -> void:
	# Aperta da sola non c'è una partita in memoria: i pulsanti ne scriverebbero una vuota su quella vera.
	if RoomManager.screen != self:
		GameState.save_enabled = false
	night_falls = GameState.has_flag("boss")
	_camera.make_current()
	Sound.set_echo(0.0)
	_build()
	_play()


func _process(delta: float) -> void:
	_time += delta


func _unhandled_input(event: InputEvent) -> void:
	# Chi arriva correndo ha ancora le dita sui tasti: all'inizio non si salta nulla.
	if _time > 2.0 and _skips(event):
		skip()


## Vero per i tasti, i pulsanti e i tocchi che saltano la scena.
func _skips(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("pause") or event is InputEventScreenTouch and event.pressed


## Salta alla fine della scena, con i conti e i pulsanti.
func skip() -> void:
	if _over:
		return
	_story.kill()
	_words.modulate.a = 0.0
	_settle()
	_show_panel()


## Come si trova tutto alla fine della scena, comunque ci si arrivi.
func _settle() -> void:
	_knight.position.x = EDGE_X
	_knight.set_base(&"Idle_A")
	_knight.turn_to(PI)
	_camera.position = _far_view()
	if night_falls:
		_backdrop.night = 1.0
		_backdrop.put_colossus_to_sleep(0.5)


## La scena, in `_story`: finisce mostrando i conti.
func _play() -> void:
	Sound.music(&"ending" if night_falls else &"title", 2.5)
	_knight.position.x = EDGE_X - 11.0
	_knight.set_facing(1)
	_knight.set_base(&"Walking_A")
	var near := Vector3(EDGE_X - 1.5, 3.4, 15.0)
	_camera.position = near - Vector3(5.0, 0.0, 0.0)
	_story = create_tween()
	_story.tween_property(_knight, "position:x", EDGE_X, WALK_SECONDS)
	_story.parallel().tween_property(_camera, "position", near, WALK_SECONDS + 0.6).set_trans(Tween.TRANS_SINE)
	_story.tween_callback(func() -> void:
		_knight.set_base(&"Idle_A")
		_knight.turn_to(PI))
	_story.tween_interval(1.4)
	if night_falls:
		_say("Il Re è caduto. Il suo ordine è caduto con lui.")
		_story.tween_property(_backdrop, "night", 1.0, SUNSET_SECONDS).set_trans(Tween.TRANS_SINE)
		_story.parallel().tween_property(_camera, "position", _far_view(), SUNSET_SECONDS).set_trans(Tween.TRANS_SINE)
		_story.parallel().tween_callback(_release_embers).set_delay(SUNSET_SECONDS * 0.45)
		_story.parallel().tween_callback(func() -> void: _backdrop.put_colossus_to_sleep(5.0)).set_delay(SUNSET_SECONDS * 0.7)
		_story.tween_interval(1.2)
		_say("E finalmente venne la notte.")
		_say("Tutte le faville sono tornate in cielo: domani sorgerà un sole nuovo." if GameState.count_flags("ember/") >= GameState.EMBERS else "Il colosso chiude gli occhi. Ora puoi dormire anche tu, Arthur.")
	else:
		_story.tween_property(_camera, "position", _far_view(), 6.0).set_trans(Tween.TRANS_SINE)
		_say("Il cancello è alle tue spalle. Ma il sole è ancora lì.")
		_say("Il Re siede ancora sul suo trono, sotto la terra.")
	_story.tween_callback(_show_panel)


func _far_view() -> Vector3:
	return Vector3(EDGE_X + 1.0, 5.4, 24.0)


func _say(text: String) -> void:
	_story.tween_callback(func() -> void: _words.text = text)
	_story.tween_property(_words, "modulate:a", 1.0, 0.9)
	_story.tween_interval(2.8)
	_story.tween_property(_words, "modulate:a", 0.0, 0.8)


## Le faville raccolte lasciano il cavaliere e salgono a fare le stelle.
func _release_embers() -> void:
	for i in GameState.count_flags("ember/"):
		var ember: Node3D = EMBER.instantiate()
		ember.position = _knight.position + Vector3(0.0, 1.6, 0.4)
		ember.scale = Vector3.ONE * 0.1
		add_child(ember)
		var side := lerpf(-9.0, 9.0, fposmod(i * 0.618, 1.0))
		var tween := create_tween().set_parallel()
		var wait := i * 0.25
		tween.tween_property(ember, "scale", Vector3.ONE * 0.75, 0.8).set_delay(wait)
		tween.tween_property(ember, "position:y", 15.0 + fposmod(i * 3.7, 5.0), 9.0).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_property(ember, "position:x", ember.position.x + side, 9.0).set_delay(wait).set_trans(Tween.TRANS_SINE)
		tween.tween_property(ember, "position:z", -16.0, 9.0).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_property(ember, "rotation:y", 14.0, 9.0).set_delay(wait)
		tween.tween_callback(func() -> void: Sound.play(&"ember", -14.0, 0.2)).set_delay(wait)


func _show_panel() -> void:
	if _over:
		return
	_over = true
	_panel.visible = true
	create_tween().tween_property(_panel, "modulate:a", 1.0, 1.0)
	_menu.focus_first()


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(Menu.shade(Control.PRESET_BOTTOM_WIDE, 190.0, 0.85))
	_words = Label.new()
	_words.add_theme_font_size_override("font_size", 36)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_words.offset_top = -84
	_words.modulate.a = 0.0
	layer.add_child(_words)

	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	_panel.modulate.a = 0.0
	layer.add_child(_panel)
	_panel.add_child(Menu.shade(Control.PRESET_LEFT_WIDE, _shade_reach, 0.88))
	var title := Label.new()
	title.text = heading()
	title.add_theme_font_size_override("font_size", 64)
	title.position = Vector2(78, 64)
	_panel.add_child(title)
	var table := GridContainer.new()
	table.columns = 2
	table.position = Vector2(84, 180)
	table.add_theme_constant_override("h_separation", 46)
	table.add_theme_constant_override("v_separation", 8)
	var numbers := stats()
	for key: String in numbers:
		for text: String in [key, numbers[key]]:
			var label := Label.new()
			label.text = text
			label.add_theme_font_size_override("font_size", 30)
			if text == key:
				label.modulate.a = 0.75
			table.add_child(label)
	_panel.add_child(table)
	_menu = _column()
	_panel.add_child(ScreenButton.new())
	_fill_menu()


## I pulsanti sotto i conti.
func _fill_menu() -> void:
	if night_falls:
		wait_button = _menu.add("Aspetta il mattino", RoomManager.show_screen.bind("res://ui/dawn.tscn"))
	else:
		back_button = _menu.add("Torna a cercare il Re", RoomManager.start_from_save)
	restart_button = _menu.add("Ricomincia da capo", func() -> void: _swap(_menu, _sure))
	_menu.add("Torna al titolo", RoomManager.show_title)
	# Di qui si prosegue verso la notte: ricominciare per sbaglio cancellerebbe tutto.
	_sure = _column()
	_sure.visible = false
	var question := Label.new()
	question.text = "La partita salvata andrà persa."
	_sure.add_child(question)
	cancel_button = _sure.add("Annulla", func() -> void: _swap(_sure, _menu))
	confirm_button = _sure.add("Ricomincia da capo", RoomManager.start_new_game)


func _column() -> Menu:
	var menu := Menu.new()
	menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	menu.offset_left = 78
	menu.offset_top = -250
	_panel.add_child(menu)
	return menu


func _swap(from: Menu, to: Menu) -> void:
	from.visible = false
	to.visible = true
	to.focus_first()
