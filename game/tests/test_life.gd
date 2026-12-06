extends TestSuite
## Version 1.20: the castle is the track of Burg Drachenfels (BG-01 to BG-03), and every track has
## moving background life that fits its theme (LF-01 to LF-06).

## The kinds every track must show.
const EXPECTED := {
	&"medieval": [&"guard", &"person", &"cart", &"rider", &"sheep", &"bird"],
	&"scifi": [&"hovercar", &"transport", &"drone"],
	&"berlin": [&"car", &"bus", &"person", &"boat", &"bird"],
	&"silvester": [&"lantern", &"sleigh", &"car", &"bird", &"bat"],
	&"volcano": [&"pterosaur", &"phoenix", &"bird", &"sailboat"],
	&"clouds": [&"unicorn", &"bird", &"airship"],
	&"deathstar": [&"fighter", &"shuttle", &"droid"],
	&"pigeons": [&"car", &"bus", &"person"],
	&"ice": [&"polar_bear", &"penguin", &"bird"],
	&"saturn": [&"rock", &"drone"],
}

var world: WorldBase
var path: TrackPath
var def: TrackDefinition
var life: Life


func after_each() -> void:
	_drop()
	if life != null:
		life.free()
		life = null
	Life.enabled = true


func _drop() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null


func _build(id: StringName) -> void:
	_drop()
	def = Tracks.by_id(id)
	path = TrackPath.new()
	path.build(def.control_points)
	world = def.world_script.new()
	world.path = path
	world.def = def
	add_child(world)
	world.build()


func _obstacle_count() -> int:
	var n := 0
	for key in world._obstacles:
		n += (world._obstacles[key] as Array).size()
	return n


# ---------------------------------------------------------------- The building blocks

func test_things_travel_along_their_lane() -> void:
	life = Life.new()
	var from := Vector3(10, 5, 0)
	var to := Vector3(110, 5, 0)
	life.lane(&"car", from, to, 6, 10.0)
	eq(life.count(), 6, "six cars")
	eq(life.count(&"car"), 6, "counted by kind")
	eq(life.count(&"bus"), 0, "and no bus")
	for i in life.count():
		var t: Dictionary = life.things[i]
		var lap := 1.0 / float(t["speed"])
		between(lap, 100.0 / 12.01, 100.0 / 7.99, "car %d needs about ten seconds for 100 m (%.1f s)" % [i, lap])
		for time: float in [0.0, 1.7, 33.3, 120.0]:
			var p := life.position_of(i, time)
			near(p.y, 5.0, 0.001, "it stays at the height of the lane")
			near(p.z, 0.0, 0.001, "and on its line")
			between(p.x, 10.0, 110.0, "between start and end")
		var p0 := life.position_of(i, 3.0)
		var p1 := life.position_of(i, 3.0 + lap * 0.25)
		near(fposmod(p1.x - p0.x, 100.0), 25.0, 0.01, "it moves towards the end and begins again at the start")
		near(life.position_of(i, 3.0 + lap).distance_to(p0), 0.0, 0.01, "after one lap it is where it was")
	# The cars are spread along the lane, not bunched.
	var starts: Array[float] = []
	for t in life.things:
		starts.append(t["start"])
	starts.sort()
	for i in starts.size():
		between(starts[i], i / 6.0, (i + 1) / 6.0, "car %d starts in its own sixth of the lane" % i)


func test_lane_options() -> void:
	life = Life.new()
	var tints := [Color(1, 0, 0), Color(0, 0, 1)]
	life.lane(&"car", Vector3(0, 0, 0), Vector3(0, 0, -200), 10, 10.0,
			{"back": true, "side": 3.0, "spread": 1.0, "size": Vector2(1.5, 2.0), "tints": tints})
	eq(life.count(), 10, "back: the ten cars are shared between both directions")
	var there := 0
	for t in life.things:
		var from: Vector3 = t["from"]
		var to: Vector3 = t["to"]
		var north := to.z < from.z
		if north:
			there += 1
		# Driving north (-z) the right-hand side is +x; oncoming traffic is on the other side.
		between(from.x * (1.0 if north else -1.0), 2.0, 4.0, "every car keeps to the right (%.1f)" % from.x)
		near(from.x, to.x, 0.001, "and drives straight")
		between(t["size"], 1.5, 2.0, "size in the range")
		var c: Color = t["tint"]
		ok(is_equal_approx(c.r + c.b, 1.0) and is_zero_approx(c.g), "a color from the list")
		near(c.a, 1.0, 0.001, "no glow unless asked for")
	eq(there, 5, "five each way")
	var before := life.count()
	life.lane(&"car", Vector3.ZERO, Vector3(0.5, 0, 0), 5, 10.0)
	life.lane(&"car", Vector3.ZERO, Vector3(50, 0, 0), 0, 10.0)
	eq(life.count(), before, "a lane without length or without things adds nothing")
	life.lane(&"phoenix", Vector3.ZERO, Vector3(50, 0, 0), 1, 10.0, {"glow": 0.75})
	near((life.things[before]["tint"] as Color).a, 0.25, 0.001, "glow is handed to the shader in the alpha of the color")


