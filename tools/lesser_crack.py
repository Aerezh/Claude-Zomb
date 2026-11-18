#!/usr/bin/env python3
"""LESSER: the green star-crack a lesser zombie claws out of (scripts/lich_rise_fx.gd).
Writes assets/lesser/crack_albedo.png (dark split earth and a scorched halo, alpha = coverage)
and assets/lesser/crack_emission.png (the grave-fire glowing in the cracks, hottest at the
heart). 128 px: the decal is at most 1.4 m across. Run from the project root, then import."""
import numpy as np
from PIL import Image

N = 128
GREEN = np.array([0.35, 1.0, 0.35])
CORE = np.array([0.78, 1.0, 0.5])
DARK = np.array([0.02, 0.25, 0.06])
rng = np.random.default_rng(4127)
c = np.array([N / 2, N / 2])

lines = []                       # (points, width scale)
arms = 9
for i in range(arms):
    a = 2 * np.pi * i / arms + rng.uniform(-0.25, 0.25)
    L = rng.uniform(0.62, 0.95) * N * 0.5
    p = c.copy()
    pts = [p.copy()]
    steps = 9
    for k in range(steps):
        a += rng.uniform(-0.45, 0.45)
        p = p + np.array([np.cos(a), np.sin(a)]) * L / steps
        pts.append(p.copy())
        if 2 <= k <= 5 and rng.random() < 0.28:
            fa = a + (0.7 if rng.random() < 0.5 else -0.7)
            fp = p.copy()
            fpts = [fp.copy()]
            for _ in range(4):
                fa += rng.uniform(-0.4, 0.4)
                fp = fp + np.array([np.cos(fa), np.sin(fa)]) * L / steps * 0.8
                fpts.append(fp.copy())
            lines.append((fpts, 0.55))
    lines.append((pts, 1.0))

yy, xx = np.mgrid[0:N, 0:N].astype(float) + 0.5
d = np.hypot(xx - c[0], yy - c[1]) / (N * 0.5)
h = np.clip(1 - d, 0, 1)
alpha = 0.45 * h * h
em = DARK[None, None, :] * (h ** 3)[..., None] * np.array([1, 1.6, 1])

gap = np.zeros((N, N))
glow = np.zeros((N, N, 3))
for pts, w0 in lines:
    total = len(pts) - 1
    for i in range(total):
        a, b = pts[i], pts[i + 1]
        segs = int(np.ceil(np.linalg.norm(b - a)))
        for s in range(segs + 1):
            f = s / max(segs, 1)
            q = a + (b - a) * f
            along = (i + f) / total
            w = 1.7 * (1 - along * 0.7) * w0
            dd = np.hypot(xx - q[0], yy - q[1])
            gap = np.maximum(gap, np.clip(1 - dd / max(w, 0.5), 0, 1))
            g = np.clip(1 - dd / (w * 2.2), 0, 1)
            core = np.clip(1 - dd / max(w * 0.7, 0.5), 0, 1)
            heat = 1 - along * 0.55
            col = GREEN * (g * g * 0.6 * heat)[..., None] + CORE * (core * heat)[..., None]
            glow = np.maximum(glow, col)

alpha = np.maximum(alpha, gap)
rgb = np.where(gap[..., None] > 0, np.array([0.02, 0.016, 0.012]), np.array([0.03, 0.025, 0.02]))
alb = np.dstack([rgb, alpha])
em = np.maximum(em, glow)
Image.fromarray((np.clip(alb, 0, 1) * 255).astype(np.uint8), "RGBA").save("assets/lesser/crack_albedo.png")
Image.fromarray((np.clip(em, 0, 1) * 255).astype(np.uint8), "RGB").save("assets/lesser/crack_emission.png")
print("wrote assets/lesser/crack_albedo.png, crack_emission.png")
