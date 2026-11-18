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
##   - both hands leave the stock and hook the string a hand's width either side of the rail (the
##     right hand on the shooter's right, which is the gun's left with it turned over);
##   - one even deadlift, arms straight, legs and back: the string comes off the stoppers (the
##     heaviest part of the pull), the limbs bend back about their pockets, the string's middle stays
##     straight between the hands and its outer lengths run from the limb tips to the hands; at the
##     latch the claws snap up round the pusher on the string's centre ("clack"); the hands let go and
##     the string settles into its V;
##   - out of the stirrup, the gun swung back up and over, the right hand back on the grip;
##   - the left hand draws a blade from the sheath on the left thigh (pinched at its rim, thumb on
##     top, gloved fingers under the plate, clear of the teeth), lays it flat on the deck AHEAD of the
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
##   0.02-0.25  down: the gun pushed out and down, pitched muzzle-down 83 deg and rolled over (top to
##              the left first) to stand upright in front, its top to the eye; the view dips 4 deg
##   0.25       the stirrup on the ground, the boot in it: "stirrup", a jolt
##   0.13-0.39  both hands off the stock, over the top to the string at brace; 0.39 hooked: "hook"
##   0.43-1.02  the draw (288 mm): slow off the stoppers, steady, faster at the top; a strain tremor;
##              the gun sinks 3 cm as the body straightens; the limbs flex (0.136 rad each): "draw"
##   1.02       the latch: claws up, "latch", a jolt; the string now cocked (kept if cut off)
##   1.06       the hands let go (the string settles into its V); 1.06-1.17 the right hand to the grip
##   1.10-1.38  up out of the stirrup, unrolled, into the loading pose (rolled 20 deg top-left, the
##              muzzle turned in, the deck toward the eye)
##   1.07-1.24  the left hand to the sheath (off screen): "grab" (the blade's ring) at 1.24
##   1.24-1.41  the blade up and over the deck, levelling; 1.47 laid flat ahead of the retainer: "lay"
##   1.47-1.62  slid back: the roller up its edge (1.56), the feeler up (1.60), the seat (1.62):
##              "home" (its clack on the seat), _slam: COMMIT at the end of the reload
##   1.62-1.67  the fingers press it, let go; 1.67-1.83 the hand back under the foregrip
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
const S_OFF := 0.13            # both hands leave the gun
const S_HOOK := 0.39           # both hands hook the string either side of the rail
const S_DRAW0 := 0.43          # the deadlift starts
const S_LATCH := 1.02          # the string reaches the latch: the claws snap up
const S_REL := 1.06            # the hands let go
const S_RH := 1.17             # the right hand back on the grip
const S_UP0 := 1.1             # out of the stirrup, the gun swung back up
const S_LEVEL := 1.38          # level, in the loading pose
# ---- the blade (design seconds after the left hand sets off)
const B0_FULL := 1.07
const B0_BLADE := 0.03
const B_SHEATH := 0.17         # at the sheath on the left thigh (off screen): a blade drawn
const B_OVER := 0.34           # the blade over the deck, ahead of the retainer
const B_LAY := 0.40            # laid flat
const B_SEAT := 0.55           # slid back under the retainer onto the pusher: the anti-dry-fire feeler lifts
const B_LET := 0.60            # the fingers press it down and let go
const B_HOME := 0.76           # the left hand back under the foregrip

const A_STIR := 1.45           # the gun's pitch in the stirrup (rad, muzzle down)
const SWING := Vector3(-0.08, -0.2, -0.26)       # out in front, on the way down and back up (the butt clear of the eye)
const PG := Vector3(0.0, -0.02, -0.15)          # the gun's middle (gun space): what the stirrup pose places
const W_STIR := Vector3(-0.21, -0.06, -0.38)      # ... and where it goes (the gun's root frame at rest)
const HOOK_DZ := 0.02                            # the hand's spot behind the string it hooks (the string in the fingers' curl)
const XH := 0.068                                # the hands on the string, either side of the rail
const LAY_Z := -0.255                            # the blade's centre where it is laid (5.5 cm ahead of seated)
const SHEATH := Vector3(-0.17, -0.42, 0.16)      # where the left hand draws a blade from (sway space, off screen)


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
	root.set_meta("manual_draw", true)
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


