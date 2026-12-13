# ANIM-B authoring framework for the Man Pig clips (bpy). Imported by build_anim_b.py.
# Channel-based, per-frame posing: every frame is posed from scratch (armature-space body rotations,
# 2-bone IK on the limbs with static world targets while planted, explicit hand orientation, finger
# curls), then frozen to plain local keys. Static IK targets = locked contacts by construction.
# Axes: Blender armature space, +Y forward (snout), +Z up, +X = his right. Unscaled (1 u = 0.5 m).
import sys, math
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import mp_common as C
from mathutils import Matrix, Vector, Quaternion, Euler

R = math.radians
# IK: mp_common v2 (ANIM-A) fixed ik() (effector = *Twist01 tail = Foot/Hand head, pole angles calibrated).
TW = C.TW
FING = ["Thumb", "Index", "Mid", "Ring", "Pinky"]
def ik(eff, pos, pole): C.ik(eff, pos, pole)

def freeze():
    C.upd(); final = {n: C.P[n].matrix.copy() for n in C.ORDER}
    for pb in C.P:
        for c in list(pb.constraints): pb.constraints.remove(c)
    for n in C.ORDER: C.P[n].matrix = final[n]; C.upd()
    for t in TW.values(): C.P[t].rotation_quaternion = (1, 0, 0, 0)
    C.upd()

def rotm(e):
    """armature-space rotation from (pitch X, roll Y, yaw Z) degrees: yaw @ pitch @ roll"""
    return (Matrix.Rotation(R(e[2]), 4, 'Z') @ Matrix.Rotation(R(e[0]), 4, 'X') @ Matrix.Rotation(R(e[1]), 4, 'Y'))

def rotb(n, e, s=1.0):
    if abs(e[0]) + abs(e[1]) + abs(e[2]) < 1e-9: return
    pb = C.P[n]; M = pb.matrix.copy(); h = M.translation.copy()
    pb.matrix = Matrix.Translation(h) @ rotm((e[0] * s, e[1] * s, e[2] * s)) @ Matrix.Translation(-h) @ M
    C.upd()

def orient(n, ydir, zdir):
    y = Vector(ydir).normalized(); z = Vector(zdir); z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
    M = Matrix((x, y, z)).transposed().to_4x4(); M.translation = C.P[n].matrix.translation.copy()
    C.P[n].matrix = M; C.upd()

# ---------------------------------------------------------------- channels
# name: (size, default)  -- defaults = STALK
CH = {
    "hip": (3, (0.03, 0.03, -0.04)), "hiprot": (3, (0, 0, 0)),
    "waist": (3, (-12, 0, 0)), "sp1": (3, (-6, 0, 0)), "sp2": (3, (-4, 0, 0)),
    "neck": (3, (0, 0, 0)), "head": (3, (10, 0, 0)),
    "lclav": (3, (0, 0, 0)), "rclav": (3, (0, 0, 0)),
    "lfoot": (3, (-0.17, -0.12, 0.131)), "rfoot": (3, (0.09, -0.24, 0.131)),
    "lfrot": (3, (0, 0, 0)), "rfrot": (3, (0, 0, 0)),          # foot pitch/roll/yaw (deg, armature) on top of rest-flat
    "lfpole": (3, (-0.05, 0.6, 0.35)), "rfpole": (3, (0.05, 0.6, 0.35)),   # (dx, dy, z abs)
    "lhand": (3, (-0.30, 0.06, 0.12)), "rhand": (3, (0.26, -0.02, 0.16)),
    "lhpole": (3, (-0.3, -0.5, 0.6)), "rhpole": (3, (0.3, -0.5, 0.6)),
    "lhw": (1, (0,)), "rhw": (1, (0,)),                          # 0 = hand follows forearm, 1 = explicit orientation
    "lhori": (3, (0, 0, 0)), "rhori": (3, (0, 0, 0)),            # explicit hand orientation (pitch, roll, yaw) from HAND_REF
    "lhoff": (3, (0, 0, 0)), "rhoff": (3, (0, 0, 0)),            # local wrist offset when following the forearm
    "lfing": (3, (0, 0, 0)), "rfing": (3, (0, 0, 0)),            # finger curl per segment (deg, flexion +)
    "lspread": (1, (0,)), "rspread": (1, (0,)),
    "lhl": (1, (0,)), "rhl": (1, (0,)),                          # weight: lock the hand to its canonical FOURS orientation
    "lthumb": (3, (0, 0, 0)), "rthumb": (3, (0, 0, 0)),
}
# finger shapes (curl seg1, seg2, seg3), thumb (t1, t2, t3), spread
SHAPE = {
    "REST":  ((0, 0, 0), (0, 0, 0), 0),
    "CLAW":  ((10, 25, 30), (-10, 10, 10), 6),
    "SPLAY": ((-10, 5, 5), (-20, 0, 0), 12),
    "FIST":  ((80, 90, 60), (30, 40, 30), 0),
    "PALM":  ((0, 5, 5), (-5, 0, 0), 4),
    "GRIP":  ((45, 50, 40), (15, 25, 20), 0),
    "LOOSE": ((15, 20, 15), (0, 10, 10), 2),
}
def fing(shape, side, k=None):
    """channel keys for a finger shape: returns dict of channel->value for side 'l'/'r'"""
    c, t, s = SHAPE[shape]
    return {side + "fing": c, side + "thumb": t, side + "spread": (s,)}

