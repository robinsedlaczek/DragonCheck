extends TestSuite
## Frame-rate benchmark: evaluation of frame times, rating, scene list, report, split screen with
## AI pilots, scaled-down 3D image and a miniature headless benchmark run.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.close_current()
	Game.opts.erase("split")
	Game.opts.erase("autopilot")
	Game.opts.erase("meadow-seed")
	Game.set_render_scale(1.0)
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Players.assign(1)


## count frames of the same duration.
func frames(count: int, ms: float) -> PackedFloat64Array:
	var list := PackedFloat64Array()
	for i in count:
		list.append(ms)
	return list


# ---------------------------------------------------------------- key figures

func test_summary_of_even_frames() -> void:
	var s := BenchStats.summarize(frames(600, 1000.0 / 60.0))
	eq(s["frames"], 600, "number of frames")
	near(s["seconds"], 10.0, 0.001, "600 frames of 1/60 s take 10 s")
	near(s["avg_fps"], 60.0, 0.01, "average 60 fps")
	near(s["median_fps"], 60.0, 0.01, "median 60 fps")
	near(s["low1_fps"], 60.0, 0.01, "1% low is 60 as well")
	near(s["worst_ms"], 16.667, 0.01, "longest frame")
	eq(s["slow_frames"], 0, "no frame over 33 ms")


func test_summary_shows_hitches_the_average_hides() -> void:
	# 990 fast frames (10 ms) and 10 hitches (100 ms).
	var list := frames(990, 10.0)
	list.append_array(frames(10, 100.0))
	var s := BenchStats.summarize(list)
	near(s["avg_fps"], 1000.0 * 1000.0 / 10900.0, 0.01, "the average stays high (about 92)")
	near(s["low1_fps"], 10.0, 0.01, "the slowest 1 % are exactly the hitches: 10 fps")
	near(s["median_fps"], 100.0, 0.01, "the median does not notice the hitches")
	near(s["worst_ms"], 100.0, 0.001, "longest frame 100 ms")
	eq(s["slow_frames"], 10, "ten frames over 33 ms")
	ok(s["low5_fps"] > s["low1_fps"], "the slowest 5 % are on average faster than the slowest 1 %")


func test_summary_does_not_depend_on_order() -> void:
	var a := PackedFloat64Array([5.0, 40.0, 12.0, 8.0, 20.0])
	var b := PackedFloat64Array([40.0, 20.0, 12.0, 8.0, 5.0])
	var sa := BenchStats.summarize(a)
	var sb := BenchStats.summarize(b)
	for key: String in sa:
		near(sa[key], sb[key], 0.0001, "same key figure '%s' for a different order" % key)
	eq(a[0], 5.0, "the measured values themselves stay unchanged")
	near(sa["low1_fps"], 25.0, 0.001, "with few frames the single slowest one counts")
	eq(sa["slow_frames"], 1, "one frame over 33 ms")


func test_summary_of_nothing() -> void:
	var s := BenchStats.summarize(PackedFloat64Array())
	eq(s["frames"], 0, "no frames")
	eq(s["avg_fps"], 0.0, "no average")
	eq(BenchStats.rate(s, BenchStats.VARIANT_SINGLE), "red", "without frames the target is missed")
	ok(not BenchStats.looks_capped(s), "without frames there is no cap")


func test_frame_at_exactly_thirty_is_not_slow() -> void:
	var s := BenchStats.summarize(frames(100, 1000.0 / 30.0))
	eq(s["slow_frames"], 0, "exactly 1/30 s does not count as too slow yet")
	s = BenchStats.summarize(frames(100, 34.0))
	eq(s["slow_frames"], 100, "34 ms is too slow")


# ---------------------------------------------------------------- rating

func summary(avg: float, low1: float, slow: int = 0) -> Dictionary:
	return {"frames": 1000, "avg_fps": avg, "median_fps": avg, "low1_fps": low1, "low5_fps": low1, "worst_ms": 1000.0 / low1, "slow_frames": slow, "seconds": 10.0}


func test_rating() -> void:
	var single := BenchStats.VARIANT_SINGLE
	eq(BenchStats.rate(summary(120.0, 80.0), single), "green", "far above the target")
	eq(BenchStats.rate(summary(60.0, 45.0), single), "green", "exactly on target")
	eq(BenchStats.rate(summary(59.0, 80.0), single), "yellow", "average just below 60")
	eq(BenchStats.rate(summary(54.0, 80.0), single), "yellow", "average 10 % below the target is still close")
	eq(BenchStats.rate(summary(53.9, 80.0), single), "red", "average more than 10 % below the target")
	eq(BenchStats.rate(summary(90.0, 44.0), single), "yellow", "1% low just below 45")
	eq(BenchStats.rate(summary(90.0, 40.0), single), "red", "1% low clearly below 45")
	eq(BenchStats.rate(summary(90.0, 70.0, 1), single), "yellow", "a single frame over 33 ms: close")
	eq(BenchStats.rate(summary(30.0, 29.0), single), "red", "30 fps misses the target")


