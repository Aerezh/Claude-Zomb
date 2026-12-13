extends RefCounted
## Builds the level: a ruined walled compound in a foggy field with a graveyard,
## ringed by forest; a scrapyard maze of shipping containers to the north-east,
## open fields to the east and south, and two houses out in the dark.
## All static geometry goes under the NavigationRegion3D so it is baked into the
## navmesh. House walls and doors are destructible structures (buildables with
## health), deliberately left out of the navmesh so zombies go at them.

const HALF := 14.0  # compound half size
var edge := 90.0  # playable half size (the Compound sets its own, bigger)
const BuildsLib = preload("res://scripts/builds.gd")
const EnemyLib = preload("res://scripts/enemy.gd")
const TreesLib = preload("res://scripts/trees.gd")
const Props = preload("res://scripts/props.gd")
const MAZE_O := Vector3(32.0, 0, -66.0)   # scrapyard maze corner
const MAZE_N := 8
const MAZE_CELL := 3.4
const HOUSE_A := Vector3(-40.0, 0, -30.0)  # the house with the snuffed-out fire
const HOUSE_B := Vector3(44.0, 0, 38.0)    # the house full of the dead
const MENU_CAM := Vector3(-28.0, 1.0, 27.5)

var root_node: Node3D
var _map_id := 5000      # map structures get fixed network ids, the same on every peer
var map_builds: Array = []
var smoke: Array = []
var nav_dirty := false
var nav_smart: NavigationRegion3D
var smart_dirty := false
var wall_faces: Array = []   # [point on a wall face, outward normal, width, height] for grime and blood   # a map wall broke: rebake so the dead can use the hole
var nav: NavigationRegion3D
var deco: Node3D
var rng := RandomNumberGenerator.new()
var spawn_points: Array[Vector3] = []
var flicker_lights: Array = []
var flatten_mixed := false   # optimise(): flatten indexed parts merged with plain ones (else those plain parts vanish)
var perch_top := 12.0         # the Shade looks for high places to stand below this


func build(root: Node3D) -> void:
	rng.seed = 7
	edge = 120.0          # the Compound and its outskirts: 240 m across, the outlying sites close in round it
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)

	root_node = root
	spawn_points = [
		Vector3(-4, 0, -30), Vector3(0, 0, -33), Vector3(4, 0, -29),
		Vector3(32, 0, 4), Vector3(30, 0, -18), Vector3(-31, 0, -8),
		Vector3(-28, 0, 22), Vector3(24, 0, 30), Vector3(-6, 0, 36),
		Vector3(38, 0, 20), Vector3(-38, 0, -26),
		# out in the new ground: the dead come through the maze, past the houses and out of the forest
		Vector3(44, 0, -40), Vector3(-46, 0, -38), Vector3(50, 0, 30), Vector3(-48, 0, 26), Vector3(10, 0, 48),
		# the outskirts (the waves use the ones nearest the players)
		Vector3(0, 0, -68), Vector3(28, 0, -100), Vector3(-28, 0, -100), Vector3(70, 0, -48), Vector3(106, 0, 26),
		Vector3(70, 0, 62), Vector3(28, 0, 106), Vector3(-30, 0, 106), Vector3(-66, 0, 56), Vector3(-106, 0, 14),
		Vector3(-66, 0, -50), Vector3(106, 0, -106), Vector3(-106, 0, 106), Vector3(106, 0, 106), Vector3(-106, 0, -106),
		Vector3(64, 0, -8), Vector3(-64, 0, -28), Vector3(8, 0, 68), Vector3(-8, 0, -112), Vector3(112, 0, -60),
	]
	_ground()
	_compound()
	_shed()
	_props_inside()
	_graveyard()
	_maze()
	_house(HOUSE_A, 0.25, "hearth")
	_house(HOUSE_B, -0.4, "charnel")
	_fields()
	_ruins()
	_south_road()
	_trench()
	_compound_clutter()
	_outskirts()
	_outside()
	_ground_features()
	_boundary()


	_wall_decals()
	_bake_nav(edge)


## Performance: merge the level's static meshes into a few big ones per material,
## in 24 m chunks (so off-screen chunks are still culled). A map is made of
## thousands of small boxes and cylinders; drawn one by one that's thousands of
## draw calls a frame. Small props get a draw distance (the fog hides them past
## it anyway). Lights, shadows and decals fade out with distance.
var static_props: Array = []   # extra static things to batch (e.g. the charnel house corpses)
var shadow_fade := 22.0        # lights stop casting shadows this far off (plus the 10 m fade); a map can pull it in


func optimise(exclude: Array = []) -> void:
	Fx.tag_surfaces(root_node)      # (impact smoke reads each body's surface off its mesh: before they're merged)
	var skip := {}
	for n in exclude:
		if is_instance_valid(n):
			skip[n] = true
	for f in flicker_lights:
		if f["bulb"] != null:
			skip[f["bulb"]] = true
			# a bulb is its light's own source: its shadow is lost in the glare, and
			# every time it flickers off and on the shadow maps that see it are redrawn
			(f["bulb"] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var groups := {}
	var merged := 0
	var mixed_groups := 0
	var mixed_dropped := 0
	var flat_cache := {}
	for top in [nav, deco] + static_props:
		if not is_instance_valid(top):
			continue
		for mi in top.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if skip.has(m) or m.mesh == null or m.material_override == null or m.mesh.get_surface_count() != 1:
				continue
			if not m.visible or m.get_child_count() > 0 or m.has_meta("nobatch"):
				continue
			var anc: Node = m.get_parent()
			var bad := false
			while anc != null and anc != top and anc != root_node:
				# anything with its own script (structures, the gun crate, the bench) may move or animate
				if anc.is_in_group("buildable") or anc.get_script() != null or skip.has(anc) or anc.has_meta("nobatch") or not (anc as Node3D).visible:
					bad = true
					break
				anc = anc.get_parent()
			if bad:
				continue
			var xf := m.global_transform
			var bb := xf * m.get_aabb()
			var small := bb.size.length() < 2.5
			var cell := Vector3i(floori(xf.origin.x / 24.0), 0, floori(xf.origin.z / 24.0))
			var key := "%d|%d|%d|%d|%d|%.0f|%.0f" % [m.material_override.get_instance_id(), m.cast_shadow, cell.x, cell.z, int(small), m.visibility_range_begin, m.visibility_range_end]
			if not groups.has(key):
				groups[key] = {"mat": m.material_override, "shadow": m.cast_shadow, "small": small, "parts": [], "vr": Vector2(m.visibility_range_begin, m.visibility_range_end)}
			groups[key]["parts"].append([m, xf])
	for key in groups:
		var g: Dictionary = groups[key]
		var parts: Array = g["parts"]
		if parts.size() < 2:
			continue
		# a group can mix non-indexed meshes (Art.bevel_box) with indexed primitives (CylinderMesh...):
		# SurfaceTool then keeps only the indexed parts' index list and the others vanish. If the
		# group mixes them, the indexed ones are flattened to plain triangle lists first
		var any_idx := false
		var any_flat := false
		for pr in parts:
			if _indexed((pr[0] as MeshInstance3D).mesh):
				any_idx = true
			else:
				any_flat = true
		var mixed := any_idx and any_flat
		if mixed and not flatten_mixed:
			mixed_dropped += 1
			mixed = false
		elif mixed:
			mixed_groups += 1
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pr in parts:
			var pm: Mesh = (pr[0] as MeshInstance3D).mesh
			if mixed and _indexed(pm):
				pm = _deindexed(pm, flat_cache)
			st.append_from(pm, 0, pr[1])
		var out := MeshInstance3D.new()
		out.mesh = _with_lods(st)
		out.material_override = g["mat"]
		out.cast_shadow = g["shadow"]
		var far := _batch_range(Vector3((pr_cell(parts) + Vector2(0.5, 0.5)).x * 24.0, 0, (pr_cell(parts) + Vector2(0.5, 0.5)).y * 24.0))
		if far > 0.0:
			out.visibility_range_end = far
		if g["small"] and g["shadow"] != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			out.visibility_range_end = 55.0 if far <= 0.0 else minf(far, 55.0)
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # tiny props: shadows not worth it
		var vr: Vector2 = g["vr"]
		if vr.y > 0.0:
			# parts with their own near/far ranges (trees' detail levels) keep them
			out.visibility_range_begin = vr.x
			out.visibility_range_end = vr.y if far <= 0.0 else minf(vr.y, far)
		deco.add_child(out)
		for pr in parts:
			var old: MeshInstance3D = pr[0]
			old.get_parent().remove_child(old)
			old.queue_free()
		merged += parts.size()
	# the level's own lights: the Player is already in when this runs (main.gd), and its flashlight,
	# muzzle flash and flamer light took places in the budget below (and lost their shadows) as if
	# they were the map's. They aren't, and they ride at our camera, so the fades don't fit them either
	var lights: Array = []
	var faded: Array = []
	for l in root_node.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			continue
		if not _carried(l):
			lights.append(l)
			faded.append(l)
		elif (l as Node3D).top_level:
			faded.append(l)  # carried but flung far off (the beam's hit glow, up to 80 m out): it fades like the map's
	# shadows only on the few strongest lights (each shadowed light redraws the scene)
	var shadowed: Array = []
	for l in lights:
		if (l as Light3D).shadow_enabled:
			shadowed.append(l)
	shadowed.sort_custom(func(x, y): return (x as Light3D).light_energy * (x.get("omni_range") if x is OmniLight3D else 10.0) > (y as Light3D).light_energy * (y.get("omni_range") if y is OmniLight3D else 10.0))
	for i in shadowed.size():
		if i >= 4:
			(shadowed[i] as Light3D).shadow_enabled = false
	# distance fades for lights, shadows and decals
	for l in faded:
		var lt: Light3D = l
		lt.distance_fade_enabled = true
		lt.distance_fade_begin = 45.0
		lt.distance_fade_length = 10.0
		lt.distance_fade_shadow = shadow_fade
	for d in root_node.find_children("*", "Decal", true, false):
		var dc: Decal = d
		dc.distance_fade_enabled = true
		dc.distance_fade_begin = 28.0
		dc.distance_fade_length = 6.0
	if OS.has_environment("GP_PERF"):
		print("OPTIMISE merged %d meshes into %d (mixed indexed/plain groups: %d flattened, %d left as before)" % [merged, groups.size(), mixed_groups, mixed_dropped])


## A light someone carries: the local Player's (player.gd, weapon_rig.gd, flame_fx.gd) or a
## teammate's (avatar.gd; they only arrive once the session has talked, after this, but a light
## of theirs is theirs whenever it's asked).
func _carried(n: Node) -> bool:
	while n != null and n != root_node:
		if n.is_in_group("player") or n.is_in_group("avatar"):
			return true
		n = n.get_parent()
	return false


## Bake the navmesh over the level (shared by every map).
func _bake_nav(half_size: float) -> void:
	var ed := half_size
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = Game.L_WORLD | Game.L_NAVWALL
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 40.0
	nm.filter_baking_aabb = AABB(Vector3(-ed - 3, -2, -ed - 3), Vector3(ed * 2 + 6, 10, ed * 2 + 6))
	nav.navigation_layers = 1
	nav.navigation_mesh = nm      # baked once by main, after the shop crates are placed (not at all for the menu)
	# the smart zombies' navmesh (layer 2): the same ground, but with the players'
	# fortifications baked in as walls, so they path round them. It parses the
	# level (nav) plus every build (both in the "smartnav" group) and is rebaked
	# in the background whenever something is built or destroyed.
	if nav_smart == null:
		nav_smart = NavigationRegion3D.new()
		nav_smart.name = "NavSmart"
		nav_smart.navigation_layers = 2
		root_node.add_child(nav_smart)
	nav.add_to_group("smartnav")
	var sm: NavigationMesh = nm.duplicate()
	sm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	sm.geometry_source_group_name = "smartnav"
	sm.geometry_collision_mask = Game.L_WORLD | Game.L_NAVWALL | Game.L_BUILD
	nav_smart.navigation_mesh = sm
	smart_dirty = true


## Levels of detail for a merged chunk: the engine swaps to simpler versions of
## it (fewer triangles, also in the shadow passes) as it gets smaller on screen.
## Without this every bevelled box and twig in a chunk 80 m away was drawn at
## full detail, several times over for the moon's shadow cascades.
## Made straight from the tool's arrays: committing a mesh first and reading its
## surface back sent every chunk to the GPU, back again and up a second time.
func _indexed(m: Mesh) -> bool:
	return m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null


## The same surface as a plain triangle list (cached per mesh resource: many parts share one).
func _deindexed(m: Mesh, cache: Dictionary) -> Mesh:
	if cache.has(m):
		return cache[m]
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.deindex()
	var out := st.commit()
	cache[m] = out
	return out


func _with_lods(st: SurfaceTool) -> Mesh:
	var arrs := st.commit_to_arrays()
	if arrs.is_empty() or (arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() < 300:
		return st.commit()
	var imp := ImporterMesh.new()
	imp.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrs)
	imp.generate_lods(25.0, 60.0, [])
	return imp.get_mesh()


## Rebake the smart zombies' navmesh (called a moment after builds change).
func rebake_smart() -> void:
	if nav_smart == null or nav_smart.is_baking():
		return
	smart_dirty = false
	nav_smart.bake_navigation_mesh(true)


## The 24 m batching cell a set of parts fell into.
func pr_cell(parts: Array) -> Vector2:
	var o: Vector3 = (parts[0][1] as Transform3D).origin
	return Vector2(floorf(o.x / 24.0), floorf(o.z / 24.0))


## How far away a batched chunk centred here stays drawn (0 = no limit). A map
## can cut it short where walls hide things anyway (the foundry's maze).
func _batch_range(_centre: Vector3) -> float:
	# the Compound is 240 m across, in thick fog: past 65 m a chunk is under 10% visible
	return 65.0 if edge >= 120.0 else 0.0


## Per-map lighting and fog; the compound keeps the defaults.
func tune_env(_env: Environment, _moon: DirectionalLight3D) -> void:
	pass


## Which ambience Sfx plays on this map.
func ambience() -> String:
	return "compound"


# --------------------------------------------------------------- helpers

## A box with any orientation (for things that shouldn't sit square to the world).
func obox(parent: Node, size: Vector3, pos: Vector3, basis: Basis, material: Material, collide: bool = true) -> Node3D:
	var n := box(parent, size, pos, material, 0.0, collide)
	n.basis = basis
	return n


func box(parent: Node, size: Vector3, pos: Vector3, material: Material, rot_y: float = 0.0, collide: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = material
	if not collide:
		parent.add_child(mi)
		mi.position = pos
		mi.rotation.y = rot_y
		return mi
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.add_child(mi)
	parent.add_child(sb)
	sb.position = pos
	sb.rotation.y = rot_y
	return sb


func cyl(parent: Node, r: float, h: float, pos: Vector3, material: Material, collide: bool = true, segs: int = 7) -> Node3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = Game.segs(segs)
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material
	if not collide:
		parent.add_child(mi)
		mi.position = pos
		return mi
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(mi)
	parent.add_child(sb)
	sb.position = pos
	return sb


# --------------------------------------------------------------- decoration kit
# Small props shared by every map. Everything sits on the ground (y = 0) or on
# what it is stacked on, so nothing floats.

## A detailed mesh prop (props.gd), with an optional box collider (on nav, so the dead path round it).
func prop(mesh: Mesh, mat: Material, xf: Transform3D, collide: Vector3 = Vector3.ZERO, col_off: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	Props.dress(mi, mat)            # (a Blender-built prop brings its own baked material)
	deco.add_child(mi)
	mi.transform = xf
	if collide != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.collision_layer = Game.L_WORLD
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = collide
		cs.shape = bs
		cs.position = col_off
		sb.add_child(cs)
		nav.add_child(sb)
		sb.transform = xf
	return mi


func drum(p: Vector3, col: Color = Color(0.45, 0.2, 0.12), tipped: bool = false) -> void:
	var m := Art.mat("rust", col * 1.6, 1, 1.0)
	var yaw := rng.randf() * TAU
	if tipped:
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
		prop(Props.drum(), m, Transform3D(b, p + Vector3(0, 0.3, 0) - b * Vector3(0, 0.44, 0)), Vector3(0.58, 0.88, 0.58), Vector3(0, 0.44, 0))
	else:
		prop(Props.drum(), m, Transform3D(Basis(Vector3.UP, yaw), p), Vector3(0.58, 0.88, 0.58), Vector3(0, 0.44, 0))


func pallet(p: Vector3, yaw: float, load: int = 0) -> void:
	var b := Basis(Vector3.UP, yaw)
	prop(Props.pallet(), Art.mat("wood", Color(0.85, 0.75, 0.6), 1, 1.0), Transform3D(b, p))
	for k in load:
		var sz := Vector3(rng.randf_range(0.45, 0.6), rng.randf_range(0.35, 0.55), rng.randf_range(0.45, 0.6))
		var cs: float = snappedf(minf(sz.x, sz.z), 0.05)
		var cb := b * Basis(Vector3.UP, rng.randf_range(-0.2, 0.2))
		prop(Props.crate(cs), Art.mat("darkwood", Color(1.1, 1.0, 0.9), 1, 1.0), Transform3D(cb, p + b * Vector3(-0.28 + (k % 2) * 0.56, 0.145 + cs * 0.5, -0.25 + (k / 2) * 0.5)), Vector3.ONE * cs)


func crate_stack(p: Vector3, yaw: float) -> void:
	var m := Art.mat("darkwood", Color.WHITE, 1, 1.0)
	var y := 0.0
	for k in rng.randi_range(1, 3):
		var sz := snappedf(rng.randf_range(0.8, 1.15) * (1.0 - k * 0.12), 0.05)       # (snapped: crates share meshes)
		prop(Props.crate(sz), m, Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.3, 0.3)), p + Vector3(rng.randf_range(-0.08, 0.08), y + sz * 0.5, rng.randf_range(-0.08, 0.08))), Vector3.ONE * sz)
		y += sz


