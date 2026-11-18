## The AK-12's reload (scripts/guns/ak.gd builds the gun, tools/blender/ak12.py the model).
##
## The real procedure (the serial 6P70 keeps the Kalashnikov manual of arms):
##   - the 30-round magazine hooks at the FRONT: its front lug goes into a recess in the front
##     trunnion, then the mag is rocked back until its rear lug snaps over the spring catch on
##     the paddle in front of the trigger guard ("insert forward lip of magazine into well
##     first", US Army AK-47 operator's manual). To take it out the paddle is pushed FORWARD
##     and the mag rotated bottom-forward about the front lug: it never drops straight down;
##   - the serial AK-12 has no bolt catch and no last-round hold-open (dropped from the
##     2012-15 prototypes: ru.wikipedia "AK-12", mgewehr.wordpress.com 2018 AK-12/AK-15,
##     Kalashnikov Concern spec table), so after the last shot the carrier is forward on an
##     empty chamber and an empty reload ends with a full rack of the right-side charging
##     handle (fixed to the carrier): pulled all the way to the rear stop and let go, never
##     ridden home. With a round chambered there is no rack (it would throw out a live round);
##   - the speed reload is the "mag strike" (Travis Haley / Haley Strategic, gunmagwarehouse
##     and offgridweb write-ups, Lucky Gunner "How to use an AK"): the fresh mag's front edge
##     pushes the paddle forward and in the same sweep shoves the old mag forward, so it
##     swings out about its front lug and falls; the fresh one is then hooked and rocked in;
##   - the rack, empty: the right hand leaves the grip, takes the knob on the right of the
##     receiver and pulls it to the stop while the left hand keeps hold of the seated mag (the
##     Russian army way, overhand on the right side; the research's underhand rack would keep
##     the hand on the far side of the gun from the camera);
##   - a practised shooter needs about 2.9 s empty and 2.1 s for a tactical swap; compressed
##     here in the draw and the return, never in the strike, the rock or the rack.
## Sources: the research brief and ak.json (scratchpad me/research), the pages above (seen
## through search summaries); the carrier's stroke (100 mm) from the 5.45x39 round's 57 mm
## length, which the bolt face has to clear behind the magazine, and the model's port.
##
## Lengths: the stat is 2.4 s. Partial 2.15 s (-10%: the same moves, no rack); empty 2.65 s
## (+10%: the rack added). Both scale with the stat. Beats, in seconds:
##   0.00-0.32  break off: a small lift, then into the workspace: the gun in toward the
##              middle and up, rolled (top to the right) so the well faces the left hand,
##              turning about the firing grip; the trigger finger comes off onto the frame.
##   0.02-0.40  the left hand off the handguard, down to the pouch (off screen): "pouch" 0.38.
##   0.40-0.74  the fresh mag drawn, its nose leading, up behind the old one (the palm on its
##              left side, the fingers round its front spine).
##   0.74-0.78  its nose pushes the paddle forward (0.3 rad): "release".
##   0.78-0.86  the strike: it shoves the old mag's back; the old one swings bottom-forward
##              about its front lug to 0.42 rad, the fresh one riding flat against it: "out",
##              a kick through the gun.
##   0.86       the old mag unhooks and falls (a body in the world, thrown down and forward,
##              tumbling); it lands 0.47 s later ("land", or "landfull" with rounds in it,
##              where it lies). The paddle has snapped back.
##   0.86-1.13  the fresh mag up and forward, tilted nose-forward, its front lug into the
##              recess (1.13).
##   1.13-1.30  a breath of anticipation, then rocked back hard; its rear lug cams the paddle
##              forward over the last few degrees and it snaps over: SEAT 1.30 ("in", timed so
##              its clack lands here), the gun kicks up.
##   1.30-1.42  the tug: down 2 mm, the gun jolts.
##   partial:   1.42-1.78 the left hand from the mag back onto the handguard ("pat" 1.78);
##              the gun back to aim 1.48-2.08. End 2.15.
##   empty:     1.34-1.62 the right hand off the grip, out round the trigger guard and forward,
##              the wrist turning palm-in, index and middle fingers hooking the knob's front;
##              the gun rolled the other way (top to the left) so the handle comes up to the
##              eye (1.36-1.58); the left hand holds the seated mag throughout.
##              1.62-1.76 the full pull, 100 mm to the rear stop ("pull": the bolt unlocking,
##              the carrier grinding back, the stop's knock); 1.78 let go, the fingers flick
##              open; 1.82 the carrier slams home ("home", the loudest), the gun jolts.
##              1.78-2.12 the right hand back to the grip; 1.90-2.26 the left hand from the mag
##              to the handguard ("pat" 2.26); the gun back to aim 1.95-2.58. End 2.65.
## Sounds (audio/reload/ak_*.ogg): release, out, in from audio/reloads.py; pouch, land,
## landfull, pull, home, pat from audio/reload_ak.py (the rack split in two so each half
## lands on its own contact frame).
## Moves (reset() puts back what the rig doesn't): the old mag (the rig's "mag", rotated about
## its lug, dropped, shown again at the seat), a copy of it as the fresh mag ("ak_fresh" in the
## model, made once, hidden), the paddle ("mag_catch"), the carrier (bolt_hold; its node is put
## home in case the rack is cut), both hands and their fingers (the rig).

