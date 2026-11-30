extends SceneTree
## Bakes the pig carcass meshes from tools/pigs/build_pigs.py's raw arrays into
## assets/models/pigs/pig_meshes.res (read by scripts/maps/pig_carcass.gd):
##     IN=<dir with pigs.json + pigs.bin> godot --headless --path . --script tools/pigs/bake_meshes.gd
## The resource is a plain Resource whose metadata holds "meshes" (name -> ArrayMesh,
## name = <pose>[_<open>]_<lod>), "anchors" (pose mesh -> {anchor: [x, y, z, nx, ny, nz]})
## and "info" (name -> {tris, aabb}). Raw arrays, not glTF: CUSTOM0 / CUSTOM1 stay
## RGBA8 and nothing is compressed or given automatic LODs.

const OUT := "res://assets/models/pigs/pig_meshes.res"


func _init() -> void:
	var meshes := {}
	var info := {}
	var all_anchors := {}
	# IN: one or more build dirs (colon-separated, e.g. parallel shards)
	for dir in OS.get_environment("IN").split(":", false):
		var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/pigs.json"))
		var blob := FileAccess.get_file_as_bytes(dir + "/pigs.bin")
		all_anchors.merge(idx["anchors"], true)
		_bake(idx, blob, meshes, info)
	# the pile's near level is the lying pose's mid mesh (build_pigs.py aliases it when both are in
	# one build; parallel shards are joined here)
	for pr in [["pile_side", "side_stiff"], ["pile_back", "back"], ["pile_belly", "belly"]]:
		if not meshes.has(pr[0] + "_0") and meshes.has(pr[1] + "_1"):
			meshes[pr[0] + "_0"] = meshes[pr[1] + "_1"]
			info[pr[0] + "_0"] = info[pr[1] + "_1"]
	var r := Resource.new()
	r.set_meta("meshes", meshes)
	r.set_meta("anchors", all_anchors)
	r.set_meta("info", info)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err := ResourceSaver.save(r, OUT, ResourceSaver.FLAG_COMPRESS)
	print("PIGBAKE wrote %d meshes -> %s (err %d)" % [meshes.size(), OUT, err])
	quit()


func _bake(idx: Dictionary, blob: PackedByteArray, meshes: Dictionary, info: Dictionary) -> void:
	for name in idx["meshes"]:
		var e: Dictionary = idx["meshes"][name]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _v3(_slice(blob, e["P"]).to_float32_array())
		arrays[Mesh.ARRAY_NORMAL] = _v3(_slice(blob, e["N"]).to_float32_array())
		var cf := _slice(blob, e["C"]).to_float32_array()
		var cols := PackedColorArray()
		cols.resize(cf.size() / 4)
		for i in cols.size():
			cols[i] = Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3])
		arrays[Mesh.ARRAY_COLOR] = cols
		var uf := _slice(blob, e["UV"]).to_float32_array()
		var uv := PackedVector2Array()
		uv.resize(uf.size() / 2)
		for i in uv.size():
			uv[i] = Vector2(uf[i * 2], uf[i * 2 + 1])
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_CUSTOM0] = _slice(blob, e["CU"])
		arrays[Mesh.ARRAY_CUSTOM1] = _slice(blob, e["C1"])
		# (Godot's front faces wind the other way round from the builder's)
		var t := _slice(blob, e["T"]).to_int32_array()
		for i in range(0, t.size(), 3):
			var k := t[i + 1]
			t[i + 1] = t[i + 2]
			t[i + 2] = k
		arrays[Mesh.ARRAY_INDEX] = t
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
		m.resource_name = name
		meshes[name] = m
		info[name] = {"tris": int(e["tris"]), "aabb": e["aabb"]}


func _slice(blob: PackedByteArray, ent: Array) -> PackedByteArray:
	return blob.slice(int(ent[0]), int(ent[0]) + int(ent[1]))


func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(f.size() / 3)
	for i in o.size():
		o[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return o
