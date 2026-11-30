## The HELIOS LASER's reload (scripts/guns/laser.gd builds the gun, tools/blender/helios.py the
## model). The Helios is fictional, so its reload is the real procedure of the hardware it is
## built from:
##   - the capacitor cell is held like a cordless-tool battery pack (DeWalt 20 V MAX manuals,
##     e.g. DCD790/DCF886: "press the release button and firmly pull the battery pack out";
##     to fit it, slide it in until it locks): a spring latch whose tooth sits in a pocket in
##     the pack, the terminal blades in the tool's block; the pack is stiff while the blades
##     leave their clips, then free;
##   - the rifle around it is handled like a box-magazine rifle with a right-side charging
##     handle (FM 3-22.9 workspace reload; the Barrett M82A1 operator's manual: "grasp the
##     charging handle with the right hand and pull it to the rear"; a bolt-action's bolt knob,
##     taken palm-down by the firing hand): the gun brought into the workspace and rolled so
##     the well faces the support hand, the old one stripped and dropped, the new one indexed,
##     pushed home with a palm slap and tugged, and, run dry, the action charged;
##   - the capacitor bank charging from the cell (a photo-flash or defibrillator bank): a
##     rising whine, then a ready click.
## Sources: DeWalt DCD790 / DCF886 manuals (manualslib.com), DeWalt 20 V MAX battery guide;
## Barrett M82A1 operator's manual (scribd.com copy); US Army FM 3-22.9 ch. 4 (reloading, the
## workspace); the research brief's HELIOS section and
## its craft notes (scratchpad me/research/brief.md, craft.json): workspace pose, anticipation,
## overlap, sound on the contact frame, the spent cell's dark window, the right hand on the lever.
##
## The latch is at the cradle's FRONT (a paddle under its pin, the tooth above it in the cell's
## front-cap pocket), so the support hand works it: the thumb presses the paddle back while the
## fingers hold the cell, as a cordless pack is held and released in one hand. The charging
## lever is on the right of the receiver 3 cm ahead of the grip, so the firing hand charges it,
## as on an M82; the support hand holds the gun on the handguard meanwhile.
##
## Lengths: the stat is 2.6 s. Partial (charge left, the bank still primed: no lever) 2.30 s
## (-11.5%); empty (a dead cell and a drained bank: the lever charges it) 2.75 s (+6%).
## Beats, in seconds (the same in both up to 1.46):
##   0.00-0.24  workspace: the gun twitches up, then rolls left (top to the right) so the cradle
##              faces the support hand, muzzle up a little, brought in; the support hand opens, drops
##              off the handguard and comes up under the cell from below (its second hold "cell":
##              the palm under its exposed lower third, fingers up its right side, thumb up its left
##              and forward to the paddle).
##   0.16-0.29  the thumb bends onto the paddle and presses it (the latch to -0.30 rad, 0.24-0.29):
##              "release" 0.27 (the latch, the coil's hum sinking).
##   0.30-0.40  the cell comes stiffly down its first 12 mm (the blades unplugging, the rear
##              plungers popping out of their dimples: "detent" 0.31); the gun dips with the yank.
##   0.40       the cap passes the tooth: the latch snaps shut ("latch"); "out" (the scrape and
##              the spent cell's crackle).
##   0.40-0.52  pulled clear, 11 cm, a little forward (away from the firing hand's fingers), its
##              front dropping 0.22 rad as it comes out (the hand's own hold on it, the thumb off the
##              paddle); its window
##              shows what's left (dark when it ran dry). Empty: the coils' light dies 0.27-0.45.
##   0.52       let go: the cell falls as one body (debris), the hand flicks open; "drop" 0.95
##              (it lands).
##   0.52-0.80  the hand to the pouch (off screen); 0.80-1.08 back with a fresh, lit cell,
##              tilted, coming in from below and a little in front (clear of the firing hand).
##   1.08-1.22  indexed under the cradle and straightened (by 1.17), pushed up to 30 mm out.
##   1.22-1.29  anticipation: the hand dips 15 mm.
##   1.29-1.36  the palm slap: the hand drives it home from under it, the cap
##              cams the latch open over the last 12 mm and the tooth snaps in. SEAT 1.36:
##              "in" (its clack on the frame) and a soft "latch"; the gun kicks up, the window
##              flares and settles.
##   1.42-1.47  the tug (1.5 mm), the gun jolts down.
##   partial:   1.47-1.86 the hand back to the handguard; the coils, dimmed to 0.55 while the cell
##              was out, flare back at the seat; the gun back to aim 1.60-2.25. End 2.30.
##   empty:     1.47-1.70 the hand back to the handguard (it holds the gun now); 1.50-1.84 the gun
##              rolls the other way, a little right, to bring the lever up;
##              1.64-1.86 the firing hand leaves the grip out to the right and comes to the knob
##              from beside the receiver, the palm toward it (never over the rail and scope), the
##              index finger hooking the knob's front; 1.86-2.08 pulls it back 55 mm ("lever": the slide and the rear stop;
##              "rack": the bank's whine starts, and the coils' light climbs with it, rippling);
##              2.15 lets go: the lever flies home on its spring (the clack 2.28), the hand flicks
##              open; 2.15-2.42 back to the grip; 2.58 the whine's ready click, the coils flare and
##              settle; the gun back to aim 2.20-2.65. End 2.75.
## Sounds (audio/reload/laser_*.ogg): release, out, in, rack from audio/reloads.py; latch,
## detent, drop and lever from audio/reload_laser.py.
## Moves (reset() restores what the rig doesn't): the cell ("mag", the rig), the cell latch,
## the lever (bolt_hold, the rig's spring), both hands and their fingers (the rig), and the
## materials of the cell's window ("battery") and the glowing parts ("glow"), which this file
## swaps for its own copies while it runs.

