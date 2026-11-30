## The M16A1 (DEFS "M16A1", model "m16"): the Colt M16A1 (Model 603), 5.56x45,
## 20-inch barrel. Modelled in Blender by tools/blender/m16.py (-> assets/models/m16.glb):
## every part shaped in section and plan from the real rifle (see that script's
## header for the references and dimensions): the A1 birdcage flash hider (six open
## slots), the pencil barrel, the A-frame front sight base with its bayonet lug and
## swivel, the triangular handguards (rounded triangle, point down, opening into a
## circle at the slip ring) under their triangular cap, the slip ring, weld spring and
## toothed barrel nut, the A1 upper (bolt-carrier bulge, carry handle, A1 rear sight
## with the flip aperture and windage drum, teardrop forward assist, ejection port),
## the A1 lower with its magazine well, fixed trigger guard and pins, the A1 pistol
## grip (egg-shaped section, checkered sides), the A1 fixed stock (30 wide at the
## receiver to 44 at the butt) with its trap-door butt plate and swivel, and the
## USGI 30-round aluminium magazine (straight in the well, then a gentle arc; ribbed
## sides; a flat floorplate). The handguard has its row of oval vents along the top;
## the carry handle its long round-ended window and the slanted rear leg that holds
## the rear sight; the forward assist is a long round housing with the teardrop button.
##
## Key real dimensions: 986 mm long (39 in), barrel 508 mm (20 in), 15.9 mm (0.625 in)
## ahead of the front sight; upper 31 mm across the carrier bulge, lower 25, magazine
## well 29 wide x 70 long outside (cavity 23.4 x 64.6); handguard 40 x 39 mm at the cap
## to 59 round at the slip ring; grip 22 to 32 wide, 34 front to back; trigger guard
## opening 50 x 27; magazine 22.6 x 63.5 mm, 185 long, its bottom ~198 mm below the bore.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   bolt / "carrier" the bolt carrier and bolt seen through the ejection port: slides
##                    back along +Z (the rig: up to 0.07 m) when firing; the charging
##                    handle does not move with it (the AR's handle does not reciprocate).
##   "charge"         the charging handle, the T under the rear sight: slides back along
##                    +Z by up to ~0.07 m when racked (a reload moves it; firing does not).
##   "dust_cover"     the ejection port cover on its hinge rod (right side): turns about
##                    Z; DUST_OPEN (-1.75 rad) hangs it open below the port. It pops open
##                    by itself the first time the carrier moves (a spring, as on the
##                    real rifle) and stays open.
##   "mag"            the magazine, origin at the well's mouth on its axis; the node is
##                    turned MAG_TILT about X so it slides out along its own length (3 deg
##                    forward of straight down, as the well holds it); meta "size".
##   "mag_release"    the magazine release button (right, behind the well's rib): slides
##                    along -X by MAG_PRESS (3 mm) when pressed.
##   "bolt_catch"     the bolt catch (left), on its pin: turns about X; +CATCH_UP lifts
##                    the paddle (holding the bolt open), 0 down. It follows the carrier
##                    by itself (CatchFollow): up while the carrier is held locked back.
##   "slide_lock"     true: the carrier locks back on an empty magazine (the rig holds it
##                    0.055 m back), as the real bolt catch does; scripts/reloads/m16.gd
##                    releases it with the palm slap.
##   "selector"       the safe/semi/auto selector (left), on its shaft: turns about X;
##                    0 safe (lever forward), SEL_SEMI (up), SEL_AUTO (back). Set to auto.
##   The forward assist is static (part of the body).
##
## The contract (weapon_models.gd, the rig): photo px -> model through _ref(0.00102, 621,
## 183) as before (the frame, the hand spots, the trigger face, muzzle, ejection and
## mount points of the old builder are unchanged). Changes from the old builder: "bolt"
## is now the bolt carrier (px 600 on the bore) and no longer the charging handle (which
## moved to "charge", same place as before); "bolt_hand" is recomputed so the old shared
## reload's racking hand still reaches the charging handle; the magazine is the 30-round
## one, its node moved from px (586, 252) to the axis at (592, 251) and tilted 3 deg.
const WM = preload("res://scripts/weapon_models.gd")

