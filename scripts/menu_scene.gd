extends Node3D
## The main menu backdrop: a fixed, low camera at the edge of the forest,
## looking out across the snow toward the compound, whose fires and lamps are
## only faint smudges in the fog. In the foreground a frozen dead thing lies
## half buried in a drift. Its eyes flicker like a failing fluorescent tube.
## Snow drifts down, blown to the right by the wind. Foundry Hymn plays, and
## after about half a minute distant men start screaming somewhere out in the dark.

const Enemy = preload("res://scripts/enemy.gd")
const SCREAMS := ["aaah", "nooo", "help", "cries", "no_no", "why", "agony"]
const MUSIC := "res://music/ogg/04_salt_and_iron.ogg"

var camera: Camera3D
var corpse: Node3D
var snow: GPUParticles3D
var music: AudioStreamPlayer
var screams: Array = []
var t := 0.0
var next_scream := 30.0
var last_scream := -1
var flicker_t := 0.0
var flicker_burst := 0
var eye_state := 1.0
var pupil_mat: StandardMaterial3D
var halo_mat: StandardMaterial3D
var eye_light: OmniLight3D
var eye_sm: ShaderMaterial       # the corpse's own eye material (its eyes are part of its mesh)
var eye_mode := "on"
var warm_t := 0.0
var warm_len := 1.0
var closing := false
var scream_log: Array = []

# a low camera looking toward the burning barrel; the corpse lies in the
# lower-left foreground, sprawled diagonally away toward the fire
# low, among the trees south-west of the compound, looking north-east at it
var CAM_POS := Vector3(-28.0, 0.8, 27.5)
var CAM_LOOK := Vector3(-5.0, 2.6, 3.0)
var POSE_ARM_L := Vector3(0.8, 0.0, 0.25)     # left arm folded across the chest
var POSE_FORE_L := Vector3(0.6, 0.0, 1.4)
var corpse_head := Vector3.ZERO
var corpse_dir := Vector3.ZERO   # feet -> head
var corpse_feet := Vector3.ZERO
var corpse_base := Vector3.ZERO   # where it sits
var corpse_face := Vector3.ZERO   # the way its body faces (roughly at the camera)
var SIT_DIST := 2.35
var SIT_SIDE := 0.95
var SIT_TURN := -0.2


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--armpose="):   # debug: try left-arm poses
			var v: PackedFloat64Array = a.trim_prefix("--armpose=").split_floats(",")
			POSE_ARM_L = Vector3(v[0], v[1], v[2])
			POSE_FORE_L = Vector3(v[3], v[4], v[5])
		if a.begins_with("--menucam="):   # debug: try other compositions
			var v: PackedFloat64Array = a.trim_prefix("--menucam=").split_floats(",")
			CAM_POS = Vector3(v[0], v[1], v[2])
			CAM_LOOK = Vector3(v[3], v[4], v[5])
	_build_camera()
	_build_corpse()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--corpsecam="):    # debug: look at the corpse up close (angle off its front, in radians)
			var ang := float(a.trim_prefix("--corpsecam="))
			var d := corpse_face.rotated(Vector3.UP, ang)
			if OS.has_environment("GP_BODYCAM"):
				camera.global_position = corpse_base + d * 2.4 + Vector3.UP * 1.3
				camera.look_at(corpse_base + d * 0.5 + Vector3.UP * 0.3, Vector3.UP)
				continue
			var hp: Vector3 = (corpse.pivots["head"] as Node3D).global_position
			camera.global_position = hp + d * 0.6 + Vector3.UP * 0.05
			camera.look_at(hp, Vector3.UP)
	_build_snow()
	_build_fill()
	# audio/screams/scream_<name>.wav (audio/ps2.py writes one-shots as 16-bit PCM), or an older .ogg
	for nm in SCREAMS:
		for ext in [".wav", ".ogg"]:
			var path := "res://audio/screams/scream_%s%s" % [nm, ext]
			if ResourceLoader.exists(path):
				screams.append(load(path))
				break
	next_scream = 30.0 + randf_range(0.0, 3.0)
	_start_music()


