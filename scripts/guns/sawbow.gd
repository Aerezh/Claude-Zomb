extends Node3D
## The SAWBLADE CROSSBOW (DEFS index 10, model "sawbow"): a fictional heavy crossbow that
## throws a 260 mm circular sawblade lying flat over its rails. It is built from the real
## heavy crossbows it would be made from, modelled in Blender by tools/blender/sawbow.py
## (-> assets/models/sawbow.glb; that script's header lists the references and every
## dimension), every part shaped in section and plan:
##   - a modern recurve hunting crossbow (Excalibur Micro / Matrix / Rev X pattern): a cast
##     riser with two limb pockets and limb bolts, rubber string stoppers on arms from under
##     the riser, a bent-rod D stirrup on the nose, a folding front sight post on the nose,
##     a polymer foregrip with moulded finger-guard shelves under the string's path, a
##     trigger box (47 wide) with the latch's two claws reaching out of its front, an
##     anti-dry-fire feeler, a retention spring on the projectile, a tang safety, a sight
##     rail with a rear aperture, rope-cocker pulley studs either side of the stock, a
##     thumbhole skeleton stock with a pistol grip, a steel trigger guard and a rubber pad
##     (here in walnut, like the tiller of a 16th-century steel crossbow);
##   - recurve limbs of blued spring steel (40 x 8.5 mm at the pocket, 24 x 5 at the tips):
##     out of the pockets, bending back, then recurved forward through 38 deg over their
##     outer 75 mm, the last 42 mm straight; braced, the string lies along those tips'
##     bellies in a groove; it ends in a served loop seated in nocks on each tip's edges;
##   - the stonebow's pusher: the string runs under the blade, between the lower barrel and
##     two flat rails, and a steel pusher clamped on its centre serving reaches up between
##     the rails to hold the blade's rear edge on a shelf; two brass pads on the riser hold
##     its front; the blade flies over the riser, pockets and limbs (all below its plane);
##   - a 260 mm saw blade: 30 mm bore, 24 carbide-tipped teeth brazed into seats in hooked
##     tooth faces, 3.2 mm kerf on a 2.4 mm plate, 9.7 mm gullets, four expansion slots, a
##     riveted stabiliser collar.
##
## Key dimensions (mm): 824 long (stirrup tread to butt pad), about 560 wide cocked, 210
## tall; string plane y 0, rails' top y 18, blade plane y 30; power stroke 288 (brace z
## -346 to the latch -58); foregrip 37 x 55 with finger guards 96 across, 2.3 under the string.
##
## Moving parts (each its own mesh, origin at its real pivot; gun root space, m):
##   "mag" / "blade"   the sawblade, origin at its centre (0, 0.030, -0.200), meta "size":
##                     spins about its own Y; fired / reloaded whole.
##   "limb_r"/"limb_l" pivot (+-0.046, 0, -0.398) at the pocket's fulcrum: turn about Y to
##                     flex; braced the right limb is at +LIMB_REST (tip forward), the left
##                     at -LIMB_REST; cocked both at 0. Each carries its string loop.
##   "cable_r"/"cable_l"  straight string segments, origin where the string leaves each loop
##                     (TIP_R, mirrored; it moves with its limb), local -Z toward the nock,
##                     scaled along Z to the distance (aim_cable()).
##   "nock"            the pusher on the string's centre, origin at the string's centre:
##                     slides along Z from NOCK_Z (cocked, in the latch) to the brace line.
##   "latch"           the latch claws, pivot on their cross pin (0, 0.006, -0.036): turn
##                     about X, claws down: 0 holding the string, LATCH_DROP released (the
##                     watcher drops them on the shot and closes them when the string is
##                     drawn back into them). The rig's "bolt" is an empty Node3D at
##                     (0, 0, -0.05): a crossbow has no recoiling part, so its kick moves
##                     nothing visible.
##   "adf"             the anti-dry-fire feeler, pivot (0.016, 0.034, -0.046): turns about
##                     X; 0 resting on the blade, ADF_DROP with no blade (its tail then
##                     blocks the latch).
##   "clip"            the blade retainer spring, pivot (0, 0.045, -0.040): turns about X;
##                     CLIP_OPEN lifts its roller off the blade.
##   "trigger"         pivot (0, -0.020, -0.006): turns about X; TRIGGER_PULL at the break.
##   "stirrup"         pivot (0, -0.030, -0.424): turns about X (folds up +, down -).
##   "fsight"          the front sight post, pivot on its hinge pin (0, 0.0185, -0.400):
##                     turns about X, FSIGHT_FOLD (top forward) lies it flat on the nose;
##                     the leaving blade knocks it down and its spring stands it back up.
##   "cable_m"         a third string segment, hidden: the reload's hand draw shows it as the
##                     string's middle held straight between the two hands.
## set_draw(m, k) puts the limbs, string and pusher at draw k (1 cocked, 0 braced). Unless
## the root has meta "manual_draw" (set by scripts/reloads/sawbow.gd while it runs), a watcher
## on the root does it by itself: the string snaps to brace when the blade leaves (the shot)
## and is drawn back while a blade is on, or stays in the latch while the root's meta
## "sawbow_cocked" is set (a reload cut off after its latch beat; the shot clears it); the
## retainer drops to CLIP_EMPTY and the feeler to ADF_DROP with no blade. "sawbow_quiet" (set by
## the reload's reset for one frame) says a blade vanishing now was taken off, not shot.
##
## The contract: rails' top y 0.018, blade node at (0, 0.03, -0.2), prod front z -0.43, butt
## pad z +0.3125; trigger face (0, -0.033, 0); right hand (0, -0.075, 0.045); muzzle
## (0, 0.03, -0.42), eject (0, 0.03, -0.2), stock mount (0, -0.06, 0.28), bolt (0, 0, -0.05)
## (an empty, see "latch"). Changed from the old box builder: the left hand from (-0.02,
## -0.035, -0.28) to lh_pos (-0.02, -0.048, -0.28), under the deeper foregrip (the "cradle"
## hold puts the fist from the foregrip's underside anyway); the grip mount from (0, -0.025,
## -0.3) to (0, -0.059, -0.3), the foregrip's underside.
const WM = preload("res://scripts/weapon_models.gd")

