extends SceneTree
## Headless test of core/slicer.gd:
##   godot --headless --path game -s res://tools/slicer_test.gd
## Prints PASS/FAIL lines, timings, then "RESULT errors=N".

const S := preload("res://core/slicer.gd")
const MK := preload("res://core/mk.gd")

var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var plane_dir := Vector3(0.35, 1.0, 0.45).normalized()
	_check("BoxMesh", BoxMesh.new(), plane_dir)
	var cm := CylinderMesh.new()
	_check("CylinderMesh", cm, plane_dir)
	_check("SphereMesh", SphereMesh.new(), plane_dir)
	_check("Mk.box", MK.box(Vector3(0.6, 0.3, 0.9), Color.RED).mesh, plane_dir)
	_check("Mk.cyl", MK.cyl(0.2, 0.8, Color.GRAY).mesh, plane_dir)
	_check("Mk.cone", MK.cone(0.3, 0.6, Color.GRAY).mesh, plane_dir)
	_check("Mk.sphere", MK.sphere(0.25, Color.GRAY).mesh, plane_dir)
	_check("Mk.prism", MK.prism(Vector3(0.4, 0.5, 0.3), Color.GRAY).mesh, plane_dir)
	_check("Mk.torus shallow (annulus)", MK.torus(0.2, 0.4, Color.GRAY).mesh, Vector3(0.12, 1.0, 0.08).normalized())
	_check("Mk.torus steep (2 loops)", MK.torus(0.2, 0.4, Color.GRAY).mesh, Vector3(1.0, 0.25, 0.15).normalized())
	_check("Mk.torus oblique", MK.torus(0.2, 0.4, Color.GRAY).mesh, plane_dir)
	_check_miss()
	_check_instance()
	_check_convex()
	await _timing()
	print("RESULT errors=%d" % errors)
	quit(1 if errors > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("PASS ", what)
	else:
		errors += 1
		print("FAIL ", what)


func _check(name: String, mesh: Mesh, dir: Vector3) -> void:
	var aabb := mesh.get_aabb()
	var plane := Plane(dir, dir.dot(aabb.get_center()) + 0.013 * aabb.size.length())
	var res := S.slice(mesh, plane)
	var f: Mesh = res[0]
	var b: Mesh = res[1]
	if f == null or b == null or f == mesh or b == mesh:
		_ok(false, "%s: both halves exist" % name)
		return
	_ok(true, "%s: both halves exist" % name)
	_ok(_min_dist(f, plane) >= -1e-3, "%s: front vertices on front side (min %.5f)" % [name, _min_dist(f, plane)])
	_ok(-_max_dist(b, plane) >= -1e-3, "%s: back vertices on back side (max %.5f)" % [name, _max_dist(b, plane)])
	var a0 := _area(mesh, 0)
	var af := _area(f, 0)
	var ab := _area(b, 0)
	var cf := _area(f, 1)
	var cb := _area(b, 1)
	var rel := absf(af + ab - a0) / a0
	_ok(rel < 0.01, "%s: side area %.5f vs original %.5f (%.3f%%)" % [name, af + ab, a0, rel * 100.0])
	_ok(cf > 0.0 and cb > 0.0 and absf(cf - cb) < 1e-4 * maxf(cf, 1e-6) + 1e-7, "%s: cap areas %.5f / %.5f" % [name, cf, cb])
	var base_open := _open_edges(mesh)
	var of := _open_edges(f)
	var ob := _open_edges(b)
	_ok(of == 0 and ob == 0, "%s: halves closed, open/bad edges front=%d back=%d (original=%d)" % [name, of, ob, base_open])
	var wo := _winding(mesh, 0)
	var wf := _winding(f, 1)
	var wb := _winding(b, 1)
	_ok(wo != 0.0 and wf == wo and wb == wo, "%s: cap winding matches mesh (%.0f %.0f %.0f)" % [name, wo, wf, wb])


func _check_miss() -> void:
	var m := MK.box_mesh(Vector3.ONE)
	var r1 := S.slice(m, Plane(Vector3.UP, 5.0))
	_ok(r1[0] == null and r1[1] == m, "miss above: [null, mesh]")
	var r2 := S.slice(m, Plane(Vector3.UP, -5.0))
	_ok(r2[0] == m and r2[1] == null, "miss below: [mesh, null]")
	# Plane through the torus hole only: AABB crossed but no triangle.
	var t := MK.torus_mesh(0.3, 0.4)
	var r3 := S.slice(t, Plane(Vector3.UP, 0.0).normalized())
	_ok(r3[0] != null and r3[1] != null, "torus horizontal through centre cut")
	var r4 := S.slice(t, Plane(Vector3(1, 0, 0), 0.0))
	_ok(r4[0] != null and r4[1] != null, "torus vertical through hole cut")
	var r5 := S.slice(t, Plane(Vector3(1, 0, 1).normalized(), 0.5))
	_ok(r5[0] == null and r5[1] == t, "plane crossing the AABB corner but missing the torus: [null, mesh]")
	# Non-indexed ArrayMesh with vertex colours, plus a second surface with its own material.
	var src := BoxMesh.new().surface_get_arrays(0)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var dv := PackedVector3Array()
	var dn := PackedVector3Array()
	var dc := PackedColorArray()
	for i in si:
		dv.append(sv[i])
		dn.append(sn[i])
		dc.append(Color(sv[i].x + 0.5, sv[i].y + 0.5, sv[i].z + 0.5))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = dv
	arr[Mesh.ARRAY_NORMAL] = dn
	arr[Mesh.ARRAY_COLOR] = dc
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var ca := CylinderMesh.new().surface_get_arrays(0)
	var cv: PackedVector3Array = ca[Mesh.ARRAY_VERTEX]
	for i in cv.size():
		cv[i] += Vector3(0.3, 0.0, 0.2)
	ca[Mesh.ARRAY_VERTEX] = cv
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ca)
	var m0 := StandardMaterial3D.new()
	var m1 := StandardMaterial3D.new()
	am.surface_set_material(0, m0)
	am.surface_set_material(1, m1)
	_check("ArrayMesh non-indexed+colors, 2 surfaces", am, Vector3(0.35, 1.0, 0.45).normalized())
	var rr := S.slice(am, Plane(Vector3(0.35, 1.0, 0.45).normalized(), 0.05))
	var fm: ArrayMesh = rr[0]
	_ok(fm.get_surface_count() == 3 and fm.surface_get_material(0) == m0 and fm.surface_get_material(1) == m1
			and fm.surface_get_material(2) == m0, "multi-surface: materials kept, cap uses surface 0 material")
	var fc: PackedColorArray = fm.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	_ok(fc.size() == fm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(), "vertex colours carried over")


