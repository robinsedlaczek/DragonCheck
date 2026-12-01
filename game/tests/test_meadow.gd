extends TestSuite
## Dragon meadow: layout, pathfinding and the dragons' independent life in fast motion.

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


## Advances the meadow by dt.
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
	ok(world.dragons.size() >= 2, "both dragons are on the meadow")
	for kind: int in [Station.Kind.FEED, Station.Kind.DRINK, Station.Kind.REST, Station.Kind.STABLE, Station.Kind.ROOF]:
		ok(world.station_of(kind) != null, "station %d exists" % kind)
	ok(world.ball != null and world.birds != null, "ball and flock of birds exist")
	ok(world.fish.size() >= 6, "fish in the pond")
	ok(world.height_at(MeadowWorld.POND.x, MeadowWorld.POND.z) < -1.5, "the pond is a hollow")
	near(world.ground_at(MeadowWorld.STABLE.x, MeadowWorld.STABLE.z), 0.3, 0.001, "inside the stable you stand on the hay floor")
	near(world.roof_point(0.0).y, MeadowWorld.ROOF_Y, 0.001, "the roof ridge is at ridge height")
	ok(world.stable_door().z > MeadowWorld.STABLE.z + MeadowWorld.STABLE_SIZE.z * 0.5, "the door is in front of the stable")
	var drink := world.station_of(Station.Kind.DRINK)
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) > world.pond_radius(), "the drinking trough is on the shore, not in the water")
	ok(_flat_dist(drink.stand_point, MeadowWorld.POND) < world.pond_radius() + 5.0, "the drinking trough is right at the water")
	for f in world.fish:
		ok(_flat_dist(f.position, MeadowWorld.POND) < world.pond_radius() - 1.0, "every fish swims in the pond")


func test_route_avoids_obstacles() -> void:
	_build(1)
	var r := world.pond_radius()
	var from := MeadowWorld.POND + Vector3(-r - 14.0, 0, 0)
	var to := MeadowWorld.POND + Vector3(r + 14.0, 0, 1.0)
	var route := world.route(from, to)
	ok(route.size() >= 2, "straight across the pond there is a detour")
	near(route[route.size() - 1].distance_to(to), 0.0, 0.001, "the route ends at the destination")
	for i in route.size() - 1:
		ok(_flat_dist(route[i], MeadowWorld.POND) > r, "detour point lies beside the pond")
	# Along the whole route you stay out of the water.
	var prev := from
	var wet := 0
	for p in route:
		for k in 21:
			if _flat_dist(prev.lerp(p, k / 20.0), MeadowWorld.POND) < r - 0.5:
				wet += 1
		prev = p
	eq(wet, 0, "the route does not lead through the pond")
	var drink := world.station_of(Station.Kind.DRINK).stand_point
	eq(world.route(drink + (drink - MeadowWorld.POND).normalized() * 10.0, drink).size(), 1, "the way to the drinking trough is straight")
	eq(world.route(Vector3(5, 0, 20), Vector3(5, 0, 20)).size(), 1, "no route needed when you are already there")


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
	eq(blocked, 0, "random spots are not inside any obstacle")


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
	# At least 15 game minutes; longer (up to 60) until everything has happened once.
	while steps < 36000:
		steps += 1
		_step()
		for d in world.dragons:
			seen[d.activity] = true
			var p := d.position
			if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
				problems.append("invalid position")
				break
			if Vector2(p.x, p.z).length() > 140.0:
				problems.append("%s leaves the meadow (%s)" % [d.visual.def.display_name, str(p)])
			if p.y > 70.0 or p.y < world.ground_at(p.x, p.z) - 0.6:
				problems.append("%s at wrong height (%s during %s)" % [d.visual.def.display_name, str(p), d.activity])
			var at_pond := _flat_dist(p, MeadowWorld.POND) < r - 1.5
			if at_pond and not d.is_flying():
				if d.activity in ["swim", "drink", "monster"]:
					in_water = in_water or d.activity == "swim"
				else:
					problems.append("%s walks through the lake (%s)" % [d.visual.def.display_name, d.activity])
			if d.visual.sleep > 0.5:
				slept = true
			if d.is_flying():
				flew = true
			if d.activity == "roof" and not d.is_flying() and p.y > MeadowWorld.ROOF_Y - 1.0:
				on_roof = true
			if d.station != null and d.station.occupant != d:
				problems.append("station occupied twice")
		var bp := world.ball.position
		if _flat_dist(bp, MeadowBall.CENTRE) > MeadowBall.FIELD + 1.5 or not is_finite(bp.y):
			problems.append("the ball leaves the field")
		if _flat_dist(world.monster.position, MeadowWorld.POND) > r - 2.0:
			problems.append("the lake monster leaves the lake")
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
	eq(problems.size(), 0, "no anomalies in %d game minutes" % minutes + ("" if problems.is_empty() else ": " + problems[0]))
	for plan: String in plans:
		ok(seen.has(plan), "activity '%s' occurs" % plan)
	ok(slept, "a dragon has slept")
	ok(flew, "a dragon has flown")
	ok(on_roof, "a dragon has landed on the stable roof")
	ok(in_water, "a dragon has swum")
	var fish := 0
	var kicks := 0
	var scares := 0
	for d in world.dragons:
		fish += d.fish_caught
		kicks += d.ball_kicks
		scares += d.scares
	ok(fish >= 1, "the dragons still catch fish (%d)" % fish)
	ok(kicks >= 1, "the dragons play with the ball (%d nudges)" % kicks)
	# The lake monster: surfaces, snaps sometimes, never hits.
	var m := world.monster
	ok(m.surfaced >= 1, "the lake monster surfaces on its own (%d times)" % m.surfaced)
	ok(m.snaps >= 1, "the lake monster sometimes snaps at a dragon (%d times)" % m.snaps)
	eq(scares, m.snaps, "every snap scares exactly one dragon")
	ok(m.snaps <= minutes / 2 + 1, "it snaps only sometimes, not constantly (%d times in %d minutes)" % [m.snaps, minutes])
	ok(m.closest_miss >= 1.0, "the lake monster never hits (closest distance %.1f m)" % m.closest_miss)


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
	# Requirement A-20: no fixed rhythm.
	var a := _sequence(1)
	var b := _sequence(2)
	var a_again := _sequence(1)
	ok(a != b, "two visits play out differently")
	eq(a, a_again, "with the same seed the sequence is repeatable (for tests)")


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
	ok(reached, "--meadow-plan=roof: the first dragon lands on the roof")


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
	ok(together, "both dragons play together")
	ok(kicked[0] >= 2 and kicked[1] >= 2, "they take turns nudging the ball (%d and %d)" % [kicked[0], kicked[1]])


