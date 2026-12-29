extends Node
## Carica una scena, tiene premute le azioni richieste e salva un'immagine.


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node = load(args[0]).instantiate()
	add_child(scene)
	if args[2] != "-":
		var camera := Camera3D.new()
		camera.fov = 30.0
		camera.position = Vector3(float(args[2]), float(args[3]), 22.0)
		add_child(camera)
		camera.make_current()
	if args[5] != "":
		for action in args[5].split(","):
			Input.action_press(action)
	for i in int(args[4]):
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[1])
	get_tree().quit()
