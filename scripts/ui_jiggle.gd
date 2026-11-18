extends Node
## Springs for the whole UI, so it moves with the gunplay. Every HUD element
## hangs on a damped spring: the HUD lags behind your aim and swings back,
## kicks up with each shot (harder for heavier guns), jolts when you're hit or
## land, and individual readouts pop when they change. Menu panels drop in
## with an overshoot, and every button wobbles when you point at it and
## squashes when you press it.
##
## Anchored HUD controls are moved through their offsets (so their layout is
## kept); controls inside containers (buttons, cards) use scale and rotation
## about their centre, which containers leave alone between sorts.

class Body:
	var c: Control
	var base := [0.0, 0.0, 0.0, 0.0]   # offset_left, top, right, bottom at rest
	var move := true                    # anchored: offsets move; in a container: only scale/rotation
	var follow := 1.0                   # how much of the shared HUD sway it takes
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var r := 0.0
	var rv := 0.0
	var s := 0.0                        # scale offset (0 = 1x)
	var sv := 0.0
	var k := 220.0
	var damp := 14.0

	func settled() -> bool:
		return p.length() < 0.05 and v.length() < 0.5 and absf(r) < 0.001 and absf(rv) < 0.01 and absf(s) < 0.001 and absf(sv) < 0.01


var bodies: Array = []
var sway := Vector2.ZERO        # the shared HUD offset (lags the camera)
var sway_v := Vector2.ZERO
var enabled := true


## Hang an anchored HUD control on a spring (its current offsets are its rest).
func add(c: Control, follow: float = 1.0, k: float = 220.0, damp: float = 14.0) -> Body:
	var b := Body.new()
	b.c = c
	b.base = [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom]
	b.follow = follow
	b.k = k
	b.damp = damp
	bodies.append(b)
	return b


## A control laid out by a container: scale and rotate it only.
func add_free(c: Control, k: float = 260.0, damp: float = 12.0) -> Body:
	for b in bodies:
		if b.c == c:
			return b
	var b := add(c, 0.0, k, damp)
	b.move = false
	c.tree_exiting.connect(func() -> void: bodies.erase(b))
	return b


func find(c: Control) -> Body:
	for b in bodies:
		if b.c == c:
			return b
	return null


## Kick one control: a push (pixels/s), a twist (rad/s), a swell (scale/s).
func kick(c: Control, push: Vector2 = Vector2.ZERO, twist: float = 0.0, swell: float = 0.0) -> void:
	var b := find(c)
	if b == null:
		return
	b.v += push
	b.rv += twist
	b.sv += swell


## Kick the whole HUD (it lags and swings back).
func shove(push: Vector2) -> void:
	sway_v += push


## Re-read a control's resting layout (after code changes its offsets on purpose).
func rebase(c: Control) -> void:
	var b := find(c)
	if b:
		b.base = [c.offset_left - b.p.x - sway.x * b.follow, c.offset_top - b.p.y - sway.y * b.follow,
			c.offset_right - b.p.x - sway.x * b.follow, c.offset_bottom - b.p.y - sway.y * b.follow]


func set_base_right(c: Control, right: float) -> void:
	var b := find(c)
	if b:
		b.base[2] = right


func _process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)
	if not enabled:
		return
	# the shared sway: a soft spring back to centre
	sway_v += (-sway * 60.0 - sway_v * 9.0) * delta
	sway += sway_v * delta
	sway = sway.limit_length(40.0)
	for b in bodies:
		var c: Control = b.c
		if not is_instance_valid(c):
			continue
		b.v += (-b.p * b.k - b.v * b.damp) * delta
		b.p += b.v * delta
		b.rv += (-b.r * b.k - b.rv * b.damp) * delta
		b.r += b.rv * delta
		b.sv += (-b.s * b.k - b.sv * b.damp) * delta
		b.s += b.sv * delta
		b.p = b.p.limit_length(60.0)
		b.r = clampf(b.r, -0.5, 0.5)
		b.s = clampf(b.s, -0.6, 0.8)
		if b.move:
			var o: Vector2 = (b.p + sway * b.follow).round()
			c.offset_left = b.base[0] + o.x
			c.offset_top = b.base[1] + o.y
			c.offset_right = b.base[2] + o.x
			c.offset_bottom = b.base[3] + o.y
		if absf(b.r) > 0.0005 or absf(b.s) > 0.0005 or c.rotation != 0.0 or c.scale != Vector2.ONE:
			c.pivot_offset = c.size * 0.5
			c.rotation = b.r
			c.scale = Vector2.ONE * (1.0 + b.s)
