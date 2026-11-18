extends Node
## Hammer repairs. Look at a damaged structure and press V: the gun goes down,
## a hammer comes up, and a glowing weak spot appears on the structure. Every
## swing (LMB, or hold it) knocks some health back in and costs a few points.
## Hit the weak spot and the swing counts three times over for the same price;
## the spot then jumps somewhere else on the structure. Chain them for a streak.

const RANGE := 3.5
const SWING_CD := 0.5
const STEP := 0.06          # one ordinary swing restores 6% of the structure
const CRIT := 3.0           # a weak-spot hit restores three times that

var player: Node
var active := false
var target: Node3D = null
var hammer: Node3D
var spot: Node3D
var spot_ring: MeshInstance3D
var spot_local := Vector3.ZERO
var spot_normal := Vector3.BACK
var spot_age := 0.0
var cd := 0.0
var swing_t := 0.0
var streak := 0
var away_t := 0.0
var flash_t := 0.0


func _ready() -> void:
	_build_hammer()
	_build_spot()


# ------------------------------------------------------------------ start / stop

## V pressed: start repairing whatever we're looking at (or stop if we already are).
func toggle() -> void:
	if active:
		stop()
		return
	var b := _looked_at()
	if b == null:
		Game.hud.toast("Look at a structure to repair it")
		return
	if b.hp >= b.max_hp:
		Game.hud.toast("%s is undamaged" % b.display_name)
		return
	target = b
	active = true
	streak = 0
	away_t = 0.0
	cd = 0.15
	player.rig.set_lowered(true)
	hammer.visible = true
	_move_spot()
	spot.visible = true
	Sfx.play("click", -6.0)


func stop() -> void:
	if not active:
		return
	active = false
	target = null
	hammer.visible = false
	spot.visible = false
	player.rig.set_lowered(false)
	Game.hud.set_prompt("")


func _looked_at() -> Node3D:
	var cam: Camera3D = player.camera
	var from := cam.global_position
	var hit := Game.raycast(from, from - cam.global_basis.z * RANGE, Game.L_WORLD | Game.L_BUILD | Game.L_TRAP, [player.get_rid()])
	if hit.is_empty() or not hit.collider.is_in_group("buildable"):
		return null
	return hit.collider


# ------------------------------------------------------------------ per frame

func tick(delta: float) -> void:
	cd -= delta
	_animate_hammer(delta)
	if not active:
		return
	if target == null or not is_instance_valid(target) or target.hp <= 0.0 or player.dead or player.downed or player.in_menu or player.mounted != null:
		stop()
		return
	if target.hp >= target.max_hp:
		Game.hud.toast("%s repaired" % target.display_name)
		Sfx.play("good", -4.0, 0.0)
		stop()
		return
	# walk away or look away for a moment and you put the hammer down
	if _looked_at() != target or player.global_position.distance_to(target.global_position) > RANGE + 1.5:
		away_t += delta
		if away_t > 1.0:
			stop()
			return
	else:
		away_t = 0.0
	spot_age += delta
	if spot_age > 3.5:
		_move_spot()                        # it doesn't wait forever
	_place_spot(delta)
	if Input.is_action_pressed("fire") and cd <= 0.0 and not Game.player.in_menu:
		_swing()
	var cost := _swing_cost()
	var txt := "REPAIR  %s  %d/%d     [LMB] swing  (%s)     hit the glowing spot: x3     [V] done" % [
		target.display_name, int(ceil(target.hp)), int(target.max_hp), ("%d pts" % cost) if cost > 0 else "free"]
	if streak >= 2:
		txt += "\nSTREAK x%d" % streak
	Game.hud.set_prompt(txt)


func _swing_cost() -> int:
	if target == null or int(target.cost) <= 0:
		return 0
	return maxi(1, int(ceil(STEP * float(target.cost) * 0.5)))


func _swing() -> void:
	cd = SWING_CD
	swing_t = 0.32
	var cam: Camera3D = player.camera
	var from := cam.global_position
	var hit := Game.raycast(from, from - cam.global_basis.z * (RANGE + 0.5), Game.L_WORLD | Game.L_BUILD | Game.L_TRAP, [player.get_rid()])
	if hit.is_empty() or hit.collider != target:
		Sfx.play("swipe", -10.0, 0.15)      # a whiff
		return
	var cost := _swing_cost()
	if cost > 0 and Game.points < cost:
		Game.hud.toast("Need %d points to keep repairing" % cost)
		Sfx.play("bad", -6.0)
		return
	if cost > 0:
		Game.spend(cost)
	var crit: bool = (hit.position as Vector3).distance_to(spot.global_position) < 0.24
	var heal: float = float(target.max_hp) * STEP * (CRIT if crit else 1.0)
	# predict locally; the host's number wins
	target.hp = minf(target.hp + heal, target.max_hp)
	Net.act(target, "heal", heal)
	target.shake_t = 0.1
	player.rig.rv += Vector3(0.4, 0.0, 0.0)
	if crit:
		streak += 1
		flash_t = 0.25
		Sfx.play("perfect", -2.0, 0.0)
		Sfx.play3d("build", hit.position, 0.0, 0.1, 20.0)
		Fx.particles(hit.position, hit.normal, Color(2.0, 1.2, 0.3), 14, 3.5, 60.0, 0.35, 0.03, -6.0, true)
		Game.hud.hitmarker(true, true)
		_move_spot()
	else:
		streak = 0
		Sfx.play3d("build", hit.position, -4.0, 0.2, 20.0)
		Fx.impact(hit.position, hit.normal, target.mat_kind)


