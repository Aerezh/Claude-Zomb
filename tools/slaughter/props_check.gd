extends SceneTree
## Headless check of scripts/maps/slaughter_props.gd: calls every function with
## seeds 1..5 and every kind/variant and asserts the part format (Arrays of
## {"mesh": 1-surface ArrayMesh, "mat": Material, "xf"}), the triangle budgets,
## the documented sizes (+-15 %), determinism (same seed -> identical vertex
## arrays, built twice with the cache cleared) and the pile's contract
## (instance count, every instance top <= pile_surface_y + 0.3).
##     godot --headless --path . --script tools/slaughter/props_check.gd
## Prints one line per prop kind ("ok"/"FAIL ...") and "PROPS_CHECK PASS|FAIL n".

var SP: GDScript      # loaded after the first frame (the script uses the Art autoload)

var fails := 0
var lines := 0


func _init() -> void:
	await process_frame
	SP = load("res://scripts/maps/slaughter_props.gd")
	if SP == null or not SP.can_instantiate():
		_fail("slaughter_props.gd does not compile")
		print("PROPS_CHECK FAIL 1")
		quit(1)
		return
	_run()
	print("PROPS_CHECK %s %d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


func _fail(what: String) -> void:
	fails += 1
	print("FAIL ", what)


func _parts_ok(name: String, parts: Variant, allow_null_mat := false) -> bool:
	if not parts is Array or (parts as Array).is_empty():
		_fail("%s: parts not a non-empty Array" % name)
		return false
	for p in parts:
		if not p is Dictionary or not p.has("mesh") or not p.has("mat"):
			_fail("%s: part not a {mesh, mat} Dictionary" % name)
			return false
		var m = p["mesh"]
		if not m is ArrayMesh or (m as ArrayMesh).get_surface_count() != 1:
			_fail("%s: mesh not a 1-surface ArrayMesh" % name)
			return false
		var a := (m as ArrayMesh).surface_get_arrays(0)
		if a[Mesh.ARRAY_NORMAL] == null or a[Mesh.ARRAY_TEX_UV] == null:
			_fail("%s: mesh lacks normals or UVs" % name)
			return false
		if p["mat"] == null and not allow_null_mat:
			_fail("%s: part without a material" % name)
			return false
		if p["mat"] != null and not p["mat"] is Material:
			_fail("%s: mat not a Material" % name)
			return false
	return true


func _tris(parts: Array) -> int:
	var t := 0
	for p in parts:
		t += (p["mesh"] as ArrayMesh).surface_get_array_len(0) / 3
	return t


func _aabb(parts: Array) -> AABB:
	var bb := AABB()
	for i in parts.size():
		var b: AABB = (parts[i].get("xf", Transform3D()) as Transform3D) * (parts[i]["mesh"] as Mesh).get_aabb()
		bb = b if i == 0 else bb.merge(b)
	return bb


func _sig(parts: Array) -> int:
	var h := 0
	for p in parts:
		var v: PackedVector3Array = (p["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		h = hash([h, v.to_byte_array()])
	return h


## Builds twice (cache cleared) and compares; returns the first build.
func _det(name: String, f: Callable) -> Variant:
	SP._memo.clear()
	var a = f.call()
	SP._memo.clear()
	var b = f.call()
	var pa: Array = a if a is Array else (a["parts"] if (a as Dictionary).has("parts") else [a])
	var pb: Array = b if b is Array else (b["parts"] if (b as Dictionary).has("parts") else [b])
	if _sig(pa) != _sig(pb):
		_fail("%s: not deterministic" % name)
	return a


func _within(name: String, got: float, want: float, tol := 0.15) -> void:
	if got < want * (1.0 - tol) or got > want * (1.0 + tol):
		_fail("%s: %.3f, want %.3f +-%d%%" % [name, got, want, int(tol * 100)])


func _report(name: String, tris: int, bb: AABB) -> void:
	lines += 1
	print("%-28s tris %4d  size %.2f x %.2f x %.2f" % [name, tris, bb.size.x, bb.size.y, bb.size.z])


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	for s in range(1, 6):
		# lying carcasses
		for v in 5:
			for rot in [0.0, 0.5, 1.0]:
				var nm := "carcass v%d r%.1f s%d" % [v, rot, s]
				var parts = _det(nm, func(): return SP.carcass(v, rot, s))
				if not _parts_ok(nm, parts):
					continue
				var t := _tris(parts)
				var bb := _aabb(parts)
				if s == 1 and rot == 0.5:
					_report("carcass v%d" % v, t, bb)
				if t > 900:
					_fail("%s: %d tris > 900" % [nm, t])
				var length := maxf(bb.size.z, bb.size.x)
				if length < 1.3 or length > 1.95:
					_fail("%s: length %.2f outside 1.3..1.95" % [nm, length])
				if bb.size.y > (0.9 if v == 1 else 0.6):
					_fail("%s: height %.2f" % [nm, bb.size.y])
				if bb.position.y < -0.001:
					_fail("%s: below the floor %.3f" % [nm, bb.position.y])
		for v in 3:
			var nm := "carcass_low v%d s%d" % [v, s]
			var parts = _det(nm, func(): return SP.carcass_low(v, s))
			if _parts_ok(nm, parts):
				if s == 1:
					_report("carcass_low v%d" % v, _tris(parts), _aabb(parts))
				if _tris(parts) > 160:
					_fail("%s: %d tris > 160" % [nm, _tris(parts)])
		for k in ["whole", "split", "gutted", "frozen"]:
			var nm := "hanging %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.hanging_carcass(k, s))
			if not d is Dictionary or not d.has("length") or not d.has("radius"):
				_fail(nm + ": bad dictionary")
				continue
			if _parts_ok(nm, d["parts"]):
				var bb := _aabb(d["parts"])
				if s == 1:
					_report("hanging %s" % k, _tris(d["parts"]), bb)
				if _tris(d["parts"]) > 700:
					_fail("%s: %d tris > 700" % [nm, _tris(d["parts"])])
				if d["length"] < 1.65 or d["length"] > 1.9:
					_fail("%s: length %.2f" % [nm, d["length"]])
				if absf(-bb.position.y - float(d["length"])) > 0.02:
					_fail("%s: length %.2f but the mesh hangs to %.2f" % [nm, d["length"], -bb.position.y])
				if bb.end.y > 0.12:
					_fail("%s: reaches %.2f above the hook" % [nm, bb.end.y])
		for k in ["hind_leg", "fore_leg", "trotter", "head", "ribs"]:
			var nm := "limb %s s%d" % [k, s]
			var parts = _det(nm, func(): return SP.severed_limb(k, s))
			if _parts_ok(nm, parts):
				var bb := _aabb(parts)
				if s == 1:
					_report("limb %s" % k, _tris(parts), bb)
				if _tris(parts) > 150:
					_fail("%s: %d tris > 150" % [nm, _tris(parts)])
				var want: float = {"hind_leg": 0.7, "fore_leg": 0.5, "trotter": 0.18, "head": 0.35, "ribs": 0.6}[k]
				_within(nm + " length", maxf(bb.size.x, bb.size.z), want, 0.2)
				if absf(bb.position.y) > 0.002:
					_fail("%s: lowest point at %.3f" % [nm, bb.position.y])
		for k in ["butcher", "cutting", "block"]:
			var nm := "workbench %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.workbench(k, s))
			if _parts_ok(nm, d["parts"]):
				var bb := _aabb(d["parts"])
				if s == 1:
					_report(nm, _tris(d["parts"]), bb)
				if _tris(d["parts"]) > 400:
					_fail("%s: %d tris > 400" % [nm, _tris(d["parts"])])
				_size_ok(nm, bb, d["size"])
		for k in ["dish", "cage", "tube"]:
			var nm := "lamp %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.hanging_lamp(k, s))
			if _parts_ok(nm, d["parts"]) and _parts_ok(nm + " bulb", [d["bulb"]], true):
				var bb := _aabb(d["parts"] + [d["bulb"]])
				if s == 1:
					_report(nm, _tris(d["parts"]) + _tris([d["bulb"]]), bb)
				if _tris(d["parts"]) + _tris([d["bulb"]]) > 200:
					_fail("%s: %d tris > 200" % [nm, _tris(d["parts"]) + _tris([d["bulb"]])])
				_within(nm + " drop", -bb.position.y, d["drop"], 0.1)
				if d["bulb"]["mat"] != null:
					_fail(nm + ": the bulb has a material")
		for k in ["dehider", "hide_press", "split_platform", "wash_cabinet", "boiler", "compressor", "tallow_tank", "feed_hopper", "stun_box"]:
			var nm := "machine %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.machine(k, s))
			if _parts_ok(nm, d["parts"]):
				if s == 1:
					_report(nm, _tris(d["parts"]), _aabb(d["parts"]))
				_size_ok(nm, _aabb(d["parts"]), d["size"])
		for k in ["locker_row", "bench_seat", "sink", "shower", "toilet", "desk", "chair", "cabinet", "corkboard", "calendar", "pallet", "crate_stack", "hose_reel", "tub_of_limbs"]:
			var nm := "room_kit %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.room_kit(k, s))
			if _parts_ok(nm, d["parts"]):
				if s == 1:
					_report(nm, _tris(d["parts"]), _aabb(d["parts"]))
				# open doors and drawers swing out past the body (the collider box), the hose lies on the
				# floor in front, the desk lamp stands on the desk, wall-hung things are paper thin
				var loose: Array = {"desk": ["y"], "locker_row": ["z"], "cabinet": ["z"], "toilet": ["z"], "hose_reel": ["z"],
					"corkboard": ["z"], "calendar": ["z"]}.get(k, [])
				_size_ok(nm, _aabb(d["parts"]), d["size"], loose)
		for k in ["meat", "hand_truck", "gurney"]:
			var nm := "trolley %s s%d" % [k, s]
			var d = _det(nm, func(): return SP.trolley(k, s))
			if _parts_ok(nm, d["parts"]):
				if s == 1:
					_report(nm, _tris(d["parts"]), _aabb(d["parts"]))
				_size_ok(nm, _aabb(d["parts"]), d["size"])
		for e in [["scald_tank", func(): return SP.scald_tank(s)], ["dehairer", func(): return SP.dehairer(s)], ["offal_tub", func(): return SP.offal_tub(s)]]:
			var nm := "%s s%d" % [e[0], s]
			var d = _det(nm, e[1])
			if _parts_ok(nm, d["parts"]):
				if s == 1:
					_report(nm, _tris(d["parts"]), _aabb(d["parts"]))
				_size_ok(nm, _aabb(d["parts"]), d["size"])
		for e in [["blood_pool", func(): return SP.blood_pool(1.5, s)], ["blood_frozen", func(): return SP.blood_frozen(1.0, s)]]:
			var nm := "%s s%d" % [e[0], s]
			var d = _det(nm, e[1])
			if _parts_ok(nm, [d]):
				var bb := _aabb([d])
				if s == 1:
					_report(nm, _tris([d]), bb)
				if bb.position.y < 0.003 or bb.end.y > 0.013:
					_fail("%s: y %.4f..%.4f" % [nm, bb.position.y, bb.end.y])
		for e in [["pen 6 gate", func(): return SP.pen_section(6.0, true, s), Vector3(6.0, 1.15, 0.0)], ["pen 6", func(): return SP.pen_section(6.0, false, s), Vector3(6.0, 1.15, 0.0)],
				["trough 5", func(): return SP.feed_trough(5.0, s), Vector3(5.0, 0.35, 0.5)], ["rail 12", func(): return SP.meat_rail(12.0), Vector3(12.0, 0.88, 0.0)],
				["gambrel", func(): return SP.gambrel_hook(s), Vector3(0.6, 0.54, 0.0)], ["curtain 4x3", func(): return SP.strip_curtain(4.0, 3.0, s), Vector3(4.1, 3.04, 0.0)],
				["offal_heap", func(): return SP.offal_heap(s), Vector3(1.2, 0.0, 1.2)], ["ladder 10", func(): return SP.ladder(10.0), Vector3(0.45, 10.0, 0.06)],
				["chain 3", func(): return SP.chain(3.0), Vector3(0.0, 3.0, 0.0)], ["hook_chain 4", func(): return SP.hook_chain(4.0), Vector3(0.0, 4.0, 0.0)],
				["cable 3", func(): return SP.hanging_lamp_cable(3.0), Vector3(0.0, 3.0, 0.0)]]:
			var nm := "%s s%d" % [e[0], s]
			var parts = _det(nm, e[1])
			if _parts_ok(nm, parts):
				var bb := _aabb(parts)
				if s == 1:
					_report(e[0], _tris(parts), bb)
				var want: Vector3 = e[2]
				for ax in 3:
					if want[ax] > 0.0:
						_within("%s axis %d" % [nm, ax], bb.size[ax], want[ax], 0.25 if e[0] == "offal_heap" else 0.15)
	# the pile
	var area := Rect2(30, -50, 32, 38)
	var holder := Node3D.new()
	root.add_child(holder)
	SP._memo.clear()
	var tp := Time.get_ticks_msec()
	var mmis: Array = SP.pile(holder, area, 2600, 4242, -10.0)
	print("pile built in %d ms: %d MultiMeshInstance3D" % [Time.get_ticks_msec() - tp, mmis.size()])
	var total := 0
	var worst := -INF
	var lowest := INF
	var by_mesh := {}
	for m in mmis:
		var mmi := m as MultiMeshInstance3D
		if not mmi.has_meta("nobatch") or mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or mmi.visibility_range_end != 45.0:
			_fail("pile: a chunk without nobatch / with shadows / wrong range")
		var mm := mmi.multimesh
		var mb := mm.mesh.get_aabb()
		if not by_mesh.has(mm.mesh):
			by_mesh[mm.mesh] = true
		total += mm.instance_count
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var ib := t * mb
			var s: float = SP.pile_surface_y(t.origin.x, t.origin.z, area, 4242, -10.0)
			worst = maxf(worst, ib.end.y - s)
			lowest = minf(lowest, ib.position.y)
			if not mmi.custom_aabb.grow(0.5).encloses(ib):
				_fail("pile: an instance outside its chunk's AABB")
	print("pile: %d instances (want 2600), top - surface max %.3f (<= 0.3), lowest %.2f, mound tris %d" % [total, worst, lowest, _tris([SP.pile_mound(area, 4242, -10.0)])])
	if total != 2600:
		_fail("pile: %d instances" % total)
	if worst > 0.3:
		_fail("pile: an instance top %.3f above the surface" % worst)
	var smin := INF
	var smax := -INF
	for x in range(30, 63, 2):
		for z in range(-50, -11, 2):
			var y: float = SP.pile_surface_y(x, z, area, 4242, -10.0)
			smin = minf(smin, y)
			smax = maxf(smax, y)
	print("pile_surface_y range %.2f .. %.2f (want -8.2 .. -7.0)" % [smin, smax])
	if smin < -8.25 or smax > -6.99:
		_fail("pile surface out of range")
	# limbs
	var items := []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in ["hind_leg", "fore_leg", "trotter", "head", "ribs"]:
		for i in 10:
			items.append([k, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(r.randf() * 10, 0, r.randf() * 10))])
	var lm: Array = SP.limb_multimesh(holder, items, 9)
	var n := 0
	for m in lm:
		n += (m as MultiMeshInstance3D).multimesh.instance_count
		if (m as MultiMeshInstance3D).visibility_range_end != 40.0:
			_fail("limbs: range")
	print("limb_multimesh: %d nodes, %d instances (from %d items)" % [lm.size(), n, items.size()])
	print("textures: ", DirAccess.get_files_at("res://assets/textures/slaughter"))
	print("check took %d ms, %d report lines" % [Time.get_ticks_msec() - t0, lines])
	holder.queue_free()


func _size_ok(nm: String, bb: AABB, size: Vector3, loose: Array = []) -> void:
	_within(nm + " x", bb.size.x, size.x)
	if not loose.has("z"):
		_within(nm + " z", bb.size.z, size.z)
	if not loose.has("y"):
		_within(nm + " y", bb.size.y, size.y)
	if absf(bb.get_center().x) > size.x * 0.1 or (absf(bb.get_center().z) > size.z * 0.15 and not loose.has("z")):
		_fail("%s: not centred (%.2f, %.2f)" % [nm, bb.get_center().x, bb.get_center().z])
	if bb.position.y < -0.005:
		_fail("%s: below the floor %.3f" % [nm, bb.position.y])