const WM = preload("res://scripts/weapon_models.gd")

const T_PART := 2.15            # the designed lengths (s); the timeline below is in these seconds
const T_EMPTY := 2.65
const STAT := 2.4               # the stat these were designed against (DEFS "reload")
const STROKE := 0.1             # the carrier's full stroke (m)
const CATCH_PRESS := 0.3        # rad: the paddle pushed forward (the builder's catch_press)
const GRIP_R := Vector3(0.0, -0.06, 0.084)   # the firing grip (the gun pivots about it)

const S_GRAB := 0.46            # the fresh mag out of the pouch
const S_PADDLE := 0.74          # the fresh mag's nose meets the paddle's tip
const S_SHOVE := 0.78           # ... paddle pushed, the nose on the old mag's back
const S_DROP := 0.86            # the old mag swept out, unhooked: it falls
const S_HOOK := 1.13            # the fresh mag's front lug in its recess
const S_SEAT := 1.30            # rocked back onto the catch: the clack
const S_TUG := 1.36
const S_RACK := 1.62            # empty: the handle hooked, the pull starts
const S_STOP := 1.76            # ... the carrier on its rear stop
const S_LET := 1.78             # ... let go
const S_HOME := 1.82            # ... slammed home
const OLD_OUT := 0.42           # rad: the old mag's swing about its front lug before it unhooks

# the fresh mag's nose against the old mag's back (old mag space: its rear face 55 mm down,
# where the paddle's tip is), turned a touch less than it so their faces meet flat
const NOSE := Vector3(0.0, -0.055, 0.067)
const NOSE_TILT := -0.03
const PADDLE_GAP := 0.016       # the paddle tip's way behind the old mag's back

# the support hand round a magazine (mag space): the palm on its left side, the fingers round
# its front onto the right side, the thumb round its back; HAND_MAG turns the hold onto it
const GRIP_M := Vector3(0.022, -0.115, -0.005)
const HAND_MAG := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
const MAG_CURL := [0.3, 0.7, 0.7, 0.7, 0.7]
# the firing hand on the charging handle's knob (from the handle's origin): turned palm-in
# about its forearm and cocked, the index and middle fingers hooked round the knob's front
const KNOB := Vector3(0.028, -0.002, 0.004)
const KNOB_TURN := 1.57
const KNOB_PITCH := 0.6
const KNOB_CURL := [0.2, 0.9, 0.7, 0.3, 0.2]


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / STAT)


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["left"] = int(r.mags[r.cur])
	_fresh(m).visible = false


