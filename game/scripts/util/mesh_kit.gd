class_name MeshKit
extends RefCounted
## Baukasten fuer prozedurale Meshes. Sammelt Dreiecke und liefert am Ende ein ArrayMesh.
## Konvention: Dreiecke, die von aussen im Uhrzeigersinn gesehen werden, sind Vorderseiten.

var st: SurfaceTool
## Wird auf jeden Punkt angewendet (zum Platzieren von Bauteilen).
var xf := Transform3D.IDENTITY
## Vertexfarbe; Bedeutung haengt vom Shader ab.
var color := Color(0, 0, 0, 1)
var smooth := true
## Ist sway_to > sway_from, wird color.r aus der z-Position berechnet (Schwanzbewegung).
var sway_from := 0.0
var sway_to := 0.0
var empty := true


func _init() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _v(p: Vector3, uv: Vector2, group: int) -> void:
	var q := xf * p
	var c := color
	if sway_to > sway_from:
		c.r = clampf((q.z - sway_from) / (sway_to - sway_from), 0.0, 1.0)
	st.set_color(c)
	st.set_uv(uv)
	st.set_smooth_group(group)
	st.add_vertex(q)


func tri(a: Vector3, b: Vector3, c: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, group: int = -2) -> void:
	empty = false
	var g := group
	if g == -2:
		g = 0 if smooth else -1
	_v(a, ua, g)
	_v(b, ub, g)
	_v(c, uc, g)


## Dreieck mit eigener Farbe je Ecke (fuer Flughaeute). UV wird aus x/z abgeleitet.
func ctri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, uv_scale: float = 0.33) -> void:
	empty = false
	var keep := color
	color = ca
	_v(a, Vector2(a.x, a.z) * uv_scale, 0)
	color = cb
	_v(b, Vector2(b.x, b.z) * uv_scale, 0)
	color = cc
	_v(c, Vector2(c.x, c.z) * uv_scale, 0)
	color = keep


## Viereck a-b-c-d (im Uhrzeigersinn von aussen gesehen).
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua := Vector2(0, 0), ub := Vector2(0, 1), uc := Vector2(1, 1), ud := Vector2(1, 0), group: int = -2) -> void:
	tri(a, b, c, ua, ub, uc, group)
	tri(a, c, d, ua, uc, ud, group)


## Viereck, dessen Vorderseite in Richtung "outward" zeigt (Reihenfolge wird passend gedreht).
## group: -1 = harte Kanten, 0 = weich (gemeinsame Normalen mit den Nachbarn).
func quad_out(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, uv_scale: float = 1.0, group: int = -1) -> void:
	var n := (c - a).cross(b - a)
	var w := a.distance_to(d) * uv_scale
	var h := a.distance_to(b) * uv_scale
	if n.dot(outward) >= 0.0:
		quad(a, b, c, d, Vector2(0, 0), Vector2(0, h), Vector2(w, h), Vector2(w, 0), group)
	else:
		quad(a, d, c, b, Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h), group)


func tri_out(a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(outward) >= 0.0:
		tri(a, b, c, Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0), -1)
	else:
		tri(a, c, b, Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1), -1)


## Rechteck um c mit den Halbachsen u und v. Vorderseite zeigt nach u x v.
func face(c: Vector3, u: Vector3, v: Vector3, uv_scale: float = 1.0) -> void:
	var w := u.length() * 2.0 * uv_scale
	var h := v.length() * 2.0 * uv_scale
	quad(c - u - v, c - u + v, c + u + v, c + u - v,
			Vector2(0, 0), Vector2(0, h), Vector2(w, h), Vector2(w, 0), -1)


func box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY, uv_scale: float = 1.0) -> void:
	var x := basis.x * size.x * 0.5
	var y := basis.y * size.y * 0.5
	var z := basis.z * size.z * 0.5
	face(center + x, -z, y, uv_scale)
	face(center - x, z, y, uv_scale)
	face(center + y, x, -z, uv_scale)
	face(center - y, x, z, uv_scale)
	face(center + z, x, y, uv_scale)
	face(center - z, -x, y, uv_scale)


## Satteldach: Grundflaeche size.x * size.z, Firsthoehe size.y, First entlang basis.z.
func gable(base_center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY, overhang: float = 0.0) -> void:
	var x := basis.x * (size.x * 0.5 + overhang)
	var z := basis.z * (size.z * 0.5 + overhang)
	var top := base_center + basis.y * size.y
	var a := base_center - x - z
	var b := base_center + x - z
	var c := base_center + x + z
	var d := base_center - x + z
	var r0 := top - z
	var r1 := top + z
	quad_out(b, r0, r1, c, basis.x + basis.y)
	quad_out(a, r0, r1, d, -basis.x + basis.y)
	tri_out(a, r0, b, -basis.z)
	tri_out(d, r1, c, basis.z)
	quad_out(a, b, c, d, -basis.y)


