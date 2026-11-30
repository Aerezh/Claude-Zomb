## The AR-7's reload: the M14 / M1A procedure (the rifle is built on the M14 pattern: a
## ribbed steel magazine hooked onto a front catch and rocked back onto a paddle latch, the
## operating-rod handle on the right running with the bolt, a bolt lock that holds the bolt
## open on an empty magazine).
##
## The real procedure (US Army / Navy M14 text, TPub "Small arms" pp. 88-89 and DTIC
## ADA076829; FM 23-8, 1965 / 1968; Fulton Armory's M14 magazine notes; m14forum and
## milsurps on reloading the M14; USMC DIV-18 rifle reloads for the tug):
##   out:  grasp the magazine, thumb on the latch; squeeze the latch; push the magazine
##         forward and downward off the front catch and take it out (an M14 magazine does not
##         drop free on the latch alone: the hand rocks it out and strips it).
##   in:   put the front of the loaded magazine into the front catch until the catch snaps
##         into engagement, then pull it rearward and upward until the latch locks it (the
##         "rock and lock"); tug it to check. Onto a closed bolt the top round is pushed up
##         against the bolt face, so it takes a firm slap.
##   empty: the follower has tripped the bolt lock and the bolt (and the op-rod handle with
##         it) is held open. The factory M14 lock is no release: the bolt is sent home by
##         pulling the op-rod handle slightly to the rear (the lock drops) and letting it fly,
##         never riding it forward. Here the firing hand does it (the support hand keeps hold of the
##         seated magazine): the study's other accepted way, the support hand over the top, put
##         the left forearm across the whole view.
##   (Research: scratchpad research/rifle.json; the FAL's left-thumb hold-open release was
##   its first choice, but the M14's own way is the handle, and the gun is an M14.)
##
## Lengths: partial 2.0 s (the stat's 2.1 less 5%), empty 2.4 s (+14%: the rack), both
## scaled with the stat. Beats (design seconds; the empty one is the same up to the tug):
##   0.00-0.20  the gun comes in toward the middle and up, rolls top-right (the well to the
##              left hand), the trigger finger comes off; the left hand leaves the handguard
##              (cloth) and wraps the magazine: palm on its left face, fingers round its front
##   0.24-0.27  the thumb squeezes the latch paddle forward (latch click)
##   0.29-0.38  the magazine rocked forward about its front lug, rear down (unhook clack +
##              scrape); the paddle springs back as the rear lug swings clear
##   0.38-0.50  stripped down off the front catch, let go: it falls as a body (lands ~0.45 s
##              later: a hollow clang empty, a dull clunk with rounds left)
##   0.50-0.70  the hand down to the pouch (off screen); the fresh magazine (top rounds
##              showing) comes back tilted rear-low
##   0.90-1.06  its front lug pushed up into the front catch (hook tick)
##   1.06-1.22  rocked back up onto the latch (the rear lug cams the paddle aside, it snaps
##              back): the clack (seat; partial: seathard, a harder slap and kick); the
##              gun bobs up
##   1.30       the tug
##   partial  1.36-1.68 the hand back to the handguard (pat); the gun back by 1.94
##   empty    1.32-1.50 the right hand off the grip up to the op-rod handle (palm in on the
##              receiver's right side, middle and ring fingers hooked ahead of its lug), the
##              gun rolled back the other way (the right side up); the left hand stays on
##              the seated magazine
##            1.50-1.56 drawn back 8 mm past the lock, which drops (pull)
##            1.58  let go: the hand flicks out of the handle's way; 1.605 the bolt and rod
##              slam home (home), a jolt; 1.80 the right hand back on the grip
##            1.62-1.92 the left hand off the mag back to the handguard (pat); the gun back by 2.34
## The bolt never moves in the partial reload. reset() puts back the fresh magazine, the
## latch paddle, the bolt lock, the magazine's rounds and the digits it bends; the rig does
## the hands, the magazine and the bolt (held open again if the reload is cut off empty).

const WM = preload("res://scripts/weapon_models.gd")

