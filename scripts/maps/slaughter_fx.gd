extends Node
## The Slaughterhouse's runtime helper (added by slaughterhouse.gd's populate()):
## the fall net over the corpse pit, and its debug prints.
##   - a local player who drops off the walkways (below y -3) is put back on the
##     nearest landing and takes 20 damage
##   - on the host, a zombie below y -3 is killed where it lies (source "world":
##     no points), so the waves never wait on a body in the pile
## Debug: GP_SLDUMP=1 prints the baked navmesh (vertex height range, polygons, connected
## regions) and an md5 of every static mesh's bounds (co-op: identical on host and guest).

var fall_points: Array[Vector3] = []
var map = null
var _t := 0.0
var _age := 0.0
var _dumped := false
var _perch_done := false
var _fell := false


## The pile (about 400k triangles) is drawn only when the camera is in or near the pit: from
## anywhere else the walls hide it, but without occlusion culling it would still be drawn
## through them (the kill floor, next door, paid for it every frame).
var _pile_t := 0.0
var _pile_on := true


func _pile_cull(delta: float) -> void:
	_pile_t -= delta
	if _pile_t > 0.0 or map == null or map.get("pit_nodes") == null:
		return
	_pile_t = 0.15
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	var on := c.x > 22.0 and c.z < -4.0 and c.z > -54.0 and c.x < 66.0
	if on == _pile_on:
		return
	_pile_on = on
	for n in map.pit_nodes:
		if is_instance_valid(n):
			(n as Node3D).visible = on


func _physics_process(delta: float) -> void:
	_age += delta
	_pile_cull(delta)
	if OS.has_environment("GP_SLEXP") and not _exp_done and _age > 1.0:
		_exp_done = true
		_experiment(OS.get_environment("GP_SLEXP"))
	var p = Game.player
	if p != null and is_instance_valid(p) and p.is_inside_tree() and not fall_points.is_empty():
		var pos: Vector3 = p.global_position
		if pos.y < -3.0:
			var best: Vector3 = fall_points[0]
			for f in fall_points:
				if Vector2(f.x - pos.x, f.z - pos.z).length() < Vector2(best.x - pos.x, best.z - pos.z).length():
					best = f
			p.global_position = best + Vector3(0, 0.1, 0)
			p.velocity = Vector3.ZERO
			if not bool(p.get("dead")) and p.has_method("take_damage"):
				p.take_damage(20.0, best + Vector3(0, 1, 0))
			if OS.has_environment("GP_SLDUMP"):
				print("SLFALL player back at %s" % str(best))
	_t -= delta
	if _t <= 0.0 and Net.is_host():
		_t = 0.5
		for e in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(e) or not (e is Node3D):
				continue
			var n: Node3D = e
			if n.global_position.y >= -3.0 or bool(e.get("dead")):
				continue
			if e.has_method("take_hit"):
				e.take_hit(1e6, n.global_position, Vector3.DOWN, 0.0, "world")
			if not bool(e.get("dead")) and not fall_points.is_empty():
				# something that can't be hurt just now (a Shade arriving): back up onto a landing
				n.global_position = fall_points[0]
			if OS.has_environment("GP_SLDUMP"):
				print("SLFALL enemy removed from the pit (dead=%s)" % str(e.get("dead")))
	if not _dumped and _age > 4.0 and OS.has_environment("GP_SLDUMP") and map != null:
		_dumped = true
		_dump()
	if OS.has_environment("GP_SLDUMP") and _age > 25.0 and not _perch_done:
		_perch_done = true
		var sh = load("res://scripts/shade.gd")
		var pp = sh.get("_perches") if sh != null else null
		print("SLPERCH %s" % str(pp))
	if OS.has_environment("GP_SLFALLTEST") and _age > 6.0 and not _fell:
		# debug: a zombie dropped in over the pile (the host should clear it)
		_fell = true
		var E = load("res://scripts/enemy.gd")
		var z = E.new()
		z.setup("walker", 1)
		Game.world.add_child(z)
		z.global_position = Vector3(40, 1.0, -40)
		if Game.waves:
			z.died.connect(Game.waves._on_died)
			Game.waves.alive += 1
		Net.register_enemy(z)
		print("SLFALL test zombie dropped at (40, 1, -40)")
	if OS.has_environment("GP_SLSHOTS") and _age > 4.0:
		_shots_step()
	if OS.has_environment("GP_SLTRIS") and _age > 6.0 and not _tris_done:
		_tris_done = true
		_tris()


