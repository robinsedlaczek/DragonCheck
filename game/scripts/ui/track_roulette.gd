class_name TrackRoulette
extends Control
## "Das Rennen geht gleich los": shows all tracks as small maps and draws the
## race track at random. The marker jumps from map to map like on a wheel of fortune,
## slows down while doing so and stops on the drawn track.

signal finished(track_id: StringName)

var _tracks: Array[TrackDefinition] = []
var _cards: Array[PanelContainer] = []
var _names: Array[Label] = []
var _target := 0
var _at := 0
var _steps_left := 0
var _interval := 0.07
var _timer := 0.6
var _done := -1.0
var _result: Label
var _normal: StyleBoxFlat
var _hot: StyleBoxFlat
var _won: StyleBoxFlat


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_normal = UiKit.box(Color(0.09, 0.045, 0.07, 0.88), 6, Color(UiKit.GOLD, 0.3), 1, 14)
	_hot = UiKit.box(Color(0.3, 0.22, 0.06, 0.92), 6, UiKit.GOLD, 4, 14)
	_won = UiKit.box(Color(0.1, 0.32, 0.14, 0.92), 6, UiKit.GOOD, 5, 14)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	center.add_child(col)

	var head := UiKit.label("Das Rennen geht gleich los!", 68, UiKit.GOLD, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var sub := UiKit.label("Welche Strecke wird es?", 30, UiKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	_tracks = Tracks.all()
	var grid := GridContainer.new()
	grid.columns = 3 if _tracks.size() <= 6 else 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	var grid_holder := CenterContainer.new()
	grid_holder.add_child(grid)
	col.add_child(grid_holder)
	for t in _tracks:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(390, 270)
		card.add_theme_stylebox_override("panel", _normal)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		card.add_child(box)
		var map := TrackMap.new()
		map.custom_minimum_size = Vector2(0, 160)
		map.size_flags_vertical = Control.SIZE_EXPAND_FILL
		map.line_color = t.color
		map.line_width = 5.0
		map.set_outline(t.outline(6))
		box.add_child(map)
		var name_label := UiKit.label(t.display_name, 28, UiKit.TEXT, true)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
		var info := UiKit.label("%s  ·  %s" % [t.theme, "1 Runde" if t.laps == 1 else "%d Runden" % t.laps], 20, UiKit.MUTED)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(info)
		grid.add_child(card)
		_cards.append(card)
		_names.append(name_label)

	_result = UiKit.label(" ", 46, UiKit.GOOD, true)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_result)

	# The track is fixed from the start; the wheel turns a few rounds and stops there.
	_target = randi() % _tracks.size()
	if Game.opts.has("roulette-track"):
		_target = Tracks.index_of(StringName(Game.opts["roulette-track"]))
	_at = randi() % _tracks.size()
	_steps_left = _tracks.size() * 3 + posmod(_target - _at, _tracks.size())
	_highlight()


func _highlight() -> void:
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", _hot if i == _at else _normal)


func _process(delta: float) -> void:
	if _done >= 0.0:
		_done += delta
		# The chosen map pulses, then the race starts.
		_cards[_target].scale = Vector2.ONE * (1.0 + 0.04 * sin(_done * 9.0))
		if _done > 2.4:
			set_process(false)
			finished.emit(_tracks[_target].id)
		return
	_timer -= delta
	if _timer > 0.0:
		return
	if _steps_left <= 0:
		_done = 0.0
		_cards[_target].add_theme_stylebox_override("panel", _won)
		_cards[_target].pivot_offset = _cards[_target].size * 0.5
		_result.text = "Es geht nach: %s!" % _tracks[_target].display_name
		Sfx.play("lap")
		return
	_at = (_at + 1) % _cards.size()
	_steps_left -= 1
	_highlight()
	Sfx.play("click", -6.0, 1.0 + 0.5 * float(_steps_left) / 20.0)
	# Slower and slower towards the end
	if _steps_left < 9:
		_interval *= 1.3
	_timer = _interval
