## The PUMP-12's reload (scripts/guns/shotgun.gd builds the gun, tools/blender/pump12.py the model):
## a Remington 870-class pump gun, loaded the way the 870 is, one shell at a time through the loading
## port under the receiver.
##
## The real procedure:
##   - loading the tube (870 operator's guides, the Navy's M870 manual: "turn the gun bottom upward
##     and press the shell against the carrier, then forward fully into the magazine. Make sure the
##     rim snaps past the shell latch"): the shell goes in crimp first, its nose pushing the carrier
##     (hinged at its rear, lying in the loading port) up into the receiver, and the thumb drives it
##     ~65 mm forward until its rim clicks past the latches; the thumb comes out and the carrier
##     springs down. Lucky Gunner: keep the thumb bent so the carrier doesn't pinch it; Pew Pew
##     Tactical / Shooting Illustrated: the support hand takes each shell from a carrier on the
##     belt or the side saddle, palm up, brass toward the thumb, the gun rolled over so the port
##     faces the hand. The firing hand keeps the grip; the pump stays forward (a cocked hammer
##     locks the action), and with a round chambered there is NO pump at the end (it would throw
##     out a live shell);
##   - run dry, the owner's-manual way: the tube first, then the action release (the 870's action
##     bar lock, ahead of the trigger guard on its left, pushed UP: rem870.com, GunsAmerica; it is
##     needed because the rig closed the action on the empty chamber after the last shot, so the
##     hammer is cocked and the action locked), then a full, hard stroke of the pump: back ~95 mm
##     (the feed latch lets the first shell onto the carrier, which lifts it), and home (the bolt
##     chambers it and locks: "chak"). Short strokes jam the gun (rem870.com), so both are full.
##     (The other real way, a shell dropped through the ejection port with the gun rolled port-up,
##     was tried: in this first-person rig that roll put the support forearm across the whole view
##     and hid the port, so the manual's order is used.)
## Sources: the research brief's PUMP-12 section and shotgun.json (scratchpad me/research): the 870
## operator's guide (DOE), the Mossberg 500 manual, Lucky Gunner, Pew Pew Tactical, Shooting
## Illustrated, GunMag Warehouse, Range365, rem870.com (action bar lock, short strokes); checked
## again: the Navy M870 loading wording (tpub.com), the action bar lock ahead of the guard, pushed
## up (rem870.com forum, rem870 assembly/disassembly guides), Wikipedia (an 870 shell not pushed
## past the latch ties the gun up).
##
## Lengths (game balance): partial (a round chambered), as before: 0.30 lead + 0.42 a shell +
## 0.30 tail (6 shells 3.12 s). Run dry: 0.30 + 0.42 a shell + 0.69 for the release and the stroke
## (6 shells 3.51 s, +12.5% on the nominal, about what the rig's own rack after the old reload
## added: it blocked the gun ~0.37 s). The trigger stops it between shells (the rig racks if it
## was run dry and the rack hasn't happened yet).
## Beats (s), both variants:
##   0.00-0.30  the support hand lets go of the pump (it stays forward) and drops to the belt
##              caddy; the gun rolls 63 deg top-right, muzzle up 11 deg, turned in and brought up,
##              so the loading port under the receiver faces the hand and the eye.
##   each shell, from 0.30 + 0.42 i:
##     +0.000-0.025  a shell taken from the caddy (off screen), pinched by its head;
##     +0.025-0.126  up to the port, crimp first, nose up 34 deg; the grip slides to the thumb;
##     +0.126-0.197  the nose into the port ahead of the carrier, which it pushes up (0.35 rad);
##                   the shell levels under it at the tube's mouth; the gun leans into the hand;
##     +0.197-0.294  the thumb drives it 64 mm into the tube; the rim pushes both latches aside
##                   (+0.26) and they snap back behind it (+0.294): COMMIT (+1) at +0.234, the
##                   "shell" sound's latch click (0.06 s into it) on the snap;
##     +0.294-0.32   the thumb out; the carrier springs down ("carrier", +0.315);
##     +0.32-0.42    the hand back down to the caddy.
##   partial:   from the last shell's +0.294 the hand goes back onto the pump (fingers closing round
##              it) and the gun rolls back up to aim by the end; no pump.
##   run dry:   last shell's +0.294 .. 0.14 s past its cycle (back_t): the hand onto the pump, the gun
##              up and level, canted a little; back_t-0.10 the right index finger leaves the guard
##              for the release tab; back_t the tab pushed up ("release"); +0.02-0.12 the pump yanked
##              fully back (70 mm in the rig) with the bolt, the feed latch flicking in, the carrier
##              rising with the first shell ("back", its rear-stop knock at +0.12), the gun pulled
##              into the shoulder; +0.15-0.23 driven fully home, the carrier dropping, the lock
##              ("close" at +0.23, the loudest beat, a jolt forward and down): chambered, the
##              rig's rack cancelled; the finger back by +0.5, settled at the end.
## Sounds: shotgun_shell (audio/reloads.py, played by the rig per shell), shotgun_carrier,
## shotgun_release, shotgun_back, shotgun_close (audio/reload_shotgun.py).

