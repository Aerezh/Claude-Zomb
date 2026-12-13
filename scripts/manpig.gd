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
##   RAGE_SCREAM -> CHARGE_WINDUP (from where he is: never a back-off; no clear line: he hunts toward the target with the
##   charge pending, MC.RAGE_PURSUE s at most) -> CHARGE_RUN -> ..., STAGGER (stun_stagger: a post-charge window's
##   10 % damage, see below),
##   IDLE (nobody to hunt: idle with idle_sniff / idle_stare now and then), DEAD (death, held),
##   FLEE (charge_run: away out of sight) -> STALK (15-60 s at the edge of sight: hold / move / peek / scream)
##   -> RETURN (charge_run back) -> HUNT, CIRCLE (last stand: windup "drop" -> charge_run "orbit" round the
##   target, SKID reversals, cut-ins that are a CHARGE_RUN -> BITE or a swipe, then back to the orbit).
## Post-charge stagger: when a charge ends (the bite, skid or stun starts) a window opens for MC.VULN_T s; damage
## to him in it (all sources, every player, before the gate) adds up, and at MC.STAGGER_FRAC x max health he staggers
## back (STAGGER, MC.STAGGER_ROOT moved on the floor, never through a wall or off the navmesh / a ledge; with less room
## behind him the clip starts later, at most MC.STAGGER_MIN_START, so every step he takes carries him), then hunts.
## One a window, MC.STAGGER_CD between; a rage owed waits for the window (stagger first) and then MC.STAGGER_RAGE_HOLD
## s more after the stagger; the stagger ends a rage's charge and, in the last stand, the circle (MANPIGVULN /
## MANPIGSTUN lines).
## Rage: rage_queue gets one for every 10 % mark of max health crossed (90 % .. 10 %); a queued rage starts as
## soon as it is between actions. While a rage is owed or playing (scream .. the end of its charge's bite, skid or
## stun) health cannot pass the next mark (so one hit takes at most one 10 % band), and it cannot die before the
## 10 % rage has played (MANPIGGATE).
## Retreats: at every 25 % mark (75, 50, 25 % of max health, on the gated health) a retreat is owed; it starts
## when he is between actions with no rage owed or playing (straight out of the rage's bite / skid / stun when
## both fall due at once): FLEE -> STALK (MC.STALK_DUR, seeded per retreat) -> RETURN, where any rage queued
## meanwhile opens the fight again. He can be shot all the while; the gate keeps any mark from being skipped.
## A rage queued by a hit while he stalks ends the stalk at once (he comes back for you).
## Last stand: when he is the only enemy left in the round (none to spawn, no other live enemy, for MC.LS_ON_T)
## there are no more retreats (marks crossed then are consumed), shorter cooldowns, a gallop after a far
## target, and after MC.CIRCLE_AFTER attacks he sprints in circles round his target (CIRCLE) and cuts in.
## Debug: env GP_MANPIG=1 (or --manpiglog) prints MANPIGSTATE / MANPIGDMG / MANPIGTHRESH / MANPIGGATE / RAGE /
## MANPIGEV lines, and MANPIGFLEEMARK / MANPIGFLEE / MANPIGSTALK / MANPIGRETURN / MANPIGLAST / MANPIGCIRCLE /
## MANPIGHIDE, MANPIGVULN (the post-charge window: open / close and its damage) / MANPIGSTUN (a stagger, its end, a
## refusal on the cooldown) / MANPIGDEATHPOSE (bone heights over the floor when the death clip ends); the flags are in
## scripts/manpig_debug.gd.

const MC = preload("res://scripts/manpig_const.gd")
const MODEL_PATH := "res://scripts/manpig_model.gd"
const STATES := ["SPAWN", "IDLE", "HUNT", "TURN_L", "TURN_R", "SWIPE_A", "SWIPE_B", "CHARGE_WINDUP", "CHARGE_RUN",
	"BITE", "SKID", "STUN", "RAGE_SCREAM", "BACKOFF", "DEAD", "FLEE", "STALK", "RETURN", "CIRCLE", "STAGGER"]   # (codes 0..19; appended only; BACKOFF is never entered now)
# the event each state change sends to the clients (logged as MANPIGEV)
const STATE_EV := {"SPAWN": "spawn", "IDLE": "idle", "HUNT": "hunt", "TURN_L": "turn", "TURN_R": "turn",
	"SWIPE_A": "swing", "SWIPE_B": "swing", "CHARGE_WINDUP": "windup", "CHARGE_RUN": "run", "BITE": "bite",
	"SKID": "skid", "STUN": "stun", "RAGE_SCREAM": "rage", "BACKOFF": "backoff", "DEAD": "death", "FLEE": "flee",
	"STALK": "stalk", "RETURN": "return", "CIRCLE": "circle", "STAGGER": "stagger"}
const FOURS := ["CHARGE_WINDUP", "CHARGE_RUN", "BITE", "SKID", "FLEE", "RETURN", "CIRCLE"]
const STAGGERABLE := ["BITE", "SKID", "STUN", "HUNT", "IDLE", "TURN_L", "TURN_R", "SWIPE_A", "SWIPE_B"]
const VULN_CLOSERS := ["CHARGE_WINDUP", "CHARGE_RUN", "RAGE_SCREAM", "FLEE", "CIRCLE", "DEAD"]
const NO_PLAYERS := ["CHARGE_RUN", "FLEE", "RETURN", "CIRCLE"]   # states that barge through players (no collision)
const PIT_ROOMS := ["pit", "pitpass", "pitsouth"]
const MASK := 1 | 8               # Game.L_WORLD | Game.L_BUILD
const WALKER_DAMAGE := 22.0       # enemy.gd's walker (its default `damage`): logged as the ratio's base

static var LOG := 0
static var dbg_hp := 0.0          # (manpig_debug.gd) --manpighp
static var dbg_still := false     # --manpigstill: it never moves or attacks (a target for the gate tests)
static var dbg_last_hit_frame := -1   # (manpig_debug.gd attributes the player's health drops)
static var dbg_counts := {}       # event -> count (the debug summary)
static var dbg_frac := 0.0        # --manpigfrac: start at this fraction of max health (marks preset, none owed)
static var dbg_flee_at := -1.0    # --manpigflee[=S]: a retreat owed at S s
static var dbg_stalk := 0.0       # --manpigstalk=S: a fixed stalk length
static var dbg_seed := 0          # --manpigseed=N: the stalk RNG's salt
static var dbg_last := -1         # --manpiglast=0|1: last stand forced off / on
static var dbg_circle := false    # --manpigcircle: circle as soon as it can in last stand
static var dbg_track := false     # --manpigtrack: MANPIGPOS every 0.5 s
# the hide-point candidates (built once per map, in slices; shared by every Man Pig)
static var _hide: Array = []      # [pos, room, freezer]
static var _hide_key := -1
static var _hide_i := -1          # next grid sample (-1: not started)
static var _hide_n := 0
static var _hide_nx := 0
static var _hide_rect := Rect2()
static var _hide_exits := {}
static var _hide_cyl: CylinderShape3D = null
static var _hide_retry := 0.0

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
var _rage_hold_until := 0.0      # a rage owed after a stagger waits until then (MC.STAGGER_RAGE_HOLD)
var _play_from := -1.0           # the next _play() seeks to this time (s): the short stagger
var _stag_f0 := 0
var rage_active := false
var rages_played := 0
# backoff
var _pursue_t := 0.0              # s left of a rage's pursuit (no clear line after the scream: he hunts, charge pending)
var _vuln_until := -1.0           # the post-charge window: open until this time
var _vuln_t0 := 0.0
var _vuln_dmg := 0.0
var _vuln_from := ""
var _stagger_ok_at := 0.0         # the cooldown: no stagger before this
var _stag_o := Vector3.ZERO       # the stagger: where it started, its backward direction, the distance moved so far
var _stag_back := Vector3.ZERO
var _stag_done := 0.0
var _stag_blocked := 0
var _stag_after_rage := false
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
var _sweep_shape: CapsuleShape3D = null
var _why := ""                    # (debug) why the last _clear_run failed
# hits
var _hurt_cd := 0.0
var _fire_pay_t := -10.0
var dmg_dealt := 0.0
var _flag_state := ""
var _flag_t := 0.0
var _clip_now := ""
# retreats (25 %)
var flee_marks := 0               # 25 % marks crossed (0..3)
var flee_owed := false
var retreats := 0
var stalk_dur := 0.0
var stalk_rng := RandomNumberGenerator.new()
var sub := ""                     # the sub-phase of FLEE / STALK / CIRCLE
var sub_t := 0.0
var goal := Vector3.ZERO
var _goal_kind := ""
var _path_goal := Vector3(1e9, 0, 0)
var _near: Node3D = null          # the nearest alive player (straight line)
var _near_d := 1e9
var nd := 1e9                     # route distance to the nearest alive player (FLEE / STALK / RETURN)
var _nd_t := 0.0
var seen := false                 # some player has a clear line to him
var _seen_t := 0.0
var unseen_t := 0.0
var _hold_dur := 0.0
var _picks := 0
var _peeked := false
var _peek_nb := Vector3.ZERO
var _slink_cd := 0.0
var _slink_req := false
var _scream_t := 0.0
var _screams := 0
var _last_pts: Array = []
var _mv_ref := Vector3.ZERO
var _mv_t := 0.0
var _mv_fail := 0
var _mv_want := 0.0
var _goal_fails := 0
var _flee_t0 := 0.0
var _away_t0 := 0.0               # when the retreat started (the absence, for the log)
var _glance_t := 2.0
var _glance_on := 0.0
var _nolos_t := 0.0
var _flee_dbg_done := false
var _track_t := 0.0
var _seen_frac := Vector2.ZERO    # (debug) seen / total time this stalk
# last stand
var last_stand := false
var _ls_t := 0.0
var _alone_t := 0.0
var _crowd_t := 0.0
var ls_attacks := 0
var _circles := 0
var _corridor := false
var _circle_check_t := 0.0
var _ls_on_at := -1.0
# circle
var _circle_on := false
var circle_dir := 1.0
var circle_left := 0.0
var circle_cuts := 0
var _c_center := Vector3.ZERO
var _c_r0 := 8.0
var _c_shrink := 0.0
var _c_p := 5.0
var _c_t := 0.0
var _c_cut_t := 0.0
var _c_rev_t := 0.0
var _c_probe_t := 0.0
var _c_blocks: Array = []
var _c_kind := ""
var _c_drop := 1.0
var _c_after := ""                # what a SKID in the session leads to: "reverse" / "end"
var _c_stall := 0.0
var _tramp_at := {}               # pid -> time (the orbit's trample, once a pass)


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


