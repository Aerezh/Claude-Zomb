extends SceneTree
## Contact sheets of the slaughterhouse props (scripts/maps/slaughter_props.gd)
## in the game's PS2 materials under a dim warm lamp, like the map's.
##     OUT=/some/dir SHEETS="carcass,hanging,limbs,bench,machines,kit,pile" godot --path . --script tools/slaughter/props_sheet.gd
## (needs a display). Writes $OUT/sheet_<name>.png. LIGHT=bright for an even
## light (checking shapes), default dim (the game's look).

var SP: GDScript
const TW := 360
const TH := 280

var bright := false


func _init() -> void:
	await process_frame
	SP = load("res://scripts/maps/slaughter_props.gd")
	var out := OS.get_environment("OUT")
	if out == "":
		out = "/tmp"
	bright = OS.get_environment("LIGHT") == "bright"
	var sheets := (OS.get_environment("SHEETS") if OS.get_environment("SHEETS") != "" else "carcass,hanging,limbs,bench,machines,kit,pile").split(",")
	for s in sheets:
		var tiles := _tiles(s)
		var cols := 5 if s != "carcass" else 3
		if s == "pile":
			cols = 2
		var rows := int(ceil(tiles.size() / float(cols)))
		var tw := TW if s != "pile" else 640
		var th := TH if s != "pile" else 480
		var img := Image.create(cols * tw, rows * th, false, Image.FORMAT_RGB8)
		img.fill(Color(0.05, 0.05, 0.05))
		for i in tiles.size():
			var t: Dictionary = tiles[i]
			var shot := await _render(t, tw, th)
			img.blit_rect(shot, Rect2i(0, 0, tw, th), Vector2i((i % cols) * tw, (i / cols) * th))
			print("tile ", s, " ", t["label"])
		img.save_png(out + "/sheet_%s.png" % s)
		print("wrote ", out + "/sheet_%s.png" % s)
	quit()


func _parts(v: Variant) -> Array:
	if v is Array:
		return v
	if v is Dictionary and (v as Dictionary).has("parts"):
		var p: Array = (v["parts"] as Array).duplicate()
		if (v as Dictionary).has("bulb"):
			var b: Dictionary = (v["bulb"] as Dictionary).duplicate()
			var col := Color(1.0, 0.85, 0.6)
			b["mat"] = root.get_node("Art").mat("white", col * 0.5, 2, 1.0, col * 1.5)
			p.append(b)
		return p
	return [v]


func _tiles(s: String) -> Array:
	var t := []
	match s:
		"pigclose":
			for v in [1, 3]:
				t.append({"label": "v%d top" % v, "parts": SP.carcass(v, 0.3, 3 + v), "view": "top2"})
				t.append({"label": "v%d belly side" % v, "parts": SP.carcass(v, 0.3, 3 + v), "view": "q"})
		"carcass":
			for v in 5:
				for rot in [0.0, 0.5, 1.0]:
					t.append({"label": "v%d rot %.1f" % [v, rot], "parts": SP.carcass(v, rot, 3 + v), "view": "pig"})
		"hanging":
			for k in ["whole", "split", "gutted", "frozen"]:
				var d: Dictionary = SP.hanging_carcass(k, 7)
				var p: Array = []
				for q in SP.gambrel_hook(7):
					var qq: Dictionary = q.duplicate()
					qq["xf"] = Transform3D(Basis(), Vector3(0, 0.45, 0))
					p.append(qq)
				for q in d["parts"]:
					p.append(q)
				t.append({"label": k, "parts": p, "view": "front"})
			for k in ["whole", "frozen"]:
				var d: Dictionary = SP.hanging_carcass(k, 11)
				t.append({"label": k + " side", "parts": d["parts"], "view": "side"})
			for k in 3:
				t.append({"label": "low v%d" % k, "parts": SP.carcass_low(k, 4242 + k * 31)})
			var rail: Array = SP.meat_rail(6.0)
			for i in 3:
				for q in SP.gambrel_hook(i):
					var qq: Dictionary = q.duplicate()
					qq["xf"] = Transform3D(Basis(), Vector3(1.0 + i * 1.6, 0, 0))
					rail.append(qq)
				var hc: Dictionary = SP.hanging_carcass(["whole", "gutted", "split"][i], 20 + i)
				for q in hc["parts"]:
					var qq: Dictionary = q.duplicate()
					qq["xf"] = Transform3D(Basis(), Vector3(1.0 + i * 1.6, -0.45, 0))
					rail.append(qq)
			t.append({"label": "rail", "parts": rail})
		"limbs":
			for k in ["hind_leg", "fore_leg", "trotter", "head", "ribs"]:
				t.append({"label": k, "parts": SP.severed_limb(k, 2)})
			t.append({"label": "tub_of_limbs", "parts": _parts(SP.room_kit("tub_of_limbs", 1))})
			t.append({"label": "offal_heap", "parts": SP.offal_heap(1)})
			t.append({"label": "offal_tub", "parts": _parts(SP.offal_tub(1))})
			t.append({"label": "blood_pool", "parts": [SP.blood_pool(1.2, 3)]})
			t.append({"label": "blood_frozen", "parts": [SP.blood_frozen(1.0, 3)]})
		"bench":
			for k in ["butcher", "cutting", "block"]:
				t.append({"label": k, "parts": _parts(SP.workbench(k, 4))})
			t.append({"label": "pen gate", "parts": SP.pen_section(6.0, true, 2)})
			t.append({"label": "trough", "parts": SP.feed_trough(4.0, 2)})
			t.append({"label": "curtain", "parts": SP.strip_curtain(3.6, 3.0, 5)})
			for k in ["dish", "cage", "tube"]:
				t.append({"label": "lamp " + k, "parts": _parts(SP.hanging_lamp(k, 1)), "lit": true})
			t.append({"label": "hook_chain", "parts": SP.hook_chain(2.5)})
		"machines":
			for k in ["dehider", "hide_press", "split_platform", "wash_cabinet", "boiler", "compressor", "tallow_tank", "feed_hopper", "stun_box"]:
				t.append({"label": k, "parts": _parts(SP.machine(k, 1))})
			t.append({"label": "scald_tank", "parts": _parts(SP.scald_tank(1))})
			t.append({"label": "dehairer", "parts": _parts(SP.dehairer(1))})
			for k in ["meat", "hand_truck", "gurney"]:
				t.append({"label": k, "parts": _parts(SP.trolley(k, 1))})
			t.append({"label": "ladder", "parts": SP.ladder(3.0)})
		"kit":
			for k in ["locker_row", "bench_seat", "sink", "shower", "toilet", "desk", "chair", "cabinet", "corkboard", "calendar", "pallet", "crate_stack", "hose_reel"]:
				t.append({"label": k, "parts": _parts(SP.room_kit(k, 2))})
		"pile":
			t.append({"label": "pile top", "pile": true, "view": "top"})
			t.append({"label": "pile from walkway", "pile": true, "view": "walk"})
			t.append({"label": "mound only", "pile": true, "mound_only": true, "view": "top"})
	return t


