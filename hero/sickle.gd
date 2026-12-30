class_name Sickle
extends Spell
## La falce di luce de La Spada: l'arco del fendente che continua in avanti e ferisce il primo che incontra.
## Lama e falce sono un colpo solo: nessuno prende danno da tutte e due.

const SLASH := preload("res://visual/fx/slash.gd")
## Oltre il bianco: il bagliore la fa leggere come luce, non come la scia di una lama.
const GLOW := Color(2.4, 1.9, 1.3)

## Chi la lama ha già colpito in questo fendente.
var _blade: Array[Hurtbox] = []
## Chi al lancio era già a portata di spada: tocca alla lama.
var _near: Array[Area3D] = []

@onready var _arcs: Array[Node] = $Model/Crescent.get_children()


func _ready() -> void:
	super()
	var light: StandardMaterial3D = SLASH.look.duplicate()
	light.albedo_color = GLOW
	var arc := SLASH.arc()
	for half: MeshInstance3D in _arcs:
		half.mesh = arc
		half.material_override = light


func launch(hero: Hero) -> void:
	var box := hero.hitbox(Hero.sword_attack)
	_blade = box.struck()
	_near = box.get_overlapping_areas()
	super(hero)


func _meets(target: Hurtbox) -> bool:
	if target in _near or target in _blade:
		# Uno scudo la ferma anche quando è la lama ad averlo toccato.
		var guard := target.target as Armored
		if guard == null or not guard.is_alive() or not guard.shield_up:
			return false
	elif target.receive(_hit()) == Hit.Result.IGNORED:
		return false
	else:
		_blade.append(target)
	pop()
	return true
