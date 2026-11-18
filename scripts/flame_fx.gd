extends Node3D
## THE BRAZIER's fire in the world, shared by the first-person rig and every teammate's
## avatar: the roiling jet (GPU particles on shaders/flame_particles.gdshader, drawn as
## billows by shaders/flame_draw.gdshader), the smoke shed off its back half, embers
## falling out of it, the splash where it hits a surface (and never through it), heat
## haze, its light, the ignition fireball, the guttering stop with its puff of black
## smoke, and the tier extras. Where the jet lands it also leaves burning floor patches
## (scripts/fire_patch.gd), uranium radiation pools, scorch decals and burning drips;
## every peer makes its own for every flame it sees, and only the host's copies hurt.
## Everything here is driven by the owner each frame through update(); `inten` and
## `surge` are the roar's own loudness spread over its range (FlameEnv.norm()), so the
## jet's length, width, brightness and light throb with the sound on the same frame.
## The jet is two emitters on one process shader: the long roiling billows, and a dense,
## short-lived hot core ("the rope") that runs from the nozzle out to about 3.5 m, so a
## thick stream shows coming out of the gun even seen from right behind it.

const FirePatch = preload("res://scripts/fire_patch.gd")
const Radiation = preload("res://scripts/radiation.gd")

## Colours per ammo tier (LEAD..SILVER burn as plain fire). After mushroom.gd's tc():
## gold (l*1.7, l*1.05, l*0.15), blue-white (l*1.15, l*1.25, l*1.5), green (l*0.45, l*1.6, l*0.5).
const FLAME_PALETTES := {
	"": {"core": Color(3.0, 2.3, 1.2), "mid": Color(2.4, 0.9, 0.2), "outer": Color(0.9, 0.25, 0.05),
		"smoke": Color(0.08, 0.07, 0.06, 0.6), "light": Color(1.0, 0.55, 0.2), "ember": Color(2.0, 1.0, 0.3),
		"pilot": Color(0.5, 0.7, 2.0), "tip": Color(1.6, 0.6, 0.15)},
	"GOLD": {"core": Color(3.2, 2.6, 0.9), "mid": Color(2.6, 1.6, 0.25), "outer": Color(1.2, 0.65, 0.08),
		"smoke": Color(0.09, 0.08, 0.05, 0.6), "light": Color(1.0, 0.8, 0.25), "ember": Color(1.9, 1.3, 0.3),
		"pilot": Color(1.6, 1.2, 0.3), "tip": Color(1.9, 1.3, 0.3)},
	"DIAMOND": {"core": Color(2.6, 2.9, 3.4), "mid": Color(1.3, 1.6, 2.4), "outer": Color(0.35, 0.5, 1.1),
		"smoke": Color(0.07, 0.075, 0.09, 0.6), "light": Color(0.75, 0.85, 1.0), "ember": Color(2.0, 2.05, 2.2),
		"pilot": Color(0.9, 1.2, 2.4), "tip": Color(1.6, 1.8, 2.4)},
	"URANIUM": {"core": Color(1.4, 3.0, 1.2), "mid": Color(0.45, 1.9, 0.5), "outer": Color(0.12, 0.7, 0.15),
		"smoke": Color(0.05, 0.09, 0.05, 0.6), "light": Color(0.35, 1.0, 0.4), "ember": Color(0.4, 1.9, 0.5),
		"pilot": Color(0.4, 2.0, 0.6), "tip": Color(0.5, 2.2, 0.6)},
}
## The ammo tiers' own colours (weapon_rig.gd TIERS), for the sparks where the jet lands.
const TIER_COL := [Color(0.42, 0.42, 0.45), Color(0.85, 0.45, 0.22), Color(0.62, 0.66, 0.72), Color(0.9, 0.92, 0.96),
	Color(1.0, 0.76, 0.18), Color(0.75, 0.97, 1.0), Color(0.25, 1.4, 0.3)]
const MAX_PATCHES := 6
const MAX_POOLS := 3

