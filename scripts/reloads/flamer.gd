## THE BRAZIER's reload (scripts/guns/flamer.gd builds the gun, tools/blender/flamer.py the model):
## a fuel canister swap. The Brazier is this game's own design, so its reload is worked out from
## its own hardware, handled the way heavy kit with a clamped, bayonet-coupled tank is handled
## (a workspace reload: the gun turned so the work faces the support hand, the firing hand kept on
## the grip):
##   - the canister hangs under the shroud, held by an iron clamp strap round its front third
##     (hinged on the left, a thumb lever on the hinge) and plugged by a coupling neck at its rear
##     top, which leans up and forward into a brass socket fed from the manifold; two bayonet lugs
##     on the neck lock it in the socket;
##   - so it comes off in four moves: the clamp's lever flipped (the strap swings down and out to
##     the left), the canister turned on its neck off the lugs, pulled back and down along the
##     neck out of the socket, and let fall; a fresh one goes on the same way in reverse, the
##     clamp slammed shut with the heel of the hand;
##   - run dry, the line is empty and the pilot has gone out: two strokes of the primer pump (its
##     knob on the chamber's left rear) push fuel up the line and the pilot relights.
##
## Lengths: the stat is 3.2 s. Partial (fuel left: the line still primed, the pilot alight) 3.0 s;
## empty (run dry: prime the pump and relight the pilot) 3.4 s.
## Beats, in seconds (the same in both up to 2.40):
##   0.00-0.30  workspace: the muzzle lifts 0.22 rad, swings 0.25 rad right and the gun rolls right
##              0.5 rad (top to the right: the canister's left side and the clamp lever turn to the
##              support hand and out from behind the chamber), brought up and in 3-4 cm; the left
##              hand leaves the front grip for the clamp lever.
##   0.30-0.45  the fingers hook the lever's knob and flip it up and out: the clamp to -1.2 rad
##              ("clamp" 0.40).
##   0.45-0.70  the hand under the canister, its fingers round its right side; it turns it on its
##              neck off the lugs, the front swinging out to the left ("twist" 0.50).
##   0.70-0.90  pulled back and down along the neck (6 cm back, 8 cm down) out of the socket
##              ("out" 0.72); the gun dips with the weight.
##   0.90       let go: the canister falls as one body (debris, mass 4), its sight glass showing
##              what was left in it (dark when it ran dry); "land" (3D) when it hits the floor.
##   0.90-1.40  the hand to the pouch (off screen) and a fresh canister off the back ("pouch" 1.15).
##   1.40-1.75  back with it from below and behind, tilted, its glass lit full; indexed under the
##              coupling at the unlocked turn.
##   1.75-2.00  pushed up and forward onto the neck ("in" 1.98: the seat, the fuel counts).
##   2.00-2.20  turned back onto the lugs, locked ("lock" 2.05: three ratchet clicks).
##   2.20-2.40  the heel of the hand slams the clamp shut (dips 2.20-2.28; "shut" 2.35).
##   partial:   2.40-2.65 the hand back to the front grip; the pilot, starved while the canister
##              was off, flares as the line repressurises; the gun back to aim by 3.00.
##   empty:     2.40-2.50 the hand to the primer knob (the gun turned a little further, its chamber's
##              left rear toward the eyes, a little further out); two pump strokes (drawn back 5 cm, driven
##              home: "prime" at 2.62 and 2.84, the drive home); 3.00 the pilot relights ("pilot"
##              3.02); 3.00-3.40 the hand back to the front grip, the gun back to aim.
## A reload cut off after the seat (1.98) keeps the fuel; before it the old canister's fuel (if any)
## is lost with it only in the animation: the rig credits nothing, so the counts stay as they were.
## Sounds (audio/reload/flamer_*.wav, audio/reload_flamer.py): clamp, twist, out, land, pouch, in,
## lock, shut, prime, pilot, each fired so its transient (HIT_AT below) lands on its contact frame.
## Moves (reset() restores what the rig doesn't): the canister ("mag", the rig), the clamp, the
## primer knob ("bolt", the rig's bolt_hold), the pilot's size and visibility, the sight glass's
## stand-in on the outgoing canister, both hands and their fingers (the rig).
##
## Deviation from the spec's beat table: the canister turns about its NECK's axis (the bayonet
## coupling's own axis), 0.3 rad, not a quarter turn about its own long axis: the neck sits off
## that axis at the canister's rear top, so turning the canister about its own axis would sweep
## the neck sideways through the socket and the manifold. The workspace turns further than the
## spec's 0.12 / 0.35 rad: at those the chamber drum hides the canister from the eye.
## Debug: GP_FLRLOG=1 prints each sound's start and hit, the seat and the landing; GP_FLMARK=1 puts a
## dot on each spot a hand goes for (lever knob green, canister blue, strap magenta, primer yellow).

