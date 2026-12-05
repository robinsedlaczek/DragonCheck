class_name MenuList
extends VBoxContainer
## Menu list, fully operable with controller or keyboard:
## up/down selects, left/right changes a value, A/Enter confirms, B/Esc goes back.
## Each row is a panel; the selected row is highlighted, values are on the right.

signal chosen(id: String)
signal changed(id: String, direction: int)
signal moved(id: String)
signal cancelled

var font_size := 30
var row_width := 540.0
var index := 0
## While > 0, input is ignored (protection against confirming by accident).
var lock_time := 0.0

var _ids: Array[String] = []
var _rows: Array[PanelContainer] = []
var _titles: Array[Label] = []
var _values: Array[Label] = []
var _value_texts: Array[String] = []
var _adjustable: Array[bool] = []
var _normal: StyleBoxFlat
var _selected: StyleBoxFlat


func _init() -> void:
	add_theme_constant_override("separation", 8)
	# Plates on the leather: a quiet dark one, and a gold-framed one for the selected row.
	_normal = UiKit.box(Color(0.0, 0.0, 0.02, 0.28), 5, Color(UiKit.GOLD, 0.16), 1, 0)
	_selected = UiKit.box(Color(1.0, 0.78, 0.22, 0.2), 5, UiKit.GOLD, 2, 0)
	for sb: StyleBoxFlat in [_normal, _selected]:
		sb.content_margin_left = 22
		sb.content_margin_right = 22
		sb.content_margin_top = 9
		sb.content_margin_bottom = 9
		sb.shadow_size = 0


func _process(delta: float) -> void:
	lock_time = maxf(lock_time - delta, 0.0)


func clear_items() -> void:
	for row in _rows:
		remove_child(row)
		row.queue_free()
	_ids.clear()
	_rows.clear()
	_titles.clear()
	_values.clear()
	_value_texts.clear()
	_adjustable.clear()
	index = 0


func add_item(id: String, title: String, adjustable: bool = false, value: String = "") -> void:
	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(row_width, 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	row.add_child(line)
	var title_label := UiKit.label(title, font_size, UiKit.TEXT, not adjustable)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title_label)
	var value_label := UiKit.label("", font_size, UiKit.GOLD, true)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(value_label)
	add_child(row)
	_ids.append(id)
	_rows.append(row)
	_titles.append(title_label)
	_values.append(value_label)
	_value_texts.append(value)
	_adjustable.append(adjustable)
	_refresh()


func set_text(id: String, title: String) -> void:
	var i := _ids.find(id)
	if i >= 0:
		_titles[i].text = title


func set_value(id: String, value: String) -> void:
	var i := _ids.find(id)
	if i >= 0:
		_value_texts[i] = value
		_refresh()


func set_item_visible(id: String, shown: bool) -> void:
	var i := _ids.find(id)
	if i >= 0:
		_rows[i].visible = shown
		if not shown and index == i:
			_move(1)
		_refresh()


func select(id: String) -> void:
	var i := _ids.find(id)
	if i >= 0:
		index = i
		_refresh()


func current_id() -> String:
	return _ids[index] if not _ids.is_empty() else ""


func _refresh() -> void:
	for i in _rows.size():
		var on := i == index
		_rows[i].add_theme_stylebox_override("panel", _selected if on else _normal)
		_titles[i].add_theme_color_override("font_color", Color.WHITE if on else UiKit.MUTED)
		if _adjustable[i]:
			_values[i].text = ("◀  %s  ▶" if on else "%s") % _value_texts[i]
			_values[i].add_theme_color_override("font_color", UiKit.GOLD if on else UiKit.TEXT)
		else:
			_values[i].text = "◆" if on else ""


func _move(step: int) -> void:
	var n := _rows.size()
	for k in n:
		index = (index + step + n) % n
		if _rows[index].visible:
			break
	Sfx.play("click", -8.0)
	_refresh()
	moved.emit(_ids[index])


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _rows.is_empty() or lock_time > 0.0:
		return
	if event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("ui_left"):
		if _adjustable[index]:
			Sfx.play("click", -8.0)
			changed.emit(_ids[index], -1)
	elif event.is_action_pressed("ui_right"):
		if _adjustable[index]:
			Sfx.play("click", -8.0)
			changed.emit(_ids[index], 1)
	elif event.is_action_pressed("ui_accept"):
		Sfx.play("click", -4.0, 1.4)
		if _adjustable[index]:
			changed.emit(_ids[index], 1)
		else:
			chosen.emit(_ids[index])
	elif event.is_action_pressed("ui_cancel") and not cancelled.get_connections().is_empty():
		# Only intercept if someone listens for "back" - otherwise Esc stays free for the pause.
		Sfx.play("click", -6.0, 0.8)
		cancelled.emit()
	else:
		return
	# The selection may have changed the scene; then the menu is no longer in the tree.
	if is_inside_tree():
		get_viewport().set_input_as_handled()
