class_name PigCarcass
extends RefCounted
## THE SLAUGHTERHOUSE's dead pigs: one parametric carcass system.
##
## Each carcass is a STATE (a Dictionary rolled only from a seed, so every peer
## builds the same map): pose, an opened belly or a rotted flank breach, size,
## build, sow, ears, tail, coat, tint, rot (fresh .. skeletal) with its bloat and
## collapse, blood and its age, frost, scald, missing legs / head, entrails and a
## list of wound spots. Geometry for the big damage (pose meshes with open
## variants, legs and the head cut off behind stump caps: tools/pigs/build_pigs.py
## -> assets/models/pigs/pig_meshes.res), the shader for the rest
## (shaders/pig.gdshader): every carcass shares one material and finds its own
## state in a row of a float data texture (the REGISTRY), so a carcass can gain
## wounds and blood at runtime (shooting one: on_shot()).
##
## Placement: state = roll(seed, profile("kill_floor", {...})), then spawn(parent,
## state, xf) -> Node3D with three levels of detail (visibility ranges, no
## shadows, never batched). The corpse pit's MultiMeshes are pile_multimeshes().
## Sets: "props" (lying / hanging, 512 rows) and "pile" (4096 rows).
## The pit is ROTTING ONLY (rot >= ROT_ROTTING, no frost, no scald), enforced in
## normalise(). Runtime wounds are local to the peer that shot (no RPC).

const MESHES := "res://assets/models/pigs/pig_meshes.res"
const SHADER := "res://shaders/pig.gdshader"
const SHADER_PILE := "res://shaders/pig_pile.gdshader"
const TEX_DETAIL := "res://assets/textures/slaughter/pig_detail.png"
const TEX_RAMP := "res://assets/textures/slaughter/pig_rot_ramp.png"

const ROT_ROTTING := 0.40
const W := 16                       # texels per row: 4 state + 12 spots
const ROWS := {"props": 512, "pile": 4096}
const SEEDED_CAP := {"props": 6, "pile": 2}
const HIT_CAP := {"props": 6, "pile": 4}

# wound kinds (a spot's kind; 6-10 are geometry: open belly / flank, missing parts, split)
const STUCK := 1
const BOLT := 2
const STAB := 3
const BULLET := 4
const GASH := 5
const GUTTED := 6
const BREACH := 7
const LIMB_OFF := 8
const HEAD_OFF := 9
const SPLIT := 10
const FLAYED := 11
const SCALD := 12
const BRUISE := 13
const BITE := 14
const MAGGOTS := 15
const BURN := 16
const BULLET_RT := 17               # a runtime bullet hole: its own fresh blood, whatever the carcass's age
const KIND_NAMES := {17: "bullet_rt", 1: "stuck", 2: "bolt", 3: "stab", 4: "bullet", 5: "gash", 6: "gutted", 7: "breach", 8: "limb_off",
	9: "head_off", 10: "split", 11: "flayed", 12: "scald", 13: "bruise", 14: "bite", 15: "maggots", 16: "burn"}
# (seeded spots past the cap: the most visible first)
const PRIORITY := [STUCK, BOLT, BULLET, GASH, FLAYED, STAB, BITE, MAGGOTS, BRUISE, SCALD, BURN]

# missing bits -> part ids
const M_FL := 1
const M_FR := 2
const M_HL := 4
const M_HR := 8
const M_HEAD := 16

# levels of detail: [begin, end] metres
const LOD_LYING := [[0.0, 6.0], [6.0, 18.0], [18.0, 40.0]]
const LOD_HANG := [[0.0, 6.0], [6.0, 20.0], [20.0, 45.0]]

const STAGES := [["fresh", 0.0, 0.15], ["early", 0.15, 0.35], ["bloated", 0.35, 0.55], ["discoloured", 0.55, 0.75], ["decaying", 0.75, 0.9], ["skeletal", 0.9, 1.0]]

