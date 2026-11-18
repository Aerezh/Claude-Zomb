## The .357's reload (scripts/guns/revolver.gd builds the gun, tools/blender/snub357.py the model):
## a Taurus 856, the six-shot swing-out double action, reloaded the real way with a twist-knob
## (HKS pattern) speedloader: the Universal Revolver Reload.
##
## The real procedure (S&W-pattern lockwork: the thumbpiece is PUSHED FORWARD, the crane swings
## the cylinder out to the LEFT):
##   - the gun comes back from the target into the workspace in front of the chest, still in both
##     hands; the shooting thumb pushes the cylinder release forward (the hammer stays down: the
##     latch won't work with it cocked), the trigger finger comes out along the frame;
##   - the support hand slides under the trigger guard and its middle and ring fingers PUSH the
##     cylinder out through the frame window (pushed, not flicked: a flick bends the crane); the
##     support thumb wraps the cylinder's left side and traps it, and the support hand now holds
##     the gun by the cylinder, the shooting hand lets go of the grip;
##   - muzzle straight up so the cases fall clear; the shooting hand, flat, strikes the ejector rod
##     ONCE, sharply and through its full stroke (no pumping); the star lifts the six rims (on a
##     2-inch gun the stroke is short, about 2/3 of the case, so gravity finishes the job) and the
##     rod spring snaps it back when the palm comes off;
##   - muzzle down, the cylinder's rear face toward the eyes; the shooting hand fetches the
##     speedloader from the pocket, held by its BODY (never the knob), lines the noses up with the
##     chambers (the slow, delicate step: a small wiggle until they drop in), runs it down onto the
##     cylinder, and twists the knob clockwise (seen from behind, about a quarter turn; the support
##     thumb pins the cylinder so it can't turn with it): the rounds drop the last few mm;
##   - the empty loader is let fall; the shooting hand takes the grip again from below while the
##     support thumb pushes the cylinder home (it turns a few degrees until the stop drops into a
##     notch: the click); both hands back into the firing grip, out to the target.
## Sources: the research brief's .357 section and scratchpad me/research/revolver.json (RevolverGuy
## "RG101: The Universal Revolver Reload", Gun Digest "Speedloader Techniques for the Revolver" and
## "The Art of Revolver Reloading", Lucky Gunner's speedloader pieces, Handguns, American Rifleman
## "Rapid Reloads For Revolvers", the S&W Model 15 manual T.O. 11W3-4-2-51); checked again by search
## here: American Rifleman's Taurus 856UL test ("the cylinder yoke ... swung out easily to the left
## side when the cylinder release was pressed forward (toward the muzzle)", an S&W-style release),
## RevolverGuy/Cunningham excerpts ("Flatten your right hand and swiftly strike the ejector rod one
## time with your palm"; "the most delicate part ... is aligning each cartridge with a charge-hole";
## "a slight downward cant to ensure the cartridges remain seated"; "Using your dominant hand, grab
## the grip ... At the same time, use your support hand to close the cylinder").
##
## Variants (game balance: the old flat 2.4 s):
##   partial (rounds still live): 2.45 s. A speed reload dumps them all: the live rounds slide
##     straight out of the chambers with the strike and fall as live rounds; the speedloader brings
##     six (or what the reserve allows). (The dumped live rounds are not taken off the count: the
##     loader tops the gun up to six from the reserve as before. The brief's other partial, picking
##     out only the fired cases and thumbing loose rounds in one by one at 1.55 s + 0.8 s a round,
##     runs past the 15% budget from two fired rounds on, so the speed reload serves both.)
##   empty (all six fired): 2.6 s (+8%): the same, plus a 0.15 s beat after the strike, the palm
##     still on the rod, while the fired cases (expanded against the chamber walls) slide off the
##     star one after another and the last drags out late.
## Beats (s, the partial; in the empty one everything after 0.47 is 0.15 s later). The gun's poses
## (camera space) are kept to moderate turns so the rig's springs carry them without tumbling:
##   W  (0.12) the workspace: in toward the middle, up and close, turned in, rolled left side down
##   UP (0.36) muzzle up, chin high left of centre: its top toward the eyes, the cylinder on its left
##   DN (0.82) muzzle down and raised into view: the chambers' mouths up toward the eyes, the grip
##             out to the right (reached through level, never by rolling over)
##   CL (1.72) back toward level, still rolled left, for the close
##   0.00-0.12  the gun back and down into the workspace; the right thumb up onto the thumbpiece,
##              the trigger finger straight along the frame; the left hand peels off (from 0.03)
##   0.08-0.11  the thumbpiece pushed forward 3 mm: the latch click ("open", its stop knock 0.1 s on)
##   0.03-0.13  the left hand under the guard, middle and ring fingertips on the cylinder's right
##   0.11-0.25  the fingers push the cylinder out to the left (crane 0 -> 1.5 rad, 2 deg past at
##              0.20, settled 0.25); the left hand takes the gun by the cylinder (0.13-0.21): the
##              cylinder in its palm from below, the fingers round it, the thumb over its outer side
##   0.20-0.32  the right hand lets go of the grip and comes up flat over the muzzle; the gun turns
##              muzzle up in the left hand (W -> UP by 0.36)
##   0.36-0.41  anticipation: the palm draws back (0.39), the gun braced 4 mm up into it
##   0.41-0.45  the strike: the heel of the palm drives the rod its full 19 mm ("eject" on contact at
##              0.45); the gun jolts down 12 mm; the cases slide off the star and fall (the live
##              rounds of a partial at once, 0.46-0.50; the fired cases of an empty one by one over
##              0.17 s, the expanded brass dragging)
##   0.47-0.55  the palm comes off, the star snaps home on its spring (0.50-0.54)
##   0.50-0.82  the gun turns muzzle down through level (UP -> DN); the right hand down to the
##              pocket (out of view 0.64-0.72, a cloth rustle at 0.66) and back up with the loader
##              held by its body, knob in the palm
##   0.82-1.12  the loader over the cylinder, swung into line with its axis; the noses hunt for the
##              chambers (a few mm of wiggle, a few degrees off) and drop in ("insert" at 1.00)
##   1.12-1.30  run down onto the cylinder face, the post on the star
##   1.30-1.40  the fingers twist the knob a quarter turn clockwise (the wrist rolls 20 deg of it);
##              the left thumb pins the cylinder; the rounds drop the last 2 mm ("twist": the click
##              1.38, the rims 1.40, a small kick)
##   1.42-1.56  the right hand lifts the empty loader off and lets it fall (debris at 1.56, its
##              clatter on the ground 0.42 s later)
##   1.45-1.72  the gun comes back toward level (DN -> CL); the right hand under the grip and onto
##              it from below (1.56-1.78), the trigger finger along the frame
##   1.76-1.92  the left thumb onto the cylinder's outer side and pushes it home (crane 1.5 -> 0 from
##              1.78); it turns into its next stop notch: COMMIT at 1.92 ("close", its snap 0.04 s
##              in, a kick) - the rounds are credited here
##   1.92-2.45  the left hand back into the support wrap (by 2.22), the gun out to the target (2.4).
## Interrupted (a weapon switch) before the close, nothing is credited and every part goes back.
## Sounds: revolver_open, revolver_eject, revolver_close (audio/reloads.py) and revolver_case,
## revolver_pouch, revolver_insert, revolver_twist, revolver_drop (audio/reload_revolver.py).