const WM = preload("res://scripts/weapon_models.gd")

const LATCH_OPEN := -0.30       # rad about X (the gun's builder, extra "latch_open")
const T_PART := 2.30            # the designed lengths (s): the timeline below is in these seconds
const T_EMPTY := 2.75
const TOOTH := 0.012            # how far down the cell comes before its cap passes the latch's tooth
const LEVER := 0.055            # the lever's pull (m, of its 0.07 slot)
const S_SEAT := 1.36
const S_DROP := 0.52
const S_RELEASE := 2.15         # empty: the lever let go

# the support hand on the cell: its baked second hold "cell" (scripts/guns/laser.gd extra_holds: the
# palm under the cell's exposed lower third, the fingers up its right side, the thumb up its left
# and forward to the latch paddle); the thumb's pad pressed onto the paddle's front face (latch
# space, 3 mm in front of it), so it turns with the latch
const PADDLE := Vector3(0.0, -0.029, -0.037)
# the firing hand on the lever (study_3 R5): beside the receiver, the palm in toward it (it never
# rolls over the rail and scope), the index finger hooked round the knob's front face, the others
# curled below it (the knob is 14 mm tall: room for one finger's pad);
# the knob sticks 14 mm out of the receiver's right side (lever space, x -10..+12 mm, front z -14 mm)
const KNOB_HOOK := Vector3(0.0205, 0.0, -0.019)      # the index pad on the knob's front face
const KNOB_N := Vector3(-1.0, 0.12, 0.05)          # the palm's facing (root space): in toward the receiver, a touch up (the hand below the rail)
const KNOB_ARM := Vector3(0.35, -0.25, 0.9)        # the forearm back along the receiver's right side, out and down (gun space):
                                                   # the fingers point forward past the knob and curl in round its front
const KNOB_F := [0.3, 0.25, 0.6, 1.2, 1.2, 1.25]  # the index hooked, the others curled into the palm, the thumb along them
const R_OFF := 1.64             # empty: the firing hand leaves the grip
const R_BACK := 2.42            # ... and is back on it


## Where _clear_hand looks (the grids are sampled as the gun is built).
static func clear_parts() -> Array:
	return ["mag", "bolt", "body"]


