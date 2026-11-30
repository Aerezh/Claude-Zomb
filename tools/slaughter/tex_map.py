#!/usr/bin/env python3
"""THE SLAUGHTERHOUSE: the map's surfaces (MAP builder).

Writes assets/textures/slaughter/sl_*.png: seamless RGBA textures with the
height in alpha (like assets/textures/*.png, for the PS2 shader's bump), plus
the decals (alpha = coverage) and the steel grating (alpha = solid / hole).

    python3 -B tools/slaughter/tex_map.py

Everything is drawn with numpy from fixed seeds: a re-run writes the same files.
  sl_tile_floor      1024  4x4 white 20 cm floor tiles, dark grout, yellowed grime,
                           brown rings, cracked and chipped tiles, a few missing
  sl_tile_wall       1024  6x6 cream glazed 15 cm wall tiles, grime runs, crazing
  sl_tile_wall_dark   512  dark green-grey tiles (dado band, skirting)
  sl_sheet           1024  galvanised steel sheet, standing seam every 1 m, rivet rows,
                           rust bleeds, grime (the texture spans 2 x 2 m)
  sl_sheet_blood     1024  the same sheet under dried blood: spray arcs, drips and
                           smears, dense at the bottom (the floor) and gone by the top
  sl_frost_panel     1024  white enamel cold-store panels, seam every 1.2 m, frost
  sl_pit_wall        1024  stained concrete with gore streaks running down
  sl_grating          512  steel bar grating (alpha = solid)
  decals              512  sl_splat_0..3, sl_smear_0..1, sl_drag, sl_prints,
                           sl_frost_0..1, sl_straw, sl_bristle
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures", "slaughter")


# ------------------------------------------------------------------ helpers

def pnoise(size, cells, seed, octaves=4, gain=0.5):
    """Periodic (tileable) fractal value noise in 0..1."""
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size), np.float32)
    amp, tot = 1.0, 0.0
    c = cells
    for _ in range(octaves):
        g = rng.random((c, c)).astype(np.float32)
        up = ndimage.zoom(g, size / c, order=3, mode="grid-wrap", grid_mode=True)[:size, :size]
        out += up * amp
        tot += amp
        amp *= gain
        c = min(c * 2, size)
    out /= tot
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / (hi - lo + 1e-6), 0, 1)


def wrap_blur(a, s):
    return ndimage.gaussian_filter(a, s, mode="wrap")


def smooth(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, rgb, alpha):
    os.makedirs(OUT, exist_ok=True)
    rgb = np.clip(rgb, 0, 1)
    a = np.clip(alpha, 0, 1)
    img = np.dstack([rgb, a[..., None]]) if rgb.ndim == 3 else None
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    print("wrote", name, rgb.shape[0])


def blob(canvas, cx, cy, r, val=1.0, soft=1.5):
    """Add a soft disc to canvas (wrapping)."""
    n = canvas.shape[0]
    rr = int(r + soft * 3 + 2)
    ys = np.arange(int(cy) - rr, int(cy) + rr + 1)
    xs = np.arange(int(cx) - rr, int(cx) + rr + 1)
    X, Y = np.meshgrid(xs, ys)
    d = np.sqrt((X - cx) ** 2 + (Y - cy) ** 2)
    v = np.clip((r - d) / soft + 0.5, 0, 1) * val
    yi, xi = Y % n, X % n
    np.maximum.at(canvas, (yi, xi), v)


def grid_lines(n, count, width):
    """Distance-to-grout mask for a count x count tiling (1 = grout)."""
    f = (np.arange(n) + 0.5) * count / n
    fr = f - np.floor(f)
    d = np.minimum(fr, 1 - fr) * n / count          # px from nearest grout line
    return d


def tile_ids(n, count):
    return np.floor((np.arange(n) + 0.5) * count / n).astype(int)


# ------------------------------------------------------------------ tiles

def tiles(n, count, seed, base, grout_col, grout_px, grime_amt, chips, missing, rings, cracks, crazing):
    rng = np.random.default_rng(seed)
    d1 = grid_lines(n, count, grout_px)
    DX, DY = np.meshgrid(d1, d1)
    dist = np.minimum(DX, DY)
    ids = tile_ids(n, count)
    IX, IY = np.meshgrid(ids, ids)
    tid = IY * count + IX
    tone = rng.normal(0, 0.025, count * count)[tid]
    # the glaze: a slight bevel at each tile's edge
    bevel = smooth(dist, grout_px * 0.5, grout_px * 0.5 + 6)
    grout = 1 - smooth(dist, grout_px * 0.5 - 1, grout_px * 0.5 + 1)
    rgb = np.ones((n, n, 3), np.float32) * np.array(base, np.float32)
    rgb *= (1 + tone)[..., None]
    rgb *= (0.88 + 0.12 * bevel)[..., None]
    h = 0.55 + 0.35 * bevel
    # grime: low-frequency yellow-brown, settled in the grout and the tile edges
    g = pnoise(n, 4, seed + 1, 5)
    g2 = pnoise(n, 16, seed + 2, 4)
    grime = np.clip(g * 0.7 + g2 * 0.5 - 0.35, 0, 1) * grime_amt
    edge = 1 - smooth(dist, grout_px * 0.5, grout_px * 0.5 + 14)
    yellow = np.array([0.78, 0.66, 0.42], np.float32)
    rgb = rgb * (1 - (grime * 0.5 + edge * 0.25 * grime_amt)[..., None]) + yellow * rgb * (grime * 0.5)[..., None]
    # stains: big blotches of old blood and filth soaked into the glaze
    st = pnoise(n, 3, seed + 21, 5)
    st2 = pnoise(n, 12, seed + 22, 4)
    stain = smooth(st * 0.7 + st2 * 0.45, 0.55, 0.95) * grime_amt
    rgb = rgb * (1 - stain[..., None] * np.array([0.35, 0.5, 0.58], np.float32))
    # brown rings: old stains that dried from the outside in
    for _ in range(rings):
        cx, cy, r = rng.random() * n, rng.random() * n, rng.uniform(n * 0.03, n * 0.09)
        Y, X = np.ogrid[:n, :n]
        dx = (X - cx + n / 2) % n - n / 2
        dy = (Y - cy + n / 2) % n - n / 2
        d = np.sqrt(dx * dx + dy * dy) / r
        ring = (np.exp(-((d - 1) ** 2) / 0.02) * 0.28 + smooth(1 - d, 0, 0.6) * 0.14) * (0.5 + pnoise(n, 24, seed + 30, 2))
        rgb = rgb * (1 - ring[..., None] * np.array([0.35, 0.5, 0.62], np.float32))
    # crazing: fine cracks in the glaze
    if crazing > 0:
        c = pnoise(n, 48, seed + 7, 2)
        cr = np.exp(-((c - 0.5) ** 2) / 0.0006) * crazing
        rgb *= (1 - cr * 0.22)[..., None]
    # cracked tiles: a jagged line across a tile
    for _ in range(cracks):
        t = rng.integers(0, count * count)
        tx, ty = (t % count) * n / count, (t // count) * n / count
        x0, y0 = tx + rng.random() * n / count, ty
        x1, y1 = tx + rng.random() * n / count, ty + n / count
        steps = 60
        cm = np.zeros((n, n), np.float32)
        px, py = x0, y0
        for s in range(steps):
            fx = x0 + (x1 - x0) * s / steps + rng.normal(0, 3)
            fy = y0 + (y1 - y0) * s / steps
            blob(cm, fx, fy, 1.2, 1.0, 0.8)
        rgb *= (1 - cm * 0.6)[..., None]
        h -= cm * 0.25
    # chips at tile corners and edges
    for _ in range(chips):
        ix, iy = rng.integers(0, count), rng.integers(0, count)
        cx = ix * n / count + rng.choice([0, 1]) * n / count + rng.normal(0, 4)
        cy = iy * n / count + rng.random() * n / count
        if rng.random() < 0.5:
            cx, cy = cy, cx
        cm = np.zeros((n, n), np.float32)
        blob(cm, cx, cy, rng.uniform(5, 14), 1.0, 2.0)
        rgb = rgb * (1 - cm[..., None]) + cm[..., None] * np.array([0.42, 0.4, 0.36], np.float32)
        h -= cm * 0.35
    # grout last, over everything
    gn = pnoise(n, 32, seed + 3, 3)
    gcol = np.array(grout_col, np.float32) * (0.75 + 0.5 * gn)[..., None]
    rgb = rgb * (1 - grout[..., None]) + gcol * grout[..., None]
    h = h * (1 - grout) + 0.15 * grout
    # missing tiles: the screed underneath, filthy
    for _ in range(missing):
        t = rng.integers(0, count * count)
        m = (tid == t).astype(np.float32)
        m = wrap_blur(m, 1.0)
        sc = pnoise(n, 24, seed + 11 + t, 4)
        scr = np.dstack([0.30 + 0.1 * sc, 0.26 + 0.08 * sc, 0.21 + 0.06 * sc])
        rgb = rgb * (1 - m[..., None]) + scr * m[..., None]
        h = h * (1 - m) + (0.02 + 0.06 * sc) * m
    return rgb, h


# ------------------------------------------------------------------ sheet metal

def sheet(n, seed):
    rng = np.random.default_rng(seed)
    # galvanised: a dull grey with spangle (crystal patches) and streaks
    sp = pnoise(n, 40, seed + 1, 2)
    spq = np.floor(sp * 5) / 5
    st = pnoise(n, 8, seed + 2, 5)
    base = 0.50 + 0.07 * (spq - 0.5) + 0.12 * (st - 0.5)
    rgb = np.dstack([base * 0.96, base * 0.98, base * 1.02])
    h = 0.5 + 0.1 * (spq - 0.5)
    X = np.arange(n)
    # standing seams every 1 m (texture = 2 m): at x = 0 and n/2
    for sx in (0, n // 2):
        dx = np.abs(((X - sx + n / 2) % n) - n / 2)
        ridge = np.exp(-(dx / 5.0) ** 2)
        shade = np.exp(-((dx - 9) / 4.0) ** 2) * 0.35
        rgb = rgb * (1 + ridge * 0.35 - shade)[None, :, None]
        h = h + ridge[None, :] * 0.4
    # horizontal lap seam at mid height
    Y = np.arange(n)
    for sy in (n // 4, 3 * n // 4):
        dy = np.abs(((Y - sy + n / 2) % n) - n / 2)
        rgb = rgb * (1 - np.exp(-(dy / 2.5) ** 2) * 0.35 + np.exp(-((dy + 4) / 2.0) ** 2) * 0.1)[:, None, None]
    # rivet rows along the seams and the laps
    riv = np.zeros((n, n), np.float32)
    for sx in (0, n // 2):
        for k in range(16):
            for off in (-14, 14):
                blob(riv, sx + off, k * n / 16 + 8, 3.2, 1.0, 1.0)
    for sy in (n // 4, 3 * n // 4):
        for k in range(16):
            blob(riv, k * n / 16 + 16, sy + 10, 3.0, 1.0, 1.0)
    rgb = rgb * (1 + riv * 0.25)[..., None]
    h = h + riv * 0.35
    # rust bleeding down from the rivets
    bleed = wrap_blur(riv, 1.5)
    run = np.zeros_like(bleed)
    acc = bleed.copy()
    for k in range(1, 70, 3):
        acc = np.roll(bleed, k, axis=0) * np.exp(-k / 30.0)
        run = np.maximum(run, acc)
    run *= pnoise(n, 64, seed + 5, 2) * 1.4
    rustc = np.array([0.45, 0.24, 0.12], np.float32)
    rgb = rgb * (1 - run[..., None] * 0.7) + rustc * run[..., None] * 0.7
    # grime: vertical streaks and blotches
    vs = pnoise(n, 6, seed + 6, 4)
    streak = ndimage.zoom(rng.random((8, 64)).astype(np.float32), (n / 8, n / 64), order=3, mode="grid-wrap", grid_mode=True)
    grime = np.clip(vs * 0.6 + streak * 0.5 - 0.45, 0, 1)
    rgb *= (1 - grime * 0.45)[..., None]
    return rgb, np.clip(h, 0, 1)


def blood_spray(n, seed, density_rows):
    """Dried blood over a wall texture whose bottom is the floor: a coverage mask
    (0..1) and darkness. density_rows(Y) -> density 0..1 per row."""
    rng = np.random.default_rng(seed)
    cov = np.zeros((n, n), np.float32)
    Y = np.arange(n)
    dens = density_rows(Y)
    # spray arcs: droplets along curved paths flung up from the floor
    for _ in range(170):
        cx = rng.random() * n
        base_y = n - rng.random() * n * 0.25
        ang = rng.uniform(-1.2, 1.2)
        length = rng.uniform(n * 0.08, n * 0.35)
        for k in range(int(length / 3)):
            t = k / max(1, length / 3)
            x = cx + np.sin(ang) * length * t + rng.normal(0, 4)
            y = base_y - np.cos(ang) * length * t + t * t * 30 + rng.normal(0, 4)
            yi = int(y) % n
            if rng.random() > dens[yi] * 1.2:
                continue
            blob(cov, x, y, rng.uniform(0.8, 3.0) * (1.4 - t), 1.0, 0.8)
    # heavy splashes low down
    for _ in range(80):
        y = n - abs(rng.normal(0, n * 0.22))
        x = rng.random() * n
        if rng.random() > dens[int(y) % n]:
            continue
        r = rng.uniform(6, 22)
        for j in range(12):
            blob(cov, x + rng.normal(0, r * 0.6), y + rng.normal(0, r * 0.5), rng.uniform(r * 0.2, r * 0.6), 1.0, 2.0)
    # drips: running down from a fraction of the drops
    drip = np.zeros_like(cov)
    for _ in range(220):
        x = rng.random() * n
        y0 = n - rng.random() * n * 0.8
        if rng.random() > dens[int(y0) % n] * 1.5:
            continue
        L = rng.uniform(20, 160)
        w = rng.uniform(0.8, 2.2)
        for k in range(int(L)):
            blob(drip, x + np.sin(k * 0.05) * 1.5, y0 + k, w * (1 - 0.5 * k / L), 1.0, 0.6)
        blob(drip, x, y0 + L, w * 1.6, 1.0, 0.8)
    cov = np.maximum(cov, drip * 0.95)
    # smears: wide wiped areas near the floor
    sm = pnoise(n, 6, seed + 9, 4)
    smear = smooth(sm, 0.55, 0.85) * dens[:, None] ** 1.5 * 0.8
    cov = np.maximum(cov, smear)
    cov = np.clip(cov, 0, 1)
    return cov


def apply_blood(rgb, h, cov, seed, wet=False, col=(0.17, 0.045, 0.03)):
    n = rgb.shape[0]
    v = pnoise(n, 16, seed + 3, 3)
    dark = np.dstack([col[0] + 0.07 * v, col[1] + 0.02 * v, col[2] + 0.012 * v])
    if wet:
        dark = dark * 1.25
    a = np.clip(cov * (0.75 + 0.35 * v), 0, 1)
    rgb = rgb * (1 - a[..., None]) + dark * a[..., None]
    h = h + cov * 0.06
    return rgb, np.clip(h, 0, 1)


# ------------------------------------------------------------------ others

def frost_panel(n, seed):
    rng = np.random.default_rng(seed)
    base = pnoise(n, 8, seed + 1, 4)
    rgb = np.dstack([0.80 + 0.05 * base, 0.82 + 0.05 * base, 0.84 + 0.05 * base])
    h = np.full((n, n), 0.5, np.float32)
    X = np.arange(n)
    for sx in (0, n // 2):     # 2.4 m texture: seams every 1.2 m
        dx = np.abs(((X - sx + n / 2) % n) - n / 2)
        groove = np.exp(-(dx / 3.0) ** 2)
        rgb = rgb * (1 - groove * 0.45)[None, :, None]
        h -= groove[None, :] * 0.35
        # the shallow ribs of the panel face
        rib = 0.5 + 0.5 * np.cos((dx / (n / 2)) * np.pi * 8)
    rgb *= (0.97 + 0.03 * rib)[None, :, None]
    # yellowed and grimy enamel
    g = pnoise(n, 5, seed + 2, 5)
    rgb = rgb * (1 - smooth(g, 0.55, 0.95)[..., None] * np.array([0.12, 0.18, 0.3]))
    # frost: crystalline crust, bluish white, with sparkle
    fr = pnoise(n, 12, seed + 3, 5)
    cr = pnoise(n, 96, seed + 4, 2)
    frost = smooth(fr, 0.35, 0.8)
    fcol = np.dstack([0.86 + 0.1 * cr, 0.9 + 0.08 * cr, 0.96 + 0.04 * cr])
    rgb = rgb * (1 - frost[..., None] * 0.8) + fcol * frost[..., None] * 0.8
    h += frost * 0.3 + cr * frost * 0.15
    # rust weeping from the fixings
    riv = np.zeros((n, n), np.float32)
    for sx in (0, n // 2):
        for k in range(6):
            blob(riv, sx + 18, k * n / 6 + 30, 3.0)
            blob(riv, sx - 18, k * n / 6 + 30, 3.0)
    run = np.zeros_like(riv)
    for k in range(1, 50, 2):
        run = np.maximum(run, np.roll(riv, k, axis=0) * np.exp(-k / 20.0))
    rgb = rgb * (1 - run[..., None] * 0.5) + np.array([0.42, 0.26, 0.16]) * run[..., None] * 0.5
    return rgb, np.clip(h, 0, 1)


def pit_wall(n, seed):
    rng = np.random.default_rng(seed)
    a = pnoise(n, 6, seed + 1, 6)
    b = pnoise(n, 48, seed + 2, 3)
    c = 0.40 + 0.12 * (a - 0.5) + 0.08 * (b - 0.5)
    rgb = np.dstack([c * 1.02, c * 0.97, c * 0.9])
    h = 0.5 + 0.3 * (b - 0.5) + 0.2 * (a - 0.5)
    # shuttering lines every 0.75 m (the texture spans 3 m)
    Y = np.arange(n)
    for k in range(4):
        dy = np.abs(((Y - k * n / 4 + n / 2) % n) - n / 2)
        rgb = rgb * (1 - np.exp(-(dy / 2.0) ** 2) * 0.3)[:, None, None]
    # gore streaks running down: long vertical runs, dark red-brown to black
    streak = ndimage.zoom(rng.random((6, 96)).astype(np.float32), (n / 6, n / 96), order=3, mode="grid-wrap", grid_mode=True)
    st2 = ndimage.zoom(rng.random((3, 40)).astype(np.float32), (n / 3, n / 40), order=3, mode="grid-wrap", grid_mode=True)
    gore = smooth(streak * 0.6 + st2 * 0.6, 0.62, 0.95)
    v = pnoise(n, 20, seed + 4, 3)
    gcol = np.dstack([0.16 + 0.08 * v, 0.04 + 0.02 * v, 0.03 + 0.01 * v])
    rgb = rgb * (1 - gore[..., None] * 0.9) + gcol * gore[..., None] * 0.9
    # damp, dark patches
    damp = smooth(pnoise(n, 4, seed + 5, 4), 0.5, 0.9)
    rgb *= (1 - damp * 0.35)[..., None]
    h -= gore * 0.05
    return rgb, np.clip(h, 0, 1)


def grating(n, seed):
    pitch_b, wb = 32, 8           # bearing bars (along v)
    pitch_c, wc = 128, 7          # cross rods
    X = np.arange(n)
    bx = ((X % pitch_b) < wb)
    cy = ((X % pitch_c) < wc)
    solid = bx[None, :] | cy[:, None]
    nz = pnoise(n, 32, seed, 3)
    col = 0.34 + 0.12 * nz
    # bars catch light on their top edge
    edge = ((X % pitch_b) == 1) | ((X % pitch_b) == 2)
    col = col + 0.12 * edge[None, :]
    rust = smooth(pnoise(n, 8, seed + 1, 4), 0.6, 0.9)
    rgb = np.dstack([col * (1 + 0.25 * rust), col * (1 - 0.05 * rust), col * (1 - 0.25 * rust)])
    rgb = rgb * (1 - rust[..., None] * 0.3) + np.array([0.3, 0.12, 0.06]) * rust[..., None] * 0.3
    # crusted gore on the bars here and there
    gore = smooth(pnoise(n, 6, seed + 2, 4), 0.62, 0.85)
    rgb = rgb * (1 - gore[..., None] * 0.7) + np.array([0.18, 0.04, 0.03]) * gore[..., None] * 0.7
    return rgb, solid.astype(np.float32)


# ------------------------------------------------------------------ decals

def decal_mask_radial(n):
    Y, X = np.mgrid[:n, :n]
    d = np.sqrt((X - n / 2) ** 2 + (Y - n / 2) ** 2) / (n / 2)
    return d


def splat(n, seed):
    rng = np.random.default_rng(seed)
    cov = np.zeros((n, n), np.float32)
    c = n / 2
    R = n * rng.uniform(0.16, 0.24)
    # main blot with lobes
    for k in range(18):
        a = rng.random() * np.pi * 2
        r = R * rng.uniform(0.2, 0.7)
        blob(cov, c + np.cos(a) * r, c + np.sin(a) * r, R * rng.uniform(0.3, 0.6), 1.0, 3.0)
    # rays of droplets
    for k in range(rng.integers(8, 16)):
        a = rng.random() * np.pi * 2
        L = rng.uniform(R * 1.0, n * 0.48)
        for j in range(int(L / 6)):
            t = j * 6 / L
            rr = R * 0.9 + (L - R * 0.9) * t
            if rr > n * 0.47:
                break
            blob(cov, c + np.cos(a) * rr + rng.normal(0, 3), c + np.sin(a) * rr + rng.normal(0, 3), max(1.0, 7 * (1 - t) * rng.uniform(0.3, 1.0)), 1.0, 1.0)
    # loose droplets
    for k in range(120):
        a = rng.random() * np.pi * 2
        rr = abs(rng.normal(R * 1.4, n * 0.12))
        if rr > n * 0.47:
            continue
        blob(cov, c + np.cos(a) * rr, c + np.sin(a) * rr, rng.uniform(0.8, 3.5), 1.0, 0.8)
    v = pnoise(n, 12, seed + 1, 3)
    rgb = np.dstack([0.19 + 0.08 * v, 0.035 + 0.015 * v, 0.028 + 0.01 * v]) * (0.75 + 0.25 * wrap_blur(cov, 6))[..., None]
    return rgb, np.clip(cov * (0.85 + 0.15 * v), 0, 1)


def smear(n, seed):
    rng = np.random.default_rng(seed)
    Y, X = np.mgrid[:n, :n].astype(np.float32)
    cx = n / 2 + np.sin(Y / n * np.pi * rng.uniform(0.6, 1.4) + rng.random()) * n * 0.06
    w = n * (0.13 + 0.03 * np.sin(Y / n * 5 + rng.random() * 6))
    d = np.abs(X - cx) / w
    lines = ndimage.zoom(rng.random((4, 48)).astype(np.float32), (n / 4, n / 48), order=3, mode="grid-wrap", grid_mode=True)
    along = smooth(Y, n * 0.03, n * 0.15) * (1 - smooth(Y, n * 0.7, n * 0.97))
    heavy = 0.45 + 0.55 * (1 - Y / n)
    cov = np.clip(1 - d, 0, 1) ** 0.4 * (0.35 + 0.65 * smooth(lines, 0.2, 0.75)) * along * heavy
    v = pnoise(n, 10, seed + 1, 3)
    rgb = np.dstack([0.19 + 0.07 * v, 0.035 + 0.015 * v, 0.03 + 0.01 * v])
    return rgb, np.clip(cov * 1.2, 0, 1)


def drag(n, seed):
    rng = np.random.default_rng(seed)
    Y, X = np.mgrid[:n, :n].astype(np.float32)
    cov = np.zeros((n, n), np.float32)
    # two broad drag tracks (a body pulled along), streaky
    for off in (-0.13, 0.13):
        cx = n * (0.5 + off) + np.sin(Y / n * 3 + off * 9) * n * 0.03
        d = np.abs(X - cx) / (n * 0.09)
        lines = ndimage.zoom(rng.random((3, 64)).astype(np.float32), (n / 3, n / 64), order=3, mode="grid-wrap", grid_mode=True)
        cov = np.maximum(cov, np.clip(1 - d, 0, 1) ** 0.5 * smooth(lines, 0.3, 0.7))
    fade = smooth(Y, 0, n * 0.1) * (1 - smooth(Y, n * 0.9, n))
    cov *= fade * (0.6 + 0.4 * (1 - Y / n))
    v = pnoise(n, 10, seed + 1, 3)
    rgb = np.dstack([0.19 + 0.07 * v, 0.035 + 0.015 * v, 0.03 + 0.01 * v])
    return rgb, np.clip(cov, 0, 1)


def prints(n, seed):
    rng = np.random.default_rng(seed)
    cov = np.zeros((n, n), np.float32)
    y = n * 0.9
    side = 1
    k = 0
    while y > n * 0.06:
        x = n / 2 + side * n * 0.07 + rng.normal(0, 3)
        fade = 1.0 - 0.75 * (n * 0.9 - y) / (n * 0.84)
        # a boot: sole and heel with tread bars
        sole = np.zeros_like(cov)
        for j in range(7):
            blob(sole, x + rng.normal(0, 1), y - 30 + j * 5, 14 - abs(j - 3) * 1.0, 1.0, 1.5)
        for j in range(3):
            blob(sole, x, y + 18 + j * 5, 11, 1.0, 1.5)
        tread = (np.sin(np.arange(n) * 1.1)[:, None] > -0.2).astype(np.float32)
        cov = np.maximum(cov, sole * tread * fade * rng.uniform(0.7, 1.0))
        y -= n * 0.13
        side = -side
        k += 1
    v = pnoise(n, 10, seed + 1, 3)
    rgb = np.dstack([0.19 + 0.07 * v, 0.035 + 0.015 * v, 0.025 + 0.01 * v])
    return rgb, np.clip(cov, 0, 1)


def frost_decal(n, seed):
    d = decal_mask_radial(n)
    f = pnoise(n, 10, seed, 5)
    c = pnoise(n, 80, seed + 1, 2)
    cov = smooth(f * 0.8 + (1 - d) * 0.8 - 0.55, 0, 0.4) * (1 - smooth(d, 0.8, 0.98))
    rgb = np.dstack([0.85 + 0.12 * c, 0.9 + 0.08 * c, 0.97 + 0.03 * c])
    return rgb, np.clip(cov * (0.7 + 0.3 * c), 0, 1)


def strands(n, seed, count, col_a, col_b, length, width, extra_dung=0):
    rng = np.random.default_rng(seed)
    cov = np.zeros((n, n), np.float32)
    colmap = np.zeros((n, n, 3), np.float32)
    dmask = decal_mask_radial(n)
    for i in range(count):
        r = abs(rng.normal(0, 0.33)) * n / 2
        a = rng.random() * np.pi * 2
        x, y = n / 2 + np.cos(a) * r, n / 2 + np.sin(a) * r
        ang = rng.random() * np.pi
        L = rng.uniform(length * 0.5, length)
        col = np.array(col_a) * (1 - (t := rng.random())) + np.array(col_b) * t
        m = np.zeros_like(cov)
        for k in range(int(L)):
            blob(m, x + np.cos(ang) * (k - L / 2), y + np.sin(ang) * (k - L / 2), width, 1.0, 0.6)
        colmap = colmap * (1 - m[..., None]) + col * m[..., None]
        cov = np.maximum(cov, m)
    for i in range(extra_dung):
        r = abs(rng.normal(0, 0.25)) * n / 2
        a = rng.random() * np.pi * 2
        m = np.zeros_like(cov)
        cx, cy = n / 2 + np.cos(a) * r, n / 2 + np.sin(a) * r
        for j in range(6):
            blob(m, cx + rng.normal(0, 8), cy + rng.normal(0, 8), rng.uniform(5, 14), 1.0, 3.0)
        colmap = colmap * (1 - m[..., None]) + np.array([0.13, 0.1, 0.05]) * m[..., None]
        cov = np.maximum(cov, m * 0.9)
    cov *= 1 - smooth(dmask, 0.85, 0.99)
    return colmap, np.clip(cov, 0, 1)


# ------------------------------------------------------------------ main

def main():
    # floor tiles: 1024 px = 0.8 m, 4 x 4 tiles of 20 cm
    rgb, h = tiles(1024, 4, 101, (0.84, 0.83, 0.78), (0.20, 0.17, 0.13), 14, 0.9, 7, 1, 5, 4, 0.0)
    save("sl_tile_floor", rgb, h)
    # wall tiles: 1024 px = 0.9 m, 6 x 6 of 15 cm
    rgb, h = tiles(1024, 6, 202, (0.87, 0.86, 0.79), (0.32, 0.29, 0.24), 9, 0.65, 6, 0, 3, 3, 1.0)   # (integrator: whiter glaze; the stains do the ageing)
    # grime runs down the wall tiles
    rng = np.random.default_rng(203)
    runs = ndimage.zoom(rng.random((4, 40)).astype(np.float32), (256, 1024 / 40), order=3, mode="grid-wrap", grid_mode=True)
    rgb *= (1 - smooth(runs, 0.6, 0.95) * 0.3)[..., None]
    save("sl_tile_wall", rgb, h)
    rgb, h = tiles(512, 3, 303, (0.26, 0.32, 0.29), (0.12, 0.12, 0.10), 6, 0.6, 3, 0, 2, 1, 0.5)
    save("sl_tile_wall_dark", rgb, h)
    srgb, sh = sheet(1024, 404)
    save("sl_sheet", srgb, sh)
    # blood: dense at the bottom row (the floor, y 0), gone above the band (rows < 200: y > 1.6 m)
    # (integrator: denser and redder, so the band reads in the dim halls: two spray passes,
    # a brown wash of old dried blood over the bottom 0.5 m, a rust-red dried colour)
    Yr = np.arange(1024, dtype=np.float32)
    dens = lambda Y: smooth(Y.astype(np.float32), 120, 700) ** 0.45
    cov = np.maximum(blood_spray(1024, 505, dens), blood_spray(1024, 515, dens) * 0.85)
    wash = smooth(Yr, 700, 1010)[:, None] * (0.35 + 0.35 * pnoise(1024, 6, 517, 4))
    cov = np.maximum(cov, wash)
    cov *= smooth(Yr, 105, 260)[:, None]
    brgb, bh = apply_blood(srgb.copy(), sh.copy(), cov, 506, col=(0.27, 0.055, 0.035))
    save("sl_sheet_blood", brgb, bh)
    rgb, h = frost_panel(1024, 606)
    save("sl_frost_panel", rgb, h)
    rgb, h = pit_wall(1024, 707)
    save("sl_pit_wall", rgb, h)
    rgb, a = grating(512, 808)
    save("sl_grating", rgb, a)
    for i in range(4):
        rgb, a = splat(512, 900 + i)
        save("sl_splat_%d" % i, rgb, a)
    for i in range(2):
        rgb, a = smear(512, 920 + i)
        save("sl_smear_%d" % i, rgb, a)
    rgb, a = drag(512, 930)
    save("sl_drag", rgb, a)
    rgb, a = prints(512, 940)
    save("sl_prints", rgb, a)
    for i in range(2):
        rgb, a = frost_decal(512, 950 + i)
        save("sl_frost_%d" % i, rgb, a)
    rgb, a = strands(512, 960, 900, (0.62, 0.52, 0.28), (0.36, 0.28, 0.14), 40, 1.1, extra_dung=10)
    save("sl_straw", rgb, a)
    rgb, a = strands(512, 970, 1400, (0.18, 0.15, 0.12), (0.45, 0.38, 0.3), 14, 0.6)
    save("sl_bristle", rgb, a)


if __name__ == "__main__":
    main()