func test_rating_is_milder_for_two_players() -> void:
	eq(BenchStats.low1_target(BenchStats.VARIANT_SINGLE), 45.0, "single player: 1% low at least 45")
	eq(BenchStats.low1_target(BenchStats.VARIANT_SPLIT), 40.0, "split screen: at least 40")
	eq(BenchStats.low1_target(BenchStats.VARIANT_MEADOW), 45.0, "meadow: at least 45")
	eq(BenchStats.rate(summary(70.0, 41.0), BenchStats.VARIANT_SPLIT), "green", "41 is enough in split screen")
	eq(BenchStats.rate(summary(70.0, 41.0), BenchStats.VARIANT_SINGLE), "yellow", "41 is only close for a single player")
	eq(BenchStats.rate(summary(70.0, 37.0), BenchStats.VARIANT_SPLIT), "yellow", "37 is close in split screen")
	eq(BenchStats.rate(summary(70.0, 37.0), BenchStats.VARIANT_SINGLE), "red", "37 is missed for a single player")


func test_cap_detection() -> void:
	ok(BenchStats.looks_capped(summary(30.0, 29.8)), "exactly 30.0 with even frames looks like a cap")
	ok(BenchStats.looks_capped(summary(60.0, 59.5)), "exactly 60.0 as well")
	ok(BenchStats.looks_capped(summary(144.0, 143.0), 144.0), "exactly the screen's refresh rate")
	ok(BenchStats.looks_capped(summary(72.0, 71.5), 144.0), "exactly half the refresh rate")
	ok(not BenchStats.looks_capped(summary(47.0, 40.0)), "47 fps is not a round limit")
	ok(not BenchStats.looks_capped(summary(60.0, 41.0)), "60 on average with stutter is not a cap")
	ok(not BenchStats.looks_capped(summary(112.0, 90.0)), "112 fps is measured freely")


# ---------------------------------------------------------------- scene list

func track_pairs() -> Array:
	var pairs: Array = []
	for t in Tracks.all():
		pairs.append([t.id, t.display_name])
	return pairs


func test_scenarios_cover_every_track_alone_and_split() -> void:
	var list := BenchStats.scenarios(track_pairs())
	eq(list.size(), Tracks.all().size() * 2 + 1, "every track alone and in split screen, plus the meadow")
	var ids := {}
	var missing := 0
	for sc in list:
		ids[sc["id"]] = true
	eq(ids.size(), list.size(), "every scene has its own id")
	for t in Tracks.all():
		for variant: String in [BenchStats.VARIANT_SINGLE, BenchStats.VARIANT_SPLIT]:
			var found := false
			for sc in list:
				if sc["track"] == String(t.id) and sc["variant"] == variant and sc["name"] == t.display_name:
					found = true
			if not found:
				missing += 1
	eq(missing, 0, "no track is missing")
	eq(list[list.size() - 1]["variant"], BenchStats.VARIANT_MEADOW, "the meadow comes last")


func test_scenario_filter() -> void:
	var list := BenchStats.scenarios(track_pairs())
	eq(BenchStats.filter_scenarios(list, "").size(), list.size(), "no filter: all scenes")
	var pigeons := BenchStats.filter_scenarios(list, "pigeons")
	eq(pigeons.size(), 2, "filter 'pigeons': Taubenstadt alone and in split screen")
	eq(BenchStats.filter_scenarios(list, "meadow").size(), 1, "filter 'meadow': only the meadow")
	eq(BenchStats.filter_scenarios(list, "split").size(), Tracks.all().size(), "filter 'split': every track in split screen")
	eq(BenchStats.filter_scenarios(list, "single").size(), Tracks.all().size(), "filter 'single': every track alone")
	eq(BenchStats.filter_scenarios(list, "doesnotexist").size(), 0, "unknown filter: nothing")


# ---------------------------------------------------------------- report

