extends TestCase
## Dove i caratteri del computer non ci sono (il browser) le scritte usano EB Garamond, che viaggia con il gioco.


func test_our_serif_when_the_computer_has_none() -> void:
	check(_chosen(["Carattere che non esiste"]) is FontFile, "entra EB Garamond")


func test_keeps_the_font_of_the_computer() -> void:
	var known := OS.get_system_fonts()[0]
	check(_chosen(["Carattere che non esiste", known]) is SystemFont, "resta %s" % known)


func test_has_every_letter_of_the_game() -> void:
	var ours: Font = load(Settings.SERIF)
	var seen: Dictionary[String, bool] = {}
	for folder in ["core", "ui", "world", "enemies", "rooms"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.get_extension() in ["gd", "tscn"]:
				for line in FileAccess.get_file_as_string("res://%s/%s" % [folder, file]).split("\n"):
					if not line.strip_edges().begins_with("#"):
						for letter in line:
							seen[letter] = true
	check("è" in seen, "ha letto i testi")
	for letter: String in seen:
		check(letter == "\t" or ours.has_char(letter.unicode_at(0)), "manca %s" % letter)


func _chosen(names: Array[String]) -> Font:
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	theme.default_font = font
	Settings.choose_font(theme)
	return theme.default_font