static func length(r, d: Dictionary, empty: bool) -> float:
	return float(d["reload"]) * ((T_EMPTY if empty else T_PART) / 2.6)


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	# what the outgoing cell still holds (its window shows it), and private copies of the glow
	# materials: the rig drives the shared ones every frame (a reload shows the window full)
	r.reload_ev["c0"] = clampf(float(r.mags[r.cur]) / maxf(float(d["mag"]), 1.0), 0.0, 1.0)
	var win: MeshInstance3D = m.get("battery")
	if win != null and _own(win) is ShaderMaterial:
		r.reload_ev["win_mat"] = _own(win).duplicate()
		r.reload_ev["win_tint"] = (_own(win) as ShaderMaterial).get_shader_parameter("tint")
	var gl: Array = m.get("glow", [])
	if gl.size() > 0 and _own(gl[0]) is ShaderMaterial:
		var g: ShaderMaterial = _own(gl[0])
		r.reload_ev["glow_mat"] = g.duplicate()
		r.reload_ev["glow_tint"] = g.get_shader_parameter("tint")


## A glowing part's light at `energy` (of `full`): dimmer, its glass goes dark too (the tint
## is the lit colour; a dead cell's window is near black, not blue).
static func _lit(mat: ShaderMaterial, tint, energy: float, full: float) -> void:
	var k := clampf(energy / maxf(full, 0.01), 0.0, 1.0)
	mat.set_shader_parameter("emission_energy", energy)
	if tint is Color:
		mat.set_shader_parameter("tint", Color(0.012, 0.013, 0.016).lerp(tint, 0.03 + 0.97 * k * k))


## The mesh's own material (the rig's), remembered so reset() can put it back.
static func _own(mi: MeshInstance3D) -> Material:
	if not mi.has_meta("rl_live"):
		mi.set_meta("rl_live", mi.material_override)
	return mi.get_meta("rl_live")


