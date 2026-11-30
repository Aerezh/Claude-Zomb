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
	# the index pad's flesh a finger's half-thickness in front of the blade's face (the bone point
	# it aims sits that far back in the finger), the middle phalanx dropping into the guard
	var t_aim := [2, trig + Vector3(0, 0, -0.006) - right, 0.7, 1.0 if pistol else 1.25, 0.5]
	# per gun (the builder's metas): "rh_fist" the shooting fist's centre off `right` (its knuckles
	# then stay where they are put), "rh_thumb" the shooting thumb's pad target (gun space)
	var rfist: Vector3 = hold_spec(root, "rh_fist", Vector3.ZERO)
	var r_aims := [t_aim]
	var rthumb = hold_spec(root, "rh_thumb")
	if rthumb != null:
		r_aims.append([1, (rthumb as Vector3) - right, 1.0, 0.15, 0.1])
	# the forearm runs across the handle (a wrist held straight behind the grip), not along it
	var rt: Transform3D
	# the palm on the grip's right side, the knuckles at its front-right edge (found from the
	# grip itself, unless the gun gives "rh_palm"): the fingers then close round its front
	var r_fore := Vector3(-0.2, 0.05, -1.0) if pistol else Vector3(-0.25, 0.12, -1.0)
	var rpalm: Dictionary = hold_spec(root, "rh_palm", {})
	if rpalm.is_empty() and rfist == Vector3.ZERO:
		# (found once and baked with the holds, "<model>:r:palm": slicing the grip needs the gun's
		# surface sampled, seconds of work a gun build must not pay once its holds are solved)
		var pk := "%s:r:palm" % _build_model
		_load_holds()
		if _hold_cache.has(pk):
			var px: Transform3D = _hold_cache[pk]
			rpalm = {"knuckle": px.origin, "n": px.basis.x, "along": px.basis.y, "fore": px.basis.z}
		else:
			rpalm = _grip_palm(_grid(grid), right, trig, grip_up, r_fore)
			if not rpalm.is_empty() and _build_model != "":
				_hold_cache[pk] = Transform3D(Basis(rpalm["n"], rpalm["along"], rpalm.get("fore", r_fore)), rpalm["knuckle"])
	if not rpalm.is_empty():
		rpalm = {"knuckle": (rpalm["knuckle"] as Vector3) - right, "n": rpalm["n"], "along": rpalm["along"], "fore": rpalm.get("fore", r_fore)}
	if pistol:
		# thumbs forward: the shooting thumb straight (the "pistol" pose), high along the frame's
		# left side, pointing at the target (the palm's placement puts it there; it is laid on the
		# frame, not aimed through it)
		rt = _real_hand(rh, "r", rfist, grip_up, r_fore, "pistol", r_aims, grid, rpalm)
	else:
		rt = _real_hand(rh, "r", rfist, grip_up, r_fore, "rifle", r_aims, grid, rpalm, INF if not rpalm.is_empty() or hold_spec(root, "rh_fist") != null else trig.y + 0.007)
	rh.set_meta("elbow", rt.origin)
	var lh := node(root, left)
	var lt: Transform3D
	# per gun: "support_palm" {knuckle (the middle knuckle, gun space), n (the palm's skin faces
	# it), along (wrist -> knuckles), fore (elbow -> wrist), thumb (its pad's target, gun space),
	# optional pose (default "underhand"; "support" on a pistol), aims (more [digit, target, pad,
	# k2, k3], gun space)}: a hold solved for this gun's own shape (see _palm_xf)
	var sp: Dictionary = hold_spec(root, "support_palm", {})
	_add_hand_to_grid(grid, rh)        # (the support fingers wrap over the shooting fingers on a pistol)
	if not sp.is_empty():
		var palm := {"knuckle": (sp["knuckle"] as Vector3) - left, "n": sp["n"], "along": sp["along"], "fore": sp["fore"]}
		var l_aims := []
		if sp.has("thumb"):
			l_aims.append([1, (sp["thumb"] as Vector3) - left, 1.0, 0.1, 0.05])
		for x in sp.get("aims", []):
			l_aims.append([int(x[0]), (x[1] as Vector3) - left, float(x[2]), float(x[3]), float(x[4])])
		var lpose: String = sp.get("pose", "support" if pistol else "underhand")
		lt = _real_hand(lh, "l", Vector3.ZERO, Vector3(0, 0, 1), sp["fore"], lpose, l_aims, grid, palm)
	elif pistol:
		# thumbs forward: the support hand on the open (left) side of the grip, just ahead of
		# and a little below the shooting hand, its fingers over the shooting fingers and up
		# under the trigger guard; its wrist canted down (the axis tipped forward), the forearm
		# reaching in from the left toward the target
		var cant := 0.35 if support == "thumbs" else 0.2
		var sup_up := Vector3(0, cos(gr + cant), -sin(gr + cant))
		var at := Vector3(-0.024, -0.008, -0.02) if support == "thumbs" else Vector3(-0.024, -0.016, -0.012)
		# its palm flat on the grip's left panel (the heel filling the gap the shooting hand
		# leaves), the knuckles at the front-left corner just under the guard, the fingers
		# angled down across the front of the shooting fingers; the forearm comes up from
		# below-left and the wrist is canted down; the thumb runs forward along the frame
		var palm := {"knuckle": right + Vector3(-0.042, -0.001 - 0.02 * cos(gr), -0.039) - left,
			"n": Vector3(1.0, 0.0, 0.12), "along": Vector3(0.0, -0.2, -1.0), "fore": Vector3(0.5, 0.35, -0.8)}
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
			"n": Vector3(0.22, 0.95, -0.2), "along": Vector3(0.75, -0.3, -0.6), "fore": Vector3(0.2, 0.9, -0.4)}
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
	_extra_holds(root, grid)
	# wristwatch with a faint green face, on the left wrist
	var wd: Dictionary = _hand_data("l")
	var wp: Vector3 = lt * ((wd["wrist"] as Vector3) * 0.94)
	var wdir: Vector3 = (lt.basis * (wd["wrist"] as Vector3)).normalized()
	var watch := seg(lh, wp - wdir * 0.012, wp + wdir * 0.012, 0.031, 0.031, Art.mat("blued", Color.WHITE, 2, 1.2), 12)
	watch.name = "watch"
	watch.set_meta("arm", true)
	lh.set_meta("elbow", lt.origin)          # where the forearm runs to (for the rig's arm constraint)
	return lh


