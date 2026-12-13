extends Node
## Direct-IP co-op over ENet (listen server: the host plays and runs the
## simulation). All game RPCs live here, on the same node path on every peer;
## entities are addressed by integer ids instead of node paths.
##
## Authority model
##   host:    zombies, waves, structure health, sentries, explosions' damage
##   each peer: its own player, its own shots (hits are sent to the host),
##              its own points / guns / upgrades, all gore & debris (cosmetic)

signal status_changed(text: String)

const PORT := 24565
const MAX_PLAYERS := 4
# send intervals, in physics ticks (60 a second): my state 15 times a second, the zombie
# snapshot 12, structure health and points 3.75, the game-over check about twice
# (the rates the old float timers really ran at: they reset instead of carrying the remainder)
const STATE_TICKS := 4
const ENEMY_TICKS := 5
const HP_TICKS := 16
const POINTS_TICKS := 16
const CHECK_TICKS := 31
const OVER_SNAPS := 3       # zombie snapshots still sent after the game is over (speed 0: they stand)
# a co-op join: the zombies already up are put together this many ms' worth a frame, more
# the longer it takes (a slow machine still has them all in within a few seconds), after at
# most ARRIVE_WARM_S of making the shared meshes (any left are made as the zombies need them)
const ARRIVE_BUDGET_MS := 6.0
const ARRIVE_WARM_S := 1.0
# (the Lich waits for its model, loaded a stage a frame by the waves meanwhile; after this
# long it is finished at once, blocking on what's left)
const ARRIVE_LICH_S := 10.0

const Enemy = preload("res://scripts/enemy.gd")
const Builds = preload("res://scripts/builds.gd")
const Avatar = preload("res://scripts/avatar.gd")
const Rocket = preload("res://scripts/rocket.gd")
const Sawblade = preload("res://scripts/sawblade.gd")
const Grenade = preload("res://scripts/buildables/grenade.gd")
const LC = preload("res://scripts/lich_const.gd")

var online := false
var my_name := "Survivor"
var peer_names := {}     # peer id -> name (everyone but me)
var enemies := {}        # id -> Enemy
var builds := {}         # id -> Buildable
var peer_looks := {}     # peer id -> balaclava look
var avatars := {}        # peer id -> Avatar
var _next_enemy := 1
var _next_build := 100
var _enemy_t := 0
var _state_t := 0
var _points_t := 0
var _check_t := 0
var _over_snaps := 0
var _pending_points := {}
var _over_sent := false
var _lamp_key := {}      # peer id -> what its avatar's lamp was last set from
var _burn_dirty := {}    # zombie id -> the Brazier tier it burns with now, sent with the next snapshot
# a co-op join's zombies not put together yet (the welcome's, and any that rise meanwhile;
# a few a frame, see _arrive_step): rows [id, type, s, seed, pos, yaw, rising], in order, and by id
var _arrivals: Array = []
var _arrival_ids := {}
var _arrival_calls := {}     # id -> what happened to it before it arrived (limbs lost, the Lich's events): Callables
var _arrivals_warm := false
var _arrivals_t0 := 0
var _arrivals_lich := false
static var _netstat := OS.has_environment("GP_NETSTAT")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_lost)


# ================================================================ session

func is_host() -> bool:
	return not online or multiplayer.is_server()


func is_client() -> bool:
	return online and not multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id() if online else 1


func player_count() -> int:
	return 1 + (avatars.size() if online else 0)


func host_game(port: int, pname: String) -> String:
	_close_peer()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return "Could not host on port %d (error %d). Is it already in use?" % [port, err]
	multiplayer.multiplayer_peer = p
	online = true
	my_name = pname
	status_changed.emit("Hosting on port %d" % port)
	return ""


func join_game(ip: String, port: int, pname: String) -> String:
	_close_peer()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip, port)
	if err != OK:
		return "Could not connect to %s:%d (error %d)" % [ip, port, err]
	multiplayer.multiplayer_peer = p
	online = true
	my_name = pname
	status_changed.emit("Connecting to %s:%d ..." % [ip, port])
	return ""


func close() -> void:
	_close_peer()
	reset_world()


func _close_peer() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	peer_names.clear()


## Called when the main scene (re)loads: forget all per-scene entities.
func reset_world() -> void:
	enemies.clear()
	_burn_dirty.clear()
	builds.clear()
	avatars.clear()
	_pending_points.clear()
	_next_enemy = 1
	_next_build = 100
	_over_sent = false
	_over_snaps = 0
	_lamp_key.clear()
	_arrivals.clear()
	_arrival_ids.clear()
	_arrival_calls.clear()
	_arrivals_warm = false
	_arrivals_lich = false


## Main scene calls this once the world is built.
func world_ready() -> void:
	if is_client() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		c_hello.rpc_id(1, my_name)
		c_look.rpc_id(1, Game.balaclava)


func _on_connected() -> void:
	status_changed.emit("Connected. Joining...")
	if Game.world:
		c_hello.rpc_id(1, my_name)
		c_look.rpc_id(1, Game.balaclava)


func _on_failed() -> void:
	status_changed.emit("Connection failed.")
	close()
	if Game.hud:
		Game.hud.menu_status("Connection failed. Check the IP, the port, and the host's firewall.")


func _on_server_lost() -> void:
	close()
	Game.leave_message = "Lost connection to the host."
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	var nm: String = peer_names.get(id, "A player")
	peer_names.erase(id)
	_lamp_key.erase(id)
	if avatars.has(id):
		if is_instance_valid(avatars[id]):
			avatars[id].queue_free()
		avatars.erase(id)
	if Game.hud:
		Game.hud.toast("%s left the game" % nm)


# ================================================================ join / welcome

