class_name RiderVisual
extends Node3D
## A figure (rider or king) as a jointed puppet built from simple shapes, with a few poses:
## standing and talking, walking, riding, cheering, comforting and saluting.
##
## Model coordinates: facing -Z, up +Y, feet at y = 0. Index 0 = right side, 1 = left side.
## All measures are fractions of the body height.

enum Pose { STAND, TALK, WALK, RIDE, CHEER, COMFORT, SALUTE }

## A complete body pose: angles of all joints in radians.
class Frame:
	## Forward lean and turn of the upper body.
	var lean := 0.0
	var twist := 0.0
	## Head: x = nod (positive = down), y = turn (positive = to the figure's left).
	var head := Vector2.ZERO
	## Arms: x = swing forwards, z = lift out to the side. Elbows: bend.
	var arm: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var elbow: Array[float] = [0.0, 0.0]
	## Legs: x = swing forwards, z = spread. Knees: bend.
	var leg: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var knee: Array[float] = [0.0, 0.0]
	## Cloak: swing backwards. Thing in the hand: tilt forwards (PI = held upside down, raised).
	var cape := 0.0
	var prop := 0.0
	## Bobbing of the hips as a fraction of the body height.
	var bob := 0.0

	func mix(other: Frame, t: float) -> Frame:
		if t <= 0.001:
			return self
		if t >= 0.999:
			return other
		var f := Frame.new()
		f.lean = lerpf(lean, other.lean, t)
		f.twist = lerpf(twist, other.twist, t)
		f.head = head.lerp(other.head, t)
		for i in 2:
			f.arm[i] = arm[i].lerp(other.arm[i], t)
			f.elbow[i] = lerpf(elbow[i], other.elbow[i], t)
			f.leg[i] = leg[i].lerp(other.leg[i], t)
			f.knee[i] = lerpf(knee[i], other.knee[i], t)
		f.cape = lerpf(cape, other.cape, t)
		f.prop = lerpf(prop, other.prop, t)
		f.bob = lerpf(bob, other.bob, t)
		return f


var def: RiderDefinition
var pose: Pose = Pose.STAND
## Advanced by the owner to match the distance walked.
var walk_phase := 0.0
## 0 = on the ground, 1 = in the air during a jump (legs tucked).
var jump := 0.0
## Where the figure looks while talking or comforting (-1..1, positive = to its left).
var look := 0.0

# Joints
var pelvis: Node3D
var torso: Node3D
var head: Node3D
var shoulders: Array[Node3D] = [null, null]
var elbows: Array[Node3D] = [null, null]
var hands: Array[Node3D] = [null, null]
var hips: Array[Node3D] = [null, null]
var knees: Array[Node3D] = [null, null]
var cape: Node3D
var prop: Node3D

var _h := 1.55
var _t := 0.0
var _from: Frame
var _now: Frame
var _blend := 1.0
var _jump := 0.0


func setup(definition: RiderDefinition) -> void:
	def = definition
	_h = def.height
	name = "Rider_%s" % def.id
	_t = float(hash(String(def.id)) % 1000) * 0.013
	_build()
	Gfx.mark_moving(self)
	_now = _frame(pose)
	_from = _now
	_apply(_now)


## Height of the hips above the feet while standing.
func hip_height() -> float:
	return 0.52 * _h


## Height of the eyes above the feet while standing.
func eye_height() -> float:
	return (0.52 + 0.04 + 0.31 + 0.085) * _h


## Switches to another pose with a soft transition (or at once).
func set_pose(p: Pose, instantly: bool = false) -> void:
	if p == pose and not instantly:
		return
	pose = p
	_from = _now
	_blend = 1.0 if instantly else 0.0
	if instantly:
		_animate(0.0)


## Puts all meshes of the figure on the given render layers.
func set_layers(mask: int) -> void:
	_set_layers(self, mask)


