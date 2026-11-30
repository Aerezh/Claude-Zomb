extends RefCounted
## THE SLAUGHTERHOUSE's props (scripts/maps/slaughterhouse.gd places them):
## the dead pigs lying, hanging and heaped in the pit, the severed limbs, the
## butchers' benches and blocks, blood pools, pen fences, meat rails and their
## hooks, the hanging lamps, the strip curtains and the plant's machines.
##
## Every function is static and deterministic from its `seed` (its own
## RandomNumberGenerator; never the global one), so every peer builds the same
## map. Nothing touches the scene tree except pile() and limb_multimesh().
##
## The part format: {"mesh": ArrayMesh (one surface, normals, UVs, vertex
## colours), "mat": Material, "xf": Transform3D}, one part per material. The
## map makes one MeshInstance3D per part with material_override = part.mat,
## and optimise() merges them per material and cell. UVs are baked in metres
## (a box projection in the prop's own space times the material's repeat), so
## merging never shifts a texture. Vertex colours carry the rot, gore, frost,
## paint and grime; the PS2 shader multiplies them in (use_vcol). Textures
## come from tools/slaughter/tex_props.py (assets/textures/slaughter/slp_*),
## registered into Art.tex at runtime, plus Art's own (stainless, metal, rust,
## wood, darkwood, cloth, concrete, white).
##
## Conventions: metres; origin on the floor (under the belly centre for a
## lying carcass, the floor centre for furniture and machines, the mount for
## anything that hangs); a pig's snout points -Z; furniture fronts face +Z;
## wall-hung things (corkboard, calendar) have their back on z = 0.
## Builds are cached per argument list (same arguments -> shared meshes).

const TEXD := "res://assets/textures/slaughter/"
## The dead pigs are parametric (scripts/maps/pig_carcass.gd: state, pose meshes, the pig
## shader, runtime wounds). carcass() / hanging_carcass() / carcass_low() below are thin
## wrappers that turn their old arguments into a state; pile() lays out the pit's rotting dead.
const PC := preload("res://scripts/maps/pig_carcass.gd")


## A fresh pig registry for a map being built (rows from 0; uploads once a frame; freed with it).
static func pigs_begin(owner_node: Node) -> void:
	PC.begin(owner_node)


## Places a carcass part from carcass() / hanging_carcass() as a real pig node (three
## levels of detail with visibility ranges, never batched: merging would drop the
## per-vertex part / blood data). Its row is the one the wrapper wrote.
static func pig_node(parent: Node3D, part: Dictionary, xf: Transform3D) -> Node3D:
	return PC.spawn(parent, part["pig_state"], xf, "props", int(part.get("pig_row", -1)))

## texture repeats (UV units per metre) per material key
const UVK := {
	"pigskin": 1.6, "pigskin_frozen": 1.6, "meat": 3.0, "fat_bone": 2.0, "gore": 2.5, "offal": 2.2,
	"wood_block": 1.55, "steel": 1.0, "galv": 1.0, "rust_steel": 1.0, "enamel": 1.0, "rubber": 1.0,
	"blood_pool": 1.0, "blood_frozen": 1.0, "scum_water": 0.5, "paper": 1.0, "cloth": 2.0,
	"plastic": 1.0, "pile": 1.0 / 12.0, "wood": 1.0, "darkwood": 1.0, "cork": 2.0,
}

static var _mats := {}
static var _memo := {}


# =================================================================== materials

static func _tex(name: String) -> String:
	if Art.tex.has(name):
		return name
	var p := TEXD + name + ".png"
	if ResourceLoader.exists(p):
		Art.tex[name] = load(p)
		return name
	return ""


static func _sm(tname: String, fallback: String, tint: Color, rough: float, spec: float, bump := 0.0) -> ShaderMaterial:
	var n := _tex(tname) if tname.begins_with("slp_") else tname
	if n == "":
		n = fallback
	var m: ShaderMaterial = Art.mat(n, tint, 0, 1.0).duplicate()
	m.set_shader_parameter("use_vcol", true)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("spec", spec)
	m.set_shader_parameter("bump", bump)
	return m


## The props' materials (cached; their own instances, so only props use them).
static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"pigskin": m = _sm("slp_pigskin", "skin", Color.WHITE, 0.5, 0.32, 0.0015)
		"pigskin_frozen": m = _sm("slp_pigskin", "skin", Color(1.0, 1.14, 1.24), 0.85, 0.22, 0.002)   # frost over the pink
		"meat": m = _sm("slp_meat", "flesh", Color.WHITE, 0.25, 0.7, 0.002)
		"fat_bone": m = _sm("concrete", "concrete", Color(1.0, 0.94, 0.8), 0.45, 0.4)
		"gore": m = _sm("slp_meat", "flesh", Color(0.55, 0.16, 0.13), 0.15, 0.85, 0.001)
		"offal": m = _sm("slp_offal", "flesh", Color.WHITE, 0.15, 0.85, 0.003)
		"wood_block": m = _sm("slp_wood_bloody", "darkwood", Color(0.7, 0.56, 0.5), 0.75, 0.2, 0.002)
		"wood": m = _sm("wood", "wood", Color(0.9, 0.85, 0.8), 0.8, 0.15)
		"darkwood": m = _sm("darkwood", "darkwood", Color.WHITE, 0.6, 0.25)
		"cork": m = _sm("concrete", "concrete", Color(0.62, 0.45, 0.3), 0.9, 0.1)
		"steel":
			var s: ShaderMaterial = Art.mat("stainless", Color(0.78, 0.78, 0.76), 0, 1.0).duplicate()
			s.set_shader_parameter("rough", 0.42)
			s.set_shader_parameter("shine", 0.55)
			m = s
		"galv": m = _sm("metal", "metal", Color(0.85, 0.88, 0.9), 0.5, 0.45)
		"rust_steel": m = _sm("rust", "rust", Color(0.85, 0.8, 0.75), 0.8, 0.2)
		"enamel": m = _sm("white", "white", Color(0.86, 0.85, 0.8), 0.35, 0.5)
		"blood_pool": m = _sm("white", "white", Color(0.32, 0.035, 0.03), 0.05, 1.0)
		"blood_frozen": m = _sm("white", "white", Color(0.78, 0.6, 0.62), 0.9, 0.25)
		"scum_water": m = _sm("concrete", "concrete", Color(0.32, 0.3, 0.24), 0.1, 0.85)
		"paper": m = _sm("white", "white", Color(0.82, 0.8, 0.7), 0.9, 0.1)
		"cloth": m = _sm("cloth", "cloth", Color(0.85, 0.85, 0.8), 0.9, 0.1)
		"plastic": m = _sm("white", "white", Color.WHITE, 0.5, 0.3)
		"pile": m = _sm("slp_pile", "flesh", Color.WHITE, 0.4, 0.45, 0.004)
		"rubber":
			var r := StandardMaterial3D.new()
			r.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			r.cull_mode = BaseMaterial3D.CULL_DISABLED
			r.vertex_color_use_as_albedo = true
			r.albedo_color = Color(0.78, 0.82, 0.76, 0.45)
			r.roughness = 0.3
			r.metallic_specular = 0.6
			m = r
		_:
			m = _sm("white", "white", Color(1, 0, 1), 0.5, 0.3)
	_mats[key] = m
	return m


# =================================================================== geometry

## Triangles per material key, non-indexed: [verts, normals, colours]. Every
## triangle is wound to face its normals (Godot's front faces: cross(b - a,
## c - a) against the normal), so callers never think about winding.
class Geo:
	var a := {}
	var xf := Transform3D()
	var nb := Basis()

	func set_xf(t: Transform3D) -> void:
		xf = t
		nb = t.basis.inverse().transposed()

	func arr(key: String) -> Array:
		if not a.has(key):
			a[key] = [[], [], []]       # plain Arrays: appended in place (packed ones copy on write)
		return a[key]

	func tri(key: String, p0: Vector3, p1: Vector3, p2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
		var q0 := xf * p0
		var q1 := xf * p1
		var q2 := xf * p2
		var fn := (q1 - q0).cross(q2 - q0)
		if fn.length_squared() < 1e-14:
			return
		var m0 := (nb * n0).normalized()
		var m1 := (nb * n1).normalized()
		var m2 := (nb * n2).normalized()
		var r: Array = arr(key)
		var v: Array = r[0]
		var n: Array = r[1]
		var c: Array = r[2]
		if fn.dot(m0 + m1 + m2) < 0.0:      # Godot's front faces wind clockwise seen from the front
			v.append_array([q0, q1, q2])
			n.append_array([m0, m1, m2])
			c.append_array([c0, c1, c2])
		else:
			v.append_array([q0, q2, q1])
			n.append_array([m0, m2, m1])
			c.append_array([c0, c2, c1])

	func quad(key: String, p: Array, n: Array, c: Array) -> void:
		tri(key, p[0], p[1], p[2], n[0], n[1], n[2], c[0], c[1], c[2])
		tri(key, p[0], p[2], p[3], n[0], n[2], n[3], c[0], c[2], c[3])

	## A flat quad, `two` = both sides (offset a hair apart).
	func flat(key: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, two := false) -> void:
		var nn := (p1 - p0).cross(p2 - p0)
		if nn.length_squared() < 1e-14:
			nn = (p2 - p0).cross(p3 - p0)
		nn = nn.normalized()
		quad(key, [p0, p1, p2, p3], [nn, nn, nn, nn], [col, col, col, col])
		if two:
			var o := -nn * 0.003
			quad(key, [p0 + o, p1 + o, p2 + o, p3 + o], [-nn, -nn, -nn, -nn], [col, col, col, col])

	func box(key: String, c: Vector3, s: Vector3, col: Color, b := Basis()) -> void:
		var h := s * 0.5
		for ax in 3:
			for sg: float in [-1.0, 1.0]:
				var nrm := Vector3.ZERO
				nrm[ax] = sg
				var u := Vector3.ZERO
				var w := Vector3.ZERO
				u[(ax + 1) % 3] = h[(ax + 1) % 3]
				w[(ax + 2) % 3] = h[(ax + 2) % 3]
				var f := nrm * h[ax]
				var pts := [c + b * (f - u - w), c + b * (f + u - w), c + b * (f + u + w), c + b * (f - u + w)]
				var bn: Vector3 = b * nrm
				quad(key, pts, [bn, bn, bn, bn], [col, col, col, col])

	func tube(key: String, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, c0: Color, c1: Color, caps := true) -> void:
		var d := p1 - p0
		var L := d.length()
		if L < 1e-5:
			return
		var ax := d / L
		var u := ax.cross(Vector3.UP)
		if u.length() < 0.1:
			u = ax.cross(Vector3.RIGHT)
		u = u.normalized()
		var w := ax.cross(u)
		var slope := (r0 - r1) / L
		for k in sides:
			var t0 := TAU * k / sides
			var t1 := TAU * (k + 1) / sides
			var e0 := u * cos(t0) + w * sin(t0)
			var e1 := u * cos(t1) + w * sin(t1)
			var n0 := (e0 + ax * slope).normalized()
			var n1 := (e1 + ax * slope).normalized()
			quad(key, [p0 + e0 * r0, p0 + e1 * r0, p1 + e1 * r1, p1 + e0 * r1], [n0, n1, n1, n0], [c0, c0, c1, c1])
			if caps:
				if r0 > 0.002:
					tri(key, p0, p0 + e1 * r0, p0 + e0 * r0, -ax, -ax, -ax, c0, c0, c0)
				if r1 > 0.002:
					tri(key, p1, p1 + e0 * r1, p1 + e1 * r1, ax, ax, ax, c1, c1, c1)

	## A tube along a polyline, rings carried by parallel transport.
	func path(key: String, pts: Array, radii: Array, sides: int, cols: Array, caps := true) -> void:
		var n := pts.size()
		if n < 2:
			return
		var tans := []
		for i in n:
			var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)])
			tans.append(t.normalized() if t.length() > 1e-6 else Vector3.UP)
		var u: Vector3 = (tans[0] as Vector3).cross(Vector3.UP)
		if u.length() < 0.1:
			u = (tans[0] as Vector3).cross(Vector3.RIGHT)
		u = u.normalized()
		var rings := []
		var norms := []
		for i in n:
			var t: Vector3 = tans[i]
			u = (u - t * u.dot(t))
			if u.length() < 1e-5:
				u = t.cross(Vector3.RIGHT)
			u = u.normalized()
			var w := t.cross(u)
			var ring := []
			var nr := []
			for k in sides:
				var th := TAU * k / sides
				var e := u * cos(th) + w * sin(th)
				ring.append(pts[i] + e * float(radii[i]))
				nr.append(e)
			rings.append(ring)
			norms.append(nr)
		for i in n - 1:
			for k in sides:
				var k1 := (k + 1) % sides
				quad(key, [rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k]],
					[norms[i][k], norms[i][k1], norms[i + 1][k1], norms[i + 1][k]],
					[cols[i], cols[i], cols[i + 1], cols[i + 1]])
		if caps:
			for e: int in [0, n - 1]:
				var t: Vector3 = tans[e] * (-1.0 if e == 0 else 1.0)
				for k in sides:
					tri(key, pts[e], rings[e][k], rings[e][(k + 1) % sides], t, t, t, cols[e], cols[e], cols[e])

	## A surface of revolution about +Y through `c` (profile: Vector2(radius, y)).
	## A profile running upward gives outward normals.
	func lathe(key: String, prof: Array, segs: int, col: Color, c := Vector3.ZERO, cols: Array = []) -> void:
		for i in prof.size() - 1:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			var dd := p1 - p0
			var pn := Vector2(dd.y, -dd.x).normalized()
			var ca: Color = cols[i] if cols.size() > i else col
			var cb: Color = cols[i + 1] if cols.size() > i + 1 else col
			for k in segs:
				var t0 := TAU * k / segs
				var t1 := TAU * (k + 1) / segs
				var e0 := Vector3(cos(t0), 0, sin(t0))
				var e1 := Vector3(cos(t1), 0, sin(t1))
				var n0 := e0 * pn.x + Vector3.UP * pn.y
				var n1 := e1 * pn.x + Vector3.UP * pn.y
				quad(key, [c + e0 * p0.x + Vector3.UP * p0.y, c + e1 * p0.x + Vector3.UP * p0.y, c + e1 * p1.x + Vector3.UP * p1.y, c + e0 * p1.x + Vector3.UP * p1.y],
					[n0, n1, n1, n0], [ca, ca, cb, cb])

	func fan(key: String, centre: Vector3, ring: Array, nrm: Vector3, cc: Color, cr: Color, closed := true) -> void:
		var m := ring.size()
		for k in (m if closed else m - 1):
			tri(key, centre, ring[k], ring[(k + 1) % m], nrm, nrm, nrm, cc, cr, cr)

	## A deformed ellipsoid: grid rows from the -Z pole (j = 0) to the +Z pole,
	## columns round from +Y. shape(d) -> local point (unit scale), colf(d) -> Color,
	## skip(d) -> true drops that quad, route(d) -> another key for that quad ("" keeps key).
	## Returns the grid of points (rows of Arrays) for cut caps.
	func blob(key: String, c: Vector3, R: Vector3, b: Basis, nu: int, nv: int, shape := Callable(), colf := Callable(),
			skip := Callable(), route := Callable(), inward := false, ph0 := 0.0, ph1 := TAU) -> Array:
		var closed := absf(ph1 - ph0 - TAU) < 1e-4
		var cols_n := nu if closed else nu + 1
		var P := []
		var D := []
		var C := []
		for j in nv + 1:
			var th := PI * j / nv
			var rowp := []
			var rowd := []
			var rowc := []
			for i in cols_n:
				var ph := ph0 + (ph1 - ph0) * i / nu
				var d := Vector3(sin(th) * sin(ph), sin(th) * cos(ph), -cos(th))
				var lp: Vector3 = shape.call(d) if shape.is_valid() else d
				rowp.append(c + b * (lp * R))
				rowd.append(d)
				rowc.append(colf.call(d) if colf.is_valid() else Color.WHITE)
			P.append(rowp)
			D.append(rowd)
			C.append(rowc)
		var N := []
		for j in nv + 1:
			var rown := []
			for i in cols_n:
				var ip := (i + 1) % cols_n if closed else mini(i + 1, cols_n - 1)
				var im := (i - 1 + cols_n) % cols_n if closed else maxi(i - 1, 0)
				var du: Vector3 = P[j][ip] - P[j][im]
				var dv: Vector3 = P[mini(j + 1, nv)][i] - P[maxi(j - 1, 0)][i]
				var nn := du.cross(dv)
				var out: Vector3 = P[j][i] - c
				if nn.length_squared() < 1e-12:
					nn = b * (D[j][i] as Vector3)
				if nn.dot(out) < 0.0:
					nn = -nn
				nn = nn.normalized()
				rown.append(-nn if inward else nn)
			N.append(rown)
		for j in nv:
			for i in (cols_n if closed else cols_n - 1):
				var i1 := (i + 1) % cols_n
				var dm: Vector3 = (D[j][i] + D[j][i1] + D[j + 1][i] + D[j + 1][i1])
				dm = dm.normalized() if dm.length() > 1e-6 else D[j][i]
				if skip.is_valid() and skip.call(dm):
					continue
				var k2 := key
				if route.is_valid():
					var rk: String = route.call(dm)
					if rk != "":
						k2 = rk
				quad(k2, [P[j][i], P[j][i1], P[j + 1][i1], P[j + 1][i]], [N[j][i], N[j][i1], N[j + 1][i1], N[j + 1][i]],
					[C[j][i], C[j][i1], C[j + 1][i1], C[j + 1][i]])
		var W := []
		for row in P:
			var wr := []
			for p in row:
				wr.append(xf * (p as Vector3))
			W.append(wr)
		return W

	## Appends another prop's parts (their meshes moved by `t`) under the given keys.
	func add_parts(parts: Array, t: Transform3D, keys: Array) -> void:
		for i in parts.size():
			var p: Dictionary = parts[i]
			var m: ArrayMesh = p["mesh"]
			var ar := m.surface_get_arrays(0)
			var pv: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var pn: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			var pc = ar[Mesh.ARRAY_COLOR]
			var full: Transform3D = t * (p.get("xf", Transform3D()) as Transform3D)
			var fb := full.basis.inverse().transposed()
			var r: Array = arr(keys[i])
			for k in pv.size():
				(r[0] as Array).append(full * pv[k])
				(r[1] as Array).append((fb * pn[k]).normalized())
				(r[2] as Array).append(pc[k] if pc != null else Color.WHITE)

	func map_verts(f: Callable, keys: Array = []) -> void:
		for key in a:
			if not keys.is_empty() and not keys.has(key):
				continue
			var v: Array = a[key][0]
			for i in v.size():
				v[i] = f.call(v[i])

	func recolor(f: Callable, keys: Array = []) -> void:
		for key in a:
			if not keys.is_empty() and not keys.has(key):
				continue
			var v: Array = a[key][0]
			var n: Array = a[key][1]
			var c: Array = a[key][2]
			for i in v.size():
				c[i] = f.call(v[i], n[i], c[i])

	func bounds() -> AABB:
		var bb := AABB()
		var first := true
		for key in a:
			for p in (a[key][0] as Array):
				if first:
					bb = AABB(p, Vector3.ZERO)
					first = false
				else:
					bb = bb.expand(p)
		return bb

	func translate(o: Vector3) -> void:
		map_verts(func(p: Vector3) -> Vector3: return p + o)

	func tris() -> int:
		var t := 0
		for key in a:
			t += (a[key][0] as Array).size() / 3
		return t


