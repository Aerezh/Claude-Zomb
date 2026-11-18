extends StaticBody3D
## The gun shop: a long military crate. Press E and the lid swings open,
## revealing the guns bedded inside. Buy one and you lift it out of the box.

const Models = preload("res://scripts/weapon_models.gd")
const Kit = preload("res://scripts/props_kit.gd")
const Merge = preload("res://scripts/merge_parts.gd")
const SHOP_ITEMS := [1, 2, 3, 4, 5, 6, 7, 8, 9]
# The guns in the foam are made once a round is on and you're near, a gun or so a frame (the
# first time, each is tens of milliseconds: its builder script compiled, its models read in):
# all nine at once was a ~450 ms frame as the level came up, the menu behind it included.
# 12 m: on every map you start (and respawn) 4.6 to 7.4 m from it, so the build starts with the
# round; from the edge of the range, at a sprint, the lid is ~1.4 s away, and the build takes
# ~0.4 s on a slow machine. Opening it first (or anything else needing a gun) makes the rest at once.
const BUILD_RANGE := 12.0
const BUILD_BUDGET_MS := 4.0

var lid: Node3D
var light: OmniLight3D
var open := false
var displays := {}
var lifting: Array = []
var built := false        # every gun in the foam made (they come a gun or so a frame, see BUILD_RANGE)
var made := 0             # how many of SHOP_ITEMS have theirs
var armed := false        # in range for a frame already (the first one is left to the round's start)
var asked := {}           # builder scripts loading on a worker thread, not yet collected
var shown := false        # the guns are drawn only while the lid is up (closed, they can't be seen)


