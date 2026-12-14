extends Node
## Sound effects: PS2-mastered files (audio/<category>/<name>.wav or .ogg, 32 kHz: audio/ps2.py writes
## one-shots as 16-bit PCM .wav, loops as Ogg) loaded by name over
## lo-fi synthesized fallbacks (32 kHz mono, generated at startup, bit-crushed like the files: _wav()).

const RATE := 32000     # PS2: the SPU2's usual sample rate (was 22050, PS1-ish)
const Ps2Crush := preload("res://scripts/ps2_crush.gd")    # the bit-crush for the procedural sounds (_wav)
var sounds := {}
var _voices := 0
var _ambient: AudioStreamPlayer
const VOICE_GROUPS := {"zmoan": 6, "zsnarl": 4, "zshriek": 3, "zroar": 2, "zpain": 4, "zdeath": 3,
	"sblink": 3, "swhisper": 4, "shiss": 2}
const SFX_LOOPS := ["wind", "embers", "flies"]      # audio/sfx/ files that loop
var _last_pick := {}
var _snd_log := OS.has_environment("GP_SNDLOG")
# at most PER_FRAME plays of one sound name per frame, 2D and 3D counted apart (a shotgun's 12 pellets
# each asked for a hit and a hit-marker click; more copies of the same sample at once only add level)
const PER_FRAME := 2
var _frame := -1
var _clear_p: AudioStreamPlayer = null   # the round-clear stinger while it plays (7.5 s: cut_clear)
var _plays_2d := {}
var _plays_3d := {}
const RELOAD_SOUNDS := ["pistol_release", "pistol_out", "pistol_drop", "m16_release", "m16_out", "m16_in",
	"ak_release", "ak_out", "ak_in", "laser_release", "laser_out", "laser_in", "laser_rack", "shotgun_shell",
	"shotgun_pump", "revolver_open", "revolver_eject", "revolver_close", "elephant_open", "elephant_extract",
	"elephant_close", "rpg_grab", "rpg_seat", "sawbow_grab", "sawbow_fire", "sawbow_whirr",
	"sawbow_clang", "sawbow_cut"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Music and SFX buses so the settings menu can set their volumes separately
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_cave_buses()
	_beam_bus()
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()   # shots + hits + point-blank voices would clip the master
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
	sounds["pistol"] = _gunshot(0.35, 22.0, 95.0, 0.7, 0.35, 90.0)
	sounds["rifle"] = _gunshot(0.3, 26.0, 80.0, 0.6, 0.45, 120.0)
	sounds["shotgun"] = _gunshot(0.6, 11.0, 60.0, 1.0, 0.25, 60.0)
	sounds["mg"] = _gunshot(0.32, 20.0, 70.0, 0.9, 0.3, 110.0)
	sounds["sentry"] = _gunshot(0.22, 30.0, 120.0, 0.4, 0.55, 150.0)
	sounds["m16"] = _gunshot(0.28, 28.0, 90.0, 0.55, 0.5, 130.0)
	sounds["ak"] = _gunshot(0.4, 18.0, 65.0, 0.95, 0.32, 90.0)
	sounds["revolver"] = _gunshot(0.55, 12.0, 75.0, 1.0, 0.3, 70.0)
	sounds["finest"] = _cannon(1.4, 55.0)
	sounds["elephant"] = _cannon(1.8, 40.0)
	sounds["rpg"] = _whoosh()
	sounds["laser"] = _laser_loop()
	sounds["laser_start"] = _laser_start()
	# the deep, heavy beam (audio/laser.py) replaces the old procedural one when present
	for ln in ["laser_loop", "laser_start", "laser_stop"]:
		var lpth := "res://audio/laser/%s.ogg" % ln
		if ResourceLoader.exists(lpth):
			var st = load(lpth)
			if ln == "laser_loop":
				(st as AudioStreamOggVorbis).loop = true
				sounds["laser"] = st
			else:
				sounds[ln] = st
	# the Helios's sub layer (audio/helios_sub.py): a warbling sub-bass roar played with the beam
	# (weapon_rig.gd, avatar.gd): helios_sub_start / _loop (looped) / _stop
	for hn in ["helios_sub_start", "helios_sub_loop", "helios_sub_stop"]:
		var hst := _snd("helios", hn)
		if hst:
			if hn == "helios_sub_loop" and hst is AudioStreamOggVorbis:
				(hst as AudioStreamOggVorbis).loop = true
			sounds[hn] = hst
	# THE BRAZIER (audio/flamer.py): flamer_ignite, flamer_loop (looped), flamer_stop (the slap),
	# flamer_rumble (the low roar after it), _relight, _vent, _dry. Missing files just leave the
	# names out (Sfx.play is then silent).
	if DirAccess.dir_exists_absolute("res://audio/flamer"):
		for f in ResourceLoader.list_directory("res://audio/flamer"):
			if not _is_snd(f):
				continue
			var fst = load("res://audio/flamer/" + f)
			if fst == null:
				continue
			if (f.get_basename() == "flamer_loop" or f.get_basename() == "flamer_ghosts") and fst is AudioStreamOggVorbis:     # (flamer_ghosts: the ghost layer's own loop)
				(fst as AudioStreamOggVorbis).loop = true
			sounds[f.get_basename()] = fst
	sounds["gl"] = _thunk()
	# the heavy recorded-style gunshots (audio/guns.py): three takes each, picked
	# at random every shot; the procedural ones above stay as a fallback
	for gname in ["pistol", "rifle", "shotgun", "mg", "sentry", "m16", "ak", "revolver", "finest", "elephant", "rpg", "gl"]:
		var takes: Array = []
		for k in 3:
			var gst := _snd("guns", "%s_%d" % [gname, k])
			if gst:
				takes.append(gst)
		if takes.is_empty():
			continue
		var rz := AudioStreamRandomizer.new()
		rz.random_pitch = 1.04
		rz.random_volume_offset_db = 1.0
		for st in takes:
			rz.add_stream(-1, st)
		sounds[gname] = rz
	sounds["explosion"] = _explosion()
	sounds["hit"] = _hit(0.12, 0.25)
	sounds["headshot"] = _hit(0.2, 0.6)
	sounds["groan0"] = _groan(1.3, 85.0, 0)
	sounds["groan1"] = _groan(1.0, 110.0, 1)
	sounds["groan2"] = _groan(1.6, 70.0, 2)
	sounds["screech"] = _groan(0.7, 240.0, 3)
	# synthesized zombie vocals (audio/zombies.py); the old procedural groans stay as a fallback
	for g in VOICE_GROUPS:
		for i in VOICE_GROUPS[g]:
			var zst := _snd("zombie", "%s_%d" % [g, i])
			if zst:
				sounds["%s_%d" % [g, i]] = zst
	# reload foley, one set per gun (audio/reloads.py): "r_<model>_<event>"
	# (and any others there: a reload of its own, scripts/reloads/, can bring new events)
	var names: Array = RELOAD_SOUNDS.duplicate()
	for f in ResourceLoader.list_directory("res://audio/reload"):
		if _is_snd(f) and not names.has(f.get_basename()):
			names.append(f.get_basename())
	for nm in names:
		var rst := _snd("reload", nm)
		if rst:
			sounds["r_" + nm] = rst
	sounds["swipe"] = _swipe()
	sounds["click"] = _click(0.04, 3200.0)
	sounds["reload"] = _reload()
	sounds["pump"] = _pump()
	sounds["build"] = _knock()
	sounds["break"] = _crash()
	sounds["good"] = _blip(880.0, 0.08)
	sounds["perfect"] = _blip(1320.0, 0.12)
	sounds["bad"] = _buzz()
	sounds["hurt"] = _hurt()
	sounds["wave"] = _bell()
	sounds["clear"] = _chord()
	sounds["buy"] = _blip(660.0, 0.15)
	sounds["door"] = _creak()
	sounds["empty"] = _click(0.03, 1800.0)
	sounds["shell"] = _tink()
	sounds["wind"] = _wind()
	sounds["embers"] = _embers()
	for nm in ["forest_wind", "gust_0", "gust_1", "gust_2", "gust_3", "crow_0", "crow_1", "crow_2", "crow_3", "crow_4", "creak_0", "creak_1", "creak_2", "creak_3"]:
		var fst := _snd("forest", nm)
		if fst:
			_forest[nm] = fst
	if _forest.has("forest_wind") and _forest["forest_wind"] is AudioStreamOggVorbis:
		(_forest["forest_wind"] as AudioStreamOggVorbis).loop = true
	# the coal mine: the wind down the shafts, and things in the dark
	for f in ResourceLoader.list_directory("res://audio/mine"):
		var nm := f.get_basename()
		if _is_snd(f) and not _mine.has(nm):
			var mst := _snd("mine", nm)
			if mst:
				_mine[nm] = mst
	if _mine.has("wind_loop") and _mine["wind_loop"] is AudioStreamOggVorbis:
		(_mine["wind_loop"] as AudioStreamOggVorbis).loop = true
	# --- slaughter: the slaughterhouse (audio/slaughterhouse_el.py): the bed, the pigs, chains, drips, machines,
	# ice, the swarm, carcass flies and lamp buzz loops; its footsteps go into sounds as "sl_step_tile_<i>" / "sl_step_grate_<i>"
	if DirAccess.dir_exists_absolute("res://audio/slaughter"):
		for f in ResourceLoader.list_directory("res://audio/slaughter"):
			var snm := f.get_basename()
			if _is_snd(f) and not _slaughter.has(snm):
				var sst := _snd("slaughter", snm)
				if sst:
					if snm.ends_with("_loop") and sst is AudioStreamOggVorbis:
						(sst as AudioStreamOggVorbis).loop = true
					_slaughter[snm] = sst
					if snm.begins_with("step_"):
						sounds["sl_" + snm] = sst
		if _slaughter.has("lamp_buzz_loop"):
			sounds["sl_lamp_buzz"] = _slaughter["lamp_buzz_loop"]     # the map's failing pen lamps (_loop_sound)
	# --- /slaughter
	# the foundry: furnace hum and crucibles loop, steam bursts are one-shots
	for nm in ["blast_hum", "crucible", "steam_0", "steam_1", "steam_2"]:
		var st := _snd("factory", nm)
		if st:
			if st is AudioStreamOggVorbis and not nm.begins_with("steam"):
				(st as AudioStreamOggVorbis).loop = true
			sounds[nm] = st
	sounds["flies"] = _flies()
	# the sound files (audio/sfx_ui.py, sfx_world.py, guns.py -> audio/sfx/<name>.wav, the loops .ogg)
	# replace the procedural ones above by name; the procedural ones stay as a fallback
	for f in ResourceLoader.list_directory("res://audio/sfx"):
		if not _is_snd(f):
			continue
		var nm := f.get_basename()
		var st = load("res://audio/sfx/" + f)
		if st == null:
			continue
		if nm in SFX_LOOPS and st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		sounds[nm] = st
	# --- lich (SOUND): the Lich's sounds (audio/lich/*.wav -> sounds["lich_<group>_<i>"], scripts/lich_sfx.gd)
	if ResourceLoader.exists("res://scripts/lich_sfx.gd"):
		var lich_sfx = load("res://scripts/lich_sfx.gd")
		if lich_sfx != null:
			lich_sfx.load_into(sounds)
	# --- /lich
	# --- manpig: THE MAN PIG's sounds (audio/manpig_el.py -> audio/manpig/manpig_<slot>_<i>.wav, played by
	# scripts/manpig_model.gd; slots and counts in scripts/manpig_const.gd SND_COUNT)
	if DirAccess.dir_exists_absolute("res://audio/manpig"):
		for f in ResourceLoader.list_directory("res://audio/manpig"):
			if _is_snd(f) and f.begins_with("manpig_"):
				var mst := _snd("manpig", f.get_basename())
				if mst:
					sounds[f.get_basename()] = mst
	# --- /manpig
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = sounds["wind"]
	_ambient.volume_db = -9.0
	_ambient.bus = "SFX"
	add_child(_ambient)
	_ambient.play()
	_start_industrial()


## A sound file by name from audio/<folder>/: <name>.wav (a one-shot) or <name>.ogg (a loop, or a
## file its own script loads as Ogg: audio/ps2.py's OGG list); null when there is neither.
func _snd(folder: String, nm: String) -> AudioStream:
	for ext in [".wav", ".ogg"]:
		var p := "res://audio/%s/%s%s" % [folder, nm, ext]
		if ResourceLoader.exists(p):
			return load(p)
	return null


static func _is_snd(f: String) -> bool:
	return f.ends_with(".wav") or f.ends_with(".ogg")


## True if `sname` has already played PER_FRAME times this frame (in that bank, 2D or 3D); else counts it.
func _capped(bank: Dictionary, sname: String) -> bool:
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_plays_2d.clear()
		_plays_3d.clear()
	var n: int = bank.get(sname, 0)
	if n >= PER_FRAME:
		return true
	bank[sname] = n + 1
	return false


func play(sname: String, vol_db: float = 0.0, pitch_var: float = 0.05) -> void:
	if sname == "step" and amb_kind == "slaughterhouse":      # --- slaughter: wet tile or steel grating underfoot
		sname = _sl_step()
	var capped := sounds.has(sname) and _capped(_plays_2d, sname)
	if _snd_log:
		print("SND %.2f %s%s" % [Time.get_ticks_msec() / 1000.0, sname, (" (capped)" if capped else "") if sounds.has(sname) else " (MISSING)"])
	if capped or not sounds.has(sname):
		return
	var p := AudioStreamPlayer.new()
	p.stream = sounds[sname]
	p.bus = "SFX" if sname == "wave" or sname == "clear" else fx_bus()   # the stingers carry their own hall
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	if sname == "clear":
		_clear_p = p
	if ECHOES.has(sname) and amb_kind in CAVE_MAPS:
		var cam := get_viewport().get_camera_3d() if Game.world == null else Game.world.get_viewport().get_camera_3d()
		if cam:
			echo(sname, cam.global_position, vol_db)


## The round-clear stinger (a ~4.5 s throat-sung drone and its hall echo: 7.5 s) faded out over `sec` if it is still
## playing: a wave started early ([G] in the break) tolls its gong over a clean slate, not over the drone or its echo.
func cut_clear(sec: float = 0.35) -> void:
	if not is_instance_valid(_clear_p) or not _clear_p.playing:
		return
	var p := _clear_p
	_clear_p = null
	var tw := create_tween()
	tw.tween_property(p, "volume_db", p.volume_db - 40.0, sec)
	tw.tween_callback(p.queue_free)


# ------------------------------------------------------------ industrial ambience
# A blast furnace drones behind the walls the whole time; every so often huge
# metal parts grind together, a frame strains or something heavy knocks, placed
# in 3D somewhere out in the dark around the listener.

const AMB_DIR := "res://audio/ambience/"
var _furnace: AudioStreamPlayer
var _amb_shots := {}   # kind -> Array of streams
var _amb_t := 8.0
var amb_kind := "compound"
# the wind, shared with the leaves and the snow: 0 calm .. 1 a full gust
var wind_strength := 0.2
var wind_dir := Vector3(0.85, 0.0, 0.5).normalized()
var _gust_t := 0.0
var _gust_len := 0.0
var _gust_peak := 0.0
var _crow_t := 12.0
var _creak_t := 6.0
var _wind_stream_default: AudioStream
var _forest := {}
var _mine := {}
var _mine_t := {}     # sound group -> seconds to its next one
var _slaughter := {}  # --- slaughter: res://audio/slaughter/* by name
var _slaughter_t := {}   # sound group -> seconds to its next one
var _factory: AudioStreamPlayer
var _furnace_db := -11.0


func _start_industrial() -> void:
	var path := AMB_DIR + "furnace_loop.ogg"
	if ResourceLoader.exists(path):
		var st = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_furnace = AudioStreamPlayer.new()
		_furnace.stream = st
		_furnace.bus = "SFX"
		_furnace.volume_db = -11.0
		add_child(_furnace)
		_furnace.play()
	var fl := "res://audio/factory/factory_loop.ogg"
	if ResourceLoader.exists(fl):
		var fst = load(fl)
		if fst is AudioStreamOggVorbis:
			(fst as AudioStreamOggVorbis).loop = true
		_factory = AudioStreamPlayer.new()
		_factory.stream = fst
		_factory.bus = "SFX"
		_factory.volume_db = -14.0
		add_child(_factory)
	var counts := {"grind": 6, "strain": 3, "clank": 4}
	for kind in counts:
		var arr: Array = []
		for i in int(counts[kind]):
			var ast := _snd("ambience", "%s_%d" % [kind, i])
			if ast:
				arr.append(ast)
		_amb_shots[kind] = arr


func _process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_process(delta)
	Game.pa("sfx", Time.get_ticks_usec() - t0)


func _timed_process(delta: float) -> void:
	if amb_kind == "forest":
		_forest_tick(delta)
		return
	if amb_kind == "mine":
		_mine_tick(delta)
		_cave_tick(delta)
		return
	if amb_kind == "slaughterhouse":      # --- slaughter
		_slaughter_tick(delta)
		_cave_tick(delta)
		_fly_tick(delta)
		return
	if _furnace:
		# the furnace breathes: a very slow swell in level
		_furnace.volume_db = _furnace_db + 2.5 * sin(Time.get_ticks_msec() * 0.001 * TAU / 37.0)
	_amb_t -= delta
	if _amb_t > 0.0:
		return
	var r := randf()
	var kind := "grind" if r < 0.55 else ("strain" if r < 0.8 else "clank")
	match amb_kind:
		"forest":
			_amb_t = randf_range(7.0, 18.0)
			kind = "strain"                  # trees groaning under the snow
		"foundry":
			_amb_t = randf_range(5.0, 13.0)
			kind = "grind" if r < 0.5 else "clank"
		_:
			_amb_t = randf_range(9.0, 24.0)
	var arr: Array = _amb_shots.get(kind, [])
	if arr.is_empty() or not is_instance_valid(Game.world) or not Game.world.is_inside_tree():
		return
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = arr[randi() % arr.size()]
	p.bus = "SFX"
	p.unit_size = 14.0
	p.max_distance = 140.0
	p.attenuation_filter_cutoff_hz = 2600.0   # distance takes the edge off
	p.volume_db = randf_range(-6.0, 0.0) if kind == "grind" else randf_range(-3.0, 2.0)
	p.pitch_scale = randf_range(0.8, 1.1)
	Game.world.add_child(p)
	var a := randf() * TAU
	p.global_position = cam.global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(28.0, 55.0) + Vector3(0, randf_range(2.0, 8.0), 0)
	p.play()
	p.finished.connect(p.queue_free)


## The forest: wind with gusts (which also drive the leaves and the snow),
## crows somewhere up in the trees, trunks creaking around you.
func _forest_tick(delta: float) -> void:
	# the gust envelope: rise, peak, die away; calm in between
	if _gust_len > 0.0:
		_gust_t += delta
		var u := _gust_t / _gust_len
		var e := pow(u / 0.45, 1.6) if u < 0.45 else exp(-(u - 0.45) / 0.22)
		wind_strength = maxf(0.15, _gust_peak * clampf(e, 0.0, 1.0))
		if u >= 1.0:
			_gust_len = 0.0
			_gust_t = randf_range(7.0, 18.0)       # time to the next gust
	else:
		wind_strength = move_toward(wind_strength, 0.15, delta * 0.3)
		_gust_t -= delta
		if _gust_t <= 0.0:
			var g := "gust_%d" % (randi() % 4)
			if _forest.has(g):
				_gust_len = (_forest[g] as AudioStream).get_length()
				_gust_peak = randf_range(0.6, 1.0)
				_gust_t = 0.0
				wind_dir = wind_dir.rotated(Vector3.UP, randf_range(-0.5, 0.5)).normalized()
				_play_stream(_forest[g], randf_range(-4.0, 0.0))
				if OS.has_environment("GP_AMB"):
					print("AMB t=%.0f gust %s peak %.2f" % [Time.get_ticks_msec() / 1000.0, g, _gust_peak])
	_crow_t -= delta
	if _crow_t <= 0.0:
		_crow_t = randf_range(10.0, 30.0)
		_play_around("crow_%d" % (randi() % 5), 20.0, 45.0, 6.0, 12.0, randf_range(-2.0, 2.0))
		if OS.has_environment("GP_AMB"):
			print("AMB t=%.0f crow  furnace_playing=%s wind=%s" % [Time.get_ticks_msec() / 1000.0, _furnace.playing if _furnace else false, _ambient.stream.resource_path.get_file()])
	_creak_t -= delta
	if _creak_t <= 0.0:
		_creak_t = randf_range(5.0, 14.0) * (0.6 if wind_strength > 0.5 else 1.0)
		_play_around("creak_%d" % (randi() % 4), 6.0, 22.0, 1.0, 5.0, randf_range(-6.0, 0.0))
		if OS.has_environment("GP_AMB"):
			print("AMB t=%.0f creak (wind %.2f)" % [Time.get_ticks_msec() / 1000.0, wind_strength])


## The mine: the wind loop, and now and then, somewhere in the dark, a gust
## howling down a shaft, water dripping, a prop groaning, stones trickling
## from the roof, a breath that could be a whisper, and rock coming down,
## sometimes deep in the mine, sometimes far too close.
const MINE_GROUPS := {
	# group: [count, min gap, max gap, rmin, rmax, hmin, hmax, vol min, vol max, unit]
	"howl": [4, 14.0, 32.0, 18.0, 40.0, 0.0, 4.0, -4.0, 1.0, 14.0],
	"drip": [4, 3.0, 9.0, 4.0, 20.0, 1.0, 3.0, -8.0, -2.0, 6.0],
	"creak": [4, 8.0, 20.0, 3.0, 14.0, 1.5, 3.0, -8.0, -2.0, 8.0],
	"pebble": [3, 10.0, 25.0, 3.0, 12.0, 2.0, 3.5, -8.0, -2.0, 8.0],
	"whisper": [3, 30.0, 70.0, 4.0, 10.0, 0.5, 2.0, -14.0, -8.0, 6.0],
	"rockfall_far": [3, 22.0, 50.0, 35.0, 70.0, -2.0, 4.0, 0.0, 4.0, 30.0],
	"rockfall_near": [3, 45.0, 110.0, 6.0, 14.0, 1.0, 4.0, 0.0, 4.0, 12.0],
}


func _mine_tick(delta: float) -> void:
	for g in MINE_GROUPS:
		var c: Array = MINE_GROUPS[g]
		_mine_t[g] = float(_mine_t.get(g, randf_range(c[1], c[2]))) - delta
		if _mine_t[g] > 0.0:
			continue
		_mine_t[g] = randf_range(c[1], c[2])
		var nm := "%s_%d" % [g, randi() % int(c[0])]
		_play_around(nm, c[3], c[4], c[5], c[6], randf_range(c[7], c[8]), _mine, c[9])
		if OS.has_environment("GP_AMB"):
			print("AMB t=%.0f %s" % [Time.get_ticks_msec() / 1000.0, nm])


func _play_stream(st: AudioStream, vol: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.bus = "SFX"
	p.volume_db = vol
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## A one-shot placed in 3D somewhere around the listener.
## anchors (the slaughterhouse): places the sound may come from; one of the nearest three within rmin..rmax
## of the listener is used (plus a 0-4 m offset), else a random direction as before.
func _play_around(nm: String, rmin: float, rmax: float, hmin: float, hmax: float, vol: float, bank: Dictionary = _forest, unit: float = 12.0, anchors: Array = []) -> void:
	if not bank.has(nm) or not is_instance_valid(Game.world) or not Game.world.is_inside_tree():
		return
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = bank[nm]
	p.bus = "SFX"
	p.unit_size = unit
	if bank == _mine or is_same(bank, _slaughter):
		p.area_mask = 0          # the mine's (and the slaughterhouse's) sounds have their space baked in already
	p.max_distance = 90.0
	p.volume_db = vol
	p.pitch_scale = randf_range(0.93, 1.07)
	Game.world.add_child(p)
	var a := randf() * TAU
	p.global_position = cam.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(rmin, rmax) + Vector3.UP * randf_range(hmin, hmax)
	var at = _anchor_near(anchors, cam.global_position, rmin, rmax)     # --- slaughter
	if at != null:
		var o := randf() * TAU
		p.global_position = (at as Vector3) + Vector3(cos(o), 0, sin(o)) * randf_range(0.0, 4.0)
	p.play()
	p.finished.connect(p.queue_free)


## Each map sounds different: the compound's distant furnace and machinery,
## the forest's wind and creaking trees, the foundry's rhythmic hall.
func set_ambience(kind: String) -> void:
	amb_kind = kind
	if kind not in CAVE_MAPS:
		cave_map = null
	if kind != "slaughterhouse":      # --- slaughter: the fly emitters belong to that map alone
		set_fly_spots([])
	_spu_preset(kind)
	_amb_t = randf_range(4.0, 9.0)
	if _wind_stream_default == null:
		_wind_stream_default = _ambient.stream
	var want: AudioStream = _wind_stream_default
	if kind == "forest":
		want = _forest.get("forest_wind", _wind_stream_default)
	elif kind == "mine":
		want = _mine.get("wind_loop", _wind_stream_default)
	elif kind == "slaughterhouse":
		want = _slaughter.get("bed_loop", _wind_stream_default)
	if _ambient.stream != want:
		_ambient.stream = want
		_ambient.play()
	if _furnace:
		if kind == "forest" or kind == "mine" or kind == "slaughterhouse":
			_furnace.stop()          # no drones in the forest at all (the slaughterhouse has its own bed)
		elif not _furnace.playing:
			_furnace.play()
	match kind:
		"forest":
			_ambient.volume_db = -6.0
			_furnace_db = -80.0
			_crow_t = randf_range(6.0, 14.0)
			_creak_t = randf_range(4.0, 9.0)
			_gust_t = 0.0
			if _factory:
				_factory.stop()
		"mine":
			_ambient.volume_db = -5.0
			_furnace_db = -80.0
			_mine_t.clear()
			if _factory:
				_factory.stop()
		"slaughterhouse":            # --- slaughter: 3 dB under the mine's wind
			_ambient.volume_db = -8.0
			_furnace_db = -80.0
			_slaughter_t.clear()
			if _factory:
				_factory.stop()
		"foundry":
			_ambient.volume_db = -20.0
			_furnace_db = -17.0
			if _factory and not _factory.playing:
				_factory.volume_db = -15.0
				_factory.play()
		_:
			_ambient.volume_db = -9.0
			_furnace_db = -11.0
			if _factory:
				_factory.stop()


## A random variation of a zombie voice group ("zmoan" -> "zmoan_3"), never the same twice in a row.
func pick(group: String) -> String:
	var n: int = VOICE_GROUPS.get(group, 0)
	if n == 0 or not sounds.has(group + "_0"):
		return {"zmoan": "groan0", "zroar": "groan2", "zshriek": "screech", "zsnarl": "groan1", "zpain": "hit", "zdeath": "groan2"}.get(group, "hit")
	var i := randi() % n
	if n > 1 and i == int(_last_pick.get(group, -1)):
		i = (i + 1) % n
	_last_pick[group] = i
	return "%s_%d" % [group, i]


func play3d(sname: String, pos: Vector3, vol_db: float = 0.0, pitch_var: float = 0.08, max_dist: float = 60.0) -> void:
	play3d_pitched(sname, pos, vol_db, 1.0, pitch_var, max_dist)


func play3d_pitched(sname: String, pos: Vector3, vol_db: float, pitch: float, pitch_var: float = 0.08, max_dist: float = 60.0) -> AudioStreamPlayer3D:
	if not sounds.has(sname) or Game.world == null or _voices > 40 or _capped(_plays_3d, sname):
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = sounds[sname]
	p.bus = fx_bus()
	p.volume_db = vol_db
	p.max_distance = max_dist
	p.unit_size = 6.0
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	Game.world.add_child(p)
	p.global_position = pos
	p.play()
	_voices += 1
	p.finished.connect(p.queue_free)
	p.tree_exiting.connect(func() -> void: _voices -= 1)
	if ECHOES.has(sname) and amb_kind in CAVE_MAPS:
		echo(sname, pos, vol_db)
	return p


# ------------------------------------------------------------ cave acoustics
# Underground (the mine), sound bounces off the rock three ways:
#   1. a reverb on everything you hear, which follows where YOU are standing:
#      a long, booming tail in the chamber, a darker, tighter one in the
#      tunnels, a hard, fast one in a dead end (it eases between them as you walk)
#   2. reverb zones (Area3Ds the mine lays over its cells): a sound made in the
#      chamber, a tunnel or a dead end gets that place's reverb too, so a
#      zombie in the chamber booms and one up a dead end slaps
#   3. real echoes for loud, short sounds (gunshots, explosions): rays go out
#      from the sound across the rock, and each wall they hit plays a delayed,
#      muffled copy from where it hit; the delay is the extra distance the
#      bounce travelled at the speed of sound. Fire down a long tunnel and the
#      echo comes back late from the far end; fire into a dead end and it's an
#      instant slap.

const ECHOES := ["pistol", "rifle", "m16", "ak", "shotgun", "revolver", "finest", "elephant", "mg", "sentry", "rpg", "gl", "explosion"]
const CAVE_ZONES := {
	# zone: [room size, damping, wet (the listener reverb), predelay ms]
	"big": [0.82, 0.4, 0.34, 45.0],
	"tunnel": [0.5, 0.66, 0.22, 18.0],
	"end": [0.3, 0.45, 0.3, 9.0],
}
var cave_map = null            # the mine or the slaughterhouse (it answers zone_at(position)); null elsewhere
# --- slaughter: maps whose listener reverb follows the room (Cave bus) and whose loud sounds echo
const CAVE_MAPS := ["mine", "slaughterhouse"]
const SLAUGHTER_ZONES := {
	# zone: [room size, damping, wet (the listener reverb), predelay ms]
	"big": [0.86, 0.30, 0.34, 50.0],         # the holding pens hall and the kill floor (sheet metal, 9-10 m)
	"pit": [0.95, 0.22, 0.40, 80.0],         # the corpse pit: 20 m deep of concrete and steel
	"room": [0.60, 0.32, 0.26, 20.0],        # the bay, the scald room, the offal room (tiled)
	"small": [0.34, 0.28, 0.24, 8.0],        # plant, stun pen, changing room, office: hard and close
	"corridor": [0.52, 0.45, 0.25, 15.0],    # the tiled spine and the passages
	"freezer": [0.0, 1.0, 0.035, 2.0],       # insulated and full of meat: nearly dead (Godot's reverb floor: room 0)
}
var _cave_fx: AudioEffectReverb
var _echo_cd := 0.0
var _no_echo := OS.has_environment("GP_NOECHO")


func fx_bus() -> String:
	return "Cave" if amb_kind in CAVE_MAPS else "Spu"


# The SPU2's hardware reverb: on a PS2 nearly every game ran its effects
# through it, a little room or hall tail on everything. One preset per map
# (the mine has its own cave acoustics instead).
#   kind: [room size, damping, wet, predelay ms, spread]
const SPU_PRESETS := {
	"compound": [0.5, 0.55, 0.13, 28.0, 0.9],    # yards and walls: a medium room
	"forest": [0.62, 0.75, 0.08, 45.0, 1.0],     # open woods: a soft, dark, distant tail
	"foundry": [0.86, 0.35, 0.2, 40.0, 1.0],     # a steel hall: big and bright
}
var _spu_fx: AudioEffectReverb


func _spu_preset(kind: String) -> void:
	if _spu_fx == null:
		return
	var p: Array = SPU_PRESETS.get(kind, SPU_PRESETS["compound"])
	_spu_fx.room_size = p[0]
	_spu_fx.damping = p[1]
	_spu_fx.wet = p[2]
	_spu_fx.predelay_msec = p[3]
	_spu_fx.spread = p[4]


func _cave_buses() -> void:
	# [bus, room, damping, predelay, predelay feedback, dry]
	for b in [["Spu", 0.5, 0.55, 28.0, 0.15, 1.0], ["Cave", 0.5, 0.66, 18.0, 0.25, 1.0], ["CaveBig", 0.9, 0.35, 60.0, 0.35, 0.0],
			["CaveTunnel", 0.55, 0.7, 25.0, 0.3, 0.0], ["CaveEnd", 0.25, 0.4, 12.0, 0.55, 0.0],
			# --- slaughter: the slaughterhouse's room zones (Area3D reverb buses, scripts/maps/slaughterhouse.gd)
			["AbBig", 0.90, 0.28, 55.0, 0.35, 0.0], ["AbPit", 0.97, 0.22, 85.0, 0.45, 0.0],
			["AbRoom", 0.62, 0.30, 22.0, 0.30, 0.0], ["AbSmall", 0.34, 0.25, 8.0, 0.50, 0.0],
			["AbCorridor", 0.55, 0.45, 16.0, 0.50, 0.0], ["AbFreezer", 0.0, 1.0, 2.0, 0.0, 0.0]]:
		if AudioServer.get_bus_index(b[0]) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, "SFX")
		var rv := AudioEffectReverb.new()
		rv.room_size = b[1]
		rv.damping = b[2]
		rv.predelay_msec = b[3]
		rv.predelay_feedback = b[4]
		rv.dry = b[5]
		rv.wet = 0.22 if b[5] > 0.0 else 1.0
		rv.spread = 1.0
		rv.hipass = 0.12
		AudioServer.add_bus_effect(i, rv)
		if b[0] == "Cave":
			_cave_fx = rv
		elif b[0] == "Spu":
			_spu_fx = rv
			rv.wet = 0.13


## The Helios's own buses: weapon_rig.gd plays the local beam's hum on "Beam" (dry, into SFX, as the hum
## always played) and its start and stop on "BeamFx" (into the map's reverb bus, fx_bus(), as Sfx.play
## played them). Since Nov 2026 the beam plays 50 % louder, so its peaks pass 0 dBFS (+4..+7); each bus's
## limiter catches them on the beam alone instead of the master's ducking the whole mix while it runs
## (ceiling 0 dB: the SFX bus's volume, -0.9 dB by default, keeps that under the master's -0.5). The sub
## layer (helios_sub_*) goes straight to SFX: through these limiters it would duck the hum.
func _beam_bus() -> void:
	for b in [["Beam", "SFX"], ["BeamFx", fx_bus()]]:
		if AudioServer.get_bus_index(b[0]) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, b[1])
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = 0.0
		lim.release = 0.06
		AudioServer.add_bus_effect(i, lim)


