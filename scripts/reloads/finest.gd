## THE FINEST's reload (scripts/guns/finest.gd builds the gun, tools/blender/bfr.py the model): a
## Magnum Research BFR, the big single action with a FIXED five-shot cylinder, a loading gate in
## the right side of the recoil shield and an ejector rod in a housing under the barrel. It is
## loaded the real single-action way, one chamber at a time through the gate, never with a crane,
## a star or a speedloader.
##
## The real procedure (BFR / Ruger New Model pattern):
##   - the hammer must be fully down (the transfer-bar lockwork; there is NO half-cock): the gate
##     is opened, which unlocks the cylinder, and with the gate open the BFR's cylinder FREEWHEELS
##     both ways with no index clicks (unlike a Ruger, which turns one way and clicks), so each
##     chamber is lined up with the gate by eye, with a little hunt and peck;
##   - for each fired chamber in turn: roll it to the gate (the firing hand's index finger on the
##     cylinder, outside the guard), push the ejector rod's crescent knob back through its full
##     stroke so the rod drives the case out of the chamber and out through the gate (muzzle up so
##     it falls), let the rod come back under control (not snapping home), and put a fresh round in
##     nose first, its rim thumbed flush;
##   - close the gate (the cylinder is nudged until the bolt drops into a stop notch: one click),
##     back to the two-hand grip. The hammer stays down; it is thumb-cocked only to fire.
##   The gun stays in the firing hand (Richard Mann's method, American Rifleman "Back to Basics:
##   Running the Single-Action Revolver"): the right index finger turns the cylinder, the left hand
##   works the rod and loads. Its thumb, lying along the right of the frame in the two-hand grip,
##   is the one that flicks the gate open and pushes it shut (Mann shuts it with the right thumb;
##   in this two-hand hold the support thumb is the one beside it).
## Sources: the research brief's THE FINEST section and finest.json (scratchpad me/research: BFR
## and Beretta Stampede manuals by excerpt, American Rifleman, Handguns, American Hunter, SSUSA,
## Shooting Times, gunblast); checked again here by search: American Rifleman's BFR review
## (americanrifleman.org/content/bfr-single-action-revolver: "the cylinder is free-wheeling ... it
## can be rotated to the right or left when loading", no half-cock: the gate unlocks it), Handguns'
## BFR review ("open the gate, line up the chambers and push out the empty cases by sliding back
## the ejector rod") and American Rifleman's 350 Legend review (some cases resisted the rod).
##
## Lengths (game balance; the real thing is ~1.1 s a chamber to punch and ~1.4 s to load, about
## 14 s for five): the length follows the chambers to do, n = min(fired, reserve), there is no
## other "empty" step on this gun (nothing to rack, the hammer stays down):
##   OPEN 0.36 + n x PER 0.65 + CLOSE 0.38 s: 1 round 1.39 s, 2 2.04, 3 2.69, 4 3.34 (the old
##   flat 3.3), 5 (run dry) 3.99 s.
## Beats (s), each chamber's cycle from c = OPEN + i x PER, u its fraction:
##   0.00-0.29  the gun comes in toward the chest and the middle, turned muzzle-left and rolled right
##              side up (66 deg by 0.13) so the gate faces up (a 2-frame dip first); the support hand
##              peels off the wrap down and left, comes over the gun's top side (it faces left) and
##              hovers over the gate, palm down, its thumb reaching down onto the gate's top edge
##   0.13-0.21  the thumb flips the gate out and down on its hinge ("gate", 0.19); the cylinder is free
##   0.21-0.36  the support hand back over the top side, down round the left and forward under the
##              barrel to the ejector knob, the forearm hanging below the view; the right index finger
##              leaves the trigger and points along the frame
##   (the support hand's whole way is laid in camera space from the gate - over the top side, below
##   on the left, the belt off screen down left - so its forearm never crosses the shooting arm)
##   per chamber:
##     u 0.00-0.26  the right index rolls the cylinder to the next fired chamber, the short way round
##                  (it freewheels either way; the order of the fired chambers is the one with the
##                  least turning), past it by a few degrees and back (no clicks: a "turn" whisper)
##     u 0.20-0.38  the muzzle tips up; the index finger, hooked in front of the crescent knob from
##                  below, draws it back the full 70 mm: the rod's tip meets the case mouth ("rod":
##                  its knock at 0.07 s, u 0.30) and pushes the case 39 mm out; clear of the chamber
##                  it swings out of the gate, rear first, and drops at u 0.38 (debris with the
##                  round's own material, a late "case" landing 0.45 s later)
##     u 0.38-0.45  the rod eased home under the finger (the rod's knock at the end of "rod")
##     u 0.45-0.70  the hand down round the left to the belt (off screen, u 0.56-0.58) for one round,
##                  back up round the left and over the gun's top side with it pinched by the case,
##                  the hand over the gate palm down (the other three fingers tucked); the muzzle tips
##                  down so it goes in nose first
##     u 0.70-0.77  the nose into the chamber, the round swung into line
##     u 0.77-0.885 the fingers let go, the hand rises a little and the thumb's pad behind the rim slides
##                  it home and taps it flush: COMMIT +1 at 0.885 ("round": its tap at 0.11 s), a small kick
##     u 0.91-1.00  the hand away for the next knob stroke (overlapping the next turn)
##   after the last: +0.00-0.10 the thumb pushes the gate shut ("shut"); +0.08-0.19 the index nudges
##   the cylinder 18 deg into its stop notch (the click in "shut", 0.09 s in); +0.10-0.30 the hand
##   back on the wrap, the index back in the guard; the gun up to aim by the end (CLOSE 0.38).
## Interrupted (a weapon switch), the rounds already seated stay in (each is counted on its seat:
## the rig's _finish_reload tops up only what is still missing).
## Round 2 (handclip probe): the support palm at the knob turned a little less palm-up and its forearm
## hung steeper (never supinated past 90 deg as the muzzle tips up); with a shoulder stock the shooting
## forearm takes only part of the hang (never less than keeps its elbow below the wrist); both hands back
## on their holds take the rig's least hang; each hand gets its solved clearance shift (_shift).
## Round 3: the belt pouch high on the hip (a shorter trip, the long legs to and from it given more of
## the cycle); the round taken between the pads, settling into the pinch on the way up (the thumb was in
## it); with a stock fitted the little finger curls in on the grip, and the stock's mount sits a little
## up, forward and left on the butt (guns/finest.gd STOCK_SHIFT) so its pad clears the shooting forearm.
## Sounds: finest_gate, finest_turn, finest_rod, finest_case, finest_round, finest_shut
## (audio/reload_finest.py). The old finest_open/eject/load/close were the crane gun's.

const Models = preload("res://scripts/weapon_models.gd")
const RV = preload("res://scripts/reloads/revolver.gd")      # (its shift-table lookup)

const OPEN := 0.36
const PER := 0.65
const CLOSE := 0.38
const STEP := TAU / 5.0
const GATE_CH := Vector3(0.0135, 0.0125, -0.007)     # the rim's back of the chamber at the gate (root space)
const GATE_OPEN := -1.75
const STROKE := 0.07                                 # the rod's full stroke
const ROD_GAP := 0.031                               # rod travel before its tip meets a case mouth
const CASE_LEN := 0.0535                             # the case (the round minus its bullet)
const ARM_KNOB := Vector3(-0.5, -0.8, 0.3)          # the support forearm (camera space, wrist -> elbow) at the knob, at the gate
const ARM_GATE := Vector3(-0.5, -0.78, 0.4)          # (from down on the left, the hand over the gun's top)
const PALM_GATE_C := Vector3(0.15, -0.95, -0.25)     # (camera space) the palm down onto the gate (it faces up), a little forward and right
const PALM_KNOB_R := Vector3(0.75, 0.15, 0.65)       # (root) under the barrel, palm back toward the shooter, turned toward the eye
# (round 2: turned a little less palm-up, the forearm hanging steeper, so the forearm is never
# supinated past its quarter turn as the muzzle tips up for the first stroke)
const ARM_AT_KNOB := Vector3(-0.4, -0.85, 0.35)
# the support hand's way round the gun (camera-space offsets from the gate, m): over the gun's top
# side (it faces left, the gun rolled), below it on the left, and the belt (off screen)
const WP_LEFT := Vector3(-0.075, 0.05, 0.03)
const HOVER := Vector3(-0.015, 0.042, 0.01)          # (the palm over the thumb's work at the gate)
const WP_OFF := Vector3(-0.09, -0.06, 0.06)           # (off the wrap first: down, left and back)
const WP_LOW := Vector3(-0.1, -0.1, 0.02)
const WP_BELT := Vector3(-0.15, -0.25, 0.1)         # (a pouch high on the hip, just out of view)
const SIDE_AT := Vector3(-0.01, -0.07, -0.04)        # below the frame ahead of the trigger guard (root space)
const PALM_GATE := Vector3(0.25, 0.1, -1.0)           # (camera space) the hand upright under the gate, back of it to the eye
const PALM_PINCH := Vector3(-0.7, 0.0, -0.7)   # (root) behind and above the gate, the palm toward the muzzle and the gun
const PALM_KNOB := Vector3(0.3, 0.3, 0.9)      # (root) under the barrel, the palm back toward the shooter
const PINCH_OFF := Vector3(0.002, 0.002, 0.004)     # the pinch from a held round's rim
const BELT := Vector3(-0.05, -0.33, 0.12)            # where the support hand takes rounds (root space, off screen)

# the gun's work pose (camera-space offsets): in toward the chest and the middle, rolled right side up
const W_P := Vector3(-0.05, 0.04, 0.03)
const W_R := Vector3(-0.1, 0.35, 1.15)              # (rolled right side up about 66 deg: the gate faces up)
const TIP_UP := Vector3(0.15, 0.0, 0.0)              # added while punching (cases fall out of the gate)
const LITTLE_EASE := 0.10                           # (the shooting little finger's ease with a stock fitted)
const TIP_DOWN := Vector3(-0.12, 0.0, 0.05)          # added while loading (rounds go in nose first)


