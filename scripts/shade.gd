extends Node3D
## The Shade: a zombie that never walks. It perches high up (wall tops,
## columns, roofs) and blinks around the arena. Every 5-10 seconds it blinks
## in beside a random player, 45 degrees off where they're looking (at the edge
## of their view), and stares
## at them: its eyes charge for 0.7-1.4 seconds, then flash bright purple and hurt
## them telepathically if it can still see them. It blinks out again after a second, or the moment someone shoots at it.
##
## Every blink, at both ends: a flickering x-ray glimpse of its skeleton, a
## shockwave of bent air around its body, a purple flash and a pop.
##
## The host runs the brain (host_tick). Clients only see position jumps in the
## snapshots and play the same effects (blink_fx), so nothing extra is synced.

const SHOCK := preload("res://shaders/shockwave.gdshader")

var e: CharacterBody3D           # the enemy this brain drives
var state := "perch"             # perch | ambush
var hop_t := 2.0                 # next blink to another perch
var ambush_t := 7.0              # next ambush
var ambush_left := 0.0           # time left beside the victim
var victim: Node3D = null
var spooked := false
var spook_cd := 0.0
var hurt_acc := 0.0              # damage taken since it last blinked
var fleeing := false             # took its quarter: untouchable until the blink happens
var bones: Array = []          # the x-ray skeleton, built into the Shade's own joints
var ghosts: Array = []         # a frozen copy of those bones, left behind where it blinked from
var ghost_root: Node3D
var hide_t := 0.0                # body hidden while the skeleton shows at the arrival point
var flick_t := 0.0
var skel_t := [0.0, 0.0]
var light: OmniLight3D
var floor_t := 0.5
var _stare_host := 0.0           # host: time until the stare lands
var stare_t := 0.0               # telepathic attack: time until the eyes flash
var stare_len := 1.5
var eye_t := 0.0                 # eyes blazing after the flash
var _stare_snd: AudioStreamPlayer3D   # host: the stare charging (shiss), cut when the eyes flash, the stare is called off or the Shade dies
var eye_mat: StandardMaterial3D  # this Shade's own eyes, so they can charge up
var eye_meshes: Array = []
const EYE_BASE := Color(2.0, 0.35, 3.6)
const PSY_RANGE := 14.0

static var _perches: Array = []  # shared between shades: [position, height]
static var _perch_age := 999.0
static var _perch_world: Node = null
static var _scan_x := 999.0       # the row the incremental scan is on (> 24: not scanning)
static var _scan_buf: Array = []


func _ready() -> void:
	if _perch_world != Game.world:
		_perch_world = Game.world
		_perch_age = 999.0
		_perches.clear()
		_scan_x = 999.0
	_build_bones()
	eye_mat = Art.shade_eye_mat.duplicate()
	for m in e.all_meshes:
		if is_instance_valid(m) and m.has_meta("eye"):
			(m as MeshInstance3D).material_override = eye_mat
			eye_meshes.append(m)
	# a faint purple glow off its eyes, so you can spot it on the walls
	light = OmniLight3D.new()
	light.light_color = Color(0.6, 0.25, 1.0)
	light.light_energy = 1.1
	light.omni_range = 2.6
	light.light_volumetric_fog_energy = 0.6
	e.add_child(light)
	light.position = Vector3(0, 1.6 * e.s, -0.25)
	ambush_t = randf_range(5.0, 10.0)
	hop_t = randf_range(0.2, 0.6)
	if OS.has_environment("GP_SHADE_FILM"):
		ambush_t = 1.2
		hop_t = 0.0  # first thing it does is blink up onto a perch


func _process(delta: float) -> void:
	# the ghost left behind, and the bones showing through at the new spot,
	# flicker like a bad signal and then vanish
	if skel_t[0] > 0.0:
		skel_t[0] -= delta
		ghost_root.visible = skel_t[0] > 0.0 and randf() < 0.8
	if skel_t[1] > 0.0:
		skel_t[1] -= delta
		_bones_visible(skel_t[1] > 0.0 and randf() < 0.85)
	if hide_t > 0.0:
		hide_t -= delta
		_flesh_visible(false)
		if hide_t <= 0.0:
			flick_t = 0.12
	elif flick_t > 0.0:
		flick_t -= delta
		_flesh_visible(randf() < 0.6 or flick_t <= 0.0)
	light.visible = _flesh_on
	_eyes(delta)


