extends Node
## Fuehrt alle automatischen Tests aus (tests/test_*.gd) und beendet Godot mit Code 0
## (alles bestanden) oder 1 (Fehler). Start: tools/run-tests.sh [Filter]
##
## Mit Filter laufen nur Testdateien, deren Name den Text enthaelt, z. B. "treat".

const DIR := "res://tests"


func _ready() -> void:
	# Erst im naechsten Bild beginnen, damit alle Autoloads fertig sind.
	_run.call_deferred()


func _run() -> void:
	var filter: String = Game.opts.get("test", "1")
	if filter == "1":
		filter = ""
	Sfx.enabled = false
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
			failed.append("%s: Datei laesst sich nicht laden" % f)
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
				suite.failures.append("%s: der Test hat nichts geprueft (abgebrochen?)" % suite.current)
			total_tests += 1
		var bad := suite.failures.size() - before
		print("%s  %-22s %3d Tests, %5d Pruefungen, %5.1f s" % ["FEHLER" if bad > 0 else "ok    ", f.trim_suffix(".gd"), names.size(), suite.checks, (Time.get_ticks_msec() - t0) / 1000.0])
		total_checks += suite.checks
		failed.append_array(suite.failures)
		remove_child(suite)
		suite.free()
	print("")
	for line in failed:
		print("FEHLGESCHLAGEN  ", line)
	print("TESTS: %d Tests in %d Dateien, %d Pruefungen, %d fehlgeschlagen, %.1f s" % [
		total_tests, files.size(), total_checks, failed.size(), (Time.get_ticks_msec() - started) / 1000.0])
	if files.is_empty():
		print("FEHLGESCHLAGEN  keine Testdateien gefunden")
	get_tree().quit(1 if not failed.is_empty() or files.is_empty() else 0)
