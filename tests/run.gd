extends Node
## Esegue i test e chiude con codice 1 se qualcosa fallisce.

const MAX_FRAMES := 60 * 60 * 10

var _ok := 0
var _fail := 0


func _ready() -> void:
	# Gli autoload sono attivi anche qui: i test non devono toccare la partita vera.
	GameState.save_path = "user://test_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 else ""
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd" and (filter == "" or filter in file):
			await _run_file(file)
	_reset()
	# I suoni ancora in corso vanno spenti e il loro filo deve accorgersene prima di uscire.
	Sound.silence()
	for i in 4:
		await get_tree().process_frame
		OS.delay_msec(25)
	print("%d ok, %d fail" % [_ok, _fail])
	get_tree().quit(1 if _fail > 0 or _ok == 0 else 0)


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() > MAX_FRAMES:
		print("FALLITO: tempo scaduto")
		get_tree().quit(1)


func _reset() -> void:
	RoomManager.reset()
	GameState.save_enabled = true
	GameState.new_game()
	for suffix: String in ["", ".tmp", ".bak", ".v1", ".rotto"]:
		var path: String = GameState.save_path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _run_file(file: String) -> void:
	var script := load("res://tests/" + file) as GDScript
	if script == null or not script.can_instantiate():
		_fail += 1
		print("FAIL %s: non si carica" % file)
		return
	for method in script.get_script_method_list():
		var test: String = method.name
		if not test.begins_with("test_"):
			continue
		_reset()
		var case: TestCase = script.new()
		add_child(case)
		await get_tree().physics_frame
		await case.call(test)
		if case.failures.is_empty():
			_ok += 1
		else:
			_fail += 1
			print("FAIL %s.%s: %s" % [file.get_basename(), test, "; ".join(case.failures)])
		case.free()
		for action in InputMap.get_actions():
			Input.action_release(action)
		await get_tree().physics_frame
