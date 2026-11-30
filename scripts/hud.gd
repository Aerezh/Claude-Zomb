extends CanvasLayer

const ZMesh = preload("res://scripts/zmesh.gd")
## All 2D UI: crosshair, ammo, points, health, wave counter, prompts,
## build menu, minigame, title, pause and game-over screens.

const Builds = preload("res://scripts/builds.gd")
const Minigame = preload("res://scripts/minigame.gd")
const ShopUI = preload("res://scripts/shop/shop_ui.gd")

var post_mat: ShaderMaterial
var ui_container: SubViewportContainer
var ui_view: SubViewport
const UI_SHRINK := 1  # the font itself is built from 2x2 pixels
var root: Control
var cross: Control
var cross_pos := Vector2(640, 360)
var cross_spread := 8.0
var cross_hidden := false
var hit_t := 0.0
var hit_kill := false
var hit_head := false

var ammo_label: Label
var weapon_label: Label
var points_label: Label
var health_bar: ColorRect
var health_back: ColorRect
var wave_label: Label
var remain_label: Label
var status_label: Label
var prompt_label: Label
var hold_bar: ColorRect
var charge_bg: ColorRect      # THE BRAZIER's 3 s charge, under the crosshair
var charge_bar: ColorRect
var toast_label: Label
var big_label: Label
var big_sub: Label
var build_panel: Control
var build_slots: Array = []
var build_info: Label
var build_target: Label
var minigame: Control
var shop: Control
var title_screen: Control
var pause_menu: Control
var debug_menu: Control
var over_screen: Control
var over_stats: Label
var points_box: Control
var name_edit: LineEdit
var ip_edit: LineEdit
var port_edit: LineEdit
var menu_status_label: Label
var menu_theme: Theme
var pages := {}
var team_label: Label
var over_hint: Label
var quit_btn: Button
var restart_btn: Button

const SHORT_NAMES := {"wood_wall": "Wood Wall", "sandbags": "Sandbags", "door": "Door", "steel_wall": "Steel Wall",
	"wire": "Wire", "ammo_crate": "Ammo", "floodlight": "Light", "sentry": "Sentry", "mg": "MG", "gl": "Launcher"}
var health_f := 1.0
var hurt_flash := 0.0
var psy_t := 99.0          # seconds since a Shade's psychic hit
const PSY_WARP_TIME := 0.5 # ...the screen warps (post.gdshader psy_warp) for this long after it
var psy_warp_t := 99.0     # the warp's own clock: frozen while paused, like the player's shake
var psy_flash_t := 99.0    # seconds since a hit last got the warp's negative flashes
var toast_t := 0.0
var big_tw: Tween
var title_t := 0.0
var last_ammo := ""
var jig: Node                 # the UI's springs (ui_jiggle.gd)
var last_mag := -1
var last_reloading := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	# All UI is drawn into a half-resolution layer (laid out at full size via
	# size_2d_override), upscaled with nearest filtering and run through the
	# dither shader - so text and menus match the PS1 look of the 3D view.
	ui_container = SubViewportContainer.new()
	ui_container.stretch = true
	ui_container.stretch_shrink = UI_SHRINK
	ui_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ui_container.mouse_filter = Control.MOUSE_FILTER_PASS
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/hud_dither.gdshader")
	ui_container.material = dm
	add_child(ui_container)
	ui_view = SubViewport.new()
	ui_view.transparent_bg = true
	ui_view.disable_3d = true
	ui_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	ui_view.size_2d_override_stretch = true
	ui_view.handle_input_locally = true
	ui_view.snap_2d_transforms_to_pixel = true
	ui_view.snap_2d_vertices_to_pixel = true
	ui_container.add_child(ui_view)
	ui_container.resized.connect(_fit_ui)
	_fit_ui.call_deferred()
	_pixel_fonts()
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Art.ui_theme
	ui_view.add_child(root)

	cross = Control.new()
	cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(_draw_cross)
	root.add_child(cross)

	# ---- bottom right: ammo
	weapon_label = _label(16, Color(0.75, 0.72, 0.62))
	_place(weapon_label, Vector2(1, 1), Vector2(-320, -96), Vector2(-28, -70), HORIZONTAL_ALIGNMENT_RIGHT)
	ammo_label = _label(40, Color(0.92, 0.88, 0.75))
	_place(ammo_label, Vector2(1, 1), Vector2(-320, -72), Vector2(-28, -20), HORIZONTAL_ALIGNMENT_RIGHT)

	# ---- bottom left: health + points
	health_back = ColorRect.new()
	health_back.color = Color(0.05, 0.02, 0.02, 0.7)
	_anchor(health_back, Vector2(0, 1), Vector2(28, -100), Vector2(268, -88))
	health_bar = ColorRect.new()
	health_bar.color = Color(0.6, 0.06, 0.04)
	_anchor(health_bar, Vector2(0, 1), Vector2(30, -98), Vector2(266, -90))
	points_label = _label(36, Color(0.95, 0.82, 0.35))
	_place(points_label, Vector2(0, 1), Vector2(28, -70), Vector2(400, -20), HORIZONTAL_ALIGNMENT_LEFT)
	points_box = Control.new()
	points_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(points_box, Vector2(0, 1), Vector2(175, -62), Vector2(300, -30))

	# ---- top left: wave
	wave_label = _label(44, Color(0.75, 0.06, 0.04))
	_place(wave_label, Vector2(0, 0), Vector2(28, 16), Vector2(600, 70), HORIZONTAL_ALIGNMENT_LEFT)
	remain_label = _label(17, Color(0.7, 0.65, 0.6))
	_place(remain_label, Vector2(0, 0), Vector2(30, 68), Vector2(600, 92), HORIZONTAL_ALIGNMENT_LEFT)
	status_label = _label(17, Color(0.85, 0.8, 0.65))
	_place(status_label, Vector2(0, 0), Vector2(30, 92), Vector2(700, 116), HORIZONTAL_ALIGNMENT_LEFT)

	# ---- centre: prompt, toast, big message
	prompt_label = _label(19, Color(0.92, 0.9, 0.82))
	_place(prompt_label, Vector2(0.5, 0.5), Vector2(-420, 60), Vector2(420, 120), HORIZONTAL_ALIGNMENT_CENTER)
	hold_bar = ColorRect.new()
	hold_bar.color = Color(0.9, 0.8, 0.4, 0.9)
	_anchor(hold_bar, Vector2(0.5, 0.5), Vector2(-80, 124), Vector2(80, 128))
	hold_bar.visible = false
	charge_bg = ColorRect.new()
	charge_bg.color = Color(0.05, 0.03, 0.02, 0.55)
	_anchor(charge_bg, Vector2(0.5, 0.5), Vector2(-81, 39), Vector2(81, 47))
	charge_bg.visible = false
	charge_bar = ColorRect.new()
	_anchor(charge_bar, Vector2(0.5, 0.5), Vector2(-80, 40), Vector2(80, 46))
	charge_bar.visible = false
	toast_label = _label(18, Color(0.9, 0.85, 0.7))
	_place(toast_label, Vector2(0.5, 0.5), Vector2(-400, 140), Vector2(400, 170), HORIZONTAL_ALIGNMENT_CENTER)
	big_label = _label(64, Color(0.8, 0.05, 0.03))
	_place(big_label, Vector2(0.5, 0.0), Vector2(-600, 120), Vector2(600, 200), HORIZONTAL_ALIGNMENT_CENTER)
	big_sub = _label(20, Color(0.8, 0.75, 0.65))
	_place(big_sub, Vector2(0.5, 0.0), Vector2(-600, 200), Vector2(600, 230), HORIZONTAL_ALIGNMENT_CENTER)
	big_label.modulate.a = 0.0
	big_sub.modulate.a = 0.0

	team_label = _label(16, Color(0.8, 0.85, 0.8))
	_place(team_label, Vector2(1, 0), Vector2(-360, 16), Vector2(-24, 120), HORIZONTAL_ALIGNMENT_RIGHT)
	team_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	_build_build_panel()

	minigame = Minigame.new()
	minigame.set_anchors_preset(Control.PRESET_FULL_RECT)
	minigame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minigame.visible = false
	root.add_child(minigame)

	shop = ShopUI.new()
	root.add_child(shop)

	_build_title()
	_build_pause()
	_build_over()
	Game.points_changed.connect(_on_points)
	_on_points(Game.points, 0)
	_setup_jiggle()


