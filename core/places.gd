class_name Places
## I luoghi del regno raggiungibili dalla mappa. Le stanze di una missione si chiamano <missione>_<stanza>.
## Aggiungere un'avventura vuol dire aggiungere una voce qui: chi ha già finito il resto la trova aperta.

enum State { DARK, OPEN, DONE }

## Dove sta sulla mappa (da 0 a 1), dove si arriva, che progresso serve e quale la conclude. I fuochi sono quelli da cui
## si può ripartire: `flag` è il progresso che li tiene accesi, vuoto per quelli sempre disponibili.
const LIST := {
	"regno": {"title": "Il vecchio regno", "at": Vector2(0.24, 0.62), "room": "res://rooms/bosco.tscn", "entry": "checkpoint", "needs": "notte", "done": "", "fires": [
		{"name": "Bosco", "room": "res://rooms/bosco.tscn", "entry": "checkpoint", "flag": ""},
		{"name": "Sala del Martello", "room": "res://rooms/d2.tscn", "entry": "checkpoint", "flag": ""},
		{"name": "Mura", "room": "res://rooms/mura.tscn", "entry": "checkpoint", "flag": "fuoco/mura"},
		{"name": "Torre", "room": "res://rooms/torre.tscn", "entry": "checkpoint", "flag": "fuoco/torre"},
		{"name": "Cripta", "room": "res://rooms/cripta.tscn", "entry": "checkpoint", "flag": "fuoco/cripta"},
	]},
	"faro": {"title": "Il faro spento", "title_done": "Il faro", "at": Vector2(0.62, 0.44), "room": "res://rooms/faro_scogliera.tscn", "entry": "start", "needs": "notte", "done": "faro/acceso", "fires": [
		{"name": "Riva", "room": "res://rooms/faro_scogliera.tscn", "entry": "scogliera_a", "flag": ""},
		{"name": "Scogliera", "room": "res://rooms/faro_scogliera.tscn", "entry": "scogliera_b", "flag": "faro/scogliera_b"},
		{"name": "Porta della torre", "room": "res://rooms/faro_scogliera.tscn", "entry": "scogliera_c", "flag": "faro/scogliera_c"},
		{"name": "Scala, in basso", "room": "res://rooms/faro_scala.tscn", "entry": "scala_1", "flag": "faro/scala_1"},
		{"name": "Scala, a metà", "room": "res://rooms/faro_scala.tscn", "entry": "scala_2", "flag": "faro/scala_2"},
		{"name": "Scala, in alto", "room": "res://rooms/faro_scala.tscn", "entry": "scala_3", "flag": "faro/scala_3"},
		{"name": "Lanterna", "room": "res://rooms/faro_lanterna.tscn", "entry": "lanterna", "flag": "faro/lanterna"},
	]},
	"citta": {"title": "La città sommersa", "title_done": "La città", "at": Vector2(0.508, 0.82), "room": "res://rooms/citta_approdo.tscn", "entry": "start", "needs": StarSky.LIGHTHOUSE, "done": StarSky.BELL, "fires": [
		{"name": "Approdo", "room": "res://rooms/citta_approdo.tscn", "entry": "checkpoint", "flag": ""},
		{"name": "Piazza", "room": "res://rooms/citta_piazza.tscn", "entry": "checkpoint", "flag": "fuoco/citta_piazza"},
		{"name": "Tetti", "room": "res://rooms/citta_tetti.tscn", "entry": "checkpoint", "flag": "fuoco/citta_tetti"},
		{"name": "Giardino", "room": "res://rooms/citta_giardino.tscn", "entry": "checkpoint", "flag": "fuoco/citta_giardino"},
		{"name": "Cantiere", "room": "res://rooms/citta_cantiere.tscn", "entry": "checkpoint", "flag": "fuoco/citta_cantiere"},
		{"name": "Cisterne", "room": "res://rooms/citta_cisterne.tscn", "entry": "checkpoint", "flag": "fuoco/citta_cisterne"},
		{"name": "Campanile", "room": "res://rooms/citta_campanile.tscn", "entry": "checkpoint", "flag": "fuoco/citta_campanile"},
	]},
}
## Lumi senza nome: le avventure che verranno.
const FAR_LIGHTS: Array[Vector2] = [Vector2(0.46, 0.16), Vector2(0.87, 0.24), Vector2(0.8, 0.72)]


static func state(id: String) -> State:
	var place: Dictionary = LIST[id]
	if place.done != "" and GameState.has_flag(place.done):
		return State.DONE
	return State.OPEN if GameState.has_flag(place.needs) else State.DARK


static func title(id: String) -> String:
	var place: Dictionary = LIST[id]
	return place.title_done if state(id) == State.DONE else place.title


static func can_travel(id: String) -> bool:
	return state(id) != State.DARK


## I fuochi accesi di un luogo, nell'ordine in cui si offrono.
static func fires(id: String) -> Array[Dictionary]:
	var lit: Array[Dictionary] = []
	for fire: Dictionary in LIST[id].fires:
		if fire.flag == "" or GameState.has_flag(fire.flag):
			lit.append(fire)
	return lit


## Un'avventura aperta dove non si è mai andati.
static func is_new(id: String) -> bool:
	return LIST[id].done != "" and state(id) == State.OPEN and not GameState.has_flag("seen/" + id)


## Il primo luogo nuovo; vuoto se non ce ne sono.
static func first_new() -> String:
	for id: String in LIST:
		if is_new(id):
			return id
	return ""


## La missione a cui appartiene una stanza; vuoto per il resto del mondo.
static func of_room(path: String) -> String:
	for id: String in LIST:
		if path.get_file().begins_with(id + "_"):
			return id
	return ""
