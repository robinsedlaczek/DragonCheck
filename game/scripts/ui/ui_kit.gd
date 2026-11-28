class_name UiKit
extends RefCounted
## Gemeinsames Aussehen aller Menues und Anzeigen: eine Schrift, wenige Farben,
## abgerundete halbtransparente Flaechen. Alles Weitere baut darauf auf.

const GOLD := Color(1.0, 0.8, 0.26)
const CYAN := Color(0.42, 0.9, 1.0)
const TEXT := Color(0.95, 0.97, 1.0)
const MUTED := Color(0.72, 0.79, 0.88)
const DANGER := Color(1.0, 0.45, 0.35)
const GOOD := Color(0.5, 1.0, 0.55)
const PANEL := Color(0.035, 0.055, 0.1, 0.74)
const PANEL_LIGHT := Color(0.12, 0.17, 0.26, 0.6)

static var _fonts: Dictionary = {}


## Schrift: schmale, moderne Systemschrift; faellt auf die Standardschrift zurueck, wenn es sie nicht gibt.
static func font(bold: bool = false) -> Font:
	var key := "bold" if bold else "regular"
	if not _fonts.has(key):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Roboto", "Noto Sans", "sans-serif"])
		f.font_weight = 700 if bold else 500
		f.allow_system_fallback = true
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_fonts[key] = f
	return _fonts[key]


static func label(text: String, size: int, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	style(l, size, color, bold)
	return l


## Gibt einer Beschriftung Schrift, Farbe, feinen Rand und Schatten (lesbar auf jedem Hintergrund).
static func style(l: Label, size: int, color: Color = TEXT, bold: bool = false) -> void:
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.02, 0.06, 0.75))
	l.add_theme_constant_override("outline_size", clampi(size / 8, 3, 10))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(size / 16, 2))
	l.add_theme_constant_override("shadow_outline_size", clampi(size / 8, 3, 10))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Kleine Ueberschrift in Grossbuchstaben mit Sperrung, z. B. "RUNDE" oder "EINSTELLUNGEN".
static func caption(text: String, size: int = 20, color: Color = CYAN) -> Label:
	var l := label(text.to_upper(), size, color, true)
	var fv := FontVariation.new()
	fv.base_font = font(true)
	fv.spacing_glyph = 2
	l.add_theme_font_override("font", fv)
	return l


## Abgerundete, halbtransparente Flaeche.
static func box(bg: Color = PANEL, radius: int = 18, border: Color = Color(1, 1, 1, 0.1), border_width: int = 1, margin: int = 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 8
	return sb


## Karte: Flaeche mit Inhalt.
static func card(bg: Color = PANEL, radius: int = 18, margin: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, radius, Color(1, 1, 1, 0.1), 1, margin))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Verankert ein Element an einem Punkt seines Elternteils (ax/ay 0..1) mit Versatz in Pixeln.
static func pin(c: Control, ax: float, ay: float, offset: Vector2 = Vector2.ZERO) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.grow_horizontal = Control.GROW_DIRECTION_END if ax <= 0.0 else (Control.GROW_DIRECTION_BEGIN if ax >= 1.0 else Control.GROW_DIRECTION_BOTH)
	c.grow_vertical = Control.GROW_DIRECTION_END if ay <= 0.0 else (Control.GROW_DIRECTION_BEGIN if ay >= 1.0 else Control.GROW_DIRECTION_BOTH)
	c.offset_left = offset.x
	c.offset_right = offset.x
	c.offset_top = offset.y
	c.offset_bottom = offset.y
