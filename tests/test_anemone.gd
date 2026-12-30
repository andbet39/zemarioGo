extends TestCase
## Anemoni: si svegliano solo con i piedi nell'acqua, e lanciano sempre alla stessa altezza.

const HERO := preload("res://hero/hero.tscn")
const BLOCK := preload("res://world/terrain_block.tscn")
const ROWS: Array[float] = [-1.2, -6.2, -11.2]

var hero: Hero


func test_awake_only_with_wet_feet() -> void:
	for level in 3:
		GameState.water = level
		var water := _water()
		var awake: Array[bool] = []
		for row in ROWS:
			awake.append(_anemone(0.0, row).is_awake())
		eq(awake, [level == 0, level == 1, level == 2], "livello %d" % level)
		water.free()
		for node in get_children():
			node.free()


func test_toss_height() -> void:
	for who: String in ["arthur", "mago"]:
		for drop: float in [0.4, 10.0]:
			GameState.water = 1
			_floor(-6.2)
			_water()
			var anemone := _anemone(5.0, -6.2)
			_hero(Vector3(5.0, -6.2 + 1.0 + drop, 0.0), who)
			var from := INF
			var top := -INF
			for i in 200:
				var before := hero.position.y
				await frames(1)
				if from == INF and hero.velocity.y > 20.0:
					from = before
				if from < INF:
					top = maxf(top, hero.position.y)
					if hero.velocity.y < 0.0:
						break
			check(absf(top - from - anemone.height) <= 0.6 and anemone.height == 8.0, "%s da %.1f: sale di %.2f" % [who, drop, top - from])
			for node in get_children():
				node.free()
			await frames(1)


func test_asleep_it_does_nothing() -> void:
	GameState.water = 2
	_floor(-6.2)
	_water()
	_anemone(5.0, -6.2)
	_hero(Vector3(5.0, -5.0, 0.0), "arthur")
	for i in 40:
		await frames(1)
		check(hero.velocity.y <= 0.5, "non lancia")


## Con l'acqua ferma, chi sale dritto torna sull'anemone e mai in acqua profonda.
func test_toss_never_drowns() -> void:
	GameState.water = 1
	_floor(-6.2)
	_water()
	_anemone(5.0, -6.2)
	_hero(Vector3(5.0, -4.0, 0.0), "arthur")
	var life := hero.health.points
	var tosses := 0
	for i in 300:
		var before := hero.velocity.y
		await frames(1)
		tosses += int(hero.velocity.y - before > 15.0)
	check(tosses >= 3, "rimbalza: %d" % tosses)
	eq(hero.health.points, life, "senza bagnarsi")


## Chi salta proprio mentre l'anemone lo lancia non deve salire di meno.
func test_jumping_together_changes_nothing() -> void:
	_floor(0.0)
	_hero(Vector3(5.0, 0.0, 0.0), "arthur")
	await frames(10)
	for late in 3:
		hero.appear(Vector3(5.0, 0.0, 0.0), 1)
		await frames(10)
		var from := hero.position.y
		Input.action_press("jump")
		await frames(late)
		hero.toss(8.0)
		await frames(4)
		Input.action_release("jump")
		var top := from
		while hero.velocity.y > 0.0:
			top = maxf(top, hero.position.y)
			await frames(1)
		check(top - from > 7.4, "salto %d fotogrammi prima: sale di %.2f" % [late, top - from])
		await frames(60)


func _water() -> Water:
	var water := Water.new()
	add_child(water)
	return water


func _anemone(x: float, y: float) -> Anemone:
	var anemone := Anemone.new()
	anemone.position = Vector3(x, y, 0.0)
	add_child(anemone)
	return anemone


func _floor(y: float) -> void:
	var block: TerrainBlock = BLOCK.instantiate()
	block.cells = Vector2i(8, 1)
	block.position = Vector3(-3.0, y, 0.0)
	block.grass_density = 0
	add_child(block)


func _hero(at: Vector3, who: String) -> void:
	hero = HERO.instantiate()
	hero.position = at
	add_child(hero)
	hero.set_character(who)
