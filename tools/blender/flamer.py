"""
THE BRAZIER (DEFS index 11, model "flamer"), modelled in Blender: an original heavy flamethrower
in a grimdark, gothic-industrial style: a hand-forged war relic, blackened riveted iron and dull
brass, a glowing ignition chamber pierced with lancet windows, a skull boss, a finned flame tube in
a pierced arched heat shroud, a flared nozzle crowned with iron spires, an oxblood fuel canister
with a sight glass, a red wax seal and parchment strips, chains, a pressure gauge and a valve wheel.
No real or published design stands behind it: every part is this game's own (no emblem, no
faction symbol, no copied kit or game weapon).

  Overall (Godot frame, m; bore on y 0, muzzle forward along -z, x to the right):
    1.0 long (nozzle prongs z -0.82 .. backplate z +0.178; shortened from the spec's 1.06 so the
    backplate doesn't crowd the first-person view), 0.33 tall (carry handle apex y +0.12 ..
    front grip pommel y -0.205), 0.17 wide (primer pump x -0.083 .. valve wheel x +0.089).
    Ignition chamber: a drum 130 across, z -0.05..+0.11, three brass hoops with 16 domed rivets
    each, three lancet slots (12 x 55, pointed arch, y -0.024..+0.031: above the primer pump, so the
    player sees them glow) a side over the glowing core, a domed rear cap
    with a brass boss; the skull boss (45 tall) on the upper left between the front hoops.
    Flame tube 60 across to z -0.72, 12 brass fins (85) over its first 200 mm; heat shroud: an
    octagon 95 across the flats, z -0.25..-0.66, end bands and a middle band (the front grip's
    clamp ring), two rows of lancet windows a side (on the side and the upper diagonal flats).
    Nozzle: a flared bell 70 -> 120, a brass lip, eight iron spires round the mouth, a dark throat.
    Pilot burner: a 12 mm brass pipe under the shroud, its tip bent up 30 deg at (0, -0.068, -0.775)
    in a three-wire spark guard. Fuel canister: 95 x 260 along z, centre (0, -0.118, -0.20),
    oxblood enamel, brass bands, domed caps, a sight glass (14 x 120) on its left, a wax seal with
    two parchment strips, a carry ring on the front cap, a coupling neck at its rear top leaning up
    and forward into the brass socket fed from the manifold (so pulling the canister back and down,
    along the neck, unplugs it). Clamp: an iron strap round the canister's front third, hinged on
    the left at (-0.055, -0.085, -0.28) with its thumb lever. Rear grip: dark oiled wood with iron
    straps, raked 0.25 rad; a heavy iron lever trigger in a big flat-bar guard. Front grip: an iron
    post with a wooden sleeve under the middle band, its axis (as the left hand's hold) leaning
    0.25 rad (top forward). Carry handle: a pointed (gothic) arch on top with a hanging chain.
    Pressure gauge (52) on the chamber's top left facing up and back; a five-spoke valve wheel (60,
    oxblood rim) on the right; a brass primer pump on the left; a squared iron backplate with
    brass corner caps, a quatrefoil boss, two brass pinnacles and a hanging chain loop.

  Objects (-> assets/models/flamer.glb; each a mesh, origin at its pivot; scripts/guns/flamer.gd):
    flamer_body      iron, brass, copper and bone (vertex colours), baked: everything fixed.
    flamer_wood      the two grips' wood, baked.
    flamer_tube      the flame tube and the nozzle bell: NOT baked (the game gives them its gun-metal
                     material so the rig's heat glow reaches them).
    flamer_core      the ignition chamber's glowing core (seen through the lancet slots): glow.
    flamer_throat    the nozzle's throat, faces turned to the front: glow.
    flamer_dial      the gauge's face (the decal atlas: ticks, a red sector).
    flamer_canister  the canister (the "mag"), origin (0, -0.118, -0.20), baked.
    flamer_glass     its sight glass (same origin): glow.
    flamer_parch     the parchment strips on its seal (same origin), the decal atlas (writing).
    flamer_clamp     the clamp strap and lever, origin (-0.055, -0.085, -0.28): turns about z.
    flamer_trigger   origin (0, -0.072, 0.035): turns about x.
    flamer_primer    the primer pump's plunger and knob, origin (-0.07, -0.02, 0.09): slides +z.
    flamer_valve     the valve wheel in ITS OWN frame (axle along +z, centred on the origin);
                     the game turns local z onto the gun's +x at (0.086, 0.012, 0.062).
    flamer_needle    the gauge needle in its own frame (hub at the origin, in the xy plane, pointing
                     at (-sin 0.8, cos 0.8)); the game places it on the dial.

    python3 tools/blender/flamer.py [--preview out_dir]   # build, bake, export assets/models/flamer.glb
    python3 tools/blender/flamer.py --shapes out_dir      # just the shapes: quick orthographic views
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import mats
from helios import (obj, loft, circ, rrect, at_z, lathe, sweep_open, prism, box, cyl_x, cyl_z,
                    fillet, resample, rot_z, move, cut, join, pivot, bev, tube3, annulus, tris,
                    sharp_ngons, tri_beauty, TO_BL)
from mathutils import Matrix, Vector

bpy = bl.bpy

# pivots and spots (Godot space), the contract with scripts/guns/flamer.gd
P_CANISTER = (0.0, -0.118, -0.20)
P_CLAMP = (-0.055, -0.085, -0.28)
P_TRIG = (0.0, -0.072, 0.035)
P_PRIMER = (-0.07, -0.02, 0.09)
P_VALVE = (0.086, 0.012, 0.062)
P_GAUGE = (-0.045, 0.07, 0.07)
G_N = Vector((-0.35, 0.7, 0.62)).normalized()           # the gauge's face normal (up and back, a little left)
RH = Vector((0.0, -0.125, 0.065))                         # the right hand on the rear grip's axis
RAKE = 0.25
LH = Vector((0.0, -0.17, -0.42))                          # the left hand on the front grip's axis
FRAKE = 0.25
CY = P_CANISTER[1]
CR = 0.0475                                               # the canister's radius
DRUM_R = 0.065
OCT_A = 0.0475                                            # the shroud's apothem (95 across the flats)
SH_Z = (-0.66, -0.25)


# ---------------------------------------------------------------- small helpers
def place(o, origin, X, Y, Z):
    """A part built in its own frame, put in place: local x, y, z -> X, Y, Z at origin."""
    X, Y, Z = Vector(X), Vector(Y), Vector(Z)
    m = Matrix(((X.x, Y.x, Z.x, origin[0]), (X.y, Y.y, Z.y, origin[1]), (X.z, Y.z, Z.z, origin[2]), (0, 0, 0, 1)))
    o.data.transform(m)
    return o


def frame_z(z):
    """An orthonormal frame whose z is `z`."""
    z = Vector(z).normalized()
    ref = Vector((0, 1, 0)) if abs(z.y) < 0.9 else Vector((1, 0, 0))
    x = ref.cross(z).normalized()
    y = z.cross(x)
    return x, y, z


def along(o, a, b):
    """A part built along local z from 0 to 1 (unit length) stretched from a to b."""
    a, b = Vector(a), Vector(b)
    x, y, z = frame_z(b - a)
    L = (b - a).length
    return place(o, a, x, y, z * L)


def rod(name, a, b, r, n=8):
    o = lathe(name, [(0.0, r), (1.0, r)], n, 0.0, 0.0)
    return along(o, a, b)


def dome(name, r, h, n=8, m=3):
    """A domed rivet head along local z (base at 0)."""
    prof = [(h * math.sin(math.pi / 2 * i / m), r * math.cos(math.pi / 2 * i / m)) for i in range(m)] + [(h, 0.0004)]
    return lathe(name, [(-0.0008, r)] + prof, n, 0.0, 0.0)


def rivet(name, p, nrm, r=0.0032, hi=False):
    x, y, z = frame_z(nrm)
    return place(dome(name, r, r * 0.65, 8 if hi else 6, 3 if hi else 2), p, x, y, z)


def ellipsoid(name, c, rx, ry, rz, n=12, m=8):
    prof = [(-rz * math.cos(math.pi * i / m), max(1e-4, math.sin(math.pi * i / m))) for i in range(m + 1)]
    o = lathe(name, prof, n, 0.0, 0.0)
    for v in o.data.vertices:
        v.co.x *= rx
        v.co.y *= ry
    move(o, c)
    return o


def oct_loop(apo):
    """A regular octagon with apothem `apo`, flats at top, bottom and the sides; from the top
    turning toward +x (as circ)."""
    R = apo / math.cos(math.pi / 8)
    return [(R * math.sin(math.radians(22.5 + 45 * k)), R * math.cos(math.radians(22.5 + 45 * k))) for k in range(8)]


def oct_ring(name, z0, z1, a_out, a_in):
    po, pi_ = oct_loop(a_out), oct_loop(a_in)
    return loft(name, [at_z(po, z0), at_z(po, z1), at_z(pi_, z1), at_z(pi_, z0)], closed=True)


def lancet(w, h, n=4):
    """A lancet window's outline (u across, v up), its foot at v 0: straight sides and a pointed,
    equilateral arch on top (the gothic window)."""
    hs = h - w * math.sqrt(3) / 2
    pts = [(-w / 2, 0.0), (w / 2, 0.0), (w / 2, hs)]
    # right arc: centred on the left jamb's top, radius w
    for i in range(1, n + 1):
        a = math.radians(60.0 * i / n)
        pts.append((-w / 2 + w * math.cos(a), hs + w * math.sin(a)))
    for i in range(1, n):
        a = math.radians(120.0 + 60.0 * i / n)
        pts.append((w / 2 + w * math.cos(a), hs + w * math.sin(a)))
    pts.append((-w / 2, hs))
    return pts


def fix_normals(o, want):
    """Turn every face toward want(face centre) (open shells that recalc can't orient)."""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    flip = [f for f in bm.faces if f.normal.dot(want(f.calc_center_median())) < 0]
    bmesh.ops.reverse_faces(bm, faces=flip)
    bm.to_mesh(me)
    bm.free()
    return o


def obj_raw(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.validate()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def link(name, c, t, side, L=0.019, W=0.012, r=0.0022, n=6, m=10):
    """A chain link: a stadium of wire, centred at c, long along t, its plane holding `side`."""
    t = Vector(t).normalized()
    s = Vector(side)
    s = (s - t * s.dot(t)).normalized()
    hl, hw = (L - W) / 2, W / 2 - r
    path = resample(fillet([(-hl - hw, 0), (-hl, hw), (hl, hw), (hl + hw, 0), (hl, -hw), (-hl, -hw)], hw * 0.9, 2), m)
    rings = []
    for i, (u, v) in enumerate(path):
        p = Vector((u, v))
        q = Vector(path[(i + 1) % m]) - Vector(path[i - 1])
        tn = Vector((q.x, q.y, 0)).normalized()
        nn = Vector((-tn.y, tn.x, 0))
        ring = []
        for k in range(n):
            b = math.tau * k / n
            d = nn * math.cos(b) + Vector((0, 0, 1)) * math.sin(b)
            ring.append(Vector((p.x, p.y, 0)) + d * r)
        rings.append(ring)
    o = loft(name, rings, closed=True)
    return place(o, c, t, s, t.cross(s))


def chain(name, a, b, links, sag, hi, first_side=None):
    """A chain of `links` hanging from a to b, sagging `sag` at its middle."""
    a, b = Vector(a), Vector(b)
    pts = []
    for i in range(links + 1):
        s = i / links
        pts.append(a.lerp(b, s) + Vector((0, -sag * math.sin(math.pi * s), 0)))
    side0 = Vector(first_side or (1, 0, 0))
    out = []
    for i in range(links):
        p, q = pts[i], pts[i + 1]
        t = q - p
        side = side0 if i % 2 == 0 else t.cross(side0)
        out.append(link("%s%d" % (name, i), (p + q) / 2, t, side, L=t.length + 0.006, n=6 if hi else 5, m=12 if hi else 8))
    return out


# ---------------------------------------------------------------- colours (linear) and their wear
IRON = ((0.026, 0.024, 0.022), (0.20, 0.19, 0.18), (0.11, 0.045, 0.018))      # base, worn edge, recess (rust)
BRASS = ((0.30, 0.19, 0.06), (0.72, 0.52, 0.20), (0.06, 0.06, 0.03))
COPPER = ((0.30, 0.11, 0.045), (0.62, 0.30, 0.14), (0.05, 0.08, 0.06))
BONE = ((0.42, 0.36, 0.25), (0.62, 0.56, 0.44), (0.05, 0.035, 0.025))
OXBLOOD = ((0.13, 0.016, 0.012), (0.25, 0.24, 0.23), (0.04, 0.012, 0.01))
WAX = ((0.30, 0.012, 0.01), (0.45, 0.05, 0.03), (0.10, 0.004, 0.004))
DARKIRON = ((0.018, 0.017, 0.016), (0.20, 0.19, 0.18), (0.06, 0.03, 0.015))


def paint(o, spec, fn=None):
    """Vertex colours: col (base), wcol (what a worn edge shows), ccol (what collects in recesses).
    fn(co) -> spec, per vertex, when a part mixes finishes."""
    me = o.data
    attrs = [me.color_attributes.get(n) or me.color_attributes.new(n, "FLOAT_COLOR", "POINT") for n in ("col", "wcol", "ccol")]
    for i, v in enumerate(me.vertices):
        s = fn(v.co) if fn else spec
        for k in range(3):
            attrs[k].data[i].color = (*s[k], 1.0)
    return o


def J(name, groups):
    objs = []
    for os_, c in groups:
        for o in os_:
            if o is None:
                continue
            if callable(c):
                paint(o, None, c)
            else:
                paint(o, c)
            objs.append(o)
    o = join(objs, name) if len(objs) > 1 else objs[0]
    o.name = name
    o.data.name = name
    return o


# ---------------------------------------------------------------- the ignition chamber
SLOT_Z = [-0.0185, -0.0005, 0.0175]
HOOP_Z = [-0.035, 0.0305, 0.096]


def drum_parts(hi):
    n = 48 if hi else 28
    out = []
    shell = annulus("drum", -0.046, 0.104, 0.056, DRUM_R, n)
    front = lathe("drum_front", [(-0.064, 0.0315), (-0.056, 0.042), (-0.050, 0.055), (-0.046, DRUM_R - 0.0005), (-0.040, DRUM_R - 0.0005), (-0.040, 0.03)], n)
    cap = lathe("drum_cap", [(0.100, DRUM_R - 0.0005), (0.108, 0.0655), (0.117, 0.061), (0.126, 0.052), (0.133, 0.040), (0.138, 0.026), (0.140, 0.012), (0.1405, 0.001)], n)
    cutters = []
    for sx in (-1, 1):
        for zc in SLOT_Z:
            pts = [(zc + u, -0.024 + v) for u, v in lancet(0.012, 0.055, 4 if hi else 3)]
            x0, x1 = (0.03, 0.08) if sx > 0 else (-0.08, -0.03)
            cutters.append(prism("slot", pts, x0, x1))
    cut(shell, cutters)
    if hi:
        bev(shell, 0.0012, 2, 40)
    out += [shell, front, cap]
    # the slots' iron sills: a heavier frame round each grille (a pointed arch over all three)
    for sx in (-1, 1):
        outer = [(u, -0.030 + v) for u, v in lancet(0.058, 0.072, 6 if hi else 4)]
        inner = [(u, -0.027 + v) for u, v in lancet(0.052, 0.066, 6 if hi else 4)]
        # a frame: the outline as a ring band standing 2.5 mm proud of the drum's side (in its tangent plane)
        ring = []
        for (u0, v0), (u1, v1) in zip(resample(outer, 24), resample(inner, 24)):
            ring.append(((u0, v0), (u1, v1)))
        verts, faces = [], []
        m = len(ring)
        for (u0, v0), (u1, v1) in ring:
            for (u, v), d in (((u0, v0), 0.0), ((u0, v0), 0.0028), ((u1, v1), 0.0028), ((u1, v1), 0.0)):
                xx = math.sqrt(max(DRUM_R ** 2 - v ** 2, 0.0)) - 0.0015 + d
                verts.append((sx * xx, v, (SLOT_Z[1]) + u))
        for i in range(m):
            j = (i + 1) % m
            for k in range(4):
                a, b = i * 4 + k, i * 4 + (k + 1) % 4
                c, d = j * 4 + (k + 1) % 4, j * 4 + k
                faces.append((a, b, c, d))
        out.append(obj("grille_frame", verts, faces))
    return out


def hoop_parts(hi):
    out = []
    n = 48 if hi else 28
    for z in HOOP_Z:
        out.append(annulus("hoop", z - 0.004, z + 0.004, DRUM_R - 0.002, DRUM_R + 0.0042, n, ch=0.0012))
    return out


def hoop_rivets(hi):
    out = []
    for z in HOOP_Z:
        for k in range(16):
            a = math.tau * (k + 0.5) / 16
            d = Vector((math.sin(a), math.cos(a), 0.0))
            # (none under the carry handle's foot, the skull, the gauge stem or the valve)
            p = Vector((0, 0, z)) + d * (DRUM_R + 0.0042)
            out.append(rivet("rv", p, d, 0.0028, hi))
    return out


def cap_boss(hi):
    n = 24 if hi else 14
    out = [lathe("boss", [(0.138, 0.024), (0.142, 0.024), (0.146, 0.021), (0.150, 0.014), (0.152, 0.004), (0.1525, 0.0005)], n)]
    # eight rivets round the dome
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        d = Vector((math.sin(a), math.cos(a), 0.0))
        p = Vector((0, 0, 0.128)) + d * 0.050
        nrm = (d * 0.75 + Vector((0, 0, 0.66))).normalized()
        out.append(rivet("crv", p, nrm, 0.0034, hi))
    return out


def core_part(hi):
    return cyl_z("core", 0.0, 0.0, 0.054, -0.036, 0.028, 16)


# ---------------------------------------------------------------- the skull boss
SKULL_DIR = Vector((-math.cos(math.radians(58)), math.sin(math.radians(58)), 0.0))


def skull_parts(hi):
    """A plain human skull of this gun's own design, cast as a boss: face outward (SKULL_DIR), crown
    toward the muzzle; 45 mm crown to jaw. Built facing local +z, crown local +y."""
    n, m = (20, 12) if hi else (12, 7)
    K = 1.15
    cran = ellipsoid("cran", (0, 0.0055, -0.003), 0.0175, 0.0165, 0.0165, n, m)
    face = ellipsoid("face", (0, -0.0095, 0.0025), 0.0125, 0.0105, 0.012, n, m)
    jaw = ellipsoid("jaw", (0, -0.0175, 0.0005), 0.0105, 0.0058, 0.0105, n, m)
    cheeks = [ellipsoid("cheek", (sx * 0.0115, -0.004, 0.006), 0.0055, 0.0042, 0.0060, 10 if hi else 8, 6 if hi else 5) for sx in (-1, 1)]
    brow = ellipsoid("brow", (0, 0.0028, 0.0095), 0.0150, 0.0050, 0.0062, n, 6 if hi else 5)
    sk = cran
    for p in [face, jaw, brow] + cheeks:
        bl.union(sk, p)
    cutters = [ellipsoid("eye", (sx * 0.0068, -0.0012, 0.0158), 0.0054, 0.0050, 0.0062, 12 if hi else 8, 8 if hi else 6) for sx in (-1, 1)]
    nz = obj("nose", [(-0.0028, -0.0062, 0.010), (0.0028, -0.0062, 0.010), (0.0, -0.0128, 0.010),
                      (-0.0028, -0.0062, 0.030), (0.0028, -0.0062, 0.030), (0.0, -0.0128, 0.030)],
             [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])
    cutters.append(nz)
    # the teeth: a row of grooves across the mouth line
    teeth = []
    for k in range(-3, 4):
        teeth.append(box("tooth", k * 0.0029 - 0.00045, k * 0.0029 + 0.00045, -0.0185, -0.0118, 0.006, 0.03))
    teeth.append(box("mouth", -0.0105, 0.0105, -0.0154, -0.0146, 0.008, 0.03))
    cutters += teeth if hi else [teeth[-1]]
    cut(sk, cutters)
    if hi:
        bev(sk, 0.0005, 1, 50)
    sk.data.transform(Matrix.Scale(K, 4))
    # sink it into the drum: built facing +z, crown +y
    up = Vector((0, 0, -1))                       # the crown toward the muzzle
    fz = SKULL_DIR
    fx = up.cross(fz).normalized()
    c = fz * (DRUM_R + 0.0105 * K) + Vector((0, 0, -0.0015))
    place(sk, c, fx, up, fz)
    return [sk]


# ---------------------------------------------------------------- flame tube, fins, shroud, nozzle
def tube_parts(hi):
    n = 32 if hi else 20
    tube = cyl_z("tube", 0.0, 0.0, 0.030, -0.699, -0.06, n)
    nb = 40 if hi else 24
    bell = lathe("bell", [(-0.652, 0.0300), (-0.652, 0.0365), (-0.664, 0.0375), (-0.700, 0.0405), (-0.735, 0.0455), (-0.762, 0.0515),
                          (-0.782, 0.0570), (-0.793, 0.0598), (-0.793, 0.0545), (-0.775, 0.0490), (-0.745, 0.0400), (-0.715, 0.0320),
                          (-0.700, 0.0280), (-0.700, 0.0260)], nb, closed=True)
    return [tube, bell]


def throat_part(hi):
    n = 24 if hi else 18
    prof = [(-0.701, 0.0005), (-0.701, 0.0262), (-0.716, 0.0318), (-0.746, 0.0396), (-0.776, 0.0486), (-0.7915, 0.0538)]
    rings = [at_z(circ(0.0, 0.0, r, n), z) for z, r in prof]
    verts = [p for r in rings for p in r]
    faces = []
    for k in range(len(rings) - 1):
        a, b = k * n, (k + 1) * n
        for i in range(n):
            j = (i + 1) % n
            faces.append((a + i, a + j, b + j, b + i))
    o = obj_raw("throat", verts, faces)
    return fix_normals(o, lambda c: Vector((-c.x, -c.y, -0.05 - abs(c.z) * 0.0)).normalized() + Vector((0, 0, -0.6)))


def fin_parts(hi):
    n = 36 if hi else 22
    out = []
    for k in range(12):
        z = -0.068 - k * 0.0162
        out.append(annulus("fin", z - 0.0013, z + 0.0013, 0.0292, 0.0425, n, ch=0.0006 if hi else 0.0))
    # a heavier collar at each end of the finned length
    out.append(annulus("fcollar", -0.064, -0.056, 0.029, 0.037, n, ch=0.001))
    out.append(annulus("fcollar", -0.252, -0.244, 0.029, 0.037, n, ch=0.001))
    return out


SH_BANDS = [(-0.66, -0.64), (-0.455, -0.437), (-0.27, -0.25)]


def lancet_rows():
    """Where the shroud's windows are: (z centre, flat angle) for both rows a side."""
    out = []
    segs = [(-0.637, -0.458), (-0.434, -0.273)]
    for z0, z1 in segs:
        k = 5
        step = (z1 - z0) / k
        for i in range(k):
            zc = z0 + step * (i + 0.5)
            for ang in (90.0, 45.0, -90.0, -45.0):          # the side flats and the upper diagonals
                out.append((zc, ang))
    return out


def shroud_parts(hi):
    out = []
    sl = oct_ring("sleeve", SH_Z[0] + 0.018, SH_Z[1] - 0.018, OCT_A, OCT_A - 0.0055)
    cutters = []
    for zc, ang in lancet_rows():
        pts = [(zc + u, -0.0135 + v) for u, v in lancet(0.0105, 0.027, 4 if hi else 3)]
        if ang > 0:
            # built on the right flat (normal +x), turned up onto its flat about the bore
            c = prism("lw", pts, OCT_A - 0.012, OCT_A + 0.01)
            rot_z(c, math.radians(90.0 - ang), 0.0, 0.0)
        else:
            # on the left flat (normal -x): its arch still points up (toward the top flat)
            c = prism("lw", pts, -OCT_A - 0.01, -OCT_A + 0.012)
            rot_z(c, math.radians(-90.0 - ang), 0.0, 0.0)
        cutters.append(c)
    cut(sl, cutters)
    if hi:
        bev(sl, 0.0009, 1, 40)
    out.append(sl)
    for z0, z1 in SH_BANDS:
        b = oct_ring("band", z0, z1, OCT_A + 0.0038, 0.0305 if z0 in (-0.66, -0.27) else OCT_A - 0.004)
        if hi:
            bev(b, 0.0012, 2, 30)
        out.append(b)
    return out


def shroud_rivets(hi):
    out = []
    for z0, z1 in SH_BANDS:
        zc = (z0 + z1) / 2
        for k in range(8):
            a = math.radians(45 * k)
            d = Vector((math.sin(a), math.cos(a), 0))
            if (z0, z1) == (-0.455, -0.437) and k == 4:
                continue                                  # (the front grip's lug)
            out.append(rivet("srv", Vector((0, 0, zc)) + d * (OCT_A + 0.0038), d, 0.0033, hi))
    return out


def nozzle_iron(hi):
    """The fixed parts of the nozzle: brass lip and base ring, eight iron spires round the mouth,
    eight ribs down the bell between them (baked with the body)."""
    out = []
    n = 40 if hi else 24
    out.append(annulus("lip", -0.801, -0.791, 0.0548, 0.0628, n, ch=0.0015))
    out.append(annulus("bring", -0.668, -0.652, 0.0352, 0.0405, n, ch=0.0015))
    for k in range(8):
        a = math.tau * k / 8
        d = Vector((math.sin(a), math.cos(a), 0))
        s = Vector((math.cos(a), -math.sin(a), 0))
        # a spire: a four-sided spike from the lip, leaning forward and out (base 9 x 9, 25 long)
        base = Vector((0, 0, -0.797)) + d * 0.0595
        tipd = (Vector((0, 0, -1)) * 0.82 + d * 0.57).normalized()
        tip = base + tipd * 0.026
        bw = 0.0048
        u = d.cross(tipd).normalized()
        v = tipd.cross(u).normalized()
        vs = [base + u * bw + v * bw, base - u * bw + v * bw, base - u * bw - v * bw, base + u * bw - v * bw,
              base + tipd * 0.008 + u * bw * 0.85 + v * bw * 0.85, base + tipd * 0.008 - u * bw * 0.85 + v * bw * 0.85,
              base + tipd * 0.008 - u * bw * 0.85 - v * bw * 0.85, base + tipd * 0.008 + u * bw * 0.85 - v * bw * 0.85, tip]
        fs = [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)]
        out.append(obj("spire", vs, fs))
        # a rib down the bell, between this spire and the next
        a2 = a + math.tau / 16
        d2 = Vector((math.sin(a2), math.cos(a2), 0))
        pts = [(-0.666, 0.0405), (-0.700, 0.0435), (-0.735, 0.0485), (-0.762, 0.0545), (-0.784, 0.0600), (-0.790, 0.0620)]
        rings = []
        s2 = Vector((math.cos(a2), -math.sin(a2), 0))
        for z, r in pts:
            c = Vector((0, 0, z)) + d2 * (r - 0.002)
            rings.append([tuple(c + s2 * 0.0022), tuple(c + d2 * 0.0035 + s2 * 0.0014), tuple(c + d2 * 0.0035 - s2 * 0.0014), tuple(c - s2 * 0.0022)])
        out.append(loft("rib", rings))
    return out


# ---------------------------------------------------------------- the carry handle and its chain
def handle_y(z):
    """The handle's centreline height over z: a pointed arch from the drum (z -0.025) to the shroud
    (z -0.295)."""
    za, zb = -0.025, -0.295
    t = (z - (za + zb) / 2) / ((za - zb) / 2)              # -1 at the front foot, +1 at the rear
    base = 0.0475 + (0.0625 - 0.0475) * (t + 1) / 2
    return base + 0.066 * max(0.0, 1 - abs(t)) ** 0.55


def handle_parts(hi):
    out = []
    zs = [-0.025 + (-0.27) * (i / 40) for i in range(41)] if hi else [-0.025 + (-0.27) * (i / 22) for i in range(23)]
    path = [(z, handle_y(z)) for z in zs]
    out.append(sweep_open("handle", path, 0.0085, 0.0075, 12 if hi else 8))
    for zf, yf in ((-0.025, 0.0625), (-0.295, 0.0475)):
        out.append(box("hfoot", -0.011, 0.011, yf - 0.006, yf + 0.004, zf - 0.016, zf + 0.016))
        for dz in (-0.010, 0.010):
            out.append(rivet("hrv", Vector((0, yf + 0.004, zf + dz)), (0, 1, 0), 0.0028, hi))
    # cusps: two small points under each arc (gothic tracery)
    for zc in (-0.095, -0.225):
        y = handle_y(zc) - 0.005
        vs = [(-0.004, y, zc - 0.012), (0.004, y, zc - 0.012), (0.004, y, zc + 0.012), (-0.004, y, zc + 0.012), (0.0, y - 0.012, zc)]
        out.append(obj("cusp", vs, [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]))
    return out


def chain_parts(hi):
    a = (0.0, handle_y(-0.262) - 0.006, -0.262)
    b = (0.0, OCT_A + 0.010, -0.402)
    eye = [annulus("eye", -0.0025, 0.0025, 0.0028, 0.0058, 12 if hi else 8)]
    place(eye[0], (0.0, OCT_A + 0.006, -0.40), (0, 0, 1), (0, 1, 0), (1, 0, 0))
    return chain("chn", a, b, 6, 0.028, hi, (0, 0, 1)) + eye


# ---------------------------------------------------------------- the pilot burner
PILOT_TIP = Vector((0.0, -0.068, -0.775))


def pilot_parts(hi):
    out = []
    pts = [(0.02, -0.062, -0.034), (0.02, -0.058, -0.075), (0.02, -0.058, -0.40), (0.02, -0.058, -0.62),
           (0.012, -0.066, -0.685), (0.003, -0.082, -0.728), (0.0, -0.084, -0.748), (0.0, -0.0745, -0.7645)]
    p, S = tube3("pilot", pts, 0.006, 10 if hi else 7, 6 if hi else 3)
    out.append(p)
    tipd = (PILOT_TIP - Vector((0.0, -0.0745, -0.7645))).normalized()
    nz = lathe("pnoz", [(0.0, 0.0072), (0.008, 0.0072), (0.010, 0.0060), (0.0128, 0.0050), (0.0128, 0.0025)], 12 if hi else 8, 0.0, 0.0)
    x, y, z = frame_z(tipd)
    place(nz, Vector((0.0, -0.0745, -0.7645)), x, y, z)
    out.append(nz)
    # the spark guard: three wires from a collar behind the tip, bowing out round the flame, meeting ahead
    base = Vector((0.0, -0.0745, -0.7645))
    for k in range(3):
        a = math.tau * k / 3 + 0.3
        d = x * math.cos(a) + y * math.sin(a)
        wp = [base + d * 0.007, base + tipd * 0.012 + d * 0.012, base + tipd * 0.026 + d * 0.012, base + tipd * 0.038 + d * 0.004, base + tipd * 0.041]
        w, _ = tube3("wire", [tuple(q) for q in wp], 0.0011, 5 if hi else 4, 4 if hi else 2)
        out.append(w)
    # clips holding it under the shroud
    for z in (-0.33, -0.56):
        out.append(box("pclip", 0.012, 0.028, -0.066, -0.040, z - 0.005, z + 0.005))
    return out


# ---------------------------------------------------------------- manifold, feed and the hose
SOCKET = Vector((0.0, -0.058, -0.106))
NECK_D = Vector((0.0, 0.8, -0.6)).normalized()          # the canister's neck leans up and forward


def manifold_parts(hi):
    out = []
    m = box("manifold", -0.021, 0.021, -0.090, -0.050, -0.040, 0.012)
    bev(m, 0.003, 2 if hi else 1, 30)
    out.append(m)
    flange = box("mflange", -0.026, 0.026, -0.060, -0.052, -0.046, 0.018)
    bev(flange, 0.0015, 1, 30)
    out.append(flange)
    for sx in (-1, 1):
        for zz in (-0.038, 0.010):
            out.append(rivet("mrv", Vector((sx * 0.022, -0.052, zz)), (0, 1, 0), 0.003, hi))
    # the socket the canister's neck plugs into, and the feed back to the manifold
    sk = lathe("socket", [(-0.010, 0.0118), (-0.010, 0.0170), (0.004, 0.0170), (0.008, 0.0150), (0.008, 0.0118)], 20 if hi else 12, 0.0, 0.0, closed=True)
    x, y, z = frame_z(NECK_D)
    place(sk, SOCKET, x, y, z)
    out.append(sk)
    fp, _ = tube3("feed", [tuple(SOCKET + NECK_D * 0.006), (0.0, -0.050, -0.090), (0.0, -0.062, -0.055), (0.0, -0.068, -0.038)], 0.0075, 10 if hi else 7, 5 if hi else 3)
    out.append(fp)
    return out


def hose_parts(hi):
    out = []
    pts = [(0.019, -0.074, -0.012), (0.040, -0.090, -0.020), (0.068, -0.082, -0.030), (0.080, -0.055, -0.030), (0.074, -0.032, -0.022), (0.0635, -0.024, -0.016)]
    h, S = tube3("hose", pts, 0.0058, 10 if hi else 7, 6 if hi else 3)
    out.append(h)
    for a, b in ((S[0], S[3]), (S[-1], S[-4])):
        f = lathe("ferrule", [(0.0, 0.0078), (1.0, 0.0078)], 12 if hi else 8, 0.0, 0.0)
        along(f, a, a + (b - a).normalized() * 0.012)
        out.append(f)
    return out


# ---------------------------------------------------------------- the canister and its seal
GLASS_Z = (-0.262, -0.140)
GLASS_A = math.radians(9.0)
SEAL_DIR = Vector((-0.80, 0.60, 0.0)).normalized()
SEAL_Z = -0.118


def cyl_pt(a, r, z):
    """A point on the canister: angle a from the top turning toward +x, radius r, at z."""
    return Vector((r * math.sin(a), CY + r * math.cos(a), z))


def canister_parts(hi):
    out = []
    n = 40 if hi else 24
    prof = [(-0.3305, 0.0006), (-0.3300, 0.016), (-0.3270, 0.030), (-0.3215, 0.040), (-0.3150, 0.0465), (-0.3110, CR),
            (-0.0890, CR), (-0.0850, 0.0465), (-0.0785, 0.040), (-0.0730, 0.030), (-0.0700, 0.016), (-0.0695, 0.0006)]
    body = lathe("can", prof, n, 0.0, CY)
    # the sight glass's recess on the left
    rec = box("rec", -CR - 0.01, -CR + 0.0022, CY - 0.0072, CY + 0.0072, GLASS_Z[0], GLASS_Z[1])
    cut(body, [rec])
    if hi:
        bev(body, 0.0008, 1, 35)
    out.append(body)
    for zb in (-0.307, -0.110):
        out.append(annulus("cband", zb - 0.0045, zb + 0.0045, CR - 0.002, CR + 0.0032, n, cx=0.0, cy=CY, ch=0.0009))
    # the glass's brass frame and two bars across it
    fw = 0.0032
    for yy in (CY - 0.0072 - fw / 2, CY + 0.0072 + fw / 2):
        out.append(box("gframe", -CR - 0.0028, -CR + 0.004, yy - fw / 2, yy + fw / 2, GLASS_Z[0] - fw, GLASS_Z[1] + fw))
    for zz in (GLASS_Z[0] - fw / 2, GLASS_Z[1] + fw / 2, -0.2213, -0.1807):
        w = fw if zz in (GLASS_Z[0] - fw / 2, GLASS_Z[1] + fw / 2) else 0.0022
        out.append(box("gbar", -CR - (0.0028 if w == fw else 0.0016), -CR + 0.004, CY - 0.0072 - fw, CY + 0.0072 + fw, zz - w / 2, zz + w / 2))
    # the stamped plate on the front cap, its four rivets, and the carry ring hanging below it
    pl = box("plate", -0.017, 0.017, CY + 0.004, CY + 0.024, -0.3335, -0.3285)
    bev(pl, 0.0008, 1, 30)
    out.append(pl)
    for sx in (-1, 1):
        for yy in (CY + 0.0075, CY + 0.0205):
            out.append(rivet("prv", Vector((sx * 0.0135, yy, -0.3335)), (0, 0, -1), 0.0018, hi))
    lug = box("lug", -0.004, 0.004, CY - 0.024, CY - 0.014, -0.334, -0.326)
    out.append(lug)
    ring = annulus("cring", -0.0018, 0.0018, 0.0075, 0.0115, 16 if hi else 10)
    place(ring, (0.0, CY - 0.0325, -0.3355), (1, 0, 0), (0, 1, 0), (0, 0, 1))
    rot = Matrix.Translation((0.0, CY - 0.0215, -0.3355)) @ Matrix.Rotation(0.35, 4, "X") @ Matrix.Translation((0.0, -(CY - 0.0215), 0.3355))
    ring.data.transform(rot)
    out.append(ring)
    # the coupling neck at its rear top, leaning up and forward
    nb = Vector((0.0, CY + CR - 0.004, -0.095))
    neck = lathe("neck", [(0.0, 0.0105), (0.020, 0.0105), (0.022, 0.0095), (0.032, 0.0095), (0.034, 0.0080), (0.035, 0.004)], 16 if hi else 10, 0.0, 0.0)
    x, y, z = frame_z(NECK_D)
    place(neck, nb, x, y, z)
    out.append(neck)
    for s in (-1, 1):
        l = box("nlug", -0.003, 0.003, -0.0025, 0.0025, -0.0045, 0.0045)
        place(l, nb + NECK_D * 0.026 + x * (s * 0.0118), x, y, z)
        out.append(l)
    # the wax seal: a lumpy disc on the upper left, behind the glass
    sc = Vector((0, CY, SEAL_Z)) + SEAL_DIR * (CR + 0.0025)
    rs = []
    nn = 18 if hi else 12
    for k in range(nn):
        a = math.tau * k / nn
        rr = 0.0125 * (1.0 + 0.10 * math.sin(3 * a + 0.7) + 0.06 * math.sin(7 * a + 1.3))
        rs.append((rr * math.cos(a), rr * math.sin(a)))
    seal = loft("seal", [[(u * 1.06, v * 1.06, -0.0035) for u, v in rs], [(u, v, 0.0012) for u, v in rs],
                         [(u * 0.82, v * 0.82, 0.0042) for u, v in rs], [(u * 0.45, v * 0.45, 0.0050) for u, v in rs]])
    up = Vector((0, 0, -1))
    fx = up.cross(SEAL_DIR).normalized()
    place(seal, sc, up, fx, SEAL_DIR)
    out.append(seal)
    if hi:
        # pressed into it: a ring and a flame (this gun's own mark)
        r = annulus("sring", 0.0, 0.0010, 0.0072, 0.0086, 24)
        place(r, sc + SEAL_DIR * 0.0045, up, fx, SEAL_DIR)
        out.append(r)
        fl = obj("sflame", [(0, 0.0058, 0), (0.0024, 0.0, 0), (0.0012, -0.0040, 0), (-0.0012, -0.0040, 0), (-0.0024, 0.0, 0),
                            (0, 0.0058, 0.0009), (0.0024, 0.0, 0.0009), (0.0012, -0.0040, 0.0009), (-0.0012, -0.0040, 0.0009), (-0.0024, 0.0, 0.0009)],
                 [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9), (0, 1, 6, 5), (1, 2, 7, 6), (2, 3, 8, 7), (3, 4, 9, 8), (4, 0, 5, 9)])
        place(fl, sc + SEAL_DIR * 0.0044, up, fx, SEAL_DIR)
        out.append(fl)
        # stamped marks on the plate: rows of short bars
        for row in range(3):
            for k in range(7):
                w = 0.0012 + 0.0015 * ((k * 7 + row * 3) % 4) / 3
                xx = -0.013 + k * 0.0039
                out.append(box("stamp", xx, xx + w, CY + 0.008 + row * 0.0045, CY + 0.0105 + row * 0.0045, -0.3345, -0.3330))
    return out


