extends RefCounted
## THE LICH's sounds (SOUND owns this file; spec section 7). The files are audio/lich/*.wav (one-shots,
## 16-bit PCM: a play sets up no Vorbis decoder), made by audio/lich.py and mastered by audio/ps2.py; Sfx
## loads them through load_into() (one marked block at the end of sfx.gd's _ready()). Everything here is
## static: the brain, the model and the lesser fx call LichSfx.event(e, kind, data) and
## LichSfx.aura_tick(e, delta) (loaded defensively, spec section 0).
##
##   event kinds (positions: the Lich's chest when `e` is given, else data[0]):
##     enter +2 dB 80 m | summon +2 dB 70 m, pitch exactly 1.0 (2.00 s, accents on LC.PUMP_PEAKS)
##     laugh (data[0] = variant) +3 dB 90 m, pitch exactly 1.0 (lasts exactly LC.LAUGH_LEN[variant])
##     dodge 0 dB 40 m, pitch var 0.08 | hurt -1 dB 50 m, at most one per 0.35 s per Lich
##     death +4 dB 100 m | bones (data[0] = pos) 0 dB 35 m | rise (data[0] = pos) -1 dB 40 m
##     unbind (data[0] = pos) -4 dB 30 m
##   The rest go through Sfx.play3d_pitched (its 40-voice cap); enter, summon, laugh and death are the
##   players' cues, so if the cap refuses them they play on a player of their own instead.
##   aura_tick: every frame on every peer while it lives: a new crackle grain (1.6 s, 60 ms swell in,
##   300 ms fade) every 1.0 +-0.15 s at -8 dB (-3 dB more while it summons or laughs: its aura is
##   drawn in), 30 m, unit size 4, on an AudioStreamPlayer3D parented to the Lich at its chest (it
##   follows it), bus Sfx.fx_bus(); at most 2 alive, so the grains overlap into a bed.
## Logs (env GP_LICH): "LICHSND <t> <kind> <file>" per event.

const LC = preload("res://scripts/lich_const.gd")

# Syllable onsets (s) of lich_laugh_0..3 (the model chatters the jaw on them) and the files' lengths,
# measured from the mastered files by audio/lich.py, which rewrites these two lines.
# LAUGH_LEN must equal LC.LAUGH_LEN within 0.03 s.
const LAUGH_SYLL := [[0.000, 0.159, 0.314, 0.493, 0.684, 0.903], [0.012, 0.212, 0.301, 0.437, 0.543, 0.656, 0.832, 1.014], [0.014, 0.149, 0.295, 0.434, 0.580, 0.719, 0.874, 1.004, 1.205, 1.346], [0.032, 0.208, 0.382, 0.569, 0.734, 0.890, 0.984, 1.222, 1.441, 1.620, 1.766]]
const LAUGH_LEN := [1.050, 1.350, 1.635, 1.950]

const COUNT := {"laugh": 4, "summon": 2, "rise": 4, "crackle": 4, "whoosh": 3, "hurt": 4, "death": 1,
	"bones": 3, "enter": 1, "unbind": 3}
# kind: [group, volume dB, max distance m, pitch variation, a cue that must play]
const EVENTS := {
	"enter": ["enter", 2.0, 80.0, 0.0, true],
	"summon": ["summon", 2.0, 70.0, 0.0, true],
	"laugh": ["laugh", 3.0, 90.0, 0.0, true],
	"dodge": ["whoosh", 0.0, 40.0, 0.08, false],
	"hurt": ["hurt", -1.0, 50.0, 0.06, false],
	"death": ["death", 4.0, 100.0, 0.0, true],
	"bones": ["bones", 0.0, 35.0, 0.08, false],
	"rise": ["rise", -1.0, 40.0, 0.08, false],
	"unbind": ["unbind", -4.0, 30.0, 0.08, false],
}
const HURT_CD := 0.35
const AURA_EVERY := 1.0
const AURA_JIT := 0.15
const AURA_DB := -8.0
const AURA_STILL_DB := -3.0
const AURA_DIST := 30.0
const AURA_UNIT := 4.0
const AURA_MAX := 2

static var _last := {}           # group -> the variant played last (never the same twice in a row)
static var _hurt_free := 0       # msec when a Lich-less hurt may play again
static var _log := -1


