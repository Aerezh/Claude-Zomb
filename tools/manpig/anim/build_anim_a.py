# ANIM-A clip builder (Man Pig locomotion, idle and reaction set).
# usage: python3 -I -B build_anim_a.py <manpig_decoded.glb> <out dir> [clip,clip,...]
# Writes <out>/manpig_anim_a.glb (+ clips_a.glb copy), <out>/manpig_anim_a.blend, <out>/report_a.json.
# Every clip is authored procedurally, frame by frame, on the decoded rig (see mpa_lib.py), keyed on every
# bone at every frame (30 fps, keys from frame 0), in place (no net root travel).
import sys, os, math, json, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
from mathutils import Vector, Matrix, Quaternion
import mpa_lib as L
from mpa_lib import Cv, lerp, sstep, add, sc, pulse, shape
import mp_common as C
import meshcheck as M

SRC, OUT = sys.argv[1], sys.argv[2]
ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] else None
L.init(SRC); L.foot_axes(); L.toe_offsets()
PS = C.POSES

def V3(t): return Vector(t)

class Clip:
    name = ""; N = 0; loop = False; base = "stalk"; motion = None
    anchors = {}; contacts = []; events = {}; additive = False
    def pose(self, f): return self.base, {}
    def world(self, f, p):
        """body-space point -> world under the authoring motion."""
        m = self.motion
        if m is None: return Vector(p)
        if m[0] == "fwd": return Vector(p) + Vector((0, m[1] * f, 0))
        if m[0] == "yaw": return Matrix.Rotation(math.radians(self.yaw(f)), 3, 'Z') @ Vector(p)
        return Vector(p)
    def body(self, f, w):
        """world point -> body space."""
        m = self.motion
        if m is None: return tuple(w)
        if m[0] == "fwd": return tuple(Vector(w) - Vector((0, m[1] * f, 0)))
        if m[0] == "yaw": return tuple(Matrix.Rotation(math.radians(-self.yaw(f)), 3, 'Z') @ Vector(w))
    def yaw(self, f): return 0.0

CLIPS = []
def clip(cls): CLIPS.append(cls()); return cls

# ============================================================== helpers for gaits
def stance_swing(f, strike, lift, N, p_strike_w, p_next_w, lift_h, clip, ease_in=0.5):
    """Generic limb path. World contact at p_strike_w from `strike` to `lift` (cyclic in N), then a swing arc to
    p_next_w (= next strike world point). Returns (body pos, phase 'st'/'sw', u in [0,1])."""
    ln = (lift - strike) % N; ff = (f - strike) % N
    if ff <= ln:
        return clip.body(f, p_strike_w), "st", ff / ln if ln else 0
    sw = N - ln; u = (ff - ln) / sw
    # swing in world from lift point to next strike point; done in body space so it moves with the body
    f_l = strike + ln; f_n = strike + N
    a = Vector(clip.body(f_l, p_strike_w)); a = a  # body pos at lift
    b = Vector(clip.body(f_n, p_next_w))           # body pos at next strike
    s = sstep(u) * (1 - ease_in) + u * ease_in if False else u * u * (3 - 2 * u)
    p = a.lerp(b, s)
    p.z += lift_h * math.sin(math.pi * u) ** 1.2
    return tuple(p), "sw", u

def herm(p0, p1, m0, m1, u):
    h00 = 2 * u**3 - 3 * u**2 + 1; h10 = u**3 - 2 * u**2 + u; h01 = -2 * u**3 + 3 * u**2; h11 = u**3 - u**2
    return h00 * p0 + h10 * m0 + h01 * p1 + h11 * m1

def gait(f, N, v, strike, st, ys, lift_h, slip=0.0, slip_frames=0, soft=False, k_swing=None, soft_k=0.12):
    """Straight-line gait limb (body-space Y and lift Z). Planted from `strike` for `st` frames (body y goes
    ys -> ys - v*st, i.e. locked in world under forward motion v/frame), optionally followed by `slip_frames`
    of drag where the contact slides `slip` u forward in world. Then a Hermite swing back to ys whose end
    velocities match the stance (world velocity continuous). Returns (y, dz, phase, u)."""
    ff = (f - strike) % N
    if ff <= st: return ys - v * ff, 0.0, "st", ff / st
    ye = ys - v * st
    if ff <= st + slip_frames:
        k = (ff - st) / slip_frames; return ye - v * (ff - st) + slip * sstep(k), 0.0, "drag", k
    t0 = st + slip_frames; yl = ye - v * slip_frames + slip; S = N - t0; u = (ff - t0) / S
    if k_swing is None: y = herm(yl, ys, -v * S * 0.5, -v * S, u)
    else:
        k0, k1 = k_swing if isinstance(k_swing, tuple) else (k_swing, k_swing)
        y = herm(yl, ys, -v * S * k0, -v * S * k1, u)   # FIX (charge_run): softer swing tangents (the full touch-down
    # velocity overshot the swing 0.12 u past the strike point: the hind feet came forward under the chest)
    if soft:   # AUDIT (walk): eased lift-off (the sin(pi u^0.8)^0.7 profile lifts 7 cm in the first swing frame: arm pops)
        # FIX: 0.2 -> 0.12 (the walk's L knuckles dragged 2.8 cm); the exponent rises to 1.1 over the landing half (sin^0.7 has
        # an infinite slope at the strike: the hand dropped the last few cm in one frame and the elbow popped)
        ex = 0.7 + 0.8 * max(0.0, u - 0.5) if soft_k <= 0.12 else 0.7     # (walk only: the run's fore strike wants the old drop)
        return y, lift_h * math.sin(math.pi * u ** 0.8) ** ex * sstep(u / soft_k), "sw", u
    return y, lift_h * math.sin(math.pi * u ** 0.8) ** 0.7, "sw", u

# ============================================================== WALK (loop 32, 0.70 u/s, crutch-stalk)
@clip
class Walk(Clip):
    name = "walk"; N = 32; loop = True; base = "stalk"; motion = ("fwd", 0.7 / 30)
    events = {"foot_l": 0, "hand_r": 4, "foot_r": 16, "hand_l": 20}
    contacts = [("lf", 0, 20), ("rf", 16, 36), ("rh", 4, 13), ("lh", 20, 32)]
    V = 0.7 / 30; FST = 20; HST = 14
    FY = -0.165; HYL = 0.19; HYR = 0.05
    # AUDIT: hand homes given AFTER the yaw fix (were x -0.15 / 0.22, y HYL / HYR in the authoring frame = (-0.225, 0.090) /
    # (0.166, 0.153) after it: the R hand planted under the snout (R hand/forearm through the R shin and foot), the L forearm
    # lay on the L thigh and shin)
    HOME = {"L": (-0.31, 0.20), "R": (0.325, 0.225)}
    def home(s, side):
        h = s.HOME[side]; p = C.YAW_INV3 @ V3((h[0], h[1], 0.0)); return p.x, p.y
    def __init__(s):
        T = 32
        s.hz = Cv([(0, -0.006), (2, -0.02), (10, 0.012), (16, -0.006), (18, -0.02), (26, 0.012)], T)
    def foot(s, f, side):
        strike = 0 if side == "L" else 16
        ys = s.FY + s.V * s.FST / 2
        y, dz, ph, u = gait(f, 32, s.V, strike, s.FST, ys, 0.04)
        x = PS["stalk"][side.lower() + "f"][0]
        x, y = L.trav2(x, y, x, s.FY)
        # toe roll in the last 4 stance frames (heel peels up about the toe), swing pitch back to flat
        ff = (f - strike) % 32
        if ph == "st" and ff >= s.FST - 4:
            k = (ff - (s.FST - 4)) / 4.0; pitch = -20 * sstep(k)     # FIX: toe-off roll -26 -> -20 (the L ankle twisted 50 deg at lift-off)
            toe = L.toe_from_ankle(side, (x, y, 0.131))
            ank = L.ankle_from_toe(side, toe, pitch, 0)
            return ank, (pitch, 0)
        if ph == "sw":
            pitch = -20 * (1 - sstep(u / 0.55)) + 6 * pulse(u, 0.75, 0.2, 0.25)
            # AUDIT: the swing is placed by the claw tips (lifted dz), continuing the toe-off roll exactly (the old ankle
            # path jumped at lift-off and dragged the claws 10 cm along the floor), and arcs 3.5 cm inward mid-swing so
            # the hind foot passes inside the planted hand
            inw = 0.035 * math.sin(math.pi * u) * (1 if side == "L" else -1)
            d = C.YAW_INV3 @ V3((inw, 0, 0)); x += d.x; y += d.y
            toe = L.toe_from_ankle(side, (x, y, 0.131)); toe = (toe[0], toe[1], toe[2] + dz)
            return L.ankle_from_toe(side, toe, pitch, 0), (pitch, 0)
        return (x, y, 0.131), (0, 0)
    def hand(s, f, side):
        # AUDIT: R stance 9 -> 7 f (lifts at 11, before the R hind foot passes it), L knuckle drag 0.02 u -> 0 (it slid 3.4 cm)
        if side == "R": strike, st, slip, sf = 4, 7, 0.0, 0
        else: strike, st, slip, sf = 20, 12, 0.0, 4
        x, yc = s.home(side)
        ys = yc + s.V * st / 2
        y, dz, ph, u = gait(f, 32, s.V, strike, st, ys, 0.10 if side == "L" else 0.13, slip, sf, soft=True)   # FIX: R hand lifts higher over the R hind foot
        k = side.lower()
        o = {}
        if ph in ("st", "drag"):
            o[k + "hlock"] = (strike, 1.0); fing = shape("fist")
        else:
            o[k + "hlock"] = (strike, max(0.0, 1 - u / 0.25, sstep((u - 0.75) / 0.25)))   # AUDIT: eases back into the lock (it snapped at the strike)
            fing = shape("fist", "loose", sstep((u - 0.3) / 0.25)) if u < 0.6 else shape("loose", "fist", sstep((u - 0.6) / 0.25))
            o[k + "hw"] = (12 * math.sin(math.pi * u), 0, 0)      # fingers trail, wrist flexes in swing
        o[k + "hgz"] = strike
        x, y = L.trav2(x, y, x, yc)
        o[k + "h"] = (x, y, 0.20 + dz); o[k + "fing"] = fing
        # FIX: explicit elbow poles, out and back, at the plants (the arms are nearly straight there: the elbows flipped 15-33 deg)
        if side == "L":
            pw = 1.0 if ph in ("st", "drag") else max(0.0, 1 - u / 0.3, sstep((u - 0.6) / 0.4))   # (mid-swing: the default pole)
            pp = C.YAW_INV3 @ V3((-0.45, -0.35, 0.0))
            o["lpole"] = lerp((x - 0.3, y - 0.5, 0.6), (x + pp.x, y + pp.y, 0.6), pw)
        return o
    def pose(s, f):
        T = 32; w = 2 * math.pi / T
        hz = s.hz(f); hzl = s.hz(f - 2)
        # AUDIT: clL lower/further forward than before ((3 cos - 3, 4 cos)) so the L arm reaches its wider, further-forward hand
        yawp = -5 * math.cos(w * f)
        o = dict(hip=(-0.012 * math.cos(w * (f - 10)), 0, hz - 0.016), hipr=(-2, 2.5 * math.cos(w * (f - 9)), yawp),
                 waist=(-8 - 70 * hzl, 0, 4 * math.cos(w * f)), sp1=(0, 3, 3 * math.cos(w * f)),   # FIX: sp1 rolled 3 deg (lowers the high R shoulder: the R arm locked straight at its plant)
                 sp2=(0, 2 + 5 * math.cos(w * (f - 6)), 2 * math.cos(w * f)),
                 head=(-8 + 2 * pulse(f % 16, 2, 1, 4) - 60 * s.hz(f - 3), -2 * math.cos(w * (f - 7)), -3.5 * math.cos(w * (f - 2))),
                 nk1=(-2, 0, 0),
                 clL=(3 * math.cos(w * (f - 22)) - 7, 7 + 6 * math.cos(w * (f - 20))), clR=(-15 - 5 * math.cos(w * (f - 8)), 6 + 4 * math.cos(w * (f - 4))))
        for side in "LR":
            ank, fr = s.foot(f, side); o[side.lower() + "f"] = ank; o[side.lower() + "fr"] = fr
            o.update(s.hand(f, side))
        return "stalk", o