## The shooting hand's palm dict (gun space) for the grip it has: the grip's surface (the
## contact grid) sliced across its axis at the middle knuckle's height (24 mm below the index
## pad's), its right side and front strap found; the palm faces the right side, the middle
## knuckle (its joint, about 26 mm out from the palm's skin) at the front-right edge, the
## metacarpals running forward and a little down the grip.
static func _grip_palm(g: Dictionary, right: Vector3, trig: Vector3, axis: Vector3, fore: Vector3) -> Dictionary:
	var ax := axis.normalized()
	var e1 := (Vector3.RIGHT - ax * ax.x).normalized()
	var e2 := ax.cross(e1).normalized()
	var c := right + ax * ((trig - right).dot(ax) - 0.024)
	var w := -INF
	var front := -INF
	var lo := Vector3i(((c - Vector3.ONE * 0.07) / CELL).floor())
	var hi := Vector3i(((c + Vector3.ONE * 0.07) / CELL).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var cell = g.get(Vector3i(x, y, z))
				if cell == null:
					continue
				for q: Vector4 in cell[0]:
					var d := Vector3(q.x, q.y, q.z) - c
					if absf(d.dot(ax)) > 0.004 or absf(d.dot(e1)) > 0.03 or absf(d.dot(e2)) > 0.05:
						continue
					w = maxf(w, d.dot(e1))
					front = maxf(front, d.dot(e2))
	if w == -INF:
		return {}
	# (the metacarpals between the grip's own forward and the gun's: a raked grip would bend
	# the wrist down toward the little finger)
	var along := (e2 * 0.4 + Vector3(0, 0, -0.6)).normalized()
	return {"knuckle": c + e1 * (w + 0.030) + e2 * (front - 0.006), "n": -e1, "along": along, "fore": fore}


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
## `key_name` names the solved hold in hand_holds.json ("<model>:<side>:<key_name>"; the pose
## by default): a second hold of the same side (a magazine grip) needs its own.
static func _real_hand(parent: Node3D, sd: String, fist_at: Vector3, axis_to: Vector3, fore_dir: Vector3, pose: String = "grip", aims: Array = [], grid: Dictionary = {}, palm: Dictionary = {}, knuckle_y: float = INF, key_name: String = "") -> Transform3D:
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
		skel.set_meta("wrist_hold", wrist)
		parent.set_meta("hand_skel", skel)
		var key := "%s:%s:%s" % [_build_model, sd, key_name if key_name != "" else pose]
		skel.set_meta("model", _build_model)
		_load_holds()
		if _hold_cache.has(key):
			_set_hold(skel, _hold_cache[key])
			xf.origin += _hold_cache.get(key + ":seat", Vector3.ZERO)
			skel.transform = xf
		else:
			var hp: Dictionary = HAND_POSES.get(pose, HAND_POSES["grip"])
			if not grid.is_empty():
				# the palm seated on the surface first, the fingers open (they close on it after)
				var open := {}
				for f in range(1, 6):
					open[f] = [float(hp[f][0]) * 0.15, float(hp[f][1]) * 0.15, float(hp[f][2]) * 0.15]
				open[1] = hp[1]                   # (the thumb as the hold has it: round the grip's back)
				pose_hand(skel, open)
				var seat := _seat_hand(skel, parent.transform * xf, _grid(grid), 0.03, sd == "r" and not aims.any(func(a): return int(a[0]) == 1))
				xf.origin += seat
				_hold_cache[key + ":seat"] = seat
				pose_hand(skel, hp)
				skel.transform = xf
			# digits placed on something: [finger, target (the parent's space), pad, middle bend, tip bend]
			var aimed := []
			for a in aims:
				_aim_clear(skel, int(a[0]), xf.affine_inverse() * (a[1] as Vector3), float(a[2]), float(a[3]), float(a[4]),
					parent.transform * xf, _grid(grid) if not grid.is_empty() else {})
				aimed.append(int(a[0]))
			# the rest close on whatever they hold until they touch it
			if not grid.is_empty():
				for f in range(1, 6):
					if not aimed.has(f):
						_wrap_digit(skel, f, parent.transform * xf, _grid(grid), hp[f])
						_rescue_digit(skel, f, parent.transform * xf, _grid(grid), hp[f])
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
		if spec[1] == "jacket":
			pm = _sleeve_on(pm, sd)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = spec[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = VM_LAYER
		mi.set_meta("arm", true)
		parent.add_child(mi)
		# the upper arm carries straight on past the elbow (its piece sits in its own pivot space)
		mi.transform = xf if (spec[0] as String).begins_with("fore") else xf * Transform3D(Basis(), hd["upper"])
	return xf


## The first-person sleeve carried on past the elbow (`SLEEVE_ON` m, per side): the survivor's forearm
## piece is cut 3 cm behind the elbow, and with the hands far out on a gun the elbows sit at the edge
## of the view, so that cut showed as a stump floating in the lower corners (the support arm on a
## handguard, an arm reaching back for a fresh magazine). The last 16 cm of the sleeve (the elbow)
## is drawn out along the forearm by `SLEEVE_ON`, so the arm runs on out of the view the way the
## upper arm does (the right one less: a long gun's stock lies along it). Kept under 0.19: the cut
## end stays nearer the elbow than the cuff is. (Third-person bodies use the whole survivor.)
const SLEEVE_ON := {"l": 0.17, "r": 0.06}
static var _sleeve_cache := {}


static func _sleeve_on(pm: ArrayMesh, sd: String) -> ArrayMesh:
	var e: float = SLEEVE_ON[sd]
	var key := "%s:%d:%.3f" % [sd, pm.get_instance_id(), e]
	if _sleeve_cache.has(key):
		return _sleeve_cache[key]
	if e <= 0.0:
		return pm
	var ax: Vector3 = (_hand_data(sd)["wrist"] as Vector3).normalized()      # elbow -> wrist
	var band := 0.16
	var out := ArrayMesh.new()
	for si in pm.get_surface_count():
		var a := pm.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var t0 := INF
		for q in v:
			t0 = minf(t0, q.dot(ax))
		for i in v.size():
			var w := clampf((t0 + band - v[i].dot(ax)) / band, 0.0, 1.0)
			v[i] -= ax * e * w
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(pm.surface_get_primitive_type(si), a)
		out.surface_set_material(si, pm.surface_get_material(si))
	_sleeve_cache[key] = out
	return out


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

## Per gun, the holds solved for its own shape (scripts/handclip studies, then re-solved with the
## real flesh): "l" the support hand's palm dict (arms() "support_palm": knuckle (gun space), n
## (the palm's real normal, _palm_axes), along, fore, thumb (gun space), pose, aims), "rh_fist"
## the shooting fist's offset, "rh_thumb" its thumb's target. A builder's root metas of the
## same names win over these.
const HOLD_SPECS := {
	"rifle": {"l": {"knuckle": Vector3(0.0179, -0.0538, -0.3142), "n": Vector3(0.5938, 0.7751, 0.2161), "along": Vector3(0.587, -0.2336, -0.7751),
		"fore": Vector3(0.282, 0.239, -0.974), "thumb": Vector3(-0.025, -0.006, -0.40)}},
	"m16": {"l": {"knuckle": Vector3(0.019, -0.044, -0.28), "n": Vector3(0.5731, 0.7048, 0.4181), "along": Vector3(0.7506, -0.2467, -0.6129),
		"fore": Vector3(0.555, 0.122, -0.823), "thumb": Vector3(-0.03, 0.012, -0.36)}},
	"ak": {"l": {"knuckle": Vector3(0.0161, -0.0547, -0.2039), "n": Vector3(0.5589, 0.6935, 0.4546), "along": Vector3(0.7987, -0.3027, -0.52),
		"fore": Vector3(0.514, 0.156, -0.844), "thumb": Vector3(-0.03, 0.006, -0.27)}},
	"shotgun": {"l": {"knuckle": Vector3(-0.0100, -0.0899, -0.3099), "n": Vector3(0.7546, 0.5295, 0.3876), "along": Vector3(0.5746, -0.2481, -0.7799),
		"fore": Vector3(0.6950, 0.4501, -0.5607), "thumb": Vector3(-0.031, -0.014, -0.37)}, "rh_thumb": Vector3(-0.036, -0.006, 0.12)},
	"elephant": {"l": {"knuckle": Vector3(0.0002, -0.0648, -0.2206), "n": Vector3(0.8948, 0.3511, 0.2756), "along": Vector3(0.3959, -0.3391, -0.8534),
		"fore": Vector3(0.6974, 0.2870, -0.9071), "thumb": Vector3(-0.033, 0.004, -0.29)}, "rh_thumb": Vector3(-0.028, 0.0, 0.08)},
	"rpg": {"l": {"knuckle": Vector3(-0.0258, -0.0503, 0.1024), "n": Vector3(0.8385, -0.2192, -0.4989), "along": Vector3(-0.2991, 0.5801, -0.7576),
		"fore": Vector3(-0.041, 0.762, -0.574), "pose": "grip"},
		"rh_thumb": Vector3(-0.024, -0.075, -0.03)},
	"sawbow": {"l": {"knuckle": Vector3(0.0161, -0.0894, -0.2993), "n": Vector3(0.4957, 0.8367, 0.2327), "along": Vector3(0.6202, -0.1535, -0.7693),
		"fore": Vector3(0.525, 0.4091, -0.7464), "thumb": Vector3(-0.036, -0.042, -0.235)}},
	"laser": {"l": {"knuckle": Vector3(0.0314, -0.0817, -0.299), "n": Vector3(0.5017, 0.7604, 0.4124), "along": Vector3(0.6371, -0.0022, -0.7708),
		"fore": Vector3(0.182, 0.2581, -0.9742), "thumb": Vector3(-0.04, -0.014, -0.335)},
		"vfg_palm": {"knuckle": Vector3(-0.047, -0.026, -0.012), "n": Vector3(1, 0, 0), "along": Vector3(0, 0.05, -1.0), "fore": Vector3(0.55, 0.3, -0.78),
			"thumb": Vector3(-0.03, 0.03, -0.06)}},
	"flamer": {"l": {"knuckle": Vector3(-0.0288, -0.1559, -0.4606), "n": Vector3(0.9024, -0.3961, -0.1695), "along": Vector3(-0.0094, 0.3752, -0.9269),
		"fore": Vector3(0.0066, 0.5522, -0.8337), "pose": "grip", "aims": [[1, Vector3(0.006, -0.095, -0.392), 1.0, 0.1, 0.05]]}},
}


## A gun's hold spec `what` ("support_palm", "rh_fist", "rh_thumb"): the root's meta, else HOLD_SPECS.
static func hold_spec(root: Node3D, what: String, default = null):
	if root.has_meta(what):
		return root.get_meta(what)
	var sp: Dictionary = HOLD_SPECS.get(_build_model, {})
	var k := "l" if what == "support_palm" else what
	return sp.get(k, default)


static var _hr_cache := {}
static var _hold_cache := {}          # model:side:pose -> the finger bones' rotations, solved once
static var _build_model := ""
const HAND_BONES_F: Array[String] = ["f1_1", "f1_2", "f1_3", "f2_1", "f2_2", "f2_3", "f3_1", "f3_2", "f3_3", "f4_1", "f4_2", "f4_3", "f5_1", "f5_2", "f5_3"]
const CELL := 0.01


## Points over the gun's surface within `radius` of any of `centers` (the gun's space),
## about 5 mm apart, in a hash grid of CELL cubes: Vector4(x, y, z, extra radius).
static func _surface_grid(root: Node3D, centers: Array, radius: float, skip: Array = [], fast: bool = false) -> Dictionary:
	_seen.clear()
	return _grid_build(_grid_meshes(root, centers, radius, skip), centers, radius, fast, _seen)


## The meshes a surface grid is made of (read on the main thread; _grid_build then needs nothing
## else, so it can run on a worker thread): every shown mesh under `root` near `centers` (not the
## arms, skinned meshes or `skip`'s subtrees), [transform to root space, surface arrays, aabb].
static func _grid_meshes(root: Node3D, centers: Array, radius: float, skip: Array = []) -> Array:
	var out := []
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for mi in meshes:
		var m := mi as MeshInstance3D
		# (not the arms: a rigged hand's mesh is its rest pose, and the hands go in as skin)
		if m.mesh == null or m.has_meta("arm") or m.skin != null:
			continue
		# (nor what `skip` names: subtrees that are grids of their own, a carried item)
		if skip.any(func(sn): return sn != null and (sn == m or (sn as Node).is_ancestor_of(m))):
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
		var surfs := []
		for si in m.mesh.get_surface_count():
			if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr: Array = m.mesh.surface_get_arrays(si)
			surfs.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_INDEX]])
		out.append([xf, surfs, bb])
	return out


