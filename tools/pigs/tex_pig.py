"""Textures for the pig carcasses (shaders/pig.gdshader).

    python3 -B tools/pigs/tex_pig.py      -> assets/textures/slaughter/pig_detail.png, pig_rot_ramp.png

pig_detail.png (512, tiling, sampled triplanar in the carcass's own space):
  R  hide: soft pores, fine creases and a few painted bristles (0.5 = flat)
  G  meat: muscle fibre bands (raw flesh, flayed patches, cut faces)
  B  marbling: the branching dark veins of a rotting hide (0 none .. 1 vein)
  A  blotches: low-frequency mottling (coat spots, skin slip, rot patches)
pig_rot_ramp.png (256 x 1): the hide's colour against rot 0..1: pink, livid,
  grey-green, green-black, purple-black, dried leather.
Painted and soft (PS2), no photographic noise. Deterministic.
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "textures", "slaughter")
N = 512
rng = np.random.default_rng(1913)


def tnoise(n, cells, seed):
    """tileable smooth value noise, n x n, `cells` lattice cells across"""
    r = np.random.default_rng(seed)
    g = r.random((cells, cells))
    x = np.arange(n) * cells / n
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    i0, i1 = i % cells, (i + 1) % cells
    a = g[np.ix_(i0, i0)] * (1 - f)[None, :] + g[np.ix_(i0, i1)] * f[None, :]
    b = g[np.ix_(i1, i0)] * (1 - f)[None, :] + g[np.ix_(i1, i1)] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def fbm(n, base, octs, seed, gain=0.5):
    s, a, t = 0, 1.0, 0
    for o in range(octs):
        s = s + a * tnoise(n, base * 2 ** o, seed + o * 17)
        t += a
        a *= gain
    return s / t


def warp(img, ax, ay):
    n = img.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    xs = (x + ax).astype(int) % n
    ys = (y + ay).astype(int) % n
    return img[ys, xs]


def hide():
    h = 0.5 + (fbm(N, 8, 3, 3) - 0.5) * 0.35
    # pores: small soft dimples on a jittered grid
    pores = np.zeros((N, N))
    k = 22
    for j in range(k):
        for i in range(k):
            cx = (i + rng.random()) * N / k
            cy = (j + rng.random()) * N / k
            pores[int(cy) % N, int(cx) % N] = 1
    from scipy.ndimage import gaussian_filter
    pores = gaussian_filter(pores, 1.6, mode="wrap")
    h -= pores / pores.max() * 0.22
    # creases: stretched ridged noise
    c = np.abs(fbm(N, 4, 3, 9) - 0.5)
    cr = np.clip(1 - c * 18, 0, 1)
    h -= gaussian_filter(cr, 0.8, mode="wrap") * 0.12
    # a few sparse pale bristles: short strokes
    b = np.zeros((N, N))
    for _ in range(260):
        x0, y0 = rng.random(2) * N
        a = rng.uniform(-0.5, 0.5) + np.pi * 0.5
        for t in np.linspace(0, rng.uniform(5, 10), 12):
            b[int(y0 + np.sin(a) * t) % N, int(x0 + np.cos(a) * t) % N] = 1
    h += gaussian_filter(b, 0.5, mode="wrap") * 0.5
    return np.clip(h, 0, 1)


def meat():
    from scipy.ndimage import gaussian_filter
    y, x = np.mgrid[0:N, 0:N] / N
    w = fbm(N, 4, 2, 21) * 3.0
    f = 0.5 + 0.5 * np.sin((y * 18 + w) * 2 * np.pi)
    f = f * 0.6 + fbm(N, 16, 2, 23) * 0.4
    # thin pale fascia lines between the bundles
    fl = np.clip(1 - np.abs(np.sin((y * 6 + w * 0.6) * 2 * np.pi)) * 14, 0, 1)
    return np.clip(f * 0.8 + gaussian_filter(fl, 0.7, mode="wrap") * 0.35, 0, 1)


def veins():
    from scipy.ndimage import gaussian_filter
    v = np.zeros((N, N))
    a = 1.0
    for o, base in enumerate((2, 4)):          # (sparse and large: no small repeating glyphs)
        n = fbm(N, base, 2, 40 + o)
        ax = (fbm(N, base, 1, 50 + o) - 0.5) * N / base * 0.8
        ay = (fbm(N, base, 1, 60 + o) - 0.5) * N / base * 0.8
        n = warp(n, ax, ay)
        r = np.clip(1 - np.abs(n - 0.5) * (34 + o * 12), 0, 1)
        v = np.maximum(v, r * a)
        a *= 0.7
    return np.clip(gaussian_filter(v, 0.7, mode="wrap") * 1.2, 0, 1)


def ramp():
    # rot 0 .. 1 (stages: fresh <0.15, early <0.35, bloated <0.55, discoloured <0.75, decaying <0.9, skeletal)
    keys = [
        (0.00, (238, 196, 184)),     # pink
        (0.12, (228, 182, 176)),
        (0.25, (200, 160, 165)),     # livid, lilac grey
        (0.38, (188, 156, 146)),     # greying pink (the green comes in blotches: the shader)
        (0.50, (166, 138, 124)),     # bloated: mauve-tan, still a pig's hide
        (0.62, (128, 102, 90)),      # discoloured brown-mauve
        (0.72, (100, 70, 76)),       # purple-brown blotching
        (0.84, (58, 40, 42)),        # dark decaying
        (0.93, (50, 38, 30)),        # dried leather
        (1.00, (44, 34, 28)),
    ]
    xs = np.linspace(0, 1, 256)
    col = np.zeros((256, 3))
    for c in range(3):
        col[:, c] = np.interp(xs, [k[0] for k in keys], [k[1][c] for k in keys])
    return col.astype(np.uint8)


def main():
    os.makedirs(OUT, exist_ok=True)
    rgba = np.stack([hide(), meat(), veins(), fbm(N, 3, 3, 77)], -1)
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "pig_detail.png"))
    Image.fromarray(ramp()[None, :, :], "RGB").save(os.path.join(OUT, "pig_rot_ramp.png"))
    print("wrote pig_detail.png, pig_rot_ramp.png")


if __name__ == "__main__":
    main()