def glass_part(hi):
    n = 4
    rings = []
    for zz in (GLASS_Z[0], GLASS_Z[1]):
        ring = []
        for k in range(n + 1):
            yy = CY - 0.0072 + 0.0144 * k / n
            xx = -math.sqrt(max(CR ** 2 - (yy - CY) ** 2, 0.0)) + 0.0010
            ring.append((xx, yy, zz))
        rings.append(ring)
    verts = rings[0] + rings[1]
    m = n + 1
    faces = [(i, i + 1, m + i + 1, m + i) for i in range(n)]
    o = obj_raw("glass", verts, faces)
    return fix_normals(o, lambda c: Vector((-1, 0, 0)))


def parch_part(hi):
    """Two parchment strips hanging from under the seal: down the canister's side, then free below
    it, their ends torn. UVs: u across the strip, v along it, in the atlas' parchment quarter."""
    verts, faces, uvs = [], [], []
    strips = [(SEAL_Z + 0.0045, 0.012, 0.088, 0.05, 0.0), (SEAL_Z - 0.0075, 0.011, 0.074, -0.08, 0.5)]
    for zc, w, L, twist, u0 in strips:
        # path: start at the seal's lower edge, follow the cylinder round and down, then hang
        a_start = math.atan2(SEAL_DIR.x, SEAL_DIR.y) - 0.24           # angle from the top toward +x (negative: left)
        pts = []
        steps = 14 if hi else 10
        s_tot = 0.0
        prev = None
        a = a_start
        rr = CR + 0.0042
        # round the side until the strip hangs vertically (the canister's left, a = -pi/2 .. -pi*0.8)
        path = []
        while a > -math.pi * 0.62:
            path.append(Vector((rr * math.sin(a), CY + rr * math.cos(a), zc)))
            a -= 0.12
        last = path[-1]
        # free fall, swinging out a little
        k = 1
        while True:
            q = last + Vector((-0.004 * k * 0.15, -0.012 * k, twist * 0.002 * k))
            path.append(q)
            k += 1
            tot = sum((path[i + 1] - path[i]).length for i in range(len(path) - 1))
            if tot >= L:
                break
        base = len(verts)
        acc = 0.0
        for i, p in enumerate(path):
            if i > 0:
                acc += (p - path[i - 1]).length
            v = acc / L
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            out_n = Vector((p.x, p.y - CY, 0)).normalized() if i < len(path) - 1 else Vector((-1, 0, 0))
            side = Vector((0, 0, 1))
            hw = w / 2
            for sgn in (-1, 1):
                # (the torn end: one corner shorter)
                q = p + side * sgn * hw + (Vector((0, 0.006, 0)) if i == len(path) - 1 and sgn > 0 else Vector())
                verts.append(tuple(q))
                uvs.append((0.5 + 0.5 * (u0 + (0.5 + sgn * 0.5) * 0.5), 0.5 - 0.5 * v * 0.98))
        rows = len(path)
        for i in range(rows - 1):
            a0 = base + i * 2
            faces.append((a0, a0 + 1, a0 + 3, a0 + 2))
    o = obj_raw("parch", verts, faces)
    o.data.validate()
    out_dir = lambda c: Vector((c.x, c.y - CY, 0)).normalized() if c.y > CY - 0.025 else Vector((-1, 0, 0))
    fix_normals(o, out_dir)
    # double-sided: a copy turned the other way, a hair outward
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uvl].uv = uvs[lp.vert.index]
    dup = bmesh.ops.duplicate(bm, geom=bm.faces[:])
    nf = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)]
    bmesh.ops.reverse_faces(bm, faces=nf)
    for v in [g for g in dup["geom"] if isinstance(g, bmesh.types.BMVert)]:
        d = Vector((v.co.x, v.co.y - CY, 0))
        v.co += (d.normalized() if d.length > 1e-6 else Vector((-1, 0, 0))) * -0.0006
    bm.to_mesh(me)
    bm.free()
    return o


