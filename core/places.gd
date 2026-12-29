class_name Places
## I luoghi del regno raggiungibili dalla mappa. Le stanze di una missione si chiamano <missione>_<stanza>.

const MISSIONS: Array[String] = ["faro"]


## La missione a cui appartiene una stanza; vuoto per il resto del mondo.
static func of_room(path: String) -> String:
	for id in MISSIONS:
		if path.get_file().begins_with(id + "_"):
			return id
	return ""
