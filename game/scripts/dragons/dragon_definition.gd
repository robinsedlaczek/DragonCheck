class_name DragonDefinition
extends Resource
## Describes a dragon entirely through data. A new dragon is a new
## .tres file in res://data/dragons/ - the model is generated from it at runtime.

enum HornType { NONE, CURVED, ANTLERS }
enum TailTip { PLAIN, SPIKE, FIN }
## RACING: narrow racing saddle with stirrups. TRAIL: wide trail saddle with blanket and roll.
enum SaddleStyle { NONE, RACING, TRAIL }
## What the dragon breathes in a race.
enum BreathKind { FIRE, ICE }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var sort_order := 0

@export_group("Colors")
@export var body_color := Color(0.6, 0.08, 0.06)
@export var belly_color := Color(0.85, 0.6, 0.35)
@export var dark_color := Color(0.2, 0.02, 0.02)
@export var membrane_color := Color(0.7, 0.2, 0.1)
@export var horn_color := Color(0.12, 0.1, 0.09)
@export var claw_color := Color(0.1, 0.09, 0.08)
@export var eye_color := Color(1.0, 0.75, 0.1)

@export_group("Body")
## Wing span (1.0 = normal).
@export_range(0.7, 1.5) var wing_span := 1.0
## Wing chord: smaller = slimmer wings, larger = broader wings.
@export_range(0.7, 1.4) var wing_chord := 1.0
## Thickness of the wing bones in meters.
@export_range(0.04, 0.16) var wing_bone := 0.08
@export var horn_type: HornType = HornType.CURVED
@export var tail_tip: TailTip = TailTip.PLAIN
## Size of the back spikes.
@export_range(0.0, 2.0) var spike_size := 1.0

@export_group("Gear")
## Saddle matching the dragon species. Saddle and bridle are made of leather, not colorful.
@export var saddle_style: SaddleStyle = SaddleStyle.RACING
@export var leather_color := Color(0.3, 0.18, 0.1)
## Bridle: narrow leather straps on the head with short reins.
@export var bridle := true
@export var breath: BreathKind = BreathKind.FIRE

@export_group("Flight")
## Speed without throttle, in m/s.
@export var cruise_speed := 40.0
## Base value of the top speed; see top_speed().
@export var max_speed := 52.0
## Acceleration in m/s² without throttle; under throttle the dragon accelerates faster.
@export var acceleration := 14.0
## Agility in radians per second.
@export var turn_rate := 1.45
@export var boost_factor := 1.5


## Speed at full throttle in m/s. (Up to version 1.6 only a treat gave this speed.)
func top_speed() -> float:
	return max_speed * boost_factor

@export_group("Character")
@export var character: DragonCharacter
