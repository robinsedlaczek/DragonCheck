extends TestSuite
## Version 1.21: the plain HUD and the setting "Erweiterte Anzeige" (HU-01 to HU-03), and the
## track miniature in 3D that turns around the own dragon (MM-01 to MM-03).

var scene: RaceScene
var menu: MainMenu
var view: TrackView3D


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	if menu != null:
		remove_child(menu)
		menu.free()
		menu = null
	if view != null:
		view.free()
		view = null
	Game.hud_details = false
	Save.data["settings"].erase("hud_details")


func _run_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


## A miniature of 200 x 200 with a square course of 400 m: flat at height 100, except the far
## side (z = -200), which lies 60 m higher.
func _square_view() -> void:
	view = TrackView3D.new()
	view.size = Vector2(200, 200)
	var pts := PackedVector3Array()
	for i in 40:
		pts.append(Vector3(-200.0 + i * 10.0, 100.0, 200.0))
	for i in 40:
		pts.append(Vector3(200.0, 100.0, 200.0 - i * 10.0))
	for i in 40:
		pts.append(Vector3(200.0 - i * 10.0, 160.0, -200.0))
	for i in 40:
		pts.append(Vector3(-200.0, 100.0, -200.0 + i * 10.0))
	view.set_track(pts)


# ---------------------------------------------------------------- The plain HUD

func test_the_hud_is_plain_by_default() -> void:
	ok(not Game.hud_details, "the extended display is off by default")
	scene = make_race(&"silvester", 0, Game.Mode.SINGLE, false)
	start_race(scene)
	_run_seconds(1.0)
	var hud := scene.huds[0]
	hud._process(0.1)
	eq(hud.details.size(), 3, "three cards belong to the extended display")
	for card in hud.details:
		ok(not card.visible, "hidden: %s" % card.get_class())
	for value: Control in [hud._place, hud._lap, hud._time, hud._best, hud._speed, hud._boost]:
		ok(not value.is_visible_in_tree(), "place, lap, time, best lap, speed and boost are not on screen")
	ok(hud._map.is_visible_in_tree(), "the track miniature is shown")
	var name_shown := false
	for label in hud.find_children("*", "Label", true, false):
		if (label as Label).text == hud.racer.display_name() and (label as Label).is_visible_in_tree():
			name_shown = true
	ok(name_shown, "the name of the dragon is shown (%s)" % hud.racer.display_name())
	var tag := hud.name_tag
	eq(tag.text, hud.racer.display_name(), "the name sits at the lower edge")
	ok(not (tag.get_parent() is PanelContainer) and tag.get_parent() == hud, "without a card around it")
	ok(tag.modulate.a < 0.8 and tag.modulate.a > 0.5, "slightly see-through")
	ok(tag.material is ShaderMaterial, "and slanted, as if it lay on the ground")
	ok(tag.anchor_top == 1.0 and tag.anchor_left == 0.0, "at the lower left edge")
	hud.show_message("Gegenwind!", 1.0)
	hud._process(0.1)
	ok(hud._msg_card.is_visible_in_tree() and hud._msg_card.modulate.a > 0.9, "hints still appear")
	hud.big("3", 1.0)
	hud._process(0.1)
	ok(hud._big.is_visible_in_tree() and hud._big.modulate.a > 0.9, "and so does the countdown")


func test_the_extended_display_shows_everything() -> void:
	Game.hud_details = true
	scene = make_race(&"silvester", 0, Game.Mode.TWO_PLAYER, false)
	start_race(scene)
	_run_seconds(1.0)
	eq(scene.huds.size(), 2, "two players")
	for hud in scene.huds:
		hud._process(0.1)
		for value: Control in [hud._place, hud._lap, hud._time, hud._speed, hud._boost]:
			ok(value.is_visible_in_tree(), "place, lap, time, speed and boost are on screen")
		ok(hud._map.is_visible_in_tree(), "the miniature stays")
	# Switching during a race reaches the HUDs at once.
	Game.set_hud_details(false)
	for hud in scene.huds:
		ok(not hud._time.is_visible_in_tree() and hud._map.is_visible_in_tree(), "switched off: plain again")
	Game.set_hud_details(true)
	ok(scene.huds[0]._time.is_visible_in_tree(), "switched on: back")


