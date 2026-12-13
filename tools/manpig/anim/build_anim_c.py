# ANIM-C clip builder: stun_stagger (post-charge stun, stumbling backwards) and death (v4: heavy topple, then a
# stuck hog's violent thrashing on the floor, slowing into twitches and stillness).
# usage: python3 -I -B build_anim_c.py <decoded.glb> <out dir> [--only a,b] [--nocheck]
# Writes <out>/manpig_anim_c.glb, manpig_anim_c.blend, check_c.json (events, contacts, root motion, checks).
#
# Built on the ANIM-B framework (mpb.py: channels -> per-frame pose -> IK -> frozen keys) with three additions:
#  * TRUE-FRAME authoring. The bind mesh is turned YAW deg to his right, and every built frame is turned back by
#    C.yawfix(). mpb channels live in the turned (authoring) frame; here every position channel (hip delta, feet,
#    hands, poles) is written in the TRUE frame (+Y = where he faces in game, +X = his right) and converted at pose
#    time, and the new "*T" body channels are true-frame rotations (pitch about his real left-right axis, roll about
#    his real forward axis) applied on top of the canonical (authoring-frame) spine angles. So a "pitch back" here is
#    a real pitch back, not one 30 deg off.
#  * BODY-RELATIVE LIMBS. Channels lfB/rfB/lhB/rhB (weights lfBw/...): the limb target given in the STALK body frame
#    (true coords, as in the canonical stalk pose) is carried by the pelvis (legs) or the chest (arms). Used for the
#    death thrash, where he lies on his side and the legs kick relative to the body. World targets are clamped to the
#    floor (CLAMP) so a limb that would go under it slides along it instead.
#  * ROOT MOTION (stun_stagger). Authored in place: the game moves the body backward by ROOT[clip](f) (u, along -Y).
#    Planted feet/hands are keyed in WORLD coords and get +d(f) in clip space, so they stay locked in the world.
import sys, os, json, math, shutil, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import mpb, mp_common as C
from mpb import Clip, Track, spring, osc
from mathutils import Matrix, Vector, Quaternion, Euler

SRC, OUT = sys.argv[1], sys.argv[2]
ONLY = None; CHECK = True
for a in sys.argv[3:]:
    if a.startswith("--only"): ONLY = a.split("=", 1)[1].split(",")
    if a == "--nocheck": CHECK = False
C.load(SRC)
MESH = next(o for o in bpy.data.objects if o.type == 'MESH')
MESH.modifiers[0].show_viewport = False
mpb.init_locks()
R = math.radians
RZ = Matrix.Rotation(R(C.YAW), 4, 'Z'); RZi = Matrix.Rotation(R(-C.YAW), 4, 'Z')
def A(v):   # true-frame vector -> authoring frame
    return tuple(RZi.to_3x3() @ Vector(tuple(v)))
def T(v):   # authoring -> true
    return tuple(round(x, 6) for x in (RZ.to_3x3() @ Vector(tuple(v))))
def V(*a): return tuple(float(x) for x in a)
def add(*vs): return tuple(sum(c) for c in zip(*vs))
def sc(v, k): return tuple(x * k for x in v)
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))

# ---------------------------------------------------------------- extra channels (true frame)
for n in ("hipT", "waistT", "sp1T", "sp2T", "neckT", "headT", "lclavT", "rclavT"): mpb.CH[n] = (3, (0, 0, 0))
for n, d in (("lfB", (-0.087, -0.189, 0.131)), ("rfB", (0.198, -0.163, 0.131)), ("lhB", (-0.257, 0.025, 0.222)), ("rhB", (0.207, 0.142, 0.251))):
    mpb.CH[n] = (3, d)
for n in ("lfBw", "rfBw", "lhBw", "rhBw"): mpb.CH[n] = (1, (0,))
for n, d in (("lfpB", (-0.05, 0.6, 0.25)), ("rfpB", (0.05, 0.6, 0.25)), ("lhpB", (-0.3, -0.5, 0.45)), ("rhpB", (0.3, -0.5, 0.45))):
    mpb.CH[n] = (3, d)
for n in ("lfBrot", "rfBrot"): mpb.CH[n] = (1, (0,))     # 0..1: the foot turns with the pelvis (lying)
CLAMP = {"foot": 0.0, "hand": 0.0}                         # per clip, set by the clip function (world z of ankle/wrist)

def canon_true(name):
    d = mpb.canon_channels(name)
    for k in ("hip", "lfoot", "rfoot", "lhand", "rhand"): d[k] = T(d[k])
    for k in ("lfpole", "rfpole", "lhpole", "rhpole"):
        x, y, z = d[k]; t = T((x, y, 0)); d[k] = (t[0], t[1], z)
    return d
S = canon_true("stalk"); F = canon_true("fours")
HZ = {"PALM_l": 0.104, "PALM_r": 0.091, "FIST_l": 0.147, "FIST_r": 0.171, "GRIP_l": 0.136, "GRIP_r": 0.200}

def rotm_true(e):
    return RZi @ mpb.rotm(e) @ RZ
def rotT(n, e, s=1.0):
    if abs(e[0]) + abs(e[1]) + abs(e[2]) < 1e-9: return
    pb = C.P[n]; M = pb.matrix.copy(); h = M.translation.copy()
    pb.matrix = Matrix.Translation(h) @ rotm_true((e[0] * s, e[1] * s, e[2] * s)) @ Matrix.Translation(-h) @ M
    C.upd()

C.pose_stalk(); BODY0 = {"leg": C.P["Pelvis"].matrix.copy(), "arm": C.P["Spine02"].matrix.copy()}; C.reset()
LIMBS = (("l", "foot", "L_Foot", "L_Thigh", "leg"), ("r", "foot", "R_Foot", "R_Thigh", "leg"),
         ("l", "hand", "L_Hand", "L_Upperarm", "arm"), ("r", "hand", "R_Hand", "R_Upperarm", "arm"))
BKEY = {"foot": ("fB", "fBw", "fpB", "fpole"), "hand": ("hB", "hBw", "hpB", "hpole")}