static func _todo(r, d: Dictionary) -> int:
	var fired: int = int(d["mag"]) - int(r.mags[r.cur])
	return clampi(mini(fired, int(r.reserves[r.cur])), 1, 5)


static func length(r, d: Dictionary, empty: bool) -> float:
	return OPEN + PER * _todo(r, d) + CLOSE


## The cylinder's rotation (rad about Z, absolute) that brings chamber k to the gate (3 o'clock):
## chamber k sits at PI/2 + k * STEP in the cylinder.
static func _align(k: int) -> float:
	return -(PI * 0.5 + k * STEP)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	var n := _todo(r, d)
	var fired: int = int(d["mag"]) - int(r.mags[r.cur])
	var s := int(round(r.spin_target / STEP))
	var c0 := -s * STEP                              # the cylinder now (locked, a chamber under the hammer)
	# the fired chambers: the last `fired` that came under the hammer (s-1, s-2, ...)
	var left: Array = []
	for j in range(1, fired + 1):
		left.append(posmod(s - j, 5))
	# the order with the least turning, each chamber reached the short way round (the BFR's
	# cylinder freewheels both ways); on a tie, clockwise (from behind) first
	var best: Array = []
	var best_cost := INF
	for order in _orders(left, n):
		var cur := c0
		var cost := 0.0
		var seq: Array = []
		for k in order:
			var dd := wrapf(_align(k) - cur, -PI, PI)
			if absf(absf(dd) - PI) < 0.01:
				dd = -absf(dd)
			cost += absf(dd) + (0.001 if dd > 0.0 else 0.0)
			cur += dd
			seq.append([k, cur])
		if cost < best_cost - 1e-6:
			best_cost = cost
			best = seq
	# the stop notch nearest to the last chamber's alignment (where the bolt drops on closing)
	var last: float = best[best.size() - 1][1]
	var dl := fposmod(last - c0 + STEP * 0.5, STEP) - STEP * 0.5
	r.reload_ev["c0"] = c0
	r.reload_ev["plan"] = best
	r.reload_ev["lock"] = last - dl
	r.reload_ev["n"] = n
	_props(m)


## Every ordering of `n` chambers taken from `ks` (n <= 5: at most 120).
static func _orders(ks: Array, n: int) -> Array:
	if n <= 0:
		return [[]]
	var out: Array = []
	for k in ks:
		var rest: Array = ks.duplicate()
		rest.erase(k)
		for tail in _orders(rest, n - 1):
			out.append([k] + tail)
	return out


# ---- props: a fresh round for the hand, a spent case for the rod to push out

static func _props(m: Dictionary) -> Array:
	var root: Node3D = m["root"]
	if root.has_meta("fin_props"):
		return root.get_meta("fin_props")
	var src: MeshInstance3D = null
	for c in (m["rounds"][0] as Node3D).get_children():
		if c is MeshInstance3D:
			src = c
	var live := Node3D.new()
	live.name = "fin_live"
	root.add_child(live)
	var case := Node3D.new()
	case.name = "fin_case"
	root.add_child(case)
	if src != null:
		var a := MeshInstance3D.new()
		a.mesh = src.mesh
		a.material_override = src.get_active_material(0)
		a.layers = src.layers
		a.cast_shadow = src.cast_shadow
		live.add_child(a)
		var b := MeshInstance3D.new()
		b.mesh = _case_mesh(src.mesh)
		b.material_override = src.get_active_material(0)
		b.layers = src.layers
		b.cast_shadow = src.cast_shadow
		case.add_child(b)
	live.visible = false
	case.visible = false
	var out := [live, case]
	root.set_meta("fin_props", out)
	return out


## The round's own mesh with its bullet cut away: a fired case (open at the mouth, as it is).
static func _case_mesh(src: Mesh) -> Mesh:
	var arr: Array = src.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in verts.size():
			idx.append(i)
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if verts[idx[t]].z > -CASE_LEN - 0.0002 and verts[idx[t + 1]].z > -CASE_LEN - 0.0002 and verts[idx[t + 2]].z > -CASE_LEN - 0.0002:
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
	arr[Mesh.ARRAY_INDEX] = keep
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## A round or case: its rim's back at `rim`, pointing (rim to nose) along `ax` (root space).
static func _place(n: Node3D, rim: Vector3, ax: Vector3) -> void:
	var z := -ax.normalized()
	var x := Vector3.UP.cross(z).normalized()
	n.transform = Transform3D(Basis(x, z.cross(x), z), rim)
	n.visible = true


# ---- the support hand (as the PUMP-12's: turned by where its fingers point and its palm faces)

static func _local_frame(m: Dictionary) -> Array:
	var lh: Node3D = m.get("lh")
	if lh == null or not lh.has_meta("hand_skel"):
		return [Vector3(1, 0, 0), Vector3(0, 1, 0)]
	if lh.has_meta("fin_frame"):
		return lh.get_meta("fin_frame")
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	Models.hand_open(sk, 0.0)
	var wr: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("hand")).origin
	var k2: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f2_1")).origin
	var k3: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f3_1")).origin
	var k5: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f5_1")).origin
	var f := (k3 - wr).normalized()
	var nn := f.cross(k5 - k2).normalized()
	if nn.y < 0.0:
		nn = -nn
	var out := [f, nn]
	lh.set_meta("fin_frame", out)
	return out


## A frame from a palm's normal and its forearm's direction (the forearm made square to the palm).
static func _frame(nn: Vector3, el: Vector3) -> Basis:
	var z := nn.normalized()
	var x := (el - z * el.dot(z)).normalized()
	return Basis(x, z.cross(x), z)


## The hand's forearm direction (toward the elbow) in its own node's space.
static func _elbow_local(m: Dictionary) -> Vector3:
	var lh: Node3D = m.get("lh")
	if lh == null or not lh.has_meta("elbow"):
		return Vector3(-0.3, -0.3, 0.9)
	return (lh.get_meta("elbow") as Vector3).normalized()


## A fingertip (1 thumb, 2 index ...) where it is now, in the hand node's space.
static func _tip(m: Dictionary, f: int) -> Vector3:
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	var js: Dictionary = Models._hr_cache["json"]["l"]
	var tp: Array = js["tips"][str(f)]
	var h3: Vector3 = Models._hand_rig("l")["heads"]["f%d_3" % f]
	var g: Transform3D = sk.get_bone_global_pose(sk.find_bone("f%d_3" % f))
	return sk.transform * (g * (Vector3(tp[0], tp[1], tp[2]) - h3))


## The support hand with its palm toward `nw` (gun root space) and its forearm hanging along `el`
## (CAMERA space: so the arm always comes up from below the view, whatever the gun's turn), the
## fingers posed (open 0..1, then the thumb and the fingers curled past that), moved so its `grip`
## lands on `at`: "thumb" (the thumb's tip), "index" (the index finger's), "pinch" (between the
## thumb's and the index finger's tips), "" (the node).
static func _hold(r, m: Dictionary, at: Vector3, nw: Vector3, el: Vector3, open: float, thumb: float, fingers: float, grip: String, palm_cam: bool = false) -> void:
	var lh: Node3D = m.get("lh")
	if lh == null:
		return
	var lf: Array = _local_frame(m)
	var to_root: Basis = Basis.from_euler(r.r).inverse()
	var el_root: Vector3 = to_root * el
	if palm_cam:
		nw = to_root * nw
	var want: Basis = _frame(nw, el_root) * _frame(lf[1], _elbow_local(m)).inverse()
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	var rest_b: Basis = (m["lh_rest"] as Transform3D).basis
	var rot: Vector3 = (rest_b.inverse() * counter * want).get_euler()
	r._hand(m, at, rot)
	if not lh.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	lh.set_meta("open_w", -1.0)
	Models.hand_open(sk, open)
	if absf(thumb) > 0.001:
		Models.digit(sk, 1, thumb, 1.0)
	if absf(fingers) > 0.001:
		for f in [2, 3, 4, 5]:
			# (pinching: the index meets the thumb, the other three tuck into the palm, out of the way)
			Models.digit(sk, f, fingers + (0.9 if grip == "pinch" and f > 2 else 0.0), 1.0)
	if grip != "":
		var a: Vector3 = _tip(m, 2) if grip == "index" else _tip(m, 1)
		if grip == "pinch":
			a = a.lerp(_tip(m, 2), 0.5)
		lh.position = at - lh.transform.basis * a


# ---- sounds

