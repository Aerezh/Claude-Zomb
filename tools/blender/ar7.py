"""
The AR-7 RIFLE (DEFS index 1, model "rifle"), modelled in Blender: a fictional
wood-stocked, select-fire, 30-round service rifle built on the real M14 / M1A
pattern, with real cross-sections instead of a side outline pushed out flat.

  The real guns it is grounded in
    - US Rifle 7.62 mm M14 and its civilian M1A (Springfield Armory), primary:
      the architecture and every control. A milled receiver with a round ring,
      an open top showing the bolt, a bridge and a heel; the operating-rod
      handle on the right, riding back with the bolt; the bolt lock on the left
      of the receiver; the selector on the right rear (the stock is notched for
      it); the magazine hooked in at its front and rocked back onto the latch,
      a paddle just ahead of the trigger guard; the long M14 trigger guard;
      the aperture rear sight on the heel between two protective ears, with
      the elevation knob on the left and the windage knob on the right; a
      one-piece walnut stock whose fore-end is the lower half of the handguard,
      the wooden upper handguard over the barrel with oval vents, held by a
      band at each end; the op rod running in a channel along the stock's
      right edge; the steel buttplate with its trap door, sling swivels under
      the front band and the butt.
    - M14E2 / M14A1: the separate wooden pistol grip under a straight-line
      stock and the vented upper handguard.
    - M1A Scout Squad (18 in barrel, 40.3 in = 1024 mm overall): the overall
      proportions at this length, the short scout rail on the rear of the
      handguard just ahead of the receiver, the front sight on the gas block.
    - Ruger AC-556 / Mini-14 GB (the real select-fire 5.56 mm M14-pattern
      service rifle): the intermediate-cartridge scale of the action, its
      30-round curved steel magazine rocked in front first, the slotted flash
      hider. FN FAL and the wooden Galil for the hooded front sight post and
      the finger-grooved wooden grip.
  References looked at (for looking only, nothing shipped; no photo is used for colour):
  Wikimedia Commons File:M14_rifle_-_USA_-_7,62x51mm_-_Armémuseum.jpg (both sides of an M14,
  used for scale: the op-rod handle's lug, the op rod's height, the D trigger guard, the
  safety at the guard's front); YouTube frames
  (i.ytimg.com hq1/hq2/hq3/maxres) of M1A / M14 reviews and field strips
  (yuEjt3uoSXc, ktDFfi_Revg, srSYmJI4yKk, rzUSjwJj7Bc, 1wNyLoUMJBc,
  IDdVokebEIE, U8O1hVrIz1Y, 6tx6vCJbdho), the M14E2 (aqTVjFxVYJE, 72GX_er7a70,
  npj-suL2CdU), the M1A Scout Squad (94mXwcYw-eo, URAkYVZhYDI) and stocks seen
  from above (lZPmlli3Vho); spec sheets (M14: 44.1-44.3 in long, 22 in barrel,
  receiver about 1 7/32 in = 31 mm wide; M14 20-round magazine 6.2 x 3.0-3.25 x
  1.0 in; M14-pattern flash hiders about 3 in long, 0.875-1.245 in across).
  No photo is used for colour: every surface is a procedural material
  (parkerized steel, oiled walnut, blued bolt, brass), baked with ambient
  occlusion and the detailed copy's normals (checkering, knurling, grooves).

  Key dimensions modelled (mm; the game frame: bore 8 mm up, muzzle at
  z -630, buttplate at z +370; scaled to the 5.56 mm action like the AC-556):
    overall length 1000; barrel 15.2 at the muzzle, 17 at the gas block,
    19-21 under the handguard; flash hider 22 across x 72 long, five slots,
    the bottom closed; gas block 23.6 across round the barrel over an 18 mm
    gas cylinder, its front sight post (1.8 wide) in a round hood (17.6 across)
    on top; front band 12 long; upper handguard 30.4 wide at its base, 23.6 on
    top, 22 tall, hollow over the barrel, four 17 x 5 oval vents a side; the
    stock fore-end 37 wide at the front band, 42 at the receiver, rounded U
    belly 34-43 below the bore; the stock 44 wide round the receiver, 34 at
    the wrist, 43 at the butt, the butt 118 tall at the buttplate; receiver
    27 wide (the M14's 31 scaled to the 5.56 action), ring 27 across, the open
    top 17 wide, 200 long from the ring's face to the heel; bolt 16.4 across;
    rear sight ears 3.6 thick, 13 apart, aperture 2.2 across 42 above the bore;
    pistol grip 30 wide, 46 deep, raked 15 deg, three finger grooves; trigger
    housing 21 wide, the guard's bow a 9.2 x 4.8 pressed strip bent in a rounded D (opening
    about 40 long, 30 deep), narrowing to 6.8 at its rear latch tail; the safety blade 4 thick,
    6 across, 18 tall at the front of the guard; the op rod 6 wide x 9 tall ahead of the handle,
    5.5 x 6.5 from 120 mm forward (it runs under the handguard's lower right edge); the op-rod
    handle one flat-sided lug 47 long, 10 thick, its top 24 above the bore (16 over the rod),
    the thumb lip at its rear 6 long and flared to 30 out from the bore; the receiver's heel and
    bridge rounded on top (r 4.5), stepped in 0.8 at the op-rod rail line and tapering in 1 mm
    more to the top, the rail ledge 2 proud on the right, a 9.2 mm scope-mount boss on the left;
    the front post's tip level with the rear aperture's centre (50 above the bore line's
    origin); magazine 22.5 wide, 62 deep, 176 along its front edge
    (curved on an 800 mm radius), floor plate 25 x 66.5; scout rail 21.2 wide
    (Picatinny), 118 long, 11 slots.

  Parts (each its own object, origin at its real pivot; Godot frame):
    ar7_body      parkerized steel: receiver, barrel, gas block and front
                  sight, flash hider, bands, rail, rear sight, trigger guard
                  and housing, buttplate, swivels (fixed: it is the gun's frame).
    ar7_wood      walnut: stock, upper handguard, pistol grip.
    ar7_mag       the magazine; origin at its front catch lug (0, -0.0015,
                  -0.1285): it hooks in there and rocks back about the x axis.
    ar7_round     the top two rounds in the magazine's lips (same origin).
    ar7_bolt      the bolt with the operating rod and its handle (they ride
                  back together; the bolt face shows in the open top of the
                  receiver, there is no dust cover on this pattern); origin at
                  the handle's thumb lip (0.0226, 0.0134, -0.0775); slides +z, up to 0.07 m.
    ar7_selector  pivot (0.0136, 0.007, 0.012), turns about x (0 auto, +0.55 semi).
    ar7_boltlock  pivot (-0.015, 0.004, -0.026), turns about x (+0.35 raises its tail: held open).
    ar7_magcatch  pivot (0, -0.040, -0.042), turns about x (+0.28: bottom forward,
                  the magazine released).
    ar7_trigger   pivot (0, -0.0365, 0.003), turns about x (-0.22: blade back).
    ar7_safety    pivot (0, -0.044, -0.028), turns about x (0 fire, as modelled: forward
                  against the guard's front; -0.25 safe: pushed back into the guard).

    python3 tools/blender/ar7.py [--preview out_dir]     # build, bake, export assets/models/ar7.glb
    python3 tools/blender/ar7.py --shapes out_dir        # just the shapes: quick orthographic views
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
BY = 0.008                 # the bore's height
TO_BL = Matrix.Rotation(math.pi / 2, 4, "X")      # Godot (x, y, z) -> Blender (x, -z, y)

# pivots (Godot space)
P_MAG = (0.0, -0.0015, -0.1285)
P_BOLT = (0.0226, 0.0134, -0.0775)        # the op-rod handle's thumb lip
P_SEL = (0.0136, 0.0070, 0.012)
P_LOCK = (-0.0150, 0.0040, -0.026)
P_CATCH = (0.0, -0.0400, -0.042)
P_TRIG = (0.0, -0.0365, 0.003)
P_SAFE = (0.0, -0.0440, -0.0280)


# ---------------------------------------------------------------- meshes, in Godot space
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
    return bl.bevel(o, w, seg, angle)


# ---------------------------------------------------------------- the stock's shape (Godot z -> section)
ST_TOP = curve([(-0.413, 0.0045), (-0.172, 0.0045), (-0.158, 0.0025), (0.024, 0.0025), (0.046, 0.0120),
                (0.068, 0.0180), (0.110, 0.0195), (0.364, 0.0135)])
ST_BOT = curve([(-0.413, -0.0300), (-0.300, -0.0342), (-0.170, -0.0382), (-0.140, -0.0412), (0.040, -0.0420),
                (0.090, -0.0402), (0.2273, -0.0712), (0.364, -0.1080)])
ST_HW = curve([(-0.413, 0.0184), (-0.172, 0.0208), (-0.150, 0.0220), (0.024, 0.0220), (0.058, 0.0182),
               (0.090, 0.0170), (0.200, 0.0196), (0.364, 0.0214)])
ST_KT = curve([(-0.413, 1.0), (0.026, 1.0), (0.070, 0.90), (0.364, 0.86)])            # top width / max
ST_KB = curve([(-0.413, 0.80), (-0.172, 0.84), (0.030, 0.86), (0.080, 0.92), (0.364, 0.95)])   # bottom width / max
ST_RT = curve([(-0.413, 0.0035), (0.026, 0.0035), (0.058, 0.0110), (0.100, 0.0150), (0.364, 0.0170)])
ST_RB = curve([(-0.413, 0.0140), (-0.172, 0.0120), (0.030, 0.0090), (0.080, 0.0120), (0.364, 0.0135)])
ST_BOW = curve([(-0.413, 0.0006), (0.030, 0.0004), (0.080, 0.0010), (0.364, 0.0016)])     # the sides' convexity


def stock_sec(z, nf, nc, ns):
    hw = ST_HW(z)
    return rrect(hw * ST_KT(z), hw * ST_KB(z), ST_TOP(z), ST_BOT(z), ST_RT(z), ST_RB(z), nf, nc, ns, bow=ST_BOW(z))


def hg_top(z):
    """The upper handguard's top: flattened under the scout rail."""
    return 0.0272 - 0.0020 * smoothstep(-0.306, -0.298, z)


