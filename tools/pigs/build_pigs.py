"""The slaughterhouse's parametric pig carcass meshes (see scripts/maps/pig_carcass.gd).

    python3 -B tools/pigs/build_pigs.py <outdir>      (needs numpy, scipy, scikit-image, bpy)

An original pig, built as a signed distance field: ellipsoids and round cones
hung on a small rig (spine x3, neck, head, 4 legs x 3 bones, tail), smoothly
unioned. Each POSE moves the rig and the field is polygonised (marching cubes),
decimated in Blender to the PS2 budget per level of detail, and cut at the
elbows / hocks / neck so legs and the head are separate pieces that the shader
can hide (missing parts), with a stump cap behind each cut (shown only when
its part is hidden). Ears (lop and prick), the curly tail, teats and entrails
are explicit low-poly pieces. Open variants (gutted belly, rotted flank
breach) hollow the trunk, ring it with ribs and cut the opening with a ragged
edge. Split sides are the gutted body cut down the spine.

Writes <outdir>/pigs.bin + pigs.json (raw arrays; tools/pigs/bake_meshes.gd turns
them into assets/models/pigs/pig_meshes.res). Per vertex:
  position, normal (smooth across the cuts), COLOR rgb = painted feature
  colour x baked AO, a = hide (1 skin, 0 raw meat / fat / bone / hoof),
  UV = (wet: raw tissue gloss, opening: 1 at rims / caps / eyes, for maggots),
  CUSTOM0 (RGBA8) = (part*16/255, cap_of*16/255, blood order, soft weight).
Parts: 0 body, 1-4 legs FL FR HL HR, 5 head, 6/7 lop ears L/R, 8/9 prick ears
L/R, 10 tail, 11 teats, 12 spilled entrails, 13 entrails in the cavity.
Deterministic: no randomness except fixed-seed noise.
"""
import sys, os, json, math, heapq
import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
from skimage.measure import marching_cubes

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pigs_out"
ONLY = os.environ.get("ONLY", "")
H = float(os.environ.get("GRID", "0.0085"))

# ---------------------------------------------------------------- rig (rest: standing, snout -Z, back +Y)
BONES = {
    "root": (None, (0, 0.58, 0.05)),
    "spf": ("root", (0, 0.60, -0.12)),
    "spr": ("root", (0, 0.58, 0.22)),
    "neck": ("spf", (0, 0.62, -0.34)),
    "head": ("neck", (0, 0.64, -0.43)),
    "FL1": ("spf", (-0.135, 0.49, -0.25)), "FL2": ("FL1", (-0.135, 0.30, -0.245)), "FL3": ("FL2", (-0.135, 0.095, -0.25)),
    "FR1": ("spf", (0.135, 0.49, -0.25)), "FR2": ("FR1", (0.135, 0.30, -0.245)), "FR3": ("FR2", (0.135, 0.095, -0.25)),
    "HL1": ("spr", (-0.13, 0.53, 0.40)), "HL2": ("HL1", (-0.13, 0.25, 0.50)), "HL3": ("HL2", (-0.13, 0.095, 0.47)),
    "HR1": ("spr", (0.13, 0.53, 0.40)), "HR2": ("HR1", (0.13, 0.25, 0.50)), "HR3": ("HR2", (0.13, 0.095, 0.47)),
    "tail": ("spr", (0, 0.69, 0.565)),
}
ORDER = ["root", "spf", "spr", "neck", "head", "FL1", "FL2", "FL3", "FR1", "FR2", "FR3", "HL1", "HL2", "HL3", "HR1", "HR2", "HR3", "tail"]
LEGS = {"FL": 1, "FR": 2, "HL": 3, "HR": 4}

# primitives: kind, bone, group (part when cut), soft, k (blend), params
#   E ellipsoid (c, r[, euler]);  C round cone (a, ra, b, rb);  D elliptic disc/cylinder along z (c, rx, ry, hz)
#   group: "body", "FL".., "head";  sub=True subtracts
PRIMS = []


def E(bone, group, soft, k, c, r, eul=(0, 0, 0), sub=False, tag=""):
    PRIMS.append(dict(kind="E", bone=bone, group=group, soft=soft, k=k, c=np.array(c, float), r=np.array(r, float),
                      R=Rotation.from_euler("xyz", eul, degrees=True).as_matrix(), sub=sub, tag=tag))


def C(bone, group, soft, k, a, ra, b, rb, tag=""):
    PRIMS.append(dict(kind="C", bone=bone, group=group, soft=soft, k=k, a=np.array(a, float), ra=ra, b=np.array(b, float), rb=rb, sub=False, tag=tag))


def D(bone, group, soft, k, c, rx, ry, hz, tag=""):
    PRIMS.append(dict(kind="D", bone=bone, group=group, soft=soft, k=k, c=np.array(c, float), rx=rx, ry=ry, hz=hz,
                      R=np.eye(3), sub=False, tag=tag))


# trunk: a barrel with a dip behind the shoulders, round hams, a sagging belly
E("spf", "body", 0.65, 0.06, (0, 0.585, -0.17), (0.225, 0.255, 0.24), tag="chest")
E("root", "body", 1.0, 0.07, (0, 0.565, 0.05), (0.262, 0.272, 0.30), tag="barrel")
E("root", "body", 1.0, 0.07, (0, 0.45, 0.06), (0.215, 0.15, 0.30), tag="belly")
E("spr", "body", 0.6, 0.06, (0, 0.60, 0.33), (0.235, 0.245, 0.25), tag="rump")
E("spf", "body", 0.15, 0.05, (0, 0.80, -0.08), (0.10, 0.04, 0.30), tag="ridge")
for s in (-1, 1):
    L = "FL" if s < 0 else "FR"
    Hh = "HL" if s < 0 else "HR"
    E(Hh + "1", "body", 0.75, 0.06, (s * 0.115, 0.50, 0.44), (0.125, 0.185, 0.15), tag="ham")
    E(L + "1", "body", 0.5, 0.05, (s * 0.125, 0.53, -0.24), (0.105, 0.155, 0.12), tag="shoulder")
    # fore leg: upper arm (body) to the elbow, forearm (leg part) to the fetlock, pastern, two toes, dewclaws
    C(L + "1", "body", 0.35, 0.04, (s * 0.135, 0.47, -0.25), 0.082, (s * 0.135, 0.30, -0.245), 0.058)
    C(L + "2", L, 0.0, 0.02, (s * 0.135, 0.30, -0.245), 0.053, (s * 0.135, 0.095, -0.25), 0.034)
    C(L + "3", L, 0.0, 0.015, (s * 0.135, 0.095, -0.25), 0.033, (s * 0.135, 0.040, -0.275), 0.031)
    for t in (-1, 1):
        E(L + "3", L, 0.0, 0.006, (s * 0.135 + t * 0.019, 0.034, -0.288), (0.020, 0.033, 0.041), (12, 0, 0), tag="toe")
        E(L + "3", L, 0.0, 0.006, (s * 0.135 + t * 0.03, 0.078, -0.222), (0.011, 0.016, 0.013), tag="dew")
    E(L + "3", L, 0.0, 0.003, (s * 0.135, 0.02, -0.30), (0.0045, 0.03, 0.03), sub=True, tag="cleft")
    # hind leg: thigh (body) to the hock, cannon (leg part), pastern, toes, dewclaws, the point of the hock
    C(Hh + "1", "body", 0.5, 0.05, (s * 0.13, 0.50, 0.42), 0.10, (s * 0.13, 0.25, 0.50), 0.056)
    E(Hh + "1", "body", 0.0, 0.02, (s * 0.13, 0.275, 0.545), (0.028, 0.045, 0.03), tag="hockpt")
    C(Hh + "2", Hh, 0.0, 0.02, (s * 0.13, 0.25, 0.50), 0.05, (s * 0.13, 0.095, 0.47), 0.034)
    C(Hh + "3", Hh, 0.0, 0.015, (s * 0.13, 0.095, 0.47), 0.033, (s * 0.13, 0.040, 0.445), 0.031)
    for t in (-1, 1):
        E(Hh + "3", Hh, 0.0, 0.006, (s * 0.13 + t * 0.019, 0.034, 0.432), (0.020, 0.033, 0.041), (12, 0, 0), tag="toe")
        E(Hh + "3", Hh, 0.0, 0.006, (s * 0.13 + t * 0.03, 0.078, 0.50), (0.011, 0.016, 0.013), tag="dew")
    E(Hh + "3", Hh, 0.0, 0.003, (s * 0.13, 0.02, 0.418), (0.0045, 0.03, 0.03), sub=True, tag="cleft")