const Models = preload("res://scripts/weapon_models.gd")

const STAT := 3.2               # DEFS "reload": the designed lengths scale with it
const T_PART := 3.0
const T_EMPTY := 3.4

# the hardware (gun root space, m; scripts/guns/flamer.gd, tools/blender/flamer.py)
const NECK_BASE := Vector3(0.0, -0.0745, -0.095)    # the neck's root on the canister's rear top
const NECK_D := Vector3(0.0, 0.8, -0.6)             # its axis: up and forward into the socket
const CR := 0.0475                                  # the canister's radius
const TWIST := 0.3              # rad about the neck's axis (+: the front swings out to the left)
const PULL := 0.1               # m back along the neck: out of the socket (0.06 back, 0.08 down)
const P_CLAMP := Vector3(-0.055, -0.085, -0.28)
const LEVER := Vector3(-0.0207, -0.041, 0.0)        # the clamp lever's knob from its hinge (shut)
const PRIMER_KNOB := Vector3(-0.07, -0.02, 0.104)   # the primer's T-knob (rest)
const STROKE := 0.05            # m: one pump stroke

# beats (design seconds)
const S_CLAMP := 0.40
const S_GRAB := 0.47
const S_OUT := 0.72
const S_DROP := 0.90
const S_POUCH := 1.15
const S_BACK := 1.40
const S_INDEX := 1.75
const S_SEAT := 1.98
const S_LOCK := 2.05
const S_SLAM := 2.35
const S_P1 := 2.62              # the primer driven home (empty)
const S_P2 := 2.84
const S_LIGHT := 3.0            # the pilot relights (empty)

# each sound: [contact second, its transient's offset into the file (s), volume dB, jolts the view]
const SND := {
	"clamp": [S_CLAMP, 0.0, -3.0, true],
	"twist": [0.5, 0.02, -3.0, true],
	"out": [S_OUT, 0.03, -3.0, true],
	"pouch": [S_POUCH, 0.0, -8.0, false],
	"in": [S_SEAT, 0.04, -3.0, true],
	"lock": [S_LOCK, 0.0, -3.0, true],
	"shut": [S_SLAM, 0.03, -3.0, true],
}
const SND_EMPTY := {
	"prime": [[S_P1, S_P2], 0.08, -3.0, true],
	"pilot": [[3.02], 0.02, -3.0, false],
}
const LAND_VOL := -6.0

