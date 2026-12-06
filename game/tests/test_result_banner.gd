extends TestSuite
## Result banner after a race: position at the right edge over the full height, free middle,
## tidy contents, dragon look.

var scene: RaceScene
var banner: ResultBanner


func after_each() -> void:
	if banner != null:
		remove_child(banner)
		banner.free()
		banner = null
	if scene != null:
		free_scene(scene)
		scene = null
	Game.opts.erase("no-ceremony")
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Save.data["best"].clear()
	Players.assign(1)


func _sample_data() -> Dictionary:
	return {
		"heading": "Ergebnis", "track": "Burg Drachenfels", "difficulty": "Schwierigkeit: Normal",
		"rows": [
			{"place": 1, "name": "Spieler 1 (Glut)", "time": "1:20.00", "color": Color(0.8, 0.1, 0.1), "winner": true,
				"lap": "Beste Runde  0:26.10", "detail": "Abgeprallt: 1  ·  Ringe verpasst: 0"},
			{"place": 2, "name": "Azur (Computer)", "time": "1:26.50", "color": Color(0.1, 0.2, 0.8), "winner": false,
				"lap": "", "detail": ""},
		],
		"best": "1:18.40", "new_best": false,
	}


func _make(data: Dictionary) -> void:
	banner = ResultBanner.new()
	add_child(banner)
	banner.setup(data)


## All texts shown below a node, from top to bottom.
func _texts(node: Node, out: Array[String] = []) -> Array[String]:
	for child in node.get_children():
		if child is Label:
			out.append((child as Label).text)
		_texts(child, out)
	return out


## True if a plain rectangle covers the whole screen (the old result card darkened the picture).
func _has_dim(node: Node) -> bool:
	for child in node.get_children():
		var rect := child as ColorRect
		if rect != null and rect.material == null and rect.color.a > 0.2:
			return true
		if _has_dim(child):
			return true
	return false


# ---------------------------------------------------------------- position