# neck and head: thick neck, jowls, cranium, brow, the snout tapering to its disc
E("neck", "body", 0.8, 0.07, (0, 0.60, -0.35), (0.19, 0.21, 0.13), tag="neck")
E("head", "head", 0.1, 0.05, (0, 0.66, -0.48), (0.14, 0.14, 0.165), tag="cranium")
E("head", "head", 0.15, 0.05, (0, 0.665, -0.56), (0.10, 0.09, 0.10), (-25, 0, 0), tag="brow")
for s in (-1, 1):
    E("head", "head", 1.0, 0.05, (s * 0.088, 0.53, -0.46), (0.105, 0.11, 0.13), tag="jowl")
E("head", "head", 0.9, 0.05, (0, 0.49, -0.47), (0.10, 0.07, 0.12), tag="chin")
C("head", "head", 0.2, 0.035, (0, 0.59, -0.56), 0.10, (0, 0.547, -0.70), 0.085, tag="snout")
D("head", "head", 0.0, 0.006, (0, 0.545, -0.722), 0.089, 0.076, 0.02, tag="disc")
for s in (-1, 1):
    E("head", "head", 0.0, 0.004, (s * 0.031, 0.542, -0.745), (0.014, 0.021, 0.02), sub=True, tag="nostril")
    E("head", "head", 0.0, 0.004, (s * 0.104, 0.665, -0.565), (0.018, 0.008, 0.022), (0, s * 25, 0), sub=True, tag="eye")
E("head", "head", 0.0, 0.006, (0, 0.478, -0.61), (0.07, 0.009, 0.09), sub=True, tag="mouth")

# the inside: spine column (shows on split sides), the cavity, ribs (open variants only)
SPINE = dict(a=np.array([0, 0.745, -0.36]), b=np.array([0, 0.74, 0.50]), r=0.034)
CAVITY = dict(c=np.array([0, 0.565, 0.0]), r=np.array([0.195, 0.195, 0.40]))

# ---------------------------------------------------------------- poses
# bone: euler xyz degrees about the bone's head (x +: legs swing forward / nose up; z +: foot to +X)
POSES = {
    "stand": dict(G=("none",), rot={}),
    "side_stiff": dict(G=("side",), floor=True, rot={
        "FL1": (38, 0, -14), "FL2": (-6, 0, 0), "FR1": (30, 0, -24), "FR2": (-10, 0, 0),
        "HL1": (-40, 0, -10), "HL2": (14, 0, 0), "HR1": (-30, 0, -22), "HR2": (10, 0, 0),
        "neck": (6, 0, 0), "head": (4, 0, 0), "tail": (-30, 0, 0)}),
    "side_bent": dict(G=("side",), floor=True, rot={
        "FL1": (55, 0, -6), "FL2": (-95, 0, 0), "FL3": (-30, 0, 0), "FR1": (65, 0, -22), "FR2": (-105, 0, 0), "FR3": (-25, 0, 0),
        "HL1": (40, 0, -8), "HL2": (-75, 0, 0), "HL3": (20, 0, 0), "HR1": (50, 0, -20), "HR2": (-85, 0, 0), "HR3": (25, 0, 0),
        "spf": (-6, 0, 0), "neck": (-22, 0, 0), "head": (-12, 0, 0), "tail": (-40, 0, 0)}),
    "back": dict(G=("back",), floor=True, rot={
        "FL1": (22, 0, -30), "FL2": (-25, 0, 0), "FR1": (16, 0, 34), "FR2": (-35, 0, 0),
        "HL1": (-18, 0, -28), "HL2": (20, 0, 0), "HR1": (-26, 0, 30), "HR2": (25, 0, 0),
        "neck": (8, 0, 22), "head": (10, 0, 12), "tail": (-20, 0, 0)}),
    "belly": dict(G=("belly",), floor=True, rot={
        "FL1": (62, 0, -14), "FL2": (22, 0, 0), "FR1": (56, 0, 18), "FR2": (26, 0, 0),
        "HL1": (-62, 0, -16), "HL2": (-28, 0, 0), "HR1": (-58, 0, 20), "HR2": (-32, 0, 0),
        "neck": (-14, 10, 0), "head": (-10, 6, 0), "tail": (-10, 20, 0)}),
    "curled": dict(G=("side",), floor=True, rot={
        "spf": (-22, 0, 0), "spr": (20, 0, 0), "neck": (-28, 0, 0), "head": (-18, 0, 0),
        "FL1": (40, 0, -8), "FL2": (-80, 0, 0), "FR1": (50, 0, -20), "FR2": (-90, 0, 0),
        "HL1": (55, 0, -8), "HL2": (-60, 0, 0), "HR1": (62, 0, -18), "HR2": (-70, 0, 0), "tail": (-50, 0, 0)}),
    "hang": dict(G=("hang",), rot={
        "HL1": (-95, 0, -12), "HL2": (5, 0, 0), "HL3": (25, 0, 0), "HR1": (-95, 0, 12), "HR2": (5, 0, 0), "HR3": (25, 0, 0),
        "FL1": (78, 0, -6), "FL2": (8, 0, 0), "FR1": (74, 0, 8), "FR2": (12, 0, 0),
        "spr": (-6, 0, 0), "neck": (4, 0, 0), "head": (6, 0, 0), "tail": (40, 0, 0)}),
    "flat": dict(G=("half",), floor=True, rot={
        "FL1": (30, 0, 0), "HL1": (-35, 0, 0), "FR1": (30, 0, 0), "HR1": (-35, 0, 0), "neck": (0, 0, 0)}),
}


def gmat(kind):
    M = np.eye(4)
    if kind == "side":
        M[:3, :3] = Rotation.from_euler("z", 90, degrees=True).as_matrix()
    elif kind == "back":
        M[:3, :3] = Rotation.from_euler("z", 180, degrees=True).as_matrix()
    elif kind == "hang":
        M[:3, :3] = Rotation.from_euler("x", -90, degrees=True).as_matrix()
    elif kind == "half":
        M[:3, :3] = Rotation.from_euler("z", -90, degrees=True).as_matrix()
    return M


def fk(pose):
    rot = POSES[pose]["rot"]
    W = {}
    for b in ORDER:
        par, h = BONES[b]
        h = np.array(h, float)
        R = np.eye(4)
        if b in rot:
            R[:3, :3] = Rotation.from_euler("xyz", rot[b], degrees=True).as_matrix()
        T = np.eye(4); T[:3, 3] = h
        Ti = np.eye(4); Ti[:3, 3] = -h
        local = T @ R @ Ti
        W[b] = (W[par] if par else np.eye(4)) @ local
    G = gmat(POSES[pose]["G"][0])
    for b in W:
        W[b] = G @ W[b]
    # place it: lying poses rest on the floor (y 0) centred on the barrel; hanging ones hang from the hocks
    T = np.eye(4)
    if POSES[pose]["G"][0] == "hang":
        h = (xp(W["HL2"], BONES["HL2"][1]) + xp(W["HR2"], BONES["HR2"][1])) * 0.5
        T[:3, 3] = -h
    elif POSES[pose]["G"][0] != "none":
        lo = 1e9
        for p in PRIMS:
            if p["kind"] != "E" or p["sub"]:
                continue
            M = W[p["bone"]]
            for u in np.linspace(0, 2 * np.pi, 24, endpoint=False):
                for v in np.linspace(-1.4, 1.4, 9):
                    q = np.array([np.cos(u) * np.cos(v), np.sin(v), np.sin(u) * np.cos(v)]) * p["r"]
                    lo = min(lo, xp(M, p["c"] + p["R"] @ q)[1])
        c = xp(W["root"], BONES["root"][1])
        T[:3, 3] = [-c[0], -lo - POSES[pose].get("sink", 0.025), -c[2]]
    for b in W:
        W[b] = T @ W[b]
    return W


def xp(M, p):
    return (M[:3, :3] @ np.asarray(p, float).T).T + M[:3, 3]


# ---------------------------------------------------------------- SDF

def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def vnoise3(p, s=0):
    """smooth value noise 0..1 on Nx3 points"""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for dz in (0, 1):
        for dy in (0, 1):
            for dx in (0, 1):
                ix, iy, iz = i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz
                h = (ix * 73856093) ^ (iy * 19349663) ^ (iz * 83492791) ^ (s * 2654435761)
                h = (h ^ (h >> 13)) * 1274126177
                h = (h ^ (h >> 16)) & 0xFFFF
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * (h / 65535.0)
    return out


