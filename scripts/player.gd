extends CharacterBody3D
## First-person player: movement, look, recoil/shake, health, interaction,
## mounting emplacements and the build mode toggle.

const WeaponRig = preload("res://scripts/weapon_rig.gd")
const BuildSystem = preload("res://scripts/build_system.gd")

const WALK := 4.6
const SPRINT := 5.76  # 20% slower than before
const JUMP := 4.8
const GRAVITY := 14.0
const HOLD_TIME := 0.35

var head: Node3D
var camera: Camera3D
var rig: Node3D
var builder: Node
var repair_tool: Node
const RepairTool = preload("res://scripts/repair_tool.gd")
var flashlight: SpotLight3D
var health := 100.0
var max_health := 100.0
var last_hurt := -10.0
var god := false               # debug menu: no damage
var regen_block := -10.0     # a Shade's stare stops regen until this time
var dead := false
var yaw := 0.0
var pitch := 0.0
var view_kick := Vector2.ZERO
var jolt_roll := 0.0      # a reload's jolt: the camera tips and rocks back on a spring
var jolt_v := 0.0
var shake := 0.0
var shake_t := 0.0
## A Shade's psychic hit gets its own violent shake (camera jitter plus a pitch/yaw/roll
## twitch, dying out over PSY_SHAKE_TIME), kept apart from `shake` so gunfire can't cut it
## short; a new hit restarts it rather than piling on. (No motion setting exists to respect.)
const PSY_SHAKE_TIME := 0.5
var psy_shake_t := 99.0          # seconds since a psychic hit last landed on us
var psy_seed := Vector3.ZERO     # per hit: two jitter phases and the twitch's roll side (+-1)
var cam_bob := 0.0
var sprinting := false
var mounted: Node = null
var in_minigame := false
var in_menu := false
var input_block := 0.0
var downed := false
var bleed := 0.0
const BLEED_TIME := 30.0
var knock := Vector3.ZERO
var walk_v := Vector3.ZERO   # horizontal movement from input, kept apart from knock
## A gun's shove never moves you more than about an arm's length: 3.2 m/s
## decaying at 9 m/s^2 covers ~0.57 m.
const KNOCK_MAX := 3.2
var _nudge_t := 0.0
var _flame_log := OS.has_environment("GP_FLAME") or "--flamelog" in OS.get_cmdline_user_args()
var _flame_log_t := 0.0
var interact_target: Node = null
var e_down := false
var e_hold := 0.0
var e_fired := false
var was_on_floor := true
var fall_speed := 0.0
var death_t := 0.0
var time := 0.0
var hurt_snd_t := -10.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = Game.L_PLAYER
	collision_mask = Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD  # corpses don't block you
	floor_snap_length = 0.3
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.05
	camera.far = 150.0
	head.add_child(camera)
	camera.current = true
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.92, 0.78)
	flashlight.light_energy = 3.5
	flashlight.spot_range = 22.0
	flashlight.spot_angle = 28.0
	flashlight.spot_attenuation = 0.9
	flashlight.shadow_enabled = true
	flashlight.light_volumetric_fog_energy = 0.6
	flashlight.visible = false
	flashlight.light_cull_mask = 0xFFFFF & ~2  # don't blast the gun/hands right in front of the lens
	camera.add_child(flashlight)
	flashlight.position = Vector3(0.2, -0.15, 0.0)
	rig = WeaponRig.new()
	rig.player = self
	camera.add_child(rig)
	builder = BuildSystem.new()
	builder.player = self
	add_child(builder)
	repair_tool = RepairTool.new()
	repair_tool.player = self
	add_child(repair_tool)
	yaw = rotation.y
	Game.player = self


func can_shoot() -> bool:
	return not dead and not downed and mounted == null and not in_minigame and not in_menu and input_block <= 0.0 and not builder.active and not repair_tool.active and Game.started and not get_tree().paused


# ------------------------------------------------------------- input

func on_mouse_motion(rel: Vector2) -> void:
	if dead or get_tree().paused or not Game.started:
		return
	var s: float = Game.mouse_sens
	if mounted != null:
		mounted.look(rel * s * 0.8)
		return
	if in_minigame or in_menu:
		return
	s *= lerpf(1.0, 0.6, rig.ads)
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s, -1.5, 1.5)
	rig.add_sway(rel)
	if Game.hud:
		Game.hud.look_sway(rel)


func on_wheel(dirn: int) -> void:
	if builder.active:
		builder.select(builder.index + dirn)
	elif mounted == null and not in_minigame and not in_menu:
		rig.cycle(dirn)