func _set_layers(node: Node, mask: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = mask
	for child in node.get_children():
		_set_layers(child, mask)


func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_t += delta
	_blend = minf(_blend + delta / 0.35, 1.0)
	_jump = lerpf(_jump, jump, clampf(delta * 14.0, 0.0, 1.0))
	_now = _from.mix(_frame(pose), smoothstep(0.0, 1.0, _blend))
	_apply(_now)


func _apply(f: Frame) -> void:
	pelvis.position.y = (0.52 + f.bob) * _h
	torso.rotation = Vector3(-f.lean, f.twist, 0.0)
	head.rotation = Vector3(-f.head.x, f.head.y, 0.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		shoulders[i].rotation = Vector3(f.arm[i].x, 0.0, f.arm[i].z * s)
		elbows[i].rotation = Vector3(f.elbow[i], 0.0, 0.0)
		hips[i].rotation = Vector3(f.leg[i].x, 0.0, f.leg[i].z * s)
		knees[i].rotation = Vector3(-f.knee[i], 0.0, 0.0)
	cape.rotation = Vector3(-f.cape, 0.0, 0.0)
	if prop != null:
		# The staff or sword stays in the right hand and is tilted as a whole.
		prop.position = to_local(hands[0].global_position) if is_inside_tree() else hands[0].position
		prop.rotation = Vector3(-f.prop, 0.0, 0.0)


# ---------------------------------------------------------------- Poses

func _frame(p: Pose) -> Frame:
	match p:
		Pose.TALK:
			return _frame_talk()
		Pose.WALK:
			return _frame_walk()
		Pose.RIDE:
			return _frame_ride()
		Pose.CHEER:
			return _frame_cheer()
		Pose.COMFORT:
			return _frame_comfort()
		Pose.SALUTE:
			return _frame_salute()
	return _frame_stand()


func _carries() -> bool:
	return def.prop != RiderDefinition.Prop.NONE


func _frame_stand() -> Frame:
	var f := Frame.new()
	var breathe := sin(_t * 1.4)
	f.lean = 0.02 + breathe * 0.008
	f.head = Vector2(sin(_t * 0.5) * 0.04, sin(_t * 0.31) * 0.12)
	for i in 2:
		f.arm[i] = Vector3(0.05, 0.0, 0.1 + breathe * 0.01)
		f.elbow[i] = 0.15
	if def.prop == RiderDefinition.Prop.SWORD:
		# Both hands on the pommel of the sword that stands in front of the feet.
		for i in 2:
			f.arm[i] = Vector3(0.62, 0.0, -0.3)
			f.elbow[i] = 0.5
	elif def.prop == RiderDefinition.Prop.STAFF:
		f.arm[0] = Vector3(0.45, 0.0, 0.18)
		f.elbow[0] = 0.95
	return f


## Busy talking: the hands gesture in turn, the head nods and turns to the other one.
func _frame_talk() -> Frame:
	var f := _frame_stand()
	var wave := sin(_t * 0.45)
	var busy := sin(_t * 3.1)
	f.twist = look * 0.25 + sin(_t * 0.6) * 0.05
	f.head = Vector2(sin(_t * 2.7) * 0.07, look * 0.45 + sin(_t * 0.8) * 0.12)
	# The free hand (the left one if the right one carries something) does most of the talking.
	var talker := 1 if _carries() or wave > 0.0 else 0
	var amount := smoothstep(0.0, 0.5, absf(wave)) if not _carries() else 0.6 + 0.4 * absf(wave)
	f.arm[talker] = f.arm[talker].lerp(Vector3(0.55 + busy * 0.14, 0.0, 0.22 + sin(_t * 2.2) * 0.1), amount)
	f.elbow[talker] = lerpf(f.elbow[talker], 1.35 + sin(_t * 4.3) * 0.3, amount)
	f.lean += sin(_t * 0.9) * 0.02
	return f


func _frame_walk() -> Frame:
	var f := Frame.new()
	var s := sin(walk_phase)
	f.lean = 0.07
	f.bob = absf(cos(walk_phase)) * 0.012 - 0.006
	f.head = Vector2(0.03, 0.0)
	f.leg[0] = Vector3(s * 0.55, 0.0, 0.02)
	f.leg[1] = Vector3(-s * 0.55, 0.0, 0.02)
	f.knee[0] = 0.75 * maxf(0.0, cos(walk_phase))
	f.knee[1] = 0.75 * maxf(0.0, -cos(walk_phase))
	f.arm[0] = Vector3(-s * 0.4, 0.0, 0.08)
	f.arm[1] = Vector3(s * 0.4, 0.0, 0.08)
	f.elbow[0] = 0.3
	f.elbow[1] = 0.3
	f.cape = 0.25 + sin(walk_phase * 2.0) * 0.05
	if _carries():
		f.arm[0] = Vector3(0.45, 0.0, 0.15)
		f.elbow[0] = 0.95
	return f


## Sitting astride the dragon, hands forward at the reins, cloak streaming behind.
func _frame_ride() -> Frame:
	var f := Frame.new()
	f.lean = 0.26 + sin(_t * 2.2) * 0.02
	f.head = Vector2(-0.18, look * 0.3)
	for i in 2:
		# Astride the broad back of the dragon: thighs forward and spread wide.
		f.leg[i] = Vector3(0.95, 0.0, 1.0)
		f.knee[i] = 1.05
		f.arm[i] = Vector3(0.95, 0.0, 0.06)
		f.elbow[i] = 0.45
	f.cape = 1.15 + sin(_t * 9.0) * 0.1
	if _carries():
		# The staff is carried like a lance.
		f.arm[0] = Vector3(0.7, 0.0, 0.45)
		f.elbow[0] = 0.8
		f.prop = 1.0
	return f


## Arms thrown up; in the air the legs are tucked.
func _frame_cheer() -> Frame:
	var f := Frame.new()
	var shake := sin(_t * 9.0)
	f.lean = -0.06
	f.head = Vector2(-0.3, sin(_t * 3.0) * 0.2)
	for i in 2:
		f.arm[i] = Vector3(2.75 + shake * 0.12 * (1.0 if i == 0 else -1.0), 0.0, 0.4)
		f.elbow[i] = 0.2 + absf(shake) * 0.25
		f.leg[i] = Vector3(_jump * 0.45, 0.0, 0.06 + _jump * 0.12)
		f.knee[i] = _jump * 1.0
	f.cape = 0.2 + _jump * 0.7
	if def.prop == RiderDefinition.Prop.SWORD:
		f.prop = PI
	return f


## One hand strokes the dragon standing in front of her on the left, the head is bowed to it.
func _frame_comfort() -> Frame:
	var f := Frame.new()
	var stroke := sin(_t * 2.2)
	f.lean = 0.2
	f.twist = 0.35
	f.head = Vector2(0.28, 0.3 + sin(_t * 0.7) * 0.06)
	f.arm[1] = Vector3(1.2 + stroke * 0.16, 0.0, 0.3)
	f.elbow[1] = 0.3 + (stroke + 1.0) * 0.12
	f.arm[0] = Vector3(0.1, 0.0, 0.12)
	f.elbow[0] = 0.25
	if _carries():
		f.arm[0] = Vector3(0.45, 0.0, 0.18)
		f.elbow[0] = 0.95
	return f


## The king's greeting: the sword raised high, a nod.
func _frame_salute() -> Frame:
	var f := Frame.new()
	f.head = Vector2(sin(_t * 2.0) * 0.08 - 0.05, look * 0.4)
	f.twist = look * 0.2
	f.arm[0] = Vector3(2.5 + sin(_t * 2.6) * 0.1, 0.0, 0.3)
	f.elbow[0] = 0.25
	f.arm[1] = Vector3(0.15, 0.0, 0.45)
	f.elbow[1] = 1.5
	f.prop = PI
	return f


# ---------------------------------------------------------------- Model

func _joint(parent: Node3D, pos: Vector3, joint_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = joint_name
	n.position = pos
	parent.add_child(n)
	return n


func _build() -> void:
	var h := _h
	var skin := Mat.std(def.skin, 0.7)
	var cloth := Mat.std(def.outfit, 0.75, 0.55 if def.armor else 0.0)
	var gold := Mat.std(def.trim, 0.35, 0.9)
	var leg_mat := Mat.std(def.trousers, 0.8)
	var boot := Mat.std(def.boots, 0.6, 0.3 if def.circlet else 0.0)
	var hair := Mat.std(def.hair_color, 0.65)
	var dark := Mat.std(Color(0.06, 0.05, 0.06), 0.4)

	pelvis = _joint(self, Vector3(0, 0.52 * h, 0), "Pelvis")
	var k := MeshKit.new()
	k.sphere(Vector3(0, 0.0, 0), Vector3(0.088, 0.06, 0.066) * h, 6, 12)
	k.attach(pelvis, leg_mat)
	# Short flared skirt of the tunic
	k = MeshKit.new()
	k.cylinder(Vector3(0, 0.07 * h, 0), Vector3(0, -0.09 * h, 0), 0.09 * h, 0.125 * h, 14, false)
	k.attach(pelvis, cloth)

	torso = _joint(pelvis, Vector3(0, 0.04 * h, 0), "Torso")
	k = MeshKit.new()
	k.loft(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.17 * h, 0), Vector3(0, 0.27 * h, 0)]),
		PackedVector2Array([Vector2(0.082, 0.058) * h, Vector2(0.1, 0.066) * h, Vector2(0.088, 0.056) * h]), 14, Vector3.BACK, true)
	k.attach(torso, cloth)
	k = MeshKit.new()
	k.cylinder(Vector3(0, 0.26 * h, 0), Vector3(0, 0.315 * h, 0), 0.028 * h, 0.026 * h, 8)
	k.attach(torso, skin)
	# Belt and a golden band down the front
	k = MeshKit.new()
	k.torus(Vector3(0, 0.02 * h, 0), Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.7)), 0.085 * h, Vector2(0.012, 0.012) * h, 18, 5)
	k.box(Vector3(0, 0.14 * h, -0.064 * h), Vector3(0.022, 0.2, 0.008) * h)
	if def.armor:
		# Lion shield on the chest and shoulder pieces
		k.cylinder(Vector3(0, 0.17 * h, -0.062 * h), Vector3(0, 0.17 * h, -0.074 * h), 0.045 * h, 0.04 * h, 10)
		for s: float in [1.0, -1.0]:
			k.sphere(Vector3(0.115 * s * h, 0.265 * h, 0), Vector3(0.05, 0.036, 0.05) * h, 6, 10)
	k.attach(torso, gold)
	if def.armor:
		k = MeshKit.new()
		k.torus(Vector3(0, 0.275 * h, 0.005 * h), Basis.IDENTITY, 0.085 * h, Vector2(0.04, 0.03) * h, 16, 6)
		var fur := k.attach(torso, Mat.std(Color(0.55, 0.48, 0.4), 0.95))
		fur.name = "FurCollar"
	if def.pendant.a > 0.0:
		k = MeshKit.new()
		k.sphere(Vector3(0, 0.215 * h, -0.064 * h), Vector3(0.014, 0.018, 0.01) * h, 5, 8)
		var gem := k.attach(torso, Mat.glow(def.pendant, 1.6))
		gem.name = "Pendant"
	if def.bow:
		_bow()

	_head(skin, hair, gold, dark)

	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		shoulders[i] = _joint(torso, Vector3(0.108 * s * h, 0.255 * h, 0), "Shoulder%d" % i)
		k = MeshKit.new()
		k.cylinder(Vector3.ZERO, Vector3(0, -0.17 * h, 0), 0.03 * h, 0.026 * h, 8)
		k.attach(shoulders[i], cloth)
		elbows[i] = _joint(shoulders[i], Vector3(0, -0.17 * h, 0), "Elbow%d" % i)
		k = MeshKit.new()
		# The robe has wide sleeves; armor and dress have narrow ones.
		var cuff := 0.046 if def.prop == RiderDefinition.Prop.STAFF else 0.025
		k.cylinder(Vector3.ZERO, Vector3(0, -0.15 * h, 0), 0.026 * h, cuff * h, 8)
		k.attach(elbows[i], cloth)
		k = MeshKit.new()
		k.sphere(Vector3(0, -0.165 * h, 0), Vector3(0.022, 0.026, 0.022) * h, 5, 8)
		k.attach(elbows[i], skin)
		hands[i] = _joint(elbows[i], Vector3(0, -0.17 * h, 0), "Hand%d" % i)

		hips[i] = _joint(pelvis, Vector3(0.05 * s * h, -0.01 * h, 0), "Hip%d" % i)
		k = MeshKit.new()
		k.cylinder(Vector3.ZERO, Vector3(0, -0.24 * h, 0), 0.046 * h, 0.037 * h, 8)
		k.attach(hips[i], leg_mat)
		knees[i] = _joint(hips[i], Vector3(0, -0.24 * h, 0), "Knee%d" % i)
		k = MeshKit.new()
		k.cylinder(Vector3.ZERO, Vector3(0, -0.24 * h, 0), 0.037 * h, 0.029 * h, 8)
		k.sphere(Vector3(0, -0.253 * h, -0.028 * h), Vector3(0.031, 0.022, 0.06) * h, 5, 8)
		k.attach(knees[i], boot)

	# Cloak hanging from the shoulders
	cape = _joint(torso, Vector3(0, 0.265 * h, 0.058 * h), "Cape")
	k = MeshKit.new()
	var length := 0.6 if def.bow else 0.52
	k.loft(PackedVector3Array([Vector3.ZERO, Vector3(0, -length * 0.5 * h, 0.03 * h), Vector3(0, -length * h, 0.05 * h)]),
		PackedVector2Array([Vector2(0.1, 0.01) * h, Vector2(0.135, 0.01) * h, Vector2(0.16, 0.008) * h]), 12, Vector3.BACK, true)
	k.attach(cape, Mat.std(def.cloak, 0.8))

	match def.prop:
		RiderDefinition.Prop.STAFF:
			_staff(gold)
		RiderDefinition.Prop.SWORD:
			_sword(gold)


