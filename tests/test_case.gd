class_name TestCase
extends Node
## Base dei test: ogni metodo test_* gira su un'istanza nuova.

var failures: PackedStringArray = []


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)


func eq(got: Variant, want: Variant, msg: String) -> void:
	check(got == want, "%s: atteso %s, ottenuto %s" % [msg, want, got])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