@rpc("any_peer", "call_remote", "reliable")
func c_hello(pname: String) -> void:
	if not multiplayer.is_server():
		return
	var from := multiplayer.get_remote_sender_id()
	peer_names[from] = pname
	_make_avatar(from, pname)
	# full state for the newcomer
	var bl: Array = []
	for id in builds:
		var b = builds[id]
		if is_instance_valid(b):
			bl.append([id, b.kind, b.global_transform, b.hp, _build_extra(b)])
	var el: Array = []
	for id in enemies:
		var e = enemies[id]
		if is_instance_valid(e) and not e.dead:
			el.append([id, e.net_type() if e.has_method("net_type") else e.etype, e.s, e.vis_seed, e.global_position, e.rotation.y, e.rising])   # --- lich: lessers travel as "lesser"
	var pl: Array = [[1, my_name]]
	for pid in peer_names:
		if pid != from:
			pl.append([pid, peer_names[pid]])
	var w = Game.waves
	var looks := peer_looks.duplicate()
	looks[1] = Game.balaclava
	s_welcome.rpc_id(from, {"map": Game.map_id, "builds": bl, "enemies": el, "players": pl, "looks": looks,
		"wave": w.wave if w else 0, "state": w.state if w else "prep", "timer": w.timer if w else 0.0, "over": Game.over})
	# (after the welcome, on the same ordered channel: the Brazier tiers its zombies have burnt with)
	var bt := {}
	for id in enemies:
		var e = enemies[id]
		if is_instance_valid(e) and not e.dead and e.net_burn_tier != 0:
			bt[id] = e.net_burn_tier
	if not bt.is_empty():
		s_burn_tiers.rpc_id(from, _burn_rows(bt))
	s_player_joined.rpc(from, pname)
	Game.hud.toast("%s joined" % pname)


@rpc("authority", "call_remote", "reliable")
func s_welcome(st: Dictionary) -> void:
	if st.get("map", "compound") != Game.map_id:
		# the host is on another level: load it, then say hello again
		Game.map_id = st["map"]
		Game.main.get_tree().reload_current_scene()
		return
	var lk: Dictionary = st.get("looks", {})
	for k in lk:
		peer_looks[int(k)] = lk[k]
	for p in st["players"]:
		peer_names[p[0]] = p[1]
		_make_avatar(p[0], p[1])
	var alive := {}
	for b in st["builds"]:
		alive[b[0]] = true
		_spawn_build_local(b[0], b[1], b[2], b[3], b[4])
	# map structures (walls, doors) are built locally; drop any the host has already lost
	for id in builds.keys():
		if id >= 5000 and not alive.has(id) and is_instance_valid(builds[id]):
			builds[id].queue_free()
			builds.erase(id)
	if Game.waves:
		Game.waves.wave = st["wave"]
		Game.waves.state = st["state"]
		Game.waves.timer = st["timer"]
	# in first (the zombies' wire and chains then go on a coil a frame, as on the host), and
	# the zombies already up are put together over the next frames, after the shared meshes,
	# not all in this one (a mid-wave join with 30 of them froze the game for seconds)
	Game.main.start_online_client()
	for e in st["enemies"]:
		if not enemies.has(e[0]) and not _arrival_ids.has(e[0]):
			_arrivals.append(e)
			_arrival_ids[e[0]] = e
	if not _arrivals.is_empty():
		# (the nearest first; the Lich once its model is in, see _arrive_step)
		var me: Vector3 = Game.player.global_position if Game.player else Vector3.ZERO
		_arrivals.sort_custom(func(a, b) -> bool:
			return me.distance_squared_to(a[4]) < me.distance_squared_to(b[4]))
		_arrivals_t0 = Time.get_ticks_msec()
		_arrivals_lich = false
		_arrivals_warm = false
	Game.hud.toast("Joined the game. %d other player(s) here." % peer_names.size())


func _process(_delta: float) -> void:
	if not _arrivals.is_empty() and Game.started:
		_arrive_step()


## A slice of the welcome's zombies, each step in frames of its own: the shared zombie
## meshes, then the rest a few a frame, the nearest first. Meanwhile the Lich's model loads a
## stage a frame (from the break before its first wave on, as the waves would have had it
## ready), and the Lich comes once it's in (a blocking load of it here froze a join for ~3 s).
func _arrive_step() -> void:
	if Game.world == null or Game.main == null:
		return
	var t0 := Time.get_ticks_usec()
	var secs := (Time.get_ticks_msec() - _arrivals_t0) / 1000.0
	var budget := ARRIVE_BUDGET_MS * (1.0 + 2.0 * secs)
	var w = Game.waves
	var lw: bool = w == null or not w.has_method("_lich_prewarm_step") or w.get("_lich_warm")
	if not _arrivals_lich:
		_arrivals_lich = true
		# (begun here, carried on by the waves' _process)
		if not lw and w.get("_lwarm") == 0 and (_arrival_type("lich") >= 0 or w.wave + 1 >= LC.FIRST_WAVE):
			w._lich_prewarm_step()
	var li := _arrival_type("lich")
	if li >= 0 and (lw or secs >= ARRIVE_LICH_S):
		if not lw:
			w._lich_prewarm()
		_arrive(_arrivals.pop_at(li))
		return
	if _arrival_type("lich", false) < 0:
		return
	if not _arrivals_warm:
		if not Game.main.warm_step(budget) and secs < ARRIVE_WARM_S:
			return
		_arrivals_warm = true
		return
	while true:
		var i := _arrival_type("lich", false)
		if i < 0:
			break
		_arrive(_arrivals.pop_at(i))
		if Time.get_ticks_usec() - t0 > budget * 1000.0:
			break


## The first queued arrival of that type (or, `is_it` false, of any other type); -1 if none.
func _arrival_type(t: String, is_it := true) -> int:
	for i in _arrivals.size():
		if (_arrivals[i][1] == t) == is_it:
			return i
	return -1


