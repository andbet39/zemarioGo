extends Node3D
## Solo per la stanza di prova: mostra la vita e ricomincia quando si muore.
## Cuori a schermo e ripartenza dal checkpoint sostituiranno questo script.

const RESTART_SECONDS := 1.6

@onready var _hero: Hero = $Hero
@onready var _life: Label = $Help/Life


func _ready() -> void:
	_hero.health.changed.connect(_show_life)
	_hero.died.connect(_restart)
	_show_life(_hero.health.points, _hero.health.max_points)


func _show_life(points: int, max_points: int) -> void:
	_life.text = "Vita: %d/%d" % [points, max_points]


func _restart() -> void:
	await get_tree().create_timer(RESTART_SECONDS).timeout
	# Le prove automatiche caricano la stanza dentro un'altra scena: lì non si ricarica nulla.
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
