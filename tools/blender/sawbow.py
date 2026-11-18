"""
The SAWBLADE CROSSBOW (DEFS index 10, model "sawbow"), modelled in Blender: a heavy
crossbow that throws a 260 mm circular sawblade lying flat over its rails. No real
weapon stands behind it, so every part is drawn from the real heavy crossbows it would
be built from (and shaped in section and plan: no side outline pushed out flat).

  The real hardware it is grounded in
    - Modern recurve hunting crossbows (Excalibur Micro / Matrix / Rev X, the recurve
      pattern; TenPoint and Barnett trigger boxes): an aluminium barrel bolted under a
      cast riser with two limb pockets, the limbs held by a limb bolt each, recurved
      limbs whose outer ends curl forward and whose string, braced, lies along the
      curls' bellies in a string groove, ending in served loops seated in nocks cut in
      the tips' edges, rubber
      string stoppers on arms reaching out from under the riser, a big bent-rod D
      stirrup bolted to the riser's nose, a polymer foregrip with flat finger-guard
      shelves under the string's path ("keep your fingers below the rail"), a trigger
      box ~46 mm wide with the string latch's two claws reaching out of its front (they
      drop about a cross pin to let the string go; nothing recoils), an
      anti-dry-fire catch that only lets the latch go with a projectile seated, a bolt
      retention spring pressing the projectile down onto the rail, a tang safety, a
      short rail on the box for the sight with a rear aperture and a front post on the
      riser's nose (this one folds: the blade knocks it flat as it leaves and a spring
      stands it back up), a rope cocker's pulley studs either side of the stock behind
      the box (a heavy bow is spanned with a rope and pulleys, as the 16th-c. bows were
      with a cranequin or a cord bridle), a steel trigger guard, a thumbhole skeleton
      stock whose lower bar rises from the toe and flares into the grip's heel, an
      integral pistol grip with bordered hand checkering (about 20 lines per inch), a
      cheek comb and a rubber butt pad.
    - Medieval and Renaissance steel-prod crossbows (16th c. German hunting crossbows,
      the late-16th c. Wallace Collection crossbow: 690 mm long, a 654 mm steel bow; a
      Spanish c.1540-60 one at the Met: 829 x 546 mm): the prod is spring steel, flat
      and tall in section (wide face to the front), tapering to the tips, blued; the
      iron stirrup at the nose; the walnut tiller.
    - The stonebow / prodd (pellet crossbows): a non-bolt projectile is driven by a
      pusher on the string's centre. Here the string runs UNDER the blade, between the
      lower barrel and two flat rails the blade rides above, and a steel pusher clamped
      on the string's centre serving reaches up between the rails and holds the blade's
      rear edge on a little shelf (the blade is far too wide for a bare string to touch:
      the string's V would cut through it). The blade's front rests on two brass pads
      cantilevered back from the riser, so it is held at three points; it flies over
      the riser, the limbs and the pockets (all kept below its plane).
    - A 260 mm circular saw blade (the common mitre/table-saw size, EN 847-1): 260 x 30
      mm bore, 24 carbide-tipped teeth (ATB rip, positive hook), 3.2 mm kerf on a
      2.4 mm plate, four laser-cut expansion slots ending in round holes; each carbide
      tip a wedge brazed into a seat in the hooked (10 deg) tooth face, flush with the
      tooth's outline, centred on the plate; gullets 9.7 mm deep; here with a riveted
      stabiliser collar (60 mm) either side of the bore.
  References looked at (for looking only, nothing shipped; no photo is used for colour):
    YouTube frames (i.ytimg.com hq1/hq2/hq3/maxres): Excalibur Rev X hands-on (K8sKfJTHjs4,
    PxwHTFom3vw: side, thumbhole stock, scope rail, foregrip wings), Micro 335 (rd6fFCLpNi8:
    riser, limb pockets and bolts, string stoppers on arms, stirrup), "3 reasons" (XGW1epArmV0:
    side three-quarter, barrel ribs, finger guards), TwinStrike (mzpoKv6nQ1g: front
    three-quarter of riser and stirrup), Micro 360TD limb change (-4rQUZaVMOI: straight
    down the nose: riser, pockets, stopper arms, stirrup), Quick-Lock riser (Q1Qhwfid7VY:
    the riser and limbs from the shooter's side), Guardian ADF / Matrix ADF (VbXDuSYe2lQ,
    2p-c5C87q4U: the trigger box, latch, safety), Assassin 420TD assembly (UZuZyc8ZuaQ:
    from above), recurve slow motion (pkTs1dE_gy0: from below the nose, the stirrup),
    cocking (vY4klkfIWeA: side), 16thC hunting crossbow with cranequin (ErQrmmYSWGM: steel
    prod, bridle, tiller, stirrup), Tod's medieval crossbows (zjYQEyC4m10, MMoL_SBD6gw),
    spanning devices (JVVFp9t8Rk4: stirrup and steel prod close up).
    Spec sheets: Excalibur Micro 380 (838 mm long, 635 mm wide uncocked / 527 cocked,
    375 mm power stroke), Excalibur Micro Suppressor (25 in uncocked, 21 in cocked),
    Wallace Collection / Met / Cleveland catalogue entries above.
    Wikimedia Commons (for looking only): File:Recurve_crossbow_with_bolts.jpg (skeleton
    stock, recurve tips), File:Arbalet-001.jpg (recurve limbs, string round the tips,
    stirrup, thumbhole stock).

  Key dimensions modelled (mm; the game frame: x to the right, y up, -z toward the
  muzzle; the string runs at y 0, the rails' top at y 18, the blade's plane at y 30):
    overall 824 long (stirrup tread -511 to butt pad +312.5), 573 wide cocked (limb tips;
    589 braced), 207 tall (sight ring +078 to grip heel -129).
    lower barrel 32 wide at the top, 27 at the bottom, 22 deep (y -30..-8), two milled
    side pockets a side; rails two flat bars 15.5 wide x 8 deep (x 5.5..21) on an 11 mm
    gap, y 10..18, from the riser to the trigger box; riser 64 wide, y -34..+18, z -358
    ..-430, limb pockets 50 tall x 18 thick sleeves; limbs spring steel 40 tall x 8.5
    thick at the pocket, 24 x 5 at the tip, 277 long: out of the pocket 11 deg forward
    of square (braced), bending back to 38 deg, recurved forward through 38 deg over the
    outer 75 mm, the last 42 mm straight with a 1 mm string groove on the belly, nocks
    3 mm deep in both edges 9 mm from the end; string 5 mm, its loops 3.6 mm cord, power
    stroke 288 mm (brace z -346, the string straight across along the tips' bellies, to
    the latch -058); string stoppers 17 dia x 19 rubber on L arms;
    stirrup 10 mm rod, 130 wide, reaching 85 forward; front sight post 3 mm wide, its
    bead at y 52 (above the blade's plane), on a hinge on the riser's nose; foregrip 37
    wide at the top, 30 at the bottom, 55 deep (y -5..-60), its top flaring over the
    hand's length into finger guards 96 across, flat on top 2.3 mm under the string,
    lipped at the edges, their undersides sloping into the body; walnut fore-stock 40 wide
    bedding the barrel and wrapping the trigger box's lower half (51 wide); trigger box 47 wide, y -24..+40, z -46..+72; latch
    claws 5 thick at x 12 a side; pusher 9 wide neck, 24 wide head; blade 260 / 30 bore
    / plate 2.4 / kerf 3.2; stock comb 37 wide x 33 deep, butt 42 x 28, pad 44 x 157,
    lower bar 31 x 24 rising 13 mm from the toe and flaring to 33 deep into the grip's
    heel, grip 29 wide x 46 deep raked 17 deg, thumbhole between grip and comb; trigger
    guard a 12 x 4 steel strap; rope-cocker sheaves 18 dia x 6 on studs at y 22, z 96.

  Parts (each its own object, origin at its real pivot; Godot frame, m):
    sawbow_body      anodized aluminium: lower barrel, rails, riser + pockets, blade rest
                     pads (brass), trigger box, sight rail and rear aperture, the front
                     sight's hinge, stopper arms, limb bolts and screws; blued steel: the
                     trigger guard, the rope cocker's pulley studs (fixed).
    sawbow_stock     walnut: comb, butt, lower spar, pistol grip, fore-stock (fixed).
    sawbow_poly      polymer / rubber: foregrip and finger guards, butt pad, string-stopper
                     bumpers (fixed).
    sawbow_blade     the sawblade (the "mag"): origin at its centre (0, 0.030, -0.200); spins
                     about its own y; the reload takes it away and seats a new one.
    sawbow_limb_r / _l   pivot at the pocket's fulcrum (+-0.046, 0, -0.398): each turns about
                     y to flex; braced (uncocked) the right limb turns +LIMB_REST (tip
                     forward), the left -LIMB_REST. Each carries its string loop.
    sawbow_cable     one straight string segment, unit length from its origin down -z: the
                     game places one where the string leaves each loop (limb_tip(), printed
                     by --tips; it turns with its limb), aims it at the nock and scales z
                     to the distance.
    sawbow_nock      the pusher on the string's centre serving, origin at the string's
                     centre (0, 0, -0.058) cocked: slides along z with the string (brace
                     z ~ -0.345).
    sawbow_latch     the latch claws, pivot on their cross pin (0, 0.006, -0.036): turn about
                     x, claws down (-0.17 rad) to let the string go; shut again when it is
                     drawn back into them.
    sawbow_fsight    the front sight post, pivot on its hinge pin (0, 0.0185, -0.400): turns
                     about x, -1.75 rad (top forward) lies it flat on the riser's nose.
    sawbow_trigger   pivot (0, -0.020, -0.006): turns about x, -0.25 rad at the break.
    sawbow_clip      the blade retainer spring, pivot (0, 0.045, -0.040): turns about x,
                     +0.55 rad lifts its roller off the blade.
    sawbow_adf       the anti-dry-fire feeler, pivot (0.016, 0.034, -0.046): turns about x;
                     it rests on the blade (0); with no blade it drops -0.12 rad and its tail
                     blocks the latch.
    sawbow_stirrup   pivot (0, -0.030, -0.424): turns about x (folds up +, down -).

    python3 tools/blender/sawbow.py [--preview out_dir]   # build, bake, export assets/models/sawbow.glb
    python3 tools/blender/sawbow.py --shapes out_dir      # just the shapes: quick orthographic views
    python3 tools/blender/sawbow.py --tips                # where the string leaves the loops; the brace line
    python3 tools/blender/sawbow.py --fast name           # unbaked copy to assets/models/<name>.glb (hand checks)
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
TO_BL = Matrix.Rotation(math.pi / 2, 4, "X")      # Godot (x, y, z) -> Blender (x, -z, y)

# ---------------------------------------------------------------- the frame (Godot space, m)
SY = 0.0                    # the string's plane
RAIL_T, RAIL_B = 0.018, 0.010
RAIL_X0, RAIL_X1 = 0.0055, 0.021
BL_Y = 0.030                # the blade's mid-plane
BL_C = (0.0, BL_Y, -0.200)  # the blade's centre
BL_R = 0.130                # tooth tips
PLATE = 0.0012              # half the plate (2.4)
KERF = 0.0016               # half the kerf (3.2)
NOCK_Z = -0.058             # the string's centre at the latch (cocked)
BRACE_Z = -0.345            # the string's line at brace
STR_R = 0.0025

P_LIMB_R = (0.046, 0.0, -0.398)
P_LIMB_L = (-0.046, 0.0, -0.398)
P_NOCK = (0.0, SY, NOCK_Z)
P_LATCH = (0.0, 0.006, -0.036)       # the latch's cross pin (the claws turn down about it to let the string go)
P_FSIGHT = (0.0, 0.0185, -0.400)     # the front sight post's hinge pin on the riser's nose

# the limbs: each is shaped braced (heading phi, back from +x, along its length s) and
# modelled cocked, i.e. turned back LIMB_REST about its pocket's pivot
LIMB_REST = 0.136
L_PHI0, L_PHIM = -0.20, 0.66                 # braced heading at the root; at the start of the recurve
L_S1, L_S2, L_S3, L_TIP = 0.030, 0.160, 0.235, 0.042   # bend from s1 to s2, recurve s2..s3 (75 mm, 38 deg), straight tip 42 mm
L_S = L_S3 + L_TIP
L_NOCK = L_S - 0.009                         # the string nocks across the tip's edges
P_TRIG = (0.0, -0.020, -0.006)
P_CLIP = (0.0, 0.045, -0.040)
P_ADF = (0.016, 0.034, -0.046)
P_STIR = (0.0, -0.030, -0.424)


# ---------------------------------------------------------------- meshes, in Godot space (helpers as in helios.py)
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
    rx = r if rx is None else rx
    return [(cx + rx * math.sin(math.tau * i / n), cy + r * math.cos(math.tau * i / n)) for i in range(n)]


def rrect(hwt, hwb, yt, yb, rt, rb, nf=2, nc=4, ns=2, cx=0.0, bow=0.0):
    """A rounded section: half-width hwt at the top, hwb at the bottom, corner radii rt / rb,
    from the top centre toward +x."""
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


def lathe(name, prof, n, cx=0.0, cy=0.0, closed=False):
    """Turned round the axis along z through (cx, cy): prof [(z, r)]."""
    return loft(name, [at_z(circ(cx, cy, r, n), z) for z, r in prof], closed=closed)


def lathe_x(name, prof, n, cy, cz):
    """Turned round an axis across the gun (along x) through (y cy, z cz): prof [(x, r)]."""
    o = lathe(name, prof, n, 0.0, 0.0)
    o.data.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
    o.data.transform(Matrix.Translation((0.0, cy, cz)))
    return o


def lathe_y(name, prof, n, cx, cz):
    """Turned round a vertical axis through (x cx, z cz): prof [(y, r)]."""
    o = lathe(name, prof, n, 0.0, 0.0)
    o.data.transform(Matrix.Rotation(-math.pi / 2, 4, "X"))          # z -> y
    o.data.transform(Matrix.Translation((cx, 0.0, cz)))
    return o


def prism(name, pts, x0, x1):
    """A side outline [(z, y)] made solid from x0 to x1."""
    n = len(pts)
    verts = [(x0, y, z) for z, y in pts] + [(x1, y, z) for z, y in pts]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return obj(name, verts, faces)


def plan_prism(name, pts, y0, y1):
    """A plan outline [(x, z)] made solid from y0 to y1."""
    n = len(pts)
    verts = [(x, y0, z) for x, z in pts] + [(x, y1, z) for x, z in pts]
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
    return lathe_y(name, [(y0, r), (y1, r)], n, x, z)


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


def resample_open(pts, n):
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
        out.append(tuple(a[j] + (b[j] - a[j]) * t for j in range(len(a))))
    return out


def spline(pts, samples):
    """A smooth (Catmull-Rom) open path through 2D/3D points, `samples` steps per span."""
    P = [Vector(p) for p in pts]
    out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(samples):
            t = k / samples
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1])
    return [tuple(v) for v in out]


def curve(keys):
    """A smooth, monotone curve through [(x, y)] (Fritsch-Carlson)."""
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
    """Carve the cutters out of o: all at once when that is sound, otherwise one by one."""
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


def sweepv(name, path, hws, hts, n=12, e=2.6, x=0.0, closed=False, caps=True):
    """A path [(z, y)] in the gun's plane swept with a rounded (superellipse) section whose
    half-width across (x) and half-thickness in the plane vary along it (hws, hts: one per
    point, or a single value)."""
    m = len(path)
    hws = hws if isinstance(hws, (list, tuple)) else [hws] * m
    hts = hts if isinstance(hts, (list, tuple)) else [hts] * m
    rings = []
    for i in range(m):
        if closed:
            a, p, b = Vector(path[i - 1]), Vector(path[i]), Vector(path[(i + 1) % m])
        else:
            a, p, b = Vector(path[max(i - 1, 0)]), Vector(path[i]), Vector(path[min(i + 1, m - 1)])
        t = (b - a).normalized()
        nrm = Vector((-t.y, t.x))
        ring = []
        for k in range(n):
            th = math.tau * k / n
            c, sn = math.cos(th), math.sin(th)
            u = math.copysign(abs(c) ** (2 / e), c) * hts[i]
            w = math.copysign(abs(sn) ** (2 / e), sn) * hws[i]
            q = p + nrm * u
            ring.append((x + w, q.y, q.x))
        rings.append(ring)
    return loft(name, rings, cap0=caps, cap1=caps, closed=closed)


def tube3(name, pts, r, n=10, samples=8):
    """A round tube along a smooth path through 3D points; returns (object, sampled path)."""
    S = [Vector(p) for p in spline(pts, samples)] if samples > 1 else [Vector(p) for p in pts]
    rings = []
    ref = Vector((0.0, 1.0, 0.0))
    for i, p in enumerate(S):
        t = (S[min(i + 1, len(S) - 1)] - S[max(i - 1, 0)]).normalized()
        if abs(t.dot(ref)) > 0.95:
            ref = Vector((1.0, 0.0, 0.0))
        u = (ref - t * ref.dot(t)).normalized()
        ref = u
        v = t.cross(u)
        rings.append([tuple(p + (u * math.cos(a) + v * math.sin(a)) * r) for a in [math.tau * j / n for j in range(n)]])
    return loft(name, rings), S


def ring_x(name, cy, cz, r0, r1, x0, x1, n):
    return lathe_x(name, [(x0, r0), (x0, r1), (x1, r1), (x1, r0)], n, cy, cz)


def stadium(a0, a1, b0, b1, n=3):
    r = 0.5 * min(a1 - a0, b1 - b0) * 0.98
    return fillet([(a0, b0), (a1, b0), (a1, b1), (a0, b1)], r, n)


def screw_x(name, y, z, sx, xs, hi, r=0.0026):
    """A socket-head cap screw on a side face (head out along sx from xs)."""
    n = 16 if hi else 8
    h = lathe_x(name, [(xs - sx * 0.0005, r), (xs + sx * 0.0016, r), (xs + sx * 0.0020, r * 0.85)], n, y, z)
    if hi:
        cut(h, [lathe_x(name + "_hex", [(xs + sx * 0.0008, r * 0.45), (xs + sx * 0.0030, r * 0.45)], 6, y, z)])
    return h


def pin_x(name, y, z, xs, r=0.0018, hi=False):
    """A cross pin's end, flush-ish with a side face."""
    return cyl_x(name, y, z, r, -xs - 0.0004, xs + 0.0004, 12 if hi else 8)


