extends Node
## Runs all automated tests (tests/test_*.gd) and exits Godot with code 0
## (all passed) or 1 (failures). Start: tools/run-tests.sh [filter]
##
## With a filter only test files whose name contains the text are run, e.g. "treat".

const DIR := "res://tests"


func _ready() -> void:
	# Start only in the next frame so that all autoloads are ready.
	_run.call_deferred()


func _run() -> void:
	var filter: String = Game.opts.get("test", "1")
	if filter == "1":
		filter = ""
	Sfx.enabled = false
	# Races started from the meadow begin at once; the tests of the start sequence switch it on.
	Game.opts["no-intro"] = "1"
	var files: Array[String] = []
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_runner.gd" and f != "test_suite.gd":
			if filter == "" or f.contains(filter):
				files.append(f)
	files.sort()
	var started := Time.get_ticks_msec()
	var total_checks := 0
	var total_tests := 0
	var failed: Array[String] = []
	for f in files:
		var script: GDScript = load("%s/%s" % [DIR, f])
		if script == null:
			failed.append("%s: file cannot be loaded" % f)
			continue
		var suite: TestSuite = script.new()
		add_child(suite)
		var names: Array[String] = []
		for m in suite.get_method_list():
			var n: String = m["name"]
			if n.begins_with("test_") and not names.has(n):
				names.append(n)
		var t0 := Time.get_ticks_msec()
		var before := suite.failures.size()
		for n in names:
			suite.current = "%s.%s" % [f.trim_suffix(".gd"), n]
			var checks_before := suite.checks
			suite.before_each()
			@warning_ignore("redundant_await")
			await suite.call(n)
			suite.after_each()
			if suite.checks == checks_before:
				suite.failures.append("%s: the test did not check anything (aborted?)" % suite.current)
			total_tests += 1
		var bad := suite.failures.size() - before
		print("%s  %-22s %3d tests, %5d checks, %5.1f s" % ["FAILED" if bad > 0 else "ok    ", f.trim_suffix(".gd"), names.size(), suite.checks, (Time.get_ticks_msec() - t0) / 1000.0])
		total_checks += suite.checks
		failed.append_array(suite.failures)
		remove_child(suite)
		suite.free()
	print("")
	for line in failed:
		print("FAILED  ", line)
	print("TESTS: %d tests in %d files, %d checks, %d failed, %.1f s" % [
		total_tests, files.size(), total_checks, failed.size(), (Time.get_ticks_msec() - started) / 1000.0])
	if files.is_empty():
		print("FAILED  no test files found")
	get_tree().quit(1 if not failed.is_empty() or files.is_empty() else 0)
