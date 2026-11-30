## The .357 snub (DEFS ".357 REVOLVER", model "revolver"): a Taurus 856, the six-shot
## small-frame double-action snub-nose, matte stainless with a 2-inch barrel and a laminated
## wood grip (the photo the model was traced from reads "856"; the real gun is a .38 Special
## +P, the game calls it a .357). Modelled in Blender by tools/blender/snub357.py
## (-> assets/models/snub357.glb), every part shaped in section and plan from the real gun
## (that script's header lists the references and every width): the 26 mm frame with its
## 15 mm top strap and rear sight groove, its top rounded over and the back of the frame
## rounded down into the grip, its lower section rounding in onto the 7 mm trigger guard as
## the one-piece forging does (only the trigger's 7.5 mm slot opens through its floor); the
## window round the cylinder with rounded corners, its rear edge the recoil shield's curve,
## the cylinder stop in its floor and the hand's tip in the shield; the barrel over its full
## ejector shroud (round on top, flat sided, 16.8 wide, the rod's channel open down the left)
## with its crowned muzzle and black ramp front sight; the turned, fluted 35.8 mm cylinder
## (rear edge radiused, front chamfered) with its stop notches and recessed extractor star;
## the teardrop cylinder release with its screw head and checkered paddle; the wood grip
## (27.6 wide at the frame, 34 across the belly, oval, a finger groove, brass escutcheons).
## The rounds are SAAMI .38 Special 158 gr LSWC: rim 11.2 x 1.47, case 9.6, 29.3 long with
## the rim, nickel primer 4.4, 39.4 overall.
##
## Real dimensions: 166 mm long, 129 tall with this grip (spec 122 with the factory rubber
## one), 35.8 wide (the cylinder), 2" barrel, 6 rounds, 22 oz.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   "hammer"         the hammer: origin at its pivot pin. Cocks by turning about X:
##                    rotation.x = HAMMER_COCK (positive: the spur back and down). Its mesh
##                    hangs under an inner kick node that _Kick turns as the shot's "bolt" kicks.
##   bolt             an empty node at the hammer's pivot: the rig slides it back along +Z on
##                    each shot (up to 0.06 m); _Kick turns the hammer by it instead (the double
##                    action's hammer back KICK rad as the trigger breaks, falling as it returns;
##                    and the trigger with it), so nothing slides out through the frame into the
##                    shooting hand's web. Root meta "hammer_free" = true stops it.
##   "trigger"        the trigger: origin at its pin. Turns about X: rotation.x =
##                    TRIGGER_PULL (negative: the blade back) for a full double-action pull.
##   "latch"          the cylinder release thumbpiece on the frame's left, behind the window
##                    4.9 mm below the axis (photo px 812, 256): origin on the frame face.
##                    Slides along -Z (forward) by LATCH_TRAVEL (3 mm) to free the crane.
##   "crane"          the crane (yoke), with the lower-left part of the frame's front it
##                    forms: origin on its hinge axis (left of and below the cylinder, ahead
##                    of it). Swings the cylinder out to the left: rotation.z = CRANE_OPEN.
##   "spin"           the cylinder (a child of the crane): origin at its centre on its axis;
##                    turns about Z, 60 deg a shot.
##   "ejector"        the extractor star and rod (a child of the cylinder, same origin): slides
##                    back along +Z by "stroke" (about 19 mm) to lift the empties.
##   "rounds"         the six cartridges in the chambers (children of the ejector), their
##                    rims "seat" behind the cylinder's centre.
##   "loader"         a twist-knob speedloader (HKS pattern) with six fresh rounds, hidden until
##                    the reload brings it up: origin on its axis at the rims' plane, rounds
##                    along -Z.
##   "knob"           its knob (a child of the loader, same origin): turns about Z, clockwise
##                    from behind (negative), a quarter turn to let the rounds go.
##
## The contract: photo px -> model through _ref(0.000177, 750, 219) (unchanged; the old
## builder's frame); the cylinder's centre moved 1.4 mm forward (px 613, was 621), the
## hammer's pivot to its real place (px 826, 228; was 820, 200), the muzzle at px 193 (was
## 190), the latch to its real place (px 812, 256; was 787, 204). The hands, the trigger
## face, the grip and stock mounts are where they were.
const WM = preload("res://scripts/weapon_models.gd")

const K := 0.000177                 # m per photo px
const CL := (728.0 - 498.0) * K     # the cylinder's length (40.7 mm)
const CHR := 0.012                  # the chambers' circle radius
const HAMMER_COCK := 0.62           # rad about X: cocked (the spur back and down)
const TRIGGER_PULL := -0.32         # rad about X: the blade fully back
const LATCH_TRAVEL := 0.003         # m along -Z: the thumbpiece pushed forward
const CRANE_OPEN := 1.5             # rad about Z: the crane swung fully out (left)
const STROKE := 0.019               # m along +Z: the ejector rod's stroke (about 3/4", an estimate)
# the hands (gun space; palm dicts as WeaponModels._palm_xf: knuckle = the middle knuckle, n the way
# the palm's skin faces, along wrist -> knuckles, fore elbow -> wrist)
const RH_PALM := {"knuckle": Vector3(0.04327, -0.05529, 0.00735), "n": Vector3(-0.9617, -0.2683, 0.0567),
	"along": Vector3(-0.0316, -0.097, -0.9948), "fore": Vector3(-0.2712, 0.0184, -0.9842)}
