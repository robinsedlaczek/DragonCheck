class_name Treat
extends Node3D
## Leckerli in der Luft. Wer hindurchfliegt, bekommt kurz Turbo. Es ist praktisch sofort
## wieder da, damit auch der nachfolgende Drache es bekommt.

const RADIUS := 8.0
## Nach 42 Millisekunden erscheint das Leckerli wieder (Anforderung R-10).
const RESPAWN := 0.042

var offset := 0.0
var lateral := Vector2.ZERO
var available := true

var _model: Node3D
var _timer := 0.0
var _t := 0.0
## Drachen, die gerade im Leckerli stecken. Sie bekommen es erst wieder, wenn sie es
## verlassen haben - sonst gaebe es im Durchflug mehrfach Turbo.
var _inside: Array[Node3D] = []


func setup(model: Node3D) -> void:
	_model = model
	add_child(model)
	_t = randf() * 10.0


## Prueft, ob der Drache das Leckerli jetzt bekommt. Gibt true zurueck, wenn er es frisst.
func try_collect(racer: Node3D) -> bool:
	if racer.position.distance_squared_to(position) >= RADIUS * RADIUS:
		_inside.erase(racer)
		return false
	if not available or _inside.has(racer):
		return false
	_inside.append(racer)
	collect()
	return true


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
			_model.scale = Vector3.ONE * 0.3
	if _model.scale.x < 1.0:
		# Kurzes Aufploppen
		_model.scale = Vector3.ONE * minf(_model.scale.x + delta * 6.0, 1.0)