func _render(t: Dictionary, tw: int, th: int) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(tw, th)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.4)
	env.ambient_light_energy = 0.6 if bright else 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.3
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var holder := Node3D.new()
	w.add_child(holder)
	var bb := AABB()
	if t.get("pile", false):
		var area := Rect2(0, 0, 16, 16)
		if not t.get("mound_only", false):
			SP.pile(holder, area, int(2600.0 * 256.0 / 1216.0), 4242, -10.0)     # the pit's density
		var mound: Dictionary = SP.pile_mound(area, 4242, -10.0)
		var mi := MeshInstance3D.new()
		mi.mesh = mound["mesh"]
		mi.material_override = mound["mat"]
		holder.add_child(mi)
		bb = AABB(Vector3(0, -10, 0), Vector3(16, 3, 16))
	else:
		var first := true
		for p in t["parts"]:
			var mi := MeshInstance3D.new()
			mi.mesh = p["mesh"]
			mi.material_override = p["mat"]
			mi.transform = p.get("xf", Transform3D())
			holder.add_child(mi)
			var b: AABB = mi.transform * (mi.mesh as Mesh).get_aabb()
			bb = b if first else bb.merge(b)
			first = false
	var c := bb.get_center()
	var rad := maxf(bb.size.length() * 0.5, 0.2)
	var cam := Camera3D.new()
	cam.fov = 40.0
	w.add_child(cam)
	var view: String = t.get("view", "q")
	var dirv := Vector3(0.75, 0.55, 0.9).normalized()
	match view:
		"front":
			dirv = Vector3(0.25, 0.1, 1.0).normalized()
		"side":
			dirv = Vector3(1.0, 0.1, 0.2).normalized()
		"top2":
			dirv = Vector3(0.05, 1.0, 0.1).normalized()
		"pig":
			dirv = Vector3(0.75, 0.75, -0.8).normalized()
		"top":
			dirv = Vector3(0.0, 1.0, 0.02).normalized()
		"walk":
			dirv = Vector3(0.0, 0.55, 1.0).normalized()
	var dist := rad / tan(deg_to_rad(cam.fov * 0.5)) * 0.78
	if view == "front" or view == "side":
		dist *= 1.25
	if view == "top":
		dist = 10.0 + 3.0           # 10 m above the pile's top, like the walkways
		c = Vector3(8, -7.5, 8)
	elif view == "walk":
		cam.position = Vector3(8, 0.0 + 1.6, 18)
		cam.look_at(Vector3(8, -8.0, 6))
	if view != "walk":
		cam.position = c + dirv * dist
		cam.look_at(c, Vector3.UP if absf(dirv.y) < 0.99 else Vector3.FORWARD)
	cam.far = 200.0
	cam.current = true
	# the lamp: dim and warm, up and to the front, plus a faint cool fill
	var key := OmniLight3D.new()
	key.light_color = Color(1.0, 0.85, 0.62)
	key.light_energy = 1.4 if not bright else 2.0
	key.omni_range = rad * 6.0 + 6.0
	key.omni_attenuation = 1.0
	key.position = c + Vector3(rad * 0.6 + 0.8, rad * 1.2 + 1.5, rad * 1.0 + 0.8)
	if t.get("pile", false):
		key.position = Vector3(8, 6.5 - 10.0 + 4.0, 10)
		key.omni_range = 20.0
		key.light_energy = 2.5
	w.add_child(key)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.65, 0.8)
	fill.light_energy = 0.25 if not bright else 0.8
	fill.omni_range = rad * 6.0 + 6.0
	fill.position = c + Vector3(-rad * 1.5 - 1.0, rad * 0.5, -rad * 0.5)
	w.add_child(fill)
	for k in 4:
		await process_frame
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	# the label
	vp.queue_free()
	return img
