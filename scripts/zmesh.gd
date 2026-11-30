extends RefCounted
## Loads the skinned zombie bodies built by tools/zbuild (from the MakeHuman
## base mesh, CC0): one continuous mesh per body type, weighted to the game's
## twelve body parts, with its painted skin. Each type is loaded once and
## shared. Also cuts a body into one rigid piece per part, for when it comes
## apart (ragdolls, severed limbs).

const PARTS := ["hips", "chest", "head", "jaw", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
const SKIN_SHADER := preload("res://shaders/zskin.gdshader")

static var _cache := {}
static var _mats := {}


## Everything about one body type: "mesh" (skinned ArrayMesh), "meta" (pivots,
## eyes, mouth), and the raw arrays for cutting it into pieces.
static func load_type(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var base := "res://assets/zombies/%s" % kind
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var d := _read(base + ".zmesh", ["skin", "teeth", "eyes"])
	if d.is_empty():
		return {}
	d["meta"] = meta
	_cache[kind] = d
	return d


## A garment for a body type (see enemy.gd ITEMS: tank, tee, shirt, sweater,
## hoodie, coat and its tails, puffer, coveralls, pants, boots, cap, ...), skinned
## to the same twelve parts.
static func load_item(kind: String, item: String) -> Dictionary:
	var key := kind + "/" + item
	if _cache.has(key):
		return _cache[key]
	var d := _read("res://assets/zombies/%s_%s.zmesh" % [kind, item], ["cloth"])
	if not d.is_empty():
		d["meta"] = load_type(kind)["meta"]
	_cache[key] = d
	return d


static func _read(path: String, mats: Array) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "ZMSH":
		push_error("zmesh: can't read " + path)
		return {}
	var nv := f.get_32()
	var counts := [f.get_32(), f.get_32(), f.get_32()]
	f.get_32()
	var pos_b := f.get_buffer(nv * 12)
	var pos := _vec3(pos_b.to_float32_array())
	var nrm := _vec3(f.get_buffer(nv * 12).to_float32_array())
	var uv_b := f.get_buffer(nv * 8)
	var uvf := uv_b.to_float32_array()
	var uv := PackedVector2Array()
	uv.resize(nv)
	for i in nv:
		uv[i] = Vector2(uvf[i * 2], uvf[i * 2 + 1])
	var bones := f.get_buffer(nv * 16).to_int32_array()
	var weights := f.get_buffer(nv * 16).to_float32_array()
	var surfs: Array = []
	for c in counts:
		surfs.append(f.get_buffer(int(c) * 4).to_int32_array())
	# built through an ImporterMesh so the engine can make levels of detail:
	# a zombie across the yard draws a fraction of the triangles of one in your face.
	# Making them costs tens of milliseconds a mesh (a hitch on a zombie's first
	# spawn), so they're made once and kept in lodcache/ (tools/lodcache.gd fills it);
	# a cached mesh is used only if it was made from this same file.
	var used: Array = []
	for si in 3:
		if not (surfs[si] as PackedInt32Array).is_empty():
			used.append(si)
	# (the whole file's checksum: a rebuild that changes anything in it, even with the same
	# counts and positions - the normals, the skinning, the triangles - is a new mesh)
	var sig := FileAccess.get_md5(path)
	var cpath := path.get_base_dir() + "/lodcache/" + path.get_file().get_basename() + ".res"
	var mesh: ArrayMesh = null
	if ResourceLoader.exists(cpath):
		var cm = load(cpath)
		if cm is ArrayMesh and String(cm.get_meta("sig", "")) == sig:
			mesh = cm
	if mesh == null:
		var imp := ImporterMesh.new()
		for si in used:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = pos
			arr[Mesh.ARRAY_NORMAL] = nrm
			arr[Mesh.ARRAY_TEX_UV] = uv
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = weights
			arr[Mesh.ARRAY_INDEX] = surfs[si]
			imp.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		var t0 := Time.get_ticks_msec()
		imp.generate_lods(25.0, 60.0, [])
		mesh = imp.get_mesh()
		mesh.set_meta("sig", sig)
		if OS.has_environment("GP_BUILDTIME"):
			print("ZMESH %s: lods in %d ms" % [path.get_file(), Time.get_ticks_msec() - t0])
		if OS.has_environment("GP_LODCACHE"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cpath.get_base_dir()))
			ResourceSaver.save(mesh, cpath, ResourceSaver.FLAG_COMPRESS)
	for k in used.size():
		mesh.surface_set_material(k, material(mats[mini(int(used[k]), mats.size() - 1)]))
	return {"mesh": mesh, "pos": pos, "nrm": nrm, "uv": uv, "bones": bones, "weights": weights, "surfs": surfs, "pieces": {}, "mats": mats,
		"sig": sig, "cache": path.get_base_dir() + "/lodcache/" + path.get_file().get_basename()}


static func _vec3(a: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(a.size() / 3)
	for i in out.size():
		out[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return out


## The balaclava looks (CUSTOMISE): id -> the name shown. Designs are painted by
## tools/zbuild/balaclava_designs.py over the knit's own UVs.
const BALACLAVAS := [["classic", "CLASSIC"], ["white", "WHITE"], ["skull", "SKULL"], ["demon", "DEMONIC"],
	["blood", "BLOOD TEARS"], ["gold", "GOLDEN TEARS"]]
static var _bala := {}


static func balaclava(look: String) -> ShaderMaterial:
	if _bala.has(look):
		return _bala[look]
	var base := material("cloth_knittile")
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/zombies/bala_designs.json"))
	var d: Dictionary = cfg["designs"].get(look, {})
	if d.is_empty() or (d.get("base") == null and d.get("tex") == null):
		_bala[look] = base
		return base
	var m: ShaderMaterial = base.duplicate()
	if d.get("base") != null:
		var b: Array = d["base"]
		m.set_shader_parameter("has_base", true)
		m.set_shader_parameter("base_col", Color(b[0], b[1], b[2]))
	if d.get("tex") != null:
		var r: Array = cfg["rect"]
		m.set_shader_parameter("has_design", true)
		m.set_shader_parameter("design_tex", load("res://assets/zombies/" + String(d["tex"])))
		m.set_shader_parameter("design_rect", Vector4(r[0], r[1], r[2], r[3]))
		m.set_shader_parameter("design_gloss", float(d.get("gloss", 0.0)))
		m.set_shader_parameter("design_metal", float(d.get("metal", 0.0)))
	_bala[look] = m
	return m


static func material(which: String) -> ShaderMaterial:
	if _mats.has(which):
		return _mats[which]
	var m := ShaderMaterial.new()
	m.shader = SKIN_SHADER
	if which.begins_with("cloth_"):
		# a fabric (tools/zbuild/patterns.py): its own albedo over the shared cloth folds
		# (the zombies' fabrics are WebP, with their blood maps; the survivors' kit is PNG)
		var fp := "res://assets/zombies/%s.webp" % which
		m.set_shader_parameter("albedo_tex", load(fp if ResourceLoader.exists(fp) else "res://assets/zombies/%s.png" % which))
		m.set_shader_parameter("normal_tex", load("res://assets/zombies/cloth_normal.png"))
		# (nylon and leather have a little sheen; cotton and wool none)
		var sheen := which in ["cloth_hivis", "cloth_quilted", "cloth_track", "cloth_leather", "cloth_belt", "cloth_boots"]
		m.set_shader_parameter("roughness", 0.72 if sheen else 0.92)
		m.set_shader_parameter("specular", 0.28 if sheen else 0.12)
		m.set_shader_parameter("contrast", 1.0)
		m.set_shader_parameter("wet", 0.0)
		m.set_shader_parameter("normal_depth", 0.3)      # folds, not a fuzz of little bumps
		# the zombies' fabrics carry a blood map in their alpha (the survivors' kit doesn't)
		m.set_shader_parameter("has_blood", not which in ["cloth_camo", "cloth_ripstop", "cloth_webbing", "cloth_knit", "cloth_knittile"])
		if which == "cloth_knittile":
			m.set_shader_parameter("has_normal", false)     # its own UVs (a wrapped tile), not the body's atlas
			m.set_shader_parameter("roughness", 0.95)
			m.set_shader_parameter("specular", 0.08)
		_mats[which] = m
		return m
	match which:
		"skin":
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/skin_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/skin_normal.png"))
			# their faces, each ruined its own way (tools/zbuild/face_masks.py; enemy.gd _face())
			m.set_shader_parameter("has_face", true)
			m.set_shader_parameter("face_a_tex", load("res://assets/zombies/face_a.png"))
			m.set_shader_parameter("face_b_tex", load("res://assets/zombies/face_b.png"))
		"shade_skin":
			# dark charcoal-grey skin with violet veins that light up
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/skin_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/skin_normal.png"))
			m.set_shader_parameter("vein_tex", load("res://assets/zombies/veins_mask.png"))
			m.set_shader_parameter("has_veins", true)
			m.set_shader_parameter("vein_col", Color(0.62, 0.16, 1.0))
			m.set_shader_parameter("desaturate", 0.9)
			m.set_shader_parameter("tint", Color(0.38, 0.37, 0.4))
			m.set_shader_parameter("roughness", 0.5)
		"live":
			# the players' living skin (tools/zbuild/live_texture.py): the body atlas smoothed
			# to its large forms (the bake's pore normals read as fuzz), and the hands and
			# forearms carry the first-person hands' painted skin; set like "hands" so the two match
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/player_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/player_normal.png"))
			m.set_shader_parameter("normal_depth", 1.0)
			m.set_shader_parameter("roughness", 0.6)
			m.set_shader_parameter("specular", 0.3)
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("wet", 0.0)          # living skin: no wet-flesh sheen
		"hands":
			# the first-person hands' own skin (tools/zbuild/hand_texture.py): smooth, with
			# creases, knuckle wrinkles and nails in the normal map rather than pore fuzz
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/hands_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/hands_normal.png"))
			m.set_shader_parameter("normal_depth", 1.0)
			m.set_shader_parameter("roughness", 0.6)
			m.set_shader_parameter("specular", 0.3)
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("wet", 0.0)
		"eyes_live":
			# iris and pupil (tools/zbuild: eye_texture(), front-on UVs per eyeball)
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/eye_live.png"))
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(1, 1, 1))
			m.set_shader_parameter("roughness", 0.1)
			m.set_shader_parameter("specular", 0.8)
			m.set_shader_parameter("contrast", 1.0)
		"cloth":
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/cloth_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/cloth_normal.png"))
			m.set_shader_parameter("normal_depth", 0.8)
			m.set_shader_parameter("roughness", 0.9)
			m.set_shader_parameter("specular", 0.15)
			m.set_shader_parameter("contrast", 1.2)
		"teeth":
			# yellowed, rotting, bloodstained teeth, the dark mouth and the tongue: coloured by
			# the shader from their UVs (zskin is_teeth)
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(1, 1, 1))
			m.set_shader_parameter("is_teeth", true)
			m.set_shader_parameter("wet", 0.0)
			m.set_shader_parameter("roughness", 0.38)
			m.set_shader_parameter("specular", 0.45)
		"eyes":
			m.set_shader_parameter("is_eye", true)
			m.set_shader_parameter("contrast", 1.0)
			# the eyes burn red in their narrowed, sunken sockets
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(0.35, 0.05, 0.03))
			m.set_shader_parameter("emission", Color(2.6, 0.12, 0.04))
			m.set_shader_parameter("roughness", 0.15)
			m.set_shader_parameter("specular", 0.7)
		"eyes_shade":
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("is_eye", true)
			m.set_shader_parameter("tint", Color(0.2, 0.05, 0.3))
			m.set_shader_parameter("emission", Color(1.6, 0.4, 3.0))
			m.set_shader_parameter("roughness", 0.15)
		"thread":
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(0.05, 0.04, 0.05))
			m.set_shader_parameter("roughness", 0.75)
			m.set_shader_parameter("specular", 0.2)
		"eyes_dead":
			# (a gouged eye stays gone on the corpse)
			m.set_shader_parameter("is_eye", true)
			m.set_shader_parameter("contrast", 1.0)
			# when it dies the light goes out of them: milky and dull
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(0.42, 0.38, 0.3))
			m.set_shader_parameter("roughness", 0.3)
		# --- lesser (LESSER): the Lich's raised dead: the walker skin with a bloodless grave
		# pallor (washed out, flatter, lifted toward a cold grey-white; the blotches and veins
		# still read) and eyes burning the Lich's green. One material for every lesser (the
		# tint comes from enemy.gd LESSER_TINT through skin_for).
		"skin_lesser":
			m.set_shader_parameter("albedo_tex", load("res://assets/zombies/skin_albedo.png"))
			m.set_shader_parameter("normal_tex", load("res://assets/zombies/skin_normal.png"))
			m.set_shader_parameter("has_face", true)
			m.set_shader_parameter("face_a_tex", load("res://assets/zombies/face_a.png"))
			m.set_shader_parameter("face_b_tex", load("res://assets/zombies/face_b.png"))
			m.set_shader_parameter("desaturate", 0.8)
			m.set_shader_parameter("contrast", 0.85)
			m.set_shader_parameter("wet", 0.4)
			m.set_shader_parameter("roughness", 0.7)
			m.set_shader_parameter("specular", 0.28)
		"eyes_lesser":
			m.set_shader_parameter("is_eye", true)
			m.set_shader_parameter("contrast", 1.0)
			m.set_shader_parameter("albedo_tex", Art.tex["white"])
			m.set_shader_parameter("has_normal", false)
			m.set_shader_parameter("tint", Color(0.06, 0.3, 0.07))
			m.set_shader_parameter("emission", Color(0.35 * 2.6, 1.0 * 2.6, 0.35 * 2.6))   # LC.GREEN x 2.6
			m.set_shader_parameter("roughness", 0.15)
			m.set_shader_parameter("specular", 0.7)
		# --- /lesser
	_mats[which] = m
	return m


