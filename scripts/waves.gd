extends Node
## CoD-zombies style rounds: prep time, waves that grow, intermissions.
## In co-op the host runs this; clients mirror the state for their HUD.
## Waves scale with the number of players; the fallen get back up when a wave starts.

const Enemy = preload("res://scripts/enemy.gd")

var spawn_points: Array[Vector3] = []
var wave := 0
var state := "prep"
var timer := 40.0
var to_spawn := 0
var alive := 0
var spawn_cd := 0.0
var max_alive := 10
var remote_remaining := 0
var _sync_t := 0.0
var shade_quota := 0
# --- lich (BRAIN): one Lich on waves 7, 11, 15, ... (arrives when to_spawn falls to 75 %)
const LC = preload("res://scripts/lich_const.gd")
var lich_quota := 0
var _lich_start := 0
var _lich_warm := false   # --- lich (INTEGRATOR)
var _lwarm := 0           # --- lich (PERF): the staged prewarm's next stage (_lich_prewarm_step)
var _lwarm_res: Array = []      # (what it loaded on the thread, held until it's done)
var _lwarm_paths: Array = []
var _lwarm_model: Node3D = null # (the throwaway build, freed the next frame)
# --- /lich
# --- manpig: on the slaughterhouse only, one Man Pig on every wave from 7 (arrives when to_spawn falls to 85 %)
const MPC = preload("res://scripts/manpig_const.gd")
var manpig_quota := 0
var _manpig_start := 0
var _mp_warm := 0          # 0 not begun, 1 its files on the loader thread, 2 loaded
# --- /manpig


func _process(delta: float) -> void:
	if not Game.started or Game.over:
		return
	if state != "active":
		var tp := Time.get_ticks_usec()
		Enemy.prewarm_step()      # build the shared zombie meshes a little at a time between waves
		if Game.hitch_on:
			Game.pa("prewarm", Time.get_ticks_usec() - tp)
	# --- lich (INTEGRATOR): in the break before its first wave (PERF: a stage a frame, and once
	# begun it carries on into the wave: a client, or a break cut short)
	if not _lich_warm and (_lwarm > 0 or (state != "active" and wave + 1 >= LC.FIRST_WAVE)): _lich_prewarm_step()
	if _mp_warm < 2 and Game.map_id == MPC.MAP and (_mp_warm > 0 or wave + 1 >= MPC.FIRST_WAVE): _manpig_prewarm_step()   # --- manpig
	if Net.is_client():
		# mirror the host
		if state == "active":
			Game.hud.set_wave_status(wave, "", remote_remaining)
		else:
			timer = maxf(timer - delta, 0.0)
			Game.hud.set_wave_status(wave, "Next wave in %d   [G] ask to start now" % int(ceil(timer)), 0)
			if Input.is_action_just_pressed("start_wave") and not Game.player.in_menu:
				Net.request_start_wave()
		return
	match state:
		"prep", "intermission":
			timer -= delta
			Game.hud.set_wave_status(wave, "Next wave in %d   [G] start now" % int(ceil(timer)), 0)
			if timer <= 0.0 or (Input.is_action_just_pressed("start_wave") and not Game.player.in_menu):
				_start_wave()
		"active":
			spawn_cd -= delta
			if to_spawn > 0 and alive < max_alive and spawn_cd <= 0.0:
				spawn_cd = randf_range(0.6, 1.8) / (1.0 + wave * 0.08) / (1.0 + 0.3 * (Net.player_count() - 1))
				_spawn_one()
			Game.hud.set_wave_status(wave, "", to_spawn + alive)
			if to_spawn <= 0 and alive <= 0:
				_end_wave()
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = 0.5
		Net.wave_sync(wave, state, timer, to_spawn + alive)


