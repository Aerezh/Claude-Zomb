extends "res://scripts/buildables/buildable.gd"
## Automatic sentry gun: tracks the nearest visible zombie and hoses it down.
## Uses a belt of ammo that has to be reloaded by hand.

var yaw_node: Node3D
var pitch_node: Node3D
var muzzle: Node3D
var barrel: Node3D
var led: MeshInstance3D
var flash: MeshInstance3D
var ammo := 250
var ammo_max := 250
var refill_step := 25
var ammo_label := "BELT"
var target: Node3D = null
var scan := 0.0
var cd := 0.0
var recoil := 0.0
var recoil_v := 0.0
var idle_t := 0.0
var shots := 0
const RANGE := 26.0
const TURN := 3.5


func _build() -> void:
	display_name = "Sentry Gun"
	max_hp = 320.0
	mat_kind = "metal"
	var dark := Art.mat("gunmetal", Color.WHITE, 2)
	var olive := Art.mat("olive", Color.WHITE, 2)
	var metal := Art.mat("metal", Color.WHITE, 2)
	for i in 3:
		var a := float(i) / 3.0 * TAU
		var leg := add_box(Vector3(0.06, 1.0, 0.06), Vector3(sin(a) * 0.25, 0.45, cos(a) * 0.25), dark)
		leg.rotation = Vector3(cos(a) * 0.45, 0, -sin(a) * 0.45)
	add_cyl(0.12, 0.15, Vector3(0, 0.9, 0), metal)
	yaw_node = Node3D.new()
	visual.add_child(yaw_node)
	yaw_node.position = Vector3(0, 1.0, 0)
	add_box(Vector3(0.12, 0.25, 0.12), Vector3(0, 0.08, 0), dark, Vector3.ZERO, yaw_node)
	pitch_node = Node3D.new()
	yaw_node.add_child(pitch_node)
	pitch_node.position = Vector3(0, 0.22, 0)
	add_box(Vector3(0.24, 0.22, 0.5), Vector3(0, 0, 0), olive, Vector3.ZERO, pitch_node)
	add_box(Vector3(0.18, 0.2, 0.22), Vector3(0.21, -0.02, 0.05), olive, Vector3.ZERO, pitch_node)
	add_box(Vector3(0.1, 0.06, 0.12), Vector3(0, 0.13, -0.12), dark, Vector3.ZERO, pitch_node)
	barrel = Node3D.new()
	pitch_node.add_child(barrel)
	add_cyl(0.025, 0.55, Vector3(0, 0, -0.5), dark, Vector3(PI * 0.5, 0, 0), barrel)
	add_cyl(0.045, 0.18, Vector3(0, 0, -0.32), metal, Vector3(PI * 0.5, 0, 0), barrel)
	led = add_box(Vector3(0.05, 0.04, 0.02), Vector3(0, 0.13, -0.19), Art.green_led, Vector3.ZERO, pitch_node)
	muzzle = Node3D.new()
	pitch_node.add_child(muzzle)
	muzzle.position = Vector3(0, 0, -0.8)
	flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	flash.mesh = q
	flash.material_override = Art.flash_mat
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muzzle.add_child(flash)
	add_shape(Vector3(0.7, 1.4, 0.7), Vector3(0, 0.7, 0))


func add_ammo(n: int) -> bool:
	var full := ammo + n >= ammo_max
	change_ammo(n)
	return full


## Client-side: the host says this sentry fired at `end`.
func puppet_fire(end: Vector3) -> void:
	var from := muzzle.global_position
	var dl := global_basis.inverse() * (end - pitch_node.global_position)
	yaw_node.rotation.y = atan2(-dl.x, -dl.z)
	pitch_node.rotation.x = atan2(dl.y, Vector2(dl.x, dl.z).length())
	recoil_v += 2.5
	shots += 1
	if shots % 2 == 0:
		Fx.tracer(from, end, 0.02)
	Fx.peer_impact_smoke(from, end, "sentry", [get_rid()])     # (the host's hit, drawn here: its smoke)
	Net.sentry_fired(self, end)
	Sfx.play3d("sentry", from, -2.0, 0.1, 70.0)
	Fx.flash_light(from, Color(1.0, 0.75, 0.4), 4.0, 8.0, 0.06)
	flash.visible = true
	flash.rotation.z = randf() * TAU
	Fx.hide_later(flash, 0.04)