# ---------------------------------------------------------------- the clamp (moving) and its brackets
def clamp_parts(hi):
    out = []
    n = 28 if hi else 18
    zc = P_CLAMP[2]
    rr0, rr1 = CR + 0.0012, CR + 0.0046
    a_h = math.atan2(P_CLAMP[0], P_CLAMP[1] - CY)         # the hinge's angle from the top (negative: left)
    # the strap: from the hinge round the bottom and up the right side to the catch
    angs = []
    a = a_h - 0.08
    end = -math.tau + 0.72                                # (round through the bottom to the right top)
    k = 0
    while a > end:
        angs.append(a)
        a -= math.tau / n
    angs.append(end)
    rings = []
    for a in angs:
        d = Vector((math.sin(a), math.cos(a), 0))
        c = Vector((0, CY, 0))
        rings.append([tuple(c + d * rr0 + Vector((0, 0, zc - 0.011))), tuple(c + d * rr1 + Vector((0, 0, zc - 0.011))),
                      tuple(c + d * rr1 + Vector((0, 0, zc + 0.011))), tuple(c + d * rr0 + Vector((0, 0, zc + 0.011)))])
    strap = loft("strap", rings)
    out.append(strap)
    # its catch at the right top: a hooked tab
    ca = angs[-1]
    cd = Vector((math.sin(ca), math.cos(ca), 0))
    cp = Vector((0, CY, zc)) + cd * (rr1 + 0.002)
    tab = box("ctab", -0.004, 0.004, -0.006, 0.006, -0.010, 0.010)
    x, y, z = frame_z(cd)
    place(tab, cp, x, y, z)
    out.append(tab)
    # the hinge knuckle (along z) and the arm from it to the strap
    out.append(cyl_z("knuckle", P_CLAMP[0], P_CLAMP[1], 0.0058, zc - 0.012, zc + 0.012, 12 if hi else 8))
    hd = Vector((math.sin(a_h - 0.08), math.cos(a_h - 0.08), 0))
    s0 = Vector((0, CY, 0)) + hd * rr1
    arm = box("harm", -0.0025, 0.0025, 0.0, 1.0, -0.011, 0.011)
    p0 = Vector((P_CLAMP[0], P_CLAMP[1], 0))
    yv = (s0 - p0)
    xv = Vector((0, 0, 1)).cross(yv.normalized())
    place(arm, (P_CLAMP[0], P_CLAMP[1], zc), xv, yv, (0, 0, 1))
    out.append(arm)
    # the thumb lever: from the knuckle out to the left and down, a knob on its end
    ld = Vector((-0.45, -0.89, 0)).normalized()
    lp0 = Vector(P_CLAMP)
    lp1 = lp0 + ld * 0.046
    bar = box("lbar", -0.0032, 0.0032, 0.0, 1.0, -0.0065, 0.0065)
    place(bar, lp0, Vector((0, 0, 1)).cross(ld), ld * 0.046, (0, 0, 1))
    out.append(bar)
    kn = ellipsoid("lknob", tuple(lp1), 0.0075, 0.0075, 0.0085, 12 if hi else 8, 6 if hi else 4)
    out.append(kn)
    return out


