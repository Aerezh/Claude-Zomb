extends "res://scripts/map.gd"
## THE FOUNDRY: a dead steelworks that never went cold. You start in the
## main hall; around it, where the yard used to be, are the works: a maze of
## low service corridors and odd rooms, all skewed and never square, with pipes
## and sagging cables along the ceilings. The dead come in through there.
## A huge hall with gates
## onto the yard: two blast furnaces breathing fire along the north wall, a
## foundry floor with giant crucibles of molten iron (one pouring into moulds),
## and a machine hall of presses, rolling stands, tanks and pipework that vents
## steam. Aisles between the machines make tight corridors; the furnace floor
## and the yard are wide open. The roof keeps the moon out: the light comes
## from the furnaces, the metal and a few sodium lamps.

const HX := 46.0          # hall half-size (x)
const HZ := 36.0          # hall half-size (z)
const ROOF := 13.0
const FURNACES := [Vector3(-14.0, 0, -27.0), Vector3(12.0, 0, -27.0)]
const CRUCIBLES := [Vector3(26.0, 0, 6.0), Vector3(33.0, 0, 13.0), Vector3(26.0, 0, 20.0)]

var vents: Array = []         # [position, direction] of steam vents
var presses: Array = []       # moving press rams
var glow_mats: Array = []     # [material, base energy, kind] for pulsing
var hum_spots: Array = []
var bubble_spots: Array = []
var leaks: Array = []         # [position, direction] of holes in the steam pipes


func build(root: Node3D) -> void:
	rng.seed = 33
	# indoors, under a roof, with 150-odd lights: a shadow far down the hall is a
	# few pixels, but it is redrawn whenever a press or a zombie moves near it
	shadow_fade = 14.0
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)
	root_node = root
	_floor()
	_hall()
	for f in FURNACES:
		_blast_furnace(f)
	_foundry_floor()
	_machine_hall()
	_works()
	_routes()
	_clutter()
	_steam_pipes()
	_scrap()
	_boundary()
	_wall_decals()
	_bake_nav(edge)


func ambience() -> String:
	return "foundry"


func tune_env(env: Environment, moon: DirectionalLight3D) -> void:
	env.fog_density = 0.011
	env.tonemap_exposure = 1.7
	env.fog_light_color = Color(0.06, 0.035, 0.02)
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.85, 0.7, 0.6)
	env.volumetric_fog_emission = Color(0.012, 0.005, 0.002)
	env.ambient_light_color = Color(0.4, 0.28, 0.2)
	env.ambient_light_energy = 0.5
	moon.light_energy = 0.1


func _floor() -> void:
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
	mi.material_override = Art.mat("dirt", Color(0.55, 0.5, 0.48), 1, 0.35, Color.BLACK, 0.1)
	sb.add_child(mi)
	nav.add_child(sb)
	var conc := MeshInstance3D.new()
	var cp := PlaneMesh.new()
	cp.size = Vector2(HX * 2, HZ * 2)
	cp.subdivide_width = 30
	cp.subdivide_depth = 24
	conc.mesh = cp
	conc.material_override = Art.mat("concrete", Color(0.55, 0.52, 0.5), 1, 0.35, Color.BLACK, 0.1)
	conc.position.y = 0.04
	deco.add_child(conc)
	# oil stains and scorch marks on the hall floor
	for i in 30:
		var d := Decal.new()
		d.texture_albedo = Art.tex["scorch"]
		d.size = Vector3(rng.randf_range(1.5, 4.0), 0.5, rng.randf_range(1.5, 4.0))
		d.cull_mask = 1
		deco.add_child(d)
		d.position = Vector3(rng.randf_range(-HX, HX), 0.1, rng.randf_range(-HZ, HZ))
		d.rotation.y = rng.randf() * TAU


## The hall: corrugated walls on steel columns, wide gates onto the yard,
## roof trusses and sheeting overhead (with a few panels gone).
func _hall() -> void:
	var sheet := Art.mat("metal", Color(0.5, 0.48, 0.45), 1, 0.6)
	var steel := Art.mat("metal", Color(0.4, 0.38, 0.36), 1, 1.0)
	var gates := {"n": [-28.0, 30.0], "s": [-20.0, 18.0], "e": [-8.0], "w": [10.0, -22.0]}
	for side in ["n", "s", "e", "w"]:
		var along_x: bool = side == "n" or side == "s"
		var half := HX if along_x else HZ
		var fixed: float = (-HZ if side == "n" else HZ) if along_x else (HX if side == "e" else -HX)
		var x := -half
		while x < half - 0.1:
			var seg := 4.0
			var c := x + seg * 0.5
			var is_gate := false
			for g in gates[side]:
				if absf(c - float(g)) < 3.1:
					is_gate = true
			if not is_gate:
				var pos := Vector3(c, 5.0, fixed) if along_x else Vector3(fixed, 5.0, c)
				obox(nav, Vector3(seg + 0.05, 10.0, 0.4) if along_x else Vector3(0.4, 10.0, seg + 0.05), pos, Basis(Vector3.UP, rng.randf_range(-0.01, 0.01)), sheet)
				var n := (Vector3(0, 0, 1 if side == "n" else -1) if along_x else Vector3(-1 if side == "e" else 1, 0, 0))
				wall_faces.append([Vector3(pos.x, 0, pos.z) + n * 0.21, n, seg, 10.0])
			x += seg
		# columns every 8 m along the wall
		var k := -half
		while k <= half + 0.1:
			box(nav, Vector3(0.6, ROOF, 0.6), (Vector3(k, ROOF * 0.5, fixed) if along_x else Vector3(fixed, ROOF * 0.5, k)), steel)
			k += 8.0
	# lintels over the gates and the upper wall band
	for zz in [-HZ, HZ]:
		box(deco, Vector3(HX * 2, 3.0, 0.4), Vector3(0, 11.5, zz), sheet, 0.0, false)
	for xx in [-HX, HX]:
		box(deco, Vector3(0.4, 3.0, HZ * 2), Vector3(xx, 11.5, 0), sheet, 0.0, false)
	# interior columns on a grid, keeping the start area and the furnaces clear
	for cx in [-32.0, -16.0, 16.0, 32.0]:
		for cz in [-12.0, 12.0]:
			box(nav, Vector3(0.7, ROOF, 0.7), Vector3(cx, ROOF * 0.5, cz), steel)
	# roof trusses and sheets (no collision; they block the moon)
	for tz in range(-36, 37, 6):
		box(deco, Vector3(HX * 2, 0.5, 0.3), Vector3(0, ROOF - 0.2, tz), steel, 0.0, false)
	for i in 14:
		var px := -HX + 3.3 + i * 6.6
		if i == 4 or i == 9:
			continue              # missing panels: shafts of moonlight
		box(deco, Vector3(6.6, 0.1, HZ * 2 + 2), Vector3(px, ROOF + 0.4, 0), sheet, 0.0, false)
	# sodium lamps hanging from the trusses, a couple failing
	for p in [Vector3(-30, 9.5, 0), Vector3(0, 9.5, 18), Vector3(-6, 9.5, -8), Vector3(30, 9.5, -14), Vector3(-30, 9.5, 24), Vector3(8, 9.5, 4)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.25)
		l.light_energy = 2.4
		l.omni_range = 20.0
		l.shadow_enabled = true
		deco.add_child(l)
		l.position = p
		var bulb := box(deco, Vector3(0.6, 0.2, 0.3), p + Vector3.UP * 0.2, Art.mat("white", Color(0.5, 0.3, 0.1), 2, 1.0, Color(1.6, 0.9, 0.3)), 0.0, false)
		cyl(deco, 0.02, 3.0, p + Vector3.UP * 1.7, steel, false)
		flicker_lights.append({"light": l, "base": 2.4, "bulb": bulb, "mode": "lamp" if rng.randf() < 0.35 else "molten"})


