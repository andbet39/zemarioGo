extends Node3D
## L'arena del Divoratore di Soli: uno scontro intero visto dall'alto, con l'orda che sorge insieme al boss.
##
## Si apre dal titolo, o da sola (F6), e non dipende dalle stanze. Non legge né scrive la partita.
## Alla fine mostra punti, tempo e record, che stanno in un file loro; si riparte subito.
## Qui stanno le regole che riguardano tutti: chi colpisce chi, la serie, i punti, il tempo che rallenta, le scene.

signal ended(won: bool)
signal placed(mark: Node3D)

const Fighter := preload("res://arena/arena_hero.gd")
const Foe := preload("res://arena/arena_boss.gd")
const Mob := preload("res://arena/arena_mob.gd")
const Place := preload("res://arena/arena_place.gd")
const ArenaCamera := preload("res://arena/arena_camera.gd")
const ArenaScreen := preload("res://arena/arena_screen.gd")
const Mark := preload("res://arena/mark.gd")
const Fx := preload("res://arena/fx/fx.gd")
const PATH := "res://arena/arena.tscn"
const TITLE := "res://ui/title.tscn"
const RECORD := "user://arene.json"
const RECORD_KEY := "divoratore"

const RADIUS := 14.0
const MOST_MOBS := 14
## Quanti mostri possono colpire insieme, fase per fase.
const ATTACKERS: Array[int] = [2, 3, 4]
## Sotto questo numero ne sorgono altri da soli.
const FEW: Array[int] = [4, 5, 6]
const COMBO_SECONDS := 3.2
const HEAL_KILLS := 7
const HEAT: Array[float] = [0.35, 0.62, 1.0]
## Punti per S, A e B.
const RANKS: Array[int] = [62000, 44000, 26000]

var hero: Fighter
var boss: Foe
var place: Place
var fx: Fx
var camera: ArenaCamera
var screen: ArenaScreen
var mobs: Array[Node3D] = []
## Falsi quando gioca il bot di tools/arena.gd o un test.
var keep_record := true
var record_path := RECORD
## L'entrata si vede arrivando dal titolo: chi riprova vuole combattere.
var intro := true
var fighting := false
var time := 0.0
var score := 0
var kills := 0
var combo := 0
var best_combo := 0
var perfects := 0

var _combo_left := 0.0
var _heal_count := 0
var _spawn_wait := 2.0
var _skip := false
var _opening := false
var _stop_left := 0.0
var _slow_left := 0.0
var _slow_seconds := 1.0
var _slow_scale := 1.0


