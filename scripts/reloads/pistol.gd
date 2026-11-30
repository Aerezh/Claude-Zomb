## The P-17's reload (DEFS "P-17 PISTOL", model "pistol"): the Laugo Arms Alien's speed
## reload. The magazine drops free; from slide lock (empty) the slide is released with the
## slide stop.
##
## THE REAL PROCEDURE (right-handed shooter). Sources:
##   - US Army FM 3-23.35, the "rapid reload": the support hand draws the new magazine while
##     the old one is released. The slide is released only if it is locked back: racking a
##     loaded pistol throws out a live round.
##   - The Laugo Alien manuals (Retro, full kit): press the magazine release and the magazine
##     drops out of the frame; insert a magazine until it clicks; "with your shooting hand,
##     either push the slide stop downwards or use the other hand to pull the slide back and
##     release it".
##   - Recoil's review: the top rib is one piece and does not move; only the slide's sides
##     cycle; the barrel is fixed.
##   - Max Michel (guns.com): keep the gun high in the line of sight; no "Glock flip" past
##     about 45 degrees, or the magazine stops falling freely.
##   - Joel Park and Ben Stoeger: the support hand is already on its way to the pouch while
##     the thumb presses the release; the back of the magazine goes into the back of the
##     flared well first, then one push; the palm seats it as its own beat.
##   - Handguns Mag: the index finger along the magazine's front, the base pad in the palm.
##   - Times from the Brian Enos and pistol-forum threads: a practised slide-lock reload
##     takes 1.2-1.6 s.
##   - Details are in the scratchpad research file pistol.json.
## The steps:
##   1. Empty: after the last round the follower has pushed the slide stop up, and the slide
##      stands locked about 45 mm back (the builder's _Stop shows this). The top rail, the
##      sights and the fixed barrel never move.
##   2. The gun comes back toward the chest, high, muzzle downrange. It cants about 20
##      degrees so the well faces the support hand. The trigger finger comes out of the
##      guard and lies straight along the frame. The support hand peels off and goes
##      straight down to the pouch while the shooting thumb drops onto the magazine release
##      (left side, behind the trigger guard) and presses it in. The magazine falls free
##      under its own weight, with no hand on it. It clears the grip in about 0.15 s and
##      lands at your feet.
##   3. The support hand takes the fresh magazine: the base pad in the palm, the fingers
##      round its front, the index finger up its front edge, the bullets forward. It brings
##      it up and sets its back against the back of the well's flared mouth, tips it into
##      line and pushes it in in one motion.
##   4. The fingers come off and the hand drops a finger's width. Then the palm heel drives
##      the base pad home and the catch snaps into its notch (the seat).
##   5. Empty only: the shooting thumb pushes the slide stop DOWN. The slide runs home in
##      about 1-2 frames, strips the top round and chambers it: the loudest sound of the
##      reload. Partial (a round still chambered): no slide work at all.
##   6. The support hand wraps back round the shooting hand, the cant comes out, and the gun
##      goes back out onto the target. The finger goes back to the trigger last.
##
## GAME TIME (balance). The stat is 1.35 s (DEFS "reload"); an upgrade scales both variants.
##   partial  1.20 s (-11 %): release, drop, draw, index, insert, seat, back on target.
##   empty    1.55 s (+15 %): the same, plus the thumb on the slide stop and the slide home.
## Beats, in design seconds. Both variants share them up to the seat.
##   0.00-0.26  The gun comes into the workspace: 9 cm closer, 5.5 higher, 7 toward the middle, canted
##              21 deg, muzzle up 7 deg, turning about the firing grip.
##   0.00-0.30  The support hand comes off the grip and goes down to the pouch (off screen).
##   0.04-0.10  The trigger finger straightens along the frame (the middle finger eased off the
##              guard with it). The shooting thumb comes down over the release, the gun turning a
##              few degrees further in the hand so it reaches without leaving the grip.
##   0.11       The thumb presses it (r_pistol_release).
##   0.12       The magazine falls free. It scrapes out of the mouth (r_pistol_out) and
##              clears the grip about 0.15 s later, then drops as a body. It lands about
##              0.42 s after that (r_pistol_land; r_pistol_landfull for a part-loaded one).
##   0.16-0.28  The thumb goes back up high.
##   0.30       The pouch (r_pistol_pouch).
##   0.36       The fresh magazine comes up in the hand.
##   0.60       Its top is under the well, tipped back onto the back of the mouth.
##   0.66       Into the well (r_pistol_enter).
##   0.76       Pushed in all but the last 16 mm.
##   0.76-0.78  The hand slides straight down the magazine's axis until the fingers are off its
##              bottom, then they open and the palm turns flat under the base pad (0.78-0.82, the
##              wrist straightening), a finger's width under it.
##   0.86       SEAT: the palm heel drives it home (r_pistol_seat; the gun kicks up).
##   partial    0.88-1.12 the hand rebounds off the pad, drops away and comes back round the
##              shooting hand from below-left, fingers open, closing last (r_pistol_grip); the
##              gun is back out by 1.17.
##   empty      0.88-0.99 the thumb goes up over the slide stop's pad. 0.99-1.02 the thumb
##              pushes it DOWN. 1.005 r_pistol_drop: the lever's click, then the slide.
##              1.05 the slide is home and the gun jolts. 0.92-1.32 the hand goes back onto
##              the grip (r_pistol_grip). The gun is back out by 1.52.
## The rig credits the rounds at the seat (r._slam), so a reload cut off after it keeps the
## fresh mag (the slide then runs home). If the reload is cut off on any frame, reset() puts back what this file moves: the slide stop and the top round go back
## to the builder's _Stop (still locked open if the gun is empty), and the release button
## and the magazine are restored. The rig resets the hands and their fingers.

