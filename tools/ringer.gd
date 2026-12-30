extends Node
## Immagini del Campanile: lo scontro, la salita e la prima ora. Argomenti: prefisso, parte (scontro, salita, finale).

var _prefix := ""


func _ready() -> void:
	GameState.save_enabled = false
	var args := OS.get_cmdline_user_args().slice(1)
	_prefix = args[0]
	for id in ["notte", "sword", "hammer", "faro/acceso", "citta/cancello"] + ([] if args[1] == "scontro" else [RingerArena.FLAG]):
		GameState.set_flag(id)
	await RoomManager.go_to("res://rooms/citta_campanile.tscn", "checkpoint", true)
	await call("_" + args[1])
	get_tree().quit()


func _scontro() -> void:
	var hero := RoomManager.hero
	var arena: RingerArena = RoomManager.current_room.find_child("Arena", true, false)
	var ringer := arena.ringer
	await _wait(1.0)
	await _shoot("0_ingresso")
	hero.appear(Vector3(17.0, 0, 0), 1)
	hero.set_invulnerable(500.0)
	await _wait(1.8)
	await _shoot("1_sveglia")
	hero.appear(Vector3(24.0, 0, 0), 1)
	hero.set_invulnerable(500.0)
	while not ringer.is_exposed():
		await get_tree().physics_frame
	await _shoot("2_schianto")
	ringer.position.x = 29.4
	arena.bell.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	await _wait(0.6)
	await _shoot("3_stordito")
	ringer.take_hit(Hit.new(9, Hit.Type.SWORD, 0.0))
	ringer.health.damage(3)
	ringer.phase = 3
	ringer._slams = 9
	ringer.phase_changed.emit(2)
	hero.appear(arena.ledges[0].position, 1)
	hero.set_invulnerable(500.0)
	while not ringer.is_ringing() or ringer._state != Ringer.State.TOLL:
		await get_tree().physics_frame
	await _wait(0.8)
	await _shoot("4_sta_per_suonare")
	await _wait(1.6)
	await _shoot("5_acqua")


func _salita() -> void:
	var hero := RoomManager.hero
	var raft: TowerRaft = RoomManager.current_room.find_child("Zattera", true, false)
	hero.appear(Vector3(24.8, 0, 0), 1)
	await _wait(0.6)
	await _shoot("6_campana")
	raft.call_water()
	hero.appear(raft.position, 1)
	hero.set_invulnerable(500.0)
	for height: float in [6.0, 12.6, 19.0, 26.0]:
		while raft.position.y < height:
			await get_tree().physics_frame
		await _shoot("7_salita_%d" % height)


func _finale() -> void:
	var hero := RoomManager.hero
	var raft: TowerRaft = RoomManager.current_room.find_child("Zattera", true, false)
	var bell: GreatBell = RoomManager.current_room.find_child("CampanaGrande", true, false)
	Water.here().fill(TowerRaft.TOP, 0.1)
	Water.here().carrier = raft
	await _wait(0.5)
	hero.appear(Vector3(32.6, 26.0, 0.0), 1)
	RoomManager.camera.snap()
	await _wait(1.2)
	await _shoot("8_cella")
	bell.take_hit(Hit.new(1, Hit.Type.SWORD, 0.0))
	for i in 4:
		await _wait(1.9)
		await _shoot("9_ora_%d" % i)
	while not RoomManager.screen is RealmMap:
		await get_tree().physics_frame
	await _wait(2.0)
	await _shoot("9_ora_mappa")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shoot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, shot])
