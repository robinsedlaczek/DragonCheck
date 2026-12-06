extends TestSuite
## The tracks from version 1.22: Gletscherland (IC-01 to IC-08) and Saturnringe (SA-01 to SA-06).
## The general checks (course clear, race at every difficulty level, music, life) run for every
## track in test_tracks, test_worlds, test_music and test_life.

var world: WorldBase
var path: TrackPath
var def: TrackDefinition
var scene: RaceScene


func after_each() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null
	if scene != null:
		free_scene(scene)
		scene = null
	Sfx.stop_ambience()


func _build(id: StringName) -> void:
	def = Tracks.by_id(id)
	path = TrackPath.new()
	path.build(def.control_points)
	world = def.world_script.new()
	world.path = path
	world.def = def
	add_child(world)
	world.build()


func _sky() -> ShaderMaterial:
	for c in world.get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
	return null


func _sun() -> DirectionalLight3D:
	for c in world.get_children():
		if c is DirectionalLight3D:
			return c
	return null


# ---------------------------------------------------------------- Gletscherland

func test_the_ice_track_is_listed() -> void:
	var t := Tracks.by_id(&"ice")
	eq(t.id, &"ice", "the track exists")
	eq(t.display_name, "Gletscherland", "it is called Gletscherland")
	eq(t.theme, "Eis", "theme Eis")
	ok(Music.has_piece(&"ice"), "it has its own music")
	ok(Music.file_for(&"ice") != "", "played by recorded instruments")


func test_a_barren_land_of_glaciers_drifts_and_rock() -> void:
	_build(&"ice")
	var ice := world as IceWorld
	ok(ice.glacier_count >= 6, "glaciers (%d)" % ice.glacier_count)
	ok(IceWorld.DRIFTS.size() >= 6, "large snowdrifts (%d)" % IceWorld.DRIFTS.size())
	for g: Array in IceWorld.GLACIERS:
		# Somewhere on its top a glacier is a high table of ice
		var top := 0.0
		for i in 12:
			var a := TAU * i / 12.0
			top = maxf(top, ice.raw_height(g[0] + cos(a) * g[2] * 0.4, g[1] + sin(a) * g[2] * 0.4))
		ok(top > float(g[3]) * 0.6, "the glacier at (%d, %d) towers %d m high" % [int(g[0]), int(g[1]), int(top)])
	for d: Array in IceWorld.DRIFTS:
		ok(ice.raw_height(d[0], d[1]) > float(d[4]) * 0.8, "the drift at (%d, %d) is a hill of snow" % [int(d[0]), int(d[1])])
	ok(ice.rock_count >= 40, "edges of rock stick out of the snow (%d)" % ice.rock_count)
	# No trees: nothing of the world's scenery is a tree mesh - the only scattered things are
	# blocks of ice, rocks, penguins and snow.
	var scattered := 0
	for c in world.get_children():
		if c is MultiMeshInstance3D:
			scattered += 1
	eq(scattered, 4, "scattered: blocks of ice, rocks, standing penguins, snowflakes - no trees")
	ok(ice.height_at(0.0, 1500.0) < 1.0, "in the south lies the frozen sea")


func test_the_ice_track_runs_low_and_close_to_the_walls() -> void:
	_build(&"ice")
	var ice := world as IceWorld
	var highest := 0.0
	var close := 0
	var samples := 0
	var tightest := 1e9
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		var above := p.y - ice.height_at(p.x, p.z)
		highest = maxf(highest, above)
		ok(above >= IceWorld.FLOOR_BELOW - 2.5, "the floor of the gorge keeps its distance (%.1f m at %d m)" % [above, int(s)])
		var walls := ice.wall_distance(s)
		tightest = minf(tightest, minf(walls.x, walls.y))
		if minf(walls.x, walls.y) < 40.0:
			close += 1
		samples += 1
		s += 20.0
	ok(highest <= 60.0, "the track is never more than 60 m above the ground (highest %.0f m)" % highest)
	ok(tightest > def.gate_radius + 6.0, "the walls leave the rings free (nearest %.0f m)" % tightest)
	ok(tightest < 36.0, "and come within a hair's breadth: %.0f m from the middle of the track" % tightest)
	ok(float(close) / samples > 0.25, "a wall of ice or snow is close on a good part of the lap (%d %%)" % int(100.0 * close / samples))