func add_recoil(pitch_deg: float, yaw_deg: float) -> void:
	# half of the kick sticks (pull down to compensate), half recovers on its own
	pitch = clampf(pitch + deg_to_rad(pitch_deg) * 0.45, -1.5, 1.5)
	yaw += deg_to_rad(yaw_deg) * 0.4
	view_kick += Vector2(deg_to_rad(pitch_deg) * 0.55, deg_to_rad(yaw_deg) * 0.6)


## A reload's jolt, like a modern shooter's: the hands slam a mag home or rack
## the bolt and the view dips, tips and rocks back. `power` 0..1+.
func reload_jolt(power: float) -> void:
	var p := clampf(power, 0.0, 2.0)
	view_kick += Vector2(-0.024 * p, randf_range(-0.016, 0.016) * p)
	jolt_v += randf_range(0.6, 1.0) * (-1.0 if randf() < 0.5 else 1.0) * 0.64 * p


## Big guns shove you. Decays over a short time so it reads as a real push.
func add_knockback(v: Vector3) -> void:
	knock = (knock + Vector3(v.x, 0.0, v.z)).limit_length(KNOCK_MAX)   # stays on your feet: no hop


func add_shake(a: float) -> void:
	shake = minf(shake + a, 2.0)


## A gunshot's jolt: sets the shake rather than piling it up, so sustained fire stays slight.
func shot_shake(a: float) -> void:
	shake = maxf(shake, a)


# ------------------------------------------------------------- physics

func _physics_process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_physics_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_physics_process(delta)
	Game.pa("player_phys", Time.get_ticks_usec() - t0)


func _timed_physics_process(delta: float) -> void:
	if dead:
		velocity.x = move_toward(velocity.x, 0, delta * 10)
		velocity.z = move_toward(velocity.z, 0, delta * 10)
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	if mounted != null:
		velocity = Vector3.ZERO
		return
	if downed:
		# crawling
		var ci := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if not get_tree().paused else Vector2.ZERO
		var cw := global_basis * Vector3(ci.x, 0, ci.y) * 0.7
		velocity.x = cw.x
		velocity.z = cw.z
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	var input := Vector2.ZERO
	if Game.started and not get_tree().paused and not in_menu:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward_held := input.y < -0.3
	sprinting = Input.is_action_pressed("sprint") and forward_held and is_on_floor() and not rig.busy() and not in_minigame and not rig.flame_busy()
	var target_speed := SPRINT if sprinting else WALK
	if rig.flame_slowing():
		target_speed *= rig.FLAME_SLOW          # THE BRAZIER is heavy: half speed while it burns
	if rig.ads > 0.5:
		target_speed *= 0.6
	if in_minigame:
		target_speed *= 0.5
	var wish := (global_basis * Vector3(input.x, 0, input.y))
	wish.y = 0.0
	wish = wish.normalized() * target_speed * minf(input.length(), 1.0)
	if rig.flame_slowing() and input.length() < 0.1 and is_on_floor():
		# standing still while it burns: the jet's thrust pushes you slowly back (the body's back, from its yaw)
		wish = (global_basis.z * Vector3(1, 0, 1)).normalized() * WALK * rig.FLAME_PUSH
	var accel := 11.0 if is_on_floor() else 2.5
	walk_v = walk_v.lerp(wish, 1.0 - exp(-accel * delta))
	var hv := walk_v
	velocity.x = hv.x + knock.x
	velocity.z = hv.z + knock.z
	knock = knock.move_toward(Vector3.ZERO, 9.0 * delta)
	if _flame_log and rig.is_flamer():
		_flame_log_t -= delta
		if _flame_log_t <= 0.0:
			_flame_log_t = 0.25
			var hvel := Vector2(velocity.x, velocity.z)
			var back := Vector2(global_basis.z.x, global_basis.z.z).normalized()
			print("FLAMEMOVE t=%.2f state=%s input=%.2f,%.2f hspeed=%.3f back_dot=%.4f sprint=%s floor=%s" % [rig._fl_now(), rig.FL_NAMES[rig.flame_state],
				input.x, input.y, hvel.length(), hvel.normalized().dot(back) if hvel.length() > 0.001 else 0.0, sprinting, is_on_floor()])
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		fall_speed = maxf(fall_speed, -velocity.y)
	if is_on_floor() and Input.is_action_just_pressed("jump") and not in_minigame and Game.started:
		velocity.y = JUMP
		rig.add_jump()
	move_and_slide()
	# walking through corpses nudges them aside a little (they no longer block you)
	_nudge_t -= delta
	if _nudge_t <= 0.0 and hv.length() > 0.5:
		_nudge_t = 0.1
		var q := PhysicsShapeQueryParameters3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.45
		q.shape = sph
		q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.25)
		q.collision_mask = Game.L_DEBRIS
		for r in Game.space().intersect_shape(q, 8):
			var o = r.collider
			if o is RigidBody3D:
				o.apply_central_impulse(hv.normalized() * 0.35 * o.mass * 0.3 + Vector3.UP * 0.2)
	if is_on_floor() and not was_on_floor:
		rig.add_land(fall_speed)
		if Game.hud and fall_speed > 2.0:
			Game.hud.land(fall_speed)
		if fall_speed > 3.0:
			view_kick.x -= fall_speed * 0.01
			Sfx.play("build", -14.0, 0.2)
		fall_speed = 0.0
	was_on_floor = is_on_floor()