const P_BLADE := Vector3(0.0, 0.03, -0.2)
const P_LIMB_R := Vector3(0.046, 0.0, -0.398)
const P_LIMB_L := Vector3(-0.046, 0.0, -0.398)
const TIP_R := Vector3(0.26045, 0.0, -0.31574)     # where the string leaves the cocked right limb's loop (sawbow.py --tips)
const P_LATCH := Vector3(0.0, 0.006, -0.036)       # the latch claws' cross pin
const P_BOLT := Vector3(0.0, 0.0, -0.05)           # the rig's (empty) bolt node, where the old latch was
const P_ADF := Vector3(0.016, 0.034, -0.046)
const P_CLIP := Vector3(0.0, 0.045, -0.040)
const P_TRIG := Vector3(0.0, -0.020, -0.006)
const P_STIR := Vector3(0.0, -0.030, -0.424)
const P_FSIGHT := Vector3(0.0, 0.0185, -0.400)
const RH := Vector3(0.0, -0.075, 0.045)
const NOCK_Z := -0.058          # the string's centre in the latch
const BRACE_Z := -0.3456        # the string's line at brace (along the tips' bellies, against the stoppers)

const LIMB_REST := 0.136        # rad about Y: the limbs braced (the right one +, the left -)
const ADF_DROP := -0.12         # rad about X: the feeler with no blade under it
const CLIP_OPEN := 0.55         # rad about X: the retainer lifted off the blade
const CLIP_EMPTY := -0.045      # rad about X: the retainer with no blade, down on its stop (the roller's centre
                                # still above the blade's top face, so a blade slid back rides it up)
