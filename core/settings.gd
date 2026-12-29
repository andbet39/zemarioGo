class_name Settings
## Preferenze di chi gioca: volumi e schermo intero. Stanno fuori dal salvataggio della partita.

const SERIF := "res://fonts/eb_garamond/EBGaramond.ttf"

static var path := "user://settings.cfg"
static var volumes: Dictionary[String, float] = {}


## Quanto ridurre il disegno del mondo su uno schermo alto `height` punti: la scheda di un telefono regge meno.
static func render_scale(height: float, handheld: bool) -> float:
	return clampf((800.0 if handheld else 1200.0) / maxf(height, 1.0), 0.4, 1.0)


## Il tema usa i caratteri del computer. Dove non ce n'è nessuno (il browser) entra quello che viaggia con il gioco:
## le riserve di SystemFont non bastano, perché Godot mette prima il suo carattere semplice.
static func choose_font(theme: Theme) -> void:
	var font := theme.default_font as SystemFont
	if font == null:
		return
	for id in font.font_names:
		if OS.get_system_font_path(id) != "":
			return
	theme.default_font = load(SERIF)


static func load_all() -> void:
	choose_font(ThemeDB.get_project_theme())
	var file := ConfigFile.new()
	file.load(path)
	for bus in ["Music", "Effects"]:
		volumes[bus] = clampf(file.get_value("audio", bus, 1.0), 0.0, 1.0)
		_apply(bus)
	# Un browser concede lo schermo intero solo dopo un clic.
	if not OS.has_feature("web") and file.get_value("video", "fullscreen", false):
		set_fullscreen(true)


static func volume(bus: String) -> float:
	return volumes.get(bus, 1.0)


static func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply(bus)
	_save()


## Safari su iPhone non lo permette alle pagine web.
static func can_go_fullscreen() -> bool:
	return not OS.has_feature("web") or bool(JavaScriptBridge.eval("!!document.fullscreenEnabled"))


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


static func toggle_fullscreen() -> void:
	var on := not is_fullscreen()
	set_fullscreen(on)
	_save(on)


static func _apply(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, volume(bus) <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume(bus), 0.001)))


static func _save(fullscreen := is_fullscreen()) -> void:
	var file := ConfigFile.new()
	for bus: String in volumes:
		file.set_value("audio", bus, volumes[bus])
	file.set_value("video", "fullscreen", fullscreen)
	file.save(path)