func _set_state(s: String, dur: float = 0.0, extra: Array = []) -> void:
	if LOG >= 1 and not e.puppet:
		print("MANPIGSTATE t=%.2f from=%s to=%s hp=%.0f/%.0f d=%.1f" % [now(), state, s, e.hp, e.max_hp, _tdist()])
	state = s
	st_t = 0.0
	st_dur = dur
	_hit_done = {}
	if s in VULN_CLOSERS and _vuln_until > 0.0 and not e.puppet:
		_vuln_close("state " + s)
	if not s in ["FLEE", "STALK", "CIRCLE"]:
		sub = ""
	var clip := _state_clip(s)
	if clip != "":
		_play(clip, true)
	if not e.puppet:
		e.collision_mask = (Game.L_WORLD | Game.L_BUILD) if s in NO_PLAYERS else (Game.L_WORLD | Game.L_PLAYER | Game.L_BUILD)
		if s in ["FLEE", "STALK", "RETURN", "CIRCLE"]:
			path = PackedVector3Array()
			repath_t = 0.0
			_mv_fail = 0
			_mv_t = 0.0
			_mv_ref = e.global_position
		_emit(STATE_EV.get(s, "state"), [STATES.find(s)] + extra)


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
		"STAGGER": return "stun_stagger"
		"DEAD": return "death"
		"FLEE": return "charge_run"
		"RETURN": return "charge_run"
	return ""


## Play a clip on the model (one-shots: `force` restarts a repeated one, a chained turn).
func _play(clip: String, force := false) -> void:
	if clip == _clip_now and not force:
		return
	_clip_now = clip
	var from := _play_from
	_play_from = -1.0
	if model.has_method("play"):
		model.play(clip, from)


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
		_dbg_first()
	st_t += delta
	sub_t += delta
	_slink_cd -= delta
	_circle_check_t -= delta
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
	_nolos_t = 0.0 if los else _nolos_t + delta
	if _hide_i >= 0 or _hide_key != _map_key():
		_hide_build(64)
	_last_stand_tick(delta)
	if dbg_flee_at >= 0.0 and not _flee_dbg_done and c - _born_t >= dbg_flee_at and not last_stand:
		_flee_dbg_done = true
		flee_owed = true
		if LOG >= 1:
			print("MANPIGFLEEMARK t=%.2f forced (--manpigflee)" % c)
	if state in ["FLEE", "STALK", "RETURN"] or dbg_track:
		_sense(delta)
	_vuln_tick()
	_maybe_rage()
	_maybe_flee()
	if dbg_still and state != "SPAWN" and state != "RAGE_SCREAM" and state != "STAGGER":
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
			"STAGGER":
				_stagger(delta)
			"FLEE":
				_flee(delta)
			"STALK":
				_stalk(delta)
			"RETURN":
				_return(delta)
			"CIRCLE":
				_circle(delta)
	if state in ["HUNT", "TURN_L", "TURN_R"]:
		_stuck(delta, _want, _tdist(), c)
	_move(delta)
	_animate(delta)
	if dbg_track:
		_track_t -= delta
		if _track_t <= 0.0:
			_track_t = 0.5
			var pp := e.global_position
			print("MANPIGPOS t=%.2f x=%.2f y=%.2f z=%.2f state=%s sub=%s seen=%s nd=%.1f near=%.1f room=%s nav=%.2f ls=%s" % [c, pp.x, pp.y, pp.z, state, sub, str(seen), nd if nd < 1e8 else -1.0, _near_d if _near_d < 1e8 else -1.0, _room(pp), _nav_off(pp), str(last_stand)])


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
	if now() < _vuln_until:
		return                       # (the post-charge window is open: a stagger plays first, the rage after)
	if now() < _rage_hold_until:
		return                       # (just staggered: the owed rage comes a little later)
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
	# last stand: once he has made his attacks, the rage's charge is a circle (its first cut-in is the rage's bite)
	if last_stand and not _circle_on and ls_attacks >= (MC.CIRCLE_AFTER if _circles == 0 else MC.CIRCLE_AFTER_NEXT):
		var r := _orbit_check()
		if r > 0.0:
			_circle_rage = true
			_start_circle(r)
			return
	# no back-off: a clear line and he charges from where he is (close, it is a short charge: the windup from frame 8,
	# a stride or two and the bite); no clear line and he hunts toward the target, launching when one opens
	_clear = _clear_run(target.global_position)
	if _clear:
		if LOG >= 1:
			print("RAGE n=%d charge from here d=%.1f%s" % [rages_played, d, " (short)" if d < MC.CHARGE_MIN else ""])
		_set_state("CHARGE_WINDUP", (MC.FRAMES["charge_windup"] - MC.WINDUP_FOURS_FROM) / MC.FPS)
	else:
		if LOG >= 1:
			print("RAGE n=%d pursue d=%.1f (no clear line: %s)" % [rages_played, d, _why])
		_pursue_t = MC.RAGE_PURSUE
		_clear_t = 0.0
		_set_state("HUNT")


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
	# a rage's pursuit: the charge is pending until a clear line opens (or MC.RAGE_PURSUE runs out)
	if rage_active and rage_charge and _pursue_t > 0.0:
		_pursue_t -= delta
		_clear_t -= delta
		if _clear_t <= 0.0:
			_clear_t = 0.3
			if los and absf(a) < 100.0 and _clear_run(target.global_position):
				if LOG >= 1:
					print("RAGE n=%d pursue: clear line d=%.1f after %.1f s" % [rages_played, d, MC.RAGE_PURSUE - _pursue_t])
				_pursue_t = 0.0
				_set_state("CHARGE_WINDUP", MC.FRAMES["charge_windup"] / MC.FPS)
				return
		if _pursue_t <= 0.0:
			_end_rage("no line")
	# swipe: in reach and in front
	if d <= MC.SWIPE_RANGE and absf(a) <= MC.SWIPE_ARC and swipe_cd <= 0.0 and los:
		_start_swipe()
		return
	# last stand: after a few attacks, the circle
	if last_stand and _circle_check_t <= 0.0 and ls_attacks >= (MC.CIRCLE_AFTER if _circles == 0 else MC.CIRCLE_AFTER_NEXT) and d <= MC.CIRCLE_ENTER_D and los and rage_queue <= 0 and not rage_active:
		_circle_check_t = 0.5
		var r := _orbit_check()
		if r > 0.0:
			_start_circle(r)
			return
		if not _corridor and LOG >= 1:
			print("MANPIGCIRCLE t=%.2f no room to circle (target in %s): corridor mode" % [now(), _room(target.global_position)])
		_corridor = true
	# an ordinary charge: 7-18 m, a clear straight run over floor
	_charge_check_t -= delta
	var cmin := MC.LS_CHARGE_RANGE.x if last_stand else MC.CHARGE_MIN
	var cmax := MC.LS_CHARGE_RANGE.y if last_stand else MC.CHARGE_MAX
	if charge_cd <= 0.0 and _charge_check_t <= 0.0 and d >= cmin and d <= cmax and los and absf(a) < 70.0:
		_charge_check_t = 0.5
		if not _clear_run(target.global_position):
			if LOG >= 1:
				print("MANPIGNOCHARGE t=%.2f d=%.1f %s" % [now(), d, _why])
		else:
			rage_charge = false
			_set_state("CHARGE_WINDUP", MC.FRAMES["charge_windup"] / MC.FPS)
			return
	# last stand: he gallops after a far target
	if last_stand:
		if _lope_on and d < MC.LS_LOPE_OFF:
			_lope_on = false
		elif not _lope_on and d > MC.LS_LOPE_ON:
			_lope_on = true
	else:
		_lope_on = false
	if _lope_on:
		_want = MC.LS_LOPE
		_follow(target.global_position, MC.LS_LOPE, 200.0, delta)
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
	path = _route(e.global_position, target.global_position)
	path_i = 1 if path.size() > 1 else 0
	_path_goal = target.global_position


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
	if last_stand:
		ls_attacks += 1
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
		swipe_cd = MC.LS_SWIPE_CD if last_stand else MC.SWIPE_CD
		if _circle_on:
			_circle_resume("swipe")
		elif last_stand and _corridor and _alive(target) and rage_queue <= 0 and charge_cd <= 0.0 and _clear_run(target.global_position):
			# (corridor mode: no room to circle, so he follows the swipe with a charge from where he is)
			rage_charge = false
			if LOG >= 1:
				print("MANPIGCIRCLE t=%.2f corridor: charge from here d=%.1f" % [now(), _tdist()])
			_set_state("CHARGE_WINDUP", MC.FRAMES["charge_windup"] / MC.FPS)
		else:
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
		if last_stand:
			ls_attacks += 1
		_set_state("CHARGE_RUN")     # (no player collision: it tramples through people)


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
	charge_cd = randf_range(MC.LS_CHARGE_CD.x, MC.LS_CHARGE_CD.y) if last_stand else randf_range(MC.CHARGE_CD.x, MC.CHARGE_CD.y)
	count("run_" + how)
	if LOG >= 1:
		print("MANPIGRUN t=%.2f end=%s run_t=%.2f speed=%.2f rage=%s d=%.1f" % [now(), how, run_t, run_speed, str(rage_charge), _tdist()])
	_vuln_open(how.to_lower())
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
	var from := state
	if rage_charge:
		_end_rage(state.to_lower())
	if _circle_on:
		_circle_resume(from.to_lower())
		return
	if flee_owed and rage_queue <= 0 and not rage_active and not last_stand and not Net.alive_players().is_empty():
		_start_flee()            # (he turns tail straight out of the bite, the skid or the stun)
		return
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


# ---------------------------------------------------------------- the post-charge stagger

## A charge has ended (its bite, skid or stun starts): the window opens for MC.VULN_T s.
func _vuln_open(how: String) -> void:
	_vuln_t0 = now()
	_vuln_dmg = 0.0
	_vuln_from = how
	_vuln_until = now() + MC.VULN_T
	count("vuln_open")
	if LOG >= 1:
		print("MANPIGVULN open t=%.2f from=%s for=%.1f need=%.0f cd_left=%.1f hp=%.0f/%.0f" % [now(), how, MC.VULN_T, MC.STAGGER_FRAC * e.max_hp, maxf(0.0, _stagger_ok_at - now()), e.hp, e.max_hp])


