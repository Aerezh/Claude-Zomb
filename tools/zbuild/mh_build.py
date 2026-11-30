#!/usr/bin/env python3
"""
Build the zombie body meshes from the MakeHuman base mesh (CC0).

  1. load base.obj (body, teeth and eye helpers) and morph it with MakeHuman
     targets: male, gaunt or bulky, sunken cheeks and eyes, a little aged
  2. repose the arms from MakeHuman's A-pose to hanging at the sides
     (linear blend skinning with MakeHuman's own weights)
  3. convert to Godot (metres, Y up, facing -Z) and fit the game's scale
  4. collapse MakeHuman's 139 bone weights onto the game's 12 body parts
     (hips, chest, head, jaw, arm/fore/leg/shin left and right)
  5. write <variant>.zmesh (binary arrays the game loads straight into an
     ArrayMesh) + <variant>.json (joint positions), and <variant>.obj (for
     baking textures in Blender)

Usage: python3 mh_build.py <mh data dir> <targets dir> <out dir> [variants...]
"""
import gzip
import json
import os
import struct
import sys

import numpy as np

PARTS = ["hips", "chest", "head", "jaw", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
PARENT = {"chest": "hips", "head": "chest", "jaw": "head", "arm_l": "chest", "fore_l": "arm_l", "arm_r": "chest",
          "fore_r": "arm_r", "leg_l": "hips", "shin_l": "leg_l", "leg_r": "hips", "shin_r": "leg_r"}

# the zombie's face: a snarl, brows knitted down, eyes narrowed, the upper lip
# drawn up off the teeth and the lower one down, the nose wrinkled, the neck taut
SNARL = [("expression/units/caucasian/eyebrows-left-down", 0.9), ("expression/units/caucasian/eyebrows-right-down", 0.9),
         ("expression/units/caucasian/eye-left-slit", 0.45), ("expression/units/caucasian/eye-right-slit", 0.45),
         ("expression/units/caucasian/mouth-upward-retraction", 0.85), ("expression/units/caucasian/mouth-retraction", 0.55),
         ("expression/units/caucasian/mouth-open", 0.45), ("expression/units/caucasian/mouth-depression-retraction", 0.6),
         ("expression/units/caucasian/nose-left-elevation", 0.7), ("expression/units/caucasian/nose-right-elevation", 0.7),
         ("expression/units/caucasian/neck-platysma", 0.6)]

# the Shade's face: the same scowl, but the lips pressed shut (and sewn)
SHUT = [("expression/units/caucasian/eyebrows-left-down", 1.0), ("expression/units/caucasian/eyebrows-right-down", 1.0),
        ("expression/units/caucasian/eye-left-slit", 0.6), ("expression/units/caucasian/eye-right-slit", 0.6),
        ("expression/units/caucasian/mouth-compression", 0.9), ("expression/units/caucasian/mouth-depression", 0.35),
        ("expression/units/caucasian/nose-left-elevation", 0.35), ("expression/units/caucasian/nose-right-elevation", 0.35),
        ("expression/units/caucasian/neck-platysma", 0.9)]

VARIANTS = {
    # targets: (file, weight); height: top of the head in metres at the game's scale 1
    "walker": dict(height=1.86, arm_out=0.12, targets=[
        ("macrodetails/caucasian-male-young", 0.65), ("macrodetails/caucasian-male-old", 0.35),
        ("macrodetails/universal-male-young-minmuscle-minweight", 0.55),
        ("cheek/l-cheek-volume-decr", 1.0), ("cheek/r-cheek-volume-decr", 1.0),
        ("cheek/l-cheek-bones-incr", 0.7), ("cheek/r-cheek-bones-incr", 0.7),
        ("eyes/l-eye-bag-incr", 0.8), ("eyes/r-eye-bag-incr", 0.8),
        ("eyes/l-eye-push2-in", 0.6), ("eyes/r-eye-push2-in", 0.6)]),
    "runner": dict(height=1.8, arm_out=0.14, targets=[
        ("macrodetails/caucasian-male-young", 1.0),
        ("macrodetails/universal-male-young-minmuscle-minweight", 1.0),
        ("cheek/l-cheek-volume-decr", 1.0), ("cheek/r-cheek-volume-decr", 1.0),
        ("cheek/l-cheek-bones-incr", 1.0), ("cheek/r-cheek-bones-incr", 1.0),
        ("eyes/l-eye-push2-in", 1.0), ("eyes/r-eye-push2-in", 1.0)]),
    "brute": dict(height=1.95, arm_out=0.2, targets=[
        ("macrodetails/caucasian-male-young", 0.6), ("macrodetails/caucasian-male-old", 0.4),
        ("macrodetails/universal-male-young-maxmuscle-maxweight", 0.85),
        ("eyes/l-eye-bag-incr", 1.0), ("eyes/r-eye-bag-incr", 1.0)]),
    # the players: a fit young man, a neutral face, all his teeth
    "survivor": dict(height=1.82, arm_out=0.1, face=[], clean_teeth=True, gear=True, grip=True, small_nose=0.62, pupils=True, targets=[
        ("macrodetails/caucasian-male-young", 1.0),
        ("macrodetails/universal-male-young-maxmuscle-averageweight", 0.45)]),
    "shade": dict(height=2.0, arm_out=0.08, slim=0.86, face=SHUT, sewn=True, targets=[
        ("macrodetails/caucasian-male-young", 1.0),
        ("macrodetails/universal-male-young-minmuscle-minweight", 1.0),
        ("cheek/l-cheek-volume-decr", 1.0), ("cheek/r-cheek-volume-decr", 1.0),
        ("eyes/l-eye-push2-in", 1.0), ("eyes/r-eye-push2-in", 1.0)]),
}

KEEP = ["body", "helper-upper-teeth", "helper-lower-teeth", "helper-l-eye", "helper-r-eye"]


def load_obj(path):
    vs, vts, faces = [], [], []
    group = None
    for line in open(path):
        if line.startswith("v "):
            vs.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("vt "):
            vts.append([float(x) for x in line.split()[1:3]])
        elif line.startswith("g "):
            group = line.split()[1]
        elif line.startswith("f "):
            idx = []
            for tok in line.split()[1:]:
                a = tok.split("/")
                idx.append((int(a[0]) - 1, int(a[1]) - 1 if len(a) > 1 and a[1] else -1))
            faces.append((group, idx))
    return np.array(vs), np.array(vts), faces


def load_target(path):
    out = []
    with gzip.open(path, "rt") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            a = line.split()
            out.append((int(a[0]), float(a[1]), float(a[2]), float(a[3])))
    if not out:
        return np.zeros(0, int), np.zeros((0, 3))
    a = np.array(out)
    return a[:, 0].astype(int), a[:, 1:4]


def part_of(bone):
    side = "_l" if bone.endswith(".L") else ("_r" if bone.endswith(".R") else "")
    b = bone.split(".")[0]
    if b in ("root", "spine05") or b.startswith("pelvis"):
        return "hips"
    if b in ("spine04", "spine03", "spine02", "spine01", "neck01", "neck02") or b.startswith(("breast", "clavicle")):
        return "chest"
    if b == "jaw" or b.startswith("tongue") or b in ("oris05", "oris07"):
        return "jaw"
    if b.startswith(("shoulder01", "upperarm")):
        return "arm" + side
    if b.startswith(("lowerarm", "wrist", "metacarpal", "finger")):
        return "fore" + side
    if b.startswith("upperleg"):
        return "leg" + side
    if b.startswith(("lowerleg", "foot", "toe")):
        return "shin" + side
    return "head"                       # neck03, head, eyes, the face's muscles


def rot_between(a, b):
    a = a / np.linalg.norm(a)
    b = b / np.linalg.norm(b)
    v = np.cross(a, b)
    c = np.dot(a, b)
    if np.linalg.norm(v) < 1e-8:
        return np.eye(3)
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx * (1.0 / (1.0 + c))


def write_zmesh(path, pos, nrm, uv, bi, bw, surfaces):
    counts = [len(T) for T in surfaces] + [0] * (3 - len(surfaces))
    with open(path, "wb") as f:
        f.write(b"ZMSH")
        f.write(struct.pack("<5i", len(pos), *counts, 0))
        f.write(np.asarray(pos, "<f4").tobytes())
        f.write(np.asarray(nrm, "<f4").tobytes())
        f.write(np.asarray(uv, "<f4").tobytes())
        f.write(np.asarray(bi, "<i4").tobytes())
        f.write(np.asarray(bw, "<f4").tobytes())
        for T in surfaces:
            f.write(np.asarray(T, "<i4").tobytes())


def build_balaclava(path, pos, nrm, bi, bw, T0, region, holes, face, head_c, strap_fn, tile=0.042):
    """A knitted balaclava as a garment of its own (not the face's triangles nudged
    out and nibbled away):
      1. the head and neck triangles are lifted off the skin and the shell is
         smoothed (Taubin, so it doesn't shrink) so it drapes like stretched wool:
         over the ears and nose, across the hollows; it's pushed back out wherever
         it would sink into the skin
      2. the eye and mouth holes are cut along exact ovals: each triangle is
         clipped at the edge (new vertices on the edges), not dropped, so the
         holes are smooth; a raised, rolled rim goes round each
      3. it gets its own UVs: wrapped round the head (u round, v up) at `tile`
         metres per texture repeat, so a tiling knit runs evenly up it
      4. a band of it (strap_fn > 0) is surface 1: the head torch's elastic strap
    holes: [(cx, cy, rx, ry)] ovals in x/y; face: per-vertex bool (front of the head)."""
    tri = T0[region[T0].all(axis=1)]
    used = np.unique(tri)
    remap = -np.ones(len(pos), int)
    remap[used] = np.arange(len(used))
    tri = remap[tri]
    P0 = pos[used].copy()
    N0 = nrm[used].copy()
    B = bi[used]
    W = bw[used]
    F = face[used]
    n = len(P0)
    # neighbours (for smoothing)
    nb = [set() for _ in range(n)]
    for a, b, c in tri:
        nb[a].update((b, c)); nb[b].update((a, c)); nb[c].update((a, b))
    edges_cnt = {}
    for t in tri:
        for i in range(3):
            e = tuple(sorted((t[i], t[(i + 1) % 3])))
            edges_cnt[e] = edges_cnt.get(e, 0) + 1
    border = np.zeros(n, bool)
    for (a, b), k in edges_cnt.items():
        if k == 1:
            border[a] = border[b] = True
    idx = [np.array(sorted(x), int) for x in nb]
    # the nose: the wool sits a touch snugger over it (the nose itself is made smaller
    # in the build); pulled in much more than that, it reads as a dent in the face
    ey = (holes[0][1] + holes[1][1]) * 0.5
    my = holes[2][1]
    wn = (np.exp(-(P0[:, 0] / 0.032) ** 2) * np.clip((P0[:, 1] - (my + 0.012)) / 0.015, 0, 1)
          * np.clip((ey + 0.005 - P0[:, 1]) / 0.012, 0, 1) * F)
    P = P0 + N0 * (0.011 - 0.002 * wn)[:, None]   # thick wool: a full, rounded shape over the head
    for rnd in range(10):
        for lam in (0.55, -0.58, 0.55, -0.58):
            avg = np.array([P[i].mean(axis=0) if len(i) else P[k] for k, i in enumerate(idx)], float) if False else np.array([P[ix].mean(axis=0) for ix in idx])
            step = (avg - P) * lam
            step[border] = 0.0
            step *= (1.0 - 0.85 * wn)[:, None]          # the wool follows the nose: no smoothing it flat
            P = P + step
        # keep it outside the skin (at least 8 mm off it: knit has body), along the skin's normal
        d = np.einsum("ij,ij->i", P - P0, N0)
        P = P + N0 * np.maximum(0.008 - 0.001 * wn - d, 0.0)[:, None]
    # clearance against the whole face, not just the skin point under each vertex:
    # the nose tip and lips must never come through the wool near a hole
    from scipy.spatial import cKDTree
    kd = cKDTree(P0)
    for _ in range(4):
        dist, ix = kd.query(P)
        push = np.maximum(0.0075 - dist, 0.0)
        away = (P - P0[ix]) / np.maximum(dist, 1e-9)[:, None]
        P = P + away * push[:, None]
    # the neck tube is loose: it gathers in soft rolls under the jaw
    neck = np.clip((head_c[1] - 0.13 - P0[:, 1]) / 0.05, 0, 1)
    P = P + N0 * (neck * (0.016 + 0.005 * np.sin(P0[:, 1] * 2 * np.pi / 0.032 + np.arctan2(P0[:, 0], -P0[:, 2]) * 1.5)))[:, None]   # (over the jacket's collar)
    # the hole field, on the smoothed fabric itself (not the skin under it, whose lips
    # and lids bulge): seen from the front each hole is then exactly its oval / circle
    fld = np.full(n, 9.0)
    for cx, cy, rx, ry in holes:
        e = np.hypot((P[:, 0] - cx) / rx, (P[:, 1] - cy) / ry)
        fld = np.where(F, np.minimum(fld, e), fld)
    # but only where the fabric lies on the face: where it bridges well clear of the
    # skin (beside the nose, off the lip corners) a hole would show straight through
    gap = np.linalg.norm(P - P0, axis=1)
    fld = fld + np.maximum(gap - 0.019, 0.0) * 120.0          # (scaled to the thicker wool)
    # clip every triangle to the fabric side (fld >= 1), sharing new edge vertices
    newP, newN0, newB, newW, newF, newSrc = list(P), list(N0), list(B), list(W), list(fld), list(P0)
    cut = {}
    def edge_pt(a, b):
        key = (min(a, b), max(a, b))
        if key in cut:
            return cut[key]
        t = (1.0 - fld[a]) / (fld[b] - fld[a])
        newP.append(P[a] + (P[b] - P[a]) * t)
        newN0.append(N0[a] + (N0[b] - N0[a]) * t)
        newB.append(B[a] if t < 0.5 else B[b])
        newW.append(W[a] if t < 0.5 else W[b])
        newF.append(1.0)
        newSrc.append(P0[a] + (P0[b] - P0[a]) * t)
        cut[key] = len(newP) - 1
        return cut[key]
    out = []
    for t in tri:
        poly = []
        for i in range(3):
            a, b = t[i], t[(i + 1) % 3]
            ina, inb = fld[a] >= 1.0, fld[b] >= 1.0
            if ina:
                poly.append(a)
            if ina != inb:
                poly.append(edge_pt(a, b))
        for k in range(1, len(poly) - 1):
            out.append((poly[0], poly[k], poly[k + 1]))
    P = np.array(newP); N0 = np.array(newN0); B = np.array(newB); W = np.array(newW); fl = np.array(newF); SRC = np.array(newSrc)
    tri = np.array(out, int)
    # the rolled rim: the knit thickens and lifts toward each hole's edge
    rim = np.clip(1.0 - (fl - 1.0) / 0.35, 0.0, 1.0)
    P = P + N0 * (rim ** 1.5 * 0.0055)[:, None]
    # the edge itself rounds over: within the last stretch before a hole the wool's
    # outer face curves down (a quarter circle) to meet the lining at mid-thickness,
    # so every hole has a closed, rounded bead of wool rather than a cut edge
    TH = 0.004
    se = np.clip((fl - 1.0) / 0.22, 0.0, 1.0)
    roll = (TH * 0.5) * (1.0 - np.sqrt(np.clip(1.0 - (1.0 - se) ** 2, 0.0, 1.0)))
    P = P - N0 * roll[:, None]
    # the strap: cut exactly along both its edges (h = +-w), like the holes, so it's one clean band
    hfn, hw = strap_fn if strap_fn else (lambda Q: np.full(len(Q), 9.0), 0.0)
    for level in ((hw, -hw) if strap_fn else ()):
        h = hfn(SRC) - level
        PL, NL, BL, WL, SL = list(P), list(N0), list(B), list(W), list(SRC)
        cut2 = {}
        def ept(a, b):
            key = (min(a, b), max(a, b))
            if key not in cut2:
                t = h[a] / (h[a] - h[b])
                PL.append(P[a] + (P[b] - P[a]) * t); NL.append(N0[a] + (N0[b] - N0[a]) * t)
                BL.append(B[a] if t < 0.5 else B[b]); WL.append(W[a] if t < 0.5 else W[b])
                SL.append(SRC[a] + (SRC[b] - SRC[a]) * t)
                cut2[key] = len(PL) - 1
            return cut2[key]
        nt = []
        for t in tri:
            for side in (True, False):
                poly = []
                for i in range(3):
                    a, b = t[i], t[(i + 1) % 3]
                    ia, ib = (h[a] >= 0) == side, (h[b] >= 0) == side
                    if ia:
                        poly.append(a)
                    if (h[a] >= 0) != (h[b] >= 0):
                        poly.append(ept(a, b))
                for k in range(1, len(poly) - 1):
                    nt.append((poly[0], poly[k], poly[k + 1]))
        P, N0, B, W, SRC = np.array(PL), np.array(NL), np.array(BL), np.array(WL), np.array(SL)
        tri = np.array(nt, int)
    hv = hfn(SRC)
    cen = (hv[tri[:, 0]] + hv[tri[:, 1]] + hv[tri[:, 2]]) / 3.0
    strap_tri = np.abs(cen) < hw
    # the band sits proud of the knit, its edges bevelled down onto it
    P = P + N0 * (np.clip((hw - np.abs(hv)) / 0.003, 0.0, 1.0) * 0.0025)[:, None]
    # smooth normals from the shell itself
    fn = np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]])
    NN = np.zeros_like(P)
    for i in range(3):
        np.add.at(NN, tri[:, i], fn)
    NN /= np.maximum(np.linalg.norm(NN, axis=1, keepdims=True), 1e-9)
    # outward check (the body's winding may face either way): flip if most point inward
    if np.mean(np.einsum("ij,ij->i", NN, N0)) < 0:
        NN = -NN
    # UVs: wrapped round the head, with the seam at the back split so it doesn't smear
    ang = np.arctan2(P[:, 0] - head_c[0], -(P[:, 2] - head_c[2]))
    R = np.median(np.hypot(P[:, 0] - head_c[0], P[:, 2] - head_c[2]))
    ntile = max(1, int(round(2 * np.pi * R / tile)))
    U = (ang / (2 * np.pi) + 0.5) * ntile
    V = -(P[:, 1] - head_c[1]) / tile
    verts = {"P": list(P), "N": list(NN), "U": list(U), "V": list(V), "B": list(B), "W": list(W), "D": list(roll)}
    tri2 = []
    for t in tri:
        u = U[t]
        if u.max() - u.min() > ntile * 0.5:
            nt = []
            for vi in t:
                if U[vi] < ntile * 0.5:
                    for k in verts:
                        verts[k].append(verts[k][vi] + (ntile if k == "U" else 0) if k == "U" else verts[k][vi])
                    nt.append(len(verts["P"]) - 1)
                else:
                    nt.append(vi)
            tri2.append(nt)
        else:
            tri2.append(list(t))
    tri2 = np.array(tri2, int)
    on_strap = strap_tri
    # the inside of the wool: a lining (the same triangles turned inward, 1.5 mm in), so
    # looking into a hole at an angle shows knit, not the background through the back of the shell
    PV = np.array(verts["P"]); NV = np.array(verts["N"]); DV = np.array(verts["D"])
    nv0 = len(PV)
    # the lining: the knit's thickness inside, closing up to meet the outer face at the holes
    LP = PV - NV * (TH - 2.0 * DV)[:, None]
    for k in verts:
        verts[k] = verts[k] + (list(LP) if k == "P" else ([-nn for nn in NV] if k == "N" else list(verts[k])))
    lining = tri2[~on_strap][:, ::-1] + nv0
    tri2 = np.concatenate([tri2, lining])
    on_strap = np.concatenate([on_strap, np.zeros(len(lining), bool)])
    uv = np.stack([np.array(verts["U"]), np.array(verts["V"])], axis=1)
    write_zmesh(path, np.array(verts["P"]), np.array(verts["N"]), uv, np.array(verts["B"]), np.array(verts["W"]),
                [tri2[~on_strap].reshape(-1), tri2[on_strap].reshape(-1)])
    return len(tri2)