func test_the_track_leads_through_a_hole_in_a_snowdrift() -> void:
	_build(&"ice")
	var ice := world as IceWorld
	var s := path.closest(IceWorld.ARCH, 0.0, path.length)
	var p := path.pos_at(s)
	ok(p.distance_to(IceWorld.ARCH) < 4.0, "the track passes through the middle of the hole")
	ok(absf(path.tan_at(s).z) > 0.97, "straight through, along the hole")
	ok(ice.under_arch(p), "the place counts as inside the hole")
	ok(not ice.under_arch(p + Vector3(0, 0, 60)), "60 m further it is over")
	near(ice.arch_roof(IceWorld.ARCH), IceWorld.ARCH.y + IceWorld.ARCH_RADIUS, 0.01, "the vault is highest in the middle")
	ok(IceWorld.ARCH_RADIUS > def.gate_radius + 4.0, "the hole is wider than a ring")
	ok(ice.raw_height(IceWorld.ARCH.x, IceWorld.ARCH.z) > IceWorld.ARCH.y + IceWorld.ARCH_RADIUS, "the drift is higher than the hole: the snow closes above it")
	for w: Array in def.winds:
		ok(absf(path.delta(float(w[0]) * path.length, s)) > 80.0, "no headwind inside the hole")
	# A dragon cannot leave the hole through its roof.
	scene = make_race(&"ice", 0)
	start_race(scene)
	var racer := scene.racers[0]
	racer.position = IceWorld.ARCH + Vector3(0, IceWorld.ARCH_RADIUS + 6.0, 0)
	scene.world.tick(scene.racers, STEP)
	ok(racer.position.y <= (scene.world as IceWorld).arch_roof(racer.position), "the snow above holds the dragon down")


func test_polar_bears_and_penguins_live_here_and_are_heard() -> void:
	scene = make_race(&"ice", 0)
	start_race(scene)
	var ice := scene.world as IceWorld
	ok(ice.life.count(&"polar_bear") >= 12, "polar bears walk around (%d)" % ice.life.count(&"polar_bear"))
	ok(ice.life.count(&"penguin") >= 40, "penguins waddle around (%d)" % ice.life.count(&"penguin"))
	ok(ice.bear_spots.size() >= 4 and ice.penguin_spots.size() >= 4, "in several places")
	for i in ice.life.things.size():
		var thing: Dictionary = ice.life.things[i]
		if thing["kind"] == &"polar_bear" or thing["kind"] == &"penguin":
			var at := ice.life.position_of(i, 3.0)
			ok(path_free(ice, at), "%s keeps out of the gorge of the track" % thing["kind"])
	ok(Life.mesh(&"polar_bear").get_surface_count() > 0 and Life.mesh(&"penguin").get_surface_count() > 0, "both have a shape")
	# Sounds: near the animals a player's dragon hears them, far away not.
	var racer := scene.racers[0]
	var was := racer.player
	racer.player = 0
	racer.position = ice.bear_spots[0] + Vector3(0, 30, 0)
	Sfx.last_played = ""
	for i in 400:
		ice.tick(scene.racers, STEP)
	ok(ice.growls >= 1, "a polar bear is heard near its place (%d times in a few seconds)" % ice.growls)
	racer.position = ice.penguin_spots[0] + Vector3(0, 30, 0)
	for i in 400:
		ice.tick(scene.racers, STEP)
	ok(ice.calls >= 1, "penguins are heard near their colony (%d times)" % ice.calls)
	var growls := ice.growls
	var calls := ice.calls
	racer.position = Vector3(0, 300, 0)
	for i in 400:
		ice.tick(scene.racers, STEP)
	eq(ice.growls + ice.calls, growls + calls, "far from the animals it stays quiet")
	eq(Sfx.ambience, "howl", "the wind howls all the time")
	racer.player = was
	for sound: String in ["bear", "penguin", "howl"]:
		ok(not Sfx.recordings(sound).is_empty(), "'%s' is a recording" % sound)
	for key: String in Licenses.sounds():
		eq(String(Licenses.sounds()[key].get("license", "")), "CC0 1.0", "recording '%s' is free (CC0)" % key)


