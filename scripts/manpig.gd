extends Node3D
## THE MAN PIG: the brain (BEHAVIOUR). A hunched, hairless man-pig that knuckle-walks after you, swipes,
## charges on all fours and bites, and rages: a scream and a charge for every 10 % of its health you take.
## It is an Enemy (enemy.gd, etype "manpig") driven by this child node, the way the Lich is: every
## group-"enemy" consumer (guns, sentries, explosions, fire, the bot, the net snapshot) keeps working on it.
##
## Host: the states below, movement (navmesh routes, move_and_slide), damage to players (MC.DAMAGE_MULT x a
## walker's = 66 for every swipe, bite and trample), the rage queue and its health gate, death.
## Clients: follow the snapshot and play the host's events (on_event); they never deal damage (a hit on a
## guest reaches it once, through Avatar.take_damage -> Net.hurt_peer).
## The body (scripts/manpig_model.gd) only follows: the brain plays its clips and owns every gameplay time
## (MC.EV / MC.FRAMES), never waiting on animation signals. Never preloads enemy.gd (enemy.gd preloads this).
##
## States: SPAWN (spawn_emerge) -> HUNT (walk / idle) <-> TURN_L/TURN_R, SWIPE_A/SWIPE_B,
##   CHARGE_WINDUP -> CHARGE_RUN -> BITE (contact) | SKID (missed, no floor ahead, out of time) | STUN (a wall),
##   RAGE_SCREAM -> [BACKOFF if the target is closer than 7.5 m] -> CHARGE_WINDUP -> CHARGE_RUN -> ...,
##   IDLE (nobody to hunt: idle with idle_sniff / idle_stare now and then), DEAD (death, held).
## Rage: rage_queue gets one for every 10 % mark of max health crossed (90 % .. 10 %); a queued rage starts as
## soon as it is between actions. While a rage is owed or playing (scream .. the end of its charge's bite, skid or
## stun) health cannot pass the next mark (so one hit takes at most one 10 % band), and it cannot die before the
## 10 % rage has played (MANPIGGATE).
## Debug: env GP_MANPIG=1 (or --manpiglog) prints MANPIGSTATE / MANPIGDMG / MANPIGTHRESH / MANPIGGATE / RAGE /
## MANPIGEV lines; the flags are in scripts/manpig_debug.gd.

const MC = preload("res://scripts/manpig_const.gd")
const MODEL_PATH := "res://scripts/manpig_model.gd"
const STATES := ["SPAWN", "IDLE", "HUNT", "TURN_L", "TURN_R", "SWIPE_A", "SWIPE_B", "CHARGE_WINDUP", "CHARGE_RUN",
	"BITE", "SKID", "STUN", "RAGE_SCREAM", "BACKOFF", "DEAD"]
# the event each state change sends to the clients (logged as MANPIGEV)
const STATE_EV := {"SPAWN": "spawn", "IDLE": "idle", "HUNT": "hunt", "TURN_L": "turn", "TURN_R": "turn",
	"SWIPE_A": "swing", "SWIPE_B": "swing", "CHARGE_WINDUP": "windup", "CHARGE_RUN": "run", "BITE": "bite",
	"SKID": "skid", "STUN": "stun", "RAGE_SCREAM": "rage", "BACKOFF": "backoff", "DEAD": "death"}
const FOURS := ["CHARGE_WINDUP", "CHARGE_RUN", "BITE", "SKID", "BACKOFF"]
const MASK := 1 | 8               # Game.L_WORLD | Game.L_BUILD
const WALKER_DAMAGE := 22.0       # enemy.gd's walker (its default `damage`): logged as the ratio's base

static var LOG := 0
static var dbg_hp := 0.0          # (manpig_debug.gd) --manpighp
static var dbg_still := false     # --manpigstill: it never moves or attacks (a target for the gate tests)
static var dbg_last_hit_frame := -1   # (manpig_debug.gd attributes the player's health drops)
static var dbg_counts := {}       # event -> count (the debug summary)

var e: CharacterBody3D            # the Enemy it drives
var model: Node3D                 # ManPigModel
var cap: CapsuleShape3D
var body_shape: CollisionShape3D
var head_shape: CollisionShape3D
var state := "SPAWN"
var st_t := 0.0
var st_dur := 0.0
var _first_tick := true
var _born_t := 0.0
var target: Node3D = null
var _tgt_t := 0.0
var hv := Vector3.ZERO            # horizontal velocity
var vy := 0.0
var yaw_rate := 0.0               # deg/s (positive = left), for the charge bank
var _prev_yaw := 0.0
# hunting
var path := PackedVector3Array()
var path_i := 0
var repath_t := 0.0
var los := false
var _los_t := 0.0
var swipe_cd := 0.0
var _swipe_hist: Array = []       # the last two swipes
var _swiped := {}                 # pid -> true: hit once this swipe
var _hit_done := {}               # event -> true this clip
var charge_cd := 0.0
var _charge_check_t := 0.0
var idle_var_t := 6.0
var _var_clip := ""
var _var_end := 0.0
# the charge
var run_dir := Vector3.FORWARD
var run_speed := 0.0
var run_t := 0.0
var run_prev_d := 1e9
var _trampled := {}
var skid_v0 := 0.0
var stun_dir := Vector3.ZERO
var bite_target: Node3D = null
var rage_charge := false          # the charge in progress is a rage's
# rage
var marks := 0                    # 10 % marks crossed (0..9)
var rage_queue := 0
var rage_active := false
var rages_played := 0
# backoff
var back_dir := Vector3.ZERO
var _back_t := 0.0
# stuck
var _stuck_ref := Vector3.ZERO
var _stuck_t := 0.0
var _stuck_s := 0.0
var _side_t := 0.0
var _side_dir := Vector3.ZERO
var _want := 0.0                  # the speed HUNT wants (TURN: trying to move too), for the stuck check
var _lunge := 0.0                 # m: this bite's leap
var _clear_t := 0.0
var _clear := false
var _clear_dir := false           # a back-off direction exists that ends with a clear line at the target
var _sweep_shape: CapsuleShape3D = null
var _why := ""                    # (debug) why the last _clear_run failed
# hits
var _hurt_cd := 0.0
var _fire_pay_t := -10.0
var dmg_dealt := 0.0
var _flag_state := ""
var _flag_t := 0.0
var _clip_now := ""


static func now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


static func count(k: String) -> void:
	dbg_counts[k] = int(dbg_counts.get(k, 0)) + 1