func _ready() -> void:
	add_to_group("weapon_crate")
	collision_layer = Game.L_WORLD
	var olive := Art.mat("wood", Color(0.62, 0.74, 0.4), 2, 1.5)          # olive-drab paint over planks
	var olive_dk := Art.mat("wood", Color(0.45, 0.55, 0.3), 2, 1.5)
	var wood := Art.mat("darkwood", Color(1.2, 1.1, 1.0), 2, 1.5)
	var foam := Art.mat("cloth", Color(0.25, 0.25, 0.25), 2, 2.0)
	var metal := Art.mat("gunmetal", Color.WHITE, 2, 2.0)
	var L := 2.0
	var W := 0.8
	var H := 0.55
	_box(Vector3(L, 0.06, W), Vector3(0, 0.03, 0), wood)
	_box(Vector3(L, H, 0.05), Vector3(0, H * 0.5, W * 0.5 - 0.025), olive)
	_box(Vector3(L, H, 0.05), Vector3(0, H * 0.5, -W * 0.5 + 0.025), olive)
	_box(Vector3(0.05, H, W), Vector3(L * 0.5 - 0.025, H * 0.5, 0), olive)
	_box(Vector3(0.05, H, W), Vector3(-L * 0.5 + 0.025, H * 0.5, 0), olive)
	_box(Vector3(L - 0.1, 0.06, W - 0.1), Vector3(0, H - 0.2, 0), foam)
	var rope := Art.mat("cloth", Color(0.62, 0.55, 0.4), 2, 3.0)
	var steel := Art.mat("gunmetal", Color(0.55, 0.55, 0.58), 2, 2.0)
	for x in [-0.7, 0.7]:
		Kit.latch(self, Vector3(x, H - 0.1, W * 0.5), Vector3.BACK, metal)
	# raised battens round the sides, steel caps on the corners, rope handles at the ends
	for z in [W * 0.5, -W * 0.5]:
		var n := 1.0 if z > 0 else -1.0
		for y in [0.1, H - 0.1]:
			_box(Vector3(L - 0.12, 0.07, 0.022), Vector3(0, y, z + n * 0.011), olive_dk)
		for x in [-0.42, 0.42]:
			_box(Vector3(0.07, H - 0.27, 0.022), Vector3(x, H * 0.5, z + n * 0.011), olive_dk)
	Kit.corner_caps(self, Vector3(0, H * 0.5, 0), Vector3(L, H, W), steel, metal)
	for x in [L * 0.5, -L * 0.5]:
		Kit.rope_handle(self, Vector3(x, H * 0.62, 0), Vector3.RIGHT * signf(x), Vector3.BACK, rope, steel)
	# stencil plate
	var plate := Art.mat("white", Color(0.72, 0.68, 0.5), 2)
	var ink := Art.mat("white", Color(0.08, 0.08, 0.06), 2)
	_box(Vector3(0.7, 0.16, 0.01), Vector3(0, H * 0.5, W * 0.5 + 0.026), plate)
	# stencilled markings: a line of block characters and a lot number under it
	for k in 7:
		_box(Vector3(0.055, 0.05, 0.004), Vector3(-0.23 + k * 0.077, H * 0.5 + 0.03, W * 0.5 + 0.033), ink)
	for k in 10:
		_box(Vector3(0.022, 0.025, 0.004), Vector3(-0.17 + k * 0.038, H * 0.5 - 0.035, W * 0.5 + 0.033), ink)
	# hinged lid along the back edge
	lid = Node3D.new()
	add_child(lid)
	lid.position = Vector3(0, H, -W * 0.5)
	_box(Vector3(L + 0.04, 0.06, W + 0.04), Vector3(0, 0.03, W * 0.5), olive, lid)
	_box(Vector3(0.7, 0.01, 0.16), Vector3(0, 0.065, W * 0.5), Art.mat("white", Color(0.72, 0.68, 0.5), 2), lid)
	for k in 6:
		_box(Vector3(0.06, 0.004, 0.06), Vector3(-0.19 + k * 0.077, 0.072, W * 0.5), Art.mat("white", Color(0.08, 0.08, 0.06), 2), lid)
	for x in [-0.75, 0.75]:
		_box(Vector3(0.08, 0.025, W), Vector3(x, 0.07, W * 0.5), olive_dk, lid)          # battens across the lid
	for z in [0.03, W - 0.03]:
		_box(Vector3(L + 0.02, 0.025, 0.05), Vector3(0, 0.07, z), olive_dk, lid)
	for x in [-0.55, 0.55]:
		Kit.part(lid, Vector3(0.14, 0.02, 0.05), Vector3(x, 0.0, -0.01), steel)       # hinges
		Kit.rod(lid, Vector3(x - 0.07, 0.0, -0.03), Vector3(x + 0.07, 0.0, -0.03), 0.012, steel, 8)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(L, H, W)
	cs.shape = bs
	cs.position.y = H * 0.5
	add_child(cs)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 0.0
	light.omni_range = 3.0
	add_child(light)
	light.position = Vector3(0, H + 0.3, 0.1)
	# a small hanging lantern so you can find the shop in the dark
	var lamp := Node3D.new()
	add_child(lamp)
	lamp.position = Vector3(L * 0.5 - 0.12, H + 0.06, W * 0.5 - 0.12)
	Kit.lantern(lamp, Vector3.ZERO, Art.mat("rust", Color(0.6, 0.55, 0.5), 2, 2.0), Art.lamp_mat, 1.0)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.75, 0.45)
	ll.light_energy = 0.9
	ll.omni_range = 4.5
	add_child(ll)
	ll.position = lamp.position + Vector3.UP * 0.1
	# one mesh per material for the box and one for the lid (it swings as a whole)
	Merge.merge(self, [lid])
	Merge.merge(lid)


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Art.bevel_box(size)
	mi.material_override = m
	(parent if parent else self).add_child(mi)
	mi.position = pos
	return mi


## Gun i's own builder, where Models.build loads it from: the bigger part of a gun's first build
## is reading and compiling that, so it's done on a worker thread while the guns before it are made.
func _builder(i: int) -> String:
	return "res://scripts/guns/%s.gd" % Game.player.rig.DEFS[i]["model"]


func _ask_builders() -> void:
	for i in SHOP_ITEMS:
		var path := _builder(i)
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path) == OK:
			asked[path] = true


## The rest of the guns in the foam, now.
func _build_displays() -> void:
	_build_step(INF)


