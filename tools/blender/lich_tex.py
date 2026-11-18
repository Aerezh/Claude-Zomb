"""
The Lich's tiling textures, painted in numpy (all seamless: built from periodic FFT noise):
    lich_robe.png    1024  burial linen: a coarse weave, slubs, tea-coloured stains, mould, grave dirt
    lich_robe_n.png  1024  its normal map (weave, slubs, creases, worn holes)
    lich_cord.png     256  twisted hemp cord (u along the cord, v round it)
    lich_fire.png     512  a 4x4 flipbook of flame tongues (white on black, alpha = intensity)
    lich_noise.png    256  three noise octaves (r, g, b) for the fire shader
The bone atlas (lich_bone.png) is painted by lich.py from the bones' distance fields.
"""
import math
import numpy as np
from PIL import Image


def fnoise(S, f0, f1, seed, aniso=(1.0, 1.0)):
    """Band-limited periodic noise (frequencies f0..f1 cycles per tile), 0..1."""
    rng = np.random.RandomState(seed)
    w = rng.normal(size=(S, S))
    F = np.fft.fft2(w)
    ky = np.fft.fftfreq(S) * S * aniso[1]
    kx = np.fft.fftfreq(S) * S * aniso[0]
    K = np.sqrt(kx[None, :] ** 2 + ky[:, None] ** 2)
    m = (K >= f0) & (K <= f1)
    amp = np.where(m, 1.0 / np.maximum(K, 1.0), 0.0)
    n = np.real(np.fft.ifft2(F * amp))
    n -= n.min()
    return n / max(n.max(), 1e-9)


def fbm2(S, base, octaves, seed, gain=0.55, aniso=(1.0, 1.0)):
    out = np.zeros((S, S))
    a = 1.0
    tot = 0.0
    for o in range(octaves):
        f = base * 2 ** o
        out += a * (fnoise(S, f * 0.7, f * 1.4, seed + o, aniso) - 0.5)
        tot += a
        a *= gain
    out = out / tot
    out -= out.min()
    return out / max(out.max(), 1e-9)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def to_png(path, rgb, a=None):
    rgb = np.clip(rgb, 0, 1)
    if a is None:
        im = Image.fromarray((rgb * 255 + 0.5).astype(np.uint8), "RGB")
    else:
        im = Image.fromarray((np.dstack([rgb, np.clip(a, 0, 1)]) * 255 + 0.5).astype(np.uint8), "RGBA")
    im.save(path)


