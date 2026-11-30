## The ELEPHANT GUN's reload (scripts/guns/elephant.gd builds the gun, tools/blender/elephant.py the
## model): a British boxlock double rifle in .577 Nitro Express with ejectors, reloaded the way a
## dangerous-game double is in the field.
##
## The real procedure (sources: the research brief's ELEPHANT GUN section and elephant.json in the
## scratchpad's me/research: Westley Richards' "how to" and patent notes (push the top lever with the
## flat of the thumb; let the barrels fall and press them to full open; "just lift the barrels onto
## the action firmly and smoothly", never touch the lever to close), the Remington break-action manual
## (finger out of the guard; push the top lever fully right), riflemagazine.com on bolting, shotgunlife
## and the Nosler forum on selective ejectors (only a fired case is thrown, an unfired round is lifted
## a few mm), vintageguns.co.uk on the Baker ejector, Chuck Hawks, Rifle Shooter; checked again here
## on africahunting.com "Loading a Double Rifle quickly" (a pair pulled from the belt with two fingers
## and the thumb, or held between the fingers of the left hand; "open it one handed, and stuff the two
## new ones in by reaching across to the breech"; load both at once):
##   - the right hand never leaves the grip: its index finger comes out of the guard and its thumb
##     pushes the top lever fully to the right; the lever STAYS over while the gun is open and snaps
##     back to centre by itself as the barrels lock;
##   - the barrels and fore-end fall on the cross pin under their own weight, the left hand pressing
##     them to full gape (which cocks both locks: the cocking indicators stand proud);
##   - the extractor halves (one leg per barrel) lift both rims as the gun opens; at full gape the
##     ejector kicker of each FIRED barrel trips and throws its case back over the shoulder; an
##     unfired round is only lifted (8 mm) and stays;
##   - the left hand leaves the fore-end (the barrels hang open), pulls a pair of rounds from the
##     belt loops, brings them over the breech and drops BOTH in at once (one, with one barrel fired):
##     they slide down the chambers and rest on the raised legs;
##   - the left hand goes back to the fore-end and lifts the barrels firmly onto the action (the stock
##     stays braced, no flick): the breech face pushes the legs and the rims home, the bolt snaps into
##     the bites and the top lever springs back to centre; then the gun is remounted, the index finger
##     back on the front trigger (the right barrel's). The tang safety of a dangerous-game double is
##     usually NOT automatic, so it stays at FIRE throughout (the "safety" part is not moved).
##   The front trigger fires the right barrel first, so with one round left (partial) the right
##   barrel is the fired one: only its case is thrown, only it is loaded.
##
## Lengths (game balance): empty 2.9 s, as before (a practised hunter takes about 3 s: no compression
## needed); partial 2.55 s (0.88: one round, the same steps; within 15% of the old 2.9).
## Beats, as fractions of the reload (s at 2.9 / at 2.55):
##   0.00-0.10  down from the shoulder to the loading pose (the gun turned in and
##              brought over toward the centre so the breech faces the eye); the right index comes
##              out of the guard; 0.03 the thumb goes up over the strap onto the lever's thumb piece
##   0.075-0.10 the thumb pushes the lever fully right (0.55 rad): "open" (its snick at 0)
##   0.10-STOP  the barrels fall on the pin, gathering speed, the left hand pressing (STOP = 0.10 +
##              0.21 s, the stop knock inside "open": t 0.172 / 0.182); both legs lift 8 mm over the
##              last half of the swing; the indicators pop proud at 60% of it; the thumb comes back
##              to the grip
##   STOP       full gape: the fired barrels' kickers throw the cases (debris, back and up over the
##              right shoulder): "extract" (two kickers) or "eject1" (one); the fired legs stand 14 mm
##              out; the gun jolts with the stop
##   0.20-0.31  the left hand lets go of the fore-end and drops to the belt (off screen)
##   0.31-0.36  pulls the pair (one round, partial) from the loops: "belt" (no jolt)
##   0.36-0.47  up and over the breech, reaching across from the left, palm down on the rounds,
##              which are turned with the hand until they line up with the bores
##   0.47-0.52  pushes them down into the chambers (rims from 104 to 50 mm out); lets go
##   0.52-0.54  they slide the rest of the way and land on the legs: "load2" / "load1" (seat at 0.07)
##   0.54-0.655 the hand lifts off and goes back onto the fore-end (the fingers close round it)
##   0.655-0.745 a small dip of the gun (anticipation), then the barrels lifted, faster and faster, onto
##              the action; the legs and rims pushed home over the last 30% of the swing
##   0.745      LOCK: "close", the lever snaps back to centre, the slam (jolt up through the gun)
##   0.75-1.00  remount: back to the hold, the index finger back on the front trigger from 0.84
## Sounds: elephant_open, _extract, _close (audio/reloads.py); elephant_eject1, _belt, _load2, _load1
## (audio/reload_elephant.py).

