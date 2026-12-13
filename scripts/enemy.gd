extends CharacterBody3D
## Zombie. A low-poly PS1-style body (tapered limbs, knees, elbows, a hinged
## jaw, clawed hands) driven by procedural animation. Every joint sits on a
## spring, so each bullet visibly shoves the part it hits. Forearms can be shot
## off. Dies into a physics ragdoll.

signal died(enemy)

const Ragdoll = preload("res://scripts/ragdoll.gd")
const ShadeBrain = preload("res://scripts/shade.gd")
const LichBrain = preload("res://scripts/lich.gd")   # --- lich
const ManPigBrain = preload("res://scripts/manpig.gd")   # --- manpig
const Sculpt = preload("res://scripts/zsculpt.gd")
const ZMesh = preload("res://scripts/zmesh.gd")
const MESH_TYPES := {"walker": 1.0, "runner": 0.85, "brute": 1.25, "shade": 0.82}   # body types with a sculpted skinned mesh (and their bulk)

var etype := "walker"
var s := 1.0
var max_hp := 100.0
var hp := 100.0
var speed := 1.8
var damage := 22.0
var struct_damage := 30.0
var attack_range := 1.55
var dead := false
var rising := 1.0

var model: Node3D
var pivots := {}        # part name -> Node3D
var part_meshes := {}   # part name -> Array of MeshInstance3D
var part_center := {}   # part name -> local centre offset (for hit detection)
var springs := {}       # part name -> its spring's index in the arrays below (packed: a
var _sp_node: Array[Node3D] = []        # Dictionary per spring cost ~20 us an animation step)
var _sp_off := PackedVector3Array()     # how far the spring has the pivot knocked off its pose
var _sp_vel := PackedVector3Array()
var _sp_k := PackedFloat64Array()       # stiffness
var _sp_c := PackedFloat64Array()       # damping
var all_meshes: Array[MeshInstance3D] = []
var severed := {}
var jaw: Node3D
var skel: Skeleton3D               # the skinned body (mesh types only)
var body_mi: MeshInstance3D
var shadow_mi: MeshInstance3D      # what draws the body's shadow (_shadow_stand_in), if anything does
var bone_nodes: Array = []         # the pivot (or jaw) each bone follows
var head_off := Vector3(0, -0.07, -0.032)   # (the Shade's x-ray skull is drawn this far from the head pivot)
var cloth_mis: Array = []
var showpiece := false             # the menu corpse: bare-chested, wound in wire, spikes in the body (not the skull)          # the skinned clothes
## What the dead are wearing (the meshes: tools/zbuild/mh_build.py; the fabrics:
## tools/zbuild/patterns.py). Nothing bright: everything's been out in the weather
## a long time. Some garments are two meshes worn together (a coat and its tails).
const COMPANION := {"coat": "coat_tails", "gown": "gown_tails", "coveralls": "coveralls_legs"}
## every garment mesh (prewarmed and cached up front)
const ITEMS := ["tank", "tee", "longsleeve", "shirt", "sweater", "hoodie", "flannel", "jacket", "coat", "coat_tails",
	"puffer", "vest", "hivis", "gown", "gown_tails", "coveralls", "coveralls_legs", "overalls", "pants", "pants_torn",
	"shorts", "shoes", "boots", "beanie", "cap", "scarf", "belt", "gloves", "bandage"]
## The colours each fabric comes in, muted (multiplied into the fabric's own: the ones
## that take a colour are painted pale, the patterned ones carry theirs and are only
## faded or dirtied a little).
const C_AS_IS := [Color(1, 1, 1), Color(0.86, 0.85, 0.83), Color(0.94, 0.9, 0.84)]
const C_DARK := [Color(0.24, 0.24, 0.25), Color(0.18, 0.18, 0.2), Color(0.3, 0.28, 0.26)]
const C_EARTH := [Color(0.5, 0.42, 0.31), Color(0.4, 0.35, 0.27), Color(0.38, 0.4, 0.28), Color(0.55, 0.5, 0.4)]
const C_DULL := [Color(0.48, 0.5, 0.52), Color(0.35, 0.39, 0.46), Color(0.46, 0.31, 0.3), Color(0.4, 0.45, 0.36), Color(0.57, 0.54, 0.48), Color(0.52, 0.44, 0.27)]
const C_NAVY := [Color(0.23, 0.27, 0.37), Color(0.28, 0.31, 0.39)]
const C_WORK := [Color(0.27, 0.32, 0.44), Color(0.33, 0.34, 0.34), Color(0.41, 0.42, 0.32), Color(0.58, 0.43, 0.28), Color(0.54, 0.52, 0.43)]
const C_SCRUB := [Color(0.39, 0.56, 0.57), Color(0.28, 0.33, 0.46), Color(0.5, 0.28, 0.32), Color(0.51, 0.53, 0.54), Color(0.46, 0.53, 0.43)]
const C_SHIRT := [Color(0.76, 0.75, 0.71), Color(0.64, 0.7, 0.78), Color(0.68, 0.68, 0.68), Color(0.74, 0.69, 0.6)]
const C_LEATHER := [Color(1, 1, 1), Color(0.66, 0.62, 0.6), Color(0.45, 0.45, 0.47)]
const C_PANTS := [Color(0.3, 0.35, 0.46), Color(0.28, 0.32, 0.42), Color(0.46, 0.42, 0.32), Color(0.24, 0.24, 0.26), Color(0.36, 0.3, 0.24)]
static var FAB_COLS := {
	"cloth": C_PANTS, "cloth_denim": C_AS_IS, "cloth_rib": C_AS_IS, "cloth_fleece": C_DULL + C_DARK,
	"cloth_canvas": [Color(0.78, 0.74, 0.68)] + C_EARTH, "cloth_hivis": [Color(0.9, 0.9, 0.9), Color(0.85, 0.68, 0.55)], "cloth_gown": [Color(0.8, 0.8, 0.8), Color(0.72, 0.74, 0.76)],
	"cloth_plaid_red": C_AS_IS, "cloth_plaid_green": C_AS_IS, "cloth_plaid_blue": C_AS_IS, "cloth_plaid_brown": C_AS_IS,
	"cloth_jersey": C_DULL + C_DARK + C_EARTH + C_NAVY, "cloth_jersey_stripe": C_AS_IS, "cloth_jersey_print": C_DULL + C_DARK + C_EARTH,
	"cloth_thermal": C_DULL + C_EARTH, "cloth_oxford": C_SHIRT, "cloth_oxford_tie": C_SHIRT,
	"cloth_uniform": C_NAVY + C_DARK + [Color(0.52, 0.48, 0.39), Color(0.46, 0.48, 0.5)],
	"cloth_suiting": C_DARK + C_NAVY + [Color(0.44, 0.38, 0.31)], "cloth_tweed": [Color(0.8, 0.78, 0.74)] + C_EARTH,
	"cloth_cable": C_DULL + C_EARTH + C_NAVY, "cloth_wool": C_DARK + C_DULL + C_EARTH + C_NAVY,
	"cloth_quilted": C_DARK + C_NAVY + C_DULL + [Color(0.42, 0.44, 0.31)], "cloth_leather": C_LEATHER,
	"cloth_corduroy": [Color(0.86, 0.84, 0.8)] + C_EARTH, "cloth_workwear": C_WORK, "cloth_scrubs": C_SCRUB,
	"cloth_track": C_DARK + C_NAVY + [Color(0.44, 0.25, 0.25), Color(0.34, 0.38, 0.31)], "cloth_gauze": C_AS_IS,
	"cloth_belt": C_LEATHER, "cloth_cap": C_DULL + C_DARK + C_NAVY + C_EARTH, "cloth_boots": C_LEATHER, "cloth_fatigue": C_AS_IS,
}
const PLAIDS := ["cloth_plaid_red", "cloth_plaid_green", "cloth_plaid_blue", "cloth_plaid_brown"]
const TEES := ["cloth_jersey", "cloth_jersey", "cloth_jersey_stripe", "cloth_jersey_print"]
## Who they were, by kind of dead (weights). Each dresses its own way (_outfit()).
const ARCH := {
	"walker": {"casual": 0.2, "office": 0.1, "labour": 0.12, "patient": 0.06, "medic": 0.04, "guard": 0.05, "soldier": 0.04,
		"winter": 0.12, "jogger": 0.03, "vagrant": 0.08, "farmer": 0.06, "biker": 0.03, "elderly": 0.05, "bare": 0.05},
	"runner": {"casual": 0.24, "office": 0.05, "labour": 0.05, "patient": 0.1, "medic": 0.06, "guard": 0.04, "soldier": 0.05,
		"winter": 0.08, "jogger": 0.2, "vagrant": 0.03, "biker": 0.04, "bare": 0.06},
	"brute": {"casual": 0.1, "labour": 0.3, "guard": 0.1, "soldier": 0.08, "winter": 0.08, "vagrant": 0.06, "farmer": 0.1,
		"biker": 0.08, "bare": 0.14},
}
var cloth_blood := 0.0              # how bloodied its clothes are (the fabrics' blood maps)
# its face, ruined its own way (_face()): amounts for the skin shader's face masks
# (face_a: nose, lips, jaw torn off, scalp; face_b: left eye, right eye, left cheek, right ear),
# and the jaw: 0 whole, 1 broken (dislocated, hanging, swinging loose), 2 torn off
var face_a := Vector4.ZERO
var face_b := Vector4.ZERO
var jaw_mode := 0
var jaw_off := Vector3.ZERO
var jaw_shift := Vector3.ZERO
var jaw_rest := Vector3.ZERO
var _js := 0.0
var _jsv := 0.0
var _jh_prev := 0.0
var _dangle: Node3D = null          # what hangs from a torn-off jaw (kept hanging straight down)
const JAW_SINK := Vector3(0.0, -0.06, -0.006)   # where a torn-off jaw's flesh is drawn in to (from its pivot)
var _fit: Array = []                # (the outfit being put together)


func _pick(w: Dictionary) -> String:
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var r := rng.randf() * tot
	for k in w:
		r -= float(w[k])
		if r <= 0.0:
			return k
	return w.keys()[0]


## Put on one garment in one of these fabrics, in a colour that fabric comes in (or the
## colour given: a suit's jacket and trousers match); returns the colour and fabric.
func _put(item: String, fabs: Array, tint: Variant = null) -> Array:
	var fab: String = fabs[rng.randi() % fabs.size()]
	var cols: Array = FAB_COLS.get(fab, C_AS_IS)
	var c: Color = tint if tint != null else cols[rng.randi() % cols.size()]
	c *= Color(rng.randf_range(0.88, 1.05), rng.randf_range(0.88, 1.05), rng.randf_range(0.88, 1.05))
	_fit.append([item, c, fab])
	if COMPANION.has(item):
		_fit.append([COMPANION[item], c, fab])
	return [c, fab]


## Something on the legs: trousers, often torn off at the knee, or shorts.
func _legs(fabs: Array, shorts_p: float, torn_p: float) -> void:
	var r := rng.randf()
	if r < shorts_p:
		_put("shorts", fabs)
	elif r < shorts_p + torn_p:
		_put("pants_torn", fabs)
	else:
		_put("pants", fabs)


## Shoes, boots or bare feet.
func _feet(shoes_p: float, boots_p: float) -> void:
	var r := rng.randf()
	if r < boots_p:
		_put("boots", ["cloth_boots", "cloth_leather"])
	elif r < boots_p + shoes_p:
		_put("shoes", ["cloth_boots", "cloth_leather", "cloth"])


## A hat, a scarf, gloves, a belt (if it has trousers to hold up).
func _extras(cap_p: float, beanie_p: float, scarf_p: float, gloves_p: float, belt_p: float) -> void:
	var h := rng.randf()
	if h < cap_p:
		_put("cap", ["cloth_cap"])
	elif h < cap_p + beanie_p:
		_put("beanie", ["cloth_wool"])
	if rng.randf() < scarf_p:
		_put("scarf", ["cloth_wool", "cloth_wool", "cloth_plaid_red", "cloth_plaid_blue"])
	if rng.randf() < gloves_p:
		_put("gloves", ["cloth_leather", "cloth_wool"])
	var trousers := false
	for f in _fit:
		trousers = trousers or f[0] in ["pants", "pants_torn", "shorts"]
	if trousers and rng.randf() < belt_p:
		_put("belt", ["cloth_belt"])


## A whole outfit: who it was when it happened (a walker in jeans and a hoodie, a
## clerk in a shirt and tie, a miner in coveralls, a patient in a gown, a nurse in
## scrubs, a guard, a soldier, someone wrapped up for the cold, a jogger, a vagrant
## in all his layers, a farmer, a biker, an old man in a cardigan, a bare-chested
## brute), layered in order (base, then a mid layer, then an outer one), with
## shoes or boots or bare feet, a hat, a scarf, gloves, a belt, and a few field
## dressings on the odd one. Every garment comes in a fabric and a muted colour.
func _outfit() -> Array:
	_fit = []
	if showpiece:
		_put("pants_torn", ["cloth", "cloth_denim"])
		return _fit
	var a := _pick(ARCH[etype])
	match a:
		"casual":
			var r := rng.randf()
			if r < 0.5:
				_put("tee", TEES)
			elif r < 0.74:
				_put("longsleeve", ["cloth_jersey", "cloth_thermal"])
			elif r < 0.87:
				_put("tank", ["cloth_rib"])
			else:
				_put("shirt", PLAIDS)
			var o := rng.randf()
			if o < 0.22:
				_put("hoodie", ["cloth_fleece"])
			elif o < 0.42:
				_put("flannel", PLAIDS)
			elif o < 0.55:
				_put("jacket", ["cloth_denim", "cloth_canvas", "cloth_corduroy", "cloth_leather"])
			_legs(["cloth_denim", "cloth_denim", "cloth_corduroy", "cloth"], 0.12, 0.25)
			_feet(0.65, 0.12)
			_extras(0.14, 0.06, 0.0, 0.0, 0.35)
		"office":
			_put("shirt", ["cloth_oxford", "cloth_oxford_tie"])
			if rng.randf() < 0.5:
				var suit := _put("jacket", ["cloth_suiting"])
				_put("pants", [suit[1]], suit[0])
			else:
				_put("pants", ["cloth_suiting", "cloth"])
			_feet(0.9, 0.0)
			_extras(0.0, 0.0, 0.05, 0.0, 0.7)
		"labour":
			var r := rng.randf()
			if r < 0.4:
				_put("coveralls", ["cloth_workwear"])
				var o := rng.randf()
				if o < 0.25:
					_put("vest", ["cloth_quilted"])
				elif o < 0.45:
					_put("hivis", ["cloth_hivis"])
			elif r < 0.7:
				_put(["tee", "tank", "longsleeve"][rng.randi() % 3], ["cloth_jersey", "cloth_rib", "cloth_thermal"])
				_put("overalls", ["cloth_denim", "cloth_workwear"])
			else:
				_put(["tee", "longsleeve", "shirt"][rng.randi() % 3], ["cloth_jersey", "cloth_thermal"] if rng.randf() < 0.6 else PLAIDS)
				_legs(["cloth_workwear", "cloth_canvas", "cloth_denim"], 0.0, 0.2)
				var o := rng.randf()
				if o < 0.35:
					_put("hivis", ["cloth_hivis"])
				elif o < 0.6:
					_put("jacket", ["cloth_canvas", "cloth_workwear"])
				elif o < 0.75:
					_put("vest", ["cloth_quilted"])
			_feet(0.12, 0.85)
			_extras(0.15, 0.3, 0.0, 0.35, 0.4)
		"patient":
			_put("gown", ["cloth_gown"])
			_feet(0.25, 0.0)
			if rng.randf() < 0.4:
				_put("bandage", ["cloth_gauze"])
		"medic":
			var sc := _put("tee", ["cloth_scrubs"])
			_put("pants", ["cloth_scrubs"], sc[0])
			_feet(0.85, 0.0)
		"guard":
			var u := _put("shirt", ["cloth_uniform"])
			if rng.randf() < 0.6:
				_put("pants", ["cloth_uniform"], u[0])
			else:
				_put("pants", ["cloth_suiting", "cloth"])
			if rng.randf() < 0.25:
				_put("jacket", ["cloth_leather", "cloth_canvas"])
			_feet(0.4, 0.6)
			_extras(0.25, 0.0, 0.0, 0.1, 1.0)
		"soldier":
			if rng.randf() < 0.6:
				_put("tee", ["cloth_jersey"])
				_put("jacket", ["cloth_fatigue"])
			else:
				_put("longsleeve", ["cloth_fatigue"])
			_put("pants", ["cloth_fatigue"])
			_feet(0.0, 0.9)
			_extras(0.0, 0.15, 0.0, 0.15, 0.6)
		"winter":
			_put(["longsleeve", "tee", "longsleeve"][rng.randi() % 3], ["cloth_jersey", "cloth_thermal"])
			var o := rng.randf()
			if o < 0.45:
				if rng.randf() < 0.4:
					_put("sweater", ["cloth_cable"])
				_put("puffer", ["cloth_quilted"])
			elif o < 0.75:
				if rng.randf() < 0.5:
					_put("sweater", ["cloth_cable"])
				_put("coat", ["cloth_tweed", "cloth_suiting", "cloth_canvas", "cloth_leather"])
			else:
				_put("hoodie", ["cloth_fleece"])
				_put("vest", ["cloth_quilted"])
			_legs(["cloth_denim", "cloth", "cloth_corduroy"], 0.0, 0.15)
			_feet(0.4, 0.5)
			_extras(0.0, 0.45, 0.4, 0.35, 0.2)
		"jogger":
			var r := rng.randf()
			if r < 0.45:
				_put("tee", ["cloth_jersey", "cloth_jersey_print"])
			elif r < 0.7:
				_put("tank", ["cloth_rib"])
			else:
				_put("tee", ["cloth_jersey"])
				_put("jacket", ["cloth_track"])
			var t := rng.randf()
			if t < 0.5:
				_put("shorts", ["cloth_track", "cloth_fleece"])
			else:
				_put("pants", ["cloth_track", "cloth_fleece"])
			_feet(0.9, 0.0)
			_extras(0.12, 0.0, 0.0, 0.0, 0.0)
		"vagrant":
			_put("longsleeve", ["cloth_thermal", "cloth_jersey"])
			if rng.randf() < 0.6:
				_put("sweater", ["cloth_cable"])
			if rng.randf() < 0.5:
				_put("coat", ["cloth_tweed", "cloth_canvas"])
			else:
				_put("jacket", ["cloth_canvas", "cloth_corduroy"])
			_legs(["cloth", "cloth_denim", "cloth_corduroy"], 0.0, 0.6)
			_feet(0.5, 0.2)
			_extras(0.0, 0.5, 0.3, 0.4, 0.2)
		"farmer":
			if rng.randf() < 0.6:
				_put("shirt", PLAIDS)
			else:
				_put("tee", ["cloth_jersey"])
			if rng.randf() < 0.6:
				_put("overalls", ["cloth_denim"])
			else:
				_legs(["cloth_denim", "cloth_canvas"], 0.0, 0.15)
			_feet(0.15, 0.8)
			_extras(0.45, 0.0, 0.0, 0.1, 0.4)
		"biker":
			_put(["tee", "tank"][rng.randi() % 2], ["cloth_jersey", "cloth_jersey_print", "cloth_rib"])
			_put("jacket", ["cloth_leather"])
			_put("pants", ["cloth_denim"])
			_feet(0.1, 0.9)
			_extras(0.0, 0.1, 0.0, 0.35, 0.6)
		"elderly":
			_put("shirt", ["cloth_oxford"] + PLAIDS)
			if rng.randf() < 0.5:
				_put("sweater", ["cloth_cable"])
			_put("pants", ["cloth_corduroy", "cloth_suiting", "cloth"])
			_feet(0.9, 0.0)
			_extras(0.2, 0.0, 0.1, 0.0, 0.5)
		_:
			# bare-chested
			_legs(["cloth_denim", "cloth", "cloth_corduroy", "cloth_workwear"], 0.15, 0.5)
			_feet(0.4, 0.15)
			_extras(0.0, 0.0, 0.0, 0.0, 0.3)
	if a != "patient" and rng.randf() < 0.06:
		_put("bandage", ["cloth_gauze"])
	# how bloodied: most a little, some soaked (the sick and those who tended them, more)
	# (a few barely marked, a collar and some drips; most stained down the front; some soaked)
	cloth_blood = rng.randf_range(0.0, 0.16) if rng.randf() < 0.3 else rng.randf_range(0.15, 0.6) + rng.randf() * rng.randf() * 0.4
	cloth_blood = clampf(cloth_blood + (0.15 if a in ["patient", "medic"] else 0.0), 0.0, 0.95)
	return _fit


var agent: NavigationAgent3D
var col_shape: CollisionShape3D

var phase := 0.0
var stagger := 0.0
var slow_t := 0.0
var attack_cd := 0.0
var attacking := 0.0
var attack_target: Node = null
var hit_done := false
var block_t := 0.0
var attack_point := Vector3.INF     # where we're touching the fortification we're breaking
var probe_t := 0.0
## Smart ones (15%) path round player fortifications on their own navmesh
## (layer 2, which has the builds baked in) and only break through when there
## is no open way to the player at all.
var smart := false
var fortified := false              # the target is behind fortifications (no stalking then)
var fort_t := 0.0
var smart_fallback := 0.0
var repath := 0.0
var groan_t := 0.0
var pain_cd := 0.0
var mouth := 0.0
var flash_t := 0.0
var knock := Vector3.ZERO
var walk_v := Vector3.ZERO   # horizontal walking velocity, without knock
## Hits never shove a zombie further than about an arm's length (0.6 m): with
## knock decaying at 14 m/s^2 (10 when thrown down), 2.8 m/s covers ~0.3-0.4 m.
const KNOCK_MAX := 2.8
var time := 0.0
var limp := 0.0
var last_dir := Vector3.FORWARD
var los_cache := false
var los_t := 0.0
var _flash_on := false
var dangle := 0       # 0 none, -1 left arm hangs, 1 right arm hangs
var head_tilt := Vector3.ZERO   # a deranged, cocked head (per zombie)
var hunch_lean := 0.0           # how far it stoops forward
var attack_kind := "grab"       # which attack clip: grab, swipe or bite
var gait_name := ""             # its own gait clip (picked on its first step), and whether mirrored
var idle_name := "idle"
var mirror := false
var stride_k := 1.0
# what film and game zombies get right, layered on the clips (see _living_layer()):
# its own crooked posture, a broken cadence (a step that stalls, then a lurch to
# catch up), spasms, a gaze that wanders until it notices you and then snaps on,
# and arms that hang dead until it closes in to reach
var q_head := Vector3.ZERO
var q_chest := Vector3.ZERO
var q_arm := Vector2.ZERO           # (left, right) raise: one shoulder hangs lower
var cad := 1.0                      # pace multiplier (the host's movement reads it)
var hitch_t := 3.0
var hitch_left := 0.0
var spasm_t := 2.0
var gaze := Vector2.ZERO            # head yaw, tilt off the clip
var gaze_aim := Vector2.ZERO
var gaze_t := 0.0
var noticed := false
var reach := 0.0
# loose and floppy (rotted muscles, a dying brain): the head, spine and arms don't hold
# the clip's pose, they chase it on slack springs like dead weight, and the body's own
# footfalls, lurches and turns throw them about (see _flop())
# joints 0..5: head, chest, arm_l, arm_r, fore_l, fore_r (plain arrays: no lookups per frame)
var _fl_tgt := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _fl_cur := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _fl_vel := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _fl_live := false
var _arm_v_prev := Vector2.ZERO     # each upper arm's swing speed last frame (flings its forearm)
var looseness := 1.0                # how far gone its muscles are (per zombie)
var _ho_prev := Vector3.ZERO
var _hv_prev := Vector3.ZERO
var _bv_prev := Vector3.ZERO
var _pos_prev := Vector3.ZERO
var _yaw_prev := 0.0
var _yawv_prev := 0.0
# more of its crookedness: hips cocked, upper arms twisted round, an elbow bent the wrong way
var q_hips := 0.0
var q_arm_y := Vector2.ZERO
var q_fore := Vector2.ZERO
# rage: aimless and slack until it has you, then hunched, driven, clawing, in fits
var rage := 0.0
var rage_t := 2.0
var _pose: Dictionary = ZAnim.new_pose()   # (scratch poses for the clips, reused every frame)
var _p_walk: Dictionary = ZAnim.new_pose()
var _p_idle: Dictionary = ZAnim.new_pose()
var _p_tmp: Dictionary = ZAnim.new_pose()
var seed_f := 0.0
# networking: the host runs the real zombie, clients run "puppets" that follow snapshots
var net_id := 0
var puppet := false
var vis_seed := 0
var rng := RandomNumberGenerator.new()
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_speed := 0.0
var net_flags := 0
var _target_node: Node3D = null
var _target_t := 0.0
var shade: Node3D = null
var lich: Node3D = null   # --- lich: the Lich's brain (scripts/lich.gd), etype "lich" only
var manpig: Node3D = null   # --- manpig: the Man Pig's brain (scripts/manpig.gd), etype "manpig" only
# --- lesser (LESSER): the Lich's raised dead. A walker body (etype stays "walker": the shared
# meshes, clips and outfits) with `lesser` set: 30 % of a walker's health at the same wave, a
# little faster, weaker hits, paler (materials only: zmesh "skin_lesser", green "eyes_lesser",
# clothes greyed toward grave dust), fresh from the earth (no wire, chains or iron). It claws
# out in 1.0 s through a green-fire crack (scripts/lich_rise_fx.gd). The Lich steers it
# (lich_role / lich_goal / lich_hold, set by lich_plan.gd) and unbinds it when it dies (collapse).
const LesserLC = preload("res://scripts/lich_const.gd")
const LESSER_FX := "res://scripts/lich_rise_fx.gd"
const LESSER_UNBOUND := 32          # _die pop flag: its Lich is gone, the magic lets go (16 is "burnt", the flamer's)
const LESSER_TINT := Color(1.32, 1.38, 1.38)   # (over skin_lesser: lifted toward a cold grey-white; one shared material) (FIXER: was 1.2/1.25/1.24: 1.3-1.5x a walker's face, the spec asks 1.5-2)
const LESSER_DUST := Color(0.55, 0.53, 0.5)    # their clothes are pulled halfway to this
var lesser := false
var lich_owner: Node3D = null       # the Lich (its Enemy) that raised it; null: ownerless, a plain pale walker
var lich_role := ""                 # "intercept" | "cutoff" | "flank" | "behind" | ""
var lich_goal := Vector3.INF        # where the Lich sends it (INF: none, it hunts like a walker)
var lich_hold := false              # cutoff: wait at the goal until the target comes
var _hold_t := 0.0
var _hold_goal := Vector3.INF
var _hold_spent := false
var _unbinding := false
static var _lfx: Script = null
static var _lfx_ok := {}
static var _LLOG := OS.has_environment("GP_LICH")


