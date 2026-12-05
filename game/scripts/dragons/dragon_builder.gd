class_name DragonBuilder
extends RefCounted
## Builds the dragon model from a DragonDefinition.
##
## Model coordinates: facing -Z, up +Y, right +X. Scale: meters.
## All dragons are wyverns: two hind legs, the wings are the front legs and
## carry claws at the wrist, on which the dragon stands on the ground.

const SEGS := 20

var def: DragonDefinition
var rig: DragonVisual
var skin: ShaderMaterial
var limb: ShaderMaterial
var spike_mat: ShaderMaterial
var horn_mat: ShaderMaterial
var claw_mat: ShaderMaterial
var membrane: ShaderMaterial
var eye_mat: StandardMaterial3D
var pupil_mat: StandardMaterial3D
var tooth_mat: StandardMaterial3D
var leather: StandardMaterial3D
var leather_dark: StandardMaterial3D
var brass: StandardMaterial3D
# Smoothed paths of torso, skull and lower jaw: the leather gear is fitted to them.
var _body_sm: Array = []
var _head_sm: Array = []
var _jaw_sm: Array = []


static func build(visual: DragonVisual, definition: DragonDefinition) -> void:
	var b := DragonBuilder.new()
	b.def = definition
	b.rig = visual
	b._materials()
	b._body()
	b._neck_and_head()
	for i in 2:
		b._wing(i)
		b._leg(i)
	b._saddle()
	b._bridle()


func _materials() -> void:
	skin = Mat.shader("dragon_skin", {
		"base_color": def.body_color, "belly_color": def.belly_color, "dark_color": def.dark_color,
	})
	limb = Mat.shader("dragon_skin", {
		"base_color": def.body_color.darkened(0.2), "belly_color": def.belly_color, "dark_color": def.dark_color,
		"scales_around": 12.0, "scales_along": 9.0,
	})
	spike_mat = Mat.shader("dragon_skin", {
		"base_color": def.dark_color.lightened(0.08), "belly_color": def.dark_color, "dark_color": def.dark_color.darkened(0.4),
		"scale_strength": 0.3, "scales_around": 3.0, "scales_along": 10.0, "gloss": 0.8,
	})
	horn_mat = Mat.shader("dragon_skin", {
		"base_color": def.horn_color, "belly_color": def.horn_color, "dark_color": def.horn_color.darkened(0.55),
		"scale_strength": 0.35, "scales_around": 2.0, "scales_along": 16.0, "gloss": 0.55, "metal": 0.0,
	})
	claw_mat = Mat.shader("dragon_skin", {
		"base_color": def.claw_color, "belly_color": def.claw_color, "dark_color": def.claw_color.darkened(0.5),
		"scale_strength": 0.15, "scales_around": 2.0, "scales_along": 12.0, "gloss": 1.0, "metal": 0.0,
	})
	membrane = Mat.shader("wing_membrane", {
		"membrane_color": def.membrane_color, "vein_color": def.dark_color,
	})
	eye_mat = Mat.glow(def.eye_color, 1.6)
	eye_mat.roughness = 0.1
	pupil_mat = Mat.std(Color(0.01, 0.01, 0.01), 0.15)
	tooth_mat = Mat.std(Color(0.93, 0.9, 0.8), 0.35)
	rig.skin_materials = [skin, spike_mat, horn_mat]
	rig.soil_materials = [skin, membrane]
	leather = Mat.std(def.leather_color, 0.62)
	leather_dark = Mat.std(def.leather_color.darkened(0.45), 0.7)
	brass = Mat.std(Color(0.72, 0.56, 0.24), 0.35, 0.9)