def subdivide(pos, nrm, uv, bi, bw, tri):
    """Split every triangle into four (midpoints shared), so a garment has the
    resolution to fold. Bone weights at a midpoint: the two ends' weights merged."""
    P, N, U, B, W = list(pos), list(nrm), list(uv), list(bi), list(bw)
    mid = {}
    def m(a, b):
        key = (min(a, b), max(a, b))
        if key in mid:
            return mid[key]
        P.append((pos[a] + pos[b]) * 0.5)
        nn = nrm[a] + nrm[b]
        N.append(nn / max(np.linalg.norm(nn), 1e-9))
        U.append((uv[a] + uv[b]) * 0.5)
        acc = {}
        for i in range(4):
            acc[int(bi[a][i])] = acc.get(int(bi[a][i]), 0.0) + float(bw[a][i]) * 0.5
            acc[int(bi[b][i])] = acc.get(int(bi[b][i]), 0.0) + float(bw[b][i]) * 0.5
        top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
        while len(top) < 4:
            top.append((0, 0.0))
        tot = sum(w for _, w in top) or 1.0
        B.append(np.array([k for k, _ in top], np.int32))
        W.append(np.array([w / tot for _, w in top], np.float32))
        mid[key] = len(P) - 1
        return mid[key]
    out = []
    for a, b, c in tri:
        ab, bc, ca = m(a, b), m(b, c), m(c, a)
        out += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    return np.array(P), np.array(N), np.array(U), np.array(B), np.array(W), np.array(out, int)


FOLD_K = 0.5          # how deep the trouser folds go (1 = the full sculpt; kept subtle)


def loose_trousers(path, pos, nrm, uv, bi, bw, tri, legs_axes, hip_y, crotch_y, ankle_y, knee_y, seed, cut="long"):
    """Trousers that hang instead of clinging: subdivided, each leg pushed out to a
    straight-cut tube round the leg's axis (never tighter than the skin + a little
    ease), the crotch and seat dropping, and folds: concertina bunching at the
    hem, creases at the knee (behind, and a softer pair in front), and soft drape
    folds from the hip. Normals come from the folded surface so the folds shade."""
    P0, N0, UV, B, W, T = subdivide(pos, nrm, uv, bi, bw, tri)
    rng = np.random.default_rng(seed)
    P = P0 + N0 * 0.008                                  # ease all over
    y = P0[:, 1]
    # ---- the legs: radial distance from each leg's axis, opened up to a straight tube
    for side, (top, knee, ank) in legs_axes.items():
        sel = (np.sign(P0[:, 0]) == side) & (y < crotch_y + 0.02)
        if not sel.any():
            continue
        q = P0[sel]
        # the axis point at each vertex's height (thigh above the knee, shin below)
        t1 = np.clip((top[1] - q[:, 1]) / max(top[1] - knee[1], 1e-6), 0, 1)
        t2 = np.clip((knee[1] - q[:, 1]) / max(knee[1] - ank[1], 1e-6), 0, 1)
        ax = np.where((q[:, 1] > knee[1])[:, None], top + (knee - top) * t1[:, None], knee + (ank - knee) * t2[:, None])
        d = q - ax
        d[:, 1] = 0.0
        r = np.linalg.norm(d, axis=1)
        dirr = d / np.maximum(r, 1e-6)[:, None]
        # the target radius: generous at the thigh, straight from the knee down (a
        # cargo cut), and at least the skin + ease everywhere
        hfrac = np.clip((top[1] - q[:, 1]) / max(top[1] - ank[1], 1e-6), 0, 1)
        R = 0.092 - 0.012 * hfrac
        newr = np.maximum(r + 0.009, r + (R - r) * 0.85)
        P[sel] = ax + dirr * newr[:, None] + np.array([0, 0, 0])[None, :]
        P[sel, 1] = q[:, 1]
        # angle round the leg (0 = front), for the folds
        ang = np.arctan2(dirr[:, 0] * side, -dirr[:, 2])
        hem = np.clip((ank[1] + 0.26 - q[:, 1]) / 0.26, 0, 1) ** 0.8                    # 1 at the hem, 0 above it
        knee_b = np.exp(-((q[:, 1] - knee[1]) / 0.06) ** 2)
        hipfold = np.clip((top[1] - q[:, 1]) / 0.25, 0, 1) * np.clip((q[:, 1] - knee[1]) / 0.15, 0, 1)
        f = np.zeros(len(q))
        if cut == "long":
            # hem bunching: rings of fabric collapsing onto the boot, wobbling round the leg
            f += hem * 0.012 * np.sin((q[:, 1] - ank[1]) * 2 * np.pi / 0.05 + np.sin(ang * 2.0 + side) * 1.8)
            # the trouser bottom also sags out where it piles up on the boot
            f += hem * 0.012
        # behind the knee: sharp diagonal creases; in front: two soft ones
        back = np.clip(-np.cos(ang), 0, 1)
        front = np.clip(np.cos(ang), 0, 1)
        f += knee_b * back * 0.013 * np.sin((q[:, 1] - knee[1]) * 2 * np.pi / 0.045 + ang * 3.0)
        f += knee_b * front * 0.01 * np.sin((q[:, 1] - knee[1]) * 2 * np.pi / 0.08 - ang * 2.0)
        # long soft drape folds hanging from the hip
        f += hipfold * 0.011 * np.sin(ang * 5.0 + side * 0.8 + (q[:, 1]) * 9.0)
        # diagonal pull folds across the thigh, from the crotch out toward the knee
        thigh = np.clip((q[:, 1] - knee[1]) / 0.1, 0, 1) * np.clip((top[1] - q[:, 1]) / 0.08, 0, 1)
        f += thigh * 0.008 * np.sin(ang * 2.0 * side + (q[:, 1] - knee[1]) * 2 * np.pi / 0.11)
        f += 0.004 * np.sin(ang * 3.0 + q[:, 1] * 23.0 + side)                 # a little irregularity everywhere
        P[sel] += dirr * (f * FOLD_K)[:, None]
    # ---- the crotch and seat sag
    mid_band = np.exp(-(P0[:, 0] / 0.07) ** 2) * np.clip(1.0 - np.abs(y - crotch_y) / 0.09, 0, 1)
    P[:, 1] -= mid_band * 0.022
    seat = (P0[:, 2] > 0) * np.clip(1.0 - np.abs(y - (crotch_y + 0.06)) / 0.1, 0, 1)
    P[:, 1] -= seat * 0.01
    P[:, 2] += seat * 0.006
    return finish_garment(path, P, P0, N0, T, UV, B, W)


