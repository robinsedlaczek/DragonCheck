class_name MeadowMonster
extends Node3D
## Das Ungeheuer im See der Drachenwiese: eine Seeschlange mit langem Hals. Meist ist es
## abgetaucht. Ab und zu lugt es hervor oder taucht auf und schaut sich um. Trinkt oder
## schwimmt ein Drache, schnappt es manchmal nach ihm - immer daneben. Wehrt sich der Drache,
## drohen und schnappen beide ein paar Mal, ohne sich zu treffen. Dann taucht es wieder ab.

enum State { HIDDEN, LURK, RISE, LOOK, SNAP, FIGHT, SINK }

## Anzahl und Laenge der Halsglieder
const JOINTS := 8
const SEG := 0.85
## Halshaltung (Winkel je Gelenk in Grad): aufgerichtet in S-Form bzw. nach vorn gestreckt
const POSE_UP := [55.0, 20.0, 8.0, 0.0, -12.0, -22.0, -26.0, -20.0]
const POSE_LUNGE := [30.0, -8.0, -8.0, -6.0, -6.0, -6.0, -6.0, -4.0]
const POSE_BACK := [78.0, 16.0, 6.0, -4.0, -18.0, -28.0, -30.0, -22.0]
## So weit bleibt das Maul beim Zuschnappen vom Drachen entfernt (gemessen bis zu dessen Standort).
const KEEP_AWAY := 4.6
## So tief liegt das Ungeheuer abgetaucht unter dem Wasserspiegel.
const DEPTH := 7.5

var world: MeadowWorld
var state: State = State.HIDDEN
var target: MeadowDragon
## 0 = abgetaucht, 1 = Hals ragt aus dem Wasser
var rise := 0.0
## -1 = Hals zurueckgebogen (ausholen), 0 = aufgerichtet, 1 = gestreckt (zuschnappen)
var lunge := 0.0
## true, solange das Ungeheuer ausholt oder zuschnappt: der Drache weicht dann zurueck.
var threat := false
## Reichweite des gestreckten Halses vom Standort bis zur Maulspitze (waagerecht).
var reach := 8.0
## Zaehler fuer Tests und Protokoll
var surfaced := 0
var snaps := 0
var fights := 0
## Kleinster Abstand zwischen Maulspitze und dem Drachen (Kopf oder Rumpf), der je vorkam.
var closest_miss := 1e9

var _rng := RandomNumberGenerator.new()
var _body: Node3D
var _joints: Array[Node3D] = []
var _head: Node3D
var _jaw: Node3D
var _mouth: Node3D
var _ripples: Array[MeshInstance3D] = []
var _ripple_age: Array[float] = []
var _timer := 0.0
var _phase := 0
var _attack_wait := 0.0
var _will_fight := false
var _rounds := 0
var _yaw := 0.0
var _want_yaw := 0.0
var _want_rise := 0.0
var _want_lunge := 0.0
var _rise_speed := 0.6
var _lunge_speed := 2.0
var _jaw_open := 0.0
var _want_jaw := 0.0
var _drift := Vector3.ZERO
var _t := 0.0
var _forced := ""


func setup(meadow: MeadowWorld, seed_value: int) -> void:
	world = meadow
	if Game.opts.has("meadow-seed"):
		_rng.seed = int(Game.opts["meadow-seed"]) * 7 + 3
	else:
		_rng.seed = seed_value
	# Testhilfe: --monster=snap (nur schnappen) oder --monster=fight (schnappen und kaempfen)
	_forced = Game.opts.get("monster", "")
	_build()
	position = MeadowWorld.POND + Vector3(3.0, MeadowWorld.WATER_Y, -2.0)
	_drift = position
	_timer = _rng.randf_range(6.0, 16.0)
	_attack_wait = 0.0 if _forced != "" else _rng.randf_range(30.0, 70.0)
	reach = _measure_reach()
	_apply_pose()


func is_out() -> bool:
	return rise > 0.2


## Weltposition der Maulspitze.
func mouth_position() -> Vector3:
	return _mouth.global_position


