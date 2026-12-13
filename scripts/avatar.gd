extends AnimatableBody3D
## A teammate as seen by everyone else: a low-poly soldier carrying their
## current gun, with a name tag. Smoothly follows the owner's state packets,
## plays their muzzle flashes (which light up your world too) and can be
## revived when downed.

const Models = preload("res://scripts/weapon_models.gd")
const ZMesh = preload("res://scripts/zmesh.gd")
const BODY := "survivor"

var peer_id := 0
var player_name := "Survivor"
var look := "classic"                      # the balaclava (CUSTOMISE); set before it's added, or set_look()
var bala_mi: MeshInstance3D
var state := 0            # 0 ok, 1 downed, 2 dead
var dead := false         # zombies only chase avatars that are up
var weapon := -1
var mount_id := 0
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_vel := Vector3.ZERO
var _net_ms := 0
var net_pitch := 0.0
var net_speed := 0.0
var beam := Vector3.INF
var wfx := 0                  # THE BRAZIER's state (rig.flame_net(): state, tier, charge; the sawbow's blade tier)
var _saw := false             # holding the sawblade crossbow: its blade in the tier's finish (guns/sawbow.gd wear_tier)
var has_state := false

var model: Node3D
var hips: Node3D
var chest: Node3D
var head: Node3D
var arm_r: Node3D
var arm_l: Node3D
var leg_l: Node3D
var leg_r: Node3D
var gun_root: Node3D
var gun: Dictionary = {}
var tag: Label3D
var beam_mesh: MeshInstance3D
var beam_light: OmniLight3D
var phase := 0.0
var gait_ph := 0.0                         # through the walk/run clips (ZAnim)
var _pw: Dictionary = ZAnim.new_pose()
var _pr: Dictionary = ZAnim.new_pose()
var down_t := 0.0
var col: CollisionShape3D
var fire_count := 0
var shot_light: OmniLight3D = null    # the muzzle flash's light, lit again for every shot (it was a new shadowed light per shot)
var _shot_tw: Tween = null
const SHOT_DUR := 0.08
const SHOT_SHADOW_M := 15.0           # its shadows only this close to our camera (out there they redrew the whole crowd for nothing)
static var _tracer_mats := {}         # tier -> its tracer material, made once
var lamp: SpotLight3D
var lamp_mesh: MeshInstance3D
var skel: Skeleton3D          # the sculpted, skinned body (when its assets are there)
var bone_nodes: Array = []
var jaw: Node3D
var hips_y := 0.95
var hand := {}              # per side: the wrist, fist centre and grip axis in forearm space (mesh body)
var upper_len := {}
var fore_len := {}
var recoil := 0.0
var breath := 0.0
var lean := Vector2.ZERO    # smoothed lean into the run (forward) and the turn (sideways)
var last_yaw := 0.0
var sway_t := 0.0
const LAYER := 4


func _ready() -> void:
	add_to_group("avatar")
	collision_layer = Game.L_PLAYER
	collision_mask = 0
	sync_to_physics = false
	col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	_build()
	# name tags are drawn crisply by the HUD (see hud.gd); this marks where
	tag = Label3D.new()
	tag.visible = false
	add_child(tag)
	beam_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	beam_mesh.mesh = bm
	beam_mesh.material_override = Art.beam_mat
	beam_mesh.top_level = true
	beam_mesh.visible = false
	add_child(beam_mesh)
	beam_light = OmniLight3D.new()
	beam_light.light_color = Color(0.12, 0.28, 1.0)
	beam_light.light_energy = 2.0
	beam_light.omni_range = 5.0
	beam_light.top_level = true
	beam_light.visible = false
	add_child(beam_light)


