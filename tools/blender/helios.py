"""
The HELIOS LASER (DEFS index 9, model "laser"), modelled in Blender: a fictional
prototype energy rifle with a swappable capacitor cell. There is no real gun behind
it, so every part is drawn from real hardware of the kind it would be built from,
and shaped in section and plan (no side outline pushed out flat).

  The real hardware it is grounded in
    - Machined precision-rifle chassis (Barrett MRAD, Accuracy International AX /
      AXSR, Ruger Precision Rifle, MDT ACC): the receiver is a hard-anodized
      aluminium extrusion milled to a chamfered octagon, 44 mm across (an AR-15 upper
      is 30-32, the AX chassis about 50), its flanks broken into three milled pockets a
      side (2.2 mm deep, 1.5 mm floor radius, 4-5 mm ribs between them, as on the MRAD and
      AXSR), a riveted steel serial plate in the left rear pocket, hex socket cap screws, a MIL-STD-1913 Picatinny rail along the top (21.2 mm across
      the top, 10 mm slot pitch, 5.2 mm slots), a side charging handle running in a
      slot on the right (like a side-charging AR-10 / the MRAD's bolt knob height),
      a skeleton stock of round-edged bars with a separate cheek riser on two posts,
      a folding hinge knuckle on the right, a lightened butt frame and a 16 mm rubber
      pad (Magpul PRS / MRAD proportions: pad 130 tall, 40 wide), a pistol grip of an
      AR / PRS pattern: 30 wide, 48 deep, raked 14 deg, finger grooves, a palm swell.
    - Industrial fibre-laser cutting heads (Raytools BM110/BM111, Precitec, Bystronic):
      the emitter is a turned stainless head, 60 mm across, finned for cooling,
      stepping down through a cone to a lens retaining ring with the protective
      window recessed in it; the rear collar takes the "fibre" (the cell's cables)
      through crimped ferrules.
    - Induction / solenoid coils on bobbins: the focusing barrel is eight copper
      windings (1.75 mm wire, 13 mm wide, 54 mm across) on bobbins with steel
      flanges, round a 23 mm stainless tube, held by two collars and four 7 mm
      tie rods with hex nuts (a test-rig cage); light shows deep between the bobbins,
      off the tube (to r 19 mm: the flanges stand 9 mm proud of it).
    - A free-float M-LOK handguard (AR / MRAD pattern, 51-58 mm on ARs; 64 here to clear
      the 56 mm flanges): straight sides up to the bore line, four long vent windows high on
      each side (as the MRAD's long slots) so the coils show through, M-LOK slots (32 x 7)
      on the 3, 6 and 9 o'clock faces, two clamp screws a side at each end into the tie
      rods, a QD sling cup under the front; it runs from collar to collar.
    - Cordless-tool battery packs (DeWalt 20 V Max, Milwaukee M18: 79 x 114 x 71 mm,
      latch at the front, a raised terminal block with blade contacts in slots) and
      capacitor-bank cans: the cell is a 52 mm polymer can, 100 long, with anodized
      end caps, steel bands, a raised terminal block on top with two copper blades,
      three windows showing the glowing core edge to edge, held up in a machined cradle
      at both ends: in front by a pack-style spring latch whose tooth enters a pocket in
      its front cap (the paddle stands 5 mm proud of the plate so its swing clears it), at
      the rear by two spring plungers (6 mm bodies, 3 mm balls) through the rear plate,
      clicking into dimples in the rear cap.
    - A 30 mm tube sight (red-dot pattern): objective bell 35.6, turrets top and
      right, battery cap left, two ring mounts with cross bolts on the rail.
  References looked at (for looking only, nothing shipped; no photo is used for colour):
    Wikimedia Commons: File:Barrett-MRAD.jpg, File:MRAD_black-barrel-profile.jpg,
    File:Ruger_Precision_Rifle_308_Gen_1.jpg, File:Accuracy_International_AXMC.jpg,
    File:Contacts_on_DeWalt_20V_Max_battery.jpg (terminal block, blade slots),
    File:Obi_Diana_Akku-Bohrschrauber_-_battery_pack-5842.jpg (pack cans and cells),
    File:17-12-26-Li-Ionen-Akku-DSCF1036.jpg (pack contacts), File:Bystronic_Laserschneiden.jpg
    (a cutting head: turned body, clamp block, conical nozzle); spec sheets: Picatinny
    MIL-STD-1913, M-LOK slot (32 x 7 mm), Milwaukee M18 5.0 Ah pack 4.5 x 3.1 x 2.8 in,
    Magpul PRS Gen3 (LOP 14.3-15.7 in), AXSR (1265 mm, aluminium chassis), Raytools BM111.
    Video frames (looking only): Task & Purpose, Barrett MRAD Mk22 hands-on (YouTube id
    I_1kKlTNULE, hq1-3 / maxres: the chassis' stepped flanks, the handguard's long slots, the
    skeleton stock and cheek piece).
  Every surface is a procedural material (anodized aluminium, polymer, rubber, copper,
  stainless, black-oxide screws) from per-part vertex colours, baked with ambient
  occlusion and the detailed copy's normals (stipple, windings, sockets, knurls).

  Key dimensions modelled (mm; the game frame: bore at y 0, emitter lens at z -455,
  butt pad at z +322, x to the right):
    overall 776 long, 224 tall (sight turret to grip), 74 wide (charging knob to cable) (measured in Godot);
    receiver 44 wide (31 flat on top, 6.5 x 45 deg chamfers), 64 tall (y -30..+34),
    three side pockets a side 2.2 deep (ribs 5), five vent slots a side 16 x 8; rail 21.2 wide, 8.2 tall,
    20 slots; coil assembly: collars 68 across, coils 53.6 across x 13 wide on 26.5 mm
    pitch, bobbin flanges 56, tube 23, tie rods 7 on a 63 mm circle; emitter 60
    across, cone to 34, window 30; handguard 64 wide (sides to y +6), 34 flat belly, 60 deep,
    206 long, a 58.4 mm channel for the coils, rod grooves, 4 windows 36 x 11 a side, M-LOK
    32 x 7 (4 a side, 3 under); cell 54.4 over
    the caps, 52 over the can, 100 long; cradle 57 wide; grip 30 wide, 48 deep;
    trigger guard bar 9 x 5; stock bars 21-24 wide, cheek riser 36 wide, butt frame
    37 wide, pad 41 wide x 130 tall x 16 thick.

  Parts (each its own object, origin at its real pivot; Godot frame, m):
    helios_body      anodized aluminium: receiver, rail, sight and rings, cradle,
                     trigger housing and guard, stock frame, hinge, collars (fixed).
    helios_steel     stainless: tube, bobbin flanges, tie rods and nuts, emitter head,
                     riser posts, cable ferrules (fixed).
    helios_copper    the eight windings (fixed).
    helios_poly      polymer / rubber: handguard, grip, cheek riser, butt pad, cables.
    helios_cell      the capacitor cell (the "mag"): origin at its centre
                     (0, -0.062, -0.058); slides down (-y) out of the cradle.
    helios_cellwin   the cell's glowing core seen through its windows (same origin).
    helios_latch     the cell latch, pivot (0, -0.062, -0.1160): turns about x;
                     -0.30 rad (paddle pressed back toward the cell) lifts its tooth
                     forward out of the cell's pocket (checked: no overlap with the plate
                     or the cell anywhere on the swing, and the cell drops clear of it).
    helios_lever     the charging lever (the "bolt"), origin (0.027, 0.012, 0.05):
                     slides back along +z up to 0.07 m in its slot.
    helios_trigger   pivot (0, -0.031, 0.027): turns about x, -0.20 rad at the break.
    helios_vents, helios_coilglow, helios_lens, helios_sightlens: the glowing parts
                     (vent inserts, the light between the bobbins, the emitter window,
                     the sight's lens); not baked, the game gives them its glow.

    python3 tools/blender/helios.py [--preview out_dir]   # build, bake, export assets/models/helios.glb
    python3 tools/blender/helios.py --shapes out_dir      # just the shapes: quick orthographic views
"""
import bisect
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import mats
from mathutils import Matrix, Vector

bpy = bl.bpy
BY = 0.0                   # the bore's height
TO_BL = Matrix.Rotation(math.pi / 2, 4, "X")      # Godot (x, y, z) -> Blender (x, -z, y)

# pivots (Godot space)
P_CELL = (0.0, -0.062, -0.058)
P_LATCH = (0.0, -0.062, -0.1160)
P_LEVER = (0.027, 0.012, 0.050)
P_TRIG = (0.0, -0.031, 0.027)