## Eyes charge up during the stare, then blaze bright purple for a moment.
func _eyes(delta: float) -> void:
	var k := 0.0
	if stare_t > 0.0:
		stare_t -= delta
		var u := 1.0 - clampf(stare_t / stare_len, 0.0, 1.0)
		k = u * u * 1.6 + sin(Time.get_ticks_msec() * 0.03) * 0.15 * u
	if eye_t > 0.0:
		eye_t -= delta
		k = 1.0 + 6.0 * clampf(eye_t / 0.5, 0.0, 1.0)
	eye_mat.albedo_color = EYE_BASE * (1.0 + k)
	var sc := 1.0 + k * 0.12
	for m in eye_meshes:
		if is_instance_valid(m):
			(m as Node3D).scale = Vector3.ONE * sc
	light.light_energy = 1.1 + k * 1.6
	light.omni_range = 2.6 + k * 0.6
	_veins(k)


## Its veins pulse violet with a slow, heavy heartbeat (a double thump), and
## burn brighter and faster as its stare charges, blazing when it strikes.
var _beat := 0.0


func _veins(k: float) -> void:
	if e.body_mi == null:
		return
	_beat += get_process_delta_time() * (0.9 + k * 1.6)          # beats a second: quicker when it's attacking
	var ph := fmod(_beat, 1.0)
	var thump := exp(-pow((ph - 0.08) / 0.06, 2.0)) + 0.6 * exp(-pow((ph - 0.3) / 0.06, 2.0))
	var glow := (0.35 + 1.1 * thump) * (1.0 + k * 1.8)
	e.body_mi.set_instance_shader_parameter("vein_glow", glow)


## Host and puppets: start the stare (eyes slowly charging).
func begin_stare(delay: float) -> void:
	stare_len = delay
	stare_t = delay
	eye_t = 0.0


## Host and puppets: the eyes flash.
func eye_flash() -> void:
	stare_t = 0.0
	eye_t = 0.5
	_cut_stare_snd()
	var at := _eye_pos()
	Fx.flash_light(at, Color(0.7, 0.2, 1.0), 6.0, 7.0, 0.3)
	Sfx.play3d_pitched(Sfx.pick("sblink"), at, 4.0, 0.45, 0.05, 40.0)


## The stare's charge (shiss) holds high up to the flash; it ends where the eyes flash (or where the
## stare is called off), pulled away in 80 ms, so the flash lands on its own and no hiss is left
## standing where the Shade was.
func _cut_stare_snd() -> void:
	if is_instance_valid(_stare_snd):
		var sp := _stare_snd
		var tw := sp.create_tween()
		tw.tween_property(sp, "volume_db", sp.volume_db - 30.0, 0.08)
		tw.tween_callback(sp.queue_free)
	_stare_snd = null


## Killed mid-stare (an afterburn tick can finish it during an ambush) or the world torn down: the
## charge must not play on where the Shade stood. (The player lives under Game.world, not here.)
func _exit_tree() -> void:
	if is_instance_valid(_stare_snd) and _stare_snd.is_inside_tree():
		_cut_stare_snd()
	_stare_snd = null


func _eye_pos() -> Vector3:
	for m in eye_meshes:
		if is_instance_valid(m):
			return (m as Node3D).global_position
	return e.global_position + Vector3.UP * 1.8 * e.s


## Can it see the victim from its eyes?
func _sees(p: Node3D) -> bool:
	var from := _eye_pos()
	var to: Vector3 = p.global_position + Vector3.UP * 1.5
	if from.distance_to(to) > PSY_RANGE:
		return false
	var fwd := -e.global_basis.z
	var flat := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	if fwd.dot(flat) < 0.5:
		return false
	return Game.raycast(from, to, Game.L_WORLD | Game.L_BUILD).is_empty()


var _flesh_on := true


func _flesh_visible(on: bool) -> void:
	if on == _flesh_on:
		return
	_flesh_on = on
	for m in e.all_meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).visible = on


func _bones_visible(on: bool) -> void:
	for bmi in bones:
		(bmi as MeshInstance3D).visible = on


# ------------------------------------------------------------------ host brain

