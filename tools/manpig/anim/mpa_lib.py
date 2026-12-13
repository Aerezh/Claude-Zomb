# ANIM-A helper library for the Man Pig clip builder (build_anim_a.py). Blender armature space, unscaled:
# +Y forward, +Z up, +X = his right. Every frame is built procedurally from a canonical pose (mp_common.POSES)
# plus offsets (body rotations, IK targets for the four limbs, wrist/finger shapes), frozen to plain local
# keys and keyed on every bone. Planted limbs are given as world contacts and converted to body space with
# the clip's authoring motion, so contacts lock by construction.
import sys, math
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import mp_common as C
from mathutils import Matrix, Vector, Quaternion

# ---------------------------------------------------------------- curves
class Cv:
    """Smooth key curve (cubic Hermite, auto-clamped tangents like Blender: flat at extrema).
    keys: [(frame, value)], value scalar or tuple. period: loop length (keys at f >= period are dropped,
    the curve wraps so velocity is continuous across the seam). A key value may be ('L', v) = linear in/out."""
    def __init__(s, keys, period=None):
        ks = sorted(keys, key=lambda k: k[0])
        s.scalar = not isinstance(ks[0][1], (tuple, list))
        f = [float(k[0]) for k in ks]; v = [np.atleast_1d(np.array(k[1], float)) for k in ks]
        if period:
            pr = [(a, b) for a, b in zip(f, v) if a < period - 1e-9]
            f = [a - period for a, _ in pr] + [a for a, _ in pr] + [a + period for a, _ in pr]
            v = [b for _, b in pr] * 3
        s.f = np.array(f); s.v = np.array(v); n = len(f); s.m = np.zeros_like(s.v)
        for i in range(n):
            if i == 0 or i == n - 1: continue
            d0 = (s.v[i] - s.v[i - 1]) / (s.f[i] - s.f[i - 1]); d1 = (s.v[i + 1] - s.v[i]) / (s.f[i + 1] - s.f[i])
            m = (s.v[i + 1] - s.v[i - 1]) / (s.f[i + 1] - s.f[i - 1])
            m = np.where(d0 * d1 <= 0, 0.0, m)
            # clamp to avoid overshoot (Fritsch-Carlson style)
            m = np.where(np.abs(m) > 3 * np.minimum(np.abs(d0), np.abs(d1)), np.sign(m) * 3 * np.minimum(np.abs(d0), np.abs(d1)), m)
            s.m[i] = m
        s.period = period
    def __call__(s, x):
        if s.period: x = x % s.period
        f, v, m = s.f, s.v, s.m
        if x <= f[0]: r = v[0]
        elif x >= f[-1]: r = v[-1]
        else:
            i = int(np.searchsorted(f, x) - 1); h = f[i + 1] - f[i]; t = (x - f[i]) / h
            h00 = 2 * t**3 - 3 * t**2 + 1; h10 = t**3 - 2 * t**2 + t; h01 = -2 * t**3 + 3 * t**2; h11 = t**3 - t**2
            r = h00 * v[i] + h10 * h * m[i] + h01 * v[i + 1] + h11 * h * m[i + 1]
        return float(r[0]) if s.scalar else tuple(float(a) for a in r)

def trav2(x, y, hx, hy):
    """travelling clips (walk, charge_run, walk_back): a limb target whose stride slides along +Y about its stance
    home (hx, hy). Returned in the authoring frame so that after C.yawfix() the home turns with the body and the
    stride (the contact's slide) still runs exactly along the travel line."""
    d = C.YAW_INV3 @ Vector((x - hx, y - hy, 0.0))
    return hx + d.x, hy + d.y

def lerp(a, b, t):
    if isinstance(a, (tuple, list)): return tuple(x + (y - x) * t for x, y in zip(a, b))
    return a + (b - a) * t
def sstep(t): t = min(1.0, max(0.0, t)); return t * t * (3 - 2 * t)
def add(*vs):
    vs = [v for v in vs if v is not None]
    return tuple(sum(c) for c in zip(*vs))