static var noise_tex: NoiseTexture2D
static var _draw_mats := {}          # palette key -> ShaderMaterial (the billows; shared)
static var _proc_shader: Shader


static func palette_key(t: int) -> String:
	match t:
		4:
			return "GOLD"
		5:
			return "DIAMOND"
		6:
			return "URANIUM"
	return ""


static func palette(t: int) -> Dictionary:
	return FLAME_PALETTES[palette_key(t)]


## The billow material for a tier's palette (also used by the patches and burning zombies).
static func draw_mat(t: int) -> ShaderMaterial:
	var key := palette_key(t)
	if _draw_mats.has(key):
		return _draw_mats[key]
	if noise_tex == null:
		noise_tex = NoiseTexture2D.new()
		noise_tex.width = 128
		noise_tex.height = 128
		noise_tex.seamless = true
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.035
		fn.fractal_octaves = 3
		fn.seed = 7
		noise_tex.noise = fn
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flame_draw.gdshader")
	var p: Dictionary = FLAME_PALETTES[key]
	m.set_shader_parameter("core", _v3(p["core"]))
	m.set_shader_parameter("mid", _v3(p["mid"]))
	m.set_shader_parameter("outer", _v3(p["outer"]))
	m.set_shader_parameter("noise_tex", noise_tex)
	_draw_mats[key] = m
	return m


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


var third := false
var tier := 0
var pal: Dictionary = FLAME_PALETTES[""]
var source := "player"          # who the patches and pools credit (host copies only hurt)
var on := false
var jet: GPUParticles3D
var jet_mat: ShaderMaterial
var core: GPUParticles3D           # the hot core of the stream, nozzle to ~3.5 m
var core_mat: ShaderMaterial
var _own_mats := {}                # tier -> [jet billows, core]: this fire's own copies (its brightness throbs alone)
var _bright := 1.0
var smoke: GPUParticles3D
var smoke_pm: ParticleProcessMaterial
var smoke_grad: Gradient
var embers: GPUParticles3D
var ember_draw: StandardMaterial3D
var splash: GPUParticles3D
var burst_p: GPUParticles3D
var puff: GPUParticles3D
var haze: Array = []
var light_main: OmniLight3D
var light_end: OmniLight3D
var _prev_origin := Vector3.INF
var _t := 0.0
var _glit_t := 0.0
var _spark_t := 0.0
var _patch_t := 0.0
var _scorch_t := 0.0
var _pool_t := 0.0
var _pool_acc := 0.0
var _drip_t := 0.0
var _last_scorch := Vector3.INF
var patches: Array = []
var pools: Array = []
var end_point := Vector3.ZERO
var _warming := false


