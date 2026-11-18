## The M16A1's reload (DEFS "M16A1", model "m16"): the real speed reload of the AR family,
## with the bolt locked open on an empty magazine and a palm slap on the bolt catch.
##
## THE REAL PROCEDURE (right-handed shooter; USMC Weapons Training Bn lesson "Rifle Reloads"
## (DIV-18) and its "Introduction to the Service Rifle" (bolt catch: upper / lower portion);
## TM 9-1005-249-10 and the Navy rifle manual (insert, push up until the catch engages, rap or
## tug, bolt catch or charging handle); FM 3-22.9; Tactical U "emergency reload mechanics" and
## IPSC (cant the rifle so the well and the catch face the eyes); Safariland (the support thumb
## or palm on the catch); Athlon (the workspace in front of the face); Gun Digest (the A1
## charging handle does not move unless pulled); Windham Weaponry (the follower lifts the
## catch); details in scratchpad research m16.json):
##   1. The last round fires: the follower pushes the bolt catch up into the bolt's path and
##      the carrier stops locked back (the builder's slide_lock and CatchFollow show it, so
##      an empty M16 sits locked open before the reload starts). The charging handle stays
##      forward; the dust cover is open from the first shot.
##   2. The rifle comes back and up into the workspace, rolled so the well and the left side
##      face the support hand and the eyes, muzzle downrange. The trigger finger leaves the
##      trigger and presses the magazine release (right side, behind the well's rib) straight
##      in; the empty aluminium magazine drops free under its own weight, straight down the
##      well (no hand on it), and clatters on the ground.
##   3. The support hand goes to the pouch as the gun moves (it does not wait for the old
##      magazine), takes the fresh one: palm under the floorplate, index finger along the
##      front, bullets forward; brings it up, the back of the magazine to the back wall of the
##      well, and drives it straight up (an AR magazine does not rock in) until the catch
##      snaps into its notch: the seat. Then a sharp tug down to check it (USMC).
##   4. Empty only: the support hand leaves the magazine, goes up the left side and strikes
##      the UPPER portion of the bolt catch with the heel of the palm; the catch's tab drops
##      out of the bolt's way and the carrier runs home (about 2-3 frames), strips the top
##      round and locks: the loudest sound of the reload. The charging handle does not move.
##      A partial reload (a round still chambered, the bolt closed) skips this: no catch, no
##      rack (racking would throw out a live round).
##   5. The support hand back onto the handguard, the cant comes out, the gun back on target;
##      the trigger finger lies straight along the receiver until then.
##
## GAME TIME (balance): the stat is 2.2 s (DEFS "reload"; an upgrade scales both variants).
##   partial  1.95 s (-11 %): release, drop, draw, insert, seat, tug, return.
##   empty    2.40 s (+9 %): the same plus the bolt-catch slap and the carrier going home.
## Beats (design seconds; both variants share them up to the tug):
##   0.00-0.32  into the workspace (up 9 cm, toward the middle, rolled 29 deg, muzzle up 9 deg)
##   0.06       trigger finger off the trigger, reaching forward to the release
##   0.18       the release pressed (r_m16_release); 0.195 the magazine falls free; 0.315 it
##              clears the well (r_m16_out) and becomes a falling body; lands ~0.42 s later
##              (r_m16_land, or r_m16_landfull for a part-loaded one)
##   0.02-0.40  the support hand off the handguard to the pouch; 0.46 the flap (r_m16_pouch)
##   0.54       the fresh magazine comes up in the hand; 0.92 its top under the well, tipped
##              back onto the back wall; 0.98 into the well; 1.16 SEAT (r_m16_in, the gun kicks
##              up); 1.28 the tug (the tail of r_m16_in)
##   partial:   1.34-1.87 the hand forward onto the handguard (r_m16_pat at 1.87), the gun
##              back on target by 1.89, the trigger finger back on the trigger by 1.89
##   empty:     1.34-1.53 the hand up the left side and cocked back; 1.60 SLAP: the heel of the
##              palm on the catch, the catch rocks in, the carrier released (r_m16_slap); 1.63
##              the carrier home (the gun jolts forward, a little roll); 1.67 rebound; 1.82-2.28
##              the hand forward onto the handguard (r_m16_pat at 2.28), the gun back by 2.35,
##              the trigger finger back on the trigger by 2.34
## Rounds are credited by the rig at the seat (r._slam: a reload cut off after it keeps the fresh
## mag, the carrier then running home). A reload cut off on any frame is
## put back by reset(): the catch is handed back to CatchFollow (still locked open if the gun
## is empty), the release button, the magazine shown, the trigger finger.
## Debug only: M16_FILM=<script> adds that node to the rig on begin() (a close film camera).

