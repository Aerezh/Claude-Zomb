extends "res://scripts/map.gd"
## THE COAL MINE: a worked-out seam deep underground. There is no light down
## here but what you bring: the odd oil lantern burning low, your flashlight,
## your muzzle flash. You start in the one open place, the old pit-bottom
## loading chamber, with its rails, carts, coal heaps and tools. Out of it run
## six passages that wind away through the rock: haulage roads with rails and
## an air pipe, travelling roads, low airways, headings that end at a face, a
## drift ramping down to a flooded dip, and an old stope with two coal pillars
## left standing. They branch, loop back on each other and run into dead ends,
## shored up with timber sets where the roof is bad. The dead come up out of
## the far workings. The wind moans down the shafts, and now and then, rock
## comes down somewhere.
##
## The layout and the rock skin come from mine_geo.gd (a seeded tunnel graph,
## one distance field, Surface Nets). Everything placed here is placed against
## that skin in the tunnel's own frame, and logged, so `GP_MINECHECK=1` (or
## `--minecheck`) can check that nothing floats, sinks, clips or is turned wrong.

const Geo = preload("res://scripts/maps/mine_geo.gd")
const TOP := 9.5           # rock goes up to here (above the navmesh bake)
const CH_H := 6.4          # what the Lich is told the chamber's roof is (its beams hang at 5.9+)

var geo
var rock_m: Material
var floor_m: Material
var wood_m: Material
var dark_wood_m: Material
var coal_m: Material
var iron_m: Material
var rust_m: Material
var pipe_m: Material
var deco_log: Array = []     # every placed thing, for the alignment check
var sets: Array = []         # per edge: the timber sets [{i, ul, ur, cap (y), crack, cap_id, post_ids}]
var lamp_pos: Array = []
var amb_spots := {}
var _solids: Node3D
var _surf_solids := {}       # surf -> StaticBody3D: the tubs' (metal), cribs' (wood), coal piles' solid boxes
var _t_build := 0
var _busy := {}              # edge -> PackedByteArray: rings taken by something solid on the floor
var _chk_on := false
var _set_fail := {}


func build(root: Node3D) -> void:
	_t_build = Time.get_ticks_msec()
	rng.seed = 1886
	perch_top = 2.7             # under the tunnel roof: nothing on top of the rock
	flatten_mixed = true        # lamp frames, tubs, straps (bevel boxes) share materials with cylinders
	edge = 53.0
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)
	root_node = root
	_chk_on = OS.has_environment("GP_MINECHECK") or "--minecheck" in OS.get_cmdline_user_args()
	rock_m = Art.mat("rock", Color(0.8, 0.78, 0.76), 0, 0.45, Color.BLACK, 0.1)
	floor_m = Art.mat("dirt", Color(0.3, 0.28, 0.27), 1, 0.4, Color.BLACK, 0.1)
	wood_m = Art.mat("wood", Color(0.75, 0.68, 0.6), 1, 0.9)
	dark_wood_m = Art.mat("darkwood", Color(0.8, 0.75, 0.7), 1, 0.9)
	coal_m = Art.mat("coal", Color(1, 1, 1), 1, 0.8, Color.BLACK, 0.1)
	iron_m = Art.mat("gunmetal", Color(0.55, 0.55, 0.55), 1, 1.0)
	rust_m = Art.mat("rust", Color(0.7, 0.6, 0.55), 1, 1.0)
	pipe_m = Art.mat("rust", Color(0.75, 0.55, 0.45), 1, 1.0)
	_solids = StaticBody3D.new()
	_solids.name = "MineSolids"
	(_solids as StaticBody3D).collision_layer = Game.L_WORLD
	(_solids as StaticBody3D).collision_mask = 0
	nav.add_child(_solids)
	geo = Geo.new(rng)
	_tick("geo = Geo.new")
	geo.build_skeleton()
	_tick("geo.build_skeleton")
	geo.plan_spawns(28)
	_tick("geo.plan_spawns")
	geo.plan_squeezes()
	_tick("geo.plan_squeezes")
	geo.build_hash()
	_tick("geo.build_hash")
	# the skin and the rock fill are pure functions of this code and the seed: kept in a cache
	# (user://), they cost nothing the next time; same result either way, on every peer
	var ckey := _cache_key()
	var cached := _cache_load(ckey)
	if cached.is_empty():
		geo.mesh()
	else:
		geo.verts = cached["verts"]
		geo.tris = cached["tris"]
		geo.stats = {"tris": geo.tris.size() / 3, "verts": geo.verts.size(), "cached": true, "ms_total": 0}
	_tick("geo.mesh")
	_skin()
	_tick("_skin")
	geo.build_query()
	_tick("geo.build_query")
	geo.free_grids()
	_tick("geo.free_grids")
	var cols := _fill(cached.get("fill", PackedFloat32Array()))
	if cached.is_empty() and ckey != "":
		_cache_save(ckey, {"verts": geo.verts, "tris": geo.tris, "fill": cols})
	_tick("_fill")
	for ei in geo.n_edges():
		var b := PackedByteArray()
		b.resize(geo.n_rings(ei))
		b.fill(0)
		_busy[ei] = b
	_timber()
	_tick("_timber")
	_rails_all()
	_tick("_rails_all")
	_chamber()
	_tick("_chamber")
	_stope()
	_tick("_stope")
	_dip()
	_tick("_dip")
	_pipes()
	_tick("_pipes")
	_cables()
	_tick("_cables")
	_bolts()
	_tick("_bolts")
	_tunnel_props()
	_tick("_tunnel_props")
	_roof_fall()
	_tick("_roof_fall")
	_hanging_gear()
	_tick("_hanging_gear")
	_lamps()
	_tick("_lamps")
	_decals()
	_tick("_decals")
	spawn_points = geo.spawn
	_boundary()
	_bake_nav(edge)
	# no walkable patch where there's no headroom (the tops of props under their nav caps)
	for reg in [nav, nav_smart]:
		if reg != null and reg.navigation_mesh != null:
			reg.navigation_mesh.filter_walkable_low_height_spans = true
	_report()


var _tick_t := 0
var _ticks: Array = []


func _tick(what: String) -> void:
	var now := Time.get_ticks_usec()
	if _tick_t > 0:
		_ticks.append("%s %.0f" % [what, (now - _tick_t) / 1000.0])
	_tick_t = now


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


## Impact dust (Fx.impact_smoke asks for it; scripts/impact_dust.gd draws it): down here a
## round into the rock, the coal or the floor pulverises it and shakes the settled dust loose,
## a far bigger cloud than the plain smoke elsewhere. Per surface: the cloud's colour (dust),
## the fresh burst's (paler: the finest powder), the heavy dust's (darker), the chips', how much
## of it there is (amount, 1 = rock), how thick (alpha), its lingering haze, coal's glitter, timber's splinters.
## Metal (tubs, rails, pipes) keeps the plain smoke and its sparks.
const DUST := {
	"rock": {"dust": Color(0.5, 0.47, 0.42), "burst": Color(0.66, 0.63, 0.57), "heavy": Color(0.36, 0.33, 0.29),
		"chip": Color(0.3, 0.28, 0.26), "amount": 1.0, "haze": 1.0},
	"dirt": {"dust": Color(0.44, 0.40, 0.34), "burst": Color(0.58, 0.54, 0.47), "heavy": Color(0.34, 0.30, 0.26),
		"chip": Color(0.26, 0.24, 0.21), "amount": 0.85, "haze": 1.0},          # the floor: inches of settled dust
	"coal": {"dust": Color(0.14, 0.135, 0.13), "burst": Color(0.22, 0.21, 0.2), "heavy": Color(0.09, 0.087, 0.085),
		"chip": Color(0.07, 0.07, 0.075), "amount": 1.1, "haze": 1.0, "glint": 1.0},
	"wood": {"dust": Color(0.66, 0.57, 0.43), "burst": Color(0.74, 0.66, 0.53), "heavy": Color(0.55, 0.46, 0.34),
		"chip": Color(0.5, 0.38, 0.24), "amount": 0.5, "alpha": 0.7, "haze": 0.5, "splinter": true},
	"settled": Color(0.55, 0.52, 0.47),      # what a heavy hit shakes off the roof and the timber
	"settled_grit": Color(0.34, 0.32, 0.29),
	"sift": 1.0,
}


func impact_dust() -> Dictionary:
	return DUST


## Walls hide everything past a bend or two.
func _batch_range(_centre: Vector3) -> float:
	return 0.0 if OS.has_environment("GP_MINEVIEWALL") else 36.0


## The roof the Lich may rise to: the chamber's (6.4, under its beams) only well inside it.
func _roof_at(p: Vector3) -> float:
	if geo != null and geo.chamber_plan(0, p.x, p.z) < -1.6 and p.y > -1.0:
		return CH_H
	return 3.4


# ------------------------------------------------------------------ the rock skin

