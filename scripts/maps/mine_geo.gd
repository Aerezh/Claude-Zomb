extends RefCounted
## The coal mine's geometry (no scene access; scripts/maps/mine.gd builds the nodes):
##   - the tunnel network: an authored graph of chambers, junctions and dead ends whose curves,
##     widths and heights are seeded (rng from the map, seed 1886), so the passages meander,
##     branch at odd angles and loop back, and every peer builds the same mine;
##   - one signed distance field for all of the rock: a smooth union of the tunnels, the dead-end
##     bulbs and spawn bays, and the chambers, the stope's pillars cut out, lumpy noise on the
##     walls and roof, and a flat (or ramped) floor;
##   - a Surface Nets mesher that skins the field in a narrow band (0.5 m grid), split into 16 m
##     chunks of rock and floor;
##   - a ray index over the skin (MeshQuery), so every decoration is placed against the surface
##     that is actually drawn and collided, and the alignment check measures against it too.

const STEP := 0.5          # ring spacing along a tunnel
const CELL := 0.55         # mesher grid
const GX0 := -54.45
const GZ0 := -54.45
const GY0 := -3.025        # corners at y = -0.275 + 0.55 k: the floors (0 and -1.5) fall mid-edge
const NX := 198
const NZ := 198
const NY := 22
const BK := 2.2            # field buckets (XZ): two coarse mesher cells
const NB := 49
const KSMOOTH := 1.2       # smooth union: rounded junction flares
const AMP := 0.25          # rock displacement
const CHUNK := 16.0
const CREASE_SLIDE := false   # slide crease vertices onto the wall's foot (sharper, but it can fold the skin)

# x, floor y, z
const NODES := {
	"M1": Vector3(15.2, 0, -3.2), "M2": Vector3(-15.2, 0, -3.2), "M3": Vector3(-6.5, 0, -8.6), "M4": Vector3(7.5, 0, -8.4),
	"M5": Vector3(3.0, 0, 14.6), "M6": Vector3(-12.0, 0, 13.2),
	"J1": Vector3(27, 0, -5), "J2": Vector3(39, 0, 4), "J3": Vector3(35, 0, -20), "J5": Vector3(9, 0, -21), "J6": Vector3(-8, 0, -29),
	"J7": Vector3(-22, 0, -39), "J8": Vector3(-15, 0, -17), "J9": Vector3(-29, 0, -7), "J10": Vector3(-40, 0, -19), "J11": Vector3(-18, -1.5, 30),
	"J12": Vector3(5, 0, 27), "J13": Vector3(19, 0, 34), "J14": Vector3(36, 0, 21),
	"S2e": Vector3(33, 0, -29), "S2w": Vector3(18, 0, -30), "S2n": Vector3(25, 0, -39.5),
	"S3n": Vector3(-35, -1.5, 20), "S3e": Vector3(-27, -1.5, 28), "S3w": Vector3(-40, -1.5, 32), "S3s": Vector3(-32, -1.5, 33),
	"D1": Vector3(47, 0, -9), "D2": Vector3(-10, 0, -46), "D3": Vector3(-46, 0, -33), "D4": Vector3(-46, -1.5, 42), "D5": Vector3(31, 0, 45),
	"D6": Vector3(-5, 0, 45), "D7": Vector3(1, 0, -31), "D8": Vector3(46, 0, -27), "D9": Vector3(-27, -1.5, 46), "D10": Vector3(22, 0, -47),
}
# a, b, type: H haulage (rails), T travelling road, A airway, F heading (dead end), R ramp drift
const EDGES := [
	["M1", "J1", "H"], ["J1", "J2", "H"], ["J2", "D1", "F"], ["J1", "J3", "T"], ["J3", "D8", "F"], ["J3", "S2e", "T"],
	["M4", "J5", "T"], ["J5", "S2w", "T"], ["J5", "D7", "F"], ["M3", "J8", "T"], ["J8", "J6", "T"], ["J6", "J7", "T"], ["J7", "D2", "F"],
	["M2", "J9", "H"], ["J9", "J10", "T"], ["J10", "D3", "F"], ["J10", "J7", "A"], ["J9", "S3n", "R"], ["S3w", "D4", "F"],
	["S3e", "J11", "T"], ["J11", "M6", "R"], ["S3s", "D9", "F"], ["M5", "J12", "T"], ["J12", "J13", "T"], ["J13", "D5", "F"],
	["J12", "D6", "F"], ["J13", "J14", "A"], ["J14", "J2", "T"], ["S2n", "D10", "F"],
]
const VIA := {
	"J8-J6": [Vector2(-18, -25)], "M5-J12": [Vector2(-2, 21)], "J12-D6": [Vector2(-9, 36)], "J13-D5": [Vector2(25, 43)],
	"J14-J2": [Vector2(45, 13)], "J2-D1": [Vector2(46, 1)], "J10-J7": [Vector2(-35, -33)], "J9-S3n": [Vector2(-39, 3), Vector2(-31, 11)],
	"S3s-D9": [Vector2(-37, 40)], "M3-J8": [Vector2(-9, -14)], "J6-J7": [Vector2(-12, -36)], "J7-D2": [Vector2(-18, -47)],
	"M4-J5": [Vector2(10, -13)], "J1-J3": [Vector2(29, -13)], "J12-J13": [Vector2(11, 33)], "J11-M6": [Vector2(-21, 21)],
}
# width at the floor, crown height (ranges)
const WH := {"H": [3.4, 4.0, 3.2, 3.5], "T": [2.9, 3.6, 3.1, 3.4], "A": [2.8, 3.1, 2.9, 3.05], "F": [3.0, 3.8, 3.1, 3.4], "R": [3.2, 3.6, 3.2, 3.5]}
const CHAMBERS := [
	{"id": "C0", "c": Vector3(0, 0, 3.2), "half": Vector2(14.6, 11.0), "rad": 3.6, "yaw": 0.0, "roof": 6.85, "haunch": 2.0},
	{"id": "S2", "c": Vector3(26, 0, -34), "half": Vector2(9.0, 5.5), "rad": 3.0, "yaw": 0.0, "roof": 4.1, "haunch": 1.5},
	{"id": "S3", "c": Vector3(-33.5, -1.5, 27), "half": Vector2(6.5, 4.5), "rad": 2.5, "yaw": 0.35, "roof": 3.6, "haunch": 1.4},
]
const PILLARS := [Vector2(22, -34), Vector2(30, -33.5)]
const PILLAR_HALF := 1.6

var rng: RandomNumberGenerator
var log_lines: Array = []

