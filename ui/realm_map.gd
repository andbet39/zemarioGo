class_name RealmMap
extends Node3D
## La mappa del regno: un plastico al buio dove si vede solo ciò che i fuochi rischiarano.
## Ogni luogo è un pulsante vero posato sul suo punto; dove arde più di un fuoco si sceglie da quale partire.

const RELIEF := preload("res://assets/world/realm_relief.glb")
const SEA := preload("res://world/scenery/shaders/realm_sea.gdshader")
const MIST := preload("res://world/scenery/shaders/realm_mist.gdshader")
const HALO := preload("res://world/flame/halo_far.gdshader")
const FLAME := preload("res://world/flame/flame.gdshader")
const FOREST := preload("res://world/scenery/materials/forest_near.tres")
const COLOSSUS := preload("res://world/scenery/colossus.tscn")
const TREES: Array[PackedScene] = [
	preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_A_Color1.gltf"),
	preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_B_Color1.gltf"),
	preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_3_C_Color1.gltf"),
]
## Miniature: modello, posto, giro, grandezza.
const MINIATURES := [
	[preload("res://assets/world/castle_portal.glb"), Vector3(-23.4, 0.7, -3.4), 18.0, 0.36],
	[preload("res://assets/world/tower.glb"), Vector3(-27.0, 0.8, -4.0), 0.0, 0.38],
	[preload("res://assets/world/tower.glb"), Vector3(-19.9, 0.8, -4.4), 40.0, 0.3],
	[preload("res://assets/world/rampart.glb"), Vector3(-16.8, 0.6, -3.4), -14.0, 0.26],
	[preload("res://assets/world/giant_ribs.glb"), Vector3(-9.6, 0.2, 6.6), -18.0, 0.24],
	[preload("res://assets/world/faro_tower.glb"), Vector3(7.2, 1.3, -2.4), 0.0, 0.15],
	[preload("res://assets/world/wreck.glb"), Vector3(12.6, -0.3, 1.6), -28.0, 0.15],
	[preload("res://assets/world/basalt.glb"), Vector3(3.2, -0.2, 0.6), 0.0, 0.2],
	[preload("res://assets/world/basalt_arch.glb"), Vector3(21.5, 0.2, -5.6), 14.0, 0.2],
	[preload("res://assets/world/skull_gate.glb"), Vector3(17.6, 0.8, 7.0), 0.0, 0.3],
	# La città: tre cupole e il campanile, che escono dall'acqua.
	[preload("res://assets/city/dome.glb"), Vector3(-1.0, 0.5, 9.4), 0.0, 0.62],
	[preload("res://assets/city/dome.glb"), Vector3(1.6, 0.3, 8.6), 25.0, 0.48],
	[preload("res://assets/city/dome.glb"), Vector3(-3.0, 0.2, 10.4), 10.0, 0.4],
	[preload("res://assets/city/campanile_far.glb"), Vector3(3.2, 0.0, 9.6), 0.0, 0.3],
]
## Boschi: angolo, misure, quanti, quota.
const WOODS := [
	[Rect2(-23, -0.5, 6, 2.6), 26, 0.4], [Rect2(-21.5, 6.6, 9, 4.8), 54, 0.4], [Rect2(-12.6, 0.2, 3.6, 2.4), 14, 0.4],
	[Rect2(-33, 3.5, 9, 8), 60, 0.8], [Rect2(-16, -9, 7, 5), 34, 0.4], [Rect2(-5, -12.6, 5.5, 2.4), 16, 0.5],
]
## Larghezza e profondità del plastico: `at` da 0 a 1 ci cammina sopra.
const PLANE := Vector2(60, 34)
const HEIGHTS := {"regno": 1.2, "faro": 1.6, "citta": 1.0}
const FAR_HEIGHT := 1.6
## Quanto si abbassa il lago dopo la prima ora: affiorano le rive.
const EBB := 0.6
const TOUCH := Vector2(236, 140)
const DRIFT := 0.5
## La lista dei fuochi: quanto il riquadro sporge attorno alle voci e quanto resta dai bordi.
const LIST_PAD := 16.0
const LIST_GAP := 12.0

var _sea: MeshInstance3D
var back_button: Button
## Visibile mentre si sceglie da quale fuoco partire.
var fire_list: Menu

## Sotto la lista: scurisce il resto e raccoglie il tocco che la chiude.
var _outside: ColorRect
var _choosing := ""
## La forma dello schermo per cui la lista è stata messa a posto.
var _listed_for := Vector2.ZERO
var _places: Dictionary[String, Button] = {}
var _fires: Dictionary[String, Dictionary] = {}
var _camera: Camera3D
var _still: Vector3
var _time := 0.0