def hg_sec(z, nf, nc, ns):
    return rrect(0.0118, 0.0152, hg_top(z), 0.0050, 0.0092, 0.0012, nf, nc, ns)


# ---------------------------------------------------------------- the parts
def barrel_parts(hi):
    n = 36 if hi else 16
    parts = []
    # barrel: breech in the receiver ring, stepped at the gas block, a crowned muzzle under the flash hider
    parts.append(lathe("barrel", [(-0.1265, 0.0098), (-0.170, 0.0105), (-0.205, 0.0096), (-0.300, 0.0091), (-0.420, 0.0085),
                                  (-0.4562, 0.0085), (-0.4572, 0.0079), (-0.5555, 0.0076), (-0.5563, 0.0068), (-0.5745, 0.0068),
                                  (-0.5752, 0.0060), (-0.5752, 0.0031), (-0.5400, 0.0029), (-0.5200, 0.0029)], n))
    # flash hider: a tube with a peel washer behind, a chamfered front, five slots with the bottom closed
    fh = lathe("flash_hider", [(-0.5575, 0.0071), (-0.5575, 0.0104), (-0.5583, 0.0108), (-0.5650, 0.0108), (-0.5657, 0.0103),
                               (-0.5668, 0.0103), (-0.5678, 0.0110), (-0.6272, 0.0110), (-0.6300, 0.0100), (-0.6300, 0.0074),
                               (-0.6288, 0.0066), (-0.5762, 0.0066), (-0.5762, 0.0071)], n, closed=True)
    slots = []
    for k in range(5):
        s = box("slot", -0.0016, 0.0016, BY + 0.0048, BY + 0.0140, -0.6218, -0.5805)
        rot_z(s, math.radians(72 * k))
        slots.append(s)
        if hi:          # round the slot ends
            for zz in (-0.6218, -0.5805):
                c = cyl_y("slot_end", 0.0, zz, 0.0016, BY + 0.0048, BY + 0.0140, 12)
                rot_z(c, math.radians(72 * k))
                slots.append(c)
    cut(fh, slots)
    if hi:
        bev(fh, 0.0004, 2)
    parts.append(fh)
    # gas block round the barrel over the gas cylinder; front sight post in a round hood on top
    gy = BY - 0.0190
    sec = hull_loop(circ(0.0, BY, 0.0118, 48) + circ(0.0, gy, 0.0096, 48), 40 if hi else 22)
    sec_in = offset(sec, -0.0009)
    gb = loft("gas_block", [at_z(sec_in, -0.4245), at_z(sec, -0.4255), at_z(sec, -0.4545), at_z(sec_in, -0.4555)])
    parts.append(gb)
    parts.append(lathe("gas_cyl", [(-0.4000, 0.0082), (-0.4570, 0.0082), (-0.4570, 0.0089), (-0.4650, 0.0089), (-0.4662, 0.0080),
                                   (-0.4662, 0.0030)], n, 0.0, gy))
    plug_slot = box("plug_slot", -0.0060, 0.0060, gy - 0.0007, gy + 0.0007, -0.4675, -0.4650)
    cut(parts[-1], [plug_slot])
    fs = prism("fs_base", fillet([(-0.4490, 0.0168), (-0.4310, 0.0168), (-0.4335, 0.0390), (-0.4465, 0.0390)], [0, 0, 0.0015, 0.0015], 2), -0.0052, 0.0052)
    bev(fs, 0.0006, 2 if hi else 1)
    parts.append(fs)
    parts.append(lathe("fs_hood", [(-0.4345, 0.0071), (-0.4345, 0.0089), (-0.4455, 0.0089), (-0.4455, 0.0071)], n, 0.0, 0.0445, closed=True))
    parts.append(prism("fs_post", [(-0.4418, 0.0375), (-0.4382, 0.0375), (-0.4392, 0.0500), (-0.4408, 0.0500)], -0.0009, 0.0009))   # tip on the aperture's line (y 0.050)
    return parts


def band(name, z0, z1, hi, swivel=False):
    """A steel band hugging the upper handguard and the fore-end, chamfered both ends."""
    zc = 0.5 * (z0 + z1)
    pts = stock_sec(zc, 3, 6, 4) + hg_sec(zc, 3, 6, 4)
    sec = hull_loop(pts, 44 if hi else 26)
    so, si = offset(sec, 0.0013), offset(sec, 0.0006)
    o = loft(name, [at_z(si, z0), at_z(so, z0 + 0.0009), at_z(so, z1 - 0.0009), at_z(si, z1)])
    parts = [o]
    if swivel:
        yb = min(p[1] for p in so)
        parts += swivel_parts(yb, zc, hi)
    if hi:      # the band's screw on the left
        parts.append(cyl_x("band_screw", BY - 0.012, zc, 0.0022, -0.0245, -0.0215, 16))
    return parts


def swivel_parts(yb, zc, hi):
    """A sling swivel: a stud and a loop hanging in the gun's plane."""
    out = [prism("swivel_stud", fillet([(zc - 0.0055, yb + 0.002), (zc + 0.0055, yb + 0.002), (zc + 0.0040, yb - 0.0040),
                                        (zc - 0.0040, yb - 0.0040)], 0.001, 2), -0.0035, 0.0035)]
    R, r = 0.0072, 0.0015
    n1, n2 = (24, 10) if hi else (12, 6)
    cy = yb - 0.0040 - R + 0.0010
    rings = []
    for i in range(n1):
        a = math.tau * i / n1
        c = Vector((0.0, cy + R * math.cos(a), zc + R * math.sin(a)))
        radial = Vector((0.0, math.cos(a), math.sin(a)))
        ring = []
        for j in range(n2):
            b = math.tau * j / n2
            p = c + radial * (r * math.cos(b)) + Vector((r * math.sin(b), 0, 0))
            ring.append(tuple(p))
        rings.append(ring)
    out.append(loft("swivel_loop", rings, closed=True))
    out.append(cyl_x("swivel_pin", yb - 0.0026, zc, 0.0012, -0.0045, 0.0045, 10))
    return out


