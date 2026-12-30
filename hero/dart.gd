class_name Dart
extends Spell
## Il dardo del Mago: ferisce il primo che incontra. Scudi e massi lo fermano.

## Quanti nemici attraversa prima di fermarsi. Campane, leve e catene lo fermano comunque.
var piercing := 0

var _passed: Array[Node] = []


func _meets(target: Hurtbox) -> bool:
	if target.target in _passed:
		return false
	var result := target.receive(_hit())
	if result == Hit.Result.IGNORED:
		return false
	if result == Hit.Result.HURT and target.target is Enemy and _passed.size() < piercing:
		_passed.append(target.target)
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
