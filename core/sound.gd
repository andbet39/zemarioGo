extends Node
## Suoni e musica. Autoload Sound. I file nascono da tools/audio/make_audio.py.

const FOLDER := "res://assets/audio/"
const VOICES := 14
const MUSIC_DB := -9.0
const SILENT_DB := -60.0

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _players: Array[AudioStreamPlayer] = []
var _playing := &""
var _streams: Dictionary[StringName, AudioStream] = {}
var _echo: AudioEffectReverb


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_echo = AudioEffectReverb.new()
	_echo.room_size = 0.75
	_echo.wet = 0.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effects"), _echo)
	Settings.load_all()
	for i in VOICES:
		_voices.append(_player("Effects"))
	for i in 2:
		_players.append(_player("Music"))
	# Tutto in memoria subito: caricare un file al primo colpo farebbe uno scatto.
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".ogg"):
			_stream(StringName(file.get_basename()))


## Suona un effetto. `spread` cambia un po' l'altezza ogni volta, così le ripetizioni non stancano.
func play(id: StringName, volume_db := 0.0, spread := 0.07) -> void:
	var stream := _stream(id)
	if stream == null:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - spread, 1.0 + spread)
	voice.play()


## Passa a un'altra musica sfumando; `&""` per il silenzio. La stessa musica continua senza interrompersi.
func music(id: StringName, seconds := 1.6) -> void:
	if id == _playing:
		return
	_playing = id
	var old := _players[0]
	var new := _players[1]
	_players.reverse()
	var tween := create_tween().set_parallel()
	tween.tween_property(old, "volume_db", SILENT_DB, seconds).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		if old != _players[0]:
			old.stop())
	new.stream = _stream(id) if id != &"" else null
	if new.stream != null:
		new.volume_db = SILENT_DB / 2.0
		new.play()
		create_tween().tween_property(new, "volume_db", MUSIC_DB, seconds).set_ease(Tween.EASE_OUT)


func playing_music() -> StringName:
	return _playing


## Eco per gli interni.
func set_echo(amount: float) -> void:
	_echo.wet = amount


func has(id: StringName) -> bool:
	return ResourceLoader.exists(FOLDER + id + ".ogg")


func _stream(id: StringName) -> AudioStream:
	if id not in _streams:
		_streams[id] = load(FOLDER + id + ".ogg") if has(id) else null
	return _streams[id]


func _player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


## Ferma tutto e lascia andare i file: da chiamare prima di chiudere.
func silence() -> void:
	_playing = &""
	for player: AudioStreamPlayer in _voices + _players:
		player.stop()
		player.stream = null
	_streams.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()