# ------------------------------------------------------------------ weak spot

## Pick a new spot on the face of the structure that's turned toward us.
func _move_spot() -> void:
	spot_age = 0.0
	if target == null:
		return
	var aabb := AABB()
	var first := true
	for c in target.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var sz: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
			var bb := AABB((c as CollisionShape3D).position - sz * 0.5, sz)
			aabb = bb if first else aabb.merge(bb)
			first = false
	if first:
		aabb = AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.5, 1))
	var to_cam: Vector3 = target.global_basis.inverse() * (player.camera.global_position - target.global_position)
	var faces := [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	var best: Vector3 = faces[0]
	for f in faces:
		if (f as Vector3).dot(to_cam) > best.dot(to_cam):
			best = f
	spot_normal = best
	var c := aabb.get_center()
	var h := aabb.size * 0.5
	var p := c + best * (h * best.abs()) + best * 0.03
	var lo := clampf(0.35 - c.y, -h.y * 0.75, 0.0)
	var y := randf_range(maxf(-h.y * 0.75, lo), minf(h.y * 0.75, 1.9 - c.y))
	if absf(best.x) > 0.5:
		p += Vector3(0, y, randf_range(-h.z, h.z) * 0.75)
	else:
		p += Vector3(randf_range(-h.x, h.x) * 0.75, y, 0)
	spot_local = p
	_place_spot(0.0)


func _place_spot(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var n: Vector3 = (target.global_basis * spot_normal).normalized()
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(n).normalized()
	spot.global_transform = Transform3D(Basis(x, n.cross(x), n), target.global_transform * spot_local)
	flash_t = maxf(flash_t - delta, 0.0)
	var pulse := 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.012)
	spot_ring.scale = Vector3.ONE * pulse * (1.0 + flash_t * 2.0)


func _build_spot() -> void:
	spot = Node3D.new()
	spot.top_level = true
	add_child(spot)
	spot.visible = false
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.4, 1.3, 0.25)
	glow.disable_fog = true
	glow.no_depth_test = true
	glow.render_priority = 5
	spot_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.15
	tm.rings = Game.rings(12)
	tm.ring_segments = 8
	spot_ring.mesh = tm
	spot_ring.material_override = glow
	spot_ring.rotation.x = PI * 0.5
	spot.add_child(spot_ring)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	sm.radial_segments = Game.segs(6)
	sm.rings = Game.rings(3)
	core.mesh = sm
	core.material_override = glow
	spot.add_child(core)
	for m in [spot_ring, core]:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ hammer

func _build_hammer() -> void:
	var rig: Node3D = player.rig
	hammer = Node3D.new()
	rig.add_child(hammer)
	hammer.position = Vector3(0.16, -0.2, -0.36)
	hammer.scale = Vector3.ONE * 0.9
	var wood := Art.mat("wood", Color(0.85, 0.7, 0.55), 2, 2.0)
	var steel := Art.mat("blued", Color.WHITE, 2, 1.2)
	var grip := Art.mat("polymer", Color.WHITE, 2, 1.2)
	var head := Node3D.new()
	hammer.add_child(head)
	_part(head, Vector3(0.026, 0.3, 0.03), Vector3(0, 0.12, 0), wood)          # handle
	_part(head, Vector3(0.032, 0.1, 0.036), Vector3(0, 0.0, 0), grip)          # grip wrap
	_part(head, Vector3(0.04, 0.045, 0.13), Vector3(0, 0.28, -0.02), steel)    # head
	_part(head, Vector3(0.048, 0.05, 0.03), Vector3(0, 0.28, -0.09), steel)    # striking face
	_part(head, Vector3(0.03, 0.02, 0.07), Vector3(0, 0.29, 0.07), steel, Vector3(0.5, 0, 0))   # claw
	# a gloved hand round the grip
	_part(head, Vector3(0.05, 0.075, 0.06), Vector3(0.0, 0.0, 0.0), Art.mat("glove", Color.WHITE, 2, 3.0))
	_part(head, Vector3(0.07, 0.07, 0.25), Vector3(0.02, -0.06, 0.16), Art.mat("cloth", Color(0.55, 0.6, 0.42), 2, 2.0), Vector3(-0.5, 0, 0))
	head.name = "head"
	rig.call("_vmify", hammer)
	hammer.visible = false


func _part(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = m
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos
	mi.rotation = rot


func _animate_hammer(delta: float) -> void:
	if not hammer.visible:
		return
	var head: Node3D = hammer.get_node("head")
	swing_t = maxf(swing_t - delta, 0.0)
	var a := 0.35        # resting, raised a little
	if swing_t > 0.0:
		var u := 1.0 - swing_t / 0.32
		a = lerpf(0.9, -0.7, clampf(u / 0.35, 0.0, 1.0)) if u < 0.35 else lerpf(-0.7, 0.35, clampf((u - 0.35) / 0.65, 0.0, 1.0))
	head.rotation.x = lerpf(head.rotation.x, a, 1.0 - exp(-30.0 * delta))
	var bob := sin(Time.get_ticks_msec() * 0.003) * 0.004
	hammer.position = Vector3(0.16, -0.2 + bob, -0.36)
