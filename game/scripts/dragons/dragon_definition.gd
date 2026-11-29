class_name DragonDefinition
extends Resource
## Beschreibt einen Drachen vollstaendig ueber Daten. Ein neuer Drache ist eine neue
## .tres-Datei in res://data/dragons/ - das Modell wird daraus zur Laufzeit erzeugt.

enum HornType { NONE, CURVED, ANTLERS }
enum TailTip { PLAIN, SPIKE, FIN }
## RACING: schmaler Rennsattel mit Steigbuegeln. TRAIL: breiter Wandersattel mit Decke und Rolle.
enum SaddleStyle { NONE, RACING, TRAIL }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var sort_order := 0

@export_group("Farben")
@export var body_color := Color(0.6, 0.08, 0.06)
@export var belly_color := Color(0.85, 0.6, 0.35)
@export var dark_color := Color(0.2, 0.02, 0.02)
@export var membrane_color := Color(0.7, 0.2, 0.1)
@export var horn_color := Color(0.12, 0.1, 0.09)
@export var claw_color := Color(0.1, 0.09, 0.08)
@export var eye_color := Color(1.0, 0.75, 0.1)

@export_group("Körperbau")
## Spannweite der Fluegel (1.0 = normal).
@export_range(0.7, 1.5) var wing_span := 1.0
## Fluegeltiefe: kleiner = schlankere Fluegel, groesser = breitere Fluegel.
@export_range(0.7, 1.4) var wing_chord := 1.0
## Dicke der Fluegelknochen in Metern.
@export_range(0.04, 0.16) var wing_bone := 0.08
@export var horn_type: HornType = HornType.CURVED
@export var tail_tip: TailTip = TailTip.PLAIN
## Groesse der Rueckenzacken.
@export_range(0.0, 2.0) var spike_size := 1.0

@export_group("Ausrüstung")
## Sattel passend zur Drachenart. Sattel und Zaumzeug sind aus Leder, nicht bunt.
@export var saddle_style: SaddleStyle = SaddleStyle.RACING
@export var leather_color := Color(0.3, 0.18, 0.1)
## Zaumzeug: schmale Lederriemen am Kopf mit kurzen Zuegeln.
@export var bridle := true

@export_group("Flugwerte")
@export var cruise_speed := 40.0
@export var max_speed := 52.0
@export var acceleration := 14.0
## Wendigkeit in Radiant pro Sekunde.
@export var turn_rate := 1.45
@export var boost_factor := 1.5

@export_group("Charakter")
@export var character: DragonCharacter