def bracket_parts(hi):
    """The fixed hangers for the clamp's hinge (left) and catch (right), from the shroud's lower diagonals."""
    out = []
    zc = P_CLAMP[2]
    # left: a plate from the shroud's lower-left flat down to the knuckle's ends (the knuckle runs between)
    for dz in (-0.0165, 0.0165):
        pts = [(-0.030, -0.040), (-0.016, -0.048), (P_CLAMP[0] + 0.004, P_CLAMP[1] - 0.006), (P_CLAMP[0] - 0.007, P_CLAMP[1] + 0.003)]
        o = obj("lbr", [(x, y, zc + dz - 0.0045) for x, y in pts] + [(x, y, zc + dz + 0.0045) for x, y in pts],
                [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        out.append(o)
    out.append(cyl_z("hpin", P_CLAMP[0], P_CLAMP[1], 0.0025, zc - 0.022, zc + 0.022, 8))
    # right: the catch's hook
    pts = [(0.016, -0.048), (0.030, -0.040), (0.050, -0.074), (0.044, -0.082), (0.036, -0.078), (0.040, -0.072)]
    o = obj("rbr", [(x, y, zc - 0.006) for x, y in pts] + [(x, y, zc + 0.006) for x, y in pts],
            [tuple(reversed(range(6))), tuple(range(6, 12))] + [(i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6) for i in range(6)])
    out.append(o)
    return out


# ---------------------------------------------------------------- grips, receiver, trigger and guard
def grip_axis(c, rake, s):
    u = Vector((0.0, math.cos(rake), -math.sin(rake)))
    return Vector(c) + u * s


def rear_grip(hi):
    """Dark oiled wood: a rounded section 32 wide, 46 deep, the hand's axis 21 mm behind its front."""
    u = Vector((0.0, math.cos(RAKE), -math.sin(RAKE)))
    f = Vector((0.0, -math.sin(RAKE), -math.cos(RAKE)))           # forward, square to the grip
    rings = []
    ss = [0.064, 0.050, 0.030, 0.010, -0.010, -0.030, -0.050, -0.066, -0.078]
    for s in ss:
        swell = 1.0 + 0.07 * math.exp(-((s + 0.02) / 0.03) ** 2)
        hw = 0.0158 * swell
        sec = rrect(hw, hw * 0.96, 0.022 * swell, -0.024 * swell, 0.012, 0.011, 2, 4 if hi else 3, 2)
        c = grip_axis(RH, RAKE, s)
        ring = []
        for x, y in sec:
            ring.append(tuple(c + Vector((x, 0, 0)) + f * y))
        rings.append(ring)
    g = loft("rgrip", rings)
    return [g]


def rear_grip_iron(hi):
    out = []
    u = Vector((0.0, math.cos(RAKE), -math.sin(RAKE)))
    f = Vector((0.0, -math.sin(RAKE), -math.cos(RAKE)))
    # straps round it: thin iron bands
    for s in (0.040, -0.062):
        hw = 0.0170
        sec = rrect(hw, hw, 0.0255, -0.0245, 0.0125, 0.0115, 2, 4 if hi else 3, 2)
        c = grip_axis(RH, RAKE, s)
        rings = [[tuple(c + u * dz + Vector((x, 0, 0)) + f * y) for x, y in sec] for dz in (-0.004, 0.004)]
        inner = [[tuple(c + u * dz + Vector((x * 0.9, 0, 0)) + f * y * 0.92) for x, y in sec] for dz in (0.004, -0.004)]
        out.append(loft("gstrap", rings + inner, closed=True))
    # the pommel: a heavy iron cap
    c = grip_axis(RH, RAKE, -0.080)
    pm = rrect(0.0175, 0.016, 0.026, -0.025, 0.012, 0.011, 2, 4 if hi else 3, 2)
    rings = [[tuple(c + u * dz + Vector((x * k, 0, 0)) + f * y * k) for x, y in pm] for dz, k in ((0.004, 1.0), (-0.006, 1.0), (-0.012, 0.85))]
    out.append(loft("pommel", rings))
    out.append(rivet("prv", c - u * 0.012, -u, 0.004, hi))
    return out


def receiver(hi):
    """The iron frame under the chamber: the grip's top, the trigger's housing."""
    out = []
    pts = [(-0.012, -0.056), (0.110, -0.056), (0.110, -0.062), (0.092, -0.074), (0.082, -0.086), (0.044, -0.086), (0.040, -0.080),
           (0.020, -0.080), (0.006, -0.066), (-0.012, -0.066)]
    o = prism("recv", fillet(pts, 0.004, 2), -0.0175, 0.0175)
    # the trigger's slot (cut from the low copy too, so the lever shows in a gap)
    cut(o, [box("tslot", -0.0048, 0.0048, -0.095, -0.064, 0.021, 0.044)])
    if hi:
        bev(o, 0.0012, 1, 30)
    out.append(o)
    return out


def guard_parts(hi):
    path = [(-0.012, -0.086), (-0.010, -0.102), (-0.002, -0.117), (0.014, -0.128), (0.032, -0.132), (0.046, -0.131), (0.050, -0.126)]
    from helios import resample_open
    path = resample_open(path, 18 if hi else 10)
    g = sweep_open("guard", path, 0.0048, 0.0024, 10 if hi else 6)
    return [g, rivet("grv", Vector((-0.0175, -0.088, -0.010)), (-1, 0, 0), 0.0028, hi), rivet("grv", Vector((0.0175, -0.088, -0.010)), (1, 0, 0), 0.0028, hi)]


def trigger_part(hi):
    # the heavy lever trigger: a blade curving down and a little forward from its pin
    pts = [(0.0395, -0.068), (0.0300, -0.068), (0.0265, -0.080), (0.0252, -0.094), (0.0262, -0.106), (0.0300, -0.114), (0.0340, -0.1155),
           (0.0345, -0.111), (0.0318, -0.104), (0.0312, -0.090), (0.0355, -0.078)]
    o = prism("trig", fillet(pts, 0.0018, 2), -0.0042, 0.0042)
    if hi:
        bev(o, 0.0008, 1, 30)
        # grooves across its face
        cs = [box("tg", -0.006, 0.006, y - 0.0005, y + 0.0005, 0.0245, 0.0262) for y in (-0.088, -0.094, -0.100)]
        cut(o, cs)
    pin = cyl_x("tpin", P_TRIG[1], P_TRIG[2], 0.0028, -0.0055, 0.0055, 10)
    return [o, pin]


def front_grip(hi):
    u = Vector((0.0, math.cos(FRAKE), -math.sin(FRAKE)))
    f = Vector((0.0, -math.sin(FRAKE), -math.cos(FRAKE)))
    rings = []
    ss = [0.090 - 0.110 * i / 10 for i in range(11)] if hi else [0.090, 0.068, 0.046, 0.024, 0.002, -0.020]
    for s in ss:                                     # along the axis from LH (+ up): four soft finger ridges
        sw = 1.0 + 0.05 * math.cos((s - 0.090) / 0.110 * math.pi * 8) if 0.0 < 0.090 - s < 0.11 else 1.0
        rings.append([tuple(LH + u * s + Vector((x, 0, 0)) + f * y) for x, y in circ(0.0, 0.0, 0.0172 * sw, 16 if hi else 12)])
    return [loft("fgrip", rings)]


def front_grip_iron(hi):
    out = []
    u = Vector((0.0, math.cos(FRAKE), -math.sin(FRAKE)))
    top = LH + u * 0.124
    out.append(rod("fpost", LH + u * 0.088, top + u * 0.004, 0.0105, 12 if hi else 8))
    for s0, s1, r in ((0.090, 0.098, 0.0200), (-0.020, -0.028, 0.0205)):
        o = lathe("fcol", [(0.0, r - 0.002), (0.25, r), (0.75, r), (1.0, r - 0.002)], 16 if hi else 12, 0.0, 0.0)
        along(o, LH + u * s1, LH + u * s0)
        out.append(o)
    # the pommel: a flared iron foot
    pm = lathe("fpom", [(0.0, 0.0001), (0.0, 0.016), (0.27, 0.0215), (0.73, 0.0215), (1.0, 0.018)], 16 if hi else 12, 0.0, 0.0)
    along(pm, LH + u * -0.042, LH + u * -0.027)
    out.append(pm)
    # the lug under the middle band
    out.append(box("flug", -0.012, 0.012, -0.058, -0.050, -0.459, -0.433))
    return out


# ---------------------------------------------------------------- gauge, valve, primer, backplate
def gauge_frame():
    n = G_N
    fwd = Vector((0, 0, -1))
    up = (fwd - n * n.dot(fwd)).normalized()                       # the dial's "up": toward the muzzle
    right = up.cross(n)
    return right, up, n


def gauge_parts(hi):
    out = []
    r, u, n = gauge_frame()
    G = Vector(P_GAUGE)
    nb = 28 if hi else 18
    bz = lathe("bezel", [(-0.016, 0.017), (-0.012, 0.0235), (-0.004, 0.026), (0.005, 0.026), (0.0085, 0.0235), (0.0085, 0.0205), (0.0035, 0.0205), (0.0035, 0.0001)], nb, 0.0, 0.0)
    place(bz, G, r, u, n)
    out.append(bz)
    # the stem down into the chamber, and its nut
    d2 = Vector((P_GAUGE[0], P_GAUGE[1], 0.0)).normalized()
    foot = d2 * (DRUM_R - 0.002) + Vector((0, 0, 0.064))
    out.append(rod("gstem", foot, G - n * 0.012, 0.0062, 10 if hi else 8))
    nut = lathe("gnut", [(0.0, 0.0095), (1.0, 0.0095)], 6, 0.0, 0.0)
    along(nut, foot + (G - foot).normalized() * 0.002, foot + (G - foot).normalized() * 0.010)
    out.append(nut)
    return out


def dial_part(hi):
    """The dial's face (the atlas' dial quarter mapped across it)."""
    r, u, n = gauge_frame()
    G = Vector(P_GAUGE) + n * 0.0037
    m = 24
    verts = [tuple(G)]
    uvs = [(0.25, 0.75)]
    R = 0.0205
    for k in range(m):
        a = math.tau * k / m
        p = G + r * (R * math.cos(a)) + u * (R * math.sin(a))
        verts.append(tuple(p))
        uvs.append((0.25 + 0.245 * math.cos(a), 0.75 + 0.245 * math.sin(a)))
    faces = [(0, k + 1, (k + 1) % m + 1) for k in range(m)]
    o = obj_raw("dial", verts, faces)
    fix_normals(o, lambda c: n)
    me = o.data
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    return o


NEEDLE_A0 = 0.8


def needle_part(hi):
    """The needle in its own frame: hub at the origin, in the xy plane, pointing at clockwise angle
    0.8 rad from +y as seen from -z (the game's frame looks along -n into the dial)."""
    d = Vector((-math.sin(NEEDLE_A0), math.cos(NEEDLE_A0), 0))
    s = Vector((d.y, -d.x, 0))
    pts = [d * 0.0175, s * 0.0016, -d * 0.005 + s * 0.0022, -d * 0.006, -d * 0.005 - s * 0.0022, -s * 0.0016]
    vs = [tuple(p + Vector((0, 0, 0.0))) for p in pts] + [tuple(p + Vector((0, 0, -0.0007))) for p in pts]
    k = len(pts)
    faces = [tuple(range(k)), tuple(reversed(range(k, 2 * k)))] + [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)]
    nd = obj("needle", vs, faces)
    hub = cyl_z("hub", 0.0, 0.0, 0.0024, -0.0016, 0.0006, 10)
    return [nd, hub]


def valve_body(hi):
    out = []
    y, z = P_VALVE[1], P_VALVE[2]
    out.append(lathe_x_("vbody", [(0.058, 0.0125), (0.074, 0.0125), (0.076, 0.010), (0.080, 0.0060), (0.084, 0.0040)], 6 if not hi else 6, y, z))
    out.append(lathe_x_("vflange", [(0.0555, 0.0165), (0.0605, 0.0165)], 16 if hi else 10, y, z))
    return out


def lathe_x_(name, prof, n, cy, cz):
    from helios import lathe_x
    o = lathe_x(name, prof, n, cy, cz)
    return o


def valve_wheel(hi):
    """Built in its own frame: axle along +z, centred on the origin."""
    out = []
    n = 36 if hi else 20
    m = 8 if hi else 6
    R, r = 0.0265, 0.0038
    rings = []
    for i in range(n):
        a = math.tau * i / n
        c = Vector((R * math.cos(a), R * math.sin(a), 0))
        d = c.normalized()
        rings.append([tuple(c + d * r * math.cos(math.tau * k / m) + Vector((0, 0, r * 0.85 * math.sin(math.tau * k / m)))) for k in range(m)])
    out.append(("rim", loft("rim", rings, closed=True)))
    hub = lathe("vhub", [(-0.006, 0.0075), (0.004, 0.0075), (0.006, 0.0055), (0.008, 0.0035)], 12 if hi else 8, 0.0, 0.0)
    out.append(("iron", hub))
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        d = Vector((math.cos(a), math.sin(a), 0))
        out.append(("iron", rod("spoke", d * 0.006, d * (R - 0.002) + Vector((0, 0, -0.002)), 0.0026, 8 if hi else 6)))
    # a spinner knob on the rim
    a = 0.3 + math.tau * 0.5 / 5
    d = Vector((math.cos(a), math.sin(a), 0))
    out.append(("iron", rod("spin", d * R + Vector((0, 0, 0.002)), d * R + Vector((0, 0, 0.020)), 0.0042, 10 if hi else 6)))
    return out


def primer_pump(hi):
    """The fixed pump barrel on the chamber's left and its straps."""
    out = []
    x, y = P_PRIMER[0], P_PRIMER[1]
    out.append(lathe("pbarrel", [(-0.022, 0.0001), (-0.022, 0.0085), (-0.018, 0.0105), (0.080, 0.0105), (0.084, 0.0090), (0.0865, 0.0060), (0.0865, 0.0001)], 16 if hi else 10, x, y))
    for zz in (-0.002, 0.064):
        out.append(lathe("pring", [(zz - 0.0035, 0.0122), (zz + 0.0035, 0.0122)], 16 if hi else 10, x, y))
        out.append(box("pstrap", x + 0.004, -0.058, y - 0.004, y + 0.004, zz - 0.0035, zz + 0.0035))
    return out


def primer_part(hi):
    """The plunger rod and its T-knob (the bolt node): built in place, origin P_PRIMER."""
    x, y = P_PRIMER[0], P_PRIMER[1]
    rod_ = lathe("prod", [(0.080, 0.0040), (0.100, 0.0040)], 10 if hi else 8, x, y)
    knob = lathe("pknob", [(0.096, 0.0060), (0.099, 0.0098), (0.104, 0.0108), (0.109, 0.0098), (0.112, 0.0060), (0.1125, 0.0001)], 14 if hi else 10, x, y)
    return [rod_, knob]


BP = (-0.046, 0.046, -0.054, 0.020, 0.112, 0.178)          # the backplate: x0 x1 y0 y1 z0 z1 (y1: its shoulders)
BP_APEX = 0.066


def bp_outline(inset=0.0, n=6):
    """The backplate seen from behind: a squared foot and a pointed arch over it (the cathedral window)."""
    x0, x1, y0, y1, z0, z1 = BP
    w = (x1 - x0) - 2 * inset
    h = BP_APEX - y0 - 2 * inset
    pts = [(u, y0 + inset + v) for u, v in lancet(w, h, n)]
    return pts


def backplate(hi):
    out = []
    x0, x1, y0, y1, z0, z1 = BP
    # the block: the arch outline carried from z0 to z1, its rear face stepped in (a chamfered frame)
    po = bp_outline(0.0, 8 if hi else 5)
    pi_ = bp_outline(0.006, 8 if hi else 5)
    po3 = lambda z: [(u, v, z) for u, v in po]
    pi3 = lambda z: [(u, v, z) for u, v in pi_]
    o = loft("bplate", [po3(z0), po3(z1 - 0.004), pi3(z1), pi3(z1 - 0.003)], cap0=True, cap1=True)
    if hi:
        bev(o, 0.0015, 1, 30)
    out.append(o)
    # a raised rib round the rear face's frame
    # the quatrefoil boss in the arch's middle, a brass knob in its middle
    cz = z1 - 0.003
    cy = (y0 + BP_APEX) / 2 - 0.004
    for k in range(4):
        a = math.tau * k / 4 + math.pi / 4
        c = (0.0118 * math.cos(a), cy + 0.0118 * math.sin(a))
        q = lathe("qlobe", [(0.0, 0.0108), (0.0035, 0.0095), (0.0048, 0.0001)], 14 if hi else 10, c[0], c[1])
        move(q, (0, 0, cz))
        out.append(q)
    out.append(("brass", lathe("qboss", [(cz, 0.0088), (cz + 0.006, 0.0072), (cz + 0.0092, 0.0036), (cz + 0.0097, 0.0001)], 14 if hi else 10, 0.0, cy)))
    # brass caps on its lower rear corners, and a brass finial on the apex
    for sx in (-1, 1):
        c = box("ccap", -0.007, 0.007, -0.007, 0.007, -0.007, 0.007)
        move(c, (sx * (x1 - 0.004), y0 + 0.004, z1 - 0.005))
        bev(c, 0.002, 1, 30)
        out.append(("brass", c))
    # pinnacles on its shoulders (where the arch springs) and a finial on the apex: square brass spires
    hs = y0 + (BP_APEX - y0) - (x1 - x0) * math.sqrt(3) / 2
    for (px, py, sz, ht) in ((x0 + 0.002, hs, 0.0065, 0.026), (x1 - 0.002, hs, 0.0065, 0.026), (0.0, BP_APEX - 0.004, 0.006, 0.024)):
        b = Vector((px, py, z1 - 0.014))
        vs = [b + Vector((dx, 0, dz)) for dx, dz in ((-sz, -sz), (sz, -sz), (sz, sz), (-sz, sz))]
        vs += [b + Vector((dx * 0.85, 0.010, dz * 0.85)) for dx, dz in ((-sz, -sz), (sz, -sz), (sz, sz), (-sz, sz))]
        vs += [b + Vector((0, ht, 0))]
        fs = [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)]
        out.append(("brass", obj("pinn", vs, fs)))
    # side rivets
    for sx in (-1, 1):
        for yy in (y0 + 0.012, hs - 0.008):
            for zz in (z0 + 0.016, z1 - 0.016):
                out.append(("brass", rivet("brv", Vector((sx * x1, yy, zz)), (sx, 0, 0), 0.0034, hi)))
    return out