## A surface grid from _grid_meshes' list (any thread: `seen` is its own thinning set).
static func _grid_build(meshes: Array, centers: Array, radius: float, fast: bool, seen: Dictionary) -> Dictionary:
	var grid := {}
	# every shown part near the hands, as triangles in the root's space (with their corners'
	# normals), binned across x for the inside test below
	var parts := []
	for me in meshes:
		var xf: Transform3D = me[0]
		var bb: AABB = me[2]
		var nb := xf.basis.inverse().transposed()
		var tv := PackedVector3Array()
		var tn := PackedVector3Array()
		for sf in me[1]:
			var vs: PackedVector3Array = xf * (sf[0] as PackedVector3Array)
			var vn: PackedVector3Array = sf[1] if sf[1] != null else PackedVector3Array()
			var idx: PackedInt32Array = sf[2] if sf[2] != null else PackedInt32Array()
			var nt := idx.size() / 3 if not idx.is_empty() else vs.size() / 3
			for t in nt:
				for k in 3:
					var ii := idx[t * 3 + k] if not idx.is_empty() else t * 3 + k
					tv.append(vs[ii])
					tn.append((nb * vn[ii]).normalized() if not vn.is_empty() else Vector3.ZERO)
		var bins := {}
		for t in tv.size() / 3:
			var a := tv[t * 3]
			var b := tv[t * 3 + 1]
			var c := tv[t * 3 + 2]
			var lo := Vector2i(floori(minf(a.y, minf(b.y, c.y)) / WBIN), floori(minf(a.z, minf(b.z, c.z)) / WBIN))
			var hi := Vector2i(floori(maxf(a.y, maxf(b.y, c.y)) / WBIN), floori(maxf(a.z, maxf(b.z, c.z)) / WBIN))
			for y in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					var key := Vector2i(y, z)
					if not bins.has(key):
						bins[key] = PackedInt32Array()
					bins[key].append(t)
		parts.append({"aabb": bb, "tv": tv, "tn": tn, "bins": bins})
	for part in parts:
		var tv: PackedVector3Array = part["tv"]
		var tn: PackedVector3Array = part["tn"]
		for t in tv.size() / 3:
			var a := tv[t * 3]
			var b := tv[t * 3 + 1]
			var c := tv[t * 3 + 2]
			# outward: the vertex normals if it has them, else the face's (Godot winds front faces clockwise)
			var fn := (c - a).cross(b - a).normalized()
			var na := tn[t * 3] if tn[t * 3] != Vector3.ZERO else fn
			var nbv := tn[t * 3 + 1] if tn[t * 3 + 1] != Vector3.ZERO else fn
			var nc := tn[t * 3 + 2] if tn[t * 3 + 2] != Vector3.ZERO else fn
			var mid := (a + b + c) / 3.0
			var ext := maxf(maxf(a.distance_to(b), b.distance_to(c)), c.distance_to(a))
			var hit := false
			for cc in centers:
				hit = hit or mid.distance_to(cc) < radius + ext
			if not hit:
				continue
			var k := clampi(ceili(ext / (0.005 if not fast else 0.006)), 1, 30)
			for i in k + 1:
				for j in k + 1 - i:
					var u := float(i) / k
					var v := float(j) / k
					var q := a + (b - a) * u + (c - a) * v
					var vk := Vector3i((q / (0.003 if not fast else 0.005)).floor())
					if seen.has(vk):
						continue
					var qn := (na * (1.0 - u - v) + nbv * u + nc * v).normalized()
					# a face inside the gun (overlapping shells, a part sunk in another) is no
					# surface: the nearest-point test would read the inside as out
					if _inside_parts(parts, q + qn * 0.0015):
						if fast:
							seen[vk] = true        # (a run-time grid: one verdict a 5 mm cell)
						continue
					if fast:
						seen[vk] = true
						_grid_add(grid, q, -1.0, qn, seen)
					else:
						_grid_add(grid, q, 0.0, qn, seen)
	grid["parts"] = parts
	return grid


const WBIN := 0.004


## Whether p is inside any of the parts (closed shells, overlapping ones too): the signed
## crossings of a ray along +x and of one along -x must agree (an open sheet in the way makes
## them differ: no verdict from that part) and be positive.
static func _inside_parts(parts: Array, p: Vector3) -> bool:
	var py := p.y + 0.0000013
	var pz := p.z + 0.0000027
	var key := Vector2i(floori(py / WBIN), floori(pz / WBIN))
	for part in parts:
		if not (part["aabb"] as AABB).has_point(p):
			continue
		var bins: Dictionary = part["bins"]
		if not bins.has(key):
			continue
		var tv: PackedVector3Array = part["tv"]
		var wp := 0
		var wm := 0
		for t in bins[key]:
			var a := tv[t * 3]
			var b := tv[t * 3 + 1]
			var c := tv[t * 3 + 2]
			var v0y := b.y - a.y
			var v0z := b.z - a.z
			var v1y := c.y - a.y
			var v1z := c.z - a.z
			var den := v0y * v1z - v1y * v0z
			if absf(den) < 1e-14:
				continue
			var v2y := py - a.y
			var v2z := pz - a.z
			var u := (v2y * v1z - v1y * v2z) / den
			var v := (v0y * v2z - v2y * v0z) / den
			if u < 0.0 or v < 0.0 or u + v > 1.0:
				continue
			var x := a.x + u * (b.x - a.x) + v * (c.x - a.x)
			var sx := -1 if den > 0.0 else 1          # the sign of the face normal's x
			if x > p.x:
				wp += sx
			else:
				wm -= sx
		if wp == wm and wp > 0:
			return true
	return false


static var _seen := {}


static func _grid_add(grid: Dictionary, p: Vector3, r: float, n: Vector3 = Vector3.ZERO, seen = null) -> void:
	if r < 0.0:
		r = 0.0                       # (the caller has done the thinning)
	elif r == 0.0:
		# one surface point per 3 mm cube is plenty (the Blender guns are dense)
		var sn: Dictionary = _seen if seen == null else seen
		var vk := Vector3i((p / 0.003).floor())
		if sn.has(vk):
			return
		sn[vk] = true
	var key := Vector3i((p / CELL).floor())
	if not grid.has(key):
		grid[key] = [[], []]          # (plain Arrays: a Packed one in here would be appended to as a copy)
	(grid[key][0] as Array).append(Vector4(p.x, p.y, p.z, r))
	(grid[key][1] as Array).append(n)


## A posed hand's skin as surface in the grid (another hand can close over it).
static func _add_hand_to_grid(lazy: Dictionary, hand_node: Node3D) -> void:
	if not hand_node.has_meta("hand_skel"):
		return
	lazy["hands"] = lazy.get("hands", []) + [hand_node]
	if lazy.has("grid"):
		_add_hand_tubes(lazy["grid"], hand_node)


## The contact grid behind a lazy handle, sampled the first time a hold needs solving.
static func _grid(lazy: Dictionary) -> Dictionary:
	if not lazy.has("grid"):
		var a: Array = lazy["lazy"]
		lazy["grid"] = _surface_grid(a[0], a[1], a[2])
		for h in lazy.get("hands", []):
			_add_hand_tubes(lazy["grid"], h)
	return lazy["grid"]


