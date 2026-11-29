extends TestSuite
## Drachenwiese: Aufbau, Wegfindung und das selbststaendige Leben der Drachen im Zeitraffer.

var world: MeadowWorld


func after_each() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null
	Game.opts.erase("meadow-seed")
	Game.opts.erase("meadow-plan")
	Game.opts.erase("monster")


func _build(seed_value: int) -> void:
	Game.opts["meadow-seed"] = str(seed_value)
	seed(seed_value)
	world = MeadowWorld.new()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(world)
	world.build()


## Rechnet die Wiese um dt weiter.
func _step(dt: float = 0.1) -> void:
	for d in world.dragons:
		d._process(dt)
	world.ball._process(dt)
	world.birds._process(dt)
	for f in world.fish:
		f._process(dt)
	for extra in world.get_children():
		if extra.has_method("step_for_test"):
			extra.step_for_test(dt)


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_world_layout() -> void:
	_build(1)
	ok(world.dragons.size() >= 2, "beide Drachen sind auf der Wiese")
	for kind: int in [Station.Kind.FEED, Station.Kind.DRINK, Station.Kind.REST, Station.Kind.STABLE, Station.Kind.ROOF]:
		ok(world.station_of(kind) != null, "Station %d vorhanden" % kind)
	ok(world.ball != null and world.birds != null, "Ball und Vogelschwarm vorhanden")
	ok(world.fish.size() >= 6, "Fische im Teich")
	ok(world.height_at(MeadowWorld.POND.x, MeadowWorld.POND.z) < -1.5, "der Teich ist eine Mulde")
	near(world.ground_at(MeadowWorld.STABLE.x, MeadowWorld.STABLE.z), 0.3, 0.001, "im Stall steht man auf dem Heuboden")
	near(world.roof_point(0.0).y, MeadowWorld.ROOF_Y, 0.001, "der Dachfirst liegt in Firsthoehe")
	ok(world.stable_door().z > MeadowWorld.STABLE.z + MeadowWorld.STABLE_SIZE.z * 0.5, "das Tor liegt vor dem Stall")
	var drink := world.station_of(Station.Kind.DRINK)
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) > world.pond_radius(), "die Traenke liegt am Ufer, nicht im Wasser")
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) < world.pond_radius() + 5.0, "die Traenke liegt direkt am Wasser")
	for f in world.fish:
		ok(_flat_dist(f.position, MeadowWorld.POND) < world.pond_radius() - 1.0, "jeder Fisch schwimmt im Teich")


func test_route_avoids_obstacles() -> void:
	_build(1)
	var r := world.pond_radius()
	var from := MeadowWorld.POND + Vector3(-r - 14.0, 0, 0)
	var to := MeadowWorld.POND + Vector3(r + 14.0, 0, 1.0)
	var route := world.route(from, to)
	ok(route.size() >= 2, "quer ueber den Teich gibt es einen Umweg")
	near(route[route.size() - 1].distance_to(to), 0.0, 0.001, "der Weg endet am Ziel")
	for i in route.size() - 1:
		ok(_flat_dist(route[i], MeadowWorld.POND) > r, "Ausweichpunkt liegt neben dem Teich")
	# Entlang des ganzen Weges bleibt man aus dem Wasser.
	var prev := from
	var wet := 0
	for p in route:
		for k in 21:
			if _flat_dist(prev.lerp(p, k / 20.0), MeadowWorld.POND) < r - 0.5:
				wet += 1
		prev = p
	eq(wet, 0, "der Weg fuehrt nicht durch den Teich")
	var drink := world.station_of(Station.Kind.DRINK).stand_point
	eq(world.route(drink + (drink - MeadowWorld.POND).normalized() * 10.0, drink).size(), 1, "zur Traenke geht es geradeaus")
	eq(world.route(Vector3(5, 0, 20), Vector3(5, 0, 20)).size(), 1, "kein Weg noetig, wenn man schon da ist")


