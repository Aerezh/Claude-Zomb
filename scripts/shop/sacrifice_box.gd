extends StaticBody3D

const Kit = preload("res://scripts/props_kit.gd")
const Merge = preload("res://scripts/merge_parts.gd")
## The sacrifice box: a black box carved with dark sigils that glow a dull
## red. Give it one of your guns and it gives back a little of what the gun
## (and everything you bolted onto it) cost - a random 5-20%. You can only
## carry three guns, so this is how you make room.

var glow: OmniLight3D
var sigil_mat: StandardMaterial3D
var t := 0.0
var flare := 0.0


func _ready() -> void:
	collision_layer = Game.L_WORLD
	var wood := Art.mat("darkwood", Color(0.35, 0.3, 0.3), 2, 1.5)
	var iron := Art.mat("gunmetal", Color(0.45, 0.42, 0.42), 2, 2.0)
	sigil_mat = StandardMaterial3D.new()
	sigil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sigil_mat.albedo_color = Color(0.55, 0.04, 0.05)
	var W := 0.9
	var D := 0.6
	var H := 0.7
	_box(Vector3(W, H, D), Vector3(0, H * 0.5, 0), wood)                     # the box
	_box(Vector3(W + 0.06, 0.06, D + 0.06), Vector3(0, H + 0.03, 0), wood)   # lid
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.06, H + 0.08, 0.06), Vector3(sx * W * 0.5, (H + 0.08) * 0.5, sz * D * 0.5), iron)   # iron corners
	_box(Vector3(W + 0.08, 0.05, 0.05), Vector3(0, H * 0.35, D * 0.5 + 0.01), iron)    # bands
	_box(Vector3(W + 0.08, 0.05, 0.05), Vector3(0, H * 0.35, -D * 0.5 - 0.01), iron)
	# rivets along the bands and up the corners
	for face in [1.0, -1.0]:
		for k in 6:
			Kit.bolt(self, Vector3(-W * 0.4 + k * W * 0.16, H * 0.35, face * (D * 0.5 + 0.035)), Vector3(0, 0, face), iron, 0.01)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for k in 3:
				Kit.bolt(self, Vector3(sx * W * 0.5, 0.12 + k * 0.24, sz * (D * 0.5 + 0.03)), Vector3(0, 0, sz), iron, 0.009)
	# a heavy ring pull on each end, hanging from an iron plate
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.012, 0.09, 0.09), Vector3(sx * (W * 0.5 + 0.006), H * 0.75, 0), iron)
		var tor := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.045
		tm.outer_radius = 0.06
		tm.rings = 16
		tm.ring_segments = 8
		tor.mesh = tm
		tor.material_override = iron
		add_child(tor)
		tor.position = Vector3(sx * (W * 0.5 + 0.02), H * 0.7, 0)
		tor.rotation = Vector3(0, 0, PI * 0.5 + sx * 0.25)
	# sigils: an inverted triangle in a circle on the front and back, a crossed
	# circle on each end, a star of lines on the lid
	for face in [1.0, -1.0]:
		var c := Vector3(0, H * 0.58, face * (D * 0.5 + 0.004))
		_ring(c, 0.17, Vector3(0, 0, 1), 24)
		var tri := [Vector2(-0.13, 0.08), Vector2(0.13, 0.08), Vector2(0, -0.15)]
		for k in 3:
			_line(c + Vector3(tri[k].x, tri[k].y, 0), c + Vector3(tri[(k + 1) % 3].x, tri[(k + 1) % 3].y, 0), Vector3(0, 0, 1))
		_line(c + Vector3(0, -0.15, 0), c + Vector3(0, -0.25, 0), Vector3(0, 0, 1))
		_line(c + Vector3(-0.05, -0.21, 0), c + Vector3(0.05, -0.21, 0), Vector3(0, 0, 1))
	for face in [1.0, -1.0]:
		var c := Vector3(face * (W * 0.5 + 0.004), H * 0.55, 0)
		_ring(c, 0.13, Vector3(1, 0, 0), 20)
		_line(c + Vector3(0, 0.13, 0), c + Vector3(0, -0.13, 0), Vector3(1, 0, 0))
		_line(c + Vector3(0, 0, 0.13), c + Vector3(0, 0, -0.13), Vector3(1, 0, 0))
	var top := Vector3(0, H + 0.062, 0)
	for k in 5:
		var a0 := PI * 0.5 + k * TAU / 5.0
		var a1 := PI * 0.5 + ((k + 2) % 5) * TAU / 5.0
		_line(top + Vector3(cos(a0), 0, sin(a0)) * 0.22, top + Vector3(cos(a1), 0, sin(a1)) * 0.22, Vector3.UP)
	_ring(top, 0.25, Vector3.UP, 28)
	# two candles on the lid, guttering
	for sx in [-0.34, 0.34]:
		var cp := Vector3(sx, H + 0.06, D * 0.3)
		var wax := Art.mat("white", Color(0.75, 0.7, 0.6), 2)
		var hgt: float = 0.12 + (0.04 if sx < 0 else 0.0)
		Kit.rod(self, cp, cp + Vector3.UP * hgt, 0.022, wax, 12)                          # a round candle
		for k in 4:                                                                       # wax run down its side
			var a: float = k * 1.7 + sx
			Kit.rod(self, cp + Vector3(cos(a) * 0.022, hgt - 0.005, sin(a) * 0.022), cp + Vector3(cos(a) * 0.024, hgt * (0.35 + 0.15 * k), sin(a) * 0.024), 0.006, wax, 6)
		Kit.rod(self, cp - Vector3.UP * 0.002, cp + Vector3.UP * 0.008, 0.04, wax, 12)   # a pool of wax at its foot
		Kit.rod(self, cp + Vector3.UP * hgt, cp + Vector3.UP * (hgt + 0.012), 0.002, Art.mat("white", Color(0.05, 0.05, 0.05), 2), 4)   # the wick
		var fl := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.5
		fm.height = 1.0
		fm.radial_segments = 10
		fm.rings = 5
		fl.mesh = fm
		fl.material_override = Art.mat("white", Color(1.0, 0.6, 0.2), 2, 1.0, Color(2.0, 0.9, 0.3))
		add_child(fl)
		fl.position = cp + Vector3.UP * (hgt + 0.03)
		fl.scale = Vector3(0.016, 0.04, 0.016)                                            # a teardrop flame
	glow = OmniLight3D.new()
	glow.light_color = Color(0.9, 0.12, 0.08)
	glow.light_energy = 0.8
	glow.omni_range = 3.2
	add_child(glow)
	glow.position = Vector3(0, H + 0.4, 0.3)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(W, H + 0.08, D)
	cs.shape = bs
	cs.position.y = (H + 0.08) * 0.5
	add_child(cs)
	# one mesh per material (the sigils keep sigil_mat, so they still pulse and flare)
	Merge.merge(self)


