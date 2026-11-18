## The ELEPHANT GUN's reload (scripts/guns/elephant.gd builds the gun, tools/blender/elephant.py the
## model): a British boxlock double rifle in .577 Nitro Express with ejectors, reloaded the way a
## dangerous-game double is in the field.
##
## The real procedure (sources: the research brief's ELEPHANT GUN section and elephant.json in the
## scratchpad's me/research: Westley Richards' "how to" and patent notes (push the top lever with the
## flat of the thumb; let the barrels fall and press them to full open; "just lift the barrels onto
## the action firmly and smoothly", never touch the lever to close), the Remington break-action manual
## (finger out of the guard; push the top lever fully right), riflemagazine.com on bolting, shotgunlife
## and the Nosler forum on selective ejectors (only a fired case is thrown, an unfired round is lifted
## a few mm), vintageguns.co.uk on the Baker ejector, Chuck Hawks, Rifle Shooter; checked again here
## on africahunting.com "Loading a Double Rifle quickly" (a pair pulled from the belt with two fingers
## and the thumb, or held between the fingers of the left hand; "open it one handed, and stuff the two
## new ones in by reaching across to the breech"; load both at once):
##   - the right hand never leaves the grip: its index finger comes out of the guard and its thumb
##     pushes the top lever fully to the right; the lever STAYS over while the gun is open and snaps
##     back to centre by itself as the barrels lock;
##   - the barrels and fore-end fall on the cross pin under their own weight, the left hand pressing
##     them to full gape (which cocks both locks: the cocking indicators stand proud);
##   - the extractor halves (one leg per barrel) lift both rims as the gun opens; at full gape the
##     ejector kicker of each FIRED barrel trips and throws its case back over the shoulder; an
##     unfired round is only lifted (8 mm) and stays;
##   - the left hand leaves the fore-end (the barrels hang open), pulls a pair of rounds from the
##     belt loops, brings them over the breech and drops BOTH in at once (one, with one barrel fired):
##     they slide down the chambers and rest on the raised legs;
##   - the left hand goes back to the fore-end and lifts the barrels firmly onto the action (the stock
##     stays braced, no flick): the breech face pushes the legs and the rims home, the bolt snaps into
##     the bites and the top lever springs back to centre; then the gun is remounted, the index finger
##     back on the front trigger (the right barrel's). The tang safety of a dangerous-game double is
##     usually NOT automatic, so it stays at FIRE throughout (the "safety" part is not moved).
##   The front trigger fires the right barrel first, so with one round left (partial) the right
##   barrel is the fired one: only its case is thrown, only it is loaded.
##
## Lengths (game balance): empty 2.9 s, as before (a practised hunter takes about 3 s: no compression
## needed); partial 2.55 s (0.88: one round, the same steps; within 15% of the old 2.9).
## Beats, as fractions of the reload (s at 2.9 / at 2.55):
##   0.00-0.10  down from the shoulder to the loading pose (the muzzle dipped, the gun turned in and
##              brought over toward the centre so the breech faces the eye); the right index comes
##              out of the guard; 0.03 the thumb goes up over the strap onto the lever's thumb piece
##   0.075-0.10 the thumb pushes the lever fully right (0.55 rad): "open" (its snick at 0)
##   0.10-STOP  the barrels fall on the pin, gathering speed, the left hand pressing (STOP = 0.10 +
##              0.21 s, the stop knock inside "open": t 0.172 / 0.182); both legs lift 8 mm over the
##              last half of the swing; the indicators pop proud at 60% of it; the thumb comes back
##              to the grip
##   STOP       full gape: the fired barrels' kickers throw the cases (debris, back and up over the
##              right shoulder): "extract" (two kickers) or "eject1" (one); the fired legs stand 14 mm
##              out; the gun jolts with the stop
##   0.20-0.31  the left hand lets go of the fore-end and drops to the belt (off screen)
##   0.31-0.36  pulls the pair (one round, partial) from the loops: "belt" (no jolt)
##   0.36-0.47  up and over the breech, reaching across from the left, palm down on the rounds,
##              which are turned with the hand until they line up with the bores
##   0.47-0.52  pushes them down into the chambers (rims from 104 to 50 mm out); lets go
##   0.52-0.54  they slide the rest of the way and land on the legs: "load2" / "load1" (seat at 0.07)
##   0.54-0.655 the hand lifts off and goes back onto the fore-end (the fingers close round it)
##   0.655-0.745 a small dip of the gun (anticipation), then the barrels lifted, faster and faster, onto
##              the action; the legs and rims pushed home over the last 30% of the swing
##   0.745      LOCK: "close", the lever snaps back to centre, the slam (jolt up through the gun)
##   0.75-1.00  remount: back to the hold, the index finger back on the front trigger from 0.84
## Sounds: elephant_open, _extract, _close (audio/reloads.py); elephant_eject1, _belt, _load2, _load1
## (audio/reload_elephant.py).

