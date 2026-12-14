extends Node3D
## Impact dust: a map that declares a dust profile (`impact_dust()`, the mine's in
## scripts/maps/mine.gd) gets this in place of the plain impact smoke on the surfaces the
## profile names. A round into rock or coal there pulverises it: a burst of fine dust
## blasting off the face along the normal, a billowing cloud that spreads, heavier dust that
## sags and slides along the floor, a thin haze that hangs in the tunnel for seconds, chips
## and grit raining down, and on a heavy hit settled dust shaken loose from the roof or the
## timber over it. All of it follows the calibre (Fx.SMOKE_CAL) and the surface (the profile's
## colours). Fx.impact_smoke calls hit(); README "Impact smoke" has the numbers.
##
## The cost is bounded: the puffs are one MultiMesh (impact_smoke.gd, a ring of DUST_CAP, of
## which at most HAZE_CAP are haze: a new haze past that thickens the nearest one instead) and
## the chips another (impact_chips.gd, CHIP_CAP); under sustained fire (the pool filling) each
## hit makes fewer, every gun together shares a budget of RATE_MAX puffs a second, far hits
## (past FAR_M) skip the burst, chips and sift, and the sift has a cooldown. Two draw calls in
## all, whatever is alive.

const DUST_CAP := 200
const HAZE_CAP := 12
const CHIP_CAP := 240
const COV_MAX := 7.0              # overdraw cap, in screens' worth of puffs drawn (impact_smoke.gd)
const FAR_M := 18.0
const SIFT_COOLDOWN := 0.3
const RATE_MAX := 45.0            # sustained puffs a second across every gun firing (a budget: past it each hit makes fewer)
const TOK_MAX := 70.0             # ...saved up between bursts: a lone shot, even the BFR's or the elephant gun's eleven balls, fits in it
const DUST_LAYER := 1 << 16       # the puffs' render layer: your muzzle flashes skip it (shaders/impact_dust.gdshader)
const W := 1.9                    # billow width = calibre^1.1 * W + 0.25 metres, at most 3.4 (the plain smoke's is calibre^1.1)

var puffs                          # impact_smoke.gd
var chips                          # impact_chips.gd
var _rng := RandomNumberGenerator.new()    # cosmetic only
var _sift_t := -1.0
var sifts := 0
var _tok := TOK_MAX                # the puff budget left (refills at RATE_MAX a second)
var _rate_t := 0.0
var _clock := 0.0                  # game seconds (scaled time, so a recording paces it as play does)
var throttled := 0                 # (hits the rate budget thinned, for the tests)


func _init() -> void:
	name = "ImpactDust"
	_rng.seed = 0xD057
	puffs = preload("res://scripts/impact_smoke.gd").new(DUST_CAP, HAZE_CAP, true)
	puffs.name = "DustPuffs"
	puffs.nrm_off = 0.3
	puffs.cov_max = COV_MAX
	puffs.layers = DUST_LAYER
	add_child(puffs)
	chips = preload("res://scripts/impact_chips.gd").new(CHIP_CAP)
	add_child(chips)


func _process(delta: float) -> void:
	_clock += delta
	_flash()


