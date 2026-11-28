class_name Treat
extends Node3D
## Leckerli in der Luft. Wer hindurchfliegt, bekommt kurz Turbo. Erscheint nach einer Weile wieder.

const RADIUS := 8.0
const RESPAWN := 6.0

var offset := 0.0
var lateral := Vector2.ZERO
var available := true

var _model: Node3D
var _timer := 0.0
var _t := 0.0


func setup(model: Node3D) -> void:
	_model = model
	add_child(model)
	_t = randf() * 10.0


func collect() -> void:
	available = false
	_timer = RESPAWN
	_model.visible = false


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 1.6
	_model.position.y = sin(_t * 2.0) * 0.7
	if not available:
		_timer -= delta
		if _timer <= 0.0:
			available = true
			_model.visible = true
			_model.scale = Vector3.ONE * 0.05
	if _model.scale.x < 1.0:
		_model.scale = Vector3.ONE * minf(_model.scale.x + delta * 3.0, 1.0)