## Over the network a lesser travels as "lesser" (setup_puppet maps it back).
func net_type() -> String:
	return "lesser" if lesser else etype


## Its Lich died (host): after `delay` it drops, unbound: no points, counted as a kill.
func collapse(delay: float) -> void:
	if dead or puppet or _unbinding or not is_inside_tree():
		return
	_unbinding = true
	get_tree().create_timer(maxf(delay, 0.0), false).timeout.connect(_collapse_now)


func _collapse_now() -> void:
	if dead:
		return
	hp = 0.0
	_die(Vector3.DOWN + last_dir * 0.2, 0.6, "chest", global_position + Vector3.UP * chest_height(), LESSER_UNBOUND, 0, false)


## Calls into lich_rise_fx.gd (loaded defensively: it may be missing or mid-edit).
static func lesser_fx(fn: String, args: Array) -> void:
	if not _lfx_ok.has(fn):
		_lfx_ok[fn] = false
		if _lfx == null and ResourceLoader.exists(LESSER_FX):
			var sc = load(LESSER_FX)
			if sc is Script and (sc as Script).can_instantiate():
				_lfx = sc
		if _lfx != null:
			for m in _lfx.get_script_method_list():
				if m["name"] == fn:
					_lfx_ok[fn] = true
	if _lfx_ok[fn]:
		_lfx.callv(fn, args)


## The pale skin (body: and its green eyes) on one of its meshes.
func _lesser_skin(mi: MeshInstance3D, eyes: bool) -> void:
	mi.set_surface_override_material(0, ZMesh.skin_for(LESSER_TINT, "skin_lesser"))
	if eyes and mi.mesh != null:
		var lit := ZMesh.material("eyes")
		for si in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(si) == lit:
				mi.set_surface_override_material(si, ZMesh.material("eyes_lesser"))


## --- lesser (FIXER): its clothes' material: the greyed tint, and the cloth's own colours washed
## out (zskin `desaturate`): a tint alone left blue jeans blue (chest saturation 0.94x a walker's)
static var _lcloth := {}
static func lesser_cloth_mat(tint: Color, which: String) -> ShaderMaterial:
	var key := which + "|" + tint.to_html()
	if not _lcloth.has(key):
		var m: ShaderMaterial = ZMesh.skin_for(lesser_cloth(tint), which).duplicate()
		m.set_shader_parameter("desaturate", 0.65)
		_lcloth[key] = m
	return _lcloth[key]


## Its clothes: halfway to grave-dust grey, snapped (few material variants).
static func lesser_cloth(c: Color) -> Color:
	var g := c.lerp(LESSER_DUST, 0.7)   # --- lesser (FIXER): was 0.5: the clothes read paler too
	return Color(snappedf(g.r, 0.05), snappedf(g.g, 0.05), snappedf(g.b, 0.05))


## Clawing out of the ground (host and puppet, in both rising branches): a green burst on the
## first frame instead of the dirt puff, then out in 1.0 s (LESSER_RISE_RATE) instead of 1.4.
func _lesser_rise(delta: float) -> void:
	if rising >= 1.0:
		if not puppet and _target_node != null and is_instance_valid(_target_node):
			var d := (_target_node.global_position - global_position) * Vector3(1, 0, 1)
			if d.length() > 0.1:
				rotation.y = atan2(-d.x, -d.z)      # (it comes up facing its prey)
				last_dir = d.normalized()
		lesser_fx("burst", [global_position])
	rising -= delta * (LesserLC.LESSER_RISE_RATE - 0.7)   # (the shared branch takes the other 0.7)


## Hand over hand out of the earth while it rises: both arms up, clawing down in turn.
func _lesser_claw() -> void:
	if rising <= 0.0 or not pivots.has("arm_l"):
		return
	var w := smoothstep(0.0, 0.4, rising)        # its arms let go as it comes clear
	var k := time * 10.0 + seed_f
	for i in 2:
		var sd := "_l" if i == 0 else "_r"
		var pull := maxf(0.0, sin(k + PI * i))
		var arm: Node3D = pivots["arm" + sd]
		var fore: Node3D = pivots["fore" + sd]
		var sgn := 1.0 if i == 0 else -1.0
		arm.rotation = arm.rotation.lerp(Vector3(2.7 - pull * 1.0, 0.0, sgn * (0.2 + pull * 0.15)), w)
		fore.rotation = fore.rotation.lerp(Vector3(0.3 + pull * 1.1, 0.0, 0.0), w)
	var hd: Node3D = pivots["head"]
	hd.rotation = hd.rotation.lerp(Vector3(0.35, 0.0, 0.0), w * 0.6)


## Cutoff (lich_hold): at its goal and the target still far, it waits there silent, facing
## the target, until the target comes within LESSER_NEAR or 10 s pass; then it charges.
func _lesser_holding(delta: float, dist: float) -> bool:
	if not lich_hold or lich_goal == Vector3.INF or dist <= LesserLC.LESSER_NEAR:
		if _hold_t > 0.0 and _LLOG:
			print("LESSERHOLD t=%.2f id=%d end=%s held=%.1f" % [Time.get_ticks_msec() / 1000.0, net_id, "near" if dist <= LesserLC.LESSER_NEAR else "released", _hold_t])
		_hold_t = 0.0
		return false
	if _hold_goal == Vector3.INF or _hold_goal.distance_to(lich_goal) > 4.0:
		_hold_goal = lich_goal          # a new choke: a new wait
		_hold_spent = false
		_hold_t = 0.0
	if _hold_spent or ((lich_goal - global_position) * Vector3(1, 0, 1)).length() > 1.2:
		return false
	if _hold_t == 0.0 and _LLOG:
		print("LESSERHOLD t=%.2f id=%d start goal=(%.1f,%.1f) dist=%.1f" % [Time.get_ticks_msec() / 1000.0, net_id, lich_goal.x, lich_goal.z, dist])
	_hold_t += delta
	if _hold_t >= 10.0:
		_hold_spent = true
		if _LLOG:
			print("LESSERHOLD t=%.2f id=%d end=timeout held=%.1f" % [Time.get_ticks_msec() / 1000.0, net_id, _hold_t])
		_hold_t = 0.0
		return false
	groan_t = maxf(groan_t, 1.0)        # (silent while it waits)
	return true
# --- /lesser
# stuck recovery: zombies that want to move but make no progress sidestep, then relocate
var stuck_t := 0.0
var stuck_ref := Vector3.ZERO
var stuck_n := 0
var want_t := 0.0
var unstick_t := 0.0
var unstick_dir := Vector3.ZERO
# heavy hits: a stagger lurches them back; a knockdown throws them to the ground for a couple of seconds
var down_t := 0.0          # time left lying on the ground (host); >0 on puppets while the host says so
var down_vis := 0.0        # 0 standing .. 1 flat on the ground
var fall_dir := 0          # fall direction in the zombie's own frame, 0..15 (sixteenths of a turn)
var lurch_t := 0.0         # a stagger just happened (sent to clients so they see the lurch)
var twitch_t := 0.0
# dismemberment: crawlers (a leg gone) and how many arms are left
var crawling := false
var crawl_style := 1            # 0 drag (slow when it spawned), 1 pull, 2 scramble (fast)
var crawl_vis := 0.0            # 0 upright .. 1 flat on its belly
var crawl_ph := 0.0
var _cut_acc := {}
const CHILD := {"arm_l": "fore_l", "arm_r": "fore_r", "leg_l": "shin_l", "leg_r": "shin_r"}
# doors first: blocked by a wall, a zombie goes for the nearest door instead of the wall
var door_goal: Node3D = null
# tactics: predict where the target is going, come in from the sides, and (for
# stalkers) slip into cover the player can't see, wait, then charge
var tactic := "chase"         # chase | stalk | lurk | charge
var stalker := false
var flank := 0.0               # -1 / 0 / +1: which side this one swings round to
var tac_t := 0.0               # time in the current tactic
var hide_t := 0.0              # next cover search
var hide_spot := Vector3.INF
var dodged := false            # it has already ducked back into cover once
var charge_t := 0.0
var stalk_cd := 0.0            # after an ambush it just hunts for a while
var _tp_prev := Vector3.INF
var _tvel := Vector3.ZERO      # the target's estimated velocity
var door_t := 0.0    # the Shade's brain and teleport effects (etype "shade" only)

const ATTACK_TIME := 0.75
const VIS_LAYER := 4
const PARENT := {"chest": "hips", "head": "chest", "arm_l": "chest", "arm_r": "chest", "fore_l": "arm_l", "fore_r": "arm_r",
	"leg_l": "hips", "leg_r": "hips", "shin_l": "leg_l", "shin_r": "leg_r"}


func setup(t: String, wave: int) -> void:
	if t == "lesser": t = "walker"; lesser = true   # --- lesser: a walker body, flagged
	etype = t
	vis_seed = randi()
	rng.seed = vis_seed
	var hp_scale := 1.0 + (wave - 1) * 0.16
	match t:
		"runner":
			s = 0.92
			max_hp = 70.0 * hp_scale
			speed = randf_range(4.0, 4.8)
			damage = 16.0
			struct_damage = 20.0
		"shade":
			# tall and gaunt; fragile, but it never walks
			s = 1.08
			max_hp = 275.0 * hp_scale
			speed = 0.0
			damage = 22.0       # same as a walker, but it hits with its mind
			struct_damage = 60.0
			attack_range = 1.7
		# --- lich (BRAIN): the commander; it never attacks, it raises the dead
		"lich":
			s = 1.0
			max_hp = LichBrain.LC.BASE_HP * hp_scale * (1.0 + LichBrain.LC.HP_PER_PLAYER * (Net.player_count() - 1))
			speed = 0.0
			damage = 0.0
			struct_damage = 0.0
			attack_range = 0.0
		# --- /lich
		# --- manpig: a massive health pool; every swipe, bite and trample is 3x a walker's 22 (66)
		"manpig":
			s = 1.0
			max_hp = ManPigBrain.max_hp_for(wave, Net.player_count())
			if ManPigBrain.dbg_hp > 0.0: max_hp = ManPigBrain.dbg_hp
			speed = 0.0
			damage = damage * ManPigBrain.MC.DAMAGE_MULT
			struct_damage = ManPigBrain.MC.STRUCT_DAMAGE
			attack_range = ManPigBrain.MC.SWIPE_RANGE
		# --- /manpig
		"brute":
			s = 1.38
			max_hp = 380.0 * hp_scale
			speed = randf_range(1.6, 2.0)
			damage = 45.0
			struct_damage = 90.0
			attack_range = 1.9
		_:
			s = rng.randf_range(0.95, 1.06)
			max_hp = 100.0 * hp_scale
			speed = randf_range(1.4, 2.0) + minf(wave * 0.12, 1.3)
	hp = max_hp
	# --- lesser (LESSER): 30 % of a walker's health at this wave, a little faster, weaker hits
	if lesser:
		max_hp *= LesserLC.LESSER_HP
		hp = max_hp
		speed *= LesserLC.LESSER_SPEED
		damage = LesserLC.LESSER_DAMAGE
		struct_damage = LesserLC.LESSER_STRUCT
		s = rng.randf_range(0.92, 1.0)
	# --- /lesser


## Client-side copy of a host zombie: same look (same seed), no AI.
func setup_puppet(t: String, s_val: float, seed_v: int) -> void:
	if t == "lesser": t = "walker"; lesser = true   # --- lesser
	etype = t
	s = s_val
	vis_seed = seed_v
	rng.seed = seed_v
	puppet = true
	max_hp = 1e9
	hp = max_hp
	if t == "brute":
		attack_range = 1.9
	if t == "shade":
		attack_range = 1.7


func chest_height() -> float:
	if manpig != null: return ManPigBrain.MC.CHEST_Y   # --- manpig
	return 1.3 * s


func _ready() -> void:
	if etype == "lich": LichBrain.attach(self); return   # --- lich
	if etype == "manpig": ManPigBrain.attach(self); return   # --- manpig
	add_to_group("enemy")
	collision_layer = 0  # not shootable until it has clawed its way out of the ground
	collision_mask = Game.L_WORLD | Game.L_PLAYER | Game.L_BUILD
	floor_snap_length = 0.3
	col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34 * s
	cap.height = (2.0 if etype == "shade" else 1.85) * s     # the Shade stands a head taller
	col_shape.shape = cap
	col_shape.position.y = cap.height * 0.5
	add_child(col_shape)
	# (start the look's random sequence over: the host's setup() has drawn from it and a
	# client's copy hasn't, so from here on they draw the same outfit, wire, face)
	rng.seed = vis_seed
	seed_f = rng.randf() * 100.0
	flank = [-1.0, 0.0, 1.0][rng.randi() % 3]
	stalker = (etype == "walker" and rng.randf() < 0.25) or (etype == "runner" and rng.randf() < 0.4)
	smart = etype != "shade" and rng.randf() < 0.15
	if smart:
		stalker = false        # no games: straight for you, by the best open way
		flank = 0.0
	if rng.randf() < 0.25 and etype == "walker":
		dangle = -1 if rng.randf() < 0.5 else 1
	head_tilt = Vector3(rng.randf_range(-0.12, 0.02), rng.randf_range(-0.12, 0.12), rng.randf_range(0.08, 0.26) * (-1.0 if rng.randf() < 0.5 else 1.0))
	hunch_lean = rng.randf_range(0.06, 0.22) if etype != "shade" else 0.0
	# --- lesser (LESSER): commanded, so never a stalker; no dangling dead arm; smart only by
	# the Lich's orders (lich_plan.gd sets it for a cutoff). (The draws above stay the same, so a
	# lesser and a walker of one seed wear the same clothes and face.)
	if lesser:
		stalker = false
		smart = false
		dangle = 0
	# --- /lesser
	var _bt := Time.get_ticks_usec()
	_build_model()
	if _DBG_BUILD:
		print("BUILD %s %.2f ms" % [etype, (Time.get_ticks_usec() - _bt) / 1000.0])
	agent = NavigationAgent3D.new()
	# the baked navmesh sits ~0.5 m above the ground: measure waypoints at foot level,
	# so they can be followed tightly (a loose 0.9 m cut corners into the wall columns)
	agent.path_height_offset = 0.5
	agent.path_desired_distance = 0.5
	agent.target_desired_distance = 0.6
	agent.radius = 0.4
	agent.height = 1.8
	agent.navigation_layers = 2 if smart else 1
	add_child(agent)
	model.position.y = -1.95 * s
	groan_t = randf_range(1.0, 5.0)
	if etype == "shade":
		# it doesn't claw its way out of the ground: it blinks in
		rising = 0.0
		model.position.y = 0.0
		collision_layer = Game.L_ENEMY
		shade = ShadeBrain.new()
		shade.e = self
		add_child(shade)
		if Game.hud:
			Game.hud.toast("Something blinks in the dark. Purple eyes on the walls.")


# ------------------------------------------------------------------ model

func _cyl(rt: float, rb: float, h: float, segs: int = 7) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = rt * s
	m.bottom_radius = rb * s
	m.height = h * s
	m.radial_segments = Game.segs(segs)       # PS2: round parts get their sides
	m.rings = 1
	return m


func _sph(r: float, h: float, segs: int = 8, rings: int = 5) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r * s
	m.height = h * s
	m.radial_segments = Game.segs(segs)
	m.rings = Game.rings(rings)
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size * s
	return m