func _head(skin: Material, hair: Material, gold: Material, dark: Material) -> void:
	var h := _h
	head = _joint(torso, Vector3(0, 0.31 * h, 0), "Head")
	# A slightly larger head makes the figures easier to recognize from a distance.
	head.scale = Vector3.ONE * 1.12
	var k := MeshKit.new()
	k.sphere(Vector3(0, 0.075 * h, 0), Vector3(0.062, 0.075, 0.068) * h, 8, 14)
	k.sphere(Vector3(0, 0.068 * h, -0.066 * h), Vector3(0.01, 0.014, 0.012) * h, 4, 6)
	if def.elf_ears:
		for s: float in [1.0, -1.0]:
			k.spike(Vector3(0.056 * s * h, 0.07 * h, 0.005 * h), Vector3(0.08 * s * h, 0.1 * h, 0.012 * h),
				Vector3(0.1 * s * h, 0.135 * h, 0.022 * h), Vector2(0.016, 0.01) * h, 5)
	else:
		for s: float in [1.0, -1.0]:
			k.sphere(Vector3(0.061 * s * h, 0.075 * h, 0.004 * h), Vector3(0.008, 0.018, 0.012) * h, 4, 6)
	k.attach(head, skin)
	k = MeshKit.new()
	for s: float in [1.0, -1.0]:
		k.sphere(Vector3(0.024 * s * h, 0.086 * h, -0.058 * h), Vector3.ONE * 0.008 * h, 4, 6)
	if def.glasses:
		var facing := Basis(Vector3.RIGHT, PI * 0.5)
		for s: float in [1.0, -1.0]:
			k.torus(Vector3(0.026 * s * h, 0.086 * h, -0.067 * h), facing, 0.019 * h, Vector2(0.003, 0.003) * h, 12, 4)
			k.cylinder(Vector3(0.045 * s * h, 0.088 * h, -0.064 * h), Vector3(0.062 * s * h, 0.09 * h, -0.01 * h), 0.0025 * h, 0.0025 * h, 4)
		k.cylinder(Vector3(-0.008 * h, 0.088 * h, -0.068 * h), Vector3(0.008 * h, 0.088 * h, -0.068 * h), 0.0025 * h, 0.0025 * h, 4)
	var face := k.attach(head, dark, false)
	face.name = "Glasses" if def.glasses else "Eyes"

	k = MeshKit.new()
	match def.hair:
		RiderDefinition.Hair.SHORT_CURLY:
			# A cap of small curls
			var rng := RandomNumberGenerator.new()
			rng.seed = 21
			for i in 60:
				var a := rng.randf() * TAU
				var up := rng.randf_range(-0.45, 1.0)
				var r := sqrt(1.0 - up * up)
				var p := Vector3(cos(a) * r * 0.062, 0.078 + up * 0.07, sin(a) * r * 0.066 + 0.012) * h
				# The face stays free: no curls at the front below the hairline.
				if p.z < 0.012 * h and up < 0.55:
					continue
				k.sphere(p, Vector3.ONE * rng.randf_range(0.016, 0.022) * h, 4, 6)
		_:
			# Scalp, then long hair down the back and a strand in front of each shoulder
			k.sphere(Vector3(0, 0.088 * h, 0.012 * h), Vector3(0.067, 0.074, 0.07) * h, 7, 12)
			var wavy := def.hair == RiderDefinition.Hair.LONG_WAVY
			var pts := PackedVector3Array()
			var rr := PackedVector2Array()
			for i in 9:
				var t := float(i) / 8.0
				var wave := sin(t * 11.0) * 0.012 if wavy else 0.0
				pts.append(Vector3(wave, lerpf(0.1, -0.24, t), 0.05 + 0.045 * sin(t * PI * 0.6) + (cos(t * 9.0) * 0.006 if wavy else 0.0)) * h)
				var width := lerpf(0.058, 0.082, sin(t * PI * 0.8)) * (1.0 + (sin(t * 14.0) * 0.12 if wavy else 0.0))
				rr.append(Vector2(width, 0.024 if wavy else 0.018) * h * (1.0 - 0.45 * t * t))
			k.loft(pts, rr, 10, Vector3.BACK, true)
			for s: float in [1.0, -1.0]:
				var strand := PackedVector3Array()
				var sr := PackedVector2Array()
				for i in 6:
					var t := float(i) / 5.0
					var wave := sin(t * 9.0 + s) * 0.01 if wavy else 0.0
					strand.append(Vector3((0.058 + 0.012 * t) * s + wave, lerpf(0.1, -0.15, t), -0.012 - 0.03 * t) * h)
					sr.append(Vector2(0.016, 0.014) * h * (1.0 - 0.5 * t))
				k.loft(strand, sr, 6, Vector3.BACK, true)
	var hair_mesh := k.attach(head, hair)
	hair_mesh.name = "Hair"

	if def.beard:
		k = MeshKit.new()
		k.sphere(Vector3(0, 0.022 * h, -0.036 * h), Vector3(0.044, 0.028, 0.034) * h, 6, 10)
		var beard := k.attach(head, Mat.std(def.hair_color.darkened(0.3), 0.7))
		beard.name = "Beard"
	if def.circlet:
		k = MeshKit.new()
		var tilt := Basis(Vector3.RIGHT, -0.22)
		k.torus(Vector3(0, 0.112 * h, 0.004 * h), tilt, 0.068 * h, Vector2(0.006, 0.006) * h, 20, 4)
		k.spike(Vector3(0, 0.1 * h, -0.066 * h), Vector3(0, 0.115 * h, -0.07 * h), Vector3(0, 0.135 * h, -0.066 * h), Vector2(0.012, 0.006) * h, 4)
		var band := k.attach(head, gold)
		band.name = "Circlet"
	if def.crown:
		k = MeshKit.new()
		var r := 0.05 * h
		var y := 0.142 * h
		k.cylinder(Vector3(0, y, 0.008 * h), Vector3(0, y + 0.028 * h, 0.008 * h), r, r * 1.08, 14, false)
		for i in 7:
			var a := TAU * float(i) / 7.0
			var out := Vector3(sin(a), 0.0, cos(a))
			var base := out * r * 1.06 + Vector3(0, y + 0.024 * h, 0.008 * h)
			k.spike(base, base + Vector3(0, 0.018 * h, 0), base + out * 0.004 * h + Vector3(0, 0.04 * h, 0), Vector2(0.014, 0.007) * h, 4, out)
		var crown := k.attach(head, gold)
		crown.name = "Crown"


