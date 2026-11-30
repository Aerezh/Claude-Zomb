#!/usr/bin/env python3
"""
The players' smooth skin: the texture set the survivor's body is drawn with
(zmesh material "live": the third-person body, its hands, the face in the
balaclava's openings, the customise preview), made from the baked body atlas
(bake.py ... live -> live_albedo.png, live_normal.png) and the first-person
hands' own skin (hand_texture.py -> hands_albedo.png, hands_normal.png).

The bake's normal map carries pores and grain at about texel size, which at
normal_depth 1.7 read as fuzz on the skin. Here:

  1. each UV island of the body's skin is smoothed on its own (so nothing bleeds
     across a seam): the normals are blurred to their large forms (sigma 6 px at
     2048) and renormalised, and the albedo is softened just enough to lose its
     speckle (sigma 1.2 px), keeping the warm and cool blotches, ruddy cheeks,
     brows and grime;
  2. the hands and forearms (the triangles survivor_hands.json lists, whose body
     UVs it keeps next to their uv_hand) get the first-person hands' painted skin,
     carried over triangle by triangle: the albedo, and the normals turned from
     the hand texture's tangent frame into the body atlas's, so the third-person
     hands show the same smooth skin, knuckles, creases and nails as your own;
  3. the borders are padded outward for the mipmaps.

    python3 tools/zbuild/live_texture.py
-> assets/zombies/player_albedo.png, player_normal.png (zmesh material "live")

Needs survivor.zmesh, live_*.png, survivor_hands.json (with uv_hand) and
hands_*.png in place: run after hand_texture.py. It reads only those, so it can
be rerun any time and gives the same result.
"""
import json
import os
import struct

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ZOMB = os.path.join(HERE, "..", "..", "assets", "zombies")
SIG_N = 6.0          # normal blur (px at 2048): only the large forms stay
SIG_A = 1.2          # albedo blur: the speckle goes, the blotches stay
SS = 2               # supersampling for the hands' transfer


def srgb_to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin_to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def read_zmesh(path):
    b = open(path, "rb").read()
    assert b[:4] == b"ZMSH"
    nv, c0 = struct.unpack("<2I", b[4:12])
    o = 24
    P = np.frombuffer(b, np.float32, nv * 3, o).reshape(-1, 3).astype(np.float64)
    o += nv * 24
    UV = np.frombuffer(b, np.float32, nv * 2, o).reshape(-1, 2).astype(np.float64)
    o += nv * 8 + nv * 32
    T = np.frombuffer(b, np.int32, c0, o).reshape(-1, 3)
    return P, UV, T                       # (surface 0 is the skin)


def islands(T, nv):
    par = np.arange(nv)

    def find(a):
        while par[a] != a:
            par[a] = par[par[a]]
            a = par[a]
        return a
    for a, b, c in T:
        for x, y in ((a, b), (b, c)):
            rx, ry = find(x), find(y)
            if rx != ry:
                par[rx] = ry
    root = np.array([find(t[0]) for t in T])
    _, lab = np.unique(root, return_inverse=True)
    return lab


def raster(uvs, res, fn):
    """For each triangle (uv in 0..1, v down the image), call fn(i, ys, xs, bary)
    for the texel centres it covers."""
    for i, tri in enumerate(uvs):
        p = tri * res - 0.5
        x0, y0 = np.floor(p.min(0)).astype(int)
        x1, y1 = np.ceil(p.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, res - 1), min(y1, res - 1)
        if x1 < x0 or y1 < y0:
            continue
        ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        ys, xs = ys.ravel(), xs.ravel()
        a, b, c = p
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-12:
            continue
        w0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / den
        w1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / den
        w2 = 1 - w0 - w1
        k = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if k.any():
            fn(i, ys[k], xs[k], np.stack([w0[k], w1[k], w2[k]], 1))


def frame(P, UV):
    """Godot's (mikktspace) tangent frame of one triangle: unit T along +u, B the
    side of +v, N the face normal."""
    e1, e2 = P[1] - P[0], P[2] - P[0]
    d1, d2 = UV[1] - UV[0], UV[2] - UV[0]
    n = np.cross(e1, e2)
    n /= max(np.linalg.norm(n), 1e-12)
    r = d1[0] * d2[1] - d2[0] * d1[1]
    if abs(r) < 1e-14:
        return None
    t = (e1 * d2[1] - e2 * d1[1]) / r
    bv = (e2 * d1[0] - e1 * d2[0]) / r
    t = t - n * (n @ t)
    t /= max(np.linalg.norm(t), 1e-12)
    b = np.cross(n, t)
    if b @ bv < 0:
        b = -b
    return np.stack([t, b, n])


def bilinear(img, u, v):
    H, W = img.shape[:2]
    x = np.clip(u * W - 0.5, 0, W - 1.001)
    y = np.clip(v * H - 0.5, 0, H - 1.001)
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    return (img[y0, x0] * (1 - fx) * (1 - fy) + img[y0, x0 + 1] * fx * (1 - fy)
            + img[y0 + 1, x0] * (1 - fx) * fy + img[y0 + 1, x0 + 1] * fx * fy)