def posed_prims(W):
    out = []
    for p in PRIMS:
        M = W[p["bone"]]
        q = dict(p)
        if p["kind"] in ("E", "D"):
            q["c"] = xp(M, p["c"])
            q["R"] = M[:3, :3] @ p["R"]
        else:
            q["a"] = xp(M, p["a"]); q["b"] = xp(M, p["b"])
        out.append(q)
    return out


def d_prim(q, P):
    if q["kind"] == "E":
        l = (P - q["c"]) @ q["R"]
        r = q["r"]
        k0 = np.linalg.norm(l / r, axis=1)
        k1 = np.linalg.norm(l / (r * r), axis=1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    if q["kind"] == "C":
        a, b = q["a"], q["b"]
        ba = b - a
        t = np.clip(((P - a) @ ba) / (ba @ ba), 0, 1)
        r = q["ra"] + (q["rb"] - q["ra"]) * t
        return np.linalg.norm(P - (a + t[:, None] * ba), axis=1) - r
    if q["kind"] == "D":
        l = (P - q["c"]) @ q["R"]
        dxy = (np.sqrt((l[:, 0] / q["rx"]) ** 2 + (l[:, 1] / q["ry"]) ** 2) - 1.0) * min(q["rx"], q["ry"])
        dz = np.abs(l[:, 2]) - q["hz"]
        o = np.stack([dxy, dz], 1)
        return np.minimum(np.maximum(dxy, dz), 0) + np.linalg.norm(np.maximum(o, 0), axis=1)
    raise ValueError


def d_ell(P, c, r, M=None):
    l = P - c if M is None else (P - xp(M, c)) @ M[:3, :3]
    k0 = np.linalg.norm(l / r, axis=1)
    k1 = np.linalg.norm(l / (r * r), axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


class Field:
    """the pig's distance field in one pose (+ an open variant / split side)"""

    def __init__(self, pose, opening="", split=False):
        self.pose, self.opening, self.split = pose, opening, split
        self.W = fk(pose)
        self.Q = posed_prims(self.W)
        self.floor = POSES[pose].get("floor", False)
        self.Mroot = self.W["root"]
        self.Minv = np.linalg.inv(self.Mroot)

    def skin(self, P, parts=False):
        d = np.full(len(P), 1e3)
        dm = []
        for q in self.Q:
            di = d_prim(q, P)
            dm.append(di)
            if q["sub"]:
                d = smax(d, -di, q["k"])
            else:
                d = smin(d, di, q["k"])
        return (d, dm) if parts else d

    def rest_root(self, P):
        return xp(self.Minv, P)

    def cavity(self, P):
        R = self.rest_root(P)
        return d_ell(R, CAVITY["c"], CAVITY["r"])

    def ribs(self, P):
        R = self.rest_root(P)
        c, r = CAVITY["c"], CAVITY["r"]
        x, y, z = R[:, 0], R[:, 1] - c[1], R[:, 2]
        a, b = r[0] * 0.97, r[1] * 0.97
        e2 = (np.sqrt((x / a) ** 2 + (y / b) ** 2) - 1.0) * min(a, b)
        z0, dz, n = -0.33, 0.062, 8
        zk = np.clip(np.round((z - z0) / dz), 0, n - 1) * dz + z0
        # (ribs shrink toward the back of the chest)
        d = np.sqrt(e2 ** 2 + (z - zk) ** 2) - 0.0115
        d = np.maximum(d, (c[1] - 0.06) - R[:, 1] - 0.0 * x)      # only the upper two thirds (the belly side is open)
        spine = np.linalg.norm(np.stack([x, (R[:, 1] - (c[1] + b - 0.01)) * 1.4], 1), axis=1) - 0.026
        spine = np.maximum(spine, np.abs(z - 0.05) - 0.42)
        dia = d_ell(R, np.array([0, c[1], 0.12]), np.array([a, b, 0.012]))
        return np.minimum(np.minimum(d, spine), dia)

    def opening_d(self, P):
        R = self.rest_root(P)
        n = vnoise3(R * 26.0, 5) - 0.5
        n2 = vnoise3(R * 60.0, 9) - 0.5
        if self.opening == "belly":
            if self.pose == "hang":
                d = d_ell(R, np.array([0, 0.33, 0.02]), np.array([0.085, 0.13, 0.40]))
            else:
                d = d_ell(R, np.array([0, 0.33, 0.0]), np.array([0.075, 0.12, 0.34]))
            return d + n * 0.022 + n2 * 0.008
        if self.opening == "flank":
            d = d_ell(R, np.array([0.235, 0.63, 0.02]), np.array([0.11, 0.12, 0.19]), None)
            return d + n * 0.045 + n2 * 0.014
        return None

    def solid(self, P):
        d = self.skin(P)
        if self.opening or self.split:
            cav = self.cavity(P)
            d = smax(d, -cav, 0.01)
            d = np.minimum(d, np.maximum(self.ribs(P), cav - 0.012))
            o = self.opening_d(P)
            if o is not None:
                d = smax(d, -o, 0.006)
        if self.split:
            R = self.rest_root(P)
            d = np.maximum(d, -(R[:, 0] - 0.004))
        if self.floor:
            d = np.maximum(d, -(P[:, 1] + 0.0))
        return d


# ---------------------------------------------------------------- polygonise + decimate (Blender)

def polygonise(F, h=H):
    # bounds from the posed primitives
    pts = []
    for q in F.Q:
        if q["kind"] in ("E", "D"):
            rr = (max(q["r"]) if q["kind"] == "E" else max(q["rx"], q["ry"], q["hz"])) + 0.03
            pts += [q["c"] - rr, q["c"] + rr]
        else:
            rr = max(q["ra"], q["rb"]) + 0.03
            pts += [q["a"] - rr, q["a"] + rr, q["b"] - rr, q["b"] + rr]
    pts = np.array(pts)
    lo, hi = pts.min(0), pts.max(0)
    if F.floor:
        lo[1] = -0.02
    n = np.ceil((hi - lo) / h).astype(int) + 1
    xs = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    G = np.stack(np.meshgrid(*xs, indexing="ij"), -1).reshape(-1, 3)
    vals = np.empty(len(G), np.float32)
    CH = 400000
    for i in range(0, len(G), CH):
        vals[i:i + CH] = F.solid(G[i:i + CH])
    vol = vals.reshape(n)
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(h, h, h))
    v = v + lo
    # winding: outward = increasing field
    c = v[f].mean(1)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    eps = h * 0.5
    g = F.solid(c + fn / np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12) * eps) - F.solid(c)
    if np.mean(g > 0) < 0.5:
        f = f[:, ::-1]
    return v, f


def bl_mesh(v, f, name="m"):
    import bpy
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], f.tolist())
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def decimate(v, f, target, keep=None):
    """keep: per-vertex 0..1, how much to protect it (the snout, eyes, trotters)"""
    import bpy, bmesh
    ob = bl_mesh(v, f)
    # a light smoothing first (marching cubes stair noise), then collapse to the target
    sm = ob.modifiers.new("s", "SMOOTH"); sm.factor = 0.5; sm.iterations = 1
    dm = ob.modifiers.new("d", "DECIMATE"); dm.ratio = min(1.0, target / max(len(f), 1)); dm.use_collapse_triangulate = True
    if keep is not None:
        vg = ob.vertex_groups.new(name="k")
        for i, w in enumerate(1.0 - keep):
            vg.add([i], float(w), "REPLACE")
        dm.vertex_group = "k"
        dm.vertex_group_factor = float(os.environ.get("VGF", "4.0"))
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
    return bm


def drop_islands(bm, frac):
    """drop small loose pieces (ribs and bits inside a cavity) from a low level of detail"""
    import bmesh
    bm.faces.ensure_lookup_table()
    seen = set()
    comps = []
    for f0 in bm.faces:
        if f0 in seen:
            continue
        comp = [f0]; seen.add(f0); st = [f0]
        while st:
            f = st.pop()
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g); comp.append(g); st.append(g)
        comps.append(comp)
    tot = sum(f.calc_area() for f in bm.faces)
    kill = [f for c in comps if sum(f.calc_area() for f in c) < frac * tot for f in c]
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="FACES")


# ---------------------------------------------------------------- cuts (legs at the elbow / hock, head at the neck)