# ---------------------------------------------------------------- lower barrel, rails, riser
BAR_Z0, BAR_Z1 = -0.362, -0.040


def barrel_sec(n):
    return resample(rrect(0.0160, 0.0135, -0.0080, -0.0300, 0.0025, 0.0045, 2, 3, 3), n)


def barrel_parts(hi):
    n = 28 if hi else 18
    sec = barrel_sec(n)
    o = loft("barrel", [at_z(sec, BAR_Z0), at_z(sec, BAR_Z1)])
    cut(o, [box("lchan", -0.0165, 0.0165, -0.0215, 0.002, -0.082, -0.030)])      # the latch claws' channel in front of the box
    # (behind the foregrip the barrel is bedded in the stock's fore-end)
    # the rails: two flat bars the blade rides above, an 11 mm gap for the pusher between them
    out = [o]
    for sx in (-1, 1):
        sec_r = [(sx * x, y) for x, y in fillet([(RAIL_X0, RAIL_B), (RAIL_X1, RAIL_B), (RAIL_X1, RAIL_T - 0.0022),
                                                  (RAIL_X1 - 0.0022, RAIL_T), (RAIL_X0, RAIL_T)],
                                                 [0.0006, 0.0008, 0.0008, 0.0008, 0.0006], 2 if hi else 1)]
        if sx < 0:
            sec_r = list(reversed(sec_r))
        out.append(loft("rail", [at_z(sec_r, -0.364), at_z(sec_r, -0.042)]))
        # the rail's posts down onto the barrel at both ends (clamped at the riser and the box)
    if hi:
        for o2 in out[1:]:
            bev(o2, 0.0004, 1, 40)
    return out