# ------------------------------------------------------------------ camera

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.05
	camera.far = 150.0
	add_child(camera)
	camera.global_position = CAM_POS
	camera.look_at(CAM_LOOK, Vector3.UP)
	camera.current = true
	var fwd := -camera.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	# it sits slumped against a tree a few metres off, in the left of the frame
	corpse_base = CAM_POS * Vector3(1, 0, 1) + fwd * SIT_DIST - right * SIT_SIDE
	var to_cam := (CAM_POS * Vector3(1, 0, 1) - corpse_base).normalized()
	corpse_face = to_cam.rotated(Vector3.UP, SIT_TURN)
	corpse_head = corpse_base + Vector3.UP * 0.9 - corpse_face * 0.15
	corpse_feet = corpse_base + corpse_face * 1.0
	corpse_dir = (corpse_head - corpse_feet).normalized()


# ------------------------------------------------------------------ the corpse

func _build_corpse() -> void:
	var e := Enemy.new()
	e.setup_puppet("walker", 1.02, 9001)
	e.showpiece = true
	add_child(e)
	# a prop, not a zombie: no AI, no collisions, nobody shoots it
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.remove_from_group("enemy")
	e.collision_layer = 0
	e.collision_mask = 0
	e.rising = 0.0
	e.model.position = Vector3.ZERO
	# sat slumped against a tree trunk, facing the camera
	var yaw := atan2(-corpse_face.x, -corpse_face.z)
	var hips_y: float = (e.pivots["hips"] as Node3D).position.y
	e.global_transform = Transform3D(Basis(Vector3.UP, yaw), corpse_base - corpse_face * 0.2 + Vector3(0, 0.07 - hips_y * e.s, 0))   # sat right back against the bark
	# slid down the trunk, back against the bark, the head lolling, the legs
	# gone slack in the snow; the arms hanging, the forearms dropped into its lap
	var pv: Dictionary = e.pivots
	(pv["hips"] as Node3D).rotation = Vector3(0.24, 0.06, 0.0)
	(pv["chest"] as Node3D).rotation = Vector3(0.1, -0.08, 0.06)
	(pv["head"] as Node3D).rotation = Vector3(0.08, 0.15, -0.22)
	# the legs gone slack: out in front, knees half bent and fallen outward,
	# the feet splayed apart; the right a little more bent than the left
	(pv["leg_r"] as Node3D).rotation = Vector3(1.4, 0.35, -0.42)
	(pv["shin_r"] as Node3D).rotation = Vector3(-0.75, 0.0, 0.0)
	(pv["leg_l"] as Node3D).rotation = Vector3(1.38, -0.28, 0.32)
	(pv["shin_l"] as Node3D).rotation = Vector3(-0.35, 0.0, 0.0)
	(pv["arm_l"] as Node3D).rotation = Vector3(0.35, 0.0, 0.12)
	(pv["fore_l"] as Node3D).rotation = Vector3(0.9, 0.0, 0.0)
	(pv["arm_r"] as Node3D).rotation = Vector3(0.45, 0.0, -0.1)
	(pv["fore_r"] as Node3D).rotation = Vector3(0.75, 0.0, 0.0)
	# the trunk it's propped against
	var back := -corpse_face
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.26
	tm.bottom_radius = 0.36
	tm.height = 7.0
	tm.radial_segments = Game.segs(8)
	trunk.mesh = tm
	trunk.material_override = Art.mat("bark", Color.WHITE, 1, 1.0)
	add_child(trunk)
	trunk.global_position = corpse_base + back * 0.62 + Vector3.UP * 3.4
	trunk.rotation = Vector3(0.0, 0.0, 0.04)
	e.jaw.rotation.x = -0.3                                               # jaw hanging slack
	e.sync_bones()
	eye_sm = e.own_eye_material()
	# its teeth stained dark, so the red glow off its eyes doesn't catch them
	var bm: MeshInstance3D = e.body_mi
	for si in bm.mesh.get_surface_count():
		if bm.mesh.surface_get_material(si) == e.ZMesh.material("teeth"):
			var dt: ShaderMaterial = e.ZMesh.material("teeth").duplicate()
			dt.set_shader_parameter("tint", Color(0.1, 0.08, 0.06))
			dt.set_shader_parameter("specular", 0.0)
			bm.set_surface_override_material(si, dt)
	var head_n: Node3D = e.pivots["head"]
	# a small hard red slit in each eye, always facing the camera and drawn
	# through the narrowed lids, so the two of them read from across the clearing
	pupil_mat = StandardMaterial3D.new()
	pupil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pupil_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pupil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pupil_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pupil_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED     # a hard-edged slit, no soft glow
	pupil_mat.no_depth_test = true
	pupil_mat.render_priority = 20
	pupil_mat.disable_fog = true
	halo_mat = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_texture = Art.tex["soft"]
	halo_mat.no_depth_test = true
	halo_mat.render_priority = 19
	halo_mat.disable_fog = true
	var meta: Dictionary = e.ZMesh.load_type("walker")["meta"]
	var hr: Vector3 = e.ZMesh.pivot_rest(meta, "head")
	for ep in meta["eyes"]:
		var pm := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.015, 0.0075)
		pm.mesh = qm
		pm.material_override = pupil_mat
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head_n.add_child(pm)
		var eo := Vector3(ep[0], ep[1], ep[2]) - hr
		eo.x *= 1.25                          # a touch further apart, so the two read as two
		pm.position = (eo + Vector3(0, 0.0, -0.02)) * e.s
		# a faint soft glow round it, three times its size
		var hm := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = qm.size * 3.0
		hm.mesh = hq
		hm.material_override = halo_mat
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head_n.add_child(hm)
		hm.position = pm.position + Vector3(0, 0, -0.002)
	corpse = e
	flicker_t = randf_range(1.5, 3.0)
	_build_snow_mound()
	# no light of its own round it: the only thing lighting it, and the snow at
	# its feet, is the faint red glow of its eyes
	var head_l: Node3D = e.pivots["head"]
	eye_light = OmniLight3D.new()
	eye_light.light_color = Color(1.0, 0.1, 0.04)
	eye_light.omni_range = 1.5
	eye_light.omni_attenuation = 2.0
	eye_light.shadow_enabled = false     # a 1.5 m glow from two pinpricks: a shadow pass would redraw the whole corpse
	add_child(eye_light)
	eye_light.global_position = head_l.global_transform * Vector3(0, 0.12, -0.32)    # at brow height, so it lights the ground ahead, not into the mouth