# floor guard: bone segments (head->tail) with the skin radius around them (u); a limb whose segment would go
# under the floor gets its IK target (and pole) lifted by the shortfall and is solved again (pose_c)
GUARD = {"L_Foot": [("L_Calf", 0.05), ("L_CalfTwist01", 0.045), ("L_Foot", 0.06), ("L_ToeBase", 0.05)],
         "R_Foot": [("R_Calf", 0.05), ("R_CalfTwist01", 0.045), ("R_Foot", 0.06), ("R_ToeBase", 0.05)],
         "L_Hand": [("L_Forearm", 0.06), ("L_ForearmTwist01", 0.05), ("L_Hand", 0.035), ("L_Mid1", 0.025), ("L_Index1", 0.025), ("L_Mid2", 0.02), ("L_Mid3", 0.02), ("L_Thumb2", 0.02)],
         "R_Hand": [("R_Forearm", 0.06), ("R_ForearmTwist01", 0.05), ("R_Hand", 0.035), ("R_Mid1", 0.025), ("R_Index1", 0.025), ("R_Mid2", 0.02), ("R_Mid3", 0.02), ("R_Thumb2", 0.02)]}
GUARD_ON = {"v": False, "from": 0, "ramp": 1}
def guard_low(eff):
    lo = 9.0
    for b, r in GUARD[eff]:
        pb = C.P[b]
        for t in (0.0, 0.5, 1.0):
            z = (RZ @ (pb.head.lerp(pb.tail, t))).z      # yawfix does not change z, but keep it honest
            lo = min(lo, z - r)
    return lo
def pose_c(ch, i):
    lift = {}
    pose_c1(ch, i, lift)
    if not GUARD_ON["v"] or i < GUARD_ON["from"]: return
    for _ in range(4):
        bad = False
        for eff in GUARD:
            lo = guard_low(eff)
            if lo < -0.002: lift[eff] = lift.get(eff, 0.0) + (-lo) + 0.004; bad = True
        if not bad: break
        pose_c1(ch, i, lift)
    k = min(1.0, max(0.0, (i - GUARD_ON["from"]) / float(GUARD_ON["ramp"])))     # fade the guard in (no pop)
    if k < 1.0 and lift: pose_c1(ch, i, {e: v * k for e, v in lift.items()})
def pose_c1(ch, i, lift):
    """mpb.pose with true-frame channels, *T body rotations, body-relative limbs and floor clamps"""
    g = lambda n: ch[n][i]
    C.reset()
    C.move("Hip", A(g("hip")))
    mpb.rotb("Hip", g("hiprot")); rotT("Hip", g("hipT"))
    mpb.rotb("Waist", g("waist")); rotT("Waist", g("waistT"))
    mpb.rotb("Spine01", g("sp1")); rotT("Spine01", g("sp1T"))
    mpb.rotb("Spine02", g("sp2")); rotT("Spine02", g("sp2T"))
    mpb.rotb("L_Clavicle", g("lclav")); rotT("L_Clavicle", g("lclavT"))
    mpb.rotb("R_Clavicle", g("rclav")); rotT("R_Clavicle", g("rclavT"))
    nk = g("neck"); mpb.rotb("NeckTwist01", nk, 0.2); mpb.rotb("NeckTwist02", nk, 0.2); mpb.rotb("Head", nk, 0.6)
    nt = g("neckT"); rotT("NeckTwist01", nt, 0.2); rotT("NeckTwist02", nt, 0.2); rotT("Head", nt, 0.6)
    mpb.rotb("Head", g("head")); rotT("Head", g("headT"))
    TB = {"leg": C.P["Pelvis"].matrix @ BODY0["leg"].inverted(), "arm": C.P["Spine02"].matrix @ BODY0["arm"].inverted()}
    want = {}
    for s, kind, eff, root, part in LIMBS:
        kb, kw, kp, kpole = BKEY[kind]
        w = float(g(s + kw)[0])
        tw = Vector(A(g(s + kind))); p = g(s + kpole); pd = A((p[0], p[1], 0))
        pw = Vector((tw.x + pd[0], tw.y + pd[1], p[2]))
        if w > 1e-6:
            lb = g(s + kb); tb = TB[part] @ Vector(A(lb)); pb_ = TB[part] @ Vector(A(add(lb, g(s + kp))))
            tw = tw.lerp(tb, w); pw = pw.lerp(pb_, w)
        tw.z = max(tw.z, CLAMP[kind]) + lift.get(eff, 0.0); pw.z += lift.get(eff, 0.0)
        t = mpb.reach(root, eff, tuple(tw)); want[eff] = Vector(tw)
        mpb.ik(eff, tuple(t), tuple(pw))
    mpb.freeze()
    mpb.LAST_ERR = {e: (C.P[e].head - want[e]).length for e in want}
    for s, foot in (("l", "L_Foot"), ("r", "R_Foot")):
        C.flat(foot)
        wb = float(g(s + "fBrot")[0])
        if wb > 1e-6:
            q = TB["leg"].to_quaternion(); q = Quaternion().slerp(q, min(1.0, wb))
            M = C.P[foot].matrix.copy(); h = M.translation.copy()
            C.P[foot].matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ M; C.upd()
        fr = g(s + "frot")
        if abs(fr).sum() > 1e-9:
            M = C.P[foot].matrix.copy(); h = M.translation.copy()
            C.P[foot].matrix = Matrix.Translation(h) @ rotm_true(fr) @ Matrix.Translation(-h) @ M; C.upd()
    for s, side, hand in (("l", "L", "L_Hand"), ("r", "R", "R_Hand")):
        off = g(s + "hoff")
        if abs(off).sum() > 1e-9:
            C.P[hand].rotation_quaternion = Euler((R(off[0]), R(off[1]), R(off[2]))).to_quaternion(); C.upd()
        w = float(g(s + "hw")[0])
        if w > 1e-6:
            nat = C.P[hand].matrix.to_quaternion()
            yd, zd = mpb.hand_ref(s); Ro = (RZi @ mpb.rotm(g(s + "hori"))).to_3x3()
            y = (Ro @ yd).normalized(); z = Ro @ zd; z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
            exq = Matrix((x, y, z)).transposed().to_quaternion()
            if nat.dot(exq) < 0: exq.negate()
            q = nat.slerp(exq, min(1.0, w)); M = q.to_matrix().to_4x4(); M.translation = C.P[hand].matrix.translation.copy()
            C.P[hand].matrix = M; C.upd()
        wl = float(g(s + "hl")[0])
        if wl > 1e-6:
            q0 = C.P[hand].matrix.to_quaternion(); lq = mpb.LOCKQ[hand]
            if q0.dot(lq) < 0: lq = -lq
            q = q0.slerp(lq, min(1.0, wl)); M = q.to_matrix().to_4x4(); M.translation = C.P[hand].matrix.translation.copy()
            C.P[hand].matrix = M; C.upd()
        c = g(s + "fing"); th = g(s + "thumb"); sp = float(g(s + "spread")[0])
        for fn in mpb.FING:
            for seg in range(3):
                b = f"{side}_{fn}{seg + 1}"
                if fn == "Thumb": e = (-R(th[seg]), 0, 0)
                else:
                    jit = {"Index": -3, "Mid": 0, "Ring": 3, "Pinky": 6}[fn] * (abs(c[seg]) / 90.0)
                    spr = {"Index": -1.0, "Mid": 0.0, "Ring": 0.6, "Pinky": 1.2}[fn] * sp if seg == 0 else 0.0
                    e = (-R(c[seg] + jit), 0, R(spr))
                if side == "L" and fn == "Ring": continue
                C.P[b].rotation_quaternion = Euler(e).to_quaternion()
    for pb in C.P: pb.scale = (1, 1, 1)
    C.upd()
