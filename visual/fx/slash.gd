extends MeshInstance3D
## Scia ad arco di un fendente verso destra; scale.x = -1 la gira. Sparisce da sola.

const SECONDS := 0.12
const FROM_ANGLE := deg_to_rad(105.0)
const TO_ANGLE := deg_to_rad(-35.0)
const RADIUS := 1.75
const THICKNESS := 0.75
const STEPS := 14
const COLOR := Color(1.0, 0.95, 0.86)

## Resta sempre in vita: se sparisse con l'ultima scia, il browser ricompilerebbe il programma a ogni fendente.
static var look := _look()


func _ready() -> void:
	mesh = arc()
	var material: StandardMaterial3D = look.duplicate()
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


static func _look() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.vertex_color_use_as_albedo = true
	# Senza chiederlo, un materiale mai disegnato non tiene in vita nessun programma.
	material.get_rid()
	return material


## Falce sottile in coda e larga in testa. La usa anche la falce di luce (Sickle).
static func arc() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var angle := lerpf(FROM_ANGLE, TO_ANGLE, t)
		var way := Vector3(cos(angle), sin(angle), 0.0)
		tool.set_color(Color(COLOR, 0.9 * t))
		tool.add_vertex(way * RADIUS)
		tool.set_color(Color(COLOR, 0.35 * t))
		tool.add_vertex(way * (RADIUS - THICKNESS * sin(t * PI * 0.85)))
	return tool.commit()