# (in the crane's own space, opened: the cylinder's centre is at (0.0105, 0.0127, 0.0209) there)
const CYL_PALM := {"knuckle": Vector3(-0.0366, -0.0016, 0.0129), "n": Vector3(0.9181, 0.3963, 0.0),
	"along": Vector3(0.3963, -0.9181, 0.0), "fore": Vector3(0.3857, -0.8936, -0.2297)}
const CYL_THUMB := Vector3(0.011, 0.0338, 0.0089)
# (in the loader's space: its axis along Z, the knob behind at +Z)
const LOADER_PALM := {"knuckle": Vector3(0.0, 0.026, 0.04), "n": Vector3(0.0, 0.0, -1.0),
	"along": Vector3(0.0, 1.0, 0.0), "fore": Vector3(0.0, 0.95, -0.3)}
const LOADER_THUMB := Vector3(-0.018, -0.004, 0.002)
const KICK := 0.3                   # rad: the hammer's swing back on a shot's kick (its spur stays
                                    # clear of the shooting thumb on the frame's left and of the web)


## The shot's kick: the rig slides the "bolt" (an empty at the hammer's pivot) back; this turns
## the hammer and the trigger by it instead.
class _Kick extends Node3D:
	var bolt: Node3D
	var bolt_z := 0.0
	var hammer: Node3D
	var trig: Node3D
	var root: Node3D

	func _process(_dt: float) -> void:
		if not is_instance_valid(bolt) or not is_instance_valid(root) or root.get_meta("hammer_free", false):
			return
		var k := smoothstep(0.0, 0.03, clampf(bolt.position.z - bolt_z, 0.0, 0.07))
		hammer.rotation.x = KICK * k
		trig.rotation.x = TRIGGER_PULL * 0.6 * k


static func _p(px: float, py: float, x: float = 0.0) -> Vector3:
	var q := WM._akp(px, py)
	return Vector3(x, q.y, q.x)


## A .38 Special round along local -Z with the back of its rim at z = 0 (SAAMI): the rim (11.2 mm
## across, 1.47 thick), the case (9.6 mm, 29.3 long with the rim), the primer (4.4 mm, nickel,
## a hair proud of the head), and a 158 gr lead semi-wadcutter: its shoulder band (9.07 mm)
## just out of the case mouth, then the truncated cone to a flat meplat, 39.4 mm overall.
static func _round(parent: Node3D, pos: Vector3, brass: Material, lead: Material, nickel: Material) -> Node3D:
	var n := WM.node(parent, pos)
	WM.tube(n, 0.0056, 0.00147, Vector3(0, 0, -0.000735), brass)                 # rim
	WM.tube(n, 0.0048, 0.02783, Vector3(0, 0, -0.00147 - 0.013915), brass)       # case
	WM.tube(n, 0.0022, 0.0002, Vector3(0, 0, 0.0), nickel)                       # primer
	WM.tube(n, 0.00453, 0.0016, Vector3(0, 0, -0.0301), lead)                    # the bullet's shoulder band
	WM.tube(n, 0.00395, 0.0085, Vector3(0, 0, -0.03515), lead, 0.00275)          # its nose, to the meplat at 39.4 mm
	return n