def finish_garment(path, P, P0, N0, T, UV, B, W, relax=2, min_gap=0.005):
    """The end of every shaped garment: relax the surface (no spikes where the push
    changes fast), keep it off the skin, weld the copies of each point at UV seams
    (so no cracks open), take normals from the shaped surface, write it."""
    n = len(P)
    nb = [[] for _ in range(n)]
    for a, b, c in T:
        nb[a] += [b, c]; nb[b] += [a, c]; nb[c] += [a, b]
    idx = [np.unique(x) for x in nb]
    for _ in range(relax):
        avg = np.array([P[ix].mean(axis=0) for ix in idx])
        P = P + (avg - P) * 0.35
        gap = np.einsum("ij,ij->i", P - P0, N0)
        P = P + N0 * np.maximum(min_gap - gap, 0.0)[:, None]
    P[:, 1] = np.maximum(P[:, 1], 0.0)
    # weld: the mesh is split along its UV seams (the same point twice, with different
    # UVs); give every copy of a point the same final position, so no cracks open
    keys = np.round(P0 * 20000).astype(np.int64)
    _, grp = np.unique(keys, axis=0, return_inverse=True)
    grp = grp.reshape(-1)
    sums = np.zeros((grp.max() + 1, 3))
    np.add.at(sums, grp, P)
    cnt = np.bincount(grp).astype(float)[:, None]
    P = (sums / cnt)[grp]
    # normals from the folded surface
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    NN = np.zeros_like(P)
    for i in range(3):
        np.add.at(NN, T[:, i], fn)
    sumsn = np.zeros((grp.max() + 1, 3))
    np.add.at(sumsn, grp, NN)
    NN = sumsn[grp]
    NN /= np.maximum(np.linalg.norm(NN, axis=1, keepdims=True), 1e-9)
    if np.mean(np.einsum("ij,ij->i", NN, N0)) < 0:
        NN = -NN
    write_zmesh(path, P, NN, UV, B, W, [T.reshape(-1)])
    return len(T)


def quilt_bulge(P0, hip_y, piv, amt):
    """How far quilting puffs out at each point: channels round the body every 7.5 cm
    and round the sleeves every 6 cm, pinched in at the stitching (patterns.py
    paints the stitches on the same lines)."""
    if amt <= 0.0:
        return np.zeros(len(P0))
    along = np.full(len(P0), -1.0)
    best = np.full(len(P0), 9.0)
    for sd, sg in (("l", -1.0), ("r", 1.0)):
        sh, el = np.asarray(piv["arm_" + sd]), np.asarray(piv["fore_" + sd])
        wr = el + (el - sh) / np.linalg.norm(el - sh) * 0.25
        def sgd(a, b):
            ab = b - a
            t = ((P0 - a) @ ab) / (ab @ ab)
            return np.linalg.norm(P0 - (a + np.clip(t, 0, 1)[:, None] * ab), axis=1), t
        d1, t1 = sgd(sh, el)
        d2, t2 = sgd(el, wr)
        d = np.minimum(d1, d2)
        a = np.where(d1 < d2, np.clip(t1, 0, 1) * 0.5, 0.5 + np.clip(t2, 0, 3) * 0.5)
        mine = (np.sign(P0[:, 0]) == sg) & (d < best)
        best = np.where(mine, d, best)
        along = np.where(mine, a, along)
    on_arm = (best < 0.068) & (np.abs(P0[:, 0]) > 0.13) & (P0[:, 1] > 0.8)
    ch = np.where(on_arm, np.mod(np.clip(along, 0, 2) * 0.55, 0.06) / 0.06, np.mod(P0[:, 1] - hip_y, 0.075) / 0.075)
    return amt * np.sin(np.pi * ch) ** 0.8


def loose_top(path, pos, nrm, uv, bi, bw, tri, arms, hip_y, sh_y, seed, ease=0.0, fold=1.0, quilt=0.0, piv=None):
    """A shirt or jacket that hangs: subdivided, eased off the body, the sleeves
    opened into loose tubes round the arm, and folds: creases in the crook of the
    elbow, bunching at the cuffs, diagonal pulls from the armpits, and fabric
    gathering in rolls round the waist. `ease` stands it further off (an outer layer
    clears what's under it), `fold` scales the folds (a tee clings, a coat hangs),
    `quilt` puffs it out between quilting seams (a puffer jacket)."""
    P0, N0, UV, B, W, T = subdivide(pos, nrm, uv, bi, bw, tri)
    P = P0 + N0 * (0.009 + ease)
    y = P0[:, 1]
    on_arm = np.zeros(len(P0), bool)
    for side, (sh, el, wr) in arms.items():
        # arm vertices: closer to this arm's shoulder-elbow-wrist line than to the torso
        def seg_dist(a, b):
            ab = b - a
            t = np.clip(((P0 - a) @ ab) / (ab @ ab), 0, 1)
            return np.linalg.norm(P0 - (a + ab * t[:, None]), axis=1), t
        d1, t1 = seg_dist(sh + (el - sh) * 0.18, el)
        d2, t2 = seg_dist(el, wr)
        sel = (np.minimum(d1, d2) < 0.075) & (np.sign(P0[:, 0]) == side) & (np.abs(P0[:, 0]) > abs(sh[0]) * 0.75)
        if not sel.any():
            continue
        on_arm |= sel
        q = P0[sel]
        upper = (d1 < d2)[sel]
        ta = np.where(upper, t1[sel], t2[sel])
        a0 = np.where(upper[:, None], sh + (el - sh) * 0.18, el)
        a1 = np.where(upper[:, None], el, wr)
        ax = a0 + (a1 - a0) * ta[:, None]
        dirv = (a1 - a0) / np.linalg.norm(a1 - a0, axis=1, keepdims=True)
        d = q - ax
        d -= dirv * np.einsum("ij,ij->i", d, dirv)[:, None]
        r = np.linalg.norm(d, axis=1)
        dirr = d / np.maximum(r, 1e-6)[:, None]
        R = np.where(upper, 0.062, 0.052) + ease * 1.2
        newr = np.maximum(r + 0.009 + ease, r + (R - r) * 0.6)
        P[sel] = ax + dirr * newr[:, None]
        # distance along the whole arm, 0 at the shoulder .. 1 at the wrist
        al = np.where(upper, ta * 0.5, 0.5 + ta * 0.5)
        crook = np.clip(-dirr[:, 2], 0, 1)                       # the inside of the elbow faces forward
        elb = np.exp(-((al - 0.5) / 0.07) ** 2)
        cuff = np.clip((al - 0.82) / 0.18, 0, 1)
        f = elb * crook * 0.009 * np.sin(al * 2 * np.pi / 0.05 + dirr[:, 0] * 3.0)
        f += elb * 0.004 * np.sin(al * 2 * np.pi / 0.08)
        f += cuff * 0.008 * np.sin(al * 2 * np.pi / 0.035 + dirr[:, 1] * 2.5) + cuff * 0.005
        f += 0.003 * np.sin(al * 31.0 + np.arctan2(dirr[:, 1], dirr[:, 0]) * 3.0 + side)
        P[sel] += dirr * (f * fold)[:, None]
    # ---- the torso
    tor = ~on_arm
    q = P0[tor]
    n0 = N0[tor]
    side = np.sign(q[:, 0])
    ang = np.arctan2(q[:, 0], -q[:, 2])
    waist = np.clip(1.0 - np.abs(q[:, 1] - (hip_y + 0.09)) / 0.08, 0, 1)
    f = waist * (0.008 * np.sin(q[:, 1] * 2 * np.pi / 0.04 + np.sin(ang * 3.0) * 1.5) + 0.006)
    pit = np.clip(1.0 - np.abs(q[:, 1] - (sh_y - 0.14)) / 0.12, 0, 1) * np.clip((np.abs(q[:, 0]) - 0.07) / 0.06, 0, 1)
    f += pit * 0.006 * np.sin((np.abs(q[:, 0]) * 1.2 + q[:, 1]) * 2 * np.pi / 0.06)
    f += 0.0025 * np.sin(ang * 4.0 + q[:, 1] * 19.0)
    # the front hangs a little off the chest down to the belly (no cling under the pecs)
    belly = (q[:, 2] < 0) * np.clip((sh_y - 0.12 - q[:, 1]) / 0.2, 0, 1) * np.clip((q[:, 1] - hip_y) / 0.1, 0, 1)
    f += belly * 0.006
    P[tor] += n0 * (f * fold)[:, None]
    if quilt > 0.0 and piv is not None:
        P += N0 * quilt_bulge(P0, hip_y, piv, quilt)[:, None]
    return finish_garment(path, P, P0, N0, T, UV, B, W)