func _m(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.layers = LAYER
	parent.add_child(mi)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	return mi


## A bevelled box (kit, pouches, rails): corners that catch the light (PS2).
func _mb(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _m(parent, Art.bevel_box(sz), pos, mat, rot)


func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = Game.segs(7)
	c.rings = 1
	return c


func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _sph(r: float, h: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = Game.segs(8)
	s.rings = Game.rings(5)
	return s


func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n


func _build() -> void:
	_build_mesh()


## The teammate as a real person (assets/zombies/survivor, built by tools/zbuild
## from the MakeHuman base mesh like the zombies): one skinned body in a field
## jacket, cargo trousers, boots and a plate carrier, with a helmet and its lamp,
## a pack and pouches. The same pivots as the primitive body drive its bones.
func _build_mesh() -> void:
	var d := ZMesh.load_type(BODY)
	var meta: Dictionary = d["meta"]
	var rest := func(p: String) -> Vector3: return ZMesh.pivot_rest(meta, p)
	var rel := func(p: String, par: String) -> Vector3: return rest.call(p) - rest.call(par)
	var r := RandomNumberGenerator.new()
	r.seed = peer_id * 7919 + 1
	model = _node(self, Vector3.ZERO)
	hips_y = (rest.call("hips") as Vector3).y
	hips = _node(model, rest.call("hips"))
	chest = _node(hips, rel.call("chest", "hips"))
	head = _node(chest, rel.call("head", "chest"))
	jaw = _node(head, rel.call("jaw", "head"))
	var fores := {}
	var shins := {}
	for sfx in ["_l", "_r"]:
		var arm := _node(chest, rel.call("arm" + sfx, "chest"))
		var fore := _node(arm, rel.call("fore" + sfx, "arm" + sfx))
		fore.name = "fore"
		fores[sfx] = fore
		var leg := _node(hips, rel.call("leg" + sfx, "hips"))
		var shin := _node(leg, rel.call("shin" + sfx, "leg" + sfx))
		shin.name = "shin"
		shins[sfx] = shin
		if sfx == "_l":
			arm_l = arm
			leg_l = leg
		else:
			arm_r = arm
			leg_r = leg
	var nodes := {"hips": hips, "chest": chest, "head": head, "jaw": jaw, "arm_l": arm_l, "fore_l": fores["_l"], "arm_r": arm_r,
		"fore_r": fores["_r"], "leg_l": leg_l, "shin_l": shins["_l"], "leg_r": leg_r, "shin_r": shins["_r"]}
	skel = Skeleton3D.new()
	model.add_child(skel)
	var parent := {"chest": "hips", "head": "chest", "jaw": "head", "arm_l": "chest", "fore_l": "arm_l", "arm_r": "chest",
		"fore_r": "arm_r", "leg_l": "hips", "shin_l": "leg_l", "leg_r": "hips", "shin_r": "leg_r"}
	for p in ZMesh.PARTS:
		var bi := skel.add_bone(p)
		var rp: Vector3 = rest.call(p)
		if parent.has(p):
			skel.set_bone_parent(bi, skel.find_bone(parent[p]))
			rp = rel.call(p, parent[p])
		skel.set_bone_rest(bi, Transform3D(Basis.IDENTITY, rp))
		bone_nodes.append(nodes[p])
	skel.reset_bone_poses()
	var body := MeshInstance3D.new()
	body.mesh = d["mesh"]
	body.layers = LAYER
	skel.add_child(body)
	body.skeleton = NodePath("..")
	body.skin = skel.create_skin_from_rest_transforms()
	var skin_m := ZMesh.material("live")
	for si in body.mesh.get_surface_count():
		var sm := body.mesh.surface_get_material(si)
		if sm == ZMesh.material("skin"):
			body.set_surface_override_material(si, skin_m)
		elif sm == ZMesh.material("eyes"):
			body.set_surface_override_material(si, ZMesh.material("eyes_live"))
	# the kit (PS2): a woodland camouflage field jacket, ripstop cargo trousers,
	# leather boots and a coyote plate carrier with MOLLE webbing; each teammate's
	# a slightly different shade (tools/zbuild/patterns.py makes the fabrics)
	var shade_k := Color(1, 1, 1).lerp(Color(0.9, 0.93, 0.85), r.randf())
	var kit := [["jacket", shade_k, "cloth_camo"], ["cargo", shade_k * Color(0.98, 0.96, 0.92), "cloth_ripstop"],
		["boots", Color(0.2, 0.16, 0.12), "cloth"], ["vest", shade_k, "cloth_webbing"], ["balaclava", Color(1, 1, 1), "cloth_knittile"]]
	for k in kit:
		var it := ZMesh.load_item(BODY, k[0])
		if it.is_empty():
			continue
		var cm := MeshInstance3D.new()
		cm.mesh = it["mesh"]
		cm.layers = LAYER
		skel.add_child(cm)
		cm.skeleton = NodePath("..")
		cm.skin = body.skin
		if k[0] == "balaclava":
			bala_mi = cm
			cm.set_surface_override_material(0, ZMesh.balaclava(look))
		else:
			cm.set_surface_override_material(0, ZMesh.skin_for(k[1], k[2]))
	var web := Art.mat("canvas_kit", Color(1.0, 0.86, 0.62), 2, 3.0)           # coyote nylon
	var web_dk := Art.mat("canvas_kit", Color(0.72, 0.6, 0.42), 2, 3.0)
	var metal := Art.mat("gunmetal", Color.WHITE, 2, 2.0)
	var ring := ZMesh.ring(BODY, "chest", 0.14, 0.2)
	var front: float = (ring["centre"] as Vector3).z - float(ring["rz"]) - 0.045
	# three rifle-magazine pouches on the carrier: body, flap folded over the top, a press-stud
	for k in 3:
		var px := -0.08 + k * 0.08
		_mb(chest, Vector3(0.07, 0.1, 0.045), Vector3(px, 0.16, front), web)
		var flap := _mb(chest, Vector3(0.074, 0.035, 0.05), Vector3(px, 0.208, front - 0.002), web_dk)
		flap.rotation.x = -0.12
		_m(chest, _cyl(0.007, 0.007, 0.006), Vector3(px, 0.2, front - 0.028), metal, Vector3(PI * 0.5, 0, 0))
	# a radio pouch on the left side, its antenna
	var side: float = (ring["centre"] as Vector3).x - float(ring["rx"]) - 0.03
	_mb(chest, Vector3(0.05, 0.13, 0.07), Vector3(side, 0.15, (ring["centre"] as Vector3).z), web)
	_m(chest, _cyl(0.003, 0.004, 0.22), Vector3(side + 0.01, 0.31, (ring["centre"] as Vector3).z + 0.02), Art.mat("polymer", Color.WHITE, 2), Vector3(0.1, 0, 0.12))
	# the pack: main bag with a top flap, side pockets, compression straps, a bedroll on top, shoulder straps
	var back: float = (ring["centre"] as Vector3).z + float(ring["rz"]) + 0.09
	var pack_m := Art.mat("canvas_kit", Color(0.78, 0.82, 0.6), 2, 2.5)
	_mb(chest, Vector3(0.28, 0.34, 0.13), Vector3(0, 0.27, back), pack_m)
	_mb(chest, Vector3(0.29, 0.07, 0.15), Vector3(0, 0.43, back + 0.005), Art.mat("canvas_kit", Color(0.66, 0.7, 0.5), 2, 2.5))
	for sx in [-1.0, 1.0]:
		_mb(chest, Vector3(0.06, 0.18, 0.09), Vector3(sx * 0.17, 0.22, back), pack_m)                      # side pockets
		_mb(chest, Vector3(0.025, 0.3, 0.004), Vector3(sx * 0.07, 0.27, back + 0.067), web_dk)             # compression straps
		_mb(chest, Vector3(0.045, 0.006, 0.3), Vector3(sx * 0.1, 0.36, (ring["centre"] as Vector3).z), web_dk, Vector3(0.0, 0, 0))   # shoulder straps over the top
	_m(chest, _cyl(0.05, 0.05, 0.32), Vector3(0, 0.49, back), Art.mat("canvas_kit", Color(0.5, 0.56, 0.46), 2, 2.0), Vector3(0, 0, PI * 0.5))   # rolled mat
	# no helmet: a knitted balaclava (eyes and mouth showing) and a head torch on
	# an elastic strap round the head, over the wool
	var sk := Vector3(0, 0.1, 0.0)
	# (the strap is a band of the balaclava itself now: it follows the head exactly)
	# the torch, clipped to the carrier's left shoulder strap, pointing ahead
	var tp := Vector3(-0.1, 0.3, front + 0.01)
	_m(chest, _cyl(0.019, 0.017, 0.06), tp, metal, Vector3(PI * 0.5, 0, 0))
	_mb(chest, Vector3(0.04, 0.05, 0.012), tp + Vector3(0, 0, 0.03), Art.mat("polymer", Color.WHITE, 2), Vector3.ZERO)   # its clip
	lamp_mesh = _m(chest, _cyl(0.016, 0.016, 0.006), tp + Vector3(0, 0, -0.032), Art.lamp_mat, Vector3(PI * 0.5, 0, 0))
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.78)
	lamp.light_energy = 2.5
	lamp.spot_range = 18.0
	lamp.spot_angle = 26.0
	lamp.light_volumetric_fog_energy = 0.8
	chest.add_child(lamp)
	lamp.position = tp + Vector3(0, 0, -0.04)
	set_lamp(false)
	for sd in ["l", "r"]:
		var hd: Dictionary = meta.get("hand_" + sd, {})
		var fp: Vector3 = rest.call("fore_" + sd)
		var wr: Vector3 = Vector3(hd["wrist"][0], hd["wrist"][1], hd["wrist"][2]) - fp if hd else Vector3(0, -0.255, 0)
		var fs: Vector3 = Vector3(hd["fist"][0], hd["fist"][1], hd["fist"][2]) - fp if hd else Vector3(0, -0.33, 0)
		var ax: Vector3 = Vector3(hd["axis"][0], hd["axis"][1], hd["axis"][2]) if hd else Vector3(0, 0, -1)
		hand[sd] = {"wrist": wr, "fist": fs, "axis": ax.normalized()}
		upper_len[sd] = (fp - (rest.call("arm_" + sd) as Vector3)).length()
		fore_len[sd] = wr.length()
	# the gun sits where it did on the old body (in front of the right shoulder)
	gun_root = _node(chest, Vector3(0.11, 1.33, -0.25) - rest.call("chest"))
	_sync_bones()


## The mesh body's animation: a weighted walk (stride, knee lift and foot
## plant, hips rolling and turning against the shoulders), steering the legs
## the way it's actually moving (strafing, backing up), a lean into the run and
## into turns, breathing and a slow sway when it stands, a kick when it fires,
## and both hands closed round the gun, following the aim.
func _animate_body(delta: float) -> void:
	var k := minf(1.0, delta * 10.0)
	# how it moves, in its own frame
	var v := net_vel
	v.y = 0.0
	var local := global_basis.inverse() * v
	var spd := Vector2(local.x, local.z).length()
	var amt := clampf(spd / 4.0, 0.0, 1.3)
	var run := clampf((spd - 3.0) / 2.5, 0.0, 1.0)
	var mv := Vector2(local.x, local.z) / maxf(spd, 0.01)        # the direction it walks: (side, back)
	var fwd_amt := -mv.y * amt
	var side_amt := mv.x * amt
	var yaw_rate := wrapf(rotation.y - last_yaw, -PI, PI) / maxf(delta, 0.001)
	last_yaw = rotation.y
	lean = lean.lerp(Vector2(clampf(fwd_amt, -0.6, 1.2) * (0.08 + 0.1 * run), clampf(-yaw_rate * 0.03 - side_amt * 0.06, -0.15, 0.15)), minf(1.0, delta * 5.0))
	breath += delta * (1.4 + run * 1.5)
	sway_t += delta
	recoil = maxf(recoil - delta * 6.0, 0.0)
	var idle := 1.0 - clampf(amt * 2.0, 0.0, 1.0)
	if state == 1:
		_downed_pose(delta)
		return
	model.rotation.x = lerpf(model.rotation.x, 0.0, k)
	model.rotation.z = lerpf(model.rotation.z, 0.0, k)
	model.position.y = lerpf(model.position.y, 0.0, k)
	gun_root.visible = mount_id == 0
	# legs and hips: the walk and run clips made in Blender (ZAnim), driven by the
	# distance walked so the feet plant, played backwards when it backs up; side
	# steps swing the legs out to the side; the idle settles and shifts weight
	var gw := ZAnim.clip("walk_gun")
	var gr := ZAnim.clip("run_gun")
	var cyc := lerpf(float(gw["dist"]), float(gr["dist"]), run)
	gait_ph += delta * spd * TAU / cyc * (-1.0 if fwd_amt < -0.05 else 1.0)
	ZAnim.sample(gw, gait_ph / TAU, _pw)
	ZAnim.sample(gr, gait_ph / TAU, _pr)
	ZAnim.blend(_pw, _pr, run, _pw)
	var walk_w := clampf(amt * 2.0, 0.0, 1.0)
	var fwd_frac := maxf(absf(mv.y), 0.3)          # how much of the stride goes along it (side steps are shorter)
	var gs := sin(gait_ph)
	for sd in [-1.0, 1.0]:
		var leg := leg_l if sd < 0.0 else leg_r
		var shin := leg.get_node("shin") as Node3D
		var lk := "leg_l" if sd < 0.0 else "leg_r"
		var sk := "shin_l" if sd < 0.0 else "shin_r"
		var lt: Vector3 = (_pw[lk] as Vector3) * fwd_frac * walk_w + Vector3(0.0, 0.0, sd * 0.03 + gs * sd * 0.28 * side_amt)
		leg.rotation = lt                  # (the clip is smooth already: easing toward it would flatten the stride)
		shin.rotation = (_pw[sk] as Vector3) * walk_w + Vector3(-0.06 * idle, 0, 0)
	var ho: Vector3 = _pw["hips_off"] * walk_w
	hips.position.y = hips_y + ho.y + sin(sway_t * 0.7) * 0.004 * idle - 0.02 * idle
	hips.position.x = ho.x + sin(sway_t * 0.45) * 0.012 * idle
	var hr: Vector3 = _pw["hips"]
	hips.rotation = Vector3(0.0, hr.y * walk_w, hr.z * walk_w + sin(sway_t * 0.45) * 0.02 * idle)
	var sw := gs
	var cw := cos(gait_ph)
	# chest: counter-twist, lean into the run and the turn, breathe; head steadies on the aim
	var p := clampf(net_pitch, -1.2, 1.2)
	var breathe := sin(breath) * (0.012 + 0.02 * run)
	chest.rotation = Vector3(-lean.x + p * 0.3 - 0.04 - breathe + recoil * 0.06, -sw * 0.12 * amt, lean.y)
	head.rotation = Vector3(p * 0.55 + lean.x * 0.7 - recoil * 0.03, sw * 0.1 * amt, -lean.y * 0.6)
	jaw.rotation.x = -0.04 - maxf(0.0, sin(breath)) * 0.03 * run
	# the gun: rides the aim, bobs with the steps, kicks back when it fires
	var rest_gun: Vector3 = gun_root.get_meta("rest", gun_root.position)
	if not gun_root.has_meta("rest"):
		gun_root.set_meta("rest", gun_root.position)
	var pistol: bool = gun.has("root") and is_instance_valid(gun["root"]) and bool((gun["root"] as Node3D).get_meta("pistol", false))
	var hold := Vector3(-0.07, 0.07, -0.14) if pistol else Vector3.ZERO      # a handgun held out at chest height, centred
	gun_root.position = rest_gun + hold + Vector3(sw * 0.012 * amt, -absf(cw) * 0.015 * amt - 0.03 * run, recoil * 0.07)
	gun_root.rotation = Vector3(p * 0.7 - lean.x * 0.5 + recoil * 0.25 - 0.18 * run, sw * 0.04 * amt, 0.0)
	_hold_gun()
	_sync_bones()


## Downed: slumped on the ground on one hip, propped on an arm, head hanging.
func _downed_pose(delta: float) -> void:
	var k := minf(1.0, delta * 5.0)
	down_t += delta
	gun_root.visible = false
	model.rotation.x = lerpf(model.rotation.x, 0.0, k)
	model.position.y = lerpf(model.position.y, -0.62, k)
	model.rotation.z = lerpf(model.rotation.z, 0.12, k)
	hips.rotation = hips.rotation.lerp(Vector3(-0.25, 0.3, 0.0), k)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.35, -0.25, -0.15), k)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.0, 0.35, 0.2), k)
	(leg_l.get_node("shin") as Node3D).rotation.x = lerpf((leg_l.get_node("shin") as Node3D).rotation.x, 1.6, k)
	(leg_r.get_node("shin") as Node3D).rotation.x = lerpf((leg_r.get_node("shin") as Node3D).rotation.x, 0.6, k)
	chest.rotation = chest.rotation.lerp(Vector3(0.45 + sin(down_t * 1.6) * 0.03, -0.2, 0.15), k)
	head.rotation = head.rotation.lerp(Vector3(0.5, 0.3, 0.2), k)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0.3, 0.0, 0.45), k)
	(arm_r.get_node("fore") as Node3D).rotation = Vector3(0.5, 0.0, 0.0)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(0.9, 0.0, -0.2), k)
	(arm_l.get_node("fore") as Node3D).rotation = Vector3(1.2, 0.0, 0.0)
	_sync_bones()


