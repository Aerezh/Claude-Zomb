extends RefCounted
## Props built from dozens of small parts (the gun crate, the bench, the altar,
## sandbags, wire, the ammo crate, the walls) drawn as one mesh per material,
## not one draw per part (and one more per shadowed light). A part under 10 cm
## stops casting a shadow: at that size it only ever made a speck in the atlas.
##
## The object-box-mapped materials (uv_mode 2) take the texture from each
## part's own space, so the merged mesh carries those UVs itself and draws with
## a copy of the material that reads them off the mesh (uv_mode 0): it looks
## exactly as the separate parts did.

const SMALL := 0.1

static var _uv_mats := {}      # an object-box-mapped material -> its copy on mesh UVs


## Merges the static parts under `root` into new children of `root` (returned).
## Anything under a node in `skip` is left alone (lids, the guns on display,
## rounds that come and go), but for its small parts no longer casting. With
## `keep` the parts stay in the tree, hidden and marked "merged" (a structure
## breaks into them); otherwise they're freed.
static func merge(root: Node3D, skip: Array = [], keep: bool = false) -> Array[MeshInstance3D]:
	var skipset := {}
	for n in skip:
		if n != null:
			skipset[n] = true
	var flat := {}           # [mesh, box uv] -> its triangles, unindexed
	var groups := {}
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		# its transform in root's space, through parents that must all be plain and shown
		var xf := mi.transform
		var a: Node = mi.get_parent()
		var ok := true
		var skipped := false
		while a != root:
			if skipset.has(a):
				skipped = true
			elif not (a is Node3D) or a.get_script() != null or not (a as Node3D).visible:
				ok = false
				break
			xf = (a as Node3D).transform * xf
			a = a.get_parent()
		if not ok:
			continue
		var shadow := mi.cast_shadow
		var ext := (Transform3D(xf.basis, Vector3.ZERO) * mi.mesh.get_aabb()).size
		if maxf(ext.x, maxf(ext.y, ext.z)) < SMALL:
			shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if skipped:
			mi.cast_shadow = shadow
			continue
		if not _mergeable(mi) or xf.basis.determinant() <= 0.0:
			continue
		var mat: Material = mi.material_override
		var box_uv := mat is ShaderMaterial and int((mat as ShaderMaterial).get_shader_parameter("uv_mode")) == 2
		var fk := "%d|%d" % [mi.mesh.get_instance_id(), int(box_uv)]
		if not flat.has(fk):
			flat[fk] = _flat(mi.mesh, box_uv)
		if flat[fk].is_empty():
			continue
		var key := "%d|%d|%d|%.2f|%.2f" % [mat.get_instance_id(), shadow, mi.layers, mi.visibility_range_begin, mi.visibility_range_end]
		if not groups.has(key):
			groups[key] = {"mat": mat, "box_uv": box_uv, "shadow": shadow, "src": mi, "parts": []}
		groups[key]["parts"].append([mi, xf, flat[fk]])
	var out: Array[MeshInstance3D] = []
	for key in groups:
		var g: Dictionary = groups[key]
		var parts: Array = g["parts"]
		if parts.size() < 2:
			(parts[0][0] as MeshInstance3D).cast_shadow = g["shadow"]     # a lone small part just stops casting
			continue
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var uvs := PackedVector2Array()
		for p in parts:
			var xf: Transform3D = p[1]
			var f: Array = p[2]
			verts.append_array(xf * (f[0] as PackedVector3Array))
			var nb := xf.basis.inverse().transposed()
			var n: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (f[1] as PackedVector3Array)
			if not xf.basis.is_conformal() or absf(nb.get_scale().x - 1.0) > 0.001:
				for i in n.size():
					n[i] = n[i].normalized()
			norms.append_array(n)
			uvs.append_array(f[2])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var src: MeshInstance3D = g["src"]
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = _uv_mat(g["mat"]) if g["box_uv"] else g["mat"]
		mi.cast_shadow = g["shadow"]
		mi.layers = src.layers
		mi.visibility_range_begin = src.visibility_range_begin
		mi.visibility_range_end = src.visibility_range_end
		root.add_child(mi)
		out.append(mi)
		for p in parts:
			var pm: MeshInstance3D = p[0]
			if keep:
				pm.visible = false
				pm.set_meta("merged", true)
			else:
				pm.get_parent().remove_child(pm)
				pm.free()
	return out


static func _mergeable(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.material_override == null or not mi.visible or mi.get_child_count() > 0:
		return false
	if mi.mesh.get_surface_count() != 1 or mi.skin != null or mi.transparency > 0.0 or mi.has_meta("nobatch"):
		return false
	var m := mi.material_override
	if m is ShaderMaterial:
		# only the PS2 surface shaders: anything else may read its own object space
		return (m as ShaderMaterial).shader == Art.shader or (m as ShaderMaterial).shader == Art.metal_shader
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
			and (not b.uv1_triplanar or b.uv1_world_triplanar) and not b.vertex_color_use_as_albedo
	return false


## A part's triangles as plain arrays [verts, normals, uvs], unindexed. With
## `box_uv` the UVs are the shader's object-space box mapping (a bevelled box
## already has them); [] if the part can't be merged.
static func _flat(m: Mesh, box_uv: bool) -> Array:
	if m is ArrayMesh and (m as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
		return []      # (the primitive meshes are all triangles)
	var a := m.surface_get_arrays(0)
	if a[Mesh.ARRAY_BONES] != null or a[Mesh.ARRAY_COLOR] != null:
		return []
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	if n.size() != v.size():
		return []
	var idx = a[Mesh.ARRAY_INDEX]
	if idx != null and (idx as PackedInt32Array).size() > 0:
		var ix: PackedInt32Array = idx
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var uv2 := PackedVector2Array()
		v2.resize(ix.size())
		n2.resize(ix.size())
		uv2.resize(ix.size())
		var has_uv := uv.size() == v.size()
		for i in ix.size():
			v2[i] = v[ix[i]]
			n2[i] = n[ix[i]]
			uv2[i] = uv[ix[i]] if has_uv else Vector2.ZERO
		v = v2
		n = n2
		uv = uv2
	if box_uv and not (m is ArrayMesh and m.has_meta("size")):
		# the shader's uv_mode 2: box_uv(VERTEX, NORMAL) * 4 in the part's own space
		uv = PackedVector2Array()
		uv.resize(v.size())
		for i in v.size():
			var p := v[i]
			var an := n[i].abs()
			if an.y >= an.x and an.y >= an.z:
				uv[i] = Vector2(p.x, p.z) * 4.0
			elif an.x >= an.z:
				uv[i] = Vector2(p.z, -p.y) * 4.0
			else:
				uv[i] = Vector2(p.x, -p.y) * 4.0
	elif uv.size() != v.size():
		uv = PackedVector2Array()
		uv.resize(v.size())
		uv.fill(Vector2.ZERO)
	return [v, n, uv]


static func _uv_mat(m: ShaderMaterial) -> ShaderMaterial:
	if not _uv_mats.has(m):
		var d: ShaderMaterial = m.duplicate()
		d.set_shader_parameter("uv_mode", 0)
		_uv_mats[m] = d
	return _uv_mats[m]
