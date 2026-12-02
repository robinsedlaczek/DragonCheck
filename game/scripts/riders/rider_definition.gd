class_name RiderDefinition
extends RefCounted
## Look of a figure: one of the two riders or the king. The figures are modeled after a picture
## supplied with the request - in the simplified style of the game.

enum Hair { LONG_STRAIGHT, LONG_WAVY, SHORT_CURLY }
## What the figure carries in its hand.
enum Prop { NONE, STAFF, SWORD }

var id: StringName = &""
var display_name := ""
## Body height in meters.
var height := 1.55
var skin := Color(0.96, 0.8, 0.68)
var hair := Hair.LONG_STRAIGHT
var hair_color := Color(0.9, 0.8, 0.5)
## Clothes: main color of tunic and sleeves, trim, cloak, trousers and boots.
var outfit := Color(0.5, 0.2, 0.6)
var trim := Color(1.0, 0.76, 0.22)
var cloak := Color(0.4, 0.15, 0.5)
var trousers := Color(0.35, 0.24, 0.16)
var boots := Color(0.3, 0.2, 0.12)
var glasses := false
var elf_ears := false
var circlet := false
var beard := false
var crown := false
## Plate armor with shoulder pieces and a fur collar.
var armor := false
## Bow and quiver on the back.
var bow := false
## Color of the gem worn as a pendant (transparent = none).
var pendant := Color(0, 0, 0, 0)
var prop := Prop.NONE
