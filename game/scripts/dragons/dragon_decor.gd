class_name DragonDecor
extends RefCounted
## Festive decoration for the winner of a race: a golden crown with gems on the head and a
## garland of flowers around the neck. Both are fitted to the head and neck of the dragon model
## (see DragonBuilder: the skull runs from z = 0.24 to -1.2, its top lies at about y = 0.28).

## Where the crown sits on the skull (head coordinates) and how large it is.
const CROWN_CENTRE := Vector3(0.0, 0.2, -0.27)
const CROWN_RADIUS := 0.17
const CROWN_BAND := 0.09
const CROWN_POINT := 0.16
const GEM_COLORS := [Color(0.9, 0.08, 0.12), Color(0.1, 0.35, 1.0), Color(0.1, 0.8, 0.3), Color(0.75, 0.2, 0.9)]
const BLOSSOM_COLORS := [Color(1.0, 0.95, 0.9), Color(1.0, 0.45, 0.65), Color(1.0, 0.85, 0.2), Color(0.95, 0.2, 0.25)]


## Crown and garland together.
static func decorate_winner(visual: DragonVisual) -> void:
	add_crown(visual)
	add_garland(visual)


static func gold() -> StandardMaterial3D:
	var m := Mat.std(Color(1.0, 0.76, 0.22), 0.28, 1.0)
	# A little glow of its own, so that the gold also shines in dark worlds.
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.2)
	m.emission_energy_multiplier = 0.35
	return m


static func _painted() -> StandardMaterial3D:
	var m := Mat.std(Color.WHITE, 0.45, 0.0)
	m.vertex_color_use_as_albedo = true
	return m


## Golden crown on the head. Returns the node "Crown" (child of the head).
static func add_crown(visual: DragonVisual) -> Node3D:
	var node := Node3D.new()
	node.name = "Crown"
	node.position = CROWN_CENTRE
	visual.head.add_child(node)
	var metal := MeshKit.new()
	# Band
	metal.cylinder(Vector3.ZERO, Vector3(0, CROWN_BAND, 0), CROWN_RADIUS, CROWN_RADIUS * 1.06, 20, false)
	metal.torus(Vector3.ZERO, Basis.IDENTITY, CROWN_RADIUS, Vector2(0.016, 0.016), 24, 6)
	metal.torus(Vector3(0, CROWN_BAND, 0), Basis.IDENTITY, CROWN_RADIUS * 1.06, Vector2(0.014, 0.014), 24, 6)
	var paint := MeshKit.new()
	var points := 8
	for i in points:
		var a := TAU * float(i) / points
		var out := Vector3(sin(a), 0.0, -cos(a))
		var base := out * CROWN_RADIUS * 1.05 + Vector3(0, CROWN_BAND - 0.01, 0)
		var tall := CROWN_POINT if i % 2 == 0 else CROWN_POINT * 0.62
		var tip := out * CROWN_RADIUS * 1.16 + Vector3(0, CROWN_BAND + tall, 0)
		metal.spike(base, base.lerp(tip, 0.55), tip, Vector2(0.05, 0.022), 5, out)
		# Pearl on every point, gem on the band below the tall points
		paint.color = Color(1.0, 0.97, 0.9)
		paint.sphere(tip, Vector3.ONE * 0.026, 5, 8)
		if i % 2 == 0:
			paint.color = GEM_COLORS[(i / 2) % GEM_COLORS.size()]
			paint.sphere(out * CROWN_RADIUS * 1.05 + Vector3(0, CROWN_BAND * 0.5, 0), Vector3(0.032, 0.036, 0.032), 5, 8)
	# Red velvet cushion inside the band
	paint.color = Color(0.6, 0.05, 0.1)
	paint.sphere(Vector3(0, CROWN_BAND * 0.7, 0), Vector3(CROWN_RADIUS * 0.96, 0.07, CROWN_RADIUS * 0.96), 6, 14)
	var band := metal.attach(node, gold())
	band.name = "Gold"
	var gems := paint.attach(node, _painted())
	gems.name = "Gems"
	return node


## Garland of flowers around the base of the neck. Returns the node "Garland" (child of the first
## neck segment).
static func add_garland(visual: DragonVisual) -> Node3D:
	var node := Node3D.new()
	node.name = "Garland"
	# The neck runs from (0, -0.03, 0.22) forwards and upwards; the garland lies across it.
	var axis := Vector3(0.0, 0.13, -0.52).normalized()
	var right := Vector3.RIGHT
	var basis := Basis(right, axis, right.cross(axis))
	node.position = Vector3(0.0, 0.05, -0.12)
	node.basis = basis
	visual.neck1.add_child(node)
	var ring := 0.43
	var kit := MeshKit.new()
	kit.color = Color(0.12, 0.42, 0.14)
	kit.torus(Vector3.ZERO, Basis.IDENTITY, ring, Vector2(0.045, 0.045), 28, 6)
	var count := 16
	for i in count:
		var a := TAU * float(i) / count
		var p := Vector3(sin(a), 0.0, cos(a)) * ring
		kit.color = BLOSSOM_COLORS[i % BLOSSOM_COLORS.size()]
		kit.sphere(p + Vector3(0, 0.0, 0), Vector3(0.085, 0.07, 0.085), 5, 8)
		kit.color = Color(1.0, 0.8, 0.1)
		kit.sphere(p * 1.12, Vector3.ONE * 0.03, 4, 6)
	var mesh := kit.attach(node, _painted())
	mesh.name = "Flowers"
	return node