func _vuln_close(why: String) -> void:
	if LOG >= 1:
		print("MANPIGVULN close t=%.2f why=%s after=%.2f dmg=%.0f need=%.0f" % [now(), why, now() - _vuln_t0, _vuln_dmg, MC.STAGGER_FRAC * e.max_hp])
	_vuln_until = -1.0
	_vuln_dmg = 0.0


## Every host tick: the window's damage has reached MC.STAGGER_FRAC of his health: the stagger, as soon as he is in a
## state it can break (STAGGERABLE: the charge's bite / skid / stun, hunting, turning, a swipe); the window closes on time.
func _vuln_tick() -> void:
	if _vuln_until <= 0.0:
		return
	var c := now()
	if c >= _vuln_until:
		_vuln_close("time")
		return
	if _vuln_dmg < MC.STAGGER_FRAC * e.max_hp or not state in STAGGERABLE or e.hp <= 0.0:
		return
	if c < _stagger_ok_at:
		count("stagger_cd")
		if LOG >= 1:
			print("MANPIGSTUN refused t=%.2f cooldown %.1f s left dmg=%.0f" % [c, _stagger_ok_at - c, _vuln_dmg])
		_vuln_close("cooldown")
		return
	_start_stagger()


func _start_stagger() -> void:
	var c := now()
	count("stagger")
	if LOG >= 1:
		print("MANPIGSTUN t=%.2f dmg=%.0f need=%.0f (%.1f%% of max) window_t=%.2f/%.1f charge_end=%s state=%s hp=%.0f/%.0f rage_active=%s rage_charge=%s rage_queue=%d flee_owed=%s last_stand=%s circle=%s d=%.1f" % [c, _vuln_dmg, MC.STAGGER_FRAC * e.max_hp, 100.0 * _vuln_dmg / e.max_hp, c - _vuln_t0, MC.VULN_T, _vuln_from, state, e.hp, e.max_hp, str(rage_active), str(rage_charge), rage_queue, str(flee_owed), str(last_stand), str(_circle_on), _tdist()])
	_stagger_ok_at = c + MC.STAGGER_CD
	_vuln_close("stagger")
	# staggered out of a rage's bite / skid / stun: that rage's charge has played (the gate lets go)
	if rage_active and rage_charge:
		_end_rage("stagger")
	rage_charge = false
	_pursue_t = 0.0
	# the last stand: a stagger ends the circle (the next one comes after MC.CIRCLE_AFTER_NEXT attacks)
	if _circle_on:
		_circle_on = false
		_c_after = ""
		ls_attacks = 0
		if _circle_rage:
			_circle_rage = false
			_end_rage("circle-stagger")
		count("circle_end_stagger")
		if LOG >= 1:
			print("MANPIGCIRCLE end t=%.2f why=stagger cuts=%d" % [c, circle_cuts])
	hv = Vector3.ZERO
	_stag_o = e.global_position
	_stag_back = -flat(fwd()).normalized()
	_stag_blocked = 0
	# room behind him: with less than the clip's 0.86 m (a wall, a ledge, the navmesh edge) the stagger starts later in the
	# clip, so the steps he does take all carry him back (backed against a wall the old one shuffled its feet on the spot)
	var total := stagger_root(60.0) * MC.SCALE
	var room := _stagger_room(total)
	var f0 := 0
	if room < total - 0.02:
		while f0 < MC.STAGGER_MIN_START and total - stagger_root(float(f0)) * MC.SCALE > room:
			f0 += 1
	_stag_done = stagger_root(float(f0)) * MC.SCALE
	_stag_f0 = f0
	if LOG >= 1:
		print("MANPIGSTUN room=%.2f m of %.2f start_frame=%d" % [room, total, f0])
	_play_from = float(f0) / MC.FPS
	_set_state("STAGGER", MC.FRAMES["stun_stagger"] / MC.FPS, [f0])
	st_t = float(f0) / MC.FPS


## How far he can stagger straight back (m, up to `want`): floor and navmesh under each step, nothing in the way at knee
## and chest height.
func _stagger_room(want: float) -> float:
	var o := e.global_position
	var d := 0.0
	while d < want:
		var nd := minf(d + 0.1, want)
		var probe := o + _stag_back * (nd + MC.CAP_RADIUS + 0.15)
		var cp := NavigationServer3D.map_get_closest_point(e.get_world_3d().navigation_map, probe)
		if not _floor_at(probe) or flat(cp - probe).length() >= 0.6 or absf(cp.y - o.y) >= 0.8:
			break
		var blocked := false
		for h in [0.4, 1.0]:
			if not _ray(o + Vector3.UP * h, o + Vector3.UP * h + _stag_back * (nd + MC.CAP_RADIUS), Game.L_WORLD | Game.L_BUILD).is_empty():
				blocked = true
		if blocked:
			break
		d = nd
	return d


## stun_stagger's root motion at clip frame f (armature u, backward).
static func stagger_root(f: float) -> float:
	var r: Array = MC.STAGGER_ROOT
	var i := clampi(int(floor(f)), 0, r.size() - 1)
	var j := mini(i + 1, r.size() - 1)
	return lerpf(float(r[i]), float(r[j]), clampf(f - float(i), 0.0, 1.0))


## The stagger: facing fixed, the body carried backward along MC.STAGGER_ROOT (x SCALE); a step that would leave the
## floor or the navmesh is skipped (he staggers on the spot), and move_and_slide keeps him out of walls.
func _stagger(delta: float) -> void:
	var want := stagger_root(st_t * MC.FPS) * MC.SCALE
	var step := want - _stag_done
	_stag_done = want
	hv = Vector3.ZERO
	if step > 0.0001 and delta > 0.0:
		var probe := e.global_position + _stag_back * (step + MC.CAP_RADIUS + 0.15)
		var cp := NavigationServer3D.map_get_closest_point(e.get_world_3d().navigation_map, probe)
		if _floor_at(probe) and flat(cp - probe).length() < 0.6 and absf(cp.y - e.global_position.y) < 0.8:
			hv = _stag_back * (step / delta)
		else:
			_stag_blocked += 1
	if st_t >= st_dur:
		_after_stagger()


func _after_stagger() -> void:
	swipe_cd = maxf(swipe_cd, 0.4)
	# the rage the stagger's damage owed waits a little longer (he hunts and may swipe first), so the relief is not
	# always closed by the same point-blank scream-and-charge
	_rage_hold_until = now() + randf_range(MC.STAGGER_RAGE_HOLD.x, MC.STAGGER_RAGE_HOLD.y)
	if LOG >= 1:
		print("MANPIGSTUN end t=%.2f moved=%.2f m (clip %.2f from frame %d) blocked_ticks=%d hp=%.0f rage_queue=%d flee_owed=%s" % [now(), flat(e.global_position - _stag_o).length(), (stagger_root(60.0) - stagger_root(float(_stag_f0))) * MC.SCALE, _stag_f0, _stag_blocked, e.hp, rage_queue, str(flee_owed)])
	if flee_owed and rage_queue <= 0 and not rage_active and not last_stand and not Net.alive_players().is_empty():
		_start_flee()
		return
	_set_state("HUNT")          # (a rage owed starts from here: _maybe_rage)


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
	if _var_clip != "" and not state in ["IDLE", "STALK"]:
		_var_clip = ""
	if state in ["HUNT", "STALK"] and _var_clip == "":
		# the gallop (the last stand's lope, the stalk's lope) or the knuckle-walk, by the ground speed
		var run := spd > (3.0 if _clip_now == "charge_run" else 4.0)
		_play("charge_run" if run else ("walk" if spd > 0.15 else "idle"))
	elif state == "IDLE" and _var_clip == "":
		_play("idle")
	elif state == "CIRCLE" and not _clip_now in ["charge_windup", "charge_run"]:
		_play("charge_run")
	elif state == "CIRCLE" and _clip_now == "charge_windup" and e.puppet and st_t >= _c_drop:
		_play("charge_run")
	if model.has_method("set_locomotion"):
		model.set_locomotion(spd, yaw_rate)
	if model.has_method("set_mood"):
		model.set_mood(_mood())
	# the head: on the target; wide in the circle and on the flee's glances back
	_glance_t -= delta
	_glance_on -= delta
	if _glance_t <= 0.0:
		_glance_t = randf_range(1.6, 2.6)
		_glance_on = 0.5
	var look: Node3D = target
	if state in ["FLEE", "STALK"]:
		look = _near if _alive(_near) else target
	if state == "FLEE" and _glance_on <= 0.0:
		look = null
	if _alive(look) and state != "DEAD":
		if model.has_method("set_aim"):
			model.set_aim(look.global_position + Vector3.UP * 1.4, state in ["CIRCLE", "FLEE"])
	elif model.has_method("clear_aim"):
		model.clear_aim()
	# the head sphere follows the head (between the Head bone and the snout); the capsule follows the pose
	if model.has_method("bone_world"):
		var hw: Vector3 = (model.bone_world("Head") + model.snout_world()) * 0.5
		head_shape.position = e.to_local(hw)
	var h := 1.6
	if state in FOURS or state == "STUN" or _clip_now in ["charge_run", "charge_windup"]:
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
		"step1", "step2", "step3", "step4", "step5":
			amt = 0.3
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
	if _vuln_until > 0.0 and now() < _vuln_until:
		_vuln_dmg += final           # (the requested damage: the rage gate never hides a stagger)
	var hp0: float = e.hp
	var marks0 := marks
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
	# a 25 % mark crossed (on the gated health: one at most a hit): a retreat is owed (none in the last stand)
	if flee_marks < MC.FLEE_MARKS and nhp < e.max_hp * (1.0 - MC.FLEE_STEP * float(flee_marks + 1)):
		flee_marks += 1
		if not last_stand:
			flee_owed = true
		count("fleemark")
		if LOG >= 1:
			print("MANPIGFLEEMARK t=%.2f mark=%d (%d%%) hp=%.0f/%.0f owed=%s last_stand=%s state=%s rage_queue=%d rage_active=%s" % [now(), flee_marks, 100 - flee_marks * 25, nhp, e.max_hp, str(flee_owed), str(last_stand), state, rage_queue, str(rage_active)])
	if state == "STALK":
		if marks > marks0:
			_stalk_hurt_rage()
		else:
			_slink_req = true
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
		if LOG >= 1 and model.has_signal("clip_finished"):
			var m := model
			m.clip_finished.connect(func(c: String) -> void:
				if c != "death" or not is_instance_valid(m) or not m.has_method("bone_world"):
					return
				var fy: float = m.global_position.y
				var parts := []
				for b in ["Hip", "Spine02", "Head", "L_Hand", "R_Hand", "L_ToeBase", "R_ToeBase"]:
					parts.append("%s=%.2f" % [b, (m.bone_world(b) as Vector3).y - fy])
				print("MANPIGDEATHPOSE t=%.2f clip_t=%.2f/%.2f above_floor_m %s" % [now(), m.clip_time(), m.clip_length("death"), " ".join(parts)]))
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
		"flee":
			_puppet_state("FLEE")
			stalk_dur = float(data[1]) / 1000.0 if data.size() > 1 else 0.0
			_voc("retreat_scream")
		"stalk":
			_puppet_state("STALK")
		"stalkscream":
			_voc("stalk_scream")
			_var_clip = "idle_stare"
			_play("idle_stare", true)
		"return":
			_puppet_state("RETURN")
			_sq()
		"circle":
			_puppet_state("CIRCLE")
			st_t = 0.0
			var mode: int = int(data[2]) if data.size() > 2 else 0
			circle_dir = float(data[1]) if data.size() > 1 else 1.0
			_circle_clip(mode)
			if mode == 0:
				_voc("circle_scream")
		"cut":
			_sq()
		"reverse":
			pass                    # (the SKID's state event plays it; logged)
		"laststand":
			last_stand = data.size() > 0 and int(data[0]) == 1
		_:
			var code: int = int(data[0]) if data.size() > 0 else -1
			if code >= 0 and code < STATES.size():
				if STATES[code] == "STAGGER" and data.size() > 1 and int(data[1]) > 0:
					_play_from = float(data[1]) / MC.FPS       # (the host's short stagger)
				_puppet_state(STATES[code])