const TRIGGER_PULL := -0.25     # rad about X: the trigger at the break
const STIRRUP_FOLD := 1.2       # rad about X: the stirrup folded up
const LATCH_DROP := -0.17       # rad about X: the claws dropped, the string free
const FSIGHT_FOLD := -1.75      # rad about X: the front sight post knocked flat forward

static var glb_path := "res://assets/models/sawbow.glb"
static var lh_pos := Vector3(-0.02, -0.048, -0.28)      # the support hand's spot
static var _mats: Dictionary = {}

## The blade's finish by the gun's bullet tier (weapon_rig.gd TIERS: LEAD .. URANIUM), for the
## blade on the gun (first person, its reload and a teammate's, wear_tier()) and the flying one
## (scripts/sawblade.gd): [tint, shine, rough, sheen, emission]. Lead is the plain saw steel;
## copper, steel and silver are plated in their metal (as their casings and impact sparks are);
## gold is gilded; diamond bright white-blue (wear_tier glints it); uranium dark depleted metal,
## green-hot (it throbs), as its black slugs with their sickly glow.
const TIER_LOOK := [
	[Color(1.1, 1.1, 1.14), 0.85, 0.24, 0.4, Color(0.0, 0.0, 0.0)],          # LEAD (the model's own)
	[Color(1.35, 0.78, 0.5), 0.8, 0.3, 0.36, Color(0.0, 0.0, 0.0)],          # COPPER
	[Color(1.0, 1.08, 1.22), 0.85, 0.26, 0.42, Color(0.0, 0.0, 0.0)],        # STEEL: blued grey
	[Color(1.42, 1.44, 1.5), 0.95, 0.18, 0.55, Color(0.05, 0.05, 0.06)],     # SILVER
	[Color(1.85, 1.3, 0.45), 1.0, 0.16, 0.6, Color(0.16, 0.09, 0.0)],         # GOLD: gilded
	[Color(1.5, 1.6, 1.75), 1.0, 0.1, 0.7, Color(0.28, 0.48, 0.6)],          # DIAMOND
	[Color(0.32, 0.5, 0.34), 0.7, 0.3, 0.3, Color(0.05, 0.36, 0.08)],         # URANIUM: dark, green-hot
]
static var _tier_mats: Dictionary = {}     # "<base material id>|<tier>" -> that blade finish

var _m: Dictionary = {}
var _draw := 1.0
var _loaded := true
var _fs := 0.0


## Another finish for one of the baked parts: its material copied with other shader settings.
static func _finish(parts: Dictionary, name: String, tint: Color, shine: float, rough: float, sheen: float) -> ShaderMaterial:
	var key := glb_path + name
	if not _mats.has(key):
		var m: ShaderMaterial = (parts[name][1] as ShaderMaterial).duplicate()
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("shine", shine)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("sheen", sheen)
		_mats[key] = m
	return _mats[key]


static func _part(parent: Node3D, parts: Dictionary, name: String, pos: Vector3, fin: Array = []) -> Node3D:
	var n := WM.node(parent, pos)
	var mi := WM._baked(n, parts, name)
	if fin.size() == 4:
		mi.material_override = _finish(parts, name, fin[0], fin[1], fin[2], fin[3])
	return n


