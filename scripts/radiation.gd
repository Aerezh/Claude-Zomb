extends Node3D
## What a uranium rocket leaves behind: a pool of radioactive ground, glowing
## sickly green, with motes drifting up through a faint haze, that lasts ten
## seconds. Every second it burns every zombie standing in it for a little
## damage (the host's copy only, as with the blast itself). It flickers and
## fades out over its last two seconds.

var life := 10.0
var radius := 5.0
var dps := 30.0            # minor: a walker on an early wave survives a few seconds of it
var quiet := false         # no hum (THE BRAZIER's small uranium pools: 2 m, 6 s)

var source := "player"
var t := 0.0
var tick := 1.0
var pool: MeshInstance3D
var pool_mat: StandardMaterial3D
var motes: CPUParticles3D
var light: OmniLight3D
var hum: AudioStreamPlayer3D


func _ready() -> void:
	# the glowing ground, a soft-edged disc lying on it
	pool = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	pool.mesh = q
	pool_mat = StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.albedo_texture = Art.tex["soft"]
	pool_mat.albedo_color = Color(0.25, 1.1, 0.3, 0.55)
	pool_mat.disable_fog = true
	pool.material_override = pool_mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	pool.rotation.x = -PI * 0.5
	pool.position.y = 0.06
	# motes and a thin green haze rising off it
	motes = CPUParticles3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(0.07, 0.07)
	mq.material = Art.particle_add_mat
	motes.mesh = mq
	motes.amount = 70
	motes.lifetime = 2.4
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = radius * 0.8
	motes.direction = Vector3.UP
	motes.spread = 25.0
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.8
	motes.gravity = Vector3(0, 0.15, 0)
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.6
	motes.color = Color(0.45, 2.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	motes.color_ramp = g
	motes.scale_amount_curve = null
	motes.position.y = 0.3
	add_child(motes)
	var haze := CPUParticles3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.6, 1.6)
	hq.material = Art.particle_add_mat
	haze.mesh = hq
	haze.amount = 18
	haze.lifetime = 3.0
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	haze.emission_sphere_radius = radius * 0.7
	haze.direction = Vector3.UP
	haze.initial_velocity_min = 0.1
	haze.initial_velocity_max = 0.3
	haze.gravity = Vector3.ZERO
	haze.color = Color(0.06, 0.3, 0.08)
	haze.color_ramp = g
	haze.position.y = 0.5
	add_child(haze)
	light = OmniLight3D.new()
	light.light_color = Color(0.3, 1.0, 0.35)
	light.light_energy = 2.2
	light.omni_range = radius * 2.2 if not quiet else 4.0
	light.position.y = 1.0
	add_child(light)
	hum = AudioStreamPlayer3D.new()
	hum.stream = Sfx.sounds.get("laser")
	hum.bus = "SFX"
	hum.pitch_scale = 0.45
	hum.volume_db = -16.0
	hum.max_distance = 25.0
	add_child(hum)
	if not quiet:
		hum.play()


func _process(delta: float) -> void:
	t += delta
	var fade := clampf((life - t) / 2.0, 0.0, 1.0)
	var pulse := 0.85 + 0.15 * sin(t * 5.0) + (randf() * 0.25 if t > life - 2.0 else 0.0)
	pool_mat.albedo_color.a = 0.55 * fade * pulse
	light.light_energy = 2.2 * fade * pulse
	hum.volume_db = -16.0 + linear_to_db(maxf(fade, 0.001))
	motes.emitting = t < life - 1.5
	if t >= life:
		queue_free()
		return
	tick -= delta
	if tick <= 0.0:
		tick += 1.0
		_burn()


## Once a second: every zombie in the pool takes its dose (host only).
func _burn() -> void:
	if not Net.is_host():
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead:
			continue
		var p: Vector3 = e.global_position
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() > radius or absf(p.y - global_position.y) > 3.0:
			continue
		var at: Vector3 = p + Vector3.UP * 1.0
		e.take_hit(dps, at, Vector3.UP, 0.5, source)
		if OS.has_environment("GP_RAD"):
			print("RAD t=%.1f %s hp=%.0f" % [t, e.etype, e.hp])
		Fx.particles(at, Vector3.UP, Color(0.45, 2.0, 0.5), 5, 1.5, 60.0, 0.5, 0.04, 0.5, true)
