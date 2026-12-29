extends TestCase

const BOUNDS := Rect2(0, 0, 100, 40)

var target: Node3D
var camera: SideCamera


func test_follows_target() -> void:
	_setup(Vector3(40, 20, 0))
	camera.snap()
	target.position.x = 60
	await frames(120)
	check(absf(camera.position.x - 60) < 3.0, "x: %.1f" % camera.position.x)


func test_stays_inside_bounds() -> void:
	for corner in [Vector3(0, 0, 0), Vector3(100, 40, 0)]:
		_setup(corner)
		camera.snap()
		await frames(30)
		var view := camera.view_rect()
		check(view.has_area(), "inquadratura vuota")
		check(BOUNDS.grow(0.01).encloses(view), "angolo %s: inquadra %s" % [corner, view])


func test_small_room_is_centered() -> void:
	_setup(Vector3(1, 1, 0))
	camera.bounds = Rect2(0, 0, 4, 4)
	camera.snap()
	check(camera.view_rect().get_center().is_equal_approx(Vector2(2, 2)), "centro")


func test_keeps_falling_target_in_view() -> void:
	_setup(Vector3(50, 35, 0))
	camera.bounds = Rect2(0, -200, 100, 260)
	camera.snap()
	for i in 90:
		target.position.y -= 0.5
		await frames(1)
	check(camera.view_rect().has_point(Vector2(50, target.position.y)), "eroe fuori inquadratura")


func _setup(at: Vector3) -> void:
	target = Node3D.new()
	target.position = at
	add_child(target)
	camera = SideCamera.new()
	camera.target = target
	camera.bounds = BOUNDS
	add_child(camera)