## The skin from the mesher, in 16 m chunks: rock (box-mapped from its own faces, so the texture
## never smears where the projection changes) and floor, each chunk one exact trimesh collider.
func _skin() -> void:
	var verts: PackedVector3Array = geo.verts
	var tris: PackedInt32Array = geo.tris
	var nt := tris.size() / 3
	var chunks := {}
	for t in nt:
		var a := verts[tris[t * 3]]
		var b := verts[tris[t * 3 + 1]]
		var c := verts[tris[t * 3 + 2]]
		var cen := (a + b + c) / 3.0
		var key := Vector2i(floori((cen.x + 56.0) / Geo.CHUNK), floori((cen.z + 56.0) / Geo.CHUNK))
		if not chunks.has(key):
			chunks[key] = [[], []]
		var fn := -(b - a).cross(c - a)      # toward the open side
		var floor_tri := fn.normalized().y > 0.9
		(chunks[key][1 if floor_tri else 0] as Array).append(t)
	# smooth normals per vertex (over the whole skin), toward the open side
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3.ZERO)
	for t in nt:
		var ia := tris[t * 3]
		var ib := tris[t * 3 + 1]
		var ic := tris[t * 3 + 2]
		var fn := -(verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
		nrm[ia] += fn
		nrm[ib] += fn
		nrm[ic] += fn
	for key in chunks:
		var faces := PackedVector3Array()
		var sb: StaticBody3D = null
		if not OS.has_environment("GP_NOTRIMESH"):
			sb = StaticBody3D.new()
			sb.collision_layer = Game.L_WORLD
			sb.collision_mask = 0
			sb.set_meta("surf", "rock")
			nav.add_child(sb)
		for si in 2:
			var lst: Array = chunks[key][si]
			if lst.is_empty():
				continue
			var vmap := {}
			var pv := PackedVector3Array()
			var pn := PackedVector3Array()
			var puv := PackedVector2Array()
			var idx := PackedInt32Array()
			for t in lst:
				var ia := tris[t * 3]
				var ib := tris[t * 3 + 1]
				var ic := tris[t * 3 + 2]
				var fn := -(verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
				# the box projection this face takes (its own, for all three corners)
				var ax := 1
				if si == 0:
					var an := fn.abs()
					ax = 1 if (an.y >= an.x and an.y >= an.z) else (0 if an.x >= an.z else 2)
				for vi in [ia, ib, ic]:
					var k: int = vi * 3 + ax
					if not vmap.has(k):
						vmap[k] = pv.size()
						var q := verts[vi]
						pv.append(q)
						var n := nrm[vi].normalized()
						if si == 1:
							n = fn.normalized()
						pn.append(n)
						puv.append(Vector2(q.x, q.z) if ax == 1 else (Vector2(q.z, -q.y) if ax == 0 else Vector2(q.x, -q.y)))
					idx.append(vmap[k])
				faces.append_array([verts[ia], verts[ib], verts[ic]])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = pv
			arr[Mesh.ARRAY_NORMAL] = pn
			arr[Mesh.ARRAY_TEX_UV] = puv
			arr[Mesh.ARRAY_INDEX] = idx
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.material_override = rock_m if si == 0 else floor_m
			mi.set_meta("nobatch", true)
			mi.visibility_range_end = 0.0 if OS.has_environment("GP_MINEVIEWALL") else 44.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sb != null:
				sb.add_child(mi)
			else:
				deco.add_child(mi)
		if sb != null:
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			cs.shape = sh
			sb.add_child(cs)


## Solid rock behind the skin, so the navmesh never forms on its outside and nothing that gets
## past it goes far: 1.1 m columns, full height where no opening comes near, and where one does,
## a cap from just above the highest the opening can reach. Equal neighbours merge into boxes.
func _fill(known: PackedFloat32Array) -> PackedFloat32Array:
	var S := 1.1
	var n := 98
	var x0 := -53.9
	var key := known
	if key.size() != n * n:
		key = PackedFloat32Array()
		key.resize(n * n)
		for j in n:
			for i in n:
				var cx := x0 + (i + 0.5) * S
				var cz := x0 + (j + 0.5) * S
				key[j * n + i] = _column_top(cx, cz, S * 0.71)
	var used := PackedByteArray()
	used.resize(n * n)
	used.fill(0)
	var count := 0
	for j in n:
		for i in n:
			if used[j * n + i] != 0:
				continue
			var k := key[j * n + i]
			if k >= TOP - 0.3 or k < -50.0:
				# (solid rock with no opening near needs nothing: no skin there, so nothing to stand
				# on and nothing to get through to)
				used[j * n + i] = 1
				continue
			var i1 := i
			while i1 + 1 < n and used[j * n + i1 + 1] == 0 and key[j * n + i1 + 1] == k:
				i1 += 1
			var j1 := j
			var grow := true
			while grow and j1 + 1 < n:
				for ii in range(i, i1 + 1):
					if used[(j1 + 1) * n + ii] != 0 or key[(j1 + 1) * n + ii] != k:
						grow = false
						break
				if grow:
					j1 += 1
			for jj in range(j, j1 + 1):
				for ii in range(i, i1 + 1):
					used[jj * n + ii] = 1
			var y0 := -2.5 if k < -50.0 else k
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3((i1 - i + 1) * S, TOP - y0, (j1 - j + 1) * S)
			cs.shape = bs
			cs.position = Vector3(x0 + (i + i1 + 1) * 0.5 * S, (TOP + y0) * 0.5, x0 + (j + j1 + 1) * 0.5 * S)
			_solids.add_child(cs)
			count += 1
	_fill_count = count
	# the catch slab: anything that falls through the skin lands here (not part of the navmesh)
	var cb := StaticBody3D.new()
	cb.collision_layer = Game.L_WORLD
	var ccs := CollisionShape3D.new()
	var cbs := BoxShape3D.new()
	cbs.size = Vector3(110, 1, 110)
	ccs.shape = cbs
	cb.add_child(ccs)
	deco.add_child(cb)
	cb.position = Vector3(0, -4.5, 0)
	return key


var _fill_count := 0
const CACHE_DIR := "user://"


## The cache key: this map's code (both scripts), the seed and the engine. "" (no cache) if the
## sources can't be read (an export that ships compiled scripts) or GP_NOMINECACHE is set.
func _cache_key() -> String:
	if OS.has_environment("GP_NOMINECACHE"):
		return ""
	var a := FileAccess.get_file_as_string("res://scripts/maps/mine_geo.gd")
	var b := FileAccess.get_file_as_string("res://scripts/maps/mine.gd")
	if a.length() < 1000 or b.length() < 1000:
		return ""
	return (a + b + str(rng.seed) + str(Engine.get_version_info().get("string", ""))).md5_text()


func _cache_load(key: String) -> Dictionary:
	if key == "":
		return {}
	var path := CACHE_DIR + "mine_skin_%s.bin" % key
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	f.close()
	if not (d is Dictionary) or not d.has("verts") or not d.has("tris") or not d.has("fill") or (d["tris"] as PackedInt32Array).size() == 0:
		return {}
	return d


func _cache_save(key: String, d: Dictionary) -> void:
	# one cache file only: drop those of older versions of the map
	var da := DirAccess.open(CACHE_DIR)
	if da != null:
		for fn in da.get_files():
			if fn.begins_with("mine_skin_") and fn.ends_with(".bin"):
				da.remove(fn)
	var f := FileAccess.open(CACHE_DIR + "mine_skin_%s.bin" % key, FileAccess.WRITE)
	if f != null:
		f.store_var(d)
		f.close()


## A column's fill: -99 (full height) where no opening comes within reach, else the y its cap
## starts at (rounded up to 0.25), or TOP for none.
func _column_top(x: float, z: float, half_diag: float) -> float:
	var top := -99.0
	var near := false
	# tunnels (nearest ring of each edge in the bucket), bays and chambers, without noise
	var lst: PackedInt32Array = _bucket(x, z)
	var i := 0
	var margin := half_diag + 0.65
	while i < lst.size():
		var k := lst[i]
		var ix := lst[i + 1]
		if k == 0:
			var d2: float = geo._edge_near(ix, lst[i + 2], x, z)
			var j: int = geo.o_seg
			var u := sqrt(d2)
			var w: float = geo.e_w[ix][j]
			var h: float = geo.e_h[ix][j]
			var fy: float = maxf(geo.e_fy[ix][j], geo.e_fy[ix][mini(j + 1, geo.n_rings(ix) - 1)])
			if u - w * 0.5 < margin:
				near = true
				top = maxf(top, fy + Geo.prof_top(maxf(u - margin, 0.0), w, h) + 0.35)
		elif k == 1:
			var ch: Dictionary = Geo.CHAMBERS[ix]
			var d: float = geo.chamber_plan(ix, x, z)
			if d < margin:
				near = true
				top = maxf(top, (ch["c"] as Vector3).y + float(ch["roof"]) + 0.35)
		elif k == 2:
			var b: Array = geo.bays[ix]
			var c: Vector3 = b[0]
			var dv: Vector3 = b[1]
			var t := clampf((x - c.x) * dv.x + (z - c.z) * dv.z, -float(b[2]), float(b[2]))
			var u2 := Vector2(x - c.x - dv.x * t, z - c.z - dv.z * t).length()
			if u2 - float(b[3]) < margin:
				near = true
				top = maxf(top, c.y + Geo.prof_top(maxf(u2 - margin, 0.0), float(b[3]) * 2.0, float(b[4])) + 0.35)
		i += 3
	if not near:
		return -99.0
	return minf(ceilf((top + 0.05) * 2.0) / 2.0, TOP)


func _bucket(x: float, z: float) -> PackedInt32Array:
	var bx := int((x - Geo.GX0) / Geo.BK)
	var bz := int((z - Geo.GZ0) / Geo.BK)
	if bx < 0 or bz < 0 or bx >= Geo.NB or bz >= Geo.NB:
		return PackedInt32Array()
	return geo._bk[bz * Geo.NB + bx]


# ------------------------------------------------------------------ frames and surface queries
# The tunnel frame at ring i of edge ei: X across (r), Y up, -Z along (th); origin on the floor
# on the centreline. Walls, floor and roof are found by rays on the skin itself.

func _basis(ei: int, i: int) -> Basis:
	var th: Vector3 = geo.ring_th(ei, i)
	return Basis(Vector3(-th.z, 0, th.x), Vector3.UP, -th)


func _wall(o: Vector3, dir: Vector3, maxd: float = 4.5) -> float:
	return geo.dist(o, dir, maxd)


func _floor_y(p: Vector3) -> float:
	var f: float = geo.ray(_open_above(p + Vector3(0, 0.7, 0), p.y - 0.6), p - Vector3(0, 1.5, 0))
	if f < 0.0:
		return p.y
	return geo.hit_p.y


## Start a downward ray in the open: where the rock overhangs (a wall leaning in), come down
## out of it first, so the ray finds the floor and not the overhang's underside.
func _open_above(a: Vector3, lowest: float) -> Vector3:
	while a.y > lowest and geo.sdf(a) > -0.01:
		a.y -= 0.1
	return a


func _floor_n(p: Vector3) -> Vector3:
	var f: float = geo.ray(_open_above(p + Vector3(0, 0.7, 0), p.y - 0.6), p - Vector3(0, 1.5, 0))
	if f < 0.0:
		return Vector3.UP
	return geo.hit_n


## The rock's height above p (absolute y), or p.y + 9 if none.
func _roof_y(p: Vector3) -> float:
	var f: float = geo.ray(p, p + Vector3(0, 9.0, 0))
	if f < 0.0:
		return p.y + 9.0
	return geo.hit_p.y


func _slope(ei: int, i: int) -> float:
	var n: int = geo.n_rings(ei)
	var a := maxi(i - 2, 0)
	var b := mini(i + 2, n - 1)
	if b == a:
		return 0.0
	return (float(geo.e_fy[ei][b]) - float(geo.e_fy[ei][a])) / ((b - a) * Geo.STEP)


func _near_junction(p: Vector3, r: float) -> bool:
	for nd in Geo.NODES:
		if str(nd).begins_with("J") and Vector2(p.x, p.z).distance_to(Vector2(Geo.NODES[nd].x, Geo.NODES[nd].z)) < r:
			return true
	return false


func _near_bay(p: Vector3, extra: float) -> bool:
	for b in geo.bays:
		if Vector2(p.x, p.z).distance_to(Vector2((b[0] as Vector3).x, (b[0] as Vector3).z)) < float(b[3]) + float(b[2]) + extra:
			return true
	return false


func _in_chamber(p: Vector3, margin: float) -> bool:
	for ci in Geo.CHAMBERS.size():
		if geo.chamber_plan(ci, p.x, p.z) < margin:
			return true
	return false


# ------------------------------------------------------------------ placing and logging

## Log a placed thing for the alignment check. xf: its box's centre and orientation; half: half extents.
## o: "c" contacts ([type, point, ...]), "yaw" [local axis, "r"/"th"/Vector3, tol deg],
## "up" [local axis, tol deg], "embed" (how far it may sit in rock), "anchor" (an open point),
## "free" (no rock check), "solid" (blocks the walk lane).
func _rec(kind: String, xf: Transform3D, half: Vector3, o: Dictionary = {}) -> int:
	if not _chk_on:
		return -1
	o["kind"] = kind
	o["xf"] = xf
	o["half"] = half
	deco_log.append(o)
	return deco_log.size() - 1


## A box with a full transform (centre + basis); optionally colliding (a StaticBody under nav).
func _bx(parent: Node, size: Vector3, xf: Transform3D, m: Material, collide: bool = false) -> Node3D:
	var n := box(parent, size, xf.origin, m, 0.0, collide)
	n.basis = xf.basis
	return n


## An invisible solid box (for props built from loose meshes). One too high to step onto also
## gets a nav cap: nothing stands on it, so the navmesh grows no island on its top.
## surf: what a bullet hitting it throws up (Fx.SMOKE_TINT key; "" = the mine's rock).
func _solid_xf(size: Vector3, xf: Transform3D, surf: String = "") -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = xf
	if surf == "":
		_solids.add_child(cs)
	else:
		if not _surf_solids.has(surf):
			var sb := StaticBody3D.new()
			sb.name = "MineSolids_" + surf
			sb.collision_layer = Game.L_WORLD
			sb.collision_mask = 0
			sb.set_meta("surf", surf)
			nav.add_child(sb)
			_surf_solids[surf] = sb
		(_surf_solids[surf] as Node).add_child(cs)
	if size.y > 0.45:
		_navcap(size, xf)


## A nav cap over a prop: a box on the nav-wall layer only (the navmesh bake sees it, nothing
## else collides with it), turned 45 degrees about the prop's long axis so its own faces are too
## steep to stand on, its lowest edge 0.3 m over the prop's top. Under it the prop's top has no
## headroom, so the navmesh grows no island up there.
func _navcap(size: Vector3, xf: Transform3D) -> void:
	if _caps == null:
		_caps = StaticBody3D.new()
		_caps.name = "MineNavCaps"
		_caps.collision_layer = Game.L_NAVWALL
		_caps.collision_mask = 0
		nav.add_child(_caps)
	var top := -99.0
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				top = maxf(top, (xf * (size * Vector3(sx, sy, sz))).y)
	# the footprint's long axis (horizontal), and its width across
	var hx := xf.basis.x.slide(Vector3.UP)
	var hz := xf.basis.z.slide(Vector3.UP)
	var lx := size.x * hx.length() + size.y * xf.basis.y.slide(Vector3.UP).length()
	var lz := size.z * hz.length() + size.y * xf.basis.y.slide(Vector3.UP).length()
	hx = hx.normalized() if hx.length() > 0.1 else Vector3.RIGHT
	var long_ax := hx
	var L := maxf(lx, lz)
	var W := minf(lx, lz)
	if lz > lx:
		long_ax = hx.cross(Vector3.UP).normalized()
	var a := W + 0.2
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(L + 0.2, a, a)
	cs.shape = bs
	var b0 := Basis(long_ax, Vector3.UP, long_ax.cross(Vector3.UP).normalized())
	cs.transform = Transform3D(b0.rotated(long_ax, PI * 0.25), (xf.origin * Vector3(1, 0, 1)) + Vector3(0, top + 0.3 + a * 0.7071, 0))
	_caps.add_child(cs)


var _caps: StaticBody3D = null


## A cylinder along an axis.
func _cyl_ax(parent: Node, r: float, a: Vector3, b: Vector3, m: Material, segs: int = 6) -> Node3D:
	var c := cyl(parent, r, a.distance_to(b), (a + b) * 0.5, m, false, segs)
	var y := (b - a).normalized()
	var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	c.basis = Basis(x, y, x.cross(y).normalized())
	return c


## A box from a to b (its long axis), with the given cross-section and an "up" hint.
func _beam(parent: Node, a: Vector3, b: Vector3, wd: float, ht: float, up: Vector3, m: Material, collide: bool = false) -> Transform3D:
	var z := (b - a).normalized()
	var y := (up - z * up.dot(z)).normalized()
	var x := y.cross(z).normalized()
	var xf := Transform3D(Basis(x, y, z), (a + b) * 0.5)
	_bx(parent, Vector3(wd, ht, a.distance_to(b)), xf, m, collide)
	return xf


## A yaw (tried in 30 degree steps from `yaw`) at which a thing lying on the floor at base fits:
## its footprint (half extents in its yawed frame, centred at centre_off) clear of the rock by
## 5 cm and on flat floor. NAN if none.
func _fit_yaw(base: Vector3, yaw: float, half: Vector3, centre_off: Vector3) -> float:
	for k in 12:
		var yw := yaw + k * PI / 6.0
		var b := Basis(Vector3.UP, yw)
		var c := base + b * centre_off + Vector3(0, 0.04, 0)
		var ok: bool = geo.sdf(c) < -0.05
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				if not ok:
					break
				var q: Vector3 = c + b * Vector3(sx * (half.x + 0.05), 0, sz * (half.z + 0.05))
				if geo.ray(c, q) >= 0.0 or absf(_floor_y(q + Vector3(0, 0.3, 0)) - base.y) > 0.008:
					ok = false
		if ok:
			return yw
	return NAN


## Is a box (centre transform, half extents) clear of the rock by `m`? Rays from its centre to
## its corners, edge midpoints and face centres, and from an open point to its centre.
func _box_clear(xf: Transform3D, half: Vector3, m: float) -> bool:
	var ctr := xf.origin
	if _anchor(ctr) == Vector3.INF:
		return false
	for sx in [-1.0, 0.0, 1.0]:
		for sy in [-1.0, 0.0, 1.0]:
			for sz in [-1.0, 0.0, 1.0]:
				if sx == 0.0 and sy == 0.0 and sz == 0.0:
					continue
				var lp := Vector3(sx * (half.x + m), sy * (half.y + m), sz * (half.z + m))
				if geo.ray(ctr, xf * lp) >= 0.0:
					return false
	return true


func _mark(ei: int, i0: int, i1: int) -> void:
	var b: PackedByteArray = _busy[ei]
	for i in range(maxi(i0, 0), mini(i1, b.size() - 1) + 1):
		b[i] = 1
	_busy[ei] = b


func _free(ei: int, i0: int, i1: int) -> bool:
	var b: PackedByteArray = _busy[ei]
	for i in range(maxi(i0, 0), mini(i1, b.size() - 1) + 1):
		if b[i] != 0:
			return false
	return true


# ------------------------------------------------------------------ timber

## Which rings of an edge are timbered: the haulage roads and the drifts all along, the
## travelling roads in runs, the headings for their first half, the airways not at all (bolted).
func _timbered(ei: int) -> PackedByteArray:
	var n: int = geo.n_rings(ei)
	var out := PackedByteArray()
	out.resize(n)
	out.fill(0)
	var t: String = geo.e_type[ei]
	var s0: float = geo.e_s0[ei]
	var s1: float = geo.e_s1[ei]
	var runs: Array = []
	if t == "H" or t == "R":
		runs.append([s0, s1])
	elif t == "F":
		runs.append([s0, s0 + (s1 - s0) * 0.55])
	elif t == "T":
		var s := s0
		var on := rng.randf() < 0.75
		while s < s1:
			var L := rng.randf_range(8.0, 22.0) if on else rng.randf_range(4.0, 11.0)
			if on:
				runs.append([s, s + L])
			s += L
			on = not on
	for r in runs:
		for i in range(maxi(0, int(float(r[0]) / Geo.STEP)), mini(n, int(float(r[1]) / Geo.STEP) + 1)):
			out[i] = 1
	for i in n:
		var p: Vector3 = geo.ring_o(ei, i)
		if geo.e_inch[ei][i] != 0 or _in_chamber(p, 1.0) or _near_junction(p, 3.2) or _near_bay(p, 0.6):
			out[i] = 0
	return out


func _timber() -> void:
	for ei in geo.n_edges():
		var lst: Array = []
		sets.append(lst)
		var tm := _timbered(ei)
		var n: int = geo.n_rings(ei)
		var s := 0.6
		while s < (n - 1) * Geo.STEP:
			var i := int(roundf(s / Geo.STEP))
			if i < n and tm[i] != 0 and tm[maxi(i - 1, 0)] != 0 and tm[mini(i + 1, n - 1)] != 0:
				var st := _timber_set(ei, i)
				if not st.is_empty():
					lst.append(st)
					s += rng.randf_range(2.6, 3.3)
					continue
			s += Geo.STEP
		# lagging between neighbouring sets
		for k in range(1, lst.size()):
			_lagging(ei, lst[k - 1], lst[k])


## A timber set square to the tunnel at ring i: two plumb posts on footings, each 6 cm off the
## rock at its tightest, and a cap across them whose top meets the lowest point of the roof over
## it. Wedges fill gaps between cap and roof. {} if the roof is too low for one here.
func _timber_set(ei: int, i: int) -> Dictionary:
	var o: Vector3 = geo.ring_o(ei, i)
	var bs := _basis(ei, i)
	var r := bs.x
	var th := -bs.z
	var sl := _slope(ei, i)
	# the tightest wall each side, at the post's height range and over its depth
	var wl := 9.0
	var wr := 9.0
	for v in [0.06, 0.15, 0.8, 1.6, 2.2]:
		for d in [-0.13, 0.0, 0.13]:
			var org: Vector3 = o + th * d + Vector3(0, v + sl * d, 0)
			var lim := 0.17 if v > 0.1 else 0.19
			wr = minf(wr, _wall(org, r) - lim)
			wl = minf(wl, _wall(org, -r) - lim)
	# and the footings wholly on the flat floor (not on the foot of the wall)
	var ur := _flat_limit(o, r, th, wr, sl)
	var ul := _flat_limit(o, -r, th, wl, sl)
	var cap_y := 0.0
	var ok := false
	var samp: Array = []
	var why := "start"
	for it in 10:
		if ur < 0.92 or ul < 0.92:
			_set_fail[why] = int(_set_fail.get(why, 0)) + 1
			return {}
		var ure0 := ur + 0.13
		var ule0 := ul + 0.13
		# the cap's top: the lowest rock over its span (every 0.2 m and its ends, at three depths)
		var lo := 99.0
		samp = []
		var u := -ule0
		while true:
			for d in [-0.12, 0.0, 0.12]:
				var ry := _roof_y(o + r * u + th * d + Vector3(0, 1.6 + sl * d, 0))
				samp.append(Vector3(u, d, ry))
				lo = minf(lo, ry)
			if u >= ure0:
				break
			u = minf(u + 0.1, ure0)
		cap_y = lo
		var bot := cap_y - 0.26
		if bot - o.y < 2.40:
			why = "low"
			ur -= 0.08
			ul -= 0.08
			continue
		# the cap's ends (and the posts' heads) must clear the rock at the cap's height
		var clear := true
		for d in [-0.13, 0.0, 0.13]:
			for vv in [bot + 0.02, bot + 0.13, cap_y - 0.07]:
				var org2: Vector3 = o + th * d + Vector3(0, vv - o.y, 0)
				if _wall(org2, r) < ure0 + 0.02 or _wall(org2, -r) < ule0 + 0.02:
					clear = false
		if not clear:
			why = "ends"
			ur -= 0.08
			ul -= 0.08
			continue
		ok = true
		break
	if not ok:
		_set_fail["iters"] = int(_set_fail.get("iters", 0)) + 1
		return {}
	var ure := ur + 0.13
	var ule := ul + 0.13
	# a cracked cap only where both its ends bear on the roof (the halves pivot on them)
	var crack := rng.randf() < 0.16
	if crack:
		var el := 99.0
		var er := 99.0
		for sm in samp:
			var smv: Vector3 = sm
			if smv.x <= -ule + 0.15:
				el = minf(el, smv.z)
			if smv.x >= ure - 0.15:
				er = minf(er, smv.z)
		crack = el <= cap_y + 0.012 and er <= cap_y + 0.012
	var L := ure + ule
	var mid := (ure - ule) * 0.5
	var cap_ids: Array = []
	var cap_xf: Transform3D
	var sag := 0.08
	if not crack:
		cap_xf = Transform3D(bs, o + r * mid + Vector3(0, cap_y - 0.13 - o.y, 0))
		_bx(deco, Vector3(L, 0.26, 0.26), cap_xf, wood_m)
		var tops: Array = []
		for sm in samp:
			var smv: Vector3 = sm
			tops.append(o + r * smv.x + th * smv.y + Vector3(0, cap_y - o.y, 0))
		cap_ids.append(_rec("cap", cap_xf, Vector3(L, 0.26, 0.26) * 0.5, {"c": [["rooftop", tops]], "yaw": [Vector3.RIGHT, "r", 3.0], "up": [Vector3.UP, 3.0], "edges": [ei]}))
	else:
		# cracked: two halves hinged at the posts, the break sagging in the middle; the ends keep the roof
		for side in [-1.0, 1.0]:
			var e_u := ure if side > 0 else -ule
			var top_end := o + r * e_u + Vector3(0, cap_y - o.y, 0)
			var top_mid := o + r * mid + Vector3(0, cap_y - sag - o.y, 0)
			var ax := (top_mid - top_end).normalized()
			var up := (Vector3.UP - ax * Vector3.UP.dot(ax)).normalized()
			var c := (top_end + top_mid) * 0.5 - up * 0.13
			var xax: Vector3 = ax * (-side)
			var hb := Basis(xax, up, xax.cross(up).normalized())
			var hxf := Transform3D(hb, c)
			var hl := top_end.distance_to(top_mid)
			_bx(deco, Vector3(hl, 0.26, 0.26), hxf, wood_m)
			var tops2: Array = []
			for sm in samp:
				var smv: Vector3 = sm
				if absf(smv.x - e_u) <= 0.15:
					var drop := sag * absf(smv.x - e_u) / maxf(absf(mid - e_u), 0.01)
					tops2.append(o + r * smv.x + th * smv.y + Vector3(0, cap_y - drop - o.y, 0))
			cap_ids.append(_rec("cap_cracked", hxf, Vector3(hl, 0.26, 0.26) * 0.5, {"c": [["rooftop", tops2]], "yaw": [Vector3.RIGHT, "r", 3.0], "up": [Vector3.UP, 6.5], "edges": [ei]}))
			if side < 0:
				cap_xf = hxf
	# posts, footings
	var post_ids: Array = []
	var post_xfs: Array = []
	var lean := rng.randf_range(-0.026, 0.026)
	for side in [-1.0, 1.0]:
		var up_ := ur if side > 0 else ul
		var foot: Vector3 = o + r * (side * up_)
		var fy := _floor_y(foot + Vector3(0, 0.3, 0))
		var fsl := sl
		if absf(sl) > 0.001:
			fsl = (_floor_y(foot + th * 0.15 + Vector3(0, 0.3, 0)) - _floor_y(foot - th * 0.15 + Vector3(0, 0.3, 0))) / 0.3
		var fb := Basis(r, Vector3.UP, -th).rotated(r, atan(fsl)) if absf(fsl) > 0.001 else bs
		var fxf := Transform3D(fb, Vector3(foot.x, fy, foot.z) + fb.y * 0.06)
		_bx(deco, Vector3(0.30, 0.12, 0.30), fxf, dark_wood_m)
		var fc: Array = []
		for cx in [-0.15, 0.15]:
			for cz in [-0.15, 0.15]:
				fc.append(["floor", fxf * Vector3(cx, -0.06, cz)])
		var fid := _rec("footing", fxf, Vector3(0.15, 0.06, 0.15), {"c": fc})
		var base := fxf * Vector3(0, 0.06, 0)
		var cap_bot := cap_y - 0.26
		if crack:
			var e_u2 := ure if side > 0 else -ule
			cap_bot -= sag * absf(side * up_ - e_u2) / maxf(absf(mid - e_u2), 0.01)
		var lp: float = lean * side
		var span := cap_bot - base.y
		var plen := span / cos(lp)
		var pb := bs.rotated(th, lp)
		var pxf := Transform3D(pb, base + pb.y * (plen * 0.5))
		# (posts collide, but stay out of the navmesh bake: a pair of them only 1.6 m apart pinched
		# the eroded navmesh shut at a mouth; the walk lane between them is checked instead)
		_bx(deco, Vector3(0.22, plen, 0.22), pxf, wood_m, true)
		post_xfs.append(pxf)
		post_ids.append(_rec("post", pxf, Vector3(0.11, plen * 0.5, 0.11), {"c": [["sup", pxf * Vector3(0, plen * 0.5, 0), cap_ids[0] if side < 0 else cap_ids[cap_ids.size() - 1]], ["sup", base, fid]],
			"yaw": [Vector3.RIGHT, "r", 3.0], "up": [Vector3.UP, 3.0 + rad_to_deg(absf(lp))], "solid": true, "edges": [ei]}))
	# wedges where the roof stands off the cap
	if not crack:
		for wu in [-0.6, 0.6]:
			var wc: Vector3 = o + r * (mid + wu) + Vector3(0, cap_y - o.y, 0)
			var lo2 := 99.0
			for du in [-0.07, 0.0, 0.07]:
				for d in [-0.1, 0.0, 0.1]:
					lo2 = minf(lo2, _roof_y(wc + r * du + th * d - Vector3(0, 0.05, 0)))
			var gap := lo2 - cap_y
			if gap > 0.06 and gap < 0.5:
				var wxf := Transform3D(bs, wc + Vector3(0, gap * 0.5, 0))
				_bx(deco, Vector3(0.14, gap, 0.2), wxf, dark_wood_m)
				var wt: Array = []
				for du in [-0.07, 0.07]:
					for d in [-0.1, 0.1]:
						wt.append(wc + r * du + th * d + Vector3(0, gap, 0))
				_rec("wedge", wxf, Vector3(0.07, gap * 0.5, 0.1), {"c": [["rooftop", wt], ["sup", wc, cap_ids[0]]], "yaw": [Vector3.RIGHT, "r", 3.0], "edges": [ei]})
	_mark(ei, i - 1, i + 1)
	amb_spots.get_or_add("creak", []).append(o + Vector3(0, 2.4, 0))
	return {"i": i, "ul": ul, "ur": ur, "cap": cap_y, "crack": crack, "cap_id": cap_ids[0], "cap_ids": cap_ids, "mid": mid, "o": o, "r": r, "th": th,
		"post_l": post_ids[0], "post_r": post_ids[1], "post_xf_l": post_xfs[0], "post_xf_r": post_xfs[1]}


## The furthest out (<= u) a post's footing can stand on ring origin o's side `r` with all of it on flat floor.
func _flat_limit(o: Vector3, r: Vector3, th: Vector3, u: float, sl: float) -> float:
	while u > 0.7:
		var ok := true
		var f0 := _floor_y(o + r * u + Vector3(0, 0.3, 0))
		for e in [-0.18, 0.18]:
			for d in [-0.18, 0.18]:
				var q: Vector3 = o + r * (u + e) + th * d
				if absf(_floor_y(q + Vector3(0, 0.25, 0)) - (f0 + sl * d)) > 0.006:
					ok = false
		if ok:
			return u
		u -= 0.04
	return u


## Boards over the caps from one set to the next (straight, resting on both); any that would
## touch the rock between them is left out, as boards go missing in old lagging.
func _lagging(ei: int, a: Dictionary, b: Dictionary) -> void:
	if a["crack"] or b["crack"]:
		return
	var oa: Vector3 = a["o"]
	var ob: Vector3 = b["o"]
	if oa.distance_to(ob) > 3.6:
		return
	var umax := minf(minf(a["ul"], a["ur"]), minf(b["ul"], b["ur"]))
	# the boards run parallel to the chord between the two sets' centres (on a curve the caps are
	# turned to each other: boards joining the same offsets on both would fan out across the tunnel)
	var ra: Vector3 = a["r"]
	var rb: Vector3 = b["r"]
	var ma: Vector3 = oa + ra * float(a["mid"])
	var mb: Vector3 = ob + rb * float(b["mid"])
	var d := Vector3(mb.x - ma.x, 0, mb.z - ma.z).normalized()
	var rc := Vector3(-d.z, 0, d.x)
	if rc.dot(ra) < 0.0:
		rc = -rc
	var mm := (ma + mb) * 0.5
	for k in [-0.85, -0.3, 0.3, 0.85]:
		var u: float = k * umax
		var m0 := mm + rc * u
		# where the board's line crosses each cap (in plan)
		var da := ra.x * d.z - ra.z * d.x
		var db := rb.x * d.z - rb.z * d.x
		if absf(da) < 0.2 or absf(db) < 0.2:
			continue
		var sa := ((m0.x - ma.x) * d.z - (m0.z - ma.z) * d.x) / da
		var sb := ((m0.x - mb.x) * d.z - (m0.z - mb.z) * d.x) / db
		if absf(sa) > umax * 0.95 or absf(sb) > umax * 0.95:
			continue
		var pa: Vector3 = ma + ra * sa + Vector3(0, float(a["cap"]) - oa.y, 0)
		var pb: Vector3 = mb + rb * sb + Vector3(0, float(b["cap"]) - ob.y, 0)
		var dir := (pb - pa).normalized()
		var e0 := pa - dir * 0.13
		var e1 := pb + dir * 0.13
		var y := (Vector3.UP - dir * Vector3.UP.dot(dir)).normalized()
		var x := y.cross(dir).normalized()
		var clear := true
		var L := e0.distance_to(e1)
		var q := 0.0
		while q <= L:
			var c := e0 + dir * q + y * 0.05
			for sx in [-0.11, 0.11]:
				if _roof_y(c + x * sx - Vector3(0, 0.05, 0)) < c.y + x.y * sx + 0.003:
					clear = false
			q += 0.25
		if not clear:
			continue
		# where the board crosses the other cap's top it rests on its edge: lift to the higher cap
		var xf := Transform3D(Basis(x, y, dir), (e0 + e1) * 0.5 + y * 0.025)
		_bx(deco, Vector3(0.22, 0.05, L), xf, dark_wood_m)
		_rec("lagging", xf, Vector3(0.11, 0.025, L * 0.5), {"c": [["sup", pa, a["cap_id"]], ["sup", pb, b["cap_id"]]], "free": false})


# ------------------------------------------------------------------ rails and carts

var _lines: Array = []       # rail lines: {pts: PackedVector3Array (track centre on the floor), r: PackedVector3Array, wood}


func _rails_all() -> void:
	var ids := {}
	for ei in geo.n_edges():
		ids[str(geo.e_a[ei]) + "-" + str(geo.e_b[ei])] = ei
	# the main line: in from the west haulage, across the chamber, out along the east haulage
	var w_ei: int = ids["M2-J9"]
	var e_ei: int = ids["M1-J1"]
	var west := _track_pts(w_ei, 0.5, 0.0, geo.e_s1[w_ei] - 3.6)
	var east := _track_pts(e_ei, -0.5, 0.0, geo.e_s1[e_ei] - 3.6)
	var pts := PackedVector3Array()
	var rr := PackedVector3Array()
	for k in range(west[0].size() - 1, -1, -1):
		pts.append(west[0][k])
		rr.append(-(west[1][k] as Vector3))
	# across the chamber, straight
	var a: Vector3 = pts[pts.size() - 1]
	var b: Vector3 = east[0][0]
	var steps := int(a.distance_to(b) / Geo.STEP)
	var dirc := (b - a).normalized()
	for k in range(1, steps):
		pts.append(a.lerp(b, float(k) / steps))
		rr.append(Vector3(-dirc.z, 0, dirc.x))
	for k in east[0].size():
		pts.append(east[0][k])
		rr.append(east[1][k])
	_line(pts, rr, false, [w_ei, e_ei])
	var j: int = ids["J1-J2"]
	var t2 := _track_pts(j, -0.5, geo.e_s0[j] + 3.6, geo.e_s1[j] - 3.6)
	_line(t2[0], t2[1], false, [j])
	var d1: int = ids["J2-D1"]
	var t3 := _track_pts(d1, -0.45, geo.e_s0[d1] + 3.6, geo.e_len[d1] - 2.6)
	_line(t3[0], t3[1], false, [d1])
	var rp: int = ids["J9-S3n"]
	var t4 := _track_pts(rp, 0.0, geo.e_s0[rp] + 3.6, geo.e_s1[rp] - 0.5)
	_line(t4[0], t4[1], true, [rp])
	# carts on the main line in the chamber, and one up the east road
	var main: Dictionary = _lines[0]
	for cx in [-7.5, -3.6, 8.6]:
		_cart_on(main, _line_s_at_x(main, cx), cx > 0.0 or cx < -5.0)
	var l2: Dictionary = _lines[1]
	var s2 := _cart_spot(l2, float(l2["len"]) * 0.45)
	if s2 >= 0.0:
		_cart_on(l2, s2, true)



## Track centre points along an edge (on the floor), from s0 to s1: offset u across where there's
## room (sleeper ends 5 cm off the rock), easing over gently where there isn't; it stops where the
## tunnel is too tight for the track.
func _track_pts(ei: int, u: float, s0: float, s1: float) -> Array:
	var pts := PackedVector3Array()
	var rr := PackedVector3Array()
	var ia := maxi(0, int(ceilf(s0 / Geo.STEP)))
	var ib := mini(geo.n_rings(ei) - 1, int(s1 / Geo.STEP))
	var lo := PackedFloat32Array()
	var hi := PackedFloat32Array()
	for i in range(ia, ib + 1):
		var o: Vector3 = geo.ring_o(ei, i)
		var r: Vector3 = geo.ring_r(ei, i)
		var th: Vector3 = geo.ring_th(ei, i)
		var rl := 9.0
		var rrt := 9.0
		var sl := _slope(ei, i)
		for v in [0.03, 0.12, 0.25]:
			for d in [-0.35, 0.0, 0.35]:
				var org: Vector3 = o + th * d + Vector3(0, v + sl * d, 0)
				rrt = minf(rrt, _wall(org, r))
				rl = minf(rl, _wall(org, -r))
		lo.append(-(rl - 0.64))
		hi.append(rrt - 0.64)
	var uu := PackedFloat32Array()
	for k in lo.size():
		uu.append(clampf(u, lo[k], hi[k]))
	for pass_i in 3:
		for k in range(1, uu.size()):
			uu[k] = clampf(clampf(uu[k], uu[k - 1] - 0.015, uu[k - 1] + 0.015), lo[k], hi[k])
		for k in range(uu.size() - 2, -1, -1):
			uu[k] = clampf(clampf(uu[k], uu[k + 1] - 0.015, uu[k + 1] + 0.015), lo[k], hi[k])
	for k in uu.size():
		if lo[k] > hi[k]:
			break       # too tight for the track: it ends here
		var i := ia + k
		var r: Vector3 = geo.ring_r(ei, i)
		pts.append(geo.ring_o(ei, i) + r * uu[k])
		rr.append(r)
		_mark(ei, i, i)
	return [pts, rr]


## A rail line: two rails swept along the track (iron, or the old square timber), sleepers
## under them on the floor, a stop block at each end.
func _line(pts: PackedVector3Array, rr: PackedVector3Array, wooden: bool, edges: Array) -> void:
	if pts.size() < 3:
		return
	# the floor under the track centre (the floor is level across a tunnel)
	for k in pts.size():
		pts[k].y = _floor_y(pts[k] + Vector3(0, 0.3, 0))
	var arc := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		arc.append(arc[k - 1] + pts[k].distance_to(pts[k - 1]))
	var L := arc[arc.size() - 1]
	var tt := PackedVector3Array()
	for k in pts.size():
		tt.append((pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized())
	var ln := {"pts": pts, "r": rr, "arc": arc, "len": L, "wood": wooden, "tt": tt}
	_lines.append(ln)
	var rw := 0.13 if wooden else 0.06
	var rh := 0.11 if wooden else 0.08
	var mat := wood_m if wooden else iron_m
	for side in [-0.38, 0.38]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(pts.size() - 1):
			var c0: Vector3 = pts[k] + rr[k] * side
			var c1: Vector3 = pts[k + 1] + rr[k + 1] * side
			var x0 := rr[k] * (rw * 0.5)
			var x1 := rr[k + 1] * (rw * 0.5)
			var y0 := Vector3(0, 0.09, 0)
			var y1 := Vector3(0, 0.09 + rh, 0)
			# top, outer and inner faces
			_quad(st, c0 - x0 + y1, c1 - x1 + y1, c1 + x1 + y1, c0 + x0 + y1, Vector3.UP)
			_quad(st, c0 + x0 + y1, c1 + x1 + y1, c1 + x1 + y0, c0 + x0 + y0, rr[k])
			_quad(st, c0 - x0 + y0, c1 - x1 + y0, c1 - x1 + y1, c0 - x0 + y1, -rr[k])
			if k % 4 == 0:
				var dd: Vector3 = (c1 - c0)
				var bb := Basis(rr[k], Vector3.UP, -dd.normalized())
				var xf := Transform3D(bb, (c0 + c1) * 0.5 + Vector3(0, 0.09 + rh * 0.5, 0))
				_rec("rail", xf, Vector3(rw * 0.5, rh * 0.5, dd.length() * 0.5), {"c": [["floor", c0 + Vector3(0, 0.09, 0), 0.09], ["floor", c1 + Vector3(0, 0.09, 0), 0.09]],
					"yaw": [Vector3.BACK, "th" if not _in_chamber(c0, -1.0) else Vector3.ZERO, 4.0], "edges": edges})
		var mi := MeshInstance3D.new()
		st.generate_normals()
		mi.mesh = st.commit()
		mi.material_override = mat
		deco.add_child(mi)
	# sleepers
	var sp := 0.55 if wooden else 0.7
	var s := 0.3
	while s < L - 0.2:
		var f := _line_at(ln, s)
		var c: Vector3 = f[0]
		var th: Vector3 = f[1]
		var r: Vector3 = f[2]
		if not wooden or rng.randf() > 0.15:      # on the old track a few have rotted away
			var jit := rng.randf_range(-1.5, 1.5) * (2.5 if wooden else 1.0)
			var pitch := atan2(th.y, Vector2(th.x, th.z).length())
			var thh := Vector3(th.x, 0, th.z).normalized()
			var bb := Basis(Vector3(-thh.z, 0, thh.x), Vector3.UP, -thh).rotated(Vector3.UP, deg_to_rad(jit))
			bb = bb.rotated(bb.x, pitch)
			var fy := _floor_y(c + Vector3(0, 0.3, 0))
			var xf := Transform3D(bb, Vector3(c.x, fy, c.z) + bb.y * 0.045)
			_bx(deco, Vector3(1.15, 0.09, 0.2), xf, dark_wood_m)
			var fc: Array = []
			for cx in [-0.575, 0.575]:
				for cz in [-0.1, 0.1]:
					fc.append(["floor", xf * Vector3(cx, -0.045, cz)])
			_rec("sleeper", xf, Vector3(0.575, 0.045, 0.1), {"c": fc, "yaw": [Vector3.RIGHT, "r" if not _in_chamber(c, -1.0) else Vector3.ZERO, 3.5 + absf(jit)], "edges": edges})
		s += sp
	# stop blocks
	for end in [0.25, L - 0.25]:
		var f2 := _line_at(ln, end)
		var c2: Vector3 = f2[0]
		var th2: Vector3 = f2[1]
		var thh2 := Vector3(th2.x, 0, th2.z).normalized()
		var bb2 := Basis(Vector3(-thh2.z, 0, thh2.x), Vector3.UP, -thh2)
		var xf2 := Transform3D(bb2, Vector3(c2.x, _floor_y(c2 + Vector3(0, 0.3, 0)) + 0.09 + 0.11, c2.z))
		_bx(deco, Vector3(1.0, 0.22, 0.24), xf2, wood_m)
		_rec("stop_block", xf2, Vector3(0.5, 0.11, 0.12), {"c": [["floor", xf2 * Vector3(0, -0.11, 0), 0.09]], "yaw": [Vector3.RIGHT, "r" if not _in_chamber(c2, -1.0) else Vector3.ZERO, 4.0]})


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, _n: Vector3) -> void:
	# clockwise seen from outside (Godot's front face)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


## [point on the floor at the track centre, tangent (with slope), across] at arc length s.
func _line_at(ln: Dictionary, s: float) -> Array:
	var arc: PackedFloat32Array = ln["arc"]
	var pts: PackedVector3Array = ln["pts"]
	var rr: PackedVector3Array = ln["r"]
	s = clampf(s, 0.0, arc[arc.size() - 1])
	var k := arc.bsearch(s) - 1
	k = clampi(k, 0, pts.size() - 2)
	var f := (s - arc[k]) / maxf(arc[k + 1] - arc[k], 1e-6)
	var p := pts[k].lerp(pts[k + 1], f)
	var tt: PackedVector3Array = ln["tt"]
	var th := tt[k].lerp(tt[k + 1], f).normalized()
	return [p, th, rr[k].lerp(rr[k + 1], f).normalized()]


func _line_s_at_x(ln: Dictionary, x: float) -> float:
	var pts: PackedVector3Array = ln["pts"]
	var arc: PackedFloat32Array = ln["arc"]
	var best := 0.0
	var bd := 1e9
	for k in pts.size():
		var d := absf(pts[k].x - x) + absf(pts[k].z + 3.7) * 0.2
		if d < bd:
			bd = d
			best = arc[k]
	return best


## The nearest arc length to `want` where a tub leaves a 1.35 m lane beside it (past the posts too).
func _cart_spot(ln: Dictionary, want: float) -> float:
	var L: float = ln["len"]
	for k in 80:
		var s := want + (k / 2) * 0.5 * (1.0 if k % 2 == 0 else -1.0)
		if s < 1.2 or s > L - 1.2:
			continue
		var ok := true
		for ds in [-0.9, 0.0, 0.9]:
			var f := _line_at(ln, s + ds)
			var c: Vector3 = f[0]
			var r: Vector3 = f[2]
			var nr: Array = geo.nearest_ring(c)
			var o: Vector3 = geo.ring_o(nr[0], nr[1])
			var rr: Vector3 = geo.ring_r(nr[0], nr[1])
			var u := (c - o).dot(rr)
			# the free side is the one away from the track's offset
			var sgn := 1.0 if u < 0.0 else -1.0
			var room := 9.0
			for v in [0.2, 0.8, 1.5]:
				room = minf(room, _wall(o + Vector3(0, v, 0), rr * sgn))
			for st in sets[nr[0]]:
				if absf(int(st["i"]) - int(nr[1])) <= 2:
					var up_: float = float(st["ur"]) if sgn > 0 else float(st["ul"])
					room = minf(room, up_ - 0.11 + float(st["mid"]) * sgn)
			if room - (sgn * u + 0.56) < 1.6:
				ok = false
		if ok:
			return s
	return -1.0


## A coal tub on the rails: its wheels on the rail tops at s - 0.5 and s + 0.5, square to the chord.
func _cart_on(ln: Dictionary, s: float, full: bool) -> void:
	var fa := _line_at(ln, s - 0.5)
	var fb := _line_at(ln, s + 0.5)
	var pa: Vector3 = fa[0]
	var pb: Vector3 = fb[0]
	var x := (pb - pa).normalized()
	var y := (Vector3.UP - x * Vector3.UP.dot(x)).normalized()
	var z := x.cross(y).normalized()
	var org := (pa + pb) * 0.5 + y * 0.14
	var xf := Transform3D(Basis(x, y, z), org)
	_cart(xf, full)
	var wc: Array = []
	for sx in [-0.5, 0.5]:
		for sz in [-0.38, 0.38]:
			wc.append(["floor", xf * Vector3(sx, 0.03, sz), 0.17])
	_rec("cart", Transform3D(xf.basis, xf * Vector3(0, 0.74, 0)), Vector3(0.93, 0.71, 0.56), {"c": wc, "yaw": [Vector3.RIGHT, "th" if not _in_chamber(org, -1.0) else Vector3.ZERO, 3.0], "up": [Vector3.UP, 3.0 + rad_to_deg(absf(asin(x.y)))], "solid": true})


## A coal tub: a riveted iron box on four wheels, tapering at the bottom. Root on the wheels'
## axle line minus 0.22 (so wheel bottoms are at local y 0.03), x along the tub.
func _cart(xf: Transform3D, full: bool, collide: bool = true) -> Node3D:
	var root := Node3D.new()
	deco.add_child(root)
	root.transform = xf
	var body := rust_m
	box(root, Vector3(1.5, 0.08, 0.86), Vector3(0, 0.38, 0), body, 0.0, false)     # floor
	for s in [-1.0, 1.0]:
		var sd := box(root, Vector3(1.6, 0.72, 0.06), Vector3(0, 0.76, s * 0.47), body, 0.0, false)
		sd.rotation.x = s * 0.12
		var en := box(root, Vector3(0.06, 0.72, 1.0), Vector3(s * 0.79, 0.76, 0), body, 0.0, false)
		en.rotation.z = -s * 0.12
		box(root, Vector3(1.74, 0.07, 0.07), Vector3(0, 1.13, s * 0.52), iron_m, 0.0, false)
		box(root, Vector3(0.07, 0.07, 1.1), Vector3(s * 0.86, 1.13, 0), iron_m, 0.0, false)
	for sx in [-0.5, 0.5]:
		for sz in [-0.38, 0.38]:
			var w := cyl(root, 0.19, 0.08, Vector3(sx, 0.22, sz), iron_m, false, 9)
			w.rotation.x = PI * 0.5
	# couplings: bolted into the foot of each end plate (which leans in to x ~0.75 at y 0.47)
	box(root, Vector3(0.16, 0.1, 0.12), Vector3(0.83, 0.47, 0), iron_m, 0.0, false)
	box(root, Vector3(0.16, 0.1, 0.12), Vector3(-0.83, 0.47, 0), iron_m, 0.0, false)
	if full:
		# the coal fill meets the sloping sides and ends (inner faces ~±0.46 / ±0.78 at its height)
		box(root, Vector3(1.56, 0.3, 0.92), Vector3(0, 1.0, 0), coal_m, 0.0, false)
		for i in 9:
			var sy := rng.randf_range(0.2, 0.3)
			var lump := box(root, Vector3(rng.randf_range(0.25, 0.4), sy, rng.randf_range(0.25, 0.4)),
					Vector3(rng.randf_range(-0.5, 0.5), 1.1 + sy * 0.3, rng.randf_range(-0.25, 0.25)), coal_m, rng.randf() * TAU, false)
			lump.rotation.x = rng.randf_range(-0.3, 0.3)
	if collide:
		_solid_xf(Vector3(1.75, 1.15, 1.05), Transform3D(xf.basis, xf * Vector3(0, 0.58, 0)), "metal")
	return root


## A tub on the floor: upright (wheels on the floor) or tipped on its side, open top toward `face`.
func _cart_floor(p: Vector3, yaw: float, full: bool, tipped: bool = false, face: Vector3 = Vector3.ZERO) -> void:
	var b := Basis(Vector3.UP, yaw)
	var fy := _floor_y(p + Vector3(0, 0.4, 0))
	if not tipped:
		var xf := Transform3D(b, Vector3(p.x, fy - 0.03, p.z))
		if not _box_clear(Transform3D(b, xf * Vector3(0, 0.76, 0)), Vector3(0.93, 0.7, 0.56), 0.05):
			return
		for sx in [-0.5, 0.5]:
			for sz in [-0.38, 0.38]:
				if absf(_floor_y(xf * Vector3(sx, 0.4, sz)) - fy) > 0.01:
					return
		_cart(xf, full)
		var wc: Array = []
		for sx in [-0.5, 0.5]:
			for sz in [-0.38, 0.38]:
				wc.append(["floor", xf * Vector3(sx, 0.03, sz)])
		_rec("cart_floor", Transform3D(b, xf * Vector3(0, 0.74, 0)), Vector3(0.93, 0.71, 0.56), {"c": wc, "up": [Vector3.UP, 3.0], "solid": true})
		return
	# on its side: the side face on the floor, the open top facing `face`
	var roll := PI * 0.5
	var tb := b * Basis(Vector3.RIGHT, roll)
	if face != Vector3.ZERO and (tb.y).dot(face) < 0.0:
		tb = b * Basis(Vector3.RIGHT, -roll)
	var xf2 := Transform3D(tb, Vector3(p.x, fy, p.z) - tb * Vector3(0, 0.6, 0))
	# lift so the lowest point of the tub (its side rim) is on the floor
	var lo := 99.0
	for cx in [-0.93, 0.93]:
		for cy in [0.03, 1.165]:
			for cz in [-0.555, 0.555]:
				lo = minf(lo, (xf2 * Vector3(cx, cy, cz)).y)
	xf2.origin.y += fy - lo
	_cart(xf2, false, false)
	_solid_xf(Vector3(1.86, 1.135, 1.11), Transform3D(tb, xf2 * Vector3(0, 0.6, 0)), "metal")
	var sc: Array = []
	for cx in [-0.86, 0.86]:
		sc.append(["floor", xf2 * Vector3(cx, 1.13, -0.555 if tb.z.y > 0.0 else 0.555)])
	_rec("cart_tipped", Transform3D(tb, xf2 * Vector3(0, 0.6, 0)), Vector3(0.93, 0.57, 0.56), {"c": [], "solid": true})


# ------------------------------------------------------------------ the chambers

## The pit-bottom loading chamber: a high roof held up by heavy beams on props, the rail line
## through with its tubs, coal heaped up, tools left where they were dropped, a winch, timber
## and sacks. The start (the player, the crates, the bench, the altar) is kept clear.
func _chamber() -> void:
	var beams: Array = []
	for bz in [-5.6, -0.8, 4.0, 8.8]:
		var bm := _chamber_beam(bz)
		if not bm.is_empty():
			beams.append(bm)
	# roof boards between the beams
	for k in range(1, beams.size()):
		var a: Dictionary = beams[k - 1]
		var b: Dictionary = beams[k]
		var x := maxf(a["x0"], b["x0"]) + 0.8
		while x < minf(a["x1"], b["x1"]) - 0.8:
			var pa := Vector3(x, float(a["top"]), float(a["z"]))
			var pb := Vector3(x, float(b["top"]), float(b["z"]))
			var dir := (pb - pa).normalized()
			var e0 := pa - dir * 0.17
			var e1 := pb + dir * 0.17
			var y := (Vector3.UP - dir * Vector3.UP.dot(dir)).normalized()
			var clear := true
			var q := 0.0
			while q <= e0.distance_to(e1):
				var c := e0 + dir * q
				for sx in [-0.11, 0.11]:
					if _roof_y(c + Vector3(sx, -0.1, 0)) < c.y + 0.055:
						clear = false
				q += 0.3
			if clear:
				var bxf := Transform3D(Basis(y.cross(dir).normalized(), y, dir), (e0 + e1) * 0.5 + y * 0.025)
				_bx(deco, Vector3(0.22, 0.05, e0.distance_to(e1)), bxf, dark_wood_m)
				_rec("roof_board", bxf, Vector3(0.11, 0.025, e0.distance_to(e1) * 0.5), {"c": [["sup", pa, a["id"]], ["sup", pb, b["id"]]], "yaw": [Vector3.BACK, Vector3(0, 0, 1), 3.0]})
			x += rng.randf_range(1.0, 1.3)
	# a cart off the rails, tipped over, its coal spilled out
	_cart_floor(Vector3(10.6, 0, 3.5), 1.3, false, true, Vector3(-1, 0, 0))
	_coal_pile(Vector3(9.2, 0, 2.2), 1.2, true)
	# coal heaped against the walls
	_coal_pile(Vector3(-11.0, 0, -6.4), 1.6, true)
	_coal_pile(Vector3(-11.6, 0, 2.5), 1.3, true)
	_coal_pile(Vector3(11.4, 0, -5.8), 1.8, true)
	_coal_pile(Vector3(0.6, 0, -6.4), 1.1, true)
	# the winch that hauled the tubs: a drum on a frame
	var wp := Vector3(-11.6, 0, -0.4)
	var bxf2 := Transform3D(Basis(), wp + Vector3(0, 0.1, 0))
	_bx(nav, Vector3(1.0, 0.2, 1.8), bxf2, dark_wood_m, true)
	_rec("winch_base", bxf2, Vector3(0.5, 0.1, 0.9), {"c": [["floor", wp + Vector3(-0.5, 0, -0.9)], ["floor", wp + Vector3(0.5, 0, 0.9)]], "solid": true})
	for s in [-0.7, 0.7]:
		var pxf := Transform3D(Basis(), wp + Vector3(0, 0.2 + 0.7, s))
		_bx(nav, Vector3(0.2, 1.4, 0.2), pxf, dark_wood_m, true)
		_rec("winch_post", pxf, Vector3(0.1, 0.7, 0.1), {"c": [["floor", wp + Vector3(0, 0.2, s), 0.2]], "up": [Vector3.UP, 1.0]})
	var drum := cyl(deco, 0.42, 1.2, wp + Vector3(0, 1.4, 0), rust_m, false, 10)
	drum.rotation.x = PI * 0.5
	cyl(deco, 0.45, 0.06, wp + Vector3(0, 1.4, 0.63), iron_m, false, 10).rotation.x = PI * 0.5
	cyl(deco, 0.45, 0.06, wp + Vector3(0, 1.4, -0.63), iron_m, false, 10).rotation.x = PI * 0.5
	_bx(deco, Vector3(0.06, 0.06, 0.4), Transform3D(Basis(), wp + Vector3(0.35, 1.4, 0.86)), iron_m)
	_bx(deco, Vector3(0.06, 0.4, 0.06), Transform3D(Basis(), wp + Vector3(0.35, 1.2, 1.03)), iron_m)
	# timber stacked for shoring
	for k in 5:
		var layer := floori(k / 2.0)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3(-2.0, 0.12 + layer * 0.24, 11.7 + (k % 2) * 0.26 + layer * 0.13))
		_bx(nav if k < 2 else deco, Vector3(3.2, 0.24, 0.24), xf, wood_m, k < 2)
		_rec("timber_stack", xf, Vector3(1.6, 0.12, 0.12), {"c": [["floor", xf * Vector3(0, -0.12, 0), layer * 0.24]], "up": [Vector3.UP, 1.0], "solid": k < 2})
	# tools: picks and shovels leaning on the walls, dropped on the floor
	_pick_flat(Vector3(3.5, 0, -1.4), 0.7)
	_pick_flat(Vector3(-6.0, 0, 2.5), 2.4)
	_shovel_flat(Vector3(-1.4, 0, -6.4), 0.2)
	_lean_at_wall(Vector3(-10.0, 0, -0.3), Vector3(-1, 0, 0), "pick")
	_lean_at_wall(Vector3(10.0, 0, -1.0), Vector3(1, 0, 0), "shovel")
	# a tool rack against the west wall, picks leaning on it
	_tool_rack(Vector3(-10.0, 0, 4.4))
	# a crate of blasting caps and a few sacks
	var c1 := Transform3D(Basis(Vector3.UP, 0.2), Vector3(11.4, 0.3, 9.2))
	_bx(nav, Vector3(0.9, 0.6, 0.6), c1, wood_m, true)
	var c1id := _rec("crate", c1, Vector3(0.45, 0.3, 0.3), {"c": [["floor", c1 * Vector3(0, -0.3, 0)]], "solid": true})
	var c2 := Transform3D(Basis(Vector3.UP, -0.1), Vector3(11.35, 0.9, 9.25))
	_bx(nav, Vector3(0.9, 0.6, 0.6), c2, wood_m, true)
	_navcap(Vector3(0.9, 0.6, 0.6), c2)
	_rec("crate", c2, Vector3(0.45, 0.3, 0.3), {"c": [["sup", c2 * Vector3(0, -0.3, 0), c1id]]})
	var sack_m := Art.mat("wood", Color(0.75, 0.68, 0.5), 1, 2.0)
	var sids: Array = []
	for k in 3:
		var sxf := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(-11.0 + k * 0.75, 0.175, 9.8))
		_bx(deco, Vector3(0.7, 0.35, 0.5), sxf, sack_m)
		sids.append(_rec("sack", sxf, Vector3(0.35, 0.175, 0.25), {"c": [["floor", sxf * Vector3(0, -0.175, 0)]]}))
	var s4 := Transform3D(Basis(Vector3.UP, 0.15), Vector3(-10.62, 0.525, 9.8))
	_bx(deco, Vector3(0.7, 0.35, 0.5), s4, sack_m)
	_rec("sack", s4, Vector3(0.35, 0.175, 0.25), {"c": [["sup", s4 * Vector3(-0.2, -0.175, 0), sids[0]], ["sup", s4 * Vector3(0.2, -0.175, 0), sids[1]]]})
	_drum_at(Vector3(-11.2, 0, 7.0), Color(0.3, 0.25, 0.2), false)
	_drum_at(Vector3(11.0, 0, 6.2), Color(0.25, 0.2, 0.18), true)


