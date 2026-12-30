class_name StarSky
## Prova: forme e posti delle costellazioni. x verso destra, y verso l'alto, nel riquadro -1..1.
const LIST := {
	"spada": {"name": "La Spada", "sky": Vector2(-18.5, 9.2), "scale": 3.6, "page": Vector2(0.13, 0.50),
		"stars": [["ember/radura/isola", Vector2(0.95, 1.0)], ["ember/radura/sul_vuoto", Vector2(0.55, 0.62)], ["ember/bosco/gradino", Vector2(0.15, 0.22)], ["ember/bosco/grotta", Vector2(-0.62, 0.02)], ["ember/bosco/mensola", Vector2(0.12, -0.66)], ["ember/passo/isola", Vector2(-0.58, -0.62)], ["stella/bosco/ossa", Vector2(-0.25, -0.2)], ["stella/radura/riva", Vector2(-0.95, -1.0)]],
		"lines": [[0, 1], [1, 2], [2, 6], [6, 3], [6, 4], [6, 5], [5, 7]]},
	"corona": {"name": "La Corona", "sky": Vector2(1.0, 11.2), "scale": 3.0, "page": Vector2(0.40, 0.25),
		"stars": [["ember/d1/lastra", Vector2(-0.8, -0.7)], ["ember/d1/nicchia", Vector2(-1.0, 0.5)], ["ember/d2/loggia", Vector2(-0.45, -0.1)], ["ember/cripta/abisso", Vector2(0.45, -0.1)], ["ember/cripta/lastre", Vector2(1.0, 0.5)], ["ember/cripta/loggia", Vector2(0.8, -0.7)], ["stella/d1/volta", Vector2(0.0, -0.78)], ["stella/d3/trono", Vector2(0.0, 0.8)]],
		"lines": [[0, 1], [1, 2], [2, 7], [7, 3], [3, 4], [4, 5], [5, 6], [6, 0]]},
	"torre": {"name": "La Torre", "sky": Vector2(10.4, 9.6), "scale": 3.4, "page": Vector2(0.66, 0.25),
		"stars": [["ember/torre/balza", Vector2(-0.45, -1.0)], ["ember/torre/meta", Vector2(-0.38, 0.0)], ["ember/torre/cima", Vector2(-0.6, 0.62)], ["ember/mura/lastra", Vector2(0.45, -1.0)], ["ember/mura/montacarichi", Vector2(0.38, 0.0)], ["ember/mura/guglia", Vector2(0.6, 0.62)], ["stella/torre/tetto", Vector2(0.0, 1.0)], ["stella/mura/riva", Vector2(0.02, 0.42)]],
		"lines": [[0, 1], [1, 2], [2, 6], [6, 5], [5, 4], [4, 3], [3, 0], [1, 7], [7, 4]]},
	"lanterna": {"name": "La Lanterna", "sky": Vector2(17.6, 11.4), "scale": 2.2, "page": Vector2(0.53, 0.79),
		"stars": [["stella/faro_scogliera/scoglio", Vector2(0.0, -1.0)], ["stella/faro_scogliera/riva", Vector2(-0.62, 0.0)], ["stella/faro_scala/ruota", Vector2(0.62, 0.0)], ["stella/faro_lanterna/cima", Vector2(0.0, 1.0)]],
		"lines": [[0, 1], [1, 3], [3, 2], [2, 0]]},
	"campana": {"name": "La Campana", "sky": Vector2(22.2, 7.6), "scale": 3.0, "page": Vector2(0.88, 0.55),
		"stars": [["stella/citta_approdo/molo", Vector2(0, 1.0)], ["stella/citta_mercato/rubata", Vector2(-0.3, 0.7)], ["stella/citta_piazza/vasca", Vector2(0.3, 0.7)], ["stella/citta_tetti/cupola", Vector2(-0.46, 0.15)], ["stella/citta_tetti/gronda", Vector2(0.46, 0.15)], ["stella/citta_giardino/anemone", Vector2(-0.56, -0.35)], ["stella/citta_giardino/lume", Vector2(0.56, -0.35)], ["stella/citta_cantiere/rubata", Vector2(-0.95, -0.72)], ["stella/citta_cisterne/masso", Vector2(0.95, -0.72)], ["stella/citta_archivio/mosaico", Vector2(0.32, -0.74)], ["stella/citta_archivio/scaffale", Vector2(-0.32, -0.74)], ["stella/citta_campanile/salita", Vector2(0, -1.08)]],
		"lines": [[0, 1], [0, 2], [1, 3], [2, 4], [3, 5], [4, 6], [5, 7], [6, 8], [7, 10], [10, 9], [9, 8], [10, 11], [11, 9]]},
}
