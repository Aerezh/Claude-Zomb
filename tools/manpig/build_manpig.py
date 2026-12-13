#!/usr/bin/env python3
"""
THE MAN PIG's game asset, rebuilt from the project owner's source rig.

Input: --src DIR (required), the folder holding the owner's rigged_actorcore.glb (not in the repo):
gltfpack output (EXT_meshopt_compression + KHR_mesh_quantization) that Godot 4.7 refuses. Steps:
  1. tools/manpig/meshopt_decode.py turns it into a plain glTF (15,768 vertices, 19,344 triangles, one skinned
     mesh, a 78-joint skin, a 2048x2048 JPEG albedo).
  2. Blender (the bpy module, run headless) imports it and builds three skinned meshes on the one armature:
       manpig_lod0    ~8,000 triangles  (drawn within 30 m)
       manpig_far     ~2,200 triangles  (drawn past 30 m; same extent as LOD0, checked per body region)
       manpig_shadow  ~700 triangles    (shadow caster only)
     each a Decimate (collapse) of the source, weights limited to 4 per vertex and normalised.
  3. The albedo is reduced to 1024x1024 and dirtied for the slaughterhouse: grime in the creases (per-vertex
     ambient occlusion), filth on the feet, shins, knees and knuckles, blood round the mouth and tusks running
     down the throat and chest, blood on the hands and forearms, splashes over the body. Every mask is computed
     in 3D on the rest-pose surface (vertex attributes and 3D noise, rasterised into the UV atlas), so the
     atlas's ~600 islands show no seams. The alpha channel is the WET mask the shader turns into sheen
     (fresh blood and the mouth wet, filth damp, skin a faint sweat).
  4. Writes <out>/manpig.glb (armature + the three meshes, no materials, no animation: scripts/manpig_model.gd
     gives it shaders/manpig.gdshader) and <out>/manpig_albedo.png, plus a report (build_report.json in --work).

The animation library (manpig_anims.res) is built separately by tools/manpig/build_anims.gd from the clip GLBs in
tools/manpig/anim/ (see tools/manpig/README.md).

Usage:  python3 -I -B tools/manpig/build_manpig.py --src DIR [--out DIR] [--work DIR]
        (then import in Godot: godot --headless --path . --import)
Deterministic: fixed seeds only.
"""
import json
import math
import os
import struct
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
DEF_OUT = os.path.join(REPO, "assets", "enemies", "manpig")

TEX = 1024
TARGETS = {"manpig_lod0": 8000, "manpig_far": 2200, "manpig_shadow": 700}
SEED = 1337


def arg(name, default):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


# ------------------------------------------------------------ glb helpers (no bpy)

def glb_image_bytes(path):
    with open(path, "rb") as f:
        data = f.read()
    off = 12
    js = binc = None
    while off < len(data):
        ln, typ = struct.unpack_from("<II", data, off)
        chunk = data[off + 8:off + 8 + ln]
        if typ == 0x4E4F534A:
            js = json.loads(chunk.decode("utf-8"))
        elif typ == 0x004E4942:
            binc = chunk
        off += 8 + ln
    img = js["images"][0]
    bv = js["bufferViews"][img["bufferView"]]
    o = bv.get("byteOffset", 0)
    return binc[o:o + bv["byteLength"]]


# ------------------------------------------------------------ 3D value noise

def _hash(ix, iy, iz, seed):
    import numpy as np
    h = (ix.astype(np.int64) * 73856093) ^ (iy.astype(np.int64) * 19349663) ^ (iz.astype(np.int64) * 83492791) ^ seed
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float64) / float(0xFFFFFF)


def vnoise(p, seed=0):
    """Smooth value noise in [0, 1] at points p (N, 3)."""
    import numpy as np
    pi = np.floor(p)
    f = p - pi
    f = f * f * (3.0 - 2.0 * f)
    i = pi.astype(np.int64)
    out = np.zeros(len(p))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm(p, freq, octaves=4, seed=0, gain=0.5):
    import numpy as np
    s = np.zeros(len(p))
    a = 1.0
    norm = 0.0
    for o in range(octaves):
        s += a * vnoise(p * freq * (2.0 ** o), seed + 101 * o)
        norm += a
        a *= gain
    return s / norm


def smooth(e0, e1, x):
    import numpy as np
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------ the build

