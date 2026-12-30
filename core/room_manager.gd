extends Node
## Tiene insieme le stanze: possiede eroe, telecamera, velo e indicatori, e li porta da una all'altra.
## Autoload RoomManager.

signal room_changed(room: Room)

const HERO := preload("res://hero/hero.tscn")
## Dove stanno gli script che le stanze usano.
const SCRIPT_FOLDERS: Array[String] = ["res://core/", "res://enemies/", "res://hero/", "res://rooms/", "res://visual/", "res://world/"]
const CHANGE := preload("res://visual/fx/gather.tscn")
const START_ENTRY := "start"
const FADE_SECONDS := 0.15
const SCREEN_FADE_SECONDS := 0.7
## Dopo la morte si guarda l'eroe cadere, poi cala il velo.
const DEATH_SECONDS := 0.9
const ARRIVAL_SAFE_SECONDS := 0.5
## Da quanto lontano un fuoco acceso permette di viaggiare.
const FIRE_REACH := 2.0

const FIRST_HINT := "Muoviti con A e D, salta con Spazio (levetta e A sul gamepad)"
const FIRST_TOUCH_HINT := "Muoviti con le frecce, salta con la freccia in su"
const FIRST_STAR_HINT := "In pausa, la pagina «Il cielo» dice dove cercare le altre"
const COMPLETE_TITLE := "%s è completa"

var start_room := "res://rooms/radura.tscn"

var current_room: Room
var hero: Hero
var camera: SideCamera
var hud: Hud
var transitioning := false
## Schermata al posto della partita: titolo, prologo, mappa del regno o finale.
var screen: Node
var pause_menu: PauseMenu
## Tasti a schermo, per chi gioca con le dita.
var touch: TouchPad

var _veil: ColorRect
var _scenes: Dictionary[String, PackedScene] = {}
## Tenuti da parte perché restino in memoria.
var _scripts: Array[Script] = []
## Cambia a ogni reset(): le attese rimaste a metà si accorgono di essere vecchie.
var _run := 0
var _slow_call := 0
var _last_title := ""
var _mission := ""


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0.02, 0.01, 0.04)
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_veil)
	touch = TouchPad.new()
	add_child(touch)
	GameState.flag_set.connect(_on_star)
	if OS.has_feature("web"):
		get_tree().root.size_changed.connect(_fit_resolution)
		touch.changed.connect(_fit_resolution)
		_fit_resolution()
	else:
		_ready_scripts()


## Nel browser il mondo si disegna con meno punti sugli schermi molto fitti; scritte e tasti restano nitidi.
func _fit_resolution() -> void:
	get_tree().root.scaling_3d_scale = Settings.render_scale(DisplayServer.window_get_size().y, DisplayServer.is_touchscreen_available())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause()


func pause() -> void:
	if current_room == null or transitioning or not hero.is_alive() or is_instance_valid(pause_menu):
		return
	pause_menu = PauseMenu.new()
	hud.visible = false
	get_tree().paused = true
	add_child(pause_menu)


func resume() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.queue_free()
	pause_menu = null
	if is_instance_valid(hud):
		hud.visible = true
	get_tree().paused = false


func _process(delta: float) -> void:
	if current_room != null and not transitioning:
		GameState.play_time += delta


## Toglie stanza ed eroe, come all'avvio.
func reset() -> void:
	_run += 1
	transitioning = false
	_veil.modulate.a = 0.0
	resume()
	_last_title = ""
	touch.in_use = false
	_drop_screen()
	_drop_game()


func _drop_screen() -> void:
	if is_instance_valid(screen):
		screen.get_parent().remove_child(screen)
		screen.queue_free()
	screen = null


func _drop_game() -> void:
	if is_instance_valid(current_room):
		current_room.free()
	current_room = null
	for actor: Node in [hero, camera, hud]:
		if is_instance_valid(actor):
			actor.free()
	hero = null
	camera = null
	hud = null
	Engine.time_scale = 1.0


func start_new_game() -> void:
	# Durante una dissolvenza i pulsanti rispondono ancora: cancellerebbe la partita senza ricominciarne una.
	if transitioning:
		return
	GameState.new_game()
	GameState.save_game()
	_last_title = ""
	await go_to(start_room, START_ENTRY, true)
	if hud != null:
		hud.show_hint(TouchPad.words(FIRST_HINT, FIRST_TOUCH_HINT))


## Riprende dall'ultimo checkpoint, con la vita piena.
func start_from_save() -> void:
	await respawn()


func respawn() -> void:
	if GameState.checkpoint_room == "":
		await go_to(start_room, START_ENTRY, true)
	else:
		await go_to(GameState.checkpoint_room, GameState.checkpoint_entry, true)


