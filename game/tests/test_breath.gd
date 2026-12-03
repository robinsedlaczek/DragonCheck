extends TestSuite
## Breathing fire and ice in the race: LT triggers it, a dragon inside the stream slows down for
## as long as it is hit, the AI opponent uses it against players.


## Pilot with fixed inputs.
class StubPilot extends Pilot:
	var steer_v := Vector2.ZERO
	var throttle_v := 0.0
	var breath_v := false

	func steer() -> Vector2:
		return steer_v

	func throttle() -> float:
		return throttle_v

	func breath() -> bool:
		return breath_v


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
	Players.assign(1)


func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		step_race(scene)
		t += STEP


## Runs the race while the hunter is kept straight behind the prey, pointing at it.
func _hunt(seconds: float, gap: float = 22.0) -> void:
	var hunter := scene.racers[0]
	var prey := scene.racers[1]
	var t := 0.0
	while t < seconds:
		hunter.position = prey.position - prey.forward() * gap
		hunter.yaw = prey.yaw
		hunter.pitch = prey.pitch
		step_race(scene)
		t += STEP


## Removes treats and headwinds, so that nothing but the breath changes the speed.
func _clear_track() -> void:
	for t in scene.treats:
		t.queue_free()
	scene.treats.clear()
	scene.winds.clear()


## A running race with two dragons under test control: the hunter flies behind the prey.
## gap = how many meters the prey is ahead, side = its sideways offset in meters.
func _chase(gap: float, side: float = 0.0, mode: int = Game.Mode.SINGLE, autopilot: bool = true) -> Array[StubPilot]:
	scene = make_race(&"scifi", 0, mode, autopilot)
	start_race(scene)
	_clear_track()
	var pilots: Array[StubPilot] = []
	for i in 2:
		var p := StubPilot.new()
		scene.racers[i].pilot = p
		pilots.append(p)
	scene.racers[0]._place_on_track(60.0, Vector2.ZERO)
	scene.racers[1]._place_on_track(60.0 + gap, Vector2(side, 0.0))
	for r in scene.racers:
		r.speed = r.def.cruise_speed
	return pilots


# ---------------------------------------------------------------- the stream

func test_shape_of_the_stream() -> void:
	var o := Vector3(10, 20, 30)
	var d := Vector3(0, 0, -1)
	ok(Breath.hits(o, d, o + d * 20.0), "straight ahead within reach: hit")
	ok(Breath.hits(o, d, o + d * (Breath.RANGE - 1.0)), "just inside the reach: hit")
	ok(not Breath.hits(o, d, o + d * (Breath.RANGE + 1.0)), "beyond the reach: no hit")
	ok(not Breath.hits(o, d, o - d * 5.0), "behind the dragon: no hit")
	ok(not Breath.hits(o, d, o + d * 20.0 + Vector3(15, 0, 0)), "far to the side: no hit")
	ok(Breath.hits(o, d, o + d * 40.0 + Vector3(9, 0, 0)), "the stream widens: 9 m beside it at 40 m is a hit")
	ok(not Breath.hits(o, d, o + d * 5.0 + Vector3(9, 0, 0)), "but not 9 m beside it right at the mouth")
	ok(Breath.hits(o, d, o + d * 30.0 + Vector3(0, 6, 0)), "above and below count like the sides")
	between(Breath.RANGE, 30.0, 60.0, "the stream is a few dragon lengths long")
	between(Breath.SLOW_FACTOR, 0.3, 0.8, "a hit slows down clearly, but does not stop the dragon")


func test_red_dragon_breathes_fire_and_blue_dragon_ice() -> void:
	eq(DragonRegistry.by_id(&"ember").breath, DragonDefinition.BreathKind.FIRE, "Glut breathes fire")
	eq(DragonRegistry.by_id(&"azur").breath, DragonDefinition.BreathKind.ICE, "Azur breathes ice")
	scene = make_race(&"scifi")
	for r in scene.racers:
		ok(r.breath_fx != null and r.breath_fx.particles != null, "%s has a breath" % r.def.display_name)
		eq(r.breath_fx.kind, r.def.breath, "%s: the stream has the kind of the dragon" % r.def.display_name)
		ok(r.breath_fx.get_parent() == r.visual.head, "%s: the stream comes out of the head" % r.def.display_name)
		ok(not r.breath_fx.particles.emitting, "%s: no stream before anybody breathes" % r.def.display_name)
	var fire := scene.racers[0].breath_fx if scene.racers[0].def.breath == DragonDefinition.BreathKind.FIRE else scene.racers[1].breath_fx
	var ice := scene.racers[1].breath_fx if fire == scene.racers[0].breath_fx else scene.racers[0].breath_fx
	ok(fire.glow.light_color.r > fire.glow.light_color.b + 0.3, "fire glows orange")
	ok(ice.glow.light_color.b > ice.glow.light_color.r + 0.3, "ice glows blue")


