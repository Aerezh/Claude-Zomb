extends Node3D
## The Lich's body (MODEL): an original design, a pauper's burial turned against the living.
## A cracked, long-faced skull in a deep hood of coarse burial linen; a ribcage with green
## grave-fire burning inside it like a lantern, seen through a robe torn open from the
## breastbone to the waist; a ragged shoulder mantle; wide bell sleeves ending at mid-forearm,
## the forearms and long-fingered hands bare; hemp cord knotted round the waist and the
## wrists; below the waist tattered strips of linen over nothing but fire, tapering into
## wisps that stream behind it. Fire burns in its eye sockets; green fire surrounds it.
##
## Meshes: tools/blender/lich.py -> assets/lich/lich.glb (one rigid part per joint) and its
## textures. Here: the assembly on pivot nodes, the materials (shaders/lich_*.gdshader), the
## aura (CPUParticles3D flipbook flames, glow sprites, a tail, eye and hand fires), the light,
## and every animation, procedural: hover, flight lean, the hands always weaving magic, the
## dodge lurch, the 2 s "raise the roof" summon (both arms pumping up together, palms up, on
## LC.PUMP_START / PUMP_UP / PUMP_PEAKS), the laugh, the pointing sweep, the hurt flinch
## (additive springs), the entrance and the death (bones fall as debris, the empty robe
## collapses into a heap). The brain (scripts/lich.gd) drives it through the API below, on
## the host and on puppets alike; the model never decides anything itself.
##
## API (spec section 6):
##   build(); animate(delta, st); flinch(world_dir, strength, part); flash(); hit_part(pos);
##   cast_stream(to, dur); burst(kind); die(dir) -> 3.0; set_far(far); skull_world();
##   hand_world(left)
## st keys (all optional): state, t, dur, vel, acc, look, point, point_t, dodge_dir,
##   laugh_var, stoop, aura, far.
## Node tree: LichModel > Body > Spine > (RobeSkirt, Chest > (Ribcage, Mantle, CoreFire,
##   Neck > Skull > (Jaw, EyeL, EyeR, Hood), ShoulderL/R > UpperArmL/R > ForearmL/R >
##   HandL/R > F0a..F4c)), Aura > (AuraBody, AuraGlow, AuraTail, EyeFireL/R, HandFireL/R),
##   AuraLight. Origin at the hem tips, facing -Z, 2.0 m to the hood top.
## Debug: GP_LICHMODEL=1 prints the build time and triangle count.

const LC = preload("res://scripts/lich_const.gd")
const GLB := "res://assets/lich/lich.glb"
const DIR := "res://assets/lich/"
const ROBE_SH := preload("res://shaders/lich_robe.gdshader")
const BONE_SH := preload("res://shaders/lich_bone.gdshader")
const FIRE_SH := preload("res://shaders/lich_fire.gdshader")
const VIS_LAYER := 1024        # its own layer: no decals land on it (like the zombies' 4), and its aura light skips it
const SELF_LAYER := 1024

# the skeleton (game axes, metres; mirrors tools/blender/lich_parts.py)
const UPPER := 0.34
const FORE := 0.31
const BODY_Y := 1.0
const SELF_E := 1.3      # --- lich (FIXER): the ribcage lantern on its own bones and robe (was 0.55)
const HAND_E := 1.6      # --- lich (FIXER): its hand fires on its own front
var hand_light: OmniLight3D = null
const SPINE_AT := Vector3(0.0, -0.05, 0.0)       # in Body
const CHEST_AT := Vector3(0.0, 0.35, 0.0)        # in Spine
const NECK_AT := Vector3(0.0, 0.20, 0.015)       # in Chest
const SKULL_AT := Vector3(0.0, 0.12, 0.0)        # in Neck (the atlas joint)
const SKULL_C := Vector3(0.0, 0.10, -0.015)      # skull centre in Skull space (world 1.72)
const JAW_AT := Vector3(0.0, 0.055, -0.017)
const EYE_AT := Vector3(0.032, 0.076, -0.098)
const SHOULDER := Vector3(0.25, 0.22, 0.02)      # in Chest (right; the left mirrors x)
const FINGERS := [
	{"base": Vector3(0.019, -0.026, -0.006), "dir": Vector3(0.38, -0.84, -0.4), "len": [0.050, 0.040, 0.032]},
	{"base": Vector3(0.024, -0.100, -0.004), "dir": Vector3(0.08, -1.0, 0.0), "len": [0.060, 0.036, 0.028]},
	{"base": Vector3(0.008, -0.106, -0.006), "dir": Vector3(0.0, -1.0, 0.0), "len": [0.066, 0.042, 0.030]},
	{"base": Vector3(-0.008, -0.101, -0.004), "dir": Vector3(-0.06, -1.0, 0.0), "len": [0.062, 0.040, 0.029]},
	{"base": Vector3(-0.022, -0.093, -0.002), "dir": Vector3(-0.14, -1.0, 0.0), "len": [0.048, 0.030, 0.025]},
]

static var _meshes := {}         # part name -> {"bone"/"robe"/"cord": ArrayMesh}
static var _mats := {}
static var _loaded := false
static var _ok := false
static var _laugh_syll: Array = []

# ---- the API's handles
var skull: Node3D
var jaw: Node3D
var eye_l: Node3D
var eye_r: Node3D
var hand_l: Node3D
var hand_r: Node3D
var chest: Node3D
var aura: Node3D
var light: OmniLight3D
var self_light: OmniLight3D

var body: Node3D
var spine: Node3D
var neck: Node3D
var hood: Node3D
var shoulder := {}
var upper := {}
var fore := {}
var handn := {}
var fing := {}                   # side -> [[a, b, c] x 5]
var fing_rest := {}              # side -> [Basis x 5] rest basis of each finger's first bone
var all_mis: Array = []
var bone_mis: Array = []
var cloth_mis: Array = []
var robe_mis: Array = []         # cloth with the robe shader (drag, flutter, reveal ...)
var mantle_mi: MeshInstance3D
var skirt_mi: MeshInstance3D
var sleeve_mis := {}             # side -> [upper sleeve, bell]
var core_fire: MeshInstance3D
var skirt_fire: MeshInstance3D
var eye_core := {}
var p_body: CPUParticles3D
var p_glow: CPUParticles3D
var p_tail: CPUParticles3D
var p_core: CPUParticles3D
var p_eye := {}
var p_hand := {}
var p_spark := {}
var built := false

# ---- animation state
var _t := 0.0                    # model clock
var _state := "roam"
var _st_t := 0.0
var _prev_state := ""
var _from: Dictionary = {}       # the pose we blend away from after a state change
var _blend := 1.0
var _blend_len := 0.18
var _last: Dictionary = {}       # the pose applied last frame
var _vel := Vector3.ZERO
var _acc_s := Vector3.ZERO
var _lean := Vector3.ZERO        # smoothed (pitch, 0, roll)
var _drag := Vector3.ZERO
var _aura := 1.0
var _far := false
var _hf := 1.0
var _look := Vector3.INF
var _point := Vector3.INF
var _point_t := 0.0
var _point_seen := Vector3.INF
var _dodge_dir := Vector3.RIGHT
var _laugh_var := 0
var _stoop := 0.0
var _flash_t := 0.0
var _flash_on := false
var _hood_lag := Vector3.ZERO
var _hood_vel := Vector3.ZERO
var _burst_t := {}
var _seed := 0.0
var _flick := Vector3.ZERO       # light flicker phases
# additive springs (flinch): name -> [value, velocity] (Vector3)
var _spr := {"chest": [Vector3.ZERO, Vector3.ZERO], "skull": [Vector3.ZERO, Vector3.ZERO],
	"body": [Vector3.ZERO, Vector3.ZERO], "hr": [Vector3.ZERO, Vector3.ZERO], "hl": [Vector3.ZERO, Vector3.ZERO]}
# the death
var _dying := false
var _die_t := 0.0
var _die_dir := Vector3.FORWARD
var _bones_dropped := false
var _heap_y := 0.0
var _bones_heard := false
var _death_pose: Dictionary = {}
var _streams: Array = []         # [emitter, target, time left, hand side]


# ================================================================== building
## Loads and caches the meshes and materials (call once when a game starts, so the first
## Lich's build() costs a few milliseconds instead of ~100).
static func prewarm() -> void:
	_load()


# --- lich (PERF): the same work in small pieces, one a frame (waves.gd, in the break before the
# first Lich wave): it was ~0.6-1.7 s in one frame. The files themselves come in on a loader
# thread first (prewarm_paths()); _load() finishes whatever is left at once.
static var _pw_node: Node = null      # the GLB's instance, taken apart a few parts a call
static var _pw_mis: Array = []
static var _pw_i := 0
const PW_PARTS := 8                   # parts extracted a call (~45 parts, ~25 ms in all)


## The files prewarm needs (waves.gd loads them on a thread before the first prewarm_step). (The GLB
## takes seconds there on a software renderer, but loaded here it left a ~1 s frame behind it.)
static func prewarm_paths() -> Array:
	return [GLB, DIR + "lich_bone.png", DIR + "lich_robe.png", DIR + "lich_robe_n.png", DIR + "lich_cord.png",
		DIR + "lich_noise.png", DIR + "lich_fire.png"]


## One piece of prewarm(): the GLB's instance, PW_PARTS of its parts, a third of the materials, the rest.
## True when everything is loaded.
static func prewarm_step() -> bool:
	if _loaded:
		return true
	if _pw_node == null:
		var ps: PackedScene = load(GLB) if ResourceLoader.exists(GLB) else null
		if ps == null:
			_load()      # (missing or broken: its warning, as before)
			return true
		_pw_node = ps.instantiate()
		_pw_mis = _pw_node.find_children("*", "MeshInstance3D", true, false)
		_pw_i = 0
		return false
	if _pw_i < _pw_mis.size():
		var stop := mini(_pw_i + PW_PARTS, _pw_mis.size())
		while _pw_i < stop:
			_extract(_pw_mis[_pw_i])
			_pw_i += 1
		return false
	if _mats_n < 3:
		_make_mats_part()
		return false
	_load()
	return true