## "BeamFx", its send pointed at the reverb bus of the map being played (Spu, or Cave in the mine).
func beam_fx_bus() -> String:
	var i := AudioServer.get_bus_index("BeamFx")
	if i == -1:
		return fx_bus()
	if AudioServer.get_bus_send(i) != fx_bus():
		AudioServer.set_bus_send(i, fx_bus())
	return "BeamFx"


## The listener's reverb follows the kind of place they're standing in.
func _cave_tick(delta: float) -> void:
	_echo_cd -= delta
	if _cave_fx == null or cave_map == null or Game.world == null or not Game.world.is_inside_tree():
		return
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var zt: Dictionary = SLAUGHTER_ZONES if amb_kind == "slaughterhouse" else CAVE_ZONES
	var zk: String = cave_map.zone_at(cam.global_position)
	var z: Array = zt.get(zk, zt.values()[0])
	if _amb_log and zk != _cave_zone_log:      # (GP_AMB: the listener's room, and the reverb it eases to)
		_cave_zone_log = zk
		print("CAVE t=%.0f zone %s -> room %.2f damp %.2f wet %.2f predelay %.0f ms (bus %s)" % [Time.get_ticks_msec() / 1000.0, zk, z[0], z[1], z[2], z[3], fx_bus()])
	var k := 1.0 - exp(-delta * 2.0)
	_cave_fx.room_size = lerpf(_cave_fx.room_size, z[0], k)
	_cave_fx.damping = lerpf(_cave_fx.damping, z[1], k)
	_cave_fx.wet = lerpf(_cave_fx.wet, z[2], k)
	_cave_fx.predelay_msec = lerpf(_cave_fx.predelay_msec, z[3], k)