func test_things_circle_around_their_centre() -> void:
	life = Life.new()
	var centre := Vector3(100, 50, -30)
	life.circle(&"bird", centre, 40.0, 12, 10.0, {"spread": 0.25, "height": 10.0})
	life.circle(&"airship", centre, 40.0, 3, 10.0, {"spread": 0.0, "height": 0.0, "dir": -1.0})
	eq(life.count(&"bird"), 12, "twelve birds")
	var left := 0
	for i in life.count():
		var t: Dictionary = life.things[i]
		var is_bird: bool = t["kind"] == &"bird"
		var radius: float = t["radius"]
		if is_bird:
			between(radius, 30.0, 50.0, "the radii differ by the spread")
			between((t["centre"] as Vector3).y, 45.0, 55.0, "the heights too")
			if t["speed"] < 0.0:
				left += 1
		else:
			near(radius, 40.0, 0.001, "without spread all fly the same circle")
			ok(t["speed"] < 0.0, "in the direction asked for")
		between(absf(t["speed"]) * radius, 7.99, 12.01, "about 10 m/s along the circle")
		for time: float in [0.0, 2.5, 77.0]:
			var p := life.position_of(i, time)
			var flat := Vector2(p.x - centre.x, p.z - centre.z).length()
			near(flat, radius, 0.01, "it keeps its distance to the centre")
			ok(absf(p.y - (t["centre"] as Vector3).y) <= radius * float(t["rise"]) + 0.001, "and rises and sinks only a little")
		var turn := TAU / absf(t["speed"])
		near(life.position_of(i, 4.0 + turn).distance_to(life.position_of(i, 4.0)), 0.0, 0.02, "after one round it is where it was")
		ok(life.position_of(i, 4.0 + turn * 0.5).distance_to(life.position_of(i, 4.0)) > radius * 1.9, "after half a round it is on the other side")
	between(left, 1, 11, "birds circle in both directions (%d of 12 to the left)" % left)
	near(life.things[12]["rise"], 0.0, 0.0001, "an airship flies level")
	ok(life.things[0]["rise"] > 0.0, "a bird rises and sinks")


func test_the_copies_are_drawn_in_groups() -> void:
	life = Life.new()
	add_child(life)
	life.night = 0.2
	life.lane(&"car", Vector3(0, 0, 0), Vector3(100, 0, 0), 5, 10.0)
	life.lane(&"car", Vector3(0, 0, 50), Vector3(100, 0, 50), 4, 10.0, {"size": Vector2(2.0, 2.0)})
	life.lane(&"person", Vector3(0, 0, 0), Vector3(0, 0, 80), 7, 1.4)
	life.circle(&"bird", Vector3(0, 60, 0), 30.0, 9, 10.0)
	ok(not life.committed and life.get_child_count() == 0, "nothing is built before commit()")
	life.commit()
	life.commit()
	ok(life.committed, "committed")
	eq(life.get_child_count(), 3, "one group per kind and way of moving (cars, people, birds)")
	var total := 0
	for c in life.get_children():
		var group := c as MultiMeshInstance3D
		ok(group != null, "a group of copies (%s)" % c.name)
		total += group.multimesh.instance_count
		eq(group.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % c.name)
		var mat := group.material_override as ShaderMaterial
		var wanted := "circler.gdshader" if String(c.name).begins_with("bird") else "mover.gdshader"
		ok(mat != null and mat.shader.resource_path.ends_with(wanted), "%s moves in the shader %s" % [c.name, wanted])
		near(mat.get_shader_parameter("self_glow"), 0.2, 0.0001, "the light of the night is set")
		ok(group.custom_aabb.size.length() > 60.0, "its box covers the whole way, so it is not culled early")
	eq(total, life.count(), "every thing has its copy")
	var cars := life.get_node("car_0") as MultiMeshInstance3D
	eq(cars.multimesh.instance_count, 9, "both lanes of cars share one group")
	# What the shader gets per copy (it cannot be read back from the graphics card in a test run).
	var data := life.data_of(0)
	near(data.r, 100.0, 0.01, "the shader gets the length of the lane")
	near(life.data_of(5).r, 50.0, 0.01, "in units of the model: half for a car of double size")
	near(data.g, life.things[0]["speed"], 0.0001, "the laps per second")
	near(data.b, life.things[0]["start"], 0.0001, "and where the car starts")
	var bird := life.data_of(16)
	near(bird.r, life.things[16]["radius"], 0.001, "a bird: the radius of its circle")
	near(bird.g, life.things[16]["speed"], 0.0001, "and its angular speed")
	var birds := life.get_node("bird_1") as MultiMeshInstance3D
	near(birds.material_override.get_shader_parameter("flap"), Life.KINDS[&"bird"]["flap"], 0.0001, "birds beat their wings")
	var people := life.get_node("person_0") as MultiMeshInstance3D
	ok(people != null and life.data_of(9).a > 0.0, "walkers bob")
	near(data.a, 0.0, 0.0001, "cars do not")


