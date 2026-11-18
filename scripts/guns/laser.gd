## The HELIOS LASER (DEFS index 9, model "laser"): a fictional prototype energy rifle with a
## swappable capacitor cell. No real gun stands behind it, so it is built from real hardware
## of the kind it would be made from, modelled in Blender by tools/blender/helios.py
## (-> assets/models/helios.glb), every part shaped in section and plan (that script's
## header lists the references and every dimension):
##   - a machined precision-rifle chassis (Barrett MRAD, Accuracy International AX/AXSR,
##     Ruger Precision Rifle, MDT ACC): a hard-anodized receiver milled to a chamfered
##     octagon, 44 mm wide, its flanks milled into three pockets a side (2.2 mm deep, ribs
##     between, a riveted serial plate on the left), socket-head screws and five glowing
##     vent slots a side, a MIL-STD-1913 rail (21.2 mm), an AR-pattern pistol grip (30 wide,
##     48 deep), safety selector and trigger guard, a skeleton stock of round-edged bars with
##     a folding-hinge knuckle, a cheek riser on two posts and a 41 x 130 mm rubber pad;
##   - an industrial fibre-laser cutting head (Raytools BM110/111, Precitec): the finned,
##     stepped stainless emitter, 60 mm across, its window in a slotted retaining ring;
##   - solenoid coils on bobbins: eight copper windings (53.6 mm across, 13 wide) on a
##     23 mm tube between two collars (68 mm) and four 7 mm tie rods with nuts, the light
##     deep between the bobbins;
##   - a free-float M-LOK handguard (AR / MRAD pattern) from collar to collar, 64 mm wide with
##     its sides up to the bore line (the support hand holds it, never the windings), four
##     long vent windows a side showing the coils, M-LOK slots at 3, 6 and 9 o'clock, clamp
##     screws at both ends, a QD cup under the front;
##   - cordless-tool battery packs and capacitor cans (DeWalt 20 V / Milwaukee M18 terminal
##     blocks and front latches): the 52 mm, 100 mm long cell with anodized end caps, steel
##     bands, a raised terminal block with copper blades and three windows on its glowing
##     core, held in a machined cradle at both ends: a spring latch at the front, two spring
##     plungers clicking into dimples in its rear cap; braided cables to the coil;
##   - a 30 mm tube sight on two ring mounts (its lens glows).
##
## Key dimensions (mm): 776 long, 224 tall (sight turret to grip), 74 wide (charging knob to
## cable); receiver 44 x 64; handguard 64 wide, 60 deep, 206 long; cell 52 x 100 (54 over
## the caps).
##
## Moving parts (each its own mesh, origin at its real pivot; gun root space, m):
##   bolt / "charge"   the charging lever on the right, origin (0.027, 0.012, 0.05): slides
##                     back along +Z in its slot, up to 0.07 m (the rig).
##   "mag" / "cell"    the capacitor cell, origin at its centre (0, -0.062, -0.058), meta
##                     "size": slides straight down (its own -Y) out of the cradle; its
##                     glowing core ("battery", Art.laser_cell_mat) rides in it.
##   "cell_latch"      the cell latch at the front of the cradle, pivot (0, -0.062, -0.116):
##                     turns about X; LATCH_OPEN (-0.30) presses its paddle back toward the
##                     cell and swings its tooth forward out of the cell's pocket (the whole
##                     swing clears the cradle plate and the cell; the cell then drops clear).
##                     scripts/reloads/laser.gd presses it, pulls the cell, lets it snap shut,
##                     and the new cell cams it open as it seats.
##   "trigger"         pivot (0, -0.031, 0.027): turns about X; TRIGGER_PULL swings the
##                     blade back.
## Glowing parts (each its own mesh with Art.laser_glow_mat, in "glow"): the vent inserts,
## the light between the bobbins, the emitter's window, the sight's lens. There is no
## cradle clamp: the latch (front) and the two fixed spring plungers (rear) hold the cell.
##
## The contract (unchanged from the old builder): bore y 0, emitter window z -0.455, butt
## pad z +0.322; cell at (0, -0.062, -0.058) size (0.056, 0.056, 0.104); charging lever (the
## bolt node) at (0.027, 0.012, 0.05); trigger face (0, -0.044, 0.022); right hand
## (0, -0.068, 0.08), left hand (-0.004, -0.04, -0.3) "cclamp"; muzzle (0, 0, -0.46),
## eject (0, -0.07, -0.06), grip mount (0, -0.05, -0.25), stock mount (0, -0.02, 0.32).
const WM = preload("res://scripts/weapon_models.gd")