# ------------------------------------------------------------- springs

## Hang the HUD on springs (scripts/ui_jiggle.gd), and every button and panel
## that ever appears in it.
func _setup_jiggle() -> void:
	jig = preload("res://scripts/ui_jiggle.gd").new()
	jig.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(jig)
	# the readouts at the corners swing the most (they're furthest from your aim)
	jig.add(ammo_label, 1.0, 200.0, 11.0)
	jig.add(weapon_label, 1.15, 170.0, 10.0)
	jig.add(points_label, 1.0, 200.0, 11.0)
	jig.add(points_box, 1.0, 200.0, 11.0)
	jig.add(health_back, 1.0, 200.0, 11.0)
	jig.add(health_bar, 1.0, 200.0, 11.0)
	jig.add(wave_label, 0.8, 160.0, 9.0)
	jig.add(remain_label, 0.9, 150.0, 9.0)
	jig.add(status_label, 0.95, 150.0, 9.0)
	jig.add(team_label, 0.8, 160.0, 10.0)
	jig.add(prompt_label, 0.35, 240.0, 12.0)
	jig.add(toast_label, 0.4, 220.0, 11.0)
	jig.add(big_label, 0.3, 120.0, 7.0)
	jig.add(big_sub, 0.3, 140.0, 8.0)
	# menus: every button that ever appears gets its wobble, and panels pop in
	get_tree().node_added.connect(_on_node_added)
	for n in root.find_children("*", "BaseButton", true, false):
		_on_node_added(n)
	for pn in [shop.panel, pause_menu, over_screen]:
		_pop_on_show(pn)
	for k in pages:
		var pg: Control = pages[k]
		_pop_on_show(pg.get_meta("outer", pg))


func _on_node_added(n: Node) -> void:
	if not (n is Control) or not ui_view.is_ancestor_of(n):
		return
	if n is BaseButton or n.has_meta("jiggle"):
		var c: Control = n
		jig.add_free(c, 300.0, 11.0)
		c.mouse_entered.connect(func() -> void:
			jig.kick(c, Vector2.ZERO, randf_range(-1.6, 1.6), 1.6))
		if n is BaseButton:
			(n as BaseButton).button_down.connect(func() -> void:
				jig.kick(c, Vector2.ZERO, randf_range(-1.0, 1.0), -3.2))
	elif n is Slider:
		var sl: Control = n
		jig.add_free(sl, 300.0, 11.0)
		(sl as Slider).value_changed.connect(func(_v: float) -> void:
			jig.kick(sl, Vector2.ZERO, randf_range(-0.6, 0.6), 0.4))


func _pop_on_show(c: Control) -> void:
	if c == null:
		return
	jig.add_free(c, 180.0, 10.0)
	c.visibility_changed.connect(func() -> void:
		if c.is_visible_in_tree():
			var b = jig.find(c)
			if b:
				b.s = -0.18
				b.sv = 0.0
				b.r = randf_range(-0.04, 0.04))


