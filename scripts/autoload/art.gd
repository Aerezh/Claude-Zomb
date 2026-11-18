extends Node
## Procedurally generated low-res textures and the PS1 material factory.

var shader: Shader
var metal_shader: Shader
const GUN_METALS := ["blued", "parkerized", "stainless", "polymer", "chrome"]
var tex := {}
var _cache := {}
var eye_mat: StandardMaterial3D
var eye_dead_mat: StandardMaterial3D
var shade_eye_mat: StandardMaterial3D
var flash_mat: StandardMaterial3D
var tracer_mat: StandardMaterial3D
var particle_mat: StandardMaterial3D
var particle_add_mat: StandardMaterial3D
var fire_mat: StandardMaterial3D
var lamp_mat: StandardMaterial3D
var green_led: StandardMaterial3D
var red_led: StandardMaterial3D
var flash_petal_mat: StandardMaterial3D
var flash_mats: Array = []
var beam_mat: StandardMaterial3D
var beam_core_mat: StandardMaterial3D
var laser_glow_mat: ShaderMaterial
var laser_cell_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()


var pixel_font: FontFile
var ui_theme: Theme


func _ready() -> void:
	rng.seed = 1337
	# one bitmap pixel font for all text in the game
	pixel_font = preload("res://scripts/pixel_font.gd").build()
	ThemeDB.fallback_font = pixel_font
	ThemeDB.fallback_font_size = 16
	ui_theme = Theme.new()
	ui_theme.default_font = pixel_font
	ui_theme.default_font_size = 16
	shader = load("res://shaders/ps1.gdshader")
	metal_shader = load("res://shaders/ps1_metal.gdshader")
	_make_textures()
	eye_mat = StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(3.2, 0.12, 0.04)
	eye_mat.disable_fog = true
	shade_eye_mat = StandardMaterial3D.new()
	shade_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade_eye_mat.albedo_color = Color(2.0, 0.35, 3.6)
	shade_eye_mat.disable_fog = true
	eye_dead_mat = StandardMaterial3D.new()
	eye_dead_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_dead_mat.albedo_color = Color(0.08, 0.02, 0.02)
	# flashes stay below the bloom threshold: hot and bright, but they light the room instead of blinding the camera
	flash_mat = _additive(tex["flash"], Color(1.0, 0.7, 0.4))
	flash_petal_mat = _additive(tex["petal"], Color(0.9, 0.55, 0.28))
	for k in 3:
		flash_mats.append(_additive(tex["flash%d" % k], Color(1.0, 0.7, 0.4)))
	beam_mat = _additive(null, Color(0.06, 0.16, 0.95, 0.6))
	beam_core_mat = _additive(null, Color(0.55, 0.75, 2.2))
	laser_glow_mat = mat("white", Color(0.08, 0.2, 0.9), 2, 1.0, Color(0.08, 0.25, 1.3)).duplicate()
	laser_cell_mat = mat("white", Color(0.06, 0.15, 0.6), 2, 1.0, Color(0.1, 0.3, 1.5)).duplicate()
	tracer_mat = _additive(null, Color(2.5, 1.8, 0.8))
	particle_mat = StandardMaterial3D.new()
	particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_mat.vertex_color_use_as_albedo = true
	particle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	particle_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	particle_mat.albedo_texture = tex["soft"]
	particle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle_add_mat = particle_mat.duplicate()
	particle_add_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fire_mat = particle_add_mat.duplicate()
	fire_mat.disable_fog = true
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = Color(1.8, 1.5, 1.0)
	green_led = StandardMaterial3D.new()
	green_led.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green_led.albedo_color = Color(0.2, 3.0, 0.6)
	red_led = green_led.duplicate()
	red_led.albedo_color = Color(3.0, 0.4, 0.1)


