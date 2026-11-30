extends SceneTree
## Contact sheets of the parametric pig carcasses (scripts/maps/pig_carcass.gd) in the
## game's look: a dim warm lamp, the 3D drawn at half resolution and put through
## shaders/post.gdshader (colour levels, dither, vignette), like the game's view.
##     OUT=/some/dir SHEETS="states,poses,wounds,runtime,pile" godot --path . --script tools/pigs/pig_sheet.gd
## (needs a display). Writes $OUT/sheet_pig<name>.png and prints PIGTEST lines
## (the runtime API test: a wound at a point, blood raised, 20 shots vs the hit cap,
## the beam, a pile shot; and the pit's rot check).

const PC := preload("res://scripts/maps/pig_carcass.gd")
const TW := 384
const TH := 288
var out := "/tmp"
var bright := false


func _init() -> void:
	await process_frame
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp"
	var holder_root := Node3D.new()
	root.add_child(holder_root)
	PC.begin(holder_root)
	var sheets := (OS.get_environment("SHEETS") if OS.get_environment("SHEETS") != "" else "states,poses,wounds,runtime,pile").split(",")
	for s in sheets:
		match s:
			"states":
				await _sheet("states", _states(), 6, false)
			"poses":
				bright = true
				await _sheet("poses", _poses(), 6, true)
				bright = false
			"wounds":
				await _sheet("wounds", _wounds(), 6, false)
			"runtime":
				await _runtime()
			"pile":
				await _pile()
	quit()


# ------------------------------------------------------------------ tiles

func _st(over: Dictionary) -> Dictionary:
	return PC.normalise(over)


## 30 states across poses, rot stages, gore levels and wounds (rolled from the room profiles
## plus a few written by hand), labelled.
func _states() -> Array:
	var t: Array = []
	var rolls := [["kill_floor", 11], ["kill_floor", 12], ["kill_floor", 15], ["kill_floor", 23], ["kill_floor", 31], ["kill_floor", 44],
		["pens", 101], ["pens", 102], ["pens", 107], ["pens", 113], ["pens", 120], ["pens", 131],
		["kill_rail", 201], ["kill_rail", 205], ["kill_rail", 209], ["scald_rail", 301], ["scald_float", 311], ["freezer_rail", 401],
		["freezer_rail", 404], ["freezer_floor", 411], ["freezer_floor", 415]]
	for pr in rolls:
		t.append({"state": PC.roll(pr[1], PC.profile(pr[0])), "label": pr[0]})
	# by hand: one pose through the six rot stages, gore 0..3
	var stages := [0.05, 0.25, 0.45, 0.65, 0.82, 0.96]
	for i in stages.size():
		t.append({"state": _st({"seed": 900 + i, "pose": "side_stiff", "rot": stages[i], "sow": true, "blood": [0.0, 0.2, 0.5, 0.8, 0.3, 0.1][i],
			"wounds": [{"kind": PC.STUCK, "at": "throat", "r": 0.035}] if i < 3 else []}), "label": "hand"})
	t.append({"state": _st({"seed": 950, "pose": "belly", "rot": 0.1, "gore": 3, "blood": 1.0, "blood_age": 0.0, "missing": PC.M_HEAD | PC.M_FR,
		"wounds": [{"kind": PC.FLAYED, "at": "ham_r", "r": 0.13}, {"kind": PC.STAB, "at": "shoulder_r", "r": 0.02}]}), "label": "butchered"})
	t.append({"state": _st({"seed": 951, "pose": "side_bent", "open": "belly", "entrails": 2, "rot": 0.2, "gore": 3, "blood": 0.9}), "label": "gutted"})
	t.append({"state": _st({"seed": 952, "pose": "curled", "rot": 0.6, "coat": 1, "wounds": [{"kind": PC.BITE, "at": "ham_r", "r": 0.05}, {"kind": PC.MAGGOTS, "at": "snout", "r": 0.08}]}), "label": "spotted, bitten"})
	for p in t:
		var s: Dictionary = p["state"]
		p["label"] = "%s %s%s rot%.2f %s g%d b%.1f %s" % [p["label"], s["pose"], ("/" + s["open"]) if s["open"] != "" else "", s["rot"], s["stage"], s["gore"], s["blood"], _wl(s)]
	return t


