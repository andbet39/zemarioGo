class_name Options
extends Menu
## Volumi, schermo intero e codice della partita, dentro il titolo o la pausa.

signal closed
## Chi gioca vuole riprendere da un codice: ci pensa il titolo.
signal import_asked

const COPY := "Copia il codice della partita"
const COPIED := "Codice copiato"

## Vero solo nel titolo: a metà partita non si cambia partita.
var can_import := false
var copy_button: Button
var import_button: Button

var _screen: Button


func _ready() -> void:
	add_level("Musica  ", Settings.volume("Music"), func(value: float) -> void: Settings.set_volume("Music", value))
	add_level("Effetti  ", Settings.volume("Effects"), func(value: float) -> void: Settings.set_volume("Effects", value))
	_screen = add("", Settings.toggle_fullscreen)
	_process(0.0)
	_screen.visible = Settings.can_go_fullscreen()
	copy_button = add(COPY, _copy)
	copy_button.visible = not can_import or GameState.has_save()
	import_button = add("Riprendi da un codice", func() -> void: import_asked.emit())
	import_button.visible = can_import
	visibility_changed.connect(func() -> void: copy_button.text = COPY)
	add("Indietro", func() -> void: closed.emit())


## Lo schermo cambia anche da fuori: pulsante nell'angolo, tasti del browser o del sistema.
func _process(_delta: float) -> void:
	_screen.text = "Schermo intero: %s" % ("sì" if Settings.is_fullscreen() else "no")


## Il codice della partita: nel titolo quella del file, qualunque cosa ci sia in memoria.
func code() -> String:
	if can_import:
		GameState.load_game()
	return GameState.export_code()


func _copy() -> void:
	if OS.has_feature("web"):
		# Sul telefono gli appunti di Godot non sono affidabili: il codice si copia da una finestra del browser.
		browser_prompt("Copia questo codice e incollalo dove vuoi riprendere la partita", code())
	else:
		DisplayServer.clipboard_set(code())
		copy_button.text = COPIED


## La finestra di testo del browser; vuoto se si annulla.
static func browser_prompt(question: String, text := "") -> String:
	var answer: Variant = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(question), JSON.stringify(text)])
	return answer if answer is String else ""
