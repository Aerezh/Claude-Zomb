## The RPG-7's reload (scripts/guns/rpg.gd builds the launcher, tools/blender/rpg7.py the model): an
## RPG-7V with a PGO-7 sight, loaded solo with a pre-assembled PG-7V round (the PG-7P booster already
## screwed on, its fins folded inside it).
##
##
## The real procedure (a solo gunner, the round pre-assembled; the RPG-7 is muzzle-loaded and fires
## only from the right shoulder, the PGO-7 on the tube's left):
##   - safety ON: the cross-bolt in the trigger housing pushed through to the right (SAFE; pushed
##     LEFT to fire), the hammer DOWN (it is never cocked while loading);
##   - the launcher comes off the shoulder: the right hand keeps the trigger grip, the muzzle swings
##     forward, left and up within reach of the left hand, the rear drops by the right hip;
##   - the left hand takes the round from the carrier, held by the warhead's base / motor (never by
##     the nose fuze), and slides the PG-7P booster in at the MUZZLE, tail first, straight along the
##     bore: only the booster and the folded fins inside it go in (~0.58 m here); the warhead and the
##     motor's nozzle ring stay outside;
##   - the round is turned until its key stud drops into the notch at 12 o'clock on the muzzle face
##     (that indexes the booster's primer under the firing pin) and pushed the last cm home;
##   - the fuze's nose cap is pulled off forward (with it, on this model, its safety pin / pull ring;
##     on the real fuze a separate pin is pulled by its tape: one gesture here);
##   - back onto the right shoulder; as part of the firing sequence the right thumb cocks the external
##     hammer (it catches on the sear), the eye goes to the PGO-7, the safety is pushed to FIRE.
## Sources: the research brief's RPG-7 section and scratchpad me/research/rpg.json (from prior
## knowledge: the Soviet "Nastavlenie po strelkovomu delu: RPG-7 i RPG-7D", Rottman's Osprey "The
## Rocket Propelled Grenade", Grau's "The RPG-7 on the Battlefield of Today and Tomorrow"), checked
## here by search: Small Arms Review "Raffica special: the RPG-7 system" and SA Defense Journal "The
## RPG-7 System Primer" ("the grenade is then inserted into the launcher muzzle with the small
## projection mating with a notch in the muzzle to line up the ignition cap with the percussion
## hammer"; "ensure the push through safety is to the right and the hammer is not cocked" before
## "Load"; "the operator cocks the hammer, takes careful aim, pushes the safety to the left, then,
## squeezing the trigger, he fires"; the cap and pin "before or after loading is local command
## doctrine", the pin pulled with its tape); Erik Lawrence's "Practical Guide to the Operational Use
## of the RPG-7" (listing). The Ukrainian manual (Nastanova zi striletskoi spravy RPH-7) could not be
## fetched from this session.
##
## Length (game balance: it was 3.0 s): 3.5 s (+17%). The launcher holds one round, so every reload
## is an empty one (there is no partial: with a round in, the rig won't start one); the real drill
## adds two steps the old one skipped, the cap and the hammer, inside the +25% an empty reload may take.
## Beats (s):
##   0.00-0.07  anticipation: the launcher dips a touch; the right index comes off the trigger and
##              pushes the safety to SAFE (the tick at 0.10), then lies straight along the housing
##   0.04-0.40  the left hand lets go of the rear grip, opens and drops to the carrier at the left hip
##              (out of view); meanwhile the launcher comes off the shoulder and swings into the
##              loading pose by 0.48: the rear down under the right arm, the muzzle forward-left and up
##              in front of the chest (up 29 deg, turned in 49), the muzzle's top (the notch) toward
##              the eyes, held one-handed (sags); the muzzle and the front of the tube stay in view
##              while the round goes in (turned in further, the launcher dropped out of the view)
##   0.46       the round pulled from the carrier ("grab")
##   0.46-0.96  carried up from below-left, booster first, the fist closed round the motor body
##              (the forearm square to the round), out to the left of the tube
##   0.96-1.10  across into line ahead of the muzzle; the booster's tail drops into the bore ("insert":
##              its knock on the rim at 1.10, then the long scrape down the tube)
##   1.10-1.66  the round slid ~55 cm down the bore, the left arm pushing it home; the launcher braced
##              (a small shove back at 1.14)
##   1.66-1.82  the stud meets the muzzle face 2.8 cm short: the hand turns the round ~30 deg, hunting,
##              until the stud drops into the notch ("clock", its click at 1.82)
##   1.82-1.90  the last push home ("seat", the kick)
##   1.93-2.13  the hand off the motor and along the round to the nose in one sweep (out from its
##              axis, clear of the warhead); 2.13-2.20 the thumb and index pads close on the fuze cap
##   2.20-2.27  the cap pulled off forward ("cap" pop at 2.27); 2.34 it is flicked away to the left
##              (debris; it lands ~0.45 s later, "capland")
##   2.34-2.95  the launcher swings back onto the right shoulder (with a small settle at 2.95); the
##              left hand goes down under the tube and comes up onto the rear grip from below and to
##              the left (under the right forearm), its fingers eased open, closing on it by 2.95
##   2.50-2.86  the right thumb lifts off the grip, swings up behind the housing (never through it) and
##              presses the spur down and back past the sear from above and behind, the hand riding
##              8 mm up the grip; it catches at 2.74 ("cock", a jolt), the thumb back down under the
##              cocked hammer to its hold: COMMIT, the round is credited
##   3.08-3.50  the right index pushes the safety to FIRE (the tick at 3.16) and stays straight along
##              the housing, off the trigger, to the end (the hold puts it on the trigger)
## Interrupted (a weapon switch) before 2.74 nothing is credited and the round goes back in the carrier
## (its cap still on); after it the round stays loaded (armed, hammer cocked: reset() shows it).
## Moving parts (scripts/guns/rpg.gd): "mag" (the PG-7V; position along the bore, turned about its
## axis), "nose_cap" (shown on the fresh round, pulled off, dropped; hidden on a seated, armed round),
## "hammer" (0 = down, fired; hammer_cock = cocked: the loaded launcher's rest), both hands and their
## fingers. The PGO-7's lens cover stays open (the sight is in use).
## Sounds: rpg_grab, rpg_seat (audio/reloads.py); rpg_insert, rpg_clock, rpg_cap, rpg_cock, rpg_safe,
## rpg_capland (audio/reload_rpg.py).

