"""
The Lich (an original design: a pauper's burial turned against the living: burial linen,
hemp cord, grave dirt, green grave-fire; no crown, armour, staff or gem). Builds every rigid
part as its own object, origin at its joint, and exports assets/lich/lich.glb, plus its
textures. scripts/lich_model.gd assembles, lights, sets on fire and animates it.

    python3 tools/blender/lich.py              # build + export (about 3 minutes)
    python3 tools/blender/lich.py --preview out.png

Bones: signed-distance shapes (lich_parts.py), polygonised (marching cubes), decimated to
a PS2 budget, packed into one UV atlas; the atlas (lich_bone.png) is painted texel by texel
from the TRUE surface (each texel projected onto the distance field): aged ivory-brown,
sutures, pits, stains, crevice grime and ambient occlusion from the field, and in its alpha
the mask of the green glow seeping from the skull's crack and its sockets.
Cloth and cord: parametric surfaces (lich_cloth.py) on tiling textures (lich_tex.py), with
ambient occlusion baked into their vertex colours (Cycles, on the assembled body), grave
dirt toward the hem and mould stains; vertex alpha = how freely the cloth hangs there.

Objects (game names; L mirrors R):
  Skull, Jaw, Hood, NeckBones, Ribcage, Mantle, SpineBones, RobeSkirt, CordWaist,
  UpperArmR/L (humerus + upper sleeve), ForearmR/L (radius, ulna, sleeve bell, wrist cord),
  HandR/L (carpals, metacarpals), Phal0a..Phal4c (finger bones, shared by both hands; F0a is
  the thumb's metacarpal).
Materials: "bone", "robe", "cord" (the fourth, fire, is made in Godot).
"""
import math
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lich_sdf as SD      # noqa: E402
import lich_parts as LP    # noqa: E402
import lich_cloth as LCL   # noqa: E402
import lich_tex as LT      # noqa: E402
import bpy                 # noqa: E402
import bmesh               # noqa: E402
from scipy import ndimage  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "lich")
ATLAS = 1024
T0 = time.time()


def log(*a):
    print("[lich %5.1fs]" % (time.time() - T0), *a, flush=True)


def G2B(v):
    v = np.asarray(v, float)
    return np.stack([v[..., 0], -v[..., 2], v[..., 1]], -1)


def B2G(v):
    v = np.asarray(v, float)
    return np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)


def W(name):
    """World (rest) position of a joint, game axes."""
    return np.array(LP.REST[name], float)


# world rest positions of every part's origin (game axes)
SK = W("Skull")
ORIGIN = {
    "Skull": SK, "Jaw": SK + np.array(LP.JAW_AT), "Hood": SK, "NeckBones": W("Neck"),
    "Ribcage": W("Chest"), "Mantle": W("Chest"), "SpineBones": W("Spine"), "RobeSkirt": W("Spine"),
    "CordWaist": W("Spine"),
}
for side, sx in (("R", 1), ("L", -1)):
    sh = W("Shoulder" + side)
    ORIGIN["UpperArm" + side] = sh
    ORIGIN["Forearm" + side] = sh + np.array([0, -LP.UPPER, 0])
    ORIGIN["Hand" + side] = sh + np.array([0, -LP.UPPER - LP.FORE, 0])


# ---------------------------------------------------------------- blender plumbing
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for n in ("bone", "robe", "cord"):
        m = bpy.data.materials.new(n)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = {"bone": (0.62, 0.56, 0.45, 1), "robe": (0.28, 0.26, 0.22, 1),
                                                "cord": (0.42, 0.35, 0.24, 1)}[n] if b else (1, 1, 1, 1)