const Models = preload("res://scripts/weapon_models.gd")

const LEAD := 0.3         # partial: into the loading position (s)
const PER := 0.42         # one shell into the tube (s)
const TAIL := 0.3         # back onto the pump and up to aim (s)
const RACK_IN := 0.14     # run dry: from the last shell's tail to the hand on the pump (s)
const RACK := 0.55        # run dry: the release, the pump's stroke back and home, the settle (s)
const BACK_HIT := 0.085   # where the rear stop's knock is in "back" (s)
const CLOSE_HIT := 0.075  # where the lock's knock is in "close" (s)
const STROKE := 0.07      # the pump's travel in the rig (m; the real stroke is about 95 mm)
const LIFT := 0.35        # the carrier's lift (rad), from the builder
const LATCH := 0.05       # how far a passing rim pushes a shell latch aside (rad)
const PRESS := -0.25      # the action release pushed up (rad), from the builder

# the gun's pose while loading the tube (camera-space offsets): rolled over to the support hand,
# muzzle up, brought in, so the loading port under the receiver faces the hand and the eye
const TUBE_P := Vector3(-0.045, 0.055, 0.03)
const TUBE_R := Vector3(0.2, 0.26, -1.1)

# where the support hand takes shells from (root space): a belt caddy just below the view
const CADDY := Vector3(-0.07, -0.26, 0.06)


## Real mm (X right, Y up from the bore, Z back from the bolt face) -> the gun's frame (as the builder).
static func _g(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * 0.001, 0.016 + y * 0.001, -0.112 + z * 0.001)


static func length(r, d: Dictionary, empty: bool) -> float:
	var n := maxi(int(r.shell_plan), 1)
	return LEAD + PER * n + (RACK_IN + RACK if empty else TAIL)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["empty"] = r.reload_empty        # (reload_empty is cleared once the rack chambers one)
	r.reload_ev["n"] = maxi(int(r.shell_plan), 1)
	_local_frame(m)


# ---- the support hand

## The support hand's own axes at its hold (its node's space): the way its fingers point (wrist to
## the middle knuckle) and its palm's normal. Cached.
static func _local_frame(m: Dictionary) -> Array:
	var lh: Node3D = m.get("lh")
	if lh == null or not lh.has_meta("hand_skel"):
		return [Vector3(1, 0, 0), Vector3(0, 1, 0)]
	if lh.has_meta("sg_frame"):
		return lh.get_meta("sg_frame")
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	Models.hand_open(sk, 0.0)
	var wr: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("hand")).origin
	var k2: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f2_1")).origin
	var k3: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f3_1")).origin
	var k5: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f5_1")).origin
	var f := (k3 - wr).normalized()
	var n := f.cross(k5 - k2).normalized()
	if n.y < 0.0:
		n = -n
	var out := [f, n]
	lh.set_meta("sg_frame", out)
	return out


static func _frame(f: Vector3, n: Vector3) -> Basis:
	var x := f.normalized()
	var z := x.cross(n).normalized()
	return Basis(x, z.cross(x), z)


