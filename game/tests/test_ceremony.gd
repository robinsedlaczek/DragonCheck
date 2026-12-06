extends TestSuite
## Victory ceremony after a race: race flow, podium, cheering winner with crown and garland,
## crestfallen loser, fireworks, cross-fade, skipping, and the cases without a ceremony.

var scene: RaceScene


func after_each() -> void:
	if scene != null:
		free_scene(scene)
		scene = null
	Game.opts.erase("split")
	Game.opts.erase("no-ceremony")
	Game.opts.erase("ceremony")
	Game.vr_active = false
	Game.mode = Game.Mode.SINGLE
	Game.difficulty = 0
	Game.track_id = &"medieval"
	Players.assign(1)
	# Times set by these tests must not stay in the (test) save file as best times.
	Save.data["best"].clear()


func _run_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


## Builds a race and ends it at once with the given dragon as the winner.
func _finish(track: StringName, winner_index: int, mode: int = Game.Mode.SINGLE, autopilot: bool = true) -> void:
	scene = make_race(track, 0, mode, autopilot)
	start_race(scene)
	_run_seconds(1.0)
	scene.jump_to_ceremony(winner_index)


func _find(node: Node, node_name: String) -> Node:
	if node.name == node_name:
		return node
	for child in node.get_children():
		var hit := _find(child, node_name)
		if hit != null:
			return hit
	return null


# ---------------------------------------------------------------- race flow

func test_ceremony_follows_a_won_race() -> void:
	_finish(&"medieval", 0)
	eq(scene.state, RaceScene.State.CEREMONY, "after the race the victory ceremony begins")
	ok(scene.ceremony != null, "the ceremony scene exists")
	eq(scene.ceremony.winner.def.id, scene.racers[0].def.id, "the dragon in first place stands on the podium")
	eq(scene.ceremony.loser.def.id, scene.racers[1].def.id, "the other dragon is the loser")
	ok(scene.ceremony.camera.current, "the picture shows the ceremony")
	var hidden := 0
	for r in scene.racers:
		if not r.visible and not r.active:
			hidden += 1
	eq(hidden, 2, "the racing dragons stand still and are hidden")
	var shown := 0
	for h in scene.huds:
		if h.visible:
			shown += 1
	for h in scene.highlights:
		if h.visible:
			shown += 1
	eq(shown, 0, "HUDs and ring highlights are hidden during the ceremony")
	eq(scene.get_node_or_null("Ceremony"), scene.ceremony, "the ceremony belongs to the race scene")


func test_the_winner_is_whoever_finished_first() -> void:
	_finish(&"medieval", 1)
	eq(scene.winner(), scene.racers[1], "the second dragon won")
	eq(scene.ceremony.winner.def.id, scene.racers[1].def.id, "so the second dragon stands on the podium")
	eq(scene.ceremony.loser.def.id, scene.racers[0].def.id, "and the first one looks on")


func test_result_panel_appears_after_the_ceremony() -> void:
	_finish(&"medieval", 0)
	_run_seconds(Ceremony.INTRO - 1.0)
	eq(scene.state, RaceScene.State.CEREMONY, "the ceremony runs for about seven seconds")
	eq(Game.last_results.size(), 0, "no result yet")
	_run_seconds(1.5)
	eq(scene.state, RaceScene.State.RESULTS, "then the result appears")
	eq(Game.last_results.size(), 2, "with both dragons")
	eq(Game.last_results[0]["dragon"], scene.racers[0].def.id, "the winner comes first")
	ok(scene.ceremony != null and scene.ceremony.is_inside_tree(), "the ceremony keeps running behind the result panel")
	var before := scene.ceremony.time
	var near_z := scene.ceremony.camera.position.z
	_run_seconds(3.0)
	ok(scene.ceremony.camera.position.z > near_z + 3.0, "the camera pulls back a little")
	var to_podium := (scene.ceremony.winner.position - scene.ceremony.camera.position).normalized()
	ok(scene.ceremony.camera.basis.x.dot(to_podium) < -0.05, "and turns, so that the podium stands left of the middle - in the part the banner leaves free")
	ok(scene.ceremony.time > before + 0.9, "the winner keeps celebrating")
	ok(not scene.racers[0].active, "the race itself stays frozen")


