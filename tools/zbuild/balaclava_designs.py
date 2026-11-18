#!/usr/bin/env python3
"""
Painted designs for the players' balaclavas (the CUSTOMISE menu). The balaclava
has its own UVs, wrapped round the head in 4.2 cm knit tiles (mh_build.py's
build_balaclava), so a design is drawn in face coordinates - metres across the
face from its front centre, and height - around the real eye and mouth holes,
and stored as one texture covering the face with the UV rectangle it spans.
The shader lays it over the knit (the wool still shows through).

    python3 tools/zbuild/balaclava_designs.py
-> assets/zombies/bala_<design>.png and bala_designs.json (the UV rectangle, base colours)

Designs: skull (bone-white skull on black), demon (red pentagram, inverted
crosses and sigils on black), blood (blood running down from under the eye
holes), gold (the same, molten gold). "white" is a recolour only.
"""
import json
import math
import os
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ZOMB = os.path.join(HERE, "..", "..", "assets", "zombies")
TILE = 0.042
S0, S1 = -0.13, 0.13           # across the face (m, arc from the front centre)
Y0, Y1 = 1.50, 1.86            # height (m)
W, H = 520, 720                # 2 px per mm
SS = 3                         # drawn supersampled


def read_zmesh(path):
    b = open(path, "rb").read()
    assert b[:4] == b"ZMSH"
    nv = struct.unpack_from("<I", b, 4)[0]
    off = 4 + 4 + 12 + 4
    pos = np.frombuffer(b, "<f4", nv * 3, off).reshape(nv, 3)
    off += nv * 12 * 2
    uv = np.frombuffer(b, "<f4", nv * 2, off).reshape(nv, 2)
    return pos, uv


