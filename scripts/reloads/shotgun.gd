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
const TUBE_P := Vector3(-0.035, 0.05, 0.03)
const TUBE_R := Vector3(0.2, 0.3, -0.8)       # (a 46 deg roll, turned in 17: the port faces the hand and the eye)

# where the support hand takes shells from: a belt caddy at the left hip, below the view (camera
# space, from the hand's hold)
const CADDY_CAM := Vector3(-0.16, -0.27, 0.27)
# the support hand with a shell (root space): its palm's facing and its forearm (wrist -> elbow),
# carrying it up and pushing it up the port (palm up under the receiver, the fingers pointing to its
# right, the thumb forward along the tube; the forearm in from below and to the left)
const N_CARRY := Vector3(0.0, 0.95, 0.3)
const ARM_CARRY := Vector3(-0.4, -0.6, 0.7)
const N_PORT := Vector3(0.0, 0.866, 0.5)
const ARM_PORT := Vector3(-0.011, -0.46, 0.888)
const THUMB_UP := 0.45                    # the thumb's curl and spread pushing a shell
const THUMB_SPREAD := 0.0
const FOLD := 1.3                    # the fingers folded under the receiver while the thumb pushes
const RELEASE_TAB := Vector3(0.0, -0.05, 0.048)   # the action release's tab, inside the guard opening's front top (root)
const SHORT := 0.02                  # m the shell's head stops short of the tube's mouth
const PAD := 0.009                        # the thumb pad's centre behind the shell's head face
const PAD_LOW := Vector3(0.0, -0.011, 0.0)   # ... on the rim's lower half (toward the port), the thumb low in the slot
const OUT_OF_PORT := Vector3(0.0, -0.065, -0.005)   # the thumb straight down out of the port
const F_REACH := [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


## Real mm (X right, Y up from the bore, Z back from the bolt face) -> the gun's frame (as the builder).
static func _g(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * 0.001, 0.016 + y * 0.001, -0.112 + z * 0.001)


static func length(r, d: Dictionary, empty: bool) -> float:
	var n := maxi(int(r.shell_plan), 1)
	return LEAD + PER * n + (RACK_IN + RACK if empty else TAIL)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["empty"] = r.reload_empty        # (reload_empty is cleared once the rack chambers one)
	r.reload_ev["n"] = maxi(int(r.shell_plan), 1)


# ---- the support hand: placed by its palm and its thumb's pad (the rig's r.hand_pose / hand_apply)

## The parts the support hand is kept out of (their surface grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["body", "bolt", "held"]


## A pose of the support hand: its grip point `grip` on `at` (root space), the palm's skin facing
## `n_root` (root space), the forearm (wrist -> elbow) along `arm_root` (root space), fingers `f`
## [open, thumb, index, middle, ring, little, thumb spread], the wrist relaxed by `w`.
static func _pose(r, m: Dictionary, at: Vector3, grip: String, n_root: Vector3, arm_root: Vector3, f: Array, w: float = 1.0) -> Dictionary:
	var arm_cam: Vector3 = r._cam_to_root(m).inverse() * arm_root.normalized()
	return r.hand_pose(m, "l", at, grip, n_root.normalized(), arm_cam, f, w)


## The hold's pose moved by `off` (root space) with the fingers `f`.
static func _rest_off(r, m: Dictionary, off: Vector3, f: Array, w: float = 0.0) -> Dictionary:
	var p: Dictionary = r.hand_rest(m, "l").duplicate()
	p["pos"] = (p["pos"] as Vector3) + off
	p["f"] = f
	p["w"] = w
	return p


## A pose moved by `off` (root space).
static func _moved(p: Dictionary, off: Vector3) -> Dictionary:
	var q := p.duplicate()
	q["pos"] = (p["pos"] as Vector3) + off
	return q


## Where the support hand takes shells from: the belt caddy at the left hip, below the view (camera
## space from the hand's hold, in the gun's root space as the gun is turned now).
static func _caddy(r, m: Dictionary) -> Vector3:
	return (m["lh_rest"] as Transform3D).origin + r._cam_to_root(m) * CADDY_CAM


## The hand at the caddy: open, the palm toward the body, the forearm hanging.
static func _p_caddy(r, m: Dictionary) -> Dictionary:
	var c2r: Basis = r._cam_to_root(m)
	return _pose(r, m, _caddy(r, m), "pinch", c2r * Vector3(0.7, 0.3, 0.2), c2r * Vector3(-0.15, -0.95, 0.25), F_REACH)


## The hand carrying a shell whose head face is at `head`, its axis (head -> crimp) `ax`: palm up
## under it, the shell lying along the curled index and middle fingers, the thumb's pad on the head
## (the pad's centre a pad's radius behind the face). `k` 0 carrying .. 1 pushing it up the port:
## the palm turned up toward the receiver's belly, the fingers folding into the palm under it.
static func _p_shell(r, m: Dictionary, head: Vector3, ax: Vector3, k: float, fold: float) -> Dictionary:
	var n: Vector3 = N_CARRY.lerp(N_PORT, k)
	var arm: Vector3 = ARM_CARRY.lerp(ARM_PORT, k)
	# (the thumb bent up off the palm, 45 mm above it and 50 to its side: the pad reaches up into the port
	# while the palm stays under the receiver's belly)
	var f := [lerpf(0.15, 0.1, fold), THUMB_UP, lerpf(0.75, FOLD, fold), lerpf(0.75, FOLD, fold), lerpf(0.9, FOLD, fold), lerpf(0.9, FOLD, fold), THUMB_SPREAD]
	return _pose(r, m, head - ax.normalized() * PAD + PAD_LOW, "thumb", n, arm, f)


## The thumb's skin (its two outer phalanges, sampled every 2 mm) kept THUMB_GAP off the slide, the
## receiver and (while it is carried) the shell: the whole hand moved straight down out of the port,
## the way the thumb leaves it, by as little as that takes (4 mm at most).
const THUMB_GAP := 0.002
static func _keep_thumb(r, m: Dictionary, with_held: bool) -> void:
	var h: Node3D = m.get("lh")
	if h == null or not h.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = h.get_meta("hand_skel")
	var root: Node3D = m["root"]
	var bolt: Node3D = m["bolt"]
	var items := [[root, r._body_grid(m, [bolt])], [bolt, Models.part_grid(bolt)]]
	var held: Node3D = m.get("held")
	if with_held and held != null and held.visible:
		items.append([held, Models.part_grid(held)])
	var live := []
	for it in items:
		var pn: Node3D = it[0]
		var grid: Dictionary = it[1]
		if grid.is_empty():
			continue
		var px := Transform3D.IDENTITY
		var n: Node = pn
		while n != null and n != root:
			px = (n as Node3D).transform * px
			n = n.get_parent()
		live.append([px, grid])
	var down := Vector3(0.0, -1.0, 0.0)
	var moved := 0.0
	for k in 3:
		var pts: PackedVector3Array = Models._flesh_pts(sk, ["f1_2", "f1_3"], h.transform * sk.transform, [], 0.0, 0.002)[0]
		var need := 0.0
		for lv in live:
			var px: Transform3D = lv[0]
			var grid: Dictionary = lv[1]
			var bb: AABB = (grid["aabb"] as AABB).grow(THUMB_GAP + 0.003)
			var lp: PackedVector3Array = px.affine_inverse() * pts
			for q in lp:
				if not bb.has_point(q):
					continue
				var pr := Models._probe(grid, q, 0.01)
				if pr.w >= THUMB_GAP:
					continue
				var nrm: Vector3 = (px.basis * Vector3(pr.x, pr.y, pr.z)).normalized()
				need = maxf(need, (THUMB_GAP - pr.w) / maxf(nrm.dot(down), 0.35))
		need = minf(need, 0.004 - moved)
		if need < 0.0002:
			break
		h.position += down * need
		moved += need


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
	# (it rolls back up as soon as the last shell is in, so it is level before the support hand is back
	# on the pump: a hand returning to a rolled gun would swing its forearm up into the view)
	var w: float = r._kf1(e, [[0.0, 0.0], [LEAD, 1.0], [tail_t - PER * 0.3, 1.0], [back_t - 0.05, 0.0]])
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
	# the firing hand keeps the grip (finger off the trigger) while the gun is rolled over: its forearm
	# hangs toward the body about the wrist
	if w > 0.01 and m.get("rh") != null:
		r._drop_forearm(m, 0.7 * w)
	elif m.get("rh") != null:
		(m["rh"] as Node3D).transform = m["rh_rest"]
		r._lift_forearm(m)
	if empty:
		var rk: Array = _rack(r, m, e, tail_t, back_t)
		if e >= back_t and m.get("lh") != null:
			# (the hand rides the pump: placed again now that the rack has set this frame's stroke)
			var rest: Transform3D = m["lh_rest"]
			(m["lh"] as Node3D).transform = Transform3D(rest.basis, rest.origin + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0)))
		dp += rk[0]
		dr += rk[1]
		lift = maxf(lift, rk[2])
	var carrier: Node3D = m.get("carrier")
	if carrier != null:
		carrier.rotation.x = lift
	r._pose_r = dr
	return [dp, dr]