## Placement profiles (§4.1 of the design). gore: weights for 0..3; stages: weights
## per rot stage (else rot range); poses: weights; blood: range scaled by gore;
## chances for the wounds; frost / scald ranges.
const PROFILES := {
	"pens": {"gore": [40, 45, 15, 0], "rot": [0.45, 1.0], "stages": {"bloated": 30, "discoloured": 35, "decaying": 25, "skeletal": 10},
		"poses": {"side_stiff": 3, "side_bent": 2, "back": 2, "belly": 2, "curled": 2}, "back_rot": [0.35, 0.75],
		"blood": [0.0, 0.25], "age": [0.8, 1.0], "stuck": 0.05, "bolt": 0.1, "bullet": 0.25, "bite": 0.4, "bruise": 0.5,
		"gut": 0.15, "legs": 0.3, "head": 0.3, "flay": 0.3},
	"kill_floor": {"gore": [0, 15, 45, 40], "rot": [0.03, 0.40],
		"poses": {"side_stiff": 3, "side_bent": 3, "belly": 2, "curled": 1, "back": 1},
		"blood": [0.5, 1.0], "age": [0.0, 0.35], "scald": [0.0, 0.6], "stuck": 0.9, "bolt": 0.7, "bullet": 0.05, "bite": 0.05,
		"bruise": 0.2, "scald_patch": 0.25, "gut": 1.0, "legs": 1.0, "head": 1.0, "flay": 1.0},
	"kill_rail": {"gore": [10, 50, 40, 0], "rot": [0.05, 0.30], "poses": {"hang": 1, "hang_belly": 1, "hang_split": 1},
		"blood": [0.2, 0.6], "age": [0.2, 0.5], "scald": [0.9, 1.0], "stuck": 1.0, "bolt": 0.6, "bruise": 0.1,
		"gut": 0.0, "legs": 0.0, "head": 0.0, "flay": 0.3},
	"scald_float": {"gore": [30, 60, 10, 0], "rot": [0.55, 0.75], "poses": {"side_stiff": 1, "back": 1},
		"blood": [0.05, 0.12], "age": [1.0, 1.0], "scald": [0.6, 1.0], "stuck": 0.6, "bolt": 0.3, "scald_patch": 1.0,
		"gut": 0.0, "legs": 0.0, "head": 0.0, "flay": 0.0},
	"scald_rail": {"gore": [70, 30, 0, 0], "rot": [0.02, 0.10], "poses": {"hang": 1},
		"blood": [0.1, 0.3], "age": [0.3, 0.3], "scald": [1.0, 1.0], "stuck": 1.0, "bolt": 0.4,
		"gut": 0.0, "legs": 0.0, "head": 0.0, "flay": 0.0},
	"freezer_rail": {"gore": [45, 40, 15, 0], "rot": [0.0, 0.10], "poses": {"hang": 2, "hang_belly": 2, "hang_split": 1},
		"blood": [0.05, 0.4], "age": [0.5, 0.9], "frost": [0.35, 0.8], "scald": [1.0, 1.0], "stuck": 0.9, "bolt": 0.4,
		"gut": 0.0, "legs": 0.0, "head": 0.0, "head_hang": 0.3, "flay": 0.0},
	"freezer_floor": {"gore": [70, 30, 0, 0], "rot": [0.0, 0.12], "poses": {"half_floor": 1, "side_stiff": 2},
		"blood": [0.0, 0.1], "age": [0.6, 0.9], "frost": [0.6, 1.0], "scald": [1.0, 1.0], "stuck": 0.8, "bolt": 0.3,
		"gut": 0.0, "legs": 0.0, "head": 0.0, "flay": 0.0},
	"pit": {"gore": [15, 35, 35, 15], "rot": [0.40, 1.0], "stages": {"bloated": 22, "discoloured": 33, "decaying": 30, "skeletal": 15},
		"poses": {"pile_side": 2, "pile_back": 2, "pile_belly": 1},
		"blood": [0.05, 0.4], "age": [0.85, 1.0], "stuck": 0.2, "bolt": 0.25, "bullet": 0.3, "bite": 0.3, "bruise": 0.1,
		"gut": 0.0, "legs": 0.5, "head": 0.4, "flay": 0.3, "pile": true},
}

static var _set: Resource = null
static var _R := {}                 # set -> registry (see _reg)
static var _mats := {}
static var _tms := {}               # mesh name -> TriangleMesh (shots)
static var _flusher: Node = null
static var shots_landed := 0        # (debug: on_shot calls that wounded a carcass)


# =================================================================== state

static func profile(name: String, over := {}) -> Dictionary:
	var p: Dictionary = (PROFILES.get(name, PROFILES["kill_floor"]) as Dictionary).duplicate(true)
	p["name"] = name
	for k in over:
		p[k] = over[k]
	return p


static func stage_of(rot: float) -> String:
	for s in STAGES:
		if rot < float(s[2]):
			return s[0]
	return "skeletal"


static func _pick(r: RandomNumberGenerator, w: Dictionary) -> String:
	var keys := w.keys()
	keys.sort()
	var tot := 0.0
	for k in keys:
		tot += float(w[k])
	var x := r.randf() * tot
	for k in keys:
		x -= float(w[k])
		if x <= 0.0:
			return k
	return keys[keys.size() - 1]


static func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