## Echoes of a loud sound made at `origin`, bounced off the rock round it.
func echo(sname: String, origin: Vector3, vol_db: float) -> void:
	if _echo_cd > 0.0 or _no_echo or Game.world == null or not Game.world.is_inside_tree() or not sounds.has(sname):
		return
	if amb_kind == "slaughterhouse" and cave_map != null and cave_map.zone_at(origin) == "freezer":
		return       # --- slaughter: insulated and full of meat: no echo in the freezer
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var rapid := sname == "mg" or sname == "sentry"
	_echo_cd = 0.18 if rapid else 0.08
	var lis := cam.global_position
	var space := Game.world.get_world_3d().direct_space_state
	var hits: Array = []
	var a0 := randf() * TAU
	for k in 10:
		var a := a0 + k * TAU / 10.0 + randf_range(-0.15, 0.15)
		var dir := Vector3(cos(a), randf_range(-0.03, 0.05), sin(a)).normalized()   # flat, so it runs down the tunnels
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 80.0, Game.L_WORLD)
		var r := space.intersect_ray(q)
		if r.is_empty():
			continue
		var w: Vector3 = r.position
		var d := origin.distance_to(w)
		if d < 2.5:
			continue
		# how much further the bounce travelled than the direct sound
		var extra := d + w.distance_to(lis) - origin.distance_to(lis)
		hits.append([extra, w + (r.normal as Vector3) * 0.4, d])
	# the late ones are the ones you hear as echoes; keep a spread of them
	hits.sort_custom(func(x, y): return x[0] > y[0])
	var n := 3 if rapid else 5
	var last := -1.0
	var used := 0
	for h in hits:
		if used >= n:
			break
		var delay: float = h[0] / 343.0
		if delay < 0.025 or (last >= 0.0 and absf(last - delay) < 0.03):
			continue          # too close to the direct sound or another echo: it would just smear
		last = delay
		used += 1
		_echo_at(sname, h[1], vol_db - 5.0 - float(h[2]) * 0.06, delay, float(h[2]))
		if OS.has_environment("GP_ECHO"):
			print("ECHO %s delay %.0f ms from %.0f m (%s)" % [sname, delay * 1000.0, h[2], cave_map.zone_at(lis) if cave_map else "-"])


