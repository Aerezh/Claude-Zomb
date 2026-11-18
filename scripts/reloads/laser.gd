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
##              faces the support hand, muzzle up a little, brought in; the support hand drops off
##              the handguard and slides back under the cell, fingers round it, thumb forward.
##   0.16-0.29  the thumb bends onto the paddle and presses it (the latch to -0.30 rad, 0.24-0.29):
##              "release" 0.27 (the latch, the coil's hum sinking).
##   0.30-0.40  the cell comes stiffly down its first 12 mm (the blades unplugging, the rear
##              plungers popping out of their dimples: "detent" 0.31); the gun dips with the yank.
##   0.40       the cap passes the tooth: the latch snaps shut ("latch"); "out" (the scrape and
##              the spent cell's crackle).
##   0.40-0.52  pulled clear, 11 cm, its front dropping 0.22 rad as it comes out; its window
##              shows what's left (dark when it ran dry). Empty: the coils' light dies 0.27-0.45.
##   0.52       let go: the cell falls as one body (debris), the hand flicks open; "drop" 0.95
##              (it lands).
##   0.52-0.80  the hand to the pouch (off screen); 0.80-1.08 back with a fresh, lit cell,
##              tilted, coming in from below and behind.
##   1.08-1.22  indexed under the cradle and straightened (by 1.17), pushed up to 30 mm out.
##   1.22-1.29  anticipation: the hand dips 15 mm.
##   1.29-1.36  the palm slap: the fingers open, the heel of the hand drives it home, the cap
##              cams the latch open over the last 12 mm and the tooth snaps in. SEAT 1.36:
##              "in" (its clack on the frame) and a soft "latch"; the gun kicks up, the window
##              flares and settles.
##   1.42-1.47  the tug (1.5 mm), the gun jolts down.
##   partial:   1.47-1.86 the hand back to the handguard; the coils, dimmed to 0.55 while the cell
##              was out, flare back at the seat; the gun back to aim 1.60-2.25. End 2.30.
##   empty:     1.47-1.70 the hand back to the handguard (it holds the gun now); 1.50-1.84 the gun
##              rolls the other way, a little right, to bring the lever up;
##              1.64-1.86 the firing hand leaves the grip, its wrist turning palm-down over the
##              knob, the index and middle fingers hooking its front (a bolt knob taken from the
##              grip); 1.86-2.08 pulls it back 55 mm ("lever": the slide and the rear stop;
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

# the support hand's fist on the cell, from the cell's centre (cell space): low on its left
# side and toward its front, the fingers under it, the thumb reaching the paddle
const GRIP := Vector3(-0.004, -0.02, -0.02)
# the firing hand over the lever knob (gun space, from the lever node's origin): its wrist
# turned palm-down (KNOB_TURN about the forearm) and cocked (KNOB_PITCH about the gun's X), the
# index and middle fingers curled round the knob's front, as a bolt knob is taken from the grip
const KNOB := Vector3(0.028, 0.002, 0.0)
const KNOB_TURN := 1.57
const KNOB_PITCH := 0.6         # the wrist cocked, so the forearm drops (the elbow down by the side)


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


