extends RefCounted
## THE LICH: debug flags (hooked from main.gd by two marked lines). Forwards
## both calls to scripts/lich_lesser_debug.gd (LESSER) when it exists.
##
##   --lich=N           N Liches 2.5 s after start, 20 m in front (--lichat=x,z), counted in the wave
##   --lichsummon=S     force a summon at S s (then the normal cadence)
##   --lichlaugh=S      force a laugh at S s
##   --lichstill        it never moves (hovers in place)
##   --lichpose=STATE   the model alone loops roam|summon|laugh|dodge|hurt|point|enter|death, 6 m in front, lit
##   --lichlineup       a walker, a lesser (same seed) and a Lich model side by side (LINEUPBOX lines)
##   --lichshooter      the player shoots the Lich (AK-12, infinite ammo, god), aiming where it was
##                      --lichlag=S ago (0.15); LICHSHOT per shot
##   --lichwalk         the player walks the map on its own at 4 m/s along navmesh routes (god)
##   --lichclip         LICHCLIP every 0.2 s
##   --lichstress       a Lich that summons every 2 s until its 30 are up (plus the normal wave)
##   --lichgod          god mode;  --lichkill1=S kills one of its lessers at S s
##   --lichhp=N         its max hp (tests)
##   --lichquit=S       quit after S s
##   --lichwatch[=D]    the player watches the Lich from D m (13), no firing (god)
##   --lichreloc=S      force a relocate at S s;  --lichvis  LICHVIS (model visible, layer) every 0.5 s
##   --lichfreetgt      (test) free the target of a summon's remaining rises; --lichcount LICHCOUNT every 1 s;
##                      --lichkillat=S kill the Lich at S s

const LC = preload("res://scripts/lich_const.gd")
const LESSER_DBG := "res://scripts/lich_lesser_debug.gd"

static var _lesser: Script = null
static var _lesser_checked := false
static var t := 0.0
static var spawned := false
static var _hist: Array = []       # [t, chest pos] for the shooter's lag
static var _shoot_t := 0.0
static var _clip_t := 0.0
static var _walk_path := PackedVector3Array()
static var _walk_i := 0
static var _walk_repath := 0.0
static var _walk_stuck := 0.0
static var _walk_ref := Vector3.ZERO
static var _pose: Node3D = null
static var _pose_t := 0.0
static var _summon_done := false
static var _laugh_done := false
static var _kill_done := false
static var _ak := -1
static var _lineup_done := false
static var _reloc_done := false   # --- lich (FIXER)
static var _vis_t := 0.0          # --- lich (FIXER)
static var _count_t := 0.0        # --- lich (FIXER)


static func _lesser_dbg() -> Script:
	if not _lesser_checked:
		_lesser_checked = true
		if ResourceLoader.exists(LESSER_DBG):
			var s = load(LESSER_DBG)
			if s != null and s.can_instantiate():
				_lesser = s
	return _lesser


static func liches(tree: SceneTree) -> Array:
	var out: Array = []
	for e in tree.get_nodes_in_group("enemy"):
		if e.lich != null and not e.dead:
			out.append(e)
	return out


static func setup(main: Node, dbg: Dictionary) -> void:
	t = 0.0
	var ls := _lesser_dbg()
	if ls != null:
		ls.setup(main, dbg)
	var B = load("res://scripts/lich.gd")
	B.dbg_still = dbg.has("lichstill")
	B.dbg_shooter_log = dbg.has("lichshooter")
	if dbg.has("lichstress"):
		B.dbg_period = 2.0
		if not dbg.has("lich"):
			dbg["lich"] = "1"
	if dbg.has("lichgod") or dbg.has("lichshooter") or dbg.has("lichwalk") or dbg.has("lichwatch"):
		main.player.god = true
	if dbg.has("lichwalk"):
		main.player.collision_mask &= ~Game.L_ENEMY     # (the walker walks through the crowd)
	if dbg.has("lichshooter"):
		var rig = main.player.rig
		for i in rig.DEFS.size():
			if rig.DEFS[i]["name"] == "AK-12":
				_ak = i
		if _ak >= 0:
			rig.call_deferred("give", _ak)
	if dbg.has("lichpose"):
		_make_pose(main, str(dbg["lichpose"]))
	if dbg.has("lichlineup"):
		_lineup(main, dbg)


