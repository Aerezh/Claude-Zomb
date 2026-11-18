extends Node3D
## LESSER: the effects of the Lich's raised dead, on every peer.
##   precrack(pos, rise_in)  the summon event (lich.gd on_event "summon"): the ground at a rise
##                           spot cracks open in a glowing green star-crack from PRECRACK_AT
##                           (a decal growing 0.2 -> 1.4 m, its own flickering light, embers),
##                           until the lesser breaks out at rise_in (s after the summon's start);
##                           then it cools to a dark scar and fades.
##   burst(pos)              a lesser breaks out (enemy.gd, the first rising frame, host and
##                           puppet): a green fire column bursting 2.5 m up, flames round its
##                           feet while it claws out, dirt and stone chunks, a green flash, the
##                           rise sound.
##   prewarm()               load and build its resources ahead (else on the first use: ~10 ms)
##   collapse_puff(e)        its Lich is dead (enemy.gd _die with LESSER_UNBOUND): green fire
##                           puffs out of its eyes and mouth (0.4 s), the unbind sound.
## Uses the Lich's fire shader and flame flipbook (MODEL's files) when they are there, a plain
## additive green otherwise. Nothing here touches the zombies' shared meshes or materials.

const LC = preload("res://scripts/lich_const.gd")
const ZMesh = preload("res://scripts/zmesh.gd")
const SELF_PATH := "res://scripts/lich_rise_fx.gd"
const FIRE_SH := "res://shaders/lich_fire.gdshader"
const NOISE := "res://assets/lich/lich_noise.png"
const FLAME := "res://assets/lich/lich_fire.png"
const SFX_PATH := "res://scripts/lich_sfx.gd"
const CRACK_ALB := "res://assets/lesser/crack_albedo.png"
const CRACK_EM := "res://assets/lesser/crack_emission.png"
const MASK := 1 | 8          # Game.L_WORLD | Game.L_BUILD
const CRACK_LIFE := 6.0      # the scar's fade after the rise
const BURST_LEN := 1.1

static var _self: Script = null
static var _ready_res := false
static var _crack_alb: Texture2D
static var _crack_em: Texture2D
static var _col_mesh: ArrayMesh
static var _col_mat: Material
static var _flame_mat: Material
static var _ember_mat: StandardMaterial3D
static var _sfx: Script = null
static var _sfx_checked := false
static var _ramp: Gradient
static var _ramp_puff: Gradient
static var _scale_curve: Curve
static var LOG := OS.has_environment("GP_LICH")

var kind := ""
var t := 0.0
var rise_in := 1.0
var seed_f := 0.0
var decal: Decal
var light: OmniLight3D
var col: MeshInstance3D
var flames: CPUParticles3D
var embers: CPUParticles3D


# ================================================================ API (static)

## Loads and builds everything once (about 10 ms). Called on the first precrack or burst if
## nobody called it earlier; the Lich's entrance is a good moment (lich.gd attach).
static func prewarm() -> void:
	_init_res()


## --- lich (PERF): the files prewarm() loads (waves.gd loads them on a thread ahead of it)
static func prewarm_paths() -> Array:
	return [FIRE_SH, NOISE, FLAME, CRACK_ALB, CRACK_EM]


static func precrack(pos: Vector3, rise_in_s: float) -> void:
	var n = _make("crack", pos)
	if n == null:
		return
	n.rise_in = maxf(rise_in_s, LC.PRECRACK_AT + 0.1)
	n._build_crack()


static func burst(pos: Vector3) -> void:
	var n = _make("burst", pos)
	if n == null:
		return
	n._build_burst()
	var p: Vector3 = n.global_position
	# earth and stone thrown up round it
	Fx.particles(p + Vector3.UP * 0.1, Vector3.UP, Color(0.22, 0.18, 0.13), 18, 5.0, 38.0, 1.1, 0.09, -13.0)
	Fx.particles(p + Vector3.UP * 0.15, Vector3.UP, Color(0.3, 0.29, 0.27), 8, 5.5, 30.0, 1.3, 0.16, -15.0)
	Fx.flash_light(p + Vector3.UP * 1.1, LC.GREEN, 4.0, 6.5, 0.45)
	_sound("rise", [p])
	if LOG:
		print("LESSER rise t=%.2f pos=(%.1f,%.1f,%.1f)" % [Time.get_ticks_msec() / 1000.0, p.x, p.y, p.z])


