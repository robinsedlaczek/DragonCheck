class_name MeadowWorld
extends WorldBase
## Drachenwiese: Aufenthaltsort der Drachen zwischen den Rennen und Kulisse des Hauptmenues.
## Stall, Futterplatz, Teich und Ruheplatz sind als Stationen angelegt (siehe Station).

const POND := Vector3(-24.0, 0.0, 4.0)
const POND_RADIUS := 13.0
const STABLE := Vector3(0.0, 0.0, -34.0)
const TROUGH := Vector3(15.0, 0.0, 1.0)
const NEST := Vector3(34.0, 0.0, -15.0)
const STABLE_SIZE := Vector3(34.0, 12.0, 24.0)
const TREE_SPOTS: Array[Vector3] = [
	Vector3(40, 0, -22), Vector3(-44, 0, -20), Vector3(-50, 0, 30), Vector3(52, 0, 26),
	Vector3(-12, 0, 52), Vector3(24, 0, -62), Vector3(-30, 0, -58),
]

## Hoehe des Dachfirsts ueber dem Boden.
const ROOF_Y := 23.0

var stations: Array[Station] = []
var dragons: Array[MeadowDragon] = []
var ball: MeadowBall
var birds: MeadowBirds
var fish: Array[MeadowFish] = []

var _noise := FastNoiseLite.new()
var _wood: ShaderMaterial
var _wood_dark: ShaderMaterial
var _stone: ShaderMaterial
var _straw: ShaderMaterial
var _roof: ShaderMaterial
## Hindernisse fuer die Wegfindung: x, z = Mitte, y = Radius
var _blocks: Array[Vector3] = []


func build() -> void:
	rng.seed = 33
	_noise.seed = 3
	_noise.frequency = 0.006
	_noise.fractal_octaves = 4

	SkyKit.apply(self, {
		"sky": {
			"top_color": Color(0.13, 0.33, 0.72), "horizon_color": Color(0.7, 0.82, 0.94),
			"ground_color": Color(0.3, 0.36, 0.3), "sun_color": Color(1.0, 0.93, 0.8),
			"cloud_cover": 0.5, "cloud_color": Color(1.0, 1.0, 1.0), "cloud_shade": Color(0.55, 0.62, 0.74),
		},
		"sun_dir": Vector3(0.45, 0.62, 0.5), "sun_color": Color(1.0, 0.95, 0.86), "sun_energy": 1.9,
		"ambient": 1.0, "fog_color": Color(0.72, 0.82, 0.93), "fog_density": 0.0009, "aerial": 0.7,
		"volumetric": 0.0, "glow": 0.3, "shadow_distance": 160.0,
	})

	_wood = Mat.surface(2, Color(0.5, 0.33, 0.18), Color(0.3, 0.19, 0.1), 0.6)
	_wood_dark = Mat.surface(2, Color(0.28, 0.18, 0.1), Color(0.16, 0.1, 0.06), 0.6)
	_stone = Mat.surface(1, Color(0.55, 0.53, 0.5), Color(0.4, 0.39, 0.37), 0.8)
	_straw = Mat.surface(6, Color(0.86, 0.72, 0.36), Color(0.6, 0.46, 0.2), 0.5)
	_roof = Mat.surface(3, Color(0.4, 0.22, 0.14), Color(0.27, 0.14, 0.1), 0.45)

	build_terrain(1100.0, 130, Mat.shader("terrain", {
		"grass_a": Color(0.14, 0.33, 0.07), "grass_b": Color(0.3, 0.46, 0.12),
		"snow_height": 5000.0, "water_level": -40.0, "rock_bias": -0.12,
	}))
	_pond()
	_stable()
	_trough()
	_nest()
	_fence()
	_trees()
	_grass()
	_spawn_dragons()


func height_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var n := _noise.get_noise_2d(x, z)
	var h := n * 2.2 * smoothstep(45.0, 140.0, r)
	h += smoothstep(170.0, 480.0, r) * (26.0 + n * 46.0)
	var pond := Vector2(x - POND.x, z - POND.z).length()
	h -= 2.4 * smoothstep(13.5, 6.0, pond)
	return h


