extends Node3D
## Mostra le pose di una clip una accanto all'altra, viste di lato come nel gioco.
## Argomenti: immagine, clip, modello, oggetto mano destra, oggetto mano sinistra o "-", poi le frazioni della durata.

const SPACING := 3.2


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var clip := StringName(args[1])
	var times := args.slice(5)
	for i in times.size():
		var model: Node3D = load(args[2]).instantiate()
		model.position.x = (i - (times.size() - 1) / 2.0) * SPACING
		model.rotation.y = PI / 2.0
		add_child(model)
		for hand: Array in [["handslot.r", args[3]], ["handslot.l", args[4]]]:
			if hand[1] != "-":
				var holder := BoneAttachment3D.new()
				model.get_node(CharacterVisual.SKELETON).add_child(holder)
				holder.bone_name = hand[0]
				holder.add_child(load(hand[1]).instantiate())
		var player := AnimationPlayer.new()
		model.add_child(player)
		player.add_animation_library(&"", CharacterVisual.library())
		# Le gambe vengono dal riposo, come nel gioco.
		player.play(&"Idle_A")
		player.seek(0.0, true)
		player.play(clip)
		player.seek(float(times[i]) * player.current_animation_length, true)
		player.pause()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -30, 0)
	add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var view := get_viewport().get_visible_rect().size
	camera.size = times.size() * SPACING * view.y / view.x
	camera.position = Vector3(0, 1.4, 20)
	add_child(camera)
	RenderingServer.set_default_clear_color(Color(0.55, 0.55, 0.62))
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
