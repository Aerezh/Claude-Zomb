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
##              loading pose by 0.48: muzzle up ~26 deg and round to the left (~75 deg), the rear down
##              by the right hip, the muzzle's top (the notch) toward the eyes, held one-handed (sags)
##   0.46       the round pulled from the carrier ("grab")
##   0.46-0.96  carried up from below-left, booster down, beside the tube (left of it, parallel)
##   0.96-1.10  across into line ahead of the muzzle; the booster's tail drops into the bore ("insert":
##              its knock on the rim at 1.10, then the long scrape down the tube)
##   1.10-1.66  the round slid ~55 cm down the bore, the left arm pushing it home; the launcher braced
##              (a small shove back at 1.14)
##   1.66-1.82  the stud meets the muzzle face 2.8 cm short: the hand turns the round ~30 deg, hunting,
##              until the stud drops into the notch ("clock", its click at 1.82)
##   1.82-1.90  the last push home ("seat", the kick)
##   1.95-2.14  the hand forward along the warhead to the nose; the fingers close round the fuze cap
##   2.14-2.23  the cap pulled off forward ("cap" pop at 2.23); 2.32 it is flicked away to the left
##              (debris; it lands ~0.45 s later, "capland")
##   2.32-2.95  the launcher swings back onto the right shoulder (with a small settle at 2.95); the
##              left hand goes down past the tube and closes on the rear grip again by 2.95
##   2.50-2.94  the right thumb draws the hammer down and back past the sear; it catches at 2.74
##              ("cock", a jolt), the thumb back round the grip: COMMIT, the round is credited
##   3.08-3.42  the right index pushes the safety to FIRE (the tick at 3.16), then onto the trigger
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
const HOLD_Z := -0.108            # grenade-local z of the left hand's grip (the warhead's base)
const HOLD_R := 0.034             # the warhead's radius there (m)
const CAP_Z := -0.335             # grenade-local z of the fuze cap (where the fingers pinch it)

# beats (s)
const S_SAFE := 0.1               # right index: safety pushed to SAFE (the tick)
const S_GRAB := 0.46              # left hand at the carrier: the round pulled out
const S_IN := 1.1                 # the booster's tail drops into the muzzle
const S_TURN := 1.66              # the stud meets the muzzle face: the round is clocked round
const S_STUD := 1.82              # the stud drops into the notch
const S_SEAT := 1.9               # pushed home: COMMIT
const S_PINCH := 2.14             # the fingers on the nose cap
const S_POP := 2.23               # the cap comes off the fuze
const S_FLICK := 2.32             # the cap let go
const S_COCK := 2.74              # the hammer catches on the sear
const S_FIRE := 3.16              # safety pushed to FIRE

# the loading pose (camera-space offsets from the gun's place; euler YXZ: +x muzzle up, +y muzzle
# left, +z rolled left side down): off the shoulder, the muzzle up and in front of the chest, the
# rear down by the right hip, the muzzle's top (its notch) toward the eyes
static var LOAD_P := Vector3(-0.2, 0.05, 0.04)
static var LOAD_R := Vector3(0.45, 1.3, 0.15)
# where the left hand finds the round (camera space: the carrier at the left hip, out of view)
const POUCH_CAM := Vector3(-0.36, -0.66, 0.06)
# the left forearm (camera space, from the fist toward the elbow) holding the round, and pinching the cap
static var ARM_G := Vector3(-0.55, -0.6, 0.55)     # (reaching out: the elbow off the left edge)
static var ARM_P := Vector3(-0.4, -0.75, 0.5)      # (pushed home: the elbow down out of view)
static var ARM_C := Vector3(-0.6, -0.55, 0.5)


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


# ---- the hands: each posed by where its palm faces (gun root space) and where its forearm runs
# (camera space, so it always comes up from below the view), a point of it put on a spot
# (the same scheme as scripts/reloads/revolver.gd)