func _spawn_dragons() -> void:
	_blocks = [
		Vector3(POND.x, 16.5, POND.z), Vector3(TROUGH.x, 5.5, TROUGH.z),
		Vector3(NEST.x, 8.5, NEST.z), Vector3(STABLE.x, 23.0, STABLE.z),
	]
	for t in TREE_SPOTS:
		_blocks.append(Vector3(t.x, 3.5, t.z))
	# Ball, Vogelschwarm und Fische
	var chance := RandomNumberGenerator.new()
	if Game.opts.has("meadow-seed"):
		chance.seed = int(Game.opts["meadow-seed"])
	else:
		chance.randomize()
	ball = MeadowBall.new()
	add_child(ball)
	ball.setup(self, Vector3(chance.randf_range(-6.0, 22.0), 0, chance.randf_range(14.0, 30.0)))
	birds = MeadowBirds.new()
	add_child(birds)
	birds.setup(chance.randf() * TAU)
	var koi := [Color(1.0, 0.5, 0.1), Color(0.95, 0.95, 0.9), Color(1.0, 0.25, 0.15), Color(1.0, 0.8, 0.2), Color(0.9, 0.9, 0.95), Color(1.0, 0.45, 0.2)]
	for i in koi.size():
		var f := MeadowFish.new()
		add_child(f)
		f.setup(POND, 2.5 + i * 1.2, koi[i], chance)
		fish.append(f)
	_station(Station.Kind.ROOF, "Stalldach", roof_point(0.0), roof_point(0.0) + Vector3(0, 0, 10))

	# Die Drachen beginnen jedes Mal an anderen Plaetzen mit einer zufaelligen Beschaeftigung.
	var defs := DragonRegistry.all()
	for i in defs.size():
		var d := MeadowDragon.new()
		add_child(d)
		d.setup(defs[i], self, i)
		dragons.append(d)
	for d in dragons:
		d.start_free(random_spot(chance))


## Radius der Wasserflaeche.
func pond_radius() -> float:
	return POND_RADIUS


## Hindernisse fuer Wegfindung und Ball: x, z = Mitte, y = Radius.
func blocks() -> Array[Vector3]:
	return _blocks


## Punkt auf dem First des Stalldachs; along = Versatz entlang des Firsts.
func roof_point(along: float) -> Vector3:
	return STABLE + Vector3(along, ROOF_Y, 0)


## Naechster Fisch, der sich gerade fangen laesst (oder null).
func nearest_fish(pos: Vector3) -> MeadowFish:
	var best: MeadowFish = null
	var best_d := 1e9
	for f in fish:
		if f.is_catchable():
			var d := pos.distance_squared_to(f.position)
			if d < best_d:
				best_d = d
				best = f
	return best


func station_of(kind: int) -> Station:
	for st in stations:
		if st.kind == kind:
			return st
	return null


## Punkt vor dem Stalltor.
func stable_door() -> Vector3:
	return STABLE + Vector3(0, 0, STABLE_SIZE.z * 0.5 + 5.0)


## Hoehe, auf der ein Drache an dieser Stelle steht (Gelaende, Stallboden, Heunest).
func ground_at(x: float, z: float) -> float:
	if absf(x - STABLE.x) < STABLE_SIZE.x * 0.5 - 0.5 and absf(z - STABLE.z) < STABLE_SIZE.z * 0.5:
		return 0.3
	if Vector2(x - NEST.x, z - NEST.z).length() < 5.0:
		return 0.3
	return height_at(x, z)


## Zufaelliger freier Platz auf der Wiese vor dem Stall.
func random_spot(r: RandomNumberGenerator) -> Vector3:
	for attempt in 30:
		var p := Vector3(r.randf_range(-42.0, 46.0), 0.0, r.randf_range(-10.0, 42.0))
		var free := true
		for b in _blocks:
			if Vector2(p.x - b.x, p.z - b.z).length() < b.y + 3.5:
				free = false
		for d in dragons:
			if Vector2(p.x - d.position.x, p.z - d.position.z).length() < 9.0:
				free = false
		if free:
			return p
	return Vector3(8.0, 0.0, 22.0)