const Models = preload("res://scripts/weapon_models.gd")

const OPEN := -0.62            # the hinge's full gape (rad about X)
const T_THUMB := 0.03          # the thumb starts up to the lever
const T_LEV0 := 0.075          # the thumb starts pushing the lever over
const T_LEV1 := 0.10           # the lever fully over; the barrels start to fall
const STOP_S := 0.21           # s from the lever's snick to the barrels' stop (the "open" sound)
const T_LH_OFF := 0.2          # the left hand lets go of the fore-end
const T_BELT := 0.31           # at the belt
const T_BELT_HIT := 0.335      # the pair comes out of the loops
const T_UP := 0.36             # leaves the belt
const T_OVER := 0.47           # the rounds lined up over the chambers
const T_LET := 0.52           # let go
const T_SEAT := 0.54          # rims on the legs
const T_GRASP := 0.655         # the left hand back round the fore-end
const T_LIFT := 0.672          # the barrels start up
const T_LOCK := 0.745          # locked
const T_TRIG := 0.84           # the index finger back to the trigger
const LOAD_OUT := 0.104        # the rims' distance behind the breech face with the noses at the chamber mouths
const LET_OUT := 0.05          # where the hand lets the rounds go
const BELT := Vector3(-0.07, -0.34, 0.09)     # the cartridge loops (root space, off screen below)
const SND_STOP := 0.21         # the barrels' stop in "open"
const SND_SEAT := 0.07         # the rims landing in "load2" / "load1"
const SND_BELT := 0.12         # the pair clearing the loops in "belt"

# the gun's loading pose (camera-space offsets): down from the shoulder, the muzzle dipped, turned in
# and brought toward the centre, rolled a little so the open breech faces the eye
const LOAD_P := Vector3(-0.055, 0.008, 0.03)
const LOAD_R := Vector3(-0.1, 0.18, 0.1)

# the right hand's thumb on the top lever: the hand rolled up on the wrist and slid up the grip a
# little so the flat of the thumb reaches the thumb piece (solved against the model by a search)
const RH_ON := Vector3(-0.25, 0.25, 0.25)      # turned (on its hold), the thumb at the closed lever
const RH_PUSH := Vector3(-0.25, 0.25, 0.0)     # ... at the lever pushed over
const RH_SHIFT := Vector3(0.0, 0.0, -0.025)
const THUMB_CURL := -1.0
const THUMB_SPREAD := -0.8
const INDEX_OUT := -0.22                        # the index finger straightened out of the guard


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * (1.0 if empty else 0.88)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	# which barrels fired: both when run dry, else the right one (the front trigger fires it first)
	var fired := [r.reload_empty, true]          # [0] the left barrel, [1] the right
	r.reload_ev["fired"] = fired
	# a fired chamber holds its empty case, not a live round; its lock is down (indicator flush)
	var breech: Array = m["breech"]
	var empties: Array = m.get("empties", [])
	var cocks: Array = m.get("cocks", [])      # [0] the right lock's, [1] the left's
	for i in 2:
		if fired[i]:
			if i < breech.size():
				(breech[i] as Node3D).visible = false
			if i < empties.size():
				(empties[i] as Node3D).visible = true
	for k in cocks.size():
		var barrel := 1 if k == 0 else 0
		if fired[barrel]:
			var c: Node3D = cocks[k]
			c.position = _rest(c) - c.basis.x * float(m.get("cock_out", 0.0011))
	_local_frame(m)


## A node's place at rest (remembered the first time it is asked for).
static func _rest(n: Node3D) -> Vector3:
	if not n.has_meta("rest"):
		n.set_meta("rest", n.position)
	return n.get_meta("rest")


