extends TestSuite
## Free flight: the breath sets trees, buildings and rocks on fire or ices them over.

var scene: RaceScene
var _slots: Array[Dictionary] = []


func before_each() -> void:
	_slots = Players.slots.duplicate(true)


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Players.slots = _slots
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Game.dragon_ids[0] = &"ember"
	Players.assign(1)


func _fly(track: StringName) -> Blaze:
	scene = make_training(track, 1, true, false)
	start_race(scene)
	for thing in scene.hunt.targets.things:
		scene.hunt.targets.burst(thing)
	return scene.hunt.blaze


## A scattered thing (a tree) with as few other things around it as possible.
func _tree(blaze: Blaze) -> Blaze.Spot:
	var best: Blaze.Spot = null
	var fewest := 1 << 30
	for spot in blaze.spots:
		if not spot.box.is_empty() or spot.height < 4.0:
			continue
		var around := 0
		for other in blaze.spots:
			if other == spot:
				continue
			var gap := Vector2(other.centre.x - spot.centre.x, other.centre.z - spot.centre.z).length()
			if gap < 45.0 + other.radius:
				# Next to a building is no place to try out a tree.
				around += 1 if other.box.is_empty() else 1000
		if around < fewest:
			fewest = around
			best = spot
	return best


## Lets the dragon breathe for a few frames (a stream starts only a few fires per frame).
func _breathe(blaze: Blaze, frames: int = 6) -> void:
	for i in frames:
		blaze.tick(scene.racers, 0.02)


func _building(blaze: Blaze) -> Blaze.Spot:
	for spot in blaze.spots:
		if not spot.box.is_empty() and spot.height > 12.0:
			return spot
	return null


## Puts the dragon in front of a point, looking at it.
func _face(racer: Racer, point: Vector3, gap: float = 20.0) -> void:
	racer.yaw = 0.0
	racer.pitch = 0.0
	racer.position = point + Vector3(0, 0, gap)
	racer._apply_transform()


func test_the_worlds_have_things_that_can_burn() -> void:
	for track: StringName in [&"medieval", &"berlin", &"volcano", &"ice", &"saturn"]:
		var blaze := _fly(track)
		ok(blaze.spots.size() >= 10, "%s: things that can burn or be iced (%d)" % [track, blaze.spots.size()])
		for spot in blaze.spots:
			finite(spot.centre, "spot of %s" % track)
			if spot.box.is_empty():
				var longest := maxf(spot.radius * 2.0, spot.height)
				ok(longest >= Blaze.MIN_SIZE * 0.99 and spot.height <= Blaze.MAX_SIZE * 1.01, "%s: pebbles and whole buildings are not scattered spots" % track)
		ok(not blaze.spots_near(blaze.spots[0].centre).is_empty(), "%s: a spot is found where it stands" % track)
		free_scene(scene)
		scene = null


func test_trees_and_buildings_are_both_there() -> void:
	var blaze := _fly(&"medieval")
	ok(_tree(blaze) != null, "trees (scattered things)")
	ok(_building(blaze) != null, "buildings (what a dragon cannot fly through)")
	ok(scene.world.scattered.size() >= 1, "the world remembers what it scattered")
	var places := {}
	for spot in blaze.spots:
		if spot.box.is_empty():
			places[spot.centre.snappedf(0.5)] = true
	ok(places.size() >= 50, "the trees stand at their own places (%d)" % places.size())


func test_fire_sets_a_tree_on_fire() -> void:
	var blaze := _fly(&"medieval")
	var tree := _tree(blaze)
	var r := scene.racers[0]
	eq(r.def.breath, DragonDefinition.BreathKind.FIRE, "(Glut breathes fire)")
	_face(r, tree.centre)
	r.breathing = false
	blaze.tick(scene.racers, 0.02)
	ok(tree.mark == null, "without breath nothing burns")
	r.breathing = true
	_breathe(blaze)
	ok(tree.mark != null and tree.mark.fire, "the tree in the stream of fire burns")
	ok(tree.mark.node is GPUParticles3D, "flames rise from it")
	ok(tree.mark.node.position.distance_to(tree.centre) <= tree.height, "at the tree")
	ok(blaze.lit >= 1 and blaze.iced == 0, "fire, not ice")
	_breathe(blaze, 10)
	var fires := blaze.count(true)
	var flames := tree.mark.node
	_breathe(blaze, 3)
	eq(blaze.count(true), fires, "a burning tree does not get a second fire")
	ok(tree.mark.node == flames and tree.mark.time < 0.1, "the stream keeps it burning")
	ok(fires <= Blaze.PER_FRAME * 16, "a stream starts only a few fires per frame")