## Debug (GP_SLTRIS=1, with --campos): triangles in the camera's frustum by node name
## (digits stripped), MultiMeshes counted per instance, the top 25 printed.
var _tris_done := false


func _tris() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var planes := cam.get_frustum()
	var acc := {}
	var total := 0
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var tri := 0
		var aabb := g.global_transform * g.get_aabb()
		var inside := true
		for pl in planes:
			var c := aabb.get_support(-pl.normal)
			if pl.distance_to(c) > 0.0:
				inside = false
				break
		if not inside:
			continue
		if g.visibility_range_end > 0.0 and cam.global_position.distance_to(aabb.get_center()) > g.visibility_range_end + aabb.size.length() * 0.5:
			continue
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var m: Mesh = (g as MeshInstance3D).mesh
			for si in m.get_surface_count():
				var a := m.surface_get_arrays(si)
				var idx = a[Mesh.ARRAY_INDEX]
				tri += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
			var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
			var t1 := 0
			for si in mm.mesh.get_surface_count():
				var a := mm.mesh.surface_get_arrays(si)
				var idx = a[Mesh.ARRAY_INDEX]
				t1 += (idx.size() if idx != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			tri = t1 * (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count)
		var key := String(g.name).rstrip("0123456789@_ ")
		if g.get_parent():
			key = String(g.get_parent().name).rstrip("0123456789@_ ") + "/" + key
		if OS.get_environment("GP_SLTRIS") == "mat":
			# by material (merged chunks keep one material each): its texture's file name
			var mt: Material = g.material_override
			if mt == null and g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).mesh.get_surface_count() > 0:
				mt = (g as MeshInstance3D).mesh.surface_get_material(0)
			var tx = (mt as ShaderMaterial).get_shader_parameter("albedo_tex") if mt is ShaderMaterial else null
			key += " " + (String(tx.resource_path.get_file()) if tx is Texture2D and tx.resource_path != "" else str(tx.get_instance_id() if tx else 0))
		acc[key] = int(acc.get(key, 0)) + tri
		total += tri
	var rows := []
	for k in acc:
		rows.append([acc[k], k])
	rows.sort()
	rows.reverse()
	print("SLTRIS total=%d top=%s" % [total, str(rows.slice(0, 25))])


## Debug: GP_SLSHOTS="name:x,y,z,yaw,pitch[:f];..." GP_SLSHOTDIR=dir renders each view in
## one run (":f" = flashlight on), then quits.
var _views: Array = []
var _vi := -1
var _vt := 0.0


func _shots_step() -> void:
	if _vi == -1:
		for v in OS.get_environment("GP_SLSHOTS").split(";", false):
			_views.append(v.split(":"))
		_vi = 0
		_vt = 0.0
	var p = Game.player
	if p == null or not is_instance_valid(p):
		return
	if _vi >= _views.size():
		get_tree().quit()
		return
	var v: PackedStringArray = _views[_vi]
	var c := v[1].split(",")
	p.global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	p.velocity = Vector3.ZERO
	p.yaw = float(c[3])
	p.pitch = float(c[4])
	if p.get("flashlight") != null:
		p.flashlight.visible = v.size() > 2 and v[2] == "f"
	_vt += get_physics_process_delta_time()
	if v[0].begins_with("shot") and _vt > 0.5 and not _shot_fired.has(_vi):
		_shot_fired[_vi] = true
		_pig_shoot(int(OS.get_environment("GP_PIGSHOOT")) if OS.has_environment("GP_PIGSHOOT") else 6)
	if _vt > 1.2:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [OS.get_environment("GP_SLSHOTDIR"), v[0]])
		print("SLSHOT ", v[0])
		_vi += 1
		_vt = 0.0


