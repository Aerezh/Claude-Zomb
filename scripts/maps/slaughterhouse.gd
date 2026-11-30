extends "res://scripts/map.gd"
## THE SLAUGHTERHOUSE: a pig slaughterhouse shut down mid-shift with everything
## still inside. You start in the receiving bay, its shutters down. A long tiled
## corridor (the spine) runs east-west past every room. North of it: the holding
## pens, a sheet-metal hall of galvanised pens where the pigs died where they
## stood and rotted, lit by a few dish lamps hanging off the trusses; the kill
## floor, two meat rails of hanging carcasses over troughs of congealed blood,
## bloody butcher benches, severed limbs, pools of blood across the tiles; and
## the rendering pit, grated walkways ten metres over a floor buried under
## thousands of dead pigs. South: the scalding room, the freezer (no light at
## all, rails of frozen carcasses), the offal room, the changing room and the
## office. Every walkable floor is at y 0 (the walkways included): one flat
## navmesh, no stairs. Low rooms have solid ceiling slabs up to TOP, so the
## Lich's roof ray and the Shade's perch scan see a real ceiling.
## Sound: every room is a reverb zone (Area3D buses AbBig .. AbFreezer) and the
## map answers Sfx's zone_at / surface_at; fly emitters sit at the carcasses.

const TOP := 11.0
const PIT_Y := -12.6        # (integrator: was -10; now the pile's top is ~10 m under the walkways, as asked)
const PIT := Rect2(30, -50, 32, 38)            # the pit interior (x, z, w, d)
const WT := 0.4                                # wall core thickness
const SK := 0.015                              # skins sit this far inside a room
const PROPS_PATH := "res://scripts/maps/slaughter_props.gd"
const SlaughterFx = preload("res://scripts/maps/slaughter_fx.gd")

## id: r = interior Rect2(x0, z0, w, d); ceil = clear height; roof = a big room's roof
## (else a solid slab to TOP); zone = reverb zone; lich = Lich visual-roof key; floor and
## wall finishes; cores = the walls (n e s w) this room builds; pass = "x"/"z" for a
## passage (it builds only its two long sides; its rect runs through both rooms' walls)
const ROOMS := {
	"bay": {"r": Rect2(-11, -4, 22, 18), "ceil": 6.0, "roof": false, "zone": "room", "lich": "", "floor": "concrete", "wall": "sheet", "cores": "esw"},
	"spine": {"r": Rect2(-58, -8, 121, 3.6), "ceil": 3.8, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "dado", "cores": "nesw"},
	"pens": {"r": Rect2(-58, -50, 42, 41.6), "ceil": 9.0, "roof": true, "zone": "big", "lich": "slaughter_hall", "floor": "soiled", "wall": "sheet", "cores": "new"},
	"plant": {"r": Rect2(-15.6, -50, 5.2, 14), "ceil": 3.6, "roof": false, "zone": "small", "lich": "", "floor": "concrete", "wall": "tile", "cores": "ns"},
	"stun": {"r": Rect2(-15.6, -34, 5.2, 8), "ceil": 3.6, "roof": false, "zone": "small", "lich": "", "floor": "tile", "wall": "tile", "cores": "ns"},
	"gate": {"r": Rect2(-16, -14, 6, 4), "ceil": 4.0, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "sheet", "pass": "x"},
	"kill": {"r": Rect2(-10, -50, 36, 41.6), "ceil": 10.0, "roof": true, "zone": "big", "lich": "slaughter_kill", "floor": "tile", "wall": "sheet", "cores": "new"},
	"pitpass": {"r": Rect2(26, -35, 4, 4), "ceil": 3.6, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "sheet", "pass": "x"},
	"pit": {"r": Rect2(30, -50, 32, 38), "ceil": 9.0, "roof": true, "zone": "pit", "lich": "slaughter_pit", "floor": "grate", "wall": "sheet", "cores": "nesw"},
	"pitsouth": {"r": Rect2(44, -12, 4, 4), "ceil": 3.6, "roof": false, "zone": "corridor", "lich": "", "floor": "grate", "wall": "sheet", "pass": "z"},
	"scald": {"r": Rect2(-34, -4, 19, 16), "ceil": 5.5, "roof": false, "zone": "room", "lich": "slaughter_scald", "floor": "tile", "wall": "tile", "cores": "esw"},
	"freezer": {"r": Rect2(-58, -4, 20, 24), "ceil": 4.4, "roof": false, "zone": "freezer", "lich": "", "floor": "frost", "wall": "frost", "cores": "esw"},
	"offal": {"r": Rect2(15, -4, 16, 14), "ceil": 4.2, "roof": false, "zone": "room", "lich": "", "floor": "tile", "wall": "tile", "cores": "esw"},
	"change": {"r": Rect2(35, -4, 14, 12), "ceil": 3.4, "roof": false, "zone": "small", "lich": "", "floor": "tile", "wall": "tile", "cores": "esw"},
	"office": {"r": Rect2(53, -4, 10, 10), "ceil": 3.2, "roof": false, "zone": "small", "lich": "", "floor": "tile", "wall": "office", "cores": "esw"},
	"p_scald": {"r": Rect2(-15, 2, 4, 4), "ceil": 3.0, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "tile", "pass": "x"},
	"p_offal": {"r": Rect2(11, 4, 4, 4), "ceil": 3.0, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "tile", "pass": "x"},
	"p_freeze": {"r": Rect2(-38, 4, 4, 4), "ceil": 3.0, "roof": false, "zone": "freezer", "lich": "", "floor": "frost", "wall": "frost", "pass": "x"},
	"p_change": {"r": Rect2(31, 0, 4, 3), "ceil": 2.8, "roof": false, "zone": "corridor", "lich": "", "floor": "tile", "wall": "tile", "pass": "x"},
}

## Openings (all open, no doors): r covers the wall(s) it cuts; pass = the passage it belongs to.
const DOORS := [
	{"id": "D1", "r": Rect2(-2.5, -4.4, 5, 0.4), "h": 3.4},
	{"id": "D2", "r": Rect2(-15, 2, 4, 4), "h": 3.0, "pass": "p_scald"},
	{"id": "D3", "r": Rect2(11, 4, 4, 4), "h": 3.0, "pass": "p_offal"},
	{"id": "D4", "r": Rect2(-26, -4.4, 4, 0.4), "h": 3.0},
	{"id": "D5", "r": Rect2(-38, 4, 4, 4), "h": 3.0, "pass": "p_freeze"},
	{"id": "D6", "r": Rect2(-50, -4.4, 4, 0.4), "h": 3.0},
	{"id": "D7", "r": Rect2(-40, -8.4, 4, 0.4), "h": 3.4},
	{"id": "D8", "r": Rect2(-56, -8.4, 4, 0.4), "h": 3.4},
	{"id": "D9", "r": Rect2(-16, -14, 6, 4), "h": 4.0, "pass": "gate"},
	{"id": "D9s", "r": Rect2(-16, -31.2, 0.4, 2.4), "h": 2.6},
	{"id": "D9k", "r": Rect2(-10.4, -31.2, 0.4, 2.4), "h": 2.6},
	{"id": "D10", "r": Rect2(-10.4, -41.2, 0.4, 2.4), "h": 2.6},
	{"id": "D11", "r": Rect2(6, -8.4, 4, 0.4), "h": 3.6},
	{"id": "D12", "r": Rect2(20, -8.4, 4, 0.4), "h": 3.6},
	{"id": "D13", "r": Rect2(26, -35, 4, 4), "h": 3.6, "pass": "pitpass"},
	{"id": "D14", "r": Rect2(44, -12, 4, 4), "h": 3.6, "pass": "pitsouth"},
	{"id": "D15", "r": Rect2(24, -4.4, 4, 0.4), "h": 3.0},
	{"id": "D16", "r": Rect2(31, 0, 4, 3), "h": 2.8, "pass": "p_change"},
	{"id": "D17", "r": Rect2(37, -4.4, 3, 0.4), "h": 2.6},
	{"id": "D18", "r": Rect2(55, -4.4, 3, 0.4), "h": 2.6},
]

## Meat-rail segments [a, b] (rail top): the kill floor (2), the scald room, the freezer (3).
const RAILS := [
	[Vector3(2, 3.6, -46), Vector3(2, 3.6, -12)], [Vector3(14, 3.6, -46), Vector3(14, 3.6, -12)],
	[Vector3(-32, 4.8, 3.5), Vector3(-22, 4.8, 3.5)],
	[Vector3(-53, 3.4, 0), Vector3(-53, 3.4, 17)], [Vector3(-48, 3.4, 0), Vector3(-48, 3.4, 17)], [Vector3(-43, 3.4, 0), Vector3(-43, 3.4, 17)],
]

## The pit's walkways (x0, x1, z0, z1), every deck top at y 0.
const WALKS := [
	[30.0, 36.0, -36.0, -30.0], [36.0, 43.0, -34.5, -31.5], [43.0, 49.0, -36.0, -30.0], [49.0, 56.0, -34.5, -31.5],
	[56.0, 62.0, -36.0, -30.0], [44.5, 47.5, -44.0, -36.0], [44.5, 47.5, -30.0, -18.0], [43.0, 49.0, -50.0, -44.0],
	[43.0, 49.0, -18.0, -12.0],
]

var fly_spots: Array = []        # {"pos": Vector3, "vol": dB, "big": bool}, see Sfx.set_fly_spots
var amb_spots := {"squeal": [], "grunt": [], "machine": [], "chain": [], "drip": []}
var fall_points: Array[Vector3] = []
var SP = null                    # the props library (slaughter_props.gd), or null: placeholders
var _occ: Array = []             # [Vector3, radius] kept clear while scattering
var _ndecals := 0
var _carcass_spots: Array = []   # whole carcasses (lying or hanging) per room, for the fly rule
var _tex := {}
var _mats := {}
var _lights: Array = []          # [OmniLight3D, room id] for the audit
var pit_nodes: Array = []        # the pile's MultiMeshes: shown only near the pit (slaughter_fx.gd)
const PIGS_PATH := "res://scripts/maps/pig_carcass.gd"
var PCS = null                   # the parametric pigs (pig_carcass.gd), or null: the old carcass() path
var pig_nodes: Array = []        # every lying / hanging pig node (meta pig_state, centre)
var _pig_placed: Array = []      # [pos, signature] for roll_distinct (no two neighbours alike)
var _hung_spots: Array = []      # centres of the hanging carcasses (the rails' fly spots follow them)


func build(root: Node3D) -> void:
	rng.seed = 6661
	perch_top = 4.4
	edge = 66.0
	shadow_fade = 14.0
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	root.add_child(nav)
	deco = Node3D.new()
	deco.name = "Deco"
	root.add_child(deco)
	root_node = root
	SP = load(PROPS_PATH) if ResourceLoader.exists(PROPS_PATH) else null
	if SP != null and not (SP as Script).can_instantiate():
		SP = null          # (the library doesn't compile: placeholders, so the map still loads)
	if SP != null and SP.has_method("pigs_begin"):
		SP.call("pigs_begin", root)        # the pig carcasses' registry for this map (pig_carcass.gd)
		PCS = load(PIGS_PATH) if ResourceLoader.exists(PIGS_PATH) else null
		if PCS != null and (not (PCS as Script).can_instantiate() or PCS.meshes() == null):
			PCS = null
	var t0 := Time.get_ticks_msec()
	_floors()
	_walls()
	_ceilings()
	_pit()
	_bay()
	_spine()
	_pens()
	_plant()
	_stun()
	_gate()
	_kill()
	_scald()
	var fz0 := deco.get_child_count()
	_freezer()
	_no_sheen(fz0)
	_offal()
	_change()
	_office()
	_lamps()
	_decals()
	_spawns()
	_fly_merge()
	_boundary()
	_bake_nav(edge)
	if OS.has_environment("GP_BUILDTIME"):
		print("SLAUGHTER build %d ms" % (Time.get_ticks_msec() - t0))
	if _sp_tris_on:
		print("SLSPTRIS ", sp_tris)
	if OS.has_environment("GP_SLLIGHTS"):
		_light_audit()


func ambience() -> String:
	return "slaughterhouse"


## Dark like the mine: no moon, no sky, no ambient. Only its lamps light it.
func tune_env(env: Environment, moon: DirectionalLight3D) -> void:
	env.background_color = Color(0, 0, 0)
	env.ambient_light_energy = 0.0
	env.ambient_light_color = Color(0, 0, 0)
	env.fog_light_color = Color(0.02, 0.012, 0.008)
	env.fog_density = 0.02
	env.volumetric_fog_density = 0.01
	env.volumetric_fog_albedo = Color(0.6, 0.55, 0.45)
	env.volumetric_fog_emission = Color(0, 0, 0)
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_length = 40.0
	env.tonemap_exposure = 1.6
	moon.light_energy = 0.0
	moon.visible = false
	moon.shadow_enabled = false
	if OS.has_environment("GP_SLBRIGHT"):
		# debug: a flat grey ambient to look the layout over (never in play)
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = float(OS.get_environment("GP_SLBRIGHT"))
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR


## Walls hide the rest.
func _batch_range(_centre: Vector3) -> float:
	return 48.0


func populate(world: Node3D) -> void:
	_reverb_zones(world)
	Sfx.cave_map = self
	if Sfx.has_method("set_fly_spots"):
		Sfx.set_fly_spots(fly_spots)
	# the navmesh keeps only its one big connected region (no islands on machine tops or in
	# shut pens for the Lich's and the Shade's random navmesh points), both bakes, every bake
	for reg in [nav, nav_smart]:
		if reg != null and not reg.bake_finished.is_connected(_prune_nav.bind(reg)):
			reg.bake_finished.connect(_prune_nav.bind(reg))
	if not nav.is_baking() and nav.navigation_mesh != null and nav.navigation_mesh.get_polygon_count() > 0:
		_prune_nav(nav)
	var fx := SlaughterFx.new()
	fx.name = "SlaughterFx"
	fx.fall_points = fall_points
	fx.map = self
	world.add_child(fx)
	# failing ballasts buzzing in the pens hall (if the sound is in)
	for p in [Vector3(-50, 5, -38), Vector3(-22, 5, -20), Vector3(-40, 5, -20), Vector3(-4, 6, -42)]:
		_loop_sound(world, "sl_lamp_buzz", p, -16.0, 3.0)


## Drop every navmesh polygon outside the largest connected region (polygons joined by a
## shared vertex, or a vertex at the same place).
func _prune_nav(region: NavigationRegion3D) -> void:
	if not is_instance_valid(region) or region.navigation_mesh == null:
		return
	var nm: NavigationMesh = region.navigation_mesh
	var verts: PackedVector3Array = nm.get_vertices()
	var np := nm.get_polygon_count()
	if np == 0:
		return
	var parent := PackedInt32Array()
	parent.resize(np)
	for i in np:
		parent[i] = i
	var owner := {}
	for i in np:
		for vi in nm.get_polygon(i):
			var k := Vector3i((verts[vi] * 4.0).round())
			if owner.has(k):
				var a := i
				while parent[a] != a:
					a = parent[a]
				var b: int = owner[k]
				while parent[b] != b:
					b = parent[b]
				if a != b:
					parent[a] = b
			else:
				owner[k] = i
	var size := {}
	var root := PackedInt32Array()
	root.resize(np)
	for i in np:
		var r := i
		while parent[r] != r:
			r = parent[r]
		root[i] = r
		size[r] = int(size.get(r, 0)) + 1
	if size.size() <= 1:
		return
	var best := -1
	for r in size:
		if best < 0 or int(size[r]) > int(size[best]):
			best = r
	var keep: Array = []
	for i in np:
		if root[i] == best:
			keep.append(nm.get_polygon(i))
	nm.clear_polygons()
	for pg in keep:
		nm.add_polygon(pg)
	NavigationServer3D.region_set_navigation_mesh(region.get_rid(), nm)
	if OS.has_environment("GP_SLDUMP"):
		print("SLNAV pruned %s: kept %d of %d polygons (%d regions)" % [region.name, keep.size(), np, size.size()])