## The barrels' opening, 0 shut .. 1 full gape, through the reload.
static func _gape(t: float, stop: float) -> float:
	if t < T_LEV1 or t >= T_LOCK:
		return 0.0
	if t < stop:
		var u := (t - T_LEV1) / (stop - T_LEV1)
		return u * u * (0.55 + 0.45 * u)               # falling under their weight and the hand: faster and faster to the stop
	if t < T_LIFT:
		return 1.0
	var v := (t - T_LIFT) / (T_LOCK - T_LIFT)
	return 1.0 - pow(v, 1.7)                          # lifted: slow to start, arriving at speed


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var hinge: Node3D = m["bolt"]
	var total: float = maxf(r.reload_total, 0.1)
	var fired: Array = r.reload_ev.get("fired", [true, true])
	var both: bool = fired[0] and fired[1]
	var stop := T_LEV1 + STOP_S / total
	var ext_t: float = float(m.get("extract_travel", 0.008))
	var ej_t: float = float(m.get("eject_travel", 0.014))

	# ---- the gun
	var dip := Vector3(-0.035, 0.0, 0.0)              # anticipation before the lift
	var dp: Vector3 = r._kf(t, [[0.0, Vector3.ZERO], [0.1, LOAD_P * 0.9], [stop, LOAD_P], [T_UP, LOAD_P + Vector3(0.0, 0.004, 0.0)],
		[T_OVER, LOAD_P + Vector3(0.004, 0.01, 0.005)], [T_SEAT, LOAD_P + Vector3(0.004, 0.008, 0.005)], [T_GRASP, LOAD_P],
		[T_LIFT, LOAD_P + Vector3(0.0, -0.006, 0.0)], [T_LOCK, LOAD_P * 0.7], [0.84, Vector3(0.0, -0.004, 0.004)], [0.96, Vector3.ZERO]])
	var dr: Vector3 = r._kf(t, [[0.0, Vector3.ZERO], [0.1, LOAD_R * 0.85], [stop, LOAD_R], [T_UP, LOAD_R + Vector3(0.0, 0.0, 0.03)],
		[T_OVER, LOAD_R + Vector3(0.04, -0.02, 0.06)], [T_SEAT, LOAD_R + Vector3(0.04, -0.02, 0.05)], [T_GRASP, LOAD_R],
		[T_LIFT, LOAD_R + dip], [T_LOCK, LOAD_R * 0.75], [0.84, Vector3(0.02, 0.0, 0.0)], [0.96, Vector3.ZERO]])
	r._pose_r = dr

	# ---- the top lever: over with the thumb, held over by the open barrels, snapped back at the lock
	var lever: Node3D = m.get("top_lever")
	var lever_open: float = float(m.get("lever_open", 0.55))
	if lever != null:
		var la := 0.0
		if t >= T_LEV0 and t < T_LOCK:
			la = lever_open * smoothstep(T_LEV0, T_LEV1, t)
		elif t >= T_LOCK and t < T_LOCK + 0.012:
			la = lever_open * (1.0 - (t - T_LOCK) / 0.012)
		lever.rotation.y = la
	r._rsnd_at("open", t, T_LEV1, 0.0, -2.0)

	# ---- the barrels on the cross pin
	var g := _gape(t, stop)
	hinge.rotation.x = OPEN * g
	if r._once("stop", t >= stop):
		r.rv += Vector3(-0.35, 0.0, -0.12)              # the barrels hit their stop: the gun nods with them
		r.pv += Vector3(0.0, -0.06, 0.0)
	# the locks are cocked by the opening barrels: the fired ones' indicators pop proud
	if r._once("cock", g >= 0.6):
		for c in m.get("cocks", []):
			(c as Node3D).position = _rest(c)

	# ---- the ejector legs: both lifted by the opening; a fired one's kicker throws it at the stop;
	# pushed home by the breech face over the last 30% of the close
	var legs: Array = m.get("ejectors", [])
	for i in legs.size():
		var leg: Node3D = legs[i]
		var tr := 0.0
		if t < T_LIFT:
			tr = ext_t * smoothstep(0.4, 1.0, g)
			if fired[i] and t >= stop:
				tr = ej_t
		else:
			tr = (ej_t if fired[i] else ext_t) * smoothstep(0.0, 0.3, g)
		leg.position = _rest(leg) + Vector3(0, 0, tr)
	var empties: Array = m.get("empties", [])
	if r._once("kick", t >= stop):
		_throw(r, m, fired)
		if both:
			r._rsnd("extract", -2.0)
		else:
			r._rsnd("eject1", -2.0)
	for i in empties.size():
		(empties[i] as Node3D).visible = fired[i] and t < stop
	# the fresh rounds become the chambered ones as they land on the legs
	var breech: Array = m["breech"]
	for i in breech.size():
		if fired[i]:
			(breech[i] as Node3D).visible = t >= T_SEAT

	# ---- where things are (gun root space, the barrels turned)
	var hb: Basis = hinge.transform.basis
	var bface: Node3D = m.get("breech_face")
	var mouth: Vector3 = hinge.transform * (bface.position if bface != null else Vector3(0, 0.027, 0.072))
	var cx := 0.0 if both else 0.0125                 # the hand's grip: between the pair, or on the one round
	# the pair's rims, behind the breech face along the bores
	var out := LOAD_OUT
	if t >= T_OVER:
		out = r._kf1(t, [[T_OVER, LOAD_OUT], [T_LET, LET_OUT]])
		if t >= T_LET:
			var u := clampf((t - T_LET) / (T_SEAT - T_LET), 0.0, 1.0)
			out = lerpf(LET_OUT, ej_t, u * u)            # sliding down the chambers
	var held: Node3D = m["held"]
	held.visible = t >= T_BELT_HIT - 0.01 and t < T_SEAT
	if held.get_child_count() >= 2:
		(held.get_child(0) as Node3D).visible = both
	if r._once("snd_belt", t >= T_BELT_HIT - SND_BELT / total):
		Sfx.play("r_elephant_belt", -6.0, 0.04)     # (a light sound: no jolt of the view)
	r._rsnd_at(("load2" if both else "load1"), t, T_SEAT, SND_SEAT, -2.0)
	if r._once("seat", t >= T_SEAT):
		r.rv += Vector3(-0.08, 0.0, 0.0)

	# ---- the left hand
	var lh: Node3D = m.get("lh")
	if lh != null:
		var lf: Array = _local_frame(m)
		var rest_l: Transform3D = m["lh_rest"]
		var hr := Basis(Vector3.RIGHT, hinge.rotation.x)
		var hinge_rest := Transform3D(Basis(), m["bolt_rest"])
		var fore_p: Vector3 = hinge.transform * (hinge_rest.affine_inverse() * rest_l.origin)
		var fore_f: Vector3 = hr * rest_l.basis * lf[0]
		var fore_n: Vector3 = hr * rest_l.basis * lf[1]
		# over the breech: the hand reaching across from the left and behind, the fingers across the
		# rounds (to the right and down along them), the palm down on them
		var load_f: Vector3 = (hb.x - hb.z * 0.8).normalized()
		var load_n: Vector3 = -hb.y
		var top := hb * Vector3(cx, 0.0165, -0.03)      # the fingers on top of the rounds, 3 cm from the rims
		var belt_f := Vector3(0.2, -0.7, -0.6)
		var belt_n := Vector3(0.8, 0.1, 0.3)
		var over: Vector3 = mouth + hb * Vector3(0, 0, LOAD_OUT) + top + hb * Vector3(0, 0.03, 0)
		var top_l := Vector3(cx, 0.0165, -0.03)
		if t < T_LH_OFF or t >= T_GRASP:
			# on the fore-end, riding down and up with the barrels
			_hold(r, m, fore_p, fore_f, fore_n, 0.0, 0.0)
		elif t < T_UP:
			var mid := fore_p.lerp(BELT, 0.45) + Vector3(-0.02, -0.03, 0.04)
			var p: Vector3 = r._kf(t, [[T_LH_OFF, fore_p], [0.26, mid], [T_BELT, BELT], [T_UP, BELT + Vector3(0.0, 0.01, 0.0)]])
			var w := smoothstep(T_LH_OFF, T_BELT, t)
			var op := smoothstep(T_LH_OFF, 0.24, t) * 0.6
			if t > T_BELT:
				op = lerpf(0.6, 0.35, smoothstep(T_BELT, T_BELT_HIT, t))
			_hold(r, m, p, fore_f.lerp(belt_f, w), fore_n.lerp(belt_n, w), op, 0.0)
		elif t < T_OVER:
			var w := smoothstep(T_UP, T_OVER - 0.03, t)
			var p: Vector3 = r._kf(t, [[T_UP, BELT + Vector3(0.0, 0.01, 0.0)], [0.42, over + Vector3(-0.03, -0.05, 0.03)], [T_OVER, mouth + hb * Vector3(0, 0, LOAD_OUT) + top]])
			_hold(r, m, p, belt_f.lerp(load_f, w), belt_n.lerp(load_n, w), 0.35, smoothstep(T_UP, T_UP + 0.04, t))
		elif t < T_LET:
			_hold(r, m, mouth + hb * Vector3(0, 0, out) + top, load_f, load_n, 0.35, 1.0)
		else:
			# let go: the fingers open, the hand lifts off and goes back to the fore-end
			var let_p: Vector3 = mouth + hb * Vector3(0, 0, LET_OUT) + top
			var p: Vector3 = r._kf(t, [[T_LET, let_p], [T_SEAT, let_p + hb * Vector3(0, 0.015, 0.01)], [0.59, fore_p.lerp(let_p, 0.5) + Vector3(-0.02, -0.02, 0.02)], [T_GRASP, fore_p]])
			var w := smoothstep(T_SEAT, T_GRASP - 0.01, t)
			var op := 0.35 + 0.35 * smoothstep(T_LET, T_SEAT, t)
			op = lerpf(op, 0.0, smoothstep(0.62, T_GRASP, t))
			_hold(r, m, p, load_f.lerp(fore_f, w), load_n.lerp(fore_n, w), op, 1.0 - smoothstep(T_SEAT, T_GRASP, t))
		# the rounds in the hand until they're let go (turned with it), then along the bores
		if held.visible:
			if t < T_OVER:
				var want_load: Basis = _frame(load_f, load_n) * _frame(lf[0], lf[1]).inverse()
				var b: Basis = (lh.transform.basis.orthonormalized() * want_load.inverse() * hb).orthonormalized()
				var gp: Vector3 = lh.transform * _grip_local(m)
				held.transform = Transform3D(b, gp - b * top_l)
			else:
				held.transform = Transform3D(hb, mouth + hb * Vector3(0, 0, out))

	# ---- the right hand: on the grip throughout; the thumb works the lever, the index finger out of
	# the guard until the gun is back up
	var rh: Node3D = m.get("rh")
	if rh != null and rh.has_meta("hand_skel"):
		var rest_r: Transform3D = m["rh_rest"]
		var on := smoothstep(T_THUMB, T_LEV0, t) * (1.0 - smoothstep(T_LEV1 + 0.01, T_LEV1 + 0.07, t))
		var push := smoothstep(T_LEV0, T_LEV1, t)
		var rot: Vector3 = RH_ON.lerp(RH_PUSH, push) * on
		# (set straight on its node, not through _hand: the hand stays on the grip, turning with the gun)
		rh.transform = Transform3D(rest_r.basis * Basis.from_euler(rot), rest_r.origin + RH_SHIFT * on)
		var sk: Skeleton3D = rh.get_meta("hand_skel")
		rh.set_meta("open_w", -1.0)
		Models.hand_open(sk, 0.0)
		if on > 0.001:
			Models.digit(sk, 1, THUMB_CURL, on, THUMB_SPREAD)
		var out_w := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(T_TRIG, 0.92, t))
		if out_w > 0.001:
			Models.digit(sk, 2, INDEX_OUT, out_w)

	# ---- the lock
	r._rsnd_at("close", t, T_LOCK, 0.0, 2.0)
	if r._once("slam", t >= T_LOCK):
		r._slam(m, Vector3(-1.2, 0.25, 0.45))
	return [dp, dr]


