class_name Star
extends SkyPiece
## Stella caduta: si vede solo di notte, e si raggiunge dalla pietra che il lume rivela.
## Non è una Favilla: i conti del primo finale contano solo quelle.
## Un goblin può portarsela via: finché ce l'ha lui non si raccoglie.

## Quanto sta sopra il terreno su cui cade.
const HEIGHT := 1.15
const GLIDE := 14.0
const ON_BACK := Vector3(-0.55, 1.75, -0.1)

var _holder: Enemy
## Ciò che galleggia sotto di lei, se è caduta su una zattera.
var _under: Node3D
var _rest := Vector3.ZERO
## Vero da quando qualcuno l'ha mossa: prima resta dov'è nella pianta.
var _loose := false


func prefix() -> String:
	return "stella"


func carry(by: Enemy) -> void:
	_holder = by
	_loose = true


## Torna libera sopra `at`; se lì c'è qualcosa che galleggia, `on`, lo segue.
func drop(at: Vector3, on: Node3D = null) -> void:
	_holder = null
	_under = on
	_rest = Vector3(at.x, at.y + HEIGHT, 0.0) - (on.global_position if on != null else Vector3.ZERO)
	_loose = true


func is_carried() -> bool:
	return is_instance_valid(_holder)


func _physics_process(delta: float) -> void:
	if not _loose:
		return
	var goal := _rest
	if is_carried():
		goal = _holder.global_position + ON_BACK * Vector3(_holder.facing, 1.0, 1.0)
	elif is_instance_valid(_under):
		goal += _under.global_position
	global_position = global_position.lerp(goal, 1.0 - exp(-GLIDE * delta))
	# Chi c'era già sotto quando è caduta non «entra»: va cercato.
	if not is_carried():
		for body in get_overlapping_bodies():
			_on_body_entered(body)


func _on_body_entered(body: Node3D) -> void:
	if not is_carried():
		super(body)