## Every audio/lich/<name>.wav (or an older .ogg) into Sfx's table as sounds["lich_<group>_<i>"]
## (= the file's name).
static func load_into(sounds: Dictionary) -> void:
	for g in COUNT:
		for i in int(COUNT[g]):
			var nm := "lich_%s_%d" % [g, i]
			for ext in [".wav", ".ogg"]:
				var path := "res://audio/lich/%s%s" % [nm, ext]
				if ResourceLoader.exists(path):
					var st = load(path)
					if st != null:
						sounds[nm] = st
					break


static func _pick(group: String) -> String:
	var n: int = COUNT.get(group, 0)
	var have: Array = []
	for i in n:
		if Sfx.sounds.has("lich_%s_%d" % [group, i]):
			have.append(i)
	if have.is_empty():
		return ""
	var i: int = have[randi() % have.size()]
	if have.size() > 1 and i == int(_last.get(group, -1)):
		i = have[(have.find(i) + 1) % have.size()]
	_last[group] = i
	return "lich_%s_%d" % [group, i]


static func event(e: Node3D, kind: String, data: Array = []) -> void:
	if not EVENTS.has(kind) or Game.world == null:
		return
	var ev: Array = EVENTS[kind]
	var pos := Vector3.ZERO
	var have_e := e != null and is_instance_valid(e) and e.is_inside_tree()
	if have_e:
		pos = e.global_position + Vector3.UP * LC.CHEST_Y
	elif data.size() > 0 and data[0] is Vector3:
		pos = data[0]
	else:
		return
	if kind == "hurt":
		var now := Time.get_ticks_msec()
		var free_at: int = int(e.get_meta("lich_sfx_hurt", 0)) if have_e else _hurt_free
		if now < free_at:
			return
		if have_e:
			e.set_meta("lich_sfx_hurt", now + int(HURT_CD * 1000.0))
		else:
			_hurt_free = now + int(HURT_CD * 1000.0)
	var nm := ""
	if kind == "laugh":
		var v := randi() % 4
		if data.size() > 0 and (data[0] is int or data[0] is float):
			v = clampi(int(data[0]), 0, 3)
		nm = "lich_laugh_%d" % v
	else:
		nm = _pick(ev[0])
	if nm == "" or not Sfx.sounds.has(nm):
		return
	if _log < 0:
		_log = 1 if OS.has_environment("GP_LICH") else 0
	if _log > 0:
		print("LICHSND %.2f %s %s" % [Time.get_ticks_msec() / 1000.0, kind, nm])
	var p = Sfx.play3d_pitched(nm, pos, ev[1], 1.0, ev[3], ev[2])
	if p == null and ev[4]:
		_play_own(nm, pos, ev[1], ev[2])


## A cue the voice cap refused: on a player of its own (not counted in Sfx's cap).
static func _play_own(nm: String, pos: Vector3, vol: float, dist: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.sounds[nm]
	p.bus = Sfx.fx_bus()
	p.volume_db = vol
	p.max_distance = dist
	p.unit_size = 6.0
	Game.world.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)


## The aura's crackling green fire: overlapping one-shot grains on players that ride on the Lich.
static func aura_tick(e: Node3D, delta: float) -> void:
	if e == null or not is_instance_valid(e) or not e.is_inside_tree() or e.get("dead") == true:
		return
	var t: float = float(e.get_meta("lich_aura_t", 0.0)) - delta
	if t > 0.0:
		e.set_meta("lich_aura_t", t)
		return
	e.set_meta("lich_aura_t", AURA_EVERY + randf_range(-AURA_JIT, AURA_JIT))
	var alive := 0
	for c in e.get_children():
		if c.has_meta("lich_aura"):
			alive += 1
	if alive >= AURA_MAX:
		return
	var nm := _pick("crackle")
	if nm == "":
		return
	var vol := AURA_DB
	var br = e.get("lich")
	if br != null and is_instance_valid(br):
		var st = br.get("state")
		if st == "summon" or st == "laugh":
			vol += AURA_STILL_DB
	var p := AudioStreamPlayer3D.new()
	p.set_meta("lich_aura", true)
	p.stream = Sfx.sounds[nm]
	p.bus = Sfx.fx_bus()
	p.volume_db = vol
	p.max_distance = AURA_DIST
	p.unit_size = AURA_UNIT
	p.pitch_scale = randf_range(0.96, 1.04)
	p.position = Vector3.UP * LC.CHEST_Y
	e.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
