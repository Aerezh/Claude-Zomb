## The AR-7 RIFLE (DEFS index 1, model "rifle"): a fictional wood-stocked, select-fire,
## 30-round service rifle on the real US M14 / Springfield M1A pattern (with the M14E2's
## separate pistol grip, the M1A Scout Squad's length and short rail, the Ruger AC-556's
## intermediate-cartridge scale and 30-round steel magazine, the FN FAL / wooden Galil's
## hooded front sight post and finger-grooved grip). Modelled in Blender by
## tools/blender/ar7.py (-> assets/models/ar7.glb); every part shaped in section and plan,
## see that script's header for the references and the dimensions.
##
## Key real dimensions (mm): 1000 long (M1A Scout 1024, M14 1120), receiver 27 wide (the
## M14's 31 = 1 7/32 in, scaled to the 5.56 action), stock 44 round the receiver, 34 at the
## wrist, 43 at the butt, 118 tall at the buttplate; upper handguard 30 wide at its base,
## 24 on top; barrel 15-21 across, stepped; flash hider 22 x 72, five slots; magazine 22.5
## wide (25 over the floor plate), 62 deep; pistol grip 30 wide, 46 deep, raked 15 deg.
##
## Moving parts (each its own mesh, origin at its real pivot; Godot frame, m):
##   bolt / "charge"   the operating rod with its handle on the right (one flat-sided
##                     forged lug, the thumb lip at its rear), the bolt and its roller in
##                     the open top of the receiver: all one piece here (they ride back
##                     together); origin at the handle's thumb lip (0.0226, 0.0134,
##                     -0.0775); slides back along +Z, up to 0.07 m (the rig).
##   "mag"             the magazine (meta "size"), origin at its front catch lug
##                     (0, -0.0015, -0.1285): hooked in there first, then rocked back about
##                     X onto the latch ("rock": true); the top two rounds ride in it.
##   "mag_catch"       the magazine release paddle just ahead of the trigger guard, on its
##                     pin at (0, -0.040, -0.042): turns about X; + swings its bottom
##                     forward (CATCH_PRESS releases the magazine's rear lug).
##   "bolt_lock"       the bolt lock / hold-open lever on the left of the receiver, pivot
##                     (-0.015, 0.004, -0.026): turns about X; LOCK_UP (+) raises its tail
##                     and holds the bolt open, 0 is down (released).
##   "selector"        on the right rear of the receiver, pivot (0.0136, 0.007, 0.012):
##                     turns about X; 0 = auto (as modelled), SEL_SEMI = semi.
##   "trigger"         pivot (0, -0.0365, 0.003): turns about X, - pulls its blade back
##                     (TRIGGER_PULL at the break).
##   "safety"          the M14's safety blade at the front of the trigger guard, pivot
##                     (0, -0.044, -0.028): turns about X; SAFE_FIRE (0, as modelled) is
##                     forward against the guard's front, SAFE_SAFE (-0.25) pushes it back
##                     into the guard ahead of the trigger.
## The bolt stays open on an empty magazine ("slide_lock": the rig holds it 0.055 back), as
## the M14's follower lifts the bolt lock; "mag_round" is the top two rounds in the mag.
## The reload is scripts/reloads/rifle.gd.
## The M14 pattern has no dust cover (the bolt rides in the open top), so there is none.
##
## The contract: bore at y 0.008, muzzle at z -0.63, buttplate at z +0.37 (as the old
## builder); right hand (0, -0.075, 0.07), left hand (-0.012, -0.055, -0.34) "cclamp",
## trigger face (0, -0.058, -0.004): unchanged. Changed: the bolt node is the real
## operating-rod handle's thumb lip at (0.0226, 0.0134, -0.0775) (was a box at
## (0.032, 0.012, 0)), with bolt_hand (0.036, 0.024, 0.02) from it; the ejection point is over the open top of the
## receiver (0.01, 0.022, -0.09) (was (0.03, 0.02, -0.02)); the magazine's node is at its
## front lug (was the middle of a box at (0, -0.1, -0.08)).
const WM = preload("res://scripts/weapon_models.gd")

const P_MAG := Vector3(0.0, -0.0015, -0.1285)
const P_BOLT := Vector3(0.0226, 0.0134, -0.0775)      # the op-rod handle's thumb lip
const P_SEL := Vector3(0.0136, 0.0070, 0.012)
const P_LOCK := Vector3(-0.0150, 0.0040, -0.026)
const P_CATCH := Vector3(0.0, -0.0400, -0.042)
const P_TRIG := Vector3(0.0, -0.0365, 0.003)
const P_SAFE := Vector3(0.0, -0.0440, -0.0280)

const SEL_AUTO := 0.0
const SEL_SEMI := 0.55          # rad about X
const CATCH_PRESS := 0.28       # rad about X: the paddle's bottom forward, the latch off the mag
const LOCK_UP := 0.35           # rad about X: the hold-open lever's tail raised
const TRIGGER_PULL := -0.22     # rad about X: the blade back at the break
const SAFE_FIRE := 0.0          # rad about X: the safety forward, against the guard's front (as modelled)
const SAFE_SAFE := -0.25        # rad about X: the safety pushed back into the guard, ahead of the trigger

static var _mats: Dictionary = {}


