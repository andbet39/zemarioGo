extends TestCase
## I corpi dei predoni: leggeri, sullo scheletro KayKit, e le spalle larghe restano larghe quando si muovono.

const BROAD: Dictionary[String, bool] = {"thief": false, "bomber": false, "charger": true, "anchor_orc": true, "ringer": true}
const CLIPS: Array[StringName] = [&"Idle_A", &"Walking_A", &"Hit_A", &"Death_A"]
const MOST := 9000
const SHOULDERS: Array[String] = ["upperarm.l", "upperarm.r"]


func test_raiders_are_light_and_move() -> void:
	for id in BROAD:
		var visual := RaiderVisual.new()
		visual.model = load("res://assets/raiders/%s.glb" % id)
		visual.broad = BROAD[id]
		add_child(visual)
		var triangles := 0
		for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
			triangles += mesh.mesh.get_faces().size() / 3
			check(mesh.name.ends_with("_Eyes") or mesh.material_override is ShaderMaterial, "%s: %s dipinto" % [id, mesh.name])
		check(triangles > 0 and triangles <= MOST, "%s: %d triangoli" % [id, triangles])
		check(visual.find_children("*_Eyes", "MeshInstance3D", true, false).size() == 1, id + ": ha gli occhi")
		var bones: Skeleton3D = visual.find_children("Skeleton3D", "Skeleton3D", true, false)[0]
		check(bones.find_bone("handslot.r") >= 0, id + ": scheletro KayKit")
		var hand := bones.find_bone("hand.r")
		for clip in CLIPS:
			var before := bones.get_bone_global_pose(hand).origin
			visual.play_action(clip, 0.4)
			var moved := 0.0
			for i in 20:
				await frames(1)
				moved = maxf(moved, before.distance_to(bones.get_bone_global_pose(hand).origin))
				if BROAD[id]:
					for shoulder in SHOULDERS:
						var bone := bones.find_bone(shoulder)
						var off := bones.get_bone_pose_position(bone).distance_to(bones.get_bone_rest(bone).origin)
						check(off <= 0.05, "%s, %s: %s fuori posto di %.2f" % [id, clip, shoulder, off])
			check(moved > 0.005, "%s: %s non lo muove" % [id, clip])
		visual.queue_free()
		await frames(1)


## Incastrato nel pavimento, l'orco resta nella posa del colpo finché non tira.
func test_hold_and_resume() -> void:
	var visual := RaiderVisual.new()
	visual.model = load("res://assets/raiders/anchor_orc.glb")
	visual.broad = true
	add_child(visual)
	var bones: Skeleton3D = visual.find_children("Skeleton3D", "Skeleton3D", true, false)[0]
	var arm := bones.find_bone("upperarm.r")
	visual.play_action(&"Attack_Warrior", 1.0, true)
	await frames(30)
	visual.hold()
	await frames(2)
	var held := bones.get_bone_pose_rotation(arm)
	await frames(15)
	check(held.angle_to(bones.get_bone_pose_rotation(arm)) < 0.01, "fermo nella posa")
	visual.resume(2.0)
	await frames(15)
	check(held.angle_to(bones.get_bone_pose_rotation(arm)) > 0.05, "riparte")
	visual.queue_free()