func _echo_at(sname: String, at: Vector3, vol: float, delay: float, dist: float) -> void:
	await get_tree().create_timer(delay).timeout
	if Game.world == null or not Game.world.is_inside_tree() or _voices > 48:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = sounds[sname]
	p.bus = "Cave"
	p.area_mask = 0                       # the echo has its own place; no zone reverb on top
	p.volume_db = vol
	p.unit_size = 9.0
	p.max_distance = 140.0
	p.attenuation_filter_cutoff_hz = clampf(4200.0 - dist * 55.0, 650.0, 4200.0)   # rock soaks up the top end
	p.attenuation_filter_db = -30.0
	p.pitch_scale = randf_range(0.95, 0.99)
	Game.world.add_child(p)
	p.global_position = at
	p.play()
	_voices += 1
	p.finished.connect(p.queue_free)
	p.tree_exiting.connect(func() -> void: _voices -= 1)


# ------------------------------------------------------------ the slaughterhouse   (--- slaughter)
# The dead plant hums; somewhere a pig squeals that should not be alive, one grunts in the pens, a
# trolley jolts along a rail, a hook creaks under a carcass, blood drips, a machine lurches, and in the
# freezer the ice ticks. Most come from the map's anchors (cave_map.amb_spots). Flies are positional
# loops on the map's fly spots (set_fly_spots): only near whole carcasses, a swarm over the pit.

