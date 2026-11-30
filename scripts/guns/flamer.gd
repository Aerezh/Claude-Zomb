extends Node3D
## THE BRAZIER (DEFS index 11, model "flamer"): a war-relic heavy flamethrower of this game's own
## design, in a grimdark gothic-industrial style: blackened riveted iron and dull brass, a glowing
## ignition chamber pierced with lancet windows, a skull boss, a finned flame tube in a pierced
## octagonal heat shroud, a flared nozzle crowned with iron spires, an oxblood fuel canister with
## a sight glass, a red wax seal and parchment strips, chains, a pressure gauge and a valve wheel.
## No emblem, faction symbol or existing design is copied. Modelled in Blender by
## tools/blender/flamer.py (-> assets/models/flamer.glb); that script's header lists every part
## and dimension.
##
## Overall (m): 1.0 long (nozzle spires z -0.82 .. backplate z +0.178), 0.33 tall (carry handle
## apex y +0.128 .. front grip pommel y -0.205), 0.17 wide (primer knob x -0.081 .. valve wheel
## x +0.090). Bore on y 0, muzzle forward along -z, as every gun.
##
## Moving and glowing parts (gun root space, m; each mesh hangs on a node at its real pivot):
##   "mag" / "canister"  the fuel canister, origin at its centre P_CANISTER (0, -0.118, -0.20), meta
##                       "size" (0.095, 0.095, 0.26). Its coupling neck at the rear top leans up and
##                       forward into the brass socket, so it comes off by pulling it back (+z) and
##                       down, along the neck (after a quarter turn about its own z off the bayonet
##                       lugs); it drops along -y.
##   "fuel_glass"        the sight glass on the canister's left (a child of the canister): its own
##                       emissive ShaderMaterial (emission, emission_energy).
##   "clamp"             the clamp strap round the canister's front third and its thumb lever,
##                       pivot P_CLAMP (-0.055, -0.085, -0.28): turns about z; 0 shut,
##                       CLAMP_OPEN (-1.2) swings the strap down and out to the left (the lever
##                       up and out to the left).
##   bolt / "primer"     the primer pump's plunger and knob on the chamber's left rear, origin
##                       P_PRIMER (-0.07, -0.02, 0.09): slides back along +z, PRIMER_STROKE 0.05.
##   "trigger"           the iron lever trigger, pivot P_TRIG (0, -0.072, 0.035): turns about x;
##                       TRIGGER_PULL (-0.25) swings the blade back.
##   "valve"             the valve wheel on the chamber's right, centre P_VALVE (0.086, 0.012,
##                       0.062): its parent frame turns its local z onto the gun's +x (the axle);
##                       the "valve" node's rotation.z turns the wheel: 0 shut, VALVE_OPEN (-1.4).
##   "gauge_needle"      the pressure gauge's needle at the dial's centre (the gauge at P_GAUGE
##                       (-0.045, 0.07, 0.07), its face looking up and back at the player): its
##                       parent frame looks into the dial (local z = -face normal, local y = the
##                       dial's top, toward the muzzle), so rotation.z turns it clockwise as the
##                       player sees it: GAUGE_MIN (-2.3) at the scale's left end, GAUGE_MAX (0.7)
##                       at the right end in the red.
##   "pilot"             the pilot flame at the burner's tip PILOT_TIP (0, -0.068, -0.775), its
##                       local +y along the burner (bent 30 deg up toward the mouth): two crossed
##                       additive quads (orange, 25 x 50 mm) and a blue core; scale = its size
##                       (rest 1.0), visible toggles it; "pilot_mats" = [outer, core].
##   "chamber_glow"      [the core inside the ignition chamber, the six lancet windows' panes]:
##                       one emissive ShaderMaterial shared by both, duplicated per build.
##   "nozzle_throat"     the nozzle's throat, its faces turned to the front: emissive, per build.
##   muzzle (0, 0, -0.80) the flame's origin (the mouth of the bell); "flash" on it (_result).
##   eject (0, -0.07, 0.0) the manifold under the chamber (nothing is ever ejected).
##   "glow" stays empty (the rig's laser code runs on a non-empty "glow").
## The flame tube and nozzle bell use Art's gun-metal material, so the rig's barrel heat glows on
## them (HEAT_LEN["flamer"]); the rest keeps its baked colours.
##
## Hands: the right on the rear grip (0, -0.125, 0.065), raked 0.25 rad, the trigger face meta
## (0, -0.092, 0.025); the left on the front vertical grip (0, -0.17, -0.42), root meta
## "front_grip" 0.25 (held like a pistol grip; the grip's axis leans its top forward 0.25 rad, the
## axis the shared front-grip hold closes the fist round; with arms, _arms() below places the left
## fist by its palm as rpg.gd does, since the shared hold leaves its fingers open under this grip).
## Upgrade mounts: grip (0, -0.052, -0.58), under the shroud ahead of the front grip (the upgrade
## hangs a second handle there; at the front grip it would sit inside it), stock (0, -0.02, 0.17)
## on the backplate's rear face.
const WM = preload("res://scripts/weapon_models.gd")

