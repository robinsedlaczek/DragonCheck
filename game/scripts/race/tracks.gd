class_name Tracks
extends RefCounted
## List of all race tracks.

static var _all: Array[TrackDefinition] = []


static func all() -> Array[TrackDefinition]:
	if _all.is_empty():
		_all = [_medieval(), _scifi(), _berlin(), _silvester(), _volcano(), _clouds(), _deathstar(), _pigeons(), _ice(), _saturn()]
	return _all


## Random track for a race.
static func random_id() -> StringName:
	var list := all()
	return list[randi() % list.size()].id


static func by_id(id: StringName) -> TrackDefinition:
	for t in all():
		if t.id == id:
			return t
	return all()[0]


static func index_of(id: StringName) -> int:
	var list := all()
	for i in list.size():
		if list[i].id == id:
			return i
	return 0


static func _medieval() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"medieval"
	t.display_name = "Burg Drachenfels"
	t.theme = "Mittelalter"
	t.color = Color(1.0, 0.72, 0.3)
	t.description = "Mittelalter: Durch das Drachentor in den Burghof, zweimal um den Bergfried, an den Mauern entlang und über das Dorf zurück."
	t.world_script = load("res://scripts/worlds/medieval_world.gd")
	t.laps = 3
	# The castle is the track (walls 96 m from the middle, the keep in the middle, north is -z):
	# through the Drachentor in the south wall into the courtyard, low around the keep, climbing
	# around it once more, out over the north wall, outside along the west wall and in a wide
	# turn over the village back to the gate. Passes over the same place lie 44 m apart or more.
	t.points([
		[0, 84, 228], [0, 82, 150], [-6, 80, 78],
		[-48, 80, 34], [-60, 80, -18], [-36, 81, -58], [18, 85, -62],
		[58, 94, -30], [58, 106, 22], [26, 119, 54], [-22, 129, 50],
		[-50, 135, 14], [-50, 136, -40], [-58, 128, -110],
		[-112, 112, -158], [-166, 96, -120], [-150, 88, -40], [-140, 84, 40],
		[-146, 82, 110], [-142, 82, 190], [-116, 83, 262], [-62, 84, 296], [-14, 85, 282],
	])
	t.treats = [
		[0.05, 0, 0],
		[0.20, 9, 3],
		[0.36, -8, 4],
		[0.52, 6, 5],
		[0.68, -9, 2],
		[0.85, 0, -6],
	]
	t.winds = [
		[0.12, -9, 0, 11, 60],
		[0.28, 8, 3, 11, 60],
		[0.44, 9, 3, 11, 70],
		[0.60, -8, 2, 11, 70],
		[0.76, 9, 0, 12, 80],
		[0.92, -9, -2, 11, 70],
	]
	return t


static func _scifi() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"scifi"
	t.display_name = "Neonstadt Orbit 7"
	t.theme = "Science-Fiction"
	t.color = Color(0.3, 0.9, 1.0)
	t.description = "Science-Fiction: Durch die Häuserschluchten einer Stadt der Zukunft, vorbei am Zentralturm."
	t.world_script = load("res://scripts/worlds/scifi_world.gd")
	t.laps = 3
	t.ring([
		[0, 250, 150], [26, 215, 185], [52, 170, 160], [80, 215, 110],
		[108, 268, 95], [138, 240, 130], [166, 190, 175], [196, 228, 205],
		[226, 270, 170], [256, 232, 120], [286, 182, 100], [318, 226, 120],
	], 1.1)
	t.treats = [
		[0.05, 0, 0],
		[0.18, -9, 4],
		[0.31, 8, -3],
		[0.46, -7, 0],
		[0.60, 0, 6],
		[0.74, 9, -2],
	]
	t.winds = [
		[0.12, 9, 0, 11, 70],
		[0.24, -8, 3, 11, 70],
		[0.39, 8, 2, 12, 80],
		[0.53, -9, -2, 11, 70],
		[0.68, -8, 0, 11, 75],
		[0.80, 9, 3, 11, 70],
		[0.94, -8, -3, 11, 70],
	]
	return t