## A blast furnace: a tall riveted stack on a heavy base, a ring of glowing
## tuyeres, a tap hole spilling light into a runner trough, the downcomer pipe,
## and its own deep hum.
func _blast_furnace(c: Vector3) -> void:
	var shell := Art.mat("metal", Color(0.42, 0.33, 0.28), 1, 0.7)
	var brick := Art.mat("brick", Color(0.6, 0.5, 0.45), 1, 0.6)
	cyl(nav, 4.2, 3.0, c + Vector3.UP * 1.5, brick, true, 12)
	var stack := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.2
	cm.bottom_radius = 3.6
	cm.height = 16.0
	cm.radial_segments = Game.segs(12)
	cm.rings = 1
	stack.mesh = cm
	stack.material_override = shell
	deco.add_child(stack)
	stack.position = c + Vector3.UP * 11.0
	for y in [5.0, 8.5, 12.0, 15.5]:
		cyl(deco, lerpf(3.65, 2.25, (y - 3.0) / 16.0) + 0.08, 0.25, c + Vector3.UP * y, Art.mat("metal", Color(0.3, 0.26, 0.24)), false, 12)
	var hot := Art.mat("white", Color(0.5, 0.15, 0.03), 2, 1.0, Color(2.6, 0.9, 0.2)).duplicate()
	glow_mats.append([hot, 2.6, "furnace"])
	for i in 10:
		var a := float(i) / 10.0 * TAU
		var p := c + Vector3(cos(a) * 3.75, 3.6, sin(a) * 3.75)
		cyl(deco, 0.12, 1.2, p, Art.mat("metal", Color(0.35, 0.3, 0.28)), false, 6).rotation = Vector3(0, -a, PI * 0.5)
		box(deco, Vector3(0.28, 0.28, 0.06), p + Vector3(cos(a), 0, sin(a)) * 0.05, hot, -a + PI * 0.5, false)
	# the tap hole on the south side, and a glowing runner of iron out across the floor
	var front := c + Vector3(0, 0, 4.2)
	box(deco, Vector3(1.0, 1.0, 0.3), front + Vector3.UP * 1.0, hot, 0.0, false)
	box(deco, Vector3(0.6, 0.12, 5.5), front + Vector3(0, 0.08, 2.8), hot, 0.0, false)
	box(deco, Vector3(0.25, 0.14, 5.7), front + Vector3(-0.45, 0.07, 2.8), brick, 0.0, false)     # trough lips (walk over them)
	box(deco, Vector3(0.25, 0.14, 5.7), front + Vector3(0.45, 0.07, 2.8), brick, 0.0, false)
	# the downcomer and a gas main to the side
	cyl(deco, 0.7, 10.0, c + Vector3(4.5, 14.0, -1.5), shell, false, 8).rotation.z = 0.45
	cyl(nav, 1.2, 9.0, c + Vector3(7.5, 4.5, -2.5), shell, true, 10)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.12)
	l.light_energy = 8.0
	l.omni_range = 28.0
	l.shadow_enabled = true
	deco.add_child(l)
	l.position = front + Vector3(0, 2.0, 2.5)
	flicker_lights.append({"light": l, "base": 8.0, "bulb": null, "mode": "furnace"})
	# the furnace's own glow up its flank
	var up := OmniLight3D.new()
	up.light_color = Color(1.0, 0.4, 0.1)
	up.light_energy = 3.0
	up.omni_range = 12.0
	deco.add_child(up)
	up.position = c + Vector3(0, 4.0, 4.5)
	flicker_lights.append({"light": up, "base": 3.0, "bulb": null, "mode": "furnace"})
	smoke.append({"pos": c + Vector3.UP * 19.2, "rate": 40, "spread": 1.0, "rise": 1.2, "wind": 0.4})
	hum_spots.append(c + Vector3(0, 3.0, 3.0))
	var va := deg_to_rad(125.0)
	_valve(c + Vector3(cos(va) * 4.2, 2.2, sin(va) * 4.2), Vector3(cos(va), 0.6, sin(va)).normalized(), 0.6)


## The foundry floor: giant crucibles of molten iron on their stands, one
## tipped and pouring into a line of moulds, under a gantry crane.
func _foundry_floor() -> void:
	var refractory := Art.mat("stone", Color(0.45, 0.38, 0.34), 1, 0.8)
	var steel := Art.mat("metal", Color(0.36, 0.33, 0.3), 1, 1.0)
	var molten := Art.mat("white", Color(0.8, 0.35, 0.05), 2, 1.0, Color(3.0, 1.2, 0.25)).duplicate()
	glow_mats.append([molten, 3.0, "molten"])
	for i in CRUCIBLES.size():
		var c: Vector3 = CRUCIBLES[i]
		var pour := i == 1
		var root := Node3D.new()
		deco.add_child(root)
		root.position = c + Vector3.UP * 1.6
		if pour:
			root.rotation.z = -0.55      # tipped over the moulds
		# the pot: thick walls (an outer shell and a darker rim), molten metal near the brim
		var pot := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.1
		cm.bottom_radius = 1.6
		cm.height = 2.6
		cm.radial_segments = Game.segs(12)
		cm.rings = 1
		pot.mesh = cm
		pot.material_override = refractory
		root.add_child(pot)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.85
		tm.outer_radius = 2.2
		tm.rings = Game.rings(14)
		tm.ring_segments = 4
		rim.mesh = tm
		rim.material_override = steel
		rim.position.y = 1.3
		root.add_child(rim)
		var top := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 1.85
		tc.bottom_radius = 1.85
		tc.height = 0.05
		tc.radial_segments = Game.segs(12)
		tc.rings = 1
		top.mesh = tc
		top.material_override = molten
		top.position.y = 1.15
		root.add_child(top)
		for sx in [-1.0, 1.0]:
			cyl(root, 0.2, 0.6, Vector3(sx * 2.3, 0.4, 0), steel, false, 6).rotation.z = PI * 0.5   # trunnions
		# the stand
		for sx in [-1.0, 1.0]:
			box(nav, Vector3(0.5, 2.4, 1.2), c + Vector3(sx * 2.6, 1.2, 0), steel)
		cyl(nav, 1.7, 1.0, c + Vector3.UP * 0.5, steel, true, 10)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.15)
		l.light_energy = 5.5
		l.omni_range = 16.0
		deco.add_child(l)
		l.position = c + Vector3.UP * 4.2
		flicker_lights.append({"light": l, "base": 5.5, "bulb": null, "mode": "molten"})
		bubble_spots.append(c + Vector3.UP * 2.8)
		if pour:
			# a stream of iron falling into the moulds, and the line of moulds glowing
			var lip := c + Vector3(1.9, 3.2, 0)
			box(deco, Vector3(0.18, 2.9, 0.18), lip + Vector3(0.35, -1.55, 0), molten, 0.0, false)
			for k in 6:
				var mp := c + Vector3(2.6 + k * 1.3, 0.3, (k % 2) * 0.2)
				box(nav, Vector3(1.0, 0.6, 1.0), mp, steel)
				box(deco, Vector3(0.8, 0.04, 0.8), mp + Vector3.UP * 0.31, molten if k < 3 else Art.mat("white", Color(0.3, 0.1, 0.05), 2, 1.0, Color(0.8, 0.2, 0.05)), 0.0, false)
	# the gantry crane over the floor
	for z in [-2.0, 28.0]:
		box(deco, Vector3(26.0, 0.8, 0.6), Vector3(29.0, 10.5, z), steel, 0.0, false)
	box(deco, Vector3(1.0, 1.0, 30.0), Vector3(30.0, 10.8, 13.0), steel, 0.0, false)
	cyl(deco, 0.04, 5.0, Vector3(30.0, 8.0, 13.0), steel, false)
	box(deco, Vector3(1.2, 0.5, 0.6), Vector3(30.0, 5.4, 13.0), steel, 0.0, false)