const WM = preload("res://scripts/weapon_models.gd")

const T_PART := 1.2             # the designed lengths (s); the timeline below is in these seconds
const T_EMPTY := 1.55
const STAT := 1.35              # the stat these were designed against (DEFS "reload")
const LOCK := 0.055             # the slide held back by the stop (the rig's slide_lock hold)
const WELL := 0.108             # m along its axis: the magazine's top clear of the grip's mouth
const G := 9.8
const GRIP_R := Vector3(0.0, -0.0339, 0.0352)   # the firing grip (the gun turns about it)

const S_THUMB := 0.04           # the shooting thumb leaves its high hold for the release
const S_PRESS := 0.11           # ... and presses it: the catch lets go
const S_FREE := 0.12            # the magazine starts to fall
const S_POUCH := 0.30           # the support hand at the pouch
const S_TAKE := 0.36            # ... the fresh magazine in the hand, on its way up
const S_ALIGN := 0.60           # its top at the well's mouth, its back on the mouth's back
const S_ENTER := 0.66           # into the well
const S_PUSHED := 0.76          # pushed in all but the last 16 mm
const S_DIP := 0.81             # the fingers off, the palm a finger's width under the base pad
const S_SEAT := 0.86            # the palm heel drives it home: the catch snaps into its notch
const S_STOP := 0.99            # empty: the thumb over the slide stop's pad
const S_DROP := 1.02            # ... has pushed it down: the slide is let go
const S_HOME := 1.05            # ... and is home
const PUSHED := 0.016           # m: how far out the magazine waits for the palm