## The gun fired: the whole HUD kicks with it, the ammo counter hardest.
func gun_kick(power: float) -> void:
	if jig == null:
		return
	var p := clampf(power, 0.2, 3.0)
	jig.shove(Vector2(randf_range(-1.0, 1.0) * 14.0, 26.0) * p)
	jig.kick(ammo_label, Vector2(randf_range(-20, 20), 70.0) * p, randf_range(-0.6, 0.6) * p, 0.5 * p)
	jig.kick(weapon_label, Vector2(0, 30.0) * p, randf_range(-0.3, 0.3) * p)


## The view turned: the HUD lags behind and swings back.
func look_sway(rel: Vector2) -> void:
	if jig:
		jig.shove(-rel.limit_length(80.0) * 1.6)


## Landed from a fall, `speed` m/s.
func land(speed: float) -> void:
	if jig:
		jig.shove(Vector2(0, 1) * clampf(speed, 0.0, 12.0) * 22.0)


# ------------------------------------------------------------- pixel UI

func _fit_ui() -> void:
	# lay the UI out at the full logical size, render it at 1/UI_SHRINK
	ui_view.size_2d_override = Vector2i(ui_container.size)


## All UI text uses the bitmap pixel font (pixel_font.gd), set as the theme
## of the root control and as ThemeDB's fallback for custom-drawn text.
func _pixel_fonts() -> void:
	pass


# ------------------------------------------------------------- helpers

func _label(fs: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	var sh := 2 if fs < 32 else 4
	l.add_theme_constant_override("shadow_offset_x", sh)
	l.add_theme_constant_override("shadow_offset_y", sh)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _anchor(c: Control, anchor: Vector2, tl: Vector2, br: Vector2) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = tl.x
	c.offset_top = tl.y
	c.offset_right = br.x
	c.offset_bottom = br.y
	root.add_child(c)


func _place(l: Label, anchor: Vector2, tl: Vector2, br: Vector2, align: HorizontalAlignment) -> void:
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_anchor(l, anchor, tl, br)


func _full_panel(col: Color) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var bg := ColorRect.new()
	bg.color = col
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	return c


func _centered_label(parent: Control, text: String, fs: int, col: Color, y: float, h: float) -> Label:
	var l := _label(fs, col)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.5
	l.anchor_bottom = 0.5
	l.offset_top = y
	l.offset_bottom = y + h
	parent.add_child(l)
	return l


# ------------------------------------------------------------- screens

func _build_title() -> void:
	title_screen = Control.new()
	title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_screen)
	# light shading only: the scene behind the menu is the backdrop
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.22)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(shade)
	# the title, high up, so the backdrop and the corpse can be seen
	var t := _centered_label(title_screen, "GRIM PERIMETER", 64, Color(0.75, 0.05, 0.03), -300, 72)
	t.name = "Title"
	_centered_label(title_screen, "they come at night. it is always night.", 16, Color(0.62, 0.6, 0.56), -226, 24)
	menu_theme = _make_menu_theme()
	pages = {}
	pages["main"] = _page_main()
	pages["coop"] = _page_coop()
	pages["maps"] = _page_maps()
	pages["settings"] = _page_settings()
	pages["customise"] = _page_customise()
	pages["controls"] = _page_controls()
	menu_status_label = _label(16, Color(0.95, 0.8, 0.5))
	menu_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_status_label.anchor_left = 0.0
	menu_status_label.anchor_right = 1.0
	menu_status_label.anchor_top = 1.0
	menu_status_label.anchor_bottom = 1.0
	menu_status_label.offset_top = -60
	menu_status_label.offset_bottom = -30
	title_screen.add_child(menu_status_label)
	show_page("main")


