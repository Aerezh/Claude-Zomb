extends RefCounted
## LESSER's debug flags (forwarded by lich_debug.gd's setup / tick):
##   --lesser=N          N lesser zombies 8-12 m in front of the player (ownerless: plain pale
##                       walkers), one every 0.25 s; their spawn cost is printed (LESSERSPAWN)
##   --lesserwalker=N    as many walkers spawned the same way (for comparing costs)
##   --lesserkeep        keep N alive (a dead one is replaced) - for the 30-alive cost test
##   --lessertanky       they don't die (hp 1e7)
##   --lesserstill       they stand where they rose (speed 0)
##   --lesserdist=M      spawn them M m ahead (default 8) instead
##   --lesserhold        they get a cutoff's orders by hand (hold 3 m toward the player)
##   --lesserpre         each rises out of a glowing pre-crack 1.0 s after it opens (as summoned)
##   --lesserkill=S      at S s every lesser is shot dead (a normal death: pale ragdoll and pieces)
##   --lessercollapse=S  at S s every lesser collapses (its Lich died): the green puff, no points
##   --lesserrow         walkers and lessers of the same seeds alternating in a row, still,
##                       facing the player (screenshots under the map's own light)
##   --lesserperf        every 3 s: LESSERPERF frame / physics / process ms, lessers, enemies
##   --lessertest        LESSERHP wave=<w> hp=<h> walker=<x> ratio=<r> for waves 1 5 7 11 15 20
##                       (and the other stats), then quits

const LC = preload("res://scripts/lich_const.gd")

static var t := 0.0
static var _spawned := 0
static var _walkers := 0
static var _next := 0.0
static var _killed := false
static var _collapsed := false
static var _row_done := false
static var _perf_t := 0.0
static var _pf := [0.0, 0.0, 0.0, 0.0, 0]    # frame, physics, process, worst frame, n
static var _mats0 := -1


static func setup(main: Node, dbg: Dictionary) -> void:
	t = 0.0
	if dbg.has("lessertest"):
		_hp_test(main)


static func tick(main: Node, dbg: Dictionary, delta: float) -> void:
	if not Game.started:
		return
	t += delta
	var want := int(dbg.get("lesser", "0"))
	var wantw := int(dbg.get("lesserwalker", "0"))
	if (want > 0 or wantw > 0) and t > 1.0 and t >= _next:
		var alive := _count(main, true)
		var alivew := _count(main, false)
		if _mats0 < 0:
			_mats0 = _cloth_mats()
		if want > 0 and (_spawned < want or (dbg.has("lesserkeep") and alive < want)):
			_spawn(main, dbg, true)
			_spawned += 1
			_next = t + 0.25
		elif wantw > 0 and (_walkers < wantw or (dbg.has("lesserkeep") and alivew < wantw)):
			_spawn(main, dbg, false)
			_walkers += 1
			_next = t + 0.25
	if dbg.has("lesserkill") and not _killed and t >= float(dbg["lesserkill"]):
		_killed = true
		for e in main.get_tree().get_nodes_in_group("enemy"):
			if e.get("lesser") and not e.dead:
				var head: Node3D = e.pivots.get("head")
				var at: Vector3 = head.global_position if head else e.global_position + Vector3.UP * 1.6
				var dir: Vector3 = (e.global_position - main.player.global_position).normalized()
				e.take_hit(1e5, at, dir, 3.0, "player")
		print("LESSERKILL t=%.2f points=%d" % [t, Game.points if "points" in Game else -1])
	if dbg.has("lessercollapse") and not _collapsed and t >= float(dbg["lessercollapse"]):
		_collapsed = true
		var n := 0
		for e in main.get_tree().get_nodes_in_group("enemy"):
			if e.get("lesser") and not e.dead:
				e.collapse(randf_range(LC.COLLAPSE_DELAY.x, LC.COLLAPSE_DELAY.y))
				n += 1
		print("LESSERCOLLAPSE t=%.2f n=%d kills_before=%d" % [t, n, Game.kills])
	if dbg.has("lesserrow") and not _row_done and t > 0.5:
		_row_done = true
		_row(main)
	if dbg.has("lesserperf"):
		var ms := delta * 1000.0
		_pf[0] += ms
		_pf[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_pf[2] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_pf[3] = maxf(_pf[3], ms)
		_pf[4] += 1
		_perf_t += delta
		if _perf_t >= 3.0:
			var n: float = maxf(_pf[4], 1)
			print("LESSERPERF t=%.1f frame=%.2fms physics=%.2fms process=%.2fms worst=%.1fms lessers=%d enemies=%d clothmats+%d" % [t, _pf[0] / n, _pf[1] / n, _pf[2] / n, _pf[3],
				_count(main, true), main.get_tree().get_nodes_in_group("enemy").size(), _cloth_mats() - maxi(_mats0, 0)])
			_perf_t = 0.0
			_pf = [0.0, 0.0, 0.0, 0.0, 0]


static func _count(main: Node, lesser: bool) -> int:
	var n := 0
	for e in main.get_tree().get_nodes_in_group("enemy"):
		if e.get("lich") == null and bool(e.get("lesser")) == lesser and not e.dead and e.has_meta("_lesser_dbg"):
			n += 1
	return n


static func _cloth_mats() -> int:
	var ZM = load("res://scripts/zmesh.gd")
	var n := 0
	for k in ZM._mats.keys():
		if String(k).begins_with("cloth"):
			n += 1
	return n


static func _spawn(main: Node, dbg: Dictionary, lesser: bool) -> void:
	var E = load("res://scripts/enemy.gd")
	var p: Node3D = main.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var nm: RID = p.get_world_3d().navigation_map
	var i := _spawned if lesser else _walkers
	var side := fwd.cross(Vector3.UP) * (float(i % 7) - 3.0) * 1.2
	var d0 := float(dbg.get("lesserdist", "8"))
	if dbg.has("lesserdist"):
		side *= 0.6
	var at := NavigationServer3D.map_get_closest_point(nm, p.global_position + fwd * (d0 + (i % 3) * 2.0 * d0 / 8.0) + side)
	if lesser and dbg.has("lesserpre") and not dbg.has("_pre_now"):
		# the summon's glowing crack first, the lesser 1.0 s later (as under the Lich's hands)
		load("res://scripts/lich_rise_fx.gd").precrack(at, 1.0)
		main.get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
			dbg["_pre_now"] = "1"
			_spawn_at(main, dbg, lesser, at, fwd)
			dbg.erase("_pre_now"))
		return
	_spawn_at(main, dbg, lesser, at, fwd)