mpb.pose = pose_c          # mpb.build() poses every frame through pose_c

class ClipC(Clip):
    def __init__(self, name, n, start="stalk"):
        super().__init__(name, n, start); self.base = canon_true(start)
def fing(c, f, shape, side, **extra): c.k(f, **mpb.fing(shape, side), **extra)

def overlap(clip, head_gain=0.35, freq=2.4, zeta=0.42, fade=6, z_gain=110.0, start_frame=1, end_frame=None, scale=1.0):
    """secondary motion: the head lags the true-frame body pitch/roll/yaw and the vertical motion of the hip"""
    def fn(ch, frames):
        n = len(frames); w = np.ones(n)
        for i in range(n):
            if i < start_frame: w[i] = 0
            if end_frame is not None and i > end_frame: w[i] = 0
            w[i] *= min(1.0, (n - 1 - i) / float(fade))
        w *= scale
        body = ch["hipT"] + ch["waistT"] + ch["sp1T"] + ch["sp2T"]
        sig = body.copy(); sig[:, 0] += ch["hip"][:, 2] * z_gain
        lag = spring(sig, freq, zeta) - sig
        ch["headT"] = ch["headT"] + head_gain * lag * w[:, None]
    clip.post.append(fn)

CLIPS = []; EVENTS = {}; CONTACTS = {}; ROOT = {}; GROUND = {}; NOTES = {}; CLAMPS = {}
def clip(fn): CLIPS.append(fn); return fn

