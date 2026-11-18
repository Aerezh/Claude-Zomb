extends Node3D
## A big explosion (the RPG): a churning fireball, a column of fire and smoke
## that climbs and rolls out into a mushroom cap lit orange from below, a ring
## of dust and smoke racing out along the ground with a flat shockwave of light,
## embers raining down, and a smoke column left drifting for a while.

var radius := 6.5
var tier := 0          # the rocket's ammo tier: gold, diamond and uranium blasts burn their own colours
var t := 0.0
var flash: OmniLight3D
var glow: OmniLight3D
var ring: MeshInstance3D
var ring_mat: StandardMaterial3D
var stem: GPUParticles3D
var cap: GPUParticles3D
var cap2: GPUParticles3D
var linger: GPUParticles3D
var _cap_fired := false
var _mat_fire: StandardMaterial3D
var _mat_smoke: StandardMaterial3D


func _ready() -> void:
	_mat_fire = _quad_mat(true)
	_mat_smoke = _quad_mat(false)
	# the fireball: a fast, bright, churning burst that darkens into smoke
	_ps(44, 1.3, 0.95, true, _mat_fire, 1.4, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.9
		pm.direction = Vector3.UP
		pm.spread = 180.0
		pm.initial_velocity_min = 3.0
		pm.initial_velocity_max = 8.0
		pm.damping_min = 3.0
		pm.damping_max = 5.0
		pm.gravity = Vector3(0, 2.5, 0)
		pm.scale_curve = _curve(0.8, 3.6)
		pm.color_ramp = _ramp([[0.0, Color(3.0, 2.3, 1.2, 1.0)], [0.2, Color(2.4, 0.9, 0.2, 0.95)], [0.5, Color(0.9, 0.25, 0.05, 0.8)], [1.0, Color(0.12, 0.1, 0.09, 0.0)]]))
	# the stem: fire and smoke climbing fast in a narrow column
	stem = _ps(60, 2.0, 0.0, false, _mat_smoke, 1.1, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.6
		pm.direction = Vector3.UP
		pm.spread = 7.0
		pm.initial_velocity_min = 7.0
		pm.initial_velocity_max = 10.0
		pm.damping_min = 1.6
		pm.damping_max = 2.4
		pm.scale_curve = _curve(1.0, 2.6)
		pm.color_ramp = _ramp([[0.0, Color(2.6, 1.2, 0.35, 1.0)], [0.25, Color(1.1, 0.4, 0.12, 0.9)], [0.6, Color(0.1, 0.085, 0.08, 0.7)], [1.0, Color(0.06, 0.055, 0.05, 0.0)]]))
	stem.emitting = true
	# the cap: rolls out from the top of the stem (fired a moment later, from up there)
	cap = _ps(80, 3.2, 0.85, true, _mat_smoke, 1.8, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_radius = 1.4
		pm.emission_ring_inner_radius = 0.6
		pm.emission_ring_height = 0.6
		pm.direction = Vector3.UP
		pm.spread = 25.0
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.8
		pm.radial_velocity_min = 3.0
		pm.radial_velocity_max = 5.5
		pm.damping_min = 1.2
		pm.damping_max = 1.8
		pm.gravity = Vector3(0, 0.4, 0)
		pm.scale_curve = _curve(1.4, 4.2)
		pm.color_ramp = _ramp([[0.0, Color(2.2, 0.9, 0.25, 0.95)], [0.2, Color(0.75, 0.3, 0.1, 0.85)], [0.5, Color(0.1, 0.085, 0.08, 0.75)], [1.0, Color(0.05, 0.05, 0.05, 0.0)]]))
	cap.position = Vector3.UP * 6.5
	cap.emitting = false
	# a second, darker billow on top of the cap
	cap2 = _ps(40, 3.6, 0.8, true, _mat_smoke, 2.2, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 1.6
		pm.direction = Vector3.UP
		pm.spread = 60.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 2.0
		pm.radial_velocity_min = 1.0
		pm.radial_velocity_max = 2.5
		pm.damping_min = 1.0
		pm.damping_max = 1.5
		pm.scale_curve = _curve(1.6, 4.0)
		pm.color_ramp = _ramp([[0.0, Color(0.9, 0.4, 0.15, 0.8)], [0.3, Color(0.11, 0.09, 0.085, 0.75)], [1.0, Color(0.05, 0.05, 0.05, 0.0)]]))
	cap2.position = Vector3.UP * 7.6
	cap2.emitting = false
	# the ground shockwave: dust and smoke thrown out flat in a racing ring
	_ps(70, 1.6, 1.0, true, _mat_smoke, 1.3, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_radius = 0.8
		pm.emission_ring_inner_radius = 0.3
		pm.emission_ring_height = 0.1
		pm.direction = Vector3.UP
		pm.spread = 8.0
		pm.initial_velocity_min = 0.3
		pm.initial_velocity_max = 1.2
		pm.radial_velocity_min = 13.0
		pm.radial_velocity_max = 17.0
		pm.damping_min = 9.0
		pm.damping_max = 12.0
		pm.scale_curve = _curve(0.9, 3.0)
		pm.color_ramp = _ramp([[0.0, Color(0.32, 0.27, 0.22, 0.8)], [0.5, Color(0.18, 0.16, 0.14, 0.5)], [1.0, Color(0.2, 0.19, 0.18, 0.0)]]))
	# embers flung out and raining back down
	var em := _ps(46, 2.0, 0.95, true, _mat_fire, 0.14, func(pm: ParticleProcessMaterial) -> void:
		pm.direction = Vector3.UP
		pm.spread = 70.0
		pm.initial_velocity_min = 7.0
		pm.initial_velocity_max = 15.0
		pm.gravity = Vector3(0, -9.8, 0)
		pm.color_ramp = _ramp([[0.0, Color(3.0, 1.6, 0.4, 1.0)], [0.7, Color(1.6, 0.4, 0.1, 1.0)], [1.0, Color(0.4, 0.1, 0.05, 0.0)]]))
	em.position = Vector3.UP * 0.5
	# the smoke left drifting up afterwards
	linger = _ps(30, 4.5, 0.0, false, _mat_smoke, 2.4, func(pm: ParticleProcessMaterial) -> void:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 1.2
		pm.direction = Vector3.UP
		pm.spread = 15.0
		pm.initial_velocity_min = 0.8
		pm.initial_velocity_max = 1.6
		pm.gravity = Vector3(0.3, 0.3, 0.1)
		pm.scale_curve = _curve(1.2, 3.5)
		pm.color_ramp = _ramp([[0.0, Color(0.18, 0.16, 0.15, 0.0)], [0.15, Color(0.09, 0.085, 0.08, 0.45)], [1.0, Color(0.07, 0.07, 0.07, 0.0)]]))
	linger.position = Vector3.UP * 3.0
	linger.emitting = false
	# the flat shockwave of light racing out along the ground
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = Game.rings(24)
	tm.ring_segments = 8
	ring.mesh = tm
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = tc(Color(1.6, 1.1, 0.7, 0.9))
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.position = Vector3.UP * 0.25
	ring.scale = Vector3(0.5, 0.15, 0.5)
	# light: a blinding flash, then a fading orange glow that flickers
	flash = OmniLight3D.new()
	flash.light_color = tc(Color(1.0, 0.85, 0.6))
	flash.light_energy = 22.0
	flash.omni_range = radius * 4.5
	flash.shadow_enabled = true
	add_child(flash)
	flash.position = Vector3.UP * 1.5
	glow = OmniLight3D.new()
	glow.light_color = tc(Color(1.0, 0.45, 0.15))
	glow.light_energy = 6.0
	glow.omni_range = radius * 3.0
	add_child(glow)
	glow.position = Vector3.UP * 5.0