def activate(o):
    for x in bpy.context.scene.objects:
        x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def make_obj(name, v_game, faces, origin, mat, uv=None, uv2=None, col=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(G2B(v_game).tolist(), [], [list(f) for f in faces])
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = G2B(origin).tolist()
    o.data.materials.append(bpy.data.materials[mat])
    uvl = me.uv_layers.new(name="UVMap")
    if uv is not None:
        lu = np.asarray(uv)[[l.vertex_index for l in me.loops]]
        uvl.data.foreach_set("uv", lu.astype(np.float32).ravel())
    l2 = me.uv_layers.new(name="UV2")
    u2 = np.zeros((len(v_game), 2)) if uv2 is None else np.asarray(uv2, float).copy()
    u2[:, 1] = 1.0 - u2[:, 1]          # (the glTF exporter flips v; the game reads UV2 as data)
    l2.data.foreach_set("uv", u2[[l.vertex_index for l in me.loops]].astype(np.float32).ravel())
    me.uv_layers.active = uvl
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    c = np.ones((len(v_game), 4)) if col is None else np.asarray(col)
    ca.data.foreach_set("color", c.astype(np.float32).ravel())
    me.color_attributes.active_color = ca
    return o


def decimate(o, tris):
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n <= tris:
        return
    activate(o)
    m = o.modifiers.new("dec", "DECIMATE")
    m.ratio = tris / n
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)


def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


# ---------------------------------------------------------------- bones
def bone_parts():
    """[(name, shape, voxel, triangles, uv weight, kind)]"""
    out = [
        ("Skull", LP.skull(), 0.0016, 1560, 2.2, "skull"),
        ("Jaw", LP.jaw(), 0.0015, 520, 1.8, "jaw"),
        ("NeckBones", LP.neck_bones(), 0.002, 200, 0.8, "bone"),
        ("Ribcage", LP.ribcage(), 0.0022, 1700, 1.0, "bone"),
        ("SpineBones", LP.spine_bones(), 0.0022, 360, 0.8, "bone"),
    ]
    for side, sx in (("R", 1), ("L", -1)):
        out.append(("Humerus" + side, LP.humerus(sx), 0.0024, 110, 0.5, "bone"))
        out.append(("ForearmBones" + side, LP.forearm_bones(sx), 0.0016, 270, 1.1, "bone"))
        out.append(("Hand" + side, LP.hand(sx), 0.0011, 330, 1.6, "bone"))
    for fi in range(5):
        for si in range(3):
            out.append(("Phal%d%s" % (fi, "abc"[si]), LP.phalanx(fi, si), 0.0008, 36, 1.4, "bone"))
    return out


def part_origin(name):
    if name.startswith("Humerus"):
        return ORIGIN["UpperArm" + name[-1]]
    if name.startswith("ForearmBones"):
        return ORIGIN["Forearm" + name[-1]]
    if name.startswith("Phal"):
        return ORIGIN["HandR"] + np.array([0.12, -0.1, 0.0]) + np.array([0.035 * int(name[4]), 0.0, 0.03 * "abc".index(name[5])])
    return ORIGIN[name]


def build_bones():
    objs = []
    for name, shape, h, tris, uvw, kind in bone_parts():
        v, f = shape.mesh(h)
        o = make_obj(name, v, f, part_origin(name), "bone", col=np.tile([1, 1, 1, 0], (len(v), 1)))
        activate(o)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=h * 0.25)
        bpy.ops.object.mode_set(mode="OBJECT")
        decimate(o, tris)
        objs.append((o, shape, uvw, kind))
        log("bone %-14s mc %6d -> %4d tris" % (name, len(f), tri_count(o)))
    pack_atlas(objs)
    return objs