static func tick(main: Node, dbg: Dictionary, delta: float) -> void:
	var ls := _lesser_dbg()
	if ls != null:
		ls.tick(main, dbg, delta)
	if not Game.started:
		return
	t += delta
	var tree := main.get_tree()
	if dbg.has("lich") and not spawned and t > 2.5:
		spawned = true
		for i in int(dbg["lich"]):
			_spawn(main, dbg, i)
	var ls_ := liches(tree)
	if dbg.has("lichsummon") and not _summon_done and t >= float(dbg["lichsummon"]):
		_summon_done = true
		for e in ls_:
			e.lich.force("summon")
	if dbg.has("lichlaugh") and not _laugh_done and t >= float(dbg["lichlaugh"]):
		_laugh_done = true
		for e in ls_:
			e.lich.force("laugh")
	if dbg.has("lichkill1") and not _kill_done and t >= float(dbg["lichkill1"]):
		for e in ls_:
			if not e.lich.lessers.is_empty():
				_kill_done = true
				var z = e.lich.lessers[0]
				if is_instance_valid(z) and not z.dead:
					print("LICHKILL1 t=%.2f id=%d" % [e.lich.now(), z.net_id])
					z.take_hit(1e7, z.global_position + Vector3.UP, Vector3.FORWARD, 1.0, "debug")
	# --- lich (FIXER): --lichreloc=S forces a relocate at S (as after 60 s unseen); --lichvis prints
	# the model's visibility and collision layer every 0.5 s (LICHVIS)
	if dbg.has("lichreloc") and not _reloc_done and t >= float(dbg["lichreloc"]):
		_reloc_done = true
		for e in ls_:
			e.lich.lost_t = 61.0
	# (tests) --lichfreetgt: mid-summon, the target of the rises still due is freed (a client leaving);
	# --lichcount: LICHCOUNT (lessers in the world / tracked / unsynced) every 1 s; --lichkillat=S kills it
	if dbg.has("lichfreetgt") and not dbg.has("_ft"):
		for e in ls_:
			var b = e.lich
			if b.state == "summon" and b.rise_done < b.spots.size() and b.spots.size() >= 3:
				dbg["_ft"] = 1
				var dummy := Node3D.new()
				for i in range(b.rise_done, b.spots.size()):
					b.spots[i]["target"] = dummy
				dummy.free()
				print("LICHFREETGT t=%.2f rises %d..%d" % [b.now(), b.rise_done, b.spots.size() - 1])
	if dbg.has("lichcount"):
		_count_t -= delta
		if _count_t <= 0.0:
			_count_t = 1.0
			var nl := 0
			var unreg := 0
			for z in tree.get_nodes_in_group("enemy"):
				if z.get("lesser") == true and not z.dead:
					nl += 1
					if z.net_id == 0:
						unreg += 1
			var tracked := 0
			for e in ls_:
				tracked += e.lich.lessers.size()
			var pl = main.player
			print("LICHCOUNT t=%.1f in_world=%d tracked=%d net_id0=%d liches=%d player_hp=%.0f dead=%s enemies=%d points=%d" % [t, nl, tracked, unreg, ls_.size(), pl.health if pl else -1.0, str(pl.dead) if pl else "?", tree.get_nodes_in_group("enemy").size(), Game.points])
	if dbg.has("lichkillat") and not dbg.has("_ka") and t >= float(dbg["lichkillat"]):
		dbg["_ka"] = 1
		for e in ls_:
			e.take_hit(1e7, e.global_position + Vector3.UP * 1.3, Vector3.FORWARD, 1.0, "debug")
	if dbg.has("lichvis"):
		_vis_t -= delta
		if _vis_t <= 0.0:
			_vis_t = 0.5
			for e in ls_:
				print("LICHVIS t=%.2f state=%s model_visible=%s layer=%d lessers=%d" % [e.lich.now(), e.lich.state, str(e.lich.model.visible), e.collision_layer, e.lich.lessers.size()])
	# --- /lich
	if dbg.has("lichclip"):
		_clip_t -= delta
		if _clip_t <= 0.0:
			_clip_t = 0.2
			for e in ls_:
				if e.lich.state != "enter":
					print(e.lich.clip_report())
	if dbg.has("lichshooter"):
		_shooter(main, dbg, delta, ls_)
	if dbg.has("lichwatch"):
		_watch(main, dbg, delta, ls_)      # --- lich (FIXER)
	if dbg.has("lichwalk"):
		_walk(main, delta)
	if dbg.has("lichpose") and _pose != null:
		_pose_tick(main, dbg, delta)
	if dbg.has("lichquit") and t >= float(dbg["lichquit"]):
		print("LICHQUIT t=%.1f kills=%d" % [t, Game.kills])
		tree.quit()