## Cambia stanza. Una richiesta mentre si sta già cambiando viene ignorata.
func go_to(room: String, entry: String, refill := false) -> void:
	if transitioning:
		return
	transitioning = true
	var run := _run
	if hero != null:
		hero.control_enabled = false
		hero.auto_direction = hero.facing if hero.is_alive() and not refill else 0
		hero.set_invulnerable(10.0)
	await _fade(1.0, FADE_SECONDS if screen == null else SCREEN_FADE_SECONDS)
	if run != _run:
		return
	_drop_screen()
	var scene := _scene(room)
	if scene == null:
		push_warning("Stanza mancante: %s" % room)
		scene = _scene(start_room)
		entry = START_ENTRY
	if is_instance_valid(current_room):
		current_room.free()
	current_room = scene.instantiate()
	# Prima l'eroe, poi la stanza: altrimenti per un istante lei lo vedrebbe dov'era in quella vecchia.
	_place(entry, refill)
	add_child(current_room)
	GameState.set_flag("visited/" + room.get_file().get_basename())
	_welcome()
	for i in 2:
		await get_tree().physics_frame
	if run != _run:
		return
	transitioning = false
	hero.control_enabled = true
	room_changed.emit(current_room)
	_prepare_neighbours()
	# I primi fotogrammi di una stanza sono i più lunghi: passano sotto il nero.
	for i in 3:
		await get_tree().process_frame
	await _fade(0.0)


## Una stanza avviata da sola nell'editor: si gioca con tutte le armi e senza salvare.
func adopt(room: Room) -> void:
	if current_room != null or transitioning or not is_instance_valid(room):
		return
	GameState.save_enabled = false
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	current_room = room
	_place("", true)
	_welcome()
	room_changed.emit(room)


func _place(entry: String, refill: bool) -> void:
	entry = Water.safe_entry(current_room, entry)
	if hero == null:
		hero = HERO.instantiate()
		var first := current_room.entry(entry)
		if first != null:
			hero.position = first.position
		add_child(hero)
		hero.died.connect(_on_hero_died)
		hero.fell.connect(_on_hero_fell)
		camera = SideCamera.new()
		camera.target = hero
		add_child(camera)
		hud = Hud.new()
		add_child(hud)
		hud.follow(hero)
	equip_hero()
	if refill:
		hero.health.reset()
	# La fiamma passa da una stanza all'altra della stessa missione, ma non esce nel resto del mondo.
	var mission := Places.of_room(current_room.scene_file_path)
	if refill or mission != _mission:
		hero.flame.put_out()
	_mission = mission
	var at := current_room.entry(entry)
	if at != null:
		hero.appear(at.position, at.facing)
		_settle_body()
	hero.set_invulnerable(ARRIVAL_SAFE_SECONDS)
	camera.bounds = current_room.bounds
	camera.set_view(SideCamera.DISTANCE, 0.0)
	camera.make_current()
	camera.snap()
	hud.clear_room()


## Il motore fisico porta un corpo da un punto all'altro nel passo seguente, e chi entra allora nella scena
## lo vede ancora dov'era: morendo in un'arena, quella nuova si chiudeva con l'eroe fuori.
## Uscendo un attimo dallo spazio fisico ricompare subito al posto giusto.
func _settle_body() -> void:
	var space := hero.get_world_3d().space
	PhysicsServer3D.body_set_space(hero.get_rid(), RID())
	hero.force_update_transform()
	PhysicsServer3D.body_set_space(hero.get_rid(), space)


## Musica, eco e nome del luogo.
func _welcome() -> void:
	Sound.music(current_room.music)
	Sound.set_echo(0.22 if current_room.interior else 0.03)
	if current_room.title != "" and current_room.title != _last_title:
		_last_title = current_room.title
		hud.show_title(current_room.title)


## Rallenta tutto per qualche istante: i momenti importanti devono pesare.
func slow_motion(factor: float, seconds: float) -> void:
	Engine.time_scale = factor
	_slow_call += 1
	var call := _slow_call
	await get_tree().create_timer(seconds, true, false, true).timeout
	if call == _slow_call:
		Engine.time_scale = 1.0


## Allinea personaggio, armi e vita massima dell'eroe ai progressi.
func equip_hero() -> void:
	hero.has_sword = GameState.has_flag("sword")
	hero.has_hammer = GameState.has_flag("hammer")
	hero.set_character(GameState.character)
	hero.visual.wear_stars(StarSky.is_complete("campana"))
	StarSky.settle()
	hero.health.set_max(GameState.max_points())
	hero.dim(Backdrop.night_in(current_room))
	hud.kit.refresh()


## Di notte ciò che si raccoglie sale ad accendersi in cielo. Se l'eroe non può guardarla, la stella è già accesa
## nella stanza dopo, dove arriva anche il premio.
func _on_star(id: String) -> void:
	if not StarSky.has(id) or current_room == null or transitioning or hero == null or not hero.is_alive() or not Backdrop.night_in(current_room):
		return
	for sky: StarField in current_room.find_children("*", "StarField", true, false):
		sky.rise(id, hero.position + Vector3(0.0, 1.2, 0.4))
	var constellation := StarSky.constellation_of(id)
	if StarSky.is_complete(constellation):
		equip_hero()
		if constellation == "corona":
			hero.health.reset()
		hud.show_title(COMPLETE_TITLE % StarSky.LIST[constellation].name)
		hud.show_hint(StarSky.LIST[constellation].reward)
	elif id.begins_with("stella/") and GameState.count_flags("stella/") == 1:
		hud.show_hint(FIRST_STAR_HINT)