func _additive(t: Texture2D, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.disable_fog = true
	if t:
		m.albedo_texture = t
	return m


## uv_mode: 0 mesh UV, 1 world box mapping (static), 2 object box mapping (moving things)
func mat(tname: String, tint: Color = Color.WHITE, uv_mode: int = 1, uv_scale: float = 1.0, emission: Color = Color.BLACK, affine: float = 0.55) -> ShaderMaterial:
	# near-identical tints share one material (fewer materials = more batching)
	tint = Color(snappedf(tint.r, 0.05), snappedf(tint.g, 0.05), snappedf(tint.b, 0.05), tint.a)
	var key := "%s|%s|%d|%.3f|%s|%.2f" % [tname, tint.to_html(), uv_mode, uv_scale, emission.to_html(), affine]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = metal_shader if GUN_METALS.has(tname) else shader
	if tname == "polymer":
		m.set_shader_parameter("shine", 0.25)
		m.set_shader_parameter("rough", 0.7)
		m.set_shader_parameter("sheen", 0.08)
	elif tname == "parkerized":
		m.set_shader_parameter("shine", 0.4)
		m.set_shader_parameter("rough", 0.55)
		m.set_shader_parameter("sheen", 0.12)
	elif tname == "chrome":
		m.set_shader_parameter("shine", 0.75)
		m.set_shader_parameter("rough", 0.2)
		m.set_shader_parameter("sheen", 0.42)
	elif tname == "stainless":
		m.set_shader_parameter("shine", 0.8)
		m.set_shader_parameter("rough", 0.28)
		m.set_shader_parameter("sheen", 0.28)
	m.set_shader_parameter("albedo_tex", tex[tname])
	if from_file.has(tname) and float(BUMP[tname]) > 0.0:
		m.set_shader_parameter("bump", BUMP[tname])
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_mode", uv_mode)
	m.set_shader_parameter("uv_scale", uv_scale)
	m.set_shader_parameter("emission", emission)
	m.set_shader_parameter("affine", 0.0)    # PS2: no affine warp (the argument is kept for old call sites)
	_cache[key] = m
	return m


# ---------------------------------------------------------------- textures

func _noise(seed_v: int, freq: float, size: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_octaves = 3
	return n.get_seamless_image(size, size, false, false, 0.1, true)


func _finish(img: Image) -> ImageTexture:
	# mipmaps stop distant nearest-filtered texels from sparkling / flickering
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_textures() -> void:
	# a procedural surface that a Blender texture replaces (the loop at the end) is
	# not made when the file is there; but only the generators that draw nothing
	# from the shared rng are skipped: leaving out one that does would change every
	# texture made after it (the skin, flesh and blood keep the procedural ones)
	tex["dirt"] = _finish(_tex_dirt())
	tex["concrete"] = _finish(_tex_concrete())
	if not _has_file("brick"): tex["brick"] = _finish(_tex_brick())
	if not _has_file("wood"): tex["wood"] = _finish(_tex_wood(Color(0.36, 0.25, 0.16)))
	if not _has_file("darkwood"): tex["darkwood"] = _finish(_tex_wood(Color(0.22, 0.15, 0.1)))
	if not _has_file("sandbag"): tex["sandbag"] = _finish(_tex_sandbag())
	tex["metal"] = _finish(_tex_metal(Color(0.32, 0.34, 0.36), true))
	tex["gunmetal"] = _finish(_tex_metal(Color(0.24, 0.24, 0.26), false))
	if not _has_file("rust"): tex["rust"] = _finish(_tex_rust())
	if not _has_file("rock"): tex["rock"] = _finish(_tex_rock())
	if not _has_file("coal"): tex["coal"] = _finish(_tex_coal())
	tex["crack"] = _finish(_tex_crack())
	# gun finishes
	if not _has_file("blued"): tex["blued"] = _finish(_tex_gun(Color(0.16, 0.17, 0.205), 1.0, 0.55, 71))
	if not _has_file("parkerized"): tex["parkerized"] = _finish(_tex_gun(Color(0.14, 0.15, 0.14), 0.25, 1.0, 72))
	if not _has_file("stainless"): tex["stainless"] = _finish(_tex_gun(Color(0.56, 0.57, 0.6), 1.3, 0.35, 73))
	if not _has_file("chrome"): tex["chrome"] = _finish(_tex_gun(Color(0.5, 0.51, 0.54), 0.5, 0.15, 75))
	if not _has_file("polymer"): tex["polymer"] = _finish(_tex_gun(Color(0.13, 0.13, 0.14), 0.0, 0.8, 74))
	tex["olive"] = _finish(_tex_metal(Color(0.25, 0.28, 0.16), true))
	tex["skin"] = _finish(_tex_skin())
	if not _has_file("cloth"): tex["cloth"] = _finish(_tex_cloth())
	tex["zskin"] = _finish(_tex_zombie_skin())
	tex["rags"] = _finish(_tex_rags())
	tex["flesh"] = _finish(_tex_flesh())
	tex["glove"] = _finish(_tex_glove())
	if not _has_file("bark"): tex["bark"] = _finish(_tex_bark())
	if not _has_file("stone"): tex["stone"] = _finish(_tex_stone())
	tex["flash"] = _finish(_tex_flash())
	tex["petal"] = _finish(_tex_petal())
	for k in 3:
		tex["flash%d" % k] = _finish(_tex_flash_ragged(k))
	tex["blood"] = _finish(_tex_blood())
	tex["grime"] = _finish(_tex_grime())
	if not _has_file("snow"): tex["snow"] = _finish(_tex_snow())
	tex["shavings"] = _finish(_tex_shavings())
	tex["leaf"] = _finish(_tex_leaf())
	tex["blood_wall"] = _finish(_tex_blood_wall())
	tex["hole"] = _finish(_tex_hole())
	tex["scorch"] = _finish(_tex_scorch())
	tex["soft"] = _finish(_tex_soft())
	tex["white"] = _finish(_tex_flat(Color.WHITE))
	if not _has_file("gunwood"): tex["gunwood"] = _finish(_tex_gunwood())
	if not _has_file("canvas_kit"): tex["canvas_kit"] = _finish(_upgrade(_tex_flat(Color(0.62, 0.62, 0.6)), "weave", 0.07, 77))
	tex["needles"] = _finish(_tex_bough(false))
	tex["bough_snow"] = _finish(_tex_bough(true))
	# the surfaces made in Blender (tools/blender/textures.py): seamless, 512-1024 px,
	# their height in alpha for the shaders' bump; they replace the procedural ones
	for n in BUMP:
		var p := "res://assets/textures/%s.png" % n
		if ResourceLoader.exists(p):
			tex[n] = load(p)
			from_file[n] = true
	_ps2_upgrade()


## Is there a Blender-made texture for this surface (assets/textures)?
func _has_file(n: String) -> bool:
	return ResourceLoader.exists("res://assets/textures/%s.png" % n)


## A wet, glossy version of a material (gore, raw meat, bone ends): the PS2
## survival-horror shine.
var _wet_cache := {}


func wet_mat(tname: String, tint: Color = Color.WHITE) -> ShaderMaterial:
	var key := tname + tint.to_html()
	if _wet_cache.has(key):
		return _wet_cache[key]
	var m: ShaderMaterial = mat(tname, tint, 2, 2.0).duplicate()
	m.set_shader_parameter("rough", 0.2)
	m.set_shader_parameter("spec", 0.8)
	_wet_cache[key] = m
	return m


# ---------------------------------------------------------------- bevelled boxes
# PS2-era models: boxes with every edge chamfered, so corners catch the light
# instead of meeting in a hard line. The chamfer scales with the box (a bit of
# the smallest side, 4 mm to 4 cm). Flat-shaded faces; UVs are a box projection
# in object space, like the shader's uv_mode 2. Cached by size. The mesh keeps
# its size in meta "size" (debris needs it).

var _bevel_cache := {}


func bevel_box(size: Vector3) -> Mesh:
	if OS.has_environment("GP_NOBEVEL"):
		var pb := BoxMesh.new()
		pb.size = size
		pb.set_meta("size", size)
		return pb
	var key := "%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if _bevel_cache.has(key):
		return _bevel_cache[key]
	var h := size * 0.5
	var c := clampf(minf(size.x, minf(size.y, size.z)) * 0.12, 0.004, 0.04)
	if minf(size.x, minf(size.y, size.z)) < 0.012:
		var bm := BoxMesh.new()
		bm.size = size
		bm.set_meta("size", size)
		_bevel_cache[key] = bm
		return bm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# three points per corner, each pulled in from the corner along two axes
	var P := func(sx: float, sy: float, sz: float, ax: int) -> Vector3:
		var v := Vector3(sx * (h.x - c), sy * (h.y - c), sz * (h.z - c))
		v[ax] = [sx, sy, sz][ax] * h[ax]
		return v
	var tri := func(p0: Vector3, p1: Vector3, p2: Vector3) -> void:
		var n := (p2 - p0).cross(p1 - p0)
		if n.dot(p0 + p1 + p2) < 0.0:
			var t := p1
			p1 = p2
			p2 = t
			n = -n
		n = n.normalized()
		for q in [p0, p1, p2]:
			st.set_normal(n)
			var an := n.abs()
			var uv: Vector2
			if an.y >= an.x and an.y >= an.z:
				uv = Vector2(q.x, q.z)
			elif an.x >= an.z:
				uv = Vector2(q.z, -q.y)
			else:
				uv = Vector2(q.x, -q.y)
			st.set_uv(uv * 4.0)
			st.add_vertex(q)
	var quad := func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3) -> void:
		tri.call(a, b, cc)
		tri.call(a, cc, d)
	var S := [-1.0, 1.0]
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for sa in S:
			# the main face
			var corner := func(su: float, sw: float) -> Vector3:
				var sv := [0.0, 0.0, 0.0]
				sv[ax] = sa
				sv[u] = su
				sv[w] = sw
				return P.call(sv[0], sv[1], sv[2], ax)
			quad.call(corner.call(-1.0, -1.0), corner.call(1.0, -1.0), corner.call(1.0, 1.0), corner.call(-1.0, 1.0))
			# the chamfer between this face and the next axis' face, along the third axis
			for su in S:
				var e := func(sw: float, which: int) -> Vector3:
					var sv := [0.0, 0.0, 0.0]
					sv[ax] = sa
					sv[u] = su
					sv[w] = sw
					return P.call(sv[0], sv[1], sv[2], which)
				quad.call(e.call(-1.0, ax), e.call(1.0, ax), e.call(1.0, u), e.call(-1.0, u))
	# corner triangles
	for sx in S:
		for sy in S:
			for sz in S:
				tri.call(P.call(sx, sy, sz, 0), P.call(sx, sy, sz, 1), P.call(sx, sy, sz, 2))
	var m := st.commit()
	m.set_meta("size", size)
	_bevel_cache[key] = m
	return m


# ---------------------------------------------------------------- PS2 upgrade
# Every texture (but the zombies', for now) is taken up to PS2 resolution:
# upscaled 2-4x (to at most 256 px) with a smooth cubic filter, wrapped so it
# stays seamless, then given fine detail of its own kind on top, so it reads as
# a richer surface rather than a blown-up small one, and a broad light/dark
# variation that breaks up the repeat. Decals and sprites are only smoothed.

## How much relief (metres) a Blender texture's height (its alpha) stands for: the
## shaders light it as bumps (mortar, gravel, grain, cracks), whatever the mapping.
const BUMP := {
	"dirt": 0.012, "concrete": 0.004, "brick": 0.012, "wood": 0.001, "darkwood": 0.001, "metal": 0.0015,
	"olive": 0.0015, "gunmetal": 0.001, "rust": 0.004, "rock": 0.018, "coal": 0.02, "stone": 0.006, "bark": 0.01,
	"snow": 0.006, "sandbag": 0.0, "cloth": 0.0, "canvas_kit": 0.0, "blued": 0.0004, "parkerized": 0.0006,
	"stainless": 0.0004, "chrome": 0.0002, "polymer": 0.0005, "gunwood": 0.0008,
}
var from_file := {}

const UPGRADE := {
	# name: [detail kind, detail strength]
	"dirt": ["grit", 0.22], "concrete": ["grit", 0.16], "brick": ["grit", 0.14], "stone": ["grit", 0.18],
	"rock": ["grit", 0.16], "coal": ["grit", 0.2], "snow": ["grit", 0.07], "bark": ["fibre_v", 0.2],
	"wood": ["fibre_v", 0.16], "darkwood": ["fibre_v", 0.16], "shavings": ["grit", 0.12],
	"metal": ["brushed", 0.08], "gunmetal": ["brushed", 0.07], "olive": ["brushed", 0.07], "rust": ["grit", 0.18],
	"blued": ["brushed", 0.05], "parkerized": ["grit", 0.06], "stainless": ["brushed", 0.06], "chrome": ["brushed", 0.03],
	"polymer": ["grit", 0.05], "sandbag": ["weave", 0.14], "cloth": ["weave", 0.12], "glove": ["grit", 0.1],
	"skin": ["pores", 0.06], "zskin": ["pores", 0.08], "rags": ["weave", 0.14], "flesh": ["grit", 0.16],
	"blood": ["smooth", 0.0], "grime": ["smooth", 0.0], "blood_wall": ["smooth", 0.0], "hole": ["smooth", 0.0],
	"scorch": ["smooth", 0.0], "crack": ["smooth", 0.0], "leaf": ["smooth", 0.0], "petal": ["smooth", 0.0],
}


func _ps2_upgrade() -> void:
	for nm in UPGRADE:
		if not tex.has(nm) or from_file.has(nm):
			continue
		var img: Image = (tex[nm] as ImageTexture).get_image()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		tex[nm] = _finish(_upgrade(img, UPGRADE[nm][0], UPGRADE[nm][1], hash(nm)))


func _upgrade(src: Image, kind: String, amt: float, seed_v: int) -> Image:
	var w0 := src.get_width()
	var T := mini(w0 * 4, 256)
	if T <= w0:
		T = w0
	var img: Image
	if kind == "smooth":
		img = src.duplicate()
		img.resize(T, T, Image.INTERPOLATE_CUBIC)
		return img
	# tile 3x3, resize, keep the middle: the cubic filter wraps, so no seams
	var big := Image.create(w0 * 3, w0 * 3, false, Image.FORMAT_RGBA8)
	for ty in 3:
		for tx in 3:
			big.blit_rect(src, Rect2i(0, 0, w0, w0), Vector2i(tx * w0, ty * w0))
	big.resize(T * 3, T * 3, Image.INTERPOLATE_CUBIC)
	img = big.get_region(Rect2i(T, T, T, T))
	var fine := _noise(seed_v % 1000 + 900, 0.32, T)
	var macro := _noise(seed_v % 1000 + 1900, 0.012 * 256.0 / T, T)
	for y in T:
		for x in T:
			var c := img.get_pixel(x, y)
			var d := 0.0
			match kind:
				"grit":
					d = fine.get_pixel(x, y).r - 0.5
				"fibre_v":            # fibres running down the texture (planks, bark)
					d = fine.get_pixel((x * 6) % T, y).r - 0.5
				"brushed":            # fine streaks across, the odd scratch
					d = (fine.get_pixel(x, (y * 8) % T).r - 0.5) * 0.8
				"weave":
					var k := TAU * float(T) / 4.0 / float(T)
					d = sin(x * k * 4.0) * sin(y * k * 4.0) * 0.35 + (fine.get_pixel(x, y).r - 0.5) * 0.5
				"pores":
					d = -0.6 if fine.get_pixel(x, y).r < 0.18 else (fine.get_pixel(x, y).r - 0.5) * 0.3
			var m := (macro.get_pixel(x, y).r - 0.5) * 0.18
			var f := 1.0 + d * amt * 2.0 + m
			img.set_pixel(x, y, Color(c.r * f, c.g * f, c.b * f, c.a))
	return img


func _img(s: int = 64) -> Image:
	return Image.create(s, s, false, Image.FORMAT_RGBA8)


func _tex_flat(c: Color) -> Image:
	var img := _img(8)
	img.fill(c)
	return img


func _tex_dirt() -> Image:
	var img := _img(64)
	var n := _noise(11, 0.05, 64)
	var n2 := _noise(12, 0.2, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var v2 := n2.get_pixel(x, y).r
			var c := Color(0.16, 0.14, 0.11).lerp(Color(0.24, 0.21, 0.15), v)
			c = c.lerp(Color(0.1, 0.11, 0.08), clampf((v2 - 0.6) * 3.0, 0.0, 1.0))
			if rng.randf() < 0.05:
				c = c.darkened(0.3)
			elif rng.randf() < 0.03:
				c = c.lightened(0.2)
			img.set_pixel(x, y, c)
	return img


func _tex_concrete() -> Image:
	var img := _img(64)
	var n := _noise(21, 0.08, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var c := Color(0.27, 0.27, 0.26).lerp(Color(0.38, 0.37, 0.35), v)
			c = c * (0.92 + rng.randf() * 0.12)
			c.a = 1.0
			img.set_pixel(x, y, c)
	for i in 5:
		var p := Vector2(rng.randi_range(0, 63), rng.randi_range(0, 63))
		var d := Vector2.from_angle(rng.randf() * TAU)
		for s in rng.randi_range(10, 30):
			d = d.rotated(rng.randf_range(-0.6, 0.6))
			p += d
			var px := int(posmod(int(p.x), 64))
			var py := int(posmod(int(p.y), 64))
			img.set_pixel(px, py, img.get_pixel(px, py).darkened(0.45))
	# oil/water stains
	for i in 3:
		var cx := rng.randi_range(0, 63)
		var cy := rng.randi_range(0, 63)
		var r := rng.randf_range(5, 12)
		for y in 64:
			for x in 64:
				var dd := Vector2(x - cx, y - cy).length()
				if dd < r:
					img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.15 * (1.0 - dd / r)))
	return img


func _tex_brick() -> Image:
	var img := _img(64)
	var n := _noise(31, 0.15, 64)
	for y in 64:
		var row := y / 8
		var off := 8 if row % 2 == 1 else 0
		for x in 64:
			var bx := (x + off) % 16
			var by := y % 8
			var mortar := bx == 0 or by == 0
			var brick_id := ((x + off) / 16) * 7 + row * 13
			var v := n.get_pixel(x, y).r
			var c: Color
			if mortar:
				c = Color(0.17, 0.16, 0.15) * (0.8 + v * 0.4)
			else:
				var base := Color(0.33, 0.17, 0.12).lerp(Color(0.25, 0.2, 0.17), float(brick_id % 5) / 5.0)
				c = base * (0.75 + v * 0.5)
				if by == 7 or bx == 15:
					c = c.darkened(0.25)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_wood(base: Color) -> Image:
	var img := _img(64)
	var n := FastNoiseLite.new()
	n.seed = 41
	n.frequency = 0.08
	for y in 64:
		for x in 64:
			var plank := x / 16
			var lx := x % 16
			var g := n.get_noise_2d(x * 3.0 + plank * 50, y * 0.35)
			var c := base * (0.8 + g * 0.35 + float(plank % 3) * 0.06)
			if lx == 0:
				c = base * 0.35
			elif lx == 15:
				c = c.darkened(0.2)
			if (y == 6 or y == 57) and (lx == 3 or lx == 12):
				c = Color(0.1, 0.1, 0.1)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_sandbag() -> Image:
	var img := _img(64)
	var n := _noise(51, 0.3, 64)
	for y in 64:
		var row := y / 16
		var off := 16 if row % 2 == 1 else 0
		for x in 64:
			var lx := float((x + off) % 32) / 32.0
			var ly := float(y % 16) / 16.0
			var e := Vector2((lx - 0.5) * 2.0, (ly - 0.5) * 2.0)
			var shade := clampf(1.15 - pow(e.x, 6.0) - pow(absf(e.y), 3.0) * 0.8, 0.25, 1.0)
			var weave := 0.9 + 0.1 * float((x + y) % 2)
			var c := Color(0.42, 0.36, 0.25) * shade * weave * (0.85 + n.get_pixel(x, y).r * 0.3)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_metal(base: Color, rust: bool) -> Image:
	var img := _img(64)
	var n := _noise(61, 0.07, 64)
	var n2 := _noise(62, 0.12, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var c := base * (0.85 + v * 0.3)
			if rust:
				var r := n2.get_pixel(x, y).r
				if r > 0.62:
					c = c.lerp(Color(0.3, 0.15, 0.07), clampf((r - 0.62) * 4.0, 0.0, 0.85))
			if (x % 32 == 3 or x % 32 == 28) and (y % 32 == 3 or y % 32 == 28):
				c = c.lightened(0.35)
			if x % 32 == 0 or y % 32 == 0:
				c = c.darkened(0.4)
			c.a = 1.0
			img.set_pixel(x, y, c)
	for i in 14:
		var p := Vector2(rng.randi_range(0, 63), rng.randi_range(0, 63))
		var d := Vector2.from_angle(rng.randf() * TAU)
		for s in rng.randi_range(3, 9):
			p += d
			var px := int(posmod(int(p.x), 64))
			var py := int(posmod(int(p.y), 64))
			img.set_pixel(px, py, img.get_pixel(px, py).lightened(0.15))
	return img


## Weathered, rusted-through iron (the zombies' spikes and wire): pitted dark
## steel showing in places under thick rust that runs from deep brown through
## orange to pale ochre, flaking at its edges (a bright lip over a shadowed
## step), with pits, crumbs, grime in the low spots, and runoff streaks.
func _tex_rust() -> Image:
	var S := 128
	var img := _img(S)
	var cover := _noise(91, 0.035, S)       # where the rust has taken hold
	var detail := _noise(92, 0.11, S)       # breaks its edges up
	var tone := _noise(93, 0.05, S)         # brown / orange / ochre
	var grain := _noise(94, 0.45, S)        # fine grain everywhere
	var grime := _noise(95, 0.02, S)
	var r := RandomNumberGenerator.new()
	r.seed = 96
	var mask := PackedFloat32Array()
	mask.resize(S * S)
	for y in S:
		for x in S:
			mask[y * S + x] = cover.get_pixel(x, y).r * 0.75 + detail.get_pixel(x, y).r * 0.25
	var thr := 0.42
	for y in S:
		for x in S:
			var m := mask[y * S + x]
			var g := grain.get_pixel(x, y).r
			var steel := Color(0.19, 0.17, 0.155) * (0.7 + g * 0.6)
			steel = steel.lerp(Color(0.1, 0.085, 0.075), clampf((detail.get_pixel(x, y).r - 0.55) * 2.5, 0.0, 0.6))   # dark pitted patches
			var t := tone.get_pixel(x, y).r
			var rust: Color
			if t < 0.45:
				rust = Color(0.2, 0.085, 0.04).lerp(Color(0.46, 0.19, 0.07), t / 0.45)
			else:
				rust = Color(0.46, 0.19, 0.07).lerp(Color(0.66, 0.38, 0.14), clampf((t - 0.45) / 0.4, 0.0, 1.0))
			rust *= 0.72 + g * 0.55
			var c := steel
			if m > thr - 0.14 and m <= thr:
				c = c.lerp(rust * 0.75, (m - (thr - 0.14)) / 0.14 * 0.55)        # a thin bloom of rust spreading over the steel
			if m > thr:
				c = rust
				# thicker, darker scale deep inside the rust
				c = c.lerp(Color(0.16, 0.07, 0.035), clampf((m - thr - 0.2) * 2.5, 0.0, 0.6))
			# flaking edge: the lip of the flake catches the light, the step below it is in shadow
			var up := mask[posmod(y - 1, S) * S + x]
			var lf := mask[y * S + posmod(x - 1, S)]
			if m > thr and (up <= thr or lf <= thr):
				c = c.lightened(0.28)
			elif m <= thr and (up > thr or lf > thr):
				c = c.darkened(0.45)
			# grime settles in the low places
			c = c.darkened(clampf((0.45 - grime.get_pixel(x, y).r) * 1.2, 0.0, 0.35))
			c.a = 1.0
			img.set_pixel(x, y, c)
	# runoff: streaks of orange stain running down from the rust
	for i in 70:
		var x := r.randi_range(0, S - 1)
		var y0 := r.randi_range(0, S - 1)
		var ln := r.randi_range(12, 56)
		var col := Color(0.5, 0.22, 0.07) if r.randf() < 0.7 else Color(0.25, 0.1, 0.04)
		for k in ln:
			var py := posmod(y0 + k, S)
			var px := posmod(x + int(r.randf_range(-0.4, 0.4) * k / 6.0), S)
			var a := (1.0 - float(k) / ln) * 0.6
			img.set_pixel(px, py, img.get_pixel(px, py).lerp(col, a))
	# pits: dark holes with a bright rim on their lower edge
	for i in 220:
		var x := r.randi_range(0, S - 1)
		var y := r.randi_range(0, S - 1)
		var c := img.get_pixel(x, y)
		img.set_pixel(x, y, c.darkened(0.6))
		img.set_pixel(x, posmod(y + 1, S), img.get_pixel(x, posmod(y + 1, S)).lightened(0.18))
	# crumbs of loose scale
	for i in 80:
		var x := r.randi_range(0, S - 1)
		var y := r.randi_range(0, S - 1)
		img.set_pixel(x, y, Color(0.7, 0.4, 0.16) * r.randf_range(0.7, 1.15))
	return img


## Gun steel: brushed lines running one way, fine grain, worn patches where the
## finish has rubbed through to bare steel, and a few bright scratches.
## brushed: strength of the machining lines; grain: strength of the stipple.
func _tex_gun(base: Color, brushed: float, grain: float, seed_v: int) -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var img := _img(64)
	var wear := _noise(seed_v, 0.05, 64)
	var rows: Array = []
	var v := 0.0
	for y in 64:
		v = lerpf(v, r.randf_range(-1.0, 1.0), 0.55)
		rows.append(v)
	var bare := base.lightened(0.22) if base.v < 0.4 else base.lightened(0.12)
	for y in 64:
		for x in 64:
			var c := base * (1.0 + float(rows[y]) * 0.09 * brushed + r.randf_range(-0.07, 0.07) * grain)
			var w := wear.get_pixel(x, y).r
			if w > 0.72:
				c = c.lerp(bare, clampf((w - 0.72) * 2.5, 0.0, 0.35))    # finish rubbed through
			c.a = 1.0
			img.set_pixel(x, y, c)
	for i in 10:
		var p := Vector2(r.randi_range(0, 63), r.randi_range(0, 63))
		var d := Vector2.from_angle(r.randf_range(-0.5, 0.5) + (0.0 if r.randf() < 0.7 else PI * 0.5))
		for k in r.randi_range(4, 12):
			p += d
			var px := posmod(int(p.x), 64)
			var py := posmod(int(p.y), 64)
			img.set_pixel(px, py, img.get_pixel(px, py).lightened(0.12))
	return img


func _tex_skin() -> Image:
	var img := _img(32)
	var n := _noise(71, 0.15, 32)
	for y in 32:
		for x in 32:
			var v := n.get_pixel(x, y).r
			var c := Color(0.33, 0.36, 0.28).lerp(Color(0.24, 0.2, 0.2), v)
			if v > 0.72:
				c = Color(0.3, 0.07, 0.06)
			if rng.randf() < 0.04:
				c = c.darkened(0.4)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_cloth() -> Image:
	var img := _img(32)
	var n := _noise(81, 0.12, 32)
	for y in 32:
		for x in 32:
			var v := n.get_pixel(x, y).r
			var c := Color(0.2, 0.2, 0.22) * (0.7 + v * 0.5)
			if (x + y * 3) % 7 == 0:
				c = c.darkened(0.15)
			if v < 0.22:
				c = Color(0.25, 0.06, 0.05)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_zombie_skin() -> Image:
	# mottled grey-green dead skin with veins, bruising, sores and a few open wounds
	var img := _img(64)
	var n := _noise(171, 0.06, 64)
	var n2 := _noise(172, 0.18, 64)
	var vein := _noise(173, 0.09, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var d := n2.get_pixel(x, y).r
			var c := Color(0.42, 0.45, 0.36).lerp(Color(0.3, 0.3, 0.3), v)
			c = c.lerp(Color(0.32, 0.24, 0.3), clampf((d - 0.55) * 2.5, 0.0, 0.7))  # bruising
			var vv := absf(vein.get_pixel(x, y).r - 0.5)
			if vv < 0.025:
				c = c.lerp(Color(0.2, 0.22, 0.32), 0.6)  # veins
			if d > 0.8:
				c = Color(0.35, 0.05, 0.04).lerp(Color(0.12, 0.02, 0.02), (d - 0.8) * 4.0)  # wounds
			elif d > 0.76:
				c = Color(0.45, 0.4, 0.25)  # pus rim
			c = c * (0.9 + rng.randf() * 0.15)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_rags() -> Image:
	# filthy torn fabric: weave, grime streaks, dried blood, holes showing dark
	var img := _img(64)
	var n := _noise(181, 0.08, 64)
	var n2 := _noise(182, 0.2, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var w := n2.get_pixel(x, y).r
			var weave := 0.85 + 0.15 * float((x % 2) ^ (y % 2))
			var c := Color(0.55, 0.53, 0.5) * (0.6 + v * 0.55) * weave
			c = c.lerp(Color(0.15, 0.13, 0.1), clampf((float(y) / 64.0 - 0.6) * 1.5 * v, 0.0, 0.6))
			if w > 0.7:
				c = c.lerp(Color(0.28, 0.04, 0.03), clampf((w - 0.7) * 5.0, 0.0, 0.9))
			if w < 0.12:
				c = Color(0.04, 0.03, 0.03)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_flesh() -> Image:
	# living skin for the player's hands: warm, slightly ruddy, knuckle shading
	var img := _img(32)
	var n := _noise(191, 0.2, 32)
	for y in 32:
		for x in 32:
			var v := n.get_pixel(x, y).r
			var c := Color(0.56, 0.4, 0.31).lerp(Color(0.46, 0.3, 0.24), v)
			if rng.randf() < 0.05:
				c = c.darkened(0.12)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_glove() -> Image:
	# worn black leather with stitching and scuffs
	var img := _img(32)
	var n := _noise(201, 0.15, 32)
	for y in 32:
		for x in 32:
			var v := n.get_pixel(x, y).r
			var c := Color(0.12, 0.11, 0.1) * (0.8 + v * 0.6)
			if x % 16 == 0 and y % 2 == 0:
				c = Color(0.3, 0.28, 0.24)
			if v > 0.75:
				c = c.lightened(0.15)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_bark() -> Image:
	var img := _img(32)
	var n := FastNoiseLite.new()
	n.seed = 91
	n.frequency = 0.2
	for y in 32:
		for x in 32:
			var g := n.get_noise_2d(x * 2.5, y * 0.25)
			var c := Color(0.15, 0.12, 0.1) * (0.7 + g * 0.6)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Mine rock, after a photo of an old adit: rough grey-brown rock, mottled
## with warm ochre, tan and rusty-pink staining where iron has leached out,
## clusters of pale cream mineral flecks, fine grit and small pits, dark wet
## streaks running down from seeps, and faint fractures. Every part wraps
## (seamless noise, a tiled Voronoi, streaks that repeat with the tile), so it
## repeats with no seams; the shape of the walls does the heavy lifting.
func _tex_rock() -> Image:
	var S := 128
	var img := _img(S)
	var big := _noise(311, 0.022, S)       # broad mottling
	var mid := _noise(312, 0.03, S)        # stain patches
	var hue := _noise(316, 0.04, S)        # ochre vs pink
	var grain := _noise(313, 0.4, S)       # grit
	var fleck := _noise(314, 0.18, S)      # where mineral flecks cluster
	var seep := _noise(317, 0.05, S)       # how far down a streak runs
	var r := RandomNumberGenerator.new()
	r.seed = 315
	# a tiled Voronoi for the faint fracture network
	var pts: Array[Vector2] = []
	for i in 22:
		pts.append(Vector2(r.randf() * S, r.randf() * S))
	for y in S:
		for x in S:
			var q := Vector2(x, y)
			var d1 := 1e9
			var d2 := 1e9
			for pt in pts:
				for oy in [-S, 0, S]:
					for ox in [-S, 0, S]:
						var dd := q.distance_to(pt + Vector2(ox, oy))
						if dd < d1:
							d2 = d1
							d1 = dd
						elif dd < d2:
							d2 = dd
			var bg := big.get_pixel(x, y).r
			var md := mid.get_pixel(x, y).r
			var g := grain.get_pixel(x, y).r
			# grey-brown rock, lighter and darker in broad sweeps
			var c := Color(0.25, 0.23, 0.21).lerp(Color(0.38, 0.35, 0.31), smoothstep(0.3, 0.75, bg))
			# warm staining: ochre/tan in places, a rusty pink in others
			var warm := Color(0.56, 0.42, 0.27).lerp(Color(0.48, 0.33, 0.29), smoothstep(0.35, 0.65, hue.get_pixel(x, y).r))
			c = c.lerp(warm, smoothstep(0.5, 0.85, md) * 0.6)
			# grit: fine light and dark speckle, and small dark pits
			c *= 0.8 + g * 0.4
			if g < 0.1:
				c = c.darkened(0.4)
			# dark wet streaks running down from seeps (repeat with the tile in x)
			var sx := seep.get_pixel(x, 0).r
			var run := seep.get_pixel((x + 37) % S, y).r
			if sx > 0.62:
				c = c.lerp(Color(0.1, 0.09, 0.08), smoothstep(0.64, 0.78, sx) * smoothstep(0.35, 0.65, run) * 0.4)
			# faint fractures
			var edge := d2 - d1
			if edge < 0.8 and big.get_pixel((x + 61) % S, (y + 23) % S).r > 0.55:
				c = c.darkened(0.35)
			c.a = 1.0
			img.set_pixel(x, y, c)
	# pale cream mineral flecks, clustered
	for i in 180:
		var px := r.randi_range(0, S - 1)
		var py := r.randi_range(0, S - 1)
		if fleck.get_pixel(px, py).r < 0.55:
			continue
		var col := Color(0.74, 0.66, 0.5) if r.randf() < 0.7 else Color(0.82, 0.76, 0.62)
		img.set_pixel(px, py, col)
		if r.randf() < 0.4:
			img.set_pixel((px + 1) % S, py, col.darkened(0.15))
	return img


## Gun stock wood (walnut): no planks or seams, just fine grain flowing along
## the length (u), wavy, with darker figure and a satin oil finish. Seamless.
func _tex_gunwood() -> Image:
	var S := 128
	var img := _img(S)
	var warp := _noise(351, 0.03, S)
	var fig := _noise(352, 0.05, S)
	var fine := _noise(353, 0.5, S)
	for y in S:
		for x in S:
			var w := warp.get_pixel(x, y).r
			var ph := (float(y) + w * 9.0) * TAU * 17.0 / float(S)
			var g := sin(ph) * 0.5 + 0.5
			var g2 := sin(ph * 3.0 + w * 5.0) * 0.5 + 0.5
			var c := Color(0.4, 0.22, 0.12).lerp(Color(0.26, 0.13, 0.07), pow(g, 3.0) * 0.45 + g2 * 0.1)
			c = c.lerp(Color(0.2, 0.1, 0.05), smoothstep(0.65, 0.9, fig.get_pixel(x, (y * 2) % S).r) * 0.25)
			c *= 0.9 + (fine.get_pixel(x, (y * 4) % S).r - 0.5) * 0.25
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## A fir bough for the pine cards (alpha cut): a stem down the middle (v runs
## out along the branch), side twigs, and needles swept forward off them, the
## whole spray widest in the middle and narrowing to the tip. With `snow`, the
## same envelope as soft white clumps lying on top.
func _tex_bough(snow: bool) -> Image:
	var W := 64
	var H := 128
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 341 if not snow else 342
	var n := _noise(343, 0.09, 128)
	var env := func(y: float) -> float:
		var t := y / float(H)
		return pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.7) * (1.0 - t * 0.25)
	if snow:
		for y in H:
			for x in W:
				var d := absf(x - W * 0.5) / (W * 0.5)
				var e: float = env.call(float(y)) * 0.8
				var v := n.get_pixel(x % 128, (y * 2) % 128).r
				if d < e * (0.55 + v * 0.6) and v > 0.38:
					var sh := 0.82 + v * 0.2 - d * 0.15
					img.set_pixel(x, y, Color(sh, sh, sh * 1.04, 1.0))
		return img
	var stroke := func(a: Vector2, b: Vector2, col: Color) -> void:
		var steps := int(a.distance_to(b) * 1.5) + 1
		for k in steps + 1:
			var q := a.lerp(b, float(k) / steps)
			var xi := int(q.x)
			var yi := int(q.y)
			if xi >= 0 and yi >= 0 and xi < W and yi < H:
				img.set_pixel(xi, yi, col)
	var greens := [Color(0.07, 0.13, 0.09), Color(0.1, 0.17, 0.11), Color(0.13, 0.21, 0.13), Color(0.06, 0.1, 0.08)]
	# side twigs off the stem, each carrying needles
	var y := 4.0
	while y < H - 6:
		var e: float = env.call(y)
		for side in [-1.0, 1.0]:
			var len := e * W * 0.48 * r.randf_range(0.75, 1.0)
			var base := Vector2(W * 0.5, y)
			var tip := base + Vector2(side * len, len * 0.55)
			stroke.call(base, tip, Color(0.14, 0.1, 0.07))
			# needles off the twig, swept forward (toward the bough tip)
			var k := 0.0
			while k < 1.0:
				var at: Vector2 = base.lerp(tip, k)
				var nl := r.randf_range(4.0, 8.0) * (1.0 - k * 0.4)
				for s2 in [-1.0, 1.0]:
					var dir := Vector2(side * 0.35 + s2 * 0.55, 1.0).normalized()
					stroke.call(at, at + dir * nl, greens[r.randi() % greens.size()] * r.randf_range(0.85, 1.25))
				k += 0.09
		y += r.randf_range(4.0, 6.0)
	# the stem
	stroke.call(Vector2(W * 0.5, 0), Vector2(W * 0.5, H - 4), Color(0.16, 0.11, 0.08))
	stroke.call(Vector2(W * 0.5 + 1, 0), Vector2(W * 0.5 + 1, H - 10), Color(0.12, 0.09, 0.06))
	return img


## Coal: near-black, blocky and faceted, with a dull sheen on the faces.
func _tex_coal() -> Image:
	var S := 64
	var img := _img(S)
	var n := _noise(321, 0.12, S)
	var f := _noise(322, 0.3, S)
	for y in S:
		for x in S:
			var v := n.get_pixel(x, y).r
			var c := Color(0.06, 0.058, 0.06) * (0.6 + 0.8 * v)
			if absf(f.get_pixel(x, y).r - 0.5) < 0.03:
				c = Color(0.02, 0.02, 0.02)            # cleavage lines
			elif v > 0.7:
				c = c.lerp(Color(0.2, 0.2, 0.22), 0.6)   # a sheen catching the light
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Cracks for the tunnel walls (a decal): a jagged main fracture with branches,
## dark at the core with a soft shadowed edge, on transparency.
func _tex_crack() -> Image:
	var S := 128
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 331
	var walks: Array = [[Vector2(4, S * 0.5 + r.randf_range(-10, 10)), 0.0, 3.2, 1.0]]
	var guard := 0
	while not walks.is_empty() and guard < 40:
		guard += 1
		var w: Array = walks.pop_back()
		var p: Vector2 = w[0]
		var ang: float = w[1]
		var width: float = w[2]
		var life: float = w[3]
		var steps := int(130 * life)
		for k in steps:
			ang += r.randf_range(-0.45, 0.45)
			ang = clampf(ang, -1.0, 1.0) if life >= 1.0 else ang
			p += Vector2.from_angle(ang) * 1.0
			if p.x < 1 or p.y < 1 or p.x > S - 2 or p.y > S - 2:
				break
			var wd: float = maxf(0.6, width * (1.0 - float(k) / steps))
			for oy in range(-3, 4):
				for ox in range(-3, 4):
					var dd := Vector2(ox, oy).length()
					var q := Vector2i(int(p.x) + ox, int(p.y) + oy)
					if q.x < 0 or q.y < 0 or q.x >= S or q.y >= S:
						continue
					var a := clampf(1.0 - (dd - wd * 0.5) / 1.6, 0.0, 1.0)
					if a <= 0.0:
						continue
					var cur := img.get_pixelv(q)
					var core := dd < wd * 0.5
					var col := Color(0.02, 0.015, 0.012, maxf(cur.a, a * (1.0 if core else 0.55)))
					img.set_pixelv(q, col)
			if r.randf() < 0.035 and life > 0.3:
				walks.append([p, ang + r.randf_range(0.6, 1.2) * (1.0 if r.randf() < 0.5 else -1.0), width * 0.6, life * 0.45])
	return img


func _tex_stone() -> Image:
	var img := _img(32)
	var n := _noise(101, 0.18, 32)
	for y in 32:
		for x in 32:
			var v := n.get_pixel(x, y).r
			var c := Color(0.3, 0.31, 0.32) * (0.65 + v * 0.55)
			if v > 0.7:
				c = c.lerp(Color(0.13, 0.18, 0.1), 0.6)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _tex_flash() -> Image:
	var img := _img(32)
	for y in 32:
		for x in 32:
			var p := Vector2(x - 15.5, y - 15.5) / 15.5
			var r := p.length()
			var a := p.angle()
			var spikes := pow(absf(cos(a * 3.0)), 8.0) * (1.0 - r)
			var core := clampf(1.0 - r * 2.2, 0.0, 1.0)
			var v := clampf(core + spikes * 1.4, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.85 * v + 0.15, 0.5 * v, v))
	return img


func _tex_flash_ragged(variant: int) -> Image:
	# an irregular burst: uneven spikes of random length and width, noisy hot core
	var img := _img(32)
	var r := RandomNumberGenerator.new()
	r.seed = 900 + variant * 77
	var spikes: Array = []
	for i in r.randi_range(5, 8):
		spikes.append([r.randf() * TAU, r.randf_range(0.45, 1.0), r.randf_range(0.12, 0.35)])
	for y in 32:
		for x in 32:
			var p := Vector2(x - 15.5, y - 15.5) / 15.5
			var d := p.length()
			var a := p.angle()
			var v := clampf(1.0 - d * r.randf_range(1.8, 2.6), 0.0, 1.0)
			for sp in spikes:
				var da := absf(angle_difference(a, float(sp[0])))
				var w: float = float(sp[2]) * (1.0 - d / float(sp[1]))
				if w > 0.0 and da < w:
					v = maxf(v, (1.0 - da / w) * (1.0 - d / float(sp[1])) * 1.3)
			v = clampf(v * r.randf_range(0.8, 1.1), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.6 + 0.4 * v, 0.25 + 0.6 * v * v, v))
	return img


func _tex_petal() -> Image:
	# a ragged tongue of flame, wide at the bottom (muzzle) and tapering forward
	var img := _img(32)
	for y in 32:
		var v := float(y) / 31.0
		var half := (1.0 - v) * 0.45 + 0.04
		for x in 32:
			var u := absf(float(x) / 31.0 - 0.5)
			var edge := half * (0.75 + 0.25 * sin(v * 23.0 + x * 0.7))
			var a := clampf(1.0 - u / maxf(edge, 0.001), 0.0, 1.0) * clampf(1.2 - v, 0.0, 1.0)
			var hot := clampf(1.0 - u / (edge * 0.45 + 0.001), 0.0, 1.0)
			img.set_pixel(x, 31 - y, Color(1.0, 0.55 + 0.45 * hot, 0.2 + 0.6 * hot, a))
	return img


func _tex_blood() -> Image:
	var img := _img(64)
	img.fill(Color(0, 0, 0, 0))
	for i in 9:
		var c := Vector2(32, 32) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 18) * (0.0 if i == 0 else 1.0)
		var r := rng.randf_range(4, 13) if i > 0 else 14.0
		for y in 64:
			for x in 64:
				if Vector2(x, y).distance_to(c) < r:
					img.set_pixel(x, y, Color(0.32, 0.02, 0.02, 0.9))
	for i in 20:
		var p := Vector2(32, 32) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(14, 30)
		img.set_pixel(clampi(int(p.x), 0, 63), clampi(int(p.y), 0, 63), Color(0.3, 0.02, 0.02, 0.9))
	return img