## Both hands closed round the gun where its builder says they go: the fist
## centre on the hand's spot, the forearm twisted so the knuckles run up the
## grip (right hand) or along the fore-end (left). Two-bone IK, elbows hanging.
func _hold_gun() -> void:
	if not gun.has("root") or not is_instance_valid(gun["root"]):
		return
	var root: Node3D = gun["root"]
	var rp: Vector3 = root.get_meta("rh_pos", Vector3(0, -0.075, 0.05))
	var lp: Vector3 = root.get_meta("lh_pos", Vector3(-0.02, -0.05, -0.25))
	var to_chest := chest.global_transform.affine_inverse() * root.global_transform
	var grip := to_chest * rp
	var front := to_chest * lp
	var gb := to_chest.basis.orthonormalized()
	var up_axis := (gb * Vector3(0, 1.0, 0.3)).normalized()          # a pistol grip rakes back
	var fwd_axis := (gb * Vector3(0, 0, -1)).normalized()
	_ik("r", arm_r, grip, up_axis)
	if bool(root.get_meta("pistol", false)) and (lp - rp).length() < 0.08:
		# a pistol: the left hand cups the right, a little below and inboard
		_ik("l", arm_l, grip + gb * Vector3(-0.035, -0.02, 0.01), fwd_axis)
	else:
		_ik("l", arm_l, front + gb * Vector3(0, -0.012, 0), fwd_axis)