func test_ceremony_can_be_skipped() -> void:
	_finish(&"medieval", 0)
	_run_seconds(0.5)
	scene._unhandled_input(action("ui_accept"))
	eq(scene.state, RaceScene.State.CEREMONY, "in the first second A does not skip (protection against a held button)")
	_run_seconds(1.0)
	scene._unhandled_input(action("ui_accept"))
	eq(scene.state, RaceScene.State.RESULTS, "after that A jumps to the result")


func test_ceremony_after_a_real_finish() -> void:
	scene = make_race(&"medieval")
	run_race(scene)
	var first := scene.winner()
	ok(first != null and first.is_finished(), "somebody won the race")
	_run_seconds(4.0)
	eq(scene.state, RaceScene.State.CEREMONY, "three seconds after the finish the ceremony begins")
	eq(scene.ceremony.winner.def.id, first.def.id, "the real winner stands on the podium")


# ---------------------------------------------------------------- without a ceremony

func test_ceremony_for_a_dragon_alone() -> void:
	scene = make_race(&"medieval", 0, Game.Mode.TRAINING, false)
	start_race(scene)
	eq(scene.racers.size(), 1, "in training one dragon flies alone")
	ok(not scene.wants_ceremony(), "no ceremony before it has finished")
	scene.jump_to_ceremony(0)
	eq(scene.state, RaceScene.State.CEREMONY, "the training ends with a ceremony too")
	var c := scene.ceremony
	ok(c != null and c.camera.current, "the picture shows the ceremony")
	eq(c.winner.def.id, scene.racers[0].def.id, "the dragon stands on the podium")
	ok(c.loser == null and c.loser_rider == null, "there is no loser")
	ok(c.winner_rider != null and c.king != null, "its rider and the king are there")
	ok(c.storm == null, "no thundercloud at the castle")
	_run_seconds(Ceremony.INTRO + 0.5)
	eq(scene.state, RaceScene.State.RESULTS, "then the result appears")
	eq(Game.last_results.size(), 1, "with the one dragon")
	near(Save.best_time(&"medieval"), 0.0, 0.001, "the invented time of the test helper is not saved as a best time")


# ---------------------------------------------------------------- the thundercloud of Taubenstadt

## Ends a race in Taubenstadt with dirty dragons and starts the ceremony.
func _dirty_finish(mode: int, autopilot: bool) -> void:
	scene = make_race(&"pigeons", 0, mode, autopilot)
	start_race(scene)
	for i in scene.racers.size():
		scene.racers[i].add_soil(0.75 - 0.25 * i)
	scene.jump_to_ceremony(0)


