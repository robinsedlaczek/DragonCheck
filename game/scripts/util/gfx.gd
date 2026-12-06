class_name Gfx
extends RefCounted
## The graphics of the game in steps and levels.
##
## A step is one thing that makes the picture more realistic and costs time (bounced light,
## reflections ...). A level is a bundle of steps that can be chosen in the settings. SkyKit and the
## viewports ask Gfx what to switch on. Level 0 is the graphics as they were before the steps existed.
##
## For measuring, steps can be switched on alone:  --gfx=sdfgi,ssr   (or a level:  --gfx=high)

## Photographic rendering of brightness and color (AgX instead of ACES).
const TONE := &"tone"
## Ambient shadows in corners in full resolution and finer.
const AO := &"ao"
## Light that surfaces near each other throw at one another, from what is on screen (SSIL).
const SSIL := &"ssil"
## Light that bounces through the whole world (SDFGI).
const SDFGI := &"sdfgi"
## Reflections of what is on screen on water, metal and wet ground (SSR).
const SSR := &"ssr"
## Haze in the air with shafts of light, in every mode (volumetric fog).
const HAZE := &"haze"
## Finer, softer shadows of the sun.
const SHADOWS := &"shadows"
## Smoother edges: four samples per pixel instead of two.
const MSAA4 := &"msaa4"
## Smoother edges and calmer fine detail over time (TAA).
const TAA := &"taa"
## A slight blur in the far distance, like a camera lens.
const DOF := &"dof"

## On screens with very many pixels: work out fewer pixels and build the full picture from several
## frames (FSR 2). Smooths edges as well, so the other edge smoothing is switched off with it.
const UPSCALE := &"upscale"

## Photographed surfaces instead of computed patterns, in the worlds that have them.
const PHOTO := &"photo"

const STEPS: Array[StringName] = [TONE, AO, SSIL, SDFGI, SSR, HAZE, SHADOWS, MSAA4, TAA, DOF, UPSCALE, PHOTO]

## With UPSCALE, the 3D picture is worked out with at most this many pixels (3840 x 1080, the
## screen of the first benchmark runs); smaller windows are worked out in full.
const PIXEL_BUDGET := 3840.0 * 1080.0

## The levels, from the graphics of before upwards. "name" is shown in the settings (German).
const LEVELS: Array[Dictionary] = [
	{"id": &"standard", "name": "Standard", "steps": [],
		"text": "Standard: die schnellste Grafik, für schwächere Rechner und sehr große Bildschirme."},
	{"id": &"high", "name": "Hoch", "steps": [TONE, AO, SHADOWS, HAZE, SSIL, UPSCALE, PHOTO],
		"text": "Hoch: feinere Schatten, Dunst in der Luft und weicheres Licht in Ecken und Winkeln."},
	{"id": &"ultra", "name": "Ultra", "steps": [TONE, AO, SHADOWS, HAZE, SSIL, UPSCALE, PHOTO, SDFGI, SSR, DOF],
		"text": "Ultra: dazu Licht, das von Flächen zurückgeworfen wird, Spiegelungen und Unschärfe in der Ferne. Braucht eine starke Grafikkarte."},
]
## The level the game starts with when nothing was chosen: the highest that meets the performance
## target in every scene on the machine of the benchmark runs (see docs/plan/implementation-plan-v1.11.md).
const DEFAULT_LEVEL := 1

static var level := DEFAULT_LEVEL
## The steps switched on (a set). Usually those of the level; --gfx=<steps> sets them freely.
static var active: Dictionary = {}
## False in VR and with the simple renderer: there the graphics stay as before.
static var allowed := true
## The pixel budget in use (--gfx-pixels=<number> sets another one, to try the upscaling in a small window).
static var pixel_budget := PIXEL_BUDGET
## The share of width and height the game works out to keep the picture smooth (1 = everything),
## chosen by AutoScale and set by Game.
static var auto_scale := 1.0


static func level_count() -> int:
	return LEVELS.size()


static func level_name(index: int = level) -> String:
	return LEVELS[clampi(index, 0, LEVELS.size() - 1)]["name"]


## What the level does, for the settings (German).
static func level_text(index: int = level) -> String:
	return LEVELS[clampi(index, 0, LEVELS.size() - 1)]["text"]


static func level_steps(index: int) -> Array:
	return LEVELS[clampi(index, 0, LEVELS.size() - 1)]["steps"]


## Chooses a level and switches on its steps.
static func set_level(index: int) -> void:
	level = clampi(index, 0, LEVELS.size() - 1)
	active.clear()
	for step: StringName in level_steps(level):
		active[step] = true


## Switches on exactly the given steps (for measuring). Unknown names are ignored.
static func set_steps(names: Array) -> void:
	active.clear()
	for step in names:
		if STEPS.has(StringName(step)):
			active[StringName(step)] = true


## Reads "--gfx": the id or number of a level, or a list of steps separated by commas.
## Returns false if the text names neither.
static func set_from_text(text: String) -> bool:
	var wanted := text.strip_edges().to_lower()
	for i: int in LEVELS.size():
		if wanted == String(LEVELS[i]["id"]) or wanted == str(i):
			set_level(i)
			return true
	var names: Array = []
	for part: String in wanted.split(",", false):
		if not STEPS.has(StringName(part.strip_edges())):
			return false
		names.append(part.strip_edges())
	if names.is_empty():
		return false
	set_steps(names)
	return true


