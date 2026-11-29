extends TestSuite
## Track curve: length, queries in track meters, coordinate system.

var path: TrackPath


func before_each() -> void:
	# Circle with 200 m radius at 100 m height
	var ctrl := PackedVector3Array()
	for i in 24:
		var a := TAU * i / 24.0
		ctrl.append(Vector3(cos(a) * 200.0, 100.0, -sin(a) * 200.0))
	path = TrackPath.new()
	path.build(ctrl)


func test_length() -> void:
	near(path.length, TAU * 200.0, 12.0, "circumference of the circle")
	ok(path.pts.size() > 500, "curve is finely sampled")
	eq(path.pts.size(), path.tans.size(), "one direction per point")


func test_positions() -> void:
	near(path.pos_at(0.0).distance_to(Vector3(200, 100, 0)), 0.0, 0.5, "start lies on the first control point")
	for s: float in [0.0, 111.0, 640.0, 1200.0]:
		var p := path.pos_at(s)
		near(Vector2(p.x, p.z).length(), 200.0, 1.5, "point at %d m lies on the circle" % int(s))
		near(p.y, 100.0, 0.01, "height at %d m" % int(s))
	near(path.pos_at(path.length + 30.0).distance_to(path.pos_at(30.0)), 0.0, 0.01, "track is closed")
	near(path.pos_at(-30.0).distance_to(path.pos_at(path.length - 30.0)), 0.0, 0.01, "negative track meters")


func test_wrap_and_delta() -> void:
	near(path.wrap_s(path.length + 5.0), 5.0, 0.001, "wrap_s after one lap")
	near(path.wrap_s(-5.0), path.length - 5.0, 0.001, "wrap_s backwards")
	near(path.delta(10.0, 60.0), 50.0, 0.001, "delta forwards")
	near(path.delta(60.0, 10.0), -50.0, 0.001, "delta backwards")
	near(path.delta(path.length - 10.0, 10.0), 20.0, 0.001, "delta across the start line")
	near(path.delta(10.0, path.length - 10.0), -20.0, 0.001, "delta backwards across the start line")


func test_closest() -> void:
	for s: float in [5.0, 300.0, 777.0, path.length - 3.0]:
		var p := path.point(s, Vector2(6.0, -4.0))
		var found := path.closest(p, s - 20.0, 80.0)
		near(path.delta(s, found), 0.0, 1.5, "closest finds track meter %d" % int(s))


func test_frame() -> void:
	for s: float in [0.0, 400.0, 900.0]:
		var b := path.frame_at(s)
		near(b.x.length(), 1.0, 0.001, "right has length 1")
		near(b.y.length(), 1.0, 0.001, "up has length 1")
		near(b.x.dot(b.y), 0.0, 0.001, "right and up are perpendicular")
		near((-b.z).dot(path.tan_at(s)), 1.0, 0.001, "-z points in the flight direction")
		near(b.y.dot(Vector3.UP), 1.0, 0.01, "up points upwards (level track)")
		near(path.point(s, Vector2(7.0, 0.0)).distance_to(path.pos_at(s)), 7.0, 0.001, "lateral offset")
		near(path.point(s, Vector2(0.0, 5.0)).y, 105.0, 0.05, "offset upwards")


func test_clearance() -> void:
	var c := path.clearance(0.0, 0.0)
	near(c.x, 200.0, 2.0, "distance from the center to the track")
	near(c.y, 100.0, 0.01, "height of the track")
	near(path.clearance(200.0, 0.0).x, 0.0, 6.0, "point below the track")