const Models = preload("res://scripts/weapon_models.gd")

const LEN := 2.45                 # the partial (and the timeline's own seconds)
const HOLD := 0.15                # the empty one's extra beat after the strike
const S_HIT := 0.45               # the palm meets the rod
const S_FREEZE := 0.47            # (the empty one's beat is inserted here)
const S_CLOSE := 1.92             # the crane latched: COMMIT
const STEP := TAU / 6.0
const CRANE := 1.5
const KNOB_TURN := -1.4           # rad about the loader's axis (clockwise from behind: a quarter turn or so)
const HAND_TWIST := -0.35         # (the wrist's share of it)
const DROP := 0.002               # the rounds fall the last few mm when the knob lets them go
const VM := 0.72                  # the rig's viewmodel scale (the sway node)

# the gun's poses (camera-space offsets: dp from its place, dr euler YXZ; +x muzzle up, +y muzzle
# left, +z rolled left side down)
static var W_P := Vector3(-0.07, 0.03, 0.06)         # the workspace: in toward the chest and the middle
static var W_R := Vector3(0.15, 0.3, 0.42)           # turned in, rolled left side down (the crane swings out into view)
static var UP_P := Vector3(-0.11, 0.02, -0.02)        # muzzle up in front of the left chest, chin high
static var UP_R := Vector3(1.3, 0.15, 0.15)          # (its top toward the eyes, the open cylinder on its left)
static var MID_R := Vector3(0.2, 0.4, 0.4)           # (on the way down: through level, never tumbling)
static var DN_P := Vector3(-0.1, 0.08, 0.07)        # muzzle down, low and close, raised into view
static var DN_R := Vector3(-0.6, 0.5, 0.6)           # (the chambers' mouths up toward the eyes, the grip out to the right)
static var CL_P := Vector3(-0.06, 0.01, 0.04)        # coming back level for the close, still rolled left
static var CL_R := Vector3(0.05, 0.3, 0.45)

static var ARM_UP := Vector3(0.55, -0.85, -0.05)       # the right forearm (camera space) striking the rod
static var ARM_LD := Vector3(0.6, -0.75, 0.15)       # and holding the loader
static var ARM_L := Vector3(-0.25, -0.9, 0.35)       # the left forearm while it holds the gun
static var WRAP_F := [0.0, 0.25, 0.4, 0.45, 0.5, 0.55, 0.0]   # its fingers round the cylinder

# where the right hand goes for the loader (camera space: the right front pocket, out of view)
const POCKET_CAM := Vector3(0.2, -0.42, -0.05)