def backchain(hi):
    out = []
    x0, x1, y0, y1, z0, z1 = BP
    for sx in (-1, 1):
        e = annulus("beye", -0.002, 0.002, 0.003, 0.0062, 12 if hi else 8)
        place(e, (sx * 0.030, y0 - 0.004, z1 - 0.020), (0, 0, 1), (0, 1, 0), (1, 0, 0))
        out.append(e)
    out += chain("bch", (-0.030, y0 - 0.009, z1 - 0.020), (0.030, y0 - 0.009, z1 - 0.020), 4, 0.030, hi, (0, 0, 1))
    return out


# ---------------------------------------------------------------- assembly
GLOW = ("flamer_core", "flamer_throat", "flamer_glass")
ATLAS = ("flamer_dial", "flamer_parch")
PLAIN = ("flamer_tube", "flamer_needle")
LOCAL = ("flamer_valve", "flamer_needle")                # built in their own frames
PIVOTS = {"flamer_canister": P_CANISTER, "flamer_glass": P_CANISTER, "flamer_parch": P_CANISTER, "flamer_clamp": P_CLAMP,
          "flamer_trigger": P_TRIG, "flamer_primer": P_PRIMER}


def split(items, default):
    a, b = [], []
    for it in items:
        if isinstance(it, tuple):
            (b if it[0] == "brass" else a).append(it[1])
        else:
            a.append(it)
    return a, b


