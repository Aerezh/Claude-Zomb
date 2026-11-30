## The SAWBLADE CROSSBOW's reload (scripts/guns/sawbow.gd builds the gun, tools/blender/sawbow.py the
## model): a heavy recurve crossbow, spanned by hand with a foot in its stirrup, then loaded.
##
## The real procedure (sources: the research brief's SAWBLADE section and sawbow.json in the
## scratchpad's me/research, which were written without retrieved sources, so the cocking was checked
## here, from web search excerpts (the pages themselves could not be fetched): bowhunter-ed.com "Cocking the Crossbow" (state hunter-education study guides: the front of the
## bow on the ground, the ball of the foot in the stirrup, both hands on the string either side of the
## rail, "keeping your arms straight, stand up, exerting even pressure on both sides" until the string
## locks; an uneven pull throws the shots), the NRA Family "How to Safely Load & Unload Crossbows" and
## TenPoint's owner's manuals (cock first, then load; the safety at FIRE before cocking; the bolt slid
## back under the retention spring and given a firm push until it is past the anti-dry-fire device and
## against the string; never dry-fire; the only way to decock is to shoot), field and stream / shooting
## time guides (a rope cocker takes up to half the draw weight); Payne-Gallwey, "The Crossbow" (1903)
## for the steel-prod bows and their stirrups):
##   - the crossbow comes off the shoulder and goes down muzzle first, turned over so its top faces
##     the shooter; the stirrup lands on the ground and a boot pins it;
##   - the support hand leaves the foregrip first, the firing hand as the bow goes over (study_3: it
##     keeps the grip as long as it can; a hand can't stay on the grip through a 180 deg turn); both
##     hook the string outboard of the stopper arms, overhand, the palms toward the shooter and the
##     string in the crook of the fingers, the thumbs along the index (the right hand on the shooter's
##     right, which is the gun's left with it turned over);
##   - one even deadlift, arms straight, legs and back: the string comes off the stoppers (the
##     heaviest part of the pull), the limbs bend back about their pockets, the string's middle stays
##     straight between the hands and its outer lengths run from the limb tips to the hands; at the
##     latch the claws snap up round the pusher on the string's centre ("clack"); the hands let go and
##     the string settles into its V;
##   - out of the stirrup, the gun swung back up and over, the right hand back on the grip;
##   - the left hand draws a blade from the sheath on the left thigh (pinched at its plate inside the
##     gullets, the thumb on top, the index under it, the palm outboard of the rim, never on the teeth),
##     brings it up behind the latch (never across the drawn string), takes it on its finger pads from
##     above, lays it flat on the deck AHEAD of the
##     retainer (behind the folding front sight), and slides it back 55 mm: the retainer's roller rides
##     up the rear edge onto the face, the rim drops onto the pusher's shelf against its lip and lifts
##     the anti-dry-fire feeler (the trigger can now release); a press of the fingers to feel it seated,
##     then the hand goes back under the foregrip and the gun to the shoulder.
##   The research's 6 s real cycle is compressed here (game balance); the strain beat keeps 0.59 s.
##   Not shown: the safety (the model has a tang safety moulded into the body, not a moving part) and
##   a rope cocker or crank (the pulley studs are on the stock, but a plain hand-and-stirrup span is
##   the stock procedure and fits the time).
##
## Lengths (game balance, the stat 1.5 s): run dry (the string forward after a shot): 1.85 s (+23%:
## the real procedure adds the whole cocking step); the string already in the latch (a reload cut off
## after the latch beat, remembered by the root's "sawbow_cocked" meta): a blade only, 1.3 s (-13%).
## (The magazine holds one, so a "partial" reload with a round still chambered can't happen.)
## Beats, design seconds (scaled if the stat changes), run dry:
##   0.02-0.25  down: the gun pushed out and down, nose first, and rolled over (top to the left
##              first): in the view (the player looks down at the work, 9 deg) it points away and a
##              little down, the butt low and close, the rail rolled toward the eye
##   0.25       the stirrup on the ground, the boot in it: "stirrup", a jolt
##   0.02-0.30  the support hand off the foregrip, out low and left; 0.08 the firing hand off the grip,
##              out to the right; 0.30-0.42 both over to the string at brace; 0.42 hooked: "hook"
##   0.46-1.02  the draw (288 mm): slow off the stoppers, steady, faster at the top; a strain tremor;
##              the gun sinks 3 cm as the body straightens; the limbs flex (0.136 rad each): "draw"
##   1.02       the latch: claws up, "latch", a jolt; the string now cocked (kept if cut off)
##   1.06       the hands open and lift off (the string settles into its V); 1.06-1.42 the right hand
##              round the right of the gun as it unrolls, back on the grip
##   1.10-1.38  up out of the stirrup, unrolled, into the loading pose (rolled 20 deg top-left, the
##              muzzle turned in, the deck toward the eye)
##   1.07-1.24  the left hand to the sheath (off screen): "grab" (the blade's ring) at 1.24
##   1.24-1.41  the blade up behind the latch and over the deck, levelling, the hand going up over the
##              rim onto its top face; 1.47 laid flat ahead of the retainer: "lay"
##   1.47-1.62  slid back: the roller up its edge (1.56), the feeler up (1.60), the seat (1.62):
##              "home" (its clack on the seat), _slam: COMMIT at the end of the reload
##   1.62-1.67  the fingers press it, let go; 1.67-1.83 the hand back over the deck behind the latch,
##              down the stock's left side and in under the foregrip
##   1.62-1.85  the gun back to the shoulder
## Blade only: 0.00-0.30 into the loading pose; the left hand leaves at 0.03, the sheath 0.20, laid
## 0.43, seated 0.58 ("home"), pressed to 0.63, the hand home 0.79, the gun on the shoulder at 1.3.
## Sounds: sawbow_grab (audio/reloads.py); sawbow_stirrup, _hook, _draw, _latch, _lay, _home
## (audio/reload_sawbow.py).
## Parts moved, all put back by reset(): the gun root's own transform (the stirrup pose), limb_r/_l,
## cable_r/_l/_m, nock, latch, adf, clip (and the blade, by the rig); the root metas "manual_draw"
## (the builder's watcher stands aside while it is set), "sawbow_cocked", "sawbow_quiet".

