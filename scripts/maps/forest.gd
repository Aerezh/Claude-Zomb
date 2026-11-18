extends "res://scripts/map.gd"
## DARK FOREST: deep snow under black pines, darker and foggier than the
## compound. You start in a small clearing (crates and shop by a dying fire).
## Out in the trees: a hunter's cabin with a fire just put out, an abandoned
## camp with its fire still going, a frozen pond and a broken watchtower.
## Winding trails are the only clear ground; everything else is trunks.

const CABIN := Vector3(-26.0, 0, -22.0)
const CAMP := Vector3(24.0, 0, -16.0)
const POND := Vector3(14.0, 0, 30.0)
const TOWER := Vector3(-30.0, 0, 26.0)
const FOREST_EDGE := 72.0

var trails: Array = []     # polylines kept free of trees
var ravine: Array = []      # a rocky gully: two ridges with a narrow path between
var ridges: Array = []


func build(root: Node3D) -> void:
	rng.seed = 21
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)
	root_node = root
	spawn_points = [
		Vector3(0, 0, -44), Vector3(30, 0, -38), Vector3(46, 0, -6), Vector3(42, 0, 30),
		Vector3(6, 0, 48), Vector3(-30, 0, 42), Vector3(-48, 0, 6), Vector3(-42, 0, -34),
	]
	trails = [
		[Vector3(0, 0, 0), Vector3(8, 0, -12), Vector3(18, 0, -14), Vector3(CAMP.x, 0, CAMP.z)],
		[Vector3(0, 0, 0), Vector3(-10, 0, -10), Vector3(-20, 0, -18), Vector3(CABIN.x, 0, CABIN.z)],
		[Vector3(0, 0, 0), Vector3(6, 0, 14), Vector3(10, 0, 24), Vector3(POND.x, 0, POND.z)],
		[Vector3(0, 0, 0), Vector3(-12, 0, 10), Vector3(-22, 0, 20), Vector3(TOWER.x, 0, TOWER.z)],
	]
	for sp in spawn_points:
		trails.append([Vector3.ZERO, sp * 0.5 + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), sp])
	# loops between the landmarks, so there's always another way round
	trails.append([Vector3(CABIN.x, 0, CABIN.z), Vector3(-36, 0, 0), Vector3(TOWER.x, 0, TOWER.z)])
	trails.append([Vector3(TOWER.x, 0, TOWER.z), Vector3(-8, 0, 36), Vector3(POND.x, 0, POND.z)])
	trails.append([Vector3(POND.x, 0, POND.z), Vector3(34, 0, 12), Vector3(CAMP.x, 0, CAMP.z)])
	trails.append([Vector3(CAMP.x, 0, CAMP.z), Vector3(4, 0, -32), Vector3(CABIN.x, 0, CABIN.z)])
	ravine = [Vector3(30, 0, -22), Vector3(36, 0, -34), Vector3(34, 0, -46), Vector3(40, 0, -58)]
	trails.append(ravine)
	_snow_ground()
	_ravine()
	_stone_walls()
	_shed_ruin(Vector3(-46.0, 0, -6.0))
	_clearing()
	_house(CABIN, 0.6, "hearth")
	_camp(CAMP)
	_pond(POND)
	_watchtower(TOWER)
	_pines()
	_forest_floor()
	_boundary()
	_bake_nav(edge)


func ambience() -> String:
	return "forest"


func tune_env(env: Environment, moon: DirectionalLight3D) -> void:
	env.fog_density = 0.05
	env.fog_light_color = Color(0.03, 0.035, 0.05)
	env.volumetric_fog_density = 0.024
	env.ambient_light_energy = 0.21
	env.ambient_light_color = Color(0.2, 0.24, 0.36)
	moon.light_energy = 0.13
	moon.light_color = Color(0.5, 0.58, 0.9)


