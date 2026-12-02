extends TestSuite
## Riders and king: the three figures, their poses, the riders on the dragons in the race and
## next to them at the victory ceremony.

var scene: RaceScene
var figure: RiderVisual


func after_each() -> void:
	if figure != null:
		remove_child(figure)
		figure.free()
		figure = null
	if scene != null:
		free_scene(scene)
		scene = null
	Game.vr_active = false
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Save.data["best"].clear()
	Players.assign(1)


func _make(def: RiderDefinition, pose: RiderVisual.Pose = RiderVisual.Pose.STAND) -> RiderVisual:
	figure = RiderVisual.new()
	add_child(figure)
	figure.setup(def)
	figure.set_pose(pose, true)
	return figure


func _has(node: Node, node_name: String) -> bool:
	if node.name == node_name:
		return true
	for child in node.get_children():
		if _has(child, node_name):
			return true
	return false


func _hand_height(f: RiderVisual, i: int) -> float:
	return f.hands[i].global_position.y - f.global_position.y


# ---------------------------------------------------------------- the three figures

func test_each_dragon_has_its_rider() -> void:
	var glut := Riders.for_dragon(&"ember")
	var azur := Riders.for_dragon(&"azur")
	ok(glut != null and azur != null, "both dragons have a rider")
	ok(glut != azur, "they are two different riders")
	ok(Riders.for_dragon(&"unknown") == null, "an unknown dragon has none")
	eq(Riders.all().size(), 3, "three figures: two riders and the king")
	ok(Riders.king() != glut and Riders.king() != azur, "the king is a figure of his own")
	ok(Riders.by_id(Riders.KING) == Riders.king(), "the king can be found by his id")


func test_riders_look_like_the_picture() -> void:
	# Right-hand figure of the picture: rider of Glut.
	var mage := Riders.for_dragon(&"ember")
	eq(mage.hair, RiderDefinition.Hair.LONG_WAVY, "rider of Glut: long wavy hair")
	ok(mage.hair_color.r > mage.hair_color.b + 0.15 and mage.hair_color.r < 0.7, "brown hair")
	ok(mage.glasses, "glasses")
	ok(mage.outfit.b > mage.outfit.g + 0.2 and mage.outfit.r > mage.outfit.g + 0.15, "a purple robe")
	ok(mage.cloak.b > mage.cloak.g + 0.15, "a purple cloak")
	eq(mage.prop, RiderDefinition.Prop.STAFF, "a staff")
	ok(mage.pendant.a > 0.0 and mage.pendant.b > 0.6, "a pendant with a purple gem")
	ok(not mage.elf_ears and not mage.bow, "no elf ears, no bow")
	# Left-hand figure: rider of Azur.
	var elf := Riders.for_dragon(&"azur")
	eq(elf.hair, RiderDefinition.Hair.LONG_STRAIGHT, "rider of Azur: long straight hair")
	ok(elf.hair_color.r > 0.8 and elf.hair_color.g > 0.7 and elf.hair_color.b < 0.65, "blond hair")
	ok(elf.elf_ears and elf.circlet and elf.bow, "pointed ears, a golden circlet, bow and quiver")
	ok(not elf.glasses, "no glasses")
	ok(elf.outfit.r > 0.8 and elf.outfit.g > 0.7, "a cream and golden dress")
	ok(elf.trim.r > 0.85 and elf.trim.b < 0.4, "golden trim")
	# Figure in the middle: the king.
	var king := Riders.king()
	eq(king.hair, RiderDefinition.Hair.SHORT_CURLY, "king: short curly hair")
	ok(absf(king.hair_color.r - king.hair_color.b) < 0.08, "gray hair")
	ok(king.beard and king.glasses and king.armor and king.crown, "beard, glasses, armor and a crown")
	ok(king.outfit.b > king.outfit.r + 0.25, "blue armor")
	eq(king.prop, RiderDefinition.Prop.SWORD, "a sword")
	ok(king.height > mage.height + 0.15 and king.height > elf.height + 0.15, "the king is taller than the riders")