## The machine hall: rows of presses, rolling stands, tanks and pipe runs that
## make tight aisles, with steam vents that blow off every few seconds.
func _machine_hall() -> void:
	var paint := [Color(0.35, 0.4, 0.3), Color(0.45, 0.35, 0.2), Color(0.3, 0.33, 0.38)]
	var steel := Art.mat("metal", Color(0.38, 0.36, 0.34), 1, 1.0)
	for row in 4:
		var z := -16.0 + row * 9.0
		var x := -42.0
		while x < -19.0:          # stop short of the furnaces: a clear lane runs past them
			var len := rng.randf_range(3.0, 6.5)
			var kind := rng.randi() % 3
			var col: Color = paint[rng.randi() % paint.size()]
			var m := Art.mat("metal", col, 1, 0.8)
			var c := Vector3(x + len * 0.5, 0, z + rng.randf_range(-0.6, 0.6))
			var yaw := rng.randf_range(-0.06, 0.06)
			match kind:
				0:
					# a press: a heavy frame and a ram that comes down on the beat
					obox(nav, Vector3(len, 1.4, 3.0), c + Vector3.UP * 0.7, Basis(Vector3.UP, yaw), m)
					for sx in [-1.0, 1.0]:
						obox(nav, Vector3(0.6, 5.0, 0.8), c + Basis(Vector3.UP, yaw) * Vector3(sx * (len * 0.5 - 0.3), 2.5, 0), Basis(Vector3.UP, yaw), m)
					obox(deco, Vector3(len, 1.0, 1.4), c + Vector3.UP * 5.2, Basis(Vector3.UP, yaw), m, false)
					var ram := box(deco, Vector3(len - 1.4, 0.9, 1.6), c + Vector3.UP * 3.6, steel, yaw, false)
					presses.append({"node": ram, "top": 3.6, "bottom": 1.9, "phase": rng.randi() % 2})
				1:
					# a rolling stand: housings and big rolls
					obox(nav, Vector3(len, 2.6, 2.4), c + Vector3.UP * 1.3, Basis(Vector3.UP, yaw), m)
					for k in 2:
						var r := cyl(deco, 0.5, 2.8, c + Vector3(0, 2.0 + k * 1.05, 0), steel, false, 10)
						r.rotation = Vector3(PI * 0.5, yaw, 0)
				_:
					# a tank on saddles, with a valve that vents
					var tank := cyl(nav, 1.1, len, c + Vector3.UP * 1.5, m, true, 10)
					tank.basis = Basis(Vector3.UP, yaw + PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5)
					for sx in [-1.0, 1.0]:
						obox(nav, Vector3(0.4, 0.9, 1.9), c + Basis(Vector3.UP, yaw) * Vector3(sx * (len * 0.5 - 0.6), 0.45, 0), Basis(Vector3.UP, yaw), steel)   # saddles
					_valve(c + Vector3(0, 2.58, 0), Vector3.UP, 0.5)
			wall_faces.append([c + Vector3(0, 0, 1.6), Vector3.BACK, len, 2.5])
			x += len + rng.randf_range(1.8, 3.2)        # the gaps are the aisles
	# overhead pipe runs with drops to the machines
	var pipe := Art.mat("metal", Color(0.5, 0.42, 0.32), 1, 1.0)
	for z in [-12.0, 6.0]:
		var p := cyl(deco, 0.3, 32.0, Vector3(-27.0, 7.5, z), pipe, false, 8)
		p.rotation.z = PI * 0.5
		for i in 5:
			cyl(deco, 0.15, 4.5, Vector3(-40.0 + i * 6.5, 5.2, z), pipe, false, 6)
	_valve(Vector3(-20.0, 7.5, -12.0 + 0.3), Vector3(0, -0.4, 1).normalized(), 0.5)
	_valve(Vector3(-34.0, 7.5 - 0.3, 6.0), Vector3(0.2, -1, 0.3).normalized(), 0.45)


## Extra routes through the hall: a control room with a door, conveyor lines
## that split the floor into lanes, and brick partition walls with gaps.
func _routes() -> void:
	# control room in the south-east corner: walls and a door, windows onto the floor
	var cr := Vector3(36.0, 0, 30.0)
	for i in 3:
		map_build("house_window" if i == 1 else "house_wall", Transform3D(Basis(), cr + Vector3(-2.0 + i * 2.0, 0, -3.0)))
	for i in 2:
		map_build("door" if i == 0 else "house_wall", Transform3D(Basis(Vector3.UP, PI * 0.5), cr + Vector3(-3.0, 0, -2.0 + i * 2.0 + 0.0)))
	box(deco, Vector3(6.4, 0.15, 6.2), cr + Vector3(0, 2.78, 0), Art.mat("metal", Color(0.4, 0.38, 0.36), 1, 0.8), 0.0, false)
	var desk := Art.mat("metal", Color(0.3, 0.35, 0.32), 1, 1.0)
	box(nav, Vector3(2.4, 0.9, 0.7), cr + Vector3(0.5, 0.45, -2.2), desk)
	for k in 4:
		box(deco, Vector3(0.12, 0.08, 0.04), cr + Vector3(-0.3 + k * 0.4, 0.94, -2.4), Art.mat("white", Color(0.2, 0.05, 0.02), 2, 1.0, Color([1.2, 0.2, 0.1, 0.1][k], [0.2, 1.0, 0.8, 0.2][k], 0.1)), 0.0, false)
	var l := OmniLight3D.new()
	l.light_color = Color(0.8, 0.9, 1.0)
	l.light_energy = 0.8
	l.omni_range = 6.0
	deco.add_child(l)
	l.position = cr + Vector3(0, 2.5, 0)
	flicker_lights.append({"light": l, "base": 0.8, "bulb": null, "mode": "lamp"})
	# conveyor lines (waist high, on legs, with gaps to pass through)
	var belt := Art.mat("gunmetal", Color(0.6, 0.6, 0.6), 1, 1.0)
	var frame := Art.mat("metal", Color(0.5, 0.42, 0.25), 1, 1.0)
	for line in [[Vector3(-8, 0, 2), Vector3(14, 0, 2)], [Vector3(-8, 0, 24), Vector3(16, 0, 24)], [Vector3(2, 0, 8), Vector3(2, 0, 20)]]:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var dir := (b - a).normalized()
		var yaw := atan2(dir.x, dir.z)
		var n := int(a.distance_to(b) / 3.0)
		for i in n:
			if i % 3 == 2:
				continue                  # a gap
			var c := a + dir * (i * 3.0 + 1.5)
			obox(nav, Vector3(0.9, 0.12, 3.0), c + Vector3.UP * 1.0, Basis(Vector3.UP, yaw), belt)
			for sx in [-1.0, 1.0]:
				obox(deco, Vector3(0.08, 0.2, 3.0), c + Basis(Vector3.UP, yaw) * Vector3(sx * 0.5, 1.05, 0), Basis(Vector3.UP, yaw), frame, false)
				for ez in [-1.3, 1.3]:
					obox(nav, Vector3(0.1, 0.95, 0.1), c + Basis(Vector3.UP, yaw) * Vector3(sx * 0.4, 0.475, ez), Basis(Vector3.UP, yaw), frame)
			if rng.randf() < 0.5:
				obox(deco, Vector3(0.5, 0.25, 0.5), c + Vector3.UP * 1.19, Basis(Vector3.UP, rng.randf()), Art.mat("metal", Color(0.3, 0.28, 0.27), 1, 1.0), false)   # a casting on the belt
	# brick partitions with doorways
	var brick := Art.mat("brick", Color(0.7, 0.6, 0.55), 1, 0.6)
	ruin_wall(Vector3(-8, 0, -20), Vector3(-8, 0, -4), brick, 0.25)
	ruin_wall(Vector3(16, 0, 30), Vector3(40, 0, 30), brick, 0.3)
	ruin_wall(Vector3(-44, 0, 20), Vector3(-20, 0, 20), brick, 0.3)


