extends Node
## Porta l'eroe in più punti di una stanza e salva ciò che vede la telecamera del gioco.
## Argomenti: scena, prefisso delle immagini, poi x,y per ogni punto.


func _ready() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	add_child(load(args[0]).instantiate())
	await get_tree().physics_frame
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	for i in range(2, args.size()):
		var at := args[i].split(",")
		hero.position = Vector3(float(at[0]), float(at[1]) + 0.05, 0.0)
		hero.velocity = Vector3.ZERO
		hero.reset_physics_interpolation()
		await _steps(25)
		(get_viewport().get_camera_3d() as SideCamera).snap()
		await _steps(25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [args[1], i - 1])
	get_tree().quit()


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
