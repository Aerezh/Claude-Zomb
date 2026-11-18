"""
The Lich's bone parts as signed-distance shapes (lich_sdf.Shape), each in its own joint's
space, game axes (x right, y up, -z forward). Sizes follow the spec (section 6): 2.0 m from
the hem tips to the hood top, skull centre 1.72 m, shoulders 1.52 m (0.50 m across), chest
1.30 m, waist 0.95 m; the skull 1.15x a man's, long and narrow-faced; hands 0.26 m with
fingers 1.3x a man's.

Joint positions (world, rest pose, origin at the hem tips) are in REST below; lich.py and
scripts/lich_model.gd share them (the GDScript copy is in lich_model.gd's J dictionary).
"""
import math
import numpy as np
import lich_sdf as S
from lich_sdf import sphere, ellipsoid, capsule, rbox, chain, rot

# ---------------------------------------------------------------- the skeleton's joints
UPPER = 0.34           # shoulder -> elbow
FORE = 0.31            # elbow -> wrist
REST = {
    "Body": (0.0, 1.0, 0.0),
    "Spine": (0.0, 0.95, 0.0),
    "Chest": (0.0, 1.30, 0.0),
    "Neck": (0.0, 1.50, 0.015),
    "Skull": (0.0, 1.62, 0.015),          # the atlas joint; the skull's centre is SKULL_C above it
    "ShoulderR": (0.25, 1.52, 0.02),
    "ShoulderL": (-0.25, 1.52, 0.02),
}
SKULL_C = (0.0, 0.10, -0.015)             # skull centre in Skull space (world 1.72)
JAW_AT = (0.0, 0.055, -0.017)             # the jaw hinge in Skull space
EYE_AT = (0.032, 0.076, -0.098)           # right eye fire in Skull space (left: x mirrored)

# fingers (right hand; the left mirrors x): base joint on the hand, rest direction, phalanx lengths
FINGERS = [
    # thumb: its metacarpal is F0a
    {"base": (0.019, -0.026, -0.006), "dir": (0.38, -0.84, -0.4), "len": (0.050, 0.040, 0.032), "r": 1.3},
    {"base": (0.024, -0.100, -0.004), "dir": (0.08, -1.0, 0.0), "len": (0.060, 0.036, 0.028), "r": 1.22},
    {"base": (0.008, -0.106, -0.006), "dir": (0.0, -1.0, 0.0), "len": (0.066, 0.042, 0.030), "r": 1.26},
    {"base": (-0.008, -0.101, -0.004), "dir": (-0.06, -1.0, 0.0), "len": (0.062, 0.040, 0.029), "r": 1.2},
    {"base": (-0.022, -0.093, -0.002), "dir": (-0.14, -1.0, 0.0), "len": (0.048, 0.030, 0.025), "r": 1.1},
]


def M(x, sx):
    """Mirror helper: x * side (1 right, -1 left)."""
    return x * sx


def _bone_disp(scale=0.00035, freq=260.0, seed=3):
    return lambda P: scale * S.fbm(P, freq, 2, seed)


# ---------------------------------------------------------------- skull
def crack_path():
    """The crack from the right brow up over the crown (skull-centre space)."""
    return np.array([
        (0.016, -0.002, -0.106), (0.010, 0.016, -0.106), (0.019, 0.034, -0.098), (0.008, 0.052, -0.088),
        (0.015, 0.068, -0.072), (0.004, 0.084, -0.050), (0.011, 0.096, -0.024), (0.002, 0.101, 0.004),
        (0.009, 0.098, 0.030)])


def crack_branch():
    return np.array([(0.015, 0.068, -0.072), (0.030, 0.074, -0.060), (0.036, 0.086, -0.040), (0.048, 0.088, -0.024)])


def arch_pts(n, z_front, half_w, depth, spread=1.35):
    out = []
    for i in range(n):
        a = -1.0 + 2.0 * (i + 0.5) / n
        ang = a * spread
        out.append((half_w * math.sin(ang), z_front + depth * (1.0 - math.cos(ang)), ang, a))
    return out