static func _spawn(main: Node, dbg: Dictionary, i: int) -> void:
	var p: Node3D = main.player
	var at: Vector3
	if dbg.has("lichat"):
		var v: PackedStringArray = str(dbg["lichat"]).split(",")
		at = Vector3(float(v[0]), 0.0, float(v[1])) + Vector3(i * 3.0, 0, 0)
	else:
		var fwd := -p.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		at = p.global_position + fwd * 20.0 + fwd.cross(Vector3.UP) * (i * 3.0)
	var nm: RID = p.get_world_3d().navigation_map
	at = NavigationServer3D.map_get_closest_point(nm, at)
	var hit := Game.raycast(at + Vector3.UP * 1.5, at + Vector3.DOWN * 3.0, Game.L_WORLD | Game.L_BUILD)
	if not hit.is_empty():
		at = hit.position
	var E = load("res://scripts/enemy.gd")
	var e = E.new()
	e.setup("lich", maxi(Game.waves.wave, 1))
	main.world.add_child(e)
	e.global_position = at
	e.rotation.y = randf() * TAU
	if dbg.has("lichhp"):
		e.max_hp = float(dbg["lichhp"])
		e.hp = e.max_hp
	e.died.connect(Game.waves._on_died)
	Game.waves.alive += 1
	Net.register_enemy(e)
	print("LICHSPAWN t=%.2f at=(%.1f,%.1f,%.1f) hp=%.0f" % [e.lich.now(), at.x, at.y, at.z, e.max_hp])


# ---------------------------------------------------------------- shooter

static func _shooter(main: Node, dbg: Dictionary, delta: float, ls_: Array) -> void:
	var p = main.player
	var rig = p.rig
	if _ak >= 0 and rig.mags.size() > _ak:
		rig.mags[_ak] = rig.DEFS[_ak]["mag"]
		rig.reserves[_ak] = rig.DEFS[_ak]["reserve_max"]
	if ls_.is_empty():
		Input.action_release("fire")
		return
	var e: Node3D = ls_[0]
	var ch: Vector3 = e.global_position + Vector3.UP * LC.CHEST_Y
	_hist.append([t, ch])
	var lag := float(dbg.get("lichlag", "0.15"))
	while _hist.size() > 2 and float(_hist[1][0]) <= t - lag:
		_hist.pop_front()
	var aim: Vector3 = _hist[0][1]
	var to: Vector3 = aim - p.camera.global_position
	p.yaw = atan2(-to.x, -to.z)
	p.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	_shoot_t += delta
	if e.lich.state == "enter" or fmod(_shoot_t, 0.6) >= 0.35:
		Input.action_release("fire")
	else:
		Input.action_press("fire")
	# keep 12-18 m away: back off or close in (the player moves itself)
	var d := Vector2(to.x, to.z).length()
	var dir := Vector3(to.x, 0, to.z).normalized()
	if d < 12.0:
		_try_move(p, -dir * 3.0 * delta)
	elif d > 18.0:
		_try_move(p, dir * 3.0 * delta)