## A tinted copy of the skin (or of the cloth, `which`), cached.
static func skin_for(tint: Color, which: String = "skin") -> ShaderMaterial:
	var key := which + "|" + tint.to_html()
	if not _mats.has(key):
		var m: ShaderMaterial = material(which).duplicate()
		m.set_shader_parameter("tint", tint)
		_mats[key] = m
	return _mats[key]


## The rigid piece of the body belonging to one part, in that part's pivot space
## (for ragdolls and severed limbs): every skin, tooth and eye triangle whose
## vertices are mostly weighted to it.
static func piece(kind: String, part: String, item: String = "") -> ArrayMesh:
	var d := load_type(kind) if item == "" else load_item(kind, item)
	if d.is_empty():
		return null
	var pieces: Dictionary = d["pieces"]
	if pieces.has(part):
		return pieces[part]
	var mats: Array = d["mats"]
	# (cut out once and kept in lodcache/, like the levels of detail: cutting one costs
	# up to a tenth of a second, which was a hitch on a zombie's first spawn)
	var cpath := String(d.get("cache", "")) + "__" + part + ".res"
	if d.has("cache") and ResourceLoader.exists(cpath):
		var cm = load(cpath)
		if cm is ArrayMesh and String(cm.get_meta("sig", "")) == String(d["sig"]):
			var src_si: Array = cm.get_meta("si", [])
			for k in mini(src_si.size(), cm.get_surface_count()):
				cm.surface_set_material(k, material(mats[mini(int(src_si[k]), mats.size() - 1)]))
			pieces[part] = cm
			return cm
	var pi := PARTS.find(part)
	var origin := pivot_rest(d["meta"], part)
	var src_list: Array = []
	var pos: PackedVector3Array = d["pos"]
	var bones: PackedInt32Array = d["bones"]
	var weights: PackedFloat32Array = d["weights"]
	var mesh := ArrayMesh.new()
	for si in 3:
		var src: PackedInt32Array = d["surfs"][si]
		if src.is_empty():
			continue
		var remap := {}
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vu := PackedVector2Array()
		var idx := PackedInt32Array()
		var t := 0
		while t < src.size():
			var a := src[t]
			var b := src[t + 1]
			var c := src[t + 2]
			t += 3
			if _main(bones, weights, a) != pi and _main(bones, weights, b) != pi and _main(bones, weights, c) != pi:
				continue
			for vi in [a, b, c]:
				if not remap.has(vi):
					remap[vi] = vp.size()
					vp.append(pos[vi] - origin)
					vn.append((d["nrm"] as PackedVector3Array)[vi])
					vu.append((d["uv"] as PackedVector2Array)[vi])
				idx.append(remap[vi])
		if idx.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vp
		arr[Mesh.ARRAY_NORMAL] = vn
		arr[Mesh.ARRAY_TEX_UV] = vu
		arr[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		src_list.append(si)
	if OS.has_environment("GP_LODCACHE") and d.has("cache"):
		mesh.set_meta("sig", d["sig"])
		mesh.set_meta("si", src_list)
		ResourceSaver.save(mesh, cpath, ResourceSaver.FLAG_COMPRESS)
	for k in src_list.size():
		mesh.surface_set_material(k, material(mats[mini(int(src_list[k]), mats.size() - 1)]))
	pieces[part] = mesh
	return mesh


## The head with its jaw torn off, as a rigid piece (for a jawless zombie that dies or
## loses its head): cut like piece("head"), but every vertex placed where the living,
## skinned body has it, the jaw's share of it drawn in to `sink` (model space, where
## enemy.gd collapses the jaw bone), and what was all jaw dropped. Built once per type.
static func head_jawless(kind: String, sink: Vector3) -> ArrayMesh:
	var d := load_type(kind)
	if d.is_empty():
		return null
	var pieces: Dictionary = d["pieces"]
	if pieces.has("head_nojaw"):
		return pieces["head_nojaw"]
	var hi := PARTS.find("head")
	var ji := PARTS.find("jaw")
	var origin := pivot_rest(d["meta"], "head")
	var pos: PackedVector3Array = d["pos"]
	var bones: PackedInt32Array = d["bones"]
	var weights: PackedFloat32Array = d["weights"]
	var mats: Array = d["mats"]
	var mesh := ArrayMesh.new()
	var src_list: Array = []
	for si in 3:
		var src: PackedInt32Array = d["surfs"][si]
		if src.is_empty():
			continue
		var remap := {}
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vu := PackedVector2Array()
		var idx := PackedInt32Array()
		var t := 0
		while t < src.size():
			var tri := [src[t], src[t + 1], src[t + 2]]
			t += 3
			var mains := 0
			var jawish := 0
			for vi in tri:
				var m := _main(bones, weights, vi)
				if m == hi or m == ji:
					mains += 1
				if _wj(bones, weights, vi, ji) > 0.9:
					jawish += 1
			if mains == 0 or jawish == 3 or (_main(bones, weights, tri[0]) != hi and _main(bones, weights, tri[1]) != hi and _main(bones, weights, tri[2]) != hi and jawish > 0):
				continue
			for vi in tri:
				if not remap.has(vi):
					remap[vi] = vp.size()
					var wj := _wj(bones, weights, vi, ji)
					vp.append(pos[vi].lerp(sink, wj) - origin)
					vn.append((d["nrm"] as PackedVector3Array)[vi])
					vu.append((d["uv"] as PackedVector2Array)[vi])
				idx.append(remap[vi])
		if idx.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vp
		arr[Mesh.ARRAY_NORMAL] = vn
		arr[Mesh.ARRAY_TEX_UV] = vu
		arr[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		src_list.append(si)
	for k in src_list.size():
		mesh.surface_set_material(k, material(mats[mini(int(src_list[k]), mats.size() - 1)]))
	pieces["head_nojaw"] = mesh
	return mesh


## Performance: what a body type draws into the shadow passes (enemy.gd), instead of the
## whole body in every one: its skin at one of its own coarser levels of detail (the
## coarsest with SHADOW_TRIS triangles or more, edges of about 5 cm: the shape of a man,
## no face, teeth or eyes), cut down to the vertices that level uses and still skinned
## to the twelve parts, with the levels below it as its own. Kept in lodcache/ like the pieces.
const SHADOW_TRIS := 800
static var _shadow_mat: ShaderMaterial


static func shadow_proxy(kind: String) -> ArrayMesh:
	var d := load_type(kind)
	if d.is_empty():
		return null
	if d.has("shadow"):
		return d["shadow"]
	var cpath := String(d["cache"]) + "__shadow.res"
	if ResourceLoader.exists(cpath):
		var cm = load(cpath)
		if cm is ArrayMesh and String(cm.get_meta("sig", "")) == String(d["sig"]):
			d["shadow"] = cm
			return cm
	# the body's levels of detail (finest first), as the engine made them
	var sd: Dictionary = RenderingServer.mesh_get_surface((d["mesh"] as ArrayMesh).get_rid(), 0)
	var wide := int(sd.get("vertex_count", 0)) > 65535
	var src: PackedInt32Array = d["surfs"][0]
	var below: Array = []          # [edge length, indices] of the levels under the one chosen
	for l in sd.get("lods", []):
		var li := _indices(l["index_data"], wide)
		if li.size() / 3 >= SHADOW_TRIS:
			src = li
		else:
			below.append([float(l["edge_length"]), li])
	var pos: PackedVector3Array = d["pos"]
	var nrm: PackedVector3Array = d["nrm"]
	var bones: PackedInt32Array = d["bones"]
	var weights: PackedFloat32Array = d["weights"]
	var remap := {}
	var vp := PackedVector3Array()
	var vn := PackedVector3Array()
	var vb := PackedInt32Array()
	var vw := PackedFloat32Array()
	var levels := [src]
	for b in below:
		levels.append(b[1])
	var out: Array = []
	for li in levels:
		var idx := PackedInt32Array()
		idx.resize((li as PackedInt32Array).size())
		var k := 0
		for vi in li:
			if not remap.has(vi):
				remap[vi] = vp.size()
				vp.append(pos[vi])
				vn.append(nrm[vi])
				for j in 4:
					vb.append(bones[vi * 4 + j])
					vw.append(weights[vi * 4 + j])
			idx[k] = remap[vi]
			k += 1
		out.append(idx)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vp
	arr[Mesh.ARRAY_NORMAL] = vn
	arr[Mesh.ARRAY_BONES] = vb
	arr[Mesh.ARRAY_WEIGHTS] = vw
	arr[Mesh.ARRAY_INDEX] = out[0]
	var lods := {}
	for i in below.size():
		lods[below[i][0]] = out[i + 1]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	mesh.set_meta("sig", d["sig"])
	if OS.has_environment("GP_LODCACHE"):
		ResourceSaver.save(mesh, cpath, ResourceSaver.FLAG_COMPRESS)
	d["shadow"] = mesh
	return mesh


## The plain material the shadow stand-ins draw with (only their depth is ever drawn). It
## places them the way zskin.gdshader places the body (POSITION written from the projection,
## which an omni light's dual-paraboloid pass doesn't warp), so they fall in exactly the
## shadows the body did, no more: a plain StandardMaterial3D gave the crowd omni-light
## shadows (the fire barrels', the muzzle flash's) that the body has never cast.
static func shadow_material() -> ShaderMaterial:
	if _shadow_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode cull_back;\nvoid vertex() {\n\tPOSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));\n}\n"
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = sh
	return _shadow_mat