func _enter_tree() -> void:
	# Tutto si muove con i fotogrammi, non con i passi di fisica: niente da interpolare.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_add_keys(&"arena_up", [KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP, -1.0)
	_add_keys(&"arena_down", [KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN, 1.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _ready() -> void:
	Mob.looks()
	place = Place.new()
	add_child(place)
	fx = Fx.new()
	add_child(fx)
	hero = Fighter.new()
	hero.arena = self
	hero.position = Vector3(0.0, 0.0, 9.5)
	hero.facing = Vector3.FORWARD
	boss = Foe.new()
	boss.arena = self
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
	hero.health.died.connect(_lose)
	boss.defeated.connect(_win)
	boss.phase_changed.connect(_on_phase)
	boss.opened.connect(func(on: bool) -> void: screen.show_open(on))
	_warm_up()
	_enter()


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.001)
	_keep_time(real)
	for look in Mob.looks():
		look.set_shader_parameter("now", fx.now)
	fx.soul_target(hero.position + Vector3.UP)
	if not fighting:
		return
	time += delta
	_combo_left -= delta
	if _combo_left <= 0.0:
		combo = 0
	_check_marks()
	_spawn_wait -= delta
	if _spawn_wait <= 0.0:
		_spawn_wait = 3.2
		if mobs.size() < FEW[boss.phase - 1] and not boss.directed:
			summon(2, [0.0, 0.25, 0.35][boss.phase - 1])


func _input(event: InputEvent) -> void:
	if _opening and (event.is_action_pressed("jump") or event.is_action_pressed("sword") or event.is_action_pressed("hammer") or event.is_action_pressed("ui_accept") or event is InputEventScreenTouch and event.pressed):
		_skip = true


# --- Il tempo ---

## Il colpo si ferma un istante: dà peso.
func hitstop(seconds: float) -> void:
	_stop_left = maxf(_stop_left, seconds)


## Rallenta tutto per `seconds` secondi veri, poi riprende piano.
func slow(amount: float, seconds: float) -> void:
	_slow_scale = amount
	_slow_left = seconds
	_slow_seconds = seconds


func _keep_time(real: float) -> void:
	_stop_left -= real
	_slow_left -= real
	var pace := 1.0
	if _slow_left > 0.0:
		pace = lerpf(1.0, _slow_scale, smoothstep(0.0, 0.35, _slow_left / _slow_seconds))
	if _stop_left > 0.0:
		pace = 0.03
	Engine.time_scale = pace


# --- Chi colpisce chi ---

## Tutto ciò che si può colpire: dove sta e quanto è largo.
func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mob in mobs:
		if mob.is_up():
			out.append({"at": mob.position, "radius": mob.RADIUS})
	if boss.is_alive() and boss.position.y < 3.0:
		out.append({"at": boss.position, "radius": boss.RADIUS})
	return out


## Il colpo dell'eroe. Vero se ha preso qualcosa.
func strike(from: Vector3, facing: Vector3, move: Dictionary) -> bool:
	var found := false
	var big: bool = move.damage >= 40
	var launch: bool = move.damage >= 30
	for mob: Node3D in mobs.duplicate():
		if not mob.is_up() or not _reaches(from, facing, move, mob.position, mob.RADIUS):
			continue
		found = true
		var way: Vector3 = mob.position - from
		way.y = 0.0
		way = way.normalized() if way.length() > 0.1 else facing
		if launch:
			way = _toward_boss(mob.position, way)
		_count_kill(mob)
		mob.hit(way, 26.0 if big else (17.0 if launch else 7.5), 7.0 if big else 5.0)
		fx.spark(mob.position + Vector3.UP, way, 7, Fx.ICE, 13.0, 0.5)
	if boss.is_alive() and boss.position.y < 3.0 and _reaches(from, facing, move, boss.position, boss.RADIUS):
		var away: Vector3 = (hero.position - boss.position) * Vector3(1, 0, 1)
		var at: Vector3 = boss.position + away.normalized() * boss.RADIUS + Vector3.UP * 1.4
		var weight: float = 60.0 if move.damage > 100 else (13.0 if big else (7.0 if launch else 3.0))
		if hit_boss(move.damage, weight, at, big):
			found = true
			hero.gain(7.0 if big else 3.2)
	if found:
		hitstop(0.09 if big else (0.06 if launch else 0.035))
		camera.shake(0.45 if big else (0.25 if launch else 0.12))
	return found


func _reaches(from: Vector3, facing: Vector3, move: Dictionary, at: Vector3, radius: float) -> bool:
	var gap := at - from
	gap.y = 0.0
	if gap.length() - radius > move.reach:
		return false
	return gap.length() < radius + 0.6 or facing.angle_to(gap) < move.half


## Chi viene lanciato verso il boss, o quasi, ci arriva davvero.
func _toward_boss(from: Vector3, way: Vector3) -> Vector3:
	var gap: Vector3 = boss.position - from
	gap.y = 0.0
	if boss.is_alive() and gap.length() < 15.0 and way.angle_to(gap) < 1.0:
		return gap.normalized()
	return way


## Danno al boss, con numeri, scintille e serie.
func hit_boss(damage: int, weight: float, at: Vector3, big: bool) -> bool:
	var points := roundi(damage * randf_range(0.92, 1.08)) * (2 if boss.open else 1)
	if not boss.take_hit(points, weight):
		return false
	_chain()
	score += points * _worth()
	screen.number(at + Vector3.UP * 1.2, points, big or boss.open)
	var way := (at - boss.position) * Vector3(1, 0, 1)
	fx.spark(at, way + Vector3.UP * 0.4, 22 if big else 10, Fx.GOLD if boss.open else Fx.ICE, 14.0, 0.75)
	if big:
		fx.flash(at, Fx.ICE, 4.0, 0.2, 8.0)
	Sound.play(&"hit" if not big else &"clang", -3.0, 0.12)
	return true


## Una fila di mostri travolti da un altro.
func bowled(mob: Node3D) -> void:
	_count_kill(mob)
	hitstop(0.03)
	Sound.play(&"bones", -5.0, 0.2)


func _count_kill(mob: Node3D) -> void:
	kills += 1
	_chain()
	score += 100 * _worth()
	screen.number(mob.position + Vector3.UP * 2.0, 100 * _worth(), false, true)
	fx.soul(mob.position, 3)
	hero.gain(6.5)
	_heal_count += 1
	if _heal_count >= HEAL_KILLS and hero.is_alive() and hero.health.points < hero.POINTS:
		_heal_count = 0
		hero.health.heal(1)
		fx.soul(mob.position, 5, Color(1.0, 0.45, 0.6))
		Sound.play(&"heart", -5.0)


func _chain() -> void:
	combo += 1
	best_combo = maxi(best_combo, combo)
	_combo_left = COMBO_SECONDS
	screen.bump()


func _worth() -> int:
	return 1 + mini(combo / 10, 7)


## Lo scoppio di uno scheletro di brace: travolge i mostri, ferisce il boss e, se è vicino, l'eroe.
func blast(at: Vector3, radius: float) -> void:
	fx.explode(at + Vector3.UP * 0.6, radius)
	Sound.play(&"blast", -2.0, 0.12)
	camera.shake(0.5)
	for mob: Node3D in mobs.duplicate():
		var way: Vector3 = mob.position - at
		way.y = 0.0
		if mob.is_up() and way.length() < radius + 0.4:
			_count_kill(mob)
			mob.hit(_toward_boss(mob.position, way.normalized()), 16.0, 7.0)
	if not fighting:
		return
	if (boss.position - at).length() < radius + boss.RADIUS + 0.5:
		hit_boss(70, 20.0, at + Vector3.UP * 1.5, true)
	if hero.position.distance_to(at) < radius * 0.75 and not hero.is_dodging():
		hero.take_hit(at, 1)


func mark(kind: Mark.Kind, at: Vector3, way: Vector3, reach: float, width: float, seconds: float, damage: int, linger := 0.0) -> Mark:
	var one := Mark.new()
	one.kind = kind
	one.at = at
	one.way = way
	one.reach = reach
	one.width = width
	one.seconds = seconds
	one.damage = damage
	one.linger = linger
	add_child(one)
	one.burst.connect(_touch_mark.bind(one))
	placed.emit(one)
	return one


func _check_marks() -> void:
	for one: Mark in get_tree().get_nodes_in_group("marks"):
		if one.full and not one.done and one.linger > 0.0:
			_touch_mark(one)


func _touch_mark(one: Mark) -> void:
	if not fighting:
		return
	if one.damage > 0 and one.contains(hero.position, 0.1):
		hero.take_hit(one.at if one.kind != Mark.Kind.STRISCIA else hero.position - one.way, one.damage)
	if one.smash:
		for mob: Node3D in mobs.duplicate():
			if mob.is_up() and one.contains(mob.position, 0.4):
				var way: Vector3 = mob.position - one.at
				way.y = 0.0
				_count_kill(mob)
				mob.hit(way.normalized() if way.length() > 0.2 else one.way, 15.0, 9.0)


func perfect_dodge(at: Vector3) -> void:
	perfects += 1
	score += 250 * _worth()
	hero.gain(22.0)
	slow(0.28, 0.55)
	screen.word("Schivata perfetta", Fx.COLD, 0.9)
	fx.shock(at, 3.6, Fx.COLD, 0.5)
	fx.spark(at + Vector3.UP, Vector3.UP, 20, Fx.ICE, 10.0, 1.0)
	Sound.play(&"arena_perfect", -3.0, 0.0)


func hero_hurt() -> void:
	combo = 0
	hitstop(0.10)
	camera.shake(0.7)
	screen.hurt()


# --- La Furia ---

func fury_begins() -> void:
	screen.word("FURIA", Fx.ICE, 1.0)
	camera.kick(5.0)
	fx.shock(hero.position, 4.0, Fx.COLD, 0.6)
	fx.flash(hero.position + Vector3.UP * 3.0, Fx.COLD, 5.0, 1.2, 14.0)
	# Le anime vicine salgono con lui, poi il tempo si ferma nel punto più alto.
	fx.soul(hero.position + Vector3.LEFT * 3.0, 8)
	fx.soul(hero.position + Vector3.RIGHT * 3.0, 8)
	await get_tree().create_timer(0.52, false).timeout
	if fighting:
		slow(0.22, 0.42)


func fury_lands(at: Vector3) -> void:
	Sound.play(&"arena_quake", 2.0, 0.0)
	Sound.play(&"slam", 0.0)
	screen.flash(Color(0.75, 0.92, 1.0, 0.75), 0.25)
	ripple(at)
	camera.shake(1.0)
	camera.kick(4.0)
	hitstop(0.12)
	for i in 4:
		fx.shock(at, 5.0 + i * 3.4, [Fx.ICE, Fx.COLD, Fx.COLD, Fx.ICE][i], 0.4 + i * 0.13)
	fx.crack(at, 7.0, Color(0.25, 0.65, 1.0), 4.0)
	fx.debris(at, 34, 14.0, 0.4)
	fx.dust(at, 18, 1.4, 16.0)
	fx.spark(at + Vector3.UP * 0.4, Vector3.UP, 90, Fx.COLD, 22.0, 0.95, 0.15, 0.8)
	fx.ember(at, 6.0, 40, Fx.COLD, 6.0, 1.8, 0.14)
	fx.flash(at + Vector3.UP * 2.5, Fx.COLD, 9.0, 0.6, 22.0)
	for i in 10:
		var turn := TAU * i / 10.0
		fx.slash(at + Vector3.UP * 0.6, turn, randf_range(-0.5, 0.5), 1.0, 7.5, Fx.COLD, 1.0, 0.4, 0.3)


# --- L'orda ---

func may_attack() -> bool:
	return mobs.filter(func(m: Node3D) -> bool: return m.is_attacking()).size() < ATTACKERS[boss.phase - 1]


## Quanto e dove spostarsi per non stare addosso agli altri.
func apart(mob: Node3D) -> Vector3:
	var push := Vector3.ZERO
	for other in mobs:
		var gap: Vector3 = mob.position - other.position
		gap.y = 0.0
		if other != mob and gap.length() < 1.5 and gap.length() > 0.01:
			push += gap.normalized() * (1.5 - gap.length())
	return push.limit_length(1.0)


## Fa sorgere `count` scheletri attorno all'arena; `burning` è quanti hanno il fuoco dentro.
func summon(count: int, burning: float) -> void:
	for i in count:
		if mobs.size() >= MOST_MOBS:
			return
		var at := Vector3.ZERO
		for attempt in 8:
			at = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, RADIUS - 2.0)
			if at.distance_to(hero.position) > 3.5 and at.distance_to(boss.position) > 3.0:
				break
		var mob := Mob.new()
		mob.arena = self
		var luck := randf()
		mob.kind = Mob.Kind.BRACE if luck < burning else (Mob.Kind.CORRIDORE if luck < burning + 0.12 + 0.10 * boss.phase else Mob.Kind.FANTE)
		mob.position = at
		mob.facing = ((hero.position - at) * Vector3(1, 0, 1)).normalized()
		mob.fallen.connect(func(gone: Node3D) -> void: mobs.erase(gone))
		mobs.append(mob)
		add_child(mob)
		fx.crack(at, 1.5, Fx.FIRE, 2.4)
		fx.debris(at, 5, 5.0, 0.22)
		fx.dust(at, 4, 0.6, 2.0)
		fx.ember(at, 0.7, 4, Fx.FIRE, 3.0, 1.2)