func test_shapes() -> void:
	for kind: StringName in Life.KINDS:
		var mesh := Life.mesh(kind)
		ok(mesh != null and mesh.get_surface_count() == 1, "%s has a shape" % kind)
		var box := mesh.get_aabb()
		between(box.size.length(), 0.8, 40.0, "%s: sensible size (%.1f m)" % [kind, box.size.length()])
		ok(box.size.z >= box.size.x * 0.25, "%s: it faces along z" % kind)
		eq(Life.mesh(kind), mesh, "%s: the shape is built once" % kind)
	for kind: StringName in [&"bird", &"bat", &"phoenix", &"pterosaur", &"unicorn"]:
		ok(float(Life.KINDS[kind].get("flap", 0.0)) > 0.0, "%s beats its wings" % kind)
		ok(Life.mesh(kind).get_aabb().size.x > Life.mesh(kind).get_aabb().size.y, "%s: the wings reach sideways" % kind)
	for kind: StringName in [&"person", &"guard", &"lantern", &"sheep"]:
		ok(float(Life.KINDS[kind].get("step", 0.0)) > 0.0, "%s bobs while walking" % kind)
		near(Life.mesh(kind).get_aabb().position.y, 0.0, 0.05, "%s stands on the ground" % kind)


# ---------------------------------------------------------------- The worlds

func test_every_track_has_life_that_fits() -> void:
	for t in Tracks.all():
		ok(EXPECTED.has(t.id), "'%s': the test knows what should live here" % t.id)
		_build(t.id)
		var n := "'%s'" % t.id
		ok(world.life != null and world.life.committed, n + ": the world has life")
		if world.life == null:
			continue
		ok(world.life.count() >= 100, n + ": many things move (%d)" % world.life.count())
		ok(world.life.count() <= 2500, n + ": but not more than the graphics card draws in passing (%d)" % world.life.count())
		for kind: StringName in EXPECTED.get(t.id, []):
			ok(world.life.count(kind) >= 2, n + ": %s (%d)" % [kind, world.life.count(kind)])
		var copies := 0
		for c in world.life.get_children():
			copies += (c as MultiMeshInstance3D).multimesh.instance_count
		eq(copies, world.life.count(), n + ": everything is drawn")
		ok(world.life.get_child_count() <= 12, n + ": in few groups (%d)" % world.life.get_child_count())
		for kind in world.life.kinds():
			ok(Life.KINDS.has(kind), n + ": '%s' is a known kind" % kind)
		# Life near the track: something moves within 150 m of the course.
		var near_track := 0
		for i in world.life.count():
			var p := world.life.position_of(i, 0.0)
			if path.clearance(p.x, p.z).x < 150.0:
				near_track += 1
		ok(near_track >= 40, n + ": life can be seen from the track (%d things within 150 m)" % near_track)
		for i in range(0, world.life.count(), 7):
			finite(world.life.position_of(i, 12.3), n + ": position of thing %d" % i)
		print("      life %-10s %4d things in %2d groups: %s" % [t.id, world.life.count(), world.life.get_child_count(), ", ".join(world.life.kinds())])


func test_life_is_scenery_and_can_be_left_out() -> void:
	for id: StringName in [&"medieval", &"pigeons", &"scifi"]:
		_build(id)
		var with_life := _obstacle_count()
		var children := world.get_child_count()
		ok(world.life.count() > 0, "'%s' has life" % id)
		Life.enabled = false
		_build(id)
		eq(_obstacle_count(), with_life, "'%s': the life adds no obstacle" % id)
		ok(world.life != null and world.life.count() == 0, "'%s': with --no-life nothing moves" % id)
		eq(world.life.get_child_count(), 0, "'%s': and nothing is drawn" % id)
		eq(world.get_child_count(), children, "'%s': the rest of the world is the same" % id)
		Life.enabled = true