func _wl(s: Dictionary) -> String:
	var k := PackedStringArray()
	if int(s["missing"]) != 0:
		k.append("miss%d" % s["missing"])
	if float(s["frost"]) > 0.0:
		k.append("frost")
	for w in s["wounds"]:
		k.append(str(PC.KIND_NAMES.get(int(w["kind"]), "?")))
	return ",".join(k)


func _poses() -> Array:
	var t: Array = []
	for pose in ["side_stiff", "side_bent", "back", "belly", "curled"]:
		for op in ["", "belly", "flank"]:
			t.append({"state": _st({"seed": 5, "pose": pose, "open": op, "entrails": 2 if op == "belly" else 0, "rot": 0.08, "sow": true, "ears": 0 if op != "flank" else 1}), "label": "%s %s" % [pose, op]})
	t.append({"state": _st({"seed": 6, "pose": "hang", "rot": 0.05, "scald": 1.0, "sow": true}), "label": "hang"})
	t.append({"state": _st({"seed": 6, "pose": "hang", "open": "belly", "rot": 0.05, "scald": 1.0}), "label": "hang dressed"})
	t.append({"state": _st({"seed": 6, "pose": "hang_split", "rot": 0.05, "scald": 1.0}), "label": "hang_split (pair)"})
	t.append({"state": _st({"seed": 6, "pose": "half_floor", "rot": 0.05, "scald": 1.0}), "label": "half_floor"})
	t.append({"state": _st({"seed": 7, "pose": "pile_side", "rot": 0.45, "profile": "pit"}), "label": "pile_side"})
	t.append({"state": _st({"seed": 7, "pose": "pile_back", "rot": 0.6, "profile": "pit"}), "label": "pile_back"})
	t.append({"state": _st({"seed": 7, "pose": "pile_belly", "rot": 0.8, "profile": "pit"}), "label": "pile_belly"})
	t.append({"state": _st({"seed": 8, "pose": "side_stiff", "rot": 0.1, "ears": 1, "sow": false, "tail": 1, "missing": PC.M_FL | PC.M_HR}), "label": "prick ears, legs off"})
	return t


## Each wound kind on its own, close up (a clean fresh carcass, the spot on the upper flank or its anchor).
func _wounds() -> Array:
	var t: Array = []
	var kinds := [[PC.STUCK, "throat", 0.035, Vector3(0.5, 0.35, -1.0)], [PC.BOLT, "forehead", 0.012], [PC.STAB, "flank_r", 0.02], [PC.BULLET, "shoulder_r", 0.012],
		[PC.GASH, "flank_r", 0.045], [PC.FLAYED, "flank_r", 0.13], [PC.SCALD, "flank_r", 0.14], [PC.BRUISE, "ham_r", 0.09],
		[PC.BITE, "ham_r", 0.05], [PC.MAGGOTS, "flank_r", 0.1], [PC.BURN, "shoulder_r", 0.03]]
	for k in kinds:
		var rot := 0.62 if k[0] == PC.MAGGOTS else 0.06
		var s := _st({"seed": 40, "pose": "side_stiff", "rot": rot, "blood": 0.25, "blood_age": 0.0, "wounds": [{"kind": k[0], "at": k[1], "r": k[2]}]})
		var tile := {"state": s, "label": "%s (spot)" % PC.KIND_NAMES[k[0]], "focus": k[1], "zoom": 0.32 if k[2] < 0.1 else 0.5}
		if k.size() > 3:
			tile["dir"] = k[3]
		t.append(tile)
	t.append({"state": _st({"seed": 41, "pose": "side_stiff", "open": "belly", "entrails": 2, "rot": 0.1, "blood": 0.6, "blood_age": 0.0}), "label": "gutted (geometry)", "focus": "belly", "zoom": 0.8, "dir": Vector3(1.0, 0.8, 0.2)})
	t.append({"state": _st({"seed": 42, "pose": "side_stiff", "open": "flank", "rot": 0.82}), "label": "breach (geometry)", "focus": "flank_r", "zoom": 0.7})
	t.append({"state": _st({"seed": 43, "pose": "side_stiff", "rot": 0.08, "blood": 0.5, "blood_age": 0.0, "missing": PC.M_FR | PC.M_HL}), "label": "limb off (stumps)", "focus": "elbow_r", "zoom": 0.55, "dir": Vector3(1.0, 0.7, 0.35)})
	t.append({"state": _st({"seed": 44, "pose": "side_stiff", "rot": 0.08, "blood": 0.7, "blood_age": 0.0, "missing": PC.M_HEAD}), "label": "head off (neck stump)", "focus": "throat", "zoom": 0.55, "dir": Vector3(0.45, 0.6, -1.0)})
	t.append({"state": _st({"seed": 45, "pose": "half_floor", "rot": 0.05, "scald": 1.0}), "label": "split (sawn side)", "zoom": 0.75})
	t.append({"state": _st({"seed": 46, "pose": "side_stiff", "rot": 0.04, "scald": 1.0, "blood": 0.0}), "label": "clean scalded (head)", "focus": "snout", "zoom": 0.45})
	t.append({"state": _st({"seed": 47, "pose": "side_stiff", "rot": 0.04, "ears": 1, "coat": 1}), "label": "spotted coat, prick ears (head)", "focus": "forehead", "zoom": 0.5})
	return t


