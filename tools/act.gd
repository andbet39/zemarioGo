extends Node
## Porta l'eroe in un punto, preme un tasto e affianca i ritagli di più istanti.
## Argomenti: scena, immagine, x,y, azioni ("sword", "move_right+sword", "-"), istanti in passi di fisica (4,8,12...).
## Sesto argomento facoltativo: passi di attesa prima di premere (20).
## Le azioni di movimento restano premute, le altre durano due passi.

const CROP := Vector2i(400, 330)


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var scene: Node = load(args[0]).instantiate()
	add_child(scene)
	await get_tree().physics_frame
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	var camera := get_viewport().get_camera_3d() as SideCamera
	var at := args[2].split(",")
	hero.position = Vector3(float(at[0]), float(at[1]) + 0.05, 0.0)
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	var wait := int(args[5]) if args.size() > 5 else 20
	await _steps(wait / 2)
	camera.snap()
	await _steps(wait - wait / 2)
	var actions := args[3].split("+") if args[3] != "-" else PackedStringArray()
	for action in actions:
		Input.action_press(action)
	var times := args[4].split(",")
	var sheet := Image.create(CROP.x * mini(times.size(), 4), CROP.y * ceili(times.size() / 4.0), false, Image.FORMAT_RGB8)
	var step := 0
	for i in times.size():
		while step < int(times[i]):
			await get_tree().physics_frame
			step += 1
			if step == 2:
				for action in actions:
					if not action.begins_with("move"):
						Input.action_release(action)
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var center := camera.unproject_position(hero.global_position + Vector3(0, 1.6, 0))
		center *= Vector2(shot.get_size()) / get_viewport().get_visible_rect().size
		var corner := (Vector2i(center) - CROP / 2).clamp(Vector2i.ZERO, shot.get_size() - CROP)
		sheet.blit_rect(shot, Rect2i(corner, CROP), Vector2i(i % 4, i / 4) * CROP)
	sheet.save_png(args[1])
	get_tree().quit()


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