RW = 0.0135          # the receiver's half-width below the rails


def recv_sec(top, nc):
    """The milled receiver behind its ring (the bridge and the heel), in section: a flat bottom, the
    sides straight up to a small step at y 0.0165 (the line of the op-rod rail), stepped in 0.8 mm,
    tapering in another 1 mm toward the top, and the top shoulders rounded (r 4.5 mm). From the top
    centre toward +x; the point count does not depend on `top`."""
    r = max(0.0008, min(0.0045, top - 0.0177))
    xs, xt = RW - 0.0008, RW - 0.0018
    right = [(0.0, top), ((xt - r) * 0.5, top)]
    for i in range(nc + 1):
        a = math.pi / 2 * (1 - i / nc)
        right.append((xt - r + r * math.cos(a), top - r + r * math.sin(a)))
    right += [(xs, 0.0175), (RW, 0.0165), (RW, -0.0068), (RW - 0.0012, -0.0080), ((RW - 0.0012) * 0.5, -0.0080)]
    return right + [(0.0, -0.0080)] + [(-x, y) for x, y in reversed(right[1:])]


# the top of the bridge (22.5) and the heel (24), the heel's rear sloped down to the stock
RCV_TOP = curve([(-0.0365, 0.0225), (-0.0131, 0.0225), (-0.0121, 0.0240), (0.0285, 0.0240), (0.0330, 0.0215), (0.0360, 0.0186)])


def receiver_parts(hi):
    W = RW
    n = 40 if hi else 20
    ring = lathe("rcv_ring", [(-0.1650, 0.0118), (-0.1638, W), (-0.1260, W), (-0.1260, 0.0110)], n)
    lower = box("rcv_lower", -W, W, -0.0080, 0.0175, -0.1450, -0.0360)
    front_low = box("rcv_low_front", -W, W, -0.0080, BY, -0.1650, -0.1440)
    # the bridge and the heel, lofted in section: rounded shoulders, the sides stepped and tapering in
    nc = 6 if hi else 3
    zs = [-0.0366, -0.0362] + stations(-0.0355, -0.0140, 0.010) + [-0.0133, -0.0128, -0.0124, -0.0119] + \
        stations(-0.0110, 0.0270, 0.012) + [0.0285, 0.0300, 0.0315, 0.0330, 0.0345, 0.0360]
    heel = loft("rcv_heel", [at_z(recv_sec(RCV_TOP(z), nc), z) for z in zs])
    rec = ring
    for p in (lower, front_low, heel):
        bl.union(rec, p)
    cuts = [cyl_z("bolt_way", 0.0, BY, 0.0087, -0.1270, 0.0220, n),
            box("top_open", -0.0086, 0.0086, BY, 0.030, -0.1268, -0.0360),
            box("mag_well", -0.0117, 0.0117, -0.020, BY - 0.0030, -0.1285, -0.0635),
            box("oprod_way", 0.0116, 0.020, -0.0013, 0.0093, -0.170, -0.0180)]
    # chamfered top edges of the rails either side of the opening
    for sx in (-1, 1):
        c = 0.0021
        cuts.append(zprism("ch_rail", [(sx * W, 0.0175 + c), (sx * (W + c), 0.0175), (sx * W, 0.0175 - c), (sx * (W - c), 0.0175)], -0.150, -0.0355))
    cut(rec, cuts)
    if hi:
        bev(rec, 0.0009, 3)
    else:
        bev(rec, 0.0007, 1)
    parts = [rec]
    # the op-rod guide rail: a ledge along the right of the receiver that the rod's hump rides on
    ledge = box("oprod_rail", W - 0.0004, 0.0155, 0.0100, 0.0150, -0.1275, -0.0400)
    bev(ledge, 0.0006, 2 if hi else 1)
    parts.append(ledge)
    # the scope-mount boss on the left of the heel: a round pad, its threaded hole and the key slot
    boss = cyl_x("mount_boss", 0.0085, -0.0100, 0.0046, -W - 0.0013, -W + 0.0006, 32 if hi else 14)
    cut(boss, [cyl_x("mount_hole", 0.0085, -0.0100, 0.0017, -W - 0.003, -W + 0.001, 16 if hi else 8),
               box("mount_slot", -W - 0.003, -W - 0.0007, 0.0085 - 0.0007, 0.0085 + 0.0007, -0.0150, -0.0050)])
    bev(boss, 0.0004, 2 if hi else 1)
    parts.append(boss)
    # stripper-clip guide on the bridge, its slot across
    g = box("clip_guide", -0.0062, 0.0062, 0.0220, 0.0272, -0.0335, -0.0165)
    cut(g, [box("clip_slot", -0.007, 0.007, 0.0248, 0.030, -0.0262, -0.0240)])
    bev(g, 0.0005, 2 if hi else 1)
    parts.append(g)
    # rear sight on the heel: base, two protective ears, the aperture slide, the two knobs
    base = box("rs_base", -0.0105, 0.0105, 0.0215, 0.0292, -0.0040, 0.0270)
    bev(base, 0.0006, 2 if hi else 1)
    parts.append(base)
    ear = fillet([(0.0010, 0.0235), (0.0245, 0.0235), (0.0245, 0.0520), (0.0195, 0.0585), (0.0120, 0.0592), (0.0045, 0.0505)],
                 [0, 0, 0.002, 0.003, 0.003, 0.002], 3 if hi else 2)
    for x0, x1 in ((0.0062, 0.0098), (-0.0098, -0.0062)):
        e = prism("rs_ear", ear, x0, x1)
        bev(e, 0.0005, 2 if hi else 1)
        parts.append(e)
    ap = prism("rs_slide", fillet([(0.0126, 0.0282), (0.0152, 0.0282), (0.0152, 0.0548), (0.0126, 0.0548)], 0.0006, 1), -0.0043, 0.0043)
    disc = cyl_z("rs_eye", 0.0, 0.0500, 0.0036, 0.0150, 0.0160, n)
    bl.union(ap, disc)
    cut(ap, [cyl_z("rs_hole", 0.0, 0.0500, 0.0011, 0.0100, 0.0200, 16)])
    parts.append(ap)
    kn = []
    for x0, x1, r in ((-0.0172, -0.0106, 0.0082), (0.0106, 0.0158, 0.0058)):
        k = cyl_x("rs_knob", 0.0315, 0.0115, r, x0, x1, 48 if hi else 20)
        if hi:          # knurled rims
            ks = []
            for i in range(36):
                a = math.tau * i / 36
                c = box("knurl", x0 - 0.001, x1 + 0.001, -0.0004, 0.0004, -0.0007, 0.0007)
                c.data.transform(Matrix.Translation((0, 0.0315 + r * math.cos(a), 0.0115 + r * math.sin(a))) @ Matrix.Rotation(-a, 4, "X"))
                ks.append(c)
            cut(k, ks)
        bev(k, 0.0005, 2 if hi else 1)
        kn.append(k)
    hub = cyl_x("rs_hub", 0.0315, 0.0115, 0.0036, -0.0182, -0.0168, 24 if hi else 12)
    if hi:
        cut(hub, [box("hub_slot", -0.0190, -0.0178, 0.0310, 0.0320, 0.0090, 0.0140)])
    parts += kn + [hub]
    # receiver pins and the receiver's tang screw (seen from the sides)
    for (y, z) in ((0.0035, 0.0200), (-0.0045, -0.0545)):
        for sx in (-1, 1):
            parts.append(cyl_x("rcv_pin", y, z, 0.0016, sx * W - 0.0004 if sx > 0 else -W - 0.0004, sx * W + 0.0004 if sx > 0 else -W + 0.0004, 12))
    return parts


