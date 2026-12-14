extends Node
## Particles, decals, tracers, flash lights, explosions, physical debris.

var _decals: Array = []
var _debris: Array = []
var _quad: QuadMesh
const MAX_DECALS := 90
const MAX_DEBRIS := 70
# made once and shared (every burst, tracer and glint used to build its own mesh and ramp)
var _pquads := {}           # Vector2(size, additive) -> the particles' QuadMesh
var _fade_ramp: Gradient    # the particles' fade to nothing
var _glint_quad: QuadMesh
var _glint_ramp: Gradient
var _unit_box: BoxMesh      # tracers: one 1 m box, scaled to each streak
# the one transient flash allowed to cast shadows (a shadowed light redraws every caster in its
# range; two blasts' worth at once, an RPG's flash and its mushroom cloud's, is the worst frame)
var _shadow_flash: WeakRef = null

# ---- bullet-impact smoke (scripts/impact_smoke.gd draws it; README "Impact smoke")
## Calibre scale of each gun's impact puff, by the gun's model / sound key (the same key the
## shot carries to co-op peers). 1.0 is a full-power rifle round; size, life and the number of
## puffs all follow it. Pellet guns make one (smaller) puff per pellet that lands.
const SMOKE_CAL := {
	"shotgun": 0.4,      # PUMP-12, 00 buck: nine small puffs
	"pistol": 0.55,      # P-17, 9 mm
	"sentry": 0.6,       # the sentry's light belt rounds
	"rifle": 0.75,       # AR-7, 5.56
	"m16": 0.75,         # M16A1, 5.56
	"ak": 0.9,           # AK-12, 7.62
	"elephant": 1.05,    # ELEPHANT GUN, .577: eleven heavy balls, a wall of dust
	"mg": 1.1,           # the mounted MG, full-power belt
	"revolver": 1.25,    # .357 magnum
	"finest": 2.0,       # THE FINEST (the BFR), .600 Nitro
}
const SMOKE_PELLET := {"shotgun": true, "elephant": true}
## Tint (rgb) and peak opacity (a) by surface.
const SMOKE_TINT := {
	"dirt": Color(0.40, 0.35, 0.29, 0.8),
	"rock": Color(0.37, 0.35, 0.32, 0.8),
	"concrete": Color(0.47, 0.45, 0.41, 0.78),
	"tile": Color(0.62, 0.60, 0.57, 0.72),     # tile, plaster, paint: pale (grey enough to read on white)
	"metal": Color(0.30, 0.30, 0.31, 0.62),    # dark, thin (the sparks are the show)
	"wood": Color(0.52, 0.41, 0.28, 0.75),     # splinter dust
	"sand": Color(0.58, 0.50, 0.37, 0.82),
	"snow": Color(0.86, 0.88, 0.92, 0.7),
	"coal": Color(0.15, 0.14, 0.13, 0.82),
}
## Surface by the level's default (what a hit on an untagged collider is taken to be).
const MAP_SURF := {"mine": "rock", "foundry": "concrete", "slaughterhouse": "tile"}
var _smoke: Node = null
var _dust: Node = null      # the map's impact dust (scripts/impact_dust.gd), where it declares a profile
var _dust_map: WeakRef = null
var _dust_prof := {}
var _no_dust := false       # GP_MINEDUST=0: the plain smoke everywhere (before/after renders)
var _tex_names := {}        # texture -> its Art.tex name (surfaces are read off materials)


