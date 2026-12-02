class_name HumanPilot
extends Pilot
## Control by a player (controller or keyboard, see autoload "Players").

var player := 0


func _init(player_index: int) -> void:
	player = player_index


func steer() -> Vector2:
	return Players.steer(player)


func throttle() -> float:
	return Players.throttle(player)


func brake() -> float:
	return Players.brake(player)


func breath() -> bool:
	return Players.breath(player)