func host_tick(delta: float) -> void:
	spook_cd -= delta
	if _perch_age > 0.0:
		_perch_age += delta
	if _perch_age > 15.0 and _scan_x > 24.0:
		_scan_x = -24.0                 # time for a fresh scan (players build): a few rows a frame
		_scan_buf = []
	_scan_step()
	var players: Array = Net.alive_players()
	match state:
		"perch":
			hop_t -= delta
			ambush_t -= delta
			floor_t -= delta
			if floor_t <= 0.0:
				floor_t = 0.5
				if not _has_floor(e.global_position):
					spooked = true   # its perch was destroyed under it: blink somewhere else
			_face(_nearest(players), delta, 4.0)
			if spooked or hop_t <= 0.0:
				spooked = false
				hop_t = randf_range(2.5, 5.5)
				_blink_to_perch(players)
			elif ambush_t <= 0.0 and not players.is_empty():
				if not _try_ambush(players.pick_random()):
					ambush_t = 1.0   # no room beside them: try again shortly
		"ambush":
			ambush_left -= delta
			if is_instance_valid(victim) and not victim.dead:
				_face(victim, delta, 12.0)
			if _stare_host > 0.0 and not spooked:
				_stare_host -= delta
				if _stare_host <= 0.0:
					Net.shade_flash(e)
					eye_flash()
					if is_instance_valid(victim) and not victim.dead and victim.get("downed") != true and victim.get("state") != 1 and _sees(victim):
						_psychic(victim)
			if spooked or ambush_left <= 0.0 or not is_instance_valid(victim) or victim.dead:
				spooked = false
				state = "perch"
				victim = null
				_stare_host = 0.0
				_cut_stare_snd()
				if stare_t > 0.0:
					stare_t = 0.0
					Net.shade_stare(e, 0.0)
				ambush_t = randf_range(5.0, 10.0)
				hop_t = randf_range(2.5, 5.5)
				_blink_to_perch(players)
	# hit timing of the swipe uses the normal zombie attack
	if e.attacking > 0.0:
		var prev: float = e.attacking
		e.attacking -= delta
		if prev > e.ATTACK_TIME * 0.45 and e.attacking <= e.ATTACK_TIME * 0.45 and not e.hit_done:
			e.hit_done = true
			e._attack_hit()
	e.velocity = Vector3.ZERO
	e._animate(delta, 0.0)


func _psychic(p: Node3D) -> void:
	if p == Game.player:
		p.psychic_hit(e.damage)
	elif p.get("peer_id") != null:
		Net.psychic_peer(int(p.get("peer_id")), e.damage)


## While it comes at you - blinking in, staring, flashing - nothing hurts it.
## It can only be hurt on a perch, between attacks. (Puppets go by the stare
## the host sent them.)
func untouchable() -> bool:
	if e.puppet:
		return stare_t > 0.0 or eye_t > 0.0
	return state == "ambush"


## Someone hit it for `dmg`. Past a quarter of its health since it last
## moved, it always blinks away: it won't stand there and soak a burst.
func spook(dmg: float = 0.0) -> void:
	hurt_acc += dmg
	if hurt_acc >= e.max_hp * 0.25:
		hurt_acc = 0.0
		fleeing = true             # already going: nothing more lands until it has blinked
		spooked = true
		spook_cd = 0.8
		if OS.has_environment("GP_SHADE"):
			print("SHADE took a quarter of its health: blinking away (hp %.0f/%.0f)" % [e.hp, e.max_hp])
		return
	if state == "ambush":
		spooked = true
	elif spook_cd <= 0.0 and randf() < 0.35:
		spooked = true     # on a perch it sometimes blinks away when hit
	spook_cd = 0.8


func _try_ambush(p: Node3D) -> bool:
	var yaw: float = p.yaw if p == Game.player else float(p.get("net_yaw"))
	var look := Vector3(-sin(yaw), 0.0, -cos(yaw))
	# 45 degrees off where they're looking, left or right: just inside the edge
	# of the view, so you catch it there and have to turn to it
	var right := look.cross(Vector3.UP)
	var sides := [(look + right).normalized(), (look - right).normalized()]
	sides.shuffle()
	if OS.has_environment("GP_SHADE_FRONT"):
		sides = [look * 1.9]   # debug filming only: appear in front of the camera
	for side in sides:
		for dist in [randf_range(1.6, 2.1), 1.3]:
			var spot := _ground_spot((p.global_position + (side as Vector3) * dist), p.global_position.y)
			if spot == Vector3.INF:
				continue
			if not Game.raycast(p.global_position + Vector3.UP * 1.3, spot + Vector3.UP * 1.3, Game.L_WORLD | Game.L_BUILD).is_empty():
				continue
			var to: Vector3 = p.global_position - spot
			blink_to(spot, atan2(-to.x, -to.z))
			state = "ambush"
			victim = p
			# no claws: it just looks at you, and its eyes charge
			var d := 1.05 if OS.has_environment("GP_SHADE_FILM") else randf_range(0.7, 1.4)
			_stare_host = d
			ambush_left = d + 0.6
			e._target_node = p
			e._target_t = 5.0
			begin_stare(d)
			Net.shade_stare(e, d)
			_stare_snd = Sfx.play3d_pitched(Sfx.pick("shiss"), spot + Vector3.UP * 1.5, 2.0, 1.0, 0.08, 30.0)
			return true
	return false


