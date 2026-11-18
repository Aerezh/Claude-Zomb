extends Node3D
## A patch of burning fuel where THE BRAZIER's jet lands on a floor (scripts/flame_fx.gd
## makes them): flames licking up off a 1.1 m disc, a glow on the ground and a flickering
## light, in the flame's tier palette, for 2.5 s (fading over the last 0.8 s; the jet
## landing on it again refreshes it). Every 0.25 s every zombie standing in it burns for
## 37.5 x the tier's multiplier (150 DPS at LEAD), the host's copy only, credited to the
## flame's owner (the radiation.gd / explosion pattern: every peer makes its own).

const FlameFX = preload("res://scripts/flame_fx.gd")
const RADIUS := 1.1
const DMG := 37.5
const TICK := 0.25
const MULT := [1.0, 1.15, 1.32, 1.52, 1.78, 2.1, 2.5]

var tier := 0
var source := "player"
var harmless := false
var life := 2.5
var t := 0.0
var tick := 0.0
var flames: GPUParticles3D
var glow_mat: StandardMaterial3D
var light: OmniLight3D
# the same for every patch, so made once (the jet lays a new patch every 0.25 s)
static var _pm: ParticleProcessMaterial
static var _flame_quad: QuadMesh
static var _disc_quad: QuadMesh


func _ready() -> void:
	var pal: Dictionary = FlameFX.palette(tier)
	if _pm == null:
		_shared()
	flames = GPUParticles3D.new()
	flames.process_material = _pm
	flames.amount = 22
	flames.lifetime = 0.6
	flames.local_coords = false
	flames.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.draw_pass_1 = _flame_quad
	flames.material_override = FlameFX.draw_mat(tier)
	add_child(flames)
	flames.position.y = 0.05
	# the glow on the ground
	var disc := MeshInstance3D.new()
	disc.mesh = _disc_quad
	glow_mat = StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.albedo_texture = Art.tex["soft"]
	var mc: Color = pal["mid"]
	glow_mat.albedo_color = Color(mc.r * 0.5, mc.g * 0.5, mc.b * 0.5, 0.8)
	glow_mat.disable_fog = true
	disc.material_override = glow_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	disc.rotation.x = -PI * 0.5
	disc.position.y = 0.04
	light = OmniLight3D.new()
	light.light_color = pal["light"]
	light.light_energy = 1.5
	light.omni_range = 3.5
	light.shadow_enabled = false
	add_child(light)
	light.position.y = 0.6


static func _shared() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = RADIUS * 0.8
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0, 1.5, 0)
	pm.damping_min = 0.5
	pm.damping_max = 1.0
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.scale_curve = FlameFX._curve_tex([Vector2(0, 0.6), Vector2(0.4, 1.0), Vector2(1, 0.3)])
	_pm = pm
	_flame_quad = QuadMesh.new()
	_flame_quad.size = Vector2(0.55, 0.75)
	_disc_quad = QuadMesh.new()
	_disc_quad.size = Vector2(RADIUS * 2.4, RADIUS * 2.4)


## The jet landed on it again: it burns on.
func refresh() -> void:
	t = minf(t, 0.3)


func _process(delta: float) -> void:
	t += delta
	var fade := clampf((life - t) / 0.8, 0.0, 1.0)
	light.light_energy = 1.5 * fade * randf_range(0.7, 1.25)
	glow_mat.albedo_color.a = 0.8 * fade * randf_range(0.85, 1.0)
	flames.amount_ratio = maxf(fade, 0.05)
	flames.emitting = t < life - 0.1
	if harmless:
		light.visible = false
		glow_mat.albedo_color.a = 0.0
	if t >= life + 0.6:
		queue_free()
		return
	if harmless or t >= life:
		return
	tick -= delta
	if tick <= 0.0:
		tick += TICK
		_burn()


## Every zombie standing in it burns (the host's copy only).
func _burn() -> void:
	if source == "":
		return
	var c := global_position
	if not Net.is_host():
		# a client's copy only shows: the puppets standing in it catch its colour (the host burns them)
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.dead and e.puppet:
				var q: Vector3 = e.global_position
				if Vector2(q.x - c.x, q.z - c.z).length() <= RADIUS + 0.3 and absf(q.y - c.y) <= 1.5:
					e.burn_visual(tier)
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead or e.collision_layer == 0:     # (still clawing out of the ground: the fire can't reach it)
			continue
		var p: Vector3 = e.global_position
		if Vector2(p.x - c.x, p.z - c.z).length() > RADIUS + 0.3 or absf(p.y - c.y) > 1.5:
			continue
		e.burn_hit(DMG * float(MULT[clampi(tier, 0, 6)]), p + Vector3.UP * 0.4, Vector3.UP, source, tier, "patch")