## A low ruined wall between two points: uneven courses with gaps you can slip through.
func ruin_wall(a: Vector3, b: Vector3, mat: Material, gap_chance: float = 0.2) -> void:
	var d := (b - a)
	var n := maxi(1, int(d.length() / 1.6))
	var dir := d.normalized()
	var side := dir.cross(Vector3.UP)
	var yaw := atan2(dir.x, dir.z) + PI * 0.5
	for i in n:
		if rng.randf() < gap_chance:
			continue
		var h := rng.randf_range(0.7, 1.9)
		var c := a + dir * (d.length() * (i + 0.5) / n) + side * rng.randf_range(-0.1, 0.1)
		obox(nav, Vector3(d.length() / n + 0.04, h, 0.45), c + Vector3.UP * h * 0.5, Basis(Vector3.UP, yaw + rng.randf_range(-0.05, 0.05)), mat)
		wall_faces.append([c + side * 0.24, side, d.length() / n, h])
		if rng.randf() < 0.4:
			obox(deco, Vector3(0.24, 0.1, 0.12), c + side * rng.randf_range(0.4, 0.8) * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3.UP * 0.05, Basis(Vector3.UP, rng.randf() * TAU), mat, false)


## A ridge of big tilted rocks along a polyline: a natural wall with a path beside it.
func rock_ridge(pts: Array, mat: Material, height: float = 2.4) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 1.8))
		for k in n:
			var c := a.lerp(b, (k + 0.5) / n)
			var sz := Vector3(rng.randf_range(1.6, 2.6), rng.randf_range(height * 0.6, height * 1.2), rng.randf_range(1.2, 2.0))
			obox(nav, sz, c + Vector3(rng.randf_range(-0.3, 0.3), sz.y * 0.45, rng.randf_range(-0.3, 0.3)), Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.15, 0.15))), mat)


## A sandbag-and-plank barricade across a road.
func barricade(p: Vector3, yaw: float) -> void:
	var bag := Art.mat("sandbag", Color.WHITE, 1, 0.5)
	var wood := Art.mat("wood", Color(0.8, 0.7, 0.6), 1, 1.0)
	var b := Basis(Vector3.UP, yaw)
	for row in 2:
		for k in 4 - row:
			prop(Props.sandbag(Vector3(0.62, 0.3, 0.42)), bag, Transform3D(b * Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), p + b * Vector3(-0.9 + k * 0.6 + row * 0.3, 0.14 + row * 0.26, 0)), Vector3(0.6, 0.28, 0.4))
	for sx in [-1.0, 1.0]:
		obox(deco, Vector3(0.1, 1.5, 0.1), p + b * Vector3(sx * 1.3, 0.75, 0.3), b * Basis(Vector3.RIGHT, -0.25), wood, false)
	obox(deco, Vector3(2.8, 0.2, 0.05), p + b * Vector3(0, 1.15, 0.47), b * Basis(Vector3.RIGHT, -0.25), wood, false)


func streetlamp(p: Vector3, alive: bool) -> void:
	var metal := Art.mat("metal")
	# a tapered pole on a plinth, a curved arm, a lamp head with its glass
	prop(Props.lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.3), Vector2(0.11, 0.38), Vector2(0.09, 0.5), Vector2(0.075, 3.9), Vector2(0.06, 4.15), Vector2(0, 4.2)], 16),
		metal, Transform3D(Basis(), p), Vector3(0.24, 4.2, 0.24), Vector3(0, 2.1, 0))
	var arm := [Vector3(0, 3.9, 0), Vector3(0.12, 4.15, 0), Vector3(0.3, 4.25, 0), Vector3(0.5, 4.22, 0)]
	for k in arm.size() - 1:
		var d: Vector3 = arm[k + 1] - arm[k]
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.035
		cm.height = d.length() + 0.02
		cm.radial_segments = 10
		cm.rings = 1
		prop(cm, metal, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), p + (arm[k] + arm[k + 1]) * 0.5))
	prop(Props.lathe([Vector2(0, 0.12), Vector2(0.08, 0.12), Vector2(0.22, 0.0), Vector2(0.2, -0.02), Vector2(0, 0.02)], 14), metal, Transform3D(Basis(), p + Vector3(0.5, 4.08, 0)))
	prop(Props.lathe([Vector2(0, 0.0), Vector2(0.17, 0.0), Vector2(0.12, -0.06), Vector2(0, -0.07)], 12), Art.lamp_mat if alive else Art.mat("white", Color(0.25, 0.25, 0.22), 2), Transform3D(Basis(), p + Vector3(0.5, 4.08, 0)))
	if alive:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.3
		l.omni_range = 10.0
		deco.add_child(l)
		l.position = p + Vector3(0.45, 3.9, 0)
		flicker_lights.append({"light": l, "base": 1.3, "bulb": null, "mode": "lamp"})


# --------------------------------------------------------------- pieces

func _ground() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(edge * 2.0 + 40.0, 1, edge * 2.0 + 40.0)
	cs.shape = bs
	cs.position.y = -0.5
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(edge * 2.0 + 40.0, edge * 2.0 + 40.0)
	pm.subdivide_width = 48         # (was 240, for the PS1 vertex snapping; flat ground needs few)
	pm.subdivide_depth = 48
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # the ground only receives
	mi.material_override = Art.mat("dirt", Color.WHITE, 1, 0.35, Color.BLACK, 0.1)
	sb.add_child(mi)
	nav.add_child(sb)
	# compound concrete pad (visual only)
	var pad := MeshInstance3D.new()
	var pp := PlaneMesh.new()
	pp.size = Vector2(HALF * 2, HALF * 2)
	pp.subdivide_width = 14
	pp.subdivide_depth = 14
	pad.mesh = pp
	pad.material_override = Art.mat("concrete", Color(0.9, 0.9, 0.9), 1, 0.4, Color.BLACK, 0.1)
	pad.position.y = 0.05  # well clear of the dirt so the two never z-fight
	deco.add_child(pad)


func _wall_run(a: Vector3, b: Vector3) -> void:
	# a ruined brick wall from a to b, split into 2m chunks of varying height
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var count := maxi(1, int(round(length / 2.0)))
	var seg := length / count
	var rot := atan2(dir.x, dir.z) + PI * 0.5
	var brick := Art.mat("brick", Color.WHITE, 1, 0.5)
	var side := dir.cross(Vector3.UP).normalized()
	for i in count:
		var h := rng.randf_range(2.6, 3.4)
		var crumbled := rng.randf() < 0.18
		if crumbled:
			h = rng.randf_range(1.5, 2.2)
		# no two chunks quite in line: a little twist and a little shove either way
		var c := a + dir * (seg * (i + 0.5)) + side * rng.randf_range(-0.12, 0.12)
		var r := rot + rng.randf_range(-0.06, 0.06)
		var lean := rng.randf_range(-0.03, 0.03)
		obox(nav, Vector3(seg + 0.06, h, 0.5), c + Vector3.UP * h * 0.5, Basis(Vector3.UP, r) * Basis(Vector3.RIGHT, lean), brick)
		for s in [-1.0, 1.0]:
			wall_faces.append([c + side * s * 0.26, side * s, seg, h])
		if crumbled:
			# the top has come down: a broken block on the ground and bricks around it
			obox(nav, Vector3(rng.randf_range(0.7, 1.2), rng.randf_range(0.4, 0.6), 0.5), c + side * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.7, 1.1) + Vector3.UP * 0.22, Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), r + rng.randf_range(-0.8, 0.8), rng.randf_range(-0.5, 0.5))), brick)
		if rng.randf() < 0.35:
			box(deco, Vector3(rng.randf_range(0.3, 0.7), 0.25, 0.4), c + dir * rng.randf_range(-0.6, 0.6) + Vector3.UP * (h + 0.12), brick, rot + rng.randf_range(-0.3, 0.3), false)
		# loose bricks and rubble along the foot of the wall
		for k in rng.randi_range(0, 3):
			var p := c + dir * rng.randf_range(-0.9, 0.9) + side * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.35, 0.8)
			obox(deco, Vector3(0.22, 0.1, 0.11), p + Vector3.UP * 0.05, Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))), brick, false)
	# columns at ends
	for p in [a, b]:
		box(nav, Vector3(0.8, 3.6, 0.8), p + Vector3.UP * 1.8, Art.mat("concrete"), rot)
		for n in [side, -side, dir, -dir]:
			wall_faces.append([p + n * 0.41, n, 0.8, 3.6])


func _compound() -> void:
	var H := HALF
	# north (z = -H) opening x in [-1, 1]
	_wall_run(Vector3(-H, 0, -H), Vector3(-1, 0, -H))
	_wall_run(Vector3(1, 0, -H), Vector3(H, 0, -H))
	# south (z = +H) gate x in [-2, 2]
	_wall_run(Vector3(-H, 0, H), Vector3(-2, 0, H))
	_wall_run(Vector3(2, 0, H), Vector3(H, 0, H))
	# west (x = -H) opening z in [5, 7]
	_wall_run(Vector3(-H, 0, -H), Vector3(-H, 0, 5))
	_wall_run(Vector3(-H, 0, 7), Vector3(-H, 0, H))
	# east (x = +H) openings z in [-7,-5] and [5,7]
	_wall_run(Vector3(H, 0, -H), Vector3(H, 0, -7))
	_wall_run(Vector3(H, 0, -5), Vector3(H, 0, 5))
	_wall_run(Vector3(H, 0, 7), Vector3(H, 0, H))
	# rubble at gaps
	var con := Art.mat("concrete")
	for p in [Vector3(-1.6, 0, -15.2), Vector3(2.6, 0, 15.4), Vector3(-15.3, 0, 7.6), Vector3(15.4, 0, -4.4)]:
		box(deco, Vector3(0.6, 0.3, 0.5), p + Vector3.UP * 0.15, con, rng.randf() * 3.0, false)
	# lamp posts at compound corners (outside)
	for p in [Vector3(-16, 0, -16), Vector3(16, 0, -16), Vector3(-16, 0, 16), Vector3(16, 0, 16)]:
		_lamp_post(p)


