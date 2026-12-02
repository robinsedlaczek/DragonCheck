extends TestSuite
## House of the riders on the dragon meadow, the riders in front of it, and the start sequence:
## walking to the dragons, mounting and flying off.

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

func test_house_stands_left_of_the_meadow() -> void:
	_build()
	var house := MeadowWorld.RIDERS_HOUSE
	ok(house.x < -MeadowWorld.FENCE_RADIUS, "the house stands to the left of the meadow (seen from the menu camera)")
	ok(house.length() > MeadowWorld.FENCE_RADIUS + 8.0, "outside the fence, next to the meadow")
	ok(house.length() < MeadowWorld.FENCE_RADIUS + 40.0, "but close to it")
	var size := MeadowWorld.RIDERS_HOUSE_SIZE
	# The village houses are 8 to 11 m deep, 10 to 15 m long and 4.4 or 7.4 m high.
	ok(size.x > 11.0 and size.z > 15.0, "somewhat larger than the village houses")
	ok(size.x < 11.0 * 1.4 and size.z < 15.0 * 1.4 and size.y < 7.4, "but not much larger")
	var others := 0
	for b in world.buildings:
		if _flat(b, house) < 1.0:
			others += 1
		elif _flat(b, house) < 16.0:
			others += 100
	eq(others, 1, "no village house or tree stands in the riders' house")
	# The door side faces the meadow.
	var front := MeadowWorld.riders_house_basis().x
	ok(front.dot(-house.normalized()) > 0.7, "the door faces the meadow")
	ok(_flat(world.riders_door(), Vector3.ZERO) < house.length(), "the door is on the side towards the meadow")


func test_house_colors_door_windows_and_lettering() -> void:
	_build()
	var roof := world.get_node("RidersHouseRoof") as MeshInstance3D
	var walls := world.get_node("RidersHouseWalls") as MeshInstance3D
	var door := world.get_node("RidersHouseDoor") as MeshInstance3D
	ok(roof != null and walls != null and door != null and world.get_node_or_null("RidersHouseWindows") != null, "roof, walls, door and windows exist")
	var roof_color: Color = (roof.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("color_a")
	ok(roof_color.b > roof_color.r + 0.3 and roof_color.b > roof_color.g + 0.2, "the roof is blue")
	var wall_color := (walls.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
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


func test_fence_has_a_gate_in_front_of_the_house() -> void:
	_build()
	var gate := world.gate_position()
	near(_flat(gate, Vector3.ZERO), MeadowWorld.FENCE_RADIUS, 0.01, "the gate lies on the fence")
	ok(_flat(gate, world.riders_door()) < 25.0, "right in front of the riders' house")
	ok(MeadowWorld.in_gate(MeadowWorld.gate_angle()), "the fence is open there")
	ok(not MeadowWorld.in_gate(MeadowWorld.gate_angle() + 0.3), "and closed a few meters further on")
	ok(not MeadowWorld.in_gate(0.0), "and on the other side of the meadow")
	between(MeadowWorld.GATE_HALF_ANGLE * 2.0 * MeadowWorld.FENCE_RADIUS, 6.0, 16.0, "the gate is a few meters wide")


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
		ok(_flat(r.position, MeadowWorld.RIDERS_HOUSE) > MeadowWorld.RIDERS_HOUSE_SIZE.x * 0.5, "in front of the house, not inside it")
		sides += signf((r.position - door).dot(along))
	near(sides, 0.0, 0.01, "one to the left and one to the right of the door")
	# They do not walk around, even over a long time.
	var first: RiderVisual = world.riders[&"ember"]
	var start := first.position
	for i in 600:
		first._animate(0.1)
	near(first.position.distance_to(start), 0.0, 0.001, "the riders stay where they are")
	ok(world.get_node_or_null("SpeechBubble") == null, "no speech bubbles")
	var labels := 0
	for id: StringName in world.riders:
		for child in (world.riders[id] as RiderVisual).get_children():
			if child is Label3D:
				labels += 1
	eq(labels, 0, "they talk without any text")
	# The dragons of the meadow carry nobody.
	for d in world.dragons:
		ok(d.visual.rider == null, "%s is not ridden on the meadow" % d.visual.def.display_name)


func test_king_visits_now_and_then() -> void:
	_build("1")
	ok(world.king != null and world.king.def == Riders.king(), "sometimes the king stands at the riders' house")
	ok(_flat(world.king.position, world.riders_door()) < 12.0, "near the door")
	eq(world.show_king(), world.king, "asking for him again does not create a second king")


# ---------------------------------------------------------------- start sequence

func test_riders_walk_to_their_dragons_mount_and_fly_off() -> void:
	_build()
	var ids: Array[StringName] = [&"ember", &"azur"]
	_start(ids)
	eq(departure.dragons.size(), 2, "both dragons take part")
	eq(departure.riders.size(), 2, "and both riders")
	ok(world.king != null, "the king sees them off")
	eq(world.king.pose, RiderVisual.Pose.SALUTE, "with a salute")
	var gate := world.gate_position()
	for i in 2:
		var d := departure.dragons[i]
		ok(d.scripted, "%s waits instead of following its own plans" % d.visual.def.display_name)
		ok(_flat(d.position, gate) < 25.0 and d.position.length() < MeadowWorld.FENCE_RADIUS, "it waits inside the gate")
		eq(departure.riders[i].def, Riders.for_dragon(d.visual.def.id), "its own rider will come to it")
	ok(_flat(departure.dragons[0].position, departure.dragons[1].position) > 8.0, "the dragons stand apart")
	eq(departure.phase, Departure.Phase.WAIT, "at first the riders still stand at the house")
	between(departure.duration(), 8.0, 16.0, "the whole sequence takes about ten seconds (%.1f s)" % departure.duration())
	# Walking
	var at_house := departure.riders[0].position
	_run(Departure.WAIT + 1.5)
	eq(departure.phase, Departure.Phase.WALK, "then they set off")
	eq(departure.riders[0].pose, RiderVisual.Pose.WALK, "walking")
	ok(_flat(departure.riders[0].position, at_house) > 4.0, "away from the house")
	ok(_flat(departure.riders[0].position, world.gate_position()) < _flat(at_house, world.gate_position()), "towards the gate")
	near(departure.riders[0].position.y, world.height_at(departure.riders[0].position.x, departure.riders[0].position.z), 0.05, "on the ground")
	# Arriving and mounting
	var guard := 0.0
	while departure.phase == Departure.Phase.WALK and guard < 20.0:
		_run(0.2)
		guard += 0.2
	eq(departure.phase, Departure.Phase.MOUNT, "when both have arrived, they mount")
	for i in 2:
		ok(_flat(departure.riders[i].position, departure.dragons[i].position) < 4.0, "the rider stands at her own dragon")
		ok(departure.riders[i].position.length() < MeadowWorld.FENCE_RADIUS, "inside the meadow - she came through the gate")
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
