extends TestCase


func test_unknown_character_is_arthur() -> void:
	eq(Character.make("boh").id, "arthur", "ripiego")


func test_owned_actions_follow_progress() -> void:
	eq(Character.owned_actions("arthur"), [] as Array[String], "all'inizio")
	GameState.set_flag("sword")
	eq(Character.owned_actions("arthur"), ["sword"] as Array[String], "con la spada")


func test_only_arthur_at_first() -> void:
	eq(Character.available(), ["arthur"] as Array[String], "compagni")


func test_changing_model_keeps_pose_and_side() -> void:
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	var visual := RoomManager.hero.visual
	# L'eroe sceglie l'animazione da sé a ogni passo: qui conta solo il modello.
	RoomManager.hero.set_physics_process(false)
	visual.set_facing(-1)
	visual.set_base(&"Running_A")
	visual.change_model(load("res://KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb"))
	await frames(3)
	eq(visual.base, &"Running_A", "animazione")
	eq(visual.find_children("*", "Skeleton3D", true, false).size(), 1, "un solo scheletro")
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		eq(mesh.layers, 3, "illuminato come l'eroe")


## Cambiare personaggio rimette in mano le armi giuste e tiene i tempi dei colpi.
func test_setting_the_character_dresses_him() -> void:
	GameState.set_flag("sword")
	GameState.set_flag("hammer")
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "", true)
	var hero := RoomManager.hero
	hero.set_character("arthur")
	await frames(3)
	eq(hero.character.id, "arthur", "personaggio")
	eq(hero.visual.find_children("*", "BoneAttachment3D", true, false).size(), 2, "spada in mano, martello sulla schiena")
	eq([hero.character.attacks[0].heavy, hero.character.attacks[1].heavy], [false, true], "solo il martello è pesante")
	check(hero.hitbox(hero.character.attacks[1]).name == &"HammerBox", "zona del martello")