func _lamp_post(p: Vector3) -> void:
	var metal := Art.mat("metal")
	cyl(nav, 0.09, 5.0, p + Vector3.UP * 2.5, metal)
	var arm_dir := -Vector3(signf(p.x), 0, signf(p.z)).normalized()
	box(deco, Vector3(0.1, 0.1, 1.2), p + Vector3.UP * 4.9 + arm_dir * 0.5, metal, atan2(arm_dir.x, arm_dir.z), false)
	var bulb := MeshInstance3D.new()
	bulb.mesh = Art.bevel_box(Vector3(0.25, 0.12, 0.35))
	bulb.material_override = Art.lamp_mat
	deco.add_child(bulb)
	bulb.position = p + Vector3.UP * 4.8 + arm_dir * 1.0
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 1.1
	l.omni_range = 11.0
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 2.5
	deco.add_child(l)
	l.position = bulb.position + Vector3.DOWN * 0.3
	flicker_lights.append({"light": l, "base": 1.1, "bulb": bulb, "mode": "lamp"})


func _shed() -> void:
	# small concrete building in NW corner, x [-12.5, -6.5], z [-12.5, -7.5], door gap on east wall
	var con := Art.mat("concrete", Color(0.75, 0.75, 0.75))
	var x0 := -12.5
	var x1 := -6.5
	var z0 := -12.5
	var z1 := -7.5
	var h := 3.0
	var t := 0.3
	box(nav, Vector3(x1 - x0, h, t), Vector3((x0 + x1) * 0.5, h * 0.5, z0), con)
	for f in [[Vector3(-9.5, 0, z0 - 0.16), Vector3.FORWARD], [Vector3(-9.5, 0, z1 + 0.16), Vector3.BACK], [Vector3(x0 - 0.16, 0, -10.0), Vector3.LEFT], [Vector3(-9.5, 0, z1 - 0.16), Vector3.FORWARD]]:
		wall_faces.append([f[0], f[1], 5.5, 3.0])
	box(nav, Vector3(x1 - x0, h, t), Vector3((x0 + x1) * 0.5, h * 0.5, z1), con)
	box(nav, Vector3(t, h, z1 - z0), Vector3(x0, h * 0.5, (z0 + z1) * 0.5), con)
	# east wall with a 2m doorway z in [-11, -9]
	box(nav, Vector3(t, h, 1.5), Vector3(x1, h * 0.5, z0 + 0.75), con)
	box(nav, Vector3(t, h, 1.5), Vector3(x1, h * 0.5, z1 - 0.75), con)
	box(nav, Vector3(t, 0.7, 2.0), Vector3(x1, h - 0.35, -10.0), con)
	map_build("door", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x1, 0, -10.0)))
	box(nav, Vector3(x1 - x0 + 0.6, 0.25, z1 - z0 + 0.6), Vector3((x0 + x1) * 0.5, h + 0.12, (z0 + z1) * 0.5), Art.mat("metal", Color(0.7, 0.7, 0.7)))
	# dim bulb inside
	var l := OmniLight3D.new()
	l.light_color = Color(0.9, 0.85, 0.6)
	l.light_energy = 0.7
	l.omni_range = 6.0
	deco.add_child(l)
	l.position = Vector3(-9.5, 2.6, -10.0)
	flicker_lights.append({"light": l, "base": 0.7, "bulb": null, "mode": "lamp"})


func _props_inside() -> void:
	var wood := Art.mat("wood")
	var crate := Art.mat("darkwood")
	# crate stacks
	prop(Props.crate(1.2), crate, Transform3D(Basis(Vector3.UP, 0.2), Vector3(7.5, 0.6, 7.0)), Vector3.ONE * 1.2)
	prop(Props.crate(1.0), wood, Transform3D(Basis(Vector3.UP, 0.5), Vector3(7.4, 1.7, 7.1)), Vector3.ONE * 1.0)
	prop(Props.crate(1.2), crate, Transform3D(Basis(Vector3.UP, -0.3), Vector3(-8.5, 0.6, 9.5)), Vector3.ONE * 1.2)
	for k in 2:
		prop(Props.crate(0.8), wood, Transform3D(Basis(Vector3.UP, 0.1 + k * 0.08), Vector3(10.5, 0.4, -11.0 + k * 0.85)), Vector3.ONE * 0.8)
	# concrete jersey barriers: the real profile (a wide foot, a sloped face, a narrow top)
	var con := Art.mat("concrete", Color(0.8, 0.8, 0.75))
	var jersey := Props.jersey()
	for jb in [[Vector3(5.0, 0, -8.0), 0.3], [Vector3(-4.5, 0, 4.5), -0.9]]:
		# (the profile is in z/y; turn it so the barrier runs along x like the old box did)
		prop(jersey, con, Transform3D(Basis(Vector3.UP, float(jb[1]) + PI * 0.5), jb[0]), Vector3(0.6, 0.9, 2.4), Vector3(0, 0.45, 0))
	# burning barrels
	_barrel_fire(Vector3(2.5, 0, -2.5))
	_barrel_fire(Vector3(-10.5, 0, 11.0))
	_barrel_fire(Vector3(11.0, 0, 3.0))
	# abandoned truck
	_car(Vector3(-2.0, 0, -7.5), 1.2, Color(0.35, 0.4, 0.33))


func _barrel_fire(p: Vector3) -> void:
	var bb: Array = Props.burn_barrel()
	var bxf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
	prop(bb[0], Art.mat("rust", Color(0.75, 0.55, 0.45), 1, 1.0), bxf, Vector3(0.6, 0.95, 0.6), Vector3(0, 0.475, 0))
	prop(bb[1], Art.mat("white", Color(1.0, 0.45, 0.12), 2, 1.0, Color(1.6, 0.55, 0.12)), bxf)   # air holes, lit from inside
	var fire := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = Art.fire_mat
	fire.mesh = q
	fire.amount = 24
	fire.lifetime = 0.7
	fire.direction = Vector3.UP
	fire.spread = 15.0
	fire.initial_velocity_min = 0.6
	fire.initial_velocity_max = 1.4
	fire.gravity = Vector3(0, 0.8, 0)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.18
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(2.5, 1.2, 0.3, 1.0))
	g.set_color(1, Color(0.6, 0.1, 0.02, 0.0))
	fire.color_ramp = g
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # flames are light, not shade (and would redraw the shadow map every frame)
	deco.add_child(fire)
	fire.position = p + Vector3.UP * 1.0
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	l.light_energy = 1.6
	l.omni_range = 9.0
	l.shadow_enabled = true
	l.light_volumetric_fog_energy = 1.5
	deco.add_child(l)
	l.position = p + Vector3.UP * 1.4
	flicker_lights.append({"light": l, "base": 1.6, "bulb": null, "mode": "fire"})


func _car(p: Vector3, rot: float, color: Color) -> void:
	# a dead sedan (props.gd): painted body, dark glass, pillars and roof, tyres
	# on steel hubs, bumpers, mirrors, handles, a grille and dead lamps
	var root := StaticBody3D.new()
	root.collision_layer = Game.L_WORLD
	nav.add_child(root)
	root.position = p
	root.rotation.y = rot
	for part in [[Vector3(1.9, 0.8, 4.5), Vector3(0, 0.62, 0)], [Vector3(1.66, 0.48, 2.2), Vector3(0, 1.16, 0.33)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[0]
		cs.shape = bs
		cs.position = part[1]
		root.add_child(cs)
	var car: Dictionary = Props.car()
	var paint := Art.mat("metal", color * 1.5, 1, 0.8)        # (the body takes this colour over its baked paint)
	for k in car:
		var mi := MeshInstance3D.new()
		mi.mesh = car[k]
		Props.dress(mi, paint)
		root.add_child(mi)


func _graveyard() -> void:
	var stone := Art.mat("stone")
	for row in 4:
		for col in 7:
			if rng.randf() < 0.2:
				continue
			var p := Vector3(-9.0 + col * 3.0 + rng.randf_range(-0.4, 0.4), 0, -24.0 - row * 3.2 + rng.randf_range(-0.3, 0.3))
			if absf(p.x) < 6.0 and row >= 1:
				continue  # clear the path for spawns
			var tilt := rng.randf_range(-0.25, 0.25)
			var n := box(nav, Vector3(0.7, rng.randf_range(0.8, 1.2), 0.18), p + Vector3.UP * 0.5, stone, rng.randf_range(-0.2, 0.2))
			n.rotation.z = tilt * 0.4
			if rng.randf() < 0.35:
				box(deco, Vector3(0.6, 0.08, 1.6), p + Vector3(0, 0.04, 1.0), Art.mat("dirt", Color(0.6, 0.55, 0.5)), 0.0, false)
	# iron fence posts
	var metal := Art.mat("gunmetal")
	for i in 16:
		var x := -12.0 + i * 1.6
		if absf(x) < 3.5:
			continue
		obox(deco, Vector3(0.06, 1.4, 0.06), Vector3(x, 0.7, -20.0), Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))), metal, false)
	box(deco, Vector3(8.5, 0.06, 0.06), Vector3(-7.8, 1.2, -20.0), metal, 0.0, false)
	box(deco, Vector3(8.5, 0.06, 0.06), Vector3(7.8, 1.2, -20.0), metal, 0.0, false)


func _tree(p: Vector3) -> void:
	var sc := rng.randf_range(0.7, 1.3)
	var vi := rng.randi()
	_place_tree(p, TreesLib.bare(vi, false), sc, [], TreesLib.bare_shadow(vi, false))


## A tree from the shared meshes (trees.gd), turned and scaled, with a trunk collider.
func _place_tree(p: Vector3, mesh: Mesh, sc: float, extra: Array = [], shadow: Mesh = null) -> Node3D:
	if OS.has_environment("GP_NOTREES"):
		return Node3D.new()
	var root := Node3D.new()
	deco.add_child(root)
	root.position = p
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3(sc, sc * rng.randf_range(0.9, 1.12), sc)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Art.mat("bark", Color(0.85, 0.85, 0.85), 0, 0.7)
	mi.visibility_range_end = 55.0
	root.add_child(mi)
	if shadow != null:
		# detail by distance: the full tree (every twig) only up close, casting
		# nothing; a trunk-and-limbs stand-in casts its shadow there, and past
		# 30 m is the tree you see (the fog has the twigs by then anyway)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 30.0
		var sp := MeshInstance3D.new()
		sp.mesh = shadow
		sp.material_override = mi.material_override
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sp.visibility_range_end = 30.0
		root.add_child(sp)
		var far := MeshInstance3D.new()
		far.mesh = shadow
		far.material_override = mi.material_override
		far.visibility_range_begin = 30.0
		far.visibility_range_end = 70.0
		root.add_child(far)
	for e in extra:
		var m2 := MeshInstance3D.new()
		m2.mesh = e[0]
		m2.material_override = e[1]
		m2.visibility_range_end = 50.0
		m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # thousands of cards in every shadow map: too dear
		root.add_child(m2)
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.28 * sc
	cy.height = 6.0 * sc
	cs.shape = cy
	sb.add_child(cs)
	nav.add_child(sb)
	sb.position = p + Vector3.UP * 3.0 * sc
	return root


## Is this spot reserved for something else (so no tree grows there)?
func _reserved(p: Vector3) -> bool:
	if absf(p.x) < HALF + 5.0 and absf(p.z) < HALF + 5.0:
		return true
	if _in_zone(p):
		return true
	if p.z < -19 and p.z > -36 and absf(p.x) < 13:
		return true      # graveyard
	var m0 := MAZE_O - Vector3(4, 0, 4)
	if p.x > m0.x and p.x < m0.x + MAZE_N * MAZE_CELL + 8 and p.z > m0.z and p.z < m0.z + MAZE_N * MAZE_CELL + 8:
		return true      # scrapyard
	for h in [HOUSE_A, HOUSE_B]:
		if p.distance_to(h) < 9.0:
			return true
	if p.x > 40 and p.x < 63 and p.z > -22 and p.z < 18:
		return true      # the east field
	if p.x > -78 and p.x < -40 and p.z > 46 and p.z < 82:
		return true      # the ruined village
	if absf(p.x) < 6.0 and p.z > 16 and p.z < 54:
		return true      # the south road
	if p.z > 54 and p.x > -20 and p.x < 40:
		return true      # the south field
	# keep a clear line from the menu's vantage point in the forest to the compound
	var d := Vector3.ZERO - MENU_CAM
	d.y = 0.0
	var t := clampf((p - MENU_CAM).dot(d) / d.length_squared(), 0.0, 1.0)
	if (MENU_CAM + d * t - p).length() < 2.6 + t * 4.0 and t < 0.8:
		return true
	for sp in spawn_points:
		if p.distance_to(sp) < 4.0:
			return true
	return false