## (The hand's skinned skin: every sample vertex with its normal, as gun surface is.)
static func _add_hand_tubes(grid: Dictionary, hand_node: Node3D) -> void:
	var sk: Skeleton3D = hand_node.get_meta("hand_skel")
	var bones := []
	for b in _flesh(String(sk.get_meta("side", "r"))):
		if b != "fore":
			bones.append(b)
	var to := hand_node.transform * sk.transform
	var pn := _flesh_pts(sk, bones, to)
	var ps: PackedVector3Array = pn[0]
	var ns: PackedVector3Array = pn[1]
	_seen.clear()
	for i in ps.size():
		_grid_add(grid, ps[i], 0.0, ns[i])
	# and the whole skinned hand as a solid, for the inside test
	var sd := String(sk.get_meta("side", "r"))
	var js: Dictionary = _hr_cache["json"][sd]
	var heads: Dictionary = _hand_rig(sd)["heads"]
	var names: Array = _hand_rig(sd)["names"]
	var pos: Array = js["pos"]
	var bi: Array = js["bi"]
	var bw: Array = js["bw"]
	var g := _globals(sk)
	var vs := PackedVector3Array()
	vs.resize(pos.size() / 3)
	for v in vs.size():
		var p0 := Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2])
		var p := Vector3.ZERO
		for j in 4:
			var w := float(bw[v * 4 + j])
			if w > 0.0:
				var b := int(bi[v * 4 + j])
				p += (g[b] as Transform3D) * (p0 - (heads[names[b]] as Vector3)) * w
		vs[v] = to * p
	var tris: Array = js["tris"]
	var tv := PackedVector3Array()
	var bb := AABB(vs[0], Vector3.ZERO)
	for t in tris.size() / 3:
		for k in 3:
			tv.append(vs[int(tris[t * 3 + k])])
	for v in vs:
		bb = bb.expand(v)
	var bins := {}
	for t in tv.size() / 3:
		var a := tv[t * 3]
		var b2 := tv[t * 3 + 1]
		var c := tv[t * 3 + 2]
		var lo := Vector2i(floori(minf(a.y, minf(b2.y, c.y)) / WBIN), floori(minf(a.z, minf(b2.z, c.z)) / WBIN))
		var hi := Vector2i(floori(maxf(a.y, maxf(b2.y, c.y)) / WBIN), floori(maxf(a.z, maxf(b2.z, c.z)) / WBIN))
		for y in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var key := Vector2i(y, z)
				if not bins.has(key):
					bins[key] = PackedInt32Array()
				bins[key].append(t)
	if not grid.has("parts"):
		grid["parts"] = []
	(grid["parts"] as Array).append({"aabb": bb, "tv": tv, "tn": PackedVector3Array(), "bins": bins})
	# its sleeve too (the other forearm can lie close: an RPG's rear grip under the right arm)
	for c in hand_node.get_children():
		if c is MeshInstance3D and c.has_meta("arm") and c.name != "watch" and (c as MeshInstance3D).mesh != null:
			var m := c as MeshInstance3D
			var sx := hand_node.transform * m.transform
			var svs: PackedVector3Array = sx * (m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var sid = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var stv := PackedVector3Array()
			if sid != null:
				for ii in (sid as PackedInt32Array):
					stv.append(svs[ii])
			else:
				stv = svs
			var sbb := AABB(stv[0], Vector3.ZERO)
			var sbins := {}
			for t in stv.size() / 3:
				var a := stv[t * 3]
				var b2 := stv[t * 3 + 1]
				var cc := stv[t * 3 + 2]
				sbb = sbb.expand(a).expand(b2).expand(cc)
				var fn := (cc - a).cross(b2 - a)
				if fn.length() > 1e-12:
					_seen.clear()
					_grid_add(grid, (a + b2 + cc) / 3.0, 0.0, fn.normalized())
				var lo := Vector2i(floori(minf(a.y, minf(b2.y, cc.y)) / WBIN), floori(minf(a.z, minf(b2.z, cc.z)) / WBIN))
				var hi := Vector2i(floori(maxf(a.y, maxf(b2.y, cc.y)) / WBIN), floori(maxf(a.z, maxf(b2.z, cc.z)) / WBIN))
				for y in range(lo.x, hi.x + 1):
					for z in range(lo.y, hi.y + 1):
						var key := Vector2i(y, z)
						if not sbins.has(key):
							sbins[key] = PackedInt32Array()
						sbins[key].append(t)
			(grid["parts"] as Array).append({"aabb": sbb, "tv": stv, "tn": PackedVector3Array(), "bins": sbins})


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
	# the sign from the gun's own solids where they are known (a thin part's edge, a sample
	# on the far side, or nothing in reach because it is deep inside): the nearest point's
	# plane alone can read inside as out and out as in
	var parts: Array = grid.get("parts", [])
	if parts.is_empty():
		return out if best < reach else Vector4(0, 0, 0, 1)
	if best >= reach:
		if _inside_parts(parts, p):
			return Vector4(0, 0, 0, -reach)
		return Vector4(0, 0, 0, 1)
	if out.w > 0.003:
		return out
	var ins := _inside_parts(parts, p)
	if ins:
		# (inside is inside: at least a touch deep, so a closing finger stops right there)
		out.w = minf(minf(out.w, -0.5 * best), -TOUCH - 0.0001)
	elif out.w < 0.0:
		out.w = 0.5 * best
	return out


## ---- the hand's real flesh (tools/zbuild survivor_hands.json): the bone heads sit near the
## back of the hand, so the palm-side flesh is 15-35 mm thick about them. Contact is tested with
## the skinned mesh itself: its vertices, thinned to one per FLESH_STEP, each with its own skin
## weights (the creases blend between bones), posed exactly as the GPU skins them.
const FLESH_STEP := 0.003
const TOUCH := 0.0006             # how far flesh may press into a surface (it gives a little)


## Per bone (by name): the sample vertices whose heaviest weight is that bone:
## {"b": bone indices (4 a vertex), "w": weights, "o": rest offsets from each bone's head, "n": rest normal}.
static func _flesh(sd: String, step: float = FLESH_STEP) -> Dictionary:
	var ck := "flesh_" + sd + ("" if step == FLESH_STEP else "_%d" % roundi(step * 10000.0))
	if _hr_cache.has(ck):
		return _hr_cache[ck]
	var r := _hand_rig(sd)
	if r.is_empty():
		return {}
	var js: Dictionary = _hr_cache["json"][sd]
	var names: Array = r["names"]
	var heads: Dictionary = r["heads"]
	var pos: Array = js["pos"]
	var nrm: Array = js["nrm"]
	var bi: Array = js["bi"]
	var bw: Array = js["bw"]
	var nv := pos.size() / 3
	var by := {}
	for v in nv:
		var k := 0
		for j in range(1, 4):
			if float(bw[v * 4 + j]) > float(bw[v * 4 + k]):
				k = j
		var dom := int(bi[v * 4 + k])
		if not by.has(dom):
			by[dom] = []
		(by[dom] as Array).append(v)
	var out := {}
	for dom in by:
		var kept: Array[Vector3] = []
		var d := {"b": PackedInt32Array(), "w": PackedFloat32Array(), "o": PackedVector3Array(), "n": PackedVector3Array(), "dom": int(dom), "t": PackedFloat32Array()}
		# (how far along its bone each sample lies, 0 at the joint, 1 at the next: the knuckle's crease is near 0)
		var bn: String = names[dom]
		var e := Vector3.ZERO
		if bn.begins_with("f") and bn.length() == 4 and bn != "fore":
			var fi := int(bn.substr(1, 1))
			var ji := int(bn.substr(3, 1))
			var tp: Array = js["tips"][str(fi)]
			var nxt: Vector3 = heads["f%d_%d" % [fi, ji + 1]] if ji < 3 else Vector3(tp[0], tp[1], tp[2])
			e = nxt - (heads[bn] as Vector3)
		for v in by[dom]:
			var p := Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2])
			var near := false
			for q in kept:
				if q.distance_squared_to(p) < step * step:
					near = true
					break
			if near:
				continue
			kept.append(p)
			var tw := 0.0
			for j in 4:
				tw += float(bw[v * 4 + j]) if float(bw[v * 4 + j]) >= 0.03 else 0.0
			for j in 4:
				var w := float(bw[v * 4 + j])
				var b := int(bi[v * 4 + j])
				d["b"].append(b)
				d["w"].append(w / tw if w >= 0.03 else 0.0)
				d["o"].append(p - (heads[names[b]] as Vector3))
			d["n"].append(Vector3(nrm[v * 3], nrm[v * 3 + 1], nrm[v * 3 + 2]))
			d["t"].append((p - (heads[bn] as Vector3)).dot(e) / e.length_squared() if e != Vector3.ZERO else 0.0)
		out[names[dom]] = d
	_hr_cache[ck] = out
	return out


## The skeleton's 17 bones' global poses (skeleton space), for skinning many points at once.
static func _globals(sk: Skeleton3D) -> Array:
	var g := []
	for i in sk.get_bone_count():
		g.append(sk.get_bone_global_pose(i))
	return g


## The skinned flesh samples of `bones` (names), in the space `to` maps the skeleton to:
## [points, normals] (PackedVector3Array each).
## `skip_root`: leave out a proximal bone's (fN_1) samples nearer its joint than that fraction
## (the knuckle's crease, which squeezes as the finger bends).
static func _flesh_pts(sk: Skeleton3D, bones: Array, to: Transform3D, g: Array = [], skip_root: float = 0.0, step: float = FLESH_STEP) -> Array:
	var fl := _flesh(String(sk.get_meta("side", "r")), step)
	if g.is_empty():
		g = _globals(sk)
	var ps := PackedVector3Array()
	var ns := PackedVector3Array()
	for bn in bones:
		if not fl.has(bn):
			continue
		var d: Dictionary = fl[bn]
		var bb: PackedInt32Array = d["b"]
		var ww: PackedFloat32Array = d["w"]
		var oo: PackedVector3Array = d["o"]
		var nn: PackedVector3Array = d["n"]
		var gd: Transform3D = g[int(d["dom"])]
		var tt: PackedFloat32Array = d["t"]
		var root := skip_root > 0.0 and String(bn).ends_with("_1")
		for s in nn.size():
			if root and tt[s] < skip_root:
				continue
			var p := Vector3.ZERO
			for j in 4:
				var w := ww[s * 4 + j]
				if w > 0.0:
					p += (g[bb[s * 4 + j]] as Transform3D) * oo[s * 4 + j] * w
			ps.append(to * p)
			ns.append((to.basis * (gd.basis * nn[s])).normalized())
	return [ps, ns]


## The least clearance of a set of points (m; negative: inside), with the deepest point's
## index and its way out: Vector4(out.x, out.y, out.z, clearance), and the index in .w of a 2nd value.
static func _least(grid: Dictionary, ps: PackedVector3Array, reach: float) -> Array:
	var best := 1.0
	var at := -1
	var way := Vector3.ZERO
	for i in ps.size():
		var pr := _probe(grid, ps[i], reach)
		if pr.w < best:
			best = pr.w
			at = i
			way = Vector3(pr.x, pr.y, pr.z)
	return [best, at, way]


## The palm's real normal (out of the palm) and metacarpal axis (wrist -> middle knuckle) at
## rest, from the bones themselves: survivor_hands.json's "palm"/"along" lie about 25 deg off
## the palm's skin (the fitted plane of the palm-side skin is within 3 deg of this normal).
static func _palm_axes(sd: String) -> Array:
	var ck := "axes_" + sd
	if _hr_cache.has(ck):
		return _hr_cache[ck]
	var r := _hand_rig(sd)
	var js: Dictionary = _hr_cache["json"][sd]
	var heads: Dictionary = r["heads"]
	var a: Vector3 = ((heads["f3_1"] as Vector3) - (heads["hand"] as Vector3)).normalized()
	var n: Vector3 = a.cross((heads["f5_1"] as Vector3) - (heads["f2_1"] as Vector3)).normalized()
	if n.dot(Vector3(js["palm"][0], js["palm"][1], js["palm"][2])) < 0.0:
		n = -n
	_hr_cache[ck] = [n, a]
	return [n, a]