# ================================================================ queries (Sfx, the Lich)

## The ROOMS id containing p ("pit" at any height), "" outside every room.
func room_at(p: Vector3) -> String:
	for id in ROOMS:
		var r: Rect2 = ROOMS[id]["r"]
		if p.x >= r.position.x and p.x <= r.end.x and p.z >= r.position.y and p.z <= r.end.y:
			if id != "pit" and p.y < -2.0:
				continue
			return id
	return ""


## The reverb zone at p: "big", "pit", "room", "small", "corridor" or "freezer".
func zone_at(p: Vector3) -> String:
	var id := room_at(p)
	if id == "":
		return "pit" if PIT.has_point(Vector2(p.x, p.z)) else "corridor"
	return ROOMS[id]["zone"]


## What the floor is made of at p (footsteps): "concrete", "grate" or "tile".
func surface_at(p: Vector3) -> String:
	var id := room_at(p)
	if id == "bay" or id == "plant":
		return "concrete"
	if id == "pit" or (id == "pitsouth" and p.z < -10.4):
		return "grate"
	return "tile"


## The Lich's visual-roof key at p (lich_const.gd VISUAL_ROOF), "" for none.
func lich_roof_key(p: Vector3) -> String:
	for rl in RAILS:
		var a: Vector3 = rl[0]
		var b: Vector3 = rl[1]
		var a2 := Vector2(a.x, a.z)
		var ab := Vector2(b.x, b.z) - a2
		var t := clampf((Vector2(p.x, p.z) - a2).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if (a2 + ab * t).distance_to(Vector2(p.x, p.z)) <= 1.8:     # (1.2 in the plan: it met a rail crossing it sideways)
			return "slaughter_rail"
	var id := room_at(p)
	if id == "":
		return ""
	return ROOMS[id]["lich"]


# ================================================================ materials and helpers

## A map texture (assets/textures/slaughter), registered with Art at runtime.
func _m(tname: String, tint := Color.WHITE, uv_scale := 1.0, bump := 0.0, uv_mode := 1) -> Material:
	if not Art.tex.has(tname):
		Art.tex[tname] = load("res://assets/textures/slaughter/%s.png" % tname)
	var m: ShaderMaterial = Art.mat(tname, tint, uv_mode, uv_scale)
	if bump > 0.0:
		m.set_shader_parameter("bump", bump)
	return m


func _dtex(tname: String) -> Texture2D:
	if not Art.tex.has(tname):
		Art.tex[tname] = load("res://assets/textures/slaughter/%s.png" % tname)
	return Art.tex[tname]


func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"tile":
			m = _m("sl_tile_floor", Color(0.92, 0.9, 0.86), 1.25, 0.003)
		"soiled":
			m = _m("sl_tile_floor", Color(0.62, 0.56, 0.46), 1.25, 0.003)
		"frost_floor":
			m = _m("sl_tile_floor", Color(0.78, 0.84, 0.9), 1.25, 0.003)
		"concrete":
			m = Art.mat("concrete", Color(0.66, 0.62, 0.55), 1, 0.35)
		"wall_tile":
			m = _m("sl_tile_wall", Color.WHITE, 1.11, 0.002)
		"wall_dark":
			m = _m("sl_tile_wall_dark", Color.WHITE, 1.11, 0.002)
		"sheet":
			m = _m("sl_sheet", Color(0.95, 0.95, 0.95), 0.5, 0.0015)
		"sheet_blood":
			m = _m("sl_sheet_blood", Color(0.95, 0.95, 0.95), 0.5, 0.0015)
		"roof":
			m = _m("sl_sheet", Color(0.35, 0.34, 0.33), 0.5, 0.0015)
		"frost":
			m = _m("sl_frost_panel", Color.WHITE, 0.4167, 0.003)
		"pit_wall":
			m = _m("sl_pit_wall", Color.WHITE, 0.33, 0.008)
		"plaster":
			m = Art.mat("concrete", Color(0.62, 0.58, 0.5), 1, 0.35)
		"ceiling":
			m = Art.mat("concrete", Color(0.42, 0.4, 0.36), 1, 0.35)
		"steel":
			m = Art.mat("metal", Color(0.42, 0.4, 0.38), 1, 1.0)
		"galv":
			m = Art.mat("metal", Color(0.62, 0.62, 0.6), 1, 1.0)
		"trough_steel":
			# the bleeding troughs' lips: brushed steel, light enough to read under the hall lamps
			var ts: ShaderMaterial = Art.mat("metal", Color(0.95, 0.93, 0.88), 1, 1.0).duplicate()
			ts.set_shader_parameter("rough", 0.5)
			ts.set_shader_parameter("spec", 0.45)
			m = ts
		"trough_blood":
			# congealed blood in the troughs: no vertex colours on a plain box (the props'
			# blood_pool multiplies by them), so its own dark-red glossy material
			var tb: ShaderMaterial = Art.mat("white", Color(0.34, 0.04, 0.035), 1, 1.0).duplicate()
			tb.set_shader_parameter("rough", 0.08)
			tb.set_shader_parameter("spec", 0.9)
			m = tb
		"rust":
			m = Art.mat("rust", Color(0.7, 0.6, 0.55), 1, 1.0)
		"black":
			m = Art.mat("white", Color(0.02, 0.02, 0.02), 1, 1.0)
		"glass":
			var g: ShaderMaterial = Art.mat("white", Color(0.03, 0.035, 0.04), 1, 1.0).duplicate()
			g.set_shader_parameter("rough", 0.1)
			g.set_shader_parameter("spec", 0.9)
			m = g
		"water":
			var w: ShaderMaterial = Art.mat("white", Color(0.05, 0.045, 0.04), 1, 1.0).duplicate()
			w.set_shader_parameter("rough", 0.08)
			w.set_shader_parameter("spec", 0.9)
			m = w
		"ice":
			var ic: ShaderMaterial = Art.mat("white", Color(0.72, 0.8, 0.88), 1, 1.0).duplicate()
			ic.set_shader_parameter("rough", 0.15)
			ic.set_shader_parameter("spec", 0.8)
			m = ic
		"grating":
			var s := StandardMaterial3D.new()
			s.albedo_texture = _dtex("sl_grating")
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			s.alpha_scissor_threshold = 0.5
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.metallic = 0.6
			s.roughness = 0.55
			s.uv1_triplanar = true
			s.uv1_world_triplanar = true
			s.uv1_scale = Vector3(2, 2, 2)
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m = s
		_:
			m = _sp_mat(key)
	_mats[key] = m
	return m


## A props-library material (or a plain one while there is no library).
func _sp_mat(key: String) -> Material:
	if SP != null and SP.has_method("mat"):
		var r = SP.call("mat", key)
		if r is Material:
			return r
	return Art.mat("white", Color(0.5, 0.45, 0.42), 1, 1.0)


## Call the props library; while it (or the function) is missing, a placeholder of the
## documented size (pink box: carcasses, brown: benches, grey: everything else).
func _sp(fn: String, args: Array):
	if SP != null and SP.has_method(fn):
		var r = SP.callv(fn, args)
		if _sp_tris_on:
			_sp_count(fn, r)
		return r
	return _placeholder(fn, args)


## Debug (GP_SLTRIS): triangles the props library hands out, per function (each call once).
var _sp_tris_on := OS.has_environment("GP_SLTRIS")
var sp_tris := {}


func _sp_count(fn: String, r) -> void:
	var t := 0
	for p in _parts_of(r):
		if p is Dictionary and p.get("mesh") is Mesh:
			var m: Mesh = p["mesh"]
			for si in m.get_surface_count():
				var a := m.surface_get_arrays(si)
				var idx = a[Mesh.ARRAY_INDEX]
				t += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	var was: Array = sp_tris.get(fn, [0, 0])
	sp_tris[fn] = [int(was[0]) + t, int(was[1]) + 1]


func _placeholder(fn: String, args: Array):
	var col := Color(0.5, 0.5, 0.52)
	var s := Vector3(1, 1, 1)
	var c := Vector3(0, 0.5, 0)
	match fn:
		"carcass", "carcass_low":
			col = Color(0.85, 0.55, 0.55)
			s = Vector3(0.6, 0.5, 1.6)
			c = Vector3(0, 0.25, 0)
		"hanging_carcass":
			col = Color(0.85, 0.55, 0.55)
			s = Vector3(0.55, 1.8, 0.45)
			c = Vector3(0, -0.9, 0)
		"workbench":
			col = Color(0.4, 0.25, 0.15)
			s = Vector3(2.0, 0.9, 0.9)
			c = Vector3(0, 0.45, 0)
		"blood_pool", "blood_frozen":
			col = Color(0.2, 0.02, 0.02)
			s = Vector3(args[0] * 2.0, 0.01, args[0] * 2.0)
			c = Vector3(0, 0.006, 0)
		"pile", "limb_multimesh":
			return []
		"pile_surface_y":
			return float(args[4]) + 2.2
	var mi := Art.bevel_box(s)
	var part := {"mesh": mi, "mat": Art.mat("white", col, 1, 1.0), "xf": Transform3D(Basis(), c)}
	if fn in ["carcass", "carcass_low", "gambrel_hook", "meat_rail", "severed_limb", "pen_section", "feed_trough", "hanging_lamp_cable", "strip_curtain", "offal_heap", "ladder", "chain", "hook_chain"]:
		return [part]
	if fn in ["blood_pool", "blood_frozen", "pile_mound"]:
		return part
	var bulb := {"mesh": Art.bevel_box(Vector3(0.1, 0.1, 0.1)), "mat": null, "xf": Transform3D(Basis(), Vector3(0, -0.25, 0))}
	return {"parts": [part], "size": s, "length": 1.8, "radius": 0.3, "bulb": bulb, "drop": 0.3, "light_offset": Vector3(0, -0.3, 0)}


func _parts_of(r) -> Array:
	if r is Array:
		return r
	if r is Dictionary:
		if r.has("parts"):
			return r["parts"]
		if r.has("mesh"):
			return [r]
	return []


## One MeshInstance3D per part (material_override set, so optimise() merges them).
func _place(parts: Array, xf: Transform3D, parent: Node = null, hang := false) -> Array:
	var out: Array = []
	for p in parts:
		if not (p is Dictionary) or p.get("mesh") == null or p.get("mat") == null:
			continue
		if p.has("pig_state") and SP != null and SP.has_method("pig_node"):
			# a parametric pig carcass (pig_carcass.gd): its own node with levels of detail
			var pn: Node3D = SP.call("pig_node", (parent if parent != null else deco), p, xf * (p.get("xf", Transform3D()) as Transform3D))
			if hang:
				_hang(pn)
			out.append(pn)
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = p["mesh"]
		mi.material_override = p["mat"]
		(parent if parent != null else deco).add_child(mi)
		var pxf: Transform3D = p.get("xf", Transform3D())
		mi.transform = xf * pxf
		if hang:
			_hang(mi)
		out.append(mi)
	return out


func _xf(pos: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), pos)


## An invisible solid block (a prop's collider; on nav, so the dead path round it).
func _solid(size: Vector3, pos: Vector3, yaw := 0.0) -> StaticBody3D:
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
	if size.y < 0.62 and pos.y - size.y * 0.5 > -0.03 and pos.y - size.y * 0.5 < 0.3 and pos.y + size.y * 0.5 > 0.12:
		_nav_hole(size, pos, yaw)
	return sb


## A low solid on the floor (a trough, a heap, a bench seat) is under the navmesh's 0.5 m
## climb, so the bake walks over it, but a zombie cannot step up onto it and stalls at its
## edge. Carve its footprint out of both navmeshes (the bake still widens it by the agent radius).
func _nav_hole(size: Vector3, pos: Vector3, yaw: float) -> void:
	var ob := NavigationObstacle3D.new()
	ob.avoidance_enabled = false
	ob.affect_navigation_mesh = true
	ob.carve_navigation_mesh = false
	ob.height = 1.0
	var b := Basis(Vector3.UP, yaw)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var vs := PackedVector3Array()
	for c in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]:
		vs.append(b * c)
	ob.vertices = vs
	nav.add_child(ob)
	ob.position = Vector3(pos.x, pos.y - size.y * 0.5, pos.z)


## An axis-aligned invisible block between two corners.
func _block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> StaticBody3D:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01 or z1 - z0 < 0.01:
		return null
	return _solid(Vector3(x1 - x0, y1 - y0, z1 - z0), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5))


## A plain non-colliding bevelled box.
func _bx(size: Vector3, pos: Vector3, m: Material, bs := Basis(), parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = m
	(parent if parent != null else deco).add_child(mi)
	mi.transform = Transform3D(bs, pos)
	return mi


## A flat face (quad) centred at c, facing n, w wide (across) and h high (up, or along -z on floors).
var _quads := {}


func _face(c: Vector3, n: Vector3, w: float, h: float, m: Material, parent: Node = null) -> MeshInstance3D:
	var key := "%.3f|%.3f" % [w, h]
	if not _quads.has(key):
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		_quads[key] = q
	var x: Vector3
	var y: Vector3
	if absf(n.y) > 0.9:
		x = Vector3.RIGHT
		y = n.cross(x)
	else:
		y = Vector3.UP
		x = y.cross(n)
	var mi := MeshInstance3D.new()
	mi.mesh = _quads[key]
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else deco).add_child(mi)
	mi.transform = Transform3D(Basis(x, y, n), c)
	return mi


## A rectangle of floor (or, n = DOWN, ceiling) in pieces of at most 6 m (so it batches by cell).
func _flat(r: Rect2, y: float, m: Material, n := Vector3.UP) -> void:
	var nx := maxi(1, ceili(r.size.x / 6.0 - 0.001))
	var nz := maxi(1, ceili(r.size.y / 6.0 - 0.001))
	var w := r.size.x / nx
	var d := r.size.y / nz
	for i in nx:
		for j in nz:
			_face(Vector3(r.position.x + (i + 0.5) * w, y, r.position.y + (j + 0.5) * d), n, w, d, m)


## A strip of wall facing n, from a to b (on the floor line), y0 to y1, in pieces of <= 6 m.
func _wall_strip(a: Vector3, b: Vector3, n: Vector3, y0: float, y1: float, m: Material) -> void:
	var L := a.distance_to(b)
	var H := y1 - y0
	if L < 0.01 or H < 0.01:
		return
	var nu := maxi(1, ceili(L / 6.0 - 0.001))
	var nv := maxi(1, ceili(H / 6.0 - 0.001))
	var dirv := (b - a) / L
	for i in nu:
		for j in nv:
			var c := a + dirv * L * (i + 0.5) / nu
			var f := _face(Vector3(c.x, y0 + H * (j + 0.5) / nv, c.z), n, L / nu, H / nv, m)
			if y1 <= 0.01:
				_hang(f)       # the pit's walls below the walkways (not buried: the pit is down there)
				if y1 < PIT_Y + 3.0:
					f.set_meta("nobatch", true)   # (the concrete under the pile: unmerged, keeps its mark)


