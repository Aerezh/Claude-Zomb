## The AK-12 (DEFS "AK-12", model "ak"): the Kalashnikov AK-12, 6P70, the 2018
## serial production rifle in 5.45x39. Modelled in Blender by tools/blender/ak12.py
## (-> assets/models/ak12.glb): every part shaped in section and plan from the real
## rifle (see that script's header for the references and dimensions): the AK-12
## brake with its windows and crown, the front sleeve and bayonet lug, the front
## sight / gas block with its short lug, the sling ring hanging behind it and the
## D-loop off the gas cylinder's front, the fluted gas tube, the two-piece railed
## handguard (36 mm upper, 44 mm lower; a full-length top rail, the bottom rail on
## its front ~100 mm and a smooth belly behind; sunk ribbed side panels, recessed
## vent slots), the stamped receiver (31.5 mm) under the hinged cover, whose rail
## ends under the aperture rear sight and whose top then falls away in a 45-degree
## chamfer to the latch block, the trigger guard, the oval-section pistol grip with
## its diagonal grooves, the side-folding telescoping stock on its 29 mm tube (a
## rounded skeleton frame, a rounded, crowned, ribbed butt pad), the 30-round
## polymer magazine. Finish: an even matte black phosphate, worn only on edges.
##
## Key real dimensions: 940 mm long (stock extended; 880-940 over its four
## positions, 690 folded), barrel 415 mm, receiver + cover 75 mm tall, receiver
## 31.5 mm wide, magazine 25 mm (27 over its ribs), grip 31 mm at the palm swell.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   bolt / "charge"  the charging handle, right side at the front of the ejection
##                    port, with the bolt carrier's face seen in the port: slides
##                    back along +Z (the rig: up to 0.07 m).
##   "mag"            the magazine, origin at its front locking lug: rocks about X
##                    there (front lug in first, then back onto the catch); meta size.
##   "selector"       safety/selector lever, right side, on its shaft: turns about X;
##                    0 safe (up, over the charging slot), SEL_AUTO auto, SEL_SEMI semi.
##   "mag_catch"      the magazine catch paddle in front of the guard, on its pin:
##                    turns about X; + swings the paddle forward (MAG_CATCH_PRESS
##                    releases the magazine).
## The 2018 AK-12 has no bolt hold-open on the receiver, so there is none here.
##
## The contract (weapon_models.gd, the rig): photo px -> model through _ref(0.00053,
## 1069, 501), the bore at y 0, the muzzle at z -0.560; the right hand on the grip
## at px (1228, 615), the support hand underhand halfway along the handguard (z
## -0.215); the trigger face at (0, -0.052, 0.03). Changes from the old builder:
## the charging handle moved to its real place (px 854, z -0.114, was px 1060,
## z -0.005: the AK's handle sits at the front of the port), the ejection point to
## the middle of the real port (px 940, was 1000), and the magazine's origin to its
## front lug (px 888, 549; was the middle of its top, px 950, 556).
const WM = preload("res://scripts/weapon_models.gd")

const SEL_AUTO := -0.30          # rad about X from safe: the first detent down ("AB")
const SEL_SEMI := -0.48          # the bottom detent ("OD")
const MAG_CATCH_PRESS := 0.3     # rad about X: the paddle pushed forward, the catch off the lug

static var _poly: Dictionary = {}


## The polymer parts' finish: the steel's material copied with a duller, softer response.
static func _polymer(parts: Dictionary, name: String) -> ShaderMaterial:
	if not _poly.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("shine", 0.14)
		m.set_shader_parameter("rough", 0.82)
		m.set_shader_parameter("sheen", 0.03)
		m.set_shader_parameter("tint", Color(0.66, 0.66, 0.68))
		_poly[name] = m
	return _poly[name]


