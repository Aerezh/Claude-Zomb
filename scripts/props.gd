extends RefCounted
## Detailed prop meshes for the maps (the PS2 pass). Each is built once and
## cached, then shared by every instance, so the map's batcher still merges
## them per material and chunk. All single-surface ArrayMeshes, in metres.

static var _cache := {}


# ------------------------------------------------------------------ builders

## A surface of revolution about +Y from a profile of (radius, height) points,
## smooth-shaded round, with normals from the profile's slope.
static func lathe(profile: Array, segs: int = 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in n - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var d := b - a
		var pn := Vector2(d.y, -d.x).normalized()          # outward in (r, y)
		for k in segs:
			var t0 := TAU * k / segs
			var t1 := TAU * (k + 1) / segs
			var c0 := Vector3(cos(t0), 0, sin(t0))
			var c1 := Vector3(cos(t1), 0, sin(t1))
			var v := [c0 * a.x + Vector3.UP * a.y, c1 * a.x + Vector3.UP * a.y, c1 * b.x + Vector3.UP * b.y, c0 * b.x + Vector3.UP * b.y]
			var nn := [c0 * pn.x + Vector3.UP * pn.y, c1 * pn.x + Vector3.UP * pn.y, c1 * pn.x + Vector3.UP * pn.y, c0 * pn.x + Vector3.UP * pn.y]
			var uv := [Vector2(t0 * 0.5, -a.y), Vector2(t1 * 0.5, -a.y), Vector2(t1 * 0.5, -b.y), Vector2(t0 * 0.5, -b.y)]
			for q in [0, 2, 1, 0, 3, 2]:
				st.set_normal((nn[q] as Vector3).normalized())
				st.set_uv(uv[q])
				st.add_vertex(v[q])
	return st.commit()


## A prism from an outline in (z, y) metres, `w` wide in x, edges rounded by `bev`.
static func extrude(pts: Array, w: float, bev: float = 0.01) -> ArrayMesh:
	var outl := PackedVector2Array()
	for q in pts:
		outl.append(q)
	var area := 0.0
	for i in outl.size():
		area += outl[i].x * outl[(i + 1) % outl.size()].y - outl[(i + 1) % outl.size()].x * outl[i].y
	if area < 0.0:
		outl.reverse()
	var n := outl.size()
	var nrm := PackedVector2Array()
	nrm.resize(n)
	for i in n:
		var t := (outl[(i + 1) % n] - outl[(i - 1 + n) % n]).normalized()
		nrm[i] = Vector2(t.y, -t.x)
	var inset := PackedVector2Array()
	for i in n:
		inset.append(outl[i] - nrm[i] * bev)
	var hw := w * 0.5
	var rings := [[inset, -hw, -1.0], [outl, -hw + bev, 0.0], [outl, hw - bev, 0.0], [inset, hw, 1.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vtx := func(poly: PackedVector2Array, i: int, x: float, side: float) -> void:
		var nn := Vector3(side * 0.7, nrm[i].y, nrm[i].x).normalized() if side != 0.0 else Vector3(0, nrm[i].y, nrm[i].x)
		st.set_normal(nn)
		st.set_uv(Vector2(poly[i].x + x, -poly[i].y))
		st.add_vertex(Vector3(x, poly[i].y, poly[i].x))
	for r in 3:
		var A: Array = rings[r]
		var B: Array = rings[r + 1]
		for i in n:
			var j := (i + 1) % n
			vtx.call(A[0], i, A[1], A[2])
			vtx.call(A[0], j, A[1], A[2])
			vtx.call(B[0], j, B[1], B[2])
			vtx.call(A[0], i, A[1], A[2])
			vtx.call(B[0], j, B[1], B[2])
			vtx.call(B[0], i, B[1], B[2])
	var tri := Geometry2D.triangulate_polygon(inset)
	if tri.is_empty():
		tri = Geometry2D.triangulate_polygon(outl)
	for side in [-1.0, 1.0]:
		for k in range(0, tri.size(), 3):
			var ids := [tri[k], tri[k + 2], tri[k + 1]] if side < 0.0 else [tri[k], tri[k + 1], tri[k + 2]]
			for id in ids:
				st.set_normal(Vector3(side, 0, 0))
				st.set_uv(Vector2(inset[id].x, -inset[id].y))
				st.add_vertex(Vector3(side * hw, inset[id].y, inset[id].x))
	return st.commit()


## Append a mesh, transformed, into a SurfaceTool (for merging parts into one prop).
static func _put(st: SurfaceTool, m: Mesh, xf: Transform3D) -> void:
	st.append_from(m, 0, xf)


# ------------------------------------------------------------------ props

# ---------------------------------------------------------------- Blender-built props
# Modelled in Blender (tools/blender/props.py -> assets/models/props.glb), at the
# sizes and origins the old builders had. A mesh carries its baked material as
# meta "kit_mat" (or an Array, one per surface) and "tint_k": how much of the
# map's own colour it takes (0: none). dress() puts them on a MeshInstance3D.

const KIT := "res://assets/models/props.glb"


static func _k(name: String) -> Array:
	return Kit.parts(KIT)[name]


static func _kit(name: String, tint_k: float = 0.0) -> ArrayMesh:
	var e: Array = _k(name)
	var m: ArrayMesh = e[0]
	m.set_meta("kit_mat", e[1])
	m.set_meta("tint_k", tint_k)
	return m


## A copy of a kit mesh, transformed (scaled crates and sandbags), with its material.
static func _kit_xf(name: String, key: String, xf: Transform3D) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var e: Array = _k(name)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(e[0], 0, xf)
	var m := st.commit()
	m.set_meta("kit_mat", e[1])
	m.set_meta("tint_k", 0.0)
	_cache[key] = m
	return m


## Give `mi` its mesh's baked material(s), tinted by `fallback`'s colour where the
## mesh takes one; meshes without a kit material just get `fallback`.
static func dress(mi: MeshInstance3D, fallback: Material) -> void:
	var m := mi.mesh
	if m == null or not m.has_meta("kit_mat"):
		mi.material_override = fallback
		return
	var km = m.get_meta("kit_mat")
	if km is Array:
		for i in (km as Array).size():
			mi.set_surface_override_material(i, km[i])
		return
	var k: float = m.get_meta("tint_k", 0.0)
	if k > 0.0 and fallback is ShaderMaterial:
		var t = (fallback as ShaderMaterial).get_shader_parameter("tint")
		if t is Color:
			mi.material_override = Kit.tinted(km, Color((t as Color).r * k, (t as Color).g * k, (t as Color).b * k))
			return
	mi.material_override = km


## An oil drum, 0.58 m across and 0.88 m tall, on the ground: painted (the map's colour), dented, rusting.
static func drum() -> ArrayMesh:
	return _kit("drum", 0.65)


## The burn barrel (dented, rusted through, air holes punched round its foot)
## and its glow band inside, which the map lights from within.
static func burn_barrel() -> Array:
	return [_kit("burn_barrel"), _k("burn_glow")[0]]


## A hanging hoist chain `length` long from y = 0 down, a hook in its last link:
## two surfaces (the links, the hook), each with its own baked material.
static func chain(length: float) -> ArrayMesh:
	var key := "chain%.1f" % length
	if _cache.has(key):
		return _cache[key]
	var link: Array = _k("link")
	var hook: Array = _k("hook")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pitch := 0.076
	var n := int(length / pitch)
	for i in n:
		st.append_from(link[0], 0, Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), Vector3(0, -i * pitch - 0.03, 0)))
	var m := st.commit()
	var hs := SurfaceTool.new()
	hs.begin(Mesh.PRIMITIVE_TRIANGLES)
	hs.append_from(hook[0], 0, Transform3D(Basis(), Vector3(0, -(n - 1) * pitch - 0.03 - 0.06, 0)))
	hs.commit(m)
	m.set_meta("kit_mat", [link[1], hook[1]])
	_cache[key] = m
	return m


## A sandbag `size` big (modelled at 0.62 x 0.3 x 0.42), centred.
static func sandbag(size: Vector3) -> ArrayMesh:
	var key := "bag%.2f,%.2f,%.2f" % [size.x, size.y, size.z]
	return _kit_xf("sandbag", key, Transform3D(Basis.from_scale(size / Vector3(0.62, 0.3, 0.42)), Vector3.ZERO))


## A wooden crate `s` on a side, centred (modelled at 1 m, standing on y = 0).
static func crate(s: float) -> ArrayMesh:
	return _kit_xf("crate", "crate%.2f" % s, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, -0.5 * s, 0)))


## A pallet, 1.2 x 1.2 m, on the ground.
static func pallet() -> ArrayMesh:
	return _kit("pallet")


static func nail() -> ArrayMesh:
	return _kit("nail")


## A concrete jersey barrier, 2.4 m long along x (its profile in z/y), on the ground.
static func jersey() -> ArrayMesh:
	return _kit("jersey")


## A dead sedan: {"body" (painted: the map's colour), "glass", "tyres", "trim", "lights"}.
static func car() -> Dictionary:
	return {"body": _kit("car_body", 0.55), "glass": _kit("car_glass"), "tyres": _kit("car_tyres"),
		"trim": _kit("car_trim"), "lights": _kit("car_lights")}