## A wall skin in a room's finish: the bands of each finish split at their heights.
func _skin(a: Vector3, b: Vector3, n: Vector3, y0: float, y1: float, kind: String, big := false) -> void:
	var bands: Array
	match kind:
		"sheet":
			# (in the pit the concrete runs 5 cm over the walkway line: a merged chunk of it
			# then never reads as buried to the alignment check)
			var cut := 0.05 if y0 < -0.01 else 0.0
			bands = [[-99.0, cut, "pit_wall"], [cut, 1.8, "sheet_blood"], [1.8, 99.0, "sheet"]]
			if y0 < -0.01:
				# the pit's shaft is sheet metal too: concrete only under the pile, the dried-blood
				# band (1.8 m) at the pile line, where the dead were heaped against it
				var pb := PIT_Y + 2.2
				bands = [[-99.0, pb, "pit_wall"], [pb, pb + 1.8, "sheet_blood"], [pb + 1.8, cut, "sheet"],
					[cut, 1.8, "sheet_blood"], [1.8, 99.0, "sheet"]]
		"tile":
			bands = [[-99.0, 0.3, "wall_dark"], [0.3, 99.0, "wall_tile"]]
		"dado":
			bands = [[-99.0, 1.2, "wall_dark"], [1.2, 99.0, "wall_tile"]]
		"office":
			bands = [[-99.0, 0.3, "wall_dark"], [0.3, 1.2, "wall_tile"], [1.2, 99.0, "plaster"]]
		"frost":
			bands = [[-99.0, 99.0, "frost"]]
		_:
			bands = [[-99.0, 99.0, "wall_tile"]]
	for bd in bands:
		var lo := maxf(y0, float(bd[0]))
		var hi := minf(y1, float(bd[1]))
		if hi - lo > 0.01:
			_wall_strip(a, b, n, lo, hi, _mat(bd[2]))
	if big and y0 < 0.5:
		var L := a.distance_to(b)
		var c := (a + b) * 0.5
		wall_faces.append([Vector3(c.x, 0, c.z) + n * 0.21, n, L, minf(y1, 4.0)])


func _occupied(p: Vector3, r: float) -> bool:
	for o in _occ:
		if Vector2(p.x - o[0].x, p.z - o[0].z).length() < r + float(o[1]):
			return true
	return false


func _keep(p: Vector3, r: float) -> void:
	_occ.append([p, r])


func _seed() -> int:
	return rng.randi() % 1000003


func _floor_decal(tname: String, pos: Vector3, size: Vector3, yaw: float, mod := Color.WHITE) -> void:
	var d := Decal.new()
	d.texture_albedo = _dtex(tname) if tname.begins_with("sl_") else Art.tex[tname]
	d.size = size
	d.modulate = mod
	d.cull_mask = 1
	deco.add_child(d)
	d.position = pos
	d.rotation.y = yaw
	_ndecals += 1


func _wdecal(pos: Vector3, normal: Vector3, tname: String, w: float, h: float) -> void:
	if tname.begins_with("sl_"):
		_dtex(tname)
	_wall_decal(pos, normal, tname, w, h)
	_ndecals += 1


## A fly emitter. vol is the spot's level (Sfx gives a normal spot unit_size 3, so a carcass's
## flies carry 3-5 m across an aisle and fade out by 12 m). keep: exempt from the 2.5 m
## whole-carcass rule (_fly_merge): the offal heaps, the freezer's and the kill floor's rails.
func _fly(pos: Vector3, vol := 1.0, big := false, keep := false) -> void:
	fly_spots.append({"pos": pos, "vol": vol, "big": big, "keep": keep})


# ================================================================ shell: floors, walls, ceilings

func _floors() -> void:
	for id in ROOMS:
		var rm: Dictionary = ROOMS[id]
		var r: Rect2 = rm["r"]
		if id == "pit":
			continue
		_block(r.position.x, r.end.x, -0.5, 0.0, r.position.y, r.end.y)
		match str(rm["floor"]):
			"concrete":
				_flat(r, 0.0, _mat("concrete"))
			"soiled":
				_flat(r, 0.0, _mat("soiled"))
			"frost":
				_flat(r, 0.0, _mat("frost_floor"))
			"grate":
				# the south pit passage: grating over a dark slot by the pit, then tile
				var g := Rect2(r.position.x, r.position.y, r.size.x, 1.6)
				_flat(g, 0.0, _mat("grating"))
				_flat(g, -0.35, _mat("black"))
				_flat(Rect2(r.position.x, r.position.y + 1.6, r.size.x, r.size.y - 1.6), 0.0, _mat("tile"))
			_:
				_flat(r, 0.0, _mat("tile"))
	# under the doorways cut straight through a wall
	for d in DOORS:
		if d.has("pass"):
			continue
		var dr: Rect2 = d["r"]
		_block(dr.position.x, dr.end.x, -0.5, 0.0, dr.position.y, dr.end.y)
		_flat(dr, 0.0, _mat("tile"))


## The doors that cut a core rect (x0..x1, z0..z1), as intervals along its long axis.
func _cuts(x0: float, x1: float, z0: float, z1: float) -> Array:
	var along_x := (x1 - x0) >= (z1 - z0)
	var out: Array = []
	for d in DOORS:
		var r: Rect2 = d["r"]
		var ox := minf(x1, r.end.x) - maxf(x0, r.position.x)
		var oz := minf(z1, r.end.y) - maxf(z0, r.position.y)
		if ox > 0.05 and oz > 0.05:
			if along_x:
				out.append([maxf(x0, r.position.x), minf(x1, r.end.x), float(d["h"])])
			else:
				out.append([maxf(z0, r.position.y), minf(z1, r.end.y), float(d["h"])])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


## A wall core: an invisible collider from y0 to TOP, split round any doorways (lintels above).
func _core(x0: float, x1: float, z0: float, z1: float, y0 := 0.0) -> void:
	if y0 < 0.0:
		_block(x0, x1, y0, 0.0, z0, z1)       # below the floor: never cut
		y0 = 0.0
	var along_x := (x1 - x0) >= (z1 - z0)
	var a := x0 if along_x else z0
	var e := x1 if along_x else z1
	for c in _cuts(x0, x1, z0, z1):
		if along_x:
			_block(a, c[0], y0, TOP, z0, z1)
			_block(c[0], c[1], c[2], TOP, z0, z1)
		else:
			_block(x0, x1, y0, TOP, a, c[0])
			_block(x0, x1, c[2], TOP, c[0], c[1])
		a = c[1]
	if along_x:
		_block(a, e, y0, TOP, z0, z1)
	else:
		_block(x0, x1, y0, TOP, a, e)


func _walls() -> void:
	for id in ROOMS:
		var rm: Dictionary = ROOMS[id]
		var r: Rect2 = rm["r"]
		var x0 := r.position.x
		var x1 := r.end.x
		var z0 := r.position.y
		var z1 := r.end.y
		var y0 := PIT_Y - 0.5 if id == "pit" else 0.0
		var top: float = rm["ceil"]
		# cores
		if rm.has("pass"):
			if rm["pass"] == "x":
				_core(x0 + WT, x1 - WT, z0 - WT, z0)
				_core(x0 + WT, x1 - WT, z1, z1 + WT)
			else:
				_core(x0 - WT, x0, z0 + WT, z1 - WT)
				_core(x1, x1 + WT, z0 + WT, z1 - WT)
		else:
			var cs: String = rm["cores"]
			if "n" in cs:
				_core(x0 - WT, x1 + WT, z0 - WT, z0, y0)
			if "s" in cs:
				_core(x0 - WT, x1 + WT, z1, z1 + WT, y0)
			if "w" in cs:
				_core(x0 - WT, x0, z0, z1, y0)
			if "e" in cs:
				_core(x1, x1 + WT, z0, z1, y0)
		# skins, on every side that faces this room (minus the openings)
		var sides := {"n": [Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(0, 0, 1)],
			"s": [Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, -1)],
			"w": [Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(1, 0, 0)],
			"e": [Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(-1, 0, 0)]}
		for sd in sides:
			if rm.has("pass") and ((rm["pass"] == "x" and (sd == "w" or sd == "e")) or (rm["pass"] == "z" and (sd == "n" or sd == "s"))):
				continue
			var a: Vector3 = sides[sd][0]
			var b: Vector3 = sides[sd][1]
			var n: Vector3 = sides[sd][2]
			_side_skins(id, a + n * SK, b + n * SK, n, y0 + 0.5 if id == "pit" else 0.0, top, str(rm["wall"]), bool(rm["roof"]))
	# the changing room's partition (x 42, a doorway at z 0..2)
	_block(41.9, 42.1, 0.0, 3.4, -4.0, 0.0)
	_block(41.9, 42.1, 0.0, 3.4, 2.0, 8.0)
	_block(41.9, 42.1, 2.3, 3.4, 0.0, 2.0)
	for s in [-1.0, 1.0]:
		var xf: float = 42.0 + s * 0.1 + s * SK
		var n := Vector3(s, 0, 0)
		_skin(Vector3(xf, 0, -4), Vector3(xf, 0, 0), n, 0.0, 3.4, "tile")
		_skin(Vector3(xf, 0, 2), Vector3(xf, 0, 8), n, 0.0, 3.4, "tile")
		_skin(Vector3(xf, 0, 0), Vector3(xf, 0, 2), n, 2.3, 3.4, "tile")
	for zz in [0.0, 2.0]:
		_face(Vector3(42.0, 1.15, zz + (SK if zz == 0.0 else -SK)), Vector3(0, 0, 1.0 if zz == 0.0 else -1.0), 0.2, 2.3, _mat("galv"))
	_face(Vector3(42.0, 2.3 - SK, 1.0), Vector3.DOWN, 0.2, 2.0, _mat("galv"))
	# door trims: steel jambs and lintel soffits in the walls cut straight through
	for d in DOORS:
		if d.has("pass"):
			continue
		var dr: Rect2 = d["r"]
		var h: float = d["h"]
		var gm := _mat("galv")
		if dr.size.x >= dr.size.y:       # through a wall that runs along x
			var dz := dr.size.y
			var cz := dr.get_center().y
			_face(Vector3(dr.position.x + SK, h * 0.5, cz), Vector3.RIGHT, dz, h, gm)
			_face(Vector3(dr.end.x - SK, h * 0.5, cz), Vector3.LEFT, dz, h, gm)
			_face(Vector3(dr.get_center().x, h - SK, cz), Vector3.DOWN, dr.size.x, dz, gm)
		else:
			var dx := dr.size.x
			var cx := dr.get_center().x
			_face(Vector3(cx, h * 0.5, dr.position.y + SK), Vector3.BACK, dx, h, gm)
			_face(Vector3(cx, h * 0.5, dr.end.y - SK), Vector3.FORWARD, dx, h, gm)
			_face(Vector3(cx, h - SK, dr.get_center().y), Vector3.DOWN, dx, dr.size.y, gm)


## The skins of one side of a room from a to b (already set in by SK), minus its doorways.
func _side_skins(id: String, a: Vector3, b: Vector3, n: Vector3, y0: float, top: float, kind: String, big: bool) -> void:
	var along_x := absf(n.z) > 0.5
	var line := a.z - n.z * SK if along_x else a.x - n.x * SK
	var lo := minf(a.x, b.x) if along_x else minf(a.z, b.z)
	var hi := maxf(a.x, b.x) if along_x else maxf(a.z, b.z)
	var holes: Array = []
	for d in DOORS:
		if str(d.get("pass", "")) == id:
			continue
		var r: Rect2 = d["r"]
		if along_x:
			if line < r.position.y - 0.02 or line > r.end.y + 0.02:
				continue
			if minf(hi, r.end.x) - maxf(lo, r.position.x) > 0.05:
				holes.append([maxf(lo, r.position.x), minf(hi, r.end.x), float(d["h"])])
		else:
			if line < r.position.x - 0.02 or line > r.end.x + 0.02:
				continue
			if minf(hi, r.end.y) - maxf(lo, r.position.y) > 0.05:
				holes.append([maxf(lo, r.position.y), minf(hi, r.end.y), float(d["h"])])
	holes.sort_custom(func(p, q): return p[0] < q[0])
	var mk := func(u: float) -> Vector3:
		return Vector3(u, 0, a.z) if along_x else Vector3(a.x, 0, u)
	var cur := lo
	for hl in holes:
		_skin(mk.call(cur), mk.call(hl[0]), n, y0, top, kind, big)
		if top > hl[2] + 0.01:
			_skin(mk.call(hl[0]), mk.call(hl[1]), n, hl[2], top, kind, false)
		if y0 < 0.0:
			_skin(mk.call(hl[0]), mk.call(hl[1]), n, y0, 0.0, kind, false)
		cur = maxf(cur, hl[1])
	_skin(mk.call(cur), mk.call(hi), n, y0, top, kind, big)


func _ceilings() -> void:
	for id in ROOMS:
		var rm: Dictionary = ROOMS[id]
		var r: Rect2 = rm["r"]
		var c: float = rm["ceil"]
		if rm["roof"]:
			_block(r.position.x - WT, r.end.x + WT, c, c + 0.4, r.position.y - WT, r.end.y + WT)
			_flat(r, c - 0.02, _mat("roof"), Vector3.DOWN)
			_trusses(r, c)
		else:
			_block(r.position.x, r.end.x, c, TOP, r.position.y, r.end.y)
			_flat(r, c - SK, _mat("frost") if rm["wall"] == "frost" else _mat("ceiling"), Vector3.DOWN)


## Roof trusses across x every 6 m (bottom chord 0.8 m under the roof), purlins along z.
func _trusses(r: Rect2, c: float) -> void:
	var st := _mat("steel")
	var w := r.size.x
	var cx := r.get_center().x
	var z := r.position.y + 3.0
	while z < r.end.y - 1.0:
		_hang(_bx(Vector3(w, 0.18, 0.16), Vector3(cx, c - 0.8, z), st))
		_hang(_bx(Vector3(w, 0.16, 0.16), Vector3(cx, c - 0.1, z), st))
		var x := r.position.x + 1.5
		var k := 0
		while x < r.end.x - 1.0:
			_hang(_bx(Vector3(0.1, 0.62, 0.1), Vector3(x, c - 0.45, z), st))
			var diag := Basis(Vector3.BACK, 0.42 if k % 2 == 0 else -0.42)
			_hang(_bx(Vector3(0.08, 0.95, 0.08), Vector3(x + 0.75, c - 0.45, z), st, diag))
			x += 1.5
			k += 1
		z += 6.0
	var x2 := r.position.x + 2.0
	while x2 < r.end.x:
		_hang(_bx(Vector3(0.12, 0.12, r.size.y), Vector3(x2, c - 0.08, r.get_center().y), st))
		x2 += 4.0


# ================================================================ the corpse pit