def main():
    meta = json.load(open(os.path.join(ZOMB, "survivor.json")))
    head_c = np.array(meta["pivots"]["head"]) + np.array([0, 0.06, 0.0])
    eyes = meta["eyes"]
    eye_y = (eyes[0][1] + eyes[1][1]) * 0.5
    eye_x = abs(eyes[0][0])
    lips_y = eye_y - 0.084
    pos, uv = read_zmesh(os.path.join(ZOMB, "survivor_balaclava.zmesh"))
    # recover the wrap (U = (angle / 2pi + 0.5) * ntile) from the mesh itself
    ang = np.arctan2(pos[:, 0] - head_c[0], -(pos[:, 2] - head_c[2]))
    front = np.abs(ang) < 1.0
    ntile = float(np.median(uv[front, 0] / (ang[front] / (2 * np.pi) + 0.5)))
    R = float(np.median(np.hypot(pos[:, 0] - head_c[0], pos[:, 2] - head_c[2])))
    # the UV rectangle the design texture covers
    u0 = ntile * 0.5 + (S0 / R) / (2 * np.pi) * ntile
    du = ((S1 - S0) / R) / (2 * np.pi) * ntile
    v0 = -(Y1 - head_c[1]) / TILE
    dv = (Y1 - Y0) / TILE
    print("ntile %.3f R %.4f rect %.3f %.3f %.3f %.3f" % (ntile, R, u0, v0, du, dv))
    # hole positions in face coordinates (arc length round the head)
    ex = R * math.asin(min(eye_x / R, 1.0))
    holes = {"eye_l": (-ex, eye_y + 0.002, 0.024, 0.017), "eye_r": (ex, eye_y + 0.002, 0.024, 0.017), "mouth": (0.0, lips_y, 0.017, 0.017)}

    def P(s, y):
        return ((s - S0) / (S1 - S0) * W * SS, (Y1 - y) / (Y1 - Y0) * H * SS)

    def L(m):
        return m / (S1 - S0) * W * SS

    def canvas():
        return Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))

    def oval(d, c, rx, ry, fill):
        x, y = P(c[0], c[1])
        d.ellipse((x - L(rx), y - L(ry), x + L(rx), y + L(ry)), fill=fill)

    def finish(im, name, blur=0.6):
        im = im.resize((W, H), Image.LANCZOS)
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur))
        im.save(os.path.join(ZOMB, "bala_%s.png" % name))
        print("wrote bala_%s.png" % name)

    rng = np.random.default_rng(7)

    # ---- skull: bone white on black, the eye holes inside dark sockets
    im = canvas()
    d = ImageDraw.Draw(im)
    bone = (222, 216, 196, 255)
    blk = (0, 0, 0, 0)
    oval(d, (0, 1.745), 0.085, 0.085, bone)                       # cranium
    d.polygon([P(-0.07, 1.70), P(0.07, 1.70), P(0.055, 1.635), P(0.04, 1.6), P(-0.04, 1.6), P(-0.055, 1.635)], fill=bone)   # cheekbones, maxilla
    d.polygon([P(-0.05, 1.615), P(0.05, 1.615), P(0.042, 1.57), P(0.0, 1.548), P(-0.042, 1.57)], fill=bone)                  # the jaw
    for k in ("eye_l", "eye_r"):
        cx, cy, rx, ry = holes[k]
        oval(d, (cx, cy - 0.003), rx + 0.004, ry + 0.011, blk)    # sockets
    d.polygon([P(0, 1.672), P(-0.011, 1.655), P(-0.006, 1.65), P(0, 1.654), P(0.006, 1.65), P(0.011, 1.655)], fill=blk)  # nose cavity
    mx, my, mr, _ = holes["mouth"]
    for row, yy in ((0, my + mr + 0.006), (1, my - mr - 0.006)):    # teeth above and below the mouth
        for k in range(-4, 5):
            x = k * 0.0085
            d.rectangle([P(x - 0.0034, yy + 0.006), P(x + 0.0034, yy - 0.006)], fill=bone)
            d.line([P(x + 0.0042, yy + 0.006), P(x + 0.0042, yy - 0.006)], fill=(30, 30, 30, 255), width=int(L(0.0012)))
    d.rectangle([P(-0.045, my + mr), P(0.045, my - mr)], fill=blk)   # the gap the teeth bite on
    for _ in range(5):                                              # hairline cracks in the bone
        a = rng.uniform(0, math.tau)
        pts = [(rng.uniform(-0.05, 0.05), rng.uniform(1.74, 1.8))]
        for _ in range(4):
            pts.append((pts[-1][0] + math.cos(a) * 0.008 + rng.uniform(-0.004, 0.004), pts[-1][1] + math.sin(a) * 0.008))
        d.line([P(*p) for p in pts], fill=(70, 66, 60, 255), width=int(L(0.0009)))
    finish(im, "skull")

    # ---- demon: red pentagram in a ring on the brow, inverted crosses on the cheeks, sigils
    im = canvas()
    d = ImageDraw.Draw(im)
    red = (150, 14, 10, 255)
    lw = int(L(0.0022))
    c, r = (0.0, 1.785), 0.032
    x, y = P(*c)
    d.ellipse((x - L(r), y - L(r), x + L(r), y + L(r)), outline=red, width=lw)
    d.ellipse((x - L(r + 0.005), y - L(r + 0.005), x + L(r + 0.005), y + L(r + 0.005)), outline=red, width=int(lw * 0.6))
    star = [P(c[0] + r * math.sin(math.pi + k * 2 * math.tau / 5), c[1] - r * math.cos(math.pi + k * 2 * math.tau / 5)) for k in range(6)]
    d.line(star, fill=red, width=lw, joint="curve")
    for sx in (-1, 1):
        cx, cy = sx * 0.064, 1.655
        d.line([P(cx, cy + 0.02), P(cx, cy - 0.03)], fill=red, width=lw)          # inverted cross
        d.line([P(cx - 0.011, cy - 0.016), P(cx + 0.011, cy - 0.016)], fill=red, width=lw)
        # sigils: angular runes in a row over each eye
        bx = sx * 0.03
        for k in range(3):
            x0 = bx + sx * (k - 1) * 0.013
            pts = [(x0 - 0.004, 1.745), (x0 + 0.004, 1.738), (x0 - 0.003, 1.731), (x0 + 0.004, 1.725)]
            d.line([P(*p) for p in pts], fill=red, width=int(lw * 0.7))
        # horns of runes sweeping up from the brow
        d.line([P(sx * 0.05, 1.725), P(sx * 0.072, 1.76), P(sx * 0.068, 1.805), P(sx * 0.05, 1.83)], fill=red, width=int(lw * 0.8), joint="curve")
    oval(d, (0, 1.565), 0.018, 0.012, (0, 0, 0, 0))
    for k in range(7):                                                               # a ring of marks round the chin
        a = math.pi * (0.15 + 0.7 * k / 6)
        p = (math.cos(a) * 0.04, 1.6 - math.sin(a) * 0.035)
        d.line([P(p[0], p[1] + 0.004), P(p[0], p[1] - 0.004)], fill=red, width=int(lw * 0.6))
        d.line([P(p[0] - 0.003, p[1]), P(p[0] + 0.003, p[1])], fill=red, width=int(lw * 0.6))
    finish(im, "demon", blur=0.5)

    # ---- running liquid from under the eye holes (blood, gold)
    def streams(col, hi, seed):
        r2 = np.random.default_rng(seed)
        im = canvas()
        d = ImageDraw.Draw(im)
        for k in ("eye_l", "eye_r"):
            cx, cy, rx, ry = holes[k]
            # soaked along the lower lid
            for i in range(24):
                a = math.pi * (0.1 + 0.8 * i / 23)
                oval(d, (cx + math.cos(a) * rx * 0.95, cy - math.sin(a) * ry * 1.05), 0.0035, 0.003, col)
            for j in range(4):
                x = cx + rx * r2.uniform(-0.75, 0.75)
                y = cy - ry * math.sqrt(max(0.0, 1 - ((x - cx) / rx) ** 2)) - 0.001
                w = r2.uniform(0.0035, 0.006)
                length = r2.uniform(0.05, 0.13)
                ph = r2.uniform(0, math.tau)
                pts = []
                n = 60
                for i in range(n + 1):
                    t = i / n
                    pts.append((x + 0.004 * math.sin(ph + t * 7.0) * t + (cx * 0.12) * t, y - length * t))
                for i, p in enumerate(pts):
                    t = i / n
                    ww = w * (1.0 - 0.45 * t) * (1.0 + 0.25 * math.sin(t * 19 + ph))
                    oval(d, p, ww, ww * 1.2, col)
                end = pts[-1]
                oval(d, (end[0], end[1] - 0.002), w * 1.25, w * 1.6, col)          # the drop at the end
                hl = [P(p[0] - w * 0.3, p[1]) for p in pts[2:-4]]                  # a wet highlight down the middle
                d.line(hl, fill=hi, width=max(1, int(L(w * 0.35))), joint="curve")
        return im

    finish(streams((105, 6, 6, 245), (170, 30, 24, 255), 3), "blood", blur=0.7)
    finish(streams((196, 140, 26, 250), (255, 222, 120, 255), 5), "gold", blur=0.7)

    json.dump({"rect": [u0, v0, du, dv],
               "designs": {
                   "classic": {"base": None, "tex": None},
                   "white": {"base": [0.86, 0.86, 0.83], "tex": None},
                   "skull": {"base": [0.07, 0.07, 0.075], "tex": "bala_skull.png"},
                   "demon": {"base": [0.07, 0.065, 0.065], "tex": "bala_demon.png"},
                   "blood": {"base": None, "tex": "bala_blood.png", "gloss": 1.0},
                   "gold": {"base": None, "tex": "bala_gold.png", "gloss": 1.0, "metal": 1.0}}},
              open(os.path.join(ZOMB, "bala_designs.json"), "w"), indent=1)
    print("wrote bala_designs.json")


if __name__ == "__main__":
    main()
