extends TestSuite
## The tracks from version 1.3: Todesstern (S-20 to S-23) and Taubenstadt (S-24, S-25).
## The general checks (course clear, race at every difficulty level) run for
## every track in test_tracks and test_worlds.

var world: WorldBase
var path: TrackPath
var def: TrackDefinition


func after_each() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null


func _build(id: StringName) -> void:
	def = Tracks.by_id(id)
	path = TrackPath.new()
	path.build(def.control_points)
	world = def.world_script.new()
	world.path = path
	world.def = def
	add_child(world)
	world.build()


func _environment() -> Environment:
	for c in world.get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment
	return null


# ---------------------------------------------------------------- Todesstern

func test_deathstar_is_listed() -> void:
	var t := Tracks.by_id(&"deathstar")
	eq(t.id, &"deathstar", "the track exists")
	eq(t.display_name, "Todesstern", "it is called Todesstern")
	eq(t.theme, "Star Wars", "theme Star Wars")
	eq(t.laps, 1, "one long lap")


func test_deathstar_is_big_and_gloomy() -> void:
	_build(&"deathstar")
	ok(DeathStarWorld.R >= 2500.0, "the sphere is huge (radius %d m)" % int(DeathStarWorld.R))
	# The surface is curved: 1 km away it lies much lower.
	near(DeathStarWorld.sphere_y(0, 0), 0.0, 0.001, "the highest point is in the middle")
	ok(DeathStarWorld.sphere_y(1000, 0) < -120.0, "at the horizon the sphere visibly drops away")
	near(DeathStarWorld.normal_at(0, 0).dot(Vector3.UP), 1.0, 0.001, "in the middle, up points upwards")
	ok(DeathStarWorld.normal_at(1000, 0).x > 0.3, "at the edge the surface tilts")
	var env := _environment()
	ok(env != null, "the world has an environment")
	var sky_mat := env.sky.sky_material as ShaderMaterial
	var top: Color = sky_mat.get_shader_parameter("top_color")
	ok(top.v < 0.05, "the sky is black (outer space)")
	ok(float(sky_mat.get_shader_parameter("star_amount")) >= 1.0, "with stars")
	ok(env.ambient_light_energy <= 0.7, "little ambient light: it looks gloomy")
	ok(world.get_child_count() >= 12, "many superstructures and fixtures (%d parts)" % world.get_child_count())


func test_deathstar_crosses_the_equator_trench_twice() -> void:
	_build(&"deathstar")
	var crossings := 0
	var lowest_over_trench := 1e9
	var s := 0.0
	var prev := path.pos_at(0.0).z - DeathStarWorld.EQUATOR_Z
	while s < path.length:
		s += 4.0
		var p := path.pos_at(s)
		var side := p.z - DeathStarWorld.EQUATOR_Z
		if signf(side) != signf(prev):
			crossings += 1
		prev = side
		if DeathStarWorld.in_equator(p.z):
			lowest_over_trench = minf(lowest_over_trench, p.y - DeathStarWorld.sphere_y(p.x, p.z))
	eq(crossings, 2, "the course crosses the equator trench twice")
	ok(lowest_over_trench > 25.0, "and flies over the trench while doing so (%.0f m above the surface)" % lowest_over_trench)
	near(world.height_at(0.0, DeathStarWorld.EQUATOR_Z), DeathStarWorld.sphere_y(0.0, DeathStarWorld.EQUATOR_Z) - DeathStarWorld.EQUATOR_DEPTH, 0.01, "the equator trench is deep")
	ok(DeathStarWorld.EQUATOR_HALF * 2.0 >= 100.0, "and wide (%d m)" % int(DeathStarWorld.EQUATOR_HALF * 2.0))
	# It runs all around the star: present at every point along x.
	for x: float in [-1500.0, -400.0, 0.0, 900.0, 1500.0]:
		ok(world.height_at(x, DeathStarWorld.EQUATOR_Z) < DeathStarWorld.sphere_y(x, DeathStarWorld.EQUATOR_Z) - 50.0, "trench at x = %d" % int(x))


func test_deathstar_trench_run_and_exhaust_port() -> void:
	_build(&"deathstar")
	var in_trench_metres := 0.0
	var nearest_port := 1e9
	var height_over_port := 0.0
	var too_tight := 0
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		if DeathStarWorld.in_trench(p.x, p.z) and p.y < DeathStarWorld.sphere_y(p.x, p.z) - 5.0:
			in_trench_metres += 4.0
			# The flight corridor fits between the trench walls.
			if absf(p.x - DeathStarWorld.TRENCH_X) + def.gate_radius * 1.25 + 3.0 >= DeathStarWorld.TRENCH_HALF + 1.0:
				too_tight += 1
		var d := Vector2(p.x - DeathStarWorld.PORT.x, p.z - DeathStarWorld.PORT.z).length()
		if d < nearest_port:
			nearest_port = d
			height_over_port = p.y - world.height_at(p.x, p.z)
		s += 4.0
	ok(in_trench_metres > 350.0, "the course leads a long way through the narrow trench (%d m)" % int(in_trench_metres))
	eq(too_tight, 0, "in the trench there is room between the walls even for the big rings (Schwer)")
	ok(nearest_port < 8.0, "and exactly over the exhaust port (%.1f m off the centre)" % nearest_port)
	between(height_over_port, 15.0, 55.0, "closely over it, so that you can look inside")
	ok(DeathStarWorld.PORT_RADIUS >= 15.0, "the port is big enough to be seen (radius %d m)" % int(DeathStarWorld.PORT_RADIUS))
	ok(DeathStarWorld.in_trench(DeathStarWorld.PORT.x, DeathStarWorld.PORT.z), "it lies in the floor of the narrow trench")