func _outside() -> void:
	var placed := 0
	var tries := 0
	while placed < (380 if edge < 120.0 else 210) and tries < 6000:
		tries += 1
		var p := Vector3(rng.randf_range(-edge + 2, edge - 2), 0, rng.randf_range(-edge + 2, edge - 2))
		if _reserved(p):
			continue
		_tree(p)
		placed += 1
	# the forest: thick in the west and south-west
	placed = 0
	tries = 0
	while placed < (420 if edge < 120.0 else 250) and tries < 8000:
		tries += 1
		var p := Vector3(rng.randf_range(-edge + 2, -24), 0, rng.randf_range(-20, edge - 2))
		if _reserved(p):
			continue
		_tree(p)
		placed += 1
	# trunks right around the menu's vantage point, framing the view
	for off in [Vector3(-2.6, 0, -1.2), Vector3(3.2, 0, 2.2), Vector3(-4.5, 0, 2.5), Vector3(5.5, 0, -0.5), Vector3(-1.0, 0, 4.5), Vector3(7.0, 0, 4.0), Vector3(-7.0, 0, -2.0)]:
		_tree(MENU_CAM * Vector3(1, 0, 1) + off)
	_car(Vector3(22, 0, -6), 0.4, Color(0.4, 0.25, 0.2))
	_car(Vector3(-22, 0, 10), 2.0, Color(0.25, 0.3, 0.38))
	_car(Vector3(8, 0, 26), -1.2, Color(0.35, 0.35, 0.3))
	_car(Vector3(30, 0, -30), 2.6, Color(0.3, 0.32, 0.3))
	# scattered stones / rubble
	var stone := Art.mat("stone")
	for i in 300:
		var p := Vector3(rng.randf_range(-edge + 4, edge - 4), 0, rng.randf_range(-edge + 4, edge - 4))
		if absf(p.x) < HALF + 1 and absf(p.z) < HALF + 1:
			continue
		var sz := rng.randf_range(0.2, 0.5)
		box(deco, Vector3(sz, sz * 0.6, sz * 0.8), p + Vector3.UP * sz * 0.25, stone, rng.randf() * 3.0, false)
	# a moonlit far ridge silhouette
	for i in 36:
		var a := float(i) / 36.0 * TAU
		var d := edge + 14.0
		var h := rng.randf_range(8, 20)
		box(deco, Vector3(20, h, 4), Vector3(cos(a) * d, h * 0.5 - 1.0, sin(a) * d), Art.mat("stone", Color(0.3, 0.32, 0.35)), -a + PI * 0.5, false).set_meta("nobatch", true)   # the skyline: always drawn


## Break up the flat ground: rock outcrops, fallen trees, snow drifted against
## the compound walls and the houses.
func _ground_features() -> void:
	var stone := Art.mat("stone", Color(0.85, 0.85, 0.9), 1, 0.7)
	var bark := Art.mat("bark", Color.WHITE, 1, 1.0)
	var snow := Art.mat("white", Color(0.66, 0.69, 0.76), 1, 1.0)
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 2000:
		tries += 1
		var p := Vector3(rng.randf_range(-edge + 6, edge - 6), 0, rng.randf_range(-edge + 6, edge - 6))
		if _reserved(p):
			continue
		placed += 1
		if rng.randf() < 0.55:
			# an outcrop: a few big tilted slabs leaning into each other
			for k in rng.randi_range(3, 6):
				var sz := Vector3(rng.randf_range(0.6, 1.8), rng.randf_range(0.4, 1.4), rng.randf_range(0.5, 1.4))
				var o := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
				obox(nav, sz, p + o + Vector3.UP * sz.y * 0.3, Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), stone)
		else:
			# a fallen tree, half sunk, with a broken stump nearby
			var len := rng.randf_range(4.0, 7.0)
			var log := cyl(nav, rng.randf_range(0.2, 0.3), len, p + Vector3.UP * 0.22, bark, true, 6)
			log.basis = Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5 + rng.randf_range(-0.06, 0.06))
			cyl(nav, 0.3, rng.randf_range(0.4, 0.9), p + Vector3(len * 0.5 + 0.6, 0.3, 0.3), bark, true, 6)
	# snow drifted against the outside of the compound walls
	for i in 40:
		var side := i % 4
		var t := rng.randf_range(-HALF + 1.0, HALF - 1.0)
		var out := HALF + 0.6
		var p := Vector3(t, 0, out) if side == 0 else (Vector3(t, 0, -out) if side == 1 else (Vector3(out, 0, t) if side == 2 else Vector3(-out, 0, t)))
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = Game.segs(10)
		sm.rings = Game.rings(4)
		mi.mesh = sm
		mi.material_override = snow
		deco.add_child(mi)
		var along := Vector3.RIGHT if side < 2 else Vector3.BACK
		mi.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)).scaled(Vector3(rng.randf_range(1.5, 3.5), rng.randf_range(0.25, 0.5), rng.randf_range(0.8, 1.4))), p + Vector3.UP * -0.05)


## Grime rising up the walls everywhere, and blood thrown across a few of them.
func _wall_decals() -> void:
	for f in wall_faces:
		if rng.randf() < 0.55:
			_wall_decal(f[0] + Vector3.UP * 0.8, f[1], "grime", float(f[2]) * rng.randf_range(0.7, 1.0), 1.7)
	var n := 0
	var order := range(wall_faces.size())
	order.shuffle()
	for i in order:
		var f: Array = wall_faces[i]
		_wall_decal(f[0] + Vector3.UP * rng.randf_range(0.9, 1.6) + (f[1] as Vector3).cross(Vector3.UP) * rng.randf_range(-0.5, 0.5), f[1], "blood_wall", rng.randf_range(0.9, 1.5), rng.randf_range(1.0, 1.5))
		n += 1
		if n >= 16:
			break


## A decal laid flat against a wall face (normal = outward), texture top up.
func _wall_decal(pos: Vector3, normal: Vector3, tname: String, w: float, h: float) -> void:
	var d := Decal.new()
	d.texture_albedo = Art.tex[tname]
	d.size = Vector3(w, 0.5, h)
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.cull_mask = 1
	deco.add_child(d)
	var y := normal.normalized()
	var z := Vector3.DOWN - y * Vector3.DOWN.dot(y)
	z = z.normalized()
	d.global_transform = Transform3D(Basis(y.cross(z).normalized(), y, z), pos)


## A ruined village south-west: broken walls on a rough grid, so there are
## alleys, dead ends and courtyards, a well in the square and a burnt-out car.
func _ruins() -> void:
	var stone := Art.mat("stone", Color(0.8, 0.78, 0.74), 1, 0.7)
	var brick := Art.mat("brick", Color(0.75, 0.7, 0.68), 1, 0.5)
	var o := Vector3(-74, 0, 50)
	var cell := 7.0
	for gx in 5:
		for gz in 5:
			var c := o + Vector3(gx * cell, 0, gz * cell)
			if gx == 2 and gz == 2:
				continue                  # the square
			var m := stone if (gx + gz) % 2 == 0 else brick
			if rng.randf() < 0.75:
				ruin_wall(c, c + Vector3(cell * rng.randf_range(0.5, 0.9), 0, 0), m, 0.25)
			if rng.randf() < 0.65:
				ruin_wall(c, c + Vector3(0, 0, cell * rng.randf_range(0.5, 0.9)), m, 0.25)
			if rng.randf() < 0.3:
				crate_stack(c + Vector3(rng.randf_range(1.5, 5), 0, rng.randf_range(1.5, 5)), rng.randf() * TAU)
	var sq := o + Vector3(2.5 * cell, 0, 2.5 * cell)
	cyl(nav, 1.0, 0.9, sq + Vector3.UP * 0.45, stone, true, 10)                  # the well
	cyl(deco, 0.8, 0.02, sq + Vector3.UP * 0.91, Art.mat("white", Color(0.02, 0.02, 0.03), 2), false, 10)
	for sx in [-1.0, 1.0]:
		box(deco, Vector3(0.12, 1.4, 0.12), sq + Vector3(sx * 0.8, 1.6, 0), Art.mat("darkwood"), 0.0, false)
	box(deco, Vector3(1.8, 0.12, 0.12), sq + Vector3(0, 2.25, 0), Art.mat("darkwood"), 0.0, false)
	_car(o + Vector3(1.5 * cell, 0, 4.4 * cell), 0.9, Color(0.12, 0.1, 0.09))
	streetlamp(sq + Vector3(3.0, 0, 3.0), true)


## The road out of the south gate: barricades staggered across it, wrecks,
## lamp posts (one still lit), drums.
func _south_road() -> void:
	var asphalt := Art.mat("concrete", Color(0.35, 0.35, 0.37), 1, 0.4)
	box(deco, Vector3(8.0, 0.03, 40.0), Vector3(0, 0.035, 35.0), asphalt, 0.0, false)
	barricade(Vector3(-1.5, 0, 22.0), 0.0)
	barricade(Vector3(2.2, 0, 30.0), 0.15)
	barricade(Vector3(-2.0, 0, 40.0), -0.1)
	_car(Vector3(3.0, 0, 46.0), 0.25, Color(0.4, 0.38, 0.3))
	for z in [20.0, 34.0, 48.0]:
		streetlamp(Vector3(-4.6, 0, z), z == 34.0)
	for i in 6:
		drum(Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(24, 50)), Color(0.45, 0.2, 0.12), rng.randf() < 0.3)


## A trench line zig-zagging across the east field: sandbag walls with gaps.
func _trench() -> void:
	var bag := Art.mat("sandbag", Color.WHITE, 1, 0.5)
	var pts := [Vector3(48, 0, -18), Vector3(54, 0, -10), Vector3(50, 0, -2), Vector3(56, 0, 6), Vector3(52, 0, 14)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := int(a.distance_to(b) / 1.2)
		var dir := (b - a).normalized()
		for k in n:
			if k == n / 2:
				continue                 # a gap to cross through
			var c := a + dir * (k + 0.5) * a.distance_to(b) / n
			obox(nav, Vector3(1.25, 0.95, 0.6), c + Vector3.UP * 0.47, Basis(Vector3.UP, atan2(dir.x, dir.z) + PI * 0.5 + rng.randf_range(-0.08, 0.08)), bag)


## Clutter inside the compound, round the maze and by the houses.
func _compound_clutter() -> void:
	for p in [Vector3(-11.5, 0, 3.5), Vector3(11.5, 0, -2.0), Vector3(-4.0, 0, -11.8), Vector3(9.0, 0, 11.5)]:
		pallet(p, rng.randf() * TAU, rng.randi_range(0, 3))
	for p in [Vector3(-12.0, 0, -4.0), Vector3(12.0, 0, 8.5), Vector3(-1.0, 0, 11.8)]:
		for k in 3:
			drum(p + Vector3(k * 0.65, 0, rng.randf_range(-0.2, 0.2)), [Color(0.45, 0.2, 0.12), Color(0.25, 0.3, 0.35)][k % 2], false)
	for p in [MAZE_O + Vector3(-3, 0, 10), MAZE_O + Vector3(30, 0, 30), HOUSE_A + Vector3(5.5, 0, 4.5), HOUSE_B + Vector3(-6, 0, -4)]:
		crate_stack(p, rng.randf() * TAU)
		drum(p + Vector3(1.4, 0, 0.6), Color(0.45, 0.2, 0.12), true)


## Big open ground: a frozen field to the east with a broken fence and hay
## bales, and the south field. Almost nothing to hide behind.
func _fields() -> void:
	var wood := Art.mat("wood", Color(0.8, 0.75, 0.7))
	var hay := Art.mat("sandbag", Color(0.95, 0.85, 0.55), 1, 0.6)
	for i in 14:
		var z := -20.0 + i * 2.8
		if rng.randf() < 0.3:
			continue
		obox(deco, Vector3(0.12, 1.1, 0.12), Vector3(41.0, 0.55, z), Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * 3.0, rng.randf_range(-0.2, 0.2))), wood, false)
		box(deco, Vector3(0.06, 0.1, 2.8), Vector3(41.0, 0.85, z + 1.4), wood, rng.randf_range(-0.08, 0.08), false)
	for i in 6:
		var p := Vector3(rng.randf_range(46, 61), 0, rng.randf_range(-18, 14))     # (the farmstead starts just past them)
		cyl(nav, 0.65, 1.1, p + Vector3.UP * 0.55, hay, true, 8).rotation.z = PI * 0.5
	for i in 4:
		var p := Vector3(rng.randf_range(-15, 30), 0, rng.randf_range(44, 56))
		cyl(nav, 0.65, 1.1, p + Vector3.UP * 0.55, hay, true, 8).rotation.z = PI * 0.5


# --------------------------------------------------------------- scrapyard maze

