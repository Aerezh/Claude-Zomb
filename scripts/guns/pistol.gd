## The P-17 pistol (DEFS "P-17 PISTOL", model "pistol"): the Laugo Arms Alien, a 9x19 mm
## long-slide competition pistol (Laugo Arms, Czech Republic) with the extended magazine
## base pad. Modelled in Blender by tools/blender/p17.py (-> assets/models/p17.glb), every
## part shaped in section and plan from the real gun (that script's header lists the
## references and every width): the slide as a U channel of two finned walls with
## chamfered tops and crisp machined fin facets, the fixed top rail with its front block,
## takedown pin and sights sitting in the slide's open top, and the frame as one solid: the
## dust cover (narrower than the slide) with its grooves and accessory rail, the barrel's
## crowned muzzle low in the nose, the squared trigger guard, the control area, the crowned
## and tapered beavertail and the raked 'D'-section grip (27 across the front strap, 28 across
## the raised dimpled panels, the back strap narrowing to 23.5), with an open, flared magazine
## well up through it round the double-stack magazine and its base pad; the recoil spring on
## its guide rod inside the slide's channel.
##
## References: the gun's left-side studio photo (tools/blender/ref/p17.webp), the Rainier
## Arms / Brownells spec sheets and video frames of the real gun (right side, top, muzzle end,
## field strip: listed in the Blender script).
## The real gun: a fixed barrel, gas-delayed blowback, a single-action internal hammer and
## a very low bore; the sights ride on the top rail, which never moves; only the slide
## cycles. 210 mm long, 148 mm tall (151 with this base pad), 29 mm wide; barrel 124 mm;
## slide 26 mm wide, frame 25, grip 28 across the panels, 17 rounds.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   bolt / "slide"   the slide: origin at its breech face on the bore axis; slides back
##                    along +Z (the rig: up to 0.07 m; the real slide locks open 45 mm
##                    back, the rig holds it at 0.055 on an empty magazine).
##   "spring"         the recoil spring, origin at its rear end on the chamber block: scaled
##                    along its own Z (toward the muzzle) to the gap the slide's front bridge
##                    leaves (61.5 mm at rest, squashed as the slide runs back).
##   "mag"            the magazine: origin at the middle of its length on its axis, the node
##                    turned back by the grip's rake (rotation.x = -RAKE) so the reload
##                    slides it along its own -Y, out of the well; meta "size".
##   "trigger"        the trigger blade, origin at its pin: turns about X; TRIGGER_PULL
##                    (negative) swings the blade back.
##   "slide_stop"     the slide stop lever on the frame's left, origin at its pin: turns
##                    about X; SLIDE_STOP_UP lifts its tooth into the slide's notch. It
##                    follows the slide by itself (_Stop): up while the slide stands locked
##                    back on the empty magazine's follower, down otherwise; a reload takes
##                    it over with the meta "manual" (scripts/reloads/pistol.gd).
##   "top_round"      the magazine's top cartridge (a child of the mag, in its feed lips):
##                    hidden while the slide stands locked open on the empty magazine (the
##                    follower shows), shown on a loaded one.
##   "mag_release"    the magazine release (left button, right paddle), origin at the left
##                    button on the frame face: slides along +X, RELEASE_PRESS pushes it in.
##
## The contract (weapon_models.gd, the rig): photo px -> model through _ref(0.000143,
## 1244, 443) (the real 210 mm; the old builder scaled the gun up 1.19x to 0.00017 m/px,
## so the whole gun is 16% smaller: muzzle z -0.132 (was -0.157), the sights 0.048 above
## the origin (was 0.057)). The right hand on the grip at px (1490, 680), raked with it
## (low enough that its fingers close round the front strap under the guard); the trigger
## face at px (1092, 484).
const WM = preload("res://scripts/weapon_models.gd")

const K := 0.000143                 # m per photo px (the real 210 mm over 1466 px)
const RAKE := 0.30454               # the magazine and grip axis from vertical (atan2(110, 350), 17.45 deg)
const TRIGGER_PULL := -0.12         # rad about X: the blade swung back (about 7 deg)
const SLIDE_STOP_UP := 0.06         # rad about X: the stop's tooth up in the slide's notch
const RELEASE_PRESS := 0.0025       # m along +X: the release button pushed in


## The recoil spring (61.5 mm long at rest, between the slide's front bridge and the chamber
## block): scaled along its own Z (toward the muzzle) to the gap the slide leaves.
class _Spring extends Node3D:
	const LENGTH := 0.0615            # (958 - 528 px) * K
	var bolt: Node3D
	var rest := 0.0

	func _process(_dt: float) -> void:
		if bolt != null:
			scale.z = clampf((LENGTH - (bolt.position.z - rest)) / LENGTH, 0.15, 1.0)