func _add(parent: Node3D, part: String, mesh: Mesh, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, collide: bool = true, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.layers = VIS_LAYER
	parent.add_child(mi)
	mi.position = pos * s
	mi.rotation = rot
	mi.scale = scl
	if not collide:
		mi.set_meta("nocol", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # small details: skip shadow passes
	if not part_meshes.has(part):
		part_meshes[part] = []
	part_meshes[part].append(mi)
	all_meshes.append(mi)
	return mi


func _pivot(parent: Node3D, pname: String, pos: Vector3, k: float, c: float, center: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = pname
	parent.add_child(n)
	n.position = pos * s
	springs[pname] = _sp_node.size()
	_sp_node.append(n)
	_sp_off.append(Vector3.ZERO)
	_sp_vel.append(Vector3.ZERO)
	_sp_k.append(k)
	_sp_c.append(c)
	pivots[pname] = n
	part_center[pname] = center * s
	return n


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	_build_mesh_model()


## How far each region of the body stands out under what it's wearing (m), so
## wire is wound snug over the clothes and iron driven in through them; -1: it's
## hidden under hanging tails (a coat's, a gown's), so no wire goes there.
const COVER := {   # garment: [chest, upper arm, forearm, thigh, neck, head, shin]
	"tank": [0.012, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "tee": [0.013, 0.013, 0.0, 0.0, 0.0, 0.0, 0.0],
	"longsleeve": [0.014, 0.015, 0.015, 0.0, 0.0, 0.0, 0.0], "shirt": [0.015, 0.016, 0.016, 0.0, 0.012, 0.0, 0.0],
	"coveralls": [0.015, 0.016, 0.016, 0.0, 0.012, 0.0, 0.0], "sweater": [0.022, 0.024, 0.024, 0.0, 0.006, 0.0, 0.0],
	"hoodie": [0.022, 0.024, 0.024, 0.0, 0.02, 0.0, 0.0], "flannel": [0.026, 0.028, 0.02, 0.0, 0.014, 0.0, 0.0],
	"jacket": [0.033, 0.036, 0.036, 0.0, 0.022, 0.0, 0.0], "coat": [0.034, 0.037, 0.037, -1.0, 0.026, 0.0, 0.0],
	"puffer": [0.05, 0.055, 0.055, 0.0, 0.04, 0.0, 0.0], "vest": [0.045, 0.0, 0.0, 0.0, 0.02, 0.0, 0.0],
	"hivis": [0.032, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "gown": [0.016, 0.016, 0.0, -1.0, 0.0, 0.0, 0.0],
	"overalls": [0.02, 0.0, 0.0, 0.018, 0.0, 0.0, 0.018], "pants": [0.0, 0.0, 0.0, 0.02, 0.0, 0.0, 0.02],
	"pants_torn": [0.0, 0.0, 0.0, 0.02, 0.0, 0.0, 0.02], "shorts": [0.0, 0.0, 0.0, 0.02, 0.0, 0.0, 0.0],
	"coveralls_legs": [0.0, 0.0, 0.0, 0.02, 0.0, 0.0, 0.02], "scarf": [0.0, 0.0, 0.0, 0.0, 0.026, 0.0, 0.0],
	"beanie": [0.0, 0.0, 0.0, 0.0, 0.0, 0.009, 0.0], "cap": [0.0, 0.0, 0.0, 0.0, 0.0, 0.008, 0.0],
	"boots": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.012],
	# (gauze round a forearm, the brow, a thigh: where it isn't, its profile is just the skin's)
	"bandage": [0.0, 0.0, 0.008, 0.008, 0.0, 0.008, 0.0],
}
const REGION := {"chest": 0, "arm_l": 1, "arm_r": 1, "fore_l": 2, "fore_r": 2, "leg_l": 3, "leg_r": 3, "neck": 4, "head": 5, "shin_l": 6, "shin_r": 6}
## The garments wire can be wound over at a region (built ahead of time between waves).
static func wire_over(at: String) -> Array:
	var ri: int = REGION.get(at, 0)
	var out := []
	for g in COVER:
		if float(COVER[g][ri]) > 0.0:
			out.append(g)
	return out
const WIRE_FAR := 25.0
const GORE_FAR := 15.0      # wounds, blood runs, the torn jaw's tongue and strips: a pixel or two past it
const IRON_FAR := 20.0      # the iron, wood and glass driven in


## Performance: a small detail is only drawn out to `far` (like the wire's WIRE_FAR).
func _far(mi: MeshInstance3D, far: float) -> MeshInstance3D:
	mi.visibility_range_end = far
	mi.visibility_range_end_margin = 3.0
	return mi


## Its face, ruined its own way (from zombie films and games): a broken jaw knocked
## askew and hanging; the jaw torn off (the upper teeth over a raw hole, the tongue
## hanging down the throat); no nose (the nasal cavity); the lips torn away from
## the teeth; a gouged eye (or both); the scalp torn off the skull; a cheek torn
## open from the mouth corner; an ear torn off. Most have one or none; a few two or
## three. Every draw is made whatever the result, so a client's copy gets the same.
func _face() -> void:
	var r := []
	for i in 12:
		r.append(rng.randf())
	if etype == "shade" or showpiece:
		return
	if r[0] < 0.12:
		jaw_mode = 1
	elif r[0] < 0.19:
		jaw_mode = 2
	var n := 1 if jaw_mode > 0 else 0
	var cap := 3 if r[11] < 0.15 else 2
	if r[1] < 0.1 and n < cap:
		face_a.x = 1.0
		n += 1
	if r[2] < 0.08 and n < cap:
		face_a.y = 1.0
		n += 1
	if r[3] < 0.12 and n < cap:
		if r[4] < 0.15:
			face_b.x = 1.0
			face_b.y = 1.0
		elif r[4] < 0.58:
			face_b.x = 1.0
		else:
			face_b.y = 1.0
		n += 1
	if r[5] < 0.09 and n < cap:
		face_a.w = 1.0
		n += 1
	if r[6] < 0.08 and n < cap and jaw_mode != 2:
		face_b.z = 1.0
		n += 1
	if r[7] < 0.08 and n < cap:
		face_b.w = 1.0
		n += 1
	if OS.has_environment("GP_FACE") and not has_meta("force_face"):
		set_meta("force_face", OS.get_environment("GP_FACE"))
	if has_meta("force_face"):
		# (debug: one feature, for inspecting it; GP_FACE=nojaw etc. forces it on every zombie)
		face_a = Vector4.ZERO
		face_b = Vector4.ZERO
		jaw_mode = 0
		match String(get_meta("force_face")):
			"broken": jaw_mode = 1
			"nojaw": jaw_mode = 2
			"nose": face_a.x = 1.0
			"lips": face_a.y = 1.0
			"scalp": face_a.w = 1.0
			"eye": face_b.x = 1.0
			"eyes": face_b = Vector4(1.0, 1.0, 0.0, 0.0)
			"cheek": face_b.z = 1.0
			"ear": face_b.w = 1.0
	if jaw_mode == 2:
		face_a.z = 1.0
	elif jaw_mode == 1:
		# knocked askew to one side, hanging open
		var sd := -1.0 if r[8] < 0.5 else 1.0
		jaw_off = Vector3(lerpf(0.18, 0.36, r[9]), sd * lerpf(0.08, 0.18, r[10]), sd * lerpf(0.12, 0.26, r[9]))
		jaw_shift = Vector3(sd * lerpf(0.003, 0.008, r[10]), -0.004, 0.002)


## The flesh that goes with a ruined face: where a jaw was torn off, a tongue hangs
## from under the upper teeth down the throat and ragged strips of skin dangle round
## the hole; a broken jaw has split the cheek at its hinge, and bled.
func _face_gore(gore: Material) -> void:
	if jaw_mode == 0 or not pivots.has("head") or severed.has("head"):
		return
	var d := ZMesh.load_type(etype)
	var hr: Vector3 = ZMesh.pivot_rest(d["meta"], "head")
	# where the upper teeth are (head space): from the mesh itself
	var pos: PackedVector3Array = d["pos"]
	var uvs: PackedVector2Array = d["uv"]
	var bones: PackedInt32Array = d["bones"]
	var tsurf: PackedInt32Array = d["surfs"][1]
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for vi in tsurf:
		if uvs[vi].y < 1.5 and bones[vi * 4] == ZMesh.PARTS.find("head"):
			lo = lo.min(pos[vi])
			hi = hi.max(pos[vi])
	if lo.x == INF:
		return
	var front := Vector3(0.0, lo.y, lo.z) - hr              # under the front teeth
	var back := Vector3(0.0, lo.y, hi.z) - hr               # under the back of the arch
	var b := Sculpt.Builder.new()
	if jaw_mode == 2:
		# hung from a point under the upper teeth, from a node kept upright (_animate_body),
		# so the tongue and the torn strips hang down whichever way the head is tipped
		var attach := Vector3(0.0, lo.y - hr.y - 0.004, lerpf(lo.z, hi.z, 0.45) - hr.z)
		_dangle = Node3D.new()
		_dangle.name = "dangle"
		pivots["head"].add_child(_dangle)
		_dangle.position = attach * s
		# the tongue: out from the throat, lolling down over where the chin was
		var tl := rng.randf_range(0.055, 0.08)
		var tp := PackedVector3Array()
		for i in 8:
			var u := float(i) / 7.0
			tp.append(Vector3(sin(u * 2.5) * 0.003, -u * tl, -0.012 * sin(u * 2.2)))
		Sculpt.strand(b, tp, 0.024, 0.008, Vector3.RIGHT, 0.6)
		# ragged strips of skin and sinew hanging round the hole
		var half := (hi.x - lo.x) * 0.5
		for k in rng.randi_range(3, 5):
			var x := rng.randf_range(-0.8, 0.8) * half
			var top := Vector3(x, rng.randf_range(-0.002, 0.006), -0.012 + absf(x) * 0.6)
			var sl := rng.randf_range(0.018, 0.045)
			var sp := PackedVector3Array()
			for i in 5:
				var u := float(i) / 4.0
				sp.append(top + Vector3(rng.randf_range(-0.002, 0.002), -u * sl, -u * 0.004))
			Sculpt.strand(b, sp, rng.randf_range(0.008, 0.015), 0.0025, Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)), 0.4)
		var mi := MeshInstance3D.new()
		mi.mesh = b.commit()
		mi.material_override = gore
		mi.layers = VIS_LAYER
		mi.scale = Vector3.ONE * s
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("nocol", true)              # (no collider of its own when the head comes off)
		_far(mi, GORE_FAR)
		_dangle.add_child(mi)
		if not part_meshes.has("head"):
			part_meshes["head"] = []
		part_meshes["head"].append(mi)
		all_meshes.append(mi)
		# and the throat bled down the neck
		_wound("head", front + Vector3(0, -0.02, 0.02), Vector3(0, -0.3, -1).normalized(), gore, 0.012)
	else:
		# the cheek split at the hinge on the side it's knocked toward
		var sd := signf(jaw_off.z) if jaw_off.z != 0.0 else 1.0
		var e := ZMesh.surface_point(etype, "head", rng, func(p: Vector3, nr: Vector3) -> bool:
			return signf(p.x) == sd and absf(p.x) > 0.045 and p.y < front.y + 0.02 and p.y > front.y - 0.02 and p.z < front.z + 0.06 and absf(nr.x) > 0.5)
		if not e.is_empty():
			_wound("head", e[0], e[1], gore, 0.01)
			_wound("head", (e[0] as Vector3) + Vector3(0, -0.012, -0.004), e[1], gore, 0.007)


## What the wire is wound over at a body region: the outermost garment there, and the
## one under it ("tee+overalls": a bib, an open jacket or rolled sleeves leave the layer
## beneath showing, and the wire must sit on that too), names sorted; "" bare skin, "-"
## hidden under hanging tails. (One garment alone keeps its plain name: the prewarmed keys.)
func _layers(at: String) -> String:
	var ri: int = REGION.get(at, 0)
	var worn: Array = []
	for f in _fit:
		var c: Array = COVER.get(f[0], [])
		if c.is_empty():
			continue
		if float(c[ri]) < 0.0:
			return "-"
		if float(c[ri]) > 0.0 and not worn.has(f[0]):
			worn.append(f[0])
	worn.sort_custom(func(a: String, b: String) -> bool: return float(COVER[a][ri]) > float(COVER[b][ri]))
	var top: Array = worn.slice(0, 2)
	top.sort()
	return "+".join(top)


## How far out the outermost thing it's wearing stands at a body region (0: bare skin).
func _standoff(at: String) -> float:
	var ri: int = REGION.get(at, 0)
	var best := 0.0
	for f in _fit:
		var c: Array = COVER.get(f[0], [])
		if c.is_empty():
			continue
		if float(c[ri]) < 0.0:
			return -1.0
		best = maxf(best, float(c[ri]))
	return best


## Barbed wire wound into them and rusty iron driven in: a few coils, wound tight
## (round the forearms, the upper arms, the thighs, the torso, the neck, a crown
## round the skull), biting into bare skin and sometimes threaded right through the
## flesh; over clothes, pulled tight against them. Every one different.
func _wire_and_spikes() -> void:
	var rust := Art.mat("rust", Color(0.95, 0.9, 0.88), 2, 1.5)
	var wire_m := Art.mat("rust", Color(0.88, 0.78, 0.7), 2, 3.0)
	if showpiece:
		wire_m = Art.mat("rust", Color(0.5, 0.45, 0.43), 2, 3.0)      # dark and rusted: it sinks into the gloom
	var gore := Art.wet_mat("flesh", Color(0.45, 0.06, 0.05))
	var heavy := etype == "brute"
	if etype == "shade":
		return
	_gore_b.clear()
	# --- lesser (LESSER): fresh from the earth, not the tortured regulars: no barbed wire, chains
	# or iron (fewer draw calls, 1-3 ms less a spawn); only its face's own wounds
	if lesser:
		_face_gore(gore)
		for part in _gore_b:
			var lgm: ArrayMesh = (_gore_b[part] as Sculpt.Builder).commit()
			if lgm.get_surface_count() > 0:
				_far(_add(pivots[part], part, lgm, Vector3.ZERO, gore, Vector3.ZERO, false, Vector3.ONE * s), GORE_FAR)
		_gore_b.clear()
		return
	# --- /lesser
	var spots := ["fore_l", "fore_r", "arm_l", "arm_r", "leg_l", "leg_r", "shin_l", "shin_r", "chest", "neck", "head"]
	if showpiece:
		spots = ["fore_l", "fore_r", "arm_l", "arm_r", "leg_l", "leg_r", "chest", "neck"]
	for k in (3 if showpiece else rng.randi_range(3, 5) + (2 if heavy else 0)):
		if spots.is_empty():
			break
		var at: String = spots.pop_at(rng.randi_range(0, spots.size() - 1))
		var over := _layers(at)
		var piv := "chest" if at == "neck" else at
		if over == "-" or not pivots.has(piv) or severed.has(piv):
			continue
		var key := "mhwire|%s|%s|%d|%s" % [etype, at, rng.randi_range(0, 2) if over == "" else rng.randi_range(0, 1), over]
		_coil(key, piv, wire_m, WIRE_FAR, gore)
	# chains (Mob of the Dead): wound round the torso, a forearm, a shin, over whatever it wears
	var chain_m := Art.mat("gunmetal", Color(0.72, 0.64, 0.58), 2, 2.0)       # (dark iron: it reads apart from the rusty wire)
	var chain_roll := rng.randf()
	if has_meta("force_chain"):
		chain_roll = 0.0          # (debug: inspecting the chains)
	if not showpiece and chain_roll < (0.6 if heavy else 0.38):
		var cspots := ["chest", "chest", "fore_l", "fore_r", "shin_l", "shin_r", "arm_l", "arm_r"]
		for k in (1 if rng.randf() < 0.7 else 2):
			var at: String = cspots.pop_at(rng.randi_range(0, cspots.size() - 1))
			if cspots.has(at):
				cspots.erase(at)
			var over := _layers(at)
			if over == "-" or not pivots.has(at) or severed.has(at):
				continue
			var ckey := "mhchain|%s|%s|%d|%s" % [etype, at, rng.randi_range(0, 2), over]
			_coil(ckey, at, chain_m, WIRE_FAR + 10.0, gore)
	_face_gore(gore)
	if Game.started and not showpiece:
		# (in a game the iron, the wounds' meshes and the merge go on at its first queued step,
		# a frame or so later while it's still under the earth: they were half a spawn's cost.
		# The iron draws from the look's random sequence as it stands here, so it's the same iron)
		_iron_job = [rng.state, rust, gore]
		_pending.push_front(["iron"])
		return
	_iron_and_wounds(rust, gore)


## The iron, then every part's wounds as one mesh (no merging dozens of little ones afterwards).
func _iron_and_wounds(rust: Material, gore: Material) -> void:
	var _ti := Time.get_ticks_usec()
	_iron(rust, gore)
	if _DBG_BUILD:
		print("    iron %.1f ms" % ((Time.get_ticks_usec() - _ti) / 1000.0))
	for part in _gore_b:
		var gm: ArrayMesh = (_gore_b[part] as Sculpt.Builder).commit()
		if gm.get_surface_count() > 0:
			_far(_add(pivots[part], part, gm, Vector3.ZERO, gore, Vector3.ZERO, false, Vector3.ONE * s), GORE_FAR)
	_gore_b.clear()


## The queued iron (see _wire_and_spikes), drawn from the look's random sequence as it
## stood at the build (so it's the same on the host and every client, whenever it's built),
## then the details merged. Built at once if a limb comes off or it dies before its turn.
var _iron_job: Array = []


func _finish_iron() -> void:
	if _iron_job.is_empty():
		return
	var job := _iron_job
	_iron_job = []
	var look := rng
	rng = RandomNumberGenerator.new()
	rng.state = job[0]
	_iron_and_wounds(job[1], job[2])
	rng = look
	_merge_details()


var _gore_b := {}           # part -> Builder: its wounds, built into one mesh
var _pending: Array = []    # wire and chains not built yet: one a frame while it claws out of the ground


## Wind a coil of wire or chain on (built now if it's built already, else queued).
func _coil(key: String, piv: String, mat: Material, far: float, gore: Material) -> void:
	# (built now outside a running game: the menu corpse, the charnel house's dead, which
	# never animate; in a game, queued if it isn't built yet. Either way nothing here draws
	# from the look's random sequence, so whether it was built already can't change the look)
	if _pool.has(key) or showpiece or not Game.started:
		_put_coil(key, piv, mat, far, gore)
	else:
		_pending.append([key, piv, mat, far, gore])


func _put_coil(key: String, piv: String, mat: Material, far: float, gore: Material) -> void:
	if not pivots.has(piv) or severed.has(piv):
		return
	var at: String = key.get_slice("|", 2)
	var fit := _cached(key, func() -> Mesh: return _mh_wire(etype, at, key))
	var mi := _add(pivots[piv], piv, fit, Vector3.ZERO, mat, Vector3.ZERO, false, Vector3.ONE * s)
	mi.visibility_range_end = far                 # (thinner than a pixel past it)
	mi.visibility_range_end_margin = 3.0
	# where it goes into the flesh and comes out again: torn and bleeding
	var wounds: Array = fit.get_meta("wounds", [])
	if wounds.is_empty():
		return
	var lr := RandomNumberGenerator.new()
	lr.seed = hash(key) ^ vis_seed               # (its own random draws, never the look's)
	# (the same wounds either way, built now or later: only which mesh they go into differs)
	if _pending_built:
		# (built after the body was put together: its wounds get their own mesh)
		var b := Sculpt.Builder.new()
		for w in wounds:
			_wound_into(b, w[0], w[1], 0.0055, lr)
		_far(_add(pivots[piv], piv, b.commit(), Vector3.ZERO, gore, Vector3.ZERO, false, Vector3.ONE * s), GORE_FAR)
	else:
		for w in wounds:
			_wound(piv, w[0], w[1], gore, 0.0055, lr)


var _pending_built := false


## One queued coil (called each animation step until they're all on).
func _build_pending() -> void:
	_pending_built = true
	if dead:
		_pending.clear()
		return
	var job: Array = _pending.pop_front()
	if job[0] == "iron":
		_finish_iron()
		return
	_put_coil(job[0], job[1], job[2], job[3], job[4])


## A torn, bleeding wound at p (part space) facing out along nrm, and blood run down from it.
func _wound(piv: String, p: Vector3, nrm: Vector3, _gore: Material, r: float, wr: RandomNumberGenerator = null) -> void:
	if wr == null:
		wr = rng
	if not _gore_b.has(piv):
		_gore_b[piv] = Sculpt.Builder.new()
	_wound_into(_gore_b[piv], p, nrm, r, wr)


static func _wound_into(b: Sculpt.Builder, p: Vector3, nrm: Vector3, r: float, wr: RandomNumberGenerator) -> void:
	Sculpt.blob(b, p + nrm * 0.0005, nrm, r, wr)
	var g := Vector3.DOWN - nrm * nrm.dot(Vector3.DOWN)
	if g.length() < 0.3 or wr.randf() < 0.25:
		return
	Sculpt.blob(b, p + nrm * 0.0003, nrm, r * 0.7, wr, g.normalized(), wr.randf_range(0.025, 0.07))


## Iron (and wood, and glass) driven into them, each piece into the real surface at
## an angle with a wound where it went in, after Mob of the Dead's impaled dead:
## clusters of spikes jutting out of the shoulders; rebar run right through the
## trunk (out of the chest and out of the back); a splintered wooden stake through
## the body or a thigh; a broken iron stake in the back; nails hammered into the
## shoulders, arms and thighs (sometimes a row of them); jagged shards of metal; a
## sharpened rod skewered clean through a limb; broken glass. On the head only
## short nails and bolts (and slivers of glass).
func _iron(rust: Material, gore: Material) -> void:
	var n := rng.randi_range(5, 8) + (3 if etype == "brute" else 0) - (1 if etype == "runner" else 0)
	if showpiece:
		n = 9
	if _DBG_NOSPIKE:
		n = 0
	var meta: Dictionary = ZMesh.load_type(etype)["meta"]
	var sh_y: float = ZMesh.pivot_rest(meta, "arm_l").y - ZMesh.pivot_rest(meta, "chest").y
	var sh_x: float = absf(ZMesh.pivot_rest(meta, "arm_l").x)
	var brow: float = float(meta["eyes"][0][1]) - ZMesh.pivot_rest(meta, "head").y + 0.03
	var w := {"shoulder": 0.16, "rebar": 0.1, "wood": 0.09, "stake": 0.06, "nail": 0.22, "shard": 0.12, "skewer": 0.1, "glass": 0.09, "head": 0.1}
	if showpiece:
		w.erase("head")
	var wood_m := Art.mat("darkwood", Color(0.85, 0.78, 0.72), 2, 1.5)
	var glass_m := Art.wet_mat("white", Color(0.6, 0.78, 0.74))
	var built := {}           # part|material -> Builder: all of a part's iron (wood, glass) as one mesh
	var B := func(part: String, what: String = "iron") -> Sculpt.Builder:
		var key := part + "|" + what
		if not built.has(key):
			built[key] = Sculpt.Builder.new()
		return built[key]
	var forced: PackedStringArray = String(get_meta("force_iron", "")).split(",", false)
	if not forced.is_empty():
		n = forced.size()          # (debug: these kinds, for inspecting them)
	for k in n:
		var what := _pick(w) if forced.is_empty() else forced[k]
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		match what:
			"shoulder":
				# a cluster of iron spikes jutting out of the top of a shoulder
				var e := ZMesh.surface_point(etype, "chest", rng, func(p: Vector3, nr: Vector3) -> bool:
					return nr.y > 0.35 and signf(p.x) == side and absf(p.x) > sh_x * 0.45 and absf(p.x) < sh_x * 1.05 and p.y > sh_y - 0.06)
				if e.is_empty():
					continue
				var so := _standoff("chest")
				var out := ((e[1] as Vector3) + Vector3(side * 0.6, 0.3, rng.randf_range(-0.1, 0.4))).normalized()
				for c in rng.randi_range(2, 4):
					var p: Vector3 = e[0] + Vector3(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.012, 0.01), rng.randf_range(-0.03, 0.03))
					var d := (out + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.35), rng.randf_range(-0.35, 0.35))).normalized()
					var r := rng.randf_range(0.0045, 0.0075) * (1.25 if etype == "brute" else 1.0)
					Sculpt.rod(B.call("chest"), p - d * 0.03, p + d * (rng.randf_range(0.06, 0.13) + so), r, 0.0008, 6)
					_wound("chest", p + (e[1] as Vector3) * so, e[1], gore, r * 1.8)
			"wood":
				# a splintered wooden stake driven right through: the trunk, or a thigh
				var where: String = ["chest", "chest", "leg_l", "leg_r"][rng.randi() % 4]
				if not pivots.has(where) or severed.has(where):
					continue
				var ys: Array = [0.06, sh_y - 0.1] if where == "chest" else [-0.12, -0.3]
				var y := rng.randf_range(ys[0], ys[1])
				var rg := ZMesh.ring(etype, where, y - 0.02, y + 0.02)
				var c: Vector3 = rg["centre"]
				var d := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.35, 0.25), 1.0 if rng.randf() < 0.6 else -1.0).normalized()
				var depth: float = float(rg["rz"]) + 0.004
				var so := _standoff(where)
				if so < 0.0:
					continue          # (under a coat's or gown's hanging tails: nothing to drive it through)
				var r := rng.randf_range(0.011, 0.016) * (1.2 if etype == "brute" else 1.0)
				Sculpt.stake(B.call(where, "wood"), c - d * (depth + rng.randf_range(0.03, 0.07) + so), c + d * (depth + rng.randf_range(0.08, 0.16) + so), r, rng)
				_wound(where, c + d * (depth + so), d, gore, r * 1.7)
				_wound(where, c - d * (depth + so), -d, gore, r * 1.7)
			"glass":
				# broken glass: a few jagged slivers close together (the back, an arm, the face)
				var where: String = ["chest", "chest", "arm_l", "arm_r", "fore_l", "fore_r", "head"][rng.randi() % 7]
				if showpiece and where == "head":
					where = "chest"
				if not pivots.has(where) or severed.has(where):
					continue
				var e := ZMesh.surface_point(etype, where, rng, func(p: Vector3, nr: Vector3) -> bool:
					if where == "head":
						return nr.z < -0.3 and p.y > -0.03
					if where == "chest":
						return p.y > 0.05
					return p.y < -0.04 and p.y > -0.22)
				if e.is_empty():
					continue
				var so := _standoff(where)
				if so < 0.0:
					continue          # (under a coat's or gown's hanging tails: nothing to drive it through)
				var big := 0.5 if where == "head" else 1.0
				for c in rng.randi_range(2, 4):
					var p: Vector3 = e[0] + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02)) * big
					var d := ((e[1] as Vector3) + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.6), rng.randf_range(-0.6, 0.6))).normalized()
					Sculpt.shard(B.call(where, "glass"), p - d * 0.01, d, (rng.randf_range(0.025, 0.06) + so) * big + 0.01, rng.randf_range(0.012, 0.024) * big, rng)
				_wound(where, (e[0] as Vector3) + (e[1] as Vector3) * so, e[1], gore, 0.008 * big)
			"rebar":
				# in at the chest, out of the back
				var e := ZMesh.surface_point(etype, "chest", rng, func(p: Vector3, nr: Vector3) -> bool:
					return nr.z < -0.6 and absf(p.x) < 0.12 and p.y > 0.04 and p.y < sh_y - 0.08)
				if e.is_empty():
					continue
				var p0: Vector3 = e[0]
				var d := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.3, 0.15), 1.0).normalized()
				var rg := ZMesh.ring(etype, "chest", p0.y - 0.02, p0.y + 0.02)
				var depth := maxf(((rg["centre"] as Vector3).z + float(rg["rz"]) - p0.z) / d.z, 0.08)
				var p1 := p0 + d * depth
				var so := _standoff("chest")
				var r := rng.randf_range(0.0055, 0.0075) * (1.25 if etype == "brute" else 1.0)
				Sculpt.rod(B.call("chest"), p0 - d * (rng.randf_range(0.04, 0.09) + so), p1 + d * (rng.randf_range(0.06, 0.13) + so), r, r, 6, true)
				_wound("chest", p0 - d * so, -d, gore, r * 1.9)
				_wound("chest", p1 + d * so, d, gore, r * 1.9)
			"stake":
				# a broken stake jutting from the back
				var e := ZMesh.surface_point(etype, "chest", rng, func(p: Vector3, nr: Vector3) -> bool:
					return nr.z > 0.6 and p.y > 0.05 and p.y < sh_y - 0.04)
				if e.is_empty():
					continue
				var nr: Vector3 = e[1]
				var d := (nr + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.2, 0.5), 0.0)).normalized()
				var so := _standoff("chest")
				var r := rng.randf_range(0.009, 0.013) * (1.2 if etype == "brute" else 1.0)
				Sculpt.rod(B.call("chest"), e[0] - d * 0.05, e[0] + d * (rng.randf_range(0.1, 0.18) + so), r, r * 0.45, 6)
				_wound("chest", e[0] + nr * so, nr, gore, r * 1.6)
			"nail":
				# hammered into a shoulder, an arm or a thigh; sometimes a row of them
				var where: String = ["chest", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r"][rng.randi() % 7]
				if not pivots.has(where) or severed.has(where):
					continue
				var e := ZMesh.surface_point(etype, where, rng, func(p: Vector3, nr: Vector3) -> bool:
					if where == "chest":
						return nr.y > 0.4 and absf(p.x) > 0.05 and absf(p.x) < sh_x and p.y > sh_y - 0.1
					if where.begins_with("leg"):
						return p.y < -0.1 and p.y > -0.36 and nr.y < 0.5
					return p.y < -0.04 and p.y > -0.2 and nr.y < 0.6)
				if e.is_empty():
					continue
				var so := _standoff(where)
				if so < 0.0:
					continue          # (under a coat's or gown's hanging tails: nothing to drive it through)
				var cnt := 1 if rng.randf() < 0.6 else rng.randi_range(2, 3)
				var step_d := (e[1] as Vector3).cross(Vector3.UP if absf((e[1] as Vector3).y) < 0.9 else Vector3.RIGHT).normalized()
				for c in cnt:
					var p: Vector3 = e[0] + step_d * (c * rng.randf_range(0.018, 0.026))
					var d := ((e[1] as Vector3) + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))).normalized()
					var r := rng.randf_range(0.0028, 0.0036)
					Sculpt.nail(B.call(where), p - d * 0.03, p + d * (rng.randf_range(0.018, 0.045) + so), r, rng.randf_range(0.0065, 0.009))
					_wound(where, p + (e[1] as Vector3) * so, e[1], gore, r * 2.2)
			"shard":
				# a jagged shard of metal in the back, a shoulder, a thigh, an upper arm
				var where: String = ["chest", "chest", "leg_l", "leg_r", "arm_l", "arm_r"][rng.randi() % 6]
				if not pivots.has(where) or severed.has(where):
					continue
				var e := ZMesh.surface_point(etype, where, rng, func(p: Vector3, nr: Vector3) -> bool:
					if where == "chest":
						return (nr.z > 0.5 or nr.y > 0.5) and p.y > 0.06
					if where.begins_with("leg"):
						return p.y < -0.08 and p.y > -0.34
					return p.y < -0.05 and p.y > -0.22)
				if e.is_empty():
					continue
				var so := _standoff(where)
				if so < 0.0:
					continue          # (under a coat's or gown's hanging tails: nothing to drive it through)
				var d := ((e[1] as Vector3) + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.5, 0.5))).normalized()
				Sculpt.shard(B.call(where), (e[0] as Vector3) - d * 0.02, d, rng.randf_range(0.05, 0.09) + so + 0.02, rng.randf_range(0.02, 0.034), rng)
				_wound(where, (e[0] as Vector3) + (e[1] as Vector3) * so, e[1], gore, 0.009)
			"skewer":
				# a sharpened rod run clean through a forearm, an upper arm or a thigh
				var where: String = ["fore_l", "fore_r", "arm_l", "arm_r", "leg_l", "leg_r"][rng.randi() % 6]
				if not pivots.has(where) or severed.has(where):
					continue
				var ys: Array = {"fore": [-0.04, -0.2], "arm_": [-0.06, -0.22], "leg_": [-0.1, -0.34]}[where.substr(0, 4)]
				var A: Vector3 = ZMesh.ring(etype, where, ys[0] - 0.02, ys[0] + 0.02)["centre"]
				var Bp: Vector3 = ZMesh.ring(etype, where, ys[1] - 0.02, ys[1] + 0.02)["centre"]
				var pr := ZMesh.profile(etype, [where], where, A, Bp)
				var h := rng.randf_range(0.3, 0.7)
				var th := rng.randf() * TAU
				var radial: Vector3 = (pr["u"] as Vector3) * cos(th) + (pr["v"] as Vector3) * sin(th)
				radial = (radial + (pr["t"] as Vector3) * rng.randf_range(-0.3, 0.3)).normalized()
				var c := A.lerp(Bp, h)
				var r1 := ZMesh.prof_r(pr, h, th)
				var r2 := ZMesh.prof_r(pr, h, th + PI)
				var so := _standoff(where)
				if so < 0.0:
					continue          # (under a coat's or gown's hanging tails: nothing to drive it through)
				var r := rng.randf_range(0.0042, 0.0058)
				Sculpt.rod(B.call(where), c - radial * (r2 + rng.randf_range(0.03, 0.06) + so), c + radial * (r1 + rng.randf_range(0.03, 0.06) + so), r, 0.0008, 6)
				_wound(where, c + radial * (r1 + so), radial, gore, r * 2.0)
				_wound(where, c - radial * (r2 + so), -radial, gore, r * 2.0)
			"head":
				# short nails and bolts in the skull (never long spikes): a few, close together
				if not pivots.has("head") or severed.has("head"):
					continue
				var e := ZMesh.surface_point(etype, "head", rng, func(p: Vector3, nr: Vector3) -> bool:
					return p.y > brow and nr.z > -0.45)
				if e.is_empty():
					continue
				var so := _standoff("head")
				for c in rng.randi_range(1, 3):
					var p: Vector3 = e[0] + Vector3(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.025, 0.025))
					var d := ((e[1] as Vector3) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.3), rng.randf_range(-0.3, 0.3))).normalized()
					var out := rng.randf_range(0.008, 0.022) + so
					if rng.randf() < 0.35:
						Sculpt.bolt(B.call("head"), p - d * 0.02, p + d * out, 0.0032)
					else:
						Sculpt.nail(B.call("head"), p - d * 0.02, p + d * out, 0.0026, rng.randf_range(0.0055, 0.0075))
					_wound("head", p + (e[1] as Vector3) * so, e[1], gore, 0.006)
	for key in built:
		var part: String = String(key).get_slice("|", 0)
		var kind: String = String(key).get_slice("|", 1)
		var mesh: ArrayMesh = (built[key] as Sculpt.Builder).commit()
		if mesh.get_surface_count() > 0:
			_far(_add(pivots[part], part, mesh, Vector3.ZERO, wood_m if kind == "wood" else (glass_m if kind == "glass" else rust), Vector3.ZERO, false, Vector3.ONE * s), IRON_FAR)


static var _pool := {}
static var _warm: Array = []
static var _warm_late: Array = []     # (built only between waves, a step at a time: wire over clothes)


## Sculpted meshes are built once (at unit size) and shared: every zombie picks
## one of a set of face variants, so a spawn costs next to nothing.
static func _cached(key: String, maker: Callable) -> Mesh:
	if not _pool.has(key):
		if _DBG_BUILD:
			print("POOL MISS ", key)
		_pool[key] = maker.call()
	return _pool[key]