## Your muzzle flash on the dust: the light itself skips the dust's layer (as a real light it lit
## each stacked puff in an extra additive pass: a burst of the MG into the rock went white), and
## the shader adds it back, once, from these.
func _flash() -> void:
	var mat := puffs.material_override as ShaderMaterial
	var pl = Game.player
	var best: Light3D = null
	if pl != null and is_instance_valid(pl):
		var cands: Array = []
		if pl.rig != null:
			cands.append(pl.rig.muzzle_light)
		if pl.mounted != null and is_instance_valid(pl.mounted) and "flash_light" in pl.mounted:
			cands.append(pl.mounted.flash_light)
		for l in cands:
			if l == null or not is_instance_valid(l):
				continue
			var lt := l as Light3D
			lt.light_cull_mask = lt.light_cull_mask & ~DUST_LAYER
			if lt.is_visible_in_tree() and lt.light_energy > 0.01 and (best == null or lt.light_energy > best.light_energy):
				best = lt
	if best == null:
		mat.set_shader_parameter("flash_col", Vector3.ZERO)
		return
	var c := best.light_color * best.light_energy
	mat.set_shader_parameter("flash_pos", best.global_position)
	mat.set_shader_parameter("flash_col", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("flash_range", (best as OmniLight3D).omni_range if best is OmniLight3D else 10.0)


func clear() -> void:
	puffs.clear()
	chips.clear()


## Stochastic rounding: 2.4 is 2 sixty per cent of the time and 3 the rest.
func _n(x: float) -> int:
	return int(floor(x + _rng.randf()))


func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func hit(pos: Vector3, normal: Vector3, cal: float, pellet: bool, prof: Dictionary, m: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var dist := cam.global_position.distance_to(pos) if cam != null else 0.0
	if dist > puffs.CULL_M:
		return
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var sa := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var sb := n.cross(sa)
	var amt := float(m.get("amount", 1.0))
	var glit := float(m.get("glint", 0.0))
	var S := minf(pow(cal, 1.1) * W + 0.25, 3.4)
	var far := dist > FAR_M
	# the budget: the pool filling up (sustained fire) or a pellet (one of nine or eleven) or far
	var busy := float(puffs.alive_count()) / float(puffs.cap)
	var q := 1.0 if busy < 0.3 else (0.5 if busy < 0.6 else 0.25)
	if pellet:
		q *= 0.4
	if far:
		q *= 0.5
	elif busy >= 0.3:
		q *= clampf(dist / 6.0, 0.4, 1.0)   # sustained fire at arm's length: the cloud is already all you see
	# the rate budget: the MG plus three sentries is about thirty hits a second; together they make
	# at most RATE_MAX puffs a second (after a saved-up TOK_MAX) however many guns are firing
	_tok = minf(_tok + (_clock - _rate_t) * RATE_MAX, TOK_MAX)
	_rate_t = _clock
	var est := ((0.0 if far else 2.0 + 3.0 * cal) + 2.5 + 2.5 * cal + 1.0 + 1.5 * cal) * amt * q + 1.0
	var mn := 1                    # every hit shows at least a burst and a billow puff... unless the budget's spent
	if est > _tok:
		q *= clampf(maxf(_tok, 0.0) / est, 0.0, 1.0)
		mn = 0
		throttled += 1
	var spawned0: int = puffs.spawned
	var fh := Game.raycast(pos + n * 0.15, pos + n * 0.15 + Vector3.DOWN * 6.0, Game.L_WORLD | Game.L_BUILD)
	var floor_y: float = (fh.position as Vector3).y if not fh.is_empty() else pos.y - 2.5
	var c_dust: Color = m["dust"]
	var c_burst: Color = m["burst"]
	var c_heavy: Color = m["heavy"]
	var al := float(m.get("alpha", 1.0))
	var base := pos + n * 0.03

	# 1. the burst: pulverised rock blasting off the face, fast, dense and pale, stopping short
	if not far:
		for k in maxi(_n((2.0 + 3.0 * cal) * amt * q), mn):
			var dir := (n + (sa * _r(-1, 1) + sb * _r(-1, 1)) * 0.55).normalized()
			var sp := _r(3.0, 6.5) * (0.6 + 0.4 * cal)
			var sz := S * _r(0.3, 0.48)
			puffs.dust(base, n, dir * sp, sz * 0.3, sz, _r(0.35, 0.7) * (0.8 + 0.3 * cal), Color(c_burst, 0.92 * al),
				{"lift": -0.2, "damp": 7.5, "att": 0.03, "gexp": 2.5, "glit": glit, "floor": floor_y})
	# 2. the billow: the cloud that rolls out and spreads
	for k in maxi(_n((2.5 + 2.5 * cal) * amt * q), mn):
		var v := n * _r(0.7, 1.2) * (0.6 + 0.7 * cal) + (sa * _r(-1, 1) + sb * _r(-1, 1)) * (0.35 + 0.3 * cal)
		puffs.dust(base + (sa * _r(-1, 1) + sb * _r(-1, 1)) * S * 0.25, n, v, S * 0.3, S * _r(0.6, 0.95),
			(1.5 + 0.8 * cal) * _r(0.85, 1.15), Color(c_dust, 0.8 * al),
			{"lift": 0.12, "damp": 2.6, "att": 0.06, "gexp": 2.6, "glit": glit * 0.6, "floor": floor_y})
	# 3. the heavy dust: sags out of the cloud, drifts down and slides along the floor
	for k in _n((1.0 + 1.5 * cal) * amt * q):
		var v := n * _r(0.5, 0.9) * (0.6 + 0.5 * cal) + (sa * _r(-1, 1) + sb * _r(-1, 1)) * 0.25 + Vector3.DOWN * 0.2
		puffs.dust(base, n, v, S * 0.3, S * _r(0.6, 0.9), (2.0 + 0.6 * cal) * _r(0.85, 1.15), Color(c_heavy, 0.62 * al),
			{"lift": -0.55, "damp": 2.0, "att": 0.08, "gexp": 2.2, "glit": glit * 0.5, "floor": floor_y})
	# 4. the haze: a thin veil that hangs in the tunnel for seconds (capped: past HAZE_CAP it thickens what's there;
	#    its centre rides half as far off the face as a puff's, so it hangs along the wall, not in your face)
	var hz := float(m.get("haze", 1.0))
	if hz > 0.0 and not (far and cal < 1.0):
		for k in (1 if cal < 1.0 or pellet else 2):
			if mn == 0 and _rng.randf() > q * 2.0:
				continue                 # past the budget the haze already hanging there will do
			var sz := clampf(S * _r(1.5, 2.0), 1.2, 4.6)
			var v := n * _r(0.25, 0.45) + (sa * _r(-1, 1) + sb * _r(-1, 1)) * 0.15
			puffs.dust(base + n * minf(S * 0.25, 0.6), n * 0.5, v, sz * 0.4, sz, clampf(4.2 + 1.6 * cal, 4.6, 6.8) * _r(0.92, 1.08),
				Color(c_dust.lerp(c_burst, 0.5), (0.34 + 0.07 * cal) * hz),
				{"lift": 0.03, "damp": 1.2, "att": 0.16, "gexp": 1.5, "glit": 0.0, "floor": floor_y, "hold": 1.0}, true)
	# 5. chips and grit: off the face, falling, skipping once on the floor (splinters off timber)
	if not far:
		var c_chip: Color = m["chip"]
		var splinter := bool(m.get("splinter", false))
		for k in _n((4.0 + 10.0 * cal) * amt * q):
			var dir := (n + (sa * _r(-1, 1) + sb * _r(-1, 1)) * 0.9 + Vector3.UP * 0.3).normalized()
			var sp := _r(1.5, 5.0) * (0.7 + 0.3 * cal)
			var s: float = _r(0.008, 0.016) if _rng.randf() < 0.6 else _r(0.02, 0.045) * (0.7 + 0.4 * cal)
			var size := Vector3(s * 0.4, s * 0.4, s * 2.6) if splinter else Vector3(s, s * _r(0.6, 1.0), s * _r(0.7, 1.2))
			chips.chip(pos + n * 0.02, dir * sp, size, _r(1.4, 2.6), c_chip * _r(0.8, 1.2), floor_y)
	# 6. the roof: a heavy hit shakes the settled dust off the rock and the timber overhead
	var sift := float(prof.get("sift", 0.0))
	var now := _clock
	if sift > 0.0 and not far and cal >= 0.85 and now - _sift_t > SIFT_COOLDOWN:
		var chance := clampf((cal - 0.75) * 0.9, 0.0, 0.9) * sift * (0.4 if pellet else 1.0)
		if _rng.randf() < chance:
			_roof_sift(pos + n * 0.25, cal, prof, floor_y)
			_sift_t = now
	_tok -= float(puffs.spawned - spawned0)


func _roof_sift(from: Vector3, cal: float, prof: Dictionary, floor_y: float) -> void:
	var rh := Game.raycast(from, from + Vector3.UP * 6.0, Game.L_WORLD | Game.L_BUILD)
	if rh.is_empty():
		return
	var roof: Vector3 = rh.position
	if roof.y - floor_y < 1.2:
		return
	sifts += 1
	var c_set: Color = prof.get("settled", Color(0.5, 0.47, 0.43))
	var rs := Fx.surface_of(rh.collider, roof, rh.normal)
	if prof.has(rs):
		c_set = c_set.lerp((prof[rs] as Dictionary)["dust"], 0.3)
	var c_grit: Color = prof.get("settled_grit", Color(0.3, 0.28, 0.26))
	var rad := 0.3 + 0.4 * cal
	for k in _n(2.0 + 1.2 * cal):
		var p := roof + Vector3(_r(-rad, rad), -0.05, _r(-rad, rad))
		var w := _r(0.35, 0.6) * (0.7 + 0.3 * cal)
		puffs.dust(p, Vector3.DOWN, Vector3(_r(-0.08, 0.08), -_r(0.3, 0.6), _r(-0.08, 0.08)), w * 0.35, w, _r(1.8, 2.8),
			Color(c_set, 0.5), {"lift": -0.25, "damp": 0.6, "att": 0.15, "gexp": 2.0, "sy": 2.4, "spin": 0.0,
			"delay": _r(0.05, 0.35), "floor": floor_y})
	for k in _n(6.0 + 6.0 * cal):
		var p := roof + Vector3(_r(-rad, rad), -0.03, _r(-rad, rad))
		var s := _r(0.006, 0.018)
		chips.chip(p, Vector3(_r(-0.2, 0.2), -_r(0.0, 0.5), _r(-0.2, 0.2)), Vector3(s, s, s), _r(1.2, 2.0), c_grit * _r(0.8, 1.2), floor_y, _r(0.05, 0.5))
