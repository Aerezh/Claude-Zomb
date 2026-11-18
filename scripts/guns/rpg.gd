## The RPG-7 (DEFS "RPG-7", model "rpg"): the Soviet RPG-7V 40 mm recoilless launcher with a PGO-7
## 2.7x optical sight on its left bracket and a PG-7V HEAT grenade seated in the muzzle.
## Modelled in Blender by tools/blender/rpg7.py (-> assets/models/rpg7.glb): every part turned,
## lofted or shaped in section from the real launcher; see that script's header for the references
## (Wikimedia Commons Category:RPG-7 photos of a stripped RPG-7V and its PG-7V from the side, above
## and three-quarter, a US Army photo of a gunner's hold, video frames of the PGO-7 off the launcher
## and of the launcher shouldered, the published specs) and every dimension.
##
## Key real dimensions (mm): 950 long (muzzle to the blast cone's flange), 40 calibre; tube 44 OD
## stepping up to a 58 chamber section; heat shields 73 (front, necking to 51) and 51 (rear); blast
## cone 56 -> 89 with a 121 dished flange; trigger housing 20 wide, the trigger's face 121.5 behind
## the muzzle, 49 below the bore; trigger grip 30 x 42, raked 9.5 deg forward; rear grip 28 x 41,
## raked 5.5 deg, its top widened rearward into a boot and seated flush under the chamber, 140
## behind the trigger grip; iron sights folded (the PGO-7 is fitted); PGO-7 180 x ~165 x 62, the
## objective 136 and the eyepiece 94 above the bore, 66 to the left; PG-7V: 85 mm warhead, its nose
## 343 ahead of the muzzle, the 39 mm PG-7P booster inside the tube, 925 overall.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   "mag" / "grenade"  the PG-7V (warhead, fuze, nozzle crown, collar, booster, folded fins, the key
##                      stud that sits in the muzzle's top notch): its origin on the bore at the muzzle
##                      plane, where it seats; it loads by sliding back along +Z (the booster ~0.58 m
##                      into the tube). Hidden after a launch.
##   "nose_cap"         the fuze's brass safety cap, a child of the grenade, origin at its rear rim:
##                      pulled off forward along -Z (CAP_OFF, ~0.03 m) before firing.
##                      Built hidden (the seated round is armed); the reload shows it on the fresh round.
##   "hammer"           the external hammer on its pin under the firing-pin block: turns about X;
##                      +rotation.x pulls the spur down and cocks it (HAMMER_COCK rad); 0 = resting
##                      up on the firing pin (fired / uncocked). Built cocked (the loaded launcher);
##                      scripts/reloads/rpg.gd drops it while empty and cocks it again.
##   "lens_cover"       the PGO-7's rubber objective cap on its strap, the strap's root at the head's
##                      front bottom: turns about X there; 0 = closed over the lens, COVER_OPEN
##                      (-2.47 rad) = hanging open under the objective on its strap (its rest here,
##                      the sight in use).
##   bolt               an empty node at the blast cone's exit (the rig kicks it back along +Z); the
##                      launcher has no bolt. "backblast" is that same node (the rig's blast puffs).
##
## The contract (weapon_models.gd, the rig): the bore at y 0.03; the right hand (0, -0.07, -0.027)
## (was -0.02: 7 mm forward onto the real, slimmer trigger grip's axis) and the trigger meta at the
## real blade's face (0, -0.019, -0.0515) (the old builder: (0, -0.02, -0.05)). The real launcher's proportions moved the rest (all unchanged from the last build except
## the left hand, 1 cm): the muzzle z -0.173 (was -0.6), the blast cone's flange z +0.777 (was
## +0.48), the grenade's nose z -0.516; the left hand on the REAR grip (the real RPG-7V has no grip
## ahead of the trigger; a right-handed gunner holds the rear grip with the left hand, a closed fist,
## the forearm rising from an elbow held low in front of the chest): (0, -0.05, 0.114) (was
## (0, -0.055, -0.22) in the old builder, (0, -0.0535, 0.122) in the last); "mag" (the grenade) at
## (0, 0.03, -0.173); the muzzle node (0, 0.03, -0.173); the eject and backblast/bolt nodes at the
## cone's exit (0, 0.03, 0.777); grip mount (0, 0.008, -0.13), stock mount (0, 0.0, 0.5).
## The hands: weapon_models.gd hands() sets the metas (rh_pos, lh_pos, rake) and, with arms, this
## file builds them itself (_arms, a copy of arms()'s rifle hold for the right hand) because the shared
## front-grip hold aims the left forearm forward (as for a grip ahead of the trigger), which leaves the
## fingers open on a grip behind it: the left hand is placed by its palm instead (flat on the rear
## grip's left side, the knuckles at its front edge, thumb up) and its fingers close round the front.
## The viewmodel: weapon_rig.gd's DEFS for the RPG-7 wants "pos": Vector3(0.20, -0.20, -0.42)
## (tried in game: the warhead, the PGO-7 from behind, the tube and the hands in view; the old
## (0.15, -0.12, -0.2) puts the PGO-7's eyecup at the camera and fills the view with it).
const WM = preload("res://scripts/weapon_models.gd")