func _node(parent: Node3D, pos: Vector3, node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


## Tube from a flat list [x, y, z, rx, ry, ...]. s mirrors the x values.
func _loft(k: MeshKit, flat: Array, sub: int = 4, segs: int = 12, up: Vector3 = Vector3.UP, s: float = 1.0, offset: Vector3 = Vector3.ZERO) -> Array:
	var p := PackedVector3Array()
	var r := PackedVector2Array()
	for i in range(0, flat.size(), 5):
		p.append(Vector3(flat[i] * s, flat[i + 1], flat[i + 2]) + offset)
		r.append(Vector2(flat[i + 3], flat[i + 4]))
	var sm := MeshKit.smooth_path(p, r, sub)
	k.loft(sm[0], sm[1], segs, up)
	return sm


# ---------------------------------------------------------------- Torso and tail

func _body() -> void:
	var body := _node(rig, Vector3.ZERO, "Body")
	rig.body = body

	var k := MeshKit.new()
	k.color = Color(0, 1, 0)
	k.sway_from = 1.3
	k.sway_to = 4.9
	var sm := _loft(k, [
		0, 0.20, 4.7, 0.035, 0.035,
		0, 0.16, 4.0, 0.09, 0.09,
		0, 0.10, 3.2, 0.16, 0.16,
		0, 0.04, 2.4, 0.25, 0.25,
		0, 0.00, 1.6, 0.38, 0.38,
		0, 0.00, 0.9, 0.52, 0.52,
		0, 0.02, 0.2, 0.62, 0.62,
		0, 0.08, -0.5, 0.64, 0.66,
		0, 0.20, -1.05, 0.50, 0.52,
		0, 0.30, -1.4, 0.34, 0.36,
	], 6, SEGS)
	_body_sm = sm
	k.attach(body, skin)

	# Back spikes from the nape to the tip of the tail
	var ks := MeshKit.new()
	ks.sway_from = 1.3
	ks.sway_to = 4.9
	var z := -0.85
	var n := 0
	while z < 4.35:
		var along := clampf((z + 0.85) / 5.2, 0.0, 1.0)
		var size := def.spike_size * lerpf(0.34, 0.1, along) * (1.0 + 0.25 * sin(float(n) * 2.4))
		var top := _top_at(sm, z)
		# No back spikes grow where the saddle sits.
		if not (z > saddle_zone().x and z < saddle_zone().y):
			ks.spike(Vector3(0, top - 0.05, z), Vector3(0, top + size * 0.6, z + size * 0.3),
					Vector3(0, top + size, z + size * 0.95), Vector2(size * 0.15, size * 0.42), 6, Vector3.BACK)
		z += 0.16 + size * 0.95
		n += 1
	_tail_tip(ks)
	ks.attach(body, spike_mat)


## Height of the back line at z (from the smoothed torso path).
func _top_at(sm: Array, z: float) -> float:
	var p: PackedVector3Array = sm[0]
	var r: PackedVector2Array = sm[1]
	for i in p.size() - 1:
		if z <= p[i].z and z >= p[i + 1].z:
			var t := inverse_lerp(p[i].z, p[i + 1].z, z)
			return lerpf(p[i].y + r[i].y, p[i + 1].y + r[i + 1].y, t)
	return 0.2


func _tail_tip(k: MeshKit) -> void:
	match def.tail_tip:
		DragonDefinition.TailTip.SPIKE:
			# Arrow-shaped spiked tip with two barbs and one spike pointing up.
			_loft(k, [
				0, 0.20, 4.5, 0.05, 0.05,
				0, 0.20, 4.74, 0.44, 0.08,
				0, 0.20, 4.98, 0.38, 0.075,
				0, 0.205, 5.35, 0.19, 0.05,
				0, 0.21, 5.85, 0.012, 0.012,
			], 4, 12)
			for s: float in [1.0, -1.0]:
				k.spike(Vector3(0.3 * s, 0.2, 4.78), Vector3(0.6 * s, 0.2, 4.6), Vector3(0.78 * s, 0.2, 4.28),
						Vector2(0.06, 0.1), 6)
			k.spike(Vector3(0, 0.24, 4.82), Vector3(0, 0.55, 5.0), Vector3(0, 0.78, 5.34), Vector2(0.07, 0.16), 6, Vector3.BACK)
		DragonDefinition.TailTip.FIN:
			# Vertical tail fin
			_loft(k, [
				0, 0.20, 4.45, 0.04, 0.04,
				0, 0.22, 4.8, 0.03, 0.28,
				0, 0.24, 5.1, 0.026, 0.34,
				0, 0.22, 5.5, 0.02, 0.2,
				0, 0.20, 5.85, 0.01, 0.02,
			], 4, 10)


# ---------------------------------------------------------------- Neck and head

func _neck_and_head() -> void:
	var n1 := _node(rig.body, Vector3(0, 0.24, -1.1), "Neck1")
	rig.neck1 = n1
	var k1 := MeshKit.new()
	k1.color = Color(0, 1, 0)
	_loft(k1, [
		0, -0.03, 0.22, 0.42, 0.44,
		0, 0.10, -0.3, 0.33, 0.35,
		0, 0.28, -0.8, 0.27, 0.29,
	], 5, SEGS)
	k1.attach(n1, skin)
	var s1 := MeshKit.new()
	var sz := def.spike_size
	s1.spike(Vector3(0, 0.38, -0.1), Vector3(0, 0.38 + 0.2 * sz, -0.02), Vector3(0, 0.38 + 0.34 * sz, 0.2), Vector2(0.05 * sz, 0.14 * sz), 6, Vector3.BACK)
	s1.spike(Vector3(0, 0.5, -0.5), Vector3(0, 0.5 + 0.18 * sz, -0.42), Vector3(0, 0.5 + 0.3 * sz, -0.22), Vector2(0.045 * sz, 0.13 * sz), 6, Vector3.BACK)
	s1.attach(n1, spike_mat)

	var n2 := _node(n1, Vector3(0, 0.28, -0.8), "Neck2")
	rig.neck2 = n2
	var k2 := MeshKit.new()
	k2.color = Color(0, 1, 0)
	_loft(k2, [
		0, -0.04, 0.16, 0.27, 0.29,
		0, 0.10, -0.4, 0.235, 0.25,
		0, 0.22, -0.85, 0.2, 0.21,
	], 5, SEGS)
	k2.attach(n2, skin)
	var s2 := MeshKit.new()
	s2.spike(Vector3(0, 0.33, -0.3), Vector3(0, 0.33 + 0.16 * sz, -0.22), Vector3(0, 0.33 + 0.27 * sz, -0.04), Vector2(0.04 * sz, 0.12 * sz), 6, Vector3.BACK)
	s2.attach(n2, spike_mat)

	var head := _node(n2, Vector3(0, 0.22, -0.85), "Head")
	rig.head = head
	_head(head)


func _head(head: Node3D) -> void:
	# Skull and snout
	var k := MeshKit.new()
	k.color = Color(0, 1, 0)
	_head_sm = _loft(k, [
		0, 0.00, 0.24, 0.17, 0.17,
		0, 0.03, 0.0, 0.25, 0.23,
		0, 0.04, -0.28, 0.27, 0.24,
		0, 0.00, -0.55, 0.21, 0.18,
		0, -0.03, -0.85, 0.165, 0.13,
		0, -0.04, -1.08, 0.14, 0.105,
		0, -0.05, -1.2, 0.06, 0.05,
	], 4, 16)
	k.color = Color(0, 0, 0)
	for s: float in [1.0, -1.0]:
		# Brow ridge above the eye
		_loft(k, [
			0.13, 0.15, -0.6, 0.04, 0.04,
			0.24, 0.22, -0.34, 0.07, 0.055,
			0.24, 0.17, -0.06, 0.045, 0.04,
		], 4, 8, Vector3.UP, s)
		# Nose bump
		k.sphere(Vector3(0.07 * s, 0.045, -1.1), Vector3(0.045, 0.035, 0.06), 5, 8)
	k.attach(head, skin)

	# Lower jaw (movable)
	var jaw := _node(head, Vector3(0, -0.1, -0.02), "Jaw")
	rig.jaw = jaw
	var kj := MeshKit.new()
	kj.color = Color(0, 1, 0)
	_jaw_sm = _loft(kj, [
		0, -0.02, 0.06, 0.18, 0.07,
		0, -0.06, -0.3, 0.2, 0.075,
		0, -0.06, -0.7, 0.14, 0.055,
		0, -0.045, -1.0, 0.1, 0.04,
		0, -0.03, -1.1, 0.04, 0.02,
	], 4, 12)
	kj.attach(jaw, skin)

	var ke := MeshKit.new()
	var kp := MeshKit.new()
	var kt := MeshKit.new()
	var kh := MeshKit.new()
	var ks := MeshKit.new()
	for s: float in [1.0, -1.0]:
		ke.sphere(Vector3(0.205 * s, 0.1, -0.34), Vector3(0.07, 0.07, 0.075), 6, 10)
		kp.sphere(Vector3(0.262 * s, 0.1, -0.35), Vector3(0.018, 0.055, 0.028), 5, 8)
		kp.sphere(Vector3(0.075 * s, 0.07, -1.13), Vector3(0.022, 0.015, 0.03), 4, 6)
		# Teeth in the upper jaw
		for i in 7:
			var t := float(i) / 6.0
			var zz := lerpf(-0.42, -1.1, t)
			var xx := lerpf(0.19, 0.1, t) * s
			var yy := lerpf(-0.15, -0.13, t)
			var tooth := 0.1 if i % 2 == 0 else 0.065
			kt.spike(Vector3(xx, yy + 0.03, zz), Vector3(xx, yy - tooth * 0.5, zz + 0.01), Vector3(xx * 0.97, yy - tooth, zz + 0.02), Vector2(0.022, 0.022), 5, Vector3.BACK)
		# Cheek spikes
		ks.spike(Vector3(0.22 * s, -0.02, -0.02), Vector3(0.33 * s, -0.02, 0.16), Vector3(0.4 * s, 0.02, 0.4), Vector2(0.05, 0.05), 6)
		ks.spike(Vector3(0.2 * s, -0.1, -0.05), Vector3(0.28 * s, -0.13, 0.1), Vector3(0.31 * s, -0.14, 0.27), Vector2(0.04, 0.04), 6)
		_horns(kh, s)
	ke.attach(head, eye_mat, false)
	kp.attach(head, pupil_mat, false)
	kt.attach(head, tooth_mat, false)
	ks.attach(head, spike_mat)
	kh.attach(head, horn_mat)

	# Teeth in the lower jaw
	var ktj := MeshKit.new()
	for s: float in [1.0, -1.0]:
		for i in 5:
			var t := float(i) / 4.0
			var zz := lerpf(-0.5, -1.02, t)
			var xx := lerpf(0.15, 0.075, t) * s
			ktj.spike(Vector3(xx, -0.02, zz), Vector3(xx, 0.03, zz), Vector3(xx, 0.075, zz - 0.01), Vector2(0.018, 0.018), 5, Vector3.BACK)
	ktj.attach(jaw, tooth_mat, false)


func _horns(k: MeshKit, s: float) -> void:
	match def.horn_type:
		DragonDefinition.HornType.CURVED:
			# Two horns per side, swept backwards
			_loft(k, [
				0.13, 0.17, -0.02, 0.085, 0.085,
				0.2, 0.36, 0.34, 0.07, 0.07,
				0.24, 0.46, 0.78, 0.045, 0.045,
				0.22, 0.42, 1.18, 0.012, 0.012,
			], 5, 10, Vector3.UP, s)
			_loft(k, [
				0.2, 0.06, 0.08, 0.055, 0.055,
				0.3, 0.14, 0.34, 0.042, 0.042,
				0.36, 0.2, 0.68, 0.012, 0.012,
			], 5, 8, Vector3.UP, s)
		DragonDefinition.HornType.ANTLERS:
			# Stag antlers: beam with several tines
			var beam: Array[Vector3] = [
				Vector3(0.12 * s, 0.18, -0.02), Vector3(0.24 * s, 0.5, 0.16), Vector3(0.4 * s, 0.84, 0.28),
				Vector3(0.52 * s, 1.16, 0.22), Vector3(0.56 * s, 1.44, 0.04),
			]
			var radii: Array[float] = [0.065, 0.055, 0.046, 0.036, 0.012]
			var p := PackedVector3Array()
			var r := PackedVector2Array()
			for i in beam.size():
				p.append(beam[i])
				r.append(Vector2(radii[i], radii[i]))
			var sm := MeshKit.smooth_path(p, r, 5)
			k.loft(sm[0], sm[1], 10, Vector3.BACK)
			# Brow tine pointing forward, middle tine, two crown tines
			_tine(k, beam[0].lerp(beam[1], 0.45), Vector3(0.1 * s, 0.26, -0.5), 0.04)
			_tine(k, beam[1].lerp(beam[2], 0.6), Vector3(0.16 * s, 0.34, -0.44), 0.036)
			_tine(k, beam[2].lerp(beam[3], 0.7), Vector3(0.22 * s, 0.3, 0.36), 0.03)
			_tine(k, beam[3].lerp(beam[4], 0.35), Vector3(-0.12 * s, 0.36, -0.3), 0.028)
			# Pedicle (thickening at the base)
			k.sphere(beam[0] + Vector3(0, 0.02, 0), Vector3(0.09, 0.05, 0.09), 5, 10)


## Antler tine: first grows sideways/forwards and then bends upwards.
func _tine(k: MeshKit, base: Vector3, v: Vector3, radius: float) -> void:
	var mid := base + Vector3(v.x * 0.62, v.y * 0.22, v.z * 0.62)
	var tip := base + v
	var sm := MeshKit.smooth_path(PackedVector3Array([base, mid, tip]),
			PackedVector2Array([Vector2(radius, radius), Vector2(radius * 0.75, radius * 0.75), Vector2(0.01, 0.01)]), 5)
	k.loft(sm[0], sm[1], 8, Vector3.BACK)


# ---------------------------------------------------------------- Wings

func _wing(i: int) -> void:
	var s := 1.0 if i == 0 else -1.0
	var span := def.wing_span
	var chord := def.wing_chord
	var br := def.wing_bone

	var shoulder_pos := Vector3(0.45 * s, 0.42, -0.55)
	var sh := _node(rig.body, shoulder_pos, "Shoulder%d" % i)
	rig.shoulders[i] = sh
	var elbow := Vector3(1.3 * span * s, 0.16, 0.38)
	var wrist := Vector3(2.5 * span * s, 0.06, -0.32)
	if i == 0:
		rig.shoulder_local = shoulder_pos
		rig.wrist_local = wrist

	# Arm bones: upper arm and forearm
	var kb := MeshKit.new()
	var mid_arm := elbow * 0.5 + Vector3(0, 0.06, 0)
	var sm := MeshKit.smooth_path(PackedVector3Array([Vector3.ZERO, mid_arm, elbow]),
			PackedVector2Array([Vector2(br * 3.2, br * 2.8), Vector2(br * 2.3, br * 2.0), Vector2(br * 1.5, br * 1.5)]), 4)
	kb.loft(sm[0], sm[1], 10)
	sm = MeshKit.smooth_path(PackedVector3Array([elbow, elbow.lerp(wrist, 0.5) + Vector3(0, 0.03, 0), wrist]),
			PackedVector2Array([Vector2(br * 1.5, br * 1.5), Vector2(br * 1.3, br * 1.3), Vector2(br * 1.2, br * 1.2)]), 4)
	kb.loft(sm[0], sm[1], 10)
	kb.sphere(elbow, Vector3.ONE * br * 1.8, 6, 10)
	kb.sphere(wrist, Vector3.ONE * br * 1.7, 6, 10)
	kb.attach(sh, limb)

	# Claws at the wrist: the dragon stands on them on the ground
	var kc := MeshKit.new()
	for c: float in [-1.0, 0.0, 1.0]:
		var cr := br * (1.25 if c == 0.0 else 1.0)
		kc.spike(wrist + Vector3(0.07 * c, 0.0, -0.03), wrist + Vector3(0.13 * c, -0.07, -0.44),
				wrist + Vector3(0.16 * c, -0.34, -0.7), Vector2(cr, cr), 7)
	kc.attach(sh, claw_mat)

	# Inner wing membrane between arm and body
	var bone := Color(0.0, 0.15, 0)
	var edge := Color(1.0, 0.75, 0)
	var rear := wrist + Vector3(0, -0.1175, 2.35 * chord)
	var root := Vector3(0, -0.14, 2.25)
	var mid := (rear + root) * 0.5 + Vector3(0, -0.04, -0.42 * chord)
	var km := MeshKit.new()
	km.ctri(Vector3.ZERO, wrist, elbow, bone, bone, bone)
	km.ctri(elbow, wrist, rear, bone, bone, edge)
	km.ctri(elbow, rear, mid, bone, edge, edge)
	km.ctri(elbow, mid, root, bone, edge, bone)
	km.ctri(elbow, root, Vector3.ZERO, bone, bone, bone)
	km.attach(sh, membrane)

	# Hand: four long fingers with wing membrane, foldable at the wrist
	var wn := _node(sh, wrist, "Wrist%d" % i)
	rig.wrists[i] = wn
	var angles := [8.0, 36.0, 64.0, 90.0]
	var lens := [3.8, 3.55, 2.95, 2.35]
	var tips: Array[Vector3] = []
	var kf := MeshKit.new()
	for f in 4:
		var a := deg_to_rad(angles[f])
		var fl: float = lens[f]
		var tip := Vector3(cos(a) * fl * span * s, -0.05 * fl, sin(a) * fl * chord)
		tips.append(tip)
		sm = MeshKit.smooth_path(PackedVector3Array([Vector3.ZERO, tip * 0.5 + Vector3(0, 0.07, 0), tip]),
				PackedVector2Array([Vector2(br, br), Vector2(br * 0.7, br * 0.7), Vector2(br * 0.2, br * 0.2)]), 5)
		kf.loft(sm[0], sm[1], 8)
	kf.attach(wn, limb)
	var kh := MeshKit.new()
	for f in 3:
		var m := (tips[f] + tips[f + 1]) * 0.5 * 0.83
		_fan(kh, tips[f], m, 0.1, 1.0)
		_fan(kh, m, tips[f + 1], 1.0, 0.1)
	kh.attach(wn, membrane)


## Wing membrane fan from the wrist (origin) between the points a and b.
func _fan(k: MeshKit, a: Vector3, b: Vector3, bright_a: float, bright_b: float) -> void:
	var n := 5
	for j in n:
		var t0 := float(j) / n
		var t1 := float(j + 1) / n
		var c0a := Color(t0 * t0, lerpf(0.15, bright_a, t0), 0)
		var c0b := Color(t0 * t0, lerpf(0.15, bright_b, t0), 0)
		var c1a := Color(t1 * t1, lerpf(0.15, bright_a, t1), 0)
		var c1b := Color(t1 * t1, lerpf(0.15, bright_b, t1), 0)
		k.ctri(a * t0, a * t1, b * t1, c0a, c1a, c1b)
		if j > 0:
			k.ctri(a * t0, b * t1, b * t0, c0a, c1b, c0b)


# ---------------------------------------------------------------- Hind legs

func _leg(i: int) -> void:
	var s := 1.0 if i == 0 else -1.0
	var hip_pos := Vector3(0.36 * s, -0.2, 1.0)
	var hip := _node(rig.body, hip_pos, "Hip%d" % i)
	rig.hips[i] = hip
	rig.hip_local = Vector3(0.36, -0.2, 1.0)
	rig.leg_length = 1.36

	var k := MeshKit.new()
	var f := Vector3.FORWARD
	_loft(k, [
		0.0, 0.05, 0.02, 0.2, 0.3,
		0.08, -0.3, -0.18, 0.17, 0.25,
		0.1, -0.62, -0.26, 0.11, 0.13,
	], 4, 12, f, s)
	_loft(k, [
		0.1, -0.62, -0.26, 0.11, 0.13,
		0.1, -0.9, -0.02, 0.085, 0.1,
		0.1, -1.16, 0.1, 0.07, 0.075,
	], 4, 10, f, s)
	_loft(k, [
		0.1, -1.16, 0.1, 0.07, 0.075,
		0.1, -1.27, -0.04, 0.085, 0.06,
		0.1, -1.31, -0.26, 0.1, 0.045,
	], 4, 10, f, s)
	k.attach(hip, limb)

	var kc := MeshKit.new()
	for c: float in [-1.0, 0.0, 1.0]:
		var x := 0.1 * s + c * 0.08
		kc.spike(Vector3(x, -1.3, -0.24), Vector3(x + c * 0.03, -1.27, -0.46), Vector3(x + c * 0.05, -1.36, -0.62),
				Vector2(0.045, 0.045), 6)
	kc.spike(Vector3(0.1 * s, -1.2, 0.12), Vector3(0.1 * s, -1.22, 0.3), Vector3(0.1 * s, -1.36, 0.4), Vector2(0.04, 0.04), 6)
	kc.attach(hip, claw_mat)


# ---------------------------------------------------------------- Saddle and bridle

## Area on the back (z from, z to) that the saddle covers. Empty without a saddle.
func saddle_zone() -> Vector2:
	match def.saddle_style:
		DragonDefinition.SaddleStyle.RACING:
			return Vector2(-0.62, 0.66)
		DragonDefinition.SaddleStyle.TRAIL:
			return Vector2(-0.66, 0.98)
	return Vector2.ZERO


## Cross-section of a smoothed path at z: [center height, sideways radius, vertical radius].
func _section(sm: Array, z: float) -> Array:
	var p: PackedVector3Array = sm[0]
	var r: PackedVector2Array = sm[1]
	for i in p.size() - 1:
		if z <= p[i].z and z >= p[i + 1].z:
			var t := inverse_lerp(p[i].z, p[i + 1].z, z)
			return [lerpf(p[i].y, p[i + 1].y, t), lerpf(r[i].x, r[i + 1].x, t), lerpf(r[i].y, r[i + 1].y, t)]
	var last := p.size() - 1
	return [p[last].y, r[last].x, r[last].y] if z < p[last].z else [p[0].y, r[0].x, r[0].y]


## Point on the body surface at z. a = angle from the top (0 = back, +PI/2 = right
## side, PI = belly); lift raises the point off the skin.
func _surf(sm: Array, z: float, a: float, lift: float) -> Vector3:
	var sec := _section(sm, z)
	return Vector3(sin(a) * (sec[1] + lift), sec[0] + cos(a) * (sec[2] + lift), z)


## Piece of leather that hugs the body: from z0 to z1 and angle a0 to a1.
func _wrap(k: MeshKit, sm: Array, z0: float, z1: float, a0: float, a1: float, lift: float, nz: int = 5, na: int = 8) -> void:
	for i in nz:
		var za := lerpf(z0, z1, float(i) / nz)
		var zb := lerpf(z0, z1, float(i + 1) / nz)
		for j in na:
			var aa := lerpf(a0, a1, float(j) / na)
			var ab := lerpf(a0, a1, float(j + 1) / na)
			var am := (aa + ab) * 0.5
			k.quad_out(_surf(sm, za, aa, lift), _surf(sm, zb, aa, lift), _surf(sm, zb, ab, lift), _surf(sm, za, ab, lift),
					Vector3(sin(am), cos(am), 0), 1.0, 0)
	# Edges: close the leather off towards the skin so that it gets thickness.
	var full := absf(a1 - a0) > TAU - 0.01
	for j in na:
		var aa := lerpf(a0, a1, float(j) / na)
		var ab := lerpf(a0, a1, float(j + 1) / na)
		for edge: Array in [[z0, Vector3.FORWARD], [z1, Vector3.BACK]]:
			var z: float = edge[0]
			k.quad_out(_surf(sm, z, aa, lift), _surf(sm, z, ab, lift), _surf(sm, z, ab, -0.03), _surf(sm, z, aa, -0.03), edge[1])
	if not full:
		for i in nz:
			var za := lerpf(z0, z1, float(i) / nz)
			var zb := lerpf(z0, z1, float(i + 1) / nz)
			for edge: Array in [[a0, -1.0], [a1, 1.0]]:
				var a: float = edge[0]
				var out := Vector3(cos(a), -sin(a), 0) * float(edge[1])
				k.quad_out(_surf(sm, za, a, lift), _surf(sm, zb, a, lift), _surf(sm, zb, a, -0.03), _surf(sm, za, a, -0.03), out)


## Narrow strap along the surface through points [z, angle].
func _strap(k: MeshKit, sm: Array, pts: Array, lift: float, radius: Vector2 = Vector2(0.024, 0.012)) -> void:
	var p := PackedVector3Array()
	var r := PackedVector2Array()
	for e: Array in pts:
		p.append(_surf(sm, e[0], e[1], lift))
		r.append(radius)
	var path := MeshKit.smooth_path(p, r, 3)
	k.loft(path[0], path[1], 6, Vector3.UP, true)


func _saddle() -> void:
	if def.saddle_style == DragonDefinition.SaddleStyle.NONE:
		return
	var node := _node(rig.body, Vector3.ZERO, "Saddle")
	var sm := _body_sm
	var seat := MeshKit.new()
	var trim := MeshKit.new()
	var metal := MeshKit.new()
	var trail := def.saddle_style == DragonDefinition.SaddleStyle.TRAIL
	# Dimensions per saddle type: trail saddle wider and longer
	var front := -0.5 if trail else -0.46
	var back := 0.56 if trail else 0.48
	var half := 0.66 if trail else 0.5
	var flap := 1.5 if trail else 1.34

	# Underlay: saddle blanket (trail saddle) or thin leather pad (racing saddle)
	if trail:
		var blanket := MeshKit.new()
		_wrap(blanket, sm, front - 0.1, back + 0.34, -1.22, 1.22, 0.022, 7, 12)
		# Felt blanket in natural gray - deliberately not colorful
		blanket.attach(node, Mat.std(Color(0.36, 0.32, 0.27), 0.95))
	else:
		_wrap(trim, sm, front - 0.06, back + 0.08, -0.82, 0.82, 0.02, 6, 10)

	# Seat and saddle flaps
	_wrap(seat, sm, front, back, -half, half, 0.075, 7, 10)
	# Where a rider sits: on top of the seat, in its middle.
	rig.seat = _surf(sm, (front + back) * 0.5, 0.0, 0.085)
	for s: float in [1.0, -1.0]:
		_wrap(seat, sm, front + 0.14, back - 0.2, half * s, flap * s, 0.048, 4, 6)
	# Pommel and cantle (the raised parts at the front and back)
	var top_f: Vector3 = _surf(sm, front + 0.05, 0.0, 0.07)
	var top_b: Vector3 = _surf(sm, back - 0.04, 0.0, 0.07)
	seat.sphere(top_f + Vector3(0, 0.05, 0), Vector3(0.2 if trail else 0.15, 0.11, 0.1), 6, 10)
	seat.sphere(top_b + Vector3(0, 0.07 if trail else 0.09, 0), Vector3(0.33 if trail else 0.25, 0.17 if trail else 0.15, 0.09), 6, 12)

	# Girths around the belly
	var girths := [-0.1, 0.3] if trail else [0.02]
	for gz: float in girths:
		_wrap(trim, sm, gz - 0.05, gz + 0.05, -PI, PI, 0.016, 1, 22)
		for s: float in [1.0, -1.0]:
			# Buckle on the side
			var bp: Vector3 = _surf(sm, gz, 1.7 * s, 0.03)
			metal.torus(bp, Basis(Vector3.BACK, PI * 0.5 + 0.15 * s), 0.045, Vector2(0.012, 0.012), 10, 5)

	if trail:
		# Saddle horn, blanket roll behind the seat and saddlebags
		seat.cylinder(top_f + Vector3(0, 0.1, 0), top_f + Vector3(0, 0.26, -0.03), 0.045, 0.035, 8)
		seat.sphere(top_f + Vector3(0, 0.28, -0.035), Vector3(0.07, 0.035, 0.07), 5, 8)
		var roll: Vector3 = _surf(sm, back + 0.2, 0.0, 0.13)
		trim.cylinder(roll + Vector3(-0.36, 0, 0), roll + Vector3(0.36, 0, 0), 0.115, 0.115, 12)
		for sx: float in [-0.2, 0.2]:
			seat.torus(roll + Vector3(sx, 0, 0), Basis(Vector3.BACK, PI * 0.5), 0.118, Vector2(0.022, 0.012), 14, 5)
		for s: float in [1.0, -1.0]:
			var bag: Vector3 = _surf(sm, back + 0.16, 1.05 * s, 0.1)
			seat.box(bag, Vector3(0.14, 0.26, 0.3), Basis(Vector3.BACK, -0.55 * s))
			trim.box(bag + Vector3(0.05 * s, 0.09, 0), Vector3(0.15, 0.1, 0.31), Basis(Vector3.BACK, -0.55 * s))
			metal.sphere(bag + Vector3(0.1 * s, 0.02, 0), Vector3.ONE * 0.022, 4, 6)
	else:
		# Stirrups on short straps
		for s: float in [1.0, -1.0]:
			var top: Vector3 = _surf(sm, 0.04, flap * s, 0.05)
			var low: Vector3 = top + Vector3(0.05 * s, -0.3, 0.0)
			trim.box((top + low) * 0.5, Vector3(0.02, top.distance_to(low), 0.05), Basis(Vector3.BACK, 0.16 * s))
			metal.torus(low + Vector3(0, -0.07, 0), Basis(Vector3.RIGHT, PI * 0.5), 0.075, Vector2(0.014, 0.014), 12, 5)
		# Rivets along the edge of the seat
		for i in 5:
			var z := lerpf(front + 0.1, back - 0.12, i / 4.0)
			for s: float in [1.0, -1.0]:
				metal.sphere(_surf(sm, z, (half - 0.05) * s, 0.082), Vector3.ONE * 0.016, 4, 6)

	seat.attach(node, leather)
	trim.attach(node, leather_dark)
	metal.attach(node, brass, false)


func _bridle() -> void:
	if not def.bridle:
		return
	var node := _node(rig.head, Vector3.ZERO, "Bridle")
	var k := MeshKit.new()
	var metal := MeshKit.new()
	var hs := _head_sm
	var nose_z := -0.74
	var crown_z := 0.13
	# Crownpiece behind the horns and noseband over the snout (top only, so that
	# the mouth can open; the chin strap sits on the lower jaw)
	_wrap(k, hs, crown_z - 0.028, crown_z + 0.028, -1.9, 1.9, 0.014, 1, 14)
	_wrap(k, hs, nose_z - 0.026, nose_z + 0.026, -1.75, 1.75, 0.012, 1, 12)
	for s: float in [1.0, -1.0]:
		# Cheek strap running along below the eye
		_strap(k, hs, [[crown_z, 1.8 * s], [-0.16, 1.72 * s], [-0.45, 1.68 * s], [nose_z, 1.66 * s]], 0.016)
		# Browband in front of the horns
		_strap(k, hs, [[crown_z, 1.25 * s], [-0.1, 0.8 * s], [-0.16, 0.0]], 0.014, Vector2(0.02, 0.011))
		# Ring at the end of the noseband
		var ring: Vector3 = _surf(hs, nose_z, 1.72 * s, 0.03)
		metal.torus(ring, Basis(Vector3.BACK, PI * 0.5), 0.034, Vector2(0.009, 0.009), 10, 5)
	# Short reins: from the rings backwards and joined at the nape
	var rein := PackedVector3Array()
	var rr := PackedVector2Array()
	var right: Array[Vector3] = [
		_surf(hs, nose_z, 1.72, 0.035), Vector3(0.275, -0.06, -0.42), Vector3(0.27, -0.01, -0.08),
		Vector3(0.2, 0.1, 0.24), Vector3(0.1, 0.235, 0.42),
	]
	for p in right:
		rein.append(p)
	rein.append(Vector3(0, 0.26, 0.47))
	for i in range(right.size() - 1, -1, -1):
		rein.append(Vector3(-right[i].x, right[i].y, right[i].z))
	for i in rein.size():
		rr.append(Vector2(0.011, 0.011))
	var path := MeshKit.smooth_path(rein, rr, 4)
	k.loft(path[0], path[1], 6, Vector3.UP, true)
	k.attach(node, leather_dark)
	metal.attach(node, brass, false)
	# Chin strap on the movable lower jaw
	var chin := _node(rig.jaw, Vector3.ZERO, "ChinStrap")
	var kc := MeshKit.new()
	_wrap(kc, _jaw_sm, nose_z + 0.02 - 0.026, nose_z + 0.02 + 0.026, PI - 1.45, PI + 1.45, 0.012, 1, 10)
	kc.attach(chin, leather_dark)
