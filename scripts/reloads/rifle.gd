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
##         never riding it forward. Here the support hand does it over the top of the receiver.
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
##   empty    1.36-1.50 the hand up and over the receiver, the fingers hooked down the
##              right side ahead of the op-rod handle, the gun rolled back the other way
##              (the right side up)
##            1.50-1.56 drawn back 8 mm past the lock, which drops (pull)
##            1.58  let go: the hand springs open and up; 1.605 the bolt and rod slam home
##              (home), a jolt
##            1.63-1.92 the hand back over to the handguard (pat); the gun back by 2.34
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
const S_GRAB := 1.50            # empty: the handle hooked from over the top
const S_PULL := 1.56            # ... drawn back off the bolt lock (it drops)
const S_LET := 1.58             # ... let go
const S_HOME := 1.605           # ... the bolt and op rod slammed home
const OVER := 0.008             # the pull past the bolt lock (m)

# the support hand round a mag (mag space: the grip's centre on the mag's left face, the
# palm on it, the fingers round its front, the wrist down and back), and its turn there
const GRIP_C := Vector3(0.004, -0.075, 0.03)
const GRIP_E := Vector3(0.61, -0.35, 0.0)
const CREST := Vector3(0.012, 0.052, 0.0)    # the rest hold's grip centre (the handguard's) from the hand's origin
# the hand over the receiver's top, its fingers hooked down the right side in front of the
# op-rod handle (gun space, the handle pulled OVER past the lock): its origin and turn
const RACK_P := Vector3(0.0306, -0.018, -0.1348)
const RACK_E := Vector3(0.0716, -0.918, -0.824)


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
		f = mag.duplicate()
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


## Where the support hand holds a magazine at `xf`: [origin, basis] (gun space).
static func _grip(xf: Transform3D) -> Array:
	var b: Basis = xf.basis * Basis.from_euler(GRIP_E)
	return [xf * GRIP_C - b * CREST, b]