## A heavy beam across the chamber at z: its top at the lowest rock over its span, the span
## running out to where the roof curves down to the walls; props under it on footings.
func _chamber_beam(z: float) -> Dictionary:
	var lo := 99.0
	var x := -8.0
	while x <= 8.0:
		for d in [-0.17, 0.0, 0.17]:
			lo = minf(lo, _roof_y(Vector3(x, 3.0, z + d)))
		x += 0.4
	var x0 := -8.0
	var x1 := 8.0
	while x0 > -14.0 and _roof_min3(Vector3(x0 - 0.1, 3.0, z)) >= lo:
		x0 -= 0.1
	while x1 < 14.0 and _roof_min3(Vector3(x1 + 0.1, 3.0, z)) >= lo:
		x1 += 0.1
	if lo - 0.34 < 5.9:
		push_warning("MINE beam at z %.1f too low (%.2f)" % [z, lo - 0.34])
	var xf := Transform3D(Basis(), Vector3((x0 + x1) * 0.5, lo - 0.17, z))
	_bx(deco, Vector3(x1 - x0, 0.34, 0.34), xf, wood_m)
	var tops: Array = []
	var q := x0
	while q <= x1 + 0.001:
		for d in [-0.17, 0.0, 0.17]:
			tops.append(Vector3(q, lo, z + d))
		q += 0.4
	tops.append(Vector3(x0, lo, z))
	tops.append(Vector3(x1, lo, z))
	var id := _rec("chamber_beam", xf, Vector3((x1 - x0) * 0.5, 0.17, 0.17), {"c": [["rooftop", tops]], "yaw": [Vector3.RIGHT, Vector3(1, 0, 0), 1.0], "up": [Vector3.UP, 1.0]})
	for px in [x0 + 0.45, -6.4, 6.4, x1 - 0.45]:
		if absf(z - 7.6) < 1.5 and absf(px - 6.4) < 1.0:
			continue      # keep the shop crate clear
		var pp := Vector3(px + rng.randf_range(-0.15, 0.15), 0, z)
		if pp.distance_to(Vector3(0, 0, 4)) < 3.0:
			continue
		_prop_post(pp, lo - 0.34, id, 0.24)
	return {"z": z, "top": lo, "x0": x0, "x1": x1, "id": id}