## The Geo's triangles as parts: one single-surface ArrayMesh per material key.
static func _commit(g: Geo) -> Array:
	var out := []
	var keys := g.a.keys()
	keys.sort()
	for key in keys:
		var v := PackedVector3Array(g.a[key][0])
		if v.is_empty():
			continue
		var n := PackedVector3Array(g.a[key][1])
		var k: float = UVK.get(key, 1.0)
		var uv := PackedVector2Array()
		uv.resize(v.size())
		for i in v.size():
			var p := v[i]
			var an := n[i].abs()
			if an.y >= an.x and an.y >= an.z:
				uv[i] = Vector2(p.x, p.z) * k
			elif an.x >= an.z:
				uv[i] = Vector2(p.z, -p.y) * k
			else:
				uv[i] = Vector2(p.x, -p.y) * k
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		# the colours are picked by eye (sRGB); the shader multiplies COLOR in linear space
		var cols := PackedColorArray(g.a[key][2])
		for i in cols.size():
			cols[i] = cols[i].srgb_to_linear()
		arrays[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.append({"mesh": m, "mat": mat(key), "xf": Transform3D()})
	return out


## Cached builds: a prop asked for again with the same arguments shares its
## meshes (fresh part dictionaries each time, so callers may edit them).
static func _cached(key: String, build: Callable) -> Variant:
	if not _memo.has(key):
		_memo[key] = build.call()
	return _copy(_memo[key])


static func _copy(v: Variant) -> Variant:
	if v is Array:
		var o := []
		for e in v:
			o.append(_copy(e))
		return o
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _copy(v[k]) if (v[k] is Array or v[k] is Dictionary) else v[k]
		return d
	return v


# =================================================================== noise and colour

static func _h(ix: int, iy: int, iz: int, s: int) -> float:
	var h := (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (s * 2654435761)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


## Smooth value noise, 0..1, deterministic everywhere.
static func _vn(p: Vector3, s: int) -> float:
	var i := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f := p - Vector3(i)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var r := 0.0
	for dz in 2:
		for dy in 2:
			for dx in 2:
				var w := (f.x if dx else 1.0 - f.x) * (f.y if dy else 1.0 - f.y) * (f.z if dz else 1.0 - f.z)
				r += w * _h(i.x + dx, i.y + dy, i.z + dz, s)
	return r


const PINK := Color(1.0, 0.93, 0.9)
const SCALDED := Color(1.05, 1.0, 0.97)
const GREEN := Color(0.68, 0.74, 0.6)
const PURPLE := Color(0.42, 0.3, 0.46)
const BLACKROT := Color(0.2, 0.15, 0.17)
const RAW := Color(0.38, 0.12, 0.1)
const HOOF := Color(0.22, 0.17, 0.14)


## The hide's colour for a rot level (0 fresh pink .. 0.5 grey-green .. 1 purple-black).
static func _rot_col(r: float, base := PINK) -> Color:
	r = clampf(r, 0.0, 1.0)
	if r < 0.5:
		return base.lerp(GREEN, r / 0.5)
	if r < 0.85:
		return GREEN.lerp(PURPLE, (r - 0.5) / 0.35)
	return PURPLE.lerp(BLACKROT, (r - 0.85) / 0.15)


## Colours a carcass's hide in place: rot with marbling and mottling, lividity
## toward the floor (lying ones), sloughed raw patches. Multiplies the feature
## colours already there (trotters, snout, eye sockets).
static func _skin_pass(g: Geo, rot: float, seed: int, lying: bool, base := PINK, keys := ["pigskin"]) -> void:
	g.recolor(func(p: Vector3, _n: Vector3, c: Color) -> Color:
		var m := _vn(p * 4.0, seed)
		var rl := rot + (m - 0.5) * 0.3 * (0.3 + rot)
		var col := _rot_col(rl, base) * lerpf(1.0, 0.5, clampf(rot * rot, 0.0, 1.0))
		var vein := 1.0 - clampf(absf(_vn(p * 11.0, seed + 7) - 0.5) * 9.0, 0.0, 1.0)
		col = col.lerp(PURPLE * 0.75, vein * 0.55 * clampf(rot * 1.6 - 0.2, 0.0, 1.0))
		if lying and p.y < 0.14:
			col = col.lerp(Color(0.45, 0.3, 0.4), 0.5 * (1.0 - p.y / 0.14))     # lividity: the blood settled low
		if rot > 0.3 and _vn(p * 2.6, seed + 13) > 0.84 - 0.1 * rot:
			col = RAW * (0.7 + 0.4 * m)                                     # the hide sloughed off
		return Color(col.r * c.r, col.g * c.g, col.b * c.b), keys)


static func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


# =================================================================== the pig

## Builds a pig into `g` in its body frame (snout -Z, back +Y, centre at the
## origin; g.xf poses it). o: L (half trunk), R (trunk radii), bloat, legs
## (Array of {hip, d1, l1, d2, l2, r}), head (bool), hole ("" | "belly" | "flank"),
## skull (bool), bone_legs (bool), low (bool: the pile version), key (the hide's
## material), half (0 whole, 1 the +X side, -1 the -X side of a split carcass).
static func _pig(g: Geo, o: Dictionary) -> void:
	var key: String = o.get("key", "pigskin")
	var low: bool = o.get("low", false)
	var L: float = o["L"]
	var R: Vector3 = o["R"]
	var bloat: float = o.get("bloat", 1.0)
	var hole: String = o.get("hole", "")
	var half: int = o.get("half", 0)
	var white := Color.WHITE
	var RB := Vector3(R.x * bloat, R.y * (1.0 + (bloat - 1.0) * 1.3), L)
	# the trunk: a boxy barrel, the back a little flat, the belly sagging with the bloat
	var shape := func(d: Vector3) -> Vector3:
		# a barrel more than an egg: flattened sides and back, blunt ends
		var q := Vector3(signf(d.x) * pow(absf(d.x), 0.72), signf(d.y) * pow(absf(d.y), 0.78), signf(d.z) * pow(absf(d.z), 0.8))
		if q.y < 0.0:
			q.y *= 1.0 + 0.3 * (bloat - 1.0)
		else:
			q.y *= 0.93
		q.x *= 1.0 - 0.12 * maxf(-d.z, 0.0) * maxf(-d.z, 0.0)     # the neck end a bit slimmer
		return q
	var skip := Callable()
	if hole == "belly":
		skip = func(d: Vector3) -> bool: return d.y < -0.42 and absf(d.z) < 0.55
	elif hole == "flank":
		skip = func(d: Vector3) -> bool: return d.x > 0.62 and d.z > -0.5 and d.z < 0.25
	var nu := 8 if low else 12
	var nv := 6 if low else 10
	if int(o.get("lod", 0)) > 0:
		nu = 6
		nv = 4
	if half != 0:
		# one side of a split carcass: columns from the back round to the belly on that side
		var nh := 6
		var P: Array = g.blob(key, Vector3.ZERO, RB, Basis(), nh, nv, shape, Callable(), skip, Callable(), false,
			0.0 if half > 0 else PI, PI if half > 0 else TAU)
		var inv := g.xf.affine_inverse()
		var nrm := Vector3(-half, 0, 0)
		var cut := []
		for j in nv + 1:
			var top: Vector3 = inv * (P[j][0 if half > 0 else nh] as Vector3)
			var bot: Vector3 = inv * (P[j][nh if half > 0 else 0] as Vector3)
			cut.append([top, bot])
		for j in nv:
			var t0: Vector3 = cut[j][0]
			var b0: Vector3 = cut[j][1]
			var t1: Vector3 = cut[j + 1][0]
			var b1: Vector3 = cut[j + 1][1]
			# fat under the skin, then the meat; the spine and ribs are bone parts
			var mid0 := t0.lerp(b0, 0.12)
			var mid1 := t1.lerp(b1, 0.12)
			g.quad("fat_bone", [t0, mid0, mid1, t1], [nrm, nrm, nrm, nrm], [white, white, white, white])
			var cm := Color(0.85, 0.8, 0.8)
			var cb := Color(0.6, 0.45, 0.45)
			g.quad("meat", [mid0, b0, b1, mid1], [nrm, nrm, nrm, nrm], [cm, cb, cb, cm])
		# the spine: a knuckled bone along the cut, the ribs curving down from it
		var sp := []
		var sr := []
		var sc := []
		for j in range(1, nv):
			sp.append((cut[j][0] as Vector3).lerp(cut[j][1], 0.18) + nrm * 0.012)
			sr.append(0.035 if j % 2 else 0.028)
			sc.append(Color(1, 0.92, 0.85))
		g.path("fat_bone", sp, sr, 3, sc)
		for j in range(3, nv - 2):
			var a0: Vector3 = (cut[j][0] as Vector3).lerp(cut[j][1], 0.2) + nrm * 0.008
			var a1: Vector3 = (cut[j][0] as Vector3).lerp(cut[j][1], 0.75) + nrm * 0.008
			g.box("fat_bone", (a0 + a1) * 0.5, Vector3(0.01, a0.distance_to(a1), 0.022), Color(0.95, 0.88, 0.82),
				Basis(Quaternion(Vector3.UP, (a1 - a0).normalized())))
	else:
		g.blob(key, Vector3.ZERO, RB, Basis(), nu, nv, shape, Callable(), skip)
	# an opened body: the cavity's wet inner wall, the ribs across it, the guts mostly gone
	if hole != "" and not low:
		var inner := RB * 0.9
		# the whole inner wall (what shows through the hole is the far side of it), not its ends
		var cav_skip := func(d: Vector3) -> bool: return absf(d.z) > 0.72
		g.blob("gore", Vector3.ZERO, inner, Basis(), 8, 6, shape, func(d: Vector3) -> Color: return Color(0.75, 0.6, 0.6) if d.y > 0.3 else Color.WHITE,
			cav_skip, Callable(), true)
		for k in 4:
			var z := lerpf(-0.5, 0.05, k / 3.0) * L
			var pts := []
			var rr := []
			var cc := []
			for s in 5:
				var t := float(s) / 4.0
				var p: Vector3
				if hole == "belly":
					var ang := lerpf(0.35, 2.75, t)     # round from the back down to the open belly
					p = Vector3(sin(ang) * inner.x * 0.97 * (1.0 if k % 2 == 0 else -1.0), cos(ang) * inner.y * 0.97, z)
				else:
					var ang := lerpf(0.25, 2.6, t)
					p = Vector3(sin(ang) * inner.x * 1.01, cos(ang) * inner.y * 0.98, z)
				pts.append(p)
				rr.append(0.013)
				cc.append(Color(1, 0.9, 0.85).lerp(Color(0.6, 0.25, 0.22), t * 0.5))
			g.path("fat_bone", pts, rr, 3, cc, false)
	# the head
	if o.get("head", true):
		_pig_head(g, o, L, RB)
	elif not low:
		# a cut neck: a disc of meat with the bone in it
		var ring := []
		var nc := Vector3(0, 0.0, -L * 0.97)
		for k in 8:
			var a2 := TAU * k / 8.0
			ring.append(nc + Vector3(sin(a2) * RB.x * 0.55, cos(a2) * RB.y * 0.55, 0.0))
		if half != 0:
			ring = ring.slice(0, 5) if half > 0 else [ring[4], ring[5], ring[6], ring[7], ring[0]]
			g.fan("meat", nc + Vector3(0, 0, -0.02), ring, Vector3(0, 0, -1), Color(0.7, 0.4, 0.4), Color(0.9, 0.75, 0.7), false)
		else:
			g.fan("meat", nc + Vector3(0, 0, -0.02), ring, Vector3(0, 0, -1), Color(0.7, 0.4, 0.4), Color(0.9, 0.75, 0.7))
			g.tube("fat_bone", nc + Vector3(0, 0.08, 0.0), nc + Vector3(0, 0.08, -0.04), 0.03, 0.03, 4, white, white)
	# legs and trotters
	for lg in o.get("legs", []):
		_pig_leg(g, key, lg, low, o.get("bone_legs", false), o.get("leg_sides", 6))
	# the curly tail
	if not low and half == 0:
		var base := Vector3(0, RB.y * 0.45, L * 0.98)
		var tp := []
		var tr := []
		var tc := []
		for k in 7:
			var a3 := k * 1.25
			tp.append(base + Vector3(sin(a3) * 0.03, cos(a3) * 0.03 - 0.03 - k * 0.006, 0.012 + k * 0.012))
			tr.append(lerpf(0.017, 0.007, k / 6.0))
			tc.append(white)
		g.path(key, tp, tr, 3, tc, false)


## The head (and snout, ears, eye sockets) in the body frame. Returns the head's grid.
static func _pig_head(g: Geo, o: Dictionary, L: float, RB: Vector3) -> Array:
	var key: String = o.get("key", "pigskin")
	var low: bool = o.get("low", false)
	var skull: bool = o.get("skull", false)
	var hs: float = o.get("head_scale", 1.0)
	var hc := Vector3(0, RB.y * 0.1, -L * 0.9 - 0.13 * hs)
	var hb := Basis(Vector3.RIGHT, -0.3)             # snout tipped down
	var HR := Vector3(0.175, 0.195, 0.26) * hs
	var eyes := [Vector3(0.62, 0.42, -0.66).normalized(), Vector3(-0.62, 0.42, -0.66).normalized()]
	var hshape := func(d: Vector3) -> Vector3:
		var f := maxf(-d.z, 0.0)
		var q := Vector3(d.x * (1.0 - 0.45 * f), d.y * (1.0 - 0.4 * f), d.z)   # a wedge to the snout
		if d.y < 0.0 and d.z > -0.3:
			q.y *= 1.22                                  # heavy jowls
			q.x *= 1.08
		for e in eyes:
			if d.dot(e) > 0.94:
				q *= 0.9                                 # sunken eye
		return q
	var hcol := func(d: Vector3) -> Color:
		for e in eyes:
			if d.dot(e) > 0.9:
				return Color(0.6, 0.48, 0.48)        # the sunken lids
		return Color.WHITE
	var route := Callable()
	if skull:
		route = func(d: Vector3) -> String: return "fat_bone" if (d.z < -0.45 or (d.y > 0.5 and d.z < 0.1)) else ""
	var P: Array
	var far: bool = int(o.get("lod", 0)) > 0
	if low and far:
		P = g.blob(key, hc, HR * Vector3(1, 1, 1.25), hb, 4, 3, hshape, hcol)
	elif low:
		P = g.blob(key, hc, HR * Vector3(1, 1, 1.25), hb, 6, 4, hshape, hcol)
	else:
		P = g.blob(key, hc, HR, hb, o.get("head_nu", 9), o.get("head_nv", 7), hshape, hcol, o.get("head_skip", Callable()), route)
	# the eyes: small dark sockets in the sunken lids
	if not low:
		for e in eyes:
			var ep: Vector3 = hc + hb * ((hshape.call(e) as Vector3) * HR * 1.01)
			var en: Vector3 = (hb * e).normalized()
			var eu := en.cross(Vector3.UP).normalized()
			var ev := en.cross(eu)
			var ring := []
			for k in 5:
				var a := TAU * k / 5.0
				ring.append(ep + (eu * cos(a) * 0.024 + ev * sin(a) * 0.016) * hs)
			g.fan(key if not skull else "fat_bone", ep - en * 0.006, ring, en, Color(0.03, 0.02, 0.02), Color(0.12, 0.07, 0.07))
	# the snout: a short drum with the flat disc and two nostrils
	var s0 := hc + hb * Vector3(0, -0.035 * hs, -HR.z * 0.84)
	var s1 := hc + hb * Vector3(0, -0.055 * hs, -HR.z * 0.84 - 0.11 * hs)
	var nose := Color(1.0, 0.82, 0.82) if not skull else Color(1, 1, 1)
	var skey := key if not skull else "fat_bone"
	if low:
		g.tube(skey, s0, s1, 0.07 * hs, 0.065 * hs, 3, nose, nose, true)
	else:
		g.tube(skey, s0, s1, 0.088 * hs, 0.082 * hs, o.get("snout_sides", 8), Color.WHITE, nose, true)
		var ax := (s1 - s0).normalized()
		var side := ax.cross(Vector3.UP).normalized()
		for sg: float in [-1.0, 1.0]:
			var nc := s1 + ax * 0.002 + side * sg * 0.026 * hs
			var ring := []
			for k in 5:
				var a := TAU * k / 5.0
				ring.append(nc + (side * cos(a) * 0.014 + side.cross(ax) * sin(a) * 0.02) * hs)
			g.fan(skey, nc, ring, ax, Color(0.06, 0.03, 0.03), Color(0.3, 0.2, 0.2))
	# the big ears: floppy flaps folded forward over the eyes
	for sg: float in [-1.0, 1.0]:
		var root := hc + hb * Vector3(sg * 0.1 * hs, HR.y * 0.8, 0.0)
		var b0 := root + hb * Vector3(-sg * 0.01, 0.01, 0.07 * hs)
		var b1 := root + hb * Vector3(sg * 0.06 * hs, -0.01, -0.07 * hs)
		var mid := root + hb * Vector3(sg * 0.17 * hs, 0.03 * hs, -0.06 * hs)
		var tip := root + hb * Vector3(sg * 0.16 * hs, -0.1 * hs, -0.24 * hs)
		if low and far:
			continue
		if low:
			g.tri(key, b0, mid, tip, Vector3.UP, Vector3.UP, Vector3.UP, Color.WHITE, Color.WHITE, Color(0.9, 0.8, 0.8))
			g.tri(key, b0, tip, mid, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Color.WHITE, Color.WHITE, Color(0.9, 0.8, 0.8))
		else:
			g.flat(key, b0, mid, tip, b1, Color(0.95, 0.86, 0.85), true)
	return P


static func _pig_leg(g: Geo, key: String, lg: Dictionary, low: bool, bone: bool, sides := 6) -> void:
	var hip: Vector3 = lg["hip"]
	var d1: Vector3 = (lg["d1"] as Vector3).normalized()
	var d2: Vector3 = (lg["d2"] as Vector3).normalized()
	var r: float = lg.get("r", 0.075)
	var knee := hip + d1 * float(lg["l1"])
	var ank := knee + d2 * float(lg["l2"])
	var w := Color.WHITE
	if low:
		g.tube(key, hip, ank, r * 0.75, r * 0.4, 3, w, HOOF, false)
		return
	g.tube(key, hip, knee, r, r * 0.62, sides, w, w, false)
	var lk := "fat_bone" if bone else key
	g.tube(lk, knee, ank, r * (0.3 if bone else 0.6), r * (0.25 if bone else 0.46), maxi(sides - 1, 4), w, Color(0.85, 0.8, 0.78), false)
	# a cloven trotter: two hard dark toes
	var side := d2.cross(Vector3.UP)
	if side.length() < 0.2:
		side = d2.cross(Vector3.RIGHT)
	side = side.normalized()
	for sg: float in [-1.0, 1.0]:
		g.tube(key, ank - d2 * 0.012 + side * sg * 0.016, ank + d2 * 0.08 + side * sg * 0.02, 0.025, 0.01, 4 if sides > 5 else 3, HOOF, HOOF * 0.8, true)


## Leg layouts (body frame) per pose.
static func _legs(pose: String, L: float, R: Vector3, r: RandomNumberGenerator) -> Array:
	var out := []
	for k in 4:
		var front := k < 2
		var sx := -1.0 if k % 2 == 0 else 1.0
		var hip := Vector3(sx * R.x * 0.55, -R.y * 0.5, (-0.6 if front else 0.58) * L)
		var fz := -1.0 if front else 1.0
		var j := Vector3(r.randf_range(-0.15, 0.15), r.randf_range(-0.1, 0.1), r.randf_range(-0.15, 0.15))
		var lg := {"hip": hip, "r": 0.09 if front else 0.11}
		match pose:
			"side":       # stiff legs straight out, the upper pair sagging toward the floor
				var sag := -0.45 if sx > 0.0 else 0.15
				lg["d1"] = Vector3(sag, -1, 0.35 * fz) + j
				lg["d2"] = Vector3(sag * 0.8, -1, 0.55 * fz) + j
				lg["l1"] = 0.2
				lg["l2"] = 0.2
			"back":       # bloated, legs stuck up and splayed
				lg["d1"] = Vector3(sx * 0.45, -1, 0.3 * fz) + j
				lg["d2"] = Vector3(sx * 0.3, -0.75, 0.6 * fz) + j
				lg["l1"] = 0.15
				lg["l2"] = 0.15
			"belly":      # sprawled flat, legs splayed out
				lg["d1"] = Vector3(sx, -0.45, 0.55 * fz) + j
				lg["d2"] = Vector3(sx * 0.7, -0.15, 0.9 * fz) + j
				lg["l1"] = 0.18
				lg["l2"] = 0.2
			"hang":       # hind legs up to the gambrel, fore legs hanging down
				if front:
					lg["d1"] = Vector3(sx * 0.15, -0.45, -1) + j * 0.5
					lg["d2"] = Vector3(sx * 0.05, -0.25, -1)
					lg["l1"] = 0.19
					lg["l2"] = 0.17
				else:
					hip.z = 0.62 * L
					lg["hip"] = hip
					lg["d1"] = Vector3(sx * 0.32, 0.15, 1)
					lg["d2"] = Vector3(sx * 0.12, 0.0, 1)
					lg["l1"] = 0.22
					lg["l2"] = 0.18
			_:            # standing
				lg["d1"] = Vector3(0, -1, 0.05 * fz)
				lg["d2"] = Vector3(0, -1, -0.05 * fz)
				lg["l1"] = 0.2
				lg["l2"] = 0.2
		out.append(lg)
	return out


## Puts a posed carcass on the floor: lowest point sunk a little and the
## contact flattened (the weight of it), so nothing floats or digs in.
static func _ground(g: Geo, sink := 0.035) -> void:
	var bb := g.bounds()
	var dy := -bb.position.y - sink
	g.map_verts(func(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y + dy, 0.004), p.z))


## Squashes a carcass that came out taller than its budget (a leg sticking up).
static func _fit_height(g: Geo, maxh: float) -> void:
	var bb := g.bounds()
	if bb.end.y > maxh:
		var k := maxh / bb.end.y
		g.map_verts(func(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y * k, 0.004), p.z))