func _start_wave() -> void:
	wave += 1
	state = "active"
	var n := Net.player_count()
	to_spawn = int((6 + wave * 4 + int(pow(wave, 1.3))) * (1.0 + 0.6 * (n - 1)))
	max_alive = mini(8 + wave * 2 + 5 * (n - 1), 36)
	spawn_cd = 1.5
	shade_quota = (2 if wave >= 10 else 1) if (wave >= 4 and wave % 2 == 0) else 0
	# --- lich (BRAIN)
	lich_quota = 1 if (wave >= LC.FIRST_WAVE and (wave - LC.FIRST_WAVE) % LC.EVERY == 0) else 0
	_lich_start = to_spawn
	if lich_quota > 0:
		max_alive = mini(max_alive, LC.MAX_ALIVE_LICH_WAVE)
		if not _lich_warm and _lwarm == 0: _lich_prewarm_step()   # --- lich (INTEGRATOR; PERF: begins the staged prewarm, done well before it arrives)
		if OS.has_environment("GP_LICH"):
			print("LICHWAVE wave=%d to_spawn=%d arrive_at=%d max_alive=%d" % [wave, to_spawn, int(ceil(to_spawn * LC.ARRIVE_AT)), max_alive])
	# --- /lich
	# --- manpig: the slaughterhouse only, every wave from 7
	manpig_quota = 1 if (Game.map_id == MPC.MAP and wave >= MPC.FIRST_WAVE) else 0
	_manpig_start = to_spawn
	if manpig_quota > 0:
		max_alive = mini(max_alive, MPC.MAX_ALIVE_WAVE)
	if OS.has_environment("GP_MANPIG") or "--manpiglog" in OS.get_cmdline_user_args():
		print("MANPIGWAVEPLAN wave=%d map=%s quota=%d to_spawn=%d arrive_at=%d max_alive=%d" % [wave, Game.map_id, manpig_quota, to_spawn, int(ceil(to_spawn * MPC.ARRIVE_AT)), max_alive])
	# --- /manpig
	Net.respawn_all()
	play_event("start", wave, 0)
	Net.wave_event("start", wave, 0)


func _end_wave() -> void:
	state = "intermission"
	timer = 30.0
	var bonus := 150 + wave * 75
	play_event("clear", wave, bonus)
	Net.wave_event("clear", wave, bonus)
	Net.wave_sync(wave, state, timer, 0)


## Wave start / clear presentation (runs on every peer).
func play_event(kind: String, w: int, bonus: int) -> void:
	wave = w
	if kind == "start":
		state = "active"
		Sfx.cut_clear()      # a wave started within 7.5 s of the last one's clear ([G]): the drone fades for the toll
		Sfx.play("wave", 2.0, 0.0)
		Game.hud.big_message("WAVE %d" % w, Color(0.8, 0.05, 0.03))
	else:
		state = "intermission"
		timer = 30.0
		Game.add_points(bonus)
		Sfx.play("clear", 0.0, 0.0)
		Game.hud.big_message("WAVE %d SURVIVED" % w, Color(0.75, 0.7, 0.55), "+%d  -  restock, repair, rebuild" % bonus)


func _pick_type() -> String:
	var r := randf()
	if wave >= 5 and r < minf(0.04 + (wave - 5) * 0.015, 0.15):
		return "brute"
	if wave >= 3 and r < minf(0.12 + (wave - 3) * 0.04, 0.4):
		return "runner"
	return "walker"


func _spawn_one() -> void:
	var t0 := Time.get_ticks_usec()
	_spawn_one_inner()
	if Game.hitch_on:
		Game.pa("spawn", Time.get_ticks_usec() - t0)