func _box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = m
	add_child(mi)
	mi.position = pos
	return mi


## A carved line, glowing, flat on the face whose normal is `n`.
func _line(a: Vector3, b: Vector3, n: Vector3) -> void:
	var d := b - a
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(Vector3(0.018, d.length() + 0.012, 0.004))
	mi.material_override = sigil_mat
	add_child(mi)
	var y := d.normalized()
	var z := n.normalized()
	var x := y.cross(z).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


func _ring(c: Vector3, r: float, n: Vector3, segs: int) -> void:
	var u := (Vector3.UP if absf(n.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var v := n.cross(u).normalized()
	for k in segs:
		var a0 := k * TAU / segs
		var a1 := (k + 1) * TAU / segs
		_line(c + (u * cos(a0) + v * sin(a0)) * r, c + (u * cos(a1) + v * sin(a1)) * r, n)


func get_interact_text(_p: Node) -> String:
	return "Sacrifice Box\n[E] Offer a gun (get back 5-20% of what it cost)"


func has_hold() -> bool:
	return false


func interact(_p: Node) -> void:
	Sfx.play3d_pitched(Sfx.pick("swhisper"), global_position + Vector3.UP, -8.0, 0.7, 0.05, 12.0)
	Game.hud.open_shop("sacrifice", self)


func on_shop_closed() -> void:
	pass


## The box took something: a red flare and a low, swallowed sound.
func consumed() -> void:
	flare = 1.0
	Sfx.play3d_pitched(Sfx.pick("sblink"), global_position + Vector3.UP * 0.8, 2.0, 0.55, 0.05, 25.0)
	Sfx.play3d_pitched(Sfx.pick("swhisper"), global_position + Vector3.UP * 0.8, -2.0, 0.6, 0.05, 15.0)
	Fx.particles(global_position + Vector3.UP * 0.85, Vector3.UP, Color(0.9, 0.1, 0.08), 24, 2.0, 50.0, 0.8, 0.05, -1.0, true)
	Fx.flash_light(global_position + Vector3.UP * 1.0, Color(1.0, 0.1, 0.05), 5.0, 6.0, 0.4)


func _process(delta: float) -> void:
	t += delta
	flare = maxf(flare - delta * 0.8, 0.0)
	var k := 0.75 + 0.15 * sin(t * 1.3) + 0.1 * sin(t * 7.7) + flare * 2.5
	glow.light_energy = 0.8 * k
	sigil_mat.albedo_color = Color(0.55, 0.04, 0.05) * (0.8 + 0.35 * sin(t * 1.3) + flare * 3.0)
