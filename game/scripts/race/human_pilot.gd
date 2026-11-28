class_name HumanPilot
extends Pilot
## Steuerung durch einen Spieler (Controller oder Tastatur, siehe Autoload "Players").

var player := 0


func _init(player_index: int) -> void:
	player = player_index


func steer() -> Vector2:
	return Players.steer(player)


func throttle() -> float:
	return Players.throttle(player)


func brake() -> float:
	return Players.brake(player)
