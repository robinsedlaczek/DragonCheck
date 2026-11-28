class_name Station
extends Node3D
## Ein Ort auf der Drachenwiese, an dem ein Drache etwas tun kann: fressen, trinken, ruhen.
## In Version 1 nutzen die Drachen die Stationen von selbst. Spaeter kann der Spieler sie
## ueber dieselbe Schnittstelle bedienen (fuettern, traenken, schlafen legen).

enum Kind { FEED, DRINK, REST }

var kind: Kind = Kind.FEED
var title := ""
## Wo der Drache steht und wohin er blickt (Weltkoordinaten).
var stand_point := Vector3.ZERO
var look_point := Vector3.ZERO
## Drache, der die Station gerade benutzt.
var occupant: DragonVisual


func setup(station_kind: Kind, station_title: String, stand: Vector3, look: Vector3) -> void:
	kind = station_kind
	title = station_title
	stand_point = stand
	look_point = look
	position = look


## Stellt einen Drachen an die Station, mit Blick zum Ziel.
func place(dragon: DragonVisual) -> void:
	occupant = dragon
	dragon.global_position = stand_point
	var dir := look_point - stand_point
	dragon.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)


## Welches Beduerfnis die Station stillt (Schluessel im Spielstand).
func need_key() -> String:
	match kind:
		Kind.FEED:
			return "hunger"
		Kind.DRINK:
			return "thirst"
	return "tiredness"