func _reserved(p: Vector3) -> bool:
	if p.length() < 12.0:
		return true                     # the clearing
	for rg in ridges:
		for i in (rg as Array).size() - 1:
			var a: Vector3 = rg[i]
			var b: Vector3 = rg[i + 1]
			var d := b - a
			var t := clampf((p - a).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
			if (a + d * t).distance_to(p) < 2.0:
				return true
	for c in [CABIN, CAMP, POND, TOWER]:
		if p.distance_to(c) < 10.0:
			return true
	for tr in trails:
		for i in (tr as Array).size() - 1:
			var a: Vector3 = tr[i]
			var b: Vector3 = tr[i + 1]
			var d := b - a
			var t := clampf((p - a).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
			if (a + d * t).distance_to(p) < 2.2:
				return true
	return false


## A rocky gully north-east of the camp: ridges either side of a narrow path.
func _ravine() -> void:
	var rock := Art.mat("stone", Color(0.7, 0.72, 0.78), 1, 0.7)
	for side in [-1.0, 1.0]:
		var rg: Array = []
		for i in ravine.size():
			var a: Vector3 = ravine[i]
			var b: Vector3 = ravine[mini(i + 1, ravine.size() - 1)] if i < ravine.size() - 1 else ravine[i] + (ravine[i] - ravine[i - 1])
			var dir := (b - a).normalized()
			rg.append(a + dir.cross(Vector3.UP) * side * 3.2)
		ridges.append(rg)
		rock_ridge(rg, rock, 3.0)


## Old field walls of piled stone running through the trees, with gaps.
func _stone_walls() -> void:
	var stone := Art.mat("stone", Color(0.65, 0.66, 0.7), 1, 0.8)
	for w in [[Vector3(-60, 0, 12), Vector3(-30, 0, 8)], [Vector3(-14, 0, -40), Vector3(-2, 0, -60)], [Vector3(40, 0, 40), Vector3(58, 0, 20)], [Vector3(-20, 0, 56), Vector3(10, 0, 62)]]:
		ruin_wall(w[0], w[1], stone, 0.3)
		ridges.append([w[0], w[1]])


## A collapsed woodshed: two walls still standing, the roof slumped across them.
func _shed_ruin(c: Vector3) -> void:
	var wood := Art.mat("darkwood", Color(0.8, 0.75, 0.7), 1, 1.0)
	obox(nav, Vector3(4.0, 2.2, 0.2), c + Vector3(0, 1.1, -1.6), Basis(), wood)
	obox(nav, Vector3(0.2, 2.0, 3.2), c + Vector3(1.9, 1.0, 0), Basis(), wood)
	obox(nav, Vector3(4.2, 0.12, 3.6), c + Vector3(-0.3, 1.0, 0.0), Basis.from_euler(Vector3(0.0, 0.0, 0.5)), wood)
	for k in 6:
		obox(nav, Vector3(0.9, 0.25, 0.25), c + Vector3(-1.2 + (k % 3) * 0.95, 0.125 + (k / 3) * 0.25, -1.1), Basis(Vector3.UP, 0.05), Art.mat("bark"))
	ridges.append([c + Vector3(-2.5, 0, 0), c + Vector3(2.5, 0, 0)])


func _snow_ground() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(220, 1, 220)
	cs.shape = bs
	cs.position.y = -0.5
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(220, 220)
	pm.subdivide_width = 72
	pm.subdivide_depth = 72
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Art.mat("snow", Color.WHITE, 1, 0.3, Color.BLACK, 0.1)
	sb.add_child(mi)
	nav.add_child(sb)


## The clearing you start in: trampled snow, a dying campfire, log seats.
func _clearing() -> void:
	var dirt := Art.mat("dirt", Color(0.7, 0.68, 0.66), 1, 0.4)
	box(deco, Vector3(9.0, 0.02, 9.0), Vector3(1.5, 0.02, 5.0), dirt, 0.3, false)
	_campfire(Vector3(-3.5, 0, 1.0), 0.6)
	var bark := Art.mat("bark")
	for l in [[Vector3(-5.2, 0.2, 2.2), 0.4], [Vector3(-2.0, 0.2, -0.8), -0.9]]:
		var lg := cyl(nav, 0.22, 2.2, l[0], bark, true, 6)
		lg.basis = Basis(Vector3.UP, l[1]) * Basis(Vector3.FORWARD, PI * 0.5)


func _campfire(p: Vector3, size: float) -> void:
	var stone := Art.mat("stone")
	for i in 8:
		var a := float(i) / 8.0 * TAU
		obox(deco, Vector3(0.25, 0.16, 0.2), p + Vector3(cos(a), 0.08, sin(a)) * 0.55, Basis(Vector3.UP, -a), stone, false)
	var bark := Art.mat("darkwood", Color(0.5, 0.4, 0.35))
	for i in 3:
		obox(deco, Vector3(0.7, 0.1, 0.1), p + Vector3(0, 0.12, 0), Basis(Vector3.UP, i * 1.05) * Basis(Vector3.FORWARD, 0.25), bark, false)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 2.4 * size
	l.omni_range = 9.0 * size
	l.shadow_enabled = true
	deco.add_child(l)
	l.position = p + Vector3.UP * 0.6
	flicker_lights.append({"light": l, "base": 2.4 * size, "bulb": null, "mode": "fire"})
	box(deco, Vector3(0.3, 0.25, 0.3), p + Vector3.UP * 0.2, Art.mat("white", Color(0.4, 0.15, 0.03), 2, 1.0, Color(2.2, 0.9, 0.2) * size), 0.3, false)
	smoke.append({"pos": p + Vector3.UP * 0.4, "rate": 22, "spread": 0.2, "rise": 0.8, "wind": 0.3})


## An abandoned camp: two tents, a cold pot, scattered crates, its fire still burning.
func _camp(c: Vector3) -> void:
	var canvas := Art.mat("cloth", Color(0.42, 0.45, 0.35), 1, 1.0)
	for t in [[Vector3(-3.5, 0, -1.0), 0.4], [Vector3(2.5, 0, -3.0), -0.6]]:
		var g := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.4, 1.5, 2.8)
		g.mesh = pm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.material_override = canvas
		var sb := StaticBody3D.new()
		sb.collision_layer = Game.L_WORLD
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.8, 1.2, 2.8)
		cs.shape = bx
		cs.position.y = -0.15
		sb.add_child(cs)
		sb.add_child(g)
		nav.add_child(sb)
		sb.global_transform = Transform3D(Basis(Vector3.UP, t[1]), c + t[0] + Vector3.UP * 0.75)
	_campfire(c + Vector3(0.5, 0, 1.5), 1.0)
	var wood := Art.mat("wood", Color(0.8, 0.7, 0.6))
	for i in 4:
		obox(nav, Vector3(0.7, 0.5, 0.5), c + Vector3(rng.randf_range(-4, 4), 0.25, rng.randf_range(2.5, 4.5)), Basis(Vector3.UP, rng.randf() * 3.0), wood)
	drum(c + Vector3(-5.5, 0, 2.0), Color(0.3, 0.32, 0.25), false)
	drum(c + Vector3(-4.8, 0, 2.6), Color(0.3, 0.32, 0.25), true)
	pallet(c + Vector3(4.5, 0, -0.5), 0.4, 2)
	# a washing line between two trees' worth of poles, with rags on it
	for x in [-6.0, 6.0]:
		obox(nav, Vector3(0.12, 2.2, 0.12), c + Vector3(x, 1.1, -6.0), Basis(), Art.mat("darkwood"))
	obox(deco, Vector3(12.0, 0.02, 0.02), c + Vector3(0, 2.1, -6.0), Basis(), Art.mat("cloth", Color(0.5, 0.5, 0.45)), false)
	for k in 4:
		obox(deco, Vector3(0.6, 0.7, 0.02), c + Vector3(-4.0 + k * 2.4, 1.73, -6.0), Basis(Vector3.RIGHT, 0.08), Art.mat("cloth", [Color(0.4, 0.4, 0.35), Color(0.5, 0.3, 0.25), Color(0.3, 0.35, 0.4)][k % 3]), false)