## Il punto più vicino a `at` che non sia fuori dall'arena o, per l'eroe e i mostri, dentro il boss.
func keep_inside(at: Vector3, radius: float, mind_boss: bool) -> Vector3:
	var flat := Vector3(at.x, 0.0, at.z)
	if mind_boss and boss.is_alive() and boss.position.y < 1.0:
		var away := flat - Vector3(boss.position.x, 0.0, boss.position.z)
		var reach: float = boss.RADIUS + radius
		if away.length() < reach:
			if away.length() < 0.01:
				away = Vector3.BACK
			flat = flat - away + away.normalized() * reach
	return flat.limit_length(RADIUS - radius)


func _shatter_all() -> void:
	for mob: Node3D in mobs.duplicate():
		var way: Vector3 = mob.position - boss.position
		way.y = 0.0
		fx.shatter(mob.position, way.normalized(), 9.0)
		mob._leave()
	if not mobs.is_empty():
		Sound.play(&"bones", -3.0)


# --- Le scene ---

## L'onda che piega l'immagine.
func ripple(at: Vector3) -> void:
	screen.ripple(at)


func guard_broken(at: Vector3) -> void:
	slow(0.2, 0.7)
	screen.word("Guardia rotta", Fx.GOLD, 1.3)
	screen.flash(Color(1.0, 0.9, 0.6, 0.5), 0.2)
	camera.shake(0.9)
	camera.kick(4.0)
	ripple(at)
	score += 1000
	fx.shock(boss.position, 7.0, Fx.GOLD, 0.6)
	fx.spark(at, Vector3.UP, 70, Fx.GOLD, 16.0, 1.0, 0.14, 0.8)


