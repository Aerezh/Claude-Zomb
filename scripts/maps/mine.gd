extends "res://scripts/map.gd"
## THE COAL MINE: a worked-out seam deep underground. There is no light down
## here but what you bring: the odd oil lantern burning low, your flashlight,
## your muzzle flash. You start in the one open place, the old loading
## chamber, with its rails, carts, coal heaps and tools. Around it, winding
## tunnels shored up with timber sets (posts to the floor, caps and boards
## across the roof), squeezing tight where the rock has bulged in, looping
## round on each other and running into dead ends. The dead come up out of
## the far workings. The wind moans down the shafts, and now and then, rock
## comes down somewhere.

const C := 3.2             # tunnel cell size
const N := 31              # cells per side
const TOP := 9.5           # rock goes up to here (above the navmesh bake)
const CH_I := Vector2i(11, 19)   # the chamber: cells i 11..19
const CH_J := Vector2i(13, 19)   #              cells j 13..19
const CH_H := 6.4          # chamber ceiling
const TUN_H := 3.2         # tunnel roof (the rock surface sags below it)
const SUB := 6             # rock surface subdivisions per cell (0.53 m)

var open := {}             # Vector2i -> true for carved cells
var roof := {}             # Vector2i -> ceiling height
var rock_m: Material
var wood_m: Material
var dark_wood_m: Material
var coal_m: Material
var iron_m: Material
var rust_m: Material


func build(root: Node3D) -> void:
	rng.seed = 1886
	perch_top = 2.7             # under the tunnel roof: nothing on top of the rock
	edge = (N * 0.5) * C + 0.5
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)
	root_node = root
	rock_m = Art.mat("rock", Color(0.8, 0.78, 0.76), 1, 0.45, Color.BLACK, 0.1)
	wood_m = Art.mat("wood", Color(0.75, 0.68, 0.6), 1, 0.9)
	dark_wood_m = Art.mat("darkwood", Color(0.8, 0.75, 0.7), 1, 0.9)
	coal_m = Art.mat("coal", Color(1, 1, 1), 1, 0.8, Color.BLACK, 0.1)
	iron_m = Art.mat("gunmetal", Color(0.55, 0.55, 0.55), 1, 1.0)
	rust_m = Art.mat("rust", Color(0.7, 0.6, 0.55), 1, 1.0)
	_carve()
	_floor()
	_rock()
	_rock_surface()
	_timber()
	_chamber()
	_tunnel_props()
	_pipes()
	_hanging_gear()
	_lanterns()
	_cracks()
	_spawns()
	_boundary()
	_bake_nav(edge)


func ambience() -> String:
	return "mine"


## Pitch black: no moon, no ambient, no sky. Only lights you find or bring.
func tune_env(env: Environment, moon: DirectionalLight3D) -> void:
	env.background_color = Color(0, 0, 0)
	env.ambient_light_energy = 0.0
	env.ambient_light_color = Color(0, 0, 0)
	env.fog_light_color = Color(0, 0, 0)
	env.fog_density = 0.018
	env.volumetric_fog_density = 0.012       # coal dust hanging in the air: beams show in it
	env.volumetric_fog_albedo = Color(0.6, 0.55, 0.5)
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_length = 32.0
	env.tonemap_exposure = 1.5
	moon.light_energy = 0.0
	moon.visible = false
	moon.shadow_enabled = false


## Walls hide everything past a bend or two.
func _batch_range(_centre: Vector3) -> float:
	return 36.0


func _pos(c: Vector2i) -> Vector3:
	return Vector3((c.x - N / 2) * C, 0, (c.y - N / 2) * C)


func _in_chamber(c: Vector2i) -> bool:
	return c.x >= CH_I.x and c.x <= CH_I.y and c.y >= CH_J.x and c.y <= CH_J.y


func _is_open(c: Vector2i) -> bool:
	return open.has(c)


# ------------------------------------------------------------------ the layout

## A maze on the odd cells (a recursive backtracker: long, winding runs with
## plenty of dead ends), a few walls knocked through so there are loops to run
## round, and the chamber hollowed out in the middle.
func _carve() -> void:
	var start := Vector2i(15, 15)
	var stack: Array[Vector2i] = [start]
	open[start] = true
	var dirs := [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var opts: Array = []
		for d in dirs:
			var nc: Vector2i = c + d
			if nc.x >= 1 and nc.y >= 1 and nc.x <= N - 2 and nc.y <= N - 2 and not open.has(nc):
				opts.append(nc)
		if opts.is_empty():
			stack.pop_back()
			continue
		var nxt: Vector2i = opts[rng.randi() % opts.size()]
		open[(c + nxt) / 2] = true
		open[nxt] = true
		stack.append(nxt)
	# loops: knock through about one wall in twelve (most dead ends stay)
	for i in range(1, N - 1):
		for j in range(1, N - 1):
			var c := Vector2i(i, j)
			if open.has(c) or (i % 2 == 1 and j % 2 == 1):
				continue
			if (i % 2 == 0) != (j % 2 == 0):    # a wall between two odd cells
				var a := c + (Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1))
				var b := c - (Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1))
				if open.has(a) and open.has(b) and rng.randf() < 0.08:
					open[c] = true
	for i in range(CH_I.x, CH_I.y + 1):
		for j in range(CH_J.x, CH_J.y + 1):
			open[Vector2i(i, j)] = true
	for c in open:
		roof[c] = CH_H if _in_chamber(c) else TUN_H