func _check_instance() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	parent.transform = Transform3D(Basis.from_euler(Vector3(0.3, 0.7, -0.2)).scaled(Vector3(1.3, 0.8, 1.1)), Vector3(2, 1, -3))
	var mi := MK.box(Vector3(0.5, 0.4, 0.7), Color.BLUE, Vector3(0.2, 0.1, 0.0), Vector3(10, 20, 30))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var wp := Plane(Vector3(0.2, 0.9, -0.3).normalized(), mi.global_position + Vector3(0.01, 0.0, 0.0))
	var cap := StandardMaterial3D.new()
	var r := S.cut_meshinstance(mi, wp, cap)
	var f: MeshInstance3D = r[0]
	var b: MeshInstance3D = r[1]
	_ok(f != null and b != null and not f.is_inside_tree(), "cut_meshinstance: two new instances")
	if f == null or b == null:
		parent.free()
		return
	_ok(f.transform.is_equal_approx(mi.global_transform), "cut_meshinstance: transform = source global transform")
	var worst := INF
	for v in _verts(f.mesh):
		worst = minf(worst, wp.distance_to(f.transform * v))
	for v in _verts(b.mesh):
		worst = minf(worst, -wp.distance_to(b.transform * v))
	_ok(worst >= -1e-3, "cut_meshinstance: halves on their world side (worst %.5f)" % worst)
	var last := f.mesh.get_surface_count() - 1
	_ok(f.get_surface_override_material(last) == cap and f.get_surface_override_material(0) == mi.material_override,
			"cut_meshinstance: cap material + source material kept")
	_ok(f.cast_shadow == mi.cast_shadow, "cut_meshinstance: cast_shadow kept")
	var r2 := S.cut_meshinstance(mi, wp)
	_ok((r2[0] as MeshInstance3D).material_override == mi.material_override, "cut_meshinstance: material_override kept without cap material")
	f.free()
	b.free()
	(r2[0] as Node).free()
	(r2[1] as Node).free()
	parent.free()