## A string segment from `a` to `b` (gun root space): the mesh runs one metre down its own -Z.
static func aim_cable(c: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := maxf(d.length(), 0.001)
	var up := Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT
	c.transform = Transform3D(Basis.looking_at(d / l, up).scaled_local(Vector3(1.0, 1.0, l)), a)


## The limbs, the string and its pusher at draw k (1 cocked in the latch, 0 braced).
static func set_draw(m: Dictionary, k: float) -> void:
	var lr: Node3D = m["limb_r"]
	var ll: Node3D = m["limb_l"]
	lr.rotation.y = LIMB_REST * (1.0 - k)
	ll.rotation.y = -LIMB_REST * (1.0 - k)
	var tr: Vector3 = lr.transform * (TIP_R - P_LIMB_R)
	var tl: Vector3 = ll.transform * (Vector3(-TIP_R.x, TIP_R.y, TIP_R.z) - P_LIMB_L)
	var nz := lerpf(0.5 * (tr.z + tl.z), NOCK_Z, k)
	var nock := Vector3(0.0, 0.0, nz)
	(m["nock"] as Node3D).position = nock
	aim_cable(m["cable_r"], tr, nock)
	aim_cable(m["cable_l"], tl, nock)


## The blade on gun model m in tier `tier`'s finish (TIER_LOOK). Called every frame by the rig
## for the gun in your hands and by a teammate's avatar: the material changes only when the tier
## does (the bench, a sacrifice); a diamond blade glints and a uranium one throbs while it's held.
## Its own material is kept (meta "base_mat"): the viewmodel's copy, or the third-person one.
static func wear_tier(m: Dictionary, tier: int) -> void:
	var blade = m.get("blade")
	if blade == null or not is_instance_valid(blade):
		return
	var bn: Node3D = blade
	tier = clampi(tier, 0, TIER_LOOK.size() - 1)
	var mi: MeshInstance3D = bn.get_meta("blade_mi") if bn.has_meta("blade_mi") else null
	if mi == null:
		for c in bn.get_children():
			if c is MeshInstance3D:
				mi = c
				break
		if mi == null:
			return
		bn.set_meta("blade_mi", mi)
		bn.set_meta("base_mat", mi.material_override)
		bn.set_meta("tier", 0)
	var base: Material = bn.get_meta("base_mat")
	if int(bn.get_meta("tier")) != tier:
		bn.set_meta("tier", tier)
		mi.material_override = base if tier == 0 or not (base is ShaderMaterial) else _tier_mat(base, tier)
	if (tier == 5 or tier == 6) and mi.material_override is ShaderMaterial:
		var t := Time.get_ticks_msec() * 0.001
		var em: Color = TIER_LOOK[tier][4]
		var k: float
		if tier == 5:
			# glints: now and then a hard white flash runs over the facets
			k = 0.7 + 2.6 * pow(maxf(sin(t * 6.1) * sin(t * 2.3 + 1.0), 0.0), 6.0)
		else:
			k = 0.85 + 0.25 * sin(t * 5.0) + 0.1 * sin(t * 13.0)          # the radiation pool's throb
		(mi.material_override as ShaderMaterial).set_shader_parameter("emission", Color(em.r * k, em.g * k, em.b * k))


static func _tier_mat(base: Material, tier: int) -> ShaderMaterial:
	var key := "%d|%d" % [base.get_instance_id(), tier]
	if not _tier_mats.has(key):
		var m: ShaderMaterial = (base as ShaderMaterial).duplicate()
		var lk: Array = TIER_LOOK[tier]
		m.set_shader_parameter("tint", lk[0])
		m.set_shader_parameter("shine", lk[1])
		m.set_shader_parameter("rough", lk[2])
		m.set_shader_parameter("sheen", lk[3])
		m.set_shader_parameter("emission", lk[4])
		_tier_mats[key] = m
	return _tier_mats[key]


static func build(parent: Node3D, with_arms: bool, fs: float) -> Dictionary:
	# black hard-anodized aluminium: riser, barrel, rails, trigger box (the steel guard and pulleys baked in it)
	var parts := WM._glb(glb_path, Color(1.0, 1.0, 1.05), 0.36, 0.52, 0.12)
	var root := WM.node(parent, Vector3.ZERO)
	WM._baked(root, parts, "sawbow_body")
	var wd := WM._baked(root, parts, "sawbow_stock")                  # oiled walnut
	wd.material_override = _finish(parts, "sawbow_stock", Color(1.1, 1.05, 1.0), 0.2, 0.62, 0.04)
	var po := WM._baked(root, parts, "sawbow_poly")                   # polymer and rubber: dull
	po.material_override = _finish(parts, "sawbow_poly", Color(1.25, 1.25, 1.25), 0.12, 0.82, 0.03)
	var blued := [Color(1.1, 1.1, 1.15), 0.55, 0.38, 0.22]
	var bright := [Color(1.05, 1.05, 1.08), 0.7, 0.3, 0.3]
	# the sawblade (the "mag"): spins about its own Y; the reload takes it off and seats a new one
	var blade := _part(root, parts, "sawbow_blade", P_BLADE, [Color(1.1, 1.1, 1.14), 0.85, 0.24, 0.4])
	blade.set_meta("size", Vector3(0.26, 0.0064, 0.26))
	# the limbs (each with its string loop): each turns about Y at its pocket's fulcrum to flex (LIMB_REST braced)
	var limb_r := _part(root, parts, "sawbow_limb_r", P_LIMB_R, blued)
	var limb_l := _part(root, parts, "sawbow_limb_l", P_LIMB_L, blued)
	# the string: two straight segments from where it leaves each loop to the pusher (aim_cable / set_draw)
	var cable_r := _part(root, parts, "sawbow_cable", Vector3.ZERO, [Color(1.2, 1.2, 1.2), 0.08, 0.85, 0.02])
	var cable_l := _part(root, parts, "sawbow_cable", Vector3.ZERO, [Color(1.2, 1.2, 1.2), 0.08, 0.85, 0.02])
	# the string's middle, straight between two hands drawing it (shown only by the reload's hand draw)
	var cable_m := _part(root, parts, "sawbow_cable", Vector3.ZERO, [Color(1.2, 1.2, 1.2), 0.08, 0.85, 0.02])
	cable_m.visible = false
	# the pusher on the string's centre serving: slides along Z with the string
	var nock := _part(root, parts, "sawbow_nock", Vector3(0.0, 0.0, NOCK_Z), bright)
	# the latch claws: turn about X on their cross pin (LATCH_DROP, claws down, lets the string go)
	var latch := _part(root, parts, "sawbow_latch", P_LATCH, bright)
	# the anti-dry-fire feeler, the blade retainer, the trigger, the stirrup, the front sight: each turns about X
	var adf := _part(root, parts, "sawbow_adf", P_ADF, blued)
	var clip := _part(root, parts, "sawbow_clip", P_CLIP, blued)
	var trig := _part(root, parts, "sawbow_trigger", P_TRIG, blued)
	var stir := _part(root, parts, "sawbow_stirrup", P_STIR, blued)
	var fsight := _part(root, parts, "sawbow_fsight", P_FSIGHT, blued)
	var extra := {"blade": blade, "limb_r": limb_r, "limb_l": limb_l, "cable_r": cable_r, "cable_l": cable_l, "cable_m": cable_m, "nock": nock,
		"latch": latch, "adf": adf, "clip": clip, "trigger": trig, "stirrup": stir, "fsight": fsight,
		"limb_rest": LIMB_REST, "adf_drop": ADF_DROP, "clip_open": CLIP_OPEN, "clip_empty": CLIP_EMPTY, "trigger_pull": TRIGGER_PULL,
		"stirrup_fold": STIRRUP_FOLD, "latch_drop": LATCH_DROP, "fsight_fold": FSIGHT_FOLD, "nock_z": NOCK_Z, "brace_z": BRACE_Z}
	set_draw(extra, 1.0)
	# the watcher: the string snaps forward when the blade leaves and is drawn back with one on
	var w = load("res://scripts/guns/sawbow.gd").new()
	w.name = "draw"
	w.set("_m", extra)
	root.add_child(w)
	# its own lowered and sprint carries (weapon_rig POSE): the long stock held nearly level and not
	# rolled (the shared pose's roll brings the right sleeve down into the stock)
	root.set_meta("lowered_r", Vector3(-0.25, 0.3, -0.08))
	root.set_meta("lowered_p", Vector3(0.02, -0.25, 0.08))
	root.set_meta("sprint_r", Vector3(-0.1, 0.5, 0.0))
	root.set_meta("trigger", Vector3(0.0, -0.033, 0.0))          # the trigger blade's face (the index finger's pad)
	# the shooting hand's hold solved for this thumbhole grip (weapon_models arms()): the palm a touch further
	# out and back on the grip, its thumb through the thumbhole onto the stock's left side
	root.set_meta("rh_palm", {"knuckle": Vector3(0.05017, -0.06668, 0.00644), "n": Vector3(-1.0, -0.16476, -0.06219),
		"along": Vector3(0.0, -0.05301, -0.99859), "fore": Vector3(-0.33837, 0.17914, -1.0)})
	root.set_meta("rh_thumb", Vector3(-0.02822, -0.06851, 0.10433))
	var lh: Node3D = WM.hands(with_arms, root, RH, lh_pos)
	extra["lh"] = lh
	# the bolt: an empty where the latch's claws are (the rig slides it back on a shot; nothing on a crossbow recoils)
	var bolt := WM.node(root, P_BOLT)
	bolt.name = "bolt"
	return WM._result(root, bolt, WM.node(root, Vector3(0, 0.03, -0.42)), WM.node(root, Vector3(0, 0.03, -0.2)), blade, fs,
		Vector3(0, -0.059, -0.3), Vector3(0, -0.06, 0.28), extra)


## The contact grids the rig samples on worker threads as the gun is built (weapon_rig
## _start_grids, for scripts/reloads/sawbow.gd's _clear_hand): any still unclaimed when the gun
## leaves the tree (the game quitting before a reload has used them, or a body grid sampled for a
## set of parts no reload asks for) is waited for and kept, so no worker task outlives the scripts
## (an unclaimed task's callable freed at engine shutdown aborts the game on quit).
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


func _process(delta: float) -> void:
	if _m.is_empty():
		return
	var root := get_parent()
	if root == null:
		return
	var loaded: bool = (_m["blade"] as Node3D).visible
	# "sawbow_quiet": the reload has just put its parts back (scripts/reloads/sawbow.gd): a blade
	# that vanishes now was taken off by that, not shot
	var quiet: bool = root.get_meta("sawbow_quiet", false)
	root.set_meta("sawbow_quiet", false)
	if _loaded and not loaded and not quiet:
		_fs = 0.3                   # the blade has just gone: it knocks the front sight down on its way out
		root.set_meta("sawbow_cocked", false)    # and the string went with it
	_loaded = loaded
	var fsn: Node3D = _m["fsight"]
	if _fs > 0.0:
		_fs = maxf(_fs - delta, 0.0)
		var t := 0.3 - _fs          # flat at once, then the spring stands it up over a quarter second
		fsn.rotation.x = FSIGHT_FOLD * (1.0 - smoothstep(0.04, 0.28, t))
	else:
		fsn.rotation.x = 0.0
	if root.get_meta("manual_draw", false):
		return
	# "sawbow_cocked": the reload drew the string into the latch before it was cut off: it stays there
	var target := 1.0 if (loaded or root.get_meta("sawbow_cocked", false)) else 0.0
	if not is_equal_approx(_draw, target):
		# the shot: the string flies home in a few hundredths; the cocking: drawn back in a third of a second
		_draw = move_toward(_draw, target, delta * (3.0 if target > _draw else 40.0))
		set_draw(_m, _draw)
	# the latch: dropped as soon as the shot goes (or with the string forward), shut when the string is back in it
	var la: Node3D = _m["latch"]
	la.rotation.x = 0.0 if _draw > 0.985 else LATCH_DROP
	var adf: Node3D = _m["adf"]
	adf.rotation.x = move_toward(adf.rotation.x, 0.0 if loaded else ADF_DROP, delta * 4.0)
	# the blade retainer: on the blade's face, or down on its stop with no blade
	var clip: Node3D = _m["clip"]
	clip.rotation.x = move_toward(clip.rotation.x, 0.0 if loaded else CLIP_EMPTY, delta * 2.0)