func _ready() -> void:
	_quad = QuadMesh.new()
	_quad.size = Vector2(0.08, 0.08)
	_fade_ramp = Gradient.new()
	_fade_ramp.set_color(0, Color(1, 1, 1, 1))
	_fade_ramp.set_color(1, Color(1, 1, 1, 0))
	_glint_quad = QuadMesh.new()
	_glint_quad.size = Vector2(0.03, 0.03)
	_glint_quad.material = Art.particle_add_mat
	_glint_ramp = Gradient.new()
	_glint_ramp.set_color(0, Color(1, 1, 1, 1))
	_glint_ramp.add_point(0.3, Color(1, 1, 1, 0.2))
	_glint_ramp.add_point(0.5, Color(1, 1, 1, 1))           # a second twinkle
	_glint_ramp.set_color(_glint_ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE
	_no_dust = OS.get_environment("GP_MINEDUST") == "0"


func _particle_quad(size: float, additive: bool) -> QuadMesh:
	var key := Vector2(size, 1.0 if additive else 0.0)
	var q: QuadMesh = _pquads.get(key)
	if q == null:
		q = QuadMesh.new()
		q.size = Vector2(size, size)
		q.material = Art.particle_add_mat if additive else Art.particle_mat
		if _pquads.size() < 512:       # (the sizes in use are a few dozen; never grow without bound)
			_pquads[key] = q
	return q


func _root() -> Node3D:
	return Game.world


func particles(pos: Vector3, dir: Vector3, color: Color, amount: int, speed: float, spread_deg: float, life: float, size: float, gravity: float = -9.8, additive: bool = false) -> void:
	if _root() == null:
		return
	var p := CPUParticles3D.new()
	if OS.has_environment("GP_FXRED"):
		size = 0.35
		color = Color(4, 0, 0, 1)
	p.mesh = _particle_quad(size, additive)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # (see-through puffs cast none anyway: skip them in every shadow pass)
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3(0, 0, -1)
	p.spread = spread_deg
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = color
	p.color_ramp = _fade_ramp
	p.local_coords = false
	_root().add_child(p)
	p.global_position = pos
	if dir.length() > 0.01:
		var up := Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT
		p.look_at(pos + dir, up)
	p.emitting = true
	free_later(p, life + 0.3)
	if OS.has_environment("GP_FXLOG"):
		var pl = Game.player
		print("FXP pos=%s player=%s col=%s" % [str(pos.snapped(Vector3.ONE*0.01)), str(pl.global_position.snapped(Vector3.ONE*0.01)) if pl else "-", str(color)])
		if pl and pos.distance_to(pl.global_position) > 4.0:
			print_stack()


func impact(pos: Vector3, normal: Vector3, kind: String) -> void:
	match kind:
		"metal":
			particles(pos, normal, Color(2.0, 1.4, 0.6), 7, 6.0, 50.0, 0.25, 0.04, -9.8, true)
			flash_light(pos + normal * 0.1, Color(1.0, 0.7, 0.3), 1.2, 2.5, 0.05)
		"wood":
			particles(pos, normal, Color(0.35, 0.25, 0.15), 6, 3.5, 40.0, 0.5, 0.05)
		"sand":
			particles(pos, normal, Color(0.4, 0.35, 0.25), 8, 2.5, 50.0, 0.6, 0.07)
		_:
			particles(pos, normal, Color(0.3, 0.28, 0.24), 7, 3.0, 35.0, 0.55, 0.06)
			# (its old fixed-size dust puff is now impact_smoke's, sized by the calibre)


## Bullet-impact smoke at a surface hit: `gun` is a SMOKE_CAL key, `collider` what the
## round struck (its surface picks the tint; none on flesh). Cosmetic, this peer only:
## each peer makes its own from the shot it draws (weapon_rig.gd, avatar.gd, the sentry
## and the mounted MG).
func impact_smoke(pos: Vector3, normal: Vector3, collider: Object, gun: String) -> void:
	var cal: float = SMOKE_CAL.get(gun, 0.0)
	if cal <= 0.0 or _root() == null or OS.has_environment("GP_NOSMOKE"):
		return
	var surf := surface_of(collider, pos, normal)
	if surf == "":
		return
	var pellet := SMOKE_PELLET.has(gun)
	# a map with a dust profile (the mine) turns the surfaces it names into a real dust cloud
	var prof := dust_profile()
	if prof.has(surf):
		_dust_node().hit(pos, normal, cal, pellet, prof, prof[surf])
		return
	var col: Color = SMOKE_TINT.get(surf, SMOKE_TINT["dirt"])
	var sm := _smoke_node()
	var size := pow(cal, 1.1)       # full-grown width (m): a pistol's ~0.5, the BFR's ~2.1
	var life := clampf(0.7 + 0.55 * cal, 0.6, 2.0)
	var speed := 0.45 + 0.5 * cal
	var n := 1 if (pellet or cal < 0.6) else (2 if cal < 1.2 else 3)
	# sustained fire (the MG, the sentries, full-auto): impacts pile up on one spot, so under
	# pressure each hit makes one puff and they clear sooner (the pool's fill stays bounded)
	var busy: int = sm.alive_count()
	if busy > 40:
		n = 1
	if busy > 80:
		life *= 0.7
	for k in n:
		# the first puff is the full one; the others smaller, slower and later-fading round it
		var f := 1.0 if k == 0 else 0.75
		sm.puff(pos, normal, size * f, life * (1.0 if k == 0 else 1.15), col, speed * (1.0 if k == 0 else 0.6))


## A teammate's / the host sentry's shot as this peer draws it: only its end point comes
## over the wire, so the surface it struck is found here (a short ray along the shot).
## Ends in the air or on a zombie make none.
func peer_impact_smoke(from: Vector3, end: Vector3, gun: String, exclude: Array = []) -> void:
	if not SMOKE_CAL.has(gun) or from.distance_squared_to(end) < 0.01:
		return
	var d := (end - from).normalized()
	var hit := Game.raycast(end - d * 0.3, end + d * 0.3, Game.L_WORLD | Game.L_BUILD | Game.L_DEBRIS, exclude)
	if hit.is_empty() or (hit.position as Vector3).distance_to(end) > 0.2:
		return
	impact_smoke(hit.position, hit.normal, hit.collider, gun)


func _smoke_node() -> Node:
	if _smoke == null or not is_instance_valid(_smoke) or _smoke.get_parent() != _root():
		_smoke = preload("res://scripts/impact_smoke.gd").new()
		_root().add_child(_smoke)
	return _smoke


## The level's impact-dust profile ({} for none): the map's own impact_dust(), read once per map.
## Its keys are the surfaces (surface_of) that throw dust there instead of the plain smoke.
func dust_profile() -> Dictionary:
	if _no_dust or Game.main == null:
		return {}
	var map = Game.main.get("map")
	if map == null:
		return {}
	if _dust_map == null or _dust_map.get_ref() != map:
		_dust_map = weakref(map)
		_dust_prof = map.impact_dust() if map.has_method("impact_dust") else {}
	return _dust_prof


func _dust_node() -> Node:
	if _dust == null or not is_instance_valid(_dust) or _dust.get_parent() != _root():
		_dust = preload("res://scripts/impact_dust.gd").new()
		_root().add_child(_dust)
	return _dust


## The puffs alive / the pool (tests).
func smoke_stats() -> Dictionary:
	var d := {}
	if _dust != null and is_instance_valid(_dust):
		d = {"dust_alive": _dust.puffs.alive_count(), "dust_cap": _dust.puffs.cap, "haze": _dust.puffs.haze_count(), "haze_merged": _dust.puffs.haze_merged,
			"dust_spawned": _dust.puffs.spawned, "dust_recycled": _dust.puffs.recycled, "dust_peak": _dust.puffs.peak_alive, "chips": _dust.chips.alive_count(),
			"sifts": _dust.sifts, "throttled": _dust.throttled, "cov": snappedf(_dust.puffs.cov_last, 0.01), "dust_cpu_ms": (_dust.puffs.cpu_us + _dust.chips.cpu_us) / 1000.0}
	if _smoke == null or not is_instance_valid(_smoke):
		d.merge({"alive": 0, "cap": 0, "spawned": 0, "recycled": 0, "peak": 0})
		return d
	d.merge({"alive": _smoke.alive_count(), "cap": _smoke.cap, "spawned": _smoke.spawned, "recycled": _smoke.recycled, "peak": _smoke.peak_alive, "cpu_ms": _smoke.cpu_us / 1000.0})
	return d


## What a round hit is made of, for its smoke: "" for flesh (no smoke), else a SMOKE_TINT
## key. A collider may say so itself (meta "surf"; map.gd's optimise tags every static body
## from its own mesh's material before the meshes are merged), structures by their mat_kind,
## a floor by the map's surface_at where it has one, else the level's default.
func surface_of(c: Object, pos: Vector3, normal: Vector3) -> String:
	if c == null or not is_instance_valid(c):
		return ""
	if c.is_in_group("enemy") or c.is_in_group("gore") or c.is_in_group("player") or c.is_in_group("avatar"):
		return ""
	if c.has_meta("pig") or c.has_meta("pigs") or c.has_meta("pig_pile"):
		return ""
	# a thing's own material wins (a sandbag or wood barricade, a crate, a steel table); the map's
	# floor plan (surface_at: tile, concrete, grate) only refines a floor-like body it was shot on
	if c.is_in_group("buildable"):
		return String(c.get("mat_kind"))
	var own := String(c.get_meta("surf")) if c.has_meta("surf") else ""
	var map = Game.main.get("map") if Game.main != null else null
	if normal.y > 0.6 and map != null and map.has_method("surface_at") and own in ["", "tile", "concrete", "dirt", "plaster"]:
		var fs: String = map.surface_at(pos)
		return "metal" if fs == "grate" else fs
	if own != "":
		return own
	var s := ""
	if c is Node:
		for ch in (c as Node).get_children():
			if ch is GeometryInstance3D:
				s = material_surface((ch as GeometryInstance3D).material_override)
				if s == "" and ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null and (ch as MeshInstance3D).mesh.get_surface_count() > 0:
					s = material_surface((ch as MeshInstance3D).mesh.surface_get_material(0))
				if s != "":
					break
	if s == "" and c is RigidBody3D:
		s = "metal"          # loose scrap, casings, drums
	if s == "":
		s = MAP_SURF.get(Game.map_id, "dirt")
	c.set_meta("surf", s)
	return s


## Every static body under `root` takes its surface from its own mesh's material (meta
## "surf"), while the meshes are still its children (map.gd optimise merges them away).
func tag_surfaces(root: Node) -> void:
	if root == null:
		return
	for sb in root.find_children("*", "StaticBody3D", true, false):
		if sb.has_meta("surf"):
			continue
		for ch in sb.get_children():
			if ch is GeometryInstance3D:
				var s := material_surface((ch as GeometryInstance3D).material_override)
				if s != "":
					sb.set_meta("surf", s)
					break


## A material's surface for impact smoke, from its texture's name in Art.tex ("" unknown).
func material_surface(m: Material) -> String:
	if m == null:
		return ""
	var t: Texture2D = null
	if m is ShaderMaterial:
		var v = (m as ShaderMaterial).get_shader_parameter("albedo_tex")
		if v is Texture2D:
			t = v
	elif m is BaseMaterial3D:
		t = (m as BaseMaterial3D).albedo_texture
	if t == null:
		return ""
	if not _tex_names.has(t):
		_tex_names.clear()
		for k in Art.tex:
			if Art.tex[k] is Texture2D:
				_tex_names[Art.tex[k]] = String(k)
	return tname_surface(String(_tex_names.get(t, "")))


static func tname_surface(t: String) -> String:
	if t == "":
		return ""
	for w in ["metal", "steel", "galv", "rust", "grat", "chrome", "blued", "parkerized", "stainless", "iron", "pipe", "sheet", "tin"]:
		if t.contains(w):
			return "metal"
	for w in ["wood", "bark", "plank", "timber", "shavings", "pallet"]:
		if t.contains(w):
			return "wood"
	for w in ["tile", "white", "plaster", "ceiling", "paper", "enamel", "paint", "office"]:
		if t.contains(w):
			return "tile"
	for w in ["snow", "frost", "ice"]:
		if t.contains(w):
			return "snow"
	if t.contains("sand"):
		return "sand"
	if t.contains("coal"):
		return "coal"
	for w in ["rock", "stone", "cave", "seam"]:
		if t.contains(w):
			return "rock"
	for w in ["concrete", "brick", "cement", "asphalt"]:
		if t.contains(w):
			return "concrete"
	if t.contains("dirt") or t.contains("mud") or t.contains("soil") or t.contains("needles") or t.contains("leaf"):
		return "dirt"
	return ""


func blood(pos: Vector3, dir: Vector3, amount: int = 8) -> void:
	var t0 := Time.get_ticks_usec()
	_blood_inner(pos, dir, amount)
	if Game.hitch_on:
		Game.pa("fx_blood", Time.get_ticks_usec() - t0)


func _blood_inner(pos: Vector3, dir: Vector3, amount: int = 8) -> void:
	particles(pos, -dir + Vector3.UP * 0.2, Color(0.45, 0.02, 0.02), amount, 3.0, 35.0, 0.6, 0.06)
	particles(pos, dir, Color(0.4, 0.02, 0.02), amount, 4.0, 25.0, 0.7, 0.07)
	# splatter on whatever is behind / below
	var hit := Game.raycast(pos, pos + (dir + Vector3.DOWN * 0.6).normalized() * 3.5, Game.L_WORLD | Game.L_BUILD)
	if not hit.is_empty():
		decal(hit.position, hit.normal, "blood", randf_range(0.6, 1.3))


func decal(pos: Vector3, normal: Vector3, tname: String, size: float) -> void:
	var t0 := Time.get_ticks_usec()
	_decal_inner(pos, normal, tname, size)
	if Game.hitch_on:
		Game.pa("fx_decal", Time.get_ticks_usec() - t0)


func _decal_inner(pos: Vector3, normal: Vector3, tname: String, size: float) -> void:
	if _root() == null:
		return
	var d := Decal.new()
	d.texture_albedo = Art.tex[tname]
	d.size = Vector3(size, 0.25, size)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.cull_mask = 1
	# gone once it is under about 1.5 px across (a bullet hole past ~30 m): no cost in the clusters out there
	d.distance_fade_enabled = true
	d.distance_fade_begin = maxf(size * 300.0, 20.0)
	d.distance_fade_length = d.distance_fade_begin * 0.25
	_root().add_child(d)
	var y := normal.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, randf() * TAU), pos)
	_decals.append(d)
	if _decals.size() > MAX_DECALS:
		var old = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Diamond rounds: a trail of white glints scattered along the bullet's path,
