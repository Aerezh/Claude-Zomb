## THE FINEST (DEFS "THE FINEST", model "finest"): a Magnum Research BFR (Big Frame Revolver,
## "Biggest Finest Revolver"), the long-cylinder stainless single action with a 7.5" bull
## barrel, five shots (the game calls it a .600 Nitro). Modelled in Blender by
## tools/blender/bfr.py (-> assets/models/bfr.glb), every part shaped in section and plan
## from the real gun (that script's header lists the references and every width): the
## flat-sided 38 mm frame with its flat, crisp-shouldered top strap (33 mm flat), square
## window and front wall (its front edges rolled at 3.5 mm), the round 44.8 mm recoil shield
## with the LOADING GATE let into its right side, the unfluted 44.5 x 74 mm cylinder with
## five chambers, stop notches and rim counterbores, the 21.5 mm bull barrel with its
## recessed crown, roll mark and black ramp front sight, the ejector housing low on the
## barrel's right with the rod's crescent knob, the ringed base pin head standing 17 mm
## proud under the barrel with its set screw (no crossbolt latch, as on the real gun), the
## black adjustable rear sight, the wide checkered hammer spur, the oval guard band, the
## stainless front strap and the one-piece black rubber grip (egg-shaped in section, 29 mm
## at the top, 36 at the palm swell, 34 at the butt; stippled side panels inside a smooth
## border, a flush round medallion).
##
## The real gun: the cylinder is FIXED in the frame on its base pin (no crane): to load,
## the gate on the right of the recoil shield swings open, the cylinder turns freely, and
## each chamber is lined up with the gate in turn; the ejector rod, sliding back in its
## housing under the barrel, punches each case out through the gate. Transfer-bar lockwork
## (the firing pin is in the frame). 15.1" (384 mm) long, 6" tall, 1.75" wide, about 4.5 lb.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   "cylinder"   the cylinder: origin on its axis at its middle; turns about Z. It turns
##                CLOCKWISE seen from behind (as on the real gun) by following the rig's
##                "spin" node backwards: rotation.z = -spin.rotation.z + root meta
##                "cyl_turn" (rad, default 0; a reload sets it to bring a chamber to the gate,
##                which is at 3 o'clock: chamber k sits at PI/2 + k * TAU/5 in the cylinder,
##                so cyl_turn = spin.rotation.z - (PI/2 + k * TAU/5) lines it up).
##   "spin"       an empty node at the cylinder's axis: the rig turns it 72 deg a shot
##                (counter-clockwise); the old shared reload reads its transform.
##   "gate"       the loading gate: origin at its hinge (the bottom front of the gate);
##                turns about Z: rotation.z = GATE_OPEN (-1.75: out to the right, a little down).
##   "ejector"    the ejector rod with its crescent knob: a node at ZERO under "ejector_base"
##                (at the knob's centre on the housing axis): slides back along +Z, up to
##                EJECT_STROKE (0.07 m: the rod's tip then pushes a case out through the gate).
##                (_reset_reload_parts puts it back at ZERO.)
##   "hammer"     the hammer: origin at its pivot pin; turns about X, HAMMER_COCK (+0.85)
##                = cocked back. Its mesh hangs under an inner "hammer_kick" node that this
##                file's driver turns as the shot's recoil "bolt" kicks (see below).
##   "trigger"    the trigger: origin at its pin; turns about X, TRIGGER_PULL (negative:
##                back). Also with an inner kick node.
##   "rounds"     the five cartridges in the chambers (children of the cylinder), their rims'
##                backs flush with its back face ("seat" behind its centre).
##   bolt         an empty node at the hammer's pivot: the rig slides it back along +Z on each
##                shot (up to 0.07 m); the driver turns the hammer (and trigger) by it
##                instead (swung back KICK_COCK = 0.6 rad as it kicks, falling as it returns), so nothing slides
##                through the frame. Root meta "hammer_free" = true stops the driver.
##   "crane"      no crane on this gun: an empty node at the cylinder (the old shared
##                revolver reload swings it; nothing moves).
##   "loader"     a speedloader for the old shared reload (hidden; the real gun has none:
##                kept until this gun's own reload replaces it).
##
## The contract: the old frame (model z = 0 just behind the cylinder, the bore 0.026 up).
## The trigger face, the grip and stock mounts are unchanged; the hands sit 5 mm further
## down the grip than the old builder's (so the cocked hammer's spur clears the web); the muzzle is at
## z -0.2718 (was -0.286: the real 7.5" barrel on the long frame), the cylinder 4.6 mm
## narrower and 16 mm longer, its axis 2.7 mm higher.
extends Node3D