## Dirt and damp rising up a wall from the ground: dense at the bottom row,
## breaking up into streaks and blotches higher up. Row 63 is the ground.
func _tex_grime() -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = 404
	var img := _img(64)
	var n := _noise(405, 0.09, 64)
	var cols: Array = []
	for x in 64:
		cols.append(r.randf_range(0.0, 1.0))
	for y in 64:
		for x in 64:
			var up := 1.0 - float(y) / 63.0           # 0 at the ground, 1 at the top
			var streak: float = cols[x] * 0.5 + cols[(x + 1) % 64] * 0.25 + cols[(x + 63) % 64] * 0.25
			var reach := 0.25 + streak * 0.5 + n.get_pixel(x, y).r * 0.35
			var a := clampf((reach - up) * 2.2, 0.0, 1.0) * clampf(0.35 + n.get_pixel(x, y).r * 0.9, 0.0, 1.0)
			# soft fade at the sides so tiles don't show a hard edge
			a *= clampf(minf(x, 63 - x) / 8.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.035, 0.03, 0.02, minf(a * 1.15, 0.95)))
	return img


## A blood splash on a wall: a heavy splat, flecks around it, and drips
## running down from it. Row 0 is the top.
func _tex_blood_wall() -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = 517
	var img := _img(64)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(0.3, 0.015, 0.015, 0.92)
	var dark := Color(0.17, 0.01, 0.01, 0.95)
	var centre := Vector2(32, 22)
	for i in 8:
		var c := centre + Vector2(r.randf_range(-9, 9), r.randf_range(-6, 6)) * (0.0 if i == 0 else 1.0)
		var rad := 9.0 if i == 0 else r.randf_range(2.5, 6.0)
		for y in 64:
			for x in 64:
				if Vector2(x, y).distance_to(c) < rad:
					img.set_pixel(x, y, dark if Vector2(x, y).distance_to(c) < rad * 0.5 else col)
	for i in 40:
		var p := centre + Vector2.from_angle(r.randf() * TAU) * r.randf_range(10, 28)
		img.set_pixel(clampi(int(p.x), 0, 63), clampi(int(p.y), 0, 63), col)
	for i in 6:
		var x := int(centre.x + r.randf_range(-10, 10))
		var len := r.randi_range(10, 38)
		for y in range(int(centre.y), mini(63, int(centre.y) + len)):
			img.set_pixel(x, y, col)
			if y == int(centre.y) + len - 1:
				img.set_pixel(clampi(x + 1, 0, 63), y, col)
	return img


