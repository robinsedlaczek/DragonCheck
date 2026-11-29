extends TestSuite
## Ringe: Hervorhebung des naechsten Rings (R-11 bis R-13) und Schwierigkeitsgrad "Schwer"
## mit abwechselnd grossen und kleinen Ringen (G-10 bis G-13).

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.opts.erase("ai-offset")
	Game.difficulty = 0
	Game.mode = Game.Mode.SINGLE


func _run_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


# ---------------------------------------------------------------- Schwierigkeitsgrade

func test_three_difficulty_levels() -> void:
	eq(Game.DIFFICULTY_NAMES, ["Einfach", "Normal", "Schwer"], "drei Schwierigkeitsgrade")
	var before := Game.difficulty
	Game.set_difficulty(0)
	ok(not Game.ring_rules() and not Game.varied_rings(), "Einfach: keine Ringregeln, gleiche Ringe")
	Game.set_difficulty(1)
	ok(Game.ring_rules() and not Game.varied_rings(), "Normal: Ringregeln, gleiche Ringe")
	Game.set_difficulty(2)
	ok(Game.ring_rules() and Game.varied_rings(), "Schwer: Ringregeln und wechselnde Ringe")
	eq(int(Save.setting("difficulty", -1)), 2, "Schwer wird gespeichert")
	Game.set_difficulty(9)
	eq(Game.difficulty, 2, "zu grosse Werte werden begrenzt")
	Game.set_difficulty(-3)
	eq(Game.difficulty, 0, "zu kleine Werte werden begrenzt")
	Game.set_difficulty(before)


func test_ring_sizes() -> void:
	for level in 2:
		Game.difficulty = level
		for i in 6:
			near(Game.ring_scale(i), 1.0, 0.0001, "%s: alle Ringe gleich gross" % Game.DIFFICULTY_NAMES[level])
	Game.difficulty = 2
	near(Game.ring_scale(0), 1.25, 0.0001, "Schwer: der Startring ist gross")
	near(Game.ring_scale(1), 0.75, 0.0001, "Schwer: der naechste Ring ist klein")
	near(Game.ring_scale(2), 1.25, 0.0001, "Schwer: dann wieder gross")


func test_hard_rings_alternate_in_the_race() -> void:
	scene = make_race(&"medieval", 2)
	var base := scene.def.gate_radius
	eq(scene.gate_radii.size(), scene.gate_offsets.size(), "jeder Ring hat eine Groesse")
	for i in scene.gate_radii.size():
		var want := base * (1.25 if i % 2 == 0 else 0.75)
		near(scene.gate_radii[i], want, 0.001, "Ring %d: abwechselnd gross und klein" % i)
		near(scene.gates[i].transform.basis.x.length(), want / base, 0.001, "Ring %d: das Tor ist passend skaliert" % i)
		near(scene.gates[i].position.distance_to(scene.path.pos_at(scene.gate_offsets[i])), 0.0, 0.001, "Ring %d steht auf der Strecke" % i)
	for r in scene.racers:
		ok(r.hard, "Schwer enthaelt die Ringregeln")
		eq(r.gate_radii, scene.gate_radii, "die Drachen kennen die Ringgroessen")


func test_easy_and_normal_keep_all_rings_equal() -> void:
	for level in 2:
		scene = make_race(&"medieval", level)
		for i in scene.gate_radii.size():
			near(scene.gate_radii[i], scene.def.gate_radius, 0.001, "%s: Ring %d hat die normale Groesse" % [Game.DIFFICULTY_NAMES[level], i])
		eq(scene.racers[0].hard, level == 1, "%s: Ringregeln %s" % [Game.DIFFICULTY_NAMES[level], "an" if level == 1 else "aus"])
		free_scene(scene)
		scene = null


func test_hard_small_ring_bounces_where_big_ring_passes() -> void:
	# 16 m neben der Mitte: passt durch den grossen Ring (22,75 m), prallt am kleinen (13,25 m) ab.
	Game.opts["ai-offset"] = "16"
	scene = make_race(&"medieval", 2)
	start_race(scene)
	var r := scene.racers[0]
	var bounced_at: Array[int] = []
	var t := 0.0
	while t < 30.0:
		var before := r.bounces
		var gate := scene.next_gate(r.offset - 3.0)
		step_race(scene)
		if r.bounces > before:
			bounced_at.append(gate)
		t += STEP
	ok(bounced_at.size() >= 1, "am kleinen Ring prallt der Drache ab")
	eq(r.penalties, 0, "16 m Versatz kostet keine 100-m-Strafe")
	var only_small := true
	for g in bounced_at:
		if g % 2 == 0:
			only_small = false
	ok(only_small, "abgeprallt wird nur an kleinen Ringen (%s)" % str(bounced_at))


