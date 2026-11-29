class_name VrRig
extends Node3D
## VR mode (OpenXR, e.g. Meta Quest 3): the player sits on the back of the dragon.
## Menus and HUDs lie on a panel in the 3D world, because a flat image is not
## visible in the headset.
##
## Start on Windows:  godot --path game --xr-mode on   (Quest via Link / Air Link)
## On the Quest itself OpenXR is enabled in the Android export.

static var instance: VrRig

var origin: XROrigin3D
var camera: XRCamera3D
var left: XRController3D
var right: XRController3D

var _ui_view: SubViewport
var _panel: MeshInstance3D
var _racer: Racer
var _yaw := 0.0
var _nav := Vector2i.ZERO
var _accept := false
var _menu := false


## Turns VR on if a headset is ready. Returns true if VR is active.
static func try_start(host: Node) -> bool:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null:
		return false
	if not xr.is_initialized():
		# Without --xr-mode on (or the Android export) the game stays in normal screen mode.
		if not Game.opts.has("vr") or not xr.initialize():
			return false
	var viewport := host.get_viewport()
	viewport.use_xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	instance = VrRig.new()
	host.add_child(instance)
	print("VR active: ", xr.get_name())
	return true


func _ready() -> void:
	# Run after all other nodes so that the camera follows the dragon without delay.
	process_priority = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	origin = XROrigin3D.new()
	add_child(origin)
	camera = XRCamera3D.new()
	camera.far = 6000.0
	origin.add_child(camera)
	left = XRController3D.new()
	left.tracker = &"left_hand"
	origin.add_child(left)
	right = XRController3D.new()
	right.tracker = &"right_hand"
	origin.add_child(right)

	# Render the user interface into its own image and show it as a panel.
	_ui_view = SubViewport.new()
	_ui_view.size = Vector2i(1920, 1080)
	_ui_view.transparent_bg = true
	_ui_view.disable_3d = true
	_ui_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_ui_view)
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 1.8)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _ui_view.get_texture()
	mat.no_depth_test = true
	mat.render_priority = 10
	quad.material = mat
	_panel = MeshInstance3D.new()
	_panel.mesh = quad
	_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	origin.add_child(_panel)
	_panel.position = Vector3(0, 1.4, -3.0)


## Container for the menus/HUDs of a scene. Is removed again together with the scene.
func ui_container(owner_node: Node) -> Node:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_view.add_child(c)
	owner_node.tree_exiting.connect(c.queue_free)
	return c


## Fixed standpoint (dragon meadow, menu).
func stand_at(pos: Vector3, yaw: float) -> void:
	_racer = null
	origin.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	_panel.position = Vector3(0, 1.5, -3.0)
	_panel.scale = Vector3.ONE


## Fly along on the back of a dragon.
func ride(racer: Racer) -> void:
	_racer = racer
	_yaw = racer.yaw
	# In flight the HUD lies further ahead and is larger, so that it stays at the edge of the field of view.
	_panel.position = Vector3(0, 1.5, -4.5)
	_panel.scale = Vector3.ONE * 1.7
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _input(event: InputEvent) -> void:
	# Pass inputs on to the user interface on the panel.
	_ui_view.push_input(event.duplicate())


func _process(_delta: float) -> void:
	_read_controllers()
	if _racer != null and is_instance_valid(_racer):
		# The seat follows position and flight direction, but not the pitching and rolling of the
		# dragon - this keeps the horizon steady and prevents nausea.
		_yaw = lerp_angle(_yaw, _racer.yaw, 0.2)
		var b := Basis(Vector3.UP, _yaw)
		origin.global_transform = Transform3D(b, _racer.global_position + b * Vector3(0.0, 0.35, 0.1))


func _read_controllers() -> void:
	var stick := Vector2.ZERO
	if left.get_has_tracking_data() or right.get_has_tracking_data():
		stick = left.get_vector2("primary")
		Players.xr_state = {
			"steer": stick,
			"throttle": maxf(right.get_float("trigger"), 1.0 if right.is_button_pressed("ax_button") else 0.0),
			"brake": maxf(left.get_float("trigger"), 1.0 if right.is_button_pressed("by_button") else 0.0),
		}
	# Stick and buttons of the VR controllers also operate the menus.
	var nav := Vector2i(int(signf(stick.x)) if absf(stick.x) > 0.6 else 0, int(signf(stick.y)) if absf(stick.y) > 0.6 else 0)
	if nav != _nav:
		_nav = nav
		if nav.y > 0:
			_send("ui_up")
		elif nav.y < 0:
			_send("ui_down")
		elif nav.x < 0:
			_send("ui_left")
		elif nav.x > 0:
			_send("ui_right")
	var accept := right.is_button_pressed("ax_button") or right.is_button_pressed("trigger_click")
	if accept and not _accept and (get_tree().paused or _racer == null or not is_instance_valid(_racer) or _racer.is_finished()):
		_send("ui_accept")
	_accept = accept
	var menu := left.is_button_pressed("menu_button")
	if menu and not _menu:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		Input.parse_input_event(key)
	_menu = menu


func _send(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
