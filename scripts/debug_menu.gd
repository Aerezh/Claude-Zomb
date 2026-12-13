extends Control
## Debug panel, opened from the pause menu: give yourself any gun, spawn any
## kind of zombie in front of you, jump to any wave, and a few cheats (god mode,
## infinite ammo, points, heal). Spawning and wave control run the host's game,
## so in co-op only the host can use them.

const Enemy = preload("res://scripts/enemy.gd")

var god := false
var inf_ammo := false
var spawn_n := 1
var wave_spin: SpinBox
var status: Label
var panel: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -520
	panel.offset_right = 520
	panel.offset_top = -330
	panel.offset_bottom = 330
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.05, 0.98)
	sb.border_color = Color(0.45, 0.2, 0.15)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := _lbl("DEBUG", 32, Color(0.95, 0.4, 0.3))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_btn("Back", func() -> void: visible = false, 18))
	status = _lbl("", 15, Color(0.8, 0.78, 0.6))
	v.add_child(status)

	# ---- weapons
	v.add_child(_lbl("WEAPONS  (ignores the 3-gun limit)", 20, Color(0.85, 0.62, 0.25)))
	var wf := HFlowContainer.new()
	wf.add_theme_constant_override("h_separation", 6)
	wf.add_theme_constant_override("v_separation", 6)
	v.add_child(wf)
	var rig = Game.player.rig if Game.player else null
	if rig:
		for i in rig.DEFS.size():
			var idx: int = i
			wf.add_child(_btn(rig.DEFS[i]["name"], func() -> void: _give(idx)))
	var wr := HBoxContainer.new()
	wr.add_theme_constant_override("separation", 6)
	v.add_child(wr)
	wr.add_child(_btn("Max upgrades (gun in hand)", _max_upgrades))
	wr.add_child(_btn("Refill all ammo", _refill))
	wr.add_child(_toggle("Infinite ammo", func(on: bool) -> void: inf_ammo = on))

	# ---- enemies
	v.add_child(_lbl("ENEMIES  (spawned about 8 m in front of you)", 20, Color(0.85, 0.62, 0.25)))
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 6)
	v.add_child(er)
	for n in [1, 5, 10]:
		var nn: int = n
		var b := _btn("x%d" % n, func() -> void:
			spawn_n = nn
			_say("Spawning %d at a time" % nn))
		er.add_child(b)
	var ef := HFlowContainer.new()
	ef.add_theme_constant_override("h_separation", 6)
	v.add_child(ef)
	for kind in [["Walker", "walker", false], ["Runner", "runner", false], ["Brute", "brute", false], ["Smart walker", "walker", true], ["Shade", "shade", false]]:
		var k: Array = kind
		ef.add_child(_btn(k[0], func() -> void: _spawn(k[1], k[2])))
	# --- lich (BRAIN): the Lich, a lesser zombie (not counted in the wave), summon / laugh now
	ef.add_child(_btn("Lich", func() -> void: _spawn("lich", false)))
	ef.add_child(_btn("Lesser zombie", _lich_spawn_lesser))
	ef.add_child(_btn("Lich: summon now", func() -> void: _lich_force("summon")))
	ef.add_child(_btn("Lich: laugh now", func() -> void: _lich_force("laugh")))
	# --- /lich
	ef.add_child(_btn("Man Pig", func() -> void: _spawn("manpig", false)))   # --- manpig (any map)
	ef.add_child(_btn("Kill all zombies", _kill_all))

	# ---- waves
	v.add_child(_lbl("WAVES", 20, Color(0.85, 0.62, 0.25)))
	var wv := HBoxContainer.new()
	wv.add_theme_constant_override("separation", 6)
	v.add_child(wv)
	wave_spin = SpinBox.new()
	wave_spin.min_value = 1
	wave_spin.max_value = 99
	wave_spin.value = 5
	wave_spin.custom_minimum_size = Vector2(110, 0)
	wv.add_child(wave_spin)
	wv.add_child(_btn("Go to this wave", func() -> void: _goto_wave(int(wave_spin.value))))
	wv.add_child(_btn("Start next wave now", _next_wave))
	wv.add_child(_btn("End this wave", _end_wave))

	# ---- player
	v.add_child(_lbl("PLAYER", 20, Color(0.85, 0.62, 0.25)))
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 6)
	v.add_child(pr)
	pr.add_child(_toggle("God mode", func(on: bool) -> void:
		god = on
		if Game.player:
			Game.player.god = on))
	pr.add_child(_btn("+10,000 points", func() -> void:
		Game.add_points(10000)
		_say("+10,000 points")))
	pr.add_child(_btn("Heal", func() -> void:
		if Game.player:
			Game.player.health = Game.player.max_health
			_say("Healed")))


