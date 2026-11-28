class_name MainMenu
extends Control
## Hauptmenue: Modus, Drachen und Strecke waehlen, Rennen starten.
## Komplett mit dem Controller bedienbar.

## Welcher Drache gerade im Menue betrachtet wird (-1 = keiner).
signal focus_changed(dragon_index: int)

var menu: MenuList

var _info: Label
var _pads: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.5)
	shade.anchor_right = 0.4
	shade.anchor_bottom = 1.0
	add_child(shade)

	var box := VBoxContainer.new()
	box.anchor_right = 0.4
	box.anchor_bottom = 1.0
	box.offset_left = 60
	box.offset_top = 50
	box.offset_right = -30
	box.offset_bottom = -40
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	box.add_child(_text("DragonCheck", 92, Color(1.0, 0.82, 0.25)))
	box.add_child(_text("Drachenrennen am Himmel", 30, Color(0.9, 0.93, 1.0)))
	box.add_child(_text("Produziert von Berenike und Papi", 24, Color(1.0, 0.9, 0.6)))
	box.add_child(_text(" ", 26, Color.WHITE))

	menu = MenuList.new()
	box.add_child(menu)
	menu.add_item("mode", "", true)
	menu.add_item("p1", "", true)
	menu.add_item("p2", "", true)
	menu.add_item("track", "", true)
	menu.add_item("invert", "", true)
	menu.add_item("start", "Rennen starten")
	menu.add_item("quit", "Beenden")
	menu.index = int(Game.opts.get("menu", "5"))
	menu.changed.connect(_on_changed)
	menu.chosen.connect(_on_chosen)
	menu.moved.connect(_on_moved)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	_info = _text("", 25, Color(0.92, 0.94, 1.0))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	box.add_child(_text(" ", 10, Color.WHITE))
	_pads = _text("", 21, Color(0.75, 0.82, 0.9))
	_pads.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_pads)

	var hint := _text("Stick / Steuerkreuz: wählen     A: bestätigen", 22, Color(0.85, 0.88, 0.95))
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_left = -30
	hint.offset_right = -30
	hint.offset_top = -24
	hint.offset_bottom = -24
	add_child(hint)

	if Game.vr_active:
		Game.mode = Game.Mode.SINGLE
		menu.set_item_visible("mode", false)
	Players.devices_changed.connect(_refresh)
	_refresh()


func _text(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", maxi(size / 5, 5))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return l


func _on_moved(_id: String) -> void:
	_refresh()


func _on_changed(id: String, direction: int) -> void:
	var dragons := DragonRegistry.all()
	match id:
		"mode":
			Game.mode = Game.Mode.SINGLE if Game.mode == Game.Mode.TWO_PLAYER else Game.Mode.TWO_PLAYER
			Players.assign(Game.player_count())
		"p1", "p2":
			var slot := 0 if id == "p1" else 1
			var i := DragonRegistry.index_of(Game.dragon_ids[slot])
			Game.dragon_ids[slot] = dragons[(i + direction + dragons.size()) % dragons.size()].id
		"track":
			var tracks := Tracks.all()
			var t := Tracks.index_of(Game.track_id)
			Game.track_id = tracks[(t + direction + tracks.size()) % tracks.size()].id
		"invert":
			Players.invert_y = not Players.invert_y
			Save.set_setting("invert_y", Players.invert_y)
	_refresh()


func _on_chosen(id: String) -> void:
	match id:
		"start":
			Game.start_race()
		"quit":
			Game.quit()


func _refresh() -> void:
	var two := Game.mode == Game.Mode.TWO_PLAYER
	var d1 := DragonRegistry.by_id(Game.dragon_ids[0])
	var d2 := DragonRegistry.by_id(Game.dragon_ids[1])
	var track := Tracks.by_id(Game.track_id)
	menu.set_text("mode", "Modus: 2 Spieler" if two else "Modus: 1 Spieler")
	menu.set_text("p1", "Spieler 1: %s" % d1.display_name)
	menu.set_text("p2", ("Spieler 2: %s" if two else "Gegner: %s") % d2.display_name)
	menu.set_text("track", "Strecke: %s" % track.display_name)
	menu.set_text("invert", "Stick nach oben: %s" % ("sinken" if Players.invert_y else "steigen"))

	var focus := -1
	match menu.current_id():
		"mode":
			if two:
				_info.text = "Zwei Spieler fliegen am geteilten Bildschirm gegeneinander."
			else:
				_info.text = "Du fliegst gegen einen Drachen, den der Computer steuert."
		"p1":
			_info.text = "%s – %s\nWesen: %s" % [d1.display_name, d1.description, d1.character.personality]
			focus = DragonRegistry.index_of(d1.id)
		"p2":
			_info.text = "%s – %s\nWesen: %s" % [d2.display_name, d2.description, d2.character.personality]
			focus = DragonRegistry.index_of(d2.id)
		"track", "start":
			_info.text = "%s\n%d Runden   ·   Bestzeit: %s" % [track.description, track.laps, Save.format_time(Save.best_time(track.id))]
		"invert":
			_info.text = "Legt fest, ob der Drache steigt oder sinkt, wenn du den Stick nach oben drückst."
		_:
			_info.text = "Bis bald auf der Drachenwiese!"
	focus_changed.emit(focus)

	var lines := PackedStringArray()
	for i in Game.player_count():
		lines.append("Spieler %d: %s" % [i + 1, Players.device_label(i)])
	_pads.text = "\n".join(lines)
