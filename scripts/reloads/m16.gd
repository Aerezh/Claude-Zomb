## The M16A1's reload (DEFS "M16A1", model "m16"): the real speed reload of the AR family,
## with the bolt locked open on an empty magazine and the support thumb on the bolt catch.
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
##   4. Empty only: the support hand slides up off the magazine onto the magwell (palm on its
##      left side, fingers round its front) and its THUMB presses the UPPER portion of the
##      bolt catch (Safariland / Athlon: the compact way; the palm-heel slap brought the left
##      forearm back across the gun and through the right hand); the catch's tab drops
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
##   empty:     1.34-1.64 the fingers open off the floorplate, the hand down off it, out to the
##              left in free air, up beside the well and in onto it, the thumb lifted over the
##              catch; 1.68 the PRESS ("slap" in the code and the sound names): the thumb on the
##              catch's upper paddle, the catch rocks in, the carrier released (r_m16_slap); 1.71
##              the carrier home (the gun jolts forward, a little roll); 1.76-1.79 the ring and
##              little fingers (round the magazine's front onto its right face) open in place;
##              1.79-1.89 the hand eased down off the well, the index and middle opened, out to
##              the left; 1.89-2.28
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
const S_SLAP := 1.68            # empty: the support thumb presses the catch's upper paddle
const S_HOME := 1.71            # ... the carrier slammed home
const L_OFF := S_TUG + 0.06     # the support hand lets go of the seated magazine
const W_OFF := S_SLAP + 0.08    # empty: ... and of the magwell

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


## The fresh magazine at design second s: how far below the well's mouth along its axis, its
## tilt (rad about X, + its top toward the back) and a sideways offset (gun space). It comes
## out of the pouch low on the left, rises, tips upright, its back finds the well's back wall,
## and it is driven straight up.
static func _fresh_pose(s: float, r) -> Array:
	var out: float = r._kf1(s, [[S_TAKE, 0.2], [S_TAKE + 0.16, 0.13], [S_ALIGN, WELL + 0.016], [S_ENTER, WELL - 0.004], [S_SEAT - 0.06, 0.022], [S_SEAT, 0.0]])
	var tilt: float = r._kf1(s, [[S_TAKE, 0.6], [S_TAKE + 0.16, 0.25], [S_ALIGN, 0.1], [S_ENTER, 0.05], [S_ENTER + 0.09, 0.0]])
	var side: Vector3 = r._kf(s, [[S_TAKE, Vector3(-0.04, 0.0, 0.07)], [S_TAKE + 0.16, Vector3(-0.02, 0.0, 0.03)], [S_ALIGN, Vector3(0.0, 0.0, 0.004)], [S_ENTER, Vector3.ZERO]])
	return [out, tilt, side]


## The fresh magazine's transform at design second s (gun space).
static func fx_at(r, rest: Transform3D, axis: Vector3, s: float) -> Transform3D:
	var fp := _fresh_pose(s, r)
	return Transform3D(rest.basis * Basis(Vector3.RIGHT, float(fp[1])), rest.origin - axis * float(fp[0]) + (fp[2] as Vector3))