## A fingertip (1 thumb, 2 index...) where it is now, in the hand node's space.
static func _tip(m: Dictionary, f: int) -> Vector3:
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	var js: Dictionary = Models._hr_cache["json"]["l"]
	var tp: Array = js["tips"][str(f)]
	var h3: Vector3 = Models._hand_rig("l")["heads"]["f%d_3" % f]
	var g: Transform3D = sk.get_bone_global_pose(sk.find_bone("f%d_3" % f))
	return sk.transform * (g * (Vector3(tp[0], tp[1], tp[2]) - h3))


## The support hand turned so its fingers point along `fw` and its palm faces `nw` (root space),
## its fingers posed, then moved so its `grip` point lands on `at`: "thumb" (the thumb's tip, on a
## shell's head; `pw` blends it toward the pinch), "pinch" (between the thumb and the index tips)
## or "" (the node itself at `at`).
## Turned through the rig's _hand (rot on its hold), so the forearm still hangs toward the body.
static func _hold(r, m: Dictionary, at: Vector3, fw: Vector3, nw: Vector3, open: float, thumb: float, fingers: float, grip: String, pw: float = 0.0) -> void:
	var lh: Node3D = m.get("lh")
	if lh == null:
		return
	var lf: Array = _local_frame(m)
	var want: Basis = _frame(fw, nw) * _frame(lf[0], lf[1]).inverse()
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	var rest_b: Basis = (m["lh_rest"] as Transform3D).basis
	var rot: Vector3 = (rest_b.inverse() * counter * want).get_euler()
	r._hand(m, at, rot)
	_fingers(m, open, thumb, fingers)
	if grip != "" and lh.has_meta("hand_skel"):
		var a: Vector3 = _tip(m, 1)
		if grip == "pinch":
			pw = 1.0
		if pw > 0.0:
			a = a.lerp(a.lerp(_tip(m, 2), 0.5), pw)
		lh.position = at - lh.transform.basis * a


## The support hand's fingers: opened (0 its hold .. 1 open), then the thumb and the fingers
## curled on top (radians past that; negative straightens).
static func _fingers(m: Dictionary, open: float, thumb: float, fingers: float) -> void:
	var lh: Node3D = m.get("lh")
	if lh == null or not lh.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	lh.set_meta("open_w", -1.0)              # (so the rig's _hand_open sets them again next frame)
	Models.hand_open(sk, open)
	if absf(thumb) > 0.001:
		Models.digit(sk, 1, thumb, 1.0)
	if absf(fingers) > 0.001:
		for f in [2, 3, 4, 5]:
			Models.digit(sk, f, fingers, 1.0)


# ---- sounds

## A light contact of this gun's reload (no jolt of the view).
static func _tick(ev: String, vol: float) -> void:
	Sfx.play("r_shotgun_" + ev, vol, 0.04)