def track(cl, f, segs, lift_h, ease=True):
    """Limb on a list of world stance segments [(f0, f1, W, yaw_w)], swinging between them (lerp in world +
    sine lift, then converted to body). Returns (body pos, body yaw, phase, u, seg index)."""
    for i, (a, b, W, yw) in enumerate(segs):
        if a <= f <= b: return cl.body(f, W), yw - cl.yaw(f), "st", 0.0, i
    for i in range(len(segs) - 1):
        a0, b0, W0, y0 = segs[i]; a1, b1, W1, y1 = segs[i + 1]
        if b0 < f < a1:
            u = (f - b0) / (a1 - b0); k = sstep(u)
            Wp = Vector(W0).lerp(Vector(W1), k); Wp.z += lift_h * math.sin(math.pi * u)
            return cl.body(f, tuple(Wp)), lerp(y0, y1, k) - cl.yaw(f), "sw", u, i
    raise ValueError("no segment at %s" % f)

# ============================================================== TURN LEFT / RIGHT (24 f, yaw +-90 linear)
class Turn(Clip):
    N = 24; base = "stalk"; anchors = {0: "stalk", 24: "stalk"}
    events = {"hand_in": 8, "foot_out": 12, "foot_in": 18, "hand_out": 22}
    def __init__(s):
        s.motion = ("yaw", 0); d = s.d
        st = PS["stalk"]
        Rz = lambda a, p: tuple(Matrix.Rotation(math.radians(a), 3, 'Z') @ Vector(p))
        IN, OUT = ("L", "R") if d > 0 else ("R", "L")
        s.IN, s.OUT = IN, OUT
        ini = lambda k: tuple(st[k]); fin = lambda k: Rz(90 * d, st[k])
        mid = lambda k, a: Rz(a * d, st[k])
        hi, ho, fi, fo = IN.lower() + "h", OUT.lower() + "h", IN.lower() + "f", OUT.lower() + "f"
        # AUDIT: the inside hand's mid-turn plant is 30 % further out and lifts at 15 (was 17: the body turned past it and
        # pulled the R upper arm into the mane) (it landed on the inside foot, turn_right R hand
        # through the R foot/shin 8-14); the outside hand lifts at 4 in both turns (was 9 / 6) and the outside foot at 6
        # (was 4), so the hand is up and away before the foot swings past it (turn_left R hand through the R foot 8-12)
        wide = lambda p, k: (p[0] * k, p[1] * k, p[2])
        s.segs = {
            hi: [(0, 2, ini(hi), 0), (8 if d > 0 else 9, 15 if d > 0 else 13, wide(mid(hi, 48), 1.3 if d > 0 else 1.32), 48 * d), (22, 24, fin(hi), 90 * d)],   # FIX: turn_right's R hand plants wider and lifts at 13 (the R upper arm met the mane at 14-15)
            fo: [(0, 6, ini(fo), 0), (12, 24, fin(fo), 90 * d)],
            fi: [(0, 12, ini(fi), 0), (18, 24, fin(fi), 90 * d)],
            ho: [(0, 4, ini(ho), 0), (20, 24, fin(ho), 90 * d)],
        }
        s.contacts = [(hi, 0, 2), (hi, 8, 15), (fo, 0, 6), (fo, 12, 24), (fi, 0, 12), (fi, 18, 24), (ho, 0, 4), (ho, 20, 24)]
    def yaw(s, f): return 3.75 * s.d * min(24, max(0, f))
    def pose(s, f):
        d = s.d
        lead = Cv([(0, 0), (3, 1), (12, 0.8), (20, 0.25), (24, 0)])(f)
        sh = Cv([(0, 0), (6, 1), (14, 0.7), (21, 0.1), (24, 0)])(f)
        settle = pulse(f, 22.5, 2.5, 1.5)
        o = dict(head=(-3 * lead, 4 * d * lead, 12 * d * lead), nk2=(0, 0, 8 * d * lead), nk1=(-2 * lead, 0, 4 * d * lead),
                 sp2=(0, 3 * d * sh, 6 * d * sh), sp1=(0, 0, 4 * d * sh), waist=(-3 * sh, 0, 2 * d * sh),
                 hip=(-0.02 * d * sh, 0.0, -0.012 * settle - 0.01 * sh), hipr=(0, -2 * d * sh, 0))
        for k, segs in s.segs.items():
            pos, yb, ph, u, i = track(s, f, segs, 0.05 if k.endswith("f") else 0.08)
            side = k[0].upper()
            if k.endswith("f"):
                o[k] = (pos[0], pos[1], 0.131 + (pos[2] - (segs[0][2][2] if True else 0))) if ph == "sw" else (pos[0], pos[1], 0.131)
                if ph == "sw" and k == s.IN.lower() + "f":   # FIX: the inside foot's swing arcs 4 cm outboard (turn_right's legs met at the knees 14-15)
                    dd = C.YAW_INV3 @ V3(((-0.04 if side == "L" else 0.04) * math.sin(math.pi * u), 0, 0))   # (body frame)
                    o[k] = (o[k][0] + dd.x, o[k][1] + dd.y, o[k][2])
                o[k + "r"] = (-14 * math.sin(math.pi * u) if ph == "sw" else 0, yb)
            else:
                z0 = PS["stalk"][k][2]
                o[k] = (pos[0], pos[1], (z0 + (pos[2] - segs[0][2][2])) if ph == "sw" else z0)
                if ph == "st":
                    a = segs[i][0]
                    if i == len(segs) - 1:      # final plant: already in the STALK hand orientation of frame 24
                        o[k[0] + "hlock"] = ("stalk", 1.0, -(s.yaw(f) - s.yaw(24)))
                    elif i == 0:
                        o[k[0] + "hlock"] = ("stalk", 1.0, -s.yaw(f))
                    else:
                        o[k[0] + "hlock"] = (a, 1.0, -(s.yaw(f) - s.yaw(a)))
                    o[k[0] + "fing"] = shape("palm", "rest", 0) if (k == s.OUT.lower() + "h" and 3 <= f <= 8) else shape("rest")
                else:
                    # AUDIT: fingers leave/arrive at the stance shape (rest), the hand eases into the next plant's lock
                    # (lift-off/landing popped the wrist 15-23 deg and the fingers 18-23 deg in one frame)
                    o[k[0] + "fing"] = shape("rest", "claw", math.sin(math.pi * u))
                    o[k[0] + "hw"] = (10 * math.sin(math.pi * u), 0, 0)
                    if u < 0.5: o[k[0] + "hlock"] = (segs[i][0], 1 - sstep(u / 0.45), -(s.yaw(f) - s.yaw(segs[i][0])))
                    else:
                        j = i + 1; wl = sstep((u - 0.55) / 0.45)
                        if j == len(segs) - 1: o[k[0] + "hlock"] = ("stalk", wl, -(s.yaw(f) - s.yaw(24)))
                        else: o[k[0] + "hlock"] = (segs[j][0], wl, -(s.yaw(f) - s.yaw(segs[j][0])))
        # outside hand shoves the body round: a palm push 10-13 (hand flattens, shoulder drives)
        if True:
            k = s.OUT.lower()
            push = pulse(f, 8, 3, 3)
            o["cl" + s.OUT] = (-6 * push, 5 * push)
        return "stalk", o