## Pose p moved by v (gun space), its fingers loosened to `opn` (0 the hold .. 1 open) if given.
static func _moved(p: Dictionary, v: Vector3, opn: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if opn >= 0.0:
		var f: Array = (p["f"] as Array).duplicate()
		f[0] = opn
		o["f"] = f
	return o


## On the gunsmith's vertical foregrip (the support hand's hold is the baked "vfg" one) a path's keys
## near the hold become the hand just off the post: let go and taken again in a single frame (the
## fingers uncurled 0.9 rad from round the post, out to its left), never part way; keys within 6 cm
## of the hold become that pose too, so the hand comes and goes from the left, clear of the post.
static func _vfg_snap(m: Dictionary, keys: Array) -> Array:
	if not m.has("lh_main") or (m["lh_main"] as Transform3D).is_equal_approx(m["lh_rest"]):
		return keys
	var rest: Dictionary = keys[0][1] if float(keys[0][1]["hw"]) == 0.0 and (keys[0][1]["f"] as Array).all(func(x): return absf(x) < 0.0001) else keys[keys.size() - 1][1]
	var off := rest.duplicate()
	off["pos"] = (rest["pos"] as Vector3) + Vector3(-0.045, 0.0, 0.0)
	off["f"] = [0.0, -0.2, -0.9, -0.9, -0.9, -0.9, 0.0]
	var out := []
	for i in keys.size():
		var k: Array = keys[i]
		var pd: Dictionary = k[1]
		var near := (pd["pos"] as Vector3).distance_to(rest["pos"]) < 0.06 and float(pd["hw"]) == 0.0
		var is_rest := near and (pd["pos"] as Vector3).distance_to(rest["pos"]) < 0.0005 and (pd["f"] as Array).all(func(x): return absf(x) < 0.0001)
		if is_rest:
			if i > 0:
				out.append([float(k[0]) - 0.002, off])
			out.append(k)
			if i == 0:
				out.append([float(k[0]) + 0.002, off])
		elif near:
			out.append([k[0], off])
		elif float(pd["hw"]) > 0.0 and float(pd["hw"]) < 0.85:
			# (off a magazine: its fingers stay near its own hold, not blended toward the post's)
			var o3 := pd.duplicate()
			o3["hw"] = 0.85
			out.append([k[0], o3])
		elif (pd["pos"] as Vector3).distance_to(rest["pos"]) < 0.1 and float(pd["hw"]) == 0.0:
			# (a little further out to the left: the open fingers pass the post on its left)
			var o2 := pd.duplicate()
			o2["pos"] = (pd["pos"] as Vector3) + Vector3(-0.03, 0.0, 0.0)
			out.append([k[0], o2])
		else:
			out.append(k)
	return out


## The poses `keys` walked at constant speed along their positions' polyline, u 0..1 (no stop at
## the inner keys: the caller eases u once over the whole glide).
static func _glide(r, u: float, keys: Array) -> Dictionary:
	var d := [0.0]
	for i in range(1, keys.size()):
		d.append(float(d[i - 1]) + maxf((keys[i]["pos"] as Vector3).distance_to(keys[i - 1]["pos"]), 0.002))
	var at: float = clampf(u, 0.0, 1.0) * float(d[d.size() - 1])
	for i in range(1, keys.size()):
		if at <= float(d[i]) or i == keys.size() - 1:
			var x: float = (at - float(d[i - 1])) / maxf(float(d[i]) - float(d[i - 1]), 0.0001)
			var o: Dictionary = r.hand_mix(keys[i - 1], keys[i], x)
			# (its grip point on a curve through the keys': no sharp corner at a key)
			var g := func(j: int) -> Vector3:
				var kj: Dictionary = keys[clampi(j, 0, keys.size() - 1)]
				return (kj["pos"] as Vector3) + Basis(kj["q"] as Quaternion) * (kj["off"] as Vector3)
			var p0: Vector3 = g.call(i - 2)
			var p1: Vector3 = g.call(i - 1)
			var p2: Vector3 = g.call(i)
			var p3: Vector3 = g.call(i + 1)
			if i == 1:
				p0 = p1 * 2.0 - p2
			if i == keys.size() - 1:
				p3 = p2 * 2.0 - p1
			# (a cardinal spline, tension 0.5: rounded corners, no bulge back across the hand's way)
			var m1: Vector3 = (p2 - p0) * 0.25
			var m2: Vector3 = (p3 - p1) * 0.25
			var x2 := x * x
			var x3 := x2 * x
			var c: Vector3 = p1 * (2.0 * x3 - 3.0 * x2 + 1.0) + m1 * (x3 - 2.0 * x2 + x) + p2 * (-2.0 * x3 + 3.0 * x2) + m2 * (x3 - x2)
			o["pos"] = c - Basis(o["q"] as Quaternion) * (o["off"] as Vector3)
			return o
	return keys[keys.size() - 1]


## Pose p with no second hold, the fingers opened well off the hold (between two items: free air).
static func _free(p: Dictionary) -> Dictionary:
	var o := p.duplicate()
	o["hold"] = ""
	o["hw"] = 0.0
	o["f"] = [0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	return o


## Pose p with its second hold only `hw` of the way in: the fingers off the magazine.
static func _eased(p: Dictionary, hw: float) -> Dictionary:
	var o := p.duplicate()
	o["hw"] = hw
	return o


## Digit f curled `curl` rad further from where it is now (1, 0.8, 0.6 of it over its joints).
static func _bend(sk: Skeleton3D, f: int, curl: float) -> void:
	if absf(curl) < 0.0005:
		return
	var axes: Dictionary = WM._hand_rig(String(sk.get_meta("side", "l")))["axes"]
	var ks := [1.0, 0.8, 0.6]
	for k in 3:
		var bn := "f%d_%d" % [f, k + 1]
		var bi := sk.find_bone(bn)
		sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion(axes[bn], curl * float(ks[k])))


## Digit f's middle and end joints straightened `a` rad (1, 0.8 of it): its tip lifts off what it
## wraps without the finger swinging about its knuckle (which, round a magazine's or the well's
## front, would sweep it through the item).
static func _unwrap(sk: Skeleton3D, f: int, a: float) -> void:
	if absf(a) < 0.0005:
		return
	var axes: Dictionary = WM._hand_rig(String(sk.get_meta("side", "l")))["axes"]
	for k in [[2, 1.0], [3, 0.8]]:
		var bn := "f%d_%d" % [f, k[0]]
		var bi := sk.find_bone(bn)
		sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion(axes[bn], -a * float(k[1])))


