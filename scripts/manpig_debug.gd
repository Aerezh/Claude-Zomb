extends RefCounted
## THE MAN PIG: debug flags (hooked from main.gd by two marked lines). Env GP_MANPIG=1 (or --manpiglog)
## prints the brain's lines (MANPIGSTATE, MANPIGDMG, MANPIGTHRESH, MANPIGGATE, RAGE, MANPIGRUN, MANPIGSNAP,
## MANPIGEV, MANPIGWAVEPLAN, MANPIGARRIVAL, MANPIGDEATH).
##
##   --manpig[=N]        N Man Pigs 2.5 s (--manpigt=<s>) after the start (host), 12 m in front of the player (--manpigat=x,z
##                       to place it; --manpigd=<m> for another distance), counted in the wave
##   --manpighp=N        its max health (tests)
##   --manpigstill       it never moves or attacks (it still screams its rages)
##   --manpigdrain=DPS   from --manpigdrainat=S (6) on, DPS of "debug" damage to it (through the rage gate)
##   --manpigwalker      a walker next to the player 3 s after the start (the 22 it hits for, in the same run)
##   --manpigheal        the local player's health is topped back up after every hit (MPDBG hurt lines)
##   --manpigkillat=S    kill it at S s
##   --manpigsum         MANPIGSUM (event counts) every 10 s
##   --manpigammo        the gun in hand never runs dry (long bot runs)
##   --manpigdodge       the player side-steps (9 m/s) out of a charge's way when it is 9 m off (skids);
##                       --manpigdodge=jump: the player is put 6 m behind it as its run starts (it runs on into the
##                       wall ahead: the stun)
##   --manpigfrac=F      start at F x max health, the 10 % and 25 % marks above it preset (none owed)
##   --manpigflee[=S]    a retreat owed at S s (6) after it arrives
##   --manpigstalk=S     a fixed stalk length (s); --manpigseed=N the stalk RNG's salt
##   --manpiglast=0|1    the last stand forced off / on (default: detected: the only enemy left in the round)
##   --manpigcircle      in the last stand, circle as soon as it can (no attacks first)
##   --manpigtrack       MANPIGPOS (where it is, state, seen, route distance, room, navmesh offset) every 0.5 s
##   --manpigvoice       MPVOICE: every vocal request (slot, mood, priority, skipped and why)
##   --manpigdrainengaged  the drain only while it fights (not in FLEE / STALK / RETURN: out of a parked
##                       player's reach)
##   --manpigdrainduty=ON,EVERY  the drain only for ON s of every EVERY s (bursts)
##   --manpigwalkerdie=S kill the --manpigwalker walker at S s (then the last stand comes on)

const ManPig = preload("res://scripts/manpig.gd")

static var t := 0.0
static var spawned := false
static var walker_done := false
static var killed := false
static var _drain_acc := 0.0
static var _hp_prev := -1.0
static var _sum_t := 0.0
static var _walker: Node = null
static var _walker_dead := false


static func pigs(tree: SceneTree) -> Array:
	var out: Array = []
	for e in tree.get_nodes_in_group("enemy"):
		if e.get("manpig") != null and not e.dead:
			out.append(e)
	return out


static func setup(_main: Node, dbg: Dictionary) -> void:
	t = 0.0
	if dbg.has("manpiglog"):
		ManPig.LOG = maxi(ManPig.LOG, int(dbg["manpiglog"]))
	if dbg.has("manpighp"):
		ManPig.dbg_hp = float(dbg["manpighp"])
	ManPig.dbg_still = dbg.has("manpigstill")
	if dbg.has("manpigfrac"):
		ManPig.dbg_frac = float(dbg["manpigfrac"])
	if dbg.has("manpigflee"):
		ManPig.dbg_flee_at = float(dbg["manpigflee"]) if str(dbg["manpigflee"]) != "1" else 6.0
	if dbg.has("manpigstalk"):
		ManPig.dbg_stalk = float(dbg["manpigstalk"])
	if dbg.has("manpigseed"):
		ManPig.dbg_seed = int(dbg["manpigseed"])
	if dbg.has("manpiglast"):
		ManPig.dbg_last = int(dbg["manpiglast"])
	ManPig.dbg_circle = dbg.has("manpigcircle")
	ManPig.dbg_track = dbg.has("manpigtrack")
	if dbg.has("manpigvoice"):
		load("res://scripts/manpig_model.gd").voice_log = true


