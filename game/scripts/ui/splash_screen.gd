class_name SplashScreen
extends Node3D
## The splash screen at the start of the game: night blue, a slim golden ring, the two dragons of the
## game fly through it towards the viewer one after the other, then the title in gold.
##
## Everything follows one clock ("time", in seconds): set_time() shows any moment, so the screen can
## be tested and photographed. The finished picture stays and asks for a key: only when a key or
## button is pressed, "finished" is emitted (once); Game then fades over to the dragon meadow.
## A key during the animation jumps to the finished picture.

signal finished

## From this moment on the picture is finished and asks for a key.
const READY := 5.3
## The ring appears.
const RING_FROM := 0.25
const RING_TO := 1.5
## The first dragon appears in the distance, passes the ring, and is gone.
const FLIGHT_FROM := 0.9
const PASS := 2.5
const FLIGHT_TO := 3.4
## The second dragon follows this much later; it sweeps past on the other side.
const FOLLOW := 0.42
## The title appears letter by letter, then the line and the two small lines.
const TITLE_FROM := 3.1
const TITLE_TO := 4.0
const LINES_TO := 4.8
## Keys and buttons count from this moment on (a key still held from starting the game does not).
const SKIP_AFTER := 0.5

const TITLE := "DragonCheck"
const PROMPT := "Drücke eine Taste"
const CAPTION := "Drachenrennen am Himmel"
const CREDIT := "Produziert von Berenike und Papi"
const NIGHT := Color(0.05, 0.06, 0.1)
const RING_RADIUS := 6.6
const RING_CENTER := Vector3(0.0, 0.0, 0.0)
## Flight speed in m/s (the cruising speed of the game).
const SPEED := 40.0
const CAMERA_POSITION := Vector3(0.0, -1.2, -30.0)
const CAMERA_TARGET := Vector3(0.0, -4.4, 0.0)
const LINE_WIDTH := 520.0

var time := 0.0
var done := false
## The dragons of both players; "dragon" is the first, "second" the one that follows.
var dragons: Array[DragonVisual] = []
var dragon: DragonVisual
var second: DragonVisual
var ring: Node3D
var pulse: MeshInstance3D
var title: Label
var caption: Label
var credit: Label
var prompt: Label
var line: ColorRect
var veil: ColorRect

var _ring_material: StandardMaterial3D
var _pulse_material: StandardMaterial3D
var _ring_light: OmniLight3D
var _rushed := false
var _rushed_again := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_world()
	_build_title()
	set_time(0.0)


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if done or time < SKIP_AFTER or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_F11:
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		confirm()


## A key or button: during the animation it jumps to the finished picture, there it ends the screen.
func confirm() -> void:
	if done:
		return
	if time < READY:
		_rushed = true
		_rushed_again = true
		set_time(READY)
		return
	Sfx.play("click", -4.0, 1.4)
	finish()


## Lets the clock run on. The screen does not end by itself: the finished picture waits for a key.
func advance(delta: float) -> void:
	if done:
		return
	set_time(time + delta)
	if time >= PASS and not _rushed:
		_rushed = true
		Sfx.play("boost", -12.0, 0.75)
	if time >= PASS + FOLLOW and not _rushed_again:
		_rushed_again = true
		Sfx.play("boost", -13.0, 0.85)


## Ends the screen (once).
func finish() -> void:
	if done:
		return
	done = true
	finished.emit()


## The meadow is being built: the line that asked for a key says so, and the picture stands still.
func show_loading() -> void:
	set_process(false)
	prompt.text = LoadingScreen.PROMPT
	prompt.modulate.a = 1.0