const SLAUGHTER_GROUPS := {
	# group: [count, min gap, max gap, rmin, rmax, hmin, hmax, vol min, vol max, unit]
	"squeal_far": [6, 25.0, 60.0, 25.0, 60.0, 0.0, 5.0, -6.0, 0.0, 20.0],
	"squeal_near": [3, 80.0, 180.0, 8.0, 16.0, 0.5, 2.0, -6.0, -1.0, 10.0],
	"grunt": [4, 18.0, 45.0, 8.0, 25.0, 0.3, 1.2, -10.0, -4.0, 8.0],
	"chain": [4, 12.0, 30.0, 6.0, 25.0, 2.0, 4.0, -10.0, -3.0, 10.0],
	"creak": [4, 8.0, 20.0, 3.0, 14.0, 1.5, 3.5, -10.0, -4.0, 8.0],
	"drip": [4, 3.0, 8.0, 3.0, 12.0, 0.5, 3.0, -12.0, -5.0, 5.0],
	"machine": [3, 30.0, 70.0, 20.0, 50.0, 0.0, 4.0, -4.0, 1.0, 18.0],
	"ice": [3, 5.0, 14.0, 2.0, 8.0, 0.5, 3.0, -12.0, -6.0, 5.0],     # only while the listener is in the freezer
}
# the map's anchor list each group plays from (amb_spots); "only": no anchor in range -> no sound
const SLAUGHTER_ANCHORS := {"squeal_far": "squeal", "grunt": "grunt", "machine": "machine", "chain": "chain",
	"drip": "drip", "creak": "chain"}