## The Man Pig's health at this wave for this many players: 5096 solo at wave 7.
static func max_hp_for(wave: int, players: int) -> float:
	return MC.BASE_HP * (1.0 + MC.HP_WAVE * (wave - 1)) * (1.0 + MC.HP_PER_PLAYER * (players - 1))


## Map an Enemy (etype "manpig") into the Man Pig: shapes, layers, model, brain.
static func attach(enemy: CharacterBody3D) -> void:
	LOG = 1 if (OS.has_environment("GP_MANPIG") or "--manpiglog" in OS.get_cmdline_user_args()) else LOG
	enemy.add_to_group("enemy")
	enemy.collision_layer = Game.L_ENEMY
	enemy.collision_mask = Game.L_WORLD | Game.L_PLAYER | Game.L_BUILD
	enemy.floor_snap_length = 0.4
	enemy.floor_max_angle = deg_to_rad(50.0)
	var b := new()
	b.name = "ManPig"
	b.e = enemy
	var cs := CollisionShape3D.new()
	var cp := CapsuleShape3D.new()
	cp.radius = MC.CAP_RADIUS
	cp.height = 1.6
	cs.shape = cp
	cs.position = Vector3(0.05, 0.8, -0.1)
	enemy.add_child(cs)
	enemy.col_shape = cs
	b.body_shape = cs
	b.cap = cp
	var hs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = MC.HEAD_R
	hs.shape = sp
	hs.position = Vector3(0.47, 1.2, -0.75)
	enemy.add_child(hs)
	b.head_shape = hs
	# other code reads e.agent (navigation layers, map): a plain agent that is never driven
	var ag := NavigationAgent3D.new()
	ag.navigation_layers = 1
	ag.radius = 0.6
	ag.height = 1.8
	enemy.add_child(ag)
	enemy.agent = ag
	var ms: Script = load(MODEL_PATH) if ResourceLoader.exists(MODEL_PATH) else null
	var m: Node3D = ms.new() if ms != null else Node3D.new()
	m.name = "ManPigModel"
	enemy.add_child(m)
	if m.has_method("build"):
		m.build()
	enemy.model = m
	b.model = m
	enemy.manpig = b
	enemy.rising = 0.0
	enemy.add_child(b)
	if Game.hud and not enemy.puppet:
		Game.hud.toast("Something heavy is breathing in the pens.")


func _ready() -> void:
	if model.has_signal("footfall"):
		model.footfall.connect(_on_footfall)
	if not e.puppet:
		_set_state("SPAWN", MC.FRAMES["spawn_emerge"] / MC.FPS)
	else:
		# (a puppet: the host's events and flags drive it; the first snapshot says where it is)
		state = ""
		_play("idle")


# ================================================================ helpers

func _ray(from: Vector3, to: Vector3, mask: int = MASK) -> Dictionary:
	return Game.raycast(from, to, mask, [e.get_rid()])


func fwd() -> Vector3:
	return -e.global_basis.z


## Signed angle (deg) from its facing to `to` (flat): positive to its right.
func ang_right(to: Vector3) -> float:
	var f := fwd()
	var r := e.global_basis.x
	return rad_to_deg(atan2(to.dot(r), to.dot(f)))


func chest() -> Vector3:
	return e.global_position + Vector3.UP * MC.CHEST_Y


func pid_of(p: Node) -> int:
	if p == Game.player:
		return Net.my_id()
	var v = p.get("peer_id")
	return int(v) if v != null else 0


func _alive(p) -> bool:
	# (untyped: a guest who leaves frees its avatar, and a typed argument rejects a freed instance)
	return p != null and is_instance_valid(p) and Net.alive_players().has(p)


func _floor_at(p: Vector3) -> bool:
	return not _ray(Vector3(p.x, e.global_position.y + 1.0, p.z), Vector3(p.x, e.global_position.y - 1.2, p.z), Game.L_WORLD | Game.L_BUILD).is_empty()


func _set_state(s: String, dur: float = 0.0) -> void:
	if LOG >= 1 and not e.puppet:
		print("MANPIGSTATE t=%.2f from=%s to=%s hp=%.0f/%.0f d=%.1f" % [now(), state, s, e.hp, e.max_hp, _tdist()])
	state = s
	st_t = 0.0
	st_dur = dur
	_hit_done = {}
	var clip := _state_clip(s)
	if clip != "":
		_play(clip, true)
	if not e.puppet:
		_emit(STATE_EV.get(s, "state"), [STATES.find(s)])


func _state_clip(s: String) -> String:
	match s:
		"SPAWN": return "spawn_emerge"
		"TURN_L": return "turn_left"
		"TURN_R": return "turn_right"
		"SWIPE_A": return "swipe_a"
		"SWIPE_B": return "swipe_b"
		"CHARGE_WINDUP": return "charge_windup"
		"CHARGE_RUN": return "charge_run"
		"BITE": return "bite"
		"SKID": return "skid"
		"STUN": return "stun"
		"RAGE_SCREAM": return "rage_scream"
		"BACKOFF": return "walk_back"
		"DEAD": return "death"
	return ""


## Play a clip on the model (one-shots: `force` restarts a repeated one, a chained turn).
func _play(clip: String, force := false) -> void:
	if clip == _clip_now and not force:
		return
	_clip_now = clip
	if model.has_method("play"):
		model.play(clip)


func _emit(kind: String, data: Array) -> void:
	if e.net_id == 0:
		return        # (from inside add_child, not registered yet: the clients take it from the snapshot's state code)
	count("send_" + kind)
	if LOG >= 1:
		print("MANPIGEV send %s t=%.2f %s" % [kind, now(), str(data)])
	Net.manpig_event(e, kind, data)


func _tdist() -> float:
	return flat(target.global_position - e.global_position).length() if _alive(target) else -1.0


# ================================================================ host