# ---------------------------------------------------------------- meshes, in Godot space (helpers as in ar7.py)
def obj(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def loft(name, rings, cap0=True, cap1=True, closed=False):
    """Rings of 3D points (same count, same winding) joined in order; capped ends."""
    n = len(rings[0])
    verts = [p for r in rings for p in r]
    faces = []
    m = len(rings)
    for k in range(m - 1 + (1 if closed else 0)):
        a, b = (k % m) * n, ((k + 1) % m) * n
        for i in range(n):
            j = (i + 1) % n
            faces.append((a + i, a + j, b + j, b + i))
    if not closed:
        if cap0:
            faces.append(tuple(reversed(range(n))))
        if cap1:
            faces.append(tuple(range((m - 1) * n, m * n)))
    return obj(name, verts, faces)


def circ(cx, cy, r, n, rx=None):
    """A ring from the top, turning toward +x."""
    rx = r if rx is None else rx
    return [(cx + rx * math.sin(math.tau * i / n), cy + r * math.cos(math.tau * i / n)) for i in range(n)]


def rrect(hwt, hwb, yt, yb, rt, rb, nf=2, nc=4, ns=2, cx=0.0, bow=0.0):
    """A rounded section: half-width hwt at the top, hwb at the bottom, corner radii rt (top)
    and rb (bottom), the sides bowed out by `bow` at their middle. From the top centre toward +x;
    2 (2 nf + 2 nc + ns) points."""
    h = yt - yb
    rt = max(1e-5, min(rt, hwt - 2e-5, h * 0.5))
    rb = max(1e-5, min(rb, hwb - 2e-5, h * 0.5))
    right = []
    ft = hwt - rt
    for i in range(nf):
        right.append((ft * i / nf, yt))
    for i in range(nc):
        a = math.pi / 2 * (1 - i / nc)
        right.append((ft + rt * math.cos(a), yt - rt + rt * math.sin(a)))
    p0, p1 = (hwt, yt - rt), (hwb, yb + rb)
    for i in range(ns):
        t = i / ns
        right.append((p0[0] + (p1[0] - p0[0]) * t + bow * math.sin(math.pi * t), p0[1] + (p1[1] - p0[1]) * t))
    fb = hwb - rb
    for i in range(nc):
        a = -math.pi / 2 * i / nc
        right.append((fb + rb * math.cos(a), yb + rb + rb * math.sin(a)))
    for i in range(nf):
        right.append((fb * (1 - i / nf), yb))
    loop = right + [(0.0, yb)] + [(-x, y) for x, y in reversed(right[1:])]
    return [(cx + x, y) for x, y in loop]


def at_z(sec, z):
    return [(x, y, z) for x, y in sec]


def lathe(name, prof, n, cx=0.0, cy=BY, closed=False):
    """Turned round the axis along z through (cx, cy): prof [(z, r)]."""
    return loft(name, [at_z(circ(cx, cy, r, n), z) for z, r in prof], closed=closed)


def lathe_x(name, prof, n, cy, cz):
    """Turned round an axis across the gun (along x) through (y cy, z cz): prof [(x, r)]."""
    o = lathe(name, prof, n, 0.0, 0.0)
    o.data.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))         # z -> x
    o.data.transform(Matrix.Translation((0.0, cy, cz)))
    return o


def sweep(name, path, hw, ht, n=12, e=2.6):
    """A closed loop [(z, y)] in the gun's plane, swept with a rounded (superellipse) section
    hw across (x) by ht in the plane: a bar bent round, like a trigger guard's bow."""
    m = len(path)
    rings = []
    for i in range(m):
        a, p, b = Vector(path[i - 1]), Vector(path[i]), Vector(path[(i + 1) % m])
        t = (b - a).normalized()
        nrm = Vector((-t.y, t.x))
        ring = []
        for k in range(n):
            th = math.tau * k / n
            c, sn = math.cos(th), math.sin(th)
            u = math.copysign(abs(c) ** (2 / e), c) * ht
            w = math.copysign(abs(sn) ** (2 / e), sn) * hw
            q = p + nrm * u
            ring.append((w, q.y, q.x))
        rings.append(ring)
    return loft(name, rings, closed=True)


def zprism(name, sec, z0, z1):
    """A section [(x, y)] carried straight from z0 to z1."""
    return loft(name, [at_z(sec, z0), at_z(sec, z1)])


def prism(name, pts, x0, x1):
    """A side outline [(z, y)] made solid from x0 to x1."""
    n = len(pts)
    verts = [(x0, y, z) for z, y in pts] + [(x1, y, z) for z, y in pts]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return obj(name, verts, faces)


def box(name, x0, x1, y0, y1, z0, z1):
    return prism(name, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1)


def cyl_x(name, y, z, r, x0, x1, n=16):
    return prism(name, [(z + r * math.sin(math.tau * i / n), y + r * math.cos(math.tau * i / n)) for i in range(n)], x0, x1)


def cyl_z(name, x, y, r, z0, z1, n=16):
    return lathe(name, [(z0, r), (z1, r)], n, x, y)


def cyl_y(name, x, z, r, y0, y1, n=16):
    o = cyl_z(name, 0.0, 0.0, r, -0.5 * (y1 - y0), 0.5 * (y1 - y0), n)
    o.data.transform(Matrix.Rotation(math.pi / 2, 4, "X"))
    o.data.transform(Matrix.Translation((x, 0.5 * (y0 + y1), z)))
    return o


def fillet(pts, r, n=3):
    """Round every corner of a polygon [(a, b)] (radius r, or a list of radii, n segments)."""
    out = []
    m = len(pts)
    for i in range(m):
        rr = r[i] if isinstance(r, (list, tuple)) else r
        p = Vector(pts[i])
        a, b = Vector(pts[i - 1]), Vector(pts[(i + 1) % m])
        u, v = a - p, b - p
        lu, lv = u.length, v.length
        if rr <= 0 or n < 1 or lu < 1e-7 or lv < 1e-7:
            out.append(tuple(p))
            continue
        u.normalize()
        v.normalize()
        cosang = max(-1.0, min(1.0, u.dot(v)))
        th = math.acos(cosang) * 0.5
        if th < 1e-3 or th > math.pi / 2 - 1e-3:
            out.append(tuple(p))
            continue
        t = min(rr / math.tan(th), 0.45 * lu, 0.45 * lv)
        rr = t * math.tan(th)
        bis = (u + v).normalized()
        c = p + bis * (rr / math.sin(th))
        p0, p1 = p + u * t, p + v * t
        a0 = math.atan2(p0.y - c.y, p0.x - c.x)
        a1 = math.atan2(p1.y - c.y, p1.x - c.x)
        da = (a1 - a0 + math.pi) % math.tau - math.pi
        for k in range(n + 1):
            aa = a0 + da * k / n
            out.append((c.x + rr * math.cos(aa), c.y + rr * math.sin(aa)))
    return out


def hull_loop(pts, n):
    """The convex hull of [(x, y)], resampled to n points from the top, turning toward +x."""
    ps = sorted(set((round(x, 7), round(y, 7)) for x, y in pts))

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in ps:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(ps):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    h = lo[:-1] + hi[:-1]            # counter-clockwise
    h = list(reversed(h))           # clockwise: from the top toward +x
    return resample(h, n)


def resample(loop, n):
    top = max(range(len(loop)), key=lambda i: (loop[i][1] - abs(loop[i][0]) * 3.0))
    loop = loop[top:] + loop[:top]
    segs = [math.dist(loop[i], loop[(i + 1) % len(loop)]) for i in range(len(loop))]
    tot = sum(segs)
    out, acc, k = [], 0.0, 0
    for i in range(n):
        s = tot * i / n
        while acc + segs[k] < s:
            acc += segs[k]
            k += 1
        t = (s - acc) / max(segs[k], 1e-9)
        a, b = loop[k], loop[(k + 1) % len(loop)]
        out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def offset(loop, d):
    """Push a convex clockwise loop out by d."""
    out = []
    m = len(loop)
    for i in range(m):
        a, p, b = Vector(loop[i - 1]), Vector(loop[i]), Vector(loop[(i + 1) % m])
        t = (b - a)
        nrm = Vector((t.y, -t.x)).normalized()          # outward for a clockwise loop
        out.append((p.x + nrm.x * d, p.y + nrm.y * d))
    return out


