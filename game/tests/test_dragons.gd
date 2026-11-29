extends TestSuite
## Dragons: data, model generator, poses.


func _count_meshes(node: Node) -> int:
	var n := 1 if node is MeshInstance3D else 0
	for c in node.get_children():
		n += _count_meshes(c)
	return n


func _all_finite(node: Node) -> bool:
	if node is Node3D:
		var t: Transform3D = (node as Node3D).transform
		for v: Vector3 in [t.origin, t.basis.x, t.basis.y, t.basis.z]:
			if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)):
				return false
	for c in node.get_children():
		if not _all_finite(c):
			return false
	return true


func test_registry() -> void:
	var defs := DragonRegistry.all()
	ok(defs.size() >= 2, "at least two dragons")
	var seen := {}
	for d in defs:
		ok(not seen.has(d.id), "id '%s' is unique" % d.id)
		seen[d.id] = true
		ok(d.display_name != "", "dragon '%s' has a name" % d.id)
		ok(d.description != "", "dragon '%s' has a description" % d.id)
		ok(d.character != null and d.character.personality != "", "dragon '%s' has a character" % d.id)
		ok(d.max_speed > d.cruise_speed and d.cruise_speed > 20.0, "flight values of '%s' are sensible" % d.id)
		between(d.boost_factor, 1.1, 2.0, "boost of '%s'" % d.id)
		eq(DragonRegistry.by_id(d.id), d, "by_id finds '%s'" % d.id)
		eq(defs[DragonRegistry.index_of(d.id)], d, "index_of finds '%s'" % d.id)
	eq(DragonRegistry.by_id(&"gibt_es_nicht"), defs[0], "unknown id returns the first dragon")


func test_red_and_blue_dragon() -> void:
	# Requirements D-01 to D-06 from version 1
	var glut := DragonRegistry.by_id(&"ember")
	var azur := DragonRegistry.by_id(&"azur")
	eq(glut.display_name, "Glut", "red dragon is called Glut")
	eq(azur.display_name, "Azur", "blue dragon is called Azur")
	ok(glut.body_color.r > glut.body_color.b * 3.0, "Glut is red")
	ok(azur.body_color.b > azur.body_color.r * 2.0, "Azur is blue")
	eq(glut.tail_tip, DragonDefinition.TailTip.SPIKE, "Glut has a spike on its tail")
	eq(azur.horn_type, DragonDefinition.HornType.ANTLERS, "Azur has antlers")
	ok(azur.horn_color.r > azur.horn_color.b * 2.0, "the antlers are brown")
	ok(glut.wing_span > azur.wing_span * 0.99 and glut.wing_chord < azur.wing_chord, "Glut: larger, slimmer wings")
	ok(azur.wing_bone > glut.wing_bone, "Azur: thicker wings")


func test_model_builds_for_every_dragon() -> void:
	for d in DragonRegistry.all():
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		for part: Node3D in [v.body, v.neck1, v.neck2, v.head, v.jaw, v.shoulders[0], v.shoulders[1],
				v.wrists[0], v.wrists[1], v.hips[0], v.hips[1]]:
			ok(part != null, "'%s': all joints present" % d.id)
		ok(_count_meshes(v) >= 14, "'%s': model consists of many parts (%d)" % [d.id, _count_meshes(v)])
		ok(v.skin_materials.size() >= 3, "'%s': skin materials present" % d.id)
		between(v.rider_point().y, 0.8, 1.6, "'%s': rider seat on the back" % d.id)
		remove_child(v)
		v.free()


func test_poses_blend_without_errors() -> void:
	var v := DragonVisual.new()
	add_child(v)
	v.setup(DragonRegistry.all()[0])
	v.set_pose(DragonVisual.Pose.STAND)
	near(v.air, 0.0, 0.0001, "STAND = on the ground")
	ok(v.body.position.y > 1.0, "when standing the torso is above the ground")
	var stand_y := v.body.position.y
	# Run through all poses and transitions
	for setting: Array in [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.0, 0.0], [0.5, 0.5, 0.5, 0.5]]:
		v.air = setting[0]
		v.eat = setting[1]
		v.sleep = setting[2]
		v.walk = setting[3]
		for i in 60:
			v.walk_phase += 0.2
			v.look = Vector2(sin(i * 0.3), cos(i * 0.2))
			v._animate(0.05)
			if not _all_finite(v):
				break
		ok(_all_finite(v), "pose %s stays valid" % str(setting))
	v.air = 0.0
	v.eat = 0.0
	v.walk = 0.0
	v.sleep = 1.0
	for i in 100:
		v._animate(0.05)
	ok(v.body.position.y < stand_y - 0.5, "when asleep the dragon lies lower")
	v.set_pose(DragonVisual.Pose.FLY)
	near(v.air, 1.0, 0.0001, "FLY = in the air")
	remove_child(v)
	v.free()