# The support hand's own frame (its local space as it holds the grip, the "thumbs" hold):
# the way its palm faces and the way its fingers run from the wrist (from the hand's bones),
# and the middle of its palm in that frame (along n, f, n x f). Measured in game: the palm
# lands within 2 mm of where these put it.
const HAND_N := Vector3(0.94, -0.16, -0.29)
const HAND_F := Vector3(-0.317, -0.2, -0.927)
const PALM_H := Vector3(0.018, -0.035, -0.029)
# The fresh magazine in the support hand (mag space; -Z is the bullets' way). The base pad
# is in the palm, which faces up and in. The fingers run forward and up round the front of
# the magazine, the index up its front edge, the thumb on its left side.
const HOLD_N := Vector3(0.6, 0.75, 0.2)
const HOLD_F := Vector3(0.0, 0.55, -0.85)
const HOLD_AT := Vector3(0.0, -0.07, 0.008)
const HOLD_FING := [0.3, -0.1, 0.9, 1.0, 1.0]     # each digit's curl on its hold (thumb .. little)
# ... and the seat: the palm flat under the base pad (its skin on the pad's floor), the fingers
# loose and pointing forward under the trigger guard, the forearm down and back: the heel drives it
const SEAT_SKIN := Vector3(0.0, -0.068, 0.006)
const ARM_SEAT := Vector3(0.05, -0.6, 0.8)      # (camera space, wrist -> elbow)
const SEAT_F := [0.1, 0.1, -0.1, -0.15, -0.25, -0.3, 0.0]   # (the toolkit's fingers: open, thumb .. little, spread)

