extends Node
## Misura i fotogrammi al secondo in più punti di una stanza, senza sincronia verticale.
## Argomenti: scena, poi x,y per ogni punto.

const SECONDS := 2.0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args := OS.get_cmdline_user_args().slice(1)
	var hero := await ToolRunner.open_room(self, args[0])
	for i in range(1, args.size()):
		var at := args[i].split(",")
		hero.position = Vector3(float(at[0]), float(at[1]) + 0.05, 0.0)
		hero.velocity = Vector3.ZERO
		await get_tree().create_timer(1.0).timeout
		var start := Time.get_ticks_usec()
		var last := start
		var worst := 0
		var long := 0
		var count := 0
		while Time.get_ticks_usec() - start < SECONDS * 1e6:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			if now - last > 16700:
				long += 1
			last = now
			count += 1
		print("%s: %d fps medi, frame peggiore %.1f ms, %d oltre 16,7 ms" % [args[i], count / SECONDS, worst / 1000.0, long])
	get_tree().quit()