## Everything prewarm_step does, at once (at the map's load: about half a second,
## most of it read from lodcache/), so no zombie mesh is ever built mid-wave.
static func prewarm_all() -> void:
	prewarm_step()
	while not _warm.is_empty():
		prewarm_step()
	# and every fabric: each is a 2048 px texture read from disk on first use, which
	# was most of a zombie's first-spawn hitch (an exported game lists the .import stubs)
	var seen := {}
	for f in DirAccess.get_files_at("res://assets/zombies"):
		var b := f.trim_suffix(".import")
		if b.begins_with("cloth_") and (b.ends_with(".png") or b.ends_with(".webp")) and not seen.has(b.get_basename()):
			seen[b.get_basename()] = true
			ZMesh.material(b.get_basename())
	for m in ["skin", "shade_skin", "cloth", "eyes", "eyes_shade", "eyes_dead", "teeth", "thread"]:
		ZMesh.material(m)
	ZMesh.shadow_material()


## The face for variant `vi` of a class: always the same face for the same pair.
static func prewarm_step() -> void:
	if not _pool.has("_warmed"):
		_pool["_warmed"] = true
		for kind in MESH_TYPES:
			_warm.append(["type", kind, ""])
			for p in ZMesh.PARTS:
				_warm.append(["piece", kind, p])
			if kind != "shade":
				_warm.append(["nojaw", kind, ""])
				_warm.append(["shadow", kind, ""])
			if kind == "shade":
				_warm.append(["item", kind, "pants_torn"])
				continue
			for item in ITEMS:
				_warm.append(["item", kind, item])
				for p in ZMesh.PARTS:
					_warm.append(["piece", kind, p, item])
			for at in ["fore_l", "fore_r", "arm_l", "arm_r", "leg_l", "leg_r", "shin_l", "shin_r", "chest", "neck", "head"]:
				for v in 3:
					_warm.append(["wire", kind, "mhwire|%s|%s|%d|" % [kind, at, v], at])
				for v in 2:
					for g in wire_over(at):
						_warm_late.append(["wire", kind, "mhwire|%s|%s|%d|%s" % [kind, at, v, g], at])
			# the chains, bare and over every garment that covers their spot
			for at in ["chest", "fore_l", "fore_r", "shin_l", "shin_r", "arm_l", "arm_r"]:
				for v in 3:
					for g in [""] + wire_over(at):
						_warm_late.append(["wire", kind, "mhchain|%s|%s|%d|%s" % [kind, at, v, g], at])
	var job: Array
	if not _warm.is_empty():
		job = _warm.pop_front()
	elif not _warm_late.is_empty():
		job = _warm_late.pop_front()         # (only ever reached between waves: prewarm_all stops at _warm)
	else:
		return
	var _wt := Time.get_ticks_usec()
	_warm_job(job)
	if OS.has_environment("GP_WARMDBG"):
		print("warm %s %.1f ms" % [str(job), (Time.get_ticks_usec() - _wt) / 1000.0])
	if _warm.is_empty() and _DBG_BUILD and not _pool.has("_warm_done"):
		_pool["_warm_done"] = true
		print("PREWARM DONE at %.1f s, %d meshes" % [Time.get_ticks_msec() / 1000.0, _pool.size()])


static func _warm_job(job: Array) -> void:
	match job[0]:
		"type":
			ZMesh.load_type(job[1])
		"item":
			ZMesh.load_item(job[1], job[2])
		"piece":
			ZMesh.piece(job[1], job[2], job[3] if job.size() > 3 else "")
		"nojaw":
			ZMesh.head_jawless(job[1], ZMesh.pivot_rest(ZMesh.load_type(job[1])["meta"], "jaw") + JAW_SINK)
		"shadow":
			ZMesh.shadow_proxy(job[1])
		"wire":
			var kind: String = job[1]
			var at: String = job[3]
			var key: String = job[2]
			_cached(key, func() -> Mesh: return _mh_wire(kind, at, key))