# =====================================================================================================
# STUN_STAGGER, 60 frames (2.0 s), STALK -> STALK, authored in place; root motion ROOT["stun_stagger"].
# 0-4 the hit: torso snaps back and up, head whips back, arms thrown up/out (squeal at 1)
# 2-37 four heavy backward steps (R 8, L 17, R 27, L 37), off balance (torso pitched back, rolling over the stance
#      foot), arms windmilling wide of the body for balance, head wobbling on the lag
# 38-46 he sinks into a deep crouch and slaps the L palm flat on the floor (42) to stop himself; the body travel ends
# 42-52 head shake (snout whipping side to side, ears/hair follow)
# 48-54 a small R step to square the stance (54); 52-60 the L hand lifts back to its knuckle crutch: STALK at 60
@clip
def stun_stagger():
    c = ClipC("stun_stagger", 60, "stalk")
    EVENTS["stun_stagger"] = {"impact": 0, "squeal": 1, "step1": 8, "step2": 17, "step3": 27, "step4": 37,
                              "slap": 42, "shake": 44, "step5": 54, "recover": 56}
    CLAMPS["stun_stagger"] = {"foot": 0.0, "hand": 0.0}
    c.pose_at(0, S)
    # root motion: backward travel (u, along -Y) the game applies; flat from 41 (the slap stops him)
    rk = [(0, 0.0), (2, 0.012), (6, 0.075), (10, 0.145), (15, 0.21), (19, 0.255), (24, 0.305), (29, 0.35), (34, 0.39),
          (38, 0.418), (41, 0.43), (60, 0.43)]
    D = Track(rk, 1).eval(np.arange(61, dtype=float))[:, 0]; ROOT["stun_stagger"] = [round(float(x), 4) for x in D]
    hd0 = S["hip"]
    lf0, rf0 = S["lfoot"], S["rfoot"]                       # world = clip at f0
    Dend = 0.43
    lfE = add(lf0, V(0, -Dend, 0)); rfE = add(rf0, V(0, -Dend, 0))
    R1, L1, R2, L2, R3 = V(0.225, -0.36, 0.131), V(-0.115, -0.47, 0.131), V(0.235, -0.55, 0.131), lfE, rfE
    def step(ch, f_lift, f_land, p0, p1, h=0.06, side="r", pk=1.0):
        mid = (f_lift + f_land) / 2.0
        c.k(f_lift, **{side + "foot": p0, side + "frot": V(0, 0, 0)})
        c.k(f_lift + 1.5, **{side + "foot": add(lerp(p0, p1, 0.06), V(0, 0, h * 0.6)), side + "frot": V(-5 * pk, 0, 0)})
        c.k(mid, **{side + "foot": add(lerp(p0, p1, 0.45), V(0, 0, h)), side + "frot": V(-7 * pk, 0, 0)})
        c.k(f_land - 1, **{side + "foot": add(lerp(p0, p1, 0.94), V(0, 0, 0.02)), side + "frot": V(-6 * pk, 0, 0)})
        c.k(f_land, **{side + "foot": (p1, 'l'), side + "frot": V(0, 0, 0)})
    c.k(0, rfoot=rf0, lfoot=lf0)
    step(c, 2, 8, rf0, R1, 0.065, "r"); step(c, 10, 17, lf0, L1, 0.06, "l"); step(c, 19, 27, R1, R2, 0.055, "r")
    step(c, 29, 37, L1, L2, 0.05, "l"); step(c, 48, 54, R2, R3, 0.04, "r", 0.3)
    # hip (clip space, delta): lurches back and rises on the hit, dips on every heavy landing, sways over the stance
    # foot, sinks into the crouch for the slap, rises to STALK
    c.k(0, hip=hd0); c.k(3, hip=add(hd0, V(0.0, -0.035, 0.03))); c.k(6, hip=add(hd0, V(-0.02, -0.05, 0.02)))
    c.k(8, hip=add(hd0, V(0.02, -0.045, -0.01))); c.k(10, hip=add(hd0, V(0.03, -0.04, 0.0)))
    c.k(14, hip=add(hd0, V(0.0, -0.045, 0.01))); c.k(17, hip=add(hd0, V(-0.025, -0.04, -0.015))); c.k(20, hip=add(hd0, V(-0.03, -0.035, 0.0)))
    c.k(24, hip=add(hd0, V(0.0, -0.04, 0.005))); c.k(27, hip=add(hd0, V(0.025, -0.035, -0.02))); c.k(30, hip=add(hd0, V(0.025, -0.03, -0.01)))
    c.k(34, hip=add(hd0, V(0.0, -0.03, -0.01))); c.k(37, hip=add(hd0, V(-0.02, -0.025, -0.04))); c.k(42, hip=add(hd0, V(-0.02, -0.0, -0.085)))
    c.k(45, hip=add(hd0, V(-0.015, 0.0, -0.08))); c.k(52, hip=add(hd0, V(-0.015, 0.01, -0.08))); c.k(55, hip=add(hd0, V(0.0, 0.0, -0.05)))
    c.k(60, hip=hd0)
    c.k(0, hipT=V(0, 0, 0)); c.k(5, hipT=V(6, 0, 0)); c.k(8, hipT=V(6, 5, 0)); c.k(13, hipT=V(6, -6, 0)); c.k(17, hipT=V(5, -7, 0))
    c.k(22, hipT=V(5, 6, 0)); c.k(27, hipT=V(4, 6, 0)); c.k(32, hipT=V(3, -5, 0)); c.k(37, hipT=V(1, -5, 0)); c.k(42, hipT=V(-4, -3, 0))
    c.k(50, hipT=V(-2, 2, 0)); c.k(60, hipT=V(0, 0, 0))
    # torso: snaps back on the hit (pitch +), stays leaning back while he stumbles, folds forward into the slap
    c.k(0, waistT=V(0, 0, 0), sp1T=V(0, 0, 0), sp2T=V(0, 0, 0))
    c.k(1, waistT=V(3, 0, 0), sp1T=V(1, 0, 0), sp2T=V(1, 0, 0)); c.k(5, waistT=V(18, 0, 0), sp1T=V(9, 0, 0), sp2T=V(7, 0, 0)); c.k(8, waistT=V(21, 4, 0), sp1T=V(10, 0, 0), sp2T=V(6, 0, 0))
    c.k(13, waistT=V(19, -6, 0), sp1T=V(9, -3, 0), sp2T=V(4, 0, 0)); c.k(21, waistT=V(17, 7, 0), sp1T=V(8, 3, 0), sp2T=V(3, 0, 0))
    c.k(30, waistT=V(14, -6, 0), sp1T=V(6, -3, 0), sp2T=V(3, 0, 0)); c.k(36, waistT=V(7, -3, 0), sp1T=V(3, 0, 0), sp2T=V(2, 0, 0))
    c.k(42, waistT=V(-9, 4, 0), sp1T=V(-4, 2, 0), sp2T=V(-2, 0, 0)); c.k(47, waistT=V(-8, 2, 0), sp1T=V(-3, 0, 0), sp2T=V(-2, 0, 0)); c.k(51, waistT=V(-8, 0, 0), sp1T=V(-3, 0, 0), sp2T=V(-2, 0, 0))
    c.k(54, waistT=V(-5, 0, 0), sp1T=V(-2, 0, 0), sp2T=V(-1, 0, 0)); c.k(60, waistT=V(0, 0, 0), sp1T=V(0, 0, 0), sp2T=V(0, 0, 0))
    # head: whips back, wobbles, droops for the slap, shakes 42-52, back to STALK
    c.k(0, neckT=V(0, 0, 0), headT=V(0, 0, 0)); c.k(1, neckT=V(2, 0, 0), headT=V(3, 0, 0)); c.k(5, neckT=V(10, 2, 0), headT=V(12, 2, 0)); c.k(8, neckT=V(7, 6, 0), headT=V(8, 7, 0))
    c.k(12, neckT=V(4, -8, -6), headT=V(4, -6, 0)); c.k(20, neckT=V(4, 8, 6), headT=V(4, 6, 0)); c.k(30, neckT=V(2, -6, -4), headT=V(2, -4, 0))
    c.k(38, neckT=V(2, 0, 0), headT=V(2, 0, 0)); c.k(42, neckT=V(8, 0, 0), headT=V(6, 0, 0))
    for j, f in enumerate((44, 47, 50, 53)):
        sgn = 1 if j % 2 == 0 else -1; a = (1.0, 0.8, 0.6, 0.35)[j] * 0.8
        c.k(f, neckT=V(8, 9 * sgn * a, 22 * sgn * a), headT=V(6, 6 * sgn * a, 10 * sgn * a))
    c.k(56, neckT=V(4, 0, 0), headT=V(3, 0, 0)); c.k(60, neckT=V(0, 0, 0), headT=V(0, 0, 0))
    # arms: thrown up/out on the hit, windmill wide for balance (L and R out of phase), clear of the head and hair
    lh0, rh0 = S["lhand"], S["rhand"]
    c.k(0, lhand=lh0, rhand=rh0)
    c.k(2, lhand=add(lh0, V(-0.04, 0.0, 0.05)), rhand=add(rh0, V(0.05, -0.02, 0.05))); c.k(4, lhand=V(-0.38, 0.06, 0.40), rhand=V(0.40, 0.08, 0.42)); c.k(7, lhand=V(-0.46, 0.08, 0.52), rhand=V(0.49, 0.10, 0.56)); c.k(4, lhpole=V(-0.25, -0.45, 0.45), rhpole=V(0.25, -0.45, 0.45))
    L = [(9, V(-0.43, 0.17, 0.48)), (15, V(-0.44, 0.24, 0.64)), (21, V(-0.48, -0.02, 0.55)), (27, V(-0.46, 0.18, 0.43)),
         (33, V(-0.46, 0.22, 0.58)), (38, V(-0.42, 0.14, 0.36))]
    Rr = [(9, V(0.50, -0.02, 0.62)), (15, V(0.44, 0.16, 0.52)), (21, V(0.44, 0.20, 0.64)), (27, V(0.55, -0.02, 0.56)),
          (33, V(0.46, 0.18, 0.44)), (38, V(0.46, 0.12, 0.42))]
    for f, p in L: c.k(f, lhand=p)
    for f, p in Rr: c.k(f, rhand=p)
    c.k(4, lhoff=V(25, 0, 0), rhoff=V(25, 0, 0)); c.k(20, lhoff=V(-15, 0, 0), rhoff=V(10, 0, 0)); c.k(34, lhoff=V(10, 0, 0), rhoff=V(-10, 0, 0))
    fing(c, 0, "REST", "l"); fing(c, 0, "REST", "r"); fing(c, 3, "SPLAY", "l"); fing(c, 3, "SPLAY", "r")
    fing(c, 16, "LOOSE", "l"); fing(c, 20, "SPLAY", "r"); fing(c, 26, "SPLAY", "l"); fing(c, 30, "LOOSE", "r")
    # 38-42 L palm slaps the floor beside him (planted 42-52), R hand swings down to hang
    lhS = V(-0.38, 0.12, HZ["PALM_l"])
    c.k(39, lhand=V(-0.42, 0.12, 0.26)); c.k(41, lhand=V(-0.405, 0.105, HZ["PALM_l"] + 0.03)); c.k(42, lhand=(lhS, 'l')); c.k(52, lhand=lhS)
    c.k(38, lhoff=V(0, 0, 0)); c.k(38, lhw=0.0); c.k(41, lhw=1.0); c.k(54, lhw=1.0); c.k(57, lhw=0.0)
    c.k(0, lhori=V(0, 0, 25)); c.k(55, lhori=V(0, 0, 25)); fing(c, 39, "SPLAY", "l"); fing(c, 42, "PALM", "l"); fing(c, 53, "PALM", "l")
    c.k(38, lhpole=V(-0.25, -0.45, 0.45)); c.k(42, lhpole=V(-0.3, -0.35, 0.75)); c.k(52, lhpole=V(-0.3, -0.35, 0.75))
    c.k(43, rhand=V(0.40, 0.04, 0.32)); c.k(50, rhand=V(0.40, 0.10, 0.34)); c.k(43, rhoff=V(0, 0, 0)); c.k(43, rhpole=V(0.3, -0.5, 0.6))
    fing(c, 44, "LOOSE", "r")
    # 52-60 L hand lifts back to its knuckle crutch (STALK), R hand to its STALK hang
    c.k(54, lhand=add(lhS, V(0, 0, 0.07))); c.k(56, lhand=V(-0.33, 0.07, 0.27)); c.k(58, lhand=add(lh0, V(0, 0, 0.012))); c.k(60, lhand=lh0)
    c.k(56, lhpole=S["lhpole"]); c.k(57, rhpole=S["rhpole"]); c.k(57, rhand=add(rh0, V(0.01, 0, 0.02))); c.k(60, rhand=rh0)
    fing(c, 57, "LOOSE", "l"); fing(c, 59, "REST", "l"); fing(c, 56, "REST", "r")
    c.pose_at(60, {k: S[k] for k in mpb.CH if k in S})
    c.k(60, rfoot=R3, lfoot=L2)                            # world keys (root_fn turns them into STALK's)
    overlap(c, start_frame=5, end_frame=40)
    def root_fn(ch, frames):              # world-keyed feet -> clip space (+d along +Y)
        for k in ("lfoot", "rfoot"): ch[k][:, 1] += D
    c.post.insert(0, root_fn)
    CONTACTS["stun_stagger"] = [("L_Foot", 0, 10), ("R_Foot", 8, 19), ("L_Foot", 17, 29), ("R_Foot", 27, 48),
                                ("L_Foot", 37, 60), ("R_Foot", 54, 60), ("L_Hand", 42, 52)]
    return c, "stalk", "stalk"

