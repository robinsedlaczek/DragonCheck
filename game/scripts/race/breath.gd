class_name Breath
extends Node3D
## The breath of a dragon in the race: a stream of fire (Glut) or of icy gas (Azur) from its mouth.
## This node only shows the stream; who is hit is decided by hits().

## Length of the stream in meters, its radius at the mouth and how much it widens per meter.
const RANGE := 45.0
const START_RADIUS := 3.0
const SPREAD := 0.2
## A dragon in the stream slows down to this share of its cruising speed, with this deceleration
## in m/s².
const SLOW_FACTOR := 0.55
const BRAKE := 34.0

var kind: DragonDefinition.BreathKind = DragonDefinition.BreathKind.FIRE
var particles: GPUParticles3D
var glow: OmniLight3D
var active := false


## True if a point lies inside the stream that starts at origin and points along direction.
## size: radius of the thing at the point; it is hit as soon as its edge is in the stream.
static func hits(origin: Vector3, direction: Vector3, point: Vector3, size: float = 0.0) -> bool:
	var to := point - origin
	var along := to.dot(direction)
	if along < -size or along > RANGE + size:
		return false
	var beside := (to - direction * along).length()
	return beside <= START_RADIUS + maxf(along, 0.0) * SPREAD + size


func setup(breath_kind: DragonDefinition.BreathKind) -> void:
	name = "Breath"
	kind = breath_kind
	var fire := kind == DragonDefinition.BreathKind.FIRE

	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, 0, -1)
	process.spread = 6.0
	process.initial_velocity_min = 52.0
	process.initial_velocity_max = 66.0
	process.gravity = Vector3(0, 3.0 if fire else -2.0, 0)
	process.damping_min = 8.0
	process.damping_max = 14.0
	process.scale_min = 0.8
	process.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.2))
	grow.add_point(Vector2(0.35, 0.65))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	process.scale_curve = grow_tex
	var ramp := Gradient.new()
	if fire:
		ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 0.8, 1.0])
		ramp.colors = PackedColorArray([Color(1.0, 1.0, 0.8, 0.0), Color(1.0, 0.92, 0.4, 0.8), Color(1.0, 0.5, 0.06, 0.7),
			Color(0.85, 0.14, 0.02, 0.5), Color(0.25, 0.08, 0.05, 0.0)])
	else:
		ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 0.8, 1.0])
		ramp.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(0.85, 0.97, 1.0, 0.8), Color(0.35, 0.8, 1.0, 0.7),
			Color(0.15, 0.5, 1.0, 0.5), Color(0.6, 0.8, 1.0, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex

	# Each particle is a soft round puff that always faces the camera.
	var puff := Gradient.new()
	puff.offsets = PackedFloat32Array([0.0, 0.55, 0.85, 1.0])
	puff.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	var puff_tex := GradientTexture2D.new()
	puff_tex.gradient = puff
	puff_tex.fill = GradientTexture2D.FILL_RADIAL
	puff_tex.fill_from = Vector2(0.5, 0.5)
	puff_tex.fill_to = Vector2(0.5, 0.0)
	puff_tex.width = 64
	puff_tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	# Brighter than white, so that the stream glows.
	mat.albedo_color = Color(1.5, 1.25, 1.0) if fire else Color(1.0, 1.25, 1.5)
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = puff_tex
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = Vector2(6.5, 6.5)
	quad.material = mat

	particles = GPUParticles3D.new()
	particles.name = "Stream"
	particles.amount = 170
	particles.lifetime = 0.85
	# The stream is fixed to the head: it points where the dragon looks, however fast the dragon flies.
	particles.local_coords = true
	particles.process_material = process
	particles.draw_pass_1 = quad
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-25, -25, -70), Vector3(50, 50, 80))
	particles.emitting = false
	add_child(particles)

	glow = OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color(1.0, 0.55, 0.15) if fire else Color(0.55, 0.85, 1.0)
	glow.light_energy = 0.0
	glow.omni_range = 16.0
	glow.position = Vector3(0, 0, -3.0)
	add_child(glow)


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	particles.emitting = on


func _process(delta: float) -> void:
	var want := 2.2 if active else 0.0
	glow.light_energy = lerpf(glow.light_energy, want, minf(delta * 10.0, 1.0))