## Throw the fired cases: each one's ejector kicks it back out of its chamber and over the right
## shoulder, tumbling (world debris, from the case's own place at the breech).
static func _throw(r, m: Dictionary, fired: Array) -> void:
	var cam: Basis = r.camera.global_basis
	var empties: Array = m.get("empties", [])
	var hinge: Node3D = m["bolt"]
	var back: Vector3 = hinge.global_basis.z.normalized()      # out of the chambers
	for i in empties.size():
		if not fired[i]:
			continue
		var en: Node3D = empties[i]
		if en.get_child_count() == 0:
			continue
		var mi: MeshInstance3D = en.get_child(0)
		var vel: Vector3 = r.player.velocity + back * randf_range(2.2, 2.8) + cam.y * randf_range(1.0, 1.5) + cam.x * (randf_range(0.9, 1.3) if i == 1 else randf_range(0.3, 0.6))
		Fx.debris(mi.mesh, mi.material_override, mi.global_transform.orthonormalized(), Vector3(0.019, 0.019, 0.076), vel,
			Vector3(randf_range(-6, 6), randf_range(-14, 14), randf_range(-6, 6)), 5.0, 0.05)
	r.rv += Vector3(0.12, 0.0, 0.05)


# ---- the support hand (as the PUMP-12's reload does it: a frame for the hand, its fingers, a grip point)

