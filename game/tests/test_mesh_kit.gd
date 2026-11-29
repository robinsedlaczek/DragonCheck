extends TestSuite
## Construction kit for procedural meshes and materials.


func _tris(mesh: ArrayMesh) -> int:
	return mesh.surface_get_array_index_len(0) / 3


func test_box() -> void:
	var k := MeshKit.new()
	ok(k.empty, "new kit is empty")
	k.box(Vector3(1, 2, 3), Vector3(2, 4, 6))
	ok(not k.empty, "no longer empty after box")
	var mesh := k.commit()
	eq(mesh.get_surface_count(), 1, "one surface")
	eq(_tris(mesh), 12, "cuboid has 12 triangles")
	var box := mesh.get_aabb()
	near(box.position.distance_to(Vector3(0, 0, 0)), 0.0, 0.001, "cuboid starts at 0/0/0")
	near(box.size.distance_to(Vector3(2, 4, 6)), 0.0, 0.001, "cuboid size")


func test_sphere_and_torus() -> void:
	var k := MeshKit.new()
	k.sphere(Vector3.ZERO, Vector3(2, 1, 3), 8, 12)
	var box := k.commit().get_aabb()
	near(box.size.x, 4.0, 0.1, "ellipsoid width")
	near(box.size.y, 2.0, 0.1, "ellipsoid height")
	near(box.size.z, 6.0, 0.1, "ellipsoid depth")
	var t := MeshKit.new()
	t.torus(Vector3.ZERO, Basis.IDENTITY, 10.0, Vector2(1, 1), 32, 8)
	var tb := t.commit().get_aabb()
	near(tb.size.x, 22.0, 0.3, "ring diameter")
	near(tb.size.y, 2.0, 0.2, "ring thickness")


func test_transform_and_color() -> void:
	var k := MeshKit.new()
	k.xf = Transform3D(Basis.IDENTITY, Vector3(100, 0, 0))
	k.color = Color(1, 0, 0)
	k.box(Vector3.ZERO, Vector3.ONE)
	var mesh := k.commit()
	near(mesh.get_aabb().get_center().x, 100.0, 0.001, "xf moves the points")
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	ok(colors.size() > 0 and colors[0].is_equal_approx(Color(1, 0, 0)), "vertex color is applied")


func test_smooth_path() -> void:
	var sm := MeshKit.smooth_path(
			PackedVector3Array([Vector3.ZERO, Vector3(0, 1, 0), Vector3(1, 2, 0)]),
			PackedVector2Array([Vector2(1, 1), Vector2(0.5, 0.5), Vector2(0.1, 0.1)]), 4)
	eq((sm[0] as PackedVector3Array).size(), 9, "(n-1)*sub+1 points")
	eq((sm[1] as PackedVector2Array).size(), 9, "just as many radii")
	near((sm[0] as PackedVector3Array)[8].distance_to(Vector3(1, 2, 0)), 0.0, 0.001, "end point is preserved")


func test_shapes_build() -> void:
	var k := MeshKit.new()
	k.gable(Vector3.ZERO, Vector3(4, 2, 6))
	k.cylinder(Vector3.ZERO, Vector3(0, 3, 0), 1.0, 0.5, 8)
	k.spike(Vector3.ZERO, Vector3(0, 1, 0.2), Vector3(0, 2, 1), Vector2(0.2, 0.2))
	k.face(Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD)
	k.quad_out(Vector3.ZERO, Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3.BACK)
	k.tri_out(Vector3.ZERO, Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3.BACK)
	var mesh := k.commit(Mat.std(Color.RED))
	ok(_tris(mesh) > 60, "all shapes produce triangles")
	ok(mesh.surface_get_material(0) != null, "material is set")
	var second := MeshKit.new()
	second.box(Vector3.ZERO, Vector3.ONE)
	second.commit_into(mesh, Mat.std(Color.BLUE))
	eq(mesh.get_surface_count(), 2, "commit_into appends a surface")


func test_attach() -> void:
	var parent := Node3D.new()
	add_child(parent)
	eq(MeshKit.new().attach(parent, Mat.std(Color.WHITE)), null, "empty kit attaches nothing")
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3.ONE)
	var mi := k.attach(parent, Mat.std(Color.WHITE), false)
	ok(mi != null and mi.get_parent() == parent, "mesh is attached to the parent node")
	eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "shadows switched off")
	remove_child(parent)
	parent.free()


func test_materials() -> void:
	var names := []
	var dir := DirAccess.open("res://shaders")
	for f in dir.get_files():
		if f.ends_with(".gdshader"):
			names.append(f.trim_suffix(".gdshader"))
	ok(names.size() >= 20, "shaders present")
	for n: String in names:
		var m := Mat.shader(n)
		ok(m.shader != null, "shader '%s' can be loaded" % n)
	var g := Mat.glow(Color(1, 0.5, 0), 3.0)
	ok(g.emission_enabled, "glow glows")
	var h := Mat.halo(Color(1, 1, 1, 0.5))
	eq(h.blend_mode, BaseMaterial3D.BLEND_MODE_ADD, "halo is additive")
	var s := Mat.surface(2, Color.RED, Color.BLUE, 0.5)
	eq(s.get_shader_parameter("mode"), 2, "surface sets the mode")