func _floor() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(N * C + 8, 1, N * C + 8)
	cs.shape = bs
	cs.position.y = -0.5
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(N * C + 8, N * C + 8)
	pm.subdivide_width = 60
	pm.subdivide_depth = 60
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Art.mat("dirt", Color(0.3, 0.28, 0.27), 1, 0.4, Color.BLACK, 0.1)
	sb.add_child(mi)
	nav.add_child(sb)
	# coal dust and wet patches on the floor
	for i in 70:
		var c: Vector2i = open.keys()[rng.randi() % open.size()]
		var d := Decal.new()
		d.texture_albedo = Art.tex["scorch"]
		d.size = Vector3(rng.randf_range(1.2, 3.0), 0.5, rng.randf_range(1.2, 3.0))
		d.cull_mask = 1
		deco.add_child(d)
		d.position = _pos(c) + Vector3(rng.randf_range(-1, 1), 0.1, rng.randf_range(-1, 1))
		d.rotation.y = rng.randf() * TAU
	# rust-orange stains where water has run out of the rock
	for i in 30:
		var c2: Vector2i = open.keys()[rng.randi() % open.size()]
		var d2 := Decal.new()
		d2.texture_albedo = Art.tex["scorch"]
		d2.modulate = Color(1.6, 0.75, 0.3)
		d2.size = Vector3(rng.randf_range(0.6, 1.6), 0.5, rng.randf_range(1.0, 2.6))
		d2.cull_mask = 1
		deco.add_child(d2)
		d2.position = _pos(c2) + Vector3(rng.randf_range(-1, 1), 0.1, rng.randf_range(-1, 1))
		d2.rotation.y = rng.randf() * TAU


## Solid rock behind the surface: every uncarved cell is an invisible block up
## to the top (it keeps the navmesh out of the rock, and anything that gets
## past the surface stops here). Every carved cell gets an invisible roof slab.
func _rock() -> void:
	for i in N:
		for j in N:
			var c := Vector2i(i, j)
			var p := _pos(c)
			if open.has(c):
				var h: float = roof[c]
				_solid(Vector3(C, TOP - h, C), p + Vector3(0, (TOP + h) * 0.5, 0), 0.0)
			else:
				_solid(Vector3(C, TOP, C), p + Vector3(0, TOP * 0.5, 0), 0.0)


# ------------------------------------------------------------------ the rock surface
# The tunnel walls and roofs are one continuous skin of rock: every face is
# subdivided into a fine grid and every vertex pushed by a displacement field
# that depends only on its position in the world, so faces that meet share
# their edge vertices exactly and the skin never splits. The field is:
#   - lumpy noise (three channels, so it pushes in every direction), the roof
#     only ever sagging down from its line, never lifting off it
#   - the vault: where wall meets roof, rock comes in and down, rounding each
#     tunnel into a rough arch; at the foot of a wall it bellies out a little
#   - squeezes: a few big bulges where a wall has pushed into the tunnel
# Normals are averaged across faces, so the bumps shade smoothly.

var _nx: FastNoiseLite
var _ny: FastNoiseLite
var _nz: FastNoiseLite
var _bumps: Array = []        # [centre, inward direction] of each squeeze
var _dcache := {}