func test_the_setting_is_remembered_and_sits_in_the_settings() -> void:
	Game.set_hud_details(true)
	ok(Game.hud_details and bool(Save.setting("hud_details", false)), "switching on is remembered")
	Game.set_hud_details(false)
	ok(not Game.hud_details and not bool(Save.setting("hud_details", true)), "and switching off")
	menu = MainMenu.new()
	add_child(menu)
	menu._show_page("settings")
	ok(menu.menu._ids.has("hud"), "the settings have the row")
	menu.menu.select("hud")
	var row := menu.menu._ids.find("hud")
	ok(menu.menu._titles[row].text.contains("Erweiterte Anzeige"), "it is called 'Erweiterte Anzeige'")
	ok(menu.menu._values[row].text.contains("aus"), "it shows 'aus'")
	menu._refresh()
	ok(menu._info.text.contains("Streckenminiatur") and menu._info.text.contains("Tempo"), "it is explained (%s)" % menu._info.text.left(40))
	menu.menu._unhandled_input(action("ui_right"))
	ok(Game.hud_details, "right switches it on")
	ok(menu.menu._values[row].text.contains("an"), "and the row shows 'an'")
	menu.menu._unhandled_input(action("ui_left"))
	ok(not Game.hud_details, "left switches it off again")


# ---------------------------------------------------------------- The miniature in 3D

func test_the_own_place_is_fixed_and_the_track_turns() -> void:
	_square_view()
	var anchor := view.size * view.anchor
	for pos: Vector3 in [Vector3(0, 100, 200), Vector3(200, 100, -50), Vector3(-37, 160, -200), Vector3(900, 30, 900)]:
		for heading: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-0.6, 0.8)]:
			view.set_view(pos, heading)
			near(view.project(pos).distance_to(anchor), 0.0, 0.001, "the own place is always at the anchor")
			var ahead := view.project(pos + Vector3(heading.x, 0, heading.y) * 100.0)
			near(ahead.x, anchor.x, 0.001, "what lies ahead is straight above it")
			ok(ahead.y < anchor.y - 5.0, "above, not below")
			var right := view.project(pos + Vector3(-heading.y, 0, heading.x) * 100.0)
			near(right.y, anchor.y, 0.001, "what lies to the right is level with it")
			ok(right.x > anchor.x + 5.0, "on the right")
	# Flying east, the north (-z) is on the left; flying west it is on the right.
	view.set_view(Vector3(0, 100, 0), Vector2(1, 0))
	ok(view.project(Vector3(0, 100, -100)).x < anchor.x, "flying east: north is on the left")
	view.set_view(Vector3(0, 100, 0), Vector2(-1, 0))
	ok(view.project(Vector3(0, 100, -100)).x > anchor.x, "flying west: north is on the right")
	view.set_view(Vector3(0, 100, 0), Vector2(0, 0))
	near(view.heading().distance_to(Vector2(-1, 0)), 0.0, 0.001, "a heading without direction keeps the last one")
	view.set_view(Vector3(0, 100, 0), Vector2(0, -5))
	near(view.heading().length(), 1.0, 0.001, "headings are brought to length 1")


func test_heights_can_be_seen() -> void:
	_square_view()
	view.set_view(Vector3(0, 100, 200), Vector2(0, -1))
	var low := view.project(Vector3(0, 100, -200))
	var high := view.project(Vector3(0, 160, -200))
	near(high.x, low.x, 0.001, "a higher place lies straight above the lower one")
	ok(high.y < low.y - 8.0, "clearly above it (%.1f pixels for 60 m)" % (low.y - high.y))
	# The view is slanted: 100 m ahead are shorter in the picture than 100 m to the side.
	var here := view.project(Vector3(0, 100, 200))
	var ahead := here.y - view.project(Vector3(0, 100, 100)).y
	var aside := view.project(Vector3(100, 100, 200)).x - here.x
	near(ahead / aside, sin(TrackView3D.TILT), 0.001, "seen from behind and above (42 degrees)")
	between(view.lift(), 1.0, 4.0, "heights are exaggerated within limits (%.1f times)" % view.lift())
	ok(view.lift() > 1.5, "a flat track is exaggerated")
	# The shadow lies below the track everywhere, and high parts are brighter.
	for p: Vector3 in [Vector3(0, 100, 200), Vector3(0, 160, -200)]:
		var foot := view.project(view.ground(p))
		near(foot.x, view.project(p).x, 0.001, "the shadow lies straight below")
		ok(foot.y > view.project(p).y + 1.0, "below the track")
	ok(view.color_at(160.0).get_luminance() > view.color_at(100.0).get_luminance() + 0.1, "high parts are brighter than low ones")
	# What is further ahead is drawn first.
	ok(view.depth_of(Vector3(0, 100, -200)) > view.depth_of(Vector3(0, 100, 100)), "depth grows along the heading")
	near(view.depth_of(Vector3(55, 300, 200)), 0.0, 0.001, "height and sideways do not count as depth")


