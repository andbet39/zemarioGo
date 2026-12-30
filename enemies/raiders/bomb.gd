class_name Bomb
extends CharacterBody3D
## Bomba dei goblin: vola, rotola e scoppia ferendo tutti, chi l'ha lanciata compreso. In acqua si spegne.
## Colpita, torna indietro: da allora non ferisce più l'eroe e scoppia sul primo mostro che incontra.

const GRAVITY := 32.0
const FLIGHT_SECONDS := 0.75
const FUSE_SECONDS := 1.4
const RADIUS := 0.3
const REACH := 1.8
const HERO_DAMAGE := 1
const ENEMY_DAMAGE := 2
const RETURN_SPEED := 12.0
const RETURN_LIFT := 5.0
## Quanto rallenta rotolando, e quanto rimbalza.
const FRICTION := 9.0
const BOUNCE := 0.35
## Le aree che si possono colpire: l'eroe e tutto il resto.
const TARGETS := 24
const HERO_LAYER := 8
const BLAST := preload("res://visual/fx/blast.tscn")

var _left := FUSE_SECONDS
var _returned := false

@onready var _model: Node3D = $Model


## Parte da `from` e cade in `to` dopo FLIGHT_SECONDS; la miccia è già accesa.
func throw(from: Vector3, to: Vector3) -> void:
	position = from
	_left = FUSE_SECONDS
	velocity = (to + Vector3.UP * RADIUS - from) / FLIGHT_SECONDS + Vector3.UP * GRAVITY * FLIGHT_SECONDS / 2.0
	velocity.z = 0.0
	if from.is_equal_approx(to):
		velocity = Vector3.ZERO
	Sound.play(&"fuse", -4.0)


func _physics_process(delta: float) -> void:
	_left -= delta
	velocity.y -= GRAVITY * delta
	var falling := velocity.y
	var rolling := velocity.x
	move_and_slide()
	_model.rotation.z -= velocity.x * delta / RADIUS * 0.6
	if is_on_floor():
		velocity.y = -falling * BOUNCE if falling < -6.0 else 0.0
		if not _returned:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	if Water.here() != null and Water.here().depth(global_position) > 0.0:
		_drown()
	elif _left <= 0.0 or _returned and (_meets_enemy() or is_on_wall() and absf(rolling) > 1.0):
		_explode()


## La rispedisce chiunque la colpisca con un'arma, dalla parte in cui guarda chi colpisce.
func take_hit(hit: Hit) -> Hit.Result:
	if hit.type in [Hit.Type.ENEMY, Hit.Type.BLAST] or is_queued_for_deletion():
		return Hit.Result.IGNORED
	_returned = true
	_left = FUSE_SECONDS
	var side := signf(global_position.x - hit.source_x)
	velocity = Vector3((side if side != 0.0 else 1.0) * RETURN_SPEED, RETURN_LIFT, 0.0)
	Sound.play(&"clang", -8.0)
	return Hit.Result.HURT


func _meets_enemy() -> bool:
	return _touched(RADIUS + 0.15).any(func(zone: Hurtbox) -> bool: return zone.target is Enemy and zone.target.is_alive())


func _touched(radius: float) -> Array[Hurtbox]:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	query.shape = ball
	query.transform.origin = global_position
	query.collision_mask = TARGETS & ~HERO_LAYER if _returned else TARGETS
	query.collide_with_bodies = false
	query.collide_with_areas = true
	var found: Array[Hurtbox] = []
	for contact in get_world_3d().direct_space_state.intersect_shape(query):
		if contact.collider is Hurtbox and (contact.collider as Hurtbox).target != self:
			found.append(contact.collider)
	return found


func _explode() -> void:
	for zone in _touched(REACH):
		zone.receive(Hit.new(HERO_DAMAGE if zone.target is Hero else ENEMY_DAMAGE, Hit.Type.BLAST, global_position.x))
	var burst: Node3D = BLAST.instantiate()
	burst.position = position + Vector3(0.0, 0.2, 0.4)
	get_parent().add_child(burst)
	Sound.play(&"blast")
	SideCamera.shake_from(self, 0.22, 0.25)
	queue_free()


func _drown() -> void:
	Water.here().splash(global_position.x)
	queue_free()
