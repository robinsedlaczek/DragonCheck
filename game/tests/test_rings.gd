extends TestSuite
## Tests that let a dragon fly straight ahead for seconds use a track with open sky ahead of
## the start - on Burg Drachenfels the castle stands there since version 1.20.
## Rings: highlight of the next ring (R-11 to R-13) and difficulty level "Schwer"
## with alternating big and small rings (G-10 to G-13).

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


# ---------------------------------------------------------------- Difficulty levels

func test_three_difficulty_levels() -> void:
	eq(Game.DIFFICULTY_NAMES, ["Einfach", "Normal", "Schwer"], "three difficulty levels")
	var before := Game.difficulty
	Game.set_difficulty(0)
	ok(not Game.ring_rules() and not Game.varied_rings(), "Einfach: no ring rules, equal rings")
	Game.set_difficulty(1)
	ok(Game.ring_rules() and not Game.varied_rings(), "Normal: ring rules, equal rings")
	Game.set_difficulty(2)
	ok(Game.ring_rules() and Game.varied_rings(), "Schwer: ring rules and alternating rings")
	eq(int(Save.setting("difficulty", -1)), 2, "Schwer is saved")
	Game.set_difficulty(9)
	eq(Game.difficulty, 2, "values that are too large are clamped")
	Game.set_difficulty(-3)
	eq(Game.difficulty, 0, "values that are too small are clamped")
	Game.set_difficulty(before)


func test_ring_sizes() -> void:
	for level in 2:
		Game.difficulty = level
		for i in 6:
			near(Game.ring_scale(i), 1.0, 0.0001, "%s: all rings the same size" % Game.DIFFICULTY_NAMES[level])
	Game.difficulty = 2
	near(Game.ring_scale(0), 1.25, 0.0001, "Schwer: the start ring is big")
	near(Game.ring_scale(1), 0.75, 0.0001, "Schwer: the next ring is small")
	near(Game.ring_scale(2), 1.25, 0.0001, "Schwer: then big again")


func test_hard_rings_alternate_in_the_race() -> void:
	scene = make_race(&"silvester", 2)
	var base := scene.def.gate_radius
	eq(scene.gate_radii.size(), scene.gate_offsets.size(), "every ring has a size")
	for i in scene.gate_radii.size():
		var want := base * (1.25 if i % 2 == 0 else 0.75)
		near(scene.gate_radii[i], want, 0.001, "ring %d: alternating big and small" % i)
		near(scene.gates[i].transform.basis.x.length(), want / base, 0.001, "ring %d: the gate is scaled to match" % i)
		near(scene.gates[i].position.distance_to(scene.path.pos_at(scene.gate_offsets[i])), 0.0, 0.001, "ring %d is on the track" % i)
	for r in scene.racers:
		ok(r.hard, "Schwer includes the ring rules")
		eq(r.gate_radii, scene.gate_radii, "the dragons know the ring sizes")


func test_easy_and_normal_keep_all_rings_equal() -> void:
	for level in 2:
		scene = make_race(&"silvester", level)
		for i in scene.gate_radii.size():
			near(scene.gate_radii[i], scene.def.gate_radius, 0.001, "%s: ring %d has the normal size" % [Game.DIFFICULTY_NAMES[level], i])
		eq(scene.racers[0].hard, level == 1, "%s: ring rules %s" % [Game.DIFFICULTY_NAMES[level], "on" if level == 1 else "off"])
		free_scene(scene)
		scene = null


func test_hard_small_ring_bounces_where_big_ring_passes() -> void:
	# 16 m off the centre: fits through the big ring (22.75 m), bounces off the small one (13.25 m).
	Game.opts["ai-offset"] = "16"
	scene = make_race(&"silvester", 2)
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
	ok(bounced_at.size() >= 1, "the dragon bounces off the small ring")
	eq(r.penalties, 0, "a 16 m offset does not cost a 100 m penalty")
	var only_small := true
	for g in bounced_at:
		if g % 2 == 0:
			only_small = false
	ok(only_small, "bouncing off happens only at small rings (%s)" % str(bounced_at))


func test_hard_missing_a_small_ring_costs_100_m() -> void:
	# 21 m off the centre: it fits through the big ring, but flies past the small one.
	Game.opts["ai-offset"] = "21"
	scene = make_race(&"silvester", 2)
	start_race(scene)
	var r := scene.racers[0]
	var biggest_drop := 0.0
	var t := 0.0
	while t < 30.0 and r.penalties == 0:
		var before := r.progress
		step_race(scene)
		biggest_drop = maxf(biggest_drop, before - r.progress)
		t += STEP
	ok(r.penalties >= 1, "Schwer: flying past the small ring gives the penalty")
	between(biggest_drop, 95.0, 135.0, "Schwer: the penalty sets back about 100 m")


func test_computer_keeps_inside_small_rings() -> void:
	scene = make_race(&"silvester", 2)
	start_race(scene)
	var worst := 0.0
	var t := 0.0
	while t < 40.0:
		step_race(scene)
		t += STEP
		for r in scene.racers:
			# When flying through a small ring: distance to the centre
			for i in scene.gate_offsets.size():
				if i % 2 == 1 and absf(scene.path.delta(r.offset, scene.gate_offsets[i])) < 1.0:
					var off := r.position - scene.path.pos_at(r.offset)
					worst = maxf(worst, off.length())
	ok(worst > 0.0, "the AI pilots fly through small rings")
	ok(worst < scene.def.gate_radius * 0.75 - 1.0, "and stay inside the ring while doing so (largest distance %.1f m)" % worst)


