extends Node
## Boots the game: low-res PS1 viewport + post shader, gloomy environment,
## the map, the player, waves and the HUD. Routes input and handles pausing.

const MapBuilder = preload("res://scripts/map.gd")
const Player = preload("res://scripts/player.gd")
const Waves = preload("res://scripts/waves.gd")
const Hud = preload("res://scripts/hud.gd")
const Builds = preload("res://scripts/builds.gd")
const WeaponCrate = preload("res://scripts/shop/weapon_crate.gd")
const Bench = preload("res://scripts/shop/upgrade_bench.gd")
const SacrificeBox = preload("res://scripts/shop/sacrifice_box.gd")
const MenuScene = preload("res://scripts/menu_scene.gd")
const EnemyM = preload("res://scripts/enemy.gd")

var svc: SubViewportContainer
var sv: SubViewport
var world: Node3D
var map: RefCounted
var env: Environment
var moon: DirectionalLight3D
const ForestMap = preload("res://scripts/maps/forest.gd")
const FoundryMap = preload("res://scripts/maps/foundry.gd")
const MineMap = preload("res://scripts/maps/mine.gd")
const SlaughterMap = preload("res://scripts/maps/slaughterhouse.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var waves: Node
var post_mat: ShaderMaterial
var flicker_t := 0.0
var paused_online := false
var menu: Node3D = null


func _ready() -> void:
	Game.reset()
	Game.main = self
	Net.reset_world()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# performance: every point light that casts shadows (muzzle flashes, lamps,
	# fires, explosions) renders them in two passes instead of six cube faces;
	# with a crowd of skinned zombies about, each face was a full extra pass
	get_tree().node_added.connect(_light_added)

	# --- low resolution 3D view, upscaled with nearest filtering
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = Game.VIEW_SHRINK
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	svc.material = post_mat
	add_child(svc)
	sv = SubViewport.new()
	sv.audio_listener_enable_3d = true
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.positional_shadow_atlas_size = 2048
	sv.process_mode = Node.PROCESS_MODE_PAUSABLE
	svc.add_child(sv)

	world = Node3D.new()
	world.name = "World"
	sv.add_child(world)
	Game.world = world

	_environment()

	# the menu always sits on the compound; a game loads whichever map was picked
	for_menu = not Game.started and not Net.online and Game.pending_start == ""
	if for_menu:
		Game.map_id = "compound"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map=") and not Game.has_meta("map_arg_used"):
			Game.map_id = arg.trim_prefix("--map=")   # debug: start on a given map
			Game.set_meta("map_arg_used", true)
	match Game.map_id:
		"forest":
			map = ForestMap.new()
		"foundry":
			map = FoundryMap.new()
		"mine":
			map = MineMap.new()
		"slaughterhouse":
			map = SlaughterMap.new()
		_:
			map = MapBuilder.new()
	# the level is put together hidden and shown once it's merged (below): shown, every light
	# was paired with every part as it went in (the Foundry: ~125 MB more, never given back)
	world.visible = false
	map.build(world)
	Game.set_meta("perch_top", map.perch_top)
	map.tune_env(env, moon)
	if OS.has_environment("GP_NOMOONSHADOW"):
		moon.shadow_enabled = false


	# starting ammo crate, full
	var crate := Builds.create("ammo_crate")
	world.add_child(crate)
	crate.global_position = Vector3(2.0, 0, 7.0)
	crate.rotation.y = 0.3
	crate.ammo = crate.ammo_max
	crate._update_vis()
	Net.register_build(crate, 1)  # same id on every peer

	player = Player.new()
	world.add_child(player)
	player.global_position = Vector3(0, 0.1, 4.0)
	player.rotation.y = 0.0
	player.yaw = 0.0

	# the gun shop crate and the upgrade bench, next to the starting ammo crate
	# (parented under the nav region and re-baked, so zombies path around them)
	var wc := WeaponCrate.new()
	map.nav.add_child(wc)
	wc.global_position = Vector3(4.6, 0, 7.6)
	wc.rotation.y = -0.35
	var bench := Bench.new()
	map.nav.add_child(bench)
	bench.global_position = Vector3(-0.8, 0, 8.4)
	bench.rotation.y = 0.25
	var altar := SacrificeBox.new()
	map.nav.add_child(altar)
	altar.global_position = Vector3(-5.2, 0, 6.8)
	altar.rotation.y = 0.55
	# the navmesh: its colliders are read now, the bake runs on a worker thread while the level
	# is populated and merged (the menu's too, so Play doesn't wait for it; the waves hold
	# until it's in, see _start_game)
	map.nav.bake_navigation_mesh(true)
	map.populate(world)
	map.optimise(map.get("presses").map(func(pr): return pr["node"]) if map.get("presses") != null else [])
	world.visible = true
	if not for_menu:
		# every shared zombie mesh made now, while the level loads, not when the dead arrive
		const EnemyP = preload("res://scripts/enemy.gd")
		var tw := Time.get_ticks_msec()
		EnemyP.prewarm_all()
		if OS.has_environment("GP_BUILDTIME"):
			print("PREWARM at load: %d ms" % (Time.get_ticks_msec() - tw))

	waves = Waves.new()
	waves.spawn_points = map.spawn_points
	waves.process_mode = Node.PROCESS_MODE_PAUSABLE    # the countdown stops while you're paused (main itself always runs)
	add_child(waves)
	Game.waves = waves

	hud = Hud.new()
	hud.post_mat = post_mat
	add_child(hud)
	Game.hud = hud
	Game.load_settings()
	hud.set_wave_status(0, "", 0)
	get_tree().paused = false
	_debug_args()
	if Game.leave_message != "":
		hud.menu_status(Game.leave_message)
		Game.leave_message = ""
	Sfx.set_ambience(map.ambience())
	if Game.pending_start == "solo":
		Game.pending_start = ""
		_start_game()
	elif not Game.started and not Net.online:
		# the main menu backdrop: corpse, snow, Foundry Hymn, distant screams
		menu = MenuScene.new()
		world.add_child(menu)
	if Net.online:
		# we came back from a restart in a co-op session
		if Net.is_host():
			_start_game()
		else:
			hud.hide_title()
			hud.toast("Rejoining...")
		Net.world_ready()


# ------------------------------------------------------------------ title menu

func menu_solo(map_id: String = "compound") -> void:
	Net.close()
	if map_id == Game.map_id:
		_start_game()
		return
	# another level: rebuild the world with it and start straight away
	Game.map_id = map_id
	Game.pending_start = "solo"
	get_tree().reload_current_scene()


func menu_host(pname: String, port: int, map_id: String = "compound") -> void:
	var err := Net.host_game(port, pname)
	if err != "":
		hud.menu_status(err)
		return
	if map_id != Game.map_id:
		Game.map_id = map_id
		get_tree().reload_current_scene()   # comes back up hosting, on the new map
		return
	_start_game()
	hud.toast("Hosting on port %d. Friends join with your IP address." % port)


func menu_join(pname: String, ip: String, port: int) -> void:
	var err := Net.join_game(ip, port, pname)
	if err != "":
		hud.menu_status(err)
	else:
		hud.menu_status("Connecting to %s:%d ..." % [ip, port])


## Client: the host's welcome arrived, we're in.
func start_online_client() -> void:
	if Game.started:
		return
	_close_menu()
	hud.hide_title()
	Game.started = true
	post_mat.set_shader_parameter("fisheye", 0.12)
	post_mat.set_shader_parameter("aberration", 0.0022)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.big_message("CO-OP", Color(0.8, 0.7, 0.5), "Hold the line together. Revive downed teammates with [E].")


func leave_session() -> void:
	Net.close()
	restart()


# ------------------------------------------------------------------ debug harness
# Usage: godot -- --autostart [--wave=N] [--bot] [--shots=dir] [--quit=seconds]

var _dbg := {}
var _dbg_t := 0.0
var _dbg_cyc := 0.0
var _perf_n := 0
var _perf_acc := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _dbg_mon := -1
var _dbg_shot_i := 0


func _debug_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		_dbg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if _dbg.has("host") and not Net.online:
		menu_host(_dbg.get("name", "Host"), Net.PORT, Game.map_id)
	if _dbg.has("join") and not Net.online:
		menu_join(_dbg.get("name", "Guest"), _dbg["join"], Net.PORT)
	if _dbg.has("autostart") and not Game.started:
		_start_game()
	if _dbg.has("prewarm"):
		const EnemyW = preload("res://scripts/enemy.gd")
		for i in 400:
			EnemyW.prewarm_step()      # debug: build every shared zombie mesh up front

	load("res://scripts/manpig_debug.gd").setup(self, _dbg)   # --- manpig: the Man Pig's debug flags
	if _dbg.has("hideui"):
		hud.visible = false
	if _dbg.has("brightview"):
		# inspection only: flood the level with light and thin the fog
		var dl := DirectionalLight3D.new()
		dl.light_energy = 1.6
		dl.rotation = Vector3(-0.9, 0.6, 0)
		world.add_child(dl)
		for we in find_children("*", "WorldEnvironment", true, false):
			(we as WorldEnvironment).environment.fog_density = 0.004
			(we as WorldEnvironment).environment.volumetric_fog_enabled = false
			(we as WorldEnvironment).environment.ambient_light_energy = 2.0
	if _dbg.has("join") and _dbg.has("weapon"):
		player.rig.call_deferred("give", int(_dbg["weapon"]))     # debug (co-op tests): the guest's gun
		if _dbg.has("tier"):
			player.rig.upgrades[int(_dbg["weapon"])]["ammo"] = int(_dbg["tier"])
	if _dbg.has("join") and _dbg.has("campos"):
		var cv: PackedStringArray = str(_dbg["campos"]).split(",")
		player.global_position = Vector3(float(cv[0]), float(cv[1]), float(cv[2]))
		if cv.size() >= 5:
			player.yaw = float(cv[3])
			player.pitch = float(cv[4])
	if _dbg.has("autostart") or _dbg.has("host"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _dbg.has("wave"):
			waves.wave = int(_dbg["wave"]) - 1
			waves.timer = float(_dbg.get("wavetimer", "1.0"))
		if _dbg.has("build"):
			_debug_build()
		if _dbg.has("weapon"):
			player.rig.call_deferred("give", int(_dbg["weapon"]))
			if _dbg.has("tier"):
				var wi := int(_dbg["weapon"])
				player.rig.upgrades[wi]["ammo"] = int(_dbg["tier"])
				player.rig.upgrades[wi]["grip"] = 3
				player.rig.upgrades[wi]["stock"] = 3
				player.rig.call_deferred("refresh_attachments", wi)
		if _dbg.has("spawnnear"):
			const Enemy = preload("res://scripts/enemy.gd")
			for i in int(_dbg["spawnnear"]):
				var e := Enemy.new()
				e.setup(["walker", "runner", "brute"][i % 3], 1)
				world.add_child(e)
				e.global_position = Vector3(-2.5 + i * 1.6, 0, -2.0 - (i % 2) * 1.5)
				e.rising = 0.0
				e.model.position.y = 0.0
				e.speed = float(_dbg.get("zspeed", "0.3"))
				if _dbg.has("tanky"):
					e.max_hp = 1e7
					e.hp = 1e7
				if _dbg.has("zrow"):
					# debug (the flamer's tests): put them in a row straight ahead of where the player
					# will stand (--campos or the start), at these distances (m), alternately a little left / right
					var ds: PackedStringArray = str(_dbg["zrow"]).split(",")
					var cp: PackedStringArray = str(_dbg.get("campos", "0,0.1,4,0,0")).split(",")
					var yw := float(cp[3]) if cp.size() > 3 else 0.0
					var fwd := Vector3(-sin(yw), 0.0, -cos(yw))
					var side := Vector3(cos(yw), 0.0, -sin(yw))
					e.global_position = Vector3(float(cp[0]), 0.0, float(cp[2])) + fwd * float(ds[i % ds.size()]) + side * (0.25 if i % 2 == 0 else -0.25)
					Net.register_enemy(e)        # (so a joining guest sees them too)
		if _dbg.has("gunview"):
			# side view of gun models (no arms), lit, for inspecting models and finishes
			const ModelsV = preload("res://scripts/weapon_models.gd")
			player.rig.visible = false
			var ids: PackedStringArray = str(_dbg["gunview"]).split(",")
			for k in ids.size():
				var holder := Node3D.new()
				world.add_child(holder)
				holder.global_position = Vector3(-0.35 + (k % 2) * 0.75, 1.62 - (k / 2) * 0.32, -0.75)
				holder.rotation = Vector3(0, -PI * 0.5, 0)
				holder.scale = Vector3.ONE * float(_dbg.get("gunscale", "1.0"))
				ModelsV.build(player.rig.DEFS[int(ids[k])]["model"], holder, false, 0.1)
				for mi in holder.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).layers = 1
			var kl := OmniLight3D.new()
			kl.light_energy = 1.6
			kl.omni_range = 4.0
			world.add_child(kl)
			kl.global_position = Vector3(0.2, 2.2, 0.2)
		if _dbg.has("doortest"):
			# player shut inside the hearth house, walkers behind its back wall
			var hb := Basis(Vector3.UP, 0.25)
			player.global_position = map.HOUSE_A + hb * Vector3(0.5, 0.1, 0.0)
			const EnemyD = preload("res://scripts/enemy.gd")
			for i in int(_dbg["doortest"]):
				var e := EnemyD.new()
				e.setup("walker", 1)
				world.add_child(e)
				e.global_position = map.HOUSE_A + hb * Vector3(-2.0 + i * 1.3, 0, -6.5)
				e.rising = 0.0
				e.model.position.y = 0.0
		if _dbg.has("lineup"):
			# model inspection: frozen zombies of every type in a row, lit from the front
			const EnemyL = preload("res://scripts/enemy.gd")
			var types := ["walker", "walker", "runner", "brute", "shade", "walker"]
			for i in types.size():
				var z := EnemyL.new()
				z.setup_puppet(types[i], [1.0, 1.04, 0.92, 1.38, 1.08, 0.97][i], 1000 + i * 7 + int(_dbg.get("lseed", "0")))
				world.add_child(z)
				z.global_position = Vector3(-2.75 + i * 1.1, 0, -3.2)
				z.net_pos = z.global_position
				z.rotation.y = PI if not _dbg.has("lside") else PI * 0.5
				z.net_yaw = z.rotation.y
				z.rising = 0.0
				z.model.position.y = 0.0
				z.groan_t = 999.0
				z.add_to_group("lineup")
				if types[i] == "shade":
					z.set_physics_process(false)      # (inspection only: keep the Shade still, facing us)
					z.shade.set_physics_process(false)
			var key := OmniLight3D.new()
			key.light_energy = 2.5
			key.omni_range = 9.0
			world.add_child(key)
			key.global_position = Vector3(0.5, 2.6, -1.0)
		if _dbg.has("shade"):
			const EnemyS = preload("res://scripts/enemy.gd")
			for i in int(_dbg["shade"]):
				var sh := EnemyS.new()
				sh.setup("shade", 4)
				world.add_child(sh)
				sh.global_position = Vector3(6.0 + i * 2.0, 0, -8.0)
				sh.died.connect(waves._on_died)
				waves.alive += 1
				Net.register_enemy(sh)
		load("res://scripts/lich_debug.gd").setup(self, _dbg)   # --- lich: the Lich's debug flags (and LESSER's)
		if _dbg.has("knockmeasure"):
			# worst-case shoves: measure how far each zombie (or its corpse) ends up from where it stood
			const EnemyK = preload("res://scripts/enemy.gd")
			for i in 6:
				var k := EnemyK.new()
				k.setup("brute" if i == 5 else "walker", 1)
				world.add_child(k)
				k.global_position = Vector3(-8.0 + i * 3.0, 0, -12.0)
				k.rising = 0.0
				k.model.position.y = 0.0
				k.speed = 0.0
				Net.register_enemy(k)
		if _dbg.has("campos"):
			var v: PackedStringArray = str(_dbg["campos"]).split(",")
			player.global_position = Vector3(float(v[0]), float(v[1]), float(v[2]))
			player.yaw = float(v[3])
			player.pitch = float(v[4])
		if _dbg.has("speed"):
			Engine.time_scale = float(_dbg["speed"])
		if _dbg.has("flashlight"):
			player.flashlight.visible = true


func _debug_build() -> void:
	var items := [["wood_wall", Vector3(0, 0, -14), 0.0], ["sandbags", Vector3(0, 0, 11.5), 0.0],
		["door", Vector3(0, 0, 14), 0.0], ["steel_wall", Vector3(-14, 0, 6), PI * 0.5],
		["sentry", Vector3(3, 0, -4), 0.0], ["mg", Vector3(-3, 0, 1), PI], ["gl", Vector3(5, 0, 2), 0.0],
		["floodlight", Vector3(-1, 0, 8), 0.0], ["wire", Vector3(14, 0, -6), PI * 0.5]]
	for it in items:
		if str(_dbg.get("build", "")) == "walls" and not (it[0] in ["wood_wall", "sandbags", "door", "steel_wall"]):
			continue        # debug: --build=walls places only the walls (no turrets firing into a test)
		Net.place_build(it[0], Transform3D(Basis(Vector3.UP, it[2]), it[1]))


func _debug_tick(delta: float) -> void:
	_dbg_t += delta
	load("res://scripts/lich_debug.gd").tick(self, _dbg, delta)   # --- lich
	load("res://scripts/manpig_debug.gd").tick(self, _dbg, delta)   # --- manpig
	if _dbg.has("bot") and Game.started and not Game.over:
		# aim at the nearest zombie and fire bursts so the combat code gets exercised
		var best: Node3D = null
		var bd := 1e9
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: float = e.global_position.distance_to(player.global_position)
			if d < bd and e.rising <= 0.0:
				bd = d
				best = e
		if best:
			var aim_y: float = float(_dbg.get("botaim", "1.3")) if _dbg.get("botaim", "") != "mix" else [0.4, 0.9, 1.15, 1.3][int(_dbg_t * 3.0) % 4]
			var to: Vector3 = best.global_position + Vector3.UP * aim_y - player.camera.global_position
			player.yaw = atan2(-to.x, -to.z)
			player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			if fmod(_dbg_t, 0.6) < 0.35 or player.rig.DEFS[player.rig.cur]["mode"] == "flame":     # (the flamer: hold it)
				Input.action_press("fire")
			else:
				Input.action_release("fire")
		if player.health < 40.0:
			player.health = 100.0
	if _dbg.has("shots") and _dbg_t > float(_dbg.get("shotstart", "3")) + _dbg_shot_i * float(_dbg.get("shotgap", "2.5")) and _dbg_shot_i < int(_dbg.get("nshots", "4")):
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png("%s/shot_%02d.png" % [_dbg["shots"], _dbg_shot_i])
		_dbg_shot_i += 1
	if _dbg.has("objmon") and int(_dbg_t) % 15 == 0 and int(_dbg_t) != _dbg_mon:
		_dbg_mon = int(_dbg_t)
		print("OBJMON t=%d objects=%d nodes=%d orphans=%d mem=%.1fMB enemies=%d bodies=%d" % [_dbg_mon, Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, get_tree().get_nodes_in_group("enemy").size(),
			Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
		var ens: Array = get_tree().get_nodes_in_group("enemy")
		if ens.size() <= 5:
			for en in ens:
				print("   %s at %s hp=%d rising=%.2f vel=%s floor=%s target_dist=%.1f layer=%d" % [en.etype, str(en.global_position.snapped(Vector3.ONE * 0.1)), en.hp, en.rising,
					str(en.velocity.snapped(Vector3.ONE * 0.1)), en.is_on_floor(), en.global_position.distance_to(player.global_position), en.collision_layer])
				var nm: RID = en.get_world_3d().navigation_map
				print("      next=%s reachable=%s finished=%s closest_nav=%s path_pts=%d" % [str(en.agent.get_next_path_position().snapped(Vector3.ONE * 0.1)), en.agent.is_target_reachable(), en.agent.is_navigation_finished(),
					str(NavigationServer3D.map_get_closest_point(nm, en.global_position).snapped(Vector3.ONE * 0.1)), en.agent.get_current_navigation_path().size()])
	if _dbg.has("cycle") and Game.started and not Game.over:
		# stress: own every gun, switch every couple of seconds, reload at random moments
		_dbg_cyc -= get_process_delta_time()
		var rg = player.rig
		if _dbg_cyc <= 0.0:
			_dbg_cyc = randf_range(0.6, 2.5)
			for i in rg.DEFS.size():
				if not rg.owned.has(i):
					rg.owned.append(i)
				rg.reserves[i] = int(rg.DEFS[i]["reserve_max"])
			var r := randf()
			if r < 0.45:
				rg.switch_weapon(randi() % rg.DEFS.size())
			elif r < 0.8:
				rg.mags[rg.cur] = randi() % maxi(int(rg.DEFS[rg.cur]["mag"]), 1)
				rg.start_reload()
	if _dbg.has("breakwall") and _dbg_t > 2.0:
		_dbg.erase("breakwall")
		for b in map.map_builds:
			if is_instance_valid(b) and b.kind == "house_wall":
				b.take_damage(99999.0)
				print("BREAKWALL broke a map wall at ", b.global_position)
				break
	if _dbg.has("repairtest") and Game.started:
		# a damaged wall in front of us; pick up the hammer; alternate weak-spot hits and plain hits
		if not _dbg.has("_rt"):
			_dbg["_rt"] = 0
			Net.place_build("wood_wall", Transform3D(Basis(), Vector3(0, 0, 1.6)))
		var step: int = _dbg["_rt"]
		var wall: Node = null
		for b in get_tree().get_nodes_in_group("buildable"):
			if b.kind == "wood_wall":
				wall = b
		if wall and step == 0 and _dbg_t > 2.0:
			wall.hp = wall.max_hp * 0.05
			Input.action_press("repair")
			_dbg["_rt"] = 1
		elif step == 1:
			Input.action_release("repair")
			print("REPAIRTEST hammer up=", player.repair_tool.active, " hp=", int(wall.hp), "/", int(wall.max_hp), " pts=", Game.points)
			_dbg["_rt"] = 2
		elif step >= 2 and step < 40 and wall:
			var rt = player.repair_tool
			var aim_at: Vector3 = rt.spot.global_position if step % 3 == 0 else wall.global_position + Vector3(0.6, 0.4, 0)
			var to: Vector3 = aim_at - player.camera.global_position
			player.yaw = atan2(-to.x, -to.z)
			player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			if rt.cd <= 0.0 and rt.active:
				var hp0: float = wall.hp
				var st0: int = rt.streak
				rt._swing()
				print("REPAIRTEST swing aim=%s hp %d -> %d  streak=%d  pts=%d" % ["SPOT" if step % 3 == 0 else "wall", hp0, wall.hp, rt.streak, Game.points])
				_dbg["_rt"] = step + 1
			elif not rt.active:
				print("REPAIRTEST done: hammer down, hp=%d/%d" % [wall.hp, wall.max_hp])
				_dbg["_rt"] = 99
	if _dbg.has("polycount") and Game.started and _dbg_t > 3.0:
		# debug: triangles per material/texture among meshes within 65 m of the player
		_dbg.erase("polycount")
		var tally := {}
		for mi in world.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null or not m.is_visible_in_tree() or m.global_position.distance_to(player.global_position) > 90.0:
				continue
			var tris := 0
			for si in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(si)
				var idx = arr[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null and idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var mat := m.material_override
			var key := "?"
			if mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("albedo_tex") != null:
				var t = (mat as ShaderMaterial).get_shader_parameter("albedo_tex")
				key = str(Art.tex.find_key(t)) if Art.tex.values().has(t) else str(t.resource_path.get_file())
			elif mat != null:
				key = mat.get_class()
			else:
				key = "%s/%s" % [m.get_parent().name, m.name]
			key += " shadow=%d" % m.cast_shadow
			tally[key] = tally.get(key, 0) + tris
		var ks := tally.keys()
		ks.sort_custom(func(a, b): return tally[a] > tally[b])
		for k in ks.slice(0, 14):
			print("POLY %8d  %s" % [tally[k], k])
	if _dbg.has("hitch"):
		# debug: every frame over the threshold (ms), with what took the time since the last one
		Game.hitch_on = true
		if Game.started and _dbg_t > 3.0:
			var ms := delta * 1000.0
			_hitch_n += 1
			_hitch_sum += ms
			if ms > float(_dbg["hitch"]):
				var ks := Game.prof.keys()
				ks.sort_custom(func(a, b): return Game.prof[a] > Game.prof[b])
				var parts := []
				for k in ks.slice(0, 6):
					parts.append("%s=%.1f" % [k, Game.prof[k] / 1000.0])
				print("HITCH t=%.1f frame=%.0fms enemies=%d  %s" % [_dbg_t, ms, get_tree().get_nodes_in_group("enemy").size(), " ".join(parts)])
			for k in Game.prof:
				_hitch_acc[k] = int(_hitch_acc.get(k, 0)) + int(Game.prof[k])
			if _hitch_n % 300 == 0:
				var avg := []
				for k in _hitch_acc:
					avg.append("%s=%.2f" % [k, _hitch_acc[k] / 300.0 / 1000.0])
				print("HITCHAVG t=%.0f avg frame=%.1fms over %d frames; script ms/frame: %s" % [_dbg_t, _hitch_sum / 300.0, 300, " ".join(avg)])
				_hitch_sum = 0.0
				_hitch_acc.clear()
		Game.prof.clear()
	if _dbg.has("perflog") and Game.started:
		# debug: a running log every 2 s (fps, script/physics time, enemies, nav state)
		_plog_t += delta
		if _plog_t > 2.0:
			_plog_t = 0.0
			print("PLOG t=%.0f fps=%.0f process=%.1fms physics=%.1fms enemies=%d draws=%d prims=%dk navbaking=%s smartbaking=%s objs=%d" % [_dbg_t,
				Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, get_tree().get_nodes_in_group("enemy").size(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
				map.nav.is_baking(), map.nav_smart.is_baking() if map.nav_smart else false, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			if not _dbg.has("_plog_nav") and map.nav.navigation_mesh and map.nav.navigation_mesh.get_polygon_count() > 0:
				_dbg["_plog_nav"] = "1"
				print("PLOG navpolys=%d navverts=%d smartpolys=%d" % [map.nav.navigation_mesh.get_polygon_count(), map.nav.navigation_mesh.get_vertices().size(),
					map.nav_smart.navigation_mesh.get_polygon_count() if map.nav_smart and map.nav_smart.navigation_mesh else -1])
	if _dbg.has("perf") and Game.started:
		# average the render counters over 60 frames from a fixed viewpoint, then report
		_perf_n += 1
		if _perf_n > 90:
			_perf_acc[0] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			_perf_acc[1] += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			_perf_acc[2] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			_perf_acc[3] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			_perf_acc[4] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			_perf_acc[5] += 1000.0 / maxf(Performance.get_monitor(Performance.TIME_FPS), 1.0)
		if _perf_n == 150:
			var k := 60.0
			var lights := 0
			var shadow_lights := 0
			for l in world.find_children("*", "Light3D", true, false):
				if (l as Light3D).is_visible_in_tree():
					lights += 1
					if (l as Light3D).shadow_enabled:
						shadow_lights += 1
			var cats := {}
			for mi in world.find_children("*", "MeshInstance3D", true, false):
				if not (mi as MeshInstance3D).is_visible_in_tree():
					continue
				var anc: Node = mi
				var cat := "other"
				while anc != null and anc != world:
					if anc.is_in_group("buildable"):
						cat = "buildable"
						break
					if anc is CharacterBody3D:
						cat = "enemy/player"
						break
					if anc.name == "Deco" or anc.name == "Nav":
						cat = "map(" + str(anc.name) + ")"
						break
					anc = anc.get_parent()
				if cat == "other":
					var tp: Node = mi
					while tp.get_parent() != world and tp.get_parent() != null:
						tp = tp.get_parent()
					cat = "other:" + tp.get_class() + ":" + str(tp.name).left(14)
				cats[cat] = int(cats.get(cat, 0)) + 1
			var top := []
			for ck in cats:
				top.append([cats[ck], ck])
			top.sort()
			top.reverse()
			print("PERF breakdown ", top.slice(0, 8))
			var why := {}
			for mi in map.nav.find_children("*", "MeshInstance3D", true, false):
				var m: MeshInstance3D = mi
				var r := "ok?"
				if m.material_override == null:
					r = "no material_override"
				elif m.mesh.get_surface_count() != 1:
					r = "surfaces=%d" % m.mesh.get_surface_count()
				elif m.get_child_count() > 0:
					r = "has children"
				else:
					var a2: Node = m.get_parent()
					while a2 != null and a2 != map.nav:
						if a2.is_in_group("buildable"):
							r = "buildable"
							break
						a2 = a2.get_parent()
				why[r + " " + m.mesh.get_class()] = int(why.get(r + " " + m.mesh.get_class(), 0)) + 1
			print("PERF nav-unmerged ", why)
			print("PERF map=%s view=%s draws=%d objects=%d prims=%dk process=%.2fms physics=%.2fms frame=%.1fms meshes=%d lights=%d shadowlights=%d decals=%d" % [Game.map_id, _dbg.get("campos", "start"),
				_perf_acc[0] / k, _perf_acc[1] / k, _perf_acc[2] / k / 1000.0, _perf_acc[3] / k, _perf_acc[4] / k, _perf_acc[5] / k,
				world.find_children("*", "MeshInstance3D", true, false).size(), lights, shadow_lights, world.find_children("*", "Decal", true, false).size()])
	if _dbg.has("navcheck") and _dbg_t > 2.5:
		# can the dead walk from every spawn point to the start? (path length vs straight line)
		_dbg.erase("navcheck")
		var nm: RID = map.nav.get_navigation_map()
		for sp in map.spawn_points:
			var path := NavigationServer3D.map_get_path(nm, sp, Vector3(0, 0, 4), true)
			var plen := 0.0
			for k in range(1, path.size()):
				plen += path[k - 1].distance_to(path[k])
			var end_d: float = path[path.size() - 1].distance_to(Vector3(0, 0, 4)) if path.size() > 0 else 999.0
			print("NAVCHECK from %s: %d points, length %.0f m (straight %.0f m), ends %.1f m from start" % [str(sp.snapped(Vector3.ONE)), path.size(), plen, sp.distance_to(Vector3(0, 0, 4)), end_d])
	if _dbg.has("aligncheck") and _dbg_t > 1.5:
		_dbg.erase("aligncheck")
		_align_check()
	if _dbg.has("cut") and _dbg_t > float(_dbg.get("cutat", "2.0")):
		# dismemberment showcase: each nearby zombie loses a different set of limbs
		_dbg.erase("cut")
		var sets := [["shin_l"], ["leg_l", "arm_r"], ["shin_l", "shin_r", "arm_l", "arm_r"], ["arm_l"], ["arm_l", "arm_r"], ["leg_r"]]
		var speeds := [1.6, 2.6, 2.6, 2.0, 2.0, 4.4]
		var i := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			e.speed = speeds[i % speeds.size()] * float(_dbg.get("cutspeed", "1.0"))
			for part in sets[i % sets.size()]:
				e._sever(part, Vector3(0, 0, 1), 5.0)
			print("CUT %d: %s  crawling=%s style=%d arms=%d legs=%d" % [i, str(sets[i % sets.size()]), e.crawling, e.crawl_style, e.arms_left(), e.legs_left()])
			i += 1
	if _dbg.has("knockmeasure") and _dbg_t > 2.0 and not _dbg.has("_km"):
		_dbg["_km"] = "1"
		var i := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			e.set_meta("km_start", e.global_position)
			e.set_meta("km_case", ["elephant+stagger", "shotgun+knockdown", "explosion+knockdown", "killed", "mg x20", "brute elephant"][i])
			var dir := Vector3(0, 0, -1)
			match i:
				0:  # elephant gun to the chest
					e.react("chest", e.global_position + Vector3.UP * 1.3, dir, 26.0, false)
					e.big_stagger(dir)
				1:  # a full shotgun blast (11 pellets)
					for n in 11:
						e.react("chest", e.global_position + Vector3.UP * 1.2, dir, 3.6, false)
					e.knock_down(dir)
				2:  # an explosion
					e.react("hips", e.global_position + Vector3.UP * 1.0, dir, 20.0, true)
					e.knock_down(dir)
				3:  # killed by an elephant round
					e.take_hit(99999.0, e.global_position + Vector3.UP * 1.3, dir, 26.0)
				4:  # MG burst, 20 rounds
					for n in 20:
						e.react("chest", e.global_position + Vector3.UP * 1.2, dir, 5.0, false)
				5:  # brute, elephant
					e.react("chest", e.global_position + Vector3.UP * 1.3, dir, 26.0, false)
					e.big_stagger(dir)
			i += 1
	if _dbg.has("_km") and _dbg_t > 6.0 and _dbg["_km"] == "1":
		_dbg["_km"] = "2"
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.has_meta("km_start"):
				print("KNOCK %s %s moved %.2f m speed=%.1f" % [e.etype, e.get_meta("km_case"), (e.global_position - (e.get_meta("km_start") as Vector3)).length(), e.speed])
		for r in load("res://scripts/ragdoll.gd").active:
			if is_instance_valid(r):
				for rb in r.get_children():
					if rb is RigidBody3D:
						print("KNOCK corpse hips %.2f m from where it stood" % Vector2(rb.global_position.x - 1.0, rb.global_position.z + 12.0).length())
	if _dbg.has("kdtest") and _dbg_t > float(_dbg["kdtest"]):
		_dbg.erase("kdtest")
		for e in get_tree().get_nodes_in_group("enemy"):
			if _dbg.has("staggeronly"):
				e.big_stagger(-e.global_basis.z * -1.0)
			else:
				e.knock_down(e.global_basis.z)
	if _dbg.has("impactmath") and _dbg_t > 1.0:
		# roll the real impact() thousands of times per weapon and print the rates
		_dbg.erase("impactmath")
		var EnemyM = load("res://scripts/enemy.gd")
		var rg = player.rig
		for i in rg.DEFS.size():
			var d: Dictionary = rg.DEFS[i]
			for hits in ([1] if int(d["pellets"]) == 1 else [1, int(d["pellets"]) / 2, int(d["pellets"])]):
				var tally := {}
				for n in 2000:
					var z = EnemyM.new()
					z.setup("walker", 1)
					world.add_child(z)
					z.rising = 0.0
					z.global_position = Vector3(0, 0, -30)
					rg._shot_hits = {z: hits}
					# reuse the rig's own maths, but capture the outcome
					var pellets := int(d["pellets"])
					var u := 1.0 if pellets <= 1 else clampf(float(hits - 1) / float(pellets - 1), 0.0, 1.0)
					var st: Array = d["stagger"]
					var kd: Array = d["knockdown"]
					var r: String = z.impact(lerpf(st[0], st[1], u), lerpf(kd[0], kd[1], pow(u, 1.5)), Vector3.FORWARD, d["all_pellets_floor"] and hits >= pellets)
					tally[r] = int(tally.get(r, 0)) + 1
					z.free()
				print("IMPACTMATH %-14s %2d/%-2d pellets: %s" % [d["name"], hits, int(d["pellets"]), str(tally)])
	if _dbg.has("reloadat") and _dbg_t > float(_dbg["reloadat"]):
		# empty the current gun and reload it (for filming the reload animations)
		_dbg.erase("reloadat")
		var rg = player.rig
		rg.mags[rg.cur] = int(_dbg.get("leave", "0"))
		rg.reserves[rg.cur] = 99
		rg.start_reload()
	if _dbg.has("cutreload") and _dbg_t > float(_dbg["cutreload"]):
		# cut the reload off at that moment (as a weapon switch does) and print what's loaded
		_dbg.erase("cutreload")
		var rg = player.rig
		var was: float = rg.reload_total - rg.reloading
		rg.lowered = false
		rg.set_lowered(true)
		rg.set_lowered(false)
		print("CUTRELOAD at %.2f s of %.2f: mag %d reserve %d" % [was, rg.reload_total, rg.mags[rg.cur], rg.reserves[rg.cur]])
	if _dbg.has("lookdown") and _dbg_t > float(_dbg["lookdown"]):
		_dbg.erase("bot")
		Input.action_release("fire")
		player.pitch = -0.45
	if _dbg.has("uitest"):
		_ui_test()
	if _dbg.has("shoptest"):
		_shop_test()
	if _dbg.has("flamershop"):
		_flamer_shop_test()
	if _dbg.has("etest"):
		_e_test()
	if _dbg.has("shop") and _dbg_t > 2.0 and not _dbg.has("_shop_done"):
		_dbg["_shop_done"] = "1"
		var target: Node3D = null
		for c in map.nav.get_children() + world.get_children():
			if (_dbg["shop"] == "weapons" and c is WeaponCrate) or (_dbg["shop"] == "upgrades" and c is Bench):
				target = c
		var fwd := target.global_basis.z
		player.global_position = target.global_position + fwd * 1.6 + Vector3.UP * 0.05
		var to := target.global_position - player.global_position
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = -0.55
		Game.points = int(_dbg.get("shoppts", "6000"))
		if _dbg["shop"] == "upgrades":
			player.rig.give(6)
			player.rig.upgrades[6]["ammo"] = 5
			player.rig.upgrades[6]["grip"] = 1
		target.interact(player)
	if _dbg.has("dietest") and _dbg_t > 3.0 and not player.dead:
		player.take_damage(500.0, player.global_position + Vector3.FORWARD)
	if _dbg.has("dietest") and _dbg_t > 5.0:
		print("DIETEST restarting, over=", Game.over)
		restart()
	if _dbg.has("burnfxlog") and fmod(_dbg_t, 1.0) < get_process_delta_time():
		# debug (the Brazier): the zombies showing flames, against the shared count of them
		var showing := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.get("_burn_fx") != null:
				showing += 1
		const EnemyBF = preload("res://scripts/enemy.gd")
		print("BURNFX t=%.1f n=%d showing=%d" % [_dbg_t, EnemyBF._burn_fx_n, showing])
	if _dbg.has("mprestart") and Net.is_host() and _dbg_t > float(_dbg["mprestart"]) and not Game.has_meta("restarted"):
		Game.set_meta("restarted", true)
		print("MPRESTART host restarting session")
		restart()
		return
	if _dbg.has("page") and _dbg_t > 1.0 and not _dbg.has("_pg"):
		_dbg["_pg"] = "1"
		hud.show_page(_dbg["page"])
	if _dbg.has("menutest"):
		if menu and is_instance_valid(menu) and _dbg_t > float(_dbg["menutest"]) and not _dbg.has("_mt"):
			_dbg["_mt"] = "1"
			print("MENUTEST music playing=", menu.music != null and menu.music.playing, " vol_db=", menu.music.volume_db if menu.music else 0, " stream=", menu.music.stream.resource_path if menu.music else "")
			print("MENUTEST screams at: ", menu.scream_log, " loaded variants=", menu.screams.size(), " snow emitting=", menu.snow.emitting)
			print("MENUTEST camera current is menu cam: ", menu.camera.current)
	if _dbg.has("coopmap") and _dbg_t > 1.0 and not Game.has_meta("coopmap_done") and not Net.online:
		# press the co-op map button for real (its signal), check the label, then host
		Game.set_meta("coopmap_done", true)
		hud.show_page("coop")
		for k in int(_dbg["coopmap"]):
			hud.host_map_btn.pressed.emit()
			print("COOPMAP after %d presses: host_map=%d label='%s'" % [k + 1, hud.host_map, hud.host_map_btn.text])
		menu_host("Host", Net.PORT, Game.MAPS[hud.host_map]["id"])
	if _dbg.has("heatlog") and Game.started and player.rig.heat.size() > 0 and int(_dbg_t * 2.0) != int((_dbg_t - delta) * 2.0):
		print("HEAT t=%.1f %s=%.2f" % [_dbg_t, player.rig.DEFS[player.rig.cur]["name"], player.rig.heat[player.rig.cur]])
	if _dbg.has("ppos") and Game.started and _dbg_t > float(_dbg.get("pposat", "0.3")) and not _dbg.has("_pp"):
		_dbg["_pp"] = "1"          # debug: move the player (x,z[,yaw,pitch]) a moment after the start
		var pp: PackedStringArray = str(_dbg["ppos"]).split(",")
		player.global_position = Vector3(float(pp[0]), 0.2, float(pp[1]))
		if pp.size() >= 3:
			player.yaw = float(pp[2])
		if pp.size() >= 4:
			player.pitch = float(pp[3])
	if _dbg.has("facecam") and Game.started and _dbg_t > 1.5:
		# debug: frame one lineup zombie's face, head-on (facecam=index[,dist[,side angle]])
		var fc: PackedStringArray = str(_dbg["facecam"]).split(",")
		var zs := get_tree().get_nodes_in_group("lineup")
		var zi := int(fc[0])
		if zi < zs.size():
			var hp: Vector3 = (zs[zi].pivots["head"] as Node3D).global_transform * (Vector3(0, 0.045, -0.06) if zs[zi].skel != null else Vector3(0, 0.13, -0.02)) * zs[zi].s
			var ang := float(fc[2]) if fc.size() > 2 else 0.0
			var fwd: Vector3 = -(zs[zi].pivots["head"] as Node3D).global_basis.z
			fwd.y = 0.0
			fwd = fwd.normalized().rotated(Vector3.UP, ang)
			var want := hp + fwd * (float(fc[1]) if fc.size() > 1 else 0.6)
			var off: Vector3 = player.camera.global_position - player.global_position
			player.global_position = want - off
			player.velocity = Vector3.ZERO
			var to := hp - want
			player.yaw = atan2(-to.x, -to.z)
			player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	if _dbg.has("printopen") and Game.started and not _dbg.has("_po") and map.get("open") != null:
		_dbg["_po"] = "1"             # debug: the mine's carved cells (for placing inspection views)
		print("OPEN ", JSON.stringify((map.get("open") as Dictionary).keys().map(func(c): return [c.x, c.y])))
	if _dbg.has("dumpmap") and Game.started and _dbg_t > 1.0 and not _dbg.has("_dm"):
		_dbg["_dm"] = "1"             # debug: every solid box in the level, for a top-down plot
		var f := FileAccess.open(str(_dbg["dumpmap"]), FileAccess.WRITE)
		for n in world.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var ab := mi.global_transform * mi.get_aabb()
			if ab.size.y < 0.3 or ab.size.x > 60.0 or ab.size.z > 60.0:
				continue
			f.store_line("%.1f %.1f %.1f %.1f %.1f" % [ab.position.x, ab.position.z, ab.size.x, ab.size.z, ab.size.y])
		f.close()
	if _dbg.has("shadestare") and Game.started and _dbg_t > float(_dbg["shadestare"]) and not _dbg.has("_ss"):
		_dbg["_ss"] = "1"             # debug: every Shade starts its stare (eyes and veins charging) now
		for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("lineup"):
			if is_instance_valid(e) and e.shade != null:
				e.shade.begin_stare(1.2)
	if _dbg.has("killall") and Game.started and _dbg_t > float(_dbg["killall"]) and not _dbg.has("_ka"):
		_dbg["_ka"] = "1"             # debug: kill every zombie at this time (the Shade included)
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.shade != null:
				e.shade.state = "perch"
			e.take_hit(1e7, e.global_position + Vector3.UP, Vector3.FORWARD, 1.0, "debug")
		print("KILLALL left=%d" % get_tree().get_nodes_in_group("enemy").size())
	if _dbg.has("holdfire") and Game.started and _dbg_t > float(_dbg["holdfire"]):
		if _dbg.has("firehold") or fmod(_dbg_t, 0.2) < 0.1:     # debug: keep pulling the trigger (or hold it)
			Input.action_press("fire")
		else:
			Input.action_release("fire")
	# debug: --firetimes / --movetimes / --sprinttimes=t0,t1,t2,...: hold fire / forward / sprint
	# from t0 to t1, from t2 to t3, ... (seconds since start; an odd count holds on to the end)
	if Game.started:
		for fl in [["firetimes", "fire"], ["movetimes", "move_forward"], ["sprinttimes", "sprint"]]:
			if _dbg.has(fl[0]):
				var n := 0
				for tv in str(_dbg[fl[0]]).split(","):
					if _dbg_t >= float(tv):
						n += 1
				var held := n % 2 == 1
				if held != bool(_dbg.get("_" + fl[0], false)):
					_dbg["_" + fl[0]] = held
					if held:
						Input.action_press(fl[1])
					else:
						Input.action_release(fl[1])
	if _dbg.has("join") and _dbg.has("campos") and Game.started and _dbg_t > 4.0 and not _dbg.has("_cpj"):
		_dbg["_cpj"] = "1"            # debug (co-op views): once the session has placed the guest, put it at --campos again
		var cj: PackedStringArray = str(_dbg["campos"]).split(",")
		player.global_position = Vector3(float(cj[0]), float(cj[1]), float(cj[2]))
		if cj.size() >= 5:
			player.yaw = float(cj[3])
			player.pitch = float(cj[4])
	# debug: --switchat=t0,t1,...: switch to the pistol at t0, back to --weapon at t1, and so on
	if _dbg.has("switchat") and Game.started:
		var sw := str(_dbg["switchat"]).split(",")
		var si := int(_dbg.get("_sw", 0))
		if si < sw.size() and _dbg_t >= float(sw[si]):
			_dbg["_sw"] = si + 1
			var to := 0 if si % 2 == 0 else int(_dbg.get("weapon", "0"))
			print("SWITCHAT t=%.3f -> %d" % [_dbg_t, to])
			player.rig.switch_weapon(to)
	if _dbg.has("heat") and Game.started and player.rig.heat.size() > 0 and _dbg_t > 2.0:
		player.rig.heat[player.rig.cur] = float(_dbg["heat"])     # debug: hold the gun at this heat
	if _dbg.has("fortest") and Game.started:
		_for_test(delta)
	if _dbg.has("boom") and Game.started and _dbg_t > float(_dbg["boom"]) and not _dbg.has("_boomed"):
		_dbg["_boomed"] = "1"
		Fx.explosion(Vector3(0, 0, -6), 6.5, 650.0, "player", true, int(_dbg.get("boomtier", "0")))     # debug: an RPG blast in the compound
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			const RDb = preload("res://scripts/ragdoll.gd")
			for rd in RDb.active:
				if is_instance_valid(rd) and rd.bodies.size() > 0:
					var c: Vector3 = rd.bodies[0].global_position
					print("BOOM corpse %.1f m from the blast" % Vector2(c.x - 0.0, c.z + 6.0).length()))
	if _dbg.has("pausetest") and Game.started and _dbg_t > (2.0 if _dbg["pausetest"] == "1" else float(_dbg["pausetest"])) and not _dbg.has("_pt"):
		_dbg["_pt"] = "1"
		var before: float = waves.timer
		set_paused(true)
		if player.rig.flame_fx != null:      # debug (the Brazier): nothing of a charge is left on screen
			get_tree().create_timer(0.3, true).timeout.connect(func() -> void:
				print("PAUSETEST flame state=%d charge=%.2f bar=%s vents=%s" % [player.rig.flame_state, player.rig.flame_charge,
					hud.get("charge_bar").visible if hud.get("charge_bar") != null else "?", player.rig._fl_vents.map(func(v): return v.emitting)]))
		get_tree().create_timer(2.0, true).timeout.connect(func() -> void:
			print("PAUSETEST timer before %.2f, after 2 s paused %.2f" % [before, waves.timer])
			set_paused(false))
	if _dbg.has("dbgtest") and Game.started:
		_dbg_menu_test()
	if _dbg.has("offertest") and Game.started:
		_offer_test()
	if _dbg.has("sactest") and Game.started:
		_sac_test()
	if _dbg.has("clicktest") and not Game.has_meta("clicked_map"):
		_click_test()
	if _dbg.has("nettest") and Game.started:
		_net_test()
	if _dbg.has("quit") and _dbg_t > float(_dbg["quit"]):
		print("HURT downed=%s dead=%s hp=%d" % [player.downed, player.dead, player.health])
		print("DEBUG quit: wave=%d kills=%d points=%d alive=%d player_hp=%d dead=%s" % [waves.wave, Game.kills, Game.points, waves.alive, player.health, player.dead])
		if Net.online:
			var av_info := []
			for pid in Net.avatars:
				var av = Net.avatars[pid]
				av_info.append("%s@%s st=%d fires=%d weapon=%d gun=%s" % [av.player_name, str(av.global_position.snapped(Vector3.ONE * 0.1)), av.state, av.fire_count, av.weapon, av.gun.has("muzzle")])
			print("NET %s id=%d peers=%s avatars=%s enemies=%d builds=%d wave=%d state=%s my_pos=%s" % ["HOST" if Net.is_host() else "CLIENT", Net.my_id(), Net.peer_names, av_info, Net.enemies.size(), Net.builds.size(), waves.wave, waves.state, str(player.global_position.snapped(Vector3.ONE * 0.1))], " map=", Game.map_id)
		for b in get_tree().get_nodes_in_group("buildable"):
			print("   %s hp %d/%d at %s" % [b.kind, b.hp, b.max_hp, b.global_position])
		var near := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(player.global_position) < 15.0:
				near += 1
		print("   enemies within 15m: %d" % near)
		const RD = preload("res://scripts/ragdoll.gd")
		for rd in RD.active:
			if not is_instance_valid(rd):
				continue
			var ys := []
			var vmax := 0.0
			for b in rd.bodies:
				ys.append(snappedf(b.global_position.y, 0.01))
				vmax = maxf(vmax, b.linear_velocity.length())
			print("   ragdoll life %.1f  part y=%s  max vel %.2f  dist from torso %.2f" % [rd.life, ys, vmax, rd.bodies[1].global_position.distance_to(rd.bodies[0].global_position)])
		get_tree().quit()


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.013, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.25, 0.36)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.03, 0.033, 0.045)
	env.fog_density = 0.036
	env.fog_sky_affect = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.7, 0.72, 0.8)
	env.volumetric_fog_emission = Color(0.004, 0.005, 0.008)
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.3
	# less temporal smearing so muzzle flashes don't leave ghost trails in the fog
	env.volumetric_fog_temporal_reprojection_amount = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.75
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.9)
	moon.light_energy = 0.17
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 32.0
	# two cascades, not four: every caster within range is drawn once per cascade
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.light_volumetric_fog_energy = 0.4
	world.add_child(moon)
	moon.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(35.0), 0.0)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.on_mouse_motion(event.screen_relative)
		return
	if event is InputEventMouseButton and event.pressed:
		if Game.over:
			if Net.is_client():
				return  # the host restarts the session
			if player.death_t > 1.5 or Net.online:
				restart()
			return
		if hud.title_visible():
			return  # the menu buttons handle it
		if hud.menu_open():
			return
		if not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			player.on_wheel(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			player.on_wheel(1)
	if event.is_action_pressed("pause"):
		if hud.title_visible() or Game.over:
			return
		if hud.minigame_active():
			hud.stop_minigame()
			return
		if hud.menu_open():
			hud.close_shop()
			return
		set_paused(not (paused_online if Net.online else get_tree().paused))


func _close_menu() -> void:
	if menu and is_instance_valid(menu):
		menu.close()
	menu = null


func _start_game() -> void:
	if map.nav.is_baking() and Net.is_host():
		# (still on its worker thread, a frame or so after the level loaded: the countdown waits for it)
		waves.process_mode = Node.PROCESS_MODE_DISABLED
		map.nav.bake_finished.connect(func() -> void: waves.process_mode = Node.PROCESS_MODE_PAUSABLE, CONNECT_ONE_SHOT)
	# every shared zombie mesh made now, as the game starts, not when the dead arrive
	# (the level may have been built for the menu behind it, which has no zombies: its idle
	# frames have made most or all of them by now, see warm_step)
	var tw := Time.get_ticks_msec()
	EnemyM.prewarm_all()
	if OS.has_environment("GP_BUILDTIME"):
		print("PREWARM at start: %d ms" % (Time.get_ticks_msec() - tw))
	# the player's eye: a slight fisheye and a touch of chromatic aberration
	post_mat.set_shader_parameter("fisheye", 0.12)
	post_mat.set_shader_parameter("aberration", 0.0022)
	if "--printmap" in OS.get_cmdline_user_args():
		print("MAP started: ", Game.map_id)
	_close_menu()
	hud.hide_title()
	Game.started = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.big_message("FORTIFY", Color(0.8, 0.7, 0.5), "Build defences with [B]. The dead rise in 40 seconds.")


func set_paused(on: bool) -> void:
	if Net.online:
		# co-op: the world keeps going while your menu is open
		hud.show_pause(on)
		player.in_menu = on
		paused_online = on
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
		return
	get_tree().paused = on
	hud.show_pause(on)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func restart() -> void:
	if Net.online and Net.is_host():
		Net.host_restart()
	elif not Net.online and Game.started:
		Game.pending_start = "solo"     # try again: straight back in, on the same map
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Game.started and not Game.over and not get_tree().paused and not Net.online:
		set_paused(true)


# ------------------------------------------------------------------ ambience

func _process(delta: float) -> void:
	if not _dbg.is_empty():
		_debug_tick(delta)
		if not is_inside_tree():
			return
	if get_tree().paused:
		return
	if menu != null and not Game.started:
		warm_step(3.0)
	flicker_t += delta
	smart_t -= delta
	if map.smart_dirty and smart_t <= 0.0 and Game.started and Net.is_host():
		smart_t = 0.6        # a short wait, so a burst of building rebakes once
		map.rebake_smart()
	if map.nav_dirty and not map.nav.is_baking() and Net.is_host():
		# a map wall broke: rebake in the background (the wall is gone from the tree by now)
		map.nav_dirty = false
		map.nav.bake_navigation_mesh(true)
		if OS.has_environment("GP_DOOR"):
			print("NAV rebake after a map wall broke")
	for f in map.flicker_lights:
		var l: OmniLight3D = f["light"]
		var base: float = f["base"]
		if f["mode"] == "furnace":
			# a blast furnace breathing: a slow heave with a flicker on top
			l.light_energy = base * (0.8 + 0.25 * sin(flicker_t * 1.6 + l.position.x) + 0.08 * sin(flicker_t * 13.0 + l.position.z) + randf_range(-0.04, 0.04))
		elif f["mode"] == "molten":
			l.light_energy = base * (0.88 + 0.12 * sin(flicker_t * 0.8 + l.position.x) + randf_range(-0.03, 0.03))
		elif f["mode"] == "ember":
			# coals: a slow, breathing glow
			l.light_energy = base * (0.7 + 0.2 * sin(flicker_t * 1.3 + l.position.z) + 0.1 * sin(flicker_t * 3.7))
		elif f["mode"] == "flame":
			# an oil lantern burning low: a soft, uneasy flicker, now and then guttering
			var gut := 0.55 if fmod(flicker_t * 0.37 + l.position.x * 0.21, 9.0) > 8.6 else 1.0
			l.light_energy = base * gut * (0.86 + 0.08 * sin(flicker_t * 9.0 + l.position.x) * sin(flicker_t * 5.3 + l.position.z) + randf_range(-0.04, 0.04))
		elif f["mode"] == "fire":
			l.light_energy = base * (0.75 + 0.25 * sin(flicker_t * 13.0 + l.position.x) * sin(flicker_t * 7.3) + randf_range(-0.08, 0.08))
		else:
			var dead := fmod(flicker_t * 0.7 + l.position.x * 0.13, 6.0) > 5.6 and randf() < 0.6
			l.light_energy = base * (0.05 if dead else randf_range(0.9, 1.0))
			if f["bulb"] != null:
				(f["bulb"] as MeshInstance3D).visible = not dead


## What Enemy.prewarm_all does, a slice at a time (the menu's idle frames, a co-op join) rather
## than all at once when the game starts: up to budget_ms of the shared meshes a call, then
## one fabric a call (each a texture read from disk), then prewarm_all itself, which finds
## it all made. True once there's nothing left to do (that call does nothing).
func warm_step(budget_ms: float) -> bool:
	if _warm_done:
		return true
	if EnemyM._pool.has("_warmed") and EnemyM._warm.is_empty():
		if _fabrics == null:
			# (listed as prewarm_all lists them)
			_fabrics = []
			for f in DirAccess.get_files_at("res://assets/zombies"):
				var b := f.trim_suffix(".import")
				if b.begins_with("cloth_") and (b.ends_with(".png") or b.ends_with(".webp")) and not _fabrics.has(b.get_basename()):
					_fabrics.append(b.get_basename())
		if not _fabrics.is_empty():
			EnemyM.ZMesh.material(_fabrics.pop_back())
			return false
		EnemyM.prewarm_all()
		_warm_done = true
		return false
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < budget_ms * 1000.0:
		EnemyM.prewarm_step()
		if EnemyM._warm.is_empty():
			break
	return false


func _light_added(n: Node) -> void:
	if n is OmniLight3D:
		(n as OmniLight3D).omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID


var _ui_step := 0
var _hitch_n := 0
var _hitch_acc := {}
var _hitch_sum := 0.0
var _plog_t := 0.0
var for_menu := false
var _warm_done := false
var _fabrics = null      # warm_step: the fabrics still to read
var smart_t := 0.0


func _ui_snap(tag: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/ui_%s.png" % [_dbg.get("shots", "."), tag])


func _ui_test() -> void:
	var steps := [
		[2.0, func() -> void: player.builder.set_active(true); player.rig.set_lowered(true); player.builder.select(1)],
		[3.0, func() -> void: _ui_snap("build_sandbags")],
		[3.2, func() -> void: player.builder.try_place()],
		[3.6, func() -> void: player.builder.select(7)],
		[4.4, func() -> void: _ui_snap("build_sentry")],
		[4.6, func() -> void: player.builder.set_active(false); player.rig.set_lowered(false)],
		[5.0, func() -> void:
			player.global_position = Vector3(2.0, 0.1, 8.6)
			player.yaw = 0.0
			player.pitch = -0.6],
		[5.6, func() -> void: player._interaction(0.016); _ui_snap("crate_prompt")],
		[5.8, func() -> void:
			var c = player._find_interactable()
			c.ammo = 120
			hud.start_minigame(c, "LOAD AMMO CRATE")],
		[6.4, func() -> void: _ui_snap("minigame")],
		[6.5, func() -> void:
			hud.minigame.cursor = hud.minigame.zone_c
			hud.minigame._press()
			print("UITEST crate after perfect press: ", hud.minigame.target.ammo)],
		[6.7, func() -> void: _ui_snap("minigame_press")],
		[7.0, func() -> void: hud.stop_minigame()],
		[7.2, func() -> void:
			var mg := Builds.create("mg")
			world.add_child(mg)
			mg.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0))
			player.mount(mg)],
		[7.8, func() -> void: _ui_snap("mounted_mg")],
		[8.0, func() -> void: Input.action_press("fire")],
		[8.5, func() -> void: _ui_snap("mounted_fire")],
		[8.6, func() -> void:
			print("UITEST mg ammo after burst: ", player.mounted.ammo)
			Input.action_release("fire")
			player.dismount()],
		[9.0, func() -> void: player.take_damage(70.0, player.global_position + Vector3.FORWARD)],
		[9.2, func() -> void: _ui_snap("hurt")],
		[9.3, func() -> void:
			const Enemy = preload("res://scripts/enemy.gd")
			for i in 4:
				var e := Enemy.new()
				e.setup("walker", 1)
				world.add_child(e)
				e.global_position = Vector3(-1.5 + i, 0, -9.0 - (i % 2))
				e.rising = 0.0
				e.model.position.y = 0.0
				e.speed = 0.2
			var gl := Builds.create("gl")
			world.add_child(gl)
			gl.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
			player.health = 100.0
			player.mount(gl)
			gl.aim = Vector2(0.0, 0.05)],
		[10.2, func() -> void: Input.action_press("fire")],
		[10.25, func() -> void: Input.action_release("fire")],
		[10.6, func() -> void: _ui_snap("gl_boom1")],
		[10.75, func() -> void: _ui_snap("gl_boom2")],
		[11.0, func() -> void: _ui_snap("gl_boom3")],
		[12.5, func() -> void: player.dismount(); player.pitch = -0.35; player.yaw = 0.0; player.global_position = Vector3(0, 0.1, -4.0)],
		[13.2, func() -> void: _ui_snap("ragdolls")],
	]
	while _ui_step < steps.size() and _dbg_t > float(steps[_ui_step][0]):
		(steps[_ui_step][1] as Callable).call()
		_ui_step += 1


var _st := 0


func _press_button(prefix: String) -> bool:
	for b in hud.shop.body.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(prefix) and not (b as Button).disabled:
			(b as Button).pressed.emit()
			return true
	return false


var _sac := 0
var _of := 0
var _dm := 0


func _press(menu: Node, prefix: String) -> bool:
	for b in menu.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(prefix):
			(b as Button).pressed.emit()
			return true
	return false


func _dbg_menu_test() -> void:
	if _dm == 0 and _dbg_t > 2.0:
		_dm = 1
		set_paused(true)
		_press(hud.pause_menu, "Debug")
		var dm: Node = hud.debug_menu
		print("DBGTEST open=%s" % dm.visible)
		_press(dm, "SAWBLADE")
		_press(dm, "Max upgrades")
		print("DBGTEST owned=%s cur=%s upgrades=%s" % [str(player.rig.owned), player.rig.DEFS[player.rig.cur]["name"], str(player.rig.upgrades[player.rig.cur])])
		_press(dm, "x5")
		_press(dm, "Brute")
		_press(dm, "Smart walker")
		var n := 0
		var sm := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			n += 1
			if e.smart:
				sm += 1
		print("DBGTEST spawned enemies=%d smart=%d waves.alive=%d" % [n, sm, waves.alive])
		_press(dm, "Kill all")
		var alive := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if not e.dead:
				alive += 1
		print("DBGTEST after kill all: alive=%d" % alive)
		dm.wave_spin.value = 7
		_press(dm, "Go to this wave")
		print("DBGTEST wave=%d state=%s to_spawn=%d" % [waves.wave, waves.state, waves.to_spawn])
		for c in dm.find_children("*", "CheckButton", true, false):
			if (c as CheckButton).text == "God mode":
				(c as CheckButton).button_pressed = true
		player.take_damage(50.0, player.global_position)
		print("DBGTEST god mode hp after a 50 hit: %d" % player.health)
		if _dbg.has("shots"):
			return                 # leave it open for the screenshot
		set_paused(false)
		print("DBGTEST resumed: debug hidden=%s" % (not dm.visible))


func _offer_one(altar: Node, idx: int) -> void:
	altar.interact(player)
	for b in hud.shop.body.find_children("*", "Button", true, false):
		for l in (b as Button).get_parent().get_children():
			if l is Label and (l as Label).text == player.rig.DEFS[idx]["name"]:
				(b as Button).pressed.emit()
				hud.close_shop()
				return


func _offer_test() -> void:
	var rig = player.rig
	var altar: Node = null
	for c in map.nav.get_children():
		if c is SacrificeBox:
			altar = c
	if _of == 0 and _dbg_t > 2.0:
		_of = 1
		player.global_position = altar.global_position + altar.global_basis.z * 1.3
		rig.give(6)
		for k in 3:
			rig.upgrade(6, "grip")
			rig.upgrade(6, "stock")
		for k in 6:
			rig.upgrade(6, "ammo")
		print("OFFERTEST BFR maxed worth %d; giving it alone" % rig.total_value(6))
		_offer_one(altar, 6)
		print("OFFERTEST after one gun: offered=%d value=%d owned=%s" % [rig.offered_count, rig.offered_value, str(rig.owned)])
		rig.give(8)
		rig.give(9)
		print("OFFERTEST now giving the RPG (%d, too cheap) and a maxed laser" % rig.total_value(8))
		for k in 3:
			rig.upgrade(9, "grip")
		for k in 6:
			rig.upgrade(9, "ammo")
		_offer_one(altar, 8)
		print("OFFERTEST after the RPG: offered=%d value=%d owned=%s" % [rig.offered_count, rig.offered_value, str(rig.owned)])
		_offer_one(altar, 9)
	elif _of == 1 and _dbg_t > 3.5:
		_of = 2
		print("OFFERTEST after the laser: offered=%d value=%d owned=%s cur=%s" % [rig.offered_count, rig.offered_value, str(rig.owned), rig.DEFS[rig.cur]["name"]])
var _ft := 0
var _ft_walls: Array = []
var _ft_first := -1.0


## Fortification test: the player stands in a ring of wooden walls with one gap
## (to the north). Ordinary zombies should go at the walls straight away;
## smart ones should walk round to the gap.
func _for_test(_delta: float) -> void:
	const EnemyF = preload("res://scripts/enemy.gd")
	var c := Vector3(62, 0, -2)     # the open east field
	if _ft == 0 and _dbg_t > 1.5:
		_ft = 1
		player.global_position = c + Vector3.UP * 0.1
		player.health = 1e6
		player.max_health = 1e6
		for k in 12:
			var a := k * TAU / 12.0
			if k == 9:
				continue                  # the gap
			Net.place_build("wood_wall", Transform3D(Basis(Vector3.UP, -a + PI * 0.5), c + Vector3(cos(a), 0, sin(a)) * 4.6))
	elif _ft == 1 and _dbg_t > 3.5:
		_ft = 2
		for b in get_tree().get_nodes_in_group("buildable"):
			if b.global_position.distance_to(c) < 6.0:
				_ft_walls.append(b)
		for i in 8:
			var e := EnemyF.new()
			e.setup("walker", 1)
			world.add_child(e)
			e.smart = i >= 5
			if e.smart:
				e.stalker = false
				e.flank = 0.0
			e.agent.navigation_layers = 2 if e.smart else 1
			var a := PI * 0.5 + (i - 4) * 0.18          # coming from the south, the gap is north
			e.global_position = c + Vector3(cos(a), 0, sin(a)) * 16.0
			e.rising = 0.0
			e.model.position.y = 0.0
			e.set_meta("ft_smart", e.smart)
			Net.register_enemy(e)
		print("FORTEST %d walls, 5 ordinary + 3 smart zombies from the south (gap is north)" % _ft_walls.size())
	elif _ft == 2:
		var gone := 0
		for w in _ft_walls:
			if not is_instance_valid(w):
				gone += 1
		if gone > 0 and _ft_first < 0.0:
			_ft_first = _dbg_t - 3.5
			print("FORTEST first wall down after %.1f s" % _ft_first)
		if int(_dbg_t * 2.0) % 6 == 0 and int(_dbg_t * 2.0) != int((_dbg_t - _delta) * 2.0):
			var line := []
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.has_meta("ft_smart"):
					var d: float = e.global_position.distance_to(c)
					var north: bool = e.global_position.z < c.z - 1.0
					line.append("%s%.0fm%s%s" % ["S" if e.get_meta("ft_smart") else "o", d, "N" if north else "", "!" if e.attack_target != null else ""])
			print("FORTEST t=%.0f walls gone=%d  %s" % [_dbg_t - 3.5, gone, " ".join(line)])


func _sac_test() -> void:
	var rig = player.rig
	var crate: Node = null
	var altar: Node = null
	for c in map.nav.get_children():
		if c is WeaponCrate:
			crate = c
		elif c is SacrificeBox:
			altar = c
	if _sac == 0 and _dbg_t > 2.0:
		_sac = 1
		Game.add_points(30000)
		player.global_position = crate.global_position + crate.global_basis.z * 1.5
		for w in [4, 6]:
			crate.interact(player)
			hud.shop.selected = w
			hud.shop._rebuild()
			_press_button("TAKE IT")
		rig.give(4)
		rig.give(6)
		rig.upgrade(6, "grip")
		rig.upgrade(6, "ammo")
		print("SACTEST owned=%s value(BFR)=%d hands_full=%s" % [str(rig.owned), rig.total_value(6), rig.hands_full()])
		crate.interact(player)
		hud.shop.selected = 3
		hud.shop._rebuild()
		print("SACTEST third gun button: '%s'" % _find_button_text("HANDS FULL"))
		hud.close_shop()
	elif _sac == 1 and _dbg_t > 3.5:
		_sac = 2
		var before := Game.points
		player.global_position = altar.global_position + altar.global_basis.z * 1.3
		altar.interact(player)
		var pressed := false
		for b in hud.shop.body.find_children("*", "Button", true, false):
			var row: Node = (b as Button).get_parent()
			for l in row.get_children():
				if l is Label and (l as Label).text == "THE FINEST" and not pressed:
					print("SACTEST BFR button: ", (b as Button).text)
					(b as Button).pressed.emit()
					pressed = true
		print("SACTEST box open: ", hud.menu_open(), " pressed BFR: ", pressed)
		print("SACTEST after: owned=%s cur=%d points +%d of 4700 (%.1f%%) upgrades[6]=%s" % [str(rig.owned), rig.cur, Game.points - before, (Game.points - before) / 47.0, str(rig.upgrades[6])])
		hud.close_shop()


func _find_button_text(prefix: String) -> String:
	for b in hud.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.begins_with(prefix):
			return (b as Button).text + (" (disabled)" if (b as Button).disabled else "")
	return "-"


func _shop_test() -> void:
	var crate: Node = null
	var bench: Node = null
	for c in map.nav.get_children() + world.get_children():
		if c is WeaponCrate:
			crate = c
		elif c is Bench:
			bench = c
	if _st == 0 and _dbg_t > 2.0:
		_st = 1
		Game.add_points(20000)
		player.global_position = crate.global_position + crate.global_basis.z * 1.5
		crate.interact(player)
		hud.shop.selected = 6
		hud.shop._rebuild()
		print("SHOPTEST buy finest: ", _press_button("TAKE IT"), " menu open after: ", hud.menu_open())
	elif _st == 1 and _dbg_t > 4.0:
		_st = 2
		print("SHOPTEST owned=", player.rig.owned, " cur=", player.rig.cur, " pts=", Game.points)
		player.global_position = bench.global_position + bench.global_basis.z * 1.4
		bench.interact(player)
		print("SHOPTEST grip: ", _press_button("POLYMER"), " stock: ", _press_button("SKELETON"))
		hud.shop._rebuild()
		for k in 6:
			hud.shop._rebuild()
			_press_button("FORGE")
		print("SHOPTEST upgrades=", player.rig.upgrades[player.rig.cur], " grip meshes=", (player.rig.models[6]["grip_mount"] as Node3D).get_child_count())
		hud.close_shop()
		print("SHOPTEST in_menu after close: ", player.in_menu)
	elif _st == 2 and _dbg_t > 5.0:
		_st = 3
		print("SHOPTEST dmg mult: ", player.rig.dmg_mult(6), " recoil mult: ", player.rig.recoil_mult(6), " ads speed: ", player.rig.ads_speed(6))


## Debug (--flamershop): buy THE BRAZIER from the crate at its price, then its fuel refill, then
## open the bench on it (screenshots with --shots at 3, 6.5 and 8.5 s show the three panels).
func _flamer_shop_test() -> void:
	var crate: Node = null
	var bench: Node = null
	for c in map.nav.get_children() + world.get_children():
		if c is WeaponCrate:
			crate = c
		elif c is Bench:
			bench = c
	var fi: int = player.rig.DEFS.size() - 1
	if _st == 0 and _dbg_t > 2.0:
		_st = 1
		Game.points = 7600
		player.global_position = crate.global_position + crate.global_basis.z * 1.5
		crate.interact(player)
		hud.shop.selected = fi
		hud.shop._rebuild()
	elif _st == 1 and _dbg_t > 4.0:
		_st = 2
		var pts: int = Game.points
		print("FLAMERSHOP buy %s: %s pts %d -> %d" % [player.rig.DEFS[fi]["name"], _press_button("TAKE IT"), pts, Game.points])
	elif _st == 2 and _dbg_t > 5.5:
		_st = 3
		print("FLAMERSHOP owned=%s cur=%d mag=%d reserve=%d" % [player.rig.owned, player.rig.cur, player.rig.mags[fi], player.rig.reserves[fi]])
		player.rig.reserves[fi] = 40
		Game.points = 2000
		crate.interact(player)
		hud.shop.selected = fi
		hud.shop._rebuild()
	elif _st == 3 and _dbg_t > 7.0:
		_st = 4
		var pts: int = Game.points
		print("FLAMERSHOP refill: %s pts %d -> %d reserve=%d" % [_press_button("BUY AMMO"), pts, Game.points, player.rig.reserves[fi]])
		hud.close_shop()
		Game.points = 20000
		player.global_position = bench.global_position + bench.global_basis.z * 1.4
		bench.interact(player)


var _et := 0


func _e_test() -> void:
	var crate: Node3D = null
	for c in map.nav.get_children():
		if c is WeaponCrate:
			crate = c
	if _et == 0 and _dbg_t > 2.0:
		_et = 1
		player.global_position = crate.global_position + crate.global_basis.z * 1.4
		var to := crate.global_position + Vector3.UP * 0.4 - (player.global_position + Vector3.UP * 1.62)
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	elif _et == 1 and _dbg_t > 2.5:
		_et = 2
		print("ETEST prompt target: ", player.interact_target)
		Input.action_press("interact")
	elif _et == 2 and _dbg_t > 2.6:
		_et = 3
		Input.action_release("interact")
	elif _et == 3 and _dbg_t > 3.2:
		_et = 4
		print("ETEST shop open after a real E press: ", hud.menu_open())
		Input.action_press("interact")
	elif _et == 4 and _dbg_t > 3.3:
		_et = 5
		Input.action_release("interact")
	elif _et == 5 and _dbg_t > 3.8:
		_et = 6
		print("ETEST shop closed after second E press: ", not hud.menu_open(), "  in_menu=", player.in_menu)


var _nt := 0
var _nt_t := 0.0


## Co-op test script. Client: builds sandbags, goes down. Host: revives the client.
func _net_test() -> void:
	_nt_t += get_process_delta_time()
	if Net.is_client():
		if _nt == 0 and _nt_t > 3.0:
			_nt = 1
			Game.spend(150)
			Net.place_build("sandbags", Transform3D(Basis.IDENTITY, Vector3(3, 0, 1)))
			print("NETTEST client placed sandbags")
		elif _nt == 1 and _nt_t > 12.0:
			_nt = 2
			_dbg.erase("bot")
			player.take_damage(500.0, player.global_position + Vector3.FORWARD)
			print("NETTEST client downed=", player.downed)
		elif _nt == 2 and _nt_t > 20.0:
			_nt = 3
			print("NETTEST client after revive: downed=", player.downed, " hp=", player.health)
			var crate = Net.builds.get(1)
			crate.interact(player)
			print("NETTEST client took ammo, crate now ", crate.ammo)
	else:
		if _nt == 0 and _nt_t > 18.0:
			_nt = 1
			for pid in Net.avatars:
				print("NETTEST host sees ", Net.avatars[pid].player_name, " state=", Net.avatars[pid].state)
				Net.avatars[pid].interact_hold(player)
		elif _nt == 1 and _nt_t > 27.0:
			_nt = 2
			var kinds := []
			for id in Net.builds:
				kinds.append(Net.builds[id].kind)
			print("NETTEST host builds=", kinds, " crate ammo=", Net.builds[1].ammo)


var _ct := 0


func _click_at(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		Input.parse_input_event(ev)


## Debug: list decorations that float above whatever is under them or sit
## buried in the ground. Things meant to hang (lamps, roofs, boughs) are skipped
## by only checking pieces whose bottom is within 3 m of the ground.
func _align_check() -> void:
	var space := world.get_world_3d().direct_space_state
	var items: Array = []     # [mesh, aabb]
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var anc: Node = m
		var skip := false
		while anc != null and anc != world:
			if anc.is_in_group("enemy") or anc is CharacterBody3D or anc.has_meta("hangs") or anc is GPUParticles3D:
				skip = true
				break
			anc = anc.get_parent()
		if skip:
			continue
		var bb := m.global_transform * m.get_aabb()
		if bb.size.length() > 40.0:
			continue
		items.append([m, bb])
	var floating := 0
	var sunk := 0
	var checked := 0
	for it in items:
		var m: MeshInstance3D = it[0]
		var bb: AABB = it[1]
		if bb.position.y < 0.1 or bb.position.y > 3.0:
			if bb.end.y < 0.02 and bb.size.y > 0.05:
				sunk += 1
				print("ALIGN buried: %s at %s" % [m.name, str(bb.get_center().snapped(Vector3.ONE * 0.1))])
			continue
		checked += 1
		var grown := bb.grow(0.05)
		# touching something solid?
		var q := PhysicsShapeQueryParameters3D.new()
		var bs := BoxShape3D.new()
		bs.size = grown.size
		q.shape = bs
		q.transform = Transform3D(Basis(), grown.get_center())
		q.collision_mask = Game.L_WORLD | Game.L_BUILD | Game.L_NAVWALL | Game.L_TRAP
		if m.get_parent() is CollisionObject3D:
			q.exclude = [(m.get_parent() as CollisionObject3D).get_rid()]
		if not space.intersect_shape(q, 1).is_empty():
			continue
		# or resting on / attached to another decoration?
		var touching := false
		for o in items:
			if o[0] != m and grown.intersects(o[1]):
				touching = true
				break
		if touching:
			continue
		floating += 1
		if floating <= 30:
			print("ALIGN floating: %s bottom=%.2f size=%s at %s (parent %s)" % [m.name, bb.position.y, str(bb.size.snapped(Vector3.ONE * 0.01)), str(bb.get_center().snapped(Vector3.ONE * 0.1)), m.get_parent().name])
	print("ALIGN map=%s checked=%d floating=%d buried=%d" % [Game.map_id, checked, floating, sunk])


func _find_btn(parent: Node, text: String) -> Button:
	for b in parent.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b
	return null


func _click_test() -> void:
	if _dbg.has("settingsclick"):
		if _ct == 0 and _dbg_t > 2.0:
			_ct = 1
			_click_at(_find_btn(hud.title_screen, "SETTINGS").get_global_rect().get_center())
		elif _ct == 1 and _dbg_t > 2.6:
			_ct = 2
			print("CLICKTEST settings page visible: ", hud.pages["settings"].is_visible_in_tree(), " main hidden: ", not hud.pages["main"].is_visible_in_tree())
			var row_btn: Button = null
			for b in hud.pages["settings"].find_children("*", "Button", true, false):
				if (b as Button).text == "ON" and (b as Button).get_parent().get_child(0).text == "Dithering":
					row_btn = b
			_click_at(row_btn.get_global_rect().get_center())
		elif _ct == 2 and _dbg_t > 3.2:
			_ct = 3
			var c := ConfigFile.new()
			c.load(Game.SETTINGS_PATH)
			print("CLICKTEST dither now ", Game.dither, ", saved in settings.cfg: ", c.get_value("video", "dither", "missing"), ", post shader dither=", post_mat.get_shader_parameter("dither"))
			_click_at(_find_btn(hud.title_screen, "BACK").get_global_rect().get_center())
		elif _ct == 3 and _dbg_t > 3.8:
			_ct = 4
			print("CLICKTEST back to main: ", hud.pages["main"].is_visible_in_tree())
			Game.dither = true
			Game.apply_settings()
			Game.save_settings()
			_click_at(_find_btn(hud.title_screen, "PLAY SOLO").get_global_rect().get_center())
		elif _ct == 4 and _dbg_t > 5.0:
			_ct = 45
			_click_at(_find_btn(hud.title_screen, "THE COMPOUND").get_global_rect().get_center())
		elif _ct == 45 and _dbg_t > 7.5:
			_ct = 5
			print("CLICKTEST started=", Game.started, " player camera current=", player.camera.current, " menu gone=", menu == null)
		return
	if _ct == 0 and _dbg_t > 2.0:
		_ct = 1
		var solo: Button = null
		for b in hud.title_screen.find_children("*", "Button", true, false):
			if (b as Button).text == "PLAY SOLO":
				solo = b
		print("CLICKTEST clicking PLAY SOLO at ", solo.get_global_rect().get_center())
		_click_at(solo.get_global_rect().get_center())
	elif _ct == 1 and _dbg_t > 2.5 and not _dbg.has("_mapclick"):
		_dbg["_mapclick"] = 1
		var want: String = _dbg.get("pickmap", "THE COMPOUND")
		var mb := _find_btn(hud.title_screen, want)
		print("CLICKTEST map page visible: ", hud.pages["maps"].is_visible_in_tree(), "  clicking ", want)
		if want != "THE COMPOUND":
			Game.set_meta("clicked_map", true)   # the world reloads; don't run the test again
		_click_at(mb.get_global_rect().get_center())
	elif _ct == 1 and _dbg_t > 3.5:
		_ct = 2
		print("CLICKTEST game started after click: ", Game.started, "  title visible: ", hud.title_visible())
		set_paused(true)
	elif _ct == 2 and _dbg_t > 3.5:
		_ct = 3
		var res: Button = null
		for b in hud.pause_menu.find_children("*", "Button", true, false):
			if (b as Button).text == "Resume":
				res = b
		_click_at(res.get_global_rect().get_center())
	elif _ct == 3 and _dbg_t > 4.5:
		_ct = 4
		print("CLICKTEST resumed via click: ", not get_tree().paused)