static func _berlin() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"berlin"
	t.display_name = "Berlin"
	t.theme = "Hauptstadt"
	t.color = Color(1.0, 0.86, 0.2)
	t.description = "Über das Brandenburger Tor, Unter den Linden zum Dom, um den Fernsehturm, an der Spree zurück über den Reichstag und um die Siegessäule."
	t.world_script = load("res://scripts/worlds/berlin_world.gd")
	t.laps = 1
	# A long course from west to east and back (north = -z).
	t.points([
		[-330, 74, 0], [-150, 78, 0], [0, 82, 0], [240, 84, 0], [470, 88, 10],
		[640, 104, 45], [820, 150, 62], [960, 195, 55], [1062, 212, 0], [1060, 215, -82],
		[980, 212, -132], [880, 186, -150], [720, 132, -188], [520, 102, -232], [300, 92, -252],
		[160, 90, -216], [60, 88, -170], [-80, 82, -150], [-300, 78, -150], [-560, 78, -122],
		[-740, 82, -96], [-884, 86, -46], [-904, 86, 30], [-832, 84, 86], [-720, 80, 70],
		[-560, 76, 26],
	])
	t.treats = [
		[0.05, 0, 0], [0.16, 8, 3], [0.27, -8, 0], [0.37, 0, 6], [0.47, 8, -3],
		[0.57, -8, 2], [0.67, 0, -5], [0.78, 9, 2], [0.88, -8, 0], [0.96, 0, 4],
	]
	t.winds = [
		[0.10, -9, 0, 11, 70], [0.21, 9, 2, 11, 70], [0.32, -8, -2, 11, 75], [0.42, 9, 0, 11, 70],
		[0.52, -9, 3, 11, 70], [0.62, 8, -2, 12, 80], [0.73, -9, 0, 11, 70], [0.83, 9, 2, 11, 70],
		[0.92, -8, -2, 11, 70],
	]
	return t


static func _silvester() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"silvester"
	t.display_name = "Silvesternacht"
	t.theme = "Sternennacht"
	t.color = Color(1.0, 0.5, 0.85)
	t.description = "Eine liegende Acht über winterliche Felder: links das Dorf, rechts die Kuhweide, überall Feuerwerk."
	t.world_script = load("res://scripts/worlds/silvester_world.gd")
	t.laps = 2
	t.figure_eight(405.0, 240.0, 88.0, 30.0, 16)
	t.treats = [[0.06, 0, 0], [0.19, 8, 3], [0.33, -8, 0], [0.45, 0, 5], [0.58, 8, -3], [0.71, -8, 2], [0.84, 0, -4], [0.95, 8, 0]]
	t.winds = [[0.12, -9, 0, 11, 70], [0.26, 9, 2, 11, 70], [0.39, -8, -2, 11, 75], [0.52, 9, 0, 11, 70],
			[0.65, -9, 3, 11, 70], [0.78, 8, -2, 12, 80], [0.90, -9, 0, 11, 70]]
	return t


static func _volcano() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"volcano"
	t.display_name = "Vulkaninsel Feuerschlund"
	t.theme = "Vulkan"
	t.color = Color(1.0, 0.42, 0.15)
	t.description = "Rund um den Vulkan und einmal quer durch den Krater, dicht über dem Lavasee."
	t.world_script = load("res://scripts/worlds/volcano_world.gd")
	t.laps = 2
	# Three-quarter circle around the mountain, then over the rim into the crater and back in an arc.
	t.points([
		[0, 122, 345], [190, 124, 295], [335, 132, 80], [305, 168, -175], [130, 232, -335],
		[-95, 298, -305], [-195, 336, -175], [-112, 338, -100], [-42, 303, -38], [42, 303, 38], [108, 336, 104],
		[235, 294, 255], [255, 218, 425], [100, 164, 525], [-110, 132, 505], [-230, 124, 455],
		[-262, 121, 395], [-210, 120, 345], [-100, 120, 333],
	], 0.8)
	t.treats = [[0.06, 0, 0], [0.2, 8, 3], [0.34, -8, 0], [0.5, 0, 0], [0.64, 8, -3], [0.78, -8, 2], [0.92, 0, 4]]
	t.winds = [[0.13, -9, 0, 11, 70], [0.27, 9, 2, 11, 70], [0.41, -8, -2, 11, 70], [0.57, 9, 0, 11, 70],
			[0.71, -9, 3, 11, 70], [0.85, 8, -2, 11, 70]]
	return t


