class_name MissionBrazier
extends Checkpoint
## Braciere di missione: acceso cura, salva e dà la fiamma; spento la chiede. Una volta acceso resta acceso.

const HINT_COLD := "Serve una fiamma"
const HINT_TAKEN := "La fiamma ti segue: portala ai bracieri spenti"
## Chi la perde accanto al fuoco la riprende dopo poco.
const GIVE_BACK_SECONDS := 0.5
const FIRE_ENERGY := 3.4
const CATCH_SECONDS := 0.7

## Il progresso che lo ricorda acceso.
@export var flag := ""
## Acceso da sempre: da qui si prende la prima fiamma.
@export var starts_lit := false

var _visitor: Hero
var _dark_left := 0.0

@onready var _flame: MeshInstance3D = $Flame
@onready var _halo: MeshInstance3D = $Halo


func _ready() -> void:
	super()
	add_to_group("ignitable")
	body_exited.connect(func(body: Node3D) -> void:
		if body == _visitor:
			_visitor = null)


func is_burning() -> bool:
	return is_lit


## Lo accende, da vicino o da lontano. Non cura e non salva il punto di ripresa: per quello si tocca.
func ignite() -> void:
	if is_lit:
		return
	_kindle()
	if flag != "":
		GameState.set_flag(flag)
	for part: Node3D in [_flame, _halo]:
		part.scale = Vector3.ONE * 0.05
		create_tween().tween_property(part, "scale", Vector3.ONE, CATCH_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fire.energy = FIRE_ENERGY * 2.6
	create_tween().tween_property(_fire, "energy", FIRE_ENERGY, CATCH_SECONDS * 1.6).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	_flame.set_instance_shader_parameter(&"lean", WindZone.now * 0.7)


## Vero se l'eroe è qui accanto e il fuoco arde.
func warms(hero: Hero) -> bool:
	return is_lit and hero != null and hero == _visitor


func _physics_process(delta: float) -> void:
	if _visitor == null or not is_lit or not _visitor.is_alive() or _visitor.flame.is_lit:
		_dark_left = GIVE_BACK_SECONDS
		return
	_dark_left -= delta
	if _dark_left <= 0.0:
		_visitor.flame.light()


func _begins_lit() -> bool:
	return starts_lit or (flag != "" and GameState.has_flag(flag))


func _touched(hero: Hero) -> void:
	_visitor = hero
	if not is_lit:
		if not hero.flame.is_lit:
			RoomManager.hud.show_hint(HINT_COLD)
			return
		ignite()
	elif starts_lit and not hero.flame.is_lit:
		RoomManager.hud.show_hint(HINT_TAKEN)
	_rest(hero)
	hero.flame.light()
	_explain_change()


func _show_fire(on: bool) -> void:
	_fire.set_lit(on, FIRE_ENERGY)
	_flame.visible = on
	_halo.visible = on