func test_ball_physics() -> void:
	_build(1)
	var ball := world.ball
	ball.position = Vector3(6, 6, 16)
	ball.velocity = Vector3.ZERO
	for i in 200:
		ball._process(0.05)
	near(ball.position.y, world.height_at(ball.position.x, ball.position.z) + MeadowBall.RADIUS, 0.2, "the ball falls and stays on the ground")
	ok(ball.is_resting(), "the ball comes to rest")
	ball.kick(Vector3(1, 0, 0), 16.0)
	ok(not ball.is_resting(), "after the nudge it rolls")
	for i in 400:
		ball._process(0.05)
	ok(ball.is_resting(), "and comes to rest again")
	ok(ball.position.x > 10.0, "it rolled in the nudge direction")
	# It does not roll into the pond.
	ball.position = MeadowWorld.POND + Vector3(world.pond_radius() + 6.0, 1.3, 0)
	ball.velocity = Vector3(-14.0, 0, 0)
	var min_d := 1e9
	for i in 200:
		ball._process(0.05)
		min_d = minf(min_d, _flat_dist(ball.position, MeadowWorld.POND))
	ok(min_d > world.pond_radius() - 0.5, "the ball bounces off the pond")


func test_fish() -> void:
	_build(1)
	var f := world.fish[0]
	ok(f.is_catchable(), "a fish can be caught")
	f.catch_fish()
	ok(not f.is_catchable() and not f.visible, "a snapped fish dives away")
	for i in 200:
		f._process(0.1)
	ok(f.is_catchable() and f.visible, "after a while it is back")
	eq(world.nearest_fish(f.position), f, "nearest_fish finds the nearest fish")
	var jumped := false
	for i in 600:
		f._process(0.05)
		if f.position.y > MeadowFish.WATER_Y + 0.5:
			jumped = true
	ok(jumped, "fish jump out of the water now and then")