def pack_atlas(objs):
    """One UV atlas for every bone part: copies of all of them (each scaled by its weight, so
    the skull gets more texels) joined into one mesh, unwrapped and packed together, and the
    UVs copied back face by face."""
    dups = []
    for k, (o, shape, uvw, kind) in enumerate(objs):
        d = o.copy()
        d.data = o.data.copy()
        bpy.context.collection.objects.link(d)
        d.scale = (uvw, uvw, uvw)
        n = len(d.data.polygons)
        a1 = d.data.attributes.new("pid", "INT", "FACE")
        a1.data.foreach_set("value", np.full(n, k, np.int32))
        a2 = d.data.attributes.new("fidx", "INT", "FACE")
        a2.data.foreach_set("value", np.arange(n, dtype=np.int32))
        dups.append(d)
    for x in bpy.context.scene.objects:
        x.select_set(False)
    for d in dups:
        d.select_set(True)
    bpy.context.view_layer.objects.active = dups[0]
    bpy.ops.object.join()
    J = bpy.context.object
    activate(J)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    me = J.data
    nP = len(me.polygons)
    pid = np.zeros(nP, np.int32)
    fidx = np.zeros(nP, np.int32)
    me.attributes["pid"].data.foreach_get("value", pid)
    me.attributes["fidx"].data.foreach_get("value", fidx)
    ls = np.zeros(nP, np.int32)
    me.polygons.foreach_get("loop_start", ls)
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    for k, (o, _, _, _) in enumerate(objs):
        om = o.data
        ols = np.zeros(len(om.polygons), np.int32)
        om.polygons.foreach_get("loop_start", ols)
        olt = np.zeros(len(om.polygons), np.int32)
        om.polygons.foreach_get("loop_total", olt)
        out = np.zeros((len(om.loops), 2), np.float32)
        sel = np.nonzero(pid == k)[0]
        for j in sel:
            f = fidx[j]
            n = olt[f]
            out[ols[f]:ols[f] + n] = uv[ls[j]:ls[j] + n]
        om.uv_layers["UVMap"].data.foreach_set("uv", out.ravel())
    bpy.data.objects.remove(J, do_unlink=True)
    cov = 0.0
    for o, _, _, _ in objs:
        u = np.zeros(len(o.data.loops) * 2, np.float32)
        o.data.uv_layers["UVMap"].data.foreach_get("uv", u)
        u = u.reshape(-1, 2)
        log("uv %-14s %s .. %s" % (o.name, np.round(u.min(0), 3), np.round(u.max(0), 3)))


def _raster(objs):
    """For every atlas texel covered by a triangle: which part, its local position and normal."""
    S = ATLAS
    pid = -np.ones((S, S), int)
    pos = np.zeros((S, S, 3))
    nrm = np.zeros((S, S, 3))
    for k, (o, shape, uvw, kind) in enumerate(objs):
        me = o.data
        me.calc_loop_triangles()
        co = B2G(np.array([v.co for v in me.vertices]))
        uvd = me.uv_layers["UVMap"].data
        cn = me.corner_normals
        for t in me.loop_triangles:
            L = t.loops
            uv = np.array([uvd[l].uv for l in L]) * S - 0.5
            P = co[list(t.vertices)]
            N = B2G(np.array([cn[l].vector for l in L]))
            lo = np.floor(uv.min(0)).astype(int) - 1
            hi = np.ceil(uv.max(0)).astype(int) + 1
            lo = np.clip(lo, 0, S - 1)
            hi = np.clip(hi, 0, S - 1)
            xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            px = np.stack([xs.ravel(), ys.ravel()], 1).astype(float)
            a, b, c = uv
            v0 = b - a
            v1 = c - a
            d = v0[0] * v1[1] - v1[0] * v0[1]
            if abs(d) < 1e-12:
                continue
            q = px - a
            l1 = (q[:, 0] * v1[1] - v1[0] * q[:, 1]) / d
            l2 = (v0[0] * q[:, 1] - q[:, 0] * v0[1]) / d
            l0 = 1 - l1 - l2
            eps = -0.6 / max(np.sqrt(abs(d)), 1.0)
            m = (l0 >= eps) & (l1 >= eps) & (l2 >= eps)
            if not m.any():
                continue
            bc = np.stack([l0, l1, l2], 1)[m]
            ix = px[m].astype(int)
            # texels already owned by a triangle whose centre is inside keep it
            inside = (bc >= 0).all(1)
            take = inside | (pid[ix[:, 1], ix[:, 0]] < 0)
            ix = ix[take]
            bc = np.clip(bc[take], 0, 1)
            bc /= bc.sum(1, keepdims=True)
            pid[ix[:, 1], ix[:, 0]] = k
            pos[ix[:, 1], ix[:, 0]] = bc @ P
            nn = bc @ N
            nrm[ix[:, 1], ix[:, 0]] = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    return pid, pos, nrm