func _noise(seed_: int, f: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	n.fractal_gain = 0.5
	return n


func _roof_at(p: Vector3) -> float:
	var lo := _pos(Vector2i(CH_I.x, CH_J.x)) - Vector3(C * 0.5, 0, C * 0.5)
	var hi := _pos(Vector2i(CH_I.y, CH_J.y)) + Vector3(C * 0.5, 0, C * 0.5)
	if p.x >= lo.x - 0.01 and p.x <= hi.x + 0.01 and p.z >= lo.z - 0.01 and p.z <= hi.z + 0.01:
		return CH_H
	return TUN_H


func _disp(p: Vector3) -> Vector3:
	var amp := 0.36
	var off := Vector3(_nx.get_noise_3dv(p) * amp, (_ny.get_noise_3dv(p) * 0.5 - 0.5) * 0.4, _nz.get_noise_3dv(p) * amp)
	# the vault and the belly at the foot: pushed away from nearby rock
	var ic := int(floorf(p.x / C + N / 2 + 0.5))
	var jc := int(floorf(p.z / C + N / 2 + 0.5))
	var ty := maxf(0.0, _roof_at(p) - p.y)
	var tb := maxf(0.0, p.y)
	for di in [-1, 0, 1]:
		for dj in [-1, 0, 1]:
			var rc := Vector2i(ic + di, jc + dj)
			if open.has(rc):
				continue
			var ctr := _pos(rc)
			var dx := maxf(absf(p.x - ctr.x) - C * 0.5, 0.0)
			var dz := maxf(absf(p.z - ctr.z) - C * 0.5, 0.0)
			var d := sqrt(dx * dx + dz * dz)
			if d > 1.6:
				continue
			var dir := Vector3(p.x - ctr.x, 0, p.z - ctr.z).normalized()
			var w := clampf(1.0 - (d + ty) / 1.6, 0.0, 1.0)
			off += (dir * 0.6 + Vector3.DOWN * 0.45) * 0.95 * w * w
			var wb := clampf(1.0 - (d + tb) / 1.0, 0.0, 1.0)
			off += dir * 0.32 * wb * wb
	for b in _bumps:
		var q: Vector3 = b[0]
		var dh := Vector2(p.x - q.x, p.z - q.z).length_squared()
		var dy := p.y - q.y
		var e := exp(-(dh / 0.75 + dy * dy / 2.2))
		if e > 0.002:
			off += (b[1] as Vector3) * 0.68 * e
	return off


func _rock_surface() -> void:
	_nx = _noise(41, 0.42)
	_ny = _noise(42, 0.42)
	_nz = _noise(43, 0.42)
	_pick_squeezes()
	var st := C / SUB
	var faces: Dictionary = {}      # chunk -> Array of faces [corner, along, up, nu, nv, normal, uvmode]
	for c in open:
		var p := _pos(c)
		var h: float = roof[c]
		var ch := Vector2i(c.x / 4, c.y / 4)
		if not faces.has(ch):
			faces[ch] = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = c + d
			var y0 := -st
			if open.has(nb):
				var hn: float = roof[nb]
				if hn >= h:
					continue
				y0 = hn                          # a step down in the roof, seen from the high side
			var n := -Vector3(d.x, 0, d.y)       # facing into this cell
			var t := Vector3(n.z, 0, -n.x)
			var corner := p - n * (C * 0.5) - t * (C * 0.5) + Vector3(0, y0, 0)
			faces[ch].append([corner, t * st, Vector3.UP * st, SUB, int(roundf((h - y0) / st)), n])
		# the roof
		var rc := p + Vector3(-C * 0.5, h, -C * 0.5)
		faces[ch].append([rc, Vector3.RIGHT * st, Vector3.BACK * st, SUB, SUB, Vector3.DOWN])
	# displaced positions and smoothed normals, shared by key across all faces
	var acc := {}
	for ch in faces:
		for f in faces[ch]:
			_face_normals(f, acc)
	var mat := Art.mat("rock", Color(0.8, 0.78, 0.76), 0, 0.45, Color.BLACK, 0.1)
	for ch in faces:
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for f in faces[ch]:
			var corner: Vector3 = f[0]
			var du: Vector3 = f[1]
			var dv: Vector3 = f[2]
			var nu: int = f[3]
			var nv: int = f[4]
			var fn: Vector3 = f[5]
			var base := verts.size()
			for j in nv + 1:
				for i in nu + 1:
					var q := corner + du * i + dv * j
					var k := _key(q)
					verts.append(q + _dcache[k])
					norms.append((acc[k] as Vector3).normalized())
					# planar UVs from the undisplaced face, matching the box projection
					if absf(fn.y) > 0.5:
						uvs.append(Vector2(q.x, q.z))
					elif absf(fn.x) > 0.5:
						uvs.append(Vector2(q.z, -q.y))
					else:
						uvs.append(Vector2(q.x, -q.y))
			for j in nv:
				for i in nu:
					var a := base + j * (nu + 1) + i
					var b := a + 1
					var cc := a + nu + 1
					var dd := cc + 1
					# wind so the face shows toward its normal
					var tri := [a, b, cc, b, dd, cc]
					var gn := (verts[b] - verts[a]).cross(verts[cc] - verts[a])
					if gn.dot(fn) > 0.0:
						tri = [a, cc, b, b, cc, dd]
					for v in tri:
						idx.append(v)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = mat
		mi.set_meta("nobatch", true)
		mi.visibility_range_end = 44.0
		# the surface is what you hit: it collides exactly
		if OS.has_environment("GP_NOTRIMESH"):
			deco.add_child(mi)
			continue
		var sb := StaticBody3D.new()
		sb.collision_layer = Game.L_WORLD
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = am.create_trimesh_shape()
		sb.add_child(cs)
		sb.add_child(mi)
		nav.add_child(sb)


func _key(q: Vector3) -> Vector3i:
	var st := C / SUB
	return Vector3i(roundi(q.x / st), roundi(q.y / st), roundi(q.z / st))


func _face_normals(f: Array, acc: Dictionary) -> void:
	var corner: Vector3 = f[0]
	var du: Vector3 = f[1]
	var dv: Vector3 = f[2]
	var nu: int = f[3]
	var nv: int = f[4]
	var fn: Vector3 = f[5]
	var pts := []
	var keys := []
	for j in nv + 1:
		for i in nu + 1:
			var q := corner + du * i + dv * j
			var k := _key(q)
			if not _dcache.has(k):
				_dcache[k] = _disp(q)
			pts.append(q + _dcache[k])
			keys.append(k)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var cc := a + nu + 1
			var dd := cc + 1
			for tri in [[a, b, cc], [b, dd, cc]]:
				var g: Vector3 = (pts[tri[1]] - pts[tri[0]]).cross(pts[tri[2]] - pts[tri[0]])
				if g.dot(fn) < 0.0:
					g = -g
				for v in tri:
					acc[keys[v]] = acc.get(keys[v], Vector3.ZERO) + g


## Tight spaces: here and there the wall has bulged into the tunnel and pinches
## it down to a squeeze (a bulge in the rock surface, not a separate rock).
func _pick_squeezes() -> void:
	for c in open:
		if _in_chamber(c) or _run_dir(c) == "" or (c.x + c.y) % 2 == 0 or rng.randf() > 0.2:
			continue
		var across := Vector3.BACK if _run_dir(c) == "x" else Vector3.RIGHT
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		_bumps.append([_pos(c) + across * side * (C * 0.5) + Vector3(0, 1.3, 0), -across * side])
		_squeezed[c] = true


## Which way a straight tunnel cell runs: x, z, or "" (a bend, junction or end).
func _run_dir(c: Vector2i) -> String:
	var ex := open.has(c + Vector2i(1, 0)) and open.has(c - Vector2i(1, 0))
	var ez := open.has(c + Vector2i(0, 1)) and open.has(c - Vector2i(0, 1))
	var nx := open.has(c + Vector2i(1, 0)) or open.has(c - Vector2i(1, 0))
	var nz := open.has(c + Vector2i(0, 1)) or open.has(c - Vector2i(0, 1))
	if ex and not nz:
		return "x"
	if ez and not nx:
		return "z"
	return ""


## Timber sets: two posts from floor to roof with a cap across the top, every
## other cell along each straight run, and lagging boards along the roof
## between them. Bends and junctions get a single post at the corner.
var _posts := {}
var _cart_cells := {}
var _squeezed := {}    # cells with a timber set (no squeeze there)


func _timber() -> void:
	for c in open:
		if _in_chamber(c):
			continue
		var p := _pos(c)
		var h: float = roof[c]
		var d := _run_dir(c)
		if d == "":
			# a corner post where the rock is, propping the roof
			var corner := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 0.95
			if rng.randf() < 0.5:
				_post(p + corner, h, rng.randf_range(-0.06, 0.06))
			continue
		var along := Vector3.RIGHT if d == "x" else Vector3.BACK
		var across := Vector3.BACK if d == "x" else Vector3.RIGHT
		var yaw := 0.0 if d == "x" else PI * 0.5
		# boards along the roof (the lagging), a little uneven
		for k in [-0.9, -0.3, 0.35, 0.95]:
			var bd := box(deco, Vector3(C + 0.1, 0.06, 0.24), p + across * k + Vector3(0, h - 0.4 - rng.randf_range(0.0, 0.05) - absf(k) * 0.12, 0), dark_wood_m, yaw, false)
			bd.rotation.x = rng.randf_range(-0.03, 0.03)
		if (c.x + c.y) % 2 != 0 or _squeezed.has(c):
			continue
		_posts[c] = true
		var lean := rng.randf_range(-0.05, 0.05)
		var w := 1.2
		_post(p - across * w + along * rng.randf_range(-0.2, 0.2), h, lean)
		_post(p + across * w + along * rng.randf_range(-0.2, 0.2), h, -lean)
		# the cap: a heavy beam across the roof, and blocking wedges above it
		var cap := box(deco, Vector3(0.26, 0.26, w * 2 + 0.5), p + Vector3(0, h - 0.6, 0), wood_m, yaw, false)
		cap.rotation.x = rng.randf_range(-0.04, 0.04)
		if rng.randf() < 0.15:
			# a cracked cap, sagging in the middle under the weight
			cap.rotation.x = 0.0
			cap.position.y -= 0.12
			cap.rotate_object_local(Vector3.RIGHT, 0.1)


func _post(p: Vector3, h: float, lean: float) -> void:
	var post := box(nav, Vector3(0.24, h - 0.5, 0.24), p + Vector3(0, (h - 0.5) * 0.5, 0), wood_m)
	post.rotation.z = lean
	post.rotation.y = rng.randf_range(-0.2, 0.2)
	# a footing block
	box(deco, Vector3(0.36, 0.12, 0.36), p + Vector3(0, 0.06, 0), dark_wood_m, rng.randf(), false)


# ------------------------------------------------------------------ the chamber

## The old loading chamber: a higher roof held up by a grid of heavy props and
## beams, rails running through with carts on them, coal heaped up, tools left
## where they were dropped, a winch, timber and sacks.
func _chamber() -> void:
	var lo := _pos(Vector2i(CH_I.x, CH_J.x)) - Vector3(C * 0.5, 0, C * 0.5)
	var hi := _pos(Vector2i(CH_I.y, CH_J.y)) + Vector3(C * 0.5, 0, C * 0.5)
	# the roof timbers: heavy beams across x, props under them
	var z := lo.z + 2.4
	while z < hi.z - 1.0:
		box(deco, Vector3(hi.x - lo.x - 0.6, 0.34, 0.34), Vector3((lo.x + hi.x) * 0.5, CH_H - 0.65, z), wood_m, 0.0, false)
		for x in [lo.x + 1.2, -6.4, 6.4, hi.x - 1.2]:
			if absf(z - 7.6) < 1.5 and absf(x - 6.4) < 1.0:
				continue      # keep the shop crate clear
			var pp := Vector3(x + rng.randf_range(-0.2, 0.2), 0, z)
			if pp.distance_to(Vector3(0, 0, 4)) < 3.0:
				continue
			_post(pp, CH_H - 0.3, rng.randf_range(-0.03, 0.03))
		z += 4.8
	# boards along the roof
	var x0 := lo.x + 1.6
	while x0 < hi.x - 1.4:
		box(deco, Vector3(0.22, 0.06, hi.z - lo.z - 1.6), Vector3(x0, CH_H - 0.46, (lo.z + hi.z) * 0.5), dark_wood_m, 0.0, false)
		x0 += 1.1
	# the rails: one line through the chamber along x at z = -3, out into the tunnels
	var rz := -3.2
	_rails(Vector3(lo.x - 3.0, 0, rz), Vector3(hi.x + 3.0, 0, rz))
	_cart(Vector3(-7.5, 0, rz), 0.0, true)
	_cart(Vector3(-3.6, 0, rz), 0.0, false)
	_cart(Vector3(8.6, 0, rz), 0.0, true)
	# a cart off the rails, tipped over, its coal spilled out
	_cart(Vector3(10.6, 0, 3.5), 1.3, false, true)
	_coal_pile(Vector3(9.4, 0, 2.0), 1.4)
	# coal heaped against the walls
	_coal_pile(Vector3(-11.0, 0, -5.0), 2.2)
	_coal_pile(Vector3(-11.5, 0, 1.5), 1.6)
	_coal_pile(Vector3(11.4, 0, -5.4), 1.9)
	_coal_pile(Vector3(0.6, 0, -5.6), 1.3)
	# the winch that hauled the carts: a drum on a frame, a rusted cable to the rails
	var wp := Vector3(-11.4, 0, -2.0)
	for s in [-0.7, 0.7]:
		box(nav, Vector3(0.2, 1.4, 0.2), wp + Vector3(0, 0.7, s), dark_wood_m)
	var drum := cyl(deco, 0.42, 1.2, wp + Vector3(0, 1.1, 0), rust_m, false, 10)
	drum.rotation.x = PI * 0.5
	cyl(deco, 0.45, 0.06, wp + Vector3(0, 1.1, 0.6), iron_m, false, 10).rotation.x = PI * 0.5
	cyl(deco, 0.45, 0.06, wp + Vector3(0, 1.1, -0.6), iron_m, false, 10).rotation.x = PI * 0.5
	box(deco, Vector3(0.06, 0.06, 0.6), wp + Vector3(0.35, 1.1, 0.95), iron_m, 0.0, false)      # the crank
	box(nav, Vector3(1.0, 0.2, 1.8), wp + Vector3(0, 0.1, 0), dark_wood_m)
	# timber stacked for shoring
	for k in 5:
		box(nav if k < 2 else deco, Vector3(3.2, 0.24, 0.24), Vector3(-2.0, 0.12 + floorf(k / 2.0) * 0.24, 11.6 + (k % 2) * 0.28 + floorf(k / 2.0) * 0.14), wood_m, rng.randf_range(-0.05, 0.05), k < 2)
	# tools: picks and shovels leaning on the walls and props, dropped on the floor
	_pickaxe(Vector3(-12.2, 0, -0.5), PI * 0.5, true)
	_pickaxe(Vector3(-12.2, 0, -0.1), PI * 0.5 + 0.2, true)
	_pickaxe(Vector3(3.5, 0, -1.6), 0.7, false)
	_pickaxe(Vector3(-6.0, 0, 2.5), 2.4, false)
	_shovel(Vector3(12.2, 0, -1.0), -PI * 0.5)
	_shovel(Vector3(-1.4, 0, -6.0), 0.0)
	# a tool rack on the west wall
	var rk := Vector3(-12.3, 0, 4.0)
	box(nav, Vector3(0.3, 1.8, 2.2), rk + Vector3(0, 0.9, 0), dark_wood_m)
	for k in 3:
		_pickaxe(rk + Vector3(0.35, 0, -0.7 + k * 0.7), PI * 0.5, true)
	# a crate of blasting caps and a few sacks
	box(nav, Vector3(0.9, 0.6, 0.6), Vector3(11.6, 0.3, 9.0), wood_m, 0.2)
	box(nav, Vector3(0.9, 0.6, 0.6), Vector3(11.5, 0.9, 9.1), wood_m, -0.1)
	for k in 3:
		box(deco, Vector3(0.7, 0.35, 0.5), Vector3(-11.5 + k * 0.3, 0.18 + (0.3 if k == 2 else 0.0), 9.6 + k * 0.25), Art.mat("wood", Color(0.75, 0.68, 0.5), 1, 2.0), rng.randf(), false)
	drum(Vector3(-11.2, 0, 7.0), Color(0.3, 0.25, 0.2))
	drum(Vector3(11.4, 0, 6.2), Color(0.25, 0.2, 0.18), true)


func _rails(a: Vector3, b: Vector3, wooden: bool = false) -> void:
	var d := b - a
	var len := d.length()
	var yaw := atan2(-d.z, d.x)
	var mid := (a + b) * 0.5
	var side := Vector3(-d.z, 0, d.x).normalized()
	for s in [-0.38, 0.38]:
		if wooden:
			# the old timber track: square-cut rails, warped, one end lifted or split off
			var tr := box(deco, Vector3(len, 0.11, 0.13), mid + side * s + Vector3(0, 0.15, 0), wood_m, yaw, false)
			tr.rotation.x = rng.randf_range(-0.04, 0.04)
			tr.rotation.z = rng.randf_range(-0.03, 0.03)
		else:
			box(deco, Vector3(len, 0.08, 0.06), mid + side * s + Vector3(0, 0.13, 0), iron_m, yaw, false)
	var k := 0.0
	while k < len:
		var sp := a + d.normalized() * k
		if not wooden or rng.randf() > 0.15:      # a few sleepers rotted away
			var sl := box(deco, Vector3(0.2, 0.09, 1.15), sp + Vector3(0, 0.045, 0), dark_wood_m, yaw + rng.randf_range(-0.06, 0.06) * (3.0 if wooden else 1.0), false)
			sl.rotation.x = rng.randf_range(-0.05, 0.05) if wooden else 0.0
		k += 0.55 if wooden else 0.7


## A coal tub: a riveted iron box on four wheels, tapering at the bottom.
func _cart(p: Vector3, yaw: float, full: bool, tipped: bool = false) -> void:
	var root := Node3D.new()
	deco.add_child(root)
	root.position = p
	root.rotation.y = yaw
	var body := rust_m
	box(root, Vector3(1.5, 0.08, 0.86), Vector3(0, 0.38, 0), body, 0.0, false)     # floor
	for s in [-1.0, 1.0]:
		var sd := box(root, Vector3(1.6, 0.72, 0.06), Vector3(0, 0.76, s * 0.47), body, 0.0, false)
		sd.rotation.x = s * 0.12
		var en := box(root, Vector3(0.06, 0.72, 1.0), Vector3(s * 0.79, 0.76, 0), body, 0.0, false)
		en.rotation.z = -s * 0.12
		# a rim of angle iron
		box(root, Vector3(1.74, 0.07, 0.07), Vector3(0, 1.13, s * 0.52), iron_m, 0.0, false)
		box(root, Vector3(0.07, 0.07, 1.1), Vector3(s * 0.86, 1.13, 0), iron_m, 0.0, false)
	for sx in [-0.5, 0.5]:
		for sz in [-0.38, 0.38]:
			var w := cyl(root, 0.19, 0.08, Vector3(sx, 0.22, sz), iron_m, false, 9)
			w.rotation.x = PI * 0.5
	box(root, Vector3(0.12, 0.1, 0.12), Vector3(0.86, 0.3, 0), iron_m, 0.0, false)     # coupling
	box(root, Vector3(0.12, 0.1, 0.12), Vector3(-0.86, 0.3, 0), iron_m, 0.0, false)
	if full:
		for i in 9:
			var lump := box(root, Vector3(rng.randf_range(0.25, 0.45), rng.randf_range(0.2, 0.35), rng.randf_range(0.25, 0.45)),
					Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(1.0, 1.25), rng.randf_range(-0.3, 0.3)), coal_m, rng.randf() * TAU, false)
			lump.rotation.x = rng.randf_range(-0.5, 0.5)
		var heap := box(root, Vector3(1.45, 0.3, 0.8), Vector3(0, 1.0, 0), coal_m, 0.0, false)
		heap.rotation.x = 0.03
	if tipped:
		root.rotation.x = 1.45
		root.position.y = 0.5
	# a collider for the whole cart
	if tipped:
		_solid(Vector3(1.75, 1.05, 1.15), p + Vector3(0, 0.52, 0), yaw)
	else:
		_solid(Vector3(1.75, 1.15, 1.05), p + Vector3(0, 0.58, 0), yaw)


