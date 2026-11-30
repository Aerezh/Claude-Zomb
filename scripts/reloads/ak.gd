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
##   - the rack, empty: the support hand's (the firing hand keeps its grip, the study's
##     preference): off the seated mag, up the left side and over the top of the receiver palm
##     down, the fingers down its right side hooking the knob from in front, pulled to the stop
##     and let go (Shooting Illustrated / Lucky Gunner list it beside the underhand rack, whose
##     hand would have to pass the magazine under the receiver);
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
##              the gun back to aim 1.48-1.95. End 2.15.
##   empty:     1.38-1.72 the left hand's fingers open off the seated mag, the hand out to the
##              left and up beside the receiver, over its top palm down, the fingers curling
##              down its right side to hook the knob's front; the gun rolled the other way (top
##              to the left) so the handle comes up to the eye (1.36-1.62); the right hand keeps
##              its grip throughout.
##              1.72-1.85 the full pull, 100 mm to the rear stop ("pull": the bolt unlocking,
##              the carrier grinding back, the stop's knock); 1.87 let go, the hand lifts off,
##              fingers open; 1.91 the carrier slams home ("home", the loudest), the gun jolts.
##              1.87-2.30 the left hand out to the left, down past the handguard's side and up
##              onto it ("pat" 2.30); the gun back to aim 1.95-2.58. End 2.65.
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
const S_RACK := 1.72            # empty: the handle hooked, the pull starts
const S_STOP := 1.85            # ... the carrier on its rear stop
const S_LET := 1.87             # ... let go
const S_HOME := 1.91            # ... slammed home
const OLD_OUT := 0.42           # rad: the old mag's swing about its front lug before it unhooks

# the fresh mag's nose against the old mag's back (old mag space: its rear face 55 mm down,
# where the paddle's tip is), turned a touch less than it so their faces meet flat
const NOSE := Vector3(0.0, -0.055, 0.067)
const NOSE_TILT := -0.3              # (the faces meet only at the nose: below it the fresh mag angles back off the old one, room for the fingers round its front)
const PADDLE_GAP := 0.016       # the paddle tip's way behind the old mag's back
const FRESH_YAW := -0.45        # rad about Y: the fresh mag's back swung out to the left as it comes in
const FRESH_SIDE := -0.032      # m: ... and the whole of it that far left of the old one

# empty: the support hand's over-the-top rack (the firing hand keeps its grip): its "hook" (the
# inside of the middle and ring fingers' middle joints) just in front of the knob and over it (from
# the handle's node), the palm down on the receiver's top, the forearm back down to the left
# (camera space), the fingers [open, thumb .. little] curled down round its right side; RK_OFF it
# leaves the seated mag, RK_BACK it is back on the handguard
const RK_AT := Vector3(0.036, 0.042, -0.02)
const RK_N := Vector3(0.15, -0.99, 0.0)
const RK_ARM := Vector3(-0.4, -0.75, 0.5)
const RK_F := [0.0, 0.2, 0.6, 1.0, 1.0, 0.9]
const RK_OFF := 1.38
const RET_ROLL := 0.15          # rad about the bore: the support hand's turn on its way back under the handguard (partial)
const RK_BACK := 2.30

const IX_CURL := 0.3            # rad: the support index's tip curled in (its outer joints) round the fresh mag's front while it strikes the old one


## Where _clear_hand looks (the grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["mag", "body"]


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
		var g: Dictionary = WM.part_grid(mag)          # (the same mesh: the same surface, in its own frame)
		f = mag.duplicate()
		f.set_meta("contact_grid", g)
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


## The fresh mag at design second s (gun space): FRESH_SIDE to the left of the old one and turned
## FRESH_YAW about its nose's right corner (that corner strikes the paddle and the old mag's back;
## its body swung out to the left, clear of the firing hand's fingers round the grip, and the
## support fingers round its front clear of the old mag) until the strike has swept the old mag
## out, then squared up under the well for the hook.
static func _fresh_xf(s: float, r, rest: Transform3D) -> Transform3D:
	var k: float = r._kf1(s, [[0.40, 1.0], [S_SHOVE, 1.0], [S_DROP + 0.08, 0.0]])
	var x := _fresh_at(s, r, rest)
	if k < 0.0005:
		return x
	var pv := Vector3(0.0136, 0.0, 0.0)
	var yb := Basis(Vector3.UP, FRESH_YAW * k)
	x.origin += Vector3(FRESH_SIDE * k, 0.0, 0.0)
	return x * Transform3D(yb, pv - yb * pv)


static func _fresh_at(s: float, r, rest: Transform3D) -> Transform3D:
	var nose := Transform3D(Basis(Vector3.RIGHT, NOSE_TILT), NOSE)
	if s < S_PADDLE:
		# up from the pouch, nose first, to just behind the paddle's tip
		var at := Vector3(0.0, NOSE.y, NOSE.z + PADDLE_GAP)
		var off: Vector3 = r._kf(s, [[0.40, Vector3(-0.05, -0.26, 0.10)], [0.6, Vector3(-0.03, -0.12, 0.06)], [0.68, at + Vector3(-0.012, -0.03, 0.004)], [S_PADDLE, at]])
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