func _puppet_state(s: String) -> void:
	_flag_state = ""
	if s == state and not s in ["TURN_L", "TURN_R"]:
		_play_from = -1.0
		return
	state = s
	st_t = 0.0
	_var_clip = ""
	var clip := _state_clip(s)
	if clip != "":
		_play(clip, true)


func flags_out() -> int:
	return maxi(STATES.find(state), 0) & 31


func net_flags(f: int) -> void:
	var s: String = STATES[clampi(f & 31, 0, STATES.size() - 1)]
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
		e.global_position += to * minf(1.0, delta * (20.0 if state in ["CHARGE_RUN", "FLEE", "RETURN", "CIRCLE"] else 12.0))
	e.rotation.y = lerp_angle(e.rotation.y, e.net_yaw, minf(1.0, delta * 12.0))
	hv = flat(e.net_vel)
	if _var_clip != "" and st_t > 0.0 and state in ["IDLE", "STALK"] and model.has_method("clip_time") and model.clip == _var_clip and model.clip_time() >= MC.FRAMES[_var_clip] / MC.FPS - 0.01:
		_var_clip = ""
	if not _alive(target) or randf() < delta:
		_pick_target(1.0)
	_animate(delta)


# ================================================================ v3: retreats, stalking, the last stand

var _lope_on := false


## Debug presets (--manpigfrac): health and the marks above it, nothing owed.
func _dbg_first() -> void:
	if dbg_frac > 0.0 and dbg_frac < 1.0:
		e.hp = e.max_hp * dbg_frac
		while marks < MC.RAGE_MARKS and e.hp < _mark_hp(marks + 1):
			marks += 1
		while flee_marks < MC.FLEE_MARKS and e.hp < e.max_hp * (1.0 - MC.FLEE_STEP * float(flee_marks + 1)):
			flee_marks += 1
		if LOG >= 1:
			print("MANPIGDBG frac=%.2f hp=%.0f marks=%d flee_marks=%d" % [dbg_frac, e.hp, marks, flee_marks])


func _mood() -> String:
	match state:
		"IDLE", "SPAWN", "":
			return "calm"
		"HUNT", "TURN_L", "TURN_R":
			if e.puppet:
				var lp: Node3D = Game.player
				return "prowl" if lp == null or lp.global_position.distance_to(e.global_position) > 12.0 else "fight"
			return "prowl" if (_tdist() > 12.0 or _nolos_t > 2.0) else "fight"
		"STALK":
			return "stalk"
		"FLEE":
			return "flee"
		"RETURN":
			return "return"
		"CIRCLE":
			return "circle"
	return "fight"


# ---------------------------------------------------------------- map / navmesh helpers

func _map() -> Object:
	return Game.main.get("map") if Game.main != null else null


func _map_key() -> int:
	var m := _map()
	return m.get_instance_id() if m != null else 0


func _room(p: Vector3) -> String:
	var m := _map()
	if m != null and m.has_method("room_at"):
		return str(m.room_at(p))
	return ""


func _map_consts() -> Dictionary:
	var m := _map()
	if m == null or m.get_script() == null:
		return {}
	return (m.get_script() as Script).get_script_constant_map()


func _route(a: Vector3, b: Vector3) -> PackedVector3Array:
	var nm: RID = e.get_world_3d().navigation_map
	var ca := NavigationServer3D.map_get_closest_point(nm, a)
	var cb := NavigationServer3D.map_get_closest_point(nm, b)
	return NavigationServer3D.map_get_path(nm, ca, cb, true, 1)


static func _plen(p: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, p.size()):
		l += p[i].distance_to(p[i - 1])
	return l


## Route length a -> b, or 1e9 when the route doesn't get there.
func _route_len(a: Vector3, b: Vector3) -> float:
	var p := _route(a, b)
	if p.is_empty() or flat(p[p.size() - 1] - b).length() > 1.5:
		return 1e9
	return _plen(p)


func _nav_off(p: Vector3) -> float:
	var c := NavigationServer3D.map_get_closest_point(e.get_world_3d().navigation_map, p)
	return flat(c - p).length()


## Can any alive player see the point (a clear ray from the eye to its chest or head height, within SEE_D)?
func _seen_at(p: Vector3) -> bool:
	for pl in Net.alive_players():
		var eye := (pl as Node3D).global_position + Vector3.UP * 1.6
		if eye.distance_to(p) > MC.SEE_D:
			continue
		for h in [1.15, 1.9]:
			if Game.raycast(eye, p + Vector3.UP * h, Game.L_WORLD, []).is_empty():
				return true
	return false


## Every 0.25 s while he keeps his distance: the nearest player, whether he is seen, the route distance.
func _sense(delta: float) -> void:
	_seen_t -= delta
	_nd_t -= delta
	if seen:
		unseen_t = 0.0
		_seen_frac.x += delta
	else:
		unseen_t += delta
	_seen_frac.y += delta
	if _seen_t > 0.0:
		return
	_seen_t = 0.25
	_near = null
	_near_d = 1e9
	for pl in Net.alive_players():
		var dd := (pl as Node3D).global_position.distance_to(e.global_position)
		if dd < _near_d:
			_near_d = dd
			_near = pl
	seen = _seen_at(e.global_position)
	if _nd_t <= 0.0:
		_nd_t = 0.5
		nd = 1e9
		for pl in Net.alive_players():
			if (pl as Node3D).global_position.distance_to(e.global_position) < 50.0:
				nd = minf(nd, _route_len(e.global_position, (pl as Node3D).global_position))
			else:
				nd = minf(nd, (pl as Node3D).global_position.distance_to(e.global_position) * 1.2)


## Steer along the navmesh route to gp at up to spd, turning at up to turn deg/s (slower round a sharp corner;
## it never runs off an edge). Tracks progress for the stuck check (_mv_fail).
func _follow(gp: Vector3, spd: float, turn: float, delta: float) -> float:
	if repath_t <= 0.0 or path.is_empty() or flat(_path_goal - gp).length() > 1.5:
		repath_t = MC.REPATH
		path = _route(e.global_position, gp)
		path_i = 1 if path.size() > 1 else 0
		_path_goal = gp
	var reach := 0.6 + spd * 0.1
	while path_i < path.size() - 1 and flat(path[path_i] - e.global_position).length() < reach:
		path_i += 1
	var aim := gp if path.is_empty() else path[mini(path_i, path.size() - 1)]
	var to := flat(aim - e.global_position)
	var rem := flat(gp - e.global_position).length()
	var err := rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI)) if to.length() > 0.05 else 0.0
	e.rotation.y += deg_to_rad(clampf(err, -turn * delta, turn * delta))
	var sp := spd * clampf(cos(deg_to_rad(err)), 0.3, 1.0)
	if absf(err) > 45.0 and spd > 4.5:
		sp = minf(sp, 4.5)
	if absf(err) > 100.0:
		sp = minf(sp, 1.2)
	if rem < 0.4:
		sp = 0.0
	if sp > 2.5 and not _floor_at(e.global_position + fwd() * 3.0):
		sp = 0.8                      # (no floor ahead: the pit's edge; it creeps and repaths)
		repath_t = 0.0
	hv = hv.move_toward(fwd() * sp, (MC.RUN_ACCEL * 0.5 if sp > hv.length() else 16.0) * delta)
	_mv_want = sp
	# the stuck check: once a second, did it move?
	_mv_t += delta
	if _mv_t >= 1.0:
		var moved := flat(e.global_position - _mv_ref).length()
		_mv_ref = e.global_position
		if _mv_want > 1.0 and moved < 0.5 * _mv_t:
			_mv_fail += 1
			if LOG >= 1:
				print("MANPIGSTUCK t=%.2f state=%s sub=%s at %s fails=%d" % [now(), state, sub, str(e.global_position.snapped(Vector3.ONE * 0.1)), _mv_fail])
			if _mv_fail >= 2 and _side_t <= 0.0:
				_side_t = 0.8
				_side_dir = e.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
			if _mv_fail >= 10:
				_mv_fail = 0
				_relocate()
		else:
			_mv_fail = 0
		_mv_t = 0.0
	if _side_t > 0.0 and _side_dir != Vector3.ZERO:
		hv = hv.move_toward(_side_dir * 2.0, 20.0 * delta)
	return rem


# ---------------------------------------------------------------- hide points