def rail_parts(hi):
    z0, z1 = -0.3005, -0.1825
    base = box("rail_base", -0.0102, 0.0102, 0.0236, 0.0290, z0, z1)
    bev(base, 0.0008, 2 if hi else 1)
    sec = [(0.0, 0.0368), (0.0106, 0.0368), (0.0106, 0.0352), (0.0079, 0.0325), (0.0079, 0.0286),
           (-0.0079, 0.0286), (-0.0079, 0.0325), (-0.0106, 0.0352), (-0.0106, 0.0368)]
    r = zprism("rail", sec, z0 + 0.0015, z1 - 0.0015)
    sl = [box("rail_slot", -0.012, 0.012, 0.0336, 0.040, z0 + 0.0072 + 0.0101 * k - 0.0026, z0 + 0.0072 + 0.0101 * k + 0.0026) for k in range(11)]
    cut(r, sl)
    bev(r, 0.0004, 2 if hi else 1)
    parts = [base, r]
    for z in (z0 + 0.026, z1 - 0.026):          # cross bolts: hex nuts left, slotted heads right
        parts.append(cyl_x("rail_nut", 0.0262, z, 0.0034, -0.0135, -0.0100, 6))
        parts.append(cyl_x("rail_bolt", 0.0262, z, 0.0030, 0.0100, 0.0128, 16 if hi else 10))
    return parts


def spline(pts, n):
    """An open Catmull-Rom curve through [(a, b)], n points, ends kept."""
    P = [Vector(pts[0]) * 2 - Vector(pts[1])] + [Vector(p) for p in pts] + [Vector(pts[-1]) * 2 - Vector(pts[-2])]
    dense = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(16):
            t = k / 16
            dense.append(tuple(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)))
    dense.append(tuple(P[-2]))
    return resample_open(dense, n)


def sweep_t(name, path, hws, ht, n=12, e=2.6):
    """sweep(), the section's width changing along the loop (hws: a half-width per path point)."""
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
            w = math.copysign(abs(sn) ** (2 / e), sn) * hws[i]
            q = p + nrm * u
            ring.append((w, q.y, q.x))
        rings.append(ring)
    return loft(name, rings, closed=True)


def guard_parts(hi):
    """The trigger housing's plate (21 wide, mostly inside the stock) and the guard's bow: a pressed
    steel strip 9.2 wide and 4.8 thick bent in a rounded D round the trigger (the M14's): the front
    curving down and back from the housing, the bottom one continuous arc, the rear sweeping up and
    narrowing into a short latch tail at the plate. The opening is about 40 x 30 mm."""
    plate = prism("guard_plate", fillet([(-0.0370, -0.0395), (0.0470, -0.0395), (0.0470, -0.0465), (-0.0370, -0.0465)], 0.002, 2), -0.0105, 0.0105)
    cut(plate, [box("trig_slot", -0.0040, 0.0040, -0.050, -0.036, -0.0060, 0.0100),
                box("safe_slot", -0.0034, 0.0034, -0.050, -0.036, -0.0310, -0.0250)])
    bev(plate, 0.0008, 2 if hi else 1)
    arc = [(-0.0340, -0.0440), (-0.0332, -0.0620), (-0.0250, -0.0745), (-0.0080, -0.0790), (0.0150, -0.0770),
           (0.0300, -0.0680), (0.0360, -0.0540), (0.0375, -0.0455), (0.0410, -0.0428)]
    path = spline(arc, 44 if hi else 24)
    hws = [0.0046 - 0.0012 * smoothstep(-0.060, -0.044, y) * smoothstep(0.0, 0.03, z) for z, y in path]
    path += [(0.0040, -0.0430)]             # (closed through the plate)
    hws += [0.0040]
    bow = sweep_t("guard_bow", path, hws, 0.0024, 16 if hi else 8)
    parts = [plate, bow]
    parts.append(cyl_x("guard_pin", -0.0430, 0.0420, 0.0016, -0.0109, 0.0109, 12))
    return parts


def safety_part(hi):
    """The safety: a flat steel blade 4 mm thick at the front of the guard, just behind its front leg,
    its tip hooked back toward the trigger. Modelled at fire (forward); pushed back into the guard it
    is safe. Pivot P_SAFE, turns about x."""
    o = fillet([(-0.0300, -0.0415), (-0.0258, -0.0415), (-0.0258, -0.0540), (-0.0232, -0.0570), (-0.0236, -0.0596),
                (-0.0270, -0.0592), (-0.0300, -0.0560)], [0.0, 0.0, 0.0015, 0.0012, 0.0012, 0.0015, 0.0012], 3 if hi else 2)
    t = prism("safety", o, -0.0030, 0.0030)
    if hi:          # ridges across the finger face
        cut(t, [box("safe_ridge", -0.004, 0.004, -0.0565 + 0.0016 * k - 0.0003, -0.0565 + 0.0016 * k + 0.0003, -0.0307, -0.0293) for k in range(3)])
    bev(t, 0.0006 if hi else 0.0005, 2 if hi else 1)
    boss = cyl_x("safe_boss", P_SAFE[1], P_SAFE[2], 0.0024, -0.0034, 0.0034, 14 if hi else 8)
    return join([t, boss], "safety")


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


def buttplate_parts(hi):
    z0 = 0.3632
    sec = stock_sec(z0, 3, 6, 4) if hi else stock_sec(z0, 2, 4, 3)
    sec = resample(sec, 48 if hi else 28)
    rings = [at_z(offset(sec, 0.0003), z0 - 0.0006), at_z(offset(sec, 0.0010), z0 + 0.0010),
             at_z(offset(sec, 0.0010), z0 + 0.0052), at_z(offset(sec, 0.0001), z0 + 0.0068)]
    bp = loft("buttplate", rings)
    parts = [bp]
    if hi:          # the trap door's outline and its hinge
        door = [box("door_l", -0.0115, 0.0115, -0.0115, -0.0108, 0.367, 0.372), box("door_r", -0.0115, 0.0115, -0.0465, -0.0458, 0.367, 0.372),
                box("door_t", -0.0115, -0.0108, -0.0465, -0.0108, 0.367, 0.372), box("door_b", 0.0108, 0.0115, -0.0465, -0.0108, 0.367, 0.372)]
        cut(bp, door)
    for y in (0.0010, -0.0880):        # the two screws
        parts.append(lathe("bp_screw", [(z0 + 0.0060, 0.0030), (z0 + 0.0073, 0.0026), (z0 + 0.0077, 0.0012)], 16 if hi else 8, 0.0, y))
    return parts


def stock_parts(hi):
    nf, nc, ns = (4, 8, 6) if hi else (2, 4, 4)
    zs = stations(-0.4130, 0.3632, 0.0045 if hi else 0.016,
                  dense=[] if hi else [(-0.4135, -0.395, 0.008), (-0.180, -0.140, 0.010), (0.010, 0.120, 0.009), (0.330, 0.364, 0.012)])
    rings = []
    for z in zs:
        sec = stock_sec(z, nf, nc, ns)
        if z < -0.4105:                 # the fore-end's front edge, rounded off under the band
            k = 1.0 - (-0.4105 - z) / 0.0025 * 0.06
            cy = 0.5 * (ST_TOP(z) + ST_BOT(z))
            sec = [(x * k, cy + (y - cy) * k) for x, y in sec]
        rings.append(at_z(sec, z))
    st = loft("stock", rings)
    cuts = [box("st_magwell", -0.0123, 0.0123, -0.070, 0.006, -0.1295, -0.0625),
            box("st_pocket", -0.0112, 0.0112, -0.070, -0.0345, -0.0625, 0.0470),
            box("st_selector", 0.0105, 0.030, -0.0085, 0.006, 0.0035, 0.0255),
            rod_cutter("st_oprod", -0.4200, -0.0080, 0.0006, ytop=0.030)]      # the op rod's channel, room for the handle to ride back
    cut(st, cuts)
    if hi:
        bev(st, 0.0008, 2, angle=40)
    hg = upper_handguard(hi)
    grip = grip_part(hi)
    return [st, hg, grip]