func has_hold() -> bool:
	return false


func get_interact_text(_p: Node) -> String:
	var a := "NO AMMO!" if ammo <= 0 else "%s %d/%d" % [ammo_label, ammo, ammo_max]
	return "%s  %s\n[E] Load belt" % [status_text(), a]


func interact(_p: Node) -> void:
	Game.hud.start_minigame(self, "LOAD SENTRY BELT")


func _find_target() -> Node3D:
	var best: Node3D = null
	var best_d := RANGE
	var from := muzzle.global_position
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.rising > 0.3:
			continue
		var p: Vector3 = e.global_position + Vector3.UP * e.chest_height()
		var d := from.distance_to(p)
		if d >= best_d:
			continue
		var hit := Game.raycast(from, p, Game.L_WORLD | Game.L_BUILD, [get_rid()])
		if hit.is_empty():
			best = e
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	if ghost:
		return
	cd -= delta
	scan -= delta
	if scan <= 0.0:
		scan = 0.3
		target = _find_target()
	if target != null and (not is_instance_valid(target) or target.dead):
		target = null
	# barrel recoil spring
	recoil_v += (-220.0 * recoil - 14.0 * recoil_v) * delta
	recoil += recoil_v * delta
	barrel.position.z = recoil
	led.material_override = Art.green_led if ammo > 0 else (Art.red_led if fmod(Time.get_ticks_msec() / 250.0, 2.0) < 1.0 else Art.green_led)
	if Net.is_client():
		return  # the host aims and fires; we just play its shots
	if target == null:
		idle_t += delta
		yaw_node.rotation.y = rotate_toward(yaw_node.rotation.y, sin(idle_t * 0.5) * 1.2, delta)
		pitch_node.rotation.x = move_toward(pitch_node.rotation.x, 0.0, delta)
		return
	var aim: Vector3 = target.global_position + Vector3.UP * target.chest_height()
	var dl := global_basis.inverse() * (aim - pitch_node.global_position)
	var want_yaw := atan2(-dl.x, -dl.z)
	var want_pitch := atan2(dl.y, Vector2(dl.x, dl.z).length())
	yaw_node.rotation.y = rotate_toward(yaw_node.rotation.y, want_yaw, TURN * delta)
	pitch_node.rotation.x = move_toward(pitch_node.rotation.x, want_pitch, TURN * delta)
	if absf(angle_difference(yaw_node.rotation.y, want_yaw)) < 0.09 and cd <= 0.0:
		if ammo > 0:
			_fire()
		else:
			cd = 0.6
			Sfx.play3d("empty", muzzle.global_position, -4.0)


func _fire() -> void:
	cd = 0.12
	ammo -= 1
	shots += 1
	recoil_v += 2.5
	var from := muzzle.global_position
	var b := muzzle.global_basis
	var dir := (b * Vector3(randf_range(-0.025, 0.025), randf_range(-0.025, 0.025), -1.0)).normalized()
	var hit := Game.raycast(from - dir * 0.3, from + dir * RANGE * 1.4, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, [get_rid()])
	var end := from + dir * RANGE
	if not hit.is_empty():
		end = hit.position
		var c = hit.collider
		if c.is_in_group("enemy"):
			c.take_hit(17.0, hit.position, dir, 4.0, "def:" + owner_source)
		elif c is RigidBody3D:
			c.apply_impulse(dir * 3.0, hit.position - c.global_position)
			if c.is_in_group("gore"):
				Fx.blood(hit.position, dir, 4)
		else:
			Fx.impact(hit.position, hit.normal, "dirt")
			Fx.impact_smoke(hit.position, hit.normal, c, "sentry")
	if shots % 2 == 0:
		Fx.tracer(from, end, 0.02)
	Sfx.play3d("sentry", from, -2.0, 0.1, 70.0)
	Fx.flash_light(from, Color(1.0, 0.75, 0.4), 4.0, 8.0, 0.06)
	flash.visible = true
	flash.rotation.z = randf() * TAU
	Fx.hide_later(flash, 0.04)