func test_random_spots_are_free() -> void:
	_build(1)
	var chance := RandomNumberGenerator.new()
	chance.seed = 99
	var blocked := 0
	for i in 200:
		var p := world.random_spot(chance)
		var free := true
		for b in world.blocks():
			if _flat_dist(p, Vector3(b.x, 0, b.z)) < b.y:
				free = false
		if not free:
			blocked += 1
	eq(blocked, 0, "zufaellige Plaetze liegen in keinem Hindernis")


func test_dragons_live_on_their_own() -> void:
	_build(7)
	var plans := ["eat", "drink", "sleep", "stable", "roof", "ball", "swim", "birds", "fly", "wander"]
	var seen := {}
	var slept := false
	var flew := false
	var on_roof := false
	var in_water := false
	var problems: Array[String] = []
	var r := world.pond_radius()
	var steps := 0
	# Mindestens 15 Spielminuten; laenger (bis 60), bis alles einmal vorgekommen ist.
	while steps < 36000:
		steps += 1
		_step()
		for d in world.dragons:
			seen[d.activity] = true
			var p := d.position
			if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
				problems.append("ungueltige Position")
				break
			if Vector2(p.x, p.z).length() > 140.0:
				problems.append("%s verlaesst die Wiese (%s)" % [d.visual.def.display_name, str(p)])
			if p.y > 70.0 or p.y < world.ground_at(p.x, p.z) - 0.6:
				problems.append("%s in falscher Hoehe (%s bei %s)" % [d.visual.def.display_name, str(p), d.activity])
			var at_pond := _flat_dist(p, MeadowWorld.POND) < r - 1.5
			if at_pond and not d.is_flying():
				if d.activity in ["swim", "drink", "monster"]:
					in_water = in_water or d.activity == "swim"
				else:
					problems.append("%s laeuft durch den See (%s)" % [d.visual.def.display_name, d.activity])
			if d.visual.sleep > 0.5:
				slept = true
			if d.is_flying():
				flew = true
			if d.activity == "roof" and not d.is_flying() and p.y > MeadowWorld.ROOF_Y - 1.0:
				on_roof = true
			if d.station != null and d.station.occupant != d:
				problems.append("Station doppelt belegt")
		var bp := world.ball.position
		if _flat_dist(bp, MeadowBall.CENTRE) > MeadowBall.FIELD + 1.5 or not is_finite(bp.y):
			problems.append("der Ball verlaesst das Feld")
		if _flat_dist(world.monster.position, MeadowWorld.POND) > r - 2.0:
			problems.append("das Ungeheuer verlaesst den See")
		if problems.size() > 5:
			break
		if steps >= 9000 and steps % 600 == 0:
			var all_seen := slept and flew and on_roof and in_water
			for plan: String in plans:
				if not seen.has(plan):
					all_seen = false
			var fish_now := world.dragons[0].fish_caught + world.dragons[1].fish_caught
			var kicks_now := world.dragons[0].ball_kicks + world.dragons[1].ball_kicks
			if all_seen and fish_now >= 1 and kicks_now >= 1 and world.monster.snaps >= 1:
				break
	var minutes := steps / 600
	eq(problems.size(), 0, "keine Auffaelligkeiten in %d Spielminuten" % minutes + ("" if problems.is_empty() else ": " + problems[0]))
	for plan: String in plans:
		ok(seen.has(plan), "Beschaeftigung '%s' kommt vor" % plan)
	ok(slept, "ein Drache hat geschlafen")
	ok(flew, "ein Drache ist geflogen")
	ok(on_roof, "ein Drache ist auf dem Stalldach gelandet")
	ok(in_water, "ein Drache ist geschwommen")
	var fish := 0
	var kicks := 0
	var scares := 0
	for d in world.dragons:
		fish += d.fish_caught
		kicks += d.ball_kicks
		scares += d.scares
	ok(fish >= 1, "die Drachen fangen weiterhin Fische (%d)" % fish)
	ok(kicks >= 1, "die Drachen spielen mit dem Ball (%d Stupser)" % kicks)
	# Das Ungeheuer: taucht auf, schnappt manchmal, trifft nie.
	var m := world.monster
	ok(m.surfaced >= 1, "das Ungeheuer taucht von selbst auf (%d-mal)" % m.surfaced)
	ok(m.snaps >= 1, "das Ungeheuer schnappt manchmal nach einem Drachen (%d-mal)" % m.snaps)
	eq(scares, m.snaps, "jeder Schnapper erschreckt genau einen Drachen")
	ok(m.snaps <= minutes / 2 + 1, "es schnappt nur manchmal, nicht staendig (%d-mal in %d Minuten)" % [m.snaps, minutes])
	ok(m.closest_miss >= 1.0, "das Ungeheuer trifft nie (knappster Abstand %.1f m)" % m.closest_miss)


