class_name DragonCharacter
extends Resource
## Character of a dragon. In version 1 data only; the game mechanics (feeding,
## watering, resting, affection) follow in a later version.

@export var personality := ""
@export var favourite_food := ""
@export_multiline var story := ""
## How fast the needs grow (per race), 0..1.
@export_range(0.0, 1.0) var hunger_rate := 0.3
@export_range(0.0, 1.0) var thirst_rate := 0.3
@export_range(0.0, 1.0) var tiredness_rate := 0.3