func test_ice_ices_a_tree_over() -> void:
	Game.dragon_ids[0] = &"azur"
	var blaze := _fly(&"medieval")
	var tree := _tree(blaze)
	var r := scene.racers[0]
	eq(r.def.breath, DragonDefinition.BreathKind.ICE, "(Azur breathes ice)")
	_face(r, tree.centre)
	r.breathing = true
	_breathe(blaze)
	ok(tree.mark != null and not tree.mark.fire, "the tree in the stream of ice is iced over")
	var shell := tree.mark.node as MeshInstance3D
	ok(shell != null and shell.mesh == Blaze.crystal(), "a shell of ice surrounds it")
	ok(shell.scale.x >= tree.radius and shell.scale.y >= tree.height * 0.5, "as large as the tree")
	ok(blaze.iced >= 1 and blaze.lit == 0, "ice, not fire")


func test_a_building_burns_where_the_stream_hits_it() -> void:
	var blaze := _fly(&"medieval")
	var house := _building(blaze)
	var b := house.box
	# From the south, at half height, looking north at the wall.
	var wall := Vector3((b[0] + b[1]) * 0.5, (b[4] + b[5]) * 0.5, b[3])
	var origin := wall + Vector3(0, 0, 18.0)
	var at := Blaze.touch_point(house, origin, Vector3(0, 0, -1))
	near(at.z, b[3], 0.01, "the stream touches the wall that faces the dragon")
	near(at.y, wall.y, 0.01, "at the height of the stream")
	blaze.breathe(origin, Vector3(0, 0, -1), true)
	ok(house.mark != null and house.mark.fire, "the building burns")
	ok(house.mark.node.position.distance_to(wall) < 1.0, "at the place the stream hits")
	# A stream that passes high above it leaves it alone.
	blaze._remove(house.mark)
	blaze.breathe(Vector3(wall.x, b[5] + 40.0, wall.z + 18.0), Vector3(0, 0, -1), true)
	ok(house.mark == null, "a stream far above the roof does nothing")


func test_fire_melts_ice_and_ice_puts_out_fire() -> void:
	var blaze := _fly(&"medieval")
	var tree := _tree(blaze)
	var first := blaze.mark(tree, true, tree.centre)
	eq(blaze.count(true), 1, "one fire")
	var second := blaze.mark(tree, false, tree.centre)
	ok(second != first and not tree.mark.fire, "ice puts the fire out")
	eq([blaze.count(true), blaze.count(false)], [0, 1], "one patch of ice instead")
	blaze.mark(tree, true, tree.centre)
	eq([blaze.count(true), blaze.count(false)], [1, 0], "fire melts the ice")


func test_fire_goes_out_and_ice_melts_after_a_while() -> void:
	var blaze := _fly(&"medieval")
	var tree := _tree(blaze)
	var none: Array[Racer] = []
	var m := blaze.mark(tree, false, tree.centre)
	var full := m.node.scale.x
	blaze.tick(none, Blaze.LIFETIME - 0.5)
	ok(tree.mark == m, "after almost 20 seconds the ice is still there")
	ok(m.node.scale.x < full * 0.6, "but it is melting")
	# Breathing on it again keeps it.
	blaze.mark(tree, false, tree.centre)
	blaze.tick(none, 5.0)
	ok(tree.mark == m, "ice that is breathed on again stays")
	blaze.tick(none, Blaze.LIFETIME)
	ok(tree.mark == null, "then it has melted")
	eq(blaze.marks.size(), 0, "nothing is left")


func test_there_are_never_too_many_fires() -> void:
	var blaze := _fly(&"medieval")
	var marked := 0
	var first: Blaze.Spot = null
	for spot in blaze.spots:
		if first == null:
			first = spot
		blaze.mark(spot, true, spot.centre)
		marked += 1
		if marked >= Blaze.LIMIT + 5:
			break
	ok(marked > Blaze.LIMIT, "(more things were set on fire than may burn)")
	eq(blaze.marks.size(), Blaze.LIMIT, "at most %d fires at a time" % Blaze.LIMIT)
	ok(first.mark == null, "the oldest fire went out")


func test_in_a_race_nothing_burns() -> void:
	scene = make_training(&"medieval", 1, false, false)
	ok(scene.hunt == null, "a race has no hunt and so no burning scenery")
