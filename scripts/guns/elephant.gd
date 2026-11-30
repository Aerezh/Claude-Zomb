## The ELEPHANT GUN (DEFS "ELEPHANT GUN", model "elephant"): a British side-by-side double
## rifle in .577 Nitro Express (3"), the London/Birmingham boxlock pattern. Modelled in
## Blender by tools/blender/elephant.py (-> assets/models/elephant.glb) as real solids from
## the rifle's sections (see that script's header for the references and dimensions): an
## Anson & Deeley boxlock with domed fences, a scalloped back (a convex arc with fleur points),
## the bar and knuckle round the cross pin, Purdey bites in the lumps, a top lever set flush
## in the strap, a sliding tang safety, gold cocking indicators, selective ejectors in two legs; 25" barrels on a
## cross-filed quarter rib with the express rear sight (standing leaf + two folding leaves), a
## ramp front sight with a gold bead, a barrel band with the front swivel; a splinter fore-end
## cut round the knuckle with its iron let in (belly plate, finial) and Anson push rod; a dark
## walnut pistol-grip stock with a cheekpiece, point-pattern checkering, a flush steel grip cap
## and a rubber pad; flat-bladed double triggers in a long-tanged guard. Procedural colour:
## rust-blued barrels and furniture, a French-grey action engraved at its borders, fences and
## fleur, dark figured walnut.
## References: Wikimedia Commons DoubleRifleProfile.jpg (side), DoubleRifleBreech.jpg (top,
## open), Holland & Holland 1902 express (Carabine Express a canons juxtaposes 01/02), 577 Nitro
## Express.jpg; YouTube frames of .577/.470 doubles (Heym, Merkel, Fuchs, Harper, down the
## muzzles, the open breech); Westley Richards / Rigby listings and accuratereloading.com
## measurements (looked at only).
##
## Key real dimensions: 1.10 m long, barrels 640 mm, bores 25 mm apart at the breech, 30 mm
## OD at the breech -> 23.8 at the muzzle, the pair 55 mm wide; action 54.5 mm wide (61 over the
## fences); wrist 36.5 mm, butt 43.5 x 146 mm; fore-end 54 -> 49 mm wide; LOP 380 mm (14.95")
## from the front trigger. Cartridge: rim 19.0, base 16.8, bullet 14.9, 94 mm long.
##
## Moving parts (each its own mesh, its origin at its real pivot):
##   bolt / "hinge"   the barrels + ribs + sights + lumps + band + fore-end iron and the wood
##                    fore-end, on the cross (hinge) pin at (0, -0.015, -0.132): turns on
##                    rotation.x from 0 to -0.62 rad to open ("break": true). (The hinge node
##                    moved from the old builder's (0, -0.01, -0.06) to the real pin.)
##   "ejectors"       the ejector-extractor in its two legs, [0] the left barrel's, [1] the
##                    right's (Southgate-pattern ejectors: selective, each leg kicked on its
##                    own), both on the hinge with their faces at the breech (hinge-local
##                    (0, 0.021, 0.072)): each slides back along the hinge's +Z, EXTRACT_TRAVEL
##                    (8 mm) as the gun opens, EJECT_TRAVEL (14 mm) when its kicker throws a fired
##                    case. Each carries its chambered round ("breech"[i]) and its fired case
##                    ("empties"[i], a plain brass case, hidden until the reload swaps it in).
##                    (They replace the single "extractor" of the last build.)
##   "top_lever"      on its spindle on the top strap, inside a node tilted with the strap
##                    ("top_lever_tilt", rotation.x = the strap's slope): turns about its own Y;
##                    0 closed (flush in its recess along the strap), LEVER_OPEN (+0.55 rad)
##                    swung right.
##   "safety"         the tang safety slide, inside a tilted node likewise: slides along its
##                    own +Z, 0 fire (forward), SAFETY_BACK (6 mm) safe.
##   "cocks"          the two cocking indicators (gold pins, right then left), each along its
##                    own +X (outward): at rest COCK_OUT (1.1 mm) proud, cocked; 1.1 mm back
##                    in (flush) once fired.
##   "breech"         the two chambered cartridges (children of the legs), rims at the
##                    breech face; "held" the two fresh ones the left hand brings (the reload
##                    places the node).
##   "breech_face"    an empty on the hinge at the breech face, between the bores: the chamber
##                    mouths for the reload (scripts/reloads/elephant.gd).
##
## The contract: the bore at y 0.012, the breech face at z -0.06, the muzzles at z -0.70 (the
## muzzle node on the hinge at -0.705), the butt at z 0.388 (old 0.41); the right hand on the
## grip at RH (old (0, -0.07, 0.08): the real grip sits further back and is raked), the left
## hand LH on the fore-end, held "cclamp": the fist under the fore-end's left side, the fingers
## curled under it to its right side, the thumb along the left of the barrels, every fingertip
## below the bore line ("underhand" left its straight fingers 1.5-2 cm above the barrels, in the
## sight picture); the trigger face (0, -0.043, 0.0082) (old (0, -0.038, 0.008)); no magazine
## ("mag" null). The stock mount is (0, -0.06, 0.39) (old 0.42), the grip mount (0, -0.022,
## -0.24) under the fore-end.
const WM = preload("res://scripts/weapon_models.gd")

