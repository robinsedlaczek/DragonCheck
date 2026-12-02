class_name Showcase
extends Node3D
## Showcase for development: shows all dragons in flight and standing.
## Start: godot --path game -- --showcase [--view=front|side|top|back] [--riders[=pose]]


func _ready() -> void:
	SkyKit.apply(self, {
		"sky": {"cloud_cover": 0.45},
		"sun_dir": Vector3(0.5, 0.7, 0.6),
		"sun_energy": 1.6,
		"fog_density": 0.0002,
	})
	var ground := MeshKit.new()
	ground.face(Vector3.ZERO, Vector3(60, 0, 0), Vector3(0, 0, -60))
	ground.attach(self, Mat.surface(0, Color(0.25, 0.42, 0.16), Color(0.35, 0.5, 0.2), 0.3))

	var defs := DragonRegistry.all()
	for i in defs.size():
		var x := (float(i) - (defs.size() - 1) * 0.5) * 15.0
		var fly := DragonVisual.new()
		add_child(fly)
		fly.setup(defs[i])
		fly.set_pose(DragonVisual.Pose.FLY)
		fly.position = Vector3(x, 7.5, 0)
		var stand := DragonVisual.new()
		add_child(stand)
		stand.setup(defs[i])
		stand.set_pose(DragonVisual.Pose.STAND)
		stand.position = Vector3(x, 0, 0)
		if Game.opts.has("eat"):
			stand.eat = 1.0
		if Game.opts.has("sleep"):
			stand.sleep = 1.0
		if Game.opts.has("walk"):
			stand.walk = 1.0
			stand.walk_phase = float(Game.opts["walk"])

	if Game.opts.has("riders"):
		# The three figures in a row: --riders[=stand|talk|walk|ride|cheer|comfort|salute]
		var poses := {"talk": RiderVisual.Pose.TALK, "walk": RiderVisual.Pose.WALK, "ride": RiderVisual.Pose.RIDE,
			"cheer": RiderVisual.Pose.CHEER, "comfort": RiderVisual.Pose.COMFORT, "salute": RiderVisual.Pose.SALUTE}
		var figures := Riders.all()
		for i in figures.size():
			var figure := RiderVisual.new()
			add_child(figure)
			figure.setup(figures[i])
			figure.position = Vector3((float(i) - (figures.size() - 1) * 0.5) * 2.2, 0.0, -9.0)
			figure.walk_phase = 0.9
			figure.set_pose(poses.get(String(Game.opts["riders"]), RiderVisual.Pose.STAND), true)

	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var view: String = Game.opts.get("view", "front")
	match view:
		"side":
			cam.look_at_from_position(Vector3(26, 5, 0), Vector3(0, 4, 0))
		"top":
			cam.look_at_from_position(Vector3(0, 30, 9), Vector3(0, 4, 0))
		"back":
			cam.look_at_from_position(Vector3(4, 9, 24), Vector3(0, 4, 0))
		"close":
			cam.look_at_from_position(Vector3(-4.5, 3.2, -8.5), Vector3(-7.5, 2.4, -2.5))
		"close2":
			cam.look_at_from_position(Vector3(10.5, 3.2, -8.5), Vector3(7.5, 2.4, -2.5))
		_:
			cam.look_at_from_position(Vector3(-6, 6, -24), Vector3(0, 4, 0))
	if Game.opts.has("cam"):
		# Free camera: --cam=x,y,z,targetx,targety,targetz
		var v: PackedFloat64Array = String(Game.opts["cam"]).split_floats(",")
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
	cam.make_current()