static func _design(r) -> float:
	return T_EMPTY if r.reload_empty else T_PART


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`.
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float) -> void:
	var k: float = r.reload_total / _design(r)
	if r._once("snd_" + ev + str(s_hit), s * k >= s_hit * k - hit_at):
		r._rsnd(ev, vol)


## The cell's travel down out of the cradle (m along its -Y), its tilt (rad about X, the
## front dropping) and its drift (gun space), at design second s; [] while it's gone.
static func _cell(r, s: float) -> Array:
	if s < S_DROP:
		return [r._kf1(s, [[0.30, 0.0], [0.40, TOOTH], [S_DROP, 0.11]]),
			r._kf1(s, [[0.44, 0.0], [S_DROP, 0.22]]),
			r._kf(s, [[0.42, Vector3.ZERO], [S_DROP, Vector3(-0.012, 0.0, -0.012)]])]
	if s < 0.80:
		return []
	return [r._kf1(s, [[0.80, 0.16], [1.08, 0.085], [1.22, 0.03], [1.29, 0.045], [S_SEAT, 0.0], [1.42, 0.0], [1.44, 0.0015], [1.47, 0.0]]),
		r._kf1(s, [[0.80, 0.45], [1.08, 0.2], [1.17, 0.0]]),
		r._kf(s, [[0.80, Vector3(-0.02, 0.0, -0.02)], [1.08, Vector3(-0.008, 0.0, -0.008)], [1.18, Vector3.ZERO]])]


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var empty: bool = r.reload_empty
	var s: float = t * _design(r)
	# ---- the gun (camera space): a twitch up, then into the workspace (rolled left so the
	# cradle faces the support hand, muzzle up a little, brought in); a kick at the seat (the
	# springs), and on an empty rolled the other way for the firing hand to reach the lever
	var w_p := Vector3(-0.038, 0.018, 0.03)
	var w_r := Vector3(0.2, 0.3, -0.5)
	var dp: Vector3
	var dr: Vector3
	if not empty:
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.24, w_p], [0.40, w_p + Vector3(0, -0.006, 0)],
			[0.52, w_p], [1.36, w_p + Vector3(0, 0.004, 0)], [1.6, w_p], [2.25, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.04)], [0.24, w_r], [1.0, w_r + Vector3(0.03, 0.0, 0.03)],
			[1.6, w_r], [2.25, Vector3.ZERO]])
	else:
		var k_p := Vector3(-0.03, 0.0, 0.01)            # the lever pose: rolled a little right
		var k_r := Vector3(0.06, 0.1, 0.15)
		dp = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.0, 0.004, 0.0)], [0.24, w_p], [0.40, w_p + Vector3(0, -0.006, 0)],
			[0.52, w_p], [1.36, w_p + Vector3(0, 0.004, 0)], [1.5, w_p], [1.84, k_p], [2.08, k_p + Vector3(0, 0, 0.006)],
			[2.2, k_p], [2.65, Vector3.ZERO]])
		dr = r._kf(s, [[0.0, Vector3.ZERO], [0.05, Vector3(0.03, 0.0, 0.04)], [0.24, w_r], [1.0, w_r + Vector3(0.03, 0.0, 0.03)],
			[1.5, w_r], [1.84, k_r], [2.15, k_r + Vector3(-0.03, 0.0, 0.0)], [2.65, Vector3.ZERO]])
	r._pose_r = dr
	# ---- the cell
	var cell: Node3D = m["mag"]
	var rest: Transform3D = m["mag_rest"]
	var axis := rest.basis.y.normalized()
	var size: Vector3 = cell.get_meta("size", Vector3(0.056, 0.056, 0.104))
	var c := _cell(r, s)
	var cx := rest
	if c.size() > 0:
		cx = Transform3D(rest.basis * Basis(Vector3.RIGHT, -float(c[1])), rest.origin - axis * float(c[0]) + c[2])
		cell.transform = cx
	cell.visible = c.size() > 0
	var out: float = float(c[0]) if c.size() > 0 else 1.0
	# ---- the latch: pressed by the thumb and held while the cell starts down; it snaps shut
	# once the cap has passed the tooth. The new cell's cap cams it open the last 12 mm in.
	var la := 0.0
	if s < S_DROP:
		la = r._kf1(s, [[0.24, 0.0], [0.29, LATCH_OPEN], [0.36, LATCH_OPEN]])
		if out > TOOTH:
			la = 0.0
	elif s < S_SEAT and out < TOOTH:
		la = LATCH_OPEN * 0.8 * clampf(1.0 - out / TOOTH, 0.0, 1.0)
	var latch: Node3D = m.get("cell_latch")
	if latch != null:
		latch.rotation = Vector3(la, 0.0, 0.0)
	# ---- the glow: the outgoing cell's window shows what's left in it; the coils' light dies
	# with an empty cell and comes back with the bank's charge (the lever); a fresh cell's window
	# is full and flares as its blades meet the terminals
	var c0: float = float(r.reload_ev.get("c0", 0.0))
	var win: MeshInstance3D = m.get("battery")
	var wm: ShaderMaterial = r.reload_ev.get("win_mat")
	if win != null and wm != null:
		var lvl := 0.003 + 1.44 * c0 * c0
		if s >= 0.6:
			lvl = 1.44 + r._kf1(s, [[S_SEAT - 0.005, 0.0], [S_SEAT + 0.02, 1.2], [S_SEAT + 0.05, 0.2], [S_SEAT + 0.07, 0.8], [S_SEAT + 0.2, 0.0]])
		_lit(wm, r.reload_ev.get("win_tint", Color.WHITE), lvl, 1.44)
		win.material_override = wm
	var gm: ShaderMaterial = r.reload_ev.get("glow_mat")
	if gm != null:
		# (scaled from the rig's own level, which still carries a fading beam's glow)
		var g0: float = float((_own(m["glow"][0]) as ShaderMaterial).get_shader_parameter("emission_energy"))
		var g := g0
		if empty:
			g = g0 * r._kf1(s, [[0.27, 1.0], [0.45, 0.03], [1.86, 0.03], [2.5, 0.75], [2.58, 1.9], [2.7, 1.0]])
			if s > 1.86 and s < 2.56:
				g *= 0.85 + 0.15 * sin(s * 90.0)          # the bank's ripple as it charges
		else:
			g = g0 * r._kf1(s, [[0.27, 1.0], [0.4, 0.55], [S_SEAT, 0.55], [S_SEAT + 0.05, 1.5], [S_SEAT + 0.25, 1.0]])
		_lit(gm, r.reload_ev.get("glow_tint", Color.WHITE), g, g0)
		for mi in m.get("glow", []):
			(mi as MeshInstance3D).material_override = gm
	# ---- the support hand (placed by its palm: the rig's hand_rest / hand_on / hand_pose)
	var lh: Node3D = m["lh"]
	if lh != null and lh.has_meta("hand_skel"):
		_support(r, m, s, empty, cx, c.size() > 0)
	# ---- the firing hand, an empty: off the grip to the lever, pull, let it fly, back
	if empty and m.get("rh") != null:
		_lever(r, m, s)
	# ---- the spent cell falls away (the shell and its core as one body, the window as it is)
	if r._once("drop", s >= S_DROP):
		var vel: Vector3 = r.player.velocity + root.global_basis * Vector3(-0.25, -0.45, 0.3)
		_drop(cell, wm, size, vel)
		r.rv += Vector3(0.2, 0.0, 0.15)
	# ---- impacts
	if r._once("pull", s >= 0.31):
		r.rv += Vector3(-0.25, 0.0, -0.1)          # the cell yanked off its blades
	if r._once("slam", s >= S_SEAT):
		r._slam(m, Vector3(1.3, -0.35, 0.6))
	if r._once("tug", s >= 1.43):
		r.rv += Vector3(-0.3, 0.0, 0.0)
	# ---- sounds, each on its contact frame
	_snd(r, "release", s, 0.27, 0.0, -6.0)
	_snd(r, "detent", s, 0.31, 0.0, -5.0)
	_snd(r, "out", s, 0.40, 0.0, -3.0)
	_snd(r, "latch", s, 0.40, 0.0, -6.0)
	_snd(r, "drop", s, 0.95, 0.0, -9.0)
	_snd(r, "in", s, S_SEAT, 0.06, -1.0)
	_snd(r, "latch", s, S_SEAT + 0.005, 0.0, -9.0)
	if empty:
		_snd(r, "lever", s, 1.86, 0.0, -3.0)
		_snd(r, "rack", s, 2.58, 0.62, -3.0)
	return [dp, dr]


## The spent cell as one falling body: its shell, with its window inside it (the world's
## materials, not the viewmodel's, which would draw through walls).
static func _drop(cell: Node3D, wm: ShaderMaterial, size: Vector3, vel: Vector3) -> void:
	var shell: MeshInstance3D = null
	var core: MeshInstance3D = null
	for mi in cell.get_children():
		if mi is MeshInstance3D:
			if shell == null:
				shell = mi
			else:
				core = mi
	if shell == null:
		return
	var rb: RigidBody3D = Fx.debris(shell.mesh, _world_mat(shell.material_override), cell.global_transform, size, vel,
		Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)), 10.0, 0.4)
	if rb != null and core != null:
		var w := MeshInstance3D.new()
		w.mesh = core.mesh
		w.material_override = _world_mat(wm if wm != null else core.material_override)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(w)


static func _world_mat(mat: Material) -> Material:
	if mat is ShaderMaterial:
		var w: ShaderMaterial = (mat as ShaderMaterial).duplicate()
		w.set_shader_parameter("viewmodel", false)
		return w
	return mat


## A pose moved by `v` (root space), its fingers opened to `opn` (>= 0), its second hold eased to `hw`
## (>= 0), its wrist relaxed to `w` (>= 0).
static func _moved(p: Dictionary, v: Vector3, opn: float = -1.0, hw: float = -1.0, w: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if opn >= 0.0:
		var f: Array = (p["f"] as Array).duplicate()
		f[0] = opn
		o["f"] = f
	if hw >= 0.0:
		o["hw"] = hw
	if w >= 0.0:
		o["w"] = w
	return o


## The hold with its fingers unwrapped off a grip by `k` (0..1): the middle, ring and little fingers'
## joints straightened together, so the tips come away round the grip's front, not across it (the
## index, at the post's top under the handguard, stays as it is).
static func _unwrap(p: Dictionary, k: float) -> Dictionary:
	var o := p.duplicate()
	o["f"] = [0.0, 0.0, 0.0, -0.9 * k, -1.1 * k, -1.2 * k, 0.0]
	return o


## Whether the support hand's hold is a vertical foregrip's (the gunsmith's grip upgrade).
static func _on_post(m: Dictionary) -> bool:
	return m.has("lh_main") and not (m["lh_main"] as Transform3D).is_equal_approx(m["lh_rest"])


## The support hand: off the handguard and down under the cell, the cell taken in its hold (the
## thumb on the latch paddle, pressing it), pulled, let go; to the pouch and back with a fresh one,
## indexed, the heel of the hand driving it home, a tug; back under the handguard from below (never
## over the coils).
static func _support(r, m: Dictionary, s: float, empty: bool, cx: Transform3D, shown: bool) -> void:
	var rest: Transform3D = m["mag_rest"]
	var axis: Vector3 = rest.basis.y.normalized()
	var p_rest: Dictionary = r.hand_rest(m, "l")
	var post := _on_post(m)
	# off the handguard (or the foregrip post): the fingers open, down and back; from a post, out to its left first
	var off_v := Vector3(-0.045, -0.02, 0.03) if post else Vector3(-0.004, -0.04, 0.035)
	var p_off: Dictionary = _moved(p_rest, off_v, 0.55, -1.0, 0.6)
	var on_rest: Dictionary = r.hand_on(m, "l", rest, "cell")
	# under the seated cell, 25 mm below its hold, the fingers half open: they come up its sides
	var under: Dictionary = _moved(on_rest, -axis * 0.035 + Vector3(-0.012, 0.0, 0.01), 0.55, 0.95)
	var p: Dictionary
	var thumb_w := 0.0
	var back := 1.70 if empty else 1.86
	if s < 0.22:
		if post:
			# (off a foregrip post: the fingers unwrapped and the hand slid down off its foot first)
			p = r.hand_path(s, [[0.02, p_rest], [0.05, _unwrap(p_rest, 0.5)], [0.08, _moved(_unwrap(p_rest, 1.0), Vector3(0.0, -0.03, 0.0))],
				[0.12, p_off], [0.17, under], [0.22, on_rest]])
		else:
			p = r.hand_path(s, [[0.02, p_rest], [0.1, p_off], [0.17, under], [0.22, on_rest]])
		thumb_w = 0.0
	elif s < S_DROP:
		p = r.hand_on(m, "l", cx, "cell")
		thumb_w = r._kf1(s, [[0.22, 0.0], [0.25, 0.65], [0.36, 0.65], [0.42, 0.0]])
	elif s < 0.80:
		# (from the cell where it let go of it: the cell itself is gone, cx is back at its seat)
		var at: Dictionary = r.hand_on(m, "l", _cell_xf(r, rest, S_DROP - 0.0005), "cell")
		var pouch: Dictionary = r.hand_pose(m, "l", r.POUCH, "palm", Vector3(0.3, 1.0, 0.0), Vector3(-0.6, -0.75, 0.3), [0.5], 1.0)
		var fresh: Dictionary = r.hand_on(m, "l", _cell_xf(r, rest, 0.80), "cell")
		p = r.hand_path(s, [[S_DROP, at], [0.56, _moved(at, Vector3(-0.015, -0.04, 0.012), 0.85, 0.65)], [0.68, pouch],
			[0.74, _moved(fresh, Vector3(-0.03, -0.10, 0.04), 0.5, 0.0, 1.0)], [0.80, fresh]])
	elif s < 1.47:
		p = r.hand_on(m, "l", cx, "cell")
		if s >= 1.27:
			# the palm drives it home: the fingers open off it, the heel of the hand under it
			var k: float = r._kf1(s, [[1.27, 0.0], [1.31, 1.0], [S_SEAT, 1.0], [1.44, 0.0]])
			p = _moved(p, -axis * 0.004 * k)
	else:
		var on2: Dictionary = r.hand_on(m, "l", rest, "cell")
		var low: Dictionary = _moved(on2, -axis * 0.04 + Vector3(-0.012, 0.0, 0.0), 0.55, 0.65, 0.6)
		var below: Dictionary = _moved(p_rest, Vector3(-0.065, -0.03, 0.02) if post else Vector3(-0.002, -0.045, 0.03), 0.5, -1.0, 0.5)
		var keys := [[1.47, on2], [1.5, _moved(on2, -axis * 0.02)], [1.56, low], [back - 0.08, below], [back, p_rest]]
		if post:
			keys = [[1.47, on2], [1.5, _moved(on2, -axis * 0.02)], [1.56, low], [back - 0.1, below],
				[back - 0.05, _moved(_unwrap(p_rest, 1.0), Vector3(0.0, -0.03, 0.0))], [back - 0.02, _unwrap(p_rest, 0.5)], [back, p_rest]]
		p = r.hand_path(s, keys)
	if thumb_w > 0.001:
		var latch: Node3D = m.get("cell_latch")
		if latch != null:
			p = r.hand_with_aim(p, 1, latch.transform * PADDLE, 0.8, thumb_w)
	r.hand_apply(m, p, true)
	# the backstop: nothing of the hand inside the gun, or inside a cell it isn't holding by its hold
	if not (p["pos"] as Vector3).is_equal_approx(p_rest["pos"]):
		var parts: Array = ["body"]
		if shown:
			parts.append("mag")
		r._clear_hand(m, "l", parts)


## The cell's transform at design second s (as anim places it).
static func _cell_xf(r, rest: Transform3D, s: float) -> Transform3D:
	var c := _cell(r, s)
	if c.is_empty():
		return rest
	var axis := rest.basis.y.normalized()
	return Transform3D(rest.basis * Basis(Vector3.RIGHT, -float(c[1])), rest.origin - axis * float(c[0]) + c[2])


## The firing hand on an empty: off the grip out to the right, round to the lever's knob from the
## side (the palm toward the receiver), the index hooked on its front; drawn back, let go
## (the hand flicks out of its way), back the same way onto the grip.
static func _lever(r, m: Dictionary, s: float) -> void:
	var rh: Node3D = m["rh"]
	var kn: Vector3 = (m["bolt_rest"] as Vector3) + KNOB_HOOK
	var pull := Vector3(0, 0, LEVER)
	if s > R_OFF and s < R_BACK and rh.has_meta("hand_skel"):
		var rrest: Dictionary = r.hand_rest(m, "r")
		var arm: Vector3 = (r._cam_to_root(m).inverse() * KNOB_ARM).normalized()
		var k0: Dictionary = r.hand_pose(m, "r", kn, "index", KNOB_N, arm, KNOB_F, 1.0)
		var k1: Dictionary = r.hand_pose(m, "r", kn + pull, "index", KNOB_N, arm, KNOB_F, 1.0)
		var off_grip := _moved(rrest, Vector3(0.045, -0.012, 0.0), 0.6, -1.0, 0.5)
		# (onto the grip with the thumb held off it, round the grip's left side last)
		var land := _moved(rrest, Vector3(0.0, 0.0, 0.0), -1.0, -1.0, 0.15)
		land["f"] = [0.0, 0.12, 0.0, 0.0, 0.0, 0.0, 0.0]
		var rp: Dictionary = r.hand_path(s, [[R_OFF, rrest], [1.70, off_grip], [1.78, _moved(k0, Vector3(0.03, 0.006, -0.004), 0.6)],
			[1.86, k0], [2.08, k1], [S_RELEASE, k1], [2.2, _moved(k1, Vector3(0.025, 0.01, 0.01), 0.7)],
			[2.32, off_grip], [2.385, land], [R_BACK, rrest]])
		r.hand_apply(m, rp, s < 1.78 or s > 2.24)
		if (rp["pos"] as Vector3).distance_to(rrest["pos"]) > 0.008:
			r._clear_hand(m, "r", ["body", "bolt"])
		# the lever: drawn back with the hand, held, let go to fly home on its spring
		if s >= 1.86 and s < S_RELEASE:
			r.bolt_hold = clampf(r._kf1(s, [[1.86, 0.0], [2.08, LEVER]]), 0.0, LEVER)
	elif s >= R_BACK and r._once("rh_home", true):
		rh.transform = m["rh_rest"]
		r._restore_hold(rh)
	if r._once("lever_go", s >= S_RELEASE):
		r.bolt = LEVER
		r.bolt_v = 0.0
		r.rv += Vector3(0.25, -0.1, 0.18)


static func reset(r, m: Dictionary) -> void:
	var latch = m.get("cell_latch")
	if latch is Node3D:
		(latch as Node3D).rotation = Vector3.ZERO
	var parts: Array = m.get("glow", []).duplicate()
	if m.get("battery") != null:
		parts.append(m["battery"])
	for mi in parts:
		if mi is MeshInstance3D and (mi as MeshInstance3D).has_meta("rl_live"):
			(mi as MeshInstance3D).material_override = (mi as MeshInstance3D).get_meta("rl_live")
