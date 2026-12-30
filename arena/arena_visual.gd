extends CharacterVisual
## L'eroe dell'arena: le animazioni del gioco più le mosse nuove (tools/blender/make_arena_moves.py), e le immagini che si lascia dietro.

const MOVES := preload("res://assets/arena/hero_moves.glb")
const GHOST := preload("res://arena/fx/ghost.gdshader")
## Chi finisce dietro al boss si vede lo stesso, in controluce.
const BEHIND := preload("res://arena/fx/behind.gdshader")
const GHOSTS := 6
const GHOST_SECONDS := 0.26

static var _moves: AnimationLibrary

static var _behind := _through()

var _ghosts: Array[Dictionary] = []
var _next_ghost := 0


static func moves() -> AnimationLibrary:
	if _moves == null:
		var scene: Node = MOVES.instantiate()
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
		_moves = player.get_animation_library(&"").duplicate()
		scene.free()
		_moves.get_animation(&"Pronto").loop_mode = Animation.LOOP_LINEAR
	return _moves


func _build() -> void:
	super()
	_tree.add_animation_library(&"arena", moves())
	# Da fermo sta in guardia.
	var idle: AnimationNodeAnimation = (_tree.tree_root as AnimationNodeBlendTree).get_node(&"Idle_A")
	idle.animation = &"arena/Pronto"
	for i in GHOSTS:
		var ghost: Node3D = model.instantiate()
		var look := ShaderMaterial.new()
		look.shader = GHOST
		look.render_priority = 2
		for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = look
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.top_level = true
		add_child(ghost)
		_ghosts.append({"root": ghost, "look": look, "left": 0.001, "bones": ghost.get_node(SKELETON)})


## Una mossa dell'arena. Con `upper` le gambe continuano a correre.
func play_move(clip: StringName, seconds: float, upper := false) -> void:
	_action.animation = StringName("arena/" + clip)
	_shot.filter_enabled = upper
	for bone: String in LEFT_ARM:
		_shot.set_filter_path(NodePath(SKELETON + ":" + bone), true)
	_tree.set("parameters/action_speed/scale", moves().get_animation(clip).length / seconds)
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_action_left = seconds


static func _through() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = BEHIND
	look.render_priority = 4
	return look


func _set_overlay(material: Material) -> void:
	super(material if material != null else _behind)


func bones() -> Skeleton3D:
	return _root.get_node(SKELETON)


## Lascia qui un'immagine di luce nella posa di adesso.
func leave_ghost(tint: Color) -> void:
	var ghost := _ghosts[_next_ghost]
	_next_ghost = (_next_ghost + 1) % GHOSTS
	ghost.root.global_transform = _root.global_transform
	var from := bones()
	var to: Skeleton3D = ghost.bones
	for i in from.get_bone_count():
		to.set_bone_pose(i, from.get_bone_pose(i))
	ghost.left = GHOST_SECONDS
	ghost.look.set_shader_parameter("tint", tint)


func _process(delta: float) -> void:
	for ghost in _ghosts:
		ghost.left = maxf(ghost.left - delta, 0.0)
		ghost.root.visible = ghost.left > 0.0
		ghost.look.set_shader_parameter("left", 0.55 * ghost.left / GHOST_SECONDS)


## Qui la direzione è quella del pollice: ci si gira subito.
func face(yaw: float) -> void:
	_target_yaw = yaw
	rotation.y = yaw
