extends "res://scripts/buildables/buildable.gd"
## Ammo crate: take ammo from it, refill it by hand with the loading minigame.

var ammo := 200
var ammo_max := 400
var refill_step := 16
var ammo_label := "ROUNDS"
var rounds_vis: Array[MeshInstance3D] = []
var rounds_nodes: Array[Node3D] = []


func _build() -> void:
	display_name = "Ammo Crate"
	max_hp = 250.0
	mat_kind = "metal"
	# a military ammunition crate: painted planks on skids, end cleats, steel
	# corner caps, rope handles, stencilling, and the lid propped open on its
	# hinge so you can see the rounds in the tray (they run down as it empties)
	var paint := Art.mat("wood", Color(0.42, 0.47, 0.3), 1, 2.2)
	var seam := Art.mat("darkwood", Color(0.45, 0.45, 0.4), 2, 1.0)
	var cleat := Art.mat("wood", Color(0.36, 0.41, 0.26), 1, 2.5)
	var steel := Art.mat("gunmetal", Color(0.8, 0.8, 0.8), 2, 2.0)
	var rope := Art.mat("cloth", Color(0.78, 0.68, 0.48), 2, 3.0)
	var inside := Art.mat("darkwood", Color(0.5, 0.45, 0.4), 2, 1.5)
	var brass := Art.mat("white", Color(0.8, 0.6, 0.25), 2)
	var copper := Art.mat("white", Color(0.7, 0.35, 0.18), 2)
	var card := Art.mat("cloth", Color(0.62, 0.55, 0.38), 2, 2.0)
	var yellow := Art.mat("white", Color(0.75, 0.68, 0.3), 2)
	var L := 0.95
	var D := 0.55
	var H := 0.44
	var y0 := 0.05
	# skids and body
	for z in [-0.19, 0.19]:
		add_box(Vector3(L - 0.04, 0.05, 0.07), Vector3(0, 0.025, z), cleat)
	add_box(Vector3(L, H, D), Vector3(0, y0 + H * 0.5, 0), paint)
	for yy in [y0 + H * 0.36, y0 + H * 0.7]:
		add_box(Vector3(L + 0.004, 0.008, D + 0.004), Vector3(0, yy, 0), seam)          # plank seams
	# end cleats (a frame on each end) and steel corner caps
	for sx in [-1.0, 1.0]:
		var ex: float = sx * (L * 0.5 + 0.012)
		for z in [-D * 0.5 + 0.04, D * 0.5 - 0.04]:
			add_box(Vector3(0.025, H, 0.07), Vector3(ex, y0 + H * 0.5, z), cleat)
		for yy in [y0 + 0.035, y0 + H - 0.035]:
			add_box(Vector3(0.025, 0.07, D - 0.08), Vector3(ex, yy, 0), cleat)
		# rope handle: two blocks and a sagging loop between them
		for z in [-0.09, 0.09]:
			add_box(Vector3(0.05, 0.06, 0.05), Vector3(ex + sx * 0.03, y0 + H * 0.62, z), cleat)
		var pts := [Vector3(0, 0, -0.09), Vector3(0, -0.06, -0.06), Vector3(0, -0.08, 0.0), Vector3(0, -0.06, 0.06), Vector3(0, 0, 0.09)]
		for k in 4:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var mid: Vector3 = Vector3(ex + sx * 0.055, y0 + H * 0.62, 0) + (a + b) * 0.5
			var d: Vector3 = b - a
			add_cyl(0.011, d.length() + 0.01, mid, rope, Vector3(atan2(d.z, d.y), 0, 0))   # cylinder axis along the rope
		for z in [-1.0, 1.0]:
			for yy in [y0 + 0.02, y0 + H - 0.02]:
				add_box(Vector3(0.05, 0.05, 0.05), Vector3(sx * (L * 0.5 + 0.005), yy, z * (D * 0.5 + 0.005) - z * 0.02), steel)
	# stencilling on the front (-z) and a yellow band
	add_box(Vector3(L * 0.7, 0.03, 0.004), Vector3(0, y0 + H * 0.84, -D * 0.5 - 0.003), yellow)
	var st := Label3D.new()
	st.text = "CARTRIDGES 7.62MM\nBALL M80\n1200 CTGS"
	st.font_size = 40
	st.pixel_size = 0.0019
	st.modulate = Color(0.85, 0.78, 0.45, 0.9)
	st.outline_size = 0
	st.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	st.shaded = true
	visual.add_child(st)
	st.position = Vector3(0, y0 + H * 0.45, -D * 0.5 - 0.004)
	st.rotation.y = PI
	# inside: the floor of the tray, cartridge boxes, and the rounds
	add_box(Vector3(L - 0.06, 0.02, D - 0.06), Vector3(0, y0 + H - 0.06, 0), inside)
	for k in 3:
		add_box(Vector3(0.18, 0.06, 0.12), Vector3(-0.28 + k * 0.2, y0 + H - 0.02, 0.14), card)
		add_box(Vector3(0.12, 0.004, 0.124), Vector3(-0.28 + k * 0.2, y0 + H + 0.012, 0.14), Art.mat("white", Color(0.45, 0.4, 0.25), 2))   # the label band
	for row in 2:
		for i in 10:
			var x := -0.38 + i * 0.075
			var z := -0.16 + row * 0.07
			var r := Node3D.new()
			visual.add_child(r)
			r.position = Vector3(x, y0 + H - 0.05, z)
			var case := add_cyl(0.011, 0.075, Vector3(0, 0.0375, 0), brass, Vector3.ZERO, r, 6)
			add_cyl(0.008, 0.025, Vector3(0, 0.087, 0), copper, Vector3.ZERO, r, 6)          # the bullet
			rounds_vis.append(case)
			rounds_nodes.append(r)
	# the lid, hinged along the back edge and propped open
	var lid := Node3D.new()
	visual.add_child(lid)
	lid.position = Vector3(0, y0 + H, D * 0.5)
	lid.rotation.x = 1.95
	add_box(Vector3(L + 0.02, 0.04, D + 0.02), Vector3(0, 0.02, -D * 0.5), paint, Vector3.ZERO, lid)
	for z in [-0.08, -D + 0.08]:
		add_box(Vector3(L + 0.025, 0.02, 0.07), Vector3(0, 0.045, z), cleat, Vector3.ZERO, lid)
	add_box(Vector3(0.44, 0.004, 0.16), Vector3(0, 0.044, -D * 0.5), Art.mat("white", Color(0.6, 0.6, 0.45), 2), Vector3.ZERO, lid)   # stencil plate
	var lt := Label3D.new()
	lt.text = "AMMUNITION"
	lt.font_size = 36
	lt.pixel_size = 0.0011
	lt.modulate = Color(0.2, 0.2, 0.15)
	lt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lid.add_child(lt)
	lt.position = Vector3(0, 0.0475, -D * 0.5)
	lt.rotation = Vector3(-PI * 0.5, 0, 0)
	# hasps hanging off the front
	for x in [-0.3, 0.3]:
		add_box(Vector3(0.05, 0.08, 0.012), Vector3(x, y0 + H - 0.05, -D * 0.5 - 0.008), steel)
		add_box(Vector3(0.03, 0.03, 0.02), Vector3(x, y0 + H - 0.1, -D * 0.5 - 0.012), steel)
	add_shape(Vector3(0.95, 0.56, 0.55), Vector3(0, 0.28, 0))


