class_name Character
extends RefCounted
## Chi si può essere: modello, oggetti in mano, colpi e icone. Il movimento è lo stesso per tutti e sta in Hero.

const ALL: Dictionary[String, String] = {
	"arthur": "res://hero/characters/arthur.gd",
	"mago": "res://hero/characters/ambrosius.gd",
}
const FIRST := "arthur"

const STEEL := Color(0.95, 0.93, 0.97)
const BRONZE := Color(0.9, 0.66, 0.42)

## Non hanno stato proprio, quindi ne basta uno per nome.
static var _made: Dictionary[String, Character] = {}

var id: String
var title: String
var model: PackedScene
## Il primo colpo è quello del tasto "sword", il secondo quello del tasto "hammer".
var attacks: Array[Hero.Attack]
## I suoi due colpi, nelle righe dei comandi in pausa e nel titolo.
var controls: String


## Un nome sconosciuto, per esempio di una versione più nuova del gioco, diventa Arthur.
static func make(p_id: String) -> Character:
	var known := p_id if p_id in ALL else FIRST
	if known not in _made:
		_made[known] = load(ALL[known]).new()
		_made[known].id = known
	return _made[known]


## Chi si può scegliere: Arthur sempre, gli altri una volta liberati.
static func available() -> Array[String]:
	var ids: Array[String] = []
	for one: String in ALL:
		if one == FIRST or GameState.has_flag(one):
			ids.append(one)
	return ids


## I tasti d'attacco che un personaggio può usare, secondo i progressi.
static func owned_actions(p_id: String) -> Array[String]:
	return make(p_id)._owned_actions()


func _owned_actions() -> Array[String]:
	return []


func owns(_hero: Hero, _attack: Hero.Attack) -> bool:
	return true


## Il momento in cui il colpo parte: zona d'attacco, suono ed effetti.
func strike(_hero: Hero, _attack: Hero.Attack) -> void:
	pass


## Gli oggetti in mano e sulla schiena. `attack` è il colpo in corso, o null.
func dress(_hero: Hero, _attack: Hero.Attack) -> void:
	pass


## L'icona di un colpo, centrata in `at`; a scala 1 sta in un cerchio di raggio 36.
## Con `edge` ha un bordo, per leggersi su qualunque sfondo.
func draw_icon(_canvas: CanvasItem, _action: String, _at: Vector2, _scale: float, _alpha := 1.0, _edge := Color.TRANSPARENT) -> void:
	pass


static func stroke(canvas: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color, edge: Color) -> void:
	if edge.a > 0.0:
		canvas.draw_line(from, to, edge, width + 5.0, true)
	canvas.draw_line(from, to, color, width, true)