## Weg von from nach to als Folge von Wegpunkten. Liegt ein Hindernis (Teich, Trog, Nest,
## Stall, Baum) auf der Geraden, wird ein Ausweichpunkt daneben eingefuegt.
func route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var result: Array[Vector3] = []
	# Wer direkt an einem Hindernis steht (z. B. an der Traenke am Teich) und auf die andere
	# Seite will, tritt erst vom Hindernis zurueck. Sonst ginge es quer hindurch.
	for blk in _blocks:
		var c := Vector2(blk.x, blk.z)
		if a.distance_to(c) < blk.y and b.distance_to(c) >= blk.y and (b - a).dot(c - a) > 0.0:
			var out := (a - c).normalized() if a.distance_to(c) > 0.1 else Vector2.RIGHT
			a = c + out * (blk.y + 0.5)
			result.append(Vector3(a.x, 0.0, a.y))
			break
	var ab := b - a
	var detours: Array[Vector2] = []
	if ab.length() > 1.0:
		for blk in _blocks:
			var c := Vector2(blk.x, blk.z)
			var radius := blk.y
			# Start oder Ziel am Hindernis selbst (z. B. Trinkplatz am Teich): nicht ausweichen.
			if a.distance_to(c) < radius or b.distance_to(c) < radius:
				continue
			var t := clampf((c - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var off := a + ab * t - c
			if off.length() < radius:
				var dir := off.normalized() if off.length() > 0.2 else ab.orthogonal().normalized()
				detours.append(c + dir * (radius + 3.0))
	detours.sort_custom(func(p: Vector2, q: Vector2) -> bool: return (p - a).dot(ab) < (q - a).dot(ab))
	for p in detours:
		result.append(Vector3(p.x, 0.0, p.y))
	result.append(to)
	return result


func _station(kind: Station.Kind, title: String, stand: Vector3, look: Vector3) -> void:
	var st := Station.new()
	add_child(st)
	st.setup(kind, title, stand, look)
	stations.append(st)


# ---------------------------------------------------------------- Stationen

func _trough() -> void:
	# Futtertrog aus Holz, gefuellt mit Bratenstuecken
	var k := MeshKit.new()
	var c := TROUGH
	var b := Basis(Vector3.UP, 0.35)
	k.box(c + Vector3(0, 0.45, 0), Vector3(6.0, 0.25, 2.2), b, 1.0)
	for sz: float in [-1.0, 1.0]:
		k.box(c + Vector3(0, 0.85, 0) + b.z * sz * 1.1, Vector3(6.2, 1.0, 0.22), b, 1.0)
	for sx: float in [-1.0, 1.0]:
		k.box(c + Vector3(0, 0.85, 0) + b.x * sx * 3.0, Vector3(0.22, 1.0, 2.4), b, 1.0)
		k.box(c + Vector3(0, 0.3, 0) + b.x * sx * 2.4, Vector3(0.4, 0.6, 2.6), b, 1.0)
	k.attach(self, _wood)
	var km := MeshKit.new()
	var kb := MeshKit.new()
	for i in 9:
		var p := c + b.x * rng.randf_range(-2.5, 2.5) + b.z * rng.randf_range(-0.7, 0.7) + Vector3(0, rng.randf_range(0.85, 1.25), 0)
		km.sphere(p, Vector3(0.5, 0.42, 0.6) * rng.randf_range(0.8, 1.2), 5, 8)
		if i % 3 == 0:
			kb.cylinder(p, p + Vector3(rng.randf_range(-0.6, 0.6), 0.7, rng.randf_range(-0.6, 0.6)), 0.08, 0.1, 6)
	var meat := Mat.std(Color(0.55, 0.2, 0.1), 0.45)
	km.attach(self, meat)
	kb.attach(self, Mat.std(Color(0.9, 0.87, 0.78), 0.5))
	var stand := c + b.z * 5.4 + b.x * 0.4
	_station(Station.Kind.FEED, "Futterplatz", Vector3(stand.x, 0, stand.z), c)


func _pond() -> void:
	var k := MeshKit.new()
	var n := 28
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		k.tri(POND + Vector3(0, -0.55, 0), POND + Vector3(cos(a0), 0, sin(a0)) * 13.0 + Vector3(0, -0.55, 0),
				POND + Vector3(cos(a1), 0, sin(a1)) * 13.0 + Vector3(0, -0.55, 0))
	k.attach(self, Mat.shader("water", {"wave_scale": 0.9, "wave_strength": 0.12,
			"deep_color": Color(0.03, 0.14, 0.2), "shallow_color": Color(0.1, 0.36, 0.4)}), false)
	# Steine am Ufer
	var kr := MeshKit.new()
	for i in 22:
		var a := rng.randf() * TAU
		var d := rng.randf_range(10.4, 12.6)
		var s := rng.randf_range(0.5, 1.4)
		var p := POND + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = height_at(p.x, p.z) + 0.1
		kr.sphere(p, Vector3(s, s * 0.6, s * rng.randf_range(0.7, 1.2)), 5, 8)
	kr.attach(self, Mat.surface(4, Color(0.5, 0.48, 0.45), Color(0.33, 0.32, 0.3), 0.8))
	var dir := Vector3(0.83, 0, -0.56)
	_station(Station.Kind.DRINK, "Tränke", POND + dir * 15.4, POND + dir * 10.0 + Vector3(0, -0.5, 0))


func _nest() -> void:
	var k := MeshKit.new()
	# Flaches Heunest unter dem grossen Baum
	k.torus(NEST + Vector3(0, 0.15, 0), Basis.IDENTITY, 6.2, Vector2(1.5, 0.45), 28, 8)
	k.sphere(NEST + Vector3(0, 0.0, 0), Vector3(6.0, 0.3, 6.0), 5, 18)
	k.attach(self, _straw)
	_station(Station.Kind.REST, "Ruheplatz", NEST, NEST + Vector3(-6, 0, 5))


func _stable() -> void:
	var c := STABLE
	var w := STABLE_SIZE.x
	var d := STABLE_SIZE.z
	var h := STABLE_SIZE.y
	var kw := MeshKit.new()
	var kd := MeshKit.new()
	var ks := MeshKit.new()
	var kr := MeshKit.new()
	var kh := MeshKit.new()
	# Steinsockel und Holzwaende (vorn offen fuer die Drachen)
	# Der Sockel laeuft nur unter den Waenden entlang; der Boden ist ebenerdig, damit die
	# Drachen durch das Tor hineinlaufen koennen.
	ks.box(c + Vector3(0, 0.4, -d * 0.5), Vector3(w + 1.2, 1.6, 1.4), Basis.IDENTITY, 1.0)
	for sx: float in [-1.0, 1.0]:
		ks.box(c + Vector3(sx * w * 0.5, 0.4, 0), Vector3(1.4, 1.6, d + 1.2), Basis.IDENTITY, 1.0)
		ks.box(c + Vector3(sx * (w * 0.5 - 3.5), 0.4, d * 0.5), Vector3(7.6, 1.6, 1.4), Basis.IDENTITY, 1.0)
	kw.box(c + Vector3(0, h * 0.5 + 1.0, -d * 0.5), Vector3(w, h, 0.5), Basis.IDENTITY, 1.0)
	for sx: float in [-1.0, 1.0]:
		kw.box(c + Vector3(sx * w * 0.5, h * 0.5 + 1.0, 0), Vector3(0.5, h, d), Basis.IDENTITY, 1.0)
		kw.box(c + Vector3(sx * (w * 0.5 - 3.5), h * 0.5 + 1.0, d * 0.5), Vector3(7.0, h, 0.5), Basis.IDENTITY, 1.0)
	kw.box(c + Vector3(0, h + 0.2, d * 0.5), Vector3(w, 1.8, 0.5), Basis.IDENTITY, 1.0)
	# Giebelwaende an den Schmalseiten
	for sx: float in [-1.0, 1.0]:
		kw.tri_out(c + Vector3(sx * w * 0.5, h + 1.0, -d * 0.5), c + Vector3(sx * w * 0.5, ROOF_Y, 0),
				c + Vector3(sx * w * 0.5, h + 1.0, d * 0.5), Vector3(sx, 0, 0))
	# Fachwerk: dunkle Balken
	for i in 7:
		var x := -w * 0.5 + i * w / 6.0
		kd.box(c + Vector3(x, h * 0.5 + 1.0, -d * 0.5 - 0.3), Vector3(0.7, h, 0.5))
		if i == 0 or i == 1 or i == 5 or i == 6:
			kd.box(c + Vector3(x, h * 0.5 + 1.0, d * 0.5 + 0.3), Vector3(0.8, h, 0.6))
	for i in 5:
		var z := -d * 0.5 + i * d / 4.0
		for sx: float in [-1.0, 1.0]:
			kd.box(c + Vector3(sx * (w * 0.5 + 0.3), h * 0.5 + 1.0, z), Vector3(0.5, h, 0.7))
	kd.box(c + Vector3(0, h + 1.0, d * 0.5 + 0.3), Vector3(w + 1.0, 0.9, 0.7))
	# Dach
	# First quer zur Blickrichtung (entlang x): darauf koennen die Drachen landen.
	kr.gable(c + Vector3(0, h + 1.0, 0), Vector3(d, ROOF_Y - h - 1.0, w), Basis(Vector3.UP, PI * 0.5), 2.2)
	# Heu: Boden, Ballen und ein Haufen
	kh.box(c + Vector3(0, 0.15, 0), Vector3(w - 1.4, 0.3, d - 1.0), Basis.IDENTITY, 1.0)
	for i in 6:
		var p := c + Vector3(-13.0 + (i % 3) * 2.7, 1.45 + (i / 3) * 2.3, -8.5)
		kh.cylinder(p + Vector3(-1.2, 0, 0), p + Vector3(1.2, 0, 0), 1.15, 1.15, 12)
	kh.sphere(c + Vector3(11.5, 0.5, -7.5), Vector3(4.0, 2.4, 3.4), 6, 12)
	ks.attach(self, _stone)
	kw.attach(self, _wood)
	kd.attach(self, _wood_dark)
	kr.attach(self, _roof)
	kh.attach(self, _straw)
	# Laternen am Tor
	var kl := MeshKit.new()
	for sx: float in [-1.0, 1.0]:
		kl.sphere(c + Vector3(sx * 9.6, h - 1.0, d * 0.5 + 1.0), Vector3.ONE * 0.45, 6, 8)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.4)
		lamp.light_energy = 3.0
		lamp.omni_range = 16.0
		lamp.position = c + Vector3(sx * 9.6, h - 1.2, d * 0.5 + 1.6)
		add_child(lamp)
	kl.attach(self, Mat.glow(Color(1.0, 0.7, 0.35), 5.0), false)
	_station(Station.Kind.STABLE, "Stall", c + Vector3(2.0, 0, -1.0), stable_door())
	var board := Label3D.new()
	board.text = "Drachenstall"
	board.font_size = 160
	board.pixel_size = 0.0085
	board.modulate = Color(0.95, 0.85, 0.6)
	board.outline_modulate = Color(0.15, 0.08, 0.04)
	board.outline_size = 40
	board.position = c + Vector3(0, h + 0.25, d * 0.5 + 0.75)
	add_child(board)


func _fence() -> void:
	var k := MeshKit.new()
	var n := 110
	var radius := 78.0
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		p0.y = height_at(p0.x, p0.z)
		p1.y = height_at(p1.x, p1.z)
		k.box(p0 + Vector3(0, 0.9, 0), Vector3(0.35, 2.2, 0.35), Basis(Vector3.UP, -a0))
		var mid := (p0 + p1) * 0.5
		var dir := p1 - p0
		var b := Basis.looking_at(dir.normalized(), Vector3.UP)
		for hgt: float in [0.8, 1.6]:
			k.box(mid + Vector3(0, hgt, 0), Vector3(0.14, 0.26, dir.length()), b)
	k.attach(self, _wood)


func _trees() -> void:
	# Grosse Laubbaeume auf der Wiese
	var kt := MeshKit.new()
	var kc := MeshKit.new()
	for sp: Vector3 in TREE_SPOTS:
		var base := Vector3(sp.x, height_at(sp.x, sp.z) - 0.5, sp.z)
		var s := rng.randf_range(0.9, 1.3)
		var lean := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0))
		var sm := MeshKit.smooth_path(
				PackedVector3Array([base, base + Vector3(0, 4, 0) * s + lean * 0.4, base + Vector3(0, 9, 0) * s + lean]),
				PackedVector2Array([Vector2(1.5, 1.5) * s, Vector2(0.95, 0.95) * s, Vector2(0.6, 0.6) * s]), 4)
		kt.loft(sm[0], sm[1], 10, Vector3.BACK)
		var top := base + Vector3(0, 11, 0) * s + lean
		for j in 7:
			var off := Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(-1.5, 3.5), rng.randf_range(-4.5, 4.5)) * s
			var r := rng.randf_range(3.2, 5.0) * s
			kc.sphere(top + off, Vector3(r, r * 0.8, r), 6, 10)
	kt.attach(self, Mat.surface(4, Color(0.3, 0.2, 0.12), Color(0.18, 0.12, 0.07), 0.9))
	kc.attach(self, Mat.surface(0, Color(0.12, 0.3, 0.07), Color(0.28, 0.44, 0.12), 0.7, 0.9))
	# Nadelwald auf den Huegeln ringsum
	var trunk := MeshKit.new()
	trunk.cylinder(Vector3(0, -1.0, 0), Vector3(0, 3.4, 0), 0.5, 0.32, 6, false)
	var mesh := trunk.commit(Mat.std(Color(0.2, 0.13, 0.08), 0.9))
	var crown := MeshKit.new()
	for c in 3:
		crown.cylinder(Vector3(0, 2.2 + c * 2.7, 0), Vector3(0, 7.0 + c * 2.7, 0), 3.0 - c * 0.75, 0.05, 8, true)
	crown.commit_into(mesh, Mat.surface(0, Color(0.07, 0.22, 0.08), Color(0.16, 0.32, 0.1), 0.6, 0.9))
	var list: Array[Transform3D] = []
	for i in 1500:
		var a := rng.randf() * TAU
		var d := rng.randf_range(105.0, 500.0)
		var x := cos(a) * d
		var z := sin(a) * d
		if _noise.get_noise_2d(x * 3.0 + 300.0, z * 3.0) < -0.1:
			continue
		var s := rng.randf_range(1.0, 2.2)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.3), s)),
				Vector3(x, height_at(x, z), z)))
	scatter(mesh, list)