func _storm_seconds(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


func test_thundercloud_washes_the_dragons_after_taubenstadt() -> void:
	_dirty_finish(Game.Mode.SINGLE, true)
	var c := scene.ceremony
	near(c.winner.soil, 0.75, 0.001, "the winner arrives as dirty as it finished")
	near(c.loser.soil, 0.5, 0.001, "and so does the loser")
	ok(c.storm != null and c.storm.get_parent() == c, "a thundercloud belongs to the ceremony")
	ok(c.storm.position.distance_to(Thundercloud.PLACE) > 20.0 and not c.storm.rain.emitting, "at first it is far away and dry")
	_storm_seconds(Thundercloud.RAIN_FROM + 0.3)
	near(c.storm.position.distance_to(Thundercloud.PLACE), 0.0, 0.5, "then it hangs above the dragons")
	ok(c.storm.position.y > c.winner.position.y + 5.0 and absf(c.storm.position.x - Ceremony.WINNER_SPOT.x) < Thundercloud.HALF_SIZE.x and absf(c.storm.position.x - Ceremony.LOSER_SPOT.x) < Thundercloud.HALF_SIZE.x, "above both of them")
	ok(c.storm.rain.emitting, "and it rains")
	near(c.winner.soil, 0.75, 0.01, "the dirt is still there")
	_storm_seconds(1.6)
	between(c.winner.soil, 0.05, 0.7, "the rain washes the dirt off bit by bit (%.2f)" % c.winner.soil)
	ok(c.loser.soil < 0.5, "the loser gets cleaner too")
	ok(c.storm.claps >= 1, "it thunders")
	_storm_seconds(Thundercloud.CLEAN_AT - c.time + 0.1)
	near(c.winner.soil, 0.0, 0.001, "the winner is clean")
	near(c.loser.soil, 0.0, 0.001, "the loser is clean")
	ok(c.time < Ceremony.INTRO, "before the result appears")
	for m in c.winner.soil_materials:
		near(float(m.get_shader_parameter("soil")), 0.0, 0.001, "skin and wings show no dirt any more")
	_storm_seconds(Thundercloud.LEAVE_FROM + Thundercloud.LEAVE_SECONDS - c.time + 0.2)
	ok(not c.storm.rain.emitting and not c.storm.visible, "the rain stops and the cloud drifts away")
	eq(c.storm.claps, Thundercloud.FLASHES.size(), "it thundered with every flash")
	near(scene.racers[0].soil, 0.75, 0.001, "(the hidden racing dragon is not touched)")


func test_thundercloud_in_every_game_mode() -> void:
	for mode: int in [Game.Mode.TWO_PLAYER, Game.Mode.TRAINING]:
		_dirty_finish(mode, mode != Game.Mode.TRAINING)
		var c := scene.ceremony
		ok(c != null and c.storm != null, "mode %d: the thundercloud comes" % mode)
		near(c.winner.soil, 0.75, 0.001, "the dragon arrives dirty")
		eq(c.loser == null, mode == Game.Mode.TRAINING, "alone in training, two dragons otherwise")
		_storm_seconds(Thundercloud.CLEAN_AT + 0.1)
		near(c.winner.soil, 0.0, 0.001, "and is rained clean")
		if c.loser != null:
			near(c.loser.soil, 0.0, 0.001, "like the other one")
		free_scene(scene)
		scene = null


func test_thundercloud_only_after_taubenstadt_and_its_timeline() -> void:
	for track in Tracks.all():
		scene = make_race(track.id)
		eq(scene.world.washes_at_ceremony(), track.id == &"pigeons", "%s: a thundercloud only after Taubenstadt" % track.id)
		free_scene(scene)
		scene = null
	_finish(&"medieval", 0)
	ok(scene.ceremony.storm == null, "no cloud at the castle")
	near(Thundercloud.wetness_at(Thundercloud.RAIN_FROM), 0.0, 0.001, "nothing is washed before it rains")
	near(Thundercloud.wetness_at(Thundercloud.CLEAN_AT), 1.0, 0.001, "everything is washed in the end")
	ok(Thundercloud.CLEAN_AT < Thundercloud.RAIN_TO and Thundercloud.RAIN_TO < Ceremony.INTRO, "the rain ends before the result appears")
	var last := -1.0
	var rising := true
	for i in 60:
		var w := Thundercloud.wetness_at(i * 0.1)
		rising = rising and w >= last
		last = w
	ok(rising, "the washing never goes backwards")
	for at in Thundercloud.FLASHES:
		ok(Thundercloud.raining_at(at), "lightning at %.1f s falls into the rain" % at)
		ok(Thundercloud.flash_at(at + 0.02) > 0.3 and Thundercloud.flash_at(at - 0.05) < 0.001 and Thundercloud.flash_at(at + Thundercloud.FLASH_SECONDS + 0.05) < 0.001, "a flash is short and bright")


func test_no_ceremony_in_vr_or_when_switched_off() -> void:
	scene = make_race(&"medieval")
	start_race(scene)
	scene.racers[0].place = 1
	scene.racers[1].place = 2
	ok(not scene.wants_ceremony(), "no ceremony before anybody has finished")
	scene.racers[0].finish_time = 70.0
	ok(scene.wants_ceremony(), "a finished race with two dragons gets a ceremony")
	Game.vr_active = true
	ok(not scene.wants_ceremony(), "not in VR")
	Game.vr_active = false
	Game.opts["no-ceremony"] = "1"
	ok(not scene.wants_ceremony(), "not with --no-ceremony")


# ---------------------------------------------------------------- the scene itself

func test_winner_stands_on_the_podium_and_hops() -> void:
	_finish(&"medieval", 0)
	var c := scene.ceremony
	near(c.winner.position.x, Ceremony.WINNER_SPOT.x, 0.01, "the winner stands on the podium spot")
	ok(Ceremony.PODIUM_HEIGHT >= 1.0, "the podium is a real step up")
	ok(_find(c, "Podium") != null and _find(c, "Number") != null, "there is a podium with a number")
	eq((_find(c, "Number") as MeshInstance3D).mesh.text, "1", "the number on the podium is 1")
	near(c.loser.position.y, 0.0, 0.01, "the loser stands on the floor next to the podium")
	ok(absf(c.loser.position.x - c.winner.position.x) > Ceremony.PODIUM_SIZE.x * 0.5 + 2.0, "next to the podium, not on it")
	var lowest := 1e9
	var highest := -1e9
	var loser_moved := 0.0
	var t := 0.0
	while t < Ceremony.HOP_CYCLE * 2.0:
		step_race(scene)
		t += STEP
		lowest = minf(lowest, c.winner.position.y)
		highest = maxf(highest, c.winner.position.y)
		loser_moved = maxf(loser_moved, absf(c.loser.position.y))
	near(lowest, Ceremony.PODIUM_HEIGHT, 0.01, "between hops the winner stands on the podium")
	ok(highest > Ceremony.PODIUM_HEIGHT + Ceremony.HOP_HEIGHT * 0.8, "the winner hops into the air")
	near(loser_moved, 0.0, 0.001, "the loser does not hop")
	near(Ceremony.hop_at(0.0), 0.0, 0.001, "a hop starts on the ground")
	ok(Ceremony.hop_at(0.27) > Ceremony.HOP_HEIGHT * 0.9, "and reaches its height in the middle")
	near(Ceremony.hop_at(Ceremony.HOP_CYCLE - 0.3), 0.0, 0.001, "after two hops there is a short rest")


func test_winner_cheers_and_loser_is_crestfallen() -> void:
	_finish(&"medieval", 0)
	var c := scene.ceremony
	near(c.winner.cheer, 1.0, 0.001, "the winner cheers")
	near(c.winner.sad, 0.0, 0.001, "and is not sad")
	near(c.loser.sad, 1.0, 0.001, "the loser is crestfallen")
	near(c.loser.cheer, 0.0, 0.001, "and does not cheer")
	_run_seconds(3.0)
	# Head height above the feet: high for the winner, hanging for the loser.
	var winner_head := c.winner.head.global_position.y - c.winner.global_position.y
	var loser_head := c.loser.head.global_position.y - c.loser.global_position.y
	ok(winner_head > loser_head + 1.5, "the winner holds its head high, the loser lets it hang (%.1f m and %.1f m)" % [winner_head, loser_head])
	ok(loser_head < 1.9, "the loser's head hangs below its back")
	# The winner throws up its wings: the wing claws are above the shoulders.
	# (The wings flutter, so look at a whole hop cycle.)
	var lift := [-1e9, -1e9]
	var seen := 0.0
	while seen < Ceremony.HOP_CYCLE:
		step_race(scene)
		seen += STEP
		for i in 2:
			lift[i] = maxf(lift[i], c.winner.wrists[i].global_position.y - c.winner.shoulders[i].global_position.y)
	ok(lift[0] > 0.3 and lift[1] > 0.3, "the winner throws up both wings")
	var wings_down := 0
	for i in 2:
		if c.loser.wrists[i].global_position.y < c.loser.shoulders[i].global_position.y:
			wings_down += 1
	eq(wings_down, 2, "the loser's wings stay on the ground")
	# Now and then the loser glances over at the winner.
	var glanced := false
	var looked_down := false
	var t := 0.0
	while t < 6.5:
		step_race(scene)
		t += STEP
		if c.loser.glance < -0.5:
			glanced = true
		if c.loser.glance > 0.0:
			looked_down = true
	ok(glanced and looked_down, "mostly the loser looks at the ground, now and then over at the winner")


func test_winner_is_decorated() -> void:
	_finish(&"medieval", 0)
	var c := scene.ceremony
	var crown := c.winner.head.get_node_or_null("Crown")
	ok(crown != null, "the winner wears a crown on its head")
	ok(crown.get_node_or_null("Gold") != null and crown.get_node_or_null("Gems") != null, "the crown is golden and set with gems")
	var gold := (crown.get_node("Gold") as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
	ok(gold.metallic > 0.9 and gold.albedo_color.r > 0.9 and gold.albedo_color.b < 0.4, "the crown is made of gold")
	ok(crown.position.y > 0.15, "the crown sits on top of the head")
	ok(c.winner.neck1.get_node_or_null("Garland") != null, "and a garland of flowers around the neck")
	ok(c.loser.head.get_node_or_null("Crown") == null, "the loser has no crown")
	ok(c.loser.neck1.get_node_or_null("Garland") == null, "and no garland")
	# The racing dragons themselves stay undecorated.
	ok(scene.racers[0].visual.head.get_node_or_null("Crown") == null, "the crown only exists at the ceremony")


func test_fireworks_and_festive_set() -> void:
	_finish(&"medieval", 0)
	var c := scene.ceremony
	ok(c.fireworks != null and c.fireworks.multimesh.instance_count >= 500, "a firework display with many sparks")
	var mat := c.fireworks.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	ok(mat.shader.resource_path.ends_with("fireworks.gdshader"), "it uses the fireworks shader")
	ok(float(mat.get_shader_parameter("burst_radius")) < 15.0, "it is a small display")
	ok(_find(c, "Platform") != null and _find(c, "Bunting") != null, "platform and bunting are there")
	var lights := 0
	for child in c.get_children():
		if child is Light3D:
			lights += 1
	ok(lights >= 2, "the ceremony brings its own light (for dark worlds)")
	# The camera looks at the podium and slowly moves in.
	var start := c.camera.position
	_run_seconds(4.0)
	ok(c.camera.position.z < start.z - 2.0, "the camera moves in")
	var to_winner := (c.winner.position - c.camera.position).normalized()
	ok((-c.camera.basis.z).dot(to_winner) > 0.9, "the camera looks at the winner")


func test_dragon_poses() -> void:
	var calm := DragonVisual.new()
	add_child(calm)
	calm.setup(DragonRegistry.by_id(&"ember"))
	calm.set_pose(DragonVisual.Pose.STAND)
	calm._animate(5.0)
	var normal := calm.head.global_position.y
	calm.cheer = 1.0
	calm._animate(5.0)
	var cheering := calm.head.global_position.y
	calm.cheer = 0.0
	calm.sad = 1.0
	calm._animate(5.0)
	calm._animate(5.0)
	var hanging := calm.head.global_position.y
	ok(cheering > normal, "when cheering the head is held higher than normal")
	ok(hanging < normal - 0.8, "when crestfallen the head hangs clearly lower")
	calm.sad = 0.0
	calm._animate(5.0)
	calm._animate(5.0)
	near(calm.head.global_position.y, normal, 0.25, "afterwards the dragon stands normally again")
	remove_child(calm)
	calm.free()


# ---------------------------------------------------------------- place and screen

func test_split_screen_is_taken_down_for_the_ceremony() -> void:
	_finish(&"medieval", 1, Game.Mode.TWO_PLAYER, false)
	eq(scene._views.size(), 2, "the race had two views")
	ok(not get_tree().root.disable_3d, "the ceremony uses the whole screen")
	ok(not scene._split_layer.visible, "the two half pictures are hidden")
	var stopped := 0
	for svp in scene._views:
		if svp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			stopped += 1
	eq(stopped, 2, "the two half pictures are no longer rendered")
	eq(scene.ceremony.winner.def.id, scene.racers[1].def.id, "player 2 won and stands on the podium")


func test_platform_is_free_on_every_track() -> void:
	for def in Tracks.all():
		_finish(def.id, 0)
		var spot := scene.ceremony.position
		var blocked := scene.world.push_out(spot, 20.0).distance_to(spot) > 0.05
		ok(not blocked, "%s: no building stands in the platform" % def.display_name)
		ok(spot.y - 12.0 > scene.world.height_at(spot.x, spot.z), "%s: the platform floats above the ground" % def.display_name)
		ok(spot.distance_to(scene.path.pos_at(0.0)) < 500.0, "%s: the platform is near the start ring" % def.display_name)
		near(scene.ceremony.basis.y.dot(Vector3.UP), 1.0, 0.001, "%s: the platform is level" % def.display_name)
		free_scene(scene)
		scene = null


func test_cross_fade_without_a_picture() -> void:
	ok(not Game.cross_fade(0.5), "without a picture (test run) there is nothing to fade")
	ok(Game._fade == null, "and nothing is left on the screen")