static func _extract(mi: MeshInstance3D) -> void:
	var src: Mesh = mi.mesh
	var parts := {}
	for i in src.get_surface_count():
		var m: Material = src.surface_get_material(i)
		var kind := "bone"
		if m != null:
			var rn := m.resource_name.to_lower()
			kind = "robe" if rn.begins_with("robe") else ("cord" if rn.begins_with("cord") else "bone")
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
		if parts.has(kind):
			# (two surfaces of one kind: merge by appending another surface)
			(parts[kind] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
		else:
			parts[kind] = am
	_meshes[String(mi.name)] = parts
# --- /lich


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not ResourceLoader.exists(GLB):
		push_warning("lich_model: %s missing (run tools/blender/lich.py)" % GLB)
		return
	# --- lich (PERF): carries on from where prewarm_step() got to
	if _pw_node == null:
		var ps: PackedScene = load(GLB)
		if ps == null:
			return
		_pw_node = ps.instantiate()
		_pw_mis = _pw_node.find_children("*", "MeshInstance3D", true, false)
		_pw_i = 0
	while _pw_i < _pw_mis.size():
		_extract(_pw_mis[_pw_i])
		_pw_i += 1
	_pw_node.free()
	_pw_node = null
	_pw_mis = []
	_make_mats()      # (the parts prewarm_step() hasn't made)
	# --- /lich
	# the laugh's syllables (SOUND owns lich_sfx.gd: loaded defensively)
	if ResourceLoader.exists("res://scripts/lich_sfx.gd"):
		var S = load("res://scripts/lich_sfx.gd")
		if S != null and (S as Script).get_script_constant_map().has("LAUGH_SYLL"):
			_laugh_syll = (S as Script).get_script_constant_map()["LAUGH_SYLL"]
	_ok = _meshes.has("Skull")


static func _tex(f: String) -> Texture2D:
	var p := DIR + f
	return load(p) if ResourceLoader.exists(p) else null


static func _make_mats() -> void:
	while _mats_n < 3:
		_make_mats_part()


# --- lich (PERF): in three parts, one a prewarm_step() (a shader each: ~15-55 ms apiece cold)
static var _mats_n := 0


static func _make_mats_part() -> void:
	_mats_n += 1
	if _mats_n == 2:
		_make_mats_robe()
		return
	if _mats_n == 3:
		_make_mats_fire()
		return
	# --- /lich
	var bone := ShaderMaterial.new()
	bone.shader = BONE_SH
	bone.set_shader_parameter("albedo_tex", _tex("lich_bone.png"))
	bone.set_shader_parameter("fire_col", LC.GREEN)
	_mats["bone"] = bone


static func _make_mats_robe() -> void:      # --- lich (PERF): (part 2 of _make_mats)
	for kind in ["robe", "mantle", "skirt", "cord"]:
		var m := ShaderMaterial.new()
		m.shader = ROBE_SH
		m.set_shader_parameter("fire_col", LC.GREEN)
		if kind == "cord":
			m.set_shader_parameter("albedo_tex", _tex("lich_cord.png"))
			m.set_shader_parameter("use_normal", false)
			m.set_shader_parameter("tint", Color(0.95, 0.9, 0.85))
			m.set_shader_parameter("back_dark", 1.0)
		else:
			m.set_shader_parameter("albedo_tex", _tex("lich_robe.png"))
			m.set_shader_parameter("normal_tex", _tex("lich_robe_n.png"))
			m.set_shader_parameter("tint", Color(0.92, 0.9, 0.86))
		m.set_shader_parameter("mode", 1 if kind == "mantle" else (2 if kind == "skirt" else 0))
		_mats[kind] = m


static func _make_mats_fire() -> void:      # --- lich (PERF): (part 3 of _make_mats)
	var noise := _tex("lich_noise.png")
	for kind in ["fire_core", "fire_skirt", "fire_pillar"]:
		var f := ShaderMaterial.new()
		f.shader = FIRE_SH
		f.set_shader_parameter("noise_tex", noise)
		f.set_shader_parameter("col_dark", LC.GREEN_DARK)
		f.set_shader_parameter("col_mid", LC.GREEN)
		f.set_shader_parameter("col_core", LC.GREEN_CORE)
		_mats[kind] = f
	(_mats["fire_core"] as ShaderMaterial).set_shader_parameter("energy", 2.6)
	(_mats["fire_core"] as ShaderMaterial).set_shader_parameter("scale_u", 1.0)
	(_mats["fire_skirt"] as ShaderMaterial).set_shader_parameter("energy", 1.0)
	(_mats["fire_skirt"] as ShaderMaterial).set_shader_parameter("scale_u", 3.0)
	(_mats["fire_pillar"] as ShaderMaterial).set_shader_parameter("energy", 0.75)
	(_mats["fire_pillar"] as ShaderMaterial).set_shader_parameter("scale_u", 3.0)
	(_mats["fire_pillar"] as ShaderMaterial).set_shader_parameter("speed", 3.0)
	# flipbook flames for the particles
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.particles_anim_h_frames = 4
	fm.particles_anim_v_frames = 4
	fm.particles_anim_loop = true
	fm.vertex_color_use_as_albedo = true
	fm.albedo_texture = _tex("lich_fire.png")
	fm.disable_fog = true
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats["flame"] = fm
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gm.vertex_color_use_as_albedo = true
	gm.albedo_texture = _soft_tex()
	gm.disable_fog = true
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats["glow"] = gm
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(0.7, 2.0, 0.42)      # --- lich (FIXER): was GREEN_CORE x 4 (pale): clipped to white
	em.disable_fog = true
	_mats["eye"] = em


func build() -> void:
	if built:
		return
	built = true
	var t0 := Time.get_ticks_usec()
	_load()
	name = "LichModel"
	_seed = randf() * 100.0
	_flick = Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0)
	body = _node(self, "Body", Vector3(0, BODY_Y, 0))
	spine = _node(body, "Spine", SPINE_AT)
	chest = _node(spine, "Chest", CHEST_AT)
	neck = _node(chest, "Neck", NECK_AT)
	skull = _node(neck, "Skull", SKULL_AT)
	jaw = _node(skull, "Jaw", JAW_AT)
	hood = _node(skull, "Hood", Vector3.ZERO)
	eye_r = _node(skull, "EyeR", EYE_AT)
	eye_l = _node(skull, "EyeL", Vector3(-EYE_AT.x, EYE_AT.y, EYE_AT.z))
	_mesh(spine, "RobeSkirt", "skirt")
	_mesh(spine, "SpineBones")
	_mesh(spine, "CordWaist")
	_mesh(chest, "Ribcage")
	_mesh(chest, "Mantle", "mantle")
	_mesh(neck, "NeckBones")
	_mesh(skull, "Skull")
	_mesh(jaw, "Jaw")
	_mesh(hood, "Hood")
	for side in ["R", "L"]:
		var sx := 1.0 if side == "R" else -1.0
		shoulder[side] = _node(chest, "Shoulder" + side, Vector3(SHOULDER.x * sx, SHOULDER.y, SHOULDER.z))
		upper[side] = _node(shoulder[side], "UpperArm" + side, Vector3.ZERO)
		fore[side] = _node(upper[side], "Forearm" + side, Vector3(0, -UPPER, 0))
		handn[side] = _node(fore[side], "Hand" + side, Vector3(0, -FORE, 0))
		var sl: Array = []
		sl.append(_mesh(upper[side], "UpperArm" + side))
		sl.append(_mesh(fore[side], "Forearm" + side))
		sleeve_mis[side] = sl
		_mesh(handn[side], "Hand" + side)
		var chains: Array = []
		var rests: Array = []
		for fi in 5:
			var f: Dictionary = FINGERS[fi]
			var b: Vector3 = f["base"]
			var a := _node(handn[side], "F%da" % fi, Vector3(b.x * sx, b.y, b.z))
			var d: Vector3 = f["dir"]
			d = Vector3(d.x * sx, d.y, d.z).normalized()
			var rb := _finger_rest(d, sx, fi == 0)
			a.basis = rb
			rests.append(rb)
			var nb := _node(a, "F%db" % fi, Vector3(0, -f["len"][0], 0))
			var nc := _node(nb, "F%dc" % fi, Vector3(0, -f["len"][1], 0))
			_mesh_named(a, "Phal%da" % fi)
			_mesh_named(nb, "Phal%db" % fi)
			_mesh_named(nc, "Phal%dc" % fi)
			chains.append([a, nb, nc])
		fing[side] = chains
		fing_rest[side] = rests
	hand_r = handn["R"]
	hand_l = handn["L"]
	# fire inside the ribcage, and under the skirt where legs would be
	core_fire = MeshInstance3D.new()
	core_fire.name = "CoreFire"
	core_fire.mesh = _cone(0.075, 0.03, 0.34, 10, 4)
	core_fire.material_override = _mats.get("fire_core")
	core_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chest.add_child(core_fire)
	core_fire.position = Vector3(0, -0.2, -0.01)
	skirt_fire = MeshInstance3D.new()
	skirt_fire.name = "SkirtFire"
	skirt_fire.mesh = _cone(0.035, 0.17, 1.12, 12, 6)
	skirt_fire.material_override = _mats.get("fire_skirt")
	skirt_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spine.add_child(skirt_fire)
	skirt_fire.position = Vector3(0, -1.12, 0.01)
	for side in ["R", "L"]:
		var e: Node3D = eye_r if side == "R" else eye_l
		var c := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.019      # --- lich (FIXER): was 0.014
		sm.height = 0.034
		sm.radial_segments = 8
		sm.rings = 4
		c.mesh = sm
		c.material_override = _mats.get("eye")
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.add_child(c)
		eye_core[side] = c
	_build_aura()
	light = OmniLight3D.new()
	light.name = "AuraLight"
	light.light_color = LC.GREEN
	light.light_energy = 2.2
	light.omni_range = 9.0 if str(Game.get("map_id")) in ["mine", "slaughterhouse"] else 8.0   # --- slaughter: as dark as the mine
	light.omni_attenuation = 1.2
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.8
	light.light_cull_mask = 0xFFFFF & ~SELF_LAYER     # (its own robe right beside the light would blaze)
	add_child(light)
	light.position = Vector3(0, 1.25, -0.12)
	# the lantern in its ribcage lights its own bones and the inside of its robe, softly
	self_light = OmniLight3D.new()
	self_light.name = "CoreLight"
	self_light.light_color = LC.GREEN
	self_light.light_energy = SELF_E
	self_light.omni_range = 2.4      # --- lich (FIXER): was 0.55 / 1.4: its body read only up close
	self_light.omni_attenuation = 0.25
	self_light.light_cull_mask = SELF_LAYER
	self_light.shadow_enabled = false
	chest.add_child(self_light)
	self_light.position = Vector3(0, -0.12, -0.02)
	# --- lich (FIXER): the fire in its hands lights its own front (the robe's face, the skull, the
	# fingers) from in front: the lantern inside lit only the robe's inner face, and from the
	# players' side it was a black column in green flames. Its own layer only, like CoreLight.
	hand_light = OmniLight3D.new()
	hand_light.name = "HandLight"
	hand_light.light_color = Color(0.7, 1.0, 0.62)
	hand_light.light_energy = HAND_E
	hand_light.omni_range = 1.5
	hand_light.omni_attenuation = 0.8
	hand_light.light_cull_mask = SELF_LAYER
	hand_light.shadow_enabled = false
	add_child(hand_light)
	hand_light.position = Vector3(0, 1.3, -0.6)
	# --- /lich
	_apply(_pose_roam(), 0.0)
	if OS.has_environment("GP_LICHMODEL"):
		var tris := 0
		for mi in all_mis:
			var m: Mesh = (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var arr: Array = m.surface_get_arrays(s)
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		print("LICHMODEL build %.2f ms, %d meshes, %d triangles, ok=%s" % [(Time.get_ticks_usec() - t0) / 1000.0, all_mis.size(), tris, str(_ok)])


func _node(parent: Node3D, n: String, pos: Vector3) -> Node3D:
	var x := Node3D.new()
	x.name = n
	parent.add_child(x)
	x.position = pos
	return x


## The finger's first bone at rest: -Y along d; its curl axis (local X) across the palm.
func _finger_rest(d: Vector3, sx: float, thumb: bool) -> Basis:
	var y := -d
	var ref := Vector3(1, 0, 0) if not thumb else Vector3(0.35 * sx, 0.2, -0.9).normalized()
	var x := (ref - y * ref.dot(y)).normalized()
	if thumb:
		x = y.cross(Vector3(0, 0, -1)).normalized() * sx
		x = (x - y * x.dot(y)).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Every surface kind of a part as its own MeshInstance3D (bone, cloth, cord).
func _mesh(parent: Node3D, part: String, robe_kind: String = "robe") -> MeshInstance3D:
	var parts: Dictionary = _meshes.get(part, {})
	var first: MeshInstance3D = null
	for kind in ["bone", "robe", "cord"]:
		if not parts.has(kind):
			continue
		var mi := MeshInstance3D.new()
		mi.name = part if kind == "bone" or (kind == "robe" and not parts.has("bone")) else part + "_" + kind
		mi.mesh = parts[kind]
		mi.layers = VIS_LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind != "cord" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mk: String = kind if kind != "robe" else robe_kind
		mi.material_override = _mats.get(mk)
		parent.add_child(mi)
		all_mis.append(mi)
		if kind == "bone":
			bone_mis.append(mi)
		else:
			cloth_mis.append(mi)
			robe_mis.append(mi)
			if part == "Mantle":
				mantle_mi = mi
			elif part == "RobeSkirt":
				skirt_mi = mi
				mi.set_instance_shader_parameter("inner_glow", 0.45)
			if part.begins_with("UpperArm") or part.begins_with("Forearm"):
				mi.set_instance_shader_parameter("sag", 0.06 if kind == "robe" else 0.02)
		if first == null:
			first = mi
	if first == null:
		# (no glb yet: a stand-in so the brain can still be tested)
		var mi := MeshInstance3D.new()
		mi.name = part
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 0.05)
		mi.mesh = bm
		parent.add_child(mi)
		first = mi
	return first