func _spawn_one_inner() -> void:
	if lich_quota > 0 and to_spawn <= int(ceil(_lich_start * LC.ARRIVE_AT)): _spawn_lich(); return   # --- lich
	if manpig_quota > 0 and to_spawn <= int(ceil(_manpig_start * MPC.ARRIVE_AT)): _spawn_manpig(); return   # --- manpig
	var players := Net.alive_players()
	# spawn points not right on top of anyone, but near enough to arrive (the
	# Compound is 240 m across: use the ones within 55 m of a player, or
	# failing that the closest few beyond 16 m)
	var candidates: Array[Vector3] = []
	var far_ok: Array = []
	for sp in spawn_points:
		var nearest := 1e9
		for pl in players:
			nearest = minf(nearest, sp.distance_to((pl as Node3D).global_position))
		if nearest >= 16.0:
			far_ok.append([nearest, sp])
			if nearest <= 55.0:
				candidates.append(sp)
	if candidates.is_empty() and not far_ok.is_empty():
		far_ok.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(3, far_ok.size()):
			candidates.append(far_ok[k][1])
	if candidates.is_empty():
		candidates = spawn_points
	var pos: Vector3 = candidates.pick_random() + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
	var e := Enemy.new()
	var kind := _pick_type()
	if shade_quota > 0 and (randf() < 0.12 or to_spawn <= shade_quota * 4):
		kind = "shade"
		shade_quota -= 1
	e.setup(kind, wave)
	Game.world.add_child(e)
	e.global_position = pos
	e.rotation.y = randf() * TAU
	e.died.connect(_on_died)
	Net.register_enemy(e)
	alive += 1
	to_spawn -= 1


func _on_died(_e: Node) -> void:
	alive -= 1


# --- lich (BRAIN): the Lich comes in at a spawn point 25-55 m from the nearest player
func _spawn_lich() -> void:
	lich_quota = 0
	var players := Net.alive_players()
	var cands: Array = []
	var far := Vector3.INF
	var far_d := -1.0
	for sp in spawn_points:
		var nearest := 1e9
		for pl in players:
			nearest = minf(nearest, sp.distance_to((pl as Node3D).global_position))
		if nearest >= 25.0 and nearest <= 55.0:
			cands.append(sp)
		# --- lich (INTEGRATOR): no point 25-55 m away (the foundry: all its points are 60-90 m out):
		# the nearest one past 25 m, not the farthest of all
		if nearest >= 25.0 and nearest < 1e8 and (far_d < 25.0 or nearest < far_d):
			far_d = nearest
			far = sp
		elif far_d < 25.0 and nearest > far_d and nearest < 1e8:
			far_d = nearest
			far = sp
		# --- /lich
	var pos: Vector3 = cands.pick_random() if not cands.is_empty() else (far if far != Vector3.INF else spawn_points.pick_random())
	# --- lich (FIXER): it needs no zombie spawn point: with none 25-55 m out (the foundry's are all
	# 60-90 m away, and its first summon came ~40 s after it arrived) a navmesh point 25-55 m from
	# the players, with room overhead and a route to them
	if cands.is_empty():
		var np := _lich_nav_point(players)
		if np != Vector3.INF:
			pos = np
	# --- /lich
	var e := Enemy.new()
	e.setup("lich", wave)
	Game.world.add_child(e)
	e.global_position = pos
	e.rotation.y = randf() * TAU
	e.died.connect(_on_died)
	Net.register_enemy(e)
	alive += 1
	to_spawn -= 1
	if OS.has_environment("GP_LICH"):
		var nd := 1e9
		for pl in players:
			nd = minf(nd, pos.distance_to((pl as Node3D).global_position))
		print("LICHARRIVAL wave=%d to_spawn=%d start=%d dist=%.1f hp=%.0f max_alive=%d" % [wave, to_spawn + 1, _lich_start, nd, e.max_hp, max_alive])
# --- /lich


# --- manpig: it comes up in the pens, at the pen spawn point (out of every player's sight, 18 m+ away, the
# nearest such), else any spawn point that far
func _spawn_manpig() -> void:
	manpig_quota = 0
	var players := Net.alive_players()
	var pos := _manpig_spot(players)
	var e := Enemy.new()
	e.setup("manpig", wave)
	Game.world.add_child(e)
	e.global_position = pos
	var nd := 1e9
	var near: Node3D = null
	for pl in players:
		var d := pos.distance_to((pl as Node3D).global_position)
		if d < nd:
			nd = d
			near = pl
	if near != null:
		var to := near.global_position - pos
		e.rotation.y = atan2(-to.x, -to.z)
	e.died.connect(_on_died)
	Net.register_enemy(e)
	alive += 1
	to_spawn -= 1
	if OS.has_environment("GP_MANPIG") or "--manpiglog" in OS.get_cmdline_user_args():
		print("MANPIGARRIVAL wave=%d to_spawn=%d start=%d at=%s dist=%.1f hp=%.0f damage=%.0f max_alive=%d" % [wave, to_spawn + 1, _manpig_start, str(pos), nd, e.max_hp, e.damage, max_alive])


