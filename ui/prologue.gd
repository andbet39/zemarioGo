class_name Prologue
extends CanvasLayer
## Poche righe su fondo nero prima di cominciare. Un tasto qualsiasi le salta.

const LINES := [
	"Cent'anni fa il Re Aldric ebbe paura del buio.",
	"Ordinò al sole di non tramontare, e il sole obbedì.",
	"Da allora nessuno dorme. Nemmeno i morti.",
	"Tu sei Arthur, l'ultimo cavaliere. Porta la notte.",
]
const LINE_SECONDS := 3.0
const FADE_SECONDS := 1.1

var _over := false


## Le righe da mostrare.
func lines() -> Array[String]:
	return Array(LINES, TYPE_STRING, "", null)


## Dove si va quando sono finite.
func proceed() -> void:
	RoomManager.start_new_game()


func _ready() -> void:
	# Aperta da sola non c'è una partita in memoria: finite le righe ne scriverebbe una vuota su quella vera.
	if RoomManager.screen != self:
		GameState.save_enabled = false
	Sound.music(&"", 1.5)
	var back := ColorRect.new()
	back.color = Color(0.02, 0.01, 0.04)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 26)
	add_child(column)
	var tween := create_tween()
	tween.tween_interval(0.5)
	for text: String in lines():
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 34)
		label.modulate.a = 0.0
		column.add_child(label)
		tween.tween_property(label, "modulate:a", 1.0, FADE_SECONDS)
		tween.tween_interval(LINE_SECONDS - FADE_SECONDS)
	tween.tween_interval(0.8)
	tween.tween_callback(skip)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	if _over:
		return
	_over = true
	# Se la schermata sta ancora comparendo si aspetta che abbia finito.
	while RoomManager.transitioning:
		await get_tree().process_frame
	proceed()
