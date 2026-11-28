class_name WorldBase
extends Node3D
## Gemeinsame Basis aller Welten: Gelaendehoehe, Hindernisse, Bauteile fuer die Strecke.
## Eine neue Welt erbt hiervon und ueberschreibt build(), height_at(), make_gate(), make_treat().

const CELL := 120.0

var path: TrackPath
var def: TrackDefinition
## Mindestabstand der Drachen zum Boden und groesste Flughoehe.
var floor_margin := 7.0
var ceiling := 520.0
## Farbe des Gegenwinds in dieser Welt.
var wind_color := Color(0.85, 0.93, 1.0)
var rng := RandomNumberGenerator.new()

var _obstacles: Dictionary = {}
var _gate_proto: Node3D
var _treat_proto: Node3D


func build() -> void:
	pass


func _exit_tree() -> void:
	# Vorlagen haengen nicht im Szenenbaum und muessen von Hand freigegeben werden.
	if _gate_proto != null:
		_gate_proto.free()
	if _treat_proto != null:
		_treat_proto.free()


func height_at(_x: float, _z: float) -> float:
	return 0.0


## Tor mit Ring in der lokalen XY-Ebene (Durchflug entlang -Z).
func make_gate(_radius: float, _is_start: bool) -> Node3D:
	return Node3D.new()


func make_treat() -> Node3D:
	return Node3D.new()


## Schmuck entlang der Strecke (Laternen, Lichtbahnen ...).
func decorate_track() -> void:
	pass


# ---------------------------------------------------------------- Hindernisse

## Quaderfoermiges Hindernis (achsenparallel) von bottom bis top.
func add_obstacle(center: Vector2, half: Vector2, bottom: float, top: float) -> void:
	var box := [center.x - half.x, center.x + half.x, center.y - half.y, center.y + half.y, bottom, top]
	for cx in range(int(floor(box[0] / CELL)), int(floor(box[1] / CELL)) + 1):
		for cz in range(int(floor(box[2] / CELL)), int(floor(box[3] / CELL)) + 1):
			var key := Vector2i(cx, cz)
			if not _obstacles.has(key):
				_obstacles[key] = []
			_obstacles[key].append(box)


## Schiebt eine Kugel aus allen Hindernissen heraus und gibt die neue Position zurueck.
func push_out(pos: Vector3, radius: float) -> Vector3:
	var key := Vector2i(int(floor(pos.x / CELL)), int(floor(pos.z / CELL)))
	if not _obstacles.has(key):
		return pos
	for box: Array in _obstacles[key]:
		if pos.y > box[5] + radius or pos.y < box[4] - radius:
			continue
		var dx0: float = pos.x - (box[0] - radius)
		var dx1: float = (box[1] + radius) - pos.x
		var dz0: float = pos.z - (box[2] - radius)
		var dz1: float = (box[3] + radius) - pos.z
		if dx0 <= 0.0 or dx1 <= 0.0 or dz0 <= 0.0 or dz1 <= 0.0:
			continue
		var dy: float = (box[5] + radius) - pos.y
		var m := minf(minf(dx0, dx1), minf(minf(dz0, dz1), dy))
		if m == dy:
			pos.y += dy
		elif m == dx0:
			pos.x -= dx0
		elif m == dx1:
			pos.x += dx1
		elif m == dz0:
			pos.z -= dz0
		else:
			pos.z += dz1
	return pos


# ---------------------------------------------------------------- Bausteine

## Gelaende als Gitter aus height_at(). Normalen werden aus den Hoehen berechnet.
func build_terrain(size: float, cells: int, material: Material) -> MeshInstance3D:
	var n := cells + 1
	var step := size / cells
	var half := size * 0.5
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var verts := PackedVector3Array()
	verts.resize(n * n)
	for j in n:
		for i in n:
			var x := -half + i * step
			var z := -half + j * step
			var h := height_at(x, z)
			hs[j * n + i] = h
			verts[j * n + i] = Vector3(x, h, z)
	var norms := PackedVector3Array()
	norms.resize(n * n)
	for j in n:
		for i in n:
			var l := hs[j * n + maxi(i - 1, 0)]
			var r := hs[j * n + mini(i + 1, cells)]
			var u := hs[maxi(j - 1, 0) * n + i]
			var d := hs[mini(j + 1, cells) * n + i]
			norms[j * n + i] = Vector3(l - r, 2.0 * step, u - d).normalized()
	var idx := PackedInt32Array()
	idx.resize(cells * cells * 6)
	var k := 0
	for j in cells:
		for i in cells:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			idx[k] = a
			idx[k + 1] = b
			idx[k + 2] = d
			idx[k + 3] = a
			idx[k + 4] = d
			idx[k + 5] = c
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	return mi


## Viele Kopien eines Meshes (Baeume, Hochhaeuser, Laternen) als ein Zeichenaufruf.
func scatter(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color] = [], shadows: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


## Leuchtpunkte links und rechts der Strecke.
func edge_lights(color: Color, energy: float, spacing: float, size: float, drop: float) -> void:
	var k := MeshKit.new()
	k.sphere(Vector3.ZERO, Vector3.ONE * size, 5, 8)
	var mesh := k.commit(Mat.glow(color, energy))
	var list: Array[Transform3D] = []
	var s := 0.0
	while s < path.length:
		for side: float in [-1.0, 1.0]:
			list.append(Transform3D(Basis.IDENTITY, path.point(s, Vector2(side * (def.gate_radius + 5.0), drop))))
		s += spacing
	scatter(mesh, list, [], false)


## Wasserfall / Lichtsaeule: senkrechter Schlauch mit laufendem Muster.
func add_beam(top: Vector3, bottom: Vector3, radius: float, color: Color, strength: float) -> void:
	var k := MeshKit.new()
	k.loft(PackedVector3Array([top, bottom]), PackedVector2Array([Vector2(radius, radius), Vector2(radius * 1.6, radius * 1.6)]), 10, Vector3.BACK, false)
	var mat := Mat.shader("wind", {"tint": color, "strength": strength, "speed": 0.9, "tube_length": top.distance_to(bottom), "direction": -1.0})
	k.attach(self, mat, false)


## Baut ein Tor/Leckerli nur einmal und kopiert es danach (die Meshes werden geteilt).
func _clone(proto: Node3D) -> Node3D:
	return proto.duplicate()