class Track:
    """keys: list of (frame, value) or (frame, value, 'l') (segment INTO this key is linear).
    Monotone cubic (auto-clamped-like): extremes have zero slope, no overshoot between keys."""
    def __init__(self, keys, size):
        dd = {}
        for k in keys: dd[float(k[0])] = k            # same frame keyed twice: the last one wins
        ks = sorted(dd.values(), key=lambda k: k[0])
        self.f = np.array([k[0] for k in ks], float)
        self.v = np.array([np.broadcast_to(np.array(k[1], float), (size,)) for k in ks])
        self.lin = [len(k) > 2 and k[2] == 'l' for k in ks]
    def eval(self, frames):
        f, v = self.f, self.v; n = len(f); out = np.zeros((len(frames), v.shape[1]))
        if n == 1: out[:] = v[0]; return out
        d = np.diff(v, axis=0) / np.diff(f)[:, None]
        m = np.zeros_like(v)
        for i in range(1, n - 1):
            for c in range(v.shape[1]):
                a, b = d[i - 1, c], d[i, c]
                if a * b <= 0: m[i, c] = 0
                else:
                    h0, h1 = f[i] - f[i - 1], f[i + 1] - f[i]
                    w1, w2 = 2 * h1 + h0, h1 + 2 * h0
                    m[i, c] = (w1 + w2) / (w1 / a + w2 / b)
        for j, x in enumerate(frames):
            if x <= f[0]: out[j] = v[0]; continue
            if x >= f[-1]: out[j] = v[-1]; continue
            i = np.searchsorted(f, x) - 1; h = f[i + 1] - f[i]; t = (x - f[i]) / h
            if self.lin[i + 1]: out[j] = v[i] + (v[i + 1] - v[i]) * t; continue
            m0 = m[i] if not self.lin[i] else d[i]; m1 = m[i + 1]
            h00 = 2 * t**3 - 3 * t**2 + 1; h10 = t**3 - 2 * t**2 + t; h01 = -2 * t**3 + 3 * t**2; h11 = t**3 - t**2
            out[j] = h00 * v[i] + h10 * h * m0 + h01 * v[i + 1] + h11 * h * m1
        return out

def spring(sig, freq=3.0, zeta=0.45, fps=30.0, sub=8):
    """critically-underdamped follower of a sampled signal (N,k) -> (N,k)"""
    y = sig[0].copy(); v = np.zeros_like(y); w = 2 * math.pi * freq; dt = 1.0 / fps / sub; out = np.zeros_like(sig)
    for i in range(len(sig)):
        x = sig[i]
        if i > 0:
            for _ in range(sub):
                a = w * w * (x - y) - 2 * zeta * w * v; v = v + a * dt; y = y + v * dt
        out[i] = y
    return out

def osc(frames, f0, f1, period, amp, phase=0.0):
    """sinusoid between f0..f1 with smooth window"""
    out = np.zeros(len(frames))
    for j, x in enumerate(frames):
        if f0 <= x <= f1:
            u = (x - f0) / max(1e-6, f1 - f0); win = math.sin(math.pi * u) ** 0.7
            out[j] = amp * win * math.sin(2 * math.pi * (x - f0) / period + phase)
    return out

HAND_REF = None
LAST_ERR = {}
LOCKQ = {}
def init_locks():
    C.pose_fours(); LOCKQ.update({h: C.P[h].matrix.to_quaternion() for h in ("L_Hand", "R_Hand")}); C.reset()
IKERR = {}   # set in init(): per side, explicit orientation reference (palm down, fingers forward)