## Bow slung across the back and a quiver with arrows.
func _bow() -> void:
	var h := _h
	var k := MeshKit.new()
	var slant := Basis(Vector3.BACK, 0.5)
	var centre := Vector3(0.02, 0.14, 0.095) * h
	var arc := PackedVector3Array()
	var rr := PackedVector2Array()
	for i in 11:
		var a := lerpf(-1.25, 1.25, float(i) / 10.0)
		arc.append(centre + slant * (Vector3(0.0, sin(a) * 0.3, 0.1 - cos(a) * 0.1) * h))
		rr.append(Vector2(0.012, 0.009) * h * (1.0 - 0.6 * absf(a) / 1.25))
	k.loft(arc, rr, 6, Vector3.BACK, true)
	var bow := k.attach(torso, Mat.std(def.trim, 0.4, 0.8))
	bow.name = "Bow"
	k = MeshKit.new()
	k.cylinder(arc[0], arc[arc.size() - 1], 0.002 * h, 0.002 * h, 4)
	k.attach(torso, Mat.std(Color(0.9, 0.88, 0.8), 0.8), false)
	# Quiver over the right shoulder
	k = MeshKit.new()
	var bottom := Vector3(0.03, 0.02, 0.085) * h
	var top := Vector3(0.1, 0.3, 0.075) * h
	k.cylinder(bottom, top, 0.03 * h, 0.034 * h, 8)
	var quiver := k.attach(torso, Mat.std(Color(0.3, 0.2, 0.12), 0.7))
	quiver.name = "Quiver"
	k = MeshKit.new()
	var along := (top - bottom).normalized()
	for i in 5:
		var off := Vector3(cos(i * 1.3) * 0.014, 0.0, sin(i * 1.3) * 0.014) * h
		k.cylinder(top + off, top + off + along * (0.07 + 0.01 * i) * h, 0.0035 * h, 0.0035 * h, 4)
		k.sphere(top + off + along * (0.075 + 0.01 * i) * h, Vector3(0.008, 0.016, 0.008) * h, 3, 5)
	k.attach(torso, Mat.std(Color(0.85, 0.8, 0.65), 0.8))