const SLAUGHTER_ONLY_ANCHORED := ["creak"]      # a hook creaks only near a rail
const FLY_VOICES := 6
const FLY_FADE := 0.4
var _fly_spots: Array = []
var _fly_pool: Array = []      # Dictionaries: p (AudioStreamPlayer3D), spot (index or -1), gain, target
var _fly_t := 0.0
var _fly_log_t := 0.0
var _amb_log := OS.has_environment("GP_AMB")
var _cave_zone_log := ""


func _slaughter_tick(delta: float) -> void:
	if cave_map == null or not is_instance_valid(Game.world) or not Game.world.is_inside_tree():
		return
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var zone: String = cave_map.zone_at(cam.global_position)
	for g in SLAUGHTER_GROUPS:
		var c: Array = SLAUGHTER_GROUPS[g]
		_slaughter_t[g] = float(_slaughter_t.get(g, randf_range(c[1], c[2]))) - delta
		if _slaughter_t[g] > 0.0:
			continue
		_slaughter_t[g] = randf_range(c[1], c[2])
		if g == "ice" and zone != "freezer":
			continue
		var anchors: Array = []
		if SLAUGHTER_ANCHORS.has(g) and "amb_spots" in cave_map:
			anchors = cave_map.amb_spots.get(SLAUGHTER_ANCHORS[g], [])
		if g in SLAUGHTER_ONLY_ANCHORED and _anchor_near(anchors, cam.global_position, c[3], c[4]) == null:
			continue
		var nm := "%s_%d" % [g, randi() % int(c[0])]
		_play_around(nm, c[3], c[4], c[5], c[6], randf_range(c[7], c[8]), _slaughter, c[9], anchors)
		if _amb_log:
			print("AMB t=%.0f %s (listener in %s)" % [Time.get_ticks_msec() / 1000.0, nm, zone])


## One of the nearest three anchors (Vector3s) within rmin..rmax of `lis`, or null.
func _anchor_near(anchors: Array, lis: Vector3, rmin: float, rmax: float):
	if anchors.is_empty():
		return null
	var c: Array = []
	for a in anchors:
		var d := lis.distance_to(a)
		if d >= rmin and d <= rmax:
			c.append([d, a])
	if c.is_empty():
		return null
	c.sort_custom(func(x, y): return x[0] < y[0])
	return c[randi() % mini(3, c.size())][1]


## The player's footstep on this map: steel grating on the pit walkways, wet tile everywhere else.
func _sl_step() -> String:
	if cave_map == null or not is_instance_valid(Game.world) or not Game.world.is_inside_tree():
		return "step"
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return "step"
	var kind := "grate" if cave_map.surface_at(cam.global_position) == "grate" else "tile"
	var nm := "sl_step_%s_%d" % [kind, randi() % 4]
	return nm if sounds.has(nm) else "step"


## The map's fly emitters: [{"pos": Vector3, "vol": dB, "big": bool}, ...]. FLY_VOICES looping 3D voices
## go to the nearest spots in range (12 m; 26 m for a "big" swarm), fading in and out over FLY_FADE s.
func set_fly_spots(spots: Array) -> void:
	for v in _fly_pool:
		if is_instance_valid(v.p):
			v.p.queue_free()
	_fly_pool.clear()
	_fly_spots = spots.duplicate()
	_fly_t = 0.0