var _shot_fired := {}


## Debug: n rounds from the camera through the weapon rig's _hitscan (the game's own bullet
## path, so the carcass hook is what is tested), a little spread; prints what each did.
func _pig_shoot(n: int) -> void:
	var p = Game.player
	var cam := get_viewport().get_camera_3d()
	if p == null or cam == null or p.get("rig") == null:
		print("SLPIGSHOT no rig")
		return
	var rig = p.rig
	var PC = load("res://scripts/maps/pig_carcass.gd")
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var hits := 0
	var touched := {}
	for i in n:
		var b := cam.global_basis
		var dir := (b * Vector3(r.randf_range(-0.035, 0.035), r.randf_range(-0.03, 0.03), -1.0)).normalized()
		var from := cam.global_position
		var hit := Game.raycast(from, from + dir * 150.0, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD | Game.L_DEBRIS, [p.get_rid()])
		var nd = null
		if not hit.is_empty() and hit.collider.has_meta("pig"):
			nd = hit.collider.get_meta("pig")
		# (counted by PigCarcass itself, so hits into a heap ("pigs") or the pit ("pig_pile") count too)
		var landed0: int = PC.shots_landed
		rig._hitscan(from, dir, 30.0, 10.0 if i % 2 == 0 else 20.0, 0, rig.tier())
		var landed: bool = PC.shots_landed > landed0
		if landed:
			hits += 1
			if nd != null:
				touched[nd] = PC.get_state(nd)
		var kind := "-"
		if not hit.is_empty():
			kind = "pig" if hit.collider.has_meta("pig") else ("pigs" if hit.collider.has_meta("pigs") else ("pig_pile" if hit.collider.has_meta("pig_pile") else "other"))
		print("SLPIGSHOT %d collider=%s kind=%s landed=%s" % [i, str(hit.collider.name) if not hit.is_empty() else "-", kind, str(landed)])
	for nd in touched:
		var st: Dictionary = touched[nd]
		print("SLPIGSHOT carcass row=%d hits=%d blood=%.2f profile=%s pose=%s" % [int(st.get("row", -1)), int(st.get("runtime_hits", 0)), float(st["blood"]), st["profile"], st["pose"]])
	print("SLPIGSHOT rounds=%d wounded=%d carcasses=%d" % [n, hits, touched.size()])