func host_tick(delta: float) -> void:
	var c := now()
	if _first_tick:
		# (_ready ran inside add_child, before the spawner placed it)
		_first_tick = false
		_born_t = c
		_stuck_ref = e.global_position
		_prev_yaw = e.rotation.y
		charge_cd = MC.CHARGE_FIRST
	st_t += delta
	swipe_cd -= delta
	charge_cd -= delta
	_hurt_cd -= delta
	_los_t -= delta
	repath_t -= delta
	_side_t -= delta
	if state == "DEAD":
		return
	_pick_target(delta)
	if _los_t <= 0.0:
		_los_t = 0.2
		los = _alive(target) and _ray(chest(), target.global_position + Vector3.UP * 1.2).is_empty()
	_maybe_rage()
	if dbg_still and state != "SPAWN" and state != "RAGE_SCREAM":
		hv = Vector3.ZERO
	else:
		match state:
			"SPAWN":
				hv = Vector3.ZERO
				if st_t >= st_dur:
					_set_state("HUNT")
			"IDLE":
				_idle(delta)
			"HUNT":
				_hunt(delta, c)
			"TURN_L", "TURN_R":
				_turn(delta)
			"SWIPE_A", "SWIPE_B":
				_swipe(delta)
			"CHARGE_WINDUP":
				_windup(delta)
			"CHARGE_RUN":
				_run(delta)
			"BITE":
				_bite(delta)
			"SKID":
				_skid(delta)
			"STUN":
				_stun(delta)
			"RAGE_SCREAM":
				hv = Vector3.ZERO
				if st_t >= st_dur:
					_after_scream()
			"BACKOFF":
				_backoff(delta)
	if state in ["HUNT", "TURN_L", "TURN_R"]:
		_stuck(delta, _want, _tdist(), c)
	_move(delta)
	_animate(delta)


func _pick_target(delta: float) -> void:
	_tgt_t -= delta
	if _alive(target) and _tgt_t > 0.0:
		return
	_tgt_t = 1.0
	var best: Node3D = null
	var bd := 1e9
	for p in Net.alive_players():
		var d := (p as Node3D).global_position.distance_to(e.global_position)
		if p == target:
			d -= 4.0                 # (sticky: another has to be clearly closer)
		if d < bd:
			bd = d
			best = p
	if best != target and state in ["CHARGE_RUN", "CHARGE_WINDUP", "BITE"] and _alive(target):
		return                       # (a charge keeps its victim)
	target = best


## A queued rage starts once it is between actions.
func _maybe_rage() -> void:
	if rage_queue <= 0 or rage_active:
		return
	if not state in ["IDLE", "HUNT", "TURN_L", "TURN_R"]:
		return
	rage_queue -= 1
	rage_active = true
	rages_played += 1
	count("rage")
	if LOG >= 1:
		print("RAGE n=%d/%d start t=%.2f hp=%.0f (%.0f%%) queue_left=%d d=%.1f" % [rages_played, MC.RAGE_MARKS, now(), e.hp, 100.0 * e.hp / e.max_hp, rage_queue, _tdist()])
	_set_state("RAGE_SCREAM", MC.FRAMES["rage_scream"] / MC.FPS)


func _after_scream() -> void:
	var d := _tdist()
	if d < 0.0:
		_end_rage("no target")
		_set_state("HUNT")
		return
	rage_charge = true
	_clear = _clear_run(target.global_position)
	_clear_t = 0.3
	_clear_dir = false
	if not _clear:
		_pick_back_dir()          # (sets _clear_dir: is there anywhere to back off to that gives a clear run?)
	if d < MC.BACKOFF_IF or (not _clear and _clear_dir):
		if LOG >= 1:
			print("RAGE n=%d backoff d=%.1f clear=%s" % [rages_played, d, str(_clear)])
		_back_t = 0.0
		back_dir = _pick_back_dir()
		_set_state("BACKOFF", MC.BACKOFF_CLEAR_MAX)
	else:
		_set_state("CHARGE_WINDUP", (MC.FRAMES["charge_windup"] - MC.WINDUP_FOURS_FROM) / MC.FPS)


func _end_rage(how: String) -> void:
	if not rage_active:
		return
	rage_active = false
	rage_charge = false
	if LOG >= 1:
		print("RAGE n=%d done t=%.2f result=%s hp=%.0f queue=%d" % [rages_played, now(), how, e.hp, rage_queue])


# ---------------------------------------------------------------- idle / hunt

func _idle(delta: float) -> void:
	hv = hv.move_toward(Vector3.ZERO, 6.0 * delta)
	if _alive(target):
		_var_clip = ""
		_set_state("HUNT")
		return
	idle_var_t -= delta
	if _var_clip != "" and st_t >= _var_end:
		_var_clip = ""
	if idle_var_t <= 0.0 and _var_clip == "":
		idle_var_t = randf_range(MC.IDLE_VAR.x, MC.IDLE_VAR.y)
		_var_clip = "idle_sniff" if randf() < 0.55 else "idle_stare"
		_var_end = st_t + MC.FRAMES[_var_clip] / MC.FPS
		_play(_var_clip, true)
		_emit("idlevar", [_var_clip])


func _hunt(delta: float, c: float) -> void:
	if not _alive(target):
		_set_state("IDLE")
		return
	var to := flat(target.global_position - e.global_position)
	var d := to.length()
	var a := ang_right(to)
	# swipe: in reach and in front
	if d <= MC.SWIPE_RANGE and absf(a) <= MC.SWIPE_ARC and swipe_cd <= 0.0 and los:
		_start_swipe()
		return
	# an ordinary charge: 7-18 m, a clear straight run over floor
	_charge_check_t -= delta
	if charge_cd <= 0.0 and _charge_check_t <= 0.0 and d >= MC.CHARGE_MIN and d <= MC.CHARGE_MAX and los and absf(a) < 70.0:
		_charge_check_t = 0.5
		if not _clear_run(target.global_position):
			if LOG >= 1:
				print("MANPIGNOCHARGE t=%.2f d=%.1f %s" % [now(), d, _why])
		else:
			rage_charge = false
			_set_state("CHARGE_WINDUP", MC.FRAMES["charge_windup"] / MC.FPS)
			return
	# where to go: straight at it when close and in sight, else the navmesh route
	var goal_dir := to
	if not (d < 4.0 and los):
		if repath_t <= 0.0 or path.is_empty():
			repath_t = MC.REPATH
			_repath()
		while path_i < path.size() and flat(path[path_i] - e.global_position).length() < 0.6:
			path_i += 1
		if path_i < path.size():
			goal_dir = flat(path[path_i] - e.global_position)
	var side := _side_t > 0.0
	if side:
		goal_dir = _side_dir
	var err := rad_to_deg(wrapf(yaw_of(goal_dir) - e.rotation.y, -PI, PI)) if goal_dir.length() > 0.01 else 0.0   # (+ = turn left)
	var want := MC.HUNT_SPEED * clampf(cos(deg_to_rad(err)), 0.0, 1.0)
	if absf(err) > MC.TURN_IN_PLACE:
		want = 0.0
	if side:
		want = MC.HUNT_SPEED * 0.7      # (the sidestep: it walks and turns at once, never stops to turn on the spot)
	if d < 1.9:
		want = 0.0              # (in its face: no walking into it)
	_want = want if not (absf(err) > MC.TURN_IN_PLACE and not side) else MC.HUNT_SPEED
	if d < 1.9:
		_want = 0.0
	hv = hv.move_toward(fwd() * want, 5.0 * delta)
	if absf(err) > MC.TURN_IN_PLACE and hv.length() < 0.4 and not side:
		_set_state("TURN_L" if err > 0.0 else "TURN_R", MC.FRAMES["turn_left"] / MC.FPS)
		return
	e.rotation.y += deg_to_rad(clampf(err, -MC.WALK_TURN * delta, MC.WALK_TURN * delta))


