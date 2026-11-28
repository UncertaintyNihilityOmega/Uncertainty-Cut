class_name Slicer
extends RefCounted
## Cuts meshes along a plane (sharp-weapon kills). Static functions only.
##   Slicer.slice(mesh, local_plane, cap_mat)        -> [front_mesh, back_mesh]
##   Slicer.cut_meshinstance(mi, world_plane, cap_mat) -> [front_mi, back_mi]
##   Slicer.convex_shape(mesh)                        -> ConvexPolygonShape3D
## "Front" is the side the plane normal points to (distance >= 0).
## A mesh lying fully on one side is returned as-is (the original Mesh, not a copy).
## Cut halves are indexed ArrayMeshes: one surface per source surface that has
## triangles on that side (same material), plus a last "cap" surface that closes
## the cut. Meta META_SRC maps each output surface to its source surface (-1 = cap).
## Speed: both halves keep the whole source vertex array (shared normals/uv/...)
## plus the cut vertices; the other side's vertices are collapsed onto one vertex of
## the half, so their triangles have zero area (not drawn, no AABB/convex_shape bulge).

const META_SRC := "slicer_src_surfaces"


static func slice(mesh: Mesh, plane: Plane, cap_material: Material = null) -> Array:
	if mesh == null:
		return [null, null]
	var nrm := plane.normal
	var pd := plane.d
	var aabb := mesh.get_aabb()
	var dmin := INF
	var dmax := -INF
	for k in 8:
		var de := nrm.dot(aabb.get_endpoint(k)) - pd
		dmin = minf(dmin, de)
		dmax = maxf(dmax, de)
	if dmin >= 0.0:
		return [mesh, null]
	if dmax < 0.0:
		return [null, mesh]

	var inv_eps := 1.0 / (maxf(aabb.size.length(), 1e-3) * 1e-4)
	var weld := {}                      # Vector3i -> weld id
	var wpos := PackedVector3Array()    # weld id -> position
	var seg := PackedInt32Array()       # directed cut segments (weld ids), front-boundary direction
	var wind := 0.0                     # sign of cross(b-a, c-a).normal for front faces (Godot: -1)
	var first_mat: Material = null
	var front := ArrayMesh.new()
	var back := ArrayMesh.new()
	var fsrc := PackedInt32Array()
	var bsrc := PackedInt32Array()
	var am := mesh as ArrayMesh

	for s in mesh.get_surface_count():
		if am != null and am.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = mesh.surface_get_arrays(s)
		if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var smat: Material = mesh.surface_get_material(s)
		if s == 0:
			first_mat = smat
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n := verts.size()
		if n < 3:
			continue
		var normals := PackedVector3Array()
		if arrays[Mesh.ARRAY_NORMAL] != null:
			normals = arrays[Mesh.ARRAY_NORMAL]
		var tang := PackedFloat32Array()
		if arrays[Mesh.ARRAY_TANGENT] != null:
			tang = arrays[Mesh.ARRAY_TANGENT]
		var cols := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null:
			cols = arrays[Mesh.ARRAY_COLOR]
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var uv2s := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV2] != null:
			uv2s = arrays[Mesh.ARRAY_TEX_UV2]
		var idx := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			idx = arrays[Mesh.ARRAY_INDEX]
		var has_n := normals.size() == n
		var has_t := tang.size() == n * 4
		var has_c := cols.size() == n
		var has_uv := uvs.size() == n
		var has_uv2 := uv2s.size() == n
		if not has_n:
			normals = PackedVector3Array()
		if not has_t:
			tang = PackedFloat32Array()
		if not has_c:
			cols = PackedColorArray()
		if not has_uv:
			uvs = PackedVector2Array()
		if not has_uv2:
			uv2s = PackedVector2Array()
		if idx.is_empty():
			idx.resize(n - n % 3)
			for i in idx.size():
				idx[i] = i
		var icount := idx.size() - idx.size() % 3

		if wind == 0.0 and has_n:
			for t in range(0, icount, 3):
				var j0 := idx[t]
				var j1 := idx[t + 1]
				var j2 := idx[t + 2]
				var cr := (verts[j1] - verts[j0]).cross(verts[j2] - verts[j0])
				if cr.length_squared() > 1e-12:
					wind = signf(cr.dot(normals[j0] + normals[j1] + normals[j2]))
					break

		# Vertex pass: signed distances, and the first vertex on each side (the anchors).
		var dist := PackedFloat64Array()
		dist.resize(n)
		var sd := PackedByteArray()      # 1 = front, 0 = back
		sd.resize(n)
		var fa := -1
		var ba := -1
		for i in n:
			var dd := nrm.dot(verts[i]) - pd
			dist[i] = dd
			if dd >= 0.0:
				sd[i] = 1
				if fa < 0:
					fa = i
			elif ba < 0:
				ba = i
		# Each half collapses the other side's vertices onto its own anchor vertex,
		# so the other side's triangles become zero-area (never drawn) and the index
		# array can be kept whole: only crossing triangles are rewritten below.
		var fp := verts.duplicate()
		var bp := verts.duplicate()
		if fa >= 0 and ba >= 0:
			var fanc := verts[fa]
			var banc := verts[ba]
			for i in n:
				if dist[i] >= 0.0:
					bp[i] = banc
				else:
					fp[i] = fanc
		var fi := idx.duplicate()
		var bi := idx.duplicate()
		if icount != idx.size():
			fi.resize(icount)
			bi.resize(icount)

		# Triangle pass. Cut vertex k gets index n + k in both halves.
		var lseg := PackedInt32Array()
		var edge := {}
		var slot_f := PackedInt32Array()  # cut slot -> front vertex of the edge
		var slot_b := PackedInt32Array()  # cut slot -> back vertex of the edge
		for t in range(0, icount, 3):
			var ks := sd[idx[t]] + sd[idx[t + 1]] + sd[idx[t + 2]]
			if ks == 0 or ks == 3:
				continue
			# a = the lone vertex (alone on its side), (a, b, c) keeps the winding.
			var lone := 1 if ks == 1 else 0
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			if sd[b] == lone:
				a = idx[t + 1]
				b = idx[t + 2]
				c = idx[t]
			elif sd[c] == lone:
				a = idx[t + 2]
				b = idx[t]
				c = idx[t + 1]
			# Cut slots of edges a-b and c-a, keyed front*n+back so both triangles of an edge share it.
			var ka := a * n + b if lone == 1 else b * n + a
			var ab: int = edge.get(ka, -1)
			if ab < 0:
				ab = slot_f.size()
				edge[ka] = ab
				if lone == 1:
					slot_f.append(a)
					slot_b.append(b)
				else:
					slot_f.append(b)
					slot_b.append(a)
			var kc := a * n + c if lone == 1 else c * n + a
			var ca: int = edge.get(kc, -1)
			if ca < 0:
				ca = slot_f.size()
				edge[kc] = ca
				if lone == 1:
					slot_f.append(a)
					slot_b.append(c)
				else:
					slot_f.append(c)
					slot_b.append(a)
			if lone == 1:
				fi[t] = a
				fi[t + 1] = n + ab
				fi[t + 2] = n + ca
				bi[t] = n + ab
				bi[t + 1] = b
				bi[t + 2] = c
				bi.append(n + ab)
				bi.append(c)
				bi.append(n + ca)
				lseg.append(ab)
				lseg.append(ca)
			else:
				bi[t] = a
				bi[t + 1] = n + ab
				bi[t + 2] = n + ca
				fi[t] = n + ab
				fi[t + 1] = b
				fi[t + 2] = c
				fi.append(n + ab)
				fi.append(c)
				fi.append(n + ca)
				lseg.append(ca)
				lseg.append(ab)

		# Cut vertices (attributes shared by both halves); welded by position for the caps.
		var lw := PackedInt32Array()
		lw.resize(slot_f.size())
		for k in slot_f.size():
			var f := slot_f[k]
			var g := slot_b[k]
			var df := dist[f]
			var w := df / (df - dist[g])
			var p := verts[f].lerp(verts[g], w)
			fp.append(p)
			bp.append(p)
			if has_n:
				normals.append(normals[f].lerp(normals[g], w).normalized())
			if has_t:
				var tf := f * 4
				var tg := g * 4
				tang.append(lerpf(tang[tf], tang[tg], w))
				tang.append(lerpf(tang[tf + 1], tang[tg + 1], w))
				tang.append(lerpf(tang[tf + 2], tang[tg + 2], w))
				tang.append(tang[tf + 3])
			if has_c:
				cols.append(cols[f].lerp(cols[g], w))
			if has_uv:
				uvs.append(uvs[f].lerp(uvs[g], w))
			if has_uv2:
				uv2s.append(uv2s[f].lerp(uv2s[g], w))
			var key := Vector3i(roundi(p.x * inv_eps), roundi(p.y * inv_eps), roundi(p.z * inv_eps))
			var wid: int = weld.get(key, -1)
			if wid < 0:
				wid = wpos.size()
				wpos.append(p)
				weld[key] = wid
			lw[k] = wid
		for q in range(0, lseg.size(), 2):
			var wa := lw[lseg[q]]
			var wb := lw[lseg[q + 1]]
			if wa != wb:
				seg.append(wa)
				seg.append(wb)

		if fa >= 0:
			front.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _pack(fp, normals, tang, cols, uvs, uv2s, fi))
			front.surface_set_material(front.get_surface_count() - 1, smat)
			fsrc.append(s)
		if ba >= 0:
			back.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _pack(bp, normals, tang, cols, uvs, uv2s, bi))
			back.surface_set_material(back.get_surface_count() - 1, smat)
			bsrc.append(s)

	if front.get_surface_count() == 0 or back.get_surface_count() == 0:
		# Everything ended up on one side (e.g. the plane only crossed the AABB).
		return [mesh, null] if back.get_surface_count() == 0 else [null, mesh]

	# Caps.
	if seg.size() >= 6:
		if wind == 0.0:
			wind = -1.0
		var cap := _cap(wpos, seg, nrm, pd, -wind)
		var cpts: PackedVector3Array = cap[0]
		var ctri: PackedInt32Array = cap[1]
		var c2: PackedVector2Array = cap[2]
		if ctri.size() >= 3:
			var cm: Material = cap_material if cap_material != null else first_mat
			var nf := PackedVector3Array()
			nf.resize(cpts.size())
			nf.fill(-nrm)
			var nb := PackedVector3Array()
			nb.resize(cpts.size())
			nb.fill(nrm)
			var rtri := ctri.duplicate()
			rtri.reverse()
			var e3 := PackedFloat32Array()
			var ec := PackedColorArray()
			var e2 := PackedVector2Array()
			front.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _pack(cpts, nf, e3, ec, c2, e2, ctri))
			front.surface_set_material(front.get_surface_count() - 1, cm)
			fsrc.append(-1)
			back.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _pack(cpts, nb, e3, ec, c2, e2, rtri))
			back.surface_set_material(back.get_surface_count() - 1, cm)
			bsrc.append(-1)
	front.set_meta(META_SRC, fsrc)
	back.set_meta(META_SRC, bsrc)
	return [front, back]