func _roof_min3(p: Vector3) -> float:
	var lo := 99.0
	for d in [-0.17, 0.0, 0.17]:
		lo = minf(lo, _roof_y(p + Vector3(0, 0, d)))
	return lo


## A plumb prop on a footing, from the floor up to `head` (the underside of what it holds).
func _prop_post(p: Vector3, head: float, sup_id: int, wd: float) -> void:
	var fy := _floor_y(p + Vector3(0, 0.4, 0))
	var fxf := Transform3D(Basis(), Vector3(p.x, fy + 0.06, p.z))
	_bx(deco, Vector3(0.34, 0.12, 0.34), fxf, dark_wood_m)
	var fid := _rec("footing", fxf, Vector3(0.17, 0.06, 0.17), {"c": [["floor", fxf * Vector3(-0.17, -0.06, -0.17)], ["floor", fxf * Vector3(0.17, -0.06, 0.17)]]})
	var span := head - (fy + 0.12)
	var pxf := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3(p.x, fy + 0.12 + span * 0.5, p.z))
	_bx(nav, Vector3(wd, span, wd), pxf, wood_m, true)
	_rec("prop", pxf, Vector3(wd * 0.5, span * 0.5, wd * 0.5), {"c": [["sup", Vector3(p.x, head, p.z), sup_id], ["sup", Vector3(p.x, fy + 0.12, p.z), fid]], "up": [Vector3.UP, 1.0], "solid": true})


## The old stope: two coal pillars left standing, cribs of logs propping the roof between them,
## coal on the floor, a tub left behind, tools.
func _stope() -> void:
	var c: Vector3 = Geo.CHAMBERS[1]["c"]
	_crib(Vector3(26.0, 0, -33.6))
	_crib(Vector3(33.0, 0, -36.2))
	_coal_pile(Vector3(19.6, 0, -37.2), 1.4, true)
	_coal_pile(Vector3(31.8, 0, -30.6), 1.0, true)
	_cart_floor(Vector3(27.0, 0, -37.6), 0.15, true)
	_pick_flat(Vector3(24.0, 0, -30.8), 1.9)
	_shovel_flat(Vector3(29.3, 0, -31.2), 0.6)
	_rubble(c + Vector3(-4.5, 0, 2.4), 6)
	amb_spots.get_or_add("pebble", []).append(c + Vector3(0, 3.0, 0))


## A crib (chock): square layers of logs, crossing each other, from the floor to the roof, wedged tight.
func _crib(p: Vector3) -> void:
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
	var lo := 99.0
	for dx in [-0.6, -0.3, 0.0, 0.3, 0.6]:
		for dz in [-0.6, -0.3, 0.0, 0.3, 0.6]:
			lo = minf(lo, _roof_y(Vector3(p.x + dx, fy + 1.0, p.z + dz)))
	var n := int((lo - fy - 0.04) / 0.2)
	var yaw := rng.randf_range(-0.2, 0.2)
	var b := Basis(Vector3.UP, yaw)
	var below: Array = []      # [id, centre] of the layer under
	var prev := -1
	for k in n:
		var layer: Array = []
		for s in [-0.5, 0.5]:
			var lb := b if k % 2 == 0 else b * Basis(Vector3.UP, PI * 0.5)
			var xf := Transform3D(lb, Vector3(p.x, fy + 0.1 + k * 0.2, p.z) + lb.z * s)
			_bx(deco, Vector3(1.2, 0.2, 0.2), xf, wood_m if k % 3 else dark_wood_m)
			var cc: Array = []
			for e in [-0.5, 0.5]:
				var cp := xf * Vector3(e, -0.1, 0)
				if k == 0:
					cc.append(["floor", cp])
				else:
					cc.append(["sup", cp, _nearest_id(below, cp)])
			var id := _rec("crib_log", xf, Vector3(0.6, 0.1, 0.1), {"c": cc, "up": [Vector3.UP, 1.0]})
			layer.append([id, xf.origin])
			prev = id
		below = layer
	var top := fy + n * 0.2
	for s in [Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5)]:
		var wc := Vector3(p.x, top, p.z) + b * Vector3(s.x, 0, s.y)
		var lo2 := 99.0
		for d in [Vector3(-0.07, 0, -0.07), Vector3(0.07, 0, 0.07), Vector3(-0.07, 0, 0.07), Vector3(0.07, 0, -0.07), Vector3.ZERO]:
			lo2 = minf(lo2, _roof_y(wc + b * d - Vector3(0, 0.05, 0)))
		var gap := lo2 - top
		if gap > 0.04 and gap < 0.6:
			var wxf := Transform3D(b, wc + Vector3(0, gap * 0.5, 0))
			_bx(deco, Vector3(0.14, gap, 0.14), wxf, dark_wood_m)
			var wt: Array = []
			for d in [Vector3(-0.07, 0, -0.07), Vector3(0.07, 0, 0.07), Vector3(-0.07, 0, 0.07), Vector3(0.07, 0, -0.07)]:
				wt.append(wc + b * d + Vector3(0, gap, 0))
			_rec("crib_wedge", wxf, Vector3(0.07, gap * 0.5, 0.07), {"c": [["rooftop", wt], ["sup", wc, _nearest_id(below, wc)]]})
	_solid_xf(Vector3(1.4, top - fy, 1.4), Transform3D(b, Vector3(p.x, (fy + top) * 0.5, p.z)), "wood")
	_rec("crib", Transform3D(b, Vector3(p.x, (fy + top) * 0.5, p.z)), Vector3(0.7, (top - fy) * 0.5, 0.7), {"free": true, "solid": true})


func _nearest_id(lst: Array, p: Vector3) -> int:
	var best := -1
	var bd := 1e9
	for e in lst:
		var d := (e[1] as Vector3).distance_to(p)
		if d < bd:
			bd = d
			best = e[0]
	return best