# edges (parallel arrays, indexed by edge)
var e_a: PackedStringArray = []
var e_b: PackedStringArray = []
var e_type: PackedStringArray = []
var e_ox: Array = []       # PackedFloat32Array per edge: ring x
var e_oz: Array = []
var e_fy: Array = []       # floor y
var e_w: Array = []
var e_h: Array = []
var e_th: Array = []       # PackedVector3Array: horizontal unit tangent
var e_inch: Array = []     # PackedByteArray: ring inside a chamber
var e_len: PackedFloat32Array = []
var e_s0: PackedFloat32Array = []   # arc length where the graph node a is (after a mouth extension)
var e_s1: PackedFloat32Array = []   # ... and node b
var e_w0: PackedFloat32Array = []
var e_h0: PackedFloat32Array = []
var bays: Array = []       # [centre (floor y), dir, half length, radius, height, kind]
var bumps: Array = []      # [centre, amount]
var spawn: Array[Vector3] = []
var node_dist := {}        # graph distance from the start chamber

var _nz: FastNoiseLite     # rock displacement
var _nc: FastNoiseLite     # chamber plan wobble
var _n1: FastNoiseLite     # widths and heights along a tunnel
var _bk: Array = []        # bucket -> PackedInt32Array [kind, index, rep, ...]
var _bylo := PackedFloat32Array()   # bucket -> lowest / highest y anything open reaches
var _byhi := PackedFloat32Array()
# out-params of the field queries
var o_fy := 0.0
var o_kind := -1
var o_idx := -1
var o_seg := 0
var o_t := 0.0
var o_u := 0.0
var o_w := 0.0
var _st := 0.0


func _init(r: RandomNumberGenerator) -> void:
	rng = r
	_nz = _noise(41, 0.42, 3)
	_nc = _noise(44, 0.09, 2)
	_n1 = _noise(51, 0.09, 2)