func _ik(sd: String, arm: Node3D, fist_target: Vector3, axis_target: Vector3) -> void:
	var h: Dictionary = hand[sd]
	var a: float = upper_len[sd]
	var b: float = fore_len[sd]
	var fore := arm.get_node("fore") as Node3D
	var sh := arm.position
	var pole := Vector3(0.6 if sd == "r" else -0.6, -1.0, 0.15).normalized()
	var off := Vector3.ZERO                       # wrist -> fist, as currently oriented
	for _it in 2:
		var target := fist_target - off
		var d := target - sh
		var dist := clampf(d.length(), 0.08, a + b - 0.004)
		var dn := d.normalized()
		var alpha := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
		var n := dn.cross(pole).normalized()
		if n.length() < 0.01:
			n = Vector3.RIGHT
		var u := dn.rotated(n, alpha)
		if (u - dn * u.dot(dn)).dot(pole) < 0.0:
			u = dn.rotated(n, -alpha)
		var y := -u
		var x := (n - y * n.dot(y)).normalized()
		arm.basis = Basis(x, y, x.cross(y))
		var elbow := sh + u * a
		# forearm: aim its wrist at the target, then twist about it to line the knuckles up
		var f_local := arm.basis.inverse() * (sh + dn * dist - elbow).normalized()
		var wl: Vector3 = (h["wrist"] as Vector3).normalized()
		var align := Quaternion(wl, f_local)
		var t_local := (arm.basis * Basis(align)).inverse() * axis_target
		var ax: Vector3 = h["axis"]
		var p1 := (ax - wl * ax.dot(wl)).normalized()
		var p2 := (t_local - wl * t_local.dot(wl)).normalized()
		var phi := atan2(wl.dot(p1.cross(p2)), p1.dot(p2))
		fore.basis = Basis(align) * Basis(wl, phi)
		off = (arm.basis * fore.basis) * ((h["fist"] as Vector3) - (h["wrist"] as Vector3))


func _sync_bones() -> void:
	if skel == null:
		return
	for i in bone_nodes.size():
		var n: Node3D = bone_nodes[i]
		skel.set_bone_pose_position(i, n.position)
		skel.set_bone_pose_rotation(i, n.quaternion)


func set_look(l: String) -> void:
	look = l
	if is_instance_valid(bala_mi):
		bala_mi.set_surface_override_material(0, ZMesh.balaclava(l))


func set_lamp(on: bool) -> void:
	if lamp == null:
		return
	lamp.visible = on and state != 2
	lamp_mesh.material_override = Art.lamp_mat if on else Art.mat("gunmetal", Color.WHITE, 2)


func head_position() -> Vector3:
	return global_position + Vector3.UP * (2.0 if state == 0 else 0.6)


func _set_weapon(i: int) -> void:
	weapon = i
	for c in gun_root.get_children():
		c.queue_free()
	gun = {}
	_fl_tint = -1
	_saw = false
	if i < 0 or Game.player == null:
		return
	var defs: Array = Game.player.rig.DEFS
	if i >= defs.size():
		return
	var holder := _node(gun_root, Vector3.ZERO)
	holder.scale = Vector3.ONE * 0.9
	gun = Models.build(defs[i]["model"], holder, false, float(defs[i]["flash"]) * 1.4)
	_saw = defs[i]["model"] == "sawbow"
	if defs[i]["model"] == "flamer":
		# its glows are this avatar's own (a teammate's charge never lights another's gun)
		for key in ["chamber_glow", "nozzle_throat", "fuel_glass"]:
			for mi in _fl_list(key):
				if (mi as MeshInstance3D).material_override != null:
					(mi as MeshInstance3D).material_override = (mi as MeshInstance3D).material_override.duplicate()
		var pl: Node3D = gun.get("pilot")
		if pl != null:
			for q in pl.get_children():
				if q is MeshInstance3D and (q as MeshInstance3D).material_override != null:
					(q as MeshInstance3D).material_override = (q as MeshInstance3D).material_override.duplicate()


func net_update(pos: Vector3, yaw: float, pitch: float, spd: float, wpn: int, st: int, mid: int, beam_end: Vector3, flame: int = 0) -> void:
	if not has_state:
		global_position = pos
		has_state = true
	var now := Time.get_ticks_msec()
	if _net_ms > 0 and now > _net_ms:
		var dt := float(now - _net_ms) / 1000.0
		if dt > 0.02 and dt < 0.5:
			var v := (pos - net_pos) / dt
			net_vel = net_vel.lerp(v, 0.6) if v.length() < 15.0 else Vector3.ZERO
	_net_ms = now
	net_pos = pos
	net_yaw = yaw
	net_pitch = pitch
	net_speed = spd
	beam = beam_end
	wfx = flame
	mount_id = mid
	if st != state:
		state = st
		dead = st != 0
		col.disabled = st == 2
		if st == 1:
			down_t = 0.0
			if Game.hud:
				Game.hud.toast("%s is DOWN - hold E on them to revive" % player_name)
	if wpn != weapon:
		_set_weapon(wpn)


func _physics_process(delta: float) -> void:
	if not has_state:
		return
	var ahead := clampf(float(Time.get_ticks_msec() - _net_ms) / 1000.0, 0.0, 0.12)
	var to := (net_pos + net_vel * ahead) - global_position
	if to.length() > 4.0:
		global_position = net_pos
	else:
		global_position += to * minf(1.0, delta * 14.0)
	rotation.y = lerp_angle(rotation.y, net_yaw, minf(1.0, delta * 14.0))
	visible = state != 2
	_animate_body(delta)
	_update_beam()
	_flame_update(delta)
	if _saw:
		SawGun.wear_tier(gun, (wfx >> 3) & 7)
		var bl = gun.get("blade")
		if bl != null and is_instance_valid(bl):
			(bl as Node3D).visible = ((wfx >> 14) & 1) == 0      # shot off, until their reload seats the next