## The Dip: a lower stope where the water collects. Puddles, coal, a fallen prop.
func _dip() -> void:
	var c: Vector3 = Geo.CHAMBERS[2]["c"]
	_coal_pile(c + Vector3(-3.5, 0, -1.6), 1.2, true)
	_coal_pile(c + Vector3(3.6, 0, 1.4), 0.9, false)
	_fallen(c + Vector3(1.0, 0, -1.2), 2.4)
	_rubble(c + Vector3(-1.5, 0, 2.0), 5)
	for k in 7:
		var p := c + Vector3(rng.randf_range(-4.5, 4.5), 0, rng.randf_range(-3.0, 3.0))
		_floor_decal(p, Vector2(rng.randf_range(1.2, 2.6), rng.randf_range(1.0, 2.2)), Color(0.35, 0.45, 0.6), "scorch")
	amb_spots.get_or_add("drip", []).append(c + Vector3(0, 2.5, 0))


# ------------------------------------------------------------------ props

## A heap of coal: a low mound with lumps tumbled round it. Pushed against a wall it may sink into the rock.
func _coal_pile(p: Vector3, r: float, solid: bool) -> void:
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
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
	mi.position = Vector3(p.x, fy + h * 0.5, p.z)
	mi.rotation.y = rng.randf() * TAU
	_rec("coal_pile", Transform3D(Basis(), mi.position), Vector3(r * 0.7, h * 0.5, r * 0.7), {"c": [["floor", Vector3(p.x, fy, p.z)]], "embed": 0.6, "solid": solid})
	if solid:
		_solid_xf(Vector3(r * 1.3, h * 0.8, r * 1.3), Transform3D(Basis(Vector3.UP, rng.randf()), Vector3(p.x, fy + h * 0.4, p.z)), "coal")
	for i in int(r * 9):
		var a := rng.randf() * TAU
		var dd := rng.randf_range(r * 0.35, r * 1.25)
		var q := Vector3(p.x + cos(a) * dd, fy, p.z + sin(a) * dd)
		var qf := _floor_y(q + Vector3(0, 0.4, 0))
		var surf := maxf(qf, fy + h * (1.0 - dd / r)) if dd < r else qf
		_lump(q, surf, rng.randf_range(0.12, 0.28), coal_m, dd < r * 0.9)


## A lump (coal or rock): a tilted box whose lowest corner rests on `surf` (the floor or a heap).
func _lump(q: Vector3, surf: float, s: float, m: Material, on_heap: bool) -> bool:
	var size := Vector3(s, s * 0.8, s * 1.1)
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
	var lo := 99.0
	var low_c := Vector3.ZERO
	for cx in [-0.5, 0.5]:
		for cy in [-0.5, 0.5]:
			for cz in [-0.5, 0.5]:
				var c := b * (size * Vector3(cx, cy, cz))
				if c.y < lo:
					lo = c.y
					low_c = c
	var ctr := Vector3(q.x, surf - lo, q.z)
	var xf := Transform3D(b, ctr)
	# clear of the rock, and (on the floor) the floor flat under it
	if not _box_clear(Transform3D(b, ctr + Vector3(0, 0.02, 0)), size * 0.5, 0.0):
		return false
	if not on_heap and absf(_floor_y(ctr + low_c + Vector3(0, 0.3, 0)) - surf) > 0.01:
		return false
	_bx(deco, size, xf, m)
	if on_heap:
		_rec("lump_heap", xf, size * 0.5, {"embed": 0.0, "c": []})
	else:
		_rec("lump", xf, size * 0.5, {"c": [["floor", ctr + low_c]]})
	return true


func _rubble(p: Vector3, n: int) -> void:
	for i in n:
		var q := p + Vector3(rng.randf_range(-1.1, 1.1), 0, rng.randf_range(-1.1, 1.1))
		_lump(q, _floor_y(q + Vector3(0, 0.5, 0)), rng.randf_range(0.15, 0.45), rock_m, false)


## A fallen prop or a split plank lying on the floor, turned until both ends clear the rock.
func _fallen(p: Vector3, L: float, plank: bool = false) -> void:
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
	var size := Vector3(0.2, 0.04, L) if plank else Vector3(0.22, 0.22, L)
	var yaw0 := rng.randf() * TAU
	for k in 8:
		var b := Basis(Vector3.UP, yaw0 + k * PI / 8.0)
		var ctr := Vector3(p.x, fy + size.y * 0.5, p.z)
		var ok := true
		for e in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				var end := ctr + b * Vector3(sx * (size.x * 0.5 + 0.15), 0, e * (L * 0.5 + 0.15))
				if geo.ray(ctr + Vector3(0, 0.02, 0), end + Vector3(0, 0.02, 0)) >= 0.0:
					ok = false
				elif absf(_floor_y(end + Vector3(0, 0.3, 0)) - fy) > 0.01:
					ok = false
		if ok:
			var xf := Transform3D(b, ctr)
			_bx(deco, size, xf, wood_m)
			var fc: Array = []
			for e in [-0.5, 0.5]:
				fc.append(["floor", xf * Vector3(0, -size.y * 0.5, e * L)])
			_rec("plank" if plank else "fallen_prop", xf, size * 0.5, {"c": fc, "up": [Vector3.UP, 1.0]})
			return


## A miner's pick: an ash handle and an iron head (arms along local x), root at the handle's foot.
func _pick(parent: Node3D) -> void:
	box(parent, Vector3(0.05, 0.9, 0.05), Vector3(0, 0.45, 0), wood_m, 0.0, false)
	var head := Node3D.new()
	parent.add_child(head)
	head.position = Vector3(0, 0.88, 0)
	for s in [-1.0, 1.0]:
		var arm := box(head, Vector3(0.04, 0.32, 0.05), Vector3(s * 0.15, -0.03, 0), iron_m, 0.0, false)
		arm.rotation.z = s * 1.25
	box(head, Vector3(0.09, 0.09, 0.07), Vector3.ZERO, iron_m, 0.0, false)


## A shovel: handle and grip up local y, the blade at the foot (its bottom edge at y 0).
func _shovel(parent: Node3D) -> void:
	box(parent, Vector3(0.045, 0.82, 0.045), Vector3(0, 0.71, 0), wood_m, 0.0, false)
	box(parent, Vector3(0.24, 0.05, 0.05), Vector3(0, 1.12, 0), wood_m, 0.0, false)
	box(parent, Vector3(0.26, 0.32, 0.02), Vector3(0, 0.16, 0), rust_m, 0.0, false)


## A pick lying on its side on the floor: handle level, head arms flat, the head's iron on the floor.
func _pick_flat(p: Vector3, yaw: float) -> void:
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
	yaw = _fit_yaw(Vector3(p.x, fy, p.z), yaw, Vector3(0.32, 0.05, 0.5), Vector3(0, 0, 0.47))
	if is_nan(yaw):
		return
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var root := Node3D.new()
	deco.add_child(root)
	root.transform = Transform3D(b, Vector3(p.x, fy + 0.035, p.z))
	_pick(root)
	var xf := root.transform
	_rec("pick_flat", Transform3D(b, xf * Vector3(0, 0.47, 0)), Vector3(0.3, 0.47, 0.035), {"c": [["floor", xf * Vector3(0, 0.88, 0.035)], ["floor", xf * Vector3(0, 0.0, 0.025)]]})


func _shovel_flat(p: Vector3, yaw: float) -> void:
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
	yaw = _fit_yaw(Vector3(p.x, fy, p.z), yaw, Vector3(0.15, 0.05, 0.62), Vector3(0, 0, 0.58))
	if is_nan(yaw):
		return
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var root := Node3D.new()
	deco.add_child(root)
	root.transform = Transform3D(b, Vector3(p.x, fy + 0.025, p.z))
	_shovel(root)
	var xf := root.transform
	_rec("shovel_flat", Transform3D(b, xf * Vector3(0, 0.58, 0)), Vector3(0.13, 0.58, 0.025), {"c": [["floor", xf * Vector3(0, 0.16, 0.01)], ["floor", xf * Vector3(0, 1.12, 0.025)]]})


## A tool leaning on the rock: its foot on the floor, the lean solved so its top just touches the wall.
## p: a point in the open; out: the direction to the wall (horizontal).
func _lean_at_wall(p: Vector3, out: Vector3, kind: String) -> bool:
	out = Vector3(out.x, 0, out.z).normalized()
	var fy := _floor_y(p + Vector3(0, 0.5, 0))
	var base := Vector3(p.x, fy, p.z)
	var d0 := _wall(base + Vector3(0, 0.08, 0), out, 4.0)
	if d0 >= 4.0:
		return false
	var Lc := 0.88 if kind == "pick" else 1.12
	var tc := 0.045 if kind == "pick" else 0.03
	var foot := base + out * (d0 - rng.randf_range(0.28, 0.4))
	var along := out.cross(Vector3.UP).normalized()
	# g(a) = room between the tool's top and the wall
	var lo := deg_to_rad(4.0)
	var hi := deg_to_rad(32.0)
	var glo := _lean_gap(foot, out, Lc, tc, lo)
	var ghi := _lean_gap(foot, out, Lc, tc, hi)
	if glo < 0.0 or ghi > 0.0:
		return false
	for it in 14:
		var m := (lo + hi) * 0.5
		if _lean_gap(foot, out, Lc, tc, m) > 0.0:
			lo = m
		else:
			hi = m
	var a := hi
	var y := Vector3.UP * cos(a) + out * sin(a)
	var z := along.cross(y).normalized()
	if z.dot(out) < 0.0:
		along = -along
		z = -z
	var b := Basis(along, y, z)
	var root := Node3D.new()
	deco.add_child(root)
	root.transform = Transform3D(b, foot)
	if kind == "pick":
		_pick(root)
	else:
		_shovel(root)
	var top := foot + y * Lc + z * tc
	_rec("lean_" + kind, Transform3D(b, foot + y * (Lc * 0.5)), Vector3(0.12, Lc * 0.5, 0.03), {"c": [["floor", foot], ["wall", top, out]],
		"up": [Vector3.UP, rad_to_deg(a) + 1.0], "free": true})
	return true


func _lean_gap(foot: Vector3, out: Vector3, Lc: float, tc: float, a: float) -> float:
	var axis := foot + Vector3.UP * (Lc * cos(a)) + out * (Lc * sin(a))
	return _wall(axis, out, 1.5) - tc


## A rack board against the west wall of the chamber, back 3 cm off the rock, picks leaning on it.
func _tool_rack(p: Vector3) -> void:
	var wx := -99.0
	var touch := Vector3.ZERO
	var yy := 0.02
	while yy <= 1.8:
		var dz := -1.1
		while dz <= 1.1:
			var o := Vector3(p.x, yy, p.z + dz)
			var hx := o.x - _wall(o, Vector3(-1, 0, 0), 6.0)
			if hx > wx:
				wx = hx
				touch = Vector3(hx, yy, p.z + dz)
			dz += 0.275
		yy += 0.2
	var cx := wx + 0.015 + 0.15
	var xf := Transform3D(Basis(), Vector3(cx, 0.9, p.z))
	_bx(nav, Vector3(0.3, 1.8, 2.2), xf, dark_wood_m, true)
	_navcap(Vector3(0.3, 1.8, 2.2), xf)
	var rid := _rec("tool_rack", xf, Vector3(0.15, 0.9, 1.1), {"c": [["floor", Vector3(cx, 0, p.z)], ["wall", touch + Vector3(0.015, 0, 0), Vector3(-1, 0, 0)]], "solid": true})
	var front := cx + 0.15
	for k in 3:
		var d := 0.36
		var a := asin((d - 0.045) / 0.88)
		var foot := Vector3(front + d, 0, p.z - 0.7 + k * 0.7)
		var y := Vector3(-sin(a), cos(a), 0)
		var along := Vector3(0, 0, 1)
		var z := along.cross(y).normalized()
		var b := Basis(along, y, z)
		var root := Node3D.new()
		deco.add_child(root)
		root.transform = Transform3D(b, foot)
		_pick(root)
		_rec("rack_pick", Transform3D(b, foot + y * 0.44), Vector3(0.12, 0.44, 0.03), {"c": [["floor", foot], ["sup", foot + y * 0.88 + z * 0.045, rid]], "free": true})


func _drum_at(p: Vector3, col: Color, tipped: bool) -> void:
	var m := Art.mat("rust", col * 1.6, 1, 1.0)
	var yaw := rng.randf() * TAU
	if tipped:
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
		var xf := Transform3D(b, p + Vector3(0, 0.29, 0) - b * Vector3(0, 0.44, 0))
		prop(Props.drum(), m, xf, Vector3(0.58, 0.88, 0.58), Vector3(0, 0.44, 0))
		_rec("drum_tipped", Transform3D(b, p + Vector3(0, 0.29, 0)), Vector3(0.29, 0.44, 0.29), {"c": [["floor", p]], "solid": true})
	else:
		prop(Props.drum(), m, Transform3D(Basis(Vector3.UP, yaw), p), Vector3(0.58, 0.88, 0.58), Vector3(0, 0.44, 0))
		_rec("drum", Transform3D(Basis(), p + Vector3(0, 0.44, 0)), Vector3(0.29, 0.44, 0.29), {"c": [["floor", p + Vector3(0.2, 0, 0)], ["floor", p - Vector3(0.2, 0, 0)]], "solid": true})


# ------------------------------------------------------------------ the tunnels' kit

## An old compressed-air pipe along the haulage roads at 2 m, carried on straps from the posts'
## inner faces and on iron brackets driven into the rock between them.
func _pipes() -> void:
	for ei in geo.n_edges():
		if geo.e_type[ei] != "H":
			continue
		var side := 1.0      # the rails keep to the left (u -0.5): the pipe goes on the right
		var n: int = geo.n_rings(ei)
		var i0 := int((geo.e_s0[ei] + 3.5) / Geo.STEP)
		var i1 := int((geo.e_s1[ei] - 3.5) / Geo.STEP)
		if geo.e_a[ei] == "M2":
			side = -1.0
		# room at 2 m (over the pipe's height), less a margin; inside the posts where there are sets
		var room := PackedFloat32Array()
		room.resize(n)
		for i in range(i0, i1 + 1):
			var o: Vector3 = geo.ring_o(ei, i)
			var r: Vector3 = geo.ring_r(ei, i) * side
			room[i] = minf(_wall(o + Vector3(0, 1.93, 0), r), _wall(o + Vector3(0, 2.07, 0), r)) - 0.2
		for st in sets[ei]:
			var si: int = st["i"]
			var up_: float = float(st["ur"]) if side > 0 else float(st["ul"])
			var mid: float = st["mid"]
			for k in range(si - 1, si + 2):
				if k >= i0 and k <= i1:
					room[k] = minf(room[k], up_ - 0.11 - 0.085 + mid * side)
		# never more room than there is, and never swinging across more than 4 cm per 0.5 m
		var u2 := room.duplicate()
		for i in range(i0, i1 + 1):
			u2[i] = minf(u2[i], 1.9)
		for pass_i in 2:
			for i in range(i0 + 1, i1 + 1):
				u2[i] = minf(u2[i], u2[i - 1] + 0.04)
			for i in range(i1 - 1, i0 - 1, -1):
				u2[i] = minf(u2[i], u2[i + 1] + 0.04)
		var pts := PackedVector3Array()
		for i in range(i0, i1 + 1):
			pts.append(geo.ring_o(ei, i) + geo.ring_r(ei, i) * side * u2[i] + Vector3(0, 2.0, 0))
		if pts.size() < 4:
			continue
		# where it can be held up: a strap from a post (a set at that ring), or a bracket from
		# the rock where the wall is near enough
		var kind := PackedByteArray()
		kind.resize(pts.size())
		var setat := {}
		for st in sets[ei]:
			setat[int(st["i"])] = st
		for k in pts.size():
			var i := i0 + k
			kind[k] = 0
			if setat.has(i):
				kind[k] = 1
			else:
				var o: Vector3 = geo.ring_o(ei, i)
				var r: Vector3 = geo.ring_r(ei, i) * side
				var bot := pts[k] - Vector3(0, 0.085, 0)
				var wd := _wall(Vector3(o.x, bot.y, o.z), r)
				var near_set := setat.has(i - 1) or setat.has(i + 1)
				if not near_set and wd < 3.0 and wd - (pts[k] - o).dot(r) < 0.6:
					kind[k] = 2
		# supports no more than 2.5 m apart; a gap longer than that ends the run (capped), and
		# a new one starts at the next support
		var runs: Array = []
		var cur: Array = []
		for k in pts.size():
			if kind[k] == 0:
				continue
			if not cur.is_empty() and k - int(cur[cur.size() - 1]) > 5:
				# can't reach: thin out what we have, close the run
				runs.append(cur)
				cur = []
			cur.append(k)
		if not cur.is_empty():
			runs.append(cur)
		for run in runs:
			if (run as Array).size() < 2:
				continue
			# keep a support at most every 5 rings (2.5 m), preferring straps
			var keep: Array = [run[0]]
			var idx := 0
			while idx < run.size() - 1:
				var best := idx + 1
				for q in range(idx + 1, run.size()):
					if int(run[q]) - int(run[idx]) <= 5:
						best = q
				keep.append(run[best])
				idx = best
			var ka: int = maxi(int(run[0]) - 1, 0)
			var kb: int = mini(int(run[run.size() - 1]) + 1, pts.size() - 1)
			var seg := pts.slice(ka, kb + 1)
			if seg.size() < 3:
				continue
			var pieces := _tube(seg, 0.065, pipe_m, "pipe", ei)
			# an end cap each end, a flange every 6 m
			for e in [0, seg.size() - 1]:
				var dir := (seg[mini(e + 1, seg.size() - 1)] - seg[maxi(e - 1, 0)]).normalized()
				var c0 := seg[e] - dir * (0.02 if e == 0 else -0.02)
				_cyl_ax(deco, 0.08, c0 - dir * 0.025, c0 + dir * 0.025, pipe_m, 8)
			var kf := 12
			while kf < seg.size() - 1:
				var dir2 := (seg[kf + 1] - seg[kf - 1]).normalized()
				_cyl_ax(deco, 0.1, seg[kf] - dir2 * 0.03, seg[kf] + dir2 * 0.03, pipe_m, 8)
				kf += 12
			for kk in keep:
				var k: int = kk
				var i := i0 + k
				var pp := pts[k]
				if kind[k] == 1:
					var st: Dictionary = setat[i]
					var pxf: Transform3D = st["post_xf_r"] if side > 0 else st["post_xf_l"]
					var post_id: int = st["post_r"] if side > 0 else st["post_l"]
					var sy := pp.y - 0.065 - 0.015
					var ly := (sy - pxf.origin.y) / pxf.basis.y.y
					var a: Vector3 = pxf * Vector3(-side * 0.11, ly, 0)
					var b := Vector3(pp.x, sy, pp.z)
					a.y = sy
					var gap := Vector2(a.x - b.x, a.z - b.z).length()
					if gap > 0.03:
						var dirs := (b - a).normalized()
						var sxf := _beam(deco, a, b + dirs * 0.03, 0.05, 0.03, Vector3.UP, iron_m)
						_rec("pipe_strap", sxf, Vector3(0.025, 0.015, (gap + 0.03) * 0.5), {"c": [["sup", a, post_id], ["sup", b + Vector3(0, 0.015, 0), _nearest_id(pieces, b)]], "free": true})
				else:
					var o: Vector3 = geo.ring_o(ei, i)
					var r: Vector3 = geo.ring_r(ei, i) * side
					var bot := pp - Vector3(0, 0.065 + 0.02, 0)
					var wd := _wall(Vector3(o.x, bot.y, o.z), r)
					var ba := bot - r * 0.04
					var bb := Vector3(o.x, bot.y, o.z) + r * (wd + 0.04)
					var bxf := _beam(deco, ba, bb, 0.04, 0.04, Vector3.UP, iron_m)
					_rec("pipe_bracket", bxf, Vector3(0.02, 0.02, ba.distance_to(bb) * 0.5), {"c": [["wall", Vector3(o.x, bot.y, o.z) + r * wd, r], ["sup", bot + Vector3(0, 0.02, 0), _nearest_id(pieces, bot)]], "embed": 0.06, "free": true})


