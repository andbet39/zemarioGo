extends Node
## Immagini dello scontro con il Re. Argomenti: prefisso, fase (1-3).


func _ready() -> void:
	GameState.save_enabled = false
	for id in ["sword", "hammer", "heart"]:
		GameState.set_flag(id)
	var args := OS.get_cmdline_user_args().slice(1)
	await RoomManager.go_to("res://rooms/d3.tscn", "from_d2", true)
	var hero := RoomManager.hero
	hero.appear(Vector3(9.5, 0, 0), 1)
	var king: Boss = RoomManager.current_room.get_node("Actors/Re")
	hero.set_invulnerable(200.0)
	hero.set_physics_process(true)
	await _shoot(args[0], "sveglia", 1.35)
	king.attacked.connect(func(kind: StringName) -> void: print("attacco ", kind))
	await king.attacked
	hero.appear(king.position + Vector3(-3.4, 0, 0), 1)
	for i in int(args[1]) - 1:
		for j in i + 1:
			king.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
		for j in 8:
			king.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	print("fase %d vita %d eroe %s re %s" % [king.phase, king.health.points, hero.position, king.position])
	while true:
		hero.appear(king.position + Vector3(-3.4, 0, 0), 1)
		hero.set_invulnerable(200.0)
		var kind: StringName = await king.attacked
		await _shoot(args[0], kind, 0.55 if kind == &"slash" else 0.95)
		if kind == &"slam":
			break
	for j in king.phase:
		king.take_hit(Hit.new(2, Hit.Type.HAMMER, 0.0))
	await _shoot(args[0], "stordito", 0.8)
	get_tree().quit()


func _shoot(prefix: String, shot: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, shot])