static func length(r, d: Dictionary, empty: bool) -> float:
	return LEN + (HOLD if empty else 0.0)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	var cap: int = int(d["mag"])
	var have: int = int(r.mags[r.cur])
	var fin: int = mini(cap, have + mini(cap - have, int(r.reserves[r.cur])))
	r.reload_ev["fired"] = cap - have
	r.reload_ev["final"] = fin
	r.reload_ev["spin0"] = r.spin_target
	_props(r, m)
	# the speedloader carries what the reserve allows
	var ld: Node3D = m["loader"]
	var k := 0
	for c in ld.get_children():
		if c != m.get("knob") and c is Node3D and (c as Node3D).get_child_count() > 0:
			(c as Node3D).visible = k < fin
			k += 1


static func reset(r, m: Dictionary) -> void:
	var latch = m.get("latch")
	if latch is Node3D:
		var l: Node3D = latch
		if not l.has_meta("rv_rest"):
			l.set_meta("rv_rest", l.position)
		l.position = l.get_meta("rv_rest")
	var knob = m.get("knob")
	if knob is Node3D:
		(knob as Node3D).rotation = Vector3.ZERO
	var ld = m.get("loader")
	if ld is Node3D:
		(ld as Node3D).transform = Transform3D.IDENTITY
		for c in (ld as Node3D).get_children():
			(c as Node3D).visible = true
	# the cylinder back on a chamber (it may have been left turned part way)
	r.spin_target = round(r.spin_target / STEP) * STEP
	for hn in ["lh", "rh"]:
		var h = m.get(hn)
		if h is Node3D and (h as Node3D).has_meta("hand_skel"):
			(h as Node3D).set_meta("open_w", 0.0)
			Models.hand_open((h as Node3D).get_meta("hand_skel"), 0.0)


# ---- timing: the timeline's seconds `s` from the reload's own `e` (the empty one holds at the strike)

static func _s(r, e: float) -> float:
	if not r.reload_empty or e <= S_FREEZE:
		return e
	return maxf(S_FREEZE, e - HOLD)