## The support hand lets go of the pump (it stays forward: the action is locked), off it downward,
## and down to the shells on the belt while the gun rolls over.
static func _lead(r, m: Dictionary, e: float) -> void:
	if m.get("lh") == null:
		return
	var p: Dictionary = r.hand_path(e, [[0.02, r.hand_rest(m, "l")], [0.11, _rest_off(r, m, Vector3(0.0, -0.045, 0.02), [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 0.5)],
		[LEAD, _p_caddy(r, m)]])
	r.hand_apply(m, p, true, ["body", "bolt"])


## One shell into the tube through the loading port: u 0..1 through the cycle (past 1: the tail
## after the last). Returns [the carrier's lift, a gun offset].
static func _tube_cycle(r, m: Dictionary, u: float, i: int, last: bool, e: float, tail_t: float, back_t: float) -> Array:
	var lh: Node3D = m.get("lh")
	# the shell's head along the way: up from below, its nose into the port ahead of the carrier,
	# levelled under the lifted carrier, thumbed forward until its rim snaps past the latches
	var mouth := _g(0.0, -29.5, -12.0)
	var level := _g(0.0, -29.5, 52.0)
	var home: Vector3 = mouth + Vector3(0.0, 0.0, SHORT)     # (the rim just past the latches: the thumb's tip at the port's front end)
	var keys_h := [[0.3, _g(-25.0, -118.0, 95.0)], [0.38, _g(0.0, -90.0, 88.0)], [0.47, _g(0.0, -48.0, 68.0)], [0.53, level], [0.7, home]]
	var keys_a := [[0.3, 0.6], [0.38, 0.5], [0.47, 0.18], [0.53, 0.0]]
	var lift: float = LIFT * r._kf1(u, [[0.38, 0.0], [0.47, 1.0], [0.72, 1.0], [0.76, 0.0]]) if u < 1.0 else 0.0
	var held_on := u >= 0.1 and u < 0.7
	var tilt: float = r._kf1(u, keys_a)
	var ax := Vector3(0.0, sin(tilt), -cos(tilt))          # the shell's axis, head -> crimp
	var caddy: Vector3 = _caddy(r, m) if lh != null else Vector3.ZERO
	var head: Vector3 = r._kf(u, keys_h) if u >= 0.3 else r._kf(u, [[0.06, caddy], [0.3, keys_h[0][1]]])
	if lh != null:
		var p: Dictionary
		if u < 0.04:
			p = _p_caddy(r, m)
		elif u < 0.7:
			# taken from the caddy (palm up, the shell on the fingers, the thumb on its head), up to the
			# port, the crimp in first, levelled under the carrier and thumbed up the tube
			var k: float = smoothstep(0.3, 0.5, u)
			var fold: float = smoothstep(0.45, 0.62, u)
			p = _p_shell(r, m, head, ax, k, fold)
			if u < 0.16:
				p = r.hand_mix(_p_caddy(r, m), p, smoothstep(0.04, 0.16, u))
		else:
			# the thumb comes straight down out of the port (the fingers still folded), then the hand goes
			# back down to the caddy for the next one, or (the last) back onto the pump from below
			var p_in: Dictionary = _p_shell(r, m, home, Vector3(0, 0, -1), 1.0, 1.0)
			var p_out: Dictionary = _moved(p_in, OUT_OF_PORT)
			if u < 1.0 and not last:
				p = r.hand_path(u, [[0.7, p_in], [0.78, p_out], [1.0, _p_caddy(r, m)]])
			else:
				var s: float = tail_t - PER * 0.3          # (u 0.7 of the last cycle)
				var under: Dictionary = _rest_off(r, m, Vector3(0.0, -0.075, 0.055), [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 0.6)
				var near: Dictionary = _rest_off(r, m, Vector3(0.0, -0.045, 0.02), [0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 0.2)
				p = r.hand_path(e, [[s, p_in], [s + 0.05, p_out], [s + 0.12, under], [back_t - 0.05, near], [back_t, r.hand_rest(m, "l")]])
		if e >= back_t and (u >= 1.0 or last):
			# on the pump: its hold, carried rigidly with the pump's stroke
			var rest: Transform3D = m["lh_rest"]
			lh.transform = Transform3D(rest.basis, rest.origin + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0)))
			r._restore_hold(lh)
		else:
			r.hand_apply(m, p, true, ["body", "bolt"])
		if u >= 0.38 and u < 0.78:
			# (the thumb's tip kept under the slide and off the shell: down out of the port)
			r._clear_hand(m, "l", ["bolt"], Vector3(0.0, -1.0, 0.0), 0.01)
			if held_on:
				r._clear_hand(m, "l", ["held"], -ax, 0.012)
			# (and the thumb's own skin kept a hair off the slide, the receiver and the shell: the hand's sparse
			# clearance samples miss an edge between them)
			_keep_thumb(r, m, held_on)
	if held_on:
		_shell(m, head, ax)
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
		# (its pad onto the release's tab at the front top of the guard opening)
		r.hand_aim(m, "r", 2, RELEASE_TAB, reach, 0.6)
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
	# (low and only a little canted: higher or rolled further, the support forearm rides up into the view)
	var dp: Vector3 = r._kf(k, [[-0.1, Vector3.ZERO], [0.0, Vector3(-0.012, 0.0, 0.0)], [0.12, Vector3(-0.01, -0.002, 0.012)],
		[0.23, Vector3(-0.012, -0.004, -0.006)], [0.32, Vector3(-0.008, -0.002, 0.0)], [0.55, Vector3.ZERO]])
	var dr: Vector3 = r._kf(k, [[-0.1, Vector3.ZERO], [0.0, Vector3(0.01, 0.02, -0.01)], [0.12, Vector3(0.05, 0.04, -0.03)],
		[0.23, Vector3(0.01, 0.04, -0.03)], [0.32, Vector3(0.02, 0.03, -0.02)], [0.55, Vector3.ZERO]])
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

