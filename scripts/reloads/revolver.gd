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
##   0.41-0.45  the strike (the palm tilted so the fingers rise away clear of the support hand, which
##              has eased toward the cylinder's rear; the forearm out to the right): the heel of the palm drives the rod its full 19 mm ("eject" on contact at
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
##              it from below (1.56-1.9, as the cylinder goes home), the trigger finger along the frame
##   1.74-1.92  the left hand slides forward off the cylinder still closed round it, drops away with
##              the fingers loosening (never opened straight through it), comes under the cylinder (palm
##              up toward it, fingers loose under the frame) and the thumb's pad on the cylinder's outer
##              face pushes it home (crane 1.5 -> 0 from
##              1.78); it turns into its next stop notch: COMMIT at 1.92 ("close", its snap 0.04 s
##              in, a kick) - the rounds are credited here
##   1.92-2.45  the left hand back into the support wrap (by 2.22), the gun out to the target (2.4).
## Interrupted (a weapon switch) before the close, nothing is credited and every part goes back.
## Round 2 (handclip probe): the loader hand turned 0.6 rad less round the loader (its forearm hangs
## down and back, never pronated past 90 deg); on the loader the middle and ring fingers lie straighter
## along its body (curled, their tips met the hammer and frame); the right thumb swings aside as the
## support fingers come round the cylinder past the latch; with the foregrip fitted the closing hand
## curls its loose fingers and rides a little lower; with a stock the right hand settles onto the grip
## a little later with its thumb straight back on its hold; back on their holds both forearms take the
## rig's least hang (elbows below the wrists); the right sleeve is drawn out while the hand is away
## (its cut end off the view); and each hand gets its solved clearance shift (_shift, a few mm).
## Round 3: the support hand's two long moves - off the wrap and under the guard (0-0.145), and off the
## cylinder round to the thumb's push (1.64-1.80, as the shooting hand comes to the grip) - each run as
## one unbroken curve through their waypoints (_spline), never a dash between two stops (they had popped
## 6-9 cm in a frame); with a stock fitted the shooting hand seats its web on the grip first, thumb held
## out and fingers a little open (the trigger finger already on its line), and closes round it last.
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
const HAND_TWIST := 0.0           # (the wrist's share of it: none, the fingers turn it; a wrist roll put the
                                  # middle finger into the hammer)
const DROP := 0.002               # the rounds fall the last few mm when the knob lets them go
const VM := 0.72                  # the rig's viewmodel scale (the sway node)

# the gun's poses (camera-space offsets: dp from its place, dr euler YXZ; +x muzzle up, +y muzzle
# left, +z rolled left side down). The support hand holds the gun by the open cylinder: its palm
# on one side of it, the middle and ring fingers through the frame window round its inner side, the
# thumb along its outer side. The gun swings from muzzle up (the strike) to muzzle down (the loader)
# in the frontal plane, the muzzle passing out to the left, turning in that hand about the fingers
# through the window (the hand stays put in the view, the forearm untwisted): the gun's left side
# and the open cylinder toward the eyes throughout (handclip study_0: never a forearm twisted past a
# quarter turn, never the back of the hand to the eye).
static var W_P := Vector3(-0.07, 0.03, 0.06)         # the workspace: in toward the chest and the middle
static var W_R := Vector3(0.3, 0.3, -0.7)            # muzzle up a little, rolled right side down: the crane falls open
static var UP_P := Vector3(-0.1, 0.03, -0.01)        # muzzle up in front of the chest, chin high
static var UP_R := Vector3(1.35, 0.15, -1.3)         # (its left side toward the eyes, its top to the right)
# (muzzle up -> left -> down: the turn's own keys, so the springs carry it round the frontal plane)
static var SW1_R := Vector3(0.93, 1.15, 0.04)
static var SW2_R := Vector3(0.39, 1.12, 0.44)
static var SW3_R := Vector3(-0.12, 0.9, 0.81)
static var DN_P := Vector3(-0.12, 0.03, 0.0)         # muzzle down, low and close, raised into view
static var DN_R := Vector3(-0.47, 0.46, 1.35)        # (the chambers' mouths up toward the eyes, the grip out to the right and away)
static var CL_P := Vector3(-0.06, 0.02, 0.04)        # coming back toward level for the close
static var CL_R := Vector3(-0.11, 0.26, 0.55)

static var ARM_UP := Vector3(0.9, -0.2, 0.2)        # the right forearm (camera space, wrist -> elbow) striking: out to the right
static var ARM_SIDE := Vector3(0.7, -0.6, 0.4)       # on its way round the gun's right side
static var ARM_LD := Vector3(0.15, -0.75, 0.65)      # and holding the loader
static var ARM_L := Vector3(-0.25, -0.9, 0.35)       # the left forearm reaching under the guard
static var ARM_POCKET := Vector3(0.3, -0.9, 0.2)
static var ARM_SHUT := Vector3(-0.45, -0.85, 0.3)        # the left forearm pushing the cylinder home (from below)
static var SHUT_PALM := Vector3(-0.055, -0.065, 0.01)     # (camera offset from the cylinder's centre)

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
		if h is Node3D:
			_sleeve_out(h, 0.0, hn.substr(0, 1))
		if h is Node3D and (h as Node3D).has_meta("hand_skel"):
			(h as Node3D).set_meta("open_w", 0.0)
			Models.hand_open((h as Node3D).get_meta("hand_skel"), 0.0)
			# (back on its hold: the least forearm hang every hold has, from this frame on)
			if (h as Node3D).is_inside_tree():
				r._hang(h, PI, true, 0.0)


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


# ---- the hands: the core toolkit's poses (r.hand_pose / hand_on / hand_path / hand_apply), the
# second holds "cyl" and "loader" baked by the builder; r._clear_hand against the body and the
# crane (with the cylinder) as the backstop

static func clear_parts() -> Array:
	return ["body", "crane"]


static func _with_f(p: Dictionary, f: Array) -> Dictionary:
	var o := p.duplicate()
	o["f"] = f
	return o


static func _moved(p: Dictionary, by: Vector3) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + by
	return o