func setup(third_person: bool) -> void:
	third = third_person
	top_level = true
	if _proc_shader == null:
		_proc_shader = load("res://shaders/flame_particles.gdshader")
	# the jet
	jet = GPUParticles3D.new()
	jet_mat = ShaderMaterial.new()
	jet_mat.shader = _proc_shader
	jet.process_material = jet_mat
	jet.amount = 120 if third else 220
	jet.lifetime = 0.85
	jet_mat.set_shader_parameter("life_s", jet.lifetime)
	jet.fixed_fps = 0
	jet.interpolate = false
	jet.local_coords = false
	jet.emitting = false
	jet.visibility_aabb = AABB(Vector3(-14, -14, -14), Vector3(28, 28, 28))
	jet.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	jet.draw_pass_1 = q
	add_child(jet)
	jet_mat.set_shader_parameter("size0", 0.34)
	jet_mat.set_shader_parameter("size1", 1.6)
	jet_mat.set_shader_parameter("spread", 0.085)
	jet_mat.set_shader_parameter("turb_strength", 1.9)
	jet_mat.set_shader_parameter("lift", 0.45)
	# the hot core: short-lived, dense, narrow, barely boiling
	core = GPUParticles3D.new()
	core_mat = ShaderMaterial.new()
	core_mat.shader = _proc_shader
	core.process_material = core_mat
	core.amount = 60 if third else 130
	core.lifetime = 0.2
	core_mat.set_shader_parameter("life_s", core.lifetime)
	core_mat.set_shader_parameter("spread", 0.035)
	core_mat.set_shader_parameter("size0", 0.2)
	core_mat.set_shader_parameter("size1", 0.55)
	core_mat.set_shader_parameter("turb_strength", 0.5)
	core_mat.set_shader_parameter("lift", 0.0)
	core_mat.set_shader_parameter("drag", 0.6)
	core.fixed_fps = 0
	core.interpolate = false
	core.local_coords = false
	core.emitting = false
	core.visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))
	core.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.draw_pass_1 = q
	add_child(core)
	# smoke off the back half and the splash
	smoke = GPUParticles3D.new()
	smoke_pm = ParticleProcessMaterial.new()
	smoke_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	smoke_pm.emission_box_extents = Vector3(0.35, 0.3, 1.5)
	smoke_pm.direction = Vector3(0, 0.6, -1)
	smoke_pm.spread = 35.0
	smoke_pm.initial_velocity_min = 0.6
	smoke_pm.initial_velocity_max = 2.2
	smoke_pm.gravity = Vector3(0, 0.9, 0)
	smoke_pm.damping_min = 0.4
	smoke_pm.damping_max = 1.0
	smoke_pm.turbulence_enabled = true
	smoke_pm.turbulence_noise_strength = 0.6
	smoke_pm.turbulence_noise_scale = 3.0
	smoke_pm.scale_min = 0.6
	smoke_pm.scale_max = 1.1
	smoke_pm.angle_min = 0.0
	smoke_pm.angle_max = 360.0
	smoke_pm.scale_curve = _curve_tex([Vector2(0, 0.5), Vector2(1, 2.4)])
	smoke_grad = Gradient.new()
	smoke_grad.set_color(0, Color(1, 1, 1, 0))
	smoke_grad.add_point(0.15, Color(1, 1, 1, 1))
	smoke_grad.set_color(smoke_grad.get_point_count() - 1, Color(1, 1, 1, 0))
	var sgt := GradientTexture1D.new()
	sgt.gradient = smoke_grad
	smoke_pm.color_ramp = sgt
	smoke.process_material = smoke_pm
	smoke.amount = 36 if third else 60
	smoke.lifetime = 1.6
	smoke.local_coords = false
	smoke.emitting = false
	smoke.visibility_aabb = AABB(Vector3(-10, -6, -10), Vector3(20, 14, 20))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.draw_pass_1 = _quad(0.9, _alpha_mat())
	var smk: StandardMaterial3D = smoke.draw_pass_1.surface_get_material(0)
	smk.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA     # (no wall of smoke in your face)
	smk.distance_fade_min_distance = 0.8
	smk.distance_fade_max_distance = 2.6
	add_child(smoke)
	# embers falling out of the jet
	embers = GPUParticles3D.new()
	var epm := ParticleProcessMaterial.new()
	epm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	epm.emission_box_extents = Vector3(0.3, 0.3, 3.0)
	epm.direction = Vector3(0, 0.4, -1)
	epm.spread = 45.0
	epm.initial_velocity_min = 1.5
	epm.initial_velocity_max = 6.0
	epm.gravity = Vector3(0, -4.0, 0)
	epm.damping_min = 0.5
	epm.damping_max = 1.5
	epm.scale_min = 0.5
	epm.scale_max = 1.3
	epm.scale_curve = _curve_tex([Vector2(0, 1.0), Vector2(1, 0.2)])
	embers.process_material = epm
	embers.amount = 24 if third else 40
	embers.lifetime = 1.0
	embers.local_coords = false
	embers.emitting = false
	embers.visibility_aabb = AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ember_draw = _add_mat()
	embers.draw_pass_1 = _quad(0.05, ember_draw)
	add_child(embers)
	# the splash: a ring of fire spreading out along the surface it hits
	splash = GPUParticles3D.new()
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	spm.emission_ring_axis = Vector3(0, 1, 0)
	spm.emission_ring_radius = 0.3
	spm.emission_ring_inner_radius = 0.0
	spm.emission_ring_height = 0.05
	spm.direction = Vector3(0, 1, 0)
	spm.spread = 60.0
	spm.initial_velocity_min = 0.3
	spm.initial_velocity_max = 1.2
	spm.radial_velocity_min = 2.2
	spm.radial_velocity_max = 4.2
	spm.damping_min = 1.5
	spm.damping_max = 3.0
	spm.gravity = Vector3(0, 1.2, 0)
	spm.angle_min = 0.0
	spm.angle_max = 360.0
	spm.scale_min = 0.7
	spm.scale_max = 1.2
	spm.scale_curve = _curve_tex([Vector2(0, 0.5), Vector2(1, 1.9)])
	splash.process_material = spm
	splash.amount = 20 if third else 32
	splash.lifetime = 0.5
	splash.local_coords = false
	splash.emitting = false
	splash.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.draw_pass_1 = _quad(0.45, null)
	add_child(splash)
	# the ignition fireball
	burst_p = GPUParticles3D.new()
	var bpm := ParticleProcessMaterial.new()
	bpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	bpm.emission_sphere_radius = 0.12
	bpm.direction = Vector3(0, 0, -1)
	bpm.spread = 38.0
	bpm.initial_velocity_min = 3.0
	bpm.initial_velocity_max = 10.0
	bpm.damping_min = 5.0
	bpm.damping_max = 9.0
	bpm.gravity = Vector3(0, 2.0, 0)
	bpm.angle_min = 0.0
	bpm.angle_max = 360.0
	bpm.scale_min = 0.7
	bpm.scale_max = 1.3
	bpm.scale_curve = _curve_tex([Vector2(0, 0.4), Vector2(0.35, 1.4), Vector2(1, 2.0)])
	burst_p.process_material = bpm
	burst_p.amount = 28 if third else 44
	burst_p.lifetime = 0.55
	burst_p.one_shot = true
	burst_p.explosiveness = 0.92
	burst_p.local_coords = false
	burst_p.emitting = false
	burst_p.visibility_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	burst_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst_p.draw_pass_1 = _quad(0.5, null)
	add_child(burst_p)
	# the stop: a puff of black smoke
	puff = GPUParticles3D.new()
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	ppm.emission_sphere_radius = 0.1
	ppm.direction = Vector3(0, 0.5, -1)
	ppm.spread = 30.0
	ppm.initial_velocity_min = 0.6
	ppm.initial_velocity_max = 2.4
	ppm.damping_min = 1.0
	ppm.damping_max = 2.0
	ppm.gravity = Vector3(0, 0.8, 0)
	ppm.angle_min = 0.0
	ppm.angle_max = 360.0
	ppm.scale_curve = _curve_tex([Vector2(0, 0.35), Vector2(1, 2.2)])
	var pg := Gradient.new()
	pg.set_color(0, Color(0.05, 0.045, 0.04, 0.0))
	pg.add_point(0.1, Color(0.05, 0.045, 0.04, 0.85))
	pg.set_color(pg.get_point_count() - 1, Color(0.06, 0.055, 0.05, 0.0))
	var pgt := GradientTexture1D.new()
	pgt.gradient = pg
	ppm.color_ramp = pgt
	puff.process_material = ppm
	puff.amount = 16
	puff.lifetime = 1.7
	puff.one_shot = true
	puff.explosiveness = 0.7
	puff.local_coords = false
	puff.emitting = false
	puff.visibility_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.draw_pass_1 = _quad(0.6, _alpha_mat())
	add_child(puff)
	# heat haze over the first metres
	if false:     # (the screen-reading haze overwrote the fire drawn behind it: no haze over the jet)
		for k in 2:
			var h := MeshInstance3D.new()
			var hq := QuadMesh.new()
			hq.size = Vector2(1, 1)
			h.mesh = hq
			var hm := ShaderMaterial.new()
			hm.shader = load("res://shaders/heat_haze.gdshader")
			hm.set_shader_parameter("heat", 0.9)
			h.material_override = hm
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h.visible = false
			add_child(h)
			haze.append(h)
	# the light
	light_main = OmniLight3D.new()
	light_main.omni_range = 12.0 if third else 14.0
	light_main.omni_attenuation = 0.9
	light_main.shadow_enabled = not third
	light_main.shadow_caster_mask = 0xFFFFF & ~preload("res://scripts/enemy.gd").VIS_LAYER     # (the walls throw its shadows, the burning crowd doesn't: it was redrawn every frame)
	light_main.light_volumetric_fog_energy = 0.15
	light_main.visible = false
	add_child(light_main)
	if not third:
		light_end = OmniLight3D.new()
		light_end.omni_range = 6.0
		light_end.light_energy = 1.8
		light_end.light_volumetric_fog_energy = 0.1
		light_end.visible = false
		add_child(light_end)
	set_palette(0)