## A frozen pond: grey-blue ice with reeds frozen into the edges.
func _pond(c: Vector3) -> void:
	var ice := Art.mat("white", Color(0.35, 0.42, 0.5), 1, 1.0)
	var mi := cyl(deco, 7.0, 0.04, c + Vector3.UP * 0.03, ice, false, 14)
	mi.scale = Vector3(1.0, 1.0, 0.7)
	var reed := Art.mat("darkwood", Color(0.5, 0.45, 0.3))
	for i in 40:
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a) * 7.0, 0, sin(a) * 4.9) * rng.randf_range(0.92, 1.08)
		var rh := rng.randf_range(0.5, 1.1)
		obox(deco, Vector3(0.03, rh, 0.03), p + Vector3.UP * (rh * 0.5 - 0.06), Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))), reed, false)


## A broken hunting tower: four legs, a platform you can't reach, a sagging roof.
func _watchtower(c: Vector3) -> void:
	var wood := Art.mat("darkwood", Color(0.85, 0.8, 0.75), 1, 1.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obox(nav, Vector3(0.22, 5.2, 0.22), c + Vector3(sx * 1.2, 2.6, sz * 1.2), Basis.from_euler(Vector3(sz * 0.05, 0, -sx * 0.05)), wood)
	obox(nav, Vector3(3.0, 0.15, 3.0), c + Vector3(0, 4.6, 0), Basis(Vector3.RIGHT, 0.08), wood)
	obox(deco, Vector3(3.3, 0.1, 3.3), c + Vector3(0.2, 6.6, 0), Basis.from_euler(Vector3(0.2, 0.3, 0.25)), wood, false)
	for sz in [-0.42, 0.42]:
		box(deco, Vector3(0.08, 4.6, 0.08), c + Vector3(1.3, 2.3, sz), wood, 0.0, false)                      # ladder rails
	for i in 8:
		box(deco, Vector3(0.84, 0.06, 0.08), c + Vector3(1.3, 0.4 + i * 0.5, 0), wood, PI * 0.5, false)   # ladder rungs
	var l := OmniLight3D.new()                     # a lantern still hanging up there
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 0.8
	l.omni_range = 7.0
	deco.add_child(l)
	l.position = c + Vector3(0, 5.6, 0)
	flicker_lights.append({"light": l, "base": 0.8, "bulb": null, "mode": "lamp"})


## The pines: dense, dark trunks everywhere except the trails and clearings.
func _pines() -> void:
	var placed := 0
	var tries := 0
	while placed < 420 and tries < 6000:
		tries += 1
		var p := Vector3(rng.randf_range(-FOREST_EDGE, FOREST_EDGE), 0, rng.randf_range(-FOREST_EDGE, FOREST_EDGE))
		if _reserved(p):
			continue
		_pine(p)
		placed += 1


## The forest is thick with fog and trunks: chunks of trees past 60 m aren't drawn.
func _batch_range(_centre: Vector3) -> float:
	return 60.0


## A dark pine (trees.gd): a flared trunk and whorls of drooping, swaying
## boughs, snow lying along some of them.
func _pine(p: Vector3) -> void:
	var dust := Art.mat("snow", Color(0.85, 0.85, 0.9), 1, 1.0)
	var v: Array = TreesLib.pine(rng.randi())
	var sc := rng.randf_range(0.72, 1.3)
	_place_tree(p, v[0], sc, [[v[1], TreesLib.foliage_mat("needles", Color(0.9, 1.0, 0.92))], [v[2], TreesLib.foliage_mat("bough_snow", Color(0.85, 0.86, 0.92))]])
	# a little drift at its foot
	var d := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = Game.segs(8)
	sm.rings = Game.rings(4)
	d.mesh = sm
	d.material_override = dust
	deco.add_child(d)
	d.transform = Transform3D(Basis().scaled(Vector3(rng.randf_range(1.0, 2.0), 0.3, rng.randf_range(1.0, 2.0))), p)


## Fallen trunks, boulders and drifts between the trees.
func _forest_floor() -> void:
	var stone := Art.mat("stone", Color(0.75, 0.78, 0.82), 1, 0.7)
	var bark := Art.mat("bark")
	var snow := Art.mat("snow")
	for i in 60:
		var p := Vector3(rng.randf_range(-FOREST_EDGE, FOREST_EDGE), 0, rng.randf_range(-FOREST_EDGE, FOREST_EDGE))
		if _reserved(p):
			continue
		match i % 3:
			0:
				for k in rng.randi_range(2, 4):
					var sz := Vector3(rng.randf_range(0.6, 1.6), rng.randf_range(0.5, 1.2), rng.randf_range(0.6, 1.4))
					obox(nav, sz, p + Vector3(rng.randf_range(-1, 1), sz.y * 0.3, rng.randf_range(-1, 1)), Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), stone)
			1:
				var lg := cyl(nav, rng.randf_range(0.2, 0.32), rng.randf_range(4.0, 8.0), p + Vector3.UP * 0.24, bark, true, 6)
				lg.basis = Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5)
			_:
				var d := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.5
				sm.height = 1.0
				sm.radial_segments = Game.segs(10)
				sm.rings = Game.rings(4)
				d.mesh = sm
				d.material_override = snow
				deco.add_child(d)
				d.transform = Transform3D(Basis(Vector3.UP, rng.randf() * 3.0).scaled(Vector3(rng.randf_range(2.0, 5.0), rng.randf_range(0.3, 0.6), rng.randf_range(1.2, 2.5))), p)


func populate(world: Node3D) -> void:
	for sm in smoke:
		_smoke_emitter(world, sm)
	_loop_sound(world, "embers", CABIN + Basis(Vector3.UP, 0.6) * Vector3(-2.8, 0.4, 0.0), -8.0, 12.0)
	_loop_sound(world, "embers", CAMP + Vector3(0.5, 0.3, 1.5), -4.0, 10.0)
	var snow := preload("res://scripts/maps/snowfall.gd").new()
	world.add_child(snow)
	world.add_child(preload("res://scripts/maps/leaves.gd").new())