## Cuts a MeshInstance3D by a world-space plane. Returns two NEW MeshInstance3D
## (not in the tree; transform = the source's global transform, which the caller
## should apply as global_transform), or null for an empty side.
static func cut_meshinstance(mi: MeshInstance3D, world_plane: Plane, cap_material: Material = null) -> Array:
	if mi == null or mi.mesh == null:
		return [null, null]
	var xf := mi.global_transform if mi.is_inside_tree() else mi.transform
	var halves := slice(mi.mesh, xf.affine_inverse() * world_plane, cap_material)
	var out := [null, null]
	for h in 2:
		var m: Mesh = halves[h]
		if m == null:
			continue
		var o := MeshInstance3D.new()
		o.mesh = m
		o.transform = xf
		o.material_overlay = mi.material_overlay
		o.cast_shadow = mi.cast_shadow
		if m == mi.mesh:
			o.material_override = mi.material_override
			for s in mi.get_surface_override_material_count():
				o.set_surface_override_material(s, mi.get_surface_override_material(s))
		elif mi.material_override != null and cap_material == null:
			o.material_override = mi.material_override
		else:
			var src: PackedInt32Array = m.get_meta(META_SRC, PackedInt32Array())
			for s in src.size():
				var mat: Material = null
				if src[s] < 0:
					mat = cap_material if cap_material != null else _effective(mi, 0)
				else:
					mat = _effective(mi, src[s])
				if mat != null:
					o.set_surface_override_material(s, mat)
		out[h] = o
	return out