## The candidates: a 3 m grid over the map, kept where there's navmesh, floor, room for his body, in a real
## room (not the pit's walkways, not a passage, not a dead end: two exits or more). Built in slices.
func _hide_build(budget: int) -> void:
	var key := _map_key()
	if _hide_key != key:
		if now() < _hide_retry:
			return
		_hide_key = key
		_hide = []
		_hide_i = 0
		var mc := _map_consts()
		if Game.map_id == MC.MAP:
			_hide_rect = MC.HIDE_RECT
		else:
			_hide_rect = Rect2(e.global_position.x - 60.0, e.global_position.z - 60.0, 120.0, 120.0)
		_hide_nx = int(_hide_rect.size.x / MC.HIDE_GRID) + 1
		_hide_n = _hide_nx * (int(_hide_rect.size.y / MC.HIDE_GRID) + 1)
		_hide_exits = {}
		if mc.has("ROOMS") and mc.has("DOORS"):
			for id in mc["ROOMS"]:
				var rr: Rect2 = (mc["ROOMS"][id]["r"] as Rect2).grow(0.6)
				var n := 0
				for d in mc["DOORS"]:
					if (d["r"] as Rect2).intersects(rr):
						n += 1
				_hide_exits[id] = [n, mc["ROOMS"][id].has("pass"), str(mc["ROOMS"][id].get("zone", ""))]
		if _hide_cyl == null:
			_hide_cyl = CylinderShape3D.new()
			_hide_cyl.radius = 0.9
			_hide_cyl.height = 1.8
	if _hide_i < 0:
		return
	var nm: RID = e.get_world_3d().navigation_map
	var space := e.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _hide_cyl
	q.collision_mask = Game.L_WORLD | Game.L_BUILD
	var k := 0
	while _hide_i < _hide_n and k < budget:
		var gx := _hide_rect.position.x + float(_hide_i % _hide_nx) * MC.HIDE_GRID
		var gz := _hide_rect.position.y + float(_hide_i / _hide_nx) * MC.HIDE_GRID
		_hide_i += 1
		k += 1
		var p := Vector3(gx, 0.0, gz)
		var c := NavigationServer3D.map_get_closest_point(nm, p)
		if flat(c - p).length() > 0.4 or absf(c.y - p.y) > 0.8:
			continue
		var fl := Game.raycast(c + Vector3.UP * 1.0, c + Vector3.DOWN * 1.2, Game.L_WORLD | Game.L_BUILD, [])
		if fl.is_empty() or absf((fl.position as Vector3).y - p.y) > 0.3:
			continue
		c = fl.position
		q.transform = Transform3D(Basis(), c + Vector3.UP * 1.0)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var room := _room(c)
		var fr := false
		if not _hide_exits.is_empty():
			if room == "" or room in PIT_ROOMS or not _hide_exits.has(room):
				continue
			var info: Array = _hide_exits[room]
			if info[1] or int(info[0]) < 2:
				continue
			fr = info[2] == "freezer"
		_hide.append([c, room, fr])
	if _hide_i >= _hide_n:
		_hide_i = -1
		if LOG >= 1:
			var per := {}
			for h in _hide:
				per[h[1]] = int(per.get(h[1], 0)) + 1
			var dead := []
			for id in _hide_exits:
				if int(_hide_exits[id][0]) < 2 or _hide_exits[id][1] or id in PIT_ROOMS:
					dead.append(id)
			print("MANPIGHIDE t=%.2f built %d candidates (grid %d) per room %s excluded %s" % [now(), _hide.size(), _hide_n, str(per), str(dead)])
		if _hide.size() < 20:
			_hide_key = -1            # (the navmesh wasn't ready: build again in 5 s)
			_hide_retry = now() + 5.0


## A point to hide at or to peek from: kind "flee" (22-30 m by route, the far side, out of sight), "stalk"
## (15-30 m, out of sight), "slink" (as stalk, away from the nearest player at once), "peek" (18-28 m, in
## sight, with a hidden candidate within 5 m). Null when there is nowhere (cornered).
func _pick_hide(kind: String) -> Variant:
	if _hide_i >= 0 or _hide_key != _map_key():
		for i in 40:
			_hide_build(256)
			if _hide_i < 0 and _hide_key == _map_key():
				break
	var players := Net.alive_players()
	if players.is_empty() or _hide.is_empty():
		return null
	var me := e.global_position
	var cen := Vector3.ZERO
	for pl in players:
		cen += (pl as Node3D).global_position
	cen /= float(players.size())
	var threat: Vector3 = _near.global_position if _alive(_near) else cen
	var band := MC.FLEE_BAND if kind == "flee" else (Vector2(18.0, 28.0) if kind == "peek" else MC.STALK_BAND)
	# passes: hidden in the band; hidden in a wider band (out of the big open halls); in sight in the band;
	# anywhere 10-40 m; anywhere he can reach 8-60 m off (a peek: in the band, then 14-32 m)
	for pass_i in 5:
		var lo := band.x
		var hi := band.y
		var need_hidden := kind != "peek"
		if pass_i == 1:
			lo = minf(lo, 14.0)
			hi = maxf(hi, 40.0)
		elif pass_i == 2:
			lo = minf(lo, 15.0)
			need_hidden = false
		elif pass_i == 3:
			lo = 10.0
			hi = 40.0
			need_hidden = false
		elif pass_i == 4:
			lo = 8.0
			hi = 60.0
			need_hidden = false
		if kind == "peek" and pass_i == 1:
			lo = 14.0
			hi = 32.0
		var pool: Array = []
		for h in _hide:
			var p: Vector3 = h[0]
			var dmin := 1e9
			for pl in players:
				dmin = minf(dmin, flat((pl as Node3D).global_position - p).length())
			if dmin < lo - 9.0 or dmin > hi + 2.0:
				continue
			var near_last := false
			for lp in _last_pts:
				if flat(lp - p).length() < 6.0:
					near_last = true
			if near_last or flat(p - me).length() < 4.0:
				continue
			if pass_i <= 1 and kind == "flee" and flat(p - me).dot(flat(me - cen)) <= 0.0:
				continue
			if pass_i <= 1 and kind == "slink" and flat(p - me).dot(flat(me - threat)) <= 0.0:
				continue
			# (sight first: rays are cheap, routes aren't) a peek point has to be in sight, a hiding place not
			if (kind == "peek" or need_hidden) and _seen_at(p) != (kind == "peek"):
				continue
			pool.append(h)
		pool.shuffle()
		var best = null
		var best_s := -1e9
		var tops: Array = []
		var n := 0
		var tried := 0
		for h in pool:
			if n >= 12 or tried >= 30:
				break
			tried += 1
			var p: Vector3 = h[0]
			# reachable from him, never over the pit, (fleeing / slinking) never past a player
			var rp := _route(me, p)
			if rp.is_empty() or flat(rp[rp.size() - 1] - p).length() > 1.0:
				continue
			n += 1
			var rpen := _route_pen(rp, players)
			if rpen < 0.0:
				continue
			# and the players can get there: the route from the nearest one is in the band
			var rd := 1e9
			for pl in players:
				rd = minf(rd, _route_len((pl as Node3D).global_position, p))
			if rd < lo or rd > hi:
				continue
			var vis := _seen_at(p)
			if kind == "peek":
				if not vis:
					continue
				var nb = _hidden_near(p)
				if nb == null:
					continue
			elif need_hidden and vis:
				continue
			var sc := (2.0 if not vis else 0.0) + 0.3 * (1.0 - absf(rd - 22.0) / 8.0) - (rpen if kind != "peek" else 0.0)
			for pl in players:
				if _room((pl as Node3D).global_position) == h[1]:
					sc -= 0.5
			if h[2]:
				sc -= 0.6 * randf()          # (the dark freezer: sometimes, not every time)
			sc += randf() * 0.2
			tops.append([sc, p, rd, vis])
			if sc > best_s:
				best_s = sc
				best = [p, rd, vis]
		if best != null:
			tops.sort_custom(func(a, b) -> bool: return a[0] > b[0])
			if tops.size() > 1 and randf() < 0.2:
				var t2: Array = tops[randi() % mini(3, tops.size())]
				best = [t2[1], t2[2], t2[3]]
			if LOG >= 1:
				print("MANPIGSTALK t=%.2f pick kind=%s pass=%d at %s room=%s route=%.1f seen=%s pool=%d" % [now(), kind, pass_i, str((best[0] as Vector3).snapped(Vector3.ONE * 0.1)), _room(best[0]), best[1], str(best[2]), pool.size()])
			_last_pts.push_front(best[0])
			if _last_pts.size() > 2:
				_last_pts.pop_back()
			if kind == "peek":
				var nb2 = _hidden_near(best[0])
				_peek_nb = nb2 if nb2 != null else best[0]
			return best[0]
		if kind == "peek" and pass_i >= 1:
			return null                  # (a peek is optional)
	# the pens' spawn points, reachable and 15 m+ from everyone
	if Game.waves != null:
		for sp in Game.waves.manpig_points():
			var ok := _route_len(me, sp) < 1e8
			for pl in players:
				if (pl as Node3D).global_position.distance_to(sp) < 15.0:
					ok = false
			if ok:
				if LOG >= 1:
					print("MANPIGSTALK t=%.2f pick kind=%s fallback pens %s" % [now(), kind, str(sp)])
				return sp
	return null


## A route's cost: -1 if it crosses the pit's walkways or runs right through a player (2.5 m, past its first
## 4 m), else 1 for passing within 6 m of one (it would be seen going by), 0 for a clean one.
func _route_pen(rp: PackedVector3Array, players: Array) -> float:
	var acc := 0.0
	var pen := 0.0
	for i in range(1, rp.size()):
		var a := rp[i - 1]
		var b := rp[i]
		var seg := a.distance_to(b)
		var steps := maxi(1, int(seg / 1.5))
		for j in steps + 1:
			var q := a.lerp(b, float(j) / float(steps))
			if _room(q) in PIT_ROOMS:
				return -1.0
			if acc + seg * float(j) / float(steps) > 4.0:
				for pl in players:
					var dp := flat((pl as Node3D).global_position - q).length()
					if dp < 2.5:
						return -1.0
					if dp < 6.0:
						pen = 1.0
		acc += seg
	return pen


func _hidden_near(p: Vector3) -> Variant:
	var best = null
	var bd := 1e9
	for h in _hide:
		var d := flat((h[0] as Vector3) - p).length()
		if d > 0.5 and d <= 5.0 and d < bd and not _seen_at(h[0]):
			bd = d
			best = h[0]
	return best


# ---------------------------------------------------------------- FLEE

## A retreat owed starts once he is between actions and no rage is owed or playing.
func _maybe_flee() -> void:
	if not flee_owed or rage_active or rage_queue > 0 or last_stand or _circle_on:
		return
	if not state in ["IDLE", "HUNT", "TURN_L", "TURN_R"] or Net.alive_players().is_empty():
		return
	_start_flee()