## twinkling out over a moment.
func glitter(from: Vector3, to: Vector3, per_m: float = 3.0) -> void:
	if _root() == null or from.distance_to(to) < 0.5:
		return
	var p := CPUParticles3D.new()
	p.mesh = _glint_quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := clampi(int(from.distance_to(to) * per_m), 4, 90)
	var pts := PackedVector3Array()
	for i in n:
		pts.append(from.lerp(to, randf()) - from + Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), randf_range(-0.04, 0.04)))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = pts
	p.amount = n
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.85
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0, -0.4, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	p.color = Color(2.2, 2.3, 2.5)
	p.color_ramp = _glint_ramp
	p.local_coords = false
	_root().add_child(p)
	p.global_position = from
	p.emitting = true
	free_later(p, 0.8)


func tracer(from: Vector3, to: Vector3, width: float = 0.015, material: Material = null) -> void:
	if _root() == null or from.distance_to(to) < 0.5:
		return
	var m := MeshInstance3D.new()
	var length_m := from.distance_to(to)
	m.mesh = _unit_box
	m.material_override = material if material else Art.tracer_mat
	if OS.has_environment("GP_FXLOG") and material is StandardMaterial3D:
		print("TRACER col=%s w=%.3f" % [str((material as StandardMaterial3D).albedo_color), width])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root().add_child(m)
	m.global_position = (from + to) * 0.5
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
	m.look_at(to, up)
	m.scale = Vector3(width, width, length_m)
	free_later(m, 0.035)