# =================================================================== carcasses

## A rotting pig lying on the floor (see the header for the frame). variant:
## 0 on its side; 1 on its back, bloated, legs up; 2 sprawled on its belly;
## 3 gutted (on its side, belly opened, ribs, guts spilled); 4 decayed (hide
## collapsed over the bones, ribs and skull showing). rot 0..1.
static func carcass(variant: int, rot: float, seed: int) -> Array:
	if PC.meshes() == null:
		return _cached("carcass|%d|%.2f|%d" % [variant, rot, seed], func() -> Array: return _carcass(variant, rot, seed))
	return PC.baked_parts(legacy_state(variant, rot, seed))


## The parametric state for carcass()'s old arguments (variant 0 side, 1 back, 2 belly,
## 3 gutted, 4 decayed; rot): the pens' profile when it is rotting, else the kill floor's.
static func legacy_state(variant: int, rot: float, seed: int) -> Dictionary:
	var v := posmod(variant, 5)
	var pose: String = ["side_stiff", "back", "belly", "side_bent", "curled"][v]
	if v == 0 and seed % 3 == 1:
		pose = "side_bent"
	var prof := PC.profile("pens" if rot >= 0.45 else "kill_floor", {"poses": {pose: 1}, "back_rot": [0.0, 1.0]})
	var st := PC.roll(seed, prof)
	st["rot"] = maxf(rot, 0.85) if v == 4 else rot
	st.erase("bloat")
	st.erase("collapse")
	st.erase("stage")
	if v == 3:
		st["open"] = "belly"
		st["entrails"] = 2
	elif v == 4:
		st["open"] = "flank"
		st["entrails"] = 0
	return PC.normalise(st)


static func _carcass(variant: int, rot: float, seed: int) -> Array:
	var r := _rng(seed)
	var g := Geo.new()
	var L := r.randf_range(0.55, 0.62)
	var R := Vector3(r.randf_range(0.26, 0.3), r.randf_range(0.29, 0.33), L)
	var o := {"L": L, "R": R}
	var bloat := 1.0 + clampf(rot * 1.6, 0.0, 1.0) * 0.12 - clampf((rot - 0.8) * 2.0, 0.0, 0.4) * 0.3
	var side := Basis(Vector3.FORWARD, -PI * 0.5)      # onto its left side: the back faces -X, the legs +X
	var pose_b := side
	var pose := "side"
	var squash := 1.0
	var v := posmod(variant, 5)
	match v:
		1:
			pose = "back"
			pose_b = Basis(Vector3.FORWARD, PI)
			bloat = 1.15 + rot * 0.12
		2:
			pose = "belly"
			pose_b = Basis()
			squash = 0.82
		3:
			o["hole"] = "belly"
		4:
			o["hole"] = "flank"
			o["skull"] = true
			o["bone_legs"] = true
			squash = 0.6
			rot = maxf(rot, 0.85)
			bloat = 0.92
	if rot > 0.85 and v != 4:
		squash *= 1.0 - (rot - 0.85) * 1.2
	o["bloat"] = bloat
	o["legs"] = _legs(pose, L, R, r)
	g.set_xf(Transform3D(pose_b, Vector3.ZERO))
	_pig(g, o)
	g.set_xf(Transform3D())
	if squash < 1.0:
		g.map_verts(func(p: Vector3) -> Vector3: return Vector3(p.x, p.y * squash, p.z))
	_ground(g)
	_skin_pass(g, rot, seed, true)
	if v == 3:
		# the guts spilled out of the open belly onto the floor beside it
		var bb := g.bounds()
		var x0 := bb.end.x - 0.12
		var gr := _rng(seed + 99)
		for k in 2:
			var pts := []
			var rr := []
			var cc := []
			var p := Vector3(x0 - 0.15, 0.12, gr.randf_range(-0.25, 0.25))
			var ang := gr.randf_range(-0.6, 0.6)
			for s in 9:
				pts.append(p)
				rr.append(0.035)
				cc.append(Color(1, 0.95, 0.95) if s % 2 else Color(0.85, 0.75, 0.8))
				ang += gr.randf_range(-1.2, 1.2)
				p += Vector3(cos(ang) * 0.09 + 0.03, 0, sin(ang) * 0.09)
				p.y = 0.036
			g.path("offal", pts, rr, 3, cc)
		g.blob("gore", Vector3(x0 + 0.1, 0.045, gr.randf_range(-0.2, 0.2)), Vector3(0.16, 0.04, 0.12), Basis(), 6, 4)
	_fit_height(g, 0.88 if v == 1 else 0.58)
	if v == 4:
		g.recolor(func(p: Vector3, _n: Vector3, c: Color) -> Color:
			return c * Color(0.85, 0.75, 0.62) * (0.7 + 0.5 * _vn(p * 6.0, seed)), ["fat_bone"])
	return _commit(g)


## The pile's carcass (variants 0..2: side, back, belly): <= 160 triangles,
## the same cues at a glance (snout, ears, trotters, belly).
## lod 1: the far pile's version (~70 triangles: a coarser body and head, no ears).
static func carcass_low(variant: int, seed: int, lod := 0) -> Array:
	if PC.meshes() != null:
		var st := PC.roll(seed, PC.profile("pit", {"poses": {["pile_side", "pile_back", "pile_belly"][posmod(variant, 3)]: 1}}))
		var parts := PC.baked_parts(st, clampi(lod, 0, 1), "pile")
		return parts
	return _cached("low|%d|%d|%d" % [variant, seed, lod], func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var L := 0.58
		var R := Vector3(0.28, 0.31, L)
		var pose := ["side", "back", "belly"][posmod(variant, 3)] as String
		var b := Basis()
		if pose == "side":
			b = Basis(Vector3.FORWARD, -PI * 0.5)
		elif pose == "back":
			b = Basis(Vector3.FORWARD, PI)
		var o := {"L": L, "R": R, "low": true, "lod": lod, "bloat": 1.12 if pose == "back" else 1.0, "legs": _legs(pose, L, R, r)}
		g.set_xf(Transform3D(b, Vector3.ZERO))
		_pig(g, o)
		g.set_xf(Transform3D())
		if pose == "belly":
			g.map_verts(func(p: Vector3) -> Vector3: return Vector3(p.x, p.y * 0.85, p.z))
		_ground(g, 0.0)
		# a little lividity and wet underneath; the rot itself comes from the instance colour
		g.recolor(func(p: Vector3, _n: Vector3, c: Color) -> Color:
			var k := 0.75 + 0.35 * _vn(p * 5.0, 77)
			return Color(c.r * k, c.g * k, c.b * k) * (Color(0.75, 0.55, 0.6) if p.y < 0.1 else Color.WHITE))
		return _commit(g))


## A dressed carcass hanging by its hind legs from a gambrel: origin at the
## hook point, hanging down -Y. kinds "whole" (scalded, dehaired), "split"
## (two sides: spine and ribs), "gutted" (belly opened), "frozen" (whole, frost bloom).
static func hanging_carcass(kind: String, seed: int) -> Dictionary:
	if PC.meshes() == null:
		return _cached("hang|%s|%d" % [kind, seed], func() -> Dictionary: return _hanging(kind, seed))
	var prof := PC.profile("freezer_rail" if kind == "frozen" else "kill_rail", {"poses": {"hang_split" if kind == "split" else ("hang_belly" if kind == "gutted" else "hang"): 1}})
	var st := PC.roll(seed, prof)
	var parts := PC.baked_parts(st)
	if kind == "split" and not parts.is_empty():
		# the other side of the split pig, mirrored, a hand apart
		var b: Dictionary = parts[0].duplicate()
		b["xf"] = Transform3D(Basis(Vector3.UP, PI - 0.18), Vector3(-0.07, 0, 0))
		parts[0]["xf"] = Transform3D(Basis(Vector3.UP, 0.18), Vector3(0.06, 0, 0))
		parts.append(b)
	var bb: AABB = (parts[0]["mesh"] as Mesh).get_aabb() if not parts.is_empty() else AABB(Vector3(-0.3, -1.8, -0.3), Vector3(0.6, 1.8, 0.6))
	var length := -bb.position.y
	return {"parts": parts, "length": length, "radius": clampf(maxf(bb.size.x, bb.size.z) * 0.5 * 0.85, 0.22, 0.34), "pig_state": st}


static func _hanging(kind: String, seed: int) -> Dictionary:
	var r := _rng(seed)
	var g := Geo.new()
	var L := r.randf_range(0.54, 0.58)
	var R := Vector3(r.randf_range(0.23, 0.26), r.randf_range(0.27, 0.3), L)
	var frozen := kind == "frozen"
	var key := "pigskin_frozen" if frozen else "pigskin"
	if kind == "split":
		L *= 1.27                                   # (no head: a longer side of pork)
	var o := {"L": L, "R": R, "key": key, "legs": _legs("hang", L, R, r), "bloat": 1.0, "leg_sides": 5, "snout_sides": 7}
	var hang := Basis(Vector3.RIGHT, -PI * 0.5)       # the rump up
	var rot := r.randf_range(0.15, 0.55)
	if kind == "gutted":
		o["hole"] = "belly"
	if kind == "split":
		o["head"] = false
		var legs: Array = o["legs"]
		for sd: int in [1, -1]:
			var oo := o.duplicate()
			oo["half"] = sd
			oo["legs"] = [legs[1 if sd > 0 else 0], legs[3 if sd > 0 else 2]]
			# the two sides hang a hand apart, each turned out a little
			g.set_xf(Transform3D(Basis(Vector3.UP, sd * 0.18) * hang, Vector3(sd * 0.07, 0, 0)))
			_pig(g, oo)
	else:
		g.set_xf(Transform3D(hang, Vector3.ZERO))
		_pig(g, o)
	g.set_xf(Transform3D())
	if frozen:
		g.recolor(func(p: Vector3, _n: Vector3, c: Color) -> Color:
			var f := _vn(p * 7.0, seed)
			var bloom := Color(1.0, 1.02, 1.08).lerp(Color(0.95, 0.8, 0.8), clampf((f - 0.45) * 2.0, 0.0, 1.0) * 0.35)
			return Color(bloom.r * c.r, bloom.g * c.g, bloom.b * c.b), [key])
		g.recolor(func(_p: Vector3, _n: Vector3, c: Color) -> Color:
			return c.lerp(Color(0.9, 0.88, 0.92), 0.45), ["meat", "fat_bone", "gore"])
	else:
		_skin_pass(g, rot, seed, false, SCALDED)
	# hang it from the hook point: the trotters just over it
	var bb := g.bounds()
	g.translate(Vector3(0, 0.05 - bb.end.y, 0))
	bb = g.bounds()
	var length := -bb.position.y
	if length > 1.88:
		var k := 1.88 / length
		g.map_verts(func(p: Vector3) -> Vector3: return p * k)
		length = 1.88
		bb = g.bounds()
	var radius := clampf(maxf(maxf(-bb.position.x, bb.end.x), maxf(-bb.position.z, bb.end.z)) * 0.85, 0.25, 0.34)
	return {"parts": _commit(g), "length": length, "radius": radius}


# =================================================================== rails and hooks

## A meat-rail trolley: a wheel riding the rail, side plates round it, a shank
## and the gambrel bar with its two upturned hooks. Origin at the rail contact
## (the rail's top); the hook point (the gambrel bar) at y -0.45.
static func gambrel_hook(seed: int) -> Array:
	return _cached("gambrel|%d" % seed, func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var rust := Color(0.8, 0.7, 0.6)
		g.set_xf(Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), Vector3.ZERO))
		g.tube("steel", Vector3(-0.012, 0.045, 0), Vector3(0.012, 0.045, 0), 0.045, 0.045, 10, w, w)     # the wheel (axle along x)
		for sx: float in [-1.0, 1.0]:
			g.box("steel", Vector3(sx * 0.022, -0.035, 0), Vector3(0.008, 0.2, 0.08), w)            # side plates down past the rail
		g.box("steel", Vector3(0, -0.14, 0), Vector3(0.06, 0.02, 0.06), w)                          # the yoke under the rail
		g.tube("rust_steel", Vector3(0, -0.15, 0), Vector3(0, -0.4, 0), 0.012, 0.012, 5, rust, rust)
		g.tube("rust_steel", Vector3(0, -0.4, 0), Vector3(0, -0.45, 0), 0.02, 0.02, 5, rust, rust)
		g.tube("steel", Vector3(-0.26, -0.45, 0), Vector3(0.26, -0.45, 0), 0.014, 0.014, 5, w, w)   # the gambrel bar
		for sx: float in [-1.0, 1.0]:
			g.path("steel", [Vector3(sx * 0.26, -0.45, 0), Vector3(sx * 0.29, -0.43, 0), Vector3(sx * 0.3, -0.38, 0)], [0.012, 0.012, 0.008], 4, [w, w, w])
		return _commit(g))


