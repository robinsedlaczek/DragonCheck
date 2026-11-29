extends Node
## Start scene. Hands over to the game state (autoload "Game") immediately.


func _ready() -> void:
	Game.boot(self)