# =====================================================================================================
# DEATH v4, 165 frames (5.5 s), STALK -> lying on his left side (no end pose).
# 0-6 the killing hit: rears up and arches, head thrown back, arms jerk up (death squeal)
# 6-24 the legs go: the L leg buckles, he topples over sideways onto his left side like a felled hog, accelerating;
#      shoulder/hip hit the floor at IMPACT (24), one bounce, the head slams down (26)
# 28-104 stuck-hog thrash: the legs kick and paddle (fast, alternating, uneven), the arms claw at the floor and the
#      air, the body bucks (spine arching/curling), the head jerks
# 104-140 slowing: kicks shorter and slower, then isolated twitches (R leg 114, L leg 124, fingers 130, last shudder 136)
# 140-165 stillness (a last breath out at 146)
DEATH_IMPACT = 24
LY_HIP = V(-0.30, 0.05, -0.36)          # lying hip delta (true frame; ground-fixed afterwards)
LY_ROT = V(4, -86, 0)                    # hipT when lying: rolled onto the left side
_e = lambda k, d: tuple(float(x) for x in os.environ.get(k, d).split(","))
LFB18 = _e("MP_LFB18", "-0.02,-0.20,0.17")
LHB_LY = _e("MP_LHB", "-0.12,0.30,0.25"); LHP_LY = _e("MP_LHP", "0.0,-0.4,0.2")
HEAD_LY = tuple(float(x) for x in os.environ.get("MP_HEADLY", "8,0,0").split(","))
@clip
def death():
    c = ClipC("death", 165, "stalk")
    EVENTS["death"] = {"hit": 0, "squeal": 1, "buckle": 8, "body": DEATH_IMPACT, "head": 26, "thrash": 30, "kick1": 34,
                       "kick2": 46, "kick3": 60, "kick4": 76, "slow": 104, "twitch1": 114, "twitch2": 124, "shudder": 136,
                       "last_breath": 146}
    CLAMPS["death"] = {"foot": 0.06, "hand": 0.062}   # (hand 0.05 -> 0.062: the clawing fingers dipped 0.9 cm under the floor at 29)
    c.pose_at(0, S)
    hd0 = S["hip"]; lf0, rf0 = S["lfoot"], S["rfoot"]
    # ---- 0-6 hit: rears/arches, head back, arms jerk up
    c.k(0, hip=hd0); c.k(5, hip=add(hd0, V(0.0, -0.02, 0.05))); c.k(7, hip=add(hd0, V(-0.02, -0.02, 0.04)))
    c.k(0, hipT=V(0, 0, 0)); c.k(5, hipT=V(9, 0, 0)); c.k(7, hipT=V(10, -6, 0))
    c.k(0, waistT=V(0, 0, 0), sp1T=V(0, 0, 0), sp2T=V(0, 0, 0)); c.k(1, waistT=V(3, 0, 0), sp1T=V(1, 0, 0), sp2T=V(1, 0, 0)); c.k(5, waistT=V(19, 0, 0), sp1T=V(9, 0, 0), sp2T=V(7, 0, 0))
    c.k(8, waistT=V(18, -6, 0), sp1T=V(8, -3, 0), sp2T=V(6, 0, 0))
    c.k(0, neckT=V(0, 0, 0), headT=V(0, 0, 0)); c.k(1, neckT=V(3, 0, 0), headT=V(4, 0, 0)); c.k(5, neckT=V(16, 0, 0), headT=V(18, 0, 0)); c.k(8, neckT=V(18, -8, 0), headT=V(20, -6, 0))
    lh0, rh0 = S["lhand"], S["rhand"]
    c.k(0, lhand=lh0, rhand=rh0); c.k(2, lhand=add(lh0, V(-0.04, 0, 0.05)), rhand=add(rh0, V(0.05, 0, 0.05))); c.k(6, lhand=V(-0.42, 0.10, 0.52), rhand=V(0.44, 0.12, 0.54))
    c.k(4, lhpole=V(-0.25, -0.45, 0.45), rhpole=V(0.25, -0.45, 0.45)); fing(c, 3, "SPLAY", "l"); fing(c, 3, "SPLAY", "r")
    c.k(0, lfoot=lf0, rfoot=rf0); c.k(6, lfoot=lf0, rfoot=rf0)
    # ---- 6-24 topple onto the left side. The body roll is driven through hipT (true roll about his forward axis);
    # the limbs hand over from world targets to body-relative ones (they ride the fall, then flail).
    roll = [(7, 0), (10, -6), (13, -16), (16, -32), (19, -54), (22, -76), (DEATH_IMPACT, LY_ROT[1])]
    for f, r in roll: c.k(f, hipT=V(10 - 6 * (f - 7) / 17.0, r, 0))
    c.k(DEATH_IMPACT, hipT=(LY_ROT, 'l')); c.k(DEATH_IMPACT + 2, hipT=add(LY_ROT, V(0, 5, 0))); c.k(DEATH_IMPACT + 4, hipT=LY_ROT)
    c.k(10, hip=add(hd0, V(-0.04, -0.01, 0.0))); c.k(14, hip=lerp(hd0, LY_HIP, 0.18)); c.k(18, hip=lerp(hd0, LY_HIP, 0.48))
    c.k(21, hip=lerp(hd0, LY_HIP, 0.80)); c.k(DEATH_IMPACT, hip=(LY_HIP, 'l')); c.k(DEATH_IMPACT + 2, hip=add(LY_HIP, V(0, 0, 0.03)))
    c.k(DEATH_IMPACT + 4, hip=LY_HIP)
    c.k(10, waistT=V(10, -6, 0), sp1T=V(4, -4, 0), sp2T=V(2, 0, 0)); c.k(DEATH_IMPACT, waistT=(V(8, -4, 0), 'l'), sp1T=(V(4, -2, 0), 'l'), sp2T=(V(2, 0, 0), 'l'))
    c.k(12, neckT=V(6, 10, 10), headT=V(6, 8, 0)); c.k(DEATH_IMPACT, neckT=V(-6, 14, 6), headT=V(0, 10, 0))
    c.k(DEATH_IMPACT + 2, neckT=V(4, 24, 10), headT=V(8, 16, 0)); c.k(DEATH_IMPACT + 4, neckT=V(-4, 10, 4), headT=V(0, 8, 0))
    # legs: L buckles first (knee out/down), both lift off and are carried by the pelvis from 12
    c.k(5, lfBw=0.0, rfBw=0.0, lfBrot=0.0, rfBrot=0.0); c.k(13, lfBw=1.0, rfBw=1.0); c.k(14, lfBrot=1.0, rfBrot=1.0)
    LFB, RFB = V(-0.10, -0.25, 0.17), V(0.22, -0.27, 0.18)   # lying "rest" leg targets (stalk body frame): half-extended
    c.k(0, lfB=S["lfoot"], rfB=S["rfoot"]); c.k(10, lfB=S["lfoot"], rfB=S["rfoot"]); c.k(18, lfB=LFB18, rfB=V(0.23, -0.15, 0.20))
    c.k(DEATH_IMPACT, lfB=LFB, rfB=RFB)
    # arms: thrown out to break nothing (he is already dead weight); carried by the chest from 12
    c.k(6, lhBw=0.0, rhBw=0.0); c.k(14, lhBw=1.0, rhBw=1.0)
    LHB, RHB = LHB_LY, V(0.34, 0.32, 0.34)     # lying arm targets (stalk chest frame): reaching forward
    c.k(0, lhB=V(-0.42, 0.10, 0.52), rhB=V(0.44, 0.12, 0.54)); c.k(8, lhB=V(-0.42, 0.10, 0.52), rhB=V(0.44, 0.12, 0.54))
    c.k(18, lhB=V(-0.26, 0.30, 0.40), rhB=V(0.44, 0.24, 0.48)); c.k(DEATH_IMPACT, lhB=LHB, rhB=RHB)
    c.k(14, lhpB=V(-0.1, -0.5, 0.35), rhpB=V(0.3, -0.5, 0.45)); c.k(22, lhpB=LHP_LY, rhpB=V(0.35, -0.4, 0.3))
    fing(c, 14, "LOOSE", "l"); fing(c, 14, "LOOSE", "r"); fing(c, DEATH_IMPACT, "SPLAY", "l"); fing(c, DEATH_IMPACT, "SPLAY", "r")
    # ---- 28-140 thrash -> twitches: procedural layers on the body-relative limbs and the spine (post), keyed envelope
    env_k = [(26, 0.0), (29, 1.0), (60, 1.0), (90, 0.85), (104, 0.55), (112, 0.25), (120, 0.0), (165, 0.0)]
    rate_k = [(26, 1.0), (60, 1.0), (90, 0.8), (104, 0.6), (120, 0.45), (165, 0.45)]
    twitches = [(114, "r", 0.55), (124, "r", 0.28), (136, "r", 0.30)]   # FIX: twitch 2 is the top (R) leg too (the under leg scraped the floor: 36 cm)
    # FIX (clip pass 2): the corpse settles: from 122 the up-side (R) leg and arm sag toward the floor under their own weight
    # (they ended held stiffly in the air, the R hand 1.09 m and the R toes 0.87 m up); the under (L) limbs stay where they lie
    RFS, RHS = V(0.01, -0.15, 0.135), V(0.24, 0.44, 0.13)
    c.k(122, rfB=RFB, rhB=RHB); c.k(140, lfB=LFB, lhB=LHB); c.k(150, rfB=lerp(RFB, RFS, 0.8), rhB=lerp(RHB, RHS, 0.8))
    c.k(165, lfB=LFB, rfB=RFS, lhB=LHB, rhB=RHS)
    fing(c, 104, "CLAW", "l"); fing(c, 104, "CLAW", "r"); fing(c, 128, "CLAW", "l"); fing(c, 131, "LOOSE", "l"); fing(c, 133, "CLAW", "r")
    fing(c, 140, "LOOSE", "l"); fing(c, 140, "LOOSE", "r"); fing(c, 160, "REST", "l"); fing(c, 160, "REST", "r")
    c.k(140, hip=LY_HIP, hipT=LY_ROT); c.k(146, hip=add(LY_HIP, V(0, 0, 0.004))); c.k(152, hip=LY_HIP)
    c.k(140, sp1T=V(4, -2, 0), sp2T=V(2, 0, 0)); c.k(146, sp1T=V(7, -2, 0), sp2T=V(4, 0, 0)); c.k(154, sp1T=V(3, -2, 0), sp2T=V(1, 0, 0))
    c.k(140, neckT=V(-4, 10, 4), headT=V(0, 8, 0)); c.k(165, neckT=V(-6, 12, 4), headT=V(-2, 9, 0))
    def thrash(ch, frames):
        n = len(frames)
        env = Track(env_k, 1).eval(frames)[:, 0]; rate = Track(rate_k, 1).eval(frames)[:, 0]
        ph = np.cumsum(rate) / 30.0            # seconds of "thrash time"
        rng = np.random.default_rng(7)
        jit = spring(rng.normal(0, 1, (n, 4)), 2.0, 0.7)       # slow irregularity per limb
        def cyc(freq, phase, sharp=1.7):
            x = np.sin(2 * math.pi * (freq * ph) + phase); return np.sign(x) * np.abs(x) ** (1.0 / sharp)   # snappy
        # legs: paddling kicks in the body's sagittal plane (y back/forward, z tuck/extend), R (top) leg bigger
        for j, (k, amp, f0, phs) in enumerate((("lfB", 0.75, 2.6, 0.0), ("rfB", 1.0, 2.9, 2.2))):
            a = cyc(f0, phs + 0.4 * jit[:, j], 1.25); b = cyc(f0, phs + 1.4 + 0.4 * jit[:, j], 1.25)   # (1.35 -> 1.25: a one-frame L foot snap at a zero crossing)
            ch[k][:, 1] += env * amp * (0.13 * a)              # kick back / pull forward
            ch[k][:, 2] += env * amp * (0.045 * b + 0.01)      # extend / tuck toward the belly (knee fold kept open)
            ch[k][:, 0] += env * amp * 0.02 * jit[:, j]
        # arms: clawing strokes (reach forward, rake back toward the chest), L (under) arm smaller
        for j, (k, amp, f0, phs) in enumerate((("lhB", 0.6, 2.2, 1.0), ("rhB", 1.0, 2.4, 3.1))):
            a = cyc(f0, phs + 0.5 * jit[:, 2 + j], 1.4); b = cyc(f0, phs + 1.57 + 0.5 * jit[:, 2 + j], 1.4)
            ch[k][:, 1] += env * amp * 0.08 * a; ch[k][:, 2] += env * amp * 0.06 * b
        # body bucks: spine arches/curls (true pitch), hips jerk; head jerks on its own rhythm
        bk = cyc(1.7, 0.6, 1.8); hk = cyc(3.1, 1.9, 1.6); hy = cyc(2.1, 0.3, 1.5)
        ch["waistT"][:, 0] += env * 12 * bk; ch["sp1T"][:, 0] += env * 6 * bk; ch["hipT"][:, 0] += env * 6 * bk
        ch["sp2T"][:, 2] += env * 4 * hy
        hr = np.clip((frames - (DEATH_IMPACT - 6)) / 6.0, 0, 1)
        ch["neckT"][:, 0] += hr * HEAD_LY[0]; ch["neckT"][:, 1] += hr * HEAD_LY[1]; ch["neckT"][:, 2] += hr * HEAD_LY[2]
        ch["neckT"][:, 0] += env * 10 * hk; ch["neckT"][:, 2] += env * 9 * hy; ch["headT"][:, 0] += env * 6 * hk
        # isolated twitches after the thrash: a quick kick out and slow return
        for f, side, amp in twitches:
            pulse = np.array([0.0 if x < f - 1 else (min(1.0, (x - f + 1) / 2.0) if x < f + 1 else math.exp(-(x - f - 1) / 5.0)) for x in frames])
            ch[side + "fB"][:, 1] -= amp * 0.12 * pulse; ch[side + "fB"][:, 2] -= amp * 0.04 * pulse
            ch["waistT"][:, 0] += amp * 5 * pulse; ch["neckT"][:, 0] += amp * 6 * pulse
    c.post.append(thrash)
    CONTACTS["death"] = [("L_Foot", 0, 5), ("R_Foot", 0, 5)]
    GROUND["death"] = (DEATH_IMPACT - 2, 165, ("torso", "head", "uarm"))
    return c, "stalk", None