func _mesh_named(parent: Node3D, part: String) -> void:
	var parts: Dictionary = _meshes.get(part, {})
	if not parts.has("bone"):
		return
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = parts["bone"]
	mi.layers = VIS_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mats.get("bone")
	parent.add_child(mi)
	all_mis.append(mi)
	bone_mis.append(mi)


## An open cone along +y (UV v 0 at the base .. 1 at the top), for the fire meshes.
static func _cone(r0: float, r1: float, h: float, seg: int, rows: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		for s in seg:
			var q := []
			for k in [[r, s], [r, s + 1], [r + 1, s + 1], [r + 1, s]]:
				var v: float = float(k[0]) / rows
				var a: float = TAU * float(k[1]) / seg
				var rad: float = lerpf(r0, r1, v)
				q.append([Vector3(cos(a) * rad, v * h, sin(a) * rad), Vector2(float(k[1]) / seg, v), Vector3(cos(a), 0, sin(a))])
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[idx][2])
				st.set_uv(q[idx][1])
				st.add_vertex(q[idx][0])
	return st.commit()


func _flame_ramp(core: float, mid: float, alpha_in: float = 0.08, peak: float = 1.0) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(LC.GREEN_CORE.r * core, LC.GREEN_CORE.g * core, LC.GREEN_CORE.b * core, 0.0))
	g.add_point(alpha_in, Color(LC.GREEN_CORE.r * core, LC.GREEN_CORE.g * core, LC.GREEN_CORE.b * core, peak))
	g.add_point(0.45, Color(LC.GREEN.r * mid, LC.GREEN.g * mid, LC.GREEN.b * mid, 0.85 * peak))
	g.set_color(g.get_point_count() - 1, Color(LC.GREEN_DARK.r, LC.GREEN_DARK.g, LC.GREEN_DARK.b, 0.0))
	return g


func _shrink_curve(a: float, b: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, b))
	return c


func _flames(parent: Node3D, n: String, amount: int, life: float, size: float, local: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = n
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 1.35)
	q.material = _mats.get("flame")
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	p.local_coords = local
	p.randomness = 0.4
	p.lifetime_randomness = 0.3
	p.anim_speed_min = 0.8
	p.anim_speed_max = 1.4
	p.anim_offset_max = 1.0
	p.angle_min = -14.0
	p.angle_max = 14.0
	p.color_ramp = _flame_ramp(1.1, 0.95, 0.08, 0.6)
	p.scale_amount_curve = _shrink_curve(0.55, 0.2)
	p.direction = Vector3.UP
	p.spread = 18.0
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 0.5
	p.damping_max = 1.5
	p.layers = VIS_LAYER
	parent.add_child(p)
	return p


func _build_aura() -> void:
	aura = _node(self, "Aura", Vector3.ZERO)
	# the body's flames: from a capsule round it (r 0.45, h 1.8), rising, left behind as it moves
	p_body = _flames(body, "AuraBody", 48, 0.7, 0.5, false)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 160:
		var y := rng.randf_range(-0.85, 0.8)
		var a := rng.randf() * TAU
		var r := 0.45
		# narrower at the head and the hem
		if y > 0.45:
			r = lerpf(0.38, 0.2, (y - 0.45) / 0.35)
		elif y < -0.4:
			r = lerpf(0.42, 0.22, (-0.4 - y) / 0.45)
		r *= rng.randf_range(0.55, 0.85)
		# --- lich (FIXER): most flames on its back and flanks (its front is -Z): the torso, skull and
		# hands show through instead of a cloud of green
		if sin(a) < -0.35 and rng.randf() < 0.75:
			a = -a
		# --- /lich
		pts.append(Vector3(cos(a) * r, y, sin(a) * r * 0.8))
		nrm.append(Vector3(cos(a), 0.3, sin(a)).normalized())
	p_body.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p_body.emission_points = pts
	p_body.initial_velocity_min = 0.7
	p_body.initial_velocity_max = 1.2
	p_body.gravity = Vector3(0, 0.4, 0)
	p_body.color_ramp = _flame_ramp(0.9, 0.85, 0.12, 0.34)      # --- lich (FIXER): was 0.42
	p_body.scale_amount_curve = _shrink_curve(0.7, 0.25)
	# big soft glow round the torso
	p_glow = CPUParticles3D.new()
	p_glow.name = "AuraGlow"
	var gq := QuadMesh.new()
	gq.size = Vector2(1.0, 1.0)
	gq.material = _mats.get("glow")
	p_glow.mesh = gq
	p_glow.amount = 6
	p_glow.lifetime = 1.6
	p_glow.local_coords = true
	p_glow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p_glow.emission_sphere_radius = 0.3
	p_glow.direction = Vector3.UP
	p_glow.spread = 180.0
	p_glow.initial_velocity_min = 0.02
	p_glow.initial_velocity_max = 0.1
	p_glow.gravity = Vector3.ZERO
	p_glow.scale_amount_min = 0.8
	p_glow.scale_amount_max = 1.3
	var gg := Gradient.new()
	gg.set_color(0, Color(LC.GREEN.r, LC.GREEN.g, LC.GREEN.b, 0.0))
	gg.add_point(0.4, Color(LC.GREEN.r * 0.5, LC.GREEN.g * 0.5, LC.GREEN.b * 0.5, 0.32))
	gg.set_color(gg.get_point_count() - 1, Color(LC.GREEN.r, LC.GREEN.g, LC.GREEN.b, 0.0))
	p_glow.color_ramp = gg
	p_glow.layers = VIS_LAYER
	chest.add_child(p_glow)
	p_glow.position = Vector3(0, -0.15, 0)
	# the tail: the fire under the skirt tapering into wisps that stream behind it
	p_tail = _flames(spine, "AuraTail", 24, 0.75, 0.3, false)
	p_tail.position = Vector3(0, -0.85, 0)
	p_tail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p_tail.emission_sphere_radius = 0.16
	p_tail.direction = Vector3.DOWN
	p_tail.spread = 25.0
	p_tail.initial_velocity_min = 0.3
	p_tail.initial_velocity_max = 0.7
	p_tail.gravity = Vector3(0, 0.25, 0)
	p_tail.scale_amount_curve = _shrink_curve(0.9, 0.05)
	p_tail.color_ramp = _flame_ramp(0.9, 0.8, 0.08, 0.5)
	# the lantern-fire in the ribcage
	p_core = _flames(chest, "CoreFlames", 10, 0.45, 0.12, true)
	p_core.position = Vector3(0, -0.16, -0.01)
	p_core.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p_core.emission_sphere_radius = 0.05
	p_core.initial_velocity_min = 0.15
	p_core.initial_velocity_max = 0.35
	# the eye fires: a flame licking up out of each socket, streaming back as it moves
	for side in ["R", "L"]:
		var e: Node3D = eye_r if side == "R" else eye_l
		# --- lich (FIXER): green fire, not white: a hotter yellow-green root (was x3.4 / x2.4, clipped
		# to white), a bigger flame (0.11 -> 0.15) and a taller tongue licking up out of the socket
		var pe := _flames(e, "EyeFire" + side, 16, 0.42, 0.15, false)
		pe.position = Vector3(0, 0.004, 0.006)
		pe.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		pe.emission_sphere_radius = 0.008
		pe.initial_velocity_min = 0.35
		pe.initial_velocity_max = 0.6
		pe.spread = 10.0
		pe.gravity = Vector3(0, 1.2, 0)
		var eg := Gradient.new()      # (saturated: GREEN_CORE is pale and went white when pushed)
		eg.set_color(0, Color(0.8, 2.1, 0.45, 0.0))
		eg.add_point(0.05, Color(0.8, 2.1, 0.45, 1.0))
		eg.add_point(0.4, Color(0.3, 1.6, 0.3, 0.85))
		eg.set_color(eg.get_point_count() - 1, Color(LC.GREEN_DARK.r, LC.GREEN_DARK.g, LC.GREEN_DARK.b, 0.0))
		pe.color_ramp = eg
		# --- /lich
		pe.scale_amount_curve = _shrink_curve(0.9, 0.25)
		p_eye[side] = pe
		var h: Node3D = handn[side]
		var ph := _flames(h, "HandFire" + side, 14, 0.4, 0.1, false)
		ph.position = Vector3(0, -0.09, -0.01)
		ph.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		ph.emission_sphere_radius = 0.05
		ph.initial_velocity_min = 0.3
		ph.initial_velocity_max = 0.6
		p_hand[side] = ph
		# sparks trailing from the fingertips
		var sp := CPUParticles3D.new()
		sp.name = "Sparks" + side
		var sq := QuadMesh.new()
		sq.size = Vector2(0.025, 0.025)
		sq.material = _mats.get("glow")
		sp.mesh = sq
		sp.amount = 12
		sp.lifetime = 0.55
		sp.local_coords = false
		var tips := PackedVector3Array()
		var sx := 1.0 if side == "R" else -1.0
		for fi in 5:
			var f: Dictionary = FINGERS[fi]
			var b: Vector3 = f["base"]
			var d: Vector3 = (f["dir"] as Vector3).normalized()
			var L: float = f["len"][0] + f["len"][1] + f["len"][2]
			tips.append(Vector3(b.x * sx, b.y, b.z) + Vector3(d.x * sx, d.y, d.z) * L * 0.8)
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		sp.emission_points = tips
		sp.direction = Vector3.UP
		sp.spread = 60.0
		sp.initial_velocity_min = 0.05
		sp.initial_velocity_max = 0.25
		sp.gravity = Vector3(0, 0.3, 0)
		sp.color = Color(LC.GREEN_CORE.r * 3.0, LC.GREEN_CORE.g * 3.0, LC.GREEN_CORE.b * 3.0)
		var sg := Gradient.new()
		sg.set_color(0, Color(1, 1, 1, 1))
		sg.set_color(1, Color(0.3, 1, 0.3, 0))
		sp.color_ramp = sg
		sp.layers = VIS_LAYER
		h.add_child(sp)
		p_spark[side] = sp