func _on_phase(phase: int) -> void:
	place.heat = HEAT[phase - 1]
	_cancel_marks()
	_shatter_all()
	hero.posing = true
	_spawn_wait = 4.0
	var from: Vector3 = boss.position
	var side := ((hero.position - from) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.45)
	camera.glide(from + side * 9.5 + Vector3(1.5, 2.6, 0.0), from + Vector3.UP * 3.9, 42.0, 0.7)
	screen.word(["", "Il sole brucia", "Eclissi"][phase - 1], Fx.FIRE, 1.8)
	await get_tree().create_timer(1.7, false).timeout
	camera.release(0.6)
	hero.posing = false
	hero._safe_left = 1.2


func _enter() -> void:
	boss.directed = true
	Sound.music(&"arena", 0.8)
	if intro:
		_opening = true
		await _birth()
		_opening = false
	else:
		place.heat = HEAT[0]
		boss.visible = true
		await get_tree().create_timer(0.55, false).timeout
		Sound.play(&"arena_roar", -3.0)
	if not is_inside_tree():
		return
	boss.directed = false
	fighting = true
	screen.begin()
	boss.fight()


## Aspetta, a meno che chi gioca non voglia saltare.
func _hold(seconds: float) -> bool:
	while seconds > 0.0 and not _skip:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		seconds -= get_process_delta_time()
	return not _skip