func _pit() -> void:
	var x0 := PIT.position.x
	var x1 := PIT.end.x
	var z0 := PIT.position.y
	var z1 := PIT.end.y
	# the pit floor
	_block(x0, x1, PIT_Y - 0.5, PIT_Y, z0, z1)
	var fl := Rect2(x0, z0, x1 - x0, z1 - z0)
	var before := deco.get_child_count()
	_flat(fl, PIT_Y, _mat("concrete"))
	for i in range(before, deco.get_child_count()):
		_hang(deco.get_child(i))
	# the walkways: grating decks (seen through), colliders, stringers, columns from the floor
	var gm := _mat("grating")
	var st := _mat("steel")
	for wk in WALKS:
		var r := Rect2(wk[0], wk[2], wk[1] - wk[0], wk[3] - wk[2])
		_block(r.position.x, r.end.x, -0.06, 0.0, r.position.y, r.end.y)
		var b0 := deco.get_child_count()
		_flat(r, -0.03, gm)
		var along_x := r.size.x >= r.size.y
		var L := r.size.x if along_x else r.size.y
		var W := r.size.y if along_x else r.size.x
		var ctr := r.get_center()
		# I-beam stringers under both long edges
		for s in [-0.5, 0.5]:
			var off: float = s * (W - 0.12)
			if along_x:
				_bx(Vector3(L, 0.3, 0.12), Vector3(ctr.x, -0.21, ctr.y + off), st)
			else:
				_bx(Vector3(0.12, 0.3, L), Vector3(ctr.x + off, -0.21, ctr.y), st)
		# cross members every 1.5 m
		var k := 0.75
		while k < L:
			if along_x:
				_bx(Vector3(0.1, 0.18, W), Vector3(r.position.x + k, -0.15, ctr.y), st)
			else:
				_bx(Vector3(W, 0.18, 0.1), Vector3(ctr.x, -0.15, r.position.y + k), st)
			k += 1.5
		# columns from the pit floor at the corners (through the pile)
		for cx in [r.position.x + 0.25, r.end.x - 0.25]:
			for cz in [r.position.y + 0.25, r.end.y - 0.25]:
				if absf(cx - x0) < 0.4 or absf(cx - x1) < 0.4 or absf(cz - z0) < 0.4 or absf(cz - z1) < 0.4:
					continue
				_bx(Vector3(0.22, -PIT_Y - 0.35, 0.22), Vector3(cx, (PIT_Y - 0.35) * 0.5, cz), st)
		for i in range(b0, deco.get_child_count()):
			_hang(deco.get_child(i))
	_railings()
	# the ladders up out of the pile (north platform by the north wall, east landing by the east wall)
	var ly := float(_sp("pile_surface_y", [42.4, -49.6, PIT, 4242, PIT_Y]))
	for lp in [[Vector3(42.45, ly - 0.4, -49.9), 0.0], [Vector3(61.9, ly - 0.4, -36.55), PI * 0.5]]:
		var h := -float(lp[0].y) + 1.1
		_place(_parts_of(_sp("ladder", [h])), _xf(lp[0], lp[1]), null, true)
	# the hoist beam across the pit at y 7, a chain and grab hook down into it
	_hang(_bx(Vector3(32.0, 0.36, 0.22), Vector3(46, 7.0, -40), st))
	_hang(_bx(Vector3(0.5, 0.3, 0.5), Vector3(38.0, 6.7, -40), _mat("rust")))
	_place(_parts_of(_sp("hook_chain", [8.5])), _xf(Vector3(38.0, 6.55, -40)), null, true)
	# the carcass chute from the kill floor wall: an inclined steel trough
	var top := Vector3(30.2, 3.0, -44)
	var bot := Vector3(36.5, PIT_Y + 3.6, -44)
	var dir := (bot - top).normalized()
	var bs := Basis(Quaternion(Vector3.RIGHT, dir))
	var mid := (top + bot) * 0.5
	var L2 := top.distance_to(bot)
	_hang(_bx(Vector3(L2, 0.06, 1.2), mid, st, bs))
	for s in [-1.0, 1.0]:
		_hang(_bx(Vector3(L2, 0.45, 0.05), mid + bs.y * 0.2 + Vector3(0, 0, s * 0.6), st, bs))
	_hang(_face(Vector3(30.0 + SK * 2, 3.5, -44), Vector3.RIGHT, 1.3, 1.1, _mat("black")))
	_hang(_bx(Vector3(0.12, 1.3, 1.5), Vector3(30.06, 3.5, -44), _mat("rust")))
	# gore smeared on the chute and the walls below it
	_wdecal(Vector3(30.0, -2.0, -44), Vector3.RIGHT, "sl_smear_0", 2.4, 7.0)
	_wdecal(Vector3(62.0, -3.0, -26), Vector3.LEFT, "sl_smear_1", 2.0, 6.0)
	_wdecal(Vector3(46.0, -3.0, -50.0), Vector3.BACK, "sl_smear_0", 2.2, 6.0)
	_wdecal(Vector3(36.0, -3.5, -12.0), Vector3.FORWARD, "sl_smear_1", 2.0, 5.0)
	# the pile: thousands of carcasses (MultiMeshes) on a mound of fused ones
	var mound = _sp("pile_mound", [PIT, 4242, PIT_Y])
	for mi in _place(_parts_of(mound), Transform3D()):
		_hang(mi)
		(mi as MeshInstance3D).set_meta("nobatch", true)
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if SP != null and SP.has_method("pile"):
		var pile_nodes = SP.call("pile", deco, PIT, 2600, 4242, PIT_Y)
		for n in pile_nodes:
			if n is Node:
				_hang(n)
				pit_nodes.append(n)
	# the pile's colliders (bullets, shells, blood): an 8 x 8 grid, tops on the surface
	var cw := PIT.size.x / 8.0
	var cd := PIT.size.y / 8.0
	for i in 8:
		for j in 8:
			var cx := x0 + (i + 0.5) * cw
			var cz := z0 + (j + 0.5) * cd
			var ty := minf(float(_sp("pile_surface_y", [cx, cz, PIT, 4242, PIT_Y])), PIT_Y + 3.0)
			var pb := _block(cx - cw * 0.5, cx + cw * 0.5, PIT_Y, ty, cz - cd * 0.5, cz + cd * 0.5)
			if pb != null and PCS != null:
				pb.set_meta("pig_pile", true)      # (a bullet into the pile wounds the carcass it hits)
	# swarms over the pile, squeals rising out of it
	for fx in [36.0, 46.0, 56.0]:
		for fz in [-45.0, -31.0, -17.0]:
			_fly(Vector3(fx, PIT_Y + 4.0, fz), -2.0, true)
	for sp in [Vector3(36, PIT_Y + 4.0, -44), Vector3(56, PIT_Y + 4.0, -20), Vector3(50, PIT_Y + 4.0, -40)]:
		amb_spots["squeal"].append(sp)
	amb_spots["drip"].append(Vector3(33, PIT_Y + 3.0, -44))
	amb_spots["chain"].append(Vector3(38, 5, -40))
	for wk in [[33.0, -33.0], [46.0, -33.0], [59.0, -33.0], [46.0, -47.0], [46.0, -15.0]]:
		fall_points.append(Vector3(wk[0], 0.0, wk[1]))


## Railings on every free walkway edge: posts, top and mid rails, a toe board, and a
## collider (1.15 m: the player's jump doesn't clear it). Openings where walkways meet,
## at the walls, and at the tops of the two ladders.
func _railings() -> void:
	# the ladder tops are railed over (a fixed safety bar): an opening in the rail read as an
	# exit but only dropped the player into the pile (the ladders are dressing, not climbable)
	var gaps := []
	for wk in WALKS:
		var x0: float = wk[0]
		var x1: float = wk[1]
		var z0: float = wk[2]
		var z1: float = wk[3]
		for sd in ["n", "s", "w", "e"]:
			var along_x: bool = sd == "n" or sd == "s"
			var line: float = (z0 if sd == "n" else z1) if along_x else (x0 if sd == "w" else x1)
			var lo: float = x0 if along_x else z0
			var hi: float = x1 if along_x else z1
			if (along_x and (absf(line - PIT.position.y) < 0.01 or absf(line - PIT.end.y) < 0.01)) or (not along_x and (absf(line - PIT.position.x) < 0.01 or absf(line - PIT.end.x) < 0.01)):
				continue      # against the pit wall
			var cut: Array = []
			for o in WALKS:
				if o == wk:
					continue
				var ox0: float = o[0]
				var ox1: float = o[1]
				var oz0: float = o[2]
				var oz1: float = o[3]
				if along_x:
					if (absf(oz1 - line) < 0.01 or absf(oz0 - line) < 0.01) and minf(hi, ox1) > maxf(lo, ox0):
						cut.append([maxf(lo, ox0), minf(hi, ox1)])
				else:
					if (absf(ox1 - line) < 0.01 or absf(ox0 - line) < 0.01) and minf(hi, oz1) > maxf(lo, oz0):
						cut.append([maxf(lo, oz0), minf(hi, oz1)])
			for g in gaps:
				if absf(float(g[0]) - (line if not along_x else line)) < 0.01 and ((g[1] == "w" and sd == "w" and absf(line - x0) < 0.01) or (g[1] == "n" and sd == "n")):
					if float(g[2]) >= lo - 0.01 and float(g[3]) <= hi + 0.01:
						cut.append([g[2], g[3]])
			cut.sort_custom(func(p, q): return p[0] < q[0])
			var cur := lo
			var inward := 0.04 if (sd == "n" or sd == "w") else -0.04
			for c in cut:
				_rail_run(along_x, line + inward, cur, float(c[0]))
				cur = maxf(cur, float(c[1]))
			_rail_run(along_x, line + inward, cur, hi)


func _rail_run(along_x: bool, line: float, a: float, b: float) -> void:
	var L := b - a
	if L < 0.3:
		return
	var st := _mat("galv")
	var mid := (a + b) * 0.5
	var p := func(u: float, y: float) -> Vector3:
		return Vector3(u, y, line) if along_x else Vector3(line, y, u)
	var sz := func(l: float, h: float, t: float) -> Vector3:
		return Vector3(l, h, t) if along_x else Vector3(t, h, l)
	_bx(sz.call(L, 0.05, 0.05), p.call(mid, 1.12), st)
	_bx(sz.call(L, 0.04, 0.04), p.call(mid, 0.58), st)
	_bx(sz.call(L, 0.1, 0.012), p.call(mid, 0.05), st)
	var n := maxi(1, ceili(L / 1.5))
	for i in n + 1:
		_bx(Vector3(0.05, 1.15, 0.05), p.call(a + L * i / n, 0.575), st)
	_solid(sz.call(L, 1.15, 0.08), p.call(mid, 0.575))


# ================================================================ room dressing

func _bay() -> void:
	var met := Art.mat("metal", Color(0.45, 0.43, 0.4), 1, 1.0)
	# two roller shutters, down, dented; light leaking under one
	for cx in [-4.5, 4.5]:
		for k in 9:
			var sl := _bx(Vector3(5.0, 0.5, 0.06), Vector3(cx, 0.25 + k * 0.5, 13.94), met)
			sl.rotation.x = rng.randf_range(-0.03, 0.03)
		_bx(Vector3(5.5, 0.5, 0.55), Vector3(cx, 4.75, 13.72), _mat("steel"))
		for s in [-1.0, 1.0]:
			_bx(Vector3(0.14, 4.5, 0.18), Vector3(cx + s * 2.58, 2.25, 13.9), _mat("steel"))
		_bx(Vector3(4.8, 0.035, 0.02), Vector3(cx, 0.025, 13.9), Art.mat("white", Color(0.5, 0.42, 0.3), 1, 1.0, Color(0.5, 0.42, 0.3) if cx > 0 else Color(0.18, 0.15, 0.1)))
	# the drain channel along the south end
	_face(Vector3(0, 0.003, 12.5), Vector3.UP, 20.0, 0.3, _mat("black"))
	_face(Vector3(0, 0.006, 12.5), Vector3.UP, 20.0, 0.3, _mat("grating"))
	# a stack of crates (Shade perch P5), pallets, a meat trolley, hose reels
	var cs = _sp("room_kit", ["crate_stack", _seed()])
	_place(_parts_of(cs), _xf(Vector3(-8.0, 0, 11.0)))
	var csz: Vector3 = cs.get("size", Vector3(1.4, 2.0, 1.2))
	_solid(csz, Vector3(-8.0, csz.y * 0.5, 11.0))
	for pl in [[Vector3(-9.4, 0, -1.8), 0.3], [Vector3(-9.2, 0, 4.6), -0.15], [Vector3(9.3, 0, 3.4), -0.2]]:
		var pr = _sp("room_kit", ["pallet", _seed()])
		_place(_parts_of(pr), _xf(pl[0], pl[1]))
	var tr = _sp("trolley", ["meat", _seed()])
	_place(_parts_of(tr), _xf(Vector3(9.2, 0, -1.6), 0.1))
	var tsz: Vector3 = tr.get("size", Vector3(1.2, 1.6, 0.7))
	_solid(tsz, Vector3(9.2, tsz.y * 0.5, -1.6), 0.1)
	var hr = _sp("room_kit", ["hose_reel", _seed()])
	_place(_parts_of(hr), _xf(Vector3(10.6, 0, 8.6), -PI * 0.5))
	# the pressure washer
	var pw = _sp("machine", ["compressor", _seed()])
	_place(_parts_of(pw), _xf(Vector3(-9.8, 0, 8.0), PI * 0.5))
	var psz: Vector3 = pw.get("size", Vector3(1.6, 1.2, 0.9))
	_solid(psz, Vector3(-9.8, psz.y * 0.5, 8.0), PI * 0.5)
	# a carcass slid off a hand truck by the east shutter
	var ht = _sp("trolley", ["hand_truck", _seed()])
	_place(_parts_of(ht), _xf(Vector3(8.4, 0, 12.6), 0.4))
	_carcass(Vector3(9.2, 0, 11.0), 1.25, 0, 0.55, true, "pens", {"stages": {"bloated": 1}})
	_fly(Vector3(9.0, 0.5, 11.3))
	# enamel placards (no words that mean anything)
	var en := _sp_mat("enamel")
	_bx(Vector3(1.6, 0.42, 0.03), Vector3(0, 3.95, -3.97), en)
	_bx(Vector3(1.6, 0.08, 0.035), Vector3(0, 3.8, -3.965), Art.mat("white", Color(0.45, 0.08, 0.06), 1, 1.0))
	_bx(Vector3(0.03, 0.4, 1.3), Vector3(-10.97, 2.4, 4.0), en)
	_bx(Vector3(0.03, 0.4, 1.3), Vector3(10.97, 2.4, 2.0), en)
	# oil, blood, the drag where carcasses came in
	for i in 6:
		_floor_decal("scorch", Vector3(rng.randf_range(-9, 9), 0.1, rng.randf_range(-3, 13)), Vector3(rng.randf_range(1.5, 3.0), 0.5, rng.randf_range(1.5, 3.0)), rng.randf() * TAU)
	_floor_decal("sl_drag", Vector3(5.5, 0.1, 9.0), Vector3(1.6, 0.6, 7.0), -0.45)
	_floor_decal("sl_drag", Vector3(1.5, 0.1, 0.5), Vector3(1.5, 0.6, 6.0), -0.3, Color(1, 1, 1, 0.7))
	_floor_decal("sl_splat_1", Vector3(8.8, 0.1, 10.6), Vector3(2.6, 0.6, 2.6), 0.5, Color(0.6, 0.6, 0.6))
	_floor_decal("sl_prints", Vector3(-3.5, 0.1, -1.0), Vector3(0.9, 0.6, 4.5), 0.25)
	amb_spots["drip"].append(Vector3(9, 1, 11))


