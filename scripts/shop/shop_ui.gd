extends Control
## Shop overlay for the weapon crate ("weapons") and the gunsmith bench
## ("upgrades"). The world keeps running while it's open.

var kind := ""
var source: Node = null
var selected := 2
var up_weapon := 0
var panel: PanelContainer
var body: Control
var points_label: Label
var theme_res: Theme
var opened_frame := -1

const ACCENT := Color(0.85, 0.62, 0.25)
const DIM := Color(0.62, 0.6, 0.55)
const TEXT := Color(0.9, 0.87, 0.8)
const BAD := Color(0.95, 0.35, 0.25)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme_res = _make_theme()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	panel = PanelContainer.new()
	panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -540
	panel.offset_right = 540
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_top = -280
	panel.offset_bottom = 280
	add_child(panel)
	Game.points_changed.connect(func(_v: int, _d: int) -> void:
		if visible:
			_rebuild())


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = Art.pixel_font
	t.default_font_size = 16
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.055, 0.05, 0.96)
	bg.border_color = Color(0.4, 0.33, 0.22)
	bg.set_border_width_all(2)
	bg.set_content_margin_all(18)
	t.set_stylebox("panel", "PanelContainer", bg)
	var bn := StyleBoxFlat.new()
	bn.bg_color = Color(0.13, 0.12, 0.1)
	bn.border_color = Color(0.3, 0.27, 0.2)
	bn.set_border_width_all(1)
	bn.set_content_margin_all(8)
	var bh := bn.duplicate()
	bh.bg_color = Color(0.22, 0.18, 0.11)
	bh.border_color = ACCENT
	var bp := bn.duplicate()
	bp.bg_color = Color(0.35, 0.24, 0.1)
	var bd := bn.duplicate()
	bd.bg_color = Color(0.09, 0.085, 0.08)
	bd.border_color = Color(0.18, 0.17, 0.15)
	var bf := bh.duplicate()
	for st in [["normal", bn], ["hover", bh], ["pressed", bp], ["disabled", bd], ["focus", bf]]:
		t.set_stylebox(st[0], "Button", st[1])
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.43, 0.4))
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.85))
	t.set_font_size("font_size", "Button", 16)
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Label", 16)
	return t


func open(k: String, src: Node) -> void:
	kind = k
	source = src
	var rig = Game.player.rig
	if kind == "weapons":
		selected = 1
		for i in range(1, rig.DEFS.size()):
			if not rig.is_owned(i) and not rig.DEFS[i].get("hidden", false):
				selected = i
				break
	else:
		up_weapon = rig.cur
	var half_h := 310 if kind == "weapons" else (220 if kind == "sacrifice" else 200)
	panel.offset_top = -half_h
	panel.offset_bottom = half_h
	visible = true
	opened_frame = Engine.get_process_frames()
	Game.player.in_menu = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rebuild()


func close() -> void:
	if not visible:
		return
	visible = false
	if Game.player:
		Game.player.in_menu = false
		Game.player.input_block = 0.25  # the click that closed the menu must not fire the gun
	if is_instance_valid(source) and source.has_method("on_shop_closed"):
		source.on_shop_closed()
	source = null
	if not Game.over and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if not visible:
		return
	if kind == "weapons":
		_spin_cards(_delta)
	var p = Game.player
	if p == null or p.dead or not is_instance_valid(source) or p.global_position.distance_to(source.global_position) > 4.0:
		close()
		return
	# ignore the very E press that opened the menu
	if Input.is_action_just_pressed("interact") and Engine.get_process_frames() != opened_frame:
		close()


# ------------------------------------------------------------- layout

