extends Node3D
## A sawblade from the sawblade crossbow: a big toothed disc spinning flat as
## it flies, fast and nearly level. It cuts clean through the dead - any number
## of them, at full bite - and ricochets off anything solid (ground, walls,
## fortifications) three times, sparking and ringing, before the fourth thing
## it hits is where it buries itself, for a few seconds.
##
## Every peer flies its own copy; only the host's copy really damages zombies
## (on the other peers the zombies are puppets and only flinch and bleed).
##
## It is cut from the gun's bullet tier (weapon_rig.gd TIERS; the damage is the gun's 420 x the
## tier's multiplier, as every gun's): the steel in that tier's finish (guns/sawbow.gd TIER_LOOK,
## the same as the blade on the gun), its sparks in the tier's colour; gold, diamond and uranium blades
## fly in a faint glow of their colour, and diamond also sheds glints; a uranium blade's every cut flashes
## green and where it buries itself it leaves a small radioactive pool (2 m, 6 s, as THE BRAZIER's).

const BOUNCES := 3
const SawGun = preload("res://scripts/guns/sawbow.gd")
const Radiation = preload("res://scripts/radiation.gd")
## Its sparks (ricochets, the bury, the cuts) by tier: lead's hot orange; copper, steel and silver in
## their metal; gold; diamond white; uranium green (as the bullets' impact sparks, weapon_rig.gd _hitscan).
const SPARK := [Color(2.0, 1.4, 0.6), Color(1.3, 0.68, 0.33), Color(0.95, 1.0, 1.1), Color(1.35, 1.38, 1.45),
	Color(1.9, 1.3, 0.3), Color(2.4, 2.5, 2.8), Color(0.3, 1.6, 0.35)]
const MAX_POOLS := 3                     # uranium blades' pools at once (the oldest goes first)
static var _pools: Array = []
static var _halo_mats := {}

var vel := Vector3.ZERO
var damage := 420.0
var source := "player"
var shooter: Node = null
var life := 0.0
var stuck := -1.0                 # time since it buried itself (-1 = still flying)
var cuts := 0
var bounces := 0
var hit_rids: Array = []
var tier := 0          # the gun's bullet tier 0..6 (LEAD .. URANIUM): its finish, sparks and extras (above)
var _glint_t := 0.0
var disc: Node3D
var whirr: AudioStreamPlayer3D


func launch(pos: Vector3, v: Vector3) -> void:
	global_position = pos
	vel = v


func _ready() -> void:
	disc = Node3D.new()
	add_child(disc)
	tier = clampi(tier, 0, 6)
	var steel := Art.mat("chrome", Color(0.9, 0.9, 0.92), 2, 1.2)
	if tier > 0:
		# the blade on the gun's finish, on the chrome (its texture is brighter than the model's: x0.82)
		var lk: Array = SawGun.TIER_LOOK[tier]
		steel = Art.mat("chrome", (lk[0] as Color) * 0.82, 2, 1.2, lk[4])
	var dark := Art.mat("gunmetal", Color(0.5, 0.5, 0.5), 2, 1.0)
	var r := 0.2
	var plate := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.008
	cm.radial_segments = Game.segs(20)
	plate.mesh = cm
	plate.material_override = steel
	disc.add_child(plate)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.035
	hm.bottom_radius = 0.035
	hm.height = 0.012
	hm.radial_segments = Game.segs(8)
	hub.mesh = hm
	hub.material_override = dark
	disc.add_child(hub)
	for k in 24:
		var a := k * TAU / 24.0
		var tooth := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.007, 0.03)
		tooth.mesh = bm
		tooth.material_override = steel
		disc.add_child(tooth)
		tooth.position = Vector3(cos(a), 0, sin(a)) * (r + 0.008)
		tooth.rotation.y = -a + 0.5             # raked, like a real saw
	if tier >= 4:
		_halo()
	whirr = AudioStreamPlayer3D.new()
	var ws = Sfx.sounds.get("r_sawbow_whirr")
	if ws is AudioStreamOggVorbis:
		ws = (ws as AudioStreamOggVorbis).duplicate()
		ws.loop = true                     # the whine runs for as long as it's in the air
	whirr.stream = ws
	whirr.bus = "SFX"
	whirr.max_distance = 30.0
	whirr.volume_db = -2.0
	add_child(whirr)
	whirr.play()


