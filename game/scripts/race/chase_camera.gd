class_name ChaseCamera
extends Camera3D
## Chase camera behind a dragon. Follows with a spring and widens the field of view during boost.

var target: Racer

var _pos := Vector3.ZERO
var _ready_once := false


func _init() -> void:
	process_priority = 10
	fov = 68.0
	near = 0.3
	far = 6000.0


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var b := Basis.from_euler(Vector3(target.pitch * 0.55, target.yaw, 0.0))
	var want := target.global_position + b * Vector3(0.0, 5.6, 18.0)
	if not _ready_once:
		_pos = want
		_ready_once = true
	_pos = _pos.lerp(want, 1.0 - exp(-delta * 8.0))
	var shake := Vector3.ZERO
	if target.in_wind:
		shake = Vector3(randf() - 0.5, randf() - 0.5, 0.0) * 0.35
	global_position = _pos + b * shake
	look_at(target.global_position + b * Vector3(0.0, 2.2, -16.0), Vector3.UP)
	var want_fov := 68.0 + (17.0 if target.boost > 0.0 else 0.0) + clampf((target.speed - 40.0) * 0.25, -4.0, 6.0)
	fov = lerpf(fov, want_fov, minf(delta * 4.0, 1.0))