## Where the Man Pig comes in (and goes back to, when stuck): the spawn points inside the pens first.
func manpig_points() -> Array:
	var out: Array = []
	var m = Game.main.map if Game.main != null and "map" in Game.main else null
	for sp in spawn_points:
		if m != null and m.has_method("room_at"):
			if str(m.room_at(sp)) == MPC.ARRIVE_ROOM:
				out.append(sp)
		elif sp.x >= -58.0 and sp.x <= -16.0 and sp.z >= -50.0 and sp.z <= -8.4:   # (the pens' rectangle)
			out.append(sp)
	if out.is_empty():
		out = spawn_points.duplicate()
	return out


func _manpig_spot(players: Array) -> Vector3:
	var best := Vector3.INF
	var bd := 1e9
	for pass_i in 2:
		var pts: Array = manpig_points() if pass_i == 0 else spawn_points
		for sp in pts:
			var nearest := 1e9
			var seen := false
			for pl in players:
				var pp := (pl as Node3D).global_position
				nearest = minf(nearest, sp.distance_to(pp))
				if Game.raycast(pp + Vector3.UP * 1.6, (sp as Vector3) + Vector3.UP * 1.0, Game.L_WORLD).is_empty():
					seen = true
			if nearest >= 18.0 and not seen and nearest < bd:
				bd = nearest
				best = sp
		if best != Vector3.INF:
			return best
	return manpig_points().pick_random() if not spawn_points.is_empty() else Vector3.ZERO


## Its model's files (the mesh, the clip library, the texture, the shader) on the loader thread in the
## break before its first wave, so its arrival doesn't hitch; the build itself is ~10 ms.
func _manpig_prewarm_step() -> void:
	var paths := ["res://assets/enemies/manpig/manpig.glb", "res://assets/enemies/manpig/manpig_anims.res",
		"res://assets/enemies/manpig/manpig_albedo.png", "res://shaders/manpig.gdshader", "res://scripts/manpig_model.gd"]
	if _mp_warm == 0:
		for p in paths:
			if ResourceLoader.exists(p):
				ResourceLoader.load_threaded_request(p)
		_mp_warm = 1
		return
	for p in paths:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	for p in paths:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(p)
	var ms = load("res://scripts/manpig_model.gd")
	if ms != null:
		ms.prewarm()
	_mp_warm = 2
# --- /manpig


# --- lich (FIXER): a navmesh point 25-55 m from the nearest player, open 3 m overhead, reachable
func _lich_nav_point(players: Array) -> Vector3:
	if players.is_empty() or Game.world == null:
		return Vector3.INF
	var nm: RID = (Game.world as Node3D).get_world_3d().navigation_map
	var paths := 0
	for k in 40:
		if paths >= 8:
			break
		var q := NavigationServer3D.map_get_random_point(nm, 1, false)
		var nearest := 1e9
		var who: Node3D = null
		for pl in players:
			var d := q.distance_to((pl as Node3D).global_position)
			if d < nearest:
				nearest = d
				who = pl
		if nearest < 25.0 or nearest > 55.0:
			continue
		if not Game.raycast(q + Vector3.UP * 0.3, q + Vector3.UP * 3.0, Game.L_WORLD | Game.L_BUILD).is_empty():
			continue
		var fl := Game.raycast(q + Vector3.UP * 1.0, q + Vector3.DOWN * 2.0, Game.L_WORLD | Game.L_BUILD)
		if fl.is_empty():
			continue
		paths += 1
		var pth := NavigationServer3D.map_get_path(nm, q, NavigationServer3D.map_get_closest_point(nm, who.global_position), true, 1)
		if pth.size() < 2 or pth[pth.size() - 1].distance_to(who.global_position) > 3.0:
			continue
		var l := 0.0
		for i in range(1, pth.size()):
			l += pth[i].distance_to(pth[i - 1])
		if l > 70.0:
			continue
		return fl.position
	return Vector3.INF