func _arrive(r: Array) -> void:
	_arrival_ids.erase(r[0])
	_spawn_enemy_local(r[0], r[1], r[2], r[3], r[4], r[5], r[6])
	for c in _arrival_calls.get(r[0], []):
		(c as Callable).call()
	_arrival_calls.erase(r[0])


## Something happened to a zombie that hasn't arrived yet: it happens when it does (true).
func _later(id: int, c: Callable) -> bool:
	if not _arrival_ids.has(id):
		return false
	if not _arrival_calls.has(id):
		_arrival_calls[id] = []
	_arrival_calls[id].append(c)
	return true


## A player's balaclava: told to the host after hello, passed on to everyone.
@rpc("any_peer", "call_remote", "reliable")
func c_look(look: String) -> void:
	if not multiplayer.is_server():
		return
	var from := multiplayer.get_remote_sender_id()
	_set_look(from, look)
	s_look.rpc(from, look)


@rpc("authority", "call_remote", "reliable")
func s_look(pid: int, look: String) -> void:
	if pid != my_id():
		_set_look(pid, look)


func _set_look(pid: int, look: String) -> void:
	peer_looks[pid] = look
	if avatars.has(pid) and is_instance_valid(avatars[pid]):
		avatars[pid].set_look(look)


@rpc("authority", "call_remote", "reliable")
func s_player_joined(pid: int, pname: String) -> void:
	if pid == my_id():
		return
	peer_names[pid] = pname
	_make_avatar(pid, pname)
	Game.hud.toast("%s joined" % pname)


func _make_avatar(pid: int, pname: String) -> void:
	if avatars.has(pid) and is_instance_valid(avatars[pid]):
		return
	if Game.world == null:
		return
	var a := Avatar.new()
	a.peer_id = pid
	a.player_name = pname
	a.look = peer_looks.get(pid, "classic")
	Game.world.add_child(a)
	a.global_position = Vector3(0, 0, 4)
	avatars[pid] = a


func alive_players() -> Array:
	var out: Array = []
	if Game.player and not Game.player.dead and not Game.player.downed:
		out.append(Game.player)
	for pid in avatars:
		var a = avatars[pid]
		if is_instance_valid(a) and a.state == 0:
			out.append(a)
	return out


# ================================================================ per-frame sync

var _stat_t := 0.0


func _physics_process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_physics_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_physics_process(delta)
	Game.pa("net", Time.get_ticks_usec() - t0)


func _timed_physics_process(delta: float) -> void:
	if not online or Game.world == null:
		return
	if _netstat:
		_stat_t += delta
		if _stat_t >= 5.0:
			var h: ENetConnection = (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
			var sent := h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
			var pk := h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS)
			print("NETSTAT %s sent %.1f kB/s in %.0f packets/s (avg %d bytes), enemies=%d" % ["host" if is_host() else "client", sent / 1024.0 / _stat_t, pk / _stat_t, sent / maxi(pk, 1), enemies.size()])
			_stat_t = 0.0
	_state_t -= 1
	if _state_t <= 0 and Game.player and Game.started:
		_state_t = STATE_TICKS
		var p = Game.player
		var mid := 0
		if p.mounted != null and is_instance_valid(p.mounted):
			mid = p.mounted.net_id
		var beam: Vector3 = p.rig.beam_end if (p.rig.beam_on or p.rig.flame_firing()) else Vector3.INF
		var mount_aim := Vector2.ZERO
		if mid != 0:
			mount_aim = p.mounted.aim
		c_state.rpc(p.global_position, p.yaw, p.pitch, Vector2(p.velocity.x, p.velocity.z).length(),
			p.rig.cur, p.net_state(), mid, beam, mount_aim, p.flashlight.visible, p.rig.flame_net())
	if multiplayer.is_server():
		_enemy_t -= 1
		# (once the game is over, a last few with speed 0 so they stand, then nothing: ~5 kB/s a client saved)
		if _enemy_t <= 0 and (not Game.over or _over_snaps < OVER_SNAPS):
			_enemy_t = ENEMY_TICKS
			var still := Game.over
			if still:
				_over_snaps += 1
			var buf := PackedByteArray()
			var count := 0
			for id in enemies:
				var e = enemies[id]
				if is_instance_valid(e) and not e.dead:
					buf.resize((count + 1) * 14)
					pack_enemy(buf, count * 14, id, e.global_position, e.rotation.y, 0.0 if still else Vector2(e.velocity.x, e.velocity.z).length(), e.net_flags_out())
					count += 1
					if count == 40:
						s_enemies.rpc(buf)
						buf = PackedByteArray()
						count = 0
			if count > 0:
				s_enemies.rpc(buf)
			if not _burn_dirty.is_empty():
				s_burn_tiers.rpc(_burn_rows(_burn_dirty))
				_burn_dirty.clear()
		# structure health: batched, reliable, every HP_TICKS (3.75 times a second)
		_hp_t -= 1
		if _hp_t <= 0 and not _hp_dirty.is_empty():
			_hp_t = HP_TICKS
			var rows := PackedFloat32Array()
			for id in _hp_dirty:
				var b = builds.get(id)
				if b != null and is_instance_valid(b):
					rows.append(float(id))
					rows.append(b.hp)
			_hp_dirty.clear()
			if rows.size() > 0:
				s_build_hps.rpc(rows)
		_points_t -= 1
		if _points_t <= 0:
			_points_t = POINTS_TICKS
			for pid in _pending_points:
				if _pending_points[pid] != 0 and peer_names.has(pid):
					s_points.rpc_id(pid, _pending_points[pid])
			_pending_points.clear()
		_check_t -= 1
		if _check_t <= 0:
			_check_t = CHECK_TICKS
			_check_game_over()


