class_name KeeperArena
extends Area3D
## Lo scontro con il guardiano del faro. Quando si arrende non muore nessuno: si riconosce, dice una riga,
## e da lì in poi si gioca con lui.

const KEEPER_NAME := "Il guardiano del lume"
const LINE := "È già notte? Allora posso smettere di aspettare."
## Prima della riga, un attimo di silenzio.
const HUSH_SECONDS := 1.4
const LINE_SECONDS := 4.2

@export var keeper: Keeper
@export var entrance: Gate

var started := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	if GameState.has_flag("faro/guardiano"):
		return
	_prepare()
	body_entered.connect(_on_body_entered)
	keeper.yielded.connect(_on_yielded)


## Mostra un istante una brace, minuscola e ferma: così la prima non fa scatti.
func _prepare() -> void:
	var orb: Node3D = Keeper.ORB.instantiate()
	orb.process_mode = Node.PROCESS_MODE_DISABLED
	orb.scale = Vector3.ONE * 0.001
	orb.position = Vector3(0.0, -4.0, -3.0)
	add_child(orb)
	orb.create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE).tween_callback(orb.queue_free).set_delay(0.8)


func _on_body_entered(body: Node3D) -> void:
	if started or not body is Hero:
		return
	started = true
	entrance.close()
	Sound.music(&"boss", 0.8)
	RoomManager.hud.show_boss(KEEPER_NAME, keeper.health)
	keeper.wake()


func _on_yielded() -> void:
	# Prima di tutto si salva: chi chiude il gioco adesso ritrova il Mago libero.
	GameState.set_flag("faro/guardiano")
	GameState.set_flag("mago")
	RoomManager.hud.hide_boss()
	Sound.music(&"", 1.0)
	await get_tree().create_timer(HUSH_SECONDS, false).timeout
	RoomManager.hud.show_lore(LINE)
	await get_tree().create_timer(LINE_SECONDS, false).timeout
	RoomManager.hud.show_lore("")
	_hand_over()
	entrance.open()
	Sound.music(&"surface", 3.0)


## Il vecchio si rialza, e i comandi passano a lui. Arthur si riprende al braciere.
func _hand_over() -> void:
	var hero := RoomManager.hero
	if RoomManager.transitioning or not hero.is_alive():
		return
	var farewell: Node3D = Keeper.POP.instantiate()
	farewell.position = hero.position + Vector3(0.0, 1.2, 0.4)
	RoomManager.current_room.add_child(farewell)
	hero.appear(Vector3(keeper.position.x, 0.0, 0.0), 1)
	keeper.queue_free()
	RoomManager.change_character("mago")
	RoomManager.hud.show_hint(TouchPad.words(Beacon.HINT_LUME, Beacon.HINT_LUME_TOUCH))