const PIN := Vector3(0.0, -0.015, -0.132)        # the cross pin: the hinge
const LEVER_AT := Vector3(0.0, 0.02223, -0.044)  # the top lever's spindle on the strap (TOP(16) = 10.23 mm)
const LEVER_TILT := 0.3173                      # the strap's slope under the lever (rad, rear down)
const LEVER_OPEN := 0.55                         # rad about the lever's Y: swung to the right
const SAFETY_AT := Vector3(0.0, 0.00169, 0.02)   # the safety's forward (fire) place (TOP(80) = -10.31 mm)
const SAFETY_TILT := 0.2614
const SAFETY_BACK := 0.006                       # m along its +Z to SAFE
const EXT_AT := Vector3(0.0, 0.006, -0.06)       # the extractor's face (root space, closed)
const EXTRACT_TRAVEL := 0.008                    # m along the hinge's +Z: both legs, as the gun opens
const EJECT_TRAVEL := 0.014                      # a fired barrel's leg, kicked by its ejector at full gape
const CASE_LEN := 0.076                          # the fired .577 NE 3" case
const COCK_AT := Vector3(0.027, 0.006, -0.02)    # right cocking indicator (the left mirrored)
const COCK_OUT := 0.0011
const BORE_X := 0.0125
const BREECH := Vector3(0.0, 0.012, -0.06)
const RH := Vector3(0.0, -0.072, 0.09)           # the right hand on the pistol grip
const RAKE := 0.55                               # its rake (rad back from vertical)
const LH := Vector3(0.0, -0.045, -0.26)          # the left hand on the fore-end (the rig finds the fist's place from its section)
const SUPPORT := "cclamp"

static var _mats: Dictionary = {}


## The walnut's finish: the metal shader's material copied with a soft, low sheen.
static func _wood(parts: Dictionary, name: String) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("shine", 0.16)
		m.set_shader_parameter("rough", 0.7)
		m.set_shader_parameter("sheen", 0.04)
		m.set_shader_parameter("tint", Color(1.0, 0.97, 0.95))
		_mats[name] = m
	return _mats[name]


## Brass and the solid's jacket: brighter, a warm sheen.
static func _brass(parts: Dictionary, name: String) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("shine", 0.55)
		m.set_shader_parameter("rough", 0.4)
		m.set_shader_parameter("sheen", 0.2)
		m.set_shader_parameter("tint", Color(1.1, 1.05, 1.0))
		_mats[name] = m
	return _mats[name]


static func _round(parent: Node3D, parts: Dictionary, pos: Vector3) -> Node3D:
	var n := WM.node(parent, pos)
	var mi := WM._baked(n, parts, "elephant_round")
	mi.material_override = _brass(parts, "elephant_round")
	return n