func test_breathing_shows_the_stream() -> void:
	var pilots := _chase(200.0)
	var hunter := scene.racers[0]
	pilots[0].breath_v = true
	_run(0.5)
	ok(hunter.breathing, "the dragon breathes while its pilot asks for it")
	ok(hunter.breath_fx.particles.emitting, "the stream is visible")
	near(hunter.visual.breath, 1.0, 0.001, "the mouth opens")
	hunter.breath_fx._process(0.5)
	ok(hunter.breath_fx.glow.light_energy > 1.0, "the stream lights up its surroundings")
	ok(not scene.racers[1].breathing, "the other dragon does not breathe")
	pilots[0].breath_v = false
	_run(0.3)
	ok(not hunter.breathing and not hunter.breath_fx.particles.emitting, "when the pilot lets go, the stream stops")
	near(hunter.visual.breath, 0.0, 0.001, "and the mouth closes")
	# It works anywhere on the track, also far from the start.
	hunter._place_on_track(scene.path.length * 0.6, Vector2(12, -5))
	pilots[0].breath_v = true
	_run(0.2)
	ok(hunter.breathing, "breathing works anywhere on the track")


# ---------------------------------------------------------------- being hit

func test_a_hit_dragon_slows_down_while_it_is_hit() -> void:
	var pilots := _chase(22.0)
	var hunter := scene.racers[0]
	var prey := scene.racers[1]
	var cruise := prey.def.cruise_speed
	_hunt(1.0)
	ok(not prey.chilled, "without breath nobody is hit")
	near(prey.speed, cruise, cruise * 0.08, "the prey flies at cruising speed")
	pilots[0].breath_v = true
	_hunt(0.2)
	ok(prey.chilled, "the dragon in the stream is hit")
	eq(prey.chilled_kind, hunter.def.breath, "by the kind of breath of the hunter")
	ok(not hunter.chilled, "the breathing dragon itself is not hit")
	_hunt(2.0)
	ok(prey.speed < cruise * 0.7, "after two seconds in the stream the prey is much slower (%.0f of %.0f m/s)" % [prey.speed, cruise])
	ok(prey.speed >= cruise * Breath.SLOW_FACTOR - 0.5, "but not slower than the limit")
	ok(prey.chilled_time > 1.5, "the time in the stream is counted")
	pilots[0].breath_v = false
	_hunt(0.2)
	ok(not prey.chilled, "when the stream ends, the dragon is free at once")
	var slow := prey.speed
	_run(1.0)
	ok(prey.speed > slow + 2.0, "and picks up speed again at once")
	_run(8.0)
	ok(prey.speed > cruise * 0.95, "until it is back at cruising speed (%.0f of %.0f m/s)" % [prey.speed, cruise])


func test_only_dragons_inside_the_stream_are_hit() -> void:
	var pilots := _chase(22.0, 30.0)
	pilots[0].breath_v = true
	_run(0.3)
	ok(not scene.racers[1].chilled, "a dragon 30 m to the side is not hit")
	free_scene(scene)
	pilots = _chase(-25.0)
	pilots[0].breath_v = true
	_run(0.3)
	ok(not scene.racers[1].chilled, "a dragon behind the breathing one is not hit")
	free_scene(scene)
	pilots = _chase(Breath.RANGE + 40.0)
	pilots[0].breath_v = true
	_run(0.3)
	ok(not scene.racers[1].chilled, "a dragon far ahead is out of reach")


func test_boost_does_not_protect_and_player_is_told() -> void:
	var pilots := _chase(22.0, 0.0, Game.Mode.TWO_PLAYER, false)
	scene.racers[0].pilot = pilots[0]
	scene.racers[1].pilot = pilots[1]
	var prey := scene.racers[1]
	var texts: Array[String] = []
	prey.message.connect(func(text: String, _s: float, _c: Color) -> void: texts.append(text))
	prey.boost = Racer.BOOST_SECONDS
	prey.speed = prey.def.top_speed()
	pilots[0].breath_v = true
	_hunt(2.2)
	ok(prey.boost > 0.0, "the boost is still running")
	ok(prey.speed < prey.def.cruise_speed, "even with a boost the hit dragon drops below cruising speed")
	var told := 0
	for text in texts:
		if text.contains("Feuer") or text.contains("Eis"):
			told += 1
	eq(told, 1, "the player is told once that they are being hit")
	var want := "Feuer" if scene.racers[0].def.breath == DragonDefinition.BreathKind.FIRE else "Eis"
	ok(texts.has("%s! Weich aus!" % want), "with the right kind of breath in the message")