## The posed palm's normal (out of the palm, toward what it holds) in the space `to` maps the skeleton to.
static func _palm_normal(sk: Skeleton3D, to: Transform3D) -> Vector3:
	var n: Vector3 = _palm_axes(String(sk.get_meta("side", "r")))[0]
	return (to.basis * (sk.get_bone_global_pose(sk.find_bone("hand")).basis * n)).normalized()


## The knuckles' flesh: the proximal phalanges' samples within their first 40 % (what the
## fingers' own joints cannot move off a surface).
static func _knuckle_pts(sk: Skeleton3D, to: Transform3D) -> PackedVector3Array:
	var fl := _flesh(String(sk.get_meta("side", "r")))
	var g := _globals(sk)
	var out := PackedVector3Array()
	for f in range(2, 6):
		var bn := "f%d_1" % f
		var tt: PackedFloat32Array = fl[bn]["t"]
		var pts: PackedVector3Array = _flesh_pts(sk, [bn], to, g)[0]
		for i in pts.size():
			if tt[i] < 0.4:
				out.append(pts[i])
	return out


## Rest a hand on what it holds rather than in it: the palm's and the thumb root's skin is
## pushed out of the surface (at most `most`). Never along the palm's own normal (that is into
## what it holds), and a point whose nearest surface faces the way the palm does is past the
## part's middle (its nearest surface is the far side): it is left to the fingers' wrap.
## Returns the shift (the gun's space).
## (`thumb`: the whole thumb, open, is seated too: a shooting hand's web under a stock's wrist.)
static func _seat_hand(sk: Skeleton3D, to_gun: Transform3D, grid: Dictionary, most: float = 0.025, thumb: bool = false) -> Vector3:
	var np := _palm_normal(sk, to_gun)
	var ps: PackedVector3Array = _flesh_pts(sk, ["hand", "f1_1", "f1_2", "f1_3"] if thumb else ["hand", "f1_1"], to_gun)[0]
	ps.append_array(_knuckle_pts(sk, to_gun))
	var off := Vector3.ZERO
	for it in 20:
		var push := Vector3.ZERO
		var worst := 0.0
		for p in ps:
			var pr := _probe(grid, p + off, 0.025)
			if pr.w >= 1.0:
				continue
			var n := Vector3(pr.x, pr.y, pr.z)
			if n.dot(np) > 0.3:
				continue
			var deficit: float = 0.0004 - pr.w
			if deficit > worst:
				worst = deficit
				push = n * deficit
		if worst <= 0.0002:
			break
		push -= np * maxf(push.dot(np), 0.0)
		if push.length() < 0.0001:
			break
		off += push * 0.7
		if off.length() > most:
			off = off.normalized() * most
			break
	return off


## Close digit f on whatever it holds, like a hand grabbing. The whole digit curls from open
## (15% of the hold's own angles, `base`) toward the hold, all three joints together, until any
## of its skin touches the surface (a curl, as a real grab: not a straight finger swung shut);
## then each joint from the middle one out closes on alone until its part touches too (up to
## 135% of `base`). A digit whose root starts in something first opens at the knuckle (down to
## -0.3 rad) until clear, else keeps its least deep angle, and no point of it may go deeper
## than it started. So each finger lies ON the handle it actually has, thin or fat, at the
## flesh's real thickness. A digit that meets nothing takes the hold's own angles.
static func _wrap_digit(sk: Skeleton3D, f: int, to_gun: Transform3D, grid: Dictionary, base: Array) -> void:
	var axes: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["axes"]
	var bones := [sk.find_bone("f%d_1" % f), sk.find_bone("f%d_2" % f), sk.find_bone("f%d_3" % f)]
	var b := [float(base[0]), float(base[1]), float(base[2])]
	var ang := [b[0] * 0.15, b[1] * 0.15, b[2] * 0.15]
	var apply := func() -> void:
		for j in 3:
			sk.set_bone_pose_rotation(bones[j], Quaternion(axes["f%d_%d" % [f, j + 1]], ang[j]))
	var cl := func(j: int, reach: float) -> PackedFloat32Array:
		var names := []
		for k in range(j, 3):
			names.append("f%d_%d" % [f, k + 1])
		var ps: PackedVector3Array = _flesh_pts(sk, names, to_gun, [], 0.35)[0]
		var out := PackedFloat32Array()
		out.resize(ps.size())
		for i in ps.size():
			out[i] = _probe(grid, ps[i], reach).w
		return out
	var lowest := func(c: PackedFloat32Array) -> float:
		var lo := 1.0
		for x in c:
			lo = minf(lo, x)
		return lo
	apply.call()
	var c: PackedFloat32Array
	# in something already: first curl on through it (a thumb sticking up into a stock's wrist
	# comes round over it), else open at the knuckle until clear
	c = cl.call(0, 0.02)
	if float(lowest.call(c)) < -TOUCH:
		var s0 := [ang[0], ang[1], ang[2]]
		var hi1 := [b[0] * 1.35 + 0.05 if f > 1 else ang[0], b[1] * 1.35 + 0.05, b[2] * 1.35 + 0.05]
		var cleared := false
		for k in range(1, 41):
			for j in 3:
				ang[j] = lerpf(s0[j], hi1[j], k / 40.0)
			apply.call()
			var ck: PackedFloat32Array = cl.call(0, 0.02)
			if float(lowest.call(ck)) >= -TOUCH:
				c = ck
				cleared = true
				break
		if not cleared:
			for j in 3:
				ang[j] = s0[j]
			apply.call()
	if float(lowest.call(c)) < -TOUCH:
		var best_a: float = ang[0]
		var best_c: float = lowest.call(c)
		var best_cs := c
		while float(lowest.call(c)) < -TOUCH and ang[0] > -0.3:
			ang[0] -= 0.05
			apply.call()
			c = cl.call(0, 0.02)
			if float(lowest.call(c)) > best_c + 0.0005:
				best_c = lowest.call(c)
				best_a = ang[0]
				best_cs = c
		if float(lowest.call(c)) < -TOUCH:
			ang[0] = best_a
			apply.call()
			c = best_cs
	var floor_c := PackedFloat32Array()
	var deep := false
	for x in c:
		floor_c.append(minf(x, 0.0) - TOUCH)
		deep = deep or x < -0.006
	var reach := 0.02 if deep else 0.008
	# (each joint's points are the tail of the whole digit's: bones j..3)
	var hit := func(j: int) -> bool:
		var now: PackedFloat32Array = cl.call(j, reach)
		var off := floor_c.size() - now.size()
		for i in now.size():
			if now[i] < floor_c[i + off]:
				return true
		return false
	# 1. the curl: every joint from where it is toward 135% of the hold, together (the thumb's
	# metacarpal stays where the palm was seated with it: it is the ball of the thumb)
	var a0 := [ang[0], ang[1], ang[2]]
	var hi := [b[0] * 1.35 + 0.05 if f > 1 else ang[0], b[1] * 1.35 + 0.05, b[2] * 1.35 + 0.05]
	var set_u := func(u: float) -> void:
		for j in 3:
			ang[j] = lerpf(a0[j], hi[j], u)
		apply.call()
	var u_hold := 1.0 / 1.35
	var lo_u := 0.0
	var met := false
	var u := 0.0
	while u < 1.0:
		u = minf(u + 0.01, 1.0)
		set_u.call(u)
		if hit.call(0):
			met = true
			break
		lo_u = u
	if not met:
		set_u.call(u_hold)                      # touching nothing: the hold's own shape
		return
	var up_u := u
	for it in 3:
		var mid := (lo_u + up_u) * 0.5
		set_u.call(mid)
		if hit.call(0):
			up_u = mid
		else:
			lo_u = mid
	set_u.call(lo_u)
	# 2. the middle and tip joints close on alone until their part touches too
	for j in [1, 2]:
		var step := 0.012
		var top: float = hi[j]
		while ang[j] + step <= top:
			ang[j] += step
			apply.call()
			if hit.call(j):
				ang[j] -= step
				apply.call()
				break


## The triangles of digit f's skin (as vertex indices; cached per side): those whose three
## corners are weighted mostly to that digit's bones.
static func _digit_tris(sd: String, f: int) -> PackedInt32Array:
	var ck := "dtris_%s_%d" % [sd, f]
	if _hr_cache.has(ck):
		return _hr_cache[ck]
	var js: Dictionary = _hr_cache["json"][sd]
	var names: Array = _hand_rig(sd)["names"]
	var bi: Array = js["bi"]
	var bw: Array = js["bw"]
	var tris: Array = js["tris"]
	var mine := {}
	for v in bw.size() / 4:
		var k := 0
		for j in range(1, 4):
			if float(bw[v * 4 + j]) > float(bw[v * 4 + k]):
				k = j
		var bn: String = names[int(bi[v * 4 + k])]
		if bn.begins_with("f%d_" % f):
			mine[v] = true
	var out := PackedInt32Array()
	for t in tris.size() / 3:
		if mine.has(int(tris[t * 3])) and mine.has(int(tris[t * 3 + 1])) and mine.has(int(tris[t * 3 + 2])):
			out.append_array([int(tris[t * 3]), int(tris[t * 3 + 1]), int(tris[t * 3 + 2])])
	_hr_cache[ck] = out
	return out


