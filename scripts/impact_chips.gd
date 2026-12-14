extends MultiMeshInstance3D
## Rock and coal chips, grit and splinters knocked off by a round (the mine's impact dust,
## scripts/impact_dust.gd): little lit boxes in one MultiMesh, a ring of `cap` slots like the
## smoke's. Each flies, tumbles, falls, skips once on the floor (a height found by one ray
## per hit), lies there a moment and shrinks away. No physics bodies: cheap enough for the MG.

const STRIDE := 16                 # 12 transform + 4 colour

var cap := 0
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _size := PackedVector3Array()
var _axis := PackedVector3Array()
var _ang := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _age := PackedFloat32Array()   # (negative: not loose yet)
var _life := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _col := PackedColorArray()
var _alive := PackedByteArray()
var _state := PackedByteArray()    # 0 flying, 1 skipped once, 2 lying
var _bas: Array[Basis] = []
var _next := 0
var _n_alive := 0
var _buf := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()    # cosmetic only (never the game's shared randomness)
var spawned := 0
var cpu_us := 0

static var _mat: StandardMaterial3D
static var _mesh: BoxMesh


func _init(n: int = 240) -> void:
	name = "ImpactChips"
	_rng.seed = 0xC41F
	cap = n
	_pos.resize(cap)
	_vel.resize(cap)
	_size.resize(cap)
	_axis.resize(cap)
	_ang.resize(cap)
	_spin.resize(cap)
	_age.resize(cap)
	_life.resize(cap)
	_floor.resize(cap)
	_col.resize(cap)
	_alive.resize(cap)
	_alive.fill(0)
	_state.resize(cap)
	_bas.resize(cap)
	_buf.resize(cap * STRIDE)
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3.ONE
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.85
		_mat.metallic_specular = 0.4          # a fresh coal face glints in the beam
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ZERO, Vector3.ONE)
	visible = false
	top_level = true


func alive_count() -> int:
	return _n_alive


func clear() -> void:
	_alive.fill(0)
	_n_alive = 0
	multimesh.visible_instance_count = 0
	visible = false


func chip(pos: Vector3, vel: Vector3, size: Vector3, life: float, col: Color, floor_y: float, delay: float = 0.0) -> void:
	var i := _next
	_next = (_next + 1) % cap
	if _alive[i] == 0:
		_n_alive += 1
	spawned += 1
	_pos[i] = pos
	_vel[i] = vel
	_size[i] = size
	var ax := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	_axis[i] = ax.normalized() if ax.length() > 0.05 else Vector3.UP
	_ang[i] = _rng.randf() * TAU
	_spin[i] = _rng.randf_range(-18.0, 18.0)
	_age[i] = -delay
	_life[i] = life
	_floor[i] = floor_y
	_col[i] = col
	_state[i] = 0
	_bas[i] = Basis(_axis[i], _ang[i])
	_alive[i] = 1
	visible = true


func _process(delta: float) -> void:
	if _n_alive == 0:
		return
	var t0 := Time.get_ticks_usec()
	var k := 0
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var drag := exp(-0.8 * delta)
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
			continue
		var p := _pos[i]
		var sz := _size[i]
		if _state[i] < 2:
			var v := _vel[i] * drag + Vector3(0, -9.8 * delta, 0)
			p += v * delta
			_ang[i] += _spin[i] * delta
			var fy := _floor[i] + sz.y * 0.5
			if p.y <= fy:
				p.y = fy
				if _state[i] == 0 and v.y < -1.2:
					v = Vector3(v.x * 0.35, -v.y * 0.25, v.z * 0.35)    # one skip off the floor
					_spin[i] *= 0.4
					_state[i] = 1
				else:
					v = Vector3.ZERO
					_state[i] = 2
			_vel[i] = v
			_pos[i] = p
			_bas[i] = Basis(_axis[i], _ang[i])
		var sh := clampf((life - age) / 0.4, 0.0, 1.0)     # shrinks away at the end
		var b := _bas[i]
		var bx := b.x * (sz.x * sh)
		var by := b.y * (sz.y * sh)
		var bz := b.z * (sz.z * sh)
		lo = lo.min(p)
		hi = hi.max(p)
		var o := k * STRIDE
		_buf[o] = bx.x
		_buf[o + 1] = by.x
		_buf[o + 2] = bz.x
		_buf[o + 3] = p.x
		_buf[o + 4] = bx.y
		_buf[o + 5] = by.y
		_buf[o + 6] = bz.y
		_buf[o + 7] = p.y
		_buf[o + 8] = bx.z
		_buf[o + 9] = by.z
		_buf[o + 10] = bz.z
		_buf[o + 11] = p.z
		var c := _col[i]
		_buf[o + 12] = c.r
		_buf[o + 13] = c.g
		_buf[o + 14] = c.b
		_buf[o + 15] = 1.0
		k += 1
	multimesh.buffer = _buf
	multimesh.visible_instance_count = k
	if k > 0:
		custom_aabb = AABB(lo - Vector3.ONE * 0.1, hi - lo + Vector3.ONE * 0.2)
	if _n_alive == 0:
		visible = false
	cpu_us += Time.get_ticks_usec() - t0