## Fire `ev` so its impact, `hit_at` seconds into it, lands at `e_hit` (seconds into the reload).
static func _at(r, ev: String, e: float, e_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	if r._once("snd_" + ev, e >= e_hit - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			_tick(ev, vol)


## The shell prop: its head face at `head`, its axis (head to crimp) along `ax` (root space).
static func _shell(m: Dictionary, head: Vector3, ax: Vector3) -> void:
	var held: Node3D = m["held"]
	var z := -ax.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var b := Basis(x, z.cross(x), z)
	held.transform = Transform3D(b, head - b * Vector3(0, 0, 0.018))
	held.visible = true


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var empty: bool = bool(r.reload_ev.get("empty", false))
	var n: int = int(r.reload_ev.get("n", 1))
	var total: float = r.reload_total
	var tail_t: float = LEAD + PER * n               # the last shell's cycle ends
	var back_t: float = tail_t + RACK_IN if empty else total - 0.03   # the hand back on the pump
	(m["held"] as Node3D).visible = false
	# the gun: rolled over to the support hand while it loads, then back up (to rack it, run dry)
	var w: float = r._kf1(e, [[0.0, 0.0], [LEAD, 1.0], [tail_t, 1.0], [back_t, 0.0]])
	var dp: Vector3 = TUBE_P * w
	var dr: Vector3 = TUBE_R * w
	var lift := 0.0
	if e < LEAD:
		_lead(r, m, e)
	else:
		var c := minf((e - LEAD) / PER, float(n) - 0.0001)
		var i := int(c)
		var u := c - i
		if e >= tail_t:
			u = 1.0 + (e - tail_t) / PER
			i = n - 1
		var res: Array = _tube_cycle(r, m, u, i, i == n - 1, e, tail_t, back_t)
		lift = res[0]
		dp += res[1] * w
		# count the shell in as its rim snaps past the latch (the click is 0.06 s into "shell")
		r._load_shells(d, mini(i + (1 if u >= 0.7 - 0.06 / PER else 0), n), r.reloading)
	if empty:
		var rk: Array = _rack(r, m, e, tail_t, back_t)
		dp += rk[0]
		dr += rk[1]
		lift = maxf(lift, rk[2])
	var carrier: Node3D = m.get("carrier")
	if carrier != null:
		carrier.rotation.x = lift
	r._pose_r = dr
	return [dp, dr]


## Partial: the support hand lets go of the pump (it stays forward: the action is locked) and drops
## to the shells on the belt while the gun rolls over.
static func _lead(r, m: Dictionary, e: float) -> void:
	if m.get("lh") == null:
		return
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var hp: Vector3 = r._kf(e, [[0.02, rest_h], [0.12, rest_h + Vector3(-0.02, -0.06, 0.05)], [LEAD, CADDY]])
	var lf: Array = _local_frame(m)
	var fw: Vector3 = r._kf(e, [[0.04, lf[0]], [LEAD, Vector3(0.2, -0.4, -1.0)]])
	var nw: Vector3 = r._kf(e, [[0.04, lf[1]], [LEAD, Vector3(0.2, 1.0, -0.3)]])
	_hold(r, m, hp, fw, nw, smoothstep(0.02, 0.14, e) * 0.6, 0.0, 0.0, "")


## One shell into the tube through the loading port: u 0..1 through the cycle (past 1: the tail
## after the last). Returns [the carrier's lift, a gun offset].
static func _tube_cycle(r, m: Dictionary, u: float, i: int, last: bool, e: float, tail_t: float, back_t: float) -> Array:
	var lh: Node3D = m.get("lh")
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin if lh != null else Vector3.ZERO
	# the shell's head along the way: up from below, its nose into the port ahead of the carrier,
	# levelled under the lifted carrier, thumbed forward until its rim snaps past the latches
	var mouth := _g(0.0, -29.5, -12.0)
	var level := _g(0.0, -29.5, 52.0)
	var keys_h := [[0.3, _g(-25.0, -118.0, 95.0)], [0.38, _g(0.0, -90.0, 88.0)], [0.47, _g(0.0, -48.0, 68.0)], [0.53, level], [0.7, mouth]]
	var keys_a := [[0.3, 0.6], [0.38, 0.5], [0.47, 0.18], [0.53, 0.0]]
	var lift: float = LIFT * r._kf1(u, [[0.38, 0.0], [0.47, 1.0], [0.72, 1.0], [0.76, 0.0]]) if u < 1.0 else 0.0
	# the hand: palm up behind the shell, the fingers under its hull, the thumb on its head
	var f_cad := Vector3(0.2, -0.4, -1.0)
	var n_cad := Vector3(0.2, 1.0, -0.3)
	var f_up := Vector3(0.0, 0.45, -0.9)
	var n_up := Vector3(0.0, 0.9, 0.45)
	var f_in := Vector3(0.0, 0.05, -1.0)
	var n_in := Vector3(0.1, 1.0, 0.05)
	var held_on := u >= 0.06 and u < 0.7
	if lh != null:
		if u < 0.3:
			var hp: Vector3 = r._kf(u, [[0.0, CADDY], [0.06, CADDY], [0.3, keys_h[0][1]]])
			_hold(r, m, hp, r._kf(u, [[0.06, f_cad], [0.3, f_up]]), r._kf(u, [[0.06, n_cad], [0.3, n_up]]),
				r._kf1(u, [[0.0, 0.6], [0.06, 0.3]]), r._kf1(u, [[0.06, 0.0], [0.3, 0.1]]), r._kf1(u, [[0.0, 0.0], [0.06, 0.6]]), "thumb" if u >= 0.06 else "", 1.0)
		elif u < 0.7:
			_hold(r, m, r._kf(u, keys_h), r._kf(u, [[0.38, f_up], [0.53, f_in]]), r._kf(u, [[0.38, n_up], [0.53, n_in]]),
				0.3, r._kf1(u, [[0.38, 0.1], [0.53, -0.2], [0.7, -0.4]]), r._kf1(u, [[0.38, 0.6], [0.53, 0.3]]), "thumb",
				r._kf1(u, [[0.3, 1.0], [0.47, 0.0]]))
		elif u < 1.0 and not last:
			var hp: Vector3 = r._kf(u, [[0.7, mouth], [0.78, mouth + Vector3(0.0, -0.05, 0.04)], [1.0, CADDY]])
			_hold(r, m, hp, r._kf(u, [[0.7, f_in], [1.0, f_cad]]), r._kf(u, [[0.7, n_in], [1.0, n_cad]]),
				r._kf1(u, [[0.7, 0.3], [0.78, 0.6]]), r._kf1(u, [[0.7, -0.4], [0.8, 0.0]]), r._kf1(u, [[0.7, 0.4], [0.8, 0.0]]), "thumb" if u < 0.78 else "")
		else:
			# the last one in: back onto the pump, the fingers closing round it
			var s: float = tail_t - PER * 0.3          # (u 0.7 of the last cycle)
			var lf: Array = _local_frame(m)
			var hp: Vector3 = r._kf(e, [[s, mouth], [s + 0.05, mouth + Vector3(0.0, -0.05, 0.04)], [back_t - 0.05, rest_h + Vector3(0.0, -0.012, 0.0)], [back_t, rest_h]])
			if e > back_t:
				hp = rest_h + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0))   # on the pump (the rack moves it)
			_hold(r, m, hp, r._kf(e, [[s, f_in], [back_t - 0.05, lf[0]]]), r._kf(e, [[s, n_in], [back_t - 0.05, lf[1]]]),
				r._kf1(e, [[s, 0.3], [s + 0.05, 0.6], [back_t - 0.05, 0.5], [back_t, 0.0]]), r._kf1(e, [[s, -0.4], [s + 0.08, 0.0]]),
				r._kf1(e, [[s, 0.4], [s + 0.08, 0.0]]), "thumb" if e < s + 0.05 else "")
	if held_on:
		if u >= 0.3:
			var tilt: float = r._kf1(u, keys_a)
			_shell(m, r._kf(u, keys_h), Vector3(0.0, sin(tilt), -cos(tilt)))
		elif lh != null:
			# pinched by its head on the way up
			_shell(m, lh.transform * _tip(m, 1).lerp(_tip(m, 2), 0.5), r._kf(u, [[0.06, Vector3(0.0, -0.3, -1.0)], [0.3, Vector3(0.0, sin(0.6), -cos(0.6))]]))
	# the latches: pushed aside by the rim as it passes, snapping back in behind it
	var flick: float = r._kf1(u, [[0.62, 0.0], [0.68, 1.0], [0.7, 0.0]]) if u < 1.0 else 0.0
	var ll: Node3D = m.get("latch_l")
	var lr: Node3D = m.get("latch_r")
	if ll != null and lr != null:
		ll.rotation.y = LATCH * flick
		lr.rotation.y = -LATCH * flick
	# the carrier springs back down once the thumb is out
	if u < 1.0 and r._once("carrier%d" % i, u >= 0.75):
		_tick("carrier", -6.0)
	# the gun leans a touch into the hand as the shell goes up into the port
	var gun := Vector3(0.0, r._kf1(u, [[0.3, 0.0], [0.42, -0.006], [0.6, -0.004], [0.75, 0.0]]) if u < 1.0 else 0.0, 0.0)
	return [lift, gun]