## --- lich (FIXER): --lichwatch[=D]: the player looks at the Lich and keeps D m (13) from it, no
## firing (god): screenshots of it at its real hover distance in the map's own light
static func _watch(main: Node, dbg: Dictionary, delta: float, ls_: Array) -> void:
	if ls_.is_empty():
		return
	var p = main.player
	var e: Node3D = ls_[0]
	var ch: Vector3 = e.global_position + Vector3.UP * LC.CHEST_Y
	var to: Vector3 = ch - p.camera.global_position
	p.yaw = lerp_angle(p.yaw, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
	p.pitch = lerpf(p.pitch, atan2(to.y, Vector2(to.x, to.z).length()), minf(1.0, delta * 6.0))
	var want := float(dbg["lichwatch"]) if str(dbg["lichwatch"]).is_valid_float() else 13.0
	var d := Vector2(to.x, to.z).length()
	var dir := Vector3(to.x, 0, to.z).normalized()
	if d < want - 1.5:
		_try_move(p, -dir * 3.0 * delta)
	elif d > want + 1.5:
		_try_move(p, dir * 3.0 * delta)
	if int(t * 2.0) != int((t - delta) * 2.0):
		print("LICHWATCH t=%.1f dist=%.1f state=%s" % [t, Vector3(to.x, 0, to.z).length(), e.lich.state])


static func _try_move(p: Node3D, mv: Vector3) -> void:
	var nm: RID = p.get_world_3d().navigation_map
	var np := NavigationServer3D.map_get_closest_point(nm, p.global_position + mv)
	if Vector2(np.x - p.global_position.x - mv.x, np.z - p.global_position.z - mv.z).length() < 0.6:
		p.global_position += mv


# ---------------------------------------------------------------- walker

static func _walk(main: Node, delta: float) -> void:
	var p = main.player
	var nm: RID = p.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nm) == 0:      # --- lich (FIXER): not synced yet (an ERROR line)
		return
	_walk_repath -= delta
	if _walk_i >= _walk_path.size() or _walk_repath <= 0.0:
		var here: Vector3 = NavigationServer3D.map_get_closest_point(nm, p.global_position)
		for k in 40:
			var q := NavigationServer3D.map_get_random_point(nm, 1, false)
			var d := Vector2(q.x - here.x, q.z - here.z).length()
			if d >= 20.0 and d <= 40.0:
				var pth := NavigationServer3D.map_get_path(nm, here, q, true, 1)
				if pth.size() >= 2:
					_walk_path = pth
					_walk_i = 1
					_walk_repath = 40.0
					print("LICHWALK t=%.1f to=(%.1f,%.1f) corners=%d" % [t, q.x, q.z, pth.size()])
					break
		if _walk_i >= _walk_path.size():
			return
	_walk_stuck += delta
	if _walk_stuck > 3.0:
		_walk_stuck = 0.0
		if p.global_position.distance_to(_walk_ref) < 1.0:
			_walk_repath = 0.0          # stuck: somewhere else
		_walk_ref = p.global_position
	var tgt: Vector3 = _walk_path[_walk_i]
	var to := Vector3(tgt.x - p.global_position.x, 0, tgt.z - p.global_position.z)
	if to.length() < 0.3:
		_walk_i += 1
		return
	var step := minf(4.0 * delta, to.length())
	var np: Vector3 = p.global_position + to.normalized() * step
	var hit := Game.raycast(np + Vector3.UP * 1.2, np + Vector3.DOWN * 2.0, Game.L_WORLD | Game.L_BUILD)
	if not hit.is_empty():
		np.y = hit.position.y + 0.05
	p.global_position = np
	p.velocity = Vector3.ZERO
	p.yaw = atan2(-to.x, -to.z)
	p.pitch = -0.05