@clip
class TurnLeft(Turn):
    name = "turn_left"; d = 1
@clip
class TurnRight(Turn):
    name = "turn_right"; d = -1

# ============================================================== CHARGE RUN (loop 12, 4.875 u/s rotary gallop on FOURS)
@clip
class ChargeRun(Clip):
    name = "charge_run"; N = 12; loop = True; base = "fours"; motion = ("fwd", 4.875 / 30)
    events = {"hind_l": 0, "hind_r": 2, "fore_l": 5, "fore_r": 7}     # FIX: transverse sequence (was rotary R 5, L 7)
    contacts = [("lf", 0, 2), ("rf", 2, 4), ("lh", 5, 7), ("rh", 7, 9)]
    # FIX (clip pass 2): a longer base and less tuck. Stance 3 -> 2 f (each contact sweeps 0.33 u, not 0.49), the hind
    # homes 0.08 u further back and the fore homes 0.08-0.09 u further forward, so the hind feet no longer land under the
    # chest between the forearms (the gathered frames were a tangled ball: L thigh 12 cm into the belly, calves through
    # the upper arms, R foot against the head); the spine flexes less and the body rides higher
    V = 4.875 / 30; ST = 2
    YH = -0.25; YF = 0.27; YFR = 0.21
    # homes in the TRUE frame (after the yaw fix; the body midline is x = 0.05): the canonical FOURS feet sit at x -0.05 /
    # +0.21 after the fix (L foot under the belly), so the gallop places its own symmetric homes: hind feet +-0.12 about the
    # midline 0.33 u behind it, hands +-0.25 out and 0.30 u ahead of the hip line's origin
    HOME_T = {"lf": (-0.045, -0.37), "rf": (0.145, -0.37), "lh": (-0.23, 0.22), "rh": (0.34, 0.19)}
    def place(s, k, dy, dx=0.0):
        """true-frame home + (dx, dy) -> authoring-frame (x, y)"""
        hx, hy = s.HOME_T[k]; p = C.YAW_INV3 @ V3((hx + dx, hy + dy, 0.0)); return p.x, p.y
    def __init__(s):
        T = 12
        # FIX: the body VAULTS over each strut: the rear rises over the hind stance (0-4, nose down), the front rises over the
        # fore stance (5-9, nose up); the old curve dropped the chest onto the fore strike, so the elbows folded 30-40 deg in
        # one frame as the hand passed under the shoulder
        s.hz = Cv([(0, -0.003), (2, 0.004), (4, -0.008), (7, 0.004), (10, -0.008)], T)
        s.hp = Cv([(0, -1), (2, -2), (4, 0), (6, 3), (9, 1)], T)          # body pitch, + = nose up
        s.fx = Cv([(0, -3), (4, 10), (7, 3), (10, -7)], T)                # spine: + = extended, - = arched/gathered
        s.hy = Cv([(0, 0.0), (4, 0.025), (7, 0.0), (10, -0.02)], T)       # surge
    def hind(s, f, side):
        strike = 0 if side == "L" else 2
        ys = s.V * s.ST / 2
        y, dz, ph, u = gait(f, 12, s.V, strike, s.ST, ys, 0.042, k_swing=(0.3, 0.3))   # AUDIT: lift 0.10 -> 0.08 (feet into the belly)
        x, y = s.place(side.lower() + "f", y)
        ff = (f - strike) % 12
        if ph == "st":
            if ff >= s.ST - 1:   # peel up about the toe at push-off
                k = (ff - (s.ST - 1)); pitch = -18 * k        # FIX: -24 -> -18 (the claws scuffed 2.2 cm)
                toe = L.toe_from_ankle(side, (x, y, 0.131)); return L.ankle_from_toe(side, toe, pitch, 0), (pitch, 0)
            return (x, y, 0.131), (0, 0)
        # AUDIT: the swing starts from the push-off roll (-24 deg) and is placed by the claw tips (lifted dz), like the
        # walk: the old ankle path jumped 12 deg / several cm at lift-off and the knee flipped (R thigh 56 deg in 1 f)
        pitch = -18 - 26 * math.sin(math.pi * min(1, u * 1.2)) + 18 * sstep((u - 0.55) / 0.45)
        pitch = min(pitch, 0) if u < 0.9 else pitch * (1 - sstep((u - 0.9) / 0.1))
        # AUDIT: the hind feet swing 7 cm wide of the fore legs (they went through the fore hand/shin 9-11 and the thighs)
        out = 0.015 * math.sin(math.pi * u) * (-1 if side == "L" else 1)   # FIX: barely outward (0.07 out, the knee met the elbow; inward, the feet crossed)
        d = C.YAW_INV3 @ V3((out, 0, 0)); x += d.x; y += d.y
        toe = L.toe_from_ankle(side, (x, y, 0.131)); toe = (toe[0], toe[1], toe[2] + dz)
        return L.ankle_from_toe(side, toe, pitch, 0), (pitch, 0)
    def fore(s, f, side):
        strike = 7 if side == "R" else 5     # FIX: the L fore leaves first, so it is already reaching forward when the L hind
        ys = s.V * s.ST / 2                  # knee comes up (in the rotary order the L elbow and knee met at 8-11)
        y, dz, ph, u = gait(f, 12, s.V, strike, s.ST, ys, 0.12, k_swing=(0.05, 0.45), soft=True, soft_k=0.22)
        k = side.lower()
        o = {k + "hgz": strike}
        ff = (f - strike) % 12
        if ph == "st":
            o[k + "hlock"] = (strike, 1.0)
            o[k + "fing"] = shape("fist")     # FIX: a plain fist (the shock grip curled the knuckles 2.4 cm into the floor)
        else:
            o[k + "hlock"] = (strike, max(0.0, 1 - u / 0.2, sstep((u - 0.7) / 0.3)))   # FIX: eases back into the lock (the wrist snapped 43 deg at the strike)
            tuck = math.sin(math.pi * min(1, u / 0.7))
            o[k + "hw"] = (45 * tuck - 12 * pulse(u, 0.7, 0.2, 0.2), 0, 0)
            o[k + "fing"] = shape("fist", "splay", pulse(u, 0.62, 0.35, 0.3, 0.5))   # FIX: wider pulse (fingers popped 37 deg/f)
        x, y = s.place(k + "h", y, (-0.04 if side == "L" else 0.04) * (math.sin(math.pi * u) if ph != "st" else 0.0))   # FIX: the swinging hand arcs 4 cm outboard (L hand by the snout at 0)
        o[k + "h"] = (x, y, 0.20 + dz)
        # FIX: the elbows point out to the side and back (straight back, the L elbow met the L knee coming forward)
        sd = -1 if side == "L" else 1; pp = C.YAW_INV3 @ V3((0.45 * sd, -0.25, 0.0))
        o[k + "pole"] = (x + pp.x, y + pp.y, 0.55)
        return o
    def pose(s, f):
        hz = s.hz(f); hp = s.hp(f); fx = s.fx(f); fxl = s.fx(f - 2)
        comp = -(hp + 0.9 * fx) # keep the head level in world
        o = dict(hip=(0, s.hy(f), hz + 0.075), hipr=(hp - 3, 0, 0),
                 waist=(fx, 3, 0), sp1=(0.6 * fx, 5, 0), sp2=(0.2 * fxl, 5, 0),   # FIX: rolled to drop the R shoulder (it rides 10-20 cm above the L one: the R hand could not reach the floor)
                 nk1=(0.3 * comp + 6, -5, 0), nk2=(4, -4, 0), head=(0.7 * comp + 8 + 6 * math.sin(2 * math.pi * (f - 2) / 12), -4, 0),   # counter-roll: the head stays level and central
                 clL=(6 * pulse(f % 12, 6, 2, 3) - 2, 4 * pulse(f % 12, 4, 3, 3)), clR=(3 * pulse(f % 12, 8, 2, 3) - 12, 4 + 4 * pulse(f % 12, 6, 3, 3)))   # FIX: the R shoulder shrug follows the R fore strike (7)
        for side in "LR":
            ank, fr = s.hind(f, side); o[side.lower() + "f"] = ank; o[side.lower() + "fr"] = fr
            o.update(s.fore(f, side))
        return "fours", o

# ============================================================== shared: pose-space deltas between canonical poses
LIMBS = ("lf", "rf", "lh", "rh")
def canon_delta(src, dst_base):
    """offsets that make base `dst_base` reproduce canonical pose `src` (same op order => exact)."""
    a, b = PS[src], PS[dst_base]
    o = dict(hip=tuple(x - y for x, y in zip(a["hip"], b["hip"])),
             waist=(a["spine"][0] - b["spine"][0], 0, 0), sp1=(a["spine"][1] - b["spine"][1], 0, 0),
             sp2=(a["spine"][2] - b["spine"][2], 0, 0), head=(a["head"] - b["head"], 0, 0))
    for k in LIMBS: o[k] = tuple(a[k])
    return o