const Models = preload("res://scripts/weapon_models.gd")
const G = preload("res://scripts/guns/sawbow.gd")

const BASE := 1.5              # the stat (d["reload"]) these timings were designed for
const T_FULL := 1.85           # run dry (the string forward): cock, then lay a blade (+23%)
const T_BLADE := 1.3           # the string already latched (a reload cut off after the latch): a blade only (-13%)

# ---- the cock (design seconds)
const S_ROLL0 := 0.02          # the gun leaves the shoulder, rolling over
const S_STIR := 0.25           # the stirrup on the ground (the foot goes in)
const S_OFF_L := 0.02          # the support hand leaves the foregrip first
const S_OFF_R := 0.08          # the firing hand lets go as the bow goes down and over (it can't turn 180 deg on the grip)
const S_HOOK := 0.42           # both hands hook the string either side of the rail
const S_DRAW0 := 0.46          # the deadlift starts
const S_LATCH := 1.02          # the string reaches the latch: the claws snap up
const S_REL := 1.06            # the hands let go
const S_RH := 1.42             # the right hand back on the grip (round the right of the gun once it has unrolled)
const S_UP0 := 1.1             # out of the stirrup, the gun swung back up
const S_LEVEL := 1.38          # level, in the loading pose
# ---- the blade (design seconds after the left hand sets off)
const B0_FULL := 1.07
const B0_BLADE := 0.03
const B_SHEATH := 0.15         # at the sheath on the left thigh (off screen): a blade drawn
const B_HI := 0.27             # up beside the deck, high and left (clear of the limbs and the string): the regrip
const B_OVER := 0.40           # the blade over the deck, ahead of the retainer
const B_LAY := 0.46            # laid flat
const B_SEAT := 0.55           # slid back under the retainer onto the pusher: the anti-dry-fire feeler lifts
const B_LET := 0.58            # the fingers press it down and let go
const B_HOME := 0.76           # the left hand back under the foregrip

# the gun's pitch in the stirrup (rad, muzzle down), in the VIEW: the player looks down at the work, so
# a bow standing nose-down in its stirrup against the belly is seen pointing away and a little down,
# its butt low and close (at the bottom of the frame), its rail (rolled over toward the shooter) under
# the eye; the pull on the string comes toward the camera, as the forearms do
const A_STIR := 0.35
const SWING := Vector3(-0.08, -0.2, -0.26)       # out in front, on the way down and back up (the butt clear of the eye)
const PG := Vector3(0.0, -0.02, -0.15)          # the gun's middle (gun space): what the stirrup pose places
const W_STIR := Vector3(-0.04, -0.20, -0.60)      # ... and where it goes (the gun's root frame at rest): the butt at
                                                 # the bottom centre of the view, against the belly

const PARK_L := Vector3(0.0, -0.47, -0.68)       # the hands low under the turning bow on their way to the string (camera space)
const PARK_R := Vector3(0.30, -0.50, -0.62)
const XH0 := 0.155                               # the hands on the string at brace: outboard of the stopper arms
const XH1 := 0.12                                # ... near the latch: the index side still outside the 56 mm body
const LAY_Z := -0.255                            # the blade's centre where it is laid (5.5 cm ahead of seated)
const SHEATH := Vector3(-0.22, -0.44, -0.04)     # where the left hand draws a blade from (sway space, off screen: the left hip)


static func _design(r) -> float:
	var m: Dictionary = r.models[r.cur]
	return T_BLADE if (m["root"] as Node3D).get_meta("sawbow_cocked", false) else T_FULL


static func length(r, d: Dictionary, empty: bool) -> float:
	return _design(r) * float(d["reload"]) / BASE


static func begin(r, m: Dictionary, d: Dictionary) -> void:
	var root: Node3D = m["root"]
	var cocked: bool = root.get_meta("sawbow_cocked", false)
	r.reload_ev["cocked"] = cocked
	r.reload_ev["T"] = _design(r)
	var lsk: Skeleton3D = r._skel(m.get("lh"))
	if lsk != null:
		r.reload_ev["lh_hold"] = String(lsk.get_meta("hold_name", ""))
	root.set_meta("manual_draw", true)
	# (the blade work's contact grids, on worker threads: the strings and the body without them)
	Models.part_grid_start(m["cable_l"])
	Models.part_grid_start(m["cable_r"])
	r._body_grid(m, [m["cable_l"], m["cable_r"]], true)
	(m["blade"] as Node3D).visible = false      # it went with the last shot
	if not cocked:
		_draw_hands(m, G.BRACE_Z, false)
		G.set_draw(m, 0.0)
		(m["latch"] as Node3D).rotation.x = G.LATCH_DROP
	(m["adf"] as Node3D).rotation.x = G.ADF_DROP
	(m["clip"] as Node3D).rotation.x = G.CLIP_EMPTY


## Play `ev` so that the moment `hit_at` seconds into it lands at design second `s_hit`.
static func _snd(r, ev: String, s: float, s_hit: float, hit_at: float, vol: float, jolt: bool = true) -> void:
	var k: float = r.reload_total / float(r.reload_ev.get("T", T_FULL))
	if r._once("snd_" + ev + str(s_hit), s * k >= s_hit * k - hit_at):
		if jolt:
			r._rsnd(ev, vol)
		else:
			Sfx.play("r_sawbow_" + ev, vol, 0.04)


## The string drawn by two hands at _xh(z) either side: its middle straight across at z, the outer
## lengths from each limb's loop to a hand, the limbs flexed to suit; the pusher at the centre.
static func _xh(z: float) -> float:
	return lerpf(XH0, XH1, smoothstep(G.BRACE_Z, G.BRACE_Z + 0.04, z))