## Whether any of the gun's surface lies inside digit f's skin, deeper than `depth` from it
## (a thin part, a guard's bow, an edge, that the finger closed over between its sample points).
static func _engulfed(sk: Skeleton3D, f: int, to_gun: Transform3D, grid: Dictionary, depth: float = 0.0015) -> bool:
	var sd := String(sk.get_meta("side", "r"))
	var tri := _digit_tris(sd, f)
	if tri.is_empty():
		return false
	var js: Dictionary = _hr_cache["json"][sd]
	var heads: Dictionary = _hand_rig(sd)["heads"]
	var names: Array = _hand_rig(sd)["names"]
	var pos: Array = js["pos"]
	var bi: Array = js["bi"]
	var bw: Array = js["bw"]
	var g := _globals(sk)
	var cache := {}
	var tv := PackedVector3Array()
	var bb := AABB()
	for i in tri.size():
		var v := tri[i]
		if not cache.has(v):
			var p0 := Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2])
			var p := Vector3.ZERO
			for j in 4:
				var w := float(bw[v * 4 + j])
				if w > 0.0:
					var b := int(bi[v * 4 + j])
					p += (g[b] as Transform3D) * (p0 - (heads[names[b]] as Vector3)) * w
			cache[v] = to_gun * p
		tv.append(cache[v])
		bb = AABB(tv[0], Vector3.ZERO) if i == 0 else bb.expand(tv[i])
	var bins := {}
	for t in tv.size() / 3:
		var a := tv[t * 3]
		var b2 := tv[t * 3 + 1]
		var c := tv[t * 3 + 2]
		var lo := Vector2i(floori(minf(a.y, minf(b2.y, c.y)) / WBIN), floori(minf(a.z, minf(b2.z, c.z)) / WBIN))
		var hi := Vector2i(floori(maxf(a.y, maxf(b2.y, c.y)) / WBIN), floori(maxf(a.z, maxf(b2.z, c.z)) / WBIN))
		for y in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var key := Vector2i(y, z)
				if not bins.has(key):
					bins[key] = PackedInt32Array()
				bins[key].append(t)
	var part := [{"aabb": bb, "tv": tv, "bins": bins}]
	var verts: Array = cache.values()
	var lo3 := Vector3i(((bb.position) / CELL).floor())
	var hi3 := Vector3i(((bb.end) / CELL).floor())
	for x in range(lo3.x, hi3.x + 1):
		for y in range(lo3.y, hi3.y + 1):
			for z in range(lo3.z, hi3.z + 1):
				var cell = grid.get(Vector3i(x, y, z))
				if cell == null:
					continue
				for q4: Vector4 in cell[0]:
					if q4.w > 0.0:
						continue
					var q := Vector3(q4.x, q4.y, q4.z)
					if not bb.has_point(q) or not _inside_parts(part, q):
						continue
					# deep enough to matter: off every skin vertex by more than `depth`
					var near := INF
					for v in verts:
						near = minf(near, (v as Vector3).distance_squared_to(q))
					if near > depth * depth:
						return true
	return false


## A digit the wrap left in something (no curl and no opening of its knuckle clears it: a thumb
## under a receiver, a finger in a guard): every knuckle angle and curl of the rest is tried
## and the one clear of it nearest the hold is kept (else the least deep).
static func _rescue_digit(sk: Skeleton3D, f: int, to_gun: Transform3D, grid: Dictionary, base: Array) -> void:
	var names := ["f%d_1" % f, "f%d_2" % f, "f%d_3" % f]
	var least := func() -> float:
		var c := float(_least(grid, _flesh_pts(sk, names, to_gun, [], 0.35)[0], 0.02)[0])
		if c >= -TOUCH and _engulfed(sk, f, to_gun, grid):
			c = -TOUCH - 0.0005
		return c
	if float(least.call()) >= -TOUCH:
		return
	var axes: Dictionary = _hand_rig(String(sk.get_meta("side", "r")))["axes"]
	var bones := [sk.find_bone(names[0]), sk.find_bone(names[1]), sk.find_bone(names[2])]
	var keep := []
	for j in 3:
		keep.append(sk.get_bone_pose_rotation(bones[j]))
	var best := []
	var best_c := -INF
	var best_d := INF
	for i in 17:
		var k0 := -0.3 + i * 0.1
		for m in 10:
			var u := m * 0.15
			var a := [k0, float(base[1]) * u, float(base[2]) * u]
			for j in 3:
				sk.set_bone_pose_rotation(bones[j], Quaternion(axes[names[j]], a[j]))
			var c: float = least.call()
			var d := absf(k0 - float(base[0])) + absf(u - 1.0)
			var ok := c >= -TOUCH
			if (ok and (best_c < -TOUCH or d < best_d)) or (not ok and best_c < -TOUCH and c > best_c):
				best = a
				best_c = c
				best_d = d
	for j in 3:
		sk.set_bone_pose_rotation(bones[j], Quaternion(axes[names[j]], best[j]) if not best.is_empty() else keep[j])


## Put a digit on its target (aim_digit), then, while its skin is in something, move the target
## out of it (along the way out of its deepest point) and aim again: a thumb along a frame, a
## pad on a trigger blade, at the flesh's real thickness.
static func _aim_clear(sk: Skeleton3D, f: int, target: Vector3, pad: float, k2: float, k3: float, to_gun: Transform3D, grid: Dictionary) -> void:
	var t := target
	var names := ["f%d_1" % f, "f%d_2" % f, "f%d_3" % f]
	var best_t := t
	var best_c := -INF
	for it in 8:
		aim_digit(sk, f, t, pad, k2, k3)
		if grid.is_empty():
			return
		var l := _least(grid, _flesh_pts(sk, names, to_gun, [], 0.35)[0], 0.02)
		if float(l[0]) >= -TOUCH:
			return
		if float(l[0]) > best_c:
			best_c = l[0]
			best_t = t
		var way: Vector3 = to_gun.basis.inverse() * (l[2] as Vector3)
		t += way.normalized() * minf(-float(l[0]) + 0.001, 0.004)
	# still in: the target moved a little round where it was asked (gun space: forward, down,
	# out to either side), the least deep kept
	var gb := to_gun.basis.inverse()
	for dz in [0.0, -0.002, -0.004, -0.006]:
		for dy in [0.0, -0.003, -0.006, 0.003]:
			for dx in [0.0, -0.003, 0.003]:
				var tt: Vector3 = target + gb * Vector3(dx, dy, dz)
				aim_digit(sk, f, tt, pad, k2, k3)
				var c := float(_least(grid, _flesh_pts(sk, names, to_gun, [], 0.35)[0], 0.02)[0])
				if c > best_c:
					best_c = c
					best_t = tt
				if c >= -TOUCH:
					return
	aim_digit(sk, f, best_t, pad, k2, k3)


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
		var v: Array = d[key]
		if String(key).ends_with(":seat"):
			_hold_cache[key] = Vector3(v[0], v[1], v[2])
		elif String(key).ends_with(":hand") or String(key).ends_with(":palm"):
			_hold_cache[key] = Transform3D(Basis(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8])), Vector3(v[9], v[10], v[11]))
		elif String(key).ends_with(":wrist"):
			_hold_cache[key] = Quaternion(v[0], v[1], v[2], v[3])
		else:
			var hold := []
			for q in v:
				hold.append(Quaternion(q[0], q[1], q[2], q[3]))
			_hold_cache[key] = hold


## The solved holds as JSON-ready data: all of them, or only the given models' ("<model>:...").
static func holds_data(models: Array = []) -> Dictionary:
	var d := {}
	for key in _hold_cache:
		if not models.is_empty() and not models.has(String(key).get_slice(":", 0)):
			continue
		var v = _hold_cache[key]
		if v is Vector3:
			d[key] = [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)]
		elif v is Transform3D:
			var t: Transform3D = v
			var arr := []
			for c in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
				arr.append_array([snappedf(c.x, 0.00001), snappedf(c.y, 0.00001), snappedf(c.z, 0.00001)])
			d[key] = arr
		elif v is Quaternion:
			d[key] = [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001), snappedf(v.w, 0.00001)]
		else:
			var arr := []
			for q: Quaternion in v:
				arr.append([snappedf(q.x, 0.00001), snappedf(q.y, 0.00001), snappedf(q.z, 0.00001), snappedf(q.w, 0.00001)])
			d[key] = arr
	return d


static func save_holds(path: String = HOLDS_PATH, models: Array = []) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(holds_data(models)))
	f.close()