## An invisible solid block (for props built from loose meshes).
func _solid(size: Vector3, pos: Vector3, yaw: float) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	nav.add_child(sb)
	sb.position = pos
	sb.rotation.y = yaw


## A heap of coal: a low mound with lumps tumbled down its sides.
func _coal_pile(p: Vector3, r: float, solid: bool = true) -> void:
	var h := r * 0.55
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.15
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = Game.segs(9)
	cm.rings = Game.rings(2)
	mi.mesh = cm
	mi.material_override = coal_m
	deco.add_child(mi)
	mi.position = p + Vector3(0, h * 0.5, 0)
	mi.rotation.y = rng.randf() * TAU
	# collide as a low box so the dead walk round it rather than over
	if solid:
		_solid(Vector3(r * 1.3, h * 0.8, r * 1.3), p + Vector3(0, h * 0.4, 0), rng.randf())
	for i in int(r * 10):
		var a := rng.randf() * TAU
		var dd := rng.randf_range(r * 0.3, r * 1.25)
		var s := rng.randf_range(0.12, 0.3)
		var y := maxf(s * 0.4, h * (1.0 - dd / r) * 0.9)
		var lump := box(deco, Vector3(s, s * 0.8, s * 1.1), p + Vector3(cos(a) * dd, y, sin(a) * dd), coal_m, rng.randf() * TAU, false)
		lump.rotation.x = rng.randf_range(-0.6, 0.6)