const P_CELL := Vector3(0.0, -0.062, -0.058)
const P_LATCH := Vector3(0.0, -0.062, -0.116)
const P_LEVER := Vector3(0.027, 0.012, 0.05)
const P_TRIG := Vector3(0.0, -0.031, 0.027)

const LATCH_OPEN := -0.30       # rad about X: the paddle pressed back, the tooth out of the cell's pocket
const TRIGGER_PULL := -0.20     # rad about X: the blade back at the break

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
	# hard-anodized aluminium: a dark grey with a soft satin sheen
	var parts := WM._glb("res://assets/models/helios.glb", Color(0.95, 0.95, 1.0), 0.38, 0.5, 0.14)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "helios_body")
	var st := WM._baked(root, parts, "helios_steel")                 # stainless: brighter, tighter highlights
	st.material_override = _finish(parts, "helios_steel", Color(0.95, 0.95, 0.97), 0.6, 0.32, 0.25)
	var cu := WM._baked(root, parts, "helios_copper")                # copper windings
	cu.material_override = _finish(parts, "helios_copper", Color(0.85, 0.85, 0.85), 0.6, 0.35, 0.25)
	var po := WM._baked(root, parts, "helios_poly")                  # polymer and rubber: dull
	po.material_override = _finish(parts, "helios_poly", Color(1.25, 1.25, 1.25), 0.12, 0.8, 0.03)
	# the glowing parts: the rig drives Art.laser_glow_mat's energy with the beam
	var glow: Array = []
	for n in ["helios_vents", "helios_coilglow", "helios_lens", "helios_sightlens"]:
		var g := WM._baked(root, parts, n)
		g.material_override = Art.laser_glow_mat
		glow.append(g)
	# the capacitor cell (the "mag"): slides down out of the cradle; its core glows with the charge
	var bat := WM.node(root, P_CELL)
	var cm := WM._baked(bat, parts, "helios_cell")
	cm.material_override = _finish(parts, "helios_cell", Color(1.25, 1.25, 1.25), 0.3, 0.55, 0.1)
	var win := WM._baked(bat, parts, "helios_cellwin")
	win.material_override = Art.laser_cell_mat
	bat.set_meta("size", Vector3(0.056, 0.056, 0.104))
	# the cell latch: turns about X on its pin at the cradle's front (LATCH_OPEN releases)
	var latch := WM.node(root, P_LATCH)
	WM._baked(latch, parts, "helios_latch")
	# the charging lever (the bolt node): slides back along +Z in its slot on the right
	var b := WM.node(root, P_LEVER)
	var lv := WM._baked(b, parts, "helios_lever")
	lv.material_override = _finish(parts, "helios_lever", Color(1.15, 1.15, 1.15), 0.7, 0.3, 0.3)
	# the trigger: turns about X on its pin (TRIGGER_PULL at the break)
	var trig := WM.node(root, P_TRIG)
	var tm := WM._baked(trig, parts, "helios_trigger")
	tm.material_override = _finish(parts, "helios_trigger", Color(1.15, 1.15, 1.15), 0.7, 0.3, 0.3)
	root.set_meta("trigger", Vector3(0.0, -0.044, 0.022))          # the trigger blade's face (the index finger's pad)
	var lh: Node3D = WM.hands(with_arms, root, Vector3(0.0, -0.068, 0.08), Vector3(-0.004, -0.04, -0.3), false, 0.0, "cclamp")
	return WM._result(root, b, WM.node(root, Vector3(0, 0.0, -0.46)), WM.node(root, Vector3(0, -0.07, -0.06)), bat, fs,
		Vector3(0, -0.05, -0.25), Vector3(0, -0.02, 0.32), {"glow": glow, "lh": lh, "battery": win,
		"cell": bat, "charge": b, "cell_latch": latch, "trigger": trig,
		"latch_open": LATCH_OPEN, "trigger_pull": TRIGGER_PULL})