# ================================================================== the API
func set_far(far: bool) -> void:
	if far == _far or not built:
		return
	_far = far
	p_body.amount = 24 if far else 48
	p_tail.amount = 12 if far else 24
	for side in ["R", "L"]:
		(p_spark[side] as CPUParticles3D).emitting = not far


func skull_world() -> Vector3:
	return skull.global_transform * SKULL_C if skull else global_position + Vector3.UP * 1.72


func hand_world(left: bool) -> Vector3:
	var h: Node3D = hand_l if left else hand_r
	return h.global_transform * Vector3(0, -0.11, -0.01) if h else global_position + Vector3.UP * 1.2


func hit_part(world_pos: Vector3) -> String:
	if not built:
		return "chest"
	if world_pos.distance_to(skull_world()) < 0.15:
		return "skull"
	# inside the hood, above the neck
	var sk := skull.global_transform.affine_inverse() * world_pos
	if sk.y > -0.02 and Vector2(sk.x, sk.z).length() < 0.2 and sk.y < 0.3:
		return "skull"
	var best := 0.1
	var part := ""
	for side in ["R", "L"]:
		var a: Vector3 = (upper[side] as Node3D).global_position
		var b: Vector3 = (fore[side] as Node3D).global_position
		var c: Vector3 = (handn[side] as Node3D).global_position
		var d: Vector3 = (handn[side] as Node3D).global_transform * Vector3(0, -0.22, 0)
		for seg in [[a, b, 0.09], [b, c, 0.1], [c, d, 0.08]]:
			var dd := _seg_dist(world_pos, seg[0], seg[1])
			if dd < seg[2] and dd < best:
				best = dd
				part = "arm_r" if side == "R" else "arm_l"
	if part != "":
		return part
	var sp := spine.global_transform.affine_inverse() * world_pos
	if sp.y < 0.02:
		return "robe"
	return "chest"


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func flash() -> void:
	_flash_t = 0.08


func flinch(world_dir: Vector3, strength: float, part: String) -> void:
	if not built or _dying:
		return
	var k := clampf(strength, 0.0, 1.0)
	var d := world_dir.normalized() if world_dir.length() > 0.01 else -global_basis.z
	var cl: Vector3 = chest.global_basis.inverse() * d
	# the chest pushed along the shot, the skull snapping, the arms jerking
	var cs: Array = _spr["chest"]
	cs[1] += Vector3(cl.z * 5.0, -cl.x * 2.0, -cl.x * 4.0) * k
	var ss: Array = _spr["skull"]
	var snap := deg_to_rad(randf_range(10.0, 20.0)) * 22.0 * k
	ss[1] += Vector3(randf_range(-1.0, 1.0) * snap * (2.0 if part == "skull" else 0.7), randf_range(-1.0, 1.0) * snap * 0.8, randf_range(-1.0, 1.0) * snap * 0.6)
	var bs: Array = _spr["body"]
	bs[1] += Vector3(cl.z * 1.5, 0, -cl.x * 1.5) * k
	for s in ["hr", "hl"]:
		var hs: Array = _spr[s]
		var jerk := 1.6 * k * (1.6 if part == ("arm_r" if s == "hr" else "arm_l") else 1.0)
		hs[1] += Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)) * jerk
	# a puff of aura sparks where it was hit
	var at := chest.global_position
	match part:
		"skull":
			at = skull_world()
		"arm_r":
			at = hand_world(false)
		"arm_l":
			at = hand_world(true)
		"robe":
			at = spine.global_transform * Vector3(0, -0.4, 0)
	Fx.particles(at, -d + Vector3.UP * 0.3, Color(LC.GREEN_CORE.r * 2.5, LC.GREEN_CORE.g * 2.5, LC.GREEN_CORE.b * 2.5), 10, 3.0, 70.0, 0.35, 0.05, -1.0, true)


## Green wisps from both hands to a rise spot, arcing over and arriving as dur runs out.
func cast_stream(to: Vector3, dur: float) -> void:
	if not built or _dying or Game.world == null:
		return
	for side in ["R", "L"]:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.12)
		q.material = _mats.get("flame")
		p.mesh = q
		p.amount = 22
		p.lifetime = 0.42
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.04
		p.spread = 5.0
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.5
		p.color_ramp = _flame_ramp(3.0, 2.2, 0.05)
		p.scale_amount_curve = _shrink_curve(0.6, 0.9)
		p.layers = VIS_LAYER
		Game.world.add_child(p)
		p.global_position = hand_world(side == "L")
		_aim_stream(p, to)
		p.emitting = true
		_streams.append([p, to, maxf(dur, 0.1), side])


func _aim_stream(p: CPUParticles3D, to: Vector3) -> void:
	var T := p.lifetime
	var d := to - p.global_position
	var g := 4.0
	var v := Vector3(d.x / T, (d.y + 0.5 * g * T * T) / T, d.z / T)
	p.global_basis = Basis.IDENTITY
	p.direction = v.normalized()
	p.initial_velocity_min = v.length() * 0.95
	p.initial_velocity_max = v.length() * 1.02
	p.gravity = Vector3(0, -g, 0)


func burst(kind: String) -> void:
	if not built or Game.world == null:
		return
	# (the brain's event and the model's own state change may both ask: once is enough)
	if _t - float(_burst_t.get(kind, -9.0)) < 0.15:
		return
	_burst_t[kind] = _t
	match kind:
		"dodge":
			# a smear of fire left along the lurch
			var p := _flames(body, "Smear", 36, 0.5, 0.3, false)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
			p.emission_points = p_body.emission_points
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.2
			p.gravity = Vector3(0, 0.4, 0)
			p.explosiveness = 0.0
			p.color_ramp = _flame_ramp(1.2, 1.0, 0.03, 0.55)
			p.emitting = true
			Fx.call_later(LC.DODGE_TIME, p, "set", ["emitting", false])
			Fx.free_later(p, LC.DODGE_TIME + 0.7)
		"enter":
			_pillar()
		"summon_end":
			var p2 := _flames(Game.world, "Flare", 40, 0.55, 0.32, false)
			p2.global_position = chest.global_position
			p2.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p2.emission_sphere_radius = 0.35
			p2.direction = Vector3.UP
			p2.spread = 180.0
			p2.initial_velocity_min = 1.5
			p2.initial_velocity_max = 3.0
			p2.explosiveness = 0.9
			p2.one_shot = true
			p2.emitting = true
			Fx.free_later(p2, 1.0)
			Fx.flash_light(chest.global_position, LC.GREEN, 4.0, 7.0, 0.35)


## The entrance: a pillar of green fire 3 m tall roaring up where it stands (2 s).
func _pillar() -> void:
	var at := global_position
	var root := Node3D.new()
	root.name = "LichPillar"
	Game.world.add_child(root)
	root.global_position = at
	var m := MeshInstance3D.new()
	m.mesh = _cone(0.75, 0.15, 3.2, 14, 6)
	m.material_override = _mats.get("fire_pillar")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	m.scale = Vector3(1, 0.05, 1)
	var m2 := MeshInstance3D.new()
	m2.mesh = _cone(0.6, 0.08, 2.6, 12, 6)
	m2.material_override = _mats.get("fire_pillar")
	m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m2)
	m2.rotation.y = 0.7
	m2.scale = Vector3(1, 0.05, 1)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(m2, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(LC.ENTER_LEN - 0.9)
	tw.chain().tween_property(m, "scale", Vector3(0.2, 1.3, 0.2), 0.5)
	tw.parallel().tween_property(m2, "scale", Vector3(0.1, 1.2, 0.1), 0.45)
	tw.chain().tween_callback(root.queue_free)
	var p := _flames(root, "PillarFlames", 36, 0.65, 0.5, false)
	p.color_ramp = _flame_ramp(1.0, 0.9, 0.08, 0.5)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.65
	p.emission_ring_inner_radius = 0.1
	p.emission_ring_height = 0.2
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -1.0, 0)
	p.emitting = true
	Fx.call_later(LC.ENTER_LEN - 0.3, p, "set", ["emitting", false])
	var l := OmniLight3D.new()
	l.light_color = LC.GREEN
	l.light_energy = 5.0
	l.omni_range = 10.0
	root.add_child(l)
	l.position = Vector3(0, 1.5, 0)
	var lt := l.create_tween()
	lt.tween_property(l, "light_energy", 6.5, 0.3)
	lt.tween_property(l, "light_energy", 0.0, LC.ENTER_LEN - 0.3)