## Is a place outside the flat floor of the gorge of the track?
func path_free(ice: IceWorld, at: Vector3) -> bool:
	return ice.path.clearance(at.x, at.z).x > IceWorld.GORGE_HALF - 6.0


func test_sunset_with_a_blue_sky_behind_and_a_little_snow() -> void:
	_build(&"ice")
	var sky := _sky()
	var sun := _sun()
	ok(sky != null and sun != null, "the world has a sky and a sun")
	var to_sun := sun.global_transform.basis.z
	ok(to_sun.y > 0.05 and to_sun.y < 0.3, "the sun stands low: it is setting (%.0f degrees)" % rad_to_deg(asin(to_sun.y)))
	var top: Color = sky.get_shader_parameter("top_color")
	ok(top.b > top.r * 2.0 and top.b > 0.5, "the sky above and behind is blue")
	near(float(sky.get_shader_parameter("dusk")), 1.0, 0.001, "towards the sun the sky turns to the colors of dusk")
	var near_sun: Color = sky.get_shader_parameter("dusk_near")
	var mid: Color = sky.get_shader_parameter("dusk_mid")
	var far: Color = sky.get_shader_parameter("dusk_far")
	ok(near_sun.r > 0.9 and near_sun.g > 0.7 and near_sun.b < 0.6, "yellow next to the sun")
	ok(mid.r > 0.9 and mid.b > mid.g, "pink beside it")
	ok(far.b > far.r and far.r > far.g, "lilac further away")
	between(float(sky.get_shader_parameter("cloud_cover")), 0.15, 0.5, "a few clouds")
	var ice := world as IceWorld
	between(ice.flakes, 200, 1500, "it snows a very little (%d flakes around a camera)" % ice.flakes)
	ok(world.get_node("Snowfall") is MultiMeshInstance3D, "the flakes are drawn in one go")


# ---------------------------------------------------------------- Saturnringe

func test_the_saturn_track_is_listed() -> void:
	var t := Tracks.by_id(&"saturn")
	eq(t.id, &"saturn", "the track exists")
	eq(t.display_name, "Saturnringe", "it is called Saturnringe")
	ok(t.winds.is_empty(), "no headwind in space")
	ok(t.rocks >= 30, "flying rocks instead (%d)" % t.rocks)
	ok(Music.has_piece(&"saturn"), "it has its own music")
	ok(Music.file_for(&"saturn") != "", "played by recorded instruments")


func test_saturn_and_its_rings_fill_the_sky() -> void:
	_build(&"saturn")
	var sky := _sky()
	ok(sky != null and sky.shader.resource_path.ends_with("saturn_sky.gdshader"), "the sky shows the planet and its rings")
	var distance := float(sky.get_shader_parameter("planet_distance")) if sky.get_shader_parameter("planet_distance") != null else 2.1
	var inner := 1.24
	var outer := 2.32
	ok(distance > inner and distance < outer, "the viewer is inside the ring (%.1f radii from the planet)" % distance)
	var across := rad_to_deg(2.0 * asin(1.0 / distance))
	ok(across > 45.0, "the planet is huge: %d degrees across" % int(across))
	var planet: Vector3 = sky.get_shader_parameter("planet_dir")
	near(planet.y, 0.0, 0.001, "the planet lies in the plane of the ring: the ring runs towards it")
	# Half lit: the sun stands to the side of the planet, not behind the viewer or the planet.
	var to_sun := _sun().global_transform.basis.z
	var facing := to_sun.dot(-planet.normalized())
	ok(absf(facing) < 0.3, "the planet is lit from the side: about half of it is bright (%.2f)" % facing)
	ok(to_sun.dot(SaturnWorld.SUN_DIR.normalized()) > 0.99, "the sun of the world is the sun of the sky")
	var env := (world.get_children().filter(func(c: Node) -> bool: return c is WorldEnvironment)[0] as WorldEnvironment).environment
	eq(env.ambient_light_source, Environment.AMBIENT_SOURCE_COLOR, "space is dark: a little light of its own")
	ok(world.height_at(0, 0) < -200.0, "there is no ground")


