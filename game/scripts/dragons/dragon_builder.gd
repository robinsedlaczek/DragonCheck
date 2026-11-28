class_name DragonBuilder
extends RefCounted
## Erzeugt das Drachenmodell aus einer DragonDefinition.
##
## Koordinaten des Modells: Blickrichtung -Z, oben +Y, rechts +X. Massstab: Meter.
## Alle Drachen sind Wyvern: zwei Hinterbeine, die Fluegel sind die Vorderbeine und
## tragen am Handgelenk Krallen, auf denen der Drache am Boden steht.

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


func _node(parent: Node3D, pos: Vector3, node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


## Schlauch aus einer flachen Liste [x, y, z, rx, ry, ...]. s spiegelt die x-Werte.
func _loft(k: MeshKit, flat: Array, sub: int = 4, segs: int = 12, up: Vector3 = Vector3.UP, s: float = 1.0, offset: Vector3 = Vector3.ZERO) -> Array:
	var p := PackedVector3Array()
	var r := PackedVector2Array()
	for i in range(0, flat.size(), 5):
		p.append(Vector3(flat[i] * s, flat[i + 1], flat[i + 2]) + offset)
		r.append(Vector2(flat[i + 3], flat[i + 4]))
	var sm := MeshKit.smooth_path(p, r, sub)
	k.loft(sm[0], sm[1], segs, up)
	return sm


# ---------------------------------------------------------------- Rumpf und Schwanz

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
	k.attach(body, skin)

	# Rueckenzacken vom Nacken bis zur Schwanzspitze
	var ks := MeshKit.new()
	ks.sway_from = 1.3
	ks.sway_to = 4.9
	var z := -0.85
	var n := 0
	while z < 4.35:
		var along := clampf((z + 0.85) / 5.2, 0.0, 1.0)
		var size := def.spike_size * lerpf(0.34, 0.1, along) * (1.0 + 0.25 * sin(float(n) * 2.4))
		var top := _top_at(sm, z)
		ks.spike(Vector3(0, top - 0.05, z), Vector3(0, top + size * 0.6, z + size * 0.3),
				Vector3(0, top + size, z + size * 0.95), Vector2(size * 0.15, size * 0.42), 6, Vector3.BACK)
		z += 0.16 + size * 0.95
		n += 1
	_tail_tip(ks)
	ks.attach(body, spike_mat)


## Hoehe der Rueckenlinie bei z (aus dem geglaetteten Rumpfpfad).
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
			# Pfeilfoermige Stachelspitze mit zwei Widerhaken und einem Zacken nach oben.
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
			# Senkrechte Schwanzflosse
			_loft(k, [
				0, 0.20, 4.45, 0.04, 0.04,
				0, 0.22, 4.8, 0.03, 0.28,
				0, 0.24, 5.1, 0.026, 0.34,
				0, 0.22, 5.5, 0.02, 0.2,
				0, 0.20, 5.85, 0.01, 0.02,
			], 4, 10)


# ---------------------------------------------------------------- Hals und Kopf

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
	# Schaedel und Schnauze
	var k := MeshKit.new()
	k.color = Color(0, 1, 0)
	_loft(k, [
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
		# Brauenwulst ueber dem Auge
		_loft(k, [
			0.13, 0.15, -0.6, 0.04, 0.04,
			0.24, 0.22, -0.34, 0.07, 0.055,
			0.24, 0.17, -0.06, 0.045, 0.04,
		], 4, 8, Vector3.UP, s)
		# Nasenhoecker
		k.sphere(Vector3(0.07 * s, 0.045, -1.1), Vector3(0.045, 0.035, 0.06), 5, 8)
	k.attach(head, skin)

	# Unterkiefer (beweglich)
	var jaw := _node(head, Vector3(0, -0.1, -0.02), "Jaw")
	rig.jaw = jaw
	var kj := MeshKit.new()
	kj.color = Color(0, 1, 0)
	_loft(kj, [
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
		# Zaehne im Oberkiefer
		for i in 7:
			var t := float(i) / 6.0
			var zz := lerpf(-0.42, -1.1, t)
			var xx := lerpf(0.19, 0.1, t) * s
			var yy := lerpf(-0.15, -0.13, t)
			var tooth := 0.1 if i % 2 == 0 else 0.065
			kt.spike(Vector3(xx, yy + 0.03, zz), Vector3(xx, yy - tooth * 0.5, zz + 0.01), Vector3(xx * 0.97, yy - tooth, zz + 0.02), Vector2(0.022, 0.022), 5, Vector3.BACK)
		# Wangenstacheln
		ks.spike(Vector3(0.22 * s, -0.02, -0.02), Vector3(0.33 * s, -0.02, 0.16), Vector3(0.4 * s, 0.02, 0.4), Vector2(0.05, 0.05), 6)
		ks.spike(Vector3(0.2 * s, -0.1, -0.05), Vector3(0.28 * s, -0.13, 0.1), Vector3(0.31 * s, -0.14, 0.27), Vector2(0.04, 0.04), 6)
		_horns(kh, s)
	ke.attach(head, eye_mat, false)
	kp.attach(head, pupil_mat, false)
	kt.attach(head, tooth_mat, false)
	ks.attach(head, spike_mat)
	kh.attach(head, horn_mat)

	# Zaehne im Unterkiefer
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
			# Zwei nach hinten geschwungene Hoerner je Seite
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
			# Hirschgeweih: Stange mit mehreren Sprossen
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
			# Augsprosse nach vorn, Mittelsprosse, zwei Kronensprossen
			_tine(k, beam[0].lerp(beam[1], 0.45), Vector3(0.1 * s, 0.26, -0.5), 0.04)
			_tine(k, beam[1].lerp(beam[2], 0.6), Vector3(0.16 * s, 0.34, -0.44), 0.036)
			_tine(k, beam[2].lerp(beam[3], 0.7), Vector3(0.22 * s, 0.3, 0.36), 0.03)
			_tine(k, beam[3].lerp(beam[4], 0.35), Vector3(-0.12 * s, 0.36, -0.3), 0.028)
			# Rosenstock (Verdickung am Ansatz)
			k.sphere(beam[0] + Vector3(0, 0.02, 0), Vector3(0.09, 0.05, 0.09), 5, 10)


## Geweihsprosse: waechst erst seitlich/vorwaerts und biegt dann nach oben.
func _tine(k: MeshKit, base: Vector3, v: Vector3, radius: float) -> void:
	var mid := base + Vector3(v.x * 0.62, v.y * 0.22, v.z * 0.62)
	var tip := base + v
	var sm := MeshKit.smooth_path(PackedVector3Array([base, mid, tip]),
			PackedVector2Array([Vector2(radius, radius), Vector2(radius * 0.75, radius * 0.75), Vector2(0.01, 0.01)]), 5)
	k.loft(sm[0], sm[1], 8, Vector3.BACK)


# ---------------------------------------------------------------- Fluegel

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

	# Armknochen: Oberarm und Unterarm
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

	# Krallen am Handgelenk: darauf steht der Drache am Boden
	var kc := MeshKit.new()
	for c: float in [-1.0, 0.0, 1.0]:
		var cr := br * (1.25 if c == 0.0 else 1.0)
		kc.spike(wrist + Vector3(0.07 * c, 0.0, -0.03), wrist + Vector3(0.13 * c, -0.07, -0.44),
				wrist + Vector3(0.16 * c, -0.34, -0.7), Vector2(cr, cr), 7)
	kc.attach(sh, claw_mat)

	# Innere Flughaut zwischen Arm und Koerper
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

	# Hand: vier lange Finger mit Flughaut, klappbar am Handgelenk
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


## Flughaut-Faecher vom Handgelenk (Ursprung) zwischen den Punkten a und b.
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


# ---------------------------------------------------------------- Hinterbeine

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