static func collapse_puff(e: Node3D) -> void:
	if e == null or not is_instance_valid(e) or Game.world == null:
		return
	var pts: Array = []
	var head: Node3D = e.pivots.get("head") if "pivots" in e else null
	var sc: float = float(e.get("s")) if e.get("s") != null else 1.0
	if head != null and is_instance_valid(head):
		var meta: Dictionary = ZMesh.load_type("walker").get("meta", {})
		var hr := ZMesh.pivot_rest(meta, "head") if meta.has("pivots") else Vector3(0, 1.70, -0.046)
		for ey in meta.get("eyes", [[-0.031, 1.743, -0.136], [0.031, 1.743, -0.136]]):
			pts.append(head.global_transform * ((Vector3(ey[0], ey[1], ey[2]) - hr) * sc))
		var mo: Array = meta.get("mouth", [0.0, 1.71, -0.064])
		pts.append(head.global_transform * ((Vector3(mo[0], mo[1] - 0.02, -0.13) - hr) * sc))
	else:
		pts.append(e.global_position + Vector3.UP * 1.7)
	var fwd: Vector3 = -(head.global_basis.z if head != null else e.global_basis.z)
	var n = _make("puff", pts[0], false)
	if n == null:
		return
	for i in pts.size():
		var p: CPUParticles3D = _flame_emitter(10 if i < 2 else 14, 0.45, 0.07 if i < 2 else 0.1)
		n.add_child(p)
		p.global_position = pts[i]
		p.direction = (fwd + Vector3.UP * 0.8).normalized()
		p.spread = 22.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 1.4
		p.gravity = Vector3(0, 1.6, 0)
		p.color_ramp = _ramp_puff
		p.one_shot = true
		p.explosiveness = 0.35
		p.emitting = true
	Fx.flash_light(pts[0] + fwd * 0.1, LC.GREEN, 1.6, 2.6, 0.4)
	_sound("unbind", [pts[0]])


# ================================================================ internals

static func _make(k: String, pos: Vector3, to_floor: bool = true) -> Node3D:
	if Game.world == null or not is_instance_valid(Game.world):
		return null
	_init_res()
	if _self == null:
		_self = load(SELF_PATH)
	var n = _self.new()
	n.kind = k
	n.seed_f = randf() * 100.0
	Game.world.add_child(n)
	var p := pos
	if to_floor:
		var hit := Game.raycast(pos + Vector3.UP * 1.2, pos + Vector3.DOWN * 2.5, MASK)
		if not hit.is_empty():
			p = hit.position
	n.global_position = p
	return n


static func _sound(kind_s: String, data: Array) -> void:
	if not _sfx_checked:
		_sfx_checked = true
		if ResourceLoader.exists(SFX_PATH):
			var s = load(SFX_PATH)
			if s is Script and (s as Script).can_instantiate():
				for m in (s as Script).get_script_method_list():
					if m["name"] == "event":
						_sfx = s
	if _sfx != null:
		_sfx.call("event", null, kind_s, data)


