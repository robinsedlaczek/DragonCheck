class_name Thundercloud
extends Node3D
## The thundercloud of the victory ceremony after a race in Taubenstadt: it drifts in above the
## dragons, rains them clean, flashes and thunders a few times and drifts on.
##
## The node lives in the coordinates of the ceremony; `time` is the time of the ceremony.

## Seconds of the ceremony: the cloud drifts in, it rains, the cloud drifts away.
const ARRIVE_FROM := 0.3
const ARRIVE_TO := 1.8
const RAIN_FROM := 1.6
const RAIN_TO := 6.0
const LEAVE_FROM := 6.4
const LEAVE_SECONDS := 3.0
## The dragons are clean a little before the rain ends.
const CLEAN_AT := 5.4
const FLASHES: Array[float] = [2.2, 3.9, 5.2]
const FLASH_SECONDS := 0.35
## Where the cloud hangs (above podium and loser), where it comes from and where it goes.
const PLACE := Vector3(1.6, 8.8, 0.4)
const FROM := Vector3(-34.0, 12.0, -6.0)
const TO := Vector3(38.0, 13.0, -8.0)
const HALF_SIZE := Vector3(8.5, 1.4, 4.2)

var time := 0.0
var sound := true
var rain: CPUParticles3D
var flash: OmniLight3D
var cloud: MeshInstance3D
## How many thunderclaps have sounded (for tests).
var claps := 0

var _rain_sounded := false


func _ready() -> void:
	name = "Thundercloud"
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var puffs := MeshKit.new()
	for i in 26:
		var at := Vector3(rng.randf_range(-1.0, 1.0) * HALF_SIZE.x, rng.randf_range(-0.3, 1.0) * HALF_SIZE.y, rng.randf_range(-1.0, 1.0) * HALF_SIZE.z)
		# Flat below, piled up above; smaller towards the ends.
		var size := lerpf(3.4, 1.6, absf(at.x) / HALF_SIZE.x) * rng.randf_range(0.8, 1.2)
		puffs.sphere(at, Vector3(size, size * 0.62, size * 0.9), 8, 12)
	var dark := Mat.std(Color(0.2, 0.21, 0.26), 1.0)
	cloud = puffs.attach(self, dark, false)
	cloud.name = "Cloud"
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var drop := BoxMesh.new()
	drop.size = Vector3(0.035, 0.7, 0.035)
	var water := StandardMaterial3D.new()
	water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	water.albedo_color = Color(0.72, 0.82, 1.0, 0.55)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = water
	rain = CPUParticles3D.new()
	rain.name = "Rain"
	rain.mesh = drop
	rain.amount = 520
	rain.lifetime = 0.52
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(HALF_SIZE.x * 0.92, 0.2, HALF_SIZE.z * 0.9)
	rain.direction = Vector3(0.06, -1.0, 0.0)
	rain.spread = 1.5
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 17.0
	rain.initial_velocity_max = 20.0
	rain.emitting = false
	rain.position = Vector3(0.0, -0.6, 0.0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

	flash = OmniLight3D.new()
	flash.name = "Flash"
	flash.light_color = Color(0.8, 0.86, 1.0)
	flash.light_energy = 0.0
	flash.omni_range = 45.0
	flash.omni_attenuation = 0.6
	flash.position = Vector3(0.0, -1.5, 3.0)
	add_child(flash)
	advance(0.0)


## How far the dragons are washed at a moment of the ceremony: 0 = as dirty as they came,
## 1 = clean.
static func wetness_at(t: float) -> float:
	return smoothstep(RAIN_FROM + 0.4, CLEAN_AT, t)


static func raining_at(t: float) -> bool:
	return t >= RAIN_FROM and t < RAIN_TO


## How bright the lightning is at a moment (0 = none): two quick flickers per flash.
static func flash_at(t: float) -> float:
	for at in FLASHES:
		var u := (t - at) / FLASH_SECONDS
		if u >= 0.0 and u < 1.0:
			return (1.0 - u) * (0.45 + 0.55 * absf(sin(u * PI * 2.5)))
	return 0.0


static func place_at(t: float) -> Vector3:
	if t < LEAVE_FROM:
		return FROM.lerp(PLACE, smoothstep(ARRIVE_FROM, ARRIVE_TO, t))
	return PLACE.lerp(TO, smoothstep(0.0, 1.0, (t - LEAVE_FROM) / LEAVE_SECONDS))


## Moves the cloud on by delta seconds (called by the ceremony).
func advance(delta: float) -> void:
	var before := time
	time += delta
	position = place_at(time)
	visible = time < LEAVE_FROM + LEAVE_SECONDS
	rain.emitting = raining_at(time)
	flash.light_energy = flash_at(time) * 9.0
	if raining_at(time) and not _rain_sounded:
		_rain_sounded = true
		if sound:
			Sfx.play("rain", -7.0)
	for at in FLASHES:
		if before < at and time >= at:
			claps += 1
			if sound:
				Sfx.play("thunder", -3.0, 0.85 + 0.1 * claps)