func flash_light(pos: Vector3, color: Color, energy: float, range_m: float, dur: float, shadows: bool = false) -> void:
	if _root() == null:
		return
	if shadows and shadow_flash_busy():
		shadows = false     # one shadowed flash at a time: this one still lights the room, just casts no shadows
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = shadows
	if shadows:
		_shadow_flash = weakref(l)
	l.light_volumetric_fog_energy = 2.0
	_root().add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## Is the one shadowed transient flash still lit? (Then the next one casts no shadows.)
func shadow_flash_busy() -> bool:
	var l: Light3D = _shadow_flash.get_ref() if _shadow_flash != null else null
	return l != null and l.shadow_enabled and l.is_visible_in_tree() and not l.is_queued_for_deletion()


## A light that flashes on its own (an RPG's mushroom cloud) takes the shadowed flash's place.
func claim_shadow_flash(l: Light3D) -> void:
	if l != null and l.shadow_enabled:
		_shadow_flash = weakref(l)


func shake(amount: float, pos: Vector3 = Vector3.INF) -> void:
	if Game.player == null:
		return
	var a := amount
	if pos != Vector3.INF:
		a *= clampf(1.0 - Game.player.global_position.distance_to(pos) / 25.0, 0.0, 1.0)
	Game.player.add_shake(a)