## Clutter: drums, pallets of ingots, crate stacks, coils, chains.
func _clutter() -> void:
	var spots := [Vector3(-4, 0, -14), Vector3(6, 0, -16), Vector3(20, 0, -10), Vector3(40, 0, -6), Vector3(-36, 0, 28),
		Vector3(-24, 0, 30), Vector3(10, 0, 30), Vector3(42, 0, 20), Vector3(-40, 0, -28), Vector3(30, 0, -30), Vector3(-2, 0, 14)]
	for p in spots:
		match rng.randi() % 4:
			0:
				for k in rng.randi_range(2, 5):
					drum(p + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)), [Color(0.45, 0.2, 0.12), Color(0.25, 0.3, 0.35), Color(0.5, 0.42, 0.15)][k % 3], k == 0 and rng.randf() < 0.5)
			1:
				pallet(p, rng.randf() * TAU, rng.randi_range(2, 4))
			2:
				crate_stack(p, rng.randf() * TAU)
			_:
				# steel coils lying on their sides
				for k in 3:
					var co := cyl(nav, 0.7, 0.9, p + Vector3(k * 1.0, 0.7, 0), Art.mat("metal", Color(0.5, 0.5, 0.52), 1, 1.0), true, 10)
					co.rotation.x = PI * 0.5
	# chains hanging from the crane girders (they hang: skip the alignment check)
	for x in [20.0, 26.0, 36.0]:
		var ch := prop(Props.chain(6.0), Art.mat("gunmetal"), Transform3D(Basis(), Vector3(x, 10.5, 13.0)))
		ch.set_meta("hangs", true)


## Steam mains a few metres up: long runs that come in through the outer walls
## (with collars where they pass through), hang from the trusses on rods, bend
## up through the roof, and here and there have rusted through and leak.
func _steam_pipes() -> void:
	var pipe := Art.mat("metal", Color(0.62, 0.52, 0.42), 1, 1.0)
	var lag := Art.mat("cloth", Color(0.78, 0.74, 0.64), 1, 1.0)       # lagging on some runs
	var collar := Art.mat("metal", Color(0.3, 0.28, 0.27), 1, 1.0)
	var steel := Art.mat("metal", Color(0.38, 0.36, 0.34), 1, 1.0)
	var runs := [
		# [start, end, radius, lagged]  (x runs cross the east/west walls, z runs the north/south walls)
		[Vector3(-HX - 1.5, 6.2, -20.0), Vector3(HX + 1.5, 6.2, -20.0), 0.32, false],
		[Vector3(-HX - 1.5, 7.4, 9.0), Vector3(HX + 1.5, 7.4, 9.0), 0.26, true],
		[Vector3(-HX - 1.5, 5.4, 27.0), Vector3(10.0, 5.4, 27.0), 0.22, false],
		[Vector3(-20.0, 8.2, -HZ - 1.5), Vector3(-20.0, 8.2, HZ + 1.5), 0.3, false],
		[Vector3(20.0, 6.8, -HZ - 1.5), Vector3(20.0, 6.8, HZ + 1.5), 0.24, true],
		[Vector3(-38.0, 5.8, -HZ - 1.5), Vector3(-38.0, 5.8, 4.0), 0.2, false],
	]
	for run in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var r: float = run[2]
		var along_x := absf(b.x - a.x) > absf(b.z - a.z)
		var dir := (b - a).normalized()
		var length := a.distance_to(b)
		# the pipe in sections, with a flange at every joint
		var sec := 6.0
		var n := int(ceil(length / sec))
		for i in n:
			var s0 := a + dir * (i * sec)
			var s1 := a + dir * minf((i + 1) * sec, length)
			var mid := (s0 + s1) * 0.5
			var mat: Material = lag if run[3] and i % 3 != 1 else pipe
			var seg := cyl(deco, r, s0.distance_to(s1), mid, mat, false, 8)
			seg.rotation = Vector3(PI * 0.5, 0, 0) if not along_x else Vector3(0, 0, PI * 0.5)
			seg.set_meta("hangs", true)
			var fl := cyl(deco, r * 1.35, 0.1, s0, collar, false, 8)
			fl.rotation = seg.rotation
			fl.set_meta("hangs", true)
			# a hanger rod up to the truss above, and a strap round the pipe
			var hp := mid + Vector3.UP * r
			var rod := cyl(deco, 0.025, ROOF - 0.45 - hp.y, (hp + Vector3(hp.x, ROOF - 0.45, hp.z)) * 0.5 * Vector3(1, 0, 1) + Vector3.UP * (hp.y + ROOF - 0.45) * 0.5, steel, false, 4)
			rod.set_meta("hangs", true)
			# some sections have rusted through
			if rng.randf() < 0.3:
				var side := (Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)) * (1.0 if rng.randf() < 0.5 else -1.0)
				var hole_at := s0.lerp(s1, rng.randf_range(0.25, 0.75))
				var out := (side + Vector3.UP * rng.randf_range(-0.6, 0.4)).normalized()
				var hole := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = r * 0.18
				tm.outer_radius = r * 0.38
				tm.rings = Game.rings(8)
				tm.ring_segments = 4
				hole.mesh = tm
				hole.material_override = Art.mat("metal", Color(0.45, 0.22, 0.1), 1, 1.0)     # a rusty, ragged rim
				deco.add_child(hole)
				var y := out
				var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
				var x := ref.cross(y).normalized()
				hole.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), hole_at + out * r * 0.98)
				hole.set_meta("hangs", true)
				var dark := cyl(deco, r * 0.18, 0.02, hole_at + out * r, Art.mat("white", Color(0.02, 0.02, 0.02), 2), false, 6)
				dark.basis = hole.basis
				dark.set_meta("hangs", true)
				leaks.append([hole_at + out * (r + 0.04), out])
		# collars where it passes through an outer wall
		for wpos in [a, b]:
			var on_wall := absf(absf(wpos.x) - HX) < 2.0 if along_x else absf(absf(wpos.z) - HZ) < 2.0
			if on_wall:
				var wp := Vector3(signf(wpos.x) * HX, wpos.y, wpos.z) if along_x else Vector3(wpos.x, wpos.y, signf(wpos.z) * HZ)
				var c1 := cyl(deco, r * 1.6, 0.6, wp, collar, false, 8)
				c1.rotation = Vector3(PI * 0.5, 0, 0) if not along_x else Vector3(0, 0, PI * 0.5)
				c1.set_meta("hangs", true)
		# a riser going up through the roof from the middle of the run
		var rp := a.lerp(b, rng.randf_range(0.3, 0.7))
		var riser := cyl(deco, r * 0.8, ROOF + 2.5 - rp.y, rp + Vector3.UP * (ROOF + 2.5 - rp.y) * 0.5, pipe, false, 8)
		riser.set_meta("hangs", true)
		var rc := cyl(deco, r * 1.3, 0.35, Vector3(rp.x, ROOF + 0.45, rp.z), collar, false, 8)
		rc.set_meta("hangs", true)
		smoke.append({"pos": Vector3(rp.x, ROOF + 2.6, rp.z), "rate": 10, "spread": 0.1, "rise": 0.6, "wind": 0.3})
		# where a run ends inside the hall it turns down to the floor
		if absf(absf(b.x) - HX) > 2.0 and along_x:
			var drop := cyl(deco, r, b.y, Vector3(b.x, b.y * 0.5, b.z), pipe, false, 8)
			drop.set_meta("hangs", true)
			box(nav, Vector3(0.9, 0.5, 0.9), Vector3(b.x, 0.25, b.z), steel)
		elif absf(absf(b.z) - HZ) > 2.0 and not along_x:
			var drop2 := cyl(deco, r, b.y, Vector3(b.x, b.y * 0.5, b.z), pipe, false, 8)
			drop2.set_meta("hangs", true)
			box(nav, Vector3(0.9, 0.5, 0.9), Vector3(b.x, 0.25, b.z), steel)