## A hand to `pos` turned to `b`, both in the gun's own space (the rig counters the gun's pose
## turn to keep the forearm hanging; a hand on the gun goes with it, so take that back out).
static func _place(r, m: Dictionary, side: String, pos: Vector3, b: Basis) -> void:
	var counter: Vector3 = r.r - (r.anchor_r - r._pose_r)
	if m.get("lh" if side == "l" else "rh") == null:
		return
	var rest: Basis = (m["lh_rest" if side == "l" else "rh_rest"] as Transform3D).basis.orthonormalized()
	r._hand(m, pos, (rest.inverse() * Basis.from_euler(counter) * b).get_euler(), side)


static func _slerp(a: Basis, b: Basis, w: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), clampf(w, 0.0, 1.0)))


static func _skel(m: Dictionary, side: String) -> Skeleton3D:
	var h: Node3D = m["lh" if side == "l" else "rh"]
	if h == null or not h.has_meta("hand_skel"):
		return null
	return h.get_meta("hand_skel")


## The fingers: opened by `open` (0 the hold .. 1 open), then each digit curled further by curls[f-1].
static func _fingers(m: Dictionary, side: String, open: float, curls: Array) -> void:
	var sk := _skel(m, side)
	if sk == null:
		return
	Models.hand_open(sk, open)
	for f in 5:
		if absf(float(curls[f])) > 0.001:
			Models.digit(sk, f + 1, float(curls[f]), 1.0)
	(m["lh" if side == "l" else "rh"] as Node3D).set_meta("open_w", -1.0)   # the rig re-applies its own next time


## The string drawn by two hands at XH either side: its middle straight across at z, the outer
## lengths from each limb's loop to a hand, the limbs flexed to suit; the pusher at the centre.
static func _draw_hands(m: Dictionary, z: float, show: bool) -> void:
	var k := clampf((z - G.BRACE_Z) / (G.NOCK_Z - G.BRACE_Z), 0.0, 1.0)
	var lr: Node3D = m["limb_r"]
	var ll: Node3D = m["limb_l"]
	lr.rotation.y = G.LIMB_REST * (1.0 - k)
	ll.rotation.y = -G.LIMB_REST * (1.0 - k)
	var tr: Vector3 = lr.transform * (G.TIP_R - G.P_LIMB_R)
	var tl: Vector3 = ll.transform * (Vector3(-G.TIP_R.x, G.TIP_R.y, G.TIP_R.z) - G.P_LIMB_L)
	(m["nock"] as Node3D).position = Vector3(0.0, 0.0, z)
	G.aim_cable(m["cable_r"], tr, Vector3(XH, 0.0, z))
	G.aim_cable(m["cable_l"], tl, Vector3(-XH, 0.0, z))
	var cm: Node3D = m["cable_m"]
	cm.visible = show
	if show:
		G.aim_cable(cm, Vector3(XH + 0.01, 0.0, z), Vector3(-XH - 0.01, 0.0, z))