func _muzzle_pos() -> Vector3:
	if gun.has("muzzle") and is_instance_valid(gun["muzzle"]):
		return (gun["muzzle"] as Node3D).global_position
	return global_position + Vector3.UP * 1.45


func _update_beam() -> void:
	if beam == Vector3.INF or state != 0 or (wfx & 7) != 0 or _is_flamer():
		beam_mesh.visible = false
		beam_light.visible = false
		_beam_sound(false)
		return
	_beam_sound(true)
	var from := _muzzle_pos()
	var length := from.distance_to(beam)
	if length < 0.2:
		return
	var up := Vector3.UP if absf((beam - from).normalized().y) < 0.95 else Vector3.RIGHT
	beam_mesh.visible = true
	beam_mesh.global_transform = Transform3D(Basis.IDENTITY, (from + beam) * 0.5)
	beam_mesh.look_at(beam, up)
	var w := randf_range(0.02, 0.03)
	beam_mesh.scale = Vector3(w, w, length)
	beam_light.visible = true
	beam_light.global_position = beam - (beam - from).normalized() * 0.2


## The owner fired: flash at their muzzle, light up the area, tracers, sound.
func play_fire(kind: String, from: Vector3, ends: Array, tier: int) -> void:
	fire_count += 1
	recoil = minf(recoil + (1.0 if kind in ["shotgun", "elephant", "finest", "rpg"] else 0.55), 1.4)
	var at := from
	if kind != "mg" and kind != "gl" and kind != "rpg" and kind != "sawbow":
		at = _muzzle_pos()
		if gun.has("flash"):
			var f: Node3D = gun["flash"]
			f.visible = true
			f.rotation.z = randf() * TAU
			for c in f.get_children():
				if c.name == "core":
					(c as MeshInstance3D).material_override = Art.flash_mats.pick_random()
			Fx.hide_later(f, 0.05)
	var big := kind == "finest" or kind == "elephant" or kind == "shotgun"
	_shot_flash(at, 8.0 if big else 5.2, 20.0 if big else 15.0)
	Fx.particles(at, -global_basis.z, Color(2.0, 1.3, 0.5), 5, 7.0, 25.0, 0.14, 0.02, -6.0, true)
	var uranium := tier >= 6
	for e in ends:
		if tier == 4 or tier == 5:
			Fx.tracer(at, e, 0.02, _tracer_mat(tier))
			if tier == 5:
				Fx.glitter(at, e)
		elif uranium:
			Fx.tracer(at, e, 0.02, _tracer_mat(6))
		elif randf() < 0.5:
			Fx.tracer(at, e)
		Fx.peer_impact_smoke(from, e, kind)       # their round's impact smoke, found here
	var snd := kind if kind != "sawbow" else "r_sawbow_fire"
	if snd == "":
		return
	if Sfx.sounds.has(snd):
		Sfx.play3d(snd, at, 2.0, 0.07, 90.0)


## The shot's flash of light (what Fx.flash_light did, on the one light): shadowed only near our camera.
func _shot_flash(at: Vector3, energy: float, range_m: float) -> void:
	if shot_light == null:
		shot_light = OmniLight3D.new()
		shot_light.light_color = Color(1.0, 0.68, 0.36)
		shot_light.light_volumetric_fog_energy = 2.0
		shot_light.shadow_caster_mask = 0xFFFFF & ~LAYER     # (no zombie or teammate shadows: as our own muzzle light, weapon_rig.gd)
		shot_light.top_level = true
		add_child(shot_light)
	var cam := get_viewport().get_camera_3d()
	shot_light.shadow_enabled = cam != null and cam.global_position.distance_to(at) < SHOT_SHADOW_M
	shot_light.omni_range = range_m
	shot_light.global_position = at
	shot_light.light_energy = energy
	shot_light.visible = true
	# it fades out over SHOT_DUR exactly as before, then goes dark until the next shot
	if _shot_tw != null:
		_shot_tw.kill()
	_shot_tw = shot_light.create_tween()
	_shot_tw.tween_property(shot_light, "light_energy", 0.0, SHOT_DUR).set_ease(Tween.EASE_IN)
	_shot_tw.tween_callback(shot_light.hide)


## Gold (4), diamond (5) and uranium (6) tracers.
static func _tracer_mat(tier: int) -> StandardMaterial3D:
	if not _tracer_mats.has(tier):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.9, 1.3, 0.3) if tier == 4 else (Color(2.0, 2.05, 2.2) if tier == 5 else Color(0.4, 2.2, 0.5))
		_tracer_mats[tier] = m
	return _tracer_mats[tier]


# ---- interaction: revive a downed teammate

func get_interact_text(_p: Node) -> String:
	if state == 1:
		return "%s is down\n[Hold E] Revive" % player_name
	return ""


func has_hold() -> bool:
	return state == 1


func hold_time() -> float:
	return 2.0


func interact(_p: Node) -> void:
	pass


func interact_hold(_p: Node) -> void:
	if state == 1:
		Net.revive(peer_id)
		Sfx.play("good", 0.0, 0.0)
		Game.hud.toast("Revived %s" % player_name)
		Game.add_points(100)


## Zombies on the host hit this avatar: forward it to its owner.
func take_damage(amount: float, from: Vector3) -> void:
	Net.hurt_peer(peer_id, amount, from)


# ---- THE BRAZIER in a teammate's hands: its charge on the gun, its fire in the world, its sounds

# a teammate's Helios beam, heard in 3D: the laser hum and the sub roar layer looping while it runs, the
# start and stop one-shots (as the shooter hears them, weapon_rig.gd, 3 dB down: they are not in your hands)
var _beam_on_snd := false
var _beam_hum3: AudioStreamPlayer3D = null
var _beam_sub3: AudioStreamPlayer3D = null


func _beam_sound(on: bool) -> void:
	if on == _beam_on_snd:
		return
	_beam_on_snd = on
	var mz := _muzzle_pos()
	if Sfx._snd_log:
		print("SND3D avatar %d beam %s" % [peer_id, "on" if on else "off"])
	if on:
		if _beam_hum3 == null:
			_beam_hum3 = AudioStreamPlayer3D.new()
			_beam_sub3 = AudioStreamPlayer3D.new()
			for ap in [_beam_hum3, _beam_sub3]:
				(ap as AudioStreamPlayer3D).unit_size = 8.0
				(ap as AudioStreamPlayer3D).max_distance = 70.0
				add_child(ap)
			_beam_hum3.position = Vector3.UP * 1.4
			_beam_sub3.position = Vector3.UP * 1.4
		for pair in [[_beam_hum3, "laser", 2.26], [_beam_sub3, "helios_sub_loop", -6.0]]:
			var ap: AudioStreamPlayer3D = pair[0]
			if Sfx.sounds.has(pair[1]):
				ap.stream = Sfx.sounds[pair[1]]
				ap.bus = Sfx.fx_bus()
				ap.volume_db = pair[2]
				ap.play()
		Sfx.play3d("laser_start", mz, 4.26, 0.0, 70.0)
		Sfx.play3d("helios_sub_start", mz, -5.0, 0.0, 70.0)
	else:
		for ap in [_beam_hum3, _beam_sub3]:
			if ap != null:
				(ap as AudioStreamPlayer3D).stop()
		Sfx.play3d("laser_stop", mz, 2.32, 0.0, 70.0)
		Sfx.play3d("helios_sub_stop", mz, -4.0, 0.0, 70.0)