func _ready() -> void:
	# Aperta da sola non c'è una partita in memoria: tornando al fuoco ne scriverebbe una vuota su quella vera.
	if RoomManager.screen == null:
		GameState.save_enabled = false
		RoomManager.screen = self
	Sound.music(&"title", 2.0)
	Sound.set_echo(0.0)
	Backdrop._show_night(1.0)
	_build_air()
	_build_land()
	_build_fires()
	_build_words()
	_follow()
	var first := Places.first_new()
	if first == "":
		first = Places.of_room(GameState.checkpoint_room)
	var chosen := button_of(first if first != "" else "regno")
	(back_button if chosen.disabled else chosen).grab_focus()


func _exit_tree() -> void:
	Backdrop._show_night(0.0)


## A che altezza è l'acqua del plastico.
func sea_level() -> float:
	return _sea.position.y


func button_of(id: String) -> Button:
	return _places[id]


## In un luogo mai visto, o con un fuoco solo, non c'è niente da scegliere: si parte.
func choose(id: String) -> void:
	if RoomManager.transitioning or fire_list.visible or not Places.can_travel(id):
		return
	var fires := Places.fires(id)
	if Places.is_new(id) or fires.size() < 2:
		RoomManager.travel(id)
	else:
		_open_list(id, fires)


func _go_back() -> void:
	RoomManager.start_from_save()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# Partito il viaggio non risponde più niente.
		if RoomManager.transitioning:
			return
		if fire_list.visible:
			_close_list()
		else:
			_go_back()


func _process(delta: float) -> void:
	_time += delta
	_camera.position = _still + Vector3(sin(_time * 0.13) * DRIFT, sin(_time * 0.19) * DRIFT * 0.3, 0)
	for id: String in _fires:
		var fire: Dictionary = _fires[id]
		var flicker := 1.0 + sin(_time * 8.0 + fire.seed) * 0.06 + sin(_time * 19.0 + fire.seed) * 0.04
		# Un luogo nuovo chiama: il suo fuoco respira.
		if fire.new:
			flicker *= 1.0 + 0.45 * sin(_time * 2.6)
		(fire.light as OmniLight3D).light_energy = fire.power * flicker
		(fire.halo as ShaderMaterial).set_shader_parameter(&"strength", fire.glow * flicker)
	_follow()
	if fire_list.visible and _listed_for != get_viewport().get_visible_rect().size:
		_place_list()


## I pulsanti restano sopra i loro luoghi, qualunque sia la forma dello schermo.
func _follow() -> void:
	var size := get_viewport().get_visible_rect().size
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.x / size.y < 1.7 else Camera3D.KEEP_HEIGHT
	_camera.fov = 48.0 if _camera.keep_aspect == Camera3D.KEEP_WIDTH else 28.5
	for id: String in _places:
		_places[id].position = (_camera.unproject_position(_ground(id)) - TOUCH * Vector2(0.5, 0.42)).clamp(Vector2.ZERO, size - TOUCH)


func _ground(id: String) -> Vector3:
	return _spot(Places.LIST[id].at, HEIGHTS.get(id, FAR_HEIGHT))


func _spot(at: Vector2, height: float) -> Vector3:
	return Vector3((at.x - 0.5) * PLANE.x, height, (at.y - 0.5) * PLANE.y)


func _build_air() -> void:
	_camera = Camera3D.new()
	_still = Vector3(-2.4, 41.5, 47.5)
	_camera.position = _still
	_camera.rotation_degrees.x = -41.0
	_camera.far = 160.0
	add_child(_camera)
	_camera.make_current()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.02, 0.025, 0.09)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.3, 0.36, 0.8)
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	air.tonemap_white = 5.0
	air.glow_enabled = true
	air.glow_intensity = 0.6
	air.glow_hdr_threshold = 1.1
	air.ssao_enabled = true
	air.ssao_radius = 1.2
	air.adjustment_enabled = true
	air.adjustment_contrast = 1.06
	air.adjustment_saturation = 1.1
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-34, 152, 0)
	moon.light_color = Backdrop.MOONLIGHT
	moon.light_energy = 1.3
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.directional_shadow_max_distance = 110.0
	add_child(moon)