func _repath() -> void:
	var nm: RID = e.get_world_3d().navigation_map
	var a := NavigationServer3D.map_get_closest_point(nm, e.global_position)
	var b := NavigationServer3D.map_get_closest_point(nm, target.global_position)
	path = NavigationServer3D.map_get_path(nm, a, b, true, 1)
	path_i = 1 if path.size() > 1 else 0


## Is the straight line to p clear for a run: no wall or build in the way, floor all along?
func _clear_run(p: Vector3, from = null) -> bool:
	var o: Vector3 = e.global_position if from == null else from
	for h in [0.5, 1.1]:
		if not _ray(o + Vector3.UP * h, Vector3(p.x, o.y + h, p.z)).is_empty():
			_why = "ray %.1f" % h
			return false
	if not _sweep(o, p):
		_why = "sweep"
		return false
	var to := flat(p - o)
	var n := int(to.length() / 2.0)
	for i in range(1, n + 2):
		var q := o + to * minf(float(i) * 2.0 / maxf(to.length(), 0.1), 1.0)
		if not _floor_at(q):
			_why = "no floor at %s" % str(q.snapped(Vector3.ONE * 0.1))
			return false
	return true


## The body's core (a capsule 0.7 x its radius: a graze only slides it) swept from o toward p as far as the bite
## starts: nothing of the world or a build in the way (the low props and rails the two rays miss).
func _sweep(o: Vector3, p: Vector3) -> bool:
	if _sweep_shape == null:
		_sweep_shape = CapsuleShape3D.new()
		_sweep_shape.radius = MC.CAP_RADIUS * 0.7
		_sweep_shape.height = MC.SWEEP_H
	var to := flat(p - o)
	var run := to.length() - (MC.BITE_DIST + 0.4) - 0.3
	if run < 0.5:
		return true
	var dirn := to.normalized()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sweep_shape
	q.collision_mask = MASK
	q.exclude = [e.get_rid()]
	q.transform = Transform3D(Basis(), o + dirn * 0.3 + Vector3.UP * (0.1 + MC.SWEEP_H * 0.5))
	q.motion = dirn * run
	var r: PackedFloat32Array = e.get_world_3d().direct_space_state.cast_motion(q)
	return r.size() > 0 and r[0] >= 0.999


## No progress for STUCK_T (and not just held up by a crowd near a player it can see): a sidestep; for
## RELOCATE_T: back to the pens, out of sight.
func _stuck(delta: float, want: float, d: float, _c: float) -> void:
	_stuck_s += delta
	if _stuck_s < 1.0:
		return
	var moved := flat(e.global_position - _stuck_ref).length()
	_stuck_ref = e.global_position
	var dt := _stuck_s
	_stuck_s = 0.0
	if moved > 0.6 or want < 0.5:
		_stuck_t = 0.0
		return
	# held up near a visible player (the crowd, a doorway full of zombies): not stuck
	if (d < 10.0 and los) or _player_sees_near():
		_stuck_t = 0.0
		return
	_stuck_t += dt
	if _stuck_t >= MC.RELOCATE_T:
		_relocate()
	elif _stuck_t >= MC.STUCK_T and _side_t <= 0.0:
		_side_t = 1.2
		_side_dir = e.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
		repath_t = 0.0
		if LOG >= 1:
			print("MANPIGSTUCK t=%.2f at %s sidestep" % [now(), str(e.global_position.snapped(Vector3.ONE * 0.1))])


func _player_sees_near() -> bool:
	for p in Net.alive_players():
		var pp := (p as Node3D).global_position
		if pp.distance_to(e.global_position) < 12.0 and _ray(chest(), pp + Vector3.UP * 1.5).is_empty():
			return true
	return false


func _relocate() -> void:
	_stuck_t = 0.0
	var pts: Array = []
	if Game.waves != null:
		pts = Game.waves.manpig_points()
	var players := Net.alive_players()
	for sp in pts:
		var ok := true
		for p in players:
			var pp := (p as Node3D).global_position
			if pp.distance_to(sp) < 20.0 or _ray(pp + Vector3.UP * 1.6, (sp as Vector3) + Vector3.UP * 1.0, Game.L_WORLD).is_empty():
				ok = false
				break
		if ok:
			if LOG >= 1:
				print("MANPIGRELOC t=%.2f from %s to %s" % [now(), str(e.global_position.snapped(Vector3.ONE * 0.1)), str(sp)])
			e.global_position = sp
			hv = Vector3.ZERO
			path = PackedVector3Array()
			repath_t = 0.0
			_stuck_ref = sp
			return


func _turn(delta: float) -> void:
	hv = hv.move_toward(Vector3.ZERO, 6.0 * delta)
	var sgn := 1.0 if state == "TURN_L" else -1.0
	var err := 0.0
	if _alive(target):
		var to := flat(target.global_position - e.global_position)
		err = rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI))
		if path_i < path.size() and not (to.length() < 4.0 and los):
			err = rad_to_deg(wrapf(yaw_of(flat(path[path_i] - e.global_position)) - e.rotation.y, -PI, PI))
		_want = MC.HUNT_SPEED if to.length() >= 1.9 else 0.0
	if _side_t > 0.0:
		err = rad_to_deg(wrapf(yaw_of(_side_dir) - e.rotation.y, -PI, PI))
	if err * sgn > 3.0:
		e.rotation.y += deg_to_rad(minf(MC.TURN_RATE * delta, absf(err))) * sgn
	if st_t >= 20.0 / MC.FPS and absf(err) > MC.TURN_IN_PLACE and _hit_done.is_empty():
		_hit_done["chain"] = true
		_set_state("TURN_L" if err > 0.0 else "TURN_R", MC.FRAMES["turn_left"] / MC.FPS)
		return
	if st_t >= st_dur:
		_set_state("HUNT")