func _fly_tick(delta: float) -> void:
	if _fly_spots.is_empty() or not is_instance_valid(Game.world) or not Game.world.is_inside_tree():
		return
	var cam := Game.world.get_viewport().get_camera_3d()
	if cam == null:
		return
	if _fly_pool.is_empty() or not is_instance_valid(_fly_pool[0].p) or not (_fly_pool[0].p as Node).is_inside_tree():
		for v in _fly_pool:
			if is_instance_valid(v.p):
				v.p.queue_free()
		_fly_pool.clear()
		for i in FLY_VOICES:
			var p := AudioStreamPlayer3D.new()
			p.bus = fx_bus()                     # area_mask stays 1: the room's zone reverb applies
			p.attenuation_filter_cutoff_hz = 3000.0
			p.max_db = 0.0
			Game.world.add_child(p)
			_fly_pool.append({"p": p, "spot": -1, "gain": 0.0, "target": 0.0})
	var lis := cam.global_position
	_fly_t -= delta
	if _fly_t <= 0.0:
		_fly_t = 0.2
		var cands: Array = []
		for i in _fly_spots.size():
			var s: Dictionary = _fly_spots[i]
			var d := lis.distance_to(s.pos)
			if d < (26.0 if s.get("big", false) else 12.0):
				cands.append([d, i])
		cands.sort_custom(func(x, y): return x[0] < y[0])
		var want := {}
		for k in mini(cands.size(), FLY_VOICES):
			want[cands[k][1]] = true
		for v in _fly_pool:
			if v.spot < 0:
				continue
			if want.has(v.spot):
				want.erase(v.spot)
				v.target = 1.0
			else:
				v.target = 0.0
		for si in want:
			for v in _fly_pool:
				if v.spot == -1:
					var s: Dictionary = _fly_spots[si]
					var big: bool = s.get("big", false)
					# the pit's swarm, or the carcass flies (flies_loop: this map's own voice, audio/slaughterhouse_el.py)
					var st: AudioStream = _slaughter.get("flies_swarm_loop", sounds.get("flies")) if big else _slaughter.get("flies_loop", sounds.get("flies"))
					if st == null:
						break
					var p: AudioStreamPlayer3D = v.p
					p.stream = st
					p.unit_size = 5.0 if big else 3.0      # a carcass's flies carry across an aisle (3-5 m)
					p.max_distance = 26.0 if big else 12.0
					p.global_position = s.pos
					p.volume_db = -80.0
					p.pitch_scale = randf_range(0.95, 1.05)
					p.play(randf() * maxf(st.get_length() - 0.5, 0.0))
					v.spot = si
					v.gain = 0.0
					v.target = 1.0
					break
		if _amb_log:
			_fly_log_t -= 0.2
			if _fly_log_t <= 0.0:
				_fly_log_t = 2.0
				var act: Array = []
				for v in _fly_pool:
					if v.spot >= 0:
						act.append("%d@%.1fm%s" % [v.spot, lis.distance_to(_fly_spots[v.spot].pos), "(swarm)" if _fly_spots[v.spot].get("big", false) else ""])
				print("FLY t=%.0f active %s" % [Time.get_ticks_msec() / 1000.0, ", ".join(act) if not act.is_empty() else "none"])
	for v in _fly_pool:
		if v.spot < 0:
			continue
		v.gain = move_toward(v.gain, v.target, delta / FLY_FADE)
		if v.gain <= 0.0 and v.target <= 0.0:
			(v.p as AudioStreamPlayer3D).stop()
			v.spot = -1
			continue
		(v.p as AudioStreamPlayer3D).volume_db = float(_fly_spots[v.spot].get("vol", -4.0)) + linear_to_db(maxf(v.gain, 0.0001))


# ------------------------------------------------------------ synthesis