## A miner's pick: an ash handle and a curved iron head. Leaning on a wall
## (yaw faces the wall) or lying on the floor.
func _pickaxe(p: Vector3, yaw: float, leaning: bool) -> void:
	var root := Node3D.new()
	deco.add_child(root)
	root.position = p
	root.rotation.y = yaw
	box(root, Vector3(0.05, 0.9, 0.05), Vector3(0, 0.45, 0), wood_m, 0.0, false)
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.88, 0)
	for s in [-1.0, 1.0]:
		var arm := box(head, Vector3(0.04, 0.32, 0.05), Vector3(s * 0.15, -0.03, 0), iron_m, 0.0, false)
		arm.rotation.z = s * 1.25
	box(head, Vector3(0.09, 0.09, 0.07), Vector3.ZERO, iron_m, 0.0, false)
	if leaning:
		root.rotation.x = 0.0
		root.rotate_object_local(Vector3.RIGHT, -0.22)
		root.position += root.basis.z * 0.0
	else:
		root.rotation = Vector3(0, yaw, PI * 0.5 - 0.08)
		root.position.y = 0.05


func _shovel(p: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	deco.add_child(root)
	root.position = p
	root.rotation.y = yaw
	box(root, Vector3(0.045, 1.0, 0.045), Vector3(0, 0.62, 0), wood_m, 0.0, false)
	box(root, Vector3(0.24, 0.05, 0.05), Vector3(0, 1.12, 0), wood_m, 0.0, false)
	var blade := box(root, Vector3(0.26, 0.32, 0.02), Vector3(0, 0.16, 0.02), rust_m, 0.0, false)
	blade.rotation.x = 0.15
	root.rotate_object_local(Vector3.RIGHT, -0.2)


# ------------------------------------------------------------------ tunnels

## Odds and ends down the tunnels: rails along some runs, an abandoned cart or
## two, a broken pick, coal spilled from a seam, fallen props, rubble.
func _tunnel_props() -> void:
	var cells: Array = open.keys().filter(func(c): return not _in_chamber(c))
	cells.shuffle()
	var carts := 0
	for c in cells:
		var p := _pos(c)
		var d := _run_dir(c)
		var r := rng.randf()
		if _exits(c) == 1 and r < 0.35 and carts < 6:
			# a cart left at the end of a dead-end heading
			carts += 1
			_cart_cells[c] = true
			var out := Vector2i.ZERO
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if open.has(c + dd):
					out = dd
			_cart(p - Vector3(out.x, 0, out.y) * 0.6, 0.0 if out.x != 0 else PI * 0.5, rng.randf() < 0.6)
		elif r < 0.3:
			# scree along the foot of a wall: broken slabs of slate, and a split plank or two
			var wall := _rock_side(c)
			if wall != Vector3.ZERO:
				if rng.randf() < 0.5:
					var pl := box(deco, Vector3(rng.randf_range(0.8, 1.8), 0.04, 0.2), p + Vector3(rng.randf_range(-0.8, 0.8), 0.05, rng.randf_range(-0.8, 0.8)), wood_m, rng.randf() * TAU, false)
					pl.rotation.z = rng.randf_range(-0.12, 0.12)
		elif r < 0.38:
			# rubble from the roof
			for i in rng.randi_range(3, 7):
				var s := rng.randf_range(0.15, 0.5)
				var rb := box(deco, Vector3(s, s * 0.7, s), p + Vector3(rng.randf_range(-1.2, 1.2), s * 0.3, rng.randf_range(-1.2, 1.2)), rock_m, rng.randf() * TAU, false)
				rb.rotation.x = rng.randf_range(-0.4, 0.4)
		elif r < 0.44:
			_coal_pile(p + Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)), rng.randf_range(0.5, 0.8), false)
		elif r < 0.48:
			# a fallen prop, lying across the floor
			var fb := box(deco, Vector3(0.22, 0.22, 2.4), p + Vector3(0, 0.11, 0), wood_m, rng.randf() * TAU, false)
			fb.rotation.x = rng.randf_range(-0.08, 0.08)
		elif r < 0.51:
			_pickaxe(p + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)), rng.randf() * TAU, false)
	# rails run out of the chamber east and west a long way
	for c in open:
		if _in_chamber(c) or _run_dir(c) != "x" or rng.randf() > 0.35:
			continue
		var p := _pos(c)
		_rails(p - Vector3(C * 0.5, 0, 0), p + Vector3(C * 0.5, 0, 0), absf(p.x) > 22.0)


