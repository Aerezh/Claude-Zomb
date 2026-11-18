"""
The Lich's cloth (burial linen) and cord as parametric surfaces (numpy), game axes, each in
its joint's space (see lich_parts.REST). Every part returns a dict:
    v (V, 3) positions, f [faces as vertex index tuples], uv (V, 2) (metres / TILE, the robe
    texture tiles), w (V,) how free the cloth hangs there (0 pinned .. 1 loose: the robe
    shader's flutter, drag and sag), uv2 (V, 2) (Mantle: how much it follows the left / right
    upper arm; RobeSkirt: the strip's own flutter phase).
"""
import math
import numpy as np

TILE = 0.55            # metres of cloth per repeat of lich_robe.png


def _noise1(x, seed):
    r = np.random.RandomState(seed)
    k = r.uniform(0.5, 3.0, 6)
    p = r.uniform(0, 2 * math.pi, 6)
    a = r.uniform(0.3, 1.0, 6)
    return sum(a[i] * np.sin(x * k[i] + p[i]) for i in range(6)) / a.sum()


def _sel(P, R, C):
    return P.reshape(R * C, 3)


def _grid_faces(R, C, keep=None, wrap=False):
    faces = []
    cc = C if wrap else C - 1
    for r in range(R - 1):
        for c in range(cc):
            if keep is not None and not keep[r, c]:
                continue
            c1 = (c + 1) % C
            faces.append((r * C + c, (r + 1) * C + c, (r + 1) * C + c1, r * C + c1))
    return faces


def _orient(v, faces, axis_pt, axis_dir=(0, 1, 0)):
    """Flip every face if most of them face the axis (we want them facing out)."""
    v = np.asarray(v)
    a = np.asarray(axis_pt, float)
    d = np.asarray(axis_dir, float)
    d = d / np.linalg.norm(d)
    s = 0.0
    for f in faces:
        p0, p1, p2 = v[f[0]], v[f[1]], v[f[2]]
        n = np.cross(p1 - p0, p2 - p0)
        c = (p0 + p1 + p2) / 3 - a
        c = c - d * (c @ d)
        s += float(n @ c)
    if s < 0:
        faces = [tuple(reversed(f)) for f in faces]
    return faces


def _compact(v, faces, *attrs):
    """Drop unused vertices."""
    used = np.zeros(len(v), bool)
    for f in faces:
        used[list(f)] = True
    remap = -np.ones(len(v), int)
    remap[used] = np.arange(used.sum())
    faces = [tuple(int(remap[i]) for i in f) for f in faces]
    return (v[used], faces) + tuple(a[used] for a in attrs)


