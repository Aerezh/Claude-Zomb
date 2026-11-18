extends Node3D
## Physics ragdoll built from a dead zombie's body parts (rigid bodies + pin joints).

static var active: Array = []
const MAX_RAGDOLLS := 12

var bodies: Array[RigidBody3D] = []
var eyes: Array[MeshInstance3D] = []
var life := 0.0
var frozen := false
var sleep_armed := false

const MASS := {"hips": 12.0, "chest": 16.0, "head": 4.0, "arm_l": 2.5, "arm_r": 2.5, "fore_l": 2.0, "fore_r": 2.0,
	"leg_l": 6.0, "leg_r": 6.0, "shin_l": 4.0, "shin_r": 4.0}


## Turn one body part (pivot + its meshes) into a rigid body under `parent`.
static func body_from(parent: Node, pivot: Node3D, meshes: Array, mass: float, vel: Vector3) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = Game.L_DEBRIS
	rb.collision_mask = Game.L_WORLD | Game.L_BUILD | Game.L_DEBRIS
	rb.mass = mass
	rb.linear_damp = 0.25
	rb.angular_damp = 3.0
	rb.can_sleep = false
	rb.add_to_group("gore")
	parent.add_child(rb)
	rb.global_transform = pivot.global_transform.orthonormalized()
	for m in meshes:
		var mi: MeshInstance3D = m
		if not is_instance_valid(mi):
			continue
		mi.reparent(rb, true)
		if mi.material_override is ShaderMaterial:
			mi.set_instance_shader_parameter("flash", Vector4.ZERO)
		if mi.has_meta("nocol"):
			continue
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var ab := mi.mesh.get_aabb()
		bs.size = (ab.size * mi.scale.abs()).max(Vector3(0.03, 0.03, 0.03)) * 0.9
		cs.shape = bs
		cs.transform = mi.transform.orthonormalized() * Transform3D(Basis.IDENTITY, ab.get_center() * mi.scale)
		rb.add_child(cs)
	rb.linear_velocity = vel
	return rb


## fx flags: 1 the head comes off, 2 the head explodes, 4 the limb that was hit tears off,
## 8 killed by a blast (the body is thrown), 16 burnt to death (charred, smouldering; no gibs).
func build(e: Node, dir: Vector3, force: float, hit_part: String, hit_pos: Vector3, fx: int) -> void:
	var pop_head := (fx & 1) != 0
	if fx & 2:
		_explode_head(e, dir)
	active.append(self)
	while active.size() > MAX_RAGDOLLS:
		var old = active.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var vel: Vector3 = e.velocity
	vel.y = maxf(vel.y, 0.0)
	vel = Vector3(vel.x, 0.0, vel.z).limit_length(1.5) + Vector3(0, minf(vel.y, 1.0), 0)
	var rbs := {}
	for pname in e.pivots:
		if e.severed.has(pname):
			continue
		for m in e.part_meshes[pname]:
			if is_instance_valid(m) and m.has_meta("eye"):
				eyes.append(m)
		var rb := body_from(self, e.pivots[pname], e.part_meshes[pname], float(MASS.get(pname, 3.0)) * e.s, vel)
		rbs[pname] = rb
		bodies.append(rb)
	# joints: each part pinned to its parent at the child's pivot
	for pname in rbs:
		if not e.PARENT.has(pname):
			continue
		var par: String = e.PARENT[pname]
		if not rbs.has(par):
			continue
		var child: RigidBody3D = rbs[pname]
		if (fx & 4) and pname == hit_part and pname != "head":
			# the killing shot tears this limb away
			child.apply_central_impulse((dir + Vector3.UP * 0.6).normalized() * 6.0 * e.s)
			child.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
			Fx.blood(child.global_position, dir, 16)
			continue
		if pname == "head" and pop_head:
			child.apply_central_impulse((dir + Vector3.UP * 1.2).normalized() * 9.0)
			child.angular_velocity = Vector3(randf_range(-15, 15), randf_range(-15, 15), randf_range(-15, 15))
			_neck_spurt(rbs["chest"])
			continue
		var j := PinJoint3D.new()
		add_child(j)
		j.global_position = child.global_position
		j.node_a = j.get_path_to(rbs[par])
		j.node_b = j.get_path_to(child)
	if (fx & 2) and rbs.has("chest"):
		_neck_spurt(rbs["chest"])
	if fx & 16:
		_charred(rbs)
	var hit_rb: RigidBody3D = rbs.get(hit_part, rbs.get("chest"))
	# enough to fold the body over the shot, never enough to throw it: the
	# corpse lands within about an arm's length of where it stood
	var f := minf(force, 8.0)
	var imp := dir.normalized() * (f * 1.6 + 3.0)
	hit_rb.apply_impulse(imp, hit_pos - hit_rb.global_position)
	(rbs["chest"] as RigidBody3D).apply_central_impulse(dir.normalized() * f * 0.6)
	# killed by a blast: the whole body is thrown up and away from it
	if fx & 8:
		set_meta("blasted", true)
		var speed := 3.0 + minf(force, 24.0) * 0.3
		var away := (Vector3(dir.x, 0, dir.z).normalized() * 0.85 + Vector3.UP * 0.75).normalized()
		for k in rbs:
			var rb: RigidBody3D = rbs[k]
			rb.linear_velocity = away * speed * randf_range(0.9, 1.1) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
			rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-6, 6))
	# knock the feet out so corpses never stay balanced on stiff legs
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	for leg in ["shin_l", "shin_r"]:
		if rbs.has(leg):
			var lr: RigidBody3D = rbs[leg]
			var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.2
			lr.apply_impulse(-flat * 2.0 * e.s + side, Vector3(0, -0.4 * e.s, 0))


