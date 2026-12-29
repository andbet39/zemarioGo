class_name StairRoom
extends Room
## L'interno del faro: dalle finestre entrano luna e vento; le ruote della lente girano solo a faro acceso.

const WINDOW_LIGHT := preload("res://world/scenery/window_light.tscn")
const TURN_SPEED := 0.35
const SHAFT := preload("res://world/scenery/shaders/light_shaft.gdshader")
## Le feritoie di faro_well: angolo sulla parete e quota. Gli stessi numeri di make_faro.py.
const SLITS: Array[Vector2] = [Vector2(0.95, 5.0), Vector2(1.57, 12.6), Vector2(2.2, 6.2), Vector2(1.0, 15.6), Vector2(2.15, 16.4)]
const WALL := Vector2(22.0, 15.8)

var _wheels: Array[Node] = []


func _ready() -> void:
	for window: Node3D in $Scenery.find_children("Finestra*", "Node3D", false, false):
		var inward := -1.0 if window.position.x > bounds.get_center().x else 1.0
		var shaft: Node3D = WINDOW_LIGHT.instantiate()
		shaft.position = window.position + Vector3(inward * 0.6, 6.0, -1.6)
		shaft.scale = Vector3(inward, 1.0, 1.0) * 1.35
		add_child(shaft)
		var moon := OmniLight3D.new()
		moon.light_color = Backdrop.MOONLIGHT
		moon.light_energy = 3.0
		moon.omni_range = 9.0
		moon.position = window.position + Vector3(inward * 1.4, 3.4, 1.2)
		add_child(moon)
		# Dalla finestra passa l'aria, non chi gioca. È oltre il bordo del vento, quindi non fa da riparo.
		var pane := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = Vector3(1.0, 6.4, 4.0)
		pane.position = window.position + Vector3(-inward * 0.7, 3.0, 0.0)
		pane.add_child(shape)
		add_child(pane)
	for well: Node3D in $Scenery.find_children("FaroWell*", "Node3D", false, false):
		for slit in SLITS:
			_shaft(well.position + Vector3(cos(slit.x) * WALL.x, slit.y + 1.8, -sin(slit.x) * WALL.y + 1.2))
	# La cima è scoperchiata: il chiarore scende e si perde verso il fondo.
	var top := SpotLight3D.new()
	top.light_color = Color(0.55, 0.66, 1.0)
	top.light_energy = 26.0
	top.spot_range = 78.0
	top.spot_angle = 34.0
	top.spot_attenuation = 0.6
	top.position = Vector3(bounds.get_center().x, 62.0, -9.0)
	top.rotation_degrees.x = -96.0
	add_child(top)
	if GameState.has_flag("faro/acceso"):
		_wheels = $Scenery.find_children("Ruota*", "Node3D", false, false)
	super()


## Una lama di luna che taglia l'aria della torre.
func _shaft(at: Vector3) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHAFT
	material.set_shader_parameter(&"strength", 0.3)
	material.set_shader_parameter(&"slant", 6.5 if at.x < bounds.get_center().x else -6.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 13.0)
	quad.center_offset = Vector3(0, -6.0, 0)
	var blade := MeshInstance3D.new()
	blade.mesh = quad
	blade.material_override = material
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.position = at
	add_child(blade)


func _process(delta: float) -> void:
	for i in _wheels.size():
		(_wheels[i] as Node3D).rotation.z += delta * TURN_SPEED * (1.0 if i % 2 == 0 else -1.0)
