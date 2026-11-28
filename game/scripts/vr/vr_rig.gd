class_name VrRig
extends Node3D
## VR-Modus (OpenXR, z. B. Meta Quest 3): Der Spieler sitzt auf dem Ruecken des Drachen.
## Menues und Anzeigen liegen auf einer Tafel in der 3D-Welt, weil ein flaches Bild im
## Headset nicht sichtbar ist.
##
## Start auf Windows:  godot --path game --xr-mode on   (Quest ueber Link / Air Link)
## Auf der Quest selbst ist OpenXR im Android-Export eingeschaltet.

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


## Schaltet VR ein, wenn ein Headset bereitsteht. Gibt true zurueck, wenn VR aktiv ist.
static func try_start(host: Node) -> bool:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null:
		return false
	if not xr.is_initialized():
		# Ohne --xr-mode on (bzw. Android-Export) bleibt das Spiel im normalen Bildschirmmodus.
		if not Game.opts.has("vr") or not xr.initialize():
			return false
	var viewport := host.get_viewport()
	viewport.use_xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	instance = VrRig.new()
	host.add_child(instance)
	print("VR aktiv: ", xr.get_name())
	return true


func _ready() -> void:
	# Nach allen anderen Knoten laufen, damit die Kamera dem Drachen ohne Verzoegerung folgt.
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

	# Bedienoberflaeche in ein eigenes Bild rendern und als Tafel anzeigen.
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


## Behaelter fuer Menues/Anzeigen einer Szene. Wird mit der Szene wieder entfernt.
func ui_container(owner_node: Node) -> Node:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_view.add_child(c)
	owner_node.tree_exiting.connect(c.queue_free)
	return c


## Fester Standpunkt (Drachenwiese, Menue).
func stand_at(pos: Vector3, yaw: float) -> void:
	_racer = null
	origin.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	_panel.position = Vector3(0, 1.5, -3.0)
	_panel.scale = Vector3.ONE


## Auf dem Ruecken eines Drachen mitfliegen.
func ride(racer: Racer) -> void:
	_racer = racer
	_yaw = racer.yaw
	# Die Anzeige liegt im Flug weiter vorn und ist groesser, damit sie am Rand des Blickfelds bleibt.
	_panel.position = Vector3(0, 1.5, -4.5)
	_panel.scale = Vector3.ONE * 1.7
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _input(event: InputEvent) -> void:
	# Eingaben an die Bedienoberflaeche auf der Tafel weiterreichen.
	_ui_view.push_input(event.duplicate())


func _process(_delta: float) -> void:
	_read_controllers()
	if _racer != null and is_instance_valid(_racer):
		# Der Sitz folgt Position und Flugrichtung, aber nicht dem Nicken und Rollen des
		# Drachen - das haelt den Horizont ruhig und beugt Uebelkeit vor.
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
	# Stick und Tasten der VR-Controller bedienen auch die Menues.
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