func _lbl(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _btn(text: String, cb: Callable, size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(func() -> void:
		Sfx.play("click", -8.0)
		cb.call())
	return b


func _toggle(text: String, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.add_theme_font_size_override("font_size", 16)
	c.toggled.connect(cb)
	return c


func _say(t: String) -> void:
	status.text = t


func open() -> void:
	visible = true
	_say("Host controls" if not Net.is_client() else "In co-op only the host can spawn enemies or change waves")


func _host_only() -> bool:
	if Net.is_client():
		_say("Only the host can do that in co-op")
		return false
	return true


# ------------------------------------------------------------------ actions

func _give(i: int) -> void:
	var rig = Game.player.rig
	rig.give(i)
	_say("Gave %s" % rig.DEFS[i]["name"])


func _max_upgrades() -> void:
	var rig = Game.player.rig
	var i: int = rig.switch_to if rig.switching > 0.0 else rig.cur     # a gun just given counts as in hand
	while int(rig.upgrades[i]["grip"]) < rig.GRIP_COST.size():
		rig.upgrade(i, "grip")
	while int(rig.upgrades[i]["stock"]) < rig.STOCK_COST.size():
		rig.upgrade(i, "stock")
	while int(rig.upgrades[i]["ammo"]) < rig.TIERS.size() - 1:
		rig.upgrade(i, "ammo")
	_say("%s fully upgraded" % rig.DEFS[i]["name"])


func _refill() -> void:
	var rig = Game.player.rig
	for i in rig.owned:
		rig.mags[i] = rig.DEFS[i]["mag"]
		rig.reserves[i] = rig.DEFS[i]["reserve_max"]
	_say("Ammo refilled")


func _spawn(kind: String, smart: bool) -> void:
	if not _host_only() or Game.player == null or Game.waves == null:
		return
	var p: Node3D = Game.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var nm: RID = p.get_world_3d().navigation_map
	for k in spawn_n:
		var side := fwd.cross(Vector3.UP) * (float(k) - (spawn_n - 1) * 0.5) * 1.3
		var at := NavigationServer3D.map_get_closest_point(nm, p.global_position + fwd * (8.0 + (k % 3) * 1.5) + side)
		var e := Enemy.new()
		e.setup(kind, maxi(Game.waves.wave, 1))
		Game.world.add_child(e)
		e.global_position = at
		e.rotation.y = atan2(fwd.x, fwd.z)
		if smart:
			e.smart = true
			e.stalker = false
			e.flank = 0.0
			e.agent.navigation_layers = 2
		e.died.connect(Game.waves._on_died)
		Game.waves.alive += 1
		Net.register_enemy(e)
	_say("Spawned %d %s%s" % [spawn_n, "smart " if smart else "", kind])


# --- lich (BRAIN)
## A lesser zombie in front of you, not counted in the wave (ownerless: a plain pale walker).
func _lich_spawn_lesser() -> void:
	if not _host_only() or Game.player == null or Game.waves == null:
		return
	var p: Node3D = Game.player
	var fwd := -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var nm: RID = p.get_world_3d().navigation_map
	for k in spawn_n:
		var side := fwd.cross(Vector3.UP) * (float(k) - (spawn_n - 1) * 0.5) * 1.3
		var at := NavigationServer3D.map_get_closest_point(nm, p.global_position + fwd * (8.0 + (k % 3) * 1.5) + side)
		var e := Enemy.new()
		e.setup("lesser" if "lesser" in e else "walker", maxi(Game.waves.wave, 1))
		Game.world.add_child(e)
		e.global_position = at
		e.rotation.y = atan2(fwd.x, fwd.z)
		Net.register_enemy(e)
	_say("Raised %d lesser zombie(s)" % spawn_n)


func _lich_force(kind: String) -> void:
	if not _host_only():
		return
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.lich != null and not e.dead:
			e.lich.force(kind)
			n += 1
	_say("%d Lich(es): %s" % [n, kind] if n > 0 else "No Lich alive")
# --- /lich


func _kill_all() -> void:
	if not _host_only():
		return
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and e.has_method("take_hit"):
			if e.shade != null:
				e.shade.state = "perch"          # so it can be hurt
			e.take_hit(1e7, e.global_position + Vector3.UP, Vector3.FORWARD, 1.0, "debug")
			n += 1
	_say("Killed %d" % n)


func _goto_wave(w: int) -> void:
	if not _host_only():
		return
	var wv = Game.waves
	_kill_all()
	wv.to_spawn = 0
	wv.wave = w - 1
	wv._start_wave()
	_say("Wave %d started (it begins when you resume)" % w)


func _next_wave() -> void:
	if not _host_only():
		return
	if Game.waves.state == "active":
		_say("A wave is already running: end it first")
		return
	Game.waves._start_wave()
	_say("Wave %d started" % Game.waves.wave)


func _end_wave() -> void:
	if not _host_only():
		return
	if Game.waves.state != "active":
		_say("No wave is running")
		return
	Game.waves.to_spawn = 0
	_kill_all()
	_say("Wave ending: the last of them are dead")


func _process(_delta: float) -> void:
	if inf_ammo and Game.player and Game.player.rig:
		var rig = Game.player.rig
		var i: int = rig.cur
		rig.mags[i] = rig.DEFS[i]["mag"]
		rig.reserves[i] = rig.DEFS[i]["reserve_max"]
