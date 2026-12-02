class_name Riders
extends RefCounted
## The figures of the game: the rider of each dragon and the king, who is the game master.

const KING := &"king"

static var _defs: Dictionary = {}


## The rider that belongs to a dragon (null if the dragon has none).
static func for_dragon(dragon_id: StringName) -> RiderDefinition:
	_build()
	match dragon_id:
		&"ember":
			return _defs[&"mage"]
		&"azur":
			return _defs[&"elf"]
	return null


static func king() -> RiderDefinition:
	_build()
	return _defs[KING]


static func by_id(id: StringName) -> RiderDefinition:
	_build()
	return _defs.get(id)


static func all() -> Array[RiderDefinition]:
	_build()
	var out: Array[RiderDefinition] = []
	for id: StringName in _defs:
		out.append(_defs[id])
	return out


static func _build() -> void:
	if not _defs.is_empty():
		return
	# Rider of Glut: long wavy brown hair, glasses, purple robe with golden trim, purple cloak,
	# a pendant with a purple gem, and a staff with a glowing orb.
	var mage := RiderDefinition.new()
	mage.id = &"mage"
	mage.display_name = "Reiterin von Glut"
	mage.height = 1.58
	mage.hair = RiderDefinition.Hair.LONG_WAVY
	mage.hair_color = Color(0.45, 0.29, 0.15)
	mage.outfit = Color(0.4, 0.14, 0.5)
	mage.trim = Color(0.95, 0.72, 0.25)
	mage.cloak = Color(0.3, 0.09, 0.4)
	mage.trousers = Color(0.33, 0.13, 0.4)
	mage.boots = Color(0.36, 0.24, 0.14)
	mage.glasses = true
	mage.pendant = Color(0.7, 0.3, 1.0)
	mage.prop = RiderDefinition.Prop.STAFF
	_defs[mage.id] = mage

	# Rider of Azur: long straight blond hair, pointed ears, a golden circlet, a cream and
	# golden dress with a long cape, brown trousers, golden boots, bow and quiver.
	var elf := RiderDefinition.new()
	elf.id = &"elf"
	elf.display_name = "Reiterin von Azur"
	elf.height = 1.5
	elf.hair = RiderDefinition.Hair.LONG_STRAIGHT
	elf.hair_color = Color(0.93, 0.8, 0.5)
	elf.outfit = Color(0.9, 0.82, 0.62)
	elf.trim = Color(0.95, 0.74, 0.25)
	elf.cloak = Color(0.86, 0.78, 0.6)
	elf.trousers = Color(0.42, 0.3, 0.2)
	elf.boots = Color(0.72, 0.56, 0.24)
	elf.elf_ears = true
	elf.circlet = true
	elf.bow = true
	_defs[elf.id] = elf

	# King and game master: gray curly hair, beard, glasses, blue and golden armor, fur collar,
	# blue cloak, a large sword with glowing runes - and a small crown.
	var king_def := RiderDefinition.new()
	king_def.id = KING
	king_def.display_name = "König"
	king_def.height = 1.86
	king_def.hair = RiderDefinition.Hair.SHORT_CURLY
	king_def.hair_color = Color(0.62, 0.62, 0.64)
	king_def.outfit = Color(0.12, 0.2, 0.5)
	king_def.trim = Color(0.95, 0.74, 0.25)
	king_def.cloak = Color(0.08, 0.14, 0.42)
	king_def.trousers = Color(0.12, 0.14, 0.22)
	king_def.boots = Color(0.2, 0.18, 0.2)
	king_def.glasses = true
	king_def.beard = true
	king_def.crown = true
	king_def.armor = true
	king_def.prop = RiderDefinition.Prop.SWORD
	_defs[king_def.id] = king_def