func test_walkers_and_vehicles_are_on_the_ground() -> void:
	# On hilly ground the lanes follow the terrain in pieces.
	for id: StringName in [&"medieval", &"silvester", &"deathstar"]:
		_build(id)
		var checked := 0
		var worst := 0.0
		var where := ""
		for i in world.life.count():
			var t: Dictionary = world.life.things[i]
			if t["way"] != Life.LANE or not (t["kind"] in [&"person", &"lantern", &"cart", &"sleigh", &"car", &"sheep", &"rider", &"droid"]):
				continue
			var from: Vector3 = t["from"]
			var to: Vector3 = t["to"]
			if id == &"medieval" and absf(from.x) < MedievalWorld.WALL + 2.0 and absf(from.z) < MedievalWorld.WALL + 2.0:
				continue
			for k: float in [0.0, 0.5, 1.0]:
				var p := from.lerp(to, k)
				if absf(p.y - world.height_at(p.x, p.z)) > worst:
					worst = absf(p.y - world.height_at(p.x, p.z))
					where = "%s from %s to %s" % [t["kind"], from, to]
			checked += 1
		ok(checked >= 30, "'%s': walkers and vehicles on the ground (%d)" % [id, checked])
		ok(worst < 1.6, "'%s': none floats or sinks (largest gap %.2f m: %s)" % [id, worst, where])


func test_vehicles_keep_to_the_streets() -> void:
	# Flying cars between the towers of Neonstadt, cars between the blocks of Taubenstadt.
	for id: StringName in [&"scifi", &"pigeons"]:
		_build(id)
		var inside := 0
		var checked := 0
		for i in world.life.count():
			var t: Dictionary = world.life.things[i]
			if not (t["kind"] in [&"hovercar", &"transport", &"car", &"bus"]):
				continue
			for k in 12:
				var p := (t["from"] as Vector3).lerp(t["to"], k / 11.0)
				p.y = maxf(p.y, 3.0)
				checked += 1
				if not world.push_out(p, 0.5).is_equal_approx(p):
					inside += 1
		ok(checked >= 1000, "'%s': vehicles checked along their lanes (%d places)" % [id, checked])
		eq(inside, 0, "'%s': no vehicle drives through a building" % id)


func test_neonstadt_has_traffic_lanes_in_the_air() -> void:
	_build(&"scifi")
	var levels := {}
	var both := {}
	for t in world.life.things:
		if t["kind"] != &"hovercar":
			continue
		var from: Vector3 = t["from"]
		var to: Vector3 = t["to"]
		near(from.y, to.y, 0.001, "a lane keeps its height")
		ok(from.y >= 60.0, "the lanes lie in the air (%.0f m)" % from.y)
		ok(from.distance_to(to) > 1500.0, "and cross the whole city")
		levels[int(round(from.y))] = true
		both[signf(to.x - from.x) + 2.0 * signf(to.z - from.z)] = true
	ok(world.life.count(&"hovercar") >= 400, "many flying cars (%d)" % world.life.count(&"hovercar"))
	ok(levels.size() >= 6, "on several levels (%d heights)" % levels.size())
	eq(both.size(), 4, "in all four directions")
	ok(world.life.count(&"drone") >= 30, "drones circle the central tower (%d)" % world.life.count(&"drone"))


func test_castle_life() -> void:
	_build(&"medieval")
	var walk := MedievalWorld.CASTLE_Y + 13.0
	var on_walls := 0
	var in_yard := 0
	for t in world.life.things:
		if t["way"] != Life.LANE:
			continue
		var from: Vector3 = t["from"]
		if t["kind"] == &"guard" and is_equal_approx(from.y, walk):
			on_walls += 1
			near(maxf(absf(from.x), absf(from.z)), MedievalWorld.WALL, 0.01, "a guard walks on top of a wall")
		if t["kind"] == &"person" and absf(from.x) < MedievalWorld.WALL and absf(from.z) < MedievalWorld.WALL:
			in_yard += 1
	ok(on_walls >= 25, "guards on all four walls (%d)" % on_walls)
	ok(in_yard >= 40, "people in the courtyard (%d)" % in_yard)
	var ravens := 0
	for t in world.life.things:
		if t["way"] == Life.CIRCLE and (t["centre"] as Vector3).y > MedievalWorld.CASTLE_Y + 30.0 \
				and Vector2((t["centre"] as Vector3).x, (t["centre"] as Vector3).z).length() < 150.0:
			ravens += 1
	ok(ravens >= 40, "ravens around the towers (%d)" % ravens)


