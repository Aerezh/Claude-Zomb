extends GPUParticles3D
## Dead leaves blown through the forest. A few drift past all the time; when a
## gust comes (Sfx.wind_strength rises) a flurry tumbles across in the wind's
## direction and dies away with it.

func _ready() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7.0, 2.2, 7.0)
	pm.direction = Vector3(1, 0.2, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, -0.6, 0)
	pm.damping_min = 0.4
	pm.damping_max = 1.0
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -420.0     # tumbling
	pm.angular_velocity_max = 420.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.15
	pm.turbulence_influence_max = 0.35
	pm.scale_min = 0.7
	pm.scale_max = 1.4
	var grad := Gradient.new()                  # dead-leaf browns, ochres and the odd dark red
	grad.set_color(0, Color(0.62, 0.46, 0.26))
	grad.add_point(0.35, Color(0.74, 0.54, 0.22))
	grad.add_point(0.7, Color(0.52, 0.32, 0.16))
	grad.set_color(grad.get_point_count() - 1, Color(0.62, 0.22, 0.12))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_initial_ramp = gt
	process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.15)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Art.tex["leaf"]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	draw_pass_1 = q
	amount = 320
	lifetime = 6.0
	preprocess = 2.0
	local_coords = false
	visibility_aabb = AABB(Vector3(-25, -6, -25), Vector3(50, 14, 50))


func _process(_delta: float) -> void:
	var w := Sfx.wind_strength
	amount_ratio = clampf(0.06 + (w - 0.15) * 1.2, 0.04, 1.0)
	var pm := process_material as ParticleProcessMaterial
	pm.gravity = Sfx.wind_dir * (0.6 + w * 7.0) + Vector3(0, -0.6 + w * 0.8, 0)
	pm.direction = (Sfx.wind_dir + Vector3.UP * 0.25).normalized()
	pm.initial_velocity_max = 1.0 + w * 5.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		# spawn upwind of the view so the flurry crosses it
		global_position = cam.global_position - Sfx.wind_dir * 6.0 + Vector3(0, 1.5, 0)