## The slide stop follows the slide: once the slide has stood locked back (at least LOCK
## for a moment: not a shot's quick cycle) the empty magazine's follower has pushed it up
## into the slide's notch, and the follower shows in the empty magazine; otherwise it
## lies down under its spring and the magazine shows its top round. A reload that works
## it by hand sets the meta "manual" (and then moves it itself).
class _Stop extends Node3D:
	const LOCK := 0.05                  # m: the slide this far back is at the stop
	const SETTLE := 0.06                # s: held there this long
	var bolt: Node3D
	var rest := 0.0
	var up := 0.0
	var round_node: Node3D
	var _held := 0.0

	func _process(dt: float) -> void:
		if bolt == null:
			return
		if get_meta("manual", false):
			# (a reload cut off with the slide still locked back hands it straight back, locked)
			_held = SETTLE if bolt.position.z - rest >= LOCK else 0.0
			return
		_held = _held + dt if bolt.position.z - rest >= LOCK else 0.0
		var locked := _held >= SETTLE
		rotation.x = up if locked else 0.0
		if round_node != null:
			round_node.visible = not locked


const RH_PALM := {"knuckle": Vector3(0.04051, -0.01887, 0.01107), "n": Vector3(-0.9803, -0.1973, 0.0056),
	"along": Vector3(0.0101, -0.0781, -0.9969), "fore": Vector3(-0.2198, 0.0506, -0.9958)}

static func _p(px: float, py: float, x: float = 0.0) -> Vector3:
	var q := WM._akp(px, py)
	return Vector3(x, q.y, q.x)


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	WM._ref(K, 1244.0, 443.0)                       # photo px -> model, as in the Blender script
	var parts := WM._glb("res://assets/models/p17.glb", Color(0.62, 0.62, 0.65))
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "p17_frame")
	WM._baked(root, parts, "p17_rail")              # the top rail and sights: fixed to the frame
	# the slide (the rig's bolt): slides back along +Z
	var b := WM.node(root, _p(1215, 300))
	WM._baked(b, parts, "p17_slide")
	# the recoil spring round the guide rod: its rear end on the chamber block, squashed
	# along Z as the slide runs back (its front end rides on the slide's front bridge)
	var spring := _Spring.new()
	root.add_child(spring)
	spring.position = _p(958, 205)
	spring.bolt = b
	spring.rest = b.position.z
	WM._baked(spring, parts, "p17_spring")
	# the magazine, turned back by the rake: the reload slides it along its own Y
	var mag := WM.node(root, _p(1475, 741.5))
	mag.rotation.x = -RAKE
	var mm := WM._baked(mag, parts, "p17_mag")
	var msize := Vector3(0.031, 0.126, 0.05)        # (half its length: the origin to the base pad's floor)
	mag.set_meta("size", msize)
	mm.set_meta("size", msize)
	# its top round in the feed lips (9x19: 9.9 mm case, 29.7 long; rim at the spine, the
	# bullet forward), down on the follower
	var rnd := WM.cartridge(mag, Vector3(0.0, 0.0597, 0.0152), 0.00495, 0.0297, WM._brass(),
		Art.mat("white", Color(0.72, 0.43, 0.27), 2))
	rnd.name = "top_round"
	# the trigger on its pin: turns about X
	var trig := WM.node(root, _p(1106, 368))
	WM._baked(trig, parts, "p17_trigger")
	# the slide stop on its pin (left side): turns about X
	var stop := _Stop.new()
	root.add_child(stop)
	stop.position = _p(1260, 338, -0.0125)
	stop.bolt = b
	stop.rest = b.position.z
	stop.up = SLIDE_STOP_UP
	stop.round_node = rnd
	WM._baked(stop, parts, "p17_stop")
	# the magazine release (left button): slides along +X
	var rel := WM.node(root, _p(1270, 487, -0.0125))
	WM._baked(rel, parts, "p17_release")
	# hands: on the grip itself, raked with it
	var rh := _p(1490, 680)
	root.set_meta("trigger", _p(1092, 484))         # the trigger blade's face (the index finger's pad)
	# the shooting hand's palm (gun space, WeaponModels._palm_xf: knuckle = the middle knuckle, n the
	# way the palm's skin faces, along wrist -> knuckles, fore elbow -> wrist): high on the
	# backstrap, the fingers round the front strap clear of the support fingers (handclip study_0)
	root.set_meta("rh_palm", RH_PALM)
	var lh: Node3D = WM.hands(with_arms, root, rh, Vector3(-0.02, rh.y + 0.005, rh.z - 0.025), true, RAKE)
	var mz := _p(321, 300)                          # the muzzle's crown, on the bore
	var ej := _p(1100, 190, 0.014)                  # the ejection port (right side)
	return WM._result(root, b, WM.node(root, mz), WM.node(root, ej), mag, fs,
		_p(585, 405), _p(1720, 760), {"lh": lh, "slide_lock": true,
		"bolt_hand": Vector3(-0.03, 0.015, 0.041),  # (an offset from the slide's origin: its rear serrations, from the left)
		"slide": b, "spring": spring, "trigger": trig, "slide_stop": stop, "mag_release": rel, "top_round": rnd,
		"trigger_pull": TRIGGER_PULL, "slide_stop_up": SLIDE_STOP_UP, "release_press": RELEASE_PRESS})