func step_for_test(dt: float) -> void:
	_process(dt)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	_t += dt
	_attack_wait -= dt
	_timer -= dt
	match state:
		State.HIDDEN:
			_want_rise = 0.0
			_swim_around(dt)
			# (Im Testmodus --monster=... taucht es nicht von selbst auf, sondern wartet auf einen Drachen.)
			if not _try_attack() and _timer <= 0.0 and _forced == "":
				if _rng.randf() < 0.55:
					_set_state(State.LURK, _rng.randf_range(5.0, 10.0))
				else:
					_surface()
		State.LURK:
			# Nur Augen und Stirn schauen aus dem Wasser.
			_want_rise = 0.42
			_rise_speed = 0.25
			_want_yaw += sin(_t * 0.4) * 0.3 * dt
			if not _try_attack() and _timer <= 0.0:
				if _rng.randf() < 0.5:
					_surface()
				else:
					_set_state(State.SINK, 2.5)
		State.RISE:
			_want_rise = 1.0
			if rise > 0.97:
				_set_state(State.LOOK, _rng.randf_range(5.0, 10.0))
		State.LOOK:
			# Umschauen; ab und zu das Maul aufreissen
			_want_yaw += sin(_t * 0.35) * 0.5 * dt
			_want_jaw = 0.5 if fmod(_t, 5.0) < 0.9 else 0.05
			if _timer <= 0.0:
				_set_state(State.SINK, 3.0)
		State.SNAP:
			_snap(dt)
		State.FIGHT:
			_fight(dt)
		State.SINK:
			_want_rise = 0.0
			_want_lunge = 0.0
			_want_jaw = 0.0
			_rise_speed = 0.5
			threat = false
			if rise < 0.02 and _timer <= 0.0:
				target = null
				_set_state(State.HIDDEN, _rng.randf_range(14.0, 34.0))
	rise = move_toward(rise, _want_rise, _rise_speed * dt)
	lunge = move_toward(lunge, _want_lunge, _lunge_speed * dt)
	_jaw_open = move_toward(_jaw_open, _want_jaw, 5.0 * dt)
	_yaw = lerp_angle(_yaw, _want_yaw, minf(dt * 3.0, 1.0))
	_apply_pose()
	_update_ripples(dt)
	if target != null and rise > 0.5:
		_measure_miss()


func _set_state(next: State, seconds: float) -> void:
	state = next
	_timer = seconds
	_phase = 0


func _surface() -> void:
	surfaced += 1
	_rise_speed = 0.6
	_splash()
	_set_state(State.RISE, 0.0)
	if Game.opts.has("meadow-log"):
		print("Wiese: Ungeheuer taucht auf")


## Unter Wasser langsam zu wechselnden Stellen im See ziehen.
func _swim_around(dt: float) -> void:
	if position.distance_to(_drift) < 1.0:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.0, world.pond_radius() - 9.0)
		_drift = MeadowWorld.POND + Vector3(cos(a) * r, MeadowWorld.WATER_Y, sin(a) * r)
	var to := _drift - position
	to.y = 0.0
	if to.length() > 0.1:
		position += to.normalized() * minf(1.6 * dt, to.length())
		_want_yaw = atan2(-to.x, -to.z)


## Beginnt einen Angriff, wenn ein Drache trinkt oder schwimmt und die Wartezeit um ist.
func _try_attack() -> bool:
	if _attack_wait > 0.0:
		return false
	for d in world.dragons:
		if d.is_at_lake():
			# Nur manchmal: oft laesst es den Drachen in Ruhe trinken und schwimmen.
			if _forced == "" and _rng.randf() > 0.4:
				_attack_wait = _rng.randf_range(25.0, 50.0)
				return false
			target = d
			_will_fight = _rng.randf() < 0.5
			if _forced == "fight":
				_will_fight = true
			elif _forced == "snap":
				_will_fight = false
			_attack_wait = 8.0 if _forced != "" else _rng.randf_range(70.0, 160.0)
			_take_position()
			_set_state(State.SNAP, 0.9)
			return true
	return false


## Stellt sich (unter Wasser) so auf, dass der gestreckte Hals KEEP_AWAY vor dem Drachen endet.
func _take_position() -> void:
	var dragon := Vector3(target.position.x, 0.0, target.position.z)
	var centre := Vector3(MeadowWorld.POND.x, 0.0, MeadowWorld.POND.z)
	var inward := centre - dragon
	if inward.length() < 0.5:
		inward = Vector3.RIGHT
	inward = inward.normalized()
	var spot := dragon + inward * (reach + KEEP_AWAY)
	position = Vector3(spot.x, MeadowWorld.WATER_Y, spot.z)
	_drift = position
	_face_target(true)
	rise = 0.0
	lunge = 0.0


func _face_target(instantly: bool = false) -> void:
	var to := target.position - position
	_want_yaw = atan2(-to.x, -to.z)
	if instantly:
		_yaw = _want_yaw