def main():
    if "--src" not in sys.argv:
        sys.exit("usage: build_manpig.py --src <folder with rigged_actorcore.glb> [--out DIR] [--work DIR]")
    src = os.path.abspath(arg("--src", ""))
    out = os.path.abspath(arg("--out", DEF_OUT))
    work = os.path.abspath(arg("--work", tempfile.mkdtemp(prefix="manpig_build_")))
    os.makedirs(out, exist_ok=True)
    os.makedirs(work, exist_ok=True)
    t0 = time.time()
    dec = os.path.join(work, "manpig_decoded.glb")
    subprocess.run([sys.executable, "-I", "-B", os.path.join(HERE, "meshopt_decode.py"),
                    os.path.join(src, "rigged_actorcore.glb"), dec], check=True, cwd=work)

    import numpy as np
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from PIL import Image
    import io

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    bpy.ops.import_scene.gltf(filepath=dec, merge_vertices=True)   # welded: the ~600 UV islands stay one surface,
                                                                     # so decimation opens no cracks between them
    for ob in list(bpy.data.objects):
        if ob.type == "MESH" and ob.parent is None:          # the importer's bone display shape
            bpy.data.objects.remove(ob, do_unlink=True)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    src_ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
    me = src_ob.data
    report = {"source_tris": len(me.polygons), "source_verts": len(me.vertices)}

    # ---------------- per-vertex attributes (rest pose, Blender axes: +Y forward, +Z up, unscaled)
    nv = len(me.vertices)
    P = np.zeros(nv * 3)
    me.vertices.foreach_get("co", P)
    P = P.reshape(nv, 3)
    N = np.zeros(nv * 3)
    me.vertices.foreach_get("normal", N)
    N = N.reshape(nv, 3)
    gname = {g.index: g.name for g in src_ob.vertex_groups}

    def wsum(pred):
        w = np.zeros(nv)
        for v in me.vertices:
            for g in v.groups:
                if pred(gname[g.group]):
                    w[v.index] += g.weight
        return w

    fing = ("Thumb", "Index", "Mid", "Ring", "Pinky")
    hand_w = wsum(lambda n: n.endswith("_Hand") or any(k in n for k in fing))
    fore_w = wsum(lambda n: n.endswith("_Forearm"))
    upper_w = wsum(lambda n: n.endswith("_Upperarm"))
    foot_w = wsum(lambda n: n.endswith("_Foot") or n.endswith("_ToeBase"))
    calf_w = wsum(lambda n: n.endswith("_Calf"))
    head_w = wsum(lambda n: n == "Head")
    chest_w = wsum(lambda n: n in ("Spine02", "Spine01") or n.endswith("_Clavicle"))
    tip_w = wsum(lambda n: any(k in n for k in fing) and n.endswith("3"))
    mid_w = wsum(lambda n: any(k in n for k in fing) and n.endswith("2"))
    toe_w = wsum(lambda n: n.endswith("_ToeBase"))

    # source albedo, per-vertex sample (for the tusk landmark)
    src_img = Image.open(io.BytesIO(glb_image_bytes(dec))).convert("RGB")
    S = np.asarray(src_img, np.float64) / 255.0                       # rows top-first
    H0 = S.shape[0]
    uvl = me.uv_layers.active.data
    UV = np.zeros(len(uvl) * 2)
    uvl.foreach_get("uv", UV)
    UV = UV.reshape(-1, 2)
    LV = np.zeros(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", LV)
    vuv = np.zeros((nv, 2))
    vuv[LV] = UV
    px = np.clip((vuv[:, 0] * H0).astype(int), 0, H0 - 1)
    py = np.clip(((1 - vuv[:, 1]) * H0).astype(int), 0, H0 - 1)
    vcol = S[py, px]
    # the decimation's vertex group: the claws, fingertips and toes keep their shape (the far LOD's hands and
    # feet must reach as far as LOD0's), everything else decimates freely
    protect = np.clip(tip_w + 0.7 * mid_w + 0.8 * toe_w, 0, 1)
    vg = src_ob.vertex_groups.new(name="_decimate")
    for i in range(nv):
        vg.add([i], float(1.0 - 0.9 * protect[i]), "REPLACE")
    # the hair: dark texels on the head (cards and strands); the shadow proxy drops it
    hair_v = (vcol.mean(1) < 0.16) & (head_w > 0.3)
    # the hair curtain in front of the right shoulder rides partly on the shoulder and arm (anim/mane.py; check_clips.py
    # applies the same to the mesh it audits)
    sys.path.insert(0, os.path.join(HERE, "anim"))
    import mane
    report["mane_curtain_verts"] = mane.apply(src_ob, hair_v)
    yellow = (vcol[:, 0] > 0.55) & (vcol[:, 1] > 0.45) & (vcol[:, 2] < 0.35) & (head_w > 0.5)
    snout_i = int(np.argmax(np.where(head_w > 0.5, P[:, 1], -9)))
    snout = P[snout_i]
    if yellow.sum() >= 5:
        mouth = P[yellow].mean(0)
    else:
        mouth = snout + np.array([0.0, -0.07, -0.05])
    report["landmarks"] = {"snout_tip": snout.round(4).tolist(), "mouth": mouth.round(4).tolist(),
                           "tusk_verts": int(yellow.sum())}

    # ambient occlusion per vertex (BVH ray casts over the hemisphere)
    tris_idx = [tuple(p.vertices) for p in me.polygons]
    bvh = BVHTree.FromPolygons([Vector(v) for v in P], tris_idx)
    K = 40
    ga = math.pi * (3 - math.sqrt(5))
    dirs = []
    for k in range(K):
        z = 1 - (k + 0.5) / K                                         # upper hemisphere, cosine-ish spread
        r = math.sqrt(max(0.0, 1 - z * z))
        dirs.append((r * math.cos(k * ga), r * math.sin(k * ga), z))
    dirs = np.array(dirs)
    ao = np.zeros(nv)
    RAY = 0.12
    for i in range(nv):
        n = N[i]
        a = np.array([1.0, 0.0, 0.0]) if abs(n[0]) < 0.9 else np.array([0.0, 1.0, 0.0])
        t1 = np.cross(n, a)
        t1 /= np.linalg.norm(t1) + 1e-12
        t2 = np.cross(n, t1)
        o = Vector(P[i] + n * 0.002)
        hit = 0
        W = dirs[:, 0:1] * t1 + dirs[:, 1:2] * t2 + dirs[:, 2:3] * n
        for d in W:
            if bvh.ray_cast(o, Vector(d), RAY)[0] is not None:
                hit += 1
        ao[i] = hit / K
    report["ao_mean"] = round(float(ao.mean()), 3)

    # ---------------- rasterise the vertex attributes into the 1024 atlas
    A = np.concatenate([P, N, np.stack([ao, hand_w, fore_w, upper_w, foot_w, calf_w, head_w, chest_w], 1)], 1)
    NA = A.shape[1]
    me.calc_loop_triangles()
    nlt = len(me.loop_triangles)
    LT = np.zeros(nlt * 3, np.int64)
    me.loop_triangles.foreach_get("loops", LT)
    LT = LT.reshape(nlt, 3)
    T = TEX
    attr = np.zeros((T, T, NA))
    cov = np.zeros((T, T), bool)
    tuv = UV[LT] * T - 0.5                                            # pixel centres at integers; v up
    tval = A[LV[LT]]
    for k in range(nlt):
        q = tuv[k]
        x0, y0 = np.floor(q.min(0)).astype(int)
        x1, y1 = np.ceil(q.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, T - 1), min(y1, T - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        (ax, ay), (bx, by), (cx, cy) = q
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-12:
            continue
        l0 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        l1 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / den
        l2 = 1 - l0 - l1
        m = (l0 >= -1e-4) & (l1 >= -1e-4) & (l2 >= -1e-4)
        if not m.any():
            continue
        vals = l0[m, None] * tval[k, 0] + l1[m, None] * tval[k, 1] + l2[m, None] * tval[k, 2]
        attr[gy[m], gx[m]] = vals
        cov[gy[m], gx[m]] = True
    # grow the coverage 4 px (nearest filled neighbour) so the island borders carry the masks too
    from scipy import ndimage
    filled = cov.copy()
    for _ in range(4):
        idx = ndimage.distance_transform_edt(~filled, return_distances=False, return_indices=True)
        grow = ndimage.binary_dilation(filled) & ~filled
        attr[grow] = attr[idx[0][grow], idx[1][grow]]
        filled |= grow
    report["atlas_coverage"] = round(float(cov.mean()), 3)

    # ---------------- the texture: the source reduced 2:1 (box), dirt and blood on top
    base = S.reshape(TEX, 2, TEX, 2, 3).mean((1, 3))                  # rows top-first
    base = base[::-1]                                                 # rows bottom-first (UV v up)
    fm = filled
    Pt = attr[fm, 0:3]
    Nt = attr[fm, 3:6]
    ao_t, hand_t, fore_t, upper_t, foot_t, calf_t, head_t, chest_t = [attr[fm, 6 + j] for j in range(8)]
    Nt /= np.linalg.norm(Nt, axis=1, keepdims=True) + 1e-9
    col = base[fm].copy()
    lum = col @ np.array([0.3, 0.55, 0.15])
    hair = lum < 0.13                                                  # the lank black strands, the dark mouth
    z = Pt[:, 2]

    n_lo = fbm(Pt, 9.0, 4, SEED)
    n_hi = fbm(Pt, 60.0, 3, SEED + 7)
    n_mid = fbm(Pt, 22.0, 3, SEED + 13)

    # grime: creases (AO), low body, noise; a little desaturation and greying of the pink
    grime = 0.24 + 0.85 * smooth(0.25, 0.75, ao_t) + 0.35 * smooth(0.32, 0.05, z) + 0.35 * smooth(0.55, 0.8, fbm(Pt * np.array([1.0, 1.0, 0.35]), 14.0, 3, SEED + 3))
    grime += 0.5 * (n_lo - 0.5) + 0.25 * (n_hi - 0.5)
    grime = np.clip(grime, 0, 1) * np.where(hair, 0.25, 1.0)
    g = col.mean(1, keepdims=True)
    col = col * 0.8 + g * 0.2                                          # sickly, less candy-pink
    grime_col = np.array([0.20, 0.15, 0.11])
    col = col * (1 - 0.55 * grime[:, None]) + grime_col * (0.55 * grime[:, None]) * 0.6
    col *= (1 - 0.22 * smooth(0.3, 0.9, ao_t))[:, None]

    # filth: feet, shins, knees (the top of the calf), the knuckles
    knee = calf_t * smooth(0.22, 0.30, z)
    filth = np.clip(foot_t * 1.0 + calf_t * smooth(0.30, 0.10, z) * 0.9 + knee * 0.7 + hand_t * 0.35, 0, 1)
    filth *= smooth(0.35, 0.65, n_mid * 0.6 + n_lo * 0.6)
    filth = np.clip(filth * 1.3, 0, 1)
    filth_col = np.array([0.13, 0.09, 0.06])
    col = col * (1 - 0.8 * filth[:, None]) + filth_col * 0.8 * filth[:, None]

    # blood
    fresh = np.array([0.30, 0.02, 0.018])
    dried = np.array([0.17, 0.045, 0.03])
    # round the mouth: a capsule from the tusks to just under the snout tip, heavier underneath (the chin)
    lip_a, lip_b = mouth, snout + np.array([0.0, -0.02, -0.045])
    ab = lip_b - lip_a
    tt = np.clip(((Pt - lip_a) @ ab) / (ab @ ab), 0, 1)
    d_m = np.linalg.norm(Pt - (lip_a + tt[:, None] * ab), axis=1)
    below = smooth(0.03, -0.03, Pt[:, 2] - (lip_a[2] + tt * ab[2]))
    mouth_b = smooth(0.085 + 0.03 * below, 0.03, d_m + 0.05 * (n_mid - 0.5))
    # drips below the mouth: streaks (stretched noise) over the throat and chest, fading with the drop
    drop = mouth[2] - z
    lat = np.linalg.norm((Pt[:, 0:2] - mouth[0:2]) * np.array([1.0, 0.55]), axis=1)
    streak = vnoise(Pt * np.array([55.0, 55.0, 5.0]), SEED + 31)
    drips = smooth(0.58, 0.74, streak) * smooth(-0.02, 0.03, drop) * smooth(0.32, 0.05, drop) * smooth(0.22, 0.07, lat)
    drips = np.maximum(drips, smooth(0.66, 0.82, streak) * smooth(-0.02, 0.02, drop) * smooth(0.45, 0.2, drop)
                       * smooth(0.28, 0.12, lat) * (chest_t + head_t > 0.3))
    # hands to the forearms: caked at the claws, patchy over the hands, broken up the forearm
    patch = smooth(0.38, 0.62, n_mid * 0.7 + n_hi * 0.5 - 0.1)
    hb = np.clip(hand_t * (0.55 + 0.45 * patch) + fore_t * smooth(0.45, 0.8, n_mid + 0.3 * (1 - fore_t)) * 0.9, 0, 1)
    hb_fresh = hb * smooth(0.42, 0.62, vnoise(Pt * 35.0, SEED + 41)) * hand_t
    # splashes: blobs on the body (fixed seed), each with a ragged edge and a few droplets round it
    rng = np.random.default_rng(SEED)
    body = np.where((head_w < 0.3) & (foot_w < 0.3))[0]
    cent = P[rng.choice(body, 20, replace=False)]                     # (46 read as a spotted hide)
    rad = rng.uniform(0.01, 0.032, len(cent))
    spl = np.zeros(len(Pt))
    for c, r in zip(cent, rad):
        d = np.linalg.norm(Pt - c, axis=1)
        near = d < r * 2.2
        if near.any():
            e = smooth(r, r * 0.45, d[near] + r * 0.6 * (n_hi[near] - 0.5))
            spl[near] = np.maximum(spl[near], e)
        for s in rng.normal(0, r * 1.4, (5, 3)):
            cc = c + s
            rr = r * rng.uniform(0.12, 0.3)
            dd = np.linalg.norm(Pt - cc, axis=1)
            nn = dd < rr * 2
            if nn.any():
                spl[nn] = np.maximum(spl[nn], smooth(rr, rr * 0.4, dd[nn]))
    spl *= (1 - head_t * 0.7)
    blood_fresh = np.clip(np.maximum.reduce([mouth_b, drips * 0.85, hb_fresh]), 0, 1)
    blood_dry = np.clip(np.maximum.reduce([spl * 0.9, hb * 0.9, drips * 0.6, mouth_b * 0.8]), 0, 1) * (1 - blood_fresh)
    bf = blood_fresh * np.where(hair, 0.5, 1.0)
    bd = blood_dry * np.where(hair, 0.4, 1.0)
    # blood stains the skin multiplicatively (it soaks in) and then covers it where it is thick
    col = col * (1 - 0.6 * bd[:, None]) + (col * dried * 2.2) * 0.25 * bd[:, None] + dried * 0.35 * bd[:, None]
    col = col * (1 - 0.85 * bf[:, None]) + fresh * 0.85 * bf[:, None]
    col = np.clip(col, 0, 1)

    # wet: fresh blood and the mouth wet, dried blood and filth damp, the hair greasy, skin a faint sweat
    wet = 0.12 + 0.88 * bf + 0.25 * bd + 0.3 * filth + np.where(hair, 0.35, 0.0) + 0.1 * smooth(0.6, 0.9, n_lo)
    wet = np.clip(wet, 0, 1)

    out_rgb = base.copy()
    out_rgb[fm] = col
    out_a = np.full((TEX, TEX), 0.12)
    out_a[fm] = wet
    rgba = np.concatenate([out_rgb, out_a[..., None]], 2)
    # pad the islands: every texel no triangle covers takes its nearest covered texel (bilinear filtering and
    # the mips at an island's border then never pull in the gutter: no seam lines)
    idx = ndimage.distance_transform_edt(~cov, return_distances=False, return_indices=True)
    rgba = rgba[idx[0], idx[1]][::-1]                                 # rows top-first
    img8 = (np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8)
    tex_path = os.path.join(out, "manpig_albedo.png")
    Image.fromarray(img8, "RGBA").save(tex_path + ".tmp.png", optimize=True)
    os.replace(tex_path + ".tmp.png", tex_path)
    report["texture"] = {"size": TEX, "fresh_blood_frac": round(float((bf > 0.5).mean()), 3),
                         "dried_blood_frac": round(float((bd > 0.5).mean()), 3),
                         "filth_frac": round(float((filth > 0.5).mean()), 3)}

    # ---------------- LODs: decimate copies of the source
    from mathutils.kdtree import KDTree
    tips = np.where((tip_w > 0.5) | (toe_w > 0.5))[0]                # the claws and toes of the source

    def region_extent(ob):
        """The bounds at rest and the reach: how far the source's claw and toe vertices are from the nearest
        vertex of this mesh (the far LOD must keep LOD0's extent: no shortened fingers or lost feet)."""
        m = ob.data
        allp = np.array([tuple(v.co) for v in m.vertices])
        kd = KDTree(len(allp))
        for i, c in enumerate(allp):
            kd.insert(c, i)
        kd.balance()
        d = np.array([kd.find(Vector(P[i]))[2] for i in tips])
        return {"ALL": [allp.min(0).round(4).tolist(), allp.max(0).round(4).tolist()],
                "tip_gap_max": round(float(d.max()), 4), "tip_gap_p95": round(float(np.percentile(d, 95)), 4)}

    def tri_count(ob):
        dg = bpy.context.evaluated_depsgraph_get()
        e = ob.evaluated_get(dg)
        m = e.to_mesh()
        m.calc_loop_triangles()
        n = len(m.loop_triangles)
        e.to_mesh_clear()
        return n

    lods = {}
    for name, target in TARGETS.items():
        ob = src_ob.copy()
        ob.data = src_ob.data.copy()
        ob.name = name
        ob.data.name = name
        bpy.context.scene.collection.objects.link(ob)
        for md in ob.modifiers:
            md.show_viewport = False
        if name == "manpig_shadow":                                    # no hair in the shadow caster
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(ob.data)
            bm.verts.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.where(hair_v)[0]], context="VERTS")
            bm.to_mesh(ob.data)
            bm.free()
        dm = ob.modifiers.new("dec", "DECIMATE")
        dm.decimate_type = "COLLAPSE"
        dm.use_collapse_triangulate = True
        dm.vertex_group = "_decimate"
        dm.vertex_group_factor = 1.0
        r = target / max(1, tri_count(ob))
        lo, hi = 0.0, 1.0
        for _ in range(18):
            dm.ratio = r
            n = tri_count(ob)
            if abs(n - target) <= max(10, target * 0.01):
                break
            if n > target:
                hi = r
            else:
                lo = r
            r = 0.5 * (lo + hi)
        bpy.context.view_layer.objects.active = ob
        with bpy.context.temp_override(object=ob, active_object=ob):
            bpy.ops.object.modifier_move_to_index(modifier="dec", index=0)
            bpy.ops.object.modifier_apply(modifier="dec")
        ob.vertex_groups.remove(ob.vertex_groups["_decimate"])     # (before the weights are limited and normalised)
        for md in ob.modifiers:
            md.show_viewport = True
        with bpy.context.temp_override(object=ob, active_object=ob):
            bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
            bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
        with bpy.context.temp_override(object=ob, active_object=ob):
            if ob.data.has_custom_normals:
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
        for poly in ob.data.polygons:
            poly.use_smooth = True
        ob.data.calc_loop_triangles()
        lods[name] = {"tris": len(ob.data.loop_triangles), "verts": len(ob.data.vertices), "ratio": round(r, 4),
                      "extent": region_extent(ob)}
    lods["source"] = {"tris": report["source_tris"], "extent": region_extent(src_ob)}
    report["lods"] = lods
    # the far LOD's extent against LOD0: the bounds within 0.01 u (2 cm in game), the claws within 0.03 u
    e0, e1 = lods["manpig_lod0"]["extent"], lods["manpig_far"]["extent"]
    report["far_vs_lod0_bounds_worst_u"] = round(max(abs(x - y) for x, y in zip(e0["ALL"][0] + e0["ALL"][1],
                                                                              e1["ALL"][0] + e1["ALL"][1])), 4)
    bpy.data.objects.remove(src_ob, do_unlink=True)
    for name in TARGETS:
        ob = bpy.data.objects[name]
        ob.parent = arm
        ob.matrix_parent_inverse.identity()
        ob.data.materials.clear()

    # ---------------- export
    glb = os.path.join(out, "manpig.glb")
    tmp = os.path.join(work, "manpig.glb")
    bpy.ops.export_scene.gltf(filepath=tmp, export_format="GLB", export_animations=False, export_skins=True,
                              export_def_bones=False, export_yup=True, export_materials="NONE",
                              export_texcoords=True, export_normals=True, export_tangents=False,
                              export_morph=False, export_reset_pose_bones=True, export_extras=False,
                              export_apply=False)
    os.replace(tmp, glb)
    report["seconds"] = round(time.time() - t0, 1)
    with open(os.path.join(work, "build_report.json"), "w") as f:
        json.dump(report, f, indent=1)
    print(json.dumps({k: v for k, v in report.items() if k != "lods"}, indent=1))
    for k, v in lods.items():
        print(k, v["tris"], "tris", v.get("verts", ""), "verts", v["extent"])
    print("far vs lod0 bounds worst (u):", report["far_vs_lod0_bounds_worst_u"])
    print("wrote", glb, tex_path, "work", work)


if __name__ == "__main__":
    main()
