extends StaticBody3D
## Gunsmith's workbench: grips, stocks, and the bullet forge.

const Kit = preload("res://scripts/props_kit.gd")
const Merge = preload("res://scripts/merge_parts.gd")

const TIER_COLORS := [Color(0.42, 0.42, 0.45), Color(0.85, 0.45, 0.22), Color(0.62, 0.66, 0.72), Color(0.9, 0.92, 0.96), Color(1.0, 0.76, 0.18), Color(0.75, 0.97, 1.0), Color(0.04, 0.05, 0.04)]


func _ready() -> void:
	collision_layer = Game.L_WORLD
	var wood := Art.mat("wood", Color(1.1, 1.0, 0.9), 2, 1.5)
	var dark := Art.mat("darkwood", Color.WHITE, 2, 1.5)
	var metal := Art.mat("gunmetal", Color.WHITE, 2, 2.0)
	var steel := Art.mat("metal", Color.WHITE, 2, 2.0)
	_box(Vector3(1.8, 0.08, 0.75), Vector3(0, 0.9, 0), wood)
	for x in [-0.82, 0.82]:
		for z in [-0.3, 0.3]:
			_box(Vector3(0.08, 0.9, 0.08), Vector3(x, 0.45, z), dark)
	_box(Vector3(1.7, 0.04, 0.65), Vector3(0, 0.25, 0), dark)
	# the top is three planks (seams between), with a steel edge along the front
	for z in [-0.125, 0.125]:
		_box(Vector3(1.81, 0.004, 0.012), Vector3(0, 0.942, z), dark)
	_box(Vector3(1.8, 0.03, 0.02), Vector3(0, 0.925, 0.38), steel)
	# a bank of drawers under the top, with pull handles
	for k in 3:
		var x := -0.55 + k * 0.55
		_box(Vector3(0.48, 0.16, 0.02), Vector3(x, 0.77, 0.33), wood)
		Kit.rod(self, Vector3(x - 0.07, 0.77, 0.36), Vector3(x + 0.07, 0.77, 0.36), 0.008, steel)
		for e in [-0.07, 0.07]:
			Kit.rod(self, Vector3(x + e, 0.77, 0.34), Vector3(x + e, 0.77, 0.36), 0.006, steel)
	_box(Vector3(1.66, 0.04, 0.6), Vector3(0, 0.68, 0.0), dark)
	# braces across the legs, bolted
	for z in [-0.3, 0.3]:
		_box(Vector3(1.6, 0.06, 0.03), Vector3(0, 0.45, z), dark)
	for x in [-0.82, 0.82]:
		for z in [-0.3, 0.3]:
			Kit.bolt(self, Vector3(x, 0.45, z + signf(z) * 0.045), Vector3(0, 0, signf(z)), steel, 0.01)
	# pegboard holes and a shelf on the back board
	for i in 9:
		for j in 4:
			_box(Vector3(0.012, 0.012, 0.004), Vector3(-0.8 + i * 0.2, 1.08 + j * 0.2, -0.338), Art.mat("white", Color(0.05, 0.04, 0.03), 2))
	_box(Vector3(1.7, 0.03, 0.14), Vector3(0, 1.82, -0.29), dark)
	for k in 4:
		var tin := Kit.rod(self, Vector3(-0.7 + k * 0.17, 1.835, -0.29), Vector3(-0.7 + k * 0.17, 1.93, -0.29), 0.04, Art.mat("rust", Color(0.8, 0.75, 0.7), 2, 2.0), 12)
		tin.rotation.y = k
	# back board with tools
	_box(Vector3(1.8, 0.9, 0.04), Vector3(0, 1.4, -0.36), dark)
	for k in 5:
		_box(Vector3(0.03, 0.25 + k * 0.03, 0.02), Vector3(-0.6 + k * 0.14, 1.5, -0.33), steel, Vector3(0, 0, 0.15 * (k - 2)))
	_box(Vector3(0.3, 0.08, 0.03), Vector3(0.45, 1.65, -0.33), metal)
	_box(Vector3(0.06, 0.2, 0.03), Vector3(0.45, 1.52, -0.33), metal)
	# vise
	_box(Vector3(0.16, 0.1, 0.12), Vector3(0.6, 0.99, 0.15), metal)
	_box(Vector3(0.04, 0.12, 0.14), Vector3(0.51, 1.04, 0.15), steel)
	_box(Vector3(0.18, 0.02, 0.02), Vector3(0.62, 1.0, 0.24), steel)
	Kit.rod(self, Vector3(0.62, 0.99, 0.2), Vector3(0.62, 0.99, 0.32), 0.01, steel)             # the vise screw
	Kit.rod(self, Vector3(0.54, 0.99, 0.32), Vector3(0.7, 0.99, 0.32), 0.007, steel)            # its tommy bar
	# a stripped rifle receiver in the vise
	_box(Vector3(0.45, 0.06, 0.05), Vector3(0.38, 1.08, 0.15), metal)
	# the seven bullet tiers on display; uranium glows
	for k in 7:
		var c: Color = TIER_COLORS[k]
		var em := Color(0.2, 1.1, 0.25) if k == 6 else (Color(0.15, 0.25, 0.3) if k == 5 else Color.BLACK)
		var m := Art.mat("white", c, 2, 1.0, em)
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.006
		cm.bottom_radius = 0.014
		cm.height = 0.07
		cm.radial_segments = Game.segs(6)
		b.mesh = cm
		b.material_override = m
		add_child(b)
		b.position = Vector3(-0.7 + k * 0.08, 0.98, 0.22)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.3, 1.0, 0.35)
	glow.light_energy = 0.25
	glow.omni_range = 0.8
	add_child(glow)
	glow.position = Vector3(-0.22, 1.05, 0.22)
	# hanging work lamp
	# an enamel shade on a flex, a bulb glowing under it
	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.04
	sm.bottom_radius = 0.16
	sm.height = 0.1
	sm.radial_segments = Game.segs(12)
	sm.rings = 1
	shade.mesh = sm
	shade.material_override = Art.mat("olive", Color(0.6, 0.7, 0.55), 2, 2.0)
	add_child(shade)
	shade.position = Vector3(0, 1.9, 0.0)
	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.04
	bm.height = 0.08
	bm.radial_segments = 12
	bm.rings = 6
	bulb.mesh = bm
	bulb.material_override = Art.lamp_mat
	add_child(bulb)
	bulb.position = Vector3(0, 1.84, 0.0)
	Kit.rod(self, Vector3(0, 1.95, 0), Vector3(0, 2.3, -0.05), 0.006, Art.mat("polymer", Color.WHITE, 2, 1.0), 6)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.shadow_enabled = true
	add_child(l)
	l.position = Vector3(0, 1.75, 0.05)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, 1.0, 0.8)
	cs.shape = bs
	cs.position.y = 0.5
	add_child(cs)
	# one mesh per material: the bench never moves
	Merge.merge(self)


func _box(size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = m
	add_child(mi)
	mi.position = pos
	mi.rotation = rot
	return mi


func get_interact_text(_p: Node) -> String:
	return "Gunsmith Bench\n[E] Upgrade weapons"


func has_hold() -> bool:
	return false


func interact(_p: Node) -> void:
	Sfx.play("reload", -4.0)
	Game.hud.open_shop("upgrades", self)


func on_shop_closed() -> void:
	pass