def upper_handguard(hi):
    nf, nc, ns = (4, 8, 4) if hi else (2, 3, 2)
    z0, z1 = -0.4025, -0.1720
    zs = stations(z0, z1, 0.004 if hi else 0.016, dense=[] if hi else [(-0.310, -0.294, 0.004)])
    rings = []
    for z in zs:
        sec = hg_sec(z, nf, nc, ns)
        e = min(z - z0, z1 - z)
        if e < 0.0012:              # chamfered ends
            k = 1.0 - (0.0012 - e) / 0.0012 * 0.05
            sec = [(x * k, 0.005 + (y - 0.005) * k) for x, y in sec]
        rings.append(at_z(sec, z))
    hg = loft("handguard", rings)
    cuts = [cyl_z("hg_channel", 0.0, BY, 0.0111, z0 - 0.01, z1 + 0.01, 40 if hi else 20),
            rod_cutter("hg_oprod", z0 - 0.01, z1 + 0.01, 0.0006, ybot=-0.010)]      # its lower right edge over the op rod
    for z in (-0.3180, -0.3410, -0.3640, -0.3870):      # oval vents, through both sides
        cuts.append(box("vent", -0.03, 0.03, 0.0137, 0.0183, z - 0.0062, z + 0.0062))
        for zz in (z - 0.0062, z + 0.0062):
            cuts.append(cyl_x("vent_end", 0.0160, zz, 0.0023, -0.03, 0.03, 16 if hi else 8))
    cut(hg, cuts)
    if hi:
        bev(hg, 0.0006, 2, angle=40)
    return hg


RAKE = 0.26
GH = Vector((0.0, -0.075, 0.070))            # the right hand's spot on the grip's axis
GD = Vector((0.0, -math.cos(RAKE), math.sin(RAKE)))      # down the grip
GF = Vector((0.0, -math.sin(RAKE), -math.cos(RAKE)))     # toward the muzzle, square to the grip


def grip_part(hi):
    n = 44 if hi else 24
    ss = stations(-0.050, 0.0640, 0.002 if hi else 0.0036)
    ss += [0.0660, 0.0675, 0.0685]
    e = 2.6
    rings = []
    for s in ss:
        win = smoothstep(-0.018, -0.010, s) * (1.0 - smoothstep(0.046, 0.054, s))
        groove = 0.0026 * math.cos(math.tau * (s + 0.003) / 0.0215) * win
        front = 0.0200 - groove
        back = 0.0250 + 0.0020 * math.exp(-((s - 0.022) / 0.020) ** 2)
        hw = 0.0145 + 0.0005 * smoothstep(-0.03, 0.0, s)
        fl = smoothstep(0.048, 0.062, s) * 0.0013
        front += fl
        back += fl
        hw += fl
        k = 1.0
        if s > 0.0645:
            k = {0.0660: 0.95, 0.0675: 0.85, 0.0685: 0.62}.get(round(s, 4), 1.0)
        c = GH + GD * s
        ring = []
        for i in range(n):
            th = math.tau * i / n
            cs, sn = math.cos(th), math.sin(th)
            ext = front if cs >= 0 else back
            a = math.copysign(abs(cs) ** (2 / e), cs) * ext
            w = hw * (0.88 + 0.12 * (1 - cs) * 0.5)
            b = math.copysign(abs(sn) ** (2 / e), sn) * w
            p = c + GF * (a * k) + Vector((b * k, 0.0, 0.0))
            ring.append(tuple(p))
        rings.append(ring)
    return loft("grip", rings)


def trigger_part(hi):
    o = fillet([(-0.0025, -0.0340), (0.0080, -0.0340), (0.0080, -0.0410), (0.0045, -0.0500), (0.0043, -0.0585),
                (0.0060, -0.0650), (0.0032, -0.0672), (0.0000, -0.0645), (-0.0038, -0.0590), (-0.0045, -0.0525),
                (-0.0032, -0.0440)], [0.0006, 0.001, 0.002, 0.004, 0.003, 0.0012, 0.0012, 0.004, 0.004, 0.004, 0.003], 3 if hi else 2)
    t = prism("trigger", o, -0.0032, 0.0032)
    bev(t, 0.0008 if hi else 0.0006, 3 if hi else 1)
    return t


def catch_part(hi):
    o = fillet([(-0.0470, -0.0355), (-0.0385, -0.0355), (-0.0385, -0.0435), (-0.0440, -0.0525), (-0.0462, -0.0565),
                (-0.0535, -0.0580), (-0.0545, -0.0548), (-0.0492, -0.0522), (-0.0470, -0.0450)],
               [0.001, 0.001, 0.002, 0.002, 0.0015, 0.0012, 0.0015, 0.002, 0.002], 3 if hi else 2)
    c = prism("mag_catch", o, -0.0068, 0.0068)
    if hi:          # grip ridges across the pad
        cut(c, [box("ridge", -0.008, 0.008, -0.0590, -0.0555, -0.0520 + 0.0018 * k - 0.0004, -0.0520 + 0.0018 * k + 0.0004) for k in range(3)])
    bev(c, 0.0006 if hi else 0.0005, 2 if hi else 1)
    boss = cyl_x("catch_boss", P_CATCH[1], P_CATCH[2], 0.0028, -0.0070, 0.0070, 16 if hi else 10)
    return join([c, boss], "mag_catch")


def selector_part(hi):
    x0, x1 = 0.0138, 0.0160
    boss = cyl_x("sel_boss", P_SEL[1], P_SEL[2], 0.0034, 0.0128, 0.0162, 20 if hi else 10)
    arm = prism("sel_arm", fillet([(0.0090, 0.0090), (0.0150, 0.0090), (0.0182, -0.0010), (0.0128, -0.0030)], 0.0012, 2), x0, x1)
    knob = cyl_x("sel_knob", -0.0010, 0.0158, 0.0050, 0.0140, 0.0176, 28 if hi else 14)
    if hi:
        cut(knob, [cyl_x("sel_dish", -0.0010, 0.0158, 0.0036, 0.0170, 0.0185, 24)])
    bev(knob, 0.0005, 2 if hi else 1)
    bev(arm, 0.0004, 2 if hi else 1)
    return join([boss, arm, knob], "selector")


def boltlock_part(hi):
    boss = cyl_x("lock_boss", P_LOCK[1], P_LOCK[2], 0.0030, -0.0165, -0.0134, 20 if hi else 10)
    arm = prism("lock_arm", fillet([(-0.0300, 0.0018), (-0.0235, 0.0018), (-0.0400, 0.0075), (-0.0430, 0.0170), (-0.0478, 0.0178),
                                    (-0.0468, 0.0072)], [0.002, 0.002, 0.003, 0.0012, 0.0012, 0.003], 3 if hi else 2), -0.0164, -0.0138)
    if hi:
        cut(arm, [box("lock_ridge", -0.020, -0.0157, 0.0100 + 0.0018 * k - 0.0004, 0.0100 + 0.0018 * k + 0.0004, -0.050, -0.040) for k in range(4)])
    bev(arm, 0.0005 if hi else 0.0004, 2 if hi else 1)
    return join([boss, arm], "boltlock")