## A carcass's state from its seed and placement profile (deterministic: draws in a fixed order).
static func roll(seed: int, prof: Dictionary) -> Dictionary:
	var r := _rng(seed)
	var st := {"seed": seed, "profile": prof.get("name", "kill_floor")}
	# gore level
	var gw: Array = prof.get("gore", [25, 25, 25, 25])
	var g := int(_pick(r, {"0": gw[0], "1": gw[1], "2": gw[2], "3": gw[3]}))
	if prof.has("gore_fixed"):
		g = int(prof["gore_fixed"])
	g = clampi(g + int(prof.get("gore_bias", 0)), 0, 3)
	st["gore"] = g
	# rot (by stage weights, or a range)
	var rr: Array = prof.get("rot", [0.0, 1.0])
	var rot := r.randf_range(rr[0], rr[1])
	if prof.has("stages"):
		var sn := _pick(r, prof["stages"])
		for s in STAGES:
			if s[0] == sn:
				rot = r.randf_range(maxf(float(s[1]), rr[0]), minf(float(s[2]), rr[1]))
	else:
		r.randf()
	st["rot"] = rot
	# pose (on its back only while it is bloated, where the profile says so)
	var poses: Dictionary = (prof.get("poses", {"side_stiff": 1}) as Dictionary).duplicate()
	if prof.has("back_rot") and (rot < prof["back_rot"][0] or rot > prof["back_rot"][1]):
		poses.erase("back")
	if prof.has("poses_only"):
		for k in poses.keys():
			if not k in prof["poses_only"]:
				poses.erase(k)
	var pose := _pick(r, poses)
	var open := ""
	if pose == "hang_belly":
		pose = "hang"
		open = "belly"
	st["pose"] = pose
	st["size"] = r.randf_range(0.86, 1.14) * float(prof.get("size", 1.0))
	st["build"] = r.randf_range(-1.0, 1.0)
	st["sow"] = r.randf() < 0.5
	st["ears"] = r.randi() % 2
	st["tail"] = 1 if r.randf() < 0.2 else 0
	st["coat"] = int(_pick(r, {"0": 55, "1": 20, "2": 15, "3": 10}))
	st["tint"] = Color(1.0 + r.randf_range(-0.05, 0.05), 1.0 + r.randf_range(-0.05, 0.05), 1.0 + r.randf_range(-0.05, 0.05))
	var br: Array = prof.get("blood", [0.0, 1.0])
	var gb: Array = [[0.0, 0.1], [0.1, 0.35], [0.4, 0.75], [0.75, 1.0]][g]
	st["blood"] = lerpf(br[0], br[1], r.randf_range(gb[0], gb[1]))
	var ag: Array = prof.get("age", [0.3, 0.6])
	st["blood_age"] = maxf(r.randf_range(ag[0], ag[1]), rot * 1.3)
	var fr: Array = prof.get("frost", [0.0, 0.0])
	st["frost"] = r.randf_range(fr[0], fr[1])
	var sc: Array = prof.get("scald", [0.0, 0.0])
	st["scald"] = r.randf_range(sc[0], sc[1])
	var lying := not pose.begins_with("hang") and pose != "half_floor"
	var pile := bool(prof.get("pile", false))
	# geometry damage
	var gut := float(prof.get("gut", 1.0))
	var x := r.randf()
	if lying and not pile and x < [0.0, 0.0, 0.4, 0.7][g] * gut:
		open = "belly"
	if lying and not pile and open == "" and rot >= 0.75 and (rot >= 0.9 or r.randf() < 0.4):
		open = "flank"
	else:
		r.randf()
	if open == "" and pose == "hang" and prof.get("name", "") == "kill_rail" and r.randf() < 0.0:
		open = "belly"
	st["open"] = open
	var miss := 0
	var lg := float(prof.get("legs", 1.0))
	var lchance: float = [0.0, 0.0, 0.2, 0.45][g] * lg
	if lying and r.randf() < lchance:
		miss |= [M_FL, M_FR, M_HL, M_HR][r.randi() % 4]
		if g == 3 and r.randf() < 0.4:
			miss |= [M_FL, M_FR, M_HL, M_HR][r.randi() % 4]
	else:
		r.randf()
	if lying and r.randf() < [0.0, 0.0, 0.05, 0.2][g] * float(prof.get("head", 1.0)):
		miss |= M_HEAD
	elif pose == "hang" and open == "belly" and r.randf() < float(prof.get("head_hang", 0.0)):
		miss |= M_HEAD        # (a dressed carcass: gutted and the head off)
	st["missing"] = miss
	st["entrails"] = (2 if r.randf() < 0.6 else 1) if open == "belly" and lying else 0
	# surface wounds
	var wl: Array = []
	var headless := (miss & M_HEAD) != 0
	var dressed := pose.begins_with("hang") or float(st["scald"]) > 0.5
	if not headless and r.randf() < float(prof.get("stuck", 0.5)) * (1.0 if (g >= 1 or dressed) else 0.0):
		wl.append({"kind": STUCK, "at": "throat", "r": 0.035})
	if not headless and r.randf() < float(prof.get("bolt", 0.3)):
		wl.append({"kind": BOLT, "at": "forehead", "r": 0.012})
	if r.randf() < float(prof.get("bullet", 0.0)) and not pose.begins_with("hang"):
		var at: String = ["forehead", "ear_root_l", "ear_root_r", "shoulder_l", "shoulder_r"][r.randi() % 5]
		if headless and not at.begins_with("shoulder"):
			at = "shoulder_r"
		wl.append({"kind": BULLET, "at": at, "r": r.randf_range(0.010, 0.014)})
		if r.randf() < 0.5:
			var ex := {"forehead": "neck_l", "ear_root_l": "ear_root_r", "ear_root_r": "ear_root_l", "shoulder_l": "shoulder_r", "shoulder_r": "shoulder_l"}
			wl.append({"kind": GASH, "at": ex.get(at, "flank_l"), "r": r.randf_range(0.03, 0.045)})
	var nstab := 0 if g < 2 else r.randi_range(1, 4)
	for i in nstab:
		wl.append({"kind": STAB, "at": ["neck_l", "neck_r", "shoulder_l", "shoulder_r", "flank_l", "flank_r", "chest"][r.randi() % 7], "r": 0.02,
			"j": Vector2(r.randf_range(-0.06, 0.06), r.randf_range(-0.06, 0.06))})
	if g == 3 and r.randf() < 0.5:
		wl.append({"kind": GASH, "at": ["flank_l", "flank_r", "ham_l", "ham_r", "shoulder_l"][r.randi() % 5], "r": r.randf_range(0.035, 0.05)})
	if r.randf() < [0.0, 0.0, 0.15, 0.4][g] * float(prof.get("flay", 1.0)):
		wl.append({"kind": FLAYED, "at": ["flank_l", "flank_r", "ham_l", "ham_r", "shoulder_l", "shoulder_r"][r.randi() % 6], "r": r.randf_range(0.08, 0.16)})
	if r.randf() < float(prof.get("scald_patch", 0.0)):
		wl.append({"kind": SCALD, "at": ["flank_l", "flank_r", "back", "ham_l", "shoulder_r"][r.randi() % 5], "r": r.randf_range(0.1, 0.18)})
	if r.randf() < float(prof.get("bruise", 0.0)) and g <= 2:
		wl.append({"kind": BRUISE, "at": ["ham_l", "ham_r", "shoulder_l", "shoulder_r", "flank_l", "flank_r"][r.randi() % 6], "r": r.randf_range(0.05, 0.11)})
	var nb := r.randi_range(1, 2) if r.randf() < float(prof.get("bite", 0.0)) else 0
	for i in nb:
		var at2: String = ["ear_root_l", "ear_root_r", "snout", "ham_l", "ham_r", "tail"][r.randi() % 6]
		if headless and (at2.begins_with("ear") or at2 == "snout"):
			at2 = "ham_l"
		wl.append({"kind": BITE, "at": at2, "r": r.randf_range(0.03, 0.055)})
	if rot >= 0.55 and r.randf() < 0.7:
		wl.append({"kind": MAGGOTS, "at": ["flank_l", "flank_r", "belly", "snout", "ham_l"][r.randi() % 5], "r": r.randf_range(0.06, 0.13)})
	if headless and rot >= 0.55:
		# (a fresh neck stump is the cap's own meat, fat and bone rings: no noisy gash over it)
		wl.append({"kind": MAGGOTS, "at": "neck_cut", "r": 0.0})
	st["wounds"] = wl
	return normalise(st)