def _seg_dist(P, pts):
    d = np.full(len(P), 1e9)
    for a, b in zip(pts[:-1], pts[1:]):
        ab = b - a
        t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
        d = np.minimum(d, np.linalg.norm(P - (a + t[:, None] * ab), axis=1))
    return d


def bone_color(kind, P, N, ao, seed):
    """Aged ivory-brown bone (sRGB), and the glow mask. P in the part's own space."""
    n1 = SD.fbm(P, 22.0, 3, seed)
    n2 = SD.fbm(P, 75.0, 3, seed + 10)
    n3 = SD.noise3(P, 420.0, seed + 20)
    n4 = SD.fbm(P, 9.0, 2, seed + 30)
    base = np.array([0.69, 0.63, 0.5])
    aged = np.array([0.56, 0.47, 0.32])
    c = base + (aged - base) * np.clip(0.5 + 0.9 * n4, 0, 1)[:, None]
    c = c * (1 + 0.09 * n1)[:, None]
    # stains: brown blotches and a sickly grave-green bloom in places
    st = np.clip((n2 - 0.25) * 3.0, 0, 1)
    c = c * (1 - 0.28 * st[:, None] * np.array([0.8, 0.9, 1.1]))
    mould = np.clip((SD.fbm(P, 30.0, 2, seed + 40) - 0.35) * 4.0, 0, 1)
    c = c * (1 - 0.3 * mould[:, None]) + np.array([0.33, 0.38, 0.25]) * 0.3 * mould[:, None]
    # pits and pores
    c = c * (1 - 0.22 * np.clip((n3 - 0.45) * 4, 0, 1))[:, None]
    # crevice grime and occlusion
    grime = np.array([0.24, 0.17, 0.11])
    g = np.clip(1.0 - ao, 0, 1) ** 0.8
    c = c * (1 - g[:, None]) + grime * g[:, None] * 0.6
    c = c * (0.35 + 0.65 * ao ** 1.2)[:, None]
    glow = np.zeros(len(P))
    if kind == "skull":
        q = P - np.array(LP.SKULL_C)
        # sutures: the zig-zag joins of the skull plates
        sag = np.abs(q[:, 0] + 0.003 * np.sin(q[:, 2] * 260) + 0.0015 * np.sin(q[:, 2] * 610))
        sag_m = (sag < 0.0014) & (q[:, 1] > 0.045) & (q[:, 2] > -0.035) & (q[:, 2] < 0.075)
        cor = np.abs(q[:, 2] + 0.035 + 0.003 * np.sin(q[:, 0] * 250) + 0.012 * (q[:, 1] - 0.08) ** 2 * 40)
        cor_m = (cor < 0.0014) & (q[:, 1] > 0.0)
        lam = np.abs(q[:, 2] - 0.075 + 0.35 * (q[:, 1] - 0.05) - 0.4 * np.abs(q[:, 0]) * 0.3 + 0.003 * np.sin(q[:, 0] * 230))
        lam_m = (lam < 0.0015) & (q[:, 1] > -0.02) & (q[:, 2] > 0.04)
        sut = (sag_m | cor_m | lam_m).astype(float)
        c = c * (1 - 0.6 * sut[:, None])
        # the crack: charred edges, green fire inside
        dc = np.minimum(_seg_dist(q, LP.crack_path()), _seg_dist(q, LP.crack_branch()))
        char = np.clip(1 - (dc - 0.003) / 0.006, 0, 1)
        c = c * (1 - 0.55 * char[:, None])
        glow = np.maximum(glow, np.clip(1 - (dc - 0.0018) / 0.003, 0, 1))
        # the sockets' depths lit by the eye fires
        for sx in (1, -1):
            e = (q - np.array([sx * 0.03, -0.022, -0.085])) / np.array([0.026, 0.024, 0.04])
            r = np.linalg.norm(e, axis=1)
            inner = np.clip(1.2 - r, 0, 1) * np.clip(-N[:, 2] * -1 + 0.3, 0, 1)
            glow = np.maximum(glow, 0.55 * np.clip(1.1 - r, 0, 1) ** 1.5)
        # the nasal hole and the mouth: dark
        nas = np.linalg.norm((q - np.array([0, -0.063, -0.1])) / np.array([0.016, 0.022, 0.03]), axis=1)
        c = c * np.clip(0.4 + 0.6 * nas, 0.35, 1)[:, None]
        # teeth: yellower, brown at the roots
        tm = (q[:, 1] < -0.095) & (q[:, 2] < -0.06)
        c[tm] = c[tm] * np.array([1.04, 0.98, 0.82])
    if kind == "jaw":
        q = P - (np.array(LP.SKULL_C) - np.array(LP.JAW_AT))
        tm = (q[:, 1] > -0.128) & (q[:, 2] < -0.06)
        c[tm] = c[tm] * np.array([1.04, 0.98, 0.82])
    return np.clip(c, 0, 1), np.clip(glow, 0, 1)