static func _indices(b: PackedByteArray, wide: bool) -> PackedInt32Array:
	if wide:
		return b.to_int32_array()
	var out := PackedInt32Array()
	out.resize(b.size() / 2)
	for i in out.size():
		out[i] = b.decode_u16(i * 2)
	return out


static func _wj(bones: PackedInt32Array, weights: PackedFloat32Array, v: int, ji: int) -> float:
	var w := 0.0
	for k in 4:
		if bones[v * 4 + k] == ji:
			w += weights[v * 4 + k]
	return w


static func _main(bones: PackedInt32Array, weights: PackedFloat32Array, v: int) -> int:
	# the part with the biggest weight (weights are sorted strongest first)
	return bones[v * 4]


## A pivot's rest position in model space.
static func pivot_rest(meta: Dictionary, part: String) -> Vector3:
	var p: Array = meta["pivots"][part]
	return Vector3(p[0], p[1], p[2])


## The cross-section of a body part between two heights (in its pivot's space):
## {"centre": Vector3, "rx": float, "rz": float}. For fitting wire coils.
static func ring(kind: String, part: String, y0: float, y1: float) -> Dictionary:
	var d := load_type(kind)
	var key := "%s|%.3f|%.3f" % [part, y0, y1]
	if not d.has("rings"):
		d["rings"] = {}
	if d["rings"].has(key):
		return d["rings"][key]
	var pi := PARTS.find(part)
	var origin := pivot_rest(d["meta"], part)
	var pos: PackedVector3Array = d["pos"]
	var lo := minf(y0, y1)
	var hi := maxf(y0, y1)
	var pts: Array = []
	var sum := Vector3.ZERO
	# (the iron's slices are at random heights, so hardly any is asked twice: the part's
	# vertices are sorted into centimetre bins by height once, and a slice looks only in
	# its own bins, not through the whole body. The same vertices, in the same order.)
	var bins := _ybins(d, pi, origin)
	# (a thin slice can fall between two loops of the mesh: widen it until it holds a ring)
	for widen in 5:
		pts.clear()
		sum = Vector3.ZERO
		var hit := PackedInt32Array()
		for b in range(floori(lo * 100.0), floori(hi * 100.0) + 1):
			hit.append_array(bins.get(b, PackedInt32Array()))
		hit.sort()
		for i in hit:
			var p := pos[i] - origin
			if p.y < lo or p.y > hi:
				continue
			pts.append(p)
			sum += p
		if pts.size() > 4:
			break
		lo -= 0.01
		hi += 0.01
	var out := {"centre": Vector3(0, (y0 + y1) * 0.5, 0), "rx": 0.05, "rz": 0.05}
	if pts.size() > 4:
		var c := sum / pts.size()
		var rx := 0.0
		var rz := 0.0
		for p in pts:
			rx = maxf(rx, absf((p as Vector3).x - c.x))
			rz = maxf(rz, absf((p as Vector3).z - c.z))
		out = {"centre": c, "rx": rx, "rz": rz}
	d["rings"][key] = out
	return out