## The support hand's own axes at its hold (its node's space): the way its fingers point (wrist to
## the middle knuckle) and the palm's normal (out of the palm, the side the fingers curl to). Cached.
static func _local_frame(m: Dictionary) -> Array:
	var lh: Node3D = m.get("lh")
	if lh == null or not lh.has_meta("hand_skel"):
		return [Vector3(1, 0, 0), Vector3(0, 1, 0)]
	if lh.has_meta("el_frame"):
		return lh.get_meta("el_frame")
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	Models.hand_open(sk, 0.0)
	var wr: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("hand")).origin
	var k2: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f2_1")).origin
	var k3: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f3_1")).origin
	var k5: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f5_1")).origin
	var j3: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f3_3")).origin
	var f := (k3 - wr).normalized()
	var n := f.cross(k5 - k2).normalized()
	if n.dot(j3 - k3) < 0.0:                    # the curled fingers go to the palm's side
		n = -n
	var out := [f, n]
	lh.set_meta("el_frame", out)
	return out


static func _frame(f: Vector3, n: Vector3) -> Basis:
	var x := f.normalized()
	var z := x.cross(n).normalized()
	return Basis(x, z.cross(x), z)


## The point on the support hand's fingers that holds the rounds (the middle joints of the index
## and middle fingers), in the hand node's space.
static func _grip_local(m: Dictionary) -> Vector3:
	var lh: Node3D = m["lh"]
	var sk: Skeleton3D = lh.get_meta("hand_skel")
	var a: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f2_2")).origin
	var b: Vector3 = sk.transform * sk.get_bone_global_pose(sk.find_bone("f3_2")).origin
	return (a + b) * 0.5