func test_finished_dragon_does_not_breathe() -> void:
	var pilots := _chase(22.0)
	pilots[0].breath_v = true
	scene.racers[0].finish_time = 50.0
	_run(0.3)
	ok(not scene.racers[0].breathing, "a dragon that has finished no longer breathes")
	ok(not scene.racers[1].chilled, "so nobody is slowed down by it")


# ---------------------------------------------------------------- input

func test_lt_breathes_and_no_longer_brakes() -> void:
	Players.slots = [{"kind": Players.Kind.JOYPAD, "device": 6, "also_keys": false}]
	ok(not Players.breath(0), "without input no breath")
	var lt := InputEventJoypadMotion.new()
	lt.device = 6
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 1.0
	Input.parse_input_event(lt)
	Input.flush_buffered_events()
	ok(Players.breath(0), "LT triggers the breath")
	near(Players.brake(0), 0.0, 0.001, "LT no longer brakes")
	lt = InputEventJoypadMotion.new()
	lt.device = 6
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 0.0
	Input.parse_input_event(lt)
	Input.flush_buffered_events()
	ok(not Players.breath(0), "letting go of LT stops the breath")
	ok(not Players.breath(3), "a player who does not exist does not breathe")
	var human := HumanPilot.new(0)
	ok(not human.breath(), "the human pilot passes the button on")
	ok(not Pilot.new().breath(), "a pilot without input does not breathe")
	ok(Players.device_label(0) != "", "the device has a label")
	Players.slots = [{"kind": Players.Kind.KEYS_A, "device": -1, "also_keys": false}]
	ok(Players.device_label(0).contains("F = Speien") and Players.device_label(0).contains("C = Ansicht"), "the keyboard label names the new keys")


# ---------------------------------------------------------------- AI opponent

func test_ai_breathes_at_players_only() -> void:
	# Player ahead of the AI opponent: the AI breathes.
	scene = make_race(&"scifi", 1, Game.Mode.SINGLE, false)
	start_race(scene)
	_clear_track()
	var player := scene.racers[0]
	var ai_racer := scene.racers[1]
	ok(player.player >= 0 and ai_racer.player < 0, "dragon 1 belongs to the player, dragon 2 to the AI")
	player.pilot = StubPilot.new()
	ai_racer._place_on_track(60.0, Vector2.ZERO)
	player._place_on_track(82.0, Vector2.ZERO)
	var ai := ai_racer.pilot as AiPilot
	ai.dt = STEP
	ok(ai.breath(), "the AI breathes at a player's dragon ahead within reach")
	player._place_on_track(60.0 + Breath.RANGE + 60.0, Vector2.ZERO)
	ok(not ai.breath(), "not when the player is out of reach")
	player._place_on_track(20.0, Vector2.ZERO)
	ok(not ai.breath(), "and not when the player is behind")
	free_scene(scene)
	# Two AI opponents (autopilot): they leave each other alone.
	scene = make_race(&"scifi", 1)
	start_race(scene)
	scene.racers[0]._place_on_track(60.0, Vector2.ZERO)
	scene.racers[1]._place_on_track(82.0, Vector2.ZERO)
	var first := scene.racers[0].pilot as AiPilot
	first.dt = STEP
	ok(not first.breath(), "AI opponents do not breathe at each other")


func test_ai_breathes_in_bursts() -> void:
	for level: int in [0, 1]:
		scene = make_race(&"scifi", level, Game.Mode.SINGLE, false)
		start_race(scene)
		var player := scene.racers[0]
		var ai_racer := scene.racers[1]
		player.pilot = StubPilot.new()
		var ai := ai_racer.pilot as AiPilot
		ai.dt = STEP
		var on := 0.0
		var t := 0.0
		while t < 12.0:
			ai_racer._place_on_track(60.0, Vector2.ZERO)
			player._place_on_track(82.0, Vector2.ZERO)
			if ai.breath():
				on += STEP
			t += STEP
		if level == 0:
			between(on, 1.0, 3.5, "Einfach: in 12 seconds the AI breathes only in short bursts (%.1f s)" % on)
		else:
			between(on, 6.0, 10.0, "Normal: the AI breathes most of the time, with short pauses (%.1f s)" % on)
		free_scene(scene)
		scene = null