## Where _clear_hand looks (the grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["mag", "body"]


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
		var c_r := w_r                 # (the thumb press needs no extra roll: the forearm stays under the gun)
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
	# ---- the support hand, placed by its palm (the rig's hand toolkit): off the handguard, down to
	# the pouch (off screen) as the gun comes up; the fresh magazine in its baked "mag" hold (the palm
	# under the floorplate, the index finger up its front, the thumb along its left side), up the well
	# and driven home, tugged. Partial: forward under the handguard onto the hold. Empty: up the
	# magazine onto the magwell (its baked "well" hold: the palm on the well's left side, the fingers
	# round its front, the thumb up on the bolt catch's upper paddle), the thumb presses it, the
	# carrier runs home; then forward under the handguard onto the hold.
	var hrest: Dictionary = r.hand_rest(m, "l")
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel") if lh != null and lh.has_meta("hand_skel") else null
	var held: Transform3D = fx if s < S_SEAT else mag.transform
	var p: Dictionary
	if s < S_TAKE:
		var take: Dictionary = r.hand_on(m, "l", fx_at(r, rest, axis, S_TAKE), "mag")
		p = r.hand_path(s, _vfg_snap(m, [[0.02, hrest], [0.09, _moved(hrest, Vector3(-0.02, -0.035, 0.02), 0.5)], [0.22, _moved(hrest, Vector3(-0.08, -0.15, 0.08), 0.7)],
			[S_POUCH, _eased(_moved(take, Vector3(0.0, -0.04, 0.02), 0.6), 0.2)], [S_TAKE, take]]))
	elif s < S_TUG + 0.06:
		p = r.hand_on(m, "l", held, "mag")
	elif not empty:
		# the hand straight down off the floorplate along the magazine (its fingers, round its
		# faces, slide off its bottom), then open, out to the left, forward under the handguard and
		# up onto the hold
		var on2: Dictionary = r.hand_on(m, "l", rest, "mag")
		var head := [[L_OFF, on2], [L_OFF + 0.04, on2], [L_OFF + 0.11, _moved(on2, -axis * 0.032)]]
		p = r.hand_path(s, head + _vfg_snap(m, [[L_OFF + 0.19, _free(_moved(on2, Vector3(-0.035, -0.06, -0.03)))],
			[end - 0.2, _moved(hrest, Vector3(-0.025, -0.045, 0.01), 0.45)], [end - 0.13, _moved(hrest, Vector3(-0.008, -0.014, 0.004), 0.3)], [end - 0.08, hrest]]))
	else:
		var on2: Dictionary = r.hand_on(m, "l", rest, "mag")
		var well: Dictionary = r.hand_on(m, "l", Transform3D.IDENTITY, "well")
		# (the fingers open off the floorplate, the hand down off it, out to the left and up beside
		# the well, then in onto it fingers open; off it the same way: the fingers open, out to the
		# left, then forward under the handguard and up onto the hold)
		var wd := Vector3(-0.005, -0.008, -0.0025)      # (off the well: eased down and forward a touch first)
		var wa := Vector3(-0.009, -0.009, -0.0025)      # (onto it: from a touch further out, the palm clear of the receiver)
		# (floorplate to magwell: one eased glide, never stopping on the way: off the floorplate's
		# corner down and out to the left, up the magazine's left side along its axis, in onto the well)
		if s >= L_OFF + 0.04 and s < S_SLAP - 0.075:
			var u: float = smoothstep(L_OFF + 0.04, S_SLAP - 0.075, s)
			p = _glide(r, u, [on2, _moved(on2, -axis * 0.03),
				_free(_moved(on2, Vector3(-0.055, -0.06, -0.03))),
				_free(_moved(well, Vector3(-0.05, -0.02, 0.0))), _free(_moved(well, Vector3(-0.04, -0.008, 0.0) + wa)), _moved(well, wa)])
		# (onto the well the way it comes off it, reversed: in from the left with the fingers open
		# knuckles first, eased up onto it, and they close round its front in place)
		var head := [[L_OFF, on2], [L_OFF + 0.04, on2], [S_SLAP - 0.075, _moved(well, wa)], [S_SLAP - 0.045, well], [W_OFF + 0.03, well],
			[W_OFF + 0.055, _moved(well, wd)], [W_OFF + 0.085, _moved(well, wd)], [W_OFF + 0.13, _free(_moved(well, Vector3(-0.04, -0.008, 0.0) + wd))]]
		if not (s >= L_OFF + 0.04 and s < S_SLAP - 0.075):
			p = r.hand_path(s, head + _vfg_snap(m, [[W_OFF + 0.2, _moved(hrest, Vector3(-0.03, -0.06, 0.0), 0.5)],
				[end - 0.17, _moved(hrest, Vector3(-0.008, -0.014, 0.004), 0.3)], [end - 0.12, hrest]]))
	# (on the magwell the hand keeps its hold's own forearm: hanging it would turn the hand on
	# the well past what the wrist takes, the fingers into the magazine)
	if empty and s > S_SLAP - 0.2 and s < S_SLAP + 0.15:
		# (faded out onto the well and back in off it, never switched in a frame)
		# (the arm as placed, and as hung: the two blended, node and wrist, so the palm never jumps
		# where the hang's wrist limit moves it)
		r.hand_apply(m, p, false)
		var hk: float = 1.0 - r._kf1(s, [[S_SLAP - 0.2, 0.0], [S_SLAP - 0.12, 1.0], [S_SLAP + 0.085, 1.0], [S_SLAP + 0.15, 0.0]])
		if hk > 0.0 and lh != null and sk != null:
			var hb := sk.find_bone("hand")
			var ta: Transform3D = lh.transform
			var qa: Quaternion = sk.get_bone_pose_rotation(hb)
			r._hang(lh, PI, true, smoothstep(0.003, 0.03, (p["pos"] as Vector3).distance_to(hrest["pos"])))
			var qb: Quaternion = sk.get_bone_pose_rotation(hb)
			lh.transform = ta.interpolate_with(lh.transform, hk)
			var qw := qa.slerp(qb, hk)
			sk.set_bone_pose_rotation(hb, qw)
			sk.set_meta("wrist_turn", qw * (sk.get_meta("wrist_base", qa) as Quaternion).inverse())
	else:
		r.hand_apply(m, p, true)
	if sk != null:
		# letting go of the magazine (and on an empty, of the magwell): the fingers open off it
		# before the hand moves away (off the well, once eased down off it)
		var opn: float = r._kf1(s, [[L_OFF, 0.0], [L_OFF + 0.04, 1.0], [end - 0.2, 1.0], [end - 0.12, 0.0]]) if s > L_OFF else 0.0
		if empty and s > W_OFF:
			opn = r._kf1(s, [[W_OFF + 0.055, 0.0], [W_OFF + 0.085, 1.0]])
		elif empty and s > L_OFF:
			# (open off the floorplate's hold, shut onto the well's: the two never overlap, the glide
			# passes through free air between them)
			opn = r._kf1(s, [[L_OFF, 0.0], [L_OFF + 0.04, 1.0]]) if p["hold"] == "mag" \
				else r._kf1(s, [[S_SLAP - 0.075, 1.0], [S_SLAP - 0.05, 0.0]])
		# (they open knuckles first, the outer joints held round: the fingers swing out off its faces
		# instead of being dragged through them; the ring finger, round the floorplate's corner,
		# hooks its tip in further as it goes; only while the hand is still in a hold: its weight
		# then fades to the next pose's own fingers)
		var o2: float = opn * (float(p["hw"]) if p["hold"] != "" else 0.0)
		var ring_hook: bool = p["hold"] == "mag"
		# (off the magwell the outer joints straighten as the knuckles open: curled further, the ring
		# and little tips, round the magazine's front onto its right face, would press into it)
		# (so they open first, in place, before the hand eases down off the well; the index and middle,
		# round the well's front, open once it has)
		var on_well: bool = p["hold"] == "well"
		var o_rl: float = o2
		if on_well and empty and s > W_OFF:
			o_rl = r._kf1(s, [[W_OFF, 0.0], [W_OFF + 0.03, 1.0]]) * float(p["hw"])
		elif on_well and empty and s < S_SLAP:
			o_rl = r._kf1(s, [[S_SLAP - 0.065, 1.0], [S_SLAP - 0.04, 0.0]]) * float(p["hw"])
		for f in range(2, 6):
			var of: float = o_rl if on_well and f >= 4 else o2
			_bend(sk, f, -(0.6 if f == 4 and ring_hook else 0.8) * of)
			_unwrap(sk, f, (0.3 if f >= 4 else 0.0 if f == 3 else -0.4) * of if on_well else -(1.0 if f == 4 and ring_hook else 0.4) * of)
		if empty and s > S_SLAP - 0.16 and s < S_SLAP + 0.12:
			# the thumb off the paddle as the hand comes up, then pressing it in: the catch drops
			_bend(sk, 1, r._kf1(s, [[S_SLAP - 0.16, 0.0], [S_SLAP - 0.11, -0.2], [S_SLAP - 0.03, -0.1], [S_SLAP, 0.03], [S_SLAP + 0.04, 0.03], [S_SLAP + 0.1, 0.0]]))
		if not (p["pos"] as Vector3).is_equal_approx(hrest["pos"]) or float(p["hw"]) > 0.0:
			# the backstop: nothing of the hand inside the gun or a magazine
			# (the magazine the hand holds by its baked hold is left out once the grip is fully on it)
			# (and none at all on the magwell hold: it is solved on the gun as it stands)
			if not (float(p["hw"]) >= 0.99 and p["hold"] == "well"):
				r._clear_hand(m, "l", ["body"] if float(p["hw"]) >= 0.99 else ["mag", "body"])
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
	# (the hand stays put on the grip, only the finger reaches: turning or sliding the hand would
	# drive the thumb, wrapped round the grip's left side, into the grip)
	rh.transform = rr
	WM.digit(sk, 2, lerpf(-0.35 * off, -0.3, reach), 1.0, 0.6 * reach)
	# the index finger's pad on the button's face (its flesh a pad's depth out from it)
	var mr = m.get("mag_release")
	if mr is Node3D and reach > 0.001:
		r.hand_aim(m, "r", 2, (mr as Node3D).position + Vector3(0.0075, 0.0, 0.0), reach, 0.7)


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