# =====================================================================================================
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
def regions_mask(names):
    vg = {g.index: g.name for g in MESH.vertex_groups}
    tor = {"Hip", "Pelvis", "Waist", "Spine01", "Spine02", "L_Clavicle", "R_Clavicle", "L_Thigh", "R_Thigh", "L_ThighTwist01", "R_ThighTwist01", "NeckTwist01", "NeckTwist02"}
    m = np.zeros(len(MESH.data.vertices), bool)
    for i, v in enumerate(MESH.data.vertices):
        if not v.groups: continue
        d = vg[max(v.groups, key=lambda g: g.weight).group]
        if ("uarm" in names and d in ("L_Upperarm", "R_Upperarm", "L_UpperarmTwist01", "R_UpperarmTwist01")): m[i] = True
        if ("torso" in names and d in tor) or ("head" in names and d in ("Head", "FacialBone", "L_Eye", "R_Eye")): m[i] = True
    return m
def skinned():
    dg = bpy.context.evaluated_depsgraph_get(); ev = MESH.evaluated_get(dg); me = ev.to_mesh()
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); ev.to_mesh_clear(); return co.reshape(-1, 3)
def set_act(act):
    C.reset(); C.arm.animation_data.action = act
    if hasattr(C.arm.animation_data, "action_slot") and len(act.slots): C.arm.animation_data.action_slot = act.slots[0]