## The gun's own frame (in the rig's sway): pitched muzzle-down by a*A_STIR and rolled over by
## b*PI (top to the left first), its middle PG carried to w.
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
	# ---- the gun's frame: down into the stirrup, rolled over, then back up
	# (it leaves the shoulder first, forward and down, so the butt never sweeps past the eye)
	var a: float = r._kf1(s, [[S_ROLL0 + 0.04, 0.0], [0.13, 0.25], [S_STIR, 1.0], [S_UP0, 1.0], [S_LEVEL - 0.04, 0.0]])
	var b: float = r._kf1(s, [[S_ROLL0 + 0.05, 0.0], [S_STIR - 0.02, 1.0], [S_UP0 + 0.03, 1.0], [S_LEVEL, 0.0]])
	var sink := Vector3(0.0, -0.045, -0.01)      # the body straightening: the gun drops away from the eye
	var w: Vector3 = r._kf(s, [[S_ROLL0, PG], [0.12, PG + SWING], [S_STIR, W_STIR], [S_DRAW0, W_STIR], [S_LATCH, W_STIR + sink],
		[S_UP0, W_STIR + sink], [S_UP0 + 0.17, PG + SWING], [S_LEVEL, PG]])
	root.transform = _gun_xf(a, b, w)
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
	var look: float = r._kf1(s, [[0.0, 0.0], [S_STIR, -0.07], [S_LATCH, -0.06], [S_LEVEL, 0.0]])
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
		_draw_hands(m, zh, s >= S_HOOK)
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
	var rh_rest: Vector3 = (m.get("rh_rest", Transform3D(Basis(), G.RH)) as Transform3D).origin
	var lh_rest: Vector3 = (m.get("lh_rest", Transform3D(Basis(), G.lh_pos)) as Transform3D).origin
	var hr := Vector3(-XH, 0.0, zh + HOOK_DZ)
	var hl := Vector3(XH, 0.0, zh + HOOK_DZ)
	var lift := Vector3(0.0, 0.035, 0.02)
	if s < S_REL:
		var rp: Vector3 = r._kf(s, [[S_OFF, rh_rest], [S_OFF + 0.1, Vector3(-0.07, 0.05, -0.12)], [S_HOOK - 0.04, Vector3(-XH, 0.03, G.BRACE_Z - 0.01)],
			[S_HOOK, hr]]) if s < S_HOOK else hr
		var lp: Vector3 = r._kf(s, [[S_OFF, lh_rest], [S_OFF + 0.1, Vector3(0.07, 0.03, -0.27)], [S_HOOK - 0.04, Vector3(XH, 0.03, G.BRACE_Z - 0.01)],
			[S_HOOK, hl]]) if s < S_HOOK else hl
		var wr := smoothstep(S_OFF, S_HOOK - 0.04, s)
		_place(r, m, "r", rp, _slerp(Basis.IDENTITY, H_RS, wr))
		_place(r, m, "l", lp, _slerp(Basis.IDENTITY, H_LS, wr))
		var c := smoothstep(S_HOOK - 0.05, S_HOOK, s)
		_fingers(m, "r", 0.6 * wr * (1.0 - c), [0.3 * c, 0.5 * c, 0.5 * c, 0.5 * c, 0.5 * c])
		_fingers(m, "l", 0.6 * wr * (1.0 - c), [0.3 * c, 0.5 * c, 0.5 * c, 0.5 * c, 0.5 * c])
	else:
		# let go: open, up off the string; the right hand back to the grip
		var g := Vector3(-XH, 0.0, G.NOCK_Z + HOOK_DZ)
		var rp: Vector3 = r._kf(s, [[S_REL, g], [S_REL + 0.04, g + lift], [S_RH, rh_rest]])
		_place(r, m, "r", rp, _slerp(H_RS, Basis.IDENTITY, smoothstep(S_REL, S_RH, s)))
		var o := 1.0 - smoothstep(S_RH - 0.05, S_RH, s)
		_fingers(m, "r", 0.5 * o, [0.0, 0.0, 0.0, 0.0, 0.0])
		_blade(r, m, s - bs, Vector3(XH, 0.0, G.NOCK_Z + HOOK_DZ), H_LS)
	return [dp, dr]


static func _blade_only(r, m: Dictionary, s: float) -> Array:
	var root: Node3D = m["root"]
	root.transform = Transform3D.IDENTITY
	var bs := B0_BLADE
	var dp: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.3, LOAD_P], [bs + B_LET, LOAD_P], [T_BLADE - 0.02, Vector3.ZERO]])
	var dr: Vector3 = r._kf(s, [[0.0, Vector3.ZERO], [0.3, LOAD_R], [bs + B_SEAT, LOAD_R + Vector3(0.02, 0.0, 0.0)], [bs + B_LET, LOAD_R],
		[T_BLADE - 0.02, Vector3.ZERO]])
	r._pose_r = dr
	G.set_draw(m, 1.0)
	(m["latch"] as Node3D).rotation.x = 0.0
	_blade(r, m, s - bs, (m.get("lh_rest", Transform3D(Basis(), G.lh_pos)) as Transform3D).origin, Basis.IDENTITY)
	return [dp, dr]