const Models = preload("res://scripts/weapon_models.gd")

const OPEN := -0.62            # the hinge's full gape (rad about X)
const T_THUMB := 0.03          # the thumb starts up to the lever
const T_LEV0 := 0.075          # the thumb starts pushing the lever over
const T_LEV1 := 0.10           # the lever fully over; the barrels start to fall
const STOP_S := 0.21           # s from the lever's snick to the barrels' stop (the "open" sound)
const T_LH_OFF := 0.2          # the left hand lets go of the fore-end
const T_BELT := 0.31           # at the belt
const T_BELT_HIT := 0.335      # the pair comes out of the loops
const T_UP := 0.36             # leaves the belt
const T_OVER := 0.47           # the rounds lined up over the chambers
const T_LET := 0.52           # let go
const T_SEAT := 0.54          # rims on the legs
const T_GRASP := 0.655         # the left hand back round the fore-end
const T_LIFT := 0.672          # the barrels start up
const T_LOCK := 0.745          # locked
const T_TRIG := 0.84           # the index finger back to the trigger
const LOAD_OUT := 0.104        # the rims' distance behind the breech face with the noses at the chamber mouths
const LET_OUT := 0.05          # where the hand lets the rounds go
const SND_STOP := 0.21         # the barrels' stop in "open"
const SND_SEAT := 0.07         # the rims landing in "load2" / "load1"
const SND_BELT := 0.12         # the pair clearing the loops in "belt"

# the gun's loading pose (camera-space offsets): down from the shoulder, the muzzle a little up, turned in
# and brought toward the centre, rolled a little so the open breech faces the eye
const LOAD_P := Vector3(-0.055, 0.008, 0.03)
const LOAD_R := Vector3(0.17, 0.18, 0.1)   # (muzzle up 10 deg: the opened barrels hang about level, so the fore-end hand stays below the elbow)
const CLOSE_PITCH := 0.15      # rad: the stock brought up to the barrels as they close (a quarter of the gape: more drives the comb into the right sleeve)

# the right thumb on the top lever: the hand stays on the grip (slid a little up it), only the thumb
# moves: its pad on the left edge of the lever's thumb piece, following it over
const THUMB_P := Vector3(-0.0136, 0.013, 0.002)     # the pad's place on the closed lever (root space)
const GRIP_RAKE := 0.55                             # the grip's rake (the builder's RAKE)
const RH_SIDE := 0.013                               # m out to the right with it (the fingers off the guard's bow)
const RH_OUT := 0.07                                # m: the right hand off the grip goes out to the right this far
const EASE_OPEN := 0.4                               # the fingers eased off the grip while the hand works the lever
const SETTLE_LEN := 0.07                            # ... over this much of the reload
const T_SETTLE := 0.8                                # back on the grip, the hand settles into its hold
const RH_UP := 0.009                                 # m up the grip axis while the thumb works the lever
# where the right hand fetches the rounds from: the cartridge loops on the right hip (camera space,
# from the hand's hold), and its forearm on the way
const BELT_CAM := Vector3(0.16, -0.42, 0.02)
const ARM_BELT := Vector3(0.35, -0.85, 0.35)
const ARM_OVER := Vector3(0.45, -0.75, 0.45)
const F_PINCH := [0.7, -0.25, -0.1, 0.25, 0.45, 0.55, 0.0]   # the thumb and index pads on the rounds, the rest curled


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * (1.0 if empty else 0.88)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	# which barrels fired: both when run dry, else the right one (the front trigger fires it first)
	var fired := [r.reload_empty, true]          # [0] the left barrel, [1] the right
	r.reload_ev["fired"] = fired
	# a fired chamber holds its empty case, not a live round; its lock is down (indicator flush)
	var breech: Array = m["breech"]
	var empties: Array = m.get("empties", [])
	var cocks: Array = m.get("cocks", [])      # [0] the right lock's, [1] the left's
	for i in 2:
		if fired[i]:
			if i < breech.size():
				(breech[i] as Node3D).visible = false
			if i < empties.size():
				(empties[i] as Node3D).visible = true
	for k in cocks.size():
		var barrel := 1 if k == 0 else 0
		if fired[barrel]:
			var c: Node3D = cocks[k]
			c.position = _rest(c) - c.basis.x * float(m.get("cock_out", 0.0011))