## A maze of shipping containers and scrap walls: tight, winding corridors
## (a recursive-backtracker maze, so there is always a way through), with a
## door across one passage.
func _maze() -> void:
	var n := MAZE_N
	var c := MAZE_CELL
	var visited := {}
	var open := {}      # "x,z,dir" -> true where a wall has been knocked through
	var stack: Array = [Vector2i(0, n - 1)]
	visited[Vector2i(0, n - 1)] = true
	while not stack.is_empty():
		var cur: Vector2i = stack.back()
		var nbs: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = cur + d
			if nb.x >= 0 and nb.y >= 0 and nb.x < n and nb.y < n and not visited.has(nb):
				nbs.append(nb)
		if nbs.is_empty():
			stack.pop_back()
			continue
		var nx: Vector2i = nbs[rng.randi() % nbs.size()]
		open[_edge_key(cur, nx)] = true
		visited[nx] = true
		stack.append(nx)
	# knock out a few extra walls so it loops a little
	for i in 7:
		var a := Vector2i(rng.randi_range(0, n - 2), rng.randi_range(0, n - 2))
		open[_edge_key(a, a + (Vector2i(1, 0) if rng.randf() < 0.5 else Vector2i(0, 1)))] = true
	var cols := [Color(0.55, 0.22, 0.15), Color(0.2, 0.32, 0.45), Color(0.3, 0.4, 0.25), Color(0.5, 0.42, 0.3)]
	var brick := Art.mat("brick", Color(0.85, 0.85, 0.85), 1, 0.5)
	var door_done := false
	for x in n + 1:
		for z in n + 1:
			# wall segment on the cell's west edge (runs along z) and north edge (runs along x)
			for vertical in [true, false]:
				var a := Vector2i(x, z)
				var b := a + (Vector2i(-1, 0) if vertical else Vector2i(0, -1))
				var along: bool = z < n if vertical else x < n
				if not along:
					continue
				var outer: bool = (vertical and (x == 0 or x == n)) or (not vertical and (z == 0 or z == n))
				# entrances: south side toward the compound, east side, and the far north-west corner
				if not vertical and z == n and x == 1:
					continue
				if vertical and x == n and z == 3:
					continue
				if not vertical and z == 0 and x == n - 2:
					continue
				if not outer and open.has(_edge_key(a, b)):
					# an open passage: put the scrapyard's one door across one of them
					if not door_done and x == 4 and z == 4:
						door_done = true
						var dp: Vector3 = MAZE_O + (Vector3(x * c, 0, (z + 0.5) * c) if vertical else Vector3((x + 0.5) * c, 0, z * c))
						map_build("door", Transform3D(Basis(Vector3.UP, PI * 0.5 if vertical else 0.0), dp))
					continue
				var mid: Vector3 = MAZE_O + (Vector3(x * c, 0, (z + 0.5) * c) if vertical else Vector3((x + 0.5) * c, 0, z * c))
				var h := rng.randf_range(2.5, 2.9)
				# containers dumped, not placed: skewed a few degrees and pushed off the line
				var yaw := (PI * 0.5 if vertical else 0.0) + rng.randf_range(-0.07, 0.07)
				var bs := Basis(Vector3.UP, yaw)
				var across := bs * Vector3(0, 0, 1)
				mid += across * rng.randf_range(-0.14, 0.14)
				var size := Vector3(c + 0.5, h, 0.5)
				for sd in [-1.0, 1.0]:
					wall_faces.append([mid + across * sd * 0.26, across * sd, c, h])
				if rng.randf() < 0.7:
					var col: Color = cols[rng.randi() % cols.size()] * rng.randf_range(0.8, 1.1)
					var m := Art.mat("metal", col, 1, 0.8)
					obox(nav, size, mid + Vector3.UP * h * 0.5, bs, m)
					for k in 3:
						obox(deco, Vector3(0.08, h, 0.56), mid + Vector3.UP * h * 0.5 + bs * Vector3((k - 1) * c * 0.3, 0, 0), bs, Art.mat("metal", col * 0.7, 1, 0.8), false)
					if rng.randf() < 0.18:
						# another container dropped on top, at an angle
						var col2: Color = cols[rng.randi() % cols.size()]
						obox(deco, Vector3(c * 0.9, 1.3, 0.55), mid + Vector3.UP * (h + 0.62) + across * rng.randf_range(-0.1, 0.1), bs * Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)), Art.mat("metal", col2, 1, 0.8), false)
				else:
					obox(nav, size, mid + Vector3.UP * h * 0.5, bs * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04)), brick)
	# a floodlight on a pole in the middle, half dead
	var pole := MAZE_O + Vector3(n * c * 0.5, 0, n * c * 0.5)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 0.8, 1.0)
	l.light_energy = 1.2
	l.omni_range = 12.0
	l.shadow_enabled = true
	deco.add_child(l)
	l.position = pole + Vector3(0, 6.0, 0)
	flicker_lights.append({"light": l, "base": 1.2, "bulb": null, "mode": "lamp"})
	cyl(deco, 0.08, 6.2, pole + Vector3(c * 0.5, 3.1, c * 0.5), Art.mat("metal"), false)


func _edge_key(a: Vector2i, b: Vector2i) -> String:
	var lo := a if (a.x < b.x or (a.x == b.x and a.y < b.y)) else b
	var hi := b if lo == a else a
	return "%d,%d-%d,%d" % [lo.x, lo.y, hi.x, hi.y]


# --------------------------------------------------------------- houses

## A destructible map structure with a fixed network id (same on every peer).
func map_build(kind: String, xf: Transform3D) -> Node:
	_map_id += 1
	var b := BuildsLib.create(kind)
	b.cost = {"house_wall": 300, "house_window": 260, "door": 400}.get(kind, b.cost)
	if kind != "door":
		# walls are in the navmesh (zombies path to the doors); doors are not (zombies smash them)
		b.layer = Game.L_BUILD | Game.L_NAVWALL
	nav.add_child(b)
	b.global_transform = xf
	b.owner_source = "map"
	Net.register_build(b, _map_id)
	map_builds.append(b)
	if OS.has_environment("GP_WEAKWALLS") and kind != "door":
		b.hp = 20.0
	return b


## An 8 x 6 m timber house: corner posts and a pitched roof that stay, plank
## walls (one boarded-up window per side) and doors that the dead can break.
func _house(c: Vector3, rot: float, kind: String) -> void:
	var bs := Basis(Vector3.UP, rot)
	var post := Art.mat("darkwood", Color(0.9, 0.85, 0.8), 1, 1.0)
	var roof_m := Art.mat("darkwood", Color(0.55, 0.5, 0.48), 1, 0.6)
	var floor_m := Art.mat("wood", Color(0.6, 0.52, 0.45), 1, 0.8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(nav, Vector3(0.3, 2.9, 0.3), c + bs * Vector3(sx * 4.0, 1.45, sz * 3.0), post, rot)
	# walls: 4 panels on the long sides, 3 on the short ones
	var front_door := 1 if kind == "hearth" else 2
	for side in [-1.0, 1.0]:
		for i in 4:
			var lp := Vector3(-3.0 + i * 2.0, 0, side * 3.0)
			var k := "house_wall"
			if side > 0 and i == front_door:
				k = "door"
			elif i == (3 if side > 0 else 1):
				k = "house_window"
			map_build(k, Transform3D(bs, c + bs * lp))
		for i in 3:
			var lp := Vector3(side * 4.0, 0, -2.0 + i * 2.0)
			var k := "house_wall"
			if side < 0 and i == 1 and kind == "charnel":
				k = "door"          # a back door
			elif side > 0 and i == 1:
				k = "house_window"
			map_build(k, Transform3D(bs * Basis(Vector3.UP, PI * 0.5), c + bs * lp))
	# floorboards (visual) and the roof (solid: the Shade likes to stand on it)
	var fl := box(deco, Vector3(8.0, 0.06, 6.0), c + Vector3.UP * 0.07, floor_m, rot, false)
	for side in [-1.0, 1.0]:
		var sb := StaticBody3D.new()
		sb.collision_layer = Game.L_WORLD
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(8.8, 0.14, 3.7)
		cs.shape = bx
		sb.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = Art.bevel_box(bx.size)
		mi.material_override = roof_m
		sb.add_child(mi)
		nav.add_child(sb)
		sb.global_transform = Transform3D(bs * Basis(Vector3.RIGHT, side * 0.27), c + bs * Vector3(0, 3.28, side * 1.68))
	for sx in [-1.0, 1.0]:
		var g := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(6.4, 0.85, 0.16)
		g.mesh = pm
		g.material_override = post
		deco.add_child(g)
		g.global_transform = Transform3D(bs * Basis(Vector3.UP, PI * 0.5), c + bs * Vector3(sx * 4.0, 3.12, 0))
	if kind == "hearth":
		_hearth(c, bs)
	else:
		_charnel_props(c, bs)


## Inside the first house: a stone fireplace that someone put out in a hurry.
## The coals still glow and smoke curls up out of them and out of the chimney.
func _hearth(c: Vector3, bs: Basis) -> void:
	var stone := Art.mat("stone", Color(0.8, 0.78, 0.75), 1, 1.0)
	var soot := Art.mat("white", Color(0.05, 0.045, 0.04), 2)
	var ry := bs.get_euler().y
	# a hollow stone fireplace against the end wall: jambs, lintel, back, hearthstone, mantel
	for sz in [-1.0, 1.0]:
		box(nav, Vector3(0.8, 1.0, 0.45), c + bs * Vector3(-3.45, 0.5, sz * 0.78), stone, ry)
	box(nav, Vector3(0.8, 0.45, 2.0), c + bs * Vector3(-3.45, 1.22, 0.0), stone, ry)
	box(nav, Vector3(0.2, 1.0, 1.15), c + bs * Vector3(-3.75, 0.5, 0.0), soot, ry)
	box(deco, Vector3(1.5, 0.1, 2.3), c + bs * Vector3(-3.0, 0.12, 0.0), stone, ry, false)
	box(deco, Vector3(0.35, 0.08, 2.2), c + bs * Vector3(-3.05, 1.48, 0.0), Art.mat("darkwood"), ry, false)
	box(deco, Vector3(0.7, 1.4, 1.2), c + bs * Vector3(-3.5, 2.15, 0.0), stone, ry, false)          # chimney breast
	box(deco, Vector3(0.9, 2.6, 1.0), c + bs * Vector3(-3.5, 3.6, 0.0), stone, ry, false)           # chimney stack
	# glowing coals in the firebox, grey ash spilling out
	var ash := Art.mat("white", Color(0.25, 0.24, 0.23), 2)
	for i in 11:
		var lp := Vector3(-3.4 + rng.randf_range(-0.15, 0.2), 0.2, rng.randf_range(-0.4, 0.4))
		var glow := rng.randf_range(0.5, 1.6)
		box(deco, Vector3(0.12, 0.07, 0.13), c + bs * lp, Art.mat("white", Color(0.25, 0.06, 0.02), 2, 1.0, Color(1.6, 0.35, 0.05) * glow), rng.randf() * 3.0, false)
	box(deco, Vector3(0.9, 0.04, 1.1), c + bs * Vector3(-3.1, 0.18, 0.0), ash, ry, false)
	for i in 3:
		box(deco, Vector3(0.6, 0.12, 0.12), c + bs * Vector3(-3.35, 0.27, -0.2 + i * 0.2), Art.mat("darkwood", Color(0.3, 0.25, 0.22)), ry + rng.randf_range(-0.3, 0.3), false)  # charred logs
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.38, 0.12)
	l.light_energy = 1.1
	l.omni_range = 5.0
	l.shadow_enabled = true
	deco.add_child(l)
	l.position = c + bs * Vector3(-3.0, 0.35, 0.0)
	flicker_lights.append({"light": l, "base": 1.1, "bulb": null, "mode": "ember"})
	smoke.append({"pos": c + bs * Vector3(-3.35, 0.3, 0.0), "rate": 26, "spread": 0.25, "rise": 0.5, "wind": 0.05})
	smoke.append({"pos": c + bs * Vector3(-3.5, 4.95, 0.0), "rate": 40, "spread": 0.3, "rise": 0.9, "wind": 0.6})
	# the bucket that did it, tipped over in a puddle
	var bucket := cyl(deco, 0.16, 0.32, c + bs * Vector3(-2.3, 0.16, 1.1), Art.mat("metal", Color(0.6, 0.6, 0.62)), false, 8)
	bucket.rotation = Vector3(PI * 0.5, 0.3, 0)
	box(deco, Vector3(1.3, 0.01, 0.9), c + bs * Vector3(-2.5, 0.105, 0.6), Art.mat("white", Color(0.04, 0.05, 0.06), 2), bs.get_euler().y + 0.3, false)
	# a table, a chair knocked over, a bed in the corner
	var wood := Art.mat("wood", Color(0.8, 0.7, 0.6), 1, 1.0)
	box(nav, Vector3(1.4, 0.08, 0.8), c + bs * Vector3(0.8, 0.78, -0.6), wood, bs.get_euler().y)
	for lx in [-0.6, 0.6]:
		for lz in [-0.32, 0.32]:
			box(deco, Vector3(0.07, 0.75, 0.07), c + bs * Vector3(0.8 + lx, 0.38, -0.6 + lz), wood, bs.get_euler().y, false)
	var ch := box(deco, Vector3(0.45, 0.06, 0.45), c + bs * Vector3(1.9, 0.28, 0.3), wood, bs.get_euler().y + 0.5, false)
	ch.rotation.z = PI * 0.45
	box(nav, Vector3(2.0, 0.45, 1.0), c + bs * Vector3(2.8, 0.25, -2.2), Art.mat("cloth", Color(0.45, 0.4, 0.35), 1, 1.0), bs.get_euler().y)


## Inside the second house: the floor is covered in bodies (placed by populate()).
func _charnel_props(c: Vector3, bs: Basis) -> void:
	var blood := Art.mat("white", Color(0.18, 0.015, 0.01), 2)
	for i in 7:
		var lp := Vector3(rng.randf_range(-3.2, 3.2), 0.105, rng.randf_range(-2.3, 2.3))
		box(deco, Vector3(rng.randf_range(0.8, 1.8), 0.01, rng.randf_range(0.6, 1.4)), c + bs * lp, blood, rng.randf() * 3.0, false)
	var wood := Art.mat("wood", Color(0.7, 0.6, 0.5), 1, 1.0)
	var t := box(deco, Vector3(1.4, 0.08, 0.8), c + bs * Vector3(2.4, 0.42, 1.6), wood, bs.get_euler().y + 0.8, false)
	t.rotation.x = PI * 0.5
	# a lantern on the floor, guttering
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 0.7
	l.omni_range = 5.0
	l.shadow_enabled = true
	deco.add_child(l)
	l.position = c + bs * Vector3(-2.6, 0.35, 1.8)
	flicker_lights.append({"light": l, "base": 0.7, "bulb": null, "mode": "fire"})
	box(deco, Vector3(0.14, 0.24, 0.14), c + bs * Vector3(-2.6, 0.18, 1.8), Art.mat("white", Color(0.3, 0.2, 0.1), 2, 1.0, Color(1.2, 0.6, 0.2)), 0.0, false)


## Things that need the rest of the game up and running: the dead in the
## charnel house, the smoke and the sounds of the houses.
func populate(world: Node3D) -> void:
	var bs := Basis(Vector3.UP, -0.4)
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var types := ["walker", "walker", "runner", "walker", "brute", "walker", "walker", "runner"]
	for i in types.size():
		var e := EnemyLib.new()
		e.setup_puppet(types[i], [1.0, 0.97, 0.92, 1.03, 1.3, 1.0, 0.95, 0.9][i], 7000 + i * 13)
		world.add_child(e)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.remove_from_group("enemy")
		e.collision_layer = 0
		e.collision_mask = 0
		e.rising = 0.0
		e.model.position = Vector3.ZERO
		var lp := Vector3(r.randf_range(-3.0, 3.0), 0.13 + (0.32 if i >= 6 else 0.0), r.randf_range(-2.0, 2.0))
		var face_down := r.randf() < 0.4
		e.global_transform = Transform3D(bs * Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5 if face_down else PI * 0.5), HOUSE_B + bs * lp)
		for k in e.pivots:
			if k != "hips":
				(e.pivots[k] as Node3D).rotation = Vector3(r.randf_range(-0.9, 0.9), r.randf_range(-0.5, 0.5), r.randf_range(-1.2, 1.2))
		e.jaw.rotation.x = -r.randf_range(0.2, 0.6)
		e.sync_bones()
		e.dead_eyes()
		static_props.append(e)
		for m in e.all_meshes:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if m.has_meta("eye"):
				m.material_override = Art.eye_dead_mat
	for sm in smoke:
		_smoke_emitter(world, sm)
	_loop_sound(world, "embers", HOUSE_A + Basis(Vector3.UP, 0.25) * Vector3(-2.8, 0.4, 0.0), -8.0, 12.0)
	_loop_sound(world, "flies", HOUSE_B + Vector3(0, 1.0, 0), -4.0, 14.0)