def rod_dims(z):
    """The op rod's section along z: (centre x, half-width, bottom y, top y). 6 x 9 mm just ahead of
    the handle, 5.5 x 6.5 mm from z -0.25 forward (it runs on under the handguard's edge)."""
    k = smoothstep(-0.250, -0.110, z)
    return 0.0152, 0.00275 + 0.00025 * k, -0.0005 * k, 0.0065 + 0.0020 * k


def rod_sec(z, grow=0.0, nc=2):
    cx, hw, yb, yt = rod_dims(z)
    return rrect(hw + grow, hw + grow, yt + grow, yb - grow, 0.0012, 0.0012, 1, nc, 1, cx=cx)


def rod_cutter(name, z0, z1, grow, ybot=None, ytop=None):
    """A channel for the rod (in the stock, the handguard, the receiver): from just inside the rod out
    past the right side; down to ybot (or the rod's bottom) and up to ytop (or the rod's top)."""
    rings = []
    for z in stations(z0, z1, 0.02):
        cx, hw, yb, yt = rod_dims(z)
        x0 = cx - hw - grow
        y0 = yb - grow if ybot is None else ybot
        y1 = yt + grow if ytop is None else ytop
        rings.append(at_z([(x0, y1), (0.045, y1), (0.045, y0), (x0, y0)], z))
    return loft(name, rings)


# the handle's side profile: the top of the lug along z (the front slopes down into the rod)
HANDLE_TOP = curve([(-0.1265, 0.0085), (-0.1225, 0.0120), (-0.1160, 0.0212), (-0.1120, 0.0236), (-0.1085, 0.0240),
                    (-0.0745, 0.0240)])


def handle_part(hi):
    nc = 3 if hi else 2
    zs = [-0.1265, -0.1240, -0.1215, -0.1190] + stations(-0.1160, -0.0960, 0.0025 if hi else 0.004) + \
        stations(-0.0940, -0.0815, 0.006) + [-0.0805]
    rings = []
    for z in zs:
        # from the rod's section (x 12.2-18.2) out to the lug's flat-sided slab (x 15.7-25.5)
        k = smoothstep(-0.1265, -0.1185, z)
        cx0, hw0, yb0, yt0 = rod_dims(-0.099)
        cx = cx0 + (0.0206 - cx0) * k
        hw = hw0 + (0.0049 - hw0) * k
        yt = max(HANDLE_TOP(z), yt0)
        rings.append(at_z(rrect(hw, hw, yt, yb0, 0.0028 * k + 0.0012, 0.0014, 1, nc, 2, cx=cx), z))
    slab = loft("op_lug", rings)
    if hi:
        bev(slab, 0.0010, 2, angle=40)
    # the hump's inner half over the receiver's rail top (17.5), riding on it, and the hook over the roller
    zs = stations(-0.1150, -0.0810, 0.003 if hi else 0.008)
    over = loft("op_over", [at_z(rrect(0.0025, 0.0025, HANDLE_TOP(z), 0.0180, 0.0012, 0.0006, 1, 2, 1, cx=0.0135), z) for z in zs])
    hook = prism("op_hook", fillet([(-0.1235, 0.0198), (-0.1080, 0.0196), (-0.1080, 0.0236), (-0.1175, 0.0236), (-0.1235, 0.0218)],
                                   [0.001, 0.0, 0.0, 0.002, 0.0012], 2), 0.0078, 0.0140)
    bev(hook, 0.0006, 2 if hi else 1)
    # the thumb lip: 6 mm along the gun at the rear end, standing a little proud of the slab above and
    # out to the side (flared to x 30), its corners well rounded
    lip = prism("op_lip", fillet([(-0.0805, 0.0010), (-0.0745, 0.0010), (-0.0745, 0.0258), (-0.0805, 0.0258)], [0.0015, 0.0015, 0.0026, 0.0026], 3 if hi else 2),
                0.0157, 0.0298)
    bev(lip, 0.0014 if hi else 0.0012, 3 if hi else 2)
    out = [slab, over, hook, lip]
    if hi:          # thumb grooves across the lip's outer face
        cut(lip, [box("lip_groove", 0.0290, 0.0310, 0.0060 + 0.0035 * k - 0.0005, 0.0060 + 0.0035 * k + 0.0005, -0.0820, -0.0730) for k in range(5)])
    return join(out, "op_handle")


def bolt_part(hi):
    n = 36 if hi else 16
    b = lathe("bolt", [(-0.1272, 0.0050), (-0.1266, 0.0076), (-0.1150, 0.0078), (-0.1148, 0.0082), (-0.0525, 0.0082),
                       (-0.0510, 0.0070), (-0.0500, 0.0035)], n)
    parts = [b]
    lug = box("bolt_lug", 0.0055, 0.0102, BY - 0.0025, BY + 0.0055, -0.1260, -0.1135)
    bev(lug, 0.0006, 2 if hi else 1)
    parts.append(lug)
    lug2 = box("bolt_lug_l", -0.0102, -0.0055, BY - 0.0055, BY + 0.0025, -0.1260, -0.1135)
    bev(lug2, 0.0006, 2 if hi else 1)
    parts.append(lug2)
    parts.append(cyl_y("bolt_roller", 0.0082, -0.1190, 0.0029, BY + 0.0040, BY + 0.0110, 20 if hi else 10))
    parts.append(box("extractor", 0.0068, 0.0086, BY - 0.0010, BY + 0.0050, -0.1265, -0.0985))
    if hi:          # the firing pin's channel along the top, the extractor's plunger
        cut(b, [box("fp_groove", -0.0010, 0.0010, BY + 0.0072, BY + 0.0095, -0.1100, -0.0560)])
    # the operating rod along the right of the stock, a substantial bar tapering forward; at its rear
    # the handle: one forged, flat-sided lug rising off the rod, a hump over the receiver's rail and a
    # hook reaching in over the bolt's roller, the thumb lip at its rear end (rounded, flared out)
    zs = [-0.4125] + stations(-0.4100, -0.2600, 0.050) + stations(-0.2500, -0.0990, 0.010 if hi else 0.025)
    parts.append(loft("op_rod", [at_z(rod_sec(z, 0.0, 2 if hi else 1), z) for z in zs]))
    parts.append(handle_part(hi))
    return join(parts, "bolt")


# the magazine: a 30-round 5.56 mm box, curved on R along its front edge
MR = 0.80
MD = 0.062
MTOP = 0.0005
MZF = -0.1270
MLEN = 0.176


def mag_pt(phi, x, d, t=0.0):
    """A point on the magazine: phi down the curve, x across, d from the front wall back, t below along the curve."""
    cy, cz = MTOP, MZF - MR
    rr = MR + d
    y = cy - rr * math.sin(phi) - t * math.cos(phi)
    z = cz + rr * math.cos(phi) - t * math.sin(phi)
    return (x, y, z)


def mag_sec(hw, fade, nc):
    r = 0.0040
    right = []
    for i in range(nc):         # front-right corner (d = 0 is the front)
        a = math.pi / 2 * i / nc
        right.append((hw - r + r * math.sin(a), r - r * math.cos(a)))
    rib = 0.0008 * fade
    for d, x in ((r, hw), (0.0120, hw), (0.0165, hw), (0.0185, hw + rib), (0.0225, hw + rib), (0.0245, hw), (0.0375, hw),
                 (0.0395, hw + rib), (0.0435, hw + rib), (0.0455, hw), (0.0520, hw)):
        right.append((x, d))
    for i in range(nc):
        a = math.pi / 2 * i / nc
        right.append((hw - r + r * math.cos(a), MD - r + r * math.sin(a)))
    loop = [(0.0, 0.0)] + right + [(0.0, MD)] + [(-x, d) for x, d in reversed(right)]
    return loop


