class_name Licenses
extends RefCounted
## The components from others that the game contains, and their license texts: the credit for
## the recorded instruments of the music, for the photographed surfaces and for the recorded
## sounds, the license of the
## Godot engine, and the licenses of everything built into the engine. The engine itself knows which components it contains, so
## the text always fits the engine version the game is built with.
##
## The same text is shown in the game (settings, "Lizenzen", German headings) and written to
## THIRD-PARTY-LICENSES.txt (tools/write-licenses.sh, English headings). The license texts
## themselves are always in their original wording.

const RULE_WIDTH := 78

## The recorded instruments the music is played with.
const MUSIC_CREDIT := [
	"VSCO 2: Community Edition",
	"Versilian Studios LLC / Sam Gossner",
	"http://vis.versilstudios.net/vsco-community.html",
	"https://github.com/sgossner/VSCO-2-CE",
	"CC0 1.0 Universal",
	"https://creativecommons.org/publicdomain/zero/1.0/",
]

## Where the terms of the two collections of surfaces are written down.
const SURFACE_TERMS := {
	"Poly Haven": "https://polyhaven.com/license",
	"ambientCG": "https://docs.ambientcg.com/license/",
}


## Where the terms of the collection of sounds are written down.
const SOUND_TERMS := {
	"Freesound": "https://freesound.org/help/faq/#licenses",
}
const SOUND_SOURCES := "res://sounds/sources.json"

static var _sounds: Dictionary = {}


## The recorded sounds of the game (res://sounds/sources.json): name -> where it comes from and
## which files belong to it.
static func sounds() -> Dictionary:
	if _sounds.is_empty() and FileAccess.file_exists(SOUND_SOURCES):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOUND_SOURCES))
		if parsed is Dictionary:
			_sounds = parsed
	return _sounds


## The lines that credit the recorded sounds, sorted by name.
static func sound_credits(german: bool = false) -> PackedStringArray:
	var lines := PackedStringArray()
	var names := sounds().keys()
	names.sort()
	for sound: String in names:
		var entry: Dictionary = sounds()[sound]
		lines.append("\"%s\" - %s %s, %s" % [entry.get("title", sound), "von" if german else "by", entry.get("author", ""), entry.get("source", "")])
		lines.append("    %s" % entry.get("page", ""))
	return lines


## The lines that credit the surfaces from others (game/textures/sources.json), sorted by name.
static func surface_credits(german: bool = false) -> PackedStringArray:
	var lines := PackedStringArray()
	var photos := Mat.photos()
	var names := photos.keys()
	names.sort()
	for surface: String in names:
		var entry: Dictionary = photos[surface]
		var authors := ", ".join(PackedStringArray(entry.get("authors", [])))
		var source := String(entry.get("source", ""))
		var from := source if authors == source else "%s, %s" % [authors, source]
		lines.append("%s - %s %s" % [entry.get("title", surface), "von" if german else "by", from])
		lines.append("    %s" % entry.get("page", ""))
	return lines


