extends Node3D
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
	# the shooting hand's hold solved for this grip (weapon_models arms()): the palm a little lower and further
	# out on the grip, its thumb round the grip's back below the stock bar onto its left side
	root.set_meta("rh_palm", {"knuckle": Vector3(0.07026, -0.08824, 0.04681), "n": Vector3(-1.0, -0.01243, 0.14621),
		"along": Vector3(0.0, -0.08304, -0.99655), "fore": Vector3(-0.21503, 0.14947, -1.0)})
	root.set_meta("rh_thumb", Vector3(-0.01137, -0.09255, 0.11162))
	# the reload's second hold (scripts/reloads/laser.gd), baked with the gun's: "cell" the cell held as a
	# cordless-tool pack is (study_3 laser R1): the palm under its exposed lower third, the fingers up its
	# right side, the thumb up its left side and forward onto the latch paddle's front face (cell space)
	root.set_meta("extra_holds", [
		{"name": "cell", "side": "l", "node": bat, "pose": "underhand",
			"palm": {"knuckle": Vector3(0.0237, -0.0568, -0.0164), "n": Vector3(0.3969, 0.7903, 0.4668),
				"along": Vector3(0.8254, -0.0848, -0.5582), "fore": Vector3(0.637, 0.220, -0.663)},
			"thumb": Vector3(-0.004, -0.022, -0.074)}])
	var lh: Node3D = WM.hands(with_arms, root, Vector3(0.0, -0.068, 0.08), Vector3(-0.004, -0.04, -0.3), false, 0.0, "cclamp")
	# its own sprint carry (weapon_rig POSE): turned less across the body, so both forearms stay within
	# their twist, below the wrists and out of the view's middle (lowered: the rig's shared pose, whose
	# roll keeps the support elbow below its wrist)
	root.set_meta("sprint_r", Vector3(-0.1, 0.5, 0.0))
	# (a guard node: claims the contact grids' worker tasks when the gun leaves the tree)
	var guard = load("res://scripts/guns/laser.gd").new()
	guard.name = "grid_guard"
	root.add_child(guard)
	return WM._result(root, b, WM.node(root, Vector3(0, 0.0, -0.46)), WM.node(root, Vector3(0, -0.07, -0.06)), bat, fs,
		Vector3(0, -0.05, -0.25), Vector3(0, -0.02, 0.32), {"glow": glow, "lh": lh, "battery": win,
		"cell": bat, "charge": b, "cell_latch": latch, "trigger": trig,
		"latch_open": LATCH_OPEN, "trigger_pull": TRIGGER_PULL})


## The contact grids the rig samples on worker threads as the gun is built (weapon_rig
## _start_grids, for this gun's reload's _clear_hand): any still unclaimed when the gun leaves the
## tree (the game quitting before a reload has used them) is waited for and kept, so no worker task
## outlives the scripts (an unclaimed task's callable freed at engine shutdown aborts the game).
static func claim_grids(root: Node) -> void:
	if root == null:
		return
	var ns: Array = [root]
	ns.append_array(root.find_children("*", "", true, false))
	for n: Node in ns:
		for k in n.get_meta_list():
			var j = n.get_meta(k)
			if j is Dictionary and (j as Dictionary).has("task") and (j as Dictionary).has("out"):
				WorkerThreadPool.wait_for_task_completion(j["task"])
				var g = (j["out"] as Array)[0]
				n.set_meta(k, g if g is Dictionary else {})


func _exit_tree() -> void:
	claim_grids(get_parent())
