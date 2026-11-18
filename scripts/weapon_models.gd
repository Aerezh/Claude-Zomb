extends RefCounted

const ZMeshLib = preload("res://scripts/zmesh.gd")
## Low-poly gun models built from boxes and 6-sided tubes. Used for the
## first-person viewmodel (with arms) and for the display guns in the shop crate.
## Model space: -Z forward, origin near the trigger.

const VM_LAYER := 2


static var _bev_cache := {}
static var _round_cache := {}


## Wood and polymer furniture (stocks, grips, handguards) gets the rounded bar.
static func _is_furniture(m: Material) -> bool:
	if not (m is ShaderMaterial):
		return false
	var t = (m as ShaderMaterial).get_shader_parameter("albedo_tex")
	return t != null and (t == Art.tex.get("gunwood") or t == Art.tex.get("wood") or t == Art.tex.get("darkwood") or t == Art.tex.get("polymer"))


## A bar with a rounded-rectangle section (corners radiused, smooth-shaded)
## run along the box's longest side: furniture that looks moulded or sanded
## rather than sawn. `taper` scales the section's height at the near (-) end,
## so a stock can grow toward its butt. Cached.
static func round_mesh(size: Vector3, taper: float = 1.0) -> Mesh:
	var key := "%.4f,%.4f,%.4f,%.2f" % [size.x, size.y, size.z, taper]
	if _round_cache.has(key):
		return _round_cache[key]
	var axis := 2
	if size.x >= size.y and size.x >= size.z:
		axis = 0
	elif size.y >= size.x and size.y >= size.z:
		axis = 1
	var dims := [size.x, size.y, size.z]
	var u_ax := (axis + 1) % 3
	var v_ax := (axis + 2) % 3
	var a: float = dims[u_ax] * 0.5
	var b: float = dims[v_ax] * 0.5
	var hl: float = dims[axis] * 0.5
	var rc: float = minf(a, b) * 0.6
	# the section: four quarter-circles joined up, 4 steps per corner
	var sect: Array = []          # [point, normal]
	var corners := [Vector2(a - rc, b - rc), Vector2(-(a - rc), b - rc), Vector2(-(a - rc), -(b - rc)), Vector2(a - rc, -(b - rc))]
	for ci in 4:
		for k in 5:
			var ang := PI * 0.5 * ci + PI * 0.5 * float(k) / 4.0
			var n := Vector2(cos(ang), sin(ang))
			sect.append([corners[ci] + n * rc, n])
	var to3 := func(p: Vector2, l: float) -> Vector3:
		var v := Vector3.ZERO
		v[u_ax] = p.x
		v[v_ax] = p.y
		v[axis] = l
		return v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends := [[-hl, Vector2(1.0, taper) if v_ax == 1 else (Vector2(taper, 1.0) if u_ax == 1 else Vector2(1.0, taper))], [hl, Vector2.ONE]]
	var ns := sect.size()
	var ring := func(e: Array, i: int) -> Vector3:
		var p: Vector2 = sect[i % ns][0]
		var sc: Vector2 = e[1]
		return to3.call(Vector2(p.x * sc.x, p.y * sc.y), e[0])
	var uvp := func(q: Vector3) -> Vector2:
		return Vector2(q[axis], q[v_ax] + q[u_ax]) * 4.0
	for i in ns:
		var n0: Vector2 = sect[i][0 + 1]
		var n1: Vector2 = sect[(i + 1) % ns][1]
		var p00: Vector3 = ring.call(ends[0], i)
		var p01: Vector3 = ring.call(ends[0], i + 1)
		var p10: Vector3 = ring.call(ends[1], i)
		var p11: Vector3 = ring.call(ends[1], i + 1)
		var N0: Vector3 = to3.call(n0, 0.0)
		var N1: Vector3 = to3.call(n1, 0.0)
		for v in [[p00, N0], [p11, N1], [p01, N1], [p00, N0], [p10, N0], [p11, N1]]:
			st.set_normal(v[1])
			st.set_uv(uvp.call(v[0]))
			st.add_vertex(v[0])
	# end caps (flat), wound to face outward
	for e in ends:
		var c: Vector3 = to3.call(Vector2.ZERO, e[0])
		var dn: Vector3 = to3.call(Vector2.ZERO, signf(e[0]))
		for i in ns:
			var p0: Vector3 = ring.call(e, i)
			var p1: Vector3 = ring.call(e, i + 1)
			var tri := [c, p0, p1]
			if (p0 - c).cross(p1 - c).dot(dn) > 0.0:
				tri = [c, p1, p0]
			for q in tri:
				st.set_normal(dn)
				st.set_uv(uvp.call(q))
				st.add_vertex(q)
	var m := st.commit()
	_round_cache[key] = m
	return m