## Clamps a (partial, hand-written or rolled) state and derives the rest. The pit's rule lives here.
static func normalise(st: Dictionary) -> Dictionary:
	var s := st.duplicate(true)
	var defaults := {"pose": "side_stiff", "open": "", "size": 1.0, "build": 0.0, "sow": false, "ears": 0, "tail": 0, "coat": 0,
		"tint": Color(1, 1, 1), "rot": 0.0, "blood": 0.0, "frost": 0.0, "scald": 0.0, "missing": 0, "entrails": 0, "wounds": [], "gore": 1, "seed": 0, "profile": ""}
	for k in defaults:
		if not s.has(k):
			s[k] = defaults[k]
	if s["profile"] == "pit":
		# THE PIT IS ROTTING ONLY: bloated, discoloured, decaying or skeletal; nothing fresh, frozen or scalded
		s["rot"] = maxf(float(s["rot"]), ROT_ROTTING)
		s["frost"] = 0.0
		s["scald"] = 0.0
		if int(s["coat"]) == 3:
			s["coat"] = 0
	var rot := clampf(float(s["rot"]), 0.0, 1.0)
	s["rot"] = rot
	if not s.has("bloat"):
		var jit := (_rng(int(s["seed"]) + 31).randf() - 0.5) * 0.3
		s["bloat"] = clampf(smoothstep(0.2, 0.45, rot) * (1.0 - smoothstep(0.6, 0.85, rot)) + jit * smoothstep(0.2, 0.4, rot) * (1.0 - smoothstep(0.7, 0.85, rot)), 0.0, 1.0)
	if not s.has("collapse"):
		s["collapse"] = smoothstep(0.7, 1.0, rot)
	if not s.has("blood_age"):
		s["blood_age"] = rot * 1.3
	s["blood_age"] = clampf(maxf(float(s["blood_age"]), rot * 1.3), 0.0, 1.0)
	s["blood"] = clampf(float(s["blood"]), 0.0, 1.0)
	s["frost"] = clampf(float(s["frost"]), 0.0, 1.0)
	s["scald"] = clampf(float(s["scald"]), 0.0, 1.0)
	var pose: String = s["pose"]
	var lying := not pose.begins_with("hang") and pose != "half_floor" and not pose.begins_with("pile")
	if lying and rot >= 0.9 and s["open"] == "":
		s["open"] = "flank"
	if s["open"] == "flank":
		s["entrails"] = 0
	if pose.begins_with("hang"):
		s["missing"] = int(s["missing"]) & ~(M_HL | M_HR)
	if pose == "hang_split" or pose == "half_floor" or pose.begins_with("pile"):
		s["open"] = ""
	if float(s["frost"]) > 0.0:
		var wl: Array = []
		for w in s["wounds"]:
			if int(w["kind"]) != MAGGOTS:
				wl.append(w)
		s["wounds"] = wl
	s["stage"] = stage_of(rot)
	return s


## What "no two neighbours alike" compares.
static func signature(st: Dictionary) -> String:
	# (under heavy frost the coat and ears don't show: they don't count as a difference)
	var frosted := float(st.get("frost", 0.0)) > 0.5
	return "%s|%s|%s|%d|%d|%d|%d" % [st["pose"], st["open"], st.get("stage", stage_of(st["rot"])), int(int(st["missing"]) != 0), int(st["gore"]),
		-1 if frosted else int(st["coat"]), -1 if frosted else int(st["ears"])]


## roll(), re-rolled (up to 4 times) while a carcass within `near` metres has the same signature.
## placed: Array of [Vector3, signature]; this one is appended.
static func roll_distinct(seed: int, prof: Dictionary, pos: Vector3, placed: Array, near := 3.0) -> Dictionary:
	var st := {}
	for k in 5:
		st = roll(seed + k * 104729, prof)
		var sig := signature(st)
		var clash := false
		for pl in placed:
			if (pl[0] as Vector3).distance_to(pos) < near and pl[1] == sig:
				clash = true
				break
		if not clash:
			break
	placed.append([pos, signature(st)])
	return st