func _lbl(text: String, size: int = 16, col: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(380, 0)
	return l


func _rebuild() -> void:
	cards.clear()
	if body:
		body.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	body = v
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := _lbl({"weapons": "WEAPON CRATE", "upgrades": "GUNSMITH BENCH", "sacrifice": "SACRIFICE BOX"}[kind], 32, ACCENT if kind != "sacrifice" else Color(0.85, 0.15, 0.1))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	points_label = _lbl("%d PTS" % Game.points, 32, Color(0.95, 0.82, 0.35))
	head.add_child(points_label)
	var sep := ColorRect.new()
	sep.color = Color(0.3, 0.26, 0.18)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	if kind == "weapons":
		_weapons(v)
	elif kind == "sacrifice":
		_sacrifice(v)
	else:
		_upgrades(v)
	var foot := _lbl("[E] or [ESC] close.   The dead don't wait while you shop.", 14, DIM)
	v.add_child(foot)


# ------------------------------------------------------------- weapon crate

const Models = preload("res://scripts/weapon_models.gd")
const GREY_SHADER := """
shader_type canvas_item;
uniform float amount = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(c.rgb, vec3(g) * 0.55, amount), c.a);
}
"""
var cards: Array = []          # {pivot, hover, spin, scale, panel}
var _grey_mat: ShaderMaterial


## Every gun in the crate, turning slowly in its own little stage with its
## price under it; the ones you can't afford are drained to grey. Point at one
## and it lifts and spins; click it to pick it, and buy it below.
func _weapons(v: VBoxContainer) -> void:
	var rig = Game.player.rig
	cards.clear()
	if _grey_mat == null:
		_grey_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = GREY_SHADER
		_grey_mat.shader = sh
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for i in range(1, rig.DEFS.size()):
		if rig.DEFS[i].get("hidden", false):
			continue                 # the secret one is never in the crate
		grid.add_child(_card(i))
	# the one picked: its name, what it's like, and the button
	var d: Dictionary = rig.DEFS[selected]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	info.add_child(_lbl(d["name"], 26, TEXT))
	info.add_child(_lbl(d["desc"], 15, DIM, true))
	var buy := Button.new()
	buy.custom_minimum_size = Vector2(340, 52)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.add_theme_font_size_override("font_size", 20)
	row.add_child(buy)
	var sel := selected
	var price: int = d["price"]
	if rig.is_owned(sel):
		var ac := maxi(100, int(price * 0.25))
		var full: bool = rig.reserves[sel] >= int(d["reserve_max"])
		buy.text = "AMMO FULL" if full else "BUY AMMO   %d" % ac
		buy.disabled = full or Game.points < ac
		buy.pressed.connect(func() -> void:
			if Game.spend(ac):
				rig.refill(sel)
				Sfx.play("buy")
				Game.hud.toast("%s ammo refilled" % d["name"])
				_rebuild())
	elif rig.hands_full():
		buy.text = "HANDS FULL - SACRIFICE ONE"
		buy.add_theme_font_size_override("font_size", 16)
		buy.disabled = true
	else:
		buy.text = "TAKE IT OUT   %d" % price if Game.points >= price else "NEED %d PTS" % price
		buy.disabled = Game.points < price
		buy.pressed.connect(func() -> void:
			if Game.spend(price):
				Sfx.play("buy")
				var src = source
				var i := sel
				close()
				if is_instance_valid(src) and src.has_method("take_out"):
					src.take_out(i)
				Fx.call_later(0.9, rig, "give", [i])
				Fx.call_later(0.9, Game.hud, "toast", ["%s acquired  -  press %d" % [d["name"], rig.owned.size() + 1]]))


func _card(i: int) -> Control:
	var rig = Game.player.rig
	var d: Dictionary = rig.DEFS[i]
	var owned: bool = rig.is_owned(i)
	var afford: bool = owned or Game.points >= int(d["price"])
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.08)
	sb.border_color = ACCENT if i == selected else Color(0.25, 0.22, 0.17)
	sb.set_border_width_all(2 if i == selected else 1)
	sb.set_content_margin_all(4)
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pc.set_meta("jiggle", true)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(col)
	# its own little lit stage
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(196, 112)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not afford:
		svc.material = _grey_mat
	col.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.45)
	e.ambient_light_energy = 1.4
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.9, 0.75)
	key.light_energy = 2.6
	key.rotation = Vector3(-0.7, 0.9, 0.0)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.6, 0.9)
	rim.light_energy = 1.4
	rim.rotation = Vector3(-0.3, -2.4, 0.0)
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var cp := Vector3(1.6, 0.18, 0.0)
	cam.transform = Transform3D(Basis.looking_at(-cp, Vector3.UP), cp)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	var holder := Node3D.new()
	pivot.add_child(holder)
	var m: Dictionary = Models.build(d["model"], holder, false, float(d["flash"]))
	if m.has("flash") and m["flash"] is Node3D:
		(m["flash"] as Node3D).visible = false
	# centre it and fit it to the stage, whatever its size
	var ab := _bounds(holder)
	var sc := 1.25 / maxf(ab.size.z, ab.size.y * 2.2)
	holder.scale = Vector3.ONE * sc
	holder.position = -ab.get_center() * sc
	# the name and the price
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	var nm := _lbl(d["name"], 13, TEXT if afford else Color(0.45, 0.44, 0.42))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	foot.add_child(nm)
	foot.add_child(_lbl("OWNED" if owned else str(d["price"]), 14, DIM if owned else (Color(0.95, 0.82, 0.35) if afford else Color(0.45, 0.44, 0.42))))
	var card := {"pivot": pivot, "hover": false, "t": randf() * TAU, "scale": 1.0, "panel": pc, "sb": sb, "i": i}
	cards.append(card)
	pc.mouse_entered.connect(func() -> void:
		card["hover"] = true
		sb.border_color = Color(1.0, 0.85, 0.5)
		Sfx.play("click", -14.0))
	pc.mouse_exited.connect(func() -> void:
		card["hover"] = false
		sb.border_color = ACCENT if i == selected else Color(0.25, 0.22, 0.17))
	pc.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			selected = i
			Sfx.play("click", -8.0)
			_rebuild())
	return pc


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse() if n.is_inside_tree() else Transform3D.IDENTITY
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var hidden := false
		var q: Node = mi
		while q != null and q != n:
			if q is Node3D and not (q as Node3D).visible:
				hidden = true
			q = q.get_parent()
		if hidden:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var ab: AABB = xf * mi.get_aabb()
		out = ab if first else out.merge(ab)
		first = false
	return out


