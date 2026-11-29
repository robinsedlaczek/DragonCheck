extends TestSuite
## Messlauf fuer die Bildrate: Auswertung der Bildzeiten, Ampel, Szenenliste, Bericht,
## geteilter Bildschirm mit Computerpiloten, verkleinertes 3D-Bild und ein Mini-Messlauf ohne Bild.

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


## n Bilder mit derselben Dauer.
func frames(count: int, ms: float) -> PackedFloat64Array:
	var list := PackedFloat64Array()
	for i in count:
		list.append(ms)
	return list


# ---------------------------------------------------------------- Kennzahlen

func test_summary_of_even_frames() -> void:
	var s := BenchStats.summarize(frames(600, 1000.0 / 60.0))
	eq(s["frames"], 600, "Anzahl der Bilder")
	near(s["seconds"], 10.0, 0.001, "600 Bilder zu 1/60 s dauern 10 s")
	near(s["avg_fps"], 60.0, 0.01, "Durchschnitt 60 Bilder/s")
	near(s["median_fps"], 60.0, 0.01, "Median 60 Bilder/s")
	near(s["low1_fps"], 60.0, 0.01, "schlechtestes 1 % ebenfalls 60")
	near(s["worst_ms"], 16.667, 0.01, "laengstes Bild")
	eq(s["slow_frames"], 0, "kein Bild ueber 33 ms")


func test_summary_shows_hitches_the_average_hides() -> void:
	# 990 schnelle Bilder (10 ms) und 10 Haenger (100 ms).
	var list := frames(990, 10.0)
	list.append_array(frames(10, 100.0))
	var s := BenchStats.summarize(list)
	near(s["avg_fps"], 1000.0 * 1000.0 / 10900.0, 0.01, "der Durchschnitt bleibt hoch (rund 92)")
	near(s["low1_fps"], 10.0, 0.01, "das schlechteste 1 % sind genau die Haenger: 10 Bilder/s")
	near(s["median_fps"], 100.0, 0.01, "der Median merkt die Haenger nicht")
	near(s["worst_ms"], 100.0, 0.001, "laengstes Bild 100 ms")
	eq(s["slow_frames"], 10, "zehn Bilder ueber 33 ms")
	ok(s["low5_fps"] > s["low1_fps"], "die schlechtesten 5 % sind im Schnitt schneller als das schlechteste 1 %")


func test_summary_does_not_depend_on_order() -> void:
	var a := PackedFloat64Array([5.0, 40.0, 12.0, 8.0, 20.0])
	var b := PackedFloat64Array([40.0, 20.0, 12.0, 8.0, 5.0])
	var sa := BenchStats.summarize(a)
	var sb := BenchStats.summarize(b)
	for key: String in sa:
		near(sa[key], sb[key], 0.0001, "gleiche Kennzahl '%s' bei anderer Reihenfolge" % key)
	eq(a[0], 5.0, "die Messwerte selbst bleiben unveraendert")
	near(sa["low1_fps"], 25.0, 0.001, "bei wenigen Bildern zaehlt das eine langsamste")
	eq(sa["slow_frames"], 1, "ein Bild ueber 33 ms")


func test_summary_of_nothing() -> void:
	var s := BenchStats.summarize(PackedFloat64Array())
	eq(s["frames"], 0, "keine Bilder")
	eq(s["avg_fps"], 0.0, "kein Durchschnitt")
	eq(BenchStats.rate(s, BenchStats.VARIANT_SINGLE), "rot", "ohne Bilder ist das Ziel verfehlt")
	ok(not BenchStats.looks_capped(s), "ohne Bilder keine Begrenzung")


func test_frame_at_exactly_thirty_is_not_slow() -> void:
	var s := BenchStats.summarize(frames(100, 1000.0 / 30.0))
	eq(s["slow_frames"], 0, "genau 1/30 s gilt noch nicht als zu langsam")
	s = BenchStats.summarize(frames(100, 34.0))
	eq(s["slow_frames"], 100, "34 ms sind zu langsam")


# ---------------------------------------------------------------- Ampel

