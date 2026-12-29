extends TestCase

const KNIGHT := "res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"
const WARRIOR := "res://KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Warrior.glb"
const CLIPS: Dictionary[StringName, float] = {&"Attack_Sword": 0.35, &"Attack_Hammer": 0.70, &"Attack_Warrior": 1.00, &"Attack_Dart": 0.45, &"Attack_Lume": 0.60}
## Istante dell'impatto, come frazione della durata.
const IMPACT: Dictionary[StringName, float] = {&"Attack_Sword": 0.35, &"Attack_Hammer": 0.55, &"Attack_Warrior": 0.60, &"Attack_Dart": 0.33}

var player: AnimationPlayer
var skeleton: Skeleton3D


func test_clips_exist_with_length() -> void:
	for clip in CLIPS:
		if _has(clip):
			var length := CharacterVisual.library().get_animation(clip).length
			check(absf(length - CLIPS[clip]) <= 0.02, "%s dura %.3f" % [clip, length])


func test_tracks_match_characters() -> void:
	for path: String in [KNIGHT, WARRIOR]:
		var model: Node = load(path).instantiate()
		add_child(model)
		for clip in CLIPS:
			if not _has(clip):
				continue
			var animation := CharacterVisual.library().get_animation(clip)
			check(animation.get_track_count() > 0, "%s ha tracce" % clip)
			for track in animation.get_track_count():
				var target := animation.track_get_path(track)
				var bones := model.get_node_or_null(NodePath(target.get_concatenated_names())) as Skeleton3D
				check(bones != null and bones.find_bone(target.get_concatenated_subnames()) >= 0, "%s: %s non trova %s" % [path.get_file(), clip, target])
				# Le gambe devono poter continuare a correre.
				check(String(target.get_concatenated_subnames()) in CharacterVisual.UPPER_BODY, "%s muove %s" % [clip, target])


func test_hand_is_forward_at_impact() -> void:
	for clip in IMPACT:
		if _pose(clip, IMPACT[clip]):
			var forward := _bone("handslot.r").z - _bone("hips").z
			check(forward > 0.5, "%s: mano avanti di %.2f" % [clip, forward])


func test_hammer_goes_from_high_to_low() -> void:
	if _pose(&"Attack_Hammer", 0.30):
		check(_bone("handslot.r").y > _bone("head").y, "caricamento alto")
		_pose(&"Attack_Hammer", IMPACT[&"Attack_Hammer"])
		check(_bone("handslot.r").y < _bone("hips").y + 0.3, "impatto basso: %.2f" % _bone("handslot.r").y)


## Il lume si alza sopra la testa, non davanti al viso.
func test_lume_is_raised_high() -> void:
	if _pose(&"Attack_Lume", 0.42):
		check(_bone("handslot.r").y > _bone("head").y, "mano a %.2f, testa a %.2f" % [_bone("handslot.r").y, _bone("head").y])


func test_warrior_windup_is_held() -> void:
	if not _pose(&"Attack_Warrior", 0.20):
		return
	var start := _bone("handslot.r")
	for i in 7:
		_pose(&"Attack_Warrior", 0.20 + 0.05 * i)
		var hand := _bone("handslot.r")
		check(hand.y > _bone("head").y, "al %d%% ascia alta" % (20 + 5 * i))
		check(hand.distance_to(start) < 0.15, "al %d%% si è spostata di %.2f" % [20 + 5 * i, hand.distance_to(start)])


func _has(clip: StringName) -> bool:
	var found := CharacterVisual.library().has_animation(clip)
	check(found, "manca %s" % clip)
	return found


## Mette il cavaliere nella posa di `clip` alla frazione `at` della durata.
func _pose(clip: StringName, at: float) -> bool:
	if not _has(clip):
		return false
	if player == null:
		var model: Node = load(KNIGHT).instantiate()
		add_child(model)
		skeleton = model.get_node(CharacterVisual.SKELETON)
		player = AnimationPlayer.new()
		model.add_child(player)
		player.add_animation_library(&"", CharacterVisual.library())
	player.play(clip)
	player.seek(at * CLIPS[clip], true)
	return true


func _bone(bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