func _noise(seed_: int, f: float, oct: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = oct
	n.fractal_gain = 0.5
	return n


func _log(s: String) -> void:
	log_lines.append(s)


## Fisher-Yates driven by the map's rng (never the global one: every peer must build the same mine).
func shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func chamber_of(node: String) -> int:
	if node.begins_with("M"):
		return 0
	if node.begins_with("S2"):
		return 1
	if node.begins_with("S3"):
		return 2
	return -1


# ------------------------------------------------------------------ the skeleton

func build_skeleton() -> void:
	for k in EDGES.size():
		var ed: Array = EDGES[k]
		var a: String = ed[0]
		var b: String = ed[1]
		var t: String = ed[2]
		var amp := rng.randf_range(0.8, 1.6) if t == "H" else rng.randf_range(2.0, 3.4)
		var ph1 := rng.randf() * TAU
		var ph2 := rng.randf() * TAU
		var wh: Array = WH[t]
		var w0 := rng.randf_range(wh[0], wh[1])
		var h0 := rng.randf_range(wh[2], wh[3])
		var minr := 10.0 if t == "H" else 6.0
		var pts := _curve(a, b, amp, ph1, ph2)
		# round off the corners at the via points (and any tight meander) until no bend is under minr
		var pass_i := 0
		while _min_radius(pts) < minr and pass_i < 200:
			var sm := pts.duplicate()
			var n := pts.size()
			for i in range(1, n - 1):
				sm[i] = pts[maxi(i - 3, 0)] * 0.25 + pts[i] * 0.5 + pts[mini(i + 3, n - 1)] * 0.25
			pts = _resample(sm, STEP) if pass_i % 8 == 7 else sm
			pass_i += 1
		pts = _resample(pts, STEP)
		if _min_radius(pts) < minr:
			_log("MINELAYOUT warn %s-%s radius %.1f < %.0f" % [a, b, _min_radius(pts), minr])
		_add_edge(a, b, t, pts, w0, h0, k)
	_graph_dist()


## Meander points every 5 m along each leg (a, vias, b), a centripetal Catmull-Rom through them,
## resampled every 0.5 m. Mouths are pushed on into their chamber so the union opens a portal.
func _curve(a: String, b: String, amp: float, ph1: float, ph2: float) -> PackedVector2Array:
	var legs: Array = [Vector2(NODES[a].x, NODES[a].z)]
	legs.append_array(VIA.get(a + "-" + b, []))
	legs.append(Vector2(NODES[b].x, NODES[b].z))
	var total := 0.0
	for i in legs.size() - 1:
		total += (legs[i + 1] as Vector2).distance_to(legs[i])
	var cp: Array = [legs[0]]
	var acc := 0.0
	for li in legs.size() - 1:
		var A: Vector2 = legs[li]
		var B: Vector2 = legs[li + 1]
		var L := A.distance_to(B)
		var d := (B - A) / L
		var r := Vector2(-d.y, d.x)
		var k := maxi(1, int(L / 5.0))
		for i in range(1, k + 1):
			var f := float(i) / float(k + 1)
			var sa := acc + f * L
			var taper := minf(1.0, minf(sa / 6.0, (total - sa) / 6.0))
			var off := amp * taper * (0.65 * sin(ph1 + sa / 7.5) + 0.35 * sin(ph2 + sa / 3.1))
			cp.append(A + d * f * L + r * off)
		acc += L
		cp.append(B)
	# into the chambers
	for end in [0, 1]:
		var nd: String = a if end == 0 else b
		var ci := chamber_of(nd)
		if ci < 0:
			continue
		var m: Vector2 = cp[0] if end == 0 else cp[cp.size() - 1]
		var nb: Vector2 = cp[1] if end == 0 else cp[cp.size() - 2]
		var dir := (m - nb).normalized()
		var ext := 2.5
		while ext < 7.0 and _chamber_plan(ci, m.x + dir.x * ext, m.y + dir.y * ext, false) > -1.6:
			ext += 0.5
		if end == 0:
			cp.insert(0, m + dir * ext)
		else:
			cp.append(m + dir * ext)
	return _resample(_catmull(cp), STEP)


func _catmull(cp: Array) -> PackedVector2Array:
	var P: Array = [cp[0] * 2.0 - cp[1]]
	P.append_array(cp)
	P.append(cp[cp.size() - 1] * 2.0 - cp[cp.size() - 2])
	var out := PackedVector2Array()
	for i in range(1, P.size() - 2):
		var p0: Vector2 = P[i - 1]
		var p1: Vector2 = P[i]
		var p2: Vector2 = P[i + 1]
		var p3: Vector2 = P[i + 2]
		var t0 := 0.0
		var t1 := t0 + maxf(sqrt(p0.distance_to(p1)), 1e-4)
		var t2 := t1 + maxf(sqrt(p1.distance_to(p2)), 1e-4)
		var t3 := t2 + maxf(sqrt(p2.distance_to(p3)), 1e-4)
		var n := 24
		for j in n:
			var t := lerpf(t1, t2, float(j) / n)
			var a1 := p0 * (t1 - t) / (t1 - t0) + p1 * (t - t0) / (t1 - t0)
			var a2 := p1 * (t2 - t) / (t2 - t1) + p2 * (t - t1) / (t2 - t1)
			var a3 := p2 * (t3 - t) / (t3 - t2) + p3 * (t - t2) / (t3 - t2)
			var b1 := a1 * (t2 - t) / (t2 - t0) + a2 * (t - t0) / (t2 - t0)
			var b2 := a2 * (t3 - t) / (t3 - t1) + a3 * (t - t1) / (t3 - t1)
			out.append(b1 * (t2 - t) / (t2 - t1) + b2 * (t - t1) / (t2 - t1))
	out.append(cp[cp.size() - 1])
	return out


func _resample(pl: PackedVector2Array, st: float) -> PackedVector2Array:
	var out := PackedVector2Array([pl[0]])
	var need := st
	for i in range(1, pl.size()):
		var a := pl[i - 1]
		var b := pl[i]
		var L := a.distance_to(b)
		var pos := 0.0
		while L - pos >= need:
			pos += need
			out.append(a.lerp(b, pos / L))
			need = st
		need -= (L - pos)
	if out[out.size() - 1].distance_to(pl[pl.size() - 1]) > st * 0.3:
		out.append(pl[pl.size() - 1])
	else:
		out[out.size() - 1] = pl[pl.size() - 1]
	return out


func _min_radius(pts: PackedVector2Array) -> float:
	var rmin := 1e9
	for i in range(4, pts.size() - 4):
		var a := pts[i - 4]
		var b := pts[i]
		var c := pts[i + 4]
		var ab := a.distance_to(b)
		var bc := b.distance_to(c)
		var ca := c.distance_to(a)
		var cr := absf((b - a).cross(c - a))
		if cr > 1e-6:
			rmin = minf(rmin, ab * bc * ca / (2.0 * cr))
	return rmin


func _add_edge(a: String, b: String, t: String, pts: PackedVector2Array, w0: float, h0: float, k: int) -> void:
	var n := pts.size()
	var ox := PackedFloat32Array()
	var oz := PackedFloat32Array()
	var fy := PackedFloat32Array()
	var ww := PackedFloat32Array()
	var hh := PackedFloat32Array()
	var th := PackedVector3Array()
	var inch := PackedByteArray()
	ox.resize(n)
	oz.resize(n)
	fy.resize(n)
	ww.resize(n)
	hh.resize(n)
	th.resize(n)
	inch.resize(n)
	# where the graph nodes sit on the curve (the chamber extensions lie beyond them)
	var na := Vector2(NODES[a].x, NODES[a].z)
	var nb := Vector2(NODES[b].x, NODES[b].z)
	var ia := 0
	var ib := n - 1
	var da := 1e9
	var db := 1e9
	for i in n:
		if pts[i].distance_to(na) < da:
			da = pts[i].distance_to(na)
			ia = i
		if pts[i].distance_to(nb) < db:
			db = pts[i].distance_to(nb)
			ib = i
	var s0 := ia * STEP
	var s1 := ib * STEP
	var ya: float = NODES[a].y
	var yb: float = NODES[b].y
	for i in n:
		var s := i * STEP
		ox[i] = pts[i].x
		oz[i] = pts[i].y
		var f := 0.0
		if absf(yb - ya) > 0.01:
			f = smoothstep(s0 + 3.0, s1 - 3.0, s)
		elif s >= s1:
			f = 1.0
		fy[i] = lerpf(ya, yb, f)
		var lo := 2.7
		var hlo := 2.85 if t == "A" else 3.0
		ww[i] = maxf(lo, w0 + 0.5 * _n1.get_noise_1d(s + 137.0 * k))
		hh[i] = maxf(hlo, h0 + 0.35 * _n1.get_noise_1d(s * 0.8 + 911.0 + 71.0 * k))
		var d := pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		th[i] = Vector3(d.x, 0, d.y).normalized()
		inch[i] = 0
		for ci in CHAMBERS.size():
			if _chamber_plan(ci, pts[i].x, pts[i].y, false) < -0.3:
				inch[i] = 1
	e_a.append(a)
	e_b.append(b)
	e_type.append(t)
	e_ox.append(ox)
	e_oz.append(oz)
	e_fy.append(fy)
	e_w.append(ww)
	e_h.append(hh)
	e_th.append(th)
	e_inch.append(inch)
	e_len.append((n - 1) * STEP)
	e_s0.append(s0)
	e_s1.append(s1)
	e_w0.append(w0)
	e_h0.append(h0)


func n_edges() -> int:
	return e_a.size()


func ring_o(ei: int, i: int) -> Vector3:
	return Vector3(e_ox[ei][i], e_fy[ei][i], e_oz[ei][i])


func ring_th(ei: int, i: int) -> Vector3:
	return e_th[ei][i]


func ring_r(ei: int, i: int) -> Vector3:
	var t: Vector3 = e_th[ei][i]
	return Vector3(-t.z, 0, t.x)


func n_rings(ei: int) -> int:
	return (e_ox[ei] as PackedFloat32Array).size()


## Shortest walking distance (through the graph) from the start chamber to each node.
func _graph_dist() -> void:
	var adj := {}
	for k in e_a.size():
		var L := e_s1[k] - e_s0[k]
		for p in [[e_a[k], e_b[k]], [e_b[k], e_a[k]]]:
			if not adj.has(p[0]):
				adj[p[0]] = []
			adj[p[0]].append([p[1], L])
	# mouths of one chamber connect through it
	for ci in CHAMBERS.size():
		var ms: Array = []
		for nd in NODES:
			if chamber_of(nd) == ci:
				ms.append(nd)
		for x in ms:
			for y in ms:
				if x != y:
					adj[x].append([y, (NODES[x] as Vector3).distance_to(NODES[y])])
	var dist := {}
	var open: Array = []
	for nd in NODES:
		if chamber_of(nd) == 0:
			dist[nd] = 0.0
			open.append(nd)
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if dist[open[i]] < dist[open[best]]:
				best = i
		var cur: String = open[best]
		open.remove_at(best)
		for nb in adj.get(cur, []):
			var nd2: float = dist[cur] + float(nb[1])
			if nd2 < float(dist.get(nb[0], 1e9)):
				dist[nb[0]] = nd2
				if not open.has(nb[0]):
					open.append(nb[0])
	node_dist = dist


## Walking distance from the start chamber to a ring.
func ring_gdist(ei: int, i: int) -> float:
	var s := i * STEP
	return minf(float(node_dist.get(e_a[ei], 1e9)) + absf(s - e_s0[ei]), float(node_dist.get(e_b[ei], 1e9)) + absf(e_s1[ei] - s))


# ------------------------------------------------------------------ spawns, bays, squeezes

## Ten dead ends (a bulb at each face) and mid-tunnel bays (a local widening, so the waves' 2 m
## spawn jitter always lands on floor), the rest taken in rng order with spacing rules.
func plan_spawns(want: int) -> void:
	for ei in e_a.size():
		if e_type[ei] != "F":
			continue
		var n := n_rings(ei)
		var tip := ring_o(ei, n - 1)
		var th := ring_th(ei, n - 1)
		var c := tip - th * 1.1
		bays.append([c, th, 0.6, 3.2, e_h[ei][n - 1] + 0.25, "bulb", ei])
		if e_b[ei] == "D7":
			# the roof fall fills this face: the dead come from in front of the heap
			var ri := n - 1 - 13
			spawn.append(ring_o(ei, ri))
			bays.append([ring_o(ei, ri), ring_th(ei, ri), 0.8, 3.1, e_h[ei][ri] + 0.2, "bay", ei])
		else:
			spawn.append(Vector3(c.x, tip.y, c.z))
	var cands: Array = []
	for ei in e_a.size():
		if e_type[ei] in ["H", "R"]:
			continue
		var n := n_rings(ei)
		var i := 0
		while i < n:
			var s := i * STEP
			if s > e_s0[ei] + 7.0 and s < e_s1[ei] - 7.0 and e_inch[ei][i] == 0:
				cands.append([ei, i])
			i += 3
	shuffle(cands)
	for cd in cands:
		if spawn.size() >= want:
			break
		var ei: int = cd[0]
		var i: int = cd[1]
		var p := ring_o(ei, i)
		if ring_gdist(ei, i) < 20.0 or p.distance_to(Vector3(0, 0, 4)) < 16.0:
			continue
		var ok := true
		for q in spawn:
			if q.distance_to(p) < 7.5:
				ok = false
				break
		if not ok:
			continue
		# the widening must leave 1.6 m of rock to every other tunnel and chamber
		for ej in e_a.size():
			if ej == ei:
				continue
			var dmin := _poly_dist(ej, p.x, p.z)
			if dmin < 3.1 + float(e_w0[ej]) * 0.5 + 1.0:
				ok = false
				break
		for ci in CHAMBERS.size():
			if _chamber_plan(ci, p.x, p.z, false) < 3.1 + 1.4:
				ok = false
		if not ok:
			continue
		spawn.append(p)
		bays.append([p, ring_th(ei, i), 0.8, 3.1, e_h[ei][i] + 0.2, "bay", ei])


## Where a wall has bulged into the tunnel and pinched it (only where it is wide enough).
func plan_squeezes() -> void:
	for ei in e_a.size():
		if not (e_type[ei] in ["T", "A", "F"]) or e_len[ei] < 12.0:
			continue
		var n := n_rings(ei)
		var made := 0
		var i := int((e_s0[ei] + 5.0) / STEP)
		while i < int((e_s1[ei] - 5.0) / STEP) and made < 1:
			var p := ring_o(ei, i)
			var near := false
			for b in bays:
				if (b[0] as Vector3).distance_to(p) < 6.5:
					near = true
			if not near and e_w[ei][i] >= 3.0 and rng.randf() < 0.3:
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				var c: Vector3 = p + ring_r(ei, i) * side * (float(e_w[ei][i]) * 0.5) + Vector3(0, 1.3, 0)
				bumps.append([c, 0.45])
				made += 1
				i += 30
			i += 2


# ------------------------------------------------------------------ the field

func build_hash() -> void:
	_bk.clear()
	_bk.resize(NB * NB)
	_bylo.resize(NB * NB)
	_byhi.resize(NB * NB)
	_bylo.fill(99.0)
	_byhi.fill(-99.0)
	var tmp: Array = []
	tmp.resize(NB * NB)
	for i in NB * NB:
		tmp[i] = {}
	for ei in e_a.size():
		var ox: PackedFloat32Array = e_ox[ei]
		var oz: PackedFloat32Array = e_oz[ei]
		var ww: PackedFloat32Array = e_w[ei]
		for i in ox.size() - 1:
			var m := maxf(ww[i], ww[i + 1]) * 0.5 + 2.4
			var x0 := minf(ox[i], ox[i + 1]) - m
			var x1 := maxf(ox[i], ox[i + 1]) + m
			var z0 := minf(oz[i], oz[i + 1]) - m
			var z1 := maxf(oz[i], oz[i + 1]) + m
			for bz in range(maxi(0, int((z0 - GZ0) / BK)), mini(NB - 1, int((z1 - GZ0) / BK)) + 1):
				for bx in range(maxi(0, int((x0 - GX0) / BK)), mini(NB - 1, int((x1 - GX0) / BK)) + 1):
					var cx := GX0 + (bx + 0.5) * BK
					var cz := GZ0 + (bz + 0.5) * BK
					var d2 := _segd2(ox, oz, i, cx, cz)
					var dd: Dictionary = tmp[bz * NB + bx]
					if not dd.has(ei) or d2 < float(dd[ei][1]):
						dd[ei] = [i, d2]
					var fyb: float = e_fy[ei][i]
					_bylo[bz * NB + bx] = minf(_bylo[bz * NB + bx], fyb - 1.0)
					_byhi[bz * NB + bx] = maxf(_byhi[bz * NB + bx], fyb + float(e_h[ei][i]) + 1.4)
	for bz in NB:
		for bx in NB:
			var arr := PackedInt32Array()
			var dd: Dictionary = tmp[bz * NB + bx]
			for ei in dd:
				arr.append_array([0, ei, int(dd[ei][0])])
			_bk[bz * NB + bx] = arr
	for ci in CHAMBERS.size():
		var ch: Dictionary = CHAMBERS[ci]
		var r: float = (ch["half"] as Vector2).length() + 3.5
		_add_box(1, ci, (ch["c"] as Vector3).x, (ch["c"] as Vector3).z, r, (ch["c"] as Vector3).y - 1.0, (ch["c"] as Vector3).y + float(ch["roof"]) + 1.4)
	for bi in bays.size():
		var b: Array = bays[bi]
		_add_box(2, bi, (b[0] as Vector3).x, (b[0] as Vector3).z, float(b[2]) + float(b[3]) + 2.4, (b[0] as Vector3).y - 1.0, (b[0] as Vector3).y + float(b[4]) + 1.4)
	for bi in bumps.size():
		_add_box(3, bi, (bumps[bi][0] as Vector3).x, (bumps[bi][0] as Vector3).z, 3.0)
	for pi in PILLARS.size():
		_add_box(4, pi, PILLARS[pi].x, PILLARS[pi].y, PILLAR_HALF + 1.6)


func _add_box(kind: int, idx: int, x: float, z: float, r: float, ylo: float = 99.0, yhi: float = -99.0) -> void:
	for bz in range(maxi(0, int((z - r - GZ0) / BK)), mini(NB - 1, int((z + r - GZ0) / BK)) + 1):
		for bx in range(maxi(0, int((x - r - GX0) / BK)), mini(NB - 1, int((x + r - GX0) / BK)) + 1):
			var arr: PackedInt32Array = _bk[bz * NB + bx]
			arr.append_array([kind, idx, 0])
			_bk[bz * NB + bx] = arr
			_bylo[bz * NB + bx] = minf(_bylo[bz * NB + bx], ylo)
			_byhi[bz * NB + bx] = maxf(_byhi[bz * NB + bx], yhi)


func _segd2(ox: PackedFloat32Array, oz: PackedFloat32Array, i: int, px: float, pz: float) -> float:
	var ax := ox[i]
	var az := oz[i]
	var bx := ox[i + 1] - ax
	var bz := oz[i + 1] - az
	var l2 := bx * bx + bz * bz
	var t := 0.0
	if l2 > 1e-9:
		t = clampf(((px - ax) * bx + (pz - az) * bz) / l2, 0.0, 1.0)
	_st = t
	var dx := px - ax - bx * t
	var dz := pz - az - bz * t
	return dx * dx + dz * dz


## Nearest point of edge ei's centreline to (px, pz), climbing from segment rep. Sets o_seg, o_t; returns d^2.
func _edge_near(ei: int, rep: int, px: float, pz: float) -> float:
	var ox: PackedFloat32Array = e_ox[ei]
	var oz: PackedFloat32Array = e_oz[ei]
	var n := ox.size()
	var i := clampi(rep, 0, n - 2)
	var best := 1e30
	var tb := 0.0
	var bi := i
	var dirn := 0
	while true:
		var ax := ox[i]
		var az := oz[i]
		var bx := ox[i + 1] - ax
		var bz := oz[i + 1] - az
		var l2 := bx * bx + bz * bz
		var t := 0.0
		if l2 > 1e-9:
			t = clampf(((px - ax) * bx + (pz - az) * bz) / l2, 0.0, 1.0)
		var dx := px - ax - bx * t
		var dz := pz - az - bz * t
		var d2 := dx * dx + dz * dz
		if d2 >= best - 1e-9:
			break
		best = d2
		tb = t
		bi = i
		if dirn == 0:
			if t <= 0.0 and i > 0:
				dirn = -1
			elif t >= 1.0 and i < n - 2:
				dirn = 1
			else:
				break
		elif (dirn < 0 and (t > 0.0 or i == 0)) or (dirn > 0 and (t < 1.0 or i >= n - 2)):
			break
		i += dirn
	o_seg = bi
	o_t = tb
	return best


func _poly_dist(ei: int, px: float, pz: float) -> float:
	var ox: PackedFloat32Array = e_ox[ei]
	var oz: PackedFloat32Array = e_oz[ei]
	var best := 1e18
	for i in ox.size() - 1:
		best = minf(best, _segd2(ox, oz, i, px, pz))
	return sqrt(best)


## The tunnel cross-section: vertical walls, then an elliptical arch (u lateral >= 0, v above floor).
static func prof(u: float, v: float, w: float, h: float) -> float:
	var hw := w * 0.5
	var rise := clampf(0.28 * w, 0.6, 1.1)
	var hwall := h - rise
	if v <= hwall:
		return u - hw
	var dx := u / hw
	var dy := (v - hwall) / rise
	var l := sqrt(dx * dx + dy * dy)
	var g := sqrt(dx * dx / (hw * hw) + dy * dy / (rise * rise))
	if g < 1e-6:
		return -minf(hw, rise)
	return (l - 1.0) * l / g


## The arch's height above the floor at lateral u (0 past the wall).
static func prof_top(u: float, w: float, h: float) -> float:
	var hw := w * 0.5
	var rise := clampf(0.28 * w, 0.6, 1.1)
	if u >= hw:
		return 0.0
	return h - rise + rise * sqrt(maxf(0.0, 1.0 - (u / hw) * (u / hw)))


## Plan distance to a chamber's outline (negative inside). wobble: the noise that widens it.
func _chamber_plan(ci: int, x: float, z: float, wobble: bool = true) -> float:
	var ch: Dictionary = CHAMBERS[ci]
	var c: Vector3 = ch["c"]
	var yaw: float = ch["yaw"]
	var dx := x - c.x
	var dz := z - c.z
	var qx := absf(dx * cos(yaw) - dz * sin(yaw))
	var qz := absf(dx * sin(yaw) + dz * cos(yaw))
	var hf: Vector2 = ch["half"]
	var rad: float = ch["rad"]
	var bx := qx - (hf.x - rad)
	var bz := qz - (hf.y - rad)
	var d := Vector2(maxf(bx, 0.0), maxf(bz, 0.0)).length() + minf(maxf(bx, bz), 0.0) - rad
	if wobble:
		d -= 0.65 * (0.5 + 0.5 * _nc.get_noise_2d(x, z))
	return d


func _chamber_d(ci: int, p: Vector3) -> float:
	var ch: Dictionary = CHAMBERS[ci]
	var d2 := _chamber_plan(ci, p.x, p.z)
	var v := p.y - (ch["c"] as Vector3).y
	var hr: float = ch["haunch"]
	var qx := d2 + hr
	var qy := v - float(ch["roof"]) + hr
	return Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - hr


func _bay_d(bi: int, p: Vector3) -> float:
	var b: Array = bays[bi]
	var c: Vector3 = b[0]
	var d: Vector3 = b[1]
	var hl: float = b[2]
	var t := clampf((p.x - c.x) * d.x + (p.z - c.z) * d.z, -hl, hl)
	var u := Vector2(p.x - c.x - d.x * t, p.z - c.z - d.z * t).length()
	return prof(u, p.y - c.y, float(b[3]) * 2.0, float(b[4]))


static func smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


## The rock field: negative in the open, positive in rock. o_fy is the floor there.
func sdf(p: Vector3, noise: bool = true) -> float:
	var bx := int((p.x - GX0) / BK)
	var bz := int((p.z - GZ0) / BK)
	if bx < 0 or bz < 0 or bx >= NB or bz >= NB or p.x < GX0 or p.z < GZ0:
		o_fy = 0.0
		o_kind = -1
		return 5.0
	var lst: PackedInt32Array = _bk[bz * NB + bx]
	var m := lst.size()
	if m == 0:
		o_fy = 0.0
		o_kind = -1
		return 5.0
	var w := 99.0
	var near := 99.0
	var fy := 0.0
	var kind := -1
	var idx := -1
	var seg := 0
	var tt := 0.0
	var post := false
	var i := 0
	while i < m:
		var k := lst[i]
		var ix := lst[i + 1]
		var d := 99.0
		var f := 0.0
		if k == 0:
			var d2 := _edge_near(ix, lst[i + 2], p.x, p.z)
			var fya: PackedFloat32Array = e_fy[ix]
			var wa: PackedFloat32Array = e_w[ix]
			var ha: PackedFloat32Array = e_h[ix]
			var j := o_seg
			var t := o_t
			f = fya[j] + (fya[j + 1] - fya[j]) * t
			d = prof(sqrt(d2), p.y - f, wa[j] + (wa[j + 1] - wa[j]) * t, ha[j] + (ha[j + 1] - ha[j]) * t)
			if d < near:
				seg = j
				tt = t
		elif k == 1:
			d = _chamber_d(ix, p)
			f = (CHAMBERS[ix]["c"] as Vector3).y
		elif k == 2:
			d = _bay_d(ix, p)
			f = (bays[ix][0] as Vector3).y
		else:
			post = true
		if k <= 2:
			w = smin(w, d, KSMOOTH)
			if d < near:
				near = d
				fy = f
				kind = k
				idx = ix
		i += 3
	if post:
		i = 0
		while i < m:
			var k := lst[i]
			if k == 3:
				var bp: Array = bumps[lst[i + 1]]
				var c: Vector3 = bp[0]
				var dh := (p.x - c.x) * (p.x - c.x) + (p.z - c.z) * (p.z - c.z)
				var dy := p.y - c.y
				w += float(bp[1]) * exp(-(dh / 1.1 + dy * dy / 2.2))
			elif k == 4:
				var pc: Vector2 = PILLARS[lst[i + 1]]
				var qx := absf(p.x - pc.x) - (PILLAR_HALF - 0.6)
				var qz := absf(p.z - pc.y) - (PILLAR_HALF - 0.6)
				var pd := Vector2(maxf(qx, 0.0), maxf(qz, 0.0)).length() + minf(maxf(qx, qz), 0.0) - 0.6
				w = -smin(-w, pd, 0.4)
			i += 3
	o_fy = fy
	o_kind = kind
	o_idx = idx
	o_seg = seg
	o_t = tt
	if noise and w > -1.0 and w < 1.0:
		# lumpy rock, full strength right down to the floor (a weight that grew with height would
		# undercut the walls at their foot), and the foot of each wall heaped in a little
		var v := p.y - fy
		if v > -0.4:
			w += AMP * _nz.get_noise_3d(p.x, p.y, p.z) + 0.12 * (1.0 - smoothstep(0.0, 0.9, v))
	o_w = w
	return maxf(w, fy - p.y)


## The nearest tunnel ring to p: [edge, ring index, plan distance] (edge -1 if none in reach).
func nearest_ring(p: Vector3) -> Array:
	var bx := int((p.x - GX0) / BK)
	var bz := int((p.z - GZ0) / BK)
	if bx < 0 or bz < 0 or bx >= NB or bz >= NB:
		return [-1, 0, 1e9]
	var lst: PackedInt32Array = _bk[bz * NB + bx]
	var best := [-1, 0, 1e9]
	var i := 0
	while i < lst.size():
		if lst[i] == 0:
			var ei := lst[i + 1]
			var d2 := _edge_near(ei, lst[i + 2], p.x, p.z)
			# vertical: a ring far above or below (the ramps) is not the one
			var fy: float = e_fy[ei][o_seg]
			var dd := sqrt(d2) + maxf(0.0, fy - p.y - 0.5) + maxf(0.0, p.y - fy - 5.0)
			if dd < float(best[2]):
				best = [ei, clampi(o_seg + roundi(o_t), 0, n_rings(ei) - 1), dd]
		i += 3
	return best


## Which chamber (index) p is in, or -1.
func chamber_at(p: Vector3, margin: float = 0.0) -> int:
	for ci in CHAMBERS.size():
		var ch: Dictionary = CHAMBERS[ci]
		var c: Vector3 = ch["c"]
		if _chamber_plan(ci, p.x, p.z) < margin and p.y > c.y - 1.0 and p.y < c.y + float(ch["roof"]) + 0.5:
			return ci
	return -1


func chamber_plan(ci: int, x: float, z: float) -> float:
	return _chamber_plan(ci, x, z)


# ------------------------------------------------------------------ the skin (Surface Nets)

var _fv := PackedFloat32Array()
var _cv := PackedInt32Array()       # fine cell -> vertex index (-1 none)
var _done := PackedByteArray()      # coarse cell processed
var _cells := PackedInt32Array()    # fine cells that have a vertex
var verts := PackedVector3Array()
var tris := PackedInt32Array()      # vertex indices, wound so the front faces the open side
var stats := {}
var crease_ok := 0
var crease_fail := 0
var crease_skip := 0


func _ci(i: int, k: int, j: int) -> int:
	return (j * (NY + 1) + k) * (NX + 1) + i


func _corner(i: int, k: int, j: int) -> float:
	var id := (j * (NY + 1) + k) * (NX + 1) + i
	var v := _fv[id]
	if v > 1e8:
		v = sdf(Vector3(GX0 + i * CELL, GY0 + k * CELL, GZ0 + j * CELL))
		_fv[id] = v
	return v


func mesh() -> void:
	var t0 := Time.get_ticks_msec()
	_fv.resize((NX + 1) * (NY + 1) * (NZ + 1))
	_fv.fill(1e9)
	_cv.resize(NX * NY * NZ)
	_cv.fill(-1)
	var CX := NX / 2
	var CY := NY / 2
	var CZ := NZ / 2
	_done.resize(CX * CY * CZ)
	_done.fill(0)
	var queue := PackedInt32Array()
	var coarse_evals := 0
	for bz in NB:
		for bx in NB:
			if (_bk[bz * NB + bx] as PackedInt32Array).is_empty() or _byhi[bz * NB + bx] < _bylo[bz * NB + bx]:
				continue
			var cy0 := clampi(floori((_bylo[bz * NB + bx] - GY0) / (2.0 * CELL)), 0, CY - 1)
			var cy1 := clampi(ceili((_byhi[bz * NB + bx] - GY0) / (2.0 * CELL)), 0, CY - 1)
			for cz in range(bz * 2, bz * 2 + 2):
				for cx in range(bx * 2, bx * 2 + 2):
					for cy in range(cy0, cy1 + 1):
						coarse_evals += 1
						if absf(_corner(2 * cx + 1, 2 * cy + 1, 2 * cz + 1)) < 1.1:
							queue.append((cz * CY + cy) * CX + cx)
	var t1 := Time.get_ticks_msec()
	_mesh_cells(queue)
	var t2 := Time.get_ticks_msec()
	var passes := 0
	while true:
		var missing := _emit()
		passes += 1
		if missing.is_empty() or passes > 4:
			break
		_mesh_cells(missing)
	var evals := 0
	for v in _fv:
		if v < 1e8:
			evals += 1
	stats = {"crease": [crease_ok, crease_fail, crease_skip], "coarse": coarse_evals, "evals": evals, "verts": verts.size(), "tris": tris.size() / 3, "passes": passes,
		"ms_coarse": t1 - t0, "ms_fine": t2 - t1, "ms_total": Time.get_ticks_msec() - t0}
	_fv = PackedFloat32Array()


func _mesh_cells(queue: PackedInt32Array) -> void:
	var CX := NX / 2
	var CY := NY / 2
	for q in queue:
		if _done[q] != 0:
			continue
		_done[q] = 1
		var cx := q % CX
		var cy := (q / CX) % CY
		var cz := q / (CX * CY)
		for c in 8:
			var i := 2 * cx + (c & 1)
			var k := 2 * cy + ((c >> 1) & 1)
			var j := 2 * cz + ((c >> 2) & 1)
			if i >= NX or k >= NY or j >= NZ:
				continue
			var vals := PackedFloat32Array()
			vals.resize(8)
			var neg := 0
			for n in 8:
				var v := _corner(i + (n & 1), k + ((n >> 1) & 1), j + ((n >> 2) & 1))
				vals[n] = v
				if v < 0.0:
					neg += 1
			if neg == 0 or neg == 8:
				continue
			# the vertex: the mean of the edge crossings
			var acc := Vector3.ZERO
			var cnt := 0
			var nvert := 0
			for e in 12:
				var a: int = _EA[e]
				var b: int = _EB[e]
				var va := vals[a]
				var vb := vals[b]
				if (va < 0.0) == (vb < 0.0):
					continue
				var t := va / (va - vb)
				var pa := Vector3(a & 1, (a >> 1) & 1, (a >> 2) & 1)
				var pb := Vector3(b & 1, (b >> 1) & 1, (b >> 2) & 1)
				acc += pa.lerp(pb, t)
				cnt += 1
				if e >= 4 and e < 8:
					nvert += 1
			var lp := acc / cnt
			var vp := Vector3(GX0 + (i + lp.x) * CELL, GY0 + (k + lp.y) * CELL, GZ0 + (j + lp.z) * CELL)
			if nvert > 0:
				# a floor passes through: if rock stands above it in this cell (a wall), put the vertex
				# on the corner where they meet; if not, on the floor itself (a nearby wall would lift
				# the plain mean of the crossings off it)
				sdf(vp)
				var fyv := o_fy
				var y0c := GY0 + k * CELL
				if fyv >= y0c - 0.01 and fyv <= y0c + CELL + 0.01:
					var wall := false
					for n in 8:
						if vals[n] > 0.0 and y0c + ((n >> 1) & 1) * CELL > fyv + 0.03:
							wall = true
					if wall:
						vp = _crease(vp, GX0 + i * CELL, GZ0 + j * CELL)
					vp.y = fyv
			_cv[(j * NY + k) * NX + i] = verts.size()
			_cells.append((j * NY + k) * NX + i)
			verts.append(vp)


## Where a wall meets the floor, the mean of the crossings would bevel the corner: put the vertex
## on the corner itself (on the floor, where the wall is), so the floor stays flat right up to the
## wall and the wall comes straight down onto it.
func _crease(vp: Vector3, x0: float, z0: float) -> Vector3:
	if not CREASE_SLIDE:
		crease_ok += 1
		return vp
	sdf(vp)
	if absf(o_w) > CELL * 1.4:
		crease_skip += 1
		return vp
	var q := Vector3(vp.x, o_fy + 0.012, vp.z)
	for it in 6:
		sdf(q)
		q.y = o_fy + 0.012
		var w := o_w
		if absf(w) < 0.003:
			break
		sdf(q + Vector3(0.04, 0, 0))
		var gx := o_w
		sdf(q - Vector3(0.04, 0, 0))
		gx = (gx - o_w) / 0.08
		sdf(q + Vector3(0, 0, 0.04))
		var gz := o_w
		sdf(q - Vector3(0, 0, 0.04))
		gz = (gz - o_w) / 0.08
		var g2 := gx * gx + gz * gz
		if g2 < 1e-4:
			crease_fail += 1
			return vp
		var step := Vector2(gx, gz) * (w / g2)
		if step.length() > 0.3:
			step = step.normalized() * 0.3
		q.x -= step.x
		q.z -= step.y
	sdf(q)
	if absf(o_w) > 0.02 or Vector2(q.x - vp.x, q.z - vp.z).length() > CELL * 1.5:
		crease_fail += 1
		return vp
	crease_ok += 1
	# the vertex stays in its own cell (outside it, the skin would fold over its neighbours)
	q.x = clampf(q.x, x0 + 0.02, x0 + CELL - 0.02)
	q.z = clampf(q.z, z0 + 0.02, z0 + CELL - 0.02)
	sdf(q)
	return Vector3(q.x, o_fy, q.z)


# cube corner n = x | y<<1 | z<<2; the 12 edges
const _EA := [0, 2, 4, 6, 0, 1, 4, 5, 0, 1, 2, 3]
const _EB := [1, 3, 5, 7, 2, 3, 6, 7, 4, 5, 6, 7]


## Quads for every sign-changing grid edge (from the cell at the edge's low corner); returns the
## coarse cells that are still missing a vertex the skin needs (then they're meshed and we go again).
func _emit() -> PackedInt32Array:
	tris = PackedInt32Array()
	var miss := {}
	var CX := NX / 2
	var CY := NY / 2
	for cid in _cells:
				var i := cid % NX
				var k := (cid / NX) % NY
				var j := cid / (NX * NY)
				if i < 1 or k < 1 or j < 1:
					continue
				var v0 := _fv[_ci(i, k, j)]
				for ax in 3:
					var i1 := i + (1 if ax == 0 else 0)
					var k1 := k + (1 if ax == 1 else 0)
					var j1 := j + (1 if ax == 2 else 0)
					var v1 := _fv[_ci(i1, k1, j1)]
					if v1 > 1e8 or (v0 < 0.0) == (v1 < 0.0):
						continue
					# the four cells round this edge
					var cells: Array
					if ax == 0:
						cells = [Vector3i(i, k - 1, j - 1), Vector3i(i, k, j - 1), Vector3i(i, k, j), Vector3i(i, k - 1, j)]
					elif ax == 1:
						cells = [Vector3i(i - 1, k, j - 1), Vector3i(i - 1, k, j), Vector3i(i, k, j), Vector3i(i, k, j - 1)]
					else:
						cells = [Vector3i(i - 1, k - 1, j), Vector3i(i, k - 1, j), Vector3i(i, k, j), Vector3i(i - 1, k, j)]
					var q := PackedInt32Array()
					var ok := true
					for cc in cells:
						var cell: Vector3i = cc
						var vi := _cv[(cell.z * NY + cell.y) * NX + cell.x]
						if vi < 0:
							ok = false
							miss[((cell.z / 2) * CY + cell.y / 2) * CX + cell.x / 2] = true
						q.append(vi)
					if not ok:
						continue
					# front faces (clockwise) toward the open side
					var open_dir := Vector3.ZERO
					open_dir[ax] = 1.0 if v1 < 0.0 else -1.0
					var a := verts[q[0]]
					var b := verts[q[1]]
					var c := verts[q[2]]
					var d := verts[q[3]]
					# split along the shorter diagonal, each triangle wound on its own
					var t1: Array
					if a.distance_squared_to(c) <= b.distance_squared_to(d):
						t1 = [q[0], q[1], q[2], q[0], q[2], q[3]]
					else:
						t1 = [q[0], q[1], q[3], q[1], q[2], q[3]]
					for h in 2:
						var ia: int = t1[h * 3]
						var ib: int = t1[h * 3 + 1]
						var ic: int = t1[h * 3 + 2]
						if (verts[ib] - verts[ia]).cross(verts[ic] - verts[ia]).dot(open_dir) > 0.0:
							tris.append_array(PackedInt32Array([ia, ic, ib]))
						else:
							tris.append_array(PackedInt32Array([ia, ib, ic]))
	var out := PackedInt32Array()
	for m in miss:
		if _done[m] == 0:
			out.append(m)
	return out


## Free the mesher's grids once the skin is built.
func free_grids() -> void:
	_cv = PackedInt32Array()
	_done = PackedByteArray()


# ------------------------------------------------------------------ the ray index (MeshQuery)

const QX := 108
const QY := 12
const QZ := 108
var q_tri := PackedVector3Array()     # 3 per triangle
var q_nrm := PackedVector3Array()     # face normal toward the open side
var q_start := PackedInt32Array()
var q_list := PackedInt32Array()
var hit_n := Vector3.UP
var hit_p := Vector3.ZERO


func build_query() -> void:
	var nt := tris.size() / 3
	q_tri.resize(nt * 3)
	q_nrm.resize(nt)
	var cnt := PackedInt32Array()
	cnt.resize(QX * QY * QZ + 1)
	cnt.fill(0)
	var ranges := PackedInt32Array()
	ranges.resize(nt * 6)
	for t in nt:
		var a := verts[tris[t * 3]]
		var b := verts[tris[t * 3 + 1]]
		var c := verts[tris[t * 3 + 2]]
		q_tri[t * 3] = a
		q_tri[t * 3 + 1] = b
		q_tri[t * 3 + 2] = c
		q_nrm[t] = -(b - a).cross(c - a).normalized()
		var lo := Vector3(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), minf(a.z, minf(b.z, c.z)))
		var hi := Vector3(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), maxf(a.z, maxf(b.z, c.z)))
		var x0 := clampi(floori(lo.x - GX0), 0, QX - 1)
		var x1 := clampi(floori(hi.x - GX0), 0, QX - 1)
		var y0 := clampi(floori(lo.y - GY0), 0, QY - 1)
		var y1 := clampi(floori(hi.y - GY0), 0, QY - 1)
		var z0 := clampi(floori(lo.z - GZ0), 0, QZ - 1)
		var z1 := clampi(floori(hi.z - GZ0), 0, QZ - 1)
		ranges[t * 6] = x0
		ranges[t * 6 + 1] = x1
		ranges[t * 6 + 2] = y0
		ranges[t * 6 + 3] = y1
		ranges[t * 6 + 4] = z0
		ranges[t * 6 + 5] = z1
		for z in range(z0, z1 + 1):
			for y in range(y0, y1 + 1):
				for x in range(x0, x1 + 1):
					cnt[(z * QY + y) * QX + x] += 1
	q_start.resize(QX * QY * QZ + 1)
	var run := 0
	for i in QX * QY * QZ:
		q_start[i] = run
		run += cnt[i]
	q_start[QX * QY * QZ] = run
	q_list.resize(run)
	var fill := q_start.duplicate()
	for t in nt:
		for z in range(ranges[t * 6 + 4], ranges[t * 6 + 5] + 1):
			for y in range(ranges[t * 6 + 2], ranges[t * 6 + 3] + 1):
				for x in range(ranges[t * 6], ranges[t * 6 + 1] + 1):
					var ci := (z * QY + y) * QX + x
					q_list[fill[ci]] = t
					fill[ci] += 1