# --- /lich


# --- lich (INTEGRATOR): load the Lich's model (~130 ms the first time) and the lessers' rise
# effects (~10 ms) ahead, so the Lich's arrival and first summon don't hitch (every peer)
# --- lich (PERF): that was 0.6-1.7 s in one frame of the break (and the first build() 18-26 ms
# more on its arrival): now a stage a frame: the two scripts, then their files, on a loader
# thread; the model a few parts a frame; the rise effects; a throwaway build (hidden, freed the
# next frame). _lich_prewarm() (net.gd, a late joiner) still does all of it at once.
const _LWARM_SCRIPTS := ["res://scripts/lich_model.gd", "res://scripts/lich_rise_fx.gd"]


func _lich_prewarm() -> void:
	while not _lich_warm:
		_lich_prewarm_step(true)


func _lich_prewarm_step(now := false) -> void:
	var tp := Time.get_ticks_usec()
	match _lwarm:
		0:
			_lwarm_paths = _lwarm_request(_LWARM_SCRIPTS)
			_lwarm = 1
		1, 2:
			# (the loader thread: wait for it, unless `now`: then take it, blocking on what's left)
			if not now:
				for p in _lwarm_paths:
					if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
						return
			for p in _lwarm_paths:
				var r = ResourceLoader.load_threaded_get(p)
				if r != null:
					_lwarm_res.append(r)
			_lwarm_paths = []
			if _lwarm == 1:
				var more: Array = []
				for p in _LWARM_SCRIPTS:
					var sc = _lwarm_script(p)
					if sc != null and _lwarm_has(sc, "prewarm_paths"):
						more.append_array(sc.prewarm_paths())
				_lwarm_paths = _lwarm_request(more)
			_lwarm += 1
		3:
			var ms = _lwarm_script(_LWARM_SCRIPTS[0])
			if ms != null:
				if now or not _lwarm_has(ms, "prewarm_step"):
					ms.prewarm()
				elif not ms.prewarm_step():
					return
			_lwarm = 4
		4:
			var fx = _lwarm_script(_LWARM_SCRIPTS[1])
			if fx != null:
				fx.prewarm()
			_lwarm = 5
		5:
			# the first build() pays for first-time setup (~20 ms): a hidden one here, freed next frame
			var ms = _lwarm_script(_LWARM_SCRIPTS[0])
			if ms != null and not now:
				var m = ms.new()
				if m is Node3D:
					_lwarm_model = m
					m.visible = false
					add_child(m)
					if m.has_method("build"):
						m.build()
				elif m is Node:
					m.free()
			_lwarm = 6
		_:
			if is_instance_valid(_lwarm_model):
				_lwarm_model.queue_free()
			_lwarm_model = null
			_lwarm_res = []
			_lwarm = 7
			_lich_warm = true
	if Game.hitch_on:
		Game.pa("lichwarm", Time.get_ticks_usec() - tp)


## Requests each path (that exists) on the loader thread; returns those requested.
func _lwarm_request(paths: Array) -> Array:
	var out: Array = []
	for p in paths:
		if not out.has(p) and ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			out.append(p)
	return out


func _lwarm_script(p: String) -> Script:
	if not ResourceLoader.exists(p):
		return null
	var sc = load(p)
	return sc if sc is Script and (sc as Script).can_instantiate() else null


func _lwarm_has(sc: Script, fn: String) -> bool:
	for m in sc.get_script_method_list():
		if m["name"] == fn:
			return true
	return false
# --- /lich