const FlameFX = preload("res://scripts/flame_fx.gd")
const SawGun = preload("res://scripts/guns/sawbow.gd")
const FlameEnv = preload("res://scripts/flame_env.gd")
var flame_fx: Node3D = null
var _fl_state := 0
var _fl_loop: AudioStreamPlayer3D = null
var _fl_ign: AudioStreamPlayer3D = null     # the start-up, owned so it follows them and stops if they let go
var _fl_ign_tw: Tween = null
var _fl_ign_in := -1.0                      # the start-up fading in (a resumed charge): s into the fade, < 0: none
var _fl_ign_f := 0                          # (the frame it started on: the fade steps from the next one)
var _fl_rumble: AudioStreamPlayer3D = null  # the low roar after a release (flamer_rumble: its level baked to the meter)
var _fl_rumble_tw: Tween = null
var _fl_rumble_sync := 0.0
var _fl_rumble_drift := 0.0
var _fl_rumble_in := -1.0                  # the roar fading back in after a resync seek: s into the fade, < 0: none
var _fl_rumble_f := 0                      # (the frame of the seek: the fade steps from the next one)
var _fl_ghost: AudioStreamPlayer3D = null   # the ghost layer under their roar (flamer_ghosts, as the shooter's rig)
var _fl_ghost_tw: Tween = null
var _fl_ghost_pos := -1.0                   # where it last stopped (the walking cursor), < 0: never played
const FLAME_GHOST_DB := 0.34                # re their loop (weapon_rig.gd's: x 0.8 then x 1.3 = x 1.04)
var _fl_t := 0.0
var _fl_stop_t := -1.0
var _fl_vis_t := 0.0
var _fl_shade_t := 0.0
var _fl_mean := 0.0
var _fl_kmean := 0.0
var _fl_dir := Vector3.FORWARD
var _fl_last_c := 0.0          # the last charge heard (an abort arrives as 1 -> 0 with the charge already 0)
var _fl_lands := -1            # debug (--flamelog): the jet's landing as last logged
var _fl_tint := -1             # the fuel tier its gun model was last tinted for (-1: a fresh model)
static var _fl_av_log := OS.has_environment("GP_FLAME") or "--flamelog" in OS.get_cmdline_user_args()


func _is_flamer() -> bool:
	return gun.has("root") and is_instance_valid(gun["root"]) and String((gun["root"] as Node3D).get_meta("model", "")) == "flamer"


func _fl_list(key: String) -> Array:
	var v = gun.get(key)
	if v == null:
		return []
	return v if v is Array else [v]