def mag_part(hi):
    nc = 5 if hi else 3
    ss = [0.0, 0.0030, 0.0060, 0.0100] + [s for s in np.arange(0.016, MLEN - 0.002, 0.008 if hi else 0.020)] + [MLEN]
    rings = []
    for s in ss:
        hw = 0.0098 + (0.01125 - 0.0098) * smoothstep(0.0, 0.0065, s)
        fade = smoothstep(0.024, 0.034, s) * (1.0 - smoothstep(MLEN - 0.016, MLEN - 0.008, s))
        phi = s / MR
        rings.append([mag_pt(phi, x, d) for x, d in mag_sec(hw, fade, nc)])
    body = loft("mag_body", rings)
    cut(body, [box("mag_mouth", -0.0088, 0.0088, -0.0085, 0.0060, -0.1255, -0.0665)])
    if hi:
        bev(body, 0.0004, 2, angle=50)
    parts = [body]
    # floor plate: a little bigger all round, its lip forward
    phe = MLEN / MR
    fl = []
    for x, d in mag_sec(0.0124, 0.0, nc):
        dd = -0.0028 + d * (MD + 0.0046) / MD
        fl.append((x, dd))
    rings = [[mag_pt(phe, x, d, t) for x, d in fl] for t in (-0.0010, 0.0035)]
    rings.append([mag_pt(phe, x * 0.94, -0.0028 + (d + 0.0028) * 0.97 + 0.0010, 0.0049) for x, d in fl])
    parts.append(loft("mag_floor", rings))
    # front catch lug and the rear latch step
    parts.append(box("mag_lug_f", -0.0040, 0.0040, -0.0045, 0.0003, -0.1302, -0.1265))
    parts.append(box("mag_lug_r", -0.0062, 0.0062, -0.0130, -0.0080, -0.0655, -0.0628))
    for p in parts[-2:]:
        bev(p, 0.0005, 2 if hi else 1)
    return join(parts, "mag")


def round_part(hi):
    """The top two 5.56 mm rounds in the magazine's lips (brass, the bullet copper)."""
    n = 20 if hi else 10
    prof = [(0.0000, 0.0020), (0.0000, 0.0045), (0.0004, 0.0048), (0.0011, 0.0048), (0.0013, 0.0042), (0.0020, 0.0042),
            (0.0024, 0.0047), (0.0362, 0.0045), (0.0392, 0.0031), (0.0447, 0.0031), (0.0447, 0.00285), (0.0500, 0.0026),
            (0.0545, 0.0016), (0.0570, 0.0004)]
    out = []
    for x, y, zr in ((0.0026, -0.0046, -0.0668), (-0.0026, -0.0118, -0.0672)):
        out.append(lathe("round", [(zr - s, r) for s, r in prof], n, x, y))
    return join(out, "round")


# ---------------------------------------------------------------- materials
def m_park(o, name="park", dark=1.0):
    g = mats._G(o, name)
    grain = g.noise(1400.0, 3, 0.6)
    base = g.mix(tuple(c * dark for c in (0.052, 0.055, 0.050)), tuple(c * dark for c in (0.030, 0.033, 0.030)), grain)
    blot = g.ramp(g.noise(22.0, 4, 0.6), (0, 0, 0), (1, 1, 1), 0.45, 0.78)
    base = g.mix(base, tuple(c * dark for c in (0.036, 0.042, 0.038)), g.math("MULTIPLY", blot, 0.7))
    rub = g.ramp(g.noise(60.0, 5, 0.6), (0, 0, 0), (1, 1, 1), 0.62, 0.72)
    wear = g.math("MULTIPLY", g.edges(0.52, 0.60), 0.8)
    base = g.mix(base, (0.17, 0.17, 0.165), g.math("MULTIPLY", wear, rub))
    return g.out(base, 0.6, 0.4)


def m_blued(o, name="blued"):
    g = mats._G(o, name)
    brush = g.noise(1.0, 4, 0.5, vec=g.scaled(900.0, 30.0, 900.0))           # brushed along the bolt's travel (Blender y)
    base = g.mix((0.030, 0.033, 0.040), (0.050, 0.054, 0.062), brush)
    wear = g.edges(0.51, 0.58)
    base = g.mix(base, (0.30, 0.30, 0.31), g.math("MULTIPLY", wear, 0.85))
    return g.out(base, 0.4, 0.7)


def m_wood(o, name="walnut"):
    g = mats._G(o, name)
    v = g.scaled(1.0, 0.06, 1.0)                     # grain along the gun (Blender y)
    fig = g.noise(14.0, 4, 0.5, vec=v, distort=0.8)
    rings = g.math("FRACT", g.math("MULTIPLY", fig, 18.0))
    lines = g.ramp(rings, (0, 0, 0), (1, 1, 1), 0.55, 0.95)
    light, dark = (0.165, 0.074, 0.032), (0.062, 0.026, 0.011)
    col = g.mix(light, (0.120, 0.052, 0.022), g.noise(40.0, 3, 0.5, vec=v))
    col = g.mix(col, dark, g.math("MULTIPLY", lines, 0.85))
    pores = g.ramp(g.noise(1.0, 2, 0.5, vec=g.scaled(1800.0, 90.0, 1800.0)), (0, 0, 0), (1, 1, 1), 0.62, 0.75)
    col = g.mix(col, (0.040, 0.016, 0.007), g.math("MULTIPLY", pores, 0.6))
    streak = g.ramp(g.noise(5.0, 3, 0.5, vec=v), (0, 0, 0), (1, 1, 1), 0.35, 0.75)
    col = g.mix(col, (0.085, 0.036, 0.015), g.math("MULTIPLY", streak, 0.5))
    dings = g.ramp(g.noise(90.0, 4, 0.6), (0, 0, 0), (1, 1, 1), 0.70, 0.76)
    col = g.mix(col, (0.035, 0.015, 0.008), g.math("MULTIPLY", dings, 0.5))
    wear = g.math("MULTIPLY", g.edges(0.52, 0.60), 0.45)
    col = g.mix(col, (0.26, 0.15, 0.08), wear)
    return g.out(col, 0.55, 0.0)


def m_brass(o, name="brass", split_y=None):
    g = mats._G(o, name)
    brass = g.mix((0.62, 0.40, 0.13), (0.45, 0.28, 0.08), g.noise(300.0, 3, 0.5))
    if split_y is not None:
        sep = g.node("ShaderNodeSeparateXYZ")
        g.nt.links.new(g.co, sep.inputs[0])
        bul = g.math("GREATER_THAN", sep.outputs["Y"], split_y)
        brass = g.mix(brass, (0.48, 0.20, 0.09), bul)
    return g.out(brass, 0.3, 0.9)