def oblend(o1, o2, t, base):
    """blend two offset dicts (tuples lerp, limb targets lerp from the base pose values when missing)."""
    out = {}
    for k in set(o1) | set(o2):
        if k.endswith("hlock") or k.endswith("hgz") or k.endswith("hsnap"): continue
        a = o1.get(k); b = o2.get(k)
        if k in LIMBS:
            a = a or PS[base][k]; b = b or PS[base][k]
        if k in ("lpole", "rpole"):          # FIX: a missing elbow pole is the default one (C.arms), not (0, 0, 0): the
            def dp(o):                       # windup-to-run launch swung both upper arms 100-120 deg in one frame
                h = o.get(k[0] + "h") or PS[base][k[0] + "h"]; sx = -0.3 if k[0] == "l" else 0.3
                return (h[0] + sx, h[1] - 0.5, 0.6)
            a = a or PS[base][k] or dp(o1); b = b or PS[base][k] or dp(o2)
        if a is None: a = tuple(0.0 for _ in b)
        if b is None: b = tuple(0.0 for _ in a)
        out[k] = lerp(tuple(a), tuple(b), t)
    return out
def arc(p0, p1, u, h):
    p = Vector(p0).lerp(Vector(p1), sstep(u)); p.z += h * math.sin(math.pi * u); return tuple(p)
def resolved(cl, f, bo=None):
    """a clip's pose(f) (or the given (base, offsets)) with its hand ground offsets / snaps folded into absolute
    targets and locks dropped (for blending it into another clip)."""
    prev = L.CUR[0]; L.CUR[0] = cl
    b, o = bo or cl.pose(f); L.build(b, o)          # fills GZ for that clip
    o = dict(L.LAST_O[0])
    for sd in "lr":
        gz = o.pop(sd + "hgz", None)
        if gz is not None:
            h = list(o.get(sd + "h") or PS[b][sd + "h"]); h[2] += L.GZ[(cl.name, sd.upper(), gz)]; o[sd + "h"] = tuple(h)
        lk = o.pop(sd + "hlock", None)
        if lk and lk[1] > 0.01 and bo is None: print("WARN resolved() dropped a live hand lock", cl.name, f, sd, lk)
    L.CUR[0] = prev
    return b, o

# ============================================================== CHARGE WINDUP (30 f)
@clip
class ChargeWindup(Clip):
    name = "charge_windup"; N = 30; base = "fours"
    anchors = {0: "stalk", 8: "fours"}
    events = {"slap": 11, "snort1": 12, "scrape1": 14, "scrape2": 20, "snort2": 21, "launch": 30}
    contacts = [("lh", 6, 25), ("rh", 11, 15), ("rh", 21, 25), ("lf", 25, 30)]
    def __init__(s):
        s.run = next(c for c in CLIPS if c.name == "charge_run")
        s.S = canon_delta("stalk", "fours")
    def launch(s):
        if not hasattr(s, "_l"): s._l = resolved(s.run, 0)[1]
        return s._l
    def pose(s, f):
        F = PS["fours"]; S = s.S
        if f >= 25:     # v3: the launch over 5 frames (was 2: the R hind jumped 0.6 m a frame), R hind swings forward lifted
            if not hasattr(s, "_c"): s._c = resolved(s, 25, ("fours", s.coil(25)))[1]
            u = min(1.0, (f - 25) / 5.0)
            o = oblend(s._c, s.launch(), sstep(u), "fours")
            if f < 30:
                o["rf"] = add(o["rf"], (0, 0, 0.04 * math.sin(math.pi * u)))
                d = C.YAW_INV3 @ V3((0.09 * math.sin(math.pi * u), 0, 0.0))     # FIX: the R hand arcs outboard of the face
                o["rh"] = add(o["rh"], (d.x, d.y, 0.03 * math.sin(math.pi * u)))
            return "fours", o
        if f <= 8:
            t = Cv([(0, 1.0), (3, 0.78), (6, 0.12), (8, 0.0)])(f)
            o = oblend({}, S, t, "fours")
            # limbs: L hand lifts 1 -> lands 6, R hand lifts 2 -> lands 8, feet shuffle to FOURS
            o["lh"] = arc(S["lh"], F["lh"], min(1, max(0, (f - 1) / 5)), 0.08)
            o["rh"] = arc(S["rh"], F["rh"], min(1, max(0, (f - 2) / 6)), 0.07)
            o["lf"] = arc(S["lf"], F["lf"], min(1, max(0, (f - 2) / 4)), 0.03)
            o["rf"] = arc(S["rf"], F["rf"], min(1, max(0, (f - 3) / 4)), 0.02)
            if f >= 6: o["lhlock"] = ("fours", 1.0)
            o["head"] = add(o["head"], (6 * pulse(f, 5, 3, 3), 0, 0))     # head lags the drop, snout up
            return "fours", o
        return "fours", s.coil(f)
    def coil(s, f):
        F = PS["fours"]
        o = {}
        settle = pulse(f, 9.5, 1.5, 3)
        sn1 = pulse(f, 12, 2, 4); sn2 = pulse(f, 21, 2, 1) if f <= 21 else (1.0 if f <= 23 else pulse(f, 23, 0, 4))
        coil = Cv([(0, 0), (21, 0), (25, 1), (28, 1)])(f)
        slapb = pulse(f, 10, 2, 2); slapi = pulse(f, 11, 1, 3)
        rise = 0.03 * Cv([(8, 0), (12, 1), (40, 1)])(f)   # FIX: rides 6 cm higher through the coil (the R knee folded shut, 6.9 cm)
        o["hip"] = (0.012 * slapb, -0.085 * coil, -0.012 * settle - 0.035 * coil + 0.008 * sn2 - 0.01 * slapi + rise)
        o["hipr"] = (7 * coil - 3 * sn1, 3 * slapb - 2 * slapi, 0)
        o["waist"] = (-4 * coil + 3 * sn2, 0, -4 * slapb)
        o["sp1"] = (-3 * coil, 0, -3 * slapb); o["sp2"] = (-4 * sn2 - 3 * slapi, 4 * slapb, 0)
        o["nk1"] = (4 * sn1 - 6 * sn2, 0, 0)
        lookup = Cv([(8, 0), (10, 1), (13, 1), (18, 0.3), (22, 0)])(f)
        o["head"] = (18 * sn1 + 18 * sn2 - 9 * coil + 3 * settle - 6 * slapi + 10 * lookup, 0, 6 * slapb)
        o["clL"] = (6 * sn2 + 5 * coil, 5 * sn2); o["clR"] = (6 * sn2 + 4 * coil + 8 * slapb, 5 * sn2)   # FIX: snort-2 hike 12 -> 6 (R shoulder into the mane 21-24)
        # R hand: lift 8 -> 10, SLAP flat at 11 (palm down, fingers splay), then grips the floor through the coil
        rh = list(F["rh"])
        up = pulse(f, 8.5, 2, 2.5); out = Cv([(5, 0), (8, 1), (40, 1)])(f)
        # AUDIT: the slap lands 6 cm out to his right after the yaw fix (was +0.09 x / +0.05 y before it: R hand under the
        # head, through the cheek/mane 6-30, and overreached once FOURS rh moved out: slid 45 cm)
        d = C.YAW_INV3 @ V3((0.11 * out, 0.0, 0)); rh[2] += 0.17 * up; rh[0] += d.x; rh[1] += d.y   # FIX: 0.06 -> 0.11 out (R hand under the cheek)
        o["rh"] = tuple(rh)
        flat = Cv([(8, 0), (10, 0.6), (11, 1), (15, 1), (20, 0.0)])(f)
        o["rhw"] = (-55 * flat, 0, 0)
        o["rfing"] = shape("rest", "splay", flat) if f < 16 else shape("splay", "claw", sstep((f - 16) / 6)) if f < 22 else shape("claw")
        if f >= 11: o["rhlock"] = (11, 1.0) if f < 15 else ((11, 1.0 - sstep((f - 15) / 6)) if f < 21 else (21, 1.0))
        if f >= 11: o["rhsnap"] = True
        o["lhsnap"] = True
        o["lhlock"] = ("fours", 1.0)
        o["lfing"] = shape("rest", "claw", sstep((f - 20) / 5))
        # R hind: scrape 1 (lift 10-11 fwd, drag back 11-14), scrape 2 (lift 14-16, drag 16-20), plant; L hind steps under the belly 22-25
        # FIX: one smooth curve through the scrape keys (the piecewise path switched the claw pitch 0 <-> -10/-12 in one
        # frame: R foot 32-35 deg pops at 10->11 and 15->16)
        if not hasattr(s, "_scr"):
            s._scr = Cv([(8, (0, 0, 0)), (10, (0.035, 0.025, -7)), (11, (0.06, 0.004, -10)), (14, (-0.06, 0.0, -10)),
                         (15.5, (-0.03, 0.03, -10)), (17, (0.01, 0.004, -12)), (20, (-0.13, 0.0, -11)), (22, (-0.14, 0.0, 0)), (40, (-0.14, 0.0, 0))])
        dy, dz, pitch = s._scr(f) if f >= 8 else (0, 0, 0)
        y = F["rf"][1] + dy; z = 0.131 + max(0.0, dz)
        o["rf"] = L.ankle_from_toe("R", L.toe_from_ankle("R", (F["rf"][0], y, z)), pitch, 0); o["rfr"] = (pitch, 0)
        lt = s.launch()["lf"]
        o["lf"] = arc(F["lf"], lt, min(1, max(0, (f - 20) / 5)), 0.04)   # FIX: 5 f step (3 f popped the L knee 18 deg)
        return o