func _sequence(seed_value: int) -> String:
	_build(seed_value)
	var log := ""
	var last := ["", ""]
	for i in 2400:
		_step()
		for k in 2:
			if world.dragons[k].activity != last[k]:
				last[k] = world.dragons[k].activity
				log += "%d:%s " % [k, last[k]]
	remove_child(world)
	world.free()
	world = null
	return log


func test_every_visit_is_different() -> void:
	# Anforderung A-20: kein fester Rhythmus.
	var a := _sequence(1)
	var b := _sequence(2)
	var a_again := _sequence(1)
	ok(a != b, "zwei Besuche laufen verschieden ab")
	eq(a, a_again, "mit gleichem Startwert ist der Ablauf wiederholbar (fuer Tests)")


func test_forced_plan() -> void:
	Game.opts["meadow-plan"] = "roof"
	_build(3)
	var reached := false
	for i in 900:
		_step()
		var d := world.dragons[0]
		if d.activity == "roof" and not d.is_flying() and d.position.y > MeadowWorld.ROOF_Y - 1.0:
			reached = true
			break
	ok(reached, "--meadow-plan=roof: der erste Drache landet auf dem Dach")


func test_playing_ball_together() -> void:
	Game.opts["meadow-plan"] = "ball"
	_build(5)
	var together := false
	var kicked := [0, 0]
	for i in 3000:
		_step()
		if world.ball.players.size() == 2:
			together = true
		for k in 2:
			kicked[k] = world.dragons[k].ball_kicks
		if kicked[0] >= 2 and kicked[1] >= 2:
			break
	ok(together, "beide Drachen spielen gemeinsam")
	ok(kicked[0] >= 2 and kicked[1] >= 2, "sie stupsen den Ball abwechselnd (%d und %d)" % [kicked[0], kicked[1]])


func test_ball_physics() -> void:
	_build(1)
	var ball := world.ball
	ball.position = Vector3(6, 6, 16)
	ball.velocity = Vector3.ZERO
	for i in 200:
		ball._process(0.05)
	near(ball.position.y, world.height_at(ball.position.x, ball.position.z) + MeadowBall.RADIUS, 0.2, "der Ball faellt und bleibt auf dem Boden liegen")
	ok(ball.is_resting(), "der Ball kommt zur Ruhe")
	ball.kick(Vector3(1, 0, 0), 16.0)
	ok(not ball.is_resting(), "nach dem Stups rollt er")
	for i in 400:
		ball._process(0.05)
	ok(ball.is_resting(), "und bleibt wieder liegen")
	ok(ball.position.x > 10.0, "er ist in Stupsrichtung gerollt")
	# In den Teich rollt er nicht hinein.
	ball.position = MeadowWorld.POND + Vector3(world.pond_radius() + 6.0, 1.3, 0)
	ball.velocity = Vector3(-14.0, 0, 0)
	var min_d := 1e9
	for i in 200:
		ball._process(0.05)
		min_d = minf(min_d, _flat_dist(ball.position, MeadowWorld.POND))
	ok(min_d > world.pond_radius() - 0.5, "der Ball prallt am Teich ab")