## Trodden snow: blue-white with soft drifts, footprint dimples and grit.
func _tex_snow() -> Image:
	var img := _img(64)
	var n := _noise(611, 0.06, 64)
	var g := _noise(612, 0.3, 64)
	for y in 64:
		for x in 64:
			var v := n.get_pixel(x, y).r
			var c := Color(0.66, 0.69, 0.76) * (0.86 + v * 0.22)
			if g.get_pixel(x, y).r > 0.78:
				c = c.darkened(0.18)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	return img


## Metal shavings (swarf) for floor decals: tight curls and loose spirals of
## bright steel with a dark edge, scattered like they fell off a lathe.
func _tex_shavings() -> Image:
	var r := RandomNumberGenerator.new()
	r.seed = 733
	var img := _img(64)
	img.fill(Color(0, 0, 0, 0))
	for i in 26:
		var c := Vector2(r.randf_range(8, 56), r.randf_range(8, 56))
		var r0 := r.randf_range(1.5, 4.0)
		var turns := r.randf_range(0.8, 2.6)
		var a0 := r.randf() * TAU
		var grow := r.randf_range(0.5, 1.6)
		var steps := int(turns * 40)
		for k in steps:
			var a := a0 + float(k) / 40.0 * TAU
			var rad := r0 + grow * float(k) / 40.0
			var p := c + Vector2(cos(a), sin(a) * r.randf_range(0.55, 0.7)) * rad
			var x := clampi(int(p.x), 0, 63)
			var y := clampi(int(p.y), 0, 63)
			var lit := 0.55 + 0.45 * absf(sin(a * 1.5))
			img.set_pixel(x, y, Color(0.62 * lit, 0.64 * lit, 0.68 * lit, 0.95))
			var y2 := clampi(y + 1, 0, 63)
			if img.get_pixel(x, y2).a < 0.5:
				img.set_pixel(x, y2, Color(0.12, 0.11, 0.1, 0.8))
	return img