def main():
    alb = srgb_to_lin(np.asarray(Image.open(os.path.join(ZOMB, "live_albedo.png")).convert("RGB")).astype(np.float64) / 255.0)
    nrm = np.asarray(Image.open(os.path.join(ZOMB, "live_normal.png")).convert("RGB")).astype(np.float64) / 255.0 * 2 - 1
    RES = alb.shape[0]
    P, UV, T = read_zmesh(os.path.join(ZOMB, "survivor.zmesh"))

    # ---- 1. the islands, smoothed each on its own
    lab = islands(T, len(P))
    isl = -np.ones((RES, RES), np.int32)

    def put(i, ys, xs, bary):
        isl[ys, xs] = lab[i]
    raster(UV[T], RES, put)
    inside = isl >= 0
    print("islands %d, skin texels %d (%.0f%%)" % (lab.max() + 1, inside.sum(), inside.mean() * 100))
    out_a = alb.copy()
    out_n = nrm.copy()
    for k in range(lab.max() + 1):
        m = isl == k
        if not m.any():
            continue
        ys, xs = np.where(m)
        pad = int(SIG_N * 3) + 2
        y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, RES)
        x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, RES)
        mc = m[y0:y1, x0:x1].astype(np.float64)
        for src, dst, s in ((alb, out_a, SIG_A), (nrm, out_n, SIG_N)):
            c = src[y0:y1, x0:x1]
            w = ndimage.gaussian_filter(mc, s)
            bl = np.stack([ndimage.gaussian_filter(c[..., j] * mc, s) for j in range(3)], -1) / np.maximum(w, 1e-6)[..., None]
            sub = dst[y0:y1, x0:x1]
            sub[mc > 0] = bl[mc > 0]
    out_n /= np.maximum(np.linalg.norm(out_n, axis=-1, keepdims=True), 1e-9)

    # ---- 2. the hands and forearms: the first-person hands' painted skin
    d = json.load(open(os.path.join(ZOMB, "survivor_hands.json")))
    h_alb = srgb_to_lin(np.asarray(Image.open(os.path.join(ZOMB, "hands_albedo.png")).convert("RGB")).astype(np.float64) / 255.0)
    h_nrm = np.asarray(Image.open(os.path.join(ZOMB, "hands_normal.png")).convert("RGB")).astype(np.float64) / 255.0 * 2 - 1
    # (the hand texture is finer than the body atlas: prefilter it to the body's scale)
    for img in (h_alb, h_nrm):
        for j in range(3):
            img[..., j] = ndimage.gaussian_filter(img[..., j], 0.8)
    R2 = RES * SS
    acc_a = np.zeros((R2, R2, 3))
    acc_n = np.zeros((R2, R2, 3))
    hit = np.zeros((R2, R2))
    for sd in ("l", "r"):
        r = d[sd]
        assert "uv_hand" in r, "survivor_hands.json has no uv_hand: run hand_texture.py first"
        hp = np.array(r["pos"]).reshape(-1, 3)
        bu = np.array(r["uv"]).reshape(-1, 2)
        hu = np.array(r["uv_hand"]).reshape(-1, 2)
        ht = np.array(r["tris"]).reshape(-1, 3)
        # rotation from the hand texture's tangent frame into the body atlas's, per triangle
        M = np.zeros((len(ht), 3, 3))
        ok = np.zeros(len(ht), bool)
        for i, t in enumerate(ht):
            fh, fb = frame(hp[t], hu[t]), frame(hp[t], bu[t])
            if fh is not None and fb is not None:
                M[i] = fb @ fh.T          # tangent(hand) -> object -> tangent(body)
                ok[i] = True

        def put2(i, ys, xs, bary):
            if not ok[i]:
                return
            q = bary @ hu[ht[i]]
            acc_a[ys, xs] += bilinear(h_alb, q[:, 0], q[:, 1])
            acc_n[ys, xs] += bilinear(h_nrm, q[:, 0], q[:, 1]) @ M[i].T
            hit[ys, xs] += 1
        raster(bu[ht], R2, put2)
    acc_a /= np.maximum(hit, 1)[..., None]
    acc_n /= np.maximum(hit, 1)[..., None]
    # down to the atlas: a box over each texel's samples
    cnt = (hit > 0).reshape(RES, SS, RES, SS).sum((1, 3)).astype(np.float64)
    ha = (acc_a * (hit > 0)[..., None]).reshape(RES, SS, RES, SS, 3).sum((1, 3)) / np.maximum(cnt, 1)[..., None]
    hn = (acc_n * (hit > 0)[..., None]).reshape(RES, SS, RES, SS, 3).sum((1, 3)) / np.maximum(cnt, 1)[..., None]
    hn /= np.maximum(np.linalg.norm(hn, axis=-1, keepdims=True), 1e-9)
    hand = (cnt > 0) & inside
    # a soft edge where the forearm meets the arm (under the sleeve)
    wgt = np.clip(ndimage.gaussian_filter(hand.astype(np.float64), 1.5) * 2 - 0.5, 0, 1) * hand
    out_a = out_a * (1 - wgt[..., None]) + ha * wgt[..., None]
    out_n = out_n * (1 - wgt[..., None]) + hn * wgt[..., None]
    out_n /= np.maximum(np.linalg.norm(out_n, axis=-1, keepdims=True), 1e-9)
    print("hands: %d texels (%.1f%% of the atlas)" % (hand.sum(), hand.mean() * 100))

    # ---- 3. pad outward from the islands, for the mipmaps
    _, (iy, ix) = ndimage.distance_transform_edt(~inside, return_indices=True)
    out_a = out_a[iy, ix]
    out_n = out_n[iy, ix]
    out_n[..., 2] = np.maximum(out_n[..., 2], 0.05)
    out_n /= np.linalg.norm(out_n, axis=-1, keepdims=True)

    Image.fromarray((lin_to_srgb(out_a) * 255 + 0.5).astype(np.uint8)).save(os.path.join(ZOMB, "player_albedo.png"))
    Image.fromarray((np.clip(out_n * 0.5 + 0.5, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(ZOMB, "player_normal.png"))
    print("wrote player_albedo.png, player_normal.png")


main()