## First hit of the skin on the segment a -> b: the fraction along it (or -1). Sets hit_p, hit_n.
func ray(a: Vector3, b: Vector3) -> float:
	var d := b - a
	var L := d.length()
	if L < 1e-6:
		return -1.0
	var x := floori(a.x - GX0)
	var y := floori(a.y - GY0)
	var z := floori(a.z - GZ0)
	var sx := 1 if d.x > 0.0 else -1
	var sy := 1 if d.y > 0.0 else -1
	var sz := 1 if d.z > 0.0 else -1
	var big := 1e30
	var tdx := absf(1.0 / d.x) if absf(d.x) > 1e-9 else big
	var tdy := absf(1.0 / d.y) if absf(d.y) > 1e-9 else big
	var tdz := absf(1.0 / d.z) if absf(d.z) > 1e-9 else big
	var fx := a.x - GX0 - x
	var fy := a.y - GY0 - y
	var fz := a.z - GZ0 - z
	var tmx := ((1.0 - fx) if sx > 0 else fx) * tdx if tdx < big else big
	var tmy := ((1.0 - fy) if sy > 0 else fy) * tdy if tdy < big else big
	var tmz := ((1.0 - fz) if sz > 0 else fz) * tdz if tdz < big else big
	var best := 2.0
	var bt := -1
	var guard := 0
	while guard < 400:
		guard += 1
		if x >= 0 and y >= 0 and z >= 0 and x < QX and y < QY and z < QZ:
			var ci := (z * QY + y) * QX + x
			for li in range(q_start[ci], q_start[ci + 1]):
				var t := q_list[li]
				var h = Geometry3D.segment_intersects_triangle(a, b, q_tri[t * 3], q_tri[t * 3 + 1], q_tri[t * 3 + 2])
				if h != null:
					var f := ((h as Vector3) - a).length() / L
					if f < best:
						best = f
						bt = t
		var tn := minf(tmx, minf(tmy, tmz))
		if best <= tn or tn > 1.0:
			break
		if tmx <= tmy and tmx <= tmz:
			x += sx
			tmx += tdx
		elif tmy <= tmz:
			y += sy
			tmy += tdy
		else:
			z += sz
			tmz += tdz
	if bt < 0:
		return -1.0
	hit_p = a + d * best
	hit_n = q_nrm[bt]
	return best


## Distance from o along dir to the skin (or maxd if nothing within it).
func dist(o: Vector3, dir: Vector3, maxd: float) -> float:
	var f := ray(o, o + dir * maxd)
	return maxd if f < 0.0 else f * maxd
