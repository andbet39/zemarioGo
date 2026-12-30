extends Node3D
## Uno scontro completo visto dall'alto, con un boss provvisorio: la prova delle arene che verranno.
##
## Si apre dal titolo, o da sola (F6), e non dipende dalle stanze. Non legge né scrive la partita.
## Alla fine mostra tempo, colpi subiti e record, che sta in un file suo; si riparte subito.

signal ended(won: bool)
signal placed(mark: Node3D)

const Fighter := preload("res://arena/arena_hero.gd")
const Foe := preload("res://arena/arena_boss.gd")
const ArenaCamera := preload("res://arena/arena_camera.gd")
const ArenaScreen := preload("res://arena/arena_screen.gd")
const Mark := preload("res://arena/mark.gd")
const WARMUP := preload("res://visual/fx/warmup.gd")
const PATH := "res://arena/arena.tscn"
const TITLE := "res://ui/title.tscn"
const RECORD := "user://arene.json"
const FLOOR := preload("res://KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_large.gltf")
const BARRIER := preload("res://KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrier.gltf")
const PILLAR := preload("res://KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/pillar.gltf")
const FIRE := preload("res://world/scenery/fire.tscn")
const BRAZIER := preload("res://assets/crypt/brazier.glb")
const ROCK := preload("res://assets/world/rock_chunk.glb")
const DUST := preload("res://visual/fx/dust.tscn")

const RADIUS := 14.0
const PILLAR_AT := 7.6
const PILLAR_RADIUS := 0.95
## La dissolvenza finisce prima che il boss si muova.
const START_SECONDS := 0.9
const NIGHT := Color(0.035, 0.02, 0.07)

var hero: Fighter
var boss: Foe
var camera: ArenaCamera
var screen: ArenaScreen
## Falso quando gioca il bot di tools/arena.gd.
var keep_record := true
var fighting := false
var time := 0.0
var pillars: Array[Node3D] = []


