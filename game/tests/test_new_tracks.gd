extends TestSuite
## Die Strecken aus Version 1.3: Todesstern (S-20 bis S-23) und Taubenstadt (S-24, S-25).
## Die allgemeinen Pruefungen (Kurs frei, Rennen in allen Schwierigkeitsgraden) laufen fuer
## jede Strecke in test_tracks und test_worlds.

var world: WorldBase
var path: TrackPath
var def: TrackDefinition


func after_each() -> void:
	if world != null:
		remove_child(world)
		world.free()
		world = null


func _build(id: StringName) -> void:
	def = Tracks.by_id(id)
	path = TrackPath.new()
	path.build(def.control_points)
	world = def.world_script.new()
	world.path = path
	world.def = def
	add_child(world)
	world.build()


func _environment() -> Environment:
	for c in world.get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment
	return null


# ---------------------------------------------------------------- Todesstern

func test_deathstar_is_listed() -> void:
	var t := Tracks.by_id(&"deathstar")
	eq(t.id, &"deathstar", "die Strecke gibt es")
	eq(t.display_name, "Todesstern", "sie heisst Todesstern")
	eq(t.theme, "Star Wars", "Thema Star Wars")
	eq(t.laps, 1, "eine lange Runde")


func test_deathstar_is_big_and_gloomy() -> void:
	_build(&"deathstar")
	ok(DeathStarWorld.R >= 2500.0, "die Kugel ist riesig (Radius %d m)" % int(DeathStarWorld.R))
	# Die Oberflaeche ist gekruemmt: in 1 km Entfernung liegt sie deutlich tiefer.
	near(DeathStarWorld.sphere_y(0, 0), 0.0, 0.001, "der hoechste Punkt liegt in der Mitte")
	ok(DeathStarWorld.sphere_y(1000, 0) < -120.0, "am Horizont faellt die Kugel sichtbar ab")
	near(DeathStarWorld.normal_at(0, 0).dot(Vector3.UP), 1.0, 0.001, "oben zeigt in der Mitte nach oben")
	ok(DeathStarWorld.normal_at(1000, 0).x > 0.3, "am Rand neigt sich die Oberflaeche")
	var env := _environment()
	ok(env != null, "die Welt hat eine Umgebung")
	var sky_mat := env.sky.sky_material as ShaderMaterial
	var top: Color = sky_mat.get_shader_parameter("top_color")
	ok(top.v < 0.05, "der Himmel ist schwarz (Weltraum)")
	ok(float(sky_mat.get_shader_parameter("star_amount")) >= 1.0, "mit Sternen")
	ok(env.ambient_light_energy <= 0.7, "wenig Grundlicht: es wirkt duester")
	ok(world.get_child_count() >= 12, "viele Aufbauten und Einbauten (%d Teile)" % world.get_child_count())


func test_deathstar_crosses_the_equator_trench_twice() -> void:
	_build(&"deathstar")
	var crossings := 0
	var lowest_over_trench := 1e9
	var s := 0.0
	var prev := path.pos_at(0.0).z - DeathStarWorld.EQUATOR_Z
	while s < path.length:
		s += 4.0
		var p := path.pos_at(s)
		var side := p.z - DeathStarWorld.EQUATOR_Z
		if signf(side) != signf(prev):
			crossings += 1
		prev = side
		if DeathStarWorld.in_equator(p.z):
			lowest_over_trench = minf(lowest_over_trench, p.y - DeathStarWorld.sphere_y(p.x, p.z))
	eq(crossings, 2, "der Kurs ueberquert den Aequatorgraben zweimal")
	ok(lowest_over_trench > 25.0, "und fliegt dabei ueber den Graben hinweg (%.0f m ueber der Oberflaeche)" % lowest_over_trench)
	near(world.height_at(0.0, DeathStarWorld.EQUATOR_Z), DeathStarWorld.sphere_y(0.0, DeathStarWorld.EQUATOR_Z) - DeathStarWorld.EQUATOR_DEPTH, 0.01, "der Aequatorgraben ist tief")
	ok(DeathStarWorld.EQUATOR_HALF * 2.0 >= 100.0, "und breit (%d m)" % int(DeathStarWorld.EQUATOR_HALF * 2.0))
	# Er laeuft rund um den Stern: an jeder Stelle entlang x vorhanden.
	for x: float in [-1500.0, -400.0, 0.0, 900.0, 1500.0]:
		ok(world.height_at(x, DeathStarWorld.EQUATOR_Z) < DeathStarWorld.sphere_y(x, DeathStarWorld.EQUATOR_Z) - 50.0, "Graben bei x = %d" % int(x))


