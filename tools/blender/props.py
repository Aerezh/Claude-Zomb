"""
The map's props, modelled in Blender: an oil drum (painted, dented, rusting),
a burn barrel (holes punched round its foot, its glow band inside), a wooden
crate (1 m: the game scales it), a pallet, a sandbag, a chain link and its
hook, a nail, a jersey barrier, and a dead sedan (body, glass, tyres, trim,
lights). Same sizes and origins as the props.gd builders they replace; all on
the ground at y = 0 except the link (centred) and the hook (hangs from 0).

    python3 tools/blender/props.py [--preview out_dir]  -> assets/models/props.glb
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import kit
import mats
from kit import G
from mathutils import Vector

bpy = bl.bpy


def lathe(name, prof, seg=24):
    """Revolve [(r, y)] (Godot: y up) round the vertical axis."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for r, y in prof:
        rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), y)) for i in range(seg)])
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            try:
                bm.faces.new((a[i], a[j], b[j], b[i]))
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def prism(name, pts, w, x=0.0):
    """Godot-style extrude: the outline [(z, y)] across x, `w` wide."""
    return bl._poly_mesh(name, [(-a, b) for a, b in pts], x - w / 2, x + w / 2)


def gbox(name, size, pos, rot=(0, 0, 0)):
    """A box given in Godot terms (size x, y, z; position x, y, z)."""
    o = bl.box(name, (size[0], size[2], size[1]), loc=G(*pos))
    o.rotation_euler = rot
    return o


def displace(o, strength, scale, sub=2, kind="CLOUDS", simple=True):
    if sub:
        bl.subsurf(o, sub, simple=simple)
    t = bpy.data.textures.new("d", kind)
    t.noise_scale = scale
    m = o.modifiers.new("disp", "DISPLACE")
    m.texture = t
    m.strength = strength
    m.texture_coords = "OBJECT"
    bl.apply(o, m)
    return o


def drum(hi):
    R = 0.29
    prof = [(0.0, 0.0), (R - 0.012, 0.0), (R + 0.008, 0.008), (R + 0.01, 0.022), (R, 0.03),
            (R, 0.27), (R + 0.012, 0.285), (R + 0.012, 0.305), (R, 0.32), (R, 0.56), (R + 0.012, 0.575), (R + 0.012, 0.595), (R, 0.61),
            (R, 0.85), (R + 0.01, 0.858), (R + 0.008, 0.874), (R - 0.012, 0.88), (R - 0.02, 0.872), (0.0, 0.866)]
    d = lathe("drum", prof, 48 if hi else 22)
    if hi:
        random.seed(3)
        for _ in range(3):   # dents
            a = random.uniform(0, math.tau)
            s = bl.bpy.ops.mesh.primitive_uv_sphere_add(radius=0.09, location=(math.cos(a) * (R + 0.07), math.sin(a) * (R + 0.07), random.uniform(0.15, 0.75)))
            bl.cut(d, bpy.context.object)
    parts = [d]
    for bx, bz in [(0.16, 0.06), (-0.12, -0.13)]:
        parts.append(lathe("bung", [(0, 0.866), (0.03, 0.866), (0.03, 0.878), (0.022, 0.882), (0, 0.882)], 12))
        parts[-1].location = (bx, -bz, 0)
    o = bl.join(parts, "drum")
    mats.paint_rust(o, (0.62, 0.62, 0.6), rust=0.35, scale=1.5)
    return o


