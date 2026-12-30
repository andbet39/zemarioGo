class_name StarSky
## L'elenco delle quaranta stelle: stanze, cielo, pagina, mappe, premi e alba leggono tutti da qui.
## Ciò che è completo si ricava dai progressi e non si salva a parte.

## La campana grande: apre le stelle sotto il lago e serve per l'alba.
const BELL := "citta/campana"
## Il faro acceso scopre la città, e le sue stelle.
const LIGHTHOUSE := "faro/acceso"
const DAWN := "alba"
const DAWN_STARS := 32

## Costellazione → nome, premio, posto in cielo (`sky` in gradi, `scale`) e nella pagina (`page`, da 0 a 1),
## stelle e linee fra di loro. `spot` è il posto nella figura (x a destra, y in alto, circa fra -1 e 1),
## `at` quello nella stanza in metri, zero se la stanza non c'è ancora.
const LIST := {
	"spada": {
		"name": "La Spada",
		"reward": "A vita piena la spada lancia una falce di luce e il dardo trapassa il primo nemico.",
		"sky": Vector2(-18.5, 9.2), "scale": 3.6, "page": Vector2(0.13, 0.50),
		"stars": [
			{"id": "ember/radura/isola", "spot": Vector2(0.95, 1.0), "at": Vector2(50.0, 6.3)},
			{"id": "ember/radura/sul_vuoto", "spot": Vector2(0.55, 0.62), "at": Vector2(14.0, 3.3)},
			{"id": "ember/bosco/gradino", "spot": Vector2(0.15, 0.22), "at": Vector2(34.0, 4.2)},
			{"id": "ember/bosco/grotta", "spot": Vector2(-0.62, 0.02), "at": Vector2(29.0, -3.6)},
			{"id": "ember/bosco/mensola", "spot": Vector2(0.12, -0.66), "at": Vector2(38.9, 7.2)},
			{"id": "ember/passo/isola", "spot": Vector2(-0.58, -0.62), "at": Vector2(14.8, 6.3)},
			{"id": "stella/bosco/ossa", "spot": Vector2(-0.25, -0.2), "at": Vector2(21.6, 8.0)},
			{"id": "stella/radura/riva", "spot": Vector2(-0.95, -1.0), "at": Vector2(36.0, -1.85)},
		],
		"lines": [[0, 1], [1, 2], [2, 6], [6, 3], [6, 4], [6, 5], [5, 7]],
	},
	"corona": {
		"name": "La Corona",
		"reward": "Un cuore in più.",
		"sky": Vector2(1.0, 11.2), "scale": 3.0, "page": Vector2(0.40, 0.25),
		"stars": [
			{"id": "ember/d1/lastra", "spot": Vector2(-0.8, -0.7), "at": Vector2(44.0, 4.4)},
			{"id": "ember/d1/nicchia", "spot": Vector2(-1.0, 0.5), "at": Vector2(48.6, 7.4)},
			{"id": "ember/d2/loggia", "spot": Vector2(-0.45, -0.1), "at": Vector2(37.0, 6.3)},
			{"id": "ember/cripta/abisso", "spot": Vector2(0.45, -0.1), "at": Vector2(19.0, 3.4)},
			{"id": "ember/cripta/lastre", "spot": Vector2(1.0, 0.5), "at": Vector2(47.0, 5.6)},
			{"id": "ember/cripta/loggia", "spot": Vector2(0.8, -0.7), "at": Vector2(30.0, 7.3)},
			{"id": "stella/d1/volta", "spot": Vector2(0.0, -0.78), "at": Vector2(15.4, 7.8)},
			{"id": "stella/d3/trono", "spot": Vector2(0.0, 0.8), "at": Vector2(22.0, 8.0)},
		],
		"lines": [[0, 1], [1, 2], [2, 7], [7, 3], [3, 4], [4, 5], [5, 6], [6, 0]],
	},
	"torre": {
		"name": "La Torre",
		"reward": "La mappa mostra il punto esatto delle stelle che mancano.",
		"sky": Vector2(10.4, 9.6), "scale": 3.4, "page": Vector2(0.66, 0.25),
		"stars": [
			{"id": "ember/torre/balza", "spot": Vector2(-0.45, -1.0), "at": Vector2(1.4, 10.0)},
			{"id": "ember/torre/meta", "spot": Vector2(-0.38, 0.0), "at": Vector2(6.4, 25.4)},
			{"id": "ember/torre/cima", "spot": Vector2(-0.6, 0.62), "at": Vector2(20.4, 43.4)},
			{"id": "ember/mura/lastra", "spot": Vector2(0.45, -1.0), "at": Vector2(42.8, 12.6)},
			{"id": "ember/mura/montacarichi", "spot": Vector2(0.38, 0.0), "at": Vector2(21.0, 11.2)},
			{"id": "ember/mura/guglia", "spot": Vector2(0.6, 0.62), "at": Vector2(27.6, 15.3)},
			{"id": "stella/torre/tetto", "spot": Vector2(0.0, 1.0), "at": Vector2(1.4, 49.8)},
			{"id": "stella/mura/riva", "spot": Vector2(0.02, 0.42), "at": Vector2(8.0, -0.85)},
		],
		"lines": [[0, 1], [1, 2], [2, 6], [6, 5], [5, 4], [4, 3], [3, 0], [1, 7], [7, 4]],
	},
	"lanterna": {
		"name": "La Lanterna",
		"reward": "Il lume resta sospeso, e rivela, per il doppio del tempo.",
		"sky": Vector2(17.6, 11.4), "scale": 2.2, "page": Vector2(0.53, 0.79),
		"stars": [
			{"id": "stella/faro_scogliera/scoglio", "spot": Vector2(0.0, -1.0), "at": Vector2(2.4, 7.8)},
			{"id": "stella/faro_scogliera/riva", "spot": Vector2(-0.62, 0.0), "at": Vector2(62.0, -1.85)},
			{"id": "stella/faro_scala/ruota", "spot": Vector2(0.62, 0.0), "at": Vector2(14.2, 37.8)},
			{"id": "stella/faro_lanterna/cima", "spot": Vector2(0.0, 1.0), "at": Vector2(0.6, 7.8)},
		],
		"lines": [[0, 1], [1, 3], [3, 2], [2, 0]],
	},
	"campana": {
		"name": "La Campana",
		"reward": "Un mantello di stelle.",
		"sky": Vector2(22.2, 7.6), "scale": 3.0, "page": Vector2(0.88, 0.55),
		"stars": [
			{"id": "stella/citta_approdo/molo", "spot": Vector2(0.0, 1.0), "at": Vector2(50.0, -8.85)},
			{"id": "stella/citta_mercato/rubata", "spot": Vector2(-0.3, 0.7), "at": Vector2(17.6, 1.15)},
			{"id": "stella/citta_piazza/vasca", "spot": Vector2(0.3, 0.7), "at": Vector2(40.0, -8.85)},
			{"id": "stella/citta_tetti/cupola", "spot": Vector2(-0.46, 0.15), "at": Vector2(74.4, 14.35)},
			{"id": "stella/citta_tetti/gronda", "spot": Vector2(0.46, 0.15), "at": Vector2(2.6, -3.85)},
			{"id": "stella/citta_giardino/anemone", "spot": Vector2(-0.56, -0.35), "at": Vector2(70.6, 8.6)},
			{"id": "stella/citta_giardino/lume", "spot": Vector2(0.56, -0.35), "at": Vector2(46.0, 7.8)},
			{"id": "stella/citta_cantiere/rubata", "spot": Vector2(-0.95, -0.72), "at": Vector2(21.4, 1.15)},
			{"id": "stella/citta_cisterne/masso", "spot": Vector2(0.95, -0.72), "at": Vector2(80.0, -8.85)},
			{"id": "stella/citta_archivio/mosaico", "spot": Vector2(0.32, -0.74), "at": Vector2(18.2, -3.85)},
			{"id": "stella/citta_archivio/scaffale", "spot": Vector2(-0.32, -0.74), "at": Vector2(4.6, 8.55)},
			{"id": "stella/citta_campanile/salita", "spot": Vector2(0.0, -1.08), "at": Vector2(17.0, 13.55)},
		],
		"lines": [[0, 1], [0, 2], [1, 3], [2, 4], [3, 5], [4, 6], [5, 7], [6, 8], [7, 10], [10, 9], [9, 8], [10, 11], [11, 9]],
	},
}