## Put the support hand at `pos` turned to `b` in the gun's own space (the rig turns a
## reload's hand against the gun's pose to keep the forearm hanging; a hand on a part
## goes with the gun, so take that back out).
static func _place(r, m: Dictionary, pos: Vector3, b: Basis) -> void:
	var counter: Vector3 = r.r - (r.anchor_r - r._pose_r)
	var rest: Basis = (m["lh_rest"] as Transform3D).basis.orthonormalized()
	r._hand(m, pos, (rest.inverse() * Basis.from_euler(counter) * b).get_euler())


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
		var k_r := Vector3(-0.02, 0.2, 0.18)
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.24, w_p], [S_DROP, w_p + Vector3(0.0, 0.006, 0.0)],
			[S_POUCH, w_p], [S_SEAT, w_p + Vector3(0.0, 0.008, 0.0)], [S_TUG + 0.06, w_p], [S_GRAB, k_p], [S_LET, k_p + Vector3(0.0, 0.0, 0.006)],
			[S_HOME + 0.08, k_p], [T - 0.06, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.24, w_r], [S_DROP, w_r + Vector3(0.03, 0.0, 0.0)],
			[S_POUCH, w_r + Vector3(0.0, 0.0, -0.03)], [S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [S_TUG + 0.06, w_r], [S_GRAB, k_r],
			[S_LET, k_r + Vector3(0.0, -0.02, 0.03)], [S_HOME + 0.08, k_r], [T - 0.06, Vector3.ZERO]])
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
	# ---- the support hand
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var rest_b: Basis = (m["lh_rest"] as Transform3D).basis.orthonormalized()
	var g_old := _grip(old_xf)
	var g_new := _grip(fresh_xf)
	var hp := rest_h
	var hb := rest_b
	var opn := 0.0
	var pouch_b := Basis.from_euler(Vector3(-0.6, 0.2, 0.3))
	if s < S_REACH:
		# off the handguard, down and back round the mag
		var g0 := _grip(_mag_xf(m, [0.0, Vector3.ZERO]))
		var u: float = r._kf1(s, [[0.02, 0.0], [S_REACH, 1.0]])
		hp = r._kf(s, [[0.02, rest_h], [0.11, rest_h.lerp(g0[0], 0.55) + Vector3(-0.025, -0.045, 0.0)], [S_REACH, g0[0]]])
		hb = rest_b.slerp(g0[1], u)
		opn = r._kf1(s, [[0.02, 0.0], [0.08, 0.6], [0.16, 0.5], [S_REACH, 0.0]])
	elif s < S_DROP:
		hp = g_old[0]
		hb = g_old[1]
	elif s < S_POUCH + 0.04:
		# let go and away to the pouch
		var at: Array = _grip(_mag_xf(m, _old_pose(S_DROP, r)))
		hp = r._kf(s, [[S_DROP, at[0]], [S_DROP + 0.06, (at[0] as Vector3) + Vector3(-0.01, -0.035, 0.005)], [S_POUCH, r.POUCH]])
		hb = (at[1] as Basis).slerp(pouch_b, r._kf1(s, [[S_DROP, 0.0], [S_POUCH, 1.0]]))
		opn = r._kf1(s, [[S_DROP, 0.0], [S_DROP + 0.04, 0.6], [S_POUCH - 0.04, 0.4], [S_POUCH, 0.0]])
	elif s < S_TUG + 0.06:
		# the fresh mag in the hand, up to the well, hooked, rocked back, tugged
		hp = g_new[0] if s < S_SEAT else (_grip(mag.transform)[0] as Vector3)
		hb = g_new[1] if s < S_SEAT else (_grip(mag.transform)[1] as Basis)
	elif not empty:
		var g2 := _grip(rest)
		hp = r._kf(s, [[S_TUG + 0.06, g2[0]], [1.46, (g2[0] as Vector3) + Vector3(-0.02, -0.03, -0.04)], [1.62, rest_h + Vector3(0.0, -0.012, 0.006)], [1.68, rest_h]])
		hb = (g2[1] as Basis).slerp(rest_b, r._kf1(s, [[S_TUG + 0.06, 0.0], [1.6, 1.0]]))
		opn = r._kf1(s, [[S_TUG + 0.06, 0.0], [1.42, 0.5], [1.62, 0.3], [1.68, 0.0]])
	else:
		# up and over the receiver's top, the fingers hooked down the right side in front of the
		# op-rod handle; drawn back, let go (the hand springs open and up), back to the handguard
		var g2 := _grip(rest)
		var rb := Basis.from_euler(RACK_E)
		var at := RACK_P + Vector3(0.0, 0.0, pull - OVER)
		hp = r._kf(s, [[S_TUG + 0.06, g2[0]], [1.43, RACK_P + Vector3(-0.05, -0.01, 0.02)], [S_GRAB - 0.02, at + Vector3(0.0, 0.006, -0.004)], [S_GRAB, at],
			[S_LET, at], [S_LET + 0.05, at + Vector3(-0.012, 0.018, 0.004)], [1.74, Vector3(-0.04, -0.012, -0.24)],
			[1.86, rest_h + Vector3(0.0, -0.012, 0.006)], [1.92, rest_h]])
		if s < S_LET:
			hb = (g2[1] as Basis).slerp(rb, r._kf1(s, [[S_TUG + 0.06, 0.0], [S_GRAB - 0.02, 1.0]]))
		else:
			hb = rb.slerp(rest_b, r._kf1(s, [[S_LET + 0.05, 0.0], [1.86, 1.0]]))
		opn = r._kf1(s, [[S_TUG + 0.06, 0.0], [1.42, 0.55], [S_GRAB - 0.03, 0.45], [S_GRAB, 0.0], [S_LET, 0.0], [S_LET + 0.03, 0.75], [1.8, 0.35], [1.92, 0.0]])
	_place(r, m, hp, hb)
	var lh: Node3D = m["lh"]
	if lh != null:
		r._hand_open(lh, opn)
		var sk: Skeleton3D = lh.get_meta("hand_skel") if lh.has_meta("hand_skel") else null
		if sk != null:
			# the thumb squeezes the paddle forward
			if s > S_LATCH - 0.08 and s < 0.48:
				WM.digit(sk, 1, 0.45 * r._kf1(s, [[S_LATCH - 0.05, 0.0], [S_LATCH, 1.0], [S_ROCK, 1.0], [0.44, 0.0]]), 1.0)
	# ---- the firing hand: the trigger finger off the trigger, straight along the receiver
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		var off: float = r._kf1(s, [[0.0, 0.0], [0.12, 1.0], [T - 0.25, 1.0], [T - 0.08, 0.0]])
		WM.digit(rh.get_meta("hand_skel"), 2, -0.35, off)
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
		_snd(r, "pat", s, 1.92, 0.0, -9.0, false)
	else:
		_snd(r, "pat", s, 1.68, 0.0, -9.0, false)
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