def sc(v, k): return tuple(x * k for x in v)
def pulse(f, at, rise, fall, amp=1.0):
    """0 -> amp at frame `at` (smooth rise over `rise` frames) -> 0 over `fall` frames."""
    if f < at - rise or f > at + fall: return 0.0
    if f <= at: return amp * sstep((f - (at - rise)) / rise) if rise > 0 else amp
    return amp * (1 - sstep((f - at) / fall)) if fall > 0 else 0.0

# ---------------------------------------------------------------- finger shapes (local X curl, deg, offsets from rest)
SH = {"rest": (0, 0, 0), "claw": (10, 25, 30), "splay": (-10, 5, 5), "fist": (80, 90, 60), "palm": (0, 5, 5),
      "grip": (45, 50, 40), "loose": (6, 12, 14)}
def shape(a, b=None, t=0.0):
    A = SH[a] if isinstance(a, str) else a
    if b is None: return tuple(A)
    B = SH[b] if isinstance(b, str) else b
    return lerp(tuple(A), tuple(B), t)

# ---------------------------------------------------------------- rig access
P = None; REST = None
FING = ["Index", "Mid", "Ring", "Pinky"]
def init(src):
    global P
    C.load(src); P = C.P
    import meshcheck as M; M.init()
    return C.arm

def rot3(n, r, pitch=True):
    """armature-space rotations about the bone head: r=(pitch about X, roll about Y, yaw about Z) deg."""
    if r is None: return
    p, ro, y = r
    if pitch and p: C.rot(n, 'X', p)
    if ro: C.rot(n, 'Y', ro)
    if y: C.rot(n, 'Z', y)

def clav(side, r):
    """r=(lift, fwd, 0): lift = shoulder up (deg), fwd = shoulder forward (deg)."""
    if r is None: return
    lift, fwd = r[0], r[1]
    s = 1 if side == "L" else -1
    if lift: C.rot(side + "_Clavicle", 'Y', s * lift)
    if fwd: C.rot(side + "_Clavicle", 'Z', -s * fwd)

FOOT_AX = {}   # rest lateral (pitch) axis of each foot, armature space
def foot_axes():
    for s in "LR":
        FOOT_AX[s] = C.REST[s + "_Foot"].to_3x3().col[0].normalized()

def foot_rot(side, pitch, yaw):
    """Foot rotation (armature space) = Rz(yaw) @ R(foot lateral axis, pitch) applied to the REST orientation."""
    R = Matrix.Rotation(math.radians(yaw), 3, 'Z') @ Matrix.Rotation(math.radians(pitch), 3, FOOT_AX[side])
    return R

TOE_OFF = {}   # ankle - toe pivot in rest orientation. Pivot = ToeBase head + 0.7 (tail - head): the toe tips on
TOE_K = 0.9   # the floor, so a heel-up roll about it never pushes the toes into the floor.
def toe_offsets():
    """AUDIT: the roll pivot is the CLAW TIPS on the floor: the foot vertex that is lowest when the foot is pitched heel-up
    by ROLL_MAX (26 deg, the largest planted roll), so no vertex goes under it for any roll 0..26 deg. It was ToeBase head + 0.9 (tail - head), which is 4 cm BELOW the floor (the toe bone points
    down): every heel-up roll swung the claws down through the floor and dragged them (walk push-off: 1.9 cm deep,
    16 cm of scrape)."""
    import meshcheck as M
    co = np.array([v.co[:] for v in M.me.data.vertices])
    for s in "LR":
        p = co[M.part(s, "foot")]
        fwd = C.REST[s + "_ToeBase"].to_3x3().col[1].copy(); fwd.z = 0; fwd.normalize()
        th = math.radians(26.0); sup = p[:, 2] * math.cos(th) - (p[:, :2] @ np.array(fwd.xy)) * math.sin(th)
        tip = p[int(np.argmin(sup))].copy(); tip[2] = 0.0
        TOE_OFF[s] = C.REST[s + "_Foot"].translation - Vector(tuple(tip))

def ankle_from_toe(side, toe, pitch, yaw):
    """Ankle position when the toe (ToeBase head) is at `toe` and the foot has (pitch, yaw)."""
    return tuple(Vector(toe) + foot_rot(side, pitch, yaw) @ TOE_OFF[side])