## L'entrata: il pavimento batte come un cuore, poi il Divoratore esce dal centro.
func _birth() -> void:
	boss.visible = false
	place.seal()
	place.heat = 0.1
	camera.cut(Vector3(-2.4, 1.0, 13.4), Vector3(0.5, 9.0, -20.0), 46.0)
	camera.glide(Vector3(-2.6, 1.7, 13.0), Vector3(0.0, 2.6, -6.0), 42.0, 2.5)
	for beat in 3:
		if not await _hold(0.62):
			return _cut_birth()
		place.pulse(Vector3.ZERO)
		Sound.play(&"stomp", -2.0 + beat * 2.0, 0.0)
		camera.shake(0.25 + 0.2 * beat)
		fx.dust(Vector3.ZERO, 6, 0.7, 4.0)
		fx.ember(Vector3.ZERO, 2.5, 8 + beat * 8, Fx.FIRE, 4.0)
		place.heat = 0.2 + beat * 0.2
	if not await _hold(0.5):
		return _cut_birth()
	boss.visible = true
	boss.play(&"Nascita", 0.0)
	camera.glide(Vector3(3.4, 1.2, 9.6), Vector3(0.0, 2.8, 0.0), 48.0, 0.45)
	if not await _hold(0.38):
		return _cut_birth()
	place.burst()
	place.pulse(Vector3.ZERO)
	Sound.play(&"arena_quake", 2.0, 0.0)
	Sound.play(&"rock_break", 0.0)
	screen.flash(Color(1.0, 0.75, 0.4, 0.6), 0.25)
	fx.explode(Vector3(0.0, 0.5, 0.0), 3.6)
	fx.debris(Vector3.ZERO, 30, 14.0, 0.4)
	camera.shake(1.0)
	camera.glide(Vector3(5.8, 1.5, 9.4), Vector3(0.0, 3.3, 0.0), 46.0, 3.1)
	# Artiglio a terra, scure fuori, scure a terra, il primo passo.
	for blow: Array in [[0.40, Vector3(1.8, 0, 2.2), 0.5], [0.44, Vector3(-1.6, 0, 1.0), 0.6], [0.34, Vector3(-1.8, 0, 3.2), 0.9], [1.26, Vector3(0.6, 0, 1.6), 0.7]]:
		if not await _hold(blow[0]):
			return _cut_birth()
		Sound.play(&"slam", -3.0)
		camera.shake(blow[2])
		fx.dust(blow[1], 9, 1.0, 5.0)
		fx.debris(blow[1], 8, 7.0, 0.3)
		fx.crack(blow[1], 2.4, Fx.FIRE, 5.0)
		fx.spark(blow[1], Vector3.UP, 14, Fx.FIRE, 11.0, 0.9)
	if not await _hold(0.7):
		return _cut_birth()
	camera.glide(Vector3(2.0, 1.7, 8.4), Vector3(0.0, 3.9, 0.0), 48.0, 0.5)
	place.heat = HEAT[0]
	boss.roar()
	if not await _hold(0.66):
		return _cut_birth()
	screen.title_card(boss.NAME)
	camera.glide(Vector3(2.4, 2.3, 9.8), Vector3(0.0, 4.0, 0.0), 44.0, 1.7)
	if not await _hold(1.75):
		return _cut_birth()
	camera.release(0.9)
	await _hold(0.35)


