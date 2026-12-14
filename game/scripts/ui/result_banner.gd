class_name ResultBanner
extends Control
## Result of a race as a tall banner at the right edge of the screen, over the full height.
## The middle of the picture stays free (no darkening) - the victory ceremony keeps playing there.
##
## Look: dark dragon leather with scales and a jagged left edge like the membrane of a wing, gold
## lines as on the winner's crown, and a crest in the color of each dragon. Contents from top to
## bottom: heading, track and difficulty, one block per dragon, best time, menu.

## Width of the banner in screen units (the game uses 1080 units of height).
const WIDTH := 580.0
## Width of the jagged strip at the left edge; the content starts to the right of it.
const EDGE := 38.0

## Crest with the place of a dragon: a shield in the dragon's color; the winner's carries a crown.
class Crest extends Control:
	var place := 1
	var tint := Color.WHITE
	var winner := false

	func _init(place_number: int, color: Color, is_winner: bool) -> void:
		place = place_number
		tint = color
		winner = is_winner
		custom_minimum_size = Vector2(76, 96)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var top := 24.0
		var h := size.y - top
		var shield := PackedVector2Array([
			Vector2(w * 0.08, top), Vector2(w * 0.92, top), Vector2(w * 0.92, top + h * 0.5),
			Vector2(w * 0.5, top + h), Vector2(w * 0.08, top + h * 0.5),
		])
		draw_colored_polygon(shield, tint.darkened(0.25))
		# Lighter upper half, like light on a scale
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.08, top), Vector2(w * 0.92, top), Vector2(w * 0.92, top + h * 0.22), Vector2(w * 0.08, top + h * 0.34),
		]), tint.lightened(0.12))
		var outline := shield.duplicate()
		outline.append(shield[0])
		draw_polyline(outline, UiKit.GOLD if winner else Color(1, 1, 1, 0.45), 3.0 if winner else 2.0, true)
		if winner:
			# Small crown above the shield
			var crown := PackedVector2Array([
				Vector2(w * 0.24, top - 4.0), Vector2(w * 0.2, top - 20.0), Vector2(w * 0.36, top - 11.0),
				Vector2(w * 0.5, top - 24.0), Vector2(w * 0.64, top - 11.0), Vector2(w * 0.8, top - 20.0),
				Vector2(w * 0.76, top - 4.0),
			])
			draw_colored_polygon(crown, UiKit.GOLD)
		var font := UiKit.font(true)
		var text := str(place)
		var font_size := 40
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2((w - text_size.x) * 0.5, top + h * 0.26 + font.get_ascent(font_size) * 0.5)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, 0.6))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


## Fine gold line with a diamond in the middle.
class Divider extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var mid := size.x * 0.5
		var color := Color(UiKit.GOLD, 0.7)
		draw_line(Vector2(0, y), Vector2(mid - 14.0, y), color, 1.5, true)
		draw_line(Vector2(mid + 14.0, y), Vector2(size.x, y), color, 1.5, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid - 8.0, y), Vector2(mid, y - 6.0), Vector2(mid + 8.0, y), Vector2(mid, y + 6.0),
		]), UiKit.GOLD)


var menu: MenuList
## The data the banner shows (see setup()).
var data: Dictionary = {}
## One block per dragon, in the order of the places.
var blocks: Array[Control] = []

var _box: VBoxContainer
var _back: ColorRect
var _slide := 1.0


func _init() -> void:
	name = "ResultBanner"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Right edge, full height.
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = -WIDTH
	offset_right = 0.0
	offset_top = 0.0
	offset_bottom = 0.0

	_back = ColorRect.new()
	_back.name = "Leather"
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.material = Mat.shader("banner", {"edge": EDGE})
	_back.resized.connect(_on_resized)
	add_child(_back)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(EDGE) + 34)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 48)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	margin.add_child(_box)


## Share of the screen width the banner covers (0..1).
func share() -> float:
	var width := get_viewport_rect().size.x if is_inside_tree() else 1920.0
	return clampf(WIDTH / maxf(width, 1.0), 0.0, 0.6)


## Fills the banner. data:
##   heading: "Ergebnis", track: name of the track, difficulty: name of the difficulty level,
##   rows: one Dictionary per dragon in the order of the places with
##         place, name, time (text), color, winner (bool), lap (text or ""), detail (text or ""),
##   best: text of the best-time line, new_best (bool),
##   best_title / new_best_title: captions of that line (default "Bestzeit" / "Neue Bestzeit!").
func setup(content: Dictionary) -> void:
	data = content
	_box.add_child(UiKit.caption(String(content.get("heading", "Ergebnis")), 24, UiKit.GOLD))
	var track := UiKit.label(String(content.get("track", "")), 46, UiKit.TEXT, true)
	track.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(track)
	_box.add_child(UiKit.label(String(content.get("difficulty", "")), 24, UiKit.MUTED))
	_gap(6)
	_box.add_child(Divider.new())
	_gap(10)
	for row: Dictionary in content.get("rows", []):
		_box.add_child(_block(row))
		_gap(14)
	# Everything below moves to the bottom of the banner.
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(spacer)
	var new_best: bool = content.get("new_best", false)
	var best_title := String(content.get("new_best_title", "Neue Bestzeit!")) if new_best else String(content.get("best_title", "Bestzeit"))
	_box.add_child(UiKit.caption(best_title, 22, UiKit.GOLD if new_best else UiKit.CYAN))
	if not new_best:
		_box.add_child(UiKit.label(String(content.get("best", "")), 34, UiKit.TEXT, true))
	_gap(4)
	_box.add_child(Divider.new())
	_gap(4)
	menu = MenuList.new()
	menu.row_width = WIDTH - EDGE - 70.0
	_box.add_child(menu)


func _gap(height: int) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(gap)


## One dragon: crest with the place on the left, name and time on the right.
func _block(row: Dictionary) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 22)
	var winner: bool = row.get("winner", false)
	var tint: Color = row.get("color", Color.WHITE)
	line.add_child(Crest.new(int(row.get("place", 0)), tint, winner))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	text.add_child(UiKit.label(String(row.get("name", "")), 28, tint.lightened(0.55), true))
	text.add_child(UiKit.label(String(row.get("time", "")), 50 if winner else 42, UiKit.GOLD if winner else UiKit.TEXT, true))
	for key: String in ["lap", "detail"]:
		var extra := String(row.get(key, ""))
		if extra != "":
			text.add_child(UiKit.label(extra, 20, UiKit.MUTED))
	blocks.append(line)
	return line


func _ready() -> void:
	_on_resized()
	# The banner glides in calmly from the right.
	_slide = 1.0
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.tween_property(self, "_slide", 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	offset_left = -WIDTH + _slide * (WIDTH + 20.0)
	offset_right = _slide * (WIDTH + 20.0)


func _on_resized() -> void:
	(_back.material as ShaderMaterial).set_shader_parameter("size", _back.size)
