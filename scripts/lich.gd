extends Node3D
## THE LICH: the brain. A robed skeleton that flies, raises the dead and
## commands them. It is an Enemy (enemy.gd, etype "lich") driven by this child
## node, the way the Shade is: every group-"enemy" consumer (guns, sentries, the
## bot, explosions, the net snapshot) keeps working on it.
##
## Host: states, flight (navmesh routes for x/z, its own height control under
## roofs), dodging, summons, laughs, the planner (lich_plan.gd), damage, death.
## Clients: follow the snapshot and play the same events (on_event).
##
## Never preloads enemy.gd (enemy.gd preloads this): lessers are made with
## `e.get_script().new()`. The model (lich_model.gd), the sounds (lich_sfx.gd)
## and the rise effects (lich_rise_fx.gd) belong to other builders and are
## loaded defensively; a placeholder stands in for a missing model.

const LC = preload("res://scripts/lich_const.gd")
const LichPlan = preload("res://scripts/lich_plan.gd")

const MODEL_PATH := "res://scripts/lich_model.gd"
const SFX_PATH := "res://scripts/lich_sfx.gd"
const RISEFX_PATH := "res://scripts/lich_rise_fx.gd"
const STATE_CODE := {"roam": 0, "summon": 1, "laugh": 2, "dodge": 3, "dying": 4, "enter": 5, "brake": 6, "relocate": 7}
const CODE_STATE := ["roam", "summon", "laugh", "dodge", "dying", "enter", "brake", "relocate"]
const MASK := 1 | 8     # Game.L_WORLD | Game.L_BUILD
const RELOCATE_LEN := 0.5

# ---- debug switches (lich_debug.gd sets them)
static var dbg_still := false          # --lichstill: hover in place
static var dbg_period := 0.0           # --lichstress: summon cadence override (s), 0 = normal
static var dbg_shooter_log := false    # --lichshooter: LICHSHOT per shot
static var LOG := 0                    # env GP_LICH (1, 2 adds LICHPOS)
static var PROF := false               # env GP_LICHTIME
static var _scr := {}
static var _statics := {}

var e: CharacterBody3D            # the Enemy it drives
var model: Node3D                 # LichModel or placeholder
var plan: RefCounted              # lich_plan.gd (host only)
var state := "enter"
var st_t := 0.0                   # time in the state
var st_dur := LC.ENTER_LEN
var pending := ""                 # brake -> this ("summon" | "laugh")
var head_shape: CollisionShape3D
var body_shape: CollisionShape3D
var lessers: Array = []           # the lessers it raised (host)
var _room_frame := -1

# flight
var hv := Vector3.ZERO            # horizontal velocity
var vy := 0.0
var _prev_v := Vector3.ZERO
var acc := Vector3.ZERO
var stoop := 0.0
var stoop_goal := 0.0
var target_h := 4.0
var target_h_t := 0.0
var floor_y := 0.0
var roof_y := INF                 # the lowest ceiling over it (solid or visual), absolute y
var ahead_roof := [INF, INF]      # [y max allowed for the hem ahead, distance]
var ahead_roof2 := [INF, INF]
var _probe_i := 0
var path := PackedVector3Array()
var path_i := 0
var goal := Vector3.INF
var goal_bad: Array = []          # [pos, until]
var roam_t := 0.0
var no_los_t := 0.0
var lost_t := 0.0                 # no line of sight to any player
var los_ok := true
var _los_i := 0
var _los_t := 0.0
var stuck_ref := Vector3.ZERO
var stuck_t := 0.0
var nav_t := 0.0
var nav_back := Vector3.INF
var weave_ph := 0.0
var weave_per := 3.0
var focus: Node3D = null          # the target of its latest summon
var yaw_goal := 0.0
var flee := false
var _flee_dir := Vector3.ZERO

# hover-spot search (spread over frames)
var _cands: Array = []
var _cand_i := 0
var _cand_best := {}
var _cand_bearing := 0.0
var _sstage := 0

# dodge
var dodge_dir := Vector3.ZERO
var dodge_dist := 2.5
var dodge_dy := 0.0
var dodge_end_t := -99.0
var dodge_starts: Array = []
var rest_until := -99.0
var _aim_dwell := {}              # pid -> seconds aimed at
var _aim_rearm := {}              # pid -> clock when it may roll again
var _dodge_missed := false        # a shot passed close during/just after the last dodge
var _hit_frame := -1

# summon / laugh
var next_summon := 0.0
var summon_start := -99.0
var spots: Array = []             # this summon: [{pos, role, pid, target}]
var rise_times := PackedFloat32Array()
var rise_done := 0
var stream_done := 0
var laugh_var := 0
var laugh_end := -99.0
var last_laugh_t := -99.0
var laugh_queue_until := -99.0
var laugh_queue_var := 3
var _down_poll := 0.0
var _alive_ids := {}
var _prepared := false
var _prep_n := 0
var force_summon := false
var force_laugh := false

# visuals
var point_at := Vector3.INF
var point_t := 0.0
var point_cd := 0.0
var aura := 1.0
var _flinch_cd := 0.0
var _hurt_cd := 0.0
var _far := false
var _ev_spots := PackedVector3Array()
var _ev_times := PackedFloat32Array()
var _ev_focus := Vector3.ZERO

# damage
var _dmg_log: Array = []          # [clock, amount]
var shove := Vector3.ZERO

# puppet
var _flag_state := ""
var _flag_t := 0.0

# logs / prof
var _pos_log_t := 0.0
var _prof_acc := 0.0
var _prof_max := 0.0
var _prof_n := 0
var _prof_t := 0.0
var _raise_us := 0
var _prof_worst := ""
var _model_us := 0
var _model_acc := 0.0

# per-frame budgets (the brain and the planner share them)
var rays_left := 12
var path_left := 1
var snaps_left := LC.SNAP_BUDGET   # --- lich (PERF): the planner's navmesh snaps (lich_plan.gd)
var _first_tick := true   # --- lich (FIXER)
var _flee_t := 0.0        # --- lich (FIXER)
var _born_t := -1.0       # --- lich (FIXER): when it arrived (host physics clock)
var _far_t := 0.0         # --- lich (FIXER): how long it has been over 45 m from its focus


static func now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


static func opt_script(path_s: String) -> Script:
	if _scr.has(path_s):
		return _scr[path_s]
	var s: Script = null
	if ResourceLoader.exists(path_s):
		s = load(path_s)
		if s != null and not s.can_instantiate():
			s = null
	_scr[path_s] = s
	return s


## Call a static function of another builder's script if it is there.
static func call_static(path_s: String, fn: String, args: Array = []) -> Variant:
	var s := opt_script(path_s)
	if s == null:
		return null
	var key := path_s + ":" + fn
	if not _statics.has(key):
		var ok := false
		for m in s.get_script_method_list():
			if m["name"] == fn:
				ok = true
				break
		_statics[key] = ok
	if not _statics[key]:
		return null
	return s.callv(fn, args)


static func sfx(en: Node3D, kind: String, data: Array = []) -> void:
	call_static(SFX_PATH, "event", [en, kind, data])


## Map an Enemy (etype "lich") into a Lich: shapes, layers, model, brain.
static func attach(enemy: CharacterBody3D) -> void:
	LOG = int(OS.get_environment("GP_LICH")) if OS.has_environment("GP_LICH") else 0
	PROF = OS.has_environment("GP_LICHTIME")
	enemy.add_to_group("enemy")
	enemy.collision_layer = 0
	enemy.collision_mask = MASK
	enemy.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	enemy.wall_min_slide_angle = 0.0
	var b := new()
	b.name = "Lich"
	b.e = enemy
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 1.90          # (spec 1.75 at y 1.12: taken down to 0.11 so the hem never dips into a tunnel's foot)
	cs.shape = cap
	cs.position.y = 1.06
	enemy.add_child(cs)
	enemy.col_shape = cs
	b.body_shape = cs
	var hs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.20
	hs.shape = sp
	hs.position.y = 1.72
	enemy.add_child(hs)
	b.head_shape = hs
	# other code reads e.agent (navigation layers, map): a plain agent that is never driven
	var ag := NavigationAgent3D.new()
	ag.navigation_layers = 1
	ag.radius = 0.45
	ag.height = 2.0
	enemy.add_child(ag)
	enemy.agent = ag
	var ms := opt_script(MODEL_PATH)
	var m: Node3D = null
	if ms != null:
		m = ms.new()
	if m == null:
		m = Placeholder.new()
	m.name = "LichModel"
	enemy.add_child(m)
	if m.has_method("build"):
		m.build()
	enemy.model = m
	b.model = m
	enemy.lich = b
	enemy.rising = 1.0
	enemy.add_child(b)
	if Game.hud:
		Game.hud.toast("A green fire in the dark. Something is raising the dead.")


func _ready() -> void:
	weave_per = randf_range(LC.WEAVE_PERIOD.x, LC.WEAVE_PERIOD.y)
	weave_ph = randf() * TAU
	floor_y = e.global_position.y
	target_h = _band()[1] * 0.8
	yaw_goal = e.rotation.y
	if not e.puppet:
		plan = LichPlan.new(self)
		_set_state("enter", LC.ENTER_LEN)
		# --- lich (FIXER): played here only: this runs inside add_child, before Net.register_enemy, so
		# an RPC went out with net_id 0 and was dropped; clients play the entrance from `rising` (_ready)
		on_event("enter", [])
		# --- /lich
	elif e.rising > 0.05:
		state = "enter"
		st_dur = LC.ENTER_LEN
		st_t = (1.0 - e.rising) * LC.ENTER_LEN
		on_event("enter", [])
	else:
		# (a late joiner: it is already here)
		state = "roam"
		e.collision_layer = Game.L_ENEMY
		aura = 1.0
	_far = false


# ================================================================ helpers

func _map() -> RefCounted:
	return Game.main.map if Game.main != null and "map" in Game.main else null


func _band() -> Array:
	return LC.BANDS.get(Game.map_id, [3.0, 5.0])