def burn_barrel(hi):
    R = 0.3
    prof = [(0.0, 0.0), (R - 0.012, 0.0), (R + 0.008, 0.01), (R, 0.03), (R, 0.3), (R + 0.012, 0.315), (R, 0.33), (R, 0.6),
            (R + 0.012, 0.615), (R, 0.63), (R + 0.004, 0.94), (R + 0.014, 0.95), (R - 0.01, 0.95), (R - 0.016, 0.94),
            (R - 0.016, 0.1), (0.0, 0.1)]
    b = lathe("burn", prof, 48 if hi else 24)
    for v in b.data.vertices:      # the dents and the buckled rim, as the old one had
        p = v.co
        a = math.atan2(p.y, p.x)
        dent = 0.02 * math.exp(-((a - 0.8) / 0.35) ** 2 - ((p.z - 0.45) / 0.18) ** 2) + 0.014 * math.exp(-((a + 2.1) / 0.3) ** 2 - ((p.z - 0.75) / 0.12) ** 2)
        buckle = 0.012 * math.sin(a * 5.0) * min(max((p.z - 0.85) / 0.1, 0.0), 1.0)
        rr = math.hypot(p.x, p.y)
        if rr > 0.001:
            k = (rr - dent + buckle) / rr
            v.co = Vector((p.x * k, p.y * k, p.z + 0.008 * math.sin(a * 3.0) * min(max((p.z - 0.9) / 0.05, 0.0), 1.0)))
    holes = []
    for k in range(9):
        a = math.tau * k / 9.0
        h = bl.box("hole", (0.08, 0.035, 0.035), loc=(math.cos(a) * R, math.sin(a) * R, 0.16 + (k % 2) * 0.05))
        h.rotation_euler = (0, 0, a)
        holes.append(h)
    bl.cut(b, bl.cutters(holes))
    if hi:
        displace(b, 0.004, 0.08, sub=2)
    mats.paint_rust(b, (0.2, 0.18, 0.17), rust=1.0, scale=1.4, name="burnt")
    return b


def burn_glow(hi):
    g = lathe("glow", [(0.27, 0.11), (0.27, 0.3)], 24)
    mats.plain(g, (1.0, 0.6, 0.25), name="glow")
    return g


def crate(hi):
    s, t = 1.0, 0.07
    h = s * 0.5
    seg = 2 if hi else 1
    panel = bl.box("panel", (s - t * 0.6,) * 3, loc=(0, 0, h))
    if hi:      # the gaps between the boards of the side panels
        for k in range(1, 5):
            bl.cut(panel, bl.box("gap", (s + 0.1, s + 0.1, 0.006), loc=(0, 0, k * s / 5)))
    bl.bevel(panel, 0.004, seg)
    parts = [panel]
    for ax in range(3):
        for a in (-1, 1):
            for b in (-1, 1):
                sz = [t, t, t]
                sz[ax] = s
                p = [0.0, 0.0, h]
                p[(ax + 1) % 3] += a * (h - t * 0.5)
                p[(ax + 2) % 3] += b * (h - t * 0.5)
                e = bl.box("edge", tuple(sz), loc=tuple(p))
                bl.bevel(e, 0.006, seg)
                parts.append(e)
    for nx, ny in [(0, 1), (0, -1), (1, 0), (-1, 0)]:
        sgn = 1 if nx + ny > 0 else -1
        if nx == 0:     # a face across x: the brace turns about y
            d = bl.box("diag", ((s - t * 2.0) * 1.38, t * 0.5, t * 0.9), loc=(0, ny * (h - t * 0.2), h))
            d.rotation_euler = (0, sgn * math.pi / 4, 0)
        else:
            d = bl.box("diag", (t * 0.5, (s - t * 2.0) * 1.38, t * 0.9), loc=(nx * (h - t * 0.2), 0, h))
            d.rotation_euler = (sgn * math.pi / 4, 0, 0)
        bl.bevel(d, 0.005, seg)
        parts.append(d)
    o = bl.join(parts, "crate")
    mats.wood(o, (0.5, 0.38, 0.24), (0.27, 0.18, 0.11), axis="Z", weathered=0.35, scale=1.5)
    return o


