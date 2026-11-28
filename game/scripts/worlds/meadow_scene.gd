class_name MeadowScene
extends Node3D
## Startbildschirm: die Drachenwiese mit dem Hauptmenue davor.

var world: MeadowWorld
var cam: Camera3D

var _t := 0.0
var _focus := -1
var _look := Vector3(-3.0, 4.0, -8.0)
var _dist := 36.0
var _height := 8.5
var _centre := 0.0


func _ready() -> void:
	world = MeadowWorld.new()
	add_child(world)
	world.build()
	if Game.vr_active:
		VrRig.instance.stand_at(Vector3(2.0, 0.0, 24.0), 0.0)
	else:
		cam = Camera3D.new()
		cam.fov = 50.0
		cam.far = 3000.0
		add_child(cam)
		cam.make_current()
	var ui := Game.ui_layer(self)
	var menu := MainMenu.new()
	menu.focus_changed.connect(_on_focus)
	ui.add_child(menu)
	_move_camera(1.0)


func _on_focus(dragon_index: int) -> void:
	_focus = dragon_index


func _process(delta: float) -> void:
	_t += delta
	_move_camera(minf(delta * 1.6, 1.0))


## Die Kamera pendelt langsam. Wird im Menue ein Drache gewaehlt, faehrt sie zu ihm hin.
func _move_camera(blend: float) -> void:
	if cam == null:
		return
	var want_look := Vector3(-3.0, 4.0, -8.0)
	var want_dist := 36.0
	var want_height := 8.5
	var want_centre := 0.0
	if _focus >= 0 and not world.dragons.is_empty():
		var d := world.dragons[_focus % world.dragons.size()]
		want_look = d.global_position + Vector3(0, 2.6, 0)
		want_dist = 17.0
		want_height = 4.5
		# schraeg von vorn auf den Drachen schauen
		want_centre = d.rotation.y + PI + 0.6
	_look = _look.lerp(want_look, blend)
	_dist = lerpf(_dist, want_dist, blend)
	_height = lerpf(_height, want_height, blend)
	_centre = lerp_angle(_centre, want_centre, blend)
	var ang := _centre + sin(_t * 0.09) * 0.4
	var pos := _look + Vector3(sin(ang) * _dist, _height - _look.y, cos(ang) * _dist)
	pos.y = maxf(pos.y, world.height_at(pos.x, pos.z) + 1.5)
	cam.look_at_from_position(pos, _look)