func test_fish() -> void:
	_build(1)
	var f := world.fish[0]
	ok(f.is_catchable(), "ein Fisch laesst sich fangen")
	f.catch_fish()
	ok(not f.is_catchable() and not f.visible, "ein geschnappter Fisch taucht ab")
	for i in 200:
		f._process(0.1)
	ok(f.is_catchable() and f.visible, "nach einer Weile ist er wieder da")
	eq(world.nearest_fish(f.position), f, "nearest_fish findet den naechsten Fisch")
	var jumped := false
	for i in 600:
		f._process(0.05)
		if f.position.y > MeadowFish.WATER_Y + 0.5:
			jumped = true
	ok(jumped, "Fische springen ab und zu aus dem Wasser")


func test_birds_fly_past() -> void:
	_build(1)
	var start := world.birds.position
	var far := 0.0
	var lowest := 1e9
	for i in 600:
		world.birds._process(0.1)
		far = maxf(far, world.birds.position.distance_to(start))
		lowest = minf(lowest, world.birds.position.y)
	ok(lowest > 15.0, "die Voegel fliegen hoch ueber der Wiese")
	ok(far > 100.0, "der Schwarm zieht in weitem Bogen")
	var slot0 := world.birds.follow_point(0)
	var slot1 := world.birds.follow_point(1)
	ok(slot0.distance_to(slot1) > 8.0, "zwei Drachen haben getrennte Plaetze hinter dem Schwarm")
	ok((world.birds.position - slot0).dot(world.birds.heading) > 5.0, "der Platz liegt hinter dem Schwarm")


# ---------------------------------------------------------------- Ungeheuer (A-33 bis A-35)

func test_monster_size_and_shape() -> void:
	_build(1)
	var m := world.monster
	ok(m != null, "im See lebt ein Ungeheuer")
	between(m.reach, 6.0, 12.0, "Reichweite des Halses: nicht zu klein, nicht zu gross")
	ok(_flat_dist(m.position, MeadowWorld.POND) < world.pond_radius() - 2.0, "es ist im See")
	ok(m.mouth_position().y < MeadowWorld.WATER_Y - 1.0, "abgetaucht ist der Kopf unter Wasser")
	ok(not m.is_out(), "am Anfang ist es abgetaucht")
	# Auftauchen lassen und ausmessen
	m._surface()
	for i in 60:
		m._process(0.1)
	ok(m.is_out(), "es kann auftauchen")
	var head_height := m.mouth_position().y - MeadowWorld.WATER_Y
	between(head_height, 3.0, 7.5, "aufgetaucht ragt der Kopf einige Meter aus dem Wasser")
	# Zum Vergleich: ein Drache ist im Stand etwa 3 m hoch und 6 m lang.
	ok(m.reach < 2.0 * 6.0, "es ist nicht riesig im Vergleich zu den Drachen")


func test_monster_surfaces_and_dives_on_its_own() -> void:
	_build(4)
	var m := world.monster
	var states := {}
	var max_out := 0.0
	for i in 6000:
		m._process(0.1)
		states[m.state] = true
		max_out = maxf(max_out, m.mouth_position().y - MeadowWorld.WATER_Y)
	ok(states.has(MeadowMonster.State.HIDDEN), "es ist zeitweise abgetaucht")
	ok(states.has(MeadowMonster.State.LOOK), "es taucht auf und schaut sich um")
	ok(states.has(MeadowMonster.State.LURK), "manchmal lugt es nur hervor")
	ok(states.has(MeadowMonster.State.SINK), "es taucht wieder ab")
	ok(m.surfaced >= 2, "in 10 Minuten taucht es mehrmals auf (%d)" % m.surfaced)
	ok(max_out > 3.0, "dabei ragt der Kopf aus dem Wasser")
	eq(m.snaps, 0, "ohne Drachen am See schnappt es nicht")


