extends Node3D
## The foundry's moving parts: steam vents that blow off every few seconds,
## presses that slam down in time with the hall's rhythm (90 BPM, on beats 1
## and 4 of the factory loop), and the hot metal's glow breathing.

const BEAT := 60.0 / 90.0

var vents: Array = []
var presses: Array = []
var glow_mats: Array = []
var leaks: Array = []
var _vent_t: Array = []
var _bursts: Array = []
var t := 0.0


func _ready() -> void:
	if OS.has_environment("GP_VENTS"):
		for v in vents:
			print("VENT at %s dir %s" % [str((v[0] as Vector3).snapped(Vector3.ONE * 0.01)), str((v[1] as Vector3).snapped(Vector3.ONE * 0.01))])
	for lk in leaks:
		var e := _make_burst(lk[0], lk[1])      # a leak: a thin, steady plume
		e.one_shot = false
		e.amount = 24
		e.lifetime = 1.4
		var pm: ParticleProcessMaterial = e.process_material
		pm.initial_velocity_min = 1.2
		pm.initial_velocity_max = 2.0
		pm.spread = 8.0
		e.emitting = true
	for v in vents:
		_vent_t.append(1.5 if OS.has_environment("GP_VENTS") else randf_range(1.0, 8.0))
		_bursts.append(_make_burst(v[0], v[1]))


func _make_burst(pos: Vector3, dir: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = 14.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 5.5
	pm.gravity = Vector3(0, 0.6, 0)
	pm.damping_min = 2.0
	pm.damping_max = 3.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.25))
	curve.add_point(Vector2(1, 3.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.85, 0.88, 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(0.6, 0.6, 0.65, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Art.tex["soft"]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	p.draw_pass_1 = q
	p.amount = 80
	p.lifetime = 1.8
	p.one_shot = true
	p.explosiveness = 0.0      # a sustained jet from the mouth, not a puff that floats off
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # moving steam would redraw the lamps' shadow maps every frame
	p.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 12, 12))
	add_child(p)
	p.global_position = pos
	return p


func _process(delta: float) -> void:
	t += delta
	for i in vents.size():
		_vent_t[i] -= delta
		if _vent_t[i] <= 0.0:
			_vent_t[i] = randf_range(5.0, 12.0)
			var b: GPUParticles3D = _bursts[i]
			b.restart()
			b.emitting = true
			Sfx.play3d("steam_%d" % (randi() % 3), b.global_position, -2.0, 0.1, 40.0)
	# presses: down hard on beat 1 and beat 4 of every bar, back up slowly
	var beat_f := fmod(t / BEAT, 4.0)
	for pr in presses:
		var hit := 0.0 if int(pr["phase"]) == 0 else 3.0
		var d := fposmod(beat_f - hit, 4.0)
		var y: float
		if d < 0.12:
			y = lerpf(float(pr["top"]), float(pr["bottom"]), d / 0.12)
		elif d < 0.4:
			y = float(pr["bottom"])
		else:
			y = lerpf(float(pr["bottom"]), float(pr["top"]), clampf((d - 0.4) / 1.4, 0.0, 1.0))
		var n: Node3D = pr["node"]
		n.position.y = y
		if d >= 0.12 and d < 0.4 and not pr.get("hit", false):
			pr["hit"] = true          # the knock when the ram lands, not when it starts down
			Sfx.play3d("build", n.global_position, -10.0, 0.1, 35.0)
		elif d < 0.12 or d >= 0.4:
			pr["hit"] = false
	for g in glow_mats:
		var mat: ShaderMaterial = g[0]
		var base: float = g[1]
		var k := (0.75 + 0.25 * sin(t * 1.6) + 0.08 * sin(t * 11.0)) if g[2] == "furnace" else (0.9 + 0.1 * sin(t * 0.8))
		mat.set_shader_parameter("emission_energy", base * k / 2.6)