def pallet(hi):
    parts = []
    seg = 2 if hi else 1

    def board(size, pos):
        b = gbox("board", size, pos)
        bl.bevel(b, 0.004, seg)
        if hi:
            displace(b, 0.0015, 0.03, sub=3)
        parts.append(b)
    for z in (-0.43, 0.0, 0.43):
        board((1.2, 0.022, 0.1), (0, 0.011, z))
        for x in (-0.53, 0.0, 0.53):
            board((0.14, 0.078, 0.1), (x, 0.061, z))
    for x in (-0.53, 0.0, 0.53):
        board((0.14, 0.022, 1.0), (x, 0.111, 0))
    random.seed(7)
    for k in range(5):
        x = -0.5 + k * 0.25
        board((0.14, 0.022 + random.uniform(-0.002, 0.002), 1.2), (x, 0.133, random.uniform(-0.01, 0.01)))
        for z in (-0.43, 0.0, 0.43):
            for dx in (-0.035, 0.035):
                n = bl.cyl("nail", 0.006, 0.004, loc=G(x + dx, 0.145, z), verts=8)
                parts.append(n)
    o = bl.join(parts, "pallet")
    mats.wood(o, (0.6, 0.5, 0.36), (0.36, 0.27, 0.17), axis="Y", weathered=0.6, scale=2.0)
    return o


def sandbag(hi):
    size = (0.62, 0.3, 0.42)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32 if hi else 16, ring_count=16 if hi else 8, radius=0.5)
    o = bpy.context.object
    o.name = "sandbag"
    for v in o.data.vertices:
        gx, gy, gz = v.co.x, v.co.z, -v.co.y
        sx = math.copysign(abs(gx * 2.0) ** 0.55 * 0.5, gx)
        sy = math.copysign(abs(gy * 2.0) ** 0.8 * 0.5, gy)
        sz = math.copysign(abs(gz * 2.0) ** 0.6 * 0.5, gz)
        v.co = Vector(G(sx * size[0], sy * size[1], sz * size[2]))
    if hi:
        displace(o, 0.012, 0.06, sub=1, simple=False)           # lumpy sand, creased cloth
        displace(o, 0.002, 0.008, sub=0)
        tie = bl.cyl("tie", 0.045, 0.06, loc=G(0.33, 0.0, 0.0), rot=(0, math.pi / 2, 0), verts=12)
        o = bl.union(o, tie)
    mats.burlap(o, (0.4, 0.33, 0.21))
    return o