## Fire `ev` (once per `key`) so its hit, `hit_at` s into it, lands at timeline second `s_hit`.
static func _at(r, key: String, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	if r._once("snd_" + key, s >= s_hit - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_revolver_" + ev, vol, 0.04)


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _seg(s: float, a: float, b: float) -> float:
	return _ease((s - a) / maxf(b - a, 0.0001))


# ---- props: a fired case and a live round, the loader as one piece, for the debris

static func _world_mat(r, mat: Material) -> Material:
	for src in r._vm_mats:
		if r._vm_mats[src] == mat:
			return src
	return mat


## Meshes merged into one (one surface a material), each [MeshInstance3D, its transform], moved by `shift`.
static func _merge(r, parts: Array, shift: Vector3) -> ArrayMesh:
	var by_mat := {}
	for pr in parts:
		var mi: MeshInstance3D = pr[0]
		if mi.mesh == null:
			continue
		var mat: Material = _world_mat(r, mi.material_override)
		if not by_mat.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_mat[mat] = st
		for si in mi.mesh.get_surface_count():
			(by_mat[mat] as SurfaceTool).append_from(mi.mesh, si, Transform3D(Basis.IDENTITY, shift) * (pr[1] as Transform3D))
	var am := ArrayMesh.new()
	for mat in by_mat:
		am = (by_mat[mat] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	return am


## Every MeshInstance3D under `n` (itself included) with its transform relative to `n`.
static func _meshes(n: Node3D, rel: Node3D) -> Array:
	var out: Array = []
	var all: Array = [n] + n.find_children("*", "MeshInstance3D", true, false)
	for c in all:
		if c is MeshInstance3D:
			var xf := Transform3D.IDENTITY
			var q: Node = c
			while q != null and q != rel:
				xf = (q as Node3D).transform * xf
				q = q.get_parent()
			out.append([c, xf])
	return out


static func _props(r, m: Dictionary) -> Dictionary:
	var root: Node3D = m["root"]
	if root.has_meta("rv_props"):
		return root.get_meta("rv_props")
	# a round: rim, case, primer, then the bullet's band and nose; each prop centred on itself
	var rd: Node3D = m["rounds"][0]
	var kids: Array = rd.get_children()
	var case_parts: Array = []
	var live_parts: Array = []
	for i in kids.size():
		if kids[i] is Node3D:
			var ps: Array = _meshes(kids[i], rd)
			live_parts += ps
			if i < 3:
				case_parts += ps
	var out := {"case": _merge(r, case_parts, Vector3(0, 0, 0.0147)), "live": _merge(r, live_parts, Vector3(0, 0, 0.0197))}
	# the loader: its body and knob, without the rounds
	var ld: Node3D = m["loader"]
	var ld_parts: Array = []
	for c in ld.get_children():
		if c is MeshInstance3D:
			ld_parts.append([c, (c as Node3D).transform])
		elif c == m.get("knob"):
			ld_parts += _meshes(c, ld)
	out["loader"] = _merge(r, ld_parts, Vector3(0, 0, -0.008))
	root.set_meta("rv_props", out)
	return out


## A dropped piece: `mesh` (centred) at `xf` (its centre), moving with `vel`; `snd` lands late.
static func _drop(r, mesh: Mesh, xf: Transform3D, size: Vector3, vel: Vector3, snd: String, late: float, vol: float) -> void:
	var rb = Fx.debris(mesh, null, Transform3D(xf.basis.orthonormalized(), xf.origin), size, r.player.velocity + vel,
		Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)), 5.0, 0.03)
	if rb != null and snd != "":
		var w: WeakRef = weakref(rb)
		r.get_tree().create_timer(late, false).timeout.connect(func() -> void:
			var o = w.get_ref()
			if o:
				Sfx.play3d("r_revolver_" + snd, (o as Node3D).global_position, vol, 0.12, 15.0))


# ---- the hands: each posed by where its palm faces (gun root space) and where its forearm runs
# (CAMERA space, so it always comes up from below the view), a point of it put on a spot

## A hand's own frame (in its node's space, at its hold): the forearm's direction, the palm's
## normal, and its working points: "palm" (the middle of the palm), "thumb", "index", "mid" (tips).
static func _frame_of(h: Node3D) -> Dictionary:
	if h.has_meta("rv_frame"):
		return h.get_meta("rv_frame")
	var out := {"el": Vector3(0, -0.3, 1).normalized(), "n": Vector3(1, 0, 0), "palm": Vector3.ZERO, "thumb": Vector3.ZERO,
		"index": Vector3.ZERO, "mid": Vector3.ZERO, "heel": Vector3.ZERO}
	if h.has_meta("elbow"):
		out["el"] = (h.get_meta("elbow") as Vector3).normalized()
	if h.has_meta("hand_skel"):
		var sk: Skeleton3D = h.get_meta("hand_skel")
		Models.hand_open(sk, 0.0)
		var wr: Vector3 = _bone(sk, "hand")
		var k2: Vector3 = _bone(sk, "f2_1")
		var k3: Vector3 = _bone(sk, "f3_1")
		var k5: Vector3 = _bone(sk, "f5_1")
		var t3: Vector3 = _tip(sk, 3)
		var f := (k3 - wr).normalized()
		var nn := f.cross(k5 - k2).normalized()
		if nn.dot(t3 - k3) < 0.0:          # toward where the fingers curl: the palm side
			nn = -nn
		out["n"] = nn
		out["palm"] = wr.lerp(k3, 0.6) + nn * 0.012
		out["heel"] = wr.lerp(k3, 0.22) + nn * 0.014
		out["thumb"] = _tip(sk, 1)
		out["index"] = _tip(sk, 2)
		out["mid"] = _tip(sk, 3).lerp(_tip(sk, 4), 0.5)
	h.set_meta("rv_frame", out)
	return out


static func _bone(sk: Skeleton3D, b: String) -> Vector3:
	return sk.transform * sk.get_bone_global_pose(sk.find_bone(b)).origin


## A fingertip (1 thumb .. 5) as it is now, in the hand node's space.
static func _tip(sk: Skeleton3D, f: int) -> Vector3:
	var sd := String(sk.get_meta("side", "r"))
	var js: Dictionary = Models._hr_cache["json"][sd]
	var tp: Array = js["tips"][str(f)]
	var h3: Vector3 = Models._hand_rig(sd)["heads"]["f%d_3" % f]
	var g: Transform3D = sk.get_bone_global_pose(sk.find_bone("f%d_3" % f))
	return sk.transform * (g * (Vector3(tp[0], tp[1], tp[2]) - h3))


## A frame whose Z is `nn` and whose X lies along `el` (made square to it). (Used the other way
## round: Z along the forearm, X the palm's normal square to it.)
static func _sq(nn: Vector3, el: Vector3) -> Basis:
	var z := nn.normalized()
	var x := (el - z * el.dot(z)).normalized()
	return Basis(x, z.cross(x), z)


## A pose: the hand's node basis and position (root space) so its `grip` point lands on `at`,
## the palm facing `nw` (root), the forearm along `arm` (camera), then turned `twist` about `axis`.
## Fingers: [open 0..1, thumb, index, middle, ring, little curls past that (rad), thumb spread].
static func _pose(r, h: Node3D, at: Vector3, grip: String, nw: Vector3, arm: Vector3, fingers: Array,
		twist: float = 0.0, axis: Vector3 = Vector3.ZERO) -> Dictionary:
	var fr: Dictionary = _frame_of(h)
	var to_root: Basis = Basis.from_euler(r.r).inverse()
	# (the forearm exactly along `arm`, the palm turned as near to `nw` as that allows)
	var b: Basis = _sq(to_root * arm, nw) * _sq(fr["el"], fr["n"]).inverse()
	if twist != 0.0 and axis != Vector3.ZERO:
		b = Basis(axis.normalized(), twist) * b
	var off: Vector3 = fr[grip] if grip != "" else Vector3.ZERO
	return {"pos": at - b * off, "q": b.get_rotation_quaternion(), "off": off, "f": fingers}


## The hand where it rests on the gun (its hold).
static func _rest(m: Dictionary, side: String) -> Dictionary:
	var rest: Transform3D = m["lh_rest"] if side == "l" else m["rh_rest"]
	return {"pos": rest.origin, "q": rest.basis.get_rotation_quaternion(), "off": Vector3.ZERO, "f": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}


static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	w = clampf(w, 0.0, 1.0)
	var fa: Array = a["f"]
	var fb: Array = b["f"]
	var f: Array = []
	for i in fa.size():
		f.append(lerpf(fa[i], fb[i], w))
	# (blended about the grip point, so a hand swinging round a part keeps its fingers on it)
	var qa: Quaternion = a["q"]
	var qb: Quaternion = b["q"]
	var q := qa.slerp(qb, w)
	var off: Vector3 = (a["off"] as Vector3).lerp(b["off"], w)
	var at_a: Vector3 = (a["pos"] as Vector3) + Basis(qa) * off
	var at_b: Vector3 = (b["pos"] as Vector3) + Basis(qb) * off
	return {"pos": at_a.lerp(at_b, w) - Basis(q) * off, "q": q, "off": off, "f": f}


## Through a list of [s, pose] keys (each blend eased).
static func _path(s: float, keys: Array) -> Dictionary:
	if s <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if s < float(keys[i][0]):
			var a: float = keys[i - 1][0]
			var b: float = keys[i][0]
			return _mix(keys[i - 1][1], keys[i][1], _ease((s - a) / maxf(b - a, 0.0001)))
	return keys[keys.size() - 1][1]


static func _apply(r, m: Dictionary, side: String, p: Dictionary) -> void:
	var h: Node3D = m["lh"] if side == "l" else m.get("rh")
	if h == null:
		return
	var rest: Transform3D = m["lh_rest"] if side == "l" else m["rh_rest"]
	var b := Basis(p["q"] as Quaternion)
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	r._hand(m, p["pos"], (rest.basis.inverse() * counter * b).get_euler(), side)
	# (the forearm constraint may have turned it about the fist: keep the grip point on its spot)
	var off: Vector3 = p["off"]
	h.position = (p["pos"] as Vector3) + b * off - h.basis * off
	if not h.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = h.get_meta("hand_skel")
	var f: Array = p["f"]
	h.set_meta("open_w", -1.0)
	Models.hand_open(sk, f[0])
	for k in 5:
		if absf(f[k + 1]) > 0.002 or (k == 0 and absf(f[6]) > 0.002):
			Models.digit(sk, k + 1, f[k + 1], 1.0, f[6] if k == 0 else 0.0)


## A camera-space point in the gun's root space (the gun at its anchor plus `dp`, turned by r.r).
static func _cam2root(r, d: Dictionary, dp: Vector3, v: Vector3) -> Vector3:
	return Basis.from_euler(r.r).inverse() * (v - ((d["pos"] as Vector3) + dp)) / VM


# ---- the timeline

static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var s := _s(r, e)
	var empty: bool = r.reload_empty
	var root: Node3D = m["root"]
	var crane: Node3D = m["crane"]
	var cyl: Node3D = m["spin"]
	var ej: Node3D = m["ejector"]
	var ld: Node3D = m["loader"]
	var knob = m.get("knob")
	var latch: Node3D = m["latch"]
	var props: Dictionary = _props(r, m)
	if not latch.has_meta("rv_rest"):
		latch.set_meta("rv_rest", latch.position)

	# ---- the gun (camera-space offsets; every turn kept moderate so the springs carry it cleanly)
	var hold_k := 0.0                                      # (the empty one's beat: a slow drift, never frozen)
	if empty and e > S_FREEZE and e < S_FREEZE + HOLD:
		hold_k = sin((e - S_FREEZE) / HOLD * PI)
	var mid_p: Vector3 = (UP_P + DN_P) * 0.5 + Vector3(0.0, -0.012, 0.01)
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.03, Vector3(0.004, 0.006, -0.004)], [0.12, W_P], [0.2, W_P + Vector3(-0.004, -0.004, 0.002)],
		[0.36, UP_P], [0.41, UP_P + Vector3(0.0, 0.004, 0.0)], [0.45, UP_P + Vector3(0.0, -0.012, 0.0)], [0.5, UP_P + Vector3(0.0, -0.002, 0.0)],
		[0.64, mid_p], [0.82, DN_P], [1.3, DN_P + Vector3(0.0, -0.004, 0.0)], [1.45, DN_P + Vector3(0.002, 0.0, 0.0)],
		[1.72, CL_P], [1.86, CL_P + Vector3(0.002, 0.002, 0.0)], [1.92, CL_P + Vector3(0.0, -0.004, 0.0)], [1.98, CL_P], [2.4, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.03, Vector3(-0.03, -0.02, -0.04)], [0.12, W_R], [0.2, W_R + Vector3(0.0, 0.0, 0.06)],
		[0.36, UP_R], [0.41, UP_R + Vector3(0.03, 0.0, 0.0)], [0.45, UP_R + Vector3(-0.06, 0.0, 0.0)], [0.5, UP_R],
		[0.64, MID_R], [0.82, DN_R], [1.3, DN_R + Vector3(0.03, 0.0, 0.0)], [1.45, DN_R + Vector3(-0.02, 0.0, 0.02)],
		[1.72, CL_R], [1.86, CL_R + Vector3(0.0, 0.0, 0.03)], [1.92, CL_R + Vector3(-0.04, 0.0, -0.05)], [1.98, CL_R], [2.4, Vector3.ZERO]])
	dp += Vector3(0.0, -0.002, 0.0) * hold_k
	dr += Vector3(0.04, 0.0, 0.02) * hold_k
	r._pose_r = dr

	# ---- the thumbpiece, the crane, the cylinder
	latch.position = (latch.get_meta("rv_rest") as Vector3) + Vector3(0.0, 0.0, -float(m.get("latch_travel", 0.003)) *
		r._kf1(s, [[0.08, 0.0], [0.11, 1.0], [0.16, 1.0], [0.22, 0.0]]))
	_at(r, "open", "open", s, 0.11, 0.0, -4.0)
	var c_open: float = float(m.get("crane_open", CRANE))
	var ca: float = r._kf1(s, [[0.11, 0.0], [0.13, 0.08], [0.2, c_open + 0.035], [0.25, c_open], [S_CLOSE - 0.14, c_open], [S_CLOSE - 0.06, c_open * 0.75], [S_CLOSE, 0.0]])
	crane.rotation.z = ca
	# the cylinder: turned a little by the pushing fingers, then pinned by the thumb; on closing it
	# turns on into the next stop notch
	var spin0: float = r.reload_ev.get("spin0", 0.0)
	if s < S_CLOSE - 0.02:
		r.spin_target = spin0 + 0.22 * _seg(s, 0.11, 0.2)
	else:
		r.spin_target = spin0 + STEP
	_at(r, "close", "close", s, S_CLOSE, 0.04, -1.0)
	if r._once("commit", s >= S_CLOSE):
		r.rv += Vector3(0.25, -0.35, 1.0)
		r.pv += Vector3(0.0, 0.08, 0.0)
		# (latched: the rounds are in; a weapon switch from here on keeps them)
		var need: int = int(d["mag"]) - int(r.mags[r.cur])
		var take: int = mini(need, int(r.reserves[r.cur]))
		r.mags[r.cur] += take
		r.reserves[r.cur] -= take

	var cc: Vector3 = crane.position + Basis(Vector3.BACK, ca) * cyl.position     # the cylinder's centre (root)
	var cc0: Vector3 = crane.position + cyl.position                               # where it sits closed
	var turn: float = ca + cyl.rotation.z                                         # its chambers' turn (root)
	var ax: Vector3 = Basis(Vector3.BACK, ca) * Vector3.BACK                      # its axis (root), toward its rear

	# ---- the ejector: struck through its stroke, held while the cases fall, snapped home
	var stroke: float = float(m.get("stroke", 0.019))
	var out_at: float = S_FREEZE + (HOLD if empty else 0.0)
	var ejz: float = stroke * r._kf1(e, [[S_HIT - 0.02, 0.0], [S_HIT + 0.012, 1.0], [out_at + 0.03, 1.0], [out_at + 0.07, 0.0]])
	ej.position = Vector3(0.0, 0.0, ejz)
	_at(r, "eject", "eject", s, S_HIT, 0.0, -2.0)
	if r._once("strike_kick", s >= S_HIT):
		r.rv += Vector3(-0.9, 0.0, 0.15)
		r.pv += Vector3(0.0, -0.12, 0.0)
	# the cases (or the live rounds) slide off the star and fall: the live ones at once, the fired
	# ones one by one (expanded brass drags), the last late
	var fired: int = r.reload_ev.get("fired", 6)
	var rounds: Array = m["rounds"]
	var gaps := [0.012, 0.03, 0.055, 0.08, 0.115, 0.17] if empty else [0.012, 0.018, 0.025, 0.032, 0.04, 0.05]
	for k in rounds.size():
		var rd: Node3D = rounds[k]
		var is_fired: bool = k < fired
		var t_drop: float = S_HIT + float(gaps[k])
		if r._once("drop%d" % k, e >= t_drop and e < S_CLOSE):
			var xf: Transform3D = rd.global_transform
			var down: Vector3 = xf.basis.z.normalized()      # out of the back of the chamber
			var c_off := -0.0147 if is_fired else -0.0197
			xf.origin = xf * Vector3(0.0, 0.0, c_off)
			_drop(r, props["case" if is_fired else "live"], xf, Vector3(0.012, 0.012, 0.03 if is_fired else 0.04),
				down * randf_range(0.4, 0.8) + Vector3(randf_range(-0.2, 0.2), -0.2, randf_range(-0.2, 0.2)),
				"case" if k % 2 == 0 else "", randf_range(0.42, 0.52), -14.0)
		# gone from their fall until the loader's rounds drop into the chambers
		rd.visible = not (e >= t_drop and s < 1.4)

	# ---- the speedloader: carried by its body, lined up, run down onto the cylinder, the knob
	# twisted, lifted off and let go
	var fin: int = r.reload_ev.get("final", 6)
	var seat: float = float(m.get("seat", 0.021825))
	var on_face: Vector3 = cc + ax * (seat + DROP)                   # the loader down, its post on the star
	var lift: float = r._kf1(s, [[0.82, 0.07], [0.92, 0.034], [1.0, 0.026], [1.06, 0.022], [1.12, 0.016], [1.3, 0.0], [1.42, 0.0], [1.5, 0.02]])
	var wig: Vector3 = Vector3(sin(s * 37.0), cos(s * 29.0), 0.0) * 0.0018 * (1.0 - _seg(s, 0.98, 1.1)) * _seg(s, 0.86, 0.94)
	var hunt: float = 0.12 * (1.0 - _seg(s, 0.88, 1.06))             # turned off the chambers a little, hunting
	var lb := Basis(Vector3.BACK, turn + hunt + 0.04 * sin(s * 23.0) * (1.0 - _seg(s, 0.98, 1.08)))
	var near_pt: Vector3 = on_face + ax * lift + lb * wig
	var pocket: Vector3 = _cam2root(r, d, dp, POCKET_CAM)
	var lpos: Vector3 = near_pt
	var lbas: Basis = lb
	var carried := Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.UP, -0.6)
	if s < 0.88:
		lpos = pocket.lerp(near_pt + Vector3(0.03, -0.03, 0.02) * (1.0 - _seg(s, 0.74, 0.82)), _seg(s, 0.7, 0.82))
		lbas = Basis(carried.get_rotation_quaternion().slerp(lb.get_rotation_quaternion(), _seg(s, 0.72, 0.88)))
	ld.visible = s >= 0.68 and s < 1.56 and e < S_CLOSE
	ld.transform = Transform3D(lbas, lpos)
	var tw: float = KNOB_TURN * _seg(s, 1.3, 1.4)
	if knob is Node3D:
		(knob as Node3D).rotation.z = tw
	# the rounds stay in the loader until the knob lets them go, then they're the gun's own
	var released := s >= 1.4
	var kk := 0
	for c in ld.get_children():
		if c != knob and c is Node3D and (c as Node3D).get_child_count() > 0:
			(c as Node3D).visible = kk < fin and not released
			kk += 1
	if released:
		for k in rounds.size():
			(rounds[k] as Node3D).visible = k < fin
	_at(r, "pouch", "pouch", s, 0.66, 0.0, -14.0, false)
	_at(r, "insert", "insert", s, 1.0, 0.0, -6.0, false)
	_at(r, "twist", "twist", s, 1.38, 0.02, -5.0)
	if r._once("seat_kick", s >= 1.4):
		r.rv += Vector3(-0.12, 0.0, 0.08)
	if r._once("loader_drop", s >= 1.56 and e < S_CLOSE):
		var xf: Transform3D = ld.global_transform
		xf.origin = xf * Vector3(0.0, 0.0, 0.008)
		var gb: Basis = root.global_basis.orthonormalized()
		_drop(r, props["loader"], xf, Vector3(0.035, 0.035, 0.026), gb * Vector3(0.4, -0.6, 0.3), "drop", 0.42, -9.0)
		ld.visible = false

	# ---- the right hand
	var rh: Node3D = m.get("rh")
	if rh != null:
		var p_rest: Dictionary = _rest(m, "r")
		# on the grip: the thumb up onto the thumbpiece, the trigger finger straight along the frame
		var p_latch: Dictionary = p_rest.duplicate()
		p_latch["f"] = [0.0, -0.35, -0.75, 0.0, 0.0, 0.0, -0.45]
		var p_push: Dictionary = p_rest.duplicate()
		p_push["f"] = [0.0, -0.15, -0.75, 0.0, 0.0, 0.0, -0.45]
		# flat over the muzzle, the heel of the palm toward the rod's head
		var rod: Vector3 = cc + ax * (ejz - 0.072)
		var flat := [1.0, 0.2, -0.1, -0.1, -0.1, -0.1, 0.0]
		var p_over: Dictionary = _pose(r, rh, rod - ax * 0.035, "heel", ax, ARM_UP, flat)
		var p_cock: Dictionary = _pose(r, rh, rod - ax * 0.045, "heel", ax, ARM_UP, flat)
		var p_hit: Dictionary = _pose(r, rh, rod - ax * 0.006, "heel", ax, ARM_UP, flat)
		var p_off: Dictionary = _pose(r, rh, rod - ax * 0.05 + Vector3(0.02, 0.0, 0.0), "heel", ax, ARM_UP, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		# the loader in the hand, held by its body: the knob in the palm, the fingers round the body
		var lz: Vector3 = lbas * Vector3.BACK
		var grip_ld := [0.15, 0.2, 0.35, 0.45, 0.5, 0.55, 0.0]
		# (the hand on the loader's right as you see it, so the cylinder stays in view)
		var cam_r: Vector3 = Basis.from_euler(r.r).inverse() * Vector3(1.0, 0.3, 0.0)
		var side_l: Vector3 = (cam_r - lz * cam_r.dot(lz)).normalized()
		var nw_ld: Vector3 = (-side_l - lz * 0.25).normalized()
		# (the knob turns a quarter turn under the fingers; the wrist itself only rolls a little)
		var tw_h: float = HAND_TWIST * _seg(s, 1.3, 1.4)
		var p_ld: Dictionary = _pose(r, rh, lpos + lz * 0.006 + side_l * 0.028, "palm", nw_ld, ARM_LD, grip_ld, tw_h, lz)
		var p_pocket: Dictionary = _pose(r, rh, pocket, "palm", Basis.from_euler(r.r).inverse() * Vector3(-0.5, 0.2, -0.6), Vector3(0.3, -0.9, 0.2), [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var p_let: Dictionary = _pose(r, rh, lpos + lz * 0.012 + side_l * 0.045, "palm", nw_ld, ARM_LD, [0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], tw_h, lz)
		var p_under: Dictionary = p_rest.duplicate()
		p_under["pos"] = (p_rest["pos"] as Vector3) + Vector3(0.01, -0.045, 0.025)
		p_under["f"] = [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var p_back: Dictionary = p_rest.duplicate()
		p_back["f"] = [0.0, 0.0, -0.7, 0.0, 0.0, 0.0, 0.0]
		var p: Dictionary
		if s < 0.2:
			p = _path(s, [[0.0, p_rest], [0.08, p_latch], [0.13, p_push], [0.2, p_push]])
		elif s < 0.5:
			p = _path(s, [[0.2, p_push], [0.32, p_over], [0.39, p_cock], [S_HIT - 0.012, p_cock], [S_HIT, p_hit]])
			if s >= S_HIT:
				p = p_hit
		elif e < out_at + 0.03:
			p = p_hit
		elif s < 0.82:
			var s0 := S_FREEZE + 0.03
			p = _path(s, [[s0, p_hit], [s0 + 0.05, p_off], [0.64, p_pocket], [0.72, p_pocket], [0.82, p_ld]])
		elif s < 1.42:
			p = p_ld
		elif s < 1.92:
			p = _path(s, [[1.42, p_ld], [1.52, p_let], [1.56, p_let], [1.68, p_under], [1.78, p_back]])
		else:
			p = _path(s, [[1.92, p_back], [2.1, p_rest]])
		_apply(r, m, "r", p)
		# coming up from the pocket the loader rides in the palm (not on a path of its own,
		# ahead of the hand), until the hand is at the cylinder
		if s < 0.82:
			var grip_at: Vector3 = (p["pos"] as Vector3) + Basis(p["q"] as Quaternion) * (p["off"] as Vector3)
			ld.transform = Transform3D(lbas, grip_at - lz * 0.006 - side_l * 0.028)

	# ---- the left hand
	var lh: Node3D = m.get("lh")
	if lh != null:
		var l_rest: Dictionary = _rest(m, "l")
		var arm_l := ARM_L
		# under the guard, the middle and ring fingertips on the cylinder's right side in the window
		var p_reach: Dictionary = _pose(r, lh, cc0 + Vector3(0.017, -0.012, 0.002), "mid", Vector3(-0.85, 0.5, 0.0), arm_l, [0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		# holding the gun by the open cylinder: the cylinder in the palm from below (the gun's
		# below), the fingers up round its far side and into the window, the thumb over its outer
		# side pinning it; ahead of its rear face so the cases fall clear
		var out: Vector3 = (cc - cc0).normalized() if ca > 0.3 else Vector3(-1.0, 0.0, 0.0)
		var nw_w: Vector3 = (Vector3(0.0, 1.0, 0.0) - out * 0.25).normalized()
		var p_wrap: Dictionary = _pose(r, lh, cc - nw_w * 0.021 - ax * 0.006, "palm", nw_w, arm_l, WRAP_F)
		# the thumb on the cylinder's outer side, pressing it home
		var p_shut: Dictionary = _pose(r, lh, cc - Basis(Vector3.BACK, ca) * Vector3(0.019, 0.0, 0.0) + Vector3(0.0, 0.0, 0.004), "thumb", Basis(Vector3.BACK, ca) * Vector3(1.0, 0.35, 0.0), arm_l, [0.2, -0.2, 0.3, 0.3, 0.3, 0.3, 0.0])
		var p: Dictionary
		if s < 0.25:
			p = _path(s, [[0.03, l_rest], [0.13, p_reach], [0.21, p_wrap]])
		elif s < S_CLOSE - 0.16:
			p = p_wrap
		elif s < S_CLOSE:
			p = _path(s, [[S_CLOSE - 0.16, p_wrap], [S_CLOSE - 0.08, p_shut]])
		else:
			p = _path(s, [[S_CLOSE, p_shut], [S_CLOSE + 0.06, p_shut], [2.22, l_rest]])
		_apply(r, m, "l", p)
	return [dp, dr]