func _ground_spot(at: Vector3, near_y: float) -> Vector3:
	var hit := Game.raycast(at + Vector3.UP * 1.6, at + Vector3.DOWN * 3.0, Game.L_WORLD | Game.L_BUILD)
	if hit.is_empty() or absf(hit.position.y - near_y) > 0.9 or hit.normal.y < 0.7:
		return Vector3.INF
	var pos: Vector3 = hit.position
	return pos if _fits(pos) else Vector3.INF


func _has_floor(p: Vector3) -> bool:
	var hit := Game.raycast(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.35, Game.L_WORLD | Game.L_BUILD)
	return not hit.is_empty()


## Does the body fit here without being inside a wall?
func _fits(pos: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * e.s
	cap.height = 1.75 * e.s
	q.shape = cap
	q.transform = Transform3D(Basis(), pos + Vector3.UP * (0.925 * e.s + 0.08))
	q.collision_mask = Game.L_WORLD | Game.L_BUILD
	return e.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _nearest(players: Array) -> Node3D:
	var best: Node3D = null
	var bd := 1e9
	for pl in players:
		var d: float = (pl as Node3D).global_position.distance_squared_to(e.global_position)
		if d < bd:
			bd = d
			best = pl
	return best


func _face(p: Node3D, delta: float, rate: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	var to: Vector3 = p.global_position - e.global_position
	if Vector2(to.x, to.z).length() > 0.05:
		e.rotation.y = rotate_toward(e.rotation.y, atan2(-to.x, -to.z), rate * delta)


# ------------------------------------------------------------------ perches

## High places it can stand: wall tops, columns, car roofs, tall buildables.
## Found by dropping rays over the arena, two rows a frame (a whole scan in one
## go was thousands of physics queries in a single frame: a hitch every time),
## and refreshed now and then because players build. A perch needs headroom
## over it, and the map can cap how high one may be (the mine has a roof).
func _scan_step() -> void:
	if _scan_x > 24.0:
		return
	var top: float = Game.get_meta("perch_top", 12.0)
	for row in 2:
		if _scan_x > 24.0:
			break
		var x := _scan_x
		var z := -24.0
		while z <= 24.0:
			var hit := Game.raycast(Vector3(x, top, z), Vector3(x, 0.5, z), Game.L_WORLD | Game.L_BUILD)
			if not hit.is_empty() and hit.normal.y > 0.8 and hit.position.y >= 1.7:
				var p: Vector3 = hit.position
				var ok := Game.raycast(p + Vector3.UP * 0.2, p + Vector3.UP * 2.3, Game.L_WORLD | Game.L_BUILD).is_empty()
				if ok:
					for o in [Vector3(0.17, 0, 0), Vector3(-0.17, 0, 0), Vector3(0, 0, 0.17), Vector3(0, 0, -0.17)]:
						var h2 := Game.raycast(p + o + Vector3.UP * 0.5, p + o + Vector3.DOWN * 0.4, Game.L_WORLD | Game.L_BUILD)
						if h2.is_empty() or absf(h2.position.y - p.y) > 0.15:
							ok = false
							break
				if ok and _fits(p):
					_scan_buf.append(p)
			z += 1.0
		_scan_x += 1.0
	if _scan_x > 24.0:
		_perches = _scan_buf
		_perch_age = 0.001


## No perches (none found yet, or a map without high places): a spot on the
## floor out in the dark, a fair way from everyone.
func _floor_spot(players: Array) -> Vector3:
	var nm: RID = e.get_world_3d().navigation_map
	for i in 14:
		var p := NavigationServer3D.map_get_random_point(nm, 1, false)
		var g := Game.raycast(p + Vector3.UP * 1.0, p + Vector3.DOWN * 2.0, Game.L_WORLD | Game.L_BUILD)
		if g.is_empty():
			continue
		p = g.position                    # the navmesh floats a little: stand on the actual ground
		var near := 1e9
		for pl in players:
			near = minf(near, (pl as Node3D).global_position.distance_to(p))
		if near >= 8.0 and near <= 28.0 and _fits(p):
			return p
	return Vector3.INF


func _blink_to_perch(players: Array) -> void:
	if _perches.is_empty():
		var fs := _floor_spot(players)
		if OS.has_environment("GP_SHADE"):
			print("SHADE floor spot -> %s" % str(fs))
		if fs != Vector3.INF:
			var n0 := _nearest(players)
			blink_to(fs, atan2(-(n0.global_position - fs).x, -(n0.global_position - fs).z) if n0 else e.rotation.y)
		return
	var best := Vector3.INF
	var best_score := -1e9
	for i in mini(_perches.size(), 40):
		var p: Vector3 = _perches.pick_random()
		if p.distance_to(e.global_position) < 4.0:
			continue
		if not _has_floor(p):
			continue   # the wall it was standing on got knocked down since the scan
		var score := p.y * 1.5 + randf() * 2.5
		var near := 1e9
		var sees := false
		for pl in players:
			var d: float = (pl as Node3D).global_position.distance_to(p)
			near = minf(near, d)
			if not sees and Game.raycast(p + Vector3.UP * 1.5, (pl as Node3D).global_position + Vector3.UP * 1.3, Game.L_WORLD | Game.L_BUILD).is_empty():
				sees = true
		if near < 6.0 or near > 28.0:
			score -= 6.0
		if sees:
			score += 3.0   # it likes to watch you
		if score > best_score:
			best_score = score
			best = p
	if best == Vector3.INF:
		return
	var yaw: float = e.rotation.y
	var n := _nearest(players)
	if n:
		var to: Vector3 = n.global_position - best
		yaw = atan2(-to.x, -to.z)
	blink_to(best, yaw)


# ------------------------------------------------------------------ the blink

func blink_to(pos: Vector3, yaw: float) -> void:
	hurt_acc = 0.0                  # a fresh quarter at every new spot
	fleeing = false
	var old: Vector3 = e.global_position
	e.global_position = pos
	e.rotation.y = yaw
	e.velocity = Vector3.ZERO
	blink_fx(old, pos)
	if OS.has_environment("GP_SHADE"):
		var extra := ""
		var pl = Game.player
		if pl:
			var look := Vector3(-sin(pl.yaw), 0.0, -cos(pl.yaw))
			var rel: Vector3 = (pos - pl.global_position) * Vector3(1, 0, 1)
			extra = " angle_to_look=%.0f dist=%.2f" % [rad_to_deg(look.angle_to(rel.normalized())), rel.length()]
		print("SHADE t=%.2f blink -> %s height=%.2f%s hp=%d" % [Time.get_ticks_msec() / 1000.0, str(pos.snapped(Vector3.ONE * 0.1)), pos.y, extra, e.hp])


## The look and sound of a blink between two points (host and clients alike).
func blink_fx(from: Vector3, to: Vector3) -> void:
	if e.puppet and OS.has_environment("GP_SHADE"):
		print("SHADE puppet blink fx -> %s" % str(to.snapped(Vector3.ONE * 0.1)))
	# what it looked like as it left: every bone, frozen where it was
	var body_inv := e.global_transform.affine_inverse()
	var old_xf := Transform3D(e.global_basis, from)
	for i in bones.size():
		(ghosts[i] as MeshInstance3D).global_transform = old_xf * (body_inv * (bones[i] as MeshInstance3D).global_transform)
	ghost_root.visible = true
	skel_t[0] = 0.2
	# and here: the skeleton shows first, the flesh flickers back over it
	_bones_visible(true)
	skel_t[1] = 0.17
	hide_t = 0.13
	_flesh_visible(false)
	for at in [from, to]:
		var c: Vector3 = at + Vector3.UP * 1.0 * e.s
		_shock_contour(at - to)
		Fx.flash_light(c, Color(0.62, 0.25, 1.0), 3.0, 6.0, 0.18)
		Fx.particles(c, Vector3.UP, Color(0.7, 0.4, 1.4), 10, 2.5, 180.0, 0.35, 0.05, 0.0, true)
		Sfx.play3d_pitched(Sfx.pick("sblink"), c, 0.0, 1.0, 0.1, 45.0)


const WARP := preload("res://shaders/body_warp.gdshader")
const RING := preload("res://shaders/shock_ring.gdshader")
const CONTOUR := preload("res://shaders/shock_contour.gdshader")
# the body as capsules for the outline: [from pivot, to pivot (or "" = to the end of the part), radius]
const CAPSULES := [["hips", "chest", 0.15], ["chest", "head", 0.16], ["head", "", 0.11],
	["arm_l", "fore_l", 0.05], ["fore_l", "", 0.045], ["arm_r", "fore_r", 0.05], ["fore_r", "", 0.045],
	["leg_l", "shin_l", 0.07], ["shin_l", "", 0.055], ["leg_r", "shin_r", 0.07], ["shin_r", "", 0.055]]


## A shockwave that follows the outline of its body, swelling outward from it.
## `shift` moves it to where it blinked from (same pose, other place).
func _shock_contour(shift: Vector3) -> void:
	if Game.world == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var right := cam.global_basis.x.normalized()
	var up := cam.global_basis.y.normalized()
	var centre: Vector3 = (e.pivots["hips"] as Node3D).global_position + shift
	var segs := PackedVector4Array()
	var radii := PackedFloat32Array()
	for cp in CAPSULES:
		var a_name: String = cp[0]
		if e.severed.has(a_name) or not e.pivots.has(a_name):
			continue
		var pa: Node3D = e.pivots[a_name]
		var a3: Vector3 = pa.global_position + shift
		var b3: Vector3
		if String(cp[1]) == "":
			b3 = pa.global_transform * ((e.part_center[a_name] as Vector3) * 2.0) + shift   # the far end of the part
			if a_name == "head":
				a3 = pa.global_transform * (e.part_center[a_name] as Vector3) + shift
				b3 = a3
		else:
			b3 = (e.pivots[cp[1]] as Node3D).global_position + shift
		var a2 := Vector2((a3 - centre).dot(right), (a3 - centre).dot(up))
		var b2 := Vector2((b3 - centre).dot(right), (b3 - centre).dot(up))
		segs.append(Vector4(a2.x, a2.y, b2.x, b2.y))
		radii.append(float(cp[2]) * e.s)
	var half: float = 1.7 * e.s
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = CONTOUR
	mat.set_shader_parameter("nseg", segs.size())
	mat.set_shader_parameter("segs", segs)
	mat.set_shader_parameter("radii", radii)
	mat.set_shader_parameter("half_size", half)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	Game.world.add_child(mi)
	mi.global_position = centre
	mi.scale = Vector3(half, half, 1.0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, 0.45)
	tw.tween_callback(mi.queue_free)


## A small shockwave: a ring of bent air bursting out from the body.
func _shock_ring(at: Vector3, delay: float, power: float) -> void:
	if Game.world == null:
		return
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = RING
	mat.set_shader_parameter("t", 0.0)
	mat.set_shader_parameter("strength", 0.12 * power)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	mi.visible = delay <= 0.0
	Game.world.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * 0.95 * e.s         # reaches about 0.9 m out from its centre: a small one
	var tw := mi.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_callback(func() -> void: mi.visible = true)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, 0.42)
	tw.tween_callback(mi.queue_free)


## A shell traced from the Shade's own body (offset by `shift`, so the
## departure point gets one too), swelling and fading over a third of a second.
func _body_warp(shift: Vector3) -> void:
	if Game.world == null:
		return
	var root := Node3D.new()
	Game.world.add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = WARP
	var src: Array = e.all_meshes
	if e.skel != null:
		src = []
		for k in e.part_meshes:
			for pm in e.part_meshes[k]:
				if is_instance_valid(pm) and pm.has_meta("piece"):
					src.append(pm)
	for m in src:
		if not is_instance_valid(m) or (m as MeshInstance3D).mesh == null or m.has_meta("eye"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = (m as MeshInstance3D).mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.global_transform = Transform3D((m as MeshInstance3D).global_basis, (m as MeshInstance3D).global_position + shift)
	var tw := root.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("t", v), 0.0, 1.0, 0.34)
	tw.tween_callback(root.queue_free)


func _shockwave(at: Vector3) -> void:
	if Game.world == null:
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 18
	sm.rings = 9
	mi.mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = SHOCK
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Game.world.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * 0.35
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.9, 1.5, 1.9) * e.s, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(f: float) -> void: mat.set_shader_parameter("fade", f), 1.0, 0.0, 0.32)
	tw.chain().tween_callback(mi.queue_free)