# ================================================================== animation
func animate(delta: float, st: Dictionary) -> void:
	if not built or _dying:
		return
	if not _fog_done and is_inside_tree():
		_fog_setup()
	_t += delta
	var s: String = st.get("state", "roam")
	if s != _state:
		_from = _last.duplicate(true)
		_prev_state = _state
		_state = s
		_blend = 0.0
		_blend_len = 0.12 if s == "dodge" else (0.3 if _prev_state == "dodge" else 0.2)
		if s == "dodge" and _t - float(_burst_t.get("dodge", -9.0)) > 0.1:
			burst("dodge")
		if s == "enter" and _t - float(_burst_t.get("enter", -9.0)) > 0.1:
			burst("enter")
		if _prev_state == "summon" and _t - float(_burst_t.get("summon_end", -9.0)) > 0.1:
			burst("summon_end")
	_st_t = float(st.get("t", _st_t + delta))
	var dur: float = float(st.get("dur", 0.0))
	_vel = st.get("vel", Vector3.ZERO)
	var acc: Vector3 = st.get("acc", Vector3.INF)
	_look = st.get("look", Vector3.INF)
	var pt: Vector3 = st.get("point", Vector3.INF)
	if pt != Vector3.INF and (_point_seen == Vector3.INF or pt.distance_to(_point_seen) > 0.05):
		_point_seen = pt
		_point_t = 0.5
	if pt == Vector3.INF:
		_point_seen = Vector3.INF
	_point = pt if pt != Vector3.INF else _point
	if st.has("point_t"):
		_point_t = float(st["point_t"])
	else:
		_point_t = maxf(_point_t - delta, 0.0)
	_dodge_dir = st.get("dodge_dir", _dodge_dir)
	_laugh_var = int(st.get("laugh_var", _laugh_var))
	_stoop = float(st.get("stoop", 0.0))
	_aura = move_toward(_aura, float(st.get("aura", 1.0)), delta * 3.0)
	if st.has("far"):
		set_far(bool(st["far"]))
	if acc == Vector3.INF:
		acc = Vector3.ZERO
	_acc_s = _acc_s.lerp(acc, clampf(delta * 6.0, 0.0, 1.0))
	var pose: Dictionary
	match _state:
		"summon":
			pose = _pose_summon(_st_t)
		"laugh":
			pose = _pose_laugh(_st_t, dur if dur > 0.0 else float(LC.LAUGH_LEN[clampi(_laugh_var, 0, 3)]))
		"dodge":
			pose = _pose_dodge(_st_t)
		"enter":
			pose = _pose_enter(_st_t, dur if dur > 0.0 else LC.ENTER_LEN)
		"relocate":
			pose = _pose_enter(maxf((dur if dur > 0.0 else 0.5) - _st_t, 0.0) * LC.ENTER_LEN / maxf(dur if dur > 0.0 else 0.5, 0.1), LC.ENTER_LEN)
		"brake":
			pose = _pose_roam()
		_:
			pose = _pose_roam()
	if _point_t > 0.0 and _point != Vector3.INF and (_state == "roam" or _state == "brake"):
		pose = _pose_point(pose, _point_t)
	if _blend < 1.0 and not _from.is_empty():
		_blend = minf(_blend + delta / _blend_len, 1.0)
		var e := _blend * _blend * (3.0 - 2.0 * _blend)
		pose = _mix(_from, pose, e)
	_last = pose
	_apply(pose, delta)
	if _state == "relocate":
		# it burns away from the crown down (the reverse of its entrance)
		var d2 := dur if dur > 0.0 else 0.5
		_effects(delta, true, maxf(d2 - _st_t, 0.0) * LC.ENTER_LEN / maxf(d2, 0.1), LC.ENTER_LEN)
	else:
		_effects(delta, _state == "enter", _st_t, dur)


## Linear blend of two poses (nested dictionaries of floats and vectors).
func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in b:
		var vb = b[key]
		if not a.has(key):
			out[key] = vb
			continue
		var va = a[key]
		if vb is Dictionary:
			out[key] = _mix(va, vb, k)
		elif vb is float or vb is Vector3:
			out[key] = lerp(va, vb, k)
		else:
			out[key] = vb
	return out


func _hand(w: Vector3, fd: Vector3, pn: Vector3, pole: Vector3, curl: float, wave: float, splay: float, shrug: float = 0.0) -> Dictionary:
	return {"w": w, "fd": fd.normalized(), "pn": pn.normalized(), "pole": pole.normalized(), "curl": curl, "wave": wave, "splay": splay, "shrug": shrug, "tw": 0.0}


func _base_pose() -> Dictionary:
	return {"bo": Vector3.ZERO, "br": Vector3.ZERO, "sr": Vector3.ZERO, "cr": Vector3.ZERO, "nr": Vector3.ZERO,
		"kr": Vector3.ZERO, "look": 1.0, "jaw": 0.06, "hf": 0.7, "lean": 1.0, "eye": 1.0}


## Hover with the hands weaving magic in front of the chest (always, when nothing else).
func _pose_roam() -> Dictionary:
	var p := _base_pose()
	var t := _t + _seed
	# breathing chant: the jaw moves a little, the head tilts
	p["jaw"] = 0.05 + 0.04 * maxf(0.0, sin(t * 2.3)) * maxf(0.0, sin(t * 0.9))
	p["kr"] = Vector3(0.04 * sin(t * 0.37), 0.0, 0.07 * sin(t * 0.23))
	p["sr"] = Vector3(0.05 + 0.02 * sin(t * 0.45 * TAU), 0, 0)
	p["cr"] = Vector3(0.04, 0, 0)
	# --- lich (FIXER): bigger magic: the weave is 0.4 m across (was 0.15: 6 px at 15 m), and every
	# 3-5 s a two-handed cast sweeps both hands out wide and forward, fingers spread, and back
	_cast_u = -1.0
	if _t >= _cast_next:
		_cast_u = (_t - _cast_next) / CAST_LEN
		if _cast_u >= 1.0:
			_cast_next = _t + randf_range(3.0, 5.0)
			_cast_u = -1.0
	var ck := 0.0
	if _cast_u >= 0.0:
		ck = sin(PI * clampf(_cast_u, 0.0, 1.0))
		ck = ck * ck * (3.0 - 2.0 * ck)
	for side in ["R", "L"]:
		var sx := 1.0 if side == "R" else -1.0
		var f := 0.83 if side == "R" else 0.70
		var ph := 0.0 if side == "R" else 2.1
		var a := TAU * f * t + ph
		# a lissajous (a slow figure of eight) in front of the chest, kept to its own side
		var c := Vector3(0.22 * sx, 0.06, -0.3)
		var w := c + Vector3(0.18 * sin(a) * sx, 0.16 * sin(2.0 * a + 0.6), 0.08 * cos(a))
		# palms down and in, the wrist turning +-35 degrees
		var tw := deg_to_rad(35.0) * sin(a * 1.3 + 0.4)
		var fd := Vector3(-0.15 * sx, -0.3, -1.0).normalized()
		var pn := Vector3(-0.35 * sx, -1.0, -0.25).normalized().rotated(fd, tw * sx)
		var splay := 0.18
		if ck > 0.0:
			# the cast: out to the side and forward at shoulder height, palms forward, fingers wide
			var wc := Vector3(0.5 * sx, 0.2 + 0.08 * sin(_cast_u * TAU), -0.38)
			w = w.lerp(wc, ck)
			fd = fd.lerp(Vector3(0.35 * sx, 0.15, -1.0).normalized(), ck).normalized()
			pn = pn.lerp(Vector3(0.1 * sx, 0.0, -1.0).normalized(), ck).normalized()
			splay = lerpf(0.18, 0.9, ck)
		p[side] = _hand(w, fd, pn, Vector3(0.7 * sx, -1.0, 0.5), 0.5 * (1.0 - ck * 0.7), 0.5, splay)
	p["hf"] = 0.7 + 0.9 * ck      # (its hand fire flares through the cast)
	return p


const CAST_LEN := 1.1
var _cast_next := 2.0
var _cast_u := -1.0
# --- /lich


## "Raise the roof" (2.0 s): brace, then four pumps of both arms together, palms up.
func _pose_summon(t: float) -> Dictionary:
	var p := _base_pose()
	var pump := 0.0          # 0: hands at shoulder height .. 1: up above the skull
	var peak := 0.0          # 1 on each peak
	var brace := clampf(t / 0.2, 0.0, 1.0)
	var first := false
	for k in 4:
		var s0: float = LC.PUMP_START[k]
		var down := 0.45 - LC.PUMP_UP
		if t >= s0 and t < s0 + LC.PUMP_UP:
			var u := (t - s0) / LC.PUMP_UP
			pump = 1.0 - (1.0 - u) * (1.0 - u)            # ease out: snaps up
			first = k == 0
		elif t >= s0 + LC.PUMP_UP and t < s0 + 0.45:
			var u2 := (t - s0 - LC.PUMP_UP) / down
			pump = 1.0 - u2 * u2 * (3.0 - 2.0 * u2)
		var pk: float = LC.PUMP_PEAKS[k]
		peak = maxf(peak, exp(-pow((t - pk) / 0.07, 2.0)))
	var end := clampf((t - 1.9) / 0.1, 0.0, 1.0)
	# the low point: at the hips during the brace, shoulder height between pumps
	var low_y := lerpf(-0.3, 0.2, clampf((t - 0.2) / 0.2, 0.0, 1.0)) if t < 0.4 else 0.2
	if t < 0.2:
		low_y = lerpf(0.05, -0.32, brace)
	p["bo"] = Vector3(0, -0.05 * brace + 0.035 * pump, 0)
	p["sr"] = Vector3(0.12 * brace - 0.1 * pump, 0, 0)          # a crouch, then the spine arching back
	p["cr"] = Vector3(-0.06 * pump, 0, 0)
	p["kr"] = Vector3(deg_to_rad(15.0) * peak + 0.05 * pump, 0, 0)
	p["look"] = 0.5
	p["jaw"] = 0.08 + deg_to_rad(20.0) * peak
	p["hf"] = 3.0
	p["lean"] = 0.0
	for side in ["R", "L"]:
		var sx := 1.0 if side == "R" else -1.0
		var lo := Vector3(0.33 * sx, low_y, -0.1)
		var hi := Vector3(0.21 * sx, 0.83, -0.06)
		var w := lo.lerp(hi, pump)
		# palms up, fingers pointing out and back, splayed
		var fd := Vector3(0.75 * sx, 0.05, 0.6)
		var pn := Vector3(-0.1 * sx, 1.0, 0.05)
		var curl := lerpf(0.55, -0.05, pump) if not first else lerpf(0.6, -0.05, pump)
		p[side] = _hand(w, fd, pn, Vector3(1.0 * sx, -0.5, 0.35), curl, 0.08, 0.38, 0.03 * pump)
	return p


