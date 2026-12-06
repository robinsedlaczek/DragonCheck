class_name Ceremony
extends Node3D
## Victory ceremony after a race: a small festive platform with a winner's podium.
##
## The winner stands on the podium, wears a crown and a garland of flowers, hops and cheers.
## The loser stands next to the podium with its head hanging and glances over now and then
## (after a race flown alone there is no loser).
## The dragons arrive as dirty as they finished; after a race in Taubenstadt a thundercloud
## (Thundercloud) rains them clean.
## Behind them a small firework display goes off. The node brings its own camera and lights, so it
## works in every world, also in dark ones. Local coordinates: the camera stands at +Z and looks
## towards -Z; the dragons face the camera.

## Seconds until the result panel appears (unless the player skips).
const INTRO := 7.0
const PLATFORM_RADIUS := 11.5
const PODIUM_HEIGHT := 1.5
const PODIUM_SIZE := Vector3(5.4, PODIUM_HEIGHT, 5.0)
const WINNER_SPOT := Vector3(-2.3, PODIUM_HEIGHT, 0.0)
const LOSER_SPOT := Vector3(5.6, 0.0, 1.0)
## One hop cycle: two hops, then a short rest.
const HOP_CYCLE := 2.6
const HOP_HEIGHT := 0.7
## Where the winning rider stands on the podium (in front of her dragon, towards the middle of
## the stage), where the losing rider stands next to her dragon's lowered head, and the king.
const WINNER_RIDER_SPOT := Vector3(-0.35, PODIUM_HEIGHT, 1.75)
const LOSER_RIDER_SPOT := Vector3(3.3, 0.0, 4.6)
const KING_SPOT := Vector3(-7.4, 0.0, 2.6)
const RIDER_JUMP := 0.45

var winner: DragonVisual
var loser: DragonVisual
## The riders stand next to their dragons; the king stands beside the podium.
var winner_rider: RiderVisual
var loser_rider: RiderVisual
var king: RiderVisual
var camera: Camera3D
var fireworks: MultiMeshInstance3D
## The thundercloud that washes the dragons (null on most tracks).
var storm: Thundercloud
## How dirty the dragons arrived (0..1).
var winner_soil := 0.0
var loser_soil := 0.0
var time := 0.0
## Loudness of the bangs; set to false in tests.
var sound := true

var _next_bang := 0.6
## Moment at which the result panel appeared (-1 = not yet); from then on the camera pulls back.
var _panel_at := -1.0
var _panel_share := 0.0
var _rng := RandomNumberGenerator.new()


func setup(winner_def: DragonDefinition, loser_def: DragonDefinition, soil_of_winner: float = 0.0, soil_of_loser: float = 0.0, with_storm: bool = false) -> void:
	name = "Ceremony"
	_rng.seed = 7
	_platform()
	_podium()
	_bunting()
	_lights()
	_fireworks()

	winner = DragonVisual.new()
	winner.name = "Winner"
	add_child(winner)
	winner.setup(winner_def)
	winner.set_pose(DragonVisual.Pose.STAND)
	winner.position = WINNER_SPOT
	winner.rotation.y = PI
	winner.cheer = 1.0
	DragonDecor.decorate_winner(winner)
	winner_soil = clampf(soil_of_winner, 0.0, 1.0)
	winner.set_soil(winner_soil)

	if loser_def != null:
		loser = DragonVisual.new()
		loser.name = "Loser"
		add_child(loser)
		loser.setup(loser_def)
		loser.set_pose(DragonVisual.Pose.STAND)
		loser.position = LOSER_SPOT
		# Turned a little towards the podium.
		loser.rotation.y = PI - 0.85
		loser.sad = 1.0
		loser_soil = clampf(soil_of_loser, 0.0, 1.0)
		loser.set_soil(loser_soil)
	if with_storm:
		storm = Thundercloud.new()
		storm.sound = sound
		add_child(storm)

	var winner_rider_def := Riders.for_dragon(winner_def.id)
	if winner_rider_def != null:
		winner_rider = _figure(winner_rider_def, WINNER_RIDER_SPOT, RiderVisual.Pose.CHEER, "WinnerRider")
		winner_rider.rotation.y = PI
	if loser_def != null and Riders.for_dragon(loser_def.id) != null:
		loser_rider = _figure(Riders.for_dragon(loser_def.id), LOSER_RIDER_SPOT, RiderVisual.Pose.COMFORT, "LoserRider")
		# She faces her dragon's lowered head and strokes its neck.
		var to_dragon := LOSER_SPOT + Vector3(-1.9, 0.0, 1.9) - LOSER_RIDER_SPOT
		loser_rider.rotation.y = atan2(-to_dragon.x, -to_dragon.z) - 0.35
	king = _figure(Riders.king(), KING_SPOT, RiderVisual.Pose.SALUTE, "King")
	# The king looks across to the podium.
	king.rotation.y = PI - 0.5
	king.look = 0.6

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 40.0
	camera.far = 8000.0
	# Without the layers of the ring highlights (see RaceScene).
	camera.cull_mask = 0xFFFFF & ~(1 << 1) & ~(1 << 2)
	add_child(camera)
	_move_camera()
	if sound and not Music.audible():
		# Without music a fanfare opens the ceremony; otherwise the victory tune does.
		Sfx.play("fanfare")