## Saltata: si arriva subito allo stesso punto.
func _cut_birth() -> void:
	place.burst()
	place.heat = HEAT[0]
	boss.visible = true
	boss.play(&"Attesa", 0.2)
	screen.hide_card()
	camera.release(0.45)


func _cancel_marks() -> void:
	for one in get_tree().get_nodes_in_group("marks"):
		one.cancel()


func _lose() -> void:
	if not fighting:
		return
	fighting = false
	_cancel_marks()
	fx.clear_sky()
	slow(0.25, 1.3)
	screen.lose()
	# Da terra, dietro l'eroe caduto: il Divoratore gli ruggisce sopra.
	var gap := (hero.position - boss.position) * Vector3(1, 0, 1)
	var side := gap.normalized().rotated(Vector3.UP, 0.5) if gap.length() > 0.1 else Vector3.BACK
	if gap.length() > 0.1:
		boss.facing = gap.normalized()
	camera.glide(hero.position + side * 5.5 + Vector3.UP * 1.5, boss.position * Vector3(1, 0, 1) + side.cross(Vector3.UP) * 2.8 + Vector3.UP * 3.0, 54.0, 0.9)
	Sound.music(&"", 0.8)
	ended.emit(false)
	screen.show_result(false, _finish(false), 2.4)
	await get_tree().create_timer(0.5, false).timeout
	boss.play(&"Ruggito", 0.2)
	await get_tree().create_timer(0.66, false).timeout
	Sound.play(&"arena_roar", -2.0)