## A body made from the sculpted, skinned mesh (assets/zombies, built by
## tools/zbuild from the MakeHuman base mesh): the same pivots and springs as
## the procedural body, placed at the mesh's own joints, with a skeleton whose
## bones follow them. Each part also gets a hidden rigid piece of the body,
## shown when it comes apart (ragdolls, severed limbs).
func _build_mesh_model() -> void:
	var d := ZMesh.load_type(etype)
	var meta: Dictionary = d["meta"]
	var w: float = MESH_TYPES[etype]
	var rest := func(p: String) -> Vector3: return ZMesh.pivot_rest(meta, p)
	var rel := func(p: String, par: String) -> Vector3: return rest.call(p) - rest.call(par)
	var hips := _pivot(model, "hips", rest.call("hips"), 90.0, 8.0, Vector3(0, 0.02, 0))
	var chest := _pivot(hips, "chest", rel.call("chest", "hips"), 70.0, 6.0, Vector3(0, 0.3, 0))
	var head := _pivot(chest, "head", rel.call("head", "chest"), 60.0, 5.0, Vector3(0, 0.07, -0.05))
	jaw = Node3D.new()
	jaw.name = "jaw"
	head.add_child(jaw)
	jaw.position = rel.call("jaw", "head") * s
	jaw_rest = jaw.position
	for sfx in ["_l", "_r"]:
		var up := _pivot(chest, "arm" + sfx, rel.call("arm" + sfx, "chest"), 110.0, 9.0, Vector3(0, -0.14, 0))
		_pivot(up, "fore" + sfx, rel.call("fore" + sfx, "arm" + sfx), 120.0, 10.0, Vector3(0, -0.17, 0))
		var th := _pivot(hips, "leg" + sfx, rel.call("leg" + sfx, "hips"), 120.0, 10.0, Vector3(0, -0.22, 0))
		_pivot(th, "shin" + sfx, rel.call("shin" + sfx, "leg" + sfx), 130.0, 11.0, Vector3(0, -0.22, 0))
	# the skeleton: one bone per part, following its pivot
	skel = Skeleton3D.new()
	model.add_child(skel)
	skel.scale = Vector3.ONE * s
	var parent := {"chest": "hips", "head": "chest", "jaw": "head", "arm_l": "chest", "fore_l": "arm_l", "arm_r": "chest",
		"fore_r": "arm_r", "leg_l": "hips", "shin_l": "leg_l", "leg_r": "hips", "shin_r": "leg_r"}
	bone_nodes = []
	for p in ZMesh.PARTS:
		var bi := skel.add_bone(p)
		var r: Vector3 = rest.call(p)
		if parent.has(p):
			skel.set_bone_parent(bi, skel.find_bone(parent[p]))
			r = rel.call(p, parent[p])
		skel.set_bone_rest(bi, Transform3D(Basis.IDENTITY, r))
		bone_nodes.append(jaw if p == "jaw" else pivots[p])
	skel.reset_bone_poses()
	_bone_sc.clear()
	var _st := Time.get_ticks_usec()
	body_mi = MeshInstance3D.new()
	body_mi.mesh = d["mesh"]
	body_mi.layers = VIS_LAYER
	skel.add_child(body_mi)
	body_mi.skeleton = NodePath("..")
	body_mi.skin = skel.create_skin_from_rest_transforms()
	var tint := Color(rng.randf_range(0.88, 1.05), rng.randf_range(0.9, 1.04), rng.randf_range(0.86, 1.0))
	if etype == "shade":
		tint = Color(0.72, 0.68, 0.82)          # grey, bloodless, faintly violet
	elif etype == "brute":
		tint *= Color(0.95, 0.9, 1.0)
	elif etype == "runner":
		tint *= Color(1.04, 0.95, 0.92)
	tint = Color(snappedf(tint.r, 0.05), snappedf(tint.g, 0.05), snappedf(tint.b, 0.05))
	_face()
	body_mi.set_surface_override_material(0, ZMesh.material("shade_skin") if etype == "shade" else ZMesh.skin_for(tint))
	if etype == "shade":
		_shade_mats(body_mi)
	if lesser: _lesser_skin(body_mi, true)   # --- lesser: grave-pale skin, green eyes
	all_meshes.append(body_mi)
	body_mi.set_instance_shader_parameter("face_a", face_a)
	body_mi.set_instance_shader_parameter("face_b", face_b)
	part_meshes["body"] = []
	# the rigid pieces, hidden until the body comes apart
	for p in ZMesh.PARTS:
		if p == "jaw" and jaw_mode == 2:
			continue                      # (torn off already)
		# (a jawless head comes apart as it is, jaw drawn in: not the whole face back)
		var pm := ZMesh.head_jawless(etype, ZMesh.pivot_rest(d["meta"], "jaw") + JAW_SINK) if p == "head" and jaw_mode == 2 else ZMesh.piece(etype, p)
		if pm == null or pm.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.layers = VIS_LAYER
		mi.visible = false
		mi.set_meta("piece", true)
		mi.scale = Vector3.ONE * s
		mi.set_surface_override_material(0, ZMesh.material("shade_skin") if etype == "shade" else ZMesh.skin_for(tint))
		if lesser: _lesser_skin(mi, false)   # --- lesser: its pieces (ragdoll, severed parts) stay pale
		mi.set_instance_shader_parameter("face_a", face_a)
		mi.set_instance_shader_parameter("face_b", face_b)
		if etype == "shade":
			_shade_mats(mi)
		(jaw if p == "jaw" else pivots[p]).add_child(mi)
		var owner_part: String = "head" if p == "jaw" else p
		if not part_meshes.has(owner_part):
			part_meshes[owner_part] = []
		part_meshes[owner_part].append(mi)
	var _t_body := Time.get_ticks_usec() - _st
	_st = Time.get_ticks_usec()
	# clothes: skinned to the same skeleton, tinted; with their own pieces for ragdolls
	var wear: Array = []
	if etype == "shade":
		wear.append(["pants_torn", Color(0.16, 0.15, 0.17), "cloth"])     # rags of dark trousers; bare chest and feet
	else:
		wear = _outfit()
		if lesser: cloth_blood *= 0.4   # --- lesser: fresh from the grave, not from a fight
	# (the teeth are stained by the same blood: the body and its pieces carry the amount)
	body_mi.set_instance_shader_parameter("blood_amt", cloth_blood)
	for p in part_meshes:
		for m in part_meshes[p]:
			if is_instance_valid(m) and (m as Node).has_meta("piece"):
				(m as MeshInstance3D).set_instance_shader_parameter("blood_amt", cloth_blood)
	for wi in wear:
		var item: String = wi[0]
		var _ta := Time.get_ticks_usec()
		var it := ZMesh.load_item(etype, item)
		if it.is_empty():
			continue
		var _tb := Time.get_ticks_usec()
		var cmat := ZMesh.skin_for(wi[1], wi[2])
		if lesser: cmat = lesser_cloth_mat(wi[1], wi[2])   # --- lesser: greyed with grave dust (FIXER: and washed out)
		if _DBG_BUILD:
			print("    cloth %s/%s: load_item %.1f  skin_for %.1f ms" % [item, wi[2], (_tb - _ta) / 1000.0, (Time.get_ticks_usec() - _tb) / 1000.0])
		var cmi := MeshInstance3D.new()
		cmi.mesh = it["mesh"]
		cmi.layers = VIS_LAYER
		skel.add_child(cmi)
		cmi.skeleton = NodePath("..")
		cmi.skin = body_mi.skin
		cmi.set_surface_override_material(0, cmat)
		cmi.set_instance_shader_parameter("blood_amt", cloth_blood)
		all_meshes.append(cmi)
		cloth_mis.append(cmi)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # it hugs the body, whose shadow covers it
		cmi.lod_bias = 0.5      # Performance: its coarser levels sooner (the clothes were half a crowd's triangles)
		for p in ZMesh.PARTS:
			if p == "jaw" and jaw_mode == 2:
				continue                      # (a torn-off jaw takes what it wore with it: a scarf's chin)
			var pm := ZMesh.piece(etype, p, item)
			if pm == null or pm.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.layers = VIS_LAYER
			mi.visible = false
			mi.set_meta("piece", true)
			mi.set_meta("nocol", true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # (as it was worn: the body piece under it casts the shadow)
			mi.scale = Vector3.ONE * s
			mi.set_surface_override_material(0, cmat)
			mi.set_instance_shader_parameter("blood_amt", cloth_blood)
			(jaw if p == "jaw" else pivots[p]).add_child(mi)
			var op: String = "head" if p == "jaw" else p
			if not part_meshes.has(op):
				part_meshes[op] = []
			part_meshes[op].append(mi)
	if etype == "shade":
		# the pulsing pupils its stare and flash drive (shade.gd), in the glowing eyes
		for e in meta["eyes"]:
			var ep: Vector3 = Vector3(e[0], e[1], e[2]) - rest.call("head") + Vector3(0, 0, -0.0115)
			var pupil := _add(head, "head", _sph(0.0048, 0.0096, 6, 4), ep, Art.shade_eye_mat, Vector3.ZERO, false, Vector3(1, 1, 0.45))
			pupil.set_meta("eye", true)
	var _t_cloth := Time.get_ticks_usec() - _st
	_st = Time.get_ticks_usec()
	_wire_and_spikes()
	var _t_wire := Time.get_ticks_usec() - _st
	_st = Time.get_ticks_usec()
	if _iron_job.is_empty():
		_merge_details()          # (else after the iron, see _finish_iron)
	var _t_merge := Time.get_ticks_usec() - _st
	_sync_bones()
	_shadow_stand_in.call_deferred()
	if _DBG_BUILD:
		print("  build parts: body+pieces %.1f  clothes %.1f  wire %.1f  merge %.1f ms" % [_t_body / 1000.0, _t_cloth / 1000.0, _t_wire / 1000.0, _t_merge / 1000.0])


## Performance: the wire, spikes and wounds on each body part were a separate
## mesh each (about 20 extra draw calls per zombie, a crowd's worth adding
## up fast). Merge them per part and material into one mesh on that part's
## pivot; the part lists (severing, ragdolls, hit flash) get the merged mesh.
func _merge_details() -> void:
	for part in part_meshes.keys():
		var groups := {}
		for m in part_meshes[part]:
			if not is_instance_valid(m):
				continue
			var mi := m as MeshInstance3D
			if mi.mesh == null or not mi.has_meta("nocol") or mi.has_meta("piece") or mi.has_meta("eye") or mi.material_override == null:
				continue
			var key := "%d|%d|%.1f" % [mi.get_parent().get_instance_id(), mi.material_override.get_instance_id(), mi.visibility_range_end]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(mi)
		for key in groups:
			var g: Array = groups[key]
			if g.size() < 2:
				continue
			var par := (g[0] as Node3D).get_parent() as Node3D
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for mi in g:
				st.append_from((mi as MeshInstance3D).mesh, 0, (mi as Node3D).transform)
			var out := MeshInstance3D.new()
			out.mesh = st.commit()
			out.material_override = (g[0] as MeshInstance3D).material_override
			out.layers = (g[0] as MeshInstance3D).layers
			out.visibility_range_end = (g[0] as MeshInstance3D).visibility_range_end
			out.visibility_range_end_margin = (g[0] as MeshInstance3D).visibility_range_end_margin
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			out.set_meta("nocol", true)
			par.add_child(out)
			for mi in g:
				part_meshes[part].erase(mi)
				all_meshes.erase(mi)
				(mi as Node).queue_free()
			part_meshes[part].append(out)
			all_meshes.append(out)


## The Shade's eyes burn violet, and what sews its mouth shut is black thread.
func _shade_mats(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for si in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(si)
		if m == ZMesh.material("teeth"):
			mi.set_surface_override_material(si, ZMesh.material("thread"))
		elif m == ZMesh.material("eyes"):
			mi.set_surface_override_material(si, ZMesh.material("eyes_shade"))


## Pose the skeleton from the pivots (called every frame the body animates).
var _bone_sc := PackedFloat32Array()   # the scale each bone was last given (set again only when it changes)


func _sync_bones() -> void:
	if skel == null:
		return
	if _bone_sc.size() != bone_nodes.size():
		_bone_sc.resize(bone_nodes.size())
		_bone_sc.fill(-1.0)
	for i in bone_nodes.size():
		var n: Node3D = bone_nodes[i]
		if not is_instance_valid(n):
			continue
		var gone: bool = severed.has(ZMesh.PARTS[i]) or (ZMesh.PARTS[i] == "jaw" and (severed.has("head") or jaw_mode == 2))
		var sc := 0.001 if gone else 1.0
		if jaw_mode == 2 and n == jaw and not severed.has("head"):
			# torn off: what's left of it drawn in to a point behind the lower lip line
			# (not up to its pivot at the nose, which would drag the face up)
			skel.set_bone_pose_position(i, jaw_rest / s + JAW_SINK)
			skel.set_bone_pose_rotation(i, Quaternion.IDENTITY)
			sc = 0.001
		else:
			skel.set_bone_pose_position(i, n.position / s)
			skel.set_bone_pose_rotation(i, n.quaternion)
		if sc != _bone_sc[i]:
			_bone_sc[i] = sc
			skel.set_bone_pose_scale(i, Vector3.ONE * sc)
	# a torn-off ear folds in along the head's own sideways axis (zskin head_x)
	if face_b.w > 0.0 and body_mi and body_mi.visible and pivots.has("head"):
		var hx: Vector3 = (body_mi.global_basis.inverse() * (pivots["head"] as Node3D).global_basis).x
		body_mi.set_instance_shader_parameter("head_x", hx.normalized())


func sync_bones() -> void:
	_sync_bones()


## A material of its own for this body's eyes (the menu corpse flickers them).
func own_eye_material() -> ShaderMaterial:
	if body_mi == null or body_mi.mesh == null:
		return null
	var m: ShaderMaterial = ZMesh.material("eyes").duplicate()
	for si in body_mi.mesh.get_surface_count():
		if body_mi.mesh.surface_get_material(si) == ZMesh.material("eyes"):
			body_mi.set_surface_override_material(si, m)
	return m


## For corpses: the eyes don't glow.
func dead_eyes() -> void:
	if body_mi and body_mi.mesh:
		for si in body_mi.mesh.get_surface_count():
			if body_mi.mesh.surface_get_material(si) == ZMesh.material("eyes"):
				body_mi.set_surface_override_material(si, ZMesh.material("eyes_dead"))


## Performance: the body's shadow is drawn from a stand-in (ZMesh.shadow_proxy: one of its
## coarser levels, about 800 triangles, skinned to the same skeleton, so it moves, bends and
## loses limbs with it) instead of the whole body in every shadow pass. Made a frame late, and
## only for the crowd: the menu corpse and the charnel house's dead are taken out of the
## "enemy" group as they're made and keep the body's own (or none). The Shade blinks its flesh
## in and out (shade.gd), so it keeps the body's own too.
func _shadow_stand_in() -> void:
	if dead or shadow_mi != null or body_mi == null or not body_mi.visible or etype == "shade" or not is_in_group("enemy"):
		return
	if body_mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	var pm := ZMesh.shadow_proxy(etype)
	if pm == null:
		return
	shadow_mi = MeshInstance3D.new()
	shadow_mi.mesh = pm
	shadow_mi.layers = body_mi.layers
	shadow_mi.material_override = ZMesh.shadow_material()
	shadow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	skel.add_child(shadow_mi)
	shadow_mi.skeleton = NodePath("..")
	shadow_mi.skin = body_mi.skin
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The body comes apart: hide the skinned mesh, show the rigid pieces.
func _to_pieces() -> void:
	if body_mi == null:
		return
	body_mi.visible = false
	if shadow_mi != null:
		shadow_mi.visible = false
	var lit := ZMesh.material("eyes")
	for k in part_meshes:
		for m in part_meshes[k]:
			if is_instance_valid(m) and m.has_meta("piece") and (m as MeshInstance3D).mesh:
				var mm: Mesh = (m as MeshInstance3D).mesh
				for si in mm.get_surface_count():
					if mm.surface_get_material(si) == lit:
						(m as MeshInstance3D).set_surface_override_material(si, ZMesh.material("eyes_dead"))
	for c in cloth_mis:
		if is_instance_valid(c):
			(c as MeshInstance3D).visible = false
	for k in part_meshes:
		for m in part_meshes[k]:
			if is_instance_valid(m) and m.has_meta("piece"):
				(m as MeshInstance3D).visible = true


## Barbed wire wound round a part of a sculpted body type, fitted to its real
## shape (ZMesh.profile: the skin's distance round the axis, slice by slice), not
## a bounding ellipse: on bare skin it bites in (the strands half sunk where it's
## tightest) and is sometimes threaded right through the flesh, going in and coming
## out again; over clothes (class: how far they stand off, 7 mm steps) it's pulled
## tight against them. Wound by hand: the pitch wanders, and half the time it goes
## down the limb and partway back up, crossing itself; the cut ends stick out. The
## torso's wraps can run diagonally, and a crown is wound round the skull. The
## wounds where it goes in and out are on the mesh's "wounds" meta.
static func _mh_wire(kind: String, at: String, key: String) -> Mesh:
	var _tw := Time.get_ticks_usec()
	var kp := key.split("|")
	var is_chain := kp[0] == "mhchain"
	var over: String = kp[4] if kp.size() > 4 else ""
	var var_i := int(kp[3]) if kp.size() > 3 else 0
	var bare := over == ""
	var wr := RandomNumberGenerator.new()
	wr.seed = hash("|".join(kp.slice(0, 4)))          # (the same wrap whatever it's over)
	var meta: Dictionary = ZMesh.load_type(kind)["meta"]
	var part := "chest" if at == "neck" else at
	var parts := [part]
	var y0: float
	var y1: float
	var turns := wr.randf_range(2.2, 3.4)
	var hs := 0.1
	var he := 0.9
	match at:
		"fore_l", "fore_r":
			y0 = -0.03
			y1 = -0.21
		"arm_l", "arm_r":
			y0 = -0.05
			y1 = -0.24
		"leg_l", "leg_r":
			y0 = -0.08
			y1 = -0.38
		"shin_l", "shin_r":
			y0 = -0.07
			y1 = -0.33
		"chest":
			# (the mid and lower chest: a hunched head hangs low over the collarbones)
			y0 = 0.0
			y1 = ZMesh.pivot_rest(meta, "arm_l").y - ZMesh.pivot_rest(meta, "chest").y - 0.12
			turns = wr.randf_range(1.6, 2.4)
		"head":
			y0 = 0.055
			y1 = 0.115
			turns = wr.randf_range(1.2, 1.6)
			hs = 0.35
			he = 0.6
		_:
			# (fitted to the neck alone: the chin and jaw hang down to ~10 cm under the head's
			# pivot and 15 cm forward, and the head pitches forward on its own while the coil
			# rides on the chest; so it's the lower neck, under where the chin can come)
			var hy: float = ZMesh.pivot_rest(meta, "head").y - ZMesh.pivot_rest(meta, "chest").y
			y0 = hy - 0.17
			y1 = hy - 0.1
			parts = ["chest"]
			turns = wr.randf_range(1.6, 2.2)
			hs = 0.25
			he = 0.72
	var A: Vector3 = ZMesh.ring(kind, part, y0 - 0.02, y0 + 0.02)["centre"]
	var Bp: Vector3 = ZMesh.ring(kind, part, y1 - 0.02, y1 + 0.02)["centre"]
	if at == "chest" and var_i > 0:
		# wound on the slant, over one shoulder and under the other arm (kept a little
		# lower: a slanted ring rises on one side, and a hunched head hangs close above it)
		A.y -= 0.03
		Bp.y -= 0.05
		var mid := (A + Bp) * 0.5
		var ax := (Bp - A).rotated(Vector3.BACK, 0.36 * (1.0 if var_i == 1 else -1.0))
		A = mid - ax * 0.5
		Bp = mid + ax * 0.5
	# the skin's real shape, and the garment's over it (finely sliced, so it hugs both)
	var pr := ZMesh.profile(kind, parts, part, A, Bp, 22, 40)
	var prg := ZMesh.profile(kind, parts, part, A, Bp, 22, 40, over) if not bare else pr
	var t: Vector3 = pr["t"]
	var u: Vector3 = pr["u"]
	var v: Vector3 = pr["v"]
	var L: float = pr["len"]
	var cross := wr.randf() < 0.5 and at != "head"
	var ph := wr.randf() * TAU
	var dives: Array = []
	if is_chain:
		turns = maxf(turns * 0.55, 1.15)        # (a chain: fewer, looser turns)
	elif wr.randf() < (0.6 if bare else 0.35):
		for q in wr.randi_range(1, 2):
			dives.append([wr.randf_range(0.15, 0.85), wr.randf_range(0.03, 0.055), wr.randf_range(0.014, 0.024)])
	# where the wire is at a fraction f along it: [point, outward direction, skin radius]
	var place := func(f: float, dive: bool) -> Array:
		var th := ph + f * turns * TAU
		var h := lerpf(hs, he, f)
		if cross:
			h = lerpf(hs, he, f / 0.68) if f < 0.68 else lerpf(he, lerpf(hs, he, 0.45), (f - 0.68) / 0.32)
		h += 0.025 * sin(th * 0.5 + ph)
		var rs := ZMesh.prof_r(pr, h, th)
		var rg := ZMesh.prof_r(prg, h, th)
		# on skin it bites in (mostly sunk, where it's pulled tightest); over cloth it's drawn
		# tight, pressing into it; where a sleeve ends it goes from one to the other
		var cloth := smoothstep(0.002, 0.006, rg - rs)
		var on_skin := rs + 0.0046 - (0.003 + 0.004 * (0.5 + 0.5 * sin(th * 1.3 + ph * 2.0)))
		var on_cloth := rg + 0.0046 - 0.0045
		var rad := lerpf(on_skin, on_cloth, cloth)
		if is_chain:
			rad = rg + 0.009             # (a chain lies on top: links don't bite in)
		if dive and cloth < 0.1:
			for dv in dives:
				var x := (f - float(dv[0])) / float(dv[1])
				if absf(x) < 1.0:
					rad -= float(dv[2]) * (0.5 + 0.5 * cos(x * PI))
		var radial := u * cos(th) + v * sin(th)
		return [A + t * (h * L) + radial * rad, radial, rs, cloth]
	var n := int(turns * 56.0)
	var path := PackedVector3Array()
	for i in n + 1:
		path.append((place.call(float(i) / n, true) as Array)[0])
	# the cut ends, sticking out a little
	var e0: Array = place.call(0.0, false)
	var e1: Array = place.call(1.0, false)
	path.insert(0, path[0] - (path[1] - path[0]).normalized() * 0.014 + (e0[1] as Vector3) * 0.012)
	path.append(path[path.size() - 1] + (path[path.size() - 1] - path[path.size() - 2]).normalized() * 0.016 + (e1[1] as Vector3) * 0.014)
	var mesh := Sculpt.chain(path, wr.randi()) if is_chain else Sculpt.barbed_wire(path, wr.randi())
	var wounds: Array = []
	for dv in dives:
		# (only where it actually went in: on bare skin)
		if float((place.call(float(dv[0]), false) as Array)[3]) > 0.1:
			continue
		for side in [-0.8, 0.8]:
			var pl: Array = place.call(clampf(float(dv[0]) + side * float(dv[1]), 0.0, 1.0), false)
			var radial: Vector3 = pl[1]
			wounds.append([A + t * ((pl[0] as Vector3) - A).dot(t) + radial * float(pl[2]), radial])
	mesh.set_meta("wounds", wounds)
	if _DBG_BUILD:
		print("    wire mesh %s: %.1f ms, %d tris" % [key, (Time.get_ticks_usec() - _tw) / 1000.0, mesh.surface_get_array_index_len(0) / 3 if mesh.get_surface_count() > 0 else 0])
	return mesh


## A tapered limb segment from a to b (model units), oriented along the segment.
func _bone(parent: Node3D, part: String, a: Vector3, b: Vector3, ra: float, rb: float, material: Material, segs: int = 6) -> MeshInstance3D:
	var mi := _add(parent, part, _cyl(rb, ra, a.distance_to(b), segs), (a + b) * 0.5, material, Vector3.ZERO, false)
	var y := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	mi.basis = Basis(x, y, x.cross(y).normalized())
	return mi


# ------------------------------------------------------------------ logic

func apply_slow(t: float) -> void:
	slow_t = maxf(slow_t, t)


func _player_los(p: Node3D) -> bool:
	var from := global_position + Vector3.UP * 1.45 * s
	var to := p.global_position + Vector3.UP * 1.3
	return Game.raycast(from, to, Game.L_WORLD | Game.L_BUILD).is_empty()


## Nearest living player (the local one or a teammate's avatar), re-picked twice a second.
func _target() -> Node3D:
	_target_t -= get_physics_process_delta_time()
	if _target_t <= 0.0 or _target_node == null or not is_instance_valid(_target_node) or _target_node.dead:
		_target_t = 0.5
		_target_node = null
		var bd := 1e9
		for pl in Net.alive_players():
			var d: float = (pl as Node3D).global_position.distance_squared_to(global_position)
			if d < bd:
				bd = d
				_target_node = pl
	return _target_node


## Snapshot flags: 1 attacking, 2 knocked down, 4 staggered just now, 8 burning, bits 4-7 fall direction.
func net_flags_out() -> int:
	if lich != null: return lich.flags_out()   # --- lich: its state code (bits 0-2), bit 3 stooped (FIXER)
	if manpig != null: return manpig.flags_out()   # --- manpig: its state code (bits 0-3)
	return (1 if attacking > 0.0 else 0) | (2 if down_t > 0.0 else 0) | (4 if lurch_t > 0.0 else 0) | (8 if burn_t > 0.0 else 0) | ((fall_dir & 15) << 4)


var net_vel := Vector3.ZERO     # estimated from snapshots, for extrapolating between them
var _net_ms := 0


func net_update(pos: Vector3, yaw: float, spd: float, flags: int, ms: int = 0) -> void:
	if ms > _net_ms and _net_ms > 0:
		var dt := float(ms - _net_ms) / 1000.0
		if dt > 0.02 and dt < 0.5:
			var v := (pos - net_pos) / dt
			net_vel = net_vel.lerp(v, 0.6) if v.length() < 12.0 else Vector3.ZERO
	_net_ms = ms
	net_pos = pos
	net_yaw = yaw
	net_speed = spd
	if lich != null: lich.net_flags(flags); net_flags = flags; return   # --- lich
	if manpig != null: manpig.net_flags(flags); net_flags = flags; return   # --- manpig
	if flags & 1 and not (net_flags & 1):
		attacking = ATTACK_TIME
		_pick_attack()
		mouth = 1.0
	fall_dir = (flags >> 4) & 15
	if flags & 2 and not (net_flags & 2):
		_fall_fx()
		if _DBG_IMPACT:
			print("PUPPET knocked down (fall dir %d)" % fall_dir)
	down_t = 1.0 if flags & 2 else 0.0
	if flags & 4 and not (net_flags & 4):
		_lurch_visual(_fall_vec())
	if flags & 8:
		burn_t = maxf(burn_t, 0.3)        # the host says it's burning: keep its fire going
		if Time.get_ticks_msec() - _burn_seen_ms > BURN_SEEN_MS:
			burn_tier = net_burn_tier     # (no fire seen here on it just now: in the colour the host says)
		_burn_vis(burn_tier)
	net_flags = flags


func _puppet_process(delta: float) -> void:
	if lich != null: lich.puppet_tick(delta); return   # --- lich
	if manpig != null: manpig.puppet_tick(delta); return   # --- manpig
	time += delta
	flash_t -= delta
	pain_cd -= delta
	if rising > 0.0:
		if lesser: _lesser_rise(delta)   # --- lesser: a green burst (not the dirt puff), out in 1.0 s
		if rising >= 1.0:
			Fx.particles(global_position + Vector3.UP * 0.1, Vector3.UP, Color(0.2, 0.17, 0.12), 14, 2.5, 50.0, 1.0, 0.1)
			Fx.decal(global_position, Vector3.UP, "scorch", 1.4 * s)
		rising -= delta * 0.7
		model.position.y = -1.95 * s * maxf(rising, 0.0) * maxf(rising, 0.0)
		_sp_off[springs["chest"]] = Vector3(sin(time * 9.0) * 0.12 * rising, 0, sin(time * 7.0) * 0.18 * rising)
		mouth = 0.6
		if rising < 0.45:
			collision_layer = Game.L_ENEMY
		if rising <= 0.0:
			model.position.y = 0.0
	elif collision_layer == 0:
		collision_layer = Game.L_ENEMY
	attacking = maxf(attacking - delta, 0.0)
	groan_t -= delta
	if groan_t <= 0.0:
		groan_t = randf_range(2.0, 5.0)   # the PS2 moans are ~2 s (were ~5), so moan more often to keep the crowd continuous
		mouth = 0.8
		_vocal(_idle_voice(), -3.0 if etype != "brute" else 1.0, 45.0)
	# glide toward where the host's zombie is now: the last snapshot plus a short
	# extrapolation along its velocity (snap if it jumped far, e.g. a knockback)
	var ahead := clampf(float(Time.get_ticks_msec() - _net_ms) / 1000.0, 0.0, 0.15)
	var to := (net_pos + net_vel * ahead) - global_position
	if shade != null and to.length() > 2.0:
		var old := global_position
		global_position = net_pos
		rotation.y = net_yaw
		shade.blink_fx(old, net_pos)
		_animate(delta, 0.0)
		return
	if to.length() > 3.0:
		global_position = net_pos
	else:
		global_position += to * minf(1.0, delta * 12.0)
	rotation.y = lerp_angle(rotation.y, net_yaw, minf(1.0, delta * 10.0))
	_down_visual(delta)
	_animate(delta, net_speed if down_vis <= 0.0 else 0.0)


func _physics_process(delta: float) -> void:
	if _ptime:
		var t0 := Time.get_ticks_usec()
		_physics_body(delta)
		var us := Time.get_ticks_usec() - t0
		_prof["total"] = _prof.get("total", 0) + us
		_prof["n"] = _prof.get("n", 0) + 1
		if Time.get_ticks_msec() - int(_prof.get("t", 0)) > 3000:
			var n: int = maxi(int(_prof["n"]), 1)
			print("ZPROF per zombie-tick: total %.3f ms, animate %.3f ms (%d ticks)" % [_prof["total"] / 1000.0 / n, _prof.get("anim", 0) / 1000.0 / n, n])
			_prof.clear()
			_prof["t"] = Time.get_ticks_msec()
		if us > 3000:
			print("ZSLOW %.1f ms %s tgt=%s repath=%.2f stuck=%d smart=%s" % [us / 1000.0, etype, str(agent.target_position.snapped(Vector3.ONE)), repath, stuck_n, smart])
		return
	if Game.hitch_on:
		var t1 := Time.get_ticks_usec()
		_physics_body(delta)
		Game.pa("zombies", Time.get_ticks_usec() - t1)
		return
	_physics_body(delta)


var _ptime := OS.has_environment("GP_ZTIME")
# the debug logs' switches, read once (some were asked on every tick or every hit)
static var _DBG_BUILD := OS.has_environment("GP_BUILDTIME")
static var _DBG_COLL := OS.has_environment("GP_COLL")
static var _DBG_IMPACT := OS.has_environment("GP_IMPACT")
static var _DBG_CUT := OS.has_environment("GP_CUT")
static var _DBG_AI := OS.has_environment("GP_AI")
static var _DBG_SMART := OS.has_environment("GP_SMART")
static var _DBG_NOSPIKE := OS.has_environment("GP_NOSPIKE")
static var _prof := {}


## Where every zombie is, gathered once per physics frame and shared (each one
## used to fetch the whole group and walk it every tick: a crowd squared).
static var _crowd_frame := -1
static var _crowd_pos := PackedVector3Array()


static func _crowd(tree: SceneTree) -> PackedVector3Array:
	var f := Engine.get_physics_frames()
	if f != _crowd_frame:
		_crowd_frame = f
		_crowd_pos.clear()
		for e in tree.get_nodes_in_group("enemy"):
			_crowd_pos.append((e as Node3D).global_position)
	return _crowd_pos


var _still_n := 0      # ticks it has stood dead still (see the slide in _physics_body)


## Path queries are the costliest thing a zombie does (a long route over a big
## navmesh can take over 10 ms): they share a budget of time per physics frame
## (the first always goes, and never more than four), the rest wait a frame or
## two, so a crowd's re-routes never land on the same frame.
const PATH_BUDGET_US := 1500
static var _path_frame := -1
static var _path_used := 0
static var _path_us := 0


func _path_slot() -> bool:
	var f := Engine.get_physics_frames()
	if f != _path_frame:
		_path_frame = f
		_path_used = 0
		_path_us = 0
	return _path_used == 0 or (_path_used < 4 and _path_us < PATH_BUDGET_US)


## The route it has, and what it was for. Most re-routes only found the same
## route again (the goal had hardly moved: 83-87 % of them), so a zombie only
## asks for a new one when the goal has moved on 0.75 m, the route has run out,
## the navmesh or its nav layers changed, the crowd has shoved it past or off
## the leg it was on, or every 3 s anyway.
var _route_goal := Vector3.INF
var _route_t := 0.0
var _route_iter := -1
var _route_layers := 0


func _route_fresh(goal: Vector3) -> bool:
	if _route_goal == Vector3.INF or goal.distance_squared_to(_route_goal) >= 0.5625 \
			or time - _route_t >= 3.0 or _route_layers != agent.navigation_layers \
			or _route_iter != NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) \
			or agent.is_navigation_finished():
		return false
	var path := agent.get_current_navigation_path()
	var i := agent.get_current_navigation_path_index()
	if i <= 0 or i >= path.size():
		return true
	var flat := Vector3(1, 0, 1)
	var a := path[i - 1] * flat
	var leg := path[i] * flat - a
	var me := global_position * flat - a
	var l2 := leg.length_squared()
	if l2 < 0.0001:
		return true
	var u := me.dot(leg) / l2
	# past the waypoint it was heading for (it would turn back for it), or a metre off its leg
	return u < 1.0 and (me - leg * clampf(u, 0.0, 1.0)).length_squared() < 1.0


## The re-route timer ran out: route to `goal` (snapped onto the navmesh first
## with `snap`) unless the route it has still leads there, and set the timer to
## `every`. False: no path budget left this frame, it asks again next frame.
func _reroute(goal: Vector3, every: float, snap: bool = false) -> bool:
	if not _route_fresh(goal):
		if not _path_slot():
			return false
		var t0 := Time.get_ticks_usec()
		var nm := agent.get_navigation_map()
		agent.target_position = NavigationServer3D.map_get_closest_point(nm, goal) if snap else goal
		agent.get_next_path_position()          # (the query runs here: charged to this frame)
		_path_used += 1
		_path_us += Time.get_ticks_usec() - t0
		_route_goal = goal
		_route_t = time
		_route_layers = agent.navigation_layers
		_route_iter = NavigationServer3D.map_get_iteration_id(nm)
	repath = every
	return true


func _physics_body(delta: float) -> void:
	if dead:
		return
	if burn_t > 0.0 or _burn_fx != null:
		_burn_process(delta)
		if dead:
			return
	if puppet:
		_puppet_process(delta)
		return
	time += delta
	if lich != null: lich.host_tick(delta); return   # --- lich
	if manpig != null: manpig.host_tick(delta); return   # --- manpig
	if shade != null:
		groan_t -= delta
		flash_t -= delta
		pain_cd -= delta
		if groan_t <= 0.0:
			groan_t = randf_range(3.0, 7.0)
			_vocal(_idle_voice(), -2.0, 40.0)
		shade.host_tick(delta)
		return
	var p: Node3D = _target()
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = -0.5
	if global_position.y < -20.0:
		hp = 0.0
		_die(Vector3.UP, 0.0, "chest", global_position, false)
		return

	if rising > 0.0:
		if lesser: _lesser_rise(delta)   # --- lesser: a green burst (not the dirt puff), out in 1.0 s
		if rising >= 1.0:
			Fx.particles(global_position + Vector3.UP * 0.1, Vector3.UP, Color(0.2, 0.17, 0.12), 14, 2.5, 50.0, 1.0, 0.1)
			Fx.decal(global_position, Vector3.UP, "scorch", 1.4 * s)
		rising -= delta * 0.7
		model.position.y = -1.95 * s * maxf(rising, 0.0) * maxf(rising, 0.0)
		_sp_off[springs["chest"]] = Vector3(sin(time * 9.0) * 0.12 * rising, 0, sin(time * 7.0) * 0.18 * rising)
		mouth = 0.6
		if rising < 0.45:
			collision_layer = Game.L_ENEMY
		_animate(delta, 0.0)
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		if rising <= 0.0:
			model.position.y = 0.0
			if randf() < 0.5:
				_vocal("zmoan", -1.0)
		return

	if collision_layer == 0:
		collision_layer = Game.L_ENEMY
	lurch_t -= delta
	if down_t > 0.0 or down_vis > 0.0:
		_down_process(delta)
		return
	stagger -= delta
	slow_t -= delta
	attack_cd -= delta
	groan_t -= delta
	flash_t -= delta
	pain_cd -= delta
	los_t -= delta
	if groan_t <= 0.0:
		groan_t = randf_range(2.0, 5.0)   # the PS2 moans are ~2 s (were ~5), so moan more often to keep the crowd continuous
		if tactic != "lurk" and tactic != "stalk":   # an ambusher keeps quiet
			mouth = 0.8
			_vocal(_idle_voice(), -3.0 if etype != "brute" else 1.0, 45.0)

	var to_p := Vector3.ZERO
	var dist := 999.0
	var player_ok: bool = p != null and is_instance_valid(p) and not p.dead
	if player_ok:
		to_p = p.global_position - global_position
		to_p.y = 0.0
		dist = to_p.length()
		if los_t <= 0.0:
			los_t = 0.2
			los_cache = _player_los(p)

	var desired := Vector3.ZERO
	if attacking > 0.0:
		var prev := attacking
		attacking -= delta
		if prev > ATTACK_TIME * 0.45 and attacking <= ATTACK_TIME * 0.45 and not hit_done:
			hit_done = true
			_attack_hit()
		if is_instance_valid(attack_target) and attack_target != p:
			var td: Vector3 = attack_target.global_position - global_position
			td.y = 0.0
			last_dir = td.normalized() if td.length() > 0.01 else last_dir
		elif player_ok:
			last_dir = to_p.normalized()
	elif player_ok and dist < attack_range and los_cache and attack_cd <= 0.0:
		_start_attack(p)
	elif attack_target != null and is_instance_valid(attack_target) and attack_cd <= 0.0 and _in_reach(attack_target):
		_start_attack(attack_target)
	elif _door_valid():
		door_t -= delta
		var dpos: Vector3 = door_goal.global_position
		var dn: Vector3 = door_goal.global_basis.z
		# stand on the far side of the door from whoever we're after
		var side := signf((global_position - dpos).dot(dn))
		if player_ok:
			side = -signf((p.global_position - dpos).dot(dn))
		if side == 0.0:
			side = 1.0
		var stand := dpos + dn * side * 1.0
		var flat := (dpos - global_position) * Vector3(1, 0, 1)
		if flat.length() < 1.9:
			attack_target = door_goal
			last_dir = flat.normalized()
			if attack_cd <= 0.0:
				_start_attack(door_goal)
		else:
			repath -= delta
			if repath <= 0.0:
				_reroute(stand, 0.4)
			var nxt := agent.get_next_path_position()
			desired = (nxt - global_position) * Vector3(1, 0, 1)
			if desired.length() < 0.05:
				desired = (stand - global_position) * Vector3(1, 0, 1)
			desired = desired.normalized()
			last_dir = desired
	elif player_ok and _tactics(delta, p, dist):
		desired = Vector3.ZERO           # lurking in cover: silent, still, watching
		last_dir = to_p.normalized() if to_p.length() > 0.01 else last_dir
	# --- lesser (LESSER): a cutoff waits at its choke for its target (lich_hold)
	elif player_ok and lesser and _lesser_holding(delta, dist):
		desired = Vector3.ZERO
		last_dir = to_p.normalized() if to_p.length() > 0.01 else last_dir
	# --- /lesser
	elif player_ok:
		repath -= delta
		if repath <= 0.0:
			# far off, the route hardly changes between looks: look less often. (A smart
			# one's goal is snapped onto the navmesh: _smart_route asks whether its route
			# reaches it; the Lich's orders are on the navmesh already)
			var goal := _chase_goal(p, dist)
			if _reroute(goal, randf_range(0.35, 0.6) * (1.0 if dist < 25.0 else (2.0 if dist < 50.0 else 3.0)), smart and goal != lich_goal) and smart:
				_smart_route(delta)
		var next := agent.get_next_path_position()
		desired = next - global_position
		desired.y = 0.0
		if (dist < 4.0 and los_cache) or desired.length() < 0.05:
			desired = to_p
		desired = desired.normalized()
		var sep := Vector3.ZERO
		var crowd := _crowd(get_tree())
		var me := global_position
		for q in crowd:
			var dx := me.x - q.x
			var dz := me.z - q.z
			var l2 := dx * dx + dz * dz
			if l2 < 1.0 and l2 > 0.000001:       # (itself is at distance 0: skipped)
				var l := sqrt(l2)
				sep += Vector3(dx, 0.0, dz) / l * (1.0 - l)
		desired = (desired + sep * 1.6).normalized() if desired.length() > 0.0 else sep
		if desired.length() > 0.0 and dist > 3.5 and not crawling:
			# it can't hold a line: it weaves and veers as it comes (less once it's locked on)
			var wv := (0.13 * sin(time * 0.83 + seed_f * 5.0) + 0.07 * sin(time * 1.9 + seed_f * 2.0)) * looseness * (1.0 - rage * 0.6)
			desired = desired.rotated(Vector3.UP, wv * (0.5 if etype == "runner" else 1.0))
		if unstick_t > 0.0:
			desired = unstick_dir
		if desired.length() > 0.01:
			last_dir = desired

	var spd := speed
	if stagger > 0.0:
		spd *= 0.15
	if slow_t > 0.0:
		spd *= 0.4
	if limp > 0.0:
		spd *= 1.0 - limp * 0.5
	if crawling:
		# how fast it drags itself: its old pace, how many legs and arms it has left,
		# and it surges with each pull
		var arm_k: float = [0.35, 0.65, 1.0][arms_left()]
		spd = speed * (0.42 if legs_left() == 1 else 0.3) * arm_k
		spd *= 0.55 + 0.9 * maxf(0.0, sin(phase * 2.0 * STRIDE_K))
	if charge_t > 0.0:
		spd *= 1.55                      # breaking cover: a sudden burst
	elif not crawling:
		spd *= cad                       # its broken cadence (stalls and lurches)
	if attacking > 0.0:
		spd = 0.0
	# walking speed is kept apart from the shove, so a knock is never fed back
	# into the stride and added again next frame (that compounded every hit)
	walk_v = walk_v.move_toward(desired * spd, 12.0 * delta)
	var hv := walk_v
	velocity.x = hv.x + knock.x
	velocity.z = hv.z + knock.z
	var used := knock
	knock = knock.move_toward(Vector3.ZERO, 14.0 * delta)
	# standing dead still on the ground (a swing, lurking, holding a choke): a slide would
	# find nothing to do, so it only runs every 6th tick (and finds no wall it's pushing on)
	var slid := true
	if hv == Vector3.ZERO and used == Vector3.ZERO and unstick_t <= 0.0 and is_on_floor():
		_still_n += 1
		slid = _still_n % 6 == 0
	else:
		_still_n = 0
	if slid:
		move_and_slide()
	walk_v = Vector3(velocity.x - used.x, 0.0, velocity.z - used.z).limit_length(walk_v.length())   # walls still stop the stride

	_stuck_check(delta, desired, p)
	var blocking := false
	for i in (get_slide_collision_count() if slid else 0):
		var col := get_slide_collision(i)
		var o := col.get_collider()
		if _DBG_COLL and col.get_normal().y < 0.7:
			print("COLL %s groups=%s normal=%s desired=%s dot=%.2f" % [o, o.get_groups() if o else [], col.get_normal().snapped(Vector3.ONE * 0.01), desired.snapped(Vector3.ONE * 0.01), desired.dot(-col.get_normal())])
		if o != null and o.is_in_group("buildable"):
			if desired.dot(-col.get_normal()) > 0.2 or attack_target == o:
				blocking = true
				block_t += delta
				if attack_target == o or attack_target == null:
					attack_point = col.get_position()
				# a smart one on its own route tries to slip round first
				var need := 1.2 if (smart and agent.navigation_layers == 2) else 0.12
				if block_t > need and attack_target != o:
					if o.is_in_group("door"):
						attack_target = o            # a door in the way: smash it
						door_goal = null
					elif door_goal == null:
						var d := _nearest_door(6.0)
						if d != null:
							door_goal = d            # a wall in the way: a door right by it first
							door_t = 6.0
							attack_target = null
							block_t = 0.0
						else:
							attack_target = o
					elif block_t >= 2.0:
						door_goal = null             # can't get round to the door: through the wall then
						attack_target = o
	if not blocking and attacking <= 0.0:
		# don't let go between swings: only once it's out of reach for a while
		block_t = maxf(block_t - delta * 0.5, 0.0)
		if block_t <= 0.0 or not is_instance_valid(attack_target):
			attack_target = null
			attack_point = Vector3.INF
	# look a step ahead for a fortification in the way and go for it straight off
	probe_t -= delta
	if probe_t <= 0.0 and attack_target == null and attacking <= 0.0 and desired.length() > 0.1 and not (smart and agent.navigation_layers == 2):
		probe_t = 0.15
		var eye := global_position + Vector3.UP * 0.9 * s
		var hit := Game.raycast(eye, eye + desired.normalized() * 1.1, Game.L_BUILD)
		if not hit.is_empty() and (hit.collider as Node).is_in_group("buildable") and not ("open" in hit.collider and hit.collider.open):
			if (hit.collider as Node).is_in_group("door") or _nearest_door(6.0) == null:
				attack_target = hit.collider
				attack_point = hit.position
				block_t = maxf(block_t, 0.6)

	if last_dir.length() > 0.01:
		var want := atan2(-last_dir.x, -last_dir.z)
		rotation.y = rotate_toward(rotation.y, want, (3.0 if etype != "runner" else 7.0) * delta)
	_animate(delta, Vector2(velocity.x, velocity.z).length())


# ------------------------------------------------------------------ stagger / knockdown

## A heavy hit's after-effect, decided on the host. stag_p / kd_p are chances
## from the weapon (and how many pellets landed); `certain` forces a knockdown.
func impact(stag_p: float, kd_p: float, dir: Vector3, certain: bool = false) -> String:
	if lich != null: return "ignored"   # --- lich: nothing staggers it or knocks it down
	if manpig != null: return "ignored"   # --- manpig: nor the Man Pig
	if dead or puppet or rising > 0.0 or down_t > 0.0:
		return "ignored"
	if lesser: stag_p = minf(stag_p * LesserLC.LESSER_STAGGER, 1.0); kd_p = minf(kd_p * LesserLC.LESSER_STAGGER, 1.0)   # --- lesser: weak bodies fly about
	if crawling:
		kd_p = 0.0          # already on the ground
		certain = false
	if etype == "brute":
		stag_p *= 0.5     # it takes a lot to move a brute
		kd_p *= 0.35
	if shade != null:
		kd_p = 0.0         # it would rather blink away than fall
	var result := "none"
	if certain and shade == null:
		knock_down(dir)
		result = "KNOCKDOWN(certain)"
	elif randf() < kd_p:
		knock_down(dir)
		result = "KNOCKDOWN"
	elif randf() < stag_p:
		big_stagger(dir)
		result = "STAGGER"
	if _DBG_IMPACT:
		print("IMPACT %s stag=%.2f kd=%.2f -> %s" % [etype, stag_p, kd_p, result])
	return result


func big_stagger(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	stagger = maxf(stagger, randf_range(0.7, 1.0))
	attacking = 0.0          # the swing is knocked out of it
	hit_done = true
	attack_cd = maxf(attack_cd, 0.6)
	knock = (knock + flat * (1.8 if etype != "brute" else 1.0)).limit_length(KNOCK_MAX)   # stumbles back half a step
	lurch_t = 0.3
	_lurch_visual(flat)
	if pain_cd <= 0.0:
		pain_cd = 0.6
		_vocal("zpain", -1.0, 35.0)


func knock_down(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		flat = global_basis.z
	flat = flat.normalized()
	var ld := global_basis.inverse() * flat
	fall_dir = posmod(int(round(atan2(ld.x, ld.z) / TAU * 16.0)), 16)
	down_t = randf_range(1.6, 2.6)
	attacking = 0.0
	hit_done = true
	knock = (knock + flat * 2.2).limit_length(KNOCK_MAX)
	lurch_t = 0.0
	_fall_fx()


## The fall direction in the zombie's own frame (where the hit pushed it).
func _fall_vec() -> Vector3:
	var a := fall_dir / 16.0 * TAU
	return Vector3(sin(a), 0.0, cos(a))


func _fall_fx() -> void:
	_lurch_visual(_fall_vec())
	mouth = 1.0
	if pain_cd <= 0.0:
		pain_cd = 0.6
		_vocal("zpain", 0.0, 35.0)
	Fx.call_later(0.32, self, "_thud")


func _thud() -> void:
	if is_instance_valid(self) and not dead:
		Sfx.play3d("build", global_position + Vector3.UP * 0.3, -3.0, 0.15, 30.0)
		Fx.particles(global_position + Vector3.UP * 0.1, Vector3.UP, Color(0.2, 0.17, 0.12), 10, 1.8, 70.0, 0.6, 0.08)


## The whole body thrown back from the hit: chest and head whip, arms fly up.
func _lurch_visual(flat_local: Vector3) -> void:
	var l := flat_local.normalized() if flat_local.length() > 0.01 else Vector3(0, 0, 1)
	var tilt := Vector3(l.z, 0.0, -l.x)
	_kick("hips", tilt * 2.4)
	_kick("chest", tilt * 5.0 + Vector3(0, randf_range(-1.5, 1.5), 0))
	_kick("head", tilt * 6.0 + Vector3(0, randf_range(-2.5, 2.5), randf_range(-2.0, 2.0)))
	for a in ["arm_l", "arm_r"]:
		_kick(a, Vector3(randf_range(-5.0, -2.0), 0.0, randf_range(-3.0, 3.0)))
	for f in ["fore_l", "fore_r"]:
		_kick(f, Vector3(randf_range(-3.0, 3.0), 0.0, 0.0))
	mouth = 1.0


func _down_process(delta: float) -> void:
	down_t -= delta
	_down_visual(delta)
	# slide a little as it's thrown, then lie still
	if down_vis < 0.35 and down_t > 0.0:
		velocity = Vector3(knock.x, -2.0, knock.z)
		move_and_slide()
	knock = knock.move_toward(Vector3.ZERO, 10.0 * delta)
	if down_t <= 0.0 and down_vis <= 0.0:
		stagger = 0.35
		knock = Vector3.ZERO
	_animate(delta, 0.0)


## Tip the body (and its hitbox) over toward the fall direction; get back up slower.
func _down_visual(delta: float) -> void:
	if crawling:
		return
	var want := 1.0 if down_t > 0.0 else 0.0
	if want > down_vis:
		down_vis = minf(down_vis + delta / 0.45, 1.0)   # goes down hard, but not in a snap
	elif want < down_vis:
		down_vis = maxf(down_vis - delta / 1.1, 0.0)    # claws its way back up
	if down_vis > 0.0 and down_t > 0.0:
		twitch_t -= delta
		if twitch_t <= 0.0:
			twitch_t = randf_range(0.25, 0.7)
			_kick(["arm_l", "arm_r", "fore_l", "fore_r", "head", "leg_l", "leg_r"].pick_random(), Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2)))
	var a := down_vis * down_vis * (3.0 - 2.0 * down_vis)
	var fv := _fall_vec()
	var axis := Vector3.UP.cross(fv).normalized()
	var b := Basis(axis, a * PI * 0.47) if a > 0.0 else Basis()
	model.basis = b
	if rising <= 0.0:
		model.position.y = 0.11 * s * a
	col_shape.transform = Transform3D(b, b * Vector3(0, 0.925 * s, 0) + Vector3(0, 0.12 * a, 0))


func _door_valid() -> bool:
	if door_goal == null:
		return false
	if not is_instance_valid(door_goal) or door_goal.hp <= 0.0 or door_goal.open or door_t <= 0.0:
		door_goal = null
		if attack_target != null and not is_instance_valid(attack_target):
			attack_target = null
		return false
	return true


func _nearest_door(radius: float) -> Node3D:
	var best: Node3D = null
	var bd := radius
	for d in get_tree().get_nodes_in_group("door"):
		if not is_instance_valid(d) or d.hp <= 0.0 or d.open:
			continue
		var dist: float = (d as Node3D).global_position.distance_to(global_position)
		if dist < bd:
			bd = dist
			best = d
	return best


## Close enough to hit this fortification? Measured to where we're touching
## it, not to its middle (a long wall's middle can be metres away).
func _in_reach(t: Node, slack: float = 0.0) -> bool:
	if not is_instance_valid(t):
		return false
	var flat := Vector3(1, 0, 1)
	if attack_point != Vector3.INF and ((attack_point - global_position) * flat).length() < 1.5 + slack:
		return true
	return ((t.global_position - global_position) * flat).length() < 2.6 + slack


## Smart ones: if there's no open way round the fortifications to the player,
## break through like the rest for a few seconds, then look for a way again.
func _smart_route(delta: float) -> void:
	if agent.navigation_layers == 1:
		smart_fallback -= 0.5
		if smart_fallback <= 0.0:
			agent.navigation_layers = 2
		return
	await get_tree().physics_frame
	if not is_instance_valid(self) or dead:
		return
	if not agent.is_target_reachable():
		agent.navigation_layers = 1
		smart_fallback = 4.0
		if _DBG_SMART:
			print("SMART %d: no open way, breaking through" % net_id)


# ------------------------------------------------------------------ tactics

## Where to run to: where the target will be (leading it), offset to this
## zombie's flank while still far off, so a pack spreads and comes from the sides.
## (Not snapped onto the navmesh: the path query finds the nearest spot on it
## anyway; _reroute snaps it for the smart ones, which check it's reachable.)
func _chase_goal(p: Node3D, dist: float) -> Vector3:
	# --- lesser (LESSER): the Lich's orders: far from its target it runs where it is sent
	# (lich_plan.gd snapped them onto the navmesh already)
	if lesser and lich_goal != Vector3.INF and dist > LesserLC.LESSER_NEAR and not (lich_hold and _hold_spent):
		return lich_goal
	# --- /lesser
	var pos: Vector3 = p.global_position
	var lead_k := 1.0 if etype == "runner" else 0.6
	var lead := clampf(dist / maxf(speed, 0.5), 0.0, 1.6) * lead_k
	var goal := pos + _tvel * lead
	if dist > 7.0 and flank != 0.0:
		var away := (global_position - pos) * Vector3(1, 0, 1)
		var side := away.normalized().cross(Vector3.UP) * flank
		goal += side * clampf((dist - 7.0) * 0.45, 0.0, 6.0)
	return goal


## The target's eye and where it is looking.
func _target_eye(p: Node3D) -> Vector3:
	return p.global_position + Vector3.UP * 1.6


func _target_look(p: Node3D) -> Vector3:
	if p == Game.player:
		return -(p.camera.global_basis.z as Vector3)
	var yaw: float = float(p.get("net_yaw"))
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Can the target see this spot (in its view cone and nothing in the way)?
func _seen_from(p: Node3D, at: Vector3, cone: float = 0.6) -> bool:
	var eye := _target_eye(p)
	var to := (at + Vector3.UP * 1.2) - eye
	if _target_look(p).dot(to.normalized()) < cone:
		return false
	return Game.raycast(eye, at + Vector3.UP * 1.2, Game.L_WORLD | Game.L_BUILD | Game.L_NAVWALL).is_empty()


func _hidden_from(p: Node3D, at: Vector3) -> bool:
	return not Game.raycast(_target_eye(p), at + Vector3.UP * 1.3, Game.L_WORLD | Game.L_BUILD | Game.L_NAVWALL).is_empty()


## Returns true while the zombie should hold still (lurking). Moves the
## nav target itself while stalking toward cover.
func _tactics(delta: float, p: Node3D, dist: float) -> bool:
	# estimate the target's velocity from its movement (works for teammates' avatars too)
	var tp: Vector3 = p.global_position
	if _tp_prev != Vector3.INF and delta > 0.0:
		_tvel = _tvel.lerp(((tp - _tp_prev) / delta) * Vector3(1, 0, 1), 1.0 - exp(-4.0 * delta))
	_tp_prev = tp
	charge_t -= delta
	stalk_cd -= delta
	tac_t += delta
	if not stalker or shade != null or etype == "brute":
		return false
	# a fortified player: no lurking behind their own walls, just go at them
	fort_t -= delta
	if fort_t <= 0.0:
		fort_t = 1.0
		fortified = false
		for b in Net.builds.values():
			if is_instance_valid(b) and (b as Node3D).global_position.distance_to(p.global_position) < 7.0:
				fortified = true
				break
	if fortified:
		if tactic != "chase":
			_set_tactic("chase")
		return false
	match tactic:
		"chase":
			if dist < 26.0 and dist > 9.0 and tac_t > 2.0 and stalk_cd <= 0.0:
				_set_tactic("stalk")
		"stalk":
			hide_t -= delta
			if hide_t <= 0.0:
				hide_t = 0.8
				# keep the chosen spot while it's still out of sight; otherwise find another
				if hide_spot == Vector3.INF or not _hidden_from(p, hide_spot) or hide_spot.distance_to(p.global_position) < 6.0:
					hide_spot = _find_cover(p, dist)
			if (hide_spot == Vector3.INF and tac_t > 1.0) or tac_t > 10.0 or dist < 7.0:
				_set_tactic("charge")
				return false
			if ((hide_spot - global_position) * Vector3(1, 0, 1)).length() < 1.3:
				_set_tactic("lurk")
				return true
			# spotted on the way in: duck back once (looked for as often as its line of sight)
			if not dodged and los_t >= 0.2 - delta * 0.5 and _seen_from(p, global_position, 0.85):
				dodged = true
				hide_t = 0.0
			repath -= delta
			if repath <= 0.0:
				_reroute(hide_spot, 0.3)
			return false
		"lurk":
			var close := dist < 6.5
			# (its back turned, or in plain view: looked for as often as its line of sight)
			var look := los_t >= 0.2 - delta * 0.5
			var back_turned := look and dist < 13.0 and not _seen_from(p, global_position, 0.2)
			var exposed := look and not _hidden_from(p, global_position) and _seen_from(p, global_position, 0.7)
			if close or back_turned or exposed or tac_t > randf_range(6.0, 12.0):
				_set_tactic("charge")
				_vocal("zshriek" if etype == "runner" else "zsnarl", 1.0)
				return false
			return true
		"charge":
			if tac_t > 6.0 and dist > 14.0:
				tac_t = 0.0
				tactic = "chase"     # it lost you: back to hunting (and maybe stalking again)
	return false


func _set_tactic(t: String) -> void:
	if _DBG_AI:
		print("AI %s#%d %s -> %s" % [etype, get_instance_id() % 1000, tactic, t])
	tactic = t
	tac_t = 0.0
	if t == "charge":
		charge_t = 2.2
		stalk_cd = 25.0
		repath = 0.0
	elif t == "stalk":
		hide_t = 0.0
		dodged = false
		hide_spot = Vector3.INF


## A spot on the navmesh, within a few metres, that the target can't see and
## that is no further from it than we are now.
func _find_cover(p: Node3D, dist: float) -> Vector3:
	var nm: RID = get_world_3d().navigation_map
	var best := Vector3.INF
	var best_d := 1e9
	var to_p := (p.global_position - global_position) * Vector3(1, 0, 1)
	for i in 14:
		var a := float(i) / 14.0 * TAU
		var r := randf_range(2.5, 11.0)
		var cand := global_position + Vector3(cos(a), 0, sin(a)) * r + to_p.normalized() * 2.0
		cand = NavigationServer3D.map_get_closest_point(nm, cand)
		cand.y = global_position.y
		var dp := cand.distance_to(p.global_position)
		if dp > dist + 3.0 or dp < 6.0:
			continue
		if not _hidden_from(p, cand):
			continue
		if dp < best_d:
			best_d = dp
			best = cand
	return best


## A zombie that keeps trying to walk but goes nowhere (pinned on a corner, off
## the navmesh) first sidesteps, then snaps back onto the navmesh, and as a last
## resort climbs out somewhere else, unseen, so a wave can never stall on it.
var _prog_t := 0.0
var _prog_d := 1e9


func _stuck_check(delta: float, desired: Vector3, p: Node3D) -> void:
	unstick_t -= delta
	# a slower check: shuffling about without ever getting any closer is stuck too
	_prog_t += delta
	if _prog_t > 6.0 and p != null and is_instance_valid(p):
		_prog_t = 0.0
		var d := global_position.distance_to(p.global_position)
		if d > 5.0 and d > _prog_d - 1.0 and attack_target == null and door_goal == null:
			stuck_n += 3
		_prog_d = d
	var trying := desired.length() > 0.1 and attacking <= 0.0 and stagger <= 0.0 and attack_target == null
	if trying:
		want_t += delta
	stuck_t += delta
	if stuck_t < 1.0:
		return
	var moved := (global_position - stuck_ref) * Vector3(1, 0, 1)
	var was_trying := want_t > 0.7
	stuck_t = 0.0
	want_t = 0.0
	stuck_ref = global_position
	if not was_trying or moved.length() > 0.35 * maxf(speed * (0.4 if slow_t > 0.0 else 1.0), 0.5) * 0.5:
		stuck_n = maxi(stuck_n - 1, 0)
		return
	stuck_n += 1
	repath = 0.0
	_route_goal = Vector3.INF          # (and a fresh route from wherever it ends up)
	var side := Vector3(-desired.z, 0.0, desired.x) * (1.0 if randf() < 0.5 else -1.0)
	unstick_dir = (side - desired * 0.35).normalized()
	unstick_t = 0.6
	if stuck_n == 6:
		var nm: RID = get_world_3d().navigation_map
		var c := NavigationServer3D.map_get_closest_point(nm, global_position)
		if c.distance_to(global_position) < 3.0:
			global_position = Vector3(c.x, global_position.y, c.z)
	elif stuck_n >= 12:
		stuck_n = 0
		var seen := p != null and is_instance_valid(p) and _player_los(p)
		if not seen and Game.waves and not Game.waves.spawn_points.is_empty():
			global_position = Game.waves.spawn_points.pick_random()
			rising = 1.0
			collision_layer = 0


func _idle_voice() -> String:
	match etype:
		"shade": return "swhisper"
		"runner": return "zshriek" if randf() < 0.6 else "zsnarl"
		"brute": return "zroar" if randf() < 0.6 else "zmoan"
	return "zmoan"


## Brutes are pitched down a little, runners up, so the voices stay distinct.
func _voice_pitch() -> float:
	if lesser: return 1.12   # --- lesser
	return 0.85 if etype == "brute" else (1.08 if etype == "runner" else 1.0)


func _vocal(group: String, vol_db: float, max_dist: float = 60.0) -> void:
	mouth = 0.9
	if lesser and group == "zmoan": vol_db -= 2.0   # --- lesser: its idle voice a little quieter
	Sfx.play3d_pitched(Sfx.pick(group), global_position + Vector3.UP * 1.6 * s, vol_db, _voice_pitch(), 0.08, max_dist)


## Which attack clip this swing plays: no arms, it bites; a right arm, now and
## then a backhand swipe; otherwise the two-handed lunge and grab.
func _pick_attack() -> void:
	if arms_left() == 0:
		attack_kind = "bite"
	elif not (severed.has("arm_l" if mirror else "arm_r") or severed.has("fore_l" if mirror else "fore_r")) and randf() < 0.35:
		attack_kind = "swipe"
	else:
		attack_kind = "grab"


func _start_attack(target: Node) -> void:
	attacking = ATTACK_TIME
	_pick_attack()
	hit_done = false
	mouth = 1.0
	attack_target = target if target.is_in_group("buildable") else attack_target
	# hacking at a wall is a steady rhythm; going for a person has more wind-up between
	attack_cd = ATTACK_TIME + (randf_range(0.05, 0.2) if target.is_in_group("buildable") else randf_range(0.25, 0.6))
	if target.is_in_group("buildable"):
		block_t = maxf(block_t, 1.0)
	Sfx.play3d("swipe", global_position + Vector3.UP * 1.4, -4.0)
	if etype == "shade":
		return
	if randf() < 0.55:
		_vocal("zshriek" if etype == "runner" else ("zroar" if etype == "brute" and randf() < 0.5 else "zsnarl"), -1.0)


func _attack_hit() -> void:
	var p = _target()
	var dmg := damage * (0.6 if severed.size() >= 2 else 1.0)
	if p != null and is_instance_valid(p) and not p.dead:
		var to_p: Vector3 = p.global_position - global_position
		to_p.y = 0.0
		if to_p.length() < attack_range + 0.35 and _player_los(p):
			p.take_damage(dmg, global_position + Vector3.UP * 1.3)
			# --- lesser (LESSER): tell its Lich (it may gloat)
			if lesser and lich_owner != null and is_instance_valid(lich_owner) and not lich_owner.is_queued_for_deletion():
				var lb = lich_owner.get("lich")
				if lb != null and is_instance_valid(lb):
					lb.on_minion_hit(self)
					if _LLOG:
						print("LESSERHIT t=%.2f id=%d dmg=%.0f" % [Time.get_ticks_msec() / 1000.0, net_id, dmg])
			# --- /lesser
			return
	if attack_target != null and is_instance_valid(attack_target) and attack_target.has_method("take_damage"):
		attack_target.take_damage(struct_damage, global_position)


## Animation detail by distance: a zombie within 18 m animates every tick,
## one across the yard every second tick, one past 40 m or out of sight every
## third (the time saved up is played in one go, the springs sub-stepped). A
## swing, a hit, a stagger or a rise always plays every tick, at any distance.
## (Out of sight: its whole body, not just its middle, is off the screen, so a
## close one at the edge of the view whose arm or legs still show isn't held.)
var _anim_acc := 0.0
var _anim_n := 0
static var _anim_cam: Camera3D
static var _anim_cam_t := -1
static var _anim_planes: Array[Plane] = []


func _anim_step() -> int:
	if dead or attacking > 0.0 or flash_t > 0.0 or stagger > 0.0 or rising > 0.0:
		return 1
	var f := Engine.get_physics_frames()
	if f != _anim_cam_t:
		_anim_cam_t = f
		_anim_cam = get_viewport().get_camera_3d() if is_inside_tree() else null
		if _anim_cam != null:
			_anim_planes = _anim_cam.get_frustum()
	if _anim_cam == null:
		return 1
	var d := _anim_cam.global_position.distance_squared_to(global_position)
	if d > 1600.0:
		return 3
	# (a sphere round the body: its middle, reaching past the head, the feet and the arms)
	var c := global_position + Vector3.UP * s
	for pl in _anim_planes:
		if pl.distance_to(c) > 1.2 * s:
			return 3
	return 2 if d > 324.0 else 1


func _animate(delta: float, hspeed: float) -> void:
	_anim_acc += delta
	_anim_n += 1
	if _anim_n < _anim_step():
		return
	_anim_n = 0
	delta = _anim_acc
	_anim_acc = 0.0
	if _ptime:
		var t0 := Time.get_ticks_usec()
		_animate_body(delta, hspeed)
		_prof["anim"] = _prof.get("anim", 0) + Time.get_ticks_usec() - t0
		return
	_animate_body(delta, hspeed)


static var _coil_frame := -1


func _animate_body(delta: float, hspeed: float) -> void:
	if not _pending.is_empty() and (Engine.get_physics_frames() != _coil_frame or not is_inside_tree()):
		_coil_frame = Engine.get_physics_frames()        # (one coil a frame, among all of them)
		_build_pending()
	var subs := ceili(minf(delta, 0.1) / 0.017)
	var sd := minf(delta, 0.1) / maxf(subs, 1)
	for i in _sp_off.size():
		var off := _sp_off[i]
		var vel := _sp_vel[i]
		var k := -_sp_k[i]
		var c := _sp_c[i] * 1.35        # damped a bit more: it settles, no whipping back and forth
		for _i in subs:
			vel += (k * off - c * vel) * sd
			off += vel * sd
		_sp_off[i] = off.clamp(Vector3(-1.3, -1.3, -1.3), Vector3(1.3, 1.3, 1.3))
		_sp_vel[i] = vel
	var amt := clampf(hspeed / 2.0, 0.0, 1.2)
	var runner := etype == "runner"
	var hunch := -0.5 if runner else (-0.12 if etype == "brute" else (-0.42 if etype == "shade" else -0.28))
	# ---- the body's motion: clips made in Blender (ZAnim), an idle blending into
	# this type's gait, the gait driven by the distance walked (scaled to this
	# body's legs) so the feet stay planted; then this zombie's own quirks on top
	var hp_node := pivots["hips"] as Node3D
	if not hp_node.has_meta("rest"):
		hp_node.set_meta("rest", hp_node.position)
	var hips_rest: Vector3 = hp_node.get_meta("rest")
	var leg_k := maxf(hips_rest.y - ZAnim.ANKLE_Y * s, 0.3) / ZAnim.LEG
	if gait_name == "":
		# this one's own way of moving: which gait (walkers: the reacher or the lurcher,
		# limpers the dragger), maybe mirrored, and its own stride
		var mr := "_m" if rng.randf() < 0.5 else ""
		gait_name = ("run" if runner else ("stomp" if etype == "brute" else ("shamble_drag" if limp > 0.05 else ["shamble", "shamble_b", "shamble_fall"][rng.randi() % 3]))) + mr
		idle_name = "idle" + ("_m" if rng.randf() < 0.5 else "")
		mirror = mr != ""
		# (its own stride, a few % either way: the clip's planted feet only match the distance at 1,
		# so they slip by the difference; it was 0.88-1.12, 12 % of the now longer steps, ~10 cm a plant)
		stride_k = rng.randf_range(0.95, 1.05)
		_quirks()
	var gc := ZAnim.clip(gait_name)
	phase += delta * hspeed * TAU / (float(gc["dist"]) * leg_k * stride_k)
	var sw := sin(phase)
	var cw := cos(phase)
	# (in full stride it's the gait alone, standing it's the idle alone: only between
	# the two are both sampled and blended)
	var walk_w := clampf(amt * 1.6, 0.0, 1.0)
	if walk_w >= 1.0:
		ZAnim.sample(gc, phase / TAU, _pose)
	elif walk_w <= 0.0:
		ZAnim.sample(ZAnim.clip(idle_name), time / ZAnim.length(ZAnim.clip(idle_name)) + seed_f * 0.37, _pose)
	else:
		ZAnim.sample(gc, phase / TAU, _p_walk)
		ZAnim.sample(ZAnim.clip(idle_name), time / ZAnim.length(ZAnim.clip(idle_name)) + seed_f * 0.37, _p_idle)
		ZAnim.blend(_p_idle, _p_walk, walk_w, _pose)
	# (the gait's chest counters the pelvis's rhythmic roll, so the upper body stays over the
	# hips: that part is kept out of the floppy chest and head springs below, which lag it at
	# a fast stride and let the side-to-side rock back in)
	_cyc_roll = 0.0
	if walk_w > 0.0:
		var gp: Dictionary = _pose if walk_w >= 1.0 else _p_walk
		_cyc_roll = walk_w * ((gp["hips"] as Vector3).z - _gait_roll_mean(gait_name))
	if attacking > 0.0:
		# the attack (grab / swipe / bite) over the top, eased in and out of the gait
		var at := 1.0 - attacking / ATTACK_TIME
		ZAnim.sample(ZAnim.clip(attack_kind + ("_m" if mirror else "")), at, _p_tmp)
		var e := clampf(minf(at, 1.0 - at) * 9.0, 0.0, 1.0)
		_cyc_roll *= 1.0 - e
		ZAnim.blend(_pose, _p_tmp, e, _pose, ["hips", "chest", "head", "arm_l", "fore_l", "arm_r", "fore_r"])
		ZAnim.blend(_pose, _p_tmp, e * 0.7, _pose, ["leg_l", "shin_l", "leg_r", "shin_r"])
		if attack_kind == "bite":
			mouth = 1.0
	if etype != "shade" and not crawling:
		_living_layer(delta, amt)
	var hips_r: Vector3 = _pose["hips"]
	# (the clips carry the posture now: hunched, bent, twisted; a slow drift on top)
	var chest_r: Vector3 = _pose["chest"] + Vector3(0.0, 0.0, sin(time * 0.9 + seed_f) * 0.04)
	var head_r: Vector3 = _pose["head"] + Vector3(0.0, sin(time * 0.7 + seed_f) * 0.12, sin(time * 1.3 + seed_f) * 0.06)
	var al: Vector3 = _pose["arm_l"] + Vector3(sin(time * 2.0 + seed_f) * 0.06, 0, 0)
	var ar: Vector3 = _pose["arm_r"] + Vector3(sin(time * 2.0 + seed_f + 1.3) * 0.06, 0, 0)
	var fl: Vector3 = _pose["fore_l"]
	var fr: Vector3 = _pose["fore_r"]
	if attacking <= 0.0:
		if dangle == -1:
			al = Vector3(sw * 0.35 * amt + 0.1, 0, -0.08)
			fl = Vector3(0.1, 0, 0)
		elif dangle == 1:
			ar = Vector3(-sw * 0.35 * amt + 0.1, 0, 0.08)
			fr = Vector3(0.1, 0, 0)
	if etype == "shade":
		# it stands still and wrong: arms hanging straight down against its sides,
		# head tipped over to one side
		al = Vector3(0.02 + sin(time * 0.6 + seed_f) * 0.02, 0, 0.03)
		ar = Vector3(0.02 + sin(time * 0.55 + seed_f + 1.0) * 0.02, 0, -0.03)
		fl = Vector3(0.04, 0, 0)
		fr = Vector3(0.04, 0, 0)
		head_r = Vector3(-hunch * 0.6 + 0.05, sin(time * 0.3 + seed_f) * 0.06, 0.38 + sin(time * 0.9 + seed_f) * 0.02)
	var ll: Vector3 = _pose["leg_l"]
	var lr: Vector3 = _pose["leg_r"]
	var kl: Vector3 = _pose["shin_l"]
	var kr: Vector3 = _pose["shin_r"]
	# ---- missing arms, still on its feet
	var na := arms_left()
	if not crawling and na < 2:
		if na == 1:
			# one arm left: it reaches harder with it and leans toward that side
			var side := 1.0 if severed.has("arm_l") or severed.has("fore_l") else -1.0   # +1: right arm left
			chest_r.z += -side * 0.12
			if side > 0.0:
				ar.x = minf(ar.x + 0.25, 3.0)
			else:
				al.x = minf(al.x + 0.25, 3.0)
			chest_r.y += sw * 0.12 * amt
		else:
			# no arms: hunched, head thrust out, a lurching sway; it attacks with its teeth
			chest_r.x += -0.22
			head_r.x += -0.3
			chest_r.y += sw * 0.3 * amt
			hips_r.z += sw * 0.1 * amt
			if attacking > 0.0:
				mouth = 1.0          # (the lunge itself is the bite clip)
	# ---- crawling: on its belly, dragging itself along
	crawl_vis = move_toward(crawl_vis, 1.0 if crawling else 0.0, delta * 2.5)
	if crawl_vis > 0.0:
		var c := crawl_vis
		var rate_c: float = [1.5, 2.4, 4.6][crawl_style]
		crawl_ph += delta * rate_c * (0.25 + clampf(hspeed / maxf(speed * 0.35, 0.3), 0.0, 1.4))
		var u := crawl_ph
		model.basis = Basis(Vector3.RIGHT, -1.42 * c)
		model.position = Vector3(0, 0.14 * s * c, 0.85 * s * c)
		col_shape.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * c), Vector3(0, lerpf(0.925, 0.3, c) * s, -0.15 * s * c))
		var head_up: float = [0.55, 1.0, 1.3][crawl_style]
		var chest_up: float = [0.0, 0.12, 0.32][crawl_style]
		var cr := Vector3(chest_up, 0, 0)
		var hr := Vector3(head_up, sin(time * 0.8 + seed_f) * 0.25, 0)
		var hip := Vector3.ZERO
		var cal := Vector3(0.8, 0, -0.5)
		var car := Vector3(0.8, 0, 0.5)
		var cfl := Vector3(0.3, 0, 0)
		var cfr := Vector3(0.3, 0, 0)
		match na:
			2:
				# hand over hand: each arm reaches out ahead and drags the body up to it
				for k in 2:
					var ph := u + k * PI
					var rch := 0.5 + 0.5 * cos(ph)
					var arm := Vector3(lerpf(0.6, 2.9, rch), 0, (-1.0 if k == 0 else 1.0) * (0.45 + 0.25 * sin(ph)))
					var fore := Vector3(0.15 + 0.7 * maxf(0.0, sin(ph)), 0, 0)
					if k == 0:
						cal = arm
						cfl = fore
					else:
						car = arm
						cfr = fore
				cr.z = sin(u) * 0.12
				hip.y = sin(u) * 0.15
			1:
				# one arm: a long reach, a heave, the body rolling onto that side as it pulls
				var side := 1.0 if severed.has("arm_l") or severed.has("fore_l") else -1.0
				var rch := 0.5 + 0.5 * cos(u)
				var arm := Vector3(lerpf(0.4, 3.0, rch), 0, side * (0.55 + 0.2 * sin(u)))
				var fore := Vector3(0.1 + 0.8 * maxf(0.0, sin(u)), 0, 0)
				if side > 0.0:
					car = arm
					cfr = fore
				else:
					cal = arm
					cfl = fore
				cr.z = side * 0.28 * sin(u)
				hip.z = side * 0.18 * sin(u)
				hr.z = -side * 0.2 * sin(u)
			_:
				# no arms: an inchworm, the back humping and the face shoved along the ground
				var hump := maxf(0.0, sin(u))
				cr.x = chest_up - 0.25 + 0.55 * hump
				hip.x = -0.35 * hump
				hr.x = head_up * 0.6 + 0.3 * hump
		# whatever leg it has left kicks and pushes
		var kick := sin(u + 0.6)
		var cll := Vector3(0.25 * kick, 0, 0.1)
		var clr := Vector3(-0.25 * kick, 0, -0.1)
		var ckl := Vector3(-0.5 - 0.6 * maxf(0.0, kick), 0, 0)
		var ckr := Vector3(-0.5 - 0.6 * maxf(0.0, -kick), 0, 0)
		if crawl_style == 0:
			cll *= 0.3
			clr *= 0.3
			ckl = Vector3(-0.15, 0, 0)
			ckr = Vector3(-0.1, 0, 0)
		if attacking > 0.0:
			# rearing up to grab at your legs / bite
			var bt := 1.0 - attacking / ATTACK_TIME
			var grab := sin(clampf(bt / 0.6, 0.0, 1.0) * PI)
			cr.x += 0.5 * grab
			hr.x += 0.3 * grab
			cal.x = lerpf(cal.x, 2.6, grab)
			car.x = lerpf(car.x, 2.6, grab)
			mouth = 1.0
		hips_r = hips_r.lerp(hip, c)
		chest_r = chest_r.lerp(cr, c)
		head_r = head_r.lerp(hr, c)
		al = al.lerp(cal, c)
		ar = ar.lerp(car, c)
		fl = fl.lerp(cfl, c)
		fr = fr.lerp(cfr, c)
		ll = ll.lerp(cll, c)
		lr = lr.lerp(clr, c)
		kl = kl.lerp(ckl, c)
		kr = kr.lerp(ckr, c)
	if down_vis > 0.0:
		# sprawled on its back: limbs flung out, head lolling
		var d := down_vis
		chest_r = chest_r.lerp(Vector3(0.05, 0.0, sin(time * 0.9 + seed_f) * 0.05), d)
		head_r = head_r.lerp(Vector3(0.2, sin(seed_f) * 0.7, 0.2), d)
		al = al.lerp(Vector3(0.6, 0.0, -1.1), d)
		ar = ar.lerp(Vector3(1.4, 0.0, 0.9), d)
		fl = fl.lerp(Vector3(0.5, 0.0, 0.0), d)
		fr = fr.lerp(Vector3(1.1, 0.0, 0.0), d)
		ll = ll.lerp(Vector3(0.25, 0.0, 0.12), d)
		lr = lr.lerp(Vector3(0.6, 0.0, -0.1), d)
		kl = kl.lerp(Vector3(-0.3, 0.0, 0.0), d)
		kr = kr.lerp(Vector3(-1.1, 0.0, 0.0), d)
	# stooped and twitching: a cocked head that every so often jerks
	var up := 1.0 - down_vis
	chest_r.x -= hunch_lean * up
	var tw := maxf(0.0, sin(time * 0.8 + seed_f * 3.0) - 0.9) * 10.0
	head_r += (head_tilt + Vector3(hunch_lean * 0.7, sin(time * 31.0 + seed_f) * 0.1 * tw, sin(time * 23.0) * 0.16 * tw)) * up
	_fl_tgt[0] = head_r + Vector3(0.0, 0.0, HEAD_COUNTER * _cyc_roll)
	_fl_tgt[1] = chest_r + Vector3(0.0, 0.0, CHEST_COUNTER * _cyc_roll)
	_fl_tgt[2] = al
	_fl_tgt[3] = ar
	_fl_tgt[4] = fl
	_fl_tgt[5] = fr
	_flop(delta)
	_set_rot("hips", hips_r)
	_set_rot("head", _fl_cur[0] - Vector3(0.0, 0.0, HEAD_COUNTER * _cyc_roll))
	_set_rot("chest", _fl_cur[1] - Vector3(0.0, 0.0, CHEST_COUNTER * _cyc_roll))
	_set_rot("arm_l", _fl_cur[2])
	_set_rot("arm_r", _fl_cur[3])
	_set_rot("fore_l", _fl_cur[4])
	_set_rot("fore_r", _fl_cur[5])
	_set_rot("leg_l", ll)
	_set_rot("leg_r", lr)
	_set_rot("shin_l", kl)
	_set_rot("shin_r", kr)
	if lesser and rising > 0.0: _lesser_claw()   # --- lesser: clawing out of the ground
	var ho: Vector3 = _pose["hips_off"] * leg_k
	hp_node.position = hips_rest + Vector3(ho.x, ho.y, ho.z) * (1.0 - crawl_vis)
	# jaw: idle chatter, gapes when groaning or lunging
	mouth = move_toward(mouth, 0.0, delta * 1.5)
	var open := 0.05 + maxf(0.0, sin(time * 6.0 + seed_f)) * 0.1 + mouth * 0.55
	if etype == "shade" and skel != null:
		open = 0.0                  # its mouth is sewn shut
	if _dangle != null and is_instance_valid(_dangle) and _dangle.is_inside_tree():
		# hanging straight down (in the body's own frame), swaying a little with the head
		# (from world up and the head's own heading: right for crawlers and the knocked down too)
		var sway: Vector3 = (_fl_vel[0] if _fl_live else Vector3.ZERO) * 0.03
		var hb: Basis = (pivots["head"] as Node3D).global_basis
		var f := hb.z - Vector3.UP * hb.z.dot(Vector3.UP)
		if f.length_squared() < 0.0025:
			f = global_basis.z
		_dangle.global_basis = Basis.looking_at(-f.normalized(), Vector3.UP) * Basis.from_euler(Vector3(-0.12 + sway.x, 0.0, sway.z))
	if jaw_mode == 1:
		# broken: knocked askew, hanging open, swinging loose as the head moves (a spring
		# pulled about by the head's own wobble), barely moving when it groans
		var hv: float = _fl_vel[0].x if _fl_live else 0.0
		var dt := maxf(delta, 0.001)
		_jsv += (-55.0 * _js - 3.0 * _jsv - (hv - _jh_prev) / dt * 0.12) * minf(dt, 0.05)
		_js = clampf(_js + _jsv * minf(dt, 0.05), -0.25, 0.3)
		_jh_prev = hv
		jaw.rotation = Vector3(-open * 0.35 - jaw_off.x - _js, jaw_off.y, jaw_off.z)
		jaw.position = jaw_rest + jaw_shift * s
	else:
		jaw.rotation.x = -open
	_sync_bones()
	# hit flash
	var on := flash_t > 0.0
	if on != _flash_on or (not on and absf(char_amt - _char_shown) > 0.04):
		_flash_on = on
		_char_shown = char_amt
		var f := Vector4(1.0, 0.85, 0.8, 0.75) if on else (Vector4(0.05, 0.035, 0.03, 0.72 * char_amt) if char_amt > 0.0 else Vector4.ZERO)
		for m in all_meshes:
			if is_instance_valid(m) and m.material_override is ShaderMaterial:
				m.set_instance_shader_parameter("flash", f)


