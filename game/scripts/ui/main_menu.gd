class_name MainMenu
extends Control
## Main menu with pages: start, race (1 or 2 players), training (race or free flight, for one
## or two), the board of the best results, settings, and the licenses of the components from
## others (reached from the settings).
## Fully operable with the controller (A = confirm, B = back).

## Which dragon is currently being looked at in the menu (-1 = none).
signal focus_changed(dragon_index: int)
## Start a race; the track is drawn at random.
signal race_requested
## Start training with the chosen track.
signal training_requested

const PAGE_TITLES := {
	"home": "Hauptmenü",
	"race1": "Rennen · 1 Spieler",
	"race2": "Rennen · 2 Spieler",
	"training": "Training",
	"board": "Bestenliste",
	"settings": "Einstellungen",
	"licenses": "Lizenzen",
}
## The page "back" leads to (pages not listed lead to the start page).
const PARENT_PAGE := {"licenses": "settings"}
const HINT_MENU := "Stick / Steuerkreuz  wählen      A  bestätigen      B  zurück"
const HINT_LICENSES := "Stick / Steuerkreuz  auf / ab  blättern      B  zurück"
## Scrolling of the license text: pixels per second at first and after holding the direction.
const SCROLL_SPEED := 520.0
const SCROLL_SPEED_FAST := 5200.0
const SCROLL_RAMP := 2.5

var menu: MenuList

