class_name MenuList
extends VBoxContainer
## Einfache Menueliste, komplett mit Controller oder Tastatur bedienbar:
## hoch/runter waehlt, links/rechts aendert einen Wert, A/Eingabe bestaetigt.

signal chosen(id: String)
signal changed(id: String, direction: int)
signal moved(id: String)

const NORMAL := Color(0.86, 0.88, 0.92)
const SELECTED := Color(1.0, 0.82, 0.25)

var font_size := 34
var index := 0
## Solange > 0, werden Eingaben ignoriert (Schutz vor versehentlichem Bestaetigen).
var lock_time := 0.0

var _ids: Array[String] = []
var _labels: Array[Label] = []
var _texts: Array[String] = []
var _adjustable: Array[bool] = []


func _init() -> void:
	add_theme_constant_override("separation", 10)


func _process(delta: float) -> void:
	lock_time = maxf(lock_time - delta, 0.0)


func add_item(id: String, text: String, adjustable: bool = false) -> void:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_child(label)
	_ids.append(id)
	_labels.append(label)
	_texts.append(text)
	_adjustable.append(adjustable)
	_refresh()


func set_text(id: String, text: String) -> void:
	var i := _ids.find(id)
	if i >= 0:
		_texts[i] = text
		_refresh()


func set_item_visible(id: String, shown: bool) -> void:
	var i := _ids.find(id)
	if i >= 0:
		_labels[i].visible = shown
		if not shown and index == i:
			_move(1)
		_refresh()


func _refresh() -> void:
	for i in _labels.size():
		var on := i == index
		var text := _texts[i]
		if _adjustable[i]:
			text = ("◀  %s  ▶" if on else "    %s    ") % text
		_labels[i].text = ("»  " if on else "    ") + text
		_labels[i].add_theme_color_override("font_color", SELECTED if on else NORMAL)


func _move(step: int) -> void:
	var n := _labels.size()
	for k in n:
		index = (index + step + n) % n
		if _labels[index].visible:
			break
	Sfx.play("click", -8.0)
	_refresh()
	moved.emit(_ids[index])


func current_id() -> String:
	return _ids[index] if not _ids.is_empty() else ""


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _labels.is_empty() or lock_time > 0.0:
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
	else:
		return
	# Die Auswahl kann die Szene gewechselt haben; dann haengt das Menue nicht mehr im Baum.
	if is_inside_tree():
		get_viewport().set_input_as_handled()