func _start_flee() -> void:
	flee_owed = false
	retreats += 1
	count("flee")
	var w: int = Game.waves.wave if Game.waves != null else 0
	if dbg_seed != 0:            # --manpigseed: reproducible debug runs
		stalk_rng.seed = hash([e.net_id, w, retreats, dbg_seed])
	else:                        # a real game: a fresh random length every retreat (host only; guests get it in the event)
		stalk_rng.randomize()
	stalk_dur = dbg_stalk if dbg_stalk > 0.0 else stalk_rng.randf_range(MC.STALK_DUR.x, MC.STALK_DUR.y)
	_seen_t = 0.0
	_nd_t = 0.0
	unseen_t = 0.0
	_sense(0.0)
	var g = _pick_hide("flee")
	_goal_fails = 0
	_set_goal(g, "flee")
	_flee_t0 = now()
	_away_t0 = now()
	_seen_frac = Vector2.ZERO
	sub = "wheel"
	sub_t = 0.0
	_lope_on = false
	_var_clip = ""
	if LOG >= 1:
		print("MANPIGFLEE start t=%.2f n=%d hp=%.0f (%.0f%%) goal=%s route=%.1f stalk_dur=%.2f seed=%d nearest=%.1f" % [now(), retreats, e.hp, 100.0 * e.hp / e.max_hp, str(goal.snapped(Vector3.ONE * 0.1)), _route_len(e.global_position, goal), stalk_dur, dbg_seed, _near_d])
	_set_state("FLEE", 0.0, [int(stalk_dur * 1000.0), retreats])
	_voc("retreat_scream")


func _set_goal(g, kind: String) -> void:
	if g == null:
		# (nowhere listed: straight away from the players, onto the navmesh)
		var away := flat(e.global_position - (_near.global_position if _alive(_near) else e.global_position - fwd()))
		g = NavigationServer3D.map_get_closest_point(e.get_world_3d().navigation_map, e.global_position + away.normalized() * 20.0)
		if LOG >= 1:
			print("MANPIGSTALK t=%.2f pick kind=%s none: away %s" % [now(), kind, str((g as Vector3).snapped(Vector3.ONE * 0.1))])
	goal = g
	_goal_kind = kind
	path = PackedVector3Array()
	repath_t = 0.0


func _flee(delta: float) -> void:
	if sub == "wheel":
		# turn tail: a spin toward the route's first leg while the gallop builds
		if path.is_empty() or repath_t <= 0.0:
			repath_t = MC.REPATH
			path = _route(e.global_position, goal)
			path_i = 1 if path.size() > 1 else 0
			_path_goal = goal
		var to := flat((path[path_i] if path_i < path.size() else goal) - e.global_position)
		var err := rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI)) if to.length() > 0.05 else 0.0
		e.rotation.y += deg_to_rad(clampf(err, -MC.FLEE_WHEEL_RATE * delta, MC.FLEE_WHEEL_RATE * delta))
		var sp := 4.0 * clampf(sub_t / MC.FLEE_WHEEL_T, 0.0, 1.0) * clampf(cos(deg_to_rad(err)), 0.0, 1.0)
		hv = hv.move_toward(fwd() * sp, 20.0 * delta)
		if sub_t >= MC.FLEE_WHEEL_T:
			sub = "run"
			sub_t = 0.0
		return
	var rem := _follow(goal, MC.FLEE_SPEED, MC.FLEE_TURN, delta)
	_want = MC.FLEE_SPEED
	if _mv_fail >= 2:
		_mv_fail = 0
		_goal_fails += 1
		if _goal_fails >= 2:
			_start_stalk("stuck")
			return
		_set_goal(_pick_hide("flee"), "flee")
	if rem < 1.5:
		_start_stalk("arrived")
	elif st_t >= MC.FLEE_MAX:
		_start_stalk("time")
	elif unseen_t >= MC.FLEE_SETTLE and nd >= MC.FLEE_SETTLE_D and st_t > 1.5:
		_start_stalk("settled")


# ---------------------------------------------------------------- STALK

func _start_stalk(why: String) -> void:
	if LOG >= 1:
		print("MANPIGFLEE end t=%.2f reason=%s after %.2f s at %s nd=%.1f seen=%s" % [now(), why, now() - _flee_t0, str(e.global_position.snapped(Vector3.ONE * 0.1)), nd, str(seen)])
	count("stalk")
	_picks = 0
	_peeked = false
	_screams = 0
	_scream_t = randf_range(MC.STALK_SCREAM_FIRST.x, MC.STALK_SCREAM_FIRST.y)
	_slink_cd = 1.0
	_slink_req = false
	_lope_on = false
	_seen_frac = Vector2.ZERO
	_set_state("STALK", stalk_dur)
	if LOG >= 1:
		print("MANPIGSTALK start t=%.2f dur=%.2f n=%d" % [now(), stalk_dur, retreats])
	if why == "settled" and flat(goal - e.global_position).length() > 3.0:
		_stalk_move(goal, _goal_kind)         # (settled early, out of sight: he walks the rest of the way)
	else:
		_stalk_hold()


func _stalk_hold() -> void:
	sub = "hold"
	sub_t = 0.0
	_hold_dur = randf_range(MC.STALK_HOLD.x, MC.STALK_HOLD.y)
	idle_var_t = randf_range(MC.STALK_VAR.x * 0.5, MC.STALK_VAR.y * 0.6)


func _stalk_move(p: Vector3, kind: String) -> void:
	_set_goal(p, kind)
	sub = "move"
	sub_t = 0.0
	_var_clip = ""
	_mv_fail = 0
	var far := _route_len(e.global_position, p) >= 10.0
	_lope_on = far and not seen


func _end_stalk(why: String, to: String) -> void:
	if LOG >= 1:
		print("MANPIGSTALK end t=%.2f reason=%s len=%.2f dur=%.2f picks=%d peeked=%s screams=%d seen_frac=%.2f nd=%.1f" % [now(), why, st_t, stalk_dur, _picks, str(_peeked), _screams, _seen_frac.x / maxf(_seen_frac.y, 0.01), nd])
	count("stalk_end_" + why)
	_var_clip = ""
	_lope_on = false
	if to == "RETURN":
		_start_return(why)
	elif to == "HUNT":
		_reengage(why)
	else:
		_set_state(to)


## A rage queued by a hit while he stalks: he comes back (straight at you if you're close and he can see you).
func _stalk_hurt_rage() -> void:
	if _alive(_near) and _near_d < 18.0 and _ray(chest(), _near.global_position + Vector3.UP * 1.2).is_empty():
		_end_stalk("hurt-rage", "HUNT")
	else:
		_end_stalk("hurt-rage", "RETURN")


func _stalk(delta: float) -> void:
	if st_t >= stalk_dur:
		_end_stalk("timer", "RETURN" if not Net.alive_players().is_empty() else "IDLE")
		return
	if _var_clip != "" and st_t >= _var_end:
		_var_clip = ""
	var players := Net.alive_players()
	if players.is_empty():
		hv = hv.move_toward(Vector3.ZERO, 6.0 * delta)
		return
	# cornered: a player walked right up to him
	if nd < MC.STALK_CORNER_D and _alive(_near) and _ray(chest(), _near.global_position + Vector3.UP * 1.2).is_empty():
		_end_stalk("cornered", "HUNT")
		return
	# too close (or seen and close, or shot): slink off somewhere else, out of sight
	if sub != "scream" and _slink_cd <= 0.0 and (_slink_req or nd < MC.STALK_SLINK_D or (seen and _near_d < MC.STALK_SLINK_SEEN_D)):
		_slink_cd = MC.STALK_SLINK_CD
		_slink_req = false
		count("slink")
		var g = _pick_hide("slink")
		if g == null:
			_end_stalk("cornered", "HUNT")
			return
		if LOG >= 1:
			print("MANPIGSTALK t=%.2f slink nd=%.1f near=%.1f seen=%s" % [now(), nd, _near_d, str(seen)])
		_stalk_move(g, "slink")
		_lope_on = not seen or _near_d > 8.0
		return
	_slink_req = false
	# the distant scream
	_scream_t -= delta
	if _scream_t <= 0.0 and _screams < MC.STALK_SCREAM_MAX and sub in ["hold", "move", "peek"] and _near_d >= MC.STALK_SCREAM_MIN_D and (not seen or sub == "peek"):
		_screams += 1
		_scream_t = randf_range(MC.STALK_SCREAM_EVERY.x, MC.STALK_SCREAM_EVERY.y)
		count("stalkscream")
		if LOG >= 1:
			print("MANPIGSTALK t=%.2f scream n=%d at %s near=%.1f seen=%s" % [now(), _screams, str(e.global_position.snapped(Vector3.ONE * 0.1)), _near_d, str(seen)])
		var was := sub
		sub = "scream"
		sub_t = 0.0
		_peek_after = was == "peek"
		_var_clip = "idle_stare"
		_var_end = st_t + MC.FRAMES["idle_stare"] / MC.FPS
		_play("idle_stare", true)
		_voc("stalk_scream")
		_emit("stalkscream", [])
		return
	match sub:
		"hold", "scream", "peek":
			hv = hv.move_toward(Vector3.ZERO, 6.0 * delta)
			_face_near(delta)
			if sub == "hold":
				idle_var_t -= delta
				if idle_var_t <= 0.0 and _var_clip == "":
					idle_var_t = randf_range(MC.STALK_VAR.x, MC.STALK_VAR.y)
					_var_clip = "idle_sniff" if randf() < 0.55 else "idle_stare"
					_var_end = st_t + MC.FRAMES[_var_clip] / MC.FPS
					_play(_var_clip, true)
					_emit("idlevar", [_var_clip])
				if sub_t >= _hold_dur and _var_clip == "":
					_stalk_next()
			elif sub == "peek" and sub_t >= 2.0:
				_stalk_move(_peek_nb, "hide")
				_lope_on = false
			elif sub == "scream" and sub_t >= 2.0:
				if _peek_after:
					_stalk_move(_peek_nb, "hide")
					_lope_on = false
				else:
					_stalk_hold()
					_hold_dur = randf_range(1.0, 2.5)
		"move":
			# lope while far and unseen, creep (knuckle-walk) while close or in sight
			var rem := flat(goal - e.global_position).length()
			if _lope_on and (seen and _near_d < 20.0 or rem < 3.0):
				_lope_on = false
			var spd := MC.STALK_LOPE if _lope_on else MC.STALK_WALK
			rem = _follow(goal, spd, 200.0 if _lope_on else 120.0, delta)
			_want = spd
			if _mv_fail >= 2:
				_mv_fail = 0
				if LOG >= 1:
					print("MANPIGSTALK t=%.2f move blocked: re-pick" % now())
				_stalk_hold()
				_hold_dur = 0.5
				return
			if rem < 1.2 or sub_t > 25.0:
				_lope_on = false
				if _goal_kind == "peek":
					sub = "peek"
					sub_t = 0.0
					_peeked = true
					count("peek")
					if LOG >= 1:
						print("MANPIGSTALK t=%.2f peek at %s near=%.1f seen=%s" % [now(), str(e.global_position.snapped(Vector3.ONE * 0.1)), _near_d, str(seen)])
					_var_clip = "idle_stare"
					_var_end = st_t + MC.FRAMES["idle_stare"] / MC.FPS
					_play("idle_stare", true)
					_emit("idlevar", ["idle_stare"])
				else:
					_stalk_hold()


