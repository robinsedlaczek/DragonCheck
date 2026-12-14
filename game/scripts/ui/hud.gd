class_name Hud
extends Control
## HUD of a player in the race. Always shown: the name of the dragon (lying at the lower edge), the track miniature in 3D
## with all dragons, hints and the large announcements. Only with the setting "Erweiterte Anzeige"
## (Game.hud_details): place, lap, time, speed and boost. Each item sits on its own
## semi-transparent panel so that it stays readable against any background.

## How fast the miniature turns towards the direction of the track (per second).
const TURN_RATE := 5.0
## How strongly the name at the lower edge covers the world (1 = fully).
const NAME_ALPHA := 0.78

var racer: Racer
var racers: Array[Racer] = []

var _place: Label
var _place_caption: Label
var _lap: Label
var _time: Label
var _best: Label
var _speed: Label
var _boost: ProgressBar
var _msg_card: PanelContainer
var _msg: Label
var _big: Label
var _map: TrackView3D
## The name of the dragon at the lower edge: not a card of the HUD, it seems to lie in the world.
var name_tag: Label
## The cards that only the extended display shows.
var details: Array[Control] = []
## Free flight: the hunt for points and its card (points and time left), which is always shown.
var hunt: Hunt
var hunt_card: PanelContainer
var _points: Label
var _clock: Label
var _rival: Label
var _race_cards: Array[Control] = []
var _map_angle := 0.0
var _map_turned := false
var _msg_time := 0.0
var _big_time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("hud")


## narrow: narrow layout for split screen.
func setup(r: Racer, all_racers: Array[Racer], track: TrackDefinition, narrow: bool) -> void:
	racer = r
	racers = all_racers
	var solo := racers.size() < 2
	var pad := 18.0 if narrow else 26.0

	# Top left: place and lap
	var left := UiKit.card(UiKit.PANEL, 18, 14)
	var left_row := HBoxContainer.new()
	left_row.add_theme_constant_override("separation", 26)
	left.add_child(left_row)
	_place = UiKit.label("1.", 60, UiKit.GOLD, true)
	_place_caption = UiKit.caption("Training" if solo else "Platz", 18)
	left_row.add_child(_stat(_place_caption, _place))
	_place.visible = not solo
	_lap = UiKit.label("1/3", 44, UiKit.TEXT, true)
	left_row.add_child(_stat(UiKit.caption("Runde", 18), _lap))
	add_child(left)
	details.append(left)
	_race_cards.append(left)
	UiKit.pin(left, 0.0, 0.0, Vector2(pad, pad))

	# Top right: time
	var right := UiKit.card(UiKit.PANEL, 18, 14)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 0)
	right.add_child(right_col)
	var cap := UiKit.caption("Zeit", 18)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_col.add_child(cap)
	_time = UiKit.label("0:00.00", 44, UiKit.TEXT, true)
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time.custom_minimum_size = Vector2(190, 0)
	right_col.add_child(_time)
	_best = UiKit.label("", 20, UiKit.MUTED)
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_col.add_child(_best)
	add_child(right)
	details.append(right)
	_race_cards.append(right)
	UiKit.pin(right, 1.0, 0.0, Vector2(-pad, pad))

	# Bottom center: speed and boost
	var mid := UiKit.card(UiKit.PANEL, 18, 12)
	var mid_col := VBoxContainer.new()
	mid_col.add_theme_constant_override("separation", 4)
	mid.add_child(mid_col)
	var speed_row := HBoxContainer.new()
	speed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_row.add_theme_constant_override("separation", 8)
	mid_col.add_child(speed_row)
	_speed = UiKit.label("0", 40, UiKit.TEXT, true)
	speed_row.add_child(_speed)
	var unit := UiKit.label("km/h", 20, UiKit.MUTED)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	speed_row.add_child(unit)
	_boost = ProgressBar.new()
	_boost.show_percentage = false
	_boost.max_value = 1.0
	_boost.custom_minimum_size = Vector2(200 if narrow else 260, 12)
	var bar_bg := UiKit.box(Color(0, 0, 0.02, 0.4), 3, Color(UiKit.GOLD, 0.45), 1, 0)
	bar_bg.shadow_size = 0
	var bar_fill := UiKit.box(UiKit.GOLD, 3, Color(1, 1, 1, 0.0), 0, 0)
	bar_fill.shadow_size = 0
	_boost.add_theme_stylebox_override("background", bar_bg)
	_boost.add_theme_stylebox_override("fill", bar_fill)
	_boost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_col.add_child(_boost)
	add_child(mid)
	details.append(mid)
	UiKit.pin(mid, 0.5, 1.0, Vector2(0, -pad))

	# Bottom left: the name of the dragon, written as if it lay on the ground of the world - no
	# card, in the color of the dragon, slightly see-through and slanted
	name_tag = UiKit.label(racer.display_name(), 38 if narrow else 46, racer.def.body_color.lightened(0.55), true)
	name_tag.add_theme_constant_override("outline_size", 4)
	name_tag.modulate.a = NAME_ALPHA
	name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lying := ShaderMaterial.new()
	lying.shader = preload("res://shaders/ground_text.gdshader")
	name_tag.material = lying
	name_tag.resized.connect(func() -> void: lying.set_shader_parameter("extent", name_tag.size))
	add_child(name_tag)
	UiKit.pin(name_tag, 0.0, 1.0, Vector2(pad, -pad * 0.4))
	lying.set_shader_parameter("extent", name_tag.get_minimum_size())

	# Bottom right: the track miniature in 3D. It turns around the own dragon.
	var map_card := UiKit.card(UiKit.PANEL, 18, 8)
	_map = TrackView3D.new()
	var map_size := 200.0 if narrow else 290.0
	_map.custom_minimum_size = Vector2(map_size, map_size)
	_map.line_color = track.color.lightened(0.3)
	_map.line_width = 3.0
	if racer.path != null:
		_map.set_track(racer.path.pts)
	map_card.add_child(_map)
	add_child(map_card)
	UiKit.pin(map_card, 1.0, 1.0, Vector2(-pad, -pad))

	# Hints (e.g. "Gegenwind!") on a panel of their own
	_msg_card = UiKit.card(Color(0.03, 0.05, 0.1, 0.8), 22, 14)
	_msg = UiKit.label("", 34 if narrow else 40, UiKit.TEXT, true)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_card.add_child(_msg)
	add_child(_msg_card)
	UiKit.pin(_msg_card, 0.5, 0.24)
	_msg_card.modulate.a = 0.0

	_big = UiKit.label("", 150 if narrow else 180, UiKit.TEXT, true)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_big)
	UiKit.pin(_big, 0.5, 0.45)

	racer.message.connect(show_message)
	set_details(Game.hud_details)