def ground_fix(c, st, en, rng, passes=2):
    """lift/lower the hip so the lowest torso/head vertex rests at z=+0.004 from the impact on (2 passes: the
    body-relative limbs ride along, so the fix converges)"""
    f0, f1, regs = rng; m = regions_mask(regs); total = np.zeros(c.n + 1)
    for _ in range(passes):
        act = bpy.data.actions[c.name]; set_act(act); MESH.modifiers[0].show_viewport = True; off = np.zeros(c.n + 1)
        for f in range(f0, f1 + 1):
            bpy.context.scene.frame_set(f); off[f] = 0.006 - skinned()[m, 2].min()   # (6 mm: the decimated game mesh sat 0.9 cm under at 29 with 4)
        MESH.modifiers[0].show_viewport = False; C.arm.animation_data.action = None
        off[:f0] = 0; total += off
        print("GROUNDFIX", c.name, "offsets", np.round(off[f0:f1 + 1:6], 3).tolist())
        tot = total.copy()
        def fn(ch, frames, tot=tot): ch["hip"][:, 2] += tot
        c.post = [p for p in c.post if not getattr(p, "_gf", False)]; fn._gf = True; c.post.append(fn)
        bpy.data.actions.remove(act)
        mpb.build(c, exact_start=mpb.EXACT.get(st), exact_end=mpb.EXACT.get(en))
    if c.name == "death":
        # FIX (clip pass 2): from the end of the thrash the per-frame offsets are smoothed (9-frame mean, +3 mm so nothing sinks):
        # the raw ones jittered the hip up and down by up to 2 cm a frame under the still body and its legs, and the skin of
        # the lying under foot crept 18 cm along the floor
        k = 118; sm = np.convolve(np.pad(total, 4, mode="edge"), np.ones(9) / 9.0, mode="valid")
        w = np.clip((np.arange(c.n + 1) - (k - 6)) / 6.0, 0, 1); total = total * (1 - w) + (np.maximum(sm, total) * 0 + sm + 0.003) * w
        tot = total.copy()
        def fn(ch, frames, tot=tot): ch["hip"][:, 2] += tot
        c.post = [p for p in c.post if not getattr(p, "_gf", False)]; fn._gf = True; c.post.append(fn)
        bpy.data.actions.remove(bpy.data.actions[c.name])
        mpb.build(c, exact_start=mpb.EXACT.get(st), exact_end=mpb.EXACT.get(en))
    NOTES.setdefault(c.name, {})["groundfix_u"] = [round(float(x), 4) for x in total]