static func state_hash(states: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	for s in states:
		var d: Dictionary = s
		var keys := d.keys()
		keys.sort()
		var parts := PackedStringArray()
		for k in keys:
			if k == "row":
				continue
			parts.append("%s=%s" % [k, var_to_str(d[k])])
		ctx.update(";".join(parts).to_utf8_buffer())
	return ctx.finish().hex_encode()


## The pose mesh's base name for a state ("side_stiff_belly", "hang", "pile_back", ...).
static func mesh_base(st: Dictionary) -> String:
	var pose: String = st["pose"]
	if pose.begins_with("pile") or pose == "hang_split" or pose == "half_floor":
		return pose
	return pose + ("_" + str(st["open"]) if st["open"] != "" else "")


## The hidden-part mask (bit = part id) for a state.
static func hidden_mask(st: Dictionary) -> int:
	var m := 0
	var miss := int(st["missing"])
	if miss & M_FL: m |= 1 << 1
	if miss & M_FR: m |= 1 << 2
	if miss & M_HL: m |= 1 << 3
	if miss & M_HR: m |= 1 << 4
	if miss & M_HEAD:
		m |= (1 << 5) | (1 << 6) | (1 << 7) | (1 << 8) | (1 << 9)
	if int(st["ears"]) == 0:
		m |= (1 << 8) | (1 << 9)
	else:
		m |= (1 << 6) | (1 << 7)
	if int(st["tail"]) == 1:
		m |= 1 << 10
	if not st["sow"]:
		m |= 1 << 11
	var e := int(st["entrails"])
	if e == 0:
		m |= (1 << 12) | (1 << 13)
	elif e == 1:
		m |= 1 << 12
	return m


# =================================================================== meshes and materials

static func meshes() -> Resource:
	if _set == null and ResourceLoader.exists(MESHES):
		_set = load(MESHES)
	return _set


static func mesh(name: String) -> Mesh:
	var s := meshes()
	if s == null:
		return null
	return (s.get_meta("meshes") as Dictionary).get(name)


static func anchors(base: String) -> Dictionary:
	var s := meshes()
	if s == null:
		return {}
	return (s.get_meta("anchors") as Dictionary).get(base, {})


## The shared material for a set and level of detail ("props" 0..2, "pile" 0..2).
static func material(set_name: String, lod: int) -> ShaderMaterial:
	var key := "%s%d" % [set_name, lod]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_PILE if set_name == "pile" else SHADER)
	m.set_shader_parameter("detail_tex", load(TEX_DETAIL))
	m.set_shader_parameter("ramp_tex", load(TEX_RAMP))
	if set_name == "pile":
		# (pile: near / mid / far)
		m.set_shader_parameter("detail", lod <= 1)
		m.set_shader_parameter("max_spots", [6, 4, 2][mini(lod, 2)])
	else:
		m.set_shader_parameter("detail", lod == 0)
		m.set_shader_parameter("max_spots", 2 if lod >= 2 else 12)
	m.set_shader_parameter("reg_tex", _reg(set_name)["tex"])
	_mats[key] = m
	return m


# =================================================================== the registry

static func _reg(set_name: String) -> Dictionary:
	if _R.has(set_name):
		return _R[set_name]
	var n: int = ROWS[set_name]
	var img := Image.create_empty(W, n, false, Image.FORMAT_RGBAF)
	img.fill(Color(0, 0, 0, 0))
	var reg := {"img": img, "tex": ImageTexture.create_from_image(img), "next": 0, "states": {}, "seeded": {}, "hits": {},
		"mesh": {}, "xf": {}, "hash": {}, "node": {}, "burn": {}, "dirty": false}
	_R[set_name] = reg
	for k in _mats:
		if (k as String).begins_with(set_name):
			(_mats[k] as ShaderMaterial).set_shader_parameter("reg_tex", reg["tex"])
	return reg


## A fresh registry for a map (rows from 0 again); its flusher node lives under `owner_node`
## (uploads at most once a frame) and clears the static state when the map goes.
static func begin(owner_node: Node) -> void:
	_R.clear()
	_reg("props")
	_reg("pile")
	if is_instance_valid(_flusher):
		_flusher.queue_free()
	_flusher = Flusher.new()
	_flusher.name = "PigRegistry"
	if owner_node != null:
		owner_node.add_child(_flusher)


class Flusher extends Node:
	func _process(_d: float) -> void:
		PigCarcass.flush()

	func _exit_tree() -> void:
		if PigCarcass._flusher == self:
			PigCarcass._flusher = null
			PigCarcass._R.clear()
			PigCarcass._tms.clear()


static func flush() -> void:
	for k in _R:
		var reg: Dictionary = _R[k]
		if reg["dirty"]:
			reg["dirty"] = false
			(reg["tex"] as ImageTexture).update(reg["img"])


static var _flush_queued := false


static func _touch(reg: Dictionary) -> void:
	reg["dirty"] = true
	if is_instance_valid(_flusher) and _flusher.is_inside_tree():
		return
	# no flusher node (a tool, an old caller): upload once at the end of this frame
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		flush()
	elif not _flush_queued:
		_flush_queued = true
		tree.process_frame.connect(_deferred_flush, CONNECT_ONE_SHOT)


static func _deferred_flush() -> void:
	_flush_queued = false
	flush()


static func _alloc(set_name: String) -> int:
	var reg := _reg(set_name)
	var row: int = reg["next"]
	if row >= int(ROWS[set_name]):
		push_warning("PigCarcass: %s registry full, rows reused" % set_name)
		row = row % int(ROWS[set_name])
	reg["next"] = int(reg["next"]) + 1
	return row


## Writes a state into a row (state texels and seeded spots on the given pose mesh).
static func _write(set_name: String, row: int, st: Dictionary, base: String) -> void:
	var reg := _reg(set_name)
	var img: Image = reg["img"]
	var flags := 0
	var pose: String = st["pose"]
	if pose.begins_with("hang"):
		flags |= 2
	else:
		flags |= 1
	var tint: Color = st["tint"]
	img.set_pixel(0, row, Color(st["rot"], st["blood"], st["blood_age"], st["frost"]))
	img.set_pixel(1, row, Color(st["bloat"], st["collapse"], st["scald"], float(hidden_mask(st))))
	img.set_pixel(3, row, Color(float(st["coat"]), st["build"], 0.0, float(flags)))
	var anc := anchors(base)
	var spots: Array = []
	var cap: int = SEEDED_CAP[set_name]
	var wl: Array = (st["wounds"] as Array).duplicate()
	wl.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return PRIORITY.find(int(a["kind"])) < PRIORITY.find(int(b["kind"])))
	for w in wl:
		if spots.size() >= cap:
			break
		var p: Variant = _resolve(w, anc, base)
		if p == null:
			continue
		var rr := float(w["r"])
		if rr <= 0.0:
			rr = 0.06
		spots.append([p, int(w["kind"]), rr])
	for i in spots.size():
		var p: Vector3 = spots[i][0]
		img.set_pixel(4 + i, row, Color(p.x, p.y, p.z, float(spots[i][1]) + clampf(spots[i][2], 0.001, 0.999)))
	for i in range(spots.size(), W - 4):
		img.set_pixel(4 + i, row, Color(0, 0, 0, 0))
	img.set_pixel(2, row, Color(tint.r, tint.g, tint.b, float(spots.size())))
	reg["seeded"][row] = spots.size()
	reg["hits"][row] = 0
	reg["states"][row] = st
	reg["mesh"][row] = base
	_touch(reg)