static func _spawn_at(main: Node, dbg: Dictionary, lesser: bool, at: Vector3, fwd: Vector3) -> void:
	var E = load("res://scripts/enemy.gd")
	var t0 := Time.get_ticks_usec()
	var z = E.new()
	z.setup("lesser" if lesser else "walker", maxi(Game.waves.wave if Game.waves else 1, 1))
	z.set_meta("_lesser_dbg", true)
	if dbg.has("lessertanky"):
		z.max_hp = 1e7
		z.hp = 1e7
	if dbg.has("lesserstill"):
		z.speed = 0.0
	if lesser and dbg.has("lesserhold"):
		# a cutoff's orders by hand: wait 3 m toward the player until it comes or 10 s pass
		var nm: RID = main.player.get_world_3d().navigation_map
		z.lich_goal = NavigationServer3D.map_get_closest_point(nm, at + (main.player.global_position - at).normalized() * 3.0)
		z.lich_hold = true
		z.lich_role = "cutoff"
	main.world.add_child(z)
	z.global_position = at
	z.rotation.y = atan2(fwd.x, fwd.z)        # (facing back at the player)
	Net.register_enemy(z)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var nm_vis := 0
	var surf := 0
	for mi in z.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).visible and (mi as MeshInstance3D).mesh != null:
			nm_vis += 1
			surf += (mi as MeshInstance3D).mesh.get_surface_count()
	print("LESSERSPAWN t=%.2f kind=%s id=%d hp=%.1f speed=%.2f dmg=%.0f s=%.3f ms=%.2f meshes=%d surfaces=%d" % [t, "lesser" if lesser else "walker", z.net_id, z.max_hp, z.speed, z.damage, z.s, ms, nm_vis, surf])


## Walkers and lessers of the same seeds side by side, still, facing the player.
static func _row(main: Node) -> void:
	var E = load("res://scripts/enemy.gd")
	var p: Node3D = main.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	for i in 4:
		var z = E.new()
		z.setup_puppet("lesser" if i % 2 == 1 else "walker", 1.0, 2000 + (i / 2) * 31)
		main.world.add_child(z)
		var at: Vector3 = p.global_position + fwd * 4.2 + right * (-1.65 + i * 1.1)
		z.global_position = at
		z.net_pos = at
		z.rotation.y = atan2(fwd.x, fwd.z)
		z.net_yaw = z.rotation.y
		z.rising = 0.0
		z.model.position.y = 0.0
		z.groan_t = 999.0


static func _hp_test(main: Node) -> void:
	var E = load("res://scripts/enemy.gd")
	var ok := true
	for w in [1, 5, 7, 11, 15, 20]:
		var a = E.new()
		a.setup("walker", w)
		var b = E.new()
		if not ("lesser" in b):
			print("LESSERHP no lesser support in enemy.gd")
			b.free()
			a.free()
			main.get_tree().quit()
			return
		b.setup("lesser", w)
		var r: float = b.max_hp / a.max_hp
		ok = ok and absf(r - LC.LESSER_HP) <= 0.005 and b.lesser and b.etype == "walker" and b.net_type() == "lesser"
		print("LESSERHP wave=%d hp=%.1f walker=%.1f ratio=%.3f  dmg=%.0f/%.0f struct=%.0f/%.0f s=%.3f speed=%.2f (walker draws its own speed at random)" % [w, b.max_hp, a.max_hp, r,
			b.damage, a.damage, b.struct_damage, a.struct_damage, b.s, b.speed])
		a.free()
		b.free()
	# the speed factor, with the same random draw
	var sp := []
	for k in 2:
		seed(77)
		var z = E.new()
		z.setup("lesser" if k == 1 else "walker", 7)
		sp.append(z.speed)
		z.free()
	print("LESSERSPEED wave=7 walker=%.3f lesser=%.3f ratio=%.3f" % [sp[0], sp[1], sp[1] / sp[0]])
	print("LESSERHP %s" % ("PASS" if ok else "FAIL"))
	main.get_tree().quit()