def hand_ref(side):
    # fingers = local +Y; PALM = local -Z (rest fingers already flex toward -Z); flexion = NEGATIVE local X.
    # ref = fingers forward, palm down (so local +Z points up)
    return (Vector((0, 1, 0)), Vector((0, 0, 1)))

LIMB_LEN = {}
def reach(root, eff, t, k=0.985):
    """pull an IK target inside k * chain length so limbs never lock straight (IK pops / unreached targets)"""
    if root not in LIMB_LEN:
        mid = {"L_Thigh": "L_Calf", "R_Thigh": "R_Calf", "L_Upperarm": "L_Forearm", "R_Upperarm": "R_Forearm"}[root]
        r, m, e = (C.arm.data.bones[n].head_local for n in (root, mid, eff))
        LIMB_LEN[root] = (m - r).length + (e - m).length
    h = C.P[root].head; v = Vector(tuple(t)) - h; L = LIMB_LEN[root] * k
    return tuple(h + v.normalized() * L) if v.length > L else tuple(t)

def pose(ch, i):
    """build the pose of frame index i from evaluated channel arrays (dict name->(N,k))"""
    g = lambda n: ch[n][i]
    C.reset()
    hip = g("hip"); C.move("Hip", (hip[0], hip[1], hip[2]))
    rotb("Hip", g("hiprot"))
    rotb("Waist", g("waist")); rotb("Spine01", g("sp1")); rotb("Spine02", g("sp2"))
    rotb("L_Clavicle", g("lclav")); rotb("R_Clavicle", g("rclav"))
    nk = g("neck"); rotb("NeckTwist01", nk, 0.2); rotb("NeckTwist02", nk, 0.2); rotb("Head", nk, 0.6)
    rotb("Head", g("head"))
    for s, foot, root in (("l", "L_Foot", "L_Thigh"), ("r", "R_Foot", "R_Thigh"), ("l", "L_Hand", "L_Upperarm"), ("r", "R_Hand", "R_Upperarm")):
        kind = "foot" if "Foot" in foot else "hand"
        t = reach(root, foot, g(s + kind)); p = g(s + ("fpole" if kind == "foot" else "hpole"))
        ik(foot, tuple(t), (t[0] + p[0], t[1] + p[1], p[2]))
    freeze()
    global LAST_ERR
    LAST_ERR = {e: (C.P[e].head - Vector(tuple(g(s + k)))).length for e, s, k in
                (("L_Foot", "l", "foot"), ("R_Foot", "r", "foot"), ("L_Hand", "l", "hand"), ("R_Hand", "r", "hand"))}
    for s, foot in (("l", "L_Foot"), ("r", "R_Foot")):
        C.flat(foot); fr = g(s + "frot")
        if abs(fr).sum() > 1e-9:
            M = C.P[foot].matrix.copy(); h = M.translation.copy()
            C.P[foot].matrix = Matrix.Translation(h) @ rotm(fr) @ Matrix.Translation(-h) @ M; C.upd()
    for s, side, hand in (("l", "L", "L_Hand"), ("r", "R", "R_Hand")):
        off = g(s + "hoff")
        if abs(off).sum() > 1e-9:
            C.P[hand].rotation_quaternion = Euler((R(off[0]), R(off[1]), R(off[2]))).to_quaternion(); C.upd()
        w = float(g(s + "hw")[0])
        if w > 1e-6:
            nat = C.P[hand].matrix.to_quaternion()
            yd, zd = hand_ref(s); Ro = rotm(g(s + "hori")).to_3x3()
            y = (Ro @ yd).normalized(); z = Ro @ zd; z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
            exq = Matrix((x, y, z)).transposed().to_quaternion()
            if nat.dot(exq) < 0: exq.negate()
            q = nat.slerp(exq, min(1.0, w)); M = q.to_matrix().to_4x4(); M.translation = C.P[hand].matrix.translation.copy()
            C.P[hand].matrix = M; C.upd()
        wl = float(g(s + "hl")[0])
        if wl > 1e-6:
            q0 = C.P[hand].matrix.to_quaternion(); lq = LOCKQ[hand]
            if q0.dot(lq) < 0: lq = -lq
            q = q0.slerp(lq, min(1.0, wl)); M = q.to_matrix().to_4x4(); M.translation = C.P[hand].matrix.translation.copy()
            C.P[hand].matrix = M; C.upd()
        c = g(s + "fing"); th = g(s + "thumb"); sp = float(g(s + "spread")[0])
        for fi, fn in enumerate(FING):
            for seg in range(3):
                b = f"{side}_{fn}{seg + 1}"
                if fn == "Thumb": e = (-R(th[seg]), 0, 0)
                else:
                    jit = {"Index": -3, "Mid": 0, "Ring": 3, "Pinky": 6}[fn] * (abs(c[seg]) / 90.0)
                    spr = {"Index": -1.0, "Mid": 0.0, "Ring": 0.6, "Pinky": 1.2}[fn] * sp if seg == 0 else 0.0
                    e = (-R(c[seg] + jit), 0, R(spr))
                if side == "L" and fn == "Ring": continue      # unweighted chain: leave at identity
                C.P[b].rotation_quaternion = Euler(e).to_quaternion()
    for pb in C.P: pb.scale = (1, 1, 1)
    C.upd()

