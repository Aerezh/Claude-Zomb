class_name Kit
## Meshes modelled in Blender for the world (tools/blender/props.py and the
## other world-asset scripts -> assets/models/*.glb), by object name:
## [mesh, material]. The material is the world shader on the mesh's own UVs
## with the baked colour (its procedural material times ambient occlusion) and
## the baked normal map.

static var _cache := {}


static func parts(path: String, rough: float = 0.82, spec: float = 0.22) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var out := {}
	var ps: PackedScene = load(path)
	var n: Node = ps.instantiate()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = Art.shader
		m.set_shader_parameter("uv_mode", 0)
		m.set_shader_parameter("affine", 0.0)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("spec", spec)
		if src:
			m.set_shader_parameter("albedo_tex", src.albedo_texture)
			if src.normal_enabled and src.normal_texture:
				m.set_shader_parameter("normal_tex", src.normal_texture)
				m.set_shader_parameter("use_normal", true)
		out[String(mi.name)] = [mi.mesh, m]
	n.free()
	_cache[path] = out
	return out


static var _tinted := {}


## The kit material, tinted (cached per colour: few materials = more batching).
static func tinted(m: ShaderMaterial, t: Color) -> ShaderMaterial:
	t = Color(snappedf(t.r, 0.05), snappedf(t.g, 0.05), snappedf(t.b, 0.05))
	var key := "%d|%s" % [m.get_instance_id(), t.to_html()]
	if not _tinted.has(key):
		var d: ShaderMaterial = m.duplicate()
		d.set_shader_parameter("tint", t)
		_tinted[key] = d
	return _tinted[key]