## Le costellazioni di ciascun luogo.
const PLACES := {"regno": ["spada", "corona", "torre"], "faro": ["lanterna"], "citta": ["campana"]}


static func ids() -> Array[String]:
	var all: Array[String] = []
	for constellation: String in LIST:
		for star: Dictionary in LIST[constellation].stars:
			all.append(star.id)
	return all


static func has(id: String) -> bool:
	return constellation_of(id) != ""


## Quante stelle di questo elenco sono accese: i nomi che non conosciamo non contano.
static func lit() -> int:
	return ids().filter(GameState.has_flag).size()


static func constellation_of(id: String) -> String:
	for constellation: String in LIST:
		for star: Dictionary in LIST[constellation].stars:
			if star.id == id:
				return constellation
	return ""


static func is_complete(constellation: String) -> bool:
	for star: Dictionary in LIST[constellation].stars:
		if not GameState.has_flag(star.id):
			return false
	return true


## Vero se oggi la stella si può cercare: quelle sotto il lago aspettano la campana, quelle della città la città.
static func is_open(id: String) -> bool:
	if not has(id):
		return false
	if id.begins_with("stella/citta_"):
		return GameState.has_flag(LIGHTHOUSE)
	return not id.ends_with("/riva") or GameState.has_flag(BELL)


## Le stelle aperte di una stanza, prese o no.
static func in_room(room: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for constellation: String in LIST:
		for star: Dictionary in LIST[constellation].stars:
			var id: String = star.id
			if id.get_slice("/", 1) == room and is_open(id):
				found.append(star)
	return found


## Accese e totali di un luogo.
static func in_place(place: String) -> Vector2i:
	var count := Vector2i.ZERO
	for constellation: String in PLACES[place]:
		for star: Dictionary in LIST[constellation].stars:
			count += Vector2i(int(GameState.has_flag(star.id)), 1)
	return count


static func dawn_ready() -> bool:
	return lit() >= DAWN_STARS and GameState.has_flag(BELL)


## Il premio de La Corona è un cuore, che per la vita massima deve stare fra i progressi.
static func settle() -> void:
	if is_complete("corona"):
		GameState.set_flag("heart_corona")