def _uv_rows(P):
    """UVs from a (R, C, 3) grid: u = arc length along each row, v = down the columns."""
    R, C, _ = P.shape
    du = np.linalg.norm(np.diff(P, axis=1), axis=2)
    u = np.concatenate([np.zeros((R, 1)), np.cumsum(du, axis=1)], axis=1)
    u -= u[:, C // 2:C // 2 + 1]
    dv = np.linalg.norm(np.diff(P, axis=0), axis=2)
    vv = np.concatenate([np.zeros((1, C)), np.cumsum(dv, axis=0)], axis=0)
    return np.stack([u, vv], -1) / TILE


def _superellipse(phi, wx, wz, n=2.4):
    s = np.sin(phi)
    c = np.cos(phi)
    x = np.sign(s) * np.abs(s) ** (2.0 / n) * wx
    z = -np.sign(c) * np.abs(c) ** (2.0 / n) * wz        # phi 0: front (-z)
    return x, z


# ---------------------------------------------------------------- skirt (Spine space, origin at the waist)
def skirt(seed=3):
    rng = np.random.RandomState(seed)
    NS = 17
    COLS = 3                       # quads across a strip
    R = 18
    depth = 0.95
    # strip edges round the waist (angle from the front, clockwise seen from above = toward +x)
    widths = rng.uniform(0.7, 1.3, NS)
    edges = np.concatenate([[0], np.cumsum(widths)]) / widths.sum() * 2 * math.pi + rng.uniform(0, 0.3)
    split = rng.uniform(0.16, 0.42, NS)          # where the tear between strip k-1 and k starts
    length = rng.uniform(0.66, 1.0, NS)
    length[rng.choice(NS, 4, replace=False)] = 1.0      # a few reach the hem tips (the origin)
    verts = []
    uvs = []
    ws = []
    ph = []
    faces = []
    for k in range(NS):
        a0, a1 = edges[k], edges[k + 1]
        sp0 = split[k]
        sp1 = split[(k + 1) % NS]
        phase = rng.uniform(0, 1)
        base = len(verts)
        grid = np.zeros((R, COLS + 1, 3))
        for r in range(R):
            v = r / (R - 1)
            y = -depth * v
            flare = v ** 0.85
            wx = 0.155 + 0.175 * flare
            wz = 0.128 + 0.16 * flare
            # strips pull apart below their tears, letting the fire show between them
            g0 = 0.07 * max(0.0, v - sp0) / (1 - sp0 + 1e-6)
            g1 = 0.07 * max(0.0, v - sp1) / (1 - sp1 + 1e-6)
            for c in range(COLS + 1):
                t = c / COLS
                phi = a0 + g0 * (a1 - a0) + (a1 - a0) * (1 - g0 - g1) * t
                fold = 1.0 + (0.045 * math.sin(phi * 9 + k) + 0.02 * math.sin(phi * 23)) * (0.3 + v)
                x, z = _superellipse(phi, wx * fold, wz * fold, 2.2)
                # strips hang a little inward at their ends and curl
                curl = 0.03 * v * v * math.sin(t * math.pi)
                grid[r, c] = (x * (1 - curl), y + 0.02 * math.sin(phi * 3 + k) * v, z * (1 - curl))
        # each strip's own ragged end: a pointed, torn tip
        L = length[k]
        ends = []
        for c in range(COLS):
            t = (c + 0.5) / COLS
            ends.append(L - 0.1 * abs(t - 0.5) * 2 - rng.uniform(0, 0.06))
        keep = np.zeros((R - 1, COLS), bool)
        for r in range(R - 1):
            v = (r + 1) / (R - 1)
            for c in range(COLS):
                keep[r, c] = v <= ends[c] + 1e-6
        # a hole or two
        if rng.uniform() < 0.35:
            hr = rng.randint(6, R - 6)
            keep[hr, rng.randint(0, COLS)] = False
        P = grid
        uv = _uv_rows(P)
        uv[..., 0] += (a0 / (2 * math.pi)) * 1.85 / TILE
        for r in range(R):
            for c in range(COLS + 1):
                verts.append(P[r, c])
                uvs.append(uv[r, c])
                v = r / (R - 1)
                ws.append(min(1.0, (v / 0.95) ** 1.4))
                ph.append((phase, k / NS))
        for (q0, q1, q2, q3) in _grid_faces(R, COLS + 1, keep):
            faces.append((base + q0, base + q1, base + q2, base + q3))
    v = np.array(verts)
    uv = np.array(uvs)
    w = np.array(ws)
    uv2 = np.array(ph)
    faces = _orient(v, faces, (0, 0, 0))
    v, faces, uv, w, uv2 = _compact(v, faces, uv, w, uv2)
    return {"v": v, "f": faces, "uv": uv, "w": w, "uv2": uv2}


# ---------------------------------------------------------------- torso robe and shoulder mantle (Chest space)
TORSO = [   # y, half width, half depth, centre z, front gap half-angle (rad)
    (0.305, 0.082, 0.072, 0.02, 0.0),
    (0.27, 0.14, 0.104, 0.015, 0.0),
    (0.225, 0.192, 0.122, 0.012, 0.0),
    (0.16, 0.19, 0.134, 0.006, 0.0),
    (0.1, 0.18, 0.14, 0.0, 0.18),
    (0.04, 0.172, 0.142, 0.0, 0.5),
    (-0.04, 0.165, 0.14, 0.0, 0.72),
    (-0.13, 0.158, 0.136, 0.003, 0.82),
    (-0.22, 0.153, 0.13, 0.006, 0.84),
    (-0.3, 0.152, 0.126, 0.01, 0.74),
    (-0.375, 0.156, 0.126, 0.012, 0.62),
]
CAPE = [
    (0.312, 0.098, 0.088, 0.02, 0.0),
    (0.285, 0.18, 0.12, 0.015, 0.0),
    (0.255, 0.27, 0.148, 0.012, 0.0),
    (0.22, 0.31, 0.162, 0.01, 0.0),
    (0.17, 0.33, 0.17, 0.01, 0.3),
    (0.12, 0.335, 0.176, 0.012, 0.62),
    (0.07, 0.336, 0.18, 0.015, 0.85),
]


def _interp_rows(table, n):
    t = np.array(table)
    ys = np.linspace(t[0, 0], t[-1, 0], n)
    out = []
    for y in ys:
        out.append([y] + [float(np.interp(-y, -t[:, 0], t[:, i])) for i in range(1, 5)])
    return out


def _ring_surface(rows, C, seed, ragged_edges=0.0, ragged_hem=0.0, hem_strips=0, fold=0.03, shoulders=False, n=2.6):
    rng = np.random.RandomState(seed)
    R = len(rows)
    P = np.zeros((R, C, 3))
    keep = np.ones((R - 1, C - 1), bool)
    edge_j = rng.uniform(-1, 1, R) * ragged_edges
    for r, (y, wx, wz, cz, gap) in enumerate(rows):
        g = gap + (edge_j[r] if gap > 0 else 0.0)
        g = max(0.0, g)
        phis = np.linspace(g, 2 * math.pi - g, C) if g > 0 else np.linspace(0, 2 * math.pi, C)
        v = r / (R - 1)
        f = 1.0 + fold * (np.sin(phis * 7 + r * 0.3) * 0.6 + np.sin(phis * 13 + 1.0) * 0.4) * (0.2 + v)
        x, z = _superellipse(phis, wx * f, wz * f, n)
        yy = np.full(C, y)
        if shoulders:
            # the cloth rises over the shoulder points and sags between
            yy = yy + 0.018 * np.exp(-((np.abs(x) - 0.25) / 0.06) ** 2) * (1 - v)
        P[r, :, 0] = x
        P[r, :, 1] = yy
        P[r, :, 2] = z + cz
    if ragged_hem > 0 or hem_strips > 0:
        hem = rng.uniform(0, ragged_hem, C - 1)
        if hem_strips:
            for c in range(C - 1):
                hem[c] += ragged_hem * 0.8 * (math.sin(c * math.pi * hem_strips / (C - 1)) > 0.2)
        for c in range(C - 1):
            cut = int(round(hem[c] / ragged_hem * 2.2)) if ragged_hem > 0 else 0
            for r in range(R - 1 - cut, R - 1):
                if r >= 0:
                    keep[r, c] = False
    return P, keep


def mantle(seed=5):
    """The torso robe (torn open from the breastbone to the waist) and over it a shoulder mantle,
    open at the front, with a ragged hem. uv2 = (follows the right arm, follows the left arm)."""
    parts = []
    # torso robe
    rows = _interp_rows(TORSO, 16)
    P, keep = _ring_surface(rows, 34, seed, ragged_edges=0.12, fold=0.025)
    parts.append((P, keep, "torso"))
    rows = _interp_rows(CAPE, 9)
    P2, keep2 = _ring_surface(rows, 44, seed + 1, ragged_edges=0.1, ragged_hem=0.035, hem_strips=7, fold=0.035, shoulders=True, n=2.15)
    # the cape sits just outside the robe everywhere
    parts.append((P2, keep2, "cape"))
    verts = []
    uvs = []
    ws = []
    sk = []
    faces = []
    for P, keep, kind in parts:
        R, C, _ = P.shape
        base = len(verts)
        uv = _uv_rows(P)
        if kind == "cape":
            uv[..., 0] += 0.37
        for r in range(R):
            for c in range(C):
                p = P[r, c]
                verts.append(p)
                uvs.append(uv[r, c])
                v = r / (R - 1)
                if kind == "cape":
                    ws.append(0.15 + 0.55 * v)
                else:
                    ws.append(0.08 + 0.35 * max(0.0, -p[1]) / 0.375)
                # follow the upper arms: the cloth over each shoulder and down the outside
                ax = abs(p[0])
                wa = np.clip((ax - 0.15) / 0.12, 0, 1) * np.clip((p[1] + 0.05) / 0.2, 0, 1)
                wa *= 0.75 if kind == "cape" else 0.45
                sk.append((wa if p[0] > 0 else 0.0, wa if p[0] < 0 else 0.0))
        for q in _grid_faces(R, C, keep):
            faces.append(tuple(base + i for i in q))
    v = np.array(verts)
    faces = _orient(v, faces, (0, 0, 0.0))
    v, faces, uv, w, uv2 = _compact(v, faces, np.array(uvs), np.array(ws), np.array(sk))
    return {"v": v, "f": faces, "uv": uv, "w": w, "uv2": uv2}


# ---------------------------------------------------------------- hood (Skull space: origin the atlas joint)
HOOD = [   # s (crown -> drape), y, half width, back depth, front depth, centre z, opening half-angle
    (0.0, 0.248, 0.0, 0.0, 0.0, 0.035, 0.0),
    (0.06, 0.244, 0.05, 0.06, 0.05, 0.03, 0.0),
    (0.14, 0.23, 0.092, 0.11, 0.095, 0.02, 0.0),
    (0.24, 0.2, 0.122, 0.148, 0.135, 0.005, 0.0),
    (0.33, 0.162, 0.137, 0.165, 0.152, -0.005, 0.3),
    (0.43, 0.115, 0.142, 0.17, 0.148, -0.008, 0.62),
    (0.54, 0.06, 0.14, 0.168, 0.135, -0.006, 0.88),
    (0.66, 0.0, 0.132, 0.162, 0.12, 0.0, 1.02),
    (0.78, -0.055, 0.15, 0.162, 0.115, 0.012, 1.12),
    (0.89, -0.1, 0.19, 0.168, 0.12, 0.022, 1.22),
    (1.0, -0.14, 0.235, 0.175, 0.13, 0.03, 1.3),
]


def hood(seed=7):
    rng = np.random.RandomState(seed)
    t = np.array(HOOD)
    R = 18
    C = 30
    ss = np.linspace(0, 1, R)
    P = np.zeros((R, C, 3))
    edge = _noise1(np.arange(R) * 0.9, seed) * 0.07
    for r, s in enumerate(ss):
        y, wx, wb, wf, cz, gap = [float(np.interp(s, t[:, 0], t[:, i])) for i in range(1, 7)]
        g = gap + (edge[r] if gap > 0.05 else 0.0)
        phis = np.linspace(g, 2 * math.pi - g, C) if g > 0 else np.linspace(0, 2 * math.pi, C)
        sn = np.sin(phis)
        cs = np.cos(phis)
        fold = 1.0 + 0.04 * np.sin(phis * 6 + s * 4) * s + 0.02 * np.sin(phis * 11) * s
        x = sn * wx * fold
        z = np.where(cs > 0, -cs * wf, -cs * wb) * fold + cz
        # a soft peak at the back of the crown, and the brim rolled forward
        yy = y + 0.01 * np.maximum(0, -cs) * (1 - s) * 2
        if g > 0:
            brim = np.exp(-((phis - g) / 0.25) ** 2) + np.exp(-((2 * math.pi - g - phis) / 0.25) ** 2)
            z = z - 0.012 * brim * (1 - s)
            x = x * (1 + 0.04 * brim)
        P[r, :, 0] = x
        P[r, :, 1] = yy
        P[r, :, 2] = z
    keep = np.ones((R - 1, C - 1), bool)
    hem = rng.uniform(0, 1, C - 1)
    for c in range(C - 1):
        if hem[c] > 0.55:
            keep[R - 2, c] = False
        if hem[c] > 0.85:
            keep[R - 3, c] = False
    uv = _uv_rows(P)
    v = P.reshape(-1, 3)
    w = np.repeat(np.clip((ss - 0.55) / 0.45, 0, 1) ** 1.5 * 0.6, C)
    faces = _orient(v, _grid_faces(R, C, keep), (0, 0.1, 0))
    v, faces, uv, w = _compact(v, faces, uv.reshape(-1, 2), w)
    return {"v": v, "f": faces, "uv": uv, "w": w, "uv2": np.zeros((len(v), 2))}


# ---------------------------------------------------------------- sleeves
def sleeve_upper(sx, seed=11):
    """Upper sleeve (UpperArm space: from inside the mantle at the shoulder down past the elbow),
    narrow at the shoulder, loose and folded toward the elbow."""
    R = 9
    C = 18
    P = np.zeros((R, C, 3))
    rng = np.random.RandomState(seed + (1 if sx > 0 else 2))
    for r in range(R):
        v = r / (R - 1)
        y = 0.02 - 0.39 * v
        rad = 0.04 + 0.03 * v ** 0.8
        phis = np.linspace(0, 2 * math.pi, C)
        f = 1 + (0.06 * np.sin(phis * 3 + v * 4 + seed) + 0.04 * np.sin(phis * 7 + rng.uniform(0, 6))) * (0.2 + v)
        P[r, :, 0] = np.sin(phis) * rad * f
        P[r, :, 1] = y + 0.008 * np.sin(phis * 2) * v
        P[r, :, 2] = np.cos(phis) * rad * f * 1.08 + 0.01 * v * v
    uv = _uv_rows(P)
    w = np.repeat(np.linspace(0.0, 0.3, R), C)
    faces = _orient(P.reshape(-1, 3), _grid_faces(R, C), (0, 0, 0))
    v, faces, uv, w = _compact(P.reshape(-1, 3), faces, uv.reshape(-1, 2), w)
    return {"v": v, "f": faces, "uv": uv, "w": w, "uv2": np.zeros((len(v), 2))}


def sleeve_bell(sx, seed=13):
    """The bell of the sleeve (Forearm space: from just above the elbow to mid-forearm), wide and
    ragged, longest behind (the side that hangs when the arm is raised in front)."""
    rng = np.random.RandomState(seed + (1 if sx > 0 else 2))
    R = 9
    C = 18
    P = np.zeros((R, C, 3))
    phis = np.linspace(0, 2 * math.pi, C)
    longer = 0.5 + 0.5 * np.cos(phis)          # 1 behind (+z), 0 in front
    for r in range(R):
        v = r / (R - 1)
        L = 0.17 + 0.07 * longer
        y = 0.045 - L * v
        rad = 0.064 + 0.06 * v ** 1.3 * (0.8 + 0.4 * longer)
        f = 1 + 0.1 * np.sin(phis * 5 + seed) * v
        P[r, :, 0] = np.sin(phis) * rad * f
        P[r, :, 1] = y
        P[r, :, 2] = np.cos(phis) * rad * f + 0.02 * v * v
    keep = np.ones((R - 1, C - 1), bool)
    for c in range(C - 1):
        cut = rng.randint(0, 3)
        for r in range(R - 1 - cut, R - 1):
            keep[r, c] = False
    uv = _uv_rows(P)
    w = np.repeat(np.linspace(0.1, 1.0, R) ** 1.3, C)
    faces = _orient(P.reshape(-1, 3), _grid_faces(R, C, keep), (0, 0, 0))
    v, faces, uv, w = _compact(P.reshape(-1, 3), faces, uv.reshape(-1, 2), w)
    return {"v": v, "f": faces, "uv": uv, "w": w, "uv2": np.zeros((len(v), 2))}


# ---------------------------------------------------------------- cord (hemp): tubes along paths
def _tube(path, radius, sides=6, twist_per_m=0.0):
    path = np.asarray(path, float)
    n = len(path)
    T = np.gradient(path, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    ref = np.array([0.0, 1.0, 0.0]) if abs(T[0][1]) < 0.9 else np.array([1.0, 0.0, 0.0])
    N = np.cross(T[0], ref)
    N /= np.linalg.norm(N)
    verts = []
    uvs = []
    seg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    rad = np.broadcast_to(np.asarray(radius, float), (n,))
    for i in range(n):
        if i > 0:
            N = N - T[i] * (N @ T[i])
            N /= np.linalg.norm(N)
        B = np.cross(T[i], N)
        for j in range(sides + 1):
            a = 2 * math.pi * j / sides
            verts.append(path[i] + (N * math.cos(a) + B * math.sin(a)) * rad[i])
            uvs.append((seg[i] / 0.06, j / sides))
    faces = []
    C = sides + 1
    for i in range(n - 1):
        for j in range(sides):
            faces.append((i * C + j, i * C + j + 1, (i + 1) * C + j + 1, (i + 1) * C + j))
    return np.array(verts), faces, np.array(uvs)


def _merge(parts):
    V = []
    F = []
    U = []
    W = []
    for v, f, uv, w in parts:
        base = sum(len(x) for x in V)
        V.append(v)
        U.append(uv)
        W.append(np.broadcast_to(np.asarray(w, float), (len(v),)) if np.ndim(w) == 0 else w)
        F += [tuple(base + i for i in q) for q in f]
    return np.concatenate(V), F, np.concatenate(U), np.concatenate(W)


def cord_waist(seed=17):
    """Three wraps round the waist (Spine space), a knot at the front left, two ends hanging."""
    rng = np.random.RandomState(seed)
    parts = []
    n = 34
    for k in range(3):
        th = np.linspace(0, 2 * math.pi, n) + k * 0.7
        y = 0.012 - 0.022 * k + 0.008 * np.sin(th * 2 + k)
        x, z = _superellipse(th, 0.164 + 0.003 * k, 0.137 + 0.003 * k, 2.3)
        path = np.stack([x, np.full(n, 0.0) + y, z], 1)
        v, f, uv = _tube(path, 0.0085, 5)
        parts.append((v, f, uv, 0.15))
    # the knot: a few tight loops at the front left
    kc = np.array(_superellipse(np.array([-0.42]), 0.172, 0.145, 2.3)).ravel()
    kn = np.array([kc[0], -0.012, kc[1]])
    t = np.linspace(0, 4 * math.pi, 30)
    path = kn + np.stack([0.018 * np.cos(t) * 0.8, 0.014 * np.sin(t), -0.008 * np.sin(t * 0.5) - 0.012], 1)
    v, f, uv = _tube(path, 0.009, 5)
    parts.append((v, f, uv, 0.2))
    # two loose ends with frayed tips
    for e, (dx, L) in enumerate([(-0.012, 0.42), (0.016, 0.33)]):
        m = 10
        tt = np.linspace(0, 1, m)
        path = np.stack([kn[0] + dx + 0.02 * np.sin(tt * 3 + e), kn[1] - 0.02 - L * tt, kn[2] - 0.012 - 0.01 * np.sin(tt * 2.2)], 1)
        rad = 0.0078 * (1 - 0.3 * tt ** 3)
        v, f, uv = _tube(path, rad, 5)
        w = np.repeat(0.2 + 0.8 * tt, 6)
        parts.append((v, f, uv, w))
        # frayed tip: three thin strands splaying out
        for j in range(3):
            a = j * 2.1 + e
            tip = path[-1]
            sp = np.array([tip, tip + np.array([0.012 * math.cos(a), -0.03, 0.012 * math.sin(a)]),
                           tip + np.array([0.022 * math.cos(a), -0.055, 0.022 * math.sin(a)])])
            v, f, uv = _tube(sp, np.array([0.0035, 0.0025, 0.001]), 3)
            parts.append((v, f, uv, 1.0))
    v, f, uv, w = _merge(parts)
    return {"v": v, "f": f, "uv": uv, "w": w, "uv2": np.zeros((len(v), 2))}


def cord_wrist(sx, seed=19):
    """Wraps round the forearm bones near the wrist (Forearm space), one end dangling."""
    parts = []
    n = 18
    for k in range(3):
        th = np.linspace(0, 2 * math.pi, n) + k
        y = -0.248 - 0.014 * k + 0.004 * np.sin(th + k)
        path = np.stack([np.sin(th) * 0.024, y, np.cos(th) * 0.017], 1)
        v, f, uv = _tube(path, 0.0055, 4)
        parts.append((v, f, uv, 0.1))
    m = 6
    tt = np.linspace(0, 1, m)
    st = np.array([0.02 * sx, -0.27, 0.012])
    path = st + np.stack([0.012 * tt * sx, -0.11 * tt, 0.03 * tt * tt], 1)
    v, f, uv = _tube(path, 0.005 * (1 - 0.5 * tt ** 2), 4)
    parts.append((v, f, uv, np.repeat(0.2 + 0.8 * tt, 5)))
    v, f, uv, w = _merge(parts)
    return {"v": v, "f": f, "uv": uv, "w": w, "uv2": np.zeros((len(v), 2))}