## The laugh: skull thrown back, the jaw chattering on each syllable, shoulders shaking,
## arms spread low and wide with palms up; the last 0.2 s it looks back at its quarry.
func _pose_laugh(t: float, dur: float) -> Dictionary:
	var p := _base_pose()
	var throw := clampf(t / 0.15, 0.0, 1.0)
	throw = 1.0 - (1.0 - throw) * (1.0 - throw)
	var back := clampf((dur - t) / 0.2, 0.0, 1.0)
	var k := throw * back
	# syllable onsets (from the sound files when SOUND has measured them, else 7 per second)
	var jaw := 0.0
	var on: Array = []
	if _laugh_syll.size() > _laugh_var:
		on = _laugh_syll[_laugh_var]
	if on.is_empty():
		var n := int(dur * 7.0)
		for i in n:
			on.append(0.06 + i / 7.0)
	for o in on:
		var d := t - float(o)
		if d >= 0.0 and d < 0.25:
			jaw = maxf(jaw, deg_to_rad(30.0) * (minf(d / 0.025, 1.0)) * exp(-d / 0.075))
	var shake := sin(t * TAU * 7.0)
	var syl := jaw / deg_to_rad(30.0)          # 0..1 on each syllable: the whole body heaves with it
	p["kr"] = Vector3(deg_to_rad(33.0) * k + 0.05 * syl * k, 0.0, 0.06 * sin(t * 3.0))
	p["nr"] = Vector3(deg_to_rad(10.0) * k, 0, 0)
	p["look"] = 1.0 - k
	p["jaw"] = 0.06 + jaw + 0.06 * k
	p["sr"] = Vector3(-0.14 * k, 0, 0)
	p["cr"] = Vector3(-0.08 * k - 0.07 * syl * k, 0, 0.02 * shake * k)
	p["bo"] = Vector3(0, 0.035 * syl * k, 0)
	p["hf"] = 1.2
	p["lean"] = 0.0
	for side in ["R", "L"]:
		var sx := 1.0 if side == "R" else -1.0
		var w := Vector3(0.44 * sx, -0.16 + 0.04 * syl, -0.16)
		var fd := Vector3(0.7 * sx, 0.1, -0.7)
		var pn := Vector3(0.15 * sx, 1.0, 0.0)
		var h := _hand(w, fd, pn, Vector3(0.8 * sx, -1.0, 0.3), 0.3, 0.0, 0.3, 0.035 * syl + 0.012 * shake)
		h["tw"] = 1.0
		p[side] = h
	return p


## The dodge lurch: the body rolls 30 degrees into the dodge, the skull whips the other way
## a moment later, the arms fling out away from the motion.
func _pose_dodge(t: float) -> Dictionary:
	var p := _pose_roam()
	var dl: Vector3 = (global_basis if is_inside_tree() else basis).inverse() * _dodge_dir
	var side := signf(dl.x) if absf(dl.x) > 0.1 else 1.0
	var u := clampf(t / LC.DODGE_TIME, 0.0, 1.0)
	var lurch := sin(u * PI * 0.5) * (1.0 - 0.3 * u)
	var lag := clampf((t - 0.08) / LC.DODGE_TIME, 0.0, 1.0)
	var whip := sin(lag * PI) * 0.8
	p["br"] = Vector3(-dl.z * 0.35 * lurch, 0.0, -side * deg_to_rad(31.0) * lurch)
	p["kr"] = Vector3(0.1 * whip, -side * 0.25 * whip, side * deg_to_rad(26.0) * whip)
	p["lean"] = 0.3
	p["jaw"] = 0.15 * lurch
	for s in ["R", "L"]:
		var sx := 1.0 if s == "R" else -1.0
		# both arms thrown away from the motion, the trailing one high
		var away := -side
		var w := Vector3(0.28 * sx + away * 0.25 * lurch, 0.05 + 0.25 * lurch * (1.0 if sx == away else 0.3), -0.12)
		var h: Dictionary = p[s]
		h["w"] = (h["w"] as Vector3).lerp(w, lurch)
		h["pole"] = Vector3(sx, -0.5, 0.4).normalized()
		h["curl"] = lerpf(float(h["curl"]), 0.0, lurch)
		h["splay"] = 0.4
		p[s] = h
	return p


## The nearer arm sweeps out at a spot (0.5 s), fingers straight, then back to weaving.
func _pose_point(p: Dictionary, left: float) -> Dictionary:
	var w := smoothstep(0.5, 0.36, left) * smoothstep(0.0, 0.14, left)
	if w <= 0.0:
		return p
	var lp: Vector3 = chest.global_transform.affine_inverse() * _point
	var side := "R" if lp.x >= 0.0 else "L"
	var sx := 1.0 if side == "R" else -1.0
	var sh := Vector3(SHOULDER.x * sx, SHOULDER.y, SHOULDER.z)
	var dir := (lp - sh).normalized()
	if dir.y < -0.6:
		dir = Vector3(dir.x, -0.6, dir.z).normalized()
	var h: Dictionary = p[side]
	var tgt := sh + dir * 0.6
	h["w"] = (h["w"] as Vector3).lerp(tgt, w)
	h["fd"] = (h["fd"] as Vector3).lerp(dir, w).normalized()
	h["pn"] = (h["pn"] as Vector3).lerp(Vector3(0, -1, 0), w).normalized()
	h["curl"] = lerpf(float(h["curl"]), 0.05, w)
	h["wave"] = lerpf(float(h["wave"]), 0.0, w)
	h["splay"] = lerpf(float(h["splay"]), 0.12, w)
	p[side] = h
	p["kr"] = (p["kr"] as Vector3) + Vector3(0, 0.2 * sx * w, 0)
	return p


## The entrance: hanging limp as the fire builds it from the hem upward, then lifting its
## head and arms as the eye fires ignite.
func _pose_enter(t: float, dur: float) -> Dictionary:
	var p := _pose_roam()
	var u := clampf(t / dur, 0.0, 1.0)
	var wake := smoothstep(0.55, 0.95, u)
	p["kr"] = Vector3(lerpf(-0.6, 0.0, wake), 0, 0)
	p["sr"] = Vector3(lerpf(0.3, 0.05, wake), 0, 0)
	p["jaw"] = lerpf(0.3, 0.06, wake)
	p["look"] = wake
	p["eye"] = smoothstep(0.8, 0.95, u)
	p["hf"] = 0.7 * wake
	for side in ["R", "L"]:
		var sx := 1.0 if side == "R" else -1.0
		var h: Dictionary = p[side]
		var hang := _hand(Vector3(0.27 * sx, -0.5, 0.02), Vector3(0, -1, 0.1), Vector3(-sx, 0, -0.2), Vector3(0.3 * sx, 0, 1), 0.7, 0.0, 0.0)
		p[side] = _mix(hang, h, wake)
	return p


# ------------------------------------------------------------------ applying a pose
func _spring(name_: String, delta: float, k: float = 220.0, c: float = 15.0) -> Vector3:
	var s: Array = _spr[name_]
	var dt := minf(delta, 0.033)
	s[1] += (-k * (s[0] as Vector3) - c * (s[1] as Vector3)) * dt
	s[0] += (s[1] as Vector3) * dt
	return s[0]


func _apply(p: Dictionary, delta: float) -> void:
	var t := _t + _seed
	var fl_chest := _spring("chest", delta)
	var fl_skull := _spring("skull", delta, 260.0, 14.0)
	var fl_body := _spring("body", delta)
	var fl_hr := _spring("hr", delta, 160.0, 12.0)
	var fl_hl := _spring("hl", delta, 160.0, 12.0)
	# hover: a slow bob, sway and roll
	var bob := 0.04 * sin(t * TAU * 0.45)
	var sway := Vector3(0.0, deg_to_rad(4.0) * sin(t * TAU * 0.3), deg_to_rad(3.0) * sin(t * TAU * 0.3 + 1.3))
	# flight lean: forward with speed, rolled into sideways acceleration
	var gb := global_basis if is_inside_tree() else basis
	var vl: Vector3 = gb.inverse() * _vel
	var al: Vector3 = gb.inverse() * _acc_s
	var lean_t := Vector3(-clampf(-vl.z / LC.SPRINT, -0.5, 1.0) * deg_to_rad(18.0), 0.0, -clampf(al.x / 5.0, -1.0, 1.0) * deg_to_rad(15.0))
	_lean = _lean.lerp(lean_t * float(p.get("lean", 1.0)), clampf(delta * 5.0, 0.0, 1.0))
	body.position = Vector3(0, BODY_Y, 0) + (p["bo"] as Vector3) + Vector3(0, bob, 0) - Vector3(0, _stoop * LC.STOOP_DROP * 0.35, 0)
	body.rotation = (p["br"] as Vector3) + sway + _lean + fl_body * 0.5
	spine.rotation = (p["sr"] as Vector3) + Vector3(_stoop * 0.35, 0, 0)
	chest.rotation = (p["cr"] as Vector3) + fl_chest * 0.5 + Vector3(_stoop * 0.25, 0, 0)
	neck.rotation = (p["nr"] as Vector3) + Vector3(-_stoop * 0.2, 0, 0)
	# the skull follows its quarry (limited), plus the pose's own tilt
	var look_rot := Vector3.ZERO
	var lw := float(p.get("look", 1.0))
	if _look != Vector3.INF and lw > 0.01 and neck.is_inside_tree():
		var nl: Vector3 = neck.global_transform.affine_inverse() * _look - SKULL_AT - SKULL_C
		if nl.length() > 0.3:
			var yaw := atan2(-nl.x, -nl.z)
			var pitch := atan2(nl.y, Vector2(nl.x, nl.z).length())
			look_rot = Vector3(clampf(pitch, -0.6, 0.5), clampf(yaw, -1.1, 1.1), 0.0) * lw
	skull.rotation = look_rot + (p["kr"] as Vector3) + fl_skull
	jaw.rotation = Vector3(-float(p["jaw"]), 0.0, 0.0)
	# the hood lags the skull a moment, and follows only part of a backward toss
	var sr := skull.rotation
	_hood_vel += ((sr - _hood_lag) * 90.0 - _hood_vel * 11.0) * minf(delta, 0.033)
	_hood_lag += _hood_vel * minf(delta, 0.033)
	hood.rotation = (_hood_lag - sr) * 0.8 - Vector3(maxf(sr.x, 0.0) * 0.3, 0, 0)
	# arms
	for side in ["R", "L"]:
		var h: Dictionary = p[side]
		var fl: Vector3 = fl_hr if side == "R" else fl_hl
		_arm(side, h, fl * 0.4, t, delta)
	# hand fire
	_hf = lerpf(_hf, float(p.get("hf", 0.7)), clampf(delta * 8.0, 0.0, 1.0))
	var eye_k := float(p.get("eye", 1.0))
	for side in ["R", "L"]:
		(p_eye[side] as CPUParticles3D).emitting = eye_k > 0.5
		(eye_core[side] as Node3D).visible = eye_k > 0.3
		var ph: CPUParticles3D = p_hand[side]
		var c := clampf(_hf, 0.0, 3.5)
		ph.color = Color(c * 0.6, c * 0.6, c * 0.6, 1.0)
		ph.scale_amount_min = 0.6 + 0.35 * c
		ph.scale_amount_max = 0.9 + 0.45 * c
		ph.emitting = c > 0.05


