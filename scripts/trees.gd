extends RefCounted
## Trees, built as real meshes (the PS2 rework): a handful of variants of each
## kind are generated once and shared by every tree on a map, which places them
## with its own turn and scale.
##   pine  a tapered trunk with a flared root, whorls of drooping bough cards
##         (an alpha-cut fir spray, both sides drawn, swaying at the tips), and
##         snow lying along some of them
##   bare  a bent trunk splitting into limbs, branches and twigs, three levels
##         deep, every piece a tapered tube along a wandering curve
## Mesh heights are about 8.5 m (pine) and 6 m (bare); scale them to taste.

const PINE_VARIANTS := 6
const BARE_VARIANTS := 6

static var _pines: Array = []        # [trunk mesh, needles mesh, snow mesh]
static var _bares: Array = []        # [wood mesh]
static var _bare_dead: Array = []


static func pine(i: int) -> Array:
	if _pines.is_empty():
		for k in PINE_VARIANTS:
			_pines.append(_make_pine(9100 + k))
	return _pines[posmod(i, PINE_VARIANTS)]


static func bare(i: int, dead: bool) -> Mesh:
	return _bare_pair(i, dead)[0]


## A cheap stand-in for a bare tree's shadow: the trunk and its main limbs only,
## few sides. The full tree (hundreds of twigs) casts no shadow itself; drawn
## into the moon's shadow cascades it was the heaviest thing on the map.
static func bare_shadow(i: int, dead: bool) -> Mesh:
	return _bare_pair(i, dead)[1]


static func _bare_pair(i: int, dead: bool) -> Array:
	var arr: Array = _bare_dead if dead else _bares
	if arr.is_empty():
		for k in BARE_VARIANTS:
			arr.append(_make_bare(9300 + k + (50 if dead else 0), dead))
	return arr[posmod(i, BARE_VARIANTS)]


static var _foliage_mats := {}