const P_CANISTER := Vector3(0.0, -0.118, -0.20)
const P_CLAMP := Vector3(-0.055, -0.085, -0.28)
const P_PRIMER := Vector3(-0.07, -0.02, 0.09)
const P_TRIG := Vector3(0.0, -0.072, 0.035)
const P_VALVE := Vector3(0.086, 0.012, 0.062)
const P_GAUGE := Vector3(-0.045, 0.07, 0.07)
const PILOT_TIP := Vector3(0.0, -0.068, -0.775)
const PILOT_DIR := Vector3(0.0, 0.515, -0.857)       # the burner's tip, bent 30 deg up toward the mouth
const RH := Vector3(0.0, -0.125, 0.065)
const LH := Vector3(0.0, -0.17, -0.42)
const RAKE := 0.25              # the rear grip rakes back (its top forward)
const FRAKE := 0.25             # the front grip's axis leans the same way
# the left fist round the front grip: its palm flat on the grip's left side, the middle knuckle at
# its front-left edge, the fingers closing round its front; the forearm rising from a low elbow,
# in from the left and behind
const LH_FORE := Vector3(0.3, 0.55, -0.78)
const LH_KNUCKLE := Vector3(-0.016, 0.0, -0.019)
const LH_ALONG := Vector3(0.0, -0.12, -1.0)

const CLAMP_OPEN := -1.2        # rad about z: the strap swung down and out to the left
const GAUGE_MIN := -2.3         # rad about the dial's axis: the needle at rest (cold)
const GAUGE_MAX := 0.7          #   ... at full pressure, in the red
const VALVE_OPEN := -1.4        # rad about the wheel's axle: the fuel valve open
const TRIGGER_PULL := -0.25     # rad about x: the lever back at the break
const PRIMER_STROKE := 0.05     # m along +z: the primer plunger drawn

static var _mats: Dictionary = {}


## A part's finish: its own baked material copied with another response.
static func _finish(parts: Dictionary, name: String, tint: Color, shine: float, rough: float, sheen: float) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("shine", shine)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("sheen", sheen)
		_mats[name] = m
	return _mats[name]


## A glowing part's material: the plain shader with an emission colour and energy the rig drives.
## A fresh copy per build, so a teammate's glow never lights yours.
static func _glow(tint: Color, emission: Color, energy: float) -> ShaderMaterial:
	var m: ShaderMaterial = Art.mat("white", tint, 2, 1.0, emission).duplicate()
	m.set_shader_parameter("emission_energy", energy)
	return m


## The gauge's frame: local z into the dial, local y toward the dial's top (the muzzle side).
static func _gauge_basis() -> Basis:
	var n := Vector3(-0.35, 0.7, 0.62).normalized()
	var up := (Vector3.FORWARD - n * n.dot(Vector3.FORWARD)).normalized()
	var right := up.cross(n)
	return Basis(-right, up, -n)


## The pilot flame: two crossed additive quads and a smaller blue core, standing on local +y.
static func _pilot(parent: Node3D) -> Dictionary:
	var node := WM.node(parent, PILOT_TIP)
	var y := PILOT_DIR.normalized()
	var x := Vector3.RIGHT
	node.basis = Basis(x, y, x.cross(y))
	var mats: Array = []
	for spec in [[Color(1.0, 0.55, 0.18), Vector2(0.025, 0.05), 0.022], [Color(0.35, 0.55, 1.6), Vector2(0.012, 0.022), 0.010]]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		m.disable_fog = true
		m.albedo_texture = Art.tex["petal"]
		m.albedo_color = spec[0]
		mats.append(m)
		for i in 2:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = spec[1]
			q.mesh = qm
			q.material_override = m
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.layers = WM.VM_LAYER
			node.add_child(q)
			q.position.y = spec[2]
			q.rotation.y = PI * 0.5 * i
	return {"node": node, "mats": mats}