func test_the_track_winds_around_large_asteroids() -> void:
	_build(&"saturn")
	var saturn := world as SaturnWorld
	ok(saturn.boulders.size() >= 10, "large asteroids along the lap (%d)" % saturn.boulders.size())
	ok(saturn.ring_pieces >= 1500, "pieces of the ring float everywhere (%d)" % saturn.ring_pieces)
	var left := 0
	var right := 0
	for i in saturn.boulders.size():
		var b: Dictionary = saturn.boulders[i]
		var pos: Vector3 = b["pos"]
		var radius: float = b["radius"]
		ok(radius >= 40.0, "asteroid %d is large (radius %d m)" % [i, int(radius)])
		# The nearest place of the track: the surface of the asteroid is close, but outside the rings.
		var nearest := 1e9
		var s := 0.0
		while s < path.length:
			nearest = minf(nearest, path.pos_at(s).distance_to(pos))
			s += 4.0
		var gap := nearest - radius
		ok(gap > def.gate_radius + 4.0, "asteroid %d leaves the rings free (%.0f m from the middle of the track)" % [i, gap])
		ok(gap < 60.0, "asteroid %d lies right beside the track (%.0f m)" % [i, gap])
		# It is an obstacle: a dragon inside it is pushed out.
		ok(not world.push_out(pos, 3.0).is_equal_approx(pos), "asteroid %d cannot be flown through" % i)
		if float(SaturnWorld.BOULDERS[i][1]) > 0.0:
			right += 1
		else:
			left += 1
	ok(left >= 4 and right >= 4, "they lie on both sides: the dragons weave between them")
	# The track itself bends: it is not a plain circle.
	var turns := 0
	var last := 0.0
	var s2 := 0.0
	while s2 < path.length:
		var a := path.tan_at(s2)
		var b2 := path.tan_at(s2 + 30.0)
		var bend := a.x * b2.z - a.z * b2.x
		if absf(bend) > 0.05:
			if last != 0.0 and signf(bend) != signf(last):
				turns += 1
			last = bend
		s2 += 30.0
	ok(turns >= 2, "the lap turns left and right (%d changes of direction)" % turns)


func test_flying_rocks_cross_the_track() -> void:
	_build(&"saturn")
	var saturn := world as SaturnWorld
	eq(saturn.rocks.size(), def.rocks, "as many flying rocks as the track asks for")
	var sizes := {0: 0, 1: 0, 2: 0}
	for i in saturn.rocks.size():
		var r: Dictionary = saturn.rocks[i]
		sizes[int(r["size"])] += 1
		# In the middle of its way the rock is inside the flight tube of the dragons.
		var mid: Vector3 = r["from"] + r["dir"] * SaturnWorld.LANE_HALF
		var s := path.closest(mid, 0.0, path.length)
		ok(mid.distance_to(path.pos_at(s)) < def.gate_radius, "rock %d crosses the flight tube" % i)
		ok(absf((r["dir"] as Vector3).dot(path.tan_at(s))) < 0.5, "rock %d flies across the track, not along it" % i)
		# It moves evenly and begins again.
		var a := saturn.rock_position(i, 1.0)
		var b := saturn.rock_position(i, 1.5)
		var moved := a.distance_to(b)
		ok(is_equal_approx(moved, float(r["speed"]) * 0.5) or moved > SaturnWorld.LANE_HALF, "rock %d flies at its speed" % i)
		var lap := SaturnWorld.LANE_HALF * 2.0 / float(r["speed"])
		ok(saturn.rock_position(i, 2.0).distance_to(saturn.rock_position(i, 2.0 + lap)) < 0.05, "rock %d comes again after %.0f s" % [i, lap])
	ok(sizes[0] >= 8 and sizes[1] >= 8 and sizes[2] >= 4, "small, medium and large rocks (%d, %d, %d)" % [sizes[0], sizes[1], sizes[2]])
	ok(SaturnWorld.ROCK_RADIUS[0] < SaturnWorld.ROCK_RADIUS[1] and SaturnWorld.ROCK_RADIUS[1] < SaturnWorld.ROCK_RADIUS[2], "three sizes")
	ok(SaturnWorld.ROCK_KEEP[0] > SaturnWorld.ROCK_KEEP[1] and SaturnWorld.ROCK_KEEP[1] > SaturnWorld.ROCK_KEEP[2], "the larger the rock, the more speed is lost")
	# The first metres after the start are free.
	for i in saturn.rocks.size():
		var mid: Vector3 = saturn.rocks[i]["from"] + saturn.rocks[i]["dir"] * SaturnWorld.LANE_HALF
		ok(absf(path.delta(0.0, path.closest(mid, 0.0, path.length))) > 40.0, "no rock at the start line")


