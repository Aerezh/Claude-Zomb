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
##              0.5 rad (top to the right: the canister's lower-left face and the clamp lever turn to
##              the support hand and out from behind the chamber), brought up and in 3-4 cm; the left
##              hand opens off the front grip and leaves it for the clamp lever.
##   0.30-0.45  the index pad under the lever's knob flips it up and out (the other fingers curled
##              below the strap): the clamp to -1.2 rad ("clamp" 0.40).
##   0.45-0.70  the palm on the canister's lower-left face, its fingers round under it to its right
##              side, the thumb up its left; it turns it on its neck off the lugs, the front swinging
##              out to the left ("twist" 0.50).
##   0.70-0.90  pulled back and down along the neck (6 cm back, 8 cm down) out of the socket
##              ("out" 0.72); the gun dips with the weight.
##   0.90       let go: the canister falls as one body (debris, mass 4), its sight glass showing
##              what was left in it (dark when it ran dry); "land" (3D) when it hits the floor.
##   0.90-1.40  the hand to the pouch (off screen) and a fresh canister off the back ("pouch" 1.15).
##   1.40-1.75  back with it from below and behind, tilted, its glass lit full; indexed under the
##              coupling at the unlocked turn.
##   1.75-2.00  pushed up and forward onto the neck ("in" 1.98: the seat, the fuel counts).
##   2.00-2.20  turned back onto the lugs, locked ("lock" 2.05: three ratchet clicks).
##   2.20-2.40  off the canister, down and out past the open strap's loop, up along its outer face:
##              the heel of the hand on it (2.30) swings it shut, turning with it ("shut" 2.35).
##   partial:   2.40-2.65 the hand back to the front grip; the pilot, starved while the canister
##              was off, flares as the line repressurises; the gun back to aim by 3.00.
##   empty:     2.40-2.50 the hand round the canister's left to the primer knob (the gun a little further
##              out), the T-knob pinched from the side (thumb behind it, index in front, the palm
##              toward the chamber); two pump strokes (drawn back 5 cm, driven home: "prime" at 2.62
##              and 2.84, the drive home); 3.00 the pilot relights ("pilot" 3.02); 3.00-3.40 the hand
##              back round the canister's left and under it to the front grip, the gun back to aim.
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
const P_PRIMER := Vector3(-0.07, -0.02, 0.09)       # the primer plunger's node (rest)
const STROKE := 0.05            # m: one pump stroke
const GRIP_DOWN := Vector3(0.0, -0.969, 0.247)      # down the front grip's axis (it rakes 0.25 rad): the hand slides off its foot

# beats (design seconds)
const S_CLAMP := 0.40
const S_GRAB := 0.52
const S_OUT := 0.72
const S_DROP := 0.90
const S_POUCH := 1.15
const S_BACK := 1.40
const S_INDEX := 1.75
const S_SEAT := 1.98
const S_LOCK := 2.05
const S_SLAM := 2.35
const S_ON := 2.30              # the palm on the open strap's outer face (it starts to swing shut)
const STRAP_C := Vector3(0.0, -0.118, -0.28)   # the strap ring's centre (shut, root space)
const SLAM_PHI := -1.885        # rad round the ring (from +x, shut) where the heel of the hand meets it: its lower left
const SLAM_F := [1.0, -0.2, -0.45, -0.45, 0.0, 0.3]   # (flat on the band: the ring and little fingers only a little round it)
const SLAM_OFF := 0.0500        # the hand's palm point out from the ring's centre (the band's outer face 0.052: the palm skin on it)
const S_P1 := 2.62              # the primer driven home (empty)
const S_P2 := 2.84
const S_LIGHT := 3.0            # the pilot relights (empty)

