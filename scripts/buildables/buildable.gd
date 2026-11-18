extends StaticBody3D
## Base class for everything the player can build. Handles health, damage,
## physical destruction into debris, repair and refunds. Simple structures
## (walls, sandbags) are built here; specialised ones extend this script.

var kind := "wood_wall"
var ghost := false
var max_hp := 400.0
var hp := 400.0
var cost := 0
var mat_kind := "wood"
var display_name := "Structure"
var visual: Node3D
var meshes: Array[MeshInstance3D] = []
var shake_t := 0.0
var flash_t := 0.0
var layer := Game.L_BUILD
var _last_flash := Vector4(-1, -1, -1, -1)
var net_id := 0
var owner_source := "player"

const Merge = preload("res://scripts/merge_parts.gd")
# the structures with nothing that moves: drawn as one mesh per material (the
# turrets, the door and the floodlight keep their parts)
const MERGED := ["wood_wall", "steel_wall", "sandbags", "house_wall", "house_window", "wire", "ammo_crate"]


func _ready() -> void:
	visual = Node3D.new()
	add_child(visual)
	_build()
	if ghost:
		collision_layer = 0
		collision_mask = 0
		return
	add_to_group("buildable")
	collision_layer = layer
	collision_mask = 0
	hp = max_hp
	if kind in MERGED:
		_merge_static()
	_on_placed()


func _build() -> void:
	match kind:
		"wood_wall":
			_build_wood_wall()
		"steel_wall":
			_build_steel_wall()
		"sandbags":
			_build_sandbags()
		"house_wall":
			_build_house_wall(false)
		"house_window":
			_build_house_wall(true)


func _on_placed() -> void:
	pass


# ------------------------------------------------------------- helpers