static func _draw_hands(m: Dictionary, z: float, show: bool) -> void:
	var xh := _xh(z)
	var k := clampf((z - G.BRACE_Z) / (G.NOCK_Z - G.BRACE_Z), 0.0, 1.0)
	var lr: Node3D = m["limb_r"]
	var ll: Node3D = m["limb_l"]
	lr.rotation.y = G.LIMB_REST * (1.0 - k)
	ll.rotation.y = -G.LIMB_REST * (1.0 - k)
	var tr: Vector3 = lr.transform * (G.TIP_R - G.P_LIMB_R)
	var tl: Vector3 = ll.transform * (Vector3(-G.TIP_R.x, G.TIP_R.y, G.TIP_R.z) - G.P_LIMB_L)
	(m["nock"] as Node3D).position = Vector3(0.0, 0.0, z)
	# (hooked, the string runs into each closed hand: its outer lengths end at the little-finger side,
	# its middle starts at the index side, nothing of it drawn through the fingers)
	var xo := xh + (0.06 if show else 0.0)
	G.aim_cable(m["cable_r"], tr, Vector3(xo, 0.0, z))
	G.aim_cable(m["cable_l"], tl, Vector3(-xo, 0.0, z))
	var cm: Node3D = m["cable_m"]
	cm.visible = show
	if show:
		G.aim_cable(cm, Vector3(xh - 0.065, 0.0, z), Vector3(-xh + 0.065, 0.0, z))


## The gun's own frame (in the rig's sway): pitched muzzle-down by a*A_STIR and rolled over by
## b*PI (top to the left first), its middle PG carried to w.
## The gun root's frame (sway space) at design second s of the full reload.
static func _root_xf(r, s: float) -> Transform3D:
	var a: float = r._kf1(s, [[S_ROLL0 + 0.04, 0.0], [0.13, 0.25], [S_STIR, 1.0], [S_UP0, 1.0], [S_LEVEL - 0.04, 0.0]])
	var b: float = r._kf1(s, [[S_ROLL0 + 0.05, 0.0], [S_STIR - 0.02, 1.0], [S_UP0 + 0.03, 1.0], [S_LEVEL, 0.0]])
	var sink := Vector3(0.0, -0.045, -0.01)      # the body straightening: the gun drops away from the eye
	var w: Vector3 = r._kf(s, [[S_ROLL0, PG], [0.12, PG + SWING], [S_STIR, W_STIR], [S_DRAW0, W_STIR], [S_LATCH, W_STIR + sink],
		[S_UP0, W_STIR + sink], [S_UP0 + 0.17, PG + SWING], [S_LEVEL, PG]])
	return _gun_xf(a, b, w)


## Pose p, given in the gun root's space as it was at frame `xf0`, kept where it was in the sway
## space (it does not turn with the gun any more), in the root's space as it is now.
static func _held(m: Dictionary, p: Dictionary, xf0: Transform3D) -> Dictionary:
	var rel: Transform3D = (m["root"] as Node3D).transform.affine_inverse() * xf0
	var o := p.duplicate()
	o["pos"] = rel * (p["pos"] as Vector3)
	o["q"] = rel.basis.orthonormalized().get_rotation_quaternion() * (p["q"] as Quaternion)
	return o


static func _gun_xf(a: float, b: float, w: Vector3) -> Transform3D:
	var bs := Basis(Vector3.RIGHT, -A_STIR * a) * Basis(Vector3.BACK, PI * b)
	return Transform3D(bs, w - bs * PG)


static func anim(r, m: Dictionary, d: Dictionary, t: float, e: float) -> Array:
	var root: Node3D = m["root"]
	var T: float = r.reload_ev.get("T", T_FULL)
	var s: float = t * T
	var cocked: bool = r.reload_ev.get("cocked", false)
	var res: Array
	if cocked:
		res = _blade_only(r, m, s)
	else:
		res = _full(r, m, s, e)
	return res


## The gun's loading pose for the blade (camera space): brought in toward the centre and down a
## little, rolled top-left so the deck faces the eye, the muzzle turned in.
const LOAD_P := Vector3(-0.05, 0.005, 0.03)
const LOAD_R := Vector3(-0.06, 0.16, 0.34)