const STAT := 2.1               # the stat these were designed against (DEFS "reload")
const T_PART := 2.0             # the designed lengths (s); the timeline below is in these seconds
const T_EMPTY := 2.4
const STROKE := 0.055           # the bolt held open by the bolt lock (the rig's slide-lock hold)
const ROCK := 0.32              # rad about X: the mag rocked forward off / hooked onto the front catch
const GRIP_R := Vector3(0.0, -0.075, 0.07)   # the firing grip (the gun turns about it)

const S_REACH := 0.20           # the support hand round the mag
const S_LATCH := 0.27           # the thumb squeezes the paddle
const S_ROCK := 0.38            # rocked forward off the front catch
const S_DROP := 0.50            # stripped clear and let go
const S_POUCH := 0.70           # the fresh mag out of the pouch
const S_HOOK := 1.06            # its front lug into the front catch
const S_SEAT := 1.22            # rocked back onto the latch: the clack
const S_TUG := 1.30
const S_GRAB := 1.70            # empty: the handle hooked from over the top
const S_PULL := 1.76            # ... drawn back off the bolt lock (it drops)
const S_LET := 1.78             # ... let go
const S_HOME := 1.805           # ... the bolt and op rod slammed home
const OVER := 0.008             # the pull past the bolt lock (m)

# empty: the rack is the support hand's, over the top (the firing hand keeps its grip): its "hook"
# (the inside of the middle and ring fingers' middle joints) over and just in front of the op-rod
# handle's lug (from the bolt node, closed), the palm down on the receiver's top, the forearm back
# down to the left (camera space), the fingers [open, thumb .. little] curled down round its right
# side; RK_BACK it is back on the fore-end
const RK_AT := Vector3(0.03, 0.064, -0.024)
const RK_N := Vector3(0.15, -0.99, 0.0)
const RK_ARM := Vector3(-0.4, -0.75, 0.5)
const RK_F := [0.0, 0.2, 0.6, 1.0, 1.0, 0.9]
const RK_BACK := 2.2
const L_OFF_P := 1.36           # the support hand lets go of the seated mag
const L_OFF_E := 1.36           # (empty: the same, on its way to the rack)
const L_ON := 0.36              # partial: back on the handguard this long after
const MAG_LOOSE := [0.0, 0.0, 0.03, -0.05, 0.1, 0.1]   # rad per digit: the mag hold's fingertips eased off its faces


## Where reload scripts' _clear_hand looks (the grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["mag", "body"]


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / STAT)


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["left"] = int(r.mags[r.cur])
	_fresh(m).visible = false
	var rd := _round(m["mag"])
	if rd != null:
		rd.visible = not r.reload_empty      # an emptied mag shows its follower
	_snd(r, "cloth", 0.0, 0.0, 0.0, -10.0, false)


## The fresh magazine: a copy of the gun's own, made once, hidden when not in the hand.
static func _fresh(m: Dictionary) -> Node3D:
	var f = m.get("rifle_fresh")
	if f == null or not is_instance_valid(f):
		var mag: Node3D = m["mag"]
		var g: Dictionary = WM.part_grid(mag)          # (the same mesh: the same surface, in its own frame)
		f = mag.duplicate()
		f.set_meta("contact_grid", g)
		(m["root"] as Node3D).add_child(f)
		m["rifle_fresh"] = f
	return f