const WM = preload("res://scripts/weapon_models.gd")

const T_PART := 1.95            # the designed lengths (s); the timeline below is in these seconds
const T_EMPTY := 2.4
const STAT := 2.2               # the stat these were designed against (DEFS "reload")
const LOCK := 0.055             # the carrier held back by the bolt catch (the rig's slide_lock hold)
const CATCH_UP := 0.2           # rad: the catch raised under the bolt (the builder's catch_up)
const CATCH_IN := -0.09         # rad: the upper paddle slapped in past its rest
const MAG_PRESS := 0.003        # m: the release button pushed in (the builder's mag_press)
const WELL := 0.072             # m: how far the magazine runs up inside the well
const GRIP_R := Vector3(0.0, -0.0867, 0.0928)   # the firing grip (the gun turns about it)
const G := 9.8

const S_OFF := 0.06             # the trigger finger leaves the trigger
const S_PRESS := 0.18           # ... and presses the release: the catch lets go
const S_FREE := 0.195           # the empty magazine starts to fall (clear of the well 0.12 s later)
const S_POUCH := 0.46           # the support hand at the pouch: the flap, the fresh mag
const S_TAKE := 0.54            # ... out of the pouch in the hand, bullets forward
const S_ALIGN := 0.92           # its top under the well's mouth, its back to the well's back wall
const S_ENTER := 0.98           # into the well
const S_SEAT := 1.16            # the catch snaps into its notch: the seat
const S_TUG := 1.28             # the tug (the m16 "in" sound carries it 0.12 s after the seat)
const S_SLAP := 1.6             # empty: the heel of the palm on the catch's upper paddle
const S_HOME := 1.63            # ... the carrier slammed home