## Convex collision shape from the mesh's used vertices (deduplicated, at most max_points).
static func convex_shape(mesh: Mesh, max_points := 64) -> ConvexPolygonShape3D:
	var shape := ConvexPolygonShape3D.new()
	if mesh == null:
		return shape
	var aabb := mesh.get_aabb()
	var inv_eps := 1.0 / (maxf(aabb.size.length(), 1e-3) * 1e-4)
	var seen := {}
	var pts := PackedVector3Array()
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var used := PackedByteArray()
		used.resize(verts.size())
		if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			for i in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
				used[i] = 1
		else:
			used.fill(1)
		for i in verts.size():
			if used[i] == 0:
				continue
			var p := verts[i]
			var key := Vector3i(roundi(p.x * inv_eps), roundi(p.y * inv_eps), roundi(p.z * inv_eps))
			if not seen.has(key):
				seen[key] = true
				pts.append(p)
	if pts.size() > max_points:
		# Keep the point farthest from the centre in each cell of a coarse grid.
		var lo := pts[0]
		var hi := pts[0]
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		var ctr := (lo + hi) * 0.5
		var size := (hi - lo).max(Vector3.ONE * 1e-4)
		for g in range(7, 0, -1):
			var best := {}
			for p in pts:
				var r := (p - lo) / size * g
				var key := Vector3i(clampi(int(r.x), 0, g - 1), clampi(int(r.y), 0, g - 1), clampi(int(r.z), 0, g - 1))
				if not best.has(key):
					best[key] = p
				else:
					var cur: Vector3 = best[key]
					if (p - ctr).length_squared() > (cur - ctr).length_squared():
						best[key] = p
			if best.size() <= max_points:
				pts = PackedVector3Array(best.values())
				break
	shape.points = pts
	return shape