## Shows the given moment.
func set_time(seconds: float) -> void:
	time = maxf(seconds, 0.0)
	# The picture comes out of the dark the window opens with.
	veil.color.a = 1.0 - _ease(_span(time, 0.0, 0.9))
	# Ring: grows a little and lights up; it flares when the dragon passes.
	var shown := _ease(_span(time, RING_FROM, RING_TO))
	ring.visible = shown > 0.0
	ring.scale = Vector3.ONE * lerpf(0.82, 1.0, shown)
	ring.rotation.z = lerpf(-0.5, 0.0, shown)
	var flare := ring_flare(time)
	_ring_material.emission_energy_multiplier = shown * (1.7 + 2.6 * flare)
	_ring_material.albedo_color = UiKit.GOLD * shown
	_ring_light.light_energy = shown * (1.2 + 5.0 * flare)
	# A second ring spreads from the first and fades.
	var spread := _span(time, PASS, PASS + 1.1)
	pulse.visible = spread > 0.0 and spread < 1.0
	pulse.scale = Vector3.ONE * (1.0 + 0.9 * _ease(spread))
	_pulse_material.albedo_color = Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.55 * (1.0 - spread) * (1.0 - spread))
	# Dragons: the second follows the first and leans to the other side.
	for i: int in dragons.size():
		var own := time - FOLLOW * i
		var side := -1.0 if i == 0 else 1.0
		dragons[i].visible = own >= FLIGHT_FROM and own < FLIGHT_TO
		var at := dragon_position(time, i)
		var ahead := dragon_position(time + 0.05, i)
		dragons[i].look_at_from_position(at, ahead, Vector3.UP)
		dragons[i].rotate_object_local(Vector3.BACK, side * 0.55 * _ease(_span(own, PASS, FLIGHT_TO)))
	# Title: letter by letter, then the line, then the small lines.
	var written := _span(time, TITLE_FROM, TITLE_TO)
	title.visible_ratio = written
	title.modulate.a = _ease(_span(time, TITLE_FROM, TITLE_FROM + 0.4))
	var drawn := _ease(_span(time, TITLE_TO - 0.3, TITLE_TO + 0.5))
	line.size.x = LINE_WIDTH * drawn
	line.position.x = -LINE_WIDTH * drawn * 0.5
	line.modulate.a = drawn
	caption.modulate.a = _ease(_span(time, TITLE_TO, TITLE_TO + 0.6))
	credit.modulate.a = _ease(_span(time, LINES_TO - 0.6, LINES_TO)) * 0.85
	# The request for a key comes last and breathes quietly while it waits.
	prompt.modulate.a = _ease(_span(time, READY - 0.5, READY)) * prompt_glow(time)


## How bright the request for a key is (0..1) while it waits: a slow, quiet breathing.
func prompt_glow(seconds: float) -> float:
	return 0.7 + 0.3 * cos((seconds - READY) * 2.4)


## Where a dragon is at a moment: it comes straight out of the distance, passes the middle of the
## ring and then rises past the viewer. The first dragon (which = 0) passes the ring at PASS and
## leaves to the right of the viewer; the second (which = 1) follows FOLLOW later on the mirrored
## path and leaves to the left.
func dragon_position(seconds: float, which: int = 0) -> Vector3:
	var side := 1.0 if which == 0 else -1.0
	var z := (PASS + FOLLOW * which - seconds) * SPEED
	if z >= 0.0:
		# Out of the distance, from a little to the side and below.
		return RING_CENTER + Vector3(side * z * 0.05, -z * 0.035, z)
	var k := -z / absf(CAMERA_POSITION.z)
	return RING_CENTER + Vector3(side * -5.2 * k * k, 4.6 * k * k, z)


## How strongly the ring flares (0..1): it rises quickly as a dragon passes and dies away; the
## second dragon makes it flare once more.
func ring_flare(seconds: float) -> float:
	return maxf(_flare(seconds), _flare(seconds - FOLLOW))


static func _flare(seconds: float) -> float:
	if seconds < PASS - 0.15:
		return 0.0
	if seconds < PASS:
		return _span(seconds, PASS - 0.15, PASS)
	return pow(1.0 - _span(seconds, PASS, PASS + 1.3), 2.0)


static func _span(value: float, from: float, to: float) -> float:
	return clampf((value - from) / (to - from), 0.0, 1.0)


