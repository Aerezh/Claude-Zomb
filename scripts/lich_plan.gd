extends RefCounted
## THE LICH's coordination (host only): it watches every player, works out where
## each is heading through the map (the shop, an ammo crate, a door, or just
## following the corridor or tunnel they're in), predicts where they will be
## 1-6 s ahead, finds the chokepoints on that route, places its summons there
## and steers its raised dead: intercept (where you'll be when they get there),
## cutoff (wait at the choke ahead), flank (from the side), behind.
##
## Budget: the brain hands out at most 12 rays and 1 path query a physics
## frame (brain + planner); the planner's work is split into jobs that take a
## few rays a frame and finish over several frames. (PERF: and LC.SNAP_BUDGET
## navmesh snaps: the re-plan waits for the next frame; the route steps, capped
## by their rays, and the summon spots, due, only count against it.)

const LC = preload("res://scripts/lich_const.gd")
const MASK := 1 | 8
const STEP := 2.0

var brain: Node3D
var tracks := {}                 # pid -> track dict
var _pred_i := 0
var _pred_cd := 0.0
var _job: Dictionary = {}        # the prediction being worked out
var _spot_job: Dictionary = {}   # the summon spots being worked out
var _spots_ready: Array = []
var _replan_t := 0.0
var _arrive_t := 0.0
var _arrived := {}               # zombie instance id -> true
var _checks: Array = []          # [due, pid, h, pred, base]
var _poi_t := 0.0
var _pois: Array = []            # [pos, kind]
var _assigned := {}              # lesser instance id -> {role, pid, goal}
var _replan_q: Array = []        # --- lich (PERF): lessers still to re-plan this round (a few a frame)
var _replan_min := 1             # --- lich (PERF): at least this many a frame (the round ends within 6 frames)


func _init(b: Node3D) -> void:
	brain = b


func _log() -> bool:
	return brain.LOG >= 1


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return Game.raycast(from, to, MASK)


# ================================================================ per frame

func tick(delta: float, c: float) -> void:
	_track_all(delta, c)
	_check_preds(c)
	# summon spots first (they are due), then predictions
	if not _spot_job.is_empty():
		_spot_step(c)
	_pred_cd -= delta
	if _job.is_empty() and _pred_cd <= 0.0:
		_pred_cd = 0.25
		_start_prediction(c)
	if not _job.is_empty():
		_pred_step(c)
	_replan_t -= delta
	if _replan_t <= 0.0:
		_replan_t = LC.REPLAN
		replan(c)
	elif not _replan_q.is_empty():
		_replan_step()      # --- lich (PERF)
	_arrive_t -= delta
	if _arrive_t <= 0.0:
		_arrive_t = 0.1
		_arrivals(c)


# ================================================================ tracking

func _track_all(delta: float, c: float) -> void:
	var seen := {}
	for p in Net.alive_players():
		var pid: int = brain.pid_of(p)
		seen[pid] = true
		var tr: Dictionary = tracks.get(pid, {})
		if tr.is_empty():
			tr = {"node": p, "hp": PackedVector3Array(), "ht": PackedFloat32Array(), "vel": Vector3.ZERO, "speed": 0.0,
				"heading": Vector3.FORWARD, "still_t": 0.0, "pred": [], "intent": "still", "route": PackedVector3Array(),
				"choke": Vector3.INF, "sample": 0.0, "pred_t": -99.0, "pos": p.global_position}
			tracks[pid] = tr
		tr["node"] = p
		var pos: Vector3 = p.global_position
		tr["pos"] = pos
		tr["sample"] = float(tr["sample"]) - delta
		if float(tr["sample"]) <= 0.0:
			tr["sample"] = 0.1
			var hp: PackedVector3Array = tr["hp"]
			var ht: PackedFloat32Array = tr["ht"]
			hp.append(pos)
			ht.append(c)
			while ht.size() > 0 and c - ht[0] > 3.0:
				hp.remove_at(0)
				ht.remove_at(0)
			tr["hp"] = hp
			tr["ht"] = ht
			_velocity(tr, c)
			if brain.LOG >= 2:
				print("LICHPLAYER t=%.2f pid=%d x=%.2f z=%.2f" % [c, pid, pos.x, pos.z])
		if float(tr["speed"]) < 0.8:
			tr["still_t"] = float(tr["still_t"]) + delta
		else:
			tr["still_t"] = 0.0
	for pid in tracks.keys():
		if not seen.has(pid):
			tracks.erase(pid)


