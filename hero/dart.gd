class_name Dart
extends Spell
## Il dardo del Mago: ferisce il primo che incontra. Scudi e massi lo fermano.


func _meets(target: Hurtbox) -> bool:
	if target.receive(_hit()) == Hit.Result.IGNORED:
		return false
	_burst()
	return true


## Un masso risponde al colpo; un muro qualsiasi no.
func _strikes(wall: Object) -> void:
	if wall.has_method("take_hit"):
		wall.take_hit(_hit())
	_burst()


func _burst() -> void:
	Sound.play(&"orb_pop", -5.0)
	pop()