func test_monster_snaps_at_drinking_dragon_and_misses() -> void:
	Game.opts["monster"] = "snap"
	Game.opts["meadow-plan"] = "drink"
	_build(2)
	var d := world.dragons[0]
	var m := world.monster
	var stand := world.station_of(Station.Kind.DRINK).stand_point
	var jumped := 0.0
	var hopped := 0.0
	var was_scared := false
	var after := ""
	for i in 1500:
		_step()
		if d.activity == "monster":
			was_scared = true
			jumped = maxf(jumped, _flat_dist(d.position, stand))
			hopped = maxf(hopped, d.position.y - world.ground_at(d.position.x, d.position.z))
		elif was_scared:
			after = d.activity
			break
	ok(m.snaps >= 1, "das Ungeheuer schnappt nach dem trinkenden Drachen")
	eq(d.scares, m.snaps, "der Drache wird erschreckt")
	ok(was_scared, "der Drache reagiert")
	ok(jumped > 1.5, "er springt vom Ufer zurueck (%.1f m)" % jumped)
	ok(hopped > 0.5, "mit einem Satz in die Luft (%.1f m)" % hopped)
	eq(m.fights, 0, "ohne Gegenwehr gibt es keinen Kampf")
	ok(m.closest_miss >= 1.0, "das Ungeheuer trifft nicht (knappster Abstand %.1f m)" % m.closest_miss)
	ok(m.closest_miss < 9.0, "aber es schnappt in seine Naehe (%.1f m)" % m.closest_miss)
	ok(after != "" and after != "monster", "danach beschaeftigt sich der Drache wieder selbst (%s)" % after)


func test_monster_and_dragon_fight_without_hitting() -> void:
	Game.opts["monster"] = "fight"
	Game.opts["meadow-plan"] = "swim"
	_build(3)
	var d := world.dragons[0]
	var m := world.monster
	var lunges := 0
	var was_lunging := false
	var dragon_bit := false
	var dragon_backed_off := false
	var fought := false
	var ended := false
	var closest_bodies := 1e9
	for i in 3000:
		_step()
		if m.state == MeadowMonster.State.FIGHT:
			fought = true
			var lunging := m.lunge > 0.8
			if lunging and not was_lunging:
				lunges += 1
			was_lunging = lunging
			if d.visual.bite > 0.6:
				dragon_bit = true
			if m.threat and _flat_dist(d.position, m.position) > m.reach + MeadowMonster.KEEP_AWAY + 0.8:
				dragon_backed_off = true
			closest_bodies = minf(closest_bodies, _flat_dist(d.position, m.position))
		elif fought and d.activity != "monster":
			ended = true
			break
	ok(fought, "Drache und Ungeheuer kaempfen")
	ok(m.fights >= 1 and d.fights >= 1, "beide zaehlen den Kampf")
	ok(lunges >= 2, "das Ungeheuer schnappt mehrmals zu (%d)" % lunges)
	ok(dragon_bit, "der Drache schnappt zurueck")
	ok(dragon_backed_off, "der Drache weicht aus, wenn das Ungeheuer ausholt")
	ok(m.closest_miss >= 1.0, "sie treffen sich nie (knappster Abstand Maul - Drache %.1f m)" % m.closest_miss)
	ok(closest_bodies > m.reach, "der Drache bleibt ausserhalb der Reichweite (%.1f m bei %.1f m Reichweite)" % [closest_bodies, m.reach])
	ok(ended, "der Kampf endet, der Drache macht wieder etwas anderes")
	near(d.visual.bite, 0.0, 0.01, "nach dem Kampf ist das Maul wieder zu")
	ok(m.state == MeadowMonster.State.SINK or m.state == MeadowMonster.State.HIDDEN, "das Ungeheuer taucht nach dem Kampf ab")


# ---------------------------------------------------------------- Dorf, Kirche, See, Schild (A-30, A-31, A-36)