## Schlauch entlang einer Punktfolge mit elliptischen Querschnitten (radii: x = seitlich, y = hoch).
## Die Unterseite liegt bei u = 0.75, die Oberseite bei u = 0.25.
func loft(pts: PackedVector3Array, radii: PackedVector2Array, segs: int = 12,
		up_hint: Vector3 = Vector3.UP, caps: bool = true, closed: bool = false, hard_caps: bool = false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var rings: Array[PackedVector3Array] = []
	var vs := PackedFloat32Array()
	var up := up_hint
	var acc := 0.0
	for i in n:
		var t: Vector3
		if closed:
			t = pts[(i + 1) % (n - 1)] - pts[(i - 1 + (n - 1)) % (n - 1)]
		elif i == 0:
			t = pts[1] - pts[0]
		elif i == n - 1:
			t = pts[n - 1] - pts[n - 2]
		else:
			t = pts[i + 1] - pts[i - 1]
		t = t.normalized()
		var r := up.cross(t)
		if r.length() < 0.001:
			r = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.BACK)
		r = r.normalized()
		up = t.cross(r).normalized()
		if i > 0:
			acc += pts[i].distance_to(pts[i - 1])
		vs.append(acc)
		var ring := PackedVector3Array()
		for j in segs + 1:
			var a := TAU * float(j) / float(segs)
			ring.append(pts[i] + r * (cos(a) * radii[i].x) + up * (sin(a) * radii[i].y))
		rings.append(ring)
	var g := 0 if smooth else -1
	for i in n - 1:
		for j in segs:
			var u0 := float(j) / segs
			var u1 := float(j + 1) / segs
			quad(rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1],
					Vector2(u0, vs[i]), Vector2(u0, vs[i + 1]), Vector2(u1, vs[i + 1]), Vector2(u1, vs[i]), g)
	if caps and not closed:
		var cg := -1 if hard_caps else g
		for j in segs:
			tri(pts[0], rings[0][j], rings[0][j + 1], Vector2(0.5, 0), Vector2(0, 0), Vector2(1, 0), cg)
			tri(pts[n - 1], rings[n - 1][j + 1], rings[n - 1][j], Vector2(0.5, acc), Vector2(1, acc), Vector2(0, acc), cg)


## Gerader Kegelstumpf/Zylinder von a nach b.
func cylinder(a: Vector3, b: Vector3, ra: float, rb: float, segs: int = 12, caps: bool = true) -> void:
	var hint := Vector3.UP if absf((b - a).normalized().y) < 0.9 else Vector3.BACK
	loft(PackedVector3Array([a, b]), PackedVector2Array([Vector2(ra, ra), Vector2(rb, rb)]), segs, hint, caps, false, true)


## Gebogener, spitz zulaufender Dorn (Horn, Kralle, Zacken) durch drei Punkte.
func spike(base: Vector3, mid: Vector3, tip: Vector3, radius: Vector2, segs: int = 8, up_hint: Vector3 = Vector3.UP) -> void:
	var sm := smooth_path(PackedVector3Array([base, mid, tip]),
			PackedVector2Array([radius, radius * 0.62, radius * 0.06]), 4)
	loft(sm[0], sm[1], segs, up_hint, true)


## Ellipsoid.
func sphere(center: Vector3, radii: Vector3, rings: int = 8, segs: int = 12) -> void:
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	for i in rings + 1:
		var lat := -PI * 0.5 + PI * float(i) / rings
		var c := maxf(cos(lat), 0.002)
		pts.append(center + Vector3(0, sin(lat) * radii.y, 0))
		rr.append(Vector2(c * radii.x, c * radii.z))
	loft(pts, rr, segs, Vector3.BACK, false)


## Ring (Torus) um center, Achse = basis.y.
func torus(center: Vector3, basis: Basis, ring_radius: float, tube: Vector2, ring_segs: int = 48, tube_segs: int = 10) -> void:
	var pts := PackedVector3Array()
	var rr := PackedVector2Array()
	for i in ring_segs + 1:
		var a := TAU * float(i) / ring_segs
		pts.append(center + (basis.x * cos(a) + basis.z * sin(a)) * ring_radius)
		rr.append(tube)
	loft(pts, rr, tube_segs, basis.y, false, true)


## Glaettet eine Punktfolge (Catmull-Rom). Liefert [Punkte, Radien].
static func smooth_path(pts: PackedVector3Array, radii: PackedVector2Array, sub: int) -> Array:
	var op := PackedVector3Array()
	var orr := PackedVector2Array()
	var n := pts.size()
	for i in n - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, n - 1)]
		var r0 := radii[maxi(i - 1, 0)]
		var r1 := radii[i]
		var r2 := radii[i + 1]
		var r3 := radii[mini(i + 2, n - 1)]
		for k in sub:
			var t := float(k) / sub
			op.append(p1.cubic_interpolate(p2, p0, p3, t))
			var r := r1.cubic_interpolate(r2, r0, r3, t)
			orr.append(Vector2(maxf(r.x, 0.002), maxf(r.y, 0.002)))
	op.append(pts[n - 1])
	orr.append(radii[n - 1])
	return [op, orr]


func commit(material: Material = null) -> ArrayMesh:
	st.generate_normals()
	st.index()
	var mesh := st.commit()
	if material != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, material)
	return mesh


## Fuegt die Dreiecke als weitere Oberflaeche an ein bestehendes Mesh an (z. B. Stamm + Krone).
func commit_into(mesh: ArrayMesh, material: Material) -> ArrayMesh:
	st.generate_normals()
	st.index()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


## Haengt das Mesh als MeshInstance3D an parent. Gibt null zurueck, wenn nichts gebaut wurde.
func attach(parent: Node3D, material: Material, shadows: bool = true) -> MeshInstance3D:
	if empty:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = commit(material)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
