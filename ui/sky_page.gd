class_name SkyPage
extends Control
## La pagina "Il cielo" della pausa: le costellazioni con le stelle accese e i posti vuoti, dove cercare e che cosa si vince.

signal closed

const INK := Color(1, 0.72, 0.42)
const BRIGHT := Color(1, 0.94, 0.82)
## Coprente: sotto restano la mappa e le scritte della pausa.
const NIGHT := Color(0.015, 0.02, 0.075)
## Quelle che ancora non si possono cercare: aspettano che il lago si abbassi.
const UNDER_LAKE := "sotto il lago"
const IN_CITY := "nella città"
## Oltre, i nomi delle stanze non stanno in una riga.
const MOST_ROOMS := 4
const MARGIN := 84.0
## Dove stanno le figure: bordo, e in basso lo spazio delle scritte.
const EDGE := 40.0
const WORDS_SPACE := 120.0
## Le più larghe che, sullo schermo più stretto, non si toccano.
const PATCH_SIZE := Vector2(262, 276)
const BACK_SIZE := Vector2(150, 88)
const BACK := "torna"
## Da ogni figura dove portano sinistra, su, destra e giù; vuoto: si resta. Scelte da sole, le direzioni
## cambierebbero con la forma dello schermo.
const WAYS := {
	"spada": ["", "corona", "corona", "lanterna"],
	"corona": ["spada", "", "torre", "lanterna"],
	"torre": ["corona", "", "campana", "lanterna"],
	"lanterna": ["spada", "corona", "campana", BACK],
	"campana": ["torre", "torre", "", BACK],
	BACK: ["lanterna", "campana", "", ""],
}

var patches: Dictionary[String, Button] = {}
var back_button: Button

var _chosen: String = StarSky.LIST.keys()[0]
var _where: Label
var _reward: Label
var _quiet := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var back := ColorRect.new()
	back.color = NIGHT
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	add_child(Dust.new())
	_label("Il cielo", 50).position = Vector2(MARGIN, 40)
	var lit := StarSky.lit()
	var count := _label("%d %s su %d" % [lit, "stella" if lit == 1 else "stelle", StarSky.ids().size()], 26)
	count.position = Vector2(MARGIN + 2, 106)
	count.modulate = INK
	for constellation: String in StarSky.LIST:
		var patch := Patch.new(constellation)
		patch.focus_entered.connect(_choose.bind(constellation))
		patches[constellation] = patch
		_add_choice(patch)
	_where = _label("", 25)
	_reward = _label("", 23)
	_add_back_button()
	_join_ways()
	_choose(_chosen)
	resized.connect(_arrange)
	_arrange()


## Mette il fuoco sulla prima figura, senza far rumore.
func focus_first() -> void:
	_quiet = true
	patches.values()[0].grab_focus()
	_quiet = false


## Che cosa manca alla figura scelta e in quali stanze cercarlo.
func where_text() -> String:
	var figure: Dictionary = StarSky.LIST[_chosen]
	var missing: Array = figure.stars.filter(func(star: Dictionary) -> bool: return not GameState.has_flag(star.id))
	if missing.is_empty():
		return "%s:  completa" % figure.name
	var in_city := missing.map(func(star: Dictionary) -> String: return star.id.get_slice("/", 1)).filter(func(room: String) -> bool: return room.begins_with("citta_"))
	var different := {}
	for room: String in in_city:
		different[room] = true
	if different.size() > MOST_ROOMS and StarSky.is_open(missing[0].id):
		return "%s:  %d %s" % [figure.name, missing.size(), IN_CITY]
	var rooms: Dictionary[String, int] = {}
	var hidden := 0
	for star: Dictionary in missing:
		if StarSky.is_open(star.id):
			var room := WorldMap.room_name(star.id.get_slice("/", 1))
			rooms[room] = rooms.get(room, 0) + 1
		else:
			hidden += 1
	# Se mancano solo quelle sommerse, "mancano sotto il lago" non si direbbe.
	if hidden == missing.size():
		return "%s:  %s" % [figure.name, UNDER_LAKE]
	var places: Array[String] = []
	for room in rooms:
		places.append(room if rooms[room] == 1 else "%s (%d)" % [room, rooms[room]])
	if hidden > 0:
		places.append(UNDER_LAKE)
	return "%s:  %s  %s" % [figure.name, "manca" if missing.size() == 1 else "mancano", "  ·  ".join(places)]


func _choose(constellation: String) -> void:
	_chosen = constellation
	_where.text = where_text()
	_reward.text = StarSky.LIST[constellation].reward
	_reward.modulate = Color(1, 0.86, 0.6) if StarSky.is_complete(constellation) else Color(1, 1, 1, 0.6)