func test_hard_missing_a_small_ring_costs_100_m() -> void:
	# 21 m neben der Mitte: durch den grossen Ring passt es, am kleinen fliegt man vorbei.
	Game.opts["ai-offset"] = "21"
	scene = make_race(&"medieval", 2)
	start_race(scene)
	var r := scene.racers[0]
	var biggest_drop := 0.0
	var t := 0.0
	while t < 30.0 and r.penalties == 0:
		var before := r.progress
		step_race(scene)
		biggest_drop = maxf(biggest_drop, before - r.progress)
		t += STEP
	ok(r.penalties >= 1, "Schwer: am kleinen Ring vorbei gibt es die Strafe")
	between(biggest_drop, 95.0, 135.0, "Schwer: die Strafe setzt etwa 100 m zurueck")


func test_computer_keeps_inside_small_rings() -> void:
	scene = make_race(&"medieval", 2)
	start_race(scene)
	var worst := 0.0
	var t := 0.0
	while t < 40.0:
		step_race(scene)
		t += STEP
		for r in scene.racers:
			# Beim Durchflug durch einen kleinen Ring: Abstand zur Mitte
			for i in scene.gate_offsets.size():
				if i % 2 == 1 and absf(scene.path.delta(r.offset, scene.gate_offsets[i])) < 1.0:
					var off := r.position - scene.path.pos_at(r.offset)
					worst = maxf(worst, off.length())
	ok(worst > 0.0, "die Computerpiloten fliegen durch kleine Ringe")
	ok(worst < scene.def.gate_radius * 0.75 - 1.0, "und bleiben dabei innerhalb des Rings (groesster Abstand %.1f m)" % worst)


# ---------------------------------------------------------------- Naechster Ring

func test_next_gate_index() -> void:
	scene = make_race(&"medieval")
	var n := scene.gate_offsets.size()
	for i in n:
		var g := scene.gate_offsets[i]
		eq(scene.next_gate(g - 5.0), i, "5 m vor Ring %d ist er der naechste" % i)
		eq(scene.next_gate(g + 5.0), (i + 1) % n, "5 m nach Ring %d ist der uebernaechste dran" % i)
	eq(scene.next_gate(scene.path.length - 1.0), 0, "kurz vor der Ziellinie ist der Startring der naechste")
	eq(scene.next_gate(scene.path.length * 3.0 + 10.0), 1, "Streckenmeter ueber mehrere Runden")


func test_highlight_marks_the_next_ring() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	eq(scene.highlights.size(), 1, "im Einzelspiel eine Hervorhebung (nur fuer den Spieler)")
	eq(scene.watched[0], scene.racers[0], "sie gehoert zum Drachen des Spielers")
	var glow := scene.highlights[0]
	ok(glow.get_child_count() >= 2, "Leuchtring und Schleier")
	var r := scene.racers[0]
	var n := scene.gate_offsets.size()
	for i in [1, 2, 5, n - 1, 0]:
		r._place_on_track(scene.gate_offsets[i] - 30.0, Vector2.ZERO)
		scene._update_race()
		eq(scene.highlight_gate[0], i, "30 m vor Ring %d ist er hervorgehoben" % i)
		near(glow.position.distance_to(scene.path.pos_at(scene.gate_offsets[i])), 0.0, 0.001, "die Hervorhebung sitzt am Ring %d" % i)
		ok(glow.visible, "sie ist sichtbar")
	# Durchflug: erst 3 m nach dem Ring springt die Markierung weiter.
	r._place_on_track(scene.gate_offsets[3] + 1.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 3, "direkt im Ring bleibt er noch markiert")
	r._place_on_track(scene.gate_offsets[3] + 6.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 4, "nach dem Durchflug ist der naechste Ring markiert")
	r.finish_time = 80.0
	scene._update_race()
	ok(not glow.visible, "im Ziel verschwindet die Hervorhebung")