## Scrap metal on the floor (flat-lying offcuts, bent plate, rebar, gears) and
## metal shavings swept around the machines (flat decals).
func _scrap() -> void:
	var mats := [Art.mat("metal", Color(0.45, 0.42, 0.4), 1, 1.0), Art.mat("metal", Color(0.45, 0.28, 0.18), 1, 1.0), Art.mat("gunmetal", Color(0.8, 0.8, 0.8), 1, 1.0)]
	var floor_y := 0.045           # top of the hall's concrete
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 800:
		tries += 1
		var p := Vector3(rng.randf_range(-HX + 2, HX - 2), floor_y, rng.randf_range(-HZ + 2, HZ - 2))
		# keep out of solid things
		var q := PhysicsShapeQueryParameters3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 0.6
		q.shape = sp
		q.transform = Transform3D(Basis(), p + Vector3.UP * 0.5)
		q.collision_mask = Game.L_WORLD | Game.L_NAVWALL | Game.L_BUILD
		if not root_node.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			continue
		placed += 1
		var m: Material = mats[rng.randi() % mats.size()]
		var yaw := rng.randf() * TAU
		match rng.randi() % 5:
			0:   # a bent plate: two flat pieces with a kink
				var w := rng.randf_range(0.3, 0.8)
				obox(deco, Vector3(w, 0.015, w * 0.7), p + Vector3.UP * 0.008, Basis(Vector3.UP, yaw), m, false)
				obox(deco, Vector3(w * 0.5, 0.015, w * 0.7), p + Basis(Vector3.UP, yaw) * Vector3(w * 0.7, 0.06, 0), Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, 0.25), m, false)
			1:   # rebar
				for k in rng.randi_range(1, 3):
					var rb := cyl(deco, 0.012, rng.randf_range(0.6, 1.6), p + Vector3(rng.randf_range(-0.2, 0.2), 0.013, rng.randf_range(-0.2, 0.2)), mats[1], false, 4)
					rb.basis = Basis(Vector3.UP, yaw + k * 0.4) * Basis(Vector3.RIGHT, PI * 0.5)
			2:   # a gear lying flat
				var gr := rng.randf_range(0.12, 0.3)
				cyl(deco, gr, 0.04, p + Vector3.UP * 0.02, mats[2], false, 12)
				for t in 10:
					var a := float(t) / 10.0 * TAU
					obox(deco, Vector3(0.05, 0.04, 0.04), p + Vector3(cos(a) * gr, 0.02, sin(a) * gr), Basis(Vector3.UP, -a), mats[2], false)
			3:   # an I-beam offcut
				var l := rng.randf_range(0.5, 1.2)
				var b := Basis(Vector3.UP, yaw)
				obox(deco, Vector3(l, 0.015, 0.16), p + Vector3.UP * 0.008, b, m, false)
				obox(deco, Vector3(l, 0.13, 0.015), p + Vector3.UP * 0.08, b, m, false)
				obox(deco, Vector3(l, 0.015, 0.16), p + Vector3.UP * 0.153, b, m, false)
			_:   # a heap of small bits
				for k in rng.randi_range(4, 8):
					var sz := Vector3(rng.randf_range(0.05, 0.2), rng.randf_range(0.01, 0.04), rng.randf_range(0.05, 0.15))
					obox(deco, sz, p + Vector3(rng.randf_range(-0.4, 0.4), sz.y * 0.5, rng.randf_range(-0.4, 0.4)), Basis(Vector3.UP, rng.randf() * TAU), mats[rng.randi() % 3], false)
	# shavings: drifts of swarf round the machine rows, the presses and the conveyors
	var near := [Vector3(-30, 0, -16), Vector3(-30, 0, -7), Vector3(-30, 0, 2), Vector3(-30, 0, 11), Vector3(2, 0, 2), Vector3(2, 0, 24), Vector3(2, 0, 14), Vector3(28, 0, 8)]
	for i in 70:
		var c: Vector3 = near[i % near.size()]
		var d := Decal.new()
		d.texture_albedo = Art.tex["shavings"]
		var sz := rng.randf_range(0.8, 2.2)
		d.size = Vector3(sz, 0.3, sz)
		d.cull_mask = 1
		deco.add_child(d)
		d.position = c + Vector3(rng.randf_range(-12, 12), 0.05, rng.randf_range(-2.5, 2.5))
		d.rotation.y = rng.randf() * TAU


## A steam valve: a pipe stub coming off a surface, a wheel on it, and the
## vent mouth at its tip. The steam comes out of exactly there.
func _valve(base: Vector3, dir: Vector3, length: float = 0.45) -> void:
	var steel := Art.mat("metal", Color(0.5, 0.45, 0.38), 1, 1.0)
	var red := Art.mat("metal", Color(0.6, 0.15, 0.1), 1, 1.0)
	var d := dir.normalized()
	var tip := base + d * length
	var p := cyl(deco, 0.08, length, (base + tip) * 0.5, steel, false, 6)
	var y := d
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	p.basis = Basis(x, y, x.cross(y).normalized())
	var w := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.15
	tm.rings = Game.rings(8)
	tm.ring_segments = 4
	w.mesh = tm
	w.material_override = red
	deco.add_child(w)
	w.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), base + d * length * 0.55)
	cyl(deco, 0.11, 0.08, tip, steel, false, 6).basis = p.basis     # the mouth
	vents.append([tip + d * 0.05, d])