## The fresh magazine: a copy of the gun's own, made once, hidden when not in the hand.
static func _fresh(m: Dictionary) -> Node3D:
	var f = m.get("ak_fresh")
	if f == null or not is_instance_valid(f):
		var mag: Node3D = m["mag"]
		f = mag.duplicate()
		(m["root"] as Node3D).add_child(f)
		m["ak_fresh"] = f
	return f


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`
## (`jolt` false: just the sound, no kick of the view: cloth, the ground).
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + ev + str(s_hit), s * k >= s_hit * k - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_ak_" + ev, vol, 0.04)


## The gun turns about the firing grip, not its own origin: the offset that keeps the grip put.
static func _pivot(d: Dictionary, dr: Vector3) -> Vector3:
	var a: Vector3 = d["rot"]
	var g := GRIP_R * 0.72
	return Basis.from_euler(a) * g - Basis.from_euler(a + dr) * g


## A magazine at its lug position `off` (from the seated one's) tilted `tilt` (rad about X,
## + the bottom forward), in gun space.
static func _mag_at(rest: Transform3D, off: Vector3, tilt: float) -> Transform3D:
	return Transform3D(rest.basis * Basis(Vector3.RIGHT, tilt), rest.origin + off)


## The old mag's swing about its front lug: swept forward by the fresh one.
static func _old_tilt(s: float, r) -> float:
	return r._kf1(s, [[S_SHOVE, 0.0], [S_DROP, OLD_OUT]])


## The fresh mag at design second s (gun space).
static func _fresh_xf(s: float, r, rest: Transform3D) -> Transform3D:
	var nose := Transform3D(Basis(Vector3.RIGHT, NOSE_TILT), NOSE)
	if s < S_PADDLE:
		# up from the pouch, nose first, to just behind the paddle's tip
		var at := Vector3(0.0, NOSE.y, NOSE.z + PADDLE_GAP)
		var off: Vector3 = r._kf(s, [[0.40, Vector3(0.0, -0.26, 0.17)], [0.6, Vector3(0.0, -0.12, 0.12)], [0.68, at + Vector3(0.0, -0.012, 0.02)], [S_PADDLE, at]])
		var tl: float = r._kf1(s, [[0.40, 0.7], [0.6, 0.15], [S_PADDLE, NOSE_TILT]])
		return _mag_at(rest, off, tl)
	if s < S_DROP:
		# against the paddle, then the old mag's back: riding it as it swings out
		var gap: float = r._kf1(s, [[S_PADDLE, PADDLE_GAP], [S_SHOVE, 0.0]])
		var old := _mag_at(rest, Vector3.ZERO, _old_tilt(s, r))
		return old * Transform3D(nose.basis, nose.origin + Vector3(0.0, 0.0, gap))
	# the old one gone: up and forward, the front lug hooked into its recess, rocked back
	var d0 := _mag_at(rest, Vector3.ZERO, OLD_OUT) * nose
	var off0: Vector3 = d0.origin - rest.origin
	var off: Vector3 = r._kf(s, [[S_DROP, off0], [0.98, Vector3(0.0, -0.035, 0.02)], [1.07, Vector3(0.0, -0.008, 0.006)], [S_HOOK, Vector3.ZERO]])
	var tl: float = r._kf1(s, [[S_DROP, OLD_OUT + NOSE_TILT], [1.07, 0.35], [S_HOOK, 0.33], [1.17, 0.345], [1.27, 0.05], [S_SEAT, 0.0]])
	return _mag_at(rest, off, tl)


## A basis for the support hand in the gun's space, as the euler _hand() takes (from its hold).
static func _lrot(m: Dictionary, g: Basis) -> Vector3:
	var rb: Basis = (m["lh_rest"] as Transform3D).basis.orthonormalized()
	return (rb.inverse() * g.orthonormalized()).get_euler()


## The hand's grip on a mag tilted `tilt`, blended (0..1) back to its own hold.
static func _mag_hand(tilt: float, back: float) -> Basis:
	var g := Basis(Vector3.RIGHT, tilt) * HAND_MAG
	if back <= 0.0:
		return g
	return Basis(Quaternion(g.orthonormalized()).slerp(Quaternion.IDENTITY, clampf(back, 0.0, 1.0)))


## The fingers: closed round something (`grip` 0..1 of `curls`, per digit) or loosened
## (`opn` 0..1); either way set every frame.
static func _fingers(r, hand: Node3D, opn: float, grip: float, curls: Array) -> void:
	if hand == null or not hand.has_meta("hand_skel"):
		return
	hand.set_meta("open_w", -1.0)
	if grip > 0.001:
		var sk: Skeleton3D = hand.get_meta("hand_skel")
		for f in 5:
			WM.digit(sk, f + 1, float(curls[f]), grip)
	else:
		r._hand_open(hand, opn)


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var empty: bool = r.reload_empty
	var s: float = t * _design(r)
	# ---- the gun (camera space)
	var w_p := Vector3(-0.06, 0.045, 0.02)          # the workspace: in, toward the middle
	var w_r := Vector3(-0.02, 0.3, -0.5)          # muzzle a touch low, rolled so the well faces the left hand
	var dp: Vector3
	var dr: Vector3
	if not empty:
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.32, w_p], [S_DROP, w_p + Vector3(0.0, 0.0, 0.004)],
			[S_SEAT, w_p + Vector3(0.0, 0.006, 0.0)], [1.48, w_p], [2.08, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.32, w_r], [0.9, w_r + Vector3(0.02, 0.0, -0.03)],
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [1.48, w_r], [2.08, Vector3.ZERO]])
	else:
		var k_p := Vector3(-0.03, 0.03, 0.0)     # the rack: rolled back the other way, the handle up to the eye
		var k_r := Vector3(0.05, 0.1, 0.42)
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.32, w_p], [S_DROP, w_p + Vector3(0.0, 0.0, 0.004)],
			[S_SEAT, w_p + Vector3(0.0, 0.006, 0.0)], [1.38, w_p], [1.58, k_p], [S_STOP, k_p + Vector3(0.0, 0.0, 0.008)],
			[1.95, k_p], [2.58, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.32, w_r], [0.9, w_r + Vector3(0.02, 0.0, -0.03)],
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [1.36, w_r], [1.58, k_r], [S_LET, k_r + Vector3(-0.03, 0.0, 0.0)],
			[1.95, k_r], [2.58, Vector3.ZERO]])
	r._pose_r = dr
	dp += _pivot(d, dr)
	# ---- the magazines
	var mag: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var fresh := _fresh(m)
	if s < S_DROP:
		mag.transform = _mag_at(rest, Vector3.ZERO, _old_tilt(s, r))
		mag.visible = true
	elif s < S_SEAT:
		mag.visible = false
	else:
		var tug: Vector3 = r._kf(s, [[S_SEAT + 0.02, Vector3.ZERO], [S_TUG, Vector3(0.0, -0.0018, 0.0006)], [1.41, Vector3.ZERO]])
		mag.transform = Transform3D(rest.basis, rest.origin + tug)
		mag.visible = true
	var fx := _fresh_xf(s, r, rest)
	var ftilt: float = (rest.basis.inverse() * fx.basis).get_euler().x
	fresh.transform = fx
	fresh.visible = s >= 0.40 and s < S_SEAT
	# ---- the paddle: pushed forward by the fresh mag's nose and held while it sweeps the old
	# one out, snapped back; cammed forward again by the fresh one's rear lug just before it locks
	var mc: Node3D = m.get("mag_catch")
	if mc != null:
		var pa := 0.0
		if s < 0.95:
			pa = r._kf1(s, [[S_PADDLE, 0.0], [S_SHOVE, CATCH_PRESS], [0.82, CATCH_PRESS], [0.85, 0.0]])
		elif s < S_SEAT:
			pa = CATCH_PRESS * 0.8 * clampf(1.0 - ftilt / 0.09, 0.0, 1.0)
		mc.rotation = Vector3(pa, 0.0, 0.0)
	# ---- the support hand: to the pouch, back with the fresh mag (it holds it from there to
	# the tug, and on an empty through the rack), then onto the handguard
	var lh: Node3D = m["lh"]
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var seated := Transform3D(rest.basis, mag.transform.origin) if s >= S_SEAT else fx
	var hp := rest_h
	var hr := Vector3.ZERO
	var opn := 0.0
	var grip := 0.0
	var let_go := 1.42 if not empty else 1.9
	if s < 0.40:
		hp = r._kf(s, [[0.02, rest_h], [0.1, rest_h + Vector3(-0.01, -0.035, 0.04)], [0.36, r.POUCH]])
		opn = r._kf1(s, [[0.02, 0.0], [0.1, 0.5], [0.3, 0.7]])
		hr = r._kf(s, [[0.06, Vector3.ZERO], [0.3, Vector3(-0.5, 0.2, 0.3)]])
	elif s < let_go:
		hp = seated * GRIP_M
		hr = _lrot(m, _mag_hand(ftilt if s < S_SEAT else 0.0, 0.0))
		grip = r._kf1(s, [[0.40, 0.3], [S_GRAB, 1.0]])
	else:
		var g2 := rest * GRIP_M
		var back := let_go + 0.36
		hp = r._kf(s, [[let_go, g2], [let_go + 0.1, g2 + Vector3(-0.012, 0.0, -0.05)], [back - 0.06, rest_h + Vector3(0.0, -0.012, 0.004)], [back, rest_h]])
		hr = _lrot(m, _mag_hand(0.0, r._kf1(s, [[let_go, 0.0], [back - 0.06, 1.0]])))
		grip = r._kf1(s, [[let_go, 1.0], [let_go + 0.04, 0.0]])
		opn = r._kf1(s, [[let_go + 0.03, 0.0], [let_go + 0.12, 0.45], [back - 0.06, 0.25], [back, 0.0]])
	r._hand(m, hp, hr)
	_fingers(r, lh, opn, grip, MAG_CURL)
	# ---- the firing hand: the trigger finger off the trigger, straight along the receiver; on
	# an empty, off the grip to the charging handle, a full pull to the rear stop, let go
	var rh: Node3D = m.get("rh")
	if rh != null:
		var rr: Transform3D = m["rh_rest"]
		var rp := rr.origin
		var turn := 0.0
		var hook := 0.0
		var ropn := 0.0
		if empty and s > 1.34 and s < 2.12:
			var kn: Vector3 = (m["bolt_rest"] as Vector3) + KNOB
			var pull := Vector3(0.0, 0.0, STROKE)
			rp = r._kf(s, [[1.34, rr.origin], [1.43, rr.origin + Vector3(0.06, 0.03, -0.04)], [1.56, kn + Vector3(0.012, 0.012, -0.014)], [S_RACK, kn],
				[S_STOP, kn + pull], [S_LET, kn + pull], [S_LET + 0.05, kn + pull + Vector3(0.025, 0.015, 0.015)], [2.0, rr.origin + Vector3(0.03, 0.03, 0.0)], [2.12, rr.origin]])
			turn = r._kf1(s, [[1.34, 0.0], [1.48, KNOB_TURN], [S_LET, KNOB_TURN], [2.06, 0.0]])
			ropn = r._kf1(s, [[1.34, 0.0], [1.42, 0.35], [1.54, 0.25], [S_RACK - 0.02, 0.0], [S_LET, 0.0], [S_LET + 0.04, 0.6], [2.02, 0.25], [2.12, 0.0]])
			hook = r._kf1(s, [[1.55, 0.0], [S_RACK, 1.0], [S_LET, 1.0], [S_LET + 0.03, 0.0]])
			# the carrier: drawn back by the hand to its rear stop, let go: it flies home on its spring
			if s >= S_RACK and s < S_HOME:
				r.bolt_hold = r._kf1(s, [[S_RACK, 0.0], [S_STOP, STROKE], [S_LET, STROKE], [S_HOME, 0.0]])
		# (placed on the gun like its hold: on the grip it turns with the gun; the turn is
		# about the forearm's own axis, so the wrist rolls and the arm stays put)
		var fa: Vector3 = (rr.basis * (rh.get_meta("elbow", Vector3(0.12, -0.05, 0.36)) as Vector3)).normalized()
		rh.transform = Transform3D(Basis(Vector3.RIGHT, KNOB_PITCH * turn / KNOB_TURN) * Basis(fa, turn) * rr.basis, rp)
		_fingers(r, rh, ropn, hook, KNOB_CURL)
		var off: float = r._kf1(s, [[0.0, 0.0], [0.12, 1.0], [_design(r) - 0.25, 1.0], [_design(r) - 0.08, 0.0]])
		if hook <= 0.001 and ropn <= 0.001 and off > 0.001 and rh.has_meta("hand_skel"):
			WM.digit(rh.get_meta("hand_skel"), 2, -0.35, off)
	if r._once("home", empty and s >= S_HOME):
		r.bolt = 0.0
		r.bolt_v = 0.0
		r.rv += Vector3(0.5, -0.15, 0.3)
	# ---- the old mag falls away
	if r._once("drop", s >= S_DROP):
		var gb := root.global_basis.orthonormalized()
		var vel: Vector3 = r.player.velocity + gb * Vector3(0.0, -0.6, -0.6)
		r.reload_ev["drop_rb"] = _drop(mag, vel, gb * Vector3(6.0, 0.0, 0.0))
		r.rv += Vector3(0.15, 0.0, 0.1)
	if r._once("land", s >= S_DROP + 0.47):
		var rb = r.reload_ev.get("drop_rb")
		if rb != null and is_instance_valid(rb):
			Sfx.play3d("r_ak_land" if int(r.reload_ev.get("left", 0)) == 0 else "r_ak_landfull", (rb as Node3D).global_position, -4.0)
	# ---- impacts
	if r._once("strike", s >= S_SHOVE):
		r.rv += Vector3(0.0, -0.15, -0.25)
	if r._once("slam", s >= S_SEAT):
		r._slam(m, Vector3(1.1, -0.3, 0.5))
	if r._once("tug", s >= S_TUG):
		r.rv += Vector3(-0.3, 0.0, 0.0)
	if r._once("stop", empty and s >= S_STOP):
		r.rv += Vector3(-0.2, 0.0, -0.15)
	# ---- sounds, each on its contact frame
	_snd(r, "pouch", s, 0.38, 0.0, -8.0, false)
	_snd(r, "release", s, S_PADDLE + 0.01, 0.0, -6.0)
	_snd(r, "out", s, S_SHOVE, 0.0, -3.0)
	_snd(r, "in", s, S_SEAT, 0.17, -1.0)
	if empty:
		_snd(r, "pull", s, S_RACK, 0.0, -3.0)
		_snd(r, "home", s, S_HOME, 0.03, -1.0)
		_snd(r, "pat", s, 2.26, 0.0, -9.0, false)
	else:
		_snd(r, "pat", s, 1.78, 0.0, -9.0, false)
	return [dp, dr]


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
	var size: Vector3 = mag.get_meta("size", Vector3(0.027, 0.2, 0.085))
	var gx := mag.global_transform
	var gb := gx.basis.orthonormalized()
	var c := Vector3(0.0, -0.09, 0.012)            # the mag's middle, from its front lug
	var rb := Fx.debris(mi.mesh, mat, Transform3D(gb, gx * c), size, vel, spin, 10.0, 0.3)
	if rb != null:
		for k in rb.get_children():
			if k is MeshInstance3D:
				(k as MeshInstance3D).position = -c
	return rb


static func reset(r, m: Dictionary) -> void:
	var f = m.get("ak_fresh")
	if f != null and is_instance_valid(f):
		(f as Node3D).visible = false
	var mc = m.get("mag_catch")
	if mc is Node3D:
		(mc as Node3D).rotation = Vector3.ZERO
	(m["mag"] as Node3D).visible = true
	(m["bolt"] as Node3D).position = m["bolt_rest"]          # (cut mid-rack: the rig only moves the drawn gun's)
	for k in ["lh", "rh"]:
		var h = m.get(k)
		if h is Node3D:
			(h as Node3D).set_meta("open_w", -1.0)