var _peek_after := false


func _stalk_next() -> void:
	_picks += 1
	var kind := "stalk"
	if _picks % MC.STALK_PEEK_EVERY == 0 or unseen_t > MC.STALK_PEEK_UNSEEN or (stalk_dur >= 25.0 and not _peeked and st_t > stalk_dur * 0.4):
		kind = "peek"
	var g = _pick_hide(kind)
	if g == null and kind == "peek":
		kind = "stalk"
		g = _pick_hide(kind)
	if g == null:
		_stalk_hold()
		return
	_stalk_move(g, kind)


func _face_near(delta: float) -> void:
	if not _alive(_near):
		return
	var err := rad_to_deg(wrapf(yaw_of(flat(_near.global_position - e.global_position)) - e.rotation.y, -PI, PI))
	if absf(err) > MC.TURN_IN_PLACE and _var_clip == "" and sub == "hold":
		_var_clip = "turn_left" if err > 0.0 else "turn_right"
		_var_end = st_t + MC.FRAMES["turn_left"] / MC.FPS
		_play(_var_clip, true)
		_emit("idlevar", [_var_clip])
	var rate := MC.TURN_RATE if _var_clip.begins_with("turn") else 30.0
	e.rotation.y += deg_to_rad(clampf(err, -rate * delta, rate * delta))


# ---------------------------------------------------------------- RETURN

func _start_return(why: String) -> void:
	count("return")
	if LOG >= 1:
		print("MANPIGRETURN start t=%.2f why=%s d=%.1f nd=%.1f rage_queue=%d" % [now(), why, _tdist(), nd, rage_queue])
	_set_state("RETURN", MC.RETURN_MAX)
	_sq()


func _return(delta: float) -> void:
	if not _alive(target):
		_reengage("no target")
		return
	var d := _tdist()
	_follow(target.global_position, MC.RETURN_SPEED, 220.0, delta)
	_want = MC.RETURN_SPEED
	if (d <= MC.RETURN_ENGAGE and los) or d <= MC.RETURN_CLOSE or st_t >= MC.RETURN_MAX:
		_reengage("close" if d <= MC.RETURN_CLOSE else ("sight" if d <= MC.RETURN_ENGAGE and los else "time"))


## Back in the fight: a queued rage opens it, else an ordinary charge at once if he can.
func _reengage(why: String) -> void:
	if LOG >= 1:
		print("MANPIGRETURN end t=%.2f why=%s d=%.1f los=%s rage_queue=%d absent=%.2f" % [now(), why, _tdist(), str(los), rage_queue, now() - _away_t0])
	charge_cd = 0.0
	_charge_check_t = 0.0
	_set_state("HUNT")


# ---------------------------------------------------------------- the last stand

func _alone() -> bool:
	var w = Game.waves
	if w == null or int(w.to_spawn) > 0:
		return false
	for n in get_tree().get_nodes_in_group("enemy"):
		if n != e and is_instance_valid(n) and not n.get("dead"):
			return false
	return true


func _last_stand_tick(delta: float) -> void:
	_ls_t -= delta
	if _ls_t > 0.0:
		return
	_ls_t = 0.5
	var al := _alone()
	if dbg_last >= 0:
		al = dbg_last == 1
	if al:
		_alone_t += 0.5
		_crowd_t = 0.0
	else:
		_crowd_t += 0.5
		_alone_t = 0.0
	var on := last_stand
	if not last_stand and (_alone_t >= MC.LS_ON_T or dbg_last == 1):
		on = true
	elif last_stand and _crowd_t >= MC.LS_OFF_T and dbg_last != 1:
		on = false
	if on == last_stand:
		return
	last_stand = on
	count("laststand_" + ("on" if on else "off"))
	if LOG >= 1:
		print("MANPIGLAST %s t=%.2f hp=%.0f (%.0f%%) state=%s flee_owed=%s" % ["on" if on else "off", now(), e.hp, 100.0 * e.hp / e.max_hp, state, str(flee_owed)])
	_emit("laststand", [1 if on else 0])
	if on:
		_ls_on_at = now()
		flee_owed = false
		ls_attacks = MC.CIRCLE_AFTER if dbg_circle else 0
		if state == "STALK":
			_end_stalk("laststand", "RETURN")
		elif state == "FLEE":
			if LOG >= 1:
				print("MANPIGFLEE end t=%.2f reason=laststand" % now())
			_start_return("laststand")


# ---------------------------------------------------------------- CIRCLE

## The orbit check: a radius (8, then 6.5, then 5.5 m) where 12 of 16 points round the target have floor,
## navmesh and a line to it. 0 when none.
func _orbit_check() -> float:
	if not _alive(target):
		return 0.0
	var tp := target.global_position
	var rm := _room(tp)
	if rm in PIT_ROOMS or (_hide_exits.has(rm) and _hide_exits[rm][1]):
		return 0.0
	var nm: RID = e.get_world_3d().navigation_map
	for r in [8.0, 6.5, MC.CIRCLE_R_MIN]:
		var ok := 0
		for i in 16:
			var a := TAU * float(i) / 16.0
			var p := Vector3(tp.x + cos(a) * r, e.global_position.y, tp.z + sin(a) * r)
			var c := NavigationServer3D.map_get_closest_point(nm, p)
			if flat(c - p).length() > 0.5 or not _floor_at(p):
				continue
			if not _ray(p + Vector3.UP * 1.0, tp + Vector3.UP * 1.2).is_empty():
				continue
			ok += 1
		if ok >= 12:
			return r
	return 0.0


var _circle_rage := false        # this circle is a rage's charge (the first cut-in bite ends the rage)


func _start_circle(r: float) -> void:
	_circle_on = true
	_c_after = ""
	_corridor = false
	_circles += 1
	ls_attacks = 0
	count("circle")
	var rel := flat(e.global_position - target.global_position)
	var tan_ccw := Vector3(-rel.z, 0.0, rel.x).normalized()    # (dir +1: theta increasing)
	var a_ccw := absf(rad_to_deg(fwd().signed_angle_to(tan_ccw, Vector3.UP)))
	var better := 1.0 if a_ccw <= 90.0 else -1.0
	circle_dir = better if randf() < 0.7 else -better
	circle_left = randf_range(MC.CIRCLE_SESSION.x, MC.CIRCLE_SESSION.y)
	circle_cuts = 0
	_c_center = flat(target.global_position)
	_c_r0 = r
	_c_shrink = 0.0
	_c_p = randf_range(4.0, 6.0)
	_c_t = 0.0
	_c_cut_t = randf_range(MC.CIRCLE_CUT_EVERY.x, MC.CIRCLE_CUT_EVERY.y)
	_c_rev_t = randf_range(MC.CIRCLE_REVERSE.x, MC.CIRCLE_REVERSE.y)
	_c_blocks = []
	_tramp_at = {}
	if LOG >= 1:
		print("MANPIGCIRCLE start t=%.2f n=%d R=%.1f dir=%d session=%.1f d=%.1f room=%s since_last_stand=%.1f rage=%s" % [now(), _circles, r, int(circle_dir), circle_left, _tdist(), _room(target.global_position), now() - _ls_on_at, str(_circle_rage)])
	_enter_circle(0)


## mode 0: the first drop (the circle scream), 1: a reversal's drop (windup from frame 8), 2: straight to the orbit.
func _enter_circle(mode: int) -> void:
	sub = "drop" if mode < 2 else "orbit"
	sub_t = 0.0
	_set_state("CIRCLE", 0.0, [int(circle_dir), mode])
	_circle_clip(mode)
	if mode == 2:
		run_speed = maxf(hv.length(), 3.0)
	if mode == 0:
		_voc("circle_scream")


func _circle_clip(mode: int) -> void:
	if mode == 2:
		_clip_now = "charge_run"
		model.play("charge_run")
		_c_drop = 0.0
	else:
		var fours := _clip_now == "rage_scream"     # (the model starts the windup at frame 8 then)
		_clip_now = "charge_windup"
		var from := 0.0 if mode == 0 and not fours else MC.WINDUP_FOURS_FROM / MC.FPS
		model.play("charge_windup", from if from > 0.0 else -1.0)
		_c_drop = MC.FRAMES["charge_windup"] / MC.FPS - from


func _circle_end(why: String, skid := false) -> void:
	_circle_on = false
	ls_attacks = 0             # (the next circle comes after CIRCLE_AFTER_NEXT more attacks)
	if _circle_rage:
		_circle_rage = false
		_end_rage("circle-" + why)
	count("circle_end_" + why)
	if LOG >= 1:
		print("MANPIGCIRCLE end t=%.2f why=%s cuts=%d left=%.1f d=%.1f hp=%.0f (%.0f%%)" % [now(), why, circle_cuts, circle_left, _tdist(), e.hp, 100.0 * e.hp / e.max_hp])
	swipe_cd = 0.0
	if skid and state == "CIRCLE" and sub != "drop":
		_c_after = "end"
		skid_v0 = maxf(hv.length(), 2.0)
		run_dir = fwd()
		rage_charge = false
		_set_state("SKID", MC.FRAMES["skid"] / MC.FPS)
	else:
		_set_state("HUNT")