func populate(world: Node3D) -> void:
	for sm in smoke:
		_smoke_emitter(world, sm)
	for p in hum_spots:
		_loop_sound(world, "blast_hum", p, -2.0, 16.0)
	for p in bubble_spots:
		_loop_sound(world, "crucible", p, -4.0, 9.0)
	var fx := preload("res://scripts/maps/foundry_fx.gd").new()
	fx.vents = vents
	fx.presses = presses
	fx.glow_mats = glow_mats
	fx.leaks = leaks
	for lk in leaks:
		_loop_sound(world, "embers", lk[0], -14.0, 5.0)   # a thin, steady hiss
	world.add_child(fx)


# ------------------------------------------------------------------ the works
# A ring of maze around the hall, five cells deep on every side. The grid's
# points are pushed off true, so no corridor is straight or square: widths and
# angles keep changing and every junction looks a bit like the last one.
# Low ceilings with pipe runs, bundles of sagging cable and caged bulbs, a few
# doors that don't open, and some rooms that make no sense.

const W_CX := HX * 2.0 / 16.0      # cell width (x): the hall is exactly 16 cells wide
const W_CZ := HZ * 2.0 / 12.0      # cell depth (z): and 12 cells deep
const W_RING := 5                  # cells of maze on each side
const W_NX := 16 + W_RING * 2
const W_NZ := 12 + W_RING * 2
const W_H := 4.2                   # ceiling height in the works

var _wn := {}                      # grid node -> jittered position


## Maze chunks: walls hide everything past a corridor or two, so stop drawing
## them at 38 m (the hall itself has no limit).
func _batch_range(centre: Vector3) -> float:
	if absf(centre.x) > HX + 4.0 or absf(centre.z) > HZ + 4.0:
		return 38.0
	return 0.0


func _w_hall(c: Vector2i) -> bool:
	return c.x >= W_RING and c.x < W_RING + 16 and c.y >= W_RING and c.y < W_RING + 12


func _w_cell_ok(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W_NX and c.y < W_NZ and not _w_hall(c)


func _w_node(i: int, j: int) -> Vector3:
	return _wn[Vector2i(i, j)]


func _w_centre(c: Vector2i) -> Vector3:
	return (_w_node(c.x, c.y) + _w_node(c.x + 1, c.y) + _w_node(c.x, c.y + 1) + _w_node(c.x + 1, c.y + 1)) * 0.25


func _works() -> void:
	var x0 := -HX - W_RING * W_CX
	var z0 := -HZ - W_RING * W_CZ
	# grid nodes, pushed off true except along the hall walls and the outer edge
	for i in W_NX + 1:
		for j in W_NZ + 1:
			var p := Vector3(x0 + i * W_CX, 0, z0 + j * W_CZ)
			var outer := i == 0 or j == 0 or i == W_NX or j == W_NZ
			var on_hall := i >= W_RING and i <= W_RING + 16 and j >= W_RING and j <= W_RING + 12
			if not outer and not on_hall:
				p += Vector3(rng.randf_range(-1.35, 1.35), 0, rng.randf_range(-1.35, 1.35))
			_wn[Vector2i(i, j)] = p
	# carve: a depth-first maze through the ring...
	var cells: Array = []
	for i in W_NX:
		for j in W_NZ:
			if _w_cell_ok(Vector2i(i, j)):
				cells.append(Vector2i(i, j))
	var open := {}
	var seen := {}
	var start: Vector2i = cells[rng.randi() % cells.size()]
	var stack: Array = [start]
	seen[start] = true
	while not stack.is_empty():
		var cur: Vector2i = stack.back()
		var nbs: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = cur + d
			if _w_cell_ok(nb) and not seen.has(nb):
				nbs.append(nb)
		if nbs.is_empty():
			stack.pop_back()
			continue
		var nx: Vector2i = nbs[rng.randi() % nbs.size()]
		open[_edge_key(cur, nx)] = true
		seen[nx] = true
		stack.append(nx)
	# ...with some walls knocked through so it loops (more than one way round, and back on yourself)
	for c in cells:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if _w_cell_ok(c + d) and rng.randf() < 0.1:
				open[_edge_key(c, c + d)] = true
	# rooms: 2x2 blocks with their inner walls gone
	var rooms: Array = []
	var room_kinds := ["chains", "chair", "tiles", "valves", "door", "grate"]
	var tries := 0
	while rooms.size() < room_kinds.size() and tries < 400:
		tries += 1
		var c: Vector2i = cells[rng.randi() % cells.size()]
		var blk := [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]
		var ok := true
		for b in blk:
			if not _w_cell_ok(b):
				ok = false
		for r in rooms:
			if (r[0] as Vector2i).distance_to(c) < 5.0:
				ok = false
		if not ok:
			continue
		open[_edge_key(blk[0], blk[1])] = true
		open[_edge_key(blk[0], blk[2])] = true
		open[_edge_key(blk[1], blk[3])] = true
		open[_edge_key(blk[2], blk[3])] = true
		rooms.append([c, room_kinds[rooms.size()]])
	# where the dead come in: deep in the outer cells, two on each side
	var spawn_cells := [Vector2i(3, 0), Vector2i(W_NX - 4, 0), Vector2i(W_NX - 1, 4), Vector2i(W_NX - 1, W_NZ - 5),
		Vector2i(W_NX - 4, W_NZ - 1), Vector2i(3, W_NZ - 1), Vector2i(0, W_NZ - 5), Vector2i(0, 4)]
	spawn_points.clear()
	for sc in spawn_cells:
		spawn_points.append(_w_centre(sc))
	# floor and ceiling over the whole ring (the hall keeps its own)
	var floor_m := Art.mat("concrete", Color(0.5, 0.48, 0.46), 1, 0.4, Color.BLACK, 0.1)
	var ceil_m := Art.mat("concrete", Color(0.42, 0.4, 0.38), 1, 0.5)
	var xw := W_RING * W_CX
	var zw := W_RING * W_CZ
	var strips := [[Vector3(0, 0, -HZ - zw * 0.5), Vector3(HX * 2 + xw * 2, 0, zw)], [Vector3(0, 0, HZ + zw * 0.5), Vector3(HX * 2 + xw * 2, 0, zw)],
		[Vector3(-HX - xw * 0.5, 0, 0), Vector3(xw, 0, HZ * 2)], [Vector3(HX + xw * 0.5, 0, 0), Vector3(xw, 0, HZ * 2)]]
	for st in strips:
		var c: Vector3 = st[0]
		var sz: Vector3 = st[1]
		box(deco, Vector3(sz.x, 0.06, sz.z), c + Vector3.UP * 0.03, floor_m, 0.0, false)
		var cl := box(deco, Vector3(sz.x, 0.3, sz.z), c + Vector3.UP * (W_H + 0.15), ceil_m, 0.0, false)
		cl.set_meta("hangs", true)
	# walls
	var mats := [Art.mat("concrete", Color(0.55, 0.53, 0.5), 1, 0.45), Art.mat("concrete", Color(0.45, 0.47, 0.44), 1, 0.45),
		Art.mat("brick", Color(0.6, 0.5, 0.45), 1, 0.5), Art.mat("metal", Color(0.42, 0.4, 0.36), 1, 0.7),
		Art.mat("metal", Color(0.38, 0.42, 0.36), 1, 0.7)]
	for c in cells:
		var cc: Vector2i = c
		var sides := [[Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 1)],
			[Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1)], [Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)]]
		for sd in sides:
			var nb: Vector2i = cc + sd[0]
			var inside := nb.x >= 0 and nb.y >= 0 and nb.x < W_NX and nb.y < W_NZ
			if inside and _w_hall(nb):
				continue                      # the hall's own wall is there
			if inside and (sd[0] == Vector2i(-1, 0) or sd[0] == Vector2i(0, -1)):
				continue                      # built from the other side
			if inside and open.has(_edge_key(cc, nb)):
				continue
			var a := _w_node(cc.x + (sd[1] as Vector2i).x, cc.y + (sd[1] as Vector2i).y)
			var b := _w_node(cc.x + (sd[2] as Vector2i).x, cc.y + (sd[2] as Vector2i).y)
			_w_wall(a, b, mats[rng.randi() % mats.size()], _w_centre(cc))
	# what hangs from the ceiling along every passage
	var gear := Node3D.new()
	gear.set_meta("hangs", true)
	deco.add_child(gear)
	var pipe_ms := [Art.mat("metal", Color(0.55, 0.45, 0.33), 1, 1.0), Art.mat("metal", Color(0.42, 0.44, 0.46), 1, 1.0),
		Art.mat("metal", Color(0.5, 0.2, 0.12), 1, 1.0)]
	var cable_m := Art.mat("gunmetal", Color(0.25, 0.25, 0.25), 1, 1.0)
	var done := {}
	for c in cells:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var nb: Vector2i = c + d
			if _w_cell_ok(nb) and open.has(_edge_key(c, nb)):
				_w_ceiling_run(gear, _w_centre(c), _w_centre(nb), pipe_ms, cable_m)
		# a junction box where the runs meet
		if rng.randf() < 0.5:
			box(gear, Vector3(0.5, 0.25, 0.5), _w_centre(c) + Vector3.UP * (W_H - 0.15), pipe_ms[1], rng.randf() * TAU, false)
	# caged bulbs, a few working, most not
	var lit := 0
	var order := cells.duplicate()
	for k in range(order.size() - 1, 0, -1):           # shuffled with the map's own seed: the same on every peer
		var r := rng.randi_range(0, k)
		var tmp = order[k]
		order[k] = order[r]
		order[r] = tmp
	for c in order:
		if lit >= 130:
			break
		lit += 1
		var p := _w_centre(c) + Vector3(rng.randf_range(-0.8, 0.8), W_H - 0.45, rng.randf_range(-0.8, 0.8))
		var col: Color = [Color(1.0, 0.6, 0.25), Color(0.65, 0.95, 0.6), Color(0.85, 0.85, 0.75), Color(1.0, 0.25, 0.15)][rng.randi() % 4]
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = rng.randf_range(1.4, 2.6)
		l.omni_range = rng.randf_range(8.0, 11.0)
		gear.add_child(l)
		l.position = p
		var bulb := box(gear, Vector3(0.18, 0.22, 0.18), p, Art.mat("white", col * 0.4, 2, 1.0, col * 1.4), 0.0, false)
		(bulb as MeshInstance3D).visibility_range_end = 38.0
		for k in 4:
			box(gear, Vector3(0.02, 0.3, 0.02), p + Vector3([-0.13, 0.13][k % 2], 0, [-0.13, 0.13][k / 2]), Art.mat("gunmetal"), 0.0, false)   # the cage
		cyl(gear, 0.012, 0.3, p + Vector3.UP * 0.3, cable_m, false, 4)
		flicker_lights.append({"light": l, "base": l.light_energy, "bulb": bulb, "mode": "lamp"})
	for r in rooms:
		_w_room(r[0], r[1], gear)
	if OS.has_environment("GP_WORKS"):
		var ls := gear.find_children("*", "OmniLight3D", true, false)
		print("WORKS cells=%d lights=%d first=%s rooms=%s" % [cells.size(), ls.size(), str((ls[0] as Node3D).position) if ls.size() > 0 else "-", str(rooms)])


