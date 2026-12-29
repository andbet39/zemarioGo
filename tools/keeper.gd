extends Node
## Immagini dello scontro con il guardiano del faro, fino al faro acceso. Argomenti: prefisso.
## Alla fine dice il fotogramma più lungo di ogni momento.

var _prefix := ""
var _worst := 0.0
var _last := 0
var _shooting := false


func _ready() -> void:
	GameState.save_enabled = false
	for id in ["notte", "sword", "hammer", "faro/cancello", "faro/lanterna"]:
		GameState.set_flag(id)
	_prefix = OS.get_cmdline_user_args().slice(1)[0]
	await RoomManager.go_to("res://rooms/faro_lanterna.tscn", "lanterna", true)
	var hero := RoomManager.hero
	var keeper: Keeper = RoomManager.current_room.get_node("Actors/Guardiano")
	await _wait(1.5)
	get_tree().create_timer(55.0, true, false, true).timeout.connect(func() -> void: get_tree().quit(1))
	_moment("")
	# Attraversa la soglia: è lei a svegliarlo.
	hero.appear(Vector3(9.5, 0, 0), 1)
	hero.set_invulnerable(500.0)
	await _wait(2.0)
	await _shoot("1in_piedi")
	keeper.take_hit(Hit.new(1, Hit.Type.SWORD, hero.position.x))
	await _wait(0.05)
	await _shoot("2parata")
	while not keeper.is_open():
		await get_tree().physics_frame
	hero.appear(Vector3(keeper.position.x - 2.4, 0, 0), 1)
	hero.set_invulnerable(500.0)
	await _wait(0.8)
	await _shoot("3in_ginocchio")
	keeper.take_hit(Hit.new(3, Hit.Type.HAMMER, 0.0))
	await _wait(0.3)
	await _shoot("4vola_il_lume")
	while not keeper.is_open():
		await get_tree().physics_frame
	keeper.take_hit(Hit.new(3, Hit.Type.HAMMER, 0.0))
	await _wait(2.4)
	await _shoot("5seconda_fase")
	while not keeper.is_open():
		await get_tree().physics_frame
	hero.appear(Vector3(keeper.position.x - 2.4, 0, 0), 1)
	_moment("scontro")
	keeper.take_hit(Hit.new(3, Hit.Type.HAMMER, 0.0))
	await _wait(0.5)
	await _shoot("6resa")
	while RoomManager.hud.lore_text() == "":
		await get_tree().physics_frame
	await _wait(1.0)
	await _shoot("7riga")
	while hero.character.id != "mago":
		await get_tree().physics_frame
	await _wait(0.15)
	await _shoot("8cambio")
	_moment("resa e cambio")
	hero.appear(Vector3(29, 0, 0), 1)
	await _wait(1.0)
	await _shoot("9bordo")
	Input.action_press("hammer")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("hammer")
	for i in 5:
		await _wait(1.25)
		await _shoot("a%d_faro" % i)
	_moment("faro")
	while not RoomManager.screen is RealmMap:
		await get_tree().physics_frame
	await _wait(2.5)
	await _shoot("b_mappa")
	get_tree().quit()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if not _shooting:
		_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now


func _moment(label: String) -> void:
	if label != "":
		print("%s: fotogramma più lungo %.1f ms" % [label, _worst])
	_worst = 0.0


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Salvare un'immagine ferma tutto: quei fotogrammi non contano.
func _shoot(shot: String) -> void:
	_shooting = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, shot])
	for i in 3:
		await get_tree().process_frame
	_shooting = false