static func _frame_of(h: Node3D) -> Dictionary:
	if h.has_meta("rpg_frame"):
		return h.get_meta("rpg_frame")
	var out := {"el": Vector3(0, -0.3, 1).normalized(), "n": Vector3(1, 0, 0), "palm": Vector3.ZERO, "thumb": Vector3.ZERO,
		"index": Vector3.ZERO, "mid": Vector3.ZERO, "heel": Vector3.ZERO, "pinch": Vector3.ZERO}
	if h.has_meta("elbow"):
		out["el"] = (h.get_meta("elbow") as Vector3).normalized()
	if h.has_meta("hand_skel"):
		var sk: Skeleton3D = h.get_meta("hand_skel")
		Models.hand_open(sk, 0.0)
		var wr: Vector3 = _bone(sk, "hand")
		var k2: Vector3 = _bone(sk, "f2_1")
		var k3: Vector3 = _bone(sk, "f3_1")
		var k5: Vector3 = _bone(sk, "f5_1")
		var t3: Vector3 = _tip(sk, 3)
		var f := (k3 - wr).normalized()
		var nn := f.cross(k5 - k2).normalized()
		if nn.dot(t3 - k3) < 0.0:
			nn = -nn
		out["n"] = nn
		out["palm"] = wr.lerp(k3, 0.6) + nn * 0.012
		out["heel"] = wr.lerp(k3, 0.22) + nn * 0.014
		out["thumb"] = _tip(sk, 1)
		out["index"] = _tip(sk, 2)
		out["mid"] = _tip(sk, 3).lerp(_tip(sk, 4), 0.5)
	h.set_meta("rpg_frame", out)
	return out


static func _bone(sk: Skeleton3D, b: String) -> Vector3:
	return sk.transform * sk.get_bone_global_pose(sk.find_bone(b)).origin


static func _tip(sk: Skeleton3D, f: int) -> Vector3:
	var sd := String(sk.get_meta("side", "r"))
	var js: Dictionary = Models._hr_cache["json"][sd]
	var tp: Array = js["tips"][str(f)]
	var h3: Vector3 = Models._hand_rig(sd)["heads"]["f%d_3" % f]
	var g: Transform3D = sk.get_bone_global_pose(sk.find_bone("f%d_3" % f))
	return sk.transform * (g * (Vector3(tp[0], tp[1], tp[2]) - h3))


static func _sq(nn: Vector3, el: Vector3) -> Basis:
	var z := nn.normalized()
	var x := (el - z * el.dot(z)).normalized()
	return Basis(x, z.cross(x), z)


## A pose: the hand's basis and position (root space) so its `grip` point lands on `at`, the palm
## facing `nw` (root), the forearm along `arm` (camera), turned `twist` about `axis`.
## Fingers: [open 0..1, thumb, index, middle, ring, little curls past that (rad), thumb spread].
static func _pose(r, h: Node3D, at: Vector3, grip: String, nw: Vector3, arm: Vector3, fingers: Array,
		twist: float = 0.0, axis: Vector3 = Vector3.ZERO) -> Dictionary:
	var fr: Dictionary = _frame_of(h)
	var to_root: Basis = Basis.from_euler(r.r).inverse()
	var b: Basis = _sq(to_root * arm, nw) * _sq(fr["el"], fr["n"]).inverse()
	if twist != 0.0 and axis != Vector3.ZERO:
		b = Basis(axis.normalized(), twist) * b
	var off: Vector3 = fr[grip] if grip != "" else Vector3.ZERO
	return {"pos": at - b * off, "q": b.get_rotation_quaternion(), "off": off, "f": fingers}


static func _rest(m: Dictionary, side: String) -> Dictionary:
	var rest: Transform3D = m["lh_rest"] if side == "l" else m["rh_rest"]
	return {"pos": rest.origin, "q": rest.basis.get_rotation_quaternion(), "off": Vector3.ZERO, "f": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}