## The body lies in a low drift; snow has blown over its legs, its hips and one
## arm, so it looks like it has been here a while.
func _build_snow_mound() -> void:
	var snow := Art.mat("white", Color(0.72, 0.75, 0.82), 2, 1.0)
	var snow_d := Art.mat("white", Color(0.6, 0.63, 0.7), 2, 1.0)
	var mid := corpse_base + corpse_face * 0.45
	var along := corpse_face
	var across := along.cross(Vector3.UP).normalized()
	# the drift it lies in: low, uneven lumps, the body pressed into them
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 9:
		var o := along * r.randf_range(-0.8, 0.9) + across * r.randf_range(-0.45, 0.45)
		_lump(Vector3(mid.x + o.x, -0.03, mid.z + o.z), Vector3(r.randf_range(0.45, 0.8), r.randf_range(0.11, 0.17), r.randf_range(0.3, 0.5)), along.rotated(Vector3.UP, r.randf_range(-0.5, 0.5)), snow if i % 3 else snow_d)
	# snow blown over the shins, a thigh, the hips and one forearm: thin, flat crusts
	var cover := {"shin_l": 0.16, "shin_r": 0.15, "leg_l": 0.16, "hips": 0.2, "fore_r": 0.11}
	var pv: Dictionary = corpse.pivots
	for k in cover:
		var n: Node3D = pv[k]
		var c: Vector3 = n.global_transform * (corpse.part_center[k] as Vector3)
		if c.y > 0.24:
			continue    # only parts lying in the snow get covered (not the raised knee)
		var w: float = cover[k]
		var ax: Vector3 = (n.global_basis.y * Vector3(1, 0, 1)).normalized() if absf(n.global_basis.y.y) < 0.95 else along
		for j in 3:
			var o := ax * r.randf_range(-w, w) + ax.cross(Vector3.UP) * r.randf_range(-w * 0.5, w * 0.5)
			_lump(Vector3(c.x + o.x, c.y + r.randf_range(0.0, 0.03), c.z + o.z), Vector3(w * r.randf_range(0.6, 1.0), r.randf_range(0.03, 0.05), w * r.randf_range(0.4, 0.7)), ax.rotated(Vector3.UP, r.randf_range(-0.6, 0.6)), snow_d if j == 2 else snow)
	# patches of snow across the forest floor, out toward the compound
	for i in 70:
		var d := r.randf_range(1.0, 22.0)
		var fwd := (CAM_LOOK - CAM_POS) * Vector3(1, 0, 1)
		var dir := fwd.normalized().rotated(Vector3.UP, r.randf_range(-0.9, 0.9))
		var p := CAM_POS + dir * d
		_lump(Vector3(p.x, -0.02, p.z), Vector3(r.randf_range(0.5, 2.2), r.randf_range(0.03, 0.09), r.randf_range(0.4, 1.4)), dir.rotated(Vector3.UP, r.randf() * 3.0), snow_d if i % 2 else snow)