def toe_from_ankle(side, ank, pitch=0.0, yaw=0.0):
    return tuple(Vector(ank) - foot_rot(side, pitch, yaw) @ TOE_OFF[side])

# ---------------------------------------------------------------- frame builder
LOCK = {}     # (clip, side, frame) -> hand rotation (3x3) captured at a strike frame
GZ = {}       # (clip, side, frame) -> wrist dz that puts the hand mesh at GOAL
GOAL = 0.003
CUR = [None]  # current clip object
LAST_O = [None]  # offsets of the last (final, after ground snaps) build

def strip(o):
    return {k: v for k, v in o.items() if not (k.endswith("hlock") or k.endswith("hgz"))}

def build(base, o):
    """Build one frame: canonical `base` pose + offsets dict `o` (missing keys = zero). Same op order as
    mp_common.build_pose, so all-zero offsets reproduce the canonical pose."""
    d = C.POSES[base]; g = o.get
    # resolve hand locks / ground offsets first (they need their own builds)
    for s in "LR":
        lk = g(s.lower() + "hlock")
        if lk and (CUR[0].name, s, lk[0]) not in LOCK:
            fs = lk[0]
            if isinstance(fs, str): C.build_pose(C.POSES[fs])          # lock to a canonical pose's hand
            else:
                b2, o2 = CUR[0].pose(fs); o2 = strip(o2); build(b2, o2)
            LOCK[(CUR[0].name, s, fs)] = P[s + "_Hand"].matrix.to_3x3().copy()
        gz = g(s.lower() + "hgz")
        if gz is not None and (CUR[0].name, s, gz) not in GZ:
            b2, o2 = CUR[0].pose(gz); o2 = strip(o2)
            build(b2, o2)
            import meshcheck as M
            GZ[(CUR[0].name, s, gz)] = GOAL - M.part_min(s, "hand")
    for pb in P: pb.scale = (1, 1, 1)
    C.reset()
    LAST_O[0] = o
    C.move("Hip", add(d["hip"], g("hip", (0, 0, 0))))
    hr = g("hipr")
    if hr:
        if hr[2]: C.rot("Hip", 'Z', hr[2])
        if hr[0]: C.rot("Hip", 'X', hr[0])
        if hr[1]: C.rot("Hip", 'Y', hr[1])
    for bone, key, bp in (("Waist", "waist", d["spine"][0]), ("Spine01", "sp1", d["spine"][1]), ("Spine02", "sp2", d["spine"][2])):
        r = g(key, (0, 0, 0)); C.rot(bone, 'X', bp + r[0]); rot3(bone, r, pitch=False)
    rot3("NeckTwist01", g("nk1")); rot3("NeckTwist02", g("nk2"))
    r = g("head", (0, 0, 0)); C.rot("Head", 'X', d["head"] + r[0]); rot3("Head", r, pitch=False)
    clav("L", g("clL")); clav("R", g("clR"))
    # legs: custom poles follow the foot yaw (knee over the toes)
    for s in "LR":
        ank = g(s.lower() + "f") or d[s.lower() + "f"]
        fy = (g(s.lower() + "fr") or (0, 0))[1]
        kx = -0.05 if s == "L" else 0.05
        off = Matrix.Rotation(math.radians(fy), 3, 'Z') @ Vector((kx, 0.6, 0))
        # AUDIT: the knee pole stays >= 0.219 u above a lifted ankle (a foot swung up near the fixed 0.35 pole flipped the
        # knee: charge_run L thigh 100 deg in one frame); unchanged for a planted foot (ankle z 0.131)
        pole = (ank[0] + off.x, ank[1] + off.y, max(0.35 + (g("kneez") or 0), ank[2] + 0.219))
        C.ik(s + "_Foot", ank, pole)
    lh = list(g("lh") or d["lh"]); rh = list(g("rh") or d["rh"])
    for s, h in (("L", lh), ("R", rh)):
        gz = g(s.lower() + "hgz")
        if gz is not None: h[2] += GZ[(CUR[0].name, s, gz)]
    C.arms(tuple(lh), tuple(rh), g("lpole") or d["lpole"], g("rpole") or d["rpole"])
    C.freeze()
    for s in "LR":
        fr = g(s.lower() + "fr")
        if fr and (fr[0] or fr[1]):
            M = P[s + "_Foot"].matrix.copy(); R = (foot_rot(s, fr[0], fr[1]) @ C.REST[s + "_Foot"].to_3x3()).to_4x4()
            R.translation = M.translation; P[s + "_Foot"].matrix = R; C.upd()
        else:
            C.flat(s + "_Foot")
    for s in "LR":
        k = s.lower()
        w = g(k + "hw")                         # wrist local (flex X, deviation Z, twist Y) deg
        if w and any(w):
            q = Quaternion((1, 0, 0), math.radians(w[0])) @ Quaternion((0, 0, 1), math.radians(w[1])) @ Quaternion((0, 1, 0), math.radians(w[2]))
            P[s + "_Hand"].rotation_quaternion = P[s + "_Hand"].rotation_quaternion @ q; C.upd()
        lk = g(k + "hlock")                     # (strike frame, weight, extra yaw deg)
        if lk and lk[1] > 0:
            R0 = LOCK[(CUR[0].name, s, lk[0])]
            if len(lk) > 2 and lk[2]: R0 = Matrix.Rotation(math.radians(lk[2]), 3, 'Z') @ R0
            M = P[s + "_Hand"].matrix.copy(); q = M.to_quaternion().slerp(R0.to_quaternion(), lk[1])
            N = q.to_matrix().to_4x4(); N.translation = M.translation; P[s + "_Hand"].matrix = N; C.upd()
        cu = g(k + "fing")
        if cu:
            for fn in FING:
                for i in range(3):
                    P["%s_%s%d" % (s, fn, i + 1)].rotation_quaternion = Quaternion((1, 0, 0), math.radians(cu[i]))
            th = g(k + "thumb") or (cu[0] * 0.4, cu[1] * 0.4, cu[2] * 0.4)
            for i in range(3):
                P["%s_Thumb%d" % (s, i + 1)].rotation_quaternion = Quaternion((1, 0, 0), math.radians(th[i]))
    C.upd()
    # ground snap: planted hands whose finger shape changes keep their lowest point on the floor
    import meshcheck as M
    for s in "LR":
        k = s.lower()
        if g(k + "hsnap"):
            m = M.part_min(s, "hand")
            o2 = dict(o); n = o2.pop(k + "hsnap")
            n = 3 if n is True else int(n)
            if n > 1: o2[k + "hsnap"] = n - 1          # iterate: the wrist move can change the arm and the hand's lowest point
            if abs(GOAL - m) > 4e-4:
                h = list(o2.get(k + "h") or d[k + "h"]); h[2] += GOAL - m; o2[k + "h"] = tuple(h)
                if k + "hgz" in o2: h[2] += GZ[(CUR[0].name, s, o2.pop(k + "hgz"))]; o2[k + "h"] = tuple(h)
                return build(base, o2)

# ---------------------------------------------------------------- keying / measurement
LAST_Q = {}
def fix_signs():
    """keep quaternion signs continuous frame to frame (no 360 deg flips between samples)."""
    for pb in P:
        q = pb.rotation_quaternion.copy()
        lq = LAST_Q.get(pb.name)
        if lq is not None and lq.dot(q) < 0: q.negate(); pb.rotation_quaternion = q
        LAST_Q[pb.name] = q.copy()

TRACK = ["L_ToeBase", "R_ToeBase", "L_Foot", "R_Foot", "L_Hand", "R_Hand", "L_Mid1", "R_Mid1", "L_Index1", "R_Index1", "Hip", "Head"]
def snapshot():
    import meshcheck as M
    heads = {n: tuple(P[n].head) for n in TRACK}
    for sd in "LR":
        pb = P[sd + "_ToeBase"]; heads[sd + "_toe"] = tuple(pb.head + TOE_K * (pb.tail - pb.head))
    mins = M.mins()
    return heads, mins

def pose_matrices():
    return {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in P}