def tooth_arc(n, z_front, half_w, depth, y0, y1, gaps, off=(0, 0, 0)):
    """Teeth along a dental arch, each a long rounded peg (y0: root end, y1: biting edge)."""
    out = []
    for i, (x, z, ang, a) in enumerate(arch_pts(n, z_front, half_w, depth)):
        if i in gaps:
            continue
        w = 0.0036 if abs(a) < 0.35 else (0.0041 if abs(a) < 0.65 else 0.0052)
        d = 0.0034 if abs(a) < 0.5 else 0.0052
        L = abs(y1 - y0) * (0.92 + 0.08 * ((i * 7) % 3)) / 2
        R = rot(0.0, -ang, 0.0)
        cy = (y0 + y1) / 2 + (0.0012 * ((i * 5) % 3) - 0.0012) * np.sign(y1 - y0)
        out.append(ellipsoid((off[0] + x, off[1] + cy, off[2] + z), (w, L, d), R))
    return out


def skull():
    s = S.Shape("Skull")
    c = np.array(SKULL_C)

    def P(x, y, z):
        return (c[0] + x, c[1] + y, c[2] + z)
    # the vault: long, egg-shaped, wider behind
    s.u(ellipsoid(P(0, 0.024, 0.006), (0.07, 0.076, 0.101)))
    s.u(ellipsoid(P(0, 0.03, 0.026), (0.071, 0.062, 0.072)), 0.02)
    s.u(ellipsoid(P(0, 0.006, 0.05), (0.052, 0.052, 0.05)), 0.02)
    s.u(ellipsoid(P(0, 0.026, -0.046), (0.063, 0.068, 0.06)), 0.02)
    # flatten the base behind the face
    s.s(rbox(P(0, -0.11, 0.075), (0.12, 0.062, 0.08), 0.0), 0.02)
    # the face: a mask under the brow, then the upper jaw
    s.u(ellipsoid(P(0, -0.04, -0.064), (0.056, 0.054, 0.043)), 0.02)
    s.u(rbox(P(0, -0.078, -0.078), (0.027, 0.012, 0.02), 0.01, rot(0.2, 0, 0)), 0.012)
    al = [(c[0] + x, c[1] - 0.094, c[2] + z + 0.002) for x, z, _, _ in arch_pts(9, -0.097, 0.03, 0.027, 1.45)]
    s.many(chain(al, [0.0072] * len(al)), 0.008)
    # the brow ridge, heavy
    s.u(capsule(P(-0.048, 0.0, -0.09), P(0.048, 0.0, -0.09), 0.0115), 0.014)
    s.u(capsule(P(0, -0.012, -0.099), P(0, -0.04, -0.107), 0.0072), 0.01)          # nasal bones
    for sx in (1, -1):
        # temples pinched in behind the eyes (a narrow face), hollow cheeks under sharp cheekbones
        s.s(ellipsoid(P(sx * 0.087, -0.022, -0.03), (0.022, 0.034, 0.04)), 0.013)
        s.s(ellipsoid(P(sx * 0.064, -0.096, -0.058), (0.025, 0.03, 0.04)), 0.012)
        s.u(ellipsoid(P(sx * 0.051, -0.047, -0.074), (0.016, 0.0125, 0.017), rot(0, 0, sx * 0.35)), 0.007)
        s.u(capsule(P(sx * 0.058, -0.05, -0.064), P(sx * 0.064, -0.044, -0.01), 0.0048, 0.0042), 0.006)
        s.u(ellipsoid(P(sx * 0.058, -0.064, 0.022), (0.011, 0.016, 0.012)), 0.01)      # mastoids
    # upper teeth
    for t in tooth_arc(14, -0.099, 0.03, 0.026, -0.093, -0.1145, gaps=(3, 9, 12), off=c):
        s.u(t, 0.002)
    # eye sockets: deep, sharp-rimmed, the outer corners dropping
    for sx in (1, -1):
        s.s(rbox(P(sx * 0.034, -0.023, -0.108), (0.0235, 0.0205, 0.03), 0.013, rot(0, 0, -sx * 0.17)), 0.003)
        s.s(ellipsoid(P(sx * 0.027, -0.021, -0.072), (0.017, 0.016, 0.035)), 0.0)
    # the nasal hole: a pear
    s.s(ellipsoid(P(0, -0.064, -0.112), (0.0118, 0.0175, 0.03)), 0.003)
    s.s(ellipsoid(P(0, -0.047, -0.113), (0.006, 0.012, 0.02)), 0.003)
    # the crack: a groove from the right brow over the crown
    cp = crack_path() + c
    for prim in chain(cp, [0.0022, 0.0028, 0.0034, 0.0034, 0.0036, 0.0032, 0.003, 0.0026, 0.002]):
        s.s(prim, 0.0015)
    for prim in chain(crack_branch() + c, [0.0026, 0.0022, 0.0018, 0.0012]):
        s.s(prim, 0.0012)
    # the hole at the base (foramen magnum), seen from below
    s.s(ellipsoid(P(0, -0.062, 0.03), (0.016, 0.02, 0.02)), 0.004)
    s.disp = _bone_disp()
    return s