# ---------------------------------------------------------------- swipes

func _start_swipe() -> void:
	var pick := "SWIPE_A" if randf() < MC.SWIPE_A_P else "SWIPE_B"
	if _swipe_hist.size() >= 2 and _swipe_hist[0] == pick and _swipe_hist[1] == pick:
		pick = "SWIPE_B" if pick == "SWIPE_A" else "SWIPE_A"
	_swipe_hist.push_front(pick)
	if _swipe_hist.size() > 2:
		_swipe_hist.pop_back()
	_swiped = {}
	var clip := "swipe_a" if pick == "SWIPE_A" else "swipe_b"
	_set_state(pick, MC.FRAMES[clip] / MC.FPS)


func _swipe(delta: float) -> void:
	hv = hv.move_toward(Vector3.ZERO, 8.0 * delta)
	var clip := "swipe_a" if state == "SWIPE_A" else "swipe_b"
	if _alive(target) and st_t * MC.FPS < MC.SWIPE_TRACK_UNTIL:
		var err := rad_to_deg(wrapf(yaw_of(flat(target.global_position - e.global_position)) - e.rotation.y, -PI, PI))
		e.rotation.y += deg_to_rad(clampf(err, -150.0 * delta, 150.0 * delta))
	if clip == "swipe_a":
		if _due("hit", clip):
			_swipe_hits(MC.SWIPE_RANGE, Vector2(-MC.SWIPE_ARC, MC.SWIPE_ARC), "hit")
	else:
		if _due("hit1", clip):
			_swipe_hits(MC.SWIPE_B_RANGE, MC.SWIPE_B1, "hit1")
		if _due("hit2", clip):
			_swipe_hits(MC.SWIPE_B_RANGE, MC.SWIPE_B2, "hit2")
	if st_t >= st_dur:
		swipe_cd = MC.SWIPE_CD
		_set_state("HUNT")


## The clip's event `ev` has come (once).
func _due(ev: String, clip: String) -> bool:
	if _hit_done.has(ev):
		return false
	if st_t >= float(MC.EV[clip][ev]) / MC.FPS:
		_hit_done[ev] = true
		return true
	return false


func _swipe_hits(reach: float, arc: Vector2, ev: String) -> void:
	var any := false
	for p in Net.alive_players():
		var pid := pid_of(p)
		if _swiped.has(pid):
			continue             # (a player takes a swipe_b once)
		var to := flat((p as Node3D).global_position - e.global_position)
		var a := ang_right(to)
		if to.length() <= reach + 0.35 and a >= arc.x and a <= arc.y and _ray(chest(), (p as Node3D).global_position + Vector3.UP * 1.1).is_empty():
			_swiped[pid] = true
			_hurt_player(p, "swipe_" + ev)
			any = true
	if not any:
		_hit_build(reach)


## A swing or a charge into a fortification.
func _hit_build(reach: float) -> void:
	var h := _ray(chest(), chest() + fwd() * (reach + 0.3))
	if not h.is_empty() and h.collider != null and h.collider.is_in_group("buildable") and h.collider.has_method("take_damage"):
		h.collider.take_damage(MC.STRUCT_DAMAGE, e.global_position)
		if LOG >= 1:
			print("MANPIGBUILD t=%.2f hit %s" % [now(), str(h.collider.get("kind"))])


## Damage to a player: MC.DAMAGE_MULT x a walker's, once per call.
func _hurt_player(p: Node3D, how: String) -> void:
	var amount: float = e.damage
	p.take_damage(amount, e.global_position + Vector3.UP * 1.2)
	dmg_dealt += amount
	if p == Game.player:
		dbg_last_hit_frame = Engine.get_physics_frames()
	count("dmg_" + how)
	if LOG >= 1:
		print("MANPIGDMG t=%.2f how=%s amount=%.1f walker=%.1f ratio=%.2f target=%d state=%s" % [now(), how, amount, WALKER_DAMAGE, amount / WALKER_DAMAGE, pid_of(p), state])


# ---------------------------------------------------------------- the charge

func _windup(delta: float) -> void:
	hv = hv.move_toward(Vector3.ZERO, 10.0 * delta)
	if _alive(target) and st_t < st_dur - 0.15:
		var err := rad_to_deg(wrapf(yaw_of(flat(target.global_position - e.global_position)) - e.rotation.y, -PI, PI))
		e.rotation.y += deg_to_rad(clampf(err, -180.0 * delta, 180.0 * delta))
	if st_t >= st_dur:
		run_dir = fwd()
		run_speed = 5.5
		run_t = 0.0
		run_prev_d = 1e9
		_trampled = {}
		bite_target = target
		e.collision_mask = Game.L_WORLD | Game.L_BUILD     # (it tramples through people)
		_set_state("CHARGE_RUN")


func _run(delta: float) -> void:
	run_t += delta
	run_speed = move_toward(run_speed, MC.CHARGE_SPEED, MC.RUN_ACCEL * delta)
	var t: Node3D = bite_target if _alive(bite_target) else null
	var d := 1e9
	var a := 0.0
	if t != null:
		var to := flat(t.global_position - e.global_position)
		d = to.length()
		a = rad_to_deg(run_dir.signed_angle_to(to.normalized(), Vector3.UP))   # (+ = to its left)
		if absf(a) < MC.RUN_TURN_CONE:
			run_dir = run_dir.rotated(Vector3.UP, deg_to_rad(clampf(a, -MC.RUN_TURN * delta, MC.RUN_TURN * delta))).normalized()
		# contact: the bite (its lunge carries the snout 1.4 m ahead of the body)
		if d <= MC.BITE_DIST + 0.4 and absf(a) < MC.BITE_ARC:
			_end_run("BITE")
			return
		# passed it: the skid
		if run_prev_d < 4.0 and d > run_prev_d + 0.02 and absf(a) > 60.0:
			if LOG >= 1:
				print("MANPIGRUN t=%.2f skid: passed the target" % now())
			_end_run("SKID")
			return
		run_prev_d = d
	e.rotation.y = yaw_of(run_dir)
	hv = run_dir * run_speed
	# no floor ahead (the pit), or out of time: the skid
	if run_t > MC.RUN_MAX or not _floor_at(e.global_position + run_dir * 4.2):
		if LOG >= 1:
			print("MANPIGRUN t=%.2f skid: %s at %s" % [now(), "time" if run_t > MC.RUN_MAX else "no floor ahead", str((e.global_position + run_dir * 4.2).snapped(Vector3.ONE * 0.1))])
		_end_run("SKID")
		return
	# a wall ahead: the stun
	var reach := MC.WALL_STUN + MC.CAP_RADIUS + run_speed * delta
	for h in [0.5, 1.0]:
		var hit := _ray(e.global_position + Vector3.UP * h, e.global_position + Vector3.UP * h + run_dir * reach)
		if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.6 and run_speed > MC.STUN_SPEED:
			if hit.collider != null and hit.collider.is_in_group("buildable") and hit.collider.has_method("take_damage"):
				hit.collider.take_damage(MC.STRUCT_DAMAGE * 2.0, e.global_position)
			_end_run("STUN")
			return
	# trample anyone else in its way
	for p in Net.alive_players():
		if p == t:
			continue
		var pid := pid_of(p)
		if _trampled.has(pid):
			continue
		var rel := flat((p as Node3D).global_position - e.global_position)
		var along := rel.dot(run_dir)
		if along > -0.3 and along < 1.6 and absf(rel.dot(run_dir.cross(Vector3.UP))) < MC.TRAMPLE_R:
			_trampled[pid] = true
			_hurt_player(p, "trample")
			if model.has_method("trample_jolt"):
				model.trample_jolt()
			_emit("trample", [pid])