# ---------------------------------------------------------------- Burg Drachenfels: the castle is the track

func test_the_castle_lap_leads_through_and_around_the_castle() -> void:
	_build(&"medieval")
	var wall := MedievalWorld.WALL
	var yard_y := MedievalWorld.CASTLE_Y
	var inside := 0
	var close := 0
	var count := 0
	var lowest_inside := 1e9
	var highest_inside := -1e9
	var through_gate := false
	var along_west := 0
	var turned := 0.0
	var last_angle := 0.0
	var was_inside := false
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		count += 1
		var is_inside := absf(p.x) < wall and absf(p.z) < wall
		if Vector2(p.x, p.z).length() < 240.0:
			close += 1
		if is_inside:
			inside += 1
			lowest_inside = minf(lowest_inside, p.y)
			highest_inside = maxf(highest_inside, p.y)
			var angle := atan2(p.z, p.x)
			if was_inside:
				turned += angle_difference(last_angle, angle)
			last_angle = angle
		was_inside = is_inside
		if absf(p.z - wall) < 3.0 and absf(p.x) < MedievalWorld.GATE_HALF - 10.0 and p.y < yard_y + 40.0:
			through_gate = true
		if p.x < -wall - 20.0 and p.x > -wall - 75.0 and absf(p.z) < wall:
			along_west += 1
		s += 4.0
	ok(through_gate, "the lap leads through the Drachentor, below its bridge")
	ok(float(inside) / count > 0.3, "more than a third of the lap lies inside the walls (%d %%)" % (inside * 100 / count))
	ok(float(close) / count > 0.8, "nearly all of it within 240 m of the keep (%d %%)" % (close * 100 / count))
	ok(lowest_inside < yard_y + 24.0, "low through the courtyard (%.0f m above its floor)" % (lowest_inside - yard_y))
	ok(highest_inside > yard_y + 70.0, "and up to the height of the big tower (%.0f m)" % (highest_inside - yard_y))
	ok(absf(turned) > TAU * 1.4, "around the keep one and a half times or more (%.2f turns)" % (absf(turned) / TAU))
	ok(along_west * 4.0 > wall * 1.5, "along the outside of the west wall (%d m)" % (along_west * 4))
	eq(def.laps, 3, "three laps")
	ok(def.description.contains("Drachentor"), "the description names the gate")


func test_the_castle_can_be_flown_through() -> void:
	_build(&"medieval")
	var wall := MedievalWorld.WALL
	var y0 := MedievalWorld.CASTLE_Y
	var free := [
		[Vector3(0, y0 + 24.0, wall), "the opening of the Drachentor"],
		[Vector3(-60, y0 + 22.0, 0), "the courtyard west of the keep"],
		[Vector3(0, y0 + 22.0, -60), "the courtyard north of the keep"],
		[Vector3(60, y0 + 40.0, 0), "the courtyard east of the keep"],
		[Vector3(-130, y0 + 26.0, 0), "the air outside the west wall"],
		[Vector3(-50, y0 + 34.0, -wall), "the air above the north wall"],
	]
	for f: Array in free:
		var p: Vector3 = f[0]
		ok(world.push_out(p, 15.0).is_equal_approx(p), "free for a dragon: %s" % f[1])
	var solid := [
		[Vector3(-60, y0 + 6.0, -wall), "the north wall"],
		[Vector3(wall, y0 + 6.0, 30), "the east wall"],
		[Vector3(60, y0 + 6.0, wall), "the south wall beside the gate"],
		[Vector3(0, y0 + 56.0, wall), "the bridge of the Drachentor"],
		[Vector3(MedievalWorld.GATE_HALF + 10.0, y0 + 40.0, wall), "a tower of the Drachentor"],
		[Vector3(wall, y0 + 20.0, wall), "a corner tower"],
		[Vector3(0, y0 + 20.0, 0), "the keep"],
		[Vector3(0, y0 + 60.0, 0), "the big tower"],
		[Vector3(-78, y0 + 8.0, 66), "the great hall"],
	]
	for f: Array in solid:
		var p: Vector3 = f[0]
		ok(not world.push_out(p, 2.0).is_equal_approx(p), "an obstacle: %s" % f[1])
	# The hill is flat under the whole castle, and the forest keeps out of it.
	for corner: Vector2 in [Vector2(wall, wall), Vector2(-wall, wall), Vector2(wall, -wall), Vector2(-wall, -wall), Vector2(0, 148)]:
		near(world.height_at(corner.x, corner.y), y0, 0.01, "the hilltop is flat at %s" % corner)
	ok(world.height_at(0, 300) < y0 - 20.0, "and falls away outside")