static func _init_res() -> void:
	if _ready_res:
		return
	_ready_res = true
	var t0 := Time.get_ticks_usec()
	_make_crack_tex()
	var t1 := Time.get_ticks_usec()
	_make_column()
	var t2 := Time.get_ticks_usec()
	var flame_tex: Texture2D = load(FLAME) if ResourceLoader.exists(FLAME) else null
	if LOG:
		print("LESSER fx init: crack %.1f column %.1f flame %.1f ms" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.disable_fog = true
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if flame_tex != null:
		fm.albedo_texture = flame_tex
		fm.particles_anim_h_frames = 4
		fm.particles_anim_v_frames = 4
		fm.particles_anim_loop = true
	else:
		fm.albedo_texture = Art.tex.get("soft")
	_flame_mat = fm
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.vertex_color_use_as_albedo = true
	em.albedo_texture = Art.tex.get("soft")
	em.disable_fog = true
	em.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_ember_mat = em
	_ramp = Gradient.new()
	_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	_ramp.colors = PackedColorArray([Color(LC.GREEN_CORE, 0.95), Color(LC.GREEN, 0.85), Color(LC.GREEN_DARK, 0.45), Color(LC.GREEN_DARK, 0.0)])
	_ramp_puff = Gradient.new()
	_ramp_puff.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_ramp_puff.colors = PackedColorArray([Color(LC.GREEN_CORE, 1.0), Color(LC.GREEN, 0.7), Color(LC.GREEN_DARK, 0.0)])
	_scale_curve = Curve.new()
	_scale_curve.add_point(Vector2(0.0, 0.55))
	_scale_curve.add_point(Vector2(0.3, 1.0))
	_scale_curve.add_point(Vector2(1.0, 0.25))
	if LOG:
		print("LESSER fx init %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


## The star-crack (tools/lesser_crack.py -> assets/lesser/): albedo (dark split earth, a
## scorched halo) and emission (the green glow in the cracks, brightest at the heart).
static func _make_crack_tex() -> void:
	_crack_alb = load(CRACK_ALB) if ResourceLoader.exists(CRACK_ALB) else Art.tex.get("crack")
	_crack_em = load(CRACK_EM) if ResourceLoader.exists(CRACK_EM) else null


## The fire column: an open, tapering tube (u round it, v = 0 at the base .. 1 at the top).
static func _make_column() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var rows := 5
	for rr in rows:
		for sg in segs:
			for tri in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := float(sg + tri[0]) / segs
				var v := float(rr + tri[1]) / rows
				var rad := lerpf(1.0, 0.45, v) * (1.0 + 0.12 * sin(u * TAU * 3.0 + v * 4.0))
				var a := u * TAU
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3(cos(a), 0.0, sin(a)))
				st.add_vertex(Vector3(cos(a) * rad, v, sin(a) * rad))
	_col_mesh = st.commit()
	if ResourceLoader.exists(FIRE_SH):
		var m := ShaderMaterial.new()
		m.shader = load(FIRE_SH)
		if ResourceLoader.exists(NOISE):
			m.set_shader_parameter("noise_tex", load(NOISE))
		m.set_shader_parameter("col_dark", LC.GREEN_DARK)
		m.set_shader_parameter("col_mid", LC.GREEN)
		m.set_shader_parameter("col_core", LC.GREEN_CORE)
		m.set_shader_parameter("energy", 1.6)
		m.set_shader_parameter("scale_u", 2.0)
		m.set_shader_parameter("speed", 3.4)
		m.set_shader_parameter("rim_fade", 0.6)
		_col_mat = m
	else:
		var f := StandardMaterial3D.new()
		f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		f.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		f.cull_mode = BaseMaterial3D.CULL_DISABLED
		f.albedo_color = Color(LC.GREEN, 0.5)
		f.disable_fog = true
		_col_mat = f


static func _flame_emitter(amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _flame_mat
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.color_ramp = _ramp
	p.scale_amount_curve = _scale_curve
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.set_param_min(CPUParticles3D.PARAM_ANIM_OFFSET, 0.0)
	p.set_param_max(CPUParticles3D.PARAM_ANIM_OFFSET, 1.0)
	p.set_param_min(CPUParticles3D.PARAM_ANIM_SPEED, 1.0)
	p.set_param_max(CPUParticles3D.PARAM_ANIM_SPEED, 1.6)
	p.angle_min = -30.0
	p.angle_max = 30.0
	return p


func _build_crack() -> void:
	decal = Decal.new()
	decal.texture_albedo = _crack_alb
	decal.texture_emission = _crack_em
	decal.emission_energy = 0.0
	decal.size = Vector3(0.2, 0.6, 0.2)
	decal.upper_fade = 0.3
	decal.lower_fade = 0.3
	decal.cull_mask = 1
	decal.modulate = Color(1, 1, 1, 0)
	add_child(decal)
	decal.rotation.y = randf() * TAU
	light = OmniLight3D.new()
	light.light_color = LC.GREEN
	light.light_energy = 0.0
	light.omni_range = 3.0
	light.shadow_enabled = false
	add_child(light)
	light.position = Vector3.UP * 0.35
	embers = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = _ember_mat
	embers.mesh = q
	embers.amount = 12
	embers.lifetime = 0.9
	embers.local_coords = false
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.4
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.initial_velocity_min = 0.4
	embers.initial_velocity_max = 1.2
	embers.gravity = Vector3(0, 0.8, 0)
	embers.color_ramp = _ramp
	embers.emitting = false
	add_child(embers)
	embers.position = Vector3.UP * 0.05


func _build_burst() -> void:
	col = MeshInstance3D.new()
	col.mesh = _col_mesh
	col.material_override = _col_mat
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(col)
	col.scale = Vector3(0.55, 0.1, 0.55)
	# flames round its feet while it claws its way out
	flames = _flame_emitter(26, 0.55, 0.42)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flames.emission_ring_axis = Vector3.UP
	flames.emission_ring_radius = 0.42
	flames.emission_ring_inner_radius = 0.1
	flames.emission_ring_height = 0.05
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.initial_velocity_min = 1.6
	flames.initial_velocity_max = 3.4
	flames.gravity = Vector3(0, 1.5, 0)
	flames.explosiveness = 0.25
	add_child(flames)
	flames.position = Vector3.UP * 0.05
	flames.emitting = true


func _process(delta: float) -> void:
	t += delta
	match kind:
		"crack":
			_tick_crack()
		"burst":
			_tick_burst()
		"puff":
			if t > 1.0:
				queue_free()


func _flicker() -> float:
	return 0.78 + 0.14 * sin(t * 23.0 + seed_f) + 0.08 * sin(t * 51.0 + seed_f * 2.3)


func _tick_crack() -> void:
	var t0 := LC.PRECRACK_AT
	if t < t0:
		return
	if t < rise_in:
		# opening: it spreads and glows hotter until the hand comes through
		var k := clampf((t - t0) / maxf(rise_in - t0, 0.05), 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var sz := lerpf(0.2, 1.4, e)
		decal.size = Vector3(sz, 0.6, sz)
		decal.modulate = Color(1, 1, 1, minf(1.0, k * 4.0))
		decal.emission_energy = (1.0 + 3.0 * e) * _flicker()
		light.light_energy = (0.3 + 1.6 * e) * _flicker()
		light.omni_range = 2.0 + 1.5 * e
		if not embers.emitting:
			embers.emitting = true
		return
	# broken open: the glow dies, the scar cools and fades
	var a := t - rise_in
	if embers.emitting:
		embers.emitting = false
	decal.size = Vector3(1.4, 0.6, 1.4)
	decal.emission_energy = 4.0 * exp(-a * 2.2) * _flicker()
	light.light_energy = 1.9 * maxf(0.0, 1.0 - a / 0.6) * _flicker()
	decal.modulate = Color(1, 1, 1, clampf(1.0 - (a - CRACK_LIFE * 0.5) / (CRACK_LIFE * 0.5), 0.0, 1.0))
	if a > CRACK_LIFE:
		queue_free()


func _power(v: float) -> void:
	if _col_mat is ShaderMaterial:
		col.set_instance_shader_parameter("power", v)
	else:
		(_col_mat as StandardMaterial3D).albedo_color.a = 0.5 * v


func _tick_burst() -> void:
	# the column: shoots up 2.5 m in 0.12 s, roars, then thins and dies by 0.75 s
	if t < 0.12:
		var k := t / 0.12
		col.scale = Vector3(0.55 + 0.1 * k, 2.5 * (0.15 + 0.85 * k), 0.55 + 0.1 * k)
		_power(1.0)
	elif t < 0.75:
		var k := (t - 0.12) / 0.63
		col.scale = Vector3(0.65 - 0.3 * k, 2.5 + 0.4 * k, 0.65 - 0.3 * k)
		_power((1.0 - k) * (1.0 - k))
	elif col.visible:
		col.visible = false
	if t > 0.9 and flames.emitting:
		flames.emitting = false
	if t > BURST_LEN + 0.6:
		queue_free()