## The complete text. german = headings and explanations for the players.
static func text(german: bool = false) -> String:
	var lines := PackedStringArray()
	if german:
		lines.append("DragonCheck enthält Bestandteile anderer. Hier stehen sie mit ihren Lizenzen.")
		lines.append("Die Lizenztexte selbst sind im englischen Original wiedergegeben.")
	else:
		lines.append("DragonCheck - components from others and their licenses")
		lines.append("")
		lines.append("This file belongs to every copy of the game that is passed on.")
		lines.append("It is written by tools/write-licenses.sh; do not edit it by hand.")
	_heading(lines, "Musik" if german else "Music")
	if german:
		lines.append("Die Instrumente der Musik sind Aufnahmen aus der")
		lines.append("%s von %s," % [MUSIC_CREDIT[0], MUSIC_CREDIT[1]])
	else:
		lines.append("The instruments of the music are recordings from the")
		lines.append("%s by %s," % [MUSIC_CREDIT[0], MUSIC_CREDIT[1]])
	lines.append(MUSIC_CREDIT[2])
	lines.append(MUSIC_CREDIT[3])
	if german:
		lines.append("freigegeben unter %s (Verzicht auf alle Rechte)," % MUSIC_CREDIT[4])
	else:
		lines.append("released under %s (public domain dedication)," % MUSIC_CREDIT[4])
	lines.append(MUSIC_CREDIT[5])
	if not Mat.photos().is_empty():
		_heading(lines, "Oberflächen" if german else "Surfaces")
		if german:
			lines.append("Die Oberflächen von Boden, Fels, Mauern, Holz und Dächern stammen von")
			lines.append("Poly Haven und ambientCG, freigegeben unter CC0 1.0 Universal")
			lines.append("(Verzicht auf alle Rechte):")
		else:
			lines.append("The surfaces of ground, rock, walls, wood and roofs come from")
			lines.append("Poly Haven and ambientCG, released under CC0 1.0 Universal")
			lines.append("(public domain dedication):")
		lines.append("")
		lines.append_array(surface_credits(german))
		lines.append("")
		for source: String in SURFACE_TERMS:
			lines.append("%s: %s" % [source, SURFACE_TERMS[source]])
		lines.append(MUSIC_CREDIT[5])
	if not sounds().is_empty():
		_heading(lines, "Geräusche" if german else "Sounds")
		if german:
			lines.append("Die Rufe der Tiere und das Heulen des Windes sind Aufnahmen von Freesound,")
			lines.append("freigegeben unter CC0 1.0 Universal (Verzicht auf alle Rechte):")
		else:
			lines.append("The calls of the animals and the howling of the wind are recordings from")
			lines.append("Freesound, released under CC0 1.0 Universal (public domain dedication):")
		lines.append("")
		lines.append_array(sound_credits(german))
		lines.append("")
		for source: String in SOUND_TERMS:
			lines.append("%s: %s" % [source, SOUND_TERMS[source]])
		lines.append(MUSIC_CREDIT[5])
	_heading(lines, "Spiel-Engine" if german else "Engine")
	if german:
		lines.append("Dieses Spiel verwendet die Godot Engine unter folgender Lizenz:")
	else:
		lines.append("This game uses Godot Engine, available under the following license:")
	lines.append("")
	lines.append("Godot Engine %s" % Engine.get_version_info()["string"])
	lines.append("https://godotengine.org")
	lines.append("")
	lines.append(Engine.get_license_text())
	_heading(lines, "In die Godot Engine eingebaute Bestandteile" if german else "Components built into the Godot Engine", false)
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(String(component["name"]))
		for part: Dictionary in component["parts"]:
			for copyright: String in part["copyright"]:
				lines.append("    (c) %s" % copyright)
			lines.append("    %s: %s" % ["Lizenz" if german else "License", part["license"]])
	_heading(lines, "Lizenztexte" if german else "License texts", false)
	var texts := Engine.get_license_info()
	var names := texts.keys()
	names.sort()
	for name: String in names:
		lines.append("")
		lines.append("-".repeat(RULE_WIDTH))
		lines.append(name)
		lines.append("-".repeat(RULE_WIDTH))
		lines.append(String(texts[name]))
	return "\n".join(lines) + "\n"


## Writes the text with English headings to a file. Returns true if that worked.
static func write(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text(false))
	file.close()
	return true


## How many components and license texts the engine lists (for messages).
static func counts() -> Vector2i:
	return Vector2i(Engine.get_copyright_info().size(), Engine.get_license_info().size())


static func _heading(lines: PackedStringArray, title: String, blank_after: bool = true) -> void:
	lines.append("")
	lines.append("=".repeat(RULE_WIDTH))
	lines.append(title)
	lines.append("=".repeat(RULE_WIDTH))
	if blank_after:
		lines.append("")