def jaw():
    """The mandible, in its hinge's space (Skull space JAW_AT). A little too long."""
    s = S.Shape("Jaw")
    sc = np.array(SKULL_C) - np.array(JAW_AT)     # skull centre in jaw space

    def P(x, y, z):
        return (sc[0] + x, sc[1] + y, sc[2] + z)
    arch = []
    for i in range(17):
        a = -1.0 + 2.0 * i / 16
        ang = a * 1.5
        arch.append((0.05 * math.sin(ang), -0.097 + 0.1 * (1.0 - math.cos(ang)), a))
    # the body: a plate swept round the arch, rounded top and bottom edges, deeper at the chin
    tops = []
    bots = []
    for (x0, z0, a0) in arch:
        tops.append(P(x0, -0.129 - 0.004 * abs(a0) ** 2, z0 + 0.001))
        bots.append(P(x0 * 1.03, -0.157 + 0.01 * abs(a0) ** 1.4, z0 + 0.002))
    s.many(chain(tops, [0.0052] * len(tops)), 0.008)
    s.many(chain(bots, [0.0068] * len(bots)), 0.008)
    for (t0, b0), (t1, b1) in zip(zip(tops, bots), zip(tops[1:], bots[1:])):
        mx, mz = (t0[0] + t1[0] + b0[0] + b1[0]) / 4, (t0[2] + t1[2] + b0[2] + b1[2]) / 4
        my = (t0[1] + t1[1] + b0[1] + b1[1]) / 4
        L = math.hypot(t1[0] - t0[0], t1[2] - t0[2])
        yaw = math.atan2(-(t1[2] - t0[2]), t1[0] - t0[0])
        hh = ((t0[1] + t1[1]) - (b0[1] + b1[1])) / 4
        s.u(rbox((mx, my, mz), (L / 2 + 0.003, hh, 0.0036), 0.0034, rot(0, yaw, 0)), 0.01)
    s.u(ellipsoid(P(0, -0.157, -0.1), (0.018, 0.0095, 0.0095)), 0.01)      # chin
    for sx in (1, -1):
        # the ramus up to the hinge, the coronoid hook in front
        s.u(capsule(P(sx * 0.0505, -0.148, -0.004), P(sx * 0.058, -0.062, 0.003), 0.006, 0.005), 0.008)
        s.u(capsule(P(sx * 0.05, -0.132, -0.03), P(sx * 0.053, -0.068, -0.03), 0.0052, 0.004), 0.008)
        s.u(rbox(P(sx * 0.054, -0.106, -0.014), (0.0032, 0.034, 0.012), 0.0032, rot(-0.1, 0, 0)), 0.01)
        s.u(capsule(P(sx * 0.053, -0.07, -0.03), P(sx * 0.052, -0.05, -0.037), 0.004, 0.0024), 0.005)
        s.u(ellipsoid(P(sx * 0.058, -0.048, 0.002), (0.0095, 0.006, 0.007)), 0.004)
        s.u(capsule(P(sx * 0.058, -0.05, 0.002), P(sx * 0.057, -0.064, 0.001), 0.0052), 0.004)
    # lower teeth
    for t in tooth_arc(14, -0.0965, 0.028, 0.026, -0.136, -0.1138, gaps=(2, 6, 10, 11), off=sc):
        s.u(t, 0.002)
    s.disp = _bone_disp(seed=5)
    return s