func _flame_update(delta: float) -> void:
	var st := wfx & 7 if (_is_flamer() and state == 0) else 0
	var ti := (wfx >> 3) & 7
	var c := float((wfx >> 6) & 127) / 100.0
	var mz := _muzzle_pos()
	if ti != _fl_tint and _is_flamer():
		_fl_tint_gun(ti)
	if st != 0 and flame_fx == null:
		flame_fx = FlameFX.new()
		add_child(flame_fx)
		flame_fx.setup(true)
		flame_fx.source = "p%d" % peer_id
		_fl_loop = AudioStreamPlayer3D.new()
		_fl_loop.volume_db = 2.0
		_fl_loop.unit_size = 8.0
		_fl_loop.max_distance = 70.0
		add_child(_fl_loop)
		_fl_ign = AudioStreamPlayer3D.new()
		_fl_ign.unit_size = 6.0
		_fl_ign.max_distance = 70.0
		add_child(_fl_ign)
		_fl_rumble = AudioStreamPlayer3D.new()
		_fl_rumble.unit_size = 6.0
		_fl_rumble.max_distance = 70.0
		add_child(_fl_rumble)
		_fl_ghost = AudioStreamPlayer3D.new()
		_fl_ghost.unit_size = _fl_loop.unit_size
		_fl_ghost.max_distance = _fl_loop.max_distance
		add_child(_fl_ghost)
	if flame_fx == null:
		return
	if st != _fl_state:
		var was := _fl_state
		_fl_state = st
		_fl_t = 0.0
		if Sfx._snd_log:
			print("SND3D avatar %d flame %d->%d c=%.2f" % [peer_id, was, st, c])
		if st != 3 and st != 4:
			_fl_rumble_cut()                # a relight, a recharge, an abort or the meter empty: the roar stops
		if st == 1 and (was == 0 or was == 4 or was == 3):    # (3: HOT -> VENTING -> CHARGING inside one packet)
			if Sfx.sounds.has("flamer_ignite"):
				_fl_ign_play(c * 3.0)       # (a resumed charge: from where it is, as the shooter hears it)
		elif was == 1 and st != 2:
			_fl_ign_stop()                  # let go before it lit: no whoomph
		elif st == 2:
			flame_fx.set_palette(ti)
			if was == 3:
				Sfx.play3d("flamer_relight", mz, 0.0, 0.03, 70.0)
			else:
				flame_fx.burst(mz, _fl_aim())
			recoil = 1.4
			if Sfx.sounds.has("flamer_loop"):
				_fl_loop.stream = Sfx.sounds["flamer_loop"]
				_fl_loop.bus = Sfx.fx_bus()
				_fl_loop.play()
				_fl_ghost_play(was == 3)
		if was == 2 and st != 2:
			_fl_loop.stop()
			_fl_ghost_fade(0.8 if st == 3 else (0.3 if st == 4 else 0.0))    # the slap, the dry cough, an abort (at once)
			flame_fx.stop()
			flame_fx.puff_smoke(mz, _fl_dir)
			_fl_stop_t = 0.0
			Sfx.play3d("flamer_dry" if st == 4 else "flamer_stop", mz, 0.0, 0.03, 70.0)
			if st == 3:
				_fl_rumble_play()           # the slap, then the low roar until their meter is empty (2 -> 4 is the dry cough: none)
		elif was == 1 and (st == 4 or st == 0) and maxf(c, _fl_last_c) > 0.2:    # (0: aborted mid-charge, as the shooter hears it)
			Sfx.play3d("flamer_vent", mz, linear_to_db(clampf(maxf(c, _fl_last_c), 0.25, 1.0)), 0.03, 70.0)
	if st == 1:
		_fl_last_c = c
	if _fl_ghost.playing and st != 2 and (_fl_ghost_tw == null or not _fl_ghost_tw.is_valid()):
		if _fl_av_log:
			print("FLAMEAV %d STUCK ghosts st=%d" % [peer_id, st])     # debug: a guard that never should act
		_fl_ghost_end()
	_fl_t += delta
	if _fl_ign_in >= 0.0 and Engine.get_process_frames() > _fl_ign_f:
		if _fl_ign.playing:
			_fl_ign_in += delta
			_fl_ign.volume_db = linear_to_db(maxf(clampf(_fl_ign_in / 0.015, 0.0, 1.0), 0.0001))
		if _fl_ign_in >= 0.015 or not _fl_ign.playing:
			_fl_ign_in = -1.0
	if _fl_rumble_in >= 0.0 and Engine.get_process_frames() > _fl_rumble_f:
		if _fl_rumble.playing and (_fl_rumble_tw == null or not _fl_rumble_tw.is_valid()):
			_fl_rumble_in += delta
			_fl_rumble.volume_db = linear_to_db(maxf(clampf(_fl_rumble_in / 0.02, 0.0, 1.0), 0.0001))
		else:
			_fl_rumble_in = 1.0
		if _fl_rumble_in >= 0.02:
			_fl_rumble_in = -1.0
	if st == 4 and _fl_rumble.playing and (_fl_rumble_tw == null or not _fl_rumble_tw.is_valid()):
		_fl_rumble_resync(delta, 1.0 + (1.0 - c) * 1.5)
	var v := 0.0
	if st == 2:
		v = FlameEnv.value("flamer_loop", _fl_loop.get_playback_position() if _fl_loop.playing else _fl_t)
		if _fl_t < 0.35:
			v = maxf(v, FlameEnv.value("flamer_ignite", 3.0 + _fl_t))
	elif st == 1:
		v = FlameEnv.value("flamer_ignite", c * 3.0)
	elif _fl_stop_t >= 0.0:
		v = FlameEnv.value("flamer_stop", _fl_stop_t)
	_fl_mean = lerpf(_fl_mean, v, 1.0 - exp(-delta / 0.3))
	var surge := v - _fl_mean
	var k := FlameEnv.norm("flamer_loop", v) if st == 2 else 0.0     # the roar over its own range (as the shooter's rig)
	_fl_kmean = lerpf(_fl_kmean, k, 1.0 - exp(-delta / 0.3))
	# the gun: pilot, chamber glow, throat
	var pl: Node3D = gun.get("pilot")
	var pal: Dictionary = FlameFX.palette(ti)
	if pl != null:
		pl.visible = st != 2
		var sz := (1.0 + 1.4 * c + 2.0 * maxf(surge, 0.0)) if st == 1 else (1.6 if st == 3 else 1.0)
		pl.scale = Vector3.ONE * sz * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.113))
		_fl_pilot_col(pal, c, maxf(surge, 0.0) if st == 1 else 0.0)
	var ge := 0.15
	var gc := Color(0.6, 0.08, 0.02)
	if st == 1 or st == 4:
		ge = (0.15 + 3.5 * pow(c, 1.5)) * (0.75 + 0.5 * v)
		gc = gc.lerp(Color(2.2, 1.8, 0.9), c)
	elif st == 2 or st == 3:
		ge = 4.0 + 3.0 * maxf(surge, 0.0)
		gc = Color(2.2, 1.8, 0.9)
	if ti >= 4:
		gc = gc.lerp(pal["core"] * 0.7, clampf(c, 0.0, 1.0) * 0.8)     # (gold, diamond, uranium: as the shooter's own chamber)
	for g in _fl_list("chamber_glow"):
		var mat = (g as MeshInstance3D).material_override
		if mat is ShaderMaterial:
			mat.set_shader_parameter("emission", gc)
			mat.set_shader_parameter("emission_energy", ge)
	# the fire: from its muzzle toward where its owner says it stops
	if st == 2 and beam != Vector3.INF:
		var dist := mz.distance_to(beam)
		if dist > 0.05:
			_fl_dir = (beam - mz) / dist
		var hit := ((wfx >> 13) & 1) == 1          # the shooter says it lands on something (not its front reaching out)
		if _fl_av_log and int(hit) != _fl_lands:
			_fl_lands = int(hit)
			print("FLAMEAV %d lands=%s dist=%.2f t_fire=%.2f" % [peer_id, hit, dist, _fl_t])
		var hn := -_fl_dir
		if hit:
			var r := Game.raycast(beam - _fl_dir * 0.3, beam + _fl_dir * 0.3, Game.L_WORLD | Game.L_BUILD)
			if not r.is_empty():
				hn = r.normal
		flame_fx.update(mz, _fl_dir, dist, hit, beam, hn, delta, k, k - _fl_kmean, net_vel)
		recoil = maxf(recoil, 0.4 + 0.6 * k)
		# local puppets in it take the fire's colour (visual: the host already knows)
		_fl_vis_t -= delta
		if _fl_vis_t <= 0.0:
			_fl_vis_t = 0.2
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.dead:
					continue
				var to: Vector3 = e.global_position + Vector3.UP * e.s - mz
				var d := to.dot(_fl_dir)
				var in_jet: bool = d > 0.0 and d < dist + 0.35 and (to - _fl_dir * d).length() < 0.25 + 0.14 * d + 0.6
				if e.puppet and (in_jet or (hit and (e.global_position + Vector3.UP * e.s).distance_to(beam) < 1.9)):
					e.burn_visual(ti)
		_fl_shade_t -= delta
		if _fl_shade_t <= 0.0 and Net.is_host():
			_fl_shade_t = 0.5
			Net.shots_at_shades(mz, [beam])
	elif _fl_stop_t >= 0.0:
		_fl_stop_t += delta
		flame_fx.gutter(mz, _fl_dir, v, delta, net_vel)
		if _fl_stop_t > FlameEnv.length("flamer_stop") + 0.1:
			_fl_stop_t = -1.0
			flame_fx.gutter(mz, _fl_dir, 0.0, delta)