# Channels: 0 reliable game events, 1 player states, 2 zombie snapshots, 3 effects.
# Keeping the streams apart means a lost reliable packet never holds up movement.
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func c_state(pos: Vector3, yaw: float, pitch: float, spd: float, weapon: int, st: int, mount_id: int, beam: Vector3, mount_aim: Vector2, lamp: bool, wfx: int) -> void:
	var from := multiplayer.get_remote_sender_id()
	var a = avatars.get(from)
	if a == null or not is_instance_valid(a):
		return
	a.net_update(pos, yaw, pitch, spd, weapon, st, mount_id, beam, wfx)
	# (only when it changes: it sets the lamp's material too; its look can rebuild the lamp)
	var lk := [lamp, a.state, a.lamp.get_instance_id() if a.lamp != null else 0]
	if _lamp_key.get(from) != lk:
		_lamp_key[from] = lk
		a.set_lamp(lamp)
	if mount_id != 0 and builds.has(mount_id) and is_instance_valid(builds[mount_id]):
		builds[mount_id].aim = mount_aim


## Zombie snapshot, packed 14 bytes per zombie: u32 id, s16 x/y/z in cm,
## u16 yaw, u8 speed (x10), u8 flags. Sent in packets of at most 40 zombies
## so they never fragment.
@rpc("authority", "call_remote", "unreliable_ordered", 2)
func s_enemies(buf: PackedByteArray) -> void:
	var n := buf.size() / 14
	var now := Time.get_ticks_msec()
	for i in n:
		var o := i * 14
		var e = enemies.get(buf.decode_u32(o))
		if e != null and is_instance_valid(e):
			var pos := Vector3(buf.decode_s16(o + 4), buf.decode_s16(o + 6), buf.decode_s16(o + 8)) * 0.01
			var yaw := float(buf.decode_u16(o + 10)) / 65535.0 * TAU - PI
			e.net_update(pos, yaw, float(buf[o + 12]) * 0.1, buf[o + 13], now)
		elif not _arrival_ids.is_empty() and _arrival_ids.has(buf.decode_u32(o)):
			# (one of the welcome's, not put together yet: it'll arrive where it is now)
			var r: Array = _arrival_ids[buf.decode_u32(o)]
			r[4] = Vector3(buf.decode_s16(o + 4), buf.decode_s16(o + 6), buf.decode_s16(o + 8)) * 0.01
			r[5] = float(buf.decode_u16(o + 10)) / 65535.0 * TAU - PI


static func pack_enemy(buf: PackedByteArray, o: int, id: int, pos: Vector3, yaw: float, spd: float, flags: int) -> void:
	buf.encode_u32(o, id)
	buf.encode_s16(o + 4, clampi(roundi(pos.x * 100.0), -32767, 32767))
	buf.encode_s16(o + 6, clampi(roundi(pos.y * 100.0), -32767, 32767))
	buf.encode_s16(o + 8, clampi(roundi(pos.z * 100.0), -32767, 32767))
	buf.encode_u16(o + 10, clampi(roundi((wrapf(yaw, -PI, PI) + PI) / TAU * 65535.0), 0, 65535))
	buf[o + 12] = clampi(roundi(spd * 10.0), 0, 255)
	buf[o + 13] = flags & 255


# ================================================================ zombies

func register_enemy(e: Node) -> void:
	e.net_id = _next_enemy
	enemies[_next_enemy] = e
	_next_enemy += 1
	if online:
		s_spawn_enemy.rpc(e.net_id, e.net_type() if e.has_method("net_type") else e.etype, e.s, e.vis_seed, e.global_position, e.rotation.y, e.rising)   # --- lich


@rpc("authority", "call_remote", "reliable")
func s_spawn_enemy(id: int, etype: String, s: float, seed_v: int, pos: Vector3, yaw: float, rising: float) -> void:
	if (not _arrivals.is_empty() or not Game.started) and not _arrival_ids.has(id) and not enemies.has(id):
		# (the welcome hasn't come yet, or its zombies are still being put together: in the
		# queue with them; one for another level is dropped as this one reloads)
		var r := [id, etype, s, seed_v, pos, yaw, rising]
		_arrivals.append(r)
		_arrival_ids[id] = r
		return
	_spawn_enemy_local(id, etype, s, seed_v, pos, yaw, rising)


func _spawn_enemy_local(id: int, etype: String, s: float, seed_v: int, pos: Vector3, yaw: float, rising: float) -> void:
	if Game.world == null or enemies.has(id):
		return
	var e := Enemy.new()
	e.setup_puppet(etype, s, seed_v)
	e.net_id = id
	e.rising = rising
	Game.world.add_child(e)
	e.global_position = pos
	e.rotation.y = yaw
	e.net_pos = pos
	e.net_yaw = yaw
	enemies[id] = e


## Local shot hit a zombie. On the host it's real damage; on a client the
## puppet plays the reaction instantly and the host is told about the hit.
func shoot_enemy(e: Node, dmg: float, pos: Vector3, dir: Vector3, force: float, explosive: bool = false) -> Dictionary:
	if is_host():
		return e.take_hit(dmg, pos, dir, force, "player", explosive)
	var res: Dictionary = e.take_hit(dmg, pos, dir, force, "player", explosive)
	c_hit.rpc_id(1, e.net_id, dmg, pos, dir, force, explosive)
	return res


@rpc("any_peer", "call_remote", "reliable")
func c_hit(id: int, dmg: float, pos: Vector3, dir: Vector3, force: float, explosive: bool) -> void:
	if not multiplayer.is_server():
		return
	var e = enemies.get(id)
	if e == null or not is_instance_valid(e) or e.dead:
		return
	e.take_hit(dmg, pos, dir, force, "p%d" % multiplayer.get_remote_sender_id(), explosive)