## The guns turn slowly; the one under the mouse lifts, grows and spins round.
func _spin_cards(delta: float) -> void:
	if OS.has_environment("GP_HOVER") and cards.size() > int(OS.get_environment("GP_HOVER")):
		cards[int(OS.get_environment("GP_HOVER"))]["hover"] = true      # (debug: pretend the mouse is over one)
	for c in cards:
		var pv: Node3D = c["pivot"]
		if not is_instance_valid(pv):
			continue
		var hov: bool = c["hover"]
		c["t"] = float(c["t"]) + delta * (2.6 if hov else 0.6)
		c["scale"] = lerpf(float(c["scale"]), 1.18 if hov else 1.0, minf(1.0, delta * 10.0))
		var yaw: float = float(c["t"]) if hov else sin(float(c["t"])) * 0.4
		pv.rotation = Vector3(0.0, yaw, sin(float(c["t"]) * 0.7) * 0.05)
		pv.scale = Vector3.ONE * float(c["scale"])
		pv.position.y = (float(c["scale"]) - 1.0) * 0.25


# ------------------------------------------------------------- gunsmith

func _pips(parent: Control, level: int, maxl: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(maxl * 22, 16)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		for k in maxl:
			var r := Rect2(Vector2(k * 22, 0), Vector2(16, 16))
			c.draw_rect(r, ACCENT if k < level else Color(0.16, 0.15, 0.13))
			c.draw_rect(r, Color(0.4, 0.33, 0.22), false, 1.0))
	parent.add_child(c)


