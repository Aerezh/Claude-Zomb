extends "res://scripts/buildables/buildable.gd"
## Player-operated emplacement: heavy machine gun ("mg") or grenade launcher ("gl").

const Grenade = preload("res://scripts/buildables/grenade.gd")

var yaw_node: Node3D
var pitch_node: Node3D
var muzzle: Node3D
var cam_point: Node3D
var flash: MeshInstance3D
var flash_light: OmniLight3D      # one muzzle light, lit again for every shot (it was a new shadowed light per round, 12 a second)
var _fl_t := 0.0
var _fl_dur := 0.07
var _fl_energy := 0.0
var user: Node = null
var user_peer := 0
var ammo := 300
var ammo_max := 300
var refill_step := 30
var ammo_label := "BELT"
var cd := 0.0
var aim := Vector2.ZERO  # x = yaw, y = pitch
var rec := Vector2.ZERO
var rec_v := Vector2.ZERO
var shots := 0
const YAW_LIMIT := 1.3


func _build() -> void:
	mat_kind = "sand"
	var dark := Art.mat("gunmetal", Color.WHITE, 2)
	var olive := Art.mat("olive", Color.WHITE, 2)
	var bag := Art.mat("sandbag", Color.WHITE, 2, 0.5)
	# sandbag nest in front
	for row in 2:
		for i in 4:
			var a := -0.9 + i * 0.6 + (0.3 if row == 1 else 0.0)
			if row == 1 and i == 3:
				continue
			add_box(Vector3(0.55, 0.3, 0.32), Vector3(sin(a) * 0.85, 0.15 + row * 0.3, -cos(a) * 0.85 + 0.25), bag, Vector3(0, -a, 0))
	add_box(Vector3(0.08, 1.0, 0.08), Vector3(0, 0.5, 0), dark)
	add_box(Vector3(0.5, 0.06, 0.06), Vector3(0, 0.05, 0), dark)
	add_box(Vector3(0.06, 0.06, 0.5), Vector3(0, 0.05, 0), dark)
	yaw_node = Node3D.new()
	visual.add_child(yaw_node)
	yaw_node.position = Vector3(0, 1.05, 0)
	pitch_node = Node3D.new()
	yaw_node.add_child(pitch_node)
	pitch_node.position = Vector3(0, 0.08, 0)
	if kind == "gl":
		display_name = "Grenade Launcher"
		max_hp = 380.0
		ammo = 24
		ammo_max = 24
		refill_step = 2
		ammo_label = "SHELLS"
		add_cyl(0.075, 0.7, Vector3(0, 0.02, -0.2), dark, Vector3(PI * 0.5, 0, 0), pitch_node, 8)
		add_cyl(0.13, 0.15, Vector3(0.1, -0.13, 0.05), olive, Vector3(0, 0, PI * 0.5), pitch_node, 8)
		add_box(Vector3(0.2, 0.16, 0.3), Vector3(0, 0.0, 0.18), olive, Vector3.ZERO, pitch_node)
		muzzle = Node3D.new()
		muzzle.position = Vector3(0, 0.02, -0.58)
	else:
		display_name = "Mounted MG"
		max_hp = 380.0
		add_box(Vector3(0.14, 0.16, 0.62), Vector3(0, 0, 0.05), dark, Vector3.ZERO, pitch_node)
		add_cyl(0.05, 0.5, Vector3(0, 0.0, -0.45), Art.mat("metal", Color.WHITE, 2), Vector3(PI * 0.5, 0, 0), pitch_node, 8)
		add_cyl(0.022, 0.95, Vector3(0, 0.0, -0.6), dark, Vector3(PI * 0.5, 0, 0), pitch_node)
		add_box(Vector3(0.16, 0.14, 0.24), Vector3(-0.16, -0.02, 0.0), olive, Vector3.ZERO, pitch_node)
		add_box(Vector3(0.03, 0.08, 0.03), Vector3(0, 0.12, -0.9), dark, Vector3.ZERO, pitch_node)
		add_box(Vector3(0.04, 0.06, 0.04), Vector3(0, 0.11, 0.2), dark, Vector3.ZERO, pitch_node)
		muzzle = Node3D.new()
		muzzle.position = Vector3(0, 0.0, -1.08)
	for x in [-0.12, 0.12]:
		add_box(Vector3(0.04, 0.12, 0.04), Vector3(x, -0.04, 0.36), dark, Vector3.ZERO, pitch_node)
	pitch_node.add_child(muzzle)
	cam_point = Node3D.new()
	pitch_node.add_child(cam_point)
	cam_point.position = Vector3(0, 0.36, 0.72) if kind == "gl" else Vector3(0, 0.27, 0.78)
	flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	flash.mesh = q
	flash.material_override = Art.flash_mat
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muzzle.add_child(flash)
	add_shape(Vector3(1.7, 0.62, 0.45), Vector3(0, 0.31, -0.6))
	add_shape(Vector3(0.25, 1.1, 0.25), Vector3(0, 0.55, 0))


func add_ammo(n: int) -> bool:
	var full := ammo + n >= ammo_max
	change_ammo(n)
	return full


func has_hold() -> bool:
	return true


