class_name ChaseCamera
extends Camera3D
## Camera of a player in the race. Four perspectives that the player switches through with RB:
## as the dragon itself, as the rider on its back, close behind the dragon and further behind it.
## The two views from behind follow with a spring; the two views on the dragon sit firmly on it.
## The field of view widens during a boost.

enum View { DRAGON, RIDER, CLOSE, FAR }

## Names of the perspectives as shown to the player.
const VIEW_NAMES := ["Drachenblick", "Reitersicht", "Nah dahinter", "Weit dahinter"]
## Behind the dragon: camera position and point looked at, in the coordinates of the flight direction.
const BEHIND := {
	View.CLOSE: [Vector3(0.0, 3.4, 10.0), Vector3(0.0, 1.6, -14.0)],
	View.FAR: [Vector3(0.0, 5.6, 18.0), Vector3(0.0, 2.2, -16.0)],
}
const BASE_FOV := {View.DRAGON: 84.0, View.RIDER: 76.0, View.CLOSE: 68.0, View.FAR: 68.0}
## Eyes of the rider above the dragon's back, and how far the camera sits in front of the head
## joint in the dragon view (tip of the snout).
const RIDER_EYES := Vector3(0.0, 0.5, 0.1)
const SNOUT := Vector3(0.0, 0.3, -1.45)

var target: Racer
var view: View = View.FAR
## Render layers this camera shows in the views from behind. On the dragon the layer of the
## player's own rider is left out in addition (the camera sits inside her head).
var base_mask := 0xFFFFF

var _pos := Vector3.ZERO
var _ready_once := false
var _switching := 0.0


func _init() -> void:
	process_priority = 10
	fov = 68.0
	near = 0.3
	far = 6000.0


## Switches to the next perspective (after the last one the first follows) and returns it.
func cycle() -> View:
	set_view(((view + 1) % View.size()) as View)
	return view


func set_view(v: View) -> void:
	if v == view:
		return
	view = v
	_switching = 0.35
	_apply_mask()


func view_name() -> String:
	return VIEW_NAMES[view]


## True if the camera sits on the dragon (as the dragon or as the rider).
func on_dragon() -> bool:
	return view == View.DRAGON or view == View.RIDER


func _apply_mask() -> void:
	var mask := base_mask
	if on_dragon() and target != null:
		mask &= ~Racer.rider_layer(target.index)
	cull_mask = mask


## Where the camera wants to be right now: position and the point it looks at.
func wanted() -> Array[Vector3]:
	if on_dragon():
		# Full pitch and yaw of the dragon, but only part of its banking - that is easier on the eyes.
		var b := Basis.from_euler(Vector3(target.pitch, target.yaw, 0.0)) * Basis(Vector3.BACK, target.roll * 0.5)
		var eye: Vector3
		if view == View.DRAGON:
			eye = target.visual.head.global_position + b * SNOUT
		else:
			eye = target.visual.to_global(target.visual.rider_point()) + b * RIDER_EYES
		return [eye, eye + b * Vector3(0.0, -1.2 if view == View.RIDER else 0.0, -30.0)]
	var behind := Basis.from_euler(Vector3(target.pitch * 0.55, target.yaw, 0.0))
	var spot: Array = BEHIND[view]
	return [target.global_position + behind * (spot[0] as Vector3), target.global_position + behind * (spot[1] as Vector3)]


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var want := wanted()
	if not _ready_once:
		_pos = want[0]
		_ready_once = true
		_apply_mask()
	var up := Vector3.UP
	if on_dragon():
		up = (Basis.from_euler(Vector3(target.pitch, target.yaw, 0.0)) * Basis(Vector3.BACK, target.roll * 0.5)).y
	if _switching > 0.0:
		# Glide to the new perspective instead of jumping.
		_switching -= delta
		_pos = _pos.lerp(want[0], 1.0 - exp(-delta * 16.0))
	elif on_dragon():
		_pos = want[0]
	else:
		_pos = _pos.lerp(want[0], 1.0 - exp(-delta * 8.0))
	var shake := Vector3.ZERO
	if target.in_wind:
		shake = Vector3(randf() - 0.5, randf() - 0.5, 0.0) * (0.12 if on_dragon() else 0.35)
	global_position = _pos + global_basis * shake
	if not global_position.is_equal_approx(want[1]):
		look_at(want[1], up)
	var want_fov: float = BASE_FOV[view] + (17.0 if target.boost > 0.0 else 0.0) + clampf((target.speed - 40.0) * 0.25, -4.0, 6.0)
	fov = lerpf(fov, want_fov, minf(delta * 4.0, 1.0))