func debris(mesh: Mesh, material: Material, xform: Transform3D, size: Vector3, vel: Vector3, angvel: Vector3, life: float = 8.0, mass: float = 1.0, layer: int = Game.L_SMALL) -> RigidBody3D:
	var t0 := Time.get_ticks_usec()
	var r := _debris_inner(mesh, material, xform, size, vel, angvel, life, mass, layer)
	if Game.hitch_on:
		Game.pa("fx_debris", Time.get_ticks_usec() - t0)
	return r


func _debris_inner(mesh: Mesh, material: Material, xform: Transform3D, size: Vector3, vel: Vector3, angvel: Vector3, life: float = 8.0, mass: float = 1.0, layer: int = Game.L_SMALL) -> RigidBody3D:
	if _root() == null:
		return null
	var rb := RigidBody3D.new()
	rb.collision_layer = layer
	rb.collision_mask = Game.L_WORLD | Game.L_BUILD | Game.L_DEBRIS
	rb.mass = mass
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size.max(Vector3(0.02, 0.02, 0.02))
	cs.shape = bs
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	_root().add_child(rb)
	rb.global_transform = xform
	rb.linear_velocity = vel
	rb.angular_velocity = angvel
	_debris.append(rb)
	if _debris.size() > MAX_DEBRIS:
		var old = _debris.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	free_later(rb, life)
	return rb