## Staff with a twisted shaft and a glowing orb held by golden claws.
func _staff(gold: Material) -> void:
	var h := _h
	prop = _joint(self, Vector3.ZERO, "Staff")
	var k := MeshKit.new()
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	for i in 15:
		var t := float(i) / 14.0
		pts.append(Vector3(sin(t * 16.0) * 0.006, lerpf(-0.6, 0.44, t), cos(t * 16.0) * 0.006) * h)
		rr.append(Vector2(0.012, 0.012) * h)
	k.loft(pts, rr, 6, Vector3.BACK, true)
	for i in 3:
		var a := TAU * float(i) / 3.0
		var out := Vector3(sin(a), 0.0, cos(a))
		k.spike(Vector3(0, 0.44 * h, 0), out * 0.05 * h + Vector3(0, 0.48 * h, 0), out * 0.02 * h + Vector3(0, 0.56 * h, 0), Vector2(0.012, 0.008) * h, 4, out)
	k.attach(prop, gold)
	k = MeshKit.new()
	k.sphere(Vector3(0, 0.5 * h, 0), Vector3.ONE * 0.04 * h, 7, 10)
	var orb := k.attach(prop, Mat.glow(Color(0.65, 0.3, 1.0), 2.6), false)
	orb.name = "Orb"