func _spine() -> void:
	# strip curtains (non-colliding) at the freezer and kill-floor doors, and two fire breaks
	_place(_parts_of(_sp("strip_curtain", [4.0, 3.0, _seed()])), _xf(Vector3(-48, 3.0, -4.2)), null, true)
	_place(_parts_of(_sp("strip_curtain", [4.0, 3.6, _seed()])), _xf(Vector3(8, 3.6, -8.2)), null, true)
	for fx in [-14.0, 34.0]:
		for z in [-7.85, -4.55]:
			box(nav, Vector3(0.3, 3.8, 0.3), Vector3(fx, 1.9, z), _mat("steel"))
		_hang(_bx(Vector3(0.3, 0.3, 3.0), Vector3(fx, 3.55, -6.2), _mat("steel")))
		_place(_parts_of(_sp("strip_curtain", [3.0, 3.4, _seed()])), _xf(Vector3(fx, 3.4, -6.2), PI * 0.5), null, true)
	# clutter against the walls, each leaving >= 2.4 m clear
	for tp in [[Vector3(-22, 0, -7.55), 0.0], [Vector3(43, 0, -4.85), PI]]:
		var tr = _sp("trolley", ["meat", _seed()])
		_place(_parts_of(tr), _xf(tp[0], tp[1]))
		var tsz: Vector3 = tr.get("size", Vector3(1.2, 1.6, 0.7))
		_solid(tsz, tp[0] + Vector3(0, tsz.y * 0.5, 0), tp[1])
	# a tipped crate of trotters (limbs: no flies)
	var tb = _sp("room_kit", ["tub_of_limbs", _seed()])
	var tbx := Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 1.45), Vector3(15, 0.3, -7.55))
	_place(_parts_of(tb), tbx)
	_solid(Vector3(0.8, 0.6, 0.6), Vector3(15, 0.3, -7.55), 0.4)
	var limbs: Array = []
	for i in 7:
		limbs.append(["trotter", _xf(Vector3(15.6 + rng.randf_range(0, 1.2), 0, -7.5 + rng.randf_range(-0.3, 0.6)), rng.randf() * TAU)])
	_sp("limb_multimesh", [deco, limbs, _seed()])
	var hr = _sp("room_kit", ["hose_reel", _seed()])
	_place(_parts_of(hr), _xf(Vector3(-6, 0, -7.75)))
	# a fallen gurney
	var gu = _sp("trolley", ["gurney", _seed()])
	_place(_parts_of(gu), Transform3D(Basis(Vector3.UP, 0.05) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(55, 0.45, -7.5)))
	_solid(Vector3(2.0, 0.7, 0.9), Vector3(55, 0.35, -7.5), 0.05)
	# pipes along the north wall and a cable tray along the south, under the ceiling
	var pm := Art.mat("rust", Color(0.65, 0.55, 0.5), 1, 1.0)
	var x := -58.0
	while x < 63.0:
		var L := minf(6.0, 63.0 - x)
		var p1 := cyl(deco, 0.075, L, Vector3(x + L * 0.5, 3.55, -7.78), pm, false, 6)
		p1.rotation.z = PI * 0.5
		_hang(p1)
		var p2 := cyl(deco, 0.05, L, Vector3(x + L * 0.5, 3.35, -7.84), _mat("galv"), false, 6)
		p2.rotation.z = PI * 0.5
		_hang(p2)
		_hang(_bx(Vector3(L, 0.06, 0.32), Vector3(x + L * 0.5, 3.6, -4.62), _mat("galv")))
		x += 6.0
	# blood dragged from the kill floor towards the pit
	for k in 6:
		_floor_decal("sl_drag", Vector3(11.0 + k * 6.0, 0.1, -6.4 + rng.randf_range(-0.4, 0.4)), Vector3(1.4, 0.6, 6.2), PI * 0.5 + rng.randf_range(-0.1, 0.1), Color(1, 1, 1, 0.85 - k * 0.08))
	_floor_decal("sl_prints", Vector3(-2, 0.1, -6.0), Vector3(0.9, 0.6, 4.5), PI * 0.5)
	_floor_decal("sl_splat_2", Vector3(-30, 0.1, -6.5), Vector3(2.0, 0.6, 2.0), 0.0)
	_floor_decal("sl_smear_0", Vector3(-45, 0.1, -6.0), Vector3(1.6, 0.6, 4.0), 1.2)
	for i in 4:
		_floor_decal("scorch", Vector3(rng.randf_range(-56, 61), 0.1, rng.randf_range(-7.5, -4.9)), Vector3(rng.randf_range(1.0, 2.2), 0.5, rng.randf_range(1.0, 2.2)), rng.randf() * TAU)


## A lying carcass with its stain, a collider so the dead walk round it. prof: the room's
## pig profile (pig_carcass.gd PROFILES; over: overrides); variant / rot are only for the old
## carcass() path (no pig meshes). The rng draws are the same either way (the layout after
## it does not move).
func _carcass(p: Vector3, yaw: float, variant: int, rot: float, collide := true, prof := "", over := {}) -> Node3D:
	var seed := _seed()
	var n := _pig_spawn(prof, over, _xf(p, yaw), seed)
	if n == null:
		_place(_parts_of(_sp("carcass", [variant, rot, seed])), _xf(p, yaw))
		if collide:
			_solid(Vector3(0.62, 0.45, 1.5), p + Vector3(0, 0.22, 0), yaw)
		_carcass_spots.append(p)
	else:
		if collide:
			_pig_solid(n, p.y)
		_carcass_spots.append(n.get_meta("centre", p))
	_floor_decal("sl_splat_%d" % (rng.randi() % 4), p + Vector3(0, 0.1, 0), Vector3(2.0, 0.6, 2.4), yaw, Color(0.35, 0.3, 0.22, 0.85))
	return n


## A parametric pig (pig_carcass.gd) rolled from a room profile and unlike every carcass
## within 3 m (roll_distinct), placed with its three levels of detail (never batched). The
## state comes only from the seed (the map rng's), so every co-op peer builds the same pigs.
## Null without the pig system (or with no profile).
func _pig_spawn(prof: String, over: Dictionary, xf: Transform3D, seed: int) -> Node3D:
	if PCS == null or prof == "":
		return null
	var st: Dictionary = PCS.roll_distinct(seed, PCS.profile(prof, over), xf.origin, _pig_placed)
	var n: Node3D = PCS.spawn(deco, st, xf)
	pig_nodes.append(n)
	return n


## A lying pig's collider: a box sized from its pose (collider_for), standing on the floor
## (y0), meta "pig" -> the node, so a bullet that hits it wounds the carcass.
func _pig_solid(n: Node3D, y0: float) -> StaticBody3D:
	var info: Dictionary = PCS.collider_for(n)
	var sz: Vector3 = info["size"]
	var c: Vector3 = info["centre"]
	var yaw := n.transform.basis.orthonormalized().get_euler().y
	var sb := _solid(Vector3(maxf(sz.x, 0.4), clampf(sz.y, 0.3, 0.6), maxf(sz.z, 0.8)), Vector3(c.x, y0 + clampf(sz.y, 0.3, 0.6) * 0.5, c.z), yaw)
	sb.set_meta("pig", n)
	return sb


func _pens() -> void:
	var x0 := -55.0
	var cols := 6
	var cw := 6.0
	# rows: [z0, z1, gate line ("z0"/"z1")]
	var rows := [[-47.0, -39.0, "z0"], [-39.0, -31.0, "z1"], [-27.0, -19.0, "z0"], [-19.0, -11.4, "z1"]]
	# which pens: 18 of 24 with carcasses, 4 with the gate shut, 4 holding feed hoppers
	var ids: Array = range(24)
	var order: Array = []
	while not ids.is_empty():
		order.append(ids.pop_at(rng.randi() % ids.size()))
	var with_dead := {}
	for i in 18:
		with_dead[order[i]] = true
	var hoppers := {}
	for i in range(18, 22):
		hoppers[order[i]] = true
	var shut := {}
	var o2: Array = range(24)
	for i in 4:
		shut[o2.pop_at(rng.randi() % o2.size())] = true
	# fence lines: the bank edges along x, with the gates; the dividers along z
	var galv := _mat("galv")
	for ri in rows.size():
		var row: Array = rows[ri]
		var za: float = row[0]
		var zb: float = row[1]
		for ci in cols:
			var pid: int = ri * cols + ci
			var px0 := x0 + ci * cw
			# the gate side and the other side of this pen
			var gate_z: float = za if row[2] == "z0" else zb
			var back_z: float = zb if row[2] == "z0" else za
			_fence(Vector3(px0, 0, gate_z), cw, false, not shut.has(pid))
			# the back fence is shared with the next row (only build it from one side)
			if (ri == 0 and back_z == -39.0) or (ri == 2 and back_z == -19.0):
				_fence(Vector3(px0, 0, back_z), cw, false, false)
			# a feed trough along the back fence, inside the pen
			var tz := back_z + (0.45 if back_z < gate_z else -0.45)
			_place(_parts_of(_sp("feed_trough", [3.0, _seed()])), _xf(Vector3(px0 + 1.5, 0, tz)))
			_solid(Vector3(3.0, 0.35, 0.5), Vector3(px0 + 3.0, 0.175, tz))
			var pc := Vector3(px0 + cw * 0.5, 0, (za + zb) * 0.5)
			if with_dead.has(pid):
				var n := 1 + rng.randi() % 4
				var placed: Array = []
				var tries := 0
				while placed.size() < n and tries < 40:
					tries += 1
					var p := Vector3(rng.randf_range(px0 + 1.0, px0 + cw - 1.0), 0, rng.randf_range(minf(za, zb) + 1.3, maxf(za, zb) - 1.3))
					var ok := true
					for q in placed:
						if q.distance_to(p) < 1.4:
							ok = false
					if absf(p.x - pc.x) < 1.2 and absf(p.z - gate_z) < 1.6:
						ok = false     # not in the gateway
					if ok:
						placed.append(p)
						_carcass(p, rng.randf() * TAU, rng.randi() % 5, rng.randf_range(0.5, 1.0), true, "pens")
				var g := Vector3.ZERO
				for q in placed:
					g += q
				g /= maxf(1.0, placed.size())
				var best: Vector3 = placed[0] if not placed.is_empty() else pc
				for q in placed:
					if q.distance_to(g) < best.distance_to(g):
						best = q
				_fly((best + g) * 0.5 + Vector3(0, 0.5, 0))
			elif hoppers.has(pid):
				var hp = _sp("machine", ["feed_hopper", _seed()])
				_place(_parts_of(hp), _xf(pc, rng.randf() * TAU))
				var hs: Vector3 = hp.get("size", Vector3(1.8, 3.0, 1.8))
				_solid(Vector3(hs.x, hs.y, hs.z), pc + Vector3(0, hs.y * 0.5, 0))
			# soiled straw and dung
			_floor_decal("sl_straw", pc + Vector3(rng.randf_range(-1, 1), 0.1, rng.randf_range(-1, 1)), Vector3(4.5, 0.6, 4.5), rng.randf() * TAU)
	# the dividers between pens (along z); 3 knocked flat
	var flat := {}
	var o3: Array = range(28)
	for i in 3:
		flat[o3.pop_at(rng.randi() % o3.size())] = true
	var k := 0
	for bank in [[-47.0, -39.0, -31.0], [-27.0, -19.0, -11.4]]:
		for ci in cols + 1:
			var x := x0 + ci * cw
			for half in [[bank[0], bank[1]], [bank[1], bank[2]]]:
				var za2: float = half[0]
				var zb2: float = half[1]
				var is_edge := ci == 0 or ci == cols
				if flat.has(k) and not is_edge:
					var parts := _parts_of(_sp("pen_section", [zb2 - za2, false, _seed()]))
					_place(parts, Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.08), Vector3(x + 0.05, 0.06, za2)))
				else:
					_fence_z(Vector3(x, 0, za2), zb2 - za2)
				k += 1
	# squeals and grunts from the pens
	for i in 8:
		var pid: int = order[i]
		var ri := pid / cols
		var ci := pid % cols
		amb_spots["squeal"].append(Vector3(x0 + ci * cw + 3.0, 0.8, (float(rows[ri][0]) + float(rows[ri][1])) * 0.5))
	for i in 6:
		var pid: int = order[8 + i]
		var ri := pid / cols
		var ci := pid % cols
		amb_spots["grunt"].append(Vector3(x0 + ci * cw + 3.0, 0.5, (float(rows[ri][0]) + float(rows[ri][1])) * 0.5))
	# grime and blood up the hall's walls
	_floor_decal("sl_smear_1", Vector3(-37, 0.1, -29), Vector3(2.0, 0.6, 6.0), PI * 0.5, Color(0.6, 0.55, 0.45, 0.8))
	_floor_decal("sl_drag", Vector3(-24, 0.1, -29), Vector3(1.5, 0.6, 7.0), PI * 0.5, Color(0.7, 0.65, 0.55, 0.8))


## A fence run along x from p (length L): gate = a 2 m opening in the middle, swung open.
func _fence(p: Vector3, L: float, _unused: bool, gate: bool) -> void:
	_place(_parts_of(_sp("pen_section", [L, gate, _seed()])), _xf(p))
	if gate:
		var s := (L - 2.0) * 0.5
		_solid(Vector3(s, 1.15, 0.12), p + Vector3(s * 0.5, 0.575, 0))
		_solid(Vector3(s, 1.15, 0.12), p + Vector3(L - s * 0.5, 0.575, 0))
	else:
		_solid(Vector3(L, 1.15, 0.12), p + Vector3(L * 0.5, 0.575, 0))


func _fence_z(p: Vector3, L: float) -> void:
	_place(_parts_of(_sp("pen_section", [L, false, _seed()])), _xf(p, -PI * 0.5))
	_solid(Vector3(0.12, 1.15, L), p + Vector3(0, 0.575, L * 0.5))


func _plant() -> void:
	var b = _sp("machine", ["boiler", _seed()])
	# boiler and compressor pushed into the north-west corner, side by side: no pocket
	# behind or between them that the player fits in but the navmesh does not reach
	# (a 0.9 m gap behind the boiler was a spot no zombie could ever hit)
	var bs: Vector3 = b.get("size", Vector3(3.0, 2.2, 1.8))
	var bp := Vector3(-15.6 + bs.z * 0.5, 0, -50.0 + bs.x * 0.5)
	_place(_parts_of(b), _xf(bp, PI * 0.5))
	_solid(bs, bp + Vector3(0, bs.y * 0.5, 0), PI * 0.5)
	var c = _sp("machine", ["compressor", _seed()])
	var csz: Vector3 = c.get("size", Vector3(1.6, 1.2, 0.9))
	var cp := Vector3(bp.x + bs.z * 0.5 + csz.z * 0.5, 0, -50.0 + csz.x * 0.5)
	_place(_parts_of(c), _xf(cp, PI * 0.5))
	_solid(csz, cp + Vector3(0, csz.y * 0.5, 0), PI * 0.5)
	# the pipe manifold on the north wall east of the boiler, valves on it
	var pm := Art.mat("rust", Color(0.7, 0.55, 0.45), 1, 1.0)
	for k in 3:
		var pp := cyl(deco, 0.09, 3.4, Vector3(-12.1, 2.2 + k * 0.35, -49.8), pm, false, 6)
		pp.rotation.z = PI * 0.5
		_hang(pp)
		for v in 2:
			var vw := cyl(deco, 0.14, 0.04, Vector3(-13.2 + v * 2.2, 2.2 + k * 0.35, -49.55), _mat("galv"), false, 8)
			vw.rotation.x = PI * 0.5
			_hang(vw)
	# the electrical panel, its door hanging open
	_bx(Vector3(0.25, 1.4, 0.9), Vector3(-10.53, 1.3, -44.0), _mat("galv"))
	_hang(_bx(Vector3(0.9, 1.35, 0.03), Vector3(-10.9, 1.3, -43.15), _mat("galv"), Basis(Vector3.UP, -1.2)))
	# puddles
	for p in [Vector3(-12.5, 0, -42.0), Vector3(-13.6, 0, -38.0)]:
		_face(p + Vector3(0, 0.004, 0), Vector3.UP, rng.randf_range(1.0, 1.8), rng.randf_range(0.8, 1.4), _mat("water"))
	amb_spots["machine"].append(Vector3(-13, 1.2, -47))


func _stun() -> void:
	# the race: tube rails 2.4 m apart, single file through to the kill floor
	for z in [-31.25, -28.75]:
		for y in [0.45, 1.0]:
			_bx(Vector3(5.2, 0.06, 0.06), Vector3(-13.0, y, z), _mat("galv"))
		for x in [-15.0, -13.0, -11.0]:
			_bx(Vector3(0.07, 1.05, 0.07), Vector3(x, 0.52, z), _mat("galv"))
		_solid(Vector3(5.2, 1.1, 0.08), Vector3(-13.0, 0.55, z))
	# the stun box, open, against the north wall
	var sb = _sp("machine", ["stun_box", _seed()])
	_place(_parts_of(sb), _xf(Vector3(-13.0, 0, -32.9)))
	var ssz: Vector3 = sb.get("size", Vector3(2.4, 1.6, 0.9))
	_solid(Vector3(ssz.x, ssz.y, minf(ssz.z, 1.0)), Vector3(-13.0, ssz.y * 0.5, -32.9))
	# the shackling hoist: a chain hanging from the ceiling
	_hang(_bx(Vector3(0.4, 0.3, 0.4), Vector3(-12.2, 3.45, -27.2), _mat("rust")))
	_place(_parts_of(_sp("hook_chain", [1.9])), _xf(Vector3(-12.2, 3.3, -27.2)), null, true)
	_floor_decal("sl_smear_0", Vector3(-13, 0.1, -30), Vector3(1.6, 0.6, 5.0), PI * 0.5)