## A part's vertices by height (in its pivot's space), in centimetre bins:
## floor(y * 100) -> their indices, in order. Made once per body type and part.
static func _ybins(d: Dictionary, pi: int, origin: Vector3) -> Dictionary:
	if not d.has("ybins"):
		d["ybins"] = {}
	if not d["ybins"].has(pi):
		var pos: PackedVector3Array = d["pos"]
		var bones: PackedInt32Array = d["bones"]
		var bins := {}
		for i in pos.size():
			if bones[i * 4] != pi:
				continue
			var b := floori((pos[i] - origin).y * 100.0)
			if not bins.has(b):
				bins[b] = []
			(bins[b] as Array).append(i)
		for b in bins:
			bins[b] = PackedInt32Array(bins[b])
		d["ybins"][pi] = bins
	return d["ybins"][pi]


## The real shape of a body round an axis (in `part`'s space, from a to b): for each
## of `ns` slices along it and `nb` angles round it, how far out the skin is (the
## outermost vertex of `parts` there). For fitting things snug to the body: barbed
## wire wound round a limb, the torso, the neck. Cached per body type.
static func profile(kind: String, parts: Array, part: String, a: Vector3, b: Vector3, ns: int = 10, nb: int = 28, item: String = "") -> Dictionary:
	var d := load_type(kind)
	var key := "prof|%s|%s|%s|%s|%d|%d|%s" % [",".join(parts), part, str(a.snappedf(0.0005)), str(b.snappedf(0.0005)), ns, nb, item]
	if not d.has("profiles"):
		d["profiles"] = {}
	if d["profiles"].has(key):
		return d["profiles"][key]
	var origin := pivot_rest(d["meta"], part)
	var t := b - a
	var L := maxf(t.length(), 0.001)
	t /= L
	var u := Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.FORWARD
	u = (u - t * u.dot(t)).normalized()
	var v := t.cross(u)
	var want := PackedByteArray()
	want.resize(PARTS.size())
	for pn in parts:
		var i := PARTS.find(pn)
		if i >= 0:
			want[i] = 1
	var r := PackedFloat32Array()
	r.resize(ns * nb)
	# the skin, and (with `item`) a garment over it: whichever is further out
	var srcs: Array = [d]
	for nm in item.split("+", false):          # ("tee+overalls": every layer, the furthest out wins)
		var it := load_item(kind, nm)
		if not it.is_empty():
			srcs.append(it)
	for src in srcs:
		_profile_add(src, want, origin, a, t, u, v, L, ns, nb, r)
	_profile_finish(r, ns, nb)
	var sm := PackedFloat32Array()
	sm.resize(ns * nb)
	for si in ns:
		for bi in nb:
			sm[si * nb + bi] = (r[si * nb + bi] * 2.0 + r[si * nb + (bi + 1) % nb] + r[si * nb + (bi + nb - 1) % nb]) * 0.25
	var out := {"r": sm, "ns": ns, "nb": nb, "a": a, "t": t, "u": u, "v": v, "len": L}
	d["profiles"][key] = out
	return out