func _on_placed() -> void:
	_update_vis()


## (the rounds run down as it empties: they stay separate)
func _merge_skip() -> Array:
	return rounds_nodes


func _update_vis() -> void:
	var n := int(ceil(float(ammo) / ammo_max * rounds_vis.size()))
	for i in rounds_nodes.size():
		rounds_nodes[i].visible = i < n


func add_ammo(n: int) -> bool:
	var full := ammo + n >= ammo_max
	change_ammo(n)
	return full


func get_interact_text(p: Node) -> String:
	var t := "%s  [%d/%d]\n[E] Take ammo    [Hold E] Refill crate" % [display_name, ammo, ammo_max]
	if ammo <= 0:
		t = "%s  EMPTY\n[Hold E] Refill crate" % display_name
	return t


func has_hold() -> bool:
	return true


func interact(p: Node) -> void:
	var taken: int = p.rig.resupply(ammo)
	if taken > 0:
		change_ammo(-taken)
		Sfx.play("reload", -2.0)
		Game.hud.toast("+ammo  (%d rounds taken)" % taken)
	elif ammo <= 0:
		Sfx.play("empty")
		Game.hud.toast("Crate is empty - hold E to refill it")
	else:
		Game.hud.toast("Ammo already full")


func interact_hold(p: Node) -> void:
	Game.hud.start_minigame(self, "LOAD AMMO CRATE")
