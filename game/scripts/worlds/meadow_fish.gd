class_name MeadowFish
extends Node3D
## Ein Fisch im Teich der Drachenwiese. Er zieht Kreise dicht unter der Wasseroberflaeche
## (der Ruecken schaut heraus) und springt ab und zu. Wird er von einem Drachen geschnappt,
## taucht er ab und kommt spaeter wieder.

const WATER_Y := -0.55

var centre := Vector3.ZERO
var radius := 5.0
var speed := 0.5
var angle := 0.0

var _jump := 0.0
var _next_jump := 4.0
var _hidden := 0.0


func setup(pond: Vector3, r: float, color: Color, rng: RandomNumberGenerator) -> void:
	centre = pond
	radius = r
	angle = rng.randf() * TAU
	speed = rng.randf_range(0.35, 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)
	_next_jump = rng.randf_range(2.0, 9.0)
	var k := MeshKit.new()
	# Koerper entlang -z (Schwimmrichtung), Schwanzflosse hinten
	k.sphere(Vector3.ZERO, Vector3(0.22, 0.3, 0.75), 6, 9)
	var m := Mat.std(color, 0.3, 0.1)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.25
	k.attach(self, m)
	var fin := MeshKit.new()
	fin.tri(Vector3(0, 0, 0.6), Vector3(0, 0.38, 1.15), Vector3(0, -0.3, 1.15))
	fin.tri(Vector3(0, 0.28, -0.1), Vector3(0, 0.55, 0.3), Vector3(0, 0.25, 0.35))
	var fm := Mat.std(color.lightened(0.3), 0.4)
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fin.attach(self, fm)
	position = centre + Vector3(cos(angle) * radius, WATER_Y - 0.12, sin(angle) * radius)


func is_catchable() -> bool:
	return _hidden <= 0.0


## Vom Drachen geschnappt: der Fisch verschwindet eine Weile.
func catch_fish() -> void:
	_hidden = 14.0
	visible = false


func _process(delta: float) -> void:
	if _hidden > 0.0:
		_hidden -= delta
		if _hidden <= 0.0:
			visible = true
		return
	angle += speed * delta
	var y := WATER_Y - 0.12
	var pitch := 0.0
	_next_jump -= delta
	if _next_jump <= 0.0:
		_jump = 1.0
		_next_jump = randf_range(5.0, 12.0)
	if _jump > 0.0:
		# Sprung in einem Bogen aus dem Wasser
		_jump = maxf(_jump - delta * 1.1, 0.0)
		var k := 1.0 - _jump
		y += sin(k * PI) * 1.8
		pitch = cos(k * PI) * 0.9
	position = centre + Vector3(cos(angle) * radius, y, sin(angle) * radius)
	# Blick in Schwimmrichtung (Tangente des Kreises)
	var dir := Vector3(-sin(angle), 0, cos(angle)) * signf(speed)
	basis = Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, pitch)