func test_deathstar_trench_run_and_exhaust_port() -> void:
	_build(&"deathstar")
	var in_trench_metres := 0.0
	var nearest_port := 1e9
	var height_over_port := 0.0
	var too_tight := 0
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		if DeathStarWorld.in_trench(p.x, p.z) and p.y < DeathStarWorld.sphere_y(p.x, p.z) - 5.0:
			in_trench_metres += 4.0
			# Der Flugschlauch passt zwischen die Grabenwaende.
			if absf(p.x - DeathStarWorld.TRENCH_X) + def.gate_radius * 1.25 + 3.0 >= DeathStarWorld.TRENCH_HALF + 1.0:
				too_tight += 1
		var d := Vector2(p.x - DeathStarWorld.PORT.x, p.z - DeathStarWorld.PORT.z).length()
		if d < nearest_port:
			nearest_port = d
			height_over_port = p.y - world.height_at(p.x, p.z)
		s += 4.0
	ok(in_trench_metres > 350.0, "der Kurs fuehrt ein langes Stueck durch den schmalen Graben (%d m)" % int(in_trench_metres))
	eq(too_tight, 0, "im Graben ist auch fuer die grossen Ringe (Schwer) Platz zwischen den Waenden")
	ok(nearest_port < 8.0, "und genau ueber die Ventilationsoeffnung (%.1f m neben der Mitte)" % nearest_port)
	between(height_over_port, 15.0, 55.0, "dicht darueber hinweg, sodass man hineinschauen kann")
	ok(DeathStarWorld.PORT_RADIUS >= 15.0, "die Oeffnung ist gross genug, um sie zu sehen (Radius %d m)" % int(DeathStarWorld.PORT_RADIUS))
	ok(DeathStarWorld.in_trench(DeathStarWorld.PORT.x, DeathStarWorld.PORT.z), "sie liegt im Boden des schmalen Grabens")


func test_deathstar_superlaser_dish() -> void:
	_build(&"deathstar")
	var centre := DeathStarWorld.DISH
	ok(world.height_at(centre.x, centre.z) < DeathStarWorld.sphere_y(centre.x, centre.z) - 80.0, "die Superlaser-Schuessel ist eine tiefe Mulde")
	near(world.height_at(centre.x + DeathStarWorld.DISH_RADIUS + 5.0, centre.z), DeathStarWorld.sphere_y(centre.x + DeathStarWorld.DISH_RADIUS + 5.0, centre.z), 0.01, "ausserhalb ist die Oberflaeche glatt")
	var deepest := 0.0
	var s := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		if DeathStarWorld.in_dish(p.x, p.z):
			deepest = minf(deepest, p.y - DeathStarWorld.sphere_y(p.x, p.z))
		s += 4.0
	ok(deepest < -15.0, "der Kurs taucht in die Schuessel ein (%.0f m unter der Oberflaeche)" % deepest)


# ---------------------------------------------------------------- Taubenstadt

func test_pigeon_city_is_listed() -> void:
	var t := Tracks.by_id(&"pigeons")
	eq(t.id, &"pigeons", "die Strecke gibt es")
	eq(t.display_name, "Taubenstadt", "sie heisst Taubenstadt")
	eq(t.laps, 2, "zwei Runden")