func test_wing_claws_touch_ground_when_standing() -> void:
	# Requirement: the dragon stands on wing claws and hind legs.
	for d in DragonRegistry.all():
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		v.set_pose(DragonVisual.Pose.STAND)
		for i in 2:
			var wrist_y := v.wrists[i].global_position.y - v.global_position.y
			between(wrist_y, -0.1, 0.7, "'%s': wing claw %d is on the ground" % [d.id, i])
			var foot := v.hips[i].global_transform * Vector3(0.1 * (1.0 if i == 0 else -1.0), -1.36, 0.0)
			between(foot.y - v.global_position.y, -0.35, 0.35, "'%s': foot %d is on the ground" % [d.id, i])
		remove_child(v)
		v.free()


# ---------------------------------------------------------------- Saddle and bridle (K-10 to K-12)

func _is_leather(c: Color) -> bool:
	# Leather colors: brown (red > green > blue), not colorful and not garish
	return c.r > c.g and c.g > c.b and c.s < 0.8 and c.v < 0.7


func _materials_of(node: Node) -> Array[Material]:
	var list: Array[Material] = []
	for c in node.get_children():
		if c is MeshInstance3D:
			list.append((c as MeshInstance3D).mesh.surface_get_material(0))
	return list


func test_every_dragon_has_saddle_and_bridle() -> void:
	for d in DragonRegistry.all():
		ok(d.saddle_style != DragonDefinition.SaddleStyle.NONE, "'%s' has a saddle" % d.id)
		ok(d.bridle, "'%s' has a bridle" % d.id)
		ok(_is_leather(d.leather_color), "'%s': saddle and bridle are leather-colored (%s)" % [d.id, str(d.leather_color)])
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		var saddle := v.body.get_node_or_null("Saddle")
		ok(saddle != null, "'%s': the saddle sits on the torso and moves with it" % d.id)
		var bridle := v.head.get_node_or_null("Bridle")
		ok(bridle != null, "'%s': the bridle sits on the head" % d.id)
		ok(v.jaw.get_node_or_null("ChinStrap") != null, "'%s': the chin strap sits on the lower jaw (the mouth opens)" % d.id)
		if saddle != null:
			ok(_count_meshes(saddle) >= 3, "'%s': saddle made of seat, girth and fittings" % d.id)
			# The saddle lies on the back: above the torso center, between shoulders and hips.
			var box := AABB()
			var first := true
			for c in saddle.get_children():
				if c is MeshInstance3D:
					var b: AABB = (c as MeshInstance3D).mesh.get_aabb()
					box = b if first else box.merge(b)
					first = false
			between(box.get_center().z, -0.3, 0.6, "'%s': saddle sits in the middle of the back" % d.id)
			ok(box.end.y > 0.75, "'%s': saddle rises above the back" % d.id)
			ok(box.size.x < 1.9, "'%s': saddle is not wider than the torso with flaps" % d.id)
			# All colored parts are leather-colored, felt or brass - nothing colorful.
			for m in _materials_of(saddle):
				var col: Color = (m as StandardMaterial3D).albedo_color
				ok(col.s < 0.8 and col.r >= col.b, "'%s': saddle part is not colorful (%s)" % [d.id, str(col)])
		if bridle != null:
			for m in _materials_of(bridle):
				var col: Color = (m as StandardMaterial3D).albedo_color
				ok(col.r >= col.g and col.g >= col.b, "'%s': bridle is made of leather or brass (%s)" % [d.id, str(col)])
			# Inconspicuous: the straps are narrow.
			var widest := 0.0
			for c in bridle.get_children():
				if c is MeshInstance3D:
					widest = maxf(widest, (c as MeshInstance3D).mesh.get_aabb().size.x)
			ok(widest < 0.7, "'%s': the bridle fits closely to the head" % d.id)
		remove_child(v)
		v.free()


func test_saddle_matches_the_dragon_kind() -> void:
	var glut := DragonRegistry.by_id(&"ember")
	var azur := DragonRegistry.by_id(&"azur")
	eq(glut.saddle_style, DragonDefinition.SaddleStyle.RACING, "Glut (fast, slim): racing saddle")
	eq(azur.saddle_style, DragonDefinition.SaddleStyle.TRAIL, "Azur (sturdy): trail saddle")
	ok(glut.leather_color.v < azur.leather_color.v, "Glut: dark leather, Azur: light leather")
	var sizes: Array[float] = []
	for d: DragonDefinition in [glut, azur]:
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		var length := 0.0
		for c in v.body.get_node("Saddle").get_children():
			if c is MeshInstance3D:
				length = maxf(length, (c as MeshInstance3D).mesh.get_aabb().size.z)
		sizes.append(length)
		remove_child(v)
		v.free()
	ok(sizes[1] > sizes[0] + 0.2, "the trail saddle is longer than the racing saddle (%.2f / %.2f m)" % [sizes[1], sizes[0]])


func test_dragon_without_equipment_still_builds() -> void:
	var d: DragonDefinition = DragonRegistry.all()[0].duplicate()
	d.saddle_style = DragonDefinition.SaddleStyle.NONE
	d.bridle = false
	var v := DragonVisual.new()
	add_child(v)
	v.setup(d)
	eq(v.body.get_node_or_null("Saddle"), null, "without saddle")
	eq(v.head.get_node_or_null("Bridle"), null, "without bridle")
	ok(_count_meshes(v) >= 14, "the dragon itself is complete")
	remove_child(v)
	v.free()