# ============================================================== WALK BACK (loop 16, backward 1.6 u/s on FOURS)
# RETIRED (2026-12-13): the rage back-off is gone and nothing plays walk_back; kept for reference, no longer built.
class WalkBack(Clip):
    name = "walk_back"; N = 16; loop = True; base = "fours"; motion = ("fwd", -1.6 / 30)
    events = {"hands": 0, "feet": 6}
    contacts = [("lh", 0, 5), ("rh", 0, 5), ("lf", 6, 13), ("rf", 7, 13)]
    V = -1.6 / 30
    def __init__(s):
        T = 16
        s.hz = Cv([(0, -0.012), (3, -0.016), (8, 0.012), (12, 0.004), (14, 0.014)], T)
        s.fl = Cv([(0, -2), (3, -7), (8, 4), (12, 2)], T)        # spine: - = rounded (hand shove), + = extended (feet plant)
        s.hp = Cv([(0, 1), (4, -4), (9, 4), (13, 2)], T)
    def pose(s, f):
        F = PS["fours"]; T = 16
        fl = s.fl(f); hp = s.hp(f); hz = s.hz(f)
        comp = -(hp + 0.9 * fl)
        o = dict(hip=(0, 0.0, hz - 0.02), hipr=(hp, 0, 0), waist=(fl, 0, 0), sp1=(0.6 * fl, 0, 0), sp2=(0.3 * s.fl(f - 2), 0, 0),
                 nk1=(0.3 * comp + 3, 0, 0), head=(0.7 * comp + 6, 0, 0),
                 clL=(5 * pulse(f, 2, 2, 4) - 1, 4 * pulse(f, 3, 3, 3)), clR=(5 * pulse(f, 2, 2, 4) - 1, 4 * pulse(f, 3, 3, 3)))
        for side, strike, st in (("L", 6, 7), ("R", 7, 6)):
            k = side.lower(); yc = F[k + "f"][1]
            ys = yc + s.V * st / 2
            y, dz, ph, u = gait(f, T, s.V, strike, st, ys, 0.05)
            x, y = L.trav2(F[k + "f"][0], y, F[k + "f"][0], yc)
            o[k + "f"] = (x, y, 0.131 + dz)
            o[k + "fr"] = (-18 * math.sin(math.pi * u) if ph == "sw" else 0, 0)
        for side in "LR":
            k = side.lower(); yc = F[k + "h"][1] - (0.0 if side == "L" else 0.04)
            ys = yc + s.V * 5 / 2
            y, dz, ph, u = gait(f, T, s.V, 0, 5, ys, 0.08)
            x, y = L.trav2(F[k + "h"][0], y, F[k + "h"][0], yc)
            o[k + "h"] = (x, y, F[k + "h"][2] + dz)
            o[k + "hgz"] = 0
            if ph == "st":
                o[k + "hlock"] = (0, 1.0); o[k + "fing"] = shape("palm"); o[k + "hw"] = (-25, 0, 0)
            else:
                o[k + "hlock"] = (0, max(0.0, 1 - u / 0.25))
                o[k + "fing"] = shape("palm", "claw", math.sin(math.pi * u)); o[k + "hw"] = (-25 + 40 * math.sin(math.pi * u), 0, 0)
        return "fours", o

# ============================================================== key-pose interpolation helper
class KP:
    """per-parameter smooth curves through key poses [(frame, {param: value})]; a param is keyed only where
    given. Values are tuples (or scalars)."""
    def __init__(s, keys):
        s.cv = {}
        for p in set(k for _, d in keys for k in d):
            s.cv[p] = Cv([(f, d[p]) for f, d in keys if p in d])
    def __call__(s, f): return {p: c(f) for p, c in s.cv.items()}
FD = canon_delta("fours", "stalk")
ST = PS["stalk"]

# ============================================================== SKID (30 f; game decelerates 9.75 -> 0 m/s over 0-24)
@clip
class Skid(Clip):
    name = "skid"; N = 30; base = "stalk"; anchors = {30: "stalk"}
    events = {"plant": 2, "scrape_end": 18, "snort": 20}
    contacts = []      # hands/feet skid with the body by design (fixed in body space 2-18)
    def __init__(s):
        Z = (0, 0, 0)
        s.kp = KP([
            (0, dict(hip=add(FD["hip"], (0, 0.02, 0.01)), hipr=(-4, 0, 0), waist=add(FD["waist"], (6, 0, 0)), sp1=FD["sp1"], sp2=FD["sp2"], head=add(FD["head"], (4, 0, 0)),
                     lh=(-0.26, 0.36, 0.27), rh=(0.37, 0.20, 0.26), lf=(-0.16, -0.40, 0.20), rf=(0.09, -0.30, 0.17))),   # FIX: rh was (0.22, 0.36): through the cheek 0-2
            (2, dict(lh=(-0.26, 0.25, 0.22), rh=(0.24, 0.20, 0.18), hip=add(FD["hip"], (0, 0.02, 0.02)), head=add(FD["head"], (0, 0, 0)))),
            (8, dict(hip=add(FD["hip"], (0, -0.04, 0.012)), hipr=(14, 0, 0), waist=add(FD["waist"], (4, 0, 0)), lf=(-0.17, -0.12, 0.131), rf=(0.10, -0.16, 0.131))),
            (18, dict(hip=add(FD["hip"], (0, -0.04, -0.03)), hipr=(18, 0, 0), waist=add(FD["waist"], (8, 0, 0)), sp1=add(FD["sp1"], (3, 0, 0)), sp2=FD["sp2"],   # FIX: the squat 2.5 cm shallower (the R knee folded shut 1-22)
                      head=add(FD["head"], (-10, 0, 0)), lh=(-0.26, 0.25, 0.22), rh=(0.24, 0.20, 0.18), lf=(-0.17, -0.06, 0.131), rf=(0.10, -0.12, 0.131))),
            (24, dict(hip=add(FD["hip"], (0, -0.05, -0.01)), hipr=(14, 0, 0), waist=add(FD["waist"], (6, 0, 0)), sp1=FD["sp1"], sp2=FD["sp2"], head=add(FD["head"], (-6, 0, 0)),
                      lh=(-0.26, 0.25, 0.22), rh=(0.24, 0.20, 0.18), lf=(-0.17, -0.06, 0.131), rf=(0.10, -0.12, 0.131))),
            (30, dict(hip=Z, hipr=Z, waist=Z, sp1=Z, sp2=Z, head=Z, lh=ST["lh"], rh=ST["rh"], lf=ST["lf"], rf=ST["rf"])),
        ])
    def pose(s, f):
        o = s.kp(f)
        # AUDIT: the R hand plants 14 cm further out (after the yaw fix) through the skid, faded out 24-30: its keys put it
        # under the head (R hand/forearm/upper arm through the cheek and mane 0-26, 7.7 cm)
        dR = C.YAW_INV3 @ V3((0.14 * (1 - sstep((f - 24) / 6)), 0, 0)); o["rh"] = add(o["rh"], (dR.x, dR.y, 0))
        whip = pulse(f, 6, 3, 5); shake = 18 * math.sin(2 * math.pi * (f - 18) / 6) * (pulse(f, 21, 3, 3) if 18 <= f <= 25 else 0)
        sn = pulse(f, 20, 2, 3)
        o["head"] = add(o["head"], (-15 * whip + 10 * sn, 0, shake))
        o["nk1"] = (-6 * whip + 3 * sn, 0, 0.3 * shake)
        o["clL"] = (5 * pulse(f, 3, 2, 6) + 6 * sn, 3 * whip); o["clR"] = (5 * pulse(f, 3, 2, 6) + 6 * sn, 3 * whip)
        # feet: swing under the body 2-8 (lifted), then planted/skidding; rise to STALK steps 24-28
        for k, f0, f1, h in (("lf", 0, 8, 0.035), ("rf", 1, 8, 0.03)):
            if f0 <= f < f1: o[k] = add(o[k], (0, 0, h * math.sin(math.pi * (f - f0) / (f1 - f0))))
        # AUDIT: the recovery steps (L foot 24-27, R foot 26-29) and the L hand re-plant (24-28) land ON their STALK marks
        # and stay there (the old interpolation kept moving them to frame 30 while planted: L hand 27 cm, L foot 6 cm)
        if f >= 24:
            K24 = s.kp(24)
            if f > 24 and not hasattr(s, "_snap24"):   # FIX: the frame-24 ground snap of both hands, carried into the lift-off
                b24, o24 = s.pose(24); L.build(b24, dict(o24))      # (the hands dropped by it at 25: fingers 2 cm into the floor)
                s._snap24 = {k: L.LAST_O[0][k][2] - o24[k][2] for k in ("lh", "rh")}
            for k, f0, f1, h in (("lf", 24, 28, 0.035), ("rf", 25, 29, 0.04), ("lh", 24, 28, 0.045), ("rh", 24, 30, 0.10)):   # FIX: L hand lifts low (4.5 cm), R step 25-29
                u = min(1.0, max(0.0, (f - f0) / (f1 - f0)))
                a = K24[k] if k != "rh" else add(K24[k], tuple(C.YAW_INV3 @ V3((0.14, 0, 0))))
                p = lerp(a, ST[k], sstep(u)); o[k] = (p[0], p[1], p[2] + h * math.sin(math.pi * u))
                if k in ("lh", "rh") and f > 24: o[k] = add(o[k], (0, 0, s._snap24[k] * (1 - sstep(u))))
        o["lf"] = (o["lf"][0], o["lf"][1], max(0.131, o["lf"][2])); o["rf"] = (o["rf"][0], o["rf"][1], max(0.131, o["rf"][2]))
        # hands: slammed down at 2; L claws the floor (grip, fingers dragging), lifts 24 and re-plants as the crutch at 28
        if 2 <= f <= 24:
            o["lfing"] = shape("splay", "grip", sstep((f - 4) / 6)); o["rfing"] = shape("splay", "palm", sstep((f - 4) / 4))
            o["lhsnap"] = True; o["rhsnap"] = True
            o["lhw"] = (-15 * pulse(f, 3, 1, 4), 0, 0); o["rhw"] = (-25, 0, 0)
        elif f > 24:
            u = (f - 24) / 6.0
            o["lfing"] = shape("grip", "rest", sstep((f - 24) / 3)); o["rfing"] = shape("palm", "rest", sstep((f - 26) / 4)); o["rhw"] = (-25 * (1 - sstep((f - 26) / 4)), 0, 0)
            # AUDIT: the L hand turns into its STALK orientation before it plants (it rotated on the floor after landing)
            # FIX: the R wrist stays cocked until 26 (the uncurling fingers hit the floor)
            o["lhlock"] = ("stalk", sstep((f - 24) / 3.5))
        else:
            o["lfing"] = shape("fist", "splay", f / 2); o["rfing"] = shape("fist", "splay", f / 2)
            o["lhw"] = (40 * (1 - f / 2), 0, 0); o["rhw"] = (40 * (1 - f / 2), 0, 0)
        return "stalk", o