func _check_convex() -> void:
	var s1 := S.convex_shape(MK.sphere_mesh(0.3, 16))
	_ok(s1.points.size() >= 4 and s1.points.size() <= 64, "convex_shape sphere16: %d points" % s1.points.size())
	var s2 := S.convex_shape(MK.box_mesh(Vector3(1, 2, 3)))
	_ok(s2.points.size() == 8, "convex_shape box: %d points" % s2.points.size())
	var half: Mesh = S.slice(MK.cyl_mesh(0.3, 1.0), Plane(Vector3(0.3, 1, 0).normalized(), 0.05))[0]
	var s3 := S.convex_shape(half)
	_ok(s3.points.size() >= 4 and s3.points.size() <= 64, "convex_shape half cylinder: %d points" % s3.points.size())


func _timing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wp := Plane(Vector3(0.3, 1.0, 0.2).normalized(), 0.4)
	var parts: Array[MeshInstance3D] = []
	var holder := Node3D.new()
	root.add_child(holder)
	for i in 40:
		var mi: MeshInstance3D
		if i % 2 == 0:
			mi = MK.box(Vector3(rng.randf_range(0.1, 0.6), rng.randf_range(0.1, 0.6), rng.randf_range(0.1, 0.6)), Color.GRAY)
		else:
			mi = MK.cyl(rng.randf_range(0.05, 0.3), rng.randf_range(0.2, 0.8), Color.GRAY)
		# Put every part on the plane so that all 40 are really cut (worst case).
		var p := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
		p = wp.project(p) + wp.normal * rng.randf_range(-0.03, 0.03)
		mi.position = p
		mi.rotation = Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), 0)
		holder.add_child(mi)
		parts.append(mi)
	var best := INF
	var first := 0.0
	var cut := 0
	for run in 5:
		await process_frame
		var t0 := Time.get_ticks_usec()
		var outs := []
		for mi in parts:
			outs.append(S.cut_meshinstance(mi, wp))
		var dt := (Time.get_ticks_usec() - t0) / 1000.0
		if run == 0:
			first = dt
			for o in outs:
				if o[0] != null and o[1] != null:
					cut += 1
		best = minf(best, dt)
		for o in outs:
			for x in o:
				if x != null:
					(x as Node).free()
	print("TIME 40 Mk boxes/cylinders (%d cut in two): first %.2f ms, best %.2f ms" % [cut, first, best])
	_ok(best < 8.0 and cut >= 36, "timing under 8 ms")
	# Heavier mix with spheres and tori.
	var heavy: Array[MeshInstance3D] = []
	for i in 40:
		var mi: MeshInstance3D
		match i % 4:
			0: mi = MK.box(Vector3(0.3, 0.4, 0.5), Color.GRAY)
			1: mi = MK.cyl(0.2, 0.5, Color.GRAY)
			2: mi = MK.sphere(0.25, Color.GRAY)
			_: mi = MK.torus(0.15, 0.3, Color.GRAY)
		mi.position = wp.project(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
		holder.add_child(mi)
		heavy.append(mi)
	var hb := INF
	for run in 3:
		await process_frame
		await process_frame
		var t0 := Time.get_ticks_usec()
		var outs := []
		for mi in heavy:
			outs.append(S.cut_meshinstance(mi, wp))
		hb = minf(hb, (Time.get_ticks_usec() - t0) / 1000.0)
		for o in outs:
			for x in o:
				if x != null:
					(x as Node).free()
	print("TIME 40 mixed box/cyl/sphere/torus: best %.2f ms" % hb)
	var sb := INF
	for run in 5:
		await process_frame
		var tp := Time.get_ticks_usec()
		for mi in parts:
			S.slice(mi.mesh, mi.global_transform.affine_inverse() * wp)
		sb = minf(sb, (Time.get_ticks_usec() - tp) / 1000.0)
	print("TIME slice() only, 40 boxes/cylinders: best %.2f ms" % sb)
	var t1 := Time.get_ticks_usec()
	for mi in parts:
		S.convex_shape(mi.mesh)
	print("TIME convex_shape x40: %.2f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	holder.free()


# --- measuring helpers ---------------------------------------------------------

func _verts(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in mesh.get_surface_count():
		out.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	return out


func _min_dist(mesh: Mesh, plane: Plane) -> float:
	var m := INF
	for v in _verts(mesh):
		m = minf(m, plane.distance_to(v))
	return m


func _max_dist(mesh: Mesh, plane: Plane) -> float:
	var m := -INF
	for v in _verts(mesh):
		m = maxf(m, plane.distance_to(v))
	return m


## Triangle corners. which: 0 = non-cap surfaces, 1 = cap surface only, 2 = all.
func _tris(mesh: Mesh, which: int) -> PackedVector3Array:
	var src: PackedInt32Array = mesh.get_meta(S.META_SRC, PackedInt32Array())
	var out := PackedVector3Array()
	for s in mesh.get_surface_count():
		var is_cap := s < src.size() and src[s] < 0
		if (which == 0 and is_cap) or (which == 1 and not is_cap):
			continue
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if arr[Mesh.ARRAY_INDEX] != null and (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			for i in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
				out.append(v[i])
		else:
			out.append_array(v)
	return out


func _area(mesh: Mesh, which: int) -> float:
	var t := _tris(mesh, which)
	var a := 0.0
	for i in range(0, t.size(), 3):
		a += (t[i + 1] - t[i]).cross(t[i + 2] - t[i]).length() * 0.5
	return a


## +1/-1: majority sign of cross(b-a, c-a).normal over triangles.
func _winding(mesh: Mesh, which: int) -> float:
	var src: PackedInt32Array = mesh.get_meta(S.META_SRC, PackedInt32Array())
	var score := 0
	for s in mesh.get_surface_count():
		var is_cap := s < src.size() and src[s] < 0
		if (which == 0 and is_cap) or (which == 1 and not is_cap):
			continue
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		var cnt := idx.size() if idx.size() > 0 else v.size()
		for t in range(0, cnt, 3):
			var i0 := idx[t] if idx.size() > 0 else t
			var i1 := idx[t + 1] if idx.size() > 0 else t + 1
			var i2 := idx[t + 2] if idx.size() > 0 else t + 2
			var cr := (v[i1] - v[i0]).cross(v[i2] - v[i0])
			if cr.length_squared() < 1e-14:
				continue
			score += 1 if cr.dot(nr[i0]) > 0.0 else -1
	return signf(score)


## Directed edges (welded positions) that do not have exactly one twin in the
## opposite direction: 0 means closed and consistently wound.
func _open_edges(mesh: Mesh) -> int:
	var t := _tris(mesh, 2)
	var inv := 1.0 / (mesh.get_aabb().size.length() * 1e-4)
	var ids := {}
	var e := {}
	for i in range(0, t.size(), 3):
		var w := PackedInt32Array()
		for k in 3:
			var p := t[i + k]
			var key := Vector3i(roundi(p.x * inv), roundi(p.y * inv), roundi(p.z * inv))
			if not ids.has(key):
				ids[key] = ids.size()
			w.append(ids[key])
		if w[0] == w[1] or w[1] == w[2] or w[0] == w[2]:
			continue
		for k in 3:
			var d := Vector2i(w[k], w[(k + 1) % 3])
			e[d] = e.get(d, 0) + 1
	var bad := 0
	for d in e:
		if e[d] != 1 or e.get(Vector2i(d.y, d.x), 0) != 1:
			bad += 1
	return bad