func _make_menu_theme() -> Theme:
	var th := Theme.new()
	th.default_font = Art.pixel_font
	th.default_font_size = 16
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0, 0, 0, 0)
	flat.set_content_margin_all(2)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.45, 0.03, 0.02, 0.45)
	hover.set_content_margin_all(2)
	var press := hover.duplicate()
	press.bg_color = Color(0.6, 0.05, 0.03, 0.6)
	for st in [["normal", flat], ["hover", hover], ["pressed", press], ["focus", hover], ["disabled", flat]]:
		th.set_stylebox(st[0], "Button", st[1])
	th.set_color("font_color", "Button", Color(0.82, 0.78, 0.7))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.82))
	th.set_color("font_focus_color", "Button", Color(1.0, 0.92, 0.82))
	th.set_color("font_pressed_color", "Button", Color(1.0, 0.6, 0.5))
	var field := StyleBoxFlat.new()
	field.bg_color = Color(0.05, 0.04, 0.04, 0.75)
	field.border_color = Color(0.35, 0.3, 0.25)
	field.set_border_width_all(2)
	field.set_content_margin_all(6)
	th.set_stylebox("normal", "LineEdit", field)
	th.set_stylebox("focus", "LineEdit", field)
	th.set_color("font_color", "Label", Color(0.82, 0.78, 0.7))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.15, 0.13, 0.12, 0.9)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.6, 0.06, 0.04)
	th.set_stylebox("slider", "HSlider", track)
	th.set_stylebox("grabber_area", "HSlider", fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", fill)
	return th


func _page(backed: bool = false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.theme = menu_theme
	box.add_theme_constant_override("separation", 10 if backed else 0)
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	var outer: Control = box
	if backed:
		# sub-pages get a dark (screen-door dithered) backing so they read over the scene
		var pc := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.015, 0.015, 0.7)
		sb.border_color = Color(0.35, 0.08, 0.05, 0.9)
		sb.set_border_width_all(2)
		sb.set_content_margin_all(18)
		pc.add_theme_stylebox_override("panel", sb)
		pc.add_child(box)
		outer = pc
	outer.anchor_left = 0.5
	outer.anchor_right = 0.5
	outer.anchor_top = 0.5
	outer.anchor_bottom = 0.5
	# the main menu sits to the right of centre, leaving the corpse in the lower left in view
	outer.offset_left = -330 if backed else 140
	outer.offset_right = 330 if backed else 520
	outer.offset_top = -170 if backed else 110
	outer.offset_bottom = -160 if backed else 330   # backed panels grow down to fit their contents
	outer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_screen.add_child(outer)
	box.set_meta("outer", outer)
	return box


func _item(box: Control, text: String, cb: Callable, size: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		cb.call())
	b.mouse_entered.connect(func() -> void: Sfx.play("click", -18.0, 0.2))
	box.add_child(b)
	return b


func _row(box: Control, label: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	box.add_child(r)
	var l := _label(16, Color(0.82, 0.78, 0.7))
	l.text = label
	l.custom_minimum_size = Vector2(190, 0)
	r.add_child(l)
	return r


func show_page(name: String) -> void:
	for k in pages:
		(pages[k].get_meta("outer") as Control).visible = k == name
	if menu_status_label:
		menu_status_label.text = ""
	if name == "customise":
		# (the pages are built before the settings load: show the saved look when it opens)
		if is_instance_valid(look_preview) and look_preview.look != Game.balaclava:
			look_preview.set_look(Game.balaclava)
		_mark_looks()


func _page_main() -> VBoxContainer:
	var box := _page()
	_item(box, "PLAY SOLO", func() -> void: show_page("maps"))
	_item(box, "CO-OP", func() -> void: show_page("coop"))
	_item(box, "CUSTOMISE", func() -> void: show_page("customise"))
	_item(box, "SETTINGS", func() -> void: show_page("settings"))
	_item(box, "CONTROLS", func() -> void: show_page("controls"))
	_item(box, "QUIT", func() -> void: get_tree().quit())
	return box


## Choose a level for a solo game.
func _page_maps() -> VBoxContainer:
	var box := _page(true)
	# (five maps: a wider, taller, tighter page, so every map and BACK fit on a 720p screen)
	box.add_theme_constant_override("separation", 3)
	var outer: Control = box.get_meta("outer")
	outer.offset_left = -400
	outer.offset_right = 400
	outer.offset_top = -174      # (clear of the subtitle under the title at 720p)
	var t := _label(16, Color(0.95, 0.8, 0.5))
	t.text = "CHOOSE A MAP"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	for m in Game.MAPS:
		var id: String = m["id"]
		var b := _item(box, m["name"], func() -> void: get_parent().menu_solo(id), 21)
		b.name = "map_" + id
		var d := _label(13, Color(0.62, 0.6, 0.56))
		d.text = m["desc"]
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.custom_minimum_size = Vector2(740, 0)
		box.add_child(d)
	_item(box, "BACK", func() -> void: show_page("main"), 16)
	return box


var host_map := 0
var host_map_btn: Button


func _page_coop() -> VBoxContainer:
	var box := _page(true)
	var nr := _row(box, "Your name")
	name_edit = LineEdit.new()
	name_edit.text = Net.my_name
	name_edit.max_length = 16
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nr.add_child(name_edit)
	# (kept in a member: a lambda copies locals when it's made, so a local
	# assigned afterwards would still be null inside it)
	host_map_btn = _item(box, "MAP: %s   (click to change)" % Game.MAPS[host_map]["name"], func() -> void:
		host_map = (host_map + 1) % Game.MAPS.size()
		host_map_btn.text = "MAP: %s   (click to change)" % Game.MAPS[host_map]["name"], 16)
	_item(box, "HOST A GAME", func() -> void: get_parent().menu_host(_player_name(), _port(), Game.MAPS[host_map]["id"]), 16)
	var jr := _row(box, "Host IP / port")
	ip_edit = LineEdit.new()
	ip_edit.text = "127.0.0.1"
	ip_edit.placeholder_text = "host address"
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jr.add_child(ip_edit)
	port_edit = LineEdit.new()
	port_edit.text = str(Net.PORT)
	port_edit.custom_minimum_size = Vector2(84, 0)
	jr.add_child(port_edit)
	_item(box, "JOIN", func() -> void: get_parent().menu_join(_player_name(), ip_edit.text.strip_edges(), _port()), 16)
	var hint := _label(16, Color(0.58, 0.56, 0.52))
	hint.text = "Up to 4 players. Share the host's IP. Online: forward UDP %d, or all join one Tailscale / ZeroTier / Radmin VPN network." % Net.PORT
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_item(box, "BACK", func() -> void: show_page("main"), 16)
	return box


func _slider(box: Control, label: String, value: float, lo: float, hi: float, cb: Callable) -> HSlider:
	var r := _row(box, label)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = (hi - lo) / 100.0
	sl.value = value
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(220, 24)
	sl.value_changed.connect(func(v: float) -> void:
		cb.call(v)
		Game.apply_settings()
		Game.save_settings())
	r.add_child(sl)
	return sl


func _toggle(box: Control, label: String, value: bool, cb: Callable) -> void:
	var r := _row(box, label)
	var b := Button.new()
	b.text = "ON" if value else "OFF"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void:
		var on := b.text != "ON"
		b.text = "ON" if on else "OFF"
		Sfx.play("click", -6.0)
		cb.call(on)
		Game.apply_settings()
		Game.save_settings())
	r.add_child(b)


func _page_settings() -> VBoxContainer:
	var box := _page(true)
	_slider(box, "Master volume", Game.vol_master, 0.0, 1.0, func(v: float) -> void: Game.vol_master = v)
	_slider(box, "Music volume", Game.vol_music, 0.0, 1.0, func(v: float) -> void: Game.vol_music = v)
	_slider(box, "Effects volume", Game.vol_sfx, 0.0, 1.0, func(v: float) -> void: Game.vol_sfx = v)
	_slider(box, "Mouse sensitivity", Game.mouse_sens, 0.0005, 0.006, func(v: float) -> void: Game.mouse_sens = v)
	_toggle(box, "Fullscreen", Game.fullscreen, func(on: bool) -> void: Game.fullscreen = on)
	_toggle(box, "Dithering", Game.dither, func(on: bool) -> void: Game.dither = on)
	_item(box, "BACK", func() -> void: show_page("main"), 16)
	return box


var look_btns := {}
var look_preview: Node3D


## CUSTOMISE: pick your balaclava. A live preview of your survivor's head turns
## slowly beside the list; the choice is saved and your teammates see it.
func _page_customise() -> VBoxContainer:
	var box := _page(true)
	var t := _label(16, Color(0.95, 0.8, 0.5))
	t.text = "YOUR BALACLAVA"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(300, 340)
	row.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.3, 0.3)
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.35, PI + 0.5, 0)
	key.light_energy = 1.6
	key.light_color = Color(1.0, 0.86, 0.72)
	w.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.2, -0.9, 0)
	rim.light_energy = 0.9
	rim.light_color = Color(0.85, 0.3, 0.2)
	w.add_child(rim)
	var av = load("res://scripts/avatar.gd").new()
	av.look = Game.balaclava
	w.add_child(av)
	av.set_physics_process(false)
	look_preview = av
	var cam := Camera3D.new()
	cam.fov = 24.0
	w.add_child(cam)
	cam.position = Vector3(0, 1.7, -1.15)
	cam.look_at(Vector3(0, 1.64, 0), Vector3.UP)
	var tw := create_tween().set_loops()
	tw.tween_property(av, "rotation:y", 0.7, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(av, "rotation:y", -0.7, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	for e in ZMesh.BALACLAVAS:
		var id: String = e[0]
		look_btns[id] = _item(col, e[1], func() -> void: _pick_look(id), 18)
	_mark_looks()
	_item(box, "BACK", func() -> void: show_page("main"), 16)
	return box


func _pick_look(id: String) -> void:
	Game.balaclava = id
	Game.save_settings()
	if is_instance_valid(look_preview):
		look_preview.set_look(id)
	_mark_looks()


func _mark_looks() -> void:
	for e in ZMesh.BALACLAVAS:
		var b: Button = look_btns.get(e[0])
		if b:
			b.text = ("> %s <" % e[1]) if e[0] == Game.balaclava else e[1]


func _page_controls() -> VBoxContainer:
	var box := _page(true)
	var l := _label(16, Color(0.78, 0.75, 0.68))
	l.text = "WASD move    SHIFT sprint    SPACE jump\nMOUSE aim    LMB fire    R reload\n1-0 / wheel   weapons    F   flashlight\nE interact    hold E   refill ammo / revive\nB build:  1-0 pick   LMB place   R rotate\nV repair (hammer: hit the glowing weak spot for x3)   X dismantle\nG start the next wave early    ESC pause"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_item(box, "BACK", func() -> void: show_page("main"), 16)
	return box


## Settings toggle: PS1 dithering on the 3D view and the UI.
func apply_dither(on: bool) -> void:
	if post_mat:
		post_mat.set_shader_parameter("dither", 1.0 if on else 0.0)
		post_mat.set_shader_parameter("levels", Game.DITHER_LEVELS if on else 255.0)
	if ui_container and ui_container.material:
		(ui_container.material as ShaderMaterial).set_shader_parameter("alpha_dither", 1.0 if on else 0.0)
		(ui_container.material as ShaderMaterial).set_shader_parameter("levels", Game.DITHER_LEVELS_UI if on else 255.0)


func _player_name() -> String:
	var n := name_edit.text.strip_edges()
	return n if n != "" else "Survivor"


func _port() -> int:
	var p := int(port_edit.text)
	return p if p > 0 and p < 65536 else Net.PORT


func menu_status(t: String) -> void:
	if menu_status_label:
		menu_status_label.text = t
	toast(t)


func _build_pause() -> void:
	pause_menu = _full_panel(Color(0, 0, 0, 0.7))
	pause_menu.visible = false
	_centered_label(pause_menu, "PAUSED", 60, Color(0.8, 0.75, 0.65), -200, 80)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -170
	box.offset_right = 170
	box.offset_top = -90
	box.offset_bottom = 220
	box.add_theme_constant_override("separation", 12)
	pause_menu.add_child(box)
	var sl := _label(18, Color(0.8, 0.78, 0.7))
	sl.text = "Mouse sensitivity"
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.0005
	slider.max_value = 0.006
	slider.step = 0.0001
	slider.value = Game.mouse_sens
	slider.custom_minimum_size = Vector2(300, 24)
	slider.value_changed.connect(func(v: float) -> void:
		Game.mouse_sens = v
		Game.save_settings())
	box.add_child(slider)
	for b in [["Resume", _on_resume], ["Debug", _on_debug], ["Restart", _on_restart], ["Quit", _on_quit]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.add_theme_font_size_override("font_size", 22)
		btn.custom_minimum_size = Vector2(300, 44)
		btn.pressed.connect(b[1])
		box.add_child(btn)
		if b[0] == "Quit":
			quit_btn = btn
		elif b[0] == "Restart":
			restart_btn = btn


func _build_over() -> void:
	over_screen = _full_panel(Color(0.12, 0.0, 0.0, 0.0))
	over_screen.visible = false
	over_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_centered_label(over_screen, "YOU DIED", 90, Color(0.75, 0.04, 0.02), -160, 110)
	over_stats = _centered_label(over_screen, "", 24, Color(0.85, 0.8, 0.7), -30, 80)
	over_hint = _centered_label(over_screen, "[ CLICK TO TRY AGAIN ]", 26, Color(0.95, 0.85, 0.6), 90, 40)


func _build_build_panel() -> void:
	build_panel = Control.new()
	build_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	build_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_panel.visible = false
	root.add_child(build_panel)
	var n := Builds.DEFS.size()
	var sw := 124.0
	var total := sw * n
	for i in n:
		var d: Dictionary = Builds.DEFS[i]
		var slot := ColorRect.new()
		slot.color = Color(0.05, 0.05, 0.05, 0.75)
		slot.anchor_left = 0.5
		slot.anchor_right = 0.5
		slot.anchor_top = 1.0
		slot.anchor_bottom = 1.0
		slot.offset_left = -total * 0.5 + i * sw + 2
		slot.offset_right = slot.offset_left + sw - 4
		slot.offset_top = -172
		slot.offset_bottom = -100
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		build_panel.add_child(slot)
		var l := _label(16, Color(0.85, 0.82, 0.72))
		l.text = "%d\n%s\n%d" % [(i + 1) % 10, SHORT_NAMES.get(d["id"], d["name"]), d["cost"]]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		slot.add_child(l)
		build_slots.append(slot)
	build_info = _label(18, Color(0.9, 0.88, 0.8))
	build_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_info.anchor_left = 0.5
	build_info.anchor_right = 0.5
	build_info.anchor_top = 1.0
	build_info.anchor_bottom = 1.0
	build_info.offset_left = -500
	build_info.offset_right = 500
	build_info.offset_top = -232
	build_info.offset_bottom = -178
	build_panel.add_child(build_info)
	build_target = _label(17, Color(0.7, 0.9, 1.0))
	build_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_target.anchor_left = 0.5
	build_target.anchor_right = 0.5
	build_target.anchor_top = 0.5
	build_target.anchor_bottom = 0.5
	build_target.offset_left = -400
	build_target.offset_right = 400
	build_target.offset_top = 50
	build_target.offset_bottom = 100
	build_panel.add_child(build_target)
	var help := _label(15, Color(0.65, 0.65, 0.6))
	help.text = "BUILD MODE   [LMB] place   [R] rotate   [V] repair with the hammer   [X] dismantle   [B] exit"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.anchor_left = 0.5
	help.anchor_right = 0.5
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = -500
	help.offset_right = 500
	help.offset_top = -98
	help.offset_bottom = -76
	build_panel.add_child(help)


# ------------------------------------------------------------- API used by game

func title_visible() -> bool:
	return title_screen.visible


func hide_title() -> void:
	title_screen.visible = false


func set_crosshair(pos: Vector2, spread: float, hidden: bool) -> void:
	cross_pos = pos
	cross_spread = spread
	cross_hidden = hidden


func hitmarker(killed: bool, head: bool) -> void:
	if jig and killed:
		jig.shove(Vector2(randf_range(-1, 1), -1.0) * (40.0 if head else 25.0))
	hit_t = 0.18 if not killed else 0.3
	hit_kill = killed
	hit_head = head
	Sfx.play("click", -14.0 if not killed else -8.0, 0.1)


func set_ammo(wname: String, mag: int, reserve: int, reloading: bool) -> void:
	var s := "%s|%d|%d|%s" % [wname, mag, reserve, reloading]
	if s == last_ammo:
		return
	last_ammo = s
	weapon_label.text = wname + ("   RELOADING" if reloading else "")
	ammo_label.text = "%d / %d" % [mag, reserve]
	ammo_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.15) if mag == 0 else Color(0.92, 0.88, 0.75))
	if jig:
		if reloading and not last_reloading:
			jig.kick(weapon_label, Vector2(0, 50), randf_range(-1.5, 1.5))      # the reload starts: it lurches
			jig.kick(ammo_label, Vector2(0, 90), 0.0, -1.5)
		elif mag > last_mag and last_mag >= 0 and not reloading:
			jig.kick(ammo_label, Vector2(0, -80), randf_range(-0.8, 0.8), 3.0)  # a fresh mag: it pops
		elif mag == 0 and last_mag > 0:
			jig.kick(ammo_label, Vector2(randf_range(-40, 40), 0), 1.5, 1.0)    # empty: it rattles
	last_mag = mag
	last_reloading = reloading


func set_health(f: float) -> void:
	health_f = f
	health_bar.offset_right = 30 + 236.0 * clampf(f, 0.0, 1.0)
	if jig:
		jig.set_base_right(health_bar, 30 + 236.0 * clampf(f, 0.0, 1.0))


func psychic() -> void:
	psy_t = 0.0
	psy_warp_t = 0.0
	# the warp's two negative flashes (0.1 s apart) at most once a second: a second Shade's hit
	# right after gets the warp without them (keeps it under three flashes a second)
	var flash := psy_flash_t >= 1.0
	if flash:
		psy_flash_t = 0.0
	if post_mat:
		post_mat.set_shader_parameter("psy_flash", 1.0 if flash else 0.0)


func hurt(amount: float) -> void:
	hurt_flash = minf(hurt_flash + amount / 40.0, 1.0)
	if jig:
		var a := clampf(amount / 25.0, 0.3, 2.5)
		jig.shove(Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 160.0 * a)
		jig.kick(health_bar, Vector2(randf_range(-60, 60), randf_range(-40, 40)) * a, randf_range(-1.2, 1.2) * a)
		jig.kick(health_back, Vector2(randf_range(-60, 60), randf_range(-40, 40)) * a, randf_range(-1.0, 1.0) * a)


func toast(t: String) -> void:
	toast_label.text = t
	toast_t = 2.2
	if jig:
		jig.kick(toast_label, Vector2(0, -60), randf_range(-0.5, 0.5), 3.5)


func set_prompt(t: String) -> void:
	if prompt_label.text != t:
		prompt_label.text = t
	if t == "":
		hold_bar.visible = false


## THE BRAZIER waking up: a bar under the crosshair, dull red -> orange -> white-hot as it
## fills (the tier's colour for gold, diamond and uranium fuel), pulsing faster near full.
## Shown while charging or venting (state 1 or 4), hidden otherwise.
func set_charge(f: float, state: int, tier: int = 0) -> void:
	var show := (state == 1 or state == 3 or state == 4) and f > 0.02      # (3, HOT: held full after a release)
	charge_bg.visible = show
	charge_bar.visible = show
	if not show:
		return
	f = clampf(f, 0.0, 1.0)
	charge_bar.offset_right = -80 + 160.0 * f
	var c := Color(0.6, 0.08, 0.02).lerp(Color(1.0, 0.45, 0.08), clampf(f * 2.0, 0.0, 1.0)) if f < 0.5 else Color(1.0, 0.45, 0.08).lerp(Color(1.0, 0.95, 0.8), (f - 0.5) * 2.0)
	match tier:
		4:
			c = c.lerp(Color(1.0, 0.8, 0.2), f * 0.7)
		5:
			c = c.lerp(Color(0.75, 0.9, 1.0), f * 0.7)
		6:
			c = c.lerp(Color(0.35, 1.0, 0.4), f * 0.7)
	var hz := lerpf(2.0, 12.0, f * f)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * TAU * hz)
	c.a = (0.6 if state >= 3 else 0.95) * pulse
	charge_bar.color = c


