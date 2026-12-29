class_name BossArena
extends Area3D
## Lo scontro con il Re: quando l'eroe entra i cancelli si chiudono e il Re si sveglia;
## alla fine si riaprono e la strada per il bosco è libera.

const BOSS_NAME := "Aldric, il Re che non dorme"
const CALM_SECONDS := 3.0

@export var boss: Boss
@export var entrance: Gate

var started := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	if GameState.has_flag("boss"):
		return
	Sound.music.call_deferred(&"")
	_prepare()
	body_entered.connect(_on_body_entered)
	boss.defeated.connect(_on_defeated)
	boss.awakened.connect(func() -> void: RoomManager.hud.show_boss(BOSS_NAME, boss.health))


## Mostra un istante, minuscoli e fermi, l'onda e le pietre: così la prima volta non fanno scatti.
func _prepare() -> void:
	var box := Node3D.new()
	box.scale = Vector3.ONE * 0.001
	box.position = Vector3(-8.0, -2.0, 0.0)
	add_child(box)
	for scene in [Boss.WAVE, Boss.STONE, Armored.SHIELD]:
		var thing: Node = scene.instantiate()
		thing.process_mode = Node.PROCESS_MODE_DISABLED
		box.add_child(thing)
	box.create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE).tween_callback(box.queue_free).set_delay(0.8)


func _on_body_entered(body: Node3D) -> void:
	if started or not body is Hero:
		return
	started = true
	entrance.close()
	Sound.music(&"boss", 0.8)
	boss.wake()


func _on_defeated() -> void:
	RoomManager.hud.hide_boss()
	Sound.music(&"", 0.6)
	await get_tree().create_timer(CALM_SECONDS, false).timeout
	entrance.open()
	Sound.music(&"dungeon", 3.0)
	RoomManager.hud.show_hint("Il cancello verso il bosco è aperto")