func _smoke_emitter(world: Node3D, sm: Dictionary) -> void:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = sm["spread"]
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = float(sm["rise"]) * 0.6
	pm.initial_velocity_max = float(sm["rise"])
	pm.gravity = Vector3(float(sm["wind"]), 0.12, 0.0)
	pm.damping_min = 0.2
	pm.damping_max = 0.5
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.45, 0.42, 0.4, 0.0))
	grad.add_point(0.15, Color(0.4, 0.38, 0.36, 0.35))
	grad.set_color(grad.get_point_count() - 1, Color(0.3, 0.3, 0.32, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 2.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Art.tex["soft"]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	p.draw_pass_1 = q
	p.amount = int(sm["rate"])
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # moving smoke would redraw every shadow map round it, every frame
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8))
	world.add_child(p)
	p.global_position = sm["pos"]


func _loop_sound(world: Node3D, sname: String, pos: Vector3, vol: float, unit: float) -> void:
	if not Sfx.sounds.has(sname):
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.sounds[sname]
	a.bus = "SFX"
	a.volume_db = vol
	a.unit_size = unit
	a.max_distance = 40.0
	world.add_child(a)
	a.global_position = pos
	a.play()


func _boundary() -> void:
	for s in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var sb := StaticBody3D.new()
		sb.collision_layer = Game.L_WORLD | Game.L_PROJ
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2, 20, edge * 2 + 10) if s.x != 0 else Vector3(edge * 2 + 10, 20, 2)
		cs.shape = bs
		sb.add_child(cs)
		deco.add_child(sb)  # not part of nav bake
		sb.position = s * edge + Vector3.UP * 10.0


# --------------------------------------------------------------- the outskirts
# The Compound's ground was 180 m across; the outskirts take it to 360 m. A
# ring of places round the old ground, each with somewhere roofed to fight
# from or hide in: a gas station up the north road, a farmstead with a barn to
# the east, a church and its graveyard to the south, a sawmill camp to the
# west, an army checkpoint (north-east), a half-collapsed warehouse (south-
# east), a swamp with a boathouse (south-west) and an electricity substation
# (north-west). Roads, power lines, fences, wrecks and dead trees between.

var zones: Array = []          # [centre, radius]: kept clear of scattered trees


func _outskirts() -> void:
	# the outlying sites, closed in round the compound (about 85 m out)
	zones = [[Vector3(16, 0, -84), 24.0], [Vector3(88, 0, 4), 30.0], [Vector3(-12, 0, 88), 30.0],
		[Vector3(-88, 0, -6), 28.0], [Vector3(84, 0, -82), 22.0], [Vector3(84, 0, 84), 28.0],
		[Vector3(-84, 0, 84), 26.0], [Vector3(-84, 0, -84), 18.0]]
	_roads()
	_gas_station(Vector3(16, 0, -84))
	_farmstead(Vector3(88, 0, 4))
	_church(Vector3(-12, 0, 88))
	_sawmill(Vector3(-88, 0, -6))
	_checkpoint(Vector3(84, 0, -82))
	_warehouse(Vector3(84, 0, 84))
	_swamp(Vector3(-84, 0, 84))
	_substation(Vector3(-84, 0, -84))
	_fences()


func _in_zone(p: Vector3) -> bool:
	for z in zones:
		if p.distance_to(z[0]) < float(z[1]):
			return true
	# the roads
	if absf(p.x) < 6.0 and p.z < -40.0:
		return true
	if absf(p.z - 64.0) < 6.0 and absf(p.x) > 10.0:
		return true
	return false


## Mark something that hangs off or sits on top of something else (roofs,
## wires): the level's alignment check leaves those alone.
func _hang(n: Node3D) -> Node3D:
	n.set_meta("hangs", true)
	return n


## A building: four walls (with door gaps), lintels over the doors, and a roof.
## Local frame: x across `w`, z along `d`; sides "n" (-z) "s" (+z) "e" (+x) "w" (-x).
## roof: "pitch" (ridge along z), "flat" or "none"; `gap` leaves a stretch of
## the roof fallen in (a fraction along z, 0 = none).
func _building(c: Vector3, yaw: float, w: float, d: float, h: float, wall_m: Material, roof_m: Material,
		doors: Dictionary, roof: String = "pitch", gap: float = 0.0, pitch: float = 0.55) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var t := 0.3
	var sides := {"n": [Vector3(0, 0, -d * 0.5), w, Vector3.RIGHT], "s": [Vector3(0, 0, d * 0.5), w, Vector3.RIGHT],
		"e": [Vector3(w * 0.5, 0, 0), d, Vector3.BACK], "w": [Vector3(-w * 0.5, 0, 0), d, Vector3.BACK]}
	for k in sides:
		var sd: Array = sides[k]
		var mid: Vector3 = sd[0]
		var len: float = sd[1]
		var along: Vector3 = sd[2]
		var segs: Array = [[-len * 0.5, len * 0.5]]
		if doors.has(k):
			var dw: float = doors[k][0]
			var off: float = doors[k][1] if doors[k].size() > 1 else 0.0
			segs = [[-len * 0.5, off - dw * 0.5], [off + dw * 0.5, len * 0.5]]
		for sg in segs:
			var a: float = sg[0]
			var b: float = sg[1]
			if b - a < 0.05:
				continue
			var cen: Vector3 = mid + along * ((a + b) * 0.5)
			var size := Vector3(b - a + (t if k == "n" or k == "s" else 0.0), h, t) if along == Vector3.RIGHT else Vector3(t, h, b - a)
			obox(nav, size, c + bs * (cen + Vector3.UP * h * 0.5), bs, wall_m)
		if doors.has(k):
			var dw2: float = doors[k][0]
			var off2: float = doors[k][1] if doors[k].size() > 1 else 0.0
			var dh: float = doors[k][2] if doors[k].size() > 2 else 2.4
			if dh < h - 0.05:
				var lc: Vector3 = mid + along * off2 + Vector3.UP * (dh + (h - dh) * 0.5)
				var ls := Vector3(dw2, h - dh, t) if along == Vector3.RIGHT else Vector3(t, h - dh, dw2)
				_hang(obox(deco, ls, c + bs * lc, bs, wall_m, false))
	if roof == "flat":
		var n := 6
		for i in n:
			var z0 := -d * 0.5 + d * float(i) / n
			if gap > 0.0 and float(i) / n > 1.0 - gap - 0.01:
				continue
			_hang(obox(deco, Vector3(w + 0.6, 0.2, d / n + 0.02), c + bs * Vector3(0, h + 0.1, z0 + d / n * 0.5), bs, roof_m, false))
	elif roof == "pitch":
		var rise := (w * 0.5) * tan(pitch)
		var slab := (w * 0.5) / cos(pitch) + 0.5
		var n2 := 6
		for i in n2:
			var z1 := -d * 0.5 + d * float(i) / n2
			if gap > 0.0 and float(i) / n2 > 1.0 - gap - 0.01:
				continue
			for sx in [-1.0, 1.0]:
				var pos := Vector3(sx * w * 0.25, h + rise * 0.5 + 0.1, z1 + d / n2 * 0.5)
				_hang(obox(deco, Vector3(slab, 0.18, d / n2 + 0.04), c + bs * pos, bs * Basis(Vector3.BACK, -sx * pitch), roof_m, false))
		# the gable ends: stepped triangles up to the ridge
		for zs in [-1.0, 1.0]:
			for k2 in 4:
				var f := float(k2) / 4.0
				var gw := w * (1.0 - f) - 0.2
				_hang(obox(deco, Vector3(gw, rise / 4.0 + 0.02, t), c + bs * Vector3(0, h + rise * (f + 0.125), zs * d * 0.5), bs, wall_m, false))


## A sagging wire between two points (a few straight spans dipping in the middle).
func _wire(a: Vector3, b: Vector3, sag: float, m: Material) -> void:
	var pts := [a, a.lerp(b, 0.33) + Vector3.DOWN * sag * 0.85, a.lerp(b, 0.67) + Vector3.DOWN * sag * 0.85, b]
	for k in 3:
		var p0: Vector3 = pts[k]
		var p1: Vector3 = pts[k + 1]
		var seg := cyl(deco, 0.02, p0.distance_to(p1), (p0 + p1) * 0.5, m, false, 3)
		var y := (p1 - p0).normalized()
		var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var x := ref.cross(y).normalized()
		seg.basis = Basis(x, y, x.cross(y).normalized())
		_hang(seg)


func _lantern(p: Vector3, col: Color, energy: float, rng_m: float, mode: String = "lamp") -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	deco.add_child(l)
	l.position = p
	var bulb := box(deco, Vector3(0.14, 0.18, 0.14), p, Art.mat("white", col * 0.5, 2, 1.0, col * 1.5), 0.0, false)
	_hang(bulb)
	flicker_lights.append({"light": l, "base": energy, "bulb": bulb, "mode": mode})


func _dead_tree(p: Vector3) -> void:
	var vi := rng.randi()
	_place_tree(p, TreesLib.bare(vi, true), rng.randf_range(0.5, 1.05), [], TreesLib.bare_shadow(vi, true))


# ---- roads, power lines

func _roads() -> void:
	var tar := Art.mat("concrete", Color(0.32, 0.32, 0.33), 1, 0.5, Color.BLACK, 0.1)
	var paint := Art.mat("white", Color(0.55, 0.52, 0.4), 2)
	# the north road, from the compound's north side out to the edge
	box(deco, Vector3(7.0, 0.04, 80.0), Vector3(0, 0.06, -82.0), tar, 0.0, false)
	for z in range(-118, -42, 6):
		box(deco, Vector3(0.18, 0.045, 2.6), Vector3(0, 0.08, z), paint, 0.0, false)
	# a cross road far to the south, east to west
	box(deco, Vector3(110.0, 0.04, 7.0), Vector3(-65, 0.06, 64.0), tar, 0.0, false)
	box(deco, Vector3(110.0, 0.04, 7.0), Vector3(65, 0.06, 64.0), tar, 0.0, false)
	# a burned-out convoy stopped on the north road
	for k in 5:
		var z := -60.0 - k * 12.0 + rng.randf_range(-2.0, 2.0)
		_car(Vector3(rng.randf_range(-1.8, 1.8), 0, z), rng.randf_range(-0.4, 0.4) + (PI if k % 2 == 0 else 0.0), Color(0.18, 0.16, 0.15))
	# power poles along the north road, wires sagging between them
	var wood := Art.mat("darkwood", Color(0.8, 0.8, 0.8), 1, 1.0)
	var wire_m := Art.mat("gunmetal", Color(0.2, 0.2, 0.2), 2, 1.0)
	var prev: Array = []
	for k in 6:
		var pz := -48.0 - k * 14.0
		var pole := Vector3(-5.5, 0, pz)
		var lean := rng.randf_range(-0.05, 0.05) if k != 3 else 0.22      # one pole leaning hard
		var pc := cyl(nav, 0.13, 8.0, pole + Vector3.UP * 4.0, wood, true, 6)
		pc.rotation.z = lean
		var top := pole + Vector3(-sin(lean) * 7.6, 7.6, 0)
		_hang(box(deco, Vector3(2.0, 0.12, 0.12), top, wood, 0.0, false))
		var ends: Array = [top + Vector3(-0.85, 0.1, 0), top + Vector3(0.85, 0.1, 0), top + Vector3(0, 0.1, 0)]
		if not prev.is_empty():
			for w in 3:
				if k == 4 and w == 1:
					continue                    # a snapped line
				_wire(prev[w], ends[w], rng.randf_range(0.5, 0.9), wire_m)
		prev = ends
	# the snapped line hanging down to the ground
	_wire(Vector3(-5.5 + 0.85, 7.7, -48.0 - 3 * 14.0), Vector3(-3.0, 0.1, -48.0 - 3 * 14.0 - 6.0), 0.3, wire_m)


# ---- north: the gas station