## Called when the result banner appears at the right edge of the screen. share = part of the
## screen width it covers. The camera pulls back a little and turns, so that the podium stands in
## the middle of the part of the picture that stays free.
func show_wide(share: float = 0.3) -> void:
	if _panel_at < 0.0:
		_panel_at = time
		_panel_share = clampf(share, 0.0, 0.6)


func _figure(definition: RiderDefinition, spot: Vector3, pose: RiderVisual.Pose, node_name: String) -> RiderVisual:
	var figure := RiderVisual.new()
	add_child(figure)
	figure.setup(definition)
	figure.name = node_name
	figure.position = spot
	figure.set_pose(pose, true)
	return figure


## Height of the winner's hop at a moment in time (0 = standing on the podium).
static func hop_at(t: float) -> float:
	var u := fmod(t, HOP_CYCLE)
	if u < 0.55:
		return HOP_HEIGHT * sin(PI * u / 0.55)
	if u >= 0.62 and u < 1.12:
		return HOP_HEIGHT * 0.75 * sin(PI * (u - 0.62) / 0.5)
	return 0.0


func _process(delta: float) -> void:
	time += delta
	var hop := hop_at(time)
	winner.position = WINNER_SPOT + Vector3(0.0, hop, 0.0)
	winner.jump = clampf(hop / 0.35, 0.0, 1.0)
	# The winner turns to and fro and shows itself off.
	winner.rotation.y = PI + sin(time * 1.3) * 0.28
	if winner_rider != null:
		# The rider is as happy as her dragon and jumps with it (a little later, a little lower).
		var leap := hop_at(maxf(time - 0.12, 0.0)) / HOP_HEIGHT * RIDER_JUMP
		winner_rider.position = WINNER_RIDER_SPOT + Vector3(0.0, leap, 0.0)
		winner_rider.jump = clampf(leap / 0.2, 0.0, 1.0)
	if loser != null:
		# Mostly the loser looks at the ground; every few seconds it glances over at the winner.
		loser.glance = -1.0 if fmod(time, 6.0) > 4.2 else 0.25
	if storm != null:
		storm.advance(delta)
		var left := 1.0 - Thundercloud.wetness_at(time)
		winner.set_soil(winner_soil * left)
		if loser != null:
			loser.set_soil(loser_soil * left)
	_move_camera()
	if sound:
		_next_bang -= delta
		if _next_bang <= 0.0:
			_next_bang = _rng.randf_range(0.7, 1.5)
			Sfx.play("bang", -14.0, _rng.randf_range(0.8, 1.3))