func summary(avg: float, low1: float, slow: int = 0) -> Dictionary:
	return {"frames": 1000, "avg_fps": avg, "median_fps": avg, "low1_fps": low1, "low5_fps": low1, "worst_ms": 1000.0 / low1, "slow_frames": slow, "seconds": 10.0}


func test_rating() -> void:
	var single := BenchStats.VARIANT_SINGLE
	var split := BenchStats.VARIANT_SPLIT
	eq(BenchStats.rate(summary(120.0, 80.0), single), "gruen", "weit ueber dem Ziel")
	eq(BenchStats.rate(summary(60.0, 45.0), single), "gruen", "genau auf dem Ziel")
	eq(BenchStats.rate(summary(59.0, 80.0), single), "gelb", "Durchschnitt knapp unter 60")
	eq(BenchStats.rate(summary(54.0, 80.0), single), "gelb", "Durchschnitt 10 % unter dem Ziel ist noch knapp")
	eq(BenchStats.rate(summary(53.9, 80.0), single), "rot", "Durchschnitt mehr als 10 % unter dem Ziel")
	eq(BenchStats.rate(summary(90.0, 44.0), single), "gelb", "schlechtestes 1 % knapp unter 45")
	eq(BenchStats.rate(summary(90.0, 40.0), single), "rot", "schlechtestes 1 % deutlich unter 45")
	eq(BenchStats.rate(summary(90.0, 70.0, 1), single), "gelb", "ein einzelnes Bild ueber 33 ms: knapp")
	eq(BenchStats.rate(summary(30.0, 29.0), single), "rot", "30 Bilder/s verfehlen das Ziel")


func test_rating_is_milder_for_two_players() -> void:
	eq(BenchStats.low1_target(BenchStats.VARIANT_SINGLE), 45.0, "allein: schlechtestes 1 % mindestens 45")
	eq(BenchStats.low1_target(BenchStats.VARIANT_SPLIT), 40.0, "zu zweit: mindestens 40")
	eq(BenchStats.low1_target(BenchStats.VARIANT_MEADOW), 45.0, "Wiese: mindestens 45")
	eq(BenchStats.rate(summary(70.0, 41.0), BenchStats.VARIANT_SPLIT), "gruen", "41 reicht zu zweit")
	eq(BenchStats.rate(summary(70.0, 41.0), BenchStats.VARIANT_SINGLE), "gelb", "41 ist allein nur knapp")
	eq(BenchStats.rate(summary(70.0, 37.0), BenchStats.VARIANT_SPLIT), "gelb", "37 ist zu zweit knapp")
	eq(BenchStats.rate(summary(70.0, 37.0), BenchStats.VARIANT_SINGLE), "rot", "37 ist allein verfehlt")


func test_cap_detection() -> void:
	ok(BenchStats.looks_capped(summary(30.0, 29.8)), "genau 30,0 mit gleichmaessigen Bildern sieht nach einer Begrenzung aus")
	ok(BenchStats.looks_capped(summary(60.0, 59.5)), "genau 60,0 ebenfalls")
	ok(BenchStats.looks_capped(summary(144.0, 143.0), 144.0), "genau die Hertz-Zahl des Bildschirms")
	ok(BenchStats.looks_capped(summary(72.0, 71.5), 144.0), "genau die halbe Hertz-Zahl")
	ok(not BenchStats.looks_capped(summary(47.0, 40.0)), "47 Bilder/s ist keine runde Grenze")
	ok(not BenchStats.looks_capped(summary(60.0, 41.0)), "60 im Schnitt mit Rucklern ist keine Begrenzung")
	ok(not BenchStats.looks_capped(summary(112.0, 90.0)), "112 Bilder/s ist frei gemessen")


# ---------------------------------------------------------------- Szenenliste

func track_pairs() -> Array:
	var pairs: Array = []
	for t in Tracks.all():
		pairs.append([t.id, t.display_name])
	return pairs