## A flat-bar meat rail along +X from the origin (rail top at y 0), hangers
## every 2 m up to +0.8 (bolted to the side, clear of the trolley wheels).
static func meat_rail(length: float) -> Array:
	return _cached("rail|%.2f" % length, func() -> Array:
		var g := Geo.new()
		var w := Color.WHITE
		g.box("steel", Vector3(length * 0.5, -0.04, 0), Vector3(length, 0.08, 0.014), w)
		var n := int(floor(length / 2.0)) + 1
		for k in n:
			var x := clampf(k * 2.0 + 0.1, 0.1, length - 0.1)
			g.box("steel", Vector3(x, 0.36, 0.03), Vector3(0.05, 0.88, 0.01), Color(0.85, 0.8, 0.75))
			g.box("steel", Vector3(x, 0.79, 0.03), Vector3(0.14, 0.02, 0.1), w)
			g.box("rust_steel", Vector3(x, -0.03, 0.022), Vector3(0.03, 0.03, 0.01), w)
		return _commit(g))


# =================================================================== limbs

## A severed piece lying on the floor, origin at its lowest centre. kinds
## "hind_leg" (ham and trotter, 0.7 m), "fore_leg" (0.5), "trotter" (0.18),
## "head" (0.35, cut at the neck), "ribs" (0.6 m rack).
static func severed_limb(kind: String, seed: int) -> Array:
	return _cached("limb|%s|%d" % [kind, seed], func() -> Array: return _limb(kind, seed))


static func _limb(kind: String, seed: int) -> Array:
	var r := _rng(seed)
	var g := Geo.new()
	var w := Color.WHITE
	var rot := r.randf_range(0.2, 0.8)
	var cutc := Color(0.95, 0.85, 0.85)
	match kind:
		"hind_leg", "fore_leg":
			var hind := kind == "hind_leg"
			var s := 0.92 if hind else 0.62
			var hc := Vector3(0, 0.12 * s, -0.1 * s)
			var HR := Vector3(0.13, 0.12, 0.2) * s
			var P: Array = g.blob("pigskin", hc, HR, Basis(), 7, 5, Callable(), Callable(),
				func(d: Vector3) -> bool: return d.z < -0.8)
			var cc := hc + Vector3(0, 0, -HR.z * 0.81)
			g.fan("meat", cc, P[1], Vector3(0, 0, -1), cutc, Color(0.85, 0.7, 0.65))
			g.tube("fat_bone", cc + Vector3(0, 0.01, 0.01), cc + Vector3(0, 0.01, -0.025), 0.028 * s, 0.03 * s, 5, w, w)
			var knee := Vector3(0, 0.07 * s, 0.22 * s)
			var ank := Vector3(0, 0.045, 0.42 * s)
			g.tube("pigskin", hc + Vector3(0, -0.01, HR.z * 0.6), knee, 0.075 * s, 0.05 * s, 5, w, w, false)
			g.tube("pigskin", knee, ank, 0.045 * s, 0.036 * s, 5, w, w, false)
			for sg: float in [-1.0, 1.0]:
				g.tube("pigskin", ank + Vector3(sg * 0.015, -0.01, -0.01), ank + Vector3(sg * 0.02, -0.025, 0.075), 0.022, 0.009, 4, HOOF, HOOF, true)
		"trotter":
			var a := Vector3(0, 0.045, -0.06)
			var b := Vector3(0, 0.035, 0.04)
			g.tube("pigskin", a, b, 0.04, 0.034, 5, w, w, false)
			var ring := []
			for k in 5:
				var t := TAU * k / 5.0
				ring.append(a + Vector3(cos(t) * 0.04, sin(t) * 0.04, 0))
			g.fan("meat", a + Vector3(0, 0, -0.004), ring, Vector3(0, 0, -1), cutc, Color(0.8, 0.6, 0.6))
			for sg: float in [-1.0, 1.0]:
				g.tube("pigskin", b + Vector3(sg * 0.014, -0.01, -0.01), b + Vector3(sg * 0.019, -0.02, 0.08), 0.021, 0.008, 4, HOOF, HOOF, true)
		"head":
			# the pig builder's head with its back cut off: a neck of meat round the spine
			var P: Array = _pig_head(g, {"key": "pigskin", "head_scale": 0.68, "head_nu": 8, "head_nv": 6, "snout_sides": 6,
				"head_skip": func(d: Vector3) -> bool: return d.z > 0.55}, 0.0, Vector3(0.25, 0.28, 0.0))
			var ring: Array = P[4]
			var c := Vector3.ZERO
			for p in ring:
				c += p
			c /= ring.size()
			g.fan("meat", c + Vector3(0, 0, 0.01), ring, Vector3(0, 0.27, 0.96), cutc, Color(0.75, 0.5, 0.5))
			g.tube("fat_bone", c + Vector3(0, 0.03, 0.0), c + Vector3(0, 0.03, 0.025), 0.02, 0.02, 4, w, w, false)
			var tilt := Basis(Vector3.FORWARD, r.randf_range(-0.5, 0.5))        # lying on its cheek a little
			g.map_verts(func(p: Vector3) -> Vector3: return tilt * p)
		"ribs":
			for k in 6:
				var z := -0.25 + k * 0.1
				var pts := []
				for s in 4:
					var t := float(s) / 3.0
					pts.append(Vector3(lerpf(-0.22, 0.22, t), 0.03 + sin(t * PI) * 0.05, z + t * 0.04))
				g.path("fat_bone", pts, [0.014, 0.013, 0.013, 0.012], 3, [w, w, w, w], false)
				if k < 5:
					# the meat between the ribs, cut flat across
					var mz := z + 0.05
					var mc := Color(0.9, 0.75, 0.75)
					g.flat("meat", Vector3(-0.2, 0.06, mz - 0.03), Vector3(0.2, 0.06, mz + 0.01), Vector3(0.2, 0.06, mz + 0.05), Vector3(-0.2, 0.06, mz + 0.01), mc, true)
			g.box("fat_bone", Vector3(-0.24, 0.04, 0.0), Vector3(0.07, 0.07, 0.6), Color(0.9, 0.8, 0.75))
	var bb := g.bounds()
	var cc2 := bb.get_center()
	g.translate(Vector3(-cc2.x, -bb.position.y, -cc2.z))
	_skin_pass(g, rot, seed, true)
	g.recolor(func(p: Vector3, _n: Vector3, cl: Color) -> Color:
		return cl * Color(0.75, 0.45, 0.42) if p.y < 0.02 else cl, ["fat_bone", "meat"])   # bloodied where it lies
	return _commit(g)


## Severed limbs as MultiMeshes: items = [[kind, Transform3D], ...]; one
## MultiMesh per (kind, part), no shadows, gone past 40 m, never batched.
static func limb_multimesh(parent: Node3D, items: Array, seed: int) -> Array:
	var by := {}
	var kinds := []
	for it in items:
		var k: String = it[0]
		if not by.has(k):
			by[k] = []
			kinds.append(k)
		by[k].append(it[1])
	var r := _rng(seed)
	var out := []
	for k in kinds:
		var xfs: Array = by[k]
		var parts: Array = severed_limb(k, seed)
		var cols := []
		for i in xfs.size():
			var v := r.randf_range(0.75, 1.05)
			cols.append(Color(v, v * r.randf_range(0.9, 1.0), v * r.randf_range(0.88, 1.0)))
		for p in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = p["mesh"]
			mm.instance_count = xfs.size()
			var bb := AABB()
			for i in xfs.size():
				var t: Transform3D = (xfs[i] as Transform3D) * (p["xf"] as Transform3D)
				mm.set_instance_transform(i, t)
				mm.set_instance_color(i, (cols[i] as Color).srgb_to_linear())
				var ib: AABB = t * (p["mesh"] as Mesh).get_aabb()
				bb = ib if i == 0 else bb.merge(ib)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Limbs_%s" % k
			mmi.multimesh = mm
			mmi.material_override = p["mat"]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 40.0
			mmi.custom_aabb = bb.grow(0.1)
			mmi.set_meta("nobatch", true)
			parent.add_child(mmi)
			out.append(mmi)
	return out


# =================================================================== benches and blood

## The butchers' tools for a bench top at height y (cleaver, bone saw, knives,
## steel, a meat hook, a hunk of meat), scattered by r.
static func _tools(g: Geo, y: float, w: float, d: float, r: RandomNumberGenerator, n := 4) -> void:
	var wc := Color.WHITE
	var picks := ["cleaver", "saw", "knife", "knife", "steel", "hook", "meat", "cleaver"]
	for k in n:
		var t: String = picks[r.randi_range(0, picks.size() - 1)] if k > 1 else ["cleaver", "saw"][k]
		var c := Vector3(r.randf_range(-w * 0.38, w * 0.38), y, r.randf_range(-d * 0.3, d * 0.3))
		var b := Basis(Vector3.UP, r.randf_range(-PI, PI))
		match t:
			"cleaver":
				g.box("steel", c + b * Vector3(0, 0.004, 0), Vector3(0.24, 0.006, 0.12), wc, b)
				g.box("darkwood", c + b * Vector3(0.2, 0.012, -0.035), Vector3(0.14, 0.024, 0.03), wc, b)
			"saw":
				g.box("steel", c + b * Vector3(0, 0.008, 0), Vector3(0.5, 0.016, 0.016), wc, b)
				g.box("steel", c + b * Vector3(-0.25, 0.008, 0.065), Vector3(0.016, 0.016, 0.13), wc, b)
				g.box("steel", c + b * Vector3(0.25, 0.008, 0.065), Vector3(0.016, 0.016, 0.13), wc, b)
				g.box("steel", c + b * Vector3(0, 0.004, 0.125), Vector3(0.5, 0.004, 0.025), Color(0.8, 0.6, 0.55), b)
				g.box("plastic", c + b * Vector3(0.3, 0.015, 0.02), Vector3(0.1, 0.03, 0.035), Color(0.15, 0.15, 0.15), b)
			"knife":
				g.box("steel", c + b * Vector3(0, 0.003, 0), Vector3(0.2, 0.004, 0.03), wc, b)
				g.box("plastic", c + b * Vector3(0.15, 0.01, 0), Vector3(0.11, 0.02, 0.025), Color(0.85, 0.85, 0.82), b)
			"steel":
				g.tube("steel", c + b * Vector3(-0.15, 0.007, 0), c + b * Vector3(0.12, 0.007, 0), 0.007, 0.005, 4, wc, wc, false)
				g.tube("plastic", c + b * Vector3(0.12, 0.014, 0), c + b * Vector3(0.24, 0.014, 0), 0.014, 0.014, 4, Color(0.1, 0.1, 0.1), Color(0.1, 0.1, 0.1))
			"hook":
				var pts := [c + b * Vector3(-0.1, 0.008, 0), c + b * Vector3(0.05, 0.008, 0), c + b * Vector3(0.1, 0.008, 0.04), c + b * Vector3(0.08, 0.008, 0.09), c + b * Vector3(0.03, 0.008, 0.08)]
				g.path("steel", pts, [0.007, 0.007, 0.007, 0.007, 0.004], 3, [wc, wc, wc, wc, wc], false)
			"meat":
				g.blob("meat", c + Vector3(0, 0.04, 0), Vector3(0.15, 0.05, 0.1), b, 6, 4)


## A flat irregular blob outline (lobes from the seed).
static func _blob_ring(r: RandomNumberGenerator, radius: float, n: int) -> Array:
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var ring := []
	for k in n:
		var t := TAU * k / n
		var rr := radius * (1.0 + 0.18 * sin(t * 2.0 + ph[0]) + 0.12 * sin(t * 3.0 + ph[1]) + 0.07 * sin(t * 5.0 + ph[2]) + r.randf_range(-0.05, 0.05))
		ring.append(Vector2(cos(t), sin(t)) * rr)
	return ring


static func _pool_into(g: Geo, key: String, c: Vector3, radius: float, r: RandomNumberGenerator, cc: Color, rim: Color, splats := 6) -> void:
	var n := clampi(int(radius * 14.0) + 8, 9, 28)
	var ring := _blob_ring(r, radius, n)
	var outer := []
	var inner := []
	for p in ring:
		outer.append(c + Vector3(p.x, 0.004, p.y))
		inner.append(c + Vector3(p.x * 0.7, 0.01, p.y * 0.7))
	var up := Vector3.UP
	g.fan(key, c + Vector3(0, 0.012, 0), inner, up, cc, cc)
	for k in n:
		var k1 := (k + 1) % n
		g.quad(key, [inner[k], inner[k1], outer[k1], outer[k]], [up, up, up, up], [cc, cc, rim, rim])
	# drips and splashes round it
	for s in r.randi_range(mini(3, splats), splats):
		var a := r.randf() * TAU
		var dd := radius * r.randf_range(1.05, 1.4)
		var sc := c + Vector3(cos(a) * dd, 0, sin(a) * dd)
		var sr := radius * r.randf_range(0.06, 0.15)
		var sring := []
		for p in _blob_ring(r, sr, 6):
			sring.append(sc + Vector3(p.x, 0.005, p.y))
		g.fan(key, sc + Vector3(0, 0.008, 0), sring, up, cc, rim)


## A pool of blood: an irregular flat blob with lobes and drips, y 0.004..0.012.
static func blood_pool(radius: float, seed: int) -> Dictionary:
	return _cached("pool|%.2f|%d" % [radius, seed], func() -> Dictionary:
		var g := Geo.new()
		_pool_into(g, "blood_pool", Vector3.ZERO, radius, _rng(seed), Color(0.55, 0.5, 0.5), Color(1.0, 0.75, 0.6))
		return _commit(g)[0])


## The same in the freezer: frozen pale pink ice.
static func blood_frozen(radius: float, seed: int) -> Dictionary:
	return _cached("frozenpool|%.2f|%d" % [radius, seed], func() -> Dictionary:
		var g := Geo.new()
		_pool_into(g, "blood_frozen", Vector3.ZERO, radius, _rng(seed), Color(0.9, 0.82, 0.86), Color(1.0, 0.98, 1.0))
		return _commit(g)[0])


## Butchers' furniture, origin floor centre: "butcher" (2.0 x 0.9 x 0.9, thick
## bloody wooden top on steel legs, a shelf), "cutting" (3.0 x 0.9 x 1.0),
## "block" (round end-grain block, 0.7 across, 0.85 high). Tools on top.
static func workbench(kind: String, seed: int) -> Dictionary:
	return _cached("bench|%s|%d" % [kind, seed], func() -> Dictionary: return _bench(kind, seed))


static func _bench(kind: String, seed: int) -> Dictionary:
	var r := _rng(seed)
	var g := Geo.new()
	var w := Color.WHITE
	var size: Vector3
	if kind == "block":
		size = Vector3(0.7, 0.85, 0.7)
		# a thick end-grain round on three stubby legs, its top dished by years of chopping
		g.lathe("wood_block", [Vector2(0.33, 0.38), Vector2(0.35, 0.42), Vector2(0.35, 0.8), Vector2(0.34, 0.85), Vector2(0.2, 0.83), Vector2(0.0, 0.815)], 12, w, Vector3.ZERO,
			[Color(0.7, 0.6, 0.55), w, w, Color(0.8, 0.6, 0.55), Color(0.45, 0.25, 0.22), Color(0.4, 0.2, 0.18)])
		g.lathe("wood_block", [Vector2(0.0, 0.38), Vector2(0.33, 0.38)], 12, Color(0.5, 0.4, 0.35))
		for k in 3:
			var a := TAU * k / 3.0 + 0.3
			g.tube("rust_steel", Vector3(cos(a) * 0.26, 0.4, sin(a) * 0.26), Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), 0.03, 0.025, 4, w, w, false)
		g.lathe("steel", [Vector2(0.356, 0.62), Vector2(0.356, 0.66)], 12, w)     # an iron band
		# a cleaver chopped into it, standing up
		var cb := Basis(Vector3.UP, r.randf_range(0, TAU)) * Basis(Vector3.FORWARD, 0.15)
		var cc := Vector3(r.randf_range(-0.04, 0.04), 0.84, r.randf_range(-0.04, 0.04))
		g.box("steel", cc + cb * Vector3(-0.05, 0.05, 0), Vector3(0.22, 0.12, 0.006), w, cb)
		g.box("darkwood", cc + cb * Vector3(0.12, 0.1, 0), Vector3(0.13, 0.03, 0.025), w, cb)
		_pool_into(g, "blood_pool", Vector3(0.0, 0.81, 0.0), 0.16, r, Color(0.5, 0.45, 0.45), Color(0.9, 0.6, 0.5), 2)
		var kb := Basis(Vector3.UP, r.randf() * TAU)
		g.box("steel", Vector3(0, 0.853, 0) + kb * Vector3(0.0, 0, 0.18), Vector3(0.2, 0.004, 0.03), w, kb)
		g.box("plastic", Vector3(0, 0.86, 0) + kb * Vector3(-0.15, 0, 0.18), Vector3(0.11, 0.02, 0.025), Color(0.85, 0.85, 0.82), kb)
	else:
		var cutting := kind == "cutting"
		size = Vector3(3.0, 0.9, 1.0) if cutting else Vector3(2.0, 0.9, 0.9)
		var top := 0.12 if not cutting else 0.08
		g.box("wood_block", Vector3(0, size.y - top * 0.5, 0), Vector3(size.x, top, size.z), w)
		var nx := 3 if cutting else 2
		for ix in nx:
			for sz: float in [-1.0, 1.0]:
				var x := lerpf(-size.x * 0.5 + 0.08, size.x * 0.5 - 0.08, float(ix) / (nx - 1))
				g.box("steel", Vector3(x, (size.y - top) * 0.5, sz * (size.z * 0.5 - 0.07)), Vector3(0.05, size.y - top, 0.05), w)
		g.box("galv", Vector3(0, 0.2, 0), Vector3(size.x - 0.1, 0.025, size.z - 0.1), Color(0.8, 0.7, 0.65))
		for sx: float in [-1.0, 1.0]:
			g.box("steel", Vector3(0, 0.2, sx * (size.z * 0.5 - 0.07)), Vector3(size.x - 0.12, 0.04, 0.03), w)
		# blood soaked into the top, running down the front edge
		for k in r.randi_range(1, 2):
			_pool_into(g, "blood_pool", Vector3(r.randf_range(-size.x * 0.35, size.x * 0.35), size.y - 0.003, r.randf_range(-0.2, 0.2)),
				r.randf_range(0.15, 0.3), r, Color(0.5, 0.45, 0.45), Color(0.9, 0.6, 0.5), 3)
		for k in r.randi_range(4, 7):
			# runs of blood down the edge of the top
			var x := r.randf_range(-size.x * 0.45, size.x * 0.45)
			var ln := r.randf_range(0.05, 0.3)
			var sg := -1.0 if r.randf() < 0.5 else 1.0
			var zf := sg * (size.z * 0.5 + 0.002)
			var dw := r.randf_range(0.01, 0.03)
			g.flat("gore", Vector3(x - dw, size.y, zf), Vector3(x + dw, size.y, zf), Vector3(x + dw * 0.5, size.y - top - ln, zf), Vector3(x - dw * 0.5, size.y - top - ln, zf), w)
		# stuff on the shelf: a crate of trotters, a bucket
		g.box("plastic", Vector3(-size.x * 0.25, 0.32, 0), Vector3(0.5, 0.22, 0.35), Color(0.35, 0.45, 0.6))
		g.lathe("galv", [Vector2(0.11, 0.213), Vector2(0.14, 0.45), Vector2(0.13, 0.45), Vector2(0.1, 0.24)], 6, Color(0.7, 0.6, 0.55), Vector3(size.x * 0.25, 0, 0))
		_tools(g, size.y, size.x, size.z, r, 3 if cutting else 4)
	return {"parts": _commit(g), "size": size}


