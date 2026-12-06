extends TestSuite
## The pigeons of Taubenstadt: they coo at dragons flying below them and dirty them.

var race: RaceScene
var world: PigeonWorld


func before_each() -> void:
	Game.opts["autopilot"] = "1"
	Game.track_id = &"pigeons"
	Game.start_race()
	race = Game.current as RaceScene
	world = race.world as PigeonWorld


func after_each() -> void:
	Game.close_current()
	Game.opts.erase("autopilot")
	Game.track_id = &"medieval"
	Players.assign(1)


## A place this far below the middle of the first flock.
func _below(metres: float) -> Vector3:
	var f := world.flocks[0]
	return Vector3(f.x, f.y - metres, f.z)


func _racers() -> Array[Racer]:
	for r in race.racers:
		r.active = true
	return race.racers


func test_where_below_a_flock_is() -> void:
	ok(world != null and world.flocks.size() > 20, "Taubenstadt has its flocks (%d)" % world.flocks.size())
	var f := world.flocks[0]
	ok(world.flock_above(_below(10.0)) > 0.0, "10 m under the middle of a flock is below it")
	ok(world.flock_above(_below(PigeonWorld.UNDER - 1.0)) > 0.0, "also just inside the reach")
	near(world.flock_above(Vector3(f.x, 400.0, f.z)), -1.0, 0.001, "above all flocks is not below one")
	near(world.flock_above(Vector3(3000.0, 20.0, 3000.0)), -1.0, 0.001, "far outside the city there is no flock")
	var lowest := world.flock_above(_below(10.0))
	ok(lowest <= f.y + 0.001, "of several flocks the lowest one above counts")
	near(world.flock_above(Vector3(f.x, -500.0, f.z)), -1.0, 0.001, "far below a flock nothing is heard")


func test_pigeons_coo_at_players_only() -> void:
	var racers := _racers()
	var player := racers[0]
	var computer := racers[1]
	player.player = 0
	computer.player = -1
	player.position = Vector3(3000.0, 20.0, 3000.0)
	computer.position = _below(10.0)
	for i in 60:
		world.tick(racers, 0.1)
	eq(world.coos, 0, "nobody coos at the computer's dragon, and not far from the flocks")
	player.position = _below(10.0)
	Sfx.last_played = ""
	world.tick(racers, 0.4)
	eq(world.coos, 1, "a player below a flock is cooed at right away")
	eq(Sfx.last_played, "coo", "with the sound of a pigeon")
	var calls := Sfx.recordings("coo")
	ok(calls.size() >= 4, "the coo is a recording in several variants (%d)" % calls.size())
	for call: AudioStream in calls:
		between(call.get_length(), 0.6, 3.0, "a call lasts one to two seconds (%.2f s)" % call.get_length())
	for i in 100:
		world.tick(racers, 0.1)
	between(float(world.coos), 4.0, 10.0, "then every 1.2 to 2.6 seconds (%d calls in 10 s)" % world.coos)


func test_droppings_hit_and_dirty_the_dragon() -> void:
	var racers := _racers()
	var dragon := racers[0]
	dragon.player = 0
	dragon.position = _below(12.0)
	racers[1].position = Vector3(3000.0, 20.0, 3000.0)
	var texts: Array[String] = []
	dragon.message.connect(func(text: String, _seconds: float, _color: Color) -> void: texts.append(text))
	near(dragon.soil, 0.0, 0.001, "the dragon starts clean")
	world.tick(racers, 0.7)
	eq(world.droppings.size(), 1, "below a flock a dropping falls")
	var blob: MeshInstance3D = world.droppings[0]["node"]
	ok(blob.position.y > dragon.position.y + 5.0, "it starts above the dragon")
	# The dragon flies on; the dropping follows and arrives.
	dragon.position += Vector3(8.0, 0.0, 0.0)
	world.tick(racers, PigeonWorld.FALL_SECONDS * 0.5)
	ok(blob.position.y < dragon.position.y + PigeonWorld.FALL_HEIGHT and blob.position.y > dragon.position.y, "it falls")
	world.tick(racers, PigeonWorld.FALL_SECONDS)
	eq(world.hits, 1, "and hits")
	near(dragon.soil, PigeonWorld.SOIL_PER_HIT, 0.001, "the dragon is a little dirty")
	near(dragon.visual.soil, dragon.soil, 0.001, "and looks it")
	ok(dragon.visual.soil_materials.size() >= 2, "skin and wings show dirt")
	for material in dragon.visual.soil_materials:
		near(material.get_shader_parameter("soil"), dragon.soil, 0.001, "the surface got the dirt")
	eq(texts, [PigeonWorld.HIT_TEXT], "the player is told")
	eq(Sfx.last_played, "splat", "with a splat")
	var speed := dragon.speed
	for i in 300:
		world.tick(racers, 0.1)
	near(dragon.soil, 1.0, 0.001, "hit after hit it gets dirtier, up to completely dirty")
	ok(world.hits >= 8, "after many hits (%d)" % world.hits)
	near(dragon.speed, speed, 0.001, "the dirt does not slow it down")
	near(racers[1].soil, 0.0, 0.001, "a dragon away from the flocks stays clean")