func test_birds_fly_past() -> void:
	_build(1)
	var start := world.birds.position
	var far := 0.0
	var lowest := 1e9
	for i in 600:
		world.birds._process(0.1)
		far = maxf(far, world.birds.position.distance_to(start))
		lowest = minf(lowest, world.birds.position.y)
	ok(lowest > 15.0, "the birds fly high above the meadow")
	ok(far > 100.0, "the flock travels in a wide arc")
	var slot0 := world.birds.follow_point(0)
	var slot1 := world.birds.follow_point(1)
	ok(slot0.distance_to(slot1) > 8.0, "two dragons have separate spots behind the flock")
	ok((world.birds.position - slot0).dot(world.birds.heading) > 5.0, "the spot is behind the flock")


# ---------------------------------------------------------------- Lake monster (A-33 to A-35)

func test_monster_size_and_shape() -> void:
	_build(1)
	var m := world.monster
	ok(m != null, "a lake monster lives in the lake")
	between(m.reach, 6.0, 12.0, "reach of the neck: not too small, not too large")
	ok(_flat_dist(m.position, MeadowWorld.POND) < world.pond_radius() - 2.0, "it is in the lake")
	ok(m.mouth_position().y < MeadowWorld.WATER_Y - 1.0, "when submerged the head is under water")
	ok(not m.is_out(), "at the start it is submerged")
	# Let it surface and measure it
	m._surface()
	for i in 60:
		m._process(0.1)
	ok(m.is_out(), "it can surface")
	var head_height := m.mouth_position().y - MeadowWorld.WATER_Y
	between(head_height, 3.0, 7.5, "when surfaced the head rises a few metres out of the water")
	# For comparison: a standing dragon is about 3 m tall and 6 m long.
	ok(m.reach < 2.0 * 6.0, "it is not huge compared to the dragons")


func test_monster_surfaces_and_dives_on_its_own() -> void:
	_build(4)
	var m := world.monster
	var states := {}
	var max_out := 0.0
	for i in 6000:
		m._process(0.1)
		states[m.state] = true
		max_out = maxf(max_out, m.mouth_position().y - MeadowWorld.WATER_Y)
	ok(states.has(MeadowMonster.State.HIDDEN), "it is submerged at times")
	ok(states.has(MeadowMonster.State.LOOK), "it surfaces and looks around")
	ok(states.has(MeadowMonster.State.LURK), "sometimes it only peeks out")
	ok(states.has(MeadowMonster.State.SINK), "it dives again")
	ok(m.surfaced >= 2, "in 10 minutes it surfaces several times (%d)" % m.surfaced)
	ok(max_out > 3.0, "while doing so the head rises out of the water")
	eq(m.snaps, 0, "without a dragon at the lake it does not snap")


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
	ok(m.snaps >= 1, "the lake monster snaps at the drinking dragon")
	eq(d.scares, m.snaps, "the dragon is scared")
	ok(was_scared, "the dragon reacts")
	ok(jumped > 1.5, "it jumps back from the shore (%.1f m)" % jumped)
	ok(hopped > 0.5, "with a leap into the air (%.1f m)" % hopped)
	eq(m.fights, 0, "without resistance there is no fight")
	ok(m.closest_miss >= 1.0, "the lake monster does not hit (closest distance %.1f m)" % m.closest_miss)
	ok(m.closest_miss < 9.0, "but it snaps close to it (%.1f m)" % m.closest_miss)
	ok(after != "" and after != "monster", "afterwards the dragon keeps itself busy again (%s)" % after)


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
	ok(fought, "dragon and lake monster fight")
	ok(m.fights >= 1 and d.fights >= 1, "both count the fight")
	ok(lunges >= 2, "the lake monster snaps several times (%d)" % lunges)
	ok(dragon_bit, "the dragon snaps back")
	ok(dragon_backed_off, "the dragon dodges when the lake monster winds up")
	ok(m.closest_miss >= 1.0, "they never hit each other (closest distance mouth - dragon %.1f m)" % m.closest_miss)
	ok(closest_bodies > m.reach, "the dragon stays out of reach (%.1f m with a reach of %.1f m)" % [closest_bodies, m.reach])
	ok(ended, "the fight ends, the dragon does something else again")
	near(d.visual.bite, 0.0, 0.01, "after the fight the mouth is closed again")
	ok(m.state == MeadowMonster.State.SINK or m.state == MeadowMonster.State.HIDDEN, "the lake monster dives after the fight")


