class_name Places
## I luoghi del regno raggiungibili dalla mappa. Le stanze di una missione si chiamano <missione>_<stanza>.
## Aggiungere un'avventura vuol dire aggiungere una voce qui: chi ha già finito il resto la trova aperta.

enum State { DARK, OPEN, DONE }

## Dove sta sulla mappa (da 0 a 1), dove si arriva, che progresso serve e quale la conclude.
const LIST := {
	"regno": {"title": "Il vecchio regno", "at": Vector2(0.24, 0.62), "room": "res://rooms/bosco.tscn", "entry": "checkpoint", "needs": "notte", "done": ""},
	"faro": {"title": "Il faro spento", "title_done": "Il faro", "at": Vector2(0.62, 0.44), "room": "res://rooms/faro_scogliera.tscn", "entry": "start", "needs": "notte", "done": "faro/acceso"},
}
## Lumi senza nome: le avventure che verranno.
const FAR_LIGHTS: Array[Vector2] = [Vector2(0.46, 0.16), Vector2(0.87, 0.24), Vector2(0.8, 0.72), Vector2(0.508, 0.82)]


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