def curve(keys):
    """A smooth, monotone (no overshoot) curve through [(x, y)] (Fritsch-Carlson)."""
    xs = [k[0] for k in keys]
    ys = [k[1] for k in keys]
    n = len(xs)
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [d[0]] + [0.0] * (n - 2) + [d[-1]]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(x):
        if x <= xs[0]:
            return ys[0]
        if x >= xs[-1]:
            return ys[-1]
        i = bisect.bisect_right(xs, x) - 1
        t = (x - xs[i]) / h[i]
        return ((2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * h[i] * m[i]
                + (-2 * t ** 3 + 3 * t ** 2) * ys[i + 1] + (t ** 3 - t ** 2) * h[i] * m[i + 1])
    return f


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def stations(z0, z1, step, dense=()):
    """z values from z0 to z1 about `step` apart, closer (dense: [(za, zb, step)]) where the shape turns."""
    zs = {round(z0, 6), round(z1, 6)}
    z = z0
    while z < z1:
        s = step
        for a, b, st in dense:
            if a <= z <= b:
                s = min(s, st)
        z += s
        if z < z1 - s * 0.3:
            zs.add(round(z, 6))
    return sorted(zs)


def rot_z(o, ang, cx=0.0, cy=BY):
    o.data.transform(Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation((-cx, -cy, 0)))
    return o


def move(o, v):
    o.data.transform(Matrix.Translation(v))
    return o


def _volume(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    v = bm.calc_volume()
    bm.free()
    return v


def cut(o, cutters):
    """Carve the cutters out of o: all at once when that is sound, otherwise one by one (cutters that
    touch each other on a shared face can make the joined boolean throw the whole part away)."""
    cutters = [c for c in cutters if c is not None]
    if not cutters:
        return o
    if len(cutters) == 1:
        bl.cut(o, cutters[0])
        return o
    v0 = _volume(o)
    keep = o.data.copy()
    joined = bl.cutters(cutters)
    bl.cut(o, joined, keep=True)
    v1 = _volume(o)
    if len(o.data.vertices) > 0 and 0.3 * v0 < v1 <= v0 * 1.001:
        bl._drop(joined)
        bpy.data.meshes.remove(keep)
        return o
    old = o.data
    o.data = keep
    bpy.data.meshes.remove(old)
    bl._active(joined)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    for c in list(bpy.context.selected_objects):
        bl.cut(o, c)
    print("  (cut %s one cutter at a time)" % o.name)
    return o


def join(objs, name):
    o = bl.join(objs, name)
    o.data.name = name
    return o


def pivot(o, p):
    """Origin to p (the part's real pivot) without moving its surface."""
    o.data.transform(Matrix.Translation((-p[0], -p[1], -p[2])))
    o.location = p
    return o


def bev(o, w, seg, angle=30.0):
    """A bevel on every edge sharper than `angle`, WITHOUT hardened normals (bl.bevel hardens them,
    and its custom normals smear across big boolean n-gons such as the pocket floors: they baked as
    streaks into the normal and AO maps). The parts are shaded by angle afterwards."""
    m = o.modifiers.new("bevel", "BEVEL")
    m.width = w
    m.segments = seg
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.harden_normals = False
    bl.apply(o, m)
    return o

def resample_open(pts, n):
    """An open polyline resampled to n points, ends kept."""
    segs = [math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
    tot = sum(segs)
    out, acc, k = [], 0.0, 0
    for i in range(n):
        s = tot * i / (n - 1)
        while k < len(segs) - 1 and acc + segs[k] < s:
            acc += segs[k]
            k += 1
        t = min(1.0, (s - acc) / max(segs[k], 1e-9))
        a, b = pts[k], pts[k + 1]
        out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out



def sweep_open(name, path, hw, ht, n=12, e=2.6, x=0.0):
    """An open path [(z, y)] in the gun's plane swept with a rounded (superellipse) section,
    hw across (x) by ht in the plane; capped ends."""
    m = len(path)
    rings = []
    for i in range(m):
        a, p, b = Vector(path[max(i - 1, 0)]), Vector(path[i]), Vector(path[min(i + 1, m - 1)])
        t = (b - a).normalized()
        nrm = Vector((-t.y, t.x))
        ring = []
        for k in range(n):
            th = math.tau * k / n
            c, sn = math.cos(th), math.sin(th)
            u = math.copysign(abs(c) ** (2 / e), c) * ht
            w = math.copysign(abs(sn) ** (2 / e), sn) * hw
            q = p + nrm * u
            ring.append((x + w, q.y, q.x))
        rings.append(ring)
    return loft(name, rings)


def tube3(name, pts, r, n=10, samples=8):
    """A round tube along a smooth (Catmull-Rom) path through 3D points."""
    P = [Vector(p) for p in pts]

    def cr(i, t):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)
    S = []
    for i in range(len(P) - 1):
        for k in range(samples):
            S.append(cr(i, k / samples))
    S.append(P[-1])
    rings = []
    ref = Vector((0.0, 1.0, 0.0))
    for i, p in enumerate(S):
        t = (S[min(i + 1, len(S) - 1)] - S[max(i - 1, 0)]).normalized()
        u = (ref - t * ref.dot(t)).normalized()
        ref = u
        v = t.cross(u)
        rings.append([tuple(p + (u * math.cos(a) + v * math.sin(a)) * r) for a in [math.tau * j / n for j in range(n)]])
    return loft(name, rings), S


def ring_x(name, cy, cz, r0, r1, x0, x1, n):
    """A short thick-walled ring turned round an axis along x (a washer, a cup)."""
    return lathe_x(name, [(x0, r0), (x0, r1), (x1, r1), (x1, r0)], n, cy, cz)


def annulus(name, z0, z1, r0, r1, n, cx=0.0, cy=BY, ch=0.0):
    """A ring round the axis along z, from z0 to z1, r0 inside, r1 outside, its outer edges chamfered by ch."""
    if ch > 0:
        prof = [(z0, r0), (z0, r1 - ch), (z0 + ch, r1), (z1 - ch, r1), (z1, r1 - ch), (z1, r0)]
    else:
        prof = [(z0, r0), (z0, r1), (z1, r1), (z1, r0)]
    return lathe(name, prof, n, cx, cy, closed=True)


def stadium(z0, z1, y0, y1, n=3):
    r = 0.5 * min(z1 - z0, y1 - y0) * 0.98
    return fillet([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], r, n)


def chamf_sec(hw, yt, yb, ct, cb, n, rr=0.0015):
    """A machined section: flat top (hw - ct each side), 45-deg chamfers ct at the top, cb at the
    bottom, straight sides; corners rounded rr. From the top centre toward +x, n points."""
    pts = [(0.0, yt), (hw - ct, yt), (hw, yt - ct), (hw, yb + cb), (hw - cb, yb),
           (-(hw - cb), yb), (-hw, yb + cb), (-hw, yt - ct), (-(hw - ct), yt)]
    pts = fillet(pts, [0.0, rr, rr, rr * 0.8, rr * 0.8, rr * 0.8, rr * 0.8, rr, rr], 2)
    return resample(pts, n)


def scaled(sec, k, cy):
    return [(x * k, cy + (y - cy) * k) for x, y in sec]


def hexnut_z(name, cx, cy, z0, z1, r):
    return lathe(name, [(z0, r), (z1, r)], 6, cx, cy)


# ---------------------------------------------------------------- receiver, rail, screws
RC_TOP = curve([(-0.161, 0.034), (0.058, 0.034), (0.090, 0.0295), (0.124, 0.0225)])
RC_BOT = curve([(-0.161, -0.030), (0.124, -0.030)])
RC_HW = curve([(-0.161, 0.022), (0.060, 0.022), (0.124, 0.0175)])
PK_D = 0.0022                                 # the milled side pockets: 2.2 mm deep
PK_FLOOR = 0.022 - PK_D                       # their floor's |x|
PK_COVE = 0.0015                              # the floor-to-wall radius (the end mill's corner)
PK_Y = (-0.017, 0.021)
# three pockets a side, 5 mm ribs between them (MRAD / AXSR flanks): the vent pocket (three
# vents), the second vent pocket (two), the rear pocket (the serial plate on the left; on the
# right it stops short of the lever slot)
POCKETS = [(-0.150, -0.0655), (-0.0605, -0.0060), (-0.0010, 0.0400)]
POCKET_R1 = (-0.0010, 0.0260)                  # the right rear pocket
VENTS = [(-0.128 + k * 0.026, 0.0035) for k in range(5)]     # (z centre, y centre), 16 x 8


def pocket_cut(sx, z0, z1, y0, y1, hi, rc=0.004):
    """A milled pocket's cutter on side sx: the outline (corner radius rc) PK_D deep, its floor
    edge coved PK_COVE (a bull-nose end mill) on the detailed copy."""
    def outline(d):
        return fillet([(z0 + d, y0 + d), (z1 - d, y0 + d), (z1 - d, y1 - d), (z0 + d, y1 - d)], max(rc - d, 0.0003), 3 if hi else 2)
    if not hi:
        return prism("pocket", outline(0.0), min(sx * PK_FLOOR, sx * 0.05), max(sx * PK_FLOOR, sx * 0.05))
    rings = []
    K = 4
    for k in range(K + 1):
        ph = math.pi / 2 * k / K
        d = PK_COVE * (1 - math.sin(ph))
        x = sx * (PK_FLOOR + PK_COVE * (1 - math.cos(ph)))
        rings.append([(x, y, z) for z, y in outline(d)])
    rings.append([(sx * 0.05, y, z) for z, y in outline(0.0)])
    return loft("pocket", rings)


def rcv_sec(z, n):
    return chamf_sec(RC_HW(z), RC_TOP(z), RC_BOT(z), 0.0065, 0.0035, n)


def sharp_floors(o, xf):
    """Mark the pocket floors' edges sharp: the floors are big flat n-gons, and the cove's first
    facet (22.5 deg) would otherwise be smoothed into them, tilting their rim normals, which the
    fan triangles interpolate across the floor (streaks in the baked normals and AO)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for f in bm.faces:
        if abs(f.normal.x) > 0.9999 and abs(abs(f.calc_center_median().x) - xf) < 1e-4:
            for e in f.edges:
                e.smooth = False
    bm.to_mesh(o.data)
    bm.free()


def receiver_parts(hi):
    n = 48 if hi else 24
    zs = stations(-0.161, 0.124, 0.012 if hi else 0.06, dense=[(0.050, 0.124, 0.006 if hi else 0.017)])
    rings = []
    for z in zs:
        sec = rcv_sec(z, n)
        cy = 0.5 * (RC_TOP(z) + RC_BOT(z))
        if z == zs[0]:
            sec = scaled(sec, 0.94, cy)
        rings.append(at_z(sec, z))
    rings.insert(1, at_z(rcv_sec(-0.1595, n), -0.1595))
    rec = loft("receiver", rings)
    pk = []
    y0, y1 = PK_Y
    for sx in (-1, 1):
        for i, (z0, z1) in enumerate(POCKETS):
            if sx > 0 and i == 2:
                z0, z1 = POCKET_R1
            pk.append(pocket_cut(sx, z0, z1, y0, y1, hi))
    cut(rec, pk)                 # the pockets first, then the vents in their floors (one joined cut drops the vents)
    cuts = []
    for sx in (-1, 1):
        for zc, yc in VENTS:
            xa = sx * (PK_FLOOR - 0.0040)
            cuts.append(prism("vent", stadium(zc - 0.008, zc + 0.008, yc - 0.004, yc + 0.004, 3 if hi else 2),
                              min(xa, sx * 0.05), max(xa, sx * 0.05)))
    # the charging lever's slot along the right side
    cuts.append(box("lever_slot", 0.0175, 0.04, 0.0080, 0.0160, 0.031, 0.130))
    cut(rec, cuts)
    if hi:
        bev(rec, 0.0006, 2, angle=40)
        sharp_floors(rec, PK_FLOOR)
    parts = [rec]
    # front flange where the rear collar seats
    return parts


def rail_parts(hi):
    z0, z1 = -0.150, 0.054
    d = 0.034 - 0.0286
    sec = [(0.0, 0.0368 + d), (0.0106, 0.0368 + d), (0.0106, 0.0352 + d), (0.0079, 0.0325 + d), (0.0079, 0.0280 + d),
           (-0.0079, 0.0280 + d), (-0.0079, 0.0325 + d), (-0.0106, 0.0352 + d), (-0.0106, 0.0368 + d)]
    r = zprism("rail", sec, z0, z1)
    nslot = 20
    sl = [box("rail_slot", -0.012, 0.012, 0.0336 + d, 0.045, z0 + 0.007 + 0.010 * k - 0.0026, z0 + 0.007 + 0.010 * k + 0.0026) for k in range(nslot)]
    cut(r, sl)
    bev(r, 0.0004, 2 if hi else 1)
    return [r]


def screw_x(name, y, z, sx, xs, hi, r=0.0027):
    """A socket cap screw head standing 1.2 mm proud of the side at x = sx * xs."""
    if sx > 0:
        prof, face = [(xs - 0.0003, r), (xs + 0.0009, r), (xs + 0.0012, r - 0.0004)], xs + 0.0012
    else:
        prof, face = [(-xs - 0.0012, r - 0.0004), (-xs - 0.0009, r), (-xs + 0.0003, r)], -xs - 0.0012
    h = lathe_x(name, prof, 20 if hi else 10, y, z)
    if hi:
        cut(h, [lathe_x("sock", [(face - 0.0008, 0.0012), (face + 0.0008, 0.0012)], 6, y, z)])
    return h


def serial_plate(hi):
    """A stamped steel serial plate riveted to the floor of the left rear pocket (0.5 mm thick)."""
    za, zb, ya, yb = 0.0050, 0.0340, -0.0095, 0.0125
    x0, x1 = -PK_FLOOR - 0.0005, -PK_FLOOR + 0.0001
    pl = prism("serial_plate", fillet([(za, ya), (zb, ya), (zb, yb), (za, yb)], 0.0015, 2), x0, x1)
    if hi:          # the stamped lines (maker, model, serial), 0.15 mm deep
        cut(pl, [box("stamp", x0 - 0.001, x0 + 0.00015, y - 0.0005, y + 0.0005, za + 0.0055, za + 0.0055 + w)
                 for y, w in ((0.0080, 0.018), (0.0045, 0.012), (0.0010, 0.016), (-0.0030, 0.009), (-0.0055, 0.014))])
    out = [pl]
    for z in (za + 0.0028, zb - 0.0028):           # two drive rivets
        out.append(lathe_x("rivet", [(x0 - 0.0006, 0.0004), (x0 - 0.0005, 0.0010), (x0 - 0.0002, 0.0013), (x0 + 0.0002, 0.0013)],
                           12 if hi else 6, 0.0015, z))
    return out


def screws(hi):
    out = []
    for sx in (-1, 1):
        for y, z in ((0.024, -0.1555), (-0.022, -0.1555), (0.026, 0.050), (-0.022, 0.050), (-0.0215, -0.040)):
            if sx > 0 and z == 0.050 and y > 0:
                continue                      # (the lever slot is there on the right)
            out.append(screw_x("screw", y, z, sx, 0.022, hi))
    return out


# ---------------------------------------------------------------- the tube sight
SY = 0.066          # its axis


def sight_parts(hi):
    n = 40 if hi else 20
    tube = lathe("sight", [(-0.0680, 0.0128), (-0.0755, 0.0132), (-0.0755, 0.0178), (-0.0600, 0.0178), (-0.0560, 0.0152),
                           (0.0030, 0.0152), (0.0045, 0.0162), (0.0165, 0.0162), (0.0185, 0.0140), (0.0185, 0.0105)], n, 0.0, SY)
    parts = [tube]
    # turrets: elevation on top, windage on the right, the battery cap on the left
    parts.append(cyl_y("turret_top", 0.0, -0.030, 0.0078, SY + 0.012, SY + 0.0215, 24 if hi else 12))
    parts.append(cyl_y("turret_cap", 0.0, -0.030, 0.0068, SY + 0.0215, SY + 0.0235, 24 if hi else 12))
    parts.append(cyl_x("turret_r", SY, -0.030, 0.0078, 0.012, 0.0215, 24 if hi else 12))
    parts.append(cyl_x("turret_rc", SY, -0.030, 0.0068, 0.0215, 0.0235, 24 if hi else 12))
    parts.append(cyl_x("batt_cap", SY, -0.030, 0.0070, -0.0225, -0.012, 24 if hi else 12))
    box_t = box("turret_box", -0.0125, 0.0125, SY - 0.0085, SY + 0.0130, -0.040, -0.020)
    bev(box_t, 0.0025, 2 if hi else 1)
    parts.append(box_t)
    # two ring mounts with cross bolts into the rail slots
    for zc in (-0.044, -0.003):
        parts.append(annulus("ring", zc - 0.0045, zc + 0.0045, 0.0151, 0.0186, n, 0.0, SY, 0.0006))
        base = prism("ring_base", fillet([(zc - 0.0045, 0.0420), (zc + 0.0045, 0.0420), (zc + 0.0045, SY - 0.010),
                                          (zc - 0.0045, SY - 0.010)], 0.001, 1), -0.0115, 0.0115)
        bev(base, 0.0006, 2 if hi else 1)
        parts.append(base)
        parts.append(lathe_x("ring_nut", [(-0.0175, 0.0042), (-0.0115, 0.0042)], 6, 0.0465, zc))
        parts.append(lathe_x("ring_bolt", [(0.0115, 0.0030), (0.0135, 0.0030)], 12, 0.0465, zc))
        parts.append(lathe_x("ring_screw", [(-0.004, 0.0024), (0.004, 0.0024)], 10, SY + 0.0195, zc))
    return parts


# ---------------------------------------------------------------- the focusing barrel
COIL_Z = [-0.1880 - k * 0.0265 for k in range(8)]
ROD_R = 0.0315
ROD_A = [math.radians(45 + 90 * k) for k in range(4)]


def rod_xy(a):
    return ROD_R * math.cos(a), ROD_R * math.sin(a)


def collars(hi):
    n = 48 if hi else 24
    out = []
    for z0, z1 in ((-0.175, -0.1595), (-0.399, -0.385)):      # (the rear one laps 1.5 mm over the receiver's nose)
        c = annulus("collar", z0, z1, 0.0112, 0.034, n, ch=0.0012)
        cl = []
        for a in ROD_A:                       # the rods sit in notches round the rim
            x, y = rod_xy(a)
            cl.append(cyl_z("notch", x, y, 0.0037, z0 - 0.01, z1 + 0.01, 12 if hi else 8))
        if hi:                                 # clamp slit and its screw on the left
            cl.append(box("slit", -0.04, -0.028, -0.0007, 0.0007, z0 - 0.01, z1 + 0.01))
        cut(c, cl)
        out.append(c)
        out.append(cyl_x("collar_screw", 0.0, 0.5 * (z0 + z1), 0.0026, -0.0355, -0.0310, 12 if hi else 8))
    return out


def steel_parts(hi):
    n = 36 if hi else 16
    out = []
    out.append(lathe("tube", [(-0.161, 0.0112), (-0.405, 0.0112)], n))
    for zc in COIL_Z:                              # bobbin flanges either side of each winding
        for s in (-1, 1):
            z = zc + s * 0.0070
            out.append(annulus("flange", z - 0.0006, z + 0.0006, 0.0110, 0.0280, n))
    for a in ROD_A:
        x, y = rod_xy(a)
        out.append(cyl_z("rod", x, y, 0.0035, -0.1745, -0.3985, 12 if hi else 8))
        nut = hexnut_z("nut", x, y, -0.4025, -0.3985, 0.0055)
        out.append(nut)
        out.append(lathe("rod_end", [(-0.4035, 0.0030), (-0.4025, 0.0035)], 10 if hi else 6, x, y))
    # the emitter head: a neck, a finned body, the cone, the window's retaining ring
    fins = []
    z = -0.4065
    while z > -0.4215:
        fins += [(z, 0.0300), (z - 0.0018, 0.0300), (z - 0.0020, 0.0262), (z - 0.0035, 0.0262)]
        z -= 0.0038
    prof = [(-0.399, 0.0112), (-0.399, 0.0205), (-0.4045, 0.0205), (-0.4050, 0.0285), (-0.4060, 0.0300)] + fins + \
           [(-0.4235, 0.0300), (-0.4250, 0.0288), (-0.4262, 0.0262), (-0.4460, 0.0185), (-0.4468, 0.0196), (-0.4525, 0.0196),
            (-0.4533, 0.0186), (-0.4533, 0.0158), (-0.4515, 0.0150)]
    em = lathe("emitter", prof, 48 if hi else 24)
    if hi:          # spanner notches in the retaining ring
        cut(em, [box("notch", -0.0018, 0.0018, 0.0150, 0.022, -0.456, -0.4505)] + [rot_z(box("notch", -0.0018, 0.0018, 0.0150, 0.022, -0.456, -0.4505), a)
                                                                                    for a in (math.pi * 0.5, math.pi, math.pi * 1.5)])
    out.append(em)
    # the cheek riser's posts and its lock knob, the cable ferrules (added in cables())
    for z in (0.190, 0.262):
        out.append(cyl_y("riser_post", 0.0, z, 0.0040, 0.016, 0.0275, 16 if hi else 8))
    return out


def coil_parts(hi):
    out = []
    n = 40 if hi else 20
    for zc in COIL_Z:
        if hi:          # the turns of 1.75 mm wire across the bobbin
            prof = [(zc - 0.0064, 0.0114), (zc - 0.0064, 0.0262)]
            k = 64
            for i in range(k + 1):
                t = i / k
                z = zc - 0.0064 + 0.0128 * t
                prof.append((z, 0.0262 + 0.0007 * abs(math.sin(math.pi * t * 7.3))))
            prof += [(zc + 0.0064, 0.0262), (zc + 0.0064, 0.0114)]
        else:
            prof = [(zc - 0.0064, 0.0114), (zc - 0.0064, 0.0258), (zc - 0.0054, 0.0268), (zc + 0.0054, 0.0268),
                    (zc + 0.0064, 0.0258), (zc + 0.0064, 0.0114)]
        out.append(lathe("coil", prof, n, closed=True))
    return out


def coilglow_parts(hi):
    out = []
    for zc in COIL_Z[:-1]:
        # the light comes off the tube, deep between the bobbins: the flanges (r 28) stand 9 mm proud of it
        out.append(annulus("gap_glow", zc - 0.0194, zc - 0.0071, 0.0113, 0.0190, 32 if hi else 16))
    return out


def lens_part(hi):
    n = 32 if hi else 16
    return lathe("lens", [(-0.4518, 0.0151), (-0.4530, 0.0128), (-0.4540, 0.0085), (-0.4545, 0.0030)], n)


# ---------------------------------------------------------------- the handguard (the support hand's)
HG_Z = (-0.383, -0.177)          # from the front collar to the rear one (2 mm clear of each)
HG_WIN = [-0.216, -0.258, -0.300, -0.342]     # the side vent windows' and M-LOK slots' centres
HG_BOT = [-0.237, -0.279, -0.321]             # the bottom M-LOK slots
HG_SCREW_Z = (-0.1885, -0.3715)               # the clamp screws at both ends


def hg_sec(z, n):
    """A free-float M-LOK handguard's section (51-58 mm on AR handguards; 64 here to clear the
    56 mm bobbin flanges): straight sides up to the bore line (y +6), tapering below the rods to
    a 34 mm flat belly; the coil channel is bored out of it afterwards."""
    pts = [(0.0, 0.006), (0.0300, 0.006), (0.0320, 0.0040), (0.0320, -0.0220), (0.0272, -0.0460), (0.0170, -0.0540),
           (-0.0170, -0.0540), (-0.0272, -0.0460), (-0.0320, -0.0220), (-0.0320, 0.0040), (-0.0300, 0.006)]
    return resample(fillet(pts, [0.0, 0.0006, 0.0012, 0.006, 0.006, 0.005, 0.005, 0.006, 0.006, 0.0012, 0.0006], 3), n)


def hg_x(y):
    """The handguard side's half-width at height y (the straight part and the taper below it)."""
    if y >= -0.022:
        return 0.0320
    return 0.0320 - 0.0048 * min(1.0, (-0.022 - y) / 0.024)


def handguard(hi):
    n = 56 if hi else 30
    z0, z1 = HG_Z
    zs = [z0, z0 + 0.0015, z0 + 0.004] + stations(z0 + 0.008, z1 - 0.008, 0.02 if hi else 0.21) + [z1 - 0.004, z1 - 0.0015, z1]
    rings = []
    for z in zs:
        e = min(z - z0, z1 - z)
        k = 1.0 - max(0.0, 0.004 - e) / 0.004 * 0.05
        rings.append(at_z(scaled(hg_sec(z, n), k, -0.024), z))
    hg = loft("handguard", rings)
    cuts = [cyl_z("hg_channel", 0.0, 0.0, 0.0292, z0 - 0.01, z1 + 0.01, 48 if hi else 24)]
    for a in ROD_A:
        x, y = rod_xy(a)
        if y < 0:
            cuts.append(cyl_z("rod_groove", x, y, 0.0042, z0 - 0.01, z1 + 0.01, 12 if hi else 8))
    for sx in (-1, 1):
        for zc in HG_WIN:
            # long vent windows through the wall (the coils and their light show through)
            cuts.append(prism("hg_window", stadium(zc - 0.018, zc + 0.018, -0.0150, -0.0040, 3 if hi else 2),
                              min(sx * 0.018, sx * 0.05), max(sx * 0.018, sx * 0.05)))
            # M-LOK slots on the lower half, 32 x 7, recessed 3 mm
            xa = sx * (hg_x(-0.034) - 0.003)
            cuts.append(prism("mlok", stadium(zc - 0.016, zc + 0.016, -0.0375, -0.0305, 3 if hi else 2),
                              min(xa, sx * 0.05), max(xa, sx * 0.05)))
    for zc in HG_BOT:                        # the 6 o'clock row
        cuts.append(box("mlok_bot", -0.0035, 0.0035, -0.060, -0.051, zc - 0.016, zc + 0.016))
        if hi:
            for s_ in (-1, 1):
                cuts.append(cyl_y("mlok_end", 0.0, zc + s_ * 0.016, 0.0035, -0.060, -0.051, 12))
    cuts.append(cyl_y("qd_hole", 0.0, -0.362, 0.0038, -0.062, -0.049, 16 if hi else 8))
    cut(hg, cuts)
    if hi:
        bev(hg, 0.0005, 2, angle=40)
    return hg


def hg_hardware(hi):
    """Its clamp screws (two a side at each end, into the tie rods) and the QD sling cup under the front."""
    screws_, steel = [], []
    for sx in (-1, 1):
        for z in HG_SCREW_Z:
            for y in (-0.0030, -0.0190):
                screws_.append(screw_x("hg_screw", y, z, sx, hg_x(y), hi, 0.0025))
    cup = lathe("qd_cup", [(-0.0570, 0.0040), (-0.0570, 0.0068), (-0.0560, 0.0076), (-0.0520, 0.0076), (-0.0520, 0.0040)],
                20 if hi else 10, 0.0, 0.0, closed=True)
    cup.data.transform(Matrix.Rotation(-math.pi / 2, 4, "X"))          # z -> y: a cup facing down
    cup.data.transform(Matrix.Translation((0.0, 0.0, -0.362)))
    steel.append(cup)
    return screws_, steel


# ---------------------------------------------------------------- the capacitor cell and its cradle
CY, CZ = P_CELL[1], P_CELL[2]
CZ0, CZ1 = CZ - 0.050, CZ + 0.050        # the cell's ends: -0.108, -0.008


def cell_parts(hi):
    n = 48 if hi else 24
    sh = lathe("cell_shell", [(CZ0, 0.0180), (CZ0, 0.0250), (CZ0 + 0.0010, 0.0268), (CZ0 + 0.0016, 0.0272), (CZ0 + 0.0115, 0.0272),
                              (CZ0 + 0.0120, 0.0260), (CZ1 - 0.0120, 0.0260), (CZ1 - 0.0115, 0.0272), (CZ1 - 0.0016, 0.0272),
                              (CZ1 - 0.0010, 0.0268), (CZ1, 0.0250), (CZ1, 0.0180)], n, 0.0, CY)
    cuts = []
    for a in (math.pi * 0.5, math.pi, math.pi * 1.5):     # three windows: right, bottom, left
        w = box("window", -0.0068, 0.0068, CY + 0.0205, CY + 0.032, CZ - 0.0300, CZ + 0.0300)
        cuts.append(rot_z(w, a, 0.0, CY))
        for zz in (CZ - 0.0300, CZ + 0.0300):
            e = cyl_y("window_end", 0.0, zz, 0.0068, CY + 0.0205, CY + 0.032, 16 if hi else 8)
            cuts.append(rot_z(e, a, 0.0, CY))
    # the latch tooth's pocket (its top relieved so the tooth swings out of it without binding)
    cuts.append(box("latch_pocket", -0.0058, 0.0058, -0.0485, -0.0388, CZ0 - 0.01, CZ0 + 0.0045))
    for x, y in DETENTS:      # the dimples the cradle's spring plungers click into (the rear catch)
        cuts.append(ball("dimple", x, y, CZ1, 0.0019, 12 if hi else 8))
    if hi:          # grip flutes round both caps
        for k in range(24):
            a = math.tau * (k + 0.5) / 24
            for za, zb in ((CZ0 + 0.0022, CZ0 + 0.0108), (CZ1 - 0.0108, CZ1 - 0.0022)):
                f = box("flute", -0.0009, 0.0009, CY + 0.0266, CY + 0.030, za, zb)
                cuts.append(rot_z(f, a, 0.0, CY))
    cut(sh, cuts)
    if hi:
        bev(sh, 0.0004, 2, angle=40)
    parts = [sh]
    bands = [annulus("band", z - 0.0016, z + 0.0016, 0.0250, 0.0267, n, 0.0, CY) for z in (CZ - 0.035, CZ + 0.035)]
    # the terminal block on top: raised 4 mm, two slots with copper blades in them
    tb = box("term_block", -0.0090, 0.0090, CY + 0.0225, CY + 0.0300, CZ - 0.034, CZ + 0.034)
    bev(tb, 0.0012, 2 if hi else 1)
    tcut = [box("term_slot", x - 0.0012, x + 0.0012, CY + 0.026, CY + 0.031, CZ - 0.026, CZ + 0.026) for x in (-0.0042, 0.0042)]
    cut(tb, tcut)
    blades = [box("blade", x - 0.0004, x + 0.0004, CY + 0.024, CY + 0.0292, CZ - 0.022, CZ + 0.022) for x in (-0.0042, 0.0042)]
    return parts, bands, [tb], blades


def cellwin_part(hi):
    # runs past the windows' round ends (CZ +-0.0368) so the light fills them edge to edge
    return lathe("cell_core", [(CZ - 0.0400, 0.0236), (CZ + 0.0400, 0.0236)], 32 if hi else 16, 0.0, CY)


CR_Z = (CZ0 - 0.0045, CZ1 + 0.0045)      # the cradle: -0.1125 .. -0.0035
# The rear catch: two spring plungers (6 mm threaded bodies, 3 mm balls) screwed through the
# rear plate; their balls click into dimples in the cell's rear cap. The front latch's tooth and
# these hold the cell at both ends (a tool pack's latch and rail, an AK mag's lip and catch).
DETENTS = [(-0.0140, CY - 0.0040), (0.0140, CY - 0.0040)]


def ball(name, x, y, z, r, n):
    """A sphere (as a lathe along z)."""
    prof = [(z - r * math.cos(math.pi * k / 6), max(r * math.sin(math.pi * k / 6), r * 0.08)) for k in range(7)]
    return lathe(name, prof, n, x, y)


def detent_parts(hi):
    out = []
    for x, y in DETENTS:
        zf = CZ1 + 0.0006                     # the plate's inner face
        body = lathe("plunger", [(zf, 0.0026), (zf + 0.0050, 0.0026), (zf + 0.0050, 0.0030), (zf + 0.0062, 0.0030),
                                 (zf + 0.0066, 0.0026)], 16 if hi else 8, x, y)
        if hi:          # its hex socket
            cut(body, [lathe("sock", [(zf + 0.0055, 0.0015), (zf + 0.0080, 0.0015)], 6, x, y)])
        out.append(body)
        out.append(ball("plunger_ball", x, y, CZ1 + 0.0004, 0.0015, 12 if hi else 6))
    return out


def cradle_parts(hi):
    n = 36 if hi else 20
    z0, z1 = CR_Z
    sec = resample(rrect(0.0200, 0.0285, -0.0260, -0.0540, 0.0020, 0.0035, 3, 5, 4, bow=0.0010), n)
    # (the arms end 2 mm inside the end plates: coplanar end faces z-fight in the AO bake)
    arms = loft("cradle", [at_z(sec, z) for z in (z0 + 0.002, z1 - 0.002)])
    # (two cuts: joined, the terminal block's bay was dropped and the block ran into the cradle's roof)
    cut(arms, [cyl_z("cell_bay", 0.0, CY, 0.0277, z0 - 0.01, z1 + 0.01, 48 if hi else 24)])
    cut(arms, [box("term_bay", -0.0098, 0.0098, CY + 0.020, -0.0300, CZ - 0.0355, CZ + 0.0355)])
    if hi:
        bev(arms, 0.0006, 2, angle=40)
    parts = [arms]
    plate_sec = resample(fillet([(0.0, -0.0260), (0.0285, -0.0260), (0.0285, -0.0640), (0.0150, -0.0745), (-0.0150, -0.0745),
                                 (-0.0285, -0.0640), (-0.0285, -0.0260)], [0, 0.002, 0.010, 0.006, 0.006, 0.010, 0.002], 3), n)
    for za, zb in ((z0, CZ0 - 0.0006), (CZ1 + 0.0006, z1)):
        p = loft("cradle_plate", [at_z(plate_sec, za), at_z(plate_sec, zb)])
        if za == z0:              # the window the latch's tooth passes through
            # (its top clears the tooth's whole swing to LATCH_OPEN: the tooth's top corner rises to y -0.0386)
            cut(p, [box("tooth_win", -0.0062, 0.0062, -0.0490, -0.0365, z0 - 0.01, CZ0 + 0.001)])
        bev(p, 0.0006, 2 if hi else 1)
        parts.append(p)
    # the latch's hinge lugs either side of it
    for sx in (-1, 1):
        parts.append(cyl_x("latch_lug", P_LATCH[1], P_LATCH[2], 0.0045, sx * 0.0072 - 0.0025, sx * 0.0072 + 0.0025, 16 if hi else 8))
        parts.append(box("lug_web", sx * 0.0072 - 0.0025, sx * 0.0072 + 0.0025, P_LATCH[1] - 0.004, P_LATCH[1] + 0.004, P_LATCH[2], z0 + 0.0005))
    return parts


def latch_part(hi):
    """The pack-style latch: a paddle hanging below its pin, the tooth above it reaching back through
    the front plate's window into the cell's pocket. Pressing the paddle back toward the cell swings
    the tooth forward out of the pocket. The paddle stands 5 mm in front of the plate (the spring's
    relief), so at LATCH_OPEN (-0.30 rad) it still clears the plate (1.2 mm) and the cell's cap."""
    zb = CZ0 - 0.0045 - 0.0045          # the paddle's back face: 4.5 mm in front of the plate's front face
    out = prism("latch", fillet([(zb - 0.0060, -0.0395), (zb - 0.0005, -0.0395), (zb - 0.0005, -0.0800), (zb - 0.0035, -0.0880),
                                 (zb - 0.0125, -0.0905), (zb - 0.0135, -0.0870), (zb - 0.0070, -0.0800), (zb - 0.0060, -0.0560)],
                                [0.0015, 0.001, 0.002, 0.002, 0.0015, 0.0015, 0.003, 0.002], 3 if hi else 2), -0.0045, 0.0045)
    if hi:          # thumb ridges on the paddle
        rs = []
        for k in range(4):
            y = -0.0868 + 0.0030 * k
            r = box("ridge", -0.006, 0.006, y - 0.0006, y + 0.0006, zb - 0.020, zb - 0.0075 - 0.001 * k)
            rs.append(r)
        cut(out, rs)
    bev(out, 0.0006 if hi else 0.0005, 2 if hi else 1)
    tooth = box("tooth", -0.0052, 0.0052, -0.0478, -0.0412, zb - 0.0010, CZ0 + 0.0040)
    bev(tooth, 0.0005, 2 if hi else 1)
    boss = cyl_x("latch_boss", P_LATCH[1], P_LATCH[2], 0.0034, -0.0047, 0.0047, 16 if hi else 10)
    web = box("latch_web", -0.0045, 0.0045, P_LATCH[1] - 0.003, P_LATCH[1] + 0.003, zb - 0.002, P_LATCH[2] + 0.002)
    return join([out, tooth, boss, web], "latch")


# ---------------------------------------------------------------- trigger housing, guard, trigger, grip
def lower_parts(hi):
    sec = resample(rrect(0.0110, 0.0110, -0.0250, -0.0365, 0.001, 0.0030, 2, 3, 2), 22 if hi else 14)
    lo = loft("trig_housing", [at_z(sec, -0.0040), at_z(sec, 0.064)])
    cut(lo, [box("trig_slot", -0.0040, 0.0040, -0.045, -0.024, 0.0185, 0.0345)])
    bev(lo, 0.0006, 2 if hi else 1)
    path = fillet([(-0.0050, -0.0560), (-0.0010, -0.0640), (0.0080, -0.0662), (0.0400, -0.0662), (0.0500, -0.0600), (0.0545, -0.0470)],
                  [0.0, 0.004, 0.006, 0.008, 0.006, 0.0], 4 if hi else 2)
    bow = sweep_open("guard", resample_open(path, 40 if hi else 20), 0.0046, 0.0025, 16 if hi else 8)
    out = [lo, bow]
    # the safety selector over the grip, both sides (AR pattern: a boss and a thumb lever)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.0215, sx * 0.0238))
        out.append(cyl_x("safety_boss", -0.0160, 0.0680, 0.0046, x0, x1, 20 if hi else 10))
        x0, x1 = sorted((sx * 0.0228, sx * 0.0250))
        lv = prism("safety_lever", fillet([(0.0690, -0.0128), (0.0505, -0.0190), (0.0495, -0.0232), (0.0690, -0.0192)],
                                          [0.002, 0.0015, 0.0015, 0.002], 2), x0, x1)
        bev(lv, 0.0004, 2 if hi else 1)
        out.append(lv)
    return out


def trigger_part(hi):
    o = fillet([(0.0230, -0.0270), (0.0310, -0.0270), (0.0312, -0.0360), (0.0290, -0.0460), (0.0292, -0.0540),
                (0.0310, -0.0590), (0.0284, -0.0607), (0.0254, -0.0575), (0.0226, -0.0505), (0.0216, -0.0435), (0.0224, -0.0350)],
               [0.0006, 0.001, 0.002, 0.004, 0.003, 0.0012, 0.0012, 0.004, 0.004, 0.004, 0.003], 3 if hi else 2)
    t = prism("trigger", o, -0.0030, 0.0030)
    bev(t, 0.0008 if hi else 0.0006, 3 if hi else 1)
    return t


RAKE = 0.24
GH = Vector((0.0, -0.068, 0.076))            # the right hand's spot on the grip's axis
GD = Vector((0.0, -math.cos(RAKE), math.sin(RAKE)))      # down the grip
GF = Vector((0.0, -math.sin(RAKE), -math.cos(RAKE)))     # toward the muzzle, square to the grip


def grip_part(hi):
    n = 44 if hi else 24
    ss = stations(-0.046, 0.0600, 0.002 if hi else 0.0045)
    ss += [0.0620, 0.0635, 0.0645]
    e = 2.6
    rings = []
    for s in ss:
        win = smoothstep(-0.022, -0.012, s) * (1.0 - smoothstep(0.040, 0.050, s))
        groove = 0.0024 * math.cos(math.tau * (s + 0.004) / 0.0215) * win
        front = 0.0205 - groove
        back = 0.0255 + 0.0022 * math.exp(-((s - 0.018) / 0.020) ** 2)
        hw = 0.0142 + 0.0008 * smoothstep(-0.03, 0.0, s)
        fl = smoothstep(0.046, 0.060, s) * 0.0016
        front += fl
        back += fl
        hw += fl
        k = {0.0620: 0.96, 0.0635: 0.86, 0.0645: 0.62}.get(round(s, 4), 1.0)
        c = GH + GD * s
        ring = []
        for i in range(n):
            th = math.tau * i / n
            cs, sn = math.cos(th), math.sin(th)
            ext = front if cs >= 0 else back
            a = math.copysign(abs(cs) ** (2 / e), cs) * ext
            w = hw * (0.86 + 0.14 * (1 - cs) * 0.5)          # narrower at the front strap
            b = math.copysign(abs(sn) ** (2 / e), sn) * w
            ring.append(tuple(c + GF * (a * k) + Vector((b * k, 0.0, 0.0))))
        rings.append(ring)
    return loft("grip", rings)


# ---------------------------------------------------------------- the charging lever (the "bolt")
def lever_part(hi):
    y, z = P_LEVER[1], P_LEVER[2]
    arm = box("lever_arm", 0.0165, 0.0240, y - 0.0036, y + 0.0036, z - 0.014, z + 0.014)
    bev(arm, 0.0010, 2 if hi else 1)
    kn = lathe_x("lever_knob", [(0.0228, 0.0050), (0.0245, 0.0066), (0.0262, 0.0072), (0.0345, 0.0072), (0.0362, 0.0066),
                                (0.0376, 0.0052), (0.0383, 0.0030), (0.0385, 0.0008)], 32 if hi else 14, y, z)
    if hi:          # grip grooves round the knob
        cut(kn, [ring_x("kg", y, z, 0.0069, 0.0090, x - 0.0005, x + 0.0005, 32) for x in (0.0285, 0.0305, 0.0325)])
    return join([arm, kn], "lever")


# ---------------------------------------------------------------- the stock: hinge, skeleton frame, riser, butt
def stock_parts(hi):
    nb = 20 if hi else 12
    out = []
    hb = resample(rrect(0.0165, 0.0165, 0.0220, -0.0540, 0.0045, 0.0060, 2, 4, 3), nb + 8)
    hinge = loft("hinge_block", [at_z(scaled(hb, 0.96, -0.016), 0.112), at_z(hb, 0.1135), at_z(hb, 0.1385), at_z(scaled(hb, 0.96, -0.016), 0.140)])
    out.append(hinge)
    for y0, y1 in ((-0.050, -0.026), (-0.0245, -0.0005), (0.0010, 0.020)):       # the hinge knuckles on the right
        out.append(cyl_y("knuckle", 0.0165, 0.1300, 0.0062, y0, y1, 20 if hi else 10))
    out.append(cyl_y("hinge_pin", 0.0165, 0.1300, 0.0030, -0.0515, 0.0215, 10))
    # top bar (it carries the riser), lower strut, the brace between them, round-edged bars
    def bar(name, z0, y0, z1, y1, hw0, hw1, h, r):
        zs = stations(z0, z1, 0.02 if hi else 0.2)
        rings = []
        for z in zs:
            t = (z - z0) / (z1 - z0)
            yc = y0 + (y1 - y0) * t
            hw = hw0 + (hw1 - hw0) * t
            rings.append(at_z(resample(rrect(hw, hw, yc + h / 2, yc - h / 2, r, r, 2, 3, 2), nb), z))
        return loft(name, rings)
    out.append(bar("top_bar", 0.136, 0.0090, 0.290, 0.0090, 0.0105, 0.0118, 0.0200, 0.0055))
    out.append(bar("strut", 0.136, -0.0440, 0.290, -0.0760, 0.0095, 0.0110, 0.0140, 0.0050))
    br = sweep_open("brace", [(0.205, -0.0640), (0.232, -0.030), (0.252, 0.0010)], 0.0085, 0.0045, nb, 3.0)
    out.append(br)
    # the butt frame, lightened by a window through it, and its pad mount
    bs = resample(rrect(0.0185, 0.0185, 0.0360, -0.0900, 0.0080, 0.0100, 2, 4, 3), nb + 12)
    butt = loft("butt", [at_z(scaled(bs, 0.97, -0.027), 0.2810), at_z(bs, 0.2825), at_z(bs, 0.3060)])
    cut(butt, [prism("butt_win", fillet([(0.2875, -0.0650), (0.3005, -0.0650), (0.3005, 0.0110), (0.2875, 0.0110)], 0.004, 3 if hi else 2),
                     -0.05, 0.05)])
    if hi:
        bev(butt, 0.0006, 2, angle=40)
    out.append(butt)
    # riser lock knob on the left, a QD sling cup on the strut
    out.append(cyl_x("riser_knob", 0.0090, 0.2260, 0.0080, -0.0205, -0.0118, 24 if hi else 12))
    out.append(ring_x("qd_cup", -0.0675, 0.255, 0.0035, 0.0070, -0.0150, -0.0105, 16 if hi else 10))
    return out


def riser_part(hi):
    nb = 28 if hi else 16
    sec = resample(rrect(0.0140, 0.0180, 0.0440, 0.0270, 0.0090, 0.0030, 2, 4, 3), nb)
    zs = [0.168, 0.1695, 0.172] + stations(0.176, 0.276, 0.02 if hi else 0.1) + [0.278, 0.2805, 0.282]
    rings = []
    for z in zs:
        e = min(z - 0.168, 0.282 - z)
        k = 1.0 - max(0.0, 0.004 - e) / 0.004 * 0.12
        rings.append(at_z(scaled(sec, k, 0.0355), z))
    return loft("riser", rings)


def pad_part(hi):
    nb = 32 if hi else 20
    sec = resample(rrect(0.0205, 0.0205, 0.0380, -0.0920, 0.0100, 0.0120, 2, 5, 3), nb)
    rings = [at_z(sec, 0.3055), at_z(sec, 0.318), at_z(scaled(sec, 0.985, -0.027), 0.3205), at_z(scaled(sec, 0.95, -0.027), 0.322)]
    return loft("pad", rings)


# ---------------------------------------------------------------- cables from the cradle to the rear collar
def cable_parts(hi):
    cab, fer = [], []
    for sx in (-1, 1):
        pts = [(sx * 0.0205, -0.0500, -0.1130), (sx * 0.0230, -0.0505, -0.1240), (sx * 0.0295, -0.0420, -0.1400),
               (sx * 0.0295, -0.0270, -0.1520), (sx * 0.0265, -0.0185, -0.1600)]
        c, S = tube3("cable", pts, 0.0042, 12 if hi else 8, 8 if hi else 4)
        cab.append(c)
        for a, b in ((S[0], S[2]), (S[-1], S[-3])):       # crimped ferrules at both ends
            d = (b - a).normalized()
            f, _ = tube3("ferrule", [tuple(a - d * 0.001), tuple(a + d * 0.003), tuple(a + d * 0.007)], 0.0054, 12 if hi else 8, 2)
            fer.append(f)
    return cab, fer


def vent_glow_parts(hi):
    out = []
    for sx in (-1, 1):
        for zc, yc in VENTS:
            xa, xb = sx * (PK_FLOOR - 0.0040), sx * (PK_FLOOR - 0.0012)     # 1.2 mm below the pocket floor
            out.append(prism("vent_glow", stadium(zc - 0.0078, zc + 0.0078, yc - 0.0038, yc + 0.0038, 3 if hi else 2),
                             min(xa, xb), max(xa, xb)))
    return out


def sightlens_part(hi):
    return cyl_z("sight_lens", 0.0, SY, 0.0127, -0.0690, -0.0682, 24 if hi else 16)


# ---------------------------------------------------------------- materials
def paint(o, rgb):
    me = o.data
    a = me.color_attributes.get("col") or me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
    for d in a.data:
        d.color = (*rgb, 1.0)
    return o


def J(name, groups):
    objs = []
    for os_, c in groups:
        for o in os_:
            paint(o, c)
            objs.append(o)
    return join(objs, name) if len(objs) > 1 else objs[0]


ANOD = (0.040, 0.043, 0.048)       # hard-anodized aluminium, dark grey
OXIDE = (0.016, 0.016, 0.018)      # black-oxide screws
POLY = (0.030, 0.030, 0.032)
RUBBER = (0.020, 0.020, 0.021)
CABLE = (0.024, 0.026, 0.030)
COPPER = (0.50, 0.21, 0.08)
STEEL = (0.32, 0.32, 0.34)
BRIGHT = (0.46, 0.46, 0.48)
CAP = (0.060, 0.066, 0.080)        # the cell's anodized caps, a blue-grey
WARN = (0.62, 0.40, 0.02)          # the cell's warning band


def m_vc(o, name, var=0.18, wear=0.6, wear_col=(0.30, 0.30, 0.31), grain=600.0):
    g = mats._G(o, name)
    at = g.nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    c = at.outputs["Color"]
    k = g.ramp(g.noise(grain, 3, 0.5), tuple([1 - var] * 3), (1, 1, 1))
    c = g.mix(c, k, 1.0, "MULTIPLY")
    blot = g.ramp(g.noise(30.0, 4, 0.6), (0.82, 0.82, 0.82), (1, 1, 1), 0.4, 0.8)
    c = g.mix(c, blot, 1.0, "MULTIPLY")
    w = g.math("MULTIPLY", g.edges(0.52, 0.60), wear)
    c = g.mix(c, wear_col, w)
    return g.out(c, 0.5, 0.3)


def m_bump(o, kind):
    """The detailed copy's surface relief, baked into the normal map."""
    mat = bpy.data.materials.new("bump_" + kind)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if kind == "stipple":           # moulded stipple on the polymer
        tc = nt.nodes.new("ShaderNodeTexCoord")
        v = nt.nodes.new("ShaderNodeTexVoronoi")
        v.inputs["Scale"].default_value = 1400.0
        nt.links.new(tc.outputs["Object"], v.inputs["Vector"])
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Distance"].default_value = 0.00025
        nt.links.new(v.outputs["Distance"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


# ---------------------------------------------------------------- assembly
GLOW = ("helios_vents", "helios_coilglow", "helios_lens", "helios_sightlens", "helios_cellwin")
PIVOTS = {"helios_cell": P_CELL, "helios_cellwin": P_CELL, "helios_latch": P_LATCH, "helios_lever": P_LEVER,
          "helios_trigger": P_TRIG}


def build(hi):
    hg_screws, hg_steel = hg_hardware(hi)
    body = J("helios_body", [(receiver_parts(hi) + rail_parts(hi) + sight_parts(hi) + collars(hi) + cradle_parts(hi)
                              + lower_parts(hi) + stock_parts(hi), ANOD), (screws(hi) + hg_screws, OXIDE)])
    cab, fer = cable_parts(hi)
    steel = J("helios_steel", [(steel_parts(hi) + fer + hg_steel + detent_parts(hi), STEEL), (serial_plate(hi), BRIGHT)])
    copper = J("helios_copper", [(coil_parts(hi), COPPER)])
    poly = J("helios_poly", [([handguard(hi), grip_part(hi), riser_part(hi)], POLY), ([pad_part(hi)], RUBBER), (cab, CABLE)])
    shell, bands, tb, blades = cell_parts(hi)
    cell = J("helios_cell", [(shell, POLY), (bands, BRIGHT), (tb, OXIDE), (blades, COPPER)])
    out = {"helios_body": body, "helios_steel": steel, "helios_copper": copper, "helios_poly": poly, "helios_cell": cell,
           "helios_latch": J("helios_latch", [([latch_part(hi)], ANOD)]),
           "helios_lever": J("helios_lever", [([lever_part(hi)], STEEL)]),
           "helios_trigger": J("helios_trigger", [([trigger_part(hi)], STEEL)]),
           "helios_cellwin": J("helios_cellwin", [([cellwin_part(hi)], (0.1, 0.3, 1.0))]),
           "helios_vents": J("helios_vents", [(vent_glow_parts(hi), (0.1, 0.3, 1.0))]),
           "helios_coilglow": J("helios_coilglow", [(coilglow_parts(hi), (0.1, 0.3, 1.0))]),
           "helios_lens": J("helios_lens", [([lens_part(hi)], (0.1, 0.3, 1.0))]),
           "helios_sightlens": J("helios_sightlens", [([sightlens_part(hi)], (0.1, 0.3, 1.0))])}
    for n, o in out.items():
        o.name = n
        if n in PIVOTS:
            pivot(o, PIVOTS[n])
        o.data.transform(TO_BL)
        o.location = TO_BL @ Vector(o.location)
        o.data.name = n
        if n in GLOW:
            bl.material(o, "glow_" + n, (0.1, 0.3, 1.0))
        elif hi:
            m_bump(o, "stipple" if n == "helios_poly" else "none")
        elif n == "helios_poly":
            m_vc(o, "poly", 0.25, 0.35, (0.10, 0.10, 0.105), 900.0)
        elif n == "helios_copper":
            m_vc(o, "copper", 0.25, 0.5, (0.75, 0.42, 0.22), 300.0)
        elif n in ("helios_steel", "helios_lever", "helios_trigger"):
            m_vc(o, "steel_" + n, 0.15, 0.4, (0.55, 0.55, 0.57), 900.0)
        elif n == "helios_cell":
            m_vc(o, "cell", 0.2, 0.4, (0.16, 0.16, 0.17))
        else:
            m_vc(o, "anod_" + n, 0.16, 0.55, (0.30, 0.30, 0.31))
    return out


# ---------------------------------------------------------------- bake and export (kit.run, with a tight cage)
SIZES = {"helios_body": 2048, "helios_poly": 1024, "helios_steel": 1024, "helios_copper": 512, "helios_cell": 512,
         "helios_latch": 128, "helios_lever": 128, "helios_trigger": 128}


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def sharp_ngons(o, min_verts=5):
    """Mark the rim of every flat n-gon (caps, the latch's and lever's sides, boolean floors) sharp,
    on both copies: smoothed into a neighbouring fillet, its rim normals tilt, and its fan triangles
    interpolate them across the whole face (diagonal streaks in the baked normals and AO)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for f in bm.faces:
        if len(f.verts) >= min_verts:
            n = f.normal
            if all(abs((v.co - f.verts[0].co).dot(n)) < 2e-5 for v in f.verts):       # (planar)
                for e in f.edges:
                    e.smooth = False
    bm.to_mesh(o.data)
    bm.free()


def tri_beauty(o):
    """Triangulate the game mesh before baking, n-gons and quads by the beauty rule: the boolean
    floors (pockets with vents in them) otherwise fan out into long slivers that the AO bake
    streaks along."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


def run(preview=None, ao=0.55):
    bl.reset()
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
        # face-area weighted normals on the detailed copy (hard-surface shading): its big flat faces
        # stay flat and the small fillets and bevels beside them take the bend, so the baked normals
        # carry flat faces (the game copy's own smoothing is compensated by its normal map)
        wn = o.modifiers.new("wnormal", "WEIGHTED_NORMAL")
        wn.mode = "FACE_AREA"
        wn.weight = 50
        wn.keep_sharp = True
    for o in lo.values():
        tri_beauty(o)
    tmp = os.environ.get("BL_TMP", "/tmp/helios_build")
    os.makedirs(tmp, exist_ok=True)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        if n in GLOW:
            continue
        size = SIZES.get(n, 256)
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
    bl.export(list(lo.values()), "helios")
    if preview:
        os.makedirs(preview, exist_ok=True)
        bl.preview(os.path.join(preview, "helios_side.png"), list(lo.values()), size=(1600, 700), side=True)
        bl.preview(os.path.join(preview, "helios_34.png"), list(lo.values()), size=(1600, 900), side=False)
    return lo


def shapes(out):
    """The game copy's shapes only, in flat colours, from the side, top, front, rear and three-quarter."""
    bl.reset()
    lo = build(bl.arg("--hi") is not None)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    cols = {"helios_poly": (0.10, 0.10, 0.11), "helios_copper": (0.75, 0.35, 0.15), "helios_steel": (0.6, 0.6, 0.62),
            "helios_cell": (0.2, 0.22, 0.26), "helios_lever": (0.6, 0.6, 0.62), "helios_trigger": (0.6, 0.6, 0.62),
            "helios_latch": (0.5, 0.3, 0.3)}
    for n, o in lo.items():
        o.color = (*cols.get(n, (0.1, 0.4, 1.0) if n in GLOW else (0.28, 0.29, 0.31)), 1.0)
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
    c0 = (0, 0.067, -0.02)
    views = {"side": ((1, 0, 0), (0, 0, 1), 0.84, (1600, 560), c0), "top": ((0, 0, 1), (-1, 0, 0), 0.84, (1600, 300), c0),
             "front": ((0, 1, 0), (0, 0, 1), 0.22, (800, 800), (0, 0, -0.03)), "rear": ((0, -1, 0), (0, 0, 1), 0.22, (800, 800), (0, 0, -0.03)),
             "q": ((0.8, -0.55, 0.45), (0, 0, 1), 0.84, (1600, 900), c0),
             "qf": ((0.7, 0.5, 0.45), (0, 0, 1), 0.36, (1600, 1000), (0, 0.30, -0.01)),
             "qb": ((0.6, -0.6, 0.35), (0, 0, 1), 0.36, (1600, 1000), (0, -0.10, -0.03)),
             "ql": ((-0.75, 0.35, 0.5), (0, 0, 1), 0.36, (1600, 1000), (0, 0.05, -0.03)),
             "bot": ((0, 0, -1), (-1, 0, 0), 0.84, (1600, 300), c0),
             "qr": ((0.75, 0.30, 0.25), (0, 0, 1), 0.30, (1600, 1000), (0, 0.05, -0.02)),
             "qrl": ((0.6, -0.5, -0.45), (0, 0, 1), 0.30, (1600, 1000), (0, 0.05, -0.04))}
    only = os.environ.get("VIEWS", "")
    for v, vw in views.items():
        if only and v not in only.split(","):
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
        sc.render.filepath = os.path.join(out, "shape_%s.png" % v)
        bpy.ops.render.render(write_still=True)
    print("shapes ->", out)


def main():
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    else:
        run(preview=bl.arg("--preview"))


if __name__ == "__main__":
    main()