func _label(text: String, points: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", points)
	add_child(label)
	return label


func _add_choice(choice: Choice) -> void:
	choice.focus_entered.connect(func() -> void:
		if not _quiet:
			Sound.play(&"ui_move", -10.0, 0.0))
	add_child(choice)


func _add_back_button() -> void:
	back_button = Choice.new()
	back_button.text = "Torna"
	back_button.size = BACK_SIZE
	back_button.pressed.connect(func() -> void:
		Sound.play(&"ui_accept", -4.0, 0.0)
		closed.emit())
	_add_choice(back_button)


func _join_ways() -> void:
	var buttons: Dictionary[String, Button] = patches.duplicate()
	buttons[BACK] = back_button
	for from: String in WAYS:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var to: String = WAYS[from][side]
			buttons[from].set_focus_neighbor(side, buttons[to if to != "" else from].get_path())


## Le figure si spargono su qualunque forma di schermo; scritte e Torna restano in basso.
func _arrange() -> void:
	var room := size - Vector2(EDGE * 2.0, EDGE + WORDS_SPACE)
	for constellation in patches:
		patches[constellation].size = PATCH_SIZE
		patches[constellation].position = Vector2(EDGE, EDGE) + StarSky.LIST[constellation].page * room - PATCH_SIZE / 2.0
	_where.position = Vector2(MARGIN, size.y - 96.0)
	_reward.position = Vector2(MARGIN, size.y - 60.0)
	back_button.position = size - BACK_SIZE - Vector2(MARGIN, 14.0)


## Ciò che si può scegliere nella pagina: quando ha il fuoco, quattro angoli intorno.
class Choice extends Button:
	func _init() -> void:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		mouse_entered.connect(grab_focus)

	func _draw() -> void:
		if not has_focus():
			return
		for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var corner := size / 2.0 + way * (size / 2.0 - Vector2(4, 2))
			draw_polyline([corner - Vector2(way.x * 18, 0), corner, corner - Vector2(0, way.y * 18)], INK, 2.5, true)


## Una costellazione: stelle accese, posti vuoti, linee, nome e conto.
class Patch extends Choice:
	## Centro e grandezza della figura rispetto al riquadro: sotto restano nome e conto.
	const MIDDLE := 0.4
	const REACH := 0.31
	const STAR := 15.0
	## Le linee si fermano prima delle stelle.
	const GAP := 11.0

	var _figure: Dictionary
	var _time := 0.0

	func _init(constellation: String) -> void:
		super()
		_figure = StarSky.LIST[constellation]

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		super()
		var spots: Array[Vector2] = []
		var lit: Array[bool] = []
		for star: Dictionary in _figure.stars:
			spots.append(Vector2(size.x / 2.0, size.y * MIDDLE) + star.spot * Vector2(1, -1) * size.y * REACH)
			lit.append(GameState.has_flag(star.id))
		var got := lit.count(true)
		var full := got == lit.size()
		for line: Array in _figure.lines:
			var from := spots[line[0]]
			var to := spots[line[1]]
			var gap := from.direction_to(to) * GAP
			var light := 0.14
			if lit[line[0]] and lit[line[1]]:
				light = 0.9 if full else 0.55
			draw_line(from + gap, to - gap, Color(1, 0.8, 0.55, light), 2.0 if full else 1.5, true)
		for i in spots.size():
			if lit[i]:
				_star(spots[i], STAR + 1.5 * sin(_time * 2.0 + i))
			else:
				draw_arc(spots[i], 5.5, 0.0, TAU, 20, Color(0.75, 0.82, 1.0, 0.65), 1.5, true)
		var ink := BRIGHT if has_focus() else Color(1, 0.86, 0.7, 0.8)
		_words(_figure.name, 26, size.y - 34.0, ink)
		_words("%d / %d" % [got, lit.size()], 20, size.y - 10.0, Color(INK, ink.a))

	func _star(at: Vector2, radius: float) -> void:
		draw_circle(at, radius * 0.75, Color(1, 0.75, 0.42, 0.13))
		draw_colored_polygon(WorldMap.star_shape(at, radius), Color(1, 0.9, 0.68))

	func _words(text: String, points: int, y: float, ink: Color) -> void:
		draw_string(get_theme_default_font(), Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, points, ink)


## La polvere di stelle dello sfondo, sempre la stessa.
class Dust extends Control:
	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var dice := RandomNumberGenerator.new()
		dice.seed = 7
		for i in 260:
			var at := Vector2(dice.randf(), dice.randf()) * size
			draw_circle(at, dice.randf_range(0.6, 1.5), Color(0.72, 0.8, 1.0, dice.randf_range(0.12, 0.5)))