RISER_Z0, RISER_Z1 = -0.430, -0.356


def riser_sec(z, n):
    """The riser block in section: full height at the back, its nose sloping."""
    zn = smoothstep(RISER_Z0, RISER_Z0 + 0.030, z)
    top = 0.0060 + 0.0120 * zn
    bot = -0.0340 + 0.0040 * (1 - zn)
    hw = 0.0270 + 0.0050 * zn
    return resample(rrect(hw, hw - 0.002, top, bot, 0.0040, 0.0060, 2, 3, 3), n)


def limb_dir(sx):
    """The limb root's direction in plan (x, z) from the pocket (cocked): outward, a little forward."""
    h = L_PHI0 + LIMB_REST
    return Vector((sx * math.cos(h), math.sin(h)))


def pocket(hi, sx):
    """A limb pocket: a steel-lined sleeve round the limb's root, square to the limb, with
    the limb bolt through its front face."""
    d = limb_dir(sx)
    nrm = Vector((-d.y, d.x)) * sx          # in plan, toward the muzzle side (-z) for both
    if nrm.y > 0:
        nrm = -nrm
    c0 = Vector((P_LIMB_R[0] * sx, P_LIMB_R[2])) - d * 0.016
    L = 0.044
    out = []
    n = 24 if hi else 14
    rings = []
    for s, hh, tt in ((-0.004, 0.0255, 0.0125), (L * 0.55, 0.0255, 0.0120), (L * 0.92, 0.0245, 0.0108), (L, 0.0228, 0.0096)):
        sec = resample(rrect(tt, tt, hh, -hh, 0.0055, 0.0055, 2, 3, 3), n)          # (across the limb, y)
        c = c0 + d * s
        rings.append([(c.x + nrm.x * a, y, c.y + nrm.y * a) for a, y in sec])
    o = loft("pocket", rings)
    # the limb's slot through it (open to the outside)
    hole = []
    for s in (0.006, L + 0.01):
        c = c0 + d * s
        hole.append([(c.x + nrm.x * a, y, c.y + nrm.y * a) for a, y in
                     resample(rrect(0.0048, 0.0048, 0.0205, -0.0205, 0.0015, 0.0015, 1, 2, 2), 12)])
    cut(o, [loft("pslot", hole)])
    out.append(o)
    # limb bolt: a socket cap screw through the front face, on the pocket's middle
    bc = c0 + d * (L * 0.62)
    face = bc + nrm * 0.0110
    head = lathe("lbolt", [(0.0, 0.0068), (0.0042, 0.0068), (0.0050, 0.0058)], 20 if hi else 10)
    if hi:
        cut(head, [lathe("lbhex", [(0.002, 0.0028), (0.006, 0.0028)], 6)])
    # aim its axis (+z of the lathe) along nrm
    head.data.transform(Matrix.Rotation(math.atan2(nrm.x, nrm.y), 4, "Y"))
    head.data.transform(Matrix.Translation((face.x, 0.0, face.y)))
    out.append(head)
    return out


def riser_parts(hi):
    n = 28 if hi else 18
    zs = [RISER_Z0, RISER_Z0 + 0.003, RISER_Z0 + 0.010, RISER_Z0 + 0.020, RISER_Z0 + 0.030, RISER_Z1 - 0.004, RISER_Z1]
    rings = []
    for z in zs:
        k = 0.94 if z in (RISER_Z0, RISER_Z1) else 1.0
        sec = riser_sec(z, n)
        rings.append(at_z([(x * k, -0.014 + (y + 0.014) * k) for x, y in sec], z))
    r = loft("riser", rings)
    # a lightening window through the nose, the stirrup's lugs below it
    cut(r, [prism("rwin", stadium(-0.418, -0.392, -0.022, -0.008, 4 if hi else 2), -0.04, 0.04)])
    out = [r]
    for sx in (-1, 1):
        out += pocket(hi, sx)
        # the stirrup's lug, either side of the nose
        out.append(prism("lug", fillet([(-0.432, -0.024), (-0.416, -0.024), (-0.416, -0.036), (-0.428, -0.040), (-0.436, -0.034)],
                                       0.002, 2 if hi else 1), sx * 0.0215, sx * 0.0275))
        # the string stopper's arm: out from under the riser, then up behind the limb
        dz = stop_dz()
        arm_pts = [(sx * 0.024, -0.030, -0.372), (sx * 0.055, -0.031, -0.368 + dz * 0.5), (sx * 0.078, -0.029, -0.362 + dz),
                   (sx * 0.085, -0.020, -0.360 + dz), (sx * 0.085, -0.010, -0.360 + dz)]
        a, _ = tube3("sarm", arm_pts, 0.0042, 12 if hi else 7, 4 if hi else 2)
        out.append(a)
    # the front sight's hinge: two ears on the riser's nose, the pin through them
    for sx in (-1, 1):
        out.append(prism("fear", fillet([(-0.4068, 0.0130), (-0.3932, 0.0170), (-0.3950, 0.0228), (-0.4050, 0.0228)], 0.0012,
                                        2 if hi else 1), sx * 0.0036, sx * 0.0064))
    out.append(cyl_x("fpin", P_FSIGHT[1], P_FSIGHT[2], 0.0012, -0.0068, 0.0068, 10 if hi else 6))
    return out


def rest_pads(hi):
    out = []
    for sx in (-1, 1):
        x0, x1 = sx * 0.0135, sx * 0.0300
        pts = fillet([(-0.362, RAIL_T), (-0.316, RAIL_T), (-0.316, 0.0262), (-0.322, 0.0285), (-0.362, 0.0285), (-0.372, 0.0230)],
                     [0.001, 0.0008, 0.0015, 0.004, 0.002, 0.002], 3 if hi else 1)
        o = prism("pad", pts, min(x0, x1), max(x0, x1))
        if hi:
            bev(o, 0.0005, 1, 40)
        out.append(o)
    return out


# ---------------------------------------------------------------- the trigger box, sight, safety
BOX_Z0, BOX_Z1 = -0.046, 0.072
BOX_T, BOX_B = 0.040, -0.024
BOX_HW = 0.0235


def box_sec(n):
    pts = [(0.0, BOX_T), (BOX_HW - 0.005, BOX_T), (BOX_HW, BOX_T - 0.005), (BOX_HW, BOX_B + 0.003), (BOX_HW - 0.003, BOX_B),
           (-(BOX_HW - 0.003), BOX_B), (-BOX_HW, BOX_B + 0.003), (-BOX_HW, BOX_T - 0.005), (-(BOX_HW - 0.005), BOX_T)]
    return resample(fillet(pts, [0, 0.0015, 0.0015, 0.0012, 0.0012, 0.0012, 0.0012, 0.0015, 0.0015], 2), n)


def box_parts(hi):
    n = 36 if hi else 22
    sec = box_sec(n)
    zs = [BOX_Z0, BOX_Z0 + 0.002, BOX_Z1 - 0.004, BOX_Z1]
    ks = [0.93, 1.0, 1.0, 0.95]
    o = loft("tbox", [at_z([(x * k, 0.008 + (y - 0.008) * k) for x, y in sec], z) for z, k in zip(zs, ks)])
    cs = [box("claw_slot", -0.0185, 0.0185, -0.0145, 0.0090, BOX_Z0 - 0.01, BOX_Z0 + 0.012),      # the latch's mouth
          box("trig_slot", -0.0035, 0.0035, BOX_B - 0.01, BOX_B + 0.006, -0.012, 0.012)]           # the trigger's slot
    for sx in (-1, 1):            # recessed side panels (above the stock's wood)
        cs.append(prism("panel", stadium(-0.034, 0.060, 0.0085, 0.0310, 4 if hi else 2), sx * (BOX_HW - 0.0010), sx * (BOX_HW + 0.01)))
    cut(o, cs)
    out = [o]
    for sx in (-1, 1):            # the latch and trigger pins and the box screws on the panels
        for y, z in ((P_LATCH[1], P_LATCH[2]), (0.0140, 0.004), (0.0150, 0.034)):      # the latch pin, the sear's, the trigger's
            out.append(cyl_x("pin", y, z, 0.0022 if z != 0.034 else 0.0018, sx * (BOX_HW - 0.0012), sx * (BOX_HW + 0.0004), 12 if hi else 8))
        for y, z in ((0.0250, -0.020), (0.0250, 0.052)):
            out.append(screw_x("bscrew", y, z, sx, sx * (BOX_HW - 0.0010), hi, 0.0022))
    # the sight rail on top: 21 wide, slotted
    rail = loft("srail", [at_z(resample(fillet([(0.0, 0.0465), (0.0090, 0.0465), (0.0106, 0.0445), (0.0106, BOX_T - 0.001),
                                                 (-0.0106, BOX_T - 0.001), (-0.0106, 0.0445), (-0.0090, 0.0465)], 0.0006, 2), 16), z)
                          for z in (-0.030, 0.062)])
    cut(rail, [box("rslot", -0.02, 0.02, 0.0425, 0.05, -0.026 + 0.010 * k, -0.026 + 0.010 * k + 0.0052) for k in range(9)])
    out.append(rail)
    # the rear aperture sight: a base block, two ears, the ring
    out.append(box("sbase", -0.0110, 0.0110, 0.0460, 0.0525, 0.030, 0.050))
    out.append(lathe("sring", [(0.038, 0.0040), (0.038, 0.0082), (0.042, 0.0082), (0.042, 0.0040)], 24 if hi else 14, 0.0, 0.0660,
                     closed=True))
    for sx in (-1, 1):
        out.append(prism("sear", fillet([(0.033, 0.0525), (0.047, 0.0525), (0.0445, 0.0740), (0.0355, 0.0740)], 0.0015, 2 if hi else 1),
                         sx * 0.0072, sx * 0.0108))
    out.append(cyl_x("swind", 0.0590, 0.040, 0.0035, 0.0108, 0.0160, 14 if hi else 8))        # windage knob, right
    # the tang safety on top at the back, and its ambidextrous lever on the right
    out.append(prism("safety", fillet([(0.055, BOX_T - 0.001), (0.069, BOX_T - 0.001), (0.068, BOX_T + 0.006), (0.058, BOX_T + 0.007)],
                                      0.0015, 2 if hi else 1), -0.0060, 0.0060))
    out.append(prism("saflev", fillet([(0.046, 0.016), (0.058, 0.016), (0.060, 0.026), (0.050, 0.028)], 0.002, 2 if hi else 1),
                     BOX_HW - 0.0005, BOX_HW + 0.0035))
    # the retainer spring's hinge block and the ADF's boss at the box's front top
    for sx in (-1, 1):
        out.append(prism("hinge", fillet([(-0.047, BOX_T - 0.002), (-0.033, BOX_T - 0.002), (-0.036, 0.0485), (-0.044, 0.0490)], 0.0012,
                                         2 if hi else 1), sx * 0.0080, sx * 0.0110))
    out.append(cyl_x("adfboss", P_ADF[1], P_ADF[2], 0.0045, 0.0198, 0.0235, 16 if hi else 10))
    return out