def cut_planes(F):
    W = F.W
    cuts = []
    for L, part in LEGS.items():
        j = BONES[L + "2"][1]
        f = BONES[L + "3"][1]
        co = xp(W[L + "2"], j)
        no = xp(W[L + "2"], f) - co
        no /= np.linalg.norm(no)
        co = co + no * 0.01
        cuts.append(dict(part=part, group=L, co=co, no=no, R=0.085, seed=xp(W[L + "3"], np.array(f) + np.array([0, -0.05, -0.03 if L[0] == "F" else -0.03]))))
    hco = xp(W["head"], (0, 0.60, -0.405))
    hno = xp(W["head"], (0, 0.60, -0.6)) - hco
    hno /= np.linalg.norm(hno)
    cuts.append(dict(part=5, group="head", co=hco, no=hno, R=0.26, seed=xp(W["head"], (0, 0.545, -0.76))))
    return cuts


def apply_cuts(bm, F, cuts, rings):
    """bisect each cut's region, flood its part off, split the seam, cap the body side.
    returns per-face part / capof / capring arrays and the cap plane normals."""
    import bmesh
    bm.faces.ensure_lookup_table()
    lay_part = bm.faces.layers.int.new("part")
    lay_cap = bm.faces.layers.int.new("capof")
    lay_ring = bm.faces.layers.int.new("ring")
    group_of = {q_i: q["group"] for q_i, q in enumerate(F.Q)}

    def face_group(fc):
        c = np.array([list(fc.calc_center_median())])
        _, dm = F.skin(c, parts=True)
        best, bi = 1e9, 0
        for i, q in enumerate(F.Q):
            if q["sub"]:
                continue
            if dm[i][0] < best:
                best, bi = dm[i][0], i
        return group_of[bi]

    caps = []
    for cut in cuts:
        co, no = cut["co"], cut["no"]
        bm.faces.ensure_lookup_table()
        # the ring of faces straddling the plane around the cut point (one connected band)
        strad = []
        for fc in bm.faces:
            if fc[lay_part] != 0 or fc[lay_cap] != 0:
                continue
            ds = [(np.array(vv.co) - co) @ no for vv in fc.verts]
            if min(ds) < 0 < max(ds):
                dv = min(np.linalg.norm(np.array(vv.co) - co) for vv in fc.verts)
                if dv < cut["R"] * 1.6:
                    strad.append(fc)
        if not strad:
            continue
        sset = set(strad)
        first = min(strad, key=lambda fc: np.linalg.norm(np.array(fc.calc_center_median()) - co))
        region = {first}
        st = [first]
        while st:
            fc = st.pop()
            for e in fc.edges:
                for g in e.link_faces:
                    if g in sset and g not in region:
                        region.add(g); st.append(g)
        # (and the faces touching the band, so the cut edges close)
        region = list(region)
        geom = list(set(region) | {e for fc in region for e in fc.edges} | {vv for fc in region for vv in fc.verts})
        res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-7, plane_co=co.tolist(), plane_no=no.tolist())
        cut_edges = {e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)}
        # flood from the seed (the trotter / the snout) without crossing the seam
        bm.faces.ensure_lookup_table()
        seedp = cut["seed"]
        best, sf = 1e9, None
        for fc in bm.faces:
            if fc[lay_part] != 0 or fc[lay_cap] != 0:
                continue
            c = np.array(fc.calc_center_median())
            if (c - co) @ no < 0.004:
                continue
            d = np.linalg.norm(c - seedp)
            if d < best:
                best, sf = d, fc
        if sf is None:
            continue
        seen = {sf}
        st = [sf]
        while st:
            fc = st.pop()
            for e in fc.edges:
                if e in cut_edges:
                    continue
                for g in e.link_faces:
                    if g not in seen and g[lay_part] == 0 and g[lay_cap] == 0:
                        gc = np.array(g.calc_center_median())
                        if (gc - co) @ no < 0 or np.linalg.norm(gc - co) > (0.5 if cut["part"] < 5 else 0.6):
                            continue
                        seen.add(g); st.append(g)
        ok = len(seen) < 0.45 * len(bm.faces)
        if not ok and os.environ.get("DBG"):
            print("  leak", cut["part"], len(seen), len(bm.faces), len(cut_edges), len(region))
        if not ok:
            # leaked: classify by side of the plane near the limb instead
            seen = set()
            for fc in bm.faces:
                c = np.array(fc.calc_center_median())
                if (c - co) @ no > 0 and face_group(fc) == cut["group"] and fc[lay_part] == 0:
                    seen.add(fc)
            print("  cut leak fallback", cut["part"], len(seen))
        for fc in seen:
            fc[lay_part] = cut["part"]
        if os.environ.get("DBG"):
            print("   cut", cut["part"], "band", len(region), "cutedges", len(cut_edges), "seen", len(seen), "ok", ok)
        # seam edges: between the part and the rest
        seam = [e for e in bm.edges if len(e.link_faces) == 2 and (e.link_faces[0][lay_part] == cut["part"]) != (e.link_faces[1][lay_part] == cut["part"])]
        if os.environ.get("DBG"):
            bd = [e for f in seen for e in f.edges if any(g not in seen for g in e.link_faces)]
            print("   seam", len(seam), "boundary of seen", len(bd), "linkcounts", sorted(set(len(e.link_faces) for e in bd)), "parts", sorted(set(g[lay_part] for e in bd for g in e.link_faces)))
        if not seam:
            continue
        bmesh.ops.split_edges(bm, edges=seam)
        # the body side's boundary loops
        bnd = [e for e in bm.edges if e.is_boundary and e.link_faces[0][lay_part] != cut["part"] and e.link_faces[0][lay_cap] == 0]
        if os.environ.get("DBG"):
            print("   bnd0", len(bnd), [round(float((np.array(e.verts[0].co) - co) @ no), 4) for e in bnd[:6]], [round(float(np.linalg.norm(np.array(e.verts[0].co) - co)), 3) for e in bnd[:6]])
        bnd = [e for e in bnd if abs((np.array(e.verts[0].co) - co) @ no) < 2e-3 and np.linalg.norm(np.array(e.verts[0].co) - co) < cut["R"] + 0.05]
        loops = chain_loops(bnd)
        if os.environ.get("DBG"):
            print("   loops", [len(l) for l in loops], "bnd", len(bnd))
        for lp in loops:
            if len(lp) < 3:
                continue
            P = np.array([list(vv.co) for vv in lp])
            cen = P.mean(0)
            # orient: the loop's winding as seen along no
            nrm = np.zeros(3)
            for i in range(len(P)):
                nrm += np.cross(P[i] - cen, P[(i + 1) % len(P)] - cen)
            if nrm @ no < 0:
                P = P[::-1]
            levels = rings
            prev = [bm.verts.new(p.tolist()) for p in P]
            ringpos = [1.0, 0.82, 0.36][:levels] if levels > 1 else [1.0]
            for li in range(1, len(ringpos)):
                t = ringpos[li]
                cur = [bm.verts.new((cen + (p - cen) * t).tolist()) for p in P]
                for i in range(len(P)):
                    j = (i + 1) % len(P)
                    for tri in ((prev[i], prev[j], cur[j]), (prev[i], cur[j], cur[i])):
                        fc = bm.faces.new(tri)
                        fc[lay_cap] = cut["part"]; fc[lay_ring] = li - 1
                prev = cur
            c = bm.verts.new(cen.tolist())
            for i in range(len(P)):
                j = (i + 1) % len(P)
                fc = bm.faces.new((prev[i], prev[j], c))
                fc[lay_cap] = cut["part"]; fc[lay_ring] = len(ringpos) - 1 if levels > 1 else 9
            caps.append(dict(part=cut["part"], co=cen, no=no))
    return caps


def chain_loops(edges):
    adj = {}
    for e in edges:
        a, b = e.verts
        adj.setdefault(a, []).append(b)
        adj.setdefault(b, []).append(a)
    used = set()
    loops = []
    for start in list(adj.keys()):
        if start in used:
            continue
        lp = [start]
        used.add(start)
        prev, cur = None, start
        while True:
            nxt = [n for n in adj[cur] if n is not prev and n not in used]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
            lp.append(cur)
            used.add(cur)
        loops.append(lp)
    return loops


# ---------------------------------------------------------------- explicit pieces