## Least-squares slope of the last 0.6 s of positions (horizontal).
func _velocity(tr: Dictionary, c: float) -> void:
	var hp: PackedVector3Array = tr["hp"]
	var ht: PackedFloat32Array = tr["ht"]
	var n := 0
	var st := 0.0
	var sx := 0.0
	var sz := 0.0
	var stt := 0.0
	var stx := 0.0
	var stz := 0.0
	for i in hp.size():
		var dt := ht[i] - c
		if dt < -0.65:
			continue
		n += 1
		st += dt
		sx += hp[i].x
		sz += hp[i].z
		stt += dt * dt
		stx += dt * hp[i].x
		stz += dt * hp[i].z
	if n < 3:
		return
	var den := n * stt - st * st
	if absf(den) < 1e-6:
		return
	var v := Vector3((n * stx - st * sx) / den, 0.0, (n * stz - st * sz) / den)
	tr["vel"] = v
	tr["speed"] = v.length()
	if v.length() > 0.5:
		tr["heading"] = v.normalized()


func is_still(tr: Dictionary) -> bool:
	return float(tr["still_t"]) >= 2.0


# ================================================================ prediction

func _start_prediction(c: float) -> void:
	if tracks.is_empty():
		return
	var keys := tracks.keys()
	_pred_i = (_pred_i + 1) % keys.size()
	var pid: int = keys[_pred_i]
	var tr: Dictionary = tracks[pid]
	var pos: Vector3 = tr["pos"]
	if is_still(tr) or float(tr["speed"]) < 0.8:
		var pr: Array = []
		for k in 6:
			pr.append(pos)
		tr["pred"] = pr
		tr["intent"] = "still"
		tr["route"] = PackedVector3Array([pos])
		tr["pred_t"] = c
		tr["pred_base"] = pos
		tr["choke"] = Vector3.INF
		if c - float(tr.get("still_log", -99.0)) >= 2.0:
			tr["still_log"] = c
			_log_plan(pid, tr, c)
		return
	var intent := _intent(tr)
	_job = {"pid": pid, "phase": "intent" if not intent.is_empty() else "extrap", "poi": intent, "c": c,
		"route": PackedVector3Array([nav_snap(pos)]), "dir": tr["heading"], "left": float(tr["speed"]) * 6.0 + 2.0,
		"base": pos, "speed": float(tr["speed"]), "kind": "extrap" if intent.is_empty() else intent[1],
		"ci": 0, "choke": Vector3.INF}