static func _full(r, m: Dictionary, s: float, e: float) -> Array:
	var root: Node3D = m["root"]
	_away(r, m, s >= 0.2 and s < 1.80)
	# ---- the gun's frame: down into the stirrup, rolled over, then back up
	# (it leaves the shoulder first, forward and down, so the butt never sweeps past the eye)
	root.transform = _root_xf(r, s)
	# ---- the springs' share: small; the strain shake through the draw
	var bs := B0_FULL
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [S_STIR, Vector3(0.0, -0.01, 0.0)], [S_UP0, Vector3(0.0, -0.01, 0.0)],
		[S_LEVEL, LOAD_P], [bs + B_LET, LOAD_P], [T_FULL - 0.02, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [S_STIR, Vector3(-0.05, 0.0, 0.0)], [S_UP0, Vector3(-0.05, 0.0, 0.0)],
		[S_LEVEL, LOAD_R], [bs + B_SEAT, LOAD_R + Vector3(0.02, 0.0, 0.0)], [bs + B_LET, LOAD_R], [T_FULL - 0.02, Vector3.ZERO]])
	var strain := smoothstep(S_DRAW0, S_DRAW0 + 0.15, s) * (1.0 - smoothstep(S_LATCH - 0.12, S_LATCH, s))
	dr += Vector3(sin(e * 31.0) * 0.006 + sin(e * 13.0) * 0.004, sin(e * 23.0) * 0.003, sin(e * 19.0) * 0.006) * strain
	dp += Vector3(0.0, sin(e * 27.0) * 0.0015, 0.0) * strain
	r._pose_r = dr
	# a glance down at the stirrup and the string, back up for the blade
	var look: float = r._kf1(s, [[0.0, 0.0], [S_STIR, -0.16], [S_LATCH, -0.14], [S_LEVEL, 0.0]])
	if look < 0.0 and r.player != null:
		r.player.view_kick.x = minf(r.player.view_kick.x, look)
	_snd(r, "stirrup", s, S_STIR, 0.0, -2.0)
	if r._once("stirrup", s >= S_STIR):
		r.rv += Vector3(-0.25, 0.0, 0.05)
		r.pv += Vector3(0.0, -0.08, 0.0)

	# ---- the string: hooked at brace, drawn to the latch, let go into its V
	var zh: float = G.BRACE_Z
	if s >= S_DRAW0:
		var u := clampf((s - S_DRAW0) / (S_LATCH - S_DRAW0), 0.0, 1.0)
		# a slow break from brace (the heaviest pull is the first one off the stoppers), a steady
		# lift, the last few cm faster as the legs straighten
		var v := u * u * (3.0 - 2.0 * u) * 0.75 + u * 0.25
		zh = lerpf(G.BRACE_Z, G.NOCK_Z, v)
	if s < S_REL:
		_draw_hands(m, zh, s >= S_HOOK - 0.04)
	else:
		G.set_draw(m, 1.0)
		(m["cable_m"] as Node3D).visible = false
	var la: Node3D = m["latch"]
	la.rotation.x = G.LATCH_DROP if s < S_LATCH else 0.0
	if s >= S_LATCH:
		root.set_meta("sawbow_cocked", true)
	_snd(r, "hook", s, S_HOOK, 0.0, -6.0, false)
	_snd(r, "draw", s, S_DRAW0, 0.0, -4.0, false)
	_snd(r, "latch", s, S_LATCH, 0.0, 0.0)
	if r._once("latch", s >= S_LATCH):
		r.rv += Vector3(0.3, 0.0, -0.1)

	# ---- the hands
	_cock_hands(r, m, s, zh)
	if s >= S_REL:
		_blade(r, m, s - bs, true)
	return [dp, dr]


static func _blade_only(r, m: Dictionary, s: float) -> Array:
	var root: Node3D = m["root"]
	_away(r, m, s >= B0_BLADE + 0.1 and s < B0_BLADE + B_HOME - 0.03)
	root.transform = Transform3D.IDENTITY
	var bs := B0_BLADE
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.3, LOAD_P], [bs + B_LET, LOAD_P], [T_BLADE - 0.02, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.3, LOAD_R], [bs + B_SEAT, LOAD_R + Vector3(0.02, 0.0, 0.0)], [bs + B_LET, LOAD_R],
		[T_BLADE - 0.02, Vector3.ZERO]])
	r._pose_r = dr
	G.set_draw(m, 1.0)
	(m["latch"] as Node3D).rotation.x = 0.0
	r._drop_forearm(m, 0.08)           # (the firing hand on the grip, the gun turned in for the blade: a little, clear of the stock)
	_blade(r, m, s - bs, false)
	return [dp, dr]


## Whether the support hand's hold is a vertical foregrip's (the gunsmith's grip upgrade).
static func _on_post(m: Dictionary) -> bool:
	return m.has("lh_main") and not (m["lh_main"] as Transform3D).is_equal_approx(m["lh_rest"])


## The hold with its middle, ring and little fingers unwrapped off a grip by `k` (0..1), their joints
## straightened together, so the tips come away round the grip's front, not across it.
static func _unwrap(p: Dictionary, k: float) -> Dictionary:
	var o := p.duplicate()
	o["f"] = [0.0, 0.0, 0.0, -0.9 * k, -1.1 * k, -1.2 * k, 0.0]
	return o


## On a foregrip post (the gunsmith's grip upgrade) the support hand's hold is the post's; while it is
## away from the gun (off it, opened) its fingers work from its plain hold instead, so the hook, the
## pinch and the press shape the same hand as without the post. Swapped back before it closes on the post.
static func _away(r, m: Dictionary, away: bool) -> void:
	var sk: Skeleton3D = r._skel(m.get("lh"))
	if sk == null or not r.reload_ev.has("lh_hold"):
		return
	var home: String = r.reload_ev["lh_hold"]
	if home == "":
		return
	var want := "" if away else home
	if String(sk.get_meta("hold_name", "")) != want:
		Models.use_hold(sk, want)


## A pose moved by `v` (root space), its fingers set to `f` (non-empty), its wrist relaxed to `w` (>= 0).
static func _moved(p: Dictionary, v: Vector3, f: Array = [], w: float = -1.0) -> Dictionary:
	var o := p.duplicate()
	o["pos"] = (p["pos"] as Vector3) + v
	if not f.is_empty():
		o["f"] = r_fingers(f)
	if w >= 0.0:
		o["w"] = w
	return o


static func r_fingers(f: Array) -> Array:
	var out := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in mini(f.size(), 7):
		out[i] = float(f[i])
	return out


## A point of the camera's space (metres: x right, y up, -z ahead) in the gun root's space as
## it is now (the sway space when there is no camera).
static func _cam_pt(r, m: Dictionary, v: Vector3) -> Vector3:
	var root: Node3D = m["root"]
	if root.is_inside_tree() and r.camera != null:
		return root.global_transform.affine_inverse() * ((r.camera as Node3D).global_transform * v)
	return _sway(m, v)


## Where pose p's grip point is (root space).
static func _gp(p: Dictionary) -> Vector3:
	return (p["pos"] as Vector3) + Basis(p["q"] as Quaternion) * (p["off"] as Vector3)