static func _p(px: float, py: float, x: float = 0.0) -> Vector3:
	var q := WM._akp(px, py)
	return Vector3(x, q.y, q.x)


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	WM._ref(0.00053, 1069.0, 501.0)                 # photo px -> model, as in the Blender script: the bore at y 0
	var parts := WM._glb("res://assets/models/ak12.glb", Color(0.62, 0.62, 0.65), 0.38, 0.55, 0.1)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "ak_body")
	var furn := WM._baked(root, parts, "ak_furn")
	furn.material_override = _polymer(parts, "ak_furn")
	# the magazine: rocks about X at its front locking lug
	var mag := WM.node(root, _p(888, 549))
	var mm := WM._baked(mag, parts, "ak_mag")
	mm.material_override = _polymer(parts, "ak_mag")
	mag.set_meta("size", Vector3(0.027, 0.2, 0.085))
	mm.set_meta("size", Vector3(0.027, 0.2, 0.085))
	# the charging handle (the bolt node): slides back along +Z
	var b := WM.node(root, _p(854, 485, 0.026))
	WM._baked(b, parts, "ak_charge")
	# the selector on its shaft (right side): turns about X; set to auto
	var sel := WM.node(root, _p(1172, 515, 0.0169))
	WM._baked(sel, parts, "ak_sel")
	sel.rotation.x = SEL_AUTO
	# the magazine catch on its pin: turns about X
	var mc := WM.node(root, _p(1046, 572))
	WM._baked(mc, parts, "ak_catch")
	var rh := WM._akp(1228, 615)
	var lp := WM._akp(585, 481)
	root.set_meta("trigger", Vector3(0.0, -0.052, 0.03))          # the trigger blade's face (the index finger's pad)
	lp.x = -0.215                      # halfway along the handguard, held from underneath
	# the hands' holds solved for this gun (weapon_models arms(): see HOLD_SPECS): the shooting palm a
	# touch lower and further back on the grip, its thumb round the grip's back onto its left side
	root.set_meta("rh_palm", {"knuckle": Vector3(0.05014, -0.08233, 0.04947), "n": Vector3(-0.99357, 0.04331, 0.10460),
		"along": Vector3(-0.10856, -0.10243, -0.98880), "fore": Vector3(-0.25, 0.12, -1.0)})
	root.set_meta("rh_thumb", Vector3(-0.02418, -0.06434, 0.09860))
	# the support hand as HOLD_SPECS has it, its forearm turned 6 deg about the palm's normal (the
	# wrist 35 deg ulnar instead of 41: inside its 40 deg limit)
	root.set_meta("support_palm", {"knuckle": Vector3(0.0161, -0.0547, -0.2039), "n": Vector3(0.5589, 0.6935, 0.4546),
		"along": Vector3(0.7987, -0.3027, -0.52), "fore": Vector3(0.57982, 0.08146, -0.81120), "thumb": Vector3(-0.03, 0.006, -0.27)})
	# the reload's second hold (scripts/reloads/ak.gd), baked with the gun's: "mag" the fresh magazine
	# (the palm low on its left side, the fingers up round its front spine, the metacarpals 50 deg up
	# from the bore, the thumb on its rear face; mag space)
	root.set_meta("extra_holds", [
		{"name": "mag", "side": "l", "node": mag, "pose": "cradle",
			"palm": {"knuckle": Vector3(-0.045, -0.12, -0.035), "n": Vector3(1.0, 0.0, 0.0), "along": Vector3(0.0, 0.76604, -0.64279),
				"fore": Vector3(0.2577, 0.85258, -0.45476)}, "thumb": Vector3(-0.006, -0.09, 0.065)}])
	var lh: Node3D = WM.hands(with_arms, root, Vector3(0.0, rh.y, rh.x), Vector3(-0.012, lp.y, lp.x), false, 0.0, "underhand")
	var mz := WM._akp(12, 501)
	var ej := WM._akp(940, 482)
	var gmt := WM._akp(650, 560)
	var smt := WM._akp(1760, 560)
	return WM._result(root, b, WM.node(root, Vector3(0, mz.y, mz.x)), WM.node(root, Vector3(0.03, ej.y, ej.x)), mag, fs,
		Vector3(0, gmt.y, gmt.x), Vector3(0, smt.y, smt.x), {"lh": lh, "rock": true,
		"bolt_hand": Vector3(0.042, 0.012, 0.004),    # (an offset from the handle)
		"charge": b, "selector": sel, "mag_catch": mc,
		"sel_safe": 0.0, "sel_auto": SEL_AUTO, "sel_semi": SEL_SEMI, "catch_press": MAG_CATCH_PRESS})
