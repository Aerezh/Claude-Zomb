extends MultiMeshInstance3D
## Bullet-impact smoke: every puff in the level is one instance of one MultiMesh
## (one draw call however many are alive), a fixed ring of CAP slots. A new puff
## past the cap takes the oldest's slot, so sustained fire (the mounted MG, three
## sentries, a full-auto rifle) never grows it. Puffs rise and drift a little off the
## surface, swell and fade over LIFE seconds. Made by Fx.impact_smoke (fx.gd), which
## picks the size from the gun's calibre and the tint from the surface.

const CAP := 160
const STRIDE := 20                 # floats per instance: 12 transform + 4 colour + 4 custom
const CULL_M := 60.0               # no puff spawned farther than this from the camera

var _base := PackedVector3Array()  # where it started (on the surface, just off it)
var _off := PackedVector3Array()   # how far it has drifted
var _vel := PackedVector3Array()
var _nrm := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _s0 := PackedFloat32Array()
var _s1 := PackedFloat32Array()
var _peak := PackedFloat32Array()
var _rot := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _seed := PackedFloat32Array()
var _col := PackedColorArray()
var _alive := PackedByteArray()
var _next := 0
var _n_alive := 0
var _buf := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()    # cosmetic only (never the game's shared randomness)
var spawned := 0                           # (counters for the stress test)
var recycled := 0
var peak_alive := 0
var cpu_us := 0                            # time spent in _process, summed (the stress test reads it)

static var _mat: ShaderMaterial


func _init() -> void:
	name = "ImpactSmoke"
	_rng.seed = 0x5A0E
	# (packed arrays are values: each resized by name, not through a loop variable)
	_base.resize(CAP)
	_off.resize(CAP)
	_vel.resize(CAP)
	_nrm.resize(CAP)
	_age.resize(CAP)
	_life.resize(CAP)
	_s0.resize(CAP)
	_s1.resize(CAP)
	_peak.resize(CAP)
	_rot.resize(CAP)
	_spin.resize(CAP)
	_seed.resize(CAP)
	_col.resize(CAP)
	_alive.resize(CAP)
	_alive.fill(0)
	_buf.resize(CAP * STRIDE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	multimesh = mm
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


## One puff: `size` is its full-grown width in metres, `col` its tint (a = peak opacity).
func puff(pos: Vector3, normal: Vector3, size: float, life: float, col: Color, speed: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and cam.global_position.distance_squared_to(pos) > CULL_M * CULL_M:
		return
	var i := _next
	_next = (_next + 1) % CAP
	if _alive[i] == 1:
		recycled += 1
	else:
		_n_alive += 1
	spawned += 1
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
	var damp := exp(-3.2 * delta)
	for i in CAP:
		if _alive[i] == 0:
			continue
		var age := _age[i] + delta
		var life := _life[i]
		if age >= life:
			_alive[i] = 0
			_n_alive -= 1
			continue
		_age[i] = age
		var v := _vel[i] * damp + Vector3(0, 0.45 * delta, 0)    # slows off the surface, then lifts
		_vel[i] = v
		_off[i] += v * delta
		var t := age / life
		var grow := 1.0 - pow(1.0 - t, 3.2)
		var s := lerpf(_s0[i], _s1[i], grow)
		var a: float
		if t < 0.07:
			a = t / 0.07
		else:
			a = pow(1.0 - (t - 0.07) / 0.93, 1.25)
		# the centre stays half a puff off the surface as it swells: no hard line where it meets the wall
		var c := _base[i] + _off[i] + _nrm[i] * s * 0.42
		lo = lo.min(c - Vector3.ONE * s)
		hi = hi.max(c + Vector3.ONE * s)
		var o := k * STRIDE
		_buf[o] = s
		_buf[o + 1] = 0.0
		_buf[o + 2] = 0.0
		_buf[o + 3] = c.x
		_buf[o + 4] = 0.0
		_buf[o + 5] = s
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
		_buf[o + 19] = 0.0
		k += 1
	multimesh.buffer = _buf
	multimesh.visible_instance_count = k
	if k > 0:
		# bounds round just the live puffs: the lights that light them are the ones near them
		# (an object takes only its first few lights: a level-wide box got arbitrary far-off ones)
		custom_aabb = AABB(lo, hi - lo)
	if k == 0:
		visible = false
	cpu_us += Time.get_ticks_usec() - t0