## The top rounds riding in a magazine node.
static func _round(mag: Node3D) -> Node3D:
	for c in mag.get_children():
		if c.has_meta("mag_round"):
			return c
	return null


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`.
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + ev + str(s_hit), s * k >= s_hit * k - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_rifle_" + ev, vol, 0.04)


## The gun turns about the firing grip, not its own origin: the offset that keeps the grip put.
static func _pivot(d: Dictionary, dr: Vector3) -> Vector3:
	var a: Vector3 = d["rot"]
	var g := GRIP_R * 0.72
	return Basis.from_euler(a) * g - Basis.from_euler(a + dr) * g


## The old mag at design second s: its turn about the lug (rad about X, + the rear down and
## the bottom forward) and its lug's offset from the seated one (gun space).
static func _old_pose(s: float, r) -> Array:
	var tilt: float = r._kf1(s, [[0.29, 0.0], [S_ROCK, ROCK], [0.44, ROCK + 0.05], [S_DROP, ROCK + 0.1]])
	var off: Vector3 = r._kf(s, [[S_ROCK - 0.02, Vector3.ZERO], [0.44, Vector3(0.0, -0.016, -0.004)], [S_DROP, Vector3(0.0, -0.05, -0.006)]])
	return [tilt, off]


## The fresh mag: tilt and lug offset, from the pouch to the hook and the rock back.
static func _fresh_pose(s: float, r, hard: bool) -> Array:
	var tilt: float = r._kf1(s, [[S_POUCH, 1.1], [0.9, 0.42], [1.0, ROCK + 0.02], [S_HOOK, ROCK],
		[1.13, ROCK + (0.04 if hard else 0.02)], [S_SEAT, 0.0]])
	var off: Vector3 = r._kf(s, [[S_POUCH, Vector3(-0.05, -0.27, 0.2)], [0.9, Vector3(-0.004, -0.06, -0.014)],
		[1.0, Vector3(0.0, -0.022, -0.006)], [S_HOOK, Vector3.ZERO]])
	return [tilt, off]


static func _mag_xf(m: Dictionary, pose: Array) -> Transform3D:
	var rest: Transform3D = m["mag_rest"]
	return Transform3D(rest.basis * Basis(Vector3.RIGHT, float(pose[0])), rest.origin + (pose[1] as Vector3))


## Pose p moved by v (gun space), its fingers loosened to `opn` (0 the hold .. 1 open) if given.
static func _moved(p: Dictionary, v: Vector3, opn: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if opn >= 0.0:
		var f: Array = (p["f"] as Array).duplicate()
		f[0] = opn
		o["f"] = f
	return o


## The support hand off the seated mag at s0 and back onto the handguard L_ON later: it stays in
## the mag hold while its fingers open off the mag (anim() bends them), comes away down and out
## to the left, forward under the fore-end (clear of its belly) and up onto the hold.
static func _off_mag(r, m: Dictionary, s: float, s0: float, hrest: Dictionary) -> Dictionary:
	var on: Dictionary = r.hand_on(m, "l", m["mag_rest"], "mag")
	var eased := _moved(on, Vector3(0.0, -0.003, -0.007))
	return r.hand_path(s, _vfg_snap(m, [[s0, on], [s0 + 0.03, eased], [s0 + 0.08, eased], [s0 + 0.13, _moved(on, Vector3(-0.022, -0.03, 0.0))],
		[s0 + L_ON - 0.11, _moved(hrest, Vector3(-0.026, -0.046, 0.01), 0.45)], [s0 + L_ON - 0.05, _moved(hrest, Vector3(-0.008, -0.014, 0.004), 0.3)], [s0 + L_ON, hrest]]))


## Pose p with no second hold, the fingers opened well off the hold (between two items: free air).
static func _free(p: Dictionary) -> Dictionary:
	var o := p.duplicate()
	o["hold"] = ""
	o["hw"] = 0.0
	o["f"] = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	return o


## Digit f's middle and end joints straightened `a` rad (1, 0.8 of it): its tip lifts off what it
## wraps without the finger swinging about its knuckle (which, round a magazine's or a grip's
## front, would sweep it through the item).
static func _unwrap(sk: Skeleton3D, f: int, a: float) -> void:
	if absf(a) < 0.0005:
		return
	var axes: Dictionary = WM._hand_rig(String(sk.get_meta("side", "l")))["axes"]
	for k in [[2, 1.0], [3, 0.8]]:
		var bn := "f%d_%d" % [f, k[0]]
		var bi := sk.find_bone(bn)
		sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion(axes[bn], -a * float(k[1])))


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
				out.append([float(k[0]) - 0.03, off])
			out.append(k)
			if i == 0:
				out.append([float(k[0]) + 0.03, off])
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


## Pose p with its second hold (the mag grip) only `hw` of the way in: the fingers off the mag.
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


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var empty: bool = r.reload_empty
	var T: float = _design(r)
	var s: float = t * T
	var hard: bool = not empty       # a closed bolt rides on the top round: slap it home
	# ---- the gun (camera space): in toward the middle, muzzle a touch low, rolled top-right so
	# the well and the left side (the bolt lock) face the support hand and the eye
	var w_p := Vector3(-0.05, 0.025, 0.05)
	var w_r := Vector3(0.02, 0.26, -0.45)
	var dp: Vector3
	var dr: Vector3
	if not empty:
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.24, w_p], [S_DROP, w_p + Vector3(0.0, 0.006, 0.0)],
			[S_POUCH, w_p], [S_SEAT, w_p + Vector3(0.0, 0.008, 0.0)], [S_TUG + 0.08, w_p], [1.62, w_p], [T - 0.06, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.24, w_r], [S_DROP, w_r + Vector3(0.03, 0.0, 0.0)],
			[S_POUCH, w_r + Vector3(0.0, 0.0, -0.03)], [S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [S_TUG + 0.08, w_r], [1.62, w_r], [T - 0.06, Vector3.ZERO]])
	else:
		# the rack: rolled back the other way, the right side and the handle up to the eye
		var k_p := Vector3(-0.03, 0.01, 0.03)
		var k_r := Vector3(0.03, 0.15, 0.1)
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.24, w_p], [S_DROP, w_p + Vector3(0.0, 0.006, 0.0)],
			[S_POUCH, w_p], [S_SEAT, w_p + Vector3(0.0, 0.008, 0.0)], [S_TUG + 0.06, w_p], [S_GRAB, k_p], [S_LET, k_p + Vector3(0.0, 0.0, 0.006)],
			[S_HOME + 0.08, k_p], [T - 0.06, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.24, w_r], [S_DROP, w_r + Vector3(0.03, 0.0, 0.0)],
			[S_POUCH, w_r + Vector3(0.0, 0.0, -0.03)], [S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [S_TUG + 0.06, w_r], [S_GRAB, k_r],
			[S_LET, k_r + Vector3(0.0, 0.0, -0.03)], [S_HOME + 0.08, k_r], [T - 0.06, Vector3.ZERO]])
	r._pose_r = dr
	dp += _pivot(d, dr)
	# ---- the magazines
	var mag: Node3D = m["mag"]
	var fresh := _fresh(m)
	var old_xf := _mag_xf(m, _old_pose(s, r))
	var fp := _fresh_pose(s, r, hard)
	var fresh_xf := _mag_xf(m, fp)
	var rest: Transform3D = m["mag_rest"]
	if s < S_DROP:
		mag.transform = old_xf
		mag.visible = true
	elif s < S_SEAT:
		mag.visible = false
	else:
		var tug: Vector3 = r._kf(s, [[S_SEAT + 0.02, Vector3.ZERO], [S_TUG, Vector3(0.0, -0.0018, 0.0)], [S_TUG + 0.05, Vector3.ZERO]])
		mag.transform = Transform3D(rest.basis, rest.origin + tug)
		mag.visible = true
		var rd := _round(mag)
		if rd != null:
			rd.visible = true
	fresh.transform = fresh_xf
	fresh.visible = s >= S_POUCH - 0.02 and s < S_SEAT
	# ---- the latch paddle: squeezed forward by the thumb, springing back once the mag's rear
	# lug has swung clear; cammed forward by the fresh mag's rear lug as it rocks back, then snaps
	var mc: Node3D = m.get("mag_catch")
	var press: float = float(m.get("catch_press", 0.28))
	if mc != null:
		var pa := 0.0
		if s < 0.6:
			pa = r._kf1(s, [[S_LATCH - 0.03, 0.0], [S_LATCH, press], [S_ROCK, press], [0.44, 0.0]])
		elif s < S_SEAT:
			pa = press * 0.8 * clampf(1.0 - float(fp[0]) / 0.1, 0.0, 1.0) if s > S_HOOK else 0.0
		mc.rotation = Vector3(pa, 0.0, 0.0)
	# ---- the bolt (empty): held open by the bolt lock; the handle drawn back off it (the lock
	# drops) and let go: the bolt and op rod fly home
	var lock: Node3D = m.get("bolt_lock")
	var pull := 0.0
	if empty:
		pull = r._kf1(s, [[S_GRAB, 0.0], [S_PULL, OVER], [S_LET, OVER]])
		if s < S_HOME:
			r.bolt_hold = STROKE + pull if s < S_LET else r._kf1(s, [[S_LET, STROKE + OVER], [S_HOME, 0.0]])
		if r._once("home", s >= S_HOME):
			r.bolt = 0.0
			r.bolt_v = 0.0
			r.rv += Vector3(0.45, -0.12, 0.3)
		if lock != null:
			lock.rotation = Vector3(r._kf1(s, [[S_PULL - 0.025, float(m.get("lock_up", 0.35))], [S_PULL - 0.01, 0.0]]), 0.0, 0.0)
	# ---- the support hand, placed by its palm (the rig's hand toolkit): off the wood, round the
	# old mag (its baked "mag" hold: the palm on the mag's left face, the fingers round its front,
	# the thumb on the latch paddle behind it), strips it, to the pouch, the fresh mag in the same
	# hold, up into the catch, rocked home, tugged; then back under the fore-end onto the hold
	var hrest: Dictionary = r.hand_rest(m, "l")
	var seat_x: Transform3D = mag.transform if s >= S_SEAT else fresh_xf
	var p: Dictionary
	if s < S_DROP:
		var on0: Dictionary = r.hand_on(m, "l", m["mag_rest"], "mag")
		# (one long move from just off the handguard to just off the mag: no stop part way)
		p = r.hand_path(s, _vfg_snap(m, [[0.0, hrest], [0.04, _moved(hrest, Vector3(-0.008, -0.022, 0.0), 0.45)],
			[0.16, _eased(_moved(on0, Vector3(-0.024, -0.03, 0.008), 0.55), 0.4)], [0.185, _eased(_moved(on0, Vector3(-0.008, -0.006, 0.002), 0.3), 0.8)], [S_REACH, on0]]))
		if s >= S_REACH:
			p = r.hand_on(m, "l", old_xf, "mag")
	elif s < S_POUCH - 0.02:
		# let go and away to the pouch (off screen), where the fresh one is taken
		var at: Dictionary = r.hand_on(m, "l", _mag_xf(m, _old_pose(S_DROP, r)), "mag")
		var take: Dictionary = r.hand_on(m, "l", _mag_xf(m, _fresh_pose(S_POUCH - 0.02, r, hard)), "mag")
		p = r.hand_path(s, [[S_DROP, at], [S_DROP + 0.06, _eased(_moved(at, Vector3(-0.016, -0.04, 0.006), 0.6), 0.2)],
			[S_POUCH - 0.07, _eased(_moved(take, Vector3(0.0, -0.03, 0.02), 0.5), 0.3)], [S_POUCH - 0.02, take]])
	elif s < (L_OFF_E if empty else L_OFF_P):
		p = r.hand_on(m, "l", seat_x, "mag")
	elif not empty:
		# off the mag, down and forward under the fore-end (clear of its belly), up onto the hold
		p = _off_mag(r, m, s, L_OFF_P, hrest)
	else:
		# empty: the rack: the fingers open off the seated mag, the hand out to the left and up
		# beside the receiver, over its top palm down; the fingers curl down its right side in
		# front of the handle's lug, draw it back off the bolt lock and let go (the hand lifts off
		# as it flies home); then out to the left, down past the fore-end's side and up onto it
		var on2: Dictionary = r.hand_on(m, "l", m["mag_rest"], "mag")
		var br: Vector3 = m["bolt_rest"]
		var k0: Dictionary = r.hand_pose(m, "l", br + RK_AT + Vector3(0.0, 0.0, STROKE), "hook", RK_N, RK_ARM, RK_F, 1.0)
		var k1: Dictionary = r.hand_pose(m, "l", br + RK_AT + Vector3(0.0, 0.0, STROKE + OVER), "hook", RK_N, RK_ARM, RK_F, 1.0)
		var back := RK_BACK
		# (first eased 7 mm forward and 3 mm down along the mag, its fingers off its front face, then
		# opened)
		p = r.hand_path(s, [[L_OFF_E, on2], [L_OFF_E + 0.03, _moved(on2, Vector3(0.0, -0.003, -0.007))], [L_OFF_E + 0.07, _moved(on2, Vector3(0.0, -0.003, -0.007))], [L_OFF_E + 0.11, _free(_moved(on2, Vector3(-0.05, -0.012, 0.008)))],
			[L_OFF_E + 0.19, r.hand_mix(_free(_moved(on2, Vector3(-0.085, 0.14, 0.0))), _moved(k0, Vector3(-0.1, 0.0, -0.01), 0.8), 0.35)], [S_GRAB - 0.08, _moved(k0, Vector3(-0.06, 0.03, -0.01), 0.8)],
			[S_GRAB - 0.04, _moved(k0, Vector3(-0.015, 0.04, -0.01), 0.8)], [S_GRAB - 0.015, _moved(k0, Vector3(0.0, 0.008, -0.006), 0.3)], [S_GRAB, k0],
			[S_PULL, k1], [S_LET, k1], [S_LET + 0.04, _moved(k1, Vector3(-0.012, 0.04, 0.0), 0.8)], [S_LET + 0.13, _moved(k1, Vector3(-0.12, 0.05, -0.06), 0.6)]]
			+ _vfg_snap(m, [[back - 0.2, _moved(hrest, Vector3(-0.1, -0.03, 0.0), 0.6)], [back - 0.1, _moved(hrest, Vector3(-0.026, -0.046, 0.01), 0.45)],
			[back - 0.04, _moved(hrest, Vector3(-0.008, -0.014, 0.004), 0.3)], [back, hrest]]))
	r.hand_apply(m, p, true)
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel") if lh != null and lh.has_meta("hand_skel") else null
	if sk != null:
		# on a magazine: the fingers eased off its faces (the hold sits snug); letting go of the
		# seated one, they open off it before the hand moves away
		var loose: float = float(p["hw"]) if p["hold"] == "mag" else 0.0
		var l_off: float = L_OFF_E if empty else L_OFF_P
		# (eased 7 mm forward along the mag first, its fingers off its front face; then they open,
		# straightened at the knuckles more than at the outer joints, so they swing forward off it
		# instead of being dragged through it as the hand leaves to the left; the thumb lifts; only
		# while the hand is still in the mag's hold: hw then fades to the next pose's own fingers)
		var opn: float = r._kf1(s, [[l_off + 0.03, 0.0], [l_off + 0.08, 1.0]]) * loose if s > l_off else 0.0
		for f in range(2, 6):
			_unwrap(sk, f, float(MAG_LOOSE[f]) * loose)
			_bend(sk, f, -0.8 * opn)
			_unwrap(sk, f, -0.4 * opn)
		_bend(sk, 1, -0.3 * opn)
		# the thumb squeezes the paddle forward
		if s > S_LATCH - 0.08 and s < 0.48:
			_bend(sk, 1, 0.1 * r._kf1(s, [[S_LATCH - 0.05, 0.0], [S_LATCH, 1.0], [S_ROCK, 1.0], [0.44, 0.0]]))
		# the backstop: nothing of the hand inside the gun or a magazine
		if not (p["pos"] as Vector3).is_equal_approx(hrest["pos"]) or float(p["hw"]) > 0.0:
			# (all at once, so a push out of one part never drives the hand into another; the
			# magazine the hand holds by its baked hold is left out once the grip is fully on it)
			var held: Node3D = fresh if fresh.visible else mag
			var parts: Array = ["body"]
			for it: Node3D in [mag, fresh]:
				if it.visible and (it != held or float(p["hw"]) < 0.99):
					parts.append(it)
			r._clear_hand(m, "l", parts)
	# ---- the trigger springs forward as the finger leaves it (a reload begun mid-pull)
	var tg = m.get("trigger")
	if tg is Node3D:
		(tg as Node3D).rotation.x = lerpf((tg as Node3D).rotation.x, 0.0, clampf(s / 0.06, 0.0, 1.0))
	# ---- the firing hand keeps its grip throughout (the rack is the support hand's): the trigger
	# finger off the trigger, lifted to the front of the guard
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		rh.transform = m["rh_rest"]
		var off: float = r._kf1(s, [[0.0, 0.0], [0.12, 1.0], [T - 0.25, 1.0], [T - 0.08, 0.0]])
		# (lifted off the blade and down to the front of the guard: straightened any further,
		# it would rise into the safety and the stock's underside)
		WM.digit(rh.get_meta("hand_skel"), 2, -0.07, off, -0.15)
	# ---- the old mag falls away
	if r._once("drop", s >= S_DROP):
		var vel: Vector3 = r.player.velocity + root.global_basis.orthonormalized() * Vector3(0.0, -0.6, -0.3)
		r.reload_ev["drop_rb"] = _drop(mag, vel, root.global_basis.orthonormalized() * Vector3(4.0, 0.0, 1.5))
		r.rv += Vector3(0.12, 0.0, 0.08)
	if r._once("land", s >= S_DROP + 0.45):
		var rb = r.reload_ev.get("drop_rb")
		if rb != null and is_instance_valid(rb):
			Sfx.play3d("r_rifle_land" if int(r.reload_ev.get("left", 0)) == 0 else "r_rifle_landfull", (rb as Node3D).global_position, -4.0)
	# ---- impacts
	if r._once("rockout", s >= S_ROCK):
		r.rv += Vector3(0.12, 0.0, 0.1)
	if r._once("hook", s >= S_HOOK):
		r.rv += Vector3(0.25, 0.0, -0.1)
	if r._once("slam", s >= S_SEAT):
		r._slam(m, Vector3(1.5, -0.3, 0.6) if hard else Vector3(1.0, -0.25, 0.45))
	if r._once("tug", s >= S_TUG):
		r.rv += Vector3(-0.3, 0.0, 0.0)
	# ---- sounds, each on its contact frame
	_snd(r, "latch", s, S_LATCH, 0.0, -6.0, false)
	_snd(r, "unhook", s, S_ROCK - 0.02, 0.0, -3.0)
	_snd(r, "pouch", s, S_POUCH - 0.04, 0.0, -8.0, false)
	_snd(r, "hook", s, S_HOOK, 0.03, -3.0)
	_snd(r, "seathard" if hard else "seat", s, S_SEAT, 0.06, -1.0)
	if empty:
		_snd(r, "pull", s, S_PULL, 0.03, -5.0, false)
		_snd(r, "home", s, S_HOME, 0.025, -1.0)
		_snd(r, "pat", s, RK_BACK, 0.0, -9.0, false)
	else:
		_snd(r, "pat", s, L_OFF_P + L_ON, 0.0, -9.0, false)
	return [dp, dr]


## The old mag as one falling body (in the world's materials, not the viewmodel's).
static func _drop(mag: Node3D, vel: Vector3, spin: Vector3) -> RigidBody3D:
	var mi: MeshInstance3D = null
	for c in mag.get_children():
		if c is MeshInstance3D and not c.has_meta("mag_round"):
			mi = c
			break
	if mi == null:
		return null
	var mat = mi.material_override
	if mat is ShaderMaterial:
		mat = (mat as ShaderMaterial).duplicate()
		(mat as ShaderMaterial).set_shader_parameter("viewmodel", false)
	var size: Vector3 = mag.get_meta("size", Vector3(0.025, 0.18, 0.07))
	var gx := mag.global_transform
	var gb := gx.basis.orthonormalized()
	var c := Vector3(0.0, -0.095, 0.022)           # the mag's middle, from its front lug
	var rb := Fx.debris(mi.mesh, mat, Transform3D(gb, gx * c), size, vel, spin, 10.0, 0.3)
	if rb != null:
		for k in rb.get_children():
			if k is MeshInstance3D:
				(k as MeshInstance3D).position = -c
	return rb


static func reset(r, m: Dictionary) -> void:
	var f = m.get("rifle_fresh")
	if f != null and is_instance_valid(f):
		(f as Node3D).visible = false
	var mc = m.get("mag_catch")
	if mc is Node3D:
		(mc as Node3D).rotation = Vector3.ZERO
	var lock = m.get("bolt_lock")
	if lock is Node3D:
		(lock as Node3D).rotation = Vector3.ZERO
	var mag: Node3D = m["mag"]
	mag.visible = true
	var rd := _round(mag)
	if rd != null:
		rd.visible = true
	var lh = m.get("lh")
	if lh is Node3D and (lh as Node3D).has_meta("hand_skel"):
		WM.digit((lh as Node3D).get_meta("hand_skel"), 1, 0.0, 0.0)
	var rh = m.get("rh")
	if rh is Node3D and (rh as Node3D).has_meta("hand_skel"):
		WM.digit((rh as Node3D).get_meta("hand_skel"), 2, 0.0, 0.0)