# =================================================================== pens

## A galvanised tube fence along +X from the origin, 1.15 m high: posts every
## 1.5 m, three rails. gate = a 2.0 m opening in the middle with the gate
## leaf swung open 70-110 deg (seeded; to +Z or -Z).
static func pen_section(length: float, gate: bool, seed: int) -> Array:
	return _cached("pen|%.2f|%s|%d" % [length, gate, seed], func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var dungc := Color(0.55, 0.45, 0.32)
		var g0 := length * 0.5 - 1.0
		var g1 := length * 0.5 + 1.0
		var posts := []
		var n := maxi(1, int(round(length / 1.5)))
		for k in n + 1:
			posts.append(length * k / n)
		if gate:
			var keep := []
			for x in posts:
				if x < g0 - 0.3 or x > g1 + 0.3:
					keep.append(x)
			keep.append(g0)
			keep.append(g1)
			keep.sort()
			posts = keep
		for x in posts:
			g.tube("galv", Vector3(x, 0, 0), Vector3(x, 1.15, 0), 0.032, 0.032, 6, dungc, w)
		var spans := [[0.0, length]] if not gate else [[0.0, g0], [g1, length]]
		for sp in spans:
			if sp[1] - sp[0] < 0.05:
				continue
			for y: float in [0.35, 0.75, 1.12]:
				var c := dungc if y < 0.4 else w
				g.tube("galv", Vector3(sp[0], y, 0), Vector3(sp[1], y, 0), 0.022, 0.022, 5, c, c, false)
		if gate:
			var ang := deg_to_rad(r.randf_range(70.0, 110.0)) * (1.0 if r.randf() < 0.5 else -1.0)
			var hb := Basis(Vector3.UP, ang)
			var o := Vector3(g0 + 0.05, 0, 0)
			var lw := 1.85
			var frame := [[Vector3(0, 0.12, 0), Vector3(lw, 0.12, 0)], [Vector3(0, 1.08, 0), Vector3(lw, 1.08, 0)],
				[Vector3(0, 0.12, 0), Vector3(0, 1.08, 0)], [Vector3(lw, 0.12, 0), Vector3(lw, 1.08, 0)],
				[Vector3(0, 0.6, 0), Vector3(lw, 0.6, 0)], [Vector3(lw * 0.5, 0.12, 0), Vector3(lw * 0.5, 1.08, 0)]]
			for seg in frame:
				g.tube("galv", o + hb * (seg[0] as Vector3), o + hb * (seg[1] as Vector3), 0.02, 0.02, 5, w, w, false)
		return _commit(g))


## A steel feed trough along +X from the origin, 0.5 wide (z -0.25..0.25),
## 0.35 high, crusted inside.
static func feed_trough(length: float, seed: int) -> Array:
	return _cached("trough|%.2f|%d" % [length, seed], func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var x0 := 0.0
		var x1 := length
		# a U section: two sloped sides and the bottom, the end plates
		var prof := [Vector2(-0.25, 0.35), Vector2(-0.17, 0.05), Vector2(0.17, 0.05), Vector2(0.25, 0.35)]
		for i in 3:
			var a: Vector2 = prof[i]
			var b: Vector2 = prof[i + 1]
			g.flat("galv", Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x), w, true)
		for x in [x0, x1]:
			g.flat("galv", Vector3(x, 0.35, -0.25), Vector3(x, 0.05, -0.17), Vector3(x, 0.05, 0.17), Vector3(x, 0.35, 0.25), w, true)
		for x in [x0 + 0.1, x1 - 0.1]:
			g.box("galv", Vector3(x, 0.025, 0), Vector3(0.05, 0.05, 0.4), w)
		g.box("rust_steel", Vector3(length * 0.5, 0.35, -0.25), Vector3(length, 0.02, 0.02), w)
		g.box("rust_steel", Vector3(length * 0.5, 0.35, 0.25), Vector3(length, 0.02, 0.02), w)
		# the old feed and filth caked in the bottom
		var fill := 0.08 + r.randf() * 0.06
		var hw := lerpf(0.17, 0.25, (fill - 0.05) / 0.3)
		g.flat("gore", Vector3(x0 + 0.01, fill, -hw), Vector3(x0 + 0.01, fill, hw), Vector3(x1 - 0.01, fill, hw), Vector3(x1 - 0.01, fill, -hw), Color(0.35, 0.3, 0.2))
		return _commit(g))


# =================================================================== lamps and curtains

## A hanging lamp, origin at its top mount, hanging -Y by `drop`. kinds
## "dish" (enamel dish shade), "cage" (a caged bulb), "tube" (a fluorescent
## batten on two chains, 1.25 m along X). "bulb" is a part with mat null (the
## map makes it glow); light_offset is where the light sits.
static func hanging_lamp(kind: String, seed: int) -> Dictionary:
	return _cached("lamp|%s|%d" % [kind, seed], func() -> Dictionary:
		var r := _rng(seed)
		var g := Geo.new()
		var bg := Geo.new()
		var w := Color.WHITE
		var drop := 0.3
		var lo := Vector3.ZERO
		var dirt := Color(0.75, 0.72, 0.6)
		match kind:
			"dish":
				drop = 0.35
				g.tube("rust_steel", Vector3(0, 0, 0), Vector3(0, -0.08, 0), 0.014, 0.014, 5, w, w, false)
				g.lathe("rust_steel", [Vector2(0.04, -0.15), Vector2(0.04, -0.1), Vector2(0.03, -0.08)], 6, w)
				# the shade: dark green enamel outside (chipped), dirty white inside
				var outp := [Vector2(0.245, -0.345), Vector2(0.22, -0.31), Vector2(0.12, -0.2), Vector2(0.045, -0.13)]
				var colo := []
				for k in outp.size():
					colo.append(Color(0.3, 0.42, 0.34) * (1.0 if r.randf() > 0.25 else 0.5))
				g.lathe("enamel", outp, 10, w, Vector3.ZERO, colo)
				g.lathe("enamel", [Vector2(0.045, -0.13), Vector2(0.12, -0.2), Vector2(0.22, -0.31), Vector2(0.245, -0.345)], 10, dirt)
				bg.blob("bulb", Vector3(0, -0.2, 0), Vector3(0.042, 0.055, 0.042), Basis(Vector3.RIGHT, PI * 0.5), 6, 4)
				lo = Vector3(0, -0.24, 0)
			"cage":
				drop = 0.3
				g.tube("rust_steel", Vector3(0, 0, 0), Vector3(0, -0.06, 0), 0.012, 0.012, 5, w, w, false)
				g.lathe("rust_steel", [Vector2(0.04, -0.1), Vector2(0.06, -0.07), Vector2(0.055, -0.06), Vector2(0.0, -0.06)], 6, w)
				for k in 6:
					var a := TAU * k / 6.0
					g.path("rust_steel", [Vector3(cos(a) * 0.05, -0.08, sin(a) * 0.05), Vector3(cos(a) * 0.065, -0.17, sin(a) * 0.065), Vector3(cos(a) * 0.035, -0.27, sin(a) * 0.035)],
						[0.0035, 0.0035, 0.0035], 3, [w, w, w], false)
				g.lathe("rust_steel", [Vector2(0.066, -0.175), Vector2(0.066, -0.165)], 8, w)
				g.tube("rust_steel", Vector3(0, -0.27, 0), Vector3(0, -0.3, 0), 0.035, 0.012, 5, w, w)
				bg.blob("bulb", Vector3(0, -0.16, 0), Vector3(0.036, 0.05, 0.036), Basis(Vector3.RIGHT, PI * 0.5), 6, 4)
				lo = Vector3(0, -0.16, 0)
			_:
				drop = 0.25
				for sx: float in [-0.5, 0.5]:
					for k in 5:
						var y := -k * 0.034
						g.box("rust_steel", Vector3(sx, y - 0.017, 0), Vector3(0.006, 0.03, 0.016 if k % 2 else 0.006), w)
				g.box("enamel", Vector3(0, -0.195, 0), Vector3(1.25, 0.05, 0.1), dirt)
				g.box("enamel", Vector3(0, -0.215, 0.06), Vector3(1.25, 0.01, 0.02), dirt)
				g.box("enamel", Vector3(0, -0.215, -0.06), Vector3(1.25, 0.01, 0.02), dirt)
				bg.tube("bulb", Vector3(-0.58, -0.235, 0), Vector3(0.58, -0.235, 0), 0.016, 0.016, 6, w, w)
				lo = Vector3(0, -0.24, 0)
		var bulb: Dictionary = _commit(bg)[0]
		bulb["mat"] = null
		return {"parts": _commit(g), "bulb": bulb, "drop": drop, "light_offset": lo})


## A lamp cable `length` long down -Y from the origin.
static func hanging_lamp_cable(length: float) -> Array:
	return _cached("cable|%.2f" % length, func() -> Array:
		var g := Geo.new()
		var k := Color(0.12, 0.11, 0.1)
		g.tube("plastic", Vector3.ZERO, Vector3(0, -length, 0), 0.008, 0.008, 4, k, k, false)
		return _commit(g))


## PVC strip curtain: a bar centred on the origin (width along X), strips
## 0.2 wide, overlapping, some torn short, smeared with blood low down,
## hanging -Y by `height`. Non-colliding; translucent.
static func strip_curtain(width: float, height: float, seed: int) -> Array:
	return _cached("curtain|%.2f|%.2f|%d" % [width, height, seed], func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		g.box("steel", Vector3(0, 0.02, 0), Vector3(width + 0.1, 0.04, 0.04), w)
		var n := int(ceil(width / 0.16))
		for k in n:
			var x := -width * 0.5 + (k + 0.5) * width / n
			var z := 0.006 if k % 2 else -0.006
			var hgt := height * (r.randf_range(0.35, 0.75) if r.randf() < 0.12 else r.randf_range(0.97, 1.0))
			var tilt := r.randf_range(-0.04, 0.04)
			var bloody := r.randf() < 0.45
			var rows := 4
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			for j in rows + 1:
				var t := float(j) / rows
				var y := -hgt * t
				var off := Vector3(sin(tilt) * hgt * t, 0, z + sin(t * 3.0 + k) * 0.01)
				var lp := Vector3(x - 0.1, y, 0) + off
				var rp := Vector3(x + 0.1, y, 0) + off
				var c := Color(0.85, 0.9, 0.85)
				if bloody and t > 0.55:
					c = Color(0.55, 0.2, 0.18).lerp(c, r.randf_range(0.0, 0.4))
				if j > 0:
					g.flat("rubber", prev_l, prev_r, rp, lp, c, false)
				prev_l = lp
				prev_r = rp
		return _commit(g))


# =================================================================== the plant's machines

static func _sized(g: Geo, size: Vector3) -> Dictionary:
	return {"parts": _commit(g), "size": size}


