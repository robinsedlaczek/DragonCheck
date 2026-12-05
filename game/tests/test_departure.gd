extends TestSuite
## House of the riders on the dragon meadow with its chimney, the riders in front of it and
## their visits to the dragons, and the start sequence: walking to the dragons, mounting, flying off.

var world: MeadowWorld
var departure: Departure


func after_each() -> void:
	if departure != null:
		departure.get_parent().remove_child(departure)
		departure.free()
		departure = null
	if world != null:
		remove_child(world)
		world.free()
		world = null
	Game.close_current()
	Game.opts.erase("meadow-seed")
	Game.opts.erase("king")
	Game.opts["no-intro"] = "1"
	Game.vr_active = false
	Game.mode = Game.Mode.SINGLE
	Game.dragon_ids = [&"ember", &"azur"] as Array[StringName]
	Game.track_id = &"medieval"
	Players.assign(1)


func _build(king: String = "0") -> void:
	Game.opts["meadow-seed"] = "5"
	Game.opts["king"] = king
	seed(5)
	world = MeadowWorld.new()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(world)
	world.build()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _start(ids: Array[StringName]) -> void:
	departure = Departure.new()
	departure.process_mode = Node.PROCESS_MODE_DISABLED
	world.add_child(departure)
	departure.setup(world, ids)


## Lets the sequence run (riders and dragons animate along).
func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds and departure.phase != Departure.Phase.DONE:
		departure._process(TestSuite.STEP)
		for r in departure.riders:
			r._animate(TestSuite.STEP)
		t += TestSuite.STEP


# ---------------------------------------------------------------- house

func test_house_stands_left_of_the_stable() -> void:
	_build()
	var house := MeadowWorld.RIDERS_HOUSE
	var size := MeadowWorld.RIDERS_HOUSE_SIZE
	var stable := MeadowWorld.STABLE
	var stable_size := MeadowWorld.STABLE_SIZE
	# The menu camera looks from +z towards -z, so "left" is the side of smaller x.
	var house_right := house.x + size.z * 0.5
	var stable_left := stable.x - stable_size.x * 0.5
	ok(house_right < stable_left, "the house stands to the left of the dragon stable")
	between(stable_left - house_right, 1.5, 12.0, "right next to it, with a gap between the two")
	ok(absf(house.z - stable.z) < stable_size.z * 0.5, "side by side with the stable, not in front of or behind it")
	ok(house.length() < MeadowWorld.FENCE_RADIUS - 15.0, "on the dragon meadow, inside the fence")
	ok(_flat(house, MeadowWorld.POND) > MeadowWorld.POND_RADIUS + size.z * 0.5, "not in the lake")
	# The village houses are 8 to 11 m deep, 10 to 15 m long and 4.4 or 7.4 m high.
	ok(size.x > 11.0 and size.z > 15.0, "somewhat larger than the village houses")
	ok(size.x < 11.0 * 1.4 and size.z < 15.0 * 1.4 and size.y < 7.4, "but not much larger")
	# The door side faces the meadow and the menu camera.
	var front := MeadowWorld.riders_house_basis().x
	ok(front.dot(Vector3(0, 0, 1)) > 0.95, "the door faces the meadow, towards the camera")
	ok(world.riders_door().z > house.z, "the door is on the side towards the meadow")
	# The dragons walk around the house.
	var blocked := false
	for b in world.blocks():
		if _flat(b, house) < 1.0 and b.y >= size.z * 0.5:
			blocked = true
	ok(blocked, "the house is an obstacle for the walking dragons")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var inside := 0
	for i in 200:
		var spot := world.random_spot(rng)
		if absf(spot.x - house.x) < size.z * 0.5 + 1.0 and absf(spot.z - house.z) < size.x * 0.5 + 1.0:
			inside += 1
	eq(inside, 0, "no dragon is sent to a spot inside the house")
	for tree in MeadowWorld.TREE_SPOTS:
		ok(absf(tree.x - house.x) > size.z * 0.5 + 2.0 or absf(tree.z - house.z) > size.x * 0.5 + 2.0, "no tree stands in the house")