const HAMMER_COCK := 0.55       # rad about X: the spur pulled down, the hammer cocked
const COVER_OPEN := -2.47       # rad about X: the objective cap hanging open on its strap
const CAP_OFF := 0.03           # m along -Z: the fuze's safety cap pulled off
const RH := Vector3(0.0, -0.07, -0.027)         # the right hand round the trigger grip
# the left fist round the rear grip; its forearm (elbow -> wrist) rises from a low elbow, in from the left
const LH_FORE := Vector3(0.2, 0.7, -0.6)
const LH_RAKE := -0.1          # the rear grip leans 5.5 deg forward
const LH_KNUCKLE := Vector3(-0.023, 0.0, -0.024)  # the left middle knuckle at the rear grip's front-left edge
const LH_ALONG := Vector3(0.0, -0.1, -1.0)         # the open fingers, forward

static var _mats: Dictionary = {}


## Real mm (X right, Y up from the bore, Z back from the muzzle) -> the gun's frame, as in the
## Blender script (bore at y 0.03, muzzle at z -0.173).
static func _g(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * 0.001, 0.03 + y * 0.001, -0.173 + z * 0.001)


## A part's finish: its own material copied with a different response.
static func _finish(parts: Dictionary, name: String, kind: String) -> ShaderMaterial:
	var key := name + ":" + kind
	if not _mats.has(key):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		match kind:
			"wood":              # lacquered birch: a soft gloss, no metal glint
				m.set_shader_parameter("shine", 0.22)
				m.set_shader_parameter("rough", 0.6)
				m.set_shader_parameter("sheen", 0.05)
				m.set_shader_parameter("tint", Color(1.15, 1.1, 1.1))
			"optic":             # the PGO-7's black enamel and rubber
				m.set_shader_parameter("shine", 0.18)
				m.set_shader_parameter("rough", 0.75)
				m.set_shader_parameter("sheen", 0.04)
			"paint":             # the grenade: painted steel, aluminium bands
				m.set_shader_parameter("shine", 0.3)
				m.set_shader_parameter("rough", 0.55)
				m.set_shader_parameter("sheen", 0.08)
				m.set_shader_parameter("tint", Color(1.05, 1.05, 1.05))
		_mats[key] = m
	return _mats[key]


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	var parts := WM._glb("res://assets/models/rpg7.glb", Color(0.85, 0.85, 0.87), 0.4, 0.5, 0.12)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "rpg7_body")          # tube, chamber, blast cone, sights, trigger housing, bracket, bands
	var wd := WM._baked(root, parts, "rpg7_wood")  # the heat shields and both grips' scales
	wd.material_override = _finish(parts, "rpg7_wood", "wood")
	var sg := WM._baked(root, parts, "rpg7_sight")  # the PGO-7
	sg.material_override = _finish(parts, "rpg7_sight", "optic")
	# the hammer on its pin: turns about X, + pulls the spur down (cocks it)
	var ham := WM.node(root, _g(0.0, -38.0, 194.0))
	WM._baked(ham, parts, "rpg7_hammer")
	ham.rotation.x = HAMMER_COCK      # loaded and ready: cocked (scripts/reloads/rpg.gd lowers it while empty)
	# the PGO-7's objective cap on its strap, the strap's root at the head's front bottom: turns
	# about X there, - swings it off the lens to hang open (its rest here)
	var cov := WM.node(root, _g(-66.0, 80.0, 188.0))
	var cm := WM._baked(cov, parts, "rpg7_cover")
	cm.material_override = _finish(parts, "rpg7_cover", "optic")
	cov.rotation.x = COVER_OPEN
	# the PG-7V grenade (the "magazine": hidden after a launch, slid into the muzzle on reload),
	# its origin where it seats: on the bore at the muzzle plane
	var war := WM.node(root, _g(0.0, 0.0, 0.0))
	var gm := WM._baked(war, parts, "rpg7_grenade")
	gm.material_override = _finish(parts, "rpg7_grenade", "paint")
	war.set_meta("size", Vector3(0.085, 0.085, 0.925))
	# the fuze's safety cap, at its rear rim: pulls off forward along -Z
	var cap := WM.node(war, Vector3(0.0, 0.0, (24.0 - 343.0) * 0.001))
	WM._baked(cap, parts, "rpg7_cap")
	cap.visible = false               # the seated round is armed: its cap is off (the reload shows it on the fresh one)
	# no bolt: an empty node at the blast cone's exit (the rig's kick moves nothing visible)
	var b := WM.node(root, _g(0.0, 0.0, 950.0))
	root.set_meta("trigger", _g(0.0, -49.0, 121.5))          # the trigger blade's face (the index finger's pad)
	# the right hand round the trigger grip (raked 9.5 deg forward); the left round the rear grip
	var left := _g(0.0, -80.0, 287.0)
	root.set_meta("front_grip", 0.0)
	var lh: Node3D = WM.hands(false, root, RH, left, false, -0.16)      # (the metas the rig and avatars read)
	if with_arms:
		lh = _arms(root, RH, left, -0.16)
	return WM._result(root, b, WM.node(root, _g(0.0, 0.0, 0.0)), WM.node(root, _g(0.0, 0.0, 950.0)), war, fs,
		Vector3(0, 0.008, -0.13), Vector3(0, 0.0, 0.5), {"backblast": b, "lh": lh, "grenade": war, "nose_cap": cap,
		"hammer": ham, "lens_cover": cov, "hammer_cock": HAMMER_COCK, "cover_open": COVER_OPEN, "cap_off": CAP_OFF})