func _gas_station(c: Vector3) -> void:
	var steel := Art.mat("metal", Color(0.55, 0.55, 0.55), 1, 1.0)
	var paint := Art.mat("metal", Color(0.6, 0.18, 0.12), 1, 1.0)
	var conc := Art.mat("concrete", Color(0.6, 0.6, 0.6), 1, 0.4)
	box(deco, Vector3(22, 0.05, 18), c + Vector3(0, 0.07, 0), conc, 0.0, false)   # the forecourt
	# the canopy over the pumps, on four pillars
	for sx in [-4.5, 4.5]:
		for sz in [-3.0, 3.0]:
			box(nav, Vector3(0.4, 4.6, 0.4), c + Vector3(sx, 2.3, sz), steel)
	_hang(box(deco, Vector3(12.5, 0.5, 9.0), c + Vector3(0, 4.85, 0), steel, 0.0, false))
	_hang(box(deco, Vector3(12.6, 0.35, 0.1), c + Vector3(0, 4.85, -4.55), paint, 0.0, false))   # the red fascia
	_hang(box(deco, Vector3(12.6, 0.35, 0.1), c + Vector3(0, 4.85, 4.55), paint, 0.0, false))
	_lantern(c + Vector3(-2.0, 4.45, 0.0), Color(0.75, 0.95, 0.8), 1.6, 12.0)     # one tube still flickering
	# pump islands
	for sz in [-1.5, 1.5]:
		box(nav, Vector3(6.0, 0.2, 1.0), c + Vector3(0, 0.1, sz), conc)
		for sx in [-1.8, 1.8]:
			box(nav, Vector3(0.6, 1.5, 0.45), c + Vector3(sx, 0.95, sz), paint)
			box(deco, Vector3(0.5, 0.3, 0.02), c + Vector3(sx, 1.4, sz - 0.24), Art.mat("white", Color(0.3, 0.35, 0.3), 2), 0.0, false)
	# the shop behind, door facing the road
	_building(c + Vector3(9.5, 0, 0), 0.0, 6.0, 9.0, 3.2, Art.mat("brick", Color(0.75, 0.7, 0.65), 1, 0.5),
		Art.mat("metal", Color(0.35, 0.35, 0.35), 1, 1.0), {"w": [1.4, -2.0, 2.2], "n": [1.2, 1.0, 2.2]}, "flat", 0.25)
	box(nav, Vector3(0.8, 1.0, 4.0), c + Vector3(10.8, 0.5, 0.5), Art.mat("darkwood"))   # the counter
	_barrel_fire(c + Vector3(-7.0, 0, 6.0))
	_car(c + Vector3(-1.0, 0, -6.5), 1.57, Color(0.3, 0.32, 0.35))
	for k in 4:
		drum(c + Vector3(7.5 + k * 0.7, 0, 5.8), Color(0.4, 0.15, 0.1), k == 2)


# ---- east: the farmstead

func _farmstead(c: Vector3) -> void:
	var plank := Art.mat("wood", Color(0.55, 0.3, 0.22), 1, 0.8)
	var roof := Art.mat("metal", Color(0.35, 0.3, 0.28), 1, 0.8)
	var hay := Art.mat("cloth", Color(0.75, 0.65, 0.35), 1, 1.5)
	# the barn, big doors open to the west
	_building(c, 0.0, 14.0, 20.0, 6.0, plank, roof, {"w": [5.0, -2.0, 4.6], "e": [1.4, 6.0, 2.3]}, "pitch", 0.0, 0.62)
	for k in 9:
		var hp := c + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-8, 8))
		var stack := rng.randi_range(1, 2)
		for st in stack:
			obox(nav if st == 0 else deco, Vector3(1.2, 0.6, 0.8), hp + Vector3(0, 0.3 + st * 0.6, 0), Basis(Vector3.UP, rng.randf() * TAU), hay, st == 0)
	_lantern(c + Vector3(0, 4.2, 3.0), Color(1.0, 0.7, 0.35), 1.4, 11.0, "molten")
	# the silo, rusting
	var silo := Vector3(c.x + 14.0, 0, c.z - 15.0)
	cyl(nav, 3.0, 14.0, silo + Vector3.UP * 7.0, Art.mat("metal", Color(0.55, 0.45, 0.38), 1, 0.6), true, 12)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.05
	sm.height = 3.2
	sm.radial_segments = Game.segs(12)
	sm.rings = Game.rings(4)
	dome.mesh = sm
	dome.material_override = Art.mat("metal", Color(0.5, 0.42, 0.36), 1, 0.6)
	deco.add_child(dome)
	dome.position = silo + Vector3.UP * 14.0
	_hang(dome)
	# hay bales round the yard, a wrecked tractor, a scarecrow in the field
	for k in 6:
		var hp2 := c + Vector3(rng.randf_range(-18, -9), 0.0, rng.randf_range(-16, 16))
		var bale := cyl(nav, 0.75, 1.2, hp2 + Vector3.UP * 0.75, hay, true, 10)
		bale.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)
	var tr := c + Vector3(-14.0, 0, 14.0)
	box(nav, Vector3(1.8, 1.2, 3.2), tr + Vector3(0, 1.0, 0), Art.mat("metal", Color(0.3, 0.38, 0.22), 1, 1.0), 0.3)
	for sx in [-1.0, 1.0]:
		var wh := cyl(nav, 0.85, 0.45, tr + Basis(Vector3.UP, 0.3) * Vector3(sx * 1.1, 0.85, 1.0), Art.mat("gunmetal"), true, 10)
		wh.basis = Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, PI * 0.5)
	var sc := c + Vector3(-24.0, 0, -12.0)
	cyl(nav, 0.06, 2.4, sc + Vector3.UP * 1.2, Art.mat("darkwood"), true, 4)
	_hang(box(deco, Vector3(1.4, 0.08, 0.08), sc + Vector3.UP * 1.9, Art.mat("darkwood"), 0.0, false))
	_hang(box(deco, Vector3(0.5, 0.7, 0.3), sc + Vector3.UP * 1.65, Art.mat("rags"), 0.0, false))
	_hang(box(deco, Vector3(0.3, 0.32, 0.3), sc + Vector3.UP * 2.25, Art.mat("cloth", Color(0.6, 0.55, 0.4)), 0.0, false))
	# a farmhouse gone to ruin across the yard
	var stone := Art.mat("stone", Color(0.75, 0.72, 0.68), 1, 0.7)
	var fh := c + Vector3(-6.0, 0, 26.0)
	ruin_wall(fh + Vector3(-5, 0, -4), fh + Vector3(5, 0, -4), stone, 0.3)
	ruin_wall(fh + Vector3(5, 0, -4), fh + Vector3(5, 0, 4), stone, 0.3)
	ruin_wall(fh + Vector3(-5, 0, 4), fh + Vector3(-5, 0, -4), stone, 0.4)


# ---- south: the church

func _church(c: Vector3) -> void:
	var stone := Art.mat("stone", Color(0.7, 0.68, 0.66), 1, 0.6)
	var slate := Art.mat("stone", Color(0.3, 0.3, 0.34), 1, 1.2)
	var wood := Art.mat("darkwood", Color(0.9, 0.85, 0.8), 1, 1.0)
	# the nave: door at the north end facing the compound, roof fallen in at the far end
	_building(c, 0.0, 10.0, 22.0, 7.0, stone, slate, {"n": [2.2, 0.0, 3.4], "e": [1.0, 4.0, 2.2]}, "pitch", 0.2, 0.75)
	# the bell tower at the south end
	var tw := c + Vector3(0, 0, 13.0)
	for sx in [-1.0, 1.0]:
		box(nav, Vector3(0.6, 16.0, 4.0), tw + Vector3(sx * 1.7, 8.0, 0), stone)
	box(nav, Vector3(4.0, 16.0, 0.6), tw + Vector3(0, 8.0, 1.7), stone)
	_hang(box(deco, Vector3(4.4, 0.4, 4.4), tw + Vector3(0, 16.2, 0), slate, 0.0, false))
	var spire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 2.6
	cm.height = 6.0
	cm.radial_segments = Game.segs(4)
	spire.mesh = cm
	spire.material_override = slate
	deco.add_child(spire)
	spire.position = tw + Vector3.UP * 19.4
	spire.rotation.y = PI * 0.25
	_hang(spire)
	_hang(cyl(deco, 0.7, 0.9, tw + Vector3.UP * 13.5, Art.mat("metal", Color(0.45, 0.4, 0.3), 1, 1.0), false, 8))   # the bell
	# pews, the altar and candles
	for k in 7:
		for sx in [-1.0, 1.0]:
			var tilt := rng.randf_range(-0.1, 0.1) if rng.randf() < 0.7 else rng.randf_range(0.4, 1.2)
			box(nav, Vector3(3.2, 0.5, 0.5), c + Vector3(sx * 2.3, 0.25, -6.0 + k * 1.9), wood, tilt)
	box(nav, Vector3(3.0, 1.0, 1.2), c + Vector3(0, 0.5, 9.0), stone)
	_hang(box(deco, Vector3(0.12, 2.6, 0.12), c + Vector3(0, 2.4, 10.2), wood, 0.0, false))
	_hang(box(deco, Vector3(1.2, 0.12, 0.12), c + Vector3(0, 3.2, 10.2), wood, 0.0, false))
	_lantern(c + Vector3(0.9, 1.15, 9.0), Color(1.0, 0.65, 0.3), 1.2, 8.0, "fire")
	_lantern(c + Vector3(-0.9, 1.15, 9.0), Color(1.0, 0.65, 0.3), 1.0, 7.0, "fire")
	# the graveyard round it: crosses and leaning stones in rows, an iron fence
	var iron := Art.mat("gunmetal", Color(0.5, 0.5, 0.5), 1, 1.0)
	for row in 5:
		for k in 8:
			var gp := c + Vector3(9.0 + row * 2.6, 0, -10.0 + k * 2.8) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
			if rng.randf() < 0.5:
				var g := box(nav, Vector3(0.12, 1.1, 0.12), gp + Vector3.UP * 0.55, wood, 0.0)
				g.rotation.z = rng.randf_range(-0.15, 0.15)
				_hang(box(deco, Vector3(0.6, 0.1, 0.1), gp + Vector3.UP * 0.8, wood, 0.0, false))
			else:
				box(nav, Vector3(0.7, 0.9, 0.18), gp + Vector3.UP * 0.4, stone, rng.randf_range(-0.2, 0.2))
	for k in 30:
		var fp := c + Vector3(7.0 + k * 0.5 if k < 30 else 0.0, 0, -12.0)
		cyl(deco, 0.03, 1.4, fp + Vector3.UP * 0.7, iron, false, 4)
	_hang(box(deco, Vector3(15.0, 0.05, 0.05), c + Vector3(14.25, 1.3, -12.0), iron, 0.0, false))


# ---- west: the sawmill camp

func _sawmill(c: Vector3) -> void:
	var wood := Art.mat("wood", Color(0.7, 0.6, 0.5), 1, 1.0)
	var dark := Art.mat("darkwood", Color.WHITE, 1, 1.0)
	var bark := Art.mat("bark", Color.WHITE, 1, 1.0)
	var tin := Art.mat("metal", Color(0.4, 0.38, 0.35), 1, 0.8)
	# the open-sided shed: posts and a pitched roof
	var rise := 6.0 * 0.5 * tan(0.5)
	for sx in [-6.0, 6.0]:
		for k in 5:
			cyl(nav, 0.16, 4.4, c + Vector3(sx, 2.2, -10.0 + k * 5.0), dark, true, 6)
	for k in 6:
		for sx2 in [-1.0, 1.0]:
			_hang(obox(deco, Vector3(6.9, 0.16, 3.6), c + Vector3(sx2 * 3.0, 4.4 + rise * 0.5, -8.75 + k * 3.5), Basis(Vector3.BACK, -sx2 * 0.5), tin, false))
	# the saw bench and its blade
	box(nav, Vector3(1.4, 0.9, 7.0), c + Vector3(0, 0.45, 0), dark)
	var blade := cyl(deco, 0.7, 0.03, c + Vector3(0, 1.1, 0.0), Art.mat("metal", Color(0.75, 0.75, 0.78), 1, 1.0), false, 16)
	blade.rotation.z = PI * 0.5
	_hang(blade)
	var log := cyl(nav, 0.4, 5.0, c + Vector3(0, 1.3, -2.0), bark, true, 8)
	log.rotation.x = PI * 0.5
	# log piles
	for pile in 3:
		var lp := c + Vector3(-12.0, 0, -12.0 + pile * 9.0)
		for row in 3:
			for k in 4 - row:
				var lg := cyl(nav if row == 0 else deco, 0.35, 6.0, lp + Vector3(-1.05 + row * 0.35 + k * 0.7, 0.35 + row * 0.6, 0), bark, row == 0, 7)
				lg.rotation.x = PI * 0.5
	# two cabins
	for cb in [[c + Vector3(16, 0, 14), 0.2], [c + Vector3(14, 0, -18), -0.3]]:
		_building(cb[0], cb[1], 5.0, 6.0, 2.8, wood, tin, {"w": [1.1, 0.5, 2.1]}, "pitch", 0.0, 0.6)
		_lantern((cb[0] as Vector3) + Basis(Vector3.UP, cb[1]) * Vector3(0, 2.2, 0), Color(1.0, 0.6, 0.3), 0.9, 7.0, "ember")
	# the camp fire, gone to embers, and an axe in a stump
	_barrel_fire(c + Vector3(9.0, 0, -2.0))
	cyl(nav, 0.4, 0.6, c + Vector3(7.0, 0.3, 3.0), bark, true, 8)
	_hang(box(deco, Vector3(0.05, 0.6, 0.05), c + Vector3(7.0, 0.85, 3.0), dark, 0.4, false))
	_hang(box(deco, Vector3(0.2, 0.12, 0.03), c + Vector3(7.12, 0.62, 3.0), Art.mat("gunmetal"), 0.4, false))


# ---- north-east: the army checkpoint