static func _finish(parts: Dictionary, name: String, tint: Color, shine: float, rough: float, sheen: float) -> void:
	var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("sheen", sheen)
	parts[name] = [parts[name][0], m]


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	WM._ref(K, 750.0, 219.0)          # photo px -> model, as in the Blender script: z = 0 behind the cylinder
	var parts: Dictionary = WM._glb("res://assets/models/snub357.glb", Color(0.82, 0.82, 0.84), 0.6, 0.35, 0.25).duplicate()
	_finish(parts, "r357_grip", Color(0.85, 0.83, 0.82), 0.22, 0.6, 0.05)       # oiled wood
	_finish(parts, "r357_loader", Color(0.9, 0.9, 0.92), 0.15, 0.8, 0.03)        # black polymer
	if parts.has("r357_knob"):
		_finish(parts, "r357_knob", Color(0.9, 0.9, 0.92), 0.15, 0.8, 0.03)
	_finish(parts, "r357_cyl", Color(0.84, 0.84, 0.86), 0.45, 0.4, 0.25)        # the same matte (bead-blasted) stainless
	var brass := WM._brass()
	var lead := WM._lead()
	var nickel := Art.mat("blued", Color(0.95, 0.95, 0.92), 2, 1.2)              # the primers' nickel cups
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "r357_body")
	WM._baked(root, parts, "r357_grip")
	# the crane on its hinge (swings out about Z), the cylinder on it (spins about Z), the
	# ejector in the cylinder (slides back along +Z), the rounds on the ejector
	var pivot := _p(495, 300, -0.0105)
	var crane := WM.node(root, pivot)
	WM._baked(crane, parts, "r357_crane")
	var cyl := WM.node(crane, _p(613, 228) - pivot)
	WM._baked(cyl, parts, "r357_cyl")
	var ej := WM.node(cyl, Vector3.ZERO)
	WM._baked(ej, parts, "r357_ejector")
	var seat := CL * 0.5 + 0.00147                 # the rims' backs: the rims (1.47) bear on the cylinder's rear face
	var rounds: Array = []
	for k in 6:
		var a := PI * 0.5 + k * TAU / 6.0
		rounds.append(_round(ej, Vector3(cos(a) * CHR, sin(a) * CHR, seat), brass, lead, nickel))
	# the hammer on its pivot pin (cocks about X), its mesh under the kick node; the rig's "bolt"
	# an empty there
	var hammer := WM.node(root, _p(826, 228))
	var hk := WM.node(hammer, Vector3.ZERO)
	WM._baked(hk, parts, "r357_hammer")
	var b := WM.node(root, _p(826, 228))
	# the trigger on its pin: turns about X (its blade under the kick node)
	var trig := WM.node(root, _p(690, 372))
	var tk := WM.node(trig, Vector3.ZERO)
	WM._baked(tk, parts, "r357_trigger")
	var kick := _Kick.new()
	kick.name = "r357_kick"
	kick.bolt = b
	kick.bolt_z = b.position.z
	kick.hammer = hk
	kick.trig = tk
	kick.root = root
	root.add_child(kick)
	# the cylinder release on the frame's left, behind the window a little below the axis: slides
	# along -Z (forward) by LATCH_TRAVEL
	var latch := WM.node(root, _p(812, 256, -0.013))
	WM._baked(latch, parts, "r357_latch")
	# the speedloader, hidden until the left hand brings it up
	var loader := WM.node(root, Vector3.ZERO)
	WM._baked(loader, parts, "r357_loader")
	var knob := WM.node(loader, Vector3.ZERO)        # its knob: turns about Z to let the rounds go
	if parts.has("r357_knob"):
		WM._baked(knob, parts, "r357_knob")
	for k in 6:
		var a := PI * 0.5 + k * TAU / 6.0
		_round(loader, Vector3(cos(a) * CHR, sin(a) * CHR, 0.0), brass, lead, nickel)
	loader.visible = false
	# hands: high on the grip under the hammer, raked with it (its axis slopes back about 18 deg)
	var grip_c := _p(940, 440)
	var rake := atan2(140.0, 430.0)
	root.set_meta("trigger", Vector3(0.0, -0.04, -0.014))          # the trigger blade's face (the index finger's pad)
	# the shooting hand rolled a little over the top of the grip (its thumb lies on the frame's left
	# behind the cylinder, clear of the hammer's arc, the web under the spur; handclip study_0)
	root.set_meta("rh_palm", RH_PALM)
	var lh: Node3D = WM.hands(with_arms, root, grip_c, grip_c + Vector3(-0.02, 0.0, -0.02), true, rake, "revolver")
	if with_arms:
		# the reload's second holds, solved on the gun as the reload has it (baked with the holds):
		# "cyl" the support hand holding the gun by the swung-out cylinder (palm under it, the
		# fingers up its inner side into the frame window, the thumb over its outer side); "loader"
		# the shooting hand on the speedloader by its body (the knob in the palm)
		crane.rotation.z = CRANE_OPEN
		loader.position = Vector3(0.25, 0.0, 0.0)
		loader.visible = true
		WM._extra_holds(root, {}, [
			{"name": "cyl", "side": "l", "node": crane, "pose": "underhand", "palm": CYL_PALM, "thumb": CYL_THUMB},
			{"name": "loader", "side": "r", "node": loader, "pose": "grip", "palm": LOADER_PALM, "thumb": LOADER_THUMB,
				"aims": [[4, Vector3(0.009, 0.0175, 0.007), 0.8, 1.0, 0.6], [5, Vector3(0.016, 0.011, 0.007), 0.8, 1.0, 0.6]]}])
		crane.rotation.z = 0.0
		loader.position = Vector3.ZERO
		loader.visible = false
	return WM._result(root, b, WM.node(root, _p(193, 160)), WM.node(root, _p(710, 200)), null, fs,
		_p(300, 250), _p(1020, 700),
		{"spin": cyl, "crane": crane, "ejector": ej, "rounds": rounds, "loader": loader, "lh": lh, "scale": 1.0,
		"seat": seat, "stroke": STROKE, "hammer": hammer, "trigger": trig, "hammer_kick": hk, "trigger_kick": tk, "latch": latch, "knob": knob,
		"hammer_cock": HAMMER_COCK, "trigger_pull": TRIGGER_PULL, "latch_travel": LATCH_TRAVEL, "crane_open": CRANE_OPEN})