static func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = NIGHT * 0.55
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.38, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	# A soft glow of deep blue behind the ring, so that the night has depth.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.16, 0.26, 0.5, 0.75))
	gradient.set_color(1, Color(0.05, 0.08, 0.2, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var backdrop := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(150.0, 150.0)
	backdrop.mesh = quad
	var glow := Mat.halo(Color.WHITE, 1.0)
	glow.albedo_texture = texture
	backdrop.material_override = glow
	backdrop.position = RING_CENTER + Vector3(0.0, 2.0, 60.0)
	backdrop.rotation.y = PI
	add_child(backdrop)

	# The ring lies in the XY plane and faces the viewer.
	var facing := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP)
	ring = Node3D.new()
	ring.position = RING_CENTER
	add_child(ring)
	_ring_material = Mat.glow(UiKit.GOLD, 2.2)
	_ring_material.roughness = 0.35
	_ring_material.metallic = 0.6
	var kit := MeshKit.new()
	kit.torus(Vector3.ZERO, facing, RING_RADIUS, Vector2(0.2, 0.2), 96, 10)
	kit.torus(Vector3.ZERO, facing, RING_RADIUS + 0.8, Vector2(0.05, 0.05), 96, 6)
	kit.attach(ring, _ring_material, false)
	_pulse_material = Mat.halo(UiKit.GOLD, 2.0)
	var pulse_kit := MeshKit.new()
	pulse_kit.torus(Vector3.ZERO, facing, RING_RADIUS, Vector2(0.045, 0.045), 96, 6)
	pulse = pulse_kit.attach(self, _pulse_material, false)
	pulse.position = RING_CENTER
	_ring_light = OmniLight3D.new()
	_ring_light.light_color = Color(1.0, 0.78, 0.4)
	_ring_light.omni_range = 46.0
	_ring_light.position = RING_CENTER + Vector3(0.0, 0.0, -1.0)
	add_child(_ring_light)

	# Light: warm from the front, cool from behind (it draws the outline of the wings).
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.68)
	key.light_energy = 1.25
	add_child(key)
	key.look_at_from_position(Vector3(-12.0, 14.0, -30.0), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.45, 0.62, 1.0)
	rim.light_energy = 1.1
	add_child(rim)
	rim.look_at_from_position(Vector3(10.0, 8.0, 30.0), Vector3.ZERO)

	# Fine golden sparks drift upwards.
	var sparks := CPUParticles3D.new()
	var spark := QuadMesh.new()
	spark.size = Vector2(0.2, 0.2)
	var spark_material := Mat.halo(Color(1.0, 0.82, 0.45, 0.9), 2.4)
	spark_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_material.vertex_color_use_as_albedo = true
	# (round, soft dots)
	var dot := Gradient.new()
	dot.set_color(0, Color(1, 1, 1, 1))
	dot.set_color(1, Color(1, 1, 1, 0))
	var dot_texture := GradientTexture2D.new()
	dot_texture.gradient = dot
	dot_texture.width = 32
	dot_texture.height = 32
	dot_texture.fill = GradientTexture2D.FILL_RADIAL
	dot_texture.fill_from = Vector2(0.5, 0.5)
	dot_texture.fill_to = Vector2(1.0, 0.5)
	spark_material.albedo_texture = dot_texture
	spark.material = spark_material
	sparks.mesh = spark
	sparks.amount = 110
	sparks.lifetime = 7.0
	sparks.preprocess = 7.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(26.0, 15.0, 18.0)
	sparks.direction = Vector3(0.15, 1.0, 0.0)
	sparks.spread = 25.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.25
	sparks.initial_velocity_max = 0.9
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.6
	var fading := Gradient.new()
	fading.set_color(0, Color(1, 1, 1, 0))
	fading.add_point(0.25, Color(1, 1, 1, 1))
	fading.add_point(0.75, Color(1, 1, 1, 1))
	fading.set_color(fading.get_point_count() - 1, Color(1, 1, 1, 0))
	sparks.color_ramp = fading
	sparks.position = RING_CENTER + Vector3(0.0, 0.0, 2.0)
	add_child(sparks)

	for i: int in 2:
		var visual := DragonVisual.new()
		add_child(visual)
		visual.setup(DragonRegistry.by_id(Game.dragon_ids[i]))
		visual.set_pose(DragonVisual.Pose.FLY)
		visual.flap_rate = 1.5 + 0.2 * i
		dragons.append(visual)
	dragon = dragons[0]
	second = dragons[1]

	var camera := Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.look_at_from_position(CAMERA_POSITION, CAMERA_TARGET)
	camera.make_current()


func _build_title() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	add_child(canvas)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	title = UiKit.label(TITLE, 124, UiKit.GOLD, true)
	var wide := FontVariation.new()
	wide.base_font = UiKit.font(true)
	wide.spacing_glyph = 7
	title.add_theme_font_override("font", wide)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The letters appear where they will stand, instead of the growing word being centered anew.
	title.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	UiKit.pin(title, 0.5, 0.745)
	root.add_child(title)

	var holder := Control.new()
	UiKit.pin(holder, 0.5, 0.83)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	line = ColorRect.new()
	line.color = Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.9)
	line.size = Vector2(0.0, 3.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(line)

	caption = UiKit.caption(CAPTION, 26, UiKit.CYAN)
	var spaced := FontVariation.new()
	spaced.base_font = UiKit.font(true)
	spaced.spacing_glyph = 6
	caption.add_theme_font_override("font", spaced)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(caption, 0.5, 0.868)
	root.add_child(caption)

	credit = UiKit.label(CREDIT, 22, UiKit.MUTED)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(credit, 0.5, 0.965)
	root.add_child(credit)

	prompt = UiKit.label(PROMPT, 24, UiKit.GOLD)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(prompt, 0.5, 0.918)
	root.add_child(prompt)

	veil = ColorRect.new()
	veil.color = NIGHT
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