## Auftauchen und zuschnappen - daneben.
func _snap(dt: float) -> void:
	_face_target()
	match _phase:
		0:
			# Luftblasen: gleich geht es los
			if _timer <= 0.0:
				_phase = 1
				_timer = 0.9
				_rise_speed = 1.7
				_want_rise = 1.0
				_want_lunge = -0.5
				_want_jaw = 0.9
				threat = true
				snaps += 1
				_splash()
				Sfx.play("wind_hit", -4.0, 0.6)
				target.monster_attack(self, _will_fight)
				if Game.opts.has("meadow-log"):
					print("Wiese: Ungeheuer schnappt nach ", target.visual.def.display_name)
		1:
			if _timer <= 0.0:
				_phase = 2
				_timer = 0.55
				_lunge_speed = 5.0
				_want_lunge = 1.0
		2:
			if lunge > 0.9:
				_want_jaw = 0.0
			if _timer <= 0.0:
				_phase = 3
				_timer = 1.3
				_lunge_speed = 1.6
				_want_lunge = 0.0
				threat = false
				if Game.opts.has("meadow-log"):
					print("Wiese: daneben! (Abstand %.1f m)" % closest_miss)
		3:
			if _timer <= 0.0:
				if _will_fight:
					fights += 1
					_rounds = _rng.randi_range(2, 4)
					_set_state(State.FIGHT, 1.6)
					if Game.opts.has("meadow-log"):
						print("Wiese: ", target.visual.def.display_name, " wehrt sich - Kampf!")
				else:
					_set_state(State.LOOK, 2.0)


## Kampf: das Ungeheuer holt aus und schnappt, der Drache weicht aus und schnappt zurueck.
func _fight(dt: float) -> void:
	_face_target()
	match _phase:
		0:
			# Der Drache ist dran: das Ungeheuer weicht fauchend zurueck.
			_want_lunge = -0.7
			_want_jaw = 0.45 + 0.25 * sin(_t * 9.0)
			threat = false
			if _timer <= 0.0:
				if _rounds <= 0:
					if Game.opts.has("meadow-log"):
						print("Wiese: Ungeheuer gibt auf und taucht ab")
					_set_state(State.SINK, 3.0)
					return
				_rounds -= 1
				_phase = 1
				_timer = 0.75
				threat = true
				_want_lunge = -1.0
				_want_jaw = 0.9
		1:
			if _timer <= 0.0:
				_phase = 2
				_timer = 0.6
				_lunge_speed = 5.0
				_want_lunge = 1.0
				Sfx.play("wind_hit", -8.0, 0.7)
		2:
			if lunge > 0.9:
				_want_jaw = 0.0
			if _timer <= 0.0:
				_phase = 0
				_timer = _rng.randf_range(1.6, 2.4)
				_lunge_speed = 2.0


func _measure_miss() -> void:
	var mouth := mouth_position()
	var d := mouth.distance_to(target.visual.head.global_position)
	d = minf(d, mouth.distance_to(target.global_position + Vector3(0, 1.5, 0)))
	closest_miss = minf(closest_miss, d)


# ---------------------------------------------------------------- Haltung

func _apply_pose() -> void:
	var r := smoothstep(0.0, 1.0, rise)
	_body.position.y = lerpf(-DEPTH, 0.0, r)
	_body.rotation.y = _yaw
	var l := clampf(lunge, -1.0, 1.0)
	for i in JOINTS:
		var up: float = POSE_UP[i]
		var a := lerpf(up, POSE_LUNGE[i], l) if l >= 0.0 else lerpf(up, POSE_BACK[i], -l)
		# Leichtes Schlaengeln, im Angriff ruhiger
		var sway := (1.0 - absf(l)) * sin(_t * 1.1 + i * 0.7)
		_joints[i].rotation = Vector3(deg_to_rad(a + sway * 3.0), deg_to_rad(sway * 4.0), 0.0)
	_jaw.rotation.x = -_jaw_open * 0.75


## Reichweite des gestreckten Halses: einmal ausmessen.
func _measure_reach() -> float:
	var keep_l := lunge
	var keep_r := rise
	lunge = 1.0
	rise = 1.0
	_apply_pose()
	var local := _body.global_transform.affine_inverse() * _mouth.global_position
	lunge = keep_l
	rise = keep_r
	return Vector2(local.x, local.z).length()


# ---------------------------------------------------------------- Modell