static func _resolve(w: Dictionary, anc: Dictionary, base: String) -> Variant:
	var at: Variant = w["at"]
	if at is Vector3:
		return at
	var nm := String(at)
	if nm == "neck_cut":
		var th: Array = anc.get("throat", [])
		var fh: Array = anc.get("forehead", [])
		if th.is_empty() or fh.is_empty():
			return null
		return Vector3(th[0], th[1], th[2]).lerp(Vector3(fh[0], fh[1], fh[2]), 0.35)
	if not anc.has(nm):
		return null
	var a: Array = anc[nm]
	var p := Vector3(a[0], a[1], a[2])
	var n := Vector3(a[3], a[4], a[5])
	if w.has("j"):
		var t := n.cross(Vector3.UP)
		if t.length() < 0.2:
			t = n.cross(Vector3.FORWARD)
		t = t.normalized()
		var b := n.cross(t).normalized()
		var j: Vector2 = w["j"]
		p += t * j.x + b * j.y
	return p


# =================================================================== spawning

## A lying or hanging carcass: Node3D "Pig_<row>" (meta pig_row, pig_set, pig_state, centre,
## size, nobatch) with its three levels of detail as children. xf: its floor point (lying) or
## the hook (hanging); the state's size scales it.
static func spawn(parent: Node3D, st: Dictionary, xf: Transform3D, set_name := "props", reuse_row := -1) -> Node3D:
	var base := mesh_base(st)
	var row := reuse_row
	if row < 0 or not _reg(set_name)["states"].has(row):
		row = _alloc(set_name)
		st["row"] = row
		_write(set_name, row, st, base)
	var node := Node3D.new()
	node.name = "Pig_%d" % row
	node.set_meta("nobatch", true)
	node.set_meta("pig_row", row)
	node.set_meta("pig_set", set_name)
	node.set_meta("pig_state", st)
	node.set_meta("pig_mesh", base)
	var hang := String(st["pose"]).begins_with("hang")
	var ranges: Array = LOD_HANG if hang else LOD_LYING
	var halves := [Transform3D()]
	if st["pose"] == "hang_split" and st.get("pair", true) and reuse_row < 0:
		# both sides of the split pig, a hand apart, each turned out a little
		halves = [Transform3D(Basis(Vector3.UP, 0.18), Vector3(0.07, 0, 0)), Transform3D(Basis(Vector3.UP, PI - 0.18), Vector3(-0.07, 0, 0))]
	for h in halves.size():
		for lod in 3:
			var m := mesh("%s_%d" % [base, lod])
			if m == null and lod == 2:
				m = mesh("%s_2" % st["pose"])        # (an open carcass far off: the closed pose)
			if m == null:
				continue
			var mi := MeshInstance3D.new()
			mi.name = "L%d%s" % [lod, "" if h == 0 else "b"]
			mi.mesh = m
			mi.material_override = material(set_name, lod)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 0.12
			mi.visibility_range_begin = ranges[lod][0]
			mi.visibility_range_end = ranges[lod][1]
			if lod > 0:
				mi.visibility_range_begin_margin = 1.0
			if lod < 2:
				mi.visibility_range_end_margin = 1.0
			mi.set_instance_shader_parameter("pig_row", row)
			mi.transform = halves[h]
			node.add_child(mi)
	node.transform = xf * Transform3D(Basis().scaled(Vector3.ONE * float(st["size"])), Vector3.ZERO)
	parent.add_child(node)
	var info := collider_for(node)
	node.set_meta("centre", info["centre"])
	node.set_meta("size", info["size"])
	_reg(set_name)["node"][row] = node
	return node


## The collider for a spawned carcass, in its parent's space: {"kind": "box"|"cyl",
## "size": Vector3 (box) / (radius, length, 0) (cyl), "centre": Vector3 (world), "xf": Transform3D}.
static func collider_for(node: Node3D) -> Dictionary:
	var base: String = node.get_meta("pig_mesh", "side_stiff")
	var m := mesh(base + "_1")
	var bb := m.get_aabb() if m != null else AABB(Vector3(-0.3, 0, -0.75), Vector3(0.6, 0.45, 1.5))
	var s := node.scale.x
	var xf := node.global_transform if node.is_inside_tree() else node.transform
	var c: Vector3 = xf * bb.get_center()
	if base.begins_with("hang"):
		var rad := clampf(maxf(bb.size.x, bb.size.z) * 0.5 * s * 0.85, 0.2, 0.36)
		return {"kind": "cyl", "size": Vector3(rad, bb.size.y * s, 0), "centre": c, "xf": Transform3D(Basis(), c)}
	var sz := Vector3(bb.size.x * 0.9, minf(bb.size.y * 0.85, 0.7), bb.size.z * 0.9) * s
	return {"kind": "box", "size": sz, "centre": c, "xf": Transform3D(xf.basis.orthonormalized(), c)}