const SEL_SAFE := 0.0
const SEL_SEMI := PI * 0.5
const SEL_AUTO := PI
const DUST_OPEN := -1.75
const MAG_TILT := 0.0524         # 3 deg about X: the magazine leans forward in its well
const MAG_PRESS := 0.003         # m along -X: the release button pushed in
const CATCH_UP := 0.2            # rad about X: the bolt catch raised (bolt held open)

static var _mats: Dictionary = {}


## Opens the dust cover the first time the bolt carrier moves back, and keeps it open.
class DustCover extends Node:
	var carrier: Node3D
	var cover: Node3D
	var rest := 0.0
	var open_angle := -1.75
	var opened := false

	func _process(delta: float) -> void:
		if carrier == null or cover == null:
			return
		if not opened and carrier.position.z > rest + 0.004:
			opened = true
		if opened and cover.rotation.z != open_angle:
			cover.rotation.z = move_toward(cover.rotation.z, open_angle, delta * 30.0)


## The bolt catch rides up on the empty magazine's follower and holds the carrier back: up
## while the carrier sits held at its locked-back place (the rig's slide_lock), down once it
## runs home. A reload that works the catch itself sets the meta "manual" on it.
class CatchFollow extends Node:
	var carrier: Node3D
	var catch: Node3D
	var rest := 0.0
	var up := 0.2
	var held := 0.0

	func _process(delta: float) -> void:
		if carrier == null or catch == null or catch.get_meta("manual", false):
			return
		var back := carrier.position.z - rest
		held = held + delta if back > 0.05 else 0.0
		var want := up if held > 0.1 else (catch.rotation.x if back > 0.04 else 0.0)
		catch.rotation.x = move_toward(catch.rotation.x, want, delta * 12.0)


## A finish of its own: the part's material copied with another response.
static func _finish(parts: Dictionary, name: String, shine: float, rough: float, sheen: float, tint: Color) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("shine", shine)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("sheen", sheen)
		m.set_shader_parameter("tint", tint)
		_mats[name] = m
	return _mats[name]