## ---- second holds (a magazine, a cell, a canister grip): the gun's builder lists them in the
## root meta "extra_holds", an Array of {"name": "mag", "side": "l", "node": the item (a Node3D
## under the root, at its rest), "palm": {knuckle, n, along, fore} in the item's own space (as
## _palm_xf), "pose": "underhand", "thumb": its pad's target (item space), "aims": more [digit,
## target (item space), pad, k2, k3]}. Each is solved on the gun at rest like the main holds
## (the palm seated, the fingers wrapped on the item and whatever is round it) and baked as
## "<model>:<side>:<name>" (the 15 finger rotations), ":hand" (the hand bone's transform in the
## item's space) and ":wrist" (the wrist bone's rotation). A reload then moves the hand onto the
## item wherever the item is:
##     var sk: Skeleton3D = lh.get_meta("hand_skel")
##     WM.hold_blend(sk, "mag", w)                       # the fingers (and wrist) toward the mag grip
##     lh.transform = lh.transform.interpolate_with(WM.hold_node_xf(lh, mag_xf, "mag"), w)
## (mag_xf: the item's transform in lh's parent's space, e.g. root-space) and back with w -> 0;
## hand_open(sk, 0) restores the main hold's fingers (the wrist: hold_blend(sk, name, 0)).
static func _extra_holds(root: Node3D, grid: Dictionary, holds = null) -> void:
	for e: Dictionary in (root.get_meta("extra_holds", []) if holds == null else holds):
		var item: Node3D = e["node"]
		var sd: String = e.get("side", "l")
		var key := "%s:%s:%s" % [_build_model, sd, e["name"]]
		_load_holds()
		if _hold_cache.has(key) and _hold_cache.has(key + ":hand"):
			continue
		# the item's rest transform in the root's space; a temporary hand there
		var ixf := Transform3D.IDENTITY
		var n: Node = item
		while n != null and n != root:
			ixf = (n as Node3D).transform * ixf
			n = n.get_parent()
		var tmp := Node3D.new()
		root.add_child(tmp)
		tmp.transform = ixf
		var p: Dictionary = e["palm"]
		var palm := {"knuckle": p["knuckle"], "n": p["n"], "along": p["along"], "fore": p["fore"]}
		var aims := []
		if e.has("thumb"):
			aims.append([1, e["thumb"], 1.0, 0.1, 0.05])
		for x in e.get("aims", []):
			aims.append(x)
		var g := {"lazy": [root, [ixf * (p["knuckle"] as Vector3)], 0.13]}
		_real_hand(tmp, sd, Vector3.ZERO, Vector3(0, 0, 1), p["fore"], e.get("pose", "underhand"), aims, g, palm, INF, e["name"])
		var sk: Skeleton3D = tmp.get_meta("hand_skel") if tmp.has_meta("hand_skel") else null
		if sk != null:
			_hold_cache[key + ":hand"] = sk.transform * sk.get_bone_global_pose(sk.find_bone("hand"))
			_hold_cache[key + ":wrist"] = sk.get_bone_pose_rotation(sk.find_bone("hand"))
		_hold_cache.erase(key + ":seat")
		root.remove_child(tmp)
		tmp.free()


static func _hold_key(sk: Skeleton3D, name: String) -> String:
	return name if name.count(":") >= 2 else "%s:%s:%s" % [sk.get_meta("model", ""), sk.get_meta("side", "r"), name]


## Blend a rigged hand's fingers from its main hold (w 0) to its second hold `name` (w 1);
## `wrist`: the wrist bone too (from the main hold's bend to the second hold's).
static func hold_blend(sk: Skeleton3D, name: String, w: float, wrist: bool = true) -> void:
	_load_holds()
	var key := _hold_key(sk, name)
	var hold: Array = sk.get_meta("hold", [])
	if not _hold_cache.has(key) or hold.is_empty():
		return
	var to: Array = _hold_cache[key]
	for i in HAND_BONES_F.size():
		sk.set_bone_pose_rotation(sk.find_bone(HAND_BONES_F[i]), (hold[i] as Quaternion).slerp(to[i], w))
	if wrist and _hold_cache.has(key + ":wrist"):
		var w0: Quaternion = sk.get_meta("wrist_hold", Quaternion.IDENTITY)
		var wq: Quaternion = w0.slerp(_hold_cache[key + ":wrist"], w)
		sk.set_bone_pose_rotation(sk.find_bone("hand"), wq)
		sk.set_meta("wrist_base", wq)          # (the rig's _hand / _drop_forearm turn the wrist from here)


## Whether second hold `name` is baked for this hand.
static func has_hold(sk: Skeleton3D, name: String) -> bool:
	_load_holds()
	return _hold_cache.has(_hold_key(sk, name) + ":hand")


## The hand bone's transform in the item's space for second hold `name` (IDENTITY if not baked).
static func hold_hand_xf(sk: Skeleton3D, name: String) -> Transform3D:
	_load_holds()
	return _hold_cache.get(_hold_key(sk, name) + ":hand", Transform3D.IDENTITY)


## Where the hand node must go (its parent's space) so that, with the wrist as it is now, the
## hand sits on the item (at `item_xf`, the parent's space) as second hold `name` has it.
static func hold_node_xf(hand_node: Node3D, item_xf: Transform3D, name: String) -> Transform3D:
	var sk: Skeleton3D = hand_node.get_meta("hand_skel")
	var hb := sk.transform * sk.get_bone_global_pose(sk.find_bone("hand"))
	return item_xf * hold_hand_xf(sk, name) * hb.affine_inverse()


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
	var ok: bool = ResourceLoader.exists("res://assets/zombies/hands_albedo.png") and (_hr_cache.get("json", {}) as Dictionary).get("r", {}).has("uv_hand")
	if not ok and not _hand_tex_warned:
		_hand_tex_warned = true
		push_warning("hands: survivor_hands.json has no uv_hand, so the hands fall back to the body skin (run tools/zbuild/hand_texture.py)")
	return ok
static var _hand_tex_warned := false


## Place a hand by its palm instead of a fist round a handle: the middle knuckle (the f3_1
## joint) at `knuckle`, the palm's skin facing `n` (toward what it holds), the metacarpals
## (wrist -> middle knuckle) running along `along`; the forearm comes in along `fore` (elbow ->
## wrist) and the wrist bends to suit (a canted wrist). The palm axes are the bones' own
## (_palm_axes), so a dict means what it says: n = (1, 0, 0) is a palm flat on a left panel.
## Returns [the forearm's transform (elbow at its origin), the wrist bone's rotation].
static func _palm_xf(sd: String, knuckle: Vector3, n_t: Vector3, a_t: Vector3, fore_t: Vector3) -> Array:
	var r := _hand_rig(sd)
	var heads: Dictionary = r["heads"]
	var ax := _palm_axes(sd)
	var n_r: Vector3 = ax[0]
	var xr: Vector3 = ax[1]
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
	if with_arms and res.get("lh") != null:
		_attach_holds(model, res)
	return res


## ---- the gunsmith's attachments (weapon_rig.refresh_attachments hangs them; the holds on them
## are solved here at build and baked with the gun's other holds).
## Per gun, how a grip upgrade is fitted ("grip"):
##   "vfg"  (default) a vertical foregrip on the handguard at grip_mount, and the support hand
##          re-posed onto it, held like a pistol grip (baked "<model>:l:vfg<level>", one a level:
##          the angled grips differ)
##   "stop" a hand stop: a short lug ahead of the support hand (a pump gun's on its pump, a double
##          rifle's on its fore-end: "on" names the builder's node and "at" the spot in it); the
##          hold stays as it is
##   "post" the vertical post, not held (a gun whose support hand already has a grip of its own)
## and "stock": "pistol" for the handguns' short rods (narrow, ending 0.10 behind the mount, clear
## of the support wrist).
const ATTACH := {
	"pistol": {"grip": "stop", "stock": "pistol"},
	"revolver": {"grip": "stop", "stock": "pistol"},
	"finest": {"grip": "stop", "stock": "pistol"},
	"shotgun": {"grip": "stop", "on": "pump", "at": Vector3(0.0, -0.031, -0.125)},
	"elephant": {"grip": "stop", "on": "hinge", "at": Vector3(0.0, -0.011, -0.198)},
	"rpg": {"grip": "post"},
	"flamer": {"grip": "post"},
}


static func attach_spec(model: String) -> Dictionary:
	var d: Dictionary = {"grip": "vfg", "stock": ""}
	d.merge(ATTACH.get(model, {}), true)
	return d


## The vertical foregrip's post at level g (1-3) in grip_mount's space: [centre, basis, size].
## (The angled grips lean their foot forward, as real angled foregrips do: the hand's knuckles
## then rise toward the muzzle in line with a forearm coming up from below, the wrist near straight.)
static func vfg_post(g: int) -> Array:
	return [Vector3(0, -0.035, 0), Basis.from_euler(Vector3(0.15 * (g - 1), 0, 0)), Vector3(0.026, 0.06 + g * 0.008, 0.03)]


## The grip upgrade's parts on `gm` (grip_mount) at level g, in the gun's style.
static func grip_parts(gm: Node3D, g: int, style: String) -> void:
	if g <= 0:
		return
	var mats := [null, Art.mat("gunmetal", Color(0.5, 0.5, 0.5), 2, 3.0), Art.mat("olive", Color.WHITE, 2, 3.0), Art.mat("metal", Color.WHITE, 2, 3.0)]
	var mt: Material = mats[g]
	if style == "stop":
		# a hand stop: a short lug under the fore-end, ahead of the hand (it rides with it)
		part(gm, Vector3(0.022, 0.014 + g * 0.002, 0.02), Vector3(0, -0.007, 0), mt)
		return
	var post := vfg_post(g)
	part(gm, post[2], post[0], mt, (post[1] as Basis).get_euler())
	part(gm, Vector3(0.03, 0.012, 0.06), Vector3(0, -0.002, 0), mt)
	if g == 3:
		# the bipod's folded feet out of the grip's foot (below the hand)
		var pb: Basis = post[1]
		var foot: Vector3 = (post[0] as Vector3) + pb * Vector3(0, -(post[2] as Vector3).y * 0.5 - 0.012, 0.0)
		for x in [-0.008, 0.008]:
			part(gm, Vector3(0.007, 0.03, 0.007), foot + pb * Vector3(x, 0, 0), mats[3], (pb * Basis.from_euler(Vector3(0, 0, -0.25 if x < 0 else 0.25))).get_euler())


