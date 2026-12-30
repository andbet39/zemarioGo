class_name CharacterVisual
extends Node3D
## Modello animato di un personaggio KayKit: un'animazione di fondo in ciclo,
## azioni singole sopra di essa e oggetti in mano.

const LIBRARIES := [
	"res://KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb",
	"res://KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_MovementBasic.glb",
	"res://assets/animations/attacks.glb",
	"res://assets/animations/poses.glb",
]
## Le animazioni usabili come fondo. Tutte vanno in ciclo, tranne le pose ferme.
const BASE_CLIPS: Array[StringName] = [
	&"Idle_A", &"Idle_B", &"Walking_A", &"Running_A", &"Jump_Idle", &"Death_A_Pose", &"Throne", &"Kneel",
]
const SKELETON := "Rig_Medium/Skeleton3D"
const UPPER_BODY := [
	"spine", "chest", "head",
	"upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l",
	"upperarm.r", "lowerarm.r", "wrist.r", "hand.r", "handslot.r",
]
const LEFT_ARM := ["upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l"]
const TURN_SPEED := 20.0
const FLASH_SECONDS := 0.12
const STAR_CLOAK := preload("res://visual/star_cloak.tres")

@export var model: PackedScene
## Livelli di luce del modello e di ciò che ha in mano. Il 2 è quello della luce dell'eroe.
@export_flags_3d_render var layers := 1

var base := &"Idle_A"
## Rivolto verso la telecamera invece che di lato.
var frontal := false

static var _library: AnimationLibrary
## Sempre gli stessi: quando sparisce l'ultimo materiale di un tipo, il browser ne ricompila il programma al colpo dopo.
static var _flash := _white(0.75)
static var _unseen := _white(0.0)

var _root: Node3D
var _tree: AnimationTree
var _action: AnimationNodeAnimation
var _shot: AnimationNodeOneShot
var _slots: Dictionary[StringName, BoneAttachment3D] = {}
var _guarding := false
var _starry := false
var _action_left := 0.0
var _flash_left := 0.0
## Il fotogramma in cui il lampo è cominciato.
var _flash_frame := 0
var _target_yaw := PI / 2.0


## Tutte le animazioni dei pacchetti, condivise da ogni personaggio.
static func library() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	for path: String in LIBRARIES:
		var scene: Node = load(path).instantiate()
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
		for clip in player.get_animation_list():
			if not _library.has_animation(clip):
				_library.add_animation(clip, player.get_animation(clip))
		scene.free()
	for clip in BASE_CLIPS:
		var animation := _library.get_animation(clip)
		if animation.length > 0.1:
			animation.loop_mode = Animation.LOOP_LINEAR
	return _library


func _ready() -> void:
	rotation.y = _target_yaw
	_build()


## Mette un altro modello al posto di questo, nella stessa posa. Gli oggetti in mano vanno rimessi.
func change_model(scene: PackedScene) -> void:
	model = scene
	if not is_node_ready():
		return
	var speed: float = _tree.get("parameters/base_speed/scale")
	_root.free()
	_slots.clear()
	_action_left = 0.0
	_build()
	set_base(base, speed)
	set_guard(_guarding)


func _build() -> void:
	_root = model.instantiate()
	add_child(_root)
	for mesh: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = layers
	_dress_cape()
	_tree = AnimationTree.new()
	_tree.add_animation_library(&"", library())
	_tree.tree_root = _build_tree()
	_root.add_child(_tree)
	_tree.root_node = NodePath("..")
	_tree.active = true
	set_base(base)
	# Un lampo invisibile all'avvio: prepara la scheda grafica, così il primo colpo non fa scatti.
	_start_flash(_unseen)


func _physics_process(delta: float) -> void:
	rotation.y = move_toward(rotation.y, _target_yaw, TURN_SPEED * delta)
	_action_left = maxf(_action_left - delta, 0.0)
	# Dopo un caricamento un solo fotogramma contiene molti passi: il lampo deve almeno essere disegnato.
	if _flash_left > 0.0 and Engine.get_process_frames() > _flash_frame:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_set_overlay(null)


## Cambia l'animazione di fondo. `speed` moltiplica la velocità di riproduzione.
func set_base(anim: StringName, speed := 1.0) -> void:
	assert(anim in BASE_CLIPS)
	_tree.set("parameters/base_speed/scale", speed)
	if anim != base or _tree.get("parameters/base/current_state") != anim:
		base = anim
		_tree.set("parameters/base/transition_request", anim)


