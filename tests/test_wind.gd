extends TestCase
## Vento verso sinistra, com'è di serie: ci si ripara a sinistra di un muro.

const ROOM := "res://tests/fixtures/faro_b.tscn"
const FIRES := "res://tests/fixtures/faro_a.tscn"
const X := 8.0

var hero: Hero
var wind: WindZone


func test_gust_in_the_open_puts_the_flame_out() -> void:
	await _enter()
	await _until_gust_ends()
	check(not hero.flame.is_lit, "spenta")


func test_gust_behind_a_two_unit_wall_does_not() -> void:
	await _enter()
	_wall(X + 3.0, 2.0)
	await _until_gust_ends()
	check(hero.flame.is_lit, "al riparo")


func test_low_wall_is_not_enough() -> void:
	await _enter()
	_wall(X + 3.0, 1.0)
	await _until_gust_ends()
	check(not hero.flame.is_lit, "spenta")


func test_wall_on_the_wrong_side_is_no_shelter() -> void:
	await _enter()
	_wall(X - 5.0, 2.0)
	await _until_gust_ends()
	check(not hero.flame.is_lit, "spenta")


func test_warning_comes_one_second_before() -> void:
	await _enter()
	var at := {"warned": 0, "blew": 0}
	wind.warned.connect(func() -> void: at.warned = Engine.get_physics_frames())
	wind.blew.connect(func() -> void: at.blew = Engine.get_physics_frames())
	await _until_phase(&"warning")
	check(hero.flame.is_lit, "durante l'avviso resta accesa")
	await _until_phase(&"gust")
	check(at.warned > 0 and absi(at.blew - at.warned - 60) <= 2, "dopo %d passi" % [at.blew - at.warned])


func test_wind_never_hurts_or_pushes() -> void:
	await _enter()
	var life := hero.health.points
	var x := hero.position.x
	await _until_phase(&"gust")
	for i in 60:
		await frames(1)
		if hero.velocity.x != 0.0:
			break
	eq([hero.health.points, hero.position.x, hero.velocity.x], [life, x, 0.0], "vita, posto e velocità")


func test_breaking_the_rock_lets_the_wind_in() -> void:
	await _enter()
	wind.reach = 40.0
	var rock: BreakableRock = load("res://world/breakable_rock.tscn").instantiate()
	rock.position = Vector3(X + 8.0, 4, 0)
	RoomManager.current_room.add_child(rock)
	await frames(2)
	check(wind.is_sheltered(hero.global_position), "il masso ripara tutto il corridoio")
	eq(rock.take_hit(Hit.new(2, Hit.Type.HAMMER, X)), Hit.Result.HURT, "spaccato")
	await frames(2)
	check(not wind.is_sheltered(hero.global_position), "ora il vento entra")


func test_no_gust_while_the_veil_is_down() -> void:
	await _enter()
	await _until_phase(&"warning")
	RoomManager.transitioning = true
	await frames(2)
	eq(wind.phase(), &"calm", "durante il cambio di stanza")
	await frames(200)
	eq(wind.phase(), &"calm", "il ritmo è fermo")
	RoomManager.transitioning = false
	await frames(30)
	eq(wind.phase(), &"calm", "e riparte dalla calma")


func test_first_entry_can_bring_the_gust_at_once() -> void:
	await _enter(func(zone: WindZone) -> void: zone.gust_on_first_entry = true)
	eq(wind.phase(), &"warning", "avviso appena entrati")
	await frames(75)
	check(not hero.flame.is_lit, "spenta")


func test_outside_the_zone_nothing_happens() -> void:
	await _enter(func(zone: WindZone) -> void: zone.position.x = X + 30.0)
	await _until_gust_ends()
	check(hero.flame.is_lit, "accesa")


## Accanto a un braciere acceso il vento non la spegne: altrimenti si accenderebbe e spegnerebbe di continuo.
func test_beside_a_burning_brazier_is_safe() -> void:
	await _enter(Callable(), FIRES)
	var outs := [0]
	hero.flame.went_out.connect(func() -> void: outs[0] += 1)
	await _until_gust_ends()
	eq(outs[0], 0, "spenta volte")


func test_leaving_the_room_calms_the_air() -> void:
	await _enter()
	await _until_phase(&"gust")
	await frames(10)
	check(WindZone.now < -0.5, "soffia verso sinistra: %.2f" % WindZone.now)
	await RoomManager.go_to("res://tests/fixtures/room_a.tscn", "left")
	eq(WindZone.now, 0.0, "aria ferma")


func _enter(prepare := Callable(), room := ROOM) -> void:
	await RoomManager.go_to(room, "start", true)
	hero = RoomManager.hero
	wind = load("res://world/flame/wind_zone.tscn").instantiate()
	wind.position = Vector3(X, 0, 0)
	wind.size = Vector2(16, 10)
	if prepare.is_valid():
		prepare.call(wind)
	hero.position = Vector3(X, 0.05, 0.0)
	hero.reset_physics_interpolation()
	hero.flame.light()
	await frames(5)
	RoomManager.current_room.add_child(wind)
	await frames(5)
	check(hero.flame.is_lit, "accesa prima")


func _until_phase(goal: StringName) -> void:
	for i in 400:
		if wind.phase() == goal:
			return
		await frames(1)
	check(false, "mai arrivata: %s" % goal)


func _until_gust_ends() -> void:
	await _until_phase(&"gust")
	await _until_phase(&"calm")


## Muro alto `height`, con la faccia sinistra in `x`.
func _wall(x: float, height: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2, height, 4)
	body.add_child(shape)
	body.position = Vector3(x + 1.0, height / 2.0, 0)
	RoomManager.current_room.add_child(body)