## The stock upgrade's parts on `sm` (stock_mount) at level s.
static func stock_parts(sm: Node3D, s: int, style: String) -> void:
	if s <= 0:
		return
	var smat: Material = Art.mat("gunmetal", Color.WHITE, 2, 3.0) if s < 3 else Art.mat("metal", Color(0.9, 0.85, 0.7), 2, 3.0)
	var cloth: Material = Art.mat("cloth", Color(0.3, 0.3, 0.3), 2, 3.0)
	if style == "pistol":
		# a handgun's shoulder stock: two thin rods close together, the pad 0.10 behind the mount
		for x in [0.010, -0.010]:
			part(sm, Vector3(0.008, 0.008, 0.10), Vector3(x, 0.0, 0.05), smat)
		part(sm, Vector3(0.04, 0.075, 0.018), Vector3(0, -0.01, 0.105), cloth if s >= 2 else smat)
		return
	part(sm, Vector3(0.012, 0.012, 0.12), Vector3(0.016, 0.0, 0.05), smat)
	part(sm, Vector3(0.012, 0.012, 0.12), Vector3(-0.016, 0.0, 0.05), smat)
	part(sm, Vector3(0.045, 0.085, 0.022), Vector3(0, -0.01, 0.11), cloth if s >= 2 else smat)
	if s >= 2:
		part(sm, Vector3(0.035, 0.018, 0.08), Vector3(0, 0.03, 0.05), cloth)


const VFG_PALM := {"knuckle": Vector3(-0.040, -0.026, -0.004), "n": Vector3(1, 0, 0), "along": Vector3(0, 0.05, -1.0), "fore": Vector3(0.55, 0.3, -0.78),
	"thumb": Vector3(-0.03, 0.03, -0.06)}


## The support hand on the vertical foregrip at level g, a palm dict in grip_mount's space: held
## like a pistol grip, the palm on the post's left side, the index just under the rail, the
## knuckles at its front-left edge and the fingers round its front, the thumb forward along the
## handguard's left side (pointing at the target); the forearm up from below, behind and outside
## (study_1 S5, study_3 U). Per gun: HOLD_SPECS[model]["vfg_palm"] or a root
## meta "vfg_palm" (the same dict, grip_mount space, for the post upright; VFG_PALM by default).
static func vfg_palm(root: Node3D, g: int) -> Dictionary:
	var post := vfg_post(g)
	var c: Vector3 = post[0]
	var b: Basis = post[1]
	var p: Dictionary = hold_spec(root, "vfg_palm", VFG_PALM)
	var out := {"knuckle": c + b * (p["knuckle"] as Vector3), "n": b * (p["n"] as Vector3), "along": b * (p["along"] as Vector3),
		"fore": p["fore"], "pose": p.get("pose", "grip")}
	if p.has("thumb"):
		out["thumb"] = c + b * (p["thumb"] as Vector3)
	return out


## The holds on a gun's attachments, solved (or loaded) at build: the vertical foregrip at each level.
static func _attach_holds(model: String, res: Dictionary) -> void:
	if attach_spec(model)["grip"] != "vfg" or res.get("grip_mount") == null:
		return
	var root: Node3D = res["root"]
	var gm: Node3D = res["grip_mount"]
	_build_model = model
	_load_holds()
	for g in range(1, 4):
		var name := "vfg%d" % g
		var key := "%s:l:%s" % [model, name]
		if _hold_cache.has(key) and _hold_cache.has(key + ":hand"):
			continue
		# the post there for the solve only (the rig hangs the real one)
		var tmp := Node3D.new()
		gm.add_child(tmp)
		grip_parts(tmp, g, "vfg")
		var p := vfg_palm(root, g)
		var e := {"name": name, "side": "l", "node": gm, "palm": p, "pose": p["pose"]}
		if p.has("thumb"):
			e["thumb"] = p["thumb"]
		_extra_holds(root, {}, [e])
		gm.remove_child(tmp)
		tmp.free()


## Make second hold `name` (baked, see _extra_holds) the hand's own hold: its fingers and wrist
## become what hand_open(sk, 0) / the rig's _restore_hold come back to ("" puts the main hold back).
static func use_hold(sk: Skeleton3D, name: String) -> void:
	if not sk.has_meta("hold_main"):
		sk.set_meta("hold_main", sk.get_meta("hold", []))
		sk.set_meta("wrist_main", sk.get_meta("wrist_hold", Quaternion.IDENTITY))
	var hold: Array = sk.get_meta("hold_main")
	var wq: Quaternion = sk.get_meta("wrist_main")
	if name != "":
		_load_holds()
		var key := _hold_key(sk, name)
		if _hold_cache.has(key):
			hold = _hold_cache[key]
			wq = _hold_cache.get(key + ":wrist", wq)
	_set_hold(sk, hold)
	sk.set_meta("wrist_hold", wq)
	sk.remove_meta("wrist_base")
	sk.set_bone_pose_rotation(sk.find_bone("hand"), wq)
	sk.set_meta("hold_name", name)


## The wrist's bend (degrees) for the hand bone's rotation `q` (relative to the forearm), as the
## hand-clip probe measures it: x flexion (+, toward the palm) / extension (-), y radial (+,
## toward the thumb) / ulnar (-) deviation.
static func wrist_angles(sd: String, q: Quaternion) -> Vector2:
	var ck := "wax_" + sd
	if not _hr_cache.has(ck):
		var r := _hand_rig(sd)
		var heads: Dictionary = r["heads"]
		var js: Dictionary = _hr_cache["json"][sd]
		var f0: Vector3 = ((heads["hand"] as Vector3) - (heads["fore"] as Vector3)).normalized()
		var m0: Vector3 = ((heads["f3_1"] as Vector3) - (heads["hand"] as Vector3)).normalized()
		var pv := Vector3(js["palm"][0], js["palm"][1], js["palm"][2])
		var n0: Vector3 = (pv - f0 * pv.dot(f0)).normalized()
		var r0: Vector3 = f0.cross(n0)
		if r0.dot((heads["f1_1"] as Vector3) - (heads["hand"] as Vector3)) < 0.0:
			r0 = -r0
		_hr_cache[ck] = [f0, m0, n0, r0, Vector2(rad_to_deg(atan2(m0.dot(n0), m0.dot(f0))), rad_to_deg(atan2(m0.dot(r0), m0.dot(f0))))]
	var a: Array = _hr_cache[ck]
	var mv: Vector3 = q * (a[1] as Vector3)
	return Vector2(rad_to_deg(atan2(mv.dot(a[2]), mv.dot(a[0]))), rad_to_deg(atan2(mv.dot(a[3]), mv.dot(a[0])))) - (a[4] as Vector2)


## How far (degrees) a wrist bend lies past the limits (flexion 75, extension 70, radial 25,
## ulnar 40, less `margin`): 0 when inside.
static func wrist_excess(sd: String, q: Quaternion, margin: float = 3.0) -> float:
	var a := wrist_angles(sd, q)
	return maxf(maxf(a.x - (75.0 - margin), -a.x - (70.0 - margin)), 0.0) + maxf(maxf(a.y - (25.0 - margin), -a.y - (40.0 - margin)), 0.0)


## ---- per-part contact grids (the rig's _clear_hand): the surface of `node`'s own meshes (minus
## the `skip` subtrees), in the node's own frame, sampled once and kept on the node as meta `meta`.
## part_grid_start reads the meshes (main thread) and samples them on a worker thread, so a gun's
## grids cost nothing on the frame (the rig starts them as the gun is built); part_grid returns
## the grid, waiting for its sampling if it is still running (or doing it now if never started).
static func part_grid_start(node: Node3D, skip: Array = [], meta: String = "contact_grid") -> void:
	if node.has_meta(meta):
		return
	var bb := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("arm") or m.skin != null:
			continue
		if skip.any(func(sn): return sn != null and (sn == m or (sn as Node).is_ancestor_of(m))):
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != node:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var b: AABB = (node as MeshInstance3D).get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	if first:
		node.set_meta(meta, {})
		return
	var centers := [bb.get_center()]
	var radius := bb.size.length() * 0.5 + 0.01
	var meshes := _grid_meshes(node, centers, radius, skip)
	var out := [null]                 # (the worker writes only this slot; nothing else is shared)
	var task := WorkerThreadPool.add_task(func(): _grid_job(meshes, centers, radius, bb, out), false, "hand contact grid")
	node.set_meta(meta, {"task": task, "out": out})


static func _grid_job(meshes: Array, centers: Array, radius: float, bb: AABB, out: Array) -> void:
	var g := _grid_build(meshes, centers, radius, true, {})
	g["aabb"] = bb
	out[0] = g


static func part_grid(node: Node3D, skip: Array = [], meta: String = "contact_grid") -> Dictionary:
	if not node.has_meta(meta):
		part_grid_start(node, skip, meta)
	var j: Dictionary = node.get_meta(meta)
	if j.has("task"):
		WorkerThreadPool.wait_for_task_completion(j["task"])
		var g: Dictionary = j["out"][0]
		node.set_meta(meta, g)
		return g
	return j


## Forget the grids sampled on `node` and its ancestors up to `root` (its meshes changed: the
## gunsmith's attachments); a job still running is waited for first.
static func part_grid_drop(node: Node, root: Node) -> void:
	var n := node
	while n != null:
		for k in n.get_meta_list():
			if String(k) == "contact_grid" or String(k).begins_with("body_grid"):
				var j = n.get_meta(k)
				if j is Dictionary and (j as Dictionary).has("task"):
					WorkerThreadPool.wait_for_task_completion(j["task"])
				n.remove_meta(k)
		if n == root:
			break
		n = n.get_parent()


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