func _arm(side: String, h: Dictionary, jerk: Vector3, t: float, _delta: float) -> void:
	var sx := 1.0 if side == "R" else -1.0
	var sh_n: Node3D = shoulder[side]
	var S := Vector3(SHOULDER.x * sx, SHOULDER.y + float(h.get("shrug", 0.0)), SHOULDER.z)
	sh_n.position = S
	var W: Vector3 = (h["w"] as Vector3) + jerk
	var D := W - S
	var reach := UPPER + FORE
	var d := clampf(D.length(), 0.12, reach * 0.997)
	var dir := D.normalized() if D.length() > 1e-4 else Vector3.DOWN
	W = S + dir * d
	var pole: Vector3 = h["pole"]
	var perp := pole - dir * pole.dot(dir)
	if perp.length() < 1e-3:
		perp = Vector3(0, 0, 1) - dir * dir.z
	perp = perp.normalized()
	var ca := clampf((UPPER * UPPER + d * d - FORE * FORE) / (2.0 * UPPER * d), -1.0, 1.0)
	var sa := sqrt(1.0 - ca * ca)
	var E := S + dir * UPPER * ca + perp * UPPER * sa
	var u := (E - S).normalized()
	var f := (W - E).normalized()
	var X := u.cross(f)
	if X.length() < 0.02:
		X = perp.cross(u)
	X = X.normalized()
	var bu := Basis(X, -u, X.cross(-u).normalized())
	var bf := Basis(X, -f, X.cross(-f).normalized())
	# the hand: fingers along fd, palm facing pn
	var fd: Vector3 = h["fd"]
	var pn: Vector3 = h["pn"]
	var hy := -fd
	var hz := (-pn - hy * (-pn).dot(hy))
	if hz.length() < 1e-3:
		hz = bf.z
	hz = hz.normalized()
	var bh := Basis(hy.cross(hz).normalized(), hy, hz)
	(upper[side] as Node3D).basis = bu
	(fore[side] as Node3D).basis = bu.inverse() * bf
	(handn[side] as Node3D).basis = bf.inverse() * bh
	# fingers: curling and uncurling in a wave, splayed, twitching
	if _far:
		return
	var curl := float(h["curl"])
	var wave := float(h["wave"])
	var splay := float(h["splay"])
	var tw := float(h.get("tw", 0.0))
	var chains: Array = fing[side]
	var rests: Array = fing_rest[side]
	for fi in 5:
		var ph := t * TAU * 1.3 - fi * 0.15 * TAU / 1.0 + (0.0 if side == "R" else 1.3)
		var c := curl + wave * 0.5 * (0.5 + 0.5 * sin(ph)) * 2.0 - wave * 0.5
		c += tw * 0.25 * sin(t * 37.0 + fi * 2.3) * sin(t * 13.0 + fi)
		c = clampf(c, -0.15, 1.3)
		var spl := splay * (float(fi) - 2.0) * 0.5 * sx
		if fi == 0:
			spl = splay * 0.8 * sx
		var ch: Array = chains[fi]
		var k0 := 0.42 if fi > 0 else 0.3
		(ch[0] as Node3D).basis = (rests[fi] as Basis) * Basis(Vector3(0, 0, 1), -spl) * Basis(Vector3(1, 0, 0), c * k0 * 1.6)
		(ch[1] as Node3D).basis = Basis(Vector3(1, 0, 0), c * 0.36 * 1.6)
		(ch[2] as Node3D).basis = Basis(Vector3(1, 0, 0), c * 0.3 * 1.6)


# ------------------------------------------------------------------ fire, light, cloth
func _effects(delta: float, entering: bool, st_t: float, dur: float) -> void:
	var a := clampf(_aura, 0.0, 1.0)
	# the body aura: dimmer and smaller when drawn in (summon, laugh: 0.4)
	var k := 0.1 + 0.9 * a      # --- lich (FIXER): was 0.35 + 0.65 a: the drop (the x1.75 cue) barely showed
	p_body.color = Color(k, k, k, 1.0)
	p_body.scale_amount_min = 0.35 + 0.65 * a
	p_body.scale_amount_max = 0.6 + 0.7 * a
	p_glow.color = Color(k, k, k, 1.0)
	core_fire.set_instance_shader_parameter("power", 0.6 + 0.4 * a)
	skirt_fire.set_instance_shader_parameter("power", 0.5 + 0.5 * a)
	# the light: flickering +-25 % at 8-14 Hz
	var t := _t
	var fl := 0.45 * sin(t * TAU * 8.3 + _flick.x) + 0.35 * sin(t * TAU * 11.1 + _flick.y) + 0.2 * sin(t * TAU * 13.7 + _flick.z)
	light.light_energy = 2.2 * (0.6 + 0.4 * a) * (1.0 + 0.25 * fl) * (1.0 + 0.25 * maxf(_hf - 1.0, 0.0))
	self_light.light_energy = SELF_E * (0.5 + 0.5 * a) * (1.0 + 0.2 * fl)
	if hand_light != null and handn.has("R") and (handn["R"] as Node3D).is_inside_tree():
		var hm := (hand_world(true) + hand_world(false)) * 0.5
		hand_light.global_position = hm + global_basis.z * -0.3 + Vector3.DOWN * 0.15   # (below the skull: its sockets stay dark round the eye fire)
		hand_light.light_energy = HAND_E * clampf(0.55 + 0.35 * _hf, 0.4, 1.6) * (1.0 + 0.2 * fl)
	if chest.is_inside_tree():
		light.global_position = chest.global_transform * Vector3(0, -0.05, -0.16)
	# cloth: drag behind the motion, flutter
	var dtarget := (-_vel * 0.08).limit_length(0.35)
	_drag = _drag.lerp(dtarget, clampf(delta * 4.0, 0.0, 1.0))
	var ft := _t * (1.0 + _vel.length() * 0.25)
	# the mantle's shoulders follow a third of the upper arms' swing (more would tear it off the body)
	var shr: Quaternion = Quaternion.IDENTITY.slerp((upper["R"] as Node3D).basis.get_rotation_quaternion(), 0.35)
	var shl: Quaternion = Quaternion.IDENTITY.slerp((upper["L"] as Node3D).basis.get_rotation_quaternion(), 0.35)
	for mi in robe_mis:
		var m := mi as MeshInstance3D
		m.set_instance_shader_parameter("drag", Vector4(_drag.x, _drag.y, _drag.z, 0.0))
		m.set_instance_shader_parameter("flutter_t", ft)
	if mantle_mi:
		mantle_mi.set_instance_shader_parameter("shq_r", Vector4(shr.x, shr.y, shr.z, shr.w))
		mantle_mi.set_instance_shader_parameter("shq_l", Vector4(shl.x, shl.y, shl.z, shl.w))
	# the entrance: bones first, then the robe, burning into being from the hem upward
	if entering:
		var u := clampf(st_t / maxf(dur if dur > 0.0 else LC.ENTER_LEN, 0.1), 0.0, 1.0)
		var base_y := global_position.y
		var rv := base_y - 0.1 + 2.3 * smoothstep(0.05, 0.8, u)
		for mi in bone_mis:
			(mi as MeshInstance3D).set_instance_shader_parameter("reveal", rv + 0.3)
		for mi in cloth_mis:
			(mi as MeshInstance3D).set_instance_shader_parameter("reveal", rv)
		var fill := lerpf(0.75, 1.0, smoothstep(0.3, 0.85, u))
		for mi in [mantle_mi, skirt_mi]:
			if mi:
				(mi as Node3D).scale = Vector3(fill, 1.0, fill)
		p_body.emitting = u > 0.35
		p_tail.emitting = u > 0.1
		core_fire.visible = u > 0.45
		skirt_fire.set_instance_shader_parameter("power", smoothstep(0.05, 0.4, u))
		_revealing = true
	elif _revealing:
		_revealing = false
		for mi in all_mis:
			(mi as MeshInstance3D).set_instance_shader_parameter("reveal", 100.0)
		for mi in [mantle_mi, skirt_mi]:
			if mi:
				(mi as Node3D).scale = Vector3.ONE
		p_body.emitting = true
		p_tail.emitting = true
		core_fire.visible = true
	# hit flash
	if _flash_t > 0.0:
		_flash_t -= delta
	var on := _flash_t > 0.0
	if on != _flash_on:
		_flash_on = on
		var f := Vector4(1.0, 0.9, 0.85, 0.7) if on else Vector4.ZERO
		for mi in all_mis:
			(mi as MeshInstance3D).set_instance_shader_parameter("flash", f)
	# wisp streams follow the hands
	for i in range(_streams.size() - 1, -1, -1):
		var s: Array = _streams[i]
		var p: CPUParticles3D = s[0]
		if not is_instance_valid(p):
			_streams.remove_at(i)
			continue
		s[2] = float(s[2]) - delta
		if float(s[2]) <= 0.0:
			p.emitting = false
			Fx.free_later(p, p.lifetime + 0.1)
			_streams.remove_at(i)
			continue
		p.global_position = hand_world(s[3] == "L")
		_aim_stream(p, s[1])

var _revealing := false


# --- lich (FIXER): readable at its hover distance (9-16 m): its robe and bones get a lighter fog
# of their own (the map's fog colour at FOG_K x its density; the volumetric fog skips them), the
# robe a faint rim of its fire on the outline, the bones a rim of it (fire_lit)
const FOG_K := 0.45
var _fog_done := false


func _fog_setup() -> void:
	_fog_done = true
	var env: Environment = null
	if Game.main != null and Game.main.get("env") is Environment:
		env = Game.main.env
	var col := Color(0, 0, 0)
	var k := 0.0
	if env != null and env.fog_enabled:
		col = env.fog_light_color
		k = env.fog_density * FOG_K
	for kind in ["bone", "robe", "mantle", "skirt", "cord"]:
		var m: ShaderMaterial = _mats.get(kind)
		if m != null:
			m.set_shader_parameter("fog_col", col)
			m.set_shader_parameter("fog_k", k)
			if kind != "bone":
				m.set_shader_parameter("rim_glow", 0.0 if kind == "cord" else 0.55)
	for mi in bone_mis:
		(mi as MeshInstance3D).set_instance_shader_parameter("fire_lit", 0.9)
# --- /lich