## Another finish for one of the baked parts: its material copied with other shader settings.
static func _finish(parts: Dictionary, name: String, tint: Color, shine: float, rough: float, sheen: float) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("shine", shine)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("sheen", sheen)
		_mats[name] = m
	return _mats[name]


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	# parkerized steel: a dark grey-green phosphate finish, a little lighter than the black guns
	var parts := WM._glb("res://assets/models/ar7.glb", Color(1.25, 1.25, 1.25), 0.32, 0.6, 0.08)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "ar7_body")                          # parkerized steel
	var wood := WM._baked(root, parts, "ar7_wood")              # oiled walnut: a soft, low sheen
	wood.material_override = _finish(parts, "ar7_wood", Color(1.0, 1.0, 1.0), 0.16, 0.7, 0.03)
	# the magazine: hooked in at its front lug, rocked back about X onto the latch
	var mag := WM.node(root, P_MAG)
	var mm := WM._baked(mag, parts, "ar7_mag")
	var rd := WM._baked(mag, parts, "ar7_round")                # the top two rounds in the lips
	rd.material_override = _finish(parts, "ar7_round", Color(1.0, 1.0, 1.0), 0.55, 0.35, 0.2)
	rd.set_meta("mag_round", true)                              # (hidden in an emptied mag: scripts/reloads/rifle.gd)
	mag.set_meta("size", Vector3(0.025, 0.18, 0.07))
	mm.set_meta("size", Vector3(0.025, 0.18, 0.07))
	# the operating rod, its handle and the bolt (the bolt node): slide back along +Z
	var b := WM.node(root, P_BOLT)
	var bm := WM._baked(b, parts, "ar7_bolt")
	bm.material_override = _finish(parts, "ar7_bolt", Color(1.0, 1.0, 1.0), 0.5, 0.42, 0.14)    # blued
	# the selector (right rear), the bolt lock (left), the magazine catch, the trigger: turn about X
	var sel := WM.node(root, P_SEL)
	WM._baked(sel, parts, "ar7_selector")
	sel.rotation.x = SEL_AUTO
	var lock := WM.node(root, P_LOCK)
	WM._baked(lock, parts, "ar7_boltlock")
	var mc := WM.node(root, P_CATCH)
	WM._baked(mc, parts, "ar7_magcatch")
	var trig := WM.node(root, P_TRIG)
	WM._baked(trig, parts, "ar7_trigger")
	var safe := WM.node(root, P_SAFE)
	WM._baked(safe, parts, "ar7_safety")
	safe.rotation.x = SAFE_FIRE
	# the hands' holds solved for this gun (weapon_models arms(): see HOLD_SPECS): the shooting palm a
	# touch lower, further out and back on the grip, its thumb round the grip's back (under the stock's
	# wrist) onto its left side; the trigger finger's pad aimed a touch further forward on the blade
	root.set_meta("rh_palm", {"knuckle": Vector3(0.050, -0.08517, 0.02882), "n": Vector3(-1.0, 0.0, 0.0),
		"along": Vector3(0.0, -0.10367, -0.99461), "fore": Vector3(-0.33, 0.08, -1.0)})
	root.set_meta("rh_thumb", Vector3(-0.03, -0.075, 0.12))
	# the shooting palm's seat, hand-tuned after the bake: the bake's own seat left the thumb's middle
	# 1.9 mm in the stock wrist. tools/bake_hands.gd writes this over the solved "rifle:r:rifle:seat"
	# (the fingers stay as solved), so a rebake keeps it
	root.set_meta("baked_seat", {"rifle:r:rifle:seat": Vector3(0.0021, -0.0016, 0.0011)})
	root.set_meta("trigger", Vector3(0.0, -0.058, -0.0055))
	# the reload's second hold (scripts/reloads/rifle.gd), baked with the gun's: "mag" a magazine in
	# the support hand, the M14 way: the palm on its left face low down, the fingers up round its
	# front (the metacarpals 50 deg up from the bore), the thumb behind it with its pad under the
	# latch paddle's tip (mag space), the forearm from below and behind
	root.set_meta("extra_holds", [
		{"name": "mag", "side": "l", "node": mag, "pose": "cradle",
			"palm": {"knuckle": Vector3(-0.039, -0.115, 0.0), "n": Vector3(1.0, 0.0, 0.0), "along": Vector3(0.0, 0.76604, -0.64279),
				"fore": Vector3(0.2577, 0.77367, -0.56915)}, "thumb": Vector3(0.0, -0.0625, 0.0885)}])
	var lh: Node3D = WM.hands(with_arms, root, Vector3(0.0, -0.075, 0.07), Vector3(-0.012, -0.055, -0.34), false, 0.0, "cclamp")
	return WM._result(root, b, WM.node(root, Vector3(0, 0.008, -0.63)), WM.node(root, Vector3(0.01, 0.022, -0.09)), mag, fs,
		Vector3(0, -0.035, -0.31), Vector3(0, -0.025, 0.37), {"lh": lh, "rock": true,
		"slide_lock": true,                           # the bolt lock holds the bolt open on an empty mag (the M14's)
		"mag_round": rd,
		"bolt_hand": Vector3(0.036, 0.024, 0.02),     # (an offset from the handle's thumb lip)
		"charge": b, "selector": sel, "bolt_lock": lock, "mag_catch": mc, "trigger": trig, "safety": safe,
		"sel_auto": SEL_AUTO, "sel_semi": SEL_SEMI, "catch_press": CATCH_PRESS, "lock_up": LOCK_UP,
		"trigger_pull": TRIGGER_PULL, "safe_fire": SAFE_FIRE, "safe_safe": SAFE_SAFE})