## A swept 6-sided tube through the points; logged in 1 m pieces. Returns [[id, centre], ...].
func _tube(pts: PackedVector3Array, rad: float, m: Material, kind: String, ei: int) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for k in pts.size():
		var t := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var x := Vector3.UP.cross(t).normalized()
		var y := t.cross(x).normalized()
		var ring := PackedVector3Array()
		for j in 6:
			var a := TAU * j / 6.0
			ring.append(pts[k] + (x * cos(a) + y * sin(a)) * rad)
		rings.append(ring)
	for k in pts.size() - 1:
		var r0: PackedVector3Array = rings[k]
		var r1: PackedVector3Array = rings[k + 1]
		for j in 6:
			var j2 := (j + 1) % 6
			for v in [r0[j], r0[j2], r1[j2], r0[j], r1[j2], r1[j]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	deco.add_child(mi)
	var out: Array = []
	var k2 := 0
	while k2 < pts.size() - 1:
		var k3 := mini(k2 + 2, pts.size() - 1)
		var a := pts[k2]
		var b := pts[k3]
		var z := (b - a).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var xf := Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)
		var id := _rec(kind, xf, Vector3(rad, rad, a.distance_to(b) * 0.5), {"yaw": [Vector3.BACK, "th", 6.0], "c": [], "edges": [ei]})
		out.append([id, xf.origin])
		k2 = k3
	return out


## Cables on the travelling roads and airways where there are no sets: hung between iron spikes
## driven into the rock, sagging a little between them.
func _cables() -> void:
	var cm := Art.mat("gunmetal", Color(0.3, 0.3, 0.3), 1, 1.0)
	for ei in geo.n_edges():
		if not (geo.e_type[ei] in ["T", "A"]) or rng.randf() < 0.3:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var n: int = geo.n_rings(ei)
		var tips: Array = []
		var s: float = geo.e_s0[ei] + 3.5
		while s < geo.e_s1[ei] - 3.5:
			var i := int(s / Geo.STEP)
			var p: Vector3 = geo.ring_o(ei, i)
			var near_set := false
			for st in sets[ei]:
				if absf(int(st["i"]) - i) <= 2:
					near_set = true
			if near_set or _near_bay(p, 0.0) or _near_junction(p, 3.0) or geo.e_inch[ei][i] != 0:
				if tips.size() >= 2:
					_cable_run(tips, cm)
				tips = []
				s += 1.0
				continue
			var o := p + Vector3(0, 2.25, 0)
			var r: Vector3 = geo.ring_r(ei, i) * side
			var f: float = geo.ray(o, o + r * 3.0)
			if f >= 0.0:
				var w: Vector3 = geo.hit_p
				var nn: Vector3 = geo.hit_n
				var tip := w + nn * 0.10
				var sxf := _beam(deco, w - nn * 0.05, tip, 0.02, 0.02, Vector3.UP, iron_m)
				_rec("spike", sxf, Vector3(0.01, 0.01, 0.075), {"c": [["wall", w, -nn]], "embed": 0.06, "free": true})
				tips.append(tip)
			s += rng.randf_range(1.8, 2.5)
		if tips.size() >= 2:
			_cable_run(tips, cm)


func _cable_run(tips: Array, m: Material) -> void:
	for k in tips.size() - 1:
		var a: Vector3 = tips[k]
		var b: Vector3 = tips[k + 1]
		if a.distance_to(b) > 3.2:
			continue
		var sag := rng.randf_range(0.06, 0.12)
		var pts: Array = []
		for j in 7:
			var t := j / 6.0
			pts.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
		# the whole span clear of the rock (3 cm), else hang it tighter, else leave it out
		var ok := true
		for j in 6:
			if geo.ray(pts[j], pts[j + 1]) >= 0.0:
				ok = false
		for j in range(1, 6):
			var q: Vector3 = pts[j]
			if geo.sdf(q) > -0.03:
				ok = false
		if not ok:
			continue
		for j in 6:
			var seg := _cyl_ax(deco, 0.012, pts[j], pts[j + 1], m, 3)
			_hang(seg)
		_rec("cable", Transform3D(Basis(), (a + b) * 0.5), Vector3(0.01, 0.01, 0.01), {"free": true, "c": []})


## Roof bolts where the roof is unsupported: square plates flush on the rock.
func _bolts() -> void:
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var i := 6
		while i < n - 6:
			var p: Vector3 = geo.ring_o(ei, i)
			var near_set := false
			for st in sets[ei]:
				if absf(int(st["i"]) - i) <= 3:
					near_set = true
			if near_set or geo.e_inch[ei][i] != 0 or _near_junction(p, 2.5) or _near_bay(p, 0.0) or rng.randf() < 0.4:
				i += 4
				continue
			var u := rng.randf_range(-0.5, 0.5)
			var o: Vector3 = p + geo.ring_r(ei, i) * u + Vector3(0, 1.5, 0)
			var f: float = geo.ray(o, o + Vector3(0, 5.0, 0))
			if f >= 0.0:
				var hp: Vector3 = geo.hit_p
				var nn: Vector3 = geo.hit_n
				if nn.y < -0.88:
					var thv: Vector3 = geo.ring_th(ei, i)
					var x := (-nn).cross(thv).normalized()
					var bb := Basis(x, -nn, x.cross(-nn).normalized())
					var xf := Transform3D(bb, hp + nn * 0.014)
					_bx(deco, Vector3(0.12, 0.02, 0.12), xf, iron_m)
					_rec("roof_bolt", xf, Vector3(0.06, 0.01, 0.06), {"c": [["roof", hp]], "embed": 0.04})
					amb_spots.get_or_add("pebble", []).append(hp)
			i += 4


## Odds and ends down the tunnels: coal spilled from the seam, rubble from the roof, fallen props
## and split planks, picks and shovels dropped or leaning on the rock, tubs left at the faces.
func _tunnel_props() -> void:
	var cands: Array = []
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var i := 8
		while i < n - 8:
			if geo.e_inch[ei][i] == 0:
				cands.append([ei, i])
			i += 6
	geo.shuffle(cands)
	var counts := {}
	for cd in cands:
		var ei: int = cd[0]
		var i: int = cd[1]
		var p: Vector3 = geo.ring_o(ei, i)
		if _near_junction(p, 3.0) or _near_bay(p, 0.3) or not _free(ei, i - 3, i + 3):
			continue
		var r: Vector3 = geo.ring_r(ei, i)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var roll := rng.randf()
		var kind := ""
		if roll < 0.22:
			kind = "coal"
		elif roll < 0.42:
			kind = "rubble"
		elif roll < 0.55:
			kind = "fallen"
		elif roll < 0.68:
			kind = "plank"
		elif roll < 0.8:
			kind = "lean"
		elif roll < 0.88:
			kind = "pick"
		if kind == "" or int(counts.get(kind, 0)) >= 14:
			continue
		var wd := _wall(p + Vector3(0, 0.3, 0), r * side)
		var done := false
		match kind:
			"coal":
				var rad := rng.randf_range(0.5, 0.75)
				_coal_pile(p + r * side * (wd - rad * 0.55), rad, false)
				done = true
			"rubble":
				_rubble(p + r * side * (wd * 0.4), rng.randi_range(3, 6))
				done = true
			"fallen":
				var fp := p + r * side * rng.randf_range(0.0, 0.4)
				_fallen(fp, 2.2)
				done = true
			"plank":
				_fallen(p + r * side * (wd * 0.5), rng.randf_range(0.9, 1.7), true)
				done = true
			"lean":
				done = _lean_at_wall(p, r * side, "pick" if rng.randf() < 0.6 else "shovel")
			"pick":
				_pick_flat(p + r * side * rng.randf_range(0.0, 0.5), rng.randf() * TAU)
				done = true
		if done:
			counts[kind] = int(counts.get(kind, 0)) + 1
			_mark(ei, i - 2, i + 2)
	# tubs left at the faces of some headings (in the bulb, wheels on the floor, square to the heading)
	var made := 0
	for ei in geo.n_edges():
		if geo.e_type[ei] != "F" or made >= 4 or geo.e_b[ei] == "D7" or geo.e_b[ei] == "D1":
			continue
		if rng.randf() < 0.45:
			continue
		var n: int = geo.n_rings(ei)
		var i := n - 1 - 9
		var th: Vector3 = geo.ring_th(ei, i)
		var p: Vector3 = geo.ring_o(ei, i) + geo.ring_r(ei, i) * rng.randf_range(-0.6, 0.6)
		_cart_floor(p, atan2(-th.z, th.x), rng.randf() < 0.6)
		made += 1


## The roof fall at the end of D7: the face buried under a heap of broken rock with splintered
## props in it. The heap is the dead end.
func _roof_fall() -> void:
	for ei in geo.n_edges():
		if geo.e_b[ei] != "D7":
			continue
		var n: int = geo.n_rings(ei)
		var tip: Vector3 = geo.ring_o(ei, n - 1)
		var th: Vector3 = geo.ring_th(ei, n - 1)
		var r := Vector3(-th.z, 0, th.x)
		var c := tip + th * 0.7
		var fy := _floor_y(tip - th * 0.5 + Vector3(0, 0.5, 0))
		# the mound: a squashed half-buried ball of broken rock against the face
		var rx := 2.9
		var ry := 1.75
		var rz := 2.3
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = Game.segs(10)
		sm.rings = Game.rings(5)
		mi.mesh = sm
		mi.material_override = rock_m
		deco.add_child(mi)
		var mb := Basis(r * rx, Vector3.UP * ry, -th * rz)
		mi.transform = Transform3D(mb, Vector3(c.x, fy - 0.15, c.z))
		_rec("fall_heap", Transform3D(Basis(r, Vector3.UP, -th), Vector3(c.x, fy + 0.6, c.z)), Vector3(1.0, 0.6, 1.0), {"c": [], "embed": 3.0})
		var mound := func(q: Vector3) -> float:
			var dx := (q - c).dot(r) / rx
			var dz := (q - c).dot(th) / rz
			var k := 1.0 - dx * dx - dz * dz
			return fy - 0.15 + ry * sqrt(k) if k > 0.0 else -99.0
		# boulders and smaller stones on it and round its foot
		for k in 40:
			var a := rng.randf() * TAU
			var dd := sqrt(rng.randf()) * 1.15
			var q := c + r * (cos(a) * dd * rx) + th * (sin(a) * dd * rz)
			if (q - tip).dot(th) > 1.6:
				continue        # behind the face
			var hm: float = mound.call(q)
			var big := k < 7
			var sz := rng.randf_range(0.55, 0.95) if big else rng.randf_range(0.16, 0.42)
			_lump(Vector3(q.x, 0, q.z), maxf(hm - sz * 0.35, fy), sz, rock_m, hm > fy + 0.05)
		# props snapped when the roof came in, lying from the floor up onto the heap
		for k in 2:
			var foot := tip - th * (1.7 + k * 0.4) + r * (0.6 if k == 0 else -0.75)
			var ffy := _floor_y(foot + Vector3(0, 0.4, 0))
			var up_end := foot + th * 1.5 + r * (0.3 if k == 0 else -0.2)
			var uy: float = mound.call(up_end)
			if uy < ffy:
				continue
			var a2 := Vector3(foot.x, ffy + 0.11, foot.z)
			var b2 := Vector3(up_end.x, uy + 0.05, up_end.z)
			var bxf := _beam(deco, a2, b2, 0.22, 0.22, Vector3.UP, wood_m)
			_rec("splintered_prop", bxf, Vector3(0.11, 0.11, a2.distance_to(b2) * 0.5), {"c": [["floor", a2 - Vector3(0, 0.11, 0)]], "embed": 0.3})
		_solid_xf(Vector3(4.4, 1.5, 2.4), Transform3D(Basis(r, Vector3.UP, -th), Vector3(c.x, fy + 0.75, c.z) - th * 0.2))
		amb_spots.get_or_add("pebble", []).append(c + Vector3(0, 2.0, 0))


## Rusted gear hanging on the rock: a canister or a coil of cable on a wire from a spike.
func _hanging_gear() -> void:
	var rm := Art.mat("rust", Color(0.8, 0.6, 0.5), 1, 1.0)
	var cands: Array = []
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var i := 10
		while i < n - 10:
			cands.append([ei, i])
			i += 7
	geo.shuffle(cands)
	var made := 0
	for cd in cands:
		if made >= 14:
			break
		var ei: int = cd[0]
		var i: int = cd[1]
		var p: Vector3 = geo.ring_o(ei, i)
		if geo.e_inch[ei][i] != 0 or _near_junction(p, 3.0) or _near_bay(p, 0.0):
			continue
		var near_set := false
		for st in sets[ei]:
			if absf(int(st["i"]) - i) <= 1:
				near_set = true
		if near_set:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		if geo.e_type[ei] == "H":
			side = -1.0 if geo.e_a[ei] != "M2" else 1.0     # not on the pipe's side
		var r: Vector3 = geo.ring_r(ei, i) * side
		var o := p + Vector3(0, rng.randf_range(1.7, 1.9), 0)
		if geo.ray(o, o + r * 3.0) < 0.0:
			continue
		var w: Vector3 = geo.hit_p
		var nn: Vector3 = geo.hit_n
		var nh := Vector3(nn.x, 0, nn.z).normalized()
		if nh.length() < 0.5 or nh.dot(-r) < 0.5:
			continue
		var can := rng.randf() < 0.6
		var rc := rng.randf_range(0.1, 0.14) if can else 0.21
		var hc := rng.randf_range(0.5, 0.75) if can else 0.04
		var hang := rng.randf_range(0.2, 0.4)
		var placed := false
		for L in [0.28, 0.36, 0.45]:
			var tip: Vector3 = w + nh * (L - 0.05)
			var axis_top: Vector3 = tip - Vector3(0, hang, 0)
			var ctr: Vector3 = axis_top - Vector3(0, (hc * 0.5) if can else rc, 0)
			# clear of the rock by 3 cm round the item, and well off the floor
			var ok := true
			for dy in [-0.5, 0.0, 0.5]:
				var q: Vector3 = ctr + Vector3(0, dy * (hc if can else rc * 2.0), 0)
				if _wall(q, -nh, 1.0) < rc + 0.03:
					ok = false
			if ok and _floor_y(ctr) > ctr.y - 0.6:
				ok = false
			if not ok:
				continue
			var sxf := _beam(deco, w - nh * 0.05, tip + nh * 0.02, 0.03, 0.03, Vector3.UP, iron_m)
			_rec("gear_spike", sxf, Vector3(0.015, 0.015, L * 0.5), {"c": [["wall", w, -nh]], "embed": 0.06, "free": true})
			var wxf := Transform3D(Basis(), tip - Vector3(0, hang * 0.5, 0))
			_bx(deco, Vector3(0.012, hang, 0.012), wxf, iron_m)
			_rec("gear_wire", wxf, Vector3(0.006, hang * 0.5, 0.006), {"up": [Vector3.UP, 1.0], "free": true})
			if can:
				var c := cyl(deco, rc, hc, ctr, rm, false, 8)
				_rec("gear_can", Transform3D(Basis(), ctr), Vector3(rc, hc * 0.5, rc), {"up": [Vector3.UP, 1.0], "c": []})
				c.set_meta("hangs", true)
			else:
				# a coil of cable: its rings stand parallel to the wall
				var zb := nh
				var yb := Vector3.UP
				var xb := yb.cross(zb).normalized()
				for k in 3:
					var tmi := MeshInstance3D.new()
					var tm := TorusMesh.new()
					tm.inner_radius = rc - 0.05 - k * 0.012
					tm.outer_radius = rc - k * 0.012
					tm.rings = Game.segs(10)
					tm.ring_segments = 4
					tmi.mesh = tm
					tmi.material_override = iron_m
					deco.add_child(tmi)
					tmi.transform = Transform3D(Basis(xb, nh, xb.cross(nh)).rotated(nh, k * 0.4), ctr + nh * (k * 0.015))
				_rec("gear_coil", Transform3D(Basis(xb, Vector3.UP, nh), ctr), Vector3(rc, rc, 0.04), {"c": []})
			placed = true
			break
		if placed:
			made += 1


# ------------------------------------------------------------------ lamps

## Oil lanterns, far apart, hung from the timbers (or a hook in the roof). They burn low: a
## small warm pool each, the dark pressing in round it. At most 18.
func _lamps() -> void:
	# three in the chamber, from its beams
	var beams: Array = []
	for r in deco_log:
		if r["kind"] == "chamber_beam":
			beams.append(r)
	for spot in [Vector2(-6.4, -0.8), Vector2(6.4, -5.6), Vector2(0.0, 8.8)]:
		var bot := _chamber_beam_bottom(spot.x, spot.y)
		if bot < 0.0:
			continue
		var wire := clampf(bot - 0.2 - 5.15, 0.15, 1.0)
		_oil_lamp(Vector3(spot.x, bot - 0.2 - wire, spot.y), 0.75, 6.0, wire)
	# the stope (2) and the Dip (1): from hooks in the roof
	for p in [Vector3(22.0, 0, -30.6), Vector3(30.5, 0, -37.0), Geo.CHAMBERS[2]["c"] + Vector3(0.8, 0, 0.4)]:
		var fy := _floor_y((p as Vector3) + Vector3(0, 0.6, 0))
		var ry := _roof_y(Vector3(p.x, fy + 1.5, p.z))
		var wire := clampf(ry - fy - 2.6, 0.2, 0.7)
		_oil_lamp(Vector3(p.x, ry - 0.2 - wire, p.z), 0.6, 5.0, wire)
	# the tunnels: from caps, at least 14 m from any other lamp; first near the dead ends' mouths
	var cands: Array = []
	for ei in geo.n_edges():
		for st in sets[ei]:
			if not st["crack"]:
				cands.append([ei, st])
	geo.shuffle(cands)
	cands.sort_custom(func(a, b): return int(geo.e_type[a[0]] == "F") > int(geo.e_type[b[0]] == "F"))
	var made := 0
	for cd in cands:
		if made >= 12:
			break
		var st: Dictionary = cd[1]
		var o: Vector3 = st["o"]
		var ok := true
		for q in lamp_pos:
			if (q as Vector3).distance_to(o) < 14.0:
				ok = false
				break
		if not ok or _near_bay(o, 0.5):
			continue
		var cap_bot: float = float(st["cap"]) - 0.26
		var hook := o + (st["r"] as Vector3) * float(st["mid"])
		hook.y = cap_bot
		var wire := clampf(cap_bot - o.y - 2.05 - 0.2, 0.05, 0.3)
		_oil_lamp(hook - Vector3(0, 0.2 + wire, 0), 0.45, 4.2, wire, st["cap_id"])
		made += 1


func _chamber_beam_bottom(x: float, z: float) -> float:
	for r in deco_log:
		if r["kind"] == "chamber_beam" and absf((r["xf"] as Transform3D).origin.z - z) < 0.1:
			return (r["xf"] as Transform3D).origin.y - 0.17
	if not _chk_on:
		# (the log is only kept for the check: measure the beam again)
		var lo := 99.0
		var xx := -8.0
		while xx <= 8.0:
			for d in [-0.17, 0.0, 0.17]:
				lo = minf(lo, _roof_y(Vector3(xx, 3.0, z + d)))
			xx += 0.4
		return lo - 0.34
	return -1.0


