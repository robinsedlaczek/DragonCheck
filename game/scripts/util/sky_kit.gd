class_name SkyKit
extends RefCounted
## Builds sky, ambient light, fog and sun of a world from a few settings.


## cfg keys (all optional):
##   sky: Dictionary with parameters for shaders/sky.gdshader
##   sun_dir: Vector3 (direction TOWARDS the sun), sun_color: Color, sun_energy: float
##   ambient: float, fog_color: Color, fog_density: float, fog_sky: float
##   volumetric: float (density, 0 = off), glow: float, exposure: float
##   aerial: float (how strongly the fog takes on the sky color)
static func apply(parent: Node3D, cfg: Dictionary) -> WorldEnvironment:
	var mobile := RenderingServer.get_current_rendering_method() != "forward_plus"

	var sky_mat := Mat.shader("sky", cfg.get("sky", {}))
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if mobile else Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = cfg.get("ambient", 1.0)
	if cfg.has("ambient_color"):
		# Custom ambient light instead of sky light (e.g. in space, where the sky is black)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = cfg["ambient_color"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = cfg.get("exposure", 1.0)
	env.tonemap_white = 6.0

	env.fog_enabled = true
	env.fog_light_color = cfg.get("fog_color", Color(0.7, 0.78, 0.9))
	env.fog_density = cfg.get("fog_density", 0.0006)
	env.fog_aerial_perspective = cfg.get("aerial", 0.6)
	env.fog_sky_affect = cfg.get("fog_sky", 0.0)
	env.fog_sun_scatter = 0.25

	env.glow_enabled = true
	env.glow_intensity = cfg.get("glow", 0.6)
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if cfg.get("glow_soft", false) else Environment.GLOW_BLEND_MODE_ADDITIVE

	if not mobile:
		env.ssao_enabled = true
		env.ssao_radius = 2.0
		env.ssao_intensity = 1.6
		var vol: float = cfg.get("volumetric", 0.0)
		if vol > 0.0 and Game.player_count() == 1:
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = vol
			env.volumetric_fog_albedo = cfg.get("fog_color", Color(0.8, 0.85, 0.95))
			env.volumetric_fog_length = 600.0
			env.volumetric_fog_anisotropy = 0.6
			env.volumetric_fog_ambient_inject = 0.4
			env.volumetric_fog_sky_affect = 0.0

		Gfx.apply_environment(env, cfg)

	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = Gfx.camera_attributes()
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	var dir: Vector3 = cfg.get("sun_dir", Vector3(0.4, 0.6, 0.3)).normalized()
	sun.light_color = cfg.get("sun_color", Color(1.0, 0.95, 0.85))
	sun.light_energy = cfg.get("sun_energy", 1.4)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = cfg.get("shadow_distance", 700.0)
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.5
	sun.light_angular_distance = 0.6
	Gfx.apply_sun(sun)
	# The light shines along -Z; it should point away from the sun.
	sun.basis = Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	parent.add_child(sun)
	return we