## Every procedural sound goes through here: bit-crushed as the sound files are (scripts/ps2_crush.gd: a
## 16 kHz sample-and-hold, 10 bits, no dither; audio/ps2.py crush()), at the old level (32000 / 32768 of
## full scale), so the 16-bit data are exact 10-bit codes (multiples of 64).
func _wav(s: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var c := Ps2Crush.crush(s, RATE, loop, 32000.0 / 32768.0)
	var data := PackedByteArray()
	data.resize(c.size() * 2)
	for i in c.size():
		data.encode_s16(i * 2, int(c[i] * 32768.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w


func _buf(dur: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(dur * RATE))
	return s


func _gunshot(dur: float, decay: float, thump: float, thump_amt: float, lp: float, crack: float) -> AudioStreamWAV:
	var s := _buf(dur)
	var y := 0.0
	var y2 := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var nz := randf() * 2.0 - 1.0
		y += (nz - y) * lp
		y2 += (y - y2) * 0.2
		var v := y * exp(-t * decay) * 1.4 + nz * exp(-t * crack) * 0.8
		v += y2 * exp(-t * decay * 0.35) * 0.5
		v += sin(TAU * thump * t * (1.0 - t * 1.5)) * exp(-t * 14.0) * thump_amt
		s[i] = tanh(v * 1.8) * 0.85
	return _wav(s)


func _cannon(dur: float, f0: float) -> AudioStreamWAV:
	# a huge, clipped boom with a long rolling tail
	var s := _buf(dur)
	var y := 0.0
	var y2 := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var nz := randf() * 2.0 - 1.0
		y += (nz - y) * lerpf(0.6, 0.04, clampf(t * 3.0, 0.0, 1.0))
		y2 += (y - y2) * 0.08
		var v := nz * exp(-t * 60.0) * 1.5 + y * exp(-t * 7.0) * 2.0 + y2 * exp(-t * 1.6) * 3.0
		v += sin(TAU * f0 * t * (1.0 - t * 0.4)) * exp(-t * 5.0) * 1.4
		s[i] = tanh(v * 2.4) * 0.95
	return _wav(s)


func _whoosh() -> AudioStreamWAV:
	var s := _buf(1.2)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var nz := randf() * 2.0 - 1.0
		y += (nz - y) * (0.1 + 0.3 * exp(-t * 3.0))
		var v := nz * exp(-t * 35.0) * 1.2 + y * (exp(-t * 2.5) * 1.8) + sin(TAU * 60.0 * t) * exp(-t * 8.0)
		s[i] = tanh(v * 1.6) * 0.9
	return _wav(s)


func _laser_loop() -> AudioStreamWAV:
	var dur := 1.0
	var s := _buf(dur)
	for i in s.size():
		var t := float(i) / RATE
		# integer cycle counts so the loop is seamless
		var v := sin(TAU * 220.0 * t) * 0.35 + sin(TAU * 331.0 * t) * 0.2 + sin(TAU * 1760.0 * t + sin(TAU * 7.0 * t) * 2.0) * 0.12
		v *= 0.8 + 0.2 * sin(TAU * 12.0 * t)
		s[i] = (v + (randf() - 0.5) * 0.08) * 0.6
	return _wav(s, true)


func _laser_start() -> AudioStreamWAV:
	var s := _buf(0.35)
	var ph := 0.0
	for i in s.size():
		var t := float(i) / RATE
		ph += (300.0 + t * 4000.0) / RATE
		s[i] = sin(TAU * ph) * 0.4 * exp(-t * 6.0)
	return _wav(s)


func _thunk() -> AudioStreamWAV:
	var s := _buf(0.35)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.1
		var v := sin(TAU * (160.0 - t * 300.0) * t) * exp(-t * 14.0) + y * exp(-t * 30.0) * 0.8
		s[i] = tanh(v * 1.5) * 0.8
	return _wav(s)


func _explosion() -> AudioStreamWAV:
	var s := _buf(2.2)
	var y := 0.0
	var y2 := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var nz := randf() * 2.0 - 1.0
		var cut := lerpf(0.5, 0.02, clampf(t * 1.5, 0.0, 1.0))
		y += (nz - y) * cut
		y2 += (y - y2) * 0.05
		var v := y * exp(-t * 2.2) * 1.6 + y2 * exp(-t * 1.2) * 2.5
		v += sin(TAU * 38.0 * t) * exp(-t * 3.0) * 0.8
		v += nz * exp(-t * 40.0)
		s[i] = tanh(v * 1.6) * 0.95
	return _wav(s)


func _hit(dur: float, crunch: float) -> AudioStreamWAV:
	var s := _buf(dur)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var nz := randf() * 2.0 - 1.0
		y += (nz - y) * 0.12
		var v := y * exp(-t * 25.0) * 2.0 + sin(TAU * 140.0 * t) * exp(-t * 30.0) * 0.6
		if crunch > 0.3:
			v += (1.0 if fmod(t * 900.0 + randf() * 0.3, 1.0) > 0.5 else -1.0) * exp(-t * 18.0) * crunch * 0.5
		s[i] = tanh(v) * 0.8
	return _wav(s)


func _groan(dur: float, f0: float, variant: int) -> AudioStreamWAV:
	var s := _buf(dur)
	var ph := 0.0
	var y := 0.0
	var y2 := 0.0
	var nl := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var u := t / dur
		var f := f0 * (1.0 + 0.06 * sin(TAU * (4.0 + variant) * t)) * (1.15 - 0.3 * u)
		if variant == 3:
			f = f0 * (1.0 + 0.6 * u) * (1.0 + 0.1 * sin(TAU * 13.0 * t))
		ph += f / RATE
		var saw := 2.0 * fmod(ph, 1.0) - 1.0
		nl += (randf() * 2.0 - 1.0 - nl) * 0.3
		var src := saw * (0.7 + 0.5 * nl)
		y += (src - y) * 0.18
		y2 += (y - y2) * 0.35
		var env := pow(sin(PI * u), 0.6) * (0.75 + 0.25 * sin(TAU * 2.3 * t + variant))
		s[i] = tanh((y2 * 2.2 + nl * 0.15) * env * 1.6) * 0.75
	return _wav(s)


func _swipe() -> AudioStreamWAV:
	var s := _buf(0.3)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var cut := 0.05 + 0.4 * sin(PI * t / 0.3)
		y += (randf() * 2.0 - 1.0 - y) * cut
		s[i] = y * sin(PI * t / 0.3) * 0.9
	return _wav(s)


func _click(dur: float, f: float) -> AudioStreamWAV:
	var s := _buf(dur)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = (sin(TAU * f * t) * 0.6 + (randf() - 0.5) * 0.6) * exp(-t * 120.0)
	return _wav(s)


func _reload() -> AudioStreamWAV:
	var s := _buf(0.5)
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for c in [0.0, 0.22, 0.3]:
			if t >= c:
				var tt: float = t - c
				v += (sin(TAU * 2400.0 * tt) * 0.4 + sin(TAU * 900.0 * tt) * 0.4 + (randf() - 0.5) * 0.5) * exp(-tt * 70.0)
		s[i] = v * 0.7
	return _wav(s)


func _pump() -> AudioStreamWAV:
	var s := _buf(0.4)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.4
		var v := 0.0
		if t < 0.12:
			v += y * 0.5 * sin(PI * t / 0.12)
		for c in [0.1, 0.28]:
			if t >= c:
				var tt: float = t - c
				v += (sin(TAU * 1500.0 * tt) * 0.5 + (randf() - 0.5) * 0.8) * exp(-tt * 60.0)
		s[i] = v * 0.7
	return _wav(s)


func _knock() -> AudioStreamWAV:
	var s := _buf(0.5)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.2
		var v := 0.0
		for c in [0.0, 0.18, 0.33]:
			if t >= c:
				var tt: float = t - c
				v += (sin(TAU * 180.0 * tt) * 0.8 + y * 0.8) * exp(-tt * 35.0)
		s[i] = tanh(v) * 0.8
	return _wav(s)


func _crash() -> AudioStreamWAV:
	var s := _buf(0.9)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.25
		var crackle := 1.0 if randf() < 0.02 * exp(-t * 3.0) else 0.0
		s[i] = tanh((y * exp(-t * 5.0) * 1.5 + crackle + sin(TAU * 90.0 * t) * exp(-t * 10.0) * 0.6)) * 0.85
	return _wav(s)


func _blip(f: float, dur: float) -> AudioStreamWAV:
	var s := _buf(dur)
	for i in s.size():
		var t := float(i) / RATE
		var sq := 1.0 if fmod(t * f, 1.0) > 0.5 else -1.0
		s[i] = sq * 0.3 * exp(-t * 18.0)
	return _wav(s)


func _buzz() -> AudioStreamWAV:
	var s := _buf(0.35)
	for i in s.size():
		var t := float(i) / RATE
		var sq := 1.0 if fmod(t * 110.0, 1.0) > 0.5 else -1.0
		s[i] = sq * 0.35 * (1.0 - t / 0.35)
	return _wav(s)


func _hurt() -> AudioStreamWAV:
	var s := _buf(0.4)
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.08
		s[i] = tanh(sin(TAU * 70.0 * t) * exp(-t * 9.0) * 1.2 + y * exp(-t * 12.0) * 2.0) * 0.9
	return _wav(s)


func _bell() -> AudioStreamWAV:
	var s := _buf(4.0)
	var partials := [[55.0, 1.0], [110.5, 0.5], [148.0, 0.35], [197.0, 0.2], [262.0, 0.12]]
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for p in partials:
			v += sin(TAU * float(p[0]) * t) * float(p[1]) * exp(-t * (0.8 + float(p[0]) / 300.0))
		s[i] = tanh(v * 0.9) * 0.8
	return _wav(s)


func _chord() -> AudioStreamWAV:
	var s := _buf(2.5)
	for i in s.size():
		var t := float(i) / RATE
		var v := sin(TAU * 110.0 * t) + sin(TAU * 130.8 * t) * 0.7 + sin(TAU * 164.8 * t) * 0.6
		s[i] = v * 0.22 * minf(t * 4.0, 1.0) * exp(-t * 1.2)
	return _wav(s)


func _creak() -> AudioStreamWAV:
	var s := _buf(0.6)
	var ph := 0.0
	for i in s.size():
		var t := float(i) / RATE
		ph += (300.0 + 120.0 * sin(TAU * 3.0 * t)) / RATE
		var pulse := 1.0 if fmod(ph, 1.0) < 0.12 else 0.0
		s[i] = (pulse - 0.12) * 0.6 * sin(PI * t / 0.6)
	return _wav(s)


func _tink() -> AudioStreamWAV:
	var s := _buf(0.12)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = (sin(TAU * 4200.0 * t) + sin(TAU * 6100.0 * t) * 0.5) * 0.25 * exp(-t * 50.0)
	return _wav(s)


## Dying coals: a soft hiss with sparse ticks and crackles. Loops.
func _embers() -> AudioStreamWAV:
	var n := RATE * 4
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * 0.08
		var hiss := lp * 0.18 * (0.7 + 0.3 * sin(TAU * t / 4.0))
		var tick := 0.0
		if randf() < 0.0012:
			tick = randf_range(-0.7, 0.7)
		out[i] = hiss + tick
	for i in range(1, n):
		out[i] = out[i] * 0.6 + out[i - 1] * 0.4
	return _wav(out, true)


## A cloud of flies: several buzzing tones that wander in pitch and loudness. Loops.
func _flies() -> AudioStreamWAV:
	var n := RATE * 6
	var out := PackedFloat32Array()
	out.resize(n)
	var phases := [0.0, 0.0, 0.0, 0.0]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in 4:
			var f: float = 180.0 + k * 37.0 + 30.0 * sin(TAU * t * (0.31 + k * 0.17) + k) + 12.0 * sin(TAU * t * (2.3 + k))
			phases[k] = fmod(float(phases[k]) + f / RATE, 1.0)
			var saw: float = 2.0 * float(phases[k]) - 1.0
			v += saw * (0.5 + 0.5 * sin(TAU * t * (0.23 + k * 0.11) + k * 2.0))
		# fade the loop ends into each other
		var edge := minf(t, 6.0 - t)
		out[i] = v * 0.08 * clampf(edge / 0.3, 0.0, 1.0) + 0.0
	return _wav(out, true)


func _wind() -> AudioStreamWAV:
	var dur := 8.0
	var fade := int(1.0 * RATE)
	var n := int(dur * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var y := 0.0
	var y2 := 0.0
	for i in raw.size():
		var t := float(i) / RATE
		y += (randf() * 2.0 - 1.0 - y) * 0.03
		y2 += (y - y2) * 0.2
		var gust := 0.55 + 0.45 * sin(TAU * t / dur * 2.0) * sin(TAU * t / dur * 3.0 + 1.0)
		var drone := sin(TAU * 41.0 * t) * 0.08 + sin(TAU * 41.7 * t) * 0.08
		raw[i] = y2 * 3.0 * gust + drone
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		s[i] = raw[i]
	for i in fade:
		var a := float(i) / fade
		s[i] = raw[i] * a + raw[n + i] * (1.0 - a)
	return _wav(s, true)