func get_interact_text(_p: Node) -> String:
	if user_peer != 0 and user_peer != Net.my_id():
		return "%s  -  manned by %s" % [display_name, Net.peer_names.get(user_peer, "a teammate")]
	var a := "NO AMMO!" if ammo <= 0 else "%s %d/%d" % [ammo_label, ammo, ammo_max]
	return "%s  %s\n[E] Man the gun    [Hold E] Reload" % [status_text(), a]


func interact(_p: Node) -> void:
	if user_peer == 0:
		Net.act(self, "mount")


func interact_hold(_p: Node) -> void:
	Game.hud.start_minigame(self, "LOAD GRENADES" if kind == "gl" else "LOAD MG BELT")


func seat_position() -> Vector3:
	return to_global(Vector3(0, 0, 0.8))


func look(rel: Vector2) -> void:
	aim.x = clampf(aim.x - rel.x, -YAW_LIMIT, YAW_LIMIT)
	aim.y = clampf(aim.y - rel.y, -0.45, 0.6)


func camera_transform() -> Transform3D:
	return cam_point.global_transform


func _process(delta: float) -> void:
	super(delta)
	if ghost:
		return
	cd -= delta
	if flash_light != null and flash_light.visible:
		# the flash dies away in a straight line, then the light goes dark until the next shot
		_fl_t -= delta
		flash_light.light_energy = _fl_energy * maxf(_fl_t / _fl_dur, 0.0)
		flash_light.visible = _fl_t > 0.0
	# wobbly recoil spring on the gun
	rec_v += (-90.0 * rec - 7.0 * rec_v) * delta
	rec += rec_v * delta
	yaw_node.rotation.y = aim.x + rec.x
	pitch_node.rotation.x = aim.y + rec.y
	if user == null or Game.over:
		return
	var want := Input.is_action_pressed("fire") if kind == "mg" else Input.is_action_just_pressed("fire")
	if want and cd <= 0.0 and not get_tree().paused:
		if ammo <= 0:
			cd = 0.3
			Sfx.play("empty")
			Game.hud.toast("Out of ammo - get off and hold E to reload")
		else:
			_fire()


func _fire() -> void:
	change_ammo(-1)
	shots += 1
	var from := muzzle.global_position
	var dir := -muzzle.global_basis.z
	if kind == "gl":
		cd = 0.75
		rec_v += Vector2(randf_range(-0.5, 0.5), 3.2)
		Net.spawn_projectile("gl", from + dir * 0.25, dir * 26.0, 240.0)
		Net.fire_fx("gl", from, [], 0)
		Sfx.play("gl", 2.0)
		_muzzle_light(Color(1.0, 0.7, 0.4), 4.0, 7.0, 0.08)
		Fx.particles(from, dir, Color(0.4, 0.4, 0.4, 0.6), 6, 2.0, 25.0, 1.0, 0.3, 0.3)
		Game.player.add_shake(0.35)
	else:
		cd = 0.085
		rec_v += Vector2(randf_range(-0.7, 0.7), randf_range(0.7, 1.4))
		var cam_dir: Vector3 = -cam_point.global_basis.z
		var spread := Vector3(randf_range(-0.018, 0.018), randf_range(-0.018, 0.018), 0)
		dir = (cam_dir + cam_point.global_basis * spread).normalized()
		var cam_from: Vector3 = cam_point.global_position
		var hit := Game.raycast(cam_from, cam_from + dir * 140.0, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, [get_rid(), Game.player.get_rid()])
		var end := cam_from + dir * 140.0
		if not hit.is_empty():
			end = hit.position
			var c = hit.collider
			if c.is_in_group("enemy"):
				var r: Dictionary = Net.shoot_enemy(c, 42.0, hit.position, dir, 9.0)
				Game.hud.hitmarker(r.get("killed", false), r.get("head", false))
			elif c is RigidBody3D:
				c.apply_impulse(dir * 8.0, hit.position - c.global_position)
				if c.is_in_group("gore"):
					Fx.blood(hit.position, dir, 5)
			else:
				Fx.impact(hit.position, hit.normal, "dirt")
				Fx.impact_smoke(hit.position, hit.normal, c, "mg")
				Fx.decal(hit.position, hit.normal, "hole", 0.12)
		if shots % 2 == 0:
			Fx.tracer(from, end, 0.025)
		Net.fire_fx("mg", from, [end], 0)
		Sfx.play("mg", 0.0, 0.08)
		_muzzle_light(Color(1.0, 0.72, 0.38), 7.0, 11.0, 0.07)
		Game.player.add_shake(0.12)
	flash.visible = true
	flash.rotation.z = randf() * TAU
	Fx.hide_later(flash, 0.04)


## The shot's flash of light at the muzzle (what Fx.flash_light did, on the one light).
func _muzzle_light(color: Color, energy: float, range_m: float, dur: float) -> void:
	if flash_light == null:
		flash_light = OmniLight3D.new()
		flash_light.shadow_enabled = true
		flash_light.light_volumetric_fog_energy = 2.0
		muzzle.add_child(flash_light)
	flash_light.light_color = color
	flash_light.omni_range = range_m
	flash_light.light_energy = energy
	flash_light.visible = true
	_fl_energy = energy
	_fl_dur = dur
	_fl_t = dur
