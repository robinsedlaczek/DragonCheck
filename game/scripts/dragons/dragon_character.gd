class_name DragonCharacter
extends Resource
## Charakter eines Drachen. In Version 1 nur Daten; die Spielmechanik (Fuettern,
## Traenken, Ausruhen, Zuneigung) folgt in einer spaeteren Version.

@export var personality := ""
@export var favourite_food := ""
@export_multiline var story := ""
## Wie schnell die Beduerfnisse wachsen (pro Rennen), 0..1.
@export_range(0.0, 1.0) var hunger_rate := 0.3
@export_range(0.0, 1.0) var thirst_rate := 0.3
@export_range(0.0, 1.0) var tiredness_rate := 0.3