static func tick(main: Node, dbg: Dictionary, delta: float) -> void:
	if not Game.started:
		return
	t += delta
	var tree := main.get_tree()
	if dbg.has("manpig") and not spawned and t > float(dbg.get("manpigt", "2.5")) and Net.is_host():
		spawned = true
		for i in maxi(int(dbg["manpig"]), 1):
			_spawn(main, dbg, i)
	if dbg.has("manpigwalker") and not walker_done and t > 3.0 and Net.is_host():
		walker_done = true
		var w = load("res://scripts/enemy.gd").new()
		w.setup("walker", 1)
		Game.world.add_child(w)
		var p: Node3D = main.player
		w.global_position = NavigationServer3D.map_get_closest_point(p.get_world_3d().navigation_map, p.global_position + p.global_basis.x * 2.5)
		w.rising = 0.0
		w.model.position.y = 0.0
		w.max_hp = 1e7
		w.hp = 1e7
		w.died.connect(Game.waves._on_died)
		Game.waves.alive += 1
		Net.register_enemy(w)
		_walker = w
		print("MPDBG walker spawned damage=%.1f" % w.damage)
	if dbg.has("manpigwalkerdie") and not _walker_dead and t >= float(dbg["manpigwalkerdie"]) and _walker != null and is_instance_valid(_walker):
		_walker_dead = true
		_walker.hp = 1.0
		_walker.max_hp = 1.0
		_walker.take_hit(1e6, _walker.global_position + Vector3.UP, Vector3.FORWARD, 1.0, "debug")
		print("MPDBG walker killed t=%.2f dead=%s" % [t, str(_walker.dead)])
	var ps := pigs(tree)
	if dbg.has("manpigdrain") and t >= float(dbg.get("manpigdrainat", "6")):
		_drain_acc += delta
		var duty_ok := true
		if dbg.has("manpigdrainduty"):
			var dv: PackedStringArray = str(dbg["manpigdrainduty"]).split(",")
			duty_ok = fmod(t, float(dv[1])) < float(dv[0])
		if _drain_acc >= 0.25:
			for e in ps:
				if dbg.has("manpigdrainengaged") and e.manpig.state in ["FLEE", "STALK", "RETURN"]:
					continue
				if not duty_ok:
					continue
				e.take_hit(float(dbg["manpigdrain"]) * _drain_acc, e.global_position + Vector3.UP * 0.9, Vector3.FORWARD, 0.5, "debug")
			_drain_acc = 0.0
	if dbg.has("manpigkillat") and not killed and t >= float(dbg["manpigkillat"]):
		killed = true
		for e in ps:
			e.hp = 0.0
			e._die(Vector3.FORWARD, 1.0, "chest", e.global_position, 0, 0, false)
	# the local player's hits: how much, and whether the Man Pig dealt it this frame
	var pl = Game.player
	if pl != null and (dbg.has("manpigheal") or dbg.has("manpig") or dbg.has("manpiglog")):
		var h: float = pl.health
		if _hp_prev >= 0.0 and h < _hp_prev - 0.5:
			var by := "manpig" if Engine.get_physics_frames() - ManPig.dbg_last_hit_frame <= 2 else "other"
			print("MPDBG hurt t=%.2f amount=%.1f by=%s health=%.1f" % [t, _hp_prev - h, by, h])
			if dbg.has("manpigheal"):
				pl.health = 100.0
				h = 100.0
		_hp_prev = h
	if dbg.has("manpigdodge") and pl != null:
		for e in ps:
			if e.manpig.state == "CHARGE_RUN" and str(dbg["manpigdodge"]) == "jump":
				if not e.has_meta("_mpjump"):
					e.set_meta("_mpjump", true)
					pl.global_position = e.global_position - (e.manpig.run_dir as Vector3) * 6.0 + Vector3.UP * 0.1
			elif e.has_meta("_mpjump"):
				e.remove_meta("_mpjump")
			elif e.manpig.state == "CHARGE_RUN":
				var rel: Vector3 = pl.global_position - e.global_position
				rel.y = 0.0
				if rel.length() < 9.0:
					var side: Vector3 = (e.manpig.run_dir as Vector3).cross(Vector3.UP)
					if side.dot(rel) < 0.0:
						side = -side
					pl.global_position += side * 9.0 * delta
	if dbg.has("manpigammo") and pl != null and pl.rig != null:
		pl.rig.reserves[pl.rig.cur] = maxi(int(pl.rig.reserves[pl.rig.cur]), 90)
	if dbg.has("manpigsum"):
		_sum_t += delta
		if _sum_t >= 10.0:
			_sum_t = 0.0
			print("MANPIGSUM t=%.1f %s" % [t, str(ManPig.dbg_counts)])


static func _spawn(main: Node, dbg: Dictionary, i: int) -> void:
	var p: Node3D = main.player
	var pos: Vector3
	if dbg.has("manpigat"):
		var v: PackedStringArray = str(dbg["manpigat"]).split(",")
		pos = Vector3(float(v[0]), 0.0, float(v[1]))
	else:
		var f := -p.global_basis.z
		f.y = 0.0
		pos = p.global_position + f.normalized() * float(dbg.get("manpigd", "12")) + p.global_basis.x * (i * 3.0)
	pos = NavigationServer3D.map_get_closest_point(p.get_world_3d().navigation_map, pos)
	var e = load("res://scripts/enemy.gd").new()
	e.setup("manpig", maxi(Game.waves.wave, int(dbg.get("manpigwave", "7"))))
	Game.world.add_child(e)
	e.global_position = pos
	var to := p.global_position - pos
	e.rotation.y = atan2(-to.x, -to.z)
	e.died.connect(Game.waves._on_died)
	Game.waves.alive += 1
	Net.register_enemy(e)
	print("MPDBG spawned at %s hp=%.0f damage=%.1f dist=%.1f" % [str(pos.snapped(Vector3.ONE * 0.1)), e.max_hp, e.damage, pos.distance_to(p.global_position)])
