class_name Options
extends Menu
## Volumi e schermo intero, dentro il titolo o la pausa.

signal closed

var _screen: Button


func _ready() -> void:
	add_level("Musica  ", Settings.volume("Music"), func(value: float) -> void: Settings.set_volume("Music", value))
	add_level("Effetti  ", Settings.volume("Effects"), func(value: float) -> void: Settings.set_volume("Effects", value))
	_screen = add("", Settings.toggle_fullscreen)
	_process(0.0)
	_screen.visible = Settings.can_go_fullscreen()
	add("Indietro", func() -> void: closed.emit())


## Lo schermo cambia anche da fuori: pulsante nell'angolo, tasti del browser o del sistema.
func _process(_delta: float) -> void:
	_screen.text = "Schermo intero: %s" % ("sì" if Settings.is_fullscreen() else "no")