func set_hold_progress(f: float) -> void:
	hold_bar.visible = f > 0.05
	hold_bar.offset_right = -80 + 160.0 * clampf(f, 0.0, 1.0)


func set_wave_status(wave: int, status: String, remaining: int) -> void:
	wave_label.text = "WAVE %d" % wave if wave > 0 else "PREPARE"
	remain_label.text = "ZOMBIES  %d" % remaining if remaining > 0 else ""
	status_label.text = status


func big_message(t: String, col: Color, sub: String = "") -> void:
	big_label.text = t
	big_label.add_theme_color_override("font_color", col)
	if jig:
		var bb = jig.find(big_label)
		if bb:
			bb.p = Vector2(0, -90)          # it drops in from above and bounces
			bb.v = Vector2.ZERO
			bb.s = 0.5
			bb.r = randf_range(-0.08, 0.08)
	big_sub.text = sub
	if big_tw:
		big_tw.kill()
	big_tw = create_tween()
	big_tw.tween_property(big_label, "modulate:a", 1.0, 0.6)
	big_tw.parallel().tween_property(big_sub, "modulate:a", 1.0, 0.6)
	big_tw.tween_interval(2.6)
	big_tw.tween_property(big_label, "modulate:a", 0.0, 1.2)
	big_tw.parallel().tween_property(big_sub, "modulate:a", 0.0, 1.2)