# ---------------------------------------------------------------- pose / lineup

static func _make_model(main: Node) -> Node3D:
	var B = load("res://scripts/lich.gd")
	var ms: Script = B.opt_script(B.MODEL_PATH)
	var m: Node3D = ms.new() if ms != null else B.Placeholder.new()
	main.world.add_child(m)
	if m.has_method("build"):
		m.build()
	return m


static func _make_pose(main: Node, st: String) -> void:
	var p: Node3D = main.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	_pose = _make_model(main)
	_pose.global_position = p.global_position + fwd * 6.0 + Vector3.UP * 0.6
	_pose.rotation.y = atan2(fwd.x, fwd.z)      # facing the camera
	var key := OmniLight3D.new()
	key.light_energy = 2.0
	key.omni_range = 10.0
	main.world.add_child(key)
	key.global_position = p.global_position + fwd * 3.5 + Vector3.UP * 2.6
	_pose.set_meta("pose", st)
	print("LICHPOSE %s at=%s" % [st, str(_pose.global_position)])


static func _pose_tick(main: Node, _dbg: Dictionary, delta: float) -> void:
	var st: String = _pose.get_meta("pose")
	if int(_pose_t + delta) != int(_pose_t):
		print("LICHPOSE t=%.1f fps=%.1f" % [_pose_t, Engine.get_frames_per_second()])
	_pose_t += delta
	var dur: float = {"summon": LC.SUMMON_LEN, "laugh": LC.LAUGH_LEN[3], "dodge": LC.DODGE_TIME + 0.65, "enter": LC.ENTER_LEN, "point": 1.5, "hurt": 1.0, "death": LC.DEATH_LEN + 1.0}.get(st, 4.0)
	var tt := fmod(_pose_t, dur)
	var state := st
	if st == "hurt" or st == "point":
		state = "roam"
	if st == "dodge" and tt > LC.DODGE_TIME:
		state = "roam"
	var cam: Camera3D = main.player.camera
	var s := {"state": state, "t": tt, "dur": dur, "vel": Vector3.ZERO, "acc": Vector3.ZERO, "look": cam.global_position,
		"point": Vector3.INF, "point_t": 0.0, "dodge_dir": _pose.global_basis.x, "laugh_var": 3, "stoop": 0.0,
		"aura": 0.4 if (state == "summon" or state == "laugh") else 1.0, "far": false}
	if st == "point" and tt < 0.5:
		s["point"] = _pose.global_position + _pose.global_basis.x * 6.0
		s["point_t"] = 0.5 - tt
	if st == "dodge" and tt < LC.DODGE_TIME:
		s["vel"] = _pose.global_basis.x * 9.0
	if st == "death":
		# 1 s of roam, then the death (3 s), then a fresh one
		if _pose.has_meta("wait"):
			if _pose_t >= float(_pose.get_meta("wait")):
				_pose.remove_meta("wait")
				_pose_t = 0.0
			return
		if _pose_t < 1.0:
			_pose.visible = true
			s["state"] = "roam"
			if _pose.has_method("animate"):
				_pose.animate(delta, s)
		else:
			var xf := _pose.global_transform
			if _pose.has_method("die"):
				_pose.die(-_pose.global_basis.z)
			else:
				_pose.queue_free()
			_pose = _make_model(main)
			_pose.global_transform = xf
			_pose.visible = false
			_pose.set_meta("pose", st)
			_pose.set_meta("wait", _pose_t + LC.DEATH_LEN + 1.0)
		return
	if not _pose.visible:
		_pose.visible = true
	if _pose.has_method("animate"):
		_pose.animate(delta, s)
	if st == "hurt" and fmod(_pose_t, 1.0) < delta * 1.5 and _pose.has_method("flinch"):
		_pose.flinch(_pose.global_basis.z, 0.8, ["skull", "chest", "arm_l", "robe"][int(_pose_t) % 4])
		if _pose.has_method("flash"):
			_pose.flash()
	if st == "dodge" and tt < delta * 1.5 and _pose.has_method("burst"):
		_pose.burst("dodge")
	if st == "enter" and tt < delta * 1.5 and _pose.has_method("burst"):
		_pose.burst("enter")