def hang_skirt(pos, nrm, uv, bi, bw, region, top_y, bot_y, open_at, opening, ease, flare, seed, parts, folds=8, rag=0.04):
    """Something that hangs from the hips as one piece round both legs (a coat's
    tails, a gown's skirt), instead of wrapping each thigh: rings of the body's own
    cross-section (both legs together) eased out and flaring toward the hem, soft
    vertical folds that deepen downward, a ragged hem, open at the front (a coat)
    or the back (a gown). Skinned to the hips at the top and more and more to each
    leg toward the hem (so it swings with the stride); textured by the nearest point
    on the body (so the fabric's pattern carries on); two-sided, so an open coat
    doesn't show daylight through its inside. Returns (P, N, UV, B, W, T)."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(seed)
    sel = np.where(region)[0]
    body = pos[sel]
    near_top = body[np.abs(body[:, 1] - top_y) < 0.04]
    cz = float(np.mean(near_top[:, 2])) if len(near_top) else 0.0
    NR, NA = 13, 56
    ys = np.linspace(top_y, bot_y, NR)
    bins = np.linspace(-np.pi, np.pi, NA + 1)
    Rk = np.zeros((NR, NA))
    for k, yk in enumerate(ys):
        b = body[np.abs(body[:, 1] - yk) < 0.035]
        if len(b) < 8:
            Rk[k] = Rk[k - 1] if k else 0.15
            continue
        th = np.arctan2(b[:, 0], -(b[:, 2] - cz))
        r = np.hypot(b[:, 0], b[:, 2] - cz)
        idx = np.clip(np.digitize(th, bins) - 1, 0, NA - 1)
        rm = np.zeros(NA)
        np.maximum.at(rm, idx, r)
        # (fill empty bins from their neighbours, round the circle)
        for _ in range(NA):
            z0 = rm == 0
            if not z0.any():
                break
            rm[z0] = np.maximum(np.roll(rm, 1), np.roll(rm, -1))[z0]
        # convex-ish: a skirt bridges the gap between the legs
        rm = np.maximum(rm, ndimage_max(rm, 5))
        Rk[k] = rm
    # it hangs: never pulled back in under the seat as it goes down
    for k in range(1, NR):
        Rk[k] = np.maximum(Rk[k], Rk[k - 1] * 0.985)
    Rk = (Rk + np.roll(Rk, 1, axis=1) + np.roll(Rk, -1, axis=1)) / 3.0
    a_mid = (bins[:-1] + bins[1:]) * 0.5
    if opening > 0.0:
        a_cols = np.linspace(open_at + opening * 0.5, open_at + 2 * np.pi - opening * 0.5, NA)
    else:
        a_cols = a_mid
    ph = rng.uniform(0, 2 * np.pi)
    P, U, B, W = [], [], [], []
    tk = np.linspace(0.0, 1.0, NR)
    hem_ragged = (rng.random(len(a_cols)) - 0.5) * rag
    hem_ragged = (hem_ragged + np.roll(hem_ragged, 1) + np.roll(hem_ragged, -1)) / 3.0
    for k in range(NR):
        for j, a in enumerate(a_cols):
            aw = np.mod(a + np.pi, 2 * np.pi) - np.pi
            rb = np.interp(aw, a_mid, Rk[k], period=2 * np.pi)
            rr = rb + ease + flare * tk[k] ** 1.3 + 0.012 * tk[k] * np.sin(aw * folds + ph + tk[k] * 1.5)
            yk = ys[k] + (hem_ragged[j] if k == NR - 1 else 0.0)
            P.append([rr * np.sin(aw), yk, cz - rr * np.cos(aw)])
    P = np.array(P)
    # skinning: the hips at the waist, then each leg (by side) toward the hem
    hips_i, ll_i, lr_i = parts.index("hips"), parts.index("leg_l"), parts.index("leg_r")
    for k in range(NR):
        for j in range(len(a_cols)):
            p = P[k * len(a_cols) + j]
            wl = 0.78 * tk[k] ** 0.9
            fl = float(np.clip(0.5 - p[0] / 0.11, 0.0, 1.0))
            B.append([hips_i, ll_i, lr_i, 0])
            W.append([1.0 - wl, wl * fl, wl * (1.0 - fl), 0.0])
    tree = cKDTree(body)
    _, ni = tree.query(P)
    U = uv[sel][ni]
    tris = []
    nc = len(a_cols)
    for k in range(NR - 1):
        for j in range(nc - (1 if opening > 0.0 else 0)):
            j2 = (j + 1) % nc
            a0, a1, b0, b1 = k * nc + j, k * nc + j2, (k + 1) * nc + j, (k + 1) * nc + j2
            tris += [(a0, b0, a1), (a1, b0, b1)]
    T = np.array(tris, int)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros_like(P)
    for i in range(3):
        np.add.at(N, T[:, i], fn)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    out_dir = np.stack([np.sin(np.arctan2(P[:, 0], -(P[:, 2] - cz))), np.zeros(len(P)), -np.cos(np.arctan2(P[:, 0], -(P[:, 2] - cz)))], 1)
    if np.mean(np.einsum("ij,ij->i", N, out_dir)) < 0:
        N = -N
        T = T[:, [0, 2, 1]]
    return two_sided(P, N, np.asarray(U), np.array(B, np.int32), np.array(W, np.float32), T)


def ndimage_max(a, size):
    from scipy import ndimage
    return ndimage.maximum_filter1d(a, size, mode="wrap")


def two_sided(P, N, U, B, W, T, inset=0.002):
    """The same surface again, facing inward (a hair inside), so it shows from both sides."""
    n = len(P)
    return (np.concatenate([P, P - N * inset]), np.concatenate([N, -N]), np.concatenate([U, U]),
            np.concatenate([B, B]), np.concatenate([W, W]), np.concatenate([T, T[:, [0, 2, 1]] + n]))


def cap_brim(pos, uv, head_sel, eye_y, head_c, part_i, rise=0.034):
    """A cap's peak: out from the brow line round the front of the head, longest at the
    middle, curving down at the sides. Skinned to the head; textured from the brow."""
    from scipy.spatial import cKDTree
    h = pos[head_sel]
    hc = np.asarray(head_c)
    band = h[np.abs(h[:, 1] - (eye_y + rise)) < 0.01]
    th = np.arctan2(band[:, 0] - hc[0], -(band[:, 2] - hc[2]))
    rr = np.hypot(band[:, 0] - hc[0], band[:, 2] - hc[2])
    cols = np.linspace(-1.2, 1.2, 19)
    P = []
    for a in cols:
        m = np.abs(th - a) < 0.12
        r0 = (rr[m].max() if m.any() else rr.max()) + 0.009
        L = 0.068 * np.cos(a * 0.75) ** 0.8
        for i, f in enumerate(np.linspace(0.0, 1.0, 5)):
            r = r0 + L * f
            y = eye_y + rise - 0.004 - (0.01 * f ** 1.4) - 0.016 * (a / 1.2) ** 2 * f
            P.append([hc[0] + r * np.sin(a), y, hc[2] - r * np.cos(a)])
    P = np.array(P)
    tris = []
    for j in range(len(cols) - 1):
        for i in range(4):
            a0, a1, b0, b1 = j * 5 + i, j * 5 + i + 1, (j + 1) * 5 + i, (j + 1) * 5 + i + 1
            tris += [(a0, a1, b0), (a1, b1, b0)]
    T = np.array(tris, int)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros_like(P)
    for i in range(3):
        np.add.at(N, T[:, i], fn)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    if np.mean(N[:, 1]) < 0:
        N, T = -N, T[:, [0, 2, 1]]
    _, ni = cKDTree(h).query(P)
    U = uv[head_sel][ni]
    B = np.tile(np.array([part_i, 0, 0, 0], np.int32), (len(P), 1))
    W = np.tile(np.array([1.0, 0, 0, 0], np.float32), (len(P), 1))
    return two_sided(P, N, U, B, W, T, inset=0.003)


def merge_mesh(*parts):
    """Concatenate (P, N, UV, B, W, T) meshes into one."""
    Ps, Ns, Us, Bs, Ws, Ts = [], [], [], [], [], []
    off = 0
    for (P, N, U, B, W, T) in parts:
        Ps.append(P); Ns.append(N); Us.append(U); Bs.append(B); Ws.append(W); Ts.append(np.asarray(T) + off)
        off += len(P)
    return (np.concatenate(Ps), np.concatenate(Ns), np.concatenate(Us), np.concatenate(Bs).astype(np.int32),
            np.concatenate(Ws).astype(np.float32), np.concatenate(Ts))


def eye_texture(path, S=256):
    """A living eye, for a front-on projection (centre = the pupil): white sclera with
    faint veins and a shadowed rim, a grey-blue iris with radial fibres, a darker
    limbal ring and a lighter collarette round the pupil, and a black pupil."""
    from PIL import Image
    y, x = np.mgrid[0:S, 0:S].astype(float)
    u = (x + 0.5) / S - 0.5
    v = (y + 0.5) / S - 0.5
    r = np.hypot(u, v)
    a = np.arctan2(v, u)
    rng = np.random.default_rng(7)
    IR, PR = 0.19, 0.07
    sclera = np.stack([0.86 - r * 0.25, 0.83 - r * 0.28, 0.8 - r * 0.28], -1)
    veins = np.clip(np.sin(a * 23 + np.sin(a * 7) * 2) * np.sin(a * 11 + 1.3) - 0.85, 0, 1) * np.clip((r - IR) / 0.2, 0, 1)
    sclera[..., 1:] -= veins[..., None] * 0.4
    fib = 0.5 + 0.5 * np.sin(a * 60 + rng.random() * 6) * np.sin(a * 37 + r * 40)
    t = np.clip((r - PR) / (IR - PR), 0, 1)
    iris = np.stack([0.32 + 0.1 * fib, 0.4 + 0.1 * fib, 0.46 + 0.1 * fib], -1) * (0.75 + 0.35 * (1 - t))[..., None]
    iris *= (1.0 - 0.55 * np.clip((t - 0.8) / 0.2, 0, 1))[..., None]               # the dark limbal ring
    iris += np.array([0.12, 0.1, 0.05]) * np.exp(-((t - 0.18) / 0.08) ** 2)[..., None]   # a warm collarette
    col = np.where((r < IR)[..., None], iris, sclera)
    edge = np.clip((r - IR + 0.006) / 0.012, 0, 1)                                   # soft iris edge
    col = iris * (1 - edge[..., None]) + sclera * edge[..., None] if False else np.where((np.abs(r - IR) < 0.006)[..., None], iris * 0.5 + sclera * 0.5, col)
    col = np.where((r < PR)[..., None], np.array([0.02, 0.02, 0.025]), col)
    hl = np.exp(-(((u + 0.05) ** 2 + (v + 0.05) ** 2) / 0.0004))                    # a catchlight
    col = col + hl[..., None] * 0.6
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(path)


def cfg_seed(variant):
    return sum(ord(c) for c in variant) * 7 + 3


class Noise3:
    def __init__(self, seed, res=64):
        self.g = np.random.default_rng(seed).random((res, res, res))
        self.res = res

    def __call__(self, p, freq):
        q = p * freq + 100.0
        i = np.floor(q).astype(int)
        f = q - i
        f = f * f * (3 - 2 * f)
        r = self.res
        out = 0.0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    out = out + self.g[(i[:, 0] + dx) % r, (i[:, 1] + dy) % r, (i[:, 2] + dz) % r] * w
        return out


def rodrigues(v, axis, ang):
    axis = axis / max(np.linalg.norm(axis), 1e-9)
    c, s_ = np.cos(ang), np.sin(ang)
    return v * c + np.cross(axis, v) * s_ + np.outer(v @ axis, axis) * (1 - c) if v.ndim == 2 else \
        v * c + np.cross(axis, v) * s_ + axis * np.dot(v, axis) * (1 - c)


HAND_BONES = ["fore", "hand"] + ["f%d_%d" % (f, k) for f in range(1, 6) for k in range(1, 4)]


def smooth_hand(P, tt, iters=14):
    """Taubin smoothing (no shrinking) of a hand's skin: the base mesh is lumpy at its
    own vertex spacing, which at arm's length reads as fuzz. Welded across the UV seams
    so they stay shut; the open edge at the forearm stays put. Returns the positions and
    smooth normals (the same on both sides of a seam)."""
    key = np.round(P * 1e5).astype(np.int64)
    _, wid, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1)
    Q = P[wid].copy()
    T = inv[tt]
    e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    es = np.sort(e, axis=1)
    ue, cnt = np.unique(es, axis=0, return_counts=True)
    fixed = np.zeros(len(Q), bool)
    fixed[ue[cnt == 1].reshape(-1)] = True          # the cut edge
    nb_i = np.concatenate([ue[:, 0], ue[:, 1]])
    nb_j = np.concatenate([ue[:, 1], ue[:, 0]])
    deg = np.bincount(nb_i, minlength=len(Q)).astype(float)
    for _ in range(iters):
        for lam in (0.55, -0.58):
            avg = np.zeros_like(Q)
            np.add.at(avg, nb_i, Q[nb_j])
            avg /= np.maximum(deg, 1)[:, None]
            step = (avg - Q) * lam
            step[fixed] = 0
            Q += step
    fn = np.cross(Q[T[:, 2]] - Q[T[:, 0]], Q[T[:, 1]] - Q[T[:, 0]])
    N = np.zeros_like(Q)
    for j in range(3):
        np.add.at(N, T[:, j], fn)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    return Q[inv], N[inv]


def export_hands(path, pos, uv, src, skin_tris, bi, piv, V_open, joint_open, W):
    """The first-person hands, rigged: for each side the forearm and hand of the skin
    (the triangles the "fore" part owns), open-handed, in metres from the elbow, with
    a skeleton (forearm, hand, three bones a finger) weighted by MakeHuman's own finger
    weights, and each finger joint's flex axis (the one curl_fingers() bends it about)
    plus the angles of the grip, so the game can pose any hold, the fist included."""
    out = {"bones": HAND_BONES, "grip": {}}
    T = np.array(skin_tris, int)
    for sd, bs in (("l", "L"), ("r", "R")):
        fi = PARTS.index("fore_" + sd)
        el = np.asarray(piv["fore_" + sd])
        tsel = T[(bi[T[:, 0], 0] == fi) | (bi[T[:, 1], 0] == fi) | (bi[T[:, 2], 0] == fi)]
        used = np.unique(tsel)
        used = used[src[used] >= 0]
        remap = -np.ones(len(pos), int)
        remap[used] = np.arange(len(used))
        tsel = tsel[(remap[tsel] >= 0).all(axis=1)]
        P = V_open[src[used]] - el
        tt = remap[tsel]
        P, N = smooth_hand(P, tt)
        # MakeHuman's weights onto the hand rig
        bw = np.zeros((len(V_open), len(HAND_BONES)))
        for bone, lst in W.items():
            if not bone.endswith("." + bs):
                continue
            b = bone.split(".")[0]
            if b.startswith("finger"):
                f, k = b[6:].split("-")
                j = HAND_BONES.index("f%s_%s" % (f, k))
            elif b.startswith(("metacarpal", "wrist")):
                j = 1
            else:
                j = 0
            for vi, w in lst:
                bw[vi, j] += w
        wv = bw[src[used]]
        empty = wv.sum(axis=1) < 1e-6
        wv[empty, 0] = 1.0                       # (anything unweighted rides the forearm)
        order = np.argsort(-wv, axis=1, kind="stable")[:, :4]
        ww = np.take_along_axis(wv, order, axis=1)
        ww /= np.maximum(ww.sum(axis=1, keepdims=True), 1e-9)
        J = lambda f, k: np.asarray(joint_open[f"{sd}-finger-{f}-{k}"])
        heads = {"fore": np.zeros(3), "hand": np.asarray(joint_open[f"{sd}-hand"]) - el}
        for f in range(1, 6):
            for k in range(1, 4):
                heads["f%d_%d" % (f, k)] = J(f, k) - el
        # the flex axes, as curl_fingers() computes them (on the open hand)
        across = J(2, 1) - J(5, 1)
        along = J(3, 4) - J(3, 1)
        n = np.cross(along, across)
        n /= np.linalg.norm(n)
        mid = np.mean([J(f, 1) for f in (2, 3, 4, 5)], axis=0)
        if np.dot(n, J(1, 4) - mid) < 0:
            n = -n
        axes = {}
        for f in range(1, 6):
            for k in range(1, 4):
                seg = J(f, k + 1) - J(f, k)
                bend = n if f > 1 else (n * 0.7 + (mid - J(1, 1)) / np.linalg.norm(mid - J(1, 1)) * 0.7)
                a = np.cross(seg, bend)
                axes["f%d_%d" % (f, k)] = (a / max(np.linalg.norm(a), 1e-9)).tolist()
        parent = {"fore": -1, "hand": 0}
        for f in range(1, 6):
            parent["f%d_1" % f] = 1
            parent["f%d_2" % f] = HAND_BONES.index("f%d_1" % f)
            parent["f%d_3" % f] = HAND_BONES.index("f%d_2" % f)
        out[sd] = {"pos": np.round(P, 5).reshape(-1).tolist(), "nrm": np.round(N, 4).reshape(-1).tolist(),
                   "uv": np.round(uv[used], 5).reshape(-1).tolist(), "tris": tt.reshape(-1).tolist(),
                   "bi": order.reshape(-1).tolist(), "bw": np.round(ww, 4).reshape(-1).tolist(),
                   "heads": {b: np.round(heads[b], 5).tolist() for b in HAND_BONES},
                   "parent": [parent[b] for b in HAND_BONES], "axes": axes,
                   "palm": (n).tolist(), "along": (along / np.linalg.norm(along)).tolist(),
                   "tips": {str(f): np.round(J(f, 4) - el, 5).tolist() for f in range(1, 6)}}
    # the grip's angles per finger joint (curl_fingers' ANG): the fist the game held before
    ANG = {1: (0.35, 0.45, 0.4), 2: (0.85, 1.0, 0.6), 3: (1.15, 1.35, 0.85), 4: (1.2, 1.4, 0.9), 5: (1.25, 1.4, 0.9)}
    out["grip"] = {"f%d_%d" % (f, k): ANG[f][k - 1] for f in range(1, 6) for k in range(1, 4)}
    # the hands' own texture UVs (hand_texture.py's uv_hand) only depend on these UVs and
    # triangles: keep them when those haven't changed, or the game falls back to the body skin
    try:
        old = json.load(open(path))
    except (OSError, ValueError):
        old = {}
    for sd in ("l", "r"):
        o = old.get(sd, {})
        if "uv_hand" in o and o.get("uv") == out[sd]["uv"] and o.get("tris") == out[sd]["tris"]:
            out[sd]["uv_hand"] = o["uv_hand"]
        else:
            print("hands: %s side has no uv_hand: run hand_texture.py (then live_texture.py)" % sd)
    json.dump(out, open(path, "w"), separators=(",", ":"))
    print("hands:", path, len(out["l"]["pos"]) // 3, "+", len(out["r"]["pos"]) // 3, "verts")


def curl_fingers(V, joint, W):
    """Close both hands into a grip (MakeHuman's rest pose, before the arms are
    reposed): each finger's three bones bend toward the palm, the index a little
    less (it lies along the trigger guard), the thumb across. Uses MakeHuman's
    finger weights, so the skin folds at the knuckles."""
    V = V.copy()
    ANG = {1: (0.35, 0.45, 0.4), 2: (0.85, 1.0, 0.6), 3: (1.15, 1.35, 0.85), 4: (1.2, 1.4, 0.9), 5: (1.25, 1.4, 0.9)}
    for sd, bs in (("l", "L"), ("r", "R")):
        J = lambda f, k: joint[f"{sd}-finger-{f}-{k}"]
        across = J(2, 1) - J(5, 1)
        along = J(3, 4) - J(3, 1)
        n = np.cross(along, across)
        n /= np.linalg.norm(n)
        mid = np.mean([J(f, 1) for f in (2, 3, 4, 5)], axis=0)
        if np.dot(n, J(1, 4) - mid) < 0:
            n = -n                                  # the palm faces the thumb
        for f in (1, 2, 3, 4, 5):
            for k in (1, 2, 3):
                # every vertex from this bone to the fingertip turns about this joint
                w = np.zeros(len(V))
                for kk in range(k, 4):
                    for vi, wt in W.get(f"finger{f}-{kk}.{bs}", []):
                        w[vi] += wt
                if not w.any():
                    continue
                piv = J(f, k).copy()
                seg = J(f, k + 1) - piv
                bend = n if f > 1 else (n * 0.7 + (mid - J(1, 1)) / np.linalg.norm(mid - J(1, 1)) * 0.7)
                axis = np.cross(seg, bend)
                if np.linalg.norm(axis) < 1e-6:
                    continue
                ang = ANG[f][k - 1]
                m = w > 0
                Vm = V[m] - piv
                V[m] = V[m] * (1 - w[m, None]) + (rodrigues(Vm, axis, ang) + piv) * w[m, None]
                for kk in range(k + 1, 5):
                    joint[f"{sd}-finger-{f}-{kk}"] = rodrigues(J(f, kk) - piv, axis, ang) + piv
    return V, joint


def make_stitches(V, groups, pos, body_tris, sh_y):
    """Black thread sewing the mouth shut (straight stitches across the lips with
    crossed ones between), and a sewn seam down the breastbone. Built on the
    skin's surface. Returns (verts, tris, lower-flag per vert: all False)."""
    pos = np.asarray(pos)
    T = np.array(body_tris, int)
    A, Bv, C = pos[T[:, 0]], pos[T[:, 1]], pos[T[:, 2]]
    E1, E2 = Bv - A, C - A
    H = V[sorted(groups["helper-upper-teeth"])]
    mouth_y = H[:, 1].min()                      # where the lips meet: the bottom of the upper teeth
    xw = (H[:, 0].max() - H[:, 0].min()) * 0.42

    def surface(x, y, tol=None):
        """Where a ray straight back from in front of the body at (x, y) first hits the skin."""
        o = np.array([x, y, -1.0])
        d = np.array([0.0, 0.0, 1.0])
        pv = np.cross(d, E2)
        det = np.einsum("ij,ij->i", E1, pv)
        ok = np.abs(det) > 1e-12
        inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
        tv = o - A
        u = np.einsum("ij,ij->i", tv, pv) * inv
        qv = np.cross(tv, E1)
        v = (qv @ d) * inv
        t = np.einsum("ij,ij->i", E2, qv) * inv
        hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0)
        if not hit.any():
            return None
        return o + d * t[hit].min() + np.array([0, 0, -0.0012])

    out_p, out_t = [], []

    def thread(a, b, r=0.0014):
        t = b - a
        L = np.linalg.norm(t)
        if L < 1e-5:
            return
        t /= L
        u = np.cross(t, [0, 0, 1.0])
        if np.linalg.norm(u) < 1e-3:
            u = np.cross(t, [1.0, 0, 0])
        u = u / np.linalg.norm(u) * r
        v = np.cross(t, u / r) * r
        ring = [u, v, -u, -v]
        bi = len(out_p)
        for e in (a, b):
            for o in ring:
                out_p.append(e + o)
        cen = (a + b) * 0.5
        for i in range(4):
            j = (i + 1) % 4
            for tri in ((bi + i, bi + j, bi + 4 + j), (bi + i, bi + 4 + j, bi + 4 + i)):
                pa, pb, pc = out_p[tri[0]], out_p[tri[1]], out_p[tri[2]]
                if np.dot(np.cross(pc - pa, pb - pa), (pa + pb + pc) / 3.0 - cen) < 0:
                    tri = (tri[0], tri[2], tri[1])
                out_t.append(tri)

    xs = np.linspace(-xw, xw, 9)
    pts = []
    for x in xs:
        top = surface(x, mouth_y + 0.011)
        bot = surface(x, mouth_y - 0.011)
        if top is not None and bot is not None:
            thread(top, bot)
            pts.append((top, bot))
    for (t0, b0), (t1, b1) in zip(pts[:-1], pts[1:]):
        thread(t0, b1, 0.0011)                   # crossed between them
    # a seam down the breastbone, crudely stitched
    ys = np.linspace(sh_y - 0.1, sh_y - 0.42, 14)
    prev = None
    for y in ys:
        c = surface(0.0, y, 0.006)
        if c is None:
            continue
        a = surface(-0.012, y + 0.006, 0.006)
        b = surface(0.012, y - 0.006, 0.006)
        if a is not None and b is not None:
            thread(a, b, 0.0011)
        if prev is not None:
            thread(prev, c, 0.0007)              # the cut it closes
        prev = c
    P = np.array(out_p) if out_p else np.zeros((0, 3))
    return P, out_t, np.zeros(len(P), bool)