## The turn (crane space) by `a` about the support hand's fingers through the frame window, through
## the cylinder's centre: the cylinder maps onto itself (a tube turned end for end), so the hand
## holds it the same while the gun turns in it (muzzle up -> down).
static func _twirl(r, m: Dictionary, a: float) -> Transform3D:
	if absf(a) < 0.0001:
		return Transform3D.IDENTITY
	var root: Node3D = m["root"]
	var ax_c: Vector3 = root.get_meta("rv_twirl_axis", Vector3.ZERO)
	if ax_c == Vector3.ZERO:
		var lh: Node3D = m["lh"]
		var sk: Skeleton3D = lh.get_meta("hand_skel")
		var fr: Dictionary = r.hand_frame(m, "l")
		ax_c = Models.hold_hand_xf(sk, "cyl").basis * (fr["a"] as Vector3)
		ax_c = Vector3(ax_c.x, ax_c.y, 0.0).normalized()
		root.set_meta("rv_twirl_axis", ax_c)
	var c: Vector3 = (m["spin"] as Node3D).position
	var b := Basis(ax_c, a)
	return Transform3D(b, c - b * c)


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
		[0.66, mid_p], [0.82, DN_P], [1.3, DN_P + Vector3(0.0, -0.004, 0.0)], [1.45, DN_P + Vector3(0.002, 0.0, 0.0)],
		[1.72, CL_P], [1.86, CL_P + Vector3(0.002, 0.002, 0.0)], [1.92, CL_P + Vector3(0.0, -0.004, 0.0)], [1.98, CL_P], [2.4, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.03, Vector3(0.03, 0.02, -0.08)], [0.12, W_R], [0.2, W_R + Vector3(0.04, 0.0, -0.03)],
		[0.36, UP_R], [0.41, UP_R + Vector3(0.03, 0.0, 0.0)], [0.45, UP_R + Vector3(-0.06, 0.0, 0.0)], [0.5, UP_R],
		[0.58, SW1_R], [0.66, SW2_R], [0.74, SW3_R], [0.82, DN_R], [1.3, DN_R + Vector3(0.03, 0.0, 0.0)], [1.45, DN_R + Vector3(-0.02, 0.0, 0.02)],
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
		var above: Vector3 = near_pt + ax * 0.05 + Basis.from_euler(r.r).inverse() * Vector3(0.06, 0.02, 0.05)
		lpos = r._kf(s, [[0.68, pocket], [0.78, above], [0.88, near_pt]])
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
	var cb: Basis = r._cam_to_root(m)                         # camera -> root (the gun as it is turned now)
	if rh != null:
		var p_rest: Dictionary = r.hand_rest(m, "r")
		var rest_at: Vector3 = p_rest["pos"]
		# on the grip: the thumb's pad on the thumbpiece pushing it forward, the trigger finger's
		# pad straight along the frame's right side above the guard
		var lp: Vector3 = latch.position + Vector3(-0.026, 0.013, 0.015)       # (the pad from above and behind, the thumb clear of the frame)
		var p_latch: Dictionary = r.hand_with_aim(_with_f(p_rest, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]), 1, lp, 0.6, 0.6)
		# (the thumb stays lifted just off the thumbpiece until the hand lets go: its rest place on the frame
		# behind the cylinder is where the support hand's fingers now hold the swung-out cylinder)
		var p_finger: Dictionary = r.hand_with_aim(_with_f(p_rest, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]), 1, lp + Vector3(-0.004, 0.004, 0.0), 0.6, 0.6)
		# flat, the heel of the palm on the rod's head (the little-finger edge, the rest of the hand
		# off to the thumb's side, clear of the muzzle), the forearm out to the right and down
		var rod: Vector3 = cc + ax * (ejz - 0.072)
		var flat := [1.0, -0.3, 0.0, 0.0, 0.0, 0.0, -0.5]          # (the thumb drawn in along the index)
		var thumb_side: Vector3 = cb * Vector3(-0.7, 0.0, 0.7).normalized() * 0.02
		# (the palm tilted so the fingers rise away to the left, over and clear of the support hand
		# round the cylinder: only the heel meets the rod)
		var n_hit: Vector3 = (ax + cb * Vector3(-0.85, 0.0, 0.0)).normalized()
		var p_over: Dictionary = r.hand_pose(m, "r", rod - ax * 0.05 + thumb_side, "heel", n_hit, ARM_UP, flat, 1.0)
		var p_cock: Dictionary = r.hand_pose(m, "r", rod - ax * 0.06 + thumb_side, "heel", n_hit, ARM_UP, flat, 1.0)
		var p_hit: Dictionary = r.hand_pose(m, "r", rod - ax * 0.008 + thumb_side, "heel", n_hit, ARM_UP, flat, 1.0)
		var p_off: Dictionary = r.hand_pose(m, "r", rod - ax * 0.07 + thumb_side + cb * Vector3(0.04, 0.0, 0.03), "heel", n_hit, ARM_UP, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 1.0)
		# (round the gun's right side, well out from it: never across the frame or the barrel)
		var p_side: Dictionary = r.hand_pose(m, "r", Vector3(0.09, cc0.y + 0.08, cc0.z + 0.02), "palm", Vector3(-1.0, 0.0, 0.0), ARM_SIDE, [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 0.7)
		var p_front: Dictionary = r.hand_pose(m, "r", rod - ax * 0.1 + Vector3(0.0, 0.06, 0.0), "heel", ax, ARM_UP, flat, 1.0)
		var p_pocket: Dictionary = r.hand_pose(m, "r", pocket, "palm", cb * Vector3(-0.5, 0.2, -0.6), ARM_POCKET, [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 1.0)
		# the loader in the hand by its body (the baked "loader" hold: the knob in the palm, the
		# fingers round the body), the hand turned about the loader's axis so its forearm runs back
		# toward the body, out of the grip's way; the wrist rolls a little of the knob's quarter turn
		var lz: Vector3 = lbas * Vector3.BACK
		# (its +X, the side the hand is on, turned away from the frame: out from the crane's hinge)
		var out_l: Vector3 = (cc - cc0)
		out_l = lbas.inverse() * (out_l - lz * out_l.dot(lz))
		# (with a shoulder stock fitted the hand stays a little further round: turned on, it met the stock.
		# Round 2: 0.6 rad less round than before, so the forearm hangs down and back under the loader
		# instead of lying flat out to the right, pronated past its limit with its cut end in view)
		var spin_a: float = atan2(out_l.y, out_l.x) + (2.2 if int(r.upgrades[r.cur]["stock"]) > 0 else 2.35)
		var tw_h: float = HAND_TWIST * _seg(s, 1.3, 1.4)
		# (run down onto the cylinder the palm rides up off the knob: the fingertips on the body and the
		# knob push it home and turn it, the palm clear of the frame's back beside it)
		var ride: float = 0.028 * (1.0 - smoothstep(0.0, 0.026, lift))
		var p_ld: Dictionary = r.hand_on(m, "r", Transform3D(lbas * Basis(Vector3.BACK, spin_a + tw_h), lpos + lz * ride), "loader")
		var p_let: Dictionary = _with_f(_moved(p_ld, lz * 0.035), [0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		p_let["hw"] = 0.3
		# back to the grip round behind it (the gun's back, then its right side) and onto it from below
		var p_behind: Dictionary = _with_f(_moved(p_let, lz * 0.06 + cb * Vector3(0.0, 0.03, 0.04)), [0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		p_behind["hw"] = 0.0
		var p_under: Dictionary = _with_f(_moved(p_rest, cb * Vector3(0.03, 0.04, 0.07)), [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		# (with a shoulder stock fitted the thumb comes straight back to its hold: lifted toward the latch as
		# the hand landed, it met the frame)
		# (and, past the stock's rods, the web seats in the backstrap first, the thumb held out off the frame
		# and the fingers still a little open (the trigger finger already on its line along the frame); they
		# close round the grip last)
		var p_seat: Dictionary = _with_f(p_rest, [0.35, 0.0, 0.01, 0.0, 0.0, 0.0, 0.4])
		var p_back: Dictionary = p_rest if int(r.upgrades[r.cur]["stock"]) > 0 else p_finger
		var p: Dictionary
		if s < 0.2:
			# (the thumb goes once the support hand's has left it)
			p = r.hand_path(s, [[0.0, p_rest], [0.035, p_rest], [0.08, p_latch], [0.16, p_latch], [0.2, p_finger]])
		elif s < 0.5:
			var p_out: Dictionary = _with_f(_moved(p_rest, Vector3(0.07, -0.03, 0.03)), [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			p = r.hand_path(s, [[0.2, p_finger], [0.24, p_out], [0.29, p_side], [0.33, p_front], [0.36, p_over], [0.39, p_cock], [S_HIT - 0.012, p_cock], [S_HIT, p_hit]])
			if s >= S_HIT:
				p = p_hit
		elif e < out_at + 0.03:
			p = p_hit
		elif s < 0.82:
			var s0 := S_FREEZE + 0.03
			if s < 0.7:
				p = r.hand_path(s, [[s0, p_hit], [s0 + 0.05, p_off], [0.62, p_pocket], [0.7, p_ld]])
			else:
				p = p_ld
		elif s < 1.42:
			p = p_ld
		elif s < 1.92:
			# (with a shoulder stock fitted the hand settles onto the grip a little slower, past the stock's rods)
			var t_on: float = 1.92 if int(r.upgrades[r.cur]["stock"]) > 0 else 1.9
			p = r.hand_path(s, [[1.42, p_ld], [1.5, p_let], [1.56, p_let], [1.63, p_behind], [1.71, p_under], [1.8 if t_on < 1.91 else 1.78, p_under]] + ([] if t_on < 1.91 else [[1.86, p_seat]]) + [[t_on, p_back]])
		else:
			p = r.hand_path(s, [[1.92, p_back], [2.1, p_rest]])
		var away_r: float = (p["pos"] as Vector3).distance_to(rest_at)
		r.hand_apply(m, p, true, ["body", "crane"] if away_r > 0.004 else [])
		# (on the loader the middle finger, nearest the frame, lies straighter along the loader's body: curled
		# round it as the baked hold has it, its tip met the hammer and the frame's top beside the cylinder)
		var lift_mid: float = float(p["hw"]) * -0.8
		if absf(lift_mid) > 0.001 and rh.has_meta("hand_skel"):
			_curl(rh.get_meta("hand_skel"), 3, lift_mid)
			_curl(rh.get_meta("hand_skel"), 4, lift_mid * 0.5)
		# (as the support hand's fingers come round the cylinder past the latch, the thumb tucks in off it)
		var tuck: float = _seg(s, 0.15, 0.19) * (1.0 - _seg(s, 0.24, 0.3))
		if tuck > 0.001 and rh.has_meta("hand_skel"):
			_curl(rh.get_meta("hand_skel"), 1, 0.0, tuck * 0.4)
		_settle(r, m, "r", p, p_rest, e)
		_sleeve_out(rh, smoothstep(0.02, 0.06, away_r), "r")

	# ---- the left hand
	var lh: Node3D = m.get("lh")
	if lh != null:
		var l_rest: Dictionary = r.hand_rest(m, "l")
		# under the guard, the middle and ring fingertips on the cylinder's lower right in the window
		# (ahead of the trigger guard, clear of the shooting hand's fingers on the grip)
		# (the hold it takes on the cylinder, below and out from it while the cylinder is still in)
		var c_open_x: Transform3D = crane.transform
		c_open_x.basis = Basis(Vector3.BACK, c_open)
		var cc_open: Vector3 = crane.position + Basis(Vector3.BACK, c_open) * cyl.position
		var p_reach: Dictionary = _with_f(_moved(r.hand_on(m, "l", c_open_x * _twirl(r, m, PI), "cyl"), cc0 - cc_open + Vector3(-0.045, 0.045, -0.025)), [0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		p_reach["hw"] = 0.5
		# holding the gun by the open cylinder (the baked "cyl" hold, on the crane as it swings),
		# the gun turned in it by `tw` about the fingers through the window (0 muzzle up .. PI muzzle down)
		var twl: float = PI * (1.0 - _seg(s, 0.2, 0.36)) if s < 0.45 else PI * _seg(s, 0.5, 0.82)
		# (eased toward the cylinder's rear for the strike, clear of the rod head and the striking palm,
		# and toward its front while the loader comes down onto its rear face)
		var p_wrap: Dictionary = _moved(r.hand_on(m, "l", crane.transform * _twirl(r, m, twl), "cyl"), ax * (0.04 * _seg(s, 0.26, 0.36) * (1.0 - _seg(s, 0.5, 0.6)) - 0.012 * _seg(s, 0.7, 0.82) * (1.0 - _seg(s, 1.45, 1.6))))
		# (while the gun turns in it, the hand eases off the cylinder a little: mid-turn the cylinder lies
		# across the hand, not along it)
		var twb: float = sin(PI * _seg(s, 0.2, 0.36)) if s < 0.45 else sin(PI * _seg(s, 0.5, 0.82))
		if twb > 0.001:
			p_wrap = _moved(p_wrap, -(Basis(p_wrap["q"] as Quaternion) * (r.hand_frame(m, "l")["n"] as Vector3)) * 0.025 * twb)
		# (turned muzzle down its thumb lies toward the cylinder's rear: kept on its outer side mid-length,
		# off the loader's rim)
		var out_t: Vector3 = Basis(Vector3.BACK, ca) * Vector3(-1.0, 0.0, 0.0)
		p_wrap = r.hand_with_aim(p_wrap, 1, cc + out_t * 0.026 - ax * 0.004, 0.6, _seg(s, 0.6, 0.82) * (1.0 - _seg(s, S_CLOSE - 0.26, S_CLOSE - 0.22)))
		# the thumb on the cylinder's outer side pushing it home (n_w: the wrap's palm normal)
		var out_s: Vector3 = Basis(Vector3.BACK, ca) * Vector3(-1.0, 0.0, 0.0)
		var n_w: Vector3 = Basis(p_wrap["q"] as Quaternion) * (r.hand_frame(m, "l")["n"] as Vector3)
		# (the shut: the hand below and left of the cylinder, palm up toward it, the fingers loose under
		# the frame clear of the shooting hand; the thumb's pad on the cylinder's outer face pushes it home)
		# (with the gunsmith's foregrip under the frame the loose fingers curl in, the hand a little lower)
		var grip_on: bool = int(r.upgrades[r.cur]["grip"]) > 0
		var p_sh0: Dictionary = r.hand_pose(m, "l", cc + cb * (SHUT_PALM + (Vector3(-0.004, -0.012, 0.0) if grip_on else Vector3.ZERO)), "palm", cb * Vector3(0.55, 0.75, 0.3), ARM_SHUT,
			[0.3, 0.0, 0.9, 1.0, 1.0, 1.0, 0.0] if grip_on else [0.3, 0.0, 0.4, 0.5, 0.6, 0.7, 0.0], 1.0)
		var p_shut: Dictionary = r.hand_with_aim(p_sh0, 1, cc + out_s * 0.027 + ax * 0.004, 0.6, 1.0)
		var p: Dictionary
		if s < 0.25:
			# (off the wrap out to the left and down first, then in under the guard)
			var l_off: Dictionary = _with_f(_moved(l_rest, cb * Vector3(-0.05, -0.05, 0.02)), [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			l_off["w"] = 0.5
			# (one unbroken sweep out, down and in under the guard: a curve through the waypoints, eased in
			# and out but at an even speed between, never a dash between two stops)
			if s < 0.135:
				p = _spline(r, s, [[0.0, l_rest], [0.035, l_off], [0.105, _moved(p_reach, cb * Vector3(-0.02, -0.06, 0.0))], [0.135, p_reach]])
			else:
				p = r.hand_path(s, [[0.135, p_reach], [0.21, p_wrap]])
		elif s < S_CLOSE - 0.28:
			p = p_wrap
		elif s < S_CLOSE:
			# (the hand slides forward off the cylinder's front still closed round it, then drops away
			# from it with the fingers loosening - never opened straight through it - and comes round
			# under it for the thumb's push)
			var p_slide: Dictionary = _moved(p_wrap, -ax * 0.05)
			var p_clear: Dictionary = _with_f(_moved(p_slide, -n_w * 0.04), [0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			p_clear["hw"] = 0.0
			# (one unbroken move over 0.16 s, as the shooting hand comes to the grip)
			p = _spline(r, s, [[S_CLOSE - 0.28, p_wrap], [S_CLOSE - 0.25, p_slide], [S_CLOSE - 0.22, p_clear], [S_CLOSE - 0.12, p_shut]])
		else:
			var p_out: Dictionary = _with_f(_moved(l_rest, Vector3(-0.08, -0.08, -0.03)), [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			var p_low: Dictionary = _with_f(_moved(l_rest, Vector3(-0.025, -0.03, -0.01)), [0.4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			p = r.hand_path(s, [[S_CLOSE, p_shut], [S_CLOSE + 0.04, p_shut], [2.04, p_out], [2.14, p_low], [2.22, l_rest]])
		var away_l: float = (p["pos"] as Vector3).distance_to(l_rest["pos"])
		r.hand_apply(m, p, true, ["body", "crane"] if away_l > 0.004 else [])
		_settle(r, m, "l", p, l_rest, e)
	return [dp, dr]


# ---- round 2 (handclip): the hands' last touches each frame

## The pose at `s` along `keys` [[s, pose], ...] passing through every key pose without stopping
## (a Catmull-Rom curve in time: at each key between the ends the hand keeps the speed of the way
## through it; at rest only at the first and the last).
static func _spline(r, s: float, keys: Array) -> Dictionary:
	var n := keys.size()
	if s <= float(keys[0][0]):
		return keys[0][1]
	if s >= float(keys[n - 1][0]):
		return keys[n - 1][1]
	var i := 0
	while i < n - 2 and s >= float(keys[i + 1][0]):
		i += 1
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var dt := maxf(t1 - t0, 0.0001)
	var x := clampf((s - t0) / dt, 0.0, 1.0)
	var a: Dictionary = keys[i][1]
	var b: Dictionary = keys[i + 1][1]
	var pa: Vector3 = a["pos"]
	var pb: Vector3 = b["pos"]
	var va := Vector3.ZERO
	var vb := Vector3.ZERO
	if i > 0:
		va = ((pb - ((keys[i - 1][1] as Dictionary)["pos"] as Vector3)) / maxf(t1 - float(keys[i - 1][0]), 0.0001))
	if i + 2 < n:
		vb = ((((keys[i + 2][1] as Dictionary)["pos"] as Vector3) - pa) / maxf(float(keys[i + 2][0]) - t0, 0.0001))
	# (eased in at the first key and out at the last; everything else - turn, fingers, holds - blended
	# at the curve's own pace)
	var xe := x
	if i == 0 and n > 2:
		xe = x * x * (2.0 - x)
	elif i == n - 2 and n > 2:
		xe = x * (1.0 + x - x * x)
	elif n <= 2:
		xe = x * x * (3.0 - 2.0 * x)
	var o: Dictionary = r.hand_mix(a, b, xe)
	var h00 := 2.0 * x * x * x - 3.0 * x * x + 1.0
	var h10 := x * x * x - 2.0 * x * x + x
	var h01 := -2.0 * x * x * x + 3.0 * x * x
	var h11 := x * x * x - x * x
	o["pos"] = pa * h00 + va * dt * h10 + pb * h01 + vb * dt * h11
	return o


## Eased in and out over the first and last `a` of the way, an even speed between (0..1 -> 0..1).
static func _trap(x: float, a: float = 0.3) -> float:
	x = clampf(x, 0.0, 1.0)
	var v := 1.0 / (1.0 - a)
	if x < a:
		return 0.5 * v * x * x / a
	if x > 1.0 - a:
		return 1.0 - 0.5 * v * (1.0 - x) * (1.0 - x) / a
	return v * (x - 0.5 * a)


## The pose at `u` along the smooth curve (de Casteljau) through the end poses of `ks`, drawn toward
## the ones between: one unbroken move, no stop at the waypoints.
static func _bez(r, ks: Array, u: float) -> Dictionary:
	var pts: Array = ks.duplicate()
	while pts.size() > 1:
		var nx: Array = []
		for i in pts.size() - 1:
			nx.append(r.hand_mix(pts[i], pts[i + 1], u))
		pts = nx
	return pts[0]

## The hand back on its hold (hand_apply puts it there exactly, wrist and all) still gets the least
## forearm hang the rig gives every hold (its elbow never above its wrist while the gun is still
## turned back from the close); then the solved clearance shift for this moment of the reload.
static func _settle(r, m: Dictionary, side: String, p: Dictionary, rest: Dictionary, e: float) -> void:
	var h: Node3D = r._hnode(m, side)
	if h == null:
		return
	# (hand_apply's own test for the exact hold: there it hangs nothing)
	var at_rest: bool = float(p["hw"]) <= 0.0 and float(p["w"]) <= 0.0 and (p["f"] as Array).all(func(x): return absf(x) < 0.001) \
		and (p.get("aims", []) as Array).all(func(x): return float(x[3]) < 0.001) \
		and (p["pos"] as Vector3).distance_to(rest["pos"]) < 0.0005 and (p["q"] as Quaternion).angle_to(rest["q"]) < 0.002
	if at_rest:
		r._hang(h, PI, true, 0.0)
	h.position += _shift(r, side, e)


## Digit `f` of a hand as it is posed now curled `curl` rad further (1, 0.8, 0.6 of it at its three
## joints; negative straightens it), whatever hold it is on.
static func _curl(sk: Skeleton3D, f: int, curl: float, spread: float = 0.0) -> void:
	var axes: Dictionary = Models._hand_rig(String(sk.get_meta("side", "r")))["axes"]
	var ks := [1.0, 0.8, 0.6]
	for k in 3:
		var bn := "f%d_%d" % [f, k + 1]
		var bi := sk.find_bone(bn)
		var q: Quaternion = sk.get_bone_pose_rotation(bi) * Quaternion(axes[bn], curl * float(ks[k]))
		if k == 0 and spread != 0.0:
			var ax: Vector3 = axes[bn]
			q = q * Quaternion(ax.cross(Vector3(0, 0, 1) if absf(ax.z) < 0.9 else Vector3(1, 0, 0)).normalized(), spread)
		sk.set_bone_pose_rotation(bi, q)


## The right sleeve drawn on past the elbow while the hand is off the grip (w 0..1): the viewmodel's
## forearm is short, and reaching over the muzzle or out for the loader its cut elbow end sat just
## inside the view. Stretched along the forearm about the cuff (the cuff stays put on the wrist).
const SLEEVE_K := 0.6
static func _sleeve_out(h: Node3D, w: float, sd: String) -> void:
	for c in h.get_children():
		if not (c is MeshInstance3D) or not c.has_meta("arm") or c.name == "watch":
			continue
		var mi := c as MeshInstance3D
		if not mi.has_meta("rv_rest"):
			if w <= 0.0:
				continue
			mi.set_meta("rv_rest", mi.transform)
		var rest: Transform3D = mi.get_meta("rv_rest")
		if w <= 0.0:
			mi.transform = rest
			continue
		var hd: Dictionary = Models._hand_data(sd)
		var cuff: Vector3 = hd["wrist"]
		var a: Vector3 = cuff.normalized()
		var k: float = SLEEVE_K * clampf(w, 0.0, 1.0)
		var sb := Basis.IDENTITY
		sb.x += a * a.x * k
		sb.y += a * a.y * k
		sb.z += a * a.z * k
		mi.transform = rest * Transform3D(sb, cuff - sb * cuff)


## The solved clearance shift (m, gun root space) of hand `side` at `e` s into this reload: what
## the hand still lacked of clearing the gun's parts and the other hand, measured frame by frame
## with the hand-clip probe's own geometry and smoothed over the frames round it (r0tools/solve.py,
## mktab.py), a few mm at most. Rows [e, right xyz, left xyz (mm)]; one table per variant, with
## or without the gunsmith's grip and stock (their parts take room of their own).
static func _shift(r, side: String, e: float) -> Vector3:
	var u: Dictionary = r.upgrades[r.cur]
	var fitted: bool = int(u["grip"]) > 0 or int(u["stock"]) > 0
	var tab: Array = (SH_E_1 if fitted else SH_E_0) if r.reload_empty else (SH_P_1 if fitted else SH_P_0)
	return shift_at(tab, side, e)


## Table lookup (rows of 7: key, right xyz, left xyz in mm), linear between rows, nothing outside.
static func shift_at(tab: Array, side: String, k: float) -> Vector3:
	var n := tab.size() / 7
	if n == 0 or k < float(tab[0]) or k > float(tab[(n - 1) * 7]):
		return Vector3.ZERO
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if float(tab[mid * 7]) <= k:
			lo = mid
		else:
			hi = mid
	var o := 1 if side == "r" else 4
	var a := Vector3(tab[lo * 7 + o], tab[lo * 7 + o + 1], tab[lo * 7 + o + 2])
	var b := Vector3(tab[hi * 7 + o], tab[hi * 7 + o + 1], tab[hi * 7 + o + 2])
	var k0: float = tab[lo * 7]
	var k1: float = tab[hi * 7]
	# (rows dropped for being zero: a gap longer than two frames between rows is no shift)
	if k1 - k0 > 0.04:
		return Vector3.ZERO
	var w := clampf((k - k0) / maxf(k1 - k0, 0.0001), 0.0, 1.0)
	return a.lerp(b, w) * 0.001


# ---- solved shifts BEGIN (r0tools/mktab.py: generated, do not edit by hand)
const SH_E_0 := [
	0.0000, 1.3, -0.5, 0.1, -0.6, -0.2, -0.4,
	0.0166, 1.6, -0.6, 0.1, -0.5, -0.2, -0.3,
	0.0333, 1.0, -0.3, 0.1, -0.4, -0.3, -0.2,
	0.0500, 0.7, -0.2, 0.1, -0.6, -0.6, -0.2,
	0.0666, 0.4, -0.0, 0.1, -0.4, -0.1, -0.1,
	0.0833, 0.2, 0.1, 0.2, -0.5, 0.3, -0.1,
	0.1000, 0.1, 0.2, 0.2, -0.7, 0.7, -0.1,
	0.1166, 0.0, 0.3, 0.2, -1.2, 1.4, -0.2,
	0.1333, -0.1, 0.3, 0.2, -1.9, 2.2, -0.1,
	0.1500, -0.1, 0.4, 0.3, -2.7, 3.1, -0.0,
	0.1666, -0.1, 0.3, 0.2, -4.8, 5.2, 0.2,
	0.1833, -0.1, 0.2, 0.1, -3.2, 3.3, 0.7,
	0.2000, -0.0, 0.1, 0.1, -3.0, 2.7, 1.2,
	0.2166, -0.0, 0.1, 0.1, -2.9, 2.2, 1.9,
	0.2333, -0.0, 0.1, 0.0, -3.1, 2.1, 2.4,
	0.2500, 0.0, 0.1, 0.0, -4.2, 2.5, 3.5,
	0.2666, 0.0, 0.1, 0.0, -3.2, 1.6, 2.2,
	0.2833, 0.0, 0.2, 0.0, -3.0, 1.2, 1.4,
	0.3000, 0.0, 0.3, -0.0, -3.1, 1.0, 0.8,
	0.3166, 0.0, 0.2, -0.0, -2.2, 0.6, 0.3,
	0.3333, -0.0, 0.1, -0.0, -1.6, 0.4, 0.2,
	0.3500, -0.1, 0.1, -0.1, -1.1, 0.3, 0.1,
	0.3666, -0.1, 0.0, -0.1, -0.7, 0.1, 0.0,
	0.3833, -0.3, -0.0, -0.2, -0.4, 0.1, 0.0,
	0.4000, -0.5, -0.0, -0.3, -0.2, 0.0, 0.0,
	0.4166, -0.8, -0.1, -0.6, -0.1, 0.0, 0.0,
	0.4333, -1.2, -0.1, -0.8, -0.1, 0.0, 0.0,
	0.4500, -1.7, -0.2, -1.1, -0.0, 0.0, 0.0,
	0.4666, -2.6, -0.3, -1.7, -0.0, 0.0, 0.0,
	0.4833, -2.1, -0.3, -1.4, -0.0, 0.0, 0.0,
	0.5000, -2.1, -0.3, -1.3, -0.0, 0.0, 0.0,
	0.5166, -2.0, -0.3, -1.2, -0.0, 0.0, 0.0,
	0.5333, -1.9, -0.3, -1.2, -0.0, -0.0, 0.0,
	0.5500, -1.9, -0.3, -1.1, -0.0, -0.0, 0.0,
	0.5666, -1.9, -0.3, -1.1, -0.1, -0.0, 0.0,
	0.5833, -1.9, -0.3, -1.1, -0.2, -0.0, 0.0,
	0.6000, -1.9, -0.3, -1.1, -0.5, -0.0, 0.1,
	0.6166, -1.9, -0.3, -1.1, -0.8, -0.0, 0.1,
	0.6333, -1.9, -0.3, -1.1, -1.4, -0.0, 0.2,
	0.6500, -1.9, -0.3, -1.1, -2.2, -0.0, 0.3,
	0.6666, -1.3, -0.2, -0.7, -3.2, 0.0, 0.4,
	0.6833, -0.9, -0.1, -0.5, -4.8, 0.1, 0.6,
	0.7000, -0.6, -0.1, -0.3, -4.5, 0.3, 0.5,
	0.7166, -0.4, 0.0, -0.1, -4.8, 0.5, 0.5,
	0.7333, -0.3, 0.1, 0.0, -5.6, 0.9, 0.5,
	0.7500, -0.3, 0.3, 0.2, -4.5, 1.1, 0.3,
	0.7666, -0.4, 0.6, 0.5, -4.0, 1.4, 0.1,
	0.7833, -0.7, 1.0, 0.8, -3.9, 1.7, -0.1,
	0.8000, -1.1, 1.6, 1.3, -3.2, 1.7, -0.2,
	0.8166, -1.5, 2.3, 1.9, -2.9, 1.7, -0.3,
	0.8333, -2.4, 3.7, 3.0, -2.7, 1.6, -0.3,
	0.8500, -1.9, 2.9, 2.3, -2.7, 1.5, -0.4,
	0.8666, -1.7, 2.7, 2.2, -2.8, 1.4, -0.5,
	0.8833, -1.6, 2.5, 2.0, -3.2, 1.3, -0.5,
	0.9000, -1.5, 2.4, 1.9, -3.0, 0.9, -0.5,
	0.9166, -1.5, 2.3, 1.9, -3.0, 0.5, -0.6,
	0.9333, -1.5, 2.2, 1.8, -3.0, 0.1, -0.6,
	0.9500, -1.5, 2.2, 1.8, -3.0, -0.2, -0.7,
	0.9666, -1.4, 2.2, 1.8, -2.8, -0.5, -0.7,
	0.9833, -1.4, 2.2, 1.8, -2.6, -0.8, -0.7,
	1.0000, -1.4, 2.2, 1.8, -2.5, -0.9, -0.7,
	1.0166, -1.4, 2.2, 1.8, -2.5, -1.0, -0.7,
	1.0333, -1.4, 2.2, 1.8, -2.5, -1.1, -0.7,
	1.0500, -1.4, 2.2, 1.8, -2.4, -1.1, -0.7,
	1.0666, -1.4, 2.2, 1.8, -2.4, -1.1, -0.7,
	1.0833, -1.0, 1.5, 1.3, -2.4, -1.1, -0.7,
	1.1000, -0.7, 1.1, 0.9, -2.4, -1.1, -0.7,
	1.1166, -0.4, 0.7, 0.7, -2.4, -1.1, -0.7,
	1.1333, -0.2, 0.5, 0.6, -2.4, -1.1, -0.7,
	1.1500, -0.0, 0.3, 0.5, -2.4, -1.1, -0.7,
	1.1666, 0.1, 0.3, 0.6, -2.4, -1.1, -0.7,
	1.1833, 0.2, 0.3, 0.7, -2.4, -1.1, -0.7,
	1.2000, 0.3, 0.3, 1.0, -2.4, -1.1, -0.7,
	1.2166, 0.2, 0.2, 0.6, -2.4, -1.1, -0.7,
	1.2333, 0.2, 0.2, 0.5, -2.4, -1.1, -0.7,
	1.2500, 0.1, 0.1, 0.3, -2.4, -1.1, -0.7,
	1.2666, 0.1, 0.1, 0.2, -2.4, -1.1, -0.7,
	1.2833, 0.1, 0.1, 0.2, -2.4, -1.1, -0.7,
	1.3000, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.3166, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.3333, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3500, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3666, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3833, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4000, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4166, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4333, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4500, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4666, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4833, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5000, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5166, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.5333, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.5500, 0.0, 0.0, 0.2, -2.4, -1.1, -0.7,
	1.5666, 0.0, 0.0, 0.4, -2.4, -1.1, -0.7,
	1.5833, 0.0, 0.1, 0.5, -2.4, -1.1, -0.7,
	1.6000, 0.0, 0.1, 0.9, -2.4, -1.1, -0.7,
	1.6166, 0.0, 0.1, 0.5, -2.4, -1.1, -0.7,
	1.6333, 0.0, 0.0, 0.4, -2.4, -1.1, -0.7,
	1.6500, 0.0, 0.0, 0.3, -2.4, -1.1, -0.7,
	1.6666, 0.0, 0.0, 0.2, -2.4, -1.1, -0.7,
	1.6833, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.7000, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.7166, 0.0, 0.0, 0.0, -1.8, -0.9, -0.4,
	1.7333, 0.0, 0.0, 0.0, -1.4, -0.7, -0.1,
	1.7500, 0.0, 0.0, 0.0, -1.4, -0.6, 0.2,
	1.7666, 0.0, 0.0, 0.0, -1.7, -0.3, 0.5,
	1.7833, 0.0, 0.0, 0.0, -2.5, 0.1, 0.6,
	1.8000, 0.0, 0.0, 0.0, -5.5, 0.9, 0.7,
	1.8166, 0.0, 0.0, 0.0, -4.2, 0.3, -1.3,
	1.8333, 0.0, 0.0, 0.0, -5.3, 0.6, -3.0,
	1.8500, 0.0, 0.0, 0.0, -2.7, 0.3, -1.8,
	1.8666, 0.1, 0.0, 0.0, -2.1, 0.3, -1.5,
	1.8833, 0.2, 0.0, 0.0, -2.2, 0.5, -1.5,
	1.9000, 0.3, 0.0, 0.0, -3.0, 1.0, -1.7,
	1.9166, 0.6, 0.0, 0.1, -4.2, 2.1, -2.0,
	1.9333, 1.0, 0.1, 0.1, -5.0, 3.3, -1.8,
	1.9500, 1.5, 0.1, 0.2, -6.0, 4.7, -1.5,
	1.9666, 2.2, 0.2, 0.2, -8.6, 7.5, -1.5,
	1.9833, 3.2, 0.4, 0.4, -6.2, 5.3, -0.8,
	2.0000, 3.5, 0.6, 0.5, -5.6, 4.3, -0.6,
	2.0166, 2.4, 0.6, 0.4, -5.4, 3.2, -0.5,
	2.0333, 1.9, 0.6, 0.4, -5.8, 2.0, -0.5,
	2.0500, 1.1, 0.5, 0.2, -7.7, 1.0, -0.7,
	2.0666, 0.7, 0.3, 0.2, -5.3, -0.8, -0.6,
	2.0833, 0.3, 0.2, 0.1, -4.6, -2.4, -0.7,
	2.1000, 0.2, 0.1, 0.1, -3.4, -3.4, -0.7,
	2.1166, 0.1, 0.1, 0.1, -2.3, -3.5, -0.6,
	2.1333, 0.0, 0.0, 0.0, -1.3, -2.6, -0.4,
	2.1500, 0.0, 0.0, 0.0, -0.7, -1.9, -0.3,
	2.1666, 0.0, 0.0, 0.0, -0.4, -1.3, -0.2,
	2.1833, 0.1, -0.0, 0.0, -0.2, -0.8, -0.1,
	2.2000, 0.1, -0.0, -0.0, -0.1, -0.4, -0.1,
	2.2166, 0.2, -0.0, -0.0, -0.0, -0.2, -0.0,
	2.2333, 0.4, -0.1, -0.0, -0.0, -0.1, -0.0,
	2.2500, 0.6, -0.1, -0.1, -0.0, -0.0, -0.0,
	2.2666, 1.0, -0.2, -0.1, -0.0, -0.0, -0.0,
	2.2833, 1.4, -0.3, -0.2, -0.0, -0.0, -0.0,
	2.3000, 1.8, -0.4, -0.2, -0.1, -0.0, -0.0,
	2.3166, 2.9, -0.7, -0.4, -0.1, -0.0, -0.1,
	2.3333, 1.8, -0.5, -0.2, -0.1, -0.0, -0.1,
	2.3500, 1.4, -0.4, -0.2, -0.2, -0.1, -0.1,
	2.3666, 1.0, -0.4, -0.1, -0.3, -0.1, -0.2,
	2.3833, 0.8, -0.3, -0.0, -0.4, -0.1, -0.3,
	2.4000, 0.6, -0.3, 0.0, -0.4, -0.1, -0.2,
	2.4166, 0.5, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.4333, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.4500, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.4666, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.4833, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.5000, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.5166, 0.5, -0.3, 0.1, -0.4, -0.1, -0.2,
	2.5333, 0.6, -0.4, 0.1, -0.5, -0.1, -0.3,
	2.5500, 0.9, -0.5, 0.1, -0.8, -0.2, -0.5,
	2.5666, 1.4, -0.8, 0.2, -1.1, -0.3, -0.7,
	2.5833, 2.3, -1.5, 0.3, -1.9, -0.5, -1.2]
const SH_E_1 := [
	0.0000, 0.8, -0.3, 0.3, -1.0, -0.1, 0.3,
	0.0166, 1.0, -0.4, 0.3, -1.3, -0.1, 0.4,
	0.0333, 0.7, -0.2, 0.2, -1.8, -0.2, 0.6,
	0.0500, 0.5, -0.1, 0.2, -2.4, -0.2, 0.9,
	0.0666, 0.3, -0.0, 0.2, -3.2, -0.1, 1.2,
	0.0833, 0.2, 0.1, 0.1, -5.0, -0.0, 1.8,
	0.1000, 0.1, 0.1, 0.2, -3.5, 0.3, 1.2,
	0.1166, 0.1, 0.2, 0.2, -3.1, 0.7, 0.9,
	0.1333, 0.0, 0.3, 0.2, -2.8, 1.2, 0.7,
	0.1500, 0.0, 0.4, 0.3, -2.8, 1.7, 0.6,
	0.1666, 0.1, 0.3, 0.2, -3.3, 2.4, 0.8,
	0.1833, 0.2, 0.3, 0.2, -2.5, 1.9, 0.8,
	0.2000, 0.3, 0.4, 0.2, -2.3, 1.7, 1.1,
	0.2166, 0.6, 0.5, 0.2, -2.2, 1.5, 1.3,
	0.2333, 1.0, 0.7, 0.2, -2.2, 1.4, 1.4,
	0.2500, 1.5, 1.1, 0.3, -2.7, 1.5, 1.7,
	0.2666, 2.3, 1.5, 0.5, -2.2, 1.0, 1.1,
	0.2833, 3.0, 2.0, 0.6, -2.1, 0.7, 0.7,
	0.3000, 4.8, 3.2, 1.0, -2.2, 0.6, 0.4,
	0.3166, 3.0, 2.0, 0.6, -1.6, 0.4, 0.2,
	0.3333, 2.2, 1.5, 0.5, -1.2, 0.3, 0.1,
	0.3500, 1.5, 1.0, 0.3, -0.9, 0.2, 0.1,
	0.3666, 0.9, 0.7, 0.2, -0.6, 0.1, 0.1,
	0.3833, 0.5, 0.4, 0.1, -0.4, 0.1, 0.0,
	0.4000, 0.2, 0.2, -0.0, -0.3, 0.0, 0.0,
	0.4166, -0.1, 0.1, -0.1, -0.2, 0.0, 0.0,
	0.4333, -0.3, -0.0, -0.1, -0.1, 0.0, 0.0,
	0.4500, -0.5, -0.1, -0.2, -0.1, 0.0, 0.0,
	0.4666, -0.7, -0.2, -0.3, -0.0, 0.0, 0.0,
	0.4833, -0.9, -0.2, -0.3, -0.0, 0.0, 0.0,
	0.5000, -0.9, -0.2, -0.3, -0.0, 0.0, 0.0,
	0.5166, -1.0, -0.2, -0.3, -0.0, -0.0, 0.0,
	0.5333, -1.1, -0.3, -0.4, -0.0, -0.0, 0.0,
	0.5500, -1.2, -0.3, -0.4, -0.1, -0.0, 0.0,
	0.5666, -1.4, -0.3, -0.5, -0.1, -0.0, 0.0,
	0.5833, -1.7, -0.4, -0.6, -0.3, -0.0, 0.1,
	0.6000, -2.0, -0.5, -0.7, -0.5, -0.0, 0.1,
	0.6166, -2.0, -0.4, -0.6, -0.8, -0.0, 0.1,
	0.6333, -2.0, -0.4, -0.6, -1.1, -0.0, 0.2,
	0.6500, -2.0, -0.4, -0.6, -1.6, -0.0, 0.3,
	0.6666, -1.5, -0.3, -0.4, -2.2, -0.0, 0.3,
	0.6833, -1.1, -0.2, -0.3, -3.0, 0.0, 0.4,
	0.7000, -0.8, -0.1, -0.2, -3.3, 0.1, 0.4,
	0.7166, -0.6, -0.0, -0.1, -3.7, 0.2, 0.4,
	0.7333, -0.4, 0.1, 0.1, -4.7, 0.4, 0.5,
	0.7500, -0.4, 0.3, 0.2, -3.7, 0.5, 0.3,
	0.7666, -0.4, 0.5, 0.4, -3.2, 0.7, 0.1,
	0.7833, -0.6, 0.8, 0.7, -2.9, 0.9, -0.0,
	0.8000, -0.8, 1.1, 0.9, -2.6, 1.1, -0.1,
	0.8166, -1.0, 1.6, 1.3, -2.5, 1.2, -0.2,
	0.8333, -1.4, 2.2, 1.8, -2.5, 1.3, -0.3,
	0.8500, -1.4, 2.2, 1.8, -2.6, 1.3, -0.4,
	0.8666, -1.4, 2.2, 1.8, -2.7, 1.2, -0.4,
	0.8833, -1.4, 2.2, 1.8, -2.9, 1.1, -0.5,
	0.9000, -1.4, 2.2, 1.8, -2.9, 0.9, -0.5,
	0.9166, -1.4, 2.2, 1.8, -3.0, 0.6, -0.6,
	0.9333, -1.4, 2.2, 1.8, -2.8, 0.2, -0.6,
	0.9500, -1.4, 2.2, 1.8, -2.7, -0.1, -0.6,
	0.9666, -1.4, 2.2, 1.8, -2.7, -0.4, -0.7,
	0.9833, -1.4, 2.2, 1.8, -2.6, -0.7, -0.7,
	1.0000, -1.4, 2.2, 1.8, -2.5, -0.8, -0.7,
	1.0166, -1.4, 2.1, 1.8, -2.5, -1.0, -0.7,
	1.0333, -1.4, 2.1, 1.9, -2.5, -1.1, -0.7,
	1.0500, -1.0, 1.5, 1.4, -2.5, -1.1, -0.7,
	1.0666, -0.7, 1.1, 1.1, -2.4, -1.1, -0.7,
	1.0833, -0.5, 0.8, 0.8, -2.4, -1.1, -0.7,
	1.1000, -0.3, 0.5, 0.5, -2.4, -1.1, -0.7,
	1.1166, -0.2, 0.3, 0.4, -2.4, -1.1, -0.7,
	1.1333, -0.1, 0.2, 0.2, -2.4, -1.1, -0.7,
	1.1500, -0.1, 0.1, 0.1, -2.4, -1.1, -0.7,
	1.1666, -0.0, 0.1, 0.1, -2.4, -1.1, -0.7,
	1.1833, -0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.2000, -0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.2166, -0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.2333, -0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.2500, -0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.2666, -0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.2833, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3000, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3166, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3333, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3500, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3666, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.3833, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4000, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4166, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4333, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4500, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4666, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.4833, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5000, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5166, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5333, 0.0, 0.0, 0.0, -2.4, -1.1, -0.7,
	1.5500, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.5666, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.5833, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.6000, 0.0, 0.0, 0.2, -2.4, -1.1, -0.7,
	1.6166, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.6333, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.6500, 0.0, 0.0, 0.1, -2.4, -1.1, -0.7,
	1.6666, 0.0, -0.0, 0.0, -2.4, -1.1, -0.7,
	1.6833, 0.0, -0.0, 0.0, -2.4, -1.1, -0.7,
	1.7000, 0.1, -0.0, 0.0, -2.4, -1.1, -0.6,
	1.7166, 0.2, -0.0, 0.0, -2.0, -0.9, -0.4,
	1.7333, 0.3, -0.1, 0.0, -1.9, -0.8, -0.1,
	1.7500, 0.6, -0.1, 0.0, -2.1, -0.6, 0.2,
	1.7666, 1.1, -0.2, 0.1, -2.7, -0.4, 0.8,
	1.7833, 1.7, -0.4, 0.1, -3.7, -0.1, 1.3,
	1.8000, 2.6, -0.5, 0.2, -5.2, 0.5, 1.8,
	1.8166, 3.8, -0.7, 0.2, -6.8, 1.3, 2.0,
	1.8333, 5.1, -0.9, 0.3, -10.9, 3.2, 2.4,
	1.8500, 6.9, -1.1, 0.4, -5.2, 1.2, 0.7,
	1.8666, 7.8, -1.2, 0.5, -3.3, 0.3, -0.2,
	1.8833, 8.9, -1.3, 0.5, -2.3, -0.3, -1.0,
	1.9000, 11.4, -1.7, 0.7, -2.0, -0.7, -1.7,
	1.9166, 8.6, -1.5, 0.7, -2.4, -1.0, -2.5,
	1.9333, 7.6, -1.7, 0.8, -2.3, -1.0, -2.5,
	1.9500, 6.8, -2.3, 1.1, -1.6, -0.7, -1.8,
	1.9666, 6.8, -3.2, 1.7, -1.2, -0.5, -1.3,
	1.9833, 7.8, -4.6, 2.7, -0.8, -0.4, -0.9,
	2.0000, 9.8, -6.3, 3.9, -0.5, -0.2, -0.6,
	2.0166, 13.9, -9.1, 5.8, -0.3, -0.1, -0.4,
	2.0333, 10.2, -5.3, 2.1, -0.2, -0.1, -0.2,
	2.0500, 11.5, -4.7, -0.5, -0.1, -0.0, -0.1,
	2.0666, 5.1, -2.2, -0.8, -0.1, -0.0, -0.1,
	2.0833, 2.5, -1.2, -0.8, -0.0, -0.0, -0.0,
	2.1000, 1.2, -0.7, -0.6, -0.0, -0.0, -0.0,
	2.1166, 0.6, -0.4, -0.4, -0.0, -0.0, -0.0,
	2.1333, 0.3, -0.2, -0.3, -0.0, -0.0, -0.0,
	2.1500, 0.2, -0.1, -0.2, -0.0, -0.0, -0.0,
	2.1666, 0.1, -0.1, -0.1, -0.0, 0.0, -0.0,
	2.1833, 0.1, -0.0, -0.1, -0.0, 0.0, -0.0,
	2.2000, 0.1, -0.0, -0.0, -0.0, 0.0, -0.0,
	2.2166, 0.2, -0.1, -0.1, -0.0, 0.0, -0.0,
	2.2333, 0.3, -0.1, -0.1, -0.0, -0.0, -0.0,
	2.2500, 0.5, -0.1, -0.1, -0.0, -0.0, -0.0,
	2.2666, 0.7, -0.2, -0.2, -0.0, -0.0, -0.0,
	2.2833, 1.0, -0.3, -0.3, -0.0, -0.0, -0.0,
	2.3000, 1.3, -0.3, -0.4, -0.1, -0.0, -0.0,
	2.3166, 2.0, -0.6, -0.6, -0.1, -0.0, -0.1,
	2.3333, 1.4, -0.4, -0.4, -0.1, -0.0, -0.1,
	2.3500, 1.1, -0.3, -0.3, -0.2, -0.0, -0.1,
	2.3666, 0.9, -0.3, -0.2, -0.2, -0.1, -0.1,
	2.3833, 0.7, -0.3, -0.1, -0.3, -0.1, -0.2,
	2.4000, 0.6, -0.3, -0.1, -0.3, -0.1, -0.2,
	2.4166, 0.5, -0.3, -0.0, -0.3, -0.1, -0.2,
	2.4333, 0.5, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.4500, 0.4, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.4666, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.4833, 0.5, -0.3, 0.1, -0.4, -0.1, -0.2,
	2.5000, 0.6, -0.3, 0.1, -0.4, -0.1, -0.3,
	2.5166, 0.7, -0.4, 0.1, -0.6, -0.2, -0.4,
	2.5333, 1.0, -0.6, 0.1, -0.8, -0.2, -0.5,
	2.5500, 1.5, -0.8, 0.1, -1.2, -0.3, -0.8,
	2.5666, 2.2, -1.2, 0.2, -1.8, -0.5, -1.2,
	2.5833, 3.6, -2.1, 0.4, -2.9, -0.8, -1.9]
const SH_P_0 := [
	0.0000, 1.3, -0.5, 0.1, -0.7, -0.2, -0.4,
	0.0166, 1.5, -0.5, 0.1, -0.6, -0.2, -0.3,
	0.0333, 1.0, -0.3, 0.1, -0.6, -0.2, -0.2,
	0.0500, 0.7, -0.2, 0.1, -1.0, -0.5, -0.2,
	0.0666, 0.4, -0.0, 0.1, -0.5, -0.0, -0.1,
	0.0833, 0.2, 0.1, 0.2, -0.5, 0.3, -0.1,
	0.1000, 0.1, 0.2, 0.2, -0.7, 0.7, -0.1,
	0.1166, 0.0, 0.3, 0.2, -1.2, 1.2, -0.1,
	0.1333, -0.1, 0.3, 0.2, -1.9, 2.0, -0.1,
	0.1500, -0.1, 0.4, 0.3, -2.8, 2.9, 0.1,
	0.1666, -0.1, 0.3, 0.2, -4.8, 4.8, 0.5,
	0.1833, -0.1, 0.2, 0.1, -3.3, 3.1, 0.8,
	0.2000, -0.0, 0.1, 0.1, -3.0, 2.6, 1.4,
	0.2166, -0.0, 0.1, 0.1, -3.0, 2.2, 2.0,
	0.2333, -0.0, 0.1, 0.0, -3.2, 2.0, 2.5,
	0.2500, 0.0, 0.1, 0.0, -4.4, 2.5, 3.5,
	0.2666, 0.0, 0.1, 0.0, -3.3, 1.6, 2.2,
	0.2833, 0.0, 0.2, 0.0, -3.0, 1.2, 1.4,
	0.3000, 0.0, 0.3, -0.0, -3.2, 1.0, 0.7,
	0.3166, 0.0, 0.2, -0.0, -2.2, 0.6, 0.3,
	0.3333, -0.0, 0.1, -0.0, -1.6, 0.4, 0.1,
	0.3500, -0.1, 0.1, -0.1, -1.1, 0.2, 0.1,
	0.3666, -0.1, 0.0, -0.1, -0.8, 0.1, 0.0,
	0.3833, -0.3, 0.0, -0.2, -0.5, 0.1, 0.0,
	0.4000, -0.5, -0.0, -0.4, -0.3, 0.0, 0.0,
	0.4166, -0.8, -0.1, -0.6, -0.3, 0.0, 0.0,
	0.4333, -1.2, -0.1, -0.9, -0.3, 0.0, 0.0,
	0.4500, -1.7, -0.2, -1.2, -0.5, 0.0, 0.0,
	0.4666, -2.8, -0.3, -1.9, -0.9, 0.1, 0.0,
	0.4833, -2.0, -0.2, -1.4, -1.6, 0.1, 0.1,
	0.5000, -1.7, -0.2, -1.2, -2.4, 0.1, 0.1,
	0.5166, -1.3, -0.2, -0.8, -3.4, 0.2, 0.1,
	0.5333, -0.9, -0.1, -0.6, -5.3, 0.3, 0.2,
	0.5500, -0.6, -0.1, -0.3, -4.5, 0.3, 0.1,
	0.5666, -0.4, 0.0, -0.1, -4.4, 0.3, 0.1,
	0.5833, -0.3, 0.1, 0.0, -4.6, 0.6, -0.0,
	0.6000, -0.3, 0.3, 0.2, -4.0, 0.9, -0.1,
	0.6166, -0.5, 0.7, 0.5, -3.7, 1.3, -0.2,
	0.6333, -0.7, 1.1, 0.9, -3.8, 1.8, -0.3,
	0.6500, -1.1, 1.8, 1.4, -3.1, 1.7, -0.3,
	0.6666, -1.6, 2.5, 2.0, -2.9, 1.8, -0.4,
	0.6833, -2.5, 4.0, 3.2, -2.8, 1.7, -0.4,
	0.7000, -1.9, 3.1, 2.5, -2.8, 1.6, -0.5,
	0.7166, -1.8, 2.9, 2.3, -2.9, 1.5, -0.6,
	0.7333, -1.7, 2.7, 2.1, -3.4, 1.5, -0.7,
	0.7500, -1.6, 2.5, 2.0, -3.1, 1.0, -0.7,
	0.7666, -1.6, 2.5, 2.0, -3.1, 0.6, -0.7,
	0.7833, -1.5, 2.4, 1.9, -3.1, 0.2, -0.7,
	0.8000, -1.5, 2.4, 1.9, -3.2, -0.2, -0.7,
	0.8166, -1.5, 2.4, 1.9, -2.8, -0.5, -0.6,
	0.8333, -1.5, 2.4, 1.9, -2.7, -0.7, -0.6,
	0.8500, -1.5, 2.4, 1.9, -2.5, -0.8, -0.5,
	0.8666, -1.5, 2.4, 1.9, -2.4, -0.9, -0.5,
	0.8833, -1.5, 2.4, 1.9, -2.4, -1.0, -0.5,
	0.9000, -1.0, 1.6, 1.3, -2.3, -1.0, -0.5,
	0.9166, -0.7, 1.2, 0.9, -2.3, -1.0, -0.5,
	0.9333, -0.5, 0.8, 0.6, -2.3, -1.0, -0.5,
	0.9500, -0.3, 0.5, 0.4, -2.3, -1.0, -0.5,
	0.9666, -0.1, 0.3, 0.3, -2.3, -1.0, -0.5,
	0.9833, -0.0, 0.2, 0.3, -2.3, -1.0, -0.5,
	1.0000, 0.1, 0.1, 0.3, -2.3, -1.0, -0.5,
	1.0166, 0.1, 0.2, 0.4, -2.3, -1.0, -0.5,
	1.0333, 0.1, 0.1, 0.4, -2.3, -1.0, -0.5,
	1.0500, 0.1, 0.1, 0.4, -2.3, -1.0, -0.5,
	1.0666, 0.1, 0.1, 0.3, -2.3, -1.0, -0.5,
	1.0833, 0.1, 0.1, 0.2, -2.3, -1.0, -0.5,
	1.1000, 0.1, 0.1, 0.2, -2.3, -1.0, -0.5,
	1.1166, 0.1, 0.1, 0.2, -2.3, -1.0, -0.5,
	1.1333, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.1500, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.1666, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.1833, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2000, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2166, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2333, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2500, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2666, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2833, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3000, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3166, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3333, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3500, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3666, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.3833, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.4000, 0.0, 0.0, 0.2, -2.3, -1.0, -0.5,
	1.4166, 0.0, 0.0, 0.4, -2.3, -1.0, -0.5,
	1.4333, 0.0, 0.1, 0.5, -2.3, -1.0, -0.5,
	1.4500, 0.0, 0.1, 0.9, -2.3, -1.0, -0.5,
	1.4666, 0.0, 0.1, 0.5, -2.3, -1.0, -0.5,
	1.4833, 0.0, 0.0, 0.4, -2.3, -1.0, -0.5,
	1.5000, 0.0, 0.0, 0.3, -2.3, -1.0, -0.5,
	1.5166, 0.0, 0.0, 0.2, -2.3, -1.0, -0.5,
	1.5333, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.5500, 0.0, 0.0, 0.1, -2.3, -1.1, -0.4,
	1.5666, 0.0, 0.0, 0.0, -1.8, -0.9, -0.3,
	1.5833, 0.0, 0.0, 0.0, -1.6, -0.8, -0.1,
	1.6000, 0.0, 0.0, 0.0, -1.7, -0.9, 0.2,
	1.6166, 0.0, 0.0, 0.0, -2.2, -1.0, 0.6,
	1.6333, 0.0, 0.0, 0.0, -3.3, -1.1, 1.1,
	1.6500, 0.0, 0.0, 0.0, -5.3, -1.3, 1.6,
	1.6666, 0.0, 0.0, 0.0, -5.8, -1.1, 1.4,
	1.6833, 0.0, 0.0, 0.0, -7.0, -1.0, 1.2,
	1.7000, 0.0, 0.0, 0.0, -3.7, -0.5, 0.3,
	1.7166, 0.1, 0.0, 0.0, -2.7, -0.2, -0.3,
	1.7333, 0.2, 0.0, 0.0, -2.6, 0.3, -0.8,
	1.7500, 0.4, 0.0, 0.1, -3.3, 0.9, -1.1,
	1.7666, 0.8, 0.0, 0.1, -4.6, 2.1, -1.3,
	1.7833, 1.4, 0.1, 0.2, -5.2, 3.4, -1.1,
	1.8000, 2.2, 0.2, 0.3, -6.1, 4.9, -0.7,
	1.8166, 3.1, 0.3, 0.4, -8.1, 7.4, -0.5,
	1.8333, 4.6, 0.5, 0.7, -5.9, 5.3, -0.1,
	1.8500, 4.7, 0.6, 0.8, -5.5, 4.3, 0.2,
	1.8666, 3.1, 0.6, 0.5, -5.5, 3.2, 0.3,
	1.8833, 2.1, 0.6, 0.4, -6.0, 2.0, 0.4,
	1.9000, 1.3, 0.4, 0.2, -8.3, 0.8, 0.5,
	1.9166, 0.8, 0.3, 0.1, -5.4, -1.1, 0.2,
	1.9333, 0.4, 0.2, 0.1, -4.4, -2.8, 0.0,
	1.9500, 0.2, 0.1, 0.1, -3.5, -4.2, -0.2,
	1.9666, 0.1, 0.1, 0.1, -2.2, -4.0, -0.2,
	1.9833, 0.0, 0.0, 0.0, -1.2, -3.0, -0.2,
	2.0000, 0.0, 0.0, 0.0, -0.7, -2.1, -0.2,
	2.0166, 0.0, 0.0, 0.0, -0.3, -1.4, -0.1,
	2.0333, 0.1, -0.0, 0.0, -0.1, -0.8, -0.1,
	2.0500, 0.1, -0.0, -0.0, -0.1, -0.5, -0.0,
	2.0666, 0.2, -0.0, -0.0, -0.0, -0.2, -0.0,
	2.0833, 0.4, -0.1, -0.0, -0.0, -0.1, -0.0,
	2.1000, 0.6, -0.1, -0.1, -0.0, -0.1, -0.0,
	2.1166, 1.0, -0.2, -0.1, -0.0, -0.0, -0.0,
	2.1333, 1.4, -0.3, -0.2, -0.0, -0.0, -0.0,
	2.1500, 1.8, -0.4, -0.2, -0.1, -0.0, -0.0,
	2.1666, 2.9, -0.7, -0.4, -0.1, -0.0, -0.1,
	2.1833, 1.8, -0.5, -0.2, -0.1, -0.0, -0.1,
	2.2000, 1.4, -0.4, -0.2, -0.2, -0.1, -0.1,
	2.2166, 1.0, -0.4, -0.1, -0.3, -0.1, -0.2,
	2.2333, 0.8, -0.3, -0.0, -0.4, -0.1, -0.3,
	2.2500, 0.6, -0.3, 0.0, -0.4, -0.1, -0.2,
	2.2666, 0.5, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.2833, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3000, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3166, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3333, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3500, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3666, 0.5, -0.3, 0.1, -0.4, -0.1, -0.2,
	2.3833, 0.6, -0.4, 0.1, -0.5, -0.1, -0.3,
	2.4000, 0.9, -0.5, 0.1, -0.8, -0.2, -0.5,
	2.4166, 1.4, -0.8, 0.2, -1.1, -0.3, -0.7,
	2.4333, 2.3, -1.5, 0.3, -1.9, -0.5, -1.2]
const SH_P_1 := [
	0.0000, 0.7, -0.3, 0.2, -1.1, -0.1, 0.2,
	0.0166, 0.8, -0.3, 0.3, -1.3, -0.1, 0.3,
	0.0333, 0.6, -0.2, 0.2, -1.8, -0.2, 0.5,
	0.0500, 0.4, -0.1, 0.2, -2.5, -0.2, 0.7,
	0.0666, 0.3, -0.0, 0.1, -3.3, -0.1, 0.9,
	0.0833, 0.2, 0.1, 0.1, -5.1, 0.0, 1.4,
	0.1000, 0.1, 0.1, 0.2, -3.6, 0.3, 0.9,
	0.1166, 0.1, 0.2, 0.2, -3.2, 0.7, 0.7,
	0.1333, 0.0, 0.3, 0.2, -2.9, 1.1, 0.5,
	0.1500, 0.0, 0.4, 0.3, -2.9, 1.6, 0.5,
	0.1666, 0.1, 0.3, 0.2, -3.4, 2.3, 0.7,
	0.1833, 0.2, 0.3, 0.2, -2.6, 1.8, 0.8,
	0.2000, 0.3, 0.4, 0.2, -2.4, 1.6, 1.1,
	0.2166, 0.6, 0.5, 0.2, -2.2, 1.5, 1.3,
	0.2333, 0.9, 0.8, 0.3, -2.3, 1.3, 1.4,
	0.2500, 1.4, 1.1, 0.5, -2.8, 1.4, 1.7,
	0.2666, 2.1, 1.6, 0.7, -2.3, 1.0, 1.2,
	0.2833, 2.8, 2.1, 1.0, -2.1, 0.7, 0.8,
	0.3000, 4.5, 3.4, 1.6, -2.2, 0.5, 0.4,
	0.3166, 2.8, 2.1, 1.0, -1.7, 0.3, 0.2,
	0.3333, 2.1, 1.6, 0.7, -1.3, 0.2, 0.1,
	0.3500, 1.4, 1.1, 0.5, -1.0, 0.2, 0.1,
	0.3666, 0.9, 0.7, 0.3, -0.7, 0.1, 0.1,
	0.3833, 0.5, 0.4, 0.1, -0.5, 0.1, 0.0,
	0.4000, 0.1, 0.2, 0.0, -0.4, 0.1, 0.0,
	0.4166, -0.1, 0.1, -0.1, -0.4, 0.0, 0.0,
	0.4333, -0.3, -0.0, -0.1, -0.4, 0.0, 0.0,
	0.4500, -0.5, -0.1, -0.2, -0.6, 0.0, 0.0,
	0.4666, -0.7, -0.2, -0.3, -0.9, 0.1, 0.0,
	0.4833, -0.9, -0.2, -0.3, -1.4, 0.1, 0.1,
	0.5000, -0.7, -0.2, -0.3, -1.9, 0.1, 0.1,
	0.5166, -0.6, -0.1, -0.2, -2.6, 0.1, 0.1,
	0.5333, -0.4, -0.1, -0.1, -3.5, 0.2, 0.1,
	0.5500, -0.3, -0.0, -0.1, -3.5, 0.2, 0.1,
	0.5666, -0.2, 0.1, 0.0, -3.7, 0.3, 0.0,
	0.5833, -0.2, 0.2, 0.1, -4.3, 0.4, -0.0,
	0.6000, -0.3, 0.3, 0.2, -3.5, 0.6, -0.1,
	0.6166, -0.4, 0.5, 0.4, -3.1, 0.8, -0.1,
	0.6333, -0.6, 0.8, 0.7, -2.8, 1.0, -0.2,
	0.6500, -0.8, 1.2, 1.0, -2.6, 1.2, -0.3,
	0.6666, -1.0, 1.6, 1.3, -2.5, 1.3, -0.4,
	0.6833, -1.4, 2.2, 1.8, -2.5, 1.4, -0.4,
	0.7000, -1.4, 2.2, 1.8, -2.6, 1.4, -0.5,
	0.7166, -1.4, 2.2, 1.8, -2.7, 1.4, -0.6,
	0.7333, -1.4, 2.2, 1.8, -3.0, 1.3, -0.7,
	0.7500, -1.4, 2.2, 1.8, -3.0, 1.0, -0.7,
	0.7666, -1.4, 2.2, 1.8, -3.1, 0.7, -0.8,
	0.7833, -1.4, 2.2, 1.8, -2.8, 0.3, -0.7,
	0.8000, -1.4, 2.2, 1.8, -2.7, 0.0, -0.6,
	0.8166, -1.4, 2.2, 1.8, -2.6, -0.3, -0.6,
	0.8333, -1.4, 2.2, 1.9, -2.5, -0.5, -0.6,
	0.8500, -1.4, 2.2, 1.9, -2.4, -0.7, -0.5,
	0.8666, -1.4, 2.2, 1.9, -2.4, -0.8, -0.5,
	0.8833, -1.4, 2.1, 2.0, -2.4, -0.9, -0.5,
	0.9000, -1.0, 1.6, 1.6, -2.4, -1.0, -0.5,
	0.9166, -0.7, 1.2, 1.3, -2.3, -1.0, -0.5,
	0.9333, -0.4, 0.8, 1.2, -2.3, -1.0, -0.5,
	0.9500, -0.2, 0.5, 1.1, -2.3, -1.0, -0.5,
	0.9666, -0.1, 0.3, 1.1, -2.3, -1.0, -0.5,
	0.9833, 0.0, 0.2, 1.1, -2.3, -1.0, -0.5,
	1.0000, 0.1, 0.1, 1.1, -2.3, -1.0, -0.5,
	1.0166, 0.1, 0.0, 0.8, -2.3, -1.0, -0.5,
	1.0333, 0.1, 0.0, 0.6, -2.3, -1.0, -0.5,
	1.0500, 0.1, -0.0, 0.4, -2.3, -1.0, -0.5,
	1.0666, 0.0, -0.0, 0.2, -2.3, -1.0, -0.5,
	1.0833, 0.0, -0.0, 0.2, -2.3, -1.0, -0.5,
	1.1000, 0.0, -0.0, 0.1, -2.3, -1.0, -0.5,
	1.1166, 0.0, -0.0, 0.1, -2.3, -1.0, -0.5,
	1.1333, 0.0, -0.0, 0.0, -2.3, -1.0, -0.5,
	1.1500, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.1666, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.1833, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2000, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2166, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2333, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2500, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2666, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.2833, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3000, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3166, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3333, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3500, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3666, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.3833, 0.0, 0.0, 0.0, -2.3, -1.0, -0.5,
	1.4000, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.4166, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.4333, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.4500, 0.0, 0.0, 0.2, -2.3, -1.0, -0.5,
	1.4666, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.4833, 0.0, 0.0, 0.1, -2.3, -1.0, -0.5,
	1.5000, 0.0, -0.0, 0.1, -2.3, -1.0, -0.5,
	1.5166, 0.0, -0.0, 0.0, -2.3, -1.0, -0.5,
	1.5333, 0.0, -0.0, 0.0, -2.3, -1.0, -0.4,
	1.5500, 0.1, -0.0, 0.0, -2.3, -1.0, -0.4,
	1.5666, 0.2, -0.1, 0.0, -1.9, -0.8, -0.2,
	1.5833, 0.3, -0.1, 0.0, -1.7, -0.7, 0.0,
	1.6000, 0.6, -0.3, 0.0, -1.7, -0.5, 0.3,
	1.6166, 1.0, -0.5, 0.0, -2.1, -0.1, 0.5,
	1.6333, 1.6, -0.8, 0.0, -2.8, 0.6, 0.4,
	1.6500, 2.4, -1.1, 0.0, -4.9, 2.1, 0.1,
	1.6666, 3.5, -1.6, 0.1, -3.5, 2.9, -1.6,
	1.6833, 4.7, -2.1, 0.1, -2.5, 5.6, -3.0,
	1.7000, 6.7, -2.8, 0.1, -1.3, 2.4, -1.6,
	1.7166, 6.5, -2.4, 0.1, -1.2, 1.2, -1.2,
	1.7333, 6.9, -2.1, 0.1, -1.6, 0.4, -1.1,
	1.7500, 7.8, -1.8, 0.1, -2.1, -0.1, -1.2,
	1.7666, 6.9, -0.8, 0.2, -2.8, -0.3, -1.6,
	1.7833, 6.8, -0.2, 0.4, -3.1, -0.3, -1.7,
	1.8000, 7.4, 0.1, 0.8, -2.2, -0.2, -1.2,
	1.8166, 7.5, -0.5, 1.5, -1.6, -0.1, -0.9,
	1.8333, 8.6, -1.6, 2.6, -1.1, -0.1, -0.6,
	1.8500, 10.3, -2.9, 4.0, -0.7, -0.0, -0.4,
	1.8666, 16.5, -5.6, 7.4, -0.4, -0.0, -0.2,
	1.8833, 10.1, -2.7, 2.4, -0.2, 0.0, -0.1,
	1.9000, 9.8, -1.6, -0.5, -0.1, 0.0, -0.1,
	1.9166, 5.4, -0.7, -1.1, -0.1, 0.0, -0.0,
	1.9333, 3.2, -0.3, -1.1, -0.0, 0.0, -0.0,
	1.9500, 1.7, -0.2, -0.8, -0.0, 0.0, -0.0,
	1.9666, 0.8, -0.1, -0.5, -0.0, 0.0, -0.0,
	1.9833, 0.4, -0.1, -0.3, -0.0, 0.0, -0.0,
	2.0000, 0.2, -0.1, -0.2, -0.0, 0.0, -0.0,
	2.0166, 0.1, -0.0, -0.1, -0.0, 0.0, -0.0,
	2.0333, 0.1, -0.0, -0.1, -0.0, 0.0, 0.0,
	2.0500, 0.1, -0.0, -0.0, -0.0, 0.0, -0.0,
	2.0666, 0.2, -0.1, -0.1, -0.0, 0.0, -0.0,
	2.0833, 0.3, -0.1, -0.1, -0.0, -0.0, -0.0,
	2.1000, 0.5, -0.1, -0.1, -0.0, -0.0, -0.0,
	2.1166, 0.7, -0.2, -0.2, -0.0, -0.0, -0.0,
	2.1333, 1.0, -0.3, -0.3, -0.0, -0.0, -0.0,
	2.1500, 1.3, -0.3, -0.4, -0.1, -0.0, -0.0,
	2.1666, 2.0, -0.6, -0.6, -0.1, -0.0, -0.1,
	2.1833, 1.4, -0.4, -0.4, -0.1, -0.0, -0.1,
	2.2000, 1.1, -0.3, -0.3, -0.2, -0.0, -0.1,
	2.2166, 0.9, -0.3, -0.2, -0.2, -0.1, -0.1,
	2.2333, 0.7, -0.3, -0.1, -0.3, -0.1, -0.2,
	2.2500, 0.6, -0.3, -0.1, -0.3, -0.1, -0.2,
	2.2666, 0.5, -0.3, -0.0, -0.3, -0.1, -0.2,
	2.2833, 0.5, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.3000, 0.4, -0.3, 0.0, -0.3, -0.1, -0.2,
	2.3166, 0.4, -0.3, 0.1, -0.3, -0.1, -0.2,
	2.3333, 0.5, -0.3, 0.1, -0.4, -0.1, -0.2,
	2.3500, 0.6, -0.3, 0.1, -0.4, -0.1, -0.3,
	2.3666, 0.7, -0.4, 0.1, -0.6, -0.2, -0.4,
	2.3833, 1.0, -0.6, 0.1, -0.8, -0.2, -0.5,
	2.4000, 1.5, -0.8, 0.1, -1.2, -0.3, -0.8,
	2.4166, 2.2, -1.2, 0.2, -1.8, -0.5, -1.2,
	2.4333, 3.6, -2.1, 0.4, -2.9, -0.8, -1.9]
# ---- solved shifts END