## Legacy parts ({mesh, mat, xf}) for old callers: the LOD1 mesh with this carcass's row
## baked into UV2 (so merged meshes keep it), drawn with the LOD0 material.
static func baked_parts(st: Dictionary, lod := 1, set_name := "props") -> Array:
	var base := mesh_base(st)
	var row := _alloc(set_name)
	st["row"] = row
	_write(set_name, row, st, base)
	var src := mesh("%s_%d" % [base, lod])
	if src == null:
		return []
	var a := src.surface_get_arrays(0)
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	uv2.fill(Vector2(row, 0))
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var sc := float(st["size"])
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in n:
		vs[i] *= sc
	a[Mesh.ARRAY_VERTEX] = vs
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
	return [{"mesh": m, "mat": material(set_name, 0), "xf": Transform3D(), "pig_row": row, "pig_state": st}]


# =================================================================== the pile (the corpse pit)

## Rolls and registers the pit's carcasses and returns the MultiMesh data per pile pose:
## {pose: {"lod0": Mesh, "lod1": Mesh, "items": [[xf, row], ...]}}; the caller lays them out.
static func pile_state(seed: int, i: int) -> Dictionary:
	return roll(seed + i * 7919, profile("pit"))


static func pile_register(st: Dictionary, xf: Transform3D) -> int:
	var row := _alloc("pile")
	st["row"] = row
	var base := mesh_base(st)
	_write("pile", row, st, base)
	var reg := _reg("pile")
	reg["xf"][row] = xf
	var c := xf * Vector3(0, 0.25, 0)
	var k := Vector3i(floori(c.x), floori(c.y), floori(c.z))
	if not reg["hash"].has(k):
		reg["hash"][k] = []
	reg["hash"][k].append(row)
	return row


## Every lying / hanging carcass's state, by row (the co-op check hashes these).
static func props_states() -> Array:
	var reg := _reg("props")
	var out: Array = []
	var rows: Array = reg["states"].keys()
	rows.sort()
	for r in rows:
		out.append(reg["states"][r])
	return out


static func pile_states() -> Array:
	var reg := _reg("pile")
	var out: Array = []
	var rows: Array = reg["states"].keys()
	rows.sort()
	for r in rows:
		out.append(reg["states"][r])
	return out


# =================================================================== runtime: wounds and blood

static func _row_of(node_or_row: Variant) -> Array:
	if node_or_row is int:
		return ["props", node_or_row]
	if node_or_row is Array:
		return node_or_row
	if node_or_row is Node and is_instance_valid(node_or_row) and (node_or_row as Node).has_meta("pig_row"):
		return [(node_or_row as Node).get_meta("pig_set", "props"), (node_or_row as Node).get_meta("pig_row")]
	return []


## The object (pose mesh) transform of a carcass row: world -> object is its inverse.
static func _obj_xf(set_name: String, row: int) -> Variant:
	var reg := _reg(set_name)
	if set_name == "pile":
		return reg["xf"].get(row)
	var nd: Variant = reg["node"].get(row)
	if nd == null or not is_instance_valid(nd):
		return null
	return (nd as Node3D).global_transform


## Adds a wound at a world point (props: the node's space; pile: that instance's). Seeded
## spots are kept; runtime ones form a ring of HIT_CAP, replacing the oldest.
static func add_wound(node_or_row: Variant, at_world: Vector3, kind := BULLET, r := 0.012) -> bool:
	var sr := _row_of(node_or_row)
	if sr.is_empty() or not _R.has(sr[0]):
		return false
	var xf: Variant = _obj_xf(sr[0], sr[1])
	if xf == null:
		return false
	return add_wound_obj(sr[0], sr[1], (xf as Transform3D).affine_inverse() * at_world, kind, r)


static func add_wound_obj(set_name: String, row: int, p: Vector3, kind: int, r: float) -> bool:
	var reg := _reg(set_name)
	if not reg["states"].has(row):
		return false
	var s0: int = reg["seeded"].get(row, 0)
	var hits: int = reg["hits"].get(row, 0)
	var cap: int = HIT_CAP[set_name]
	var slot := s0 + hits % cap
	var img: Image = reg["img"]
	img.set_pixel(4 + slot, row, Color(p.x, p.y, p.z, float(kind) + clampf(r, 0.001, 0.999)))
	hits += 1
	reg["hits"][row] = hits
	var t2 := img.get_pixel(2, row)
	t2.a = float(s0 + mini(hits, cap))
	img.set_pixel(2, row, t2)
	(reg["states"][row] as Dictionary)["runtime_hits"] = hits
	_touch(reg)
	return true


static func get_state(node_or_row: Variant) -> Dictionary:
	var sr := _row_of(node_or_row)
	if sr.is_empty() or not _R.has(sr[0]):
		return {}
	var reg: Dictionary = _R[sr[0]]
	var st: Dictionary = reg["states"].get(sr[1], {})
	return st


static func set_blood(node_or_row: Variant, x: float) -> void:
	var sr := _row_of(node_or_row)
	if sr.is_empty() or not _R.has(sr[0]):
		return
	var reg: Dictionary = _R[sr[0]]
	var st: Dictionary = reg["states"].get(sr[1], {})
	if st.is_empty():
		return
	var old := float(st["blood"])
	st["blood"] = clampf(x, 0.0, 1.0)
	if st["blood"] > old:
		st["blood_age"] = minf(float(st["blood_age"]), 0.15)
	var img: Image = reg["img"]
	var t0 := img.get_pixel(0, sr[1])
	img.set_pixel(0, sr[1], Color(t0.r, st["blood"], st["blood_age"], t0.a))
	_touch(reg)


static func add_blood(node_or_row: Variant, dx: float) -> void:
	var st := get_state(node_or_row)
	if not st.is_empty():
		set_blood(node_or_row, float(st["blood"]) + dx)


