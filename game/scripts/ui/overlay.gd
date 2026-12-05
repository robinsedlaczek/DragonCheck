class_name Overlay
extends Control
## Dimmed overlay with a card in the center of the screen: title, text lines and menu
## (pause, result).

signal cancelled

var menu: MenuList

var _box: VBoxContainer


func _init(title: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.card(UiKit.PANEL, 26, 36)
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)
	var head := UiKit.label(title, 62, UiKit.GOLD, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(head)
	_box.add_child(UiKit.divider())
	add_gap(4)


func add_gap(height: int) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	_box.add_child(gap)


func add_line(text: String, size: int = 28, color: Color = UiKit.TEXT, bold: bool = false) -> Label:
	var l := UiKit.label(text, size, color, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	return l


## Row with text on the left and value on the right on a light panel (result list).
func add_row(left: String, right: String, color: Color = UiKit.TEXT, highlight: bool = false) -> void:
	var row := UiKit.card(Color(1.0, 0.78, 0.22, 0.16) if highlight else UiKit.PANEL_LIGHT, 12, 12)
	row.custom_minimum_size = Vector2(760, 0)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 30)
	row.add_child(line)
	var a := UiKit.label(left, 32, color, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(a)
	line.add_child(UiKit.label(right, 32, UiKit.TEXT, highlight))
	_box.add_child(row)


func add_menu() -> MenuList:
	add_gap(14)
	menu = MenuList.new()
	menu.row_width = 460.0
	var holder := CenterContainer.new()
	_box.add_child(holder)
	holder.add_child(menu)
	return menu


func _unhandled_input(event: InputEvent) -> void:
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if start or esc:
		get_viewport().set_input_as_handled()
		cancelled.emit()