const Models = preload("res://scripts/weapon_models.gd")

const LEN := 3.5                  # the whole reload (s); the launcher only ever reloads empty
const VM := 0.72                  # the rig's viewmodel scale (the sway node)
const INS := 0.58                 # m of the booster that goes into the tube
const SHORT := 0.028              # m still out when the stud meets the muzzle face (before the clocking)
const TWIST := 0.55               # rad the round sits off the notch as it goes in
const HOLD_Z := -0.062            # grenade-local z of the left hand's grip (the rocket motor's body)
const HOLD_R := 0.027             # the motor body's radius there (m) + the skin's clearance
const CAP_Z := -0.335             # grenade-local z of the fuze cap (where the fingers pinch it)
const GRIP_RAKE := -0.16         # the trigger grip's rake (the builder's)
const CLEAR := ["body", "mag", "nose_cap", "hammer"]   # what the hands are kept out of
const DROP := 0.08                # rad at most the right forearm hangs toward the body while the launcher is down (clear of the rear grip)
const COCK_UP := 0.008            # m the right hand rides up its grip to cock the hammer
const SPUR_L := Vector3(0.0, 0.008, 0.024)     # the spur's top rear (hammer space), where the thumb's pad presses it down and back
const RH_THUMB := Vector3(-0.020, -0.072, -0.002)   # the thumb's pad on the hold (the builder's rh_thumb)
const THUMB_OFF := Vector3(-0.012, 0.0, 0.004)  # the pad first eased off the grip's left side
const THUMB_VIA_OUT := Vector3(0.05, -0.05, 0.06)   # ... and on its way back down, under the cocked hammer
const THUMB_VIA := Vector3(0.045, -0.03, 0.07)  # the pad on its way up behind the housing, clear of it
const SIDE_A := 3.75             # rad: where round the round's axis the left palm sits (below and to its left)
const LH_RAKE := -0.1             # the rear grip's rake (the builder's)
const GRIP_C := Vector3(0.0, -0.03, 0.111)   # a point on the rear grip's axis (root)
const ROUND_OUT := 0.011          # m the round's motor body is thicker than the rear grip (each side)
const F_ROUND := [0.25, 0.3, 0.25, 0.0, 0.0, 0.0, 0.0]      # the rear-grip fist eased open round the thicker motor body
const F_CAP := [0.4, 0.3, 0.7, 0.9, 1.0, 1.0, 0.0]         # the thumb and index pads pinching the cap, the rest tucked
const F_CAP_OPEN := [0.75, -0.2, -0.1, 0.3, 0.4, 0.5, 0.0]    # ... opened round it
const F_LOOSE := [0.0, -0.1, -0.2, -0.2, -0.2, -0.2, 0.0]    # the fist eased open on the rear grip (each finger straightened a little)
const RET_NEAR := Vector3(-0.05, -0.06, 0.0)       # the left hand's way back onto the rear grip: below and left of it
const RET_ON := Vector3(-0.015, -0.025, 0.0)        # ... just under it, the fingers still open

