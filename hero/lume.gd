class_name Lume
extends Spell
## Il lume del Mago: vola, resta sospeso e intanto accende i fuochi vicini e rivela le pietre nascoste. Uno solo alla volta.

const GROUP := &"lume"
const HOVER_SECONDS := 1.2
## La Lanterna completa: quanto più a lungo resta sospeso e rivela.
const STARLIGHT := 2.0
const FADE_SECONDS := 0.3
## Entro quanto prende un braciere, misurato dal punto dove arde.
const IGNITE_REACH := 1.5
const FIRE_HEIGHT := 1.5
const REVEAL_REACH := 6.0
const REVEAL_SECONDS := 5.0
const ENERGY := 4.2

var _left := HOVER_SECONDS
var _reveal_seconds := REVEAL_SECONDS
var _time := 0.0

@onready var _wave: MeshInstance3D = $Wave


func _ready() -> void:
	super()
	# Nel browser ogni ombra ridisegna la scena: lì il lume illumina e basta.
	_light.shadow_enabled = not Backdrop.is_simple_renderer()


func launch(hero: Hero) -> void:
	hero.get_tree().call_group(GROUP, "pop")
	if StarSky.is_complete("lanterna"):
		_left *= STARLIGHT
		_reveal_seconds *= STARLIGHT
	super(hero)
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	super(delta)
	if _gone:
		return
	_shine()
	if not flying:
		_left -= delta
		if _left <= 0.0:
			_fade()


func _process(delta: float) -> void:
	_time += delta
	_model.position.y += sin(_time * 3.0) * 0.12 * delta
	_light.light_energy = ENERGY * (1.0 + sin(_time * 7.0) * 0.06 + sin(_time * 17.0) * 0.03)


## Passa attraverso i mostri: solo uno scudo alzato lo ferma, e lì si spegne.
func _meets(target: Hurtbox) -> bool:
	var guard := target.target as Armored
	if guard == null or not guard.is_alive() or not guard.shield_up:
		return false
	guard.take_hit(_hit())
	pop()
	return true


## A fine corsa, o contro un muro, resta sospeso.
func _ends() -> void:
	_wave.visible = true
	_wave.scale = Vector3.ONE * 0.1
	var tween := create_tween().set_parallel()
	tween.tween_property(_wave, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(_wave, "transparency", 1.0, 0.7)
	tween.chain().tween_callback(_wave.hide)


func _shine() -> void:
	for cold: Node3D in get_tree().get_nodes_in_group("ignitable"):
		if global_position.distance_to(cold.global_position + Vector3.UP * FIRE_HEIGHT) < IGNITE_REACH:
			cold.ignite()
	for slab: HiddenSlab in get_tree().get_nodes_in_group(HiddenSlab.GROUP):
		if global_position.distance_to(slab.global_position) < REVEAL_REACH:
			slab.reveal(_reveal_seconds)


func _fade() -> void:
	_gone = true
	remove_from_group(GROUP)
	var tween := create_tween().set_parallel()
	tween.tween_property(_model, "scale", Vector3.ONE * 0.01, FADE_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_property(_light, "omni_range", 0.1, FADE_SECONDS)
	tween.chain().tween_callback(queue_free)
