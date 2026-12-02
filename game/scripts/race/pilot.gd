class_name Pilot
extends RefCounted
## Who controls a dragon. Human and AI deliver the same values.


## Duration of the current simulation step; set by the dragon before each query. This way
## the AI opponent reacts equally fast at any frame rate.
var dt := 1.0 / 60.0


## x > 0 = right, y > 0 = climb; each -1..1.
func steer() -> Vector2:
	return Vector2.ZERO


func throttle() -> float:
	return 0.0


func brake() -> float:
	return 0.0


## True while the dragon should breathe fire or ice.
func breath() -> bool:
	return false
