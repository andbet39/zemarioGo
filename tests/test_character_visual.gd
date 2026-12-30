extends TestCase

const ADVENTURERS := "res://KayKit_Adventurers_2.0_FREE/"
const SKELETONS := "res://KayKit_Skeletons_1.1_FREE/"
const KNIGHT := ADVENTURERS + "Characters/gltf/Knight.glb"
const SWORD := ADVENTURERS + "Assets/gltf/sword_1handed.gltf"

var visual: CharacterVisual


func test_all_characters_play_all_clips() -> void:
	var models := [KNIGHT, SKELETONS + "characters/gltf/Skeleton_Minion.glb", SKELETONS + "characters/gltf/Skeleton_Warrior.glb"]
	var library := CharacterVisual.library()
	check(library.get_animation_list().size() >= 24, "clip trovate: %d" % library.get_animation_list().size())
	for path in models:
		var model: Node = load(path).instantiate()
		add_child(model)
		for clip in library.get_animation_list():
			var animation := library.get_animation(clip)
			for track in animation.get_track_count():
				var target := animation.track_get_path(track)
				var skeleton := model.get_node_or_null(NodePath(target.get_concatenated_names())) as Skeleton3D
				check(skeleton != null and skeleton.find_bone(target.get_concatenated_subnames()) >= 0, "%s: %s non trova %s" % [path.get_file(), clip, target])


func test_loops_enabled() -> void:
	for clip in [&"Idle_A", &"Running_A", &"Walking_A", &"Jump_Idle"]:
		eq(CharacterVisual.library().get_animation(clip).loop_mode, Animation.LOOP_LINEAR, clip)


func test_base_animation_moves_bones() -> void:
	_setup()
	visual.set_base(&"Running_A")
	check(await _leg_travel(30) > 0.5, "le gambe si muovono")


func test_upper_body_action_keeps_legs_running() -> void:
	_setup()
	visual.set_base(&"Running_A")
	await frames(10)
	visual.play_action(&"Throw", 0.6, true)
	check(visual.is_action_playing(), "azione in corso")
	check(await _leg_travel(25) > 0.5, "le gambe continuano a correre")


func test_action_lasts_requested_time() -> void:
	_setup()
	visual.set_base(&"Idle_A")
	await frames(5)
	visual.play_action(&"Hit_A", 0.3)
	await frames(10)
	check(visual.is_action_playing(), "a 0,17 s è in corso")
	await frames(15)
	check(not visual.is_action_playing(), "a 0,42 s è finita")


func test_stop_action() -> void:
	_setup()
	visual.play_action(&"Death_B", 2.0)
	await frames(5)
	visual.stop_action()
	await frames(5)
	check(not visual.is_action_playing(), "azione interrotta")


func test_attach_puts_scene_on_bone() -> void:
	_setup()
	visual.attach(&"handslot.r", load(SWORD))
	var slots := visual.find_children("*", "BoneAttachment3D", true, false)
	eq(slots.size(), 1, "attacchi")
	eq((slots[0] as BoneAttachment3D).bone_name, "handslot.r", "osso")
	eq(slots[0].get_child_count(), 1, "oggetti in mano")
	visual.attach(&"handslot.r", load(SWORD))
	eq(visual.find_children("*", "BoneAttachment3D", true, false).size(), 1, "il secondo oggetto sostituisce il primo")
	visual.clear(&"handslot.r")
	eq(visual.find_children("*", "BoneAttachment3D", true, false).size(), 0, "dopo clear")


func test_guard_keeps_shield_forward_even_attacking() -> void:
	_setup()
	await frames(5)
	check(_left_hand_forward() < 0.3, "a riposo il braccio è basso: %.2f" % _left_hand_forward())
	visual.set_guard(true)
	await frames(5)
	check(_left_hand_forward() > 0.35, "in guardia lo scudo è davanti: %.2f" % _left_hand_forward())
	visual.play_action(&"Attack_Warrior", 1.0, true)
	await frames(20)
	check(_left_hand_forward() > 0.2, "anche mentre attacca: %.2f" % _left_hand_forward())
	visual.stop_action()
	visual.set_guard(false)
	await frames(20)
	check(_left_hand_forward() < 0.3, "poi torna giù: %.2f" % _left_hand_forward())