# The shooting hand's digits, as (curl, spread) on its hold (rad), measured against the
# parts: the thumb's tip over the release button, pressing it, over the slide stop's pad,
# pushing it down; the trigger finger straight along the frame's right side above the guard.
const TH_OVER_REL := Vector3(0.13, 0.15, 0.0)
const TH_PRESS := Vector3(0.17, 0.12, 0.0)
const TH_OVER_STOP := Vector3(0.0, 0.2, 0.0)
const TH_ON_STOP := Vector3(0.04, 0.15, 0.0)
const TH_STOP_DOWN := Vector3(0.08, 0.1, 0.0)
const INDEX_OFF := Vector2(-0.15, 0.0)


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / STAT)


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["left"] = int(r.mags[r.cur])
	var st = m.get("slide_stop")
	if st is Node3D:
		(st as Node3D).set_meta("manual", true)
	var mr = m.get("mag_release")
	if mr is Node3D and not m.has("mr_rest"):
		m["mr_rest"] = (mr as Node3D).position.x          # (reset() has just put it back)


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`.
## `jolt` false: a soft sound that doesn't shake the view.
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + ev, s * k >= s_hit * k - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_pistol_" + ev, vol, 0.04)


## The gun turns about the firing grip, not its own origin: the offset that keeps the grip put.
static func _pivot(d: Dictionary, dr: Vector3) -> Vector3:
	var a: Vector3 = d["rot"]
	var g := GRIP_R * 0.72
	return Basis.from_euler(a) * g - Basis.from_euler(a + dr) * g


## A turn for _hand() that holds the hand at `b` in the gun's own space (w = 1) instead of
## letting the rig counter the gun's turn (w = 0, the forearm hanging toward the body).
static func _att(r, b: Basis, w: float) -> Vector3:
	var counter: Vector3 = r.r - (r.anchor_r - r._pose_r)
	return (Basis.from_euler(counter * w) * b).get_euler()


## The support hand's turn (gun space) that faces its palm along `n` with its fingers along `f`.
static func _turn(n: Vector3, f: Vector3) -> Basis:
	var nd := n.normalized()
	var fd := (f - nd * f.dot(nd)).normalized()
	var hn := HAND_N.normalized()
	var hf := (HAND_F - hn * HAND_F.dot(hn)).normalized()
	var hl := Basis(hn, hf, hn.cross(hf))
	return (Basis(nd, fd, nd.cross(fd)) * hl.transposed()).orthonormalized()


## Where the fist goes so the palm's point `h` (in its n, f, t frame) lands on `target`, turned `b`.
static func _fist_for(b: Basis, h: Vector3, target: Vector3) -> Vector3:
	var nl := HAND_N.normalized()
	var fl := (HAND_F - nl * HAND_F.dot(nl)).normalized()
	return target - b * (nl * h.x + fl * h.y + nl.cross(fl) * h.z)


## The support hand on the magazine at `mx` (gun space), its palm facing `n` and its fingers
## along `f` (mag space), the palm's middle on `at`: its fist and turn.
static func _on_mag(mx: Transform3D, n: Vector3, f: Vector3, at: Vector3) -> Transform3D:
	var b := _turn(mx.basis * n, mx.basis * f)
	return Transform3D(b, _fist_for(b, PALM_H, mx * at))


## The fresh magazine at design second s: how far out of the well along its axis, its tilt
## (rad about X, + its top toward the back), and a sideways offset (gun space). It comes up
## from the pouch low and turned. Its back finds the back of the flared mouth, it tips into
## line, it is pushed in, and it waits 16 mm out for the palm.
static func _fresh(r, s: float) -> Array:
	var out: float = r._kf1(s, [[S_TAKE, 0.3], [S_TAKE + 0.12, 0.2], [S_ALIGN, WELL + 0.006], [S_ENTER, WELL - 0.012],
		[S_PUSHED, PUSHED], [S_SEAT - 0.03, PUSHED], [S_SEAT, 0.0]])
	var tilt: float = r._kf1(s, [[S_TAKE, 0.7], [S_TAKE + 0.12, 0.4], [S_ALIGN, 0.16], [S_ENTER, 0.05], [S_ENTER + 0.05, 0.0]])
	var side: Vector3 = r._kf(s, [[S_TAKE, Vector3(-0.05, 0.0, 0.06)], [S_TAKE + 0.12, Vector3(-0.03, 0.0, 0.03)],
		[S_ALIGN, Vector3(0.0, 0.0, 0.003)], [S_ENTER, Vector3.ZERO]])
	return [out, tilt, side]


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var empty: bool = r.reload_empty
	var s: float = t * _design(r)
	var k: float = r.reload_total / _design(r)      # design seconds -> real seconds
	var end: float = _design(r)
	# ---- the gun (camera space): back and up into the workspace, toward the middle, canted
	# so the well and the left side face the support hand and the eyes. It is held there
	# while the hand fetches and seats, (empty) turned a touch more for the slide stop, then
	# goes back out onto the target. A small dip before the seat, the kick after it.
	var w_p := Vector3(-0.07, 0.055, 0.09)
	var w_r := Vector3(0.12, 0.2, -0.37)
	var p_keys := [[0.0, Vector3.ZERO], [0.04, Vector3(0.0, -0.004, 0.0)], [0.26, w_p], [S_ALIGN, w_p + Vector3(0.0, -0.004, 0.003)],
		[S_SEAT - 0.03, w_p + Vector3(0.0, -0.006, 0.0)], [S_SEAT + 0.04, w_p + Vector3(0.0, 0.004, 0.0)]]
	# (S_THUMB..S_PRESS: the gun shifted a few degrees further in the hand so the thumb reaches the
	# release without leaving the grip)
	var r_keys := [[0.0, Vector3.ZERO], [0.04, Vector3(-0.02, 0.0, 0.03)], [S_PRESS, Vector3(0.025, 0.064, -0.2)], [0.26, w_r], [S_ALIGN, w_r + Vector3(0.03, 0.0, -0.03)],
		[S_SEAT - 0.03, w_r + Vector3(0.0, 0.0, -0.02)], [S_SEAT + 0.05, w_r + Vector3(0.04, 0.0, 0.0)]]
	if not empty:
		p_keys.append([end - 0.03, Vector3.ZERO])
		r_keys.append([end - 0.03, Vector3.ZERO])
	else:
		var c_r := w_r + Vector3(0.0, 0.04, -0.03)      # the left side turned a touch more to the eyes: the stop
		p_keys.append_array([[S_DROP, w_p + Vector3(0.0, 0.002, 0.0)], [S_HOME + 0.06, w_p + Vector3(0.0, 0.0, -0.006)], [end - 0.04, Vector3.ZERO]])
		r_keys.append_array([[S_STOP, c_r], [S_HOME + 0.08, c_r + Vector3(-0.02, 0.0, 0.0)], [end - 0.04, Vector3.ZERO]])
	var dp: Vector3 = r._kf(s, p_keys)
	var dr: Vector3 = r._kf(s, r_keys)
	r._pose_r = dr
	dp += _pivot(d, dr)
	# ---- the magazine release (left side), under the shooting thumb
	var mr = m.get("mag_release")
	var press: float = float(m.get("release_press", 0.0025))
	if mr is Node3D:
		(mr as Node3D).position.x = float(m.get("mr_rest", (mr as Node3D).position.x)) \
			+ press * r._kf1(s, [[S_PRESS - 0.02, 0.0], [S_PRESS, 1.0], [S_FREE + 0.05, 1.0], [S_FREE + 0.09, 0.0]])
	# ---- the slide and its stop: locked back until the thumb pushes the stop down
	var st = m.get("slide_stop")
	var up: float = float(m.get("slide_stop_up", 0.06))
	if st is Node3D:
		var sa := 0.0
		if empty:
			sa = r._kf1(s, [[S_DROP - 0.03, up], [S_DROP, -0.02], [S_DROP + 0.06, -0.02], [S_DROP + 0.1, 0.0]])
		(st as Node3D).rotation.x = sa
	if empty:
		if s < S_DROP:
			r.bolt_hold = LOCK
		elif s < S_HOME:
			r.bolt_hold = LOCK * (1.0 - smoothstep(S_DROP, S_HOME, s))
		if r._once("home", s >= S_HOME):
			r.bolt = 0.0
			r.bolt_v = 0.0
			r.rv += Vector3(0.5, -0.12, 0.3)
			r.pv += Vector3(0.0, 0.0, -0.2)
	# ---- the magazines: the old one falls free, the fresh one comes up from the pouch
	var mag: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var axis := rest.basis.y.normalized()
	var rnd = m.get("top_round")
	var fp := _fresh(r, s)
	var fx := Transform3D(rest.basis * Basis(Vector3.RIGHT, float(fp[1])), rest.origin - axis * float(fp[0]) + (fp[2] as Vector3))
	if s < S_FREE:
		mag.transform = rest
		mag.visible = true
		if rnd is Node3D:
			(rnd as Node3D).visible = int(r.reload_ev["left"]) > 1   # (one left is in the chamber)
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
			r.reload_ev["drop_rb"] = _drop(mag, vel, gb * Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(1.0, 3.0)))
			r.reload_ev["drop_s"] = s
			mag.visible = false
	elif s < S_POUCH:
		mag.visible = false
	else:
		mag.transform = fx
		mag.visible = true
		if rnd is Node3D:
			(rnd as Node3D).visible = true
	# ---- the support hand
	var lh: Node3D = m["lh"]
	if lh != null:
		_support(r, m, s, end, fx, rest)
	# ---- the shooting hand: the thumb on the release, then (empty) on the slide stop; the
	# trigger finger straight along the frame until the gun is back on target
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		_shooting_hand(r, rh, s, end, empty)
	# ---- the old magazine lands at your feet
	if r.reload_ev.has("drop_s") and r._once("land", s >= float(r.reload_ev["drop_s"]) + 0.42 / k):
		var rb = r.reload_ev.get("drop_rb")
		var at: Vector3 = (rb as Node3D).global_position if rb != null and is_instance_valid(rb) else r.player.global_position
		Sfx.play3d("r_pistol_land" if int(r.reload_ev.get("left", 0)) <= 1 else "r_pistol_landfull", at, -6.0)
	# ---- impacts
	if r._once("press", s >= S_PRESS):
		r.rv += Vector3(0.0, 0.0, 0.05)
	if r._once("free", s >= S_FREE):
		r.rv += Vector3(-0.06, 0.0, 0.04)        # the gun lighter by the magazine
	if r._once("enter", s >= S_ENTER):
		r.rv += Vector3(0.12, 0.0, 0.0)
	if r._once("slam", s >= S_SEAT):
		r._slam(m, Vector3(0.9, -0.15, 0.3))
	if empty and r._once("stop", s >= S_DROP - 0.02):
		r.rv += Vector3(-0.05, 0.0, 0.06)        # the thumb pressing down on the left side
	# ---- sounds, each on its contact frame
	_snd(r, "release", s, S_PRESS, 0.0, -6.0)
	_snd(r, "out", s, S_FREE + 0.13, 0.05, -5.0)
	_snd(r, "pouch", s, S_POUCH, 0.0, -10.0, false)
	_snd(r, "enter", s, S_ENTER, 0.0, -5.0, false)
	_snd(r, "seat", s, S_SEAT, 0.0, -1.0)
	if empty:
		_snd(r, "drop", s, S_HOME, 0.045, 0.0)
		_snd(r, "grip", s, 1.3, 0.0, -11.0, false)
	else:
		_snd(r, "grip", s, end - 0.1, 0.0, -11.0, false)
	return [dp, dr]


## The support hand: off the grip to the pouch; the fresh magazine up into the well, base pad in
## the palm and fingers round its front (placed by its palm's measured frame, HAND_N/HAND_F/PALM_H,
## the hold's wrist); then (the core toolkit, the wrist straightened while it works, the hold's bend
## back as it returns) the fingers off and the palm flat under the pad, driving it home; back round
## the shooting hand from below, the fingers open, closing last.
static func _support(r, m: Dictionary, s: float, end: float, fx: Transform3D, rest: Transform3D) -> void:
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var empty: bool = r.reload_empty
	var back0: float = S_SEAT + 0.03
	var back1: float = end - 0.08 if not empty else 1.32
	var axis := rest.basis.y.normalized()
	var fing := [0.0, 0.0, 0.0, 0.0, 0.0]          # each digit's extra curl (thumb .. little)
	if s < S_TAKE:
		# off the grip, down to the pouch (off screen), the fresh magazine gripped
		# (down and out first, so the opening fingers come off the shooting hand's, not up
		# across the gun)
		var take := _on_mag(_take_x(r, rest), HOLD_N, HOLD_F, HOLD_AT)
		var hp: Vector3 = r._kf(s, [[0.0, rest_h], [0.05, rest_h + Vector3(-0.018, -0.035, 0.012)], [0.12, rest_h + Vector3(-0.045, -0.13, 0.05)],
			[S_POUCH - 0.02, take.origin], [S_TAKE, take.origin]])
		var opn: float = r._kf1(s, [[0.0, 0.0], [0.03, 0.05], [0.1, 0.55], [0.24, 0.7], [S_POUCH - 0.02, 0.7], [S_POUCH + 0.02, 0.0]])
		# (held in the gun's own space as it leaves, as it was on the grip: countering the
		# gun's cant from the first frame would swing the fingers up across the slide)
		var want := Basis.IDENTITY.slerp(take.basis, smoothstep(0.06, S_POUCH - 0.02, s))
		var g := smoothstep(S_POUCH - 0.02, S_POUCH + 0.03, s)
		for f in 5:
			fing[f] = float(HOLD_FING[f]) * g
		_place(r, m, hp, want, 1.0, opn, fing)
		return
	if s < S_PUSHED:
		# up and into the well, the base pad in the palm, the index up its front (rolling off the
		# front strap's lower edge as the magazine rises, clear of the shooting hand's fingers)
		var x := _on_mag(fx, HOLD_N, HOLD_F, HOLD_AT)
		var ui := smoothstep(S_ENTER, S_PUSHED - 0.02, s)
		for f in 5:
			fing[f] = float(HOLD_FING[f])
		fing[1] = lerpf(float(HOLD_FING[1]), 0.2, ui)
		fing[2] = lerpf(float(HOLD_FING[2]), 1.2, ui)
		_place(r, m, x.origin, x.basis, 1.0, 0.0, fing)
		return
	var p: Dictionary
	if s < back0:
		# the fingers come off first, the hand drops a finger's width with its palm turning flat
		# under the base pad; the heel drives the pad home
		# (first straight down the magazine's axis, the fingers still round it, until they are off its
		# bottom; then they open and the palm turns flat under the pad)
		var slide: float = 0.028 * smoothstep(S_PUSHED, S_PUSHED + 0.022, s)
		var u := smoothstep(S_PUSHED + 0.022, S_DIP + 0.01, s)
		var uf := smoothstep(S_PUSHED + 0.008, S_PUSHED + 0.024, s)
		var f0 := [0.0, HOLD_FING[0], 0.2, 1.2, HOLD_FING[3], HOLD_FING[4], 0.0]
		var f: Array = []
		for i in 7:
			f.append(lerpf(float(f0[i]), float(SEAT_F[i]), uf))
		f[0] += 0.35 * sin(PI * u)           # (spread open as the hand turns under the pad)
		var x := _on_mag(Transform3D(fx.basis, fx.origin - axis * slide), HOLD_N, HOLD_F, HOLD_AT)
		_place(r, m, x.origin, x.basis, 1.0, f[0], f.slice(1, 6))
		var a: Dictionary = _pose_now(r, m, f)
		var dip: float = r._kf1(s, [[S_PUSHED, 0.0], [S_DIP, 0.014], [S_SEAT - 0.03, 0.002], [S_SEAT, 0.0]])
		var b: Dictionary = _p_seat(r, m, Transform3D(fx.basis, fx.origin - axis * dip), f)
		p = r.hand_mix(a, b, u)
	else:
		# off the base pad (a small rebound), down and out, back round the shooting hand from below
		# with the fingers open, closing last
		var p_rest: Dictionary = r.hand_rest(m, "l")
		var p_s: Dictionary = _p_seat(r, m, rest, SEAT_F)
		p = r.hand_path(s, [[back0, p_s], [back0 + 0.07, _p_with(p_s, Vector3(-0.012, -0.025, 0.008), [0.5, 0, 0, 0, 0, 0, 0], 0.8)],
			[back1 - 0.06, _p_with(p_rest, Vector3(-0.024, -0.012, 0.004), [0.45, 0, 0, 0, 0, 0, 0], 0.3)],
			[back1 - 0.025, _p_with(p_rest, Vector3(-0.01, -0.008, -0.01), [0.25, 0, 0, 0, 0, 0, 0], 0.05)], [back1, p_rest]])
	r.hand_apply(m, p, true)


## The support hand placed the measured-frame way: its fist at `hp` turned `want` (gun space),
## held in the gun's space by `w_att`, the fingers opened `opn` and each digit curled `fing`.
static func _place(r, m: Dictionary, hp: Vector3, want: Basis, w_att: float, opn: float, fing: Array) -> void:
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel") if lh.has_meta("hand_skel") else null
	r._hand(m, hp, _att(r, want, w_att))
	if w_att > 0.0:
		# the rig may have turned the hand about its fist (the forearm toward the body): put
		# the palm back where it was meant to be
		lh.position += (_fist_for(lh.transform.basis, PALM_H, Vector3.ZERO) - _fist_for(want, PALM_H, Vector3.ZERO)) * w_att
	if sk != null:
		var any := false
		for f in 5:
			any = any or absf(float(fing[f])) > 0.001
		if any:
			# the open pose, then each working digit on top (digit() is from the hold)
			WM.hand_open(sk, opn)
			lh.set_meta("open_w", -1.0)
			for f in 5:
				if absf(float(fing[f])) > 0.001:
					WM.digit(sk, f + 1, float(fing[f]))
		else:
			r._hand_open(lh, opn)


## The support hand's pose as it is placed now, in the toolkit's form (its hand bone in gun space,
## the hold's wrist, fingers `f`), to blend from.
static func _pose_now(r, m: Dictionary, f: Array) -> Dictionary:
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	var x: Transform3D = lh.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand"))
	var o: Dictionary = r.hand_rest(m, "l")
	o["q"] = x.basis.orthonormalized().get_rotation_quaternion()
	o["pos"] = x.origin
	o["f"] = f
	return o


## The palm flat under the base pad of the magazine at `mx`, facing up its axis.
static func _p_seat(r, m: Dictionary, mx: Transform3D, f: Array) -> Dictionary:
	return r.hand_pose(m, "l", mx * SEAT_SKIN, "palm", mx.basis.y.normalized(), ARM_SEAT, f, 1.0)


## Pose p moved by `by` (gun space), with fingers `f` and the wrist relaxed `w`.
static func _p_with(p: Dictionary, by: Vector3, f: Array, w: float) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + by
	o["f"] = f
	o["w"] = w
	return o


## Where the fresh magazine is as the hand takes it out of the pouch (gun space).
static func _take_x(r, rest: Transform3D) -> Transform3D:
	var fp := _fresh(r, S_TAKE)
	return Transform3D(rest.basis * Basis(Vector3.RIGHT, float(fp[1])), rest.origin - rest.basis.y.normalized() * float(fp[0]) + (fp[2] as Vector3))


## The shooting hand: the thumb down onto the magazine release and back up high; (empty) the
## thumb out over the slide stop's pad and down; the trigger finger straight along the frame.
static func _shooting_hand(r, rh: Node3D, s: float, end: float, empty: bool) -> void:
	var sk: Skeleton3D = rh.get_meta("hand_skel")
	var keys := [[S_THUMB, Vector3.ZERO], [S_PRESS - 0.035, TH_OVER_REL], [S_PRESS, TH_PRESS], [S_FREE + 0.05, TH_PRESS],
		[S_FREE + 0.17, Vector3.ZERO]]
	if empty:
		keys.append_array([[S_SEAT + 0.03, Vector3.ZERO], [S_STOP, TH_OVER_STOP], [S_DROP - 0.03, TH_ON_STOP], [S_DROP, TH_STOP_DOWN],
			[S_DROP + 0.05, TH_STOP_DOWN], [S_DROP + 0.17, Vector3.ZERO]])
	var th: Vector3 = r._kf(s, keys)
	if th.length() > 0.001:
		WM.digit(sk, 1, th.x, 1.0, th.y)
	else:
		WM.hand_open(sk, 0.0)        # (the thumb exactly as its hold has it)
	# (and the middle finger eased a touch off the trigger guard's left side with it, while the support
	# hand is away: out after the support hand has left, back before it returns)
	var back1: float = end - 0.08 if not empty else 1.32
	var off: float = r._kf1(s, [[0.04, 0.0], [0.1, 1.0], [back1 - 0.1, 1.0], [back1 - 0.04, 0.0]])
	WM.digit(sk, 2, INDEX_OFF.x * off, 1.0, INDEX_OFF.y * off)
	WM.digit(sk, 3, -0.22 * off, 1.0)


## The old magazine as one falling body (in the world's materials, not the viewmodel's).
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
	var size: Vector3 = Vector3(0.03, 0.13, 0.05)
	var gx := mi.global_transform
	var gb := gx.basis.orthonormalized()
	var c := Vector3(0.0, -0.0025, -0.004)        # the middle of its bounds (mesh space)
	var rb := Fx.debris(mi.mesh, mat, Transform3D(gb, gx * c), size, vel, spin, 10.0, 0.25)
	if rb != null:
		for kid in rb.get_children():
			if kid is MeshInstance3D:
				(kid as MeshInstance3D).position = -c
	return rb


static func reset(r, m: Dictionary) -> void:
	# the slide stop and the top round back to the builder's _Stop (which shows them as the
	# slide stands: still locked open on an empty gun)
	var st = m.get("slide_stop")
	var bn: Node3D = m["bolt"]
	var locked: bool = bn.position.z - (m["bolt_rest"] as Vector3).z >= 0.05
	if st is Node3D:
		(st as Node3D).set_meta("manual", false)
		(st as Node3D).rotation.x = float(m.get("slide_stop_up", 0.06)) if locked else 0.0
	var rnd = m.get("top_round")
	if rnd is Node3D:
		(rnd as Node3D).visible = not locked
	var mr = m.get("mag_release")
	if mr is Node3D and m.has("mr_rest"):
		(mr as Node3D).position.x = float(m["mr_rest"])
	(m["mag"] as Node3D).visible = true