# the hands' turns on the string (gun space): the fist's channel across the gun, the palm toward the
# butt (the pull), the fingers hooked round the string's front
static var H_RS := Basis.from_euler(Vector3(1.57, 0.0, 0.0)) * Basis.from_euler(Vector3(0.0, 0.0, 1.57))
static var H_LS := Basis.from_euler(Vector3(1.57, 0.0, 0.0)) * Basis.from_euler(Vector3(0.0, 1.57, 0.0))
# the left hand pinching the blade's left edge: the palm toward its centre, thumb on top, fingers under
static var H_LB := Basis.from_euler(Vector3(0.0, 0.0, -1.57))
const GRIP_B := Vector3(-0.118, -0.006, 0.02)      # the hand's spot from the blade's centre while holding it


## The left hand's blade work, u design seconds after it sets off from `from` (turned `from_b`).
static func _blade(r, m: Dictionary, u: float, from: Vector3, from_b: Basis) -> void:
	var root: Node3D = m["root"]
	var blade: Node3D = m["blade"]
	var rest: Transform3D = m["mag_rest"]
	var lh_rest: Vector3 = (m.get("lh_rest", Transform3D(Basis(), G.lh_pos)) as Transform3D).origin
	# the sheath, fixed on the body: in the gun's frame as it is now
	var sw: Vector3 = root.transform.affine_inverse() * SHEATH
	var seat_c: Vector3 = rest.origin
	var lay_c := Vector3(seat_c.x, seat_c.y, LAY_Z)
	var over_c := lay_c + Vector3(-0.03, 0.035, -0.01)
	# the blade: in the hand from the sheath, tilted (its left edge low) until it is laid flat
	var c: Vector3 = r._kf(u, [[B_SHEATH, sw - GRIP_B], [B_OVER - 0.07, over_c + Vector3(-0.06, -0.02, 0.06)], [B_OVER, over_c],
		[B_LAY, lay_c], [B_LAY + 0.02, lay_c], [B_SEAT, seat_c]])
	var tilt: float = r._kf1(u, [[B_SHEATH, 0.9], [B_OVER, 0.12], [B_LAY, 0.0]])
	blade.visible = u >= B_SHEATH
	var bb := rest.basis * Basis(Vector3.BACK, -tilt)
	blade.transform = Transform3D(bb, c) if u < B_SEAT else rest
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
	var hold: Vector3 = c + bb * GRIP_B
	var press := Vector3(0.0, -0.004, 0.0)
	var pos: Vector3
	var hb: Basis
	if u < B_SHEATH:
		pos = r._kf(u, [[0.0, from], [0.04, from + Vector3(-0.01, 0.03, 0.02)], [B_SHEATH, sw]])
		hb = _slerp(from_b, H_LB, smoothstep(0.0, B_SHEATH, u))
	elif u < B_SEAT:
		pos = hold
		hb = bb * H_LB
	elif u < B_LET:
		pos = rest * GRIP_B + press * sin(PI * (u - B_SEAT) / (B_LET - B_SEAT))
		hb = H_LB
	else:
		var e0: Vector3 = rest * GRIP_B
		pos = r._kf(u, [[B_LET, e0], [B_LET + 0.05, e0 + Vector3(-0.05, -0.03, -0.01)], [B_HOME - 0.05, lh_rest + Vector3(-0.03, -0.035, 0.0)], [B_HOME, lh_rest]])
		hb = _slerp(H_LB, Basis.IDENTITY, smoothstep(B_LET, B_HOME - 0.02, u))
	_place(r, m, "l", pos, hb)
	var pinch := smoothstep(B_SHEATH - 0.03, B_SHEATH, u) * (1.0 - smoothstep(B_SEAT, B_LET, u))
	var opn := (1.0 - smoothstep(B_HOME - 0.06, B_HOME, u)) * (1.0 - pinch) * 0.7
	_fingers(m, "l", opn, [0.5 * pinch, 0.6 * pinch, 0.6 * pinch, 0.6 * pinch, 0.6 * pinch])


static func reset(r, m: Dictionary) -> void:
	var root: Node3D = m["root"]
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