## Pose p moved by v (gun space), its fingers loosened to `opn` (0 the hold .. 1 open) if given.
static func _moved(p: Dictionary, v: Vector3, opn: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if opn >= 0.0:
		var f: Array = (p["f"] as Array).duplicate()
		f[0] = opn
		o["f"] = f
	return o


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


## One finger joint (bone `bn`) curled `a` rad further (the others as they are).
static func _joint(sk: Skeleton3D, bn: String, a: float) -> void:
	if absf(a) < 0.0005:
		return
	var axes: Dictionary = WM._hand_rig(String(sk.get_meta("side", "l")))["axes"]
	var bi := sk.find_bone(bn)
	sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion(axes[bn], a))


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


## Pose p turned `a` rad about `axis` (gun space) about its own origin.
static func _turned(p: Dictionary, axis: Vector3, a: float) -> Dictionary:
	var o := p.duplicate()
	o["q"] = Quaternion(axis.normalized(), a) * (p["q"] as Quaternion)
	return o


## Pose p with its second hold (the mag grip) only `hw` of the way in: the fingers off the mag.
static func _eased(p: Dictionary, hw: float) -> Dictionary:
	var o := p.duplicate()
	o["hw"] = hw
	return o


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
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [1.48, w_r], [1.62, w_r * 0.2], [1.95, Vector3.ZERO]])
	else:
		var k_p := Vector3(-0.03, 0.03, 0.0)     # the rack: rolled back the other way, the handle up to the eye
		var k_r := Vector3(0.05, 0.1, 0.35)
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.32, w_p], [S_DROP, w_p + Vector3(0.0, 0.0, 0.004)],
			[S_SEAT, w_p + Vector3(0.0, 0.006, 0.0)], [1.38, w_p], [1.62, k_p], [S_STOP, k_p + Vector3(0.0, 0.0, 0.008)],
			[1.95, k_p], [2.58, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.03)], [0.32, w_r], [0.9, w_r + Vector3(0.02, 0.0, -0.03)],
			[S_SEAT, w_r + Vector3(0.04, 0.0, 0.0)], [1.36, w_r], [1.62, k_r], [S_LET, k_r + Vector3(-0.03, 0.0, 0.0)],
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
	var rest_mag := rest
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
	# ---- the support hand, placed by its palm (the rig's hand toolkit): off the handguard out to
	# the left and down to the pouch, the fresh mag in its baked "mag" hold (the palm on its left
	# side, the fingers round its front, the thumb on its back) from there to the tug (on an empty,
	# through the rack), then down, forward under the handguard and up onto the hold
	var lh: Node3D = m["lh"]
	var hrest: Dictionary = r.hand_rest(m, "l")
	var seated: Transform3D = mag.transform if s >= S_SEAT else fx
	var let_go := 1.42 if not empty else RK_OFF
	var back := let_go + 0.36 if not empty else RK_BACK
	var p: Dictionary
	if s < 0.40:
		var take: Dictionary = r.hand_on(m, "l", _fresh_xf(0.40, r, rest_mag), "mag")
		p = r.hand_path(s, _vfg_snap(m, [[0.02, hrest], [0.06, _moved(hrest, Vector3(0.0, -0.022, 0.0), 0.4)], [0.12, _moved(hrest, Vector3(-0.055, -0.04, 0.0), 0.5)], [0.2, _moved(hrest, Vector3(-0.09, -0.12, 0.06), 0.6)],
			[0.34, _eased(_moved(take, Vector3(0.0, -0.03, 0.02), 0.5), 0.3)], [0.40, take]]))
	elif s < let_go:
		p = r.hand_on(m, "l", seated, "mag")
	elif empty:
		# empty: the rack, the support hand's over-the-top way (the firing hand keeps its grip):
		# off the seated mag (its fingers opened off it first), out to the left and up beside the
		# receiver, over it palm down; the fingers curl down its right side and hook the handle's
		# knob from in front; a full pull to the rear stop, let go (up off it, the fingers open),
		# then out to the left, down past the handguard's side and up onto the hold from below
		var on2: Dictionary = r.hand_on(m, "l", rest_mag, "mag")
		var br: Vector3 = m["bolt_rest"]
		var k0: Dictionary = r.hand_pose(m, "l", br + RK_AT + Vector3(0.0, 0.008, 0.0), "hook", RK_N, RK_ARM, RK_F, 1.0)
		var k1: Dictionary = r.hand_pose(m, "l", br + RK_AT + Vector3(0.004, 0.032, 0.0) + Vector3(0.0, 0.0, STROKE), "hook", RK_N, RK_ARM, RK_F, 1.0)
		p = r.hand_path(s, [[let_go, on2], [let_go + 0.07, on2], [let_go + 0.11, _free(_moved(on2, Vector3(-0.035, -0.01, 0.0)))],
			[let_go + 0.16, _free(_moved(on2, Vector3(-0.085, 0.14, 0.0)))], [S_RACK - 0.09, _moved(k0, Vector3(-0.06, 0.03, -0.01), 0.8)], [S_RACK - 0.045, _moved(k0, Vector3(-0.015, 0.05, -0.01), 0.8)],
			[S_RACK - 0.02, _moved(k0, Vector3(0.0, 0.008, -0.006), 0.3)], [S_RACK, k0], [S_STOP, k1], [S_LET, k1],
			[S_LET + 0.04, _moved(k1, Vector3(-0.012, 0.04, 0.0), 0.8)], [S_LET + 0.13, _moved(k1, Vector3(-0.13, 0.03, -0.06), 0.6)]]
			+ _vfg_snap(m, [[back - 0.2, _moved(hrest, Vector3(-0.09, -0.01, 0.0), 0.6)], [back - 0.1, _moved(hrest, Vector3(-0.025, -0.055, 0.0), 0.45)],
			[back - 0.04, _moved(hrest, Vector3(-0.002, -0.018, 0.0), 0.3)], [back, hrest]]))
	else:
		# (still in the mag hold, its fingers opened off the mag below, out to the left and down;
		# then free, down and forward under the handguard, up onto the hold from below)
		var on2: Dictionary = r.hand_on(m, "l", rest_mag, "mag")
		var head := [[let_go, on2], [let_go + 0.07, on2], [let_go + 0.13, _moved(on2, Vector3(-0.024, -0.02, 0.0))]]
		p = r.hand_path(s, head + _vfg_snap(m, [[back - 0.1, _turned(_moved(hrest, Vector3(-0.038, -0.052, 0.0), 0.5), Vector3(0, 0, 1), RET_ROLL)],
			[back - 0.04, _moved(hrest, Vector3(-0.006, -0.024, 0.0), 0.3)], [back, hrest]]))
	r.hand_apply(m, p, true)
	if lh != null and lh.has_meta("hand_skel"):
		var lsk: Skeleton3D = lh.get_meta("hand_skel")
		# the index finger's tip hooked in round the fresh mag's front, off the old mag's back, while
		# the fresh one strikes it (let go the moment the old one drops); letting go of the seated
		# mag, every finger opens off it first
		var ix: float = r._kf1(s, [[0.76, 0.0], [0.79, 1.0], [S_DROP + 0.01, 1.0], [S_DROP + 0.03, 0.0]])
		# (while it is still in the mag's hold: hw then fades to the next pose's own fingers)
		var opn: float = r._kf1(s, [[let_go, 0.0], [let_go + 0.07, 1.0]]) * float(p["hw"]) if s > let_go and p["hold"] == "mag" else 0.0
		# (straightened at the knuckles too: the fingers swing forward off its front face instead of
		# being dragged through it as the hand leaves to the left; the thumb lifts off its back)
		for f in range(2, 6):
			_bend(lsk, f, -0.8 * opn)
		_bend(lsk, 1, -0.3 * opn)
		_unwrap(lsk, 2, -IX_CURL * ix)
	if lh != null and lh.has_meta("hand_skel") and (not (p["pos"] as Vector3).is_equal_approx(hrest["pos"]) or float(p["hw"]) > 0.0):
		# the backstop: nothing of the hand inside the gun or a magazine
		# (all at once, so a push out of one part never drives the hand into another; the magazine
		# the hand holds by its baked hold is left out once the grip is fully on it)
		var held: Node3D = fresh if fresh.visible else mag
		var parts: Array = ["body"]
		for it: Node3D in [mag, fresh]:
			if it.visible and (it != held or float(p["hw"]) < 0.99 or (s > S_PADDLE - 0.08 and s < S_DROP + 0.04)):
				parts.append(it)
		r._clear_hand(m, "l", parts)
	# ---- the carrier: on an empty, drawn back by the support hand to its rear stop, let go: it flies
	# home on its spring
	if empty and s >= S_RACK and s < S_HOME:
		r.bolt_hold = r._kf1(s, [[S_RACK, 0.0], [S_STOP, STROKE], [S_LET, STROKE], [S_HOME, 0.0]])
	# ---- the firing hand keeps its grip throughout: the trigger finger off the trigger (lifted to
	# the front of the guard)
	var rh: Node3D = m.get("rh")
	if rh != null:
		rh.transform = m["rh_rest"]
		var off: float = r._kf1(s, [[0.0, 0.0], [0.12, 1.0], [_design(r) - 0.25, 1.0], [_design(r) - 0.08, 0.0]])
		if rh.has_meta("hand_skel"):
			# (lifted off the blade and down to the front of the guard: straightened any further,
			# its root would rise into the receiver's underside)
			WM.digit(rh.get_meta("hand_skel"), 2, -0.1, off, -0.2)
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
		_snd(r, "pat", s, RK_BACK, 0.0, -9.0, false)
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