var _page := "home"
var _page_title: Label
var _info: Label
var _devices: Label
var _preview: PanelContainer
var _preview_map: TrackMap
var _preview_name: Label
var _preview_info: Label
var _hint: Label
## The board of the best results of the chosen track (page "board").
var _board: PanelContainer
var _board_box: VBoxContainer
var _licenses: PanelContainer
var _license_text: RichTextLabel
var _scroll_held := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Left card: title, menu, explanation
	var panel := UiKit.card(UiKit.PANEL, 28, 34)
	panel.anchor_bottom = 1.0
	panel.offset_left = 36
	panel.offset_top = 36
	panel.offset_bottom = -36
	panel.custom_minimum_size = Vector2(620, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	box.add_child(UiKit.label("DragonCheck", 86, UiKit.GOLD, true))
	box.add_child(UiKit.label("Drachenrennen am Himmel", 28, UiKit.TEXT))
	box.add_child(UiKit.label("Produziert von Berenike und Papi", 21, UiKit.MUTED))
	box.add_child(_gap(8))
	box.add_child(UiKit.divider())
	box.add_child(_gap(8))
	_page_title = UiKit.caption("", 22)
	box.add_child(_page_title)
	box.add_child(_gap(6))

	menu = MenuList.new()
	menu.row_width = 552.0
	box.add_child(menu)
	menu.changed.connect(_on_changed)
	menu.chosen.connect(_on_chosen)
	menu.moved.connect(_on_moved)
	menu.cancelled.connect(_on_back)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var info_card := UiKit.card(UiKit.PANEL_LIGHT, 14, 16)
	var info_col := VBoxContainer.new()
	info_col.add_theme_constant_override("separation", 8)
	info_card.add_child(info_col)
	_info = UiKit.label("", 23, UiKit.TEXT)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(500, 0)
	info_col.add_child(_info)
	_devices = UiKit.label("", 19, UiKit.MUTED)
	_devices.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(_devices)
	box.add_child(info_card)

	# Top right: preview of the chosen track (training)
	_preview = UiKit.card(UiKit.PANEL, 22, 18)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	_preview.add_child(pv)
	pv.add_child(UiKit.caption("Strecke", 18))
	_preview_map = TrackMap.new()
	_preview_map.custom_minimum_size = Vector2(360, 240)
	_preview_map.line_width = 5.0
	pv.add_child(_preview_map)
	_preview_name = UiKit.label("", 30, UiKit.TEXT, true)
	pv.add_child(_preview_name)
	_preview_info = UiKit.label("", 21, UiKit.MUTED)
	pv.add_child(_preview_info)
	add_child(_preview)
	UiKit.pin(_preview, 1.0, 0.0, Vector2(-36, 36))

	# Right of the menu: the board of the best results of the chosen track (page "board")
	_board = UiKit.card(UiKit.PANEL, 26, 22)
	_board.offset_left = 36 + 620 + 28
	_board.offset_top = 36
	_board.visible = false
	_board_box = VBoxContainer.new()
	_board_box.add_theme_constant_override("separation", 6)
	_board.add_child(_board_box)
	add_child(_board)

	# Right: the licenses of the components from others (page "licenses"), a long text to scroll
	_licenses = UiKit.card(Color(0.03, 0.045, 0.085, 0.9), 22, 22)
	_licenses.anchor_right = 1.0
	_licenses.anchor_bottom = 1.0
	_licenses.offset_left = 36 + 620 + 28
	_licenses.offset_top = 36
	_licenses.offset_right = -36
	_licenses.offset_bottom = -108
	_licenses.visible = false
	var lc := VBoxContainer.new()
	lc.add_theme_constant_override("separation", 10)
	_licenses.add_child(lc)
	lc.add_child(UiKit.caption("Lizenzen", 22))
	_license_text = RichTextLabel.new()
	_license_text.bbcode_enabled = false
	_license_text.scroll_active = true
	_license_text.selection_enabled = false
	_license_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_license_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_license_text.add_theme_font_override("normal_font", UiKit.font())
	_license_text.add_theme_font_size_override("normal_font_size", 20)
	_license_text.add_theme_color_override("default_color", UiKit.TEXT)
	lc.add_child(_license_text)
	add_child(_licenses)

	# Bottom right: control hint
	var hint := UiKit.card(UiKit.PANEL, 16, 12)
	_hint = UiKit.label(HINT_MENU, 21, UiKit.MUTED)
	hint.add_child(_hint)
	add_child(hint)
	UiKit.pin(hint, 1.0, 1.0, Vector2(-36, -36))

	Players.devices_changed.connect(_refresh)
	_show_page(Game.opts.get("page", "home"))
	if Game.opts.has("menu"):
		menu.index = int(Game.opts["menu"])
		_refresh()


func _process(delta: float) -> void:
	if _page != "licenses" or not is_visible_in_tree():
		return
	# Up/down scrolls the text; holding the direction scrolls faster and faster.
	var direction := Input.get_axis("ui_up", "ui_down")
	if absf(direction) < 0.3:
		_scroll_held = 0.0
		return
	_scroll_held += delta
	var speed := lerpf(SCROLL_SPEED, SCROLL_SPEED_FAST, clampf(_scroll_held / SCROLL_RAMP, 0.0, 1.0))
	scroll_licenses(signf(direction) * speed * delta)


## Scrolls the license text by this many pixels (down = positive). Returns the new position.
func scroll_licenses(pixels: float) -> float:
	var bar := _license_text.get_v_scroll_bar()
	bar.value = clampf(bar.value + pixels, 0.0, maxf(bar.max_value - bar.page, 0.0))
	return bar.value


func _gap(height: int) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	return gap


# ---------------------------------------------------------------- Pages

func _show_page(page: String) -> void:
	_page = page
	_page_title.text = String(PAGE_TITLES.get(page, "")).to_upper()
	menu.clear_items()
	match page:
		"race1":
			Game.mode = Game.Mode.SINGLE
			menu.add_item("p1", "Dein Drache", true)
			menu.add_item("p2", "Gegner", true)
			menu.add_item("go", "Rennen starten")
			menu.add_item("back", "Zurück")
			menu.select("go")
		"race2":
			Game.mode = Game.Mode.TWO_PLAYER
			menu.add_item("p1", "Spieler 1", true)
			menu.add_item("p2", "Spieler 2", true)
			menu.add_item("go", "Rennen starten")
			menu.add_item("back", "Zurück")
			menu.select("go")
		"training":
			Game.mode = Game.Mode.TRAINING
			if Game.vr_active:
				Game.training_players = 1
			menu.add_item("kind", "Art", true)
			menu.add_item("players", "Spieler", true)
			menu.add_item("p1", "Drache", true)
			menu.add_item("p2", "Spieler 2", true)
			menu.add_item("track", "Strecke", true)
			menu.add_item("go", "Training starten")
			menu.add_item("back", "Zurück")
			if Game.vr_active:
				menu.set_item_visible("players", false)
			menu.select("track")
		"board":
			menu.add_item("track", "Strecke", true)
			menu.add_item("back", "Zurück")
			menu.select("track")
		"settings":
			menu.add_item("difficulty", "Schwierigkeit", true)
			menu.add_item("inv1", "Spieler 1 · Stick nach oben", true)
			menu.add_item("inv2", "Spieler 2 · Stick nach oben", true)
			menu.add_item("music", "Musik", true)
			menu.add_item("graphics", "Grafik", true)
			menu.add_item("smooth", "Flüssiges Bild", true)
			menu.add_item("hud", "Erweiterte Anzeige", true)
			menu.add_item("licenses", "Lizenzen")
			if not Gfx.allowed:
				menu.set_item_visible("graphics", false)
			if Game.vr_active:
				menu.set_item_visible("smooth", false)
			menu.add_item("back", "Zurück")
		"licenses":
			menu.add_item("back", "Zurück")
			if _license_text.text.is_empty():
				_license_text.text = Licenses.text(true)
			_license_text.get_v_scroll_bar().value = 0.0
			_scroll_held = 0.0
		_:
			_page = "home"
			menu.add_item("race1", "Rennen · 1 Spieler")
			menu.add_item("race2", "Rennen · 2 Spieler")
			menu.add_item("training", "Training")
			menu.add_item("board", "Bestenliste")
			menu.add_item("settings", "Einstellungen")
			menu.add_item("quit", "Beenden")
			if Game.vr_active:
				menu.set_item_visible("race2", false)
	# In the settings and in the two-player game show both controller assignments.
	_assign_players()
	_refresh()


## In the settings and wherever two play, both controller assignments are shown.
func _assign_players() -> void:
	var two := _page == "race2" or _page == "settings" or (_page == "training" and Game.player_count() == 2)
	Players.assign(2 if two else 1)


func _on_back() -> void:
	if _page != "home":
		var from := _page
		_show_page(String(PARENT_PAGE.get(from, "home")))
		menu.select(from)


func _on_moved(_id: String) -> void:
	_refresh()


func _on_changed(id: String, direction: int) -> void:
	var dragons := DragonRegistry.all()
	match id:
		"p1", "p2":
			var slot := 0 if id == "p1" else 1
			var i := DragonRegistry.index_of(Game.dragon_ids[slot])
			Game.dragon_ids[slot] = dragons[(i + direction + dragons.size()) % dragons.size()].id
		"track":
			var tracks := Tracks.all()
			var t := Tracks.index_of(Game.track_id)
			Game.track_id = tracks[(t + direction + tracks.size()) % tracks.size()].id
		"kind":
			Game.free_flight = not Game.free_flight
		"players":
			Game.training_players = 1 if Game.training_players == 2 else 2
			_assign_players()
		"difficulty":
			var count := Game.DIFFICULTY_NAMES.size()
			Game.set_difficulty((Game.difficulty + direction + count) % count)
		"inv1":
			Players.set_invert(0, not Players.invert[0])
		"inv2":
			Players.set_invert(1, not Players.invert[1])
		"music":
			Music.set_enabled(not Music.enabled)
		"graphics":
			Game.set_graphics((Gfx.level + direction + Gfx.level_count()) % Gfx.level_count())
		"smooth":
			Game.set_auto_scale(not Game.smooth)
		"hud":
			Game.set_hud_details(not Game.hud_details)
	_refresh()


func _on_chosen(id: String) -> void:
	match id:
		"race1", "race2", "training", "board", "settings", "licenses":
			_show_page(id)
		"back":
			_on_back()
		"go":
			if _page == "training":
				training_requested.emit()
			else:
				race_requested.emit()
		"quit":
			Game.quit()


# ---------------------------------------------------------------- Display

func _refresh() -> void:
	var d1 := DragonRegistry.by_id(Game.dragon_ids[0])
	var d2 := DragonRegistry.by_id(Game.dragon_ids[1])
	var track := Tracks.by_id(Game.track_id)
	menu.set_value("p1", d1.display_name)
	menu.set_value("p2", d2.display_name)
	menu.set_value("track", track.display_name)
	var two_train := _page == "training" and Game.player_count() == 2
	if _page == "training":
		menu.set_value("kind", "Freiflug" if Game.free_flight else "Rennen")
		menu.set_value("players", str(Game.player_count()))
		menu.set_text("p1", "Spieler 1" if two_train else "Drache")
		menu.set_item_visible("p2", two_train)
		menu.set_text("go", "Freiflug starten" if Game.free_flight else "Training starten")
	menu.set_value("difficulty", Game.DIFFICULTY_NAMES[Game.difficulty])
	menu.set_value("inv1", "sinken" if Players.invert[0] else "steigen")
	menu.set_value("inv2", "sinken" if Players.invert[1] else "steigen")
	menu.set_value("music", "an" if Music.enabled else "aus")
	menu.set_value("graphics", Gfx.level_name())
	menu.set_value("smooth", "an" if Game.smooth else "aus")
	menu.set_value("hud", "an" if Game.hud_details else "aus")

	var focus := -1
	match menu.current_id():
		"race1":
			_info.text = "Du fliegst gegen einen Drachen, den der Computer steuert. Die Strecke wird ausgelost."
		"race2":
			_info.text = "Zwei Spieler fliegen am geteilten Bildschirm gegeneinander. Die Strecke wird ausgelost."
		"training":
			_info.text = "Üben ohne Computergegner, allein oder zu zweit: Du wählst Strecke und Drachen selbst. Als Rennen oder als Freiflug mit Punktejagd."
		"board":
			if _page == "board":
				_info.text = ""
			else:
				_info.text = "Die besten Rennzeiten und die meisten Freiflug-Punkte jeder Strecke."
		"kind":
			if Game.free_flight:
				_info.text = "Freiflug: %d Minuten frei durch die Welt fliegen und Punkte sammeln. Flugobjekte mit Lichtring mit Feuer oder Eis abschießen (LT) und Leckerlis fressen. Treffer kurz nacheinander zählen doppelt und dreifach. Bäume und Häuser fangen Feuer oder vereisen." % int(Hunt.SECONDS / 60.0)
			else:
				_info.text = "Rennen: die Runden der Strecke fliegen, ohne Computergegner."
		"players":
			_info.text = "Zu zweit am geteilten Bildschirm." if two_train else "Allein üben."
		"settings":
			_info.text = "Schwierigkeit, Steuerung für Spieler 1 und Spieler 2, Musik, Grafik, flüssiges Bild und Lizenzen."
		"quit":
			_info.text = "Bis bald auf der Drachenwiese!"
		"p1":
			_info.text = "%s – %s\nWesen: %s" % [d1.display_name, d1.description, d1.character.personality]
			focus = DragonRegistry.index_of(d1.id)
		"p2":
			_info.text = "%s – %s\nWesen: %s" % [d2.display_name, d2.description, d2.character.personality]
			focus = DragonRegistry.index_of(d2.id)
		"track":
			_info.text = track.description
			if _page == "training" and Game.free_flight:
				var kinds := Targets.kinds_of(track.id)
				_info.text += "\nFlugobjekte: %s (%d Punkte), %s (%d Punkte)." % [kinds[0]["name"], kinds[0]["points"], kinds[1]["name"], kinds[1]["points"]]
		"go":
			if _page == "training" and Game.free_flight:
				var who := "%s und %s" % [d1.display_name, d2.display_name] if two_train else d1.display_name
				_info.text = "%s im Freiflug über „%s“: %d Minuten Punktejagd." % [who, track.display_name, int(Hunt.SECONDS / 60.0)]
			elif _page == "training":
				var who := "%s und %s" % [d1.display_name, d2.display_name] if two_train else d1.display_name
				_info.text = "%s auf der Strecke „%s“. Schwierigkeit: %s." % [who, track.display_name, Game.DIFFICULTY_NAMES[Game.difficulty]]
			else:
				_info.text = "Gleich wird die Strecke ausgelost. Schwierigkeit: %s." % Game.DIFFICULTY_NAMES[Game.difficulty]
		"difficulty":
			if Game.varied_rings():
				_info.text = "Schwer: wie Normal – und die Ringe sind abwechselnd größer und kleiner. Am Rahmen prallt man ab, ein ausgelassener Ring kostet 100 m."
			elif Game.ring_rules():
				_info.text = "Normal: Wer gegen den Rahmen eines Rings fliegt, prallt ab und wird langsamer. Jeder Ring muss durchflogen werden – sonst geht es 100 m zurück."
			else:
				_info.text = "Einfach: Die Ringe zeigen nur den Weg. Wer daneben fliegt, wird nicht bestraft."
		"inv1", "inv2":
			_info.text = "Legt fest, ob der Drache steigt oder sinkt, wenn dieser Spieler den Stick nach oben drückt."
		"music":
			_info.text = "Musik auf der Drachenwiese und im Rennen an- oder ausschalten."
		"graphics":
			_info.text = Gfx.level_text() + " Die Änderung zeigt sich ab dem nächsten Rennen."
		"smooth":
			_info.text = "An: Wird das Bild ruckelig, berechnet das Spiel die Landschaft etwas kleiner und vergrößert sie – das Bild wird weicher, bleibt aber flüssig. Sobald wieder Luft ist, wird es wieder scharf."
		"hud":
			_info.text = "Aus: Im Rennen sind nur der Name des Drachen und die Streckenminiatur zu sehen. An: zusätzlich Platz, Runde, Zeit, beste Runde, Tempo und Schub."
		"licenses":
			_info.text = "Zeigt, welche Bestandteile anderer im Spiel stecken – die Spiel-Engine und die Instrumente der Musik – und ihre Lizenzen."
		"back":
			if _page == "licenses":
				_info.text = "Zurück zu den Einstellungen. Der Text rechts lässt sich mit dem Stick nach oben und unten blättern."
			elif _page == "board":
				_info.text = "Zurück zum Hauptmenü. Mit links und rechts blätterst du durch die Strecken."
			else:
				_info.text = "Zurück zum Hauptmenü."
		_:
			_info.text = ""
	focus_changed.emit(focus)

	var lines := PackedStringArray()
	for i in Players.slots.size():
		lines.append("Spieler %d: %s" % [i + 1, Players.device_label(i)])
	_devices.text = "\n".join(lines)

	_licenses.visible = _page == "licenses"
	_hint.text = HINT_LICENSES if _page == "licenses" else HINT_MENU
	_preview.visible = _page == "training"
	if _preview.visible:
		_preview_map.line_color = track.color
		_preview_map.set_outline(track.outline(6))
		_preview_name.text = track.display_name
		if Game.free_flight:
			_preview_info.text = "%s  ·  Freiflug  ·  Rekord %d Punkte" % [track.theme, Save.best_points(track.id)]
		else:
			_preview_info.text = "%s  ·  %s  ·  Bestzeit %s" % [
				track.theme, "1 Runde" if track.laps == 1 else "%d Runden" % track.laps, Save.format_time(Save.best_time(track.id))]
	_board.visible = _page == "board"
	if _board.visible:
		_fill_board(track)


## Writes the board of a track: the best race times on the left, the most points of the free
## flight on the right, each with the dragon and the day.
func _fill_board(track: TrackDefinition) -> void:
	for child in _board_box.get_children():
		_board_box.remove_child(child)
		child.queue_free()
	_board_box.add_child(UiKit.caption("Bestenliste", 20))
	_board_box.add_child(UiKit.label(track.display_name, 40, UiKit.TEXT, true))
	_board_box.add_child(UiKit.label(track.theme, 21, UiKit.MUTED))
	_board_box.add_child(_gap(6))
	_board_box.add_child(UiKit.divider())
	_board_box.add_child(_gap(6))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 56)
	_board_box.add_child(columns)
	columns.add_child(_board_list("Rennen · beste Zeiten", board_lines(track.id, Save.RACE)))
	columns.add_child(_board_list("Freiflug · meiste Punkte", board_lines(track.id, Save.HUNT)))
	_board.reset_size()


