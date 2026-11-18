#!/usr/bin/env python3
"""
Where the zombies' faces can be damaged: two masks over the body's texture atlas
(the same UV layout for every body type), painted from the walker's rest pose.
The skin shader (zskin, has_face) reads them in both stages: it caves the
surface in (vertex) and colours it (fragment), per zombie, by the amounts in
its instance uniforms face_a / face_b. So one shared mesh can be a dozen
different ruined faces.

  face_a.png  R  nose: how far each point stands proud of the cheeks (the nose
                  caves in to a dark nasal cavity)
              G  lips (torn away: raw gums round the teeth)
              B  the lower face's weight on the jaw (when the jaw is torn off, the
                  skin left stretched over the hole is raw meat)
              A  a patch of scalp, upper left (scalped: bare skull, a bloody rim)
  face_b.png  R  left eye socket   G  right eye socket   (gouged: an empty hole)
              B  a tear through the left cheek, from the mouth corner back
              A  the right ear: how far each point stands out from the head (torn off)

    python3 tools/zbuild/face_masks.py   (after mh_build.py has written walker.zmesh)
"""
import json
import os
import struct

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ZOMB = os.path.join(HERE, "..", "..", "assets", "zombies")
S = 1024
PARTS = ["hips", "chest", "head", "jaw", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]


def read_zmesh(path):
    b = open(path, "rb").read()
    nv, c0, c1, c2, _ = struct.unpack_from("<5i", b, 4)
    off = 24
    pos = np.frombuffer(b, "<f4", nv * 3, off).reshape(-1, 3).astype(float); off += nv * 12
    nrm = np.frombuffer(b, "<f4", nv * 3, off).reshape(-1, 3).astype(float); off += nv * 12
    uv = np.frombuffer(b, "<f4", nv * 2, off).reshape(-1, 2).astype(float); off += nv * 8
    bi = np.frombuffer(b, "<i4", nv * 4, off).reshape(-1, 4); off += nv * 16
    bw = np.frombuffer(b, "<f4", nv * 4, off).reshape(-1, 4).astype(float); off += nv * 16
    T0 = np.frombuffer(b, "<i4", c0, off).reshape(-1, 3)
    return pos, nrm, uv, bi, bw, T0