func test_lake_is_much_bigger() -> void:
	_build(1)
	ok(world.pond_radius() >= 13.0 * 1.5, "der See ist deutlich groesser als frueher (Radius %.0f statt 13 m)" % world.pond_radius())
	ok(world.height_at(MeadowWorld.POND.x, MeadowWorld.POND.z) < MeadowWorld.WATER_Y - 3.0, "in der Mitte ist er tief genug fuer das Ungeheuer")
	near(world.ground_at(MeadowWorld.POND.x, MeadowWorld.POND.z), MeadowWorld.SWIM_FLOOR, 0.001, "schwimmende Drachen gehen nicht unter")
	eq(world.fish.size(), 9, "neun Fische")
	for spot: Vector3 in [MeadowWorld.TROUGH, MeadowWorld.NEST, MeadowWorld.STABLE]:
		ok(_flat_dist(spot, MeadowWorld.POND) > world.pond_radius() + 8.0, "Trog, Nest und Stall liegen am Ufer, nicht im See")
	for t in MeadowWorld.TREE_SPOTS:
		ok(_flat_dist(t, MeadowWorld.POND) > world.pond_radius() + 5.0, "kein Baum steht im See")


func test_village_with_church() -> void:
	_build(1)
	ok(world.buildings.size() >= 20, "rund um die Wiese steht ein Dorf (%d Gebaeude und Baeume)" % world.buildings.size())
	var houses := 0
	var in_front := 0
	var inside_fence := 0
	for b in world.buildings:
		if b.y > 5.0:
			houses += 1
			if Vector2(b.x, b.z).length() <= 85.0:
				inside_fence += 1
		if b.z > 40.0 and absf(b.x) < 100.0:
			in_front += 1
	ok(houses >= 14, "das Dorf hat viele Haeuser (%d)" % houses)
	eq(inside_fence, 0, "die Haeuser stehen ausserhalb des Zauns")
	eq(in_front, 0, "vor der Wiese (wo die Kamera steht) ist der Blick frei")
	ok(world.in_village(MeadowWorld.CHURCH.x, MeadowWorld.CHURCH.z, 0.0), "im Dorf steht die Kirche")
	ok(not world.in_village(0.0, 0.0, 0.0), "auf der Wiese selbst steht kein Haus")
	# Die Kirche ist vom Menue aus zu sehen: seitlich hinter dem Stall, nicht von ihm verdeckt.
	var cam := Vector3(6.0, 9.0, 60.0)
	var to_church := Vector2(MeadowWorld.CHURCH.x - cam.x, MeadowWorld.CHURCH.z - cam.z)
	var to_stable := Vector2(MeadowWorld.STABLE.x - cam.x, MeadowWorld.STABLE.z - cam.z)
	ok(absf(to_church.angle_to(to_stable)) > 0.2, "die Kirche steht seitlich vom Stall und wird nicht verdeckt")
	ok(to_church.length() < 260.0, "die Kirche ist nah genug, um sie zu erkennen")


func test_stable_sign_is_old_and_rusty() -> void:
	_build(1)
	var sign_node := world.get_node_or_null("StableSign") as MeshInstance3D
	ok(sign_node != null, "das Stallschild ist da")
	if sign_node == null:
		return
	var text := sign_node.mesh as TextMesh
	ok(text != null, "der Schriftzug besteht aus echten 3D-Buchstaben")
	eq(text.text, "Drachenstall", "auf dem Schild steht 'Drachenstall'")
	var font := text.font as SystemFont
	ok(font != null and font.font_names[0] == "Old English Text MT", "altertuemliche Schrift (Fraktur)")
	ok(font.font_names.size() >= 4, "mit Ausweichschriften fuer andere Rechner")
	var mat := sign_node.material_override as ShaderMaterial
	ok(mat != null and mat.shader.resource_path.ends_with("rust.gdshader"), "die Buchstaben sind aus rostigem Eisen")
	between(float(mat.get_shader_parameter("amount")), 0.2, 0.7, "ein bisschen Rost, nicht voellig verrostet")
	ok(sign_node.position.z > MeadowWorld.STABLE.z + MeadowWorld.STABLE_SIZE.z * 0.5, "das Schild haengt vorn ueber dem Tor")
	ok(text.depth > 0.1, "die Buchstaben sind dick wie geschmiedetes Eisen")