## Riproduce una volta `anim` in `duration` secondi. Con `upper_body` le gambe
## continuano l'animazione di fondo: serve a tutte le clip Attack_*, che non muovono le gambe.
func play_action(anim: StringName, duration: float, upper_body := false) -> void:
	_action.animation = anim
	_shot.filter_enabled = upper_body
	# Chi è in guardia tiene lo scudo davanti anche mentre fa altro; solo la parata lo muove.
	for bone: String in LEFT_ARM:
		_shot.set_filter_path(NodePath(SKELETON + ":" + bone), not _guarding or anim == &"Block")
	_tree.set("parameters/action_speed/scale", library().get_animation(anim).length / duration)
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_action_left = duration


## Tiene lo scudo davanti al corpo, sotto qualunque azione della parte alta.
func set_guard(on: bool) -> void:
	_guarding = on
	_tree.set("parameters/guard/blend_amount", 1.0 if on else 0.0)


func stop_action() -> void:
	if is_action_playing():
		_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		_action_left = 0.0


func is_action_playing() -> bool:
	return _action_left > 0.0


## Mette un oggetto su un osso (di solito "handslot.r" o "handslot.l"), al posto di quello che c'era.
func attach(slot: StringName, scene: PackedScene, offset := Transform3D.IDENTITY) -> void:
	clear(slot)
	var holder := BoneAttachment3D.new()
	_root.get_node(SKELETON).add_child(holder)
	holder.bone_name = slot
	var item: Node3D = scene.instantiate()
	item.transform = offset
	holder.add_child(item)
	_slots[slot] = holder
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = layers


func clear(slot: StringName) -> void:
	if slot in _slots:
		_slots[slot].free()
		_slots.erase(slot)


## Si gira verso un angolo qualsiasi: PI guarda il lago.
func turn_to(yaw: float) -> void:
	_target_yaw = yaw


func set_facing(direction: int) -> void:
	_target_yaw = 0.0 if frontal else direction * PI / 2.0


## Ferma o riprende l'animazione, lasciando il modello nella posa in cui si trova.
func set_paused(paused: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


## Il mantello di stelle, o di nuovo il suo. Resta anche cambiando modello.
func wear_stars(on: bool) -> void:
	_starry = on
	if is_node_ready():
		_dress_cape()


func _dress_cape() -> void:
	# Sopra il materiale del modello, che resta dov'è: basta toglierlo per riaverlo.
	for cape: MeshInstance3D in _root.find_children("*_Cape", "MeshInstance3D", true, false):
		cape.material_override = STAR_CLOAK if _starry else null


## Lampo bianco, per i colpi subiti.
func flash() -> void:
	_start_flash(_flash)


func _start_flash(material: Material) -> void:
	_set_overlay(material)
	_flash_left = FLASH_SECONDS
	_flash_frame = Engine.get_process_frames()


static func _white(alpha: float) -> StandardMaterial3D:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1, 1, 1, alpha)
	return white


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material


## base -> base_speed -> guard (<- guard_pose) -> shot <- action_speed <- action
func _build_tree() -> AnimationNodeBlendTree:
	var tree := AnimationNodeBlendTree.new()
	var transition := AnimationNodeTransition.new()
	transition.xfade_time = 0.1
	tree.add_node(&"base", transition)
	for i in BASE_CLIPS.size():
		transition.add_input(BASE_CLIPS[i])
		var clip := AnimationNodeAnimation.new()
		clip.animation = BASE_CLIPS[i]
		tree.add_node(BASE_CLIPS[i], clip)
		tree.connect_node(&"base", i, BASE_CLIPS[i])
	tree.add_node(&"base_speed", AnimationNodeTimeScale.new())
	tree.connect_node(&"base_speed", 0, &"base")

	var guard := AnimationNodeBlend2.new()
	guard.filter_enabled = true
	for bone: String in LEFT_ARM:
		guard.set_filter_path(NodePath(SKELETON + ":" + bone), true)
	var guard_pose := AnimationNodeAnimation.new()
	guard_pose.animation = &"Guard"
	tree.add_node(&"guard_pose", guard_pose)
	tree.add_node(&"guard", guard)
	tree.connect_node(&"guard", 0, &"base_speed")
	tree.connect_node(&"guard", 1, &"guard_pose")

	_action = AnimationNodeAnimation.new()
	_action.animation = &"Idle_A"
	tree.add_node(&"action", _action)
	tree.add_node(&"action_speed", AnimationNodeTimeScale.new())
	tree.connect_node(&"action_speed", 0, &"action")

	_shot = AnimationNodeOneShot.new()
	_shot.fadein_time = 0.05
	_shot.fadeout_time = 0.1
	for bone: String in UPPER_BODY:
		_shot.set_filter_path(NodePath(SKELETON + ":" + bone), true)
	tree.add_node(&"shot", _shot)
	tree.connect_node(&"shot", 0, &"guard")
	tree.connect_node(&"shot", 1, &"action_speed")
	tree.connect_node(&"output", 0, &"shot")
	return tree