## The support hand turned so its fingers point along `fw` and its palm faces `nw` (root space), its
## fingers opened `open` (0 its hold .. 1 open), then moved so that, by `gb` (0 .. 1), its node or
## its grip point (the middle joints of the index and middle fingers) lands on `at`. Turned through
## the rig's _hand, so the forearm still hangs toward the body.
static func _hold(r, m: Dictionary, at: Vector3, fw: Vector3, nw: Vector3, open: float, gb: float) -> void:
	var lh: Node3D = m.get("lh")
	if lh == null:
		return
	var lf: Array = _local_frame(m)
	var want: Basis = _frame(fw, nw) * _frame(lf[0], lf[1]).inverse()
	var counter := Basis.from_euler(r.r - (r.anchor_r - r._pose_r))
	var rest_b: Basis = (m["lh_rest"] as Transform3D).basis
	var rot: Vector3 = (rest_b.inverse() * counter * want).get_euler()
	r._hand(m, at, rot)
	if lh.has_meta("hand_skel"):
		var sk: Skeleton3D = lh.get_meta("hand_skel")
		lh.set_meta("open_w", -1.0)              # (so the rig's _hand_open sets them again next frame)
		Models.hand_open(sk, open)
		if gb > 0.0:
			lh.position = at - lh.transform.basis * _grip_local(m) * gb


static func reset(r, m: Dictionary) -> void:
	var lever = m.get("top_lever")
	if lever is Node3D:
		(lever as Node3D).rotation = Vector3.ZERO
	for leg in m.get("ejectors", []):
		var n: Node3D = leg
		if n.has_meta("rest"):
			n.position = n.get_meta("rest")
	var saf = m.get("safety")
	if saf is Node3D:
		(saf as Node3D).position = Vector3.ZERO
	for c in m.get("cocks", []):
		var n: Node3D = c
		if n.has_meta("rest"):
			n.position = n.get_meta("rest")
	for en in m.get("empties", []):
		(en as Node3D).visible = false
	var held = m.get("held")
	if held is Node3D:
		for c in (held as Node3D).get_children():
			(c as Node3D).visible = true
	var hinge = m.get("bolt")
	if hinge is Node3D:
		(hinge as Node3D).rotation = Vector3.ZERO