# the workspace (camera-space offsets from the gun's place; euler: +x muzzle up, -z top to the right)
const W_P := Vector3(-0.06, 0.035, 0.03)
const W_R := Vector3(0.22, -0.25, -0.5)
# the pump (empty): the gun a little further out and up, its chamber's left rear toward the eyes
const PUMP_P := Vector3(-0.02, 0.05, -0.07)
const PUMP_R := Vector3(0.04, -0.22, -0.5)
# the left forearm (camera space, from the fist toward the elbow) for each job
const ARM_LEVER := Vector3(-0.4, -0.65, 0.65)
const ARM_CAN := Vector3(-0.75, -0.55, 0.35)
const ARM_SLAM := Vector3(-0.45, -0.8, 0.4)
const ARM_PUMP := Vector3(-0.45, -0.75, 0.5)


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / STAT)


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	r.reload_ev["c0"] = clampf(float(r.mags[r.cur]) / maxf(float(d["mag"]), 1.0), 0.0, 1.0)
	r.reload_ev["lit"] = int(r.mags[r.cur]) > 0
	# the outgoing canister's glass shows what's left in it (the rig lights the real one full
	# throughout a reload): a stand-in with its own material until the fresh canister comes
	var glass: MeshInstance3D = m.get("fuel_glass")
	if glass != null and glass.material_override is ShaderMaterial:
		var old := MeshInstance3D.new()
		old.name = "fl_old_glass"
		old.mesh = glass.mesh
		old.transform = glass.transform
		old.layers = glass.layers
		old.cast_shadow = glass.cast_shadow
		var gm: ShaderMaterial = (glass.material_override as ShaderMaterial).duplicate()
		var c0: float = r.reload_ev["c0"]
		gm.set_shader_parameter("emission_energy", 0.02 + 1.28 * c0)
		old.material_override = gm
		glass.get_parent().add_child(old)
		glass.visible = false
		r.reload_ev["old_glass"] = old


static func reset(r, m: Dictionary) -> void:
	var clamp = m.get("clamp")
	if clamp is Node3D:
		(clamp as Node3D).rotation = Vector3.ZERO
	var glass = m.get("fuel_glass")
	if glass is Node3D:
		(glass as Node3D).visible = true
		for k in (glass as Node3D).get_parent().get_children():
			if k.name.begins_with("fl_old_glass"):
				k.queue_free()
				(k as Node3D).visible = false
	var pilot = m.get("pilot")
	if pilot is Node3D:
		(pilot as Node3D).scale = Vector3.ONE
		(pilot as Node3D).visible = true      # (the rig hides it again at once on an empty gun)
	var can = m.get("mag")
	if can is Node3D:
		(can as Node3D).visible = true
	for hn in ["lh", "rh"]:
		var h = m.get(hn)
		if h is Node3D and (h as Node3D).has_meta("hand_skel"):
			(h as Node3D).set_meta("open_w", 0.0)
			Models.hand_open((h as Node3D).get_meta("hand_skel"), 0.0)


# ---- timing helpers

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _seg(s: float, a: float, b: float) -> float:
	return _ease((s - a) / maxf(b - a, 0.0001))


## Fire `ev` (once per `key`) so that the moment `hit_at` seconds into it lands at design second
## `s_hit` (the reload's real length scales the timeline, never the sound).
static func _snd(r, key: String, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + key, s * k >= s_hit * k - hit_at):
		if OS.has_environment("GP_FLRLOG"):
			print("FLRL snd %s at %.3f s (its hit at %.3f; beat %.3f)" % [ev, s * k, s * k + hit_at, s_hit * k])
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_flamer_" + ev, vol, 0.04)


# ---- the canister: turned about the neck's axis off the lugs, slid along the neck

## The canister's transform (root space) turned `tw` about the neck, `pull` m back out along it,
## then moved `ex` and turned `er` (euler, about its own centre).
static func _can_x(rest: Transform3D, tw: float, pull: float, ex: Vector3 = Vector3.ZERO, er: Vector3 = Vector3.ZERO) -> Transform3D:
	var turn := Basis(NECK_D.normalized(), tw)
	var o: Vector3 = NECK_BASE + turn * (rest.origin - NECK_BASE) - NECK_D.normalized() * pull + ex
	return Transform3D(turn * rest.basis * Basis.from_euler(er), o)