func _set_rot(part: String, base: Vector3) -> void:
	var i: int = springs[part]
	_sp_node[i].rotation = base + _sp_off[i]


## This zombie's own crookedness, kept for life: everyone moves wrong differently.
## A neck cocked hard over (in some, broken), a spine twisted and bent to one side,
## the hips cocked, one shoulder hanging lower, the upper arms turned round on
## themselves, sometimes an elbow bent the wrong way; and how slack its muscles are.
func _quirks() -> void:
	var tilt := rng.randf_range(0.42, 0.62) if rng.randf() < 0.2 else rng.randf_range(0.05, 0.3)    # (a fifth: a broken neck)
	q_head = Vector3(rng.randf_range(-0.08, 0.18), rng.randf_range(-0.25, 0.25), tilt * (-1.0 if rng.randf() < 0.5 else 1.0))
	q_chest = Vector3(rng.randf_range(-0.16, 0.02), rng.randf_range(-0.26, 0.26), rng.randf_range(-0.2, 0.2))
	q_hips = rng.randf_range(-0.08, 0.08)
	var low := rng.randf_range(0.12, 0.35)
	q_arm = Vector2(-low, 0.0) if rng.randf() < 0.5 else Vector2(0.0, -low)
	q_arm_y = Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
	q_fore = Vector2.ZERO
	if rng.randf() < 0.22:
		# a broken arm: the elbow bent backwards
		if rng.randf() < 0.5:
			q_fore.x = -0.55
		else:
			q_fore.y = -0.55
	looseness = rng.randf_range(0.85, 1.3)
	if etype == "runner":
		looseness = rng.randf_range(0.75, 1.0)
	elif etype == "brute":
		looseness = rng.randf_range(0.7, 0.9)
	rage_t = rng.randf_range(1.5, 4.0)
	hitch_t = rng.randf_range(1.0, 6.0)
	spasm_t = rng.randf_range(1.0, 5.0)