func test_house_colors_door_windows_and_lettering() -> void:
	_build()
	var roof := world.get_node("RidersHouseRoof") as MeshInstance3D
	var walls := world.get_node("RidersHouseWalls") as MeshInstance3D
	var door := world.get_node("RidersHouseDoor") as MeshInstance3D
	ok(roof != null and walls != null and door != null and world.get_node_or_null("RidersHouseWindows") != null, "roof, walls, door and windows exist")
	var roof_color: Color = (roof.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("color_a")
	ok(roof_color.b > roof_color.r + 0.3 and roof_color.b > roof_color.g + 0.2, "the roof is blue")
	# Plain white, or (from the graphics level "Hoch" on) photographed plaster tinted white.
	var wall_material := walls.mesh.surface_get_material(0)
	var wall_color: Color = (wall_material as StandardMaterial3D).albedo_color if wall_material is StandardMaterial3D else (wall_material as ShaderMaterial).get_shader_parameter("color_a")
	ok(wall_color.r > 0.9 and wall_color.g > 0.9 and wall_color.b > 0.88, "the walls are white")
	var door_color: Color = (door.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("color_a")
	ok(door_color.r > door_color.g + 0.1 and door_color.g > door_color.b + 0.08 and door_color.r < 0.7, "the door is brown wood")
	var sign_node := world.get_node("RidersHouseSign") as MeshInstance3D
	var text := sign_node.mesh as TextMesh
	eq(text.text, "Berenike und Antonia", "above the door it says 'Berenike und Antonia'")
	var font := text.font as SystemFont
	ok(font.font_names[0] == "Segoe Script" and font.font_names.size() >= 5, "in a flowing script font, with fallbacks for other computers")
	var mat := sign_node.material_override as ShaderMaterial
	ok(mat.shader.resource_path.ends_with("rust.gdshader"), "the letters are rusty")
	between(float(mat.get_shader_parameter("amount")), 0.15, 0.6, "a little rusty, not rusted through")
	var door_pos := world.riders_door()
	ok(sign_node.position.y > door_pos.y + 3.5, "the lettering is above the door")
	ok(_flat(sign_node.position, door_pos) < 1.0, "centered over it")
	var width := text.get_aabb().size.x * sign_node.basis.x.length()
	between(width, MeadowWorld.RIDERS_HOUSE_SIZE.z * 0.5, MeadowWorld.RIDERS_HOUSE_SIZE.z * 0.95, "the lettering fits on the wall (%.1f m)" % width)


func test_chimney_with_moving_smoke() -> void:
	_build()
	var chimney := world.get_node_or_null("RidersHouseChimney") as MeshInstance3D
	ok(chimney != null, "a chimney stands on the roof")
	var top := world.chimney_top()
	var size := MeadowWorld.RIDERS_HOUSE_SIZE
	var ridge := world.height_at(MeadowWorld.RIDERS_HOUSE.x, MeadowWorld.RIDERS_HOUSE.z) - 0.5 + 1.1 + size.y + size.x * 0.62
	between(top.y - ridge, 0.8, 3.0, "it rises a little above the ridge of the roof")
	ok(absf(top.x - MeadowWorld.RIDERS_HOUSE.x) < size.z * 0.5 and absf(top.z - MeadowWorld.RIDERS_HOUSE.z) < size.x * 0.5, "it stands on the house")
	eq(chimney.mesh.surface_get_material(0), world._stone, "it is built of the same gray stone as the village chimneys")
	var box := chimney.mesh.get_aabb()
	ok(box.size.y > 4.0 and box.size.x < 2.6 and box.size.z < 2.6, "a slender chimney with a cap")
	near(box.position.y + box.size.y, top.y + 0.66, 0.2, "the cap sits on top")
	# Smoke
	var smoke := world.get_node_or_null("ChimneySmoke") as GPUParticles3D
	ok(smoke != null and smoke.emitting, "smoke comes out of the chimney")
	ok(_flat(smoke.position, top) < 0.5 and smoke.position.y >= top.y, "it starts at the top of the chimney")
	var process := smoke.process_material as ParticleProcessMaterial
	ok(process.direction.y > 0.9 and process.initial_velocity_min > 0.5, "the smoke rises")
	ok(Vector2(process.gravity.x, process.gravity.z).length() > 0.2, "and drifts sideways with the wind")
	ok(smoke.lifetime >= 4.0 and smoke.amount >= 20, "many puffs that stay in the air for a while")
	ok(not smoke.local_coords, "the puffs move freely through the air")
	var colors := (process.color_ramp as GradientTexture1D).gradient
	var mid := colors.sample(0.3)
	ok(absf(mid.r - mid.b) < 0.08 and mid.r > 0.4, "the smoke is gray")
	near(colors.sample(1.0).a, 0.0, 0.01, "and dissolves")
	ok((process.scale_curve as CurveTexture).curve.sample(1.0) > (process.scale_curve as CurveTexture).curve.sample(0.0) * 2.0, "the puffs grow as they rise")


func test_riders_stand_talking_next_to_the_door() -> void:
	_build()
	eq(world.riders.size(), 2, "two riders live in the house")
	ok(world.king == null, "the king is not always there")
	var door := world.riders_door()
	var sides := 0.0
	var along := MeadowWorld.riders_house_basis().z
	for id: StringName in world.riders:
		var r: RiderVisual = world.riders[id]
		eq(r.def, Riders.for_dragon(id), "the rider of %s is at the house" % id)
		eq(r.pose, RiderVisual.Pose.TALK, "she is busy talking")
		ok(_flat(r.position, door) < 4.5 and _flat(r.position, door) > 1.2, "she stands next to the door")
		ok(r.position.z > MeadowWorld.RIDERS_HOUSE.z + MeadowWorld.RIDERS_HOUSE_SIZE.x * 0.5, "in front of the house, not inside it")
		sides += signf((r.position - door).dot(along))
	near(sides, 0.0, 0.01, "one to the left and one to the right of the door")
	eq(world.rider_lives.size(), 2, "each rider has a life of her own")
	for life in world.rider_lives:
		eq(life.state, MeadowRider.State.HOME, "at first she is at home")
		ok(life.wait > 5.0, "she does not set off at once")
		eq(life.dragon.visual.def.id == &"ember", life.figure.def == Riders.for_dragon(&"ember"), "she belongs to her own dragon")
	var labels := 0
	for id: StringName in world.riders:
		for child in (world.riders[id] as RiderVisual).get_children():
			if child is Label3D:
				labels += 1
	eq(labels, 0, "they talk without any text or speech bubbles")
	for d in world.dragons:
		ok(d.visual.rider == null, "%s is not ridden on the meadow" % d.visual.def.display_name)


func test_king_visits_now_and_then() -> void:
	_build("1")
	ok(world.king != null and world.king.def == Riders.king(), "sometimes the king stands at the riders' house")
	ok(_flat(world.king.position, world.riders_door()) < 12.0, "near the door")
	eq(world.show_king(), world.king, "asking for him again does not create a second king")


# ---------------------------------------------------------------- stroking

## Puts a dragon on the open meadow and lets it stand there for a long time.
func _park(d: MeadowDragon, spot: Vector3) -> void:
	d._release()
	d._steps.clear()
	d._steps.append({"act": MeadowDragon.Act.IDLE, "time": 300.0})
	d._next()
	d.visual.sleep = 0.0
	d.visual.eat = 0.0
	d.position = Vector3(spot.x, world.ground_at(spot.x, spot.z), spot.z)
	d.rotation = Vector3(0.0, 0.6, 0.0)
	d._yaw = 0.6


func _life_of(id: StringName) -> MeadowRider:
	for life in world.rider_lives:
		if life.dragon.visual.def.id == id:
			return life
	return null


func _step_life(life: MeadowRider, seconds: float, until: int = -1) -> float:
	var t := 0.0
	while t < seconds and life.state != until:
		life.step(TestSuite.STEP)
		life.figure._animate(TestSuite.STEP)
		t += TestSuite.STEP
	return t


func test_rider_walks_to_her_dragon_strokes_it_and_walks_back() -> void:
	_build()
	var life := _life_of(&"azur")
	var d := life.dragon
	var home := life.figure.position
	_park(d, Vector3(8.0, 0.0, 14.0))
	ok(d.can_be_visited(), "a dragon standing on the meadow can be visited")
	life.wait = 0.0
	life.step(TestSuite.STEP)
	eq(life.state, MeadowRider.State.GO, "the rider sets off to her dragon")
	eq(life.figure.pose, RiderVisual.Pose.WALK, "walking")
	ok(d.is_waiting_for_visit(), "the dragon waits for her")
	var walk := _step_life(life, 60.0, MeadowRider.State.STROKE)
	eq(life.state, MeadowRider.State.STROKE, "she arrives at her dragon")
	between(walk, 5.0, 45.0, "after a walk across the meadow (%.0f s)" % walk)
	ok(_flat(life.figure.position, d.position) < 4.0, "she stands right next to it")
	ok(_flat(life.figure.position, d.position) > 1.0, "not inside it")
	eq(life.figure.pose, RiderVisual.Pose.COMFORT, "she strokes it")
	near(life.figure.position.y, world.height_at(life.figure.position.x, life.figure.position.z), 0.05, "standing on the ground")
	near(_flat(d.position, Vector3(8.0, 0.0, 14.0)), 0.0, 0.05, "the dragon has stayed where it was")
	ok(d.visual.eat > 0.1, "it lowers its head to her")
	var stroke := _step_life(life, 30.0, MeadowRider.State.BACK)
	eq(life.state, MeadowRider.State.BACK, "after a while she walks back")
	between(stroke, 4.0, 9.0, "she strokes for a few seconds (%.1f s)" % stroke)
	eq(life.visits, 1, "the visit is counted")
	near(d.visual.eat, 0.0, 0.001, "the dragon raises its head again")
	ok(not d.is_waiting_for_visit(), "and goes on with its day")
	_step_life(life, 60.0, MeadowRider.State.HOME)
	eq(life.state, MeadowRider.State.HOME, "she is back home")
	near(life.figure.position.distance_to(home), 0.0, 0.01, "at her place next to the door")
	eq(life.figure.pose, RiderVisual.Pose.TALK, "talking again")
	ok(life.wait > 30.0, "the next visit is a while away")


func test_rider_only_visits_when_the_dragon_can_be_visited() -> void:
	_build()
	var life := _life_of(&"ember")
	var d := life.dragon
	# In the air
	_park(d, Vector3(8.0, 0.0, 14.0))
	d._act = MeadowDragon.Act.FLY
	ok(not d.can_be_visited(), "a flying dragon cannot be visited")
	life.wait = 0.0
	life.step(TestSuite.STEP)
	eq(life.state, MeadowRider.State.HOME, "so the rider stays at home")
	ok(life.wait > 3.0, "and looks again a little later")
	# In the lake and in the stable
	_park(d, MeadowWorld.POND)
	ok(not d.can_be_visited(), "not while it is in the lake")
	_park(d, MeadowWorld.STABLE)
	ok(not d.can_be_visited(), "not while it is in the stable")
	# Too far away
	_park(d, Vector3(40.0, 0.0, 40.0))
	ok(d.can_be_visited(), "a dragon far away could be visited")
	life.wait = 0.0
	life.step(TestSuite.STEP)
	eq(life.state, MeadowRider.State.HOME, "but the way is too long for her")
	# The dragon walks away while she is on her way: she turns back.
	_park(d, Vector3(2.0, 0.0, 6.0))
	life.wait = 0.0
	life.step(TestSuite.STEP)
	eq(life.state, MeadowRider.State.GO, "she sets off")
	_step_life(life, 2.0)
	d._act = MeadowDragon.Act.WALK
	life.step(TestSuite.STEP)
	eq(life.state, MeadowRider.State.BACK, "when the dragon leaves, she turns back")
	eq(life.visits, 0, "that does not count as a visit")
	# A sequence stops her.
	world.stop_rider_lives()
	var before := life.figure.position
	life.wait = 0.0
	_step_life(life, 3.0)
	near(life.figure.position.distance_to(before), 0.0, 0.001, "once stopped she does nothing on her own")


func test_riders_visit_now_and_then_in_a_long_stay() -> void:
	_build()
	var home_time := 0.0
	var total := 0.0
	var away_from_ground := 0
	while total < 900.0:
		for d in world.dragons:
			d._process(0.1)
		for life in world.rider_lives:
			life.step(0.1)
			if life.state == MeadowRider.State.HOME:
				home_time += 0.1
			var p := life.figure.position
			if absf(p.y - world.height_at(p.x, p.z)) > 0.1 or p.length() > MeadowWorld.FENCE_RADIUS:
				away_from_ground += 1
		total += 0.1
	var visits := 0
	for life in world.rider_lives:
		visits += life.visits
	ok(visits >= 1, "in 15 minutes the riders stroke their dragons at least once (%d times)" % visits)
	ok(visits <= 30, "but not all the time")
	ok(home_time / (total * world.rider_lives.size()) > 0.5, "most of the time they stand at their door")
	eq(away_from_ground, 0, "they always walk on the ground, inside the fence")


# ---------------------------------------------------------------- start sequence

func test_riders_walk_to_their_dragons_mount_and_fly_off() -> void:
	_build()
	var ids: Array[StringName] = [&"ember", &"azur"]
	_start(ids)
	eq(departure.dragons.size(), 2, "both dragons take part")
	eq(departure.riders.size(), 2, "and both riders")
	ok(world.king != null, "the king sees them off")
	eq(world.king.pose, RiderVisual.Pose.SALUTE, "with a salute")
	var door := world.riders_door()
	for i in 2:
		var d := departure.dragons[i]
		ok(d.scripted, "%s waits instead of following its own plans" % d.visual.def.display_name)
		ok(_flat(d.position, door) < 20.0 and _flat(d.position, door) > 6.0, "it waits in front of the riders' house")
		ok(_flat(d.position, MeadowWorld.POND) > MeadowWorld.POND_RADIUS + 2.0, "not in the lake")
		eq(departure.riders[i].def, Riders.for_dragon(d.visual.def.id), "its own rider will come to it")
	ok(_flat(departure.dragons[0].position, departure.dragons[1].position) > 8.0, "the dragons stand apart")
	eq(departure.phase, Departure.Phase.WAIT, "at first the riders still stand at the house")
	between(departure.duration(), 6.0, 14.0, "the whole sequence takes less than a quarter of a minute (%.1f s)" % departure.duration())
	# Walking
	var at_house := departure.riders[0].position
	_run(Departure.WAIT + 1.0)
	eq(departure.phase, Departure.Phase.WALK, "then they set off")
	eq(departure.riders[0].pose, RiderVisual.Pose.WALK, "walking")
	ok(_flat(departure.riders[0].position, at_house) > 2.5, "away from the house")
	ok(_flat(departure.riders[0].position, departure.dragons[0].position) < _flat(at_house, departure.dragons[0].position), "towards her dragon")
	near(departure.riders[0].position.y, world.height_at(departure.riders[0].position.x, departure.riders[0].position.z), 0.05, "on the ground")
	# Arriving and mounting
	var guard := 0.0
	while departure.phase == Departure.Phase.WALK and guard < 20.0:
		_run(0.2)
		guard += 0.2
	eq(departure.phase, Departure.Phase.MOUNT, "when both have arrived, they mount")
	for i in 2:
		ok(_flat(departure.riders[i].position, departure.dragons[i].position) < 4.0, "the rider stands at her own dragon")
		ok(departure.riders[i].position.z > MeadowWorld.RIDERS_HOUSE.z + MeadowWorld.RIDERS_HOUSE_SIZE.x * 0.5, "in front of the house")
	_run(Departure.MOUNT + 0.2)
	eq(departure.phase, Departure.Phase.FLY, "then the dragons take off")
	for i in 2:
		var visual := departure.dragons[i].visual
		ok(visual.rider != null and visual.rider.def == departure.riders[i].def, "the rider sits on her dragon")
		eq(visual.rider.pose, RiderVisual.Pose.RIDE, "in the riding pose")
		ok(not departure.riders[i].visible, "and no longer stands on the ground")
	# Flying away
	var before := departure.dragons[0].position
	_run(Departure.FLIGHT * 0.7)
	var d0 := departure.dragons[0]
	ok(d0.position.y > before.y + 6.0, "the dragon climbs (%.0f m)" % (d0.position.y - before.y))
	ok(_flat(d0.position, before) > 15.0, "and flies away")
	near(d0.visual.air, 1.0, 0.001, "its wings beat")
	var finished := [false]
	departure.finished.connect(func() -> void: finished[0] = true)
	_run(Departure.FLIGHT)
	eq(departure.phase, Departure.Phase.DONE, "then the sequence is over")
	ok(finished[0], "and the race can begin")


func test_training_takes_only_one_rider() -> void:
	_build()
	var ids: Array[StringName] = [&"azur"]
	_start(ids)
	eq(departure.dragons.size(), 1, "in training only the chosen dragon takes part")
	eq(departure.dragons[0].visual.def.id, &"azur", "the chosen one")
	eq(departure.riders[0].def, Riders.for_dragon(&"azur"), "with its rider")
	var other: RiderVisual = world.riders[&"ember"]
	var start := other.position
	_run(6.0)
	near(other.position.distance_to(start), 0.0, 0.001, "the other rider stays at the house")
	ok(world.rider_lives[0].stopped and world.rider_lives[1].stopped, "during the sequence nobody wanders off to stroke a dragon")
	var free_dragon: MeadowDragon = null
	for d in world.dragons:
		if d.visual.def.id == &"ember":
			free_dragon = d
	ok(not free_dragon.scripted, "the other dragon goes on with its own life")


func test_sequence_can_be_skipped() -> void:
	_build()
	var ids: Array[StringName] = [&"ember", &"azur"]
	_start(ids)
	var finished := [0]
	departure.finished.connect(func() -> void: finished[0] += 1)
	_run(0.3)
	departure.skip()
	ok(departure.phase != Departure.Phase.DONE, "in the first moment skipping does nothing (protection against a held button)")
	_run(Departure.SKIP_AFTER)
	departure.skip()
	eq(departure.phase, Departure.Phase.DONE, "after that A ends the sequence")
	eq(finished[0], 1, "and the race begins")
	departure.skip()
	_run(1.0)
	eq(finished[0], 1, "only once")


func test_race_from_the_menu_plays_the_sequence_first() -> void:
	Game.opts.erase("no-intro")
	Game.opts["meadow-seed"] = "5"
	Game.opts["autopilot"] = "1"
	Game.show_meadow()
	var meadow := Game.current as MeadowScene
	if meadow.cam == null:
		# Without a camera (it exists also in test runs) the sequence would be left out.
		ok(false, "the meadow has a camera")
		return
	meadow._on_track_drawn(&"scifi")
	ok(Game.current is MeadowScene, "after the track is drawn the meadow stays for the start sequence")
	ok(meadow.departure != null, "the start sequence runs")
	eq(Game.track_id, &"scifi", "the drawn track is kept")
	ok(not meadow._menu.visible, "the menu is hidden")
	meadow.departure.time = 5.0
	meadow.departure.skip()
	ok(Game.current is RaceScene, "after the sequence the race starts")
	eq((Game.current as RaceScene).def.id, &"scifi", "on the drawn track")
	# With the test option the sequence is left out.
	Game.opts["no-intro"] = "1"
	Game.show_meadow()
	(Game.current as MeadowScene).begin_departure()
	ok(Game.current is RaceScene, "--no-intro starts the race at once")
	Game.opts.erase("autopilot")