def make_teeth(V, groups, variant, clean=False):
    """Individual teeth along the arch of the upper and lower teeth helpers
    (Godot coordinates, metres: y up, the face toward -z). Incisors, pointed canines, premolars; some broken short, some
    crooked, a few missing. Returns (verts, tris, lower-flag per vert)."""
    rng = np.random.default_rng(sum(ord(c) for c in variant) * 31 + 5)
    out_p, out_t, out_low = [], [], []
    out_uv = []
    for gname, lower in (("helper-upper-teeth", False), ("helper-lower-teeth", True)):
        H = V[sorted(groups[gname])]
        x0, x1 = H[:, 0].min(), H[:, 0].max()
        n = 12
        edges = np.linspace(x0, x1, n + 1)
        cs = []
        for i in range(n):
            m = (H[:, 0] >= edges[i]) & (H[:, 0] <= edges[i + 1])
            if not m.any():
                continue
            b = H[m]
            front = b[np.argmin(b[:, 2])]                     # the most forward point of this slice
            edge_y = b[:, 1].min() if not lower else b[:, 1].max()
            cs.append(np.array([(edges[i] + edges[i + 1]) * 0.5, edge_y, front[2]]))
        cs = np.array(cs)
        for i, c in enumerate(cs):
            if not clean and rng.random() < 0.08:
                continue                                       # missing
            k = abs(i - (len(cs) - 1) / 2.0) / ((len(cs) - 1) / 2.0)   # 0 at the middle, 1 at the back
            w = (edges[1] - edges[0]) * 0.86
            h = (0.0105 if k < 0.35 else (0.0115 if k < 0.55 else 0.008)) * (0.95 if lower else 1.0)
            if not clean and rng.random() < 0.15:
                h *= 0.55                                      # broken
            d = 0.0058
            tang = cs[min(i + 1, len(cs) - 1)] - cs[max(i - 1, 0)]
            tang[1] = 0
            tang /= max(np.linalg.norm(tang), 1e-6)
            fwd = np.cross(tang, [0, 1, 0])
            if fwd[2] > 0:
                fwd = -fwd
            up = np.array([0.0, 1.0, 0.0]) if not lower else np.array([0.0, -1.0, 0.0])
            tilt = rng.normal(0, 0.015 if clean else 0.08)
            ctr = c - fwd * d * 0.55
            root = ctr + up * 0.0015
            tip = ctr - up * h
            pointed = 0.35 < k < 0.55
            corners = []
            for e, sz in ((root, 1.0), (tip, 0.45 if pointed else 0.85)):
                for sx, sz2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    corners.append(e + tang * (w * 0.5 * sz * sx) + fwd * (d * 0.5 * sz * sz2) + tang * tilt * (0.0 if e is root else h))
            bi = len(out_p)
            out_p += corners
            out_low += [lower] * 8
            # (UV: tip 0 .. gum 1, and the tooth's own random value; a clean set is flagged
            # v = -1, plain enamel, and draws nothing more, so its teeth don't move)
            tr = rng.random() if not clean else -1.0
            out_uv += [(1.0, tr)] * 4 + [(0.0, tr)] * 4
            quads = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
            cen = np.mean(corners, axis=0)
            for q in quads:
                a_, b_, c_, d_ = [bi + j for j in q]
                for t in ((a_, b_, c_), (a_, c_, d_)):
                    pa, pb, pc = out_p[t[0]], out_p[t[1]], out_p[t[2]]
                    if np.dot(np.cross(pc - pa, pb - pa), (pa + pb + pc) / 3.0 - cen) < 0:
                        t = (t[0], t[2], t[1])
                    out_t.append(t)
    P = np.array(out_p) if out_p else np.zeros((0, 3))
    return P, out_t, np.array(out_low, bool), np.array(out_uv, float).reshape(-1, 2)


RECESS = 0.005        # how far the teeth's front sits behind the outer surface of the lips (m)


