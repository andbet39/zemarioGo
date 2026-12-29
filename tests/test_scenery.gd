extends TestCase

const BLOCK := preload("res://world/terrain_block.tscn")


func test_block_mesh_matches_collision() -> void:
	for style in [TerrainBlock.Style.GRASS, TerrainBlock.Style.DUNGEON]:
		for cells in [Vector2i(1, 1), Vector2i(3, 2), Vector2i(17, 2)]:
			var block := _block(cells, style)
			var solid: CollisionShape3D = block.find_children("*", "CollisionShape3D", true, false)[0]
			var size := (solid.shape as BoxShape3D).size
			var want := AABB(solid.position - size / 2.0, size)
			var got := block.visual_aabb()
			var label := "%s %s: %s invece di %s" % [style, cells, got, want]
			check(got.position.distance_to(want.position) < 0.35 and got.end.distance_to(want.end) < 0.35, label)
			check(absf(got.end.y) < 0.08, "superficie a filo: " + label)


func test_block_looks_the_same_every_time() -> void:
	var first := _block(Vector2i(3, 2), TerrainBlock.Style.GRASS).visual_aabb()
	var second := _block(Vector2i(3, 2), TerrainBlock.Style.GRASS).visual_aabb()
	eq(first, second, "stesso aspetto")


func test_forest_respects_clearings_and_area() -> void:
	var forest := ForestLayer.new()
	forest.models = [load("res://KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_A_Color1.gltf")] as Array[PackedScene]
	forest.area = Rect2(0, -10, 50, 5)
	forest.count = 80
	forest.clearings = [Vector2(20, 30)] as Array[Vector2]
	add_child(forest)
	var places := forest.places()
	check(places.size() > 40, "alberi: %d" % places.size())
	for place in places:
		check(place.x < 20.0 or place.x > 30.0, "albero nella radura: %s" % place)
		check(place.x >= 0.0 and place.x <= 50.0 and place.z >= -10.0 and place.z <= -5.0, "albero fuori area: %s" % place)


func test_foreground_never_shows_its_roots() -> void:
	var layer := ForestLayer.new()
	layer.area = Rect2(0, 4.5, 50, 2)
	layer.below_view = true
	layer.position.y = -1.7
	add_child(layer)
	var camera := Camera3D.new()
	camera.fov = 30.0
	add_child(camera)
	camera.make_current()
	# Eroe a terra, nella grotta, in alto e di nuovo a terra.
	for height: float in [3.0, -5.0, 12.0, 3.0]:
		camera.position = Vector3(20, height, SideCamera.DISTANCE)
		await frames(3)
		for z: float in [4.5, 6.5]:
			var bottom := height - (SideCamera.DISTANCE - z) * tan(deg_to_rad(15.0))
			check(layer.position.y <= bottom, "telecamera a %.0f: radici a %.2f, bordo a %.2f" % [height, layer.position.y, bottom])
		if height >= 3.0:
			check(absf(layer.position.y + 1.7) < 0.05, "telecamera a %.0f: altezza %.2f" % [height, layer.position.y])


func _block(cells: Vector2i, style: TerrainBlock.Style) -> TerrainBlock:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = cells
	block.style = style
	add_child(block)
	return block


func test_ambience_changes_inside_and_returns_outside() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_energy = 0.9
	var fill := DirectionalLight3D.new()
	var sun := DirectionalLight3D.new()
	var zone := AmbienceZone.new()
	zone.world_environment = world
	zone.fill = fill
	zone.sun = sun
	zone.seconds = 0.1
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	(solid.shape as BoxShape3D).size = Vector3(4, 4, 4)
	zone.add_child(solid)
	for node: Node in [world, fill, sun, zone]:
		add_child(node)
	var hero: Hero = load("res://hero/hero.tscn").instantiate()
	hero.position = Vector3(50, 0, 0)
	add_child(hero)
	hero.set_physics_process(false)
	await frames(5)
	hero.position = Vector3.ZERO
	await frames(20)
	check(is_equal_approx(world.environment.ambient_light_energy, zone.ambient_energy), "dentro: %.2f" % world.environment.ambient_light_energy)
	eq(sun.light_volumetric_fog_energy, 0.0, "il sole non accende la nebbia")
	hero.position = Vector3(50, 0, 0)
	await frames(20)
	check(is_equal_approx(world.environment.ambient_light_energy, 0.9), "fuori: %.2f" % world.environment.ambient_light_energy)
	eq(sun.light_volumetric_fog_energy, 1.0, "fuori la nebbia torna")


func test_colossus_watches_the_hero() -> void:
	var colossus: Node3D = load("res://world/scenery/colossus.tscn").instantiate()
	colossus.rotation.y = -PI / 2.0
	add_child(colossus)
	var hero := Node3D.new()
	hero.add_to_group("hero")
	add_child(hero)
	var skeleton: Skeleton3D = colossus.find_children("*", "Skeleton3D", true, false)[0]
	# Fuori dall'aggiornamento lo scheletro non mostra la posa modificata: la si legge da qui.
	var head := BoneAttachment3D.new()
	skeleton.add_child(head)
	head.bone_name = "head"
	var gaze := {}
	for side: float in [-1.0, 1.0]:
		hero.position = Vector3(side * 30.0, 0, 30)
		await frames(240)
		gaze[side] = head.global_basis.z.normalized().x
	check(gaze[-1.0] < -0.25 and gaze[1.0] > 0.25, "sguardo a sinistra %.2f, a destra %.2f" % [gaze[-1.0], gaze[1.0]])