func _build() -> void:
	var skin := Mat.shader("dragon_skin", {
		"base_color": Color(0.1, 0.33, 0.27), "belly_color": Color(0.62, 0.68, 0.42), "dark_color": Color(0.03, 0.1, 0.1),
		"scales_around": 16.0, "scales_along": 7.0, "gloss": 0.9, "sway_amp": 0.0,
	})
	var fin_mat := Mat.shader("dragon_skin", {
		"base_color": Color(0.05, 0.2, 0.2), "belly_color": Color(0.05, 0.2, 0.2), "dark_color": Color(0.02, 0.07, 0.08),
		"scale_strength": 0.3, "scales_around": 3.0, "scales_along": 10.0, "gloss": 0.8, "sway_amp": 0.0,
	})
	_body = Node3D.new()
	add_child(_body)
	# Rumpf mit zwei Hoeckern und spitz zulaufendem Schwanz (liegt knapp unter der Wasserlinie)
	var k := MeshKit.new()
	k.color = Color(0, 1, 0)
	var p := PackedVector3Array()
	var r := PackedVector2Array()
	for e: Array in [[8.6, -0.7, 0.05], [7.2, -0.5, 0.28], [5.6, -0.25, 0.62], [4.2, 0.1, 1.0], [3.0, -0.15, 0.85],
			[1.8, 0.15, 1.15], [0.6, -0.1, 1.0], [-0.6, -0.25, 0.8], [-1.3, -0.35, 0.6]]:
		p.append(Vector3(0, e[1], e[0]))
		r.append(Vector2(e[2], e[2] * 0.95))
	var sm := MeshKit.smooth_path(p, r, 5)
	k.loft(sm[0], sm[1], 16)
	k.attach(_body, skin)
	# Rueckenkamm
	var fins := MeshKit.new()
	for z: float in [5.4, 4.6, 3.9, 3.0, 2.2, 1.5, 0.7, 0.0]:
		var top := _top_of(sm, z)
		fins.spike(Vector3(0, top - 0.1, z), Vector3(0, top + 0.35, z + 0.15), Vector3(0, top + 0.55, z + 0.5), Vector2(0.06, 0.3), 6, Vector3.BACK)
	fins.attach(_body, fin_mat)

	# Hals aus Gelenken; jedes Glied zeigt entlang -z
	var parent: Node3D = _body
	var at := Vector3(0, -0.2, -1.2)
	for i in JOINTS:
		var joint := Node3D.new()
		joint.position = at
		parent.add_child(joint)
		_joints.append(joint)
		var r0 := lerpf(0.58, 0.3, float(i) / JOINTS)
		var r1 := lerpf(0.58, 0.3, float(i + 1) / JOINTS)
		var seg := MeshKit.new()
		seg.color = Color(0, 1, 0)
		seg.loft(PackedVector3Array([Vector3(0, 0, 0.12), Vector3(0, 0, -SEG * 0.5), Vector3(0, 0, -SEG - 0.12)]),
				PackedVector2Array([Vector2(r0, r0), Vector2((r0 + r1) * 0.5, (r0 + r1) * 0.5), Vector2(r1, r1)]), 12)
		seg.sphere(Vector3.ZERO, Vector3.ONE * r0 * 1.02, 6, 10)
		seg.attach(joint, skin)
		var crest := MeshKit.new()
		crest.spike(Vector3(0, r0 - 0.05, -0.15), Vector3(0, r0 + 0.22, -0.1), Vector3(0, r0 + 0.36, 0.14), Vector2(0.04, 0.16), 5, Vector3.BACK)
		crest.attach(joint, fin_mat)
		parent = joint
		at = Vector3(0, 0, -SEG)

	# Kopf
	_head = Node3D.new()
	_head.position = Vector3(0, 0, -SEG)
	parent.add_child(_head)
	var hk := MeshKit.new()
	hk.color = Color(0, 1, 0)
	var hp := PackedVector3Array()
	var hr := PackedVector2Array()
	for e: Array in [[0.3, 0.0, 0.3, 0.3], [0.0, 0.05, 0.4, 0.36], [-0.45, 0.06, 0.42, 0.34], [-0.9, 0.0, 0.33, 0.25],
			[-1.35, -0.04, 0.26, 0.17], [-1.65, -0.06, 0.2, 0.12], [-1.8, -0.07, 0.08, 0.06]]:
		hp.append(Vector3(0, e[1], e[0]))
		hr.append(Vector2(e[2], e[3]))
	var hs := MeshKit.smooth_path(hp, hr, 4)
	hk.loft(hs[0], hs[1], 14)
	hk.attach(_head, skin)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.16, -0.05)
	_head.add_child(_jaw)
	var jk := MeshKit.new()
	jk.color = Color(0, 1, 0)
	var jp := PackedVector3Array()
	var jr := PackedVector2Array()
	for e: Array in [[0.1, -0.03, 0.28, 0.1], [-0.5, -0.08, 0.3, 0.1], [-1.1, -0.07, 0.22, 0.08], [-1.55, -0.05, 0.15, 0.06], [-1.7, -0.04, 0.05, 0.03]]:
		jp.append(Vector3(0, e[1], e[0]))
		jr.append(Vector2(e[2], e[3]))
	var js := MeshKit.smooth_path(jp, jr, 4)
	jk.loft(js[0], js[1], 12)
	jk.attach(_jaw, skin)
	var eyes := MeshKit.new()
	var pupils := MeshKit.new()
	var teeth := MeshKit.new()
	var jaw_teeth := MeshKit.new()
	var horns := MeshKit.new()
	for s: float in [1.0, -1.0]:
		eyes.sphere(Vector3(0.33 * s, 0.17, -0.5), Vector3(0.1, 0.1, 0.11), 6, 10)
		pupils.sphere(Vector3(0.41 * s, 0.17, -0.52), Vector3(0.025, 0.08, 0.04), 5, 8)
		for i in 8:
			var t := float(i) / 7.0
			var z := lerpf(-0.7, -1.68, t)
			var x := lerpf(0.3, 0.14, t) * s
			var tooth := 0.17 if i % 2 == 0 else 0.11
			teeth.spike(Vector3(x, -0.17, z), Vector3(x, -0.17 - tooth * 0.5, z), Vector3(x * 0.96, -0.17 - tooth, z + 0.02), Vector2(0.03, 0.03), 5, Vector3.BACK)
			if i < 6:
				jaw_teeth.spike(Vector3(x * 0.85, 0.0, z + 0.08), Vector3(x * 0.85, 0.06, z + 0.08), Vector3(x * 0.85, 0.12, z + 0.07), Vector2(0.025, 0.025), 5, Vector3.BACK)
		# Flossenohren und kleine Hoerner
		horns.spike(Vector3(0.3 * s, 0.2, 0.0), Vector3(0.6 * s, 0.35, 0.25), Vector3(0.85 * s, 0.3, 0.7), Vector2(0.05, 0.22), 6)
		horns.spike(Vector3(0.16 * s, 0.33, -0.15), Vector3(0.22 * s, 0.6, 0.05), Vector3(0.24 * s, 0.78, 0.35), Vector2(0.06, 0.06), 6)
	var eye_mat := Mat.glow(Color(1.0, 0.85, 0.1), 2.2)
	eyes.attach(_head, eye_mat, false)
	pupils.attach(_head, Mat.std(Color(0.01, 0.01, 0.01), 0.2), false)
	var tooth_mat := Mat.std(Color(0.93, 0.9, 0.8), 0.35)
	teeth.attach(_head, tooth_mat, false)
	jaw_teeth.attach(_jaw, tooth_mat, false)
	horns.attach(_head, fin_mat)
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, -0.12, -1.8)
	_head.add_child(_mouth)

	# Wellenringe auf dem Wasser
	var ring := MeshKit.new()
	ring.torus(Vector3.ZERO, Basis.IDENTITY, 1.0, Vector2(0.09, 0.02), 32, 4)
	var ring_mesh := ring.commit()
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = ring_mesh
		mi.material_override = Mat.halo(Color(0.85, 0.95, 1.0, 0.0), 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		_ripples.append(mi)
		_ripple_age.append(99.0)


func _top_of(sm: Array, z: float) -> float:
	var p: PackedVector3Array = sm[0]
	var r: PackedVector2Array = sm[1]
	for i in p.size() - 1:
		if z <= p[i].z and z >= p[i + 1].z:
			var t := inverse_lerp(p[i].z, p[i + 1].z, z)
			return lerpf(p[i].y + r[i].y, p[i + 1].y + r[i + 1].y, t)
	return 0.5


func _splash() -> void:
	for i in _ripples.size():
		_ripple_age[i] = -0.35 * i
	Sfx.play("boost", -10.0, 0.5)


func _update_ripples(dt: float) -> void:
	for i in _ripples.size():
		_ripple_age[i] += dt
		var age := _ripple_age[i]
		var shown := age >= 0.0 and age < 2.6
		_ripples[i].visible = shown
		if shown:
			var k := age / 2.6
			var neck := _joints[2].global_position
			_ripples[i].global_position = Vector3(neck.x, MeadowWorld.WATER_Y + 0.04, neck.z)
			_ripples[i].scale = Vector3.ONE * lerpf(1.2, 9.0, k)
			(_ripples[i].material_override as StandardMaterial3D).albedo_color = Color(0.85, 0.95, 1.0, 0.5 * (1.0 - k))