func _build_land() -> void:
	add_child(RELIEF.instantiate())
	for item: Array in MINIATURES:
		var mini: Node3D = item[0].instantiate()
		mini.position = item[1]
		mini.rotation_degrees.y = item[2]
		mini.scale = Vector3.ONE * float(item[3])
		add_child(mini)
	for i in WOODS.size():
		var wood := ForestLayer.new()
		wood.models = TREES
		wood.area = WOODS[i][0]
		wood.count = WOODS[i][1]
		wood.scale_range = Vector2(0.22, 0.4)
		wood.material = FOREST
		wood.random_seed = 40 + i
		wood.position.y = WOODS[i][2]
		add_child(wood)
	var giant: Colossus = COLOSSUS.instantiate()
	giant.position = Vector3(-2.6, -1.4, -4.4)
	giant.rotation_degrees.y = -20.0
	giant.scale = Vector3.ONE * 3.4
	add_child(giant)
	giant.sleep = 1.0
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(170, 110)
	sea.mesh = plane
	var water := ShaderMaterial.new()
	water.shader = SEA
	sea.material_override = water
	sea.position = Vector3(0, -EBB if GameState.has_flag(StarSky.BELL) else 0.0, -10)
	_sea = sea
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	water.set_shader_parameter(&"fires", _reflections())
	for at in Places.FAR_LIGHTS:
		_cloud(_spot(at, 3.4), Vector2(17, 11), 0.85)
		_cloud(_spot(at, 4.6) + Vector3(2, 0, 1.2), Vector2(13, 8), 0.6)
	# Ai bordi il mondo si perde nella nebbia.
	for edge: Array in [[Vector3(0, 5, -25), Vector2(120, 22)], [Vector3(-39, 5.4, -4), Vector2(26, 50)], [Vector3(38, 5, 0), Vector2(26, 54)], [Vector3(4, 5, 19), Vector2(100, 9)]]:
		_cloud(edge[0], edge[1], 0.95)


func _cloud(at: Vector3, size: Vector2, density: float) -> void:
	var cloud := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	cloud.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = MIST
	material.set_shader_parameter(&"density", density)
	cloud.material_override = material
	cloud.position = at
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)


func _reflections() -> Array[Vector4]:
	var found: Array[Vector4] = []
	for id: String in Places.LIST:
		var at := _ground(id)
		found.append(Vector4(at.x, 0, at.z, 1.0 if Places.can_travel(id) else 0.0))
	for spot in Places.FAR_LIGHTS:
		var at := _spot(spot, 0)
		found.append(Vector4(at.x, 0, at.z, 0.3))
	found.resize(6)
	return found


func _build_fires() -> void:
	for id: String in Places.LIST:
		if Places.can_travel(id):
			_fire(id, _ground(id) + Vector3(0, 0, 1.0), 7.5, 11.0, 0.34, 1.5, Places.is_new(id))
	for i in Places.FAR_LIGHTS.size():
		_fire("lume%d" % i, _spot(Places.FAR_LIGHTS[i], 2.4), 1.6, 5.0, 0.2, 0.0, false)
	if Places.state("faro") == Places.State.DONE:
		var beam := LightBeam.new()
		beam.length = 34.0
		beam.width = 3.0
		beam.flare = 9.0
		beam.position = Vector3(7.2, 1.3 + 36.8 * 0.15, -2.4)
		add_child(beam)


func _fire(id: String, at: Vector3, power: float, reach: float, glow: float, flame: float, new: bool) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.56, 0.22)
	light.omni_range = reach
	light.position = at + Vector3(0, 1.8, 0.8)
	add_child(light)
	var halo := ShaderMaterial.new()
	halo.shader = HALO
	halo.set_shader_parameter(&"color", Color(1.0, 0.6, 0.24))
	halo.set_shader_parameter(&"rays", 0.6 if flame > 0.0 else 0.0)
	_card(at + Vector3(0, 0.9, 0.4), 11.0 if flame > 0.0 else 5.0, halo)
	if flame > 0.0:
		var fire := ShaderMaterial.new()
		fire.shader = FLAME
		_card(at + Vector3(0, flame * 0.5, 0.3), flame, fire)
	_fires[id] = {"light": light, "halo": halo, "power": power, "glow": glow, "new": new, "seed": at.x}


func _card(at: Vector3, size: float, material: ShaderMaterial) -> void:
	var card := MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.scale = Vector3.ONE * size
	card.position = at
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card)


func _build_words() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(Menu.shade(Control.PRESET_LEFT_WIDE, 420.0, 0.5))
	var heading := Label.new()
	heading.text = "Il regno al buio"
	heading.add_theme_font_size_override("font_size", 50)
	heading.position = Vector2(78, 48)
	layer.add_child(heading)
	for id: String in Places.LIST:
		var button := PlaceButton.new(id)
		button.size = TOUCH
		button.pressed.connect(func() -> void: Sound.play(&"ui_accept", -4.0, 0.0))
		button.pressed.connect(choose.bind(id))
		layer.add_child(button)
		_places[id] = button
	var menu := Menu.new()
	menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	menu.offset_left = 78
	menu.offset_top = -106
	layer.add_child(menu)
	back_button = menu.add("Torna al fuoco", _go_back)
	layer.add_child(ScreenButton.new())
	_build_list(layer)