func set_build_mode(active: bool, index: int) -> void:
	build_panel.visible = active
	for i in build_slots.size():
		(build_slots[i] as ColorRect).color = Color(0.45, 0.32, 0.08, 0.9) if i == index else Color(0.05, 0.05, 0.05, 0.75)


func set_build_info(d: Dictionary, valid: bool, reason: String, target: Node) -> void:
	var t := "%s  -  %d pts    %s" % [d["name"], d["cost"], d["desc"]]
	if not valid:
		t += "\n" + reason
	build_info.text = t
	build_info.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8) if valid else Color(1.0, 0.45, 0.35))
	if target != null and is_instance_valid(target):
		var rc: int = target.repair_cost()
		var rep := "[V] hammer repair" if rc > 0 else "undamaged"
		build_target.text = "%s\n%s    [X] dismantle +%d" % [target.status_text(), rep, target.refund()]
	else:
		build_target.text = ""


func start_minigame(target: Node, ttl: String) -> void:
	minigame.start(target, ttl)


func stop_minigame() -> void:
	minigame.stop()


func open_shop(kind: String, src: Node) -> void:
	shop.open(kind, src)


func close_shop() -> void:
	shop.close()


func menu_open() -> bool:
	return shop.visible


func minigame_active() -> bool:
	return minigame.active


