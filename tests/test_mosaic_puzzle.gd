extends TestCase
## L'enigma dell'Archivio: cinque rintocchi, nell'ordine dei mosaici del soffitto.

var puzzle: MosaicPuzzle


func test_right_order_opens() -> void:
	_puzzle()
	var lit: Array[int] = []
	for i in MosaicPuzzle.ORDER.size():
		check(not GameState.has_flag("citta/mosaico"), "al rintocco %d ancora chiuso" % i)
		# Senza aspettare che l'acqua si fermi.
		await _ring(MosaicPuzzle.ORDER[i])
		lit.append(puzzle.step())
	eq(MosaicPuzzle.ORDER, [0, 1, 0, 2, 1], "da sinistra a destra")
	eq(lit, [1, 2, 3, 4, 5], "ogni rintocco giusto accende un mosaico")
	check(GameState.has_flag("citta/mosaico"), "aperto")
	eq(_lit(), 5, "tutti accesi")


func test_wrong_bell_starts_over() -> void:
	_puzzle()
	for level: int in [0, 1, 0]:
		await _ring(level)
	await _ring(1)
	eq([puzzle.step(), _lit()], [0, 0], "un errore spegne tutto")
	for level: int in [0, 1]:
		await _ring(level)
	await _ring(2)
	eq(puzzle.step(), 0, "di nuovo")
	await _ring(0)
	await _ring(0)
	eq([puzzle.step(), _lit()], [1, 1], "ma se è la prima nota, conta come prima")
	check(not GameState.has_flag("citta/mosaico"), "chiuso")


## La stessa campana due volte di fila non muove l'acqua, ma nell'enigma è un rintocco.
func test_silent_water_counts_too() -> void:
	GameState.water = 0
	_puzzle()
	await _ring(0)
	eq(puzzle.step(), 1, "l'oro, con l'acqua già alta")


func test_solved_stays_solved() -> void:
	GameState.set_flag("citta/mosaico")
	_puzzle()
	await frames(2)
	eq([puzzle.step(), _lit()], [5, 5], "ricaricando è risolto")
	await _ring(2)
	eq([puzzle.step(), _lit()], [5, 5], "e resta risolto")


func _puzzle() -> void:
	add_child(Water.new())
	for level in 3:
		var bell: WaterBell = load("res://world/water/water_bell.tscn").instantiate()
		bell.level = level
		bell.name = "Campana%d" % level
		bell.position = Vector3(level * 4.0, 3.7, -1.7)
		add_child(bell)
	puzzle = MosaicPuzzle.new()
	add_child(puzzle)


func _ring(level: int) -> void:
	await frames(35)
	eq((get_node("Campana%d" % level) as WaterBell).take_hit(Hit.new(1, Hit.Type.SWORD, 0.0)), Hit.Result.HURT, "suona")


func _lit() -> int:
	return puzzle.panels().filter(func(on: bool) -> bool: return on).size()