static func foliage_mat(tname: String, tint: Color, sway: float = 0.05) -> ShaderMaterial:
	var key := "%s|%s|%.2f" % [tname, tint.to_html(), sway]
	if _foliage_mats.has(key):
		return _foliage_mats[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", Art.tex[tname])
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("sway", sway)
	_foliage_mats[key] = m
	return m


# ------------------------------------------------------------------ tubes

## A tapered tube along a polyline: `sides` round, radius per point. UVs: u
## round the bark in metres, v up it in metres (so bark keeps its scale).
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides: int, cap_tip: bool) -> void:
	var n := pts.size()
	var rings: Array = []
	var prev_side := Vector3.RIGHT
	var vdist := 0.0
	for i in n:
		var p: Vector3 = pts[i]
		var d: Vector3
		if i == 0:
			d = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			d = (pts[i] - pts[i - 1]).normalized()
		else:
			d = (pts[i + 1] - pts[i - 1]).normalized()
		# carry the frame along the curve so the tube doesn't twist
		var side := (prev_side - d * prev_side.dot(d))
		if side.length() < 0.01:
			side = d.cross(Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP)
		side = side.normalized()
		prev_side = side
		var up := d.cross(side).normalized()
		if i > 0:
			vdist += (pts[i] - pts[i - 1]).length()
		var ring: Array = []
		var r: float = radii[i]
		for k in sides + 1:
			var a := TAU * float(k) / sides
			var nrm := (side * cos(a) + up * sin(a))
			ring.append([p + nrm * r, nrm, Vector2(float(k) / sides * TAU * maxf(r, 0.05) * 1.6, -vdist)])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var a: Array = rings[i][k]
			var b: Array = rings[i][k + 1]
			var c: Array = rings[i + 1][k + 1]
			var dd: Array = rings[i + 1][k]
			for v in [a, c, b, a, dd, c]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
	if cap_tip:
		var tip: Vector3 = pts[n - 1]
		var last: Array = rings[n - 1]
		var dn: Vector3 = (pts[n - 1] - pts[n - 2]).normalized()
		for k in sides:
			for v in [[tip, dn, Vector2.ZERO], last[k + 1], last[k]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


## A wandering curve from `start` heading `dir` for `length`, in `segs` steps,
## bending by `bend` per step and sagging (or lifting) by `droop`.
static func _curve(r: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, segs: int, bend: float, droop: float) -> Array:
	var pts: Array = [start]
	var d := dir.normalized()
	var p := start
	for i in segs:
		d = (d + Vector3(r.randf_range(-bend, bend), r.randf_range(-bend, bend) - droop, r.randf_range(-bend, bend))).normalized()
		p += d * (length / segs)
		pts.append(p)
	return pts


# ------------------------------------------------------------------ pine

static func _make_pine(seed_v: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var h := 8.5 * r.randf_range(0.92, 1.08)
	var rb := 0.24 * r.randf_range(0.85, 1.15)
	# the trunk: flared at the root, tapering to a whip at the top, a slight lean
	var tr := SurfaceTool.new()
	tr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector3(r.randf_range(-0.03, 0.03), 1.0, r.randf_range(-0.03, 0.03)).normalized()
	var pts: Array = []
	var radii: Array = []
	for i in 9:
		var t := float(i) / 8.0
		pts.append(lean * h * t + Vector3(sin(t * 7.0 + seed_v) * 0.03, 0, cos(t * 5.0 + seed_v) * 0.03) - Vector3.UP * (0.15 if i == 0 else 0.0))
		radii.append(rb * (1.0 - t * 0.93) * (1.7 if i == 0 else (1.15 if i == 1 else 1.0)))
	_tube(tr, pts, radii, 12, true)
	# a few roots spreading into the ground
	for k in 4:
		var a := TAU * k / 4.0 + r.randf_range(-0.4, 0.4)
		var rd := Vector3(cos(a), -0.35, sin(a))
		_tube(tr, _curve(r, Vector3(cos(a) * rb * 0.6, 0.18, sin(a) * rb * 0.6), rd + Vector3.DOWN * 0.25, 0.7, 3, 0.08, 0.15), [rb * 0.5, rb * 0.35, rb * 0.2, rb * 0.08], 6, true)
	# boughs: whorls up the trunk, long and drooping low down, short and lifted at the top
	var nd := SurfaceTool.new()
	nd.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sn := SurfaceTool.new()
	sn.begin(Mesh.PRIMITIVE_TRIANGLES)
	var whorls := r.randi_range(14, 16)
	for w in whorls:
		var t := float(w) / (whorls - 1)
		var y := h * lerpf(0.2, 0.96, pow(t, 0.92))
		var L := lerpf(3.0, 0.5, pow(t, 0.85)) * r.randf_range(0.85, 1.12)
		var count := r.randi_range(6, 7) if t < 0.85 else 4
		var a0 := r.randf() * TAU
		for b in count:
			var a := a0 + TAU * b / count + r.randf_range(-0.25, 0.25)
			var droop := lerpf(0.55, -0.15, t) + r.randf_range(-0.08, 0.08)
			var bl := L * r.randf_range(0.85, 1.1)
			_bough(nd, r, lean * y, a, bl, droop, 1.0, 0.0)
			if t < 0.6:
				_bough(nd, r, lean * y - Vector3.UP * 0.08, a, bl * 0.9, droop + 0.05, 0.8, 0.9 * (1.0 if b % 2 == 0 else -1.0))   # a crossed card under it: volume
			if r.randf() < 0.35:
				_bough(sn, r, lean * y + Vector3.UP * 0.06, a + r.randf_range(-0.05, 0.05), bl * r.randf_range(0.6, 0.85), droop - 0.04, 0.85, 0.0)
	# the leader: crossed cards standing up at the very top
	for k in 2:
		_card(nd, lean * h * 0.95, Vector3.UP, Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5)), 0.9, 0.35, 0.3)
	tr.generate_tangents()
	return [tr.commit(), nd.commit(), sn.commit()]


## One bough: a card out from the trunk at angle `a`, bending down along its
## length by `droop` (two segments, so it curves), widest past the middle.
static func _bough(st: SurfaceTool, r: RandomNumberGenerator, at: Vector3, a: float, L: float, droop: float, wscale: float, roll_a: float) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-out.z, 0, out.x).rotated(out, roll_a)
	var w := L * 0.95 * wscale
	var rows := [[0.0, 0.18, 0.0], [0.5, 1.0, droop * 0.35], [1.0, 0.55, droop]]
	var verts: Array = []
	for row in rows:
		var f: float = row[0]
		var p := at + out * (0.12 + L * f) - Vector3.UP * (row[2] as float) * L * 0.5
		var hw: float = w * 0.5 * (row[1] as float)
		# tilt the card a little across, so it isn't a flat plank
		var roll := side * hw
		var lift := Vector3.UP * hw * 0.12 * cos(roll_a)
		verts.append([p - roll + lift, Vector2(0.0, f), f])
		verts.append([p + roll + lift, Vector2(1.0, f), f])
	var nrm := (Vector3.UP * 0.85 + out * 0.4).normalized()
	for i in 2:
		var a0: Array = verts[i * 2]
		var b0: Array = verts[i * 2 + 1]
		var a1: Array = verts[i * 2 + 2]
		var b1: Array = verts[i * 2 + 3]
		for v in [a0, a1, b0, b0, a1, b1]:
			st.set_color(Color(v[2], 0, 0))
			st.set_normal(nrm)
			st.set_uv(v[1])
			st.add_vertex(v[0])