func test_scenarios_cover_every_track_alone_and_split() -> void:
	var list := BenchStats.scenarios(track_pairs())
	eq(list.size(), Tracks.all().size() * 2 + 1, "jede Strecke allein und zu zweit, dazu die Wiese")
	var ids := {}
	var missing := 0
	for sc in list:
		ids[sc["id"]] = true
	eq(ids.size(), list.size(), "jede Szene hat eine eigene Kennung")
	for t in Tracks.all():
		for variant: String in [BenchStats.VARIANT_SINGLE, BenchStats.VARIANT_SPLIT]:
			var found := false
			for sc in list:
				if sc["track"] == String(t.id) and sc["variant"] == variant and sc["name"] == t.display_name:
					found = true
			if not found:
				missing += 1
	eq(missing, 0, "keine Strecke fehlt")
	eq(list[list.size() - 1]["variant"], BenchStats.VARIANT_MEADOW, "die Wiese steht am Ende")


func test_scenario_filter() -> void:
	var list := BenchStats.scenarios(track_pairs())
	eq(BenchStats.filter_scenarios(list, "").size(), list.size(), "ohne Filter alle Szenen")
	var pigeons := BenchStats.filter_scenarios(list, "pigeons")
	eq(pigeons.size(), 2, "Filter 'pigeons': Taubenstadt allein und zu zweit")
	eq(BenchStats.filter_scenarios(list, "wiese").size(), 1, "Filter 'wiese': nur die Wiese")
	eq(BenchStats.filter_scenarios(list, "zweit").size(), Tracks.all().size(), "Filter 'zweit': alle Strecken zu zweit")
	eq(BenchStats.filter_scenarios(list, "gibtsnicht").size(), 0, "unbekannter Filter: nichts")


# ---------------------------------------------------------------- Bericht

func sample_report() -> Dictionary:
	var good := {"id": "medieval-allein", "name": "Burgtal", "variant": "allein", "load_s": 2.25, "rating": "gruen", "disturbed": false, "capped": false}
	good.merge(summary(142.4, 97.0))
	var close := {"id": "medieval-zweit", "name": "Burgtal", "variant": "zu zweit", "load_s": 2.0, "rating": "gelb", "disturbed": false, "capped": false}
	close.merge(summary(58.0, 44.0, 3))
	var bad := {"id": "pigeons-allein", "name": "Taubenstadt", "variant": "allein", "load_s": 3.0, "rating": "rot", "disturbed": false, "capped": true}
	bad.merge(summary(30.0, 29.9))
	var lost := {"id": "wiese", "name": "Drachenwiese", "variant": "wiese", "load_s": 1.0, "rating": "gruen", "disturbed": true, "capped": false}
	lost.merge(summary(200.0, 150.0))
	return {
		"date": "2026-11-29 15:00", "seconds": 30.0, "warmup": 5.0, "aborted": false,
		"env": {"gpu": "NVIDIA RTX 4000 Ada", "cpu": "Testprozessor", "window": "3840 × 2160", "fullscreen": true,
			"screen_hz": 60.0, "vsync": "aus", "power": "Netz", "engine": "4.7.2", "program": "fertige EXE",
			"debug": false, "commit": "abc1234"},
		"runs": [
			{"scale": 1.0, "window": [3840, 2160], "render": [3840, 2160], "results": [good, close, bad, lost]},
			{"scale": 0.5, "window": [3840, 2160], "render": [1920, 1080], "results": [good]},
		],
	}


func test_tally_and_labels() -> void:
	var report := sample_report()
	var count := BenchStats.tally(report["runs"][0]["results"])
	eq(count["gruen"], 1, "eine Szene erreicht das Ziel")
	eq(count["gelb"], 1, "eine knapp")
	eq(count["rot"], 1, "eine verfehlt")
	eq(count["gestoert"], 1, "eine gestoerte zaehlt nicht als gruen")
	var results: Array = report["runs"][0]["results"]
	ok(BenchStats.label(results[0]).contains("Ziel erreicht"), "gruen heisst 'Ziel erreicht'")
	ok(BenchStats.label(results[1]).contains("knapp"), "gelb heisst 'knapp'")
	ok(BenchStats.label(results[2]).contains("verfehlt") and BenchStats.label(results[2]).contains("Begrenzung"), "rot mit Hinweis auf eine Begrenzung")
	ok(BenchStats.label(results[3]).contains("gestört"), "gestoert steht vor der Ampel")


