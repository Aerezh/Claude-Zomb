#!/usr/bin/env python3
"""
Fabrics for the zombies' clothes. The clothes are shells lifted off the skin
and share its UV layout, so a fabric is a texture over the whole body atlas.
This paints a "position map" once (for every texel, the point on the body's
rest pose it lands on, and the surface normal there, from the walker OBJ that
mh_build.py writes), then evaluates each fabric as a function of where on the
body it is: plaid lines run straight across the chest and down the sleeves,
quilting channels circle the torso and the sleeves, a tie hangs down the
shirt front, laces cross the front of a boot. The baked cloth texture's folds
(cloth_albedo.png) are multiplied in on top.

Every zombie fabric is muted (nothing bright: the dead have been out in the
weather a long time) and worn the same way: dirt worked into the hems, knees,
cuffs and elbows, broad grime, sun-faded shoulders. Its alpha is a blood map:
not a colour but an ORDER, the amount of blood at which each texel is stained
(0 first .. 1 never): from the mouth down the chest and in drips, round the
cuffs and hands, the knees, and splatters. The skin shader stains every texel
whose order is below the zombie's own blood amount, so each one is bloodied
differently, from a few drips to soaked through.

Usage: python3 patterns.py <walker.obj> <walker.json> <cloth_albedo.png> <out_dir> [size]
  -> out_dir/cloth_<fabric>.webp (the zombies'), cloth_<fabric>.png (the survivors' kit)
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def load_obj(path):
    vs, vts, tris = [], [], []
    group = ""
    for line in open(path):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            vs.append([float(x) for x in p[1:4]])
        elif p[0] == "vt":
            vts.append([float(p[1]), 1.0 - float(p[2])])      # back to Godot's UV (v down)
        elif p[0] == "g":
            group = p[1]
        elif p[0] == "f" and group == "skin":
            tris.append([int(q.split("/")[0]) - 1 for q in p[1:4]])
    return np.array(vs), np.array(vts), np.array(tris)


def vertex_normals(V, T):
    fn = np.cross(V[T[:, 2]] - V[T[:, 0]], V[T[:, 1]] - V[T[:, 0]])      # (the OBJ is written c, b order: outward)
    N = np.zeros_like(V)
    for i in range(3):
        np.add.at(N, T[:, i], fn)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    # outward on average (the torso's normals point away from the spine)
    c = V.mean(axis=0)
    if np.mean(np.einsum("ij,ij->i", N, V - c)) < 0:
        N = -N
    return N


def position_map(V, VN, UV, T, S):
    pm = np.zeros((S, S, 3), np.float32)
    nm = np.zeros((S, S, 3), np.float32)
    cov = np.zeros((S, S), bool)
    for t in T:
        uv = UV[t] * S - 0.5
        x0, y0 = np.floor(uv.min(axis=0)).astype(int)
        x1, y1 = np.ceil(uv.max(axis=0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, S - 1), min(y1, S - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        a, b, c = uv
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        w0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / d
        w1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / d
        w2 = 1.0 - w0 - w1
        m = (w0 >= -0.01) & (w1 >= -0.01) & (w2 >= -0.01)
        if not m.any():
            continue
        pm[ys[m], xs[m]] = w0[m, None] * V[t[0]] + w1[m, None] * V[t[1]] + w2[m, None] * V[t[2]]
        nm[ys[m], xs[m]] = w0[m, None] * VN[t[0]] + w1[m, None] * VN[t[1]] + w2[m, None] * VN[t[2]]
        cov[ys[m], xs[m]] = True
    # bleed past the island edges so filtering never pulls in empty texels
    _, idx = ndimage.distance_transform_edt(~cov, return_indices=True)
    pm = pm[idx[0], idx[1]]
    nm = nm[idx[0], idx[1]]
    nm /= np.maximum(np.linalg.norm(nm, axis=2, keepdims=True), 1e-6)
    return pm, nm


def noise(shape, scale, seed):
    r = np.random.default_rng(seed)
    small = r.random((max(2, shape[0] // scale), max(2, shape[1] // scale)))
    return ndimage.zoom(small, (shape[0] / small.shape[0], shape[1] / small.shape[1]), order=3)[:shape[0], :shape[1]].astype(np.float32)


def stripe(v, period, width):
    """1 inside a band `width` (fraction of period) once every `period`."""
    f = np.mod(v / period, 1.0)
    return (f < width).astype(np.float32)


def line(v, period, width, soft=0.35):
    """Soft lines `width` (in the same units as v) once every `period`, centred on multiples of it."""
    f = np.abs(np.mod(v / period + 0.5, 1.0) - 0.5) * period
    return np.clip(1.0 - (f - width * 0.5) / max(width * soft, 1e-6), 0, 1).astype(np.float32)


def seg(P, a, b):
    """Distance from each point to segment a-b, and the unclamped parameter along it."""
    ab = b - a
    t = ((P - a) @ ab) / (ab @ ab)
    tc = np.clip(t, 0, 1)
    return np.linalg.norm(P - (a + tc[..., None] * ab), axis=-1), t


def main():
    obj, meta_p, cloth_p, out = sys.argv[1:5]
    S = int(sys.argv[5]) if len(sys.argv) > 5 else 1024
    only = set(sys.argv[6].split(",")) if len(sys.argv) > 6 else None
    V, UV, T = load_obj(obj)
    VN = vertex_normals(V, T)
    meta = json.load(open(meta_p))
    piv = {k: np.array(v) for k, v in meta["pivots"].items()}
    hip_y, sh_y = piv["hips"][1], piv["arm_l"][1]
    neck_y = piv["head"][1] - 0.075
    knee_y = piv["shin_l"][1]
    ankle_y = 0.09
    eye_y = (meta["eyes"][0][1] + meta["eyes"][1][1]) * 0.5
    waist_y = hip_y + 0.075
    print("position map...", flush=True)
    pm, nm = position_map(V, VN, UV, T, S)
    x, y, z = pm[..., 0], pm[..., 1], pm[..., 2]
    nx, ny, nz = nm[..., 0], nm[..., 1], nm[..., 2]
    front = z < piv["chest"][2]
    cf = np.abs(x)
    # around-the-body coordinate: arc length round the torso, so bands wrap
    ang = np.arctan2(x, -z)
    across = x + z * 0.6
    base = np.asarray(Image.open(cloth_p).convert("RGB").resize((S, S)), np.float32) / 255.0
    lum = ndimage.gaussian_filter(base.mean(axis=2), 3.0)          # the folds, without the baked speckle
    shade = np.clip(lum / (np.median(lum) + 1e-6), 0.7, 1.25)[..., None].astype(np.float32)
    n1 = noise((S, S), 64, 1)
    n2 = noise((S, S), 12, 2)
    fine = noise((S, S), 2, 3)

    # ---- anatomy, from the rest pose: arms (with a coordinate along each, 0 at the shoulder,
    # 1 at the wrist, past 1 the hand), legs, torso, head, feet
    along = np.full((S, S), -1.0, np.float32)
    arm_d = np.full((S, S), 9.0, np.float32)
    for sd, sg in (("l", -1.0), ("r", 1.0)):
        sh, el = piv["arm_" + sd], piv["fore_" + sd]
        wr = el + (el - sh) / np.linalg.norm(el - sh) * 0.25
        d1, t1 = seg(pm, sh, el)
        d2, t2 = seg(pm, el, wr)
        d = np.minimum(d1, d2)
        a = np.where(d1 < d2, np.clip(t1, 0, 1) * 0.5, 0.5 + np.clip(t2, 0, 3) * 0.5)
        mine = (np.sign(x) == sg) & (d < arm_d)
        arm_d = np.where(mine, d, arm_d)
        along = np.where(mine, a, along)
    on_arm = (arm_d < 0.068) & (cf > 0.13) & (y > 0.8)
    hand = on_arm & (along > 1.0)
    head = (y > neck_y + 0.012) & ~on_arm
    leg = (y < hip_y - 0.03) & ~on_arm
    torso = ~on_arm & ~leg & ~head
    feet = y < ankle_y + 0.06
    knee = leg & (np.abs(y - knee_y) < 0.07)
    limb_out = np.abs(nx) * (np.sign(nx) == np.sign(x))                # facing out, away from the body's midline

    def col(c):
        return np.ones((S, S, 3), np.float32) * np.array(c, np.float32)

    def mix(a, b, t):
        t = np.clip(np.asarray(t, np.float32), 0, 1)
        if t.ndim == 2:
            t = t[..., None]
        return a * (1 - t) + b * t

    # ---- wear: the same dirt on every zombie fabric (multiplied toward a brown-grey)
    dirt = np.zeros((S, S), np.float32)
    dirt = np.maximum(dirt, leg * np.clip((ankle_y + 0.32 - y) / 0.32, 0, 1) ** 1.4 * 0.75)          # hems in the mud
    dirt = np.maximum(dirt, knee * (nz < -0.2) * np.clip(1.0 - np.abs(y - knee_y) / 0.07, 0, 1) * 0.5)  # knelt in it
    dirt = np.maximum(dirt, on_arm * np.clip((along - 0.7) / 0.3, 0, 1) * 0.45)                       # cuffs
    dirt = np.maximum(dirt, on_arm * (nz > 0.2) * np.exp(-((along - 0.5) / 0.08) ** 2) * 0.35)         # elbows
    dirt = np.maximum(dirt, np.clip((n2 - 0.62) * 2.0, 0, 1) * 0.15 + np.clip((n1 - 0.65) * 2.5, 0, 1) * 0.15)   # (soft: not a camouflage of blotches)
    dirt = np.clip(dirt + (fine - 0.5) * 0.12, 0, 1)
    sun = np.clip(ny, 0, 1) * (torso | on_arm) * 0.12                                                 # faded on top

    def wear(c, k=1.0):
        c = mix(c, c * np.array([0.6, 0.53, 0.44], np.float32), dirt * k)
        g = c.mean(axis=2, keepdims=True)
        c = mix(c, g * 1.08, sun * k)
        return c * (0.94 + (n2[..., None] - 0.5) * 0.12)

    # ---- the blood map (an order: 0 bloodied first .. 1 never)
    order = np.ones((S, S), np.float32)
    # from the mouth: soaked round the collar, down the chest, widening toward the belly
    chest_t = np.clip((neck_y - y) / max(neck_y - hip_y, 1e-6), 0, 1)
    bib = torso & front & (cf < 0.045 + chest_t * 0.12)
    order = np.minimum(order, np.where(bib, 0.18 + chest_t * 0.7 + cf * 2.0, 1.0))
    # drips running down from it
    rng = np.random.default_rng(17)
    for _ in range(14):
        dx = rng.uniform(-0.11, 0.11)
        y0 = neck_y - rng.uniform(0.04, 0.16)
        ln = rng.uniform(0.08, 0.35)
        wdt = rng.uniform(0.004, 0.009)
        drip = torso & front & (np.abs(x - dx - np.sin(y * 40 + dx * 30) * 0.004) < wdt) & (y < y0) & (y > y0 - ln)
        order = np.minimum(order, np.where(drip, 0.24 + (y0 - y) / ln * 0.6, 1.0))
    # hands and cuffs (feeding), the knees (kneeling over a body), the shins
    order = np.minimum(order, np.where(on_arm & (along > 0.6), 0.2 + (1.15 - np.clip(along, 0, 1.15)) * 1.2, 1.0))
    order = np.minimum(order, np.where(knee & (nz < 0), 0.4 + np.abs(y - knee_y) * 5.0, 1.0))
    # splatters everywhere else, the odd big stain
    spl = noise((S, S), 6, 23)
    order = np.minimum(order, np.where(spl > 0.86, 0.62 + (1 - spl) * 1.5, 1.0))
    big = noise((S, S), 40, 29)
    order = np.minimum(order, np.where(big > 0.8, 0.58 + (1 - big) * 1.6, 1.0))
    order = np.clip(order + (fine - 0.5) * 0.1 + (n2 - 0.5) * 0.12, 0, 1)
    order = np.where(head, 1.0, order)                                 # (caps and beanies: not from the mouth)

    os.makedirs(out, exist_ok=True)

    def emit(nm_, c, size=2048, zombie=True, k=1.0, blood=None):
        if only is not None and nm_ not in only:
            return
        if zombie:
            c = wear(c, k)
        img = np.clip(c * shade, 0, 1)
        rgb = (img * 255).astype(np.uint8)
        if zombie:
            a = order if blood is None else blood
            im = Image.fromarray(np.dstack([rgb, (np.clip(a, 0, 1) * 255).astype(np.uint8)]), "RGBA")
        else:
            im = Image.fromarray(rgb)
        if size != S:
            im = im.resize((size, size), Image.LANCZOS)
        if zombie:
            # (lossy WebP: the game compresses it for the GPU on import anyway, and a 2048 px
            # fabric with its blood map is ~8 MB as PNG, under 1 MB like this)
            im.save(os.path.join(out, "cloth_%s.webp" % nm_), quality=90, method=4, alpha_quality=100)
            print("wrote cloth_%s.webp (%d)" % (nm_, size), flush=True)
        else:
            im.save(os.path.join(out, "cloth_%s.png" % nm_))
            print("wrote cloth_%s.png (%d)" % (nm_, size), flush=True)

    # =================================================================== zombie fabrics
    # plaid (flannel): broad dark bands both ways, crossing darker, thin lines; muted, washed out
    for nm_, (c0, c1, cl) in {"plaid_red": ((0.36, 0.08, 0.07), (0.1, 0.05, 0.05), (0.52, 0.46, 0.3)),
                              "plaid_green": ((0.15, 0.25, 0.15), (0.06, 0.07, 0.1), (0.46, 0.2, 0.14)),
                              "plaid_blue": ((0.17, 0.21, 0.3), (0.05, 0.05, 0.07), (0.42, 0.43, 0.44)),
                              "plaid_brown": ((0.4, 0.31, 0.2), (0.15, 0.1, 0.07), (0.55, 0.5, 0.38))}.items():
        bx = stripe(across + 0.3, 0.085, 0.42)
        by = stripe(y, 0.085, 0.42)
        c = mix(col(c0), col(c1), bx * 0.55 + by * 0.55)
        c = mix(c, col(cl), np.maximum(stripe(across + 0.31, 0.085, 0.06), stripe(y + 0.01, 0.085, 0.06)) * 0.5)
        emit(nm_, c)
    # denim: indigo twill, faded on the thighs and knees at the front, darker in the creases
    tw = np.sin((x * 0.7 + y) * 2 * np.pi / 0.004) * 0.5 + 0.5
    c = col((0.17, 0.23, 0.36)) * (0.88 + tw[..., None] * 0.16)
    fade = front * np.clip(1.0 - np.abs(y - (hip_y - 0.32)) / 0.25, 0, 1) * (0.6 + n1 * 0.6)
    c = mix(c, col((0.36, 0.42, 0.5)), fade * 0.5)
    emit("denim", c)
    # ribbed vest cotton: a dingy grey-white gone yellow at the armpits and down the chest
    rib = np.sin(across * 2 * np.pi / 0.006) * 0.5 + 0.5
    c = col((0.66, 0.64, 0.58)) * (0.9 + rib[..., None] * 0.12)
    stain = np.clip((n1 - 0.55) * 3, 0, 1) * 0.6 + np.clip(1.0 - np.abs(y - (sh_y - 0.12)) / 0.08, 0, 1) * (cf > 0.12) * 0.6
    c = mix(c, col((0.5, 0.45, 0.3)), stain)
    emit("rib", c, 1024)
    # fleece (hoodie): heathered, a pouch pocket on the belly, drawcords down the front
    c = col((0.72, 0.72, 0.72)) * (0.95 + (n1[..., None] - 0.5) * 0.08)
    pocket = front & (cf < 0.12) & (y > hip_y - 0.01) & (y < hip_y + 0.17)
    edge = pocket & ((cf > 0.11) | (y > hip_y + 0.16) | (y < hip_y))
    c = mix(c, c * 0.82, pocket * 0.4)
    c = mix(c, c * 0.55, edge)
    cords = front & (np.abs(cf - 0.04) < 0.005) & (y > sh_y - 0.12) & (y < sh_y + 0.08)
    c = mix(c, col((0.62, 0.62, 0.6)), cords)
    emit("fleece", c, 1024)
    # canvas (work jacket): duck canvas, a chest pocket each side, worn pale at the edges
    weave = (np.sin(across * 2 * np.pi / 0.003) * np.sin(y * 2 * np.pi / 0.003)) * 0.5 + 0.5
    c = col((0.55, 0.45, 0.3)) * (0.9 + weave[..., None] * 0.14)
    cp = front & (np.abs(cf - 0.09) < 0.045) & (y > sh_y - 0.17) & (y < sh_y - 0.06)
    cpe = cp & ((np.abs(cf - 0.09) > 0.04) | (y > sh_y - 0.065) | (y < sh_y - 0.165))
    c = mix(c, c * 0.6, cpe)
    c = mix(c, c * 1.1, np.clip((n1 - 0.6) * 3, 0, 1))
    emit("canvas", c)
    # a safety vest long past safe: the fluorescent yellow faded to a dirty mustard, the
    # reflective bands gone a dull grey
    c = col((0.48, 0.42, 0.14))
    band = (np.abs(y - (hip_y + 0.12)) < 0.022) | (np.abs(y - (hip_y + 0.28)) < 0.022)
    brace = (np.abs(cf - 0.085) < 0.022) & (y > hip_y + 0.28)
    c = mix(c, col((0.42, 0.43, 0.42)), (band | brace))
    c = mix(c, c * 0.55, np.clip((n1 - 0.45) * 2.5, 0, 1) * 0.7)      # filthy
    emit("hivis", c, k=1.3)
    # hospital gown: washed-out grey-green with a small diamond print
    dia = (np.abs(np.mod(across, 0.035) - 0.0175) + np.abs(np.mod(y, 0.035) - 0.0175)) < 0.006
    c = col((0.47, 0.55, 0.56))
    c = mix(c, col((0.2, 0.26, 0.36)), dia * 0.75)
    emit("gown", c)
    # ---- shirts and tops
    # jersey (a T-shirt, a long-sleeved tee): plain cotton, heathered a little, a ribbed neck
    neckband = torso & (y > neck_y - 0.035) & (y < neck_y - 0.002)
    c = col((0.72, 0.71, 0.68)) * (0.96 + (n2[..., None] - 0.5) * 0.06)
    c = mix(c, c * 0.88, neckband * 0.6)
    emit("jersey", c, 1024)
    # breton stripes: navy on oatmeal, round the body and the sleeves
    c = mix(col((0.64, 0.6, 0.52)), col((0.16, 0.18, 0.25)), stripe(y + 0.004, 0.032, 0.42))
    c = mix(c, c * 0.88, neckband * 0.6)
    emit("jersey_stripe", c)
    # a souvenir tee: a cracked, faded print on the chest (a circle round a mountain and a
    # sun, and a line of lettering under it)
    c = col((0.7, 0.69, 0.66)) * (0.96 + (n2[..., None] - 0.5) * 0.06)
    pc = np.array([0.0, sh_y - 0.1])
    px, py = x - pc[0], y - pc[1]
    rr = np.sqrt(px ** 2 + py ** 2)
    prt = torso & front & (((np.abs(rr - 0.07) < 0.006)) |
                           ((rr < 0.064) & (py < -0.01 + 0.5 * (0.035 - np.abs(px)) * (np.abs(px) < 0.035)) & (py > -0.035)) |
                           ((np.sqrt((px + 0.022) ** 2 + (py - 0.022) ** 2) < 0.013)) |
                           ((py < -0.085) & (py > -0.1) & (np.abs(px) < 0.075) & (stripe(px + 0.075, 0.015, 0.7) > 0)))
    crack = np.clip((fine - 0.25) * 4, 0, 1) * (0.6 + n2 * 0.4)
    c = mix(c, col((0.3, 0.28, 0.27)), prt * crack * 0.8)
    emit("jersey_print", c)
    # thermal (a henley): waffle knit, a buttoned placket at the throat
    waf = np.maximum(line(across, 0.007, 0.0012), line(y, 0.007, 0.0012))
    c = col((0.68, 0.66, 0.6)) * (1.0 - waf[..., None] * 0.14)
    plk = torso & front & (cf < 0.012) & (y > neck_y - 0.13)
    c = mix(c, c * 0.85, plk * (cf > 0.009))
    btn = plk & (cf < 0.005) & (line(y, 0.035, 0.007) > 0.5)
    c = mix(c, col((0.25, 0.22, 0.2)), btn)
    emit("thermal", c, 1024)
    # oxford (a dress shirt): a fine weave, the button placket, a pocket on the left breast;
    # and the same with a tie, knotted at the collar, hanging to the belt
    ox = col((0.62, 0.66, 0.7)) * (0.96 + (fine[..., None] - 0.5) * 0.05)
    plk = torso & front & (cf < 0.016)
    ox = mix(ox, ox * 0.82, plk * ((np.abs(cf - 0.015) < 0.0015) | (cf < 0.0012)))
    ox = mix(ox, col((0.5, 0.5, 0.48)), plk & (cf < 0.0055) & (line(y, 0.085, 0.009) > 0.5))
    pk = torso & front & (x < -0.035) & (x > -0.12) & (y > sh_y - 0.14) & (y < sh_y - 0.04)
    pke = pk & ((x > -0.039) | (x < -0.116) | (y < sh_y - 0.136) | (np.abs(y - (sh_y - 0.06)) < 0.002))
    ox = mix(ox, ox * 0.75, pke)
    collar = torso & (y > neck_y - 0.025)
    ox = mix(ox, ox * 0.88, collar * (np.abs(y - (neck_y - 0.025)) < 0.003))
    emit("oxford", ox)
    tie_top, tie_end = neck_y - 0.022, hip_y + 0.11
    tw_ = np.clip(0.012 + (tie_top - y) * 0.11, 0.012, 0.042)
    tie = torso & front & (y < tie_top) & (y > tie_end - 0.035) & (cf < tw_) & (y > tie_end - 0.035 + cf * 0.9)
    knot = torso & front & (np.abs(y - (tie_top - 0.012)) < 0.014) & (cf < 0.014)
    tc = mix(col((0.14, 0.13, 0.16)), col((0.32, 0.12, 0.12)), stripe(y + x, 0.03, 0.25) * 0.7)
    c = mix(ox, tc, (tie | knot))
    c = mix(c, c * 0.6, knot * (np.abs(cf - 0.013) < 0.002))
    emit("oxford_tie", c)
    # a work uniform (security, a guard, a janitor): heavy twill, two flapped chest pockets,
    # shoulder straps, a dull badge, a patch on the left sleeve
    c = col((0.6, 0.61, 0.63)) * (0.95 + (np.sin((across + y) * 2 * np.pi / 0.004) * 0.5 + 0.5)[..., None] * 0.08)
    for sx in (-1.0, 1.0):
        pk = torso & front & (np.abs(x - sx * 0.08) < 0.042) & (y > sh_y - 0.17) & (y < sh_y - 0.05)
        pke = pk & ((np.abs(np.abs(x - sx * 0.08) - 0.04) < 0.002) | (np.abs(y - (sh_y - 0.168)) < 0.002))
        flap = torso & front & (np.abs(x - sx * 0.08) < 0.044) & (y > sh_y - 0.075) & (y < sh_y - 0.05)
        c = mix(c, c * 0.8, flap)
        c = mix(c, c * 0.62, pke | (flap & (np.abs(y - (sh_y - 0.075)) < 0.002)))
    strap = torso & (ny > 0.55) & (np.abs(cf - 0.13) < 0.05) & (np.abs(z - piv["chest"][2]) < 0.025)
    c = mix(c, c * 0.72, strap)
    badge = torso & front & (np.abs(x + 0.08) < 0.016) & (y > sh_y - 0.045) & (y < sh_y - 0.01) & ((y - (sh_y - 0.045)) > np.abs(x + 0.08) * 0.6)
    c = mix(c, col((0.5, 0.47, 0.38)), badge * 0.9)
    patch = on_arm & (x < 0) & (limb_out > 0.55) & (np.abs(along - 0.22) < 0.07)
    c = mix(c, col((0.3, 0.29, 0.27)), patch * 0.85)
    c = mix(c, col((0.5, 0.45, 0.3)), patch & (np.abs(along - 0.22) < 0.03) & (limb_out > 0.8))
    emit("uniform", c)
    # suiting: wool with a faint pinstripe; lapels down the open front, a pocket flap each
    # side, a pressed crease down the front of each trouser leg
    c = col((0.52, 0.52, 0.53)) * (0.96 + (n2[..., None] - 0.5) * 0.06)
    c = mix(c, c * 1.18, line(across + 0.002, 0.014, 0.0011))
    lap = torso & front & (cf > 0.026) & (cf < 0.026 + np.clip((y - (sh_y - 0.32)) * 0.35, 0, 0.06)) & (y > sh_y - 0.32)
    c = mix(c, c * 0.9, lap)
    c = mix(c, c * 0.7, torso & front & (np.abs(cf - (0.026 + np.clip((y - (sh_y - 0.32)) * 0.35, 0, 0.06))) < 0.0018) & (y > sh_y - 0.32))
    for sx in (-1.0, 1.0):
        c = mix(c, c * 0.72, torso & front & (np.abs(x - sx * 0.1) < 0.045) & (np.abs(y - (hip_y + 0.06)) < 0.0018))
    crease = leg & (nz < -0.92)
    c = mix(c, c * 1.12, crease)
    emit("suiting", c, 1024)
    # tweed (an overcoat): herringbone and flecks
    col_i = np.floor(across / 0.012)
    hb = np.sin((y + np.where(np.mod(col_i, 2) == 0, 1.0, -1.0) * np.mod(across, 0.012)) * 2 * np.pi / 0.006) * 0.5 + 0.5
    c = col((0.46, 0.42, 0.36)) * (0.9 + hb[..., None] * 0.16)
    fl = noise((S, S), 1, 31)
    c = mix(c, col((0.64, 0.58, 0.48)), (fl > 0.93) * 0.5)
    c = mix(c, col((0.15, 0.13, 0.11)), (fl < 0.06) * 0.5)
    emit("tweed", c)
    # cable knit (a sweater): columns of twisted cables, purl between, ribbed hem, cuffs and neck
    colk = np.mod(across + 0.5, 0.05)
    in_cable = np.abs(colk - 0.025) < 0.012
    tw2 = np.sin(y * 2 * np.pi / 0.045 + np.where(colk < 0.025, 0.0, np.pi)) * 0.5 + 0.5
    cab = in_cable * (0.85 + tw2 * 0.3)
    purl = (~in_cable) * (0.9 + (np.sin(y * 2 * np.pi / 0.006) * 0.5 + 0.5) * 0.08)
    sleeve_cab = on_arm * (0.88 + (np.sin(along * 2 * np.pi / 0.05) * 0.5 + 0.5) * 0.2)
    k_ = np.where(on_arm, sleeve_cab, cab + purl)
    ribbed = (torso & (y < hip_y + 0.0)) | (on_arm & (along > 0.86)) | (torso & (y > neck_y - 0.03))
    k_ = np.where(ribbed, 0.85 + line(across, 0.008, 0.003) * 0.2, k_)
    c = col((0.62, 0.58, 0.5)) * k_[..., None]
    emit("cable", c)
    # wool knit (beanies, scarves): stocking stitch, a turned-up ribbed cuff at the brow
    st_ = np.sin(across * 2 * np.pi / 0.005) * 0.5 + 0.5
    st2 = np.sin(y * 2 * np.pi / 0.004 + st_ * 2.0) * 0.5 + 0.5
    c = col((0.6, 0.58, 0.55)) * (0.82 + st_[..., None] * 0.18 + st2[..., None] * 0.08)
    cuff_b = head & (np.abs(y - (eye_y + 0.065)) < 0.022)
    c = mix(c, c * (0.8 + line(across, 0.007, 0.0025)[..., None] * 0.3), cuff_b)
    emit("wool", c, 1024)
    # quilted nylon (a puffer jacket or gilet): stitched channels round the body and the sleeves,
    # puffed between, a zip up the front (the jacket's geometry puffs along the same lines)
    ch_t = np.mod(y - hip_y, 0.075) / 0.075
    ch_a = np.mod(np.clip(along, 0, 2) * 0.55, 0.06) / 0.06
    chv = np.where(on_arm, ch_a, ch_t)
    puff = np.sin(chv * np.pi) ** 0.6
    c = col((0.56, 0.57, 0.6)) * (0.72 + puff[..., None] * 0.34)
    c = mix(c, c * 0.5, (np.minimum(chv, 1 - chv) < 0.025) & ~head)
    zipl = torso & front & (cf < 0.006)
    c = mix(c, col((0.12, 0.12, 0.13)), zipl)
    emit("quilted", c)
    # leather (a biker jacket, gloves, belts, boots): creased, scuffed pale where it rubs
    cr = np.abs(noise((S, S), 3, 41) - 0.5) * 2.0
    cr2 = np.abs(noise((S, S), 9, 43) - 0.5) * 2.0
    c = col((0.32, 0.23, 0.16)) * (0.82 + cr[..., None] * 0.18 + cr2[..., None] * 0.1)
    scuff = np.clip((n2 - 0.55) * 3, 0, 1) * ((on_arm & (np.abs(along - 0.5) < 0.12)) | (ny > 0.6) | (on_arm & (along > 0.85)))
    c = mix(c, col((0.48, 0.4, 0.32)), scuff * 0.5)
    seams = torso & ((np.abs(y - (sh_y - 0.06)) < 0.002) | (np.abs(cf - 0.085) < 0.0015))
    c = mix(c, c * 0.6, seams)
    emit("leather", c, 1024, k=0.8)
    # corduroy: soft vertical wales
    wal = np.sin(across * 2 * np.pi / 0.0055) * 0.5 + 0.5
    c = col((0.52, 0.42, 0.29)) * (0.84 + wal[..., None] * 0.22)
    emit("corduroy", c, 1024)
    # work twill (coveralls, work trousers): heavy diagonal twill, knee pads, a zip and chest
    # pocket, and reflective tape round the arms, legs and body gone dull grey
    tw3 = np.sin((across - y) * 2 * np.pi / 0.004) * 0.5 + 0.5
    c = col((0.58, 0.58, 0.57)) * (0.92 + tw3[..., None] * 0.1)
    tape = (on_arm & (np.abs(along - 0.33) < 0.022)) | (leg & (np.abs(y - (knee_y - 0.17)) < 0.022)) | \
           (torso & (np.abs(y - (sh_y - 0.11)) < 0.02)) | (torso & (np.abs(y - (hip_y + 0.14)) < 0.02))
    c = mix(c, col((0.66, 0.66, 0.64)) * (0.85 + fine[..., None] * 0.2), tape * 0.85)
    pad = knee & (nz < -0.3) & (np.abs(y - knee_y) < 0.055)
    c = mix(c, c * 0.72, pad)
    c = mix(c, col((0.1, 0.1, 0.11)), torso & front & (cf < 0.005))
    pk = torso & front & (np.abs(x + 0.085) < 0.04) & (y > sh_y - 0.2) & (y < sh_y - 0.13)
    c = mix(c, c * 0.65, pk & ((np.abs(np.abs(x + 0.085) - 0.039) < 0.002) | (np.abs(y - (sh_y - 0.198)) < 0.002)))
    emit("workwear", c, k=1.2)
    # scrubs: smooth cotton, a bound V-neck, a breast pocket
    c = col((0.66, 0.68, 0.67)) * (0.97 + (n2[..., None] - 0.5) * 0.05)
    vdepth = np.clip(neck_y - y, 0, 1)
    vline = torso & front & (np.abs(cf - (0.065 - vdepth * 0.55)) < 0.004) & (y > neck_y - 0.12)
    c = mix(c, c * 0.72, vline)
    pk = torso & front & (np.abs(x + 0.085) < 0.035) & (y > sh_y - 0.17) & (y < sh_y - 0.1)
    c = mix(c, c * 0.75, pk & ((np.abs(np.abs(x + 0.085) - 0.034) < 0.002) | (np.abs(y - (sh_y - 0.102)) < 0.002)))
    emit("scrubs", c, 1024)
    # a tracksuit: dull nylon, two stripes down the outside of the arms and legs, a zip
    c = col((0.55, 0.56, 0.58)) * (0.94 + (np.sin(y * 2 * np.pi / 0.11 + across * 9.0) * 0.5 + 0.5)[..., None] * 0.08)
    sang = np.arctan2(nz, np.maximum(np.abs(nx), 1e-4))
    limb = on_arm | leg
    sides = limb & (limb_out > 0.55) & ((np.abs(sang - 0.13) < 0.05) | (np.abs(sang + 0.13) < 0.05))
    c = mix(c, col((0.68, 0.68, 0.66)), sides * 0.85)
    c = mix(c, col((0.1, 0.1, 0.11)), torso & front & (cf < 0.005))
    emit("track", c)
    # gauze (bandages): a dingy loose weave, wound round in overlapping turns, seeping
    gz = np.maximum(line(across, 0.0045, 0.0009), line(y, 0.0045, 0.0009))
    c = col((0.62, 0.59, 0.52)) * (1.0 - gz[..., None] * 0.12)
    turns = line(y + across * 0.4, 0.026, 0.002)
    c = mix(c, c * 0.8, turns)
    c = mix(c, col((0.5, 0.42, 0.26)), np.clip((n2 - 0.5) * 3, 0, 1) * 0.45)
    emit("gauze", c, 1024, k=0.6, blood=np.clip(order * 0.5 + (1 - n2) * 0.3, 0, 1))
    # a belt: dark leather, a dull buckle at the front, stitched along both edges
    c = col((0.24, 0.17, 0.11)) * (0.88 + cr[..., None] * 0.14)
    st3 = (np.abs(np.abs(y - waist_y) - 0.016) < 0.0012) & (stripe(across, 0.006, 0.55) > 0)
    c = mix(c, c * 1.4, st3)
    buckle = front & (cf < 0.026) & (np.abs(y - waist_y) < 0.021)
    bframe = buckle & ((cf > 0.019) | (np.abs(y - waist_y) > 0.015))
    c = mix(c, col((0.4, 0.38, 0.33)), bframe)
    c = mix(c, col((0.36, 0.34, 0.3)), buckle & (cf < 0.003))
    emit("belt", c, 1024, k=0.6)
    # a peaked cap: cotton twill in six panels to a button on top, a worn patch at the front
    hz = piv["head"]
    hang = np.arctan2(x, -(z - hz[2]))
    c = col((0.6, 0.6, 0.58)) * (0.95 + (n2[..., None] - 0.5) * 0.08)
    seamc = head & (y > eye_y + 0.04) & (line(hang, np.pi / 3, 0.035) > 0.5)
    c = mix(c, c * 0.72, seamc)
    top_y = float(np.max(V[:, 1]))
    c = mix(c, c * 0.6, head & (y > top_y - 0.006))
    patch = head & front & (np.abs(hang) < 0.42) & (y > eye_y + 0.065) & (y < eye_y + 0.12)
    c = mix(c, c * 0.78, patch)
    emit("cap", c, 1024)
    # boots and shoes: leather, laced up the front, a dark sole, scuffed toes
    c = col((0.3, 0.22, 0.15)) * (0.85 + cr[..., None] * 0.18)
    lx = {}
    for sd, sg in (("l", -1.0), ("r", 1.0)):
        lx[sd] = piv["shin_" + sd][0]
    shin_x = np.where(x < 0, lx["l"], lx["r"])
    lacef = (y > ankle_y - 0.01) & (y < ankle_y + 0.15) & (nz < -0.5) & (np.abs(x - shin_x) < 0.022)
    xl = np.abs(x - shin_x)
    cross_ = np.abs(np.mod(y, 0.018) / 0.018 * 0.044 - 0.022 - xl * np.where(np.mod(np.floor(y / 0.018), 2) == 0, 1, -1)) < 0.003
    c = mix(c, col((0.1, 0.09, 0.08)), lacef & (cross_ | (np.abs(xl - 0.019) < 0.002)))
    c = mix(c, col((0.1, 0.09, 0.08)), y < 0.022)
    c = mix(c, col((0.45, 0.38, 0.3)), ((y < 0.07) & (nz < -0.5) & (y > 0.022)) * np.clip((n2 - 0.4) * 2, 0, 1))
    emit("boots", c, 1024, k=0.7)
    # military surplus (camouflage, faded and filthy: the zombies' own, not the survivors')
    b1 = ndimage.gaussian_filter(noise((S, S), 22, 11), S / 400)
    b2 = ndimage.gaussian_filter(noise((S, S), 16, 12), S / 400)
    b3 = ndimage.gaussian_filter(noise((S, S), 10, 13), S / 400)
    cam = col((0.42, 0.45, 0.3))
    cam = mix(cam, col((0.38, 0.3, 0.2)), (b1 > 0.55))
    cam = mix(cam, col((0.2, 0.25, 0.15)), (b2 > 0.6))
    cam = mix(cam, col((0.1, 0.1, 0.08)), (b3 > 0.78) * (b1 < 0.6))
    g = cam.mean(axis=2, keepdims=True)
    emit("fatigue", mix(cam, g, 0.25) * 0.92, k=1.2)

    # =================================================================== the survivors' kit
    # (unchanged, clean: these are the players)
    # woodland camouflage: four colours in big organic blotches (two noise fields, thresholded)
    emit("camo", cam, zombie=False)
    # ripstop (cargo trousers): khaki with the reinforcing grid woven through it
    grid = np.maximum(stripe(across + 0.5, 0.014, 0.1), stripe(y, 0.014, 0.1))   # (large enough not to shimmer)
    c = col((0.5, 0.45, 0.33)) * (0.96 + grid[..., None] * 0.06)
    c = mix(c, c * 0.85, np.clip((n1 - 0.55) * 2.5, 0, 1) * 0.5)  # wear and dirt, broad and soft
    emit("ripstop", c, zombie=False)
    # webbing (plate carrier): coyote nylon with rows of stitched MOLLE strips
    rows = stripe(y + 0.01, 0.038, 0.62)
    slots = stripe(across + 0.4, 0.04, 0.12)
    c = col((0.46, 0.38, 0.26)) * (0.9 + rows[..., None] * 0.12)
    c = mix(c, c * 0.45, (1 - rows) * 0.5 + rows * slots * 0.6)
    emit("webbing", c, zombie=False)
    # knit (balaclava): charcoal wool in fine vertical ribs, each rib a column of stitches, a little fuzz
    rib2 = np.sin(across * 2 * np.pi / 0.005) * 0.5 + 0.5
    stitch = np.sin(y * 2 * np.pi / 0.004 + rib2 * 2.0) * 0.5 + 0.5
    c = col((0.16, 0.16, 0.17)) * (0.8 + rib2[..., None] * 0.25 + stitch[..., None] * 0.1)
    emit("knit", c, zombie=False)


if __name__ == "__main__":
    main()
