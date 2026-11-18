extends SceneTree
## Every gun in $GUNS (space-separated model names), lit evenly, each fitted to its tile, into one
## sheet at $OUT, one row a gun. $VIEWS (comma-separated, default "side,q") picks the columns:
## side (from its right), q (three-quarter), top (from above: its thickness), front (down the muzzle).
## Prints each gun's size (length, height, width in mm).
##     GUNS="rifle ak" VIEWS="side,top,front" OUT=/tmp/sheet.png godot --path . --script tools/gunsheet.gd   (needs a display)
func _init() -> void:
	await process_frame
	var M = load("res://scripts/weapon_models.gd")
	var guns: PackedStringArray = OS.get_environment("GUNS").split(" ")
	var TW := 480
	var TH := 260
	var views: PackedStringArray = (OS.get_environment("VIEWS") if OS.get_environment("VIEWS") != "" else "side,q").split(",")
	var cols := views.size()
	var out := Image.create(cols * TW, guns.size() * TH, false, Image.FORMAT_RGB8)
	for gi in guns.size():
		for view in cols:
			var vp := SubViewport.new()
			vp.size = Vector2i(TW, TH)
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(vp)
			var w := Node3D.new()
			vp.add_child(w)
			var env := Environment.new()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.7, 0.72, 0.75)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.5, 0.5, 0.52)
			var we := WorldEnvironment.new()
			we.environment = env
			w.add_child(we)
			var sun := DirectionalLight3D.new()
			sun.rotation = Vector3(-0.7, 0.6, 0)
			sun.light_energy = 1.2
			w.add_child(sun)
			var h := Node3D.new()
			w.add_child(h)
			M.build(guns[gi], h, false, 1.0)
			await process_frame
			# fit: the gun's bounds
			var bb := AABB()
			var first := true
			for mi in h.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if not m.is_visible_in_tree() or m.mesh == null:
					continue
				var a: AABB = m.global_transform * m.get_aabb()
				if a.size.length() > 3.0:
					continue
				bb = a if first else bb.merge(a)
				first = false
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = maxf(bb.size.z * 0.6, bb.size.y * 1.15)
			w.add_child(cam)
			var c := bb.get_center()
			if view == 0:
				print("DIMS %s  length %.0f  height %.0f  width %.0f mm" % [guns[gi], bb.size.z * 1000.0, bb.size.y * 1000.0, bb.size.x * 1000.0])
			match views[view]:
				"side":
					cam.position = c + Vector3(1.5, 0, 0)
					cam.look_at(c, Vector3.UP)
				"top":
					cam.size = maxf(bb.size.z * 0.6, bb.size.x * 1.15)
					cam.position = c + Vector3(0, 1.5, 0)
					cam.look_at(c, Vector3(1, 0, 0))
				"front":
					cam.size = maxf(bb.size.x, bb.size.y) * 1.25
					cam.position = c + Vector3(0, 0, -1.5)
					cam.look_at(c, Vector3.UP)
				_:
					cam.position = c + Vector3(1.0, 0.55, -0.9)
					cam.look_at(c, Vector3.UP)
			for f in 3:
				await process_frame
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			out.blit_rect(im, Rect2i(0, 0, TW, TH), Vector2i(view * TW, gi * TH))
			vp.queue_free()
	out.save_png(OS.get_environment("OUT"))
	quit()