func _gate() -> void:
	# the steel sliding gate, rolled open on its top track, parked along the north side
	var gt := _bx(Vector3(5.0, 3.5, 0.1), Vector3(-13.0, 1.8, -13.75), _mat("galv"))
	for k in 5:
		_bx(Vector3(0.08, 3.4, 0.14), Vector3(-15.2 + k * 1.1, 1.8, -13.72), _mat("steel"))
	_bx(Vector3(6.0, 0.16, 0.2), Vector3(-13.0, 3.85, -13.8), _mat("steel"))
	_solid(Vector3(5.0, 3.6, 0.18), Vector3(-13.0, 1.8, -13.75))
	for i in 3:
		_floor_decal("scorch", Vector3(-13 + rng.randf_range(-2, 2), 0.1, -12 + rng.randf_range(-1, 1)), Vector3(2.0, 0.5, 1.2), rng.randf() * TAU, Color(0.8, 0.8, 0.8))


func _kill() -> void:
	# reserve the aisles, the doorways and the spawn points
	for p in [Vector3(-3, 0, -47), Vector3(19, 0, -47), Vector3(8, 0, -13)]:
		_keep(p, 2.6)
	for p in [Vector3(8, 0, -9.5), Vector3(22, 0, -9.5), Vector3(-8.5, 0, -12), Vector3(-8.5, 0, -30), Vector3(-8.5, 0, -40), Vector3(24.5, 0, -33)]:
		_keep(p, 2.2)
	for x in [2.0, 14.0]:
		var z := -46.0
		while z <= -12.0:
			_keep(Vector3(x, 0, z), 0.9)
			z += 1.5
	# the two bleed rails, hangers up to the trusses, a rail collider (nothing stands on the hooks)
	var st := _mat("steel")
	var tst := _mat("trough_steel")
	for x in [2.0, 14.0]:
		_place(_parts_of(_sp("meat_rail", [34.0])), _xf(Vector3(x, 3.6, -46), -PI * 0.5), null, true)
		var z := -45.0
		while z < -12.0:
			_hang(_bx(Vector3(0.06, 4.8, 0.06), Vector3(x, 6.8, z), st))
			z += 4.0
		_block(x - 0.06, x + 0.06, 3.5, 4.4, -46, -12)
		# a steel bleeding trough under it, full of congealed blood, in three lengths with
		# gaps at the two cross aisles (integrator: one 34 m trough walled the hall into
		# strips, and zombies pathed over its 0.22 m lip, which they cannot step up)
		for seg in [[-46.0, -32.8], [-27.4, -20.4], [-18.2, -12.0]]:
			var zl: float = seg[1] - seg[0]
			var zc: float = (seg[0] + seg[1]) * 0.5
			_bx(Vector3(1.0, 0.04, zl), Vector3(x, 0.02, zc), tst)
			for s in [-1.0, 1.0]:
				_bx(Vector3(0.04, 0.22, zl), Vector3(x + s * 0.48, 0.11, zc), tst)
			for e in [-1.0, 1.0]:
				_bx(Vector3(1.0, 0.22, 0.04), Vector3(x, 0.11, zc + e * (zl * 0.5 - 0.02)), tst)
			_bx(Vector3(0.92, 0.02, zl - 0.2), Vector3(x, 0.15, zc), _mat("trough_blood"))
			_solid(Vector3(1.0, 0.22, zl), Vector3(x, 0.11, zc))
		for k in 6:
			amb_spots["chain"].append(Vector3(x, 3.4, -45.0 + k * 6.0))
	# the hanging carcasses: gaps at the cross aisles, a few empty hooks hanging crooked
	var slots: Array = []
	for x in [2.0, 14.0]:
		for z in [-45.2, -43.6, -42.0, -40.4, -38.8, -37.2, -35.6, -34.0, -26.2, -24.6, -23.0, -21.4, -17.2, -15.6, -14.0, -12.4]:
			slots.append(Vector3(x, 3.6, z))
	var kinds := ["whole", "split", "gutted"]
	var hung := 0
	var empty := 0
	var picked: Array = []
	var pool: Array = slots.duplicate()
	while hung + empty < 22 and not pool.is_empty():
		var s: Vector3 = pool.pop_at(rng.randi() % pool.size())
		if hung < 18:
			_hanging(s, kinds[rng.randi() % 3], 0.45, "kill_rail")
			hung += 1
		else:
			_hook(s, true)
			empty += 1
	# (the rails' swarms sit on the hung carcass nearest each old spot)
	_fly(_near_hung(Vector3(2, 1.5, -40)), 1.0, false, true)
	_fly(_near_hung(Vector3(14, 1.5, -24)), 1.0, false, true)
	amb_spots["drip"].append(Vector3(2, 0.3, -40))
	amb_spots["drip"].append(Vector3(14, 0.3, -24))
	amb_spots["drip"].append(Vector3(8, 0.3, -29))
	# butcher benches (west and east rows) and round blocks round the central drain
	var benches := [[-7.0, -44.0], [-7.0, -37.0], [-7.0, -22.0], [-7.0, -15.0], [22.0, -44.0], [22.0, -38.0], [22.0, -24.0], [22.0, -16.0]]
	for bp in benches:
		var p := Vector3(bp[0], 0, bp[1])
		var wb = _sp("workbench", ["butcher", _seed()])
		var yaw := PI * 0.5 + rng.randf_range(-0.05, 0.05)
		_place(_parts_of(wb), _xf(p, yaw))
		var ws: Vector3 = wb.get("size", Vector3(2.0, 0.9, 0.9))
		_solid(ws, p + Vector3(0, ws.y * 0.5, 0), yaw)
		_keep(p, 1.5)
	for bp in [Vector3(5.6, 0, -27.4), Vector3(10.6, 0, -26.8), Vector3(8.6, 0, -31.9)]:
		var bl = _sp("workbench", ["block", _seed()])
		_place(_parts_of(bl), _xf(bp, rng.randf() * TAU))
		var bsz: Vector3 = bl.get("size", Vector3(0.7, 0.85, 0.7))
		_solid(bsz, bp + Vector3(0, bsz.y * 0.5, 0))
		_keep(bp, 0.8)
	# machines: dehider (perch P1), hide press (P2), splitting platform (P3), wash cabinet, a hoist
	for mc in [["dehider", Vector3(-6, 0, -18), 0.0], ["hide_press", Vector3(16, 0, -20), 0.0], ["split_platform", Vector3(22, 0, -12), 0.0], ["wash_cabinet", Vector3(-8.6, 0, -29.5), PI * 0.5]]:
		var m = _sp("machine", [mc[0], _seed()])
		_place(_parts_of(m), _xf(mc[1], mc[2]))
		var ms: Vector3 = m.get("size", Vector3(2, 2, 2))
		_solid(ms, mc[1] + Vector3(0, ms.y * 0.5, 0), mc[2])
		_keep(mc[1], maxf(ms.x, ms.z) * 0.6)
		amb_spots["machine"].append(mc[1] + Vector3(0, 1.5, 0))
	_hang(_bx(Vector3(0.5, 0.35, 0.5), Vector3(20.0, 9.0, -30.0), _mat("rust")))
	_place(_parts_of(_sp("hook_chain", [6.4])), _xf(Vector3(20.0, 8.85, -30.0)), null, true)
	# the blood: a great pool round the central drain, two dozen more, smears and drag marks
	var bp0 = _sp("blood_pool", [3.5, _seed()])
	_place(_parts_of(bp0), _xf(Vector3(8, 0, -29)))
	_face(Vector3(8, 0.016, -29), Vector3.UP, 0.5, 0.5, _mat("grating"))
	var pools := 0
	var tries := 0
	while pools < 24 and tries < 300:
		tries += 1
		var p := Vector3(rng.randf_range(-9, 25), 0, rng.randf_range(-49, -10))
		var near_feature := false
		for b in benches:
			if Vector2(p.x - b[0], p.z - b[1]).length() < 3.0:
				near_feature = true
		if absf(p.x - 2.0) < 2.0 or absf(p.x - 14.0) < 2.0 or Vector2(p.x - 8, p.z + 29).length() < 6.0:
			near_feature = true
		if not near_feature and rng.randf() < 0.85:
			continue
		var r := rng.randf_range(0.6, 2.5)
		_place(_parts_of(_sp("blood_pool", [r, _seed()])), _xf(p, rng.randf() * TAU))
		pools += 1
	for i in 20:
		var p := Vector3(rng.randf_range(-9, 25), 0.1, rng.randf_range(-49, -10))
		var tn: String = ["sl_smear_0", "sl_smear_1", "sl_splat_0", "sl_splat_1", "sl_splat_2", "sl_splat_3", "sl_drag"][rng.randi() % 7]
		var sz := rng.randf_range(2.5, 5.5)
		_floor_decal(tn, p, Vector3(sz * (0.6 if "smear" in tn or "drag" in tn else 1.0), 0.6, sz * 1.3), rng.randf() * TAU)
	for i in 4:
		_floor_decal("sl_prints", Vector3(rng.randf_range(-6, 20), 0.1, rng.randf_range(-46, -12)), Vector3(0.9, 0.6, 4.5), rng.randf() * TAU)
	# carcasses on the floor: four heaps by the benches and the pit passage, 22 singles
	for hp in [Vector3(-4.0, 0, -41.0), Vector3(19.0, 0, -41.5), Vector3(23.0, 0, -36.8), Vector3(-4.0, 0, -25.0)]:
		var n := 3 + rng.randi() % 3
		var heap: Array = []
		for i in n:
			var up := i >= 3
			var off := Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7))
			var yaw := rng.randf() * TAU
			var hv: int = [0, 2, 3, 4][rng.randi() % 4]
			var hr := rng.randf_range(0.2, 0.7)
			var hseed := _seed()
			var xf: Transform3D = _xf(hp + off + Vector3(0, 0.38 if up else 0.0, 0), yaw)
			if up:
				xf.basis = xf.basis * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3))
			# a heap is the worst of it: the kill floor's profile, one gore level up; the
			# ones on top lie on their sides or bellies (no legs-up pig balanced on the heap)
			var hn := _pig_spawn("kill_floor", {"gore_bias": 1, "poses_only": ["side_stiff", "side_bent", "belly"]} if up else {"gore_bias": 1}, xf, hseed)
			if hn != null:
				heap.append(hn)
			else:
				_place(_parts_of(_sp("carcass", [hv, hr, hseed])), xf)
		var hsb := _solid(Vector3(2.2, 0.6, 2.2), hp + Vector3(0, 0.3, 0), rng.randf() * TAU)
		if not heap.is_empty():
			hsb.set_meta("pigs", heap)          # (a bullet into the heap wounds the carcass it hits)
		_floor_decal("sl_splat_%d" % (rng.randi() % 4), hp + Vector3(0, 0.1, 0), Vector3(3.6, 0.8, 3.6), rng.randf() * TAU)
		_keep(hp, 1.6)
		_carcass_spots.append(hp)
		_fly(hp + Vector3(0, 0.6, 0))
	var singles: Array = []
	tries = 0
	while singles.size() < 22 and tries < 600:
		tries += 1
		var p := Vector3(rng.randf_range(-8.5, 24.5), 0, rng.randf_range(-48.5, -10.5))
		if _occupied(p, 0.9):
			continue
		_keep(p, 0.9)
		singles.append(p)
		_carcass(p, rng.randf() * TAU, [0, 2, 3, 3, 4][rng.randi() % 5], rng.randf_range(0.1, 0.6), true, "kill_floor")
	for p in singles:
		_fly(p + Vector3(0, 0.5, 0), 0.0)
	# severed limbs, under the benches and the rails and in tubs (no flies at limbs)
	var items: Array = []
	var kinds2 := {"hind_leg": 20, "fore_leg": 16, "trotter": 20, "head": 8, "ribs": 6}
	for kd in kinds2:
		for i in int(kinds2[kd]):
			var c: Vector3
			var r := rng.randf()
			if r < 0.55:
				var b: Array = benches[rng.randi() % benches.size()]
				c = Vector3(b[0] + rng.randf_range(-1.4, 1.4), 0, b[1] + rng.randf_range(-1.6, 1.6))
			elif r < 0.85:
				c = Vector3([2.0, 14.0][rng.randi() % 2] + rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-46, -12))
			else:
				c = Vector3(rng.randf_range(-8, 24), 0, rng.randf_range(-48, -11))
			items.append([kd, _xf(c, rng.randf() * TAU)])
	_sp("limb_multimesh", [deco, items, _seed()])
	for tp in [Vector3(-8.6, 0, -40.6), Vector3(24.6, 0, -27.5)]:
		var tb = _sp("room_kit", ["tub_of_limbs", _seed()])
		_place(_parts_of(tb), _xf(tp, rng.randf() * TAU))
		_solid(Vector3(0.8, 0.5, 0.6), tp + Vector3(0, 0.25, 0))
	# a chute hatch on the east wall (where the unwanted went into the pit)
	_bx(Vector3(0.12, 1.3, 1.5), Vector3(25.94, 1.5, -44), _mat("rust"))
	_face(Vector3(25.86, 1.5, -44), Vector3.LEFT, 1.2, 1.0, _mat("black"))


func _hook(p: Vector3, crooked := false) -> void:
	var xf := _xf(p, rng.randf_range(-0.2, 0.2))
	if crooked:
		xf.basis = xf.basis * Basis(Vector3.RIGHT, rng.randf_range(0.15, 0.35))
	_place(_parts_of(_sp("gambrel_hook", [_seed()])), xf, null, true)


## A carcass hanging from a rail at p (rail top): trolley and gambrel, the body, a collider.
## prof: the room's pig profile (kill_rail, scald_rail, freezer_rail); kind is only for
## the old hanging_carcass() path (no pig meshes).
func _hanging(p: Vector3, kind: String, hook_drop: float, prof := "", over := {}) -> Node3D:
	_hook(p)
	var seed := _seed()
	var hp := p + Vector3(0, -hook_drop, 0)
	var yaw := rng.randf_range(-0.5, 0.5)
	var n := _pig_spawn(prof, over, _xf(hp, yaw), seed)
	var L := 1.8
	var R := 0.3
	var mid := hp - Vector3(0, L * 0.5, 0)
	if n != null:
		_hang(n)
		var info: Dictionary = PCS.collider_for(n)
		R = clampf(float(info["size"].x), 0.2, 0.36)
		L = maxf(float(info["size"].y), 0.6)
		mid = info["centre"]
	else:
		var hc = _sp("hanging_carcass", [kind, seed])
		_place(_parts_of(hc), _xf(hp, yaw), null, true)
		L = hc.get("length", 1.8)
		R = hc.get("radius", 0.3)
		mid = hp - Vector3(0, L * 0.5, 0)
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = R
	cy.height = L
	cs.shape = cy
	sb.add_child(cs)
	nav.add_child(sb)
	sb.position = mid
	if n != null:
		sb.set_meta("pig", n)
	_carcass_spots.append(mid)
	_hung_spots.append(mid)
	return n


## The centre of the hung carcass nearest `want` (at want's height): a rail's fly spot on a
## carcass, wherever the gaps fell. want itself if nothing hangs within 4 m.
func _near_hung(want: Vector3) -> Vector3:
	var best := want
	var bd := 4.0
	for c in _hung_spots:
		var d := Vector2(c.x - want.x, c.z - want.z).length()
		if d < bd:
			bd = d
			best = Vector3(c.x, want.y, c.z)
	return best