# ================================================================== the death
## The death (3.0 s): the aura flares out, it convulses in the air, at 0.8 s the bones drop as
## debris and the empty robe and hood crumple into a heap; embers rise and the light dies.
## The brain has reparented this node to Game.world; it frees itself (the heap lies 20 s).
func die(dir: Vector3) -> float:
	if _dying or not built:
		if not built:
			queue_free()
		return LC.DEATH_LEN
	if hand_light != null:
		hand_light.visible = false      # --- lich (FIXER): its hands' fire goes out with it
	_dying = true
	_die_t = 0.0
	_die_dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	_death_pose = _last.duplicate(true) if not _last.is_empty() else _pose_roam()
	set_process(true)
	# the floor under it
	_heap_y = global_position.y
	if Game.world != null:
		var hit := Game.raycast(global_position + Vector3.UP * 1.0, global_position + Vector3.DOWN * 12.0, Game.L_WORLD | Game.L_BUILD)
		if not hit.is_empty():
			_heap_y = (hit.position as Vector3).y
	# the aura flares outward: a shock ring, a flash, every flame thrown out
	_shock_ring()
	Fx.flash_light(chest.global_position, LC.GREEN, 6.0, 9.0, 0.6)
	var p := _flames(Game.world, "DeathFlare", 60, 0.7, 0.35, false)
	p.global_position = chest.global_position
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3.ZERO
	p.damping_min = 3.0
	p.damping_max = 5.0
	p.explosiveness = 0.95
	p.one_shot = true
	p.emitting = true
	Fx.free_later(p, 1.2)
	p_body.emitting = false
	p_glow.emitting = false
	return LC.DEATH_LEN


func _shock_ring() -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.orientation = PlaneMesh.FACE_Y
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _ring_tex()
	mat.albedo_color = Color(LC.GREEN.r * 1.3, LC.GREEN.g * 1.3, LC.GREEN.b * 1.3, 1.0)
	mat.disable_fog = true
	q.material = mat
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Game.world.add_child(m)
	m.global_position = chest.global_position
	m.scale = Vector3(0.1, 1, 0.1)
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(12.0, 1, 12.0), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


static var _ring: ImageTexture
static var _soft: ImageTexture


## A soft round glow (white, alpha falling off like a gaussian).
static func _soft_tex() -> ImageTexture:
	if _soft:
		return _soft
	var s := 64
	var img := Image.create(s, s, true, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var r := Vector2(x - s / 2.0 + 0.5, y - s / 2.0 + 0.5).length() / (s / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(exp(-r * r * 3.5) - 0.03, 0.0, 1.0)))
	img.generate_mipmaps()
	_soft = ImageTexture.create_from_image(img)
	return _soft


static func _ring_tex() -> ImageTexture:
	if _ring:
		return _ring
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var r := Vector2(x - s / 2.0 + 0.5, y - s / 2.0 + 0.5).length() / (s / 2.0)
			var a := exp(-pow((r - 0.85) / 0.08, 2.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_ring = ImageTexture.create_from_image(img)
	return _ring


func _process(delta: float) -> void:
	if not _dying:
		return
	_die_t += delta
	var t := _die_t
	if t < LC.BONES_FALL_AT:
		# convulsing in the air: arms flung wide, skull thrown back, jaw dropping, eyes guttering
		var u := t / LC.BONES_FALL_AT
		var p := _death_pose.duplicate(true)
		var jit := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.1 * (1.0 - u * 0.5)
		p["br"] = Vector3(0.15 * sin(t * 40.0), 0, 0.12 * sin(t * 33.0)) + jit * 0.5
		p["kr"] = Vector3(deg_to_rad(40.0) * minf(u * 4.0, 1.0), 0.2 * sin(t * 27.0), 0.15 * sin(t * 21.0))
		p["look"] = 0.0
		p["jaw"] = deg_to_rad(38.0) * minf(u * 3.0, 1.0)
		p["cr"] = Vector3(-0.15, 0, 0) + jit
		p["hf"] = 2.5 * (1.0 - u)
		for side in ["R", "L"]:
			var sx := 1.0 if side == "R" else -1.0
			p[side] = _hand(Vector3(0.55 * sx, 0.45 + 0.08 * sin(t * 30.0 + sx), -0.05), Vector3(sx, 0.4, 0), Vector3(0, 0.3, -1), Vector3(sx, -1, 0), randf_range(0.2, 1.2), 0.0, 0.5)
		var w := minf(t / 0.12, 1.0)
		_t += delta
		_apply(_mix(_death_pose, p, w), delta)
		var gutter := randf() > u * 1.1
		for side in ["R", "L"]:
			(p_eye[side] as CPUParticles3D).emitting = gutter and u < 0.85
			(eye_core[side] as Node3D).visible = gutter and u < 0.9
		for mi in bone_mis:
			(mi as MeshInstance3D).set_instance_shader_parameter("crack", (1.0 - u) * (0.5 + randf()))
		light.light_energy = 2.2 * (1.0 + randf() * 0.6)
		return
	if not _bones_dropped:
		_bones_dropped = true
		_drop_bones()
	# the empty robe and hood fall and crumple (0.6 s), embers rise, the light dies by 3.0 s
	var c := clampf((t - LC.BONES_FALL_AT) / 0.6, 0.0, 1.0)
	var heap := Vector4(global_position.x, _heap_y, global_position.z, 0.62)
	if t > 22.0:
		heap.y = _heap_y - 0.35 * clampf((t - 22.0) / 2.0, 0.0, 1.0)
	for mi in cloth_mis:
		var m := mi as MeshInstance3D
		if not is_instance_valid(m):
			continue
		m.set_instance_shader_parameter("collapse", c)
		m.set_instance_shader_parameter("heap", heap)
		m.set_instance_shader_parameter("drag", Vector4.ZERO)
		m.set_instance_shader_parameter("flutter_amp", 1.0 - c)
		m.set_instance_shader_parameter("inner_glow", (0.45 if m == skirt_mi else 0.12) * clampf(1.0 - (t - 0.8) / 2.0, 0.0, 1.0))
	core_fire.visible = false
	skirt_fire.set_instance_shader_parameter("power", clampf(1.0 - (t - 0.8) / 0.25, 0.0, 1.0))
	skirt_fire.visible = t < 1.05
	var lk := clampf(1.0 - (t - LC.BONES_FALL_AT) / (LC.DEATH_LEN - LC.BONES_FALL_AT), 0.0, 1.0)
	light.light_energy = 2.2 * lk * lk
	light.global_position = Vector3(global_position.x, _heap_y + 0.5, global_position.z)
	light.visible = lk > 0.0
	if t > 24.5:
		queue_free()


func _drop_bones() -> void:
	p_tail.emitting = false
	p_core.emitting = false
	p_glow.emitting = false
	self_light.visible = false
	for side in ["R", "L"]:
		(p_hand[side] as CPUParticles3D).emitting = false
		(p_spark[side] as CPUParticles3D).emitting = false
		(p_eye[side] as CPUParticles3D).emitting = false
		(eye_core[side] as Node3D).visible = false
	var groups := [
		[skull, "Skull", Vector3(0.16, 0.17, 0.22), [], 2.0],
		[jaw, "Jaw", Vector3(0.11, 0.05, 0.1), [], 0.4],
		[chest, "Ribcage", Vector3(0.3, 0.42, 0.24), [spine.get_node_or_null("SpineBones"), neck.get_node_or_null("NeckBones")], 4.0],
	]
	for side in ["R", "L"]:
		groups.append([upper[side], "UpperArm" + side, Vector3(0.05, 0.34, 0.05), [], 0.6])
		groups.append([fore[side], "Forearm" + side, Vector3(0.05, 0.31, 0.05), [], 0.5])
		var extra: Array = []
		for ch in fing[side]:
			extra.append(ch[0])
		groups.append([handn[side], "Hand" + side, Vector3(0.08, 0.2, 0.05), extra, 0.3])
	var mesh_of := {}
	for mi in bone_mis:
		mesh_of[(mi as MeshInstance3D).get_parent()] = mesh_of.get((mi as MeshInstance3D).get_parent(), [])
		(mesh_of[(mi as MeshInstance3D).get_parent()] as Array).append(mi)
	var first := true
	for g in groups:
		var node: Node3D = g[0]
		var part: String = g[1]
		var parts: Dictionary = _meshes.get(part, {})
		if not parts.has("bone"):
			continue
		var mi_src: MeshInstance3D = null
		for m in mesh_of.get(node, []):
			if (m as MeshInstance3D).name == part:
				mi_src = m
		var xf := node.global_transform
		var size: Vector3 = g[2]
		var off := Vector3(0, -size.y * 0.5, 0) if part.begins_with("UpperArm") or part.begins_with("Forearm") else Vector3.ZERO
		if part == "Skull":
			off = SKULL_C
		var vel := _die_dir * randf_range(0.6, 1.6) + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 1.4), randf_range(-0.8, 0.8))
		var ang := Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		var rb: RigidBody3D = Fx.debris(parts["bone"], _mats["bone"], xf, size, vel, ang, 20.0, g[4])
		if rb == null:
			continue
		# (the box the debris collides with sits on the bone, not on the joint)
		var cs := rb.get_child(0) as CollisionShape3D
		if cs:
			cs.position = off
		if mi_src:
			mi_src.visible = false
		for ex in g[3]:
			if ex == null or not is_instance_valid(ex):
				continue
			var exn := ex as Node3D
			var keep := exn.global_transform
			exn.get_parent().remove_child(exn)
			rb.add_child(exn)
			exn.global_transform = keep
		if first:
			first = false
			rb.contact_monitor = true
			rb.max_contacts_reported = 1
			rb.body_entered.connect(_on_bone_landed.bind(rb), CONNECT_ONE_SHOT)
	# embers rising from where the robe will lie
	var e := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	q.material = _mats.get("glow")
	e.mesh = q
	e.amount = 30
	e.lifetime = 1.6
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = Vector3(0.45, 0.05, 0.45)
	e.direction = Vector3.UP
	e.spread = 20.0
	e.initial_velocity_min = 0.3
	e.initial_velocity_max = 0.9
	e.gravity = Vector3(0, 0.2, 0)
	e.color = Color(LC.GREEN_CORE.r * 3.0, LC.GREEN_CORE.g * 3.0, LC.GREEN_CORE.b * 3.0)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(0.2, 1, 0.3, 0))
	e.color_ramp = g2
	e.local_coords = false
	add_child(e)
	e.global_position = Vector3(global_position.x, _heap_y + 0.1, global_position.z)
	e.emitting = true
	Fx.call_later(2.0, e, "set", ["emitting", false])


func _on_bone_landed(_other: Node, rb: RigidBody3D) -> void:
	if _bones_heard or not is_instance_valid(rb):
		return
	_bones_heard = true
	if ResourceLoader.exists("res://scripts/lich_sfx.gd"):
		var S = load("res://scripts/lich_sfx.gd")
		if S != null and S.has_method("event"):
			S.event(null, "bones", [rb.global_position])