func _physics_process(delta: float) -> void:
	life += delta
	if stuck >= 0.0:
		stuck += delta
		if stuck > 6.0:
			disc.scale = Vector3.ONE * clampf(1.0 - (stuck - 6.0) * 2.0, 0.01, 1.0)
		if stuck > 6.5:
			queue_free()
		return
	disc.rotation.y += delta * 55.0                   # a blur of teeth
	if tier == 5:
		_glint_t -= delta
		if _glint_t <= 0.0:
			_glint_t = 0.05
			Fx.glitter(global_position, global_position - vel * 0.05, 30.0)
	elif tier == 6:
		_glint_t -= delta
		if _glint_t <= 0.0:
			_glint_t = 0.12                           # green motes shed along its path
			Fx.particles(global_position, -vel.normalized(), Color(0.4, 1.9, 0.45), 3, 1.2, 70.0, 0.5, 0.03, 0.3, true)
	vel.y -= 2.0 * delta
	var from := global_position
	var to := from + vel * delta
	var ex: Array = hit_rids.duplicate()
	if shooter and is_instance_valid(shooter):
		ex.append(shooter.get_rid())
	# up to a few things per frame: it goes straight through the dead
	for _i in 4:
		var hit := Game.raycast(from, to, Game.L_WORLD | Game.L_ENEMY | Game.L_BUILD, ex)
		if hit.is_empty():
			break
		var c: Object = hit.collider
		if c is Node and (c as Node).is_in_group("enemy") and c.has_method("take_hit"):
			var e: Node = c
			var dir := vel.normalized()
			var res: Dictionary = e.take_hit(damage, hit.position, dir, 16.0, source, false, true)
			if not e.puppet and not res.get("killed", false) and e.has_method("impact"):
				e.impact(0.85, 0.45, dir)            # it knocks them about too
			Sfx.play3d_pitched("r_sawbow_cut", hit.position, 2.0, 1.0, 0.12, 35.0)
			Fx.blood(hit.position, dir, 14)
			if tier > 0:
				Fx.particles(hit.position, -dir, SPARK[tier] * (1.0 if tier >= 4 else 1.2), 4 if tier < 6 else 6, 3.0, 50.0, 0.3, 0.03, -4.0, true)
			if tier == 6:
				Fx.flash_light(hit.position - dir * 0.2, Color(0.3, 1.0, 0.35), 1.4, 3.0, 0.12)
			hit_rids.append(e.get_rid())
			ex.append(e.get_rid())
			cuts += 1
			if OS.has_environment("GP_SAW"):
				print("SAW cut #%d %s killed=%s dmg=%.1f tier=%d" % [cuts, e.etype, res.get("killed", false), damage, tier])
			from = hit.position + dir * 0.05
			continue
		# a wall, a barricade or the ground: it ricochets (three times), then buries itself
		if c is Node and (c as Node).is_in_group("buildable") and c.has_method("take_damage"):
			c.take_damage(damage * 0.4, hit.position)
		var n: Vector3 = hit.normal
		if bounces >= BOUNCES:
			_bury(hit.position, n)
			return
		bounces += 1
		if OS.has_environment("GP_SAW"):
			print("SAW bounce #%d off %s" % [bounces, (c as Node).name if c is Node else "?"])
		vel = vel.bounce(n) * 0.82
		if n.y > 0.7:
			vel.y = maxf(vel.y, 4.0)            # off the ground: up into the air again
		hit_rids.clear()                      # it can take the same ones again on the way back
		ex = []
		if shooter and is_instance_valid(shooter):
			ex.append(shooter.get_rid())
		var rest: float = (to - (hit.position as Vector3)).length()
		from = hit.position + n * 0.05
		to = from + vel.normalized() * rest
		Fx.particles(hit.position, n, SPARK[tier], 14, 4.0, 60.0, 0.3, 0.03, -6.0, true)
		Fx.impact(hit.position, n, "metal")
		Sfx.play3d_pitched("r_sawbow_clang", hit.position, -2.0, 1.15, 0.1, 40.0)
	global_position = to
	if life > 6.0:
		_bury(global_position, Vector3.UP)


func _bury(pos: Vector3, normal: Vector3) -> void:
	stuck = 0.0
	if OS.has_environment("GP_SAW"):
		print("SAW buried after %d cuts, %d bounces, %.1f s" % [cuts, bounces, life])
	whirr.stop()
	var d := vel.normalized()
	# sunk a third of the way in, edge first, along the way it was going
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	var x := d.cross(n).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	global_transform = Transform3D(Basis(x, d.cross(x).normalized(), d).orthonormalized(), pos - n * 0.07)
	disc.rotation = Vector3(PI * 0.5, 0, 0)
	Fx.impact(pos, n, "metal")
	Fx.particles(pos, n, SPARK[tier], 18, 4.0, 60.0, 0.35, 0.03, -6.0, true)
	Sfx.play3d_pitched("r_sawbow_clang", pos, 0.0, 1.0, 0.08, 40.0)
	if OS.has_environment("GP_SAW"):
		print("SAW stuck tier=%d at %s" % [tier, str(pos)])
	var h: Node = disc.get_node_or_null("halo")
	if h != null:
		h.queue_free()
	if tier >= 6:
		_pool(pos)


## Gold, diamond and uranium blades fly in a faint glow of their colour: a soft additive disc in
## the blade's plane, a little wider than its teeth (one quad; it goes out when the blade buries).
func _halo() -> void:
	if not _halo_mats.has(tier):
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hm.albedo_texture = Art.tex["soft"]
		hm.albedo_color = Color(1.0, 0.7, 0.15, 0.45) if tier == 4 else (Color(0.7, 0.85, 1.0, 0.35) if tier == 5 else Color(0.25, 1.1, 0.3, 0.6))
		hm.disable_fog = true
		hm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_halo_mats[tier] = hm
	var h := MeshInstance3D.new()
	h.name = "halo"
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	h.mesh = q
	h.material_override = _halo_mats[tier]
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.rotation.x = -PI * 0.5
	disc.add_child(h)


## A uranium blade buried: the ground under it stays hot for a while (the host's copy burns the
## zombies in it, as every pool). At most MAX_POOLS from blades at once.
func _pool(pos: Vector3) -> void:
	if Game.world == null:
		return
	var gh := Game.raycast(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 4.0, Game.L_WORLD)
	if gh.is_empty():
		return
	_pools = _pools.filter(func(x): return is_instance_valid(x))
	while _pools.size() >= MAX_POOLS:
		var old = _pools.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var rp := Radiation.new()
	rp.radius = 2.0
	rp.life = 6.0
	rp.dps = 30.0
	rp.quiet = true
	rp.source = source
	Game.world.add_child(rp)
	rp.global_position = gh.position
	_pools.append(rp)
	if OS.has_environment("GP_SAW"):
		print("SAW pool at %s (%d pools)" % [str(gh.position), _pools.size()])