## Where the canister is at design second s: [transform, shown].
static func _can(r, rest: Transform3D, s: float) -> Array:
	if s < S_DROP:
		var tw: float = r._kf1(s, [[0.47, 0.0], [0.5, 0.06], [0.64, TWIST * 1.04], [0.7, TWIST]])
		var pull: float = r._kf1(s, [[0.7, 0.0], [0.74, 0.022], [0.86, PULL], [S_DROP, PULL + 0.01]])
		var ex: Vector3 = r._kf(s, [[0.72, Vector3.ZERO], [S_DROP, Vector3(-0.004, -0.018, 0.006)]])
		return [_can_x(rest, tw, pull, ex), true]
	if s < S_BACK:
		return [rest, false]
	var ex2: Vector3 = r._kf(s, [[S_BACK, Vector3(-0.05, -0.2, 0.13)], [1.6, Vector3(-0.02, -0.06, 0.04)], [S_INDEX, Vector3.ZERO]])
	var er2: Vector3 = r._kf(s, [[S_BACK, Vector3(-0.55, 0.2, 0.35)], [1.6, Vector3(-0.16, 0.05, 0.1)], [S_INDEX, Vector3.ZERO]])
	var pull2: float = r._kf1(s, [[S_INDEX, PULL], [1.8, PULL], [1.93, 0.012], [S_SEAT, 0.0]])
	var tw2: float = r._kf1(s, [[S_SEAT + 0.02, TWIST], [S_LOCK, TWIST * 0.8], [2.1, TWIST * 0.55], [2.15, TWIST * 0.25], [2.2, 0.0]])
	return [_can_x(rest, tw2, pull2, ex2, er2), true]


## The clamp's turn (0 shut .. open -1.2) at design second s.
static func _clamp_a(r, m: Dictionary, s: float) -> float:
	var op: float = float(m.get("clamp_open", -1.2))
	if s < 2.2:
		return r._kf1(s, [[0.3, 0.0], [0.34, op * 0.12], [S_CLAMP, op * 0.92], [0.45, op], [2.2, op]])
	return r._kf1(s, [[2.2, op], [2.28, op * 1.04], [S_SLAM - 0.01, op * 0.05], [S_SLAM, 0.0], [2.4, 0.0]])


## A point on the clamp (given in its shut pose, root space) turned with it to angle a.
static func _on_clamp(p: Vector3, a: float) -> Vector3:
	return P_CLAMP + Basis(Vector3.BACK, a) * (p - P_CLAMP)


# ---- the hands: each posed by where its palm faces (gun root space) and where its forearm runs
# (camera space, so it always comes up from below the view), a point of it put on a spot
# (the same scheme as scripts/reloads/rpg.gd)

static func _frame_of(h: Node3D) -> Dictionary:
	if h.has_meta("fl_frame"):
		return h.get_meta("fl_frame")
	var out := {"el": Vector3(0, -0.3, 1).normalized(), "n": Vector3(1, 0, 0), "palm": Vector3.ZERO, "thumb": Vector3.ZERO,
		"index": Vector3.ZERO, "mid": Vector3.ZERO, "heel": Vector3.ZERO}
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
	h.set_meta("fl_frame", out)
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
## facing `nw` (root), the forearm along `arm` (camera).
## Fingers: [open 0..1, thumb, index, middle, ring, little curls past that (rad), thumb spread].
static func _pose(r, h: Node3D, at: Vector3, grip: String, nw: Vector3, arm: Vector3, fingers: Array) -> Dictionary:
	var fr: Dictionary = _frame_of(h)
	var to_root: Basis = Basis.from_euler(r.r).inverse()
	var b: Basis = _sq(to_root * arm, nw) * _sq(fr["el"], fr["n"]).inverse()
	var off: Vector3 = fr[grip] if grip != "" else Vector3.ZERO
	return {"pos": at - b * off, "q": b.get_rotation_quaternion(), "off": off, "f": fingers}


static func _rest(m: Dictionary) -> Dictionary:
	var rest: Transform3D = m["lh_rest"]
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