static func _profile_add(src: Dictionary, want: PackedByteArray, origin: Vector3, a: Vector3, t: Vector3, u: Vector3, v: Vector3, L: float, ns: int, nb: int, r: PackedFloat32Array) -> void:
	var pos: PackedVector3Array = src["pos"]
	var bones: PackedInt32Array = src["bones"]
	for i in pos.size():
		if want[bones[i * 4]] == 0:
			continue
		var p := pos[i] - origin - a
		var h := p.dot(t) / L
		if h < -0.05 or h > 1.05:
			continue
		var q := p - t * (h * L)
		var rr := q.length()
		var si := clampi(int(h * ns), 0, ns - 1)
		var bi := int(fposmod(atan2(q.dot(v), q.dot(u)) / TAU, 1.0) * nb) % nb
		if rr > r[si * nb + bi]:
			r[si * nb + bi] = rr


static func _profile_finish(r: PackedFloat32Array, ns: int, nb: int) -> void:
	# fill bins nothing landed in from their neighbours, round the circle and along
	for _pass in 4:
		for si in ns:
			for bi in nb:
				if r[si * nb + bi] > 0.0:
					continue
				var acc := 0.0
				var cnt := 0
				for o in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
					var s2: int = si + int(o[0])
					var b2: int = (bi + int(o[1]) + nb) % nb
					if s2 < 0 or s2 >= ns:
						continue
					if r[s2 * nb + b2] > 0.0:
						acc += r[s2 * nb + b2]
						cnt += 1
				if cnt > 0:
					r[si * nb + bi] = acc / cnt