func _checkpoint(c: Vector3) -> void:
	var canvas := Art.mat("olive", Color(0.85, 0.85, 0.8), 1, 1.0)
	var bags := Art.mat("sandbag", Color.WHITE, 1, 1.0)
	var wood := Art.mat("darkwood", Color.WHITE, 1, 1.0)
	# sandbag walls in a broken ring
	for k in 10:
		if k == 3 or k == 8:
			continue
		var a := k * TAU / 10.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 14.0
		box(nav, Vector3(4.0, 1.2, 0.9), p + Vector3.UP * 0.6, bags, -a + PI * 0.5)
	# two ridge tents
	for tc in [[c + Vector3(-5, 0, 2), 0.1], [c + Vector3(5, 0, -3), -0.2]]:
		var tb := Basis(Vector3.UP, tc[1])
		var tp: Vector3 = tc[0]
		for sx in [-1.0, 1.0]:
			_hang(obox(deco, Vector3(2.6, 0.05, 6.0), tp + tb * Vector3(sx * 0.95, 1.15, 0), tb * Basis(Vector3.BACK, -sx * 0.75), canvas, false))
		_hang(obox(deco, Vector3(0.08, 0.08, 6.2), tp + tb * Vector3(0, 2.05, 0), tb, wood, false))
		obox(nav, Vector3(0.12, 2.1, 0.12), tp + tb * Vector3(0, 1.05, -3.0), tb, wood)
		obox(nav, Vector3(0.12, 2.1, 0.12), tp + tb * Vector3(0, 1.05, 3.0), tb, wood)
		for k in 2:
			obox(nav, Vector3(0.8, 0.45, 2.0), tp + tb * Vector3(-0.9 + k * 1.8, 0.22, 0.5), tb, Art.mat("cloth", Color(0.35, 0.38, 0.3)))   # cots
	# the watchtower: four legs, a platform, a roof
	var wt := c + Vector3(10, 0, 9)
	for sx in [-1.2, 1.2]:
		for sz in [-1.2, 1.2]:
			cyl(nav, 0.12, 5.0, wt + Vector3(sx, 2.5, sz), wood, true, 5)
	_hang(box(deco, Vector3(3.0, 0.15, 3.0), wt + Vector3.UP * 4.0, wood, 0.0, false))
	_hang(box(deco, Vector3(3.2, 0.1, 3.2), wt + Vector3.UP * 6.2, Art.mat("metal", Color(0.4, 0.4, 0.38)), 0.0, false))
	for sx in [-1.2, 1.2]:
		for sz in [-1.2, 1.2]:
			_hang(cyl(deco, 0.05, 2.1, wt + Vector3(sx, 5.15, sz), wood, false, 4))
	_lantern(wt + Vector3(0, 5.6, 0), Color(0.8, 0.85, 1.0), 2.0, 16.0)
	# a barrier arm across the road gap, crates, a burned truck
	cyl(nav, 0.15, 1.1, c + Vector3(-14.5, 0.55, -3.0), Art.mat("metal", Color(0.55, 0.5, 0.2)), true, 6)
	_hang(box(deco, Vector3(0.12, 0.12, 5.0), c + Vector3(-14.5, 1.05, -0.5), Art.mat("white", Color(0.75, 0.2, 0.15), 2), 0.0, false))
	for k in 3:
		crate_stack(c + Vector3(-3.0 + k * 2.5, 0, -9.0), rng.randf() * TAU)
	var truck := c + Vector3(2.0, 0, 9.0)
	box(nav, Vector3(2.4, 2.4, 6.0), truck + Vector3(0, 1.6, 0), Art.mat("metal", Color(0.15, 0.14, 0.13), 1, 1.0), 0.6)
	box(nav, Vector3(2.4, 1.6, 2.0), truck + Basis(Vector3.UP, 0.6) * Vector3(0, 1.2, 4.0), Art.mat("metal", Color(0.12, 0.11, 0.1), 1, 1.0), 0.6)
	_barrel_fire(c + Vector3(-2.0, 0, 6.0))


# ---- south-east: the warehouse

func _warehouse(c: Vector3) -> void:
	var sheet := Art.mat("metal", Color(0.5, 0.48, 0.45), 1, 0.6)
	# a big shed, open at both ends, a third of its roof fallen in
	_building(c, 0.0, 16.0, 26.0, 7.0, sheet, sheet, {"n": [6.0, 0.0, 5.5], "s": [6.0, 0.0, 5.5], "e": [1.2, -6.0, 2.3]}, "flat", 0.34)
	# the fallen roof sheets lying inside, tilted
	for k in 3:
		obox(nav, Vector3(5.0, 0.2, 3.0), c + Vector3(-4.0 + k * 4.0, 1.2, 9.0 + rng.randf_range(-1, 1)), Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * 0.5, rng.randf_range(0.2, 0.6))), sheet)
	# racking, pallets, a forklift
	for k in 3:
		var rp := c + Vector3(-5.5, 0, -9.0 + k * 5.0)
		for sx in [-1.0, 1.0]:
			box(nav, Vector3(0.12, 4.0, 0.12), rp + Vector3(0, 2.0, sx * 1.8), Art.mat("metal", Color(0.3, 0.4, 0.6)))
		for lv in 3:
			_hang(box(deco, Vector3(1.2, 0.08, 3.8), rp + Vector3(0, 0.6 + lv * 1.4, 0), Art.mat("metal", Color(0.6, 0.45, 0.2)), 0.0, false))
	for k in 4:
		pallet(c + Vector3(3.0, 0, -8.0 + k * 3.0), rng.randf_range(-0.3, 0.3), rng.randi_range(0, 3))
	var fk := c + Vector3(4.0, 0, 4.0)
	box(nav, Vector3(1.2, 1.4, 2.2), fk + Vector3(0, 0.9, 0), Art.mat("metal", Color(0.75, 0.6, 0.15)), 0.4)
	_hang(box(deco, Vector3(1.0, 0.06, 1.2), fk + Basis(Vector3.UP, 0.4) * Vector3(0, 0.15, -1.6), Art.mat("gunmetal"), 0.4, false))
	_lantern(c + Vector3(0, 6.2, -6.0), Color(0.85, 0.9, 0.8), 1.8, 14.0)
	# shipping containers dumped outside, one on top of another
	var cols := [Color(0.55, 0.22, 0.15), Color(0.2, 0.32, 0.45), Color(0.3, 0.4, 0.25), Color(0.5, 0.42, 0.3)]
	for k in 7:
		var cp := c + Vector3(rng.randf_range(12, 24) * (1 if k % 2 == 0 else -1), 0, rng.randf_range(-22, 22))
		var yaw := rng.randf() * PI
		var col: Color = cols[k % cols.size()]
		box(nav, Vector3(2.5, 2.6, 6.0), cp + Vector3.UP * 1.3, Art.mat("metal", col, 1, 0.8), yaw)
		if k == 2:
			_hang(box(deco, Vector3(2.5, 2.6, 6.0), cp + Vector3.UP * 3.9, Art.mat("metal", cols[(k + 1) % 4], 1, 0.8), yaw + 0.3, false))


# ---- south-west: the swamp

func _swamp(c: Vector3) -> void:
	var water := Art.mat("white", Color(0.04, 0.06, 0.05), 1, 1.0)
	var reed := Art.mat("cloth", Color(0.45, 0.42, 0.28), 2, 1.0)
	var wood := Art.mat("darkwood", Color(0.8, 0.75, 0.7), 1, 1.0)
	# black water in a few overlapping pools (shallow: you can wade it)
	for k in 5:
		var wp := c + Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-10, 10))
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(5.0, 9.0)
		cm.bottom_radius = cm.top_radius
		cm.height = 0.02
		cm.radial_segments = Game.segs(14)
		mi.mesh = cm
		mi.material_override = water
		deco.add_child(mi)
		mi.position = wp + Vector3.UP * 0.075
	for k in 60:
		var rp := c + Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-18, 18))
		_hang(box(deco, Vector3(0.04, rng.randf_range(0.8, 1.6), 0.04), rp + Vector3.UP * 0.5, reed, rng.randf(), false)).rotation.z = rng.randf_range(-0.25, 0.25)
	for k in 14:
		_dead_tree(c + Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-20, 20)))
	# the boathouse on the bank: three walls, open to the water
	var bh := c + Vector3(-18.0, 0, -14.0)
	_building(bh, 0.6, 6.0, 8.0, 3.0, wood, Art.mat("metal", Color(0.35, 0.33, 0.3)), {"s": [5.6, 0.0, 3.0], "w": [1.0, -2.0, 2.2]}, "pitch", 0.0, 0.5)
	var boat := bh + Basis(Vector3.UP, 0.6) * Vector3(0, 0, 1.0)
	box(nav, Vector3(1.2, 0.4, 3.4), boat + Vector3.UP * 0.2, wood, 0.6 + 0.2)
	_lantern(bh + Basis(Vector3.UP, 0.6) * Vector3(0, 2.4, -1.5), Color(1.0, 0.75, 0.4), 1.0, 9.0, "molten")


# ---- north-west: the substation

func _substation(c: Vector3) -> void:
	var steel := Art.mat("metal", Color(0.5, 0.5, 0.52), 1, 1.0)
	var conc := Art.mat("concrete", Color(0.6, 0.6, 0.6), 1, 0.4)
	# the pylon: four splayed legs and cross bracing up to the arms
	var py := c + Vector3(6, 0, 0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var foot := py + Vector3(sx * 2.4, 0, sz * 2.4)
			var top := py + Vector3(sx * 0.6, 18.0, sz * 0.6)
			var leg := cyl(nav, 0.12, foot.distance_to(top), (foot + top) * 0.5, steel, true, 4)
			var y := (top - foot).normalized()
			var x := Vector3.FORWARD.cross(y).normalized()
			leg.basis = Basis(x, y, x.cross(y).normalized())
	for k in 6:
		var hgt := 2.0 + k * 3.0
		var half := 2.4 - (2.4 - 0.6) * hgt / 18.0
		for sd in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
			_hang(box(deco, Vector3(half * 2.0, 0.08, 0.08) if sd.x > 0 else Vector3(0.08, 0.08, half * 2.0), py + Vector3.UP * hgt + Vector3(0, 0, half if sd.x > 0 else 0.0), steel, 0.0, false))
			_hang(box(deco, Vector3(half * 2.0, 0.08, 0.08) if sd.x > 0 else Vector3(0.08, 0.08, half * 2.0), py + Vector3.UP * hgt + Vector3(0, 0, -half if sd.x > 0 else 0.0) + (Vector3(half, 0, 0) if sd.x == 0 else Vector3.ZERO), steel, 0.0, false))
	_hang(box(deco, Vector3(9.0, 0.3, 0.3), py + Vector3.UP * 16.0, steel, 0.0, false))
	_hang(box(deco, Vector3(6.0, 0.3, 0.3), py + Vector3.UP * 18.0, steel, 0.0, false))
	var wire_m := Art.mat("gunmetal", Color(0.2, 0.2, 0.2), 2, 1.0)
	for sx in [-4.4, 0.0, 4.4]:
		_wire(py + Vector3(sx, 15.8, 0), py + Vector3(sx * 1.2, 12.0, 60.0), 2.5, wire_m)      # away south toward the compound
	# the transformer hut
	_building(c + Vector3(-6, 0, 2), 0.0, 4.0, 5.0, 3.0, Art.mat("brick", Color(0.7, 0.65, 0.6), 1, 0.5), conc, {"e": [1.1, 0.0, 2.2]}, "flat")
	_lantern(c + Vector3(-6, 2.5, 2), Color(0.6, 0.8, 1.0), 0.9, 6.0)
	# transformers on plinths, a chain-link fence round it all
	for k in 2:
		box(nav, Vector3(2.0, 0.3, 2.0), c + Vector3(0, 0.15, -6.0 + k * 4.0), conc)
		box(nav, Vector3(1.4, 1.8, 1.2), c + Vector3(0, 1.2, -6.0 + k * 4.0), Art.mat("metal", Color(0.4, 0.45, 0.4)))
		for f in 3:
			_hang(cyl(deco, 0.06, 0.6, c + Vector3(-0.4 + f * 0.4, 2.4, -6.0 + k * 4.0), Art.mat("white", Color(0.6, 0.55, 0.45), 2), false, 6))
	var fence_m := Art.mat("gunmetal", Color(0.55, 0.55, 0.55), 1, 1.0)
	for k in 26:
		if k == 6 or k == 7:
			continue                  # the gate hangs open
		var a := k * TAU / 26.0
		var fp := c + Vector3(cos(a) * 13.0, 0, sin(a) * 11.0)
		cyl(nav, 0.05, 2.2, fp + Vector3.UP * 1.1, fence_m, true, 4)
		var a2 := (k + 1) * TAU / 26.0
		var fp2 := c + Vector3(cos(a2) * 13.0, 0, sin(a2) * 11.0)
		var mid := (fp + fp2) * 0.5
		box(nav, Vector3(fp.distance_to(fp2), 2.0, 0.04), mid + Vector3.UP * 1.0, Art.mat("metal", Color(0.4, 0.42, 0.4), 1, 2.0), -atan2(fp2.z - fp.z, fp2.x - fp.x))


# ---- between: fences and wrecks, dead trees, more forest

func _fences() -> void:
	var wood := Art.mat("darkwood", Color(0.75, 0.7, 0.65), 1, 1.0)
	# broken post-and-rail fences along field edges
	var runs := [[Vector3(63, 0, -26), Vector3(112, 0, -26)], [Vector3(63, 0, 36), Vector3(112, 0, 40)],
		[Vector3(-112, 0, 26), Vector3(-63, 0, 30)], [Vector3(-40, 0, 66), Vector3(-40, 0, 112)],
		[Vector3(40, 0, -66), Vector3(40, 0, -112)]]
	for r in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var n := int(a.distance_to(b) / 3.0)
		for k in n:
			if rng.randf() < 0.15:
				continue
			var p := a.lerp(b, float(k) / n)
			var post := cyl(nav, 0.07, 1.3, p + Vector3.UP * 0.65, wood, true, 4)
			post.rotation.z = rng.randf_range(-0.12, 0.12)
			if rng.randf() < 0.8:
				var q := a.lerp(b, float(k + 1) / n)
				var rail := box(deco, Vector3(p.distance_to(q), 0.08, 0.06), (p + q) * 0.5 + Vector3.UP * (0.9 + rng.randf_range(-0.1, 0.1)), wood, -atan2(q.z - p.z, q.x - p.x), false)
				_hang(rail)
	# wrecks and dead trees scattered through the outskirts
	for k in 10:
		var p2 := Vector3(rng.randf_range(-112, 112), 0, rng.randf_range(-112, 112))
		if p2.length() < 62.0 or _in_zone(p2):
			continue
		_car(p2, rng.randf() * TAU, [Color(0.25, 0.22, 0.2), Color(0.3, 0.32, 0.35), Color(0.35, 0.28, 0.2)][k % 3])
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 800:
		tries += 1
		var p3 := Vector3(rng.randf_range(-114, 114), 0, rng.randf_range(-114, 114))
		if p3.length() < 60.0 or _in_zone(p3):
			continue
		_dead_tree(p3)
		placed += 1