func _dump() -> void:
	var nm: NavigationMesh = map.nav.navigation_mesh
	if nm == null:
		return
	_room_check()
	var verts: PackedVector3Array = nm.get_vertices()
	var ymin := INF
	var ymax := -INF
	for i in nm.get_polygon_count():
		for vi in nm.get_polygon(i):
			ymin = minf(ymin, verts[vi].y)
			ymax = maxf(ymax, verts[vi].y)
	# connected regions: polygons that share a vertex (or a vertex position) are joined
	var parent := {}
	var key_owner := {}
	var np := nm.get_polygon_count()
	for i in np:
		parent[i] = i
	var find := func(x: int) -> int:
		var r := x
		while parent[r] != r:
			r = parent[r]
		return r
	for i in np:
		for vi in nm.get_polygon(i):
			var k := str((verts[vi] * 4.0).round())
			if key_owner.has(k):
				var a: int = find.call(i)
				var b: int = find.call(key_owner[k])
				if a != b:
					parent[a] = b
			else:
				key_owner[k] = i
	var regions := {}
	for i in np:
		var r: int = find.call(i)
		if not regions.has(r):
			regions[r] = [0, AABB(verts[nm.get_polygon(i)[0]], Vector3.ZERO)]
		regions[r][0] += 1
		for vi in nm.get_polygon(i):
			regions[r][1] = (regions[r][1] as AABB).expand(verts[vi])
	print("SLNAV polygons=%d vertices=%d y=[%.2f, %.2f] regions=%d" % [np, verts.size(), ymin, ymax, regions.size()])
	for r in regions:
		print("SLNAV region polys=%d aabb=%s" % [regions[r][0], str(regions[r][1])])
	# co-op: every static mesh's bounds (after the merge), hashed
	var rows: Array = []
	for top in [map.nav, map.deco]:
		for mi in top.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = mi
			var bb: AABB = g.global_transform * g.get_aabb()
			rows.append("%s %.2f %.2f %.2f %.2f %.2f %.2f" % [g.get_class(), bb.position.x, bb.position.y, bb.position.z, bb.size.x, bb.size.y, bb.size.z])
	rows.sort()
	print("SLMD5 meshes=%d md5=%s" % [rows.size(), "\n".join(rows).md5_text()])
	_pig_dump()


## Debug (GP_SLDUMP): the pig carcasses. SLPIGS: counts and an md5 of every generated state
## (co-op: identical on host and guest); SLPIGROOM: per room profile, the stages, gore levels
## and poses, and how many neighbours within 3 m look alike; SLPIGPIT: the pit's rule
## (rotting only: rot >= 0.40, no frost, no scald); SLPIGFLY: fly spots not at a carcass.
func _pig_dump() -> void:
	var PC = load("res://scripts/maps/pig_carcass.gd")
	if PC == null or map.get("pig_nodes") == null:
		return
	var props: Array = PC.props_states()
	var pile: Array = PC.pile_states()
	print("SLPIGS props=%d pile=%d nodes=%d hash_props=%s hash_pile=%s hash=%s" % [props.size(), pile.size(), map.pig_nodes.size(),
		PC.state_hash(props), PC.state_hash(pile), PC.state_hash(props + pile)])
	var rooms := {}
	for n in map.pig_nodes:
		if not is_instance_valid(n):
			continue
		var st: Dictionary = n.get_meta("pig_state")
		var pr: String = st["profile"]
		if not rooms.has(pr):
			rooms[pr] = {"n": 0, "stage": {}, "gore": {}, "pose": {}, "open": {}, "missing": 0, "pairs": 0, "alike": 0, "pos": []}
		var r: Dictionary = rooms[pr]
		r["n"] += 1
		for k in ["stage", "gore", "pose", "open"]:
			var v := str(st[k]) if str(st[k]) != "" else "-"
			r[k][v] = int(r[k].get(v, 0)) + 1
		if int(st["missing"]) != 0:
			r["missing"] += 1
		r["pos"].append([n.get_meta("centre", (n as Node3D).global_position), PC.signature(st)])
	for pr in rooms:
		var r: Dictionary = rooms[pr]
		var ps: Array = r["pos"]
		for i in ps.size():
			for j in range(i + 1, ps.size()):
				if (ps[i][0] as Vector3).distance_to(ps[j][0]) < 3.0:
					r["pairs"] += 1
					if ps[i][1] == ps[j][1]:
						r["alike"] += 1
		r.erase("pos")
		print("SLPIGROOM %s %s" % [pr, str(r)])
	var bad := 0
	var minrot := 1.0
	var st_count := {}
	for st in pile:
		minrot = minf(minrot, float(st["rot"]))
		st_count[st["stage"]] = int(st_count.get(st["stage"], 0)) + 1
		if float(st["rot"]) < PC.ROT_ROTTING or float(st["frost"]) > 0.0 or float(st["scald"]) > 0.0 or st["profile"] != "pit" or not (st["stage"] in ["bloated", "discoloured", "decaying", "skeletal"]):
			bad += 1
	print("SLPIGPIT carcasses=%d not_rotting=%d min_rot=%.3f stages=%s" % [pile.size(), bad, minrot, str(st_count)])
	var lost := 0
	for s in map.fly_spots:
		if bool(s["big"]):
			continue
		var p: Vector3 = s["pos"]
		var near := false
		for c in map._carcass_spots:
			if Vector2(c.x - p.x, c.z - p.z).length() <= 2.5:
				near = true
				break
		if not near:
			lost += 1
			print("SLPIGFLY not at a carcass: %s keep=%s (the offal heaps' are meant)" % [str(p), str(s.get("keep", false))])
	print("SLPIGFLY spots=%d not_at_a_carcass=%d carcass_spots=%d" % [map.fly_spots.size(), lost, map._carcass_spots.size()])
	if OS.has_environment("GP_PIGLIST"):
		for n in map.pig_nodes:
			var st: Dictionary = n.get_meta("pig_state")
			print("SLPIGNODE row=%d %s %s %s gore=%d open=%s missing=%d blood=%.2f at=%s" % [int(st["row"]), st["profile"], st["pose"], st["stage"], int(st["gore"]), str(st["open"]), int(st["missing"]), float(st["blood"]), str((n.get_meta("centre") as Vector3).snapped(Vector3.ONE * 0.01))])