## How far out the skin is at fraction h along a profile's axis and angle th round it.
static func prof_r(pr: Dictionary, h: float, th: float) -> float:
	var ns: int = pr["ns"]
	var nb: int = pr["nb"]
	var r: PackedFloat32Array = pr["r"]
	var x := clampf(h * ns - 0.5, 0.0, ns - 1.0)
	var s0 := int(x)
	var s1 := mini(s0 + 1, ns - 1)
	var fs := x - s0
	var y := fposmod(th / TAU, 1.0) * nb - 0.5
	var b0 := int(floor(y))
	var fb := y - b0
	b0 = (b0 + nb) % nb
	var b1 := (b0 + 1) % nb
	var a0 := lerpf(r[s0 * nb + b0], r[s0 * nb + b1], fb)
	var a1 := lerpf(r[s1 * nb + b0], r[s1 * nb + b1], fb)
	return lerpf(a0, a1, fs)


## A point on the skin of `part` (in its own space) and the outward normal there, picked
## at random among those `ok` accepts (ok(local position, normal) -> bool). [] if none.
static func surface_point(kind: String, part: String, rng: RandomNumberGenerator, ok: Callable, tries: int = 800) -> Array:
	var d := load_type(kind)
	var origin := pivot_rest(d["meta"], part)
	var pi := PARTS.find(part)
	var pos: PackedVector3Array = d["pos"]
	var nrm: PackedVector3Array = d["nrm"]
	# (the part's own vertices, listed once: picks land on the part every time)
	if not d.has("pverts"):
		d["pverts"] = {}
	if not d["pverts"].has(pi):
		var bones: PackedInt32Array = d["bones"]
		var lst := PackedInt32Array()
		for i in pos.size():
			if bones[i * 4] == pi:
				lst.append(i)
		d["pverts"][pi] = lst
	var verts: PackedInt32Array = d["pverts"][pi]
	if verts.is_empty():
		return []
	for _i in mini(tries, 300):
		var k := verts[rng.randi() % verts.size()]
		var p := pos[k] - origin
		if ok.call(p, nrm[k]):
			return [p, nrm[k]]
	return []