# ============================================================== STUN (60 f; game knocks the body back 0.5 m over 0-6)
@clip
class Stun(Clip):
    name = "stun"; N = 60; base = "stalk"; anchors = {60: "stalk"}
    events = {"impact": 0, "land": 8, "shake": 44, "snort": 50, "recover": 52}
    contacts = [("lf", 8, 50), ("rf", 8, 50), ("lh", 12, 50), ("rh", 14, 44)]
    def __init__(s):
        Z = (0, 0, 0)
        # AUDIT: the R hand no longer clutches the face (it was at (0.12, 0.26, 0.47) before the yaw fix, in front of the
        # snout: R forearm/hand through the cheek, ear and mane 10-48, 8 cm, and any face contact sinks into the mane):
        # both hands now prop him on the floor, the R one out to his side at (0.36, 0.24) after the yaw fix, while the
        # head wobbles and shakes
        RHF = tuple(C.YAW_INV3 @ V3((0.42, 0.20, 0.0)))[:2] + (0.20,)   # FIX: (0.36, 0.24) -> (0.42, 0.20): clear of the R foot
        SIT = dict(hip=(0, -0.10, -0.25), hipr=(22, 0, 0), waist=(10, 0, 0), sp1=(4, 0, 0), sp2=(2, 0, 0), head=(-8, 0, 0),
                   lf=(-0.17, 0.12, 0.131), rf=(0.18, 0.09, 0.131))   # FIX: feet further forward and apart (R thigh 6 cm into the belly)
        s.SIT0 = SIT
        s.kp = KP([
            (0, dict(hip=(0, -0.08, -0.06), hipr=(6, 0, 0), waist=(14, 0, 0), sp1=(8, 0, 0), sp2=(6, 0, 0), head=(32, 0, 0), nk1=(8, 0, 0),
                     lf=(-0.17, -0.06, 0.14), rf=(0.10, -0.14, 0.14), lh=(-0.42, 0.10, 0.62), rh=(0.48, 0.02, 0.66), clL=(14, -6), clR=(14, -6))),
            (4, dict(hip=(0, -0.10, -0.12), hipr=(14, 0, 0), head=(20, 0, 0), nk1=(4, 0, 0), lf=(-0.17, 0.12, 0.17), rf=(0.18, 0.09, 0.17))),   # FIX: the feet are over their SIT marks before they land (slid 3 cm)
            (8, dict(SIT, hip=(0, -0.10, -0.27), head=(-14, 0, 0), nk1=(-4, 0, 0), lh=(-0.34, 0.04, 0.30), rh=(0.40, 0.0, 0.34), clL=(0, 0), clR=(0, 0))),
            (11, dict(SIT, head=(-4, 0, 0), nk1=(0, 0, 0))),
            (14, dict(lh=(-0.31, 0.03, 0.20), rh=RHF, head=(-6, 0, 0))),
            (44, dict(SIT, lh=(-0.31, 0.03, 0.20), rh=RHF)),
            (50, dict(SIT, rh=tuple(C.YAW_INV3 @ V3((0.46, 0.14, 0.0)))[:2] + (0.38,),   # FIX: higher/outboard (the rising R foot met it)
                      lh=(-0.31, 0.03, 0.20))),
            (56, dict(hip=(0, -0.04, -0.08), hipr=(6, 0, 0), waist=(2, 0, 0), sp1=Z, sp2=Z, head=(0, 0, 0), lf=(-0.17, -0.06, 0.131), rf=(0.10, -0.10, 0.131),
                      lh=ST["lh"], rh=lerp(tuple(C.YAW_INV3 @ V3((0.46, 0.14, 0.0)))[:2] + (0.38,), ST["rh"], 0.4))),   # FIX: the R hand comes in after the R foot's step
            (60, dict(hip=Z, hipr=Z, waist=Z, sp1=Z, sp2=Z, head=Z, nk1=Z, lh=ST["lh"], rh=ST["rh"], lf=ST["lf"], rf=ST["rf"], clL=(0, 0), clR=(0, 0))),
        ])
    def pose(s, f):
        o = s.kp(f); SIT0 = s.SIT0
        # landing settle 8-11 (belly/head overshoot)
        st = pulse(f, 9, 1, 3)
        o["hip"] = add(o["hip"], (0, 0, -0.015 * st)); o["head"] = add(o["head"], (-8 * pulse(f, 9.5, 1.5, 3), 0, 0))
        # dazed circular wobble 20-44 (2 cycles), shift of the props at 32
        if 18 <= f <= 46:
            env = sstep((f - 18) / 4) * (1 - sstep((f - 42) / 4)); ph = 2 * math.pi * (f - 20) / 12
            o["head"] = add(o["head"], (5 * env * math.sin(ph), 8 * env * math.cos(ph), 4 * env * math.sin(ph)))
            o["sp2"] = add(o.get("sp2", (0, 0, 0)), (2 * env * math.sin(ph - 0.6), 4 * env * math.cos(ph - 0.6), 0))
            o["hip"] = add(o["hip"], (0.006 * env * math.cos(ph - 1.0), 0, -0.006 * pulse(f, 32, 2, 3)))
        # violent dog-like head shake 44-50, snort 50
        if 43 <= f <= 51:
            env = math.sin(math.pi * (f - 43) / 8); sh = 20 * env * math.sin(2 * math.pi * (f - 43) / 5.4)
            o["head"] = add(o["head"], (0, 0.4 * sh, sh)); o["nk1"] = add(o.get("nk1", (0, 0, 0)), (0, 0, 0.4 * sh))
        o["head"] = add(o["head"], (8 * pulse(f, 50, 2, 3), 0, 0))
        # hands: flung up/back splayed at impact, both prop on the floor (L 12-50, R 14-46)
        o["lfing"] = shape("splay") if f < 8 else shape("splay", "grip", sstep((f - 8) / 4) * (1 - sstep((f - 50) / 8)))
        o["rfing"] = shape("splay") if f < 10 else shape("splay", "grip", sstep((f - 10) / 4) * (1 - sstep((f - 46) / 6)))
        if 12 <= f <= 50: o["lhlock"] = (12, 1.0); o["lhsnap"] = True
        elif 50 < f < 56: o["lhlock"] = (12, 1.0 - sstep((f - 50) / 5))    # FIX: eased out (the wrist snapped 25 deg at 51)
        if 14 <= f <= 48: o["rhlock"] = (14, 1.0 - sstep((f - 44) / 4)); o["rhsnap"] = f <= 44
        if f < 9:   # AUDIT: faded out 5-9 (it cut off at 8: both wrists popped 30 deg)
            wf = -30 * (1 - sstep((f - 5) / 4)); o["lhw"] = (wf, 0, 0)
            if f < 8 or "rhw" not in o: o["rhw"] = (wf, 0, 0)
        o["lpole"] = (-0.7, -0.3, 0.5) if f < 12 else lerp((-0.7, -0.3, 0.5), (-0.9, -0.1, 0.7), sstep((f - 12) / 6)) if f < 50 else lerp((-0.9, -0.1, 0.7), (ST["lh"][0] - 0.3, ST["lh"][1] - 0.5, 0.6), sstep((f - 50) / 7))   # FIX: the L elbow turned out while the hand props (forearm against the L thigh/shin)
        # FIX: the R elbow pole hands back to the default one over 50-58 (it switched in one frame at 50: R upper arm 24 deg)
        if f < 50: o["rpole"] = (0.7, -0.3, 0.6)
        else:
            rhx = o["rh"]; o["rpole"] = lerp((0.7, -0.3, 0.6), (rhx[0] + 0.3, rhx[1] - 0.5, 0.6), sstep((f - 50) / 8))
        if o["lpole"] is None: del o["lpole"]
        if o["rpole"] is None: del o["rpole"]
        for k in ("lf", "rf"):
            if f >= 8: o[k] = (o[k][0], o[k][1], max(0.131, o[k][2]))
        # AUDIT: he rises by STEPPING: L foot 50-55, R foot 54-59, L hand 50-57 lift and re-plant on their STALK marks
        # (the old interpolation slid both feet 38 / 54 cm and the L hand 28 cm along the floor while planted)
        if f >= 50:
            for k, a, b, h, src in (("lf", 50, 55, 0.05, SIT0["lf"]), ("rf", 53, 59, 0.05, SIT0["rf"]), ("lh", 50, 57, 0.06, (-0.31, 0.03, 0.20))):
                u = min(1.0, max(0.0, (f - a) / (b - a)))
                p = lerp(src, ST[k], sstep(u)); o[k] = (p[0], p[1], p[2] + h * math.sin(math.pi * u))
                if k[1] == "f": o[k + "r"] = (-12 * math.sin(math.pi * u), 0)
        return "stalk", o

