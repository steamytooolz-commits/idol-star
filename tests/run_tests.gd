extends SceneTree
## Headless test runner: godot --headless --path . --script res://tests/run_tests.gd

var passed := 0
var failed := 0
var failures: Array = []


func _initialize() -> void:
	var suites := [
		preload("res://tests/test_rules.gd"),
		preload("res://tests/test_flow.gd"),
		preload("res://tests/test_career.gd"),
		preload("res://tests/test_expansion_a.gd"),
		preload("res://tests/test_expansion_b.gd"),
		preload("res://tests/test_upgrade.gd"),
	]
	for suite in suites:
		var inst = suite.new()
		inst.run(self)
	print("")
	print("==== Idol Star test summary: %d passed, %d failed ====" % [passed, failed])
	for f in failures:
		print("  FAILED: " + f)
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append(label)
		print("  FAIL: " + label)


func approx(a: float, b: float, eps: float, label: String) -> void:
	check(absf(a - b) <= eps, "%s (got %s, expected %s)" % [label, str(a), str(b)])