## One wall between grid nodes a and b, floor to ceiling. `toward` is a point on
## one side (for the odd door that leads nowhere).
func _w_wall(a: Vector3, b: Vector3, m: Material, toward: Vector3) -> void:
	var d := b - a
	var len := d.length()
	var yaw := atan2(d.x, d.z)
	var bs := Basis(Vector3.UP, yaw)
	var mid := (a + b) * 0.5
	obox(nav, Vector3(0.4, W_H, len + 0.38), mid + Vector3.UP * W_H * 0.5, bs, m)
	var n := bs * Vector3(1, 0, 0)
	if n.dot(toward - mid) < 0.0:
		n = -n
	if rng.randf() < 0.12:
		wall_faces.append([mid + n * 0.21, n, len, W_H])
	if rng.randf() < 0.07 and len > 3.0:
		# a door that doesn't open: steel slab in a frame, painted number half gone
		var frame := Art.mat("metal", Color(0.3, 0.3, 0.3), 1, 1.0)
		var door := Art.mat("metal", [Color(0.35, 0.18, 0.12), Color(0.2, 0.28, 0.32), Color(0.3, 0.32, 0.22)][rng.randi() % 3], 1, 1.0)
		var at := mid + n * 0.24
		obox(deco, Vector3(0.08, 2.15, 1.0), at + Vector3.UP * 1.075, bs, door, false)
		for sx in [-0.56, 0.56]:
			obox(deco, Vector3(0.12, 2.3, 0.12), at + Vector3.UP * 1.15 + bs * Vector3(0, 0, sx), bs, frame, false)
		obox(deco, Vector3(0.12, 0.12, 1.24), at + Vector3.UP * 2.3, bs, frame, false)
		obox(deco, Vector3(0.1, 0.05, 0.14), at + n * 0.05 + Vector3.UP * 1.0 + bs * Vector3(0, 0, 0.36), bs, frame, false)   # handle
	if rng.randf() < 0.25:
		# a conduit or a pipe running down the wall into the floor
		var cp := mid + n * 0.28 + bs * Vector3(0, 0, rng.randf_range(-len * 0.35, len * 0.35))
		cyl(deco, rng.randf_range(0.04, 0.09), W_H, cp + Vector3.UP * W_H * 0.5, Art.mat("metal", Color(0.45, 0.4, 0.35), 1, 1.0), false, 6)


