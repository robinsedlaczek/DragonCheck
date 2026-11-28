class_name Hud
extends Control
## Anzeige eines Spielers im Rennen: Platz, Runde, Zeit, Tempo, Turbo und Hinweise.

var racer: Racer
var racer_count := 2

var _place: Label
var _lap: Label
var _time: Label
var _best: Label
var _speed: Label
var _name: Label
var _msg: Label
var _big: Label
var _boost_bar: ColorRect
var _msg_time := 0.0
var _big_time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(r: Racer, count: int) -> void:
	racer = r
	racer_count = count
	_place = _label(76, 0.0, 0.0, Vector2(28, 14), HORIZONTAL_ALIGNMENT_LEFT)
	_lap = _label(34, 0.0, 0.0, Vector2(32, 112), HORIZONTAL_ALIGNMENT_LEFT)
	_time = _label(46, 1.0, 0.0, Vector2(-28, 18), HORIZONTAL_ALIGNMENT_RIGHT)
	_best = _label(26, 1.0, 0.0, Vector2(-30, 78), HORIZONTAL_ALIGNMENT_RIGHT)
	_speed = _label(40, 0.5, 1.0, Vector2(0, -74), HORIZONTAL_ALIGNMENT_CENTER)
	_name = _label(26, 0.0, 1.0, Vector2(30, -24), HORIZONTAL_ALIGNMENT_LEFT)
	_msg = _label(44, 0.5, 0.26, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_big = _label(170, 0.5, 0.42, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_name.text = racer.display_name()
	_name.add_theme_color_override("font_color", racer.def.body_color.lightened(0.45))

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.45)
	_anchor(bg, 0.5, 1.0)
	bg.offset_left = -152
	bg.offset_right = 152
	bg.offset_top = -44
	bg.offset_bottom = -24
	add_child(bg)
	_boost_bar = ColorRect.new()
	_boost_bar.color = Color(1.0, 0.75, 0.15)
	_anchor(_boost_bar, 0.5, 1.0)
	_boost_bar.offset_left = -148
	_boost_bar.offset_top = -40
	_boost_bar.offset_bottom = -28
	add_child(_boost_bar)

	racer.message.connect(show_message)


func _anchor(c: Control, ax: float, ay: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay


func _label(size: int, ax: float, ay: float, offset: Vector2, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", maxi(size / 5, 5))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.horizontal_alignment = align
	_anchor(l, ax, ay)
	if ax <= 0.0:
		l.grow_horizontal = Control.GROW_DIRECTION_END
	elif ax >= 1.0:
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if ay <= 0.0:
		l.grow_vertical = Control.GROW_DIRECTION_END
	elif ay >= 1.0:
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.offset_left = offset.x
	l.offset_right = offset.x
	l.offset_top = offset.y
	l.offset_bottom = offset.y
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func show_message(text: String, seconds: float, color: Color = Color.WHITE) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)
	_msg_time = seconds


## Grosse Einblendung in der Bildmitte (Countdown, Ziel).
func big(text: String, seconds: float = 1.0, color: Color = Color.WHITE) -> void:
	_big.text = text
	_big.add_theme_color_override("font_color", color)
	_big_time = seconds


func _process(delta: float) -> void:
	if racer == null or not is_instance_valid(racer):
		return
	_place.text = "%d." % racer.place
	_place.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if racer.place == 1 else Color.WHITE)
	_lap.text = "Runde %d/%d" % [mini(racer.lap + 1, racer.laps), racer.laps]
	var t := racer.finish_time if racer.is_finished() else racer.race_time
	_time.text = Save.format_time(t)
	_best.text = "Beste Runde %s" % Save.format_time(racer.best_lap) if racer.best_lap > 0.0 else ""
	_speed.text = "%d km/h" % int(racer.speed * 3.6)
	_speed.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2) if racer.boost > 0.0 else Color.WHITE)
	_boost_bar.offset_right = -148.0 + 296.0 * clampf(racer.boost / Racer.BOOST_SECONDS, 0.0, 1.0)

	_msg_time -= delta
	_msg.modulate.a = clampf(_msg_time * 3.0, 0.0, 1.0)
	if racer.off_track > 0.4 and _msg_time <= 0.0:
		show_message("Zurück zur Strecke!", 0.5, Color(1.0, 0.5, 0.3))
	_big_time -= delta
	_big.modulate.a = clampf(_big_time * 3.0, 0.0, 1.0)