func nav_snap(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(brain.nav_map(), p)


## Points of interest (cached for 2 s): the shop, ammo crates, doors.
func _poi_list() -> Array:
	var c: float = brain.now()
	if c - _poi_t < 2.0:
		return _pois
	_poi_t = c
	_pois = []
	var tree := brain.get_tree()
	var shop := Vector3.ZERO
	var ns := 0
	for n in tree.get_nodes_in_group("weapon_crate"):
		shop += (n as Node3D).global_position
		ns += 1
	if ns > 0:
		_pois.append([shop / float(ns), "shop"])
	for b in tree.get_nodes_in_group("buildable"):
		if b.get("kind") == "ammo_crate" and not b.get("ghost"):
			_pois.append([(b as Node3D).global_position, "ammo"])
	for d in tree.get_nodes_in_group("door"):
		if is_instance_valid(d):
			_pois.append([(d as Node3D).global_position, "door"])
	return _pois


## The player's intent: the nearest point of interest within +-35 degrees of where they're heading.
func _intent(tr: Dictionary) -> Array:
	var pos: Vector3 = tr["pos"]
	var hd: Vector3 = tr["heading"]
	var best: Array = []
	var bd := 35.0
	var list := _poi_list().duplicate()
	var ch: Vector3 = tr.get("choke", Vector3.INF)
	if ch != Vector3.INF:
		list.append([ch, "exit"])
	for poi in list:
		var d := flat((poi[0] as Vector3) - pos)
		var l := d.length()
		if l < 3.0 or l > bd:
			continue
		if hd.dot(d / l) < cos(deg_to_rad(35.0)):
			continue
		bd = l
		best = poi
	# --- lich (FIXER): hysteresis: the intent it had stays while it still lies ahead (+-50 deg, 3-40 m)
	# unless another wins two predictions in a row (it flickered door / extrap every 0.26 s, and a
	# summon took its spots from whichever came last)
	var prev: Array = tr.get("intent_poi", [])
	if not prev.is_empty() and not (not best.is_empty() and flat((best[0] as Vector3) - (prev[0] as Vector3)).length() < 3.0):
		var dp := flat((prev[0] as Vector3) - pos)
		var lp := dp.length()
		var still_ahead := lp >= 3.0 and lp <= 40.0 and hd.dot(dp / maxf(lp, 0.001)) >= cos(deg_to_rad(50.0))
		if still_ahead:
			tr["intent_wins"] = int(tr.get("intent_wins", 0)) + 1
			if int(tr["intent_wins"]) < 2:
				return prev
	tr["intent_wins"] = 0
	tr["intent_poi"] = best
	# --- /lich
	return best


func _pred_step(c: float) -> void:
	var tr: Dictionary = tracks.get(_job["pid"], {})
	if tr.is_empty():
		_job = {}
		return
	match _job["phase"]:
		"intent":
			if not brain.take_path():
				return
			var from: Vector3 = _job["route"][0]
			var pth: PackedVector3Array = brain.nav_query(from, nav_snap(_job["poi"][0]), 1, 50.0)
			if pth.size() >= 2:
				_job["route"] = pth
				_job["phase"] = "extend"
			else:
				_job["phase"] = "extrap"
				_job["kind"] = "extrap"
		"extend":
			# past the point of interest the route goes on the way it was heading
			var r: PackedVector3Array = _job["route"]
			var length := _route_len(r)
			var need: float = float(_job["speed"]) * 6.0 + 2.0
			if length >= need or r.size() < 2:
				_job["phase"] = "chokes"
			else:
				_job["left"] = need - length
				_job["dir"] = flat(r[r.size() - 1] - r[r.size() - 2]).normalized()
				_job["phase"] = "extrap"
		"extrap":
			_extrap_steps()
		"chokes":
			_choke_steps()
		"done":
			_finish_prediction(tr, c)
			_job = {}


static func _route_len_s(r: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, r.size()):
		l += flat(r[i] - r[i - 1]).length()
	return l


func _route_len(r: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, r.size()):
		l += flat(r[i] - r[i - 1]).length()
	return l


## Follow the corridor it's in: 2 m steps along the heading, turning +-45 or
## +-90 degrees toward the open side when a wall is 2.5 m ahead (never back).
func _extrap_steps() -> void:
	var r: PackedVector3Array = _job["route"]
	while float(_job["left"]) > 0.0:
		# --- lich (PERF): not held back by the snap budget (that delayed the predictions): the rays
		# already cap it at 3 steps a frame; its snaps still count, so the re-plan later waits
		if not brain.take_ray(3):
			return
		var cur: Vector3 = r[r.size() - 1]
		var dir: Vector3 = _job["dir"]
		var eye := cur + Vector3.UP * 0.5      # (the navmesh lies ~0.5 m above the floor)
		var chosen := Vector3.ZERO
		if _ray(eye, eye + dir * 2.5).is_empty():
			chosen = dir
		else:
			var best := -1.0
			for ang in [45.0, -45.0, 90.0, -90.0]:
				if absf(ang) == 90.0 and best >= 0.0:
					break
				var d2 := dir.rotated(Vector3.UP, deg_to_rad(ang))
				var h := _ray(eye, eye + d2 * 2.5)
				var free := 2.5 if h.is_empty() else eye.distance_to(h.position)
				if free > best and free > 1.5:
					best = free
					chosen = d2
		if chosen == Vector3.ZERO:
			_job["left"] = 0.0
			break
		brain.snaps_left -= 1      # --- lich (PERF)
		var nxt := nav_snap(cur + chosen * STEP)
		if flat(nxt - cur).length() < 0.6:
			_job["left"] = 0.0
			break
		r.append(nxt)
		_job["dir"] = flat(nxt - cur).normalized() if flat(nxt - cur).length() > 0.1 else chosen
		_job["left"] = float(_job["left"]) - STEP
	_job["route"] = r
	_job["phase"] = "chokes"
	_job["ci"] = 3        # route distance index (x STEP m) to start the choke scan at: 6 m


## Every 2 m from 6 to 25 m along the route: is it narrow (two side rays), or by a door?
func _choke_steps() -> void:
	var r: PackedVector3Array = _job["route"]
	var total := _route_len(r)
	while true:
		var dist := float(_job["ci"]) * STEP
		if dist > minf(25.0, total) or _job["choke"] != Vector3.INF:
			_job["phase"] = "done"
			return
		if not brain.take_ray(2):
			return
		var p := _route_at(r, dist)
		var p2 := _route_at(r, dist + 0.5)
		var fwd := flat(p2 - p)
		if fwd.length() < 0.05:
			fwd = _job["dir"]
		fwd = fwd.normalized()
		var side := fwd.cross(Vector3.UP)
		var eye := p + Vector3.UP * 0.5
		var hl := _ray(eye, eye + side * 5.0)
		var hr := _ray(eye, eye - side * 5.0)
		var wl := 5.0 if hl.is_empty() else eye.distance_to(hl.position)
		var wr := 5.0 if hr.is_empty() else eye.distance_to(hr.position)
		var narrow := wl + wr < 3.5
		if not narrow:
			for poi in _poi_list():
				if poi[1] == "door" and flat((poi[0] as Vector3) - p).length() < 2.0:
					narrow = true
					break
		if narrow:
			_job["choke"] = p
		_job["ci"] = int(_job["ci"]) + 1


static func _route_at_s(r: PackedVector3Array, dist: float) -> Vector3:
	if r.is_empty():
		return Vector3.ZERO
	var left := dist
	for i in range(1, r.size()):
		var seg := flat(r[i] - r[i - 1]).length()
		if seg >= left and seg > 0.0001:
			return r[i - 1].lerp(r[i], left / seg)
		left -= seg
	return r[r.size() - 1]


func _route_at(r: PackedVector3Array, dist: float) -> Vector3:
	return _route_at_s(r, dist)


func _finish_prediction(tr: Dictionary, c: float) -> void:
	var r: PackedVector3Array = _job["route"]
	var sp: float = _job["speed"]
	# (the route starts at the player's position when the job began: move it on by the time the job took)
	var lag := c - float(_job["c"])
	var pr: Array = []
	for k in 6:
		pr.append(_route_at(r, sp * (LC.PRED_T[k] + lag)))
	tr["pred"] = pr
	tr["route"] = r
	tr["intent"] = _job["kind"]
	tr["choke"] = _job["choke"]
	tr["pred_t"] = float(_job["c"])
	tr["pred_base"] = _job["base"]
	_log_plan(int(_job["pid"]), tr, float(_job["c"]))


func _log_plan(pid: int, tr: Dictionary, c: float) -> void:
	if not _log():
		return
	var pr: Array = tr["pred"]
	var ch: Vector3 = tr.get("choke", Vector3.INF)
	var pos: Vector3 = tr.get("pred_base", tr["pos"])
	var v: Vector3 = tr["vel"]
	print("LICHPLAN t=%.2f pid=%d pos=(%.1f,%.1f) vel=(%.1f,%.1f) intent=%s pred2=(%.1f,%.1f) pred4=(%.1f,%.1f) pred6=(%.1f,%.1f) choke=%s" % [
		c, pid, pos.x, pos.z, v.x, v.z, tr["intent"], pr[1].x, pr[1].z, pr[3].x, pr[3].z, pr[5].x, pr[5].z,
		"none" if ch == Vector3.INF else "(%.1f,%.1f)" % [ch.x, ch.z]])
	for h in [1, 2, 4, 6]:
		if tr["intent"] == "still":
			break
		_checks.append([c + float(h), pid, h, pr[h - 1], pos, float(tr["speed"]), tr["intent"]])


func _check_preds(c: float) -> void:
	if _checks.is_empty():
		return
	var keep: Array = []
	for ck in _checks:
		if c < float(ck[0]):
			keep.append(ck)
			continue
		var tr: Dictionary = tracks.get(int(ck[1]), {})
		if tr.is_empty():
			continue
		var act: Vector3 = tr["pos"]
		print("LICHPRED t=%.2f pid=%d h=%d err=%.2f base_err=%.2f speed=%.2f intent=%s" % [c, int(ck[1]), int(ck[2]),
			flat((ck[3] as Vector3) - act).length(), flat((ck[4] as Vector3) - act).length(), float(ck[5]), ck[6]])
	_checks = keep


## Where the player will be T seconds from now (interpolated between the predictions).
func pred_at(tr: Dictionary, t: float) -> Vector3:
	var pr: Array = tr["pred"]
	if pr.is_empty():
		return tr["pos"]
	var t2 := clampf(t, 1.0, 6.0)
	var i := int(floor(t2)) - 1
	if i >= 5:
		return pr[5]
	return (pr[i] as Vector3).lerp(pr[i + 1], t2 - floor(t2))


# ================================================================ summon placement

## The living player with the fewest lessers on them (ties: nearest to the Lich).
func focus_target() -> Node3D:
	var counts := {}
	for z in brain.lessers:
		if is_instance_valid(z) and not z.dead:
			var pid := int(z.get_meta("lich_pid", 0))
			counts[pid] = int(counts.get(pid, 0)) + 1
	var best: Node3D = null
	var bc := 1 << 30
	var bd := 1e9
	for p in Net.alive_players():
		var pid: int = brain.pid_of(p)
		var n := int(counts.get(pid, 0))
		var d := (p as Node3D).global_position.distance_to(brain.e.global_position)
		if n < bc or (n == bc and d < bd):
			bc = n
			bd = d
			best = p
	return best


func prepare_summon(n: int) -> void:
	var t := focus_target()
	if t == null or n <= 0:
		_spot_job = {}
		_spots_ready = []
		return
	var pid: int = brain.pid_of(t)
	var roles: Array = {1: ["intercept"], 2: ["intercept", "intercept"], 3: ["intercept", "intercept", "flank"],
		4: ["intercept", "intercept", "cutoff", "behind"], 5: ["intercept", "intercept", "cutoff", "flank", "behind"]}.get(n, ["intercept"])
	_spots_ready = []
	_spot_job = {"target": t, "pid": pid, "roles": roles.duplicate(), "i": 0, "try": 0, "out": [], "n": n}


func _anchor(role: String, idx: int, t: Node3D, tr: Dictionary) -> Vector3:
	var pos := t.global_position
	if tr.is_empty() or is_still(tr) or (tr["pred"] as Array).is_empty():
		# still: a surround, spread round it
		var n: int = _spot_job["n"]
		var a0 := atan2(brain.e.global_position.x - pos.x, brain.e.global_position.z - pos.z)
		# (half a step off the line to the Lich: none rises in the line of fire during its still window)
		var a := a0 + TAU * (float(idx) + 0.5) / float(maxi(n, 3))
		return pos + Vector3(sin(a), 0, cos(a)) * randf_range(10.0, 14.0)
	var hd: Vector3 = tr["heading"]
	if role == "ring":
		var a := randf() * TAU
		return pos + Vector3(sin(a), 0, cos(a)) * randf_range(8.0, 14.0)
	match role:
		"intercept":
			var p4: Vector3 = (tr["pred"] as Array)[3]
			var base: Vector3 = p4 if flat(p4 - pos).length() >= 6.0 else (tr["pred"] as Array)[5]
			if idx % 2 == 1:
				base += hd.cross(Vector3.UP) * 2.0
			return base
		"cutoff":
			var ch: Vector3 = tr.get("choke", Vector3.INF)
			if ch == Vector3.INF:
				return Vector3.INF
			return ch + hd * 1.5
		"flank":
			var side := hd.cross(Vector3.UP)
			if (tr["speed"] as float) < 0.8:
				side = flat(pos - brain.e.global_position).normalized().cross(Vector3.UP)
			# the side with fewer of its dead
			var ns := 0
			for z in brain.lessers:
				if is_instance_valid(z):
					ns += 1 if flat((z as Node3D).global_position - pos).dot(side) > 0.0 else -1
			if ns > 0:
				side = -side
			return pos + side * randf_range(8.0, 10.0)
		"behind":
			return pos - hd * 8.0
		"ring":
			var a := randf() * TAU
			return pos + Vector3(sin(a), 0, cos(a)) * randf_range(8.0, 14.0)
	return Vector3.INF


func _spot_step(_c: float) -> void:
	var j := _spot_job
	var tv = j["target"]      # --- lich (FIXER): untyped first: a freed target (a client left) must not abort
	if not is_instance_valid(tv):
		_spot_job = {}
		return
	var t: Node3D = tv
	var tr: Dictionary = tracks.get(int(j["pid"]), {})
	var roles: Array = j["roles"]
	while int(j["i"]) < roles.size():
		if not brain.take_ray(2):
			return
		brain.snaps_left -= 1      # --- lich (PERF): (_valid_spot's snap: counted, not held back: it has a deadline)
		var i: int = j["i"]
		var role: String = roles[i]
		var base := _anchor(role, i, t, tr)
		if base == Vector3.INF:
			# no choke: the cutoff zombie becomes an intercept
			roles[i] = "intercept"
			continue
		var p := base
		if int(j["try"]) > 0:
			p += Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)) * (1.0 + float(j["try"]) * 0.5)
		var ok := _valid_spot(p, j["out"])
		if ok != Vector3.INF:
			(j["out"] as Array).append({"pos": ok, "role": "intercept" if role == "ring" else role, "pid": j["pid"], "target": t})
			j["i"] = i + 1
			j["try"] = 0
		else:
			j["try"] = int(j["try"]) + 1
			if int(j["try"]) >= 6:
				# drop that anchor; its zombie goes to the next role (or a fallback ring round the target)
				j["try"] = 0
				if role == "ring":
					j["i"] = i + 1           # (give up on this one: take_spots fills the gap)
				elif i + 1 < roles.size() and roles[i + 1] != role:
					roles[i] = roles[i + 1]
				else:
					roles[i] = "ring"
	_spots_ready = j["out"]
	_spot_job = {}


