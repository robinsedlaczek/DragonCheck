class_name Overlay
extends Control
## Abgedunkelte Einblendung mit Titel, Textzeilen und Menue (Pause, Ergebnis).

signal cancelled

var menu: MenuList

var _box: VBoxContainer


func _init(title: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	center.add_child(_box)
	add_line(title, 72, Color(1.0, 0.85, 0.3))
	add_line(" ", 12)


func add_line(text: String, size: int = 30, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", maxi(size / 5, 5))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_box.add_child(l)
	return l


func add_menu() -> MenuList:
	add_line(" ", 12)
	menu = MenuList.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	var holder := CenterContainer.new()
	_box.add_child(holder)
	holder.add_child(menu)
	return menu


func _unhandled_input(event: InputEvent) -> void:
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if start or esc:
		cancelled.emit()
		get_viewport().set_input_as_handled()