## An oil lantern on a wire from a hook at its top (wire long): a little cage with a dim glowing glass.
func _oil_lamp(p: Vector3, energy: float, rng_m: float, wire: float, sup_id: int = -1) -> void:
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
	var cage := Node3D.new()
	deco.add_child(cage)
	cage.position = p
	_hang(cage)
	box(cage, Vector3(0.015, wire, 0.015), Vector3(0, 0.2 + wire * 0.5, 0), iron_m, 0.0, false)
	box(cage, Vector3(0.05, 0.04, 0.015), Vector3(0, 0.18, 0), iron_m, 0.0, false)
	box(cage, Vector3(0.16, 0.03, 0.16), Vector3(0, 0.15, 0), iron_m, 0.0, false)
	box(cage, Vector3(0.18, 0.04, 0.18), Vector3(0, -0.15, 0), iron_m, 0.0, false)
	var glass := box(cage, Vector3(0.12, 0.24, 0.12), Vector3.ZERO, Art.mat("white", col * 0.4, 2, 1.0, col * 0.55), 0.0, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(cage, Vector3(0.015, 0.3, 0.015), Vector3(sx * 0.07, 0, sz * 0.07), iron_m, 0.0, false)
	flicker_lights.append({"light": l, "base": energy, "bulb": glass, "mode": "flame"})
	lamp_pos.append(p)
	var hook := p + Vector3(0, 0.2 + wire, 0)
	var c: Array = [["sup", hook, sup_id]] if sup_id >= 0 else [["roof", hook]]
	if sup_id < 0 and _in_chamber(p, -1.0) and absf(p.z) < 20.0 and p.y > 4.0:
		# hung from a chamber beam
		for r in deco_log:
			if r["kind"] == "chamber_beam" and absf((r["xf"] as Transform3D).origin.z - p.z) < 0.1:
				c = [["sup", hook, deco_log.find(r)]]
	var ltop := 0.2 + wire
	_rec("lamp", Transform3D(Basis(), p + Vector3(0, (ltop - 0.17) * 0.5, 0)), Vector3(0.09, (ltop + 0.17) * 0.5, 0.09), {"c": c, "up": [Vector3.UP, 1.0], "embed": 0.01})


# ------------------------------------------------------------------ decals

func _floor_decal(p: Vector3, size: Vector2, mod: Color, tname: String) -> void:
	var q := p + Vector3(0, 0.6, 0)
	if geo.ray(_open_above(q + Vector3(0, 0.7, 0), q.y - 0.6), q - Vector3(0, 1.5, 0)) < 0.0 or geo.sdf(q) > -0.05:
		rng.randf()         # no floor under it (the spot is inside a pillar or the rock): no decal
		return
	var fy := _floor_y(q)
	var n := _floor_n(q)
	if absf(fy - p.y) > 0.5:
		rng.randf()
		return
	var d := Decal.new()
	d.texture_albedo = Art.tex[tname]
	d.modulate = mod
	d.size = Vector3(size.x, 0.5, size.y)
	d.cull_mask = 1
	deco.add_child(d)
	var x := n.cross(Vector3(0, 0, 1)).normalized()
	var b := Basis(x, n, x.cross(n).normalized()).rotated(n, rng.randf() * TAU)
	d.global_transform = Transform3D(b, Vector3(p.x, fy, p.z))


## Coal dust and wet patches and rust-orange run-off on the floors; cracks in the walls and roof.
func _decals() -> void:
	var nd := 0
	var cands: Array = []
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var i := 3
		while i < n - 3:
			cands.append([ei, i])
			i += 5
	geo.shuffle(cands)
	for cd in cands:
		if nd >= 150:
			break
		var ei: int = cd[0]
		var i: int = cd[1]
		var o: Vector3 = geo.ring_o(ei, i)
		var r: Vector3 = geo.ring_r(ei, i)
		var roll := rng.randf()
		if roll < 0.32:
			_floor_decal(o + r * rng.randf_range(-0.8, 0.8), Vector2(rng.randf_range(1.2, 2.6), rng.randf_range(1.2, 2.6)), Color(1, 1, 1), "scorch")
		elif roll < 0.45:
			_floor_decal(o + r * rng.randf_range(-0.8, 0.8), Vector2(rng.randf_range(0.6, 1.4), rng.randf_range(1.0, 2.4)), Color(1.6, 0.75, 0.3), "scorch")
		elif roll < 0.85:
			# a crack in a wall, laid on the rock where a ray meets it
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var org := o + Vector3(0, rng.randf_range(0.6, 2.2), 0)
			if geo.ray(org, org + r * side * 3.5) < 0.0:
				continue
			var w := rng.randf_range(1.0, 2.2)
			_rock_decal(geo.hit_p, geo.hit_n, "crack", w, w * rng.randf_range(0.6, 1.0))
		else:
			var org2 := o + Vector3(0, 1.5, 0)
			if geo.ray(org2, org2 + Vector3(0, 5.0, 0)) < 0.0:
				continue
			var w2 := rng.randf_range(1.2, 2.2)
			_rock_decal(geo.hit_p, geo.hit_n, "crack", w2, w2)
		nd += 1
	# the chambers' floors
	for k in 24:
		var ci := k % 3
		var ch: Dictionary = Geo.CHAMBERS[ci]
		var c: Vector3 = ch["c"]
		var hf: Vector2 = ch["half"]
		var p := c + Vector3(rng.randf_range(-hf.x, hf.x) * 0.75, 0, rng.randf_range(-hf.y, hf.y) * 0.75)
		if ci == 0 and p.distance_to(Vector3(0, 0, 4)) < 2.0:
			continue
		_floor_decal(p, Vector2(rng.randf_range(1.4, 3.0), rng.randf_range(1.4, 3.0)), Color(1, 1, 1), "scorch")


## A decal on the rock (Y along the surface normal), deep enough to reach over its bumps.
func _rock_decal(pos: Vector3, normal: Vector3, tname: String, w: float, h: float) -> void:
	var d := Decal.new()
	d.texture_albedo = Art.tex[tname]
	d.size = Vector3(w, 0.6, h)
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.cull_mask = 1
	deco.add_child(d)
	var y := normal.normalized()
	var z := Vector3.DOWN - y * Vector3.DOWN.dot(y)
	if z.length() < 0.1:
		z = Vector3(0, 0, 1) - y * y.z
	z = z.normalized()
	d.global_transform = Transform3D(Basis(y.cross(z).normalized(), y, z), pos)


# ------------------------------------------------------------------ populate, zones

func populate(world: Node3D) -> void:
	_reverb_zones(world)
	Sfx.cave_map = self
	var off := OS.get_environment("GP_MINEOFF")       # debug: switch features off to find a cost
	if off != "":
		for n in world.find_children("*", "", true, false):
			if ("decals" in off and n is Decal) or ("lights" in off and n is OmniLight3D) or ("rock" in off and n is MeshInstance3D and n.has_meta("nobatch")):
				(n as Node3D).visible = false
		if "fog" in off:
			var wes := world.find_children("*", "WorldEnvironment", true, false)
			if not wes.is_empty():
				(wes[0] as WorldEnvironment).environment.volumetric_fog_enabled = false
	var args := OS.get_cmdline_user_args()
	if "--minewatch" in args:
		_watch(world)
	if "--minenav" in args:
		world.get_tree().create_timer(2.5).timeout.connect(_nav_check.bind(world))
	for a in args:
		if a.begins_with("--minedump="):
			_dump(a.trim_prefix("--minedump="))
		if a.begins_with("--minecam="):
			# debug: a free camera (x,y,z,yaw,pitch), for overviews and inspection
			var v := a.trim_prefix("--minecam=").split(",")
			var cam := Camera3D.new()
			cam.far = 400.0
			cam.fov = float(v[5]) if v.size() > 5 else 70.0
			world.add_child(cam)
			cam.global_transform = Transform3D(Basis.from_euler(Vector3(float(v[4]), float(v[3]), 0)), Vector3(float(v[0]), float(v[1]), float(v[2])))
			world.get_tree().create_timer(1.5).timeout.connect(cam.make_current)


## What kind of place a point is in, for the reverb: the chamber ("big"), a tunnel, or the far
## end of a dead-end heading ("end").
func zone_at(p: Vector3) -> String:
	if geo == null:
		return "tunnel"
	if geo.chamber_at(p) >= 0:
		return "big"
	var nr: Array = geo.nearest_ring(p)
	var ei: int = nr[0]
	if ei < 0:
		return "tunnel"
	if geo.e_type[ei] == "F":
		var s: float = int(nr[1]) * Geo.STEP
		var L: float = geo.e_len[ei] - geo.e_s0[ei]
		if geo.e_len[ei] - s <= minf(12.0, 0.6 * L):
			return "end"
	return "tunnel"


## Reverb zones: a sound made in the chamber, a tunnel or a dead end is sent to that place's
## reverb (Godot's Area3D reverb buses): oriented boxes along the tunnels, a few over each chamber.
func _reverb_zones(world: Node3D) -> void:
	# zone: [bus, amount, uniformity, priority]
	var conf := {"big": ["CaveBig", 0.7, 0.3, 2], "tunnel": ["CaveTunnel", 0.45, 0.1, 1], "end": ["CaveEnd", 0.75, 0.6, 3]}
	var areas := {}
	for z in conf:
		var ar := Area3D.new()
		ar.name = "Reverb_" + z
		ar.collision_layer = 1           # AudioStreamPlayer3D looks for areas on its area_mask (1)
		ar.collision_mask = 0
		ar.monitoring = false
		ar.priority = conf[z][3]
		ar.reverb_bus_enabled = true
		ar.reverb_bus_name = conf[z][0]
		ar.reverb_bus_amount = conf[z][1]
		ar.reverb_bus_uniformity = conf[z][2]
		# Godot sends a 3D player inside a reverb area ONLY to the reverb bus unless the area also
		# overrides the audio bus: without this every positional sound in a zone lost its direct
		# sound. The dry path goes to the listener's cave bus, where all of this map's 3D sounds play.
		ar.audio_bus_override = true
		ar.audio_bus_name = "Cave"
		world.add_child(ar)
		areas[z] = ar
	var count := 0
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		# each box is a run of up to 8 rings in one zone (as zone_at says), so a dead end's or a
		# chamber's bus stops where zone_at's does instead of a few metres past it
		var zr: Array = []
		for k in n:
			zr.append(zone_at(geo.ring_o(ei, k) + Vector3(0, 1.2, 0)))
		var i := 0
		while i < n - 1:
			var z: String = zr[i]
			var j := i + 1
			while j < n - 1 and j - i < 8 and zr[j] == z:
				j += 1
			if zr[j] != z and j - 1 > i:
				j -= 1
			var a: Vector3 = geo.ring_o(ei, i)
			var b: Vector3 = geo.ring_o(ei, j)
			var wmax := 0.0
			var hmax := 0.0
			for k in range(i, j + 1):
				wmax = maxf(wmax, geo.e_w[ei][k])
				hmax = maxf(hmax, geo.e_h[ei][k])
			var mid := (a + b) * 0.5
			if z == "big":
				z = "tunnel"      # under the chamber's own box (which outranks it) where they overlap
			var dz := (b - a)
			if dz.length() < 0.2:
				break
			var zz := dz.normalized()
			var xx := Vector3.UP.cross(zz).normalized()
			var yy := zz.cross(xx).normalized()
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(wmax + 1.0, hmax + 0.6, dz.length() + 0.6)
			cs.shape = bs
			cs.transform = Transform3D(Basis(xx, yy, zz), mid + Vector3(0, hmax * 0.5, 0))
			areas[z].add_child(cs)
			count += 1
			i = j
	for ci in Geo.CHAMBERS.size():
		var ch: Dictionary = Geo.CHAMBERS[ci]
		var c: Vector3 = ch["c"]
		var hf: Vector2 = ch["half"]
		var cs2 := CollisionShape3D.new()
		var bs2 := BoxShape3D.new()
		bs2.size = Vector3(hf.x * 2.0 + 1.0, float(ch["roof"]) + 0.5, hf.y * 2.0 + 1.0)
		cs2.shape = bs2
		cs2.transform = Transform3D(Basis(Vector3.UP, float(ch["yaw"])), c + Vector3(0, float(ch["roof"]) * 0.5, 0))
		areas["big"].add_child(cs2)
		count += 1
	for b in geo.bays:
		var c2: Vector3 = b[0]
		var z2 := zone_at(c2 + Vector3(0, 1.2, 0))
		var cs3 := CollisionShape3D.new()
		var bs3 := BoxShape3D.new()
		bs3.size = Vector3(float(b[3]) * 2.0 + 0.6, float(b[4]) + 0.5, float(b[3]) * 2.0 + float(b[2]) * 2.0 + 0.6)
		cs3.shape = bs3
		var dv: Vector3 = b[1]
		cs3.transform = Transform3D(Basis(Vector3.UP.cross(dv).normalized(), Vector3.UP, dv), c2 + Vector3(0, float(b[4]) * 0.5, 0))
		areas[z2].add_child(cs3)
		count += 1
	_zone_count = count


var _zone_count := 0


# ------------------------------------------------------------------ checks and reports

func _report() -> void:
	var ms := Time.get_ticks_msec() - _t_build
	var tot := 0.0
	for k in geo.n_edges():
		tot += float(geo.e_s1[k]) - float(geo.e_s0[k])
	var nodes := {}
	for k in geo.n_edges():
		for nd in [geo.e_a[k], geo.e_b[k]]:
			var ci: int = Geo.chamber_of(nd)
			nodes["C%d" % ci if ci >= 0 else nd] = true
	var ends := 0
	for nd in Geo.NODES:
		if str(nd).begins_with("D"):
			ends += 1
	var nsets := 0
	for l in sets:
		nsets += (l as Array).size()
	var line := "MINELAYOUT edges=%d centreline=%.0fm loops=%d dead_ends=%d chambers=3 spawns=%d sets=%d lamps=%d tris=%d fill_boxes=%d mesh_ms=%d build_ms=%d" % [
		geo.n_edges(), tot, geo.n_edges() - nodes.size() + 1, ends, geo.spawn.size(), nsets, lamp_pos.size(), geo.tris.size() / 3, _fill_count, int(geo.stats.get("ms_total", 0)), ms]
	if _chk_on or OS.has_environment("GP_PERF") or OS.has_environment("GP_BUILDTIME"):
		print(line)
		print("MINEMESH ", geo.stats)
		print("MINESETS failed ", _set_fail)
		print("MINETIME ms ", ", ".join(_ticks))
		for l2 in geo.log_lines:
			print(l2)
	if _chk_on:
		print("MINEHASH ", _hash())
		check_alignment()
		_layout_checks()


## A hash of everything that must be the same on every peer: the skin, the spawns, the placed things.
func _hash() -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_MD5)
	hc.update((geo.verts as PackedVector3Array).to_byte_array())
	hc.update((geo.tris as PackedInt32Array).to_byte_array())
	var buf := PackedFloat32Array()
	for sp in geo.spawn:
		buf.append_array([sp.x, sp.y, sp.z])
	for n in nav.find_children("*", "", true, false) + deco.find_children("*", "", true, false):
		if n is Node3D:
			var t := (n as Node3D).global_transform if (n as Node3D).is_inside_tree() else (n as Node3D).transform
			buf.append_array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.y.y, t.basis.z.z])
		if n is CollisionShape3D and (n as CollisionShape3D).shape is BoxShape3D:
			var bsz: Vector3 = ((n as CollisionShape3D).shape as BoxShape3D).size
			buf.append_array([bsz.x, bsz.y, bsz.z])
	hc.update(buf.to_byte_array())
	return hc.finish().hex_encode()


## The alignment check: every logged thing against the skin it should touch (all contacts by
## ray on the real mesh), clear of the rock, square to the tunnel, upright, and the walk lane.
func check_alignment() -> void:
	var viol := 0
	var by := {}
	var lines: Array = []
	var kinds := {}
	var agg := {}
	for id in deco_log.size():
		var r: Dictionary = deco_log[id]
		var kind: String = r["kind"]
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var issues := _check_one(id, r)
		for iss in issues:
			viol += 1
			by[kind] = int(by.get(kind, 0)) + 1
			var ik: String = kind + " " + str(iss[0])
			if not agg.has(ik):
				agg[ik] = [0, 0.0, []]
			agg[ik][0] += 1
			agg[ik][1] = maxf(float(agg[ik][1]), absf(float(iss[1])))
			if (agg[ik][2] as Array).size() < 3:
				(agg[ik][2] as Array).append("%.3f@%s" % [iss[1], str((r["xf"] as Transform3D).origin.snapped(Vector3.ONE * 0.01))])
	var lane := _lane_check()
	for ik in agg:
		lines.append("MINECHECK %s n=%d max=%.3f e.g. %s" % [ik, agg[ik][0], agg[ik][1], " ".join(agg[ik][2])])
	for l in lines:
		print(l)
	for l in lane[1]:
		print(l)
	print("MINECHECK total=%d violations=%d lane_violations=%d by kind %s" % [deco_log.size(), viol, lane[0], str(by)])
	print("MINECHECK kinds %s" % str(kinds))


func _check_one(id: int, r: Dictionary) -> Array:
	var out: Array = []
	var xf: Transform3D = r["xf"]
	var half: Vector3 = r["half"]
	var embed: float = r.get("embed", 0.0)
	for c in r.get("c", []):
		var t: String = c[0]
		if t == "floor":
			var p: Vector3 = c[1]
			var off: float = c[2] if c.size() > 2 else 0.0
			var f: float = geo.ray(p + Vector3(0, 0.1, 0), p - Vector3(0, 0.8, 0))
			var gap := 9.0
			if f >= 0.0:
				gap = (p.y - off) - (geo.hit_p as Vector3).y
			if absf(gap) > 0.02:
				out.append(["floor_gap", gap])
		elif t == "roof":
			var p2: Vector3 = c[1]
			var f2: float = geo.ray(p2 - Vector3(0, 0.4, 0), p2 + Vector3(0, 0.8, 0))
			var gap2 := 9.0
			if f2 >= 0.0:
				gap2 = (geo.hit_p as Vector3).y - p2.y
			if absf(gap2) > 0.02 + embed:
				out.append(["roof_gap", gap2])
		elif t == "rooftop":
			var mn := 9.0
			for q in c[1]:
				var qp: Vector3 = q
				var f3: float = geo.ray(qp - Vector3(0, 0.5, 0), qp + Vector3(0, 1.5, 0))
				var g := 9.0
				if f3 >= 0.0:
					g = (geo.hit_p as Vector3).y - qp.y
				mn = minf(mn, g)
			if mn < -0.02 or mn > 0.02:
				out.append(["roof_contact", mn])
		elif t == "wall":
			var p3: Vector3 = c[1]
			var dir: Vector3 = (c[2] as Vector3).normalized()
			var f4: float = geo.ray(p3 - dir * 0.3, p3 + dir * 0.5)
			var gap4 := 0.5
			if f4 >= 0.0:
				gap4 = f4 * 0.8 - 0.3
			if gap4 > 0.02 or gap4 < -embed - 0.02:
				out.append(["wall_gap", gap4])
		elif t == "sup":
			var sid: int = c[2]
			if sid < 0 or sid >= deco_log.size():
				out.append(["support_missing", 0.0])
				continue
			var s: Dictionary = deco_log[sid]
			var q2: Vector3 = (s["xf"] as Transform3D).affine_inverse() * (c[1] as Vector3)
			var sh: Vector3 = s["half"]
			var dq := q2.abs() - sh
			var d := Vector3(maxf(dq.x, 0.0), maxf(dq.y, 0.0), maxf(dq.z, 0.0)).length() + minf(maxf(dq.x, maxf(dq.y, dq.z)), 0.0)
			if absf(d) > 0.02:
				out.append(["support_gap", d])
	# clear of the rock
	if not r.get("free", false) and embed < 0.5:
		var ctr := xf.origin
		var anchor := _anchor(ctr)
		if anchor == Vector3.INF:
			out.append(["no_open_anchor", geo.sdf(ctr)])
		else:
			var e := embed + 0.015
			var worst := 0.0
			for sx in [-1.0, 0.0, 1.0]:
				for sy in [-1.0, 0.0, 1.0]:
					for sz in [-1.0, 0.0, 1.0]:
						if sx == 0.0 and sy == 0.0 and sz == 0.0:
							continue
						var lp := Vector3(sx * maxf(half.x - e, half.x * 0.3), sy * maxf(half.y - e, half.y * 0.3), sz * maxf(half.z - e, half.z * 0.3))
						var wp := xf * lp
						var f5: float = geo.ray(ctr, wp)
						if f5 >= 0.0:
							worst = maxf(worst, (1.0 - f5) * ctr.distance_to(wp))
			if worst > 0.0:
				out.append(["in_rock", worst])
	# square to the tunnel
	if r.has("yaw"):
		var y: Array = r["yaw"]
		var ax: Vector3 = xf.basis * (y[0] as Vector3)
		ax.y = 0.0
		var exp_dir := Vector3.ZERO
		if y[1] is Vector3:
			exp_dir = y[1]
		else:
			var nr: Array = _ring_on(xf.origin, r.get("edges", []))
			if int(nr[0]) >= 0:
				exp_dir = geo.ring_r(nr[0], nr[1]) if y[1] == "r" else geo.ring_th(nr[0], nr[1])
		if exp_dir != Vector3.ZERO and ax.length() > 0.01:
			var ang := rad_to_deg(acos(clampf(absf(ax.normalized().dot(exp_dir.normalized())), 0.0, 1.0)))
			if ang > float(y[2]):
				out.append(["yaw_deg", ang])
				if OS.has_environment("GP_MINEDBG"):
					var nr2: Array = _ring_on(xf.origin, r.get("edges", []))
					print("MINEDBG yaw %s axis %s exp %s ring %s %s" % [r["kind"], str(ax.normalized()), str(exp_dir), str(nr2), str(geo.ring_o(nr2[0], nr2[1]))])
	if r.has("up"):
		var u: Array = r["up"]
		var ax2: Vector3 = (xf.basis * (u[0] as Vector3)).normalized()
		var ang2 := rad_to_deg(acos(clampf(ax2.dot(Vector3.UP), -1.0, 1.0)))
		if ang2 > float(u[1]):
			out.append(["tilt_deg", ang2])
	return out