## A fired .577 NE case (no bullet), turned from its real section (mm: rim 19.0 x 1.35, base 16.8,
## 15.6 at the 76 mm mouth, open), centred on its middle along Z, the rim toward +Z.
## (Plain brass, WM._brass(): it has no texture of its own.)
static func _case_mesh() -> ArrayMesh:
	var prof := [[0.0, 0.0], [9.5, 0.0], [9.5, 1.35], [8.4, 1.6], [7.95, 70.0], [7.8, 76.0], [7.2, 76.0], [7.2, 66.0], [0.0, 66.0]]
	var segs := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		for j in segs:
			var t0 := TAU * j / segs
			var t1 := TAU * (j + 1) / segs
			var q: Array[Vector3] = [_lp(a, t0), _lp(a, t1), _lp(b, t1), _lp(b, t0)]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0])
			if n.length() < 1e-9:
				n = (q[2] - q[1]).cross(q[3] - q[1])
			n = n.normalized()
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.set_normal(n)
				st.set_uv(Vector2(0.3, 0.3))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _lp(p: Array, a: float) -> Vector3:
	return Vector3(cos(a) * float(p[0]) * 0.001, sin(a) * float(p[0]) * 0.001, CASE_LEN * 0.5 - float(p[1]) * 0.001)


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	var parts := WM._glb("res://assets/models/elephant.glb", Color(0.8, 0.8, 0.82), 0.4, 0.5, 0.12)
	var root := WM.node(parent, Vector3.ZERO)
	# the shooting hand's palm (gun space, as weapon_models._grip_palm finds it, set 4 mm further out
	# and 6 mm lower: the ring finger then wraps the grip's front clear of the guard tang)
	root.set_meta("rh_palm", {"knuckle": Vector3(0.05865, -0.0586, 0.03846), "n": Vector3(-1, 0, 0),
		"along": Vector3(0.0, -0.21689, -0.9762), "fore": Vector3(-0.38, 0.12, -1.0)})   # (the elbow a little out from the stock: the sleeve clear of the comb)
	WM._baked(root, parts, "elephant_action")
	var stock := WM._baked(root, parts, "elephant_stock")
	stock.material_override = _wood(parts, "elephant_stock")
	# the barrels and fore-end on the cross pin: the rig turns rotation.x (0 .. -0.62) to open
	var hinge := WM.node(root, PIN)
	WM._baked(hinge, parts, "elephant_barrels")
	var fore := WM._baked(hinge, parts, "elephant_forend")
	fore.material_override = _wood(parts, "elephant_forend")
	# the ejector-extractor at the breech face, in its two legs (index 0 the left barrel's, 1 the
	# right's, as "breech"): each slides back along the hinge's +Z, EXTRACT_TRAVEL on opening,
	# EJECT_TRAVEL when its kicker throws a fired case
	var ejectors: Array = []
	var breech: Array = []
	var empties: Array = []
	var case_mesh := _case_mesh()
	var i := 0
	for x in [-BORE_X, BORE_X]:
		var leg := WM.node(hinge, EXT_AT - PIN)
		WM._baked(leg, parts, "elephant_ejector_l" if i == 0 else "elephant_ejector_r")
		ejectors.append(leg)
		# the chambered round on it, rim at the breech face, bullet along -Z
		breech.append(_round(leg, parts, Vector3(x, BREECH.y, BREECH.z) - EXT_AT))
		# and the fired case that takes its place once the barrel has fired (hidden: the reload
		# swaps it in), its origin at the rim face; its mesh is centred for the debris it becomes
		var e := WM.node(leg, Vector3(x, BREECH.y, BREECH.z) - EXT_AT)
		var cm := MeshInstance3D.new()
		cm.mesh = case_mesh
		cm.material_override = WM._brass()
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cm.layers = WM.VM_LAYER
		e.add_child(cm)
		cm.position = Vector3(0, 0, -CASE_LEN * 0.5)
		e.visible = false
		empties.append(e)
		i += 1
	var bface := WM.node(hinge, BREECH - PIN)
	# the top lever on its spindle, flush in its recess in the strap's tilted frame: turns about
	# its own Y, 0 closed .. LEVER_OPEN (+0.55 rad) swung to the right
	var ltilt := WM.node(root, LEVER_AT)
	ltilt.rotation.x = LEVER_TILT
	var lever := WM.node(ltilt, Vector3.ZERO)
	WM._baked(lever, parts, "elephant_lever")
	# the tang safety, likewise: slides along its own +Z (SAFETY_BACK to safe)
	var stilt := WM.node(root, SAFETY_AT)
	stilt.rotation.x = SAFETY_TILT
	var saf := WM.node(stilt, Vector3.ZERO)
	WM._baked(saf, parts, "elephant_safety")
	# cocking indicators: each slides along its own +X (out); at rest proud (cocked), COCK_OUT
	# back in (flush) once its barrel has fired
	var cocks: Array = []
	for sx in [1.0, -1.0]:
		var c := WM.node(root, Vector3(COCK_AT.x * sx, COCK_AT.y, COCK_AT.z))
		if sx < 0.0:
			c.rotation.y = PI
		var cm := WM._baked(c, parts, "elephant_cock")
		cm.material_override = _brass(parts, "elephant_cock")
		cocks.append(c)
	# two fresh rounds the right hand brings while loading (the reload places the node)
	var held := WM.node(root, Vector3.ZERO)
	for x in [-BORE_X, BORE_X]:
		_round(held, parts, Vector3(x, 0, 0))
	held.visible = false
	root.set_meta("trigger", Vector3(0.0, -0.043, 0.0082))          # the front trigger's face (the index finger's pad)
	# lowered (building, a menu, a minigame): held low and nearly level, turned in across the body, not
	# rolled (the rig's shared POSE rolls a long gun right, which brings the right sleeve down on the stock)
	root.set_meta("lowered_r", Vector3(-0.25, 0.3, 0.0))
	root.set_meta("lowered_p", Vector3(0.02, -0.25, 0.08))
	# sprinting: carried across the body, not rolled (the right sleeve clear of the stock)
	root.set_meta("sprint_r", Vector3(-0.1, 0.5, 0.0))
	var lh: Node3D = WM.hands(with_arms, root, RH, LH, false, RAKE, SUPPORT)
	var mz := WM.node(hinge, Vector3(0.0, 0.012, -0.705) - PIN)
	var ej := WM.node(root, Vector3(0.0, 0.017, -0.06))
	return WM._result(root, hinge, mz, ej, null, fs, Vector3(0, -0.022, -0.24), Vector3(0, -0.06, 0.39),
		{"break": true, "breech": breech, "held": held, "lh": lh,
		"hinge": hinge, "ejectors": ejectors, "top_lever": lever, "top_lever_tilt": ltilt, "safety": saf, "cocks": cocks,
		"breech_face": bface, "empties": empties, "lever_open": LEVER_OPEN, "extract_travel": EXTRACT_TRAVEL, "eject_travel": EJECT_TRAVEL, "safety_back": SAFETY_BACK,
		"cock_out": COCK_OUT})