## On top of the clip, every frame: the things that make the dead read as dead
## (studied from films and games). The pace is never even: it wanders, and every
## few seconds a step stalls, a foot that won't come, then the body lurches to
## catch up (Walking Dead "walker school": no gliding; broken, arrhythmic timing
## from the Last of Us infected work). Spasms run through it. The eyes don't look
## at anything with purpose until it notices you; then the head snaps round and
## stays on you. A walker's arms hang dead, swinging, until it's close enough to
## reach for you (not the cliché arms-out).
func _living_layer(delta: float, amt: float) -> void:
	var runner := etype == "runner"
	var brute := etype == "brute"
	# ---- cadence
	hitch_t -= delta
	if hitch_t <= 0.0 and hitch_left <= 0.0 and amt > 0.3 and attacking <= 0.0:
		hitch_t = rng.randf_range(4.0, 9.0) if runner else rng.randf_range(2.5, 7.0)
		hitch_left = 0.6
		_kick("chest", Vector3(-2.2, rng.randf_range(-1.0, 1.0), rng.randf_range(-1.2, 1.2)))     # it pitches over the stalled foot
		_kick("head", Vector3(-2.5, rng.randf_range(-1.5, 1.5), rng.randf_range(-2.0, 2.0)))
	var wobble := 1.0 + 0.16 * sin(time * 1.7 + seed_f * 3.0) * sin(time * 0.63 + seed_f)
	if hitch_left > 0.0:
		hitch_left -= delta
		if hitch_left > 0.28:
			cad = move_toward(cad, 0.2 if not runner else 0.45, delta * 8.0)    # the stall
		else:
			if hitch_left + delta > 0.28:
				_kick("chest", Vector3(1.6, 0, 0))                                  # the lurch to catch itself (once)
			cad = move_toward(cad, 1.7, delta * 12.0)
	else:
		cad = move_toward(cad, wobble, delta * 3.0)
	# ---- spasms
	spasm_t -= delta
	if spasm_t <= 0.0:
		spasm_t = rng.randf_range(5.0, 11.0) if brute else rng.randf_range(2.0, 6.5)
		match rng.randi() % 3:
			0:      # the head snaps aside
				_kick("head", Vector3(rng.randf_range(-3.0, 2.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-4.0, 4.0)))
			1:      # a shoulder jerks
				var side := "arm_l" if rng.randf() < 0.5 else "arm_r"
				_kick(side, Vector3(rng.randf_range(-4.0, 3.0), 0.0, rng.randf_range(-3.0, 3.0)))
				_kick("chest", Vector3(0.0, rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)))
			_:      # a shudder through the whole body
				for part in ["chest", "head", "arm_l", "arm_r"]:
					_kick(part, Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)))
	# ---- gaze: aimless until it notices you, then on you
	var tn: Node3D = _target() if puppet else (_target_node if _target_node != null and is_instance_valid(_target_node) else null)
	var dist := 99.0
	var rel := 0.0
	if tn != null:
		var d := tn.global_position - global_position
		dist = Vector2(d.x, d.z).length()
		rel = wrapf(atan2(-d.x, -d.z) - rotation.y, -PI, PI)
	var sees := dist < (14.0 if runner else 9.0) and (puppet or los_cache or dist < 4.0)
	if sees and not noticed:
		_kick("head", Vector3(-1.5, signf(rel) * 6.0, 0.0))      # the snap round
	noticed = sees
	if noticed:
		gaze_aim = Vector2(clampf(rel, -1.0, 1.0), q_head.z * -0.6)
		gaze = gaze.lerp(gaze_aim, minf(1.0, delta * 7.0))
	else:
		gaze_t -= delta
		if gaze_t <= 0.0:
			gaze_t = rng.randf_range(1.2, 3.5)
			gaze_aim = Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.25, 0.25))
		gaze = gaze.lerp(gaze_aim, minf(1.0, delta * 1.2))
	# ---- posture and arms
	_pose["head"] = (_pose["head"] as Vector3) + q_head + Vector3(0.0, gaze.x * 0.75, gaze.y)
	_pose["chest"] = (_pose["chest"] as Vector3) + q_chest + Vector3(0.0, gaze.x * 0.2, 0.0)
	var want_reach := 0.0
	if noticed:
		want_reach = clampf((7.0 - dist) / 4.5, 0.0, 1.0)
	reach = move_toward(reach, want_reach, delta * (2.0 if want_reach > reach else 0.8))
	if attacking <= 0.0 and not runner and not brute and gait_name.begins_with("shamble") and not gait_name.begins_with("shamble_fall"):
		# far off the arms hang and swing; they come up as it closes in
		var k := 0.25 + 0.75 * reach
		for sd in ["l", "r"]:
			var a: Vector3 = _pose["arm_" + sd]
			var hang := 0.15 + 0.12 * sin(phase * (1.0 if sd == "l" else -1.0) + 1.2)
			_pose["arm_" + sd] = Vector3(lerpf(hang, a.x, k), a.y * k, a.z)
			var f: Vector3 = _pose["fore_" + sd]
			_pose["fore_" + sd] = Vector3(lerpf(0.12, f.x, k), f.y, f.z)
	_pose["arm_l"] = (_pose["arm_l"] as Vector3) + Vector3(q_arm.x, q_arm_y.x, 0.0)
	_pose["arm_r"] = (_pose["arm_r"] as Vector3) + Vector3(q_arm.y, q_arm_y.y, 0.0)
	_pose["hips"] = (_pose["hips"] as Vector3) + Vector3(0.0, 0.0, q_hips)
	if attacking <= 0.0:
		# an elbow bent the wrong way stays bent the wrong way
		_pose["fore_l"] = Vector3(minf((_pose["fore_l"] as Vector3).x, 0.2) + q_fore.x if q_fore.x < 0.0 else (_pose["fore_l"] as Vector3).x, 0.0, 0.0)
		_pose["fore_r"] = Vector3(minf((_pose["fore_r"] as Vector3).x, 0.2) + q_fore.y if q_fore.y < 0.0 else (_pose["fore_r"] as Vector3).x, 0.0, 0.0)
	# ---- rage: once it has you it's driven, not slack (more the closer it gets)
	var want_rage := clampf((13.0 - dist) / 9.0, 0.35, 1.0) if noticed else 0.0
	rage = move_toward(rage, want_rage, delta * (1.6 if want_rage > rage else 0.35))
	if rage > 0.01:
		var hc := 0.2 if brute else 1.0
		# leaning into the hunt: chest thrust at you, the head jutting out with the chin up to
		# keep you in sight, shoulders hunched up round the neck, panting
		_pose["chest"] = (_pose["chest"] as Vector3) + Vector3(-0.2 * rage * hc + sin(time * 8.5 + seed_f) * 0.04 * rage, 0.0, 0.0)
		_pose["head"] = (_pose["head"] as Vector3) + Vector3(-0.16 * rage * hc, 0.0, 0.0)
		_pose["hips_off"] = (_pose["hips_off"] as Vector3) + Vector3(0.0, -0.015 * rage, -0.02 * rage)
		for sd in ["l", "r"]:
			var sg := 1.0 if sd == "r" else -1.0
			_pose["arm_" + sd] = (_pose["arm_" + sd] as Vector3) + Vector3(0.0, 0.0, 0.1 * sg * rage)
		if attacking <= 0.0 and reach > 0.25 and not runner:
			# clawing at you as it closes: the hands grabbing at the air, out of step
			for i in 2:
				var sd := "l" if i == 0 else "r"
				var ph := time * 7.0 + seed_f + i * 2.4
				_pose["arm_" + sd] = (_pose["arm_" + sd] as Vector3) + Vector3(0.18 * sin(ph) * reach * rage, 0.0, 0.0)
				_pose["fore_" + sd] = (_pose["fore_" + sd] as Vector3) + Vector3((0.3 + 0.3 * sin(ph + 1.2)) * reach * rage, 0.0, 0.0)
		# fits of rage: a violent shake of the head, a lurch at you, the jaw snapping
		rage_t -= delta * (0.5 + rage)
		if rage_t <= 0.0:
			rage_t = rng.randf_range(2.0, 4.5)
			var sh := (1.0 if rng.randf() < 0.5 else -1.0)
			_kick("head", Vector3(-2.0, sh * 7.0, sh * 3.0))
			_kick("chest", Vector3(-3.0 * hc, -sh * 2.0, 0.0))
			_kick("arm_l", Vector3(rng.randf_range(2.0, 4.5), 0.0, -1.5))
			_kick("arm_r", Vector3(rng.randf_range(2.0, 4.5), 0.0, 1.5))
			mouth = 1.0
		if rage > 0.6 and dist < 5.0:
			mouth = maxf(mouth, 0.35 + 0.35 * maxf(0.0, sin(time * 13.0 + seed_f)))     # snapping


## Loose, floppy dead weight: weak, rotted muscles can't hold a pose, so the head,
## spine, arms and forearms chase the animated pose on slack, under-damped springs
## (they lag it, overshoot it and wobble), and the body's own motion throws them
## about: each footfall drops the head and bounces raised arms, a stalled step
## whips the arms forward, a lurch flings them back, a turn swings them out and
## leaves the head behind. The hips and legs stay exact, so the feet stay planted.
# per joint (head, chest, arm_l, arm_r, fore_l, fore_r): natural frequency (rad/s) and damping
# ratio. An arm hangs as a pendulum of ~0.75 Hz, below a stride's beat, so it swings back
# loose and late instead of flapping in resonance with the steps.
## The gait clips' counter-roll of the chest and head against the pelvis's rhythmic roll
## (tools/blender/anim.py zgait: "counter" and "head_counter"), applied outside the flop.
const CHEST_COUNTER := 1.0
const HEAD_COUNTER := 0.2
var _cyc_roll := 0.0                  # this tick's rhythmic pelvis roll (rad) the chest counters
static var _roll_mean := {}           # gait clip -> its pelvis's mean roll


static func _gait_roll_mean(g: String) -> float:
	if not _roll_mean.has(g):
		var tmp := ZAnim.new_pose()
		var c := ZAnim.clip(g)
		var m := 0.0
		for i in 48:
			ZAnim.sample(c, i / 48.0, tmp)
			m += (tmp["hips"] as Vector3).z
		_roll_mean[g] = m / 48.0
	return _roll_mean[g]


# (the gaits' steps were made this much longer (tools/blender/anim.py STRIDE): the phase now turns
# that much slower a metre, so the crawl's surges, which count it, are scaled back to their old beat)
const STRIDE_K := 1.35
const FLOP_W := [7.5, 11.0, 4.8, 4.8, 6.0, 6.0]
# (head and chest damped more since the long stride: its slower beat, ~1-2.5 a second, sits on
# their own sway and the rhythm rocked back in; at 0.22 / 0.38 the head and chest swung wider)
const FLOP_Z := [0.35, 0.55, 0.2, 0.2, 0.16, 0.16]
# How much of the gait clip's own rhythmic hip motion (its bob and sway, every stride) reaches
# the head's spring; the spine soaks up the rest. Since the long stride that beat sits on the
# head's own sway, and at 1 the plain shamble's head rolled 11-13 degrees at 2.1-3.3 m/s (it was
# 7-10 with the short steps). The body's real motion (stalls, lurches, turns) still throws it fully.
const HEAD_HIPS_K := 0.5


## (fills _fl_cur from _fl_tgt)
func _flop(delta: float) -> void:
	var dt := maxf(delta, 0.001)
	var ho: Vector3 = _pose["hips_off"]
	var bv_raw: Vector3 = global_transform.basis.inverse() * ((global_position - _pos_prev) / dt)
	bv_raw.y = 0.0
	# (smoothed: a client's zombie moves in network steps, which mustn't jolt the limbs)
	var bv := _bv_prev.lerp(bv_raw.limit_length(8.0), minf(1.0, dt * 14.0))
	var hv := (ho - _ho_prev) / dt
	var yawv := wrapf(rotation.y - _yaw_prev, -PI, PI) / dt
	var acc := (((hv - _hv_prev) + (bv - _bv_prev)) / dt).limit_length(45.0)
	var acc_h := ((hv - _hv_prev) / dt).limit_length(45.0)          # (the clip's own bob and sway alone)
	var yawa := clampf((yawv - _yawv_prev) / dt, -30.0, 30.0)
	_ho_prev = ho
	_hv_prev = hv
	_bv_prev = bv
	_pos_prev = global_position
	_yaw_prev = rotation.y
	_yawv_prev = yawv
	if not _fl_live or dead or crawl_vis > 0.0 or down_vis > 0.0 or rising > 0.0 or etype == "shade":
		# (held exactly to the pose, and starts from it again afterwards)
		for i in 6:
			_fl_cur[i] = _fl_tgt[i]
			_fl_vel[i] = Vector3.ZERO
		_arm_v_prev = Vector2.ZERO
		_fl_live = true
		return
	var L := looseness
	var stiff := 2.6 if attacking > 0.0 else 1.0 + rage * 0.25        # an attack is driven, not floppy
	var damp_k := 1.6 if attacking > 0.0 else 1.0
	var subs := ceili(minf(delta, 0.1) / 0.0167)
	var sd := minf(delta, 0.1) / maxf(subs, 1)
	# the pull on each joint from the body's acceleration (x right, y up, z back), as a
	# pendulum feels it: angular acceleration ~ linear acceleration / its length (the
	# head's mass sits ~10 cm off the neck, an arm's ~30 cm below the shoulder)
	var yy := yawv * yawv * 0.3
	var arm_v := Vector2.ZERO
	for i in 6:
		var target := _fl_tgt[i]
		var fj: Vector3
		if i == 0:
			var ah := acc - acc_h * (1.0 - HEAD_HIPS_K)
			fj = Vector3(ah.y * 2.0 + ah.z * 3.0, -yawa * 0.5, ah.x * 3.0)
			target.x += 0.06 * L                                        # (the head hangs)
		elif i == 1:
			fj = Vector3(-acc.z * 0.8 + acc.y * 0.3, -yawa * 0.15, acc.x * 0.6)
		elif i < 4:
			var sx := sin(clampf(target.x, -1.5, 1.5))
			fj = Vector3(acc.z * 2.5 - acc.y * 1.4 * sx, 0.0, -acc.x * 2.5 + (yy if i == 3 else -yy))
			target.x -= 0.1 * L * maxf(sx, 0.0)                         # (raised arms sag: no strength left in them)
		else:
			# a forearm is flung by its own upper arm's swing: it lags, then flops through
			var dv := (arm_v.x - _arm_v_prev.x) if i == 4 else (arm_v.y - _arm_v_prev.y)
			fj = Vector3(acc.y - dv / dt * 0.4, 0.0, 0.0)
		var w: float = float(FLOP_W[i]) * stiff / sqrt(L)
		var k := w * w
		var c: float = 2.0 * float(FLOP_Z[i]) / L * damp_k * w
		var cur := _fl_cur[i]
		var vel := _fl_vel[i]
		fj *= L
		for _s in subs:
			vel += (k * (target - cur) - c * vel + fj) * sd
			cur += vel * sd
		_fl_cur[i] = target + (cur - target).clamp(Vector3(-1.1, -1.1, -1.1), Vector3(1.1, 1.1, 1.1))
		_fl_vel[i] = vel
		if i == 2:
			arm_v.x = vel.x
		elif i == 3:
			arm_v.y = vel.x
	_arm_v_prev = arm_v