func enemy_hit_fx(e: Node, part: String, pos: Vector3, dir: Vector3, force: float, explosive: bool, shooter: int) -> void:
	if not online or not multiplayer.is_server():
		return
	for pid in peer_names:
		if pid != shooter:
			s_hit_fx.rpc_id(pid, e.net_id, part, pos, dir, force, explosive)


@rpc("authority", "call_remote", "unreliable", 3)
func s_hit_fx(id: int, part: String, pos: Vector3, dir: Vector3, force: float, explosive: bool) -> void:
	var e = enemies.get(id)
	if e != null and is_instance_valid(e):
		e.react(part, pos, dir, force, explosive)


func enemy_severed(e: Node, part: String, dir: Vector3, force: float) -> void:
	if online and multiplayer.is_server():
		s_sever.rpc(e.net_id, part, dir, force, e.crawl_style)


@rpc("authority", "call_remote", "reliable")
func s_sever(id: int, part: String, dir: Vector3, force: float, style: int = 1) -> void:
	if _later(id, s_sever.bind(id, part, dir, force, style)):
		return
	var e = enemies.get(id)
	if e != null and is_instance_valid(e):
		e.crawl_style = style
		e._sever(part, dir, force)


func enemy_died(e: Node, dir: Vector3, force: float, part: String, pos: Vector3, pop: int, killer: int, head: bool) -> void:
	enemies.erase(e.net_id)
	if online and multiplayer.is_server():
		s_enemy_died.rpc(e.net_id, dir, force, part, pos, pop, killer, head)


@rpc("authority", "call_remote", "reliable")
func s_enemy_died(id: int, dir: Vector3, force: float, part: String, pos: Vector3, pop: int, killer: int, head: bool) -> void:
	var r = _arrival_ids.get(id)
	if r != null:
		_arrival_ids.erase(id)
		_arrivals.erase(r)
		if r[1] == "lich":
			_arrive(r)          # (its death is an event: it plays)
		else:
			# (not put together yet, so never seen here: no body, but a kill all the same)
			_arrival_calls.erase(id)
			Game.kills += 1
	var e = enemies.get(id)
	enemies.erase(id)
	if killer == my_id() and Game.hud:
		Game.hud.hitmarker(true, head)
	if e != null and is_instance_valid(e) and not e.dead:
		e._die(dir, force, part, pos, pop)  # counts the kill locally too


## Points earned on the host for a given peer ("player" = host itself).
func award(source: String, n: int) -> void:
	if source == "player":
		Game.add_points(n)
	elif source.begins_with("p"):
		var pid := int(source.substr(1))
		if pid == my_id():
			Game.add_points(n)
		else:
			_pending_points[pid] = int(_pending_points.get(pid, 0)) + n


@rpc("authority", "call_remote", "reliable")
func s_points(n: int) -> void:
	Game.add_points(n)


func killer_of(source: String) -> int:
	if source == "player":
		return my_id()
	if source.begins_with("p"):
		return int(source.substr(1))
	return 0


# ================================================================ structures

func register_build(b: Node, id: int = 0) -> void:
	if id == 0:
		id = _next_build
		_next_build += 1
	b.net_id = id
	builds[id] = b


func _build_extra(b: Node) -> Dictionary:
	var x := {}
	if "ammo" in b:
		x["ammo"] = b.ammo
	if "open" in b:
		x["open"] = b.open
	return x


## Build-mode placement (points are already paid by the placer).
func place_build(kind: String, xf: Transform3D, owner: String = "player") -> void:
	if not online:
		_spawn_build_local(0, kind, xf, -1.0, {}).owner_source = owner
	elif multiplayer.is_server():
		var id := _next_build
		_next_build += 1
		var b := _spawn_build_local(id, kind, xf, -1.0, {})
		if b:
			b.owner_source = owner
		s_spawn_build.rpc(id, kind, xf, -1.0, {})
	else:
		c_build.rpc_id(1, kind, xf)


@rpc("any_peer", "call_remote", "reliable")
func c_build(kind: String, xf: Transform3D) -> void:
	if multiplayer.is_server():
		place_build(kind, xf, "p%d" % multiplayer.get_remote_sender_id())


@rpc("authority", "call_remote", "reliable")
func s_spawn_build(id: int, kind: String, xf: Transform3D, hp: float, extra: Dictionary) -> void:
	_spawn_build_local(id, kind, xf, hp, extra)


func _spawn_build_local(id: int, kind: String, xf: Transform3D, hp: float, extra: Dictionary) -> Node:
	if Game.world == null or (id != 0 and builds.has(id)):
		if id != 0 and builds.has(id) and is_instance_valid(builds[id]):
			_apply_build_state(builds[id], hp, extra)
		return null
	var b := Builds.create(kind)
	Game.world.add_child(b)
	b.global_transform = xf
	b.add_to_group("smartnav")        # the smart zombies path round it
	if Game.main and Game.main.map:
		Game.main.map.smart_dirty = true
	register_build(b, id)
	_apply_build_state(b, hp, extra)
	Sfx.play3d("build", xf.origin + Vector3.UP, 0.0)
	Fx.particles(xf.origin + Vector3.UP * 0.2, Vector3.UP, Color(0.3, 0.28, 0.24, 0.6), 10, 1.5, 80.0, 1.0, 0.4, 0.3)
	return b


func _apply_build_state(b: Node, hp: float, extra: Dictionary) -> void:
	if hp >= 0.0:
		b.hp = hp
	if extra.has("ammo"):
		b.ammo = extra["ammo"]
		if b.has_method("_update_vis"):
			b._update_vis()
	if extra.has("open"):
		b.open = extra["open"]