## The head bursts: its meshes are gone, a spray of blood, bone and brain
## chunks flies out along the shot, and the neck pumps.
func _explode_head(e: Node, dir: Vector3) -> void:
	var piv: Node3D = e.pivots["head"]
	var c: Vector3 = piv.global_position + Vector3.UP * 0.12 * e.s
	for m in e.part_meshes["head"]:
		if is_instance_valid(m):
			m.queue_free()
	e.part_meshes["head"] = []
	e.severed["head"] = true
	Fx.blood(c, dir, 40)
	Fx.blood(c, Vector3.UP, 20)
	Fx.particles(c, dir, Color(0.4, 0.02, 0.02), 40, 6.0, 70.0, 0.9, 0.05)
	var mats := [Art.wet_mat("flesh", Color(0.7, 0.12, 0.1)), Art.wet_mat("white", Color(0.62, 0.57, 0.44)), Art.wet_mat("flesh", Color(0.85, 0.45, 0.42)), Art.mat("zskin", Color.WHITE, 0, 1.0)]
	for i in 12:
		var bm := SphereMesh.new()                  # lumpy chunks (a squashed sphere), not little boxes
		var gs := Vector3(randf_range(0.025, 0.07), randf_range(0.02, 0.05), randf_range(0.025, 0.06))
		bm.radius = 0.5
		bm.height = 1.0
		bm.radial_segments = 10
		bm.rings = 5
		bm.set_meta("gib_size", gs)
		var v := (dir.normalized() * randf_range(2.0, 6.0) + Vector3(randf_range(-2, 2), randf_range(1.0, 4.0), randf_range(-2, 2)))
		var gib := Fx.debris(bm, mats[i % mats.size()], Transform3D(Basis(), c + Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.06, 0.06))), gs, v, Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)), 12.0, 0.05)
		if gib:
			(gib.get_child(1) as Node3D).scale = gs     # the chunk's lumpy shape
	Sfx.play3d("headshot", c, 4.0, 0.05)
	Sfx.play3d("hit", c, 2.0, 0.2)


## Burnt to death (THE BRAZIER): blackened all over, smoking and smouldering for a while.
func _charred(rbs: Dictionary) -> void:
	for k in rbs:
		for c in (rbs[k] as Node).get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override is ShaderMaterial:
				(c as MeshInstance3D).set_instance_shader_parameter("flash", Vector4(0.05, 0.035, 0.03, 0.72))
	var torso: RigidBody3D = rbs.get("chest", rbs.get("hips"))
	if torso == null:
		return
	for k in 2:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.05, 0.05) if k == 0 else Vector2(0.35, 0.35)
		q.material = Art.particle_add_mat if k == 0 else Art.particle_mat
		p.mesh = q
		p.amount = 14 if k == 0 else 10
		p.lifetime = 0.9 if k == 0 else 2.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.2
		p.direction = Vector3.UP
		p.spread = 25.0
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.2 if k == 0 else 0.6
		p.gravity = Vector3(0, 0.6 if k == 0 else 0.4, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3 if k == 0 else 2.2
		p.color = Color(2.0, 1.0, 0.3) if k == 0 else Color(0.1, 0.09, 0.08, 0.45)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1 if k == 0 else 0))
		g.add_point(0.2, Color(1, 1, 1, 1))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		p.color_ramp = g
		p.local_coords = false
		torso.add_child(p)
		p.emitting = true
		Fx.call_later(4.0, p, "set_emitting", [false])


func _neck_spurt(torso_rb: RigidBody3D) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.material = Art.particle_mat
	p.mesh = q
	p.amount = 30
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9.8, 0)
	p.color = Color(0.45, 0.02, 0.02)
	p.local_coords = false
	torso_rb.add_child(p)
	p.position = Vector3(0, 0.58, 0)
	p.emitting = true
	Fx.call_later(2.0, p, "set_emitting", [false])


func _physics_process(delta: float) -> void:
	life += delta
	if life > 0.5 and eyes.size() > 0:
		for m in eyes:
			if is_instance_valid(m):
				m.material_override = Art.eye_dead_mat
		eyes.clear()
	if life > 2.5 and not sleep_armed:
		sleep_armed = true
		for b in bodies:
			if is_instance_valid(b):
				b.can_sleep = true
	if not frozen and life > 12.0:
		frozen = true
		for b in bodies:
			if is_instance_valid(b):
				b.freeze = true
	if life > 40.0:
		queue_free()


func _exit_tree() -> void:
	active.erase(self)