def bone_track(act, bones):
    set_act(act); n = int(round(act.frame_range[1])); out = {b: [] for b in bones}
    for f in range(n + 1):
        bpy.context.scene.frame_set(f)
        for b in bones: out[b].append(list(C.P[b].head))
    C.arm.animation_data.action = None; return out

def contacts_report(name):
    act = bpy.data.actions[name]; D = ROOT.get(name)
    keyb = {"L_Foot": ["L_Foot", "L_ToeBase"], "R_Foot": ["R_Foot", "R_ToeBase"], "L_Hand": ["L_Hand", "L_Mid3", "L_Index2"], "R_Hand": ["R_Hand", "R_Mid3", "R_Index2"]}
    tr = bone_track(act, sorted({b for v in keyb.values() for b in v} | {"Hip", "Head"}))
    rep = []
    for bone, f0, f1 in CONTACTS.get(name, []):
        per = []
        for b in keyb[bone]:
            P = np.array(tr[b][f0:f1 + 1])
            if D: P[:, 1] -= np.array(D[f0:f1 + 1])           # world = clip - d (the game moves him back by d)
            per.append(round(float(np.linalg.norm(P - P[0], axis=1).max()) * 200, 2))
        rep.append((bone, f0, f1, per))
    return rep, tr

# =====================================================================================================
t0 = time.time(); built = []
for fn in CLIPS:
    if ONLY and fn.__name__ not in ONLY: continue
    c, st, en = fn()
    CLAMP.update(CLAMPS.get(c.name, {"foot": 0.0, "hand": 0.0})); GUARD_ON["v"] = c.name == "death"; GUARD_ON["from"] = 5; GUARD_ON["ramp"] = 8
    mpb.build(c, exact_start=mpb.EXACT.get(st), exact_end=mpb.EXACT.get(en))
    if c.name in GROUND: ground_fix(c, st, en, GROUND[c.name])
    mpb.IKERR[c.name] = sorted(set(mpb.IKERR.get(c.name, [])))
    built.append(c.name); print("BUILT", c.name, c.n, "frames", round(time.time() - t0, 1), "s")
report = {"events": EVENTS, "contacts": CONTACTS, "root_motion_u": ROOT, "notes": NOTES, "ik_unreached": {}, "contact_slide_cm": {}}
for nm in built:
    report["ik_unreached"][nm] = mpb.IKERR.get(nm, [])[:40]
    rep, tr = contacts_report(nm); report["contact_slide_cm"][nm] = rep
    report.setdefault("hip_u", {})[nm] = [[round(x, 4) for x in p] for p in tr["Hip"]]
    print("CONTACTS", nm, rep); print("IKERR", nm, len(mpb.IKERR.get(nm, [])), mpb.IKERR.get(nm, [])[:60])
os.makedirs(OUT, exist_ok=True)
json.dump(report, open(os.path.join(OUT, "check_c.json" if not ONLY else "check_c_partial.json"), "w"), indent=1)
for a in list(bpy.data.actions):
    if a.name not in built: bpy.data.actions.remove(a)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "manpig_anim_c.blend"))
glb = os.path.join(OUT, "manpig_anim_c.glb")
C.export(glb)
print("EXPORTED", glb, "clips", built, round(time.time() - t0, 1), "s")