func free_later(n: Node, t: float) -> void:
	var w: WeakRef = weakref(n)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.queue_free())


func explosion(pos: Vector3, radius: float, damage: float, source: String = "player", big: bool = false, tier: int = 0) -> void:
	if big:
		# the RPG: a mushroom cloud, a ground shockwave, and a boom you feel
		var mc := preload("res://scripts/mushroom.gd").new()
		mc.radius = radius
		mc.tier = tier
		if tier >= 6:
			# uranium: the ground where it hit stays hot for ten seconds
			var rz := preload("res://scripts/radiation.gd").new()
			rz.source = source
			Game.world.add_child(rz)
			var gh := Game.raycast(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 3.0, Game.L_WORLD)
			rz.global_position = gh.position if not gh.is_empty() else pos
		Game.world.add_child(mc)
		mc.global_position = pos
		claim_shadow_flash(mc.flash)      # its flash is the blast's one shadowed light (the rocket's own flash then casts none)
		Sfx.play3d_pitched("explosion", pos, 9.0, 0.72, 0.05, 140.0)
		Sfx.play3d_pitched("explosion", pos + Vector3.UP * 4.0, 4.0, 0.5, 0.05, 160.0)      # the deep roll after it
		particles(pos, Vector3.UP, Color(0.2, 0.17, 0.12), 30, 13.0, 60.0, 1.4, 0.1)        # clods of dirt
	else:
		Sfx.play3d("explosion", pos, 6.0, 0.1, 90.0)
		flash_light(pos + Vector3.UP * 0.6, Color(1.0, 0.55, 0.2), 14.0, radius * 3.2, 0.55, true)
		particles(pos, Vector3.UP, Color(2.2, 1.0, 0.3), 26, 9.0, 80.0, 0.45, 0.35, -2.0, true)
		particles(pos, Vector3.UP, Color(0.12, 0.11, 0.1, 0.8), 14, 3.0, 70.0, 2.2, 0.9, 0.6)
		particles(pos, Vector3.UP, Color(0.2, 0.17, 0.12), 20, 10.0, 60.0, 1.2, 0.08)
	var hit := Game.raycast(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 2.0, Game.L_WORLD)
	if not hit.is_empty():
		decal(hit.position, hit.normal, "scorch", radius * 0.9)
	shake(2.4 if big else 1.4, pos)
	# every peer sees (and is hurt by) its own copy of an explosion; only the host's copy damages zombies
	for e in (get_tree().get_nodes_in_group("enemy") if Net.is_host() else []):
		var c: Vector3 = e.global_position + Vector3.UP
		var d := c.distance_to(pos)
		if d < radius:
			var f := 1.0 - d / radius
			var dir := (c - pos + Vector3.UP * 0.8).normalized()
			e.take_hit(damage * (0.35 + 0.65 * f), c, dir, (20.0 if big else 14.0) * f + 4.0, source, true)
	# physics impulses on corpses and debris
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius * 1.3
	q.shape = sph
	q.transform = Transform3D(Basis.IDENTITY, pos)
	q.collision_mask = Game.L_DEBRIS | Game.L_SMALL
	for r in Game.space().intersect_shape(q, 64):
		var body = r.collider
		if body is RigidBody3D:
			if body.get_parent() != null and body.get_parent().has_meta("blasted"):
				continue           # the blast's own kills already got their throw (ragdoll.gd)
			var dv: Vector3 = body.global_position - pos
			var f2 := clampf(1.0 - dv.length() / (radius * 1.3), 0.0, 1.0)
			body.apply_central_impulse((dv.normalized() + Vector3.UP * 0.7) * f2 * body.mass * 9.0)
	if Game.player and not Game.player.dead:
		var pd: float = Game.player.global_position.distance_to(pos)
		if pd < radius * 0.75:
			Game.player.take_damage(40.0 * (1.0 - pd / (radius * 0.75)), pos)


func hide_later(n: Node3D, t: float) -> void:
	var w: WeakRef = weakref(n)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.visible = false)


func call_later(t: float, target: Object, method: String, args: Array = []) -> void:
	var w: WeakRef = weakref(target)
	get_tree().create_timer(t, false).timeout.connect(func() -> void:
		var o = w.get_ref()
		if o:
			o.callv(method, args))