## After a cut-in's bite / skid / stun / swipe, or a reversal's skid: back to the orbit while the session lasts.
func _circle_resume(from: String) -> void:
	if _c_after == "reverse" and from == "skid":
		_c_after = ""
		circle_dir = -circle_dir
		if LOG >= 1:
			print("MANPIGCIRCLE t=%.2f reverse dir=%d" % [now(), int(circle_dir)])
		_emit("reverse", [int(circle_dir)])
		_enter_circle(1)
		return
	if not _alive(target) or circle_left <= 0.0 or circle_cuts >= MC.CIRCLE_CUTS or rage_queue > 0:
		_circle_end("budget" if circle_left <= 0.0 or circle_cuts >= MC.CIRCLE_CUTS else ("rage" if rage_queue > 0 else "target"))
		return
	_c_cut_t = randf_range(MC.CIRCLE_CUT_EVERY.x, MC.CIRCLE_CUT_EVERY.y)
	_tramp_at[pid_of(target)] = now() + 1.0     # (no trample on the way back out of a cut-in: 2.5 s grace)
	_enter_circle(2 if from in ["bite", "skid"] else 1)


func _circle(delta: float) -> void:
	circle_left -= delta
	if not _alive(target):
		_circle_end("target", true)
		return
	var tp := flat(target.global_position)
	_c_center = _c_center.move_toward(tp, 4.0 * delta)
	if flat(tp - _c_center).length() > MC.CIRCLE_LEAVE_D or _tdist() > MC.CIRCLE_LEAVE_D + 6.0:
		_circle_end("ran")
		return
	if rage_queue > 0:
		_circle_end("rage", true)
		return
	match sub:
		"drop":
			hv = hv.move_toward(Vector3.ZERO, 10.0 * delta)
			var rel := flat(e.global_position - _c_center)
			var tan := Vector3(-rel.z, 0.0, rel.x).normalized() * circle_dir
			var err := rad_to_deg(wrapf(yaw_of(tan) - e.rotation.y, -PI, PI))
			e.rotation.y += deg_to_rad(clampf(err, -180.0 * delta, 180.0 * delta))
			if sub_t >= _c_drop:
				sub = "orbit"
				sub_t = 0.0
				run_speed = 5.5
				_play("charge_run")
		"orbit":
			if circle_left <= 0.0 or circle_cuts >= MC.CIRCLE_CUTS:
				_circle_end("budget")
				return
			_orbit(delta)
		"cut":
			var to := flat(target.global_position - e.global_position)
			var err := rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI))
			e.rotation.y += deg_to_rad(clampf(err, -220.0 * delta, 220.0 * delta))
			run_speed = move_toward(run_speed, 7.0, 20.0 * delta)
			hv = fwd() * run_speed
			if sub_t >= 0.35:
				circle_cuts += 1
				if last_stand:
					ls_attacks += 1
				if _c_kind == "bite":
					bite_target = target
					run_dir = fwd()
					run_t = 0.0
					run_prev_d = 1e9
					_trampled = {}
					rage_charge = _circle_rage
					_circle_rage = false
					_set_state("CHARGE_RUN")
				else:
					sub = "cutswipe"
					sub_t = 0.0
		"cutswipe":
			var to := flat(target.global_position - e.global_position)
			var err := rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI))
			e.rotation.y += deg_to_rad(clampf(err, -220.0 * delta, 220.0 * delta))
			run_speed = move_toward(run_speed, 8.0, 20.0 * delta)
			if to.length() <= 2.9 and absf(err) < 35.0:
				hv = hv.move_toward(Vector3.ZERO, 12.0 * delta)
				var pick := "SWIPE_A" if randf() < 0.7 else "SWIPE_B"
				_swiped = {}
				if LOG >= 1:
					print("MANPIGCIRCLE t=%.2f cut swipe %s d=%.1f" % [now(), pick, to.length()])
				_set_state(pick, MC.FRAMES["swipe_a" if pick == "SWIPE_A" else "swipe_b"] / MC.FPS)
				return
			hv = fwd() * run_speed
			if sub_t > 1.5:
				sub = "orbit"
				sub_t = 0.0


func _orbit(delta: float) -> void:
	_c_t += delta
	_c_shrink = move_toward(_c_shrink, 0.0, 0.5 * delta)
	var r := clampf(_c_r0 + 2.0 * sin(TAU * _c_t / _c_p) - _c_shrink, MC.CIRCLE_R_MIN, MC.CIRCLE_R.y)
	if _c_r0 < 8.0:
		r = clampf(_c_r0 + 1.0 * sin(TAU * _c_t / _c_p) - _c_shrink, MC.CIRCLE_R_MIN, _c_r0 + 1.0)
	var rel := flat(e.global_position - _c_center)
	var th := atan2(rel.z, rel.x) + circle_dir * 0.55
	# the aim point sits a little outside r: the chord to a point 0.55 rad ahead dips to cos(0.275) r (4% in),
	# and when he has been pushed inside the circle the aim leans out by the shortfall, so he holds >= R_MIN
	var r_aim := r / cos(0.275) + maxf(0.0, r - rel.length()) * 1.5
	var aim := _c_center + Vector3(cos(th), 0.0, sin(th)) * r_aim
	var to := flat(aim - e.global_position)
	var err := rad_to_deg(wrapf(yaw_of(to) - e.rotation.y, -PI, PI))
	e.rotation.y += deg_to_rad(clampf(err, -MC.CIRCLE_TURN * delta, MC.CIRCLE_TURN * delta))
	var want := MC.CIRCLE_SPEED if absf(err) <= 50.0 else 6.5
	run_speed = move_toward(run_speed, want, MC.RUN_ACCEL * 0.5 * delta)
	hv = fwd() * run_speed
	# the probes: a wall or no floor ahead shrinks the circle, then reverses it, then ends it
	_c_probe_t -= delta
	var real := flat(e.get_real_velocity()).length()
	_c_stall = _c_stall + delta if (real < run_speed * 0.35 and sub_t > 0.4) else 0.0
	if _c_probe_t <= 0.0:
		_c_probe_t = 0.25
		var blocked := _c_stall > 0.3 or not _floor_at(e.global_position + fwd() * 3.0)
		for h in [0.5, 1.0]:
			if not _ray(e.global_position + Vector3.UP * h, e.global_position + Vector3.UP * h + fwd() * 2.5).is_empty():
				blocked = true
		if blocked:
			var c := now()
			_c_blocks = _c_blocks.filter(func(x) -> bool: return c - float(x) < 1.5)
			_c_blocks.append(c)
			_c_probe_t = 0.5
			if LOG >= 1:
				print("MANPIGCIRCLE t=%.2f blocked n=%d R=%.1f at %s" % [c, _c_blocks.size(), r, str(e.global_position.snapped(Vector3.ONE * 0.1))])
			if _c_blocks.size() == 1:
				_c_shrink = minf(_c_shrink + 1.5, 3.0)
			elif _c_blocks.size() == 2:
				_reverse()
				return
			else:
				_circle_end("blocked", true)
				return
	if LOG >= 2:
		print("MANPIGORBIT t=%.2f R=%.2f d=%.2f speed=%.2f" % [now(), r, flat(e.global_position - _c_center).length(), run_speed])
	if sub_t > 1.5 and int(_c_t * 2.0) != int((_c_t - delta) * 2.0):     # (settled on the circle)
		count("orbit_samples")
		_orbit_stats(flat(e.global_position - _c_center).length(), run_speed)
	# the trample: anyone on his line (the target too: it counts as a cut-in)
	for p in Net.alive_players():
		var pid := pid_of(p)
		if now() - float(_tramp_at.get(pid, -10.0)) < 1.5:
			continue
		var rl := flat((p as Node3D).global_position - e.global_position)
		var along := rl.dot(fwd())
		if along > -0.3 and along < 1.6 and absf(rl.dot(fwd().cross(Vector3.UP))) < MC.TRAMPLE_R:
			_tramp_at[pid] = now()
			_hurt_player(p, "trample")
			if model.has_method("trample_jolt"):
				model.trample_jolt()
			_emit("trample", [pid])
			if p == target:
				circle_cuts += 1
	# a reversal now and then (a readable, shootable gap)
	_c_rev_t -= delta
	if _c_rev_t <= 0.0:
		_reverse()
		return
	# a cut-in at the target
	_c_cut_t -= delta
	if _c_cut_t <= 0.0 and los and rage_queue <= 0:
		var tt := flat(target.global_position - e.global_position)
		var off := absf(rad_to_deg(fwd().signed_angle_to(tt.normalized(), Vector3.UP)))
		if tt.length() <= r + 2.0 and off >= 40.0 and off <= 120.0 and tt.dot(flat(_c_center - e.global_position)) > 0.0:
			_c_kind = "bite" if (randf() < MC.CIRCLE_CUT_BITE_P or _circle_rage) else "swipe"
			_c_cut_t = randf_range(MC.CIRCLE_CUT_EVERY.x, MC.CIRCLE_CUT_EVERY.y)
			sub = "cut"
			sub_t = 0.0
			count("cut_" + _c_kind)
			if LOG >= 1:
				print("MANPIGCIRCLE t=%.2f cut kind=%s n=%d d=%.1f off=%.0f R=%.1f" % [now(), _c_kind, circle_cuts + 1, tt.length(), off, r])
			_emit("cut", [_c_kind])
			_sq()


static var _orbit_acc := {}


func _orbit_stats(rr: float, spd: float) -> void:
	_orbit_acc["n"] = int(_orbit_acc.get("n", 0)) + 1
	_orbit_acc["rmin"] = minf(float(_orbit_acc.get("rmin", 99.0)), rr)
	_orbit_acc["rmax"] = maxf(float(_orbit_acc.get("rmax", 0.0)), rr)
	_orbit_acc["rsum"] = float(_orbit_acc.get("rsum", 0.0)) + rr
	_orbit_acc["vsum"] = float(_orbit_acc.get("vsum", 0.0)) + spd
	if LOG >= 1 and int(_orbit_acc["n"]) % 8 == 0:
		print("MANPIGORBIT t=%.2f samples=%d R=%.2f..%.2f mean=%.2f speed_mean=%.2f" % [now(), _orbit_acc["n"], _orbit_acc["rmin"], _orbit_acc["rmax"], float(_orbit_acc["rsum"]) / float(_orbit_acc["n"]), float(_orbit_acc["vsum"]) / float(_orbit_acc["n"])])


func _reverse() -> void:
	_c_rev_t = randf_range(MC.CIRCLE_REVERSE.x, MC.CIRCLE_REVERSE.y)
	_c_blocks = []
	_c_after = "reverse"
	count("reverse")
	skid_v0 = maxf(run_speed, 3.0)
	run_dir = fwd()
	rage_charge = false
	_set_state("SKID", MC.FRAMES["skid"] / MC.FPS)


func _voc(slot: String) -> void:
	if model.has_method("vocal"):
		model.vocal(slot)


func _sq() -> void:
	if model.has_method("squeal"):
		model.squeal()