# ---------------------------------------------------------------- Next ring

func test_next_gate_index() -> void:
	scene = make_race(&"silvester")
	var n := scene.gate_offsets.size()
	for i in n:
		var g := scene.gate_offsets[i]
		eq(scene.next_gate(g - 5.0), i, "5 m before ring %d it is the next one" % i)
		eq(scene.next_gate(g + 5.0), (i + 1) % n, "5 m after ring %d the following ring is next" % i)
	eq(scene.next_gate(scene.path.length - 1.0), 0, "just before the finish line the start ring is the next one")
	eq(scene.next_gate(scene.path.length * 3.0 + 10.0), 1, "track metres across several laps")


func test_highlight_marks_the_next_ring() -> void:
	scene = make_race(&"silvester", 0, Game.Mode.SINGLE, false)
	eq(scene.highlights.size(), 1, "in single player one highlight (only for the player)")
	eq(scene.watched[0], scene.racers[0], "it belongs to the player's dragon")
	var glow := scene.highlights[0]
	ok(glow.get_child_count() >= 2, "glow ring and veil")
	var r := scene.racers[0]
	var n := scene.gate_offsets.size()
	for i in [1, 2, 5, n - 1, 0]:
		r._place_on_track(scene.gate_offsets[i] - 30.0, Vector2.ZERO)
		scene._update_race()
		eq(scene.highlight_gate[0], i, "30 m before ring %d it is highlighted" % i)
		near(glow.position.distance_to(scene.path.pos_at(scene.gate_offsets[i])), 0.0, 0.001, "the highlight sits at ring %d" % i)
		ok(glow.visible, "it is visible")
	# Fly-through: the marker only jumps ahead 3 m after the ring.
	r._place_on_track(scene.gate_offsets[3] + 1.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 3, "right inside the ring it is still marked")
	r._place_on_track(scene.gate_offsets[3] + 6.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 4, "after flying through, the next ring is marked")
	r.finish_time = 80.0
	scene._update_race()
	ok(not glow.visible, "at the finish the highlight disappears")


func test_highlight_follows_during_a_race() -> void:
	scene = make_race(&"scifi")
	eq(scene.highlights.size(), 1, "when spectating (AI race) there is a highlight too")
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
		# The marked ring is always ahead of the dragon (or the dragon is at most 3 m through it).
		var ahead := scene.path.delta(r.offset, scene.gate_offsets[g])
		# (a delay of one simulation step is allowed)
		if ahead < -7.0 or ahead > scene.def.gate_spacing + 12.0:
			wrong += 1
	ok(changes >= 10, "the marker moves from ring to ring (%d changes)" % changes)
	eq(wrong, 0, "the marked ring is always the next ring ahead of the dragon")


func test_highlight_per_player_in_split_screen() -> void:
	scene = make_race(&"silvester", 0, Game.Mode.TWO_PLAYER, false)
	eq(scene.highlights.size(), 2, "with two players each player has their own highlight")
	var layers: Array[int] = []
	for i in 2:
		var own := 0
		for c in scene.highlights[i].get_children():
			if c is VisualInstance3D:
				own = (c as VisualInstance3D).layers
		layers.append(own)
	ok(layers[0] != layers[1], "the two highlights are on different layers")
	for i in 2:
		var cam: Camera3D = scene._views[i].get_camera_3d()
		ok(cam != null, "camera for player %d" % (i + 1))
		if cam != null:
			ok(cam.cull_mask & layers[i] != 0, "player %d sees their own highlight" % (i + 1))
			ok(cam.cull_mask & layers[1 - i] == 0, "player %d does not see the other's" % (i + 1))
			ok(cam.cull_mask & 1 != 0, "player %d sees the world" % (i + 1))
	# The players can be at different rings.
	scene.racers[0]._place_on_track(scene.gate_offsets[2] - 20.0, Vector2.ZERO)
	scene.racers[1]._place_on_track(scene.gate_offsets[6] - 20.0, Vector2.ZERO)
	scene._update_race()
	eq(scene.highlight_gate[0], 2, "player 1: ring 2")
	eq(scene.highlight_gate[1], 6, "player 2: ring 6")


func test_highlight_scales_with_hard_rings() -> void:
	scene = make_race(&"silvester", 2, Game.Mode.SINGLE, false)
	var r := scene.racers[0]
	r._place_on_track(scene.gate_offsets[1] - 20.0, Vector2.ZERO)
	scene._update_race()
	near(scene.highlights[0].transform.basis.x.length(), 0.75, 0.001, "at the small ring the highlight is small")
	r._place_on_track(scene.gate_offsets[2] - 20.0, Vector2.ZERO)
	scene._update_race()
	near(scene.highlights[0].transform.basis.x.length(), 1.25, 0.001, "at the big ring it is big")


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
		ok(glow.get_child_count() >= 2, "'%s': highlight has glow ring and veil" % t.id)
		between(world.highlight_style, 0, 4, "'%s': valid style" % t.id)
		ok(maxf(world.highlight_a.r, maxf(world.highlight_a.g, world.highlight_a.b)) > 0.6, "'%s': the highlight is bright" % t.id)
		looks["%s/%s/%d" % [str(world.highlight_a), str(world.highlight_b), world.highlight_style]] = true
		glow.free()
		remove_child(world)
		world.free()
	eq(looks.size(), Tracks.all().size(), "every track has its own look that matches its world")