func test_report_text() -> void:
	var text := BenchStats.markdown(sample_report())
	for part: String in ["# Messlauf vom 2026-11-29 15:00", "NVIDIA RTX 4000 Ada", "3840 × 2160", "Netz", "abc1234",
			"3D-Bild in voller Größe: 3840 × 2160", "3D-Bild auf 50 % verkleinert: 1920 × 1080",
			"| Burgtal | allein | 142 | 97 |", "| Burgtal | zu zweit | 58 | 44 |", "| Drachenwiese | mit Menü |",
			"2,3 s", "1 von 4 Szenen erreichen das Ziel, 1 knapp, 1 verfehlt, 1 gestört.", "Lesehilfe"]:
		ok(text.contains(part), "der Bericht enthaelt '%s'" % part)
	ok(not text.contains("142.4"), "Zahlen stehen mit Komma, nicht mit Punkt")
	eq(BenchStats.de(12.345, 1), "12,3", "Komma statt Punkt")
	eq(BenchStats.de(59.6, 0), "60", "ohne Nachkommastellen wird gerundet")
	ok(BenchStats.console_line(sample_report()["runs"][0]["results"][3]).contains("GESTOERT"), "Konsolenzeile nennt die Stoerung")


func test_report_notes() -> void:
	var report := sample_report()
	var hints := "\n".join(BenchStats.notes(report))
	ok(hints.contains("gestört"), "Hinweis auf die gestoerte Messung")
	ok(hints.contains("runden Bildrate"), "Hinweis auf die verdaechtig runde Bildrate")
	ok(not hints.contains("Akku") and not hints.contains("sparsame"), "am Netz mit der Grafikkarte: keine weiteren Hinweise")
	report["env"]["gpu"] = "Intel(R) UHD Graphics"
	report["env"]["power"] = "Akku"
	report["env"]["debug"] = true
	report["env"]["fullscreen"] = false
	report["env"]["vsync"] = "an"
	report["aborted"] = true
	hints = "\n".join(BenchStats.notes(report))
	for part: String in ["sparsame Grafikchip", "Akku", "Entwicklungsversion", "im Fenster", "V-Sync", "abgebrochen"]:
		ok(hints.contains(part), "Hinweis enthaelt '%s'" % part)
	ok(BenchStats.markdown(report).contains("**Hinweise**"), "die Hinweise stehen im Bericht")


func test_power_text() -> void:
	eq(Benchmark.power_text("2"), "Netz", "Status 2: am Netz")
	eq(Benchmark.power_text("1"), "Akku", "Status 1: Akku")
	eq(Benchmark.power_text("4"), "Akku", "Status 4 (Akku niedrig)")
	eq(Benchmark.power_text(""), "Netz (kein Akku)", "kein Akku gefunden")
	eq(Benchmark.power_text("Fehler"), "unbekannt", "unlesbare Antwort")


# ---------------------------------------------------------------- Spiel

func test_split_screen_with_computer_pilots() -> void:
	Game.opts["split"] = "1"
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	eq(scene.human_count(), 0, "kein Mensch fliegt")
	eq(scene.watched.size(), 2, "beide Computerpiloten werden gezeigt")
	eq(scene._views.size(), 2, "geteilter Bildschirm mit zwei Bildern")
	eq(scene.huds.size(), 2, "zwei Anzeigen")
	eq(scene.highlights.size(), 2, "jeder hat seine eigene Ring-Hervorhebung")
	free_scene(scene)
	Game.opts.erase("split")
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	eq(scene.watched.size(), 1, "ohne --split bleibt es bei einem Bild")
	eq(scene._views.size(), 0, "kein geteilter Bildschirm")