func _enter_tree() -> void:
	_add_keys(&"arena_up", [KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP, -1.0)
	_add_keys(&"arena_down", [KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN, 1.0)


func _ready() -> void:
	_build_place()
	hero = Fighter.new()
	hero.arena = self
	hero.position = Vector3(0.0, 0.0, 8.0)
	hero.facing = Vector3.FORWARD
	boss = Foe.new()
	boss.arena = self
	boss.position = Vector3(0.0, 0.0, -4.0)
	boss.facing = Vector3.BACK
	add_child(hero)
	add_child(boss)
	camera = ArenaCamera.new()
	camera.arena = self
	add_child(camera)
	camera.make_current()
	screen = ArenaScreen.new()
	screen.arena = self
	add_child(screen)
	hero.health.died.connect(_end.bind(false))
	boss.defeated.connect(_end.bind(true))
	boss.phase_changed.connect(func(_phase: int) -> void: raise_pillars())
	Sound.music(&"boss", 0.8)
	_warm_up()
	await get_tree().create_timer(START_SECONDS, false).timeout
	fighting = true
	boss.fight()


func _physics_process(delta: float) -> void:
	if fighting:
		time += delta


## Mette un segno a terra.
func place(mark: Node3D) -> void:
	add_child(mark)
	placed.emit(mark)


## Il punto più vicino a `at` che non sia fuori dall'arena, in una colonna o, per l'eroe, nel boss.
func keep_inside(at: Vector3, radius: float, mind_boss: bool) -> Vector3:
	var flat := Vector3(at.x, 0.0, at.z)
	for pillar in pillars:
		if pillar.visible:
			flat = _push_out(flat, pillar.position, PILLAR_RADIUS + radius)
	if mind_boss and boss.is_alive() and boss.position.y < 1.5:
		flat = _push_out(flat, boss.position, Foe.RADIUS + radius)
	return flat.limit_length(RADIUS - radius)


func _push_out(at: Vector3, center: Vector3, reach: float) -> Vector3:
	var away := at - Vector3(center.x, 0.0, center.z)
	if away.length() >= reach:
		return at
	if away.length() < 0.01:
		away = Vector3.BACK
	return at - away + away.normalized() * reach


## Dove finisce una carica: lunghezza e colonna colpita, se c'è.
func charge_end(from: Vector3, way: Vector3, radius: float) -> Dictionary:
	var flat := Vector3(from.x, 0.0, from.z)
	var along := flat.dot(way)
	var edge := RADIUS - radius
	var length := -along + sqrt(maxf(along * along - flat.length_squared() + edge * edge, 0.0))
	var found: Node3D = null
	for pillar in pillars:
		if not pillar.visible:
			continue
		var gap := pillar.position - flat
		var ahead := gap.dot(way)
		var side := (gap - way * ahead).length()
		var reach := PILLAR_RADIUS + radius
		if ahead <= 0.0 or side >= reach:
			continue
		var touch := ahead - sqrt(reach * reach - side * side)
		if touch < length:
			length = maxf(touch, 0.0)
			found = pillar
	return {"length": length, "pillar": found}


func break_pillar(pillar: Node3D) -> void:
	pillar.visible = false
	for i in 7:
		var rock: Node3D = ROCK.instantiate()
		rock.scale = Vector3.ONE * randf_range(0.3, 0.6)
		rock.rotation = Vector3(randf(), randf(), randf()) * TAU
		rock.position = pillar.position + Vector3(0.0, randf_range(0.5, 3.0), 0.0)
		add_child(rock)
		var way := Vector2.from_angle(randf() * TAU) * randf_range(1.0, 2.8)
		var tween := create_tween()
		tween.tween_property(rock, "position", pillar.position + Vector3(way.x, 0.1, way.y), 0.4).set_ease(Tween.EASE_IN)
		tween.tween_property(rock, "scale", Vector3.ONE * 0.01, 0.6).set_delay(2.0)
		tween.tween_callback(rock.queue_free)


## A ogni fase le colonne cadute tornano su: si può sempre sperare in uno stordimento.
func raise_pillars() -> void:
	for pillar in pillars:
		if pillar.visible:
			continue
		# Non sotto i piedi di qualcuno.
		if minf(pillar.position.distance_to(hero.position), pillar.position.distance_to(boss.position)) < 2.6:
			continue
		pillar.visible = true
		pillar.position.y = -4.0
		create_tween().tween_property(pillar, "position:y", 0.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Una pietra dall'alto, che arriva insieme al suo segno.
func drop_stone(at: Vector3, seconds: float) -> void:
	var rock: Node3D = ROCK.instantiate()
	rock.scale = Vector3.ONE * 1.3
	rock.position = at + Vector3(0.0, 22.0, 0.0)
	add_child(rock)
	var tween := create_tween()
	tween.tween_property(rock, "position:y", 0.2, 0.45).set_delay(maxf(seconds - 0.45, 0.0)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		Sound.play(&"rock_break", -4.0)
		camera.shake(0.15, 0.2)
		var dust: Node3D = DUST.instantiate()
		dust.position = at + Vector3(0.0, 0.2, 0.0)
		add_child(dust))
	tween.tween_property(rock, "scale", Vector3.ONE * 0.01, 0.4).set_delay(0.5)
	tween.tween_callback(rock.queue_free)


func _end(won: bool) -> void:
	if not fighting:
		return
	fighting = false
	camera.zoom = 0.8
	for mark in get_tree().get_nodes_in_group("marks"):
		mark.cancel()
	Sound.music(&"", 0.8)
	if won:
		Sound.play(&"victory", 0.0, 0.0)
	var record := _record()
	var best: bool = won and (record <= 0.0 or time < record)
	if best and keep_record:
		var file := FileAccess.open(RECORD, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"scheletro": time}))
			file.close()
	screen.show_result(won, record, best)
	ended.emit(won)


## Il tempo migliore, 0 se non c'è.
func _record() -> float:
	if not FileAccess.file_exists(RECORD):
		return 0.0
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
	return float(data.get("scheletro", 0.0)) if data is Dictionary else 0.0


## Lo stesso scontro da capo, senza dissolvenze.
func again() -> void:
	get_tree().paused = false
	if RoomManager.screen != self:
		get_tree().reload_current_scene()
		return
	var next: Node = load(PATH).instantiate()
	var home := get_parent()
	home.remove_child(self)
	queue_free()
	RoomManager.screen = next
	home.add_child(next)


func leave() -> void:
	get_tree().paused = false
	if RoomManager.screen == self:
		RoomManager.show_title()
	else:
		get_tree().change_scene_to_file(TITLE)


## Mostra un istante, minuscolo, ciò che comparirà durante lo scontro: così nel browser la prima volta non fa scatti.
func _warm_up() -> void:
	var effects := Node3D.new()
	effects.set_script(WARMUP)
	effects.position.y = 1.0
	hero.add_child(effects)
	var box := Node3D.new()
	box.scale = Vector3.ONE * 0.001
	box.position.y = 1.0
	hero.add_child(box)
	box.add_child(ROCK.instantiate())
	# Resta per tutto lo scontro: tiene pronto il disegno dei segni.
	var mark := MeshInstance3D.new()
	mark.mesh = PlaneMesh.new()
	var look := ShaderMaterial.new()
	look.shader = Mark.SHADER
	mark.material_override = look
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.add_child(mark)


func _add_keys(action: StringName, keys: Array[Key], button: JoyButton, axis: float) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
	for key in keys:
		var press := InputEventKey.new()
		press.physical_keycode = key
		InputMap.action_add_event(action, press)
	var pad := InputEventJoypadButton.new()
	pad.button_index = button
	InputMap.action_add_event(action, pad)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = axis
	InputMap.action_add_event(action, stick)


# --- Il posto: spoglio, serve solo a leggere distanze e segni. ---

func _build_place() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = NIGHT
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.55, 0.52, 0.85)
	air.ambient_light_energy = 0.32
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = air
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	moon.light_color = Color(0.72, 0.78, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 70.0
	add_child(moon)

	_lay_floor()
	var count := 22
	for i in count:
		var turn := TAU * i / count
		_piece(BARRIER, Vector3(sin(turn), 0.0, cos(turn)) * (RADIUS + 0.3), turn)
	for i in 4:
		var turn := TAU * (i + 0.5) / 4.0
		var pillar := _piece(PILLAR, Vector3(sin(turn), 0.0, cos(turn)) * PILLAR_AT, turn)
		pillars.append(pillar)
	for i in 6:
		var turn := TAU * (i + 0.5) / 6.0
		var at := Vector3(sin(turn), 0.0, cos(turn)) * (RADIUS + 1.6)
		var brazier: Node3D = BRAZIER.instantiate()
		brazier.position = at
		add_child(brazier)
		var fire: Node3D = FIRE.instantiate()
		fire.position = at + Vector3(0.0, 2.0, 0.0)
		add_child(fire)


## Tutte le lastre in un disegno solo: nel browser duecento pezzi separati costerebbero.
func _lay_floor() -> void:
	var sample: Node = FLOOR.instantiate()
	var tile: MeshInstance3D = sample.find_children("*", "MeshInstance3D", true, false)[0]
	var spots: Array[Vector3] = []
	for x in range(-9, 10):
		for z in range(-9, 10):
			var at := Vector3(x * 4.0, -0.05, z * 4.0)
			if at.length() < 36.0:
				spots.append(at)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tile.mesh
	many.instance_count = spots.size()
	for i in spots.size():
		var turn := posmod(roundi(spots[i].x * 3.0 + spots[i].z) / 4, 4) * PI / 2.0
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn), spots[i]) * tile.transform)
	sample.free()
	var ground := MultiMeshInstance3D.new()
	ground.multimesh = many
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _piece(scene: PackedScene, at: Vector3, turn: float) -> Node3D:
	var piece: Node3D = scene.instantiate()
	piece.position = at
	piece.rotation.y = turn
	add_child(piece)
	return piece