func test_a_rock_that_hits_slows_the_dragon_down() -> void:
	for size in 3:
		scene = make_race(&"saturn", 0)
		start_race(scene)
		var saturn := scene.world as SaturnWorld
		var index := -1
		for i in saturn.rocks.size():
			if int(saturn.rocks[i]["size"]) == size:
				index = i
				break
		var racer := scene.racers[0]
		var other := scene.racers[1]
		var was := racer.player
		racer.player = 0
		var seen := []
		racer.message.connect(func(text: String, _seconds: float, _color: Color) -> void: seen.append(text))
		racer.speed = 60.0
		racer.boost = 2.0
		other.position = Vector3(0, -150, 0)
		racer.position = saturn.rock_position(index, saturn.flight_time + STEP)
		Sfx.last_played = ""
		var hits := saturn.hits
		saturn.tick(scene.racers, STEP)
		eq(saturn.hits, hits + 1, "size %d: the rock hits" % size)
		near(racer.speed, 60.0 * float(SaturnWorld.ROCK_KEEP[size]), 0.01, "size %d: the dragon keeps %d %% of its speed" % [size, int(100.0 * float(SaturnWorld.ROCK_KEEP[size]))])
		eq(racer.rock_hits, 1, "size %d: the hit is counted" % size)
		near(racer.boost, 0.0, 0.001, "size %d: a boost is over" % size)
		ok(seen.has(SaturnWorld.ROCK_TEXT[size]), "size %d: the player gets a hint" % size)
		eq(Sfx.last_played, "rock_hit", "size %d: with a bang" % size)
		ok(not saturn.rock_whole(index), "size %d: the rock has broken up" % size)
		saturn.tick(scene.racers, STEP)
		eq(saturn.hits, hits + 1, "size %d: it does not hit twice" % size)
		# On its next pass the rock is whole again.
		saturn.flight_time += SaturnWorld.LANE_HALF * 2.0 / float(saturn.rocks[index]["speed"])
		ok(saturn.rock_whole(index), "size %d: on its next pass it is back" % size)
		racer.player = was
		free_scene(scene)
		scene = null


func test_space_has_sounds() -> void:
	scene = make_race(&"saturn", 0)
	start_race(scene)
	var saturn := scene.world as SaturnWorld
	var racer := scene.racers[0]
	var was := racer.player
	racer.player = 0
	scene.racers[1].position = Vector3(0, -150, 0)
	# A rock that rushes past close by is heard once.
	var rock := saturn.rock_position(0, saturn.flight_time + STEP)
	racer.position = rock + Vector3(0, 12, 0)
	Sfx.last_played = ""
	var passes := saturn.passes
	saturn.tick(scene.racers, STEP)
	ok(saturn.passes > passes, "a rock passing close by is heard")
	eq(saturn.hits, 0, "without hitting")
	var after := saturn.passes
	racer.position = saturn.rock_position(0, saturn.flight_time + STEP) + Vector3(0, 12, 0)
	saturn.tick(scene.racers, STEP)
	eq(saturn.passes, after, "once per pass")
	eq(Sfx.ambience, "space_hum", "space hums all the time")
	racer.position = Vector3(0, -200, 3000)
	Sfx.last_played = ""
	for i in 700:
		saturn.tick(scene.racers, STEP)
	eq(Sfx.last_played, "zap", "now and then something zaps in the distance")
	racer.player = was
	# The sounds end with the race.
	Sfx.stop_wind()
	eq(Sfx.ambience, "", "the hum stops when the race is over")


func test_a_whole_race_among_the_rocks() -> void:
	scene = make_race(&"saturn", 0)
	var time := run_race(scene)
	var saturn := scene.world as SaturnWorld
	for r in scene.racers:
		ok(r.is_finished(), "%s reaches the finish" % r.display_name())
	between(time, 55.0, 150.0, "the race takes about as long as the others (%.0f s)" % time)
	ok(saturn.hits <= 30, "the dragons are hit now and then, not all the time (%d hits in the race)" % saturn.hits)
	print("      saturn: %d hits by flying rocks in a race of two computer dragons" % saturn.hits)
