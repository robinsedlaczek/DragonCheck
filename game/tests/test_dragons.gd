extends TestSuite
## Drachen: Daten, Modell-Generator, Haltungen.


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
	ok(defs.size() >= 2, "mindestens zwei Drachen")
	var seen := {}
	for d in defs:
		ok(not seen.has(d.id), "Kennung '%s' ist eindeutig" % d.id)
		seen[d.id] = true
		ok(d.display_name != "", "Drache '%s' hat einen Namen" % d.id)
		ok(d.description != "", "Drache '%s' hat eine Beschreibung" % d.id)
		ok(d.character != null and d.character.personality != "", "Drache '%s' hat einen Charakter" % d.id)
		ok(d.max_speed > d.cruise_speed and d.cruise_speed > 20.0, "Flugwerte von '%s' sind sinnvoll" % d.id)
		between(d.boost_factor, 1.1, 2.0, "Turbo von '%s'" % d.id)
		eq(DragonRegistry.by_id(d.id), d, "by_id findet '%s'" % d.id)
		eq(defs[DragonRegistry.index_of(d.id)], d, "index_of findet '%s'" % d.id)
	eq(DragonRegistry.by_id(&"gibt_es_nicht"), defs[0], "unbekannte Kennung liefert den ersten Drachen")


func test_red_and_blue_dragon() -> void:
	# Anforderungen D-01 bis D-06 aus Version 1
	var glut := DragonRegistry.by_id(&"ember")
	var azur := DragonRegistry.by_id(&"azur")
	eq(glut.display_name, "Glut", "roter Drache heisst Glut")
	eq(azur.display_name, "Azur", "blauer Drache heisst Azur")
	ok(glut.body_color.r > glut.body_color.b * 3.0, "Glut ist rot")
	ok(azur.body_color.b > azur.body_color.r * 2.0, "Azur ist blau")
	eq(glut.tail_tip, DragonDefinition.TailTip.SPIKE, "Glut hat einen Zacken am Schwanz")
	eq(azur.horn_type, DragonDefinition.HornType.ANTLERS, "Azur hat ein Geweih")
	ok(azur.horn_color.r > azur.horn_color.b * 2.0, "das Geweih ist braun")
	ok(glut.wing_span > azur.wing_span * 0.99 and glut.wing_chord < azur.wing_chord, "Glut: groessere, schlankere Fluegel")
	ok(azur.wing_bone > glut.wing_bone, "Azur: dickere Fluegel")


func test_model_builds_for_every_dragon() -> void:
	for d in DragonRegistry.all():
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		for part: Node3D in [v.body, v.neck1, v.neck2, v.head, v.jaw, v.shoulders[0], v.shoulders[1],
				v.wrists[0], v.wrists[1], v.hips[0], v.hips[1]]:
			ok(part != null, "'%s': alle Gelenke vorhanden" % d.id)
		ok(_count_meshes(v) >= 14, "'%s': Modell besteht aus vielen Teilen (%d)" % [d.id, _count_meshes(v)])
		ok(v.skin_materials.size() >= 3, "'%s': Haut-Materialien vorhanden" % d.id)
		between(v.rider_point().y, 0.8, 1.6, "'%s': Reiterplatz auf dem Ruecken" % d.id)
		remove_child(v)
		v.free()


func test_poses_blend_without_errors() -> void:
	var v := DragonVisual.new()
	add_child(v)
	v.setup(DragonRegistry.all()[0])
	v.set_pose(DragonVisual.Pose.STAND)
	near(v.air, 0.0, 0.0001, "STAND = am Boden")
	ok(v.body.position.y > 1.0, "im Stand ist der Rumpf ueber dem Boden")
	var stand_y := v.body.position.y
	# Durch alle Haltungen und Uebergaenge laufen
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
		ok(_all_finite(v), "Haltung %s bleibt gueltig" % str(setting))
	v.air = 0.0
	v.eat = 0.0
	v.walk = 0.0
	v.sleep = 1.0
	for i in 100:
		v._animate(0.05)
	ok(v.body.position.y < stand_y - 0.5, "im Schlaf liegt der Drache tiefer")
	v.set_pose(DragonVisual.Pose.FLY)
	near(v.air, 1.0, 0.0001, "FLY = in der Luft")
	remove_child(v)
	v.free()


func test_wing_claws_touch_ground_when_standing() -> void:
	# Anforderung: der Drache steht auf Fluegelkrallen und Hinterbeinen.
	for d in DragonRegistry.all():
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		v.set_pose(DragonVisual.Pose.STAND)
		for i in 2:
			var wrist_y := v.wrists[i].global_position.y - v.global_position.y
			between(wrist_y, -0.1, 0.7, "'%s': Fluegelkralle %d steht am Boden" % [d.id, i])
			var foot := v.hips[i].global_transform * Vector3(0.1 * (1.0 if i == 0 else -1.0), -1.36, 0.0)
			between(foot.y - v.global_position.y, -0.35, 0.35, "'%s': Fuss %d steht am Boden" % [d.id, i])
		remove_child(v)
		v.free()