func _lump(at: Vector3, size: Vector3, along: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = Game.segs(10)
	sm.rings = Game.rings(5)
	mi.mesh = sm
	mi.material_override = m
	add_child(mi)
	var x := along.normalized()
	var z := x.cross(Vector3.UP).normalized()
	mi.global_transform = Transform3D(Basis(x, Vector3.UP, z).scaled(Vector3(size.x * 2.0, size.y * 2.0, size.z * 2.0)), at)


func _set_eyes(level: float) -> void:
	eye_state = level
	if eye_sm == null:
		return
	var k := clampf(level, 0.0, 1.2)
	eye_sm.set_shader_parameter("emission", Color(1.2, 0.08, 0.02) * k)
	if halo_mat:
		halo_mat.albedo_color = Color(1.0, 0.08, 0.02, 0.8 * clampf(k, 0.0, 1.0))
	if eye_light:
		eye_light.light_energy = 0.12 * k
	if pupil_mat:
		pupil_mat.albedo_color = Color(0.03, 0.0, 0.0).lerp(Color(1.0, 0.12, 0.04), clampf(k, 0.0, 1.0))
	eye_sm.set_shader_parameter("tint", Color(0.12, 0.03, 0.03).lerp(Color(0.35, 0.05, 0.03), minf(k, 1.0)))


func _update_eyes(delta: float) -> void:
	if OS.has_environment("GP_EYES"):
		print("EYES t=%.2f mode=%s level=%.2f" % [t, eye_mode, eye_state])
	flicker_t -= delta
	match eye_mode:
		"on":
			_set_eyes(1.0 - randf() * 0.04)       # mains hum: barely-there shimmer
			if flicker_t <= 0.0:
				eye_mode = "off"                  # fast off
				_set_eyes(0.0)
				flicker_t = randf_range(0.06, 0.35) if randf() < 0.75 else randf_range(0.8, 2.2)
		"off":
			_set_eyes(0.0)
			if flicker_t <= 0.0:
				var r := randf()
				if r < 0.4:
					eye_mode = "on"               # fast on
					_set_eyes(1.1)
					flicker_t = randf_range(1.0, 4.5)
				elif r < 0.7:
					eye_mode = "stutter"          # the starter trying to strike
					flicker_burst = randi_range(2, 6)
					flicker_t = 0.0
				else:
					eye_mode = "warm"             # slow on
					warm_t = 0.0
					warm_len = randf_range(0.6, 1.7)
		"stutter":
			if flicker_t <= 0.0:
				if flicker_burst <= 0:
					eye_mode = "on"
					_set_eyes(1.0)
					flicker_t = randf_range(1.0, 4.5)
				elif eye_state > 0.5:
					_set_eyes(0.0)
					flicker_t = randf_range(0.03, 0.11)
					flicker_burst -= 1
				else:
					_set_eyes(randf_range(0.6, 1.1))
					flicker_t = randf_range(0.02, 0.07)
		"warm":
			warm_t += delta
			var u := clampf(warm_t / warm_len, 0.0, 1.0)
			# a dim, unsteady glow that swells to full
			_set_eyes(u * u * (0.75 + 0.25 * randf()) if u < 1.0 else 1.0)
			if u >= 1.0:
				eye_mode = "on"
				flicker_t = randf_range(1.0, 4.5)


## Menu-only light, so the walls read behind the title: the barrel's spill
## along both walls and a cold glow over the wall top.
func _build_fill() -> void:
	# a faint cold glow over the forest floor so the trunks around the camera read
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.56, 0.75)
	l.light_energy = 0.8
	l.omni_range = 14.0
	l.omni_attenuation = 1.6
	add_child(l)
	l.global_position = CAM_POS + Vector3(0, 6.0, -3.0)


