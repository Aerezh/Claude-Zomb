extends Node3D
## RPG-7 rocket: flies almost straight, trails smoke and fire, explodes on contact.

var vel := Vector3.ZERO
var life := 0.0
var damage := 650.0
var shooter: Node = null
var source := "player"
var done := false
var trail: CPUParticles3D
var tier := 0     # its ammo tier: gold, diamond and uranium rockets burn their own colours
var light: OmniLight3D


func launch(pos: Vector3, v: Vector3) -> void:
	global_position = pos
	vel = v
	_face()


func _ready() -> void:
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.018
	cm.height = 0.3
	cm.radial_segments = Game.segs(6)
	body.mesh = cm
	body.material_override = Art.mat("olive", Color(0.6, 0.7, 0.5), 2, 2.0)
	body.rotation.x = PI * 0.5
	body.position.z = -0.1
	add_child(body)
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.25, 0.25)
	flame.mesh = q
	flame.material_override = Art.flash_mat
	flame.position.z = 0.12
	add_child(flame)
	trail = CPUParticles3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(0.3, 0.3)
	tq.material = Art.particle_mat
	trail.mesh = tq
	trail.amount = 60
	trail.lifetime = 1.6
	trail.local_coords = false
	trail.direction = Vector3(0, 0, 1)
	trail.spread = 12.0
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.5
	trail.gravity = Vector3(0, 0.4, 0)
	trail.scale_amount_min = 0.6
	trail.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, [Color(1.2, 0.7, 0.3, 0.9), Color(1.8, 1.25, 0.3, 1.0), Color(2.0, 2.05, 2.2, 1.0), Color(0.4, 1.9, 0.5, 1.0)][clampi(tier - 3, 0, 3)] if tier >= 4 else Color(1.2, 0.7, 0.3, 0.9))
	g.add_point(0.15, Color(0.35, 0.33, 0.3, 0.6))
	g.set_color(g.get_point_count() - 1, Color(0.2, 0.2, 0.2, 0.0))
	trail.color_ramp = g
	add_child(trail)
	trail.position.z = 0.15
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 2.5
	light.omni_range = 7.0
	light.shadow_enabled = false      # a small light on a fast rocket: its shadows were redrawn every frame of a flight too quick to see them
	add_child(light)
	light.position.z = 0.25


func _face() -> void:
	if vel.length() > 0.1:
		var up := Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT
		look_at(global_position + vel, up)


func _physics_process(delta: float) -> void:
	if done:
		return
	life += delta
	vel.y -= 1.2 * delta
	var from := global_position
	var to := from + vel * delta
	var ex: Array = []
	if shooter and is_instance_valid(shooter):
		ex.append(shooter.get_rid())
	var hit := Game.raycast(from, to, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, ex)
	if not hit.is_empty():
		_explode(hit.position + hit.normal * 0.1)
		return
	global_position = to
	_face()
	light.light_energy = randf_range(2.0, 3.2)
	if life > 5.0:
		_explode(global_position)


func _explode(pos: Vector3) -> void:
	done = true
	Fx.explosion(pos, 6.5, damage, source, true, tier)
	Fx.flash_light(pos + Vector3.UP, [Color(1.0, 0.5, 0.2), Color(1.0, 0.8, 0.25), Color(0.75, 0.85, 1.0), Color(0.35, 1.0, 0.4)][clampi(tier - 3, 0, 3)], 10.0, 22.0, 0.7, true)
	# leave the smoke trail hanging in the air
	trail.emitting = false
	trail.reparent(Game.world, true)
	Fx.free_later(trail, 2.0)
	queue_free()