func test_banner_sits_at_the_right_edge_over_the_full_height() -> void:
	_make(_sample_data())
	near(banner.anchor_left, 1.0, 0.001, "anchored to the right edge (left side)")
	near(banner.anchor_right, 1.0, 0.001, "anchored to the right edge (right side)")
	near(banner.anchor_top, 0.0, 0.001, "starts at the very top")
	near(banner.anchor_bottom, 1.0, 0.001, "ends at the very bottom")
	near(banner.offset_top, 0.0, 0.001, "no gap at the top")
	near(banner.offset_bottom, 0.0, 0.001, "no gap at the bottom")
	banner._slide = 0.0
	banner._process(0.1)
	near(banner.offset_right, 0.0, 0.001, "touches the right edge of the screen")
	near(banner.offset_left, -ResultBanner.WIDTH, 0.001, "and has its fixed width")
	between(ResultBanner.WIDTH / 1920.0, 0.2, 0.36, "on a 16:9 screen it covers about a quarter to a third of the width")
	ok(not _has_dim(banner), "the rest of the picture is not darkened")
	eq(banner.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the banner does not block the rest of the screen")


func test_banner_glides_in() -> void:
	_make(_sample_data())
	banner._slide = 1.0
	banner._process(0.1)
	ok(banner.offset_left >= 0.0, "at first the banner is completely outside the screen")
	banner._slide = 0.0
	banner._process(0.1)
	ok(banner.offset_left < 0.0, "then it stands inside the screen")


# ---------------------------------------------------------------- contents

func test_contents_are_tidy_and_in_order() -> void:
	_make(_sample_data())
	var texts := _texts(banner)
	var want: Array[String] = ["ERGEBNIS", "Burg Drachenfels", "Schwierigkeit: Normal", "Spieler 1 (Glut)", "1:20.00",
		"Beste Runde  0:26.10", "Abgeprallt: 1  ·  Ringe verpasst: 0", "Azur (Computer)", "1:26.50", "BESTZEIT", "1:18.40"]
	var last := -1
	var in_order := 0
	for w in want:
		var at := texts.find(w)
		if at > last:
			in_order += 1
			last = at
	eq(in_order, want.size(), "heading, track, difficulty, dragons with times, best time - in this order")
	eq(banner.blocks.size(), 2, "one block per dragon")
	# Calm: no line is shown twice, and a dragon without extras has only name and time.
	var seen := {}
	var double := 0
	for t in texts:
		if seen.has(t):
			double += 1
		seen[t] = true
	eq(double, 0, "nothing is shown twice")
	eq(_texts(banner.blocks[1]).size(), 2, "the block of the AI opponent shows only name and time")
	eq(_texts(banner.blocks[0]).size(), 4, "the block of the player additionally shows best lap and ring statistics")
	ok(banner.menu != null and banner.menu.get_index() == banner.menu.get_parent().get_child_count() - 1, "the menu stands at the very bottom")


func test_winner_is_emphasised() -> void:
	_make(_sample_data())
	var first := banner.blocks[0].get_child(0) as ResultBanner.Crest
	var second := banner.blocks[1].get_child(0) as ResultBanner.Crest
	ok(first != null and second != null, "each block starts with a crest")
	eq(first.place, 1, "the crest of the winner shows the 1")
	eq(second.place, 2, "the second crest shows the 2")
	ok(first.winner and not second.winner, "only the crest of the winner carries a crown")
	eq(first.tint, Color(0.8, 0.1, 0.1), "the crest has the color of the dragon")
	eq(second.tint, Color(0.1, 0.2, 0.8), "also for the second dragon")
	var time_first := banner.blocks[0].get_child(1).get_child(1) as Label
	var name_first := banner.blocks[0].get_child(1).get_child(0) as Label
	var time_second := banner.blocks[1].get_child(1).get_child(1) as Label
	ok(time_first.get_theme_font_size("font_size") > time_second.get_theme_font_size("font_size"), "the time of the winner is larger")
	eq(time_first.get_theme_color("font_color"), UiKit.GOLD, "and golden")
	ok(time_first.get_theme_font_size("font_size") > name_first.get_theme_font_size("font_size"), "the time is the largest text of a block")


func test_new_best_time() -> void:
	var data := _sample_data()
	data["new_best"] = true
	_make(data)
	var texts := _texts(banner)
	ok(texts.has("NEUE BESTZEIT!"), "a new best time is announced")
	ok(not texts.has("1:18.40"), "the old best time is not shown then")


func test_dragon_look() -> void:
	_make(_sample_data())
	var back := banner.get_node("Leather") as ColorRect
	var mat := back.material as ShaderMaterial
	ok(mat != null and mat.shader.resource_path.ends_with("banner.gdshader"), "the background is drawn by the banner shader (leather with scales)")
	near(float(mat.get_shader_parameter("edge")), ResultBanner.EDGE, 0.001, "with a jagged edge")
	var code := mat.shader.code
	ok(code.contains("scales(") and code.contains("membrane") and code.contains("gold"), "scales, wing membrane and gold lines")
	var dividers := 0
	for child in banner._box.get_children():
		if child is ResultBanner.Divider:
			dividers += 1
	eq(dividers, 2, "two fine gold lines structure the banner")


# ---------------------------------------------------------------- in the race

func test_race_shows_the_banner_with_the_real_result() -> void:
	scene = make_race(&"medieval", 1)
	run_race(scene)
	var t := 0.0
	while t < 4.0 + Ceremony.INTRO + 0.5:
		step_race(scene)
		t += STEP
	eq(scene.state, RaceScene.State.RESULTS, "the result is shown")
	ok(scene.results != null and scene.results.is_inside_tree(), "as a banner")
	var data := scene.results.data
	eq(String(data["track"]), scene.def.display_name, "with the name of the track")
	ok(String(data["difficulty"]).contains("Normal"), "and the difficulty level")
	eq(data["rows"].size(), 2, "both dragons")
	eq(int(data["rows"][0]["place"]), 1, "the winner first")
	ok(bool(data["rows"][0]["winner"]) and not bool(data["rows"][1]["winner"]), "only the first one is the winner")
	var first := scene.winner()
	eq(String(data["rows"][0]["time"]), Save.format_time(first.finish_time), "with the real time of the winner")
	eq(data["rows"][0]["color"], first.def.body_color, "in the color of the winner")
	ok(String(data["rows"][0]["lap"]).begins_with("Beste Runde"), "with the best lap (the track has several laps)")
	eq(String(data["rows"][0]["detail"]), "", "ring statistics only for players, not for the AI")
	var ids: Array[String] = []
	for id in scene.results.menu._ids:
		ids.append(id)
	eq(ids, ["again", "meadow"] as Array[String], "the menu offers flying again and the dragon meadow")
	# The victory ceremony keeps the podium in the free part of the picture.
	ok(scene.ceremony._panel_share > 0.1, "the ceremony knows how much the banner covers")


func test_training_and_ring_statistics() -> void:
	scene = make_race(&"medieval", 2, Game.Mode.TRAINING, false)
	start_race(scene)
	scene.jump_to_ceremony(0)
	# The ceremony comes first (also in training).
	var t := 0.0
	while scene.state == RaceScene.State.CEREMONY and t < Ceremony.INTRO + 1.0:
		step_race(scene)
		t += STEP
	var data := scene.results.data
	eq(String(data["heading"]), "Training beendet", "training has its own heading")
	eq(data["rows"].size(), 1, "one dragon")
	ok(String(data["rows"][0]["detail"]).contains("Abgeprallt") and String(data["rows"][0]["detail"]).contains("Ringe verpasst"), "in Schwer the bounces and missed rings of the player are listed")
	ok(String(data["difficulty"]).contains("Schwer"), "the difficulty level is named")
	ok(scene.ceremony != null and scene.ceremony.loser == null, "training has a ceremony too, with the one dragon alone")