## The six lancet windows' glowing panes, set into the chamber's slots just under its outer skin
## (seen from behind the slots are too deep for the core to show through them: the panes glow like
## lit stained glass). The slots as tools/blender/flamer.py cuts them: 12 x 55 mm, pointed arches,
## their feet at y -0.024, centred at z -0.0185, -0.0005, +0.0175.
static func _panes(root: Node3D, mat: Material) -> MeshInstance3D:
	const R := 0.0638
	var w := 0.012
	var h := 0.055
	var hs := h - w * sqrt(3.0) / 2.0
	var outline: Array = [Vector2(-w / 2, 0.0), Vector2(w / 2, 0.0), Vector2(w / 2, hs)]
	for i in range(1, 5):
		var a := deg_to_rad(60.0 * i / 4.0)
		outline.append(Vector2(-w / 2 + w * cos(a), hs + w * sin(a)))
	for i in range(1, 4):
		var a := deg_to_rad(120.0 + 60.0 * i / 4.0)
		outline.append(Vector2(w / 2 + w * cos(a), hs + w * sin(a)))
	outline.append(Vector2(-w / 2, hs))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		for zc in [-0.0185, -0.0005, 0.0175]:
			var pts: Array = []
			for q in outline:
				var y: float = -0.024 + q.y
				pts.append(Vector3(sx * sqrt(R * R - y * y), y, zc + q.x * -sx))
			var c := Vector3.ZERO
			for p in pts:
				c += p
			c /= pts.size()
			for k in pts.size():
				var a: Vector3 = pts[k]
				var b: Vector3 = pts[(k + 1) % pts.size()]
				for v in [c, a, b] if sx > 0.0 else [c, b, a]:
					st.set_normal(Vector3(sx, 0, 0))
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = WM.VM_LAYER
	mi.name = "panes"
	root.add_child(mi)
	return mi


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	# blackened iron and dull brass, baked; studio-bright bakes toned down for the night
	var parts := WM._glb("res://assets/models/flamer.glb", Color(0.95, 0.93, 0.92), 0.36, 0.52, 0.12)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "flamer_body")
	var wd := WM._baked(root, parts, "flamer_wood")                  # dark oiled wood: a soft sheen
	wd.material_override = _finish(parts, "flamer_wood", Color(1.15, 1.1, 1.05), 0.22, 0.6, 0.05)
	# the flame tube and the nozzle bell: gun-metal, so the barrel heat glows on them
	var tb := WM._baked(root, parts, "flamer_tube")
	tb.material_override = Art.mat("gunmetal", Color(0.42, 0.40, 0.38), 2, 3.0)
	# the ignition chamber's core, seen through the lancet slots (dull red at rest: the rig drives it)
	var core := WM._baked(root, parts, "flamer_core")
	core.material_override = _glow(Color(0.25, 0.04, 0.02), Color(0.6, 0.08, 0.02), 0.15)
	var panes := _panes(root, core.material_override)
	var throat := WM._baked(root, parts, "flamer_throat")
	throat.material_override = _glow(Color(0.05, 0.03, 0.025), Color(0.6, 0.12, 0.03), 0.0)
	var dial := WM._baked(root, parts, "flamer_dial")
	dial.material_override = _finish(parts, "flamer_dial", Color(1.1, 1.1, 1.1), 0.25, 0.5, 0.1)
	# the pressure gauge's needle, on its frame looking into the dial
	var gframe := WM.node(root, P_GAUGE + _gauge_basis().z * -0.0045)
	gframe.basis = _gauge_basis()
	var needle := WM.node(gframe, Vector3.ZERO)
	var nm := WM._baked(needle, parts, "flamer_needle")
	nm.material_override = Art.mat("blued", Color(0.25, 0.22, 0.2), 2, 1.2)
	needle.rotation.z = GAUGE_MIN
	# the valve wheel: its frame turns local z onto the gun's +x (the axle)
	var vframe := WM.node(root, P_VALVE)
	vframe.rotation.y = PI * 0.5
	var valve := WM.node(vframe, Vector3.ZERO)
	var vw := WM._baked(valve, parts, "flamer_valve")
	vw.material_override = _finish(parts, "flamer_valve", Color(1.0, 1.0, 1.0), 0.4, 0.5, 0.12)
	# the fuel canister (the "mag"): oxblood enamel, its glass, seal and parchment ride in it
	var can := WM.node(root, P_CANISTER)
	var cm := WM._baked(can, parts, "flamer_canister")
	cm.material_override = _finish(parts, "flamer_canister", Color(1.0, 0.97, 0.95), 0.42, 0.42, 0.14)
	var glass := WM._baked(can, parts, "flamer_glass")
	glass.material_override = _glow(Color(0.3, 0.16, 0.04), Color(1.0, 0.55, 0.1), 1.3)
	var pa := WM._baked(can, parts, "flamer_parch")
	pa.material_override = _finish(parts, "flamer_parch", Color(0.95, 0.92, 0.88), 0.06, 0.9, 0.0)
	can.set_meta("size", Vector3(0.095, 0.095, 0.26))
	# the clamp strap and its thumb lever: turns about z on its hinge
	var clamp := WM.node(root, P_CLAMP)
	WM._baked(clamp, parts, "flamer_clamp")
	# the primer pump's plunger (the bolt node): slides back along +z
	var primer := WM.node(root, P_PRIMER)
	WM._baked(primer, parts, "flamer_primer")
	# the lever trigger: turns about x on its pin
	var trig := WM.node(root, P_TRIG)
	WM._baked(trig, parts, "flamer_trigger")
	var pilot := _pilot(root)
	root.set_meta("trigger", Vector3(0.0, -0.092, 0.025))          # the trigger blade's face (the index finger's pad)
	root.set_meta("front_grip", 0.25)                              # the left hand closes round the front grip like a pistol grip
	# the shooting hand's hold solved for this grip (weapon_models arms()): the palm a touch further out
	# and lower on the grip, its thumb round the grip's back onto its left side (not over the top)
	root.set_meta("rh_palm", {"knuckle": Vector3(0.05397, -0.11197, 0.04326), "n": Vector3(-1.0, 0.0, 0.0),
		"along": Vector3(0.0, -0.09971, -0.99502), "fore": Vector3(-0.2063, 0.2581, -1.0)})
	root.set_meta("rh_thumb", Vector3(-0.03388, -0.11426, 0.09487))
	var lh: Node3D = WM.hands(false, root, RH, LH, false, RAKE, "")     # (the metas the rig and avatars read)
	if with_arms:
		lh = _arms(root, RH, LH, RAKE)
	# its own lowered and sprint carries (weapon_rig): held at a lower angle and turned less across
	# the body, so both forearms stay within their twist, below the wrists and out of the view's middle
	root.set_meta("lowered_r", Vector3(-0.25, 0.3, 0.0))
	root.set_meta("lowered_p", Vector3(0.02, -0.25, 0.08))
	root.set_meta("sprint_r", Vector3(-0.1, 0.35, 0.0))
	# (a guard node: claims the contact grids' worker tasks when the gun leaves the tree)
	var guard = load("res://scripts/guns/flamer.gd").new()
	guard.name = "grid_guard"
	root.add_child(guard)
	return WM._result(root, primer, WM.node(root, Vector3(0, 0, -0.80)), WM.node(root, Vector3(0, -0.07, 0.0)), can, fs,
		Vector3(0, -0.052, -0.58), Vector3(0, -0.02, 0.17), {"lh": lh, "canister": can, "primer": primer,
		"clamp": clamp, "pilot": pilot["node"], "pilot_mats": pilot["mats"], "chamber_glow": [core, panes], "nozzle_throat": throat,
		"fuel_glass": glass, "gauge_needle": needle, "valve": valve, "trigger": trig, "glow": [],
		"clamp_open": CLAMP_OPEN, "gauge_min": GAUGE_MIN, "gauge_max": GAUGE_MAX, "valve_open": VALVE_OPEN,
		"trigger_pull": TRIGGER_PULL, "primer_stroke": PRIMER_STROKE})


## The player's forearms and hands: weapon_models.gd arms() with this gun's own solved support
## hold (WM.HOLD_SPECS["flamer"] or the root meta "support_palm": the left hand's palm dict round the
## front grip, pose "grip"), the right fist round the trigger grip with its index pad on the trigger.
static func _arms(root: Node3D, right: Vector3, left: Vector3, rake: float) -> Node3D:
	return WM.arms(root, right, left, false, rake, "")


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