static func _apply(r, m: Dictionary, p: Dictionary) -> void:
	var h: Node3D = m.get("lh")
	if h == null:
		return
	var rest: Transform3D = m["lh_rest"]
	var b := Basis(p["q"] as Quaternion)
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	r._hand(m, p["pos"], (rest.basis.inverse() * counter * b).get_euler(), "l")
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
	var vm: float = (r.sway as Node3D).scale.x if r.get("sway") != null else 0.72
	return Basis.from_euler(r.r).inverse() * (v - ((d["pos"] as Vector3) + dp)) / maxf(vm, 0.01)


# ---- the timeline

static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var empty: bool = r.reload_empty
	var end := _design(r)
	var s: float = t * end
	var root: Node3D = m["root"]

	# ---- the gun (camera space): into the workspace, dipping as the canister comes off, lighter
	# once it's dropped, braced for the push home, then back to aim (an empty after the pump)
	var back0 := 3.0 if empty else 2.4          # leaves the workspace
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.06, Vector3(0.0, -0.006, 0.004)], [0.3, W_P],
		[0.7, W_P], [0.86, W_P + Vector3(0.0, -0.012, 0.004)], [S_DROP, W_P + Vector3(0.0, -0.01, 0.004)], [1.05, W_P + Vector3(0.0, 0.004, 0.0)],
		[1.5, W_P], [1.9, W_P + Vector3(0.0, -0.006, 0.0)], [2.3, W_P + Vector3(0.0, -0.004, 0.0)]]
		+ ([[2.52, PUMP_P], [2.62, PUMP_P + Vector3(0.0, 0.0, -0.004)], [2.7, PUMP_P], [2.84, PUMP_P + Vector3(0.0, 0.0, -0.004)], [back0, PUMP_P]] if empty else [[back0, W_P]])
		+ [[back0 + 0.32, Vector3(0.004, -0.004, 0.006)], [end, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.06, Vector3(-0.03, 0.0, 0.03)], [0.3, W_R],
		[0.7, W_R], [0.86, W_R + Vector3(-0.05, 0.0, 0.02)], [S_DROP, W_R + Vector3(-0.04, 0.0, 0.02)], [1.05, W_R + Vector3(0.02, 0.0, 0.0)],
		[1.5, W_R], [1.9, W_R + Vector3(-0.02, 0.0, 0.0)], [2.3, W_R]]
		+ ([[2.52, PUMP_R], [2.62, PUMP_R + Vector3(-0.03, 0.0, 0.0)], [2.7, PUMP_R], [2.84, PUMP_R + Vector3(-0.03, 0.0, 0.0)], [back0, PUMP_R]] if empty else [[back0, W_R]])
		+ [[back0 + 0.32, Vector3(-0.03, -0.01, 0.02)], [end, Vector3.ZERO]])
	r._pose_r = dr
	r._drop_forearm(m)

	# ---- the canister
	var can: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var cv: Array = _can(r, rest, s)
	var cx: Transform3D = cv[0]
	can.transform = cx
	can.visible = cv[1]
	# the fresh canister's glass is the real one (the rig lights it full, in the tier's colour)
	if r._once("fresh", s >= S_BACK):
		var old = r.reload_ev.get("old_glass")
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()
			(old as Node3D).visible = false
		var glass = m.get("fuel_glass")
		if glass is Node3D:
			(glass as Node3D).visible = true
	if r._once("drop", s >= S_DROP):
		var vel: Vector3 = r.player.velocity + root.global_basis.orthonormalized() * Vector3(-0.35, -0.5, 0.25)
		var rb := _drop(can, vel)
		if rb != null:
			r.reload_ev["drop_rb"] = rb
			r.reload_ev["drop_vy"] = vel.y
		can.visible = false
		r.rv += Vector3(0.28, 0.0, 0.12)             # the gun lighter by a full can
	# ... and lands at your feet (the moment it stops falling)
	var rbo = r.reload_ev.get("drop_rb")
	if rbo != null and not r.reload_ev.has("landed"):
		if not is_instance_valid(rbo):
			r.reload_ev["landed"] = true
		else:
			var vy: float = (rbo as RigidBody3D).linear_velocity.y
			var was: float = float(r.reload_ev.get("drop_vy", 0.0))
			r.reload_ev["drop_vy"] = vy
			if (was < -1.0 and vy > was + 1.0) or s >= S_DROP + 0.8:
				r.reload_ev["landed"] = true
				Sfx.play3d("r_flamer_land", (rbo as Node3D).global_position, LAND_VOL, 0.06, 20.0)
				if OS.has_environment("GP_FLRLOG"):
					print("FLRL land at %.3f s (dropped at %.3f), %.2f m below the camera" % [e, S_DROP * r.reload_total / end,
						r.camera.global_position.y - (rbo as Node3D).global_position.y])

	# ---- the clamp
	var clamp: Node3D = m.get("clamp")
	var ca: float = _clamp_a(r, m, s)
	if clamp != null:
		clamp.rotation = Vector3(0.0, 0.0, ca)

	# ---- the primer (empty): two strokes, drawn back and driven home (the rig's bolt spring)
	if empty and s >= 2.48 and s < 2.95:
		r.bolt_hold = STROKE * r._kf1(s, [[2.5, 0.0], [2.56, 1.0], [2.58, 1.0], [S_P1, 0.0], [2.72, 0.0], [2.78, 1.0], [2.8, 1.0], [S_P2, 0.0]])

	# ---- the pilot: starved while the canister is off, flaring as the line repressurises; run dry,
	# out until the pump has primed the line, then relit
	var pilot: Node3D = m.get("pilot")
	if pilot != null:
		var lit: bool = r.reload_ev.get("lit", true)
		var size := 1.0
		if lit:
			size = r._kf1(s, [[S_OUT, 1.0], [0.95, 0.55], [S_SEAT, 0.5], [S_LOCK, 0.6], [2.3, 2.1], [2.5, 1.5], [2.9, 1.0]])
			if s > S_OUT and s < S_SEAT:
				size *= randf_range(0.7, 1.15)              # guttering
		else:
			lit = s >= S_LIGHT
			size = r._kf1(s, [[S_LIGHT, 0.2], [S_LIGHT + 0.04, 2.3], [S_LIGHT + 0.12, 1.6], [S_LIGHT + 0.3, 1.0]])
		pilot.visible = lit
		if lit:
			var flick := 1.0 + 0.12 * sin(e * TAU * 18.0) * randf_range(0.5, 1.0)
			pilot.scale = Vector3.ONE * size * flick

	# ---- the support hand
	var lh: Node3D = m.get("lh")
	if lh != null and m.has("lh_rest"):
		var p_rest := _rest(m)
		var p_off := p_rest.duplicate()
		p_off["pos"] = (p_rest["pos"] as Vector3) + Vector3(-0.025, -0.03, 0.02)
		p_off["f"] = [0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		# the thumb under the lever's knob, the palm turned up and in toward the gun
		var knob: Vector3 = _on_clamp(P_CLAMP + LEVER, ca)
		var lev_nw := Vector3(0.8, 0.5, 0.0).normalized()
		var p_lev := _pose(r, lh, knob + Vector3(-0.008, -0.006, 0.0), "index", lev_nw, ARM_LEVER, [0.45, 0.1, 0.55, 0.4, 0.4, 0.45, 0.0])
		var p_lev0 := _pose(r, lh, _on_clamp(P_CLAMP + LEVER, 0.0) + Vector3(-0.02, -0.03, 0.01), "index", lev_nw, ARM_LEVER, [0.7, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		# the palm under the canister, a little behind its middle, the fingers up round its right
		var cb: Basis = cx.basis
		var can_at: Vector3 = cx * Vector3(0.008, -CR - 0.004, 0.035)
		var p_can := _pose(r, lh, can_at, "palm", cb * Vector3(-0.15, 1.0, 0.0), ARM_CAN, [0.3, 0.2, 0.35, 0.4, 0.45, 0.5, 0.0])
		var p_can_open := p_can.duplicate()
		p_can_open["f"] = [0.85, 0.0, -0.1, -0.1, -0.05, 0.0, 0.0]
		# off for a fresh one (off screen)
		var pouch: Vector3 = r.POUCH
		var p_pouch := _pose(r, lh, pouch, "palm", Vector3(0.3, 1.0, 0.0), Vector3(-0.3, -0.9, 0.3), [0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		# the heel of the hand under the open strap's lower left, driving it up and in
		var strap0 := Vector3(-0.036, -0.118 - 0.036, -0.28)
		var sn := Basis(Vector3.BACK, ca) * Vector3(-0.7, -0.7, 0.0)
		var p_slam := _pose(r, lh, _on_clamp(strap0, ca) + sn * 0.008, "heel", -sn, ARM_SLAM, [0.75, 0.0, -0.15, -0.15, -0.1, -0.05, 0.0])
		var p: Dictionary
		if s < S_GRAB:
			p = _path(s, [[0.04, p_rest], [0.14, p_off], [0.27, p_lev0], [0.31, p_lev], [S_CLAMP + 0.04, p_lev], [S_GRAB, p_can]])
			if s >= 0.31:
				var w := _seg(s, S_CLAMP + 0.04, S_GRAB)
				p = _mix(p_lev, p_can, w)
		elif s < S_DROP:
			p = p_can
		elif s < S_BACK:
			var p_let := p_can_open.duplicate()
			p_let["pos"] = (p_can_open["pos"] as Vector3) + Vector3(-0.01, -0.03, 0.01)
			p = _path(s, [[S_DROP, p_can], [0.95, p_let], [1.22, p_pouch], [1.3, p_pouch], [S_BACK, p_can]])
			if s >= 1.3:
				p = _mix(p_pouch, p_can, _seg(s, 1.3, S_BACK))
		elif s < 2.2:
			p = p_can
		elif s < 2.4:
			p = _mix(p_can, p_slam, _seg(s, 2.2, 2.27))
		elif not empty:
			p = _path(s, [[2.4, p_slam], [2.52, p_off], [2.65, p_rest]])
		else:
			var kn: Vector3 = (m["bolt_rest"] as Vector3) + (PRIMER_KNOB - Vector3(-0.07, -0.02, 0.09)) + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0))
			var p_pump := _pose(r, lh, kn + Vector3(0.0, 0.0, 0.014), "palm", Vector3(0.0, -0.15, -1.0), ARM_PUMP, [0.4, 0.2, 0.35, 0.4, 0.4, 0.45, 0.0])
			var p_near := _pose(r, lh, kn + Vector3(-0.02, -0.03, 0.05), "palm", Vector3(0.0, -0.15, -1.0), ARM_PUMP, [0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
			if s < 2.95:
				p = _path(s, [[2.4, p_slam], [2.45, p_near], [2.5, p_pump]])
				if s >= 2.5:
					p = p_pump
			else:
				p = _path(s, [[2.95, p_pump], [3.05, p_near], [3.28, p_off], [3.36, p_rest]])
		_apply(r, m, p)
		if OS.has_environment("GP_FLMARK"):
			_mark(root, "mk_lever", knob, Color(0, 1, 0))
			_mark(root, "mk_can", can_at, Color(0, 0.4, 1))
			_mark(root, "mk_strap", _on_clamp(strap0, ca), Color(1, 0, 1))
			_mark(root, "mk_knob", (m["bolt_rest"] as Vector3) + (PRIMER_KNOB - Vector3(-0.07, -0.02, 0.09)) + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0)), Color(1, 1, 0))

	# ---- impacts
	if r._once("unplug", s >= S_OUT):
		r.rv += Vector3(-0.22, 0.0, -0.1)              # the neck pops out of the socket
	if r._once("seat", s >= S_SEAT):
		r._slam(m, Vector3(1.0, -0.2, 0.45))           # COMMIT: the fuel counts from here
		if OS.has_environment("GP_FLRLOG"):
			print("FLRL seat at %.3f s: mag %d reserve %d" % [e, r.mags[r.cur], r.reserves[r.cur]])
		can.visible = true
	if r._once("locked", s >= 2.2):
		r.rv += Vector3(0.0, 0.1, -0.12)
	if r._once("shut_kick", s >= S_SLAM):
		r.rv += Vector3(0.7, -0.15, -0.35)
		r.pv += Vector3(0.0, 0.15, 0.0)
	if empty:
		if r._once("p1", s >= S_P1):
			r.rv += Vector3(0.25, 0.0, -0.08)
		if r._once("p2", s >= S_P2):
			r.rv += Vector3(0.25, 0.0, -0.08)

	# ---- sounds, each on its contact frame
	for ev in SND:
		var sp: Array = SND[ev]
		_snd(r, ev, ev, s, sp[0], sp[1], sp[2], sp[3])
	if empty:
		for ev in SND_EMPTY:
			var sp: Array = SND_EMPTY[ev]
			var at: Array = sp[0]
			for i in at.size():
				_snd(r, "%s%d" % [ev, i], ev, s, at[i], sp[1], sp[2], sp[3])
	return [dp, dr]


## The spent canister as one falling body: its shell, the stand-in glass showing what was left,
## the seal and the parchment (in the world's materials, not the viewmodel's).
static func _drop(can: Node3D, vel: Vector3) -> RigidBody3D:
	var parts: Array = []
	for k in can.get_children():
		if k is MeshInstance3D and (k as MeshInstance3D).visible and (k as MeshInstance3D).mesh != null:
			parts.append(k)
	if parts.is_empty():
		return null
	var first: MeshInstance3D = parts[0]
	var gx := can.global_transform
	var rb := Fx.debris(first.mesh, _world_mat(first.material_override), Transform3D(gx.basis.orthonormalized(), gx.origin),
		can.get_meta("size", Vector3(0.095, 0.095, 0.26)), vel,
		Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-5, -2)), 10.0, 4.0)
	if rb == null:
		return null
	for kid in rb.get_children():
		if kid is MeshInstance3D:
			(kid as MeshInstance3D).transform = first.transform
	for i in range(1, parts.size()):
		var src: MeshInstance3D = parts[i]
		var w := MeshInstance3D.new()
		w.mesh = src.mesh
		w.transform = src.transform
		w.material_override = _world_mat(src.material_override)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(w)
	return rb


static func _world_mat(mat: Material) -> Material:
	if mat is ShaderMaterial:
		var w: ShaderMaterial = (mat as ShaderMaterial).duplicate()
		w.set_shader_parameter("viewmodel", false)
		return w
	if mat is BaseMaterial3D:
		var b: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
		b.no_depth_test = false
		b.render_priority = 0
		return b
	return mat


## Debug (GP_FLMARK=1): a bright dot on each spot a hand goes for.
static func _mark(root: Node3D, nm: String, at: Vector3, col: Color) -> void:
	var mk: MeshInstance3D = root.get_node_or_null(nm)
	if mk == null:
		mk = MeshInstance3D.new()
		mk.name = nm
		var sm := SphereMesh.new()
		sm.radius = 0.005
		sm.height = 0.01
		mk.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		mat.no_depth_test = true
		mat.render_priority = 20
		mk.material_override = mat
		mk.layers = (root.get_child(0) as VisualInstance3D).layers if root.get_child(0) is VisualInstance3D else 1
		root.add_child(mk)
	mk.position = at