## A dead leaf sprite (white, tinted per particle): a pointed oval with a stem
## and a darker midrib, a ragged bite out of one edge.
func _tex_leaf() -> Image:
	var img := _img(16)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		for x in 16:
			var u := (x - 7.5) / 7.5
			var v := (y - 7.0) / 6.5
			var w := 0.55 * (1.0 - v * v) * (1.0 - 0.3 * v)
			if absf(u) < w and absf(v) <= 1.0 and not (u > 0.25 and v < -0.2 and v > -0.55):
				var c := 0.85 - absf(u) * 0.25
				if absf(u) < 0.08:
					c = 0.55                                   # midrib
				img.set_pixel(x, y, Color(c, c, c, 1.0))
	for y in range(13, 16):
		img.set_pixel(7, y, Color(0.5, 0.5, 0.5, 1.0))         # stem
	return img


func _tex_hole() -> Image:
	var img := _img(16)
	for y in 16:
		for x in 16:
			var r := Vector2(x - 7.5, y - 7.5).length()
			var a := clampf(1.0 - (r - 2.0) / 5.0, 0.0, 1.0)
			var c := Color(0.02, 0.02, 0.02) if r < 2.5 else Color(0.1, 0.09, 0.08)
			c.a = a * 0.95
			img.set_pixel(x, y, c)
	return img


func _tex_scorch() -> Image:
	var img := _img(64)
	var n := _noise(111, 0.1, 64)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf((1.0 - r) * 1.6 * (0.6 + n.get_pixel(x, y).r * 0.6), 0.0, 0.95)
			img.set_pixel(x, y, Color(0.02, 0.02, 0.02, a))
	return img


func _tex_soft() -> Image:
	var img := _img(16)
	for y in 16:
		for x in 16:
			var r := Vector2(x - 7.5, y - 7.5).length() / 7.5
			var a := clampf(1.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return img