func _grass() -> void:
	var mobile := RenderingServer.get_current_rendering_method() != "forward_plus"
	# Halm: schmales, nach oben zulaufendes Band
	var k := MeshKit.new()
	k.color = Color.WHITE
	var segs := 3
	for i in segs:
		var v0 := float(i) / segs
		var v1 := float(i + 1) / segs
		var w0 := 0.045 * (1.0 - v0 * 0.85)
		var w1 := 0.045 * (1.0 - v1 * 0.85)
		k.quad(Vector3(-w0, v0, 0), Vector3(-w1, v1, 0), Vector3(w1, v1, 0), Vector3(w0, v0, 0),
				Vector2(0, v0), Vector2(0, v1), Vector2(1, v1), Vector2(1, v0))
	var mesh := k.commit(Mat.shader("grass"))
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var count := 16000 if mobile else 110000
	for i in count:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 74.0
		var x := cos(a) * d
		var z := sin(a) * d + 6.0
		if Vector2(x - POND.x, z - POND.z).length() < 13.0:
			continue
		if absf(x - STABLE.x) < 18.0 and absf(z - STABLE.z) < 13.5:
			continue
		var s := rng.randf_range(0.3, 0.72)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.6, s, 1.0)), Vector3(x, height_at(x, z) - 0.03, z)))
		var tone := rng.randf_range(0.75, 1.15)
		cols.append(Color(tone, tone * rng.randf_range(0.95, 1.1), tone * 0.9))
	scatter(mesh, xfs, cols, false)
	# Blumen
	var stalk := MeshKit.new()
	stalk.color = Color.WHITE
	stalk.sphere(Vector3(0, 0.42, 0), Vector3(0.13, 0.07, 0.13), 4, 7)
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.6
	var fmesh := stalk.commit(fmat)
	var fx: Array[Transform3D] = []
	var fc: Array[Color] = []
	var flower_colors := [Color(1.0, 0.9, 0.2), Color(1.0, 1.0, 1.0), Color(0.95, 0.35, 0.4), Color(0.6, 0.45, 1.0), Color(1.0, 0.6, 0.15)]
	for i in (500 if mobile else 2600):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 74.0
		var x := cos(a) * d
		var z := sin(a) * d + 6.0
		if Vector2(x - POND.x, z - POND.z).length() < 13.5 or (absf(x - STABLE.x) < 18.0 and absf(z - STABLE.z) < 13.5):
			continue
		var s := rng.randf_range(0.8, 1.5)
		fx.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), Vector3(x, height_at(x, z), z)))
		fc.append(flower_colors[rng.randi() % flower_colors.size()])
	scatter(fmesh, fx, fc, false)