func _quad(sz: float, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	if mat != null:
		q.material = mat
	return q


func _alpha_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Art.tex["soft"]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _add_mat() -> StandardMaterial3D:
	var m := _alpha_mat()
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	return m


static func _curve_tex(pts: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 4.0
	for p in pts:
		c.add_point(p)
	var ct := CurveTexture.new()
	ct.curve = c
	return ct


## This fire's own copies of a tier's billow material (the jet and its core): their
## brightness follows this fire's roar, not another one's.
func _own(t: int) -> Array:
	if not _own_mats.has(t):
		var jm := draw_mat(t).duplicate() as ShaderMaterial
		var cm := draw_mat(t).duplicate() as ShaderMaterial
		jm.set_shader_parameter("gain", 0.031)
		cm.set_shader_parameter("col_life", 0.7)        # the core stays yellow to orange
		cm.set_shader_parameter("gain", 0.024)
		_own_mats[t] = [jm, cm]
	return _own_mats[t]


func _set_bright(b: float) -> void:
	_bright = b
	var om: Array = _own(tier)
	(om[0] as ShaderMaterial).set_shader_parameter("bright", b)
	(om[1] as ShaderMaterial).set_shader_parameter("bright", b)


func set_palette(t: int) -> void:
	tier = t
	pal = palette(t)
	var dm := draw_mat(t)
	var om: Array = _own(t)
	jet.material_override = om[0]
	core.material_override = om[1]
	splash.material_override = dm
	burst_p.material_override = dm
	var sc: Color = pal["smoke"]
	(smoke.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(sc.r * 1.5, sc.g * 1.5, sc.b * 1.5, sc.a)
	ember_draw.albedo_color = pal["ember"]
	light_main.light_color = pal["light"]
	if light_end:
		light_end.light_color = pal["light"]


## The ignition: a fireball blooming out of the nozzle and a flash.
func burst(pos: Vector3, dir: Vector3) -> void:
	_face(burst_p, pos, dir)
	burst_p.restart()
	burst_p.emitting = true
	if _warming:
		return
	Fx.flash_light(pos + dir * 0.8, pal["light"], 9.0 if not third else 6.0, 16.0, 0.16, false)
	Fx.particles(pos, dir, pal["ember"], 14, 9.0, 30.0, 0.35, 0.05, -5.0, true)


## The stream cut: what's in flight burns out; a puff of black smoke.
func stop() -> void:
	if not on:
		return
	on = false
	core.emitting = false
	splash.emitting = false
	smoke.emitting = false
	embers.emitting = false
	for h in haze:
		(h as MeshInstance3D).visible = false
	if light_end:
		light_end.visible = false


## The sputtering after a stop (owner calls it each frame while the stop sound plays,
## `v` = its loudness): short, drooping licks of fire and the light guttering.
func gutter(from: Vector3, dir: Vector3, v: float, delta: float, base_vel: Vector3 = Vector3.ZERO) -> void:
	_t += delta
	core.emitting = false
	if v <= 0.03:
		if jet.emitting:
			jet.emitting = false
		light_main.visible = false
		return
	_set_bright(0.45 + 0.6 * v)          # (guttering: weaker licks, not a second stream)
	_jet_uniforms(from, dir, 0.18 + 0.55 * v, 0.45 + 0.35 * v, base_vel, delta, 99.0, false, Vector3.ZERO, Vector3.UP)
	jet_mat.set_shader_parameter("droop", 7.0 * (1.0 - v))
	jet.amount_ratio = clampf(v * 0.9, 0.05, 1.0)
	jet.emitting = true
	light_main.visible = true
	light_main.global_position = from + dir * 0.8
	light_main.light_energy = 6.0 * v * randf_range(0.6, 1.2)


func puff_smoke(pos: Vector3, dir: Vector3) -> void:
	_face(puff, pos, dir)
	puff.restart()
	puff.emitting = true


func _face(n: Node3D, pos: Vector3, dir: Vector3) -> void:
	var d := dir.normalized()
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	n.global_transform = Transform3D(Basis.looking_at(d, up), pos)


func _jet_uniforms(from: Vector3, dir: Vector3, inten: float, width: float, base_vel: Vector3, delta: float, max_d: float, hit: bool, hit_point: Vector3, hit_normal: Vector3) -> void:
	if _prev_origin == Vector3.INF or _prev_origin.distance_to(from) > 1.5:
		_prev_origin = from
	jet.global_position = from
	core.global_position = from
	for pm in [jet_mat, core_mat]:
		var m := pm as ShaderMaterial
		m.set_shader_parameter("now", fmod(Time.get_ticks_usec() / 1000000.0, 2000.0))
		m.set_shader_parameter("origin", from)
		m.set_shader_parameter("origin_prev", _prev_origin)
		m.set_shader_parameter("dir", dir)
		m.set_shader_parameter("base_vel", base_vel)
		m.set_shader_parameter("intensity", inten)
		m.set_shader_parameter("width", width)
		m.set_shader_parameter("frame_dt", clampf(delta, 0.0, 0.05))
		m.set_shader_parameter("max_dist", max_d)
		m.set_shader_parameter("droop", 0.0)
		m.set_shader_parameter("clip_on", 1.0 if hit else 0.0)
		if hit:
			m.set_shader_parameter("clip_plane", Vector4(hit_normal.x, hit_normal.y, hit_normal.z, hit_normal.dot(hit_point)))
			m.set_shader_parameter("clip_point", hit_point)
	_prev_origin = from


## Every frame while firing. `reach` is where the jet stops (its front, or the surface
## it hits: `hit`), `inten` 0..1 the roar's loudness over its own range (FlameEnv.norm())
## and `surge` (about -0.5..0.5) its swell above its recent mean, `base_vel` the shooter's
## velocity. The roar drives the jet's length and width (new billows), and the brightness
## of every billow already in flight and of the light, on this frame.
func update(from: Vector3, dir: Vector3, reach: float, hit: bool, hit_point: Vector3, hit_normal: Vector3, delta: float,
		inten: float = 0.5, surge: float = 0.0, base_vel: Vector3 = Vector3.ZERO) -> void:
	_t += delta
	on = true
	var sw := maxf(surge, 0.0)
	var drive := clampf(0.8 + 0.4 * inten + 0.5 * surge, 0.6, 1.45)        # the roar's swell lengthens the jet
	var width := clampf(0.82 + 0.35 * inten + 0.4 * surge, 0.7, 1.35)
	_jet_uniforms(from, dir, drive, width, base_vel * 0.9, delta, reach, hit, hit_point, hit_normal)
	jet.amount_ratio = clampf(reach / 2.5, 0.35, 1.0) if hit else 1.0     # (a surface right in front: fewer billows piling up on it)
	jet.emitting = true
	core.emitting = true
	# the whole visible flame brightens on each surge (and the near fire is never a wall of light)
	var near_k := clampf((reach - 0.3) / 3.0, 0.12, 1.0)
	if not _warming:
		_set_bright(clampf(0.45 + 0.8 * inten + 0.6 * sw, 0.4, 1.5) * randf_range(0.97, 1.03))
	end_point = from + dir * reach
	# smoke off the back half (little of it when the jet lands right in front of you), embers out of all of it
	var mid := from + dir * reach * 0.7
	_face(smoke, mid, dir)
	smoke_pm.emission_box_extents = Vector3(0.35 + 0.05 * reach, 0.3, maxf(reach * 0.2, 0.2))
	smoke.amount_ratio = clampf((reach - 0.8) / 2.5, 0.15, 1.0)
	smoke.emitting = true
	_face(embers, from + dir * reach * 0.5, dir)
	(embers.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.25, 0.25, maxf(reach * 0.45, 0.2))
	embers.emitting = true
	# the splash on the surface it hits
	splash.emitting = hit
	if hit:
		var n := hit_normal.normalized()
		var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
		splash.global_transform = Transform3D(Basis(x, n, x.cross(n)), hit_point + n * 0.12)
	# heat haze over the first metres
	for k in haze.size():
		var h: MeshInstance3D = haze[k]
		var dk := [1.1, 2.6][k] as float
		h.visible = reach > dk
		if h.visible:
			h.global_position = from + dir * dk + Vector3.UP * 0.15
			h.scale = Vector3(0.9 + 0.7 * k, 0.8 + 0.6 * k, 1.0)
	# the light throbs with the roar (dimmer when the jet lands right in front of you)
	var throb := clampf(0.45 + 1.0 * inten + 0.9 * sw, 0.35, 1.8) * randf_range(0.97, 1.03)
	light_main.visible = true
	light_main.global_position = from + dir * reach * 0.4 + Vector3.UP * 0.2
	light_main.light_energy = (3.0 if not third else 2.5) * throb * lerpf(0.12, 1.0, near_k)
	light_main.light_volumetric_fog_energy = 0.15 * near_k * near_k      # (lit fog right in your face is a wall of colour)
	if light_end:
		light_end.visible = true
		light_end.global_position = (hit_point + hit_normal * 0.4) if hit else end_point
		light_end.light_energy = 1.8 * throb * near_k * near_k
		light_end.light_volumetric_fog_energy = 0.1 * near_k * near_k
	if _warming:
		return
	_tier_extras(from, hit, hit_point, hit_normal, delta)
	_landing(hit, hit_point, hit_normal, delta)


func _tier_extras(from: Vector3, hit: bool, hit_point: Vector3, hit_normal: Vector3, delta: float) -> void:
	_glit_t -= delta
	if tier == 5 and _glit_t <= 0.0:
		_glit_t = 0.15
		Fx.glitter(from, end_point, 1.2)
		if hit:
			Fx.particles(hit_point, hit_normal, Color(2.4, 2.5, 2.8), 4, 3.0, 70.0, 0.3, 0.025, -3.0, true)
	_spark_t -= delta
	if hit and _spark_t <= 0.0:
		_spark_t = 0.1
		if tier >= 1 and tier <= 4:
			var tc: Color = TIER_COL[tier]
			Fx.particles(hit_point, hit_normal, tc * 1.5, 3, 3.0, 50.0, 0.25, 0.03, -6.0, true)
		elif tier == 6:
			Fx.particles(hit_point, hit_normal, Color(0.3, 1.6, 0.35), 5, 3.0, 50.0, 0.4, 0.04, -3.0, true)
			if light_end:
				light_end.light_color = Color(0.3, 1.0, 0.35) if randf() < 0.5 else pal["light"]


## Where the jet lands: burning patches on the floor, uranium pools, scorch and drips on walls.
func _landing(hit: bool, hit_point: Vector3, hit_normal: Vector3, delta: float) -> void:
	_patch_t -= delta
	_scorch_t -= delta
	_drip_t -= delta
	if not hit or Game.world == null:
		_pool_acc = 0.0
		return
	if hit_normal.y > 0.6:
		if _patch_t <= 0.0:
			_patch_t = 0.25
			var near: Node3D = null
			for pt in patches:
				if is_instance_valid(pt) and (pt as Node3D).global_position.distance_to(hit_point) < 1.0:
					near = pt
			if near != null:
				near.refresh()
			else:
				patches = patches.filter(func(x): return is_instance_valid(x))
				while patches.size() >= MAX_PATCHES:
					var old = patches.pop_front()
					if is_instance_valid(old):
						old.queue_free()
				var fp := FirePatch.new()
				fp.tier = tier
				fp.source = source
				Game.world.add_child(fp)
				fp.global_position = hit_point + Vector3.UP * 0.02
				patches.append(fp)
				Fx.decal(hit_point, hit_normal, "scorch", randf_range(0.9, 1.4))
		if tier == 6:
			_pool_acc += delta
			if _pool_acc >= 1.0:
				_pool_acc -= 1.0
				pools = pools.filter(func(x): return is_instance_valid(x))
				while pools.size() >= MAX_POOLS:
					var oldp = pools.pop_front()
					if is_instance_valid(oldp):
						oldp.queue_free()
				var rp := Radiation.new()
				rp.radius = 2.0
				rp.life = 6.0
				rp.dps = 30.0
				rp.quiet = true
				rp.source = source
				Game.world.add_child(rp)
				rp.global_position = hit_point
				pools.append(rp)
	else:
		_pool_acc = 0.0
		if _scorch_t <= 0.0:
			_scorch_t = 0.3
			if _last_scorch.distance_to(hit_point) > 0.5:      # (one scorch per spot: the decals are shared with the blood)
				_last_scorch = hit_point
				Fx.decal(hit_point, hit_normal, "scorch", randf_range(0.6, 0.9))
		if _drip_t <= 0.0:
			_drip_t = 0.12
			Fx.particles(hit_point + hit_normal * 0.15 + Vector3.DOWN * 0.2, Vector3.DOWN, pal["ember"], 3, 1.0, 25.0, 0.7, 0.07, -7.0, true)


## Hide everything at once (the owner went away, a pause): nothing lingers.
func kill() -> void:
	on = false
	for p in [jet, core, smoke, embers, splash]:
		(p as GPUParticles3D).emitting = false
	light_main.visible = false
	if light_end:
		light_end.visible = false
	for h in haze:
		(h as MeshInstance3D).visible = false


## Draw every part once (invisibly) so its pipelines compile while the level loads,
## not on the first ignition.
func prewarm(at: Vector3, dir: Vector3) -> void:
	_warming = true
	draw_mat(tier).set_shader_parameter("bright", 0.0)
	_set_bright(0.0)
	for gp in [smoke, puff, embers]:
		var sm: StandardMaterial3D = (gp as GPUParticles3D).draw_pass_1.surface_get_material(0)
		sm.set_meta("warm_a", sm.albedo_color.a)
		sm.albedo_color.a = 0.0
	update(at, dir, 3.0, true, at + dir * 3.0, -dir, 0.016)
	burst(at, dir)
	puff_smoke(at, dir)
	light_main.visible = false
	if light_end:
		light_end.visible = false
	var fp := FirePatch.new()
	fp.tier = tier
	fp.source = ""
	fp.harmless = true
	fp.life = 0.2
	Game.world.add_child(fp)
	fp.global_position = at + dir * 2.0


func end_prewarm() -> void:
	if not _warming:
		return
	_warming = false
	kill()
	burst_p.emitting = false
	puff.emitting = false
	# what the warm-up emitted lives on unseen until it has died out (1.8 s: the puff's life), then it all shows again
	get_tree().create_timer(1.8).timeout.connect(_end_warm_looks)


func _end_warm_looks() -> void:
	draw_mat(tier).set_shader_parameter("bright", 1.0)
	if not on:
		_set_bright(1.0)
	for gp in [smoke, puff, embers]:
		var sm: StandardMaterial3D = (gp as GPUParticles3D).draw_pass_1.surface_get_material(0)
		sm.albedo_color.a = float(sm.get_meta("warm_a", 1.0))