# ---------------------------------------------------------------- Village, church, lake, sign (A-30, A-31, A-36)

func test_lake_is_much_bigger() -> void:
	_build(1)
	ok(world.pond_radius() >= 13.0 * 1.5, "the lake is much bigger than before (radius %.0f instead of 13 m)" % world.pond_radius())
	ok(world.height_at(MeadowWorld.POND.x, MeadowWorld.POND.z) < MeadowWorld.WATER_Y - 3.0, "in the middle it is deep enough for the lake monster")
	near(world.ground_at(MeadowWorld.POND.x, MeadowWorld.POND.z), MeadowWorld.SWIM_FLOOR, 0.001, "swimming dragons do not sink")
	eq(world.fish.size(), 9, "nine fish")
	for spot: Vector3 in [MeadowWorld.TROUGH, MeadowWorld.NEST, MeadowWorld.STABLE]:
		ok(_flat_dist(spot, MeadowWorld.POND) > world.pond_radius() + 8.0, "trough, nest and stable are on the shore, not in the lake")
	for t in MeadowWorld.TREE_SPOTS:
		ok(_flat_dist(t, MeadowWorld.POND) > world.pond_radius() + 5.0, "no tree stands in the lake")


func test_village_with_church() -> void:
	_build(1)
	ok(world.buildings.size() >= 20, "a village surrounds the meadow (%d buildings and trees)" % world.buildings.size())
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
	ok(houses >= 14, "the village has many houses (%d)" % houses)
	eq(inside_fence, 0, "the houses stand outside the fence")
	eq(in_front, 0, "in front of the meadow (where the camera is) the view is clear")
	ok(world.in_village(MeadowWorld.CHURCH.x, MeadowWorld.CHURCH.z, 0.0), "the church stands in the village")
	ok(not world.in_village(0.0, 0.0, 0.0), "no house stands on the meadow itself")
	# The church can be seen from the menu: to the side behind the stable, not hidden by it.
	var cam := Vector3(6.0, 9.0, 60.0)
	var to_church := Vector2(MeadowWorld.CHURCH.x - cam.x, MeadowWorld.CHURCH.z - cam.z)
	var to_stable := Vector2(MeadowWorld.STABLE.x - cam.x, MeadowWorld.STABLE.z - cam.z)
	ok(absf(to_church.angle_to(to_stable)) > 0.2, "the church stands to the side of the stable and is not hidden")
	ok(to_church.length() < 260.0, "the church is close enough to be recognised")


func test_stable_sign_is_old_and_rusty() -> void:
	_build(1)
	var sign_node := world.get_node_or_null("StableSign") as MeshInstance3D
	ok(sign_node != null, "the stable sign is there")
	if sign_node == null:
		return
	var text := sign_node.mesh as TextMesh
	ok(text != null, "the lettering consists of real 3D letters")
	eq(text.text, "Drachenstall", "the sign reads 'Drachenstall'")
	var font := text.font as SystemFont
	ok(font != null and font.font_names[0] == "Old English Text MT", "old-fashioned font (Fraktur)")
	ok(font.font_names.size() >= 4, "with fallback fonts for other computers")
	var mat := sign_node.material_override as ShaderMaterial
	ok(mat != null and mat.shader.resource_path.ends_with("rust.gdshader"), "the letters are made of rusty iron")
	between(float(mat.get_shader_parameter("amount")), 0.2, 0.7, "a little rust, not completely rusted")
	ok(sign_node.position.z > MeadowWorld.STABLE.z + MeadowWorld.STABLE_SIZE.z * 0.5, "the sign hangs at the front above the door")
	ok(text.depth > 0.1, "the letters are thick like wrought iron")


# ---------------------------------------------------------------- mountains

