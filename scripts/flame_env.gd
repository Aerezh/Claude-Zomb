extends RefCounted
## THE BRAZIER's ferocity: how loud its sounds are, moment by moment. The sound
## generator (audio/flamer.py) measures its mastered files and writes
## audio/flamer/flamer_env.json: for each flamer sound one value 0..1 per 20 ms (a 50 ms
## K-weighted level, -45 dB -> 0 .. -5 dB -> 1; the format is in the flamer spec, section
## 14). The jet reads flamer_ignite, flamer_loop and flamer_stop (the slap: the burnout
## after a release follows its short envelope, never flamer_rumble's, the low roar that
## runs on for 2.5 s with the meter). The rig and the avatars read the value at
## the playing sound's playback position every frame and drive the gun's shudder, the
## camera's tremble, the chamber's glow, the jet's length and width and the light from it,
## so every surge and crackle in the roar is seen. Until that file exists, a placeholder
## of the same shape (built here, seeded) stands in for it.

const PATH := "res://audio/flamer/flamer_env.json"
const HOP := 0.02

static var _env := {}          # name -> {"hop": float, "length": float, "values": PackedFloat32Array, "loop": bool}
static var _loaded := false
static var from_file := false


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_env.clear()
	from_file = false
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary and (j as Dictionary).get("sounds") is Dictionary:
				var hop := float(j.get("hop", HOP))
				for nm in j["sounds"]:
					var s = j["sounds"][nm]
					if not (s is Dictionary) or not (s.get("values") is Array):
						continue
					var vals := PackedFloat32Array()
					for v in s["values"]:
						vals.append(clampf(float(v), 0.0, 1.0))
					if vals.size() < 2:
						continue
					_env[nm] = {"hop": float(s.get("hop", hop)), "length": float(s.get("length", vals.size() * hop)),
						"values": vals, "loop": nm == "flamer_loop"}
				from_file = _env.has("flamer_ignite") and _env.has("flamer_loop")
	for nm in ["flamer_ignite", "flamer_loop", "flamer_stop"]:
		if not _env.has(nm):
			_env[nm] = _placeholder(nm)
	# each sound's own range (its 5th..95th percentile): norm() spreads it over 0..1
	for nm in _env:
		var sv: Array = Array(_env[nm]["values"])
		sv.sort()
		var p5 := float(sv[int(sv.size() * 0.05)])
		var p95 := float(sv[mini(int(sv.size() * 0.95), sv.size() - 1)])
		_env[nm]["p5"] = p5
		_env[nm]["p95"] = maxf(p95, p5 + 0.02)
	if OS.has_environment("GP_FLAME") or "--flamelog" in OS.get_cmdline_user_args():
		print("FLAME env %s" % ("from " + PATH if from_file else "placeholder (no %s yet)" % PATH))


## The level of sound `nm` at `t` seconds into it (0..1). The loop wraps; past the end of
## a one-shot it is 0.
static func value(nm: String, t: float) -> float:
	ensure()
	var e = _env.get(nm)
	if e == null:
		return 0.0
	var vals: PackedFloat32Array = e["values"]
	var hop: float = e["hop"]
	var n := vals.size()
	if e["loop"]:
		var len_s: float = e["length"]
		t = fposmod(t, maxf(len_s, hop))
	elif t < 0.0:
		return vals[0]
	var x := t / hop
	var i := int(floor(x))
	if i >= n - 1:
		return vals[0] if e["loop"] else (vals[n - 1] if i == n - 1 else 0.0)
	var u := x - float(i)
	return lerpf(vals[i], vals[i + 1], u)


## A level of sound `nm` spread over its own range: 0 at its 5th percentile, 1 at its 95th.
## The loop only moves between about 0.68 and 0.80: this is what makes its surges show.
static func norm(nm: String, v: float) -> float:
	ensure()
	var e = _env.get(nm)
	if e == null:
		return v
	return clampf((v - float(e["p5"])) / (float(e["p95"]) - float(e["p5"])), 0.0, 1.0)


static func length(nm: String) -> float:
	ensure()
	var e = _env.get(nm)
	return float(e["length"]) if e != null else 0.0


## The stand-in, shaped as the sounds are specified (spec 7.2): the ignite climbs from a
## valve clack through 3 s of building pressure (spark ticks quickening, the pump pulsing
## faster) to the whoomph at 3.000 s; the loop is a turbulent roar with surges and crackle
## (seamless over its 4 s); the stop (the slap) hits at full and is out by 0.4 s.
static func _placeholder(nm: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nm)
	var length_s: float = {"flamer_ignite": 3.36, "flamer_loop": 4.0, "flamer_stop": 0.59}[nm]
	var n := int(ceil(length_s / HOP)) + 1
	var vals := PackedFloat32Array()
	vals.resize(n)
	match nm:
		"flamer_ignite":
			var next_tick := 0.05
			var tick_v := 0.0
			for i in n:
				var t := i * HOP
				var u := clampf(t / 2.9, 0.0, 1.0)
				var v := 0.08 + 0.43 * pow(u, 1.3)
				v += 0.035 * sin(TAU * lerpf(4.0, 9.0, u) * t) * (0.4 + u)          # the pump's pulse
				if t >= next_tick and t < 2.95:
					next_tick = t + 1.0 / lerpf(3.0, 25.0, u * u)
					tick_v = 0.12 + 0.08 * u
				v += tick_v
				tick_v *= 0.3
				if t < 0.04:
					v = maxf(v, 0.55)                                                # the valve clack
				if t > 2.7 and t < 2.98:
					v += 0.17 * smoothstep(2.7, 2.98, t)                             # the in-drawn suck
				if t >= 2.98:
					v = 0.74 + 0.26 * exp(-maxf(t - 3.0, 0.0) / 0.12)               # the whoomph
					if t < 3.0:
						v = lerpf(0.68, 1.0, (t - 2.98) / 0.02)
				vals[i] = clampf(v + rng.randf_range(-0.015, 0.015), 0.0, 1.0)
		"flamer_loop":
			var ph := []
			for k in 6:
				ph.append(rng.randf() * TAU)
			var crack := 0.0
			for i in n:
				var t := fmod(i * HOP, length_s)
				var v := 0.75
				# swells at whole cycles per 4 s (2..12 Hz), so the loop's envelope wraps too
				var fs := [2.0, 3.25, 5.0, 7.25, 9.5, 12.0]
				var am := [0.05, 0.035, 0.03, 0.02, 0.015, 0.012]
				for k in 6:
					v += am[k] * sin(TAU * fs[k] * t + ph[k])
				if rng.randf() < 0.45:
					crack = maxf(crack, rng.randf_range(0.02, 0.07))
				v += crack
				crack *= 0.4
				vals[i] = clampf(v, 0.0, 1.0)
			vals[n - 1] = vals[0]
		"flamer_stop":
			for i in n:
				var t := i * HOP
				var v := 0.0
				if t < 0.06:
					v = 0.93                                                            # the gate slaps shut
				elif t < 0.34:
					v = lerpf(0.85, 0.09, (t - 0.06) / 0.28)                            # the cut jet collapses
				else:
					v = 0.09 * clampf(1.0 - (t - 0.34) / 0.06, 0.0, 1.0)                # the iron ring, under the floor
				vals[i] = clampf(v + rng.randf_range(-0.01, 0.01), 0.0, 1.0)
			vals[n - 1] = 0.0
	return {"hop": HOP, "length": length_s, "values": vals, "loop": nm == "flamer_loop"}