# ---------------------------------------------------------------- Sattel und Zaumzeug (K-10 bis K-12)

func _is_leather(c: Color) -> bool:
	# Lederfarben: braun (rot > gruen > blau), nicht bunt und nicht grell
	return c.r > c.g and c.g > c.b and c.s < 0.8 and c.v < 0.7


func _materials_of(node: Node) -> Array[Material]:
	var list: Array[Material] = []
	for c in node.get_children():
		if c is MeshInstance3D:
			list.append((c as MeshInstance3D).mesh.surface_get_material(0))
	return list


func test_every_dragon_has_saddle_and_bridle() -> void:
	for d in DragonRegistry.all():
		ok(d.saddle_style != DragonDefinition.SaddleStyle.NONE, "'%s' hat einen Sattel" % d.id)
		ok(d.bridle, "'%s' hat Zaumzeug" % d.id)
		ok(_is_leather(d.leather_color), "'%s': Sattel und Zaumzeug sind lederfarben (%s)" % [d.id, str(d.leather_color)])
		var v := DragonVisual.new()
		add_child(v)
		v.setup(d)
		var saddle := v.body.get_node_or_null("Saddle")
		ok(saddle != null, "'%s': der Sattel sitzt auf dem Rumpf und bewegt sich mit ihm" % d.id)
		var bridle := v.head.get_node_or_null("Bridle")
		ok(bridle != null, "'%s': das Zaumzeug sitzt am Kopf" % d.id)
		ok(v.jaw.get_node_or_null("ChinStrap") != null, "'%s': der Kinnriemen sitzt am Unterkiefer (das Maul geht auf)" % d.id)
		if saddle != null:
			ok(_count_meshes(saddle) >= 3, "'%s': Sattel aus Sitz, Gurt und Beschlaegen" % d.id)
			# Der Sattel liegt auf dem Ruecken: ueber der Rumpfmitte, zwischen Schultern und Hueften.
			var box := AABB()
			var first := true
			for c in saddle.get_children():
				if c is MeshInstance3D:
					var b: AABB = (c as MeshInstance3D).mesh.get_aabb()
					box = b if first else box.merge(b)
					first = false
			between(box.get_center().z, -0.3, 0.6, "'%s': Sattel sitzt mitten auf dem Ruecken" % d.id)
			ok(box.end.y > 0.75, "'%s': Sattel ragt ueber den Ruecken" % d.id)
			ok(box.size.x < 1.9, "'%s': Sattel ist nicht breiter als der Rumpf mit Blaettern" % d.id)
			# Alle farbigen Teile sind lederfarben, Filz oder Messing - nichts Buntes.
			for m in _materials_of(saddle):
				var col: Color = (m as StandardMaterial3D).albedo_color
				ok(col.s < 0.8 and col.r >= col.b, "'%s': Sattelteil ist nicht bunt (%s)" % [d.id, str(col)])
		if bridle != null:
			for m in _materials_of(bridle):
				var col: Color = (m as StandardMaterial3D).albedo_color
				ok(col.r >= col.g and col.g >= col.b, "'%s': Zaumzeug ist aus Leder bzw. Messing (%s)" % [d.id, str(col)])
			# Unauffaellig: die Riemen sind schmal.
			var widest := 0.0
			for c in bridle.get_children():
				if c is MeshInstance3D:
					widest = maxf(widest, (c as MeshInstance3D).mesh.get_aabb().size.x)
			ok(widest < 0.7, "'%s': das Zaumzeug liegt eng am Kopf an" % d.id)
		remove_child(v)
		v.free()


func test_saddle_matches_the_dragon_kind() -> void:
	var glut := DragonRegistry.by_id(&"ember")
	var azur := DragonRegistry.by_id(&"azur")
	eq(glut.saddle_style, DragonDefinition.SaddleStyle.RACING, "Glut (schnell, schlank): Rennsattel")
	eq(azur.saddle_style, DragonDefinition.SaddleStyle.TRAIL, "Azur (kraeftig): Wandersattel")
	ok(glut.leather_color.v < azur.leather_color.v, "Glut: dunkles Leder, Azur: helles Leder")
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
	ok(sizes[1] > sizes[0] + 0.2, "der Wandersattel ist laenger als der Rennsattel (%.2f / %.2f m)" % [sizes[1], sizes[0]])


func test_dragon_without_equipment_still_builds() -> void:
	var d: DragonDefinition = DragonRegistry.all()[0].duplicate()
	d.saddle_style = DragonDefinition.SaddleStyle.NONE
	d.bridle = false
	var v := DragonVisual.new()
	add_child(v)
	v.setup(d)
	eq(v.body.get_node_or_null("Saddle"), null, "ohne Sattel")
	eq(v.head.get_node_or_null("Bridle"), null, "ohne Zaumzeug")
	ok(_count_meshes(v) >= 14, "der Drache selbst ist vollstaendig")
	remove_child(v)
	v.free()