def leaf(base, fwd, nrm, L, W, cup, nu, nv, droop, tipw=0.15, th=0.007):
    """an ear: a cupped two-sided leaf from base along fwd, its face toward nrm, curving
    by droop (radians, toward -nrm). returns verts, tris"""
    fwd = np.asarray(fwd, float); fwd /= np.linalg.norm(fwd)
    nrm = np.asarray(nrm, float); nrm = nrm - fwd * (nrm @ fwd); nrm /= np.linalg.norm(nrm)
    side = np.cross(nrm, fwd)
    G = np.zeros((nu + 1, nv + 1, 3)); GN = np.zeros((nu + 1, nv + 1, 3))
    c = np.array(base, float)
    for i in range(nu + 1):
        u = i / nu
        a = droop * u
        d = fwd * math.cos(a) - nrm * math.sin(a)
        n = nrm * math.cos(a) + fwd * math.sin(a)
        if i > 0:
            c = c + d * (L / nu)
        w = W * (math.sin(math.pi * (0.3 + 0.7 * u)) * (1 - u) * 1.25 + tipw * (1 - u) + 0.015)
        for j in range(nv + 1):
            v = -1 + 2 * j / nv
            G[i, j] = c + side * (w * v) + n * (cup * W * v * v)
            GN[i, j] = n
    V, T = [], []
    for sgn in (1, -1):
        b0 = len(V)
        for i in range(nu + 1):
            for j in range(nv + 1):
                V.append(G[i, j] + GN[i, j] * th * 0.5 * sgn)
        for i in range(nu):
            for j in range(nv):
                a = b0 + i * (nv + 1) + j
                b, c_, d_ = a + 1, a + nv + 1, a + nv + 2
                T += [(a, d_, c_), (a, b, d_)] if sgn > 0 else [(a, c_, d_), (a, d_, b)]
    # the rim: close the two skins along the free edges
    if th > 0:
        n1 = (nu + 1) * (nv + 1)
        edge = [(i, 0) for i in range(1, nu + 1)] + [(nu, j) for j in range(1, nv + 1)] + [(i, nv) for i in range(nu - 1, 0, -1)]
        edge = [(1, 0)] + edge if False else edge
        loop = [(i, 0) for i in range(nu + 1)] + [(nu, j) for j in range(1, nv + 1)] + [(i, nv) for i in range(nu - 1, -1, -1)]
        for k in range(len(loop) - 1):
            a = loop[k][0] * (nv + 1) + loop[k][1]; b = loop[k + 1][0] * (nv + 1) + loop[k + 1][1]
            T += [(a, a + n1, b + n1), (a, b + n1, b)]
    return np.array(V), np.array(T)


def ears(F, lod):
    W = F.W["head"]
    out = []
    nu, nv = [(3, 2), (2, 1), (1, 1)][lod]
    th = [0.007, 0.0, 0.0][lod]
    for s in (-1, 1):
        # lop: a broad flap off the top of the head, hanging forward over the eye
        v, t = leaf((s * 0.07, 0.745, -0.45), (s * 0.42, 0.32, -0.85), (s * 0.35, 0.93, 0.05), 0.20, 0.08, 0.16, nu, nv, 1.25, th=th)
        out.append((6 if s < 0 else 7, xp(W, v), t))
        # prick: upright, pointed, tipped forward
        v, t = leaf((s * 0.066, 0.76, -0.45), (s * 0.4, 1.0, -0.1), (s * 0.3, 0.1, -1.0), 0.15, 0.06, 0.32, nu, nv, -0.45, tipw=0.0, th=th)
        out.append((8 if s < 0 else 9, xp(W, v), t))
    return out