# ============================================================== IDLE (loop 96)
@clip
class Idle(Clip):
    name = "idle"; N = 96; loop = True; base = "stalk"
    events = {"breath_in": 2, "breath_in2": 50, "sniff": 62}
    contacts = [("lf", 0, 96), ("rf", 0, 96), ("lh", 0, 96)]
    def __init__(s):
        s.br = Cv([(0, 0), (16, 1.0), (24, 1.0), (44, -0.12), (50, 0.0), (60, 0.8), (70, 0.75), (90, -0.06)], 96)
        s.fing = Cv([(0, 0), (24, 0), (42, 1), (60, 0)], 96)
        s.shift = Cv([(0, 0), (30, 0), (52, 1), (76, 1), (94, 0)], 96)   # slow weight shift onto the left crutch
    def pose(s, f):
        b = s.br(f); bl = s.br(f - 2); bl3 = s.br(f - 3)
        sniff = pulse(f, 62, 2, 1, 4) + pulse(f, 65, 2, 1, 4) + pulse(f, 68, 2, 1, 4)
        snort = pulse(f, 72, 2, 6, 1.0)
        sniff *= 1.5
        shift = s.shift(f)
        o = dict(
            hip=(-0.010 * shift, 0, 0.013 * b), hipr=(-1.2 * b, -1.5 * shift, 0),
            waist=(-2.0 * bl3 + 1.0 * b, 0, 0), sp1=(3.5 * b, 0, 0), sp2=(4.0 * b, 1.5 * shift, 0),
            clL=(3 * b, 1.0 * b), clR=(7 * bl, 1.5 * bl),
            nk1=(-3.0 * snort, 0, 0), head=(5 * bl + sniff - 4 * snort, 2 * shift, 3 * s.br(f - 20) - 6 * shift + 3 * pulse(f, 66, 3, 3)),
            rh=add(PS["stalk"]["rh"], (0, 0.004 * bl3, 0.010 * bl3)),
            lhlock=(0, 1.0),
            rfing=shape("rest", "grip", 0.75 * s.fing(f)),
        )
        return "stalk", o

# ============================================================== IDLE SNIFF (72 f)
@clip
class IdleSniff(Clip):
    name = "idle_sniff"; N = 72; base = "stalk"; anchors = {0: "stalk", 72: "stalk"}
    events = {"root": 10, "sniff1": 22, "sniff2": 25, "sniff3": 28, "snort": 38, "grunt": 40}
    contacts = [("lf", 0, 72), ("rf", 0, 72), ("lh", 0, 72), ("rh", 10, 54)]
    def __init__(s):
        Z = (0, 0, 0)
        D = dict(hip=add(sc(FD["hip"], 0.8), (0, 0.02, -0.03)), waist=add(sc(FD["waist"], 0.8), (-4, 0, 0)), sp1=add(sc(FD["sp1"], 0.8), (-3, 0, 0)),
                 sp2=sc(FD["sp2"], 0.8), head=add(sc(FD["head"], 0.8), (-16, 0, 0)), nk1=(-10, 0, 0), nk2=(-6, 0, 0))
        UP = dict(hip=sc(D["hip"], 0.55), waist=sc(D["waist"], 0.5), sp1=sc(D["sp1"], 0.5), sp2=sc(D["sp2"], 0.5), head=add(sc(D["head"], 0.5), (8, 0, 0)), nk1=(-2, 0, 0), nk2=(0, 0, 0))
        s.kp = KP([(0, dict(hip=Z, waist=Z, sp1=Z, sp2=Z, head=Z, nk1=Z, nk2=Z)), (10, D), (30, D), (36, D), (39, UP), (50, UP),
                   (72, dict(hip=Z, waist=Z, sp1=Z, sp2=Z, head=Z, nk1=Z, nk2=Z))])
        s.RH = tuple(C.YAW_INV3 @ V3((0.34, 0.25, 0.0)))[:2] + (0.20,)   # FIX (pass 2): 3 cm further out (the arcing R hand grazed the cheek at 8-9 on the game mesh)   # AUDIT: (0.31, 0.27) after the yaw fix; was (0.20, 0.30) before it = under the snout (R arm through the cheek/mane for 57 f)
    def pose(s, f):
        o = s.kp(f)
        sweep = 12 * math.sin(2 * math.pi * (f - 10) / 10) * (pulse(f, 15, 5, 5))
        sn = sum(pulse(f, a, 2, 1, 5) for a in (22, 25, 28))
        hitch = sum(pulse(f, a, 2, 2, 3) for a in (22, 25, 28))
        snort = pulse(f, 38, 2, 2, 1) * 0 + (Cv([(36, 0), (38, 1), (40, 0.8), (44, 0)])(f) if 36 <= f <= 44 else 0)
        tilt = Cv([(38, 0), (42, 1), (50, 1), (56, 0)])(f) if 38 <= f <= 56 else 0
        o["head"] = add(o["head"], (sn + 18 * snort, 10 * tilt, 0.6 * sweep)); o["nk2"] = add(o["nk2"], (0, 3 * tilt, 0.4 * sweep))   # FIX: tilt 18 -> 10 deg (the mane swung onto the R upper arm 42-54)
        o["sp2"] = add(o["sp2"], (6 * Cv([(36, 0), (39, 0), (41, 1), (46, 0)])(f) if 36 <= f <= 46 else 0, 0, 0))
        o["hip"] = add(o["hip"], (0, 0.012 * pulse(f, 14, 2, 3) + 0.012 * pulse(f, 18, 2, 3), 0))
        o["clL"] = (3 * hitch + 4 * snort, 0); o["clR"] = (3 * hitch + 4 * snort, 0)
        o["lhlock"] = ("stalk", 1.0); o["lhsnap"] = True
        # R hand: down PALM flat beside the snout at 10, lifts at 54 with the fingers trailing
        st = PS["stalk"]["rh"]
        if f < 10:
            u = f / 10; o["rh"] = arc(st, s.RH, u, 0.04); o["rfing"] = shape("rest", "palm", u); o["rhw"] = (-30 * sstep(u), 0, 0)
            # AUDIT: ease into the frame-10 palm ground offset (the hand went 7.9 cm into the floor on frames 8-10)
            if (s.name, "R", 10) not in L.GZ:
                b10, o10 = s.pose(10); L.build(b10, o10)
            o["rh"] = add(o["rh"], (0, 0, L.GZ[(s.name, "R", 10)] * sstep(u)))
        elif f <= 54: o["rh"] = s.RH; o["rfing"] = shape("palm"); o["rhw"] = (-30, 0, 0); o["rhlock"] = (10, 1.0); o["rhgz"] = 10
        else:
            u = (f - 54) / 18; o["rh"] = arc(s.RH, st, u, 0.06); o["rfing"] = shape("claw", "rest", sstep(u)) if u > 0.2 else shape("palm", "claw", u / 0.2)
            o["rhw"] = (-30 * (1 - sstep(u * 2)) + 25 * math.sin(math.pi * u), 0, 0)
            o["rh"] = add(o["rh"], (0, 0, L.GZ.get((s.name, "R", 10), 0) * (1 - sstep(u))))
        return "stalk", o

# ============================================================== IDLE STARE (60 f)
@clip
class IdleStare(Clip):
    name = "idle_stare"; N = 60; base = "stalk"; anchors = {0: "stalk", 60: "stalk"}
    events = {"tilt": 14, "grunt": 30}
    contacts = [("lf", 0, 60), ("rf", 0, 60), ("lh", 52, 60)]
    def __init__(s):
        Z = (0, 0, 0); st = PS["stalk"]
        UP = dict(hip=(0, -0.01, 0.05), hipr=(4, 0, 0), waist=(9, 0, 0), sp1=(4, 0, 0), sp2=(2, 0, 0), head=(-6, 0, 0),
                  lh=(-0.22, 0.14, 0.42), rh=(0.27, 0.02, 0.45))   # FIX: higher, the arms bent (nearly straight, the L elbow flipped 20 deg at 29)
        s.kp = KP([(0, dict(hip=Z, hipr=Z, waist=Z, sp1=Z, sp2=Z, head=Z, lh=st["lh"], rh=st["rh"])), (14, UP), (40, UP),
                   (52, dict(hip=(0, 0, -0.012), hipr=Z, waist=(-1, 0, 0), sp1=Z, sp2=Z, head=(-2, 0, 0), lh=st["lh"], rh=add(st["rh"], (0, 0, 0.02)))),
                   (60, dict(hip=Z, hipr=Z, waist=Z, sp1=Z, sp2=Z, head=Z, lh=st["lh"], rh=st["rh"]))])
    def pose(s, f):
        o = s.kp(f)
        tilt = Cv([(0, 0), (14, 1), (26, 1), (28, 0.2), (31, 0)])(f)   # FIX: eased to 0 (it was cut from 0.2 to 0 at 29)
        roll = Cv([(26, 0), (28, -20), (31, -6), (34, 15), (38, 0)])(f) if 26 <= f <= 38 else 0
        dip = Cv([(26, 0), (28, 0), (30, -10), (33, -2), (36, 0)])(f) if 26 <= f <= 36 else 0
        shrug = pulse(f, 30, 3, 5)
        o["head"] = add(o["head"], (-2 * pulse(f, 20, 2, 3) + dip, 20 * tilt + roll, 0)); o["nk2"] = (0, 6 * tilt + 0.4 * roll, 0)
        o["clL"] = (7 * shrug, 2 * shrug); o["clR"] = (7 * pulse(f, 31, 3, 5), 2 * shrug)
        cl = Cv([(33, 0), (35, 1), (37, 1), (39, 0)])(f) if 33 <= f <= 39 else 0
        o["lfing"] = shape("rest", "fist", cl); o["rfing"] = shape("rest", "fist", cl)
        if 1 <= f <= 50: o["lhw"] = (12 * math.sin(math.pi * (f - 1) / 49), 0, 0); o["rhw"] = o["lhw"]
        if f >= 52: o["lhlock"] = ("stalk", 1.0)
        o["hip"] = add(o["hip"], (0, 0, -0.01 * pulse(f, 53, 1, 3)))
        return "stalk", o

