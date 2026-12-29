class_name Settings
## Preferenze di chi gioca: volumi e schermo intero. Stanno fuori dal salvataggio della partita.

static var path := "user://settings.cfg"
static var volumes: Dictionary[String, float] = {}


static func load_all() -> void:
	var file := ConfigFile.new()
	file.load(path)
	for bus in ["Music", "Effects"]:
		volumes[bus] = clampf(file.get_value("audio", bus, 1.0), 0.0, 1.0)
		_apply(bus)
	if file.get_value("video", "fullscreen", false):
		set_fullscreen(true)


static func volume(bus: String) -> float:
	return volumes.get(bus, 1.0)


static func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply(bus)
	_save()


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


static func remember_fullscreen(on: bool) -> void:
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