func _sheet(name: String, tiles: Array, cols: int, show_bright: bool) -> void:
	var rows := int(ceil(tiles.size() / float(cols)))
	var img := Image.create(cols * TW, rows * TH, false, Image.FORMAT_RGB8)
	img.fill(Color(0.03, 0.03, 0.03))
	for i in tiles.size():
		var shot := await _render(tiles[i])
		img.blit_rect(shot, Rect2i(0, 0, TW, TH), Vector2i((i % cols) * TW, (i / cols) * TH))
	img.save_png(out + "/sheet_pig%s.png" % name)
	print("PIGSHEET wrote ", out + "/sheet_pig%s.png" % name, " tiles=", tiles.size())


# ------------------------------------------------------------------ rendering

class Stage:
	var vp: SubViewport
	var post_vp: SubViewport
	var world: Node3D
	var cam: Camera3D
	var label: Label


func _stage(text: String, floor := true) -> Stage:
	var s := Stage.new()
	s.vp = SubViewport.new()
	s.vp.size = Vector2i(TW / 2, TH / 2)
	s.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	s.vp.own_world_3d = true
	s.vp.msaa_3d = Viewport.MSAA_DISABLED
	root.add_child(s.vp)
	s.world = Node3D.new()
	s.vp.add_child(s.world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.4)
	env.ambient_light_energy = 0.6 if bright else 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.3
	var we := WorldEnvironment.new()
	we.environment = env
	s.world.add_child(we)
	# a floor (dark tile) so lying carcasses sit on something
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.22, 0.2, 0.18)
	fm.roughness = 0.8
	fl.material_override = fm
	if floor:
		s.world.add_child(fl)
	else:
		fl.free()
	s.cam = Camera3D.new()
	s.cam.fov = 40.0
	s.cam.far = 200.0
	s.world.add_child(s.cam)
	# the post pass (the game's), then the label
	s.post_vp = SubViewport.new()
	s.post_vp.size = Vector2i(TW, TH)
	s.post_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	s.post_vp.transparent_bg = false
	root.add_child(s.post_vp)
	var tr := TextureRect.new()
	tr.texture = s.vp.get_texture()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.size = Vector2(TW, TH)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/post.gdshader")
	pmat.set_shader_parameter("levels", 15.0)
	tr.material = pmat
	s.post_vp.add_child(tr)
	s.label = Label.new()
	s.label.text = text
	s.label.position = Vector2(4, TH - 34)
	s.label.size = Vector2(TW - 8, 32)
	s.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.label.add_theme_font_size_override("font_size", 11)
	s.label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.6))
	s.label.add_theme_color_override("font_outline_color", Color.BLACK)
	s.label.add_theme_constant_override("outline_size", 3)
	s.post_vp.add_child(s.label)
	return s


