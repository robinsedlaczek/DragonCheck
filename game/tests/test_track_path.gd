extends TestSuite
## Streckenkurve: Laenge, Abfragen in Streckenmetern, Koordinatensystem.

var path: TrackPath


func before_each() -> void:
	# Kreis mit 200 m Radius in 100 m Hoehe
	var ctrl := PackedVector3Array()
	for i in 24:
		var a := TAU * i / 24.0
		ctrl.append(Vector3(cos(a) * 200.0, 100.0, -sin(a) * 200.0))
	path = TrackPath.new()
	path.build(ctrl)


func test_length() -> void:
	near(path.length, TAU * 200.0, 12.0, "Kreisumfang")
	ok(path.pts.size() > 500, "Kurve ist fein abgetastet")
	eq(path.pts.size(), path.tans.size(), "je Punkt eine Richtung")


func test_positions() -> void:
	near(path.pos_at(0.0).distance_to(Vector3(200, 100, 0)), 0.0, 0.5, "Start liegt auf dem ersten Kontrollpunkt")
	for s: float in [0.0, 111.0, 640.0, 1200.0]:
		var p := path.pos_at(s)
		near(Vector2(p.x, p.z).length(), 200.0, 1.5, "Punkt bei %d m liegt auf dem Kreis" % int(s))
		near(p.y, 100.0, 0.01, "Hoehe bei %d m" % int(s))
	near(path.pos_at(path.length + 30.0).distance_to(path.pos_at(30.0)), 0.0, 0.01, "Strecke ist geschlossen")
	near(path.pos_at(-30.0).distance_to(path.pos_at(path.length - 30.0)), 0.0, 0.01, "negative Streckenmeter")


func test_wrap_and_delta() -> void:
	near(path.wrap_s(path.length + 5.0), 5.0, 0.001, "wrap_s nach einer Runde")
	near(path.wrap_s(-5.0), path.length - 5.0, 0.001, "wrap_s rueckwaerts")
	near(path.delta(10.0, 60.0), 50.0, 0.001, "delta vorwaerts")
	near(path.delta(60.0, 10.0), -50.0, 0.001, "delta rueckwaerts")
	near(path.delta(path.length - 10.0, 10.0), 20.0, 0.001, "delta ueber die Startlinie")
	near(path.delta(10.0, path.length - 10.0), -20.0, 0.001, "delta rueckwaerts ueber die Startlinie")


func test_closest() -> void:
	for s: float in [5.0, 300.0, 777.0, path.length - 3.0]:
		var p := path.point(s, Vector2(6.0, -4.0))
		var found := path.closest(p, s - 20.0, 80.0)
		near(path.delta(s, found), 0.0, 1.5, "closest findet Streckenmeter %d" % int(s))


func test_frame() -> void:
	for s: float in [0.0, 400.0, 900.0]:
		var b := path.frame_at(s)
		near(b.x.length(), 1.0, 0.001, "rechts hat Laenge 1")
		near(b.y.length(), 1.0, 0.001, "oben hat Laenge 1")
		near(b.x.dot(b.y), 0.0, 0.001, "rechts und oben stehen senkrecht")
		near((-b.z).dot(path.tan_at(s)), 1.0, 0.001, "-z zeigt in Flugrichtung")
		near(b.y.dot(Vector3.UP), 1.0, 0.01, "oben zeigt nach oben (ebene Strecke)")
		near(path.point(s, Vector2(7.0, 0.0)).distance_to(path.pos_at(s)), 7.0, 0.001, "seitlicher Versatz")
		near(path.point(s, Vector2(0.0, 5.0)).y, 105.0, 0.05, "Versatz nach oben")


func test_clearance() -> void:
	var c := path.clearance(0.0, 0.0)
	near(c.x, 200.0, 2.0, "Abstand der Mitte zur Strecke")
	near(c.y, 100.0, 0.01, "Hoehe der Strecke")
	near(path.clearance(200.0, 0.0).x, 0.0, 6.0, "Punkt unter der Strecke")
