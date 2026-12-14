extends MultiMeshInstance3D
## Bullet-impact smoke: every puff in the level is one instance of one MultiMesh
## (one draw call however many are alive), a fixed ring of `cap` slots. A new puff
## past the cap takes the oldest's slot, so sustained fire (the mounted MG, three
## sentries, a full-auto rifle) never grows it. Puffs rise and drift a little off the
## surface, swell and fade over LIFE seconds. Made by Fx.impact_smoke (fx.gd), which
## picks the size from the gun's calibre and the tint from the surface.
## The mine's dust (scripts/impact_dust.gd) is a second one of these, bigger, whose puffs
## also sink (heavy dust), linger (haze, a capped few that merge), stretch (dust sifting
## from the roof) and start late: `dust()` sets all of that per puff; `puff()` is the plain one.

const CAP := 160
const STRIDE := 20                 # floats per instance: 12 transform + 4 colour + 4 custom
const CULL_M := 60.0               # no puff spawned farther than this from the camera

var cap := CAP
var nrm_off := 0.42                # the centre rides this many puff-widths off the surface
var cov_max := 0.0                 # overdraw cap (0: none; the dust's): screens' worth of puffs drawn, see _process
var cov_last := 0.0                # (what the last frame drew, for the tests)
var haze_cap := 0                  # haze puffs alive at most (0: no limit; only the dust uses haze)
var _base := PackedVector3Array()  # where it started (on the surface, just off it)
var _off := PackedVector3Array()   # how far it has drifted
var _vel := PackedVector3Array()
var _nrm := PackedVector3Array()
var _age := PackedFloat32Array()   # (negative: not out yet)
var _life := PackedFloat32Array()
var _s0 := PackedFloat32Array()
var _s1 := PackedFloat32Array()
var _peak := PackedFloat32Array()
var _rot := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _seed := PackedFloat32Array()
var _lift := PackedFloat32Array()  # vertical acceleration (m/s2): + rises, - sags
var _damp := PackedFloat32Array()  # how fast it loses its launch speed (1/s)
var _att := PackedFloat32Array()   # fade-in, as a fraction of its life
var _gexp := PackedFloat32Array()  # how front-loaded its swelling is (high: bursts out then holds)
var _sy := PackedFloat32Array()    # height / width
var _glit := PackedFloat32Array()  # coal glitter (shader)
var _floor := PackedFloat32Array() # it never sinks below this
var _kind := PackedByteArray()     # 0 a puff, 1 haze
var _hold := PackedByteArray()     # 1: holds its opacity, then fades late (the haze), not the steady fade
var _col := PackedColorArray()
var _alive := PackedByteArray()
var _next := 0
var _n_alive := 0
var _n_haze := 0
var _buf := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()    # cosmetic only (never the game's shared randomness)
var spawned := 0                           # (counters for the stress test)
var recycled := 0
var peak_alive := 0
var haze_merged := 0
var cpu_us := 0                            # time spent in _process, summed (the stress test reads it)

static var _mat: ShaderMaterial
static var _dust_mat: ShaderMaterial


func _init(n: int = CAP, hz: int = 0, dust_look: bool = false) -> void:
	name = "ImpactSmoke"
	cap = n
	haze_cap = hz
	_rng.seed = 0x5A0E
	# (packed arrays are values: each resized by name, not through a loop variable)
	_base.resize(cap)
	_off.resize(cap)
	_vel.resize(cap)
	_nrm.resize(cap)
	_age.resize(cap)
	_life.resize(cap)
	_s0.resize(cap)
	_s1.resize(cap)
	_peak.resize(cap)
	_rot.resize(cap)
	_spin.resize(cap)
	_seed.resize(cap)
	_lift.resize(cap)
	_damp.resize(cap)
	_att.resize(cap)
	_gexp.resize(cap)
	_sy.resize(cap)
	_glit.resize(cap)
	_floor.resize(cap)
	_kind.resize(cap)
	_kind.fill(0)
	_hold.resize(cap)
	_hold.fill(0)
	_col.resize(cap)
	_alive.resize(cap)
	_alive.fill(0)
	_buf.resize(cap * STRIDE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = cap
	mm.visible_instance_count = 0
	multimesh = mm
	if dust_look:
		# the mine's dust: its own shader (stretch, glitter, softer and lumpier, fades near the lens, never glares)
		if _dust_mat == null:
			_dust_mat = ShaderMaterial.new()
			_dust_mat.shader = load("res://shaders/impact_dust.gdshader")
		material_override = _dust_mat
	else:
		if _mat == null:
			_mat = ShaderMaterial.new()
			_mat.shader = load("res://shaders/impact_smoke.gdshader")
		material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ZERO, Vector3.ONE)      # (set round the live puffs every frame)
	visible = false
	top_level = true