## The scalding tank: 8 x 3 x 1.0 steel tank (8 along X), grey scum at 0.85.
static func scald_tank(seed: int) -> Dictionary:
	return _cached("scald|%d" % seed, func() -> Dictionary:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var stain := Color(0.7, 0.62, 0.5)
		for sz: float in [-1.0, 1.0]:
			g.box("steel", Vector3(0, 0.5, sz * 1.475), Vector3(8.0, 1.0, 0.05), w)
			g.box("steel", Vector3(0, 1.0, sz * 1.48), Vector3(8.06, 0.04, 0.12), w)
		for sx: float in [-1.0, 1.0]:
			g.box("steel", Vector3(sx * 3.975, 0.5, 0), Vector3(0.05, 1.0, 2.9), w)
			g.box("steel", Vector3(sx * 3.98, 1.0, 0), Vector3(0.12, 0.04, 3.0), w)
		for k in 5:
			var x := -3.2 + k * 1.6
			for sz: float in [-1.0, 1.0]:
				g.box("steel", Vector3(x, 0.5, sz * 1.51), Vector3(0.08, 0.96, 0.03), w)        # stiffeners
		# a scum line inside the walls, the scum itself, crud floating in it
		for sz: float in [-1.0, 1.0]:
			g.box("gore", Vector3(0, 0.87, sz * 1.445), Vector3(7.9, 0.06, 0.005), stain * 0.6)
		var nx := 16
		var nz := 6
		var cf := func(x: float, z: float) -> Color:
			var v := _vn(Vector3(x * 1.3, 0, z * 1.3), seed)
			return Color(0.9, 0.85, 0.7) * (0.55 + 0.7 * v)
		for i in nx:
			for j in nz:
				var x0 := -3.95 + 7.9 * i / nx
				var x1 := -3.95 + 7.9 * (i + 1) / nx
				var z0 := -1.45 + 2.9 * j / nz
				var z1 := -1.45 + 2.9 * (j + 1) / nz
				g.quad("scum_water", [Vector3(x0, 0.85, z0), Vector3(x1, 0.85, z0), Vector3(x1, 0.85, z1), Vector3(x0, 0.85, z1)],
					[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [cf.call(x0, z0), cf.call(x1, z0), cf.call(x1, z1), cf.call(x0, z1)])
		for k in 7:
			var c := Vector3(r.randf_range(-3.5, 3.5), 0.86, r.randf_range(-1.2, 1.2))
			g.blob("gore", c, Vector3(r.randf_range(0.1, 0.3), 0.02, r.randf_range(0.08, 0.2)), Basis(Vector3.UP, r.randf() * TAU), 6, 3, Callable(),
				func(_d: Vector3) -> Color: return Color(0.5, 0.45, 0.3))
		# the drain valve and steam inlet
		g.tube("rust_steel", Vector3(4.0, 0.15, 0.8), Vector3(4.35, 0.15, 0.8), 0.06, 0.06, 8, w, w)
		g.tube("rust_steel", Vector3(4.35, 0.15, 0.8), Vector3(4.35, 0.0, 0.8), 0.06, 0.06, 8, w, w)
		g.box("rust_steel", Vector3(4.2, 0.27, 0.8), Vector3(0.04, 0.2, 0.04), w)
		g.tube("rust_steel", Vector3(-3.6, 1.1, -1.6), Vector3(-3.6, 0.7, -1.6), 0.05, 0.05, 8, w, w)
		g.tube("rust_steel", Vector3(-3.6, 0.7, -1.6), Vector3(-3.6, 0.7, -1.3), 0.05, 0.05, 8, w, w)
		return _sized(g, Vector3(8.0, 1.0, 3.0)))


## The dehairing machine: a paddle drum in a steel cradle, 3 x 2.2 x 2
## (3 along X), its hood flat on top (a perch).
static func dehairer(seed: int) -> Dictionary:
	return _cached("dehair|%d" % seed, func() -> Dictionary:
		var g := Geo.new()
		var w := Color.WHITE
		var rust := Color(0.75, 0.65, 0.55)
		for sx: float in [-1.0, 1.0]:
			g.box("galv", Vector3(sx * 1.45, 1.1, 0), Vector3(0.1, 2.2, 2.0), rust)            # end frames
		g.box("steel", Vector3(0, 2.17, 0), Vector3(3.0, 0.06, 2.0), w)                      # the flat hood
		for sz: float in [-1.0, 1.0]:
			g.box("steel", Vector3(0, 1.95, sz * 0.97), Vector3(2.8, 0.45, 0.04), w)
			g.box("galv", Vector3(0, 0.45, sz * 0.8), Vector3(2.8, 0.9, 0.05), rust)
		g.box("galv", Vector3(0, 0.05, 0), Vector3(2.8, 0.1, 1.6), rust)                       # the trough under the drum
		# the drum: a shaft with rows of paddles round it
		g.tube("rust_steel", Vector3(-1.45, 1.1, 0), Vector3(1.45, 1.1, 0), 0.07, 0.07, 8, w, w)
		for k in 8:
			var a := TAU * k / 8.0
			var dirv := Vector3(0, cos(a), sin(a))
			for x: float in [-0.9, -0.3, 0.3, 0.9]:
				var px: float = x + (0.15 if k % 2 else -0.15)
				g.box("rust_steel", Vector3(px, 1.1, 0) + dirv * 0.4, Vector3(0.3, 0.06, 0.5), rust, Basis(Vector3.RIGHT, a))
				g.box("plastic", Vector3(px, 1.1, 0) + dirv * 0.7, Vector3(0.28, 0.04, 0.12), Color(0.18, 0.16, 0.14), Basis(Vector3.RIGHT, a))
		g.box("galv", Vector3(1.6, 0.9, 0.6), Vector3(0.2, 0.5, 0.5), Color(0.35, 0.4, 0.3))     # the motor
		g.tube("rust_steel", Vector3(1.5, 1.1, 0), Vector3(1.7, 0.95, 0.6), 0.03, 0.03, 5, w, w)
		# bristle and scurf caked in the trough
		g.box("gore", Vector3(0, 0.11, 0), Vector3(2.6, 0.02, 1.4), Color(0.45, 0.38, 0.3))
		return _sized(g, Vector3(3.0, 2.2, 2.0)))


## The plant's machines (origin floor centre, fronts +Z; flat tops where a
## perch sits): "dehider" (top 2.2), "hide_press" (2.0), "split_platform"
## (1.9), "wash_cabinet", "boiler", "compressor", "tallow_tank" (1.85),
## "feed_hopper", "stun_box".
static func machine(kind: String, seed: int) -> Dictionary:
	return _cached("mach|%s|%d" % [kind, seed], func() -> Dictionary: return _machine(kind, seed))


static func _machine(kind: String, seed: int) -> Dictionary:
	var r := _rng(seed)
	var g := Geo.new()
	var w := Color.WHITE
	var rust := Color(0.75, 0.65, 0.55)
	var paint := Color(0.45, 0.52, 0.42)
	var k := Color(0.1, 0.1, 0.1)
	var size := Vector3.ONE
	match kind:
		"dehider":
			size = Vector3(2.4, 2.2, 1.6)
			g.box("galv", Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 1.4), paint)
			g.box("steel", Vector3(0, 2.17, 0), Vector3(2.4, 0.06, 1.6), w)
			for sx: float in [-1.0, 1.0]:
				g.box("galv", Vector3(sx * 1.1, 1.65, 0), Vector3(0.2, 1.0, 1.4), paint)
			for y: float in [1.45, 1.85]:
				g.tube("rust_steel", Vector3(-1.0, y, 0.2), Vector3(1.0, y, 0.2), 0.12, 0.12, 10, w, w)
			g.box("gore", Vector3(0, 1.21, 0.3), Vector3(1.9, 0.02, 0.6), Color(0.45, 0.3, 0.25))
			g.flat("pigskin", Vector3(-0.8, 1.3, 0.75), Vector3(0.8, 1.3, 0.75), Vector3(0.9, 0.3, 1.0), Vector3(-0.7, 0.25, 1.0), Color(0.8, 0.7, 0.6), true)   # a hide hanging off it
			g.box("galv", Vector3(1.0, 1.0, 0.72), Vector3(0.3, 0.4, 0.06), Color(0.55, 0.5, 0.4))
		"hide_press":
			size = Vector3(1.8, 2.0, 1.4)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					g.box("galv", Vector3(sx * 0.82, 1.0, sz * 0.62), Vector3(0.14, 2.0, 0.14), paint)
			g.box("steel", Vector3(0, 1.97, 0), Vector3(1.8, 0.06, 1.4), w)
			g.box("galv", Vector3(0, 1.75, 0), Vector3(1.6, 0.35, 1.2), paint)
			g.tube("steel", Vector3(0, 1.58, 0), Vector3(0, 1.05, 0), 0.09, 0.09, 10, w, w)
			g.box("rust_steel", Vector3(0, 1.0, 0), Vector3(1.4, 0.1, 1.0), rust)
			g.box("galv", Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 1.2), paint)
			for h in 4:
				g.box("pigskin", Vector3(r.randf_range(-0.1, 0.1), 0.53 + h * 0.05, r.randf_range(-0.1, 0.1)), Vector3(1.3, 0.04, 0.9), Color(0.7, 0.55, 0.5) * r.randf_range(0.7, 1.0), Basis(Vector3.UP, r.randf_range(-0.1, 0.1)))
		"split_platform":
			size = Vector3(2.0, 1.9, 2.0)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					g.box("galv", Vector3(sx * 0.92, 0.93, sz * 0.92), Vector3(0.08, 1.86, 0.08), rust)
			g.box("steel", Vector3(0, 1.87, 0), Vector3(2.0, 0.06, 2.0), w)
			for sz: float in [-1.0, 1.0]:
				g.box("galv", Vector3(0, 1.78, sz * 0.97), Vector3(2.0, 0.12, 0.05), rust)
			for s in 5:
				g.box("galv", Vector3(0.88, 0.3 + s * 0.32, 0), Vector3(0.22, 0.04, 0.6), w)   # steps up the side, inside the footprint
			g.box("plastic", Vector3(-0.5, 1.95, 0.4), Vector3(0.5, 0.1, 0.2), Color(0.6, 0.45, 0.2))   # the splitting saw's case
		"wash_cabinet":
			size = Vector3(2.0, 2.6, 1.6)
			for sx: float in [-1.0, 1.0]:
				g.box("steel", Vector3(sx * 0.98, 1.3, 0), Vector3(0.04, 2.6, 1.6), w)
			g.box("steel", Vector3(0, 2.58, 0), Vector3(2.0, 0.04, 1.6), w)
			g.box("steel", Vector3(0, 1.3, -0.78), Vector3(2.0, 2.6, 0.04), w)
			for s in 6:
				g.tube("steel", Vector3(-0.9, 0.5 + s * 0.35, 0.5), Vector3(0.9, 0.5 + s * 0.35, 0.5), 0.015, 0.015, 5, w, w)
			g.box("gore", Vector3(0, 0.01, 0), Vector3(1.8, 0.01, 1.4), Color(0.6, 0.3, 0.25))
		"boiler":
			size = Vector3(3.0, 3.3, 1.6)      # (to the flue's top)
			g.set_xf(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 1.2, 0)))
			g.lathe("rust_steel", [Vector2(0.0, -1.45), Vector2(0.75, -1.4), Vector2(0.8, -1.3), Vector2(0.8, 1.3), Vector2(0.75, 1.4), Vector2(0.0, 1.45)], 14, rust)
			g.set_xf(Transform3D())
			for x: float in [-0.9, 0.9]:
				g.box("galv", Vector3(x, 0.3, 0), Vector3(0.3, 0.6, 1.4), w)
			g.tube("rust_steel", Vector3(-1.0, 1.95, 0), Vector3(-1.0, 3.3, 0), 0.15, 0.15, 10, w, w)
			g.tube("steel", Vector3(0.5, 1.95, 0), Vector3(0.5, 2.2, 0), 0.06, 0.06, 8, w, w)
			g.tube("steel", Vector3(1.45, 1.3, 0.4), Vector3(1.55, 1.3, 0.4), 0.1, 0.1, 10, w, w)    # the gauge
			g.box("rust_steel", Vector3(1.47, 0.9, 0), Vector3(0.05, 0.6, 0.7), Color(0.3, 0.25, 0.2))  # the firebox door
		"compressor":
			size = Vector3(1.6, 1.2, 0.9)
			g.set_xf(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.45, 0)))
			g.lathe("galv", [Vector2(0.0, -0.75), Vector2(0.35, -0.7), Vector2(0.38, -0.6), Vector2(0.38, 0.6), Vector2(0.35, 0.7), Vector2(0.0, 0.75)], 12, Color(0.5, 0.25, 0.2))
			g.set_xf(Transform3D())
			g.box("galv", Vector3(-0.3, 0.95, 0), Vector3(0.45, 0.4, 0.4), paint)
			g.box("galv", Vector3(0.35, 0.95, 0), Vector3(0.35, 0.45, 0.35), Color(0.3, 0.3, 0.32))
			g.box("galv", Vector3(0, 0.05, 0), Vector3(1.4, 0.1, 0.8), w)
		"tallow_tank":
			size = Vector3(1.5, 1.85, 1.5)
			g.lathe("rust_steel", [Vector2(0.0, 0.5), Vector2(0.62, 0.55), Vector2(0.72, 0.65), Vector2(0.72, 1.82), Vector2(0.0, 1.82)], 14, rust)
			for s in 4:
				var a := TAU * s / 4.0 + PI * 0.25
				g.box("galv", Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55), Vector3(0.08, 0.6, 0.08), w)
			g.lathe("steel", [Vector2(0.73, 1.82), Vector2(0.75, 1.85), Vector2(0.0, 1.85)], 14, w)
			g.tube("rust_steel", Vector3(0, 0.5, 0), Vector3(0, 0.2, 0), 0.06, 0.06, 8, w, w)
			g.box("gore", Vector3(0.2, 0.004, 0.1), Vector3(0.6, 0.004, 0.5), Color(0.6, 0.55, 0.35))       # tallow spill
		"feed_hopper":
			size = Vector3(1.8, 3.0, 1.8)
			g.lathe("galv", [Vector2(0.15, 1.0), Vector2(0.85, 2.0), Vector2(0.88, 3.0), Vector2(0.0, 3.0)], 4, Color(0.8, 0.78, 0.7))
			for s in 4:
				var a := TAU * s / 4.0
				g.box("galv", Vector3(cos(a) * 0.62, 1.0, sin(a) * 0.62), Vector3(0.07, 2.0, 0.07), w)
			g.tube("galv", Vector3(0, 1.0, 0), Vector3(0, 0.5, 0), 0.12, 0.12, 8, w, w)
		"stun_box":
			size = Vector3(2.4, 1.6, 0.9)
			for sz: float in [-1.0, 1.0]:
				g.box("steel", Vector3(0, 0.9, sz * 0.42), Vector3(2.4, 1.4, 0.04), w)
				for s in 4:
					g.box("galv", Vector3(-1.0 + s * 0.66, 0.9, sz * 0.44), Vector3(0.06, 1.4, 0.02), rust)
			g.box("galv", Vector3(0, 0.1, 0), Vector3(2.4, 0.2, 0.86), rust)
			g.box("galv", Vector3(-1.1, 1.55, 0), Vector3(0.2, 0.1, 0.88), paint)
			g.tube("plastic", Vector3(-1.1, 1.58, 0.3), Vector3(-0.6, 1.2, 0.38), 0.015, 0.015, 4, k, k)
			g.box("plastic", Vector3(-0.55, 1.2, 0.38), Vector3(0.08, 0.3, 0.06), Color(0.7, 0.5, 0.1))   # the stunning tongs' handle
			g.box("gore", Vector3(0.3, 0.205, 0), Vector3(1.5, 0.005, 0.7), Color(0.6, 0.35, 0.25))
		_:
			g.box("galv", Vector3(0, 0.5, 0), Vector3.ONE, w)
	return _sized(g, size)


## A wheeled steel offal tub (1.0 x 0.85 x 0.7) heaped with guts.
static func offal_tub(seed: int) -> Dictionary:
	return _cached("tub|%d" % seed, func() -> Dictionary:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var k := Color(0.15, 0.15, 0.15)
		for sx: float in [-1.0, 1.0]:
			g.box("steel", Vector3(sx * 0.485, 0.47, 0), Vector3(0.03, 0.6, 0.7), w)
		for sz: float in [-1.0, 1.0]:
			g.box("steel", Vector3(0, 0.47, sz * 0.335), Vector3(0.94, 0.6, 0.03), w)
		g.box("steel", Vector3(0, 0.18, 0), Vector3(0.94, 0.03, 0.64), w)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				g.box("galv", Vector3(sx * 0.4, 0.13, sz * 0.25), Vector3(0.03, 0.08, 0.03), w)
				g.tube("plastic", Vector3(sx * 0.4 - 0.02, 0.05, sz * 0.25), Vector3(sx * 0.4 + 0.02, 0.05, sz * 0.25), 0.05, 0.05, 6, k, k)
		# the guts: coils heaped up over the rim, a dark liver, blood down the side
		for c in 4:
			var pts := []
			var rr := []
			var cc := []
			var p := Vector3(r.randf_range(-0.3, 0.3), 0.72, r.randf_range(-0.2, 0.2))
			var a := r.randf() * TAU
			for s in 8:
				pts.append(p)
				rr.append(0.04)
				cc.append(w if s % 2 else Color(0.85, 0.8, 0.85))
				a += r.randf_range(-1.4, 1.4)
				p = Vector3(clampf(p.x + cos(a) * 0.1, -0.4, 0.4), 0.72 + r.randf_range(0.0, 0.07), clampf(p.z + sin(a) * 0.1, -0.26, 0.26))
			g.path("offal", pts, rr, 4, cc)
		g.blob("gore", Vector3(0.15, 0.74, 0.05), Vector3(0.2, 0.06, 0.13), Basis(Vector3.UP, r.randf()), 6, 4)
		g.box("blood_pool", Vector3(0, 0.71, 0), Vector3(0.92, 0.01, 0.62), Color(0.6, 0.5, 0.5))
		g.box("gore", Vector3(0.2, 0.5, 0.352), Vector3(0.08, 0.4, 0.004), w)
		return _sized(g, Vector3(1.0, 0.85, 0.7)))


## A heap of guts on the floor, about 1.2 m across.
static func offal_heap(seed: int) -> Array:
	return _cached("heap|%d" % seed, func() -> Array:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		_pool_into(g, "blood_pool", Vector3.ZERO, 0.48, r, Color(0.5, 0.45, 0.45), Color(0.9, 0.65, 0.55), 3)
		for c in 6:
			var pts := []
			var rr := []
			var cc := []
			var p := Vector3(r.randf_range(-0.3, 0.3), 0.04, r.randf_range(-0.3, 0.3))
			var a := r.randf() * TAU
			for s in 10:
				pts.append(p)
				rr.append(0.038)
				cc.append(w if s % 2 else Color(0.8, 0.75, 0.82))
				a += r.randf_range(-1.3, 1.3)
				p = Vector3(clampf(p.x + cos(a) * 0.1, -0.45, 0.45), 0.04 + 0.06 * c / 5.0 + r.randf_range(0, 0.06), clampf(p.z + sin(a) * 0.1, -0.45, 0.45))
			g.path("offal", pts, rr, 4, cc)
		for c in 3:
			g.blob("gore", Vector3(r.randf_range(-0.35, 0.35), 0.05, r.randf_range(-0.35, 0.35)), Vector3(r.randf_range(0.12, 0.2), 0.05, r.randf_range(0.1, 0.15)), Basis(Vector3.UP, r.randf() * TAU), 6, 4)
		g.blob("meat", Vector3(r.randf_range(-0.2, 0.2), 0.07, r.randf_range(-0.2, 0.2)), Vector3(0.15, 0.07, 0.11), Basis(Vector3.UP, r.randf() * TAU), 6, 4, Callable(),
			func(_d: Vector3) -> Color: return Color(1.0, 0.75, 0.8))
		return _commit(g))


## Trolleys, origin floor centre: "meat" (a rack trolley with hooks, 1.2 x 1.6
## x 0.7), "hand_truck" (0.6 x 1.3 x 0.5, nose plate at +Z), "gurney" (a
## stainless table on castors, 2.0 x 0.9 x 0.7).
static func trolley(kind: String, seed: int) -> Dictionary:
	return _cached("trolley|%s|%d" % [kind, seed], func() -> Dictionary:
		var r := _rng(seed)
		var g := Geo.new()
		var w := Color.WHITE
		var k := Color(0.15, 0.15, 0.15)
		var size := Vector3.ONE
		match kind:
			"meat":
				size = Vector3(1.2, 1.6, 0.7)
				for sx: float in [-1.0, 1.0]:
					g.tube("steel", Vector3(sx * 0.55, 0.12, -0.3), Vector3(sx * 0.55, 0.12, 0.3), 0.02, 0.02, 5, w, w)
					g.tube("steel", Vector3(sx * 0.55, 0.12, 0), Vector3(sx * 0.55, 1.55, 0), 0.022, 0.022, 5, w, w)
					for sz: float in [-1.0, 1.0]:
						g.tube("plastic", Vector3(sx * 0.55 - 0.02, 0.05, sz * 0.3), Vector3(sx * 0.55 + 0.02, 0.05, sz * 0.3), 0.05, 0.05, 6, k, k)
				g.tube("steel", Vector3(-0.55, 0.12, 0), Vector3(0.55, 0.12, 0), 0.02, 0.02, 5, w, w)
				g.tube("steel", Vector3(-0.58, 1.55, 0), Vector3(0.58, 1.55, 0), 0.025, 0.025, 6, w, w)
				for h in 4:
					var x := -0.4 + h * 0.27
					g.path("steel", [Vector3(x, 1.57, 0), Vector3(x, 1.5, 0.03), Vector3(x, 1.38, 0.0), Vector3(x, 1.34, 0.05), Vector3(x, 1.38, 0.07)],
						[0.007, 0.007, 0.007, 0.007, 0.004], 4, [w, w, w, w, w], false)
			"hand_truck":
				size = Vector3(0.6, 1.3, 0.4)
				for sx: float in [-1.0, 1.0]:
					g.tube("rust_steel", Vector3(sx * 0.22, 0.05, 0.18), Vector3(sx * 0.22, 1.28, -0.1), 0.018, 0.018, 5, w, w)
					g.tube("plastic", Vector3(sx * 0.24, 0.12, 0.05), Vector3(sx * 0.29, 0.12, 0.05), 0.12, 0.12, 8, k, k)
				g.box("rust_steel", Vector3(0, 0.01, 0.12), Vector3(0.45, 0.02, 0.25), w)
				for y: float in [0.4, 0.8, 1.2]:
					var zz: float = 0.18 - (y / 1.23) * 0.28
					g.tube("rust_steel", Vector3(-0.22, y, zz), Vector3(0.22, y, zz), 0.012, 0.012, 4, w, w)
				g.translate(Vector3(0, 0, -0.06))
			_:
				size = Vector3(2.0, 0.9, 0.7)
				g.box("steel", Vector3(0, 0.86, 0), Vector3(2.0, 0.04, 0.7), w)
				for sz: float in [-1.0, 1.0]:
					g.box("steel", Vector3(0, 0.89, sz * 0.34), Vector3(2.0, 0.06, 0.02), w)
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						g.tube("steel", Vector3(sx * 0.9, 0.84, sz * 0.3), Vector3(sx * 0.9, 0.1, sz * 0.3), 0.02, 0.02, 5, w, w)
						g.tube("plastic", Vector3(sx * 0.9 - 0.02, 0.05, sz * 0.3), Vector3(sx * 0.9 + 0.02, 0.05, sz * 0.3), 0.05, 0.05, 6, k, k)
				g.box("steel", Vector3(0, 0.3, 0), Vector3(1.8, 0.02, 0.6), w)
				_pool_into(g, "blood_pool", Vector3(r.randf_range(-0.4, 0.4), 0.88, 0), 0.25, r, Color(0.5, 0.45, 0.45), Color(0.9, 0.6, 0.5))
		return _sized(g, size))