func _end_run(how: String) -> void:
	e.collision_mask = Game.L_WORLD | Game.L_PLAYER | Game.L_BUILD
	charge_cd = randf_range(MC.CHARGE_CD.x, MC.CHARGE_CD.y)
	count("run_" + how)
	if LOG >= 1:
		print("MANPIGRUN t=%.2f end=%s run_t=%.2f speed=%.2f rage=%s d=%.1f" % [now(), how, run_t, run_speed, str(rage_charge), _tdist()])
	match how:
		"BITE":
			# the leap: the body goes on forward over frames 0-7 so the snout lands just short of the target
			var bd := flat(bite_target.global_position - e.global_position).length() if _alive(bite_target) else MC.BITE_SNOUT
			_lunge = clampf(bd - MC.BITE_SNOUT - MC.BITE_STOP, 0.0, MC.BITE_LUNGE)
			_set_state("BITE", MC.FRAMES["bite"] / MC.FPS)
		"SKID":
			skid_v0 = run_speed
			_set_state("SKID", MC.FRAMES["skid"] / MC.FPS)
		"STUN":
			stun_dir = -run_dir
			hv = Vector3.ZERO
			_set_state("STUN", MC.FRAMES["stun"] / MC.FPS)


func _bite(delta: float) -> void:
	var lt := float(MC.BITE_LUNGE_FRAMES) / MC.FPS
	var u := clampf(st_t / lt, 0.0, 1.0)
	hv = fwd() * (_lunge * 3.0 * (1.0 - u) * (1.0 - u) / lt) if st_t < lt else Vector3.ZERO
	var t: Node3D = bite_target if _alive(bite_target) else null
	if t != null and st_t < 4.0 / MC.FPS:
		var err := rad_to_deg(wrapf(yaw_of(flat(t.global_position - e.global_position)) - e.rotation.y, -PI, PI))
		e.rotation.y += deg_to_rad(clampf(err, -240.0 * delta, 240.0 * delta))
	if _due("snap", "bite"):
		var hit := false
		if t != null:
			var to := flat(t.global_position - e.global_position)
			var sn := flat(e.global_position + fwd() * 1.4 - t.global_position).length()
			if (to.length() <= MC.BITE_REACH or sn < 1.3) and absf(ang_right(to)) < 60.0 and _ray(chest(), t.global_position + Vector3.UP * 1.0).is_empty():
				hit = true
				_hurt_player(t, "bite")
		_emit("snap", [hit])
		if LOG >= 1:
			print("MANPIGSNAP t=%.2f hit=%s d=%.2f" % [now(), str(hit), _tdist()])
	if st_t >= st_dur:
		_after_charge()


## The end of a bite, a skid or a stun: a rage's charge has played out (the gate lets go).
func _after_charge() -> void:
	if rage_charge:
		_end_rage(state.to_lower())
	_set_state("HUNT")


func _skid(delta: float) -> void:
	var dec := float(MC.SKID_DECEL_FRAMES) / MC.FPS
	var v := skid_v0 * maxf(0.0, 1.0 - st_t / dec)
	if not _floor_at(e.global_position + run_dir * (1.0 + v * 0.3)):
		v = 0.0                    # (the edge of the pit: it stops dead)
	hv = run_dir * v
	if v > 0.5 and not _ray(e.global_position + Vector3.UP * 0.6, e.global_position + Vector3.UP * 0.6 + run_dir * (MC.CAP_RADIUS + 0.3)).is_empty():
		skid_v0 = 0.0
	if st_t >= st_dur:
		_after_charge()


func _stun(_delta: float) -> void:
	var kt := 6.0 / MC.FPS
	if st_t < kt:
		hv = stun_dir * (2.0 * MC.STUN_KNOCK / kt) * (1.0 - st_t / kt)    # ease-out, 0.5 m in all
	else:
		hv = Vector3.ZERO
	if st_t >= st_dur:
		_after_charge()


# ---------------------------------------------------------------- the rage's back-off

## Straight back from the target, or the nearest angle off it with floor and no wall.
func _pick_back_dir() -> Vector3:
	var away := Vector3.BACK
	if _alive(target):
		away = flat(e.global_position - target.global_position).normalized()
	if away.length() < 0.1:
		away = -fwd()
	var first := Vector3.ZERO
	_clear_dir = _clear
	for off in [0.0, 30.0, -30.0, 55.0, -55.0, 80.0, -80.0, 110.0, -110.0]:
		var dd := away.rotated(Vector3.UP, deg_to_rad(off))
		var o := e.global_position
		if _floor_at(o + dd * 1.5) and _floor_at(o + dd * 3.0) and _ray(o + Vector3.UP * 0.6, o + Vector3.UP * 0.6 + dd * 2.2).is_empty():
			if _clear or not _alive(target) or _clear_run(target.global_position, o + dd * 2.0):
				_clear_dir = true
				return dd
			if first == Vector3.ZERO:
				first = dd
	return first if first != Vector3.ZERO else away


