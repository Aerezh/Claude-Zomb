extends Node
## Particles, decals, tracers, flash lights, explosions, physical debris.

var _decals: Array = []
var _debris: Array = []
var _quad: QuadMesh
const MAX_DECALS := 90
const MAX_DEBRIS := 70
# made once and shared (every burst, tracer and glint used to build its own mesh and ramp)
var _pquads := {}           # Vector2(size, additive) -> the particles' QuadMesh
var _fade_ramp: Gradient    # the particles' fade to nothing
var _glint_quad: QuadMesh
var _glint_ramp: Gradient
var _unit_box: BoxMesh      # tracers: one 1 m box, scaled to each streak
# the one transient flash allowed to cast shadows (a shadowed light redraws every caster in its
# range; two blasts' worth at once, an RPG's flash and its mushroom cloud's, is the worst frame)
var _shadow_flash: WeakRef = null


func _ready() -> void:
	_quad = QuadMesh.new()
	_quad.size = Vector2(0.08, 0.08)
	_fade_ramp = Gradient.new()
	_fade_ramp.set_color(0, Color(1, 1, 1, 1))
	_fade_ramp.set_color(1, Color(1, 1, 1, 0))
	_glint_quad = QuadMesh.new()
	_glint_quad.size = Vector2(0.03, 0.03)
	_glint_quad.material = Art.particle_add_mat
	_glint_ramp = Gradient.new()
	_glint_ramp.set_color(0, Color(1, 1, 1, 1))
	_glint_ramp.add_point(0.3, Color(1, 1, 1, 0.2))
	_glint_ramp.add_point(0.5, Color(1, 1, 1, 1))           # a second twinkle
	_glint_ramp.set_color(_glint_ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE


func _particle_quad(size: float, additive: bool) -> QuadMesh:
	var key := Vector2(size, 1.0 if additive else 0.0)
	var q: QuadMesh = _pquads.get(key)
	if q == null:
		q = QuadMesh.new()
		q.size = Vector2(size, size)
		q.material = Art.particle_add_mat if additive else Art.particle_mat
		if _pquads.size() < 512:       # (the sizes in use are a few dozen; never grow without bound)
			_pquads[key] = q
	return q


func _root() -> Node3D:
	return Game.world


func particles(pos: Vector3, dir: Vector3, color: Color, amount: int, speed: float, spread_deg: float, life: float, size: float, gravity: float = -9.8, additive: bool = false) -> void:
	if _root() == null:
		return
	var p := CPUParticles3D.new()
	if OS.has_environment("GP_FXRED"):
		size = 0.35
		color = Color(4, 0, 0, 1)
	p.mesh = _particle_quad(size, additive)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # (see-through puffs cast none anyway: skip them in every shadow pass)
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3(0, 0, -1)
	p.spread = spread_deg
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = color
	p.color_ramp = _fade_ramp
	p.local_coords = false
	_root().add_child(p)
	p.global_position = pos
	if dir.length() > 0.01:
		var up := Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT
		p.look_at(pos + dir, up)
	p.emitting = true
	free_later(p, life + 0.3)
	if OS.has_environment("GP_FXLOG"):
		var pl = Game.player
		print("FXP pos=%s player=%s col=%s" % [str(pos.snapped(Vector3.ONE*0.01)), str(pl.global_position.snapped(Vector3.ONE*0.01)) if pl else "-", str(color)])
		if pl and pos.distance_to(pl.global_position) > 4.0:
			print_stack()


func impact(pos: Vector3, normal: Vector3, kind: String) -> void:
	match kind:
		"metal":
			particles(pos, normal, Color(2.0, 1.4, 0.6), 7, 6.0, 50.0, 0.25, 0.04, -9.8, true)
			flash_light(pos + normal * 0.1, Color(1.0, 0.7, 0.3), 1.2, 2.5, 0.05)
		"wood":
			particles(pos, normal, Color(0.35, 0.25, 0.15), 6, 3.5, 40.0, 0.5, 0.05)
		"sand":
			particles(pos, normal, Color(0.4, 0.35, 0.25), 8, 2.5, 50.0, 0.6, 0.07)
		_:
			particles(pos, normal, Color(0.3, 0.28, 0.24), 7, 3.0, 35.0, 0.55, 0.06)
			particles(pos, normal, Color(0.25, 0.24, 0.22, 0.6), 3, 0.8, 30.0, 1.2, 0.25, 0.3)


func blood(pos: Vector3, dir: Vector3, amount: int = 8) -> void:
	var t0 := Time.get_ticks_usec()
	_blood_inner(pos, dir, amount)
	if Game.hitch_on:
		Game.pa("fx_blood", Time.get_ticks_usec() - t0)


func _blood_inner(pos: Vector3, dir: Vector3, amount: int = 8) -> void:
	particles(pos, -dir + Vector3.UP * 0.2, Color(0.45, 0.02, 0.02), amount, 3.0, 35.0, 0.6, 0.06)
	particles(pos, dir, Color(0.4, 0.02, 0.02), amount, 4.0, 25.0, 0.7, 0.07)
	# splatter on whatever is behind / below
	var hit := Game.raycast(pos, pos + (dir + Vector3.DOWN * 0.6).normalized() * 3.5, Game.L_WORLD | Game.L_BUILD)
	if not hit.is_empty():
		decal(hit.position, hit.normal, "blood", randf_range(0.6, 1.3))


func decal(pos: Vector3, normal: Vector3, tname: String, size: float) -> void:
	var t0 := Time.get_ticks_usec()
	_decal_inner(pos, normal, tname, size)
	if Game.hitch_on:
		Game.pa("fx_decal", Time.get_ticks_usec() - t0)


func _decal_inner(pos: Vector3, normal: Vector3, tname: String, size: float) -> void:
	if _root() == null:
		return
	var d := Decal.new()
	d.texture_albedo = Art.tex[tname]
	d.size = Vector3(size, 0.25, size)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.cull_mask = 1
	# gone once it is under about 1.5 px across (a bullet hole past ~30 m): no cost in the clusters out there
	d.distance_fade_enabled = true
	d.distance_fade_begin = maxf(size * 300.0, 20.0)
	d.distance_fade_length = d.distance_fade_begin * 0.25
	_root().add_child(d)
	var y := normal.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, randf() * TAU), pos)
	_decals.append(d)
	if _decals.size() > MAX_DECALS:
		var old = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Diamond rounds: a trail of white glints scattered along the bullet's path,