# --- internals ---------------------------------------------------------------

static func _effective(mi: MeshInstance3D, s: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	if s < mi.get_surface_override_material_count():
		return mi.get_surface_override_material(s)
	return null




static func _pack(p: PackedVector3Array, nr: PackedVector3Array, t: PackedFloat32Array, c: PackedColorArray,
		uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array) -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	if nr.size() > 0:
		arr[Mesh.ARRAY_NORMAL] = nr
	if t.size() > 0:
		arr[Mesh.ARRAY_TANGENT] = t
	if c.size() > 0:
		arr[Mesh.ARRAY_COLOR] = c
	if uv.size() > 0:
		arr[Mesh.ARRAY_TEX_UV] = uv
	if uv2.size() > 0:
		arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


## Cap triangulation. Returns [points3d, triangles (front-cap winding), points2d (cap UVs)].
## want = required sign of each triangle's area in the plane basis (u, v), u x v = normal.
static func _cap(wpos: PackedVector3Array, seg: PackedInt32Array, nrm: Vector3, pd: float, want: float) -> Array:
	var m := wpos.size()
	var u := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := nrm.cross(u)
	var pts := wpos
	var p2 := PackedVector2Array()
	p2.resize(m)
	for i in m:
		p2[i] = Vector2(wpos[i].dot(u), wpos[i].dot(v))
	var tris := PackedInt32Array()

	# Chain directed segments into closed loops.
	var nxt := PackedInt32Array()
	nxt.resize(m)
	nxt.fill(-1)
	var ok := true
	for q in range(0, seg.size(), 2):
		if nxt[seg[q]] != -1:
			ok = false
			break
		nxt[seg[q]] = seg[q + 1]
	var loops: Array[PackedInt32Array] = []
	var polys: Array[PackedVector2Array] = []
	if ok:
		var seen := PackedByteArray()
		seen.resize(m)
		for s in m:
			if nxt[s] == -1 or seen[s] != 0:
				continue
			var lp := PackedInt32Array()
			var poly := PackedVector2Array()
			var cur := s
			while cur != -1 and seen[cur] == 0:
				seen[cur] = 1
				lp.append(cur)
				poly.append(p2[cur])
				cur = nxt[cur]
			if cur != s:
				ok = false
				break
			if lp.size() >= 3:
				loops.append(lp)
				polys.append(poly)
	if ok and loops.size() == 1:
		tris = _orient(_fill(loops[0], polys[0]), p2, want)
	elif ok and loops.size() > 1:
		var areas := PackedFloat64Array()
		var big := 0
		for li in loops.size():
			areas.append(_area2(polys[li]))
			if absf(areas[li]) > absf(areas[big]):
				big = li
		var osign := signf(areas[big])
		var holes_of := {}
		var outers: Array[int] = []
		for li in loops.size():
			if signf(areas[li]) == osign:
				outers.append(li)
		for li in loops.size():
			if signf(areas[li]) == osign:
				continue
			for o in outers:
				if Geometry2D.is_point_in_polygon(polys[li][0], polys[o]):
					if not holes_of.has(o):
						holes_of[o] = []
					holes_of[o].append(li)
					break
		for o in outers:
			var hs: Array = holes_of.get(o, [])
			if hs.is_empty():
				tris.append_array(_orient(_fill(loops[o], polys[o]), p2, want))
			elif hs.size() == 1:
				tris.append_array(_orient(_stitch(loops[o], loops[hs[0]], p2), p2, want))
			else:
				var ids := loops[o].duplicate()
				for h in hs:
					ids.append_array(loops[h])
				var q2 := PackedVector2Array()
				for id in ids:
					q2.append(p2[id])
				var dt := Geometry2D.triangulate_delaunay(q2)
				for k in range(0, dt.size(), 3):
					var cen := (q2[dt[k]] + q2[dt[k + 1]] + q2[dt[k + 2]]) / 3.0
					if not Geometry2D.is_point_in_polygon(cen, polys[o]):
						continue
					var inside_hole := false
					for h in hs:
						if Geometry2D.is_point_in_polygon(cen, polys[h]):
							inside_hole = true
							break
					if not inside_hole:
						var one := PackedInt32Array([ids[dt[k]], ids[dt[k + 1]], ids[dt[k + 2]]])
						tris.append_array(_orient(one, p2, want))
	else:
		# Fallback: convex hull of all cut points.
		pts = wpos.duplicate()
		var hull := Geometry2D.convex_hull(p2)
		if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
			hull.resize(hull.size() - 1)
		var base := pts.size()
		for h in hull:
			pts.append(u * h.x + v * h.y + nrm * pd)
			p2.append(h)
		for k in range(1, hull.size() - 1):
			tris.append(base)
			tris.append(base + k)
			tris.append(base + k + 1)
		tris = _orient(tris, p2, want)
	return [pts, tris, p2]


## One simple loop: ear clipping (handles non-convex), fan if that fails.
static func _fill(lp: PackedInt32Array, poly: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var ti := Geometry2D.triangulate_polygon(poly)
	if ti.size() >= 3:
		for k in ti:
			out.append(lp[k])
	else:
		for k in range(1, lp.size() - 1):
			out.append(lp[0])
			out.append(lp[k])
			out.append(lp[k + 1])
	return out


## Flips a consistently wound triangle group so its area sign matches want.
static func _orient(tris: PackedInt32Array, p2: PackedVector2Array, want: float) -> PackedInt32Array:
	for q in range(0, tris.size(), 3):
		var a := p2[tris[q]]
		var e1 := p2[tris[q + 1]] - a
		var e2 := p2[tris[q + 2]] - a
		var cr := e1.x * e2.y - e1.y * e2.x
		if absf(cr) > 1e-12:
			if cr * want < 0.0:
				tris.reverse()
			break
	return tris


static func _area2(poly: PackedVector2Array) -> float:
	var s := 0.0
	var k := poly.size()
	for i in k:
		var a := poly[i]
		var b := poly[(i + 1) % k]
		s += a.x * b.y - a.y * b.x
	return s * 0.5


## Annulus between an outer loop and one hole: both star-shaped around the hole centre.
static func _stitch(outer: PackedInt32Array, hole: PackedInt32Array, p2: PackedVector2Array) -> PackedInt32Array:
	var c := Vector2.ZERO
	for h in hole:
		c += p2[h]
	c /= hole.size()
	var o := _by_angle(outer, p2, c)
	var i := _by_angle(hole, p2, c)
	var oi: PackedInt32Array = o[0]
	var oa: PackedFloat64Array = o[1]
	var ii: PackedInt32Array = i[0]
	var ia: PackedFloat64Array = i[1]
	var np := oi.size()
	var nq := ii.size()
	var a := 0
	var b := 0
	var out := PackedInt32Array()
	while a < np or b < nq:
		var na := INF
		if a < np:
			na = oa[a + 1] if a + 1 < np else oa[0] + TAU
		var nb := INF
		if b < nq:
			nb = ia[b + 1] if b + 1 < nq else ia[0] + TAU
		if na <= nb:
			out.append(oi[a % np])
			out.append(oi[(a + 1) % np])
			out.append(ii[b % nq])
			a += 1
		else:
			out.append(oi[a % np])
			out.append(ii[(b + 1) % nq])
			out.append(ii[b % nq])
			b += 1
	return out


## Loop ids sorted counter-clockwise around c, starting at the smallest angle.
static func _by_angle(lp: PackedInt32Array, p2: PackedVector2Array, c: Vector2) -> Array:
	var ids := lp.duplicate()
	var poly := PackedVector2Array()
	for id in ids:
		poly.append(p2[id])
	if _area2(poly) < 0.0:
		ids.reverse()
	var k := ids.size()
	var ang := PackedFloat64Array()
	ang.resize(k)
	var start := 0
	for j in k:
		var d := p2[ids[j]] - c
		ang[j] = fposmod(atan2(d.y, d.x), TAU)
		if ang[j] < ang[start]:
			start = j
	var rid := PackedInt32Array()
	var rang := PackedFloat64Array()
	for j in k:
		rid.append(ids[(start + j) % k])
		rang.append(ang[(start + j) % k])
	return [rid, rang]