const KICK_SCALE := 0.55     # every jolt to a body part, toned down so hits read as heavy, not jerky


func _kick(part: String, torque: Vector3) -> void:
	var i: int = springs[part]
	_sp_vel[i] += torque * KICK_SCALE


## Which body part does a world-space point belong to? Nearest part centre wins.
func _part_at(pos: Vector3) -> String:
	var best := "chest"
	var bd := 1e9
	for k in pivots:
		if severed.has(k):
			continue
		var c: Vector3 = (pivots[k] as Node3D).global_transform * part_center[k]
		var d := c.distance_squared_to(pos)
		if k == "head":
			d *= 0.7  # heads are the important target; be generous
		if d < bd:
			bd = d
			best = k
	return best


# ------------------------------------------------------------------ damage

## How much more the Shade can take before its quarter is used up.
func e_quarter_left() -> float:
	return max_hp * 0.25 - shade.hurt_acc + 0.01


func take_hit(dmg: float, pos: Vector3, dir: Vector3, force: float, source: String = "player", explosive: bool = false, saw: bool = false) -> Dictionary:
	if dead:
		return {}
	if lich != null: return lich.take_hit(dmg, pos, dir, force, source, explosive, saw)   # --- lich
	if manpig != null: return manpig.take_hit(dmg, pos, dir, force, source, explosive, saw)   # --- manpig
	var part := "chest" if explosive else _part_at(pos)
	var is_head := part == "head"
	if shade != null and shade.untouchable():
		# coming at you (or still arriving): it can't be hurt, though a shot still drives it off
		if not puppet:
			shade.spook(0.0)
		return {"killed": false, "head": is_head}
	if puppet:
		# client: instant local feedback; the host decides what really happened
		react(part, pos, dir, force, explosive)
		return {"killed": false, "head": is_head}
	var mult := 1.0
	if is_head:
		mult = 2.4
	elif part.begins_with("leg") or part.begins_with("shin"):
		mult = 0.75
	elif part.begins_with("arm") or part.begins_with("fore"):
		mult = 0.85
	if rising > 0.0:
		mult *= 1.2
	var final := dmg * mult
	if shade != null:
		# never more than a quarter of its health at one spot: past that it's already leaving
		final = minf(final, maxf(e_quarter_left(), 0.0)) if not shade.fleeing else 0.0
	hp -= final
	# the sawblade always takes something off: the head or the body is a kill
	# outright, a leg or an arm is cut off (and kills if the hit was enough)
	var sawn := saw and shade == null
	if sawn and (is_head or part == "chest" or part == "hips"):
		hp = 0.0
	if _DBG_CUT:
		print("HIT %s %.0f" % [part, final])
	if shade != null:
		shade.spook(final)
	if explosive:
		impact(1.0, 0.7, dir)
	react(part, pos, dir, force, explosive)
	Net.enemy_hit_fx(self, part, pos, dir, force, explosive, Net.killer_of(source))
	if (source == "player" or source.begins_with("p")) and not (lesser and has_meta("lich_late")):   # --- lesser (FIXER): a Lich kept alive past 3 min raises worthless dead (no farming)
		Net.award(source, 10)

	if hp <= 0.0:
		# the head only ever comes off (or bursts) on the killing shot
		var fx := 0
		if is_head:
			if final >= 140.0 or explosive:
				fx |= 2                                  # it bursts
			elif final >= 60.0 or randf() < 0.3:
				fx |= 1                                  # it comes off
		elif _tearable(part) and randf() < _tear_chance(part, final) * 1.4:
			fx |= 4                                      # the killing shot takes the limb with it
		if explosive:
			fx |= 8                                      # blown away: the corpse is thrown
		if sawn:
			if is_head:
				fx = 1                                   # sawn clean off
			elif _tearable(part):
				fx = 4                                   # the limb goes with it
			else:
				fx = 0
				var arms := ["arm_l", "arm_r", "fore_l", "fore_r"].filter(func(x): return _tearable(x))
				if not arms.is_empty():
					_sever(arms.pick_random(), dir, force)    # through the body: an arm comes off as it goes
		if source == "player" or source.begins_with("p"):
			Net.award(source, ((LesserLC.LESSER_LATE_KILL if has_meta("lich_late") else LesserLC.LESSER_KILL + (LesserLC.LESSER_HEAD if is_head else 0))) if lesser else (50 + (50 if is_head else 0) + (500 if etype == "shade" else 0)))   # --- lesser: 20 (+20 head); FIXER: 5 once its Lich is past 3 min
		elif source.begins_with("def:"):
			Net.award(source.substr(4), 30)  # kills by your sentry / wire pay the builder
		if _DBG_CUT:
			print("KILL fx=%d part=%s" % [fx, part])
		_die(dir, force, part, pos, fx, Net.killer_of(source), is_head)
		return {"killed": true, "head": is_head}
	# heavy hits tear limbs off: arms fairly easily, legs only to big hits (crawlers stay rare).
	# Pellets from one shot add up (they land within the same few milliseconds).
	var now := Time.get_ticks_msec()
	if now - int(_cut_acc.get(part + "_t", 0)) > 30:
		_cut_acc[part] = 0.0
	_cut_acc[part] = float(_cut_acc.get(part, 0.0)) + final
	_cut_acc[part + "_t"] = now
	if sawn and _tearable(part):
		_sever(part, dir, force)                        # the saw always takes the limb
	elif _tearable(part) and randf() < _tear_chance(part, float(_cut_acc[part])):
		_cut_acc[part] = 0.0
		_sever(part, dir, force)
	elif explosive and randf() < 0.35:
		var limbs := ["fore_l", "fore_r", "arm_l", "arm_r", "shin_l", "shin_r"].filter(func(x): return _tearable(x))
		if not limbs.is_empty():
			_sever(limbs.pick_random(), dir, force)
	return {"killed": false, "head": is_head}


# ------------------------------------------------------------------ fire (THE BRAZIER)

const BURN_TIME := 3.0      # s a zombie keeps burning after the fire last touched it
const BURN_DPS := 50.0      # afterburn, x the tier's damage multiplier of the fire that lit it
const BURN_MULT := [1.0, 1.15, 1.32, 1.52, 1.78, 2.1, 2.5]
const MAX_BURN_FX := 16     # zombies showing flames at once (the rest just char)
static var _burn_fx_n := 0
static var _flame_log := OS.has_environment("GP_FLAME") or "--flamelog" in OS.get_cmdline_user_args()
var burn_t := 0.0
var burn_dps := 0.0
var burn_src := "player"
var burn_tier := 0
var char_amt := 0.0         # 0..1, how scorched it looks (never goes back)
var _char_shown := 0.0
var _burn_tick := 0.5
var _burn_pts_ms := -100000
var _burn_flinch_ms := -100000
var _burn_in_ms := -100000      # the stream (or its splash) last reached it: no afterburn on top of it
var _burn_patch_ms := -100000   # a patch last burnt it: patches lying over each other don't add up
var _burn_fx: GPUParticles3D = null
var _burn_fx_tier := -1
# The fire's tier over the network: the snapshot only says "burning" (its flags byte is full),
# so the host sends a zombie's tier when it changes (Net.burn_tier_changed, batched with the
# snapshots; a late joiner gets them all after the welcome). On the host it's the tier its
# clients were last told, on a puppet the tier the host said.
var net_burn_tier := 0
var _burn_seen_ms := -100000    # (a puppet) a fire seen on this machine last touched it: its colour shows first
const BURN_SEEN_MS := 500       # then the host's word again (a guess near a teammate's jet never sticks)
var _blog := {}
var _blog_t := 0.0


## THE BRAZIER's fire on this zombie (the stream, its splash, a burning patch): damage with
## no head or limb multipliers, then it keeps burning for BURN_TIME (afterburn). On a
## client's puppet it only shows (the host is told through Net.flame_hits).
func burn_hit(dmg: float, pos: Vector3, dir: Vector3, source: String, tier: int, kind: String = "stream") -> Dictionary:
	if dead:
		return {}
	if lich != null: return lich.burn_hit(dmg, pos, dir, source)   # --- lich (INTEGRATOR): half damage, no burning look
	if manpig != null: return manpig.burn_hit(dmg, pos, dir, source)   # --- manpig: full damage, no burning look
	if shade != null and shade.untouchable():
		if not puppet:
			shade.spook(0.0)
		return {"killed": false}
	if puppet:
		burn_visual(tier)
		_burn_flinch(pos, dir)
		return {"killed": false}
	if kind == "patch":
		if Time.get_ticks_msec() - _burn_patch_ms < 230:
			return {"killed": false}
		_burn_patch_ms = Time.get_ticks_msec()
	else:
		_burn_in_ms = Time.get_ticks_msec()
	var final := dmg * (1.2 if rising > 0.0 else 1.0)
	if shade != null:
		final = minf(final, maxf(e_quarter_left(), 0.0)) if not shade.fleeing else 0.0
	hp -= final
	if shade != null:
		shade.spook(final)
	var first := burn_t <= 0.0
	burn_t = BURN_TIME
	burn_dps = BURN_DPS * float(BURN_MULT[clampi(tier, 0, 6)])
	burn_src = source
	burn_tier = tier
	if tier != net_burn_tier:
		net_burn_tier = tier
		Net.burn_tier_changed(self)
	_burn_vis(tier)
	_blog_add(source, kind, final)
	if first and pain_cd <= 0.0:
		pain_cd = 0.8
		_vocal("zpain", -3.0, 35.0)
	if kind != "patch":        # (the stream's stagger roll; standing in a patch only burns)
		impact(0.05 * (1.0 + 0.05 * tier), 0.0, dir)
	_burn_flinch(pos, dir)
	if source == "player" or source.begins_with("p"):
		var now := Time.get_ticks_msec()
		if now - _burn_pts_ms >= 500:
			_burn_pts_ms = now
			Net.award(source, 10)
	if hp <= 0.0:
		_burn_die(dir, pos, source)
		return {"killed": true}
	return {"killed": false}


## A teammate's fire seen on this machine (visual only): it catches, in that fire's colour.
func burn_visual(tier: int) -> void:
	if dead or lich != null or manpig != null:   # --- lich (INTEGRATOR): the Lich already burns (--- manpig: no fire look on it)
		return
	burn_tier = tier
	burn_t = maxf(burn_t, 0.5)
	_burn_seen_ms = Time.get_ticks_msec()
	_burn_vis(tier)


## (a puppet) The host says its fire is now this tier: it burns in that colour, unless a fire
## seen here is on it right now (that one shows; the host's word takes over once it's gone).
func net_burn_tier_in(tier: int) -> void:
	net_burn_tier = tier
	if Time.get_ticks_msec() - _burn_seen_ms > BURN_SEEN_MS:
		burn_tier = tier
		if _burn_fx != null:
			_burn_vis(tier)


func _burn_flinch(pos: Vector3, dir: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now - _burn_flinch_ms < 400:
		return
	_burn_flinch_ms = now
	react(_part_at(pos), pos, dir, 0.8, false, true)


func _burn_die(dir: Vector3, pos: Vector3, source: String) -> void:
	if source == "player" or source.begins_with("p"):
		Net.award(source, (LesserLC.LESSER_LATE_KILL if has_meta("lich_late") else LesserLC.LESSER_KILL) if lesser else 50 + (500 if etype == "shade" else 0))   # --- lesser (INTEGRATOR): a burnt lesser pays 20 (FIXER: 5 when late)
	_blog_flush()
	_die(dir, 1.0, "chest", pos, 16, Net.killer_of(source), false)


## Every physics frame while it burns (or its fire is dying down): the afterburn (host),
## the char creeping over it, the emitter.
func _burn_process(delta: float) -> void:
	if burn_t > 0.0:
		burn_t -= delta
		char_amt = minf(char_amt + delta / 1.5, 1.0)
		if _burn_fx != null:
			_burn_fx.position.y = (0.45 if (crawling or down_t > 0.0) else 1.0) * s
		if not puppet:
			_burn_tick -= delta
			if _burn_tick <= 0.0:
				_burn_tick += 0.5
				var d := burn_dps * 0.5 if Time.get_ticks_msec() - _burn_in_ms > 150 else 0.0     # (still in the stream: it's the stream that burns)
				if shade != null:
					d = minf(d, maxf(e_quarter_left(), 0.0)) if not shade.fleeing else 0.0
				hp -= d
				if shade != null:
					shade.spook(d)
				_blog_add(burn_src, "after", d)
				if hp <= 0.0:
					_burn_die(Vector3.UP, global_position + Vector3.UP * s, burn_src)
					return
	elif _burn_fx != null:
		_burn_fx.emitting = false
		_burn_fx_n -= 1
		Fx.free_later(_burn_fx, 0.8)
		_burn_fx = null
		_burn_fx_tier = -1
		_burn_tick = 0.5
	if _flame_log and not _blog.is_empty():
		_blog_t += delta
		if _blog_t >= 1.0:
			_blog_flush()


## Freed while burning (a restart, a map change, a host restart): give its flames' slot back.
func _exit_tree() -> void:
	if _burn_fx != null:
		_burn_fx_n -= 1
		_burn_fx = null


## Flames licking up off the body (at most MAX_BURN_FX zombies at once show them).
func _burn_vis(tier: int) -> void:
	if _burn_fx != null:
		if _burn_fx_tier != tier:
			_burn_fx_tier = tier
			_burn_fx.material_override = load("res://scripts/flame_fx.gd").draw_mat(tier)
		return
	if _burn_fx_n >= MAX_BURN_FX or not is_inside_tree():
		return
	_burn_fx_n += 1
	_burn_fx_tier = tier
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.15, 0.45, 0.15) * s
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, 1.5, 0)
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.scale_curve = load("res://scripts/flame_fx.gd")._curve_tex([Vector2(0, 0.7), Vector2(0.4, 1.0), Vector2(1, 0.25)])
	p.process_material = pm
	p.amount = 20
	p.lifetime = 0.5
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 5, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.55)
	p.draw_pass_1 = q
	p.material_override = load("res://scripts/flame_fx.gd").draw_mat(tier)
	add_child(p)
	p.position = Vector3(0, 1.0 * s, 0)
	p.emitting = true
	_burn_fx = p


## Debug (--flamelog / GP_FLAME): the fire damage it took, summed per second.
func _blog_add(source: String, kind: String, d: float) -> void:
	if not _flame_log:
		return
	var k := source + "|" + kind
	_blog[k] = float(_blog.get(k, 0.0)) + d


func _blog_flush() -> void:
	if not _flame_log or _blog.is_empty():
		return
	for k in _blog:
		var sk: PackedStringArray = (k as String).split("|")
		print("BURN id=%d type=%s src=%s kind=%s dmg=%.1f over=%.2fs hp=%.0f" % [net_id if net_id != 0 else get_instance_id(), etype, sk[0], sk[1],
			_blog[k], _blog_t, hp])
	_blog.clear()
	_blog_t = 0.0


var _hit_snd_ms := -100000         # when its last hit sound played, and whether a headshot's
var _hit_snd_head := false


## The visible reaction to a hit: joint torques, shove, stagger, flash, blood.
func react(part: String, pos: Vector3, dir: Vector3, force: float, explosive: bool, burn: bool = false) -> void:
	if lich != null: lich.react(part, pos, dir, force, explosive); return   # --- lich
	if manpig != null: manpig.react(part, pos, dir, force, explosive); return   # --- manpig
	if dead or not pivots.has(part):
		return
	var is_head := part == "head"
	var local := to_local(pos)
	var ld := global_basis.inverse() * dir.normalized()
	var resist := 1.0 / s
	var piv: Node3D = pivots[part]
	var r := local - to_local(piv.global_position)
	_kick(part, r.cross(ld) * force * 4.6 * resist / maxf(r.length(), 0.25))
	if PARENT.has(part) and PARENT[part] != "hips":
		var pp: Node3D = pivots[PARENT[part]]
		var r2 := local - to_local(pp.global_position)
		_kick(PARENT[part], r2.cross(ld) * force * 2.1 * resist / maxf(r2.length(), 0.3))
	var tr := local - to_local((pivots["chest"] as Node3D).global_position)
	_kick("chest", tr.cross(ld) * force * 2.0 * resist + Vector3(0, randf_range(-1.0, 1.0) * force * 0.3, 0))
	_kick("hips", Vector3(ld.z, 0, -ld.x) * force * 0.35 * resist)
	if part == "chest" or part == "hips":
		# a body shot jerks the arms too
		_kick("arm_l", Vector3(-randf() * force * 0.6, 0, randf_range(-0.4, 0.4) * force) * resist)
		_kick("arm_r", Vector3(-randf() * force * 0.6, 0, randf_range(-0.4, 0.4) * force) * resist)
	if is_head:
		_kick("head", Vector3(ld.z, randf_range(-0.5, 0.5), -ld.x) * force * 1.5)
		mouth = 1.0
	if part.begins_with("leg") or part.begins_with("shin"):
		limp = minf(limp + 0.25, 0.8)
		_kick("hips", Vector3(0.0, 0.0, (0.6 if part.ends_with("_l") else -0.6)) * force * 0.3)
	if burn:
		return                       # fire: a flinch only (no blood, no hit sound, no shove: the jet never pins one)
	var push := Vector3(dir.x, 0, dir.z).normalized() * force * (0.3 if etype != "brute" else 0.1)
	knock = (knock + push).limit_length(KNOCK_MAX)
	stagger = maxf(stagger, (0.08 + force * 0.025) * resist + (0.3 if is_head else 0.0))
	flash_t = 0.06
	if explosive:
		stagger = 1.0
	Fx.blood(pos, dir, 5 if not is_head else 10)
	# one hit sound per zombie per 40 ms (a shotgun's pellets landed together: one thump, not
	# a dozen stacked; each play costs the main thread), though a headshot still gets its crack
	var now := Time.get_ticks_msec()
	if now - _hit_snd_ms >= 40 or (is_head and not _hit_snd_head):
		_hit_snd_ms = now
		_hit_snd_head = is_head
		Sfx.play3d("headshot" if is_head else "hit", pos, -2.0, 0.15, 35.0)
	if randf() < 0.3 and pain_cd <= 0.0:
		pain_cd = 0.8
		_vocal("zpain", -3.0, 35.0)


func _tearable(part: String) -> bool:
	if part == "head" or part == "chest" or part == "hips" or not pivots.has(part) or severed.has(part):
		return false
	if shade != null and (part.begins_with("leg") or part.begins_with("shin")):
		return false                 # the Shade never walks anyway; it keeps its legs
	return true


## Chance a hit of this size tears the part off.
func _tear_chance(part: String, final: float) -> float:
	var need := 45.0
	var p := 0.5
	match part.left(3):
		"for":
			need = 35.0
			p = 0.3
		"arm":
			need = 60.0
			p = 0.28
		"shi":
			need = 60.0
			p = 0.2
		"leg":
			need = 78.0
			p = 0.13
	if etype == "brute":
		need *= 1.6
	if final < need:
		return 0.0
	return minf(p * (0.6 + 0.4 * final / need), 0.85)


func _sever(part: String, dir: Vector3, force: float) -> void:
	if severed.has(part) or not pivots.has(part):
		return
	_finish_iron()                 # (its iron isn't on yet: on now, so the limb takes its share)
	severed[part] = true
	if _DBG_CUT and not puppet:
		print("SEVER %s" % part)
	if not puppet:
		if (part.begins_with("leg") or part.begins_with("shin")) and not crawling:
			crawl_style = 0 if speed < 2.0 else (1 if speed < 3.4 else 2)   # how it crawls follows how fast it was
		Net.enemy_severed(self, part, dir, force)
	var piv: Node3D = pivots[part]
	# an upper arm / thigh takes the forearm / shin with it
	var meshes: Array = part_meshes[part].duplicate()
	if CHILD.has(part) and not severed.has(CHILD[part]):
		severed[CHILD[part]] = true
		meshes += part_meshes[CHILD[part]]
		for m in part_meshes[CHILD[part]]:
			all_meshes.erase(m)
		part_meshes[CHILD[part]] = []
	for m in meshes:
		if is_instance_valid(m) and m.has_meta("piece"):
			(m as MeshInstance3D).visible = true
	_sync_bones()
	var rb := Ragdoll.body_from(Game.world, piv, meshes, (3.5 if CHILD.has(part) else 2.0) * s, velocity + (dir + Vector3.UP * 0.5).normalized() * (2.0 + force * 0.3))
	rb.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
	for m in part_meshes[part]:
		all_meshes.erase(m)
	part_meshes[part] = []
	_stump(piv)
	if part.begins_with("leg") or part.begins_with("shin"):
		_start_crawling()
	Fx.blood(piv.global_position, dir, 14)
	Fx.call_later(2.5, rb, "set_can_sleep", [true])        # (it may rest once it has landed, and is
	Fx.call_later(12.0, rb, "set_freeze_enabled", [true])  # frozen where it lies, as a corpse is)
	Fx.call_later(25.0, rb, "queue_free")
	Sfx.play3d("headshot", piv.global_position, 0.0, 0.1)


## A ragged, bloody end where the limb was, with a bone end showing.
func _stump(piv: Node3D) -> void:
	var par := piv.get_parent() as Node3D
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05 * s
	sm.height = 0.07 * s
	sm.radial_segments = 14
	sm.rings = 7
	m.mesh = sm
	m.material_override = Art.wet_mat("flesh", Color(0.75, 0.2, 0.18))      # raw, wet meat
	par.add_child(m)
	m.position = piv.position
	var bone := MeshInstance3D.new()
	var bb := CylinderMesh.new()                 # a round bone end, slightly flared
	bb.top_radius = 0.009 * s
	bb.bottom_radius = 0.012 * s
	bb.height = 0.06 * s
	bb.radial_segments = 12
	bb.rings = 1
	bone.mesh = bb
	bone.material_override = Art.wet_mat("white", Color(0.66, 0.6, 0.48))
	par.add_child(bone)
	bone.position = piv.position + Vector3.DOWN * 0.03 * s
	var pn := str(par.name)
	if part_meshes.has(pn):
		part_meshes[pn].append(m)
		part_meshes[pn].append(bone)
	all_meshes.append(m)
	_bleed_from(m, 6)


func _bleed_from(n: Node3D, left: int) -> void:
	if not is_instance_valid(n) or dead or left <= 0:
		return
	Fx.blood(n.global_position, Vector3.DOWN, 3)
	Fx.call_later(0.6, self, "_bleed_from", [n, left - 1])


func arms_left() -> int:
	var n := 0
	for side in ["_l", "_r"]:
		if not severed.has("arm" + side) and not severed.has("fore" + side):
			n += 1
	return n


func legs_left() -> int:
	var n := 0
	for side in ["_l", "_r"]:
		if not severed.has("leg" + side) and not severed.has("shin" + side):
			n += 1
	return n


func _start_crawling() -> void:
	if crawling:
		return
	crawling = true
	if _DBG_CUT:
		print("CRAWL %s puppet=%s style=%d arms=%d" % [etype, puppet, crawl_style, arms_left()])
	down_t = 0.0
	attacking = 0.0
	attack_range = 1.25 * s
	_vocal("zpain", 1.0, 35.0)


func _die(dir: Vector3, force: float, part: String, pos: Vector3, pop_head: int, killer: int = 0, head: bool = false) -> void:
	if dead:
		return
	if lich != null: lich.die(dir, killer); return   # --- lich
	if manpig != null: manpig.die(dir, killer); return   # --- manpig
	if not puppet:
		Net.enemy_died(self, dir, force, part, pos, pop_head, killer, head)
	dead = true
	remove_from_group("enemy")
	if _burn_fx != null:
		_burn_fx_n -= 1
		_burn_fx = null
	Game.kills += 1
	died.emit(self)
	if shade != null:
		shade._flesh_visible(true)    # it may die mid-blink
		shade._bones_visible(false)
	if lesser and (pop_head & LESSER_UNBOUND): lesser_fx("collapse_puff", [self])   # --- lesser: unbound, its green fire snuffed out
	_finish_iron()                 # (killed before its iron went on: it goes on now, for the corpse)
	_to_pieces()
	var rd := Ragdoll.new()
	Game.world.add_child(rd)
	rd.build(self, dir, force, part, pos, pop_head)
	if pop_head & 1:
		Sfx.play3d("headshot", pos, 2.0, 0.1)
	elif randf() < 0.7:
		Sfx.play3d_pitched(Sfx.pick("zdeath"), global_position + Vector3.UP * 1.0, -3.0, _voice_pitch(), 0.06, 40.0)
	queue_free()