def fit_mouth(tpos, ttri, tlow, tuv, skin, rng):
    """Seat the teeth inside the mouth and give it an inside. MakeHuman's teeth sit
    flush with its lips once the snarl has drawn them back, so the whole set (both
    arches together, so they still meet) is moved back until the front teeth are a
    lip's thickness behind the lips' outer surface (measured in front of each one).
    Then a dark mouth behind them, so nothing shows through between the teeth: a
    curtain following the arch from the upper gum down to the lower, the top on the
    head and the bottom on the jaw (stretching when it opens), and a tongue lying
    behind the lower front teeth. Its vertices carry UV v 2 (the mouth) or 3 (the
    tongue) so the teeth shader colours them. Returns the teeth and the mouth, joined."""
    P = np.array(tpos, float)
    n_teeth = len(P) // 8
    need = []
    for i in range(n_teeth):
        q = P[i * 8:(i + 1) * 8]
        c = q.mean(axis=0)
        if abs(c[0]) > 0.012:
            continue                                   # only the front teeth: the lips are in front of them
        # behind both lips: the snarl draws the upper one up and the lower one down and back,
        # so whichever lip is further back decides (else the teeth stand proud of it)
        for lo_y, hi_y, rec in ((c[1], c[1] + 0.025, RECESS), (c[1] - 0.03, c[1], 0.003)):
            near = skin[(np.abs(skin[:, 0] - c[0]) < 0.007) & (skin[:, 1] > lo_y) & (skin[:, 1] < hi_y) & (skin[:, 2] < c[2] + 0.02)]
            if len(near):
                need.append(near[:, 2].min() + rec - q[:, 2].min())
    dz = max(0.0, max(need)) if need else 0.0
    P[:, 2] += dz
    print("teeth: moved %.1f mm back into the mouth" % (dz * 1000))
    # ---- the mouth behind them
    up = P[~np.repeat(np.asarray(tlow, bool)[::8], 8)] if len(P) else P
    lo = P[np.repeat(np.asarray(tlow, bool)[::8], 8)] if len(P) else P
    y_top = up[:, 1].max() + 0.004
    y_bot = lo[:, 1].min() - 0.004
    y_mid = (y_top + y_bot) * 0.5
    xs = np.linspace(P[:, 0].min() - 0.004, P[:, 0].max() + 0.004, 15)
    back = []
    for x in xs:
        m = np.abs(P[:, 0] - x) < 0.006
        back.append((P[m, 2].max() if m.any() else P[:, 2].max()) + 0.004)
    back = np.array(back)
    # the tongue: a dome on the floor of the mouth, highest at the back and sloping down to its
    # tip just behind the lower front teeth (its open side toward the throat, its top to you)
    lmid = lo[np.abs(lo[:, 0]) < 0.007]
    inc_back = lmid[:, 2].max() if len(lmid) else back.min()
    inc_top = lmid[:, 1].max() if len(lmid) else y_bot + 0.01
    T_RX, T_RZ, T_H = 0.017, 0.026, 0.008
    t_tip = inc_back + 0.003
    t_back = t_tip + T_RZ
    t_floor = inc_top - 0.007
    # the curtain behind it in the middle (else it stands in front of the tongue and hides it)
    back = np.where(np.abs(xs) < T_RX + 0.006, np.maximum(back, t_back + 0.003), back)
    back = np.maximum(back, np.convolve(np.pad(back, 1, mode="edge"), [1 / 3] * 3, mode="valid"))
    ys = np.linspace(y_top, y_bot, 7)
    MP, MUV, MT, MLOW = [], [], [], []
    for r, y in enumerate(ys):
        for c, x in enumerate(xs):
            bow = 0.006 * np.sin(np.pi * r / (len(ys) - 1))              # (the throat further back at the middle)
            MP.append([x, y, back[c] + bow])
            MUV.append([0.0, 2.0])
            MLOW.append(y < y_mid - 0.001)
    nc = len(xs)
    for r in range(len(ys) - 1):
        for c in range(nc - 1):
            a, b, d, e = r * nc + c, r * nc + c + 1, (r + 1) * nc + c, (r + 1) * nc + c + 1
            MT += [(a, b, d), (b, e, d)]
    # the tongue (see above): a quarter ellipsoid, its rim on the floor, its crown at the back
    base = len(MP)
    NU, NV = 9, 5
    for i in range(NV):
        for j in range(NU):
            a_ = np.pi * j / (NU - 1)
            bb = 0.5 * np.pi * i / (NV - 1)
            MP.append([np.cos(a_) * T_RX * np.cos(bb), t_floor + np.sin(bb) * T_H, t_back - np.sin(a_) * T_RZ * np.cos(bb)])
            MUV.append([0.0, 3.0])
            MLOW.append(True)
    for i in range(NV - 1):
        for j in range(NU - 1):
            a, b, d, e = base + i * NU + j, base + i * NU + j + 1, base + (i + 1) * NU + j, base + (i + 1) * NU + j + 1
            MT += [(a, d, b), (b, d, e)]
    MP = np.array(MP)
    # wind the mouth to face forward (out of the throat) and the tongue up
    MT = np.array(MT, int)
    fn = np.cross(MP[MT[:, 2]] - MP[MT[:, 0]], MP[MT[:, 1]] - MP[MT[:, 0]])
    is_t = np.array([MUV[t[0]][1] == 3.0 for t in MT])
    want = np.where(is_t[:, None], np.array([0.0, 1.0, 0.0]), np.array([0.0, 0.0, -1.0]))
    flip = np.einsum("ij,ij->i", fn, want) < 0
    MT[flip] = MT[flip][:, [0, 2, 1]]
    off = len(P)
    allP = np.concatenate([P, MP])
    allT = list(ttri) + [tuple(int(v) + off for v in t) for t in MT]
    allLow = np.concatenate([np.asarray(tlow, bool), np.array(MLOW, bool)])
    allUV = np.concatenate([np.asarray(tuv, float).reshape(-1, 2), np.array(MUV, float)])
    mid = np.zeros(len(allP))
    mid[off:off + len(ys) * nc] = [1.0 if abs(MP[i, 1] - y_mid) < (ys[0] - ys[1]) * 0.6 else 0.0 for i in range(len(ys) * nc)]
    return allP, allT, allLow, allUV, mid