static func _card(st: SurfaceTool, base: Vector3, up: Vector3, side: Vector3, L: float, w: float, sway: float) -> void:
	var a := base - side * w * 0.5
	var b := base + side * w * 0.5
	var c := b + up * L
	var d := a + up * L
	var nrm := side.cross(up).normalized()
	for v in [[a, Vector2(0, 0), 0.0], [d, Vector2(0, 1), sway], [b, Vector2(1, 0), 0.0], [b, Vector2(1, 0), 0.0], [d, Vector2(0, 1), sway], [c, Vector2(1, 1), sway]]:
		st.set_color(Color(v[2], 0, 0))
		st.set_normal(nrm)
		st.set_uv(v[1])
		st.add_vertex(v[0])


# ------------------------------------------------------------------ bare trees

static func _make_bare(seed_v: int, dead: bool) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sh := SurfaceTool.new()
	sh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 6.0 * r.randf_range(0.85, 1.1)
	var rb := 0.22 * r.randf_range(0.85, 1.15)
	var trunk := _curve(r, Vector3.DOWN * 0.15, Vector3(r.randf_range(-0.1, 0.1), 1.0, r.randf_range(-0.1, 0.1)), h, 5, 0.07, 0.0)
	var radii: Array = []
	for i in trunk.size():
		var t := float(i) / (trunk.size() - 1)
		radii.append(rb * (1.0 - t * 0.85) * (1.6 if i == 0 else 1.0))
	_tube(st, trunk, radii, 9, true)
	_tube(sh, trunk, radii, 5, true)
	# roots
	for k in 4:
		var a := TAU * k / 4.0 + r.randf_range(-0.4, 0.4)
		_tube(st, _curve(r, Vector3(cos(a) * rb * 0.6, 0.18, sin(a) * rb * 0.6), Vector3(cos(a), -0.65, sin(a)), 0.65, 2, 0.08, 0.15), [rb * 0.45, rb * 0.25, rb * 0.06], 4, true)
	# limbs off the upper trunk, each splitting into branches, then twigs
	var limbs := r.randi_range(3, 5) if not dead else r.randi_range(2, 3)
	for l in limbs:
		var t := r.randf_range(0.3, 0.85)
		var idx := int(t * (trunk.size() - 1))
		var at: Vector3 = trunk[idx]
		var a := r.randf() * TAU
		var dir := Vector3(cos(a), r.randf_range(0.5, 1.1), sin(a))
		_branch(st, r, at, dir, h * r.randf_range(0.32, 0.45), rb * (1.0 - t * 0.85) * 0.6, 0, dead, sh)
	return [st.commit(), sh.commit()]


static func _branch(st: SurfaceTool, r: RandomNumberGenerator, at: Vector3, dir: Vector3, L: float, rad: float, level: int, dead: bool, sh: SurfaceTool = null) -> void:
	var segs := 3 if level < 2 else 2
	var pts := _curve(r, at, dir, L, segs, 0.18 + level * 0.06, -0.04 if level == 0 else 0.02)
	var radii: Array = []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		radii.append(maxf(rad * (1.0 - t * 0.75), 0.008))
	_tube(st, pts, radii, 6 if level == 0 else (4 if level == 1 else 3), level == 0)
	if sh != null and level == 0:
		_tube(sh, pts, radii, 3, false)
	if level >= 2 or (dead and level >= 1):
		return
	var kids := r.randi_range(2, 4)
	for k in kids:
		var t := r.randf_range(0.35, 0.95)
		var idx := clampi(int(t * (pts.size() - 1)), 1, pts.size() - 1)
		var base: Vector3 = pts[idx]
		var fwd: Vector3 = (pts[idx] - pts[idx - 1]).normalized()
		var off := Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 0.8), r.randf_range(-1, 1))
		_branch(st, r, base, (fwd + off * 0.9).normalized(), L * r.randf_range(0.45, 0.65), (radii[idx] as float) * 0.65, level + 1, dead, sh if level == 0 else null)
