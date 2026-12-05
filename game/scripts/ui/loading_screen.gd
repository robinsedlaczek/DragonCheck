class_name LoadingScreen
extends CanvasLayer
## The picture shown while a world is built: night blue, a slim ring in the color of the track,
## the kind of the track, its name and "Lädt …". It stands still on purpose: the game cannot draw
## while it builds a world, so nothing here moves that would visibly freeze.

const PROMPT := "Lädt …"
const MEADOW_TITLE := "Drachenwiese"
const MEADOW_CAPTION := "Zuhause"
const MEADOW_COLOR := Color(0.55, 0.9, 0.45)
const NIGHT := Color(0.05, 0.06, 0.1)
const FADE_IN := 0.25
const FADE_OUT := 0.4

var title := ""
var caption := ""
var color := UiKit.GOLD

var _root: Control
var _picture: Control


## The loading screen for a race on this track.
static func for_track(id: StringName) -> LoadingScreen:
	var track := Tracks.by_id(id)
	var screen := LoadingScreen.new()
	screen.title = track.display_name
	screen.caption = track.theme
	screen.color = track.color
	return screen


## The loading screen for the way back to the dragon meadow.
static func for_meadow() -> LoadingScreen:
	var screen := LoadingScreen.new()
	screen.title = MEADOW_TITLE
	screen.caption = MEADOW_CAPTION
	screen.color = MEADOW_COLOR
	return screen


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Clicks do not reach what lies below.
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var back := ColorRect.new()
	back.color = NIGHT
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	_picture = Control.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_draw_ring)
	_picture.resized.connect(_picture.queue_redraw)
	_root.add_child(_picture)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	for line: Label in [
		UiKit.caption(caption.to_upper(), 22, color),
		UiKit.label(title, 64, UiKit.GOLD, true),
		UiKit.label(PROMPT, 24, UiKit.MUTED),
	]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(line)


## How visible the screen is: 0 = gone, 1 = covers everything.
func set_shown(amount: float) -> void:
	_root.modulate.a = clampf(amount, 0.0, 1.0)


func shown() -> float:
	return _root.modulate.a


## The texts on the screen, from top to bottom.
func lines() -> PackedStringArray:
	return PackedStringArray([caption.to_upper(), title, PROMPT])


## A slim ring around the texts, with a soft glow, as on the splash screen.
func _draw_ring() -> void:
	var size := _picture.size
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.36
	for i in 6:
		var glow := color
		glow.a = 0.05 - 0.007 * i
		_picture.draw_arc(center, radius, 0.0, TAU, 160, glow, 6.0 + 9.0 * i, true)
	_picture.draw_arc(center, radius, 0.0, TAU, 160, color.lerp(Color.WHITE, 0.25), 3.0, true)
