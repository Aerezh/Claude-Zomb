## The PUMP-12 (DEFS "PUMP-12", model "shotgun"): a Remington 870-class 12-gauge pump gun:
## 20" vent-rib barrel with a brass front bead, a 6-shell magazine tube under it held by
## the barrel ring and its cap, the machined steel receiver (ejection port right, loading
## port underneath, a cross-bolt safety behind the trigger, the action release ahead of the
## guard), a grooved wooden pump on twin action bars, a 4-shell side saddle on the
## receiver's left, the walnut stock with its semi-pistol grip and a black recoil pad.
## Modelled in Blender by tools/blender/pump12.py (-> assets/models/pump12.glb): every
## part shaped in section and plan from the real gun; see that script's header for the
## references (Wikimedia Commons Category:Remington Model 870 side photos, video frames
## of the 870 stripped and handled, Remington's spec sheets) and the dimensions.
##
## Key real dimensions (mm): barrel 508 (20"), OD 26.6 at the chamber stepping to 21.0
## and 20.8 at the crowned muzzle; vent rib 7.9 wide; receiver 225 long, 66.5 tall, 35 wide
## (flat sides, a radiused top, its rear rolling down into the tang); magazine tube 23.8
## OD on Y -29.5; pump 210 long, 46 wide (40 at its top edges), 52-56 tall, 26 fine grooves
## on the lower two thirds of its sides and belly; a solid guard with a 50 x 23 teardrop
## opening under the rear trigger-plate pin, the trigger 10 mm ahead of its rear, the
## cross-bolt safety in the rear web (measured off the Commons Rem-870-Police photo);
## stock 35 wide at the receiver to 44.5 at the butt, 13 1/2" (345) length of pull, drops
## 1 1/2" at the comb and 2 1/2" at the heel; 2 3/4" shells (rim 22.3, hull 20.5, 63.5 long).
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   bolt / "pump"    the pump (forend) with the forend tube, the twin action bars, the
##                    slide and the bolt seen in the ejection port: they all slide back
##                    together along +Z (the rig: up to 0.07 m; the real stroke is ~95 mm).
##   "carrier"        the shell carrier (lifter) in the loading port, on its pivot tube at
##                    the front trigger-plate pin: turns about X; + lifts its front (to
##                    ~0.35 rad, raising a shell to the chamber).
##   "latch_l", "latch_r"  the shell latches inside the loading port's walls, pivoting at
##                    their rear: turn about Y; inward is -rotation.y on the left latch,
##                    +rotation.y on the right (~0.06 rad lets a shell out of the tube).
##   "release"        the action (slide) release lever on the guard's left face, its tab at
##                    the front top of the guard opening, on its pin at (-0.006, -0.036, 0.018):
##                    turns about X; the tab is behind the pin, so rotation.x = release_press
##                    (-0.25 rad) lifts it and unlocks the action.
##   "saddle"         the four side-saddle shells (an Array of nodes, each at its shell's
##                    head, the hull pointing down): lift one out along +Y.
##   "held"           a shell in the left hand while loading (hidden until used): its head
##                    toward +Z (the hand), the hull along -Z.
##
## The contract (weapon_models.gd, the rig): the bore at y 0.016, the muzzle at z -0.62, the
## butt at z 0.41 (unchanged); the pump node (bolt) at (0, -0.018, -0.28) (unchanged).
## Changed from the old box builder: the trigger meta to the real blade's face (0, -0.048,
## 0.065; was (0, -0.037, 0.055)); the right hand high on the real wrist, raked with the
## semi-pistol grip (0, -0.016, 0.110), rake 0.62 (was (0, -0.07, 0.1), the default rake);
## the left hand to (-0.004, -0.05, -0.32) (was (0, -0.05, -0.28)), support "underhand"
## (was the default "cradle"), under the middle of the real pump; "port" to
## the loading port (0, -0.046, -0.05) (was (0, -0.05, -0.03)); the ejection point to the
## middle of the real ejection port (0.02, 0.013, -0.065) (was (0.03, 0.02, -0.02)).
## "mag" stays null (a tube magazine: the shells go in one at a time).
const WM = preload("res://scripts/weapon_models.gd")

const CARRIER_LIFT := 0.35      # rad about X: the carrier's front raised to the chamber
const LATCH_IN := 0.06          # rad about Y: a shell latch pressed in
const RELEASE_PRESS := -0.25    # rad about X: the action release lever's tab pushed up (its tab is behind the pin, so negative lifts it)

static var _mats: Dictionary = {}


## Real mm (X right, Y up from the bore, Z back from the bolt face) -> the gun's frame,
## as in the Blender script (bore at y 0.016, bolt face at z -0.112).
static func _g(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * 0.001, 0.016 + y * 0.001, -0.112 + z * 0.001)


## The wooden parts' and the shell's finish: the steel's material copied with a softer response.
static func _finish(parts: Dictionary, name: String, kind: String) -> ShaderMaterial:
	var key := name + ":" + kind
	if not _mats.has(key):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		if kind == "wood":           # oiled walnut: a soft sheen, little metal glint
			m.set_shader_parameter("shine", 0.16)
			m.set_shader_parameter("rough", 0.7)
			m.set_shader_parameter("sheen", 0.04)
			m.set_shader_parameter("tint", Color(1.0, 0.97, 0.94))
		elif kind == "rubber":
			m.set_shader_parameter("shine", 0.08)
			m.set_shader_parameter("rough", 0.9)
			m.set_shader_parameter("sheen", 0.02)
		else:                        # the shell: a plastic hull and brass head
			m.set_shader_parameter("shine", 0.3)
			m.set_shader_parameter("rough", 0.5)
			m.set_shader_parameter("sheen", 0.08)
		_mats[key] = m
	return _mats[key]