# ---------------------------------------------------------------- polymer: foregrip, finger guards, pad, bumpers
FG_BOT = -0.0600             # the foregrip's underside (55 deep: the support hand's fingers wrap its sides under the guards)


def foregrip_sec(z, n):
    """The foregrip in section at z: a rounded body 37 wide at the top and 30 at the bottom, 55
    deep, under the barrel; over the hand's length its top flares out into the finger guards,
    flat on top 2.3 mm under the string's path and 96 mm across, with a lip down their edges
    and a sloping underside that meets the body's sides in a fillet, so the fingers wrapping
    up the body stop under them."""
    groove = 0.0020 * max(0.0, math.cos(math.tau * (z + 0.330) / 0.024)) * smoothstep(-0.330, -0.318, z) * (1 - smoothstep(-0.236, -0.226, z))
    bot = FG_BOT + groove + 0.0050 * smoothstep(-0.240, -0.212, z)
    w = smoothstep(-0.333, -0.305, z) * (1 - smoothstep(-0.251, -0.223, z))
    wx = 0.0185 + 0.0295 * w
    top = -0.0048
    right = [(0.0, top), (wx - 0.0042 * w - 0.0006, top), (wx, top - 0.0036 * w - 0.0004), (wx, top - 0.0098 * w - 0.0008),
             (wx - 0.0046 * w - 0.0004, top - 0.0118 * w - 0.0011), (0.0185 + 0.0042 * w + 0.0003, -0.0185 - 0.0075 * w),
             (0.0185, -0.0345), (0.0150, bot + 0.0100), (0.0, bot)]
    rr = [0.0, 0.0010 + 0.0020 * w, 0.0012, 0.0008 + 0.0010 * w, 0.0010, 0.0010 + 0.0050 * w, 0.0030, 0.0080, 0.0]
    loop = right + [(-x, y) for x, y in reversed(right[1:-1])]
    loop = fillet(loop, rr + list(reversed(rr[1:-1])), 3)
    return resample(loop, n)


def foregrip(hi):
    n = 56 if hi else 30
    z0, z1 = -0.336, -0.212
    zs = stations(z0, z1, 0.004 if hi else 0.0085, [(-0.336, -0.300, 0.003 if hi else 0.006), (-0.256, -0.212, 0.003 if hi else 0.006)])
    rings = []
    for z in zs:
        e = min(z - z0, z1 - z)
        k = 1.0 - max(0.0, 0.008 - e) / 0.008 * 0.14
        rings.append(at_z([(x * k, -0.032 + (y + 0.032) * k) for x, y in foregrip_sec(z, n)], z))
    return [loft("foregrip", rings)]


def butt_pad(hi):
    n = 32 if hi else 20
    sec = resample(rrect(0.0220, 0.0220, 0.0240, -0.1330, 0.0100, 0.0120, 2, 5, 3), n)
    zs = [0.2970, 0.3080, 0.3110, 0.3125]
    ks = [1.0, 1.0, 0.975, 0.93]
    return loft("pad", [at_z([(x * k, -0.054 + (y + 0.054) * k) for x, y in sec], z) for z, k in zip(zs, ks)])


def brace_z():
    """The string's line braced: the limbs turned forward LIMB_REST, the string straight across
    from loop to loop (along the tips' bellies)."""
    j = limb_tip(1)
    return _rotp((j[0], j[2]), LIMB_REST)[1]


def stop_dz():
    """How far the string stoppers sit from where they were drawn (their faces at -0.3474): the
    braced string rests against them."""
    return brace_z() - STR_R - (-0.3474)


def bumpers(hi):
    out = []
    dz = stop_dz()
    for sx in (-1, 1):
        prof = [(z + dz, r) for z, r in [(-0.3665, 0.0060), (-0.3660, 0.0082), (-0.3640, 0.0086), (-0.3500, 0.0086), (-0.3480, 0.0080),
                                          (-0.3474, 0.0050)]]
        out.append(lathe("bumper", prof, 20 if hi else 12, sx * 0.085, SY))
    return out


# ---------------------------------------------------------------- the walnut stock
RAKE = 0.30
GH = Vector((0.0, -0.075, 0.045))            # the right hand's spot on the grip's axis
GD = Vector((0.0, -math.cos(RAKE), math.sin(RAKE)))      # down the grip
GF = Vector((0.0, -math.sin(RAKE), -math.cos(RAKE)))     # toward the muzzle, square to the grip


def grip_part(hi):
    n = 40 if hi else 22
    ss = stations(-0.056, 0.050, 0.002 if hi else 0.006) + [0.0525, 0.0545, 0.0560]
    e = 2.4
    rings = []
    for s in ss:
        win = smoothstep(-0.026, -0.016, s) * (1.0 - smoothstep(0.036, 0.046, s))
        groove = 0.0022 * math.cos(math.tau * (s + 0.006) / 0.0215) * win
        front = 0.0200 - groove
        back = 0.0255 + 0.0024 * math.exp(-((s - 0.012) / 0.020) ** 2)            # the palm swell
        hw = 0.0140 + 0.0008 * smoothstep(-0.03, 0.0, s)
        fl = smoothstep(0.040, 0.052, s) * 0.0030                                  # the flared heel
        front += fl
        back += fl
        hw += fl * 0.6
        k = {0.0525: 0.97, 0.0545: 0.88, 0.0560: 0.66}.get(round(s, 4), 1.0)
        c = GH + GD * s
        ring = []
        for i in range(n):
            th = math.tau * i / n
            cs, sn = math.cos(th), math.sin(th)
            ext = front if cs >= 0 else back
            a = math.copysign(abs(cs) ** (2 / e), cs) * ext
            w = hw * (0.84 + 0.16 * (1 - cs) * 0.5)
            b = math.copysign(abs(sn) ** (2 / e), sn) * w
            ring.append(tuple(c + GF * (a * k) + Vector((b * k, 0.0, 0.0))))
        rings.append(ring)
    return loft("grip", rings)


def stock_parts(hi):
    out = [grip_part(hi)]
    # the frame: comb back to the heel, down the butt to the toe, the lower spar rising a little
    # forward from the toe and flaring into the grip's heel (its end buried in the grip)
    ctrl = [(0.060, 0.0285), (0.110, 0.0280), (0.180, 0.0250), (0.250, 0.0205), (0.2815, 0.0130), (0.2870, -0.0050),
            (0.2870, -0.0700), (0.2850, -0.1100), (0.2700, -0.1205), (0.2200, -0.1190), (0.1600, -0.1155), (0.1150, -0.1105),
            (0.0880, -0.1075), (0.0640, -0.1085)]
    path = spline(ctrl, 4 if hi else 2)
    path = resample_open(path, 72 if hi else 40)
    # half width (x) and half thickness in the plane along the frame (u: 0 at the comb's nose, 1
    # at the spar's end): comb 37 x 33, butt 42 x 28, spar 31 x 24, flaring to 33 deep at the grip
    L = len(path)
    hws, hts = [], []
    acc = [0.0]
    for i in range(1, L):
        acc.append(acc[-1] + math.dist(path[i - 1], path[i]))
    f = curve([(0.0, 0.0185), (0.35, 0.0190), (0.45, 0.0210), (0.64, 0.0210), (0.74, 0.0160), (0.88, 0.0152), (0.95, 0.0142), (1.0, 0.0125)])
    g = curve([(0.0, 0.0165), (0.30, 0.0158), (0.44, 0.0140), (0.64, 0.0140), (0.74, 0.0120), (0.84, 0.0122), (0.93, 0.0165),
               (1.0, 0.0110)])
    for s_ in acc:
        hws.append(f(s_ / acc[-1]))
        hts.append(g(s_ / acc[-1]))
    o = sweepv("frame", path, hws, hts, 20 if hi else 12, 2.7)
    out.append(o)
    # the comb's nose into the box's back
    out.append(loft("nose", [at_z(resample(rrect(0.0185, 0.0190, 0.0375, -0.0300, 0.008, 0.004, 2, 3, 3), 20 if hi else 14), z)
                             for z in (0.068, 0.090)]))
    # the fore-stock: beds the barrel from the foregrip back and wraps the trigger box's lower half
    n = 26 if hi else 16
    zs = [-0.2140, -0.2110, -0.2040, -0.150, -0.080, -0.060, -0.052, -0.046, 0.000, 0.060, 0.072, 0.080]
    rings = []
    for z in zs:
        t = smoothstep(-0.062, -0.046, z)
        hw = 0.0200 + 0.0055 * t
        top = -0.0040 + 0.0085 * t
        bot = -0.0345 + 0.0030 * t
        k = {-0.2140: 0.92, -0.2110: 0.97}.get(z, 1.0)
        sec = resample(rrect(hw * k, (hw - 0.0025) * k, top, bot, 0.0025, 0.0095, 2, 3, 3), n)
        rings.append(at_z(sec, z))
    fs = loft("forestock", rings)
    cut(fs, [box("tslot", -0.0045, 0.0045, -0.045, -0.015, -0.014, 0.014),
             box("lchan", -0.0165, 0.0165, -0.0215, 0.010, -0.082, -0.0435)])          # the latch claws' channel
    out.append(fs)
    return out