## Which side of a tunnel cell is rock (one of them, or zero for none).
func _rock_side(c: Vector2i) -> Vector3:
	var sides: Array = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not open.has(c + d):
			sides.append(Vector3(d.x, 0, d.y))
	return Vector3.ZERO if sides.is_empty() else sides[rng.randi() % sides.size()]


## An old pipe (compressed air for the drills) along some tunnels at head
## height on brackets, rusted through; here and there a length has broken
## away and leans down to the floor.
func _pipes() -> void:
	var pm := Art.mat("rust", Color(0.75, 0.55, 0.45), 1, 1.0)
	for c in open:
		if _in_chamber(c):
			continue
		var d := _run_dir(c)
		if d == "" or not ((d == "x" and c.y % 6 == 1) or (d == "z" and c.x % 6 == 3)):
			continue
		var p := _pos(c)
		var along := Vector3.RIGHT if d == "x" else Vector3.BACK
		var across := Vector3.BACK if d == "x" else Vector3.RIGHT
		var wall := p + across * (C * 0.5 - 0.62) + Vector3(0, 1.85, 0)
		if rng.randf() < 0.12:
			# broken: one end still on its bracket, the other on the floor
			var a := wall - along * C * 0.5
			var b := p + across * (C * 0.5 - 0.8) + along * C * 0.3 + Vector3(0, 0.07, 0)
			var pc := cyl(deco, 0.065, a.distance_to(b), (a + b) * 0.5, pm, false, 6)
			pc.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
			continue
		var pc2 := cyl(deco, 0.065, C + 0.02, wall, pm, false, 6)
		pc2.basis = Basis(Quaternion(Vector3.UP, along))
		box(deco, Vector3(0.05, 0.05, 0.4) if d == "x" else Vector3(0.4, 0.05, 0.05), wall + across * 0.2 - Vector3(0, 0.08, 0), iron_m, 0.0, false)
		if (c.x + c.y) % 4 == 0:
			# a flange where two lengths join
			var fl := cyl(deco, 0.1, 0.06, wall + along * C * 0.5, pm, false, 8)
			fl.basis = Basis(Quaternion(Vector3.UP, along))


