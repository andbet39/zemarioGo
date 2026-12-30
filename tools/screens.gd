extends Node
## Immagini delle schermate. Argomenti: prefisso, poi title, title_mago (con Ambrosius scelto), title_dark (prima di liberarlo), title_dawn (dopo l'alba), options, pause, mission (la pausa nel faro), sky (la pagina del cielo con 21 stelle), fires (i fuochi fra cui scegliere), cloak (la corsa col mantello di stelle), sunrise (l'alba: la scena e i conti), touch (tasti a schermo), ending, night (con il Re sconfitto), realm e realm_lit (la mappa, prima e dopo il faro).

## A che punto della scena si fotografa l'alba: il cielo è ancora pieno di stelle e schiarisce.
const SUNRISE_MOMENT := 11.0


func _ready() -> void:
	GameState.save_enabled = false
	# Il titolo legge la partita appena si apre: qui non deve essere quella vera.
	GameState.save_path = "user://screens_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args().slice(1)
	for shot in args.slice(1):
		RoomManager.reset()
		match shot:
			"title", "options":
				await RoomManager.show_title()
				if shot == "options":
					(RoomManager.screen as TitleScreen)._open(true)
				await _save(args[0], shot, 0.6)
			"title_mago", "title_dark", "title_dawn":
				GameState.new_game()
				for id in ["sword", "hammer"] + (["mago"] if shot == "title_mago" else []) + (["notte", StarSky.DAWN] if shot == "title_dawn" else []):
					GameState.set_flag(id)
				if shot == "title_mago":
					GameState.character = "mago"
				GameState.save_enabled = true
				GameState.save_game()
				GameState.save_enabled = false
				await RoomManager.show_title()
				await _save(args[0], shot, 0.6)
				for suffix: String in ["", ".bak"]:
					DirAccess.remove_absolute(GameState.save_path + suffix)
			"pause":
				for id in ["sword", "hammer", "boss", "visited/radura", "visited/bosco", "visited/d1", "visited/d2", "ember/bosco/a", "ember/bosco/b", "ember/d1/a"]:
					GameState.set_flag(id)
				await RoomManager.go_to("res://rooms/d2.tscn", "checkpoint", true)
				await get_tree().create_timer(0.5).timeout
				RoomManager.pause()
				await _save(args[0], shot, 0.5)
			"mission", "mission_end":
				for id in ["sword", "hammer", "notte", "visited/faro_scogliera", "faro/scogliera_b", "faro/scogliera_c", "faro/scala_1"]:
					GameState.set_flag(id)
				if shot == "mission_end":
					for id in ["mago", "faro/scala_2", "faro/scala_3", "faro/lanterna", "faro/guardiano", "faro/acceso", "visited/faro_scala"]:
						GameState.set_flag(id)
				await RoomManager.go_to("res://rooms/faro_%s.tscn" % ("scala" if shot == "mission" else "lanterna"), "scala_1" if shot == "mission" else "lanterna", true)
				await get_tree().create_timer(0.5).timeout
				RoomManager.pause()
				await _save(args[0], shot, 0.5)
			"sky":
				GameState.new_game()
				# Figure complete, a metà e vuote, tutte con stelle che oggi si possono davvero avere.
				var taken := {"spada": 6, "corona": 8, "torre": 5, "lanterna": 2}
				var ids: Array = ["sword", "hammer", "boss", "notte"]
				for constellation: String in taken:
					var open: Array = StarSky.LIST[constellation].stars.map(func(star: Dictionary) -> String: return star.id).filter(StarSky.is_open)
					ids += open.slice(0, taken[constellation])
				for id: String in ids:
					GameState.set_flag(id)
				await RoomManager.go_to("res://rooms/d2.tscn", "checkpoint", true)
				await get_tree().create_timer(0.5).timeout
				RoomManager.pause()
				RoomManager.pause_menu.sky_button.pressed.emit()
				await _save(args[0], shot, 0.5)
			"fires":
				GameState.new_game()
				for id in ["sword", "hammer", "boss", "notte", "fuoco/torre", "fuoco/mura", "fuoco/cripta"]:
					GameState.set_flag(id)
				GameState.set_checkpoint("res://rooms/d2.tscn", "checkpoint")
				await RoomManager.open_realm()
				(RoomManager.screen as RealmMap).choose("regno")
				await _save(args[0], shot, 1.0)
			"cloak":
				GameState.new_game()
				for id: String in ["sword", "hammer", "boss", "notte", StarSky.BELL] + StarSky.LIST.campana.stars.map(func(star: Dictionary) -> String: return star.id):
					GameState.set_flag(id)
				await RoomManager.go_to("res://rooms/mura.tscn", "checkpoint", true)
				for enemy in RoomManager.current_room.find_children("*", "Enemy", true, false):
					enemy.queue_free()
				# Il nome del luogo e l'avviso se ne vanno da soli, e coprirebbero la corsa.
				await get_tree().create_timer(6.0).timeout
				Input.action_press("move_left")
				await _save(args[0], shot, 0.35)
				Input.action_release("move_left")
			"sunrise":
				GameState.new_game()
				for id: String in ["sword", "hammer", "boss", "notte", StarSky.BELL] + StarSky.ids():
					GameState.set_flag(id)
				await RoomManager.wait_for_dawn()
				var sunrise := RoomManager.screen as Sunrise
				while not sunrise._story.is_running():
					await get_tree().process_frame
				# La scena si porta a mano al momento voluto: non dipende da quanto va veloce il computer.
				sunrise._story.pause()
				sunrise._story.custom_step(SUNRISE_MOMENT)
				await _save(args[0], shot, 0.5)
				sunrise.skip()
				await _save(args[0], "sunrise_end", 1.5)
			"realm", "realm_lit", "realm_city":
				for id in ["sword", "hammer", "boss", "notte"] + (["seen/faro", "faro/acceso"] if shot != "realm" else []) + (["seen/citta"] if shot == "realm_city" else []):
					GameState.set_flag(id)
				await RoomManager.open_realm()
				await _save(args[0], shot, 1.0)
			"city_map":
				for id: String in ["sword", "hammer", "notte", "faro/acceso", "fuoco/citta_piazza", "fuoco/citta_tetti"]:
					GameState.set_flag(id)
				for room: String in MissionMap.LIST.citta.rooms:
					GameState.set_flag("visited/" + room)
				await RoomManager.go_to("res://rooms/citta_piazza.tscn", "checkpoint", true)
				await get_tree().create_timer(0.5).timeout
				RoomManager.pause()
				await _save(args[0], shot, 0.5)
			"touch":
				for id in ["sword", "hammer"]:
					GameState.set_flag(id)
				await RoomManager.go_to("res://rooms/bosco.tscn", "", true)
				RoomManager.touch.in_use = true
				Input.action_press("move_right")
				RoomManager.touch._hold(0, "right")
				await _save(args[0], shot, 0.7)
				RoomManager.touch._hold(0, "")
				RoomManager.hud.show_lore("Mille soldati difesero queste mura dalla notte.\nLa notte non venne. Vennero la fame e la noia.")
				await _save(args[0], "touch_lore", 0.8)
			"ending", "night":
				for i in 12:
					GameState.set_flag("ember/x/%d" % i)
				if shot == "night":
					GameState.set_flag("boss")
				await RoomManager.finish()
				_watch_frames()
				for i in 10:
					await _save(args[0], "%s%d" % [shot, i], 4.0)
	get_tree().quit()


## Il fotogramma più lungo di ogni secondo.
func _watch_frames() -> void:
	var last := Time.get_ticks_usec()
	var worst := 0
	var count := 0
	var second := last
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		count += 1
		last = now
		if now - second > 1e6:
			prints("fps", count, "peggiore %.1f ms" % (worst / 1000.0))
			second = now
			worst = 0
			count = 0


func _save(prefix: String, shot: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, shot])