def key_all(frame, prevq):
    for pb in C.P:
        q = pb.rotation_quaternion.copy()
        if pb.name in prevq and prevq[pb.name].dot(q) < 0: q.negate(); pb.rotation_quaternion = q
        prevq[pb.name] = q.copy()
        pb.keyframe_insert("rotation_quaternion", frame=frame); pb.keyframe_insert("location", frame=frame)

def canon_channels(name):
    """channel values reproducing mp_common.POSES[name] (v2) exactly."""
    d = {k: v[1] for k, v in CH.items()}
    P = C.POSES[name]; w, s1, s2 = P["spine"]
    d.update(hip=P["hip"], waist=(w, 0, 0), sp1=(s1, 0, 0), sp2=(s2, 0, 0), head=(P["head"], 0, 0),
             lfoot=P["lf"], rfoot=P["rf"], lhand=P["lh"], rhand=P["rh"],
             lfpole=(-0.05, 0.6, 0.35), rfpole=(0.05, 0.6, 0.35))
    lh, rh = P["lh"], P["rh"]
    d["lhpole"] = (-0.3, -0.5, 0.6) if P["lpole"] is None else (P["lpole"][0] - lh[0], P["lpole"][1] - lh[1], P["lpole"][2])
    d["rhpole"] = (0.3, -0.5, 0.6) if P["rpole"] is None else (P["rpole"][0] - rh[0], P["rpole"][1] - rh[1], P["rpole"][2])
    return d
EXACT = {"stalk": lambda: C.pose_stalk(), "fours": lambda: C.pose_fours(), "rear": lambda: C.pose_rear()}

class Clip:
    def __init__(self, name, n, start="stalk"):
        self.name, self.n = name, n; self.keys = {}; self.base = canon_channels(start)
        self.post = []      # callables(ch, frames) to add procedural layers
        self.events = {}
    def k(self, frame, **vals):
        for c, v in vals.items():
            if c not in CH: raise KeyError(c)
            lin = False
            if isinstance(v, tuple) and len(v) == 2 and v[1] == 'l': v, lin = v[0], True
            self.keys.setdefault(c, []).append((frame, v, 'l') if lin else (frame, v))
    def pose_at(self, frame, d, **extra):
        """key a whole anchor pose (dict of channels) at frame"""
        for c, v in d.items(): self.k(frame, **{c: v})
        if extra: self.k(frame, **extra)
    def evaluate(self):
        frames = np.arange(self.n + 1, dtype=float); ch = {}
        for c, (size, dflt) in CH.items():
            ks = self.keys.get(c)
            if not ks: ch[c] = np.tile(np.array(self.base[c], float), (len(frames), 1))
            else: ch[c] = Track(ks, size).eval(frames)
        for fn in self.post: fn(ch, frames)
        return frames, ch

def build(clip, loop=False, exact_start=None, exact_end=None):
    """bake a Clip into a fake-user action named clip.name"""
    frames, ch = clip.evaluate()
    act = bpy.data.actions.new(clip.name); act.use_fake_user = True
    C.arm.animation_data.action = act; prevq = {}
    for i, f in enumerate(frames):
        if i == 0 and exact_start: exact_start(); C.yawfix()
        elif i == len(frames) - 1 and exact_end: exact_end(); C.yawfix()
        else:
            pose(ch, i); C.yawfix()          # v3: the yaw fix (mp_common.YAW); after_pose blends in already-turned keys
            if getattr(clip, "after_pose", None): clip.after_pose(i)
            for e, v in LAST_ERR.items():
                if v > 0.004: IKERR.setdefault(clip.name, []).append((int(f), e, round(v, 3)))
        key_all(int(f), prevq)
    act.frame_range = (0, clip.n)
    C.arm.animation_data.action = None
    return act, ch