## The nearest ring to p on one of the given edges (any edge if none given): [edge, ring].
func _ring_on(p: Vector3, edges: Array) -> Array:
	if edges.is_empty():
		return geo.nearest_ring(p)
	var best := [-1, 0]
	var bd := 1e9
	for ei in edges:
		for i in geo.n_rings(ei):
			var d: float = (geo.ring_o(ei, i) as Vector3).distance_squared_to(p - Vector3(0, p.y - float(geo.e_fy[ei][i]), 0))
			if d < bd:
				bd = d
				best = [ei, i]
	return best


## An open point from which p can be seen without crossing the rock (INF if none).
func _anchor(p: Vector3) -> Vector3:
	var cands: Array = []
	var fy := _floor_y(p + Vector3(0, 0.3, 0))
	cands.append(Vector3(p.x, fy + 1.3, p.z))
	var nr: Array = geo.nearest_ring(p)
	if int(nr[0]) >= 0:
		cands.append(geo.ring_o(nr[0], nr[1]) + Vector3(0, 1.3, 0))
	var ci: int = geo.chamber_at(p, 0.5)
	if ci >= 0:
		cands.append((Geo.CHAMBERS[ci]["c"] as Vector3) + Vector3(0, 2.0, 0))
	for a in cands:
		var av: Vector3 = a
		if geo.sdf(av) < -0.2 and geo.ray(av, p) < 0.0:
			return av
	return Vector3.INF


## The walk lane: along every tunnel, every 0.5 m, the widest free stretch across it at walking
## height, after the solid things on the floor, must be 1.3 m or more.
func _lane_check() -> Array:
	var solid_by_edge := {}
	for id in deco_log.size():
		var r: Dictionary = deco_log[id]
		if r.get("solid", false):
			var nr: Array = geo.nearest_ring((r["xf"] as Transform3D).origin)
			if int(nr[0]) >= 0:
				solid_by_edge.get_or_add(int(nr[0]), []).append(id)
	var bad := 0
	var lines: Array = []
	var minw := 99.0
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		for i in n:
			var o: Vector3 = geo.ring_o(ei, i)
			if geo.e_inch[ei][i] != 0 or _in_chamber(o, 0.5) or _near_junction(o, 3.0):
				continue
			var th: Vector3 = geo.ring_th(ei, i)
			var r: Vector3 = geo.ring_r(ei, i)
			var ul := 9.0
			var ur := 9.0
			for v in [0.15, 0.6, 1.2, 1.75]:
				ur = minf(ur, _wall(o + Vector3(0, v, 0), r))
				ul = minf(ul, _wall(o + Vector3(0, v, 0), -r))
			var occ: Array = []
			for id in solid_by_edge.get(ei, []):
				var rr: Dictionary = deco_log[id]
				var xf: Transform3D = rr["xf"]
				if xf.origin.distance_to(o) > 3.5:
					continue
				var h: Vector3 = rr["half"]
				var smin := 99.0
				var smax := -99.0
				var umin := 99.0
				var umax := -99.0
				var vmin := 99.0
				var vmax := -99.0
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						for sz in [-1.0, 1.0]:
							var q := xf * (h * Vector3(sx, sy, sz)) - o
							smin = minf(smin, q.dot(th))
							smax = maxf(smax, q.dot(th))
							umin = minf(umin, q.dot(r))
							umax = maxf(umax, q.dot(r))
							vmin = minf(vmin, q.y)
							vmax = maxf(vmax, q.y)
				if smin <= 0.0 and smax >= 0.0 and vmax > 0.1 and vmin < 1.8:
					occ.append([umin, umax, rr["kind"]])
			occ.sort_custom(func(a, b): return a[0] < b[0])
			var best := 0.0
			var cur := -ul
			for oc in occ:
				if float(oc[0]) > cur:
					best = maxf(best, minf(float(oc[0]), ur) - cur)
				cur = maxf(cur, float(oc[1]))
			best = maxf(best, ur - cur)
			minw = minf(minw, best)
			if best < 1.3:
				bad += 1
				if lines.size() < 30:
					var od := ""
					for oc in occ:
						od += "%s[%.2f,%.2f] " % [oc[2], oc[0], oc[1]]
					lines.append("MINECHECK lane %s-%s ring %d free %.2f at %s walls [%.2f, %.2f] %s" % [geo.e_a[ei], geo.e_b[ei], i, best, str(o.snapped(Vector3.ONE * 0.1)), -ul, ur, od])
	lines.append("MINECHECK lane minimum %.2f m" % minw)
	return [bad, lines]


## Clear width and height along every tunnel, the start area, and the zones at a few spots.
func _layout_checks() -> void:
	var w_bad := 0
	var h_bad := 0
	var wmin := 99.0
	var hmin := 99.0
	var straight := 0.0
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		for i in n:
			var o: Vector3 = geo.ring_o(ei, i)
			if geo.e_inch[ei][i] != 0:
				continue
			var r: Vector3 = geo.ring_r(ei, i)
			var w := 99.0
			for v in [0.3, 1.0, 1.8]:
				w = minf(w, _wall(o + Vector3(0, v, 0), r) + _wall(o + Vector3(0, v, 0), -r))
			var h := 99.0
			for u in [-0.6, 0.0, 0.6]:
				h = minf(h, _roof_y(o + r * u + Vector3(0, 0.5, 0)) - o.y)
			wmin = minf(wmin, w)
			hmin = minf(hmin, h)
			if w < 2.0:
				w_bad += 1
			if h < 2.5:
				h_bad += 1
		# the longest nearly straight run (sight lines)
		var a := 0
		for b in range(2, n):
			var pa: Vector3 = geo.ring_o(ei, a)
			var pb: Vector3 = geo.ring_o(ei, b)
			var dev := 0.0
			for k in range(a, b):
				var pk: Vector3 = geo.ring_o(ei, k)
				var t := clampf((pk - pa).dot(pb - pa) / maxf((pb - pa).length_squared(), 1e-6), 0.0, 1.0)
				dev = maxf(dev, pk.distance_to(pa.lerp(pb, t)))
			if dev > 0.5:
				a = b - 1
			straight = maxf(straight, (b - a) * Geo.STEP)
	print("MINELAYOUT clear width min %.2f (%d rings < 2.0), clear height min %.2f (%d rings < 2.5), longest straight %.1f m" % [wmin, w_bad, hmin, h_bad, straight])
	for p in [Vector3(0, 1.2, 4), Vector3(20, 1.2, -3.8), Vector3(46, 1.2, -6), Vector3(-30, 1.2, -6)]:
		print("MINEZONE %s -> %s" % [str(p), zone_at(p)])
	for sp in geo.spawn:
		var fy := _floor_y(sp + Vector3(0, 0.5, 0))
		var room := 99.0
		for a2 in 8:
			var d := Vector3(cos(a2 * TAU / 8.0), 0, sin(a2 * TAU / 8.0))
			room = minf(room, _wall(Vector3(sp.x, fy + 0.5, sp.z), d))
		if room < 2.85:
			print("MINELAYOUT spawn %s has only %.2f m of floor round it" % [str(sp.snapped(Vector3.ONE * 0.1)), room])


## The navmesh, once baked: one region (no islands), every spawn routes to the start, every
## tunnel covered.
func _nav_check(world: Node3D) -> void:
	if nav.navigation_mesh == null or nav.navigation_mesh.get_polygon_count() == 0 or nav.is_baking():
		world.get_tree().create_timer(1.0).timeout.connect(_nav_check.bind(world))
		return
	for reg in [nav, nav_smart]:
		if reg == null or reg.navigation_mesh == null:
			continue
		var nm: NavigationMesh = reg.navigation_mesh
		var vs := nm.get_vertices()
		var parent := PackedInt32Array()
		parent.resize(nm.get_polygon_count())
		for i in parent.size():
			parent[i] = i
		# polygons are joined where they share an edge (two vertices), as the navigation server joins them
		var owner := {}
		for pi in nm.get_polygon_count():
			var poly := nm.get_polygon(pi)
			for k in poly.size():
				var ka := Vector3i((vs[poly[k]] * 20.0).round())
				var kb := Vector3i((vs[poly[(k + 1) % poly.size()]] * 20.0).round())
				var key := [ka, kb] if str(ka) < str(kb) else [kb, ka]
				var sk := str(key)
				if owner.has(sk):
					var a := _uf(parent, pi)
					var b := _uf(parent, owner[sk])
					if a != b:
						parent[a] = b
				else:
					owner[sk] = pi
		var comp := {}
		for pi in parent.size():
			var rt := _uf(parent, pi)
			comp[rt] = int(comp.get(rt, 0)) + 1
		var sizes: Array = comp.values()
		sizes.sort()
		sizes.reverse()
		print("MINENAV %s polygons=%d regions=%d sizes=%s" % [reg.name, nm.get_polygon_count(), comp.size(), str(sizes.slice(0, 8))])
		var shown := {}
		for pi in parent.size():
			var rt := _uf(parent, pi)
			if int(comp[rt]) < int(sizes[0]) and not shown.has(rt):
				shown[rt] = true
				var poly := nm.get_polygon(pi)
				var pv := ""
				for vi in poly:
					pv += str(vs[vi].snapped(Vector3.ONE * 0.05)) + " "
				print("MINENAV   island of %d at %s" % [comp[rt], pv])
	var map_rid: RID = nav.get_navigation_map()
	var worst := 0.0
	var detours := 0
	var lens: Array = []
	for sp in geo.spawn:
		var path := NavigationServer3D.map_get_path(map_rid, sp, Vector3(0, 0, 4), true)
		var plen := 0.0
		for k in range(1, path.size()):
			plen += path[k - 1].distance_to(path[k])
		var end_d: float = path[path.size() - 1].distance_to(Vector3(0, 0, 4)) if path.size() > 0 else 999.0
		var cl := NavigationServer3D.map_get_closest_point(map_rid, sp)
		worst = maxf(worst, end_d)
		lens.append(int(plen))
		# a route much longer than the tunnels' own (graph distance to the chamber, then across it)
		# means a passage on the way is shut
		var nr: Array = geo.nearest_ring(sp)
		var expect: float = geo.ring_gdist(nr[0], nr[1]) + 16.0 if int(nr[0]) >= 0 else plen
		if plen > expect * 1.3 + 6.0:
			print("MINENAV spawn %s takes a detour: %.0f m against about %.0f m" % [str(sp.snapped(Vector3.ONE * 0.1)), plen, expect])
			detours += 1
		if end_d > 0.6 or cl.distance_to(sp) > 0.6:
			print("MINENAV spawn %s: path ends %.1f m from the start, nearest navmesh %.2f m off" % [str(sp.snapped(Vector3.ONE * 0.1)), end_d, cl.distance_to(sp)])
	# every tunnel passable end to end (along itself, not round a loop)
	var shut := 0
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var ia := int((float(geo.e_s0[ei]) + 1.5) / Geo.STEP)
		var ib := mini(int((float(geo.e_s1[ei]) - 1.5) / Geo.STEP), n - 1)
		if geo.e_b[ei] == "D7":
			ib = n - 1 - 10
		if ib - ia < 4:
			continue
		var pa: Vector3 = geo.ring_o(ei, ia)
		var pb: Vector3 = geo.ring_o(ei, ib)
		var pth3 := NavigationServer3D.map_get_path(map_rid, pa, pb, true)
		var pl3 := 0.0
		for k in range(1, pth3.size()):
			pl3 += pth3[k - 1].distance_to(pth3[k])
		var along := (ib - ia) * Geo.STEP
		if pth3.size() < 2 or pl3 > along * 1.25 + 3.0 or pth3[pth3.size() - 1].distance_to(pb) > 0.8:
			shut += 1
			print("MINENAV tunnel %s-%s not passable end to end: path %.0f m for %.0f m" % [geo.e_a[ei], geo.e_b[ei], pl3, along])
	print("MINENAV tunnels passable %d/%d" % [geo.n_edges() - shut, geo.n_edges()])
	# and from every way into the start chamber across it to the start
	var mouths_ok := 0
	var mouths := 0
	for ei in geo.n_edges():
		for end in [0, 1]:
			var nd: String = geo.e_a[ei] if end == 0 else geo.e_b[ei]
			if Geo.chamber_of(nd) != 0:
				continue
			mouths += 1
			var i0: int = 0 if end == 0 else geo.n_rings(ei) - 1
			var pm: Vector3 = geo.ring_o(ei, i0)
			var pth4 := NavigationServer3D.map_get_path(map_rid, pm, Vector3(0, 0, 4), true)
			var pl4 := 0.0
			for k in range(1, pth4.size()):
				pl4 += pth4[k - 1].distance_to(pth4[k])
			if pth4.size() >= 2 and pl4 <= pm.distance_to(Vector3(0, 0, 4)) * 1.4 + 4.0:
				mouths_ok += 1
			else:
				print("MINENAV the way in from %s takes %.0f m to the start" % [nd, pl4])
	print("MINENAV chamber mouths open to the start %d/%d" % [mouths_ok, mouths])
	lens.sort()
	print("MINENAV spawns=%d all_reach=%s detours=%d path lengths %s" % [geo.spawn.size(), str(worst <= 0.6), detours, str(lens)])
	var miss := 0
	var tot := 0
	for ei in geo.n_edges():
		var n: int = geo.n_rings(ei)
		var i := 0
		while i < n:
			var o: Vector3 = geo.ring_o(ei, i)
			if geo.e_inch[ei][i] == 0 and not (geo.e_b[ei] == "D7" and i > geo.n_rings(ei) - 9):
				tot += 1
				var cl2 := NavigationServer3D.map_get_closest_point(map_rid, o + Vector3(0, 0.1, 0))
				if Vector2(cl2.x, cl2.z).distance_to(Vector2(o.x, o.z)) > 0.6 or absf(cl2.y - o.y) > 0.7:
					miss += 1
					if miss <= 12:
						print("MINENAV uncovered %s-%s ring %d at %s (nearest %s)" % [geo.e_a[ei], geo.e_b[ei], i, str(o.snapped(Vector3.ONE * 0.1)), str(cl2.snapped(Vector3.ONE * 0.1))])
			i += 4
	print("MINENAV coverage %d/%d centreline points" % [tot - miss, tot])


## Debug (--minewatch): every 5 s, where the dead are (which tunnel, how far from the nearest
## player) and how many have reached one; and on each one's first arrival, where it came from.
func _watch(world: Node3D) -> void:
	var tree := world.get_tree()
	tree.create_timer(5.0).timeout.connect(_watch.bind(world))
	var players := tree.get_nodes_in_group("player")
	if players.is_empty():
		return
	var pp: Vector3 = (players[0] as Node3D).global_position
	var near := 0
	var where := {}
	for e in tree.get_nodes_in_group("enemy"):
		var ep: Vector3 = (e as Node3D).global_position
		if not e.has_meta("mw_from"):
			var nr0: Array = geo.nearest_ring(ep)
			e.set_meta("mw_from", "%s-%s" % [geo.e_a[nr0[0]], geo.e_b[nr0[0]]] if int(nr0[0]) >= 0 else "?")
		var d := ep.distance_to(pp)
		if d < 2.5:
			near += 1
			if not e.has_meta("mw_reached"):
				e.set_meta("mw_reached", true)
				print("MINEWATCH t=%.0f a %s from %s reached the player at %s" % [Time.get_ticks_msec() / 1000.0, str(e.get("etype")), str(e.get_meta("mw_from")), str(pp.snapped(Vector3.ONE * 0.1))])
		var nr: Array = geo.nearest_ring(ep)
		var k := "C" if geo.chamber_at(ep) >= 0 else ("%s-%s" % [geo.e_a[nr[0]], geo.e_b[nr[0]]] if int(nr[0]) >= 0 else "?")
		where[k] = int(where.get(k, 0)) + 1
	print("MINEWATCH t=%.0f enemies=%d at_player=%d where=%s" % [Time.get_ticks_msec() / 1000.0, tree.get_nodes_in_group("enemy").size(), near, str(where)])


func _uf(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


## Debug: the layout as JSON (tunnel rings every 1 m, spawns, lamps, solids) for a top-down plot.
func _dump(path: String) -> void:
	var out := {"edges": [], "spawn": [], "bays": [], "bumps": [], "lamps": [], "solids": []}
	for k in geo.n_edges():
		var pts := []
		var i := 0
		while i < geo.n_rings(k):
			pts.append([geo.e_ox[k][i], geo.e_oz[k][i], geo.e_fy[k][i], geo.e_w[k][i], geo.e_h[k][i], geo.e_inch[k][i]])
			i += 2
		out["edges"].append({"a": geo.e_a[k], "b": geo.e_b[k], "t": geo.e_type[k], "pts": pts})
	for sp in geo.spawn:
		out["spawn"].append([sp.x, sp.z, sp.y])
	for b in geo.bays:
		out["bays"].append([(b[0] as Vector3).x, (b[0] as Vector3).z, b[3]])
	for b in geo.bumps:
		out["bumps"].append([(b[0] as Vector3).x, (b[0] as Vector3).z])
	for lp in lamp_pos:
		out["lamps"].append([(lp as Vector3).x, (lp as Vector3).z])
	for cs in _solids.get_children():
		var t: Transform3D = (cs as Node3D).transform
		out["solids"].append([t.origin.x, t.origin.z])
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out))
		f.close()