var _hp_dirty := {}
var _hp_t := 0


func build_hp_changed(b: Node) -> void:
	if online and multiplayer.is_server() and b.net_id != 0:
		_hp_dirty[b.net_id] = true


@rpc("authority", "call_remote", "reliable")
func s_build_hps(rows: PackedFloat32Array) -> void:
	for i in range(0, rows.size() - 1, 2):
		s_build_hp(int(rows[i]), rows[i + 1])


@rpc("authority", "call_remote", "unreliable_ordered")
func s_build_hp(id: int, hp: float) -> void:
	var b = builds.get(id)
	if b != null and is_instance_valid(b):
		if hp < b.hp:
			b.flash_t = 0.08
			b.shake_t = 0.18
		b.hp = hp


func build_destroyed(b: Node) -> void:
	builds.erase(b.net_id)
	if online and multiplayer.is_server() and b.net_id != 0:
		s_build_gone.rpc(b.net_id, true)


@rpc("authority", "call_remote", "reliable")
func s_build_gone(id: int, smashed: bool) -> void:
	var b = builds.get(id)
	builds.erase(id)
	if b == null or not is_instance_valid(b):
		return
	if b == Game.player.mounted:
		Game.player.dismount()
	if smashed:
		b.destroy()
	else:
		b.queue_free()


## Generic "do something to a shared structure" request: runs on the host,
## which then broadcasts the result.
func act(b: Node, action: String, arg: Variant = null) -> void:
	if not online:
		_do_act(b, action, arg, 1)
	elif multiplayer.is_server():
		_do_act(b, action, arg, 1)
	else:
		c_act.rpc_id(1, b.net_id, action, arg)


@rpc("any_peer", "call_remote", "reliable")
func c_act(id: int, action: String, arg: Variant) -> void:
	if not multiplayer.is_server():
		return
	var b = builds.get(id)
	if b != null and is_instance_valid(b):
		_do_act(b, action, arg, multiplayer.get_remote_sender_id())


func _do_act(b: Node, action: String, arg: Variant, from: int) -> void:
	match action:
		"ammo":   # arg = delta
			b.ammo = clampi(b.ammo + int(arg), 0, b.ammo_max)
			if b.has_method("_update_vis"):
				b._update_vis()
			_broadcast_state(b)
		"door":
			b.open = not b.open
			Sfx.play3d("door", b.global_position + Vector3.UP, -2.0)
			_broadcast_state(b)
		"repair":
			b.hp = b.max_hp
			build_hp_changed(b)
		"heal":   # a hammer swing (arg = health restored)
			b.hp = minf(b.hp + float(arg), b.max_hp)
			build_hp_changed(b)
		"dismantle":
			builds.erase(b.net_id)
			if online:
				s_build_gone.rpc(b.net_id, false)
			if Game.player.mounted == b:
				Game.player.dismount()
			b.queue_free()
		"mount":
			if b.user_peer == 0:
				b.user_peer = from
				_broadcast_mount(b)
		"dismount":
			if b.user_peer == from:
				b.user_peer = 0
				_broadcast_mount(b)


func _broadcast_state(b: Node) -> void:
	if online and multiplayer.is_server():
		s_build_state.rpc(b.net_id, _build_extra(b))


@rpc("authority", "call_remote", "reliable")
func s_build_state(id: int, extra: Dictionary) -> void:
	var b = builds.get(id)
	if b != null and is_instance_valid(b):
		if extra.has("open") and extra["open"] != b.open:
			Sfx.play3d("door", b.global_position + Vector3.UP, -2.0)
		_apply_build_state(b, -1.0, extra)


func _broadcast_mount(b: Node) -> void:
	_on_mount(b, b.user_peer)
	if online:
		s_mount.rpc(b.net_id, b.user_peer)


@rpc("authority", "call_remote", "reliable")
func s_mount(id: int, pid: int) -> void:
	var b = builds.get(id)
	if b != null and is_instance_valid(b):
		b.user_peer = pid
		_on_mount(b, pid)


func _on_mount(b: Node, pid: int) -> void:
	if pid == my_id():
		Game.player.mount(b)


## Sentry fire visuals for clients (the host simulates the gun).
func sentry_fired(b: Node, end: Vector3) -> void:
	if online and multiplayer.is_server():
		s_sentry_fx.rpc(b.net_id, end, b.ammo)


@rpc("authority", "call_remote", "unreliable")
func s_sentry_fx(id: int, end: Vector3, ammo: int) -> void:
	var b = builds.get(id)
	if b != null and is_instance_valid(b):
		b.ammo = ammo
		b.puppet_fire(end)


# ================================================================ shots & projectiles

## Tell everyone else what my gun just did, so my avatar flashes and lights up their world.
func fire_fx(kind: String, from: Vector3, ends: Array, extra: int = 0) -> void:
	if online:
		c_fire_fx.rpc(kind, from, ends, extra)


@rpc("any_peer", "call_remote", "unreliable", 3)
func c_fire_fx(kind: String, from: Vector3, ends: Array, extra: int) -> void:
	var a = avatars.get(multiplayer.get_remote_sender_id())
	if a != null and is_instance_valid(a):
		a.play_fire(kind, from, ends, extra)
	if multiplayer.is_server():
		shots_at_shades(from, ends)


