extends SceneTree
## Headless test runner:  godot --headless --path . --script res://tests/run_tests.gd
## Every test_*.gd file in res://tests with test_* methods is executed.

var failures: Array = []
var passed := 0
var current := ""

func _init() -> void:
	SaveSystem.root = "user://test_profiles"
	Loc.set_language("en")
	var files: Array = []
	var d := DirAccess.open("res://tests")
	for f in d.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	var only := OS.get_environment("AH_TEST")
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		var inst: Object = script.new()
		inst.set("t", self)
		for m in inst.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			if only != "" and not (f + ":" + name).contains(only):
				continue
			current = f + ":" + name
			var before := failures.size()
			inst.call(name)
			if failures.size() == before:
				passed += 1
				print("  ok   ", current)
			else:
				print("  FAIL ", current)
	print("\n%d passed, %d failed" % [passed, failures.size()])
	for fl in failures:
		print("  - ", fl)
	SaveSystem.delete_profile("t_save")
	SaveSystem.delete_profile("t_bak")
	SaveSystem.delete_profile("t_smoke")
	quit(1 if failures.size() > 0 else 0)

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])

func eq(a: Variant, b: Variant, msg: String) -> void:
	if a != b:
		failures.append("%s: %s (got %s, expected %s)" % [current, msg, str(a), str(b)])