## Fire `ev` (once per `key`) so its hit, `hit_at` s into it, lands at `e_hit` s into the reload.
## `jolt`: through the rig (the view jolts with it) or quietly.
static func _at(r, key: String, ev: String, e: float, e_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	if r._once("snd_" + key, e >= e_hit - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_finest_" + ev, vol, 0.04)


# ---- the timeline

## Where the support hand is posed, as [at, palm toward (root), forearm along (camera), open, thumb,
## fingers, grip].
static func _pose_knob(knob_front: Vector3) -> Array:
	# below and in front of the knob, palm back toward it, the index finger hooked over its crescent
	# from the front: drawn back, it drives the rod in
	return [knob_front + Vector3(0.001, 0.001, -0.002), Vector3(0.2, -0.3, 1.0), ARM_KNOB, 0.0, 0.5, 1.0, "index"]


static func _pose_pinch(rim: Vector3) -> Array:
	# behind and right of the round, palm toward the gun: its rim between the thumb and the index
	return [rim + PINCH_OFF, PALM_GATE, ARM_GATE, 0.3, 0.15, 0.45, "pinch", true]


static func _pose_seat(rim: Vector3) -> Array:
	# the thumb's tip on the rim, pushing it flush
	return [rim + Vector3(0.0, 0.0, 0.002), PALM_GATE, ARM_GATE, 0.35, -0.2, 0.45, "thumb", true]


static func _pose_belt() -> Array:
	return [BELT, Vector3(-0.3, 0.3, 0.6), Vector3(-0.2, -0.95, 0.2), 0.6, 0.0, 0.0, ""]


static func _pose_rest(r, m: Dictionary) -> Array:
	var lf: Array = _local_frame(m)
	var rb: Basis = (m["lh_rest"] as Transform3D).basis
	return [(m["lh_rest"] as Transform3D).origin, rb * lf[1], Basis.from_euler(r.r) * (rb * _elbow_local(m)), 0.0, 0.0, 0.0, ""]


## Blend two hand poses (a "" grip only at the ends: the grip point shifts the node).
static func _mix(r, a: Array, b: Array, w: float) -> Array:
	w = clampf(w, 0.0, 1.0)
	var at: Vector3 = (a[0] as Vector3).lerp(b[0], w)
	var na: Vector3 = _palm_root(r, a)
	var nb: Vector3 = _palm_root(r, b)
	return [at, na.slerp(nb, w), (a[2] as Vector3).normalized().slerp((b[2] as Vector3).normalized(), w),
		lerpf(a[3], b[3], w), lerpf(a[4], b[4], w), lerpf(a[5], b[5], w), a[6] if w < 0.5 else b[6]]


## A pose's palm direction in root space (some poses give it in camera space).
static func _palm_root(r, p: Array) -> Vector3:
	var nw: Vector3 = (p[1] as Vector3).normalized()
	if p.size() > 7 and p[7]:
		nw = (Basis.from_euler(r.r).inverse() * nw).normalized()
	return nw


static func _apply(r, m: Dictionary, p: Array) -> void:
	_hold(r, m, p[0], p[1], p[2], p[3], p[4], p[5], p[6], p.size() > 7 and p[7])


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## The gate's top edge (where a thumb works it) at gate angle `ga` (root space).
static func _gate_top(m: Dictionary, ga: float) -> Vector3:
	var g: Node3D = m["gate"]
	return g.position + Basis(Vector3.BACK, ga) * Vector3(0.0015, 0.0215, 0.004)


## The support hand's working poses (r.hand_pose: a grip point on a spot, the palm's facing in root
## space, the forearm in camera space; fingers [open, thumb .. little, thumb spread]; wrist straight).
static func _p_gate(r, m: Dictionary, at: Vector3) -> Dictionary:
	# the hand over the gate from the left (the gun's top side), palm down and clear of the cylinder,
	# the thumb reaching down: its pad on the gate's top edge
	var p: Dictionary = r.hand_pose(m, "l", _cam_off(r, m, at, HOVER), "palm", r._cam_to_root(m) * PALM_GATE_C, ARM_GATE, [0.2, 0.0, 0.2, 0.3, 0.3, 0.3, 0.0], 1.0)
	return r.hand_with_aim(p, 1, at, 0.6)


static func _p_knob(r, m: Dictionary, knob_front: Vector3) -> Dictionary:
	# below the barrel, palm up and back, the forearm from below; only the index finger's pad hooked
	# over the crescent knob from the front (its middle phalanx below the housing): drawn back, it
	# drives the rod in
	return r.hand_pose(m, "l", knob_front + Vector3(0.004, -0.012, -0.006), "index", PALM_KNOB_R, ARM_AT_KNOB, [0.3, 0.4, 1.35, 1.0, 1.0, 1.0, 0.0], 1.0)


static func _p_pinch(r, m: Dictionary, rim: Vector3) -> Dictionary:
	# over the gate from the left, palm down: the round's case between the thumb and the index, the
	# other three fingers tucked
	return r.hand_pose(m, "l", rim + PINCH_OFF, "pinch", r._cam_to_root(m) * PALM_GATE_C, ARM_GATE, [0.3, 0.15, 0.45, 1.7, 1.7, 1.5, 0.0], 1.0)


static func _p_seat(r, m: Dictionary, rim: Vector3) -> Dictionary:
	# the hand up over the gate, the thumb's pad reaching down behind the rim, pushing it flush; the
	# index lifted off the cylinder
	var at: Vector3 = rim + Vector3(0.013, 0.006, 0.009)
	var p: Dictionary = r.hand_pose(m, "l", _cam_off(r, m, at, HOVER), "palm", r._cam_to_root(m) * PALM_GATE_C, ARM_GATE, [0.25, 0.0, 0.45, 1.2, 1.2, 1.2, 0.0], 1.0)
	return r.hand_with_aim(p, 1, at, 0.75)


## A camera-space offset `off` (m) from root point `at`, in the root's space (the gun as turned now).
static func _cam_off(r, m: Dictionary, at: Vector3, off: Vector3) -> Vector3:
	var root: Node3D = m["root"]
	if root.is_inside_tree() and r.camera != null:
		return at + root.global_basis.inverse() * (r.camera.global_basis.orthonormalized() * off)
	return at + Basis.from_euler(r.r).inverse() * off / 0.72


## The support hand's palm at camera-space offset `off` from the gate, palm and forearm as over the
## gate, fingers loose `open`.
static func _p_way(r, m: Dictionary, gtop: Vector3, off: Vector3, open: float, arm: Vector3 = ARM_GATE) -> Dictionary:
	return r.hand_pose(m, "l", _cam_off(r, m, gtop, off), "palm", r._cam_to_root(m) * PALM_GATE_C, arm, [open, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 1.0)


static func _moved(p: Dictionary, by: Vector3) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + by
	return o


static func clear_parts() -> Array:
	return ["body", "cylinder"]


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var plan: Array = r.reload_ev.get("plan", [])
	var n: int = plan.size()
	if n == 0:
		return [Vector3.ZERO, Vector3.ZERO]
	var c0: float = r.reload_ev["c0"]
	var cs: float = OPEN + PER * n                         # the close starts
	var total: float = r.reload_total
	var props: Array = _props(m)
	var live: Node3D = props[0]
	var case: Node3D = props[1]
	live.visible = false
	case.visible = false
	var ej: Node3D = m["ejector"]
	var gate: Node3D = m["gate"]
	var cyl: Node3D = m["cylinder"]
	var spin: Node3D = m["spin"]
	var rounds: Array = m["rounds"]
	var knob: Vector3 = (m["ejector_base"] as Node3D).position + Vector3(0.0, 0.0, -0.0045)

	# ---- the gun: into the work pose; per chamber, muzzle up to punch, down to load
	var kp: Array = [[0.0, Vector3.ZERO], [0.05, Vector3(0.004, -0.006, 0.0)], [OPEN * 0.8, W_P]]
	# (rolled right side up early, so the gate faces up before the support thumb reaches it)
	var w_r: Vector3 = W_R
	var kr: Array = [[0.0, Vector3.ZERO], [0.04, Vector3(-0.03, 0.0, 0.1)], [0.13, w_r]]
	for i in n:
		var c: float = OPEN + PER * i
		kr.append([c + PER * 0.22, w_r + TIP_UP])
		kr.append([c + PER * 0.42, w_r + TIP_UP * 0.9])
		kr.append([c + PER * 0.62, w_r + TIP_DOWN])
		kr.append([c + PER * 0.88, w_r + TIP_DOWN * 0.8])
		kp.append([c + PER * 0.3, W_P + Vector3(0.0, 0.006, 0.0)])
		kp.append([c + PER * 0.75, W_P + Vector3(0.0, -0.004, 0.006)])
	kr.append([cs + 0.2, w_r * 0.8 + Vector3(0.05, 0.0, 0.0)])
	kr.append([total - 0.02, Vector3.ZERO])
	kp.append([cs + 0.2, W_P * 0.8])
	kp.append([total - 0.02, Vector3.ZERO])
	var dp: Vector3 = r._kf(e, kp)
	var dr: Vector3 = r._kf(e, kr)
	r._pose_r = dr

	# ---- the gate: flipped open by the support thumb, pushed shut by it at the end
	var ga: float = GATE_OPEN * r._kf1(e, [[0.13, 0.0], [0.21, 1.0], [cs, 1.0], [cs + 0.1, 0.0]])
	gate.rotation.z = ga
	_at(r, "gate", "gate", e, 0.19, 0.0, -3.0)
	_at(r, "shut", "shut", e, cs + 0.1, 0.0, -1.0)
	if r._once("shut_kick", e >= cs + 0.1):
		r.rv += Vector3(0.0, 0.1, -0.35)
	if r._once("lock_kick", e >= cs + 0.19):
		r.rv += Vector3(0.05, 0.0, 0.1)

	# ---- the cylinder: rolled to each fired chamber in turn (past it a hair, then back), nudged
	# into its stop notch on closing
	var cylrot: float = c0
	var prev: float = c0
	var cyc := -1
	var u := 0.0
	for i in n:
		var c: float = OPEN + PER * i
		var tgt: float = plan[i][1]
		if e >= c - 0.06:
			var dirn: float = signf(tgt - prev) if absf(tgt - prev) > 0.001 else 0.0
			var over: float = dirn * deg_to_rad(6.0 if i == 0 else 3.5)
			cylrot = r._kf1(e, [[c - 0.06, prev], [c + PER * 0.16, tgt + over], [c + PER * 0.26, tgt]])
			if e >= c - 0.06:
				cyc = i
		prev = tgt
	if cyc >= 0:
		u = (e - (OPEN + PER * cyc)) / PER
	var lock: float = r.reload_ev["lock"]
	if e >= cs + 0.08:
		cylrot = r._kf1(e, [[cs + 0.08, plan[n - 1][1]], [cs + 0.19, lock]])
	cyl.rotation.z = cylrot
	root.set_meta("cyl_turn", cylrot + spin.rotation.z)
	for i in n:
		var c: float = OPEN + PER * i
		_at(r, "turn%d" % i, "turn", e, c - 0.04, 0.0, -12.0, false)

	# ---- the right hand: the index finger off the trigger, along the frame, rolling the cylinder
	# (its forearm kept hanging down toward the body while the gun is turned in and rolled; with a
	# shoulder stock fitted it hangs less, nearer the hold: hung right down, it went through the stock's
	# mount behind the grip as the gun rolled)
	var rh: Node3D = m.get("rh")
	if int(r.upgrades[r.cur]["stock"]) > 0:
		# (a little of the hang, never less than keeps the elbow below the wrist: hung right down as without
		# a stock, the forearm went through the stock's pad as the gun rolled)
		if rh != null:
			rh.transform = m["rh_rest"]
			r._hang(rh, PI, true, 0.35)
	else:
		r._drop_forearm(m, 0.7)
	if rh != null:
		rh.position += _shift(r, "r", e)
	if rh != null and rh.has_meta("hand_skel"):
		var rsk: Skeleton3D = rh.get_meta("hand_skel")
		var out_w: float = r._kf1(e, [[0.1, 0.0], [0.3, 1.0], [cs + 0.14, 1.0], [cs + 0.3, 0.0]])
		var flick := 0.0
		for i in n:
			var c: float = OPEN + PER * i
			flick = maxf(flick, r._kf1(e, [[c - 0.07, 0.0], [c + PER * 0.04, 1.0], [c + PER * 0.2, 0.0]]))
		flick = maxf(flick, r._kf1(e, [[cs + 0.06, 0.0], [cs + 0.12, 0.7], [cs + 0.2, 0.0]]))
		Models.hand_open(rsk, 0.0)
		rh.set_meta("open_w", -1.0)
		if out_w > 0.001:
			Models.digit(rsk, 2, (-0.6 + 0.45 * flick) * out_w, 1.0)
		# (with a shoulder stock the hand rides a few mm off its hold, clear of the stock's pad (the solved
		# shift); the little finger on the grip's front curls in by as much, so it stays on the grip's
		# skin instead of sinking into it)
		if int(r.upgrades[r.cur]["stock"]) > 0 and out_w > 0.001:
			Models.digit(rsk, 5, LITTLE_EASE * out_w, 1.0)

	# ---- the ejector rod, the case it pushes out, the fresh round
	var ejz := 0.0
	if cyc >= 0 and cyc < n:
		ejz = STROKE * r._kf1(u, [[0.2, 0.0], [0.36, 1.0], [0.39, 1.0], [0.45, 0.0]])
	ej.position = Vector3(0.0, 0.0, ejz)
	for i in n:
		var c: float = OPEN + PER * i
		var k: int = plan[i][0]
		var rd: Node3D = rounds[k]
		rd.visible = not (e >= c + PER * 0.25 and e < c + PER * 0.885)
		_at(r, "rod%d" % i, "rod", e, c + PER * 0.3, 0.07, -3.0)
		if r._once("rodkick%d" % i, e >= c + PER * 0.3):
			r.rv += Vector3(-0.12, 0.0, 0.05)
			r.pv += Vector3(0.0, 0.0, 0.02)
		_at(r, "round%d" % i, "round", e, c + PER * 0.885, 0.11, -4.0, false)
		if r._once("commit%d" % i, e >= c + PER * 0.885):
			if r.reserves[r.cur] > 0 and r.mags[r.cur] < int(d["mag"]):
				r.mags[r.cur] += 1
				r.reserves[r.cur] -= 1
			r.rv += Vector3(0.12, 0.0, -0.06)
			r.pv += Vector3(0.0, 0.0, -0.015)
	if cyc >= 0 and cyc < n and u >= 0.25 and u < 0.38:
		_case_at(case, maxf(ejz - ROD_GAP, 0.0))
	if cyc >= 0 and cyc < n and r._once("drop%d" % cyc, u >= 0.38):
		_case_at(case, STROKE - ROD_GAP)
		_drop_case(r, case, root)
	var rim := GATE_CH
	var hold_live := false
	var ins := 0.0
	if cyc >= 0 and cyc < n and u >= 0.56 and u < 0.885:
		hold_live = true
		ins = r._kf1(u, [[0.7, 0.0], [0.8, 0.55], [0.85, 0.94], [0.885, 1.0]])
		rim = _round_rim(ins)

	# ---- the support hand (placed by its palm with the core toolkit; its wrist straightened while
	# it works, the hold's bend back as it returns; r._clear_hand against the body and the cylinder
	# as the backstop)
	var lh: Node3D = m.get("lh")
	if lh != null:
		var gtop: Vector3 = _gate_top(m, ga)
		var p_rest: Dictionary = r.hand_rest(m, "l")
		# (the way round: over the gun's top side, which faces left with the gun rolled, and below it on
		# the left; the belt off screen down left. All in camera space from the gate, so the forearm
		# always stays on the left of the shooting arm, never across it)
		var p_left: Dictionary = _p_way(r, m, gtop, WP_LEFT, 0.4)
		var p_low: Dictionary = _p_way(r, m, gtop, WP_LOW, 0.5, ARM_KNOB)
		var p_gate: Dictionary = _p_gate(r, m, gtop + Vector3(0.006, 0.008, 0.0))
		var p_pre: Dictionary = _p_knob(r, m, knob + Vector3(0.002, -0.02, -0.025))
		var p := p_rest
		if e < OPEN:
			# off the wrap, over the gun's top side, the thumb onto the gate's top edge and out with it,
			# then down round the left and forward under the barrel to the knob
			var p_off: Dictionary = _moved(p_rest, _cam_off(r, m, Vector3.ZERO, WP_OFF))
			p_off["f"] = [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			p_off["w"] = 0.5
			p = r.hand_path(e, [[0.0, p_rest], [0.04, p_off], [0.09, p_left], [0.13, p_gate], [0.21, p_gate], [0.25, p_left], [0.3, p_low], [OPEN, p_pre]])
		elif cyc >= 0 and e < cs:
			var p_knob: Dictionary = _p_knob(r, m, knob + Vector3(0.0, 0.0, ejz))
			var p_belt: Dictionary = r.hand_pose(m, "l", _cam_off(r, m, gtop, WP_BELT), "palm", r._cam_to_root(m) * Vector3(0.3, 0.2, -0.9), Vector3(-0.2, -0.95, 0.2), [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 1.0)
			if u < 0.2:
				if cyc == 0:
					p = r.hand_mix(p_pre, p_knob, _ease(u / 0.2))
				else:
					# (from the last seat back up, over the top side, down the left and under the barrel)
					var p_sd: Dictionary = _p_seat(r, m, GATE_CH)
					var p_up: Dictionary = _moved(p_sd, _cam_off(r, m, Vector3.ZERO, Vector3(-0.01, 0.03, 0.0)))
					p = r.hand_path(u, [[0.0, p_sd], [0.04, p_up], [0.08, p_left], [0.12, p_low], [0.16, p_pre], [0.2, p_knob]])
			elif u < 0.45:
				p = p_knob
			elif u < 0.7:
				# (down to the belt and back up with the round: the belt pouch high on the hip, so the trip is
				# short, and the long legs to and from it get the most of the time)
				var p_pa: Dictionary = _moved(_p_pinch(r, m, rim), _cam_off(r, m, Vector3.ZERO, Vector3(-0.01, 0.03, 0.0)))
				if u < 0.58:
					# (off the knob as the rod comes home: back off it first, then down round the left)
					p = r.hand_path(u, [[0.45, p_knob], [0.485, p_pre], [0.525, p_low], [0.575, p_belt]])
				else:
					p = r.hand_path(u, [[0.58, p_belt], [0.625, p_low], [0.655, p_left], [0.68, p_pa], [0.7, _p_pinch(r, m, rim)]])
			elif u < 0.77:
				p = _p_pinch(r, m, rim)
			elif u < 0.885:
				# (the nose in, the fingers let go and the thumb pushes it home from behind the rim)
				p = r.hand_mix(_p_pinch(r, m, rim), _p_seat(r, m, rim), _ease((u - 0.77) / 0.04))
			else:
				p = _p_seat(r, m, GATE_CH)
		else:
			# shut the gate with the thumb, then back over the gun's top side and down onto the wrap
			var p_shut: Dictionary = _p_gate(r, m, gtop + Vector3(0.006, 0.006, 0.0))
			var s0: float = cs - PER * 0.1
			var p_back: Dictionary = _moved(p_rest, _cam_off(r, m, Vector3.ZERO, Vector3(-0.035, -0.02, 0.02)))
			p_back["f"] = [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			p_back["w"] = 0.5
			p = r.hand_path(e, [[s0, _p_seat(r, m, GATE_CH)], [s0 + 0.03, _moved(_p_seat(r, m, GATE_CH), _cam_off(r, m, Vector3.ZERO, Vector3(-0.01, 0.025, 0.0)))], [cs + 0.02, p_shut], [cs + 0.1, p_shut], [cs + 0.15, _moved(p_shut, _cam_off(r, m, Vector3.ZERO, Vector3(0.0, 0.035, 0.0)))], [cs + 0.18, p_left], [cs + 0.22, _p_way(r, m, gtop, Vector3(-0.09, -0.06, 0.05), 0.5)], [cs + 0.27, p_back], [cs + 0.32, p_rest]])
		var away: float = (p["pos"] as Vector3).distance_to(p_rest["pos"])
		r.hand_apply(m, p, true, ["body", "cylinder"] if away > 0.004 else [])
		if away < 0.0005 and (p["q"] as Quaternion).angle_to(p_rest["q"]) < 0.002 and float(p["w"]) <= 0.0 \
				and float(p["hw"]) <= 0.0 and (p["f"] as Array).all(func(x): return absf(x) < 0.001) \
				and (p.get("aims", []) as Array).all(func(x): return float(x[3]) < 0.001):
			r._hang(lh, PI, true, 0.0)          # (back on the wrap exactly: the rig's least hang, as every hold has)
		lh.position += _shift(r, "l", e)
		# the round rides in the pinch on its way up from the belt
		if hold_live:
			if u < 0.7:
				# (taken from the belt between the pads, settling into the pinch on the way up)
				var pin: Vector3 = lh.transform * _tip(m, 1).lerp(_tip(m, 2), lerpf(0.45, 0.1, smoothstep(0.58, 0.66, u)))
				_place(live, pin - PINCH_OFF, _round_ax(0.0))
			else:
				_place(live, rim, _round_ax(ins))
	elif hold_live:
		_place(live, rim, _round_ax(ins))
	return [dp, dr]


## The fresh round going in nose first (ins 0..1): from behind and right of the gate, its nose into
## the chamber's mouth at an angle, swung into line as it enters, slid home until the rim is flush.
static func _round_ax(ins: float) -> Vector3:
	var a: float = 0.5 * (1.0 - smoothstep(0.04, 0.3, ins))
	return Vector3(-sin(a), 0.0, -cos(a))


static func _round_rim(ins: float) -> Vector3:
	var nose := GATE_CH + Vector3(0.0, 0.0, -0.0652 * ins)
	return nose - _round_ax(ins) * 0.0652


## The fired case driven `back` m out of its chamber by the rod: once its mouth is near the back of
## the chamber it swings out of the gate, rear first.
static func _case_at(case: Node3D, back: float) -> void:
	var sw: float = smoothstep(0.012, 0.039, back)
	_place(case, GATE_CH + Vector3(0.009 * sw, -0.002 * sw, back), Vector3(-0.5 * sw, 0.1 * sw, -1.0))


## The pushed-out case falls free of the gate: a loose body with the hand-animated speed, landing late.
static func _drop_case(r, case: Node3D, root: Node3D) -> void:
	if not case.visible or case.get_child_count() == 0:
		return
	var mi: MeshInstance3D = case.get_child(0)
	var xf := Transform3D(mi.global_basis.orthonormalized(), mi.global_position)
	var out: Vector3 = root.global_basis.orthonormalized() * Vector3(1.0, -0.3, 0.6)
	var vel: Vector3 = r.player.velocity + out * randf_range(0.6, 0.9) + Vector3(0.0, -0.4, 0.0)
	# (in the world it wears the round's own material, not the viewmodel's copy of it)
	var mat: Material = mi.material_override
	for src in r._vm_mats:
		if r._vm_mats[src] == mat:
			mat = src
	var rb = Fx.debris(mi.mesh, mat, xf, Vector3(0.016, 0.016, 0.054), vel,
		Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), 5.0, 0.03)
	if rb != null:
		var w: WeakRef = weakref(rb)
		r.get_tree().create_timer(0.45, false).timeout.connect(func() -> void:
			var o = w.get_ref()
			if o:
				Sfx.play3d("r_finest_case", (o as Node3D).global_position, -10.0, 0.1, 15.0))
	case.visible = false


static func reset(r, m: Dictionary) -> void:
	var root: Node3D = m["root"]
	# (the hands are back on their holds: the least forearm hang every hold has, from this frame on)
	for hn in ["lh", "rh"]:
		var h = m.get(hn)
		if h is Node3D and (h as Node3D).has_meta("hand_skel") and (h as Node3D).is_inside_tree():
			r._hang(h, PI, true, 0.0)
	root.set_meta("cyl_turn", 0.0)
	var cyl = m.get("cylinder")
	var spin = m.get("spin")
	if cyl is Node3D and spin is Node3D:
		(cyl as Node3D).rotation.z = -(spin as Node3D).rotation.z
	var gate = m.get("gate")
	if gate is Node3D:
		(gate as Node3D).rotation = Vector3.ZERO
	if root.has_meta("fin_props"):
		for pr in root.get_meta("fin_props"):
			(pr as Node3D).visible = false


# ---- round 2 (handclip): the solved clearance shifts

## The solved clearance shift (m, gun root space) of hand `side` at `e` s into this reload: what the
## hand still lacked of clearing the gun's parts and the other hand, measured frame by frame with
## the hand-clip probe's own geometry and smoothed (r0tools/solve.py, mktab.py), a few mm at most.
## Keyed by the reload's phase, so it fits however many chambers there are: the open (e), the first
## chamber's cycle (1 + u), every later one (2 + u), the close (3 + s since it began).
static func _shift(r, side: String, e: float) -> Vector3:
	var n: int = int(r.reload_ev.get("n", 0))
	if n <= 0:
		return Vector3.ZERO
	var cs: float = OPEN + PER * n
	var k: float
	if e < OPEN:
		k = e
	elif e < cs:
		var i: int = int(floor((e - OPEN) / PER))
		k = (1.0 if i == 0 else 2.0) + (e - OPEN - i * PER) / PER
	else:
		k = 3.0 + (e - cs)
	var u: Dictionary = r.upgrades[r.cur]
	var fitted: bool = int(u["grip"]) > 0 or int(u["stock"]) > 0
	return RV.shift_at(SH_E_1 if fitted else SH_E_0, side, k)


# ---- solved shifts BEGIN (r0tools/mktab.py: generated, do not edit by hand)
const SH_E_0 := [
	0.0000, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0166, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0333, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0500, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0666, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0833, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1000, 0.7, -0.4, 0.2, 0.2, 0.0, 0.0,
	0.1166, 0.7, -0.4, 0.2, 0.6, 0.1, 0.0,
	0.1333, 0.7, -0.4, 0.2, 1.3, 0.3, 0.0,
	0.1500, 0.7, -0.4, 0.2, 0.6, 0.1, 0.0,
	0.1666, 0.7, -0.4, 0.2, 0.2, 0.1, -0.0,
	0.1833, 0.7, -0.4, 0.2, 0.2, 0.1, -0.1,
	0.2000, 0.7, -0.4, 0.2, 0.3, 0.2, -0.1,
	0.2166, 0.7, -0.4, 0.2, 0.1, 0.1, -0.1,
	0.2333, 0.7, -0.4, 0.2, 0.1, 0.1, -0.0,
	0.2500, 0.7, -0.4, 0.2, 0.0, 0.3, -0.0,
	0.2666, 0.7, -0.4, 0.2, 0.0, 0.7, -0.0,
	0.2833, 0.7, -0.4, 0.2, 0.0, 0.3, -0.0,
	0.3000, 0.7, -0.4, 0.2, -0.1, 0.0, -0.0,
	0.3166, 0.7, -0.4, 0.2, -0.3, -0.2, -0.0,
	0.3333, 0.7, -0.4, 0.2, -0.8, -0.8, 0.0,
	0.3500, 0.7, -0.4, 0.2, -1.8, -1.9, 0.0,
	1.0102, 0.7, -0.4, 0.2, -0.8, -0.9, 0.0,
	1.0359, 0.7, -0.4, 0.2, -0.5, -0.7, 0.1,
	1.0616, 0.7, -0.4, 0.2, -0.8, -1.2, 0.2,
	1.0871, 0.7, -0.4, 0.2, -1.7, -2.5, 0.4,
	1.1128, 0.7, -0.4, 0.2, -2.9, -4.3, 0.7,
	1.1385, 0.7, -0.4, 0.2, -2.9, -4.3, 0.7,
	1.1641, 0.7, -0.4, 0.2, -2.9, -4.3, 0.7,
	1.1897, 0.7, -0.4, 0.2, -2.9, -4.3, 0.7,
	1.2154, 0.7, -0.4, 0.2, -2.9, -4.3, 0.7,
	1.2410, 0.7, -0.4, 0.2, -3.0, -4.3, 0.7,
	1.2667, 0.7, -0.4, 0.2, -3.1, -4.3, 0.5,
	1.2924, 0.7, -0.4, 0.2, -3.4, -4.4, 0.1,
	1.3179, 0.7, -0.4, 0.2, -3.9, -4.5, -0.5,
	1.3436, 0.7, -0.4, 0.2, -4.5, -4.8, -1.1,
	1.3693, 0.7, -0.4, 0.2, -4.7, -4.7, -1.4,
	1.3948, 0.7, -0.4, 0.2, -4.9, -4.7, -1.6,
	1.4205, 0.7, -0.4, 0.2, -4.9, -4.6, -1.7,
	1.4462, 0.7, -0.4, 0.2, -4.9, -4.6, -1.8,
	1.4717, 0.7, -0.4, 0.2, -4.9, -4.6, -1.8,
	1.4974, 0.7, -0.4, 0.2, -2.4, -2.3, -0.7,
	1.5231, 0.7, -0.4, 0.2, -1.2, -1.7, 0.4,
	1.5487, 0.7, -0.4, 0.2, -2.1, -4.0, 2.8,
	1.5744, 0.7, -0.4, 0.2, -5.2, -10.5, 7.9,
	1.6001, 0.7, -0.4, 0.2, -5.2, -10.5, 7.9,
	1.6256, 0.8, -0.4, 0.2, -1.9, -3.8, 2.9,
	1.6513, 0.8, -0.6, 0.1, -0.5, -0.9, 0.7,
	1.6770, 0.9, -0.9, 0.1, -0.1, -0.2, 0.2,
	1.7025, 0.8, -1.2, 0.1, 0.0, -0.0, 0.3,
	1.7282, 0.7, -1.6, 0.1, 0.1, 0.1, 1.1,
	1.7539, 0.6, -2.4, 0.0, -0.0, 0.4, 2.9,
	1.7794, 0.7, -1.8, -0.0, -0.3, 0.7, 6.6,
	1.8051, 0.7, -1.5, -0.0, -0.1, 0.3, 2.9,
	1.8308, 0.7, -1.4, 0.0, -0.1, 0.1, 1.0,
	1.8564, 0.7, -1.4, 0.0, -0.0, 0.0, 0.2,
	1.8821, 0.7, -1.4, 0.0, -0.0, 0.0, 0.0,
	1.9077, 0.7, -1.4, 0.0, 0.0, 0.0, 0.0,
	1.9333, 0.7, -1.4, 0.0, 0.0, 0.0, 0.0,
	1.9590, 0.7, -1.6, 0.1, 0.0, 0.2, 0.0,
	1.9847, 0.8, -1.9, 0.1, 0.1, 0.5, 0.0,
	2.0102, 0.8, -2.1, 0.1, 0.2, 1.0, 0.0,
	2.0102, 0.7, -2.2, 0.0, 0.2, 1.0, 0.0,
	2.0102, 0.7, -2.2, 0.0, 0.2, 1.0, 0.0,
	2.0102, 0.7, -2.2, 0.0, 0.2, 1.0, 0.0,
	2.0359, 0.7, -2.2, 0.0, 0.1, 0.5, 0.0,
	2.0359, 0.7, -2.2, 0.0, 0.0, 0.1, 0.0,
	2.0359, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.0359, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.0616, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.0616, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.0616, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.0616, 0.7, -2.2, 0.0, -0.0, -0.0, -0.0,
	2.0871, 0.7, -2.2, 0.0, -0.0, -0.0, -0.0,
	2.0871, 0.7, -2.2, 0.0, -0.0, -0.0, -0.0,
	2.0871, 0.7, -2.2, 0.0, -0.1, -0.0, -0.1,
	2.0871, 0.7, -2.2, 0.0, -0.3, -0.0, -0.2,
	2.1128, 0.7, -2.2, 0.0, -0.7, -0.1, -0.5,
	2.1128, 0.7, -2.2, 0.0, -0.7, -0.1, -0.5,
	2.1128, 0.7, -2.2, 0.0, -0.8, -0.1, -0.5,
	2.1128, 0.7, -2.2, 0.0, -1.0, -0.1, -0.6,
	2.1385, 0.7, -2.2, 0.0, -1.7, -0.3, -1.1,
	2.1385, 0.7, -2.2, 0.0, -1.7, -0.3, -1.1,
	2.1385, 0.7, -2.2, 0.0, -1.7, -0.3, -1.1,
	2.1385, 0.7, -2.2, 0.0, -1.7, -0.3, -1.1,
	2.1641, 0.7, -2.2, 0.0, -0.5, -0.2, -0.3,
	2.1641, 0.7, -2.2, 0.0, -0.1, -0.2, -0.0,
	2.1641, 0.7, -2.2, 0.0, -0.1, -0.3, 0.0,
	2.1641, 0.7, -2.2, 0.0, -0.3, -0.9, 0.0,
	2.1897, 0.7, -2.2, 0.0, -0.7, -2.0, 0.1,
	2.1897, 0.7, -2.2, 0.0, -0.8, -2.1, 0.1,
	2.1897, 0.7, -2.2, 0.0, -0.9, -2.7, 0.1,
	2.1897, 0.7, -2.2, 0.0, -1.0, -2.9, 0.2,
	2.2154, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2154, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2154, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2154, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2410, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2410, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2410, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2410, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2667, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2667, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2667, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2667, 0.7, -2.2, 0.0, -1.3, -3.7, 0.2,
	2.2924, 0.7, -2.2, 0.0, -1.4, -3.7, 0.1,
	2.2924, 0.7, -2.2, 0.0, -1.6, -3.8, -0.1,
	2.2924, 0.7, -2.2, 0.0, -2.0, -4.0, -0.5,
	2.2924, 0.7, -2.2, 0.0, -2.3, -4.0, -0.9,
	2.3179, 0.7, -2.2, 0.0, -2.9, -4.4, -1.6,
	2.3179, 0.7, -2.2, 0.0, -3.1, -4.0, -2.0,
	2.3179, 0.7, -2.2, 0.0, -3.2, -3.9, -2.1,
	2.3179, 0.7, -2.2, 0.0, -3.2, -3.9, -2.1,
	2.3436, 0.7, -2.2, 0.0, -3.2, -3.9, -2.1,
	2.3436, 0.7, -2.2, 0.0, -3.2, -3.9, -2.1,
	2.3436, 0.7, -2.2, 0.0, -3.2, -3.9, -2.1,
	2.3436, 0.7, -2.2, 0.0, -3.2, -3.9, -2.2,
	2.3693, 0.7, -2.2, 0.0, -3.3, -4.0, -2.3,
	2.3693, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3693, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3693, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3948, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3948, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3948, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.3948, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4205, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4205, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4205, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4205, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4462, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4462, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4462, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4462, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4717, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4717, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4717, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4717, 0.7, -2.2, 0.0, -3.3, -3.9, -2.3,
	2.4974, 0.7, -2.2, 0.0, -0.8, -1.0, -0.6,
	2.4974, 0.7, -2.2, 0.0, -0.1, -0.1, -0.1,
	2.4974, 0.7, -2.2, 0.0, -0.0, -0.0, -0.0,
	2.4974, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.5231, 0.7, -2.2, 0.0, -0.0, -0.0, 0.0,
	2.5231, 0.7, -2.2, 0.0, -0.0, -0.0, 0.0,
	2.5231, 0.7, -2.2, 0.0, -0.0, -0.0, 0.0,
	2.5231, 0.7, -2.2, 0.0, -0.1, -0.1, 0.1,
	2.5487, 0.7, -2.2, 0.0, -0.2, -0.3, 0.3,
	2.5487, 0.7, -2.2, 0.0, -0.2, -0.4, 0.3,
	2.5487, 0.7, -2.2, 0.0, -0.5, -0.9, 0.8,
	2.5487, 0.7, -2.2, 0.0, -1.9, -3.2, 2.9,
	2.5744, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.5744, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.5744, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.5744, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.6001, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.6001, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.6001, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.6001, 0.7, -2.2, 0.0, -5.2, -8.8, 7.8,
	2.6256, 0.7, -2.2, 0.0, -1.8, -3.1, 2.8,
	2.6256, 0.7, -2.2, 0.0, -0.3, -0.7, 0.5,
	2.6256, 0.7, -2.2, 0.0, 0.1, -0.1, -0.0,
	2.6256, 0.7, -2.2, 0.0, 0.4, -0.3, -0.2,
	2.6513, 0.7, -2.2, 0.0, 1.2, -0.8, -0.6,
	2.6513, 0.7, -2.2, 0.0, 1.2, -0.8, -0.6,
	2.6513, 0.7, -2.2, 0.0, 1.2, -0.8, -0.6,
	2.6513, 0.7, -2.2, 0.0, 1.2, -0.8, -0.6,
	2.6770, 0.7, -2.2, 0.0, 0.3, -0.2, -0.2,
	2.6770, 0.7, -2.2, 0.0, 0.0, -0.0, -0.0,
	2.6770, 0.7, -2.2, 0.0, 0.0, -0.0, -0.0,
	2.6770, 0.7, -2.2, 0.0, 0.0, -0.0, 0.0,
	2.7025, 0.7, -2.2, 0.0, 0.0, -0.0, 0.0,
	2.7025, 0.7, -2.2, 0.0, 0.0, -0.0, 0.1,
	2.7025, 0.7, -2.2, 0.0, 0.0, -0.0, 0.1,
	2.7025, 0.7, -2.2, 0.0, 0.0, -0.0, 0.1,
	2.7282, 0.7, -2.2, 0.0, 0.0, -0.1, 0.2,
	2.7282, 0.7, -2.2, 0.0, 0.1, -0.0, 0.2,
	2.7282, 0.7, -2.2, 0.0, 0.1, -0.0, 0.3,
	2.7282, 0.7, -2.2, 0.0, 0.2, 0.1, 0.6,
	2.7539, 0.7, -2.2, 0.0, 0.4, 0.3, 1.3,
	2.7539, 0.7, -2.2, 0.0, 0.4, 0.3, 1.3,
	2.7539, 0.7, -2.2, 0.0, 0.4, 0.3, 1.8,
	2.7539, 0.7, -2.2, 0.0, 0.4, 0.3, 3.6,
	2.7794, 0.7, -2.2, 0.0, 0.5, 0.3, 6.9,
	2.7794, 0.7, -2.2, 0.0, 0.4, 0.3, 6.9,
	2.7794, 0.7, -2.2, 0.0, 0.4, 0.3, 6.9,
	2.7794, 0.7, -2.2, 0.0, 0.4, 0.3, 6.9,
	2.8051, 0.7, -2.2, 0.0, 0.2, 0.1, 3.0,
	2.8051, 0.7, -2.2, 0.0, 0.1, 0.0, 0.8,
	2.8051, 0.7, -2.2, 0.0, 0.0, 0.0, 0.1,
	2.8051, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8308, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8308, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8308, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8308, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8564, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8564, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8564, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8564, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8821, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8821, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8821, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.8821, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9077, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9077, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9077, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9077, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9333, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9333, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9333, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9333, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9590, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9590, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9590, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9590, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9847, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9847, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9847, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	2.9847, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0066, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0233, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0400, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0566, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0733, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.0900, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1066, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1233, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1400, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1566, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1733, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.1900, 0.7, -2.2, 0.0, 0.0, 0.0, 0.0,
	3.2066, 0.7, -2.2, 0.0, 0.0, -0.0, 0.0,
	3.2233, 0.7, -2.2, 0.0, 0.0, -0.0, 0.0,
	3.2400, 0.9, -2.2, 0.0, -0.0, -0.0, 0.0,
	3.2566, 1.2, -2.1, 0.0, -0.0, -0.1, -0.0,
	3.2733, 1.0, -1.1, 0.1, -0.0, -0.2, -0.0,
	3.2900, 0.9, -0.6, 0.2, -0.0, -0.7, -0.0,
	3.3066, 0.8, -0.4, 0.2, -0.0, -1.5, -0.0,
	3.3233, 0.9, -0.5, 0.2, -0.0, -0.7, -0.0,
	3.3400, 1.2, -0.7, 0.3, -0.0, -0.2, -0.0,
	3.3566, 2.2, -1.2, 0.7, -0.0, -0.1, -0.0]
const SH_E_1 := [
	0.0000, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0166, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0333, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0500, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0666, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.0833, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1000, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1166, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1333, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1500, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1666, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.1833, 0.7, -0.4, 0.2, 0.0, 0.0, 0.0,
	0.2000, 0.7, -0.4, 0.2, 0.1, 0.0, 0.1,
	0.2166, 0.7, -0.4, 0.2, 0.3, 0.0, 0.2,
	0.2333, 0.7, -0.4, 0.2, 0.6, -0.0, 0.4,
	0.2500, 0.7, -0.4, 0.2, 1.2, -0.0, 0.8,
	0.2666, 0.7, -0.4, 0.2, 2.0, -0.0, 1.3,
	0.2833, 0.7, -0.4, 0.2, 1.1, -0.0, 0.8,
	0.3000, 0.7, -0.4, 0.2, 0.6, -0.1, 0.4,
	0.3166, 0.7, -0.4, 0.2, 0.1, -0.2, 0.2,
	0.3333, 0.7, -0.4, 0.2, -0.2, -0.3, 0.1,
	0.3500, 0.7, -0.4, 0.2, -0.5, -0.6, 0.0,
	1.0102, 0.7, -0.4, 0.2, -0.3, -0.3, 0.0,
	1.0359, 0.7, -0.4, 0.2, -0.2, -0.2, 0.0,
	1.0616, 0.7, -0.4, 0.2, -0.1, -0.1, 0.1,
	1.0871, 0.7, -0.4, 0.2, -0.1, -0.2, 0.2,
	1.1128, 0.7, -0.4, 0.2, -0.1, -0.4, 0.4,
	1.1385, 0.7, -0.4, 0.2, -0.2, -0.7, 0.8,
	1.1641, 0.7, -0.4, 0.2, -0.3, -1.2, 1.4,
	1.1897, 0.7, -0.4, 0.2, -0.5, -1.8, 1.9,
	1.2154, 0.7, -0.4, 0.2, -0.7, -2.4, 2.4,
	1.2410, 0.7, -0.4, 0.2, -0.9, -2.7, 2.1,
	1.2667, 0.7, -0.4, 0.2, -1.4, -2.8, 1.3,
	1.2924, 0.7, -0.4, 0.2, -2.1, -3.0, 0.0,
	1.3179, 0.7, -0.4, 0.2, -2.9, -3.2, -1.4,
	1.3436, 0.7, -0.4, 0.2, -2.9, -3.0, -2.3,
	1.3693, 0.7, -0.4, 0.2, -3.0, -3.1, -3.0,
	1.3948, 0.7, -0.4, 0.2, -3.4, -3.4, -3.5,
	1.4205, 0.7, -0.4, 0.2, -4.1, -4.0, -4.1,
	1.4462, 0.7, -0.4, 0.2, -4.2, -4.0, -3.9,
	1.4717, 0.7, -0.4, 0.2, -4.7, -3.9, -3.5,
	1.4974, 0.7, -0.4, 0.2, -4.2, -2.4, -1.0,
	1.5231, 0.7, -0.4, 0.2, -5.6, -1.3, 2.4,
	1.5487, 0.7, -0.4, 0.2, -9.3, -0.5, 6.9,
	1.5744, 0.7, -0.4, 0.2, -15.4, 0.0, 13.0,
	1.6001, 0.7, -0.4, 0.2, -15.2, 0.2, 13.2,
	1.6256, 0.8, -0.5, 0.2, -8.6, 0.2, 7.6,
	1.6513, 0.9, -0.6, 0.1, -4.1, 0.1, 3.8,
	1.6770, 1.1, -0.9, 0.0, -1.4, 0.1, 1.8,
	1.7025, 1.5, -1.3, -0.2, 0.1, 0.1, 1.2,
	1.7282, 2.3, -1.6, -0.4, 0.7, 0.4, 2.0,
	1.7539, 0.8, -0.6, -0.0, 0.2, 1.2, 3.0,
	1.7794, 0.3, 0.3, 0.1, -0.8, 2.2, 4.9,
	1.8051, 0.2, 1.0, 0.2, -0.5, 1.3, 2.8,
	1.8308, 0.3, 0.7, 0.1, -0.2, 0.7, 1.5,
	1.8564, 0.3, 0.6, 0.1, -0.1, 0.3, 0.7,
	1.8821, 0.4, 0.5, -0.0, -0.0, 0.1, 0.3,
	1.9077, 0.6, 0.5, -0.2, -0.0, 0.1, 0.1,
	1.9333, 1.0, 0.4, -0.7, 0.0, 0.0, 0.0,
	1.9590, 1.6, 0.4, -1.3, 0.0, 0.1, 0.0,
	1.9847, 2.3, 1.1, -2.1, 0.0, 0.1, 0.0,
	2.0102, 2.0, 2.7, -2.0, 0.0, 0.2, 0.0,
	2.0102, 1.7, 3.0, -1.7, 0.0, 0.2, 0.0,
	2.0102, 1.6, 3.0, -1.7, 0.0, 0.2, 0.0,
	2.0102, 1.6, 3.0, -1.7, 0.0, 0.2, 0.0,
	2.0359, 1.6, 3.0, -1.7, 0.0, 0.1, 0.0,
	2.0359, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0359, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0359, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0616, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0616, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0616, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0616, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0871, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0871, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0871, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.0871, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.1128, 1.6, 3.0, -1.7, 0.0, 0.0, 0.0,
	2.1128, 1.6, 3.0, -1.7, -0.0, -0.0, 0.0,
	2.1128, 1.6, 3.0, -1.7, -0.0, -0.0, 0.0,
	2.1128, 1.6, 3.0, -1.7, -0.0, -0.0, 0.0,
	2.1385, 1.6, 3.0, -1.7, -0.0, -0.0, 0.0,
	2.1385, 1.6, 3.0, -1.7, -0.0, -0.1, 0.1,
	2.1385, 1.6, 3.0, -1.7, -0.0, -0.1, 0.1,
	2.1385, 1.6, 3.0, -1.7, -0.0, -0.1, 0.1,
	2.1641, 1.6, 3.0, -1.7, -0.1, -0.2, 0.3,
	2.1641, 1.6, 3.0, -1.7, -0.1, -0.2, 0.3,
	2.1641, 1.6, 3.0, -1.7, -0.1, -0.3, 0.4,
	2.1641, 1.6, 3.0, -1.7, -0.2, -0.6, 0.9,
	2.1897, 1.6, 3.0, -1.7, -0.5, -1.2, 2.0,
	2.1897, 1.6, 3.0, -1.7, -0.6, -1.4, 2.3,
	2.1897, 1.6, 3.0, -1.7, -0.8, -2.1, 3.3,
	2.1897, 1.6, 3.0, -1.7, -0.8, -2.2, 3.5,
	2.2154, 1.6, 3.0, -1.7, -1.0, -2.6, 4.1,
	2.2154, 1.6, 3.0, -1.7, -1.0, -2.6, 4.1,
	2.2154, 1.6, 3.0, -1.7, -1.0, -2.6, 4.1,
	2.2154, 1.6, 3.0, -1.7, -1.0, -2.6, 4.1,
	2.2410, 1.6, 3.0, -1.7, -1.0, -2.7, 4.1,
	2.2410, 1.6, 3.0, -1.7, -0.9, -2.7, 4.1,
	2.2410, 1.6, 3.0, -1.7, -0.9, -2.8, 4.0,
	2.2410, 1.6, 3.0, -1.7, -1.0, -2.8, 4.0,
	2.2667, 1.6, 3.0, -1.7, -1.0, -2.9, 4.0,
	2.2667, 1.6, 3.0, -1.7, -1.0, -3.0, 3.9,
	2.2667, 1.6, 3.0, -1.7, -1.1, -3.0, 3.9,
	2.2667, 1.6, 3.0, -1.7, -1.2, -3.2, 3.7,
	2.2924, 1.6, 3.0, -1.7, -1.5, -3.5, 3.4,
	2.2924, 1.6, 3.0, -1.7, -1.8, -3.7, 3.1,
	2.2924, 1.6, 3.0, -1.7, -2.1, -4.1, 2.8,
	2.2924, 1.6, 3.0, -1.7, -2.5, -4.3, 2.4,
	2.3179, 1.6, 3.0, -1.7, -3.4, -4.8, 1.5,
	2.3179, 1.6, 3.0, -1.7, -4.8, -5.9, 0.5,
	2.3179, 1.6, 3.0, -1.7, -5.0, -5.8, 0.1,
	2.3179, 1.6, 3.0, -1.7, -5.2, -5.9, -0.1,
	2.3436, 1.6, 3.0, -1.7, -5.8, -6.1, -0.7,
	2.3436, 1.6, 3.0, -1.7, -6.0, -6.0, -1.3,
	2.3436, 1.6, 3.0, -1.7, -6.1, -5.8, -1.6,
	2.3436, 1.6, 3.0, -1.7, -6.1, -5.8, -1.7,
	2.3693, 1.6, 3.0, -1.7, -1.8, -1.6, -0.8,
	2.3693, 1.6, 3.0, -1.7, -0.5, -0.4, -0.5,
	2.3693, 1.6, 3.0, -1.7, -0.5, -0.4, -0.7,
	2.3693, 1.6, 3.0, -1.7, -0.8, -1.0, -1.2,
	2.3948, 1.6, 3.0, -1.7, -1.4, -2.1, -2.2,
	2.3948, 1.6, 3.0, -1.7, -1.4, -2.1, -2.2,
	2.3948, 1.6, 3.0, -1.7, -1.4, -2.1, -2.2,
	2.3948, 1.6, 3.0, -1.7, -1.4, -2.2, -2.3,
	2.4205, 1.6, 3.0, -1.7, -1.4, -2.5, -2.6,
	2.4205, 1.6, 3.0, -1.7, -1.4, -2.9, -3.0,
	2.4205, 1.6, 3.0, -1.7, -1.4, -2.9, -3.0,
	2.4205, 1.6, 3.0, -1.7, -1.3, -2.9, -3.0,
	2.4462, 1.6, 3.0, -1.7, -1.2, -3.1, -3.1,
	2.4462, 1.6, 3.0, -1.7, -1.1, -3.4, -3.1,
	2.4462, 1.6, 3.0, -1.7, -1.1, -3.4, -3.1,
	2.4462, 1.6, 3.0, -1.7, -1.3, -3.2, -3.3,
	2.4717, 1.6, 3.0, -1.7, -1.3, -2.3, -2.9,
	2.4717, 1.6, 3.0, -1.7, -1.3, -2.0, -2.8,
	2.4717, 1.6, 3.0, -1.7, -1.4, -1.9, -2.7,
	2.4717, 1.6, 3.0, -1.7, -1.4, -1.9, -2.7,
	2.4974, 1.6, 3.0, -1.7, -0.5, -0.5, -0.5,
	2.4974, 1.6, 3.0, -1.7, -0.1, -0.0, -0.0,
	2.4974, 1.6, 3.0, -1.7, -0.1, -0.0, 0.1,
	2.4974, 1.6, 3.0, -1.7, -0.1, 0.0, 0.1,
	2.5231, 1.6, 3.0, -1.7, -0.3, 0.0, 0.3,
	2.5231, 1.6, 3.0, -1.7, -0.3, 0.0, 0.3,
	2.5231, 1.6, 3.0, -1.7, -0.6, 0.0, 0.6,
	2.5231, 1.6, 3.0, -1.7, -1.7, 0.1, 1.6,
	2.5487, 1.6, 3.0, -1.7, -4.2, 0.3, 3.9,
	2.5487, 1.6, 3.0, -1.7, -4.2, 0.3, 3.9,
	2.5487, 1.6, 3.0, -1.7, -5.2, 0.4, 4.8,
	2.5487, 1.6, 3.0, -1.7, -8.3, 0.6, 7.8,
	2.5744, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.5744, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.5744, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.5744, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.6001, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.6001, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.6001, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.6001, 1.6, 3.0, -1.7, -13.9, 1.0, 13.0,
	2.6256, 1.6, 3.0, -1.7, -6.9, 0.5, 6.4,
	2.6256, 1.6, 3.0, -1.7, -2.1, 0.2, 1.9,
	2.6256, 1.6, 3.0, -1.7, -0.4, 0.0, 0.4,
	2.6256, 1.7, 3.0, -1.8, -0.1, 0.0, 0.1,
	2.6513, 1.8, 2.9, -1.9, -0.0, 0.0, 0.0,
	2.6513, 1.8, 2.8, -1.9, -0.0, -0.0, 0.0,
	2.6513, 1.9, 2.7, -1.9, 0.0, -0.0, 0.0,
	2.6513, 2.3, 2.4, -1.9, 0.0, -0.0, 0.0,
	2.6770, 2.8, 2.0, -2.0, 0.0, -0.1, 0.0,
	2.6770, 3.0, 1.8, -1.9, 0.0, -0.1, 0.0,
	2.6770, 3.0, 1.8, -1.9, 0.0, -0.1, 0.0,
	2.6770, 3.1, 1.6, -1.9, 0.1, -0.1, -0.0,
	2.7025, 2.1, 0.4, -1.1, 0.2, -0.1, -0.1,
	2.7025, 1.6, -0.7, -0.5, 0.5, -0.1, -0.5,
	2.7025, 1.4, -1.0, -0.3, 0.5, -0.1, -0.5,
	2.7025, 1.4, -1.0, -0.3, 0.9, -0.1, -0.5,
	2.7282, 1.4, -0.5, -0.4, 2.0, -0.2, -0.5,
	2.7282, 1.4, 0.2, -0.5, 2.3, 0.1, -0.4,
	2.7282, 1.2, 0.6, -0.5, 2.3, 0.3, -0.3,
	2.7282, 0.9, 1.2, -0.5, 2.3, 1.0, -0.1,
	2.7539, 0.6, 2.1, -0.5, 0.9, 1.6, 0.1,
	2.7539, 0.5, 2.1, -0.4, 0.4, 1.8, 0.1,
	2.7539, 0.6, 2.1, -0.5, 0.1, 1.8, 0.5,
	2.7539, 1.0, 1.7, -0.8, -0.6, 1.7, 2.0,
	2.7794, 1.3, 0.7, -1.0, -1.7, 2.0, 4.6,
	2.7794, 1.4, 0.3, -1.1, -1.8, 1.7, 4.7,
	2.7794, 1.4, 0.5, -1.2, -1.8, 1.7, 4.7,
	2.7794, 1.7, 1.2, -1.5, -1.8, 1.8, 4.7,
	2.8051, 2.4, 2.7, -2.3, -0.8, 1.0, 2.4,
	2.8051, 1.5, 2.8, -1.8, -0.2, 0.3, 0.8,
	2.8051, 1.2, 3.0, -1.6, -0.1, 0.1, 0.2,
	2.8051, 0.9, 3.2, -1.3, -0.0, 0.0, 0.1,
	2.8308, 0.6, 3.4, -1.0, -0.0, 0.0, 0.0,
	2.8308, 0.4, 3.4, -0.7, -0.0, 0.0, 0.0,
	2.8308, 0.2, 3.4, -0.6, -0.0, 0.0, 0.0,
	2.8308, 0.2, 3.4, -0.6, 0.0, 0.0, 0.0,
	2.8564, 0.4, 3.6, -0.7, 0.0, 0.0, 0.0,
	2.8564, 0.5, 3.6, -0.9, 0.0, 0.0, 0.0,
	2.8564, 0.5, 3.6, -0.9, 0.0, 0.0, 0.0,
	2.8564, 0.6, 3.6, -0.9, 0.0, 0.0, 0.0,
	2.8821, 0.6, 3.6, -1.0, 0.0, 0.0, 0.0,
	2.8821, 0.6, 3.6, -1.0, 0.0, 0.0, 0.0,
	2.8821, 0.7, 3.7, -1.1, 0.0, 0.0, 0.0,
	2.8821, 0.7, 3.7, -1.1, 0.0, 0.0, 0.0,
	2.9077, 0.6, 2.6, -1.0, 0.0, 0.0, 0.0,
	2.9077, 0.6, 2.3, -0.9, 0.0, 0.0, 0.0,
	2.9077, 0.6, 2.3, -0.9, 0.0, 0.0, 0.0,
	2.9077, 0.5, 2.3, -0.9, 0.0, 0.0, 0.0,
	2.9333, 0.3, 2.0, -0.8, 0.0, 0.0, 0.0,
	2.9333, 0.3, 1.9, -0.8, 0.0, 0.0, 0.0,
	2.9333, 0.5, 1.9, -1.0, 0.0, 0.0, 0.0,
	2.9333, 1.4, 1.7, -1.6, 0.0, 0.0, 0.0,
	2.9590, 2.7, 1.6, -2.8, 0.0, 0.0, 0.0,
	2.9590, 2.8, 1.3, -2.8, 0.0, 0.0, 0.0,
	2.9590, 2.7, 1.4, -2.8, 0.0, 0.0, 0.0,
	2.9590, 2.6, 2.0, -2.7, 0.0, 0.0, 0.0,
	2.9847, 1.3, 3.1, -1.5, 0.0, 0.0, 0.0,
	2.9847, 0.8, 3.4, -1.1, 0.0, 0.0, 0.0,
	2.9847, 0.8, 3.4, -1.1, 0.0, 0.0, 0.0,
	2.9847, 0.9, 3.3, -1.2, 0.0, 0.0, 0.0,
	3.0066, 1.0, 3.2, -1.4, 0.0, 0.0, 0.0,
	3.0233, 1.0, 2.6, -1.2, 0.0, 0.0, 0.0,
	3.0400, 1.0, 2.4, -1.1, 0.0, 0.0, 0.0,
	3.0566, 1.0, 2.4, -1.0, 0.0, 0.0, 0.0,
	3.0733, 1.0, 2.4, -1.0, 0.0, 0.0, 0.0,
	3.0900, 1.0, 2.4, -1.0, 0.0, 0.0, 0.0,
	3.1066, 1.0, 2.4, -1.0, 0.0, 0.0, 0.0,
	3.1233, 1.0, 2.4, -1.0, -0.0, 0.0, 0.0,
	3.1400, 1.0, 2.4, -1.0, -0.0, 0.0, 0.0,
	3.1566, 1.0, 2.4, -1.0, -0.0, -0.0, 0.0,
	3.1733, 1.0, 2.4, -1.0, -0.0, -0.0, 0.0,
	3.1900, 1.0, 2.4, -1.0, -0.0, -0.0, 0.0,
	3.2066, 1.0, 2.4, -1.0, -0.1, -0.0, 0.0,
	3.2233, 1.1, 2.3, -1.1, -0.2, -0.1, 0.0,
	3.2400, 1.2, 2.2, -1.1, -0.4, -0.2, 0.1,
	3.2566, 1.4, 2.0, -1.0, -0.7, -0.4, 0.1,
	3.2733, 1.0, 0.5, -0.2, -0.4, -0.6, 0.1,
	3.2900, 0.9, -0.1, 0.1, -0.3, -1.0, 0.1,
	3.3066, 1.0, -0.4, 0.1, -0.3, -1.6, 0.1,
	3.3233, 1.4, -0.8, -0.1, -0.1, -0.9, 0.1,
	3.3400, 2.6, -1.6, 0.1, -0.1, -0.5, 0.0,
	3.3566, 5.2, -2.9, 1.0, -0.0, -0.3, 0.0]
# ---- solved shifts END