## The parts the right hand is kept out of (sampled as the gun is built).
static func clear_parts() -> Array:
	return ["held", "body"]


## A node's place at rest (remembered the first time it is asked for).
static func _rest(n: Node3D) -> Vector3:
	if not n.has_meta("rest"):
		n.set_meta("rest", n.position)
	return n.get_meta("rest")


## The barrels' opening, 0 shut .. 1 full gape, through the reload.
static func _gape(t: float, stop: float) -> float:
	if t < T_LEV1 or t >= T_LOCK:
		return 0.0
	if t < stop:
		var u := (t - T_LEV1) / (stop - T_LEV1)
		return u * u * (0.55 + 0.45 * u)               # falling under their weight and the hand: faster and faster to the stop
	if t < T_LIFT:
		return 1.0
	var v := (t - T_LIFT) / (T_LOCK - T_LIFT)
	return 1.0 - pow(v, 1.7)                          # lifted: slow to start, arriving at speed


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var hinge: Node3D = m["bolt"]
	var total: float = maxf(r.reload_total, 0.1)
	var fired: Array = r.reload_ev.get("fired", [true, true])
	var both: bool = fired[0] and fired[1]
	var stop := T_LEV1 + STOP_S / total
	var ext_t: float = float(m.get("extract_travel", 0.008))
	var ej_t: float = float(m.get("eject_travel", 0.014))

	# ---- the gun
	var dip := Vector3(-0.035, 0.0, 0.0)              # anticipation before the lift
	var dp: Vector3 = r._kf(t, [[0.0, Vector3.ZERO], [0.1, LOAD_P * 0.9], [stop, LOAD_P], [T_UP, LOAD_P + Vector3(0.0, 0.004, 0.0)],
		[T_OVER, LOAD_P + Vector3(0.004, 0.01, 0.005)], [T_SEAT, LOAD_P + Vector3(0.004, 0.008, 0.005)], [T_GRASP, LOAD_P],
		[T_LIFT, LOAD_P + Vector3(0.0, -0.006, 0.0)], [T_LOCK, LOAD_P * 0.7], [0.84, Vector3(0.0, -0.004, 0.004)], [0.96, Vector3.ZERO]])
	var dr: Vector3 = r._kf(t, [[0.0, Vector3.ZERO], [0.1, LOAD_R * 0.85], [stop, LOAD_R], [T_UP, LOAD_R + Vector3(0.0, 0.0, 0.03)],
		[T_OVER, LOAD_R + Vector3(0.04, -0.02, 0.06)], [T_SEAT, LOAD_R + Vector3(0.04, -0.02, 0.05)], [T_GRASP, LOAD_R],
		[T_LIFT, LOAD_R + dip], [T_LOCK, LOAD_R * 0.75], [0.84, Vector3(0.02, 0.0, 0.0)], [0.96, Vector3.ZERO]])
	# closed by bringing the stock up to the barrels on the way back to the shoulder: as the barrels
	# swing shut the gun pitches down by a quarter of their swing (they hardly move in the view, the action
	# rises to them), then the remount takes it back up
	var shut := 0.0
	if t >= T_LIFT and t < T_LOCK:
		shut = 1.0 - _gape(t, T_LEV1 + STOP_S / total)
	elif t >= T_LOCK:
		shut = 1.0 - smoothstep(T_LOCK, 0.96, t)
	dr.x -= CLOSE_PITCH * shut
	r._pose_r = dr

	# ---- the top lever: over with the thumb, held over by the open barrels, snapped back at the lock
	var lever: Node3D = m.get("top_lever")
	var lever_open: float = float(m.get("lever_open", 0.55))
	if lever != null:
		var la := 0.0
		if t >= T_LEV0 and t < T_LOCK:
			la = lever_open * smoothstep(T_LEV0, T_LEV1, t)
		elif t >= T_LOCK and t < T_LOCK + 0.012:
			la = lever_open * (1.0 - (t - T_LOCK) / 0.012)
		lever.rotation.y = la
	r._rsnd_at("open", t, T_LEV1, 0.0, -2.0)

	# ---- the barrels on the cross pin
	var g := _gape(t, stop)
	hinge.rotation.x = OPEN * g
	if r._once("stop", t >= stop):
		r.rv += Vector3(-0.35, 0.0, -0.12)              # the barrels hit their stop: the gun nods with them
		r.pv += Vector3(0.0, -0.06, 0.0)
	# the locks are cocked by the opening barrels: the fired ones' indicators pop proud
	if r._once("cock", g >= 0.6):
		for c in m.get("cocks", []):
			(c as Node3D).position = _rest(c)

	# ---- the ejector legs: both lifted by the opening; a fired one's kicker throws it at the stop;
	# pushed home by the breech face over the last 30% of the close
	var legs: Array = m.get("ejectors", [])
	for i in legs.size():
		var leg: Node3D = legs[i]
		var tr := 0.0
		if t < T_LIFT:
			tr = ext_t * smoothstep(0.4, 1.0, g)
			if fired[i] and t >= stop:
				tr = ej_t
		else:
			tr = (ej_t if fired[i] else ext_t) * smoothstep(0.0, 0.3, g)
		leg.position = _rest(leg) + Vector3(0, 0, tr)
	var empties: Array = m.get("empties", [])
	if r._once("kick", t >= stop):
		_throw(r, m, fired)
		if both:
			r._rsnd("extract", -2.0)
		else:
			r._rsnd("eject1", -2.0)
	for i in empties.size():
		(empties[i] as Node3D).visible = fired[i] and t < stop
	# the fresh rounds become the chambered ones as they land on the legs
	var breech: Array = m["breech"]
	for i in breech.size():
		if fired[i]:
			(breech[i] as Node3D).visible = t >= T_SEAT

	# ---- where things are (gun root space, the barrels turned)
	var hb: Basis = hinge.transform.basis
	var bface: Node3D = m.get("breech_face")
	var mouth: Vector3 = hinge.transform * (bface.position if bface != null else Vector3(0, 0.027, 0.072))
	var cx := 0.0 if both else 0.0125                 # the hand's grip: between the pair, or on the one round
	# the pair's rims, behind the breech face along the bores
	var out := LOAD_OUT
	if t >= T_OVER:
		out = r._kf1(t, [[T_OVER, LOAD_OUT], [T_LET, LET_OUT]])
		if t >= T_LET:
			var u := clampf((t - T_LET) / (T_SEAT - T_LET), 0.0, 1.0)
			out = lerpf(LET_OUT, ej_t, u * u)            # sliding down the chambers
	var held: Node3D = m["held"]
	held.visible = t >= T_BELT_HIT - 0.01 and t < T_SEAT
	if held.get_child_count() >= 2:
		(held.get_child(0) as Node3D).visible = both
	if r._once("snd_belt", t >= T_BELT_HIT - SND_BELT / total):
		Sfx.play("r_elephant_belt", -6.0, 0.04)     # (a light sound: no jolt of the view)
	r._rsnd_at(("load2" if both else "load1"), t, T_SEAT, SND_SEAT, -2.0)
	if r._once("seat", t >= T_SEAT):
		r.rv += Vector3(-0.08, 0.0, 0.0)

	# ---- the left hand: on the fore-end the whole reload, carrying the gun's weight, riding down and
	# up with the barrels (its forearm hanging about the wrist as the fore-end tips)
	var lh: Node3D = m.get("lh")
	if lh != null:
		var hinge_rest := Transform3D(Basis(), m["bolt_rest"])
		lh.transform = hinge.transform * hinge_rest.affine_inverse() * (m["lh_rest"] as Transform3D)
		if lh.has_meta("hand_skel"):
			lh.set_meta("open_w", 0.0)
		r._hang(lh, PI, true, smoothstep(0.0, 0.3, g))

	# ---- the right hand: on the grip, the index out of the guard, the thumb pushing the top lever over
	# (the hand slid a touch up the grip, not rolled); then off the grip to the right for the rounds at
	# the belt, up the gun's right side to behind the breech, its fingers pushing the rims down into the
	# chambers, and back round the right side onto the grip. Its forearm hangs toward the body about the
	# wrist the whole time the gun is down.
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		var sk: Skeleton3D = rh.get_meta("hand_skel")
		var rest_r: Transform3D = m["rh_rest"]
		var c2r: Basis = r._cam_to_root(m)
		var r_rest: Dictionary = r.hand_rest(m, "r")
		var grip_up := Vector3(0.0, cos(GRIP_RAKE), -sin(GRIP_RAKE))
		var kh: float = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.84, 0.96, t))
		var on := smoothstep(T_THUMB, T_LEV0, t) * (1.0 - smoothstep(T_LEV1 + 0.01, T_LEV1 + 0.07, t))
		var paths: Dictionary = _rh_paths(r, m, t, hb, mouth, out, cx)
		if t < T_LH_OFF or t >= T_GRASP + 0.02:
			# on the grip
			# (the fingers ease off the grip first and only then does the hand slide up it, and it stays eased
			# there, off the guard, until it leaves the grip for the rounds; back on it, it settles down into the
			# hold as the gun comes up to the shoulder: half-open fingers on a hand sliding along the grip are
			# drawn into the wood, so it slides only once)
			var slide: float = smoothstep(T_THUMB + 0.012, T_LEV0, t) if t < T_LH_OFF else 1.0 - smoothstep(T_SETTLE, T_SETTLE + SETTLE_LEN * 0.8, t)
			var ease: float = smoothstep(T_THUMB, T_LEV0, t) if t < T_LH_OFF else 1.0 - smoothstep(T_SETTLE, T_SETTLE + SETTLE_LEN, t)
			rh.transform = Transform3D(rest_r.basis, rest_r.origin + _slid(GRIP_RAKE) * slide)
			r._restore_hold(rh)
			if t >= T_SETTLE and ease > 0.001:
				# (settling, each finger closes from its knuckle: the knuckles first, the end joints last, so the
				# tips come in onto the grip last instead of sweeping across its corner with the action)
				var u: float = (t - T_SETTLE) / SETTLE_LEN
				_open_staged(sk, u)
				rh.set_meta("open_w", -1.0)
			elif ease > 0.001:
				_open_staged(sk, 1.0 - ease)        # (easing off the grip the other way round: the tips first)
				rh.set_meta("open_w", -1.0)
			r._hang(rh, PI, true, kh)
			# (the index stays in the guard at the front trigger without pressing it: straightened out of the
			# guard it meets the action's bar in front of the bow on this model)
			if on > 0.001:
				var tp: Vector3 = THUMB_P
				if lever != null:
					var lx: Transform3D = (m["top_lever_tilt"] as Node3D).transform * lever.transform
					if not lever.has_meta("thumb_local"):
						lever.set_meta("thumb_local", ((m["top_lever_tilt"] as Node3D).transform).affine_inverse() * THUMB_P)
					tp = lx * (lever.get_meta("thumb_local") as Vector3)
				r.hand_aim(m, "r", 1, tp + Vector3(0.0, 0.005, 0.0), on, 0.8, 0.3, 0.2)
				rh.set_meta("open_w", -1.0)
				r._clear_hand(m, "r", ["body"])
			elif slide > 0.001 or ease > 0.001:
				if t >= T_SETTLE:
					# (settling, the thumb comes back over the tang by the lever, as it left it)
					r.hand_aim(m, "r", 1, THUMB_P + Vector3(0.0, 0.005, 0.0), ease, 0.8, 0.3, 0.2)
				r._clear_hand(m, "r", ["body"])
			if on > 0.001 or slide > 0.001 or ease > 0.001:
				_keep_tips(r, m)
		else:
			r.hand_apply(m, paths["p"], false)
			r._hang(rh, PI, true, kh)
			r._clear_hand(m, "r", ["held", "body"] if held.visible else ["body"])
		# the rounds in the hand until they're let go, then along the bores
		if held.visible:
			if t < T_OVER:
				held.transform = Transform3D(paths["rb"], paths["rp"])
			else:
				held.transform = Transform3D(hb, mouth + hb * Vector3(0, 0, out))

	# ---- the lock
	r._rsnd_at("close", t, T_LOCK, 0.0, 2.0)
	if r._once("slam", t >= T_LOCK):
		r._slam(m, Vector3(-1.2, 0.25, 0.45))
	return [dp, dr]