static func _p(px: float, py: float, x: float = 0.0) -> Vector3:
	var q := WM._akp(px, py)
	return Vector3(x, q.y, q.x)


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	WM._ref(0.00102, 621.0, 183.0)                   # photo px -> model, as in the Blender script
	var parts := WM._glb("res://assets/models/m16.glb", Color(0.7, 0.7, 0.73), 0.36, 0.55, 0.1)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "m16_body")
	var furn := WM._baked(root, parts, "m16_furn")
	furn.material_override = _finish(parts, "m16_furn", 0.16, 0.8, 0.04, Color(0.66, 0.66, 0.68))
	# the magazine: slides along its own axis, 3 deg forward of straight down
	var mag := WM.node(root, _p(592, 251))
	mag.rotation.x = MAG_TILT
	var mm := WM._baked(mag, parts, "m16_mag")
	mm.rotation.x = -MAG_TILT
	mm.material_override = _finish(parts, "m16_mag", 0.28, 0.62, 0.08, Color(0.62, 0.62, 0.64))
	mag.set_meta("size", Vector3(0.0254, 0.185, 0.067))
	mm.set_meta("size", Vector3(0.0254, 0.185, 0.067))
	# the bolt carrier (the rig's bolt): slides back along +Z when firing
	var carrier := WM.node(root, _p(600, 177))
	WM._baked(carrier, parts, "m16_bolt")
	# the charging handle: slides back along +Z when racked
	var ch := WM.node(root, _p(744, 165))
	WM._baked(ch, parts, "m16_charge")
	# the dust cover on its hinge rod: turns about Z, open hangs it below the port
	var dust := WM.node(root, _p(598, 185.6, 0.0158))
	WM._baked(dust, parts, "m16_dust")
	var dc := DustCover.new()
	dc.name = "DustCover"
	dc.carrier = carrier
	dc.cover = dust
	dc.rest = carrier.position.z
	dc.open_angle = DUST_OPEN
	root.add_child(dc)
	# the magazine release (right, behind the well's rib): slides in along -X
	var mr := WM.node(root, _p(624, 212, 0.0145))
	WM._baked(mr, parts, "m16_magrel")
	# the bolt catch (left), on its pin: turns about X
	var bc := WM.node(root, _p(636, 205, -0.0148))
	WM._baked(bc, parts, "m16_catch")
	var cf := CatchFollow.new()
	cf.name = "CatchFollow"
	cf.carrier = carrier
	cf.catch = bc
	cf.rest = carrier.position.z
	cf.up = CATCH_UP
	root.add_child(cf)
	# the selector (left), on its shaft: turns about X; on auto
	var sel := WM.node(root, _p(684, 212, -0.0125))
	WM._baked(sel, parts, "m16_sel")
	sel.rotation.x = SEL_AUTO
	var rh := WM._akp(712, 268)
	var lp := WM._akp(318, 181)          # well out along the handguard
	root.set_meta("trigger", Vector3(0.0, -0.064, 0.04))          # the trigger blade's face (the index finger's pad)
	# the hands' holds solved for this gun (weapon_models arms(): see HOLD_SPECS): the shooting palm
	# a touch lower and further in on the A1 grip, its forearm a little further out (the little finger
	# off the grip's back, the sleeve off the stock); the support forearm a little higher
	root.set_meta("rh_palm", {"knuckle": Vector3(0.0459, -0.0787, 0.0663), "n": Vector3(-1.0, 0.0, 0.0),
		"along": Vector3(0.0, -0.19767, -0.98027), "fore": Vector3(-0.36, 0.12, -1.0)})
	root.set_meta("support_palm", {"knuckle": Vector3(0.019, -0.044, -0.28), "n": Vector3(0.5731, 0.7048, 0.4181),
		"along": Vector3(0.7506, -0.2467, -0.6129), "fore": Vector3(0.555, 0.25, -0.823), "thumb": Vector3(-0.03, 0.012, -0.36)})
	# the reload's second holds (scripts/reloads/m16.gd), baked with the gun's: "mag" the fresh
	# magazine in the USMC way (the palm under the floorplate, the index finger up its front, the
	# thumb along its left side), "well" the support hand on the magwell (the palm on its left side,
	# the fingers round its front, the thumb up on the bolt catch's upper paddle: the empty reload's
	# thumb press)
	root.set_meta("extra_holds", [
		{"name": "mag", "side": "l", "node": mag, "pose": "underhand",
			"palm": {"knuckle": Vector3(-0.0112, -0.1364, -0.0479), "n": Vector3(0.4009, 0.8721, 0.2807),
				"along": Vector3(-0.005, 0.3084, -0.9512), "fore": Vector3(0.4494, 0.799, -0.3995)},
			"thumb": Vector3(-0.016, -0.09, -0.01), "aims": [[2, Vector3(0.0, -0.07, -0.045), 0.7, 1.0, 0.6]]},
		{"name": "well", "side": "l", "node": root, "pose": "grip",
			"palm": {"knuckle": Vector3(-0.042, -0.09, -0.055), "n": Vector3(1.0, 0.0, 0.0), "along": Vector3(0.0, 0.6, -0.8),
				"fore": Vector3(0.303, 0.8081, -0.5051)},
			"thumb": Vector3(-0.027, -0.016, 0.004)}])
	var lh: Node3D = WM.hands(with_arms, root, Vector3(0.0, rh.y, rh.x), Vector3(-0.01, lp.y, lp.x), false, 0.5, "cclamp")
	var mz := WM._akp(18, 178)
	var ej := WM._akp(640, 186)
	var gmt := WM._akp(400, 210)
	var smt := WM._akp(990, 230)
	# the old shared reload racks with the hand at bolt + bolt_hand: aim it at the charging handle
	var bolt_hand := ch.position + Vector3(-0.012, 0.012, 0.012) - carrier.position
	return WM._result(root, carrier, WM.node(root, Vector3(0, mz.y, mz.x)), WM.node(root, Vector3(0.03, ej.y, ej.x)), mag, fs,
		Vector3(0, gmt.y, gmt.x), Vector3(0, smt.y, smt.x), {"lh": lh, "bolt_hand": bolt_hand, "slide_lock": true,
		"carrier": carrier, "charge": ch, "dust_cover": dust, "mag_release": mr, "bolt_catch": bc, "selector": sel,
		"sel_safe": SEL_SAFE, "sel_semi": SEL_SEMI, "sel_auto": SEL_AUTO, "dust_open": DUST_OPEN,
		"mag_press": MAG_PRESS, "catch_up": CATCH_UP})
