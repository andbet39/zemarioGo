class_name WindSpecks
extends Node3D
## Il vento che si vede: strisce d'aria e foglie. Nascono solo dove il vento passa davvero, quindi dietro
## un muro l'aria è ferma: si capisce dove ripararsi anche senza audio.

const STREAKS := 96
const LEAVES := 56
## Quanto lontano dall'eroe nascono.
const AROUND := 18.0
## Quante al secondo, durante l'avviso e durante la raffica.
const STREAK_RATE := {&"warning": 9.0, &"gust": 150.0}
const LEAF_RATE := {&"warning": 20.0, &"gust": 42.0}
const LEAF_COLORS: Array[Color] = [Color(0.78, 0.48, 0.3), Color(0.55, 0.4, 0.52), Color(0.86, 0.62, 0.4)]


class Speck:
	var at: Vector3
	var speed: float
	var age := 0.0
	var life: float
	var length: float
	var spin := 0.0
	var color := Color.WHITE


var zone: WindZone

var _streaks: Array[Speck] = []
var _leaves: Array[Speck] = []
var _streak_debt := 0.0
var _leaf_debt := 0.0

@onready var _streak_mesh: MultiMesh = _room_for($Streaks, STREAKS)
@onready var _leaf_mesh: MultiMesh = _room_for($Leaves, LEAVES)


func _process(delta: float) -> void:
	var phase := zone.phase()
	var hero := zone._hero
	if hero != null and phase != &"calm":
		_streak_debt = minf(_streak_debt + STREAK_RATE[phase] * delta, 9.0)
		_leaf_debt = minf(_leaf_debt + LEAF_RATE[phase] * delta, 6.0)
		while _streak_debt >= 1.0:
			_streak_debt -= 1.0
			_be_born(_streaks, STREAKS, hero, phase, false)
		while _leaf_debt >= 1.0:
			_leaf_debt -= 1.0
			_be_born(_leaves, LEAVES, hero, phase, true)
	_move(_streaks, _streak_mesh, delta, false)
	_move(_leaves, _leaf_mesh, delta, true)


func _be_born(into: Array[Speck], limit: int, hero: Hero, phase: StringName, leaf: bool) -> void:
	if into.size() >= limit:
		return
	var half := zone.size.x / 2.0
	var middle := zone.global_position
	var at := Vector3(
			clampf(hero.global_position.x + randf_range(-AROUND, AROUND), middle.x - half, middle.x + half),
			middle.y + zone.size.y * randf_range(0.02, 1.0) ** 1.6, randf_range(-1.6, 1.8))
	if zone.is_covered(at):
		return
	var strong := phase == &"gust"
	var speck := Speck.new()
	speck.at = at
	speck.speed = randf_range(9.0, 15.0) if leaf else randf_range(24.0, 36.0)
	speck.speed *= 1.0 if strong else 0.55
	speck.life = randf_range(0.7, 1.3) if leaf else randf_range(0.28, 0.5)
	speck.length = randf_range(0.16, 0.3) if leaf else randf_range(1.6, 3.6)
	speck.spin = randf_range(-9.0, 9.0)
	speck.color = LEAF_COLORS.pick_random() if leaf else Color(0.62, 0.74, 1.0, 1.0 if strong else 0.5)
	# Si ferma contro ciò che incontra, invece di attraversarlo.
	var from := Vector3(at.x, at.y, 0.0)
	var way := Vector3(zone.direction * speck.speed * speck.life, 0.0, 0.0)
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, WindZone.WORLD_LAYER))
	if not wall.is_empty():
		speck.life = maxf(absf(wall.position.x - at.x) / speck.speed, 0.05)
	into.append(speck)


func _move(specks: Array[Speck], mesh: MultiMesh, delta: float, leaf: bool) -> void:
	for i in range(specks.size() - 1, -1, -1):
		var speck := specks[i]
		speck.age += delta
		if speck.age >= speck.life:
			specks.remove_at(i)
			continue
		speck.at.x += zone.direction * speck.speed * delta
		if leaf:
			speck.at.y += sin(speck.age * 7.0 + speck.spin) * 1.6 * delta
	for i in specks.size():
		var speck := specks[i]
		var shape := Basis.from_scale(Vector3(speck.length, 1.0, 1.0))
		if leaf:
			shape = Basis(Vector3(0.4, 0.5, 0.77).normalized(), speck.spin + speck.age * speck.spin * 1.4) * Basis.from_scale(Vector3.ONE * speck.length)
		mesh.set_instance_transform(i, Transform3D(shape, speck.at))
		mesh.set_instance_color(i, Color(speck.color, speck.color.a * sin(PI * clampf(speck.age / speck.life, 0.0, 1.0))))
	# Il primo resta sempre, invisibile: la scheda grafica lo prepara mentre c'è ancora il velo.
	if specks.is_empty():
		mesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), zone.global_position))
		mesh.set_instance_color(0, Color(1, 1, 1, 0.01))
	mesh.visible_instance_count = maxi(specks.size(), 1)


static func _room_for(node: MultiMeshInstance3D, count: int) -> MultiMesh:
	var mesh := node.multimesh.duplicate() as MultiMesh
	mesh.instance_count = count
	mesh.visible_instance_count = 0
	node.multimesh = mesh
	return mesh