## The fingers settling back into their hold from EASE_OPEN, `u` 0..1 through it, joint by joint: each
## finger's knuckle closes first and its end joint last (the ring and little fingers the most staggered,
## their tips nearest the corner of the stock and the action), the thumb evenly; the index stays curled in the
## guard (straightened, its tip meets the action's bar in front of the bow).
static func _open_staged(sk: Skeleton3D, u: float) -> void:
	var hold: Array = sk.get_meta("hold", [])
	if hold.is_empty():
		return
	var axes: Dictionary = Models._hand_rig("r")["axes"]
	var op: Dictionary = Models.HAND_POSES["open"]
	# (the middle and ring fingers' end joints come off and back on with their middle joints, not after them:
	# their tips lie just under the action's lower left corner, and a tip still opening while the hand
	# slides, or closing last as it settles, sweeps across that corner)
	var ends := {1: [0.75, 0.75, 0.75], 2: [0.35, 0.35, 0.35], 3: [0.5, 0.75, 0.75], 4: [0.25, 0.55, 0.55], 5: [0.25, 0.55, 1.0]}
	for i in Models.HAND_BONES_F.size():
		var bn: String = Models.HAND_BONES_F[i]
		var f := int(bn.substr(1, 1))
		var k := int(bn.substr(3, 1)) - 1
		var wk: float = 0.0 if float(ends[f][k]) <= 0.0 else EASE_OPEN * (1.0 - smoothstep(0.0, float(ends[f][k]), u))
		sk.set_bone_pose_rotation(sk.find_bone(bn), (hold[i] as Quaternion).slerp(Quaternion(axes[bn], float(op[f][k])), wk))