## A long move through waypoints `keys` (poses) from design second s0 to s1: one continuous glide
## (no stop at the waypoints; the hand's speed set by the path's length), easing in over the first
## `a_in` of the time and out over the last `a_out` (a long ease-out: the hand slows as it comes
## into the view and onto its work, never a dead stop from full speed).
static func _glide(r, s: float, s0: float, s1: float, keys: Array, a_in: float = 0.25, a_out: float = 0.45) -> Dictionary:
	if s <= s0:
		return keys[0]
	if s >= s1:
		return keys[keys.size() - 1]
	var acc := [0.0]
	for i in range(1, keys.size()):
		var a: Dictionary = keys[i - 1]
		var b: Dictionary = keys[i]
		var l := _gp(a).distance_to(_gp(b)) + (a["q"] as Quaternion).angle_to(b["q"]) * 0.04
		acc.append(float(acc[i - 1]) + maxf(l, 0.001))
	var x := clampf((s - s0) / (s1 - s0), 0.0, 1.0)
	var vp := 1.0 / (1.0 - a_in * 0.5 - a_out * 0.5)
	var u: float
	if x < a_in:
		u = vp * x * x / (2.0 * a_in)
	elif x < 1.0 - a_out:
		u = vp * (x - a_in * 0.5)
	else:
		u = 1.0 - vp * (1.0 - x) * (1.0 - x) / (2.0 * a_out)
	var want: float = u * float(acc[acc.size() - 1])
	for i in range(1, keys.size()):
		if want <= float(acc[i]) or i == keys.size() - 1:
			var k := clampf((want - float(acc[i - 1])) / maxf(float(acc[i]) - float(acc[i - 1]), 1e-6), 0.0, 1.0)
			return r.hand_mix(keys[i - 1], keys[i], k)
	return keys[keys.size() - 1]


## A point of the rig's sway space (the gun root's parent: the camera's frame, scaled) in the gun's
## root space as it is now.
static func _sway(m: Dictionary, v: Vector3) -> Vector3:
	return (m["root"] as Node3D).transform.affine_inverse() * v


# the hook on the string (study_3 sawbow R2): the overhand deadlift hook, the palm toward the
# shooter (the gun's +Y once it is rolled over), the backs of the hands on the belly side, the
# string in the crook of the fingers; the thumb along the index, not round the string; the forearms
# from the string up to the elbows, out to the sides
const HOOK_F := [0.2, -0.1, 0.6, 0.65, 0.65, 0.65]
const HOOK_N := Vector3(0.0, -0.8, -0.6)
const ARM_HOOK_L := Vector3(-0.3, -0.6, 0.75)      # (the elbows low enough that the sleeves run off the view's bottom edge)
const ARM_HOOK_R := Vector3(0.3, -0.6, 0.75)


## The hook pose of hand `side` on the string at z.
static func _hook(r, m: Dictionary, side: String, z: float, f: Array = HOOK_F) -> Dictionary:
	var xh := _xh(z)
	# (the right hand on the shooter's right: the gun's left, it being rolled over)
	var x := -xh if side == "r" else xh
	# the palm faces down in the view and a little away (the deck's side, the gun rolled over), square
	# to the forearms that run with the pull toward the eye; the string in the crook of the fingers
	var n: Vector3 = (r._cam_to_root(m) * HOOK_N).normalized()
	var p: Dictionary = r.hand_pose(m, side, Vector3(x, 0.0, z) - n * 0.008, "hook", n, ARM_HOOK_R if side == "r" else ARM_HOOK_L, f, 1.0)
	# (the thumb along the index, against its curled middle joint: not round the string, not out
	# from the hand)
	var fr: Dictionary = r.hand_frame(m, side, f)
	if not fr.is_empty():
		var bq := Basis(p["q"] as Quaternion)
		var tgt: Vector3 = (fr["index"] as Vector3).lerp(fr["knuckle"] as Vector3, 0.35) - (fr["n"] as Vector3) * 0.004
		p = r.hand_with_aim(p, 1, (p["pos"] as Vector3) + bq * tgt, 0.7, 1.0)
	return p