func _upgrade_row(parent: Control, label: String, level: int, names: Array, costs: Array, effect: String, on_buy: Callable) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var l := _lbl(label, 20, ACCENT)
	l.custom_minimum_size = Vector2(110, 0)
	row.add_child(l)
	_pips(row, level, costs.size())
	var nm := _lbl(names[level], 16, TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nm)
	var b := Button.new()
	b.custom_minimum_size = Vector2(230, 38)
	if level >= costs.size():
		b.text = "MAXED"
		b.disabled = true
	else:
		var c: int = costs[level]
		b.text = "%s   %d" % [names[level + 1], c]
		b.disabled = Game.points < c
		b.pressed.connect(func() -> void:
			if Game.spend(c):
				on_buy.call()
				Sfx.play("buy")
				Sfx.play("reload", -4.0)
				_rebuild())
	row.add_child(b)
	box.add_child(_lbl(effect, 14, DIM, true))


func _upgrades(v: VBoxContainer) -> void:
	var rig = Game.player.rig
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	v.add_child(tabs)
	for i in rig.owned:
		var b := Button.new()
		b.text = rig.DEFS[i]["name"]
		b.toggle_mode = true
		b.button_pressed = i == up_weapon
		b.pressed.connect(func() -> void:
			up_weapon = i
			_rebuild())
		tabs.add_child(b)
	var i := up_weapon
	var u: Dictionary = rig.upgrades[i]
	var g := int(u["grip"])
	var s := int(u["stock"])
	var a := int(u["ammo"])
	_upgrade_row(v, "GRIP", g, rig.GRIP_NAMES, rig.GRIP_COST,
		"Less recoil: -%d%% per level. Now -%d%%." % [int(rig.GRIP_RECOIL * 100), int(rig.GRIP_RECOIL * 100 * g)],
		func() -> void: rig.upgrade(i, "grip"))
	_upgrade_row(v, "STOCK", s, rig.STOCK_NAMES, rig.STOCK_COST,
		"Steadier gun: -12%% sway, faster recoil recovery and -10%% camera kick per level. Now level %d." % s,
		func() -> void: rig.upgrade(i, "stock"))
	# --- bullet forge
	var fbox := VBoxContainer.new()
	fbox.add_theme_constant_override("separation", 6)
	v.add_child(fbox)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 14)
	fbox.add_child(fr)
	var fl := _lbl("FUEL" if rig.DEFS[i]["model"] == "flamer" else "BULLETS", 20, ACCENT)
	fl.custom_minimum_size = Vector2(100, 0)
	fr.add_child(fl)
	var chips := Control.new()
	chips.custom_minimum_size = Vector2(7 * 88, 50)
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		var t := Time.get_ticks_msec() * 0.004
		for k in rig.TIERS.size():
			var td: Dictionary = rig.TIERS[k]
			var x := float(k) * 88.0
			var c: Color = td["col"]
			var have: bool = k <= a
			var r := Rect2(Vector2(x + 35, 2), Vector2(18, 26))
			if k == 6:
				var gl := 0.5 + 0.5 * sin(t)
				chips.draw_rect(r.grow(3), Color(0.2, 0.9, 0.3, 0.25 + 0.35 * gl * float(have)))
			chips.draw_rect(r, c if have else c.darkened(0.6))
			chips.draw_rect(Rect2(r.position, Vector2(r.size.x, 7)), c.lightened(0.25) if have else c.darkened(0.5))
			if k == a:
				chips.draw_rect(r.grow(5), ACCENT, false, 2.0)
			chips.draw_string(font, Vector2(x, 48), td["name"], HORIZONTAL_ALIGNMENT_CENTER, 88, 16, TEXT if have else DIM))
	fr.add_child(chips)
	var fb := Button.new()
	fb.custom_minimum_size = Vector2(210, 38)
	if a >= rig.TIERS.size() - 1:
		fb.text = "MAXED"
		fb.disabled = true
	else:
		var nt: Dictionary = rig.TIERS[a + 1]
		var cost: int = nt["cost"]
		fb.text = "FORGE %s   %d" % [nt["name"], cost]
		fb.disabled = Game.points < cost
		fb.pressed.connect(func() -> void:
			if Game.spend(cost):
				rig.upgrade(i, "ammo")
				Sfx.play("buy")
				Sfx.play("explosion", -18.0)
				_rebuild())
	fr.add_child(fb)
	var cur_t: Dictionary = rig.TIERS[a]
	var eff := "%s rounds: damage x%.2f." % [cur_t["name"], cur_t["mult"]]
	if a < 6:
		eff += "  Next: %s x%.2f." % [rig.TIERS[a + 1]["name"], rig.TIERS[a + 1]["mult"]]
	else:
		eff += "  Black depleted-uranium slugs with a sickly green glow."
	fbox.add_child(_lbl(eff, 14, DIM, true))
	# redraw the uranium glow
	chips.set_process(true)
	var tw := chips.create_tween().set_loops()
	tw.tween_callback(chips.queue_redraw).set_delay(0.05)


