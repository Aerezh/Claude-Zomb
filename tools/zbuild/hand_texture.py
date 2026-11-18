#!/usr/bin/env python3
"""
The first-person hands' own skin: a dedicated texture for the rigged hands
(survivor_hands.json, from mh_build.py's export_hands). On the body atlas the
hands get under 1.5% of the texture (about 0.9 mm a pixel) and the body's pore
normal map, which turns to fuzz at arm's length. Here:

  1. the hands' UV islands (both hands) are packed on their own into one square,
     about 0.2 mm a pixel, and saved as "uv_hand" in survivor_hands.json;
  2. every texel is placed back on the open hand in 3D, and the skin is painted
     there, from the hand's own bones, so it all lands where it belongs with no
     seams: the survivor's skin tone (the body texture, blurred), lighter, pinker
     palms; knuckle wrinkles over the joints; flexion creases under them and the
     three main palm creases; fingernails with a lunula, cuticle and free edge;
     veins on the back of the hand; reddened knuckles and fingertips; a fine
     pore grain; and a little grime worked into the creases and nails;
  3. a height field for all of that becomes a gentle normal map.

    python3 tools/zbuild/hand_texture.py
-> assets/zombies/hands_albedo.png, hands_normal.png (and uv_hand in survivor_hands.json)

Rerun after mh_build.py rewrites survivor_hands.json.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ZOMB = os.path.join(HERE, "..", "..", "assets", "zombies")
RES = 2048
PAD = 10                      # pixels between packed islands (room for mip bleed)


def srgb_to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin_to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


# ---------------------------------------------------------------- packing
def islands(tris, nv):
    par = np.arange(nv)

    def find(a):
        while par[a] != a:
            par[a] = par[par[a]]
            a = par[a]
        return a
    for a, b, c in tris:
        for x, y in ((a, b), (b, c)):
            rx, ry = find(x), find(y)
            if rx != ry:
                par[rx] = ry
    roots = np.array([find(i) for i in range(nv)])
    tri_root = roots[tris[:, 0]]
    return [np.where(tri_root == r)[0] for r in np.unique(tri_root)]


def pack(boxes):
    """Shelf-pack boxes (w, h) at scale s into the unit square: the largest s that fits."""
    pad = PAD / RES

    def place(s):
        order = sorted(range(len(boxes)), key=lambda i: -boxes[i][1])
        x = y = rowh = 0.0
        pos = {}
        for i in order:
            w, h = boxes[i][0] * s, boxes[i][1] * s
            if x + w + pad > 1.0:
                x, y, rowh = 0.0, y + rowh + pad, 0.0
            if w + 2 * pad > 1.0 or y + h + pad > 1.0:
                return None
            pos[i] = (x + pad, y + pad)
            x += w + pad
            rowh = max(rowh, h)
        return pos
    lo, hi = 0.5, 20.0
    for _ in range(40):
        mid = (lo + hi) / 2
        if place(mid) is None:
            hi = mid
        else:
            lo = mid
    return lo, place(lo)


# ---------------------------------------------------------------- noise
def vnoise(P, scale, seed):
    """Smooth 3D value noise (-1..1) at feature size `scale` (m)."""
    q = P / scale
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)

    def h(dx, dy, dz):
        n = (i[:, 0] + dx) * 73856093 ^ (i[:, 1] + dy) * 19349663 ^ (i[:, 2] + dz) * 83492791 ^ seed * 2654435761
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1.0
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out = out + w * h(dx, dy, dz)
    return out


def fbm(P, scale, seed, octaves=3):
    out, amp, tot = 0, 1.0, 0
    for o in range(octaves):
        out = out + vnoise(P, scale / 2 ** o, seed + o * 17) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def seg_dist(P, a, b):
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1), t


def poly_dist(P, pts, n=None):
    """Distance to a polyline, measured in the plane across normal n (if given)."""
    if n is not None:
        P = P - np.outer(P @ n, n)
        pts = [p - n * (p @ n) for p in pts]
    d = np.full(len(P), np.inf)
    for a, b in zip(pts[:-1], pts[1:]):
        d = np.minimum(d, seg_dist(P, a, b)[0])
    return d


def gauss(x, w):
    return np.exp(-0.5 * (x / w) ** 2)


# ---------------------------------------------------------------- main
def main():
    jpath = os.path.join(ZOMB, "survivor_hands.json")
    d = json.load(open(jpath))
    body = np.asarray(Image.open(os.path.join(ZOMB, "live_albedo.png")).convert("RGB")).astype(np.float64) / 255.0
    BH, BW = body.shape[:2]

    # ---- 1. pack both hands' islands
    sides = {}
    boxes, owners = [], []
    for sd in ("l", "r"):
        h = d[sd]
        P = np.array(h["pos"]).reshape(-1, 3)
        U = np.array(h["uv"]).reshape(-1, 2)
        T = np.array(h["tris"]).reshape(-1, 3)
        sides[sd] = dict(P=P, U=U, T=T, N=np.array(h["nrm"]).reshape(-1, 3))
        for tl in islands(T, len(P)):
            vs = np.unique(T[tl])
            mn, mx = U[vs].min(0), U[vs].max(0)
            boxes.append((mx[0] - mn[0], mx[1] - mn[1]))
            owners.append((sd, vs, mn))
    s, pos = pack(boxes)
    print("islands %d, scale %.2f" % (len(boxes), s))
    for sd in sides:
        sides[sd]["UV"] = np.zeros_like(sides[sd]["U"])
    for i, (sd, vs, mn) in enumerate(owners):
        sides[sd]["UV"][vs] = (sides[sd]["U"][vs] - mn) * s + np.array(pos[i])

    # ---- 2. rasterize: per texel, its point on the hand, normal, body-texture UV, side
    Ptex = np.zeros((RES, RES, 3))
    Ntex = np.zeros((RES, RES, 3))
    Btex = np.zeros((RES, RES, 2))
    side = np.full((RES, RES), -1, np.int8)
    mm_px = np.zeros((RES, RES))
    for si, sd in enumerate(("l", "r")):
        S = sides[sd]
        for a, b, c in S["T"]:
            q = S["UV"][[a, b, c]] * RES - 0.5
            x0, y0 = np.floor(q.min(0)).astype(int)
            x1, y1 = np.ceil(q.max(0)).astype(int)
            x0, y0 = max(x0 - 1, 0), max(y0 - 1, 0)
            x1, y1 = min(x1 + 1, RES - 1), min(y1 + 1, RES - 1)
            xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            v0, v1 = q[1] - q[0], q[2] - q[0]
            den = v0[0] * v1[1] - v1[0] * v0[1]
            if abs(den) < 1e-12:
                continue
            px, py = xs - q[0][0], ys - q[0][1]
            l1 = (px * v1[1] - v1[0] * py) / den
            l2 = (v0[0] * py - px * v0[1]) / den
            l0 = 1 - l1 - l2
            m = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
            if not m.any():
                continue
            L = np.stack([l0[m], l1[m], l2[m]], 1)
            yy, xx = ys[m], xs[m]
            Ptex[yy, xx] = L @ S["P"][[a, b, c]]
            Ntex[yy, xx] = L @ S["N"][[a, b, c]]
            Btex[yy, xx] = L @ S["U"][[a, b, c]]
            side[yy, xx] = si
            a3 = np.linalg.norm(np.cross(S["P"][b] - S["P"][a], S["P"][c] - S["P"][a])) / 2
            mm_px[yy, xx] = np.sqrt(a3 / max(abs(den) / 2, 1e-12)) * 1000
    filled = side >= 0
    if os.environ.get("HT_DEBUG"):
        Image.fromarray(((side + 1) * 120).astype(np.uint8)).save(os.environ["HT_DEBUG"])
    print("texels %d (%.0f%%), %.2f mm a pixel" % (filled.sum(), filled.mean() * 100, np.median(mm_px[filled])))

    alb = np.zeros((RES, RES, 3))
    hgt = np.zeros((RES, RES))
    for si, sd in enumerate(("l", "r")):
        m = side == si
        P = Ptex[m]
        N = Ntex[m]
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        h = d[sd]
        H = {k: np.array(v) for k, v in h["heads"].items()}
        tips = {int(k): np.array(v) for k, v in h["tips"].items()}
        axes = {k: np.array(v) for k, v in h["axes"].items()}
        palm_n = np.array(h["palm"])
        J = lambda f, k: tips[f] if k == 4 else H["f%d_%d" % (f, k)]
        # ---- base tone: the survivor's own skin there, blurred (no grain), in linear light
        bu = Btex[m]
        base = body[np.clip((bu[:, 1] * BH).astype(int), 0, BH - 1), np.clip((bu[:, 0] * BW).astype(int), 0, BW - 1)]
        img = np.zeros((RES, RES, 3))
        img[m] = srgb_to_lin(base)
        wgt = ndimage.gaussian_filter(m.astype(float), 14)
        for c in range(3):
            img[..., c] = ndimage.gaussian_filter(img[..., c], 14) / np.maximum(wgt, 1e-6)
        col = img[m]
        col = col * 0.35 + srgb_to_lin(np.array([0.69, 0.50, 0.40])) * 0.65 * (col.mean(1, keepdims=True) / srgb_to_lin(np.array([0.69, 0.5, 0.4])).mean())
        ht = np.zeros(len(P))

        # ---- which bone each texel belongs to, and which way is the back of the hand there
        segs = []
        for f in range(1, 6):
            for k in range(1, 4):
                a, b = J(f, k), J(f, k + 1)
                ax = axes["f%d_%d" % (f, k)]
                pal = np.cross(ax, b - a)
                pal /= np.linalg.norm(pal)
                segs.append((f, k, a, b, ax, pal))
        for f in range(1, 6):
            a, b = H["hand"], J(f, 1)
            segs.append((f, 0, a, b, np.cross(b - a, palm_n) / np.linalg.norm(np.cross(b - a, palm_n)), palm_n))
        D = np.stack([seg_dist(P, s_[2], s_[3])[0] for s_ in segs], 1)
        near = D.argmin(1)
        fing = np.array([s_[0] for s_ in segs])[near]
        kseg = np.array([s_[1] for s_ in segs])[near]
        PAL = np.stack([s_[5] for s_ in segs])[near]
        palmar = (N * PAL).sum(1)            # +1 on the palm / finger pads, -1 on the back
        dorsal = np.clip(-palmar, 0, 1)
        volar = np.clip(palmar, 0, 1)
        wrist_d = (P - H["hand"]) @ (np.mean([J(f, 1) for f in (2, 3, 4, 5)], 0) - H["hand"]) / np.linalg.norm(np.mean([J(f, 1) for f in (2, 3, 4, 5)], 0) - H["hand"])
        on_hand = wrist_d > -0.01            # (past the wrist; the forearm under the sleeve just gets the tone)

        # ---- palms lighter and pinker; the backs a touch more tanned
        col = col * (1 + 0.16 * volar[:, None]) * np.array([1.0, 0.97, 0.95]) ** (volar[:, None] * 1.0)
        col = col * (1 - 0.06 * dorsal[:, None] * np.array([0.0, 0.3, 0.6]))

        # ---- fine grain and mottling (subtle: it is what read as fuzz before)
        grain = vnoise(P, 0.00045, 3)
        mott = fbm(P, 0.006, 11)
        ht += grain * 0.00002 + fbm(P, 0.0015, 5, 2) * 0.00003
        col *= (1 + 0.015 * grain + 0.05 * mott)[:, None]

        # ---- joints: wrinkles over the back, flexion creases under
        red = np.zeros(len(P))
        dark = np.zeros(len(P))
        for f in range(1, 6):
            for k in (1, 2, 3):
                Jp = J(f, k)
                dirn = J(f, k + 1) - Jp
                L = np.linalg.norm(dirn)
                dirn /= L
                ax = axes["f%d_%d" % (f, k)]
                rel = P - Jp
                sx = rel @ dirn                         # along the finger from the joint
                lat = rel @ ax
                near_j = np.exp(-0.5 * (np.linalg.norm(rel - np.outer(sx, dirn), axis=1) / 0.016) ** 2)
                if k == 1 and f > 1:
                    # the big knuckle: a bony bump on the back, reddened, a few loose folds
                    bump = gauss(sx, 0.007) * gauss(lat, 0.007) * dorsal
                    ht += bump * 0.0006
                    red += bump * 0.5
                    s0 = sx - 18 * lat ** 2
                    for o in (-0.004, 0.0, 0.004):
                        ht -= gauss(s0 - o, 0.0004) * dorsal * near_j * gauss(sx, 0.008) * 0.00012
                    # the palmar digital crease, where the finger leaves the palm (about the web)
                    s1 = sx - 0.019 + 25 * lat ** 2
                    c = gauss(s1, 0.0005) * volar * near_j
                    ht -= c * 0.0003
                    dark += c * 0.8
                    continue
                if k == 1:
                    continue
                # finger joints (PIP k=2, DIP k=3; the thumb's two): curved knuckle wrinkles on the back
                s0 = sx - 22 * lat ** 2
                wob = 0.0003 * np.sin(lat * 900 + f * 2 + k)
                nlines = 5 if k == 2 else 3
                spread = 0.0028 if k == 2 else 0.0022
                wr = 0
                for i in range(nlines):
                    o = (i - (nlines - 1) / 2) * spread / (nlines - 1) * 2
                    wr += gauss(s0 + wob - o, 0.00035) * (1 - abs(o) / (spread * 1.6))
                wr *= dorsal * near_j * gauss(sx, 0.006)
                ht -= wr * 0.00016
                dark += wr * 0.35
                red += gauss(sx, 0.005) * gauss(lat, 0.006) * dorsal * (0.35 if k == 2 else 0.2)
                # flexion creases underneath: one deep line (two at the middle joint)
                s1 = sx + 12 * lat ** 2
                cr = gauss(s1, 0.00045) + (gauss(s1 + 0.0018, 0.0004) * 0.8 if k == 2 else 0)
                cr *= volar * near_j
                ht -= cr * 0.00028
                dark += cr * 0.7

        # ---- the three main palm creases (drawn across the palm's plane)
        M = {f: J(f, 1) for f in range(1, 6)}
        Hh = H["hand"]
        lerp = lambda a, b, t: a + (b - a) * t
        palm_region = volar * (kseg == 0) * on_hand
        creases = [
            [lerp(M[5], Hh, 0.2), lerp(M[4], Hh, 0.24), lerp(M[3], Hh, 0.2), lerp((M[2] + M[3]) / 2, Hh, 0.1)],       # distal transverse ("heart")
            [lerp(M[2], Hh, 0.22), lerp(M[3], Hh, 0.36), lerp(M[4], Hh, 0.46), lerp(M[5], Hh, 0.55)],                 # proximal transverse ("head")
            [lerp(M[2], Hh, 0.2), lerp(lerp(M[2], M[1], 0.5), Hh, 0.42), lerp(lerp(M[2], M[1], 0.35), Hh, 0.68), lerp(Hh, M[1], 0.12)],  # thenar ("life")
        ]
        for i, cpts in enumerate(creases):
            dd = poly_dist(P, cpts, palm_n)
            c = gauss(dd, 0.0006 if i < 2 else 0.0007) * palm_region
            ht -= c * 0.00035
            dark += c * 0.9
        # fine lines all over the palm
        fl = np.abs(vnoise(P * np.array([1.0, 1.0, 1.0]), 0.004, 23))
        c = gauss(fl, 0.03) * palm_region * 0.35
        ht -= c * 0.00008
        dark += c * 0.3

        # ---- veins on the back of the hand
        vein = np.zeros(len(P))
        back = dorsal * (kseg == 0) * on_hand
        for i, (fa, fb) in enumerate(((2, 3), (3, 4), (4, 5), (2, 2))):
            end = lerp((M[fa] + M[fb]) / 2, Hh, 0.3) if fa != fb else lerp(lerp(M[2], M[1], 0.4), Hh, 0.35)
            start = lerp(Hh, (M[3] + M[4]) / 2, 0.02) + (M[fa] - M[4]) * 0.25
            mid = lerp(start, end, 0.5) + np.cross(end - start, palm_n) / np.linalg.norm(np.cross(end - start, palm_n)) * 0.004 * (1 if i % 2 else -1)
            pts = [start, lerp(start, mid, 0.6), mid, lerp(mid, end, 0.5), end]
            dd = poly_dist(P, pts, palm_n)
            vein = np.maximum(vein, gauss(dd, 0.0017) * back)
        ht += vein * 0.0003
        col *= (1 - vein[:, None] * np.array([0.05, 0.025, -0.01]))

        # ---- fingernails (on the back of each last bone)
        nail = np.zeros(len(P))
        for f in range(1, 6):
            a, b = J(f, 3), J(f, 4)
            dirn = b - a
            L = np.linalg.norm(dirn)
            dirn /= L
            ax = axes["f%d_3" % f]
            up = -np.cross(ax, dirn)
            up /= np.linalg.norm(up)
            rel = P - a
            t = (rel @ dirn) / L
            lat = rel @ ax
            hi_ = rel @ up
            w = {1: 0.0072, 2: 0.0058, 3: 0.006, 4: 0.0056, 5: 0.0049}[f]
            t0 = 0.42 if f > 1 else 0.38
            u = lat / w
            inside = (np.abs(u) < 1) & (t > t0 + 0.1 * u ** 2) & (hi_ > 0) & (fing == f) & (kseg == 3)
            soft = np.clip((1 - np.abs(u)) * 6, 0, 1) * np.clip((t - t0 - 0.1 * u ** 2) * 25, 0, 1) * inside
            nail = np.maximum(nail, soft)
            # the nail's own colours: pink bed, pale lunula, white free edge, a dirty line under it
            bed = srgb_to_lin(np.array([0.74, 0.56, 0.50]))
            lun = srgb_to_lin(np.array([0.79, 0.65, 0.59]))
            edge = srgb_to_lin(np.array([0.80, 0.72, 0.62]))
            nc = np.tile(bed, (len(P), 1))
            lu = np.clip(1 - (t - t0 - 0.1 * u ** 2) / 0.1, 0, 1) * np.clip((0.7 - np.abs(u)) * 4, 0, 1) * 0.6
            nc = nc * (1 - lu[:, None]) + lun * lu[:, None]
            fe = np.clip((t - 0.965) * 30, 0, 1) * 0.8
            nc = nc * (1 - fe[:, None]) + edge * fe[:, None]
            grime = gauss(t - 0.96, 0.01) * 0.35
            nc *= (1 - grime[:, None] * 0.6)
            col = col * (1 - soft[:, None] * 0.85) + nc * soft[:, None] * 0.85
            ht += soft * 0.00025 + soft * vnoise(np.stack([lat * 40, t * 0.002, lat], 1), 0.01, 31) * 0.000006
            # the cuticle and the nail's side walls: a dark, slightly sunken rim
            rim = gauss(np.abs(u) - 1, 0.12) * (t > t0) * (t < 0.98) + gauss(t - t0 - 0.1 * u ** 2, 0.02) * (np.abs(u) < 1)
            rim *= (hi_ > 0) * (fing == f) * (kseg == 3)
            dark += rim * 0.3
            ht -= rim * 0.00005
            # pinker pads
            red += gauss(t - 0.75, 0.25) * volar * (fing == f) * (kseg == 3) * 0.35

        # ---- colour the creases, knuckles, grime
        redc = srgb_to_lin(np.array([0.70, 0.40, 0.36]))
        r_ = np.clip(red, 0, 1)[:, None] * (1 - nail[:, None])
        col = col * (1 - r_ * 0.3) + redc * col.mean(1, keepdims=True) / redc.mean() * r_ * 0.3
        dirt = np.clip(fbm(P, 0.009, 41) * 1.6 - 0.2, 0, 1) * (0.5 + 0.5 * dorsal) * 0.12
        col *= (1 - np.clip(dark, 0, 1.2)[:, None] * 0.28) * (1 - dirt[:, None]) * np.array([1.0, 0.99, 0.97])
        # a few faint healed scratches across the back
        rng = np.random.default_rng(si + 4)
        for _ in range(3):
            a = lerp(Hh, M[rng.integers(2, 6)], rng.uniform(0.3, 0.8))
            v = np.cross(palm_n, M[3] - Hh)
            v = v / np.linalg.norm(v) * rng.uniform(-1, 1) + (M[3] - Hh) / np.linalg.norm(M[3] - Hh) * rng.uniform(-0.6, 0.6)
            b = a + v / np.linalg.norm(v) * rng.uniform(0.008, 0.016)
            dd = poly_dist(P, [a, b], palm_n)
            sc = gauss(dd, 0.00025) * back
            col = col * (1 - sc[:, None] * 0.25) + srgb_to_lin(np.array([0.6, 0.32, 0.28])) * sc[:, None] * 0.25

        alb[m] = col
        hgt[m] = ht

    # ---- 3. normal map from the height (m), with each texel's own size
    mmp = np.where(filled, mm_px, np.median(mm_px[filled])) / 1000.0
    # grow everything past the island edges so filtering never pulls in black
    idx = ndimage.distance_transform_edt(~filled, return_distances=False, return_indices=True)
    alb = alb[idx[0], idx[1]]
    hgt = hgt[idx[0], idx[1]]
    mmp = mmp[idx[0], idx[1]]
    hgt_s = ndimage.gaussian_filter(hgt, 0.6)
    gx = (np.roll(hgt_s, -1, 1) - np.roll(hgt_s, 1, 1)) / (2 * mmp)
    gy = (np.roll(hgt_s, -1, 0) - np.roll(hgt_s, 1, 0)) / (2 * mmp)
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)          # OpenGL convention (green up), as Godot reads it
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray((np.clip(n * 0.5 + 0.5, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(ZOMB, "hands_normal.png"))
    Image.fromarray((lin_to_srgb(alb) * 255 + 0.5).astype(np.uint8)).save(os.path.join(ZOMB, "hands_albedo.png"))
    print("wrote hands_albedo.png, hands_normal.png; albedo mean sRGB", lin_to_srgb(alb[filled]).mean(0).round(3))

    for sd in ("l", "r"):
        d[sd]["uv_hand"] = np.round(sides[sd]["UV"], 5).reshape(-1).tolist()
    json.dump(d, open(jpath, "w"), separators=(",", ":"))
    print("uv_hand ->", jpath)


if __name__ == "__main__":
    main()