func test_pigeon_city_has_many_pigeons() -> void:
	_build(&"pigeons")
	var city := world as PigeonWorld
	ok(city.flying_pigeons >= 800, "sehr viele Tauben fliegen durch die Luft (%d)" % city.flying_pigeons)
	ok(city.sitting_pigeons >= 200, "weitere sitzen auf dem Platz und am Brunnen (%d)" % city.sitting_pigeons)
	var node := world.get_node_or_null("Pigeons") as MultiMeshInstance3D
	ok(node != null, "die Tauben sind als ein Schwarm-Objekt gebaut (ein Zeichenaufruf)")
	if node != null:
		eq(node.multimesh.instance_count, city.flying_pigeons + city.sitting_pigeons, "alle Tauben sind im Schwarm-Objekt")
		var mat := node.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		ok(mat != null and mat.shader.resource_path.ends_with("pigeon.gdshader"), "sie fliegen und flattern im Shader")
	# Die Schwaerme kreisen in der Luft, viele davon entlang der Strecke.
	ok(city.flocks.size() >= 40, "viele Schwaerme (%d)" % city.flocks.size())
	var near_track := 0
	var too_low := 0
	for f in city.flocks:
		if f.y < 10.0 or f.w < 15.0:
			too_low += 1
		if path.clearance(f.x, f.z).x < 60.0:
			near_track += 1
	eq(too_low, 0, "alle Schwaerme kreisen in der Luft auf weiten Bahnen")
	ok(near_track >= 25, "viele Schwaerme kreisen entlang der Strecke (%d)" % near_track)


func test_pigeon_city_market_and_fountain_in_the_middle() -> void:
	_build(&"pigeons")
	var city := world as PigeonWorld
	ok(city.stalls >= 40, "ein grosser Markt (%d Staende)" % city.stalls)
	ok(PigeonWorld.FOUNTAIN_RADIUS >= 25.0, "ein grosser Springbrunnen (Becken %d m Durchmesser)" % int(PigeonWorld.FOUNTAIN_RADIUS * 2.0))
	ok(PigeonWorld.PLAZA_RADIUS >= 120.0, "auf einem grossen Platz in der Stadtmitte")
	# Die Strecke fuehrt zweimal ueber den Brunnen - in zwei Hoehen.
	var heights: Array[float] = []
	var s := 0.0
	var was_near := false
	var best := 1e9
	var best_y := 0.0
	while s < path.length:
		var p := path.pos_at(s)
		var d := Vector2(p.x, p.z).length()
		if d < 40.0:
			was_near = true
			if d < best:
				best = d
				best_y = p.y
		elif was_near:
			heights.append(best_y)
			was_near = false
			best = 1e9
		s += 3.0
	eq(heights.size(), 2, "die Strecke fuehrt zweimal ueber den Springbrunnen")
	if heights.size() == 2:
		ok(absf(heights[0] - heights[1]) > 2.0 * def.gate_radius + 6.0, "in zwei Hoehen (%d m und %d m)" % [int(heights[0]), int(heights[1])])
		ok(minf(heights[0], heights[1]) > 21.0 + def.gate_radius + 4.0, "der tiefe Ueberflug liegt ueber der Fontaene")
	# Ueber dem Markt ist der Luftraum frei, daneben stehen Haeuser.
	var over_market := world.push_out(Vector3(70, 30, 0), 4.0)
	ok(over_market.is_equal_approx(Vector3(70, 30, 0)), "ueber den Marktstaenden ist der Luftraum frei")
	ok(not world.push_out(Vector3(0, 10, 0), 4.0).is_equal_approx(Vector3(0, 10, 0)), "der Brunnen selbst ist ein Hindernis")


func test_pigeon_city_is_a_big_city() -> void:
	_build(&"pigeons")
	var houses := 0
	for c in world.get_children():
		if c is MultiMeshInstance3D and c.name != "Pigeons":
			houses += (c as MultiMeshInstance3D).multimesh.instance_count
	ok(houses >= 1500, "eine Grossstadt mit sehr vielen Haeusern (%d Bauteile)" % houses)
	ok(not world.push_out(Vector3(PigeonWorld.TOWN_HALL.x, 60, PigeonWorld.TOWN_HALL.z - 6.0), 4.0).is_equal_approx(Vector3(PigeonWorld.TOWN_HALL.x, 60, PigeonWorld.TOWN_HALL.z - 6.0)), "der Rathausturm ragt hoch auf")