## Run dry: once the tube is loaded, the action release and a full, hard stroke of the pump
## chamber the first shell (the rig would rack it otherwise). [dp, dr, the carrier's lift]; moves
## the pump, the release lever, the feed latch and the firing hand's index finger.
static func _rack(r, m: Dictionary, e: float, tail_t: float, back_t: float) -> Array:
	var k: float = e - back_t                       # (seconds from the hand's grip on the pump)
	# the right index finger leaves the trigger guard for the release's tab, presses it up, comes back
	var reach: float = r._kf1(k, [[-0.1, 0.0], [-0.02, 1.0], [0.06, 1.0], [0.14, 0.35], [0.4, 0.35], [0.5, 0.0]])
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel") and k > -0.12:
		var rsk: Skeleton3D = rh.get_meta("hand_skel")
		Models.hand_open(rsk, 0.0)
		Models.digit(rsk, 2, -0.55 * reach, 1.0)
	var rel: Node3D = m.get("release")
	if rel != null:
		rel.rotation.x = PRESS * r._kf1(k, [[-0.04, 0.0], [0.0, 1.0], [0.05, 1.0], [0.08, 0.0]])
	_at(r, "release", e, back_t, 0.0, -6.0)
	# the pump: yanked fully back, a beat, driven fully home
	var back: float = r._kf1(k, [[0.02, 0.0], [0.12, 1.0], [0.15, 1.0], [0.23, 0.0]])
	if k > 0.0 and k < 0.3:
		r.bolt_hold = STROKE * back
	_at(r, "back", e, back_t + 0.12, BACK_HIT, -2.0)
	_at(r, "close", e, back_t + 0.23, CLOSE_HIT, -1.0)
	if r._once("back_kick", k >= 0.12):
		r.pv += Vector3(0.0, 0.0, 0.1)
		r.rv += Vector3(0.2, 0.0, -0.1)
	if r._once("home", k >= 0.23):
		r.reload_empty = false                   # chambered: no rack at the end
		r.rv += Vector3(-0.45, 0.08, 0.2)
		r.pv += Vector3(0.0, -0.05, -0.12)
	# the carrier rises over the end of the rear stroke (lifting the first shell to the chamber),
	# drops as the bolt comes home; the feed latch lets that shell out of the tube as the bars pass
	var lift: float = LIFT * smoothstep(0.55, 1.0, back) if k < 0.13 else LIFT * smoothstep(0.0, 0.3, back)
	var ll: Node3D = m.get("latch_l")
	if ll != null and k > 0.0:
		ll.rotation.y = -float(m.get("latch_in", 0.06)) * r._kf1(k, [[0.07, 0.0], [0.1, 1.0], [0.16, 1.0], [0.2, 0.0]])
	# the gun: stays up and level for the stroke, pulled into the shoulder, jolted at the lock
	var dp: Vector3 = r._kf(k, [[-0.1, Vector3.ZERO], [0.0, Vector3(-0.015, 0.012, 0.0)], [0.12, Vector3(-0.012, 0.01, 0.012)],
		[0.23, Vector3(-0.015, 0.008, -0.006)], [0.32, Vector3(-0.01, 0.006, 0.0)], [0.55, Vector3.ZERO]])
	var dr: Vector3 = r._kf(k, [[-0.1, Vector3.ZERO], [0.0, Vector3(0.06, 0.06, -0.1)], [0.12, Vector3(0.08, 0.05, -0.08)],
		[0.23, Vector3(0.03, 0.05, -0.08)], [0.32, Vector3(0.04, 0.04, -0.05)], [0.55, Vector3.ZERO]])
	return [dp, dr, lift]


static func reset(r, m: Dictionary) -> void:
	var carrier: Node3D = m.get("carrier")
	if carrier != null:
		carrier.rotation = Vector3.ZERO
	for k in ["latch_l", "latch_r", "release"]:
		var p: Node3D = m.get(k)
		if p != null:
			p.rotation = Vector3.ZERO
	r.bolt = 0.0
	r.bolt_v = 0.0
	var held: Node3D = m.get("held")
	if held != null:
		held.visible = false
		held.transform = Transform3D.IDENTITY