# ------------------------------------------------------------- frame

func _process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_process(delta)
	Game.pa("player", Time.get_ticks_usec() - t0)


func _timed_process(delta: float) -> void:
	time += delta
	input_block -= delta
	shake = move_toward(shake, 0.0, delta * 2.5)
	shake_t += delta * 30.0
	var sh := Vector3(sin(shake_t * 1.3), sin(shake_t * 1.7 + 1.0), sin(shake_t * 0.9 + 2.0)) * shake * shake * 0.03
	psy_shake_t += delta
	var psy := _psy_shake()        # [rotation, camera offset]: zero unless a psychic hit just landed
	sh += psy[0]
	view_kick = view_kick.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
	# integrated in small steps so it stays stable even when a frame takes long
	var jn := ceili(minf(delta, 0.25) / 0.008)
	var jd := minf(delta, 0.25) / maxf(jn, 1)
	for _j in jn:
		jolt_v += (-jolt_roll * 140.0 - jolt_v * 11.0) * jd
		jolt_roll += jolt_v * jd
	jolt_roll = clampf(jolt_roll, -0.3, 0.3)

	if downed:
		bleed -= delta
		rotation.y = yaw
		head.rotation = Vector3(pitch * 0.5 + sh.x, sh.y, 0.35)
		head.position.y = lerpf(head.position.y, 0.45, 1.0 - exp(-4.0 * delta))
		Game.hud.set_prompt("YOU ARE DOWN  -  a teammate can revive you (hold E)\nbleeding out in %d" % int(ceil(bleed)))
		if bleed <= 0.0:
			_bleed_out()
		return
	if dead:
		death_t += delta
		head.position.y = lerpf(head.position.y, 0.25, 1.0 - exp(-3.0 * delta))
		camera.rotation.z = lerpf(camera.rotation.z, 1.2, 1.0 - exp(-2.0 * delta))
		return

	if mounted != null:
		var xf: Transform3D = mounted.camera_transform()
		camera.global_transform = Transform3D(xf.basis * Basis.from_euler(sh), xf.origin)
	else:
		var hs := Vector2(velocity.x, velocity.z).length()
		if is_on_floor():
			var bob_k := floori(cam_bob / PI)
			cam_bob += delta * hs * 1.55
			if floori(cam_bob / PI) != bob_k:      # a footfall at the bottom of each head bob
				Sfx.play("step", -18.0, 0.15)     # audio/sfx/step.ogg (falls back to nothing if missing)
		var bob_amt: float = clampf(hs / 5.0, 0.0, 1.5) * (1.0 - rig.ads * 0.8)
		rotation.y = yaw
		head.rotation = Vector3(pitch + view_kick.x + sh.x, view_kick.y + sh.y, sh.z + sin(cam_bob) * 0.008 * bob_amt + jolt_roll)
		head.position.y = 1.62 - absf(cos(cam_bob)) * 0.045 * bob_amt
		if psy_shake_t < PSY_SHAKE_TIME + 0.1 or camera.position != Vector3.ZERO:   # only around a hit (or to settle back at 0)
			camera.position = psy[1]

	# health regen
	if health < max_health and time - last_hurt > 4.0 and time > regen_block:
		health = minf(max_health, health + 22.0 * delta)
	if Game.hud:
		Game.hud.set_health(health / max_health)

	if not Game.started or get_tree().paused:
		return

	if Input.is_action_just_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		Sfx.play("click", -8.0)

	repair_tool.tick(delta)
	if in_minigame or in_menu:
		if repair_tool.active:
			repair_tool.stop()
		Game.hud.set_prompt("")
		return
	if repair_tool.active:
		if Input.is_action_just_pressed("repair") or Input.is_action_just_pressed("build_mode") or Input.is_action_just_pressed("reload"):
			repair_tool.stop()
		return

	if mounted != null:
		if Input.is_action_just_pressed("interact"):
			dismount()
		return

	if Input.is_action_just_pressed("build_mode"):
		builder.toggle()
		rig.set_lowered(builder.active)

	if builder.active:
		_build_input()
		Game.hud.set_prompt("")
	else:
		for i in 10:
			if Input.is_action_just_pressed("slot_%d" % ((i + 1) % 10)):
				rig.select_slot(i)
		if Input.is_action_just_pressed("repair"):
			repair_tool.toggle()
			return
		_interaction(delta)