# ------------------------------------------------------------- sacrifice box

func _sacrifice(v: VBoxContainer) -> void:
	var rig = Game.player.rig
	v.add_child(_lbl("Offer a gun and the box gives back a random 5-20% of everything it cost you: the gun and all its upgrades. "
		+ "The gun and its upgrades are gone for good (it goes back in the crate). You can carry %d guns." % rig.MAX_WEAPONS, 15, DIM, true))
	for i in rig.owned:
		var d: Dictionary = rig.DEFS[i]
		var val: int = rig.total_value(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		v.add_child(row)
		var nm := _lbl(d["name"], 20, TEXT)
		nm.custom_minimum_size = Vector2(230, 0)
		row.add_child(nm)
		var u: Dictionary = rig.upgrades[i]
		var info := _lbl("worth %d  (grip %d, stock %d, %s rounds)" % [val, int(u["grip"]), int(u["stock"]), rig.TIERS[int(u["ammo"])]["name"].to_lower()], 14, DIM)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 40)
		var lo := int(round(val * 0.05))
		var hi := int(round(val * 0.2))
		if rig.owned.size() <= 1:
			b.text = "YOUR LAST GUN"
			b.disabled = true
		else:
			b.text = "SACRIFICE  (%d - %d PTS)" % [lo, hi]
			b.pressed.connect(func() -> void:
				var pct := randf_range(0.05, 0.2)
				var back := int(round(val * pct))
				rig.sacrifice(i)
				Game.add_points(back)
				if val >= OFFER_VALUE:
					rig.offered_count += 1          # only a gun worth 10,000 or more counts toward the gift
					rig.offered_value += val
				var reward: bool = rig.offered_count >= 2
				if reward:
					rig.offered_count = 0
					rig.offered_value = 0
				if is_instance_valid(source) and source.has_method("consumed"):
					source.consumed()
				for c in get_tree().get_nodes_in_group("weapon_crate"):
					c.refresh()
				Game.hud.toast("The box takes the %s.  +%d pts (%d%%)" % [d["name"], back, int(round(pct * 100))])
				if reward:
					_grant_sawbow()
				_rebuild())
		row.add_child(b)


const OFFER_VALUE := 10000


## The box is satisfied: the sawblade crossbow rises out of it.
func _grant_sawbow() -> void:
	var rig = Game.player.rig
	var si := -1
	for k in rig.DEFS.size():
		if rig.DEFS[k]["model"] == "sawbow":
			si = k
	if si < 0:
		return
	if is_instance_valid(source) and source.has_method("consumed"):
		source.consumed()
		Fx.flash_light(source.global_position + Vector3.UP * 1.2, Color(1.0, 0.1, 0.05), 9.0, 10.0, 1.0)
	Sfx.play("perfect", -2.0, 0.0)
	if rig.is_owned(si):
		rig.refill(si)
		Fx.call_later(0.6, Game.hud, "toast", ["The box is satisfied. Your sawblade crossbow is full again."])
		return
	Fx.call_later(0.6, rig, "give", [si])
	Fx.call_later(0.6, Game.hud, "toast", ["The box is satisfied. It gives you the SAWBLADE CROSSBOW  -  press %d" % (rig.owned.size() + 1)])