func test_the_miniature_fits_and_draws() -> void:
	_square_view()
	add_child(view)
	eq(view.piece_count(), 160, "a short course is taken as it is")
	near(view.zoom(), 100.0 / (Vector2(400, 400).length() * 0.6), 0.001, "the scale follows the size of the track")
	# From the middle of the near side most of the square fits into the frame.
	view.set_view(Vector3(0, 100, 200), Vector2(0, -1))
	for p: Vector3 in [Vector3(0, 160, -200), Vector3(-200, 100, 0), Vector3(200, 100, 0), Vector3(0, 100, 200)]:
		ok(Rect2(Vector2.ZERO, view.size).has_point(view.project(p)), "in the frame: %s" % p)
	ok(view.clip_contents, "what leaves the frame is cut off")
	var marks: Array[Dictionary] = [
		{"pos": Vector3(100, 100, 200), "color": Color.RED, "radius": 5.0},
		{"pos": Vector3(0, 100, 200), "color": Color.BLUE, "radius": 6.0, "own": true},
	]
	view.set_markers(marks)
	eq(view.markers.size(), 2, "markers are taken over")
	var drawn := view.marker_order()
	ok(drawn[0].get("own", false) and not drawn[1].get("own", false), "the rival is drawn on top of the own arrow, so it is never hidden")
	var order := view.draw_order()
	eq(order.size(), 160, "every piece is drawn")
	ok(view.depth_of(view._points[order[0]]) >= view.depth_of(view._points[order[159]]) + 399.0, "from the far side to the near side")
	remove_child(view)
	# A long course is thinned out.
	var many := PackedVector3Array()
	for i in 2000:
		many.append(Vector3(cos(i * TAU / 2000.0) * 900.0, 50.0 + sin(i * 0.02) * 20.0, sin(i * TAU / 2000.0) * 900.0))
	view.set_track(many)
	ok(view.piece_count() <= TrackView3D.MAX_PIECES and view.piece_count() >= 200, "a long course is thinned out (%d pieces)" % view.piece_count())
	var empty := TrackView3D.new()
	empty.set_track(PackedVector3Array([Vector3.ZERO]))
	eq(empty.piece_count(), 0, "a course of one point is nothing")
	eq(empty.draw_order().size(), 0, "and nothing is drawn")
	empty.free()


func test_the_hud_turns_the_miniature_with_the_track() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.SINGLE, true)
	start_race(scene)
	var hud := scene.huds[0]
	var map := hud._map
	ok(map is TrackView3D and map.piece_count() >= 200, "the HUD shows the 3D miniature of the whole lap (%d pieces)" % map.piece_count())
	ok(map.lift() >= 1.0, "with the heights of the track")
	var headings := {}
	var worst := 0.0
	var time := 0.0
	while time < 30.0:
		step_race(scene)
		hud._process(STEP)
		time += STEP
		var r := hud.racer
		worst = maxf(worst, map.project(r.position).distance_to(map.size * map.anchor))
		var along := r.path.tan_at(r.offset)
		var want := Vector2(along.x, along.z).normalized()
		if time > 1.0:
			ok(map.heading().dot(want) > 0.7, "the miniature follows the direction of the track (%.2f)" % map.heading().dot(want)) if int(time / STEP) % 30 == 0 else null
		headings[int(round(map.heading().angle() / (PI * 0.25)))] = true
	near(worst, 0.0, 0.01, "the own dragon never leaves its place in the miniature")
	ok(headings.size() >= 5, "in half a minute the miniature has turned through most directions (%d of 8)" % headings.size())
	eq(map.markers.size(), 2, "both dragons are marked")
	var own := 0
	for m in map.markers:
		ok(m["pos"] is Vector3, "markers carry positions with height")
		if m.get("own", false):
			own += 1
	eq(own, 1, "one of them is the own dragon")
	var rival: Dictionary = map.marker_order()[1]
	ok(Rect2(Vector2.ZERO, map.size).grow(-2.0).has_point(map.project(rival["pos"])) or scene.racers[0].position.distance_to(scene.racers[1].position) > 200.0, "the rival is inside the miniature")