## The camera starts further away and slowly moves in on the podium.
func _move_camera() -> void:
	if Game.opts.has("cam"):
		# Test helper: fixed camera in the coordinates of the ceremony, --cam=x,y,z,targetx,targety,targetz
		var v: PackedFloat64Array = String(Game.opts["cam"]).split_floats(",")
		var from := Vector3(v[0], v[1], v[2])
		camera.transform = Transform3D(Basis.looking_at(Vector3(v[3], v[4], v[5]) - from, Vector3.UP), from)
		return
	var k := smoothstep(0.0, 6.0, time)
	var pos := Vector3(3.2, 4.6, 24.0).lerp(Vector3(1.8, 3.7, 16.5), k)
	var target := Vector3(1.2, 3.0, 0.0)
	if _panel_at >= 0.0:
		var shift := smoothstep(0.0, 2.0, time - _panel_at)
		pos = pos.lerp(Vector3(2.6, 4.3, 21.5), shift)
		# Look past the podium to the right: it then appears left of the middle of the screen.
		var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1920, 1080)
		var half_width := tan(deg_to_rad(camera.fov * 0.5)) * view.x / maxf(view.y, 1.0)
		target.x += shift * _panel_share * half_width * pos.distance_to(target)
	pos.x += sin(time * 0.22) * 1.4
	# Local coordinates: the whole ceremony may be placed and turned anywhere in the world.
	camera.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)


# ---------------------------------------------------------------- Set

func _platform() -> void:
	var stone := MeshKit.new()
	# Floating slab with a rim, rock tapering away below it
	stone.cylinder(Vector3(0, -0.9, 0), Vector3.ZERO, PLATFORM_RADIUS, PLATFORM_RADIUS, 40)
	stone.torus(Vector3(0, -0.05, 0), Basis.IDENTITY, PLATFORM_RADIUS, Vector2(0.35, 0.35), 40, 8)
	stone.cylinder(Vector3(0, -10.0, 0), Vector3(0, -0.9, 0), 1.5, PLATFORM_RADIUS * 0.92, 18, false)
	var slab := stone.attach(self, Mat.surface(1, Color(0.62, 0.6, 0.57), Color(0.42, 0.41, 0.4), 0.5, 0.85, &"ashlar", 1.0))
	slab.name = "Platform"
	# Red carpet from the front edge to the podium
	var carpet := MeshKit.new()
	carpet.box(Vector3(WINNER_SPOT.x, 0.03, 6.2), Vector3(3.0, 0.06, 7.6))
	carpet.attach(self, Mat.std(Color(0.72, 0.06, 0.1), 0.95), false)


func _podium() -> void:
	var white := MeshKit.new()
	var centre := Vector3(WINNER_SPOT.x, PODIUM_HEIGHT * 0.5, 0.0)
	white.box(centre, PODIUM_SIZE)
	# Step at the front
	white.box(Vector3(WINNER_SPOT.x, 0.3, PODIUM_SIZE.z * 0.5 + 0.6), Vector3(PODIUM_SIZE.x * 0.7, 0.6, 1.2))
	var block := white.attach(self, Mat.std(Color(0.94, 0.93, 0.9), 0.55))
	block.name = "Podium"
	var trim := MeshKit.new()
	trim.box(Vector3(WINNER_SPOT.x, PODIUM_HEIGHT - 0.06, 0.0), Vector3(PODIUM_SIZE.x + 0.16, 0.12, PODIUM_SIZE.z + 0.16))
	trim.box(Vector3(WINNER_SPOT.x, 0.08, 0.0), Vector3(PODIUM_SIZE.x + 0.16, 0.16, PODIUM_SIZE.z + 0.16))
	trim.attach(self, DragonDecor.gold())
	# The golden "1"
	var number := TextMesh.new()
	number.text = "1"
	number.font_size = 170
	number.pixel_size = 0.01
	number.depth = 0.08
	var one := MeshInstance3D.new()
	one.name = "Number"
	one.mesh = number
	one.material_override = Mat.std(Color(0.78, 0.08, 0.1), 0.5)
	one.position = Vector3(WINNER_SPOT.x + PODIUM_SIZE.x * 0.33, PODIUM_HEIGHT * 0.5, PODIUM_SIZE.z * 0.5 + 0.05)
	add_child(one)