## The highest a thing that doesn't collide lets it go at p (absolute y), given the floor there.
func _visual_roof(p: Vector3, fl: float) -> float:
	# --- lich (INTEGRATOR): the mine's and the foundry's floors are flat at y 0 and their timbers
	# and pipes hang at fixed heights: measured from the ground, not from the top of a crate or
	# the shop bench under it (over a 0.5 m prop it rose to 0.02 m under the hall's 5.0 m line)
	if Game.map_id == "mine" or Game.map_id == "foundry":
		fl = minf(fl, 0.0)
	# --- /lich
	# --- slaughter: every floor there is at y 0 (over the pit the floor ray finds the pile 8 m down)
	if Game.map_id == "slaughterhouse":
		fl = 0.0
	# --- /slaughter
	match Game.map_id:
		"mine":
			var m := _map()
			if m != null and m.has_method("_roof_at"):
				# --- lich (INTEGRATOR): the chamber's roof only when the whole body (r 0.4, + margin) is
				# under it: at a tunnel mouth the hood met the timber caps before its centre did (0.05 m gap)
				var inside := float(m._roof_at(p)) > 5.0
				for o in [Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
					if inside and float(m._roof_at(p + o)) <= 5.0:
						inside = false
				return fl + (LC.VISUAL_ROOF["mine_chamber"] if inside else LC.VISUAL_ROOF["mine_tunnel"])
				# --- /lich
			return fl + LC.VISUAL_ROOF["mine_tunnel"]
		"foundry":
			if absf(p.x) > 46.0 or absf(p.z) > 36.0:
				return fl + LC.VISUAL_ROOF["foundry_works"]
			return fl + LC.VISUAL_ROOF["foundry_hall"]
		# --- slaughter: lamps, rails and the pit's hoist beam, by where it is (the map knows)
		"slaughterhouse":
			var sm := _map()
			if sm != null and sm.has_method("lich_roof_key"):
				var k: String = sm.lich_roof_key(p)
				return fl + float(LC.VISUAL_ROOF[k]) if k != "" else INF
		# --- /slaughter
	return INF


func _edge() -> float:
	var m := _map()
	if m != null and "edge" in m:
		return float(m.edge)
	return 90.0


func _ray(from: Vector3, to: Vector3, mask: int = MASK) -> Dictionary:
	rays_left -= 1
	return Game.raycast(from, to, mask, [e.get_rid()])


func take_ray(n: int = 1) -> bool:
	if rays_left < n:
		return false
	rays_left -= n
	return true


func take_path() -> bool:
	if path_left <= 0:
		return false
	path_left -= 1
	return true


func nav_map() -> RID:
	return e.get_world_3d().navigation_map


func nav_closest(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(nav_map(), p)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func chest() -> Vector3:
	return e.global_position + Vector3.UP * LC.CHEST_Y


func pid_of(p: Node) -> int:
	if p == Game.player:
		return Net.my_id()
	var v = p.get("peer_id")
	return int(v) if v != null else 0


func room() -> int:
	if _room_frame != Engine.get_physics_frames():
		_room_frame = Engine.get_physics_frames()
		_prune()
	return LC.LESSER_CAP - lessers.size()


func _prune() -> void:
	var keep: Array = []
	for z in lessers:
		if is_instance_valid(z) and not z.dead:
			keep.append(z)
	lessers = keep


func _set_state(s: String, dur: float) -> void:
	if LOG >= 1 and not e.puppet:
		print("LICHSTATE t=%.2f from=%s to=%s" % [now(), state, s])
	state = s
	st_t = 0.0
	st_dur = dur


func _emit(kind: String, data: Array) -> void:
	if LOG >= 1:
		print("LICHEV send %s t=%.2f" % [kind, now()])
	Net.lich_event(e, kind, data)
	on_event(kind, data)


func is_still() -> bool:
	return state == "summon" or state == "laugh"


# ================================================================ host

func host_tick(delta: float) -> void:
	var t0 := Time.get_ticks_usec() if PROF else 0
	# --- lich (FIXER): the brain's own probes later this frame come out of the same 12: the height
	# probes (~1 a frame) and, every 3rd frame while fleeing, the 7 flee probes
	rays_left = 12 - 1 - (7 if flee and Engine.get_physics_frames() % 3 == 0 else 0)
	# --- /lich
	path_left = 1
	snaps_left = LC.SNAP_BUDGET   # --- lich (PERF)
	var c := now()
	# --- lich (FIXER): _ready runs inside add_child, before the spawner sets the position: take the
	# floor and the facing from where it really is, on its first frame
	if _first_tick:
		_first_tick = false
		_born_t = c
		floor_y = e.global_position.y
		yaw_goal = e.rotation.y
	# --- /lich
	st_t += delta
	_flinch_cd -= delta
	_hurt_cd -= delta
	point_t -= delta
	point_cd -= delta
	if state == "dying":
		return
	var tp := Time.get_ticks_usec() if PROF else 0
	if plan != null:
		plan.tick(delta, c)
	var tq := Time.get_ticks_usec() if PROF else 0
	_senses(delta, c)
	match state:
		"enter":
			e.rising = maxf(0.0, 1.0 - st_t / LC.ENTER_LEN)
			if e.rising < 0.45:
				e.collision_layer = Game.L_ENEMY
			if st_t >= st_dur:
				e.rising = 0.0
				e.collision_layer = Game.L_ENEMY
				_set_state("roam", 0.0)
				if next_summon <= 0.0:
					next_summon = c + LC.FIRST_SUMMON
				roam_t = 0.0
				last_laugh_t = c
		"relocate":
			if st_t >= st_dur:
				_relocate_jump()
		"roam":
			_roam(delta, c)
		"dodge":
			if st_t >= st_dur:
				dodge_end_t = c
				_note_dodge_end(c)
				_set_state("roam", 0.0)
		"brake":
			var hs := hv.length()
			if pending == "summon":
				if (hs < 0.05 or st_t >= LC.BRAKE_MAX) and (c >= next_summon - 0.001 or st_t >= LC.BRAKE_MAX):
					hv = Vector3.ZERO
					_start_summon(c)
			elif hs < 0.05 or st_t >= LC.BRAKE_MAX:
				hv = Vector3.ZERO
				_start_laugh(c)
		"summon":
			_summon_tick(c)
		"laugh":
			if st_t >= st_dur:
				laugh_end = c
				last_laugh_t = c
				_set_state("roam", 0.0)
				roam_t = 0.0
	var tm := Time.get_ticks_usec() if PROF else 0
	_move(delta, c)
	var ta := Time.get_ticks_usec() if PROF else 0
	_animate(delta)
	call_static(SFX_PATH, "aura_tick", [e, delta])
	if LOG >= 2:
		_pos_log_t -= delta
		if _pos_log_t <= 0.0:
			_pos_log_t = 0.1
			var p := e.global_position
			print("LICHPOS t=%.2f %.2f %.2f %.2f %s u=%.3f stoop=%.2f" % [c, p.x, p.y, p.z, state, Time.get_unix_time_from_system(), stoop])
	if PROF:
		var ms := (Time.get_ticks_usec() - t0 - _raise_us - _model_us) / 1000.0
		_model_acc += _model_us / 1000.0
		_prof_acc += ms
		if ms > _prof_max:
			_prof_worst = "plan=%.2f state=%.2f(%s) move=%.2f anim=%.2f raise=%.2f" % [(tq - tp) / 1000.0, (tm - tq) / 1000.0, state, (ta - tm) / 1000.0, (Time.get_ticks_usec() - ta - _model_us) / 1000.0, _raise_us / 1000.0]
		_raise_us = 0
		_model_us = 0
		_prof_max = maxf(_prof_max, ms)
		_prof_n += 1
		_prof_t += delta
		if _prof_t >= 3.0:
			print("LICHPROF avg=%.3f ms max=%.3f ms frames=%d lessers=%d (model animate avg=%.3f ms, not counted) worst: %s" % [_prof_acc / maxf(_prof_n, 1), _prof_max, _prof_n, lessers.size(), _model_acc / maxf(_prof_n, 1), _prof_worst])
			_prof_acc = 0.0
			_model_acc = 0.0
			_prof_max = 0.0
			_prof_n = 0
			_prof_t = 0.0


## What it notices: players aiming at it, players going down, losing sight of everyone.
func _senses(delta: float, c: float) -> void:
	var players := Net.alive_players()
	# players going down (0.25 s poll): a gloat
	_down_poll -= delta
	if _down_poll <= 0.0:
		_down_poll = 0.25
		var ids := {}
		for p in players:
			ids[pid_of(p)] = true
		for pid in _alive_ids:
			if not ids.has(pid) and _player_present(pid):
				if randf() < 0.9:
					laugh_queue_until = c + 3.0
					laugh_queue_var = 3
		_alive_ids = ids
	if laugh_queue_until > c and state == "roam" and _can_laugh(c):
		laugh_queue_until = -99.0
		_want_laugh(laugh_queue_var)
	# aimed at (no rays: the aim line against its chest)
	if state != "roam":
		_aim_dwell.clear()
		return
	var ch := chest()
	for p in players:
		var pid := pid_of(p)
		var eye: Vector3
		var dir: Vector3
		if p == Game.player:
			var cam: Camera3D = p.camera
			eye = cam.global_position
			dir = -cam.global_basis.z
		else:
			eye = p.global_position + Vector3.UP * 1.6
			var yw: float = p.net_yaw
			var pt: float = p.net_pitch
			dir = Vector3(-sin(yw) * cos(pt), sin(pt), -cos(yw) * cos(pt))
		var to := ch - eye
		var along := to.dot(dir)
		var aimed := false
		if along > 0.0:
			var miss := (to - dir * along).length()
			aimed = miss <= maxf(LC.AIM_CONE_M, along * tan(deg_to_rad(2.5)))
		if aimed and c >= float(_aim_rearm.get(pid, -99.0)):
			_aim_dwell[pid] = float(_aim_dwell.get(pid, 0.0)) + delta
			if _aim_dwell[pid] >= LC.AIM_DWELL:
				_aim_dwell[pid] = 0.0
				_aim_rearm[pid] = c + 0.6
				if randf() < LC.DODGE_P_AIM:
					_try_dodge(dir, c)
		else:
			_aim_dwell[pid] = 0.0


func _player_present(pid: int) -> bool:
	# still in the game and not dead (just down)
	if pid == Net.my_id():
		return Game.player != null and not Game.player.dead
	var a = Net.avatars.get(pid)
	return a != null and is_instance_valid(a) and a.state == 1


# ---------------------------------------------------------------- roam

func _summon_due(c: float) -> bool:
	if force_summon:
		return true
	return c >= next_summon - LC.BRAKE_MAX and room() > 0 and not Net.alive_players().is_empty()   # --- lich (INTEGRATOR): nobody left standing: no summon


func _roam(delta: float, c: float) -> void:
	var players := Net.alive_players()
	# the summon has priority over everything but a dodge already running
	if _summon_due(c):
		if not _prepared and plan != null:
			_prep_n = _summon_n()
			plan.prepare_summon(_prep_n)
			_prepared = true
		pending = "summon"
		_set_state("brake", LC.BRAKE_MAX)
		return
	if c >= next_summon - 1.0 and not _prepared and plan != null and room() > 0:
		_prep_n = _summon_n()
		plan.prepare_summon(_prep_n)
		_prepared = true
	if force_laugh:
		force_laugh = false
		_want_laugh(randi() % 4, true)
		return
	# idle laugh: after 15 s without one, 8 % a second
	if c - last_laugh_t > 15.0 and randf() < 0.08 * delta and _can_laugh(c):
		_want_laugh(randi() % 4)
		return
	if focus == null or not is_instance_valid(focus) or focus.dead or not (focus in players):
		focus = _nearest(players)
	roam_t -= delta
	# line of sight (one ray per 0.25 s, a player at a time)
	_los_t -= delta
	if _los_t <= 0.0 and not players.is_empty():
		_los_t = 0.25
		_los_i = (_los_i + 1) % players.size()
		var p: Node3D = players[_los_i]
		if take_ray():
			var seen := Game.raycast(chest(), p.global_position + Vector3.UP * 1.5, MASK, [e.get_rid()]).is_empty()
			if seen:
				lost_t = 0.0
				no_los_t = 0.0
			elif p == focus:
				no_los_t += 0.25 * players.size()
	if not players.is_empty():
		lost_t += delta
	# --- lich (FIXER): left far behind (over 45 m from its focus for 6 s: a long way round the mine's
	# tunnels, or the foundry's far edge) it doesn't fly a minute back in: it fades and comes back
	# 15-35 m from them (the relocate). The summons had stopped for 20-36 s while it flew
	if focus != null and is_instance_valid(focus) and flat(focus.global_position - e.global_position).length() > 45.0:
		_far_t += delta
	else:
		_far_t = 0.0
	if _far_t > 6.0 and not dbg_still:
		if LOG >= 1:
			print("LICHFARRELOC t=%.2f dist=%.1f" % [c, flat(focus.global_position - e.global_position).length()])
		_far_t = 0.0
		lost_t = 61.0
	# --- /lich
	if lost_t > 60.0 and not dbg_still:
		lost_t = 0.0
		_set_state("relocate", RELOCATE_LEN)
		_emit("relocate", [])
		return
	# too close to anyone: away and up
	# (where they will be in 0.75 s counts: a player walking at it is seen coming)
	flee = false
	for p in players:
		var pp: Vector3 = p.global_position
		var pv := _player_vel(p)
		if flat(pp - e.global_position).length() < LC.MIN_PLAYER_DIST + 0.5 or flat(pp + pv * 1.0 - e.global_position).length() < LC.MIN_PLAYER_DIST:
			flee = true
	if flee and roam_t > 0.3:
		roam_t = 0.0
	# --- lich (FIXER): cornered (a dead-end tunnel: players walked right through it): when it has
	# fled for over 1 s and someone is within 3 m, it fades out and comes back 15-35 m away
	_flee_t = _flee_t + delta if flee else 0.0
	if flee and _flee_t > 1.0 and not dbg_still:
		for p in players:
			if flat((p as Node3D).global_position - e.global_position).length() < 3.0:
				if LOG >= 1:
					print("LICHCORNERED t=%.2f pos=(%.1f,%.1f)" % [c, e.global_position.x, e.global_position.z])
				_flee_t = 0.0
				lost_t = 0.0
				_set_state("relocate", RELOCATE_LEN)
				_emit("relocate", [])
				return
	# --- /lich
	if (roam_t <= 0.0 or no_los_t > 1.5) and _cands.is_empty() and focus != null and not dbg_still:
		_start_spot_search()
		no_los_t = 0.0
	_spot_search_step()


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * u)


func _player_vel(p: Node) -> Vector3:
	if plan != null:
		var tr: Dictionary = plan.tracks.get(pid_of(p), {})
		if not tr.is_empty():
			return tr["vel"]
	return Vector3.ZERO


func _summon_n() -> int:
	return mini(randi_range(LC.SUMMON_MIN, LC.SUMMON_MAX), maxi(room(), 0))


func _nearest(players: Array) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for p in players:
		var d := (p as Node3D).global_position.distance_squared_to(e.global_position)
		if d < bd:
			bd = d
			best = p
	return best


func _tight() -> bool:
	return roof_y - floor_y < 6.0


## 12 hover candidates in a ring round the focus player, checked a few rays a frame.
func _start_spot_search() -> void:
	_cands.clear()
	_cand_i = 0
	_cand_best = {}
	_sstage = 0
	var fp := focus.global_position
	var rel := flat(e.global_position - fp)
	_cand_bearing = atan2(rel.x, rel.z)
	var so: Array = LC.STANDOFF_TIGHT if _tight() else LC.STANDOFF
	for k in 12:
		var a := _cand_bearing + deg_to_rad(30.0) * float(k)
		var d := randf_range(so[0], so[1])
		_cands.append({"a": a, "d": d, "p": fp + Vector3(sin(a), 0, cos(a)) * d})


func _spot_search_step() -> void:
	if _cands.is_empty():
		return
	var players := Net.alive_players()
	if focus == null or not is_instance_valid(focus):
		_cands.clear()
		return
	var fp := focus.global_position
	var so: Array = LC.STANDOFF_TIGHT if _tight() else LC.STANDOFF
	var pref := 10.0 if _tight() else 12.0      # --- lich (FIXER): was 11 / 14 (STANDOFF closer)
	var _t_spot := Time.get_ticks_usec()      # --- lich (FIXER): a time budget too: a candidate costs ~0.6 ms
	# (the navmesh closest-point lookup on a big map), 5-6 in one frame made 3-4 ms frames (T8)
	while _cand_i < _cands.size() and rays_left >= 7 and Time.get_ticks_usec() - _t_spot < 700:
		var cd: Dictionary = _cands[_cand_i]
		_cand_i += 1
		var p: Vector3 = nav_closest(cd["p"])
		if flat(p - cd["p"]).length() > 3.0:
			continue
		var ok := true
		for pl in players:
			if flat((pl as Node3D).global_position - p).length() < LC.MIN_PLAYER_DIST:
				ok = false
			# nor a spot it would have to fly past them to reach
			if _seg_dist(flat((pl as Node3D).global_position), flat(e.global_position), flat(p)) < LC.MIN_PLAYER_DIST + 0.5:
				ok = false
			# nor where they are walking to (1-3 s ahead)
			var tr: Dictionary = plan.tracks.get(pid_of(pl), {}) if plan != null else {}
			if not tr.is_empty() and float(tr["speed"]) > 1.0:
				for k in 3:
					if (tr["pred"] as Array).size() > k and flat((tr["pred"][k] as Vector3) - p).length() < LC.MIN_PLAYER_DIST + 1.0:
						ok = false
		if not ok or _is_bad(p) or absf(p.x) > _edge() - 4.0 or absf(p.z) > _edge() - 4.0:
			continue
		# its floor and roof there: flyable?
		var fl := _floor_at(p)
		if fl == INF:
			continue
		var rf := _roof_at(Vector3(p.x, fl, p.z), fl)
		var hmax := minf(_band()[1], rf - fl - (LC.HEIGHT - LC.STOOP_DROP) - LC.ROOF_MARGIN)
		if hmax < LC.FLOOR_MIN:
			continue
		var hb: float = clampf(target_h, LC.FLOOR_MIN, hmax)
		var at := Vector3(p.x, fl + hb + LC.CHEST_Y, p.z)
		if not Game.raycast(at, fp + Vector3.UP * 1.6, MASK, [e.get_rid()]).is_empty():
			rays_left -= 1
			continue
		rays_left -= 1
		var d := flat(p - fp).length()
		var bearing := atan2(p.x - fp.x, p.z - fp.z)
		var dbear := absf(wrapf(bearing - _cand_bearing, -PI, PI))
		var score := 1.0 * (1.0 - absf(d - pref) / 8.0)
		if dbear >= deg_to_rad(45.0) and dbear <= deg_to_rad(120.0):
			score += 0.6
		var fy: float = focus.get("yaw") if focus.get("yaw") != null else float(focus.get("net_yaw") if focus.get("net_yaw") != null else 0.0)
		var fwd := Vector3(-sin(fy), 0, -cos(fy))
		if fwd.dot(flat(p - fp).normalized()) > cos(deg_to_rad(70.0)):
			score += 0.3
		score += randf_range(-0.15, 0.15)
		if d < so[0] - 1.0 or d > so[1] + 2.0:
			score -= 0.5
		if _cand_best.is_empty() or score > float(_cand_best["s"]):
			_cand_best = {"s": score, "p": p}
	if _cand_i >= _cands.size():
		# (one path query a frame: the best spot's route now, the follow-route next frame)
		if not take_path():
			return
		var from := nav_closest(Vector3(e.global_position.x, floor_y, e.global_position.z))
		if _sstage == 0 and not _cand_best.is_empty():
			# (a spot round the corner can be a long way round: then follow the players instead)
			var pth := _nav_path(from, _cand_best["p"])
			if pth.size() >= 2 and LichPlan._route_len_s(pth) <= 30.0:
				_set_goal(_cand_best["p"], pth)
				roam_t = randf_range(LC.ROAM_PICK.x, LC.ROAM_PICK.y)
				_cands.clear()
				return
			_sstage = 1
			return
		_cands.clear()
		_sstage = 0
		# nowhere in sight of them (tunnels, mazes): follow along the way to them, keeping its distance
		# --- lich (INTEGRATOR): far off (the foundry's spawn points are 60-90 m out) the bounded path
		# query (60 m) can't reach them and it hung about for 35 s: fly a 35 m hop their way instead
		# (and when the way to them is too long for that query too: a shorter hop next time)
		var to_f := flat(focus.global_position - e.global_position)
		var hop := to_f.length() >= 45.0 or _hop_next
		var tgt := e.global_position + to_f.normalized() * (35.0 if not _hop_next else 20.0) if hop else focus.global_position
		var pf := _nav_path(from, nav_closest(Vector3(tgt.x, floor_y, tgt.z)))
		_hop_next = pf.size() < 2 and not _hop_next
		# --- /lich
		var keep := (LC.STANDOFF_TIGHT[0] + 2.0) if _tight() else LC.STANDOFF[0]
		var l := LichPlan._route_len_s(pf)
		if pf.size() >= 2 and l > keep + 1.5 and flat(focus.global_position + _player_vel(focus) * 1.5 - e.global_position).length() > keep:
			var dl := minf(l - keep, 20.0)
			var g := LichPlan._route_at_s(pf, dl)
			if not _is_bad(g):
				var cut := PackedVector3Array()
				var acc_l := 0.0
				cut.append(pf[0])
				for i in range(1, pf.size()):
					var seg := flat(pf[i] - pf[i - 1]).length()
					if acc_l + seg >= dl:
						break
					acc_l += seg
					cut.append(pf[i])
				cut.append(g)
				_set_goal(g, cut)
				roam_t = randf_range(1.5, 2.5)
				return
		roam_t = 0.5


var _hop_next := false   # --- lich (INTEGRATOR)


## A flight route over the navmesh: the smart one (players' builds baked in) if it's there.
func _nav_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var pth := nav_query(from, to, 2, 60.0)
	if pth.size() < 2:
		pth = nav_query(from, to, 1, 60.0)
	return pth


## One bounded path query (searches at most this far / this many polygons, so a
## long route over a big level can't stall the frame).
var _qp: NavigationPathQueryParameters3D = null
var _qr: NavigationPathQueryResult3D = null


func nav_query(from: Vector3, to: Vector3, layers: int, max_dist: float) -> PackedVector3Array:
	if _qp == null:
		_qp = NavigationPathQueryParameters3D.new()
		_qr = NavigationPathQueryResult3D.new()
		_qp.path_search_max_polygons = 1500
	_qp.map = nav_map()
	_qp.start_position = from
	_qp.target_position = to
	_qp.navigation_layers = layers
	_qp.path_search_max_distance = max_dist
	NavigationServer3D.query_path(_qp, _qr)
	return _qr.path


func _floor_at(p: Vector3) -> float:
	var h := _ray(Vector3(p.x, p.y + 1.0, p.z), Vector3(p.x, p.y - 4.0, p.z))
	if h.is_empty():
		return INF
	# --- slaughter: never down into the corpse pit (its goals are on the walkways at y 0)
	if Game.map_id == "slaughterhouse":
		return maxf((h.position as Vector3).y, 0.0)
	# --- /slaughter
	return (h.position as Vector3).y


func _roof_at(p: Vector3, fl: float, from_y: float = INF) -> float:
	var from := Vector3(p.x, fl + 0.6 if from_y == INF else from_y, p.z)
	var h := _ray(from, from + Vector3.UP * 12.0)
	var solid: float = (h.position as Vector3).y if not h.is_empty() else INF
	return minf(solid, _visual_roof(p, fl))


func _is_bad(p: Vector3) -> bool:
	var c := now()
	for b in goal_bad:
		if c < float(b[1]) and flat((b[0] as Vector3) - p).length() < 3.0:
			return true
	return false


func _set_goal(p: Vector3, pth: PackedVector3Array) -> void:
	goal = p
	path = PackedVector3Array()
	path_i = 0
	if pth.size() >= 2:
		path = pth
		path_i = 1
	else:
		path = PackedVector3Array([p])
		path_i = 0
	stuck_ref = e.global_position
	stuck_t = 0.0


# ---------------------------------------------------------------- moving

func _move(delta: float, c: float) -> void:
	var pos := e.global_position
	var want := Vector3.ZERO
	var speed_cap := LC.SPRINT
	match state:
		"roam":
			want = _roam_vel(delta, c)
		"dodge":
			var u := clampf(st_t / st_dur, 0.0, 1.0)
			# --- lich (INTEGRATOR): it leaves the dodge still sliding (30 % of the push) instead of
			# stopping dead, which made the half second after a dodge as easy to hit as a summon (T6);
			# the same distance in the 0.35 s: 1.304 x (0.3 + 0.7 x 2/3) = 1
			hv = dodge_dir * (dodge_dist / LC.DODGE_TIME) * 1.304 * (0.3 + 0.7 * (1.0 - u * u))
			# --- /lich
	# height: probes here and ahead (2 rays a frame on average)
	_heights(pos)
	var band := _band()
	target_h_t -= delta
	if target_h_t <= 0.0:
		target_h_t = randf_range(3.0, 5.0)
		target_h = randf_range(band[0], band[1])
	var top_now := LC.HEIGHT - stoop * LC.STOOP_DROP
	var y_min := floor_y + LC.FLOOR_MIN
	var y_max := minf(floor_y + band[1], roof_y - LC.ROOF_MARGIN - top_now)
	var hgoal := target_h
	if flee:
		hgoal = band[1]
	var yg := clampf(floor_y + hgoal, y_min, maxf(y_max, y_min))
	# a lower roof ahead: get down first (slow down if it can't descend in time)
	for ar in [ahead_roof, ahead_roof2]:
		var ym: float = ar[0] - LC.ROOF_MARGIN - (LC.HEIGHT - LC.STOOP_DROP * stoop_goal)
		if ym < yg:
			yg = maxf(ym, y_min)
			var need := pos.y - ym
			if need > 0.02 and state == "roam":
				var tt := need / LC.CLIMB + 0.4     # (the last few cm come slower)
				speed_cap = minf(speed_cap, maxf(float(ar[1]) - 1.2, 0.0) / maxf(tt, 0.05))
	# --- lich (FIXER): the visual roofs (the mine's timber caps, the foundry's pipes) checked every frame
	# along its flight, without rays: the ahead probes follow the path's next corner and missed a tunnel
	# mouth it reached at a sprint from the mine's chamber (hood 1 m into the caps, T7)
	if state == "roam" and hv.length() > 0.2 and (Game.map_id == "mine" or Game.map_id == "foundry" or Game.map_id == "slaughterhouse"):   # --- slaughter
		var hd := hv.normalized()
		for dd in [0.8, 1.6, 2.6, 3.8]:
			var vr := _visual_roof(pos + hd * dd, floor_y)
			var ymv: float = vr - LC.ROOF_MARGIN - (LC.HEIGHT - LC.STOOP_DROP)
			if ymv < yg:
				yg = maxf(ymv - 0.05, y_min)
				stoop_goal = 1.0
			if ymv < pos.y - 0.04:      # (still above the line it must be under by then: slow down)
				var needv := pos.y - ymv
				var ttv := maxf(needv, 0.0) / LC.CLIMB + 0.25
				speed_cap = minf(speed_cap, maxf(dd - 0.7, 0.0) / ttv)
				break
	# --- /lich
	stoop = move_toward(stoop, stoop_goal, delta * 2.5)
	if state == "dodge":
		yg = clampf(pos.y + dodge_dy, y_min, maxf(y_max, y_min))
	if is_still() or state == "brake" or state == "enter" or state == "relocate" or state == "dying":
		if is_still():
			vy = 0.0
		else:
			vy = clampf((yg - pos.y) * 2.0, -LC.CLIMB, LC.CLIMB) if state != "enter" else 0.0
	else:
		var vmax := LC.CLIMB * (1.6 if state == "dodge" else 1.0)
		vy = clampf((yg - pos.y) * 2.5, -vmax, vmax)
	if state == "enter" and st_t > LC.ENTER_LEN * 0.7:
		vy = clampf((yg - pos.y) * 2.0, -LC.CLIMB, LC.CLIMB)
	# horizontal
	if state == "roam":
		if want.length() > speed_cap:
			want = want.normalized() * speed_cap
		hv = hv.move_toward(want, LC.ACCEL * (1.8 if flee else 1.0) * delta)
	elif state == "brake":
		hv = hv.move_toward(Vector3.ZERO, maxf(LC.ACCEL, hv.length() / maxf(LC.BRAKE_MAX - st_t, 0.05) * 1.2) * delta)
	elif state != "dodge":
		hv = Vector3.ZERO
	if shove.length() > 0.01:
		hv += shove
		shove = Vector3.ZERO
	e.velocity = hv + Vector3.UP * vy
	if is_still() or (state == "brake" and hv.length() < 0.05) or state == "enter":
		e.velocity.x = 0.0
		e.velocity.z = 0.0
	# --- lich (FIXER): perfectly still means not even the slide's depenetration (it crept 2 cm in a
	# mine summon, 0.09 m/s)
	if is_still():
		e.velocity = Vector3.ZERO
	else:
		e.move_and_slide()
	# --- /lich
	var v := e.velocity
	if state != "dodge":
		hv = flat(v)
	acc = acc.lerp((v - _prev_v) / maxf(delta, 0.001), minf(1.0, delta * 8.0))
	_prev_v = v
	# facing: its focus within 25 m, else where it flies; while summoning the spots' centre
	var look_p := Vector3.INF
	if state == "summon" and not _ev_spots.is_empty():
		look_p = _ev_focus
	elif focus != null and is_instance_valid(focus) and flat(focus.global_position - pos).length() < 25.0:
		look_p = focus.global_position
	if look_p != Vector3.INF:
		var d := flat(look_p - pos)
		if d.length() > 0.1:
			yaw_goal = atan2(-d.x, -d.z)
	elif hv.length() > 0.3:
		yaw_goal = atan2(-hv.x, -hv.z)
	e.rotation.y = rotate_toward(e.rotation.y, yaw_goal, 3.0 * delta)
	e.rotation.y = wrapf(e.rotation.y, -PI, PI)


func _heights(pos: Vector3) -> void:
	_probe_i = (_probe_i + 1) % 3
	if _probe_i == 0:
		var ch := pos + Vector3.UP * LC.CHEST_Y
		var fh := _ray(ch, ch + Vector3.DOWN * 12.0)
		if not fh.is_empty() and (fh.position as Vector3).y < pos.y + 0.6:
			floor_y = (fh.position as Vector3).y
			# --- slaughter: over the pit the floor is the walkway level, not the pile
			if Game.map_id == "slaughterhouse":
				floor_y = maxf(floor_y, 0.0)
			# --- /slaughter
		roof_y = _roof_at(pos, floor_y, ch.y)
		var low: bool = roof_y - floor_y - LC.ROOF_MARGIN - LC.HEIGHT < _band()[0]
		stoop_goal = 1.0 if low else 0.0
	else:
		var dir := hv.normalized() if hv.length() > 0.3 else Vector3.ZERO
		if state == "roam" and path_i < path.size():
			var dc := flat(path[path_i] - pos)
			if dc.length() > 0.3:
				dir = dc.normalized()
		if dir == Vector3.ZERO:
			ahead_roof = [INF, INF]
			ahead_roof2 = [INF, INF]
			return
		var dist := 2.0 if _probe_i == 1 else 4.2
		var p := pos + dir * dist
		# (the floor there: assume level unless it's within reach below)
		var fl2 := floor_y
		var r := _roof_at(Vector3(p.x, pos.y, p.z), fl2, pos.y + LC.CHEST_Y)
		# a ray from below the roof can start above a low lintel: also look across at top height
		var top := pos + Vector3.UP * (LC.HEIGHT - stoop * LC.STOOP_DROP + 0.1)
		var h := _ray(top, top + dir * (dist + 0.5))
		if not h.is_empty():
			r = minf(r, pos.y + LC.HEIGHT - stoop * LC.STOOP_DROP - 0.05)
		if _probe_i == 1:
			ahead_roof = [r, dist]
		else:
			ahead_roof2 = [r, dist]
		if r - fl2 - LC.ROOF_MARGIN - LC.HEIGHT < _band()[0]:
			stoop_goal = 1.0


func _roam_vel(delta: float, c: float) -> Vector3:
	var pos := e.global_position
	var want := Vector3.ZERO
	var players := Net.alive_players()
	if dbg_still:
		return Vector3.ZERO
	# nav guard (twice a second): it must stay over the walkable map
	nav_t -= delta
	if nav_t <= 0.0:
		nav_t = 0.5
		var np := nav_closest(Vector3(pos.x, floor_y, pos.z))
		var ed := _edge() - 4.0
		if flat(np - pos).length() > 2.5 or absf(pos.x) > ed or absf(pos.z) > ed:
			nav_back = np
		else:
			nav_back = Vector3.INF
	if nav_back != Vector3.INF:
		var d := flat(nav_back - pos)
		if d.length() > 0.5:
			if LOG >= 2 and Engine.get_physics_frames() % 6 == 0:
				print("LICHNAVBACK t=%.2f pos=(%.1f,%.1f) to=(%.1f,%.1f)" % [now(), pos.x, pos.z, nav_back.x, nav_back.z])
			return d.normalized() * LC.CRUISE
		nav_back = Vector3.INF
	if flee:
		var away := Vector3.ZERO
		for p in players:
			var pp: Vector3 = (p as Node3D).global_position + _player_vel(p) * 0.5
			var d := flat(pos - pp)
			if d.length() < LC.MIN_PLAYER_DIST + 2.0:
				away += d.normalized() / maxf(d.length(), 0.5)
		if away.length() > 0.01:
			# away over the navmesh (in a tunnel: along it), else to the side; a ray each
			# way says which are open (re-checked every 3rd frame)
			var best := _flee_dir
			if Engine.get_physics_frames() % 3 == 0 or best == Vector3.ZERO:
				var bs := -1e9
				var ch := pos + Vector3.UP * 1.0
				for ang in [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0]:
					# --- lich (PERF): gain can't beat 4 cos(ang) (the snap only takes from it): a direction
					# that couldn't win needs no navmesh snap (~0.3 ms each, 7 every 3rd frame)
					if 4.0 * cos(deg_to_rad(ang)) <= bs:
						continue
					# --- /lich
					var d2 := away.normalized().rotated(Vector3.UP, deg_to_rad(ang))
					var tp := pos + d2 * 4.0
					var np := nav_closest(Vector3(tp.x, floor_y, tp.z))
					var gain := flat(np - pos).dot(away.normalized()) - flat(np - tp).length() * 1.5
					if gain <= bs:
						continue
					var h := _ray(ch, ch + d2 * 3.0)
					if not h.is_empty():
						gain -= (3.0 - ch.distance_to(h.position)) * 2.0
					if gain > bs:
						bs = gain
						best = d2 * 4.0
				_flee_dir = best
			want = (best.normalized() if best.length() > 0.3 else away.normalized()) * LC.SPRINT
			if LOG >= 2 and Engine.get_physics_frames() % 6 == 0:
				print("LICHFLEE t=%.2f pos=(%.1f,%.1f) want=(%.1f,%.1f) away=(%.1f,%.1f) best=%.1f" % [now(), pos.x, pos.z, want.x, want.z, away.x, away.z, best.length()])
	elif path_i < path.size():
		var corner := path[path_i]
		var d := flat(corner - pos)
		if d.length() < 0.8 and path_i < path.size() - 1:
			path_i += 1
			corner = path[path_i]
			d = flat(corner - pos)
		var left := d.length()
		for k in range(path_i, path.size() - 1):
			left += flat(path[k + 1] - path[k]).length()
		if path_i == path.size() - 1 and d.length() < 0.5:
			path_i = path.size()
		else:
			var sp := LC.SPRINT if left > 15.0 else LC.CRUISE
			sp = minf(sp, maxf(left, 0.3) * 1.5)
			want = d.normalized() * sp
		# stuck: no progress while it wants to move
		stuck_t += delta
		if stuck_t >= 1.0:
			if flat(pos - stuck_ref).length() < 0.3 and want.length() > 0.5:
				goal_bad.append([goal, c + 10.0])
				path = PackedVector3Array()
				path_i = 0
				roam_t = 0.0
			stuck_t = 0.0
			stuck_ref = pos
	# the weave: side to side across the line to its focus
	if not flee:
		_flee_dir = Vector3.ZERO
	if focus != null and is_instance_valid(focus) and not flee:
		weave_ph += delta * TAU / weave_per
		if weave_ph > TAU:
			weave_ph -= TAU
			weave_per = randf_range(LC.WEAVE_PERIOD.x, LC.WEAVE_PERIOD.y)
		var to := flat(focus.global_position - pos)
		if to.length() > 0.5:
			var side := to.normalized().cross(Vector3.UP)
			want += side * LC.WEAVE_AMP * (TAU / weave_per) * cos(weave_ph)
	return want


# ---------------------------------------------------------------- dodge

func _dodge_ok(c: float) -> bool:
	if state != "roam" or dbg_still:
		return false
	if c - dodge_end_t < LC.DODGE_CD or c < rest_until:
		return false
	if (c >= next_summon - 0.75 and room() > 0) or force_summon:
		return false
	return true


func _note_dodge_end(c: float) -> void:
	var recent := 0
	var keep: Array = []
	for t in dodge_starts:
		if c - float(t) <= LC.DODGE_WINDOW + LC.DODGE_TIME:   # --- lich (INTEGRATOR): starts inside 4 s (c is the 3rd's end)
			keep.append(t)
			recent += 1
	dodge_starts = keep
	if recent >= LC.DODGE_BURST:
		rest_until = c + LC.DODGE_REST
		dodge_starts.clear()
		if LOG >= 1:
			print("LICHREST t=%.2f until=%.2f" % [c, rest_until])      # --- lich (FIXER)


func _try_dodge(threat_dir: Vector3, c: float) -> void:
	if not _dodge_ok(c):
		return
	var td := flat(threat_dir)
	if td.length() < 0.01:
		td = flat(e.global_position - (focus.global_position if focus != null and is_instance_valid(focus) else e.global_position + Vector3.FORWARD))
	if td.length() < 0.01:
		td = Vector3.FORWARD
	var side := td.normalized().cross(Vector3.UP).normalized()
	var free_l := _room_side(-side)
	var free_r := _room_side(side)
	# --- lich (FIXER): never toward a player within 6 m: a side whose end comes within
	# MIN_PLAYER_DIST of anyone (and closer than now) is shut
	for p in Net.alive_players():
		var pp := flat((p as Node3D).global_position)
		var now_d := flat(e.global_position).distance_to(pp)
		for sd in [-1.0, 1.0]:
			var end_d := flat(e.global_position + side * sd * LC.DODGE_DIST.y).distance_to(pp)
			if end_d < LC.MIN_PLAYER_DIST and end_d < now_d:
				if sd < 0.0:
					free_l = 0.0
				else:
					free_r = 0.0
	# --- /lich
	var dmin := LC.DODGE_DIST.x
	var dir := Vector3.ZERO
	var room_m := 0.0
	if free_l >= dmin and free_r >= dmin:
		if randf() < 0.5:
			dir = -side
			room_m = free_l
		else:
			dir = side
			room_m = free_r
	elif free_l >= dmin:
		dir = -side
		room_m = free_l
	elif free_r >= dmin:
		dir = side
		room_m = free_r
	else:
		return
	# never toward a player within 6 m, never off the navmesh
	var dist := minf(randf_range(LC.DODGE_DIST.x, LC.DODGE_DIST.y), room_m - 0.2)
	var end := e.global_position + dir * dist
	if flat(nav_closest(Vector3(end.x, floor_y, end.z)) - end).length() > 2.5:
		return
	dodge_dir = dir
	dodge_dist = dist
	dodge_dy = randf_range(-0.6, 0.6)
	dodge_starts.append(c)
	_dodge_missed = false
	_set_state("dodge", LC.DODGE_TIME)
	_emit("dodge", [dir])


## How far it can slide sideways (capsule cast at its height), up to 3.2 m.
func _room_side(dir: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.9
	q.shape = cap
	q.transform = Transform3D(Basis(), e.global_position + Vector3.UP * 1.06)
	q.motion = dir * 3.2
	q.collision_mask = MASK
	q.exclude = [e.get_rid()]
	rays_left -= 1
	var r := e.get_world_3d().direct_space_state.cast_motion(q)
	return 3.2 * float(r[0]) if r.size() > 0 else 0.0


## Net.shots_at_shades: every shot of every peer, hit or miss (host).
func on_shot(from: Vector3, ends: Array) -> void:
	if e.dead or e.puppet:
		return
	var c := now()
	var ch := chest()
	var near := false
	var dir := Vector3.ZERO
	for end in ends:
		var seg: Vector3 = (end as Vector3) - from
		var u := clampf((ch - from).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
		if (from + seg * u).distance_to(ch) < LC.SHOT_NEAR:
			near = true
			dir = seg.normalized()
			break
	var hit := _hit_frame == Engine.get_physics_frames() or _hit_frame == Engine.get_physics_frames() - 1
	if dbg_shooter_log:
		print("LICHSHOT t=%.2f state=%s hit=%d near=%d" % [c, state, 1 if hit else 0, 1 if near else 0])
	if not near:
		return
	if (state == "dodge" or c - dodge_end_t < 0.6) and not hit and not _dodge_missed:
		_dodge_missed = true
		if randf() < 0.12 and _can_laugh(c):
			laugh_queue_until = c + 1.0
			laugh_queue_var = randi() % 4
	if not hit and randf() < LC.DODGE_P_SHOT:
		_try_dodge(dir, c)


# ---------------------------------------------------------------- summon

func _start_summon(c: float) -> void:
	force_summon = false
	var n := mini(_prep_n, maxi(room(), 0)) if _prepared and _prep_n > 0 else _summon_n()
	_prepared = false
	if n <= 0:
		_set_state("roam", 0.0)
		next_summon = c + 0.5
		return
	spots = plan.take_spots(n) if plan != null else []
	n = spots.size()
	if n == 0:
		# --- lich (INTEGRATOR): no rise spot fits (it is too far from its target, over 35 m): it used
		# to brake again every second and never got anywhere (a stall in a wave-7 mine bot game). Now
		# it roams for 2.5 s (a new hover spot near its target at once) before it tries again.
		_set_state("roam", 0.0)
		var tg: Node3D = plan.focus_target() if plan != null else null
		var tdist := flat(tg.global_position - e.global_position).length() if tg != null else -1.0
		next_summon = c + maxf(2.5, (tdist - 40.0) / LC.CRUISE)   # (no braking all the way in)
		roam_t = 0.0
		if LOG >= 1:
			print("LICHNOSPOTS t=%.2f target_dist=%.1f pos=(%.1f,%.1f,%.1f) target=%s" % [c, tdist, e.global_position.x, e.global_position.y, e.global_position.z, ("(%.1f,%.1f,%.1f)" % [tg.global_position.x, tg.global_position.y, tg.global_position.z]) if tg != null else "none"])   # --- lich (FIXER): positions, to trace a far drift
		# --- /lich
		return
	summon_start = c
	next_summon = c + (dbg_period if dbg_period > 0.0 else LC.SUMMON_PERIOD)
	rise_times = PackedFloat32Array()
	for i in n:
		rise_times.append(LC.RISE_FIRST + (LC.RISE_LAST - LC.RISE_FIRST) * (float(i) / float(maxi(n - 1, 1)) if n > 1 else 0.0))
	if n == 1:
		rise_times[0] = LC.PUMP_PEAKS[1]
	# --- lich (FIXER): intercepts on the newest prediction; none rising within 5 m of where a player will be
	if plan != null and plan.has_method("refresh_spots"):
		spots = plan.refresh_spots(spots, rise_times)
	# --- /lich
	rise_done = 0
	var sp := PackedVector3Array()
	var cen := Vector3.ZERO
	for s in spots:
		sp.append(s["pos"])
		cen += s["pos"]
	cen /= float(n)
	var tv = spots[0].get("target")      # --- lich (FIXER): untyped first (it may have been freed)
	if is_instance_valid(tv):
		focus = tv
	if LOG >= 1:
		var parts: Array = []
		for s in spots:
			parts.append("(%.1f,%.1f,%s)" % [s["pos"].x, s["pos"].z, s["role"]])
		print("LICHSUMMON t=%.2f n=%d target=%d alive=%d spots=[%s]" % [c, n, int(spots[0].get("pid", 0)), lessers.size(), ",".join(parts)])
	_set_state("summon", LC.SUMMON_LEN)
	_emit("summon", [sp, rise_times, cen])


func _summon_tick(c: float) -> void:
	while rise_done < rise_times.size() and st_t >= rise_times[rise_done]:
		_raise(spots[rise_done])
		rise_done += 1
	if st_t >= st_dur:
		# (a rise that a long frame skipped still happens)
		while rise_done < rise_times.size():
			_raise(spots[rise_done])
			rise_done += 1
		_set_state("roam", 0.0)
		roam_t = 0.0
		on_event("summon_end", [])
		if randf() < 0.35 and _can_laugh(c, true):
			_want_laugh(randi() % 4)
		# --- lich (FIXER): no laugh: it points its dead at the spot where they'll cut the player off
		elif not spots.is_empty():
			var pt: Vector3 = spots[0]["pos"]
			for s in spots:
				if s["role"] == "intercept" or s["role"] == "cutoff":
					pt = s["pos"]
					break
			point_cd = 0.0
			point(pt + Vector3.UP * 0.5)
		# --- /lich


func _raise(s: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var E: Script = e.get_script()
	var z = E.new()
	var w: int = maxi(Game.waves.wave if Game.waves else 1, 1)
	if "lesser" in z:
		z.setup("lesser", w)
	else:
		z.setup("walker", w)
		z.max_hp *= LC.LESSER_HP
		z.hp = z.max_hp
	z.set("lich_owner", e)
	Game.world.add_child(z)
	var pos: Vector3 = s["pos"]
	# --- lich (FIXER): the last check (a player turned toward the spot after it was picked): none
	# breaks the ground within 5 m of anyone: pushed out along the navmesh (no rays)
	for pl in Net.alive_players():
		var dpl := flat(pos - (pl as Node3D).global_position)
		if dpl.length() < 5.0:
			var away := dpl.normalized() if dpl.length() > 0.1 else Vector3.FORWARD
			var np := nav_closest((pl as Node3D).global_position + away * 6.0)
			if flat(np - (pl as Node3D).global_position).length() > dpl.length():
				if LOG >= 1:
					print("LICHRISEPUSH t=%.2f from=(%.1f,%.1f) to=(%.1f,%.1f) d=%.1f" % [now(), pos.x, pos.z, np.x, np.z, dpl.length()])
				pos = np
	# --- /lich
	z.global_position = pos
	z.set("lich_role", s["role"])
	z.set_meta("lich_pid", int(s.get("pid", 0)))
	if now() - _born_t > LC.LESSER_LATE_AFTER:
		z.set_meta("lich_late", true)      # --- lich (FIXER): no farming (enemy.gd pays LESSER_LATE_KILL, no hit points)
	# --- lich (FIXER): registered, counted and bound before anything that can fail (a target freed
	# mid-summon, e.g. a client leaving, used to abort here and leave an unsynced, uncounted orphan)
	Net.register_enemy(z)
	z.died.connect(_on_lesser_died.bind(z))
	lessers.append(z)
	var tv = s.get("target")
	var tg: Node3D = tv if is_instance_valid(tv) else null
	# --- /lich
	if tg != null:
		var d := flat(tg.global_position - pos)
		if d.length() > 0.1:
			z.rotation.y = atan2(-d.x, -d.z)      # (zombies face -Z)
		z._target_node = tg
		z._target_t = 1.2      # --- lich (FIXER): was 5 s: re-checked soon (a downed host player stays "not dead")
	if plan != null:
		plan.assign(z, s)
	_raise_us += Time.get_ticks_usec() - t0     # (spawns are timed apart from the brain: LICHPROF leaves them out)
	if Game.hitch_on:
		Game.pa("spawn", Time.get_ticks_usec() - t0)
	if LOG >= 1:
		print("LICHRAISE t=%.2f id=%d role=%s alive=%d ms=%.2f x=%.2f z=%.2f" % [now(), z.net_id, s["role"], lessers.size(), (Time.get_ticks_usec() - t0) / 1000.0, pos.x, pos.z])


func _on_lesser_died(_en: Node, z: Node) -> void:
	lessers.erase(z)
	if LOG >= 1:
		print("LICHLOST t=%.2f id=%d alive=%d" % [now(), z.net_id, lessers.size()])


# ---------------------------------------------------------------- laugh

func _can_laugh(c: float, after_summon: bool = false) -> bool:
	if not (state == "roam" or after_summon):
		return false
	if c - laugh_end < LC.LAUGH_CD:
		return false
	if next_summon - c < LC.LAUGH_NOT_BEFORE_SUMMON and room() > 0:
		return false
	return true


func _want_laugh(v: int, forced: bool = false) -> void:
	if state != "roam":
		return
	if not forced and not _can_laugh(now()):
		return
	laugh_var = clampi(v, 0, 3)
	pending = "laugh"
	_set_state("brake", LC.BRAKE_MAX)


func _start_laugh(c: float) -> void:
	_set_state("laugh", LC.LAUGH_LEN[laugh_var])
	last_laugh_t = c
	_emit("laugh", [laugh_var, float(LC.LAUGH_LEN[laugh_var])])


## A lesser landed a hit on a player (host).
func on_minion_hit(_z: Node) -> void:
	# --- lich (FIXER): no gloat over a hit on a player already down (take_damage did nothing; the
	# player going down has its own 90 % laugh in _senses)
	var tp = _z.get("_target_node") if _z != null else null
	if is_instance_valid(tp) and (tp.get("downed") == true or (tp != Game.player and tp.get("dead") == true)):
		return
	# --- /lich
	# --- lich (INTEGRATOR): at most one such gloat per 20 s: with the dead mauling a player it
	# otherwise laughed every 8 s (33 laughs in a 5-minute wave-7 bot game; the aim is 2-4 a minute)
	if now() - _minion_laugh_t < 20.0:
		return
	if randf() < 0.15 and _can_laugh(now()):
		_minion_laugh_t = now()
		_want_laugh(randi() % 4)
var _minion_laugh_t := -100.0
# --- /lich


## Debug: "summon" | "laugh" now, through the same states (cooldowns skipped).
func force(kind: String) -> void:
	if e.puppet or e.dead:
		return
	if kind == "summon":
		if room() > 0:
			force_summon = true
			if plan != null:
				_prep_n = _summon_n()
				plan.prepare_summon(_prep_n)
				_prepared = true
	elif kind == "laugh":
		force_laugh = true


# ---------------------------------------------------------------- relocate

func _relocate_jump() -> void:
	var players := Net.alive_players()
	var best := Vector3.INF
	var pts: Array = Game.waves.spawn_points if Game.waves else []
	var cands: Array = []
	for sp in pts:
		var near := 1e9
		for p in players:
			near = minf(near, (sp as Vector3).distance_to((p as Node3D).global_position))
		if near >= 15.0 and near <= 35.0:
			cands.append(sp)
	if not cands.is_empty():
		best = cands.pick_random()
	else:
		best = _reloc_nav_point(players)
	if best == Vector3.INF and not pts.is_empty():
		# --- lich (FIXER): none 15-35 m out (the foundry's are 60-90 m away): a navmesh point 15-35 m
		# from them (above), else the nearest spawn point past 15 m, not a random one
		var bd := 1e9
		for sp in pts:
			var near := 1e9
			for p in players:
				near = minf(near, (sp as Vector3).distance_to((p as Node3D).global_position))
			if near >= 15.0 and near < bd:
				bd = near
				best = sp
		if best == Vector3.INF:
			best = pts.pick_random()
		# --- /lich
	if best != Vector3.INF:
		e.global_position = nav_closest(best) + Vector3.UP * 0.1
		floor_y = e.global_position.y
	e.collision_layer = 0
	e.rising = 1.0
	path = PackedVector3Array()
	hv = Vector3.ZERO
	_set_state("enter", LC.ENTER_LEN)
	_emit("enter", [e.global_position])   # --- lich (FIXER): where it comes back, so clients' pillar is there
	if LOG >= 1:
		print("LICHRELOC t=%.2f to=(%.1f,%.1f)" % [now(), e.global_position.x, e.global_position.z])


## --- lich (FIXER): a navmesh point 15-35 m from the nearest player, in sight of none (it comes back
## in the dark), with 3 m of open air over it (40 tries at most; rays only, once per relocate)
func _reloc_nav_point(players: Array) -> Vector3:
	if players.is_empty():
		return Vector3.INF
	var fallback := Vector3.INF
	for k in 40:
		var q := NavigationServer3D.map_get_random_point(nav_map(), 1, false)
		var nearest := 1e9
		for p in players:
			nearest = minf(nearest, flat(q - (p as Node3D).global_position).length())
		if nearest < 15.0 or nearest > 35.0 or absf(q.x) > _edge() - 4.0 or absf(q.z) > _edge() - 4.0:
			continue
		if not Game.raycast(q + Vector3.UP * 0.3, q + Vector3.UP * 3.0, MASK, [e.get_rid()]).is_empty():
			continue
		if fallback == Vector3.INF:
			fallback = q
		var seen := false
		for p in players:
			if Game.raycast(q + Vector3.UP * 1.5, (p as Node3D).global_position + Vector3.UP * 1.5, MASK, [e.get_rid()]).is_empty():
				seen = true
				break
		if not seen:
			return q
	return fallback
# --- /lich


# ================================================================ damage

func _part(pos: Vector3) -> String:
	if model != null and model.has_method("hit_part"):
		return model.hit_part(pos)
	return Placeholder.part_of(e, pos)


func take_hit(dmg: float, pos: Vector3, dir: Vector3, force_v: float, source: String, explosive: bool, _saw: bool, pay: bool = true) -> Dictionary:
	var part := "chest" if explosive else _part(pos)
	var head := part == "skull"
	if e.puppet:
		react(part, pos, dir, force_v, explosive)
		return {"killed": false, "head": head}
	if (state == "enter" or state == "relocate" or state == "dying") and source != "debug":
		react(part, pos, dir, force_v * 0.3, explosive)
		return {"killed": false, "head": head}
	var mult := LC.CHEST_MULT
	match part:
		"skull":
			mult = LC.SKULL_MULT
		"arm_l", "arm_r":
			mult = LC.ARM_MULT
		"robe":
			mult = LC.ROBE_MULT
	if is_still():
		mult *= LC.STILL_MULT
	var final := dmg * mult
	var c := now()
	if source != "debug":
		var cap: float = e.max_hp * LC.BURST_FRAC
		var sum := 0.0
		var keep: Array = []
		for d in _dmg_log:
			if c - float(d[0]) < LC.BURST_WINDOW:
				keep.append(d)
				sum += float(d[1])
		_dmg_log = keep
		if sum + final > cap:
			var under := maxf(cap - sum, 0.0)
			final = under + (final - under) * LC.BURST_OVER_MULT
		_dmg_log.append([c, final])
	e.hp -= final
	_hit_frame = Engine.get_physics_frames()
	if LOG >= 1:
		print("LICHHIT t=%.2f part=%s dmg=%.1f final=%.1f hp=%.0f src=%s state=%s" % [c, part, dmg, final, e.hp, source, state])
	if explosive and not is_still():
		shove = flat(dir).normalized() * 3.9      # (decays at ACCEL: about a 1.5 m shove)
	react(part, pos, dir, force_v, explosive)
	Net.enemy_hit_fx(e, part, pos, dir, force_v, explosive, Net.killer_of(source))
	if pay and (source == "player" or source.begins_with("p")):
		Net.award(source, 10)
	if e.hp <= 0.0:
		_kill_awards(source)
		e._die(dir, force_v, part, pos, 0, Net.killer_of(source), head)
		return {"killed": true, "head": head}
	if randf() < LC.DODGE_P_SHOT:
		_try_dodge(dir, c)
	return {"killed": false, "head": head}


func _kill_awards(source: String) -> void:
	var killer := ""
	if source == "player" or source.begins_with("p"):
		killer = source
	elif source.begins_with("def:"):
		killer = source.substr(4)
	if killer == "p%d" % Net.my_id():
		killer = "player"
	var all: Array = ["player"]
	if Net.online:
		for pid in Net.peer_names:
			all.append("p%d" % pid)
	for s in all:
		Net.award(s, LC.KILL_POINTS if s == killer else LC.TEAM_POINTS)


# --- lich (INTEGRATOR): THE BRAZIER's fire (Enemy.burn_hit, a batch every 0.1 s): half damage to
# the chest through take_hit (burst cap, still x1.25, dodge roll, kill awards), no burning look
# (it already burns), the +10 hit award at most every 0.5 s like the flamer's own.
var _fire_pay_t := -10.0

func burn_hit(dmg: float, _pos: Vector3, dir: Vector3, source: String) -> Dictionary:
	if e.puppet:
		react("chest", chest(), dir, 1.0, false)
		return {"killed": false}
	var c := now()
	var pay := c - _fire_pay_t >= 0.5
	if pay:
		_fire_pay_t = c
	return take_hit(dmg * LC.FIRE_MULT, chest(), dir, 1.0, source, false, false, pay)
# --- /lich


## The visible reaction (every peer): flinch, flash, sparks, the hurt sound.
func react(part: String, pos: Vector3, dir: Vector3, force_v: float, _explosive: bool) -> void:
	if e.dead:
		return
	if _flinch_cd <= 0.0:
		_flinch_cd = LC.HURT_FLINCH_CD
		if model.has_method("flinch"):
			model.flinch(dir, clampf(force_v / 10.0, 0.15, 1.0), part)
	if model.has_method("flash"):
		model.flash()
	Fx.particles(pos, -dir, Color(0.35, 1.6, 0.4), 6, 2.5, 50.0, 0.4, 0.04, 0.5, true)
	if _hurt_cd <= 0.0:
		_hurt_cd = 0.35
		sfx(e, "hurt")


# ================================================================ death

func die(dir: Vector3, killer: int) -> void:
	if e.dead:
		return
	if not e.puppet:
		Net.enemy_died(e, dir, 1.0, "chest", chest(), 0, killer, false)
	e.dead = true
	e.remove_from_group("enemy")
	Game.kills += 1
	e.died.emit(e)
	if LOG >= 1:
		print("LICHDEATH t=%.2f killer=%d lessers=%d" % [now(), killer, lessers.size()])
	state = "dying"
	sfx(e, "death")
	if Game.hud:
		Game.hud.big_message("THE LICH IS DESTROYED", Color(0.45, 1.0, 0.4))
	# the model plays the death on its own in the world, then frees itself
	if model != null and is_instance_valid(model):
		var xf := model.global_transform
		model.get_parent().remove_child(model)
		Game.world.add_child(model)
		model.global_transform = xf
		if model.has_method("die"):
			model.die(dir)
		else:
			model.queue_free()
	# its dead die with it (host; clients get each lesser's death)
	if not e.puppet:
		for z in lessers:
			if is_instance_valid(z) and not z.dead:
				var d := randf_range(LC.COLLAPSE_DELAY.x, LC.COLLAPSE_DELAY.y)
				if z.has_method("collapse"):
					z.collapse(d)
				else:
					get_tree().create_timer(d).timeout.connect(z._die.bind(Vector3.DOWN, 0.5, "chest", z.global_position + Vector3.UP, 32, 0, false))   # (32 = Enemy.LESSER_UNBOUND; 16 is "burnt")
		lessers.clear()
	e.queue_free()


# ================================================================ events (every peer)

func on_event(kind: String, data: Array) -> void:
	if LOG >= 1 and e.puppet:
		print("LICHEV recv %s t=%.2f" % [kind, now()])
	match kind:
		"enter":
			# --- lich (FIXER): a re-entry after a relocate: the puppet jumps to where it comes back
			# (the RPC beats the next snapshot) and is untouchable until it has risen, like the host
			if e.puppet and data.size() > 0 and data[0] is Vector3:
				e.global_position = data[0]
				e.net_pos = data[0]
				e.net_vel = Vector3.ZERO
				e.rising = 1.0
				e.collision_layer = 0
			# --- /lich
			if model.has_method("burst"):
				model.burst("enter")
			sfx(e, "enter")
			if e.puppet:
				state = "enter"
				st_t = 0.0
				st_dur = LC.ENTER_LEN
		"summon":
			_ev_spots = data[0] if data.size() > 0 else PackedVector3Array()
			_ev_times = data[1] if data.size() > 1 else PackedFloat32Array()
			_ev_focus = data[2] if data.size() > 2 else e.global_position
			stream_done = 0
			for i in _ev_spots.size():
				call_static(RISEFX_PATH, "precrack", [_ev_spots[i], float(_ev_times[i]) if i < _ev_times.size() else 1.0])
			sfx(e, "summon")
			if e.puppet:
				state = "summon"
				st_t = 0.0
				st_dur = LC.SUMMON_LEN
		"summon_end":
			if model.has_method("burst"):
				model.burst("summon_end")
		"laugh":
			laugh_var = int(data[0]) if data.size() > 0 else 0
			sfx(e, "laugh", [laugh_var])
			if e.puppet:
				state = "laugh"
				st_t = 0.0
				st_dur = float(data[1]) if data.size() > 1 else LC.LAUGH_LEN[laugh_var]
		"dodge":
			dodge_dir = data[0] if data.size() > 0 else Vector3.RIGHT
			if model.has_method("burst"):
				model.burst("dodge")
			sfx(e, "dodge")
			if e.puppet:
				state = "dodge"
				st_t = 0.0
				st_dur = LC.DODGE_TIME
		"point":
			point_at = data[0] if data.size() > 0 else Vector3.INF
			point_t = 0.5
		"relocate":
			e.collision_layer = 0      # --- lich (FIXER): untouchable while it fades (host ignores hits then)
			if model.has_method("burst"):
				model.burst("enter")
			if e.puppet:
				state = "relocate"
				st_t = 0.0
				st_dur = RELOCATE_LEN


## The planner wants it to point at a spot (host).
func point(p: Vector3) -> void:
	if state != "roam" or point_cd > 0.0:
		return
	point_cd = 3.0
	_emit("point", [p])


# ================================================================ puppet

## --- lich (FIXER): the snapshot flags: the state code (bits 0-2) and bit 3 "stooped", so clients
## stoop under the same low roofs as the host (they drew it upright 0.25 m into the mine's timbers)
func flags_out() -> int:
	return int(STATE_CODE.get(state, 0)) | (8 if stoop > 0.5 else 0)


var _net_stoop := 0.0


func net_flags(f: int) -> void:
	_net_stoop = 1.0 if f & 8 else 0.0
	# --- /lich
	var s: String = CODE_STATE[f & 7]
	if s != state and s != "dying":
		if _flag_state != s:
			_flag_state = s
			_flag_t = 0.0
	else:
		_flag_state = ""


func puppet_tick(delta: float) -> void:
	st_t += delta
	_flinch_cd -= delta
	_hurt_cd -= delta
	point_t -= delta
	if state == "dying":
		return
	# a lost or late event: the snapshot's state code wins after 0.3 s
	if _flag_state != "":
		_flag_t += delta
		if _flag_t > 0.3:
			state = _flag_state
			st_t = 0.0
			st_dur = {"summon": LC.SUMMON_LEN, "laugh": LC.LAUGH_LEN[laugh_var], "dodge": LC.DODGE_TIME, "enter": LC.ENTER_LEN, "brake": LC.BRAKE_MAX, "relocate": RELOCATE_LEN}.get(state, 0.0)
			_flag_state = ""
	if state != "roam" and st_dur > 0.0 and st_t > st_dur + 0.5:
		state = "roam"
	if state == "enter":
		e.rising = maxf(0.0, 1.0 - st_t / LC.ENTER_LEN)
		if e.rising < 0.45:
			e.collision_layer = Game.L_ENEMY
	elif e.collision_layer == 0 and state != "relocate":
		e.collision_layer = Game.L_ENEMY
		e.rising = 0.0
	var ahead := clampf(float(Time.get_ticks_msec() - e._net_ms) / 1000.0, 0.0, 0.15)
	var tgt: Vector3 = e.net_pos + e.net_vel * ahead
	var to := tgt - e.global_position
	if to.length() > 6.0:
		e.global_position = tgt
	else:
		e.global_position += to * minf(1.0, delta * (20.0 if state == "dodge" else 12.0))
	e.rotation.y = lerp_angle(e.rotation.y, e.net_yaw, minf(1.0, delta * 10.0))
	hv = flat(e.net_vel)
	acc = acc.lerp((e.net_vel - _prev_v) / maxf(delta, 0.001), minf(1.0, delta * 4.0))
	_prev_v = e.net_vel
	stoop = move_toward(stoop, _net_stoop, delta * 2.5)   # --- lich (FIXER): the host's stoop (flag bit 3)
	_animate(delta)
	call_static(SFX_PATH, "aura_tick", [e, delta])
	if LOG >= 2:
		_pos_log_t -= delta
		if _pos_log_t <= 0.0:
			_pos_log_t = 0.1
			var p := e.global_position
			print("LICHPOS t=%.2f %.2f %.2f %.2f %s u=%.3f client stoop=%.2f vis=%d layer=%d" % [now(), p.x, p.y, p.z, state, Time.get_unix_time_from_system(), stoop, 1 if model.visible else 0, e.collision_layer])


# ================================================================ animation (every peer)

func _animate(delta: float) -> void:
	# summon timeline visuals: wisps from its hands 0.35 s before each rise
	if state == "summon":
		while stream_done < _ev_times.size() and st_t >= float(_ev_times[stream_done]) - 0.35:
			if model.has_method("cast_stream") and stream_done < _ev_spots.size():
				model.cast_stream(_ev_spots[stream_done], 0.35)
			stream_done += 1
	var aura_goal := 0.25 if is_still() else 1.0      # --- lich (FIXER): was 0.4: its aura visibly drops
	if state == "enter":
		aura_goal = clampf(st_t / LC.ENTER_LEN, 0.0, 1.0)
	elif state == "relocate":
		aura_goal = 1.0 - clampf(st_t / RELOCATE_LEN, 0.0, 1.0)
	aura = move_toward(aura, aura_goal, delta * 4.0)
	var cam := get_viewport().get_camera_3d()
	var far := cam != null and cam.global_position.distance_to(e.global_position) > 35.0
	if far != _far:
		_far = far
		if model.has_method("set_far"):
			model.set_far(far)
	var look := Vector3.INF
	if focus != null and is_instance_valid(focus):
		look = focus.global_position + Vector3.UP * 1.6
	elif cam != null:
		look = cam.global_position
	var st := {"state": state, "t": st_t, "dur": st_dur, "vel": e.velocity if not e.puppet else e.net_vel, "acc": acc,
		"look": look, "point": point_at if point_t > 0.0 else Vector3.INF, "point_t": maxf(point_t, 0.0),
		"dodge_dir": dodge_dir, "laugh_var": laugh_var, "stoop": stoop, "aura": aura, "far": _far}
	if model.has_method("animate"):
		var ta := Time.get_ticks_usec() if PROF else 0
		model.animate(delta, st)
		if PROF:
			_model_us += Time.get_ticks_usec() - ta
	# the head's collision sphere rides on the skull
	if head_shape != null and model.has_method("skull_world"):
		var sw: Vector3 = model.skull_world()
		head_shape.position = e.to_local(sw)
	# --- lich (FIXER): hidden only at the very end of the relocate fade; it was never shown again
	if model is Node3D:
		model.visible = not (state == "relocate" and st_t >= RELOCATE_LEN * 0.95)


# ================================================================ debug

## --lichclip: overlap with the world, gap from its top to the roof (solid or
## visual), distance to the nearest navmesh point, inside the map edge, hem height.
func clip_report() -> String:
	var pos := e.global_position
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.37
	cap.height = LC.HEIGHT - stoop * LC.STOOP_DROP - 0.14
	q.shape = cap
	q.transform = Transform3D(Basis(), pos + Vector3.UP * (0.12 + cap.height * 0.5))
	q.collision_mask = MASK
	q.exclude = [e.get_rid()]
	var ss := e.get_world_3d().direct_space_state
	var overlap := not ss.intersect_shape(q, 1).is_empty()
	var what := ""
	if overlap:
		var ri := ss.get_rest_info(q)
		if not ri.is_empty():
			var cp: Vector3 = ri["point"]
			var co = instance_from_id(ri["collider_id"])
			what = " hit=%s at=(%.2f,%.2f,%.2f) rel_y=%.2f" % [str(co.name) if co != null else "?", cp.x, cp.y, cp.z, cp.y - pos.y]
	var fl := Game.raycast(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 12.0, MASK, [e.get_rid()])
	var fy: float = (fl.position as Vector3).y if not fl.is_empty() else pos.y - 0.5
	var top := pos.y + LC.HEIGHT - stoop * LC.STOOP_DROP
	var up := Game.raycast(pos + Vector3.UP * 1.0, pos + Vector3.UP * 14.0, MASK, [e.get_rid()])
	var roof: float = (up.position as Vector3).y if not up.is_empty() else INF
	roof = minf(roof, _visual_roof(pos, fy))
	var gap := roof - top
	var nd := flat(nav_closest(Vector3(pos.x, fy, pos.z)) - pos).length()
	var ed := _edge()
	var inside := absf(pos.x) < ed and absf(pos.z) < ed
	return "LICHCLIP t=%.2f overlap=%d top_gap=%.2f nav_d=%.2f inside=%d h=%.2f state=%s pos=(%.1f,%.1f,%.1f) stoop=%.2f" % [now(), 1 if overlap else 0, minf(gap, 99.0), nd, 1 if inside else 0, pos.y - fy, state, pos.x, pos.y, pos.z, stoop] + what


# ================================================================ placeholder model

## Stands in for lich_model.gd while it's missing or broken: a green-lit robe
## and skull with the same API, so the brain runs and can be tested.
class Placeholder extends Node3D:
	var skull: Node3D
	var jaw: Node3D
	var eye_l: Node3D
	var eye_r: Node3D
	var hand_l: Node3D
	var hand_r: Node3D
	var chest: Node3D
	var aura: Node3D
	var light: OmniLight3D
	var body: Node3D
	var t := 0.0
	var _flash := 0.0
	var _mats: Array = []

	static func part_of(en: Node3D, pos: Vector3) -> String:
		var lp := en.to_local(pos)
		if lp.y > 1.55:
			return "skull"
		if lp.y > 0.95:
			if absf(lp.x) > 0.26:
				return "arm_l" if lp.x < 0.0 else "arm_r"
			return "chest"
		return "robe"

	func build() -> void:
		var robe := StandardMaterial3D.new()
		robe.albedo_color = Color(0.28, 0.26, 0.22)
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color(0.62, 0.56, 0.45)
		var fire := StandardMaterial3D.new()
		fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fire.albedo_color = Color(0.5, 1.6, 0.5)
		_mats = [robe, bone, fire]
		body = Node3D.new()
		add_child(body)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.42
		cm.height = 1.5
		_mi(body, cm, Vector3(0, 0.75, 0), robe)
		chest = Node3D.new()
		chest.position.y = 1.3
		body.add_child(chest)
		skull = Node3D.new()
		skull.position = Vector3(0, 0.42, 0)
		chest.add_child(skull)
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.3
		_mi(skull, sm, Vector3.ZERO, bone)
		jaw = Node3D.new()
		skull.add_child(jaw)
		for sx in [-1.0, 1.0]:
			var ey := Node3D.new()
			ey.position = Vector3(0.045 * sx, 0.02, -0.11)
			skull.add_child(ey)
			var es := SphereMesh.new()
			es.radius = 0.025
			es.height = 0.05
			_mi(ey, es, Vector3.ZERO, fire)
			if sx < 0.0:
				eye_l = ey
			else:
				eye_r = ey
			var hd := Node3D.new()
			hd.position = Vector3(0.3 * sx, 0.0, -0.25)
			chest.add_child(hd)
			var hs := SphereMesh.new()
			hs.radius = 0.06
			hs.height = 0.12
			_mi(hd, hs, Vector3.ZERO, bone)
			if sx < 0.0:
				hand_l = hd
			else:
				hand_r = hd
		aura = Node3D.new()
		add_child(aura)
		light = OmniLight3D.new()
		light.light_color = Color(0.35, 1.0, 0.35)
		light.light_energy = 2.2
		light.omni_range = 8.0
		light.position.y = 1.2
		add_child(light)

	func _mi(parent: Node3D, m: Mesh, p: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = p
		mi.material_override = mat
		mi.layers = 4
		parent.add_child(mi)

	func animate(delta: float, st: Dictionary) -> void:
		t += delta
		_flash -= delta
		body.position.y = sin(t * TAU * 0.45) * 0.08
		var s: String = st.get("state", "roam")
		var stt: float = st.get("t", 0.0)
		var lift := 0.0
		if s == "summon":
			for k in 4:
				var p0: float = [0.20, 0.65, 1.10, 1.55][k]
				if stt >= p0 and stt < p0 + 0.45:
					var u := stt - p0
					lift = u / 0.18 if u < 0.18 else 1.0 - (u - 0.18) / 0.27
		for hd in [hand_l, hand_r]:
			hd.position.y = -0.1 + lift * 0.75 + (sin(t * 4.4) * 0.05 if s == "roam" else 0.0)
		skull.rotation.x = 0.4 if s == "laugh" else 0.0
		light.light_energy = 2.2 * float(st.get("aura", 1.0)) * randf_range(0.8, 1.2) + (3.0 if _flash > 0.0 else 0.0)

	func flinch(_d: Vector3, _s: float, _p: String) -> void:
		pass

	func flash() -> void:
		_flash = 0.06

	func hit_part(world_pos: Vector3) -> String:
		return part_of(get_parent() as Node3D, world_pos)

	func cast_stream(_to: Vector3, _dur: float) -> void:
		pass

	func burst(_kind: String) -> void:
		pass

	func die(_dir: Vector3) -> float:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1, 0.05, 1), 1.0).set_delay(0.8)
		tw.tween_callback(queue_free).set_delay(2.0)
		return 3.0

	func set_far(_f: bool) -> void:
		pass

	func skull_world() -> Vector3:
		return skull.global_position

	func hand_world(left: bool) -> Vector3:
		return (hand_l if left else hand_r).global_position