## Both hands through the cock (study_3 sawbow R1-R3): the support hand off the foregrip first and
## out of the way, low and left, while the gun goes down and over; the firing hand keeps the grip
## (its forearm hanging) until the foot pins the stirrup, then leaves over the deck to the string;
## both hook it, draw it evenly to the latch, open and lift off it; the firing hand goes back to the
## grip round the right of the gun as it unrolls (the left hand goes for a blade: _blade).
static func _cock_hands(r, m: Dictionary, s: float, zh: float) -> void:
	var p_rl: Dictionary = r.hand_rest(m, "l")
	var p_rr: Dictionary = r.hand_rest(m, "r")
	var open_f := [0.6, 0.0, 0.0, 0.0, 0.0, 0.0]
	# (not the cables: they end in the hands that draw them)
	var clear := ["body", "limb_l", "limb_r", "fsight", "stirrup"]
	# ---- the support hand (until it lets go: then _blade has it)
	if s < S_REL and m.get("lh") != null:
		var p: Dictionary
		if s < S_HOOK:
			# (off the foregrip, down under the turning bow, then one long glide out to the
			# string, slowing as it comes into the view: no park, no pop)
			var park: Dictionary = r.hand_pose(m, "l", _cam_pt(r, m, PARK_L), "palm", _sway_dir(m, Vector3(0.9, 0.05, -0.3)),
				Vector3(-0.4, -0.7, 0.5), [0.5], 1.0)
			var near: Dictionary = _moved(_hook(r, m, "l", G.BRACE_Z), Vector3(0.0, 0.05, 0.03), open_f)
			var off: Dictionary = _moved(p_rl, Vector3(-0.055, -0.1, 0.01), open_f, 0.0)
			if _on_post(m):
				# (off a foregrip post: the fingers unwrapped and the hand slid down off its foot first)
				off = _moved(_unwrap(p_rl, 1.0), Vector3(-0.02, -0.035, 0.0))
			# (let go of the bow as it starts to roll: from there the hand is its own, not carried
			# round with the turning gun, so its forearm never swings across the view)
			off = _held(m, off, _root_xf(r, 0.08))
			if s < 0.08:
				if _on_post(m):
					p = r.hand_path(s, [[S_OFF_L, p_rl], [0.05, _unwrap(p_rl, 0.5)], [0.08, off]])
				else:
					p = r.hand_path(s, [[S_OFF_L, p_rl], [0.08, off]])
			elif _on_post(m):
				# (off the post: down and left out from under the turning deck at once, then the glide)
				var low: Dictionary = r.hand_pose(m, "l", _cam_pt(r, m, Vector3(-0.12, -0.56, -0.52)), "palm", _sway_dir(m, Vector3(0.9, 0.05, -0.3)),
					Vector3(-0.4, -0.7, 0.5), [0.5], 1.0)
				p = _glide(r, s, 0.08, S_HOOK, [off, low, park, near, _hook(r, m, "l", zh)], 0.15, 0.5)
			else:
				p = _glide(r, s, 0.08, S_HOOK, [off, park, near, _hook(r, m, "l", zh)], 0.2, 0.5)
		else:
			p = _hook(r, m, "l", zh)
		# (no forearm hang on the string: the forearms run with the pull, toward the eye)
		r.hand_apply(m, p, s < S_HOOK - 0.05)
		if not (p["pos"] as Vector3).is_equal_approx(p_rl["pos"]):
			r._clear_hand(m, "l", clear)
	# ---- the firing hand
	if m.get("rh") != null:
		var p: Dictionary
		if s < S_OFF_R:
			r._drop_forearm(m, 0.15)       # (a little: the gun pitches away under it)
			return
		elif s < S_HOOK:
			var hk: Dictionary = _hook(r, m, "r", G.BRACE_Z)
			var park_r: Dictionary = r.hand_pose(m, "r", _cam_pt(r, m, PARK_R), "palm", _sway_dir(m, Vector3(-0.9, 0.2, -0.3)),
				Vector3(0.4, -0.7, 0.5), [0.5], 1.0)
			# (off the grip with the gun as it starts to turn, then out to the right, clear of the turning stock)
			var off_r: Dictionary = _moved(p_rr, Vector3(0.05, -0.05, 0.03), open_f, 0.6)
			var out_r: Dictionary = r.hand_pose(m, "r", _sway(m, Vector3(0.16, -0.2, -0.22)), "palm", _sway_dir(m, Vector3(-0.9, 0.2, -0.3)),
				Vector3(0.4, -0.6, 0.6), [0.5], 0.6)
			var near_r: Dictionary = _moved(hk, Vector3(0.0, 0.05, 0.03), open_f)
			if s < 0.125:
				p = r.hand_path(s, [[S_OFF_R, p_rr], [S_OFF_R + 0.025, off_r], [0.125, out_r]])
			else:
				p = _glide(r, s, 0.125, S_HOOK, [out_r, park_r, near_r, _hook(r, m, "r", zh)], 0.3, 0.5)
		elif s < S_REL:
			p = _hook(r, m, "r", zh)
		else:
			var g: Dictionary = _hook(r, m, "r", G.NOCK_Z)
			var via: Dictionary = r.hand_pose(m, "r", _sway(m, Vector3(0.14, -0.22, -0.18)), "palm", _sway_dir(m, Vector3(-0.6, 0.3, -0.4)),
				Vector3(0.5, -0.6, 0.5), [0.5], 0.6)
			var lift: Dictionary = _moved(g, Vector3(0.0, 0.04, 0.02), [0.5])
			if s < S_REL + 0.04:
				p = r.hand_path(s, [[S_REL, g], [S_REL + 0.04, lift]])
			else:
				p = _glide(r, s, S_REL + 0.04, S_RH, [lift, via, _moved(p_rr, Vector3(0.05, -0.03, 0.0), [0.3, 0.0, 0.0, 0.0, 0.0, 0.0], 0.3), p_rr], 0.25, 0.5)
		r.hand_apply(m, p, s < S_HOOK - 0.05 or s > S_REL + 0.04)
		if not (p["pos"] as Vector3).is_equal_approx(p_rr["pos"]):
			r._clear_hand(m, "r", clear)
		elif s >= S_RH:
			r._drop_forearm(m, 0.1)       # (on the grip again, the gun still turned in for the blade: a little, clear of the stock)


## A direction of the sway space in the gun root's space as it is now.
static func _sway_dir(m: Dictionary, v: Vector3) -> Vector3:
	return ((m["root"] as Node3D).transform.basis.inverse() * v).normalized()


# the blade carried pinched at its plate (study_3 sawbow R4): the thumb's pad on its top face, the
# index curled under it, 40 mm in from the rim (inside the gullets), the palm outboard of the rim facing the
# blade's centre (never on the teeth); the other fingers curled into the palm (blade space). Over the
# deck the hand goes up over the rim onto the top face (_top) to lay it, slide it home and press it.
const PINCH := Vector3(-0.07, 0.0, 0.05)        # rear-left: the forearm runs back from it, not under the plate
const PINCH_F := [0.0, 0.3, 0.35, 0.35, 0.9, 0.9]
const PINCH_IN := 0.090                          # the pads' ring on the plate (blade space): 40 mm in from the 130 mm rim
const PAD_Y := 0.0085                            # a pad's bone line off the plate's mid-plane (half the 2.4 mm plate + the pad's flesh)
const ARM_SHEATH := Vector3(-0.3, -0.95, 0.05)     # (at the thigh, the arm hanging to it)
const ARM_BLADE := Vector3(-0.75, -0.25, 0.6)       # (back toward the eye over the string's left run, not across it)