## THE BRAZIER's fire, one batch per 0.1 s tick, from the shooter's machine: rows of
## [zombie, damage, kind]. The host burns them for real; a client burns its puppets (to
## show it) and sends the batch to the host, which credits the sender. Returns the kills
## seen here (the host's own).
func flame_hits(rows: Array, dir: Vector3, tier: int) -> int:
	var killed := 0
	var ids := PackedInt32Array()
	var dmgs := PackedFloat32Array()
	for r in rows:
		var e = r[0]
		if not is_instance_valid(e) or e.dead:
			continue
		var res: Dictionary = e.burn_hit(float(r[1]), e.global_position + Vector3.UP * e.s, dir, "player", tier, String(r[2]))
		if res.get("killed", false):
			killed += 1
		if is_client() and e.net_id != 0:
			ids.append(e.net_id)
			dmgs.append(float(r[1]))
	if is_client() and ids.size() > 0:
		c_burn.rpc_id(1, ids, dmgs, dir, tier)
	return killed


@rpc("any_peer", "call_remote", "reliable")
func c_burn(ids: PackedInt32Array, dmgs: PackedFloat32Array, dir: Vector3, tier: int) -> void:
	if not multiplayer.is_server():
		return
	var src := "p%d" % multiplayer.get_remote_sender_id()
	for i in mini(ids.size(), dmgs.size()):
		var e = enemies.get(ids[i])
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		e.burn_hit(clampf(dmgs[i], 0.0, 187.5), e.global_position + Vector3.UP * e.s, dir, src, clampi(tier, 0, 6))


## The host's zombie now burns with another tier (its fire's colour). The snapshot only
## carries "burning" (its flags byte is full), so the tier goes out on its own, and only when
## it changes: batched with the next snapshot, reliable (nothing at all while every fire is lead).
func burn_tier_changed(e: Node) -> void:
	if online and multiplayer.is_server() and e.net_id != 0:
		_burn_dirty[e.net_id] = e.net_burn_tier


## [id << 3 | tier] per zombie (4 bytes each).
static func _burn_rows(d: Dictionary) -> PackedInt32Array:
	var rows := PackedInt32Array()
	for id in d:
		rows.append((int(id) << 3) | (int(d[id]) & 7))
	return rows


@rpc("authority", "call_remote", "reliable")
func s_burn_tiers(rows: PackedInt32Array) -> void:
	for v in rows:
		_burn_tier_in(v >> 3, v & 7)


func _burn_tier_in(id: int, tier: int) -> void:
	if _later(id, _burn_tier_in.bind(id, tier)):
		return
	var e = enemies.get(id)
	if e != null and is_instance_valid(e) and not e.dead:
		e.net_burn_tier_in(tier)


## A heavy hit's stagger/knockdown roll happens on the host.
func enemy_impact(e: Node, stag_p: float, kd_p: float, dir: Vector3, certain: bool) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	if not online or multiplayer.is_server():
		e.impact(stag_p, kd_p, dir, certain)
	else:
		c_impact.rpc_id(1, e.net_id, stag_p, kd_p, dir, certain)


@rpc("any_peer", "call_remote", "reliable")
func c_impact(id: int, stag_p: float, kd_p: float, dir: Vector3, certain: bool) -> void:
	var e = enemies.get(id)
	if e != null and is_instance_valid(e):
		e.impact(clampf(stag_p, 0.0, 1.0), clampf(kd_p, 0.0, 1.0), dir, certain)