## The rows of one list of the board as texts: [rank, result, dragon, day]; empty ranks are
## filled with dashes.
static func board_lines(track: StringName, kind: String) -> Array:
	var lines: Array = []
	var entries := Save.board(track, kind)
	for i in Save.BOARD_SIZE:
		if i >= entries.size():
			lines.append(["%d." % (i + 1), "–", "", ""])
			continue
		var entry: Dictionary = entries[i]
		var value := Save.format_time(float(entry["value"])) if kind == Save.RACE else "%d" % int(entry["value"])
		var dragon := String(entry.get("dragon", ""))
		var known := false
		for d in DragonRegistry.all():
			if String(d.id) == dragon:
				known = true
		lines.append(["%d." % (i + 1), value, DragonRegistry.by_id(StringName(dragon)).display_name if known else "", Save.format_date(String(entry.get("date", "")))])
	return lines


func _board_list(title: String, lines: Array) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.add_child(UiKit.caption(title, 20, UiKit.CYAN))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for line: Array in lines:
		var first: bool = line[0] == "1." and line[1] != "–"
		grid.add_child(UiKit.label(line[0], 26, UiKit.MUTED))
		var value := UiKit.label(line[1], 30, UiKit.GOLD if first else UiKit.TEXT, true)
		value.custom_minimum_size = Vector2(120, 0)
		grid.add_child(value)
		grid.add_child(UiKit.label(line[2], 24, UiKit.TEXT))
		grid.add_child(UiKit.label(line[3], 20, UiKit.MUTED))
	return col