func test_figures_are_built_with_their_things() -> void:
	var wanted := {
		&"mage": ["Staff", "Orb", "Glasses", "Pendant", "Hair", "Cape"],
		&"elf": ["Bow", "Quiver", "Circlet", "Hair", "Cape"],
		Riders.KING: ["Sword", "Runes", "Crown", "Beard", "Glasses", "FurCollar", "Cape"],
	}
	for def in Riders.all():
		_make(def)
		var missing := 0
		for part: String in wanted[def.id]:
			if not _has(figure, part):
				missing += 1
		eq(missing, 0, "%s carries everything from the picture" % def.id)
		near(figure.hip_height(), 0.52 * def.height, 0.001, "%s: the hips are at about half the body height" % def.id)
		between(figure.eye_height(), def.height * 0.85, def.height, "%s: the eyes are near the top" % def.id)
		ok(figure.head.global_position.y > figure.pelvis.global_position.y, "%s stands upright" % def.id)
		near(figure.knees[0].global_position.y - figure.global_position.y, 0.27 * def.height, 0.05, "%s: knees between hips and feet" % def.id)
		remove_child(figure)
		figure.free()
		figure = null
	_make(Riders.for_dragon(&"azur"))
	ok(not _has(figure, "Staff") and not _has(figure, "Glasses") and not _has(figure, "Crown"), "the rider of Azur has neither staff nor glasses nor crown")


func test_poses() -> void:
	var def := Riders.for_dragon(&"azur")
	_make(def, RiderVisual.Pose.STAND)
	var stand_hand := _hand_height(figure, 1)
	ok(stand_hand < figure.hip_height() + 0.1, "standing: the arms hang down")
	figure.set_pose(RiderVisual.Pose.CHEER, true)
	ok(_hand_height(figure, 0) > def.height and _hand_height(figure, 1) > def.height, "cheering: both hands above the head")
	figure.set_pose(RiderVisual.Pose.RIDE, true)
	var knee_side := absf(figure.to_local(figure.knees[0].global_position).x)
	ok(knee_side > 0.2 * def.height, "riding: the legs are spread to sit astride")
	ok(figure.knees[0].global_position.y > figure.global_position.y + 0.35 * def.height, "riding: the knees are raised")
	figure.set_pose(RiderVisual.Pose.COMFORT, true)
	var reach := figure.to_local(figure.hands[1].global_position)
	ok(reach.z < -0.2 * def.height, "comforting: one hand reaches forward to the dragon")
	figure.set_pose(RiderVisual.Pose.WALK, true)
	figure.walk_phase = PI * 0.5
	figure._animate(0.0)
	var a := figure.to_local(figure.knees[0].global_position).z
	var b := figure.to_local(figure.knees[1].global_position).z
	ok(absf(a - b) > 0.1 * def.height, "walking: one leg in front, one behind")
	# Talking: the hands move, the feet stay where they are.
	figure.set_pose(RiderVisual.Pose.TALK, true)
	var lowest := 1e9
	var highest := -1e9
	for i in 200:
		figure._animate(0.1)
		var h := maxf(_hand_height(figure, 0), _hand_height(figure, 1))
		lowest = minf(lowest, h)
		highest = maxf(highest, h)
	ok(highest - lowest > 0.08 * def.height, "talking: the hands gesture")
	near(figure.position.length(), 0.0, 0.001, "talking: the figure stays on the spot")
	# Transitions are soft.
	figure.set_pose(RiderVisual.Pose.STAND, true)
	figure.set_pose(RiderVisual.Pose.CHEER)
	figure._animate(0.05)
	var mid := _hand_height(figure, 1)
	ok(mid > stand_hand + 0.01 and mid < def.height, "a pose change blends over a moment")


func test_king_poses() -> void:
	_make(Riders.king(), RiderVisual.Pose.STAND)
	var sword := figure.prop
	ok(sword != null and sword.name == "Sword", "the king holds his sword")
	near(sword.rotation.x, 0.0, 0.01, "standing: the blade points down")
	near(sword.global_position.distance_to(figure.hands[0].global_position), 0.0, 0.05, "the sword is in his right hand")
	figure.set_pose(RiderVisual.Pose.SALUTE, true)
	near(absf(sword.rotation.x), PI, 0.01, "saluting: the sword is raised, blade up")
	ok(_hand_height(figure, 0) > figure.def.height, "the sword hand is above his head")


# ---------------------------------------------------------------- in the race