## Along a passage, just under the ceiling: two or three pipes on brackets and
## a bundle of cable that sags between its hangers.
func _w_ceiling_run(gear: Node3D, a: Vector3, b: Vector3, pipe_ms: Array, cable_m: Material) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.5:
		return
	var dir := d / len
	var side := Vector3(dir.z, 0, -dir.x)
	var yaw := atan2(dir.x, dir.z)
	var lay := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var np := 2 + rng.randi() % 2
	for k in np:
		var off := side * (0.55 + k * 0.38) + Vector3.UP * (W_H - 0.28 - (k % 2) * 0.22)
		var r: float = [0.13, 0.09, 0.06][k]
		var p := cyl(gear, r, len + 0.3, (a + b) * 0.5 + off, pipe_ms[k % pipe_ms.size()], false, 7)
		p.basis = lay
		# a bracket up to the ceiling at the midpoint
		box(gear, Vector3(0.05, W_H - off.y, 0.05), (a + b) * 0.5 + Vector3(off.x, (W_H + off.y) * 0.5, off.z), pipe_ms[1], 0.0, false)
	# sagging cable bundle on the other side: three straight spans dipping in the middle
	var c0 := a - side * 0.7 + Vector3.UP * (W_H - 0.12)
	var c3 := b - side * 0.7 + Vector3.UP * (W_H - 0.12)
	var sag := rng.randf_range(0.25, 0.6)
	var pts := [c0, c0.lerp(c3, 0.33) + Vector3.DOWN * sag, c0.lerp(c3, 0.67) + Vector3.DOWN * sag, c3]
	for k in 3:
		var p0: Vector3 = pts[k]
		var p1: Vector3 = pts[k + 1]
		for strand in 2:
			var so := side * (strand * 0.07)
			var seg := cyl(gear, 0.028, p0.distance_to(p1) + 0.04, (p0 + p1) * 0.5 + so, cable_m, false, 4)
			var y := (p1 - p0).normalized()
			var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
			var x := ref.cross(y).normalized()
			seg.basis = Basis(x, y, x.cross(y).normalized())
	if rng.randf() < 0.15:
		# a loose end hanging down into the corridor
		var hl := rng.randf_range(0.8, 1.6)
		cyl(gear, 0.025, hl, (pts[1] as Vector3) + Vector3.DOWN * hl * 0.5, cable_m, false, 4)


## The rooms that make no sense.
func _w_room(c: Vector2i, kind: String, gear: Node3D) -> void:
	var ctr := _w_node(c.x + 1, c.y + 1)
	var steel := Art.mat("metal", Color(0.4, 0.38, 0.36), 1, 1.0)
	match kind:
		"chains":
			# dozens of chains hanging to different heights, hooks on the ends
			for k in 22:
				var p := ctr + Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-3.5, 3.5))
				var len := rng.randf_range(1.4, 3.0)
				var chn := MeshInstance3D.new()
				chn.mesh = Props.chain(snappedf(len, 0.2))
				Props.dress(chn, Art.mat("gunmetal"))
				gear.add_child(chn)
				chn.position = p + Vector3.UP * W_H
				chn.rotation.y = rng.randf() * TAU
		"chair":
			# one chair in the middle of an empty room, facing the corner, under a red bulb
			var yaw := rng.randf() * TAU
			var wood := Art.mat("wood", Color(0.6, 0.5, 0.4), 1, 1.0)
			box(nav, Vector3(0.5, 0.06, 0.5), ctr + Vector3.UP * 0.47, wood, yaw)
			box(deco, Vector3(0.5, 0.6, 0.06), ctr + Basis(Vector3.UP, yaw) * Vector3(0, 0.8, 0.22), wood, yaw, false)
			for lx in [-0.21, 0.21]:
				for lz in [-0.21, 0.21]:
					box(deco, Vector3(0.05, 0.45, 0.05), ctr + Basis(Vector3.UP, yaw) * Vector3(lx, 0.225, lz), wood, yaw, false)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.15, 0.1)
			l.light_energy = 1.6
			l.omni_range = 5.0
			gear.add_child(l)
			l.position = ctr + Vector3.UP * 2.6
			cyl(gear, 0.012, W_H - 2.7, ctr + Vector3.UP * (W_H + 2.7) * 0.5, Art.mat("gunmetal"), false, 4)
			box(gear, Vector3(0.12, 0.16, 0.12), ctr + Vector3.UP * 2.66, Art.mat("white", Color(0.5, 0.1, 0.1), 2, 1.0, Color(1.6, 0.2, 0.15)), 0.0, false)
		"tiles":
			# a white-tiled washroom floor with a drain, and what didn't wash away
			box(deco, Vector3(7.0, 0.03, 7.0), ctr + Vector3.UP * 0.075, Art.mat("concrete", Color(0.85, 0.85, 0.82), 1, 2.5), rng.randf_range(-0.2, 0.2), false)
			cyl(deco, 0.25, 0.02, ctr + Vector3.UP * 0.095, Art.mat("gunmetal"), false, 8)
			for k in 4:
				var dcl := Decal.new()
				dcl.texture_albedo = Art.tex["blood"]
				dcl.size = Vector3(rng.randf_range(1.0, 2.4), 0.5, rng.randf_range(1.0, 2.4))
				dcl.cull_mask = 1
				deco.add_child(dcl)
				dcl.position = ctr + Vector3(rng.randf_range(-1.6, 1.6), 0.1, rng.randf_range(-1.6, 1.6))
				dcl.rotation.y = rng.randf() * TAU
		"valves":
			# a manifold standing in the middle of the room, every valve weeping steam
			var yaw := rng.randf() * TAU
			var bs := Basis(Vector3.UP, yaw)
			obox(nav, Vector3(1.0, 1.8, 2.6), ctr + Vector3.UP * 0.9, bs, Art.mat("metal", Color(0.45, 0.32, 0.2), 1, 1.0))
			for k in 3:
				for sd in [-1.0, 1.0]:
					_valve(ctr + bs * Vector3(sd * 0.5, 0.5 + (k % 2) * 0.6, -0.8 + k * 0.8), bs * Vector3(sd, 0.15, 0), 0.4)
			cyl(gear, 0.15, W_H - 1.8, ctr + Vector3.UP * (W_H + 1.8) * 0.5, steel, false, 8)
		"door":
			# a door frame standing on its own in the middle of the room, door open, leading nowhere
			var yaw := rng.randf() * TAU
			var bs := Basis(Vector3.UP, yaw)
			for sx in [-0.6, 0.6]:
				obox(nav, Vector3(0.15, 2.3, 0.15), ctr + Vector3.UP * 1.15 + bs * Vector3(sx, 0, 0), bs, steel)
			obox(deco, Vector3(1.35, 0.15, 0.15), ctr + Vector3.UP * 2.3, bs, steel, false)
			obox(deco, Vector3(1.0, 2.1, 0.06), ctr + Vector3.UP * 1.05 + bs * Vector3(-0.55, 0, 0.5), bs * Basis(Vector3.UP, -1.3), Art.mat("metal", Color(0.35, 0.18, 0.12), 1, 1.0), false)
		"grate":
			# a floor grate with something glowing far down below it
			var glow := Art.mat("white", Color(0.5, 0.2, 0.05), 2, 1.0, Color(2.2, 0.8, 0.2))
			box(deco, Vector3(2.4, 0.02, 2.4), ctr + Vector3.UP * 0.07, glow, 0.3, false)
			for k in 7:
				box(deco, Vector3(0.08, 0.06, 2.5), ctr + Basis(Vector3.UP, 0.3) * Vector3(-1.05 + k * 0.35, 0.1, 0), steel, 0.3, false)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.45, 0.15)
			l.light_energy = 1.8
			l.omni_range = 6.0
			deco.add_child(l)
			l.position = ctr + Vector3.UP * 0.4
			flicker_lights.append({"light": l, "base": 1.8, "bulb": null, "mode": "molten"})
			hum_spots.append(ctr)