func test_mountains_stand_far_behind_the_village() -> void:
	_build(1)
	ok(world.mountains != null and world.mountains.mesh_instance != null, "the meadow has mountains")
	var fang := MeadowMountains.peak_position(0)
	var church := MeadowWorld.CHURCH
	var to_church := Vector2(church.x, church.z).normalized()
	var to_fang := Vector2(fang.x, fang.z).normalized()
	ok(to_church.dot(to_fang) > 0.75, "the highest peak stands in the direction of the church")
	ok(_flat_dist(fang, Vector3.ZERO) > _flat_dist(church, Vector3.ZERO) * 10.0, "far behind the village")
	ok(MeadowMountains.INNER > 550.0, "the mountains start beyond the terrain of the meadow")
	# Nothing of the mountains stands on the meadow, in the village or behind the menu camera.
	var wrong := 0
	for p: Vector3 in [Vector3.ZERO, church, MeadowWorld.STABLE, Vector3(0, 0, 400), Vector3(0, 0, 3000), Vector3(300, 0, 2500)]:
		if MeadowMountains.height_at(p.x, p.z) > 0.0:
			wrong += 1
	eq(wrong, 0, "no mountain on the meadow, in the village or behind the camera")
	# The menu camera looks from +Z towards -Z: the peaks must lie ahead of it.
	var ahead := 0
	for i in MeadowMountains.PEAKS.size():
		if MeadowMountains.peak_position(i).z < 0.0:
			ahead += 1
	ok(ahead >= 5, "most peaks lie ahead of the menu camera")


func test_mountains_are_very_large() -> void:
	var fang := MeadowMountains.peak_position(0)
	eq(MeadowMountains.highest(), fang.y, "the first peak (the fang) is the highest")
	between(fang.y, 1400.0, 2400.0, "the highest peak rises well over a kilometer")
	ok(fang.y > 40.0 * MeadowWorld.ROOF_Y, "it dwarfs the stable and the church")
	# Seen from the meadow it stands high in the sky.
	var elevation := rad_to_deg(atan2(fang.y, _flat_dist(fang, Vector3.ZERO)))
	between(elevation, 20.0, 40.0, "the peak stands high above the horizon (degrees)")
	var high := 0
	for i in MeadowMountains.PEAKS.size():
		if MeadowMountains.peak_position(i).y > 800.0:
			high += 1
	eq(high, MeadowMountains.PEAKS.size(), "every peak is a high mountain")
	# The fang is clearly the dominant, sharpest peak.
	var second := 0.0
	for i in range(1, MeadowMountains.PEAKS.size()):
		second = maxf(second, MeadowMountains.peak_position(i).y)
	ok(fang.y > second * 1.1, "the fang clearly towers over the other peaks")
	var beside := MeadowMountains.direction(MeadowMountains.CENTRE + float(MeadowMountains.PEAKS[0][0]) + 0.12) * float(MeadowMountains.PEAKS[0][1])
	ok(MeadowMountains.height_at(beside.x, beside.z) < fang.y * 0.72, "the fang is steep")


func test_mountains_have_snow_caps_and_stay_in_view() -> void:
	_build(1)
	var line := MeadowMountains.snow_line()
	var capped := 0
	for i in MeadowMountains.PEAKS.size():
		if MeadowMountains.peak_position(i).y > line:
			capped += 1
	ok(capped >= 6, "almost every peak reaches above the snow line")
	ok(line > 500.0, "the lower slopes are bare rock and forest, not snow")
	var mat := world.mountains.mesh_instance.mesh.surface_get_material(0) as ShaderMaterial
	ok(mat != null and mat.shader.resource_path.ends_with("mountain.gdshader"), "the mountains use the mountain shader")
	near(float(mat.get_shader_parameter("snow_line")), line, 0.01, "the shader knows the snow line")
	eq(world.mountains.mesh_instance.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the mountains cast no shadow on the meadow")
	# Every point of the mesh has a valid height and lies inside the range of the menu camera.
	var verts: PackedVector3Array = world.mountains.mesh_instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bad := 0
	var top := 0.0
	for v in verts:
		if not is_finite(v.y) or v.y < 0.0 or v.length() > 5800.0:
			bad += 1
		top = maxf(top, v.y)
	eq(bad, 0, "all points are valid and closer than the camera's far limit")
	ok(top > MeadowMountains.highest() * 0.9, "the mesh reaches (almost) the full height of the fang")
	# A little frightening: dark clouds gather around the highest peak.
	var band := world.mountains.clouds
	ok(band != null and band.get_child_count() == 1, "a band of clouds surrounds the highest peak")
	near(_flat_dist(band.position, MeadowMountains.peak_position(0)), 0.0, 1.0, "the clouds circle the fang")
	var before := band.rotation.y
	world.mountains._process(1.0)
	ok(band.rotation.y != before, "the clouds drift slowly")