const WM = preload("res://scripts/weapon_models.gd")
const SELF := "res://scripts/guns/finest.gd"

const K := 0.00059                   # m per photo px (the old frame)
const CYL := Vector3(0.0, 0.0125, -0.044)      # the cylinder's centre on its axis
const CHR := 0.0135                  # the chambers' circle radius
# the shoulder stock's mount (the gunsmith's upgrade) a little up and forward on the butt: its pad then sits
# clear of the shooting forearm as the gun is rolled gate-up for the reload (handclip round 3)
const STOCK_SHIFT := Vector3(-0.006, 0.014, -0.012)
const SEAT := 0.037                  # the rims' backs, behind the cylinder's centre (its back face)
const GATE_PIVOT := Vector3(0.0186, 0.0015, -0.006)
const GATE_OPEN := -1.75             # rad about Z: the gate swung out
const EJECTOR_AT := Vector3(0.0135, 0.0125, -0.2025)
const EJECT_STROKE := 0.07           # m along +Z
const HAMMER_PIVOT := Vector3(0.0, -0.0133, 0.010)
const HAMMER_COCK := 0.85            # rad about X: cocked (spur back and down)
const RH_PALM := {"knuckle": Vector3(0.04837, -0.05085, 0.03859), "n": Vector3(-0.9458, -0.3242, -0.0198),
	"along": Vector3(0.0751, -0.1588, -0.9844), "fore": Vector3(-0.1859, -0.0133, -1.0039)}
const KICK_COCK := 0.6               # rad: how far the driver swings it on a shot's kick (the full
                                     # cock is left to a reload that sets "hammer_free", so the
                                     # flashing spur stays clear of the shooting hand's web)
const TRIGGER_PIVOT := Vector3(0.0, -0.0227, -0.0106)
const TRIGGER_PULL := -0.1           # rad about X: the blade back (single action: a short pull)
const MUZZLE := Vector3(0.0, 0.026, -0.2718)

# the driver's parts (one per built gun)
var bolt: Node3D
var bolt_z := 0.0
var hammer_kick: Node3D
var trigger_kick: Node3D
var spin: Node3D
var cylinder: Node3D
var root: Node3D


func _process(_dt: float) -> void:
	if not is_instance_valid(root) or not is_instance_valid(bolt):
		return
	cylinder.rotation.z = -spin.rotation.z + float(root.get_meta("cyl_turn", 0.0))
	if root.get_meta("hammer_free", false):
		return
	var k := smoothstep(0.0, 0.03, clampf(bolt.position.z - bolt_z, 0.0, 0.07))
	hammer_kick.rotation.x = KICK_COCK * k
	trigger_kick.rotation.x = TRIGGER_PULL * 0.6 * k


static func _p(px: float, py: float, x: float = 0.0) -> Vector3:
	var q := WM._akp(px, py)
	return Vector3(x, q.y, q.x)


