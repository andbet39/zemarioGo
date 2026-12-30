extends TestCase

const FOLDERS := ["core", "hero", "enemies", "world", "world/water", "world/city", "enemies/raiders", "ui", "rooms"]
const TRACKS: Array[StringName] = [&"title", &"surface", &"dungeon", &"boss", &"ending", &"city", &"ringer"]
const CITY: Array[StringName] = [
	&"bell_gold", &"bell_azure", &"bell_red", &"bell_dull", &"bell_great", &"water_up", &"water_down", &"splash", &"bubbles",
	&"goblin_laugh", &"goblin_cry", &"orc_growl", &"fuse", &"blast", &"chain_break",
]


func test_the_city_has_its_sounds() -> void:
	for id in CITY:
		check(Sound.has(id), "manca %s" % id)


func test_every_sound_named_in_code_exists() -> void:
	var pattern := RegEx.create_from_string("Sound\\.(?:play|music)\\(&\"([a-z_]+)\"")
	var found := 0
	for folder: String in FOLDERS:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				for hit in pattern.search_all(FileAccess.get_file_as_string("res://%s/%s" % [folder, file])):
					found += 1
					check(Sound.has(hit.get_string(1)), "%s: manca il suono %s" % [file, hit.get_string(1)])
	check(found >= 25, "suoni collegati: %d" % found)


func test_music_loops() -> void:
	for id in TRACKS:
		var stream := load(Sound.FOLDER + id + ".ogg") as AudioStreamOggVorbis
		check(stream != null and stream.loop, "%s in ciclo" % id)
		check(stream != null and stream.get_length() > 25.0, "%s lunga" % id)


func test_same_music_is_not_restarted() -> void:
	Sound.music(&"surface")
	eq(Sound.playing_music(), &"surface", "suona")
	Sound.music(&"")
	eq(Sound.playing_music(), &"", "silenzio")
