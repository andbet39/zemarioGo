extends Character
## Il Mago del faro: colpisce da lontano e porta la luce dove Arthur non arriva. Non rompe scudi né massi.

const STAFF := preload("res://KayKit_Adventurers_2.0_FREE/Assets/gltf/staff.gltf")
const DART := preload("res://hero/dart.tscn")
const LUME := preload("res://hero/lume.tscn")
const GLINT := preload("res://visual/fx/glint.tscn")
const AMBER := Color(1.0, 0.74, 0.34)

static var dart_attack := Hero.Attack.new(&"sword", &"Attack_Dart", Hit.Type.SPELL, 1, 0.45, 0.15, 0.15, 0.0)
static var lume_attack := Hero.Attack.new(&"hammer", &"Attack_Lume", Hit.Type.SPELL, 0, 0.60, 0.25, 0.25, 0.0)


func _init() -> void:
	title = "Ambrosius"
	model = preload("res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb")
	attacks = [dart_attack, lume_attack]
	controls = "J  dardo     K  lume"


func _owned_actions() -> Array[String]:
	return ["sword", "hammer"]


func strike(hero: Hero, attack: Hero.Attack) -> void:
	var spell: Spell = (DART if attack == dart_attack else LUME).instantiate()
	if spell is Dart and hero.is_unhurt() and StarSky.is_complete("spada"):
		(spell as Dart).piercing = 1
	spell.launch(hero)
	var glint: Node3D = GLINT.instantiate()
	glint.position = Vector3(Spell.TIP.x * hero.facing, Spell.HEIGHT + Spell.TIP.y, 0.8)
	glint.scale = Vector3.ONE * 0.7
	hero.add_child(glint)
	Sound.play(&"dart" if attack == dart_attack else &"lume", -5.0)


func dress(hero: Hero, _attack: Hero.Attack) -> void:
	hero.visual.clear(Hero.BACK)
	hero.visual.attach(Hero.HAND, STAFF)


## Il dardo è una punta con la scia, il lume una stella nel suo cerchio.
func draw_icon(canvas: CanvasItem, action: String, at: Vector2, scale: float, alpha := 1.0, edge := Color.TRANSPARENT) -> void:
	var amber := Color(AMBER, alpha)
	var steel := Color(STEEL, alpha)
	if action == "sword":
		for tail: Array in [[Vector2(-28, 12), Vector2(-4, -2), 4.0], [Vector2(-22, 26), Vector2(0, 4), 5.0], [Vector2(-10, 30), Vector2(6, 8), 4.0]]:
			stroke(canvas, at + tail[0] * scale, at + tail[1] * scale, tail[2] * scale, steel, edge)
		_fill(canvas, [Vector2(28, -28), Vector2(14, 12), Vector2(3, -3), Vector2(-12, -14)], at, scale, amber, edge)
	else:
		if edge.a > 0.0:
			canvas.draw_arc(at, 25.0 * scale, 0.0, TAU, 32, edge, 5.0 * scale + 5.0, true)
		canvas.draw_arc(at, 25.0 * scale, 0.0, TAU, 32, steel, 5.0 * scale, true)
		var star: Array = []
		for k in 8:
			star.append(Vector2.UP.rotated(TAU * k / 8.0) * (30.0 if k % 2 == 0 else 8.0))
		_fill(canvas, star, at, scale, amber, edge)


static func _fill(canvas: CanvasItem, points: Array, at: Vector2, scale: float, color: Color, edge: Color) -> void:
	var shape := PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return at + p * scale))
	if edge.a > 0.0:
		var ring := shape.duplicate()
		ring.append(shape[0])
		canvas.draw_polyline(ring, edge, 5.0, true)
	canvas.draw_colored_polygon(shape, color)