func sample_report() -> Dictionary:
	var good := {"id": "medieval-single", "name": "Burgtal", "variant": "single", "load_s": 2.25, "rating": "green", "disturbed": false, "capped": false}
	good.merge(summary(142.4, 97.0))
	var close := {"id": "medieval-split", "name": "Burgtal", "variant": "split", "load_s": 2.0, "rating": "yellow", "disturbed": false, "capped": false}
	close.merge(summary(58.0, 44.0, 3))
	var bad := {"id": "pigeons-single", "name": "Taubenstadt", "variant": "single", "load_s": 3.0, "rating": "red", "disturbed": false, "capped": true}
	bad.merge(summary(30.0, 29.9))
	var lost := {"id": "meadow", "name": "Drachenwiese", "variant": "meadow", "load_s": 1.0, "rating": "green", "disturbed": true, "capped": false}
	lost.merge(summary(200.0, 150.0))
	return {
		"date": "2026-11-29 15:00", "seconds": 30.0, "warmup": 5.0, "aborted": false,
		"env": {"gpu": "NVIDIA RTX 4000 Ada", "cpu": "Test CPU", "window": "3840 × 2160", "fullscreen": true,
			"screen_hz": 60.0, "vsync": "off", "power": "mains", "engine": "4.7.2", "program": "exported EXE",
			"debug": false, "commit": "abc1234"},
		"runs": [
			{"scale": 1.0, "window": [3840, 2160], "render": [3840, 2160], "results": [good, close, bad, lost]},
			{"scale": 0.5, "window": [3840, 2160], "render": [1920, 1080], "results": [good]},
		],
	}


func test_tally_and_labels() -> void:
	var report := sample_report()
	var count := BenchStats.tally(report["runs"][0]["results"])
	eq(count["green"], 1, "one scene meets the target")
	eq(count["yellow"], 1, "one is close")
	eq(count["red"], 1, "one misses it")
	eq(count["disturbed"], 1, "a disturbed one does not count as green")
	var results: Array = report["runs"][0]["results"]
	ok(BenchStats.label(results[0]).contains("target met"), "green reads 'target met'")
	ok(BenchStats.label(results[1]).contains("close"), "yellow reads 'close'")
	ok(BenchStats.label(results[2]).contains("missed") and BenchStats.label(results[2]).contains("capped?"), "red with a hint at a cap")
	ok(BenchStats.label(results[3]).contains("disturbed"), "disturbed takes precedence over the rating")


func test_report_text() -> void:
	var text := BenchStats.markdown(sample_report())
	for part: String in ["# Benchmark run of 2026-11-29 15:00", "NVIDIA RTX 4000 Ada", "3840 × 2160", "mains", "abc1234",
			"Target: 60 fps on average, 1% low not below 45 (split screen 40), no frame slower than 1/30 s.",
			"Per scene 5 s warm-up and 30 s measuring",
			"3D image at full size: 3840 × 2160", "3D image scaled down to 50 %: 1920 × 1080",
			"| Burgtal | single player | 142 | 97 |", "| Burgtal | split screen | 58 | 44 |", "| Drachenwiese | with menu |",
			"2.3 s", "1 of 4 scenes meet the target, 1 close, 1 missed, 1 disturbed.", "How to read this"]:
		ok(text.contains(part), "the report contains '%s'" % part)
	eq(BenchStats.num(12.345, 1), "12.3", "one decimal place")
	eq(BenchStats.num(59.6, 0), "60", "without decimals the value is rounded")
	ok(BenchStats.console_line(sample_report()["runs"][0]["results"][3]).contains("DISTURBED"), "the console line names the disturbance")


func test_report_notes() -> void:
	var report := sample_report()
	var hints := "\n".join(BenchStats.notes(report))
	ok(hints.contains("disturbed"), "note about the disturbed measurement")
	ok(hints.contains("round frame rate"), "note about the suspiciously round frame rate")
	ok(not hints.contains("battery") and not hints.contains("power-saving"), "on mains with the graphics card: no further notes")
	report["env"]["gpu"] = "Intel(R) UHD Graphics"
	report["env"]["power"] = "battery"
	report["env"]["debug"] = true
	report["env"]["fullscreen"] = false
	report["env"]["vsync"] = "on"
	report["aborted"] = true
	hints = "\n".join(BenchStats.notes(report))
	for part: String in ["power-saving GPU", "battery", "development build", "in a window", "V-Sync", "aborted"]:
		ok(hints.contains(part), "the notes contain '%s'" % part)
	ok(BenchStats.markdown(report).contains("**Notes**"), "the notes are part of the report")


func test_power_text() -> void:
	eq(Benchmark.power_text("2"), "mains", "status 2: mains power")
	eq(Benchmark.power_text("1"), "battery", "status 1: battery")
	eq(Benchmark.power_text("4"), "battery", "status 4 (battery low)")
	eq(Benchmark.power_text(""), "mains (no battery)", "no battery found")
	eq(Benchmark.power_text("error"), "unknown", "unreadable answer")


# ---------------------------------------------------------------- game