def build(hi):
    bp_iron, bp_brass = split(backplate(hi), IRON)
    nz = nozzle_iron(hi)
    vw = valve_wheel(hi)
    body = J("flamer_body", [
        (drum_parts(hi) + shroud_parts(hi) + nz[2:] + handle_parts(hi) + chain_parts(hi) + bracket_parts(hi)
         + receiver(hi) + guard_parts(hi) + rear_grip_iron(hi) + front_grip_iron(hi) + bp_iron + backchain(hi), IRON),
        (hoop_parts(hi) + hoop_rivets(hi) + cap_boss(hi) + fin_parts(hi) + nz[:2] + shroud_rivets(hi) + pilot_parts(hi)
         + manifold_parts(hi) + gauge_parts(hi) + valve_body(hi) + primer_pump(hi) + bp_brass, BRASS),
        (hose_parts(hi), COPPER),
        (skull_parts(hi), BONE)])
    can_parts = canister_parts(hi)
    out = {
        "flamer_body": body,
        "flamer_wood": J("flamer_wood", [(rear_grip(hi) + front_grip(hi), ((0.08, 0.05, 0.03), (0.16, 0.11, 0.07), (0.02, 0.012, 0.008)))]),
        "flamer_tube": J("flamer_tube", [(tube_parts(hi), IRON)]),
        "flamer_core": J("flamer_core", [([core_part(hi)], IRON)]),
        "flamer_throat": J("flamer_throat", [([throat_part(hi)], IRON)]),
        "flamer_dial": J("flamer_dial", [([dial_part(hi)], IRON)]),
        "flamer_canister": J("flamer_canister", [(can_parts[:1], OXBLOOD), (can_parts[1:3], BRASS), (can_parts[3:9], BRASS),
                                                 (can_parts[9:], lambda co: WAX if (Vector(co) - (Vector((0, CY, SEAL_Z)) + SEAL_DIR * CR)).length < 0.02 else BRASS)]),
        "flamer_glass": J("flamer_glass", [([glass_part(hi)], IRON)]),
        "flamer_parch": J("flamer_parch", [([parch_part(hi)], IRON)]),
        "flamer_clamp": J("flamer_clamp", [(clamp_parts(hi), IRON)]),
        "flamer_trigger": J("flamer_trigger", [(trigger_part(hi), IRON)]),
        "flamer_primer": J("flamer_primer", [(primer_part(hi), BRASS)]),
        "flamer_valve": J("flamer_valve", [([o for k, o in vw if k == "rim"], OXBLOOD), ([o for k, o in vw if k != "rim"], DARKIRON)]),
        "flamer_needle": J("flamer_needle", [(needle_part(hi), DARKIRON)]),
    }
    for n, o in out.items():
        o.name = n
        if n in PIVOTS:
            pivot(o, PIVOTS[n])
        o.data.transform(TO_BL)
        o.location = TO_BL @ Vector(o.location)
        o.data.name = n
        if n in GLOW:
            bl.material(o, "glow_" + n, (1.0, 0.35, 0.05))
        elif n in ATLAS:
            bl.material(o, "atlas_" + n, (1, 1, 1), image=atlas_image())
        elif n in PLAIN:
            bl.material(o, "plain_" + n, (0.05, 0.05, 0.05))
        elif hi:
            m_bump(o, n)
        else:
            m_relic(o, "relic_" + n, n)
    return out