## Rusted gear left hanging on the rock: a canister or an old lamp housing
## on a loop of wire from a spike driven into the wall, a coil of cable.
func _hanging_gear() -> void:
	var rm := Art.mat("rust", Color(0.8, 0.6, 0.5), 1, 1.0)
	var cells: Array = open.keys().filter(func(c): return not _in_chamber(c) and _run_dir(c) != "")
	cells.shuffle()
	for c in cells.slice(0, 16):
		var n := _rock_side(c)
		if n == Vector3.ZERO:
			continue
		var p := _pos(c) + n * (C * 0.5 - 0.62) + Vector3(n.z, 0, n.x) * rng.randf_range(-1.0, 1.0)
		var top := p + Vector3(0, rng.randf_range(1.6, 1.9), 0)
		box(deco, Vector3(0.03, 0.03, 0.6) if absf(n.z) > 0.5 else Vector3(0.6, 0.03, 0.03), top + n * 0.28, iron_m, 0.0, false)   # the spike
		var hang := rng.randf_range(0.25, 0.5)
		box(deco, Vector3(0.012, hang, 0.012), top - Vector3(0, hang * 0.5, 0), iron_m, 0.0, false)                   # the wire
		if rng.randf() < 0.6:
			var can := cyl(deco, rng.randf_range(0.1, 0.14), rng.randf_range(0.5, 0.8), top - Vector3(0, hang + 0.3, 0), rm, false, 8)
			can.rotation.z = rng.randf_range(-0.12, 0.12)
		else:
			# a coil of cable
			for k in 4:
				var ring := cyl(deco, 0.2 + k * 0.012, 0.025, top - Vector3(0, hang + 0.2, 0), iron_m, false, 10)
				ring.rotation = Vector3(PI * 0.5 + rng.randf_range(-0.15, 0.15), atan2(n.x, n.z), rng.randf_range(-0.1, 0.1))


## Oil lanterns, hung on the timbers here and there, far apart. They burn low:
## a small warm pool each, the dark pressing in round it.
func _lanterns() -> void:
	var placed: Array[Vector3] = []
	# three in the chamber
	for lp in [Vector3(-6.4, CH_H - 0.75, 0.4), Vector3(6.4, CH_H - 0.75, -4.4), Vector3(0.0, CH_H - 0.75, 10.0)]:
		_oil_lamp(lp - Vector3(0, 0.45, 0), 0.75, 6.0)
		placed.append(lp)
	var cells: Array = _posts.keys()
	cells.shuffle()
	for c in cells:
		var p := _pos(c) + Vector3(0, roof[c] - 1.05, 0)
		var ok := true
		for q in placed:
			if q.distance_to(p) < 17.0:
				ok = false
				break
		if not ok or rng.randf() < 0.35:
			continue
		placed.append(p)
		_oil_lamp(p, 0.45, 4.2)