static func _clouds() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"clouds"
	t.display_name = "Wolkenreich"
	t.theme = "Über den Wolken"
	t.color = Color(1.0, 0.65, 0.88)
	t.description = "Ein Kleeblatt aus drei Schleifen um das Kristallschloss, hoch über dem Wolkenmeer und unter Regenbögen hindurch."
	t.world_script = load("res://scripts/worlds/cloud_world.gd")
	t.laps = 2
	t.trefoil(97.0, 152.0, 45.0, 24)
	t.treats = [[0.05, 0, 0], [0.18, 8, 3], [0.31, -8, 0], [0.44, 0, 5], [0.57, 8, -3], [0.7, -8, 2], [0.83, 0, -4], [0.95, 8, 0]]
	t.winds = [[0.11, -9, 0, 11, 70], [0.24, 9, 2, 11, 70], [0.37, -8, -2, 11, 70], [0.5, 9, 0, 11, 70],
			[0.63, -9, 3, 11, 70], [0.76, 8, -2, 11, 70], [0.89, -9, 0, 11, 70]]
	return t


static func _deathstar() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"deathstar"
	t.display_name = "Todesstern"
	t.theme = "Star Wars"
	t.color = Color(0.45, 1.0, 0.5)
	t.description = "Über die düstere Raumstation: zweimal über den großen Äquatorgraben, durch den schmalen Graben über die Ventilationsöffnung und quer durch die Schüssel des Superlasers."
	t.world_script = load("res://scripts/worlds/deathstar_world.gd")
	t.laps = 1
	# [x, z, height above the sphere surface]. Negative heights lie in the trench or in the dish.
	var course := [
		[-350, 640, 60], [-120, 665, 58], [140, 640, 55], [330, 560, 52], [400, 440, 50],
		[372, 290, 46], [312, 150, 30], [300, 20, -26], [300, -130, -30], [300, -290, -30],
		[300, -380, -26], [298, -520, -8], [270, -650, 34], [170, -740, 58], [0, -770, 66],
		[-180, -720, 64], [-330, -600, 50], [-430, -430, 20], [-500, -260, -30], [-540, -100, -35],
		[-560, 60, 10], [-540, 220, 46], [-500, 380, 50], [-450, 540, 56],
	]
	t.control_points.clear()
	for p: Array in course:
		t.control_points.append(Vector3(p[0], DeathStarWorld.sphere_y(p[0], p[1]) + p[2], p[1]))
	t.treats = [
		[0.04, 0, 0], [0.13, 8, 3], [0.22, -8, 0], [0.30, 0, 5], [0.37, 0, 0], [0.42, 0, -2],
		[0.54, 8, -3], [0.63, -8, 2], [0.72, 0, 4], [0.79, 0, -3], [0.90, 8, 0], [0.97, -6, 2],
	]
	# No headwind blows in the narrow trench and in the dish.
	t.winds = [
		[0.08, -9, 0, 11, 70], [0.17, 9, 2, 11, 70], [0.26, -8, -2, 11, 70], [0.50, 9, 0, 11, 70],
		[0.58, -9, 3, 11, 70], [0.67, 8, -2, 11, 75], [0.86, -9, 0, 11, 70], [0.94, 9, 2, 11, 70],
	]
	return t