## The left hand's blade pose on the blade at `bx` (root space).
static func _pinch(r, m: Dictionary, bx: Transform3D, f: Array = PINCH_F, k: float = 1.0, steep: float = 0.0) -> Dictionary:
	var d := PINCH.normalized()                      # out from the centre (blade space, in its plane)
	var t := Vector3.UP.cross(d).normalized()        # along the rim
	# a plate pinch: the hand outboard and under the rim, the palm turned up and in (more upright
	# while the blade hangs steep from it, `steep` 0..1), the index and middle pads on the plate's
	# underside, the thumb over the rim, its pad on the top face; the forearm running on out from
	# the plate toward the body, the wrist straight
	var sa := 1.05                                   # the palm's turn from up toward the rim's tangent (rad)
	sa += 0.65 * steep
	var n: Vector3 = (bx.basis * (Vector3.UP * cos(sa) + t * sin(sa))).normalized()
	var arm_r: Vector3 = (bx.basis * (d - Vector3.UP * 0.2)).normalized()
	var arm: Vector3 = (r._cam_to_root(m).inverse() * arm_r).normalized().lerp(ARM_BLADE.normalized(), 0.5).normalized()
	var ri := 0.108                                  # the index pad's radius on the underside (22 mm in from the rim)
	var rt := 0.116                                  # the thumb pad's on the top face
	var po := 0.05                                   # the hand placed further out (the index's knuckle outboard of the rim) ...
	var py := 0.008                                  # ... and lower: the aims bend the digits onto the plate
	var p: Dictionary = r.hand_pose(m, "l", bx * (d * (ri + po) + Vector3(0.0, -PAD_Y - py, 0.0)), "index", n, arm, f, 1.0)
	if k > 0.0:
		var ty := 0.005
		p = r.hand_with_aim(p, 1, bx * (d * rt + Vector3(0.0, PAD_Y + ty, 0.0)), 1.0, k)
		p = r.hand_with_aim(p, 2, bx * (d * ri + Vector3(0.0, -PAD_Y, 0.0)), 0.8, k)
		p = r.hand_with_aim(p, 3, bx * (d * (ri + 0.004) + t * 0.014 + Vector3(0.0, -PAD_Y, 0.0)), 0.8, k)
	return p


## The left hand over the blade's top face, its finger pads on the plate ahead of the arbor (blade at
## `bx`): laying it on the deck, sliding it back under the retainer, pressing it home; the fingers
## pointing forward and in (well inside the rim), the palm arched over them; the forearm back over the
## plate's rear-left rim toward the body, rising off the plate, over the string's left run.
const ARM_TOP := Vector3(-0.45, 0.05, 0.89)        # (blade space, wrist -> elbow: back toward the body, out of the view)


static func _top(r, m: Dictionary, bx: Transform3D) -> Dictionary:
	var arm: Vector3 = (r._cam_to_root(m).inverse() * (bx.basis * ARM_TOP)).normalized()
	# (the hand tipped back a little so the fingers lie along the plate, not into it)
	var n: Vector3 = bx.basis * (Vector3(0.0, -1.0, 0.0) + ARM_TOP.normalized() * 0.15).normalized()
	# (placed by the middle finger's pad on the plate: the fingers' pads on it, the palm arched over it)
	return r.hand_pose(m, "l", bx * Vector3(-0.055, 0.0135, -0.035), "mid", n.normalized(), arm,
		[0.4, 0.3, 0.0, 0.0, 0.0, 0.0], 1.0)