# ---------------------------------------------------------------- spine and ribs
def _vertebra(s, y, z, scale=1.0, k=0.004, lumbar=False):
    b = 0.02 * scale
    s.u(ellipsoid((0, y, z), (b * (1.15 if lumbar else 0.95), 0.011 * scale, b * 0.82)), k)
    s.u(capsule((0, y, z + b * 0.7), (0, y - 0.016 * scale, z + b * 0.7 + 0.03 * scale), 0.0052 * scale, 0.0042 * scale), k)
    for sx in (1, -1):
        s.u(capsule((sx * 0.006, y + 0.002, z + b * 0.6), (sx * (0.028 if lumbar else 0.026) * scale, y + 0.003, z + b * 0.9), 0.0048 * scale, 0.0038 * scale), k)


def _spine_z(y):
    """Thoracic curve (chest space): kyphosis."""
    return 0.07 + 0.016 * math.cos((y - 0.0) / 0.25 * 1.2)


def ribcage():
    s = S.Shape("Ribcage")
    # thoracic vertebrae T1..T12 (chest space: y 0.21 .. -0.22)
    ys = np.linspace(0.205, -0.215, 12)
    for i, y in enumerate(ys):
        _vertebra(s, y, _spine_z(y), 0.85 + 0.02 * i)
    s.many(chain([(0, y, _spine_z(y)) for y in ys], [0.008] * 12), 0.006)
    # ribs
    A = [0.075, 0.096, 0.112, 0.122, 0.13, 0.134, 0.134, 0.131, 0.125, 0.116]
    PHI = [158, 160, 160, 158, 156, 154, 150, 138, 120, 100]
    DROP = [0.035, 0.05, 0.065, 0.075, 0.085, 0.09, 0.09, 0.085, 0.07, 0.055]
    ends = []
    for i in range(10):
        y0 = 0.19 - i * 0.04
        zs = _spine_z(y0)
        back = zs + 0.012
        front = -0.08 - 0.004 * min(i, 6)
        b = (back - front) / 2.0 * (1.0 + 0.04 * i)
        zc = back - b
        a = A[i]
        for sx in (1, -1):
            pts = []
            rad = []
            n = 12
            for j in range(n + 1):
                t = j / n
                ph = math.radians(PHI[i]) * t
                x = sx * (0.02 + a * math.sin(ph) * (1.0 + 0.08 * math.sin(ph * 2)))
                z = zc + b * math.cos(ph)
                y = y0 - DROP[i] * (1.0 - math.cos(ph)) / 2.0 + 0.012 * math.sin(ph * 1.3)
                pts.append((x, y, z))
                rad.append(0.0052 + 0.0012 * math.sin(math.pi * t))
            # a flat bar: two tubes one above the other
            s.many(chain(pts, rad), 0.004)
            lo = [(p[0] * 0.995, p[1] - 0.0065, p[2]) for p in pts]
            s.many(chain(lo, [r * 0.85 for r in rad]), 0.005)
            if i < 7:
                ends.append((sx, pts[-1], i))
    # the breastbone
    s.u(rbox((0, 0.135, -0.104), (0.022, 0.026, 0.0055), 0.004, rot(-0.25, 0, 0)), 0.004)
    s.u(rbox((0, 0.05, -0.116), (0.0145, 0.062, 0.005), 0.004, rot(-0.12, 0, 0)), 0.006)
    s.u(capsule((0, -0.015, -0.12), (0, -0.04, -0.115), 0.004, 0.0025), 0.004)
    # dried cartilage from the true ribs to the breastbone
    for sx, p, i in ends:
        yy = 0.135 - i * 0.026
        q = (sx * 0.016, yy, -0.112 - 0.002 * i)
        mid = ((p[0] + q[0]) / 2 + sx * 0.008, (p[1] + q[1]) / 2 - 0.01, (p[2] + q[2]) / 2 - 0.006)
        s.many(chain([p, mid, q], [0.0042, 0.0036, 0.0034]), 0.003)
    # collarbones
    for sx in (1, -1):
        s.many(chain([(sx * 0.02, 0.158, -0.108), (sx * 0.075, 0.172, -0.104), (sx * 0.14, 0.18, -0.06),
                      (sx * 0.2, 0.198, -0.02), (sx * 0.226, 0.206, 0.0)], [0.0068, 0.0062, 0.0058, 0.0066, 0.0075]), 0.004)
        # the shoulder blade's spine, under the robe (the arm hangs from it)
        s.u(capsule((sx * 0.07, 0.18, 0.1), (sx * 0.215, 0.205, 0.035), 0.0062), 0.008)
    s.disp = _bone_disp(seed=7)
    return s