static func _pigeons() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"pigeons"
	t.display_name = "Taubenstadt"
	t.theme = "Großstadt"
	t.color = Color(0.55, 0.82, 1.0)
	t.description = "Durch eine Großstadt voller Tauben: zweimal über den Marktplatz mit dem großen Springbrunnen, um Rathausturm und Dom herum."
	t.world_script = load("res://scripts/worlds/pigeon_world.gd")
	t.laps = 2
	# Tilted figure eight: the track crosses itself above the fountain (center) - first low, then high.
	t.points([
		[-120, 54, 40], [0, 50, 0], [150, 60, -60], [330, 80, -80], [460, 95, 20],
		[430, 105, 190], [270, 112, 270], [110, 112, 180], [0, 110, 0], [-120, 108, -190],
		[-280, 100, -290], [-450, 88, -230], [-520, 76, -60], [-450, 66, 100], [-290, 58, 110],
	])
	t.treats = [[0.05, 0, 0], [0.18, 8, 3], [0.31, -8, 0], [0.44, 0, 5], [0.57, 8, -3], [0.70, -8, 2], [0.83, 0, -4], [0.95, 8, 0]]
	t.winds = [[0.11, -9, 0, 11, 70], [0.24, 9, 2, 11, 70], [0.37, -8, -2, 11, 70], [0.50, 9, 0, 11, 70],
			[0.63, -9, 3, 11, 70], [0.76, 8, -2, 11, 70], [0.89, -9, 0, 11, 70]]
	return t


static func _ice() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"ice"
	t.display_name = "Gletscherland"
	t.theme = "Eis"
	t.color = Color(0.7, 0.92, 1.0)
	t.description = "Tief durch ein Land aus Eis: haarscharf an Gletschern und Schneewehen vorbei und mitten durch ein Loch in einer Schneewehe. Eisbären und Pinguine schauen zu."
	t.world_script = load("res://scripts/worlds/ice_world.gd")
	t.laps = 2
	# A loop around the middle glacier, low over the snow (north = -z). It cuts through the
	# glaciers in the east and north and leads through the snowdrift in the west along z.
	t.points([
		[0, 44, 300], [150, 42, 310], [290, 46, 250], [380, 54, 130], [390, 62, -10],
		[330, 68, -140], [220, 62, -240], [80, 54, -290], [-70, 46, -270], [-190, 40, -200],
		[-270, 38, -90], [-300, 42, 40], [-270, 50, 160], [-170, 50, 250],
	])
	t.treats = [[0.05, 0, 0], [0.18, 8, 3], [0.31, -8, 0], [0.44, 0, 5], [0.57, 8, -3], [0.69, -8, 2], [0.90, 0, -4]]
	# No headwind inside the hole of the snowdrift (around 0.78 of the lap).
	t.winds = [[0.11, -9, 0, 11, 70], [0.24, 9, 2, 11, 70], [0.37, -8, -2, 11, 70], [0.50, 9, 0, 11, 70],
			[0.63, -9, 3, 11, 70], [0.95, 8, -2, 11, 70]]
	return t


static func _saturn() -> TrackDefinition:
	var t := TrackDefinition.new()
	t.id = &"saturn"
	t.display_name = "Saturnringe"
	t.theme = "Weltraum"
	t.color = Color(1.0, 0.82, 0.5)
	t.description = "Mitten im Ring des Saturn: um große Asteroiden herum, während kleine Brocken quer über die Strecke fliegen. Wer getroffen wird, verliert Tempo."
	t.world_script = load("res://scripts/worlds/saturn_world.gd")
	t.laps = 2
	# A winding lap in the plane of the ring (y = 0 is the middle of the ring). The large
	# asteroids of SaturnWorld.BOULDERS lie in its bends.
	t.points([
		[0, 60, 320], [170, 70, 300], [300, 96, 190], [330, 120, 30], [250, 104, -110],
		[110, 74, -150], [20, 56, -260], [-120, 62, -360], [-290, 88, -330], [-390, 116, -200],
		[-370, 124, -40], [-250, 100, 60], [-200, 72, 190], [-110, 58, 290],
	])
	t.treats = [[0.05, 0, 0], [0.18, 8, 3], [0.31, -8, 0], [0.44, 0, 5], [0.57, 8, -3], [0.70, -8, 2], [0.83, 0, -4], [0.95, 8, 0]]
	t.winds = []
	t.rocks = 72
	return t
