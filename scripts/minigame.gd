extends Control
## Ammo loading minigame. A cursor sweeps back and forth over a track; press
## SPACE / LMB while it's inside the green zone to seat a batch of rounds.
## Dead centre = PERFECT (double rounds). Miss = the feed jams for a moment.
## Streaks speed the cursor up and shrink the zone. The world keeps moving!

var target: Node = null
var title := ""
var active := false
var cursor := 0.0
var dir := 1.0
var speed := 0.8
var zone_c := 0.5
var zone_w := 0.2
var combo := 0
var jam := 0.0
var result_t := 0.0
var result_text := ""
var result_col := Color.WHITE
var closing := -1.0
var pulse := 0.0


func start(t: Node, ttl: String) -> void:
	if active:
		return
	if t.ammo >= t.ammo_max:
		Game.hud.toast("Already full")
		return
	target = t
	title = ttl
	active = true
	visible = true
	combo = 0
	speed = 0.8
	zone_w = 0.2
	cursor = 0.0
	dir = 1.0
	jam = 0.0
	closing = -1.0
	result_t = 0.0
	_new_zone()
	Game.player.in_minigame = true
	Sfx.play("click", -4.0)


func stop() -> void:
	active = false
	visible = false
	target = null
	if Game.player:
		Game.player.in_minigame = false


func _new_zone() -> void:
	var nz := randf_range(zone_w * 0.5 + 0.03, 1.0 - zone_w * 0.5 - 0.03)
	if absf(nz - cursor) < 0.15:
		nz = 1.0 - nz
	zone_c = clampf(nz, zone_w * 0.5 + 0.02, 1.0 - zone_w * 0.5 - 0.02)


func _process(delta: float) -> void:
	if not active or get_tree().paused:
		return
	var p := Game.player
	if not is_instance_valid(target) or p == null or p.dead:
		stop()
		return
	if p.global_position.distance_to(target.global_position) > 3.8:
		Game.hud.toast("Moved too far away")
		stop()
		return
	if closing > 0.0:
		closing -= delta
		if closing <= 0.0:
			stop()
		queue_redraw()
		return
	if Input.is_action_just_pressed("interact"):
		stop()
		return
	jam -= delta
	result_t -= delta
	pulse += delta
	if jam <= 0.0:
		cursor += dir * speed * delta
		if cursor > 1.0:
			cursor = 2.0 - cursor
			dir = -1.0
		elif cursor < 0.0:
			cursor = -cursor
			dir = 1.0
		if Input.is_action_just_pressed("mg_action"):
			_press()
	queue_redraw()


func _press() -> void:
	var d := absf(cursor - zone_c)
	if d <= zone_w * 0.5:
		var perfect := d <= zone_w * 0.15
		var n: int = target.refill_step * (2 if perfect else 1)
		var full: bool = target.add_ammo(n)
		combo += 1
		speed = minf(0.8 + combo * 0.09, 2.1)
		zone_w = maxf(0.2 - combo * 0.008, 0.09)
		result_text = ("PERFECT  +%d" if perfect else "+%d") % n
		result_col = Color(1.0, 0.9, 0.3) if perfect else Color(0.5, 1.0, 0.5)
		result_t = 0.6
		Sfx.play("perfect" if perfect else "good", -4.0, 0.0)
		Sfx.play("click", -6.0)
		_new_zone()
		if full:
			result_text = "FULL"
			result_col = Color(0.6, 1.0, 0.6)
			result_t = 1.0
			closing = 0.5
			Sfx.play("reload", -2.0)
	else:
		jam = 0.85
		combo = 0
		speed = 0.8
		zone_w = 0.2
		result_text = "JAMMED!"
		result_col = Color(1.0, 0.25, 0.15)
		result_t = 0.85
		Sfx.play("bad", -4.0)
		Game.player.add_shake(0.25)


func _draw() -> void:
	if not active or target == null or not is_instance_valid(target):
		return
	var font := ThemeDB.fallback_font
	var w := 540.0
	var h := 150.0
	var origin := Vector2((size.x - w) * 0.5, size.y * 0.64)
	draw_rect(Rect2(origin, Vector2(w, h)), Color(0.02, 0.02, 0.02, 0.82))
	draw_rect(Rect2(origin, Vector2(w, h)), Color(0.5, 0.45, 0.35, 0.9), false, 2.0)
	draw_string(font, origin + Vector2(18, 28), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.85, 0.7))
	var info := "%s  %d / %d" % [target.ammo_label, target.ammo, target.ammo_max]
	draw_string(font, origin + Vector2(w - 18, 28), info, HORIZONTAL_ALIGNMENT_RIGHT, -1, 18, Color(0.8, 0.8, 0.75))
	var track := Rect2(origin + Vector2(30, 52), Vector2(w - 60, 30))
	draw_rect(track, Color(0.12, 0.11, 0.1))
	var zx := track.position.x + (zone_c - zone_w * 0.5) * track.size.x
	var zcol := Color(0.15, 0.55, 0.2) if jam <= 0.0 else Color(0.35, 0.1, 0.08)
	draw_rect(Rect2(Vector2(zx, track.position.y), Vector2(zone_w * track.size.x, track.size.y)), zcol)
	var px := track.position.x + (zone_c - zone_w * 0.15) * track.size.x
	draw_rect(Rect2(Vector2(px, track.position.y), Vector2(zone_w * 0.3 * track.size.x, track.size.y)), Color(0.5, 0.9, 0.35) if jam <= 0.0 else Color(0.4, 0.12, 0.1))
	draw_rect(track, Color(0.5, 0.45, 0.35), false, 2.0)
	var cx := track.position.x + cursor * track.size.x
	var ccol := Color(1, 1, 1) if jam <= 0.0 else Color(1, 0.3, 0.2)
	draw_rect(Rect2(Vector2(cx - 3, track.position.y - 6), Vector2(6, track.size.y + 12)), ccol)
	# ammo fill bar
	var fill := float(target.ammo) / float(target.ammo_max)
	var fb := Rect2(origin + Vector2(30, 96), Vector2(w - 60, 8))
	draw_rect(fb, Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(fb.position, Vector2(fb.size.x * fill, fb.size.y)), Color(0.75, 0.6, 0.25))
	var hint := "[SPACE / LMB] seat rounds    [E] stop" if jam <= 0.0 else "CLEARING JAM..."
	draw_string(font, origin + Vector2(30, 132), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.6, 0.55))
	if combo > 1:
		draw_string(font, origin + Vector2(w - 30, 132), "STREAK x%d" % combo, HORIZONTAL_ALIGNMENT_RIGHT, -1, 16, Color(1.0, 0.8, 0.3))
	if result_t > 0.0:
		var a := clampf(result_t * 2.0, 0.0, 1.0)
		var c := result_col
		c.a = a
		draw_string(font, origin + Vector2(0, -12 - (1.0 - a) * 20.0), result_text, HORIZONTAL_ALIGNMENT_CENTER, w, 32, c)
