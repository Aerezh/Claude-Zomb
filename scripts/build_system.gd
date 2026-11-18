extends Node
## Build mode: ghost preview, grid snapping, rotation, placement, repair & dismantle.

const Builds = preload("res://scripts/builds.gd")

var player: Node
var active := false
var index := 0
var rot := 0.0
var ghost: StaticBody3D = null
var ghost_id := ""
var valid := false
var reason := ""
var place_xform := Transform3D.IDENTITY
var look_target: Node = null
var mat_ok: StandardMaterial3D
var mat_bad: StandardMaterial3D
var root: Node3D


func _ready() -> void:
	mat_ok = StandardMaterial3D.new()
	mat_ok.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ok.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_ok.albedo_color = Color(0.2, 1.0, 0.35, 0.35)
	mat_ok.disable_fog = true
	mat_bad = mat_ok.duplicate()
	mat_bad.albedo_color = Color(1.0, 0.15, 0.1, 0.35)


func toggle() -> void:
	set_active(not active)


func set_active(on: bool) -> void:
	active = on
	if not active:
		_clear_ghost()
	if active and rot == 0.0:
		rot = snappedf(player.rotation.y, PI * 0.5)
	Game.hud.set_build_mode(active, index)


func select(i: int) -> void:
	index = posmod(i, Builds.DEFS.size())
	Game.hud.set_build_mode(active, index)


func current_def() -> Dictionary:
	return Builds.DEFS[index]


func _clear_ghost() -> void:
	if ghost and is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	ghost_id = ""


func _make_ghost(id: String) -> void:
	_clear_ghost()
	ghost = Builds.create(id, true)
	ghost_id = id
	Game.world.add_child(ghost)
	_apply_ghost_mat(ghost, mat_ok)


func _apply_ghost_mat(n: Node, m: Material) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = m
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is Light3D:
			c.visible = false
		_apply_ghost_mat(c, m)


func _process(_delta: float) -> void:
	if not active or player.dead:
		return
	var d := current_def()
	if ghost_id != d["id"]:
		_make_ghost(d["id"])
	var cam: Camera3D = player.camera
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	# what are we looking at (for repair / dismantle)
	look_target = null
	var lh := Game.raycast(from, from + fwd * 6.0, Game.L_WORLD | Game.L_BUILD | Game.L_TRAP)
	if not lh.is_empty() and lh.collider.is_in_group("buildable"):
		look_target = lh.collider
	# placement point
	var hit := Game.raycast(from, from + fwd * 7.0, Game.L_WORLD)
	var p: Vector3
	if hit.is_empty() or hit.normal.y < 0.7:
		# fall back to the floor in front
		p = from + Vector3(fwd.x, 0, fwd.z).normalized() * 3.5
		var down := Game.raycast(p + Vector3.UP, p + Vector3.DOWN * 3.0, Game.L_WORLD)
		p = down.position if not down.is_empty() else Vector3(p.x, 0, p.z)
	else:
		p = hit.position
	p.x = snappedf(p.x, 0.5)
	p.z = snappedf(p.z, 0.5)
	place_xform = Transform3D(Basis(Vector3.UP, rot), p)
	ghost.global_transform = place_xform
	# validity
	var size: Vector3 = d["size"]
	valid = true
	reason = ""
	if Game.points < int(d["cost"]):
		valid = false
		reason = "Not enough points"
	elif p.distance_to(player.global_position) > 7.5:
		valid = false
		reason = "Too far"
	elif _blocked(size):
		valid = false
		reason = "Blocked"
	_apply_ghost_mat(ghost, mat_ok if valid else mat_bad)
	Game.hud.set_build_info(d, valid, reason, look_target)


func _blocked(size: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = size - Vector3(0.08, 0.1, 0.08)
	q.shape = bs
	q.transform = place_xform * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 + 0.06, 0))
	q.collision_mask = Game.L_WORLD | Game.L_PLAYER | Game.L_ENEMY | Game.L_BUILD | Game.L_TRAP
	return not Game.space().intersect_shape(q, 1).is_empty()


func try_place() -> void:
	if not active or ghost == null:
		return
	if not valid:
		Sfx.play("bad", -6.0)
		Game.hud.toast(reason)
		return
	var d := current_def()
	if not Game.spend(int(d["cost"])):
		return
	Net.place_build(d["id"], place_xform)


func rotate_ghost(steps: int) -> void:
	rot = wrapf(rot + steps * PI * 0.25, -PI, PI)


func dismantle() -> void:
	if look_target == null or not is_instance_valid(look_target):
		return
	if look_target.has_method("refund"):
		var r: int = look_target.refund()
		Game.add_points(r)
		Game.hud.toast("Dismantled  +%d" % r)
		if look_target == player.mounted:
			player.dismount()
		Net.act(look_target, "dismantle")
		look_target = null
		Sfx.play("break", -4.0)


func repair() -> void:
	if look_target == null or not is_instance_valid(look_target):
		return
	var c: int = look_target.repair_cost()
	if c <= 0:
		Game.hud.toast("Already at full health")
	elif look_target.repair():
		Game.hud.toast("Repaired  -%d" % c)
	else:
		Game.hud.toast("Need %d points to repair" % c)