def link(hi):
    rx, ry, w = 0.03, 0.052, 0.011
    N, M = (24, 10) if hi else (10, 5)
    me = bpy.data.meshes.new("link")
    bm = bmesh.new()
    rings = []
    for i in range(N):
        a = math.tau * i / N
        c = Vector((math.cos(a) * rx, 0, math.sin(a) * ry))
        t = Vector((-math.sin(a) * rx, 0, math.cos(a) * ry)).normalized()
        out = Vector((t.z, 0, -t.x))
        rings.append([bm.verts.new(c + (out * math.cos(math.tau * j / M) + Vector((0, 1, 0)) * math.sin(math.tau * j / M)) * w) for j in range(M)])
    for i in range(N):
        for j in range(M):
            a, b = rings[i], rings[(i + 1) % N]
            bm.faces.new((a[j], b[j], b[(j + 1) % M], a[(j + 1) % M]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("link", me)
    bpy.context.collection.objects.link(o)
    mats.steel(o, (0.32, 0.31, 0.3), rust=0.5)
    return o


def hook(hi):
    pts = [(0, 0, 0), (0, -0.1, 0), (0.035, -0.17, 0), (0.09, -0.2, 0), (0.14, -0.17, 0), (0.15, -0.12, 0)]
    parts = []
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(G(*a)), Vector(G(*b))
        c = bl.cyl("h", 0.018, (b - a).length + 0.006, loc=(a + b) / 2, verts=16 if hi else 8)
        c.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
        parts.append(c)
    tip = bl.bpy.ops.mesh.primitive_uv_sphere_add(radius=0.018, location=G(0.15, -0.12, 0), segments=12, ring_count=6)
    parts.append(bpy.context.object)
    o = bl.join(parts, "hook")
    mats.steel(o, (0.3, 0.29, 0.28), rust=0.5)
    return o


def nail(hi):
    o = lathe("nail", [(0, 0), (0.008, 0), (0.008, 0.004), (0, 0.005)], 12 if hi else 8)
    o.rotation_euler = (math.pi / 2, 0, 0)      # (as the old one: lying along z)
    mats.steel(o, (0.35, 0.34, 0.33), rust=0.6)
    return o


def jersey(hi):
    prof = [(-0.3, 0.0), (0.3, 0.0), (0.3, 0.08), (0.2, 0.25), (0.08, 0.9), (-0.08, 0.9), (-0.2, 0.25), (-0.3, 0.08)]
    # (the profile is in z/y and runs along x; the map turns it)
    o = prism("jersey", prof, 2.4)
    for sx in (-0.7, 0.7):        # the forklift slots at the foot
        bl.cut(o, gbox("slot", (0.3, 0.07, 0.8), (sx, 0.0, 0)))
    if hi:
        random.seed(11)
        chips = []
        for _ in range(14):
            x = random.uniform(-1.15, 1.15)
            sd = random.choice((-1, 1))
            c = gbox("chip", (random.uniform(0.04, 0.1),) * 3, (x, 0.9 if random.random() < 0.6 else random.uniform(0.1, 0.85), sd * 0.08))
            c.rotation_euler = (random.random(), random.random(), random.random())
            chips.append(c)
        bl.cut(o, bl.cutters(chips))
    bl.bevel(o, 0.012, 2 if hi else 1)
    if hi:
        displace(o, 0.003, 0.05, sub=0)
    mats.concrete(o, (0.46, 0.45, 0.41), stains=0.7)
    return o


def car(hi):
    seg = 2 if hi else 1
    body_pts = [(-2.25, 0.32), (-2.3, 0.55), (-2.2, 0.82), (-1.1, 0.9), (-0.75, 0.95), (1.2, 0.95), (1.55, 0.92), (2.2, 0.88), (2.3, 0.62),
                (2.25, 0.32), (1.85, 0.32), (1.78, 0.52), (1.6, 0.66), (1.2, 0.66), (1.02, 0.52), (0.95, 0.32), (-0.95, 0.32),
                (-1.02, 0.52), (-1.2, 0.66), (-1.6, 0.66), (-1.78, 0.52), (-1.85, 0.32)]
    body = prism("body", body_pts, 1.84)
    for z in (-2.3, 2.3):           # lamp recesses
        for sx in (-1, 1):
            bl.cut(body, gbox("rec", (0.32, 0.15, 0.06), (sx * 0.68, 0.68, z)))
    if hi:      # panel seams: doors, bonnet, boot
        for z in (-0.72, 0.28, 1.2):
            bl.cut(body, gbox("seam", (2.0, 0.6, 0.006), (0, 0.65, z)))
        for z in (-1.1, 1.55):
            bl.cut(body, gbox("seam", (1.7, 0.006, 0.02), (0, 0.92, z)))
    bl.bevel(body, 0.035, seg + 1, angle=25)
    if hi:
        random.seed(5)
        dents = []
        for _ in range(5):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=random.uniform(0.15, 0.3),
                                                 location=G(random.choice((-1, 1)) * random.uniform(1.0, 1.08), random.uniform(0.45, 0.8), random.uniform(-2.0, 2.0)))
            dents.append(bpy.context.object)
        bl.cut(body, bl.cutters(dents))
    roof = prism("roof", [(-0.26, 1.36), (0.98, 1.36), (0.98, 1.42), (-0.26, 1.42)], 1.6)
    bl.bevel(roof, 0.02, seg)
    pillars = []
    for a, b in [((-0.78, 0.95), (-0.22, 1.38)), ((1.45, 0.95), (0.95, 1.38)), ((0.3, 0.95), (0.38, 1.38))]:
        for sx in (-1, 1):
            pa, pb = Vector(G(sx * 0.8, a[1], a[0])), Vector(G(sx * 0.8, b[1], b[0]))
            c = bl.box("pillar", (0.06, 0.08, (pb - pa).length), loc=(pa + pb) / 2)
            c.rotation_euler = (pb - pa).to_track_quat("Z", "Y").to_euler()
            pillars.append(c)
    shell = bl.join([body, roof] + pillars, "car_body")
    mats.paint_rust(shell, (0.62, 0.62, 0.6), rust=0.45, scale=0.5)
    glass = prism("car_glass", [(-0.78, 0.94), (-0.22, 1.38), (0.95, 1.38), (1.45, 0.94)], 1.62)
    bl.bevel(glass, 0.02, seg)
    mats.plain(glass, (0.05, 0.06, 0.07), var=0.4, scale=3.0, rough=0.2, name="glass")
    tyres, trim = [], []
    for w in [(-0.86, 0.34, -1.4), (0.86, 0.34, -1.4), (-0.86, 0.34, 1.4), (0.86, 0.3, 1.4)]:
        t = lathe("tyre", [(0.2, -0.11), (0.3, -0.11), (0.34, -0.08), (0.35, 0.0), (0.34, 0.08), (0.3, 0.11), (0.2, 0.11), (0.2, -0.11)], 32 if hi else 18)
        if hi:
            treads = [bl.box("tr", (0.03, 0.4, 0.2), loc=(0.355 * math.cos(math.tau * k / 36), 0.355 * math.sin(math.tau * k / 36), 0)) for k in range(36)]
            for k, tr in enumerate(treads):
                tr.rotation_euler = (0, 0, math.tau * k / 36)
            bl.cut(t, bl.cutters(treads))
        t.rotation_euler = (0, math.pi / 2, 0)
        t.location = G(*w)
        tyres.append(t)
        hb = lathe("hub", [(0.0, 0.1), (0.21, 0.1), (0.2, 0.06), (0.12, 0.05), (0.06, 0.08), (0.0, 0.085)], 24 if hi else 14)
        hb.rotation_euler = (0, math.pi / 2 * (1 if w[0] > 0 else -1), 0)
        hb.location = G(*w)
        trim.append(hb)
    ty = bl.join(tyres, "car_tyres")
    mats.plain(ty, (0.07, 0.07, 0.07), var=0.3, scale=6.0, rough=0.9, name="rubber")
    for z in (-2.3, 2.3):
        b = gbox("bumper", (1.86, 0.14, 0.12), (0, 0.42, z))
        bl.bevel(b, 0.03, seg)
        trim.append(b)
    for sx in (-1, 1):
        m = gbox("mirror", (0.18, 0.1, 0.12), (sx * 1.0, 1.0, -0.62))
        bl.bevel(m, 0.02, seg)
        trim.append(m)
        for z in (-0.45, 0.55):
            trim.append(gbox("handle", (0.03, 0.03, 0.16), (sx * 0.93, 0.82, z)))
    for k in range(4):
        trim.append(gbox("grille", (1.0, 0.025, 0.03), (0, 0.6 + k * 0.05, -2.31)))
    tr = bl.join(trim, "car_trim")
    mats.steel(tr, (0.35, 0.35, 0.36), rust=0.5)
    lights = []
    for sx in (-1, 1):
        lights.append(gbox("hl", (0.3, 0.14, 0.04), (sx * 0.66, 0.66, -2.28)))
        lights.append(gbox("tl", (0.3, 0.12, 0.04), (sx * 0.7, 0.7, 2.28)))
    li = bl.join(lights, "car_lights")
    mats.plain(li, (0.5, 0.48, 0.42), var=0.3, scale=20.0, rough=0.3, name="lens")
    return {"car_body": shell, "car_glass": glass, "car_tyres": ty, "car_trim": tr, "car_lights": li}


def build(hi):
    out = {"drum": drum(hi), "burn_barrel": burn_barrel(hi), "burn_glow": burn_glow(hi), "crate": crate(hi),
           "pallet": pallet(hi), "sandbag": sandbag(hi), "link": link(hi), "hook": hook(hi), "nail": nail(hi),
           "jersey": jersey(hi)}
    out.update(car(hi))
    return out


if __name__ == "__main__":
    kit.run("props", build, {"car_body": 1024, "crate": 1024, "pallet": 1024, "jersey": 1024, "car_glass": 256,
                             "car_tyres": 512, "car_trim": 512, "car_lights": 128, "burn_glow": 64, "link": 128, "hook": 128,
                             "nail": 64}, preview=bl.arg("--preview"))
