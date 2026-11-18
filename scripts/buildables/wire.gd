extends "res://scripts/buildables/buildable.gd"
## Barbed wire: zombies can walk through it, but it slows and shreds them.

var area: Area3D
var tick := 0.0


func _build() -> void:
	display_name = "Barbed Wire"
	max_hp = 300.0
	mat_kind = "metal"
	layer = Game.L_TRAP
	var post := Art.mat("darkwood", Color.WHITE, 2)
	var wire := Art.mat("metal", Color(0.6, 0.6, 0.6), 2)
	for x in [-0.95, 0.0, 0.95]:
		for z in [-0.3, 0.3]:
			add_box(Vector3(0.07, 0.9, 0.07), Vector3(x, 0.45, z), post, Vector3(z * 0.5, 0, 0))
	for i in 9:
		var y := 0.15 + (i % 3) * 0.3
		var z := -0.3 + (i / 3) * 0.3
		add_box(Vector3(2.0, 0.02, 0.02), Vector3(0, y, z), wire, Vector3(0.4 * ((i % 2) * 2 - 1), 0, 0.12 * ((i % 2) * 2 - 1)))
	for i in 6:
		add_box(Vector3(0.02, 0.02, 0.8), Vector3(-0.8 + i * 0.32, 0.5, 0), wire, Vector3(0.7, 0.5, 0))
	add_shape(Vector3(2.0, 0.9, 0.7), Vector3(0, 0.45, 0))


func _on_placed() -> void:
	area = Area3D.new()
	area.collision_layer = 0
	area.collision_mask = Game.L_ENEMY
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.2, 0.9)
	cs.shape = bs
	cs.position = Vector3(0, 0.6, 0)
	area.add_child(cs)
	add_child(area)


func _physics_process(delta: float) -> void:
	if ghost or area == null or Net.is_client():
		return
	tick -= delta
	for e in area.get_overlapping_bodies():
		if e.has_method("apply_slow"):
			e.apply_slow(0.5)
	if tick <= 0.0:
		tick = 0.45
		for e in area.get_overlapping_bodies():
			if e.has_method("take_hit"):
				e.take_hit(9.0, e.global_position + Vector3.UP * 0.6, Vector3.UP * 0.1, 0.6, "def:" + owner_source)
				take_damage(6.0)
				if hp <= 0.0:
					return