## twinkling out over a moment.
func glitter(from: Vector3, to: Vector3, per_m: float = 3.0) -> void:
	if _root() == null or from.distance_to(to) < 0.5:
		return
	var p := CPUParticles3D.new()
	p.mesh = _glint_quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := clampi(int(from.distance_to(to) * per_m), 4, 90)
	var pts := PackedVector3Array()
	for i in n:
		pts.append(from.lerp(to, randf()) - from + Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), randf_range(-0.04, 0.04)))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = pts
	p.amount = n
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.85
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, -0.4, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	p.color = Color(2.2, 2.3, 2.5)
	p.color_ramp = _glint_ramp
	p.local_coords = false
	_root().add_child(p)
	p.global_position = from
	p.emitting = true
	free_later(p, 0.8)


func tracer(from: Vector3, to: Vector3, width: float = 0.015, material: Material = null) -> void:
	if _root() == null or from.distance_to(to) < 0.5:
		return
	var m := MeshInstance3D.new()
	var length_m := from.distance_to(to)
	m.mesh = _unit_box
	m.material_override = material if material else Art.tracer_mat
	if OS.has_environment("GP_FXLOG") and material is StandardMaterial3D:
		print("TRACER col=%s w=%.3f" % [str((material as StandardMaterial3D).albedo_color), width])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root().add_child(m)
	m.global_position = (from + to) * 0.5
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
	m.look_at(to, up)
	m.scale = Vector3(width, width, length_m)
	free_later(m, 0.035)


func flash_light(pos: Vector3, color: Color, energy: float, range_m: float, dur: float, shadows: bool = false) -> void:
	if _root() == null:
		return
	if shadows and shadow_flash_busy():
		shadows = false     # one shadowed flash at a time: this one still lights the room, just casts no shadows
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = shadows
	if shadows:
		_shadow_flash = weakref(l)
	l.light_volumetric_fog_energy = 2.0
	_root().add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## Is the one shadowed transient flash still lit? (Then the next one casts no shadows.)
func shadow_flash_busy() -> bool:
	var l: Light3D = _shadow_flash.get_ref() if _shadow_flash != null else null
	return l != null and l.shadow_enabled and l.is_visible_in_tree() and not l.is_queued_for_deletion()


## A light that flashes on its own (an RPG's mushroom cloud) takes the shadowed flash's place.
func claim_shadow_flash(l: Light3D) -> void:
	if l != null and l.shadow_enabled:
		_shadow_flash = weakref(l)


func shake(amount: float, pos: Vector3 = Vector3.INF) -> void:
	if Game.player == null:
		return
	var a := amount
	if pos != Vector3.INF:
		a *= clampf(1.0 - Game.player.global_position.distance_to(pos) / 25.0, 0.0, 1.0)
	Game.player.add_shake(a)


func debris(mesh: Mesh, material: Material, xform: Transform3D, size: Vector3, vel: Vector3, angvel: Vector3, life: float = 8.0, mass: float = 1.0, layer: int = Game.L_SMALL) -> RigidBody3D:
	var t0 := Time.get_ticks_usec()
	var r := _debris_inner(mesh, material, xform, size, vel, angvel, life, mass, layer)
	if Game.hitch_on:
		Game.pa("fx_debris", Time.get_ticks_usec() - t0)
	return r