# each sound: [contact second, its transient's offset into the file (s), volume dB, jolts the view]
const SND := {
	"clamp": [S_CLAMP, 0.0, -3.0, true],
	"twist": [S_GRAB + 0.03, 0.02, -3.0, true],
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
# (rolled top to the right: the canister's lower-left face and the clamp lever turn to the support hand
# coming up from below-left, out from behind the chamber)
const W_R := Vector3(0.22, -0.25, -0.5)
# the pump (empty): the gun a little further out and up, its chamber's left rear toward the eyes
const PUMP_P := Vector3(-0.02, 0.05, -0.07)
const PUMP_R := Vector3(0.04, -0.22, -0.5)
# the left forearm (camera space, from the fist toward the elbow) for each job
# (these three in the gun's own space, wrist -> elbow: the elbow out left of the gun and low, clear of
# the shroud, the canister and the right hand; _arm turns them into the camera's frame)
const ARM_LEVER := Vector3(-0.4, -0.8, 0.45)
const ARM_CAN := Vector3(-0.75, -0.62, 0.25)      # (camera space)
const ARM_SLAM := Vector3(-0.4, -0.85, 0.35)
const ARM_PUMP := Vector3(-0.45, -0.75, 0.5)
const ARM_LEVER_CAM := Vector3(-0.25, -0.9, 0.35)  # (camera space: the lever and the strap with the elbow down, the sleeve off the view's bottom edge)
const LEV_N_CAM := Vector3(0.9, -0.25, -0.2)       # (camera space: the palm at the lever, toward the gun; the forearm lies in its plane)
const SLAM_N_CAM := Vector3(0.95, -0.1, -0.2)      # (camera space: the palm on the strap, toward the gun)
const ARM_SLAM_CAM := Vector3(-0.35, -0.88, 0.3)
const ARM_WAY := Vector3(-0.55, -0.75, 0.35)     # (camera space: the waypoints round the canister, the elbow low, the sleeve off the view's bottom edge)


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
## Where pose p's grip point is (root space).
static func _gp(p: Dictionary) -> Vector3:
	return (p["pos"] as Vector3) + Basis(p["q"] as Quaternion) * (p["off"] as Vector3)


## A move through waypoints `keys` (poses) from design second s0 to s1 as one continuous glide (no
## stop at the waypoints; the speed set by the path's length), easing in over the first `a_in` of the
## time and out over the last `a_out`.
static func _glide(r, s: float, s0: float, s1: float, keys: Array, a_in: float = 0.3, a_out: float = 0.4) -> Dictionary:
	if s <= s0:
		return keys[0]
	if s >= s1:
		return keys[keys.size() - 1]
	var acc := [0.0]
	for i in range(1, keys.size()):
		var a: Dictionary = keys[i - 1]
		var b: Dictionary = keys[i]
		var l := _gp(a).distance_to(_gp(b)) + (a["q"] as Quaternion).angle_to(b["q"]) * 0.04
		acc.append(float(acc[i - 1]) + maxf(l, 0.001))
	var x := clampf((s - s0) / (s1 - s0), 0.0, 1.0)
	var vp := 1.0 / (1.0 - a_in * 0.5 - a_out * 0.5)
	var u: float
	if x < a_in:
		u = vp * x * x / (2.0 * a_in)
	elif x < 1.0 - a_out:
		u = vp * (x - a_in * 0.5)
	else:
		u = 1.0 - vp * (1.0 - x) * (1.0 - x) / (2.0 * a_out)
	var want: float = u * float(acc[acc.size() - 1])
	for i in range(1, keys.size()):
		if want <= float(acc[i]) or i == keys.size() - 1:
			var k := clampf((want - float(acc[i - 1])) / maxf(float(acc[i]) - float(acc[i - 1]), 1e-6), 0.0, 1.0)
			return r.hand_mix(keys[i - 1], keys[i], k)
	return keys[keys.size() - 1]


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
		var tw: float = r._kf1(s, [[S_GRAB, 0.0], [S_GRAB + 0.03, 0.06], [0.66, TWIST * 1.04], [0.7, TWIST]])
		var pull: float = r._kf1(s, [[0.7, 0.0], [0.74, 0.022], [0.86, PULL], [S_DROP, PULL + 0.01]])
		var ex: Vector3 = r._kf(s, [[0.72, Vector3.ZERO], [S_DROP, Vector3(-0.004, -0.018, 0.006)]])
		return [_can_x(rest, tw, pull, ex), true]
	if s < S_BACK:
		return [rest, false]
	var ex2: Vector3 = r._kf(s, [[S_BACK, Vector3(-0.05, -0.2, 0.13)], [1.6, Vector3(-0.02, -0.06, 0.04)], [S_INDEX, Vector3.ZERO]])
	var er2: Vector3 = r._kf(s, [[S_BACK, Vector3(-0.28, 0.1, 0.18)], [1.6, Vector3(-0.08, 0.03, 0.05)], [S_INDEX, Vector3.ZERO]])
	var pull2: float = r._kf1(s, [[S_INDEX, PULL], [1.8, PULL], [1.93, 0.012], [S_SEAT, 0.0]])
	var tw2: float = r._kf1(s, [[S_SEAT + 0.02, TWIST], [S_LOCK, TWIST * 0.8], [2.1, TWIST * 0.55], [2.15, TWIST * 0.25], [2.2, 0.0]])
	return [_can_x(rest, tw2, pull2, ex2, er2), true]


## The clamp's turn (0 shut .. open -1.2) at design second s.
static func _clamp_a(r, m: Dictionary, s: float) -> float:
	var op: float = float(m.get("clamp_open", -1.2))
	if s < 2.2:
		return r._kf1(s, [[0.3, 0.0], [0.34, op * 0.12], [S_CLAMP, op * 0.92], [0.45, op], [2.2, op]])
	return r._kf1(s, [[2.2, op], [S_ON, op * 1.04], [S_SLAM - 0.01, op * 0.05], [S_SLAM, 0.0], [2.4, 0.0]])


## A point on the clamp (given in its shut pose, root space) turned with it to angle a.
static func _on_clamp(p: Vector3, a: float) -> Vector3:
	return P_CLAMP + Basis(Vector3.BACK, a) * (p - P_CLAMP)


# ---- the support hand: placed by its palm with the rig's helpers (r.hand_rest / hand_on / hand_pose /
# hand_path / hand_apply), the canister held by its palm on its lower-left face, the digits aimed
# round it (_can_pose)

## Where _clear_hand looks (the grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["mag", "clamp", "bolt", "body"]


## A pose moved by `v` (root space), its fingers opened to `opn` (>= 0), its second hold eased to `hw`
## (>= 0), its wrist relaxed to `w` (>= 0).
static func _moved(p: Dictionary, v: Vector3, opn: float = -1.0, hw: float = -1.0, w: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if opn >= 0.0:
		var f: Array = (p["f"] as Array).duplicate()
		f[0] = opn
		o["f"] = f
	if hw >= 0.0:
		o["hw"] = hw
	if w >= 0.0:
		o["w"] = w
	return o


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
	if lh != null and lh.has_meta("hand_skel"):
		_support(r, m, s, empty, rest, cx, cv[1], ca)
		if OS.has_environment("GP_FLMARK"):
			_mark(root, "mk_lever", _on_clamp(P_CLAMP + LEVER, ca), Color(0, 1, 0))
			_mark(root, "mk_knob", _knob(r, m), Color(1, 1, 0))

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


## The canister in the left hand (study_3 flamer R2), at `cx` (root space): the palm on its lower-left
## face 37 deg off the bottom, facing its axis, the forearm from below-left; the index to little pads
## laid round under it to its right side and the thumb up its left below the sight glass (each digit
## aimed onto the surface, not a blind curl); `loose`: the fingers off it, open.
static func _can_pose(r, m: Dictionary, cx: Transform3D, loose: bool = false, nb = null, aims: bool = true) -> Dictionary:
	var cb: Basis = cx.basis if nb == null else nb
	var at: Vector3 = cx * Vector3(-0.6 * (CR + 0.007), -0.8 * (CR + 0.007), -0.005)
	var p: Dictionary = r.hand_pose(m, "l", at, "palm", (cb * Vector3(0.6, 0.8, 0.0)).normalized(), ARM_CAN,
		[0.75] if loose else [0.0, 0.0, 0.3, 0.3, 0.1, 0.05], 1.0)
	if loose or not aims:
		return p
	var angs := [20.0, 30.0, 34.0, 34.0]
	var zf := [0.015, -0.005, -0.025, -0.045]
	for i in 2:                     # (the ring and little fingers lie along under it)
		var a := deg_to_rad(float(angs[i]))
		var rr := CR + 0.011 + 0.004 * i
		p = r.hand_with_aim(p, i + 2, cx * Vector3(sin(a) * rr, -cos(a) * rr, float(zf[i])), 0.85)
	return r.hand_with_aim(p, 1, cx * Vector3(-(CR + 0.007), -0.008, -0.03), 0.7)


## The hold with its fingers unwrapped off the grip by `k` (0..1): every joint of every finger
## straightened together (the ring and little most: they reach furthest round), so the tips come away
## round the grip's front, not across it; the thumb stays round its back.
static func _unwrap(p: Dictionary, k: float) -> Dictionary:
	var o := p.duplicate()
	o["f"] = [0.0, 0.0, -0.8 * k, -0.9 * k, -1.1 * k, -1.2 * k, 0.0]
	return o


## A forearm direction given in the gun's own space (wrist -> elbow) in the camera's frame, as hand_pose takes it.
static func _arm(r, m: Dictionary, v: Vector3) -> Vector3:
	return (r._cam_to_root(m).inverse() * v).normalized()


## The primer's T-knob where it is now (root space).
static func _knob(r, m: Dictionary) -> Vector3:
	return (m["bolt_rest"] as Vector3) + (PRIMER_KNOB - P_PRIMER) + Vector3(0.0, 0.0, maxf(r.bolt_hold, 0.0))


## The support hand, beat by beat (study_3 flamer R1-R6): off the front grip, the index pad under the
## clamp lever's knob flipping it up (the palm up, the other fingers curled below the strap); the
## canister taken in its hold, turned off its lugs and pulled down along its neck, let go; to the
## pouch and back with a fresh one, on, turned to lock; the palm flat on the strap's outer face
## swinging it shut (turning with it); then back to the front grip below the canister, or on an
## empty out round the canister's left to pinch the primer's T-knob from the side (thumb behind it,
## index in front, the palm toward the chamber) for two strokes, and back the same way.
static func _support(r, m: Dictionary, s: float, empty: bool, rest: Transform3D, cx: Transform3D, shown: bool, ca: float) -> void:
	var p_rest: Dictionary = r.hand_rest(m, "l")
	var p_off: Dictionary = _moved(p_rest, Vector3(-0.03, -0.035, 0.02), 0.7, -1.0, 0.6)
	# the clamp lever: the index pad under its knob, the palm up, the other fingers curled below the strap
	var knob: Vector3 = _on_clamp(P_CLAMP + LEVER, ca)
	var lev_f := [0.2, -0.2, 0.0, 1.0, 1.05, 1.1]
	# (the palm toward the gun as the eye sees it, the forearm hanging below it in the palm's plane, the
	# fingers up: a palm turned down onto the knob would lay the forearm flat out across the view)
	var lev_n: Vector3 = (r._cam_to_root(m) * LEV_N_CAM).normalized()
	var p_lev: Dictionary = r.hand_pose(m, "l", knob + Vector3(-0.009, -0.014, 0.0), "index", lev_n, ARM_LEVER_CAM, lev_f, 1.0)
	var p_lev0: Dictionary = r.hand_pose(m, "l", _on_clamp(P_CLAMP + LEVER, 0.0) + Vector3(-0.025, -0.03, 0.01), "index", lev_n, ARM_LEVER_CAM, [0.7], 1.0)
	# the canister in the hand, wherever it is
	var p_can: Dictionary = _can_pose(r, m, cx)
	# off the canister's left, the palm in toward it, fingers half open (the way round it)
	var p_side: Dictionary = r.hand_pose(m, "l", Vector3(-0.13, -0.19, -0.12), "palm", Vector3(1.0, 0.0, 0.0), ARM_WAY, [0.5], 1.0)
	# the strap: the flat palm on its outer face, facing the gun as the eye sees it (in, a little down
	# and forward) and pushing it shut: the strap rolls along the palm as it swings (the contact is
	# wherever its outer face meets the palm's plane), so the hand never turns down onto it (which
	# laid the forearm flat out across the view) and the forearm hangs below it
	# (the heel of the hand on the strap's lower-left outer face, SLAM_PHI round the ring from its
	# centre (shut): the strap's own outward normal there, turned with the strap to its angle ca, so
	# the palm rides on it and turns with it as it swings shut; the forearm hangs below it)
	var sdn0 := Vector3(cos(SLAM_PHI), sin(SLAM_PHI), 0.0)
	var sdn: Vector3 = Basis(Vector3.BACK, ca) * sdn0      # (the strap's outward normal where the palm meets it)
	var slam_f := SLAM_F
	# (over the strap's last few degrees the heel of the hand comes onto the canister behind the band
	# as well: eased out off the band by that much, never shoved off it by the backstop in a frame)
	var p_slam: Dictionary = r.hand_pose(m, "l", _on_clamp(STRAP_C + sdn0 * (SLAM_OFF + 0.005 * smoothstep(-0.3, 0.0, ca)), ca), "palm", -sdn, ARM_SLAM_CAM, slam_f, 1.0)
	var p: Dictionary
	if s < S_GRAB:
		var near_can: Dictionary = _moved(_can_pose(r, m, cx, true), Vector3(-0.02, -0.025, 0.0))
		# (the fingers open off the grip first, then the hand leaves it: they wrap round its front)
		# (the lever flipped, the hand drops off it and glides round under the canister onto it)
		if s < S_CLAMP + 0.03:
			p = r.hand_path(s, [[0.04, p_rest], [0.12, _moved(_unwrap(p_rest, 0.3), GRIP_DOWN * 0.05)],
				[0.15, _moved(_unwrap(p_rest, 0.8), GRIP_DOWN * 0.065 + Vector3(-0.02, 0.0, 0.0))], [0.19, _moved(p_off, GRIP_DOWN * 0.03)], [0.27, p_lev0], [0.31, p_lev], [S_CLAMP + 0.03, p_lev]])
		else:
			# (in onto it along its palm's facing, the fingers already shaped round it)
			var n_can: Vector3 = (cx.basis * Vector3(0.6, 0.8, 0.0)).normalized()
			var in_can: Dictionary = _moved(_can_pose(r, m, cx, false, null, false), -n_can * 0.035)
			# (first back off the knob, behind the open strap's band, which hangs down and out to the left
			# across the way, then in onto the canister from behind the band)
			# (on it a moment before it turns: the last of the glide's blend leaves the fingers half aimed)
			p = _glide(r, s, S_CLAMP + 0.03, S_GRAB - 0.02, [p_lev, _moved(p_lev, Vector3(-0.02, -0.01, 0.03), 0.5), _moved(in_can, Vector3(0.0, 0.0, 0.015)), p_can], 0.3, 0.45) \
				if s < S_GRAB - 0.02 else p_can
	elif s < S_DROP:
		p = p_can
	elif s < S_BACK:
		var fresh: Dictionary = _can_pose(r, m, _can(r, rest, S_BACK)[0])
		var pouch: Dictionary = r.hand_pose(m, "l", r.POUCH, "palm", Vector3(0.3, 1.0, 0.0), Vector3(-0.3, -0.9, 0.3), [0.5], 1.0)
		var cl: Transform3D = _can(r, rest, S_DROP - 0.001)[0]
		var let: Dictionary = _can_pose(r, m, cl)
		p = r.hand_path(s, [[S_DROP, let], [0.95, _moved(_can_pose(r, m, cl, true), Vector3(-0.015, -0.035, 0.01))], [1.22, pouch], [1.3, pouch],
			[S_BACK - 0.05, _moved(_can_pose(r, m, _can(r, rest, S_BACK)[0], true), Vector3(-0.015, -0.03, 0.01))], [S_BACK, fresh]])
	elif s < 2.2:
		# (turning it back onto the lugs: the hand keeps the bearing it had on the turned canister, so the
		# forearm stays out below the shroud as the canister comes square)
		p = r.hand_mix(p_can, _can_pose(r, m, cx, false, _can_x(rest, TWIST * 0.6, 0.0).basis), smoothstep(S_SEAT, 2.1, s))
	elif s < 2.4:
		var let2: Dictionary = _can_pose(r, m, rest)
		# (off the canister's side, out below the open strap's ring, then up onto its outer face)
		# (one eased glide: off the canister's face, fingers opening, down and out below the open
		# strap, then in onto its outer face along its normal as it starts to swing; no overshoot)
		var ca_on: float = _clamp_a(r, m, S_ON)
		var n_on: Vector3 = Basis(Vector3.BACK, ca_on) * Vector3(cos(SLAM_PHI), sin(SLAM_PHI), 0.0)
		var on_strap: Dictionary = r.hand_pose(m, "l", _on_clamp(STRAP_C + Vector3(cos(SLAM_PHI), sin(SLAM_PHI), 0.0) * SLAM_OFF, ca_on), "palm", -n_on, ARM_SLAM_CAM, SLAM_F, 1.0)
		# (out to the left behind the band first, then forward past its edge onto its face)
		# (the fingers open as the palm lifts off the canister's face, straight out from its axis; the
		# hand turned to the strap's facing well out from it, then in along the strap's normal)
		var g2: Vector3 = _gp(let2)
		var out_c: Vector3 = (g2 - Vector3(STRAP_C.x, STRAP_C.y, g2.z)).normalized()
		var lift: Dictionary = _moved(let2, out_c * 0.026 + Vector3(0.0, 0.0, 0.035), 1.0)     # (and back: the fingertips, under the canister, out of the band's plane)
		lift["f"] = (on_strap["f"] as Array).duplicate()     # (straightened as it lifts: no finger left hooked down)
		# (then down and out past the band's hanging loop, forward beside it, and up along its outer
		# face into place: the heel of the hand comes up under it, no hook out and back)
		var below: Dictionary = _moved(on_strap, n_on * 0.04 + Vector3(0.0, -0.008, 0.0))
		var below_back: Dictionary = _moved(on_strap, n_on * 0.06 + Vector3(0.0, -0.03, 0.09))
		p = _glide(r, s, 2.2, S_ON, [let2, lift, below_back, below, on_strap], 0.3, 0.45) if s < S_ON else p_slam
	elif not empty:
		var gone: Dictionary = _moved(p_slam, Vector3(-0.035, -0.045, 0.0), 0.7)
		var below: Dictionary = _moved(p_rest, GRIP_DOWN * 0.075 + Vector3(-0.05, 0.0, 0.0), 0.6, -1.0, 0.5)
		p = r.hand_path(s, [[2.4, p_slam], [2.47, gone], [2.54, below], [2.59, _moved(_unwrap(p_rest, 0.8), GRIP_DOWN * 0.06 + Vector3(-0.01, 0.0, 0.0))], [2.62, _moved(_unwrap(p_rest, 0.3), GRIP_DOWN * 0.05)], [2.65, p_rest]])
	else:
		var kn := _knob(r, m)
		var pinch_f := [0.0, 0.0, 0.0, 0.3, 1.2, 1.2]
		var p_pump: Dictionary = r.hand_pose(m, "l", kn + Vector3(-0.036, -0.02, 0.0), "pinch", Vector3(1.0, 0.0, 0.0), ARM_PUMP, pinch_f, 1.0)
		p_pump = r.hand_with_aim(r.hand_with_aim(p_pump, 1, kn + Vector3(-0.012, -0.008, 0.013), 0.7), 2, kn + Vector3(-0.024, -0.02, -0.012), 0.7)
		var p_near: Dictionary = _moved(r.hand_pose(m, "l", kn, "pinch", Vector3(1.0, -0.1, 0.0), ARM_PUMP, [0.6], 1.0), Vector3(-0.03, -0.012, 0.0))
		var p_side2: Dictionary = r.hand_pose(m, "l", Vector3(-0.12, -0.22, -0.10), "palm", Vector3(1.0, 0.0, 0.0), ARM_WAY, [0.5], 1.0)
		var p_side3: Dictionary = r.hand_pose(m, "l", Vector3(-0.12, -0.24, -0.28), "palm", Vector3(1.0, 0.0, 0.0), ARM_WAY, [0.5], 1.0)
		var below2: Dictionary = _moved(p_rest, GRIP_DOWN * 0.075 + Vector3(-0.035, 0.0, 0.0), 0.6, -1.0, 0.5)
		if s < 2.95:
			p = _glide(r, s, 2.4, 2.54, [p_slam, _moved(p_slam, Vector3(-0.04, -0.05, 0.0), 0.7), p_side, p_near, p_pump], 0.3, 0.4)
		else:
			p = _glide(r, s, 2.95, 3.3, [p_pump, p_near, p_side2, p_side3, below2, _moved(_unwrap(p_rest, 0.8), GRIP_DOWN * 0.06 + Vector3(-0.01, 0.0, 0.0))], 0.3, 0.4) if s < 3.3 \
				else r.hand_path(s, [[3.3, _moved(_unwrap(p_rest, 0.8), GRIP_DOWN * 0.06 + Vector3(-0.01, 0.0, 0.0))], [3.33, _moved(_unwrap(p_rest, 0.3), GRIP_DOWN * 0.05)], [3.36, p_rest]])
	r.hand_apply(m, p, true)
	if s >= 2.25 and s < 2.42:
		r._clear_hand(m, "l", ["clamp"], sdn)        # (the palm on the strap: off it along its outward normal only)
	# the backstop: nothing of the hand inside the gun, the strap, the primer, or a canister it isn't
	# holding by its hold
	if not (p["pos"] as Vector3).is_equal_approx(p_rest["pos"]) or absf(float(p["f"][0])) > 0.01:
		var parts: Array = ["body", "clamp", "bolt"]
		if shown:
			parts.append("mag")
		r._clear_hand(m, "l", parts)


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