static func has(step: StringName) -> bool:
	return allowed and active.has(step)


## What is switched on, for reports: the name of the level if the steps are exactly those of one,
## otherwise the list of steps.
static func describe() -> String:
	if not allowed:
		return "standard (fixed: VR or simple renderer)"
	var names: Array = []
	for step: StringName in STEPS:
		if active.has(step):
			names.append(String(step))
	for i: int in LEVELS.size():
		var of_level: Array = []
		for step: StringName in STEPS:
			if level_steps(i).has(step):
				of_level.append(String(step))
		if of_level == names:
			return String(LEVELS[i]["id"])
	return ",".join(names)


## Settings that hold for the whole program (qualities of the effects, shadow map of the sun).
static func apply_global() -> void:
	var fine_ao := has(AO)
	# quality, half size, adaptive target, blur passes, fade-out from, fade-out to
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_HIGH if fine_ao else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
		true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	var fine_shadows := has(SHADOWS)
	RenderingServer.directional_shadow_atlas_set_size(8192 if fine_shadows else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(sun_shadow_filter())
	RenderingServer.positional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH if fine_shadows else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES)
	RenderingServer.environment_set_sdfgi_frames_to_update_light(RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_4_FRAMES)
	RenderingServer.gi_set_use_half_resolution(true)
	RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM, true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)


## How finely the edge of the sun's shadows is smoothed. Without the step SHADOWS it is the
## quality of the project settings - the one the game had before the levels existed. (Version 1.11
## set it one step finer by mistake, which made "Standard" about 15 % slower.)
static func sun_shadow_filter() -> RenderingServer.ShadowQuality:
	if has(SHADOWS):
		return RenderingServer.SHADOW_QUALITY_SOFT_ULTRA
	return int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)) as RenderingServer.ShadowQuality


## Edge smoothing of a viewport that shows the 3D world (the window, or one half of the split screen).
## pixels: how many pixels the window has (both halves of a split screen together).
static func apply_viewport(viewport: Viewport, pixels: float = 0.0) -> void:
	viewport.use_debanding = has(TONE)
	var scale := upscale_factor(pixels)
	viewport.scaling_3d_scale = Game.render_scale * scale * auto_scale
	if scale < 1.0:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		viewport.use_taa = false
		return
	# A picture made smaller only to stay smooth is enlarged sharply (FSR 1); the edge smoothing stays.
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if auto_scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.msaa_3d = Viewport.MSAA_4X if has(MSAA4) else Viewport.MSAA_2X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	viewport.use_taa = has(TAA)


## The share of the window's width and height that is worked out (1 = everything): with UPSCALE,
## windows with more pixels than PIXEL_BUDGET are worked out smaller, but never below 60 %.
static func upscale_factor(pixels: float) -> float:
	if not has(UPSCALE) or pixels <= pixel_budget * 1.05:
		return 1.0
	return clampf(sqrt(pixel_budget / pixels), 0.6, 1.0)


## The steps that live in the environment of a world. cfg: the settings of SkyKit.
static func apply_environment(env: Environment, cfg: Dictionary) -> void:
	if has(TONE):
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		# AgX renders flatter than ACES: a little more exposure and contrast keep the mood of the worlds.
		env.tonemap_exposure = cfg.get("exposure", 1.0) * 1.25
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.12
		env.adjustment_saturation = 1.12
	if has(SSIL):
		env.ssil_enabled = true
		env.ssil_radius = 6.0
		env.ssil_intensity = 1.0
		env.ssil_normal_rejection = 1.0
	if has(SDFGI):
		env.sdfgi_enabled = true
		# The worlds are large and seen from the air: coarse cells, far reach.
		env.sdfgi_min_cell_size = 0.8
		env.sdfgi_cascades = 6
		env.sdfgi_use_occlusion = true
		env.sdfgi_read_sky_light = true
		env.sdfgi_bounce_feedback = 0.5
		env.sdfgi_energy = 1.0
		env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	if has(SSR):
		env.ssr_enabled = true
		env.ssr_max_steps = 64
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.5
	if has(HAZE) and not env.volumetric_fog_enabled:
		# Before, the haze existed only in single player and only in worlds that set a density.
		var density: float = cfg.get("volumetric", 0.0)
		if density > 0.0:
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = density
			env.volumetric_fog_albedo = cfg.get("fog_color", Color(0.8, 0.85, 0.95))
			env.volumetric_fog_length = 600.0
			env.volumetric_fog_anisotropy = 0.6
			env.volumetric_fog_ambient_inject = 0.4
			env.volumetric_fog_sky_affect = 0.0


## The camera lens of a world (null if no step needs one).
static func camera_attributes() -> CameraAttributes:
	if not has(DOF):
		return null
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 260.0
	lens.dof_blur_far_transition = 900.0
	lens.dof_blur_amount = 0.045
	return lens


## The shadows of the sun.
static func apply_sun(sun: DirectionalLight3D) -> void:
	if has(SHADOWS):
		sun.shadow_normal_bias = 1.0
		sun.shadow_blur = 1.0
		sun.directional_shadow_fade_start = 0.85


## For things that move (dragons, riders): they receive the bounced light but do not take part in
## working it out, otherwise the light would lag behind them.
static func mark_moving(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for child: Node in node.get_children():
		mark_moving(child)