func test_deathstar_superlaser_dish() -> void:
	_build(&"deathstar")
	var centre := DeathStarWorld.DISH
	ok(world.height_at(centre.x, centre.z) < DeathStarWorld.sphere_y(centre.x, centre.z) - 80.0, "the superlaser dish is a deep hollow")
	near(world.height_at(centre.x + DeathStarWorld.DISH_RADIUS + 5.0, centre.z), DeathStarWorld.sphere_y(centre.x + DeathStarWorld.DISH_RADIUS + 5.0, centre.z), 0.01, "outside it the surface is smooth")
	var deepest := 0.0
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		if DeathStarWorld.in_dish(p.x, p.z):
			deepest = minf(deepest, p.y - DeathStarWorld.sphere_y(p.x, p.z))
		s += 4.0
	ok(deepest < -15.0, "the course dips into the dish (%.0f m below the surface)" % deepest)


# ---------------------------------------------------------------- Taubenstadt

func test_pigeon_city_is_listed() -> void:
	var t := Tracks.by_id(&"pigeons")
	eq(t.id, &"pigeons", "the track exists")
	eq(t.display_name, "Taubenstadt", "it is called Taubenstadt")
	eq(t.laps, 2, "two laps")


func test_pigeon_city_has_many_pigeons() -> void:
	_build(&"pigeons")
	var city := world as PigeonWorld
	ok(city.flying_pigeons >= 800, "a great many pigeons fly through the air (%d)" % city.flying_pigeons)
	ok(city.sitting_pigeons >= 200, "more sit on the square and at the fountain (%d)" % city.sitting_pigeons)
	var node := world.get_node_or_null("Pigeons") as MultiMeshInstance3D
	ok(node != null, "the pigeons are built as one flock object (one draw call)")
	if node != null:
		eq(node.multimesh.instance_count, city.flying_pigeons + city.sitting_pigeons, "all pigeons are in the flock object")
		var mat := node.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		ok(mat != null and mat.shader.resource_path.ends_with("pigeon.gdshader"), "they fly and flap in the shader")
	# The flocks circle in the air, many of them along the track.
	ok(city.flocks.size() >= 40, "many flocks (%d)" % city.flocks.size())
	var near_track := 0
	var too_low := 0
	for f in city.flocks:
		if f.y < 10.0 or f.w < 15.0:
			too_low += 1
		if path.clearance(f.x, f.z).x < 60.0:
			near_track += 1
	eq(too_low, 0, "all flocks circle in the air on wide orbits")
	ok(near_track >= 25, "many flocks circle along the track (%d)" % near_track)


func test_pigeon_city_market_and_fountain_in_the_middle() -> void:
	_build(&"pigeons")
	var city := world as PigeonWorld
	ok(city.stalls >= 40, "a big market (%d stalls)" % city.stalls)
	ok(PigeonWorld.FOUNTAIN_RADIUS >= 25.0, "a big fountain (basin %d m in diameter)" % int(PigeonWorld.FOUNTAIN_RADIUS * 2.0))
	ok(PigeonWorld.PLAZA_RADIUS >= 120.0, "on a big square in the city centre")
	# The track leads over the fountain twice - at two heights.
	var heights: Array[float] = []
	var s := 0.0
	var was_near := false
	var best := 1e9
	var best_y := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		var d := Vector2(p.x, p.z).length()
		if d < 40.0:
			was_near = true
			if d < best:
				best = d
				best_y = p.y
		elif was_near:
			heights.append(best_y)
			was_near = false
			best = 1e9
		s += 3.0
	eq(heights.size(), 2, "the track leads over the fountain twice")
	if heights.size() == 2:
		ok(absf(heights[0] - heights[1]) > 2.0 * def.gate_radius + 6.0, "at two heights (%d m and %d m)" % [int(heights[0]), int(heights[1])])
		ok(minf(heights[0], heights[1]) > 21.0 + def.gate_radius + 4.0, "the low flyover is above the water jet")
	# Above the market the airspace is clear, next to it stand houses.
	var over_market := world.push_out(Vector3(70, 30, 0), 4.0)
	ok(over_market.is_equal_approx(Vector3(70, 30, 0)), "above the market stalls the airspace is clear")
	ok(not world.push_out(Vector3(0, 10, 0), 4.0).is_equal_approx(Vector3(0, 10, 0)), "the fountain itself is an obstacle")


func test_pigeon_city_is_a_big_city() -> void:
	_build(&"pigeons")
	var houses := 0
	for c in world.get_children():
		if c is MultiMeshInstance3D and c.name != "Pigeons":
			houses += (c as MultiMeshInstance3D).multimesh.instance_count
	ok(houses >= 1500, "a big city with a great many houses (%d components)" % houses)
	ok(not world.push_out(Vector3(PigeonWorld.TOWN_HALL.x, 60, PigeonWorld.TOWN_HALL.z - 6.0), 4.0).is_equal_approx(Vector3(PigeonWorld.TOWN_HALL.x, 60, PigeonWorld.TOWN_HALL.z - 6.0)), "the town hall tower rises high")