func alive_count() -> int:
	return _n_alive


func haze_count() -> int:
	return _n_haze


## Every puff gone at once (tests).
func clear() -> void:
	_alive.fill(0)
	_n_alive = 0
	_n_haze = 0
	multimesh.visible_instance_count = 0
	visible = false


func _slot() -> int:
	var i := _next
	_next = (_next + 1) % cap
	if _alive[i] == 1:
		recycled += 1
		if _kind[i] == 1:
			_n_haze -= 1
	else:
		_n_alive += 1
	spawned += 1
	return i


## One puff: `size` is its full-grown width in metres, `col` its tint (a = peak opacity).
func puff(pos: Vector3, normal: Vector3, size: float, life: float, col: Color, speed: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and cam.global_position.distance_squared_to(pos) > CULL_M * CULL_M:
		return
	var i := _slot()
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var side2 := n.cross(side)
	var jit := (side * _rng.randf_range(-1, 1) + side2 * _rng.randf_range(-1, 1)) * size * 0.12
	_base[i] = pos + jit
	_off[i] = Vector3.ZERO
	_nrm[i] = n
	_vel[i] = n * speed * _rng.randf_range(0.6, 1.1) + (side * _rng.randf_range(-1, 1) + side2 * _rng.randf_range(-1, 1)) * speed * 0.25 + Vector3.UP * 0.1
	_age[i] = 0.0
	_life[i] = life * _rng.randf_range(0.85, 1.15)
	_s0[i] = size * 0.45
	_s1[i] = size * _rng.randf_range(0.85, 1.15)
	_peak[i] = col.a
	_rot[i] = _rng.randf() * TAU
	_spin[i] = _rng.randf_range(-0.8, 0.8)
	_seed[i] = _rng.randf()
	_lift[i] = 0.45
	_damp[i] = 3.2
	_att[i] = 0.07
	_gexp[i] = 3.2
	_sy[i] = 1.0
	_glit[i] = 0.0
	_floor[i] = -INF
	_kind[i] = 0
	_hold[i] = 0
	_col[i] = Color(col.r, col.g, col.b, 1.0)
	_alive[i] = 1
	peak_alive = maxi(peak_alive, _n_alive)
	visible = true


## One dust puff, every knob given (impact_dust.gd): starts at `pos` (its centre rides
## `nrm` * half its size off the surface) moving at `vel`, swells from s0 to s1 metres wide
## (`sy` times as tall), `col` its tint and peak opacity. `p` holds the rest: lift, damp,
## att, gexp, glit, floor, delay, spin. Haze (`haze` true) is capped: past haze_cap
## a new haze tops up the nearest one within reach instead (or takes the oldest's place).
func dust(pos: Vector3, nrm: Vector3, vel: Vector3, s0: float, s1: float, life: float, col: Color, p: Dictionary, haze: bool = false) -> void:
	if haze and haze_cap > 0 and _n_haze >= haze_cap:
		var best := -1
		var bd := 1e9
		var oldest := -1
		var ot := -1.0
		for j in cap:
			if _alive[j] == 0 or _kind[j] != 1:
				continue
			var d := (_base[j] + _off[j]).distance_squared_to(pos)
			if d < bd:
				bd = d
				best = j
			var tt := _age[j] / _life[j]
			if tt > ot:
				ot = tt
				oldest = j
		var reach := maxf(s1 * 0.6, 1.2)
		if best >= 0 and bd < reach * reach:
			# thicken the haze already hanging there: it lives on, a little bigger and denser
			_age[best] = minf(_age[best], _life[best] * 0.2)
			_life[best] = maxf(_life[best], life)
			_s1[best] = minf(maxf(_s1[best], s1) * 1.08, s1 * 1.5)
			_peak[best] = minf(maxf(_peak[best], col.a) + col.a * 0.25, col.a * 1.6)
			haze_merged += 1
			return
		if oldest >= 0:
			_alive[oldest] = 0
			_n_alive -= 1
			_n_haze -= 1
	var i := _slot()
	_base[i] = pos
	_off[i] = Vector3.ZERO
	_nrm[i] = nrm
	_vel[i] = vel
	_age[i] = -float(p.get("delay", 0.0))
	_life[i] = life
	_s0[i] = s0
	_s1[i] = s1
	_peak[i] = col.a
	_rot[i] = _rng.randf() * TAU
	_spin[i] = float(p.get("spin", _rng.randf_range(-0.6, 0.6)))
	_seed[i] = _rng.randf()
	_lift[i] = float(p.get("lift", 0.3))
	_damp[i] = float(p.get("damp", 3.2))
	_att[i] = float(p.get("att", 0.07))
	_gexp[i] = float(p.get("gexp", 3.2))
	_sy[i] = float(p.get("sy", 1.0))
	_glit[i] = float(p.get("glit", 0.0))
	_floor[i] = float(p.get("floor", -INF))
	_kind[i] = 1 if haze else 0
	_hold[i] = 1 if float(p.get("hold", 0.0)) > 0.0 else 0
	if haze:
		_n_haze += 1
	_col[i] = Color(col.r, col.g, col.b, 1.0)
	_alive[i] = 1
	peak_alive = maxi(peak_alive, _n_alive)
	visible = true


func _process(delta: float) -> void:
	if _n_alive == 0:
		return
	var t0 := Time.get_ticks_usec()
	var k := 0
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	# the overdraw cap: each drawn puff adds its rough share of the screen ((width / distance)^2);
	# past cov_max screens the thinning puffs are not drawn this frame, and past 1.5x that the haze too
	var capped := cov_max > 0.0
	var cov := 0.0
	var cam_p := Vector3.ZERO
	var cam_f := Vector3.FORWARD
	if capped:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			cam_p = cam.global_position
			cam_f = -cam.global_transform.basis.z
		else:
			capped = false
	for i in cap:
		if _alive[i] == 0:
			continue
		var age := _age[i] + delta
		_age[i] = age
		if age < 0.0:
			continue
		var life := _life[i]
		if age >= life:
			_alive[i] = 0
			_n_alive -= 1
			if _kind[i] == 1:
				_n_haze -= 1
			continue
		var v := _vel[i] * exp(-_damp[i] * delta) + Vector3(0, _lift[i] * delta, 0)    # slows off the surface, then lifts (or sags)
		_vel[i] = v
		_off[i] += v * delta
		var t := age / life
		var grow := 1.0 - pow(1.0 - t, _gexp[i])
		var s := lerpf(_s0[i], _s1[i], grow)
		var att := _att[i]
		var a: float
		if t < att:
			a = t / att
		elif _hold[i] == 1:
			var x := (t - att) / (1.0 - att)
			a = 1.0 - x * x * (0.35 + 0.65 * x)             # hangs, then thins out over the last third
		else:
			a = pow(1.0 - (t - att) / (1.0 - att), 1.25)
		var sy := s * _sy[i]
		# the centre stays half a puff off the surface as it swells: no hard line where it meets the wall
		var c := _base[i] + _off[i] + _nrm[i] * s * nrm_off
		var fl := _floor[i] + sy * 0.3
		if c.y < fl:
			c.y = fl
			if v.y < 0.0:
				_vel[i] = Vector3(v.x * 1.02, 0.0, v.z * 1.02)     # heavy dust reaching the floor spreads out along it
		if capped:
			var aa := _peak[i] * a
			if aa < 0.05:
				continue                                  # all but gone: drawing it would be all discards
			var dep := (c - cam_p).dot(cam_f)
			if dep < -s:
				continue                                  # wholly behind the lens
			var share := (s * sy) / maxf(dep * dep, 0.36) * 0.25
			if cov > cov_max and ((_kind[i] == 0 and aa < 0.4) or cov > cov_max * 1.5):
				continue
			cov += share
		lo = lo.min(c - Vector3(s, sy, s))
		hi = hi.max(c + Vector3(s, sy, s))
		var o := k * STRIDE
		_buf[o] = s
		_buf[o + 1] = 0.0
		_buf[o + 2] = 0.0
		_buf[o + 3] = c.x
		_buf[o + 4] = 0.0
		_buf[o + 5] = sy
		_buf[o + 6] = 0.0
		_buf[o + 7] = c.y
		_buf[o + 8] = 0.0
		_buf[o + 9] = 0.0
		_buf[o + 10] = s
		_buf[o + 11] = c.z
		var col := _col[i]
		_buf[o + 12] = col.r
		_buf[o + 13] = col.g
		_buf[o + 14] = col.b
		_buf[o + 15] = _peak[i] * a
		_buf[o + 16] = _rot[i] + _spin[i] * age
		_buf[o + 17] = _seed[i]
		_buf[o + 18] = t
		_buf[o + 19] = _glit[i]
		k += 1
	multimesh.buffer = _buf
	multimesh.visible_instance_count = k
	if k > 0:
		# bounds round just the live puffs: the lights that light them are the ones near them
		# (an object takes only its first few lights: a level-wide box got arbitrary far-off ones)
		custom_aabb = AABB(lo, hi - lo)
	cov_last = cov
	if _n_alive == 0:
		visible = false
	cpu_us += Time.get_ticks_usec() - t0