def guard_parts(hi):
    """The trigger guard: a blued steel strap 12 wide x 4 thick, screwed under the fore-stock in
    front of the trigger, round under it and back into the grip's front strap."""
    gpath = spline([(-0.040, -0.0310), (-0.040, -0.042), (-0.029, -0.0555), (-0.004, -0.0610), (0.022, -0.0580),
                    (0.036, -0.0520)], 5 if hi else 3)
    out = [sweepv("guard", gpath, 0.0060, 0.0020, 16 if hi else 10, 5.0)]
    out.append(lathe_y("gscrew", [(-0.0335, 0.0026), (-0.0305, 0.0026), (-0.0300, 0.0020)], 12 if hi else 8, 0.0, -0.040))
    return out


def cocking_parts(hi):
    """The rope cocker's two pulley studs, one each side of the stock behind the trigger box: an
    oval steel escutcheon screwed to the wood, an axle, a grooved sheave the cocking rope runs
    round (its hooks catch the string either side of the pusher), a domed nut."""
    out = []
    y, z = 0.0225, 0.0960
    for sx in (-1, 1):
        x0 = sx * 0.0186
        plate = loft("esc", [[(x0 + sx * dx, y + 0.0090 * math.cos(a), z + 0.0130 * math.sin(a)) for a in
                              [math.tau * i / (20 if hi else 12) for i in range(20 if hi else 12)]] for dx in (-0.0010, 0.0016)])
        out.append(plate)
        out.append(lathe_x("axle", [(x0, 0.0030), (x0 + sx * 0.0120, 0.0030)], 12 if hi else 8, y, z))
        # the sheave: a groove round its rim (18 dia, 6 wide)
        lo_, hi_ = sorted((x0 + sx * 0.0030, x0 + sx * 0.0090))
        w = hi_ - lo_
        prof = [(lo_, 0.0035), (lo_, 0.0090), (lo_ + w * 0.25, 0.0090), (lo_ + w * 0.5, 0.0068), (hi_ - w * 0.25, 0.0090), (hi_, 0.0090),
                (hi_, 0.0035)]
        out.append(lathe_x("sheave", prof, 24 if hi else 14, y, z))
        nlo, nhi = sorted((x0 + sx * 0.0112, x0 + sx * 0.0142))
        out.append(lathe_x("anut", [(nlo, 0.0042), (nhi, 0.0042)], 6, y, z))
        d0 = x0 + sx * 0.0142
        out.append(lathe_x("adome", [(d0, 0.0036), (d0 + sx * 0.0012, 0.0030), (d0 + sx * 0.0020, 0.0017), (d0 + sx * 0.0023, 0.0003)],
                           12 if hi else 8, y, z))
        for dz in (-0.0090, 0.0090):
            out.append(screw_x("escrew", y, z + dz, sx, x0 + sx * 0.0016, hi, 0.0016))
    return out


# ---------------------------------------------------------------- the limbs (spring steel), and where the string leaves them
def _rotp(p, a):
    """A plan point (x, z) turned about the right limb's pivot by a (Godot rotation.y)."""
    dx, dz = p[0] - P_LIMB_R[0], p[1] - P_LIMB_R[2]
    return (P_LIMB_R[0] + dx * math.cos(a) + dz * math.sin(a), P_LIMB_R[2] - dx * math.sin(a) + dz * math.cos(a))


def limb_heading(s):
    """The right limb's heading braced (radians back from +x) at s along it: straight out of
    the pocket (a little forward), bending back to 38 deg, then the recurve brings it round
    forward again to lie square across the gun, the last 42 mm straight (the braced string
    lies along that straight tip's belly)."""
    if s < L_S2:
        return L_PHI0 + (L_PHIM - L_PHI0) * smoothstep(L_S1, L_S2, s)
    return L_PHIM * (1.0 - smoothstep(L_S2, L_S3, s))


_LINE = []


def limb_line():
    """The right limb's centreline [(x, z, s)] as modelled (cocked), from inside the pocket."""
    if not _LINE:
        n = 1200
        x, z = _rotp((0.034, -0.3975), LIMB_REST)
        pts = [(x, z, 0.0)]
        for i in range(n):
            ph = limb_heading((i + 0.5) / n * L_S)
            x += math.cos(ph) * L_S / n
            z += math.sin(ph) * L_S / n
            pts.append((x, z, (i + 1) / n * L_S))
        _LINE.extend((*_rotp((x, z), -LIMB_REST), s) for x, z, s in pts)
    return _LINE


def limb_at(s, sx=1):
    """(point, outward tangent, belly normal) of the limb's centreline at s, in plan (x, z)."""
    L = limb_line()
    i = min(max(int(s / L_S * (len(L) - 1)), 1), len(L) - 2)
    p = Vector((L[i][0] * sx, L[i][1]))
    t = Vector(((L[i + 1][0] - L[i - 1][0]) * sx, L[i + 1][1] - L[i - 1][1])).normalized()
    bel = Vector((-t.y, t.x)) * sx              # the belly: the side toward the shooter
    return p, t, bel


def limb_size(s):
    """Half height (y) and half thickness of the limb at s: 40 x 8.5 at the pocket, 24 x 5 at the
    tip, the string's nocks cut 3 mm into both edges near the end, the end rounded."""
    u = s / L_S
    hh = 0.0200 - 0.0080 * smoothstep(0.08, 1.0, u)
    ht = 0.00425 - 0.0017 * smoothstep(0.05, 0.95, u)
    hh -= 0.0030 * math.exp(-((s - L_NOCK) / 0.0022) ** 2)
    e = (s - (L_S - 0.004)) / 0.004
    if e > 0:
        hh *= 1 - 0.30 * e * e
        ht *= 1 - 0.15 * e * e
    return hh, ht


def limb_part(hi, sx):
    """A spring-steel limb: rounded-rectangle section (tall, thin), tapering in height and
    thickness, recurved at the tip, a string groove along the tip's belly and the nocks."""
    ss = stations(0.0, L_S, 0.0035 if hi else 0.0085,
                  [(L_S2 - 0.01, L_S3 + 0.01, 0.0025 if hi else 0.0060), (L_NOCK - 0.008, L_S, 0.0012 if hi else 0.0030)])
    n = 32 if hi else 12
    e = 4.0
    rings = []
    for s in ss:
        p, t, bel = limb_at(s, sx)
        hh, ht = limb_size(s)
        g = 0.0011 * smoothstep(L_S3 - 0.020, L_S3, s) * (1 - smoothstep(L_NOCK - 0.004, L_NOCK, s))
        ring = []
        for k in range(n):
            th = math.tau * k / n
            c, sn = math.cos(th), math.sin(th)
            yy = math.copysign(abs(c) ** (2 / e), c) * hh
            ww = math.copysign(abs(sn) ** (2 / e), sn) * ht
            if ww > 0:                                   # the string groove on the belly
                ww -= g * math.exp(-(yy / 0.0030) ** 2)
            q = p + bel * ww
            ring.append((q.x, SY + yy, q.y))
        rings.append(ring)
    return loft("limb", rings)


def limb_tip(sx):
    """Where the string leaves its loop (the loop's legs join it), on the tip's belly, cocked."""
    p, t, bel = limb_at(L_NOCK, sx)
    hh, ht = limb_size(L_S3 + 0.01)
    q = p - t * 0.017 + bel * (ht + STR_R - 0.0008)       # (lying in the string groove)
    return (q.x, SY, q.y)


def string_loop(hi, sx):
    """The string's end: a served loop round the limb tip, seated in the nocks on its top and
    bottom edges and passing round its front face; its legs join the string on the belly."""
    p, t, bel = limb_at(L_NOCK, sx)
    hh, ht = limb_size(L_NOCK)
    r = 0.0018

    def P(dt, db, y):
        q = p + t * dt + bel * db
        return (q.x, SY + y, q.y)
    j = limb_tip(sx)
    pts = [j, P(-0.0085, ht + 0.0019, 0.0050), P(-0.0015, ht + 0.0014, hh - 0.0004), P(0.0, 0.0, hh + r * 0.95),
           P(-0.0015, -ht - 0.0014, hh - 0.0004), P(-0.002, -ht - r, 0.0), P(-0.0015, -ht - 0.0014, -hh + 0.0004),
           P(0.0, 0.0, -hh - r * 0.95), P(-0.0015, ht + 0.0014, -hh + 0.0004), P(-0.0085, ht + 0.0019, -0.0050), j]
    loop, _ = tube3("sloop", pts, r, 10 if hi else 6, 6 if hi else 3)
    # the end's serving where the legs join the string, along the tip's belly
    jj = Vector((j[0], j[2]))
    a, b = jj - t * 0.011, jj + t * 0.004
    serve, _ = tube3("sserve", [(a.x, SY, a.y), (b.x, SY, b.y)], STR_R + 0.0006, 12 if hi else 8, 1)
    return [loop, serve]


# ---------------------------------------------------------------- the moving parts
def cable_part(hi):
    """A unit length of string along -z from the origin (the game aims and stretches it)."""
    n = 10 if hi else 6
    return lathe("cable", [(0.0, STR_R), (-1.0, STR_R)], n)