static func _shell(parent: Node3D, parts: Dictionary, pos: Vector3) -> MeshInstance3D:
	var mi := WM._baked(parent, parts, "pump12_shell", pos)
	mi.material_override = _finish(parts, "pump12_shell", "shell")
	return mi


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	var parts := WM._glb("res://assets/models/pump12.glb", Color(1.0, 1.0, 1.0), 0.42, 0.5, 0.12)
	var root := WM.node(parent, Vector3.ZERO)
	# the shooting hand's palm (gun space, as weapon_models._grip_palm finds it, set 4 mm further out
	# and 6 mm lower: the ring finger then wraps the grip's front instead of catching the wrist's edge)
	root.set_meta("rh_palm", {"knuckle": Vector3(0.05228, -0.06645, 0.08887), "n": Vector3(-1, 0, 0),
		"along": Vector3(0.0, -0.24355, -0.96989), "fore": Vector3(-0.38, 0.12, -1.0)})
	WM._baked(root, parts, "pump12_receiver")          # receiver, trigger group, side-saddle plate
	WM._baked(root, parts, "pump12_barrel")            # barrel, vent rib + beads, magazine tube, ring, cap
	var stk := WM._baked(root, parts, "pump12_stock")
	stk.material_override = _finish(parts, "pump12_stock", "wood")
	# the pump: forend + forend tube + action bars + slide + bolt; slides back along +Z
	var b := WM.node(root, _g(0.0, -34.0, -168.0))
	var fe := WM._baked(b, parts, "pump12_forend")
	fe.material_override = _finish(parts, "pump12_forend", "wood")
	WM._baked(b, parts, "pump12_slide")
	# the shell carrier on its pivot tube (front trigger-plate pin): turns about X, + lifts its front
	var carrier := WM.node(root, _g(0.0, -36.0, 127.0))
	WM._baked(carrier, parts, "pump12_carrier")
	# the shell latches, pivoting at their rear: turn about Y (inward: -y left, +y right)
	var latch_l := WM.node(root, _g(-13.5, -47.0, 36.0))
	WM._baked(latch_l, parts, "pump12_latch_l")
	var latch_r := WM.node(root, _g(13.5, -47.0, 36.0))
	WM._baked(latch_r, parts, "pump12_latch_r")
	# the action release lever on its pin in the guard's left face, its tab at the front top of the
	# guard opening: turns about X; rotation.x = RELEASE_PRESS (negative) lifts the tab
	var rel := WM.node(root, _g(-6.0, -52.0, 130.0))
	WM._baked(rel, parts, "pump12_release")
	# the side saddle's four shells (left side), head up: each node at its shell's head face
	var saddle: Array = []
	for zs in [64.0, 88.0, 112.0, 136.0]:
		var sn := WM.node(root, _g(-31.6, 16.0, zs))
		sn.rotation.x = -PI * 0.5          # the hull (the mesh's -Z) pointing down
		_shell(sn, parts, Vector3.ZERO)
		saddle.append(sn)
	# a shell held in the left hand while loading, its head (base) toward the hand
	var held := WM.node(root, Vector3.ZERO)
	_shell(held, parts, Vector3(0, 0, 0.018))
	held.visible = false
	root.set_meta("trigger", _g(0.0, -64.0, 177.0))          # the trigger blade's face (the index finger's pad)
	# the right hand high on the wrist (its web up under the tang, the thumb over the top), raked
	# with the semi-pistol grip (front strap ~36 deg off vertical); the index finger curls down
	# through the guard onto the blade
	# the left hand under the middle of the pump, palm up: the knuckles along its bottom-right
	# edge, the fingers laid up its right side in the grooves, the thumb along its left side
	# lowered (building, a menu, a minigame): held low and nearly level, turned in across the body, not
	# rolled (the rig's shared POSE rolls a long gun right, which brings the right sleeve down on the stock)
	root.set_meta("lowered_r", Vector3(-0.25, 0.3, 0.0))
	root.set_meta("lowered_p", Vector3(0.02, -0.25, 0.08))
	# sprinting: carried across the body, not rolled (the right sleeve clear of the stock)
	root.set_meta("sprint_r", Vector3(-0.1, 0.5, 0.0))
	var lh: Node3D = WM.hands(with_arms, root, _g(0.0, -32.0, 222.0), Vector3(-0.004, -0.05, -0.32), false, 0.62, "underhand")
	return WM._result(root, b, WM.node(root, _g(0.0, 0.0, -508.0)), WM.node(root, _g(20.0, -3.0, 47.0)), null, fs,
		Vector3(0, -0.06, -0.24), Vector3(0, -0.06, 0.41), {"lh": lh, "held": held, "port": Vector3(0, -0.046, -0.05),
		"pump": b, "carrier": carrier, "latch_l": latch_l, "latch_r": latch_r, "release": rel, "saddle": saddle,
		"carrier_lift": CARRIER_LIFT, "latch_in": LATCH_IN, "release_press": RELEASE_PRESS})