func _backoff(delta: float) -> void:
	_back_t -= delta
	if _back_t <= 0.0:
		_back_t = 0.3
		back_dir = _pick_back_dir()
	hv = hv.move_toward(back_dir * MC.BACKOFF_SPEED, 12.0 * delta)
	if _alive(target):
		# it faces its target, backing away; well off straight back it turns toward the move (up to 25 deg)
		var face := yaw_of(flat(target.global_position - e.global_position))
		var off := rad_to_deg(wrapf(yaw_of(-back_dir) - face, -PI, PI))
		if absf(off) > 35.0:
			face += deg_to_rad(clampf(off, -25.0, 25.0))
		var err := wrapf(face - e.rotation.y, -PI, PI)
		e.rotation.y += clampf(err, -deg_to_rad(150.0) * delta, deg_to_rad(150.0) * delta)
	_clear_t -= delta
	if _clear_t <= 0.0 and _alive(target):
		_clear_t = 0.3
		_clear = _clear_run(target.global_position)
	var far := _tdist() >= MC.BACKOFF_IF
	var ok := _clear or not _clear_dir     # (no clear line to be had by backing off: the old 7.5 m / 2.6 s rule)
	if (far and ok) or (st_t >= MC.BACKOFF_MAX and ok) or st_t >= st_dur or _tdist() < 0.0:
		if LOG >= 1:
			print("RAGE n=%d backoff end t=%.2f after %.2f s d=%.1f clear=%s" % [rages_played, now(), st_t, _tdist(), str(_clear)])
		_set_state("CHARGE_WINDUP", (MC.FRAMES["charge_windup"] - MC.WINDUP_FOURS_FROM) / MC.FPS)


# ---------------------------------------------------------------- moving

func _move(delta: float) -> void:
	if e.is_on_floor():
		vy = -0.5
	else:
		vy -= MC.GRAVITY * delta
	e.velocity = Vector3(hv.x, vy, hv.z)
	e.move_and_slide()
	if state == "CHARGE_RUN" and run_t > 0.3:
		# blocked by something the rays missed (a prop, a corner): the stun
		var real := flat(e.get_real_velocity()).length()
		if real < run_speed * 0.35:
			if LOG >= 1:
				var col := e.get_last_slide_collision()
				var cn: String = str(col.get_collider().name) if col != null and col.get_collider() != null else "?"
				print("MANPIGRUN t=%.2f blocked by %s at %s" % [now(), cn, str(e.global_position.snapped(Vector3.ONE * 0.1))])
			_end_run("STUN")
	if e.global_position.y < -20.0:
		_relocate()


# ================================================================ animation (every peer)

func _animate(delta: float) -> void:
	var yd := rad_to_deg(wrapf(e.rotation.y - _prev_yaw, -PI, PI))
	_prev_yaw = e.rotation.y
	yaw_rate = lerpf(yaw_rate, yd / maxf(delta, 0.001), minf(1.0, delta * 10.0))
	var spd := hv.length()
	if state == "HUNT":
		_play("walk" if spd > 0.15 else "idle")
	elif state == "IDLE" and _var_clip == "":
		_play("idle")
	if model.has_method("set_locomotion"):
		model.set_locomotion(spd, yaw_rate)
	if _alive(target) and state != "DEAD":
		if model.has_method("set_aim"):
			model.set_aim(target.global_position + Vector3.UP * 1.4)
	elif model.has_method("clear_aim"):
		model.clear_aim()
	# the head sphere follows the head (between the Head bone and the snout); the capsule follows the pose
	if model.has_method("bone_world"):
		var hw: Vector3 = (model.bone_world("Head") + model.snout_world()) * 0.5
		head_shape.position = e.to_local(hw)
	var h := 1.6
	if state in FOURS or state == "STUN":
		h = 1.3
	elif state == "RAGE_SCREAM" and st_t * MC.FPS >= 14.0 and st_t * MC.FPS <= 76.0:
		h = 2.3
	if absf(cap.height - h) > 0.01:
		cap.height = move_toward(cap.height, h, delta * 3.0)
		body_shape.position.y = cap.height * 0.5


func _on_footfall(limb: String, pos: Vector3) -> void:
	var amt := 0.0
	match limb:
		"hind_l", "hind_r", "fore_l", "fore_r":
			amt = 0.25
		"slam", "slap":
			amt = 0.7
		"land", "body", "plant":
			amt = 0.6
	if amt <= 0.0:
		return
	if Game.player != null and Game.player.global_position.distance_to(pos) < 8.0:
		Fx.shake(amt, pos)
	if limb != "fore_l" and limb != "hind_r":
		Fx.particles(Vector3(pos.x, e.global_position.y + 0.05, pos.z), Vector3.UP, Color(0.22, 0.17, 0.14), 4, 1.2, 70.0, 0.5, 0.1, -2.0)


# ================================================================ damage

func _part(pos: Vector3) -> String:
	return "head" if pos.distance_to(head_shape.global_position) <= MC.HEAD_R + 0.08 else "chest"


func take_hit(dmg: float, pos: Vector3, dir: Vector3, force_v: float, source: String, explosive: bool, _saw: bool, pay: bool = true) -> Dictionary:
	var part := "chest" if explosive else _part(pos)
	var head := part == "head"
	if e.puppet:
		react(part, pos, dir, force_v, explosive)
		return {"killed": false, "head": head}
	if state == "DEAD":
		return {"killed": false, "head": head}
	if source == "world":
		# (the slaughterhouse's pit sweep: it fell; it climbs back out in the pens)
		_relocate()
		return {"killed": false, "head": head}
	var final := dmg * (MC.HEAD_MULT if head else 1.0)
	var hp0: float = e.hp
	var nhp: float = e.hp - final
	# a 10 % mark crossed: a rage is owed (one mark a hit: from here the gate holds it)
	if not (rage_queue > 0 or rage_active) and marks < MC.RAGE_MARKS and nhp < _mark_hp(marks + 1):
		marks += 1
		rage_queue += 1
		count("thresh")
		if LOG >= 1:
			print("MANPIGTHRESH t=%.2f mark=%d (%d%%) hp=%.0f->%.0f/%.0f queue=%d state=%s" % [now(), marks, 100 - marks * 10, e.hp, nhp, e.max_hp, rage_queue, state])
	# the rage gate: while a rage is owed or playing, health stops at the next 10 % mark (and above 0
	# until the 10 % rage has played)
	if rage_queue > 0 or rage_active:
		var fl := _mark_hp(marks + 1) + 0.5 if marks + 1 <= MC.RAGE_MARKS else 1.0
		if nhp < fl:
			if LOG >= 1:
				print("MANPIGGATE t=%.2f hp=%.0f wanted=%.0f held_at=%.0f marks=%d queue=%d active=%s" % [now(), e.hp, nhp, fl, marks, rage_queue, str(rage_active)])
			count("gate")
			nhp = minf(fl, e.hp) if e.hp < fl else fl
	e.hp = nhp
	if LOG >= 2:
		print("MANPIGHIT t=%.2f part=%s dmg=%.1f final=%.1f hp=%.0f->%.0f src=%s state=%s" % [now(), part, dmg, final, hp0, e.hp, source, state])
	react(part, pos, dir, force_v, explosive)
	Net.enemy_hit_fx(e, part, pos, dir, force_v, explosive, Net.killer_of(source))
	if pay and (source == "player" or source.begins_with("p")):
		Net.award(source, MC.HIT_POINTS)
	if e.hp <= 0.0:
		_kill_awards(source)
		e._die(dir, force_v, part, pos, 0, Net.killer_of(source), head)
		return {"killed": true, "head": head}
	return {"killed": false, "head": head}