func test_render_scale() -> void:
	Game.set_render_scale(0.5)
	near(get_tree().root.scaling_3d_scale, 0.5, 0.001, "das Hauptbild rechnet in halber Groesse")
	Game.opts["split"] = "1"
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, true)
	var wrong := 0
	for svp in scene._views:
		if absf(svp.scaling_3d_scale - 0.5) > 0.001:
			wrong += 1
	eq(wrong, 0, "auch die beiden Bilder im geteilten Bildschirm rechnen in halber Groesse")
	Game.set_render_scale(5.0)
	near(Game.render_scale, 1.0, 0.001, "mehr als volle Groesse gibt es nicht")
	Game.set_render_scale(0.0)
	near(Game.render_scale, 0.25, 0.001, "kleiner als ein Viertel auch nicht")
	Game.set_render_scale(1.0)
	near(get_tree().root.scaling_3d_scale, 1.0, 0.001, "zurueck auf volle Groesse")


func test_options() -> void:
	var bench := Benchmark.new()
	bench.configure({"bench": "1"})
	eq(bench.filter, "", "--bench ohne Wert: alle Szenen")
	near(bench.seconds, 30.0, 0.001, "Standard: 30 s messen")
	near(bench.warmup, 5.0, 0.001, "Standard: 5 s aufwaermen")
	eq(bench.scales.size(), 2, "Standard: volle und halbe Groesse")
	ok(bench.fullscreen, "Standard: Vollbild")
	bench.configure({"bench": "pigeons", "bench-quick": "1", "bench-scale": "0.75", "windowed": "1", "bench-out": "user://x"})
	eq(bench.filter, "pigeons", "Filter")
	near(bench.seconds, 10.0, 0.001, "Kurzlauf: 10 s")
	near(bench.warmup, 3.0, 0.001, "Kurzlauf: 3 s aufwaermen")
	eq(bench.scales.size(), 1, "eine Groesse gewaehlt")
	near(bench.scales[0], 0.75, 0.001, "Groesse 75 %")
	ok(not bench.fullscreen, "--windowed: Fenster")
	eq(bench.out_dir, "user://x", "Ausgabeordner")
	bench.configure({"bench": "1", "bench-seconds": "4", "bench-warmup": "1"})
	near(bench.seconds, 4.0, 0.001, "eigene Messdauer")
	near(bench.warmup, 1.0, 0.001, "eigene Aufwaermzeit")
	bench.free()


## Ein ganzer Messlauf im Kleinen (ohne Bild): eine Strecke allein und zu zweit, zwei Groessen.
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
	eq(report["runs"].size(), 2, "zwei Durchgaenge: volle und halbe Groesse")
	var bad := 0
	for run: Dictionary in report["runs"]:
		if run["results"].size() != 2:
			bad += 1
		for r: Dictionary in run["results"]:
			if int(r["frames"]) < 2 or float(r["avg_fps"]) <= 0.0 or float(r["load_s"]) <= 0.0 or not r.has("rating"):
				bad += 1
	eq(bad, 0, "jede Szene liefert Bilder, eine Bildrate, eine Ladezeit und eine Ampel")
	near(report["runs"][1]["scale"], 0.5, 0.001, "der zweite Durchgang rechnet in halber Groesse")
	ok(not report["aborted"], "der Lauf wurde nicht abgebrochen")
	ok(report["env"].has("gpu") and report["env"].has("power") and report["env"].has("commit"), "die Umgebung ist festgehalten")
	eq(bench.files.size(), 2, "ein lesbarer Bericht und eine Datei mit allen Zahlen")
	var missing := 0
	for path in bench.files:
		if not FileAccess.file_exists(path):
			missing += 1
		else:
			DirAccess.remove_absolute(path)
	eq(missing, 0, "beide Dateien wurden geschrieben")
	# Der Messlauf raeumt hinter sich auf.
	eq(Game.difficulty, 2, "die Schwierigkeit ist wieder wie vorher")
	near(Game.render_scale, 1.0, 0.001, "das 3D-Bild hat wieder volle Groesse")
	ok(not Game.opts.has("split") and not Game.opts.has("autopilot"), "die Testoptionen sind wieder entfernt")
	eq(Sfx.enabled, saved_sound, "der Ton ist wieder wie vorher")
	remove_child(bench)
	bench.free()