func test_split_screen_with_computer_pilots() -> void:
	Game.opts["split"] = "1"
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	eq(scene.human_count(), 0, "no human flies")
	eq(scene.watched.size(), 2, "both AI pilots are shown")
	eq(scene._views.size(), 2, "split screen with two views")
	eq(scene.huds.size(), 2, "two HUDs")
	eq(scene.highlights.size(), 2, "each has its own ring highlight")
	free_scene(scene)
	Game.opts.erase("split")
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	eq(scene.watched.size(), 1, "without --split there is only one view")
	eq(scene._views.size(), 0, "no split screen")


func test_render_scale() -> void:
	Game.set_render_scale(0.5)
	near(get_tree().root.scaling_3d_scale, 0.5, 0.001, "the main view renders at half size")
	Game.opts["split"] = "1"
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	var wrong := 0
	for svp in scene._views:
		if absf(svp.scaling_3d_scale - 0.5) > 0.001:
			wrong += 1
	eq(wrong, 0, "both split-screen views render at half size too")
	Game.set_render_scale(5.0)
	near(Game.render_scale, 1.0, 0.001, "there is nothing above full size")
	Game.set_render_scale(0.0)
	near(Game.render_scale, 0.25, 0.001, "and nothing below a quarter")
	Game.set_render_scale(1.0)
	near(get_tree().root.scaling_3d_scale, 1.0, 0.001, "back to full size")


func test_options() -> void:
	var bench := Benchmark.new()
	bench.configure({"bench": "1"})
	eq(bench.filter, "", "--bench without a value: all scenes")
	near(bench.seconds, 30.0, 0.001, "default: measure 30 s")
	near(bench.warmup, 5.0, 0.001, "default: warm up 5 s")
	eq(bench.scales.size(), 2, "default: full and half size")
	ok(bench.fullscreen, "default: fullscreen")
	bench.configure({"bench": "pigeons", "bench-quick": "1", "bench-scale": "0.75", "windowed": "1", "bench-out": "user://x"})
	eq(bench.filter, "pigeons", "filter")
	near(bench.seconds, 10.0, 0.001, "short run: 10 s")
	near(bench.warmup, 3.0, 0.001, "short run: warm up 3 s")
	eq(bench.scales.size(), 1, "one size chosen")
	near(bench.scales[0], 0.75, 0.001, "size 75 %")
	ok(not bench.fullscreen, "--windowed: window")
	eq(bench.out_dir, "user://x", "output folder")
	bench.configure({"bench": "1", "bench-seconds": "4", "bench-warmup": "1"})
	near(bench.seconds, 4.0, 0.001, "custom measuring time")
	near(bench.warmup, 1.0, 0.001, "custom warm-up time")
	bench.free()


## A whole benchmark run in miniature (headless): one track alone and in split screen, two sizes.
func test_mini_run_writes_report() -> void:
	var saved_sound := Sfx.enabled
	Game.difficulty = 2
	var bench := Benchmark.new()
	add_child(bench)
	bench.filter = "scifi"
	bench.seconds = 0.15
	bench.warmup = 0.02
	bench.wait_for_start = false
	bench.quit_when_done = false
	bench.show_progress = false
	bench.out_dir = "user://bench_test"
	var report: Dictionary = await bench.run()
	eq(report["runs"].size(), 2, "two passes: full and half size")
	var bad := 0
	for run: Dictionary in report["runs"]:
		if run["results"].size() != 2:
			bad += 1
		for r: Dictionary in run["results"]:
			if int(r["frames"]) < 2 or float(r["avg_fps"]) <= 0.0 or float(r["load_s"]) <= 0.0 or not r.has("rating"):
				bad += 1
	eq(bad, 0, "every scene delivers frames, a frame rate, a load time and a rating")
	near(report["runs"][1]["scale"], 0.5, 0.001, "the second pass renders at half size")
	ok(not report["aborted"], "the run was not aborted")
	ok(report["env"].has("gpu") and report["env"].has("power") and report["env"].has("commit"), "the environment is recorded")
	eq(bench.files.size(), 2, "a readable report and a file with all numbers")
	var missing := 0
	var wrong_name := 0
	for path in bench.files:
		if not path.get_file().begins_with("benchmark-"):
			wrong_name += 1
		if not FileAccess.file_exists(path):
			missing += 1
		else:
			DirAccess.remove_absolute(path)
	eq(missing, 0, "both files were written")
	eq(wrong_name, 0, "the files are named benchmark-<date>-<time>")
	# The benchmark cleans up after itself.
	eq(Game.difficulty, 2, "the difficulty is as before")
	near(Game.render_scale, 1.0, 0.001, "the 3D image is back at full size")
	ok(not Game.opts.has("split") and not Game.opts.has("autopilot"), "the test options are removed again")
	eq(Sfx.enabled, saved_sound, "the sound is as before")
	remove_child(bench)
	bench.free()
