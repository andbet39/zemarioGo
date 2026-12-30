class_name Hit
extends RefCounted
## Un colpo. Chi lo riceve decide come reagire in base al tipo.

enum Type { SWORD, HAMMER, STOMP, ENEMY, SPELL, BLAST }
enum Result { IGNORED, BLOCKED, HURT }

var damage: int
var type: Type
## Posizione orizzontale di chi colpisce: serve a sapere da che parte arriva la spinta.
var source_x: float


func _init(p_damage: int, p_type: Type, p_source_x: float) -> void:
	damage = p_damage
	type = p_type
	source_x = p_source_x


## Vero se il colpo spacca i massi: il martello, uno scoppio, una carica.
static func breaks_rocks(p_type: Type) -> bool:
	return p_type in [Type.HAMMER, Type.BLAST]