func _quad_mat(fire: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if fire:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Art.tex["soft"]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


func _curve(a: float, b: float) -> CurveTexture:
	var c := Curve.new()
	c.max_value = maxf(a, b)
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(1, b))
	var ct := CurveTexture.new()
	ct.curve = c
	return ct


## The blast's colours by tier: fire becomes rich gold, a brilliant blue-white,
## or a sickly radioactive green; the smoke keeps its grey with a hint of it.
func tc(c: Color) -> Color:
	if tier < 4:
		return c
	var lum := c.r * 0.45 + c.g * 0.4 + c.b * 0.15
	var hot := clampf((lum - 0.25) / 0.6, 0.0, 1.0)       # how much this is fire rather than smoke
	var to: Color
	match tier:
		4:
			to = Color(lum * 1.7, lum * 1.05, lum * 0.15)
		5:
			to = Color(lum * 1.15, lum * 1.25, lum * 1.5)
		_:
			to = Color(lum * 0.45, lum * 1.6, lum * 0.5)
	var out := c.lerp(to, 0.25 + 0.75 * hot)
	out.a = c.a
	return out


func _ramp(pts: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(pts.map(func(p): return p[0]))
	g.colors = PackedColorArray(pts.map(func(p): return tc(p[1])))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


func _ps(amount: int, life: float, explosive: float, one_shot: bool, mat: Material, size: float, setup: Callable) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	setup.call(pm)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	p.draw_pass_1 = q
	p.amount = amount
	p.lifetime = life
	p.explosiveness = explosive
	p.one_shot = one_shot
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-25, -5, -25), Vector3(50, 40, 50))
	add_child(p)
	p.emitting = one_shot
	return p


func _process(delta: float) -> void:
	t += delta
	# the flash dies fast; the glow lingers and flickers
	flash.light_energy = 22.0 * exp(-t / 0.12)
	flash.visible = t < 0.8      # spent (under 0.03) by now: hidden, it stops redrawing its shadows for the rest of the cloud's life
	glow.light_energy = 6.0 * exp(-t / 1.1) * randf_range(0.8, 1.1)
	# the ground shockwave ring races out and fades
	var k := clampf(t / 0.45, 0.0, 1.0)
	var r := lerpf(0.5, radius * 2.6, 1.0 - pow(1.0 - k, 2.5))
	ring.scale = Vector3(r, 0.15, r)
	ring_mat.albedo_color.a = 0.9 * (1.0 - k)
	ring.visible = k < 1.0
	# the column stops feeding, the cap rolls out up top, then it's left to drift
	if t > 0.55 and stem.emitting:
		stem.emitting = false
	if t > 0.3 and not _cap_fired:
		_cap_fired = true
		cap.emitting = true
		cap2.emitting = true
		linger.emitting = true
	if t > 4.5 and linger.emitting:
		linger.emitting = false
	if t > 9.5:
		queue_free()
