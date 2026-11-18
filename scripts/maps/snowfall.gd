extends GPUParticles3D
## Snow falling around wherever the player is looking from (the forest map).

func _ready() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 0.5, 14.0)
	pm.direction = Vector3(0.3, -1.0, 0.1)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.2, -0.35, 0.05)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Art.tex["soft"]
	m.albedo_color = Color(0.75, 0.78, 0.85, 0.85)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	draw_pass_1 = q
	amount = 1800
	lifetime = 8.0
	preprocess = 8.0
	visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 24, 40))
	local_coords = false


func _process(_delta: float) -> void:
	var pm := process_material as ParticleProcessMaterial
	pm.gravity = Sfx.wind_dir * (0.25 + Sfx.wind_strength * 2.2) + Vector3(0, -0.35, 0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		global_position = cam.global_position + Vector3(0, 7.0, 0)
