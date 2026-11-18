"""
Signed-distance modelling for the Lich's bones (tools/blender/lich.py): every bone part is
a list of primitives combined with smooth unions and subtractions, evaluated on a grid and
polygonised (marching cubes), and evaluated again at every texel of the bone atlas to paint
its colour and ambient occlusion straight from the true surface (no high-poly bake).

All coordinates are the GAME's (Godot): x right, y up, -z forward, metres, in the part's
own space (origin at its joint). lich.py converts to Blender's axes when it builds meshes.
"""
import numpy as np
from skimage.measure import marching_cubes

FAR = 0.08          # distance assumed far from every primitive (box culling)


# ------------------------------------------------------------------ helpers
def smin(a, b, k):
    if k <= 0.0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot(ax, ay, az):
    """Rotation matrix from Euler angles (radians, applied x, then y, then z)."""
    cx, sx, cy, sy, cz, sz = np.cos(ax), np.sin(ax), np.cos(ay), np.sin(ay), np.cos(az), np.sin(az)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return rz @ ry @ rx


# ------------------------------------------------------------------ primitives (P: (N, 3))
def sphere(c, r):
    c = np.asarray(c, float)
    return (lambda P: np.linalg.norm(P - c, axis=1) - r), c - r, c + r


def ellipsoid(c, rad, R=None):
    c = np.asarray(c, float)
    rad = np.asarray(rad, float)
    Ri = None if R is None else np.asarray(R).T

    def f(P):
        q = P - c
        if Ri is not None:
            q = q @ Ri.T
        k0 = np.linalg.norm(q / rad, axis=1)
        k1 = np.linalg.norm(q / (rad * rad), axis=1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    m = rad.max()
    return f, c - m, c + m


def capsule(a, b, ra, rb=None):
    """Round cone from a (radius ra) to b (radius rb)."""
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    rb = ra if rb is None else rb
    ba = b - a
    l2 = float(ba @ ba)
    rr = ra - rb
    a2 = l2 - rr * rr
    il2 = 1.0 / max(l2, 1e-12)

    def f(P):
        pa = P - a
        y = pa @ ba
        z = y - l2
        x2v = pa * l2 - np.outer(y, ba)
        x2 = np.einsum("ij,ij->i", x2v, x2v)
        y2 = y * y * l2
        z2 = z * z * l2
        k = np.sign(rr) * rr * rr * x2
        out = (np.sqrt(x2 * a2 * il2) + y * rr) * il2 - ra
        c1 = np.sign(z) * a2 * z2 > k
        out = np.where(c1, np.sqrt(np.maximum(x2 + z2, 0)) * il2 - rb, out)
        c2 = np.sign(y) * a2 * y2 < k
        out = np.where(c2, np.sqrt(np.maximum(x2 + y2, 0)) * il2 - ra, out)
        return out
    m = max(ra, rb)
    return f, np.minimum(a, b) - m, np.maximum(a, b) + m


def rbox(c, half, r=0.0, R=None):
    """Rounded box, centre c, half extents, rounding r, rotation R (3x3)."""
    c = np.asarray(c, float)
    half = np.asarray(half, float) - r
    Ri = None if R is None else np.asarray(R)

    def f(P):
        q = P - c
        if Ri is not None:
            q = q @ Ri          # world -> box space (R orthonormal: q @ R == R.T q)
        q = np.abs(q) - half
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - r
    m = np.linalg.norm(np.asarray(half) + r)
    return f, c - m, c + m


def chain(pts, radii):
    """A tube through pts with per-point radii, as round cones (for ribs, cords, curved bones)."""
    out = []
    for i in range(len(pts) - 1):
        out.append(capsule(pts[i], pts[i + 1], radii[i], radii[i + 1]))
    return out


# ------------------------------------------------------------------ noise
_PERM = np.random.RandomState(1729).permutation(256)
_PERM = np.concatenate([_PERM, _PERM])
_GRAD = np.random.RandomState(4242).normal(size=(256, 3))
_GRAD /= np.linalg.norm(_GRAD, axis=1, keepdims=True)


def _fade(t):
    return t * t * t * (t * (t * 6 - 15) + 10)


def noise3(P, freq=1.0, seed=0):
    """Gradient noise, about -1..1."""
    p = P * freq + seed * 17.13
    i = np.floor(p).astype(np.int64)
    f = p - i
    i &= 255
    u = _fade(f)
    res = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = _PERM[_PERM[_PERM[i[:, 0] + dx] + i[:, 1] + dy] + i[:, 2] + dz]
                g = _GRAD[h]
                d = f - np.array([dx, dy, dz])
                v = np.einsum("ij,ij->i", g, d)
                w = (u[:, 0] if dx else 1 - u[:, 0]) * (u[:, 1] if dy else 1 - u[:, 1]) * (u[:, 2] if dz else 1 - u[:, 2])
                res = res + v * w
    return res * 1.8


def fbm(P, freq, octaves=4, seed=0, gain=0.5):
    a = 1.0
    s = 0.0
    n = 0.0
    for o in range(octaves):
        s += a * noise3(P, freq * (2.0 ** o), seed + o)
        n += a
        a *= gain
    return s / n


# ------------------------------------------------------------------ shapes
class Shape:
    """Primitives combined in order: ("u", k) smooth union, ("s", k) smooth subtraction."""

    def __init__(self, name):
        self.name = name
        self.ops = []
        self.disp = None          # f(P) -> metres added to the distance (surface roughness)
        self.lo = np.array([1e9] * 3)
        self.hi = np.array([-1e9] * 3)

    def u(self, prim, k=0.0):
        f, lo, hi = prim
        self.ops.append(("u", f, np.asarray(lo, float), np.asarray(hi, float), k))
        self.lo = np.minimum(self.lo, lo)
        self.hi = np.maximum(self.hi, hi)
        return self

    def s(self, prim, k=0.0):
        f, lo, hi = prim
        self.ops.append(("s", f, np.asarray(lo, float), np.asarray(hi, float), k))
        return self

    def many(self, prims, k=0.0):
        for p in prims:
            self.u(p, k)
        return self

    def eval(self, P, margin=0.03):
        P = np.asarray(P, float)
        d = np.full(len(P), FAR)
        for mode, f, lo, hi, k in self.ops:
            pad = k + margin
            m = np.all((P >= lo - pad) & (P <= hi + pad), axis=1)
            if not m.any():
                continue
            idx = np.nonzero(m)[0]
            v = f(P[idx])
            if mode == "u":
                d[idx] = smin(d[idx], v, k)
            else:
                d[idx] = smax(d[idx], -v, k)
        if self.disp is not None:
            d = d + self.disp(P)
        return d

    def grad(self, P, e=0.0006):
        g = np.zeros_like(P)
        for a in range(3):
            o = np.zeros(3)
            o[a] = e
            g[:, a] = self.eval(P + o) - self.eval(P - o)
        n = np.linalg.norm(g, axis=1, keepdims=True)
        return g / np.maximum(n, 1e-9)

    def project(self, P, steps=3):
        """Move points onto the surface (along the gradient)."""
        for _ in range(steps):
            d = self.eval(P)
            P = P - self.grad(P) * d[:, None]
        return P

    def ao(self, P, N, step=0.004, n=6, k=1.0):
        """Ambient occlusion from the distance field: how much closer the nearest surface is
        than it would be on an open plane, sampled along the normal (crevices, sockets, sutures)."""
        occ = np.zeros(len(P))
        w = 1.0
        for i in range(1, n + 1):
            h = step * i * (1.0 + 0.35 * i)
            d = self.eval(P + N * h, margin=h + 0.01)
            occ += w * np.maximum(h - d, 0.0) / h
            w *= 0.62
        return np.clip(1.0 - k * occ / 1.6, 0.0, 1.0)

    def grid(self, lo, h, dims, margin):
        """The field on a regular grid (lo + index * h), each primitive only over its own block."""
        nx, ny, nz = dims
        vol = np.full(dims, FAR)
        xs = lo[0] + np.arange(nx) * h
        ys = lo[1] + np.arange(ny) * h
        zs = lo[2] + np.arange(nz) * h
        for mode, f, plo, phi, k in self.ops:
            pad = k + margin
            i0 = np.clip(np.floor((plo - pad - lo) / h).astype(int), 0, np.array(dims))
            i1 = np.clip(np.ceil((phi + pad - lo) / h).astype(int) + 1, 0, np.array(dims))
            if np.any(i1 <= i0):
                continue
            B = np.stack(np.meshgrid(xs[i0[0]:i1[0]], ys[i0[1]:i1[1]], zs[i0[2]:i1[2]], indexing="ij"), -1)
            sh = B.shape[:3]
            v = f(B.reshape(-1, 3)).reshape(sh)
            blk = vol[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]]
            if mode == "u":
                vol[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = smin(blk, v, k)
            else:
                vol[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = smax(blk, -v, k)
        if self.disp is not None:
            G = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1).reshape(-1, 3)
            near = np.abs(vol.reshape(-1)) < 4 * h
            dv = np.zeros(len(G))
            dv[near] = self.disp(G[near])
            vol = vol + dv.reshape(dims)
        return vol

    def mesh(self, h=0.002, pad=0.006):
        """Marching cubes: (verts (V, 3), faces (F, 3)), outward winding."""
        lo = self.lo - pad
        hi = self.hi + pad
        dims = tuple(int(x) for x in (np.ceil((hi - lo) / h).astype(int) + 1))
        vol = self.grid(lo, h, dims, 2.5 * h)
        vol[0, :, :] = vol[-1, :, :] = vol[:, 0, :] = vol[:, -1, :] = vol[:, :, 0] = vol[:, :, -1] = FAR
        v, f, _, _ = marching_cubes(vol, 0.0, spacing=(h, h, h))
        v = v + lo
        # wind the faces outward (along the field's gradient)
        idx = np.linspace(0, len(f) - 1, min(400, len(f))).astype(int)
        tri = v[f[idx]]
        fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        g = self.grad(tri.mean(1))
        if np.einsum("ij,ij->i", fn, g).mean() < 0:
            f = f[:, ::-1]
        return v, f.copy()