func game_over() -> void:
	over_screen.visible = true
	if Net.is_client():
		over_hint.text = "Waiting for the host to restart..."
	elif Net.online:
		over_hint.text = "[ CLICK TO RESTART FOR EVERYONE ]"
	var w: int = Game.waves.wave if Game.waves else 0
	over_stats.text = "You held out for %d wave%s and put down %d of them." % [w, "" if w == 1 else "s", Game.kills]
	var bg: ColorRect = over_screen.get_child(0)
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.6, 2.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func show_pause(on: bool) -> void:
	pause_menu.visible = on
	if not on and debug_menu != null:
		debug_menu.visible = false
	quit_btn.text = "Leave game" if Net.online else "Quit"
	restart_btn.visible = not Net.is_client()


func _on_points(value: int, delta: int) -> void:
	points_label.text = str(value)
	if delta == 0:
		return
	if jig:
		var a := clampf(absf(delta) / 200.0, 0.4, 3.0)
		if delta > 0:
			jig.kick(points_label, Vector2(0, -50) * a, randf_range(-0.4, 0.4) * a, 1.6 * a)
		else:
			jig.kick(points_label, Vector2(randf_range(-70, 70), 30) * a, randf_range(-0.8, 0.8), -1.0)
	var l := _label(20, Color(0.95, 0.85, 0.4) if delta > 0 else Color(0.95, 0.35, 0.25))
	l.text = ("+%d" if delta > 0 else "%d") % delta
	points_box.add_child(l)
	l.position = Vector2(randf_range(0, 50), randf_range(-4, 4))
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


func _on_debug() -> void:
	if debug_menu == null:
		debug_menu = preload("res://scripts/debug_menu.gd").new()
		root.add_child(debug_menu)
	debug_menu.open()