func _scald() -> void:
	var tk = _sp("scald_tank", [_seed()])
	_place(_parts_of(tk), _xf(Vector3(-27, 0, 3.5)))
	var ts: Vector3 = tk.get("size", Vector3(8, 1.0, 3))
	_solid(ts, Vector3(-27, ts.y * 0.5, 3.5))
	# two carcasses floating in the scum
	for fp in [[Vector3(-29.2, 0.6, 3.3), 1.4], [Vector3(-25.0, 0.62, 3.8), 1.75]]:
		var fseed := _seed()
		var fxf := Transform3D(Basis(Vector3.UP, fp[1]) * Basis(Vector3.BACK, 0.25), fp[0])
		var fn := _pig_spawn("scald_float", {}, fxf, fseed)
		if fn == null:
			_place(_parts_of(_sp("carcass", [0, 0.8, fseed])), fxf)
		_carcass_spots.append(fp[0])
	_fly(Vector3(-27, 1.3, 3.5))
	# the hoist rail over the tank, two scalded carcasses on it
	_place(_parts_of(_sp("meat_rail", [10.0])), _xf(Vector3(-32, 4.8, 3.5)), null, true)
	for x in [-31.0, -27.0, -23.0]:
		_hang(_bx(Vector3(0.06, 0.75, 0.06), Vector3(x, 5.15, 3.5), _mat("steel")))
	_block(-32, -22, 4.7, 5.5, 3.44, 3.56)
	_hanging(Vector3(-30.0, 4.8, 3.5), "whole", 0.45, "scald_rail")
	_hanging(Vector3(-24.6, 4.8, 3.5), "whole", 0.45, "scald_rail")
	_hook(Vector3(-27.4, 4.8, 3.5), true)
	amb_spots["chain"].append(Vector3(-27, 4.5, 3.5))
	# the dehairing machine (perch P4), a gambrel table, bristles drifted by the drain
	var dh = _sp("dehairer", [_seed()])
	_place(_parts_of(dh), _xf(Vector3(-19, 0, 7)))
	var ds: Vector3 = dh.get("size", Vector3(3, 2.2, 2))
	_solid(ds, Vector3(-19, ds.y * 0.5, 7))
	amb_spots["machine"].append(Vector3(-19, 1.5, 7))
	var tb = _sp("workbench", ["cutting", _seed()])
	_place(_parts_of(tb), _xf(Vector3(-20.5, 0, 0.6)))
	var tsz: Vector3 = tb.get("size", Vector3(3.0, 0.9, 1.0))
	_solid(tsz, Vector3(-20.5, tsz.y * 0.5, 0.6))
	_face(Vector3(-17.5, 0.004, 10.5), Vector3.UP, 0.5, 0.5, _mat("grating"))
	_floor_decal("sl_bristle", Vector3(-17.8, 0.1, 10.2), Vector3(2.4, 0.6, 2.0), 0.3)
	_floor_decal("sl_bristle", Vector3(-22.5, 0.1, 6.5), Vector3(2.0, 0.6, 2.6), 1.1)
	_floor_decal("sl_smear_1", Vector3(-26.5, 0.1, 6.2), Vector3(1.5, 0.6, 4.0), 1.5, Color(0.7, 0.65, 0.6))
	# cold steam pipes along the south wall
	for k in 2:
		var pp := cyl(deco, 0.11, 18.6, Vector3(-24.5, 4.9 - k * 0.3, 11.75), Art.mat("rust", Color(0.7, 0.6, 0.55), 1, 1.0), false, 8)
		pp.rotation.z = PI * 0.5
		_hang(pp)
	amb_spots["drip"].append(Vector3(-27, 1.0, 3.5))


## The metal shader adds a faint sphere-mapped sheen (emission) that shows with no light at all:
## the freezer is meant to be pitch black, so its steel (rails, hooks, trolleys) gets a copy
## of each metal material without it. (Integrator.)
func _no_sheen(from: int) -> void:
	var dull := {}
	for i in range(from, deco.get_child_count()):
		var mi := deco.get_child(i) as MeshInstance3D
		if mi == null:
			continue
		var m := mi.material_override as ShaderMaterial
		if m == null or m.shader != Art.metal_shader:
			continue
		if not dull.has(m):
			var d: ShaderMaterial = m.duplicate()
			d.set_shader_parameter("sheen", 0.0)
			dull[m] = d
		mi.material_override = dull[m]


func _freezer() -> void:
	var st := _mat("steel")
	# three rails (on ceiling channels), 14 frozen carcasses on each, ~15 % fallen off
	var fallen := 0
	for ri in 3:
		var x: float = [-53.0, -48.0, -43.0][ri]
		_place(_parts_of(_sp("meat_rail", [17.0])), _xf(Vector3(x, 3.4, 0), -PI * 0.5), null, true)
		_hang(_bx(Vector3(0.16, 0.2, 17.0), Vector3(x, 4.3, 8.5), st))
		for k in 14:
			var p := Vector3(x, 3.4, 0.7 + k * 1.2)
			if fallen < 6 and rng.randf() < 0.16:
				fallen += 1
				_hook(p, true)
				_carcass(Vector3(x + rng.randf_range(-0.5, 0.5), 0, p.z), rng.randf_range(-0.6, 0.6) + PI * 0.5 * float(rng.randi() % 2), 0, 0.15, true, "freezer_floor")
				continue
			_hanging(p, "split" if rng.randf() < 0.25 else "frozen", 0.45, "freezer_rail")
		# icicles off the rail
		for k in 10:
			var ic := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.025
			cm.bottom_radius = 0.0
			cm.height = rng.randf_range(0.12, 0.35)
			cm.radial_segments = 5
			cm.rings = 1
			ic.mesh = cm
			ic.material_override = _mat("ice")
			deco.add_child(ic)
			ic.position = Vector3(x + rng.randf_range(-0.05, 0.05), 3.35 - cm.height * 0.5, rng.randf_range(0.3, 16.7))
			_hang(ic)
	# frozen blood on the floor
	for i in 10:
		var p := Vector3([-55.5, -50.5, -45.5, -40.5][rng.randi() % 4] + rng.randf_range(-1, 1), 0, rng.randf_range(-2, 19))
		_place(_parts_of(_sp("blood_frozen", [rng.randf_range(0.5, 1.4), _seed()])), _xf(p, rng.randf() * TAU))
	# frost on the floor and crusted up the foot of the walls
	for i in 12:
		_floor_decal("sl_frost_%d" % (i % 2), Vector3(rng.randf_range(-57, -39), 0.1, rng.randf_range(-3, 19)), Vector3(rng.randf_range(2.5, 4.5), 0.6, rng.randf_range(2.5, 4.5)), rng.randf() * TAU)
	for i in 8:
		var side := i % 4
		var pos: Vector3
		var n: Vector3
		match side:
			0:
				pos = Vector3(-58, 0.4, rng.randf_range(-2, 18))
				n = Vector3.RIGHT
			1:
				pos = Vector3(-38, 0.4, rng.randf_range(10, 18))
				n = Vector3.LEFT
			2:
				pos = Vector3(rng.randf_range(-56, -40), 0.4, 20)
				n = Vector3.FORWARD
			_:
				pos = Vector3(rng.randf_range(-56, -52), 0.4, -4)
				n = Vector3.BACK
		_wdecal(pos, n, "sl_frost_%d" % (i % 2), rng.randf_range(2.5, 4.0), 1.4)
	# the heavy insulated door leaves on the scald side, swung open into the freezer
	for lf in [[Vector3(-38.0, 0, 8.0), 1.0], [Vector3(-38.0, 0, 4.0), -1.0]]:
		var hinge: Vector3 = lf[0]
		var dz: float = lf[1]
		var d := Vector3(-sin(0.17), 0, cos(0.17) * dz)
		var ctr := hinge + d * 1.0 + Vector3(-0.12, 1.5, 0)
		var yaw := atan2(-d.z, d.x)
		_bx(Vector3(2.0, 3.0, 0.18), ctr, _mat("frost"), Basis(Vector3.UP, yaw))
		_solid(Vector3(2.0, 3.0, 0.2), ctr, yaw)
	_place(_parts_of(_sp("strip_curtain", [4.0, 3.0, _seed()])), _xf(Vector3(-36.0, 3.0, 6.0), PI * 0.5), null, true)
	# sluggish flies even here; the ice ticks
	# (on the rails' carcasses: x -53 / -48 / -43; kept past the 2.5 m rule, faint)
	_fly(_near_hung(Vector3(-53.0, 1.2, 5.0)), -6.5, false, true)
	_fly(_near_hung(Vector3(-48.0, 1.2, 12.0)), -6.5, false, true)
	_fly(_near_hung(Vector3(-43.0, 1.2, 17.5)), -6.5, false, true)


func _offal() -> void:
	for tp in [[Vector3(17.0, 0, -2.8), 0.1], [Vector3(18.5, 0, -2.9), -0.2], [Vector3(21.8, 0, -3.1), 0.05], [Vector3(29.8, 0, -2.6), 1.5]]:
		var tb = _sp("offal_tub", [_seed()])
		_place(_parts_of(tb), _xf(tp[0], tp[1]))
		var ts: Vector3 = tb.get("size", Vector3(1.0, 0.8, 0.7))
		_solid(ts, tp[0] + Vector3(0, ts.y * 0.5, 0), tp[1])
	# (the slot behind the corner tub fits a player but not the navmesh: shut it)
	_block(29.2, 31.0, 0.0, 1.0, -4.0, -3.05)
	for hp in [Vector3(22.0, 0, 1.5), Vector3(26.0, 0, -1.0)]:
		_place(_parts_of(_sp("offal_heap", [_seed()])), _xf(hp, rng.randf() * TAU))
		_floor_decal("sl_splat_%d" % (rng.randi() % 4), hp + Vector3(0, 0.1, 0), Vector3(2.6, 0.6, 2.6), rng.randf() * TAU, Color(0.8, 0.75, 0.7))
		_fly(hp + Vector3(0, 0.5, 0), 1.0, false, true)   # offal is not a severed limb: flies
	var tb2 = _sp("workbench", ["cutting", _seed()])
	_place(_parts_of(tb2), _xf(Vector3(18.5, 0, 8.8)))
	var t2s: Vector3 = tb2.get("size", Vector3(3.0, 0.9, 1.0))
	_solid(t2s, Vector3(18.5, t2s.y * 0.5, 8.8))
	var tt = _sp("machine", ["tallow_tank", _seed()])
	_place(_parts_of(tt), _xf(Vector3(21.2, 0, 7.0)))
	var tts: Vector3 = tt.get("size", Vector3(1.5, 1.85, 1.5))
	_solid(tts, Vector3(21.2, tts.y * 0.5, 7.0))
	# chutes from the kill floor in the north wall
	for x in [17.5, 20.0]:
		_bx(Vector3(1.0, 1.0, 0.5), Vector3(x, 2.7, -3.75), _mat("galv"))
		_face(Vector3(x, 2.45, -3.49), Vector3.BACK, 0.7, 0.4, _mat("black"))
		_wdecal(Vector3(x, 1.4, -4.0), Vector3.BACK, "sl_smear_%d" % (int(x) % 2), 0.9, 2.2)
		amb_spots["machine"].append(Vector3(x, 2.6, -3.5))
	_face(Vector3(23.5, 0.004, 4.0), Vector3.UP, 0.5, 0.5, _mat("grating"))
	_face(Vector3(27.5, 0.004, 1.0), Vector3.UP, 0.5, 0.5, _mat("grating"))
	amb_spots["drip"].append(Vector3(23.5, 0.3, 4.0))


func _change() -> void:
	# west: lockers, benches, a stained apron and boots
	for i in 3:
		var lk = _sp("room_kit", ["locker_row", _seed()])
		var p := Vector3(36.4 + i * 1.65, 0, 7.7)
		_place(_parts_of(lk), _xf(p, PI))
		var ls: Vector3 = lk.get("size", Vector3(1.6, 1.9, 0.5))
		_solid(ls, p + Vector3(0, ls.y * 0.5, 0), PI)
	var bs = _sp("room_kit", ["bench_seat", _seed()])
	_place(_parts_of(bs), _xf(Vector3(38.5, 0, 5.2)))
	_solid(bs.get("size", Vector3(1.6, 0.45, 0.35)), Vector3(38.5, 0.22, 5.2))
	_bx(Vector3(0.5, 0.9, 0.02), Vector3(35.6, 1.3, 7.2), _sp_mat("cloth"), Basis(Vector3.UP, 0.2))
	for b in [Vector3(39.4, 0.15, 6.3), Vector3(39.7, 0.15, 6.4)]:
		_bx(Vector3(0.12, 0.3, 0.3), b, _sp_mat("rubber"))
	# east: sinks under cracked mirrors, shower stalls, toilet cubicles
	for i in 3:
		var p := Vector3(43.5 + i * 1.0, 0, -3.65)
		var sk = _sp("room_kit", ["sink", _seed()])
		_place(_parts_of(sk), _xf(p))
		_face(Vector3(p.x, 1.6, -3.97), Vector3.BACK, 0.5, 0.6, _mat("glass"))
	for i in 3:
		var p := Vector3(48.45, 0, -2.4 + i * 1.1)
		var sh = _sp("room_kit", ["shower", _seed()])
		_place(_parts_of(sh), _xf(p, -PI * 0.5))
		_solid(Vector3(1.0, 2.2, 1.0), p + Vector3(0, 1.1, 0))
	for i in 2:
		var p := Vector3(45.5 + i * 2.0, 0, 7.55)
		var tl = _sp("room_kit", ["toilet", _seed()])
		_place(_parts_of(tl), _xf(p, PI))
		_bx(Vector3(0.04, 1.7, 1.4), Vector3(p.x - 0.95, 0.95, 7.3), _mat("galv"))
	_bx(Vector3(0.04, 1.7, 1.4), Vector3(48.45, 0.95, 7.3), _mat("galv"))
	# bloody handprints on the tiles
	for hp in [[Vector3(42.0 + 0.12, 1.3, 3.0), Vector3.RIGHT], [Vector3(49.0, 1.2, 4.5), Vector3.LEFT], [Vector3(36.0, 1.5, -4.0), Vector3.BACK], [Vector3(35.0, 1.1, 5.0), Vector3.RIGHT]]:
		_wdecal(hp[0], hp[1], "blood_wall", 0.5, 0.6)


func _office() -> void:
	var dk = _sp("room_kit", ["desk", _seed()])
	_place(_parts_of(dk), _xf(Vector3(60.5, 0, 3.6)))
	var ds: Vector3 = dk.get("size", Vector3(1.5, 0.76, 0.75))
	_solid(ds, Vector3(60.5, ds.y * 0.5, 3.6))
	var ch = _sp("room_kit", ["chair", _seed()])
	_place(_parts_of(ch), _xf(Vector3(60.2, 0, 2.7), 0.6))
	for i in 2:
		var cb = _sp("room_kit", ["cabinet", _seed()])
		var p := Vector3(61.9 - i * 0.55, 0, -3.6)
		_place(_parts_of(cb), _xf(p))
		_solid(cb.get("size", Vector3(0.5, 1.3, 0.6)), p + Vector3(0, 0.65, 0))
	_place(_parts_of(_sp("room_kit", ["corkboard", _seed()])), _xf(Vector3(53.05, 1.2, 1.0), PI * 0.5), null, true)
	_place(_parts_of(_sp("room_kit", ["calendar", _seed()])), _xf(Vector3(57.5, 1.3, 5.97), PI), null, true)
	# papers on the floor
	for i in 14:
		_face(Vector3(rng.randf_range(54, 62), 0.004 + i * 0.0004, rng.randf_range(-3, 5)), Vector3.UP, 0.21, 0.3, _sp_mat("paper")).rotation.y = rng.randf() * TAU
	# a window onto the spine (dark glass, no gap in the wall)
	_face(Vector3(60.5, 1.7, -3.97), Vector3.BACK, 2.6, 1.0, _mat("glass"))
	_face(Vector3(60.5, 1.7, -4.43), Vector3.FORWARD, 2.6, 1.0, _mat("glass"))
	for s in [-1.0, 1.0]:
		_bx(Vector3(2.7, 0.06, 0.08), Vector3(60.5, 1.7 + s * 0.53, -3.98), _mat("steel"))
		_bx(Vector3(2.7, 0.06, 0.08), Vector3(60.5, 1.7 + s * 0.53, -4.42), _mat("steel"))
	# a desk lamp
	_bx(Vector3(0.14, 0.02, 0.14), Vector3(60.9, 0.77, 3.8), _mat("steel"))
	_bx(Vector3(0.02, 0.3, 0.02), Vector3(60.9, 0.93, 3.8), _mat("steel"))
	_bx(Vector3(0.16, 0.1, 0.16), Vector3(60.9, 1.1, 3.7), _sp_mat("enamel"))
	_floor_decal("sl_prints", Vector3(56, 0.1, 0), Vector3(0.9, 0.6, 4.0), 0.7, Color(1, 1, 1, 0.6))