## The player's forearms and hands, as weapon_models.gd arms() builds a rifle hold (the right fist
## round the trigger grip, the index pad on the trigger), but with the left fist closed round the
## REAR grip, its forearm rising from a low elbow in from the left (LH_FORE), the hold arms()
## has no case for. The fingers close on the gun's own surface as everywhere else.
static func _arms(root: Node3D, right: Vector3, left: Vector3, rake: float) -> Node3D:
	var grip_up := Vector3(0, cos(rake), -sin(rake))
	var grid := {"lazy": [root, [right, left, right + Vector3(-0.024, -0.01, -0.02)], 0.13]}
	var rh := WM.node(root, right)
	root.set_meta("rh_node", rh)
	var trig: Vector3 = root.get_meta("trigger")
	var rt: Transform3D = WM._real_hand(rh, "r", Vector3.ZERO, grip_up, Vector3(-0.25, 0.12, -1.0), "rifle",
		[[2, trig - right, 0.75, 1.0, 0.5]], grid, {}, trig.y + 0.007)
	rh.set_meta("elbow", rt.origin)
	var lh := WM.node(root, left)
	# the palm flat on the grip's left side, the middle knuckle at its front-left edge, the open
	# fingers running forward round its front (they then close on the wood), the thumb up
	var palm := {"knuckle": LH_KNUCKLE, "n": Vector3(1.0, 0.0, 0.0), "along": LH_ALONG, "fore": LH_FORE}
	var lt: Transform3D = WM._real_hand(lh, "l", Vector3.ZERO, -Vector3(0, cos(LH_RAKE), -sin(LH_RAKE)), palm["fore"], "grip", [], grid, palm)
	# wristwatch with a faint green face, on the left wrist (as arms() does)
	var wdat: Dictionary = WM._hand_data("l")
	var wp: Vector3 = lt * ((wdat["wrist"] as Vector3) * 0.94)
	var wdir: Vector3 = (lt.basis * (wdat["wrist"] as Vector3)).normalized()
	var watch := WM.seg(lh, wp - wdir * 0.012, wp + wdir * 0.012, 0.031, 0.031, Art.mat("blued", Color.WHITE, 2, 1.2), 12)
	watch.name = "watch"
	lh.set_meta("elbow", lt.origin)
	return lh