## Snap to the navmesh, then: a floor, room for the body, >= 5 m from every
## player, <= 35 m from the Lich, >= 1.5 m from the other spots.
func _valid_spot(p: Vector3, others: Array) -> Vector3:
	var s := nav_snap(p)
	if flat(s - p).length() > 2.5:
		return Vector3.INF
	for pl in Net.alive_players():
		if flat((pl as Node3D).global_position - s).length() < 5.0:
			return Vector3.INF
	if flat(s - brain.e.global_position).length() > 35.0:
		return Vector3.INF
	for o in others:
		if flat((o["pos"] as Vector3) - s).length() < 1.5:
			return Vector3.INF
	var h := Game.raycast(s + Vector3.UP * 1.2, s + Vector3.DOWN * 2.0, MASK)
	if h.is_empty() or (h.normal as Vector3).y < 0.7:
		return Vector3.INF
	var fl: Vector3 = h.position
	if not _fits(fl):
		return Vector3.INF
	return fl


func _fits(pos: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	q.shape = cap
	q.transform = Transform3D(Basis(), pos + Vector3.UP * (0.925 + 0.08))
	q.collision_mask = MASK
	return brain.e.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The spots for this summon (finishing the job now if it isn't done; then a
## ring round the target for whatever is still missing).
func take_spots(n: int) -> Array:
	# --- lich (FIXER): a hard cap on this frame's work: an unfinished job gets at most 8 more
	# passes (2 rays and a shape query each), then the ring fills the gap (at most 10 tries);
	# it was up to 60 + 60 passes and 24 tries (~170 queries) in one frame
	if not _spot_job.is_empty():
		var guard := 0
		while not _spot_job.is_empty() and guard < 8:
			brain.rays_left = maxi(brain.rays_left, 2)
			_spot_step(brain.now())
			guard += 1
		if not _spot_job.is_empty():
			_spots_ready = (_spot_job["out"] as Array).duplicate()
			_spot_job = {}
	if _spots_ready.is_empty() and _spot_job.is_empty():
		prepare_summon(n)
		var g2 := 0
		while not _spot_job.is_empty() and g2 < 8:
			brain.rays_left = maxi(brain.rays_left, 2)
			_spot_step(brain.now())
			g2 += 1
		if not _spot_job.is_empty():
			_spots_ready = (_spot_job["out"] as Array).duplicate()
			_spot_job = {}
	# --- /lich
	var out: Array = []
	for s in _spots_ready:
		if out.size() >= n:
			break
		if not is_instance_valid(s.get("target")):      # --- lich (FIXER): its target left the game
			continue
		out.append(s)
	var t := focus_target()
	var tries := 0
	while out.size() < n and t != null and tries < 10:    # --- lich (FIXER): was 24
		tries += 1
		var a := randf() * TAU
		var p := t.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(8.0, 14.0)
		var ok := _valid_spot(p, out)
		if ok != Vector3.INF:
			out.append({"pos": ok, "role": "intercept", "pid": brain.pid_of(t), "target": t})
	_spots_ready = []
	return out


## --- lich (FIXER): at the summon's start (the spots were worked out up to 1.3 s before): the
## intercept spots are re-anchored on the newest prediction, and every spot is checked against
## where each player will be when it rises (+1 s): none breaks the ground within 5 m of anyone
## (15 of 120 did). At most 2 tries a spot (1 ray + 1 shape query each), then the ring.
func refresh_spots(sp: Array, times: PackedFloat32Array) -> Array:
	var players := Net.alive_players()
	for i in sp.size():
		var s: Dictionary = sp[i]
		var rt: float = times[i] if i < times.size() else 1.3      # (when it breaks the ground)
		var tv = s.get("target")
		if not is_instance_valid(tv):
			continue
		var t: Node3D = tv
		var tr: Dictionary = tracks.get(int(s.get("pid", 0)), {})
		var others: Array = []
		for j in sp.size():
			if j != i:
				others.append(sp[j])
		var bad := _too_close(s["pos"], players, rt)
		var cands: Array = []
		if not bad and s["role"] == "intercept" and not tr.is_empty() and not is_still(tr) and not (tr["pred"] as Array).is_empty():
			var base := _anchor("intercept", i, t, tr)      # (a moving target: _anchor doesn't read the job)
			if base != Vector3.INF and flat(base - (s["pos"] as Vector3)).length() > 2.0:
				cands.append(base)
		if bad:
			# on the player's way: further ahead along it; else off to one side
			var v := _vel_of(t)
			if v.length() > 0.5:
				cands.append((s["pos"] as Vector3) + v.normalized() * 6.0)
			else:
				var away := flat((s["pos"] as Vector3) - t.global_position)
				cands.append(t.global_position + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * 8.0)
			var a := randf() * TAU
			cands.append(t.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(9.0, 13.0))
		var tries := 0
		for cp in cands:
			if tries >= 3:
				break
			tries += 1
			var ok := _valid_spot(cp, others)
			if ok != Vector3.INF and not _too_close(ok, players, rt):
				if brain.LOG >= 1:
					print("LICHSPOTFIX t=%.2f role=%s from=(%.1f,%.1f) to=(%.1f,%.1f) close=%d" % [brain.now(), s["role"], s["pos"].x, s["pos"].z, ok.x, ok.z, 1 if bad else 0])
				s["pos"] = ok
				bad = false
				break
	return sp


func _vel_of(p: Node3D) -> Vector3:
	var tr: Dictionary = tracks.get(brain.pid_of(p), {})
	return tr["vel"] if not tr.is_empty() else Vector3.ZERO


func _too_close(at: Vector3, players: Array, rt: float) -> bool:
	for pl in players:
		var pp: Vector3 = (pl as Node3D).global_position
		if flat(pp - at).length() < 5.0 or flat(pp + _vel_of(pl) * rt - at).length() < 5.0:
			return true
	return false
# --- /lich


func assign(z: Node, s: Dictionary) -> void:
	_assigned[z.get_instance_id()] = {"role": s["role"], "pid": int(s.get("pid", 0)), "goal": Vector3.INF}
	_set_goal(z, _goal_for(z, s["role"]), s["role"])


# ================================================================ re-plan (no rays)

func replan(c: float) -> void:
	brain._prune()
	# --- lich (PERF): every lesser in one frame was up to 30 navmesh snaps (~9 ms): now a queue,
	# worked through as the snap budget allows (a goal that moved under 1 m keeps its snap: free);
	# any left from the last round go first
	for z in brain.lessers:
		if not _replan_q.has(z):
			_replan_q.append(z)
	_replan_min = ceili(_replan_q.size() / 6.0)
	_replan_step()
	# --- /lich
	# (forget the dead)
	if c > 0.0 and _assigned.size() > brain.lessers.size() + 8:
		var live := {}
		for z in brain.lessers:
			live[z.get_instance_id()] = true
		for k in _assigned.keys():
			if not live.has(k):
				_assigned.erase(k)


## --- lich (PERF): the replan's work, lesser by lesser: ceil(n / 6) a frame (so each one's target
## is still re-set about every second), more while the frame's snap budget lasts
func _replan_step() -> void:
	var done := 0
	while not _replan_q.is_empty() and (done < _replan_min or brain.snaps_left > 0):
		done += 1
		var z = _replan_q.pop_front()
		if not is_instance_valid(z) or z.dead:
			continue
		var a: Dictionary = _assigned.get(z.get_instance_id(), {})
		if a.is_empty():
			continue
		var role: String = a["role"]
		var g := _goal_for(z, role)
		_set_goal(z, g, role)
		# the Lich points at an intercept or cutoff spot that moved a lot
		if (role == "intercept" or role == "cutoff") and g != Vector3.INF:
			var old: Vector3 = a["goal"]
			if old != Vector3.INF and flat(g - old).length() > 4.0:
				brain.point(g)
		a["goal"] = g


## --- lich (PERF): a lesser's goal on the navmesh: the last snap while the point is within
## SNAP_CACHE_M of the one snapped then (counts against the frame's snap budget otherwise)
func _snap_goal(z: Node, p: Vector3) -> Vector3:
	var a: Dictionary = _assigned.get(z.get_instance_id(), {})
	var raw: Vector3 = a.get("snap_raw", Vector3.INF)
	if raw != Vector3.INF and raw.distance_to(p) < LC.SNAP_CACHE_M:
		return a["snap_at"]
	brain.snaps_left -= 1
	var s := nav_snap(p)
	if not a.is_empty():
		a["snap_raw"] = p
		a["snap_at"] = s
	return s
# --- /lich


func _goal_for(z: Node, role: String) -> Vector3:
	var a: Dictionary = _assigned.get(z.get_instance_id(), {})
	var pid := int(a.get("pid", z.get_meta("lich_pid", 0)))
	var tr: Dictionary = tracks.get(pid, {})
	if tr.is_empty():
		# its player is gone (down or dead): hunt the nearest
		var near: Node3D = null
		var bd := 1e9
		for p in Net.alive_players():
			var d := (p as Node3D).global_position.distance_to((z as Node3D).global_position)
			if d < bd:
				bd = d
				near = p
		if near != null:
			a["pid"] = brain.pid_of(near)
			z.set_meta("lich_pid", a["pid"])
			z._target_node = near      # --- lich (FIXER): off a downed player at once
			z._target_t = 1.2
		return Vector3.INF
	var t: Node3D = tr["node"]
	z._target_node = t
	z._target_t = 1.2      # --- lich (FIXER): was 5 s (re-set every 1 s replan; a downed target is dropped in 1.2 s)
	var zp: Vector3 = (z as Node3D).global_position
	var d := flat(t.global_position - zp).length()
	if d < LC.LESSER_NEAR:
		return Vector3.INF
	var hd: Vector3 = tr["heading"]
	match role:
		"intercept":
			var sp: float = maxf(float(z.speed), 0.5)
			return _snap_goal(z, pred_at(tr, d / sp))      # --- lich (PERF): (cached snaps, here and below)
		"cutoff":
			# --- lich (INTEGRATOR): keep its choke while that is still ahead of the player (it was
			# re-picked every second as the "choke ahead" slid along, so no cutoff ever got there and held)
			var og: Vector3 = a.get("goal", Vector3.INF)
			if og != Vector3.INF and hd.length() > 0.1:
				var rel := flat(og - t.global_position)
				if rel.dot(hd) > 2.0 and rel.length() < 30.0:
					return og
			# --- /lich
			var ch: Vector3 = tr.get("choke", Vector3.INF)
			return _snap_goal(z, ch) if ch != Vector3.INF else _snap_goal(z, pred_at(tr, 6.0))
		"flank":
			if d > 9.0:
				var side := hd.cross(Vector3.UP)
				if flat(zp - t.global_position).dot(side) < 0.0:
					side = -side
				return _snap_goal(z, t.global_position + side * 8.0)
		"behind":
			if d > 8.0:
				return _snap_goal(z, t.global_position - hd * 5.0)
	return Vector3.INF


func _set_goal(z: Node, g: Vector3, role: String) -> void:
	var old = z.get("lich_goal")
	z.set("lich_goal", g)
	z.set("lich_hold", role == "cutoff" and g != Vector3.INF)
	if role == "cutoff" and g != Vector3.INF:
		z.set("smart", true)
		if z.agent != null:
			z.agent.navigation_layers = 2
	if _log():
		var moved: bool = old == null or (old == Vector3.INF) != (g == Vector3.INF) or (g != Vector3.INF and flat(g - (old as Vector3)).length() > 3.0)
		if moved:
			print("LICHROLE t=%.2f id=%d role=%s goal=%s" % [brain.now(), z.net_id, role, "none" if g == Vector3.INF else "(%.1f,%.1f)" % [g.x, g.z]])


## The first time any zombie (lesser or regular) comes within 6 m of a moving
## player: from the front or from behind (for the coordination test).
func _arrivals(c: float) -> void:
	if not _log():
		return
	var movers: Array = []
	for pid in tracks:
		var tr: Dictionary = tracks[pid]
		if float(tr["speed"]) > 1.5:
			movers.append(tr)
	if movers.is_empty():
		return
	for z in brain.get_tree().get_nodes_in_group("enemy"):
		if z == brain.e or z.dead or z.rising > 0.0:
			continue
		var iid: int = z.get_instance_id()
		if _arrived.has(iid):
			continue
		var zp: Vector3 = (z as Node3D).global_position
		for tr in movers:
			var tp: Vector3 = tr["pos"]
			if flat(zp - tp).length() < 6.0:
				_arrived[iid] = true
				var v: Vector3 = tr["vel"]
				var front := flat(zp - tp).dot(v) > 0.0
				var role = z.get("lich_role")
				var a: Dictionary = _assigned.get(iid, {})
				var rs: String = a.get("role", role if role != null and role != "" else "none")
				if z.get("lich_owner") == null and a.is_empty():
					rs = "none"
				print("LICHARRIVE t=%.2f id=%d role=%s pid=%d front=%d speed=%.1f type=%s" % [c, z.net_id, rs,
					brain.pid_of(tr["node"]), 1 if front else 0, float(tr["speed"]), "lesser" if not a.is_empty() else z.etype])
				break