# beats (s)
const S_SAFE := 0.1               # right index: safety pushed to SAFE (the tick)
const S_GRAB := 0.46              # left hand at the carrier: the round pulled out
const S_IN := 1.1                 # the booster's tail drops into the muzzle
const S_TURN := 1.66              # the stud meets the muzzle face: the round is clocked round
const S_STUD := 1.82              # the stud drops into the notch
const S_SEAT := 1.9               # pushed home: COMMIT
const S_REACH := 2.13             # the hand at the nose cap
const S_PINCH := 2.2              # the fingers on the nose cap
const S_POP := 2.27               # the cap comes off the fuze
const S_FLICK := 2.34             # the cap let go
const S_COCK := 2.74              # the hammer catches on the sear
const S_FIRE := 3.16              # safety pushed to FIRE

# the loading pose (camera-space offsets from the gun's place; euler YXZ: +x muzzle up, +y muzzle
# left, +z rolled left side down): off the shoulder, the muzzle up and in front of the chest, the
# rear down by the right hip, the muzzle's top (its notch) toward the eyes
static var LOAD_P := Vector3(-0.15, -0.03, 0.07)
static var LOAD_R := Vector3(0.5, 0.85, 0.25)      # (muzzle up 29 deg, turned in 49, rolled 14)
# where the left hand finds the round (camera space: the carrier at the left hip, out of view)
const POUCH_CAM := Vector3(-0.36, -0.66, 0.06)
# the round's way up from it to the muzzle (camera space): low on the left, then out to the left of the tube
const CARRY_1 := Vector3(-0.5, -0.52, -0.12)
const CARRY_2 := Vector3(-0.62, -0.36, -0.3)


static func length(r, d: Dictionary, empty: bool) -> float:
	return LEN


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	# the tube is empty (the last round has gone): the fresh one is in the carrier, its cap on
	(m["mag"] as Node3D).visible = false
	var cap = m.get("nose_cap")
	if cap is Node3D:
		_rest_of(cap)
		(cap as Node3D).visible = true
	var ham = m.get("hammer")
	if ham is Node3D:
		(ham as Node3D).rotation.x = 0.0          # fired: the hammer is down on the firing pin
	r.reload_ev["rpg_loaded"] = false


