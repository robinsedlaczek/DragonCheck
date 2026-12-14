class_name HuntFx
extends Node3D
## What is seen in the world when points are won in free flight: the number rises into the air
## as glowing writing, and sparks fly. Also the building blocks for flames and bursts that the
## remains of shot objects and the burning scenery use.

## Seconds a number stays, how fast it rises (m/s) and how tall its letters are (m).
const LABEL_SECONDS := 1.4
const LABEL_RISE := 5.0
const LABEL_HEIGHT := 3.4
const BURST_SECONDS := 1.3

## Numbers in the air right now: {"node", "time"}.
var labels: Array[Dictionary] = []
## Bursts of particles in the air right now: {"node", "time"}.
var bursts: Array[Dictionary] = []
## Counters and the last text (for tests).
var labels_shown := 0
var bursts_shown := 0
var last_text := ""

static var _puff: Texture2D
static var _flame_mesh: QuadMesh
static var _spark_mesh: QuadMesh


## Lets a text ("+10") rise from this place and fade.
func points(at: Vector3, text: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = UiKit.font(true)
	label.font_size = 96
	label.pixel_size = LABEL_HEIGHT / 96.0
	label.outline_size = 22
	label.modulate = color
	label.outline_modulate = Color(0.05, 0.03, 0.0, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.shaded = false
	label.render_priority = 5
	add_child(label)
	label.position = at
	labels.append({"node": label, "time": 0.0})
	labels_shown += 1
	last_text = text
	return label


## A short burst of sparks in these colors.
func sparks(at: Vector3, colors: Array, amount: int = 28, speed: float = 14.0, gravity: float = 12.0, size: float = 0.7) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = BURST_SECONDS
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.2
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	var pick := Gradient.new()
	pick.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var list := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		list.append(colors[i])
	pick.offsets = offsets
	pick.colors = list
	p.color_initial_ramp = pick
	p.mesh = spark_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = at
	p.emitting = true
	bursts.append({"node": p, "time": 0.0})
	bursts_shown += 1
	return p


func tick(delta: float) -> void:
	for i in range(labels.size() - 1, -1, -1):
		var entry := labels[i]
		var label: Label3D = entry["node"]
		entry["time"] = float(entry["time"]) + delta
		var k := float(entry["time"]) / LABEL_SECONDS
		label.position.y += LABEL_RISE * delta * (1.0 - 0.6 * k)
		# It pops up, stays, and fades in its last third.
		label.scale = Vector3.ONE * minf(0.4 + k * 6.0, 1.0)
		label.modulate.a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
		label.outline_modulate.a = 0.9 * label.modulate.a
		if k >= 1.0:
			label.queue_free()
			labels.remove_at(i)
	for i in range(bursts.size() - 1, -1, -1):
		var entry := bursts[i]
		entry["time"] = float(entry["time"]) + delta
		if float(entry["time"]) > BURST_SECONDS + 0.3:
			(entry["node"] as Node).queue_free()
			bursts.remove_at(i)


# ---------------------------------------------------------------- Building blocks

## Soft round puff: the picture of one particle.
static func puff() -> Texture2D:
	if _puff == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 0.85, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 64
		tex.height = 64
		_puff = tex
	return _puff


static func _particle_material(additive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = puff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func spark_mesh() -> QuadMesh:
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new()
		_spark_mesh.size = Vector2.ONE
		_spark_mesh.material = _particle_material(false)
	return _spark_mesh


static func flame_mesh() -> QuadMesh:
	if _flame_mesh == null:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2.ONE
		_flame_mesh.material = _particle_material(false)
	return _flame_mesh


## A fire that keeps burning: flames that rise `height` meters from a ball of this radius and
## end in dark smoke.
static func flames(radius: float, height: float, amount: int = 22) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = maxf(radius, 0.1)
	process.direction = Vector3.UP
	process.spread = 14.0
	var life := 1.1
	process.initial_velocity_min = height / life * 0.6
	process.initial_velocity_max = height / life * 1.1
	process.gravity = Vector3(0, 1.5, 0)
	process.scale_min = radius * 1.4
	process.scale_max = radius * 2.4
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.35))
	var shrink_tex := CurveTexture.new()
	shrink_tex.curve = shrink
	process.scale_curve = shrink_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.1, 0.35, 0.6, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.9, 0.35, 0.0), Color(1.0, 0.8, 0.2, 0.95), Color(1.0, 0.42, 0.05, 0.9),
		Color(0.85, 0.14, 0.03, 0.75), Color(0.16, 0.14, 0.14, 0.5), Color(0.2, 0.2, 0.2, 0.0)])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.process_material = process
	p.draw_pass_1 = flame_mesh()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-radius * 3.0, -radius * 2.0, -radius * 3.0), Vector3(radius * 6.0, height * 1.6 + radius * 4.0, radius * 6.0))
	return p