func _on_resume() -> void:
	get_parent().set_paused(false)


func _on_restart() -> void:
	get_parent().restart()


func _on_quit() -> void:
	if Net.online:
		get_parent().leave_session()
	else:
		get_tree().quit()


# ------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	if not Game.hitch_on:
		_timed_process(delta)
		return
	var t0 := Time.get_ticks_usec()
	_timed_process(delta)
	Game.pa("hud", Time.get_ticks_usec() - t0)


func _timed_process(delta: float) -> void:
	title_t += delta
	var in_game := not title_screen.visible
	for c in [wave_label, remain_label, status_label, points_label, ammo_label, weapon_label, health_bar, health_back]:
		c.visible = in_game
	if Net.online and not title_screen.visible:
		var lines: Array = ["%s (you)" % Net.my_name]
		for pid in Net.avatars:
			var av = Net.avatars[pid]
			if is_instance_valid(av):
				lines.append("%s  %s" % [av.player_name, ["", "- DOWN", "- DEAD"][av.state]])
		team_label.text = "\n".join(lines)
	else:
		team_label.text = ""
	if toast_t > 0.0:
		toast_t -= delta
		toast_label.modulate.a = clampf(toast_t * 2.0, 0.0, 1.0)
	hit_t -= delta
	hurt_flash = move_toward(hurt_flash, 0.0, delta * 1.2)
	if post_mat:
		var low := clampf((0.5 - health_f) * 1.6, 0.0, 0.8)
		post_mat.set_shader_parameter("hurt", maxf(low, hurt_flash * 0.8))
	psy_t += delta
	psy_flash_t += delta
	if not get_tree().paused:
		psy_warp_t += delta
	var tint := clampf(1.0 - psy_t / 3.0, 0.0, 1.0)                  # whole-screen purple: gone in 3 s
	var veins := clampf(1.0 - psy_t / 10.0, 0.0, 1.0)                # bloodshot: fades over 10 s
	veins = veins * (0.6 + 0.4 * veins)
	if post_mat:
		post_mat.set_shader_parameter("psy_tint", tint * tint)
		post_mat.set_shader_parameter("psy_veins", veins)
		if psy_warp_t < PSY_WARP_TIME + 0.1:     # only around a hit (the last write is 0)
			var wk := clampf(1.0 - psy_warp_t / PSY_WARP_TIME, 0.0, 1.0)
			# paused mid-warp: hide it behind the pause menu (it carries on from where it was on resume)
			post_mat.set_shader_parameter("psy_warp", 0.0 if get_tree().paused else wk * (2.0 - wk))   # 1 at the hit, held up, 0 at 0.5 s
			post_mat.set_shader_parameter("psy_warp_t", minf(psy_warp_t, PSY_WARP_TIME))
	var bar := Color(0.6, 0.06, 0.04) if health_f > 0.35 or fmod(title_t, 0.6) < 0.3 else Color(0.95, 0.2, 0.1)
	var blocked := 1.0 if psy_t < 10.0 else 0.0                      # slightly purple while regen is blocked
	health_bar.color = bar.lerp(Color(0.55, 0.12, 0.65), 0.45 * blocked)
	cross.queue_redraw()


func _draw_names() -> void:
	var cam: Camera3D = Game.player.camera
	var font := ThemeDB.fallback_font
	for pid in Net.avatars:
		var av = Net.avatars[pid]
		if not is_instance_valid(av) or av.state == 2 or not av.has_state:
			continue
		var hp: Vector3 = av.head_position()
		if cam.is_position_behind(hp):
			continue
		var d := cam.global_position.distance_to(hp)
		var sp := cam.unproject_position(hp) * Game.VIEW_SHRINK
		var label: String = av.player_name
		var col := Color(0.75, 0.95, 0.75, clampf(1.6 - d / 40.0, 0.35, 1.0))
		if av.state == 1:
			label = "%s - DOWN  [hold E]" % av.player_name
			col = Color(1.0, 0.35, 0.25, 1.0)
		var fs := 16
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		cross.draw_string(font, sp - Vector2(w * 0.5, 0) + Vector2(2, 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, col.a))
		cross.draw_string(font, sp - Vector2(w * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_cross() -> void:
	if Game.player == null or not Game.started or Game.over or title_screen.visible:
		return
	if Net.online:
		_draw_names()
	var p := cross_pos
	if Game.player.mounted != null:
		p = cross.size * 0.5
		var c := Color(1.0, 0.85, 0.5, 0.9)
		cross.draw_arc(p, 14.0, 0.0, TAU, 16, c, 1.5)
		cross.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), c)
	elif Game.player.builder.active:
		cross.draw_rect(Rect2(cross.size * 0.5 - Vector2(2, 2), Vector2(4, 4)), Color(0.4, 1.0, 0.5, 0.8))
		return
	elif p.x >= 0.0 and not Game.player.in_minigame and not Game.player.in_menu:
		var col := Color(0.95, 0.92, 0.85, 0.85)
		if not cross_hidden:
			var g := cross_spread
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				cross.draw_line(p + d * g, p + d * (g + 7.0), Color(0, 0, 0, 0.6), 3.0)
				cross.draw_line(p + d * g, p + d * (g + 7.0), col, 1.5)
		cross.draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0, 0, 0, 0.6))     # (outlined like the arms: it holds against fire)
		cross.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), col)
	if hit_t > 0.0:
		var hc := Color(1, 1, 1, clampf(hit_t * 6.0, 0, 1))
		if hit_kill:
			hc = Color(1.0, 0.15, 0.1, clampf(hit_t * 4.0, 0, 1))
		var s := 7.0 if not hit_kill else 10.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			cross.draw_line(p + d * 5.0, p + d * (5.0 + s), hc, 2.0 if not hit_head else 3.0)