def spine_bones():
    """Lumbar spine (Spine space, origin at the waist, world 0.95) and the top of the hips."""
    s = S.Shape("SpineBones")
    ys = np.linspace(0.12, -0.035, 5)
    for i, y in enumerate(ys):
        _vertebra(s, y, 0.045 - 0.012 * math.sin(i / 4 * math.pi), 1.1 + 0.03 * i, lumbar=True)
    s.many(chain([(0, y, 0.045 - 0.012 * math.sin(i / 4 * math.pi)) for i, y in enumerate(ys)], [0.011] * 5), 0.006)
    # the sacrum's top and the iliac crests, mostly under the skirt
    s.u(rbox((0, -0.07, 0.055), (0.035, 0.03, 0.012), 0.008, rot(-0.4, 0, 0)), 0.01)
    for sx in (1, -1):
        s.many(chain([(sx * 0.03, -0.06, 0.06), (sx * 0.09, -0.04, 0.045), (sx * 0.125, -0.045, 0.0), (sx * 0.12, -0.06, -0.045)],
                     [0.008, 0.0075, 0.0072, 0.0068]), 0.006)
        s.u(rbox((sx * 0.085, -0.085, 0.02), (0.04, 0.035, 0.005), 0.004, rot(0.0, sx * 0.9, sx * 0.25)), 0.008)
    s.disp = _bone_disp(seed=9)
    return s


def neck_bones():
    s = S.Shape("NeckBones")
    ys = np.linspace(0.005, 0.105, 5)
    for i, y in enumerate(ys):
        _vertebra(s, y, -0.002 + 0.006 * math.sin(i), 0.72)
    s.many(chain([(0, y, -0.002 + 0.006 * math.sin(i)) for i, y in enumerate(ys)], [0.0065] * 5), 0.005)
    s.disp = _bone_disp(seed=11)
    return s


# ---------------------------------------------------------------- arms and hands (sx: 1 right, -1 left)
def humerus(sx):
    s = S.Shape("Humerus")
    s.u(sphere((0.004 * sx, -0.004, 0.0), 0.021))
    s.many(chain([(0, -0.018, 0), (0.002 * sx, -0.16, 0.002), (0, -0.315, 0)], [0.0095, 0.0078, 0.0088]), 0.01)
    s.u(ellipsoid((0, -0.33, 0.002), (0.022, 0.011, 0.012)), 0.01)
    s.disp = _bone_disp(seed=13)
    return s