def tube(path, radius, sides, close=True):
    path = np.asarray(path, float)
    V, T = [], []
    n = len(path)
    prevn = None
    for i in range(n):
        tng = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
        tng /= max(np.linalg.norm(tng), 1e-9)
        ref = np.array([0, 1, 0]) if prevn is None else prevn
        nx = np.cross(tng, ref)
        if np.linalg.norm(nx) < 1e-4:
            nx = np.cross(tng, np.array([1, 0, 0]))
        nx /= np.linalg.norm(nx)
        ny = np.cross(nx, tng)
        prevn = ny
        r = radius[i] if hasattr(radius, "__len__") else radius
        for k in range(sides):
            a = 2 * math.pi * k / sides
            V.append(path[i] + (nx * math.cos(a) + ny * math.sin(a)) * r)
    for i in range(n - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            c = a + sides
            d = b + sides
            T += [(a, b, d), (a, d, c)]
    if close:
        V.append(path[-1] + (path[-1] - path[-2]) * 0.3)
        e = len(V) - 1
        for k in range(sides):
            a = (n - 1) * sides + k
            b = (n - 1) * sides + (k + 1) % sides
            T.append((a, b, e))
    return np.array(V), np.array(T)


def tail(F, lod):
    if lod >= 2:
        return []
    W = F.W["tail"]
    segs, sides = [(16, 4), (8, 3)][lod]
    pts, rr = [], []
    base = np.array([0, 0.69, 0.565])
    for i in range(segs + 1):
        u = i / segs
        a = u * 2.4 * 2 * math.pi
        R = 0.028 * (0.35 + u)
        pts.append(base + np.array([math.sin(a) * R, -0.06 * u - math.cos(a) * R * 0.8 + R * 0.8, 0.04 * u + 0.03 * math.sin(a * 0.5) * u]))
        rr.append(0.013 * (1 - 0.55 * u))
    v, t = tube(pts, rr, sides)
    return [(10, xp(W, v), t)]


def surface_hit(F, p0, d, maxd=0.6):
    """march from p0 (inside) along d to the skin; returns the point and outward normal"""
    d = np.asarray(d, float) / np.linalg.norm(d)
    ts = np.linspace(0, maxd, 600)
    P = p0[None, :] + ts[:, None] * d[None, :]
    vals = F.solid(P)
    idx = np.argmax(vals > 0)
    if vals[idx] <= 0:
        idx = len(ts) - 1
    p = P[idx]
    e = 0.003
    g = np.array([F.solid(np.array([p + ax * e]))[0] - F.solid(np.array([p - ax * e]))[0] for ax in np.eye(3)])
    return p, g / max(np.linalg.norm(g), 1e-9)


def teats(F, lod):
    if lod >= 1:
        return []
    M = F.W["root"]
    V, T = [], []
    for s in (-1, 1):
        for z in np.linspace(-0.24, 0.27, 6):
            p0 = xp(M, (s * 0.06, 0.5, z))
            dn = M[:3, :3] @ np.array([s * 0.15, -1, 0])
            p, n = surface_hit(F, p0, dn)
            v, t = tube([p - n * 0.006, p + n * 0.016], [0.0085, 0.006], 5)
            T += (t + len(V)).tolist()
            V += v.tolist()
    return [(11, np.array(V), np.array(T))]


def coil(rng, start, n, step, bounds_fn, turn=1.2, y_fn=None):
    pts = [np.array(start, float)]
    ang = rng.uniform(0, 2 * math.pi)
    for i in range(n):
        ang += rng.uniform(-turn, turn)
        p = pts[-1] + np.array([math.cos(ang), 0, math.sin(ang)]) * step
        p = bounds_fn(p)
        if y_fn:
            p[1] = y_fn(i, p)
        pts.append(p)
    return pts


def entrails(F, lod):
    """spilled guts on the floor beside a belly opening (part 12) and a mass in the cavity (part 13)"""
    if lod >= 2:
        return []
    rng = np.random.default_rng(77)
    M = F.W["root"]
    sides, step, n = [(5, 0.05, 26), (3, 0.09, 10)][lod]
    out = []
    # opening centre and its outward direction (posed)
    oc = xp(M, (0, 0.33, 0.0))
    on = M[:3, :3] @ np.array([0, -1, 0])
    hz = np.array([on[0], 0, on[2]])
    if np.linalg.norm(hz) < 0.3:
        hz = np.array([1.0, 0, 0])
    hz /= np.linalg.norm(hz)
    centre = np.array([oc[0], 0.0, oc[2]]) + hz * 0.32
    ax = M[:3, :3] @ np.array([0, 0, 1]); ax[1] = 0; ax /= max(np.linalg.norm(ax), 1e-6)
    def fb(p):
        q = p - centre
        a = q @ ax; b = q @ hz
        a = np.clip(a, -0.28, 0.28); b = np.clip(b, -0.17, 0.17)
        return centre + ax * a + hz * b + np.array([0, p[1] - centre[1], 0])
    V, T = [], []
    for k in range(2):
        st0 = oc + ax * (k * 0.1 - 0.05)
        c0 = centre + ax * (k * 0.12 - 0.06)
        # out of the cut, sagging down to the floor (a hanging loop, not a straight rod)
        pts = [st0 - on * 0.04, st0 + on * 0.05]
        for u in (0.3, 0.6, 0.85):
            q = st0 + (c0 - st0) * u
            q[1] = max(0.035, st0[1] * (1 - u) ** 2 + 0.03)
            pts.append(q)
        pts += coil(rng, centre + ax * (k * 0.12 - 0.06), n // 2, step, fb, y_fn=lambda i, p: 0.03 + 0.012 * (i % 3 == 0))[0:]
        v, t = tube(pts, 0.027, sides)
        T += (t + len(V)).tolist(); V += v.tolist()
    # the stomach / liver lumps
    for c, r in ((centre + ax * 0.1 + hz * 0.06 + np.array([0, 0.04, 0]), (0.09, 0.045, 0.07)), (centre - ax * 0.15 + np.array([0, 0.03, 0]), (0.08, 0.03, 0.06))):
        v, t = lump(c, r, [6, 4][lod], [3, 2][lod])
        T += (t + len(V)).tolist(); V += v.tolist()
    out.append((12, np.array(V), np.array(T)))
    # in the cavity: coils inside the trunk, bulging out of the cut
    V, T = [], []
    cc = np.array([0, 0.42, 0.02])
    def fc(p):
        q = p - cc
        q[0] = np.clip(q[0], -0.11, 0.11); q[2] = np.clip(q[2], -0.26, 0.26)
        return cc + q
    for k in range(2):
        pts = coil(rng, cc + np.array([0, 0, k * 0.15 - 0.08]), n // 2, step * 0.9, fc, y_fn=lambda i, p: 0.40 + 0.05 * math.sin(i * 1.3))
        pts = [xp(M, q) for q in pts]
        v, t = tube(pts, 0.03, sides)
        T += (t + len(V)).tolist(); V += v.tolist()
    out.append((13, np.array(V), np.array(T)))
    return out


def lump(c, r, nu, nv):
    V, T = [], []
    for j in range(nv + 1):
        th = math.pi * j / nv
        for i in range(nu):
            ph = 2 * math.pi * i / nu
            V.append(c + np.array([math.sin(th) * math.cos(ph) * r[0], math.cos(th) * r[1], math.sin(th) * math.sin(ph) * r[2]]))
    for j in range(nv):
        for i in range(nu):
            a = j * nu + i; b = j * nu + (i + 1) % nu
            T += [(a, b + nu, b), (a, a + nu, b + nu)]
    return np.array(V), np.array(T)


# ---------------------------------------------------------------- attributes

def colour_and_tissue(F, P, part, capof, ring, kind):
    """COLOR rgba (feature colour, hide mask), wet, opening per vertex"""
    n = len(P)
    col = np.ones((n, 4))
    wet = np.zeros(n)
    opn = np.zeros(n)
    sk, dm = F.skin(P, parts=True)
    tags = [q["tag"] for q in F.Q]
    def dt(tag):
        ds = [dm[i] for i, t in enumerate(tags) if t == tag]
        return np.min(np.stack(ds), 0) if ds else np.full(n, 9.0)
    body = part <= 5
    pink = np.array([1.0, 0.92, 0.88])
    col[:, :3] = pink
    # hooves: the toes and dewclaws (dark keratin), a dark band above
    dtoe = np.minimum(dt("toe"), dt("dew"))
    hoof = body & (dtoe < 0.006)
    col[hoof, :3] = [0.30, 0.24, 0.20]; col[hoof, 3] = 0.25
    band = body & ~hoof & (dtoe < 0.016)
    col[band, :3] = [0.75, 0.6, 0.55]
    # snout disc: the flat front darker and greyer, the nostrils black
    dd = dt("disc")
    q = [qq for qq in F.Q if qq["tag"] == "disc"][0]
    l = (P - q["c"]) @ q["R"]
    disc = body & (np.abs(dd) < 0.008) & (l[:, 2] < -q["hz"] * 0.55)
    col[disc, :3] = [0.82, 0.58, 0.56]
    nos = body & (dt("nostril") < 0.006) & (np.abs(sk) < 0.01)
    col[nos, :3] = [0.16, 0.07, 0.07]; opn[nos] = 1
    rimd = body & (np.abs(dd) < 0.006) & (np.abs(l[:, 2] + q["hz"]) < 0.01) & ~nos
    col[rimd, :3] = [0.9, 0.7, 0.68]
    eye = body & (dt("eye") < 0.007)
    col[eye, :3] = [0.07, 0.05, 0.05]; opn[eye] = 0.8
    lid = body & ~eye & (dt("eye") < 0.016)
    col[lid, :3] = [0.78, 0.55, 0.52]
    mouth = body & (dt("mouth") < 0.005)
    col[mouth, :3] = [0.35, 0.16, 0.15]; opn[mouth] = 0.6
    # the inside (open / split variants): depth under the outer skin picks skin rim, fat, meat; ribs and spine bone
    if kind in ("open", "split"):
        depth = -sk
        cav = F.cavity(P)
        rib = F.ribs(P)
        R = F.rest_root(P)
        od = F.opening_d(P)
        inner = (np.abs(cav) < 0.03) | (rib < 0.012)
        if od is not None:
            inner |= od < 0.025
        if F.split:
            inner |= np.abs(R[:, 0]) < 0.012
        raw = body & (depth > 0.006) & (capof == 0) & inner
        a, b = SPINE["a"], SPINE["b"]
        ba = b - a
        t = np.clip(((R - a) @ ba) / (ba @ ba), 0, 1)
        dsp = np.linalg.norm(R - (a + t[:, None] * ba), axis=1) - SPINE["r"]
        c_skin = np.array([0.78, 0.52, 0.5]); c_fat = np.array([0.95, 0.88, 0.74]); c_meat = np.array([0.55, 0.12, 0.10])
        c_bone = np.array([0.9, 0.84, 0.72]); c_cav = np.array([0.36, 0.07, 0.08])
        cc = np.where((depth < 0.012)[:, None], c_skin, np.where((depth < (0.03 + 0.012 * (R[:, 1] > 0.7)))[:, None], c_fat, c_meat))
        cc = np.where((np.abs(cav) < 0.012)[:, None] & (depth > 0.03)[:, None], c_cav, cc)
        cc = np.where((rib < 0.006)[:, None], c_bone, cc)
        # the diaphragm (part of the ribs' field) is a dark red membrane, not bone: as bone it
        # read as a flat grey sheet across a split side's cavity
        cr = CAVITY["r"] * 0.97
        dia = d_ell(R, np.array([0, CAVITY["c"][1], 0.12]), np.array([cr[0], cr[1], 0.012]))
        isdia = (dia < 0.006) & (dia <= rib + 1e-6)
        cc = np.where(isdia[:, None], np.array([0.42, 0.10, 0.10]), cc)
        cc = np.where((dsp < 0.004)[:, None] & (depth > 0.01)[:, None], c_bone, cc)
        col[raw, :3] = cc[raw]; col[raw, 3] = 0.0
        wet[raw] = 1.0
        wet[raw & (rib < 0.006) & ~isdia] = 0.5
        opn[raw] = 1.0
    # caps: skin rim, meat, bone ring, marrow
    capm = capof > 0
    if capm.any():
        rc = np.array([[0.62, 0.20, 0.17], [0.55, 0.10, 0.09], [0.88, 0.82, 0.70], [0.88, 0.82, 0.70]])
        rr = np.clip(ring, 0, 3)
        rr[ring == 9] = 1
        col[capm, :3] = rc[rr[capm]]
        col[capm, 3] = 0.0
        wet[capm] = 1.0
        opn[capm] = 1.0
    # explicit pieces
    ear = (part >= 6) & (part <= 9)
    col[ear, :3] = [1.0, 0.86, 0.84]
    col[part == 11, :3] = [0.9, 0.66, 0.64]
    ent = (part == 12) | (part == 13)
    col[ent, :3] = [0.82, 0.62, 0.62]; col[ent, 3] = 0.0; wet[ent] = 1.0; opn[ent] = 1.0
    return col, wet, opn


def weld_normals(P, T, faceflat=None):
    key = np.round(P / 1e-5).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    acc = np.zeros((inv.max() + 1, 3))
    use = np.ones(len(T), bool) if faceflat is None else ~faceflat
    for k in range(3):
        np.add.at(acc, inv[T[use, k]], fn[use])
    N = acc[inv]
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    if faceflat is not None and faceflat.any():
        ff = fn[faceflat] / np.maximum(np.linalg.norm(fn[faceflat], axis=1, keepdims=True), 1e-12)
        for k in range(3):
            N[T[faceflat, k]] = ff
    return N, inv


def blood_order(P, T, inv, src_pts, floor):
    """0..1: how soon blood reaches each vertex (sources: throat, stumps), running downhill"""
    nW = inv.max() + 1
    W = np.zeros((nW, 3))
    W[inv] = P
    edges = set()
    for t in T:
        a, b, c = inv[t[0]], inv[t[1]], inv[t[2]]
        edges.update({(a, b), (b, a), (b, c), (c, b), (a, c), (c, a)})
    adj = [[] for _ in range(nW)]
    for a, b in edges:
        L = np.linalg.norm(W[b] - W[a])
        rise = W[b, 1] - W[a, 1]
        cost = L * (1.0 + 6.0 * max(rise, 0.0) / max(L, 1e-9)) * (0.6 if rise < 0 else 1.0)
        adj[a].append((b, cost))
    dist = np.full(nW, np.inf)
    tree = cKDTree(W)
    pq = []
    for p, d0 in src_pts:
        _, i = tree.query(p)
        if d0 < dist[i]:
            dist[i] = d0
            heapq.heappush(pq, (d0, i))
    while pq:
        d, i = heapq.heappop(pq)
        if d > dist[i]:
            continue
        for j, c in adj[i]:
            nd = d + c
            if nd < dist[j]:
                dist[j] = nd
                heapq.heappush(pq, (nd, j))
    fin = np.isfinite(dist)
    mx = np.percentile(dist[fin], 97) if fin.any() else 1.0
    o = np.where(fin, dist / max(mx, 1e-6), 1.0)
    if floor:
        # blood pooled on the floor soaks the underside
        o = np.minimum(o, 0.3 + W[:, 1] * 3.5)
    o = np.clip(o, 0, 1) * 0.97 + 0.02
    return o[inv]


def soft_weights(F, P):
    _, dm = F.skin(P, parts=True)
    num = np.zeros(len(P)); den = np.zeros(len(P))
    for i, q in enumerate(F.Q):
        if q["sub"]:
            continue
        w = np.exp(-np.maximum(dm[i], 0) / 0.02) * (dm[i] < 0.1)
        num += w * q["soft"]; den += w
    return num / np.maximum(den, 1e-9)


def bake_ao(F, P, N):
    ao = np.ones(len(P))
    for k, dl in enumerate((0.035, 0.07, 0.12)):
        d = F.solid(P + N * dl)
        ao -= np.clip(dl - d, 0, dl) / dl * (0.22 / (k + 1))
    if F.floor:
        ao *= np.clip(0.55 + P[:, 1] * 9.0, 0.55, 1.0)
    return np.clip(ao, 0.45, 1.0)


# ---------------------------------------------------------------- anchors

ANCH = {
    # name: bone, inside point (rest), direction (rest)
    "throat": ("neck", (0, 0.48, -0.36), (0, -1, -0.25)),
    "forehead": ("head", (0, 0.68, -0.56), (0, 0.55, -1)),
    "snout": ("head", (0, 0.545, -0.66), (0, 0.15, -1)),
    "neck_l": ("neck", (0, 0.60, -0.34), (-1, 0, 0)), "neck_r": ("neck", (0, 0.60, -0.34), (1, 0, 0)),
    "ear_root_l": ("head", (-0.05, 0.70, -0.47), (-0.8, 0.6, 0)), "ear_root_r": ("head", (0.05, 0.70, -0.47), (0.8, 0.6, 0)),
    "shoulder_l": ("spf", (-0.05, 0.60, -0.22), (-1, 0.1, 0)), "shoulder_r": ("spf", (0.05, 0.60, -0.22), (1, 0.1, 0)),
    "chest": ("spf", (0, 0.45, -0.30), (0, -0.6, -1)),
    "flank_l": ("root", (0, 0.58, 0.05), (-1, 0.05, 0)), "flank_r": ("root", (0, 0.58, 0.05), (1, 0.05, 0)),
    "belly": ("root", (0, 0.5, 0.05), (0, -1, 0)),
    "back": ("root", (0, 0.6, 0.05), (0, 1, 0)),
    "ham_l": ("spr", (-0.05, 0.55, 0.42), (-1, 0, 0.5)), "ham_r": ("spr", (0.05, 0.55, 0.42), (1, 0, 0.5)),
    "tail": ("spr", (0, 0.65, 0.5), (0, 0.4, 1)),
    "hip_l": ("spr", (-0.05, 0.65, 0.35), (-0.6, 1, 0)), "hip_r": ("spr", (0.05, 0.65, 0.35), (0.6, 1, 0)),
    "elbow_l": ("FL1", (-0.135, 0.33, -0.245), (-1, 0, 0)), "elbow_r": ("FR1", (0.135, 0.33, -0.245), (1, 0, 0)),
}


def anchors(F):
    out = {}
    for nm, (bone, p, d) in ANCH.items():
        M = F.W[bone]
        p0 = xp(M, p)
        dd = M[:3, :3] @ np.array(d, float)
        p, n = surface_hit(F, p0, dd)
        out[nm] = [round(float(x), 4) for x in list(p) + list(n)]
    return out


# ---------------------------------------------------------------- build one mesh

def finish(F, bm, caps, extras, kind, lod, half=False):
    lay_part = bm.faces.layers.int.get("part")
    lay_cap = bm.faces.layers.int.get("capof")
    lay_ring = bm.faces.layers.int.get("ring")
    import bmesh
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    # export as a triangle list with per-face attrs, then unweld per part
    P0 = np.array([list(v.co) for v in bm.verts])
    T0, fp, fc, fr = [], [], [], []
    for f in bm.faces:
        T0.append([v.index for v in f.verts])
        fp.append(f[lay_part] if lay_part else 0)
        fc.append(f[lay_cap] if lay_cap else 0)
        fr.append(f[lay_ring] if lay_ring else 0)
    T0 = np.array(T0); fp = np.array(fp); fc = np.array(fc); fr = np.array(fr)
    # explicit pieces
    for part, v, t in extras:
        if half:
            keep = v[t].mean(1)
            R = F.rest_root(keep)
            t = t[R[:, 0] > 0.0]
            if len(t) == 0:
                continue
        T0 = np.vstack([T0, t + len(P0)])
        P0 = np.vstack([P0, v])
        fp = np.concatenate([fp, np.full(len(t), part)])
        fc = np.concatenate([fc, np.zeros(len(t), int)])
        fr = np.concatenate([fr, np.zeros(len(t), int)])
    # one vertex per (vertex, part, capof) so attributes never blend across pieces
    keyv = {}
    P, T = [], []
    vpart, vcap, vring = [], [], []
    for fi, tri in enumerate(T0):
        nt = []
        for vi in tri:
            k = (vi, fp[fi], fc[fi], fr[fi] if fc[fi] else 0)
            if k not in keyv:
                keyv[k] = len(P)
                P.append(P0[vi]); vpart.append(fp[fi]); vcap.append(fc[fi]); vring.append(fr[fi])
            nt.append(keyv[k])
        T.append(nt)
    P = np.array(P); T = np.array(T); vpart = np.array(vpart); vcap = np.array(vcap); vring = np.array(vring)
    # drop degenerate triangles
    a = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1)
    T = T[a > 1e-12]
    capface = vcap[T[:, 0]] > 0
    N, inv = weld_normals(P, T, capface)
    col, wet, opn = colour_and_tissue(F, P, vpart, vcap, vring, kind)
    soft = soft_weights(F, P)
    soft[vpart >= 6] = 0.0
    soft[col[:, 3] < 0.5] *= 0.3
    soft[vcap > 0] = 0.0
    ao = bake_ao(F, P, N)
    ao[vpart == 11] = np.maximum(ao[vpart == 11], 0.85)
    col[:, :3] *= ao[:, None]
    # blood sources: the throat; stumps; the opening
    A = anchors_cache[(F.pose, F.opening, F.split)]
    src = [(np.array(A["throat"][:3]), 0.0)]
    if kind == "open":
        src.append((xp(F.W["root"], (0, 0.36, 0.0)), 0.05))
    order = blood_order(P, T, inv, src, F.floor)
    order[vcap > 0] = 0.0
    order[(vpart == 12) | (vpart == 13)] = 0.05
    # maggot/opening proximity spreads 6 cm from rims
    om = opn > 0.5
    if om.any():
        dd, _ = cKDTree(P[om]).query(P)
        opn = np.maximum(opn, np.clip(1 - dd / 0.06, 0, 1) * 0.7)
    cus = np.stack([vpart * 16 / 255.0, vcap * 16 / 255.0, order, soft], 1)
    uv = np.stack([wet, opn], 1)
    feat = features(F, P, vpart, vcap)
    return dict(P=P.astype(np.float32), N=N.astype(np.float32), C=col.astype(np.float32), UV=uv.astype(np.float32),
                CU=np.clip(np.round(cus * 255), 0, 255).astype(np.uint8), C1=np.clip(np.round(feat * 255), 0, 255).astype(np.uint8),
                T=T.astype(np.int32))


def features(F, P, part, capof):
    """CUSTOM1: painted features drawn crisp in the shader from local coordinates:
    (u, v, feature*16/255, 0); feature 1 = snout disc (u, v over the disc), 2 = eye (u, v round the eye)"""
    n = len(P)
    out = np.zeros((n, 4))      # (a = 1 on a feature: the shader fades features out where it falls off)
    body = (part <= 5) & (capof == 0)
    for q in F.Q:
        if q["tag"] == "disc":
            l = (P - q["c"]) @ q["R"]
            m = body & (l[:, 2] < -q["hz"] * 0.3) & (np.abs(d_prim(q, P)) < 0.012)
            out[m, 0] = l[m, 0] / (2 * q["rx"]) + 0.5
            out[m, 1] = l[m, 1] / (2 * q["ry"]) + 0.5
            out[m, 2] = 16 / 255.0
            out[m, 3] = 1.0
        if q["tag"] == "eye":
            l = (P - q["c"]) @ q["R"]
            m = body & (np.linalg.norm(l, axis=1) < 0.05)
            out[m, 0] = np.clip(l[m, 2] / 0.1 + 0.5, 0, 1)
            out[m, 1] = np.clip(l[m, 1] / 0.1 + 0.5, 0, 1)
            out[m, 2] = 32 / 255.0
            out[m, 3] = 1.0
    return out


anchors_cache = {}

# lying closed / open, hanging, split, pile: (body triangle target per LOD)
BUDGET = {
    "closed": [1180, 360, 140],
    "open": [1300, 370, 150],
    "hang": [1180, 340, 130],
    "hang_open": [1400, 400, 140],
    "split": [1050, 330, 120],
    "pile": [196, 86],
}
LIMIT = {"closed": [2000, 520, 200], "open": [2400, 650, 220], "hang": [1900, 500, 190], "hang_open": [2200, 500, 190],
         "split": [1300, 400, 150], "pile": [236, 104]}


def build(name, pose, opening="", split=False, bkey="closed", lods=3, pile=False):
    F = Field(pose, opening, split)
    anchors_cache[(pose, opening, split)] = anchors(F)
    print("build", name, flush=True)
    v, f = polygonise(F, H * (1.25 if pile else 1.0))
    print("  mc", len(v), len(f), flush=True)
    kind = "split" if split else ("open" if opening else "closed")
    # detail to protect through the decimation: the snout and its disc, the eyes, the trotters
    _, dm = F.skin(v, parts=True)
    tags = [q["tag"] for q in F.Q]
    near = lambda tg, r: np.clip(1.0 - np.min(np.stack([dm[i] for i, t in enumerate(tags) if t == tg]), 0) / r, 0, 1)
    keep = np.maximum.reduce([near("disc", 0.05), near("nostril", 0.03) , near("eye", 0.04) * 0.7, near("toe", 0.03) * 0.6, near("snout", 0.03) * 0.5])
    if pile:
        # the pile's carcasses are seen ~10 m off: the legs (not spikes), the snout and the jowls carry it
        legd = np.min(np.stack([dm[i] for i, q in enumerate(F.Q) if q["group"] in LEGS and not q["sub"]]), 0)
        keep = np.maximum.reduce([keep, np.clip(1.0 - legd / 0.025, 0, 1) * 0.9, near("jowl", 0.03) * 0.5, near("cranium", 0.03) * 0.4])
    res = {}
    for lod in range(lods):
        target = BUDGET[bkey][lod]
        limit = LIMIT[bkey][lod]
        for attempt in range(6):
            # (the pile keeps its snout, eyes and trotters too: it has to read as pigs from the walkway)
            bm = decimate(v, f, target, keep * ([1.0, 0.3, 0.0, 0.0][lod] if not pile else [0.8, 0.4][lod]))
            # loose bits (an inner shell, rib ends) go; more of them on the low levels of detail
            drop_islands(bm, [0.008, 0.012, 0.04][lod] if not pile else 0.04)
            cuts = cut_planes(F)
            if split:
                cuts = [c for c in cuts if c["part"] in (2, 4, 5)]       # the kept (+X) side's legs and its half head
            if pile and lod > 0:
                cuts = []
            if pose == "hang":
                cuts = [c for c in cuts if c["part"] not in (3, 4)]      # the hind legs carry it
            rings = 3 if lod == 0 and not pile else 1
            caps = apply_cuts(bm, F, cuts, rings) if cuts else []
            extras = []
            if not pile:
                extras += ears(F, lod)
                extras += tail(F, lod)
                if not split:
                    extras += teats(F, lod)
                if opening == "belly" and pose != "hang":
                    extras += entrails(F, lod)
            else:
                if lod == 0:
                    # both ear kinds at the mid level's resolution (the shader keeps one pair): a
                    # one-quad ear read as a black spike
                    extras += ears(F, 1)
            if os.environ.get("DBG"):
                print("   dbg target", target, "faces after cuts", len(bm.faces), "extras", sum(len(e[2]) for e in extras))
            m = finish(F, bm, caps, extras, kind, lod, half=split)
            bm.free()
            nt = len(m["T"])
            if nt <= limit:
                break
            target = int(target * (limit / nt) * 0.97)
        print("  lod", lod, "tris", nt, "(limit", limit, ")", flush=True)
        res[lod] = m
    return res, anchors_cache[(pose, opening, split)], F


def main():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    jobs = []
    for pose in ("side_stiff", "side_bent", "back", "belly", "curled"):
        jobs.append(("%s" % pose, pose, "", False, "closed", 3, False))
        # (open variants have no LOD2 of their own: past 18 m they use the closed pose's)
        jobs.append(("%s_belly" % pose, pose, "belly", False, "open", 2, False))
        jobs.append(("%s_flank" % pose, pose, "flank", False, "open", 2, False))
    jobs.append(("hang", "hang", "", False, "hang", 3, False))
    jobs.append(("hang_belly", "hang", "belly", False, "hang_open", 2, False))
    jobs.append(("hang_split", "hang", "", True, "split", 3, False))
    jobs.append(("half_floor", "flat", "", True, "split", 3, False))
    for pp in ("side_stiff", "back", "belly"):
        jobs.append(("pile_%s" % pp.split("_")[0], pp, "", False, "pile", 2, True))
    if ONLY:
        jobs.append(("stand", "stand", "", False, "closed", 3, False))
        jobs = [j for j in jobs if j[0] in ONLY.split(",")]
    # SHARD=k/n: build every n-th job (parallel runs into separate dirs; bake_meshes.gd merges them)
    if os.environ.get("SHARD"):
        k, n = (int(x) for x in os.environ["SHARD"].split("/"))
        jobs = jobs[k::n]
    index = {"meshes": {}, "anchors": {}}
    blob = bytearray()
    for name, pose, opening, split, bkey, lods, pile in jobs:
        res, anc, F = build(name, pose, opening, split, bkey, lods, pile)
        index["anchors"][name] = anc
        for lod, m in res.items():
            ent = {}
            for k in ("P", "N", "C", "UV", "CU", "C1", "T"):
                arr = np.ascontiguousarray(m[k])
                ent[k] = [len(blob), arr.nbytes, str(arr.dtype)]
                blob += arr.tobytes()
            P = m["P"]
            ent["tris"] = int(len(m["T"]))
            ent["aabb"] = [float(x) for x in list(P.min(0)) + list(P.max(0) - P.min(0))]
            # (the pile's own meshes are its mid and far levels: _1, _2; its near level _0 is the
            # lying pose's _1, aliased below)
            index["meshes"]["%s_%d" % (name, lod + 1 if pile else lod)] = ent
    for pn, pose in (("pile_side", "side_stiff"), ("pile_back", "back"), ("pile_belly", "belly")):
        if pose + "_1" in index["meshes"]:
            index["meshes"][pn + "_0"] = index["meshes"][pose + "_1"]
    with open(os.path.join(OUT, "pigs.bin"), "wb") as fh:
        fh.write(blob)
    with open(os.path.join(OUT, "pigs.json"), "w") as fh:
        json.dump(index, fh, indent=1)
    print("wrote", len(index["meshes"]), "meshes,", len(blob) // 1024, "KB")


if __name__ == "__main__":
    main()