## A turn of the support hand in the gun's space, as the euler the rig's _hand() takes (it turns
## the hand in its own frame, from its hold).
static func _loc(m: Dictionary, g: Basis) -> Vector3:
	var rb: Basis = (m["lh_rest"] as Transform3D).basis.orthonormalized()
	return (rb.inverse() * g * rb).get_euler()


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
			r._kf(s, [[0.42, Vector3.ZERO], [S_DROP, Vector3(-0.012, 0.0, 0.02)]])]
	if s < 0.80:
		return []
	return [r._kf1(s, [[0.80, 0.16], [1.08, 0.085], [1.22, 0.03], [1.29, 0.045], [S_SEAT, 0.0], [1.42, 0.0], [1.44, 0.0015], [1.47, 0.0]]),
		r._kf1(s, [[0.80, 0.45], [1.08, 0.2], [1.17, 0.0]]),
		r._kf(s, [[0.80, Vector3(-0.02, 0.0, 0.03)], [1.08, Vector3(-0.008, 0.0, 0.01)], [1.18, Vector3.ZERO]])]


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
	# ---- the support hand
	var lh: Node3D = m["lh"]
	var rest_h: Vector3 = (m["lh_rest"] as Transform3D).origin
	var held := cx * GRIP                     # the fist round the cell, wherever the cell is
	var grab := rest * GRIP                   # ... round the seated one
	var hp := rest_h
	var hr := Vector3.ZERO
	var opn := 0.0
	var tilt: float = float(c[1]) if c.size() > 0 else 0.0
	if s < 0.22:
		hp = r._kf(s, [[0.02, rest_h], [0.1, rest_h + Vector3(-0.008, -0.03, 0.05)], [0.22, grab]])
		opn = r._kf1(s, [[0.02, 0.0], [0.08, 0.45], [0.2, 0.1]])
	elif s < S_DROP:
		hp = held
		hr = _loc(m, Basis(Vector3.RIGHT, -tilt))
	elif s < 0.80:
		var let := cx * GRIP
		hp = r._kf(s, [[S_DROP, let], [0.56, let + Vector3(-0.01, -0.012, 0.012)], [0.80, r.POUCH]])
		hr = r._kf(s, [[S_DROP, _loc(m, Basis(Vector3.RIGHT, -0.22))], [0.6, Vector3(-0.5, 0.2, 0.3)], [0.8, Vector3(-0.45, 0, 0)]])
		opn = r._kf1(s, [[S_DROP, 0.0], [0.55, 0.85], [0.75, 0.5]])
	elif s < 1.47:
		hp = held
		hr = _loc(m, Basis(Vector3.RIGHT, -tilt))
		if s >= 1.29:
			# the palm drives it home: the fingers open off it, the heel of the hand under it
			opn = r._kf1(s, [[1.29, 0.0], [1.33, 0.45], [1.4, 0.3], [1.46, 0.0]])
			hp += r._kf(s, [[1.29, Vector3.ZERO], [1.33, Vector3(0.0, -0.006, 0.006)], [S_SEAT, Vector3(0.0, -0.002, 0.004)], [1.42, Vector3.ZERO]])
	else:
		var back := 1.70 if empty else 1.86
		var g2 := rest * GRIP
		hp = r._kf(s, [[1.47, g2], [1.56, g2 + Vector3(-0.01, -0.022, -0.03)], [back - 0.06, rest_h + Vector3(-0.004, -0.008, 0.004)], [back, rest_h]])
		opn = r._kf1(s, [[1.47, 0.0], [1.55, 0.4], [back - 0.05, 0.2], [back, 0.0]])
	r._hand(m, hp, hr)
	if lh != null:
		r._hand_open(lh, opn)
		# the thumb on the paddle: bent down onto it and pressing it back
		var thumb: float = r._kf1(s, [[0.16, 0.0], [0.22, 0.45], [0.27, 0.75], [0.34, 0.75], [0.4, 0.0]])
		if thumb > 0.001 and lh.has_meta("hand_skel"):
			WM.digit(lh.get_meta("hand_skel"), 1, thumb, 1.0)
	# ---- the firing hand, an empty: off the grip to the lever, pull, let it fly, back
	if empty and m.get("rh") != null:
		var rh: Node3D = m["rh"]
		var rr: Vector3 = (m["rh_rest"] as Transform3D).origin
		var kn: Vector3 = (m["bolt_rest"] as Vector3) + KNOB
		var pull := Vector3(0, 0, LEVER)
		var rp := rr
		var turn := 0.0
		var ropn := 0.0
		var hook := 0.0
		if s > 1.64 and s < 2.42:
			rp = r._kf(s, [[1.64, rr], [1.74, rr + Vector3(0.035, 0.035, -0.01)], [1.83, kn + Vector3(0.006, 0.012, -0.004)], [1.86, kn],
				[2.08, kn + pull], [S_RELEASE, kn + pull], [2.2, kn + pull + Vector3(0.016, 0.012, 0.01)], [2.3, rr + Vector3(0.02, 0.02, 0.0)], [2.42, rr]])
			turn = r._kf1(s, [[1.64, 0.0], [1.8, KNOB_TURN], [S_RELEASE, KNOB_TURN], [2.36, 0.0]])
			ropn = r._kf1(s, [[1.64, 0.0], [1.72, 0.3], [1.82, 0.2], [1.86, 0.0], [S_RELEASE, 0.0], [2.19, 0.55], [2.34, 0.2], [2.42, 0.0]])
			hook = r._kf1(s, [[1.8, 0.0], [1.86, 1.0], [S_RELEASE, 1.0], [2.19, 0.0]])
		# (placed on the gun like its hold, not countered: on the grip it turns with the gun too;
		# the turn is about the forearm's own axis, so the wrist rolls and the arm stays put)
		var rb: Basis = (m["rh_rest"] as Transform3D).basis
		var fa: Vector3 = (rb * (rh.get_meta("elbow", Vector3(0.12, -0.05, 0.36)) as Vector3)).normalized()
		rh.transform = Transform3D(Basis(Vector3.RIGHT, KNOB_PITCH * turn / KNOB_TURN) * Basis(fa, turn) * rb, rp)
		r._hand_open(rh, ropn)
		if hook > 0.001 and rh.has_meta("hand_skel"):
			WM.digit(rh.get_meta("hand_skel"), 2, 0.8, hook)
			WM.digit(rh.get_meta("hand_skel"), 3, 0.5, hook)
		elif r._once("rh_fingers", s >= 2.19):
			r._hand_open(rh, 0.3)
			r._hand_open(rh, ropn)
		# the lever: drawn back with the hand, held, let go to fly home on its spring
		if s >= 1.86 and s < S_RELEASE:
			r.bolt_hold = clampf(rp.z - kn.z, 0.0, LEVER)
		if r._once("lever_go", s >= S_RELEASE):
			r.bolt = LEVER
			r.bolt_v = 0.0
			r.rv += Vector3(0.25, -0.1, 0.18)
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