## The x-ray skeleton, built bone by bone into the Shade's own joints and sized
## by its own proportions, so it is exactly its skeleton, in exactly its pose.
func _build_bones() -> void:
	var sc: float = e.s
	var w := 0.82                    # the Shade's thin build (enemy.gd bulk for "shade")
	var bone := StandardMaterial3D.new()
	bone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bone.albedo_color = Color(0.4, 0.32, 0.65, 0.25)    # a faint additive violet glow, like an x-ray, mostly see-through
	bone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bone.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bone.disable_fog = true
	var eye := StandardMaterial3D.new()
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.albedo_color = Color(2.2, 0.5, 4.0, 0.35)
	eye.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eye.render_priority = 1
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.06, 0.02, 0.1, 0.25)
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pv: Dictionary = e.pivots
	# pelvis
	var hips: Node3D = pv["hips"]
	_bb(hips, Vector3(0.24 * w, 0.07, 0.08), Vector3(0, -0.02, 0.0), bone)
	for sx in [-1.0, 1.0]:
		_bb(hips, Vector3(0.1, 0.12, 0.035), Vector3(sx * 0.1 * w, 0.03, 0.01), bone, Vector3(0, 0, sx * 0.45))   # iliac wings
	_bb(hips, Vector3(0.05, 0.09, 0.04), Vector3(0, 0.0, 0.06), bone)                                           # sacrum
	# spine, ribs, sternum, collarbones, shoulder blades, neck
	var chest: Node3D = pv["chest"]
	for k in 10:
		_bb(chest, Vector3(0.045, 0.04, 0.045), Vector3(0, -0.06 + k * 0.062, 0.075), bone)
	for k in 6:
		var y := 0.22 + k * 0.045
		var rw := (0.15 - absf(k - 2.0) * 0.01) * w
		for sx in [-1.0, 1.0]:
			_bs(chest, Vector3(sx * 0.02, y, 0.07), Vector3(sx * rw, y - 0.02, 0.0), 0.008, bone)
			_bs(chest, Vector3(sx * rw, y - 0.02, 0.0), Vector3(sx * 0.03, y - 0.06, -0.1), 0.007, bone)
	_bs(chest, Vector3(0, 0.46, -0.105), Vector3(0, 0.25, -0.105), 0.013, bone)
	for sx in [-1.0, 1.0]:
		_bs(chest, Vector3(sx * 0.025, 0.5, -0.09), Vector3(sx * 0.21 * w, 0.47, -0.01), 0.011, bone)
		_bb(chest, Vector3(0.09, 0.12, 0.02), Vector3(sx * 0.1 * w, 0.4, 0.095), bone, Vector3(0, 0, sx * 0.2))
	for k in 3:
		_bb(chest, Vector3(0.035, 0.03, 0.035), Vector3(0, 0.53 + k * 0.035, 0.03), bone)
	# skull, sockets, eyes, nose, cheekbones, teeth; the lower jaw rides the real jaw
	var head: Node3D = pv["head"]
	var ho: Vector3 = e.head_off           # the sculpted body's skull sits lower than the procedural one
	var hb := Node3D.new()
	head.add_child(hb)
	hb.position = ho * sc
	head = hb
	_bsph(head, 0.096, Vector3(0, 0.168, 0.016), Vector3(0.92, 1.0, 1.06), bone)
	for sx in [-1.0, 1.0]:
		_bsph(head, 0.024, Vector3(sx * 0.041, 0.155, -0.075), Vector3(1.0, 0.85, 0.6), dark)
		_bsph(head, 0.011, Vector3(sx * 0.041, 0.155, -0.088), Vector3.ONE, eye)
		_bs(head, Vector3(sx * 0.03, 0.125, -0.085), Vector3(sx * 0.085, 0.13, -0.02), 0.009, bone)          # cheekbone
	_bb(head, Vector3(0.022, 0.03, 0.02), Vector3(0, 0.122, -0.092), dark)                                      # nasal cavity
	_bb(head, Vector3(0.07, 0.016, 0.03), Vector3(0, 0.088, -0.078), bone)                                      # upper teeth
	var jaw: Node3D = e.jaw
	if e.skel != null:
		# its jaw never opens (sewn shut): hang the lower jaw off the skull
		jaw = Node3D.new()
		head.add_child(jaw)
		jaw.position = Vector3(0, 0.07, -0.01) * sc
	for sx in [-1.0, 1.0]:
		_bs(jaw, Vector3(sx * 0.05, 0.01, 0.0), Vector3(sx * 0.035, -0.03, -0.075), 0.01, bone)               # mandible
	_bb(jaw, Vector3(0.06, 0.02, 0.025), Vector3(0, -0.03, -0.085), bone)                                       # chin
	_bb(jaw, Vector3(0.06, 0.014, 0.025), Vector3(0, 0.0, -0.08), bone)                                         # lower teeth
	# arms and clawed hands
	for sfx in ["_l", "_r"]:
		var sx := -1.0 if sfx == "_l" else 1.0
		var up: Node3D = pv["arm" + sfx]
		_bsph(up, 0.03, Vector3.ZERO, Vector3.ONE, bone)
		_bs(up, Vector3(0, -0.02, 0), Vector3(0, -0.28, 0), 0.017, bone)                                       # humerus
		var fore: Node3D = pv["fore" + sfx]
		_bs(fore, Vector3(0.008, -0.01, 0), Vector3(0.01, -0.27, 0), 0.009, bone)                               # ulna
		_bs(fore, Vector3(-0.008, -0.01, -0.004), Vector3(-0.01, -0.27, -0.006), 0.008, bone)                   # radius
		_bb(fore, Vector3(0.05 * w, 0.03, 0.025), Vector3(0, -0.29, -0.004), bone)                              # wrist
		for f in 4:
			var fx := (-0.022 + f * 0.015) * w
			_bs(fore, Vector3(fx, -0.305, -0.006), Vector3(fx, -0.355, -0.03), 0.004, bone)
			_bs(fore, Vector3(fx, -0.355, -0.03), Vector3(fx, -0.385, -0.055), 0.0035, bone)
		_bs(fore, Vector3(sx * -0.026 * w, -0.285, -0.01), Vector3(sx * -0.04 * w, -0.315, -0.04), 0.005, bone)  # thumb
	# legs and feet
	for sfx in ["_l", "_r"]:
		var thigh: Node3D = pv["leg" + sfx]
		_bsph(thigh, 0.03, Vector3.ZERO, Vector3.ONE, bone)
		_bs(thigh, Vector3(0, -0.02, 0), Vector3(0, -0.42, 0.0), 0.022, bone)                                  # femur
		var shin: Node3D = pv["shin" + sfx]
		_bsph(shin, 0.022, Vector3(0, 0.0, -0.045), Vector3.ONE, bone)                                          # kneecap
		_bs(shin, Vector3(0, -0.02, -0.01), Vector3(0, -0.42, -0.005), 0.018, bone)                             # tibia
		_bs(shin, Vector3(0.025, -0.04, 0.005), Vector3(0.022, -0.41, 0.005), 0.008, bone)                      # fibula
		_bb(shin, Vector3(0.06 * w, 0.03, 0.16), Vector3(0, -0.45, -0.04), bone)                                # foot
	_bones_visible(false)
	# the ghost pool: one top-level copy of every bone
	ghost_root = Node3D.new()
	ghost_root.top_level = true
	add_child(ghost_root)
	ghost_root.visible = false
	for bmi in bones:
		var g := MeshInstance3D.new()
		g.mesh = (bmi as MeshInstance3D).mesh
		g.material_override = (bmi as MeshInstance3D).material_override
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.top_level = true
		ghost_root.add_child(g)
		ghosts.append(g)


func _track(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bones.append(mi)


## A bone box / segment / ball in a pivot's own space (model units, scaled by the Shade's size).
func _bb(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sc: float = e.s
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size * sc
	mi.mesh = bm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos * sc
	mi.rotation = rot
	_track(mi)


func _bs(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var sc: float = e.s
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * sc
	cm.bottom_radius = r * sc * 1.15
	cm.height = a.distance_to(b) * sc
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	parent.add_child(mi)
	var y := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) * 0.5 * sc)
	_track(mi)


func _bsph(parent: Node3D, r: float, pos: Vector3, scl: Vector3, mat: Material) -> void:
	var sc: float = e.s
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * sc
	sm.height = r * 2.0 * sc
	sm.radial_segments = 8
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos * sc
	mi.scale = scl
	_track(mi)
