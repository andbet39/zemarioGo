class_name Hitbox
extends Area3D
## La zona colpita da un attacco. È figlia di chi attacca. Finché è attiva colpisce ogni
## bersaglio una volta sola, compreso chi c'era già dentro.

signal landed(result: Hit.Result, target: Node)

var _damage := 0
var _type := Hit.Type.ENEMY
var _left := 0.0
var _struck: Array[Hurtbox] = []


func _init() -> void:
	monitorable = false


func activate(damage: int, type: Hit.Type, seconds: float) -> void:
	_damage = damage
	_type = type
	_left = seconds
	# Un elenco nuovo a ogni colpo: chi tiene quello di prima non se lo vede svuotare.
	_struck = []


## Chi è già stato colpito da questo colpo. È l'elenco vero: aggiungendo qualcuno, la zona lo salta.
func struck() -> Array[Hurtbox]:
	return _struck


func deactivate() -> void:
	_left = 0.0


func is_active() -> bool:
	return _left > 0.0


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null or hurtbox in _struck:
			continue
		_struck.append(hurtbox)
		var hit := Hit.new(_damage, _type, (get_parent() as Node3D).global_position.x)
		landed.emit(hurtbox.receive(hit), hurtbox.target)
		# Chi riceve il colpo può averla spenta, per esempio respingendo chi attacca.
		if not is_active():
			return
	_left -= delta