func test_riders_sit_on_their_dragons_in_the_race() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, false)
	for r in scene.racers:
		ok(r.rider != null, "%s carries a rider" % r.def.display_name)
		eq(r.rider.def, Riders.for_dragon(r.def.id), "%s carries its own rider" % r.def.display_name)
		eq(r.rider.pose, RiderVisual.Pose.RIDE, "she sits in the riding pose")
		eq(r.visual.rider, r.rider, "the dragon knows its rider")
		ok(r.rider.get_parent() == r.visual.body, "she moves with the body of the dragon")
		var hips := r.rider.pelvis.global_position
		var seat := r.visual.body.to_global(r.visual.seat)
		ok(hips.distance_to(seat) < 0.35, "her hips rest on the saddle (%.2f m away)" % hips.distance_to(seat))
		var layers := 0
		for child in r.rider.get_children():
			if child is MeshInstance3D:
				layers |= (child as MeshInstance3D).layers
		ok(_only_layer(r.rider, Racer.rider_layer(r.index)), "she is drawn on her own render layer")
	start_race(scene)
	var t := 0.0
	while t < 2.0:
		step_race(scene)
		t += STEP
	var r0 := scene.racers[0]
	ok(r0.rider.global_position.distance_to(r0.global_position) < 3.0, "in flight the rider stays on the dragon")
	# Meadow dragons carry no rider (the riders stand at their house).
	var free_dragon := DragonVisual.new()
	add_child(free_dragon)
	free_dragon.setup(DragonRegistry.by_id(&"ember"))
	ok(free_dragon.rider == null, "a dragon without a race carries no rider")
	var mounted := free_dragon.mount(Riders.for_dragon(&"ember"))
	ok(free_dragon.rider == mounted, "mounting seats the rider")
	free_dragon.dismount()
	ok(free_dragon.rider == null, "dismounting takes her off again")
	remove_child(free_dragon)
	free_dragon.free()


func _only_layer(node: Node, mask: int) -> bool:
	if node is VisualInstance3D and (node as VisualInstance3D).layers != mask:
		return false
	for child in node.get_children():
		if not _only_layer(child, mask):
			return false
	return true


# ---------------------------------------------------------------- at the ceremony

func test_riders_stand_next_to_their_dragons_at_the_ceremony() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	scene.jump_to_ceremony(1)
	var c := scene.ceremony
	ok(c.winner_rider != null and c.loser_rider != null, "both riders are at the ceremony")
	eq(c.winner_rider.def, Riders.for_dragon(c.winner.def.id), "the winner's rider belongs to the winning dragon")
	eq(c.loser_rider.def, Riders.for_dragon(c.loser.def.id), "the loser's rider belongs to the losing dragon")
	ok(c.winner.rider == null and c.loser.rider == null, "nobody sits on a dragon: the riders stand next to them")
	near(c.winner_rider.position.y, Ceremony.PODIUM_HEIGHT, 0.01, "the winning rider stands on the podium")
	var half := Ceremony.PODIUM_SIZE * 0.5
	ok(absf(c.winner_rider.position.x - Ceremony.WINNER_SPOT.x) < half.x and absf(c.winner_rider.position.z) < half.z, "inside the podium, next to her dragon")
	ok(c.winner_rider.position.distance_to(c.winner.position) < 3.5, "close to her dragon")
	near(c.loser_rider.position.y, 0.0, 0.01, "the losing rider stands below, on the floor")
	ok(c.loser_rider.position.distance_to(c.loser.position) < 5.0, "next to her dragon")
	eq(c.winner_rider.pose, RiderVisual.Pose.CHEER, "the winning rider cheers")
	eq(c.loser_rider.pose, RiderVisual.Pose.COMFORT, "the losing rider comforts her dragon")
	# The winning rider jumps into the air, the losing one stays on the ground.
	var top := 0.0
	var loser_top := 0.0
	var t := 0.0
	while t < Ceremony.HOP_CYCLE * 2.0:
		step_race(scene)
		t += STEP
		top = maxf(top, c.winner_rider.position.y - Ceremony.PODIUM_HEIGHT)
		loser_top = maxf(loser_top, c.loser_rider.position.y)
	ok(top > Ceremony.RIDER_JUMP * 0.8, "the winning rider jumps into the air (%.2f m)" % top)
	near(loser_top, 0.0, 0.001, "the losing rider does not jump")
	# She looks at her dragon's head.
	var to_head := c.loser.head.global_position - c.loser_rider.global_position
	to_head.y = 0.0
	var facing := -c.loser_rider.global_basis.z
	ok(facing.dot(to_head.normalized()) > 0.3, "the losing rider is turned to her dragon")


func test_king_is_at_the_ceremony() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	scene.jump_to_ceremony(0)
	var c := scene.ceremony
	ok(c.king != null and c.king.def == Riders.king(), "the king is there")
	eq(c.king.pose, RiderVisual.Pose.SALUTE, "he salutes the winner")
	near(c.king.position.y, 0.0, 0.01, "he stands on the platform")
	ok(absf(c.king.position.x - Ceremony.WINNER_SPOT.x) > Ceremony.PODIUM_SIZE.x * 0.5, "beside the podium, not on it")
	ok(c.king.position.length() < Ceremony.PLATFORM_RADIUS - 1.0, "on the platform")
	ok(c.king.position.distance_to(c.loser.position) > 6.0, "not in the way of the losing dragon")