def raster(attr, uv, T):
    """Interpolate a per-vertex attribute (n, k) over the skin's triangles in UV space."""
    k = attr.shape[1]
    out = np.zeros((S, S, k))
    cov = np.zeros((S, S), bool)
    for t in T:
        q = uv[t] * S - 0.5
        x0, y0 = np.floor(q.min(0)).astype(int)
        x1, y1 = np.ceil(q.max(0)).astype(int)
        x0, y0, x1, y1 = max(x0 - 1, 0), max(y0 - 1, 0), min(x1 + 1, S - 1), min(y1 + 1, S - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        v0, v1 = q[1] - q[0], q[2] - q[0]
        den = v0[0] * v1[1] - v1[0] * v0[1]
        if abs(den) < 1e-12:
            continue
        px, py = xs - q[0][0], ys - q[0][1]
        l1 = (px * v1[1] - v1[0] * py) / den
        l2 = (v0[0] * py - px * v0[1]) / den
        l0 = 1 - l1 - l2
        m = (l0 >= -0.03) & (l1 >= -0.03) & (l2 >= -0.03)
        if not m.any():
            continue
        L = np.stack([l0[m], l1[m], l2[m]], 1)
        out[ys[m], xs[m]] = L @ attr[t]
        cov[ys[m], xs[m]] = True
    # bleed past the island edges (filtering never pulls in garbage)
    _, idx = ndimage.distance_transform_edt(~cov, return_indices=True)
    return out[idx[0], idx[1]], cov


def splat(img, V, uv, verts, pos):
    """The texel each vertex's displacement is read from (zskin's vertex stage reads the one
    texel under the UV, texelFetch, not filtered) set to that vertex's own value: copies of one
    vertex on either side of a UV seam (the mouth corners, between the lips' islands) then move
    exactly alike and the seam can't open. (Two vertices in one texel: their mean.)"""
    acc = np.zeros_like(img)
    cnt = np.zeros(img.shape[:2])
    xs = np.clip(np.floor(uv[verts, 0] * S).astype(int), 0, S - 1)
    ys = np.clip(np.floor(uv[verts, 1] * S).astype(int), 0, S - 1)
    np.add.at(acc, (ys, xs), V[verts])
    np.add.at(cnt, (ys, xs), 1)
    m = cnt > 0
    out = img.copy()
    out[m] = acc[m] / cnt[m][:, None]
    # a tiny island (the inner lips) packs several vertices into one texel, so they read their
    # mean, not their own: their copies across the seam are given that same value in their own
    # texels (where those are theirs alone), so both sides still match
    key = np.round(pos[verts] * 1e5).astype(np.int64)
    _, grp = np.unique(key, axis=0, return_inverse=True)
    grp = grp.ravel()
    order = np.argsort(grp, kind="stable")
    bounds = np.flatnonzero(np.diff(grp[order])) + 1
    for ids in np.split(order, bounds):
        if len(ids) < 2:
            continue
        c = cnt[ys[ids], xs[ids]]
        if c.max() < 2:
            continue
        k = ids[int(np.argmax(c))]
        val = out[ys[k], xs[k]].copy()
        for i in ids:
            if cnt[ys[i], xs[i]] == 1:
                out[ys[i], xs[i]] = val
    return out


def main():
    pos, nrm, uv, bi, bw, T0 = read_zmesh(os.path.join(ZOMB, "walker.zmesh"))
    meta = json.load(open(os.path.join(ZOMB, "walker.json")))
    eyes = np.array(meta["eyes"])
    ey = eyes[:, 1].mean()
    head = np.array(meta["pivots"]["head"])
    skin_v = np.unique(T0)
    sp = pos[skin_v]
    rng = np.random.default_rng(11)
    # ---- landmarks from the mesh itself
    face = (np.abs(sp[:, 0]) < 0.08) & (sp[:, 1] > ey - 0.12) & (sp[:, 1] < ey + 0.06) & (sp[:, 2] < head[2])
    fp = sp[face]
    # the mouth: the gap between the lips at the middle of the face
    mid = fp[np.abs(fp[:, 0]) < 0.006]
    ys = np.sort(mid[(mid[:, 1] < ey - 0.06) & (mid[:, 1] > ey - 0.12), 1])
    gaps = np.diff(ys)
    gi = int(np.argmax(gaps)) if len(gaps) else 0
    mouth_y = (ys[gi] + ys[gi + 1]) * 0.5 if len(gaps) else ey - 0.085
    gap = (ys[gi + 1] - ys[gi]) if len(gaps) else 0.01       # (the snarl leaves it open)
    # the cheeks' plane, row by row (front-most skin just beside the nose)
    rows = np.linspace(ey - 0.08, ey + 0.02, 21)
    cheek_z = []
    for y in rows:
        m = (np.abs(np.abs(fp[:, 0]) - 0.034) < 0.006) & (np.abs(fp[:, 1] - y) < 0.006)
        cheek_z.append(fp[m, 2].min() if m.any() else head[2] - 0.08)
    cheek_z = np.array(cheek_z)
    # the side of the head behind the right ear
    behind = sp[(sp[:, 0] > 0.04) & (np.abs(sp[:, 1] - (ey - 0.015)) < 0.012) & (sp[:, 2] > head[2] + 0.028) & (sp[:, 2] < head[2] + 0.04)]
    side_x = behind[:, 0].max() if len(behind) else 0.07
    print("mouth %.3f  side %.3f  cheek z %.3f..%.3f" % (mouth_y, side_x, cheek_z.min(), cheek_z.max()))

    # ---- per vertex values
    n = len(pos)
    x, y, z = pos[:, 0], pos[:, 1], pos[:, 2]
    front = z < head[2] - 0.02
    A = np.zeros((n, 4))
    B = np.zeros((n, 4))
    # nose: protrusion in front of the cheeks' plane, in a box round the nose
    cz = np.interp(y, rows, cheek_z)
    prot = np.clip(cz - z, 0, None)
    box = (np.abs(x) < 0.026) & (y > ey - 0.068) & (y < ey + 0.006) & front
    edge = np.clip((0.026 - np.abs(x)) / 0.008, 0, 1) * np.clip((y - (ey - 0.068)) / 0.008, 0, 1)
    A[:, 0] = np.where(box, np.clip(prot / 0.026, 0, 1) * 0.85 + 0.15 * (prot > 0.001), 0) * edge
    # lips: an ellipse round the mouth, on the front of the face (tall enough to take in both
    # lips whole, from the open gap between them out to their outer edges)
    e = (x / 0.036) ** 2 + ((y - mouth_y) / (gap * 0.5 + 0.017)) ** 2
    A[:, 1] = np.where(front & (z < cz + 0.012), np.clip((1 - e) * 2.2, 0, 1), 0)
    # the jaw's weight (from the mesh's own skinning)
    wj = np.zeros(n)
    for k in range(4):
        wj += np.where(bi[:, k] == PARTS.index("jaw"), bw[:, k], 0.0)
    A[:, 2] = np.clip(wj * 1.4, 0, 1)
    # scalp: a ragged patch on the upper left of the skull
    hc = head + np.array([0, 0.055, 0.01])
    d = pos - hc
    dn = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    cdir = np.array([-0.55, 0.78, 0.3])
    cdir /= np.linalg.norm(cdir)
    ang = np.arccos(np.clip(dn @ cdir, -1, 1))
    wob = 0.06 * np.sin(np.arctan2(dn[:, 2], dn[:, 0]) * 5 + 1.3) + 0.04 * np.sin(np.arctan2(dn[:, 1], dn[:, 0]) * 9)
    onhead = (bi[:, 0] == PARTS.index("head")) & (y > ey + 0.01)
    A[:, 3] = np.where(onhead, np.clip((0.62 + wob - ang) / 0.09, 0, 1), 0)
    # eye sockets
    for k, (ex, eyy, ez) in enumerate(eyes):
        e = ((x - ex) / 0.025) ** 2 + ((y - eyy - 0.002) / 0.019) ** 2
        B[:, k] = np.where(front & (z < ez + 0.03), np.clip((1 - e) * 2.0, 0, 1), 0)
    # the torn left cheek: a ragged gash from the mouth corner back toward the ear
    a = np.array([-0.028, mouth_y + 0.002])
    b = np.array([-0.066, mouth_y + 0.016])
    ab = b - a
    tt = np.clip(((np.stack([x, y], 1) - a) @ ab) / (ab @ ab), 0, 1)
    dd = np.linalg.norm(np.stack([x, y], 1) - (a + tt[:, None] * ab), axis=1)
    wid = 0.0085 * (1 - 0.35 * tt) + 0.0025 * np.sin(tt * 23 + 1.0)
    B[:, 2] = np.where((x < -0.015) & (z < head[2] + 0.01) & (bi[:, 0] != PARTS.index("chest")), np.clip((wid - dd) / 0.004, 0, 1), 0)
    # the right ear: how far it stands out from the side of the head
    ear = (x > side_x - 0.002) & (np.abs(y - (ey - 0.012)) < 0.038) & (z > head[2] - 0.035) & (z < head[2] + 0.028)
    B[:, 3] = np.where(ear, np.clip((x - (side_x - 0.002)) / 0.02, 0, 1) * 0.85 + 0.15, 0)
    # ---- to the atlas
    for name, V in (("face_a.png", A), ("face_b.png", B)):
        img, cov = raster(V, uv, T0)
        img = splat(img, V, uv, skin_v, pos)
        img = np.clip(img, 0, 1)
        Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(ZOMB, name))
        print("wrote", name, ["%.0f texels" % (img[..., c] > 0.05).sum() for c in range(4)])


if __name__ == "__main__":
    main()
