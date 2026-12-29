class_name Options
extends Menu
## Volumi e schermo intero, dentro il titolo o la pausa.

signal closed

var _screen: Button


func _ready() -> void:
	add_level("Musica  ", Settings.volume("Music"), func(value: float) -> void: Settings.set_volume("Music", value))
	add_level("Effetti  ", Settings.volume("Effects"), func(value: float) -> void: Settings.set_volume("Effects", value))
	_screen = add("", func() -> void:
		Settings.remember_fullscreen(not Settings.is_fullscreen())
		_name_screen())
	_name_screen()
	_screen.visible = Settings.can_go_fullscreen()
	add("Indietro", func() -> void: closed.emit())


func _name_screen() -> void:
	_screen.text = "Schermo intero: %s" % ("sì" if Settings.is_fullscreen() else "no")