# ================================================================ lights

## A light fitting: the fixture from the props library hung at (light_pos - its light
## offset), a cable up to mount_y if it hangs lower, the emissive bulb, the OmniLight3D.
func _lamp(room: String, kind: String, lp: Vector3, mount_y: float, energy: float, rng_m: float, col: Color, flicker := false, shadow := false, att := 1.0, lit := true) -> void:
	var lm = _sp("hanging_lamp", [kind, _seed()])
	var off: Vector3 = lm.get("light_offset", Vector3(0, -0.3, 0))
	var top := lp - off
	if top.y > mount_y:
		top.y = mount_y
	var lamp_nodes := _place(_parts_of(lm), _xf(top), null, true)
	if mount_y - top.y > 0.05:
		lamp_nodes += _place(_parts_of(_sp("hanging_lamp_cable", [mount_y - top.y])), _xf(Vector3(top.x, mount_y, top.z)), null, true)
	if room == "pens" and kind == "dish":
		_pens_fixture(lamp_nodes, lit)
	if mount_y < 0.0:
		# (the pit's lamps under the walkways: kept out of the merge, which would drop their
		# "hangs" mark and leave a chunk that reads as buried to the alignment check)
		for nd in lamp_nodes:
			(nd as Node).set_meta("nobatch", true)
	var bulb_mi: MeshInstance3D = null
	var bp = lm.get("bulb")
	if bp is Dictionary and bp.get("mesh") != null:
		var b2: Dictionary = bp.duplicate()
		b2["mat"] = Art.mat("white", col * 0.5, 2, 1.0, col * 1.5) if lit else Art.mat("white", Color(0.12, 0.11, 0.1), 2, 1.0)
		var placed := _place([b2], _xf(top), null, true)
		if not placed.is_empty():
			bulb_mi = placed[0]
			if mount_y < 0.0:
				bulb_mi.set_meta("nobatch", true)
	if not lit:
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = att
	l.shadow_enabled = shadow
	l.light_volumetric_fog_energy = 0.4
	deco.add_child(l)
	l.position = top + off
	_lights.append([l, room])
	if flicker:
		flicker_lights.append({"light": l, "base": energy, "bulb": bulb_mi, "mode": "flicker"})


## The pens' dish lamps hang 4 m on their cables in a near-black hall: the shade gets a faint
## glow of its own bulb's light (warm, brighter on a lit lamp) and the cable is thicker and
## greyer, so "hanging fixtures" read as shade-on-a-cable, not floating discs, without
## lighting the hall any more.
var _pens_shade := {}


func _pens_fixture(nodes: Array, lit: bool) -> void:
	var key := "lit" if lit else "dead"
	if not _pens_shade.has(key):
		var sm: ShaderMaterial = (_sp_mat("enamel") as ShaderMaterial).duplicate() if _sp_mat("enamel") is ShaderMaterial else null
		if sm != null:
			sm.set_shader_parameter("emission", Color(0.16, 0.13, 0.08) if lit else Color(0.05, 0.045, 0.035))
		var cm: ShaderMaterial = Art.mat("white", Color(0.4, 0.38, 0.34), 1, 1.0).duplicate()
		cm.set_shader_parameter("emission", Color(0.05, 0.045, 0.04) if lit else Color(0.025, 0.022, 0.02))
		_pens_shade[key] = [sm, cm]
	var mats: Array = _pens_shade[key]
	var enamel := _sp_mat("enamel")
	var plastic := _sp_mat("plastic")
	for nd in nodes:
		var mi := nd as MeshInstance3D
		if mi == null:
			continue
		if mi.material_override == enamel and mats[0] != null:
			mi.material_override = mats[0]
		elif mi.material_override == plastic:
			mi.material_override = mats[1]
			mi.basis = mi.basis * Basis.from_scale(Vector3(2.6, 1.0, 2.6))


func _lamps() -> void:
	var warm := Color(1.0, 0.85, 0.6)
	_lamp("bay", "cage", Vector3(-5, 5.2, 4), 6.0, 2.4, 12.0, warm, false, true)
	_lamp("bay", "cage", Vector3(5, 5.2, 4), 6.0, 2.4, 12.0, warm)
	_lamp("bay", "cage", Vector3(0, 4.4, 12.5), 6.0, 1.2, 8.0, warm, true)
	for x in [-30.0, -12.0, 8.0, 28.0, 52.0]:
		_lamp("spine", "cage", Vector3(x, 3.3, -6.2), 3.8, 1.0, 7.0, Color(1.0, 0.88, 0.65), x == -12.0 or x == 52.0)
	var pens_col := Color(0.95, 0.85, 0.55)
	for x in [-50.0, -40.0, -30.0, -22.0]:
		for z in [-38.0, -20.0]:
			var fl: bool = (x == -50.0 and z == -38.0) or (x == -22.0 and z == -20.0) or (x == -40.0 and z == -20.0)
			_lamp("pens", "dish", Vector3(x, 5.0, z), 9.0, 1.7, 11.0, pens_col, fl, x == -30.0 and z == -20.0, 1.0)
	for dp in [[-45.0, -46.0], [-27.0, -46.0], [-45.0, -12.0], [-35.0, -12.0], [-50.0, -29.0], [-22.0, -29.0]]:
		_lamp("pens", "dish", Vector3(dp[0], 5.0, dp[1]), 9.0, 0.0, 1.0, pens_col, false, false, 1.0, false)
	var kc := Color(1.0, 0.9, 0.75)
	for x in [-4.0, 8.0, 20.0]:
		for z in [-42.0, -29.0, -16.0]:
			if x == 20.0 and z == -42.0:
				continue
			var fl: bool = (x == -4.0 and z == -42.0) or (x == 20.0 and z == -16.0)
			_lamp("kill", "dish", Vector3(x, 6.0, z), 10.0, 2.0, 13.0, kc, fl, x == 8.0 and (z == -29.0 or z == -16.0))
	_lamp("kill", "cage", Vector3(25.5, 3.5, -30), 3.85, 0.9, 6.0, Color(0.9, 0.15, 0.1))
	var pc := Color(0.9, 0.8, 0.6)
	for p in [Vector3(33, 6.9, -33), Vector3(46, 6.9, -33), Vector3(59, 6.9, -33), Vector3(46, 6.9, -47), Vector3(46, 6.9, -15)]:
		_lamp("pit", "dish", p, 9.0, 3.0, 20.0, pc)
	_lamp("pit", "cage", Vector3(30.6, -5.0, -44), -4.65, 1.6, 11.0, pc)
	_lamp("pit", "cage", Vector3(61.4, -5.0, -20), -4.65, 1.6, 11.0, pc)
	# work lamps slung under the walkways, so the pile shows through the grating
	# (integrator: on long leads down toward the pile, now that it lies ~10 m down)
	for p in [Vector3(40, -4.2, -33), Vector3(52, -4.2, -33), Vector3(46, -4.2, -24), Vector3(46, -4.2, -41)]:
		_lamp("pit", "cage", p, -0.36, 2.0, 10.0, pc, p.x == 52.0)
	_hang(_bx(Vector3(0.62, 0.06, 0.06), Vector3(30.31, -4.64, -44), _mat("steel")))
	_hang(_bx(Vector3(0.62, 0.06, 0.06), Vector3(61.69, -4.64, -20), _mat("steel")))
	_hang(_bx(Vector3(0.52, 0.06, 0.06), Vector3(25.76, 3.84, -30), _mat("steel")))
	for p in [Vector3(-25, 4.8, 0), Vector3(-19, 4.8, 8), Vector3(-25, 4.8, 9)]:
		_lamp("scald", "cage", p, 5.5, 1.6, 8.0, warm)
	_lamp("offal", "cage", Vector3(19, 3.8, 0), 4.2, 1.1, 7.0, warm)
	_lamp("offal", "cage", Vector3(27, 3.8, 6), 4.2, 1.1, 7.0, warm, true)
	_lamp("change", "tube", Vector3(38, 3.1, 2), 3.4, 0.9, 6.0, Color(0.85, 0.9, 0.9))
	_lamp("change", "tube", Vector3(46, 3.1, 2), 3.4, 0.9, 6.0, Color(0.85, 0.9, 0.9), true)
	_lamp("office", "tube", Vector3(58, 2.9, 1), 3.2, 1.0, 6.0, Color(0.85, 0.9, 0.9), true)
	_desk_light()
	_lamp("stun", "cage", Vector3(-13, 3.2, -30), 3.6, 0.8, 5.0, Color(0.9, 0.15, 0.1))
	_lamp("plant", "cage", Vector3(-13, 3.2, -44), 3.6, 0.8, 6.0, warm, true)


func _desk_light() -> void:
	var col := Color(1.0, 0.82, 0.55)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.8
	l.omni_range = 5.0
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.4
	deco.add_child(l)
	l.position = Vector3(60.9, 1.0, 3.65)
	_bx(Vector3(0.08, 0.03, 0.08), Vector3(60.9, 1.04, 3.7), Art.mat("white", col * 0.5, 2, 1.0, col * 1.5))
	_lights.append([l, "office"])


## Debug (GP_SLLIGHTS=1): lights per room, the shadow count, the freezer rule.
func _light_audit() -> void:
	var per := {}
	var shadowed := 0
	var bad := 0
	var fz := [Rect2(-58, -4, 20, 24), Rect2(-38, 4, 4, 4)]
	for e in _lights:
		var l: OmniLight3D = e[0]
		per[e[1]] = int(per.get(e[1], 0)) + 1
		if l.shadow_enabled:
			shadowed += 1
		var p := l.position
		for r in fz:
			var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
			var dz := maxf(maxf(r.position.y - p.z, 0.0), p.z - r.end.y)
			var d := sqrt(dx * dx + dz * dz)
			if d < l.omni_range + 0.5:
				bad += 1
				print("SLLIGHT freezer rule broken by %s at %s (%.1f m, range %.1f)" % [e[1], str(p), d, l.omni_range])
	print("SLLIGHT total=%d shadowed=%d freezer_violations=%d per_room=%s decals=%d fly_spots=%d" % [_lights.size(), shadowed, bad, str(per), _ndecals, fly_spots.size()])


# ================================================================ decals, spawns, flies

## Blood splashed up the big rooms' walls: 1-2 splats per 4 m along the band's top, so its
## edge is ragged and higher in places (seeded: the same on every peer).
func _decals() -> void:
	for f in wall_faces:
		var n: Vector3 = f[1]
		var c: Vector3 = f[0] - n * 0.21
		var w: float = f[2]
		var along := Vector3(-n.z, 0, n.x)
		var k := int(w / 4.0)
		for i in k:
			if rng.randf() < 0.6:
				continue
			var p := c + along * ((i + 0.5) * 4.0 - w * 0.5 + rng.randf_range(-1.2, 1.2)) + Vector3(0, rng.randf_range(1.4, 2.1), 0)
			_wdecal(p, n, "sl_splat_%d" % (rng.randi() % 4), rng.randf_range(1.2, 2.2), rng.randf_range(1.2, 1.8))
		if rng.randf() < 0.3:
			_wdecal(c + Vector3(0, 2.5, 0), n, "grime", w * 0.8, 2.5)


func _spawns() -> void:
	spawn_points = [
		Vector3(-52, 0, -44), Vector3(-30, 0, -44), Vector3(-52, 0, -16), Vector3(-24, 0, -29), Vector3(-42, 0, -29),
		Vector3(-3, 0, -47), Vector3(19, 0, -47), Vector3(8, 0, -13),
		Vector3(-13, 0, -44),
		Vector3(46, 0, -47), Vector3(59, 0, -33),
		Vector3(-55.5, 0, 2), Vector3(-50.5, 0, 16), Vector3(-40.5, 0, 0),
		Vector3(-30, 0, 9), Vector3(27, 0, 6), Vector3(46, 0, 4), Vector3(58, 0, 1),
	]


## Fly emitters: only at whole carcasses (within 2.5 m of one; never at limbs), merged
## when closer than 3 m.
func _fly_merge() -> void:
	var kept: Array = []
	for s in fly_spots:
		var p: Vector3 = s["pos"]
		if not s["big"] and not s.get("keep", false):
			var near := false
			for c in _carcass_spots:
				if Vector2(c.x - p.x, c.z - p.z).length() <= 2.5:
					near = true
					break
			if not near:
				continue
		var merged := false
		for k in kept:
			if bool(k["big"]) == bool(s["big"]) and (k["pos"] as Vector3).distance_to(p) < 3.0:
				k["pos"] = ((k["pos"] as Vector3) + p) * 0.5
				k["vol"] = maxf(float(k["vol"]), float(s["vol"]))
				merged = true
				break
		if not merged:
			kept.append(s.duplicate())
	fly_spots = kept


# ================================================================ reverb zones

## One Area3D per zone (Godot's reverb buses), a box per room: a sound made in a room
## is sent to that room's reverb; Sfx adds the listener's own room on top.
func _reverb_zones(world: Node3D) -> void:
	var conf := {"big": ["AbBig", 0.7, 0.3], "pit": ["AbPit", 0.8, 0.35], "room": ["AbRoom", 0.55, 0.35],
		"small": ["AbSmall", 0.6, 0.5], "corridor": ["AbCorridor", 0.5, 0.25], "freezer": ["AbFreezer", 0.15, 0.6]}
	var areas := {}
	for z in conf:
		var ar := Area3D.new()
		ar.name = "Reverb_" + z
		ar.collision_layer = 1
		ar.collision_mask = 0
		ar.monitoring = false
		ar.reverb_bus_enabled = true
		ar.reverb_bus_name = conf[z][0]
		ar.reverb_bus_amount = conf[z][1]
		ar.reverb_bus_uniformity = conf[z][2]
		# Godot sends a 3D player inside a reverb area ONLY to the reverb bus unless the area
		# also overrides the audio bus: without this every positional sound here (zombies,
		# shots, flies) lost its direct sound and arrived as reverb tail alone. The dry path
		# goes to the listener's room reverb bus (Cave), where all of this map's 3D sounds play.
		ar.audio_bus_override = true
		ar.audio_bus_name = "Cave"
		world.add_child(ar)
		areas[z] = ar
	for id in ROOMS:
		var rm: Dictionary = ROOMS[id]
		var r: Rect2 = rm["r"]
		var y0 := PIT_Y - 0.5 if id == "pit" else 0.0
		var y1: float = rm["ceil"]
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(r.size.x, y1 - y0, r.size.y)
		cs.shape = bs
		cs.position = Vector3(r.get_center().x, (y0 + y1) * 0.5, r.get_center().y)
		areas[rm["zone"]].add_child(cs)