func _debris_inner(mesh: Mesh, material: Material, xform: Transform3D, size: Vector3, vel: Vector3, angvel: Vector3, life: float = 8.0, mass: float = 1.0, layer: int = Game.L_SMALL) -> RigidBody3D:
	if _root() == null:
		return null
	var rb := RigidBody3D.new()
	rb.collision_layer = layer
	rb.collision_mask = Game.L_WORLD | Game.L_BUILD | Game.L_DEBRIS
	rb.mass = mass
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size.max(Vector3(0.02, 0.02, 0.02))
	cs.shape = bs
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	_root().add_child(rb)
	rb.global_transform = xform
	rb.linear_velocity = vel
	rb.angular_velocity = angvel
	_debris.append(rb)
	if _debris.size() > MAX_DEBRIS:
		var old = _debris.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	free_later(rb, life)
	return rb


func free_later(n: Node, t: float) -> void:
	var w: WeakRef = weakref(n)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.queue_free())


func explosion(pos: Vector3, radius: float, damage: float, source: String = "player", big: bool = false, tier: int = 0) -> void:
	if big:
		# the RPG: a mushroom cloud, a ground shockwave, and a boom you feel
		var mc := preload("res://scripts/mushroom.gd").new()
		mc.radius = radius
		mc.tier = tier
		if tier >= 6:
			# uranium: the ground where it hit stays hot for ten seconds
			var rz := preload("res://scripts/radiation.gd").new()
			rz.source = source
			Game.world.add_child(rz)
			var gh := Game.raycast(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 3.0, Game.L_WORLD)
			rz.global_position = gh.position if not gh.is_empty() else pos
		Game.world.add_child(mc)
		mc.global_position = pos
		claim_shadow_flash(mc.flash)      # its flash is the blast's one shadowed light (the rocket's own flash then casts none)
		Sfx.play3d_pitched("explosion", pos, 9.0, 0.72, 0.05, 140.0)
		Sfx.play3d_pitched("explosion", pos + Vector3.UP * 4.0, 4.0, 0.5, 0.05, 160.0)      # the deep roll after it
		particles(pos, Vector3.UP, Color(0.2, 0.17, 0.12), 30, 13.0, 60.0, 1.4, 0.1)        # clods of dirt
	else:
		Sfx.play3d("explosion", pos, 6.0, 0.1, 90.0)
		flash_light(pos + Vector3.UP * 0.6, Color(1.0, 0.55, 0.2), 14.0, radius * 3.2, 0.55, true)
		particles(pos, Vector3.UP, Color(2.2, 1.0, 0.3), 26, 9.0, 80.0, 0.45, 0.35, -2.0, true)
		particles(pos, Vector3.UP, Color(0.12, 0.11, 0.1, 0.8), 14, 3.0, 70.0, 2.2, 0.9, 0.6)
		particles(pos, Vector3.UP, Color(0.2, 0.17, 0.12), 20, 10.0, 60.0, 1.2, 0.08)
	var hit := Game.raycast(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 2.0, Game.L_WORLD)
	if not hit.is_empty():
		decal(hit.position, hit.normal, "scorch", radius * 0.9)
	shake(2.4 if big else 1.4, pos)
	# every peer sees (and is hurt by) its own copy of an explosion; only the host's copy damages zombies
	for e in (get_tree().get_nodes_in_group("enemy") if Net.is_host() else []):
		var c: Vector3 = e.global_position + Vector3.UP
		var d := c.distance_to(pos)
		if d < radius:
			var f := 1.0 - d / radius
			var dir := (c - pos + Vector3.UP * 0.8).normalized()
			e.take_hit(damage * (0.35 + 0.65 * f), c, dir, (20.0 if big else 14.0) * f + 4.0, source, true)
	# physics impulses on corpses and debris
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius * 1.3
	q.shape = sph
	q.transform = Transform3D(Basis.IDENTITY, pos)
	q.collision_mask = Game.L_DEBRIS | Game.L_SMALL
	for r in Game.space().intersect_shape(q, 64):
		var body = r.collider
		if body is RigidBody3D:
			if body.get_parent() != null and body.get_parent().has_meta("blasted"):
				continue           # the blast's own kills already got their throw (ragdoll.gd)
			var dv: Vector3 = body.global_position - pos
			var f2 := clampf(1.0 - dv.length() / (radius * 1.3), 0.0, 1.0)
			body.apply_central_impulse((dv.normalized() + Vector3.UP * 0.7) * f2 * body.mass * 9.0)
	if Game.player and not Game.player.dead:
		var pd: float = Game.player.global_position.distance_to(pos)
		if pd < radius * 0.75:
			Game.player.take_damage(40.0 * (1.0 - pd / (radius * 0.75)), pos)


func hide_later(n: Node3D, t: float) -> void:
	var w: WeakRef = weakref(n)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.visible = false)


func call_later(t: float, target: Object, method: String, args: Array = []) -> void:
	var w: WeakRef = weakref(target)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.callv(method, args))