# ------------------------------------------------------------------ snow

func _build_snow() -> void:
	snow = GPUParticles3D.new()
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.0, 0.5, 9.0)
	var wind_dir := (right * 1.25 + Vector3(0, -1.0, 0)).normalized()
	pm.direction = wind_dir
	pm.spread = 14.0
	pm.initial_velocity_min = 1.3
	pm.initial_velocity_max = 2.3
	pm.gravity = right * 0.35 + Vector3(0, -0.25, 0)
	pm.damping_min = 0.15
	pm.damping_max = 0.35
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.18
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	snow.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Art.tex["soft"]
	m.albedo_color = Color(0.78, 0.8, 0.86, 0.9)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	snow.draw_pass_1 = q
	snow.amount = 2200
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.visibility_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 24, 60))
	add_child(snow)
	# emitter above and a little upwind (left) of the view, so flakes blow across it
	snow.global_position = camera.global_position + (-camera.global_basis.z) * 4.0 + Vector3(0, 5.5, 0) - right * 4.0


# ------------------------------------------------------------------ sound

func _start_music() -> void:
	if not ResourceLoader.exists(MUSIC):
		return
	var s = load(MUSIC)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	music = AudioStreamPlayer.new()
	music.stream = s
	music.bus = "Music"
	music.volume_db = -40.0
	add_child(music)
	music.play()
	create_tween().tween_property(music, "volume_db", -3.0, 4.0)


func _scream() -> void:
	if screams.is_empty():
		return
	var i := randi() % screams.size()
	if i == last_scream:
		i = (i + 1) % screams.size()
	last_scream = i
	var p := AudioStreamPlayer3D.new()
	p.stream = screams[i]
	p.bus = "SFX"
	p.unit_size = 9.0
	p.max_distance = 150.0
	p.volume_db = randf_range(0.0, 4.0)
	p.pitch_scale = randf_range(0.95, 1.05)
	add_child(p)
	# somewhere out in the dark, around and behind the compound walls
	var a := randf() * TAU
	p.global_position = camera.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(26.0, 48.0) + Vector3(0, randf_range(1.0, 4.0), 0)
	p.play()
	p.finished.connect(p.queue_free)
	scream_log.append(snappedf(t, 0.1))


func _process(delta: float) -> void:
	t += delta
	_update_eyes(delta)
	if not closing and t >= next_scream:
		_scream()
		# intermittent: sometimes two close together, sometimes a long silence
		next_scream = t + (randf_range(3.0, 6.0) if randf() < 0.2 else randf_range(8.0, 19.0))


## Called when the game starts: fade the music, hand the view back to the player.
func close() -> void:
	if closing:
		return
	closing = true
	if Game.player:
		Game.player.camera.current = true
	if is_instance_valid(corpse):
		corpse.queue_free()
	if is_instance_valid(snow):
		snow.emitting = false
	if music:
		var tw := create_tween()
		tw.tween_property(music, "volume_db", -40.0, 2.5)
		tw.tween_callback(queue_free)
	else:
		queue_free()
