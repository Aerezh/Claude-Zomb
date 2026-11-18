extends RefCounted
## Small hardware for the PS2 props (shop crate, ammo crate, bench, altar):
## the bits that make a box read as a made thing. Every part is a plain mesh
## child of `parent` (no collision); positions are in the parent's space.

static func part(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos
	mi.rotation = rot
	return mi


static func rod(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = Game.segs(sides)
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	parent.add_child(mi)
	var d := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, d)) if absf(d.dot(Vector3.UP)) < 0.999 else (Basis() if d.y > 0 else Basis(Vector3.RIGHT, PI))
	mi.position = (a + b) * 0.5
	return mi


## A round bolt head on a face (normal = the way the face looks).
static func bolt(parent: Node3D, pos: Vector3, normal: Vector3, mat: Material, r: float = 0.011) -> void:
	rod(parent, pos - normal * 0.004, pos + normal * 0.006, r, mat, 6)


## Steel caps over all eight corners of a box (centre `c`, size `s`): three
## small plates round each corner, with a bolt in each.
static func corner_caps(parent: Node3D, c: Vector3, s: Vector3, mat: Material, bolt_mat: Material, g: float = 0.09, t: float = 0.008) -> void:
	var h := s * 0.5
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var k := Vector3(sx, sy, sz)
				var corner := c + h * k
				for ax in 3:
					var size := Vector3(g, g, g)
					size[ax] = t
					var pos := corner - k * g * 0.5
					pos[ax] = corner[ax] + k[ax] * t * 0.5
					part(parent, size, pos, mat)
					var n := Vector3.ZERO
					n[ax] = k[ax]
					bolt(parent, pos + n * t * 0.5 - (k - n) * g * 0.12, n, bolt_mat, 0.008)


## A rope handle on an end face: two steel loops and a sagging rope between.
static func rope_handle(parent: Node3D, centre: Vector3, normal: Vector3, along: Vector3, rope: Material, steel: Material, w: float = 0.22) -> void:
	var a := centre - along * w * 0.5
	var b := centre + along * w * 0.5
	for p in [a, b]:
		part(parent, Vector3(0.045, 0.06, 0.045) * (Vector3.ONE - normal.abs() * 0.7), p + normal * 0.012, steel)
	var out := normal * 0.05
	var sag := Vector3.DOWN * 0.07
	var pts := [a + normal * 0.02, a + out + sag * 0.6 + along * w * 0.12, centre + out + sag, b + out + sag * 0.6 - along * w * 0.12, b + normal * 0.02]
	for i in pts.size() - 1:
		rod(parent, pts[i], pts[i + 1], 0.012, rope, 8)


## A hasp latch over a lid edge: a back plate, the hasp and a staple.
static func latch(parent: Node3D, pos: Vector3, normal: Vector3, mat: Material) -> void:
	var flat := Vector3.ONE - normal.abs()
	part(parent, (Vector3(0.09, 0.06, 0.09) * flat + normal.abs() * 0.008), pos + normal * 0.004, mat)
	part(parent, (Vector3(0.05, 0.11, 0.05) * flat + normal.abs() * 0.01), pos + normal * 0.012 + Vector3.UP * 0.04, mat)
	rod(parent, pos + normal * 0.012 + Vector3.UP * 0.075, pos + normal * 0.04 + Vector3.UP * 0.075, 0.008, mat, 6)


## A raised wooden batten from a to b (a strip of plank on a face).
static func batten(parent: Node3D, a: Vector3, b: Vector3, w: float, t: float, normal: Vector3, mat: Material) -> void:
	var d := b - a
	var size := d.abs() + (Vector3.ONE - d.normalized().abs()) * w
	size -= normal.abs() * (size * normal.abs()) - normal.abs() * t
	part(parent, size, (a + b) * 0.5 + normal * t * 0.5, mat)


## A caged hurricane lantern: base, glass, wire cage, cap and bail handle.
## Returns the glass (to glow).
static func lantern(parent: Node3D, pos: Vector3, frame: Material, glass: Material, s: float = 1.0) -> MeshInstance3D:
	rod(parent, pos, pos + Vector3.UP * 0.03 * s, 0.055 * s, frame, 12)                          # the fount
	var g := rod(parent, pos + Vector3.UP * 0.03 * s, pos + Vector3.UP * 0.15 * s, 0.038 * s, glass, 12)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var o := Vector3(cos(a), 0, sin(a)) * 0.048 * s
		rod(parent, pos + o + Vector3.UP * 0.03 * s, pos + o + Vector3.UP * 0.16 * s, 0.004 * s, frame, 4)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012 * s
	cm.bottom_radius = 0.05 * s
	cm.height = 0.045 * s
	cm.radial_segments = Game.segs(10)
	cm.rings = 1
	cap.mesh = cm
	cap.material_override = frame
	parent.add_child(cap)
	cap.position = pos + Vector3.UP * 0.18 * s
	# the bail handle: a wire arch
	var prev := pos + Vector3(-0.05 * s, 0.17 * s, 0)
	for i in range(1, 7):
		var t := float(i) / 6.0
		var p := pos + Vector3(lerpf(-0.05, 0.05, t) * s, (0.17 + sin(PI * t) * 0.08) * s, 0)
		rod(parent, prev, p, 0.003 * s, frame, 4)
		prev = p
	return g