## A box with its four long edges chamfered: an eight-sided bar running along
## its longest side. Gun parts built from these read as machined and moulded
## shapes instead of raw blocks, while staying low-poly. Cached by size.
static func bevel_mesh(size: Vector3) -> Mesh:
	var key := "%.4f,%.4f,%.4f" % [size.x, size.y, size.z]
	if _bev_cache.has(key):
		return _bev_cache[key]
	# extrude along the longest axis; the other two make the octagonal section
	var axis := 2
	if size.x >= size.y and size.x >= size.z:
		axis = 0
	elif size.y >= size.x and size.y >= size.z:
		axis = 1
	var dims := [size.x, size.y, size.z]
	var u_ax := (axis + 1) % 3
	var v_ax := (axis + 2) % 3
	var a: float = dims[u_ax] * 0.5
	var b: float = dims[v_ax] * 0.5
	var half_l: float = dims[axis] * 0.5
	var c: float = minf(minf(a, b) * 0.55, 0.012)      # chamfer: a good bite, but never more than 12 mm
	var ring := [Vector2(a - c, b), Vector2(a, b - c), Vector2(a, -(b - c)), Vector2(a - c, -b),
		Vector2(-(a - c), -b), Vector2(-a, -(b - c)), Vector2(-a, b - c), Vector2(-(a - c), b)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to3 := func(uv: Vector2, l: float) -> Vector3:
		var v := Vector3.ZERO
		v[u_ax] = uv.x
		v[v_ax] = uv.y
		v[axis] = l
		return v
	var add_tri := func(p0: Vector3, p1: Vector3, p2: Vector3) -> void:
		var n := (p2 - p0).cross(p1 - p0).normalized()
		for q in [p0, p1, p2]:
			st.set_normal(n)
			st.add_vertex(q)
	for i in 8:
		var j := (i + 1) % 8
		var p0: Vector3 = to3.call(ring[i], -half_l)
		var p1: Vector3 = to3.call(ring[j], -half_l)
		var p2: Vector3 = to3.call(ring[j], half_l)
		var p3: Vector3 = to3.call(ring[i], half_l)
		add_tri.call(p0, p1, p2)
		add_tri.call(p0, p2, p3)
	for i in range(1, 7):
		add_tri.call(to3.call(ring[0], half_l), to3.call(ring[i], half_l), to3.call(ring[i + 1], half_l))
		add_tri.call(to3.call(ring[0], -half_l), to3.call(ring[i + 1], -half_l), to3.call(ring[i], -half_l))
	var m := st.commit()
	_bev_cache[key] = m
	return m


static func part(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, taper: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if minf(size.x, minf(size.y, size.z)) >= 0.009 and (taper != 1.0 or _is_furniture(material)):
		mi.mesh = round_mesh(size, taper)     # wood and polymer: moulded, soft-edged (PS2)
	elif minf(size.x, minf(size.y, size.z)) >= 0.009:
		mi.mesh = bevel_mesh(size)
	else:
		var bm := BoxMesh.new()      # tiny bits (sight dots, serrations) stay plain boxes
		bm.size = size
		mi.mesh = bm
	mi.set_meta("size", size)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	parent.add_child(mi)
	mi.position = pos
	mi.rotation = rot
	return mi


## A rounded part for hands (PS2 look): a smooth ellipsoid filling the same
## box, so fingers and palms read soft instead of as little bricks.
static var _blob_mesh: SphereMesh


static func blob(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if _blob_mesh == null:
		_blob_mesh = SphereMesh.new()
		_blob_mesh.radius = 0.5
		_blob_mesh.height = 1.0
		_blob_mesh.radial_segments = 14
		_blob_mesh.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = _blob_mesh
	mi.set_meta("size", size)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	parent.add_child(mi)
	mi.position = pos
	mi.rotation = rot
	mi.scale = size * 1.18          # an ellipsoid is slimmer than its box: fill it out
	return mi


static func tube(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material, r2: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius if r2 < 0.0 else r2
	cm.height = length
	cm.radial_segments = Game.segs(6)
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	parent.add_child(mi)
	mi.position = pos
	mi.rotation.x = PI * 0.5
	return mi


static func node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n


## A muzzle flash: a star core facing the camera plus two crossed petals
## stretched forward along the barrel. Randomised every shot by the rig.
static func flash(muzzle: Node3D, size: float) -> Node3D:
	var f := Node3D.new()
	muzzle.add_child(f)
	var core := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	core.mesh = q
	core.material_override = Art.flash_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.layers = VM_LAYER
	core.name = "core"
	f.add_child(core)
	for i in 2:
		var mi := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(size * 0.55, size * 2.2)
		mi.mesh = pq
		mi.material_override = Art.flash_petal_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = VM_LAYER
		mi.name = "petal%d" % i
		f.add_child(mi)
		mi.rotation = Vector3(PI * 0.5, 0, PI * 0.5 * i)
		mi.position.z = -size * 0.9
	f.visible = false
	return f


## A tapered segment (low-poly cylinder) running from `a` to `b`.
static func seg(parent: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, material: Material, segs: int = 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rb
	cm.bottom_radius = ra
	cm.height = a.distance_to(b)
	cm.radial_segments = Game.segs(segs)
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	parent.add_child(mi)
	var y := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
	return mi


## First-person hands: fingerless leather gloves wrapped around the grip,
## knuckles, fingertips, thumb, tapered forearms, sleeves and a glowing watch.
## Where the hands hold this gun (kept on the gun's root for third-person
## bodies), and the first-person arms when the gun is in your own hands.
## `rake`: how far the pistol grip slopes back (rad); the hands tilt with it so the
## fingers follow the front strap instead of hanging straight down off it.
## How the support hand holds the gun (from shooting guides):
##   "cclamp"   a rifle's handguard, far out along it, wrapped from the side,
##              the thumb over the top, the forearm coming in from below and
##              outside with the elbow bent and down (an extended C-clamp)
##   "cradle"   under a fore-end or pump, palm up, the fingers up its sides
##   "thumbs"   a pistol, thumbs forward: the support hand fills the open side
##              of the grip a little ahead of the shooting hand, its fingers
##              wrapped over the shooting fingers and pressed up under the
##              trigger guard, the wrist canted down and locked
##   "revolver" the same, but a touch lower and further back (the support
##              thumb stays clear of the gap at the front of the cylinder)
static func hands(with_arms: bool, root: Node3D, right: Vector3, left: Vector3, pistol: bool = false, rake: float = 0.0, support: String = "") -> Node3D:
	root.set_meta("rh_pos", right)
	root.set_meta("lh_pos", left)
	root.set_meta("pistol", pistol)
	root.set_meta("rake", rake)
	if support == "":
		support = "thumbs" if pistol else "cradle"
	return arms(root, right, left, pistol, rake, support) if with_arms else null


static func arms(root: Node3D, right: Vector3, left: Vector3, pistol: bool = false, rake: float = 0.0, support: String = "cradle") -> Node3D:
	# The player's own forearms and hands: the survivor's modelled hands (fingers
	# curled into a grip, from tools/zbuild like everyone else), in the field
	# jacket's sleeves, each turned so its fist closes round the handle at its
	# spot: the right round the pistol grip, the left round the fore-end (or, on
	# a pistol, round the right hand). A watch on the left wrist.
	var gr: float = rake if rake != 0.0 else 0.26           # rifle pistol grips rake back a little too
	var grip_up := Vector3(0, cos(gr), -sin(gr))
	# where the support hand's fist closes: found from the gun itself (before any hand exists)
	var fore_off := Vector3(0, -0.026, 0)
	var front_grip: float = root.get_meta("front_grip", -1.0)
	var sec := {}
	if not pistol and front_grip < 0.0:
		sec = _foreend_section(root, left)
		if support == "cclamp" and sec["left"] < INF:
			# wrapped round the left side and under: the fist's centre just inside the
			# handguard's lower left quarter, so the palm and fingers hug its side and belly
			var mid: float = (float(sec["bottom"]) + float(sec["top"])) * 0.5
			fore_off = Vector3(float(sec["left"]) + 0.017 - left.x, lerpf(mid, float(sec["bottom"]), 0.35) - left.y, 0)
		elif sec["bottom"] < INF:
			# the palm flat against the underside: the fist's centre sits inside the fore-end, a palm's depth up
			fore_off = Vector3(0.004, float(sec["bottom"]) + 0.019 - left.y, 0)
	# the gun's surface round both hands, for the fingers to close on (built before any hand exists)
	# (only sampled if a hold isn't already solved: see _grid())
	var grid := {"lazy": [root, [right, left + fore_off, right + Vector3(-0.024, -0.01, -0.02)], 0.13]}
	var rh := node(root, right)
	root.set_meta("rh_node", rh)          # (the rig's reloads move it: a thumb on a release, a hand off the grip)
	# the trigger's face, where the index finger's pad rests (model space keeps the origin at the trigger)
	var trig: Vector3 = root.get_meta("trigger", Vector3(0.0, -0.014, 0.004))
	# the forearm runs across the handle (a wrist held straight behind the grip), not along it
	var rt: Transform3D
	if pistol:
		# thumbs forward: the shooting thumb high on the frame's left side, pointing at the target
		rt = _real_hand(rh, "r", Vector3.ZERO, grip_up, Vector3(-0.2, 0.05, -1.0), "pistol",
			[[2, trig - right, 0.75, 1.0, 0.5], [1, Vector3(-0.027, trig.y + 0.017, trig.z - 0.006) - right, 1.0, 0.15, 0.1]], grid)   # resting on the support thumb
	else:
		rt = _real_hand(rh, "r", Vector3.ZERO, grip_up, Vector3(-0.25, 0.12, -1.0), "rifle", [[2, trig - right, 0.75, 1.0, 0.5]], grid, {}, trig.y + 0.007)
	rh.set_meta("elbow", rt.origin)
	var lh := node(root, left)
	var lt: Transform3D
	if pistol:
		# thumbs forward: the support hand on the open (left) side of the grip, just ahead of
		# and a little below the shooting hand, its fingers over the shooting fingers and up
		# under the trigger guard; its wrist canted down (the axis tipped forward), the forearm
		# reaching in from the left toward the target
		var cant := 0.35 if support == "thumbs" else 0.2
		var sup_up := Vector3(0, cos(gr + cant), -sin(gr + cant))
		var at := Vector3(-0.024, -0.008, -0.02) if support == "thumbs" else Vector3(-0.024, -0.016, -0.012)
		_add_hand_to_grid(grid, rh)        # the support fingers wrap over the shooting fingers
		# its palm flat on the grip's left panel (the heel filling the gap the shooting hand
		# leaves), the knuckles at the front-left corner just under the guard, the fingers
		# angled down across the front of the shooting fingers; the forearm comes up from
		# below-left and the wrist is canted down; the thumb runs forward along the frame
		var pdown := 0.3 if support == "thumbs" else 0.4
		var palm := {"knuckle": right + Vector3(-0.034, -0.001 - 0.02 * cos(gr), -0.042) - left,
			"n": Vector3(1.0, 0.0, 0.12), "along": Vector3(0.0, -pdown, -1.0), "fore": Vector3(0.5, 0.35, -0.8)}
		lt = _real_hand(lh, "l", (right - left) + at, -sup_up, Vector3(0.42, 0.1, -1.0), "support",
			[[1, Vector3(-0.025, trig.y + 0.004, trig.z - 0.05) - left, 1.0, 0.05, 0.0]], grid, palm)     # its thumb forward under the other   # (the left hand's data runs the other way)
	elif front_grip >= 0.0:
		# a vertical front grip (the RPG's): held like a pistol grip
		lt = _real_hand(lh, "l", Vector3.ZERO, -Vector3(0, cos(front_grip), -sin(front_grip)), Vector3(0.55, 0.35, -0.8), "grip", [], grid)
	elif support == "underhand" and sec.get("bottom", INF) < INF:
		# palm up under the handguard, about halfway along it: the knuckles along its
		# bottom-right edge, the fingers curled up its right side to near the top, the thumb
		# along the left side; the forearm comes up steeply from below (the elbow tucked
		# under the gun) and the wrist bends to suit
		var half: float = maxf(-float(sec["left"]), 0.012)
		var bot: float = sec["bottom"]
		# (the knuckles tucked in under the right edge and the fingers angled forward and up its side, so
		# they curl round it and stop short of the top instead of standing straight up it)
		var palm := {"knuckle": Vector3(half * 0.55, bot - 0.008, left.z) - left,
			"n": Vector3(-0.2, 1.0, 0.0), "along": Vector3(0.8, 0.45, -0.55), "fore": Vector3(0.2, 0.9, -0.4)}
		lt = _real_hand(lh, "l", fore_off, Vector3(0, 0, 1), Vector3(0.05, 0.9, -0.42), "underhand",
			[[1, Vector3(-half - 0.004, bot + 0.012, left.z - 0.06) - left, 1.0, 0.1, 0.05]], grid, palm)
	elif support == "cclamp":
		# extended C-clamp: the forearm comes in from below and outside, angled forward along
		# the handguard (the elbow bent and down, not locked), so the fist wraps the side with
		# the thumb over the top
		lt = _real_hand(lh, "l", fore_off, Vector3(0, 0, 1), Vector3(0.5, 0.62, -0.6), "cclamp",
			[[1, Vector3((float(sec["left"]) + 0.008 if sec["left"] < INF else left.x) - left.x, (float(sec["top"]) if sec["top"] > -INF else left.y + 0.03) - 0.002 - left.y, -0.08), 1.0, 0.1, 0.05]], grid)   # the thumb along the top edge, pointing at the target
	else:
		# under the fore-end: the fist closes on its lower edge, fingers up the side, forearm rising from below
		lt = _real_hand(lh, "l", fore_off, Vector3(0, 0, 1), Vector3(0.05, 0.9, -0.42), "cradle", [], grid)
	# wristwatch with a faint green face, on the left wrist
	var wd: Dictionary = _hand_data("l")
	var wp: Vector3 = lt * ((wd["wrist"] as Vector3) * 0.94)
	var wdir: Vector3 = (lt.basis * (wd["wrist"] as Vector3)).normalized()
	var watch := seg(lh, wp - wdir * 0.012, wp + wdir * 0.012, 0.031, 0.031, Art.mat("blued", Color.WHITE, 2, 1.2), 12)
	watch.name = "watch"
	lh.set_meta("elbow", lt.origin)          # where the forearm runs to (for the rig's arm constraint)
	return lh


## The cross-section of whatever the support hand holds, at its spot: bottom,
## top and left side (the side the hand comes from), from the gun's own parts or
## (a gun built in one piece in Blender) its vertices. INF where there's nothing.
static func _foreend_section(root: Node3D, at: Vector3) -> Dictionary:
	var lo := INF
	var hi := -INF
	var lft := INF
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var bb: AABB = xf * m.get_aabb()
		if at.z < bb.position.z or at.z > bb.end.z or absf(bb.get_center().x) > 0.05:
			continue
		if bb.size.z > 0.4:
			var vs: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var w: Vector3 = xf * v
				if absf(w.z - at.z) < 0.012 and absf(w.x) < 0.05 and w.y > at.y - 0.06 and w.y < at.y + 0.08:
					lo = minf(lo, w.y)
					hi = maxf(hi, w.y)
					lft = minf(lft, w.x)
			continue
		if bb.end.y <= at.y or bb.position.y < at.y - 0.06 or bb.position.y > at.y + 0.1 or bb.size.y > 0.2:
			continue
		lo = minf(lo, bb.position.y)
		hi = maxf(hi, bb.end.y)
		lft = minf(lft, bb.position.x)
	return {"bottom": lo, "top": hi, "left": lft}


## The survivor's hand data, relative to the forearm pivot (the elbow): wrist,
## fist centre, and the handle axis through the fist (little finger to index).
static var _hd_cache := {}


static func _hand_data(sd: String) -> Dictionary:
	if _hd_cache.has(sd):
		return _hd_cache[sd]
	var meta: Dictionary = ZMeshLib.load_type("survivor")["meta"]
	var fp: Vector3 = ZMeshLib.pivot_rest(meta, "fore_" + sd)
	var ap: Vector3 = ZMeshLib.pivot_rest(meta, "arm_" + sd)
	var h: Dictionary = meta["hand_" + sd]
	var d := {"wrist": Vector3(h["wrist"][0], h["wrist"][1], h["wrist"][2]) - fp,
		"fist": Vector3(h["fist"][0], h["fist"][1], h["fist"][2]) - fp,
		"axis": Vector3(h["axis"][0], h["axis"][1], h["axis"][2]).normalized(),
		"upper": ap - fp}
	_hd_cache[sd] = d
	return d


static func _frame(e: Vector3, a: Vector3) -> Basis:
	var x := e.normalized()
	var y := (a - x * a.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## One real forearm and hand under `parent`: the fist centre at `fist_at`, the
## handle axis along `axis_to`, the forearm running elbow -> wrist along `fore_dir`.
## Returns where the forearm's own space sits (elbow at its origin).
static func _real_hand(parent: Node3D, sd: String, fist_at: Vector3, axis_to: Vector3, fore_dir: Vector3, pose: String = "grip", aims: Array = [], grid: Dictionary = {}, palm: Dictionary = {}, knuckle_y: float = INF) -> Transform3D:
	var hd := _hand_data(sd)
	var src := _frame(hd["wrist"], hd["axis"])
	var dst := _frame(fore_dir, axis_to)
	var rot := dst * src.inverse()
	var xf := Transform3D(rot, fist_at - rot * (hd["fist"] as Vector3))
	var wrist := Quaternion.IDENTITY
	if not palm.is_empty() and not _hand_rig(sd).is_empty():
		var pl := _palm_xf(sd, palm["knuckle"], palm["n"], palm["along"], palm["fore"])
		xf = pl[0]
		wrist = pl[1]
	# the hand itself: rigged (finger bones), posed for this hold
	# a shooting hand slides down its grip until the index knuckle is level with the
	# trigger (`knuckle_y`, the gun's space): the finger then runs straight through the
	# guard to it, and the back of the hand stays clear of the receiver and the stock
	if knuckle_y < INF and not _hand_rig(sd).is_empty():
		var kn: Vector3 = parent.transform * xf * (_hand_rig(sd)["heads"]["f2_1"] as Vector3)
		var up := axis_to.normalized()
		if kn.y > knuckle_y and up.y > 0.3:
			xf.origin -= up * minf((kn.y - knuckle_y) / up.y, 0.035)
	var skel := _rigged_hand(parent, sd, xf, pose)
	if skel != null:
		skel.set_bone_pose_rotation(skel.find_bone("hand"), wrist)
		parent.set_meta("hand_skel", skel)
		var key := "%s:%s:%s" % [_build_model, sd, pose]
		_load_holds()
		if _hold_cache.has(key):
			_set_hold(skel, _hold_cache[key])
			xf.origin += _hold_cache.get(key + ":seat", Vector3.ZERO)
			skel.transform = xf
		else:
			if not grid.is_empty():
				# (a shooting hand barely moves: its web stays hard up against the backstrap)
				var seat := _seat_hand(skel, parent.transform * xf, _grid(grid), 0.008 if sd == "r" else 0.025)
				xf.origin += seat
				skel.transform = xf
				_hold_cache[key + ":seat"] = seat
			# digits placed on something: [finger, target (the parent's space), pad, middle bend, tip bend]
			var aimed := []
			for a in aims:
				aim_digit(skel, int(a[0]), xf.affine_inverse() * (a[1] as Vector3), float(a[2]), float(a[3]), float(a[4]))
				aimed.append(int(a[0]))
			# the rest close on whatever they hold until they touch it
			if not grid.is_empty():
				for f in range(1, 6):
					if not aimed.has(f):
						_wrap_digit(skel, f, parent.transform * xf, _grid(grid), HAND_POSES.get(pose, HAND_POSES["grip"])[f])
			var hold := []
			for b in HAND_BONES_F:
				hold.append(skel.get_bone_pose_rotation(skel.find_bone(b)))
			if _build_model != "":
				_hold_cache[key] = hold
			_set_hold(skel, hold)
	for spec in [["fore_" + sd, "", ZMeshLib.material("live")], ["fore_" + sd, "jacket", ZMeshLib.skin_for(Color(0.95, 0.95, 0.9), "cloth_camo")]]:
		if spec[1] == "" and skel != null:
			continue
		var pm: ArrayMesh = ZMeshLib.piece("survivor", spec[0], spec[1])
		if pm == null or pm.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = spec[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = VM_LAYER
		parent.add_child(mi)
		# the upper arm carries straight on past the elbow (its piece sits in its own pivot space)
		mi.transform = xf if (spec[0] as String).begins_with("fore") else xf * Transform3D(Basis(), hd["upper"])
	return xf


## ---- rigged hands (tools/zbuild/mh_build.py export_hands -> survivor_hands.json):
## the survivor's forearm and open hand, skinned to a forearm, a hand and three
## bones a finger with MakeHuman's own weights. Each finger bone bends about its
## own flex axis; the angles below are fractions of nothing: radians per joint
## (knuckle, middle, tip), thumb first. "grip" is the fist the hands always made.
const HAND_POSES := {
	# a closed fist round a handle
	"grip": {1: [0.35, 0.45, 0.4], 2: [0.85, 1.0, 0.6], 3: [1.15, 1.35, 0.85], 4: [1.2, 1.4, 0.9], 5: [1.25, 1.4, 0.9]},
	# a rifle's pistol grip: the thumb round the grip, the index out of it and its pad on the trigger
	"rifle": {1: [0.4, 0.5, 0.45], 2: [0.3, 0.75, 0.45], 3: [1.15, 1.35, 0.85], 4: [1.2, 1.4, 0.9], 5: [1.25, 1.4, 0.9]},
	# a pistol, thumbs forward: the shooting thumb high along the frame's left side, pointing at the target
	"pistol": {1: [0.05, 0.05, 0.0], 2: [0.3, 0.75, 0.45], 3: [1.15, 1.35, 0.85], 4: [1.2, 1.4, 0.9], 5: [1.25, 1.4, 0.9]},
	# the support hand on a pistol: fingers wrapped over the shooting fingers, thumb forward under the other
	"support": {1: [-0.05, 0.0, 0.0], 2: [0.8, 0.95, 0.55], 3: [0.95, 1.15, 0.7], 4: [1.0, 1.2, 0.75], 5: [1.05, 1.2, 0.75]},
	# extended C-clamp: fingers round the handguard's side and belly, the thumb straight over the top
	"cclamp": {1: [-0.1, 0.0, 0.05], 2: [0.95, 1.15, 0.75], 3: [1.15, 1.4, 0.9], 4: [1.2, 1.45, 0.95], 5: [1.25, 1.45, 0.95]},
	# cradling a fore-end or pump: palm up, the fingers half closed up its side
	"cradle": {1: [0.15, 0.2, 0.2], 2: [0.6, 0.7, 0.45], 3: [0.7, 0.8, 0.5], 4: [0.75, 0.85, 0.55], 5: [0.8, 0.85, 0.55]},
	# underhand on a handguard: palm up, the fingers curled round its right side, tips short of the top
	"underhand": {1: [0.15, 0.2, 0.2], 2: [0.7, 0.85, 0.75], 3: [0.75, 0.9, 0.75], 4: [0.8, 0.9, 0.75], 5: [0.85, 0.9, 0.75]},
	# reaching for a magazine or a round: open, relaxed
	"open": {1: [0.1, 0.1, 0.1], 2: [0.2, 0.25, 0.15], 3: [0.25, 0.3, 0.2], 4: [0.3, 0.35, 0.2], 5: [0.35, 0.35, 0.2]},
}

static var _hr_cache := {}
static var _hold_cache := {}          # model:side:pose -> the finger bones' rotations, solved once
static var _build_model := ""
const HAND_BONES_F: Array[String] = ["f1_1", "f1_2", "f1_3", "f2_1", "f2_2", "f2_3", "f3_1", "f3_2", "f3_3", "f4_1", "f4_2", "f4_3", "f5_1", "f5_2", "f5_3"]
# finger thickness about each bone's line (m): thumb, then the fingers; pressed in a little (flesh gives)
const DIGIT_R := [[0.0105, 0.0095, 0.0085], [0.0092, 0.0082, 0.0072]]
const PRESS := 0.85
const CELL := 0.01


## Points over the gun's surface within `radius` of any of `centers` (the gun's space),
## about 5 mm apart, in a hash grid of CELL cubes: Vector4(x, y, z, extra radius).
static func _surface_grid(root: Node3D, centers: Array, radius: float) -> Dictionary:
	var grid := {}
	_seen.clear()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		var shown := true
		while n != null and n != root:
			shown = shown and (n as Node3D).visible
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		if not shown:
			continue
		var bb: AABB = xf * m.get_aabb()
		var near := false
		for c in centers:
			near = near or bb.grow(radius).has_point(c)
		if not near:
			continue
		var nb := xf.basis.inverse().transposed()
		for si in m.mesh.get_surface_count():
			if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr: Array = m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var vn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var nt := idx.size() / 3 if not idx.is_empty() else vs.size() / 3
			for t in nt:
				var ia := idx[t * 3] if not idx.is_empty() else t * 3
				var ib := idx[t * 3 + 1] if not idx.is_empty() else t * 3 + 1
				var ic := idx[t * 3 + 2] if not idx.is_empty() else t * 3 + 2
				var a := vs[ia]
				var b := vs[ib]
				var c := vs[ic]
				# outward: the vertex normals if it has them, else the face's (Godot winds front faces clockwise)
				var fn := (c - a).cross(b - a).normalized()
				var na := (nb * vn[ia]).normalized() if not vn.is_empty() else fn
				var nbv := (nb * vn[ib]).normalized() if not vn.is_empty() else fn
				var nc := (nb * vn[ic]).normalized() if not vn.is_empty() else fn
				var mid := (a + b + c) / 3.0
				var ext := maxf(maxf(a.distance_to(b), b.distance_to(c)), c.distance_to(a))
				var hit := false
				for cc in centers:
					hit = hit or mid.distance_to(cc) < radius + ext
				if not hit:
					continue
				var k := clampi(ceili(ext / 0.005), 1, 30)
				for i in k + 1:
					for j in k + 1 - i:
						var u := float(i) / k
						var v := float(j) / k
						_grid_add(grid, a + (b - a) * u + (c - a) * v, 0.0, (na * (1.0 - u - v) + nbv * u + nc * v).normalized())
	return grid


static var _seen := {}


static func _grid_add(grid: Dictionary, p: Vector3, r: float, n: Vector3 = Vector3.ZERO) -> void:
	if r == 0.0:
		# one surface point per 3 mm cube is plenty (the Blender guns are dense)
		var vk := Vector3i((p / 0.003).floor())
		if _seen.has(vk):
			return
		_seen[vk] = true
	var key := Vector3i((p / CELL).floor())
	if not grid.has(key):
		grid[key] = [[], []]          # (plain Arrays: a Packed one in here would be appended to as a copy)
	(grid[key][0] as Array).append(Vector4(p.x, p.y, p.z, r))
	(grid[key][1] as Array).append(n)


## A posed hand's fingers as solid tubes in the grid (another hand can close over them).
static func _add_hand_to_grid(lazy: Dictionary, hand_node: Node3D) -> void:
	if not hand_node.has_meta("hand_skel"):
		return
	lazy["hands"] = lazy.get("hands", []) + [hand_node]


## The contact grid behind a lazy handle, sampled the first time a hold needs solving.
static func _grid(lazy: Dictionary) -> Dictionary:
	if not lazy.has("grid"):
		var a: Array = lazy["lazy"]
		lazy["grid"] = _surface_grid(a[0], a[1], a[2])
		for h in lazy.get("hands", []):
			_add_hand_tubes(lazy["grid"], h)
	return lazy["grid"]


static func _add_hand_tubes(grid: Dictionary, hand_node: Node3D) -> void:
	var sk: Skeleton3D = hand_node.get_meta("hand_skel")
	var to_gun: Transform3D = hand_node.transform * sk.transform
	for f in range(1, 6):
		var pts := _digit_points(sk, f, 1)
		for p in pts:
			_grid_add(grid, to_gun * (p[0] as Vector3), 0.009)


## Points along digit f's bones from joint k out (skeleton space): [point, bone 1..3].
static func _digit_points(sk: Skeleton3D, f: int, k: int) -> Array:
	var js: Dictionary = _hr_cache["json"][String(sk.get_meta("side", "r"))]
	var tp: Array = js["tips"][str(f)]
	var heads: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["heads"]
	var out := []
	for j in range(k, 4):
		var bi := sk.find_bone("f%d_%d" % [f, j])
		var g := sk.get_bone_global_pose(bi)
		var h: Vector3 = heads["f%d_%d" % [f, j]]
		var e: Vector3 = (heads["f%d_%d" % [f, j + 1]] if j < 3 else Vector3(tp[0], tp[1], tp[2])) - h
		for u in [0.2, 0.55, 0.9]:
			out.append([g * (e * u), j])
	return out


## How far p is outside whatever's near it (w, m; negative: inside) and which way is
## out (xyz): the nearest surface point's plane, or a finger tube's skin. w = 1 when
## nothing is within reach.
static func _probe(grid: Dictionary, p: Vector3, reach: float = 0.02) -> Vector4:
	var lo := Vector3i(((p - Vector3.ONE * reach) / CELL).floor())
	var hi := Vector3i(((p + Vector3.ONE * reach) / CELL).floor())
	var best := INF
	var out := Vector4(0, 0, 0, 1)
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var cell = grid.get(Vector3i(x, y, z))
				if cell == null:
					continue
				var pa: Array = cell[0]
				var na: Array = cell[1]
				for i in pa.size():
					var q: Vector4 = pa[i]
					var d := Vector3(p.x - q.x, p.y - q.y, p.z - q.z)
					var e := d.length() - q.w
					if e < best:
						best = e
						var n: Vector3 = d.normalized() if q.w > 0.0 else na[i]
						out = Vector4(n.x, n.y, n.z, e if q.w > 0.0 else d.dot(n))
	return out if best < reach else Vector4(0, 0, 0, 1)


static func _clearance(grid: Dictionary, p: Vector3) -> float:
	return _probe(grid, p).w


## Rest a hand on what it holds rather than in it: the knuckles, the palm and the
## finger roots are pushed out along the surface until each sits a flesh's depth off
## it (at most 2.5 cm). Returns the shift (the gun's space).
static func _seat_hand(sk: Skeleton3D, to_gun: Transform3D, grid: Dictionary, most: float = 0.025) -> Vector3:
	var heads: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["heads"]
	var pts := []
	var h: Vector3 = heads["hand"]
	for f in range(2, 6):
		var k: Vector3 = heads["f%d_1" % f]
		var m: Vector3 = heads["f%d_2" % f]
		pts.append([k, 0.0095])
		pts.append([k.lerp(m, 0.5), 0.0085])
		pts.append([h.lerp(k, 0.55), 0.013])
	var off := Vector3.ZERO
	for it in 12:
		var push := Vector3.ZERO
		var worst := 0.0
		for pt in pts:
			var pr := _probe(grid, to_gun * (pt[0] as Vector3) + off)
			var deficit: float = float(pt[1]) - pr.w
			if pr.w < 1.0 and deficit > 0.0015:
				var n := Vector3(pr.x, pr.y, pr.z)
				if deficit > worst:
					worst = deficit
					push = n * deficit
		if worst <= 0.0:
			break
		off += push * 0.6
		if off.length() > most:
			off = off.normalized() * most
			break
	return off


## Close digit f on whatever it holds, like a hand grabbing: joint by joint from the
## knuckle out, each starts at 60% of the hold's own angle (`base`) and closes until
## its part of the finger would sink into the surface (pressed in a touch: flesh
## gives), up to 135%. A part already on or in something when its joint starts may
## not go more than 2 mm deeper. So the hold keeps its shape but each finger lies on
## the handle it actually has, thin or fat, instead of floating off it or through it.
## A joint that meets nothing keeps the hold's angle.
static func _wrap_digit(sk: Skeleton3D, f: int, to_gun: Transform3D, grid: Dictionary, base: Array) -> void:
	var axes: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["axes"]
	var bones := [sk.find_bone("f%d_1" % f), sk.find_bone("f%d_2" % f), sk.find_bone("f%d_3" % f)]
	var rad: Array = DIGIT_R[0 if f == 1 else 1]
	var ang := [float(base[0]) * 0.6, float(base[1]) * 0.6, float(base[2]) * 0.6]
	var hi := [float(base[0]) * 1.35 + 0.05, float(base[1]) * 1.35 + 0.05, float(base[2]) * 1.35 + 0.05]
	var apply := func() -> void:
		for j in 3:
			sk.set_bone_pose_rotation(bones[j], Quaternion(axes["f%d_%d" % [f, j + 1]], ang[j]))
	var clear := func(j: int) -> Array:
		var out := []
		for pt in _digit_points(sk, f, j + 1):
			out.append([_clearance(grid, to_gun * (pt[0] as Vector3)), rad[int(pt[1]) - 1] * PRESS])
		return out
	for j in 3:
		apply.call()
		var start: Array = clear.call(j)
		var step := 0.05
		var met := false
		while ang[j] + step <= hi[j]:
			ang[j] += step
			apply.call()
			var now: Array = clear.call(j)
			for i in now.size():
				if float(now[i][0]) < minf(float(start[i][0]), float(start[i][1])) - 0.002:
					met = true
					break
			if met:
				ang[j] -= step
				break
		if not met:
			ang[j] = minf(float(base[j]), hi[j])
	apply.call()


## The solved holds, baked by tools/bake_hands.gd into assets/anim/hand_holds.json
## (solving one takes about half a second: too long for the moment you buy a gun).
const HOLDS_PATH := "res://assets/anim/hand_holds.json"
static var _holds_loaded := false


static func _load_holds() -> void:
	if _holds_loaded:
		return
	_holds_loaded = true
	if OS.get_environment("GP_BAKEHANDS") != "" or not FileAccess.file_exists(HOLDS_PATH):
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HOLDS_PATH))
	for key in d:
		if String(key).ends_with(":seat"):
			_hold_cache[key] = Vector3(d[key][0], d[key][1], d[key][2])
			continue
		var hold := []
		for q in d[key]:
			hold.append(Quaternion(q[0], q[1], q[2], q[3]))
		_hold_cache[key] = hold


static func save_holds() -> void:
	var d := {}
	for key in _hold_cache:
		if _hold_cache[key] is Vector3:
			var v: Vector3 = _hold_cache[key]
			d[key] = [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)]
			continue
		var arr := []
		for q: Quaternion in _hold_cache[key]:
			arr.append([snappedf(q.x, 0.00001), snappedf(q.y, 0.00001), snappedf(q.z, 0.00001), snappedf(q.w, 0.00001)])
		d[key] = arr
	var f := FileAccess.open(HOLDS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


static func _set_hold(sk: Skeleton3D, hold: Array) -> void:
	for i in HAND_BONES_F.size():
		sk.set_bone_pose_rotation(sk.find_bone(HAND_BONES_F[i]), hold[i])
	sk.set_meta("hold", hold)


## Loosen a rigged hand from its hold toward open (w 0..1), as when reaching for a magazine.
static func hand_open(sk: Skeleton3D, w: float) -> void:
	var hold: Array = sk.get_meta("hold", [])
	if hold.is_empty():
		return
	var axes: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["axes"]
	var op: Dictionary = HAND_POSES["open"]
	for i in HAND_BONES_F.size():
		var bn: String = HAND_BONES_F[i]
		var f := int(bn.substr(1, 1))
		var k := int(bn.substr(3, 1)) - 1
		sk.set_bone_pose_rotation(sk.find_bone(bn), (hold[i] as Quaternion).slerp(Quaternion(axes[bn], float(op[f][k])), w))


## A reload's finger work on top of a hand's hold: digit `f` (1 the thumb .. 5 the little
## finger) curled `curl` radians further at its three joints (1, 0.8, 0.6 of it; negative
## straightens it), blended in by `w` (0 = the hold as solved). For a thumb pressing a release
## or a latch, a finger hooking a charging handle, the thumb pushing a round home.
## (`spread` swings the knuckle sideways, toward the thumb positive.) Restore with hand_open(sk, 0).
static func digit(sk: Skeleton3D, f: int, curl: float, w: float = 1.0, spread: float = 0.0) -> void:
	var hold: Array = sk.get_meta("hold", [])
	if hold.is_empty() or f < 1 or f > 5:
		return
	var rig := _hand_rig(String(sk.get_meta("side", "r")))
	var axes: Dictionary = rig["axes"]
	var ks := [1.0, 0.8, 0.6]
	for k in 3:
		var bn := "f%d_%d" % [f, k + 1]
		var q: Quaternion = hold[HAND_BONES_F.find(bn)]
		q = q * Quaternion(axes[bn], curl * float(ks[k]) * w)
		if k == 0 and spread != 0.0:
			var ax: Vector3 = axes[bn]
			var side := ax.cross(Vector3(0, 0, 1) if absf(ax.z) < 0.9 else Vector3(1, 0, 0)).normalized()
			q = q * Quaternion(side, spread * w)
		sk.set_bone_pose_rotation(sk.find_bone(bn), q)


static func _hand_rig(sd: String) -> Dictionary:
	if _hr_cache.has(sd):
		return _hr_cache[sd]
	var path := "res://assets/zombies/survivor_hands.json"
	if not FileAccess.file_exists(path):
		_hr_cache[sd] = {}
		return {}
	if not _hr_cache.has("json"):
		_hr_cache["json"] = JSON.parse_string(FileAccess.get_file_as_string(path))
	var all: Dictionary = _hr_cache["json"]
	var d: Dictionary = all[sd]
	var names: Array = all["bones"]
	var f: Array = d["pos"]
	var nf: Array = d["nrm"]
	var uf: Array = d.get("uv_hand", d["uv"])      # the hands' own texture (tools/zbuild/hand_texture.py)
	var bi: Array = d["bi"]
	var bw: Array = d["bw"]
	var nv := f.size() / 3
	var vp := PackedVector3Array()
	var vn := PackedVector3Array()
	var vu := PackedVector2Array()
	vp.resize(nv)
	vn.resize(nv)
	vu.resize(nv)
	for i in nv:
		vp[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
		vn[i] = Vector3(nf[i * 3], nf[i * 3 + 1], nf[i * 3 + 2])
		vu[i] = Vector2(uf[i * 2], uf[i * 2 + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vp
	arr[Mesh.ARRAY_NORMAL] = vn
	arr[Mesh.ARRAY_TEX_UV] = vu
	arr[Mesh.ARRAY_BONES] = PackedInt32Array(bi)
	arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(bw)
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(d["tris"])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# tangents, for the normal map's creases and nails
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.generate_tangents()
	mesh = st.commit()
	var heads := {}
	var axes := {}
	for b in names:
		var h: Array = d["heads"][b]
		heads[b] = Vector3(h[0], h[1], h[2])
		if d["axes"].has(b):
			var a: Array = d["axes"][b]
			axes[b] = Vector3(a[0], a[1], a[2]).normalized()
	var skin := Skin.new()
	for i in names.size():
		skin.add_named_bind(names[i], Transform3D(Basis(), -(heads[names[i]] as Vector3)))
	var r := {"mesh": mesh, "names": names, "parent": d["parent"], "heads": heads, "axes": axes, "skin": skin}
	_hr_cache[sd] = r
	return r


static func d_has_hand_tex() -> bool:
	return ResourceLoader.exists("res://assets/zombies/hands_albedo.png") and (_hr_cache.get("json", {}) as Dictionary).get("r", {}).has("uv_hand")


## Place a hand by its palm instead of a fist round a handle: the middle knuckle at
## `knuckle`, the palm facing `n`, the open fingers running along `along`; the forearm
## comes in along `fore` (elbow -> wrist) and the wrist bends to suit (a canted wrist).
## Returns [the forearm's transform (elbow at its origin), the wrist bone's rotation].
static func _palm_xf(sd: String, knuckle: Vector3, n_t: Vector3, a_t: Vector3, fore_t: Vector3) -> Array:
	var r := _hand_rig(sd)
	var js: Dictionary = _hr_cache["json"][sd]
	var heads: Dictionary = r["heads"]
	var n_r := Vector3(js["palm"][0], js["palm"][1], js["palm"][2]).normalized()
	var a_r := Vector3(js["along"][0], js["along"][1], js["along"][2])
	var xr := (a_r - n_r * a_r.dot(n_r)).normalized()
	var xt := (a_t - n_t.normalized() * a_t.dot(n_t.normalized())).normalized()
	var br := Basis(xr, n_r.cross(xr), n_r)
	var bt := Basis(xt, n_t.normalized().cross(xt), n_t.normalized())
	var rw := bt * br.inverse()                                  # the hand: rest -> held
	var h_hand: Vector3 = heads["hand"]
	var w := knuckle + rw * (h_hand - (heads["f3_1"] as Vector3))  # where the wrist goes
	var bf := _frame(fore_t, rw * n_r) * _frame(h_hand, n_r).inverse()
	return [Transform3D(bf, w - bf * h_hand), (bf.inverse() * rw).get_rotation_quaternion()]


## The rigged forearm and hand under `parent` at `xf` (elbow at its origin), posed.
static func _rigged_hand(parent: Node3D, sd: String, xf: Transform3D, pose: String) -> Skeleton3D:
	var r := _hand_rig(sd)
	if r.is_empty():
		return null
	var sk := Skeleton3D.new()
	sk.name = "hand_" + sd
	var names: Array = r["names"]
	var par: Array = r["parent"]
	for i in names.size():
		sk.add_bone(names[i])
	for i in names.size():
		var p := int(par[i])
		sk.set_bone_parent(i, p)
		var o: Vector3 = r["heads"][names[i]]
		if p >= 0:
			o -= r["heads"][names[p]]
		sk.set_bone_rest(i, Transform3D(Basis(), o))
		sk.set_bone_pose_position(i, o)
	sk.transform = xf
	sk.set_meta("side", sd)
	sk.set_meta("pose", pose if HAND_POSES.has(pose) else "grip")
	parent.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = r["mesh"]
	mi.skin = r["skin"]
	mi.material_override = ZMeshLib.material("hands" if d_has_hand_tex() else "live")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	pose_hand(sk, HAND_POSES.get(pose, HAND_POSES["grip"]))
	return sk


## Put digit `f`'s pad (`pad`: how far along its last bone; 1 = the tip) on `target`
## (the skeleton's space): bend its two outer joints until the knuckle-to-pad reach
## matches the distance, then turn the knuckle toward it. Out of reach, it points
## at the target as far as it goes. The pose it reached is kept as the hand's base
## pose for that digit (sk meta "aimed"), so pose_hand() blends from it.
static func aim_digit(sk: Skeleton3D, f: int, target: Vector3, pad: float = 0.5, k2: float = 1.0, k3: float = 0.6) -> void:
	var r := _hand_rig(String(sk.get_meta("side", "r")))
	var js: Dictionary = _hr_cache["json"][String(sk.get_meta("side", "r"))]
	var axes: Dictionary = r["axes"]
	var heads: Dictionary = r["heads"]
	var b1 := sk.find_bone("f%d_1" % f)
	var b2 := sk.find_bone("f%d_2" % f)
	var b3 := sk.find_bone("f%d_3" % f)
	var h3: Vector3 = heads["f%d_3" % f]
	var tp: Array = js["tips"][str(f)]
	var tip_off: Vector3 = (Vector3(tp[0], tp[1], tp[2]) - h3) * pad
	var base: Vector3 = sk.get_bone_global_pose(b1).origin
	var want := (target - base).length()
	# the pad's distance from the knuckle shrinks as the finger closes: bisect the bend
	var reach := func(s: float) -> Vector3:
		sk.set_bone_pose_rotation(b1, Quaternion.IDENTITY)
		sk.set_bone_pose_rotation(b2, Quaternion(axes["f%d_2" % f], s * k2))
		sk.set_bone_pose_rotation(b3, Quaternion(axes["f%d_3" % f], s * k3))
		return sk.get_bone_global_pose(b3) * tip_off
	var lo := 0.0
	var hi := 1.6
	for it in 14:
		var s := (lo + hi) * 0.5
		if ((reach.call(s) as Vector3) - base).length() > want:
			lo = s
		else:
			hi = s
	var s_end := (lo + hi) * 0.5
	var pp: Vector3 = reach.call(s_end)
	# the knuckle's turn, in its parent's (the hand bone's) frame: the hand bone isn't rotated,
	# so that is the skeleton's frame shifted to the knuckle
	var qw := Quaternion((pp - base).normalized(), (target - base).normalized())
	var rh: Quaternion = sk.get_bone_global_pose(sk.find_bone("hand")).basis.get_rotation_quaternion()
	var q := rh.inverse() * qw * rh
	sk.set_bone_pose_rotation(b1, q)
	var aimed: Dictionary = sk.get_meta("aimed", {})
	aimed[f] = [q, s_end * k2, s_end * k3]
	sk.set_meta("aimed", aimed)


## Bend a rigged hand's fingers: `p` is {finger: [knuckle, middle, tip]} in radians;
## `q` and `w` blend it toward a second pose (0 = all p).
static func pose_hand(sk: Skeleton3D, p: Dictionary, q: Dictionary = {}, w: float = 0.0) -> void:
	var r := _hand_rig(String(sk.get_meta("side", "r")))
	var axes: Dictionary = r["axes"]
	var aimed: Dictionary = sk.get_meta("aimed", {})
	for f in range(1, 6):
		var a: Array = p[f]
		var b: Array = q[f] if not q.is_empty() else a
		for k in 3:
			var bn := "f%d_%d" % [f, k + 1]
			var i := sk.find_bone(bn)
			var rot := Quaternion(axes[bn], lerpf(float(a[k]), float(b[k]), w))
			if aimed.has(f) and not q.is_empty():
				# an aimed digit (on the trigger, a thumb along the frame) leaves its aim as `q`'s weight grows
				var ar: Quaternion = aimed[f][0] if k == 0 else Quaternion(axes[bn], float(aimed[f][k]))
				rot = ar.slerp(Quaternion(axes[bn], float(b[k])), w)
			elif aimed.has(f):
				rot = aimed[f][0] if k == 0 else Quaternion(axes[bn], float(aimed[f][k]))
			sk.set_bone_pose_rotation(i, rot)


static func _result(root: Node3D, bolt: Node3D, muzzle: Node3D, eject: Node3D, mag, flash_size: float, grip_mount: Vector3, stock_mount: Vector3, extra: Dictionary = {}) -> Dictionary:
	var d := {"root": root, "bolt": bolt, "bolt_rest": bolt.position, "bolt_rot": bolt.rotation, "muzzle": muzzle, "eject": eject,
		"mag": mag, "flash": flash(muzzle, flash_size), "grip_mount": node(root, grip_mount), "stock_mount": node(root, stock_mount),
		"spin": null, "glow": [], "break": false, "lh": null, "slide_lock": false, "rock": false, "bolt_hand": null,
		"held": null, "breech": [], "crane": null, "ejector": null, "rounds": [], "loader": null, "port": null, "scale": 1.0}
	d.merge(extra, true)
	return d


static func build(model: String, parent: Node3D, with_arms: bool, flash_size: float) -> Dictionary:
	var res := _build(model, parent, with_arms, flash_size)
	(res["root"] as Node3D).set_meta("model", model)
	return res


static func _build(model: String, parent: Node3D, with_arms: bool, flash_size: float) -> Dictionary:
	_build_model = model
	# a gun with a builder of its own (scripts/guns/<model>.gd: static func build(parent,
	# with_arms, flash_size) -> Dictionary, from this file's helpers, ending in _result())
	var own := "res://scripts/guns/%s.gd" % model
	if ResourceLoader.exists(own):
		return load(own).build(parent, with_arms, flash_size)
	push_error("no builder for gun model %s" % model)
	return {}


# ------------------------------------------------------------------ guns
# Each gun is built by scripts/guns/<model>.gd from the helpers here (its parts
# from tools/blender/*.py through _glb/_baked), ending in _result(): the parts the
# rig and scripts/reloads/<model>.gd animate, "lh" (the left hand, null without arms).

## A cartridge along local -Z (bullet forward), with its rim at z=0.
static func cartridge(parent: Node3D, pos: Vector3, r: float, length: float, case_m: Material, tip_m: Material = null) -> Node3D:
	var n := node(parent, pos)
	tube(n, r * 1.25, length * 0.08, Vector3(0, 0, -length * 0.04), case_m)                  # rim
	tube(n, r, length * 0.72, Vector3(0, 0, -length * 0.44), case_m)                          # case
	if tip_m:
		tube(n, r * 0.92, length * 0.22, Vector3(0, 0, -length * 0.88), tip_m, r * 0.5)       # bullet
	return n


static func _brass() -> Material:
	return Art.mat("white", Color(0.8, 0.6, 0.25), 2)


static func _lead() -> Material:
	return Art.mat("blued", Color(0.75, 0.72, 0.7), 2, 1.2)


# ---- photo-traced guns: _ref(k, x0, y0) sets the side photo's scale (m per px) and
# the pixel at the model's origin; _akp(x, y) then maps a photo pixel to model (z, y)
# (the AK-12's photo is the default).
static var AK_K := 0.00055
static var AK_X0 := 1068.0
static var AK_Y0 := 525.0


## Meshes of a gun modelled in Blender (tools/blender/*.py -> assets/models/*.glb),
## by object name: [mesh, material]. The material is the gun-metal shader on the
## mesh's own UVs with the baked colour (the photo, projected, with ambient
## occlusion) and the baked normal map.
static var _glb_cache := {}


static func _glb(path: String, tint: Color = Color(0.5, 0.5, 0.53), shine: float = 0.35, rough: float = 0.6, sheen: float = 0.1) -> Dictionary:
	if _glb_cache.has(path):
		return _glb_cache[path]
	var out := {}
	var ps: PackedScene = load(path)
	var n: Node = ps.instantiate()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = Art.metal_shader
		m.set_shader_parameter("uv_mode", 0)
		m.set_shader_parameter("affine", 0.0)
		m.set_shader_parameter("shine", shine)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("sheen", sheen)
		m.set_shader_parameter("tint", tint)          # (a studio photo is lit far brighter than the game's night)
		if src:
			m.set_shader_parameter("albedo_tex", src.albedo_texture)
			if src.normal_enabled and src.normal_texture:
				m.set_shader_parameter("normal_tex", src.normal_texture)
				m.set_shader_parameter("use_normal", true)
		out[String(mi.name)] = [mi.mesh, m]
	n.free()
	_glb_cache[path] = out
	return out


static func _baked(parent: Node3D, parts: Dictionary, name: String, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = parts[name][0]
	mi.material_override = parts[name][1]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = VM_LAYER
	parent.add_child(mi)
	mi.position = pos
	return mi


static func _ref(k: float, x0: float, y0: float) -> void:
	AK_K = k
	AK_X0 = x0
	AK_Y0 = y0


static func _akp(x: float, y: float) -> Vector2:
	return Vector2((x - AK_X0) * AK_K, (AK_Y0 - y) * AK_K)