## Two poles with a line of colored pennants behind the podium.
func _bunting() -> void:
	var wood := MeshKit.new()
	var left := Vector3(-9.2, 0.0, -5.5)
	var right := Vector3(9.2, 0.0, -5.5)
	var height := 8.5
	for base: Vector3 in [left, right]:
		wood.cylinder(base, base + Vector3(0, height, 0), 0.16, 0.11, 8)
		wood.sphere(base + Vector3(0, height + 0.15, 0), Vector3.ONE * 0.24, 6, 8)
	wood.attach(self, Mat.surface(2, Color(0.5, 0.33, 0.18), Color(0.3, 0.19, 0.1), 0.6, 0.85, &"planks", 1.0))
	var flags := MeshKit.new()
	var colors := [Color(0.9, 0.12, 0.15), Color(1.0, 0.8, 0.1), Color(0.15, 0.45, 0.95), Color(0.2, 0.75, 0.3), Color(0.95, 0.45, 0.1)]
	var count := 15
	var prev := Vector3.ZERO
	for i in count + 1:
		var t := float(i) / count
		# The line sags in the middle.
		var p := (left + Vector3(0, height, 0)).lerp(right + Vector3(0, height, 0), t) - Vector3(0, 2.2 * sin(PI * t), 0)
		if i > 0:
			flags.color = Color(0.3, 0.22, 0.15)
			flags.cylinder(prev, p, 0.025, 0.025, 4, false)
			flags.color = colors[i % colors.size()]
			var mid := prev.lerp(p, 0.5)
			flags.tri(prev, p, mid - Vector3(0, 1.15, 0))
		prev = p
	var paint := Mat.std(Color.WHITE, 0.8)
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := flags.attach(self, paint, false)
	line.name = "Bunting"


## Own warm light, so that the ceremony is also bright in night and space worlds.
func _lights() -> void:
	var fill := OmniLight3D.new()
	fill.position = Vector3(2.0, 9.0, 11.0)
	fill.light_color = Color(1.0, 0.9, 0.72)
	fill.light_energy = 1.6
	fill.omni_range = 38.0
	fill.omni_attenuation = 0.8
	add_child(fill)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.95, 0.8)
	spot.light_energy = 2.4
	spot.spot_range = 34.0
	spot.spot_angle = 26.0
	var from := Vector3(WINNER_SPOT.x + 3.0, 13.0, 14.0)
	spot.transform = Transform3D(Basis.looking_at(WINNER_SPOT + Vector3(0, 2.2, 0) - from, Vector3.UP), from)
	add_child(spot)


## A small firework display behind the podium (same shader as on the New Year's Eve track).
func _fireworks() -> void:
	var quad := MeshKit.new()
	quad.color = Color.WHITE
	quad.face(Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(0, 0.5, 0))
	var mesh := quad.commit(Mat.shader("fireworks", {"burst_radius": 6.5, "rise_height": 13.0, "spark_size": 0.34}))
	var colors := [Color(1.0, 0.2, 0.2), Color(0.3, 1.0, 0.35), Color(0.35, 0.55, 1.0), Color(1.0, 0.85, 0.25),
			Color(1.0, 0.35, 0.9), Color(0.3, 1.0, 1.0), Color(1.0, 0.55, 0.15)]
	var bursts := 14
	var sparks := 70
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = bursts * sparks
	var idx := 0
	for b in bursts:
		var centre := Vector3(_rng.randf_range(-17.0, 19.0), _rng.randf_range(6.5, 13.5), _rng.randf_range(-17.0, -8.0))
		var col: Color = colors[_rng.randi() % colors.size()]
		var second: Color = colors[_rng.randi() % colors.size()]
		var period := _rng.randf_range(2.2, 4.2) / 8.0
		var phase := _rng.randf()
		var strength := _rng.randf_range(0.75, 1.25)
		for s in sparks:
			var z := _rng.randf_range(-1.0, 1.0)
			var a := _rng.randf() * TAU
			var r := sqrt(1.0 - z * z)
			var dir := Vector3(r * cos(a), z, r * sin(a)) * strength * _rng.randf_range(0.82, 1.0)
			mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, centre))
			var c := col if s % 3 != 0 else second
			mm.set_instance_color(idx, Color(c.r, c.g, c.b, period))
			mm.set_instance_custom_data(idx, Color(dir.x, dir.y, dir.z, phase))
			idx += 1
	fireworks = MultiMeshInstance3D.new()
	fireworks.name = "Fireworks"
	fireworks.multimesh = mm
	fireworks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fireworks.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	add_child(fireworks)