static func _finish(parts: Dictionary, name: String, tint: Color, shine: float, rough: float, sheen: float) -> void:
	var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("sheen", sheen)
	parts[name] = [parts[name][0], m]


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	WM._ref(K, 500.0, 161.6)             # photo px -> model, as in the Blender script
	var parts: Dictionary = WM._glb("res://assets/models/bfr.glb", Color(0.86, 0.86, 0.88), 0.62, 0.32, 0.28).duplicate()
	_finish(parts, "bfr_grip", Color(0.9, 0.9, 0.92), 0.12, 0.85, 0.03)        # black rubber
	_finish(parts, "bfr_round", Color(0.95, 0.92, 0.88), 0.7, 0.3, 0.3)         # brass
	_finish(parts, "bfr_cyl", Color(0.9, 0.9, 0.92), 0.68, 0.28, 0.3)          # the cylinder, a finer polish
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "bfr_body")
	WM._baked(root, parts, "bfr_grip")
	# the cylinder, fixed in the frame: turns about its axis (Z)
	var spin := WM.node(root, CYL)
	var cyl := WM.node(root, CYL)
	WM._baked(cyl, parts, "bfr_cyl")
	var rounds: Array = []
	for k in 5:
		var a := PI * 0.5 + k * TAU / 5.0
		var rd := WM.node(cyl, Vector3(cos(a) * CHR, sin(a) * CHR, SEAT))
		WM._baked(rd, parts, "bfr_round")
		rounds.append(rd)
	var crane := WM.node(root, CYL)          # (no crane: an empty for the old shared reload)
	# the loading gate on its hinge: turns about Z
	var gate := WM.node(root, GATE_PIVOT)
	WM._baked(gate, parts, "bfr_gate")
	# the ejector rod in its housing: slides back along +Z
	var ej_base := WM.node(root, EJECTOR_AT)
	var ej := WM.node(ej_base, Vector3.ZERO)
	WM._baked(ej, parts, "bfr_ejector")
	# the hammer on its pin: turns about X (the driver's kick inside it)
	var hammer := WM.node(root, HAMMER_PIVOT)
	var hk := WM.node(hammer, Vector3.ZERO)
	WM._baked(hk, parts, "bfr_hammer")
	var b := WM.node(root, HAMMER_PIVOT)        # the rig's "bolt": an empty
	# the trigger on its pin: turns about X
	var trig := WM.node(root, TRIGGER_PIVOT)
	var tk := WM.node(trig, Vector3.ZERO)
	WM._baked(tk, parts, "bfr_trigger")
	# a speedloader for the old shared reload, hidden (the real gun loads one round at a time)
	var black := Art.mat("polymer", Color(0.35, 0.35, 0.37), 2, 1.2)
	var loader := WM.node(root, Vector3.ZERO)
	WM.tube(loader, CHR + 0.009, 0.006, Vector3(0, 0, 0.004), black)
	WM.tube(loader, 0.008, 0.02, Vector3(0, 0, 0.016), black)
	for k in 5:
		var a := PI * 0.5 + k * TAU / 5.0
		var lr := WM.node(loader, Vector3(cos(a) * CHR, sin(a) * CHR, 0.0))
		WM._baked(lr, parts, "bfr_round")
	loader.visible = false
	# the driver: the hammer and trigger follow the bolt's kick, the cylinder turns clockwise
	var drv = (load(SELF) as GDScript).new()
	drv.name = "bfr_driver"
	drv.bolt = b
	drv.bolt_z = b.position.z
	drv.hammer_kick = hk
	drv.trigger_kick = tk
	drv.spin = spin
	drv.cylinder = cyl
	drv.root = root
	root.add_child(drv)
	# hands: two-handed, high under the hammer like a real single-action hold, raked with the
	# grip; the web of the hand 5 mm down the grip from the old spot (_p(568, 228)) so the
	# cocked hammer's spur clears it, as on the real gun
	var rake := atan2(65.0, 140.0)
	var grip_c := _p(568, 228) - Vector3(0.0, cos(rake), -sin(rake)) * 0.005
	root.set_meta("trigger", Vector3(0.0, -0.048, -0.013))          # the trigger blade's face (the index finger's pad)
	# the shooting hand's palm (gun space, as WeaponModels._palm_xf): the web under the hammer's
	# spur, the fingers round the front strap clear of the support fingers (handclip study_0)
	root.set_meta("rh_palm", RH_PALM)
	var lh: Node3D = WM.hands(with_arms, root, grip_c, grip_c + Vector3(-0.02, 0.0, -0.02), true, rake, "revolver")
	return WM._result(root, b, WM.node(root, MUZZLE), WM.node(root, Vector3(0.022, 0.0125, 0.0)), null, fs,
		_p(250.0, 140.0) + Vector3(0.0, 0.0, 0.048), _p(640.0, 300.0) + STOCK_SHIFT,     # (the grip upgrade's hand stop just ahead of the
		# frame, behind the ejector knob: the support hand works the knob in front of it on a reload)
		{"spin": spin, "crane": crane, "ejector": ej, "rounds": rounds, "loader": loader, "lh": lh, "scale": 1.0,
		"seat": SEAT, "stroke": EJECT_STROKE, "cylinder": cyl, "gate": gate, "ejector_base": ej_base,
		"hammer": hammer, "trigger": trig, "hammer_kick": hk, "trigger_kick": tk,
		"gate_open": GATE_OPEN, "hammer_cock": HAMMER_COCK, "trigger_pull": TRIGGER_PULL, "eject_stroke": EJECT_STROKE})