## The right index finger's two outer phalanges (sampled every 2 mm) kept within TIP_DEPTH of the action
## and the guard while the hand eases off and back onto the grip: pushed into the action's front by the
## slide or the easing, it is turned at its two outer joints, curled or opened, whichever brings it out,
## a few hundredths of a radian at a time. (The other fingers are kept off by their staging, _open_staged.)
const TIP_DEPTH := 0.0009
const TIP_STEP := 0.03
static func _keep_tips(r, m: Dictionary) -> void:
	var h: Node3D = m.get("rh")
	if h == null or not h.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = h.get_meta("hand_skel")
	var grid: Dictionary = r._body_grid(m, [])
	if grid.is_empty():
		return
	var axes: Dictionary = Models._hand_rig("r")["axes"]
	var bb: AABB = (grid["aabb"] as AABB).grow(0.004) if grid.has("aabb") else AABB()
	for f in [2]:
		var bones := ["f%d_2" % f, "f%d_3" % f]
		var depth := func() -> float:
			var pts: PackedVector3Array = Models._flesh_pts(sk, bones, h.transform * sk.transform, [], 0.0, 0.002)[0]
			var dd := 0.0
			for q in pts:
				if bb.size != Vector3.ZERO and not bb.has_point(q):
					continue
				var pr := Models._probe(grid, q, 0.01)
				dd = maxf(dd, -pr.w)
			return dd
		var d0: float = depth.call()
		if d0 <= TIP_DEPTH:
			continue
		var ids := [sk.find_bone(bones[0]), sk.find_bone(bones[1])]
		var q0 := [sk.get_bone_pose_rotation(ids[0]), sk.get_bone_pose_rotation(ids[1])]
		var best_d := d0
		var best_q := q0
		for sgn in [1.0, -1.0]:
			for n in range(1, 6):
				for j in 2:
					sk.set_bone_pose_rotation(ids[j], (q0[j] as Quaternion) * Quaternion(axes[bones[j]], sgn * TIP_STEP * n))
				var d: float = depth.call()
				if d < best_d - 0.0001:
					best_d = d
					best_q = [sk.get_bone_pose_rotation(ids[0]), sk.get_bone_pose_rotation(ids[1])]
				if d <= TIP_DEPTH:
					break
			if best_d <= TIP_DEPTH:
				break
		for j in 2:
			sk.set_bone_pose_rotation(ids[j], best_q[j])