# The support hand's own frame (its local space as it holds the handguard, the "cclamp"):
# the way its palm faces, the way its fingers run from the wrist; and two points on the
# palm's skin in that frame (along n, f, n x f): the middle of the palm and its heel.
const HAND_N := Vector3(0.73, -0.68, 0.0)
const HAND_F := Vector3(0.68, 0.73, 0.0)
const PALM_H := Vector3(-0.007, -0.024, 0.037)
const HEEL_H := Vector3(-0.007, -0.055, 0.03)
# holding the fresh magazine: the palm flat under the floorplate (mag-node space; the arc
# turns the magazine's bottom 15 deg further forward), the fingers forward, the index finger
# curled up its front
const FLOOR_M := Vector3(0.0, -0.117, -0.005)
const FLOOR_TURN := 0.26
# the slap: the palm flat on the receiver's left side, the fingers forward and up, the heel
# of the palm on the catch's upper paddle (from its pin)
const SLAP_F := Vector3(0.0, 0.4, -0.92)
const PADDLE := Vector3(-0.0045, 0.006, -0.012)


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / STAT)


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["left"] = int(r.mags[r.cur])
	var bc = m.get("bolt_catch")
	if bc is Node3D:
		(bc as Node3D).set_meta("manual", true)
	var mr = m.get("mag_release")
	if mr is Node3D and not m.has("mr_rest"):
		m["mr_rest"] = (mr as Node3D).position.x          # (reset() has just put it back)
	if OS.has_environment("M16_FILM") and not r.has_node("m16film"):
		var fn: Node = load(OS.get_environment("M16_FILM")).new()
		fn.name = "m16film"
		r.add_child(fn)


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`.
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + ev + str(s_hit), s * k >= s_hit * k - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_m16_" + ev, vol, 0.04)


## The gun turns about the firing grip, not its own origin: the offset that keeps the grip put.
static func _pivot(d: Dictionary, dr: Vector3) -> Vector3:
	var a: Vector3 = d["rot"]
	var g := GRIP_R * 0.72
	return Basis.from_euler(a) * g - Basis.from_euler(a + dr) * g


## The support hand's turn (gun space) that faces its palm along `n` with its fingers along `f`.
static func _turn(n: Vector3, f: Vector3) -> Basis:
	var nd := n.normalized()
	var fd := (f - nd * f.dot(nd)).normalized()
	var hl := Basis(HAND_N.normalized(), HAND_F.normalized(), HAND_N.normalized().cross(HAND_F.normalized()))
	return Basis(nd, fd, nd.cross(fd)) * hl.inverse()


## Where the fist goes so the palm's point `h` (in its n, f, t frame) lands on `target`, turned `b`.
static func _fist_for(b: Basis, h: Vector3, target: Vector3) -> Vector3:
	var nl := HAND_N.normalized()
	var fl := HAND_F.normalized()
	return target - b * (nl * h.x + fl * h.y + nl.cross(fl) * h.z)


## A turn for _hand() that holds the hand at `b` in the gun's own space (w = 1) instead of
## letting the rig counter the gun's turn (w = 0, the forearm hanging toward the body).
static func _att(r, b: Basis, w: float) -> Vector3:
	var counter: Vector3 = r.r - (r.anchor_r - r._pose_r)
	return (Basis.from_euler(counter * w) * b).get_euler()


## The fresh magazine at design second s: how far below the well's mouth along its axis, its
## tilt (rad about X, + its top toward the back) and a sideways offset (gun space). It comes
## out of the pouch low on the left, rises, tips upright, its back finds the well's back wall,
## and it is driven straight up.
static func _fresh_pose(s: float, r) -> Array:
	var out: float = r._kf1(s, [[S_TAKE, 0.2], [S_TAKE + 0.16, 0.13], [S_ALIGN, WELL + 0.016], [S_ENTER, WELL - 0.004], [S_SEAT - 0.06, 0.022], [S_SEAT, 0.0]])
	var tilt: float = r._kf1(s, [[S_TAKE, 0.6], [S_TAKE + 0.16, 0.25], [S_ALIGN, 0.1], [S_ENTER, 0.05], [S_ENTER + 0.09, 0.0]])
	var side: Vector3 = r._kf(s, [[S_TAKE, Vector3(-0.04, 0.0, 0.07)], [S_TAKE + 0.16, Vector3(-0.02, 0.0, 0.03)], [S_ALIGN, Vector3(0.0, 0.0, 0.004)], [S_ENTER, Vector3.ZERO]])
	return [out, tilt, side]


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var empty: bool = r.reload_empty
	var s: float = t * _design(r)
	var k: float = r.reload_total / _design(r)      # design seconds -> real seconds
	var end: float = _design(r)
	# ---- the gun (camera space): into the workspace (up in front of the face, toward the
	# middle, rolled so the well and the left side face the left hand and the eyes), a moving
	# hold while the hand fetches and seats, the slap; back out onto the target
	var w_p := Vector3(-0.08, 0.095, 0.02)
	var w_r := Vector3(0.16, 0.32, -0.5)
	var dp: Vector3
	var dr: Vector3
	if not empty:
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.32, w_p], [S_ALIGN, w_p + Vector3(0.0, -0.004, 0.004)],
			[S_SEAT, w_p + Vector3(0.0, 0.004, 0.0)], [S_TUG + 0.08, w_p], [end - 0.06, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.32, w_r], [S_ALIGN, w_r + Vector3(0.03, 0.0, -0.03)],
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [S_TUG + 0.06, w_r], [end - 0.06, Vector3.ZERO]])
	else:
		var c_p := w_p + Vector3(0.0, -0.01, 0.0)
		var c_r := w_r + Vector3(-0.04, 0.04, -0.08)     # rolled a touch further: the catch to the hand
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.32, w_p], [S_ALIGN, w_p + Vector3(0.0, -0.004, 0.004)],
			[S_SEAT, w_p + Vector3(0.0, 0.004, 0.0)], [S_SLAP - 0.06, c_p + Vector3(0.006, 0.0, 0.0)], [S_SLAP, c_p],
			[S_HOME + 0.08, c_p + Vector3(0.0, 0.0, -0.004)], [end - 0.05, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.32, w_r], [S_ALIGN, w_r + Vector3(0.03, 0.0, -0.03)],
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [S_TUG + 0.12, c_r], [S_SLAP - 0.05, c_r + Vector3(0.0, 0.0, 0.025)], [S_SLAP, c_r],
			[S_HOME + 0.1, c_r], [end - 0.05, Vector3.ZERO]])
	r._pose_r = dr
	dp += _pivot(d, dr)
	# ---- the release button (right), under the trigger finger
	var mr = m.get("mag_release")
	if mr is Node3D:
		(mr as Node3D).position.x = float(m.get("mr_rest", (mr as Node3D).position.x)) \
			- MAG_PRESS * r._kf1(s, [[S_PRESS - 0.02, 0.0], [S_PRESS, 1.0], [S_FREE + 0.08, 1.0], [S_FREE + 0.13, 0.0]])
	# ---- the magazines: the empty one falls free, the fresh one comes up from the pouch
	var mag: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var axis := rest.basis.y.normalized()
	var fp := _fresh_pose(s, r)
	var fx := Transform3D(rest.basis * Basis(Vector3.RIGHT, float(fp[1])), rest.origin - axis * float(fp[0]) + (fp[2] as Vector3))
	if s < S_FREE:
		mag.transform = rest
		mag.visible = true
	elif not r.reload_ev.has("drop"):
		# dropping free under its own weight, straight down the well
		var u: float = (s - S_FREE) * k
		var fall := 0.5 * G * u * u
		mag.transform = Transform3D(rest.basis, rest.origin - axis * fall)
		mag.visible = true
		if fall >= WELL + 0.004:
			r.reload_ev["drop"] = true
			var gb := root.global_basis.orthonormalized()
			var vel: Vector3 = r.player.velocity + (gb * (-axis)) * G * u
			r.reload_ev["drop_rb"] = _drop(mag, vel, gb * Vector3(randf_range(2.0, 4.0), 0.0, randf_range(-1.0, 1.0)))
			r.reload_ev["drop_s"] = s
			mag.visible = false
	elif s < S_TAKE:
		mag.visible = false
	elif s < S_SEAT:
		mag.transform = fx
		mag.visible = true
	else:
		var tug: float = r._kf1(s, [[S_SEAT + 0.02, 0.0], [S_TUG, 0.0016], [S_TUG + 0.05, 0.0]])
		mag.transform = Transform3D(rest.basis, rest.origin - axis * tug)
		mag.visible = true
	# ---- the bolt catch and the carrier (empty: held back until the slap, then home)
	var bc = m.get("bolt_catch")
	if bc is Node3D:
		var ca := 0.0
		if empty:
			ca = r._kf1(s, [[S_SLAP - 0.005, CATCH_UP], [S_SLAP + 0.015, CATCH_IN], [S_SLAP + 0.08, CATCH_IN * 0.6], [S_SLAP + 0.16, 0.0]])
		(bc as Node3D).rotation.x = ca
	if empty:
		if s < S_SLAP:
			r.bolt_hold = LOCK
		elif s < S_HOME:
			r.bolt_hold = LOCK * (1.0 - smoothstep(S_SLAP, S_HOME, s))
		if r._once("home", s >= S_HOME):
			r.bolt = 0.0
			r.bolt_v = 0.0
			r.rv += Vector3(0.45, -0.1, 0.35)
			r.pv += Vector3(0.0, 0.0, -0.25)
	# ---- the support hand
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var seated_x := Transform3D(rest.basis, mag.transform.origin)
	var hold_at := fx if s < S_SEAT else seated_x
	var hb := _turn(hold_at.basis * Vector3(0.0, cos(FLOOR_TURN), sin(FLOOR_TURN)), hold_at.basis * Vector3(0.0, 0.0, -1.0))
	var held := _fist_for(hb, PALM_H, hold_at * FLOOR_M)
	var hb0 := _turn(rest.basis * Vector3(0.0, cos(FLOOR_TURN), sin(FLOOR_TURN)), rest.basis * Vector3(0.0, 0.0, -1.0))
	var seated := _fist_for(hb0, PALM_H, rest * FLOOR_M)
	var bcp: Vector3 = (bc as Node3D).position if bc is Node3D else Vector3(-0.0148, -0.0224, 0.0153)
	var sb := _turn(Vector3.RIGHT, SLAP_F)
	var hp := rest_h
	var hr := Vector3.ZERO
	var opn := 0.0
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel") if lh != null and lh.has_meta("hand_skel") else null
	var fing := [0.0, 0.0, 0.0, 0.0, 0.0]          # each digit's extra curl (thumb .. little)
	# the hand's intended turn (gun space) and the point of its palm that must stay put however
	# the rig turns it about the fist (the forearm kept hanging toward the body), and how firmly
	var want_b := Basis.IDENTITY
	var pt := PALM_H
	var w_fix := 0.0
	var pouch_r := Vector3(-0.4, 0.15, 0.2)
	if s < S_TAKE:
		# off the handguard, down to the pouch (off screen, the gun's own hand still on the
		# release), the flap, the fresh magazine gripped
		hp = r._kf(s, [[0.02, rest_h], [0.09, rest_h + Vector3(-0.01, -0.035, 0.035)], [0.4, r.POUCH], [S_TAKE, r.POUCH]])
		opn = r._kf1(s, [[0.02, 0.0], [0.09, 0.5], [0.3, 0.7], [S_POUCH, 0.7], [S_TAKE, 0.1]])
		hr = r._kf(s, [[0.05, Vector3.ZERO], [0.3, pouch_r]])
	elif s < S_TUG + 0.06:
		# the magazine up and into the well; the palm drives it home, then tugs it
		var u := smoothstep(S_TAKE, S_TAKE + 0.12, s)
		hp = r.POUCH.lerp(held, u)
		var w: float = r._kf1(s, [[S_TAKE, 0.5], [S_TAKE + 0.16, 1.0]])
		want_b = hb
		hr = Basis.from_euler(pouch_r).slerp(Basis.from_euler(_att(r, hb, w)), u).get_euler()
		fing = [0.0, -0.5, 0.3, 0.3, 0.3]
		w_fix = smoothstep(S_TAKE + 0.06, S_TAKE + 0.16, s)
	elif not empty:
		# off the magazine and forward onto the handguard
		hp = r._kf(s, [[S_TUG + 0.06, seated], [S_TUG + 0.2, seated + Vector3(-0.02, 0.0, -0.05)], [end - 0.13, rest_h + Vector3(-0.006, -0.012, 0.004)], [end - 0.08, rest_h]])
		var u := smoothstep(S_TUG + 0.06, end - 0.14, s)
		want_b = hb0.slerp(Basis.IDENTITY, u)
		hr = _att(r, want_b, 1.0 - u)
		opn = r._kf1(s, [[S_TUG + 0.06, 0.0], [S_TUG + 0.18, 0.45], [end - 0.15, 0.25], [end - 0.08, 0.0]])
		var let_go := smoothstep(S_TUG + 0.06, S_TUG + 0.18, s)
		fing = [0.0, -0.5 * (1.0 - let_go), 0.3 * (1.0 - let_go), 0.3 * (1.0 - let_go), 0.3 * (1.0 - let_go)]
		w_fix = 1.0 - let_go
	else:
		# off the magazine, up the left side, cocked back, the heel of the palm onto the paddle,
		# the rebound; forward onto the handguard
		var on := _fist_for(sb, HEEL_H, bcp + PADDLE)
		var cock := on + Vector3(-0.032, -0.008, 0.008)
		hp = r._kf(s, [[S_TUG + 0.06, seated], [S_TUG + 0.18, seated + Vector3(-0.035, 0.02, 0.02)], [S_SLAP - 0.07, cock], [S_SLAP, on],
			[S_SLAP + 0.07, on + Vector3(-0.022, -0.004, 0.006)], [S_SLAP + 0.22, on + Vector3(-0.04, -0.03, -0.05)],
			[end - 0.17, rest_h + Vector3(-0.006, -0.012, 0.004)], [end - 0.12, rest_h]])
		var turn := hb0.slerp(sb, smoothstep(S_TUG + 0.06, S_TUG + 0.18, s))
		if s >= S_SLAP + 0.07:
			turn = sb.slerp(Basis.IDENTITY, smoothstep(S_SLAP + 0.07, end - 0.18, s))
		hr = _att(r, turn, 1.0 - smoothstep(S_SLAP + 0.07, end - 0.18, s))
		want_b = turn
		pt = PALM_H if s < S_TUG + 0.18 else HEEL_H
		var flat: float = r._kf1(s, [[S_TUG + 0.06, 0.0], [S_SLAP - 0.08, 1.0], [S_SLAP + 0.1, 1.0], [end - 0.4, 0.0]])
		var grip: float = 1.0 - smoothstep(S_TUG + 0.06, S_TUG + 0.16, s)
		fing = [0.0, -0.5 * grip - 1.2 * flat, 0.3 * grip - 1.2 * flat, 0.3 * grip - 1.2 * flat, 0.3 * grip - 1.2 * flat]
		opn = r._kf1(s, [[end - 0.4, 0.0], [end - 0.3, 0.3], [end - 0.12, 0.0]])
		w_fix = r._kf1(s, [[S_TUG + 0.06, 1.0], [S_TUG + 0.12, 0.0], [S_TUG + 0.18, 0.0], [S_SLAP - 0.07, 0.5], [S_SLAP, 1.0],
			[S_SLAP + 0.02, 1.0], [S_SLAP + 0.07, 0.6], [S_SLAP + 0.22, 0.0]])
	r._hand(m, hp, hr)
	if lh != null and w_fix > 0.0:
		# the rig may have turned the hand about its fist: put the contact point back
		lh.position += (_fist_for(lh.transform.basis, pt, Vector3.ZERO) - _fist_for(want_b, pt, Vector3.ZERO)) * w_fix
	if lh != null:
		var any := false
		for f in 5:
			any = any or absf(float(fing[f])) > 0.001
		if any and sk != null:
			# the open pose, then each working digit on top (digit() is from the hold)
			WM.hand_open(sk, opn)
			lh.set_meta("open_w", -1.0)
			for f in 5:
				if absf(float(fing[f])) > 0.001:
					WM.digit(sk, f + 1, float(fing[f]))
		else:
			r._hand_open(lh, opn)
	# ---- the firing hand: the trigger finger off the trigger onto the release, then
	# straight along the receiver until the gun is back on target
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		_trigger_finger(r, m, rh, s, end)
	# ---- the old mag lands at your feet
	if r.reload_ev.has("drop_s") and r._once("land", s >= float(r.reload_ev["drop_s"]) + 0.42 / k):
		var rb = r.reload_ev.get("drop_rb")
		if rb != null and is_instance_valid(rb):
			Sfx.play3d("r_m16_land" if int(r.reload_ev.get("left", 0)) == 0 else "r_m16_landfull", (rb as Node3D).global_position, -5.0)
	# ---- impacts
	if r._once("press", s >= S_PRESS):
		r.rv += Vector3(0.0, 0.0, -0.06)
	if r._once("free", s >= S_FREE):
		r.rv += Vector3(-0.08, 0.0, 0.05)        # the gun lighter by the magazine
	if r._once("slam", s >= S_SEAT):
		r._slam(m, Vector3(1.0, -0.25, 0.4))
	if r._once("tug", s >= S_TUG):
		r.rv += Vector3(-0.3, 0.0, 0.0)
	if empty and r._once("slap", s >= S_SLAP):
		r.rv += Vector3(0.0, -0.2, -0.35)        # the palm drives the receiver right
	# ---- sounds, each on its contact frame
	_snd(r, "release", s, S_PRESS, 0.0, -6.0)
	_snd(r, "out", s, S_FREE + 0.12, 0.0765, -4.0)
	_snd(r, "pouch", s, S_POUCH, 0.0, -9.0, false)
	_snd(r, "in", s, S_SEAT, 0.072, -1.0)
	if empty:
		_snd(r, "slap", s, S_SLAP, 0.0, 0.0)
		_snd(r, "pat", s, end - 0.12, 0.0, -10.0, false)
	else:
		_snd(r, "pat", s, end - 0.08, 0.0, -10.0, false)
	return [dp, dr]


## The right index finger: off the trigger, stretched forward and up onto the release
## button (the hand rolled a little forward on the grip to reach it), pressed, then laid
## straight along the receiver until the end.
static func _trigger_finger(r, m: Dictionary, rh: Node3D, s: float, end: float) -> void:
	var sk: Skeleton3D = rh.get_meta("hand_skel")
	var reach: float = r._kf1(s, [[S_OFF, 0.0], [S_PRESS - 0.03, 1.0], [S_FREE + 0.1, 1.0], [S_FREE + 0.2, 0.0]])
	var off: float = r._kf1(s, [[0.0, 0.0], [S_OFF + 0.05, 1.0], [end - 0.2, 1.0], [end - 0.06, 0.0]])
	var rr: Transform3D = m["rh_rest"]
	rh.transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.1, 0.0) * reach) * rr.basis, rr.origin + Vector3(0.0, 0.0, -0.016) * reach)
	WM.digit(sk, 2, lerpf(-0.35 * off, -0.2, reach), 1.0, 0.6 * reach)


## The old mag as one falling body (in the world's materials, not the viewmodel's).
static func _drop(mag: Node3D, vel: Vector3, spin: Vector3) -> RigidBody3D:
	var mi: MeshInstance3D = null
	for c in mag.get_children():
		if c is MeshInstance3D:
			mi = c
			break
	if mi == null:
		return null
	var mat = mi.material_override
	if mat is ShaderMaterial:
		mat = (mat as ShaderMaterial).duplicate()
		(mat as ShaderMaterial).set_shader_parameter("viewmodel", false)
	var size: Vector3 = mag.get_meta("size", Vector3(0.0254, 0.185, 0.067))
	var gx := mi.global_transform
	var gb := gx.basis.orthonormalized()
	var c := Vector3(0.0, -0.03, -0.006)          # the mag's middle, from the well's mouth (mesh space)
	var rb := Fx.debris(mi.mesh, mat, Transform3D(gb, gx * c), size, vel, spin, 10.0, 0.12)
	if rb != null:
		for kid in rb.get_children():
			if kid is MeshInstance3D:
				(kid as MeshInstance3D).position = -c
	return rb


static func reset(r, m: Dictionary) -> void:
	var bc = m.get("bolt_catch")
	if bc is Node3D:
		(bc as Node3D).set_meta("manual", false)
	var mr = m.get("mag_release")
	if mr is Node3D and m.has("mr_rest"):
		(mr as Node3D).position.x = float(m["mr_rest"])
	(m["mag"] as Node3D).visible = true
	var rh = m.get("rh")
	if rh is Node3D and (rh as Node3D).has_meta("hand_skel"):
		WM.digit((rh as Node3D).get_meta("hand_skel"), 2, 0.0, 0.0)
