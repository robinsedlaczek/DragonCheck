class_name MainMenu
extends Control
## Main menu with pages: start, race (1 or 2 players), training, settings, and the licenses of the
## components from others (reached from the settings).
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
			menu.add_item("p1", "Drache", true)
			menu.add_item("track", "Strecke", true)
			menu.add_item("go", "Training starten")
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
			menu.add_item("settings", "Einstellungen")
			menu.add_item("quit", "Beenden")
			if Game.vr_active:
				menu.set_item_visible("race2", false)
	# In the settings and in the two-player game show both controller assignments.
	Players.assign(2 if _page == "race2" or _page == "settings" else 1)
	_refresh()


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
		"race1", "race2", "training", "settings", "licenses":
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
			_info.text = "Allein üben: Du wählst Strecke und Drachen selbst und fliegst ohne Gegner."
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
		"go":
			if _page == "training":
				_info.text = "%s auf der Strecke „%s“. Schwierigkeit: %s." % [d1.display_name, track.display_name, Game.DIFFICULTY_NAMES[Game.difficulty]]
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
		_preview_info.text = "%s  ·  %s  ·  Bestzeit %s" % [
			track.theme, "1 Runde" if track.laps == 1 else "%d Runden" % track.laps, Save.format_time(Save.best_time(track.id))]