## The right hand's offset (root space) eased up and out along the grip while the thumb works the lever.
static func _slid(rake: float) -> Vector3:
	return Vector3(0.0, cos(rake), -sin(rake)) * RH_UP + Vector3(RH_SIDE, 0.0, 0.0)


## The right hand off the grip (t from T_LH_OFF to T_GRASP + 0.02): {"p" its pose, "rb" / "rp" where
## the rounds it carries are (their basis and the rims' place, root space)}.
static func _rh_paths(r, m: Dictionary, t: float, hb: Basis, mouth: Vector3, out: float, cx: float) -> Dictionary:
	var rest_r: Transform3D = m["rh_rest"]
	var c2r: Basis = r._cam_to_root(m)
	var r_rest: Dictionary = r.hand_rest(m, "r")
	var hbo := hb.orthonormalized()
	# the rounds: hanging in the fingers at the belt (rims up), turned into line with the bores behind the breech
	var belt: Vector3 = rest_r.origin + c2r * BELT_CAM
	var hang := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	var over: Vector3 = mouth + hb * Vector3(0, 0, LOAD_OUT)
	var side: Vector3 = over + Vector3(RH_OUT, -0.01, 0.03)          # up the gun's right side, clear of it
	var rb := Basis(Quaternion(hang).slerp(Quaternion(hbo), smoothstep(T_UP + 0.02, 0.44, t)))
	var rp: Vector3 = belt
	if t >= T_OVER:
		rb = hbo
		rp = mouth + hb * Vector3(0, 0, out)
	elif t >= T_UP:
		rp = r._kf(t, [[T_UP, belt], [0.42, side], [T_OVER, over]])
	# the hand behind and above the rims, its palm toward the chambers (down and forward along the bores),
	# the thumb and index pads on the rounds a little ahead of the rims
	var n_load: Vector3 = -(rb * Vector3(0.0, 0.6, 0.8)).normalized()
	var arm: Vector3 = ARM_BELT.lerp(ARM_OVER, smoothstep(T_UP, T_OVER, t))
	var p_hold: Dictionary = r.hand_pose(m, "r", rp + rb * Vector3(cx, 0.019, -0.024), "pinch", n_load, arm, F_PINCH, 1.0)
	# (where it leaves the grip from and comes back onto it: eased up and out along it, the fingers eased open)
	var slid: Dictionary = r_rest.duplicate()
	slid["pos"] = (r_rest["pos"] as Vector3) + _slid(GRIP_RAKE)
	slid["f"] = [EASE_OPEN, 0, 0, 0, 0, 0, 0]
	var p: Dictionary
	if t < T_BELT_HIT:
		# off the grip: first out to the right of the wrist (the fingers just loosening), then down to the belt
		var off1: Dictionary = r_rest.duplicate()
		off1["pos"] = (r_rest["pos"] as Vector3) + Vector3(RH_OUT * 0.5, -0.01, 0.01)
		off1["f"] = [0.45, -0.35, 0, 0, 0, 0, 0]     # (the thumb lifted off the wrist first, not dragged across it)
		off1["w"] = 0.3
		var off2: Dictionary = r.hand_pose(m, "r", rest_r.origin + Vector3(RH_OUT * 1.3, -0.05, 0.03), "wrist", c2r * Vector3(-0.8, 0.3, 0.3), ARM_BELT, [0.7, 0, 0, 0, 0, 0, 0], 0.7)
		var p_belt: Dictionary = r.hand_pose(m, "r", belt + c2r * Vector3(0.0, 0.03, 0.0), "pinch", c2r * Vector3(-0.6, 0.2, 0.6), ARM_BELT, [0.8, 0, 0, 0, 0, 0, 0], 1.0)
		p = r.hand_path(t, [[T_LH_OFF, slid], [0.225, off1], [0.26, off2], [T_BELT, p_belt], [T_BELT_HIT, p_hold]])
	elif t < T_LET:
		p = p_hold
	else:
		# let go: the fingers open off the rims and the hand lifts back off the breech, then round the
		# right side of the action and onto the grip from the right, the fingers closing last
		var let_at: Vector3 = mouth + hb * Vector3(cx, 0.016, LET_OUT - 0.024)
		var p_let: Dictionary = r.hand_pose(m, "r", let_at + hb * Vector3(0.0, 0.025, 0.03), "pinch", -(hbo * Vector3(0.0, 0.6, 0.8)).normalized(), ARM_OVER, [0.85, 0, -0.1, 0, 0, 0, 0], 1.0)
		var p_side: Dictionary = r.hand_pose(m, "r", over + Vector3(RH_OUT * 1.6, -0.02, 0.05), "palm", c2r * Vector3(-0.7, 0.0, -0.3), Vector3(0.8, -0.5, 0.3), [0.6, 0, 0, 0, 0, 0, 0], 0.8)
		var p_near: Dictionary = r_rest.duplicate()
		p_near["pos"] = (r_rest["pos"] as Vector3) + Vector3(RH_OUT * 0.6, 0.0, 0.0)
		p_near["f"] = [0.6, 0, 0, 0, 0, 0, 0]
		p_near["w"] = 0.3
		p = r.hand_path(t, [[T_LET, p_hold], [T_SEAT, p_let], [0.585, p_side], [0.625, p_near], [T_GRASP + 0.02, slid]])
	return {"p": p, "rb": rb, "rp": rp}