func test_highlight_follows_during_a_race() -> void:
	scene = make_race(&"scifi")
	eq(scene.highlights.size(), 1, "auch beim Zuschauen (Computerrennen) gibt es eine Hervorhebung")
	start_race(scene)
	var r := scene.watched[0]
	var changes := 0
	var last := scene.highlight_gate[0]
	var wrong := 0
	var t := 0.0
	while t < 30.0:
		step_race(scene)
		t += STEP
		var g := scene.highlight_gate[0]
		if g != last:
			changes += 1
			last = g
		# Der markierte Ring liegt immer vor dem Drachen (oder er ist hoechstens 3 m hindurch).
		var ahead := scene.path.delta(r.offset, scene.gate_offsets[g])
		# (ein Rechenschritt Verzoegerung ist erlaubt)
		if ahead < -7.0 or ahead > scene.def.gate_spacing + 12.0:
			wrong += 1
	ok(changes >= 10, "die Markierung wandert von Ring zu Ring (%d Wechsel)" % changes)
	eq(wrong, 0, "markiert ist immer der naechste Ring vor dem Drachen")


func test_highlight_per_player_in_split_screen() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.TWO_PLAYER, false)
	eq(scene.highlights.size(), 2, "zu zweit hat jeder Spieler eine eigene Hervorhebung")
	var layers: Array[int] = []
	for i in 2:
		var own := 0
		for c in scene.highlights[i].get_children():
			if c is VisualInstance3D:
				own = (c as VisualInstance3D).layers
		layers.append(own)
	ok(layers[0] != layers[1], "die beiden Hervorhebungen liegen auf verschiedenen Ebenen")
	for i in 2:
		var cam: Camera3D = scene._views[i].get_camera_3d()
		ok(cam != null, "Kamera fuer Spieler %d" % (i + 1))
		if cam != null:
			ok(cam.cull_mask & layers[i] != 0, "Spieler %d sieht die eigene Hervorhebung" % (i + 1))
			ok(cam.cull_mask & layers[1 - i] == 0, "Spieler %d sieht die des anderen nicht" % (i + 1))
			ok(cam.cull_mask & 1 != 0, "Spieler %d sieht die Welt" % (i + 1))
	# Die Spieler koennen an verschiedenen Ringen sein.
	scene.racers[0]._place_on_track(scene.gate_offsets[2] - 20.0, Vector2.ZERO)
	scene.racers[1]._place_on_track(scene.gate_offsets[6] - 20.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 2, "Spieler 1: Ring 2")
	eq(scene.highlight_gate[1], 6, "Spieler 2: Ring 6")


func test_highlight_scales_with_hard_rings() -> void:
	scene = make_race(&"medieval", 2, Game.Mode.SINGLE, false)
	var r := scene.racers[0]
	r._place_on_track(scene.gate_offsets[1] - 20.0, Vector2.ZERO)
	scene._update_race()
	near(scene.highlights[0].transform.basis.x.length(), 0.75, 0.001, "am kleinen Ring ist die Hervorhebung klein")
	r._place_on_track(scene.gate_offsets[2] - 20.0, Vector2.ZERO)
	scene._update_race()
	near(scene.highlights[0].transform.basis.x.length(), 1.25, 0.001, "am grossen Ring ist sie gross")


func test_every_world_has_its_own_highlight_look() -> void:
	var looks := {}
	for t in Tracks.all():
		var world: WorldBase = t.world_script.new()
		var path := TrackPath.new()
		path.build(t.control_points)
		world.path = path
		world.def = t
		add_child(world)
		world.build()
		var glow := world.make_highlight(t.gate_radius)
		ok(glow.get_child_count() >= 2, "'%s': Hervorhebung hat Leuchtring und Schleier" % t.id)
		between(world.highlight_style, 0, 4, "'%s': gueltiger Stil" % t.id)
		ok(maxf(world.highlight_a.r, maxf(world.highlight_a.g, world.highlight_a.b)) > 0.6, "'%s': die Hervorhebung ist hell" % t.id)
		looks["%s/%s/%d" % [str(world.highlight_a), str(world.highlight_b), world.highlight_style]] = true
		glow.free()
		remove_child(world)
		world.free()
	eq(looks.size(), Tracks.all().size(), "jede Strecke hat ein eigenes, zur Welt passendes Aussehen")