static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	w = clampf(w, 0.0, 1.0)
	var fa: Array = a["f"]
	var fb: Array = b["f"]
	var f: Array = []
	for i in fa.size():
		f.append(lerpf(fa[i], fb[i], w))
	var qa: Quaternion = a["q"]
	var qb: Quaternion = b["q"]
	var q := qa.slerp(qb, w)
	var off: Vector3 = (a["off"] as Vector3).lerp(b["off"], w)
	var at_a: Vector3 = (a["pos"] as Vector3) + Basis(qa) * off
	var at_b: Vector3 = (b["pos"] as Vector3) + Basis(qb) * off
	return {"pos": at_a.lerp(at_b, w) - Basis(q) * off, "q": q, "off": off, "f": f}


static func _path(s: float, keys: Array) -> Dictionary:
	if s <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if s < float(keys[i][0]):
			var a: float = keys[i - 1][0]
			var b: float = keys[i][0]
			return _mix(keys[i - 1][1], keys[i][1], _ease((s - a) / maxf(b - a, 0.0001)))
	return keys[keys.size() - 1][1]


static func _apply(r, m: Dictionary, side: String, p: Dictionary) -> void:
	var h: Node3D = m["lh"] if side == "l" else m.get("rh")
	if h == null:
		return
	var rest: Transform3D = m["lh_rest"] if side == "l" else m["rh_rest"]
	var b := Basis(p["q"] as Quaternion)
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	r._hand(m, p["pos"], (rest.basis.inverse() * counter * b).get_euler(), side)
	var off: Vector3 = p["off"]
	h.position = (p["pos"] as Vector3) + b * off - h.basis * off
	if not h.has_meta("hand_skel"):
		return
	var sk: Skeleton3D = h.get_meta("hand_skel")
	var f: Array = p["f"]
	h.set_meta("open_w", -1.0)
	Models.hand_open(sk, f[0])
	for k in 5:
		if absf(f[k + 1]) > 0.002 or (k == 0 and absf(f[6]) > 0.002):
			Models.digit(sk, k + 1, f[k + 1], 1.0, f[6] if k == 0 else 0.0)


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
		[2.32, LOAD_P + Vector3(0.0, 0.004, 0.0)], [2.66, Vector3(-0.1, 0.012, 0.035)], [2.95, Vector3(0.004, -0.012, 0.012)],
		[3.2, Vector3.ZERO], [LEN, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.07, Vector3(-0.05, -0.02, 0.02)],
		[0.48, LOAD_R], [0.8, LOAD_R + Vector3(-0.05, 0.01, 0.0)], [1.08, LOAD_R + Vector3(-0.01, 0.0, 0.0)],
		[1.6, LOAD_R + Vector3(-0.03, 0.0, 0.0)], [1.9, LOAD_R], [2.32, LOAD_R + Vector3(0.02, 0.0, 0.0)],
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
		held = r._kf(s, [[S_GRAB, pouch], [0.62, pouch.lerp(Vector3(-0.15, -0.02, -0.4), 0.55)],
			[0.8, Vector3(-0.15, 0.0, -0.62)], [0.96, Vector3(-0.13, 0.03, -0.96)], [1.04, g_in + Vector3(-0.02, 0.006, -0.03)],
			[S_IN, g_in]])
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

	# ---- the left hand: off the rear grip, down to the carrier, up with the round held by the
	# warhead's base (never the fuze), pushes it in and turns it, then forward to the nose cap, and
	# back down to the rear grip as the launcher goes back onto the shoulder
	var lh: Node3D = m.get("lh")
	if lh != null:
		var p_rest := _rest(m, "l")
		var rel_open := p_rest.duplicate()
		rel_open["pos"] = (p_rest["pos"] as Vector3) + Vector3(-0.03, -0.04, 0.0)
		rel_open["f"] = [0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var to_root: Basis = Basis.from_euler(r.r).inverse()
		# round the warhead's base from its left, the fingers over its top (toward the eyes)
		var side := gb * Vector3(-1.0, 0.25, 0.0).normalized()
		var arm_g: Vector3 = ARM_G.lerp(ARM_P, clampf((INS - ins) / INS, 0.0, 1.0) if not carrying else 0.0)
		var g_hold := _pose(r, lh, held + side * HOLD_R, "palm", -side, arm_g, [0.35, 0.1, 0.15, 0.2, 0.25, 0.3, 0.0])
		var pouch_nw: Vector3 = to_root * Vector3(0.6, 0.0, -0.4)
		var pouch_arm := Vector3(-0.2, -0.9, 0.3)
		var p_pouch := _pose(r, lh, pouch + side * HOLD_R, "palm", pouch_nw, pouch_arm, [0.6, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var p: Dictionary
		if s < S_GRAB:
			p = _path(s, [[0.04, p_rest], [0.12, rel_open], [0.4, p_pouch]])
		elif s < 0.62:
			# (it has the round now: the palm stays on it while the wrist turns it up into line)
			var p_take := _pose(r, lh, held + side * HOLD_R, "palm", pouch_nw, pouch_arm, g_hold["f"])
			p = _mix(p_take, g_hold, _seg(s, S_GRAB, 0.62))
		elif s < S_SEAT + 0.05:
			p = g_hold
		else:
			# (the fist cupped over the fuze's tip, the palm toward it, the fingers round the cap)
			var tip: Vector3 = war.position + Vector3(0.0, 0.0, CAP_Z - 0.008)
			var fwd := Vector3(0.0, 0.0, -1.0)
			var nw := Vector3(-0.25, -0.15, 1.0).normalized()
			var c_reach := _pose(r, lh, tip + fwd * 0.06 + Vector3(-0.03, 0.01, 0.0), "palm", nw, ARM_C, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			var c_pinch := _pose(r, lh, tip + fwd * 0.016, "palm", nw, ARM_C, [0.4, 0.1, 0.1, 0.15, 0.2, 0.25, 0.0])
			var c_pull := _pose(r, lh, tip + fwd * (0.016 + float(m.get("cap_off", 0.03)) + 0.008), "palm", nw, ARM_C, [0.4, 0.1, 0.1, 0.15, 0.2, 0.25, 0.0])
			var c_flick := _pose(r, lh, tip + fwd * 0.1 + Vector3(-0.08, -0.02, 0.0), "palm", nw, ARM_C, [0.9, 0.0, -0.1, -0.1, 0.0, 0.0, 0.0])
			var p_way := _pose(r, lh, Vector3(-0.14, -0.12, -0.12), "palm", Vector3(1.0, 0.3, 0.0).normalized(), Vector3(-0.3, -0.9, 0.3), [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			var p_near := p_rest.duplicate()
			p_near["pos"] = (p_rest["pos"] as Vector3) + Vector3(-0.025, -0.03, 0.0)
			p_near["f"] = [0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
			p = _path(s, [[S_SEAT + 0.05, g_hold], [S_PINCH - 0.06, c_reach], [S_PINCH, c_pinch], [S_POP, c_pull], [S_FLICK, c_flick],
				[2.52, p_way], [2.84, p_near], [2.95, p_rest]])
		_apply(r, m, "l", p)

	# ---- the right hand stays on the trigger grip: the index straight along the housing (off the
	# trigger, onto the safety and back), the thumb down onto the hammer's spur to cock it
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		var sk: Skeleton3D = rh.get_meta("hand_skel")
		rh.set_meta("open_w", -1.0)
		Models.hand_open(sk, 0.0)
		var ix: float = r._kf1(s, [[0.0, 0.0], [0.06, -0.55], [S_SAFE, -0.35], [0.16, -0.6], [S_FIRE - 0.08, -0.6], [S_FIRE, -0.35], [3.3, -0.3], [3.42, 0.0]])
		Models.digit(sk, 2, ix, 1.0)
		var th: float = r._kf1(s, [[S_COCK - 0.24, 0.0], [S_COCK - 0.14, 0.45], [S_COCK, 0.7], [S_COCK + 0.1, 0.3], [S_COCK + 0.2, 0.0]])
		if th > 0.002:
			Models.digit(sk, 1, th, 1.0, -0.4 * th)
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