## Shows or hides the extended display: place, lap, time, speed and boost.
func set_details(on: bool) -> void:
	for card in details:
		card.visible = on


## Free flight: place, lap and race time make way for a card with the points and the time left.
## It belongs to the flight itself and is shown with the plain display too.
func set_hunt(the_hunt: Hunt) -> void:
	hunt = the_hunt
	for card in _race_cards:
		details.erase(card)
		card.visible = false
	hunt_card = UiKit.card(UiKit.PANEL, 18, 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	hunt_card.add_child(row)
	_points = UiKit.label("0", 52, UiKit.GOLD, true)
	_points.custom_minimum_size = Vector2(110, 0)
	var points_col := _stat(UiKit.caption("Punkte", 18), _points)
	row.add_child(points_col)
	_clock = UiKit.label("2:00", 52, UiKit.TEXT, true)
	_clock.custom_minimum_size = Vector2(120, 0)
	row.add_child(_stat(UiKit.caption("Zeit", 18), _clock))
	_rival = UiKit.label("", 20, UiKit.MUTED)
	points_col.add_child(_rival)
	_rival.visible = racers.size() > 1
	add_child(hunt_card)
	UiKit.pin(hunt_card, 0.5, 0.0, Vector2(0, 18))


## Turns the miniature so that the direction of the track at the own dragon points up. The first
## time at once, then smoothly, so that a jump back onto the track does not flip the picture.
func _turn_map(delta: float) -> void:
	if racer.path == null:
		return
	# In a race the direction of the track points up, in free flight the nose of the dragon.
	var along := racer.forward() if racer.free else racer.path.tan_at(racer.offset)
	var flat := Vector2(along.x, along.z)
	if flat.length() < 0.05:
		return
	var wanted := flat.angle()
	if _map_turned:
		_map_angle = lerp_angle(_map_angle, wanted, minf(delta * TURN_RATE, 1.0))
	else:
		_map_angle = wanted
		_map_turned = true
	_map.set_view(racer.position, Vector2.from_angle(_map_angle))


func _stat(caption: Label, value: Label) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	col.add_child(caption)
	col.add_child(value)
	return col


func show_message(text: String, seconds: float, color: Color = Color.WHITE) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_msg_time = seconds


## Large message in the center of the screen (countdown, finish).
func big(text: String, seconds: float = 1.0, color: Color = Color.WHITE) -> void:
	_big.text = text
	_big.add_theme_color_override("font_color", color)
	_big_time = seconds


func _process(delta: float) -> void:
	if racer == null or not is_instance_valid(racer):
		return
	_place.text = "%d." % racer.place
	_place.add_theme_color_override("font_color", UiKit.GOLD if racer.place == 1 else UiKit.TEXT)
	_lap.text = "%d/%d" % [mini(racer.lap + 1, racer.laps), racer.laps]
	_time.text = Save.format_time(racer.finish_time if racer.is_finished() else racer.race_time)
	_best.text = ("Beste Runde  %s" % Save.format_time(racer.best_lap)) if racer.best_lap > 0.0 else ""
	_speed.text = "%d" % int(racer.speed * 3.6)
	_speed.add_theme_color_override("font_color", UiKit.GOLD if racer.boost > 0.0 else UiKit.TEXT)
	_boost.value = clampf(racer.boost / Racer.BOOST_SECONDS, 0.0, 1.0)

	var marks: Array[Dictionary] = []
	if hunt != null:
		var score := hunt.score_of(racer)
		_points.text = str(score.points)
		_clock.text = hunt.clock()
		_clock.add_theme_color_override("font_color", UiKit.DANGER if hunt.time_left <= 10.0 else UiKit.TEXT)
		for other in racers:
			if other != racer:
				_rival.text = "%s: %d" % [other.def.display_name, hunt.score_of(other).points]
		marks.append_array(hunt.targets.marks())
	for other in racers:
		if other != racer and is_instance_valid(other):
			marks.append({"pos": other.position, "color": other.def.body_color.lightened(0.2), "radius": 4.5})
	marks.append({"pos": racer.position, "color": racer.def.body_color.lightened(0.2), "radius": 9.0, "own": true})
	_turn_map(delta)
	_map.set_markers(marks)

	_msg_time -= delta
	if racer.off_track > 0.4 and _msg_time <= 0.0:
		show_message("Zurück ins Revier!" if racer.free else "Zurück zur Strecke!", 0.5, UiKit.DANGER)
	_msg_card.modulate.a = clampf(_msg_time * 3.0, 0.0, 1.0)
	_big_time -= delta
	_big.modulate.a = clampf(_big_time * 3.0, 0.0, 1.0)