def nock_part(hi):
    """The pusher clamped on the string's centre serving: a neck up between the rails, a head
    above them with the shelf the blade's rear edge sits on and the lip behind it."""
    out = []
    z = NOCK_Z
    # the centre serving over the string, 60 mm
    out.append(cyl_x("serving", SY, z, STR_R + 0.0005, -0.030, 0.030, 12 if hi else 8))
    # clamp body round the string (behind the rails' gap) and the neck
    body = prism("pbody", fillet([(z + 0.0035, -0.0060), (z - 0.016, -0.0060), (z - 0.016, 0.0185), (z - 0.0045, 0.0185),
                                  (z + 0.0035, 0.0080)], [0.0008, 0.0015, 0.001, 0.001, 0.0015], 2 if hi else 1), -0.0045, 0.0045)
    out.append(body)
    head = prism("phead", fillet([(z - 0.0025, 0.0190), (z - 0.0250, 0.0190), (z - 0.0250, 0.0260), (z - 0.0130, 0.0285),
                                  (z - 0.0115, 0.0285), (z - 0.0115, 0.0350), (z - 0.0040, 0.0350), (z - 0.0025, 0.0300)],
                                 [0.0008, 0.0015, 0.0012, 0.0003, 0.0005, 0.0012, 0.0012, 0.0008], 2 if hi else 1), -0.0120, 0.0120)
    if hi:
        bev(head, 0.0004, 1, 40)
    out.append(head)
    # a cross screw clamping it to the serving
    out.append(cyl_x("pscrew", 0.0060, z - 0.0080, 0.0016, -0.0058, 0.0058, 10 if hi else 6))
    return out


def latch_part(hi):
    """The string latch: two steel claws either side of the pusher, hung on a cross pin inside
    the box's front (P_LATCH). Each claw reaches forward out of the box under the string, its
    seat cradling the string from below with a tooth rising in front of it; the sear holds it
    up. At the break the claws drop (turn down about the pin) and the tooth falls clear."""
    out = []
    pts = [(-0.0310, 0.0090), (-0.0310, 0.0010), (-0.0400, -0.0110), (-0.0640, -0.0110), (-0.0665, -0.0085), (-0.0665, 0.0002),
           (-0.0648, 0.0014), (-0.0618, 0.0012), (-0.0607, -0.0031), (-0.0548, -0.0031), (-0.0532, -0.0008), (-0.0470, 0.0012),
           (-0.0410, 0.0090)]
    rr = [0.0015, 0.0020, 0.0030, 0.0012, 0.0012, 0.0006, 0.0007, 0.0004, 0.0008, 0.0008, 0.0010, 0.0030, 0.0015]
    for sx in (-1, 1):
        o = prism("claw", fillet(pts, rr, 2 if hi else 1), sx * 0.0095, sx * 0.0145)
        if hi:
            bev(o, 0.0004, 1, 40)
        out.append(o)
    out.append(box("cbridge", -0.0145, 0.0145, -0.0105, -0.0060, -0.0420, -0.0330))           # the bridge under the pusher's channel
    out.append(cyl_x("lpin", P_LATCH[1], P_LATCH[2], 0.0021, -0.0160, 0.0160, 12 if hi else 8))   # the cross pin through both
    return out


def fsight_part(hi):
    """The front sight: a 3 mm steel post with a red fibre bead, on a knuckle round its hinge pin.
    A spring stands it up; the blade knocks it flat forward as it leaves and it springs back."""
    y0, z0 = P_FSIGHT[1], P_FSIGHT[2]
    post = prism("fpost", fillet([(z0 + 0.0040, y0 + 0.0010), (z0 - 0.0040, y0 + 0.0010), (z0 - 0.0016, y0 + 0.0345),
                                  (z0 + 0.0010, y0 + 0.0345)], [0.001, 0.001, 0.0006, 0.0006], 2 if hi else 1), -0.0015, 0.0015)
    knuckle = cyl_x("fknuckle", y0, z0, 0.0030, -0.0034, 0.0034, 14 if hi else 8)
    bead = cyl_z("fbead", 0.0, y0 + 0.0335, 0.0011, z0 - 0.0018, z0 + 0.0012, 10 if hi else 6)
    return [post, knuckle], [bead]


def trigger_part(hi):
    pts = [(-0.0075, -0.0180), (0.0025, -0.0180), (0.0039, -0.0270), (0.0047, -0.0380), (0.0075, -0.0470), (0.0101, -0.0520),
           (0.0077, -0.0535), (0.0031, -0.0490), (0.0001, -0.0400), (-0.0007, -0.0300), (-0.0025, -0.0230)]
    o = prism("trigger", fillet(pts, [0.0006, 0.001, 0.003, 0.004, 0.003, 0.0012, 0.0012, 0.004, 0.004, 0.003, 0.002], 3 if hi else 2),
              -0.0032, 0.0032)
    if hi:
        bev(o, 0.0008, 3)
    return o


def clip_part(hi):
    """The blade retainer: a leaf spring from its hinge forward and down to a roller on the blade."""
    out = []
    p0 = Vector((P_CLIP[2], P_CLIP[1]))
    p1 = Vector((-0.0950, BL_Y + PLATE + 0.0030 + 0.0004))
    path = spline([tuple(p0), (-0.060, 0.0420), (-0.082, 0.0375), tuple(p1 + Vector((0.004, 0.0010)))], 4 if hi else 2)
    out.append(sweepv("leaf", path, 0.0060, 0.0009, 10 if hi else 6, 4.0))
    out.append(cyl_x("knuckle", P_CLIP[1], P_CLIP[2], 0.0035, -0.0078, 0.0078, 16 if hi else 8))
    # the fork and the roller
    for sx in (-1, 1):
        out.append(prism("fork", fillet([(p1.x + 0.006, p1.y + 0.0018), (p1.x - 0.003, p1.y + 0.0025), (p1.x - 0.003, p1.y - 0.0008),
                                         (p1.x + 0.004, p1.y - 0.0004)], 0.0008, 2 if hi else 1), sx * 0.0045, sx * 0.0060))
    out.append(cyl_x("roller", p1.y, p1.x, 0.0030, -0.0044, 0.0044, 14 if hi else 8))
    return out


def adf_part(hi):
    """The anti-dry-fire feeler: a lever on the box's front right, its toe resting on the blade."""
    out = []
    y0, z0 = P_ADF[1], P_ADF[2]
    toe = (-0.0790, BL_Y + PLATE + 0.0011)
    path = spline([(z0, y0), (-0.060, 0.0350), (-0.072, 0.0335), toe], 4 if hi else 2)
    out.append(sweepv("adfarm", path, 0.0018, 0.0012, 8 if hi else 6, 3.0, x=0.0160))
    out.append(cyl_x("adfhub", y0, z0, 0.0030, 0.0128, 0.0200, 14 if hi else 8))
    out.append(prism("adftoe", fillet([(toe[0] + 0.003, toe[1] - 0.0010), (toe[0] - 0.003, toe[1] - 0.0010), (toe[0] - 0.003, toe[1] + 0.0015),
                                       (toe[0] + 0.003, toe[1] + 0.0015)], 0.0007, 2 if hi else 1), 0.0135, 0.0185))
    out.append(prism("adftail", fillet([(z0 + 0.002, y0 - 0.002), (z0 + 0.014, y0 - 0.010), (z0 + 0.016, y0 - 0.007), (z0 + 0.003, y0 + 0.002)],
                                       0.0008, 2 if hi else 1), 0.0145, 0.0175))
    return out


def stirrup_part(hi):
    """A bent 10 mm rod: from each lug forward and out, round to a flat front bar with a tread."""
    pts = [(0.0300, -0.0300, -0.4240), (0.0380, -0.0320, -0.4380), (0.0560, -0.0370, -0.4600), (0.0650, -0.0415, -0.4820),
           (0.0620, -0.0450, -0.4980), (0.0450, -0.0465, -0.5050), (0.0150, -0.0468, -0.5065), (-0.0150, -0.0468, -0.5065),
           (-0.0450, -0.0465, -0.5050), (-0.0620, -0.0450, -0.4980), (-0.0650, -0.0415, -0.4820), (-0.0560, -0.0370, -0.4600),
           (-0.0380, -0.0320, -0.4380), (-0.0300, -0.0300, -0.4240)]
    o, S = tube3("stirrup", pts, 0.0050, 14 if hi else 8, 6 if hi else 3)
    out = [o]
    # flattened, serrated tread on the front bar
    out.append(box("tread", -0.040, 0.040, -0.0508, -0.0430, -0.5105, -0.5030))
    if hi:
        cut(out[1], [box("serr", -0.041, 0.041, -0.0442, -0.0420, -0.5098 + 0.0016 * k, -0.5098 + 0.0016 * k + 0.0007) for k in range(5)])
    # the pivot bolt through the lugs
    out.append(cyl_x("spin", P_STIR[1], P_STIR[2], 0.0030, -0.0300, 0.0300, 12 if hi else 8))
    for sx in (-1, 1):
        out.append(cyl_x("snut", P_STIR[1], P_STIR[2], 0.0048, sx * 0.0275, sx * 0.0315, 6))
    return out


# ---------------------------------------------------------------- the sawblade
TEETH = 24


# one tooth pitch (15 deg, 34 mm at the rim) of the plate's edge as (radius, angle from the
# tooth's tip): the back of the tooth rising straight from the gullet behind it to its
# carbide seat, the seat (a notch the carbide is brazed into), the steel face below the
# carbide with 10 deg of positive hook, the round gullet 9.7 mm deep.
TOOTH = [(0.1286, -0.0262), (0.1241, -0.0283), (0.1238, -0.0086), (0.1224, -0.0068), (0.1212, -0.0030), (0.1204, 0.0040),
         (0.1203, 0.0120), (0.1207, 0.0200), (0.1216, 0.0290)]
TOOTH_LO = [(0.1286, -0.0262), (0.1240, -0.0280), (0.1237, -0.0086), (0.1210, -0.0010), (0.1204, 0.0120), (0.1214, 0.0280)]
# the carbide tip: a wedge whose front is the cutting face, its top the tooth's point with
# clearance behind it, its back and foot seated in the notch
CARB_TIP = [(0.1300, 0.0000), (0.1236, -0.0090), (0.1239, -0.0291), (0.1291, -0.0266)]