static func reset(r, m: Dictionary) -> void:
	var loaded := false
	if String(r.DEFS[r.cur]["model"]) == "rpg":
		loaded = int(r.mags[r.cur]) > 0
	var cap = m.get("nose_cap")
	if cap is Node3D:
		(cap as Node3D).position = _rest_of(cap)
		(cap as Node3D).visible = false        # a loaded launcher's round is armed: its cap is off
	var ham = m.get("hammer")
	if ham is Node3D:
		(ham as Node3D).rotation.x = float(m.get("hammer_cock", 0.55)) if loaded else 0.0
	for hn in ["lh", "rh"]:
		var h = m.get(hn)
		if h is Node3D and (h as Node3D).has_meta("hand_skel"):
			(h as Node3D).set_meta("open_w", 0.0)
			Models.hand_open((h as Node3D).get_meta("hand_skel"), 0.0)


static func _rest_of(n: Node3D) -> Vector3:
	if not n.has_meta("rpg_rest"):
		n.set_meta("rpg_rest", n.position)
	return n.get_meta("rpg_rest")


# ---- timing helpers

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _seg(s: float, a: float, b: float) -> float:
	return _ease((s - a) / maxf(b - a, 0.0001))


## Fire `ev` (once per `key`) so its hit, `hit_at` s into it, lands at second `s_hit`.
static func _at(r, key: String, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	if r._once("snd_" + key, s >= s_hit - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_rpg_" + ev, vol, 0.04)


static func _world_mat(r, mat: Material) -> Material:
	for src in r._vm_mats:
		if r._vm_mats[src] == mat:
			return src
	return mat


# ---- the hands: placed by their palms with the rig's r.hand_pose / hand_apply (the palm's facing
# in root space, the forearm in camera space, a grip point on a spot; the wrist relaxed away from the grips)

## The parts the hands are kept out of (sampled as the gun is built): the round and the launcher.
static func clear_parts() -> Array:
	return CLEAR


## A left-hand pose (r.hand_pose) with the wrist relaxed straight.
static func _pose(r, m: Dictionary, at: Vector3, grip: String, nw: Vector3, arm: Vector3, fingers: Array, w: float = 1.0) -> Dictionary:
	return r.hand_pose(m, "l", at, grip, nw.normalized(), arm.normalized(), fingers, w)


## The left fist's hold on the rear grip carried over onto the round (the round's axis is root Z): the
## grip's axis onto the round's (the thumb toward the nose), the palm's side of the grip onto `side`
## (root space, from the round's axis), moved out by the round's extra thickness; fingers `f` on top.
static func _on_round(p_rest: Dictionary, center: Vector3, side: Vector3, f: Array) -> Dictionary:
	var gu := Vector3(0.0, cos(LH_RAKE), sin(LH_RAKE))
	var gx := Vector3(1.0, 0.0, 0.0)
	var g_b := Basis(gx, gu, gx.cross(gu))
	var yn := Vector3(0.0, 0.0, -1.0)
	var xn := -side.normalized()
	xn = (xn - yn * xn.dot(yn)).normalized()
	var r_b := Basis(xn, yn, xn.cross(yn))
	var rot: Basis = r_b * g_b.inverse()
	var q: Quaternion = (rot * Basis(p_rest["q"] as Quaternion)).orthonormalized().get_rotation_quaternion()
	var pos: Vector3 = center + rot * ((p_rest["pos"] as Vector3) - GRIP_C) + side.normalized() * ROUND_OUT
	return {"side": "l", "q": q, "pos": pos, "off": Vector3.ZERO, "f": f, "w": 0.0, "hold": "", "hw": 0.0, "aims": []}


## Pose p (its bearing kept) moved so its pinch point (between the thumb's and the index's pads, with
## fingers `f`) is on `at` (root space).
static func _grip_at(r, m: Dictionary, p: Dictionary, at: Vector3, f: Array) -> Dictionary:
	var off: Vector3 = r.hand_frame(m, "l", f).get("pinch", Vector3.ZERO)
	var q := p.duplicate()
	q["pos"] = at - Basis(p["q"] as Quaternion) * off
	q["off"] = off
	q["f"] = f
	return q


## A pose moved by `off` (root space), fingers `f`.
static func _moved(p: Dictionary, off: Vector3, f: Array) -> Dictionary:
	var q := p.duplicate()
	q["pos"] = (p["pos"] as Vector3) + off
	q["f"] = f
	q["w"] = 0.4
	return q


## A camera-space point in the gun's root space (the gun at its anchor plus `dp`, turned by r.r).
static func _cam2root(r, d: Dictionary, dp: Vector3, v: Vector3) -> Vector3:
	return Basis.from_euler(r.r).inverse() * (v - ((d["pos"] as Vector3) + dp)) / VM


# ---- the timeline

static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var s := e
	var war: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var cap = m.get("nose_cap")
	var ham = m.get("hammer")

	# ---- the launcher: off the shoulder into the loading pose, held there one-handed while the
	# round is fetched (a slight sag), braced against the push, then back onto the shoulder
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.07, Vector3(0.006, -0.012, 0.008)],
		[0.48, LOAD_P], [0.8, LOAD_P + Vector3(0.0, -0.012, 0.004)], [1.08, LOAD_P + Vector3(0.0, -0.004, 0.0)],
		[1.6, LOAD_P + Vector3(0.0, -0.01, 0.008)], [1.9, LOAD_P + Vector3(0.0, -0.006, 0.006)],
		[S_FLICK, LOAD_P + Vector3(0.0, 0.004, 0.0)], [2.66, Vector3(-0.1, 0.012, 0.035)], [2.95, Vector3(0.004, -0.012, 0.012)],
		[3.2, Vector3.ZERO], [LEN, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.07, Vector3(-0.05, -0.02, 0.02)],
		[0.48, LOAD_R], [0.8, LOAD_R + Vector3(-0.05, 0.01, 0.0)], [1.08, LOAD_R + Vector3(-0.01, 0.0, 0.0)],
		[1.6, LOAD_R + Vector3(-0.03, 0.0, 0.0)], [1.9, LOAD_R], [S_FLICK, LOAD_R + Vector3(0.02, 0.0, 0.0)],
		[2.66, Vector3(0.2, 0.55, 0.07)], [2.95, Vector3(-0.035, -0.02, 0.0)], [3.2, Vector3.ZERO], [LEN, Vector3.ZERO]])
	r._pose_r = dr

	# ---- the round: hidden until the hand is at the carrier; carried up beside the tube, parallel to
	# it (nose up), across into line over the muzzle, the booster slid in, clocked round until the
	# stud drops into the notch, pushed home
	var ins := 0.0                  # how far it still stands out of its seat (m, along the bore)
	var tw := 0.0                   # its turn about its axis off the notch
	var held := Vector3.ZERO        # the hand's grip point (root space) while it carries it
	var carrying := s < S_IN
	var pouch: Vector3 = _cam2root(r, d, dp, POUCH_CAM)
	var g_in: Vector3 = rest.origin + Vector3(0.0, 0.0, -INS + HOLD_Z)    # the grip point as the tail drops in
	if carrying:
		# (up from the hip along the left, low, clear of the face: the way is set in camera space)
		held = r._kf(s, [[S_GRAB, pouch], [0.7, _cam2root(r, d, dp, CARRY_1)], [0.88, _cam2root(r, d, dp, CARRY_2)],
			[1.04, g_in + Vector3(-0.02, -0.01, -0.03)], [S_IN, g_in]])
		tw = TWIST
	elif s < S_TURN:
		var k := (s - S_IN) / (S_TURN - S_IN)
		ins = lerpf(INS, SHORT, k * k * (3.0 - 2.0 * k) * 0.85 + k * 0.15)
		tw = TWIST
	elif s < S_STUD:
		ins = SHORT
		var k := _seg(s, S_TURN, S_STUD - 0.01)
		tw = TWIST * (1.0 - k) + 0.04 * sin(k * PI * 3.0) * (1.0 - k)
	elif s < S_SEAT:
		ins = SHORT * (1.0 - _seg(s, S_STUD, S_SEAT))
		tw = 0.0
	var gb := Basis(Vector3.BACK, tw)
	if carrying:
		war.position = held - Vector3(0.0, 0.0, HOLD_Z)
	else:
		war.position = rest.origin + Vector3(0.0, 0.0, -ins)
		held = war.position + Vector3(0.0, 0.0, HOLD_Z)
	war.basis = gb
	if r._once("show", s >= S_GRAB):
		war.visible = true
	_at(r, "grab", "grab", s, S_GRAB + 0.02, 0.0, -6.0)
	_at(r, "insert", "insert", s, S_IN, 0.0, -6.0)
	_at(r, "clock", "clock", s, S_STUD, 0.05, -5.0)
	_at(r, "seat", "seat", s, S_SEAT, 0.0, -1.0)
	if r._once("push_kick", s >= S_IN + 0.04):
		r.rv += Vector3(-0.12, 0.0, 0.0)
	# the round is home: the kick (not yet the commit: its cap is still on and the hammer down)
	if r._once("seat_kick", s >= S_SEAT):
		r.reload_slam = true
		r.rv += Vector3(-0.35, 0.05, 0.12)
		r.pv += Vector3(0.0, -0.25, 0.1)
	# COMMIT once the hammer catches (cap off, cocked: the state reset() shows for a loaded
	# launcher), so a switch from here on keeps the round; before it the round goes back
	if r._once("commit", s >= S_COCK):
		r._commit_rounds()
		r.reload_ev["rpg_loaded"] = true

	# ---- the fuze's safety cap: pinched, pulled off forward, flicked away to the left
	if cap is Node3D:
		var c: Node3D = cap
		var c0: Vector3 = _rest_of(c)
		var pull: float = float(m.get("cap_off", 0.03)) * _seg(s, S_PINCH + 0.02, S_POP) + 0.05 * _seg(s, S_POP, S_FLICK)
		c.position = c0 + Vector3(0.0, 0.0, -pull)
		if r._once("cap_drop", s >= S_FLICK):
			_drop_cap(r, c)
		if s >= S_FLICK:
			c.visible = false
	_at(r, "cap", "cap", s, S_POP, 0.0, -7.0, false)

	# ---- the hammer: drawn down and back by the right thumb until the sear catches it
	if ham is Node3D:
		var hk: float = float(m.get("hammer_cock", 0.55))
		(ham as Node3D).rotation.x = hk * r._kf1(s, [[S_COCK - 0.16, 0.0], [S_COCK - 0.02, 1.08], [S_COCK, 1.0]]) if s < S_COCK + 0.01 else hk
	_at(r, "cock", "cock", s, S_COCK, 0.08, -3.0)
	if r._once("cock_kick", s >= S_COCK):
		r.rv += Vector3(0.12, 0.0, -0.06)

	_at(r, "safe1", "safe", s, S_SAFE, 0.0, -9.0, false)
	_at(r, "safe2", "safe", s, S_FIRE, 0.0, -9.0, false)

	# ---- the left hand: off the rear grip, down to the carrier, up with the round held round the
	# rocket motor's body (never the fuze or the warhead), its forearm square to the round; pushes it in
	# and turns it, then forward to the nose cap, and back down to the rear grip as the launcher goes
	# back onto the shoulder
	var lh: Node3D = m.get("lh")
	if lh != null:
		var p_rest: Dictionary = r.hand_rest(m, "l")
		# (the fingers open off the grip's front first, the palm still on it; then the hand comes off to the left)
		var rel_loose := _moved(p_rest, RET_ON, F_LOOSE)
		rel_loose["w"] = 0.0          # (the wrist keeps the hold's bend while the hand is still by the grip)
		var rel_open := _moved(p_rest, Vector3(-0.045, -0.01, -0.03), [0.55, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var c2r: Basis = r._cam_to_root(m)
		# the palm under the motor body's lower left, the fingers round its top right, the thumb along
		# it toward the nose
		# (taken from the carrier a little further round, so the forearm isn't turned past its limit low by the hip)
		var sa: float = SIDE_A - 0.3 * (1.0 - _seg(s, S_GRAB, 0.8))
		var side := gb * Vector3(cos(sa), sin(sa), 0.0)
		var g_hold := _on_round(p_rest, held, side, F_ROUND)
		var pouch_nw: Vector3 = c2r * Vector3(0.6, 0.0, -0.4)
		var pouch_arm := Vector3(-0.2, -0.9, 0.3)
		var p_pouch := _pose(r, m, pouch + side * HOLD_R, "palm", pouch_nw, pouch_arm, [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var p: Dictionary
		# (always the same parts: the grids started as the gun is built are the ones used)
		var clear := CLEAR
		if s < S_GRAB:
			p = r.hand_path(s, [[0.04, p_rest], [0.09, rel_loose], [0.15, rel_open], [0.4, p_pouch]])
		elif s < 0.62:
			# (it has the round now: the palm stays on it while the wrist turns it up into line)
			p = g_hold
		elif s < S_SEAT + 0.05:
			p = g_hold
		else:
			# (off the round and along it to its nose in one sweep, out from its axis on the way, clear of the
			# warhead's bulge; the thumb and index pads pinch the fuze cap's sides, pull it off forward and flick
			# it away; then the hand comes back under the tube and up onto the rear grip from below, under the
			# right forearm)
			var cap_c: Vector3 = war.position + Vector3(0.0, 0.0, CAP_Z - 0.006)
			var fwd := Vector3(0.0, 0.0, -1.0)
			# (the hand keeps its bearing on the round: it slides along it to the nose, so the forearm doesn't twist)
			var c_reach := _grip_at(r, m, g_hold, cap_c + side * 0.03 + fwd * -0.01, F_CAP_OPEN)
			var c_pinch := _grip_at(r, m, g_hold, cap_c + fwd * 0.006, F_CAP)    # (the pads on the cap, the thumb clear of the fuze behind it)
			var c_pull := _grip_at(r, m, g_hold, cap_c + fwd * (float(m.get("cap_off", 0.03)) + 0.01), F_CAP)
			var c_flick := _grip_at(r, m, g_hold, cap_c + fwd * 0.08 + side * 0.06, F_CAP_OPEN)
			var p_way := _pose(r, m, Vector3(-0.12, -0.16, -0.05), "palm", Vector3(1.0, 0.3, 0.0), Vector3(-0.3, -0.9, 0.3), [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			var p_near := _moved(p_rest, RET_NEAR, [0.55, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			var p_on := _moved(p_rest, RET_ON, F_LOOSE)
			p_on["w"] = 0.0
			if s < S_REACH:
				var k: float = _seg(s, S_SEAT + 0.03, S_REACH)
				p = r.hand_mix(g_hold, c_reach, k)
				p["pos"] = (p["pos"] as Vector3) + side * 0.05 * sin(PI * k)
				p["f"] = (r.hand_mix(g_hold, c_reach, minf(k * 3.0, 1.0))["f"])
			else:
				p = r.hand_path(s, [[S_REACH, c_reach], [S_PINCH, c_pinch], [S_POP, c_pull], [S_FLICK, c_flick],
					[2.55, p_way], [2.82, p_near], [2.9, p_on], [2.95, p_rest]])
		# (on and off the rear grip the hand is kept clear by moving it out to the left)
		var push := Vector3.ZERO
		r.hand_apply(m, p, true, clear, push)

	# ---- the right hand stays on the trigger grip (its forearm hanging toward the body about the wrist
	# while the launcher is off the shoulder): the index straight along the housing (off the trigger,
	# onto the safety and back), the thumb's pad on the hammer's spur, drawing it down to cock it
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		var sk: Skeleton3D = rh.get_meta("hand_skel")
		var drop: float = r._kf1(s, [[0.0, 0.0], [0.3, 1.0], [2.5, 1.0], [2.9, 0.0]])
		if drop > 0.001:
			r._drop_forearm(m, DROP * drop)
		else:
			rh.transform = m["rh_rest"]
			r._lift_forearm(m)
		rh.set_meta("open_w", -1.0)
		Models.hand_open(sk, 0.0)
		# (the index straight along the housing, off the trigger: onto the safety and back, and it stays
		# off the trigger to the end; the hold puts it on the trigger once the launcher is up and ready)
		var ix: float = r._kf1(s, [[0.0, 0.0], [0.02, 0.0], [0.03, -0.5], [0.06, -0.55], [S_SAFE, -0.35], [0.16, -0.6], [S_FIRE - 0.08, -0.6], [S_FIRE, -0.35], [3.3, -0.35]])
		Models.digit(sk, 2, ix, 1.0)
		# (the ring finger eased a touch off the housing's flank while the hand works)
		Models.digit(sk, 4, -0.12 * smoothstep(0.0, 0.1, s) * (1.0 - smoothstep(3.4, LEN, s)), 1.0)
		# (to cock it the hand rides a little up the grip, the fingers easing, so the thumb reaches up the
		# hammer's left side to the spur, hooks its rear and draws it down and back)
		var up_w: float = r._kf1(s, [[S_COCK - 0.2, 0.0], [S_COCK - 0.14, 1.0], [S_COCK, 1.0], [S_COCK + 0.06, 0.0]])    # (back down the grip as soon as the sear has caught, before the thumb swings back under the hammer)
		if up_w > 0.001:
			rh.position += Vector3(0.0, cos(GRIP_RAKE), -sin(GRIP_RAKE)) * COCK_UP * up_w
			# (the middle, ring and little fingers ease off the grip's front and the housing as the hand rides up)
			Models.digit(sk, 3, -0.2 * up_w, 1.0)
			Models.digit(sk, 4, -0.12 - 0.25 * up_w, 1.0)
			Models.digit(sk, 5, -0.25 * up_w, 1.0)
		var th: float = r._kf1(s, [[S_COCK - 0.24, 0.0], [S_COCK - 0.14, 1.0], [S_COCK + 0.04, 1.0], [S_COCK + 0.12, 0.0]])
		if th > 0.002 and ham is Node3D:
			var hx: Transform3D = (ham as Node3D).transform
			# (the thumb's pad leaves its hold below the hammer, swings out and up behind the housing, clear of
			# it, and comes down onto the spur from above and behind: it never passes through the hammer)
			var spur: Vector3 = hx * SPUR_L
			var via: Vector3 = THUMB_VIA if s < S_COCK else THUMB_VIA_OUT     # (back down under the cocked spur)
			var u := clampf(th, 0.0, 1.0)
			var tgt: Vector3 = (RH_THUMB + THUMB_OFF * minf(u * 4.0, 1.0)).lerp(via, u).lerp(via.lerp(spur, u), u)
			r.hand_aim(m, "r", 1, tgt, smoothstep(0.0, 0.25, th), 0.8, 0.3, 0.2)
			r._clear_hand(m, "r", CLEAR)
	return [dp, dr]


## The fuze cap let go: it falls away into the world (and lands a moment later).
static func _drop_cap(r, c: Node3D) -> void:
	var mi: MeshInstance3D = null
	for k in c.get_children():
		if k is MeshInstance3D:
			mi = k
			break
	if mi == null or mi.mesh == null:
		return
	var xf: Transform3D = mi.global_transform
	var cb: Basis = r.camera.global_basis
	var vel: Vector3 = r.player.velocity + cb * Vector3(-1.1, 0.4, -0.3)
	var rb = Fx.debris(mi.mesh, _world_mat(r, mi.material_override), Transform3D(xf.basis.orthonormalized(), xf.origin),
		Vector3(0.03, 0.03, 0.03), vel, Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 5.0, 0.03)
	if rb != null:
		var w: WeakRef = weakref(rb)
		r.get_tree().create_timer(0.45, false).timeout.connect(func() -> void:
			var o = w.get_ref()
			if o:
				Sfx.play3d("r_rpg_capland", (o as Node3D).global_position, -12.0, 0.12, 15.0))