# ---------------------------------------------------------------- materials
def m_relic(o, name, part):
    """Vertex-colour base, darkened and rusted in the recesses, worn bright on the edges, with
    blotchy grime: the old relic's finish."""
    g = mats._G(o, name)
    nt = g.nt

    def attr(n):
        a = nt.nodes.new("ShaderNodeAttribute")
        a.attribute_name = n
        return a.outputs["Color"]
    c = attr("col")
    var = {"flamer_wood": 0.35}.get(part, 0.22)
    k = g.ramp(g.noise(420.0, 3, 0.55), tuple([1 - var] * 3), (1, 1, 1))
    c = g.mix(c, k, 1.0, "MULTIPLY")
    blot = g.ramp(g.noise(28.0, 4, 0.6), (0.72, 0.72, 0.72), (1, 1, 1), 0.38, 0.75)
    c = g.mix(c, blot, 1.0, "MULTIPLY")
    if part == "flamer_wood":
        w = g.node("ShaderNodeTexWave", Scale=60.0, Distortion=8.0, Detail=3.0, **{"Detail Scale": 2.0})
        w.wave_type = "BANDS"
        w.bands_direction = "Y"
        nt.links.new(g.scaled(1.0, 0.25, 1.0), w.inputs["Vector"])
        gr = g.ramp(w.outputs["Fac"], (0.55, 0.55, 0.55), (1.15, 1.15, 1.15), 0.2, 0.9)
        c = g.mix(c, gr, 1.0, "MULTIPLY")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    cav = g.ramp(geo.outputs["Pointiness"], (1, 1, 1), (0, 0, 0), 0.42, 0.495)
    rustn = g.ramp(g.noise(55.0, 5, 0.65, distort=0.4), (0.35, 0.35, 0.35), (1, 1, 1), 0.35, 0.7)
    cmask = g.math("MULTIPLY", g.math("MULTIPLY", cav, rustn), 0.95)
    c = g.mix(c, attr("ccol"), cmask)
    # (a smooth cylinder reads as convex all over: only real edges wear, so the round, smooth parts
    # take a higher threshold)
    lo_, hi_ = {"flamer_canister": (0.55, 0.62), "flamer_body": (0.53, 0.60), "flamer_wood": (0.54, 0.62)}.get(part, (0.515, 0.585))
    wear = g.math("MULTIPLY", g.edges(lo_, hi_), 0.85)
    wn = g.ramp(g.noise(160.0, 3, 0.5), (0.4, 0.4, 0.4), (1, 1, 1), 0.3, 0.7)
    c = g.mix(c, attr("wcol"), g.math("MULTIPLY", wear, wn))
    return g.out(c, 0.5, 0.3)