static func _tm(name: String) -> TriangleMesh:
	if not _tms.has(name):
		var m := mesh(name)
		_tms[name] = m.generate_triangle_mesh() if m != null else null
		# each face's part and cap (low / high nibble), in the triangle mesh's face order
		var fp := PackedByteArray()
		if m != null:
			var a := m.surface_get_arrays(0)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var cu: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
			fp.resize(idx.size() / 3)
			for f in fp.size():
				var v := idx[f * 3]
				fp[f] = (int(round(cu[v * 4] / 16.0)) & 15) | ((int(round(cu[v * 4 + 1] / 16.0)) & 15) << 4)
		_tms[name + "#parts"] = fp
	return _tms[name]


## Ray (object space) against a carcass's mesh; skips hidden parts. -> {position, normal} or {}.
static func _ray(name: String, st: Dictionary, o: Vector3, d: Vector3) -> Dictionary:
	var tm := _tm(name)
	if tm == null:
		return {}
	var parts: PackedByteArray = _tms.get(name + "#parts", PackedByteArray())
	var mask := hidden_mask(st) if not st.is_empty() else 0
	var oo := o
	for k in 4:
		var hit: Dictionary = tm.intersect_ray(oo, d)
		if hit.is_empty():
			return {}
		var fi := int(hit.get("face_index", -1))
		var part := int(parts[fi]) if fi >= 0 and fi < parts.size() else 0
		var cap := part >> 4
		part &= 15
		var hidden := ((mask >> part) & 1) == 1 or (cap > 0 and ((mask >> cap) & 1) == 0)
		if not hidden:
			return hit
		oo = (hit["position"] as Vector3) + d * 0.005
	return {}


## A hitscan hit on a carcass collider: a bullet wound and fresh blood at the hit point
## (heavy calibres also tear an exit wound). False if it was not a carcass (or missed the
## body), so the caller does its usual impact. Local to this peer.
static func on_shot(collider: Object, pos: Vector3, normal: Vector3, dir: Vector3, force: float) -> bool:
	if collider == null or not is_instance_valid(collider) or _R.is_empty():
		return false
	var cands: Array = []      # [set, row, world xf, mesh name]
	if collider.has_meta("pig") or collider.has_meta("pigs"):
		# one carcass ("pig") or a heap of them ("pigs": the nearest few to the hit)
		var nds: Array = collider.get_meta("pigs", []) if collider.has_meta("pigs") else [collider.get_meta("pig")]
		for nd in nds:
			if nd is Node3D and is_instance_valid(nd) and (nd as Node3D).has_meta("pig_row"):
				var n3: Node3D = nd
				if nds.size() > 1 and (n3.get_meta("centre", n3.global_position) as Vector3).distance_to(pos) > 1.6:
					continue
				cands.append([n3.get_meta("pig_set", "props"), int(n3.get_meta("pig_row")), n3.global_transform, "%s_%d" % [n3.get_meta("pig_mesh"), 0]])
	elif collider.has_meta("pig_pile") and _R.has("pile"):
		var reg: Dictionary = _R["pile"]
		var k0 := Vector3i(floori(pos.x), floori(pos.y), floori(pos.z))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					for row in reg["hash"].get(k0 + Vector3i(dx, dy, dz), []):
						var xf: Transform3D = reg["xf"][row]
						if (xf * Vector3(0, 0.25, 0)).distance_to(pos) < 1.3:
							cands.append(["pile", row, xf, reg["mesh"][row] + "_0"])
	if cands.is_empty():
		return false
	var best: Array = []
	var bestd := INF
	for c in cands:
		var inv: Transform3D = (c[2] as Transform3D).affine_inverse()
		var o: Vector3 = inv * (pos - dir * 0.6)
		var d: Vector3 = (inv.basis * dir).normalized()
		var hit := _ray(c[3], get_state([c[0], c[1]]), o, d)
		if hit.is_empty():
			continue
		var t := o.distance_to(hit["position"])
		if t < bestd:
			bestd = t
			best = [c, hit, inv, d]
	if best.is_empty():
		return false
	var c: Array = best[0]
	var p: Vector3 = best[1]["position"]
	# a local hole with its own fresh blood (a halo of a few cm and a drip below it, drawn by
	# the shader); the carcass-wide soak and its age are left alone, so hits stay separate holes
	add_wound_obj(c[0], c[1], p, BULLET_RT, 0.016 if force < 15.0 else 0.02)
	if force >= 15.0:
		# out through the far side: the first surface hit coming back the other way
		var d: Vector3 = best[3]
		var back := _ray(c[3], {}, p + d * 1.6, -d)
		if not back.is_empty() and (back["position"] as Vector3).distance_to(p) > 0.05:
			add_wound_obj(c[0], c[1], back["position"], BULLET_RT, 0.026)
	shots_landed += 1
	return true


## The Helios beam on a carcass: a burn mark (at most every 0.3 s per carcass). Never errors.
static func on_beam(collider: Object, pos: Vector3, normal: Vector3) -> bool:
	if collider == null or not is_instance_valid(collider) or _R.is_empty():
		return false
	var sr: Array = []
	if collider.has_meta("pig"):
		sr = _row_of(collider.get_meta("pig"))
	elif collider.has_meta("pigs"):
		# a heap: the carcass whose centre is nearest the beam's spot
		var bd := 1.6
		for nd in collider.get_meta("pigs", []):
			if nd is Node3D and is_instance_valid(nd):
				var d := ((nd as Node3D).get_meta("centre", (nd as Node3D).global_position) as Vector3).distance_to(pos)
				if d < bd:
					bd = d
					sr = _row_of(nd)
	if sr.is_empty():
		return false
	var reg: Dictionary = _R.get(sr[0], {})
	if reg.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now - int(reg["burn"].get(sr[1], -100000)) < 300:
		return true
	reg["burn"][sr[1]] = now
	return add_wound(sr, pos, BURN, 0.03)