## Throw the fired cases: each one's ejector kicks it back out of its chamber and over the right
## shoulder, tumbling (world debris, from the case's own place at the breech).
static func _throw(r, m: Dictionary, fired: Array) -> void:
	var cam: Basis = r.camera.global_basis
	var empties: Array = m.get("empties", [])
	var hinge: Node3D = m["bolt"]
	var back: Vector3 = hinge.global_basis.z.normalized()      # out of the chambers
	for i in empties.size():
		if not fired[i]:
			continue
		var en: Node3D = empties[i]
		if en.get_child_count() == 0:
			continue
		var mi: MeshInstance3D = en.get_child(0)
		var vel: Vector3 = r.player.velocity + back * randf_range(2.2, 2.8) + cam.y * randf_range(1.0, 1.5) + cam.x * (randf_range(0.9, 1.3) if i == 1 else randf_range(0.3, 0.6))
		Fx.debris(mi.mesh, mi.material_override, mi.global_transform.orthonormalized(), Vector3(0.019, 0.019, 0.076), vel,
			Vector3(randf_range(-6, 6), randf_range(-14, 14), randf_range(-6, 6)), 5.0, 0.05)
	r.rv += Vector3(0.12, 0.0, 0.05)


static func reset(r, m: Dictionary) -> void:
	var lever = m.get("top_lever")
	if lever is Node3D:
		(lever as Node3D).rotation = Vector3.ZERO
	for leg in m.get("ejectors", []):
		var n: Node3D = leg
		if n.has_meta("rest"):
			n.position = n.get_meta("rest")
	var saf = m.get("safety")
	if saf is Node3D:
		(saf as Node3D).position = Vector3.ZERO
	for c in m.get("cocks", []):
		var n: Node3D = c
		if n.has_meta("rest"):
			n.position = n.get_meta("rest")
	for en in m.get("empties", []):
		(en as Node3D).visible = false
	var held = m.get("held")
	if held is Node3D:
		for c in (held as Node3D).get_children():
			(c as Node3D).visible = true
	var hinge = m.get("bolt")
	if hinge is Node3D:
		(hinge as Node3D).rotation = Vector3.ZERO