## Debug (GP_SLDUMP): every room on the walkable navmesh? For each room, the share of a 1.5 m
## grid of points within 1.2 m of the navmesh (holes are props), and a path from the start
## (0, 0, 4) to the nav point nearest its centre: its length and how far it ends from there.
func _room_check() -> void:
	var rid: RID = map.nav.get_navigation_map()
	for id in map.ROOMS:
		var r: Rect2 = map.ROOMS[id]["r"]
		var n := 0
		var on := 0
		var x := r.position.x + 0.75
		while x < r.end.x:
			var z := r.position.y + 0.75
			while z < r.end.y:
				var q := Vector3(x, 0.5, z)
				var c := NavigationServer3D.map_get_closest_point(rid, q)
				n += 1
				if Vector2(c.x - x, c.z - z).length() < 1.2 and absf(c.y - 0.5) < 1.0:
					on += 1
				z += 1.5
			x += 1.5
		var ctr := Vector3(r.get_center().x, 0.5, r.get_center().y)
		var cc := NavigationServer3D.map_get_closest_point(rid, ctr)
		var path := NavigationServer3D.map_get_path(rid, Vector3(0, 0.5, 4), cc, true)
		var plen := 0.0
		for k in range(1, path.size()):
			plen += path[k - 1].distance_to(path[k])
		var endd: float = path[path.size() - 1].distance_to(cc) if path.size() > 0 else 999.0
		print("SLROOM %-9s cover %3d%% (%d/%d) centre->nav %.1f m, path %.0f m ends %.2f m off" % [id, int(100.0 * on / maxf(n, 1)), on, n, Vector2(cc.x - ctr.x, cc.z - ctr.z).length(), plen, endd])


## Debug (GP_SLEXP="nodecals,nofog,nolights,nodeco"): switch a cost off to measure it with --perf.
var _exp_done := false


func _experiment(what: String) -> void:
	var w: Node = Game.world if Game.world else get_tree().root
	if "nodecals" in what:
		for d in w.find_children("*", "Decal", true, false):
			(d as Decal).visible = false
	if "nolights" in what:
		for l in w.find_children("*", "OmniLight3D", true, false):
			(l as Light3D).visible = false
	if "nofog" in what:
		var env := get_viewport().get_camera_3d().get_world_3d().environment
		if env == null:
			for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
				env = (we as WorldEnvironment).environment
		if env:
			env.volumetric_fog_enabled = false
	if "nodeco" in what and map != null:
		map.deco.visible = false
	print("SLEXP ", what)