def m_bump(o, kind):
    """The detailed copy's surface relief, baked into the normal map: checkering, grooves."""
    mat = bpy.data.materials.new("bump_" + kind)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])

    def mth(op, a, b=0.0):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                nt.links.new(v, n.inputs[i])
        return n.outputs[0]
    X, Y, Z = sep.outputs["X"], sep.outputs["Y"], sep.outputs["Z"]
    if kind == "checker":
        # diamond checkering on the grip's side panels: two sets of lines 1.3 mm apart at +-34 deg to the grip
        p = 0.0013
        c, s = math.cos(math.radians(56 - 15)), math.sin(math.radians(56 - 15))
        c2, s2 = math.cos(math.radians(-56 - 15)), math.sin(math.radians(-56 - 15))
        f1 = mth("ABSOLUTE", mth("SINE", mth("MULTIPLY", mth("ADD", mth("MULTIPLY", Y, c), mth("MULTIPLY", Z, s)), math.pi / p)))
        f2 = mth("ABSOLUTE", mth("SINE", mth("MULTIPLY", mth("ADD", mth("MULTIPLY", Y, c2), mth("MULTIPLY", Z, s2)), math.pi / p)))
        h = mth("MINIMUM", f1, f2)
        side = mth("GREATER_THAN", mth("ABSOLUTE", X), 0.0085)
        zin = mth("MULTIPLY", mth("GREATER_THAN", Z, -0.128), mth("LESS_THAN", Z, -0.052))
        yin = mth("MULTIPLY", mth("GREATER_THAN", Y, -0.118), mth("LESS_THAN", Y, -0.028))     # the grip only
        h = mth("MULTIPLY", h, mth("MULTIPLY", side, mth("MULTIPLY", zin, yin)))
        dist = 0.00035
    elif kind == "plate":
        # the buttplate's grooved face (lines across, 1.6 mm apart) on its rear (Blender -y) face
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        ns = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(geo.outputs["Normal"], ns.inputs[0])
        back = mth("MULTIPLY", mth("LESS_THAN", ns.outputs["Y"], -0.6), mth("LESS_THAN", Y, -0.366))    # the buttplate only
        h = mth("MULTIPLY", mth("ABSOLUTE", mth("SINE", mth("MULTIPLY", Z, math.pi / 0.0016))), back)
        dist = 0.0003
    else:
        return mat
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = dist
    nt.links.new(h, bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


# ---------------------------------------------------------------- assembly
def build(hi):
    """{export name: object} in Blender space (Y forward... the game's frame turned for glTF's Y-up)."""
    body = []
    body += receiver_parts(hi)
    body += barrel_parts(hi)
    body += band("band_front", -0.4165, -0.4045, hi, swivel=True)
    body += band("band_rear", -0.1815, -0.1715, hi)
    body += rail_parts(hi)
    body += guard_parts(hi)
    body += buttplate_parts(hi)
    yb = ST_BOT(0.290)
    body += swivel_parts(yb, 0.290, hi)
    body_o = join(body, "ar7_body")
    wood_o = join(stock_parts(hi), "ar7_wood")
    mag_o = pivot(mag_part(hi), P_MAG)
    mag_o.name = "ar7_mag"
    rnd_o = pivot(round_part(hi), P_MAG)
    rnd_o.name = "ar7_round"
    bolt_o = pivot(bolt_part(hi), P_BOLT)
    bolt_o.name = "ar7_bolt"
    sel_o = pivot(selector_part(hi), P_SEL)
    sel_o.name = "ar7_selector"
    lock_o = pivot(boltlock_part(hi), P_LOCK)
    lock_o.name = "ar7_boltlock"
    catch_o = pivot(catch_part(hi), P_CATCH)
    catch_o.name = "ar7_magcatch"
    trig_o = pivot(trigger_part(hi), P_TRIG)
    trig_o.name = "ar7_trigger"
    safe_o = pivot(safety_part(hi), P_SAFE)
    safe_o.name = "ar7_safety"
    out = {"ar7_body": body_o, "ar7_wood": wood_o, "ar7_mag": mag_o, "ar7_round": rnd_o, "ar7_bolt": bolt_o,
           "ar7_selector": sel_o, "ar7_boltlock": lock_o, "ar7_magcatch": catch_o, "ar7_trigger": trig_o,
           "ar7_safety": safe_o}
    for n, o in out.items():
        o.data.transform(TO_BL)
        o.location = TO_BL @ Vector(o.location)
        o.data.name = n
        if hi:
            m_bump(o, "checker" if n == "ar7_wood" else "plate" if n == "ar7_body" else "none")
            if not o.data.materials:
                o.data.materials.append(bpy.data.materials.new("plain_" + n))
        elif n == "ar7_wood":
            m_wood(o)
        elif n == "ar7_round":
            # the bullet: forward of the case mouth (Blender y = -Godot z, relative to the mag pivot)
            m_brass(o, split_y=-((-0.0668 - 0.0447) - P_MAG[2]))
        elif n == "ar7_bolt":
            m_blued(o)
        elif n in ("ar7_mag",):
            m_park(o, "park_mag", 0.85)
        else:
            m_park(o, "park_" + n)
    return out


# ---------------------------------------------------------------- bake and export (kit.run, with a tight cage)
SIZES = {"ar7_body": 2048, "ar7_wood": 2048, "ar7_mag": 512, "ar7_bolt": 512, "ar7_round": 128,
         "ar7_selector": 128, "ar7_boltlock": 128, "ar7_magcatch": 128, "ar7_trigger": 128,
         "ar7_safety": 128}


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
        bl.smooth(o, 35)
    tmp = os.environ.get("BL_TMP", "/tmp/ar7_build")
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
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
    bl.export(list(lo.values()), "ar7")
    if preview:
        os.makedirs(preview, exist_ok=True)
        bl.preview(os.path.join(preview, "ar7_side.png"), list(lo.values()), size=(1600, 700), side=True)
        bl.preview(os.path.join(preview, "ar7_34.png"), list(lo.values()), size=(1600, 900), side=False)
    return lo


def shapes(out):
    """The game copy's shapes only, in flat colours, from the side, top, front and three-quarter."""
    bl.reset()
    lo = build(False)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    cols = {"ar7_wood": (0.45, 0.22, 0.10), "ar7_round": (0.8, 0.6, 0.2), "ar7_bolt": (0.45, 0.45, 0.5)}
    for n, o in lo.items():
        o.color = (*cols.get(n, (0.28, 0.29, 0.28)), 1.0)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "OBJECT"
    sc.display.shading.show_cavity = True
    sc.display.shading.show_object_outline = False
    sc.render.film_transparent = False
    os.makedirs(out, exist_ok=True)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    # Blender space: x right of the gun, y toward the muzzle, z up
    views = {"side": ((1, 0, 0), (0, 0, 1), 1.05, (1600, 560)), "top": ((0, 0, 1), (-1, 0, 0), 1.05, (1600, 300)),
             "front": ((0, 1, 0), (0, 0, 1), 0.30, (800, 800)), "q": ((0.8, -0.55, 0.45), (0, 0, 1), 1.05, (1600, 900)),
             "rear": ((0, -1, 0), (0, 0, 1), 0.30, (800, 800)),
             "qr": ((0.75, 0.35, 0.55), (0, 0, 1), 0.36, (1600, 1000), (0, 0.06, 0.0)),
             "ql": ((-0.75, 0.35, 0.5), (0, 0, 1), 0.36, (1600, 1000), (0, 0.06, 0.0)),
             "qf": ((0.7, 0.5, 0.45), (0, 0, 1), 0.32, (1600, 1000), (0, 0.42, 0.0)),
             "qb": ((0.6, -0.6, 0.35), (0, 0, 1), 0.40, (1600, 1000), (0, -0.25, -0.04)),
             # close-ups: the handle (right side and from above-right), the guard, the heel
             "hdl": ((1, 0, 0), (0, 0, 1), 0.16, (1200, 700), (0, 0.10, 0.008)),
             "hdlq": ((0.7, -0.35, 0.6), (0, 0, 1), 0.16, (1200, 800), (0.01, 0.08, 0.012)),
             "grd": ((1, 0, 0), (0, 0, 1), 0.14, (1200, 800), (0, 0.0, -0.055)),
             "grdq": ((0.6, 0.5, -0.5), (0, 0, 1), 0.14, (1200, 800), (0, 0.0, -0.055)),
             "heel": ((-0.6, -0.5, 0.6), (0, 0, 1), 0.13, (1200, 800), (0, 0.0, 0.015)),
             "heelr": ((0, -1, 0), (0, 0, 1), 0.07, (800, 800), (0, 0.0, 0.010))}
    only = os.environ.get("VIEWS", "")
    for v, vw in views.items():
        if only and v not in only.split(","):
            continue
        d, up, sz, res = vw[:4]
        ctr = Vector(vw[4]) if len(vw) > 4 else Vector((0, 0.13, -0.02))
        d = Vector(d).normalized()
        cam.location = ctr + d * 2.0
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        rot = (-d).to_track_quat("-Z", "Y")
        # roll so that `up` is up
        cam.rotation_mode = "QUATERNION"
        z = -d
        x = z.cross(Vector(up)).normalized()
        y = x.cross(z)
        m = Matrix((x, y, -z)).transposed()
        cam.rotation_quaternion = m.to_quaternion()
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