func add_box(size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = material
	(parent if parent else visual).add_child(mi)
	mi.position = pos
	mi.rotation = rot
	meshes.append(mi)
	return mi


func add_cyl(r: float, h: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, parent: Node3D = null, segs: int = 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = Game.segs(segs)
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material
	(parent if parent else visual).add_child(mi)
	mi.position = pos
	mi.rotation = rot
	meshes.append(mi)
	return mi


## One mesh per material under `visual` (it shakes and flashes like the parts).
## The parts stay, hidden, for the debris the structure breaks into.
func _merge_static() -> void:
	meshes.append_array(Merge.merge(visual, _merge_skip(), true))


## Nodes whose parts come and go or move (left out of the merge).
func _merge_skip() -> Array:
	return []


func add_shape(size: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	add_child(cs)
	return cs


# ------------------------------------------------------------- simple builds

func _build_wood_wall() -> void:
	display_name = "Wooden Wall"
	max_hp = 450.0
	mat_kind = "wood"
	var wood := Art.mat("wood", Color.WHITE, 2)
	var dark := Art.mat("darkwood", Color.WHITE, 2)
	add_box(Vector3(0.14, 2.5, 0.14), Vector3(-0.93, 1.25, 0.06), dark)
	add_box(Vector3(0.14, 2.5, 0.14), Vector3(0.93, 1.25, 0.06), dark)
	var r := RandomNumberGenerator.new()
	r.seed = get_instance_id()
	for i in 5:
		add_box(Vector3(2.0 + r.randf_range(-0.05, 0.1), 0.44, 0.07), Vector3(r.randf_range(-0.04, 0.04), 0.25 + i * 0.49, -0.04), wood, Vector3(0, 0, r.randf_range(-0.03, 0.03)))
	add_box(Vector3(2.5, 0.16, 0.06), Vector3(0, 1.25, 0.04), dark, Vector3(0, 0, 0.9))
	add_shape(Vector3(2.0, 2.5, 0.25), Vector3(0, 1.25, 0))


func _build_steel_wall() -> void:
	display_name = "Steel Wall"
	max_hp = 1100.0
	mat_kind = "metal"
	var metal := Art.mat("metal", Color(0.85, 0.85, 0.9), 2)
	var dark := Art.mat("gunmetal", Color.WHITE, 2)
	add_box(Vector3(1.96, 2.45, 0.1), Vector3(0, 1.25, 0), metal)
	for y in [0.15, 1.25, 2.4]:
		add_box(Vector3(2.0, 0.12, 0.18), Vector3(0, y, 0), dark)
	for x in [-0.95, 0.95]:
		add_box(Vector3(0.12, 2.5, 0.2), Vector3(x, 1.25, 0), dark)
	add_box(Vector3(0.25, 0.06, 0.12), Vector3(0.3, 1.8, -0.06), dark)
	add_shape(Vector3(2.0, 2.5, 0.25), Vector3(0, 1.25, 0))


func _build_sandbags() -> void:
	display_name = "Sandbags"
	max_hp = 650.0
	mat_kind = "sand"
	var bag := Art.mat("sandbag", Color.WHITE, 2, 0.5)
	var r := RandomNumberGenerator.new()
	r.seed = get_instance_id()
	for row in 3:
		var n := 4 if row % 2 == 0 else 3
		var w := 2.0 / 4.0
		for i in n:
			var x := -0.75 + i * w + (0.25 if row % 2 == 1 else 0.0)
			for depth in [-0.15, 0.15]:
				add_box(Vector3(w * 0.98, 0.3, 0.3), Vector3(x, 0.15 + row * 0.3, depth), bag, Vector3(r.randf_range(-0.04, 0.04), r.randf_range(-0.1, 0.1), r.randf_range(-0.04, 0.04)))
	add_shape(Vector3(2.0, 0.95, 0.6), Vector3(0, 0.475, 0))


## Weathered timber siding for the houses out in the dark. The window version
## has been boarded up from the inside. Part of the map, but just as breakable.
func _build_house_wall(window: bool) -> void:
	display_name = "Boarded Window" if window else "House Wall"
	max_hp = 480.0 if window else 650.0
	mat_kind = "wood"
	var siding := Art.mat("wood", Color(0.62, 0.56, 0.5), 2, 1.0)
	var dark := Art.mat("darkwood", Color(0.8, 0.75, 0.7), 2, 1.0)
	var r := RandomNumberGenerator.new()
	r.seed = int(global_position.x * 13.0 + global_position.z * 7.0) if is_inside_tree() else get_instance_id()
	for i in 9:
		var y := 0.15 + i * 0.3
		if window and y > 0.9 and y < 2.0:
			continue
		add_box(Vector3(2.0, 0.28, 0.08), Vector3(0, y, -0.02), siding, Vector3(r.randf_range(-0.04, 0.04), 0, r.randf_range(-0.01, 0.01)))
		for nx in [-0.9, 0.0, 0.9]:
			_nail(Vector3(nx + r.randf_range(-0.03, 0.03), y + 0.06, 0.022))
			_nail(Vector3(nx + r.randf_range(-0.03, 0.03), y - 0.06, 0.022))
	if window:
		# frame, a dark empty pane, and boards nailed across it
		add_box(Vector3(1.2, 0.1, 0.14), Vector3(0, 0.92, 0), dark)
		add_box(Vector3(1.2, 0.1, 0.14), Vector3(0, 1.98, 0), dark)
		for x in [-0.6, 0.6]:
			add_box(Vector3(0.1, 1.15, 0.14), Vector3(x, 1.45, 0), dark)
		for x in [-1.0, 1.0]:
			add_box(Vector3(0.4, 1.15, 0.08), Vector3(x * 0.8, 1.45, -0.02), siding)
		add_box(Vector3(1.1, 1.0, 0.02), Vector3(0, 1.45, 0.03), Art.mat("white", Color(0.02, 0.025, 0.03), 2))
		for k in 3:
			var tilt := r.randf_range(-0.25, 0.25)
			add_box(Vector3(1.4, 0.16, 0.05), Vector3(0, 1.15 + k * 0.32, 0.08), dark, Vector3(0, 0, tilt))
			for nx in [-0.6, 0.6]:
				_nail(Vector3(nx, 1.15 + k * 0.32 + nx * tan(tilt), 0.106))
	add_box(Vector3(2.0, 0.12, 0.12), Vector3(0, 2.66, 0), dark)
	_nails_done()
	add_shape(Vector3(2.0, 2.7, 0.22), Vector3(0, 1.35, 0))


## A nail head on a board (the PS2 pass: boards are nailed on, not floating).
## (collected, then merged into one mesh per wall by _nails_done)
var _nail_pts: Array = []


func _nail(pos: Vector3) -> void:
	_nail_pts.append(pos)


func _nails_done() -> void:
	if _nail_pts.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nm: Mesh = preload("res://scripts/props.gd").nail()
	for q in _nail_pts:
		st.append_from(nm, 0, Transform3D(Basis(), q))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Art.mat("gunmetal", Color(0.55, 0.52, 0.5), 2, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	meshes.append(mi)
	_nail_pts.clear()


# ------------------------------------------------------------- damage

func take_damage(amount: float, _from: Vector3 = Vector3.ZERO) -> void:
	if ghost or hp <= 0.0 or not Net.is_host():
		return
	hp -= amount
	if OS.has_environment("GP_DOOR"):
		print("STRUCT %s hp=%d" % [kind, hp])
	Net.build_hp_changed(self)
	shake_t = 0.18
	flash_t = 0.08
	Sfx.play3d("build", global_position + Vector3.UP, -8.0, 0.25, 30.0)
	Fx.impact(global_position + Vector3.UP * randf_range(0.4, 1.4) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), Vector3.UP, mat_kind)
	if hp <= 0.0:
		Net.build_destroyed(self)
		destroy()


## Shared ammo (crates, sentries, emplacements): the host owns the number,
## clients predict locally and the host's answer overwrites it.
func change_ammo(d: int) -> void:
	if Net.is_client() and "ammo" in self:
		set("ammo", clampi(get("ammo") + d, 0, get("ammo_max")))
		if has_method("_update_vis"):
			call("_update_vis")
	Net.act(self, "ammo", d)


func destroy() -> void:
	if layer & Game.L_NAVWALL and Game.main and Game.main.map:
		Game.main.map.nav_dirty = true
	if Game.main and Game.main.map:
		remove_from_group("smartnav")
		Game.main.map.smart_dirty = true
	Sfx.play3d("break", global_position + Vector3.UP, 2.0, 0.15)
	var n := 0
	for m in meshes:
		if not is_instance_valid(m) or m.mesh == null or not (m.mesh is BoxMesh or m.mesh.has_meta("size")) or not (m.is_visible_in_tree() or m.has_meta("merged")):
			continue
		n += 1
		if n > 14:
			break
		var size: Vector3 = (m.mesh as BoxMesh).size if m.mesh is BoxMesh else m.mesh.get_meta("size")
		var out := (m.global_position - global_position)
		out.y = 0.0
		var vel := out.normalized() * randf_range(1.0, 3.5) + Vector3.UP * randf_range(1.0, 4.0)
		Fx.debris(m.mesh, m.material_override, m.global_transform, size, vel, Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), randf_range(6.0, 10.0), clampf(size.x * size.y * size.z * 200.0, 0.5, 8.0), Game.L_SMALL)
	Fx.particles(global_position + Vector3.UP, Vector3.UP, Color(0.3, 0.28, 0.24, 0.7), 14, 2.0, 80.0, 1.5, 0.6, 0.5)
	queue_free()


func repair_cost() -> int:
	return int(ceil((1.0 - hp / max_hp) * cost * 0.5))


func repair() -> bool:
	var c := repair_cost()
	if c <= 0:
		return false
	if not Game.spend(c):
		return false
	hp = max_hp
	Net.act(self, "repair")
	Sfx.play3d("build", global_position, 0.0)
	return true


func refund() -> int:
	return int(cost * 0.5 * clampf(hp / max_hp, 0.0, 1.0))


func get_interact_text(_p: Node) -> String:
	return ""


func has_hold() -> bool:
	return false


func interact(_p: Node) -> void:
	pass


func interact_hold(_p: Node) -> void:
	pass


func status_text() -> String:
	return "%s  %d/%d" % [display_name, int(ceil(hp)), int(max_hp)]


func _process(delta: float) -> void:
	if ghost:
		return
	if shake_t > 0.0:
		shake_t -= delta
		visual.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03 * (shake_t / 0.18)
	elif visual.position != Vector3.ZERO:
		visual.position = Vector3.ZERO
	var dmg := 1.0 - hp / max_hp
	var f := Vector4(0.0, 0.0, 0.0, dmg * 0.55)
	if flash_t > 0.0:
		flash_t -= delta
		f = Vector4(1.0, 0.9, 0.8, 0.6)
	if f.is_equal_approx(_last_flash):
		return
	_last_flash = f
	for m in meshes:
		if is_instance_valid(m) and m.material_override is ShaderMaterial and not m.has_meta("merged"):
			m.set_instance_shader_parameter("flash", f)
