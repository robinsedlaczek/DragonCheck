extends TestSuite
## Streckendefinitionen: Daten, Verlauf, Abstaende an Kreuzungen, Leckerlis und Winde.
## Gilt automatisch fuer jede neue Strecke in tracks.gd.


func _path(t: TrackDefinition) -> TrackPath:
	var p := TrackPath.new()
	p.build(t.control_points)
	return p


func test_list() -> void:
	var all := Tracks.all()
	ok(all.size() >= 8, "mindestens acht Strecken")
	var seen := {}
	for t in all:
		ok(not seen.has(t.id), "Kennung '%s' ist eindeutig" % t.id)
		seen[t.id] = true
		eq(Tracks.by_id(t.id), t, "by_id findet '%s'" % t.id)
		eq(all[Tracks.index_of(t.id)], t, "index_of findet '%s'" % t.id)
	for id: StringName in [&"medieval", &"scifi", &"berlin", &"silvester", &"volcano", &"clouds", &"deathstar", &"pigeons"]:
		ok(seen.has(id), "Strecke '%s' gibt es" % id)
	eq(Tracks.by_id(&"gibt_es_nicht"), all[0], "unbekannte Kennung liefert die erste Strecke")


func test_random_track() -> void:
	var seen := {}
	for i in 300:
		var id := Tracks.random_id()
		eq(Tracks.by_id(id).id, id, "Zufallsstrecke ist eine echte Strecke")
		seen[id] = true
	eq(seen.size(), Tracks.all().size(), "jede Strecke kann ausgelost werden")


func test_definitions() -> void:
	for t in Tracks.all():
		var n := "'%s'" % t.id
		ok(t.display_name != "" and t.theme != "" and t.description != "", n + " hat Name, Thema und Beschreibung")
		ok(t.world_script != null, n + " hat ein Welt-Skript")
		ok(t.laps >= 1 and t.laps <= 5, n + " hat 1 bis 5 Runden")
		ok(t.control_points.size() >= 8, n + " hat genug Kontrollpunkte")
		between(t.gate_radius, 14.0, 26.0, n + " Ringgroesse")
		ok(t.treats.size() >= 5, n + " hat Leckerlis")
		ok(t.winds.size() >= 5, n + " hat Gegenwinde")
		ok(t.outline(6).size() == t.control_points.size() * 6, n + " liefert einen Umriss fuer die Karte")


func test_length_and_race_duration() -> void:
	# Ein Rennen soll etwa 1,5 Minuten dauern: Gesamtstrecke passend zum Tempo der Drachen.
	for t in Tracks.all():
		var p := _path(t)
		between(p.length * t.laps, 3600.0, 5800.0, "'%s': Gesamtlaenge (%d m x %d)" % [t.id, int(p.length), t.laps])
		ok(int(round(p.length / t.gate_spacing)) >= 12, "'%s': genug Ringe" % t.id)


func test_course_is_flyable() -> void:
	for t in Tracks.all():
		var p := _path(t)
		var steepest := 0.0
		var tightest := 1e9
		var s := 0.0
		while s < p.length:
			steepest = maxf(steepest, absf(p.tan_at(s).y))
			# Kurvenradius aus der Richtungsaenderung ueber 20 m
			var turn := p.tan_at(s).angle_to(p.tan_at(s + 20.0))
			if turn > 0.001:
				tightest = minf(tightest, 20.0 / turn)
			s += 10.0
		ok(steepest < sin(deg_to_rad(42.0)), "'%s': Steigung hoechstens 42 Grad (ist %d)" % [t.id, int(rad_to_deg(asin(steepest)))])
		ok(tightest > 25.0, "'%s': Kurvenradius mindestens 25 m (ist %d)" % [t.id, int(tightest)])


func test_crossings_keep_distance() -> void:
	# Wo sich die Strecke selbst kreuzt oder nahe kommt, duerfen sich die Ringe nicht beruehren.
	for t in Tracks.all():
		var p := _path(t)
		var pts: Array[Vector3] = []
		var s := 0.0
		while s < p.length:
			pts.append(p.pos_at(s))
			s += 12.0
		var closest := 1e9
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				if absf(p.delta(i * 12.0, j * 12.0)) < 150.0:
					continue
				closest = minf(closest, pts[i].distance_to(pts[j]))
		ok(closest > 2.0 * t.gate_radius + 6.0, "'%s': Abstand an Kreuzungen (ist %d m)" % [t.id, int(closest)])


func test_treats_and_winds() -> void:
	for t in Tracks.all():
		var p := _path(t)
		var n := "'%s'" % t.id
		for tr: Array in t.treats:
			ok(tr[0] >= 0.0 and tr[0] < 1.0, n + ": Leckerli liegt auf der Runde")
			ok(Vector2(tr[1], tr[2]).length() <= t.gate_radius - 6.0, n + ": Leckerli liegt im Flugschlauch")
		for w: Array in t.winds:
			ok(w[0] >= 0.0 and w[0] < 1.0, n + ": Wind liegt auf der Runde")
			ok(w[3] >= 6.0 and w[3] <= 16.0, n + ": Windradius")
			ok(w[4] >= 40.0 and w[4] <= 120.0, n + ": Windlaenge")
			# Am Wind muss man vorbeikommen: neben dem Windschlauch bleibt Platz im Ring.
			var free_side := t.gate_radius + absf(w[1]) - float(w[3])
			ok(free_side >= 8.0, n + ": neben dem Wind ist Platz zum Ausweichen (%.1f m)" % free_side)
			# Kein Leckerli steckt mitten in einem Gegenwind.
			for tr: Array in t.treats:
				var along := absf(p.delta(float(w[0]) * p.length, float(tr[0]) * p.length))
				var side := Vector2(tr[1] - w[1], tr[2] - w[2]).length()
				ok(along > float(w[4]) * 0.5 or side > float(w[3]), n + ": Leckerli bei %.2f steckt nicht im Wind" % tr[0])


func test_shape_helpers() -> void:
	var t := TrackDefinition.new()
	t.ring([[0, 100, 50], [90, 100, 50], [180, 100, 50], [270, 100, 50]], 2.0)
	eq(t.control_points.size(), 4, "ring: vier Punkte")
	near(t.control_points[0].distance_to(Vector3(200, 50, 0)), 0.0, 0.001, "ring: Winkel 0 liegt auf +x, Abstand skaliert")
	near(t.control_points[1].distance_to(Vector3(0, 50, -200)), 0.0, 0.001, "ring: Winkel 90 liegt auf -z")
	t.points([[1, 2, 3], [4, 5, 6]], 10.0)
	near(t.control_points[1].distance_to(Vector3(40, 5, 60)), 0.0, 0.001, "points: Flaeche skaliert, Hoehe nicht")
	t.figure_eight(400.0, 200.0, 90.0, 30.0, 16)
	eq(t.control_points.size(), 16, "figure_eight: Punktzahl")
	near(absf(t.control_points[4].y - t.control_points[12].y), 60.0, 0.01, "figure_eight: Kreuzung in zwei Hoehen")
	near(Vector2(t.control_points[4].x, t.control_points[4].z).length(), 0.0, 0.01, "figure_eight: Kreuzung in der Mitte")
	t.trefoil(100.0, 150.0, 40.0, 24)
	eq(t.control_points.size(), 24, "trefoil: Punktzahl")