## A steel ladder up +Y from the origin (rails at x +-0.22, rungs every 0.3).
static func ladder(height: float) -> Array:
	return _cached("ladder|%.2f" % height, func() -> Array:
		var g := Geo.new()
		var w := Color.WHITE
		for sx: float in [-1.0, 1.0]:
			g.box("rust_steel", Vector3(sx * 0.22, height * 0.5, 0), Vector3(0.012, height, 0.06), w)
		var n := int(height / 0.3)
		for k in n:
			g.tube("rust_steel", Vector3(-0.22, 0.25 + k * 0.3, 0), Vector3(0.22, 0.25 + k * 0.3, 0), 0.013, 0.013, 4, w, w, false)
		return _commit(g))


static func _chain_into(g: Geo, length: float, top := 0.0) -> float:
	var w := Color(0.85, 0.8, 0.75)
	var pitch := 0.07
	var n := int(length / pitch)
	for i in n:
		var c := Vector3(0, top - i * pitch - 0.045, 0)
		var b := Basis(Vector3.UP, PI * 0.5 * (i % 2))
		var pts := []
		var rr := []
		var cc := []
		for k in 5:
			var a := TAU * k / 4.0
			pts.append(c + b * Vector3(sin(a) * 0.022, cos(a) * 0.045, 0))
			rr.append(0.008)
			cc.append(w)
		g.path("rust_steel", pts, rr, 3, cc, false)
	return top - n * pitch - 0.045


## A hoist chain `length` long down -Y from the origin.
static func chain(length: float) -> Array:
	return _cached("chain|%.2f" % length, func() -> Array:
		var g := Geo.new()
		_chain_into(g, length)
		return _commit(g))


## The same with a heavy grab hook at its end (total `length`).
static func hook_chain(length: float) -> Array:
	return _cached("hookchain|%.2f" % length, func() -> Array:
		var g := Geo.new()
		var y := _chain_into(g, maxf(length - 0.25, 0.1))
		var w := Color.WHITE
		var pts := [Vector3(0, y, 0), Vector3(0, y - 0.1, 0), Vector3(0, y - 0.18, 0), Vector3(0.05, y - 0.25, 0), Vector3(0.11, y - 0.22, 0), Vector3(0.12, y - 0.15, 0), Vector3(0.09, y - 0.12, 0)]
		g.path("rust_steel", pts, [0.02, 0.025, 0.025, 0.022, 0.02, 0.016, 0.01], 6, [w, w, w, w, w, w, w], true)
		return _commit(g))


# =================================================================== room kit

## Room furniture (origin floor centre, fronts +Z; the wall-hung corkboard
## and calendar: back on z = 0, origin at the bottom edge's centre). kinds
## "locker_row" (4 lockers, 1.9 m), "bench_seat", "sink" (basin with a
## cracked mirror above, back on z -0.225), "shower", "toilet" (in its
## cubicle), "desk" (with a desk lamp: the map adds its light), "chair",
## "cabinet", "corkboard", "calendar", "pallet", "crate_stack" (flat top at
## 2.0), "hose_reel", "tub_of_limbs".
static func room_kit(kind: String, seed: int) -> Dictionary:
	return _cached("kit|%s|%d" % [kind, seed], func() -> Dictionary: return _kit(kind, seed))


static func _kit(kind: String, seed: int) -> Dictionary:
	var r := _rng(seed)
	var g := Geo.new()
	var w := Color.WHITE
	var k := Color(0.12, 0.12, 0.12)
	var size := Vector3.ONE
	match kind:
		"locker_row":
			size = Vector3(1.6, 1.9, 0.5)
			var paint := Color(0.45, 0.55, 0.5)
			g.box("galv", Vector3(0, 0.95, -0.24), Vector3(1.6, 1.9, 0.02), paint)
			g.box("galv", Vector3(0, 1.89, 0), Vector3(1.6, 0.02, 0.5), paint)
			g.box("galv", Vector3(0, 0.05, 0), Vector3(1.6, 0.1, 0.5), paint * 0.6)
			for i in 5:
				g.box("galv", Vector3(-0.79 + i * 0.395, 0.95, 0), Vector3(0.02, 1.9, 0.5), paint)
			for i in 4:
				var x0 := -0.8 + i * 0.4
				var ang := 0.0
				if r.randf() < 0.45:
					ang = r.randf_range(0.6, 1.8)
				var hb := Basis(Vector3.UP, ang)
				var o := Vector3(x0 + 0.01, 0.1, 0.25)
				var dc := paint * r.randf_range(0.8, 1.05)
				g.box("galv", o + hb * Vector3(0.19, 0.89, 0.0), Vector3(0.38, 1.78, 0.015), dc, hb)
				for v in 3:
					g.box("plastic", o + hb * Vector3(0.19, 1.55 + v * 0.04, 0.009), Vector3(0.2, 0.012, 0.004), k, hb)
				g.box("steel", o + hb * Vector3(0.33, 0.95, 0.012), Vector3(0.02, 0.1, 0.01), w, hb)
				if ang > 0.0:
					g.box("galv", Vector3(x0 + 0.2, 1.55, 0.0), Vector3(0.36, 0.015, 0.45), paint)       # the shelf inside
					if r.randf() < 0.6:
						# a stained apron hanging inside
						g.flat("cloth", Vector3(x0 + 0.08, 1.45, 0.05), Vector3(x0 + 0.32, 1.45, 0.05), Vector3(x0 + 0.34, 0.6, 0.08), Vector3(x0 + 0.06, 0.6, 0.08), Color(0.85, 0.82, 0.75), true)
						g.flat("gore", Vector3(x0 + 0.1, 1.1, 0.085), Vector3(x0 + 0.27, 1.1, 0.085), Vector3(x0 + 0.3, 0.65, 0.09), Vector3(x0 + 0.1, 0.65, 0.09), Color(0.5, 0.3, 0.25), true)
			for b in 2:
				var bx := r.randf_range(-0.6, 0.6)
				g.box("plastic", Vector3(bx, 0.17, 0.4), Vector3(0.11, 0.34, 0.12), Color(0.85, 0.85, 0.8))      # white wellingtons
				g.box("plastic", Vector3(bx + 0.13, 0.04, 0.45), Vector3(0.11, 0.08, 0.28), Color(0.85, 0.85, 0.8), Basis(Vector3.UP, 0.4))
		"bench_seat":
			size = Vector3(1.6, 0.45, 0.35)
			g.box("wood", Vector3(0, 0.43, 0), Vector3(1.6, 0.04, 0.35), w)
			for sx: float in [-1.0, 1.0]:
				g.box("galv", Vector3(sx * 0.65, 0.2, 0), Vector3(0.04, 0.41, 0.3), Color(0.45, 0.55, 0.5))
		"sink":
			size = Vector3(0.5, 1.8, 0.45)
			var sc := Vector3(0, 0, 0.02)
			g.lathe("enamel", [Vector2(0.0, 0.68), Vector2(0.06, 0.68), Vector2(0.17, 0.7), Vector2(0.23, 0.86), Vector2(0.215, 0.9)], 10, w, sc)
			g.lathe("enamel", [Vector2(0.21, 0.9), Vector2(0.2, 0.87), Vector2(0.15, 0.74), Vector2(0.05, 0.72), Vector2(0.0, 0.72)], 10, Color(0.75, 0.68, 0.58), sc)
			g.tube("enamel", Vector3(0, 0.0, -0.08), Vector3(0, 0.69, -0.08), 0.07, 0.05, 8, w, w)
			g.tube("steel", Vector3(0, 0.95, -0.2), Vector3(0, 0.95, -0.05), 0.012, 0.01, 5, w, w)
			g.box("steel", Vector3(0, 1.45, -0.215), Vector3(0.5, 0.65, 0.01), Color(0.4, 0.42, 0.45))         # the mirror
			for c in 4:
				var a := r.randf() * TAU
				var cc := Vector3(r.randf_range(-0.1, 0.1), 1.45 + r.randf_range(-0.1, 0.1), -0.208)
				g.box("plastic", cc + Vector3(cos(a), sin(a), 0) * 0.1, Vector3(0.22, 0.004, 0.002), Color(0.8, 0.8, 0.8), Basis(Vector3.BACK, a))
			g.box("gore", Vector3(0.08, 0.895, 0.02), Vector3(0.1, 0.004, 0.08), Color(0.6, 0.4, 0.35))
		"shower":
			size = Vector3(1.0, 2.2, 1.0)
			for sx: float in [-1.0, 1.0]:
				g.box("enamel", Vector3(sx * 0.485, 1.0, 0), Vector3(0.03, 2.0, 1.0), Color(0.8, 0.82, 0.78))
			g.box("enamel", Vector3(0, 0.03, 0), Vector3(0.94, 0.06, 0.98), Color(0.7, 0.68, 0.6))
			g.tube("steel", Vector3(0, 1.0, -0.48), Vector3(0, 2.05, -0.48), 0.012, 0.012, 5, w, w)
			g.tube("steel", Vector3(0, 2.05, -0.48), Vector3(0, 2.05, -0.3), 0.012, 0.012, 5, w, w)
			g.lathe("steel", [Vector2(0.0, 1.98), Vector2(0.06, 1.98), Vector2(0.01, 2.05)], 8, w, Vector3(0, 0, -0.3))
			g.tube("steel", Vector3(-0.47, 2.0, 0.48), Vector3(0.47, 2.0, 0.48), 0.01, 0.01, 4, w, w)
			g.flat("cloth", Vector3(0.46, 2.0, 0.47), Vector3(0.2, 2.0, 0.47), Vector3(0.18, 0.4, 0.45), Vector3(0.46, 0.35, 0.47), Color(0.6, 0.65, 0.62), true)
			g.lathe("steel", [Vector2(0.06, 0.065), Vector2(0.0, 0.065)], 6, k)
		"toilet":
			size = Vector3(1.0, 2.0, 1.4)
			g.lathe("enamel", [Vector2(0.12, 0.0), Vector2(0.14, 0.2), Vector2(0.2, 0.38), Vector2(0.18, 0.42), Vector2(0.06, 0.3)], 10, w, Vector3(0, 0, -0.2))
			g.box("enamel", Vector3(0, 0.62, -0.6), Vector3(0.42, 0.38, 0.16), w)
			g.box("plastic", Vector3(0, 0.43, -0.2), Vector3(0.38, 0.03, 0.42), Color(0.15, 0.15, 0.15))
			for sx: float in [-1.0, 1.0]:
				g.box("galv", Vector3(sx * 0.485, 1.0, 0), Vector3(0.03, 1.8, 1.4), Color(0.55, 0.6, 0.58))
			var ang := r.randf_range(0.8, 1.6)
			var hb := Basis(Vector3.UP, -ang)
			g.box("galv", Vector3(-0.46, 1.0, 0.7) + hb * Vector3(0.4, 0, 0), Vector3(0.8, 1.6, 0.03), Color(0.55, 0.6, 0.58), hb)
			g.box("gore", Vector3(0.468, 1.1, 0.2), Vector3(0.004, 0.25, 0.18), Color(0.5, 0.3, 0.25))           # a bloody smear
		"desk":
			size = Vector3(1.5, 0.76, 0.75)
			g.box("darkwood", Vector3(0, 0.74, 0), Vector3(1.5, 0.04, 0.75), w)
			g.box("darkwood", Vector3(0.5, 0.36, 0), Vector3(0.45, 0.72, 0.7), Color(0.8, 0.8, 0.8))
			for d in 3:
				g.box("darkwood", Vector3(0.5, 0.15 + d * 0.22, 0.355), Vector3(0.42, 0.18, 0.02), w)
				g.box("steel", Vector3(0.5, 0.2 + d * 0.22, 0.37), Vector3(0.1, 0.015, 0.015), w)
			g.box("darkwood", Vector3(-0.7, 0.36, 0), Vector3(0.04, 0.72, 0.7), w)
			g.box("darkwood", Vector3(0, 0.4, -0.35), Vector3(1.4, 0.6, 0.02), w)
			for p in 6:
				var pb := Basis(Vector3.UP, r.randf_range(-0.6, 0.6))
				g.box("paper", Vector3(r.randf_range(-0.6, 0.3), 0.762 + p * 0.002, r.randf_range(-0.2, 0.2)), Vector3(0.21, 0.002, 0.3), Color(0.9, 0.88, 0.8) * r.randf_range(0.8, 1.0), pb)
			# a desk lamp (the map lights it): base, arm, shade
			g.lathe("steel", [Vector2(0.08, 0.76), Vector2(0.07, 0.79), Vector2(0.0, 0.79)], 8, Color(0.3, 0.32, 0.3), Vector3(0.55, 0, -0.2))
			g.tube("steel", Vector3(0.55, 0.79, -0.2), Vector3(0.5, 1.05, -0.15), 0.01, 0.01, 4, w, w)
			g.tube("steel", Vector3(0.5, 1.05, -0.15), Vector3(0.38, 1.02, -0.05), 0.01, 0.01, 4, w, w)
			g.tube("enamel", Vector3(0.38, 1.04, -0.05), Vector3(0.33, 0.95, -0.02), 0.03, 0.07, 8, Color(0.3, 0.4, 0.35), Color(0.3, 0.4, 0.35))
		"chair":
			size = Vector3(0.5, 0.9, 0.5)
			g.box("cloth", Vector3(0, 0.46, 0), Vector3(0.46, 0.06, 0.44), Color(0.35, 0.3, 0.28))
			g.box("cloth", Vector3(0, 0.72, -0.21), Vector3(0.42, 0.36, 0.05), Color(0.35, 0.3, 0.28), Basis(Vector3.RIGHT, -0.1))
			g.tube("steel", Vector3(0, 0.43, 0), Vector3(0, 0.08, 0), 0.025, 0.025, 6, w, w)
			for l in 5:
				var a := TAU * l / 5.0
				g.tube("steel", Vector3(0, 0.08, 0), Vector3(cos(a) * 0.22, 0.05, sin(a) * 0.22), 0.015, 0.015, 4, w, w)
				g.tube("plastic", Vector3(cos(a) * 0.22, 0.025, sin(a) * 0.22 - 0.02), Vector3(cos(a) * 0.22, 0.025, sin(a) * 0.22 + 0.02), 0.025, 0.025, 6, k, k)
			g.tube("steel", Vector3(0, 0.49, -0.2), Vector3(0, 0.6, -0.22), 0.015, 0.015, 4, w, w)
		"cabinet":
			size = Vector3(0.5, 1.3, 0.6)
			var c := Color(0.55, 0.58, 0.55)
			g.box("galv", Vector3(0, 0.65, -0.01), Vector3(0.5, 1.3, 0.58), c)
			var open_d := r.randi_range(0, 3)
			for d in 4:
				var y := 0.18 + d * 0.31
				var dz := 0.3 if d != open_d else 0.6
				g.box("galv", Vector3(0, y, dz - 0.01), Vector3(0.46, 0.28, 0.02), c * 1.05)
				g.box("steel", Vector3(0, y + 0.07, dz + 0.01), Vector3(0.12, 0.02, 0.02), w)
				g.box("paper", Vector3(0, y + 0.08, dz + 0.002), Vector3(0.08, 0.04, 0.003), Color(0.9, 0.9, 0.85))
				if d == open_d:
					g.box("galv", Vector3(0, y - 0.1, 0.45), Vector3(0.44, 0.02, 0.3), c)
					for f in 8:
						g.box("paper", Vector3(0, y + 0.02, 0.33 + f * 0.03), Vector3(0.4, 0.22, 0.005), Color(0.85, 0.8, 0.6) * r.randf_range(0.8, 1.0))
		"corkboard":
			size = Vector3(1.2, 0.9, 0.03)
			g.box("darkwood", Vector3(0, 0.45, 0.012), Vector3(1.2, 0.9, 0.024), w)
			g.box("cork", Vector3(0, 0.45, 0.022), Vector3(1.12, 0.82, 0.01), w)
			for p in 9:
				var pc := Vector3(r.randf_range(-0.42, 0.42), r.randf_range(0.2, 0.7), 0.029)
				var pb := Basis(Vector3.BACK, r.randf_range(-0.15, 0.15))
				g.box("paper", pc, Vector3(r.randf_range(0.15, 0.22), r.randf_range(0.2, 0.28), 0.002), Color(0.9, 0.88, 0.8) * r.randf_range(0.75, 1.0), pb)
				for ln in 5:
					var lc := pc + pb * Vector3(0, 0.08 - ln * 0.035, 0.0012)
					var lx := pb * Vector3(0.055, 0, 0)
					var ly := pb * Vector3(0, 0.003, 0)
					g.flat("plastic", lc - lx - ly, lc + lx - ly, lc + lx + ly, lc - lx + ly, Color(0.3, 0.3, 0.32))
				g.box("plastic", pc + pb * Vector3(0, 0.11, 0.004), Vector3(0.012, 0.012, 0.008), Color(0.7, 0.15, 0.1))
		"calendar":
			size = Vector3(0.4, 0.6, 0.01)
			g.box("paper", Vector3(0, 0.3, 0.003), Vector3(0.4, 0.6, 0.004), Color(0.9, 0.88, 0.8))
			g.box("paper", Vector3(0, 0.48, 0.006), Vector3(0.36, 0.2, 0.002), Color(0.55, 0.6, 0.55))   # a plain picture panel
			var gc := Color(0.35, 0.35, 0.35)
			for row in 6:
				var y := 0.33 - row * 0.045
				g.flat("plastic", Vector3(-0.17, y - 0.0015, 0.0055), Vector3(0.17, y - 0.0015, 0.0055), Vector3(0.17, y + 0.0015, 0.0055), Vector3(-0.17, y + 0.0015, 0.0055), gc)
			for col in 8:
				var x := -0.17 + col * 0.0485
				g.flat("plastic", Vector3(x - 0.0015, 0.1075, 0.0055), Vector3(x + 0.0015, 0.1075, 0.0055), Vector3(x + 0.0015, 0.3325, 0.0055), Vector3(x - 0.0015, 0.3325, 0.0055), gc)
			for x in 9:
				# days crossed off
				var dc := Vector3(-0.15 + x * 0.04, 0.12 + (x % 3) * 0.045, 0.006)
				g.flat("plastic", dc + Vector3(-0.015, -0.015, 0), dc + Vector3(-0.011, -0.019, 0), dc + Vector3(0.015, 0.015, 0), dc + Vector3(0.011, 0.019, 0), Color(0.6, 0.12, 0.1))
		"pallet":
			size = Vector3(1.2, 0.14, 1.0)
			for i in 3:
				g.box("wood", Vector3(0, 0.05, -0.45 + i * 0.45), Vector3(1.2, 0.1, 0.1), Color(0.75, 0.7, 0.6))
			for i in 7:
				g.box("wood", Vector3(-0.54 + i * 0.18, 0.12, 0), Vector3(0.12, 0.022, 1.0), Color(0.85, 0.8, 0.7) * r.randf_range(0.8, 1.0))
		"crate_stack":
			size = Vector3(1.4, 2.0, 1.2)
			for lvl in 2:
				var b := Basis(Vector3.UP, r.randf_range(-0.03, 0.03))
				var c := Vector3(r.randf_range(-0.01, 0.01), 0.5 + lvl, r.randf_range(-0.01, 0.01))
				g.box("wood", c, Vector3(1.36, 1.0, 1.16), Color(0.8, 0.72, 0.6) * r.randf_range(0.85, 1.0), b)
				for sx: float in [-1.0, 1.0]:
					g.box("wood", c + b * Vector3(sx * 0.6, 0, 0.585), Vector3(0.1, 0.98, 0.02), Color(0.65, 0.58, 0.48), b)
					g.box("wood", c + b * Vector3(0, sx * 0.4, 0.585), Vector3(1.3, 0.1, 0.02), Color(0.65, 0.58, 0.48), b)
				g.box("paper", c + b * Vector3(-0.2, 0.1, 0.597), Vector3(0.3, 0.2, 0.003), Color(0.9, 0.85, 0.7), b)
			g.box("gore", Vector3(0.3, 0.15, 0.59), Vector3(0.25, 0.3, 0.004), Color(0.5, 0.3, 0.25))
		"hose_reel":
			size = Vector3(0.7, 0.8, 0.4)
			for sx: float in [-1.0, 1.0]:
				g.box("galv", Vector3(sx * 0.3, 0.4, 0), Vector3(0.03, 0.8, 0.3), Color(0.6, 0.25, 0.2))
			g.tube("galv", Vector3(-0.3, 0.45, 0), Vector3(0.3, 0.45, 0), 0.04, 0.04, 6, w, w)
			for sx: float in [-1.0, 1.0]:
				g.set_xf(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * 0.27, 0.45, 0)))
				g.lathe("galv", [Vector2(0.0, -0.01), Vector2(0.28, -0.01), Vector2(0.28, 0.01), Vector2(0.0, 0.01)], 12, Color(0.6, 0.25, 0.2))
				g.set_xf(Transform3D())
			var pts := []
			var rr := []
			var cc := []
			for s in 37:
				var a := TAU * s / 12.0
				pts.append(Vector3(-0.22 + s * 0.012, 0.45 + cos(a) * (0.12 + s * 0.002), sin(a) * (0.12 + s * 0.002)))
				rr.append(0.02)
				cc.append(Color(0.2, 0.2, 0.22))
			g.path("plastic", pts, rr, 4, cc, false)
			var hc := Color(0.2, 0.2, 0.22)
			g.path("plastic", [Vector3(0.22, 0.45, 0.2), Vector3(0.25, 0.1, 0.3), Vector3(0.15, 0.02, 0.4), Vector3(-0.2, 0.02, 0.45)], [0.02, 0.02, 0.02, 0.02], 4, [hc, hc, hc, hc], true)
		"tub_of_limbs":
			size = Vector3(0.8, 0.5, 0.6)
			var c := Color(0.35, 0.48, 0.62)
			for sx: float in [-1.0, 1.0]:
				g.box("plastic", Vector3(sx * 0.39, 0.25, 0), Vector3(0.02, 0.5, 0.6), c)
			for sz: float in [-1.0, 1.0]:
				g.box("plastic", Vector3(0, 0.25, sz * 0.29), Vector3(0.76, 0.5, 0.02), c)
			g.box("plastic", Vector3(0, 0.01, 0), Vector3(0.76, 0.02, 0.56), c)
			g.box("blood_pool", Vector3(0, 0.3, 0), Vector3(0.76, 0.01, 0.56), Color(0.6, 0.5, 0.5))
			var parts: Array = severed_limb("trotter", seed)
			var keys := []
			for p in parts:
				keys.append(_key_of(p["mat"]))
			for t in 9:
				var xf := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.5, 0.5)),
					Vector3(r.randf_range(-0.27, 0.27), 0.29 + r.randf_range(0.0, 0.1), r.randf_range(-0.19, 0.19)))
				g.add_parts(parts, xf, keys)
		_:
			g.box("galv", Vector3(0, 0.5, 0), Vector3.ONE, w)
	return _sized(g, size)