## The gun model in its fuel's tier, as the shooter sees their own (weapon_rig.gd
## _flame_looks): the sight glass in the tier's colour (it can't show the fuel left from here:
## the model's own brightness), the pilot in the fire's palette.
func _fl_tint_gun(ti: int) -> void:
	_fl_tint = ti
	var glass = gun.get("fuel_glass")
	if glass != null and is_instance_valid(glass) and (glass as MeshInstance3D).material_override is ShaderMaterial:
		var gc: Color = Color(1.0, 0.55, 0.1) if ti == 0 else FlameFX.TIER_COL[clampi(ti, 0, FlameFX.TIER_COL.size() - 1)]
		((glass as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("emission", gc)
	_fl_pilot_col(FlameFX.palette(ti), float((wfx >> 6) & 127) / 100.0, 0.0)


## The pilot's two flames (flamer.gd _pilot: two outer quads, then two of its core): the outer
## warms from the palette's pilot colour to its tip as the charge builds, the core stays.
func _fl_pilot_col(pal: Dictionary, c: float, surge: float) -> void:
	var pl: Node3D = gun.get("pilot")
	if pl == null or not is_instance_valid(pl):
		return
	var pc: Color = pal["pilot"]
	var outer: Color = pc.lerp(pal["tip"], clampf(0.35 + c * 0.75 + surge, 0.0, 1.0)) * (1.0 + 0.6 * c)
	var i := 0
	for q in pl.get_children():
		if q is MeshInstance3D and (q as MeshInstance3D).material_override is StandardMaterial3D:
			((q as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = outer if i < 2 else pc * (1.0 + 0.4 * c)
			i += 1


## The start-up, 3D (as the shooter's rig): a resumed charge fades in over 15 ms, a let-go fades
## out over 12 ms, so the screech never starts or stops with a tick.
func _fl_ign_play(from: float) -> void:
	if _fl_ign_tw != null and _fl_ign_tw.is_valid():
		_fl_ign_tw.kill()
	_fl_ign.stream = Sfx.sounds["flamer_ignite"]
	_fl_ign.bus = Sfx.fx_bus()
	var fade := from > 0.0 and not get_tree().paused
	_fl_ign.volume_db = -40.0 if fade else 0.0
	_fl_ign.play(from)
	_fl_ign_in = 0.0 if fade else -1.0     # (stepped from the next frame: the first mix is at -40 dB)
	_fl_ign_f = Engine.get_process_frames()


func _fl_ign_stop() -> void:
	_fl_ign_in = -1.0
	if not _fl_ign.playing:
		return
	if _fl_ign_tw != null and _fl_ign_tw.is_valid():
		_fl_ign_tw.kill()
	if get_tree().paused:
		_fl_ign.stop()
		return
	_fl_ign_tw = create_tween()
	_fl_ign_tw.tween_method(func(a: float) -> void: _fl_ign.volume_db = linear_to_db(maxf(a, 0.0001)), db_to_linear(_fl_ign.volume_db), 0.0, 0.012)
	_fl_ign_tw.tween_callback(_fl_ign.stop)


## The low roar after their release (flamer_rumble, its level baked to the meter: full for the
## second they stay hot, then dying with the charge, silent from 2.5 s). Played on its own player,
## not Sfx.play3d (that one varies the pitch, which would move the timing, and cannot be cut).
func _fl_rumble_play() -> void:
	if Sfx._snd_log:
		print("SND3D avatar %d flamer_rumble%s" % [peer_id, "" if Sfx.sounds.has("flamer_rumble") else " (MISSING)"])
	if not Sfx.sounds.has("flamer_rumble"):
		return
	if _fl_rumble_tw != null and _fl_rumble_tw.is_valid():
		_fl_rumble_tw.kill()
	_fl_rumble.stream = Sfx.sounds["flamer_rumble"]
	_fl_rumble.bus = Sfx.fx_bus()
	_fl_rumble.volume_db = 0.0
	_fl_rumble.pitch_scale = 1.0
	_fl_rumble.play(0.0)
	_fl_rumble_sync = 0.25
	_fl_rumble_drift = 0.0
	_fl_rumble_in = -1.0


func _fl_rumble_cut(fade: float = 0.04) -> void:
	if _fl_rumble == null or not _fl_rumble.playing:
		return
	if _fl_rumble_tw != null and _fl_rumble_tw.is_valid():
		return                          # (already fading out)
	_fl_rumble_in = -1.0
	if _fl_av_log:
		print("FLAMEAV %d roar stop pos=%.3f st=%d" % [peer_id, _fl_rumble.get_playback_position(), _fl_state])
	if fade <= 0.0 or get_tree().paused:
		_fl_rumble.stop()
		return
	_fl_rumble_tw = create_tween()
	_fl_rumble_tw.tween_method(func(a: float) -> void: _fl_rumble.volume_db = linear_to_db(maxf(a, 0.0001)), db_to_linear(_fl_rumble.volume_db), 0.0, fade)
	_fl_rumble_tw.tween_callback(_fl_rumble.stop)


## While they vent: the roar kept on their meter (1.0 s + how far it has drained; the charge comes
## in 1 % steps over the network, so only a drift over 0.1 s, twice running, is pulled back, dipped to -40 dB for the seek and faded back in over 20 ms: a hard jump would click).
func _fl_rumble_resync(delta: float, want: float) -> void:
	_fl_rumble_sync -= delta
	if _fl_rumble_sync > 0.0:
		return
	_fl_rumble_sync = 0.25
	var drift := _fl_rumble.get_playback_position() - want
	if absf(drift) > 0.1 and signf(drift) == signf(_fl_rumble_drift):
		if _fl_av_log:
			print("FLAMEAV %d roar resync drift=%.3f" % [peer_id, drift])
		_fl_rumble.volume_db = -40.0
		_fl_rumble.seek(want)
		_fl_rumble_in = 0.0
		_fl_rumble_f = Engine.get_process_frames()
		drift = 0.0
	_fl_rumble_drift = drift if absf(drift) > 0.1 else 0.0


## The ghost layer under their roar, 3D beside _fl_loop at its volume + FLAME_GHOST_DB (as the shooter's
## rig): from a walking cursor, fading up from -40 dB over 0.6 s (0.3 s on a relight; still fading out, it
## fades back up from where it is).
func _fl_ghost_play(relight: bool) -> void:
	if _fl_ghost == null or not Sfx.sounds.has("flamer_ghosts"):
		return
	if _fl_ghost_tw != null and _fl_ghost_tw.is_valid():
		_fl_ghost_tw.kill()
	var from_db := -40.0
	if _fl_ghost.playing:
		from_db = _fl_ghost.volume_db
	else:
		var pos := randf() * 28.0 if _fl_ghost_pos < 0.0 else fposmod(_fl_ghost_pos + randf_range(2.0, 7.0), 28.0)
		_fl_ghost.stream = Sfx.sounds["flamer_ghosts"]
		_fl_ghost.bus = Sfx.fx_bus()
		_fl_ghost.pitch_scale = 1.0
		_fl_ghost.volume_db = -40.0
		_fl_ghost.play(pos)
	_fl_ghost_tw = create_tween()
	_fl_ghost_tw.tween_method(func(a: float) -> void: _fl_ghost.volume_db = linear_to_db(maxf(a, 0.0001)), db_to_linear(from_db),
		db_to_linear(_fl_loop.volume_db + FLAME_GHOST_DB), 0.3 if relight else 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Their release (t 0.8: 10 dB down in 40 ms, 30 more by 0.8 s), running dry (t 0.3: 40 dB in 0.3 s) or
## an abort (t 0: at once); then it stops and keeps its place.
func _fl_ghost_fade(t: float) -> void:
	if _fl_ghost == null or not _fl_ghost.playing:
		return
	if _fl_ghost_tw != null and _fl_ghost_tw.is_valid():
		_fl_ghost_tw.kill()
	if t <= 0.0 or get_tree().paused:
		_fl_ghost_end()
		return
	var v := _fl_ghost.volume_db
	_fl_ghost_tw = create_tween()
	if t > 0.5:
		_fl_ghost_tw.tween_property(_fl_ghost, "volume_db", v - 10.0, 0.04)
	_fl_ghost_tw.tween_property(_fl_ghost, "volume_db", v - 40.0, t - 0.04 if t > 0.5 else t)
	_fl_ghost_tw.tween_callback(_fl_ghost_end)


func _fl_ghost_end() -> void:
	if _fl_ghost != null and _fl_ghost.playing:
		_fl_ghost_pos = _fl_ghost.get_playback_position()
		_fl_ghost.stop()


func _fl_aim() -> Vector3:
	if gun.has("muzzle") and is_instance_valid(gun["muzzle"]):
		return -(gun["muzzle"] as Node3D).global_basis.z.normalized()
	return -global_basis.z