func test_facing() -> void:
	_setup()
	visual.set_facing(-1)
	await frames(15)
	check(visual.global_basis.z.x < -0.99, "guarda a sinistra")
	visual.set_facing(1)
	await frames(15)
	check(visual.global_basis.z.x > 0.99, "guarda a destra")


func test_flash_is_temporary() -> void:
	_setup()
	visual.flash()
	check(_overlays() > 0, "lampeggia")
	await frames(20)
	eq(_overlays(), 0, "poi torna normale")


func test_hero_animates() -> void:
	var hero := await _hero_on_floor()
	eq(visual.base, &"Idle_A", "fermo")
	Input.action_press("move_left")
	await frames(15)
	eq(visual.base, &"Running_A", "in corsa")
	check(visual.global_basis.z.x < -0.99, "guarda dove corre")
	Input.action_press("jump")
	await frames(5)
	eq(visual.base, &"Jump_Idle", "in aria")
	check(hero.velocity.y > 0.0, "sale")


func test_landing_never_slows_the_hero() -> void:
	var hero := await _hero_on_floor()
	Input.action_press("jump")
	await frames(10)
	while not hero.is_on_floor():
		await frames(1)
	await frames(1)
	check(visual.is_action_playing(), "animazione di atterraggio")
	Input.action_press("move_right")
	await frames(6)
	check(not visual.is_action_playing(), "la corsa la interrompe")
	eq(hero.velocity.x, hero.run_speed, "piena velocità in 0,1 s")


func _hero_on_floor() -> Hero:
	var block: TerrainBlock = load("res://world/terrain_block.tscn").instantiate()
	block.cells = Vector2i(20, 1)
	add_child(block)
	var hero: Hero = load("res://hero/hero.tscn").instantiate()
	hero.position = Vector3(20, 0.1, 0)
	add_child(hero)
	visual = hero.get_node("Visual")
	await frames(10)
	return hero


func _setup() -> void:
	visual = CharacterVisual.new()
	visual.model = load(KNIGHT)
	add_child(visual)


## Il primo fotogramma dopo un caricamento è lungo e contiene molti passi di fisica: il lampo invisibile
## che prepara la scheda grafica deve arrivare fino a quando viene disegnato, o lo scatto si vede dopo.
func test_first_flash_waits_to_be_drawn() -> void:
	_setup()
	for i in 10:
		visual._physics_process(1.0 / 60.0)
	check(_overlays() > 0, "nessun fotogramma è ancora stato disegnato")
	await frames(20)
	eq(_overlays(), 0, "poi sparisce")


## Il lampo e la scia della spada usano sempre lo stesso materiale: quando l'ultimo sparisce, il browser
## ributta via il programma grafico e al colpo dopo lo rifà, con uno scatto.
func test_flash_keeps_its_material() -> void:
	_setup()
	await frames(20)
	var mesh: MeshInstance3D = visual.find_children("*", "MeshInstance3D", true, false)[0]
	visual.flash()
	var first: int = mesh.material_overlay.get_instance_id()
	await frames(20)
	check(mesh.material_overlay == null, "il lampo è finito")
	check(is_instance_id_valid(first), "il materiale resta pronto")
	visual.flash()
	eq(mesh.material_overlay.get_instance_id(), first, "ed è lo stesso")


func test_slash_keeps_its_look_ready() -> void:
	var slash: MeshInstance3D = load("res://visual/fx/slash.tscn").instantiate()
	add_child(slash)
	var look: Variant = slash.get_script().get(&"look")
	check(look is StandardMaterial3D, "un modello di materiale che non sparisce mai")
	check(slash.material_override != look, "ognuna sbiadisce per conto suo")


func _overlays() -> int:
	var count := 0
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_overlay != null:
			count += 1
	return count


func _left_hand_forward() -> float:
	var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
	return skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l")).origin.z


## Somma degli angoli percorsi dalla coscia sinistra.
func _leg_travel(steps: int) -> float:
	var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
	var bone := skeleton.find_bone("upperleg.l")
	var last := skeleton.get_bone_pose_rotation(bone)
	var total := 0.0
	for i in steps:
		await frames(1)
		var now := skeleton.get_bone_pose_rotation(bone)
		total += last.angle_to(now)
		last = now
	return total