## La fine del Divoratore: il sole gli esce dal petto, lui si spacca, e fa giorno.
func _win() -> void:
	if not fighting:
		return
	fighting = false
	_cancel_marks()
	fx.clear_sky()
	_shatter_all()
	hero.velocity = Vector3.ZERO
	hero.posing = true
	score += hero.health.points * 600 + maxi(0, 240 - roundi(time)) * 40
	var result := _finish(true)
	ended.emit(true)
	Sound.music(&"", 1.2)
	Sound.play(&"arena_roar", 0.0, 0.0)
	slow(0.12, 1.0)
	screen.flash(Color(1.0, 1.0, 1.0, 0.8), 0.3)
	camera.shake(1.0)
	var at := Vector3(boss.position.x, 0.0, boss.position.z)
	create_tween().tween_property(boss, "position", at, 0.25)
	boss.fall_apart()
	# Di tre quarti: l'eroe non deve coprire il boss.
	var side := ((hero.position - at) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.62)
	camera.glide(at + side * 8.0 + Vector3(2.0, 1.6, 0.0), at + Vector3.UP * 3.0, 46.0, 0.8)
	await get_tree().create_timer(1.22, false).timeout
	if not is_inside_tree():
		return
	Sound.play(&"slam", 0.0)
	camera.shake(0.7)
	fx.dust(at, 12, 1.2, 7.0)
	camera.glide(at + side * 9.0 + Vector3(-1.5, 1.2, 0.0), at + Vector3.UP * 4.4, 50.0, 1.7)
	Sound.play(&"arena_rise", 0.0, 0.0)
	for i in 6:
		await get_tree().create_timer(0.28, false).timeout
		camera.shake(0.3 + 0.1 * i)
		fx.ember(at + Vector3.UP * 3.0, 2.0, 14, Fx.GOLD, 6.0, 1.6, 0.14)
		fx.spark(at + Vector3.UP * 3.5, Vector3.UP, 12, Fx.GOLD, 14.0, 1.0)
	place.burst_sun(at)
	hitstop(0.12)
	screen.flash(Color(1.0, 0.95, 0.8, 1.0), 1.1)
	ripple(at + Vector3.UP * 3.0)
	Sound.play(&"arena_quake", 3.0, 0.0)
	camera.shake(1.0)
	for i in 5:
		fx.explode(at + Vector3(randf_range(-1.5, 1.5), 1.0 + i * 0.9, randf_range(-1.5, 1.5)), 3.0 + i * 0.4, i == 0)
	fx.debris(at, 40, 16.0, 0.4)
	for i in 14:
		fx.shatter(at + Vector3.UP * randf_range(0.0, 3.0), Vector3(randfn(0, 1), 0, randfn(0, 1)).normalized(), 12.0)
	boss.dissolve(0.9)
	create_tween().tween_property(place, "dawn", 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(place, "heat", 0.12, 2.0)
	await get_tree().create_timer(1.1, false).timeout
	if not is_inside_tree():
		return
	Sound.play(&"victory", 0.0, 0.0)
	hero.facing = Vector3.BACK
	hero.celebrate()
	camera.cut(hero.position + Vector3(-0.6, 0.7, 5.2), hero.position + Vector3(2.6, 2.3, -4.0), 48.0)
	camera.glide(hero.position + Vector3(1.6, 1.1, 6.4), hero.position + Vector3(4.2, 2.7, -4.0), 48.0, 5.0)
	screen.show_result(true, result, 1.7)


## I conti: chiude il record e dice cosa mostrare.
func _finish(won: bool) -> Dictionary:
	var old := _record()
	var best: bool = won and score > int(old.get("score", 0))
	var rank := "C"
	for i in RANKS.size():
		if score >= RANKS[i]:
			rank = ["S", "A", "B"][i]
			break
	if won and keep_record:
		_write_record({
			"score": maxi(score, int(old.get("score", 0))),
			"time": minf(time, float(old.get("time", time))),
		})
	return {"won": won, "rank": rank, "best": best, "old": int(old.get("score", 0))}


func _records() -> Dictionary:
	if not FileAccess.file_exists(record_path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(record_path))
	return data if data is Dictionary else {}


func _record() -> Dictionary:
	var mine: Variant = _records().get(RECORD_KEY, {})
	return mine if mine is Dictionary else {}


func _write_record(mine: Dictionary) -> void:
	var all := _records()
	all[RECORD_KEY] = mine
	var file := FileAccess.open(record_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(all))
		file.close()


## Lo stesso scontro da capo, senza dissolvenze.
func again() -> void:
	get_tree().paused = false
	if RoomManager.screen != self:
		get_tree().reload_current_scene()
		return
	var next: Node = load(PATH).instantiate()
	next.intro = false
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
	fx.warm_up(hero.position + Vector3.UP * 0.6)
	var box := Node3D.new()
	box.scale = Vector3.ONE * 0.001
	box.position.y = 1.0
	hero.add_child(box)
	for look: Material in Mob.looks():
		var body := MeshInstance3D.new()
		body.mesh = BoxMesh.new()
		body.material_override = look
		box.add_child(body)
	for scene: PackedScene in [Mob.MINION, Mob.RUNNER]:
		var mob: Node3D = scene.instantiate()
		for part: MeshInstance3D in mob.find_children("*", "MeshInstance3D", true, false):
			part.material_override = Mob.EYES if part.name == "Mob_Eyes" else Mob.looks()[0]
		box.add_child(mob)
	# Resta per tutto lo scontro: tiene pronto il disegno dei segni.
	var sign := MeshInstance3D.new()
	sign.mesh = PlaneMesh.new()
	var look := ShaderMaterial.new()
	look.shader = Mark.SHADER
	sign.material_override = look
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.add_child(sign)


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