func _build_list(layer: CanvasLayer) -> void:
	_outside = ColorRect.new()
	_outside.color = Color(0.02, 0.01, 0.06, 0.45)
	_outside.set_anchors_preset(Control.PRESET_FULL_RECT)
	_outside.visible = false
	_outside.gui_input.connect(_on_outside_input)
	layer.add_child(_outside)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.012, 0.08, 0.94)
	box.border_color = Color(WorldMap.INK, 0.45)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	fire_list = Menu.new()
	fire_list.visible = false
	fire_list.draw.connect(func() -> void:
		fire_list.draw_style_box(box, Rect2(Vector2.ZERO, fire_list.size).grow(LIST_PAD)))
	layer.add_child(fire_list)


func _open_list(id: String, fires: Array[Dictionary]) -> void:
	_choosing = id
	for old in fire_list.get_children():
		fire_list.remove_child(old)
		old.queue_free()
	var last: Button = null
	for fire: Dictionary in fires:
		var entry := fire_list.add(fire.name, RoomManager.travel.bind(id, fire))
		if fire.room == GameState.checkpoint_room and fire.entry == GameState.checkpoint_entry:
			last = entry
	_set_reachable(false)
	_outside.visible = true
	fire_list.visible = true
	_place_list()
	if last != null:
		fire_list.focus(last)
	else:
		fire_list.focus_first()


func _close_list() -> void:
	fire_list.visible = false
	_outside.visible = false
	_set_reachable(true)
	button_of(_choosing).grab_focus()


## Mentre si sceglie il fuoco, i luoghi e «Torna al fuoco» non si raggiungono.
func _set_reachable(on: bool) -> void:
	for button: Button in _places.values() + [back_button]:
		button.focus_mode = Control.FOCUS_ALL if on and not button.disabled else Control.FOCUS_NONE


## Si chiude quando il dito si alza (il tocco vale anche come clic): chiudendo alla pressione, sentirebbe ciò che sta sotto.
func _on_outside_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not RoomManager.transitioning:
		_close_list()


## Accanto al suo luogo, a destra se ci sta, sempre dentro lo schermo e sopra «Torna al fuoco».
func _place_list() -> void:
	_listed_for = get_viewport().get_visible_rect().size
	fire_list.reset_size()
	var box := fire_list.size + Vector2.ONE * LIST_PAD * 2.0
	var place := _places[_choosing].get_rect()
	var at := Vector2(place.end.x, place.get_center().y - box.y / 2.0)
	if at.x + box.x > _listed_for.x - LIST_GAP:
		at.x = place.position.x - box.x
	var limit := Vector2(_listed_for.x, back_button.get_global_rect().position.y) - box - Vector2.ONE * LIST_GAP
	fire_list.position = at.clamp(Vector2.ONE * LIST_GAP, limit) + Vector2.ONE * LIST_PAD


## Un luogo sulla mappa: il nome sotto il suo fuoco, e una cornice quando è scelto.
class PlaceButton extends Button:
	var id := ""
	var _time := 0.0

	func _init(p_id: String) -> void:
		id = p_id
		disabled = not Places.can_travel(id)
		focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void:
			if not disabled:
				grab_focus())
		focus_entered.connect(func() -> void: Sound.play(&"ui_move", -10.0, 0.0))

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	## Ciò che si legge sotto il nome: le stelle del luogo, se ci si è già stati.
	func under() -> String:
		if disabled:
			return ""
		if Places.is_new(id):
			return "un luogo nuovo"
		var stars := StarSky.in_place(id)
		var count := "%d / %d" % [stars.x, stars.y]
		return "acceso  ·  " + count if Places.state(id) == Places.State.DONE else count

	func _draw() -> void:
		var font := get_theme_default_font()
		var chosen := has_focus()
		var ink := Color(1, 0.94, 0.82) if chosen else Color(1, 0.86, 0.7, 0.85 if not disabled else 0.45)
		_words(font, Places.title(id), 30, size.y - 36.0, ink)
		var below := under()
		if below != "":
			_words(font, below, 22, size.y - 10.0, Color(1, 0.72, 0.42, ink.a))
		if chosen:
			var beat := 3.0 * sin(_time * 3.0)
			var line := Color(1, 0.72, 0.42)
			for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := size / 2.0 + way * (size / 2.0 - Vector2(6, 4) + Vector2(beat, beat))
				draw_polyline([corner - Vector2(way.x * 18, 0), corner, corner - Vector2(0, way.y * 18)], line, 2.5, true)

	func _words(font: Font, text: String, points: int, y: float, ink: Color) -> void:
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		var at := Vector2((size.x - wide) / 2.0, y)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 8, Color(0.03, 0.015, 0.08, 0.9 * ink.a))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)