static func _key_of(m: Material) -> String:
	for k in _mats:
		if _mats[k] == m:
			return k
	return "plastic"


# =================================================================== the corpse pile

## The pile's top surface height at (x, z): floor_y + 1.8..2.6, heaped up to
## floor_y + 3.0 toward area.position + (0, 6) (under the carcass chute).
## Smooth and deterministic.
static func pile_surface_y(x: float, z: float, area: Rect2, seed: int, floor_y: float) -> float:
	var r := _rng(seed)
	var s := 0.0
	var norm := 0.0
	for k in 6:
		var a := r.randf() * TAU
		var wl := r.randf_range(5.0, 14.0)
		var ph := r.randf() * TAU
		var amp := r.randf_range(0.6, 1.0)
		s += amp * sin((x * cos(a) + z * sin(a)) * TAU / wl + ph)
		norm += amp
	var base := clampf(2.2 + 0.64 * s / norm, 1.8, 2.6)
	var c := area.position + Vector2(0, 6)
	var d2 := (Vector2(x, z) - c).length_squared()
	var heap := 0.9 * exp(-d2 / 64.0)
	return floor_y + minf(base + heap, 3.0)


## The fused mass under the pile's carcasses: a 1 m heightfield 0.3 m under
## pile_surface_y (+-0.12 lumps), in world coordinates (place it with an
## identity transform), so no gap shows the floor.
static func pile_mound(area: Rect2, seed: int, floor_y: float) -> Dictionary:
	return _cached("mound|%s|%d|%.2f" % [area, seed, floor_y], func() -> Dictionary:
		var g := Geo.new()
		var nx := int(ceil(area.size.x)) + 1
		var nz := int(ceil(area.size.y)) + 1
		var P := []
		var C := []
		for j in nz:
			var rowp := []
			var rowc := []
			for i in nx:
				var x := area.position.x + area.size.x * i / (nx - 1)
				var z := area.position.y + area.size.y * j / (nz - 1)
				var y := pile_surface_y(x, z, area, seed, floor_y) - 0.3 + (_vn(Vector3(x * 1.7, 0, z * 1.7), seed) - 0.5) * 0.25
				rowp.append(Vector3(x, y, z))
				var v := _vn(Vector3(x * 0.6, 3.0, z * 0.6), seed + 1)
				var mc := Color(1.0, 1.02, 0.94) * (0.42 + 0.28 * v)     # (neutral, dark: the gaps between the carcasses read as shadow)
				mc.a = 1.0
				rowc.append(mc)
			P.append(rowp)
			C.append(rowc)
		for j in nz - 1:
			for i in nx - 1:
				var p00: Vector3 = P[j][i]
				var p10: Vector3 = P[j][i + 1]
				var p11: Vector3 = P[j + 1][i + 1]
				var p01: Vector3 = P[j + 1][i]
				var n := (p11 - p00).cross(p10 - p01).normalized()
				if n.y < 0.0:
					n = -n
				g.quad("pile", [p00, p10, p11, p01], [n, n, n, n], [C[j][i], C[j][i + 1], C[j + 1][i + 1], C[j + 1][i]])
		return _commit(g)[0])


## The corpse pile: `count` low carcasses (variants 0..2) heaped over `area`,
## random yaw and roll, layered so the top follows pile_surface_y. PILE_CELLS x
## PILE_CELLS chunks, two MultiMeshes per (chunk, variant, part): the near one
## (carcass_low) drawn to PILE_LOD_M from the camera, the far one (lod 1, under half
## the triangles) from there to 60 m; no shadows; custom AABBs; never batched.
## Adds them to parent, returns them.
const PILE_CELLS := 3
const PILE_LOD_M := 15.0
## The pig pile: PIG_PILE_CELLS x PIG_PILE_CELLS chunks, three MultiMeshes per (chunk, pose):
## near (the lying pose's mid mesh, ~500 tris: only seen from inside the pit), mid (~230,
## the walkways' view straight down) and far (~80), by the chunk's distance (PIG_PILE_LODS).
const PIG_PILE_CELLS := 4
const PIG_PILE_LODS := [[0.0, 8.0], [8.0, 14.0], [14.0, 60.0]]
## THE PIT IS ROTTING ONLY: every carcass is rolled from PigCarcass's "pit" profile (rot >=
## ROT_ROTTING: bloated, discoloured, decaying or skeletal; no frost, no scald) and draws its
## colour, wounds and missing parts from its own registry row (INSTANCE_CUSTOM). The first
## node carries meta "pig_states" (all of them) for the verifiers.
static func pile(parent: Node3D, area: Rect2, count: int, seed: int, floor_y: float) -> Array:
	if PC.meshes() == null:
		return _pile_old(parent, area, count, seed, floor_y)
	var r := _rng(seed)
	var poses := ["pile_side", "pile_back", "pile_belly"]
	var tops := {}
	for p in poses:
		tops[p] = PC.mesh(p + "_0").get_aabb()
	var buckets := {}       # "cx|cz|pose" -> [[xf, row], ...]
	var cols_n := int(ceil(sqrt(count * area.size.x / area.size.y)))
	var rows_n := int(ceil(float(count) / cols_n))
	var cw := area.size.x / cols_n
	var ch := area.size.y / rows_n
	var states: Array = []
	for i in count:
		var gi := i % cols_n
		var gj := i / cols_n
		var x := clampf(area.position.x + (gi + r.randf_range(-0.4, 1.4)) * cw, area.position.x + 0.3, area.end.x - 0.3)
		var z := clampf(area.position.y + (gj + r.randf_range(-0.4, 1.4)) * ch, area.position.y + 0.3, area.end.y - 0.3)
		var st := PC.pile_state(seed, i)
		var pose: String = st["pose"]
		# (only a little tumbled: a carcass on its side, back or belly still shows its outline)
		var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, r.randf_range(-0.2, 0.2))
		b = b.scaled(Vector3.ONE * float(st["size"]) * r.randf_range(0.92, 1.04))
		var bb: AABB = Transform3D(b, Vector3.ZERO) * (tops[pose] as AABB)
		var s := pile_surface_y(x, z, area, seed, floor_y)
		# most lie on top with head, legs and ears out (the pile has to read as pigs from the
		# walkway), the rest sunk part way in among them
		var depth := pow(r.randf(), 2.2) * 0.42
		var y := minf(s - depth - bb.end.y * 0.3, s + 0.3 - bb.end.y * 0.75)
		var xf := Transform3D(b, Vector3(x, y, z))
		var row := PC.pile_register(st, xf)
		states.append(st)
		var cx := clampi(int((x - area.position.x) / (area.size.x / PIG_PILE_CELLS)), 0, PIG_PILE_CELLS - 1)
		var cz := clampi(int((z - area.position.y) / (area.size.y / PIG_PILE_CELLS)), 0, PIG_PILE_CELLS - 1)
		var key := "%d|%d|%s" % [cx, cz, pose]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append([xf, row])
	var out := []
	var keys := buckets.keys()
	keys.sort()
	for key in keys:
		var items: Array = buckets[key]
		var bits: PackedStringArray = (key as String).split("|")
		var cx := int(bits[0])
		var cz := int(bits[1])
		var pose := bits[2]
		var aabb := AABB(Vector3(area.position.x + cx * area.size.x / PIG_PILE_CELLS - 1.0, floor_y, area.position.y + cz * area.size.y / PIG_PILE_CELLS - 1.0),
			Vector3(area.size.x / PIG_PILE_CELLS + 2.0, 4.2, area.size.y / PIG_PILE_CELLS + 2.0))
		for lod in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = PC.mesh("%s_%d" % [pose, lod])
			mm.instance_count = items.size()
			for i in items.size():
				var row: int = items[i][1]
				mm.set_instance_transform(i, items[i][0])
				# (the row split in two, each exact even at half precision)
				mm.set_instance_custom_data(i, Color(0.0, 0.0, float(row / 64), float(row % 64)))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Pile_%d_%d_%s_%s" % [cx, cz, pose, ["near", "mid", "far"][lod]]
			mmi.multimesh = mm
			mmi.material_override = PC.material("pile", lod)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.extra_cull_margin = 0.15
			var rg: Array = PIG_PILE_LODS[lod]
			mmi.visibility_range_begin = rg[0]
			mmi.visibility_range_end = rg[1]
			if lod > 0:
				mmi.visibility_range_begin_margin = 1.0
			if lod < 2:
				mmi.visibility_range_end_margin = 1.0
			mmi.custom_aabb = aabb
			mmi.set_meta("nobatch", true)
			parent.add_child(mmi)
			out.append(mmi)
	if not out.is_empty():
		(out[0] as Node).set_meta("pig_states", states)
	return out


## The old pile (instance-coloured low carcasses), only if the pig meshes are missing.
static func _pile_old(parent: Node3D, area: Rect2, count: int, seed: int, floor_y: float) -> Array:
	var r := _rng(seed)
	var variants := []
	var fars := []
	var tops := []
	for v in 3:
		var parts: Array = carcass_low(v, seed + v * 31)
		variants.append(parts)
		fars.append(carcass_low(v, seed + v * 31, 1))
		var bb := AABB()
		for i in parts.size():
			var mb: AABB = (parts[i]["xf"] as Transform3D) * (parts[i]["mesh"] as Mesh).get_aabb()
			bb = mb if i == 0 else bb.merge(mb)
		tops.append(bb)
	var buckets := {}       # "cx|cz|v" -> [[xf, col], ...]
	var cols_n := int(ceil(sqrt(count * area.size.x / area.size.y)))
	var rows_n := int(ceil(float(count) / cols_n))
	var cw := area.size.x / cols_n
	var ch := area.size.y / rows_n
	var palette := [Color(0.62, 0.66, 0.5), Color(0.82, 0.92, 0.72), Color(0.75, 0.78, 0.7), Color(0.58, 0.45, 0.55), Color(0.42, 0.34, 0.36), Color(0.5, 0.42, 0.34)]     # rotting only
	for i in count:
		var gi := i % cols_n
		var gj := i / cols_n
		var x := clampf(area.position.x + (gi + r.randf_range(-0.4, 1.4)) * cw, area.position.x + 0.3, area.end.x - 0.3)
		var z := clampf(area.position.y + (gj + r.randf_range(-0.4, 1.4)) * ch, area.position.y + 0.3, area.end.y - 0.3)
		var v := r.randi_range(0, 2)
		var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.45, 0.45)) * Basis(Vector3.RIGHT, r.randf_range(-0.35, 0.35))
		b = b.scaled(Vector3.ONE * r.randf_range(0.85, 1.1))
		var bb: AABB = Transform3D(b, Vector3.ZERO) * (tops[v] as AABB)
		var s := pile_surface_y(x, z, area, seed, floor_y)
		var depth := pow(r.randf(), 1.7) * 0.7
		var y := minf(s - depth - bb.end.y * 0.6, s + 0.28 - bb.end.y)
		var col: Color = palette[r.randi_range(0, palette.size() - 1)] * r.randf_range(0.8, 1.05)
		col.a = 1.0
		var cx := clampi(int((x - area.position.x) / (area.size.x / PILE_CELLS)), 0, PILE_CELLS - 1)
		var cz := clampi(int((z - area.position.y) / (area.size.y / PILE_CELLS)), 0, PILE_CELLS - 1)
		var key := "%d|%d|%d" % [cx, cz, v]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append([Transform3D(b, Vector3(x, y, z)), col])
	var out := []
	var keys := buckets.keys()
	keys.sort()
	for key in keys:
		var items: Array = buckets[key]
		var bits: PackedStringArray = (key as String).split("|")
		var cx := int(bits[0])
		var cz := int(bits[1])
		var v := int(bits[2])
		var aabb := AABB(Vector3(area.position.x + cx * area.size.x / PILE_CELLS - 1.0, floor_y, area.position.y + cz * area.size.y / PILE_CELLS - 1.0),
			Vector3(area.size.x / PILE_CELLS + 2.0, 4.2, area.size.y / PILE_CELLS + 2.0))
		for lod in 2:
			for p in (variants[v] if lod == 0 else fars[v]):
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = p["mesh"]
				mm.instance_count = items.size()
				for i in items.size():
					mm.set_instance_transform(i, (items[i][0] as Transform3D) * (p["xf"] as Transform3D))
					mm.set_instance_color(i, (items[i][1] as Color).srgb_to_linear())
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "Pile_%d_%d_%d_%s" % [cx, cz, v, "near" if lod == 0 else "far"]
				mmi.multimesh = mm
				mmi.material_override = p["mat"]
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if lod == 0:
					mmi.visibility_range_end = PILE_LOD_M
					mmi.visibility_range_end_margin = 1.0
				else:
					mmi.visibility_range_begin = PILE_LOD_M
					mmi.visibility_range_begin_margin = 1.0
					mmi.visibility_range_end = 60.0
				mmi.custom_aabb = aabb
				mmi.set_meta("nobatch", true)
				parent.add_child(mmi)
				out.append(mmi)
	return out
