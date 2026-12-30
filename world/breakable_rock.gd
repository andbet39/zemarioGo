@tool
class_name BreakableRock
extends StaticBody3D
## Masso che chiude un passaggio: lo spaccano il martello, una bomba o la carica di un orco. L'origine è in alto a sinistra, come TerrainBlock.

const CELL := 2.0
const BLOCK := preload("res://assets/world/rock_block.glb")
const CHUNK := preload("res://assets/world/rock_chunk.glb")
const DUST := preload("res://visual/fx/dust.tscn")
const SPARKS := preload("res://visual/fx/sparks.tscn")
const CHUNKS_PER_CELL := 8

@export var flag := ""
## Se c'è questo progresso il masso non compare. Senza `flag`, fino ad allora torna ogni volta che si rientra.
@export var gone_flag := ""
@export var cells := Vector2i(1, 2)

var _shake_left := 0.0
var _pieces: Node3D


func _ready() -> void:
	if not Engine.is_editor_hint() and [flag, gone_flag].any(func(id: String) -> bool: return id != "" and GameState.has_flag(id)):
		queue_free()
		return
	var size := Vector3(cells.x * CELL, cells.y * CELL, 4.0)
	var center := Vector3(size.x / 2.0, -size.y / 2.0, -1.0)
	var shape := BoxShape3D.new()
	shape.size = size
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position = center
	add_child(solid)
	var hurtbox := Hurtbox.new()
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	hurtbox.target = self
	var zone := CollisionShape3D.new()
	zone.shape = shape
	zone.position = center
	hurtbox.add_child(zone)
	add_child(hurtbox)
	_pieces = Node3D.new()
	add_child(_pieces)
	for i in cells.x:
		for j in cells.y:
			for z: float in [0.0, -2.0]:
				var block: Node3D = BLOCK.instantiate()
				block.position = Vector3((i + 0.5) * CELL, -(j + 1) * CELL, z)
				# Girati di quarto in quarto: due blocchi vicini non si somigliano.
				block.rotation.y = 0.0
				_pieces.add_child(block)
				if (i + j) % 2 == 1:
					block.rotation.y = PI


func _process(delta: float) -> void:
	if _pieces != null and _shake_left > 0.0:
		_shake_left -= delta
		_pieces.position.x = 0.07 * sin(_shake_left * 90.0) if _shake_left > 0.0 else 0.0


func take_hit(hit: Hit) -> Hit.Result:
	if is_queued_for_deletion():
		return Hit.Result.IGNORED
	var side := signf(hit.source_x - (global_position.x + cells.x * CELL / 2.0))
	if not Hit.breaks_rocks(hit.type):
		_shake_left = 0.2
		Sound.play(&"clang", -6.0)
		_leave(SPARKS, Vector3(cells.x * CELL * (0.5 + 0.5 * side), -cells.y * CELL + 1.2, 0.8))
		return Hit.Result.BLOCKED
	_shatter(-side)
	return Hit.Result.HURT


func _shatter(away: float) -> void:
	for i in cells.x:
		for j in cells.y:
			var at := position + Vector3((i + 0.5) * CELL, -(j + 0.5) * CELL, 0.4)
			for k in CHUNKS_PER_CELL:
				var chunk := Flung.throw(get_parent(), CHUNK, at + Vector3(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8), 0.0), 1)
				chunk.velocity = Vector3(away * randf_range(1.0, 9.0), randf_range(3.0, 12.0), randf_range(-1.0, 6.0))
				chunk.scale = Vector3.ONE * randf_range(0.6, 1.5)
			_leave(DUST, at - position)
	Sound.play(&"rock_break")
	SideCamera.shake_from(self, 0.35, 0.35)
	queue_free()
	if flag != "":
		GameState.set_flag(flag)


func _leave(scene: PackedScene, at: Vector3) -> void:
	var node: Node3D = scene.instantiate()
	node.position = position + at
	get_parent().add_child(node)