# ============================================================== ADDITIVE overlays (delta from rest)
class Additive(Clip):
    additive = True; base = None
    KEYS = []; AMPS = {}
    def __init__(s): s.cv = Cv(s.KEYS)
    def add_pose(s, f):
        """armature-space deltas at rest, applied root->tip; returns nothing (pose is set)."""
        k = s.cv(f) if 0 < f < s.N else 0.0
        for pb in L.P: pb.scale = (1, 1, 1)
        C.reset()
        for bone in C.ORDER:
            if bone not in s.AMPS: continue
            p, r, y = s.AMPS[bone](f) if callable(s.AMPS[bone]) else sc(s.AMPS[bone], k)
            if bone in ("L_Clavicle", "R_Clavicle"): L.clav(bone[0], (p, r)); continue   # (lift, fwd)
            L.rot3(bone, (p, r, y))
        C.upd()

# FIX (2026-12-13, clip pass 2): the overlays play on top of ANY clip while he is under fire, so they touch only the neck
# and head (the bones above the arm and leg chains): the old Hip / Spine / Clavicle deltas moved every planted hand and
# foot (add_hit_back slid the L hand 45 cm and pushed the feet 3 cm into the floor). The flinch reads in the head snap.
@clip
class AddHitFront(Additive):
    name = "add_hit_front"; N = 12
    KEYS = [(0, 0), (2, 1), (5, -0.3), (8, 0.08), (12, 0)]
    AMPS = {"NeckTwist01": (6, 0, 0), "NeckTwist02": (5, 0, 0), "Head": (12, 0, 0)}
@clip
class AddHitBack(Additive):
    name = "add_hit_back"; N = 12
    KEYS = [(0, 0), (2, 1), (5, -0.3), (8, 0.08), (12, 0)]
    AMPS = {"NeckTwist01": (5, 0, 0), "NeckTwist02": (3, 4, 0), "Head": (6, 6, 0)}   # shoved from behind: head pitched down and rolled
@clip
class AddTwitchSnort(Additive):
    name = "add_twitch_snort"; N = 10
    KEYS = [(0, 0), (10, 0)]
    def __init__(s):
        s.cv = Cv(s.KEYS)
        h = Cv([(0, 0), (2, 10), (5, -3), (7, -0.5), (10, 0)]); n = Cv([(0, 0), (1, 3), (4, -1), (7, 0), (10, 0)])
        s.AMPS = {"NeckTwist01": lambda f: (n(f), 0, 0), "Head": lambda f: (h(f), 0, 0)}
@clip
class AddTwitchHackles(Additive):
    name = "add_twitch_hackles"; N = 14
    KEYS = [(0, 0), (4, 1), (8, 1), (14, 0)]
    AMPS = {"NeckTwist01": (-6, 0, 0), "NeckTwist02": (-4, 0, 0), "Head": (5, 0, 0)}   # FIX: neck drawn down, snout up (no clavicles/spine: hands planted)

# ============================================================== bake / measure / export
def bake(cl):
    L.CUR[0] = cl; L.LAST_Q.clear()
    act = bpy.data.actions.new(cl.name); act.use_fake_user = True
    C.arm.animation_data.action = None      # never evaluate the action while building (it would overwrite the pose)
    frames = []
    rec = []; ikerr = []
    for f in range(cl.N + 1):
        if cl.loop and f == cl.N:
            for pb in L.P:
                q, l = first[pb.name]; pb.rotation_quaternion = q; pb.location = l
            C.upd()
        elif cl.additive:
            cl.add_pose(f)
        elif f in cl.anchors:
            C.build_pose(PS[cl.anchors[f]])
        else:
            b, o = cl.pose(f); L.build(b, o)
            ie = [(L.P[e].head - C.EMP["t_" + e].location).length for e in ("L_Foot", "R_Foot", "L_Hand", "R_Hand")]
            ikerr.append(max(ie))
            if os.environ.get("DBG"): print("DBG", f, " ".join("%.4f" % x for x in ie))
        if not cl.additive and not (cl.loop and f == cl.N): C.yawfix()     # v3 (the seam copies frame 0, already turned)
        if f == 0: first = L.pose_matrices()
        L.fix_signs(); frames.append(L.pose_matrices())
        rec.append(L.snapshot())
        if os.environ.get("DBG"): print("DBGM", f, " ".join("%s=%.4f" % (k, v) for k, v in rec[-1][1].items() if "hand" in k or "foot" in k))
    cl.frames = frames
    C.arm.animation_data.action = act
    for f, pm in enumerate(frames):
        for pb in L.P:
            q, l = pm[pb.name]; pb.rotation_quaternion = q; pb.location = l
        for pb in L.P:
            pb.keyframe_insert("rotation_quaternion", frame=f); pb.keyframe_insert("location", frame=f)
    C.arm.animation_data.action = None
    for pb in L.P: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    act.frame_range = (0, cl.N)
    # ---- report
    r = {"frames": cl.N, "sec": round(cl.N / 30, 3), "loop": cl.loop, "events": cl.events}
    pt = {"lf": "L_toe", "rf": "R_toe", "lh": "L_Mid1", "rh": "R_Mid1"}
    cons = []
    for limb, a, b in cl.contacts:
        n = pt[limb]
        fr = [x % (cl.N + 1) if not cl.loop else x % cl.N for x in range(a, b + 1)]
        w0 = cl.world(a, rec[fr[0]][0][n]) if not cl.loop else None
        ws = []
        for x in range(a, b + 1):
            fx = x % cl.N if cl.loop else x
            ws.append(cl.world(x, rec[fx][0][n]))   # unwrapped frame for the motion
        w0 = ws[0]
        drift = max((w - w0).length for w in ws)
        dxy = max((w - w0).xy.length for w in ws)
        cons.append({"limb": limb, "frames": [a, b], "drift_u": round(drift, 4), "drift_xy_u": round(dxy, 4), "drift_m": round(2 * drift, 4)})
    r["contacts"] = cons
    if os.environ.get("DUMP"): json.dump([{n: rec[i][0][n] for n in ("L_Mid1", "R_Mid1", "L_ToeBase", "Hip")} for i in range(len(rec))], open(os.path.join(OUT, "dump_%s.json" % cl.name), "w"))
    mins = {k: round(min(m[1][k] for m in rec), 4) for k in rec[0][1]}
    r["min_z"] = mins
    r["max_ik_err"] = round(max(ikerr) if ikerr else 0, 4)
    if cl.loop:
        q0 = first; s_err = 0
        r["seam"] = "frame N copied from frame 0 (exact)"
        # velocity continuity: compare f1-f0 vs fN-f(N-1) on Hip/Head height
        h = [rec[i][0]["Head"][2] for i in (0, 1, cl.N - 1, cl.N)]
        r["seam_vel_head_z"] = [round(h[1] - h[0], 5), round(h[3] - h[2], 5)]
    return r

def check_neutral():
    for b in ("stalk", "fours"):
        C.build_pose(PS[b]); A = L.pose_matrices(); L.build(b, {}); B = L.pose_matrices()
        e = max(max(abs(x - y) for x, y in zip(A[n][0], B[n][0])) for n in A)
        el = max(max(abs(x - y) for x, y in zip(A[n][1], B[n][1])) for n in A)
        print("NEUTRAL", b, "max quat diff %.2e loc diff %.2e" % (e, el)); assert e < 1e-5 and el < 1e-6
def main():
    t0 = time.time(); rep = {}
    check_neutral()
    for cl in CLIPS:
        if ONLY and cl.name not in ONLY: continue
        t = time.time(); rep[cl.name] = bake(cl); print("CLIP", cl.name, "%.1fs" % (time.time() - t), json.dumps(rep[cl.name]))
    os.makedirs(OUT, exist_ok=True)
    run = next(c for c in CLIPS if c.name == "charge_run")
    if hasattr(run, "frames"):
        def dump(pm): return {n: {"q_wxyz": [round(x, 6) for x in q], "loc": [round(x, 6) for x in l]} for n, (q, l) in pm.items()}
        json.dump({"note": "local pose-bone keys (Blender, rest-relative). LAUNCH = charge_windup frame 30 = charge_run frame 0; "
                           "GATHERED = charge_run frame 8 (bite frame 0 should resemble it).",
                   "LAUNCH": dump(run.frames[0]), "GATHERED_run_f8": dump(run.frames[8])},
                  open(os.path.join(OUT, "launch_pose.json"), "w"), indent=0)
    json.dump(rep, open(os.path.join(OUT, "report_a.json" if not ONLY else "report_part.json"), "w"), indent=1)
    if not ONLY: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "manpig_anim_a.blend"))
    for a in list(bpy.data.actions):
        if a.name.startswith("_") or not a.use_fake_user: bpy.data.actions.remove(a)
    glb = os.path.join(OUT, "manpig_anim_a.glb" if not ONLY else "part_a.glb")
    C.export(glb)
    if not ONLY:
        import shutil; shutil.copy(glb, os.path.join(OUT, "clips_a.glb"))
    print("DONE %.1fs" % (time.time() - t0), glb)
main()