## Large sword with glowing runes. The pommel lies in the hand, the blade points down.
func _sword(gold: Material) -> void:
	var h := _h
	prop = _joint(self, Vector3.ZERO, "Sword")
	var k := MeshKit.new()
	k.sphere(Vector3(0, 0.0, 0), Vector3.ONE * 0.02 * h, 5, 8)
	k.cylinder(Vector3(0, -0.01 * h, 0), Vector3(0, -0.1 * h, 0), 0.012 * h, 0.012 * h, 6)
	k.box(Vector3(0, -0.105 * h, 0), Vector3(0.17, 0.02, 0.03) * h)
	k.attach(prop, gold)
	k = MeshKit.new()
	k.box(Vector3(0, -0.31 * h, 0), Vector3(0.045, 0.4, 0.01) * h)
	k.spike(Vector3(0, -0.5 * h, 0), Vector3(0, -0.53 * h, 0), Vector3(0, -0.57 * h, 0), Vector2(0.024, 0.006) * h, 4, Vector3.BACK)
	var blade := k.attach(prop, Mat.std(Color(0.75, 0.78, 0.85), 0.25, 0.9))
	blade.name = "Blade"
	k = MeshKit.new()
	k.box(Vector3(0, -0.31 * h, 0), Vector3(0.012, 0.36, 0.014) * h)
	var runes := k.attach(prop, Mat.glow(Color(0.25, 0.5, 1.0), 2.4), false)
	runes.name = "Runes"