def blade_outline(hi):
    """The plate's edge in plan (x, z) round the centre. The teeth lead counter-clockwise seen
    from above (+angle): tip, face, gullet, then the next tooth's back up to its seat."""
    p = math.tau / TEETH
    prof = TOOTH if hi else TOOTH_LO
    pts = []
    for k in range(TEETH):
        a0 = k * p
        back = [(0.1216 + (0.1286 - 0.1216) * t, 0.0290 + (p - 0.0262 - 0.0290) * t) for t in ((0.30, 0.62, 0.86) if hi else (0.45,))]
        for r, da in prof + back:
            a = a0 + da
            pts.append((BL_C[0] + r * math.cos(a), BL_C[2] + r * math.sin(a)))
    return pts


def blade_part(hi):
    o = plan_prism("plate", blade_outline(hi), BL_Y - PLATE, BL_Y + PLATE)
    cs = [cyl_y("bore", BL_C[0], BL_C[2], 0.0150, BL_Y - 0.01, BL_Y + 0.01, 32 if hi else 16)]
    p = math.tau / TEETH
    for k in (0, 6, 12, 18):              # expansion slots from the gullets, round-ended
        a = k * p + 0.012
        d = Vector((math.cos(a), math.sin(a)))
        w = 0.0007 if hi else 0.0010
        c0, c1 = d * 0.1210, d * 0.0980
        nn = Vector((-d.y, d.x))
        quad = [tuple(c0 + nn * w), tuple(c1 + nn * w), tuple(c1 - nn * w), tuple(c0 - nn * w)]
        cs.append(plan_prism("eslot", [(BL_C[0] + x, BL_C[2] + z) for x, z in quad], BL_Y - 0.01, BL_Y + 0.01))
        cs.append(cyl_y("ehole", BL_C[0] + c1.x, BL_C[2] + c1.y, 0.0022, BL_Y - 0.01, BL_Y + 0.01, 10 if hi else 6))
    cut(o, cs)
    out = [o]
    # carbide tips brazed into each tooth's seat, 3.2 wide on the 2.4 plate (the kerf), centred on
    # it, their sides relieved (a little narrower toward the back and the foot)
    for k in range(TEETH):
        a0 = k * p
        pl = [(BL_C[0] + r * math.cos(a0 + da), BL_C[2] + r * math.sin(a0 + da)) for r, da in CARB_TIP]
        verts = []
        for (x, z), (r, da) in zip(pl, CARB_TIP):
            rel = 0.82 if da < -0.02 or r < 0.125 else 1.0                  # side clearance
            verts.append((x, BL_Y - KERF * rel, z))
        for (x, z), (r, da) in zip(pl, CARB_TIP):
            rel = 0.82 if da < -0.02 or r < 0.125 else 1.0
            verts.append((x, BL_Y + KERF * rel, z))
        out.append(obj("tip", verts, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]))
    # the riveted stabiliser collars either side of the bore
    for sy in (-1, 1):
        y0, y1 = BL_Y + sy * PLATE, BL_Y + sy * (PLATE + 0.0012)
        prof = [(min(y0, y1), 0.0155), (min(y0, y1), 0.0300), (max(y0, y1), 0.0300), (max(y0, y1), 0.0155)]
        out.append(lathe_y("collar", prof, 32 if hi else 16, BL_C[0], BL_C[2]))
        out[-1].data.transform(Matrix.Translation((0, 0, 0)))
        for k in range(6):
            a = k * math.tau / 6 + 0.26
            out.append(cyl_y("rivet", BL_C[0] + 0.0235 * math.cos(a), BL_C[2] + 0.0235 * math.sin(a), 0.0020,
                             BL_Y - PLATE - 0.0016, BL_Y + PLATE + 0.0016, 8 if hi else 6))
    return out


# ---------------------------------------------------------------- colours and materials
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


ANOD = (0.040, 0.042, 0.046)       # black hard-anodized aluminium
OXIDE = (0.016, 0.016, 0.018)      # black-oxide screws and pins
BLUED = (0.085, 0.092, 0.110)      # blued spring steel (limbs, stirrup, latch)
STEEL = (0.30, 0.30, 0.32)         # bright parts (pusher, retainer roller, latch claws' faces)
BRASS = (0.55, 0.38, 0.13)
POLY = (0.030, 0.030, 0.032)
RUBBER = (0.018, 0.018, 0.019)
BLADE = (0.70, 0.70, 0.72)         # ground saw plate
CARBIDE = (0.20, 0.20, 0.21)
COLLAR = (0.22, 0.23, 0.26)
STRING = (0.060, 0.050, 0.040)     # a dark brown synthetic string
SERVE = (0.020, 0.020, 0.020)


def checkering(nt, co):
    """The grip's hand checkering as a node graph: 0 on smooth wood, 1 in a groove. A field of
    flat-topped diamonds (V grooves 1.3 mm apart, about 20 lines per inch, at +-20 deg to the
    grip's axis, so the diamonds run 2.7:1 along it) on each side panel, inside a single
    border line with 1.2 mm of smooth wood between them. Worked in the grip's own frame:
    s down its axis from the hand's spot, f toward the muzzle (Blender object space)."""
    def M(op, a, b=0.0):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                nt.links.new(v, n.inputs[i])
        return n.outputs[0]

    def dot(vec):
        d = nt.nodes.new("ShaderNodeVectorMath")
        d.operation = "DOT_PRODUCT"
        sub = nt.nodes.new("ShaderNodeVectorMath")
        sub.operation = "SUBTRACT"
        nt.links.new(co, sub.inputs[0])
        sub.inputs[1].default_value = (GH.x, -GH.z, GH.y)
        nt.links.new(sub.outputs[0], d.inputs[0])
        d.inputs[1].default_value = vec
        return d.outputs["Value"]

    def step(a, x, w=0.00025):                    # 0 below a, 1 above (a w-wide ramp)
        return M("MINIMUM", M("MAXIMUM", M("DIVIDE", M("SUBTRACT", x, a), w), 0.0), 1.0)

    def rect(inset):
        m = M("MULTIPLY", step(S0 + inset, ss), step(-(S1 - inset), M("MULTIPLY", ss, -1.0)))
        m = M("MULTIPLY", m, step(F0 + inset, ff))
        return M("MULTIPLY", m, step(-(F1 - inset), M("MULTIPLY", ff, -1.0)))
    S0, S1, F0, F1 = -0.012, 0.042, -0.0200, 0.0110
    sr, cr = math.sin(RAKE), math.cos(RAKE)
    ss = dot((0.0, -sr, -cr))
    ff = dot((0.0, cr, -sr))
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(co, sep.inputs[0])
    side = step(0.0045, M("ABSOLUTE", sep.outputs["X"]), 0.0005)          # the side panels only
    pitch, a = 0.0013, 0.35
    grooves = None
    for sg in (1.0, -1.0):
        u = M("ADD", M("MULTIPLY", ss, math.cos(a)), M("MULTIPLY", ff, sg * math.sin(a)))
        d = M("ABSOLUTE", M("SUBTRACT", M("FRACT", M("DIVIDE", u, pitch)), 0.5))     # 0.5 on a groove's line
        gk = M("MINIMUM", M("MAXIMUM", M("DIVIDE", M("SUBTRACT", d, 0.33), 0.17), 0.0), 1.0)
        grooves = gk if grooves is None else M("MAXIMUM", grooves, gk)
    field = M("MULTIPLY", grooves, rect(0.0019))
    border = M("SUBTRACT", rect(0.0), rect(0.0007))
    return M("MULTIPLY", M("MAXIMUM", field, border), side)


def m_vc(o, name, var=0.18, wear=0.6, wear_col=(0.30, 0.30, 0.31), grain=600.0, rough=0.5, metal=0.3):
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
    return g.out(c, rough, metal)


def m_blade(o, name="sawplate"):
    """Ground saw plate: fine circular grinding marks round the centre, the vertex colours
    (carbide, collar) kept, a blued heat tint toward the rim."""
    g = mats._G(o, name)
    at = g.nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    c = at.outputs["Color"]
    sep = g.node("ShaderNodeSeparateXYZ")
    g.nt.links.new(g.co, sep.inputs[0])
    # object space: the blade's centre is its origin; the radius in the Blender x-y plane
    dx, dy = sep.outputs["X"], sep.outputs["Y"]
    r = g.math("SQRT", g.math("ADD", g.math("MULTIPLY", dx, dx), g.math("MULTIPLY", dy, dy)))
    rings = g.math("SINE", g.math("MULTIPLY", r, 2600.0))
    rr = g.ramp(rings, (0.86, 0.86, 0.86), (1, 1, 1), 0.0, 1.0)
    c = g.mix(c, rr, 1.0, "MULTIPLY")
    tint = g.ramp(r, (0, 0, 0), (1, 1, 1), 0.095, 0.124)
    c = g.mix(c, (0.30, 0.27, 0.30), g.math("MULTIPLY", tint, 0.35))
    blot = g.ramp(g.noise(40.0, 4, 0.6), (0.85, 0.85, 0.85), (1, 1, 1), 0.4, 0.8)
    c = g.mix(c, blot, 1.0, "MULTIPLY")
    return g.out(c, 0.35, 0.8)


def m_wood(o, name="walnut"):
    """Oiled walnut, the grain along the stock (Blender y)."""
    g = mats._G(o, name)
    v = g.scaled(1.0, 0.06, 1.0)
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
    col = g.mix(col, (0.030, 0.012, 0.006), g.math("MULTIPLY", checkering(g.nt, g.co), 0.6))    # the checkering's cut grooves
    return g.out(col, 0.55, 0.0)