def normal_from_height(h, strength):
    """Tangent-space normal map (OpenGL, +y up) from a periodic height field."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def robe(path_c, path_n, S=1024):
    y, x = np.mgrid[0:S, 0:S]
    # the weave: warp and weft threads every 4 px, over-under
    P = 4
    tu = (x % P) / P
    tv = (y % P) / P
    cell = ((x // P) + (y // P)) % 2
    thread_u = np.sin(tv * math.pi)        # a weft thread across
    thread_v = np.sin(tu * math.pi)        # a warp thread down
    weave = np.where(cell == 0, thread_u * 0.8 + 0.2 * thread_v, thread_v * 0.8 + 0.2 * thread_u)
    # slubs: thicker and thinner runs along the threads
    slub_u = fnoise(S, 1, 40, 11, aniso=(0.05, 1.0))
    slub_v = fnoise(S, 1, 40, 12, aniso=(1.0, 0.05))
    weave = weave * (0.75 + 0.5 * np.where(cell == 0, slub_u, slub_v))
    # creases and drapes (stretched along v: the cloth hangs)
    crease = fbm2(S, 3, 4, 21, aniso=(1.0, 0.35))
    # stains: faint tea-brown tide marks, small mould spots, grime
    st = fbm2(S, 4, 5, 31)
    stain = smooth(0.6, 0.7, st)
    tide = np.exp(-((st - 0.62) / 0.01) ** 2)
    mould_n = fbm2(S, 14, 3, 41)
    mould = smooth(0.7, 0.8, mould_n) * (0.5 + 0.5 * fnoise(S, 60, 160, 42))
    dirt = fbm2(S, 5, 5, 51)
    grain = fnoise(S, 80, 300, 61)
    hole_n = fbm2(S, 12, 3, 71)
    worn = smooth(0.76, 0.82, hole_n)
    hole = smooth(0.86, 0.88, hole_n)

    base = np.array([0.43, 0.405, 0.355])
    c = np.ones((S, S, 3)) * base
    c *= (0.88 + 0.2 * weave)[..., None]
    c *= (0.92 + 0.16 * grain)[..., None]
    c *= (0.9 + 0.2 * crease)[..., None]
    c = c * (1 - 0.18 * dirt[..., None] * np.array([1.0, 1.05, 1.15]))
    c = c * (1 - stain[..., None] * 0.14 * np.array([0.8, 0.95, 1.2]))
    c = c * (1 - tide[..., None] * 0.14)
    mould_c = np.array([0.3, 0.34, 0.25])
    c = c * (1 - mould[..., None] * 0.35) + mould_c * mould[..., None] * 0.35
    c = c * (1 - worn[..., None] * 0.2)
    c = c * (1 - hole[..., None] * 0.8)
    to_png(path_c, c)
    h = weave * 0.6 + crease * 6.0 + slub_u * 0.3 - hole * 2.0 - worn * 0.6
    to_png(path_n, normal_from_height(h, 1.2))


def cord(path, S=256):
    y, x = np.mgrid[0:S, 0:S]
    u = x / S          # along the cord (one tile = 0.06 m * ... see lich_cloth._tube)
    v = y / S          # round it
    ply = (v * 3 + u * 2.0) % 1.0
    groove = smooth(0.0, 0.18, ply) * smooth(1.0, 0.82, ply)
    fib = fnoise(S, 30, 120, 3, aniso=(0.3, 1.0))
    c = np.array([0.5, 0.42, 0.29]) * (0.45 + 0.55 * groove)[..., None] * (0.82 + 0.3 * fib)[..., None]
    grime = fbm2(S, 2, 4, 7)
    c = c * (1 - 0.35 * grime[..., None])
    to_png(path, c)


def fire(path, S=512, frames=4):
    """A 4x4 flipbook: ragged tongues of flame licking up, the shape boiling frame to frame."""
    F = S // frames
    out = np.zeros((S, S))
    yy, xx = np.mgrid[0:F, 0:F]
    X = (xx + 0.5) / F * 2 - 1           # -1..1
    Y = 1.0 - (yy + 0.5) / F             # 0 bottom .. 1 top
    n1 = fnoise(F, 2, 5, 5)
    n2 = fnoise(F, 4, 12, 6)
    n3 = fnoise(F, 8, 24, 8)
    for k in range(frames * frames):
        ph = k / (frames * frames) * 2 * math.pi
        sh = int(k * F / (frames * frames))
        a = np.roll(n1, sh * 2, axis=0)
        b = np.roll(n2, sh * 4, axis=0)
        c = np.roll(n3, sh * 6, axis=0)
        sway = (0.3 * (a - 0.5) + 0.12 * np.sin(Y * 5.0 + ph)) * Y * 1.4
        width = 0.75 * (1.0 - Y) ** 0.55 * (0.7 + 0.6 * b)
        d = np.abs(X - sway)
        body = smooth(width, width * 0.15, d)
        # the base fades in (no hard bottom), tongues tear off toward the top
        body *= smooth(0.0, 0.3, Y)
        body *= np.clip(1.35 - (b * 0.9 + c * 0.6) * (0.4 + Y * 1.3), 0, 1)
        body *= 0.75 + 0.5 * c
        core = smooth(width * 0.6, 0.0, d) * smooth(0.05, 0.3, Y) * smooth(0.7, 0.25, Y)
        val = np.clip(body * 0.7 + core * 0.45, 0, 1)
        r, cc = divmod(k, frames)
        out[r * F:(r + 1) * F, cc * F:(cc + 1) * F] = val
    rgb = np.dstack([np.clip(out * 1.3, 0, 1) ** 0.8] * 3)
    to_png(path, rgb, out)


def noise_tex(path, S=256):
    r = fbm2(S, 2, 4, 101)
    g = fbm2(S, 4, 4, 102)
    b = fbm2(S, 8, 3, 103)
    to_png(path, np.dstack([r, g, b]))
