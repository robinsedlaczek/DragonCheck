class_name Station
extends Node3D
## A place on the dragon meadow where a dragon can do something: eat, drink, rest.
## In version 1 the dragons use the stations on their own. Later the player can operate them
## through the same interface (feed, water, put to sleep).

enum Kind { FEED, DRINK, REST, STABLE, ROOF }

var kind: Kind = Kind.FEED
var title := ""
## Where the dragon stands and where it looks (world coordinates).
var stand_point := Vector3.ZERO
var look_point := Vector3.ZERO
## Dragon currently using the station.
var occupant: Node3D


func setup(station_kind: Kind, station_title: String, stand: Vector3, look: Vector3) -> void:
	kind = station_kind
	title = station_title
	stand_point = stand
	look_point = look
	position = look


## Which need the station satisfies (key in the savegame).
func need_key() -> String:
	match kind:
		Kind.FEED:
			return "hunger"
		Kind.DRINK:
			return "thirst"
	return "tiredness"