func _lamp(s: Stage, c: Vector3, rad: float) -> void:
	var key := OmniLight3D.new()
	key.light_color = Color(1.0, 0.85, 0.62)
	key.light_energy = 2.0 if bright else 1.5
	key.omni_range = rad * 6.0 + 6.0
	key.position = c + Vector3(rad * 0.6 + 0.8, rad * 1.2 + 1.5, rad * 1.0 + 0.8)
	s.world.add_child(key)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.65, 0.8)
	fill.light_energy = 0.8 if bright else 0.3
	fill.omni_range = rad * 6.0 + 6.0
	fill.position = c + Vector3(-rad * 1.5 - 1.0, rad * 0.5 + 0.3, -rad * 0.5)
	s.world.add_child(fill)


func _grab(s: Stage) -> Image:
	for k in 5:
		await process_frame
	var img := s.post_vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	s.vp.queue_free()
	s.post_vp.queue_free()
	return img


func _place(s: Stage, st: Dictionary) -> Node3D:
	var hang := String(st["pose"]).begins_with("hang")
	var xf := Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 1.9 if hang else 0.0, 0))
	return PC.spawn(s.world, st, xf)


func _render(t: Dictionary) -> Image:
	var s := _stage(t["label"])
	var st: Dictionary = (t["state"] as Dictionary).duplicate(true)
	var node := _place(s, st)
	var m := PC.mesh(PC.mesh_base(st) + "_0")
	var bb: AABB = node.transform * m.get_aabb()
	var c := bb.get_center()
	var rad := maxf(bb.size.length() * 0.5, 0.3)
	var dirv := Vector3(0.75, 0.6, -0.55).normalized()
	if String(st["pose"]).begins_with("hang"):
		dirv = Vector3(0.6, 0.15, -0.8).normalized()
	var dist := rad / tan(deg_to_rad(s.cam.fov * 0.5)) * 0.85
	if t.has("focus") or t.has("zoom"):
		if t.has("focus"):
			var a: Array = PC.anchors(PC.mesh_base(st)).get(t["focus"], [])
			if not a.is_empty():
				c = node.transform * Vector3(a[0], a[1], a[2])
				var nrm: Vector3 = (node.transform.basis * Vector3(a[3], a[4], a[5])).normalized()
				dirv = (nrm + Vector3(0, 0.45, 0) + Vector3(0.2, 0, 0.1)).normalized()
		if t.has("dir"):
			dirv = (t["dir"] as Vector3).normalized()
		dist = float(t.get("zoom", 0.5)) / tan(deg_to_rad(s.cam.fov * 0.5))
	s.cam.position = c + dirv * dist
	s.cam.look_at(c, Vector3.UP)
	_lamp(s, c, rad)
	return await _grab(s)


# ------------------------------------------------------------------ the runtime API test