func _build_input() -> void:
	for i in 10:
		var key := "slot_%d" % ((i + 1) % 10)
		if Input.is_action_just_pressed(key):
			builder.select(i)
	if Input.is_action_just_pressed("fire"):
		builder.try_place()
	if Input.is_action_just_pressed("reload"):
		builder.rotate_ghost(1)
	if Input.is_action_just_pressed("dismantle"):
		builder.dismantle()
	if Input.is_action_just_pressed("repair"):
		# put the build tools away and pick up the hammer
		builder.toggle()
		rig.set_lowered(false)
		repair_tool.toggle()


func _find_interactable() -> Node:
	var from := camera.global_position
	var to := from - camera.global_basis.z * 2.8
	var hit := Game.raycast(from, to, Game.L_WORLD | Game.L_BUILD | Game.L_TRAP | Game.L_PLAYER, [get_rid()])
	if hit.is_empty():
		return null
	var c: Node = hit.collider
	if c == self:
		return null
	if c.has_method("get_interact_text") and c.get_interact_text(self) != "":
		return c
	return null


func _interaction(delta: float) -> void:
	var t := _find_interactable()
	if t != interact_target:
		interact_target = t
		e_down = false
	if interact_target == null:
		Game.hud.set_prompt("")
		e_down = false
		return
	Game.hud.set_prompt(interact_target.get_interact_text(self))
	var holdable: bool = interact_target.has_hold()
	if Input.is_action_just_pressed("interact"):
		if holdable:
			e_down = true
			e_hold = 0.0
			e_fired = false
		else:
			interact_target.interact(self)
	if e_down:
		var ht: float = interact_target.hold_time() if interact_target.has_method("hold_time") else HOLD_TIME
		if Input.is_action_pressed("interact"):
			e_hold += delta
			Game.hud.set_hold_progress(e_hold / ht)
			if e_hold >= ht and not e_fired:
				e_fired = true
				e_down = false
				Game.hud.set_hold_progress(0.0)
				interact_target.interact_hold(self)
		else:
			e_down = false
			Game.hud.set_hold_progress(0.0)
			if not e_fired:
				interact_target.interact(self)


# ------------------------------------------------------------- mounting

func mount(m: Node) -> void:
	if mounted != null:
		return
	mounted = m
	m.user = self
	global_position = m.seat_position()
	velocity = Vector3.ZERO
	rig.set_lowered(true)
	rig.visible = false
	Game.hud.set_prompt("")
	Game.hud.toast("[E] to leave the gun")
	Sfx.play("click")


func dismount() -> void:
	if mounted == null:
		return
	if is_instance_valid(mounted):
		Net.act(mounted, "dismount")
		mounted.user = null
		# face the way the gun was pointing
		var fwd: Vector3 = -mounted.camera_transform().basis.z
		yaw = atan2(-fwd.x, -fwd.z)
		pitch = 0.0
	mounted = null
	camera.transform = Transform3D.IDENTITY
	rig.visible = true
	rig.set_lowered(false)
	Sfx.play("click")


# ------------------------------------------------------------- damage

func take_damage(amount: float, from_pos: Vector3) -> void:
	if dead or downed or not Game.started or god:
		return
	health -= amount
	last_hurt = time
	add_shake(0.6 + amount * 0.02)
	var to_src := from_pos - global_position
	var local := global_basis.inverse() * to_src
	view_kick += Vector2(-0.04, -signf(local.x) * 0.05)
	if (health > 0.0 or not Net.online) and time - hurt_snd_t > 0.4:
		hurt_snd_t = time                 # one grunt at a time; going down (_go_down) plays its own
		Sfx.play("hurt", 3.0, 0.1)
	if Game.hud:
		Game.hud.hurt(amount)
	if health <= 0.0:
		if Net.online:
			_go_down()
		else:
			_die()