func test_computer_dragons_get_dirty_too_and_finished_ones_do_not() -> void:
	var racers := _racers()
	racers[0].player = 0
	racers[0].position = _below(12.0)
	racers[0].active = false
	racers[1].player = -1
	racers[1].position = _below(12.0)
	var texts: Array[String] = []
	racers[1].message.connect(func(text: String, _seconds: float, _color: Color) -> void: texts.append(text))
	for i in 40:
		world.tick(racers, 0.1)
	ok(racers[1].soil > 0.0, "the computer's dragon gets dirty too")
	near(racers[0].soil, 0.0, 0.001, "a dragon that is not racing is left alone")
	eq(world.coos, 0, "and nobody coos")


func test_other_worlds_have_no_droppings() -> void:
	Game.track_id = &"berlin"
	Game.start_race()
	var other := Game.current as RaceScene
	for r in other.racers:
		r.active = true
	other.world.tick(other.racers, 1.0)
	for r in other.racers:
		near(r.soil, 0.0, 0.001, "clean in Berlin")
	var dragon := other.racers[0]
	dragon.add_soil(5.0)
	near(dragon.soil, 1.0, 0.001, "dirt never exceeds completely dirty")


# ---------------------------------------------------------------- pigeons in the breath of a dragon

## The racer whose breath is fire (or ice).
func _breather(fire: bool) -> Racer:
	for r in _racers():
		if (r.def.breath == DragonDefinition.BreathKind.FIRE) == fire:
			return r
	return null


## Puts a dragon so that its breath points at a pigeon 16 m in front of its mouth.
func _aim_at(racer: Racer, index: int) -> void:
	racer.yaw = 0.0
	racer.pitch = 0.0
	racer.position = world.pigeon_position(index) + Vector3(0.0, 0.0, 20.0)


func _park_far_away(racer: Racer) -> void:
	racer.position = Vector3(3000.0, 300.0, 3000.0)
	racer.breathing = false


func test_the_game_knows_where_the_pigeons_fly() -> void:
	ok(world.flying_count() > 500, "the flying pigeons are known one by one (%d)" % world.flying_count())
	eq(world.flying_count(), world.flying_pigeons, "all of them")
	var range_0 := world.flock_pigeons(0)
	ok(range_0.y - range_0.x >= 26, "a flock has its pigeons (%d)" % (range_0.y - range_0.x))
	eq(world.flock_pigeons(world.flocks.size() - 1).y, world.flying_count(), "the last flock ends with the last flying pigeon")
	var f := world.flocks[0]
	var middle := Vector3(f.x, f.y, f.z)
	var index := range_0.x
	var before := world.pigeon_position(index)
	between(Vector2(before.x - middle.x, before.z - middle.z).length(), f.w - 14.0, f.w + 14.0, "a pigeon flies on the circle of its flock")
	world.advance_flight(1.0)
	var after := world.pigeon_position(index)
	between(before.distance_to(after), 8.0, 20.0, "at about 13 m/s (%.1f m in a second)" % before.distance_to(after))
	near(float(world._pigeon_material.get_shader_parameter("clock")), world.flight_time, 0.0001, "the picture follows the same clock")