func _mark_hp(i: int) -> float:
	return e.max_hp * (1.0 - MC.RAGE_STEP * float(i))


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
		Net.award(s, MC.KILL_POINTS if s == killer else MC.TEAM_POINTS)


## The Brazier's fire (Enemy.burn_hit): through take_hit at the chest, the +10 at most every 0.5 s.
func burn_hit(dmg: float, _pos: Vector3, dir: Vector3, source: String) -> Dictionary:
	if e.puppet:
		react("chest", chest(), dir, 1.0, false)
		return {"killed": false}
	var c := now()
	var pay := c - _fire_pay_t >= 0.5
	if pay:
		_fire_pay_t = c
	return take_hit(dmg * MC.FIRE_MULT, chest(), dir, 1.0, source, false, false, pay)


## The visible reaction (every peer): the 30 % flash, a hit overlay, the pain grunt, blood.
func react(part: String, pos: Vector3, dir: Vector3, force_v: float, _explosive: bool) -> void:
	if e.dead:
		return
	if model.has_method("hurt"):
		model.hurt(pos - dir * 3.0, force_v * 8.0)
	if _hurt_cd <= 0.0 or part == "head":
		_hurt_cd = 0.08
		Fx.blood(pos, dir, 10 if part == "head" else 5)


# ================================================================ death

func die(dir: Vector3, killer: int) -> void:
	if e.dead:
		return
	if not e.puppet:
		Net.enemy_died(e, dir, 1.0, "chest", chest(), 0, killer, false)
	e.dead = true
	e.remove_from_group("enemy")
	e.collision_layer = 0
	Game.kills += 1
	e.died.emit(e)
	count("death")
	if LOG >= 1:
		print("MANPIGDEATH t=%.2f killer=%d puppet=%s alive_for=%.1f rages=%d/%d dealt=%.0f" % [now(), killer, str(e.puppet), now() - _born_t, rages_played, MC.RAGE_MARKS, dmg_dealt])
	state = "DEAD"
	if Game.hud:
		Game.hud.big_message("THE MAN PIG IS DEAD", Color(0.85, 0.45, 0.4))
	# the body plays its death in the world (held on its last frame), lies there a while, then sinks away
	if model != null and is_instance_valid(model):
		var xf := model.global_transform
		model.get_parent().remove_child(model)
		Game.world.add_child(model)
		model.global_transform = xf
		if model.has_method("die"):
			model.die()
		var tw := model.create_tween()
		var slide := flat(hv) * 0.25
		tw.tween_property(model, "global_position", xf.origin + slide, 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_interval(25.0)
		tw.tween_property(model, "global_position", xf.origin + slide + Vector3.DOWN * 1.2, 4.0)
		tw.tween_callback(model.queue_free)
	e.queue_free()


# ================================================================ events (clients)

func on_event(kind: String, data: Array) -> void:
	count("recv_" + kind)
	if LOG >= 1:
		print("MANPIGEV recv %s t=%.2f %s" % [kind, now(), str(data)])
	match kind:
		"idlevar":
			var cl: String = data[0] if data.size() > 0 else "idle_sniff"
			_var_clip = cl
			_play(cl, true)
		"snap":
			pass                    # (the model's own snap sound; the damage came from the host)
		"trample":
			if model.has_method("trample_jolt"):
				model.trample_jolt()
		_:
			var code: int = int(data[0]) if data.size() > 0 else -1
			if code >= 0 and code < STATES.size():
				_puppet_state(STATES[code])


func _puppet_state(s: String) -> void:
	_flag_state = ""
	if s == state and not s in ["TURN_L", "TURN_R"]:
		return
	state = s
	st_t = 0.0
	_var_clip = ""
	var clip := _state_clip(s)
	if clip != "":
		_play(clip, true)


func flags_out() -> int:
	return maxi(STATES.find(state), 0) & 15


func net_flags(f: int) -> void:
	var s: String = STATES[clampi(f & 15, 0, STATES.size() - 1)]
	if state == "" and s != "DEAD":
		_puppet_state(s)
		return
	if s != state and s != "DEAD":
		if _flag_state != s:
			_flag_state = s
			_flag_t = 0.0
	else:
		_flag_state = ""


func puppet_tick(delta: float) -> void:
	st_t += delta
	_hurt_cd -= delta
	if state == "DEAD":
		return
	# a lost or late event: the snapshot's state code wins after 0.3 s
	if _flag_state != "":
		_flag_t += delta
		if _flag_t > 0.3:
			_puppet_state(_flag_state)
	var ahead := clampf(float(Time.get_ticks_msec() - e._net_ms) / 1000.0, 0.0, 0.15)
	var tgt: Vector3 = e.net_pos + e.net_vel * ahead
	var to := tgt - e.global_position
	if to.length() > 6.0:
		e.global_position = tgt
	else:
		e.global_position += to * minf(1.0, delta * (20.0 if state == "CHARGE_RUN" else 12.0))
	e.rotation.y = lerp_angle(e.rotation.y, e.net_yaw, minf(1.0, delta * 12.0))
	hv = flat(e.net_vel)
	if _var_clip != "" and st_t > 0.0 and state == "IDLE" and model.has_method("clip_time") and model.clip == _var_clip and model.clip_time() >= MC.FRAMES[_var_clip] / MC.FPS - 0.01:
		_var_clip = ""
	if not _alive(target) or randf() < delta:
		_pick_target(1.0)
	_animate(delta)