func _runtime() -> void:
	var tiles: Array = []
	var st := _st({"seed": 77, "pose": "side_stiff", "rot": 0.05, "blood": 0.15, "blood_age": 0.6, "sow": true})
	var imgs: Array = []
	for step in 4:
		var s := _stage(["before", "add_wound(bullet) at a point", "+ set_blood(0.8)", "20 shots (hit cap)"][step])
		var node := PC.spawn(s.world, st.duplicate(true), Transform3D())
		var a: Array = PC.anchors("side_stiff")["flank_r"]
		var p: Vector3 = node.global_transform * Vector3(a[0], a[1], a[2]) if node.is_inside_tree() else Vector3(a[0], a[1], a[2])
		await process_frame
		p = node.global_transform * Vector3(a[0], a[1], a[2])
		if step >= 1:
			var ok := PC.add_wound(node, p, PC.BULLET, 0.012)
			print("PIGTEST add_wound ok=", ok, " row=", node.get_meta("pig_row"))
		if step >= 2:
			var b0 := float(PC.get_state(node)["blood"])
			PC.set_blood(node, 0.8)
			print("PIGTEST blood %.2f -> %.2f" % [b0, float(PC.get_state(node)["blood"])])
		if step == 3:
			# shots through on_shot() with a collider carrying meta "pig", like weapon_rig's hitscan
			var sb := StaticBody3D.new()
			sb.set_meta("pig", node)
			s.world.add_child(sb)
			var reg: Dictionary = PC._R["props"]
			var row: int = node.get_meta("pig_row")
			var seeded: int = reg["seeded"][row]
			var hits := 0
			for i in 20:
				var tgt := p + Vector3(0.0, 0.03 * sin(i), 0.06 * (i % 7) - 0.18)
				var from := tgt + Vector3(1.2, 0.5, 0.2)
				var dir := (tgt - from).normalized()
				if PC.on_shot(sb, tgt, -dir, dir, 20.0 if i % 5 == 0 else 8.0):
					hits += 1
			var nsp := int(round((reg["img"] as Image).get_pixel(2, row).a))
			print("PIGTEST shots=20 handled=%d spots=%d seeded=%d cap=%d ok=%s" % [hits, nsp, seeded, PC.HIT_CAP["props"], str(nsp <= seeded + PC.HIT_CAP["props"] + 1 and hits > 0)])
			var miss := PC.on_shot(sb, p + Vector3(3, 3, 3), Vector3.UP, Vector3(0, -1, 0), 8.0)
			print("PIGTEST miss_far_handled=", miss)
			print("PIGTEST beam ok=", PC.on_beam(sb, p, Vector3.UP), " again(throttled)=", PC.on_beam(sb, p, Vector3.UP))
			print("PIGTEST not_a_pig=", PC.on_shot(StaticBody3D.new(), p, Vector3.UP, Vector3.DOWN, 8.0))
		PC.flush()
		var c := p
		s.cam.position = c + Vector3(0.55, 0.45, 0.15)
		s.cam.look_at(c, Vector3.UP)
		_lamp(s, c, 0.4)
		imgs.append(await _grab(s))
	var img := Image.create(4 * TW, TH, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		img.blit_rect(imgs[i], Rect2i(0, 0, TW, TH), Vector2i(i * TW, 0))
	img.save_png(out + "/sheet_pigruntime.png")
	print("PIGSHEET wrote ", out + "/sheet_pigruntime.png")


# ------------------------------------------------------------------ the pile

func _pile() -> void:
	var SP: GDScript = load("res://scripts/maps/slaughter_props.gd")
	var imgs: Array = []
	for view in ["top", "walk", "close"]:
		var s := _stage("pit pile: " + view, false)
		var area := Rect2(0, 0, 16, 16)
		SP.pile(s.world, area, int(2600.0 * 256.0 / 1216.0), 4242, -10.0)
		var mound: Dictionary = SP.pile_mound(area, 4242, -10.0)
		var mi := MeshInstance3D.new()
		mi.mesh = mound["mesh"]
		mi.material_override = mound["mat"]
		s.world.add_child(mi)
		if view == "top":
			s.cam.position = Vector3(8, 3.0, 8.3)
			s.cam.look_at(Vector3(8, -8, 8), Vector3.FORWARD)
		elif view == "walk":
			s.cam.position = Vector3(8, 1.6, 18)
			s.cam.look_at(Vector3(8, -8.0, 6))
		else:
			var y: float = SP.pile_surface_y(8.0, 9.0, area, 4242, -10.0)
			s.cam.position = Vector3(8, y + 1.3, 10.2)
			s.cam.look_at(Vector3(8, y - 0.2, 8.5))
		var key := OmniLight3D.new()
		key.light_color = Color(1.0, 0.85, 0.62)
		key.light_energy = 2.5
		key.omni_range = 20.0
		key.position = Vector3(8, 0.5, 10)
		s.world.add_child(key)
		imgs.append(await _grab(s))
	var img := Image.create(3 * TW, TH, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		img.blit_rect(imgs[i], Rect2i(0, 0, TW, TH), Vector2i(i * TW, 0))
	img.save_png(out + "/sheet_pigpile.png")
	# the pit rule, on the states
	var sts: Array = PC.pile_states()
	var minr := 1.0
	var stages := {}
	var bad := 0
	for st in sts:
		minr = minf(minr, float(st["rot"]))
		stages[st["stage"]] = int(stages.get(st["stage"], 0)) + 1
		if float(st["rot"]) < PC.ROT_ROTTING or float(st["frost"]) > 0.0 or float(st["scald"]) > 0.0 or st["stage"] in ["fresh", "early"]:
			bad += 1
	print("SLPIT n=%d min_rot=%.3f stages=%s bad=%d" % [sts.size(), minr, str(stages), bad])
	print("PIGSHEET wrote ", out + "/sheet_pigpile.png")