def forearm_bones(sx):
    s = S.Shape("ForearmBones")
    # ulna (inner side) with its elbow hook, radius (thumb side) widening to the wrist
    s.u(ellipsoid((-0.006 * sx, 0.006, 0.012), (0.011, 0.018, 0.011)))
    s.many(chain([(-0.006 * sx, 0.0, 0.008), (-0.009 * sx, -0.15, 0.002), (-0.01 * sx, -0.296, 0.0)], [0.0078, 0.0058, 0.0048]), 0.006)
    s.u(ellipsoid((-0.011 * sx, -0.302, 0.002), (0.0062, 0.0062, 0.0062)), 0.004)
    s.u(sphere((0.009 * sx, -0.006, 0.0), 0.0085), 0.004)
    s.many(chain([(0.009 * sx, -0.012, 0.0), (0.011 * sx, -0.15, -0.002), (0.012 * sx, -0.29, 0.0)], [0.0055, 0.0058, 0.0085]), 0.006)
    s.u(ellipsoid((0.013 * sx, -0.302, -0.001), (0.0095, 0.0068, 0.0082)), 0.004)
    s.disp = _bone_disp(seed=15)
    return s


def hand(sx):
    """Carpals and metacarpals (the thumb's metacarpal is the finger F0a)."""
    s = S.Shape("Hand")
    rng = np.random.RandomState(21)
    for i in range(8):
        x = (-0.016 + 0.011 * (i % 4)) * sx
        y = -0.008 - 0.014 * (i // 4) + rng.uniform(-0.002, 0.002)
        s.u(ellipsoid((x, y, rng.uniform(-0.002, 0.003)), (0.0072, 0.0062, 0.0068)), 0.004)
    for f in FINGERS[1:]:
        bx, by, bz = f["base"]
        a = (bx * 0.8 * sx, -0.03, 0.0)
        b = (bx * sx, by + 0.006, bz)
        s.u(capsule(a, b, 0.0058 * f["r"], 0.0042 * f["r"]), 0.004)
        s.u(ellipsoid((bx * sx, by + 0.004, bz), (0.0075 * f["r"], 0.0072, 0.0072 * f["r"])), 0.004)
    s.disp = _bone_disp(seed=17)
    return s


def phalanx(fi, si):
    """One finger bone, from its joint down -y: knobbly ends, the tips long and pointed."""
    f = FINGERS[fi]
    L = f["len"][si]
    r = f["r"]
    s = S.Shape("Phal%d%s" % (fi, "abc"[si]))
    if fi == 0 and si == 0:            # the thumb's metacarpal
        s.u(ellipsoid((0, -0.003, 0), (0.0068, 0.006, 0.0068)))
        s.u(capsule((0, -0.004, 0), (0, -L + 0.004, 0), 0.0052, 0.0042), 0.004)
        s.u(ellipsoid((0, -L + 0.003, 0), (0.0078, 0.0065, 0.0072)), 0.004)
    elif si < 2:
        s.u(ellipsoid((0, -0.0025, 0), (0.0068 * r, 0.0048, 0.006 * r)))
        s.u(capsule((0, -0.003, 0), (0, -L + 0.004, 0), 0.0047 * r, 0.0036 * r), 0.004)
        s.u(ellipsoid((0, -L + 0.0026, 0), (0.0064 * r, 0.0046, 0.0056 * r)), 0.0035)
    else:
        s.u(ellipsoid((0, -0.0024, 0), (0.0058 * r, 0.0042, 0.0052 * r)))
        s.many(chain([(0, -0.003, 0), (0, -L * 0.55, -0.0005), (0, -L, -0.0016)], [0.0042 * r, 0.0032 * r, 0.0011]), 0.003)
    s.disp = _bone_disp(0.00022, 420.0, seed=23 + fi * 3 + si)
    return s