## Guns for the foam, in order, until budget_ms has gone (always at least one, unless the next
## one's builder is still compiling and there's time to wait for it).
func _build_step(budget_ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	var rig = Game.player.rig
	while made < SHOP_ITEMS.size():
		var i: int = SHOP_ITEMS[made]
		var path := _builder(i)
		if asked.has(path):
			if budget_ms < INF and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			ResourceLoader.load_threaded_get(path)      # (waits for it, when there's no time to)
			asked.erase(path)
		var k := made
		made += 1
		var holder := Node3D.new()
		add_child(holder)
		var col := k % 2
		var row := k / 2
		holder.position = Vector3(-0.48 + col * 0.95, 0.4, -0.3 + row * 0.15)
		holder.rotation = Vector3(0, PI * 0.5, PI * 0.5)
		holder.scale = Vector3.ONE * 0.75
		var m: Dictionary = Models.build(rig.DEFS[i]["model"], holder, false, 0.1)
		displays[i] = {"holder": holder, "base": holder.position, "model": m}
		if Time.get_ticks_usec() - t0 >= budget_ms * 1000.0:
			break
	built = made >= SHOP_ITEMS.size()
	refresh()


func refresh() -> void:
	var rig = Game.player.rig
	for i in displays:
		var d: Dictionary = displays[i]
		if not lifting_has(i):
			(d["holder"] as Node3D).visible = shown and not rig.is_owned(i)


func lifting_has(i: int) -> bool:
	for l in lifting:
		if l["i"] == i:
			return true
	return false


func get_interact_text(_p: Node) -> String:
	return "Weapon Crate\n[E] Open the crate"


func has_hold() -> bool:
	return false


func interact(_p: Node) -> void:
	if not built:
		_build_displays()
	set_open(true)
	Game.hud.open_shop("weapons", self)


func set_open(on: bool) -> void:
	if on != open:
		Sfx.play3d("door", global_position + Vector3.UP * 0.6, 0.0, 0.1)
	open = on


func on_shop_closed() -> void:
	set_open(false)


## Called after a purchase: the gun lifts out of the foam and flies to the player.
func take_out(i: int) -> void:
	if not built:
		_build_displays()
	if not displays.has(i):
		return
	lifting.append({"i": i, "t": 0.0})
	(displays[i]["holder"] as Node3D).visible = true


func _process(delta: float) -> void:
	if not built and Game.player != null:
		if open or lid.rotation.x < -0.05:
			_build_displays()       # the lid's up and they aren't all made: no time left
		elif Game.started and Game.player.global_position.distance_to(global_position) < BUILD_RANGE:
			if armed:
				_build_step(BUILD_BUDGET_MS)
			else:
				_ask_builders()
			armed = true
	var target := -1.85 if open else 0.0
	lid.rotation.x = lerpf(lid.rotation.x, target, 1.0 - exp(-7.0 * delta))
	if shown != (open or lid.rotation.x < -0.05):
		shown = not shown
		refresh()
	light.light_energy = lerpf(light.light_energy, 1.4 if open else 0.0, 1.0 - exp(-6.0 * delta))
	for l in lifting.duplicate():
		l["t"] += delta
		var t: float = l["t"]
		var d: Dictionary = displays[l["i"]]
		var h: Node3D = d["holder"]
		var base: Vector3 = d["base"]
		if t < 0.6:
			h.position = base + Vector3.UP * (t / 0.6) * 0.7
			h.rotation = Vector3(0, PI * 0.5 + t * 2.0, PI * 0.5 * (1.0 - t / 0.6))
		else:
			var k := clampf((t - 0.6) / 0.35, 0.0, 1.0)
			var to_p: Vector3 = to_local(Game.player.camera.global_position)
			h.position = (base + Vector3.UP * 0.7).lerp(to_p, k)
			h.scale = Vector3.ONE * 0.75 * (1.0 - k * 0.8)
		if t > 0.95:
			h.visible = false
			h.position = base
			h.scale = Vector3.ONE * 0.75
			h.rotation = Vector3(0, PI * 0.5, PI * 0.5)
			lifting.erase(l)