## Passa a un altro personaggio, sul posto e con la stessa vita. La fiamma non cambia di mano: si riprende dal fuoco.
func change_character(id: String) -> void:
	if hero == null or id == GameState.character or id not in Character.available():
		return
	GameState.character = id
	GameState.save_game()
	hero.flame.put_out()
	equip_hero()
	var burst: Node3D = CHANGE.instantiate()
	burst.position = hero.position + Vector3(0.0, 1.2, 0.4)
	current_room.add_child(burst)
	Sound.play(&"reveal", -3.0)


func _on_hero_died() -> void:
	GameState.deaths += 1
	GameState.save_game()
	var run := _run
	await get_tree().create_timer(DEATH_SECONDS).timeout
	if run == _run:
		respawn()


func _on_hero_fell() -> void:
	_veil.modulate.a = 1.0
	camera.snap()
	_fade(0.0, 0.35)


func _fade(alpha: float, seconds := FADE_SECONDS) -> void:
	var tween := create_tween()
	tween.tween_property(_veil, "modulate:a", alpha, seconds)
	await tween.finished


func _scene(path: String) -> PackedScene:
	if path not in _scenes:
		if not ResourceLoader.exists(path, "PackedScene"):
			return null
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_scenes[path] = ResourceLoader.load_threaded_get(path)
		else:
			_scenes[path] = load(path)
	return _scenes[path]


## Compila subito tutti gli script. Se lo facessero le stanze caricate in sottofondo, due di loro potrebbero
## aspettarsi a vicenda per sempre. Nel browser non serve: lì si carica una cosa alla volta.
func _ready_scripts() -> void:
	var folders := SCRIPT_FOLDERS.duplicate()
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with("/"):
				folders.append(folder + file)
			elif file.ends_with(".gd"):
				_scripts.append(load(folder + file))


## Carica in sottofondo le stanze vicine, così il passaggio è immediato.
func _prepare_neighbours() -> void:
	for way: RoomExit in current_room.find_children("*", "RoomExit", true, false):
		if way.target_room not in _scenes and ResourceLoader.exists(way.target_room, "PackedScene"):
			ResourceLoader.load_threaded_request(way.target_room)


## La fine della storia.
func finish() -> void:
	# Salva chi conclude, non la schermata: aperta da sola cancellerebbe la partita vera.
	if transitioning:
		return
	GameState.save_game()
	await show_screen("res://ui/ending.tscn")


## Con abbastanza stelle in cielo, e la campana suonata, il mattino viene davvero.
func wait_for_dawn() -> void:
	# Come nel finale: salva chi aspetta, non la schermata.
	if transitioning or not StarSky.dawn_ready():
		return
	GameState.save_game()
	await show_screen("res://ui/sunrise.tscn")


## Il mattino non è venuto: da qui in poi il mondo è di notte.
func start_night() -> void:
	GameState.set_flag("notte")
	GameState.set_checkpoint("res://rooms/bosco.tscn", "checkpoint")
	await respawn()


## La mappa del regno. La partita resta com'è: si riprende dall'ultimo fuoco o si va altrove.
func open_realm() -> void:
	if transitioning:
		return
	GameState.save_game()
	await show_screen("res://ui/realm_map.tscn")


## Va in un luogo della mappa, al suo inizio o a uno dei fuochi accesi. Da lì si riparte anche chiudendo il gioco.
func travel(id: String, fire := {}) -> void:
	if transitioning or not Places.can_travel(id) or not (fire.is_empty() or fire in Places.fires(id)):
		return
	var to: Dictionary = Places.LIST[id] if fire.is_empty() else fire
	GameState.set_flag("seen/" + id)
	GameState.set_checkpoint(to.room, to.entry)
	await go_to(to.room, to.entry, true)


## Vero se l'eroe è accanto a un fuoco acceso.
func near_fire() -> bool:
	if current_room == null or hero == null:
		return false
	return current_room.find_children("*", "Checkpoint", true, false).any(func(fire: Checkpoint) -> bool:
		return fire.is_lit and fire.global_position.distance_to(hero.global_position) < FIRE_REACH)


func show_title() -> void:
	await show_screen("res://ui/title.tscn")


## Chiude la partita in corso e apre una schermata.
func show_screen(path: String) -> void:
	if transitioning:
		return
	transitioning = true
	var run := _run
	if hero != null:
		hero.control_enabled = false
		hero.set_invulnerable(10.0)
	await _fade(1.0, SCREEN_FADE_SECONDS)
	if run != _run:
		return
	_drop_screen()
	_drop_game()
	_last_title = ""
	screen = load(path).instantiate()
	add_child(screen)
	transitioning = false
	await _fade(0.0, SCREEN_FADE_SECONDS)