## A Shade looked at us. No knockback, no red flash: purple veins and a tint
## instead, and no health regen for 10 seconds.
func psychic_hit(amount: float) -> void:
	if dead or downed or not Game.started or god:
		return
	health -= amount
	last_hurt = time
	regen_block = time + 10.0
	add_shake(0.35)
	psy_shake_t = 0.0              # the violent 0.5 s psychic shake (_psy_shake); the hud warps the screen
	psy_seed = Vector3(randf() * TAU, randf() * TAU, -1.0 if randf() < 0.5 else 1.0)
	Sfx.play("hurt", -1.0, 0.1)
	if Game.hud:
		Game.hud.psychic()
	if health <= 0.0:
		if Net.online:
			_go_down()
		else:
			_die()


## The psychic hit's shake: [rotation (pitch, yaw, roll) in radians, camera offset in metres].
## Violent at the hit and still strong at 0.4 s, gone by PSY_SHAKE_TIME (envelope k(2-k)): a first twitch (the head
## snapped back and rolled to one side) under fast, uneven jitter (~11-24 Hz).
func _psy_shake() -> Array:
	if psy_shake_t >= PSY_SHAKE_TIME:
		return [Vector3.ZERO, Vector3.ZERO]
	var t := psy_shake_t
	var k := 1.0 - t / PSY_SHAKE_TIME
	var env := k * (2.0 - k)       # held up through the half second, exactly 0 at its end
	var a := psy_seed.x
	var b := psy_seed.y
	var j := Vector3(sin(t * 113.0 + a) + 0.6 * sin(t * 71.0 + b),
			sin(t * 97.0 + b) + 0.6 * sin(t * 131.0 + a),
			sin(t * 83.0 + a + b) + 0.6 * sin(t * 149.0 + a)) / 1.6
	var tw := exp(-t * 12.0)
	var rot := Vector3(j.x * 0.06 + 0.07 * tw, j.y * 0.055, j.z * 0.09 + psy_seed.z * 0.12 * tw) * env
	var off := Vector3(sin(t * 89.0 + b) * 0.05, sin(t * 107.0 + a) * 0.04, 0.0) * env
	return [rot, off]


## 0 up, 1 downed, 2 dead - sent to teammates.
func net_state() -> int:
	return 2 if dead else (1 if downed else 0)


func _drop_everything() -> void:
	if mounted:
		dismount()
	if in_minigame and Game.hud:
		Game.hud.stop_minigame()
	if in_menu and Game.hud:
		Game.hud.close_shop()
	builder.set_active(false)
	rig.set_lowered(true)
	rig.visible = false


## Co-op: instead of dying you go down and can be revived.
func _go_down() -> void:
	downed = true
	health = 0.0
	bleed = BLEED_TIME
	_drop_everything()
	Sfx.play("hurt", 4.0)
	Game.hud.big_message("YOU ARE DOWN", Color(0.8, 0.05, 0.03), "Hold on - a teammate can revive you")


func _bleed_out() -> void:
	downed = false
	dead = true
	death_t = 0.0
	Game.hud.set_prompt("")
	Game.hud.big_message("YOU BLED OUT", Color(0.6, 0.05, 0.03), "You'll be back when the next wave starts")


func revive() -> void:
	if not downed:
		return
	downed = false
	health = 40.0
	last_hurt = time
	head.position.y = 1.62
	head.rotation = Vector3.ZERO
	rig.visible = true
	rig.set_lowered(false)
	Game.hud.set_prompt("")


## Back on your feet at the start of a wave (co-op).
func respawn() -> void:
	if not dead and not downed:
		return
	dead = false
	downed = false
	health = max_health
	death_t = 0.0
	velocity = Vector3.ZERO
	global_position = Vector3(randf_range(-1.5, 1.5), 0.1, 4.0 + randf_range(-1.0, 1.0))
	head.position.y = 1.62
	head.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	rig.visible = true
	rig.set_lowered(false)
	Game.hud.set_prompt("")
	Game.hud.toast("Back in the fight")


func _die() -> void:
	dead = true
	health = 0.0
	if mounted:
		dismount()
	if in_minigame and Game.hud:
		Game.hud.stop_minigame()
	builder.set_active(false)
	rig.visible = false
	Game.over = true
	Game.hud.game_over()