## The host's Shades blink away from any shot whose line passes close to them, hit or miss.
func shots_at_shades(from: Vector3, ends: Array) -> void:
	if Game.world == null:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.lich != null and not e.puppet and not e.dead: e.lich.on_shot(from, ends)   # --- lich: it dodges everyone's fire
		if e.shade == null or e.puppet or e.dead:
			continue
		var c: Vector3 = e.global_position + Vector3.UP * 1.0 * e.s
		for end in ends:
			var seg: Vector3 = (end as Vector3) - from
			var u := clampf((c - from).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
			if (from + seg * u).distance_to(c) < 1.0:
				e.shade.spook()
				break


# --- lich (BRAIN): the Lich's events (enter, summon, laugh, dodge, point, relocate), host -> every client
func lich_event(e: Node, kind: String, data: Array) -> void:
	if online and multiplayer.is_server() and is_instance_valid(e):
		s_lich_event.rpc(e.net_id, kind, data)


@rpc("authority", "call_remote", "reliable")
func s_lich_event(id: int, kind: String, data: Array) -> void:
	if _arrival_ids.has(id):
		# (a late joiner's Lich not built yet: dropped, not held. Its snapshots' state code shows
		# what it's doing once it's in; held, every summon and laugh missed meanwhile played at once)
		return
	var e = enemies.get(id)
	if e != null and is_instance_valid(e) and e.lich != null:
		e.lich.on_event(kind, data)
# --- /lich


# --- manpig: the Man Pig's events (state changes: windup, run, bite, skid, stun, rage, backoff, swing, turn,
# ...; snap, trample, idlevar), host -> every client. Damage never travels here: a hit on a guest reaches it
# once, from Avatar.take_damage (hurt_peer).
func manpig_event(e: Node, kind: String, data: Array) -> void:
	if online and multiplayer.is_server() and is_instance_valid(e):
		s_manpig_event.rpc(e.net_id, kind, data)


@rpc("authority", "call_remote", "reliable")
func s_manpig_event(id: int, kind: String, data: Array) -> void:
	if _arrival_ids.has(id):
		return       # (not built here yet: its snapshots' state code shows what it's doing once it is)
	var e = enemies.get(id)
	if e != null and is_instance_valid(e) and e.manpig != null:
		e.manpig.on_event(kind, data)
# --- /manpig


## Rockets / launcher grenades. Every peer gets a copy; only the host's copy
## deals damage to zombies. Each copy can hurt the local player.
func spawn_projectile(kind: String, pos: Vector3, vel: Vector3, damage: float, tier: int = 0) -> void:
	_spawn_projectile_local(kind, pos, vel, damage, "player" if is_host() else "p%d" % my_id(), tier)
	if online:
		c_projectile.rpc(kind, pos, vel, damage, tier)


@rpc("any_peer", "call_remote", "reliable")
func c_projectile(kind: String, pos: Vector3, vel: Vector3, damage: float, tier: int) -> void:
	_spawn_projectile_local(kind, pos, vel, damage, "p%d" % multiplayer.get_remote_sender_id(), tier)
	var a = avatars.get(multiplayer.get_remote_sender_id())
	if a != null and is_instance_valid(a):
		a.play_fire(kind, pos, [], 0)


func _spawn_projectile_local(kind: String, pos: Vector3, vel: Vector3, damage: float, source: String, tier: int = 0) -> void:
	if Game.world == null:
		return
	if kind == "sawbow":
		var sb := Sawblade.new()
		sb.tier = tier
		sb.damage = damage
		sb.source = source
		sb.shooter = Game.player if source == "player" or source == "p%d" % my_id() else null
		Game.world.add_child(sb)
		sb.launch(pos, vel)
	elif kind == "rpg":
		var rk := Rocket.new()
		rk.tier = tier
		rk.damage = damage
		rk.source = source
		rk.shooter = Game.player if source == "player" or source == "p%d" % my_id() else null
		Game.world.add_child(rk)
		rk.launch(pos, vel)
	else:
		var g := Grenade.new()
		g.source = source
		Game.world.add_child(g)
		g.global_position = pos
		g.linear_velocity = vel


# ================================================================ players

## A zombie on the host hit a remote player.
func hurt_peer(pid: int, amount: float, from: Vector3) -> void:
	if online:
		s_hurt.rpc_id(pid, amount, from)


func psychic_peer(pid: int, amount: float) -> void:
	if online:
		s_psychic.rpc_id(pid, amount)


@rpc("authority", "call_remote", "reliable")
func s_psychic(amount: float) -> void:
	if Game.player:
		Game.player.psychic_hit(amount)


## delay 0 cancels a stare (the Shade was spooked away).
func shade_stare(e: Node, delay: float) -> void:
	if online and multiplayer.is_server():
		s_shade_stare.rpc(e.net_id, delay)


@rpc("authority", "call_remote", "reliable")
func s_shade_stare(id: int, delay: float) -> void:
	if _later(id, s_shade_stare.bind(id, delay)):
		return
	var e = enemies.get(id)
	if e != null and is_instance_valid(e) and e.shade != null:
		if delay > 0.0:
			e.shade.begin_stare(delay)
		else:
			e.shade.stare_t = 0.0


func shade_flash(e: Node) -> void:
	if online and multiplayer.is_server():
		s_shade_flash.rpc(e.net_id)


@rpc("authority", "call_remote", "reliable")
func s_shade_flash(id: int) -> void:
	if _later(id, s_shade_flash.bind(id)):
		return
	var e = enemies.get(id)
	if e != null and is_instance_valid(e) and e.shade != null:
		e.shade.eye_flash()


@rpc("authority", "call_remote", "reliable")
func s_hurt(amount: float, from: Vector3) -> void:
	if Game.player:
		Game.player.take_damage(amount, from)


func revive(pid: int) -> void:
	if online:
		c_revive.rpc_id(pid, my_name)


@rpc("any_peer", "call_remote", "reliable")
func c_revive(by: String) -> void:
	if Game.player and Game.player.downed:
		Game.player.revive()
		Game.hud.toast("%s got you back up!" % by)


func _check_game_over() -> void:
	if not Game.started or Game.over or _over_sent:
		return
	if alive_players().is_empty():
		_over_sent = true
		var w: int = Game.waves.wave if Game.waves else 0
		s_game_over.rpc(w, Game.kills)
		_game_over_local(w, Game.kills)


@rpc("authority", "call_remote", "reliable")
func s_game_over(wave: int, kills: int) -> void:
	_game_over_local(wave, kills)


func _game_over_local(wave: int, kills: int) -> void:
	if Game.over:
		return
	Game.kills = kills
	if Game.waves:
		Game.waves.wave = wave
	Game.over = true
	if is_client():
		# (the host's last snapshots say speed 0 too, but they may all be lost)
		for id in enemies:
			if is_instance_valid(enemies[id]):
				enemies[id].net_speed = 0.0
	if Game.player and not Game.player.dead:
		Game.player.dead = true
	Game.hud.game_over()


## Everyone who is dead or downed comes back at the start of a wave.
func respawn_all() -> void:
	if Game.player:
		Game.player.respawn()
	if online:
		s_respawn.rpc()


@rpc("authority", "call_remote", "reliable")
func s_respawn() -> void:
	if Game.player:
		Game.player.respawn()


# ================================================================ waves

func wave_sync(wave: int, state: String, timer: float, remaining: int) -> void:
	if online and multiplayer.is_server():
		s_wave.rpc(wave, state, timer, remaining)


@rpc("authority", "call_remote", "unreliable_ordered")
func s_wave(wave: int, state: String, timer: float, remaining: int) -> void:
	var w = Game.waves
	if w:
		w.wave = wave
		w.state = state
		w.timer = timer
		w.remote_remaining = remaining


func wave_event(kind: String, wave: int, bonus: int) -> void:
	if online and multiplayer.is_server():
		s_wave_event.rpc(kind, wave, bonus)


@rpc("authority", "call_remote", "reliable")
func s_wave_event(kind: String, wave: int, bonus: int) -> void:
	if Game.waves:
		Game.waves.play_event(kind, wave, bonus)


func request_start_wave() -> void:
	if is_client():
		c_start_wave.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func c_start_wave() -> void:
	if multiplayer.is_server() and Game.waves and Game.waves.state != "active":
		Game.waves.timer = 0.0


# ================================================================ restart

func host_restart() -> void:
	if online and multiplayer.is_server():
		s_restart.rpc()


@rpc("authority", "call_remote", "reliable")
func s_restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