def build(variant, mh, tdir, out):
    cfg = VARIANTS[variant]
    V, VT, F = load_obj(os.path.join(mh, "3dobjs", "base.obj"))
    # morph
    for name, wt in cfg["targets"] + cfg.get("face", SNARL):
        idx, dv = load_target(os.path.join(tdir, name + ".target.gz"))
        if len(idx):
            V[idx] += dv * wt
    # joints: the centre of each joint helper group
    joint = {}
    groups = {}
    for g, idx in F:
        groups.setdefault(g, set()).update(i for i, _ in idx)
    for g, s in groups.items():
        if g.startswith("joint-"):
            joint[g[6:]] = V[list(s)].mean(axis=0)
    # weights (MakeHuman bones -> game parts), per base vertex
    W = json.load(open(os.path.join(mh, "rigs", "default_weights.mhw")))["weights"]
    pw = np.zeros((len(V), len(PARTS)))
    armw = {"l": np.zeros(len(V)), "r": np.zeros(len(V))}
    forew = {"l": np.zeros(len(V)), "r": np.zeros(len(V))}
    legw = {"l": np.zeros(len(V)), "r": np.zeros(len(V))}
    for bone, lst in W.items():
        p = PARTS.index(part_of(bone))
        side = "l" if bone.endswith(".L") else ("r" if bone.endswith(".R") else None)
        b = bone.split(".")[0]
        for vi, w in lst:
            pw[vi, p] += w
            if side and b.startswith(("upperarm", "lowerarm", "wrist", "metacarpal", "finger")):
                armw[side][vi] += w
            if side and b.startswith(("lowerarm", "wrist", "metacarpal", "finger")):
                forew[side][vi] += w
            elif side and b.startswith("shoulder01"):
                armw[side][vi] += w * 0.6
            if side and b.startswith(("upperleg", "lowerleg", "foot", "toe")):
                legw[side][vi] += w
    V_open, joint_open = None, None
    if cfg.get("grip"):
        # keep an open-handed copy (for the rigged first-person hands), carried through
        # the same arm repose and conversion as the gripping body
        V_open = V.copy()
        joint_open = {k_: v_.copy() for k_, v_ in joint.items()}
        V, joint = curl_fingers(V, joint, W)
    # repose the arms: from MakeHuman's A-pose to hanging at the sides, the
    # upper arm first (about the shoulder), then the forearm (about the elbow)
    for side in ("l", "r"):
        sh = joint[f"{side}-shoulder"].copy()
        sx = np.sign(sh[0])
        R1 = rot_between(joint[f"{side}-elbow"] - sh, np.array([sx * cfg["arm_out"], -1.0, -0.06]))
        w = np.clip(armw[side], 0, 1)[:, None]
        V = V * (1 - w) + ((V - sh) @ R1.T + sh) * w
        for j in list(joint):
            if j.startswith(f"{side}-") and any(k in j for k in ("elbow", "hand", "finger")):
                joint[j] = (joint[j] - sh) @ R1.T + sh
        if V_open is not None:
            V_open = V_open * (1 - w) + ((V_open - sh) @ R1.T + sh) * w
            for j in list(joint_open):
                if j.startswith(f"{side}-") and any(k in j for k in ("elbow", "hand", "finger")):
                    joint_open[j] = (joint_open[j] - sh) @ R1.T + sh
        el = joint[f"{side}-elbow"].copy()
        R2 = rot_between(joint[f"{side}-hand"] - el, np.array([sx * cfg["arm_out"] * 0.6, -1.0, 0.12]))   # forearm a touch forward
        w = np.clip(forew[side], 0, 1)[:, None]
        V = V * (1 - w) + ((V - el) @ R2.T + el) * w
        for j in list(joint):
            if j.startswith(f"{side}-") and ("hand" in j or "finger" in j):
                joint[j] = (joint[j] - el) @ R2.T + el
        if V_open is not None:
            V_open = V_open * (1 - w) + ((V_open - el) @ R2.T + el) * w
            for j in list(joint_open):
                if j.startswith(f"{side}-") and ("hand" in j or "finger" in j):
                    joint_open[j] = (joint_open[j] - el) @ R2.T + el
    # bring the legs in under the hips (MakeHuman stands with its feet apart)
    for side in ("l", "r"):
        hp = joint[f"{side}-upper-leg"].copy()
        an = joint[f"{side}-ankle"]
        want = np.array([an[0] - hp[0], an[1] - hp[1], an[2] - hp[2]])
        want[0] = np.sign(hp[0]) * 0.12           # dm: the ankle just outside the hip
        R = rot_between(an - hp, want)
        w = np.clip(legw[side], 0, 1)[:, None]
        V = V * (1 - w) + ((V - hp) @ R.T + hp) * w
        for j in list(joint):
            if j.startswith(f"{side}-") and any(k in j for k in ("knee", "ankle", "foot")):
                joint[j] = (joint[j] - hp) @ R.T + hp
    # to Godot: decimetres -> metres, turned to face -Z (MakeHuman's left, +x, becomes -x)
    def conv(p):
        p = np.asarray(p, float)
        return np.stack([-p[..., 0], p[..., 1], -p[..., 2]], axis=-1) * 0.1
    V = conv(V)
    joint = {k: conv(v) for k, v in joint.items()}
    if V_open is not None:
        V_open = conv(V_open)
        joint_open = {k_: conv(v_) for k_, v_ in joint_open.items()}
    slim = cfg.get("slim", 1.0)
    if slim != 1.0:
        sq = np.array([slim, 1.0, slim])
        V = V * sq
        joint = {k: v * sq for k, v in joint.items()}
        if V_open is not None:
            V_open = V_open * sq
            joint_open = {k_: v_ * sq for k_, v_ in joint_open.items()}
    body_idx = sorted(groups["body"])
    lo = V[body_idx, 1].min()
    hi = V[body_idx, 1].max()
    k = cfg["height"] / (hi - lo)
    V = (V - np.array([0, lo, 0])) * k
    joint = {n: (p - np.array([0, lo, 0])) * k for n, p in joint.items()}
    if V_open is not None:
        V_open = (V_open - np.array([0, lo, 0])) * k
        joint_open = {n: (p - np.array([0, lo, 0])) * k for n, p in joint_open.items()}
    # the game's pivots
    piv = {
        "hips": joint["pelvis"], "chest": joint["pelvis"] + np.array([0, 0.1, 0]) * k * 0.95,
        "head": joint["head"], "jaw": joint["mouth"],
        "arm_l": joint["l-shoulder"], "fore_l": joint["l-elbow"], "arm_r": joint["r-shoulder"], "fore_r": joint["r-elbow"],
        "leg_l": joint["l-upper-leg"], "shin_l": joint["l-knee"], "leg_r": joint["r-upper-leg"], "shin_r": joint["r-knee"],
    }
    # split by (vertex, uv) so seams carry their own UVs; triangulate; surfaces: skin, teeth, eyes
    surf_of = {"body": 0, "helper-l-eye": 2, "helper-r-eye": 2}
    keymap = {}
    pos, uv, src = [], [], []
    tris = {0: [], 1: [], 2: []}
    for g, idx in F:
        if g not in surf_of:
            continue
        ids = []
        for vi, ti in idx:
            key = (vi, ti)
            if key not in keymap:
                keymap[key] = len(pos)
                pos.append(V[vi])
                uv.append(VT[ti] if ti >= 0 else (0.0, 0.0))
                src.append(vi)
            ids.append(keymap[key])
        for t in range(1, len(ids) - 1):
            tris[surf_of[g]].append((ids[0], ids[t + 1], ids[t]))      # Godot's front faces wind clockwise
    pos = np.array(pos, np.float32)
    uv = np.array(uv, np.float32)
    uv[:, 1] = 1.0 - uv[:, 1]
    src = np.array(src)
    # teeth: individual, along the arch of MakeHuman's teeth helpers
    n_body = len(pos)
    tuv = None
    tmid = None
    if cfg.get("sewn"):
        tpos, ttri, tlow = make_stitches(V, groups, pos, tris[0], piv["arm_l"][1])
    else:
        tpos, ttri, tlow, tuv = make_teeth(V, groups, variant, cfg.get("clean_teeth", False))
        if not cfg.get("clean_teeth"):
            skin_v = pos[np.unique(np.array(tris[0], int))]
            tpos, ttri, tlow, tuv, tmid = fit_mouth(tpos, ttri, tlow, tuv, skin_v, np.random.default_rng(cfg_seed(variant)))
    if len(tpos):
        base_i = len(pos)
        pos = np.concatenate([pos, tpos.astype(np.float32)])
        uv = np.concatenate([uv, (tuv if tuv is not None else np.zeros((len(tpos), 2))).astype(np.float32)])
        src = np.concatenate([src, -np.ones(len(tpos), int)])
        tris[1] = [tuple(int(x) + base_i for x in t) for t in ttri]
    # normals (area weighted, shared across UV seams via the base vertex)
    nb = np.zeros((len(V), 3))
    for s in tris:
        T = np.array(tris[s], int)
        if not len(T):
            continue
        a, b, c = pos[T[:, 0]], pos[T[:, 1]], pos[T[:, 2]]
        if s == 1:
            continue                         # the teeth get their own flat normals
        n = np.cross(c - a, b - a)
        for j in range(3):
            np.add.at(nb, src[T[:, j]], n)
    nrm = np.zeros((len(pos), 3))
    nrm[src >= 0] = nb[src[src >= 0]]
    if len(tpos):
        T = np.array(tris[1], int)
        a_, b_, c_ = pos[T[:, 0]], pos[T[:, 1]], pos[T[:, 2]]
        fn = np.cross(c_ - a_, b_ - a_)
        for j in range(3):
            np.add.at(nrm, T[:, j], fn)
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    # weights: the four strongest parts per vertex
    w = np.zeros((len(pos), len(PARTS)))
    w[src >= 0] = pw[src[src >= 0]]
    teeth_eyes = np.zeros(len(pos), bool)
    for s in (1, 2):
        for t in tris[s]:
            teeth_eyes[list(t)] = True
    # teeth and eyes ride rigidly on the head (lower teeth on the jaw)
    w[teeth_eyes] = 0
    w[teeth_eyes, PARTS.index("head")] = 1
    if cfg.get("sewn"):
        seam = np.zeros(len(pos), bool)
        seam[n_body:] = pos[n_body:, 1] < piv["head"][1] - 0.06
        w[seam] = 0
        w[seam, PARTS.index("chest")] = 1
    lower = np.zeros(len(pos), bool)
    if len(tpos):
        lower[n_body:] = tlow
    w[lower] = 0
    w[lower, PARTS.index("jaw")] = 1
    if tmid is not None:
        # the mouth's middle row: half on the head, half on the jaw (it stretches as it opens)
        mm = np.zeros(len(pos), bool)
        mm[n_body:] = tmid > 0.5
        w[mm] = 0
        w[mm, PARTS.index("head")] = 0.5
        w[mm, PARTS.index("jaw")] = 0.5
    empty = w.sum(axis=1) < 1e-6
    if empty.any():
        # anything unweighted: whichever pivot is nearest
        P = np.array([piv[p] for p in PARTS])
        near = np.argmin(np.linalg.norm(pos[empty][:, None, :] - P[None], axis=2), axis=1)
        w[np.where(empty)[0], near] = 1
    order = np.argsort(-w, axis=1, kind="stable")[:, :4]
    bw = np.take_along_axis(w, order, axis=1)
    bw /= np.maximum(bw.sum(axis=1, keepdims=True), 1e-9)
    bi = order.astype(np.int32)
    # write
    os.makedirs(out, exist_ok=True)
    allt = []
    counts = []
    for s in (0, 1, 2):
        T = np.array(tris[s], np.int32).reshape(-1)
        counts.append(len(T))
        allt.append(T)
    if cfg.get("small_nose"):
        # a smaller nose (the base shapes don't have nose targets here): everything in
        # front of the cheeks between the eyes and the upper lip is pulled back toward
        # the face and in toward the middle, fading out smoothly into the cheeks
        ex = (joint["l-eye"] + joint["r-eye"]) * 0.5
        ny0, ny1 = ex[1] - 0.062, ex[1] + 0.004
        # the cheeks' plane (the eyes sit back in their sockets: measured from the cheek
        # surface beside the nose, so the nose shrinks but still stands out of the face)
        cheek = (np.abs(np.abs(pos[:, 0]) - 0.035) < 0.008) & (np.abs(pos[:, 1] - (ex[1] - 0.035)) < 0.012) & (pos[:, 2] < ex[2] + 0.02)
        zb = float(np.min(pos[cheek, 2])) if cheek.any() else ex[2] - 0.015
        wy = np.clip((pos[:, 1] - ny0) / 0.012, 0, 1) * np.clip((ny1 - pos[:, 1]) / 0.012, 0, 1)
        wx = np.exp(-(pos[:, 0] / 0.03) ** 2)
        wz = np.clip((zb - pos[:, 2]) / 0.008, 0, 1)
        w = wy * wx * wz * (pos[:, 2] < ex[2] + 0.01)
        nk = cfg["small_nose"]
        pos[:, 2] = pos[:, 2] + (zb - pos[:, 2]) * (1.0 - nk) * 0.45 * w * (pos[:, 2] < zb)   # (it keeps most of its projection)
        pos[:, 0] = pos[:, 0] * (1.0 - (1.0 - nk) * 0.75 * w)
        pos[:, 1] = pos[:, 1] + (ex[1] - 0.03 - pos[:, 1]) * (1.0 - nk) * 0.25 * w
        # (normals: recomputed below from the reshaped surface)
        T = np.concatenate([np.asarray(t, np.int64).reshape(-1, 3) for t in allt if len(t)])
        fn = np.cross(pos[T[:, 1]] - pos[T[:, 0]], pos[T[:, 2]] - pos[T[:, 0]])
        nn = np.zeros_like(pos)
        for i in range(3):
            np.add.at(nn, T[:, i], fn)
        nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        if np.mean(np.einsum("ij,ij->i", nn, nrm)) < 0:
            nn = -nn
        sel = w > 0.0
        nrm[sel] = nn[sel]
    if not cfg.get("pupils"):
        # (a zombie's eyes are lit, not textured: their UVs just say which eye is which,
        # u 0.25 the left, 0.75 the right, so one can be gouged out: zskin is_eye)
        ev = np.unique(np.asarray(allt[2]))
        uv[ev, 0] = np.where(pos[ev, 0] < 0, 0.25, 0.75)
        uv[ev, 1] = 0.5
    if cfg.get("pupils"):
        # the eyes get their own UVs: a front-on projection centred on each eyeball, so a
        # drawn iris and pupil look straight ahead (eye_texture() paints them)
        ev = np.unique(np.asarray(allt[2]))
        for ej in (joint["l-eye"], joint["r-eye"]):
            sel = ev[np.sign(pos[ev, 0]) == np.sign(ej[0])]
            R = np.linalg.norm(pos[sel] - ej, axis=1).max()
            uv[sel, 0] = 0.5 + (pos[sel, 0] - ej[0]) / (2 * R)
            uv[sel, 1] = 0.5 - (pos[sel, 1] - ej[1]) / (2 * R)
        eye_texture(os.path.join(out, "eye_live.png"))
    write_zmesh(os.path.join(out, variant + ".zmesh"), pos, nrm, uv, bi, bw, allt)
    if V_open is not None:
        export_hands(os.path.join(out, variant + "_hands.json"), pos, uv, src, tris[0], bi, piv, V_open, joint_open, W)
    # ---- clothes: shells lifted off the skin (sharing its UVs and weights), cut to
    # shape, ragged at the hems and torn through in places
    main = bi[:, 0]
    P = {p: PARTS.index(p) for p in PARTS}
    yv = pos[:, 1]
    hip_y = piv["hips"][1]
    knee_y = piv["shin_l"][1]
    ankle_y = joint["l-ankle"][1]
    neck_y = piv["head"][1] - 0.075
    def dist_from(part):
        return np.linalg.norm(pos - piv[part], axis=1)
    nz = Noise3(cfg_seed(variant))
    n1 = nz(pos, 9.0)
    n2 = nz(pos * 1.7 + 3.1, 11.0)
    legs = np.isin(main, [P["hips"], P["leg_l"], P["leg_r"], P["shin_l"], P["shin_r"]])
    upper = np.isin(main, [P["chest"], P["hips"], P["arm_l"], P["arm_r"], P["fore_l"], P["fore_r"]])
    fore = np.isin(main, [P["fore_l"], P["fore_r"]])
    arm = np.isin(main, [P["arm_l"], P["arm_r"]])
    fore_d = np.minimum(dist_from("fore_l"), dist_from("fore_r"))
    arm_d = np.minimum(dist_from("arm_l"), dist_from("arm_r"))
    # for the new clothes: front/back (the body faces -Z), distance from the centre line,
    # the shoulder line, and a few zones where cloth stands further off (collar, cuffs, hood, a skirt's flare)
    xv = pos[:, 0]
    front = pos[:, 2] < piv["chest"][2]
    cf = np.abs(xv)
    sh_y = piv["arm_l"][1]
    torso = np.isin(main, [P["chest"], P["hips"]])
    collar = np.clip(1.0 - np.abs(yv - (neck_y - 0.01)) / 0.035, 0, 1) * torso
    hood = np.clip(1.0 - np.abs(yv - (neck_y - 0.035)) / 0.06, 0, 1) * torso * (~front) * np.clip(1.0 - cf / 0.13, 0, 1)
    cuff = (fore & (fore_d > 0.08) & (fore_d < 0.13)).astype(float) * 0.0 + np.clip(1.0 - np.abs(fore_d - 0.24) / 0.02, 0, 1) * fore
    skirt = np.clip((knee_y + 0.35 - yv) / 0.2, 0, 1) * legs
    eye_y = (joint["l-eye"][1] + joint["r-eye"][1]) * 0.5
    head_p = np.isin(main, [P["head"], P["jaw"]])
    head_front = pos[:, 2] < piv["head"][2]
    crew = (front & (cf < 0.055) & (yv > neck_y - 0.045)) | (~front & (cf < 0.05) & (yv > neck_y - 0.02))
    long_sl = ~(fore & (fore_d > 0.235))
    items = {
        "pants": dict(keep=legs & (yv > ankle_y + 0.01 + (n1 - 0.5) * 0.02) & (yv < hip_y + 0.1), off=0.007, holes=0.93),
        "pants_torn": dict(keep=legs & (yv > knee_y - 0.16 + (n1 - 0.5) * 0.12) & (yv < hip_y + 0.1), off=0.007, holes=0.86),
        # ---- tops (the old plain shirts are gone)
        # a ribbed tank top: no sleeves, a scoop neck front and back, wide armholes, a ragged hem
        "tank": dict(keep=torso & (yv > hip_y + 0.04 + (n1 - 0.5) * 0.05) & (yv < neck_y - 0.02)
                     & ~(front & (cf < 0.075) & (yv > sh_y - 0.09)) & ~(~front & (cf < 0.06) & (yv > sh_y - 0.03))
                     & ~((np.abs(xv) > 0.145) & (yv > sh_y - 0.13)), off=0.008, holes=0.9),
        # a flannel shirt worn open, the sleeves rolled to the forearm, the collar standing
        "flannel": dict(keep=upper & (yv > hip_y - 0.03 + (n1 - 0.5) * 0.03) & (yv < neck_y + 0.005)
                        & ~(fore & (fore_d > 0.11)) & ~(front & (cf < 0.028 + np.clip(yv - (sh_y - 0.16), 0, 1) * 0.35)),
                        off=0.013 + collar * 0.012 + cuff * 0.008, holes=0.96),
        # a hoodie: long sleeves to the wrist, a long hem, and the hood bunched up behind the neck
        "hoodie": dict(keep=upper & (yv > hip_y - 0.07) & (yv < neck_y + 0.02) & ~(fore & (fore_d > 0.25)),
                       off=0.016 + hood * 0.045 + cuff * 0.008, holes=0.985),
        # a work jacket, open down the front, heavy, a turned-up collar
        "jacket": dict(keep=upper & (yv > hip_y - 0.09) & (yv < neck_y + 0.012) & ~(fore & (fore_d > 0.245)) & ~(front & (cf < 0.026)),
                       off=0.02 + collar * 0.02 + cuff * 0.01, holes=0.98),
        # a hi-vis work vest: torso only, open front, standing well off the body
        "hivis": dict(keep=torso & (yv > hip_y - 0.02) & (yv < sh_y + 0.045) & ~(front & (cf < 0.04)) & ~((np.abs(xv) > 0.165) & (yv > sh_y - 0.15)),
                      off=0.027, holes=2.0),
        # a hospital gown: short sleeves, down to mid-thigh, open up the back
        # (its skirt hangs as one piece: gown_tails, below)
        "gown": dict(keep=(upper & ~fore & ~(arm & (arm_d > 0.12)) & (yv < neck_y - 0.015) & (yv > hip_y - 0.06))
                     & ~(~front & (cf < 0.035) & (yv > hip_y - 0.05)), off=0.013, holes=0.97),
        # ---- bottoms
        "shorts": dict(keep=legs & (yv > knee_y + 0.1 + (n1 - 0.5) * 0.03) & (yv < hip_y + 0.1), off=0.008, holes=0.95),
        # denim overalls: full legs, a bib up the chest, straps over the shoulders
        "overalls": dict(keep=(legs & (yv > ankle_y + 0.04 + (n1 - 0.5) * 0.03) & (yv < hip_y + 0.12))
                         | (torso & front & (cf < 0.11) & (yv < sh_y - 0.08))
                         | (torso & (np.abs(cf - 0.085) < 0.019) & (yv > hip_y + 0.08)), off=0.011 + torso * 0.012, holes=0.97),
        "shoes": dict(keep=np.isin(main, [P["shin_l"], P["shin_r"]]) & (yv < ankle_y + 0.05), off=0.006, holes=2.0),
        # ---- more of what people were wearing when it happened
        # base layers: a crew-neck T-shirt (sleeves to mid upper arm), a long-sleeved tee,
        # a collared shirt buttoned up (cuffs at the wrist)
        "tee": dict(keep=upper & ~fore & ~(arm & (arm_d > 0.14 + (n1 - 0.5) * 0.02)) & (yv > hip_y - 0.03 + (n1 - 0.5) * 0.025)
                    & (yv < neck_y - 0.004) & ~crew, off=0.008 + collar * 0.003, holes=0.97),
        "longsleeve": dict(keep=upper & long_sl & (yv > hip_y - 0.03 + (n1 - 0.5) * 0.025) & (yv < neck_y - 0.004) & ~crew,
                           off=0.008 + cuff * 0.004, holes=0.975),
        "shirt": dict(keep=upper & long_sl & (yv > hip_y - 0.05) & (yv < neck_y + 0.008) & ~(front & (cf < 0.022) & (yv > neck_y - 0.03)),
                      off=0.009 + collar * 0.01 + cuff * 0.005, holes=0.98),
        # a mid layer: a knitted jumper, long and heavy, ribbed at the neck, cuffs and hem
        "sweater": dict(keep=upper & ~(fore & (fore_d > 0.24)) & (yv > hip_y - 0.07) & (yv < neck_y - 0.002) & ~crew,
                        off=0.013 + collar * 0.004 + cuff * 0.004, holes=0.985),
        # outer layers: a quilted puffer jacket zipped to the chin, a quilted gilet, an overcoat
        # to the knees (its tails hang as one piece: coat_tails, below)
        "puffer": dict(keep=upper & ~(fore & (fore_d > 0.24)) & (yv > hip_y - 0.06) & (yv < neck_y + 0.03)
                       & ~(front & (cf < 0.012) & (yv > neck_y - 0.02)), off=0.022 + collar * 0.012, holes=0.995),
        "vest": dict(keep=torso & (yv > hip_y - 0.04) & (yv < neck_y + 0.02) & ~((np.abs(xv) > 0.15) & (yv > sh_y - 0.15))
                     & ~(front & (cf < 0.008)), off=0.026 + collar * 0.01, holes=2.0),
        "coat": dict(keep=upper & long_sl & (yv > hip_y - 0.1) & (yv < neck_y + 0.02) & ~(front & (cf < 0.03)),
                     off=0.021 + collar * 0.022 + cuff * 0.006, holes=0.99),
        # one-piece coveralls: a top with long sleeves and a zip, and legs (coveralls_legs)
        "coveralls": dict(keep=upper & long_sl & (yv > hip_y - 0.02) & (yv < neck_y + 0.006) & ~(front & (cf < 0.02) & (yv > neck_y - 0.035)),
                          off=0.011 + collar * 0.01, holes=0.985),
        "coveralls_legs": dict(keep=legs & (yv > ankle_y + 0.035 + (n1 - 0.5) * 0.02) & (yv < hip_y + 0.12), off=0.007, holes=0.98),
        # feet, head, neck, waist, hands
        "boots": dict(keep=np.isin(main, [P["shin_l"], P["shin_r"]]) & (yv < ankle_y + 0.16), off=0.011, holes=2.0),
        "beanie": dict(keep=head_p & ((yv > eye_y + 0.028) | (~head_front & (yv > eye_y - 0.025))), off=0.008, holes=2.0),
        "cap": dict(keep=head_p & (yv > eye_y + 0.032), off=0.0065, holes=2.0),
        "scarf": dict(keep=np.isin(main, [P["chest"], P["head"], P["jaw"]]) & (yv > neck_y - 0.045) & (yv < neck_y + 0.03) & (cf < 0.085)
                      & ~(front & (yv > neck_y + 0.004)), off=0.02 + (n1 - 0.5) * 0.012, holes=2.0),
        "belt": dict(keep=np.isin(main, [P["hips"], P["chest"], P["leg_l"], P["leg_r"]]) & (np.abs(yv - (hip_y + 0.075)) < 0.022),
                     off=0.021, holes=2.0),
        "gloves": dict(keep=fore & (fore_d > 0.235), off=0.0045, holes=2.0),
        # field dressings: round the left forearm, the brow and the right thigh, soaked through
        "bandage": dict(keep=((main == P["fore_l"]) & (dist_from("fore_l") > 0.07) & (dist_from("fore_l") < 0.19))
                        | (head_p & (np.abs(yv - (eye_y + 0.05)) < 0.02))
                        | ((main == P["leg_r"]) & (np.abs(yv - (knee_y + 0.2)) < 0.045)), off=0.006, holes=0.97),
    }
    if cfg.get("gear"):
        # a soldier's kit: a field jacket, cargo trousers, laced boots and a plate carrier
        chest_only = main == P["chest"]
        sh_y = piv["arm_l"][1]
        items = {
            "jacket": dict(keep=upper & (yv > hip_y - 0.02) & (yv < neck_y + 0.01) & ~(fore & (fore_d > 0.235)), off=0.011, holes=2.0),
            "cargo": dict(keep=legs & (yv > ankle_y + 0.015) & (yv < hip_y + 0.11), off=0.011, holes=2.0),   # down over the boot tops
            "boots": dict(keep=np.isin(main, [P["shin_l"], P["shin_r"]]) & (yv < ankle_y + 0.14), off=0.013, holes=2.0),
            "vest": dict(keep=chest_only & (yv > hip_y + 0.1) & (yv < sh_y - 0.01) & (np.abs(pos[:, 0]) < 0.17), off=0.032, holes=2.0),
        }
        # the balaclava is built as its own garment after the others (build_balaclava)
        eye_z = (joint["l-eye"][2] + joint["r-eye"][2]) * 0.5
        eye_y = (joint["l-eye"][1] + joint["r-eye"][1]) * 0.5
        lips_y = eye_y - 0.084
        bala = dict(
            region=np.isin(main, [P["head"], P["jaw"]]) | ((main == P["chest"]) & (yv > neck_y - 0.07) & (np.abs(pos[:, 0]) < 0.09)),
            holes=[(joint["l-eye"][0], joint["l-eye"][1] + 0.002, 0.024, 0.017), (joint["r-eye"][0], joint["r-eye"][1] + 0.002, 0.024, 0.017),
                   (0.0, lips_y, 0.017, 0.017)],            # the mouth: a circle, clear of the nose
            face=pos[:, 2] < eye_z + 0.04, head_c=np.array(piv["head"]) + np.array([0, 0.06, 0.0]),
            # the torch's strap: round the head above the brow at the front, rising toward the crown at the back
            strap=None)                                   # (no strap: the torch is on the carrier's shoulder)
    T0 = np.array(tris[0], int)
    if cfg.get("gear"):
        nt = build_balaclava(os.path.join(out, f"{variant}_balaclava.zmesh"), pos, nrm, bi, bw, T0, bala["region"], bala["holes"],
                             bala["face"], bala["head_c"], bala["strap"])
        print(f"{variant}: balaclava {nt} tris")
    LOOSE = {"cargo": "long", "pants": "long", "pants_torn": "torn", "shorts": "short", "coveralls_legs": "long"}
    TOPS = {"jacket", "flannel", "hoodie", "tank", "gown", "tee", "longsleeve", "shirt", "sweater", "puffer", "coat", "coveralls"}
    # layers: how far each stands off (base < mid < outer, so worn together they don't
    # cut through each other) and how much it folds (a tee clings, a coat hangs)
    EASE = {"tank": 0.0, "tee": 0.0, "longsleeve": 0.0, "shirt": 0.002, "gown": 0.004, "coveralls": 0.004,
            "sweater": 0.008, "hoodie": 0.008, "flannel": 0.012, "jacket": 0.016, "coat": 0.018, "puffer": 0.02}
    FOLD = {"tank": 0.5, "tee": 0.6, "longsleeve": 0.55, "shirt": 0.8, "sweater": 0.9, "puffer": 0.7, "coat": 1.2}
    QUILT = {"puffer": 0.012, "vest": 0.011}
    if not cfg.get("gear"):
        # what hangs as one piece from the hips: a gown's skirt (open up the back) and an
        # overcoat's tails (open down the front)
        hip_region = np.isin(main, [P["hips"], P["leg_l"], P["leg_r"]]) & (yv < hip_y + 0.05) & (yv > knee_y - 0.2)
        for name, args in {"gown_tails": dict(top_y=hip_y - 0.03, bot_y=knee_y + 0.13, open_at=np.pi, opening=0.55, ease=0.024, flare=0.05, rag=0.05),
                           "coat_tails": dict(top_y=hip_y - 0.06, bot_y=knee_y - 0.07, open_at=0.0, opening=0.5, ease=0.04, flare=0.05, rag=0.03)}.items():
            Pm, Nm, Um, Bm, Wm, Tm = hang_skirt(pos, nrm, uv, bi, bw, hip_region, args["top_y"], args["bot_y"], args["open_at"], args["opening"],
                                                args["ease"], args["flare"], cfg_seed(variant) + len(name), PARTS, rag=args["rag"])
            write_zmesh(os.path.join(out, f"{variant}_{name}.zmesh"), Pm, Nm, Um, Bm, Wm, [Tm.reshape(-1)])
    arms_axes = {s2: (np.array(joint[f"{n}-shoulder"]), np.array(joint[f"{n}-elbow"]), np.array(joint[f"{n}-hand"])) for s2, n in ((-1.0, "l"), (1.0, "r"))}
    legs_axes = {-1.0: (np.array(joint["l-upper-leg"]), np.array(joint["l-knee"]), np.array(joint["l-ankle"])),
                 1.0: (np.array(joint["r-upper-leg"]), np.array(joint["r-knee"]), np.array(joint["r-ankle"]))}
    for name, it in items.items():
        kp = it["keep"] & (n2 < it["holes"])
        sel = T0[kp[T0].all(axis=1)]
        if name in TOPS:
            used = np.unique(sel)
            remap = -np.ones(len(pos), int)
            remap[used] = np.arange(len(used))
            off = it["off"][used] if isinstance(it["off"], np.ndarray) else np.full(len(used), it["off"])
            # (collars, hoods, cuffs keep their extra stand-off: start from the item's own offset)
            nt = loose_top(os.path.join(out, f"{variant}_{name}.zmesh"), pos[used] + nrm[used] * (off - 0.009).clip(0)[:, None], nrm[used], uv[used],
                           bi[used], bw[used], remap[sel], arms_axes, hip_y, piv["arm_l"][1], cfg_seed(variant),
                           ease=EASE.get(name, 0.0), fold=FOLD.get(name, 1.0), quilt=QUILT.get(name, 0.0), piv=piv)
            continue
        if name in LOOSE:
            used = np.unique(sel)
            remap = -np.ones(len(pos), int)
            remap[used] = np.arange(len(used))
            nt = loose_trousers(os.path.join(out, f"{variant}_{name}.zmesh"), pos[used], nrm[used], uv[used], bi[used], bw[used],
                                remap[sel], legs_axes, hip_y, piv["leg_l"][1] - 0.05, ankle_y, knee_y, cfg_seed(variant), LOOSE[name])
            continue
        used = np.unique(sel)
        remap = -np.ones(len(pos), int)
        remap[used] = np.arange(len(used))
        off = it["off"][used] if isinstance(it["off"], np.ndarray) else it["off"]
        cp = pos[used] + nrm[used] * (off + (n1[used] - 0.5) * np.mean(off) * 0.6)[:, None]
        if name in QUILT:
            cp += nrm[used] * quilt_bulge(pos[used], hip_y, piv, QUILT[name])[:, None]
        if name in ("shoes", "boots"):
            cp[:, 1] = np.maximum(cp[:, 1], 0.0)
        if name == "cap":
            # the shell, and a peak out over the brow
            br = cap_brim(pos, uv, head_p, eye_y, np.array(piv["head"]) + np.array([0, 0.06, 0.0]), P["head"])
            Pm, Nm, Um, Bm, Wm, Tm = merge_mesh((cp, nrm[used], uv[used], bi[used], bw[used], remap[sel]), br)
            write_zmesh(os.path.join(out, f"{variant}_{name}.zmesh"), Pm, Nm, Um, Bm, Wm, [Tm.reshape(-1)])
            continue
        write_zmesh(os.path.join(out, f"{variant}_{name}.zmesh"), cp, nrm[used], uv[used], bi[used], bw[used], [remap[sel].reshape(-1)])
    meta = {"parts": PARTS, "parent": PARENT, "pivots": {p: [round(float(x), 5) for x in piv[p]] for p in PARTS},
            "eyes": [[round(float(x), 5) for x in joint[e]] for e in ("l-eye", "r-eye")],
            "mouth": [round(float(x), 5) for x in joint["mouth"]], "height": cfg["height"]}
    if cfg.get("grip"):
        # where each curled hand holds things: the wrist, the centre of the fist
        # (where a handle passes) and the handle's axis (little finger -> index)
        R3 = lambda v: [round(float(x), 5) for x in v]
        for sd in ("l", "r"):
            fist = np.mean([joint[f"{sd}-finger-{f}-2"] for f in (2, 3, 4, 5)], axis=0) * 0.5 + np.mean([joint[f"{sd}-finger-{f}-1"] for f in (2, 3, 4, 5)], axis=0) * 0.5
            ax = joint[f"{sd}-finger-2-1"] - joint[f"{sd}-finger-5-1"]
            meta["hand_" + sd] = {"wrist": R3(joint[f"{sd}-hand"]), "fist": R3(fist), "axis": R3(ax / np.linalg.norm(ax))}
    json.dump(meta, open(os.path.join(out, variant + ".json"), "w"), indent=1)
    # an OBJ (Godot coordinates) for baking and previews
    with open(os.path.join(out, variant + ".obj"), "w") as f:
        for p in pos:
            f.write("v %.5f %.5f %.5f\n" % tuple(p))
        for t in uv:
            f.write("vt %.5f %.5f\n" % (t[0], 1.0 - t[1]))
        for s, name in ((0, "skin"), (1, "teeth"), (2, "eyes")):
            f.write(f"g {name}\nusemtl {name}\n")
            for a, b, c in tris[s]:
                f.write("f %d/%d %d/%d %d/%d\n" % (a + 1, a + 1, c + 1, c + 1, b + 1, b + 1))
    print(f"{variant}: {len(pos)} verts, {sum(counts) // 3} tris, scale {k:.4f}")


if __name__ == "__main__":
    mh, tdir, out = sys.argv[1:4]
    for v in (sys.argv[4:] or list(VARIANTS)):
        build(v, mh, tdir, out)
