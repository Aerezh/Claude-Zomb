extends RefCounted
## Barbed wire and rusty iron for the zombies, built as meshes in a body part's
## own space (metres at scale 1): wire wound snug round a limb, the torso, the
## neck or the skull; rebar, nails, bolts and shards driven into them.


## Triangles into plain arrays (one mesh, faster to build than SurfaceTool).
class Builder:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()

	func vert(p: Vector3, nn: Vector3) -> int:
		v.append(p)
		n.append(nn)
		return v.size() - 1

	## A triangle of shared vertices, wound to face `out` (Godot: clockwise from the front).
	func tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (v[c] - v[a]).cross(v[b] - v[a]).dot(out) < 0.0:
			var t := b
			b = c
			c = t
		idx.append(a)
		idx.append(b)
		idx.append(c)

	func quad(a: int, b: int, c: int, d: int, out: Vector3) -> void:
		tri(a, b, c, out)
		tri(a, c, d, out)

	## A flat-shaded triangle of its own (small facets: barbs, shards, nail heads).
	func facet(a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
		var fn := (c - a).cross(b - a)
		if fn.dot(out) < 0.0:
			var t := b
			b = c
			c = t
			fn = -fn
		fn = fn.normalized()
		var i := v.size()
		v.append(a)
		v.append(b)
		v.append(c)
		n.append(fn)
		n.append(fn)
		n.append(fn)
		idx.append(i)
		idx.append(i + 1)
		idx.append(i + 2)

	func commit() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _frame(t: Vector3) -> Array:
	var u := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	return [u, t.cross(u).normalized()]


## The path every `step` metres along it.
static func _resample(path: PackedVector3Array, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if path.size() < 2:
		return path
	out.append(path[0])
	var carry := 0.0
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var L := a.distance_to(b)
		var s := step - carry
		while s <= L:
			out.append(a.lerp(b, s / L))
			s += step
		carry = L - (s - step)
	if out[out.size() - 1].distance_to(path[path.size() - 1]) > step * 0.3:
		out.append(path[path.size() - 1])
	return out


# ------------------------------------------------------------------ barbed wire

## Barbed wire along a path, made the way it is: two strands twisted round each
## other, and every 10-12 cm a barb, a short length of wire coiled round them
## with its four sharp points sticking out. Strand radius `sr` (a little heavier
## than the real 1.25 mm, so it still reads at a few metres through the dither).
static func barbed_wire(path: PackedVector3Array, seed_v: int, sr: float = 0.0022) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pts := _resample(path, 0.013)
	var m := pts.size()
	var b := Builder.new()
	if m < 3:
		return b.commit()
	# tangents, and frames carried along the path (no sudden flips)
	var T := PackedVector3Array()
	T.resize(m)
	for i in m:
		T[i] = (pts[mini(i + 1, m - 1)] - pts[maxi(i - 1, 0)]).normalized()
	var N := PackedVector3Array()
	var B := PackedVector3Array()
	N.resize(m)
	B.resize(m)
	var n0: Vector3 = _frame(T[0])[0]
	for i in m:
		n0 = (n0 - T[i] * n0.dot(T[i])).normalized()
		N[i] = n0
		B[i] = T[i].cross(n0)
	var arcs := PackedFloat32Array()
	arcs.resize(m)
	for i in range(1, m):
		arcs[i] = arcs[i - 1] + pts[i].distance_to(pts[i - 1])
	# the two strands: each a three-sided tube (at a couple of millimetres, three sides
	# look as round as more) winding round the other, a twist every 3 cm
	var tw := sr * 1.05
	var pitch := 0.03
	for k in 2:
		var prev := PackedInt32Array()
		var flip := 0
		for i in m:
			var ph := arcs[i] / pitch * TAU + k * PI
			var c := pts[i] + (N[i] * cos(ph) + B[i] * sin(ph)) * tw
			var ring := PackedInt32Array()
			for q in 3:
				var a := ph + TAU * q / 3.0
				var d := N[i] * cos(a) + B[i] * sin(a)
				ring.append(b.vert(c + d * sr, d))
			if i > 0:
				for q in 3:
					var q2 := (q + 1) % 3
					var ia := prev[q]
					var ib := prev[q2]
					var ic := ring[q2]
					var id := ring[q]
					if flip == 0:
						# (the winding is the same all along a strand: settle it once)
						flip = 1 if (b.v[ic] - b.v[ia]).cross(b.v[ib] - b.v[ia]).dot(b.n[ia] + b.n[ib]) >= 0.0 else -1
					if flip > 0:
						b.idx.append(ia)
						b.idx.append(ib)
						b.idx.append(ic)
						b.idx.append(ia)
						b.idx.append(ic)
						b.idx.append(id)
					else:
						b.idx.append(ia)
						b.idx.append(ic)
						b.idx.append(ib)
						b.idx.append(ia)
						b.idx.append(id)
						b.idx.append(ic)
			prev = ring
	# the barbs
	var next := rng.randf_range(0.03, 0.08)
	for i in m:
		if arcs[i] < next or i == 0 or i == m - 1:
			continue
		next = arcs[i] + rng.randf_range(0.095, 0.125)
		var c := pts[i]
		var rot := rng.randf() * TAU
		for j in 4:
			var a := rot + j * PI * 0.5 + rng.randf_range(-0.25, 0.25)
			var lean := 0.3 * (1.0 if j % 2 == 0 else -1.0)
			var d := ((N[i] * cos(a) + B[i] * sin(a)) * cos(lean) + T[i] * sin(lean)).normalized()
			_cone(b, c + d * sr * 1.5, c + d * rng.randf_range(0.014, 0.019), sr * 0.75)
		# the barb's own wire coiled round the strands: a short collar
		_collar(b, c, T[i], N[i], B[i], sr * 2.4, 0.0035)
	return b.commit()


## A three-sided point from base to tip.
static func _cone(b: Builder, base: Vector3, tip: Vector3, r: float) -> void:
	var t := (tip - base).normalized()
	var f := _frame(t)
	var p: Array = []
	for q in 3:
		var a := TAU * q / 3.0
		p.append(base + ((f[0] as Vector3) * cos(a) + (f[1] as Vector3) * sin(a)) * r)
	for q in 3:
		var p0: Vector3 = p[q]
		var p1: Vector3 = p[(q + 1) % 3]
		b.facet(p0, p1, tip, (p0 + p1) * 0.5 - base)


## A short band round the wire (a barb's coils).
static func _collar(b: Builder, c: Vector3, t: Vector3, n: Vector3, bn: Vector3, r: float, half: float) -> void:
	var ra: Array = []
	var rb: Array = []
	for q in 5:
		var a := TAU * q / 5.0
		var d := n * cos(a) + bn * sin(a)
		ra.append(c - t * half + d * r)
		rb.append(c + t * half + d * r)
	for q in 5:
		var q2 := (q + 1) % 5
		var out: Vector3 = (ra[q] + ra[q2]) * 0.5 - c
		b.facet(ra[q], ra[q2], rb[q2], out)
		b.facet(ra[q], rb[q2], rb[q], out)


# ------------------------------------------------------------------ iron

## A tapered rod from a to tip (`ribs`: the raised ribs of rebar), pointed or blunt.
static func rod(b: Builder, a: Vector3, tip: Vector3, ra: float, rb: float, sides: int = 6, ribs: bool = false) -> void:
	var t := (tip - a).normalized()
	var f := _frame(t)
	var L := a.distance_to(tip)
	var segs := maxi(1, int(L / 0.008)) if ribs else 1
	var prev: Array = []
	for s in segs + 1:
		var u := float(s) / segs
		var r := lerpf(ra, rb, u) * (1.18 if ribs and s % 2 == 1 else 1.0)
		var c := a.lerp(tip, u)
		var ring: Array = []
		for q in sides:
			var ang := TAU * q / sides
			ring.append(c + ((f[0] as Vector3) * cos(ang) + (f[1] as Vector3) * sin(ang)) * r)
		if s > 0:
			for q in sides:
				var q2 := (q + 1) % sides
				var out: Vector3 = (ring[q] + ring[q2]) * 0.5 - c
				b.facet(prev[q], prev[q2], ring[q2], out)
				b.facet(prev[q], ring[q2], ring[q], out)
		prev = ring
	# the end: a point, or a cut face
	for q in sides:
		var q2 := (q + 1) % sides
		if rb < 0.0015:
			b.facet(prev[q], prev[q2], tip + t * 0.004, t)
		else:
			b.facet(tip, prev[q], prev[q2], t)


## A nail driven in: the shaft from `a` (buried) out to its flat head.
static func nail(b: Builder, a: Vector3, top: Vector3, r: float, head_r: float) -> void:
	rod(b, a, top, r, r * 0.9, 5)
	var t := (top - a).normalized()
	rod(b, top - t * 0.0005, top + t * 0.0028, head_r, head_r * 0.92, 8)


## A bolt: a threaded shaft and a hex head.
static func bolt(b: Builder, a: Vector3, top: Vector3, r: float) -> void:
	rod(b, a, top, r, r, 6, true)
	var t := (top - a).normalized()
	rod(b, top, top + t * 0.006, r * 2.3, r * 2.3, 6)


## A jagged flat shard of metal sticking out of the body.
static func shard(b: Builder, a: Vector3, dir: Vector3, length: float, width: float, rng: RandomNumberGenerator) -> void:
	var f := _frame(dir)
	var ang := rng.randf() * TAU
	var side := ((f[0] as Vector3) * cos(ang) + (f[1] as Vector3) * sin(ang)).normalized()
	var thick := dir.cross(side).normalized() * 0.0022
	# the outline: a broad base narrowing to a broken point, notched up both edges
	var k := 4
	var left: Array = []
	var right: Array = []
	for i in k:
		var u := float(i) / k
		left.append(a + dir * length * u * rng.randf_range(0.92, 1.08) - side * width * 0.5 * (1.0 - u) * rng.randf_range(0.7, 1.15))
		right.append(a + dir * length * u * rng.randf_range(0.92, 1.08) + side * width * 0.5 * (1.0 - u) * rng.randf_range(0.7, 1.15))
	var tipp := a + dir * length + side * width * rng.randf_range(-0.15, 0.15)
	right.reverse()
	var poly: Array = left + [tipp] + right
	var cen := Vector3.ZERO
	for p in poly:
		cen += p
	cen /= poly.size()
	for i in poly.size():
		var p0: Vector3 = poly[i]
		var p1: Vector3 = poly[(i + 1) % poly.size()]
		b.facet(cen + thick, p0 + thick, p1 + thick, thick)
		b.facet(cen - thick, p0 - thick, p1 - thick, -thick)
		var out := (p0 + p1) * 0.5 - cen
		b.facet(p0 + thick, p1 + thick, p1 - thick, out)
		b.facet(p0 + thick, p1 - thick, p0 - thick, out)


# ------------------------------------------------------------------ gore

## A torn wound: a flattened, lumpy blob lying on the surface at c (facing out along
## nrm); or, with `along` and `length`, a run of blood trickling away from it.
static func blob(b: Builder, c: Vector3, nrm: Vector3, r: float, rng: RandomNumberGenerator, along: Vector3 = Vector3.ZERO, length: float = 0.0) -> void:
	var z := nrm.normalized()
	var x: Vector3
	var y: Vector3
	var rx := r
	var ry := r
	if length > 0.0:
		y = (along - z * along.dot(z)).normalized()
		x = y.cross(z).normalized()
		rx = r * 0.5
		ry = length * 0.5
		c += y * ry
	else:
		var f := _frame(z)
		x = f[0]
		y = f[1]
	# an eight-point ring round it, puckered unevenly, and a low dome over it
	var ring: Array = []
	for q in 8:
		var a := TAU * q / 8.0
		var k := rng.randf_range(0.8, 1.15)
		ring.append(c + (x * cos(a) * rx + y * sin(a) * ry) * k - z * 0.0008)
	var top := c + z * r * 0.32
	for q in 8:
		var p0: Vector3 = ring[q]
		var p1: Vector3 = ring[(q + 1) % 8]
		b.facet(p0, p1, top, z * 2.0 + (p0 + p1) * 0.5 - c)


## A soft, flattened strand of flesh along a path (a hanging tongue, a strip of torn
## skin): an elliptical section `w` wide by `th` thick, the flat side across `side`,
## tapering to `tip_k` of its width at the end.
static func strand(b: Builder, path: PackedVector3Array, w: float, th: float, side: Vector3, tip_k: float = 0.35) -> void:
	var m := path.size()
	if m < 2:
		return
	var prev: Array = []
	for i in m:
		var t := (path[mini(i + 1, m - 1)] - path[maxi(i - 1, 0)]).normalized()
		var x := (side - t * side.dot(t)).normalized()
		var y := t.cross(x).normalized()
		var k := lerpf(1.0, tip_k, float(i) / (m - 1))
		var ring: Array = []
		for q in 6:
			var a := TAU * q / 6.0
			ring.append(path[i] + x * cos(a) * w * 0.5 * k + y * sin(a) * th * 0.5 * k)
		if i > 0:
			for q in 6:
				var q2 := (q + 1) % 6
				var out: Vector3 = (ring[q] + ring[q2]) * 0.5 - path[i]
				b.facet(prev[q], prev[q2], ring[q2], out)
				b.facet(prev[q], ring[q2], ring[q], out)
		prev = ring
	# a rounded end
	var e := path[m - 1] + (path[m - 1] - path[m - 2]).normalized() * th * 0.4
	for q in 6:
		b.facet(prev[q], prev[(q + 1) % 6], e, e - path[m - 1])


# ------------------------------------------------------------------ chain

## A chain along a path: oval links (a 6-point stadium swept by a 3-sided bar) every
## `pitch` metres, each turned a quarter round from the last, so they hang interlocked.
static func chain(path: PackedVector3Array, seed_v: int, link_w: float = 0.019, bar: float = 0.003) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := Builder.new()
	var pitch := link_w * 1.55
	var pts := _resample(path, pitch)
	if pts.size() < 2:
		return b.commit()
	var link_l := pitch * 1.45
	var ref: Vector3 = _frame((pts[1] - pts[0]).normalized())[0]
	for i in pts.size() - 1:
		var a := pts[i]
		var c := pts[i + 1]
		var t := (c - a).normalized()
		ref = (ref - t * ref.dot(t)).normalized()
		var side := ref if i % 2 == 0 else t.cross(ref).normalized()
		side = side.rotated(t, rng.randf_range(-0.2, 0.2))
		var mid := (a + c) * 0.5
		# the stadium: two half-circle ends joined by straight sides
		var ring: Array = []
		var r := link_w * 0.5
		var half := maxf(link_l * 0.5 - r, 0.0)
		for q in 6:
			var ang := PI * 0.5 + TAU * q / 6.0
			var end := t * (half if cos(ang) > 0.0 else -half)
			ring.append(mid + end + t * cos(ang) * r + side * sin(ang) * r)
		var prev := PackedInt32Array()
		var first := PackedInt32Array()
		for q in 7:
			var p: Vector3 = ring[q % 6]
			var p2: Vector3 = ring[(q + 1) % 6]
			var pp: Vector3 = ring[(q + 5) % 6]
			var pt: Vector3 = (p2 - pp).normalized()
			var nrm: Vector3 = (p - mid).normalized()
			var bn: Vector3 = pt.cross(nrm).normalized()
			var sec := PackedInt32Array()
			for k in 3:
				var ka := TAU * k / 3.0
				var dd := nrm * cos(ka) + bn * sin(ka)
				sec.append(b.vert(p + dd * bar, dd))
			if q == 0:
				first = sec
			if q > 0:
				for k in 3:
					var k2 := (k + 1) % 3
					b.quad(prev[k], prev[k2], sec[k2], sec[k], b.n[sec[k]] + b.n[sec[k2]])
			prev = sec
	return b.commit()


## A splintered wooden stake from a to the tip at b (driven through: both ends show).
static func stake(b: Builder, a: Vector3, tip: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	rod(b, a, tip.lerp(a, 0.12), r, r * 0.92, 5)
	# the broken end: splinters
	var t := (tip - a).normalized()
	var f := _frame(t)
	var base := tip.lerp(a, 0.12)
	for k in 4:
		var ang := TAU * k / 4.0 + rng.randf_range(-0.4, 0.4)
		var off: Vector3 = ((f[0] as Vector3) * cos(ang) + (f[1] as Vector3) * sin(ang)) * r * 0.5
		_cone(b, base + off, base + off + t * a.distance_to(tip) * rng.randf_range(0.1, 0.22) + off * 0.4, r * 0.45)
	# the other end, sharpened to a point
	_cone(b, a, a - t * r * 3.0, r * 0.95)