## A walker, a lesser (the same seed) and the Lich, side by side, lit the same.
static func _lineup(main: Node, dbg: Dictionary) -> void:
	var E = load("res://scripts/enemy.gd")
	var p: Node3D = main.player
	var base: Vector3 = p.global_position + Vector3(0, 0, -3.6)
	var seed_v := 1000 + int(dbg.get("lseed", "0"))
	var nodes: Array = []
	for i in 2:
		var z = E.new()
		var kind := "walker" if i == 0 or not ("lesser" in z) else "lesser"
		if i == 1 and kind == "walker":
			print("LICHLINEUP no lesser support in enemy.gd yet: showing a walker")
		z.setup_puppet(kind, 1.0, seed_v)
		main.world.add_child(z)
		z.global_position = base + Vector3(-1.3 + i * 1.1, 0, 0)
		z.net_pos = z.global_position
		z.rotation.y = PI          # (facing the camera)
		z.net_yaw = PI
		z.rising = 0.0
		z.model.position.y = 0.0
		z.groan_t = 999.0
		z.add_to_group("lineup")
		nodes.append(z)
	var m := _make_model(main)
	m.global_position = base + Vector3(1.3, 0.0, -0.4)
	m.rotation.y = PI
	nodes.append(m)
	var key := OmniLight3D.new()
	key.light_energy = 2.5
	key.omni_range = 9.0
	main.world.add_child(key)
	key.global_position = base + Vector3(0.3, 2.6, 2.2)
	p.yaw = 0.0
	p.pitch = -0.05
	main.get_tree().create_timer(1.5).timeout.connect(func() -> void: _lineup_boxes(main, nodes))


static func _lineup_boxes(main: Node, nodes: Array) -> void:
	var cam: Camera3D = main.player.camera
	# (the 3D view renders into a smaller viewport: boxes in screenshot pixels)
	var k: Vector2 = main.get_viewport().get_visible_rect().size / cam.get_viewport().get_visible_rect().size
	var names := ["walker", "lesser", "lich"]
	for i in nodes.size():
		var n: Node3D = nodes[i]
		if not is_instance_valid(n):
			continue
		var face: Vector3
		var chest: Vector3
		if i < 2:
			var hp: Node3D = n.pivots.get("head")
			var cp: Node3D = n.pivots.get("chest")
			face = hp.global_transform * Vector3(0, 0.02, -0.08) if hp else n.global_position + Vector3.UP * 1.65
			chest = cp.global_transform * Vector3(0, 0.1, -0.1) if cp else n.global_position + Vector3.UP * 1.3
		else:
			face = n.skull_world() if n.has_method("skull_world") else n.global_position + Vector3.UP * 1.72
			chest = n.global_position + Vector3.UP * 1.3
		for pr in [["face", face, 0.09], ["chest", chest, 0.14]]:
			var c: Vector3 = pr[1]
			var r: float = pr[2]
			var a := cam.unproject_position(c + Vector3(-r, r, 0)) * k
			var b := cam.unproject_position(c + Vector3(r, -r, 0)) * k
			print("LINEUPBOX %s_%s %d %d %d %d" % [names[i], pr[0], int(a.x), int(a.y), int(b.x), int(b.y)])