def bake_bone_atlas(objs, path):
    S = ATLAS
    pid, pos, nrm = _raster(objs)
    log("atlas: %d texels covered (%.0f %%)" % ((pid >= 0).sum(), 100.0 * (pid >= 0).mean()))
    col = np.zeros((S, S, 3))
    glo = np.zeros((S, S))
    for k, (o, shape, uvw, kind) in enumerate(objs):
        m = pid == k
        if not m.any():
            continue
        P = pos[m]
        N = nrm[m]
        P = shape.project(P, 2)
        G = shape.grad(P)
        G = np.where((G * N).sum(1, keepdims=True) < 0.2, N, G)        # (a texel the projection pulled the wrong way)
        ao = shape.ao(P, G)
        c, g = bone_color(kind, P, G, ao, 7 + k % 5)
        col[m] = c
        glo[m] = g
    # bleed every island outward so mipmaps and filtering never pick up the gaps
    empty = pid < 0
    if empty.any():
        _, (iy, ix) = ndimage.distance_transform_edt(empty, return_indices=True)
        col = col[iy, ix]
        glo = glo[iy, ix]
    LT.to_png(path, col[::-1], glo[::-1])      # (Blender's UV origin is bottom-left)
    log("wrote", os.path.relpath(path, ROOT))


# ---------------------------------------------------------------- cloth and cord
def build_cloth():
    out = {}

    def add(name, d, origin, mat):
        o = make_obj(name, d["v"], d["f"], origin, mat, d["uv"], d["uv2"], np.c_[np.ones((len(d["v"]), 3)), d["w"]])
        out[name] = (o, d)
        log("cloth %-14s %4d tris" % (name, tri_count(o) + sum(len(f) - 3 for f in [])))
        return o
    add("Hood", LCL.hood(), ORIGIN["Hood"], "robe")
    add("Mantle", LCL.mantle(), ORIGIN["Mantle"], "robe")
    add("RobeSkirt", LCL.skirt(), ORIGIN["RobeSkirt"], "robe")
    add("CordWaist", LCL.cord_waist(), ORIGIN["CordWaist"], "cord")
    for side, sx in (("R", 1), ("L", -1)):
        add("SleeveUpper" + side, LCL.sleeve_upper(sx), ORIGIN["UpperArm" + side], "robe")
        add("SleeveBell" + side, LCL.sleeve_bell(sx), ORIGIN["Forearm" + side], "robe")
        add("CordWrist" + side, LCL.cord_wrist(sx), ORIGIN["Forearm" + side], "cord")
    return out


def pose_arms_for_ao(objs, out=True):
    """Swing the arm parts out to an A-pose (about the shoulders) for the occlusion bake, or back."""
    for o in objs:
        n = o.name
        side = n[-1]
        if side not in "RL" or not any(n.startswith(p) for p in ("Humerus", "ForearmBones", "Hand", "SleeveUpper", "SleeveBell", "CordWrist")):
            continue
        sh = G2B(W("Shoulder" + side))
        ang = (-0.45 if side == "R" else 0.45) * (1 if out else -1)
        p = np.array(o.location) - sh
        c, s = math.cos(ang), math.sin(ang)
        # about the forward axis (blender y): x' = x c - z s ...
        q = np.array([p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c])
        o.location = (sh + q).tolist()
        o.rotation_euler[1] += ang