def m_bump(o, kind):
    """The detailed copy's surface relief, baked into the normal map."""
    mat = bpy.data.materials.new("bump_" + kind)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    if kind in ("stipple", "checker", "twist"):
        bump = nt.nodes.new("ShaderNodeBump")
        if kind == "stipple":            # moulded stipple on the polymer
            v = nt.nodes.new("ShaderNodeTexVoronoi")
            v.inputs["Scale"].default_value = 1400.0
            nt.links.new(tc.outputs["Object"], v.inputs["Vector"])
            bump.inputs["Distance"].default_value = 0.00025
            nt.links.new(v.outputs["Distance"], bump.inputs["Height"])
        elif kind == "checker":          # hand checkering on the grip's side panels (low, crisp)
            inv = nt.nodes.new("ShaderNodeMath")
            inv.operation = "SUBTRACT"
            inv.inputs[0].default_value = 1.0
            nt.links.new(checkering(nt, tc.outputs["Object"]), inv.inputs[1])
            bump.inputs["Distance"].default_value = 0.00012
            nt.links.new(inv.outputs[0], bump.inputs["Height"])
        else:                            # a twisted string: ridges spiralling along its length (Blender y)
            w = nt.nodes.new("ShaderNodeTexWave")
            w.wave_type = "BANDS"
            w.bands_direction = "DIAGONAL"
            w.inputs["Scale"].default_value = 60.0
            nt.links.new(tc.outputs["Object"], w.inputs["Vector"])
            bump.inputs["Distance"].default_value = 0.0004
            nt.links.new(w.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


# ---------------------------------------------------------------- assembly
PIVOTS = {"sawbow_blade": BL_C, "sawbow_limb_r": P_LIMB_R, "sawbow_limb_l": P_LIMB_L, "sawbow_nock": P_NOCK,
          "sawbow_latch": P_LATCH, "sawbow_trigger": P_TRIG, "sawbow_clip": P_CLIP, "sawbow_adf": P_ADF,
          "sawbow_stirrup": P_STIR, "sawbow_cable": (0.0, 0.0, 0.0), "sawbow_fsight": P_FSIGHT}


def build(hi):
    body = J("sawbow_body", [(barrel_parts(hi) + riser_parts(hi) + box_parts(hi), ANOD), (rest_pads(hi), BRASS),
                             (guard_parts(hi), BLUED), (cocking_parts(hi), STEEL)])
    stock = J("sawbow_stock", [(stock_parts(hi), (0.12, 0.05, 0.02))])
    poly = J("sawbow_poly", [(foregrip(hi), POLY), ([butt_pad(hi)] + bumpers(hi), RUBBER)])
    bp = blade_part(hi)
    blade = J("sawbow_blade", [(bp[:1], BLADE), (bp[1:1 + TEETH], CARBIDE), (bp[1 + TEETH:], COLLAR)])
    nk = nock_part(hi)
    fsp = fsight_part(hi)
    out = {"sawbow_body": body, "sawbow_stock": stock, "sawbow_poly": poly, "sawbow_blade": blade,
           "sawbow_limb_r": J("sawbow_limb_r", [([limb_part(hi, 1)], BLUED), (string_loop(hi, 1), STRING)]),
           "sawbow_limb_l": J("sawbow_limb_l", [([limb_part(hi, -1)], BLUED), (string_loop(hi, -1), STRING)]),
           "sawbow_cable": J("sawbow_cable", [([cable_part(hi)], STRING)]),
           "sawbow_nock": J("sawbow_nock", [(nk[:1], SERVE), (nk[1:], STEEL)]),
           "sawbow_latch": J("sawbow_latch", [(latch_part(hi), STEEL)]),
           "sawbow_trigger": J("sawbow_trigger", [([trigger_part(hi)], BLUED)]),
           "sawbow_clip": J("sawbow_clip", [(clip_part(hi), BLUED)]),
           "sawbow_adf": J("sawbow_adf", [(adf_part(hi), BLUED)]),
           "sawbow_stirrup": J("sawbow_stirrup", [(stirrup_part(hi), BLUED)]),
           "sawbow_fsight": J("sawbow_fsight", [(fsp[0], BLUED), (fsp[1], (0.75, 0.06, 0.03))])}
    for n, o in out.items():
        o.name = n
        if n in PIVOTS:
            pivot(o, PIVOTS[n])
        o.data.transform(TO_BL)
        o.location = TO_BL @ Vector(o.location)
        o.data.name = n
        if hi:
            m_bump(o, {"sawbow_poly": "stipple", "sawbow_stock": "checker", "sawbow_cable": "twist"}.get(n, "none"))
        elif n == "sawbow_stock":
            m_wood(o)
        elif n == "sawbow_blade":
            m_blade(o)
        elif n == "sawbow_poly":
            m_vc(o, "poly", 0.25, 0.35, (0.10, 0.10, 0.105), 900.0, 0.8, 0.0)
        elif n == "sawbow_cable":
            m_vc(o, "string", 0.3, 0.0, (0.1, 0.1, 0.1), 200.0, 0.9, 0.0)
        elif n in ("sawbow_limb_r", "sawbow_limb_l", "sawbow_stirrup", "sawbow_trigger", "sawbow_clip", "sawbow_adf", "sawbow_fsight"):
            m_vc(o, "blued_" + n, 0.15, 0.55, (0.34, 0.34, 0.36), 900.0, 0.4, 0.7)
        elif n in ("sawbow_nock", "sawbow_latch"):
            m_vc(o, "steel_" + n, 0.15, 0.4, (0.55, 0.55, 0.57), 900.0, 0.35, 0.8)
        else:
            m_vc(o, "anod_" + n, 0.16, 0.55, (0.30, 0.30, 0.31))
    return out


# ---------------------------------------------------------------- bake and export (kit.run, with a tight cage)
SIZES = {"sawbow_body": 1024, "sawbow_stock": 1024, "sawbow_poly": 512, "sawbow_blade": 512, "sawbow_limb_r": 256,
         "sawbow_limb_l": 256, "sawbow_stirrup": 256, "sawbow_nock": 128, "sawbow_latch": 128, "sawbow_trigger": 128,
         "sawbow_clip": 128, "sawbow_adf": 128, "sawbow_cable": 64, "sawbow_fsight": 64}


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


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
    tmp = os.environ.get("BL_TMP", "/tmp/sawbow_build")
    os.makedirs(tmp, exist_ok=True)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()),
          flush=True)
    for n, o in lo.items():
        size = SIZES.get(n, 256)
        bl.unwrap(o, 0.004)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        aoi = bl.bake(o, "AO", size, samples=24)
        for h in others:
            h.hide_render = h is not hi[n]
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.003, samples=8)
        for h in others:
            h.hide_render = False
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
    bl.export(list(lo.values()), "sawbow")
    if preview:
        os.makedirs(preview, exist_ok=True)
        bl.preview(os.path.join(preview, "sawbow_side.png"), list(lo.values()), size=(1600, 700), side=True)
        bl.preview(os.path.join(preview, "sawbow_34.png"), list(lo.values()), size=(1600, 900), side=False)
    return lo


def shapes(out):
    """The game copy's shapes only, in flat colours, from the side, top, front, rear and three-quarter."""
    bl.reset()
    lo = build(bl.arg("--hi") is not None)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    # put the cables where the game puts them (cocked): from each limb tip to the nock
    for sx, n in ((1, "sawbow_limb_r"), (-1, "sawbow_limb_l")):
        tip = Vector(limb_tip(sx))
        nock = Vector(P_NOCK)
        d = nock - tip
        c = bpy.data.objects.new("cable_view_%d" % sx, lo["sawbow_cable"].data)
        bpy.context.collection.objects.link(c)
        # Godot: -z toward the nock, z scaled to the distance
        zax = -d.normalized()
        yax = Vector((0, 1, 0))
        xax = yax.cross(zax).normalized()
        yax = zax.cross(xax)
        m = Matrix((xax, yax, zax * d.length)).transposed().to_4x4()
        m.translation = tip
        c.matrix_world = TO_BL @ m @ TO_BL.inverted()
        c.color = (0.55, 0.45, 0.3, 1.0)
    lo["sawbow_cable"].hide_render = True
    cols = {"sawbow_stock": (0.35, 0.18, 0.08), "sawbow_poly": (0.10, 0.10, 0.11), "sawbow_blade": (0.75, 0.75, 0.78),
            "sawbow_limb_r": (0.2, 0.25, 0.35), "sawbow_limb_l": (0.2, 0.25, 0.35), "sawbow_stirrup": (0.2, 0.25, 0.35),
            "sawbow_nock": (0.8, 0.6, 0.2), "sawbow_latch": (0.8, 0.3, 0.2), "sawbow_trigger": (0.6, 0.6, 0.62),
            "sawbow_clip": (0.3, 0.6, 0.3), "sawbow_adf": (0.6, 0.3, 0.6)}
    for n, o in lo.items():
        o.color = (*cols.get(n, (0.28, 0.29, 0.31)), 1.0)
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
    c0 = (0, 0.10, -0.02)
    views = {"side": ((1, 0, 0), (0, 0, 1), 0.86, (1600, 500), c0), "top": ((0, 0, 1), (-1, 0, 0), 0.86, (1600, 1100), c0),
             "front": ((0, 1, 0), (0, 0, 1), 0.60, (1200, 500), (0, 0, -0.03)), "rear": ((0, -1, 0), (0, 0, 1), 0.60, (1200, 500), (0, 0, -0.03)),
             "q": ((0.8, -0.55, 0.45), (0, 0, 1), 0.86, (1600, 900), c0),
             "qf": ((0.7, 0.5, 0.45), (0, 0, 1), 0.40, (1600, 1000), (0, 0.36, 0.0)),
             "qb": ((0.6, -0.6, 0.35), (0, 0, 1), 0.30, (1600, 1000), (0, 0.02, 0.0)),
             "eye": ((0.0, -1.0, 0.35), (0, 0, 1), 0.50, (1600, 900), (0, 0.15, 0.03)),
             "bot": ((0, 0, -1), (-1, 0, 0), 0.86, (1600, 1100), c0)}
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


def fast(name):
    """The game copy's shapes with plain materials, no bakes: assets/models/<name>.glb, for
    checking the hands' holds quickly (not used by the game)."""
    bl.reset()
    lo = build(False)
    for o in lo.values():
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, 35)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    bl.export(list(lo.values()), name)


def main():
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    elif bl.arg("--fast"):
        fast(bl.arg("--fast"))
    elif bl.arg("--tips"):
        for sx in (1, -1):
            print("TIP", sx, tuple(round(v, 5) for v in limb_tip(sx)))
        print("BRACE_Z", round(brace_z(), 5), "stoppers moved", round(stop_dz(), 5))
    else:
        run(preview=bl.arg("--preview"))


if __name__ == "__main__":
    main()