def m_bump(o, part):
    """The detailed copy's own relief (baked into the normal map): hammered iron, braided hose."""
    mat = bpy.data.materials.new("bump_" + part)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    v = nt.nodes.new("ShaderNodeTexVoronoi")
    v.inputs["Scale"].default_value = 260.0 if part != "flamer_wood" else 90.0
    nt.links.new(tc.outputs["Object"], v.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = 0.00018 if part != "flamer_wood" else 0.0001
    nt.links.new(v.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


_ATLAS = None


def atlas_array(size=512):
    """The decal atlas: the gauge's dial (lower-left quarter, centre (0.25, 0.75) in uv: v up), and
    the parchment strips (the upper-right quarter: u 0.5..1, v 0..0.5)."""
    rng = np.random.default_rng(1913)
    img = np.zeros((size, size, 4), np.float32)
    img[..., 3] = 1.0
    H = size
    yy, xx = np.mgrid[0:H, 0:H].astype(np.float32)
    u = (xx + 0.5) / H
    v = 1.0 - (yy + 0.5) / H                      # uv v runs up
    # dial: an aged cream face, a black rim line, ticks over 172 deg (clockwise from -86 deg), a red sector at the top end
    du, dv = (u - 0.25) / 0.245, (v - 0.75) / 0.245
    r = np.sqrt(du ** 2 + dv ** 2)
    ang = np.degrees(np.arctan2(du, dv))          # 0 = dial up, + clockwise (u to the right)
    inq = (u < 0.5) & (v > 0.5)
    face = np.array([0.62, 0.56, 0.42])
    stain = 0.82 + 0.18 * np.clip(np.sin(du * 7.1 + 1.3) * np.cos(dv * 5.3) + 0.3 * rng.standard_normal((H, H)), -1, 1)
    for k in range(3):
        img[..., k] = np.where(inq, face[k] * stain, img[..., k])
    ink = np.zeros((H, H), bool)
    ink |= inq & (r > 0.92) & (r < 0.97)
    for t in np.linspace(-86, 86, 19):
        major = abs(round((t + 86) / 172 * 18)) % 3 == 0
        rr0 = 0.62 if major else 0.72
        ink |= inq & (np.abs(ang - t) < (2.2 if major else 1.3)) & (r > rr0) & (r < 0.88)
    red = inq & (ang > 52) & (ang < 86) & (r > 0.74) & (r < 0.88)
    ink |= inq & (r < 0.08)
    # "numerals": small blocks inside the major ticks
    for t in np.linspace(-86, 86, 7):
        a = np.radians(t)
        cu, cv = 0.25 + 0.245 * 0.48 * np.sin(a), 0.75 + 0.245 * 0.48 * np.cos(a)
        ink |= inq & (np.abs(u - cu) < 0.009) & (np.abs(v - cv) < 0.013) & ~((np.abs(u - cu) < 0.004) & (np.abs(v - cv) < 0.007))
    for k, c in enumerate((0.03, 0.025, 0.02)):
        img[..., k] = np.where(ink, c, img[..., k])
    for k, c in enumerate((0.45, 0.03, 0.02)):
        img[..., k] = np.where(red, c, img[..., k])
    img[..., :3] = np.where((inq & (r > 1.0))[..., None], 0.02, img[..., :3])
    # parchment: yellowed, blotchy, darker torn edges, rows of crabbed script
    pq = (u >= 0.5) & (v <= 0.5)
    pu, pv = (u - 0.5) * 2, v * 2
    base = np.array([0.66, 0.56, 0.36])
    noise = rng.standard_normal((H // 8, H // 8))
    from scipy.ndimage import zoom, gaussian_filter
    big = zoom(gaussian_filter(noise, 1.0), 8, order=1)[:H, :H]
    blot = 0.85 + 0.12 * big / (np.abs(big).max() + 1e-6)
    edge = np.minimum(np.abs((pu * 2) % 1.0 - 0.5), 0.5) * 2         # each strip is half the quarter wide
    burn = np.clip((edge - 0.78) / 0.22, 0, 1)
    for k in range(3):
        img[..., k] = np.where(pq, base[k] * blot * (1 - 0.6 * burn), img[..., k])
    # script: rows across each strip, with gaps between "words"
    lines = ((pv * 34) % 1.0 < 0.35) & ((pv * 34) % 1.0 > 0.12)
    word = zoom((rng.random((H // 4, H // 4)) > 0.28).astype(np.float32), 4, order=0)[:H, :H] > 0.5
    stroke = (np.sin(u * H * 1.9) * np.sin(v * H * 0.7 + u * 40) > -0.2)
    scr = pq & lines & word & stroke & (edge < 0.7) & (pv > 0.10) & (pv < 0.88)
    for k, c in enumerate((0.10, 0.06, 0.04)):
        img[..., k] = np.where(scr, c, img[..., k])
    # a red rubric line at the top of each strip
    rub = pq & (pv > 0.91) & (pv < 0.935) & (edge < 0.7)
    for k, c in enumerate((0.42, 0.04, 0.03)):
        img[..., k] = np.where(rub, c, img[..., k])
    return img


def atlas_image():
    global _ATLAS
    if _ATLAS is None or _ATLAS.name not in bpy.data.images:
        a = atlas_array()
        im = bpy.data.images.new("flamer_decal", a.shape[1], a.shape[0], alpha=False)
        im.pixels[:] = a[::-1].ravel()                 # Blender's rows run bottom up
        im.pack()
        _ATLAS = im
    return _ATLAS


# ---------------------------------------------------------------- bake and export
SIZES = {"flamer_body": 2048, "flamer_canister": 1024, "flamer_wood": 512, "flamer_clamp": 256, "flamer_valve": 256,
         "flamer_trigger": 128, "flamer_primer": 128}


def run(preview=None, ao=0.6):
    bl.reset()
    global _ATLAS
    _ATLAS = None
    hi = build(True)
    for n, o in hi.items():
        o.name = n + "_hi"
    lo = build(False)
    for n, o in lo.items():
        o.name = n
        o.data.name = n
    for o in list(hi.values()) + list(lo.values()):
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        sharp_ngons(o)
        bl.smooth(o, 35)
    for o in hi.values():
        wn = o.modifiers.new("wnormal", "WEIGHTED_NORMAL")
        wn.mode = "FACE_AREA"
        wn.weight = 50
        wn.keep_sharp = True
    for n, o in lo.items():
        if n not in ATLAS:
            tri_beauty(o)
    tmp = os.environ.get("BL_TMP", "/tmp/flamer_build")
    os.makedirs(tmp, exist_ok=True)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        if n not in SIZES:
            continue
        size = SIZES[n]
        bl.unwrap(o, 0.004)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        aoi = bl.bake(o, "AO", size, samples=24)
        for h in others:
            h.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.003, samples=8)
        col = bl.bake(o, "DIFFUSE", size, samples=8)
        a = np.array(aoi.pixels[:]).reshape(size, size, 4)
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= (1.0 - ao) + ao * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, n + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
        print("baked", n, flush=True)
    for h in hi.values():
        bl._drop(h)
    bl.export(list(lo.values()), "flamer")
    if preview:
        os.makedirs(preview, exist_ok=True)
        bl.preview(os.path.join(preview, "flamer_side.png"), list(lo.values()), size=(1600, 700), side=True)
        bl.preview(os.path.join(preview, "flamer_34.png"), list(lo.values()), size=(1600, 900), side=False)
    return lo


def shapes(out):
    """The game copy's shapes only, in flat colours, from several sides."""
    bl.reset()
    lo = build(bl.arg("--hi") is not None)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    cols = {"flamer_wood": (0.25, 0.14, 0.07), "flamer_canister": (0.4, 0.05, 0.04), "flamer_tube": (0.3, 0.3, 0.32),
            "flamer_clamp": (0.35, 0.35, 0.4), "flamer_trigger": (0.5, 0.5, 0.55), "flamer_primer": (0.8, 0.6, 0.2),
            "flamer_valve": (0.5, 0.1, 0.1), "flamer_needle": (0.0, 0.0, 0.0), "flamer_dial": (0.9, 0.85, 0.7),
            "flamer_parch": (0.85, 0.75, 0.5)}
    for n, o in lo.items():
        o.color = (*cols.get(n, (1.0, 0.4, 0.05) if n in GLOW else (0.2, 0.2, 0.22)), 1.0)
    # (the local-frame parts put in place for the views)
    v = lo["flamer_valve"]
    v.data.transform(TO_BL @ Matrix.Translation(P_VALVE) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ TO_BL.inverted())
    r, u, n_ = gauge_frame()
    nd = lo["flamer_needle"]
    X, Y, Z = -r, u, -n_
    m = Matrix(((X.x, Y.x, Z.x, P_GAUGE[0] + n_.x * 0.0045), (X.y, Y.y, Z.y, P_GAUGE[1] + n_.y * 0.0045), (X.z, Y.z, Z.z, P_GAUGE[2] + n_.z * 0.0045), (0, 0, 0, 1)))
    nd.data.transform(TO_BL @ m @ Matrix.Rotation(-0.8, 4, "Z") @ TO_BL.inverted())
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "OBJECT"
    sc.display.shading.show_cavity = True
    sc.render.film_transparent = False
    os.makedirs(out, exist_ok=True)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    # Blender space: x right of the gun, y toward the muzzle, z up
    c0 = (0, 0.28, -0.04)
    views = {"side": ((-1, 0, 0), (0, 0, 1), 1.15, (1600, 560), c0), "right": ((1, 0, 0), (0, 0, 1), 1.15, (1600, 560), c0),
             "top": ((0, 0, 1), (-1, 0, 0), 1.15, (1600, 300), c0),
             "front": ((0, 1, 0), (0, 0, 1), 0.36, (800, 800), (0, 0, -0.04)), "rear": ((0, -1, 0), (0, 0, 1), 0.36, (800, 800), (0, 0, -0.04)),
             "q": ((-0.8, -0.55, 0.45), (0, 0, 1), 1.15, (1600, 900), c0),
             "qf": ((-0.7, 0.5, 0.45), (0, 0, 1), 0.5, (1600, 1000), (0, 0.6, -0.01)),
             "qb": ((-0.6, -0.6, 0.45), (0, 0, 1), 0.4, (1600, 1000), (0, -0.0, -0.03)),
             "bot": ((0, 0, -1), (-1, 0, 0), 1.15, (1600, 300), c0)}
    only = os.environ.get("VIEWS", "")
    for vn, vw in views.items():
        if only and vn not in only.split(","):
            continue
        d, up, sz, res, ctr = vw
        d = Vector(d).normalized()
        cam.location = Vector(ctr) + d * 2.0
        cam.rotation_mode = "QUATERNION"
        z = -d
        x = z.cross(Vector(up)).normalized()
        y = x.cross(z)
        cam.rotation_quaternion = Matrix((x, y, -z)).transposed().to_quaternion()
        cam.data.ortho_scale = sz
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(out, "shape_%s.png" % vn)
        bpy.ops.render.render(write_still=True)
    print("shapes ->", out)


def main():
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    else:
        run(preview=bl.arg("--preview"))


if __name__ == "__main__":
    main()
