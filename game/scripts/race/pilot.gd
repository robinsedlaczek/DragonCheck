class_name Pilot
extends RefCounted
## Wer einen Drachen steuert. Mensch und Computer liefern dieselben Werte.


## Dauer des aktuellen Rechenschritts; wird vom Drachen vor jeder Abfrage gesetzt. Damit
## reagiert der Computergegner bei jeder Bildrate gleich schnell.
var dt := 1.0 / 60.0


## x > 0 = rechts, y > 0 = steigen; jeweils -1..1.
func steer() -> Vector2:
	return Vector2.ZERO


func throttle() -> float:
	return 0.0


func brake() -> float:
	return 0.0