def bake_cloth_ao(cloth, bones):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.render.bake.margin = 0
    every = [o for o, _ in cloth.values()] + [b[0] for b in bones]
    pose_arms_for_ao(every, True)
    bpy.context.view_layer.update()
    for name, (o, d) in cloth.items():
        me = o.data
        tmp = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
        me.color_attributes.active_color = tmp
        activate(o)
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        ao = np.zeros(len(me.vertices) * 4, np.float32)
        tmp.data.foreach_get("color", ao)
        ao = ao.reshape(-1, 4)[:, 0]
        # occlusion reads both sides of a single sheet: keep it soft
        ao = 0.45 + 0.55 * np.clip(ao, 0, 1) ** 0.9
        P = d["v"]
        Pw = P + ORIGIN.get(name, np.zeros(3)) if name in ORIGIN else P
        # grave dirt rising from the hem, mould in patches
        wy = Pw[:, 1] if name in ORIGIN else np.full(len(P), 1.0)
        dirt = np.clip((0.55 - wy) / 0.55, 0, 1) ** 1.3 if name in ("RobeSkirt",) else np.zeros(len(P))
        mould = np.clip((SD.fbm(P, 6.0, 3, 77) - 0.25) * 3, 0, 1) * 0.6
        col = np.ones((len(P), 3)) * ao[:, None]
        col = col * (1 - 0.45 * dirt[:, None] * np.array([0.85, 0.95, 1.1]))
        col = col * (1 - 0.2 * mould[:, None] * np.array([1.1, 0.9, 1.15]))
        c = np.c_[col, d["w"]]
        me.color_attributes["Col"].data.foreach_set("color", c.astype(np.float32).ravel())
        me.color_attributes.remove(me.color_attributes["AO"])
        me.color_attributes.active_color = me.color_attributes["Col"]
    pose_arms_for_ao(every, False)
    log("cloth occlusion baked")


def join(names, into):
    objs = [bpy.data.objects[n] for n in names]
    for x in bpy.context.scene.objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = into
    o.data.name = into
    return o


def export(path):
    for x in bpy.context.scene.objects:
        x.select_set(x.type == "MESH")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_tangents=True, export_materials="EXPORT")
    log("wrote", os.path.relpath(path, ROOT))


def main():
    os.makedirs(OUT, exist_ok=True)
    reset()
    if "--notex" not in sys.argv or "--texonly" in sys.argv:
        LT.robe(os.path.join(OUT, "lich_robe.png"), os.path.join(OUT, "lich_robe_n.png"))
        LT.cord(os.path.join(OUT, "lich_cord.png"))
        LT.fire(os.path.join(OUT, "lich_fire.png"))
        LT.noise_tex(os.path.join(OUT, "lich_noise.png"))
        log("tiling textures written")
        if "--texonly" in sys.argv:
            return
    bones = build_bones()
    bake_bone_atlas(bones, os.path.join(OUT, "lich_bone.png"))
    cloth = build_cloth()
    bake_cloth_ao(cloth, bones)
    for side in ("R", "L"):
        join(["Humerus" + side, "SleeveUpper" + side], "UpperArm" + side)
        join(["ForearmBones" + side, "SleeveBell" + side, "CordWrist" + side], "Forearm" + side)
    total = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            n = tri_count(o) * (2 if o.name.startswith("Phal") else 1)
            total += n
    log("total triangles (fingers counted for both hands): %d" % total)
    export(os.path.join(OUT, "lich.glb"))
    prev = None
    if "--preview" in sys.argv:
        prev = sys.argv[sys.argv.index("--preview") + 1]
        import bl
        bl.preview(prev, [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("Phal")], side=False)


if __name__ == "__main__":
    main()