func _oil_lamp(p: Vector3, energy: float, rng_m: float) -> void:
	var col := Color(1.0, 0.58, 0.24)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.6
	deco.add_child(l)
	l.position = p
	# the lantern: a little cage with a dim glowing glass, on a hook
	var cage := Node3D.new()
	deco.add_child(cage)
	cage.position = p
	_hang(cage)
	box(cage, Vector3(0.015, 0.36, 0.015), Vector3(0, 0.38, 0), iron_m, 0.0, false)
	box(cage, Vector3(0.16, 0.03, 0.16), Vector3(0, 0.15, 0), iron_m, 0.0, false)
	box(cage, Vector3(0.18, 0.04, 0.18), Vector3(0, -0.15, 0), iron_m, 0.0, false)
	var glass := box(cage, Vector3(0.12, 0.24, 0.12), Vector3.ZERO, Art.mat("white", col * 0.4, 2, 1.0, col * 0.55), 0.0, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(cage, Vector3(0.015, 0.3, 0.015), Vector3(sx * 0.07, 0, sz * 0.07), iron_m, 0.0, false)
	flicker_lights.append({"light": l, "base": energy, "bulb": glass, "mode": "flame"})


## Cracks in the rock: walls and roof split where the seam has moved.
func _cracks() -> void:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c in open:
		var p := _pos(c)
		for d in dirs:
			if open.has(c + d) or rng.randf() > 0.13:
				continue
			var nrm := -Vector3(d.x, 0, d.y)
			var at := p - nrm * (C * 0.5) + Vector3(0, rng.randf_range(0.6, 2.2), 0)
			at += Vector3(nrm.z, 0, nrm.x) * rng.randf_range(-1.0, 1.0)
			var w := rng.randf_range(1.2, 2.6)
			_wall_decal(at, nrm, "crack", w, w * rng.randf_range(0.6, 1.0))
		if rng.randf() < 0.12:
			var w2 := rng.randf_range(1.4, 2.6)
			var d2 := Decal.new()
			d2.texture_albedo = Art.tex["crack"]
			d2.size = Vector3(w2, 1.2, w2)
			d2.cull_mask = 1
			deco.add_child(d2)
			d2.position = p + Vector3(rng.randf_range(-0.6, 0.6), roof[c], rng.randf_range(-0.6, 0.6))
			d2.rotation = Vector3(PI, rng.randf() * TAU, 0)


## The dead come up out of the far workings, dead ends included.
func _spawns() -> void:
	if OS.has_environment("GP_MINEVIEW"):
		# debug: list long straight runs (start cell position, direction, length)
		for c in open:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				if open.has(c - d):
					continue
				var k := 0
				while open.has(c + d * (k + 1)) and not _in_chamber(c + d * (k + 1)):
					k += 1
				if k >= 6 and not _in_chamber(c):
					print("RUN %s dir %s len %d" % [str(_pos(c)), str(d), k])
	var cands: Array = []
	for c in open:
		if c.x % 2 == 1 and c.y % 2 == 1 and not _in_chamber(c) and not _cart_cells.has(c) and _pos(c).length() > 16.0:
			cands.append(c)
	cands.shuffle()
	var ends: Array = cands.filter(func(c): return _exits(c) == 1)
	for c in ends.slice(0, 10):
		spawn_points.append(_pos(c) + Vector3(0, 0, 0))
	for c in cands:
		if spawn_points.size() >= 28:
			break
		var p := _pos(c)
		var near := false
		for q in spawn_points:
			if q.distance_to(p) < 9.0:
				near = true
				break
		if not near:
			spawn_points.append(p)


func _exits(c: Vector2i) -> int:
	var n := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if open.has(c + d):
			n += 1
	return n


func populate(world: Node3D) -> void:
	_reverb_zones(world)
	Sfx.cave_map = self
	var off := OS.get_environment("GP_MINEOFF")       # debug: switch features off to find a cost
	if off != "":
		for n in world.find_children("*", "", true, false):
			if ("decals" in off and n is Decal) or ("lights" in off and n is OmniLight3D) or ("rock" in off and n is MeshInstance3D and n.has_meta("nobatch")):
				(n as Node3D).visible = false
		if "fog" in off:
			var we: WorldEnvironment = world.find_children("*", "WorldEnvironment", true, false)[0] if not world.find_children("*", "WorldEnvironment", true, false).is_empty() else null
			if we:
				we.environment.volumetric_fog_enabled = false


## What kind of place a point is in, for the reverb: the chamber, a tunnel or a dead end.
func zone_at(p: Vector3) -> String:
	var c := Vector2i(int(floorf(p.x / C + N / 2 + 0.5)), int(floorf(p.z / C + N / 2 + 0.5)))
	if _in_chamber(c):
		return "big"
	if open.has(c) and _exits(c) == 1:
		return "end"
	return "tunnel"


## Reverb zones over the cells: a sound made in the chamber, a tunnel or a
## dead end is sent to that place's reverb (Godot's Area3D reverb buses).
func _reverb_zones(world: Node3D) -> void:
	# zone: [bus, amount, uniformity]
	var conf := {"big": ["CaveBig", 0.7, 0.3], "tunnel": ["CaveTunnel", 0.45, 0.1], "end": ["CaveEnd", 0.75, 0.6]}
	var areas := {}
	for z in conf:
		var ar := Area3D.new()
		ar.name = "Reverb_" + z
		ar.collision_layer = 1           # AudioStreamPlayer3D looks for areas on its area_mask (1)
		ar.collision_mask = 0
		ar.monitoring = false
		ar.reverb_bus_enabled = true
		ar.reverb_bus_name = conf[z][0]
		ar.reverb_bus_amount = conf[z][1]
		ar.reverb_bus_uniformity = conf[z][2]
		world.add_child(ar)
		areas[z] = ar
	for c in open:
		var z := zone_at(_pos(c))
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var h: float = roof[c]
		bs.size = Vector3(C, h, C)
		cs.shape = bs
		cs.position = _pos(c) + Vector3(0, h * 0.5, 0)
		areas[z].add_child(cs)
