extends Node
## Startszene. Uebergibt sofort an den Spielzustand (Autoload "Game").


func _ready() -> void:
	Game.boot(self)