## The left hand's blade work, u design seconds after it sets off (from the string, `from_string`,
## or from the foregrip).
static func _blade(r, m: Dictionary, u: float, from_string: bool) -> void:
	var root: Node3D = m["root"]
	var blade: Node3D = m["blade"]
	var rest: Transform3D = m["mag_rest"]
	# the sheath, fixed on the body: in the gun's frame as it is now
	var sw: Vector3 = root.transform.affine_inverse() * SHEATH
	var seat_c: Vector3 = rest.origin
	var lay_c := Vector3(seat_c.x, seat_c.y, LAY_Z)
	var over_c := lay_c + Vector3(-0.03, 0.035, -0.01)
	# the blade: in the hand from the sheath, tilted (its left edge low) until it is laid flat
	# (up from the thigh behind the latch, where the string isn't, and forward over the deck: never
	# across the drawn string's left run)
	var hi := Vector3(-0.15, 0.11, 0.02)
	var c: Vector3 = r._kf(u, [[B_HI, hi], [B_OVER, over_c], [B_LAY, lay_c], [B_LAY + 0.02, lay_c], [B_SEAT, seat_c]])
	if u < B_HI:
		# (up from the hip quickly, slowing as it comes into the view)
		var x := clampf((u - B_SHEATH) / (B_HI - B_SHEATH), 0.0, 1.0)
		c = (sw - PINCH).lerp(hi, 1.0 - pow(1.0 - x, 2.2) * (1.0 - x * 0.4))
	var tilt: float = r._kf1(u, [[B_SHEATH, 0.9], [B_HI, 0.15], [B_LAY, 0.0]])
	blade.visible = u >= B_SHEATH
	var bb := rest.basis * Basis(Vector3.BACK, -tilt)       # (hanging from the pinch on its left edge: the right edge low)
	var bx := Transform3D(bb, c) if u < B_SEAT else rest
	blade.transform = bx
	# the retainer's roller rides up the blade's rear edge onto its face; the feeler lifts last
	var rear := c.z + 0.13
	var clip: Node3D = m["clip"]
	clip.rotation.x = G.CLIP_EMPTY * (1.0 - smoothstep(-0.098, -0.092, rear)) if u < B_SEAT else 0.0
	var adf: Node3D = m["adf"]
	adf.rotation.x = G.ADF_DROP * (1.0 - smoothstep(-0.082, -0.074, rear)) if u < B_SEAT else 0.0
	_snd(r, "lay", u, B_LAY, 0.0, -4.0, false)
	_snd(r, "home", u, B_SEAT, 0.12, -1.0)
	if r._once("seat", u >= B_SEAT):
		r._slam(m, Vector3(0.25, 0.0, -0.1))
	_snd(r, "grab", u, B_SHEATH, 0.06, -5.0, false)
	# the hand
	if m.get("lh") == null:
		return
	var p_rest: Dictionary = r.hand_rest(m, "l")
	var open_f := [0.6, 0.0, 0.0, 0.0, 0.0, 0.0]
	var p: Dictionary
	if u < B_SHEATH:
		# (at the thigh, the arm hanging straight down to it)
		var at_sheath: Dictionary = _pinch(r, m, Transform3D(rest.basis * Basis(Vector3.BACK, -0.9), sw - PINCH), PINCH_F, 1.0, 1.0)
		if from_string:
			var g: Dictionary = _hook(r, m, "l", G.NOCK_Z)
			var mid: Dictionary = r.hand_pose(m, "l", _sway(m, Vector3(-0.16, -0.32, -0.02)), "palm", _sway_dir(m, Vector3(0.9, 0.05, -0.3)),
				Vector3(-0.4, -0.7, 0.5), [0.5], 1.0)
			var lift: Dictionary = _moved(g, Vector3(0.0, 0.04, 0.02), [0.5])
			p = r.hand_path(u, [[0.0, g], [0.04, lift]]) if u < 0.04 else _glide(r, u, 0.04, B_SHEATH, [lift, mid, at_sheath], 0.55, 0.15)
		else:
			p = r.hand_path(u, [[0.0, p_rest], [0.05, _moved(p_rest, Vector3(-0.03, -0.04, 0.0), open_f, 0.6)], [B_SHEATH, at_sheath]])
	elif u < B_HI:
		# (carried in the pinch up beside the deck, clear of the limbs and the drawn string)
		p = _pinch(r, m, bx, PINCH_F, 1.0, clampf(tilt / 0.9, 0.0, 1.0))
	elif u < B_OVER:
		# (held still over the deck: the fingers out from under the rim, the hand up over it and
		# onto the top face, then it lays it)
		var d := PINCH.normalized()
		var out: Dictionary = _moved(_pinch(r, m, bx, [0.3, 0.0, 0.0, 0.0, 0.0, 0.0], 0.0), bx.basis * (d * 0.045) + Vector3(0.0, -0.016, 0.0))
		var over: Dictionary = _moved(_top(r, m, bx), bx.basis * (d * 0.02) + Vector3(0.0, 0.03, 0.0))
		p = _glide(r, u, B_HI, B_OVER, [_pinch(r, m, bx), out, over, _top(r, m, bx)], 0.3, 0.4)
	elif u < B_SEAT:
		p = _top(r, m, bx)
	elif u < B_LET:
		# a press of the palm on the seated blade
		p = _moved(_top(r, m, rest), Vector3(0.0, 0.003 - 0.003 * sin(PI * (u - B_SEAT) / (B_LET - B_SEAT)), 0.0))
	else:
		var e0: Dictionary = _moved(_top(r, m, rest), Vector3(0.0, 0.003, 0.0))
		# (up off it and out past the blade's left rim, down the left side behind the drawn string's
		# left run, forward under it and up under the foregrip: one glide, slowing onto the hold)
		var arm_d := Vector3(-0.5, -0.6, 0.6)
		var lift: Dictionary = _moved(e0, Vector3(-0.01, 0.05, 0.0))
		var a1: Dictionary = r.hand_pose(m, "l", Vector3(-0.19, 0.08, -0.06), "palm", Vector3(1.0, 0.0, 0.0), arm_d, [0.5], 0.6)
		var a2: Dictionary = r.hand_pose(m, "l", Vector3(-0.12, -0.08, -0.03), "palm", Vector3(1.0, 0.0, 0.0), arm_d, [0.5], 0.6)
		if _on_post(m):
			# (up to the post's foot from below-left, the fingers straight, then they wrap it)
			var under_p: Dictionary = _moved(_unwrap(p_rest, 1.0), Vector3(-0.015, -0.06, 0.02))
			p = _glide(r, u, B_LET, B_HOME - 0.025, [e0, lift, a1, a2, under_p], 0.2, 0.45) if u < B_HOME - 0.025 \
				else r.hand_path(u, [[B_HOME - 0.025, under_p], [B_HOME, p_rest]])
		else:
			var under: Dictionary = _moved(p_rest, Vector3(-0.012, -0.05, 0.02), open_f, 0.0)
			p = _glide(r, u, B_LET, B_HOME, [e0, lift, a1, a2, under, p_rest], 0.2, 0.45)
	r.hand_apply(m, p, true)
	if not (p["pos"] as Vector3).is_equal_approx(p_rest["pos"]):
		var parts: Array = ["body", "cable_l", "cable_r"]
		if not (u >= B_SHEATH and u < B_HI + 0.03):
			parts.append("mag")
		r._clear_hand(m, "l", parts)


## Where _clear_hand looks (the grids are sampled as the gun is built): the cock's set exactly (the
## gun body's grid is kept per set of parts left out of it); the blade's set is started by begin().
static func clear_parts() -> Array:
	return ["mag", "body", "limb_l", "limb_r", "fsight", "stirrup"]


static func reset(r, m: Dictionary) -> void:
	var root: Node3D = m["root"]
	_away(r, m, false)
	root.transform = Transform3D.IDENTITY
	root.set_meta("manual_draw", false)
	root.set_meta("sawbow_quiet", true)
	var cocked: bool = root.get_meta("sawbow_cocked", false)
	var k := 1.0 if cocked else 0.0
	if r.mags.size() > r.cur and int(r.mags[r.cur]) > 0:
		k = 1.0                    # (a finished reload: the blade goes back on, the string is in the latch)
	G.set_draw(m, k)
	(m["cable_m"] as Node3D).visible = false
	(m["latch"] as Node3D).rotation.x = 0.0 if k > 0.5 else G.LATCH_DROP
	var w: Node = root.get_node_or_null("draw")
	if w != null:
		w.set("_draw", k)