func test_fire_roasts_and_ice_freezes_the_pigeons_in_the_breath() -> void:
	for fire: bool in [true, false]:
		var dragon := _breather(fire)
		ok(dragon != null, "a dragon with %s takes part" % ("fire" if fire else "ice"))
		var other := _breather(not fire)
		_park_far_away(other)
		var target := world.flock_pigeons(3 if fire else 5).x
		_aim_at(dragon, target)
		dragon.player = 0
		var texts: Array[String] = []
		var listen := func(text: String, _seconds: float, _color: Color) -> void: texts.append(text)
		dragon.message.connect(listen)
		var things := world.falling.size()
		dragon.breathing = false
		world.tick(race.racers, 0.02)
		eq(world.falling.size(), things, "without breath nothing happens to the pigeons")
		ok(world.pigeon_flies(target), "the pigeon flies on")
		dragon.breathing = true
		world.tick(race.racers, 0.02)
		ok(not world.pigeon_flies(target), "the pigeon in the stream is hit")
		ok(world.falling.size() > things, "something falls in its place")
		var count := world.roasted if fire else world.frozen
		ok(count >= 1, "%d pigeons became %s" % [count, "roast chickens" if fire else "frozen packs"])
		eq(world.frozen if fire else world.roasted, 0 if fire else world.roasted, "and none the other kind")
		var thing: Dictionary = world.falling[things]
		var node: Node3D = thing["node"]
		eq(String(node.name).begins_with("Roast"), fire, "fire gives a roast chicken, ice a frozen pack (%s)" % node.name)
		if fire:
			ok(node is MeshInstance3D and (node as MeshInstance3D).mesh == world.roast_mesh(), "the roast chicken has its shape")
			ok(texts.has(PigeonWorld.ROAST_TEXT), "the player reads '%s'" % PigeonWorld.ROAST_TEXT)
		else:
			var label := node.get_node_or_null("Label") as Label3D
			ok(label != null and label.text == PigeonWorld.PACK_TEXT, "the pack carries its label")
			ok(not label.text.to_lower().contains("iglo"), "and no brand name")
			ok(texts.has(PigeonWorld.FROZEN_TEXT), "the player reads '%s'" % PigeonWorld.FROZEN_TEXT)
		near(node.scale.x, PigeonWorld.FALL_SIZE, 0.001, "it is large enough to be seen")
		# Pigeons outside the stream stay.
		var spared := 0
		for index in world.flying_count():
			if world.pigeon_flies(index) and not Breath.hits(dragon.mouth(), dragon.forward(), world.pigeon_position(index)):
				spared += 1
		eq(spared + world.roasted + world.frozen, world.flying_count(), "only pigeons inside the stream were hit")
		var after_first := world.roasted + world.frozen
		world.tick(race.racers, 0.0)
		eq(world.roasted + world.frozen, after_first, "a pigeon is hit only once")
		dragon.breathing = false
		dragon.message.disconnect(listen)
		# The thing falls and disappears at the ground.
		var top := node.position.y
		for i in 20:
			world.tick(race.racers, 0.05)
		ok(is_instance_valid(node) and node.position.y < top - 4.0, "it falls (%.1f m in a second)" % (top - node.position.y))
		for i in 200:
			world.tick(race.racers, 0.05)
		eq(world.falling.size(), 0, "after a while everything has reached the ground and is gone")


func test_the_computers_dragon_hits_pigeons_too_but_says_nothing() -> void:
	var dragon := _breather(true)
	_park_far_away(_breather(false))
	dragon.player = -1
	_aim_at(dragon, world.flock_pigeons(7).x)
	var texts: Array[String] = []
	dragon.message.connect(func(text: String, _seconds: float, _color: Color) -> void: texts.append(text))
	dragon.breathing = true
	world.tick(race.racers, 0.02)
	ok(world.roasted >= 1, "the computer's dragon roasts pigeons too")
	eq(texts.size(), 0, "without a hint")
	var hits_before := world.hits
	dragon.breathing = false
	dragon.position = _below(10.0)
	for i in 40:
		world.tick(race.racers, 0.1)
	ok(world.hits > hits_before, "the flocks still drop their droppings")
