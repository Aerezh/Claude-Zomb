#!/usr/bin/env python3
"""Textures for the slaughterhouse props (scripts/maps/slaughter_props.gd).

    python3 -B tools/slaughter/tex_props.py

Writes assets/textures/slaughter/slp_*.png: seamless (every noise is made in
the frequency domain on a torus, every shape is drawn wrapped round the
edges), RGBA with the surface height in alpha (the PS2 shader's bump), like
the Blender-made assets/textures/*.png. Deterministic (fixed seeds).

  slp_pigskin      512   pale hide: mottling, fine wrinkles, bristle stipple, pores.
                         Kept light and near neutral pink: the props' vertex
                         colours carry the rot (pink -> grey-green -> purple-black).
  slp_meat         512   raw muscle: fibre grain, fat marbling, membrane sheen spots.
  slp_wood_bloody  512   end-grain butcher block: glued squares with growth rings,
                         soaked dark with old blood, cleaver scores.
  slp_offal        512   glistening coiled intestines, pink-grey to purple.
  slp_pile        1024   the corpse pit seen from above: packed carcass backs,
                         bellies and legs, all rotting (bloated grey-green to
                         purple-black and leather; no pink), dark wet gaps.
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures", "slaughter")


def fnoise(n, seed, lo, hi=None, aniso=(1.0, 1.0)):
    """Tileable band-limited noise, 0..1. lo/hi: frequency band in cycles per tile."""
    r = np.random.default_rng(seed)
    w = r.standard_normal((n, n))
    f = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(f * aniso[0], f * aniso[1])
    d = np.sqrt(fx * fx + fy * fy)
    filt = np.exp(-((d / lo) ** 2)) if hi is None else ((d >= lo) & (d <= hi)).astype(float) / np.maximum(d, 1) ** 0.5
    if hi is None:
        filt = filt / np.maximum(d, 1) ** 0.3
    out = np.real(np.fft.ifft2(np.fft.fft2(w) * filt))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def fbm(n, seed, base=4, octaves=5, aniso=(1.0, 1.0)):
    acc = np.zeros((n, n))
    amp = 1.0
    tot = 0.0
    for o in range(octaves):
        f = base * 2 ** o
        acc += amp * fnoise(n, seed + o * 17, f, f * 2, aniso)
        tot += amp
        amp *= 0.55
    acc /= tot
    acc -= acc.min()
    return acc / acc.max()


def save(name, rgb, h):
    rgb = np.clip(rgb, 0, 1)
    a = np.clip(h, 0, 1)
    img = np.dstack([rgb, a[..., None]])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    print("wrote", name, rgb.shape[0])


def wrap_stamp(acc, cx, cy, rad, fn):
    """Calls fn(dx, dy) on the wrapped window round (cx, cy) and returns (mask-ready values, slices)."""
    n = acc.shape[0]
    r = int(np.ceil(rad)) + 1
    xs = np.arange(int(cx) - r, int(cx) + r + 1)
    ys = np.arange(int(cy) - r, int(cy) + r + 1)
    X, Y = np.meshgrid(xs, ys)
    val = fn(X - cx, Y - cy)
    return val, (Y % n, X % n)


def pigskin():
    n = 512
    mott = fbm(n, 11, 3, 4)
    fine = fbm(n, 12, 24, 3)
    wr1 = fbm(n, 13, 10, 4, aniso=(0.25, 1.0))
    wr2 = fbm(n, 14, 10, 4, aniso=(1.0, 0.3))
    wrinkle = np.abs(wr1 - 0.5) * 2
    wrinkle = 1 - np.clip(wrinkle * 4, 0, 1)            # thin creases
    wrinkle2 = 1 - np.clip(np.abs(wr2 - 0.5) * 8, 0, 1)
    base = np.array([0.90, 0.76, 0.72])
    rgb = base[None, None, :] * (0.86 + 0.22 * mott[..., None])
    rgb *= (1 - 0.12 * (wrinkle[..., None] * 0.7 + wrinkle2[..., None] * 0.4))
    rgb[..., 0] += (mott - 0.5) * 0.06                  # blotchy redness
    rgb[..., 2] += (fbm(n, 15, 5, 3) - 0.5) * 0.06
    # bristle stipple: sparse short dark dots with a slight streak
    r = np.random.default_rng(16)
    st = np.zeros((n, n))
    for _ in range(4200):
        x, y = r.integers(0, n, 2)
        L = r.integers(1, 4)
        for k in range(L):
            st[(y + k) % n, (x + k // 2) % n] = 1
    rgb *= (1 - 0.35 * st[..., None])
    pores = (fine < 0.18).astype(float)
    rgb *= (1 - 0.08 * pores[..., None])
    h = 0.55 + 0.25 * (mott - 0.5) - 0.3 * wrinkle - 0.15 * wrinkle2 - 0.1 * pores
    save("slp_pigskin", rgb, h)


def meat():
    n = 512
    grain = fbm(n, 21, 6, 5, aniso=(0.12, 1.0))
    fibre = fbm(n, 22, 40, 2, aniso=(0.08, 1.0))
    marb = fbm(n, 23, 4, 5)
    warp = fbm(n, 24, 3, 3)
    fat = np.clip((np.abs(np.sin((marb + warp * 0.6) * 9.0)) - 0.95) * 14, 0, 1) * np.clip((marb - 0.35) * 3, 0, 1)
    dark = np.array([0.30, 0.04, 0.04])
    red = np.array([0.58, 0.12, 0.10])
    t = (0.35 + 0.65 * grain)[..., None]
    rgb = dark * (1 - t) + red * t
    rgb *= (0.85 + 0.3 * fibre[..., None])
    fatc = np.array([0.92, 0.84, 0.72])
    rgb = rgb * (1 - fat[..., None]) + fatc * fat[..., None]
    h = 0.5 + 0.3 * (grain - 0.5) + 0.15 * (fibre - 0.5) + 0.2 * fat
    save("slp_meat", rgb, h)


def wood_bloody():
    n = 512
    cells = 8                                       # 8 x 8 end-grain squares per tile
    cs = n // cells
    yy, xx = np.mgrid[0:n, 0:n]
    r = np.random.default_rng(31)
    ring = np.zeros((n, n))
    tone = np.zeros((n, n))
    for cy in range(cells):
        for cx in range(cells):
            # each block's heart lies outside it: rings cross as arcs
            hx = cx * cs + r.uniform(-1.5, 2.5) * cs
            hy = cy * cs + r.uniform(-1.5, 2.5) * cs
            sl = (slice(cy * cs, (cy + 1) * cs), slice(cx * cs, (cx + 1) * cs))
            d = np.hypot(xx[sl] - hx, yy[sl] - hy)
            ring[sl] = 0.5 + 0.5 * np.sin(d * r.uniform(0.5, 0.8))
            tone[sl] = r.uniform(-0.12, 0.12)
    jn = np.minimum(xx % cs, yy % cs)
    joint = (np.minimum(jn, cs - 1 - np.maximum(xx % cs, yy % cs) + 0) < 1).astype(float)
    joint = np.maximum(((xx % cs) < 1) | ((yy % cs) < 1), 0).astype(float)
    wood = np.array([0.50, 0.36, 0.24])
    rgb = wood * (0.8 + 0.2 * ring[..., None] + tone[..., None])
    soak = fbm(n, 32, 3, 5)
    s = np.clip((soak - 0.15) * 2.2, 0, 1)[..., None]
    blood = np.array([0.24, 0.04, 0.03])
    rgb = rgb * (1 - 0.85 * s) + blood * 0.85 * s
    rgb *= (1 - 0.35 * joint[..., None])
    # cleaver scores: short straight dark cuts
    sc = np.zeros((n, n))
    for _ in range(140):
        x0, y0 = r.uniform(0, n, 2)
        a = r.uniform(0, np.pi)
        L = r.uniform(15, 70)
        for t in np.linspace(0, L, int(L * 1.5)):
            x = int(x0 + np.cos(a) * t) % n
            y = int(y0 + np.sin(a) * t) % n
            sc[y, x] = 1
    rgb *= (1 - 0.45 * sc[..., None])
    rgb[..., 0] += 0.05 * sc * s[..., 0]
    h = 0.6 + 0.1 * ring - 0.35 * joint - 0.5 * sc
    save("slp_wood_bloody", rgb, h)


def offal():
    n = 512
    w1 = fbm(n, 41, 2, 3)
    w2 = fbm(n, 42, 2, 3)
    v = np.sin((w1 * 5 + w2 * 4) * np.pi * 2) * 0.5 + 0.5      # coiled bands
    tube = np.clip((v - 0.15) * 1.5, 0, 1) ** 0.6
    hl = np.clip((v - 0.8) * 5, 0, 1)                           # wet highlight along each coil
    hue = fbm(n, 43, 3, 4)
    pink = np.array([0.78, 0.52, 0.50])
    purple = np.array([0.38, 0.18, 0.26])
    rgb = pink * (1 - hue[..., None]) + purple * hue[..., None]
    rgb *= (0.35 + 0.65 * tube[..., None])
    rgb += hl[..., None] * 0.18
    veins = 1 - np.clip(np.abs(fbm(n, 44, 12, 3) - 0.5) * 14, 0, 1)
    rgb[..., 0] += veins * 0.08
    rgb[..., 1:] -= veins[..., None] * 0.06
    h = 0.15 + 0.85 * tube
    save("slp_offal", rgb, h)


def pile():
    n = 1024
    r = np.random.default_rng(51)
    rgb = np.zeros((n, n, 3))
    rgb[:] = np.array([0.09, 0.05, 0.04])                     # dark wet gaps
    hgt = np.zeros((n, n))
    mott = fbm(n, 52, 6, 4)
    # the pit is rotting only: bloated grey-green, green-brown, purple-black, brown-black,
    # dried leathery tan (no fresh pink, no scalded white)
    cols = [np.array(c) for c in ((0.50, 0.53, 0.40), (0.46, 0.50, 0.34), (0.40, 0.36, 0.28),
                                  (0.32, 0.22, 0.27), (0.42, 0.38, 0.29), (0.24, 0.19, 0.18))]
    px = n / 12.0                                               # 12 m per tile -> px per metre
    for _ in range(520):
        cx, cy = r.uniform(0, n, 2)
        L = r.uniform(1.2, 1.6) * px * 0.5                     # half length
        W = r.uniform(0.25, 0.34) * px
        a = r.uniform(0, np.pi * 2)
        ca, sa = np.cos(a), np.sin(a)
        col = cols[r.integers(0, len(cols))] * r.uniform(0.75, 1.05)
        def body(dx, dy, ca=ca, sa=sa, L=L, W=W):
            u = dx * ca + dy * sa
            v = -dx * sa + dy * ca
            return 1 - (u / L) ** 2 - (v / W) ** 2
        val, idx = wrap_stamp(hgt, cx, cy, L + 2, body)
        dome = np.sqrt(np.clip(val, 0, 1))
        top = dome * r.uniform(0.6, 1.0) + 0.15
        sel = (val > 0) & (top > hgt[idx])
        shade = (0.55 + 0.45 * dome)[..., None]
        rgb[idx[0][sel], idx[1][sel]] = (col * shade)[sel]
        hgt[idx[0][sel], idx[1][sel]] = top[sel]
        # head end: snout disc
        hx, hy = cx + ca * L * 0.95, cy + sa * L * 0.95
        def snout(dx, dy):
            return 1 - (dx * dx + dy * dy) / (W * 0.45) ** 2
        val2, idx2 = wrap_stamp(hgt, hx, hy, W * 0.5 + 2, snout)
        s2 = val2 > 0
        rgb[idx2[0][s2], idx2[1][s2]] = col * 0.72
        hgt[idx2[0][s2], idx2[1][s2]] = np.maximum(hgt[idx2[0][s2], idx2[1][s2]], 0.5)
        # legs: four thin dark-tipped strokes off the flanks
        for k in range(4):
            along = (-0.55 if k < 2 else 0.5) * L
            side = 1 if k % 2 else -1
            bx = cx + ca * along - sa * W * side
            by = cy + sa * along + ca * W * side
            la = a + side * np.pi * 0.5 + r.uniform(-0.6, 0.6)
            for t in np.linspace(0, W * 1.6, 12):
                x = int(bx + np.cos(la) * t) % n
                y = int(by + np.sin(la) * t) % n
                c = col * 0.8 if t < W * 1.3 else np.array([0.12, 0.09, 0.08])
                rgb[y, x] = c
                rgb[(y + 1) % n, x] = c
                rgb[y, (x + 1) % n] = c
                hgt[y, x] = max(hgt[y, x], 0.4)
        # rot: sloughed patch showing dark meat
        if r.random() < 0.18:
            def patch(dx, dy, rr=W * r.uniform(0.3, 0.6)):
                return 1 - (dx * dx + dy * dy) / rr ** 2
            ox, oy = cx + ca * r.uniform(-L, L) * 0.5, cy + sa * r.uniform(-L, L) * 0.5
            v3, i3 = wrap_stamp(hgt, ox, oy, W * 0.7, patch)
            s3 = (v3 > 0) & (hgt[i3] > 0.2)
            rgb[i3[0][s3], i3[1][s3]] = rgb[i3[0][s3], i3[1][s3]] * 0.35 + np.array([0.16, 0.04, 0.035])
    rgb *= (0.8 + 0.4 * mott[..., None])
    save("slp_pile", rgb, hgt)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pigskin()
    meat()
    wood_bloody()
    offal()
    pile()
