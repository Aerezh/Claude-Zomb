"""
RPG-7 (DEFS "RPG-7", model "rpg"): the Soviet RPG-7V 40 mm launcher with a PGO-7 optical sight on
its left bracket and a PG-7V(M) HEAT grenade seated in the muzzle, modelled as real solids from the
launcher's cross-sections (every part round, tapered, bevelled or shaped in plan; nothing a flat
extrusion of a side view), procedural colour (no photo shipped).

    python3 tools/blender/rpg7.py                  -> assets/models/rpg7.glb
    python3 tools/blender/rpg7.py --quick out.png  (shapes only: side/top/front/rear/3-4 check render, no bake)

References (looked at, nothing shipped from them):
  - Wikimedia Commons, Category:RPG-7: RPG-7V_detached_noBG_(cropped).jpg and RPG-7_detached.jpg
    (Wikimedia user Tosaka / Hrod; CC BY-SA 2.5 / CC BY 2.5: a stripped RPG-7V, its LEFT side square-on,
    with a PG-7V grenade beside it and in three-quarter: the scale of every station below, the front and
    rear sights, the trigger housing and guard, the hammer behind it, the two forward-raked grips, the sight
    bracket with its two oval windows, the front heat shield's bulge and neck, the bands, the bell and its
    dish flange; the grenade's nose cone, warhead, nozzle ring, aluminium bands and booster),
    RPG_7_detached_noBG.jpg (the same launcher loaded: how far the grenade stands out of the muzzle),
    RPG-latrun-exhibition-1.jpg (the right side, CC BY-SA 3.0: the shield halves' seam along the side, the
    front sling swivel on the front-sight clamp), RPG-7_IMG_1444.JPG (two loaded launchers from above, one
    with a PGO-7, CC BY-SA 3.0), Protitankovy_komplet_RPG-7.jpg (CC BY-SA 4.0: from the front right with the
    PGO-7 and a grenade in the muzzle; the shields' red-brown lacquer), RPG-7._(49193289026).jpg (a museum
    launcher, right side), RPG-7_IMG_1445.JPG (the PG-7V's straight fluted nose cone and shoulder),
    Ukrainian_marine_of_the_40th_Coastal_Defense_Brigade_with_a_RPG-7.jpg (iron sights raised: front post
    ~79 and rear leaf ~86 above the bore; the nozzle crown flaring rearward), Georgian_soldier_with_RPG-7,
    _2025_-_1.jpg (US Army, public domain: the hold, the left fist closed round the rear grip from below,
    the rear sling swivel hanging low on the left at the bell joint).
  - Video frames (i.ytimg.com, for looking only): "How the PGO-7V sight works" (i2cvb5Dl2NI: the PGO-7
    off the launcher from both sides: the dog-leg body (the objective high at the top front of a tall
    narrow head, a sloped web plate back down to the eyepiece tube 40 mm lower), the knurled range drum
    on top with its white index line, the second knurled drum low on the head's left face, the flared
    mount plate with four screw holes, the battery cap, the switch, the lamp and the rubber knob, the
    140 mm rail clamp with its long slot and its lever's paddle, the objective cap hanging on its strap,
    the grey sleeve, ribbed bellows and slanted rim of the rubber eyecup), a field overview (oAcCY7wok88:
    the launcher shouldered with a PGO-7 from the side: its objective ~130, eyepiece ~85 and drum ~155
    above the bore), Forces News / Loadout / Rosoboronexport pieces (t6yto1TRkvU, 3rBDsDM7FfU,
    E-ACa26ps_w, uULHBSt3Mk0: carried and shouldered, the grips' rake, the hold).
  - Spec sheets / manuals (as quoted by the search results): launcher 950 mm long, 40 mm calibre, 6.3 kg
    (7 kg with the PGO-7, 2.7x); PG-7V 85 mm warhead, ~925 mm with its PG-7P booster; PG-7VM 70 mm;
    the hammer is an external, manually cocked, single-action hammer whose spur sits behind the trigger
    grip and swings UP onto the firing pin; a push-through cross-bolt safety in the trigger housing; the
    grenade's stud seats in a notch at the top of the muzzle so its primer lines up with the firing pin;
    a right-handed gunner holds the front (trigger) grip with the right hand and the REAR grip with the left.

Key real dimensions (mm; Y up from the bore axis, Z back from the muzzle, X to the right). Stations were
measured off the Commons side photo at 0.568 mm/px (950 mm muzzle to flange), diameters cross-checked
against the 40 mm bore and the 85 mm warhead:
  tube: OD 44, bore 40, crowned muzzle with the key notch at 12 o'clock (7 wide, 10 deep); steps up at
    Z 200-210 to the 58 mm chamber section (Z 210-345); under the heat shields 48; exposed again at the
    joint ring Z 736-752
  front sight: collar 49 (Z 22-78), block, FOLDED as carried with the PGO-7 fitted: two protective ears
    (Z 27-71, to Y +47) each with two side holes, the post laid flat between them; a sling swivel low on
    the collar's left
  trigger housing: Z 95-185, Y -15..-85, 20 wide; the guard's front bar sloping forward going down and
    turning round a 15 mm radius at the bottom front, a 27 x 42 opening (Z 102-133, Y -28..-70); the
    lower rear wrapping down over the trigger grip's top as a tang, a steel cup round the grip's top;
    the trigger's face at Z 121.5, Y -49 (the game's trigger point); push-through safety at Z 150, Y -36
  hammer: on its pin at Z 194, Y -38 between two cheeks under the firing-pin block (Z 178-208)
  front (trigger) grip: 30 wide, 42 deep (40 at the butt), Y -76..-163, raked forward 9.5 deg (measured
    square-on off the side photo), birch scales lacquered red-brown with fine horizontal grooves, a screw
  sight bracket: on the left, Z 208-320, a 9 mm plate standing off the chamber with dovetailed top and
    bottom edges (rail X -38, Y -9..+23) and two oval windows; rear sight on top (Z 245-300), FOLDED: the
    ears to Y +60, the range leaf laid flat forward with its slider, its hinge pin at the back
  rear grip: 28 wide, 41 deep, Y -30..-125, raked forward 5.5 deg, its top cut to the chamber's round
    (seated flush under it, no gap) and widened 20 mm rearward into a boot that steps down to the grip's
    back on a ~45 deg shoulder
  heat shields: front 73 (Z 345-490) necking to 51 (Z 540-590); rear 51 (Z 598-726); the halves' seam
    along both sides at the bore's height; bands at Z 333-345 (75), 590-598 and 726-736 (53), a clamp
    screw on top of each of the last two; the rear sling swivel low on the left of the last band
  blast cone: Z 752-935, 56 -> 89, a dished flange 121 across at Z 935-948 (overall 950); throat 30
  PGO-7 (PGO-7V3: 180 x 140 x 62 listed): the 140 mm rail clamp (Z 183-321, Y -12..+26) with a 12 mm
    slot through its face, its lever and paddle; the mount plate (7 thick) flaring from 68 wide under the
    tube to the full clamp at its foot, Y +25..+81; the head 34 wide x 42 deep x 81 tall (Z 189-231,
    Y +70..+151); the objective 35 across on its axis X -66, Y +136 (front at Z 175); the range drum 29
    across, 13 tall on top (Z 207, its top Y +164); the second drum 27 across on the head's left face at
    Z 203, Y +101; the web 8 thick sloping from the head's top back to Z 268; the eyepiece tube 29 across
    on X -66, Y +94 to the 39 collar (Z 294-303), the eyecup's grey sleeve 43, bellows 47, rim 60 at Z 353,
    the outer side's shield 14 longer; the cap 41 across on an 8 mm strap from the head's front bottom
  PG-7V: 925 long; nose tip 343 ahead of the muzzle; the fuze (24 across) under its brass cap, a STRAIGHT
    cone 28 -> 61 (stations 41-131) with nine stamped flutes, the shoulder at 131, the body rounding over
    to 85 (172-180), a seam at 166, a straight taper to 44 at 292; the nozzle crown flaring rearward
    44 -> 60 (293-330) with six notches deepening to the rear and six outlets raked 25 deg out; the
    aluminium collar 43 (332-343, at the muzzle), the PG-7P booster 39.2 (in the 40 bore) with aluminium
    bands, four fins folded flat round the tail at its front; the key stud on top at 345-351

Parts (each its own object, origin at its pivot; the game hangs them on nodes there):
  rpg7_body     tube + chamber + blast cone, front sight, trigger housing + guard + trigger + safety,
                firing-pin block + hammer cheeks, sight bracket, rear sight, bands, sling swivels, screws
  rpg7_wood     the two heat shields and the two grips' wooden scales (lacquered birch)
  rpg7_sight    the PGO-7 (clamp, plate, housing, drums, eyepiece, eyecup)
  rpg7_hammer   origin on its pin (Y -38, Z 194): turns about X, + pulls the spur down (cocks it, ~0.55 rad)
  rpg7_cover    the PGO-7's objective cap and its strap, origin at the strap's root (X -66, Y 80, Z 188):
                turns about X, - swings the cap off the lens to hang under it (-2.47 rad: hanging open)
  rpg7_grenade  the PG-7V (warhead, nozzles, collar, booster, folded fins, stud), origin where it seats:
                the muzzle plane on the bore (Z 0); loads by sliding back along +Z
  rpg7_cap      the fuze's safety cap, origin at its rear rim (Z -319 from the muzzle, i.e. in the
                grenade's own space): pulls off forward along -Z (~30 mm)
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import mats
from mathutils import Vector

bpy = bl.bpy

BORE_Y = 0.03           # the game's frame: the bore's height, the muzzle's z (trigger face at z -0.0515)
MUZZLE_Z = -0.173

# vertex colours (linear) and edge wear
BLACK = (0.016, 0.016, 0.018)
BLACK2 = (0.026, 0.026, 0.028)
STEEL = (0.17, 0.17, 0.18)        # the trigger housing: bare, bright-ish steel
DARKST = (0.05, 0.05, 0.055)
WOODC = (1.0, 1.0, 1.0)
SIGHTC = (0.02, 0.021, 0.022)
RUBBER = (0.012, 0.012, 0.012)
GLASS = (0.03, 0.05, 0.06)
WARHEAD = (0.022, 0.025, 0.017)   # PG-7V: blackened olive
OLIVE = (0.075, 0.085, 0.028)     # the PG-7P booster
ALUM = (0.42, 0.42, 0.43)
BRASS = (0.42, 0.27, 0.075)

HI = False
SEG = 32


def P(X, Y, Z):
    """Real mm (X right, Y up from the bore, Z back from the muzzle) -> Blender metres."""
    return Vector((X / 1000.0, -(MUZZLE_Z + Z / 1000.0), BORE_Y + Y / 1000.0))


def _obj(name, bm):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-7)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


# ---------------------------------------------------------------- sections
def resample(poly, n):
    pts = list(poly) + [poly[0]]
    seg = [math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
    L = sum(seg)
    out, k, acc = [], 0, 0.0
    for i in range(n):
        t = L * i / n
        while k < len(seg) - 1 and acc + seg[k] < t:
            acc += seg[k]
            k += 1
        u = (t - acc) / seg[k] if seg[k] > 0 else 0.0
        out.append((pts[k][0] + (pts[k + 1][0] - pts[k][0]) * u, pts[k][1] + (pts[k + 1][1] - pts[k][1]) * u))
    return out


def rrect(w, h, r, n=40, front=1.0):
    """A rounded rectangle section centred on 0: w across (a), h deep (b), corner radius r; `front`
    scales the radius of the +b corners (a grip's front strap rounder than its back). Starts at -b,
    counter-clockwise."""
    hw, hh = w / 2.0, h / 2.0
    pts = []
    m = 16
    corners = [((hw - r, -hh + r), r, -math.pi / 2), ((hw - r * front, hh - r * front), r * front, 0.0),
               ((-(hw - r * front), hh - r * front), r * front, math.pi / 2), ((-(hw - r), -hh + r), r, math.pi)]
    for (cx, cy), rr, a0 in corners:
        for i in range(m + 1):
            a = a0 + (math.pi / 2) * i / m
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return resample(pts, n)


# ---------------------------------------------------------------- solids
def loft_axis(name, base, axis, perp, stations, caps=True):
    """Rings along a straight axis in the YZ plane: base (Y, Z) real mm, axis and perp unit (dY, dZ)
    vectors; stations [(t along the axis, [(x across, w along perp)...])], all rings the same count."""
    bm = bmesh.new()
    rings = []
    for t, ring in stations:
        rr = []
        for x, w in ring:
            y = base[0] + axis[0] * t + perp[0] * w
            z = base[1] + axis[1] * t + perp[1] * w
            rr.append(bm.verts.new(P(x, y, z)))
        rings.append(rr)
    n = len(stations[0][1])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps:
        fs = [bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[-1])))]
        bmesh.ops.triangulate(bm, faces=fs)
    return _obj(name, bm)


def lathe(name, prof, seg=None, origin=(0, 0, 0), axis=(0, 0, 1), e1=(1, 0, 0), closed=False, mod=None, amod=None):
    """Revolve [(a, r)] (a along `axis` from `origin`, real mm) round that axis. closed: the
    profile is a loop (a tube's wall). mod(theta, a, r) -> r for flutes, seams and knurling;
    amod(theta, a, r) -> a to cut a rim on a slant (an eyecup's side shield)."""
    seg = seg or SEG
    O, d, u = Vector(origin), Vector(axis).normalized(), Vector(e1).normalized()
    v = d.cross(u)
    bm = bmesh.new()
    rings = []
    for a, r in prof:
        ring = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            rr = mod(t, a, r) if (mod and r > 0) else r
            aa = amod(t, a, r) if amod else a
            q = O + d * aa + (u * math.cos(t) + v * math.sin(t)) * rr
            ring.append(bm.verts.new(P(q.x, q.y, q.z)))
        rings.append(ring)
    pairs = list(zip(rings, rings[1:]))
    if closed:
        pairs.append((rings[-1], rings[0]))
    for a, b in pairs:
        for i in range(seg):
            j = (i + 1) % seg
            try:
                bm.faces.new((a[i], a[j], b[j], b[i]))
            except ValueError:
                pass
    return _obj(name, bm)


def prism(name, outline, x0, x1):
    """A side-view outline [(Z, Y)] (real mm) from X = x0 to x1."""
    pts = [(P(0, y, z).y, P(0, y, z).z) for z, y in outline]
    return bl._poly_mesh(name, pts, x0 / 1000.0, x1 / 1000.0)


def xsec(name, outline, z0, z1):
    """A front-view section [(X, Y)] (real mm) run along the gun from Z = z0 to z1."""
    bm = bmesh.new()
    a = [bm.verts.new(P(x, y, z0)) for x, y in outline]
    b = [bm.verts.new(P(x, y, z1)) for x, y in outline]
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    return _obj(name, bm)


def box(name, x0, x1, y0, y1, z0, z1):
    return prism(name, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1)


def stadium(z0, z1, yc, r, nseg=10):
    pts = []
    for i in range(nseg + 1):
        a = math.pi / 2 + math.pi * i / nseg
        pts.append((z0 + r + r * math.cos(a), yc + r * math.sin(a)))
    for i in range(nseg + 1):
        a = -math.pi / 2 + math.pi * i / nseg
        pts.append((z1 - r + r * math.cos(a), yc + r * math.sin(a)))
    return pts


def arc_pts(cz, cy, r, a0, a1, n):
    return [(cz + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def rounded(outline, r, n=4):
    """Round every corner of a closed outline [(a, b)] by about r (a simple corner cut with n steps)."""
    out = []
    m = len(outline)
    for i in range(m):
        p0, p1, p2 = Vector(outline[i - 1]), Vector(outline[i]), Vector(outline[(i + 1) % m])
        d0, d1 = (p0 - p1), (p2 - p1)
        rr = min(r, d0.length * 0.45, d1.length * 0.45)
        a, b = p1 + d0.normalized() * rr, p1 + d1.normalized() * rr
        for k in range(n + 1):
            t = k / n
            q = a * (1 - t) ** 2 + p1 * 2 * t * (1 - t) + b * t * t        # a quadratic Bezier through the corner
            out.append((q.x, q.y))
    return out


def cyl_x(name, X0, X1, Y, Z, r, seg=12):
    """A short cylinder (pin, screw head, button) across the gun."""
    return lathe(name, [(X0, 0.0), (X0, r), (X1, r), (X1, 0.0)], seg, origin=(0, Y, Z), axis=(1, 0, 0), e1=(0, 1, 0))


def screw_head(name, X, Y, Z, r, side):
    """A domed slotted screw head on a face whose outward normal is +X (side 1) or -X (side -1)."""
    s = 10 if not HI else 20
    o = lathe(name, [(0, 0.0), (0, r), (0.5, r * 0.95), (1.1, r * 0.7), (1.4, 0.0)], s,
              origin=(X, Y, Z), axis=(side, 0, 0), e1=(0, 1, 0))
    if HI:
        bl.cut(o, box("slot", X + side * 0.6 - 2, X + side * 0.6 + 2, Y - 0.35, Y + 0.35, Z - r - 1, Z + r + 1))
    return o


def knurl_mod(seg, depth, a0=-1e9, a1=1e9):
    """Straight knurling on a drum's side: every other vertex of a ring pressed in (real ridges
    on the game mesh), only between stations a0 and a1."""
    step = 2 * math.pi / seg
    return lambda t, a, r: r - (depth if (a0 < a < a1 and int(round(t / step)) % 2) else 0.0)


def sweep_rect(name, pts, xc, w, th):
    """A flat strip (a rubber strap) along a centre line [(Y, Z)] (real mm) at X = xc: w across
    (X), th thick (in the YZ plane, square to the line)."""
    bm = bmesh.new()
    rings = []
    n = len(pts)
    for i, (y, z) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        ty, tz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(ty, tz) or 1.0
        ny, nz = -tz / L * th / 2, ty / L * th / 2
        rings.append([bm.verts.new(P(xc + sx * w / 2, y + sn * ny, z + sn * nz)) for sx, sn in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj(name, bm)


def torus_ring(name, center, axis, e1, R, r, seg=16, tseg=8):
    """A ring (sling loop): a circle of radius r swept round a circle of radius R."""
    prof = [(r * math.sin(2 * math.pi * i / tseg), R + r * math.cos(2 * math.pi * i / tseg)) for i in range(tseg)]
    return lathe(name, prof, seg, origin=center, axis=axis, e1=e1, closed=True)


def cutall(o, cuts):
    if not isinstance(cuts, (list, tuple)):
        cuts = [cuts]
    c = bl.cutters(list(cuts))
    bpy.context.view_layer.update()
    m = o.modifiers.new("cut", "BOOLEAN")
    m.object = c
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    m.use_self = True
    bl.apply(o, m)
    bl._drop(c)
    return o


def bev(o, w, seg=1, angle=30.0):
    if w > 0:
        bl.bevel(o, w / 1000.0, seg, angle)
    return o


def paint(o, rgb, wear=0.0, wood=0.0):
    me = o.data
    for nm, val in (("col", (*rgb, wear)), ("wd", (wood, wood, wood, 1.0))):
        a = me.color_attributes.get(nm) or me.color_attributes.new(nm, "FLOAT_COLOR", "CORNER")
        for dd in a.data:
            dd.color = val
    return o


def join(objs, name):
    o = bl.join(objs, name)
    o.data.name = name
    return o


# ---------------------------------------------------------------- the launcher
def tube():
    """Tube, chamber section and blast cone in one turned wall; the muzzle's key notch."""
    s = SEG if not HI else 64
    outer = [(0.0, 20.0), (0.0, 21.0), (0.9, 22.0), (198.0, 22.0), (201.0, 22.6), (208.0, 28.0), (210.0, 29.0),
             (345.0, 29.0), (347.0, 24.0), (736.0, 24.0), (737.0, 25.2), (751.0, 25.2), (752.0, 27.5),
             (762.0, 28.4), (800.0, 31.5), (850.0, 35.3), (900.0, 40.2), (928.0, 43.6), (933.0, 44.8),
             (935.5, 52.0), (938.0, 58.5), (941.0, 60.5), (945.5, 60.5), (948.0, 59.0), (950.0, 56.0),
             (950.0, 53.5), (947.5, 50.0), (944.0, 46.0), (938.0, 43.2)]
    inner = [(900.0, 38.6), (850.0, 33.6), (800.0, 28.5), (770.0, 22.0), (758.0, 15.5), (745.0, 15.0), (700.0, 18.5),
             (600.0, 20.0)]
    o = lathe("tube", outer + inner, s, closed=True)
    cutall(o, [box("notch", -3.5, 3.5, 15.0, 26.0, -2.0, 10.0)])
    bev(o, 0.35, 1, 40.0)
    return paint(o, BLACK, 0.45)


def front_sight():
    parts = []
    s = SEG if not HI else 56
    col = lathe("collar", [(22.0, 21.6), (22.0, 23.6), (23.2, 24.6), (76.8, 24.6), (78.0, 23.6), (78.0, 21.6)], s, closed=True)
    parts.append(paint(col, BLACK, 0.55))
    blk = prism("sblock", [(26.0, 18.0), (74.0, 18.0), (74.0, 30.0), (70.0, 33.5), (32.0, 33.5), (26.0, 29.0)], -8.0, 8.0)
    bev(blk, 0.8, 2 if HI else 1)
    parts.append(paint(blk, BLACK, 0.55))
    # FOLDED (as it is carried with the PGO-7 fitted): the two protective ears, each with its two
    # side holes, and the post laid flat forward between them (raised it would stand 79 above the bore)
    for sx in (-1, 1):
        ear = prism("ear", rounded([(27.0, 30.0), (71.0, 30.0), (71.0, 41.0), (66.0, 47.0), (31.0, 47.0), (27.0, 42.0)], 3.0, 3),
                    sx * 6.0, sx * 8.6)
        cutall(ear, [cyl_x("ehole", -12, 12, 40.5, z, 3.3, 12) for z in (39.0, 55.0)])
        bev(ear, 0.5, 1)
        parts.append(paint(ear, BLACK, 0.6))
    post = prism("post", rounded([(31.0, 39.5), (63.0, 39.5), (63.0, 42.5), (34.0, 43.0)], 1.0, 2), -2.0, 2.0)
    parts.append(paint(post, BLACK2, 0.8))
    parts.append(paint(cyl_x("fpin", -8.0, 8.0, 41.0, 64.0, 1.8, 10), DARKST, 0.7))
    # the front sling swivel: a lug low on the collar's left side and its ring hanging under it
    lug = xsec("swlug", [(-23.0, -4.0), (-28.5, -6.0), (-28.5, -15.0), (-21.0, -15.0)], 44.0, 56.0)
    bev(lug, 0.6, 1)
    parts.append(paint(lug, BLACK2, 0.6))
    parts.append(paint(torus_ring("swring", (-26.5, -21.0, 50.0), (1, 0, 0), (0, 1, 0), 6.0, 1.2, 14 if not HI else 24, 6),
                       DARKST, 0.8))
    return parts


TRIGGER_FACE = (121.5, -49.0)
# the housing's side outline (Z, Y): the guard's front bar slopes forward going down and turns
# round a 15 mm radius at the bottom front; behind the grip the housing's lower rear wraps down
# over the top of the trigger grip as a short tang
HOUSING = ([(101.0, -15.0), (184.0, -15.0), (185.0, -57.0), (181.0, -68.0), (172.0, -79.0), (163.0, -85.0), (155.0, -85.0),
            (152.0, -80.0), (124.0, -80.0)] + arc_pts(110.0, -65.0, 15.0, 1.5 * math.pi, math.pi, 6) + [(96.5, -48.0)])
# the guard opening: its front edge follows the sloped bar, a 10 mm radius at the bottom front
GUARD_IN = ([(106.5, -28.0), (133.0, -28.0), (133.0, -70.0), (112.0, -70.0)] + arc_pts(112.0, -60.0, 10.0, 1.5 * math.pi, math.pi, 4)
            + [(102.0, -50.0)])


def trigger_group():
    parts = []
    hs = prism("housing", rounded(HOUSING, 4.0, 3), -10.0, 10.0)
    hole = prism("ghole", rounded(GUARD_IN, 4.0, 3), -12.0, 12.0)
    cuts = [hole]
    for sx in (-1, 1):       # the side plates' pressed-in panel (the two halves' rims stand proud)
        cuts.append(prism("panel", rounded([(141.0, -21.0), (179.0, -21.0), (179.0, -58.0), (172.0, -67.0), (141.0, -67.0)], 4.0, 2),
                          sx * 9.4, sx * 12.0))
    cutall(hs, cuts)
    bev(hs, 0.9 if HI else 0.8, 2 if HI else 1, 30.0)
    parts.append(paint(hs, STEEL, 0.6))
    # the steel cup round the top of the trigger grip (the housing's bottom): closes the wood's end
    parts.append(paint(bev(grip_cuff("gcuff", FRONT_GRIP, -6.0, 6.0, 1.3), 0.5, 1), STEEL, 0.6))
    # the trigger: a curved blade, its face at Z 121.5, Y -49 (the index finger's pad)
    tz, ty = TRIGGER_FACE
    trig = prism("trigger", [(128.0, -26.0), (124.6, -34.0), (122.2, -42.0), (tz, -49.0), (122.0, -56.0), (124.0, -61.0),
                             (127.6, -64.0), (130.2, -63.0), (127.6, -58.5), (126.2, -52.0), (126.6, -42.0), (128.6, -34.0),
                             (132.0, -26.0)], -3.0, 3.0)
    bev(trig, 0.8, 2 if HI else 1, 30.0)
    parts.append(paint(trig, STEEL, 0.9))
    # push-through safety, the takedown pin, plate rivets
    sf = lathe("safety", [(-12.6, 0.0), (-12.6, 3.0), (-12.2, 3.5), (12.2, 3.5), (12.6, 3.0), (12.6, 0.0)], 12 if not HI else 20,
               origin=(0, -36.0, 150.0), axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(sf, DARKST, 0.8))
    parts.append(paint(cyl_x("tdpin", -11.6, 11.0, -21.5, 110.0, 2.6, 10), DARKST, 0.8))
    for zz, yy in ((119.0, -75.0), (170.0, -30.0), (176.0, -62.0), (140.0, -73.0)):
        parts.append(paint(cyl_x("rivet", -10.7, 10.7, yy, zz, 2.0, 8), STEEL, 0.7))
    # the firing-pin block under the tube and the hammer's two cheeks with its pin
    fb = box("fblock", -9.0, 9.0, -27.0, -16.0, 178.0, 208.0)
    bev(fb, 1.2, 2 if HI else 1)
    parts.append(paint(fb, BLACK, 0.55))
    for sx in (-1, 1):
        ch = prism("cheek", rounded([(186.0, -24.0), (204.0, -24.0), (204.0, -40.0), (199.0, -45.0), (189.0, -45.0), (186.0, -40.0)], 3.0, 2),
                   sx * 5.2, sx * 7.8)
        bev(ch, 0.5, 1)
        parts.append(paint(ch, BLACK, 0.55))
    parts.append(paint(cyl_x("hpin", -8.6, 8.6, -38.0, 194.0, 2.2, 10), DARKST, 0.6))
    return parts


HAMMER_PIN = (0.0, -38.0, 194.0)


def hammer():
    """The hammer, resting up on the firing pin (fired / uncocked); the spur runs back and down behind
    the trigger grip, where the thumb pulls it down to cock."""
    out = rounded([(187.0, -27.6), (199.0, -27.6), (201.0, -33.0), (206.0, -39.0), (214.0, -47.0), (221.0, -55.0),
                   (219.0, -62.0), (212.0, -60.0), (203.0, -52.0), (194.0, -47.5), (188.0, -44.0), (185.5, -36.0)], 2.2, 2)
    h = prism("hammer", out, -4.8, 4.8)
    if HI:                    # the spur's serrations
        cuts = []
        for k in range(5):
            c = 207.0 + k * 2.4
            cuts.append(prism("serr", [(c, -45.0 - (c - 204) * 0.9 - 1.6), (c + 1.0, -45.0 - (c - 204) * 0.9 - 1.6),
                                       (c + 1.0, -40.0 - (c - 204) * 0.9 + 2.0), (c, -40.0 - (c - 204) * 0.9 + 2.0)], -6, 6))
        cutall(h, cuts)
    bev(h, 0.7, 2 if HI else 1, 30.0)
    paint(h, BLACK2, 0.6)
    bl.set_origin(h, P(*HAMMER_PIN))
    return h


def bracket():
    """The PGO-7's bracket on the chamber's left: a plate standing off on a web, its top and bottom edges
    dovetailed (the sight's clamp slides on), two oval windows, a screw."""
    sec = [(-24.0, -4.0), (-30.0, -6.0), (-33.0, -6.0), (-38.0, -9.0), (-38.0, 23.0), (-33.0, 20.0), (-30.0, 20.0),
           (-24.0, 16.0)]
    o = xsec("bracket", list(reversed(sec)), 208.0, 320.0)
    cuts = []
    for z0, z1 in ((222.0, 262.0), (270.0, 310.0)):
        cuts.append(prism("oval", stadium(z0, z1, 7.0, 6.0, 10), -45.0, -34.5))
    cutall(o, cuts)
    bev(o, 0.7, 2 if HI else 1, 30.0)
    parts = [paint(o, BLACK, 0.55), paint(screw_head("bscrew", -35.0, 7.0, 296.0, 3.6, -1), DARKST, 0.6)]
    return parts


def rear_sight():
    parts = []
    base = prism("rbase", [(245.0, 24.0), (300.0, 24.0), (300.0, 34.0), (296.0, 37.0), (249.0, 37.0), (245.0, 34.0)], -10.0, 10.0)
    bev(base, 0.8, 2 if HI else 1)
    parts.append(paint(base, BLACK, 0.55))
    for sx in (-1, 1):
        ear = prism("rear", rounded([(252.0, 35.0), (296.0, 35.0), (294.0, 54.0), (286.0, 60.0), (262.0, 60.0), (254.0, 54.0)], 3.0, 3),
                    sx * 7.0, sx * 9.6)
        bev(ear, 0.5, 1)
        parts.append(paint(ear, BLACK, 0.6))
    # FOLDED with the PGO-7 fitted: the range leaf laid flat forward between the ears (its notch
    # end forward), the slider on it, the hinge pin at its back (raised, its notch is 86 above the bore)
    leaf = prism("leaf", rounded([(254.0, 49.0), (293.0, 49.0), (296.0, 51.0), (293.0, 53.0), (254.0, 53.0)], 1.0, 2), -6.0, 6.0)
    cutall(leaf, [box("notch", -1.6, 1.6, 47.0, 56.0, 250.0, 259.0)])
    parts.append(paint(leaf, BLACK2, 0.8))
    sl = box("slider", -6.8, 6.8, 48.0, 55.5, 270.6, 277.4)
    bev(sl, 0.5, 1)
    parts.append(paint(sl, DARKST, 0.8))
    parts.append(paint(cyl_x("lpin", -9.8, 9.8, 46.0, 293.0, 2.0, 10), DARKST, 0.7))
    return parts


def lugs():
    parts = []
    s = SEG if not HI else 64
    for z0, z1, r, rin in ((333.0, 345.0, 37.7, 28.0), (590.0, 598.0, 26.8, 23.0), (726.0, 736.0, 26.8, 23.0)):
        b = lathe("band", [(z0, rin), (z0, r - 0.8), (z0 + 0.8, r), (z1 - 0.8, r), (z1, r - 0.8), (z1, rin)], s, closed=True)
        parts.append(paint(b, BLACK2, 0.6))
    # band A's clamp screw boss underneath; the clamp screw lugs on top of bands B and C (only
    # their screws); the rear sling swivel low on the left of band C, its ring hanging under it
    parts.append(paint(bev(box("boss", -5.0, 5.0, -42.5, -35.0, 335.0, 343.0), 0.6, 1), BLACK2, 0.55))
    for zc in (594.0, 731.0):
        parts.append(paint(bev(box("slug", -3.5, 3.5, 25.5, 30.0, zc - 3.0, zc + 3.0), 0.5, 1), BLACK2, 0.55))
        parts.append(paint(cyl_x("sscrew", -5.0, 5.0, 28.0, zc, 1.6, 8), DARKST, 0.7))
    sw = xsec("swlug", [(-17.0, -20.0), (-21.0, -16.0), (-27.0, -22.0), (-23.0, -27.0)], 727.0, 735.0)
    bev(sw, 0.6, 1)
    parts.append(paint(sw, BLACK2, 0.6))
    parts.append(paint(torus_ring("swring", (-25.5, -31.0, 731.0), (1, 0, 0), (0, 1, 0), 6.5, 1.3, 14 if not HI else 24, 6 if not HI else 10),
                       DARKST, 0.7))
    # the bell's latch underneath at the joint
    parts.append(paint(bev(prism("latch", [(744.0, -24.0), (770.0, -24.0), (772.0, -30.0), (766.0, -33.0), (748.0, -31.0)], -3.0, 3.0), 0.5, 1),
                       DARKST, 0.9))
    # the grips' screws through the scales (metal on the wood)
    for g in (FRONT_GRIP, REAR_GRIP):
        c = grip_point(g, 0.5, 0.25)
        for sx in (-1, 1):
            hw = grip_halfwidth(g, 0.5)
            parts.append(paint(screw_head("gscrew", sx * (hw - 0.6), c[0], c[1], 3.2, sx), DARKST, 0.7))
    return parts


def body():
    parts = [tube()]
    parts += front_sight()
    parts += trigger_group()
    parts += bracket()
    parts += rear_sight()
    parts += lugs()
    return join(parts, "rpg7_body")


# ---------------------------------------------------------------- wood
# grips: (top centre (Y, Z), bottom centre (Y, Z), width top, width bottom, depth top, depth bottom),
# measured square-on off the Commons side photo (both lean forward ~9.5 and ~5.5 deg)
FRONT_GRIP = ((-76.0, 144.5), (-163.0, 130.0), 30.0, 29.0, 42.0, 40.0)
REAR_GRIP = ((-30.0, 291.0), (-125.0, 282.0), 28.0, 27.0, 41.0, 40.0)
# the rear grip's "boot": its top widens rearward (to the front heat-shield band) and steps down
# to the grip's back on a ~45 deg shoulder: (extra depth, full to t, gone by t) mm
REAR_BOOT = (20.0, 6.0, 28.0)


def grip_frame(g):
    (y0, z0), (y1, z1) = g[0], g[1]
    L = math.hypot(y1 - y0, z1 - z0)
    ax = ((y1 - y0) / L, (z1 - z0) / L)          # down the grip
    pe = (-ax[1], ax[0])                          # across it, toward the back (+Z): (dY, dZ)
    if pe[1] < 0:
        pe = (-pe[0], -pe[1])
    return (y0, z0), ax, pe, L


def grip_point(g, u, wfrac=0.0):
    """A point on the grip's axis, u = 0 top .. 1 butt, moved wfrac of its half-depth toward the back."""
    (y0, z0), ax, pe, L = grip_frame(g)
    d = g[4] + (g[5] - g[4]) * u
    t = L * u
    return (y0 + ax[0] * t + pe[0] * d / 2 * wfrac, z0 + ax[1] * t + pe[1] * d / 2 * wfrac)


def grip_halfwidth(g, u):
    return (g[2] + (g[3] - g[2]) * u) / 2.0


def grip_cuff(name, g, t0, t1, grow):
    """A steel cup round a grip's top, from t0 to t1 along its axis, `grow` proud of the wood."""
    base, ax, pe, L = grip_frame(g)
    n = 32 if not HI else 64
    ring = rrect(g[2] + 2 * grow, g[4] + 2 * grow, 7.5 + grow, n, 1.25)
    return loft_axis(name, base, ax, pe, [(t0, ring), (t1, ring)])


def grip(name, g, t0=0.0, boot=None):
    """A wooden grip: rounded-rectangle sections (the front strap rounder than the back), slightly
    swelling at the palm, narrowing to a rounded butt; horizontal grooves across the side panels (hi).
    t0 < 0 starts it above its top (the part a cut or a cup then hides); boot widens its top rearward."""
    base, ax, pe, L = grip_frame(g)
    n = 32 if not HI else 64
    st = []
    ts = sorted(set(list(np.linspace(t0, L - 6.0, 11 if not HI else 120)) + ([boot[1], boot[2], (boot[1] + boot[2]) / 2] if boot else [])))
    for t in ts:
        u = max(0.0, t / L)
        w = g[2] + (g[3] - g[2]) * u
        d = (g[4] + (g[5] - g[4]) * u) * (1.0 + 0.04 * math.sin(math.pi * min(1.0, u * 1.3)))
        e = 0.0
        if boot:
            e = boot[0] if t <= boot[1] else (boot[0] * max(0.0, 1.0 - (t - boot[1]) / (boot[2] - boot[1])))
        ring = rrect(w, d + e, 7.5, n, 1.25)
        if HI and 0.12 < u < 0.9 and int(t / 1.6) % 2 == 0:        # the grooves: every 3.2 mm, 0.5 deep, on the flat sides
            ring = [(x - math.copysign(0.5, x) if abs(x) > w / 2 - 1.2 and abs(y) < (d + e) / 2 - 7 else x, y) for x, y in ring]
        ring = [(x, y + e / 2) for x, y in ring]          # the boot grows backward only
        st.append((t, ring))
    for k, (dt, s) in enumerate(((2.0, 0.93), (4.0, 0.8), (5.4, 0.6), (6.0, 0.25))):      # the rounded butt
        u = 1.0
        w, d = g[3] * s, g[5] * (0.5 + 0.5 * s)
        st.append((L - 6.0 + dt, rrect(max(w, 4.0), d, min(7.5, w / 2 - 0.1, d / 2 - 0.1), n, 1.0)))
    # the ring's "x" runs across the gun (X), its "y" along `pe` (fore-aft)
    return loft_axis(name, base, ax, pe, st)


def wood():
    parts = []
    s = SEG if not HI else 72
    # the shield halves' joint along both sides (a groove with the lower half's lip standing proud)
    seam = (lambda t, a, r: r - 0.7 * math.exp(-(math.sin(t) / 0.03) ** 2) + (0.25 if (math.sin(t) < -0.03 and abs(math.sin(t)) < 0.12) else 0.0)) if HI else None
    front = [(345.0, 28.6), (345.0, 35.2), (346.5, 36.5), (488.0, 36.5), (500.0, 35.6), (512.0, 33.4), (526.0, 29.6),
             (538.0, 26.6), (548.0, 25.6), (588.0, 25.6), (589.6, 24.6), (589.6, 23.6), (352.0, 23.6), (350.0, 28.6)]
    parts.append(lathe("wfront", front, s, closed=True, mod=seam))
    rear = [(598.0, 23.6), (598.0, 24.8), (599.2, 25.6), (724.8, 25.6), (726.0, 24.8), (726.0, 23.6)]
    parts.append(lathe("wrear", rear, s, closed=True, mod=seam))
    parts.append(grip("gfront", FRONT_GRIP, -5.0))           # its top inside the housing's cup
    gr = grip("grear", REAR_GRIP, -14.0, REAR_BOOT)
    # the rear grip seats flush under the chamber: its top cut to the chamber's own round
    cutall(gr, [lathe("chamber", [(200.0, 0.0), (200.0, 28.8), (360.0, 28.8), (360.0, 0.0)], 48 if not HI else 96)])
    parts.append(gr)
    for p in parts:
        paint(p, WOODC, 0.0, 1.0)
    return join(parts, "rpg7_wood")


# ---------------------------------------------------------------- the PGO-7
# A dog-leg body: the objective at the top front of a tall, narrow head (the range drum on top,
# the second drum low on its left face), a flat sloped web from the head's top back down to the
# eyepiece tube, which leaves the head's lower part 42 mm below the objective; a flared mount
# plate (A-shaped) under the tube down to the long rail clamp.
OPT_X = -66.0          # the optical axes' plane
OBJ_Y = 136.0          # the objective's axis (above the bore)
EYE_Y = 94.0           # the eyepiece's axis
OBJ_Z = 175.0          # the objective's front; the sight runs back 180 to the eyecup (Z 355)
HEAD = (189.0, 231.0, 70.0, 151.0, -83.0, -49.0)      # the head: Z0, Z1, Y0, Y1, X0, X1
COVER_HINGE = (OPT_X, 80.0, 188.0)                    # the cap strap's root, the head's front bottom


def sight():
    parts = []
    s = 24 if not HI else 48
    z0, z1, y0, y1, x0, x1 = HEAD
    # the rail clamp: a 140 mm channel round the bracket's dovetails, a long slot through its face
    shoe = xsec("shoe", list(reversed([(-36.5, -12.0), (-36.5, -9.5), (-40.0, -11.0), (-40.0, 25.0), (-36.5, 23.5), (-36.5, 26.0),
                                       (-47.0, 26.0), (-47.0, -12.0)])), 183.0, 321.0)
    cutall(shoe, [prism("slot", stadium(191.0, 313.0, 7.0, 6.0, 8), -49.0, -39.0)])
    bev(shoe, 0.8, 2 if HI else 1)
    parts.append(paint(shoe, SIGHTC, 0.8))
    # the clamp lever: its pivot screw, the arm along the clamp's lower edge, the flat paddle at the back
    lever = prism("lever", rounded([(238.0, -9.5), (300.0, -12.5), (314.0, -13.5), (314.0, -9.5), (300.0, -8.0), (240.0, -3.5)], 1.5, 2),
                  -50.5, -47.0)
    bev(lever, 0.5, 1)
    parts.append(paint(lever, SIGHTC, 1.0))
    pad = xsec("paddle", rounded([(-47.0, -14.5), (-64.0, -15.5), (-64.0, -12.0), (-47.0, -11.0)], 1.0, 2), 298.0, 322.0)
    bev(pad, 0.5, 1)
    parts.append(paint(pad, SIGHTC, 1.0))
    parts.append(paint(screw_head("lscrew", -50.5, -6.5, 243.0, 3.6, -1), DARKST, 0.8))
    # the mount plate: flares out at its foot onto the clamp (A-shaped), up under the eyepiece tube
    plate = prism("plate", rounded([(185.0, 25.0), (319.0, 25.0), (305.0, 28.0), (292.0, 32.0), (285.5, 40.0), (283.5, 52.0),
                                    (282.0, 81.0), (214.0, 81.0), (212.0, 62.0), (206.0, 47.0), (198.0, 35.0), (191.0, 28.5)], 3.0, 3),
                  -54.0, -47.0)
    HOLES = [(zz, yy) for zz in (232.0, 247.0) for yy in (55.0, 65.0)]
    cuts = [cyl_x("h", -57.0, -51.5, yy, zz, 3.0, 12) for zz, yy in HOLES]   # 4 recessed holes
    cutall(plate, cuts)
    bev(plate, 0.8, 2 if HI else 1)
    parts.append(paint(plate, SIGHTC, 0.8))
    # the saddle under the tube onto the plate
    sad = prism("saddle", rounded([(229.0, 76.0), (290.0, 76.0), (290.0, 86.0), (229.0, 90.0)], 2.0, 2), -60.0, -48.0)
    parts.append(paint(sad, SIGHTC, 0.8))
    # the battery cap (grey-ringed, a slot in its middle), the illumination switch, the lamp under
    # the tube, the rubber knob standing out behind the plate
    bc = lathe("batt", [(0, 0.0), (0, 10.0), (2.0, 10.0), (2.8, 9.0), (2.8, 3.2), (1.8, 2.8), (1.8, 0.0)], 20 if not HI else 40,
               origin=(-54.0, 41.0, 237.0), axis=(-1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(bc, (0.2, 0.2, 0.21), 0.9))
    sw = lathe("switch", [(0, 0.0), (0, 6.0), (3.0, 6.0), (3.6, 5.2), (3.6, 3.0), (6.0, 2.2), (7.0, 1.6), (7.0, 0.0)], 16,
               origin=(-54.0, 53.0, 268.0), axis=(-1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(sw, (0.12, 0.12, 0.12), 1.0))
    lamp = lathe("lamp", [(0, 0.0), (0, 4.8), (8.0, 4.8), (9.0, 4.0), (9.0, 0.0)], 14, origin=(-60.0, 71.0, 266.0), axis=(0, 1, 0), e1=(1, 0, 0))
    parts.append(paint(lamp, SIGHTC, 0.9))
    parts.append(paint(lathe("lampw", [(9.0, 0.0), (9.0, 3.2), (10.2, 2.6), (10.6, 0.0)], 12, origin=(-60.0, 71.0, 266.0), axis=(0, 1, 0),
                             e1=(1, 0, 0)), BRASS, 0.5))
    knob = prism("knob", rounded([(280.0, 46.0), (293.0, 49.0), (301.0, 55.0), (298.0, 64.0), (288.0, 66.0), (280.0, 63.0)], 3.0, 3),
                 -63.0, -50.0)
    bev(knob, 1.0, 2 if HI else 1)
    parts.append(paint(knob, (0.05, 0.05, 0.052), 0.1))
    # the head: tall and narrow, the objective out of its top front
    hsg = prism("head", rounded([(z0, y0), (z1, y0), (z1, y1 - 6.0), (z1 - 6.0, y1), (z0 + 3.0, y1), (z0, y1 - 4.0)], 4.0, 2), x0, x1)
    bev(hsg, 1.5, 2 if HI else 1)
    parts.append(paint(hsg, SIGHTC, 0.9))
    # the sloped web plate from the head's top back and down onto the eyepiece tube
    web = prism("web", rounded([(z1 - 2.0, y1 - 1.0), (262.0, y1 - 17.0), (267.0, y1 - 23.0), (268.0, EYE_Y + 12.0), (z1 - 2.0, EYE_Y + 12.0)], 3.0, 3),
                OPT_X - 4.0, OPT_X + 4.0)
    bev(web, 0.8, 1)
    parts.append(paint(web, SIGHTC, 0.9))
    # the range drum on top (knurled, a white index line and ticks on its flat top)
    dz = 207.0
    dseg = 36 if not HI else 120
    drum = lathe("drum", [(0, 0.0), (0, 12.0), (1.0, 13.0), (2.0, 14.5), (11.0, 14.5), (12.0, 13.8), (13.0, 12.5), (13.0, 0.0)], dseg,
                 origin=(OPT_X, y1, dz), axis=(0, 1, 0), e1=(1, 0, 0), mod=knurl_mod(dseg, 0.6, 2.5, 10.5))
    parts.append(paint(drum, SIGHTC, 1.0))
    parts.append(paint(lathe("dcap", [(13.0, 0.0), (13.0, 4.0), (14.2, 3.4), (14.6, 0.0)], 16, origin=(OPT_X, y1, dz), axis=(0, 1, 0),
                             e1=(1, 0, 0)), SIGHTC, 1.0))
    yt = y1 + 13.0
    parts.append(paint(box("idx", OPT_X - 12.5, OPT_X - 4.5, yt - 0.2, yt + 0.25, dz - 0.6, dz + 0.6), (0.55, 0.55, 0.55), 0.0))
    for k in range(7):
        a = math.radians(-60 + 20 * k)
        cx, cz = OPT_X + 11.0 * math.cos(a + math.pi), dz + 11.0 * math.sin(a + math.pi)
        parts.append(paint(box("tick", cx - 0.35, cx + 0.35, yt - 0.2, yt + 0.25, cz - 1.4, cz + 1.4), (0.55, 0.55, 0.55), 0.0))
    # the second drum, knurled, low on the head's left face below and behind the objective
    kz, ky = 203.0, OBJ_Y - 35.0
    kn = lathe("drum2", [(0, 0.0), (0, 12.0), (1.0, 13.5), (9.0, 13.5), (10.0, 12.0), (10.0, 6.5), (12.5, 6.0), (13.0, 0.0)], dseg,
               origin=(x0, ky, kz), axis=(-1, 0, 0), e1=(0, 1, 0), mod=knurl_mod(dseg, 0.6, 1.5, 9.0))
    parts.append(paint(kn, SIGHTC, 1.0))
    # the objective barrel out of the head's top front, its glass recessed
    obj = lathe("objective", [(OBJ_Z + 4.0, 0.0), (OBJ_Z + 4.0, 13.0), (OBJ_Z, 13.0), (OBJ_Z, 16.4), (OBJ_Z + 1.0, 17.4),
                              (z0 + 3.0, 17.4), (z0 + 3.0, 0.0)], s, origin=(OPT_X, OBJ_Y, 0.0))
    parts.append(paint(obj, SIGHTC, 1.0))
    parts.append(paint(lathe("glass", [(OBJ_Z + 3.4, 0.0), (OBJ_Z + 3.4, 13.2), (OBJ_Z + 3.0, 13.2)], s, origin=(OPT_X, OBJ_Y, 0.0)),
                       GLASS, 0.0))
    # the eyepiece tube from the head's lower part, its collar, and the rubber eyecup: a ribbed
    # bellows to a 57 mm rim cut on a slant, the outer (left) side's shield 14 mm longer
    bt = lathe("btube", [(z0 + 30.0, 0.0), (z0 + 30.0, 14.5), (293.0, 14.5), (294.0, 18.5), (295.0, 19.5), (302.0, 19.5),
                         (303.0, 18.0), (303.0, 0.0)], s, origin=(OPT_X, EYE_Y, 0.0))
    parts.append(paint(bt, SIGHTC, 0.9))
    parts.append(paint(lathe("cscrew", [(0, 0.0), (0, 2.2), (2.0, 2.0), (2.4, 0.0)], 10, origin=(OPT_X, EYE_Y - 19.0, 298.5), axis=(0, -1, 0),
                             e1=(1, 0, 0)), DARKST, 0.7))
    # grey rubber sleeve on the collar, the black bellows (two ribs), the rim flaring to 57 mm
    sleeve = lathe("sleeve", [(303.0, 0.0), (303.0, 20.4), (304.0, 21.4), (318.0, 21.4), (319.0, 20.6), (319.0, 0.0)], 24 if not HI else 48,
                   origin=(OPT_X, EYE_Y, 0.0))
    parts.append(paint(sleeve, (0.07, 0.07, 0.072), 0.1))
    cup_prof = [(318.0, 18.0), (318.5, 22.6), (321.0, 23.4), (324.0, 23.6), (326.0, 22.6), (328.0, 23.8), (331.0, 24.0), (333.0, 23.0),
                (335.0, 24.0), (341.0, 24.6), (345.0, 26.0), (348.0, 28.4), (351.0, 29.8), (353.0, 30.0), (354.0, 29.0), (353.5, 27.4),
                (349.0, 26.2), (345.0, 24.0), (340.0, 22.0), (332.0, 19.6), (320.0, 17.6)]
    cupseg = 24 if not HI else 64

    def slant(t, a, r):
        if a <= 337.0:
            return a
        return a + 14.0 * ((0.5 - 0.5 * math.cos(t)) ** 1.5) * min(1.0, (a - 337.0) / 17.0)
    cup = lathe("eyecup", cup_prof, cupseg, origin=(OPT_X, EYE_Y, 0.0), closed=True, amod=slant)
    parts.append(paint(cup, RUBBER, 0.1))
    parts.append(paint(lathe("eglass", [(311.0, 0.0), (311.0, 14.0), (310.0, 14.0)], s, origin=(OPT_X, EYE_Y, 0.0)), GLASS, 0.0))
    return join(parts, "rpg7_sight")


def cover():
    """The objective's rubber cap, closed over the lens, and its rubber strap down to the head's
    front bottom (its hinge: the whole cover turns about X there)."""
    s = 24 if not HI else 48
    cp = lathe("cap", [(OBJ_Z - 8.0, 0.0), (OBJ_Z - 8.0, 16.6), (OBJ_Z - 6.5, 19.4), (OBJ_Z - 4.0, 20.4), (OBJ_Z + 7.0, 20.4),
                       (OBJ_Z + 7.0, 18.2), (OBJ_Z - 5.0, 18.2), (OBJ_Z - 5.6, 0.0)], s, origin=(OPT_X, OBJ_Y, 0.0))
    hy, hz = COVER_HINGE[1], COVER_HINGE[2]
    strap = sweep_rect("strap", [(OBJ_Y - 20.0, OBJ_Z + 3.0), (OBJ_Y - 25.0, OBJ_Z + 5.0), (OBJ_Y - 35.0, 181.5), (OBJ_Y - 45.0, 184.5),
                                 (hy + 2.0, 187.0), (hy, hz - 0.5)], OPT_X, 8.0, 2.2)
    root = lathe("sroot", [(0, 0.0), (0, 5.0), (4.0, 5.0), (5.0, 0.0)], 12, origin=(OPT_X, hy, hz - 1.0), axis=(0, 0, -1), e1=(1, 0, 0))
    o = join([paint(cp, RUBBER, 0.15), paint(strap, RUBBER, 0.15), paint(root, SIGHTC, 0.6)], "rpg7_cover")
    bl.set_origin(o, P(*COVER_HINGE))
    return o


# ---------------------------------------------------------------- the PG-7V grenade
SEAT = 343.0        # the station (from the nose tip) that sits at the muzzle


def gl(g):
    """Grenade station (mm from its nose tip) -> Z (real mm, back from the muzzle)."""
    return g - SEAT


def grenade():
    parts = []
    s = 36 if not HI else 144          # (a multiple of 36: nine flutes, six nozzle lobes)

    def shape(t, a, r):
        st = a + SEAT
        if 48.0 < st < 124.0:           # nine stamped flutes along the straight nose cone
            win = min(1.0, (st - 48.0) / 10.0, (124.0 - st) / 10.0)
            r -= 1.1 * win * max(0.0, math.cos(9 * t)) ** 8
        if 300.0 < st < 331.0:          # the nozzle crown: six notches deepening to the rear
            r -= 5.5 * min(1.0, (st - 300.0) / 26.0) * max(0.0, -math.cos(6 * t)) ** 3
        return r
    # fuze nose (under the cap), the straight cone to its shoulder (131), the rounded warhead body to
    # 85 mm (172-180), the straight taper back to the crown, the crown flaring rearward (293-330), the
    # aluminium collar at the muzzle, the PG-7P booster in the bore
    prof = [(8.0, 0.0), (8.0, 8.8), (22.0, 9.0), (23.0, 11.5), (24.0, 12.0), (40.0, 12.0), (41.5, 13.6),
            (48.0, 14.9), (60.0, 17.2), (75.0, 20.0), (90.0, 22.8), (105.0, 25.7), (118.0, 28.1), (124.0, 29.2), (131.0, 30.5),
            (132.5, 31.6), (134.0, 32.6), (140.0, 35.2), (150.0, 38.6), (160.0, 40.9), (166.0, 41.9), (172.0, 42.4), (178.0, 42.5),
            (186.0, 42.2), (196.0, 41.0), (210.0, 38.6), (230.0, 34.4), (250.0, 30.0), (270.0, 25.8), (286.0, 22.6), (292.0, 21.8),
            (293.0, 22.6), (300.0, 23.6), (310.0, 25.6), (320.0, 27.7), (328.0, 29.5), (330.0, 29.8), (331.0, 27.5), (331.5, 22.0),
            (332.0, 21.0), (342.6, 21.0), (343.4, 19.6), (920.0, 19.6), (923.0, 18.6), (925.0, 15.0), (925.0, 0.0)]
    war = lathe("warhead", [(gl(a), r) for a, r in prof], s, mod=shape)
    if HI:
        # the warhead cap's seam onto the body
        bl.cut(war, lathe("seam", [(gl(165.0), 41.0), (gl(165.0), 50.0), (gl(166.2), 50.0), (gl(166.2), 41.0)], s, closed=True))
    parts.append(paint(war, WARHEAD, 0.7))
    # six sustainer nozzle outlets in the crown's notches, raked back and out (~25 deg)
    for k in range(6):
        a = 2 * math.pi * (k + 0.5) / 6
        ux, uy = math.cos(a), math.sin(a)
        dirv = Vector((ux * 0.47, uy * 0.47, 1.0)).normalized()
        o = Vector((ux * 19.5, uy * 19.5, gl(312.0)))
        nz = lathe("nozzle", [(0.0, 0.0), (0.0, 4.4), (14.0, 4.4), (17.0, 4.0), (17.0, 2.8), (10.0, 2.6), (10.0, 0.0)], 8 if not HI else 20,
                   origin=tuple(o), axis=tuple(dirv), e1=(-uy, ux, 0.0))
        parts.append(paint(nz, DARKST, 0.8))
    # the aluminium collar and the booster's bands
    s2 = 32 if not HI else 72
    parts.append(paint(lathe("collar", [(gl(332.0), 21.0), (gl(332.0), 21.7), (gl(342.6), 21.7), (gl(342.6), 21.0)], s2, closed=True), ALUM, 0.3))
    for a, b in ((467.0, 475.0), (513.0, 521.0), (560.0, 587.0)):
        parts.append(paint(lathe("band", [(gl(a), 19.0), (gl(a), 19.85), (gl(b), 19.85), (gl(b), 19.0)], s2, closed=True), ALUM, 0.3))
    # four stabiliser fins folded flat round the tail (just behind the collar, inside the tube when loaded)
    for k in range(4):
        a0 = math.pi / 4 + k * math.pi / 2
        fin = lathe("fin", [(gl(345.0), 19.65), (gl(345.0), 20.5), (gl(372.0), 20.5), (gl(372.0), 19.65)], 32, closed=True)
        R = 30.0
        cut_pts = [(0.0, 0.0)]
        for i in range(13):
            t = a0 + 0.35 + (2 * math.pi - 0.7) * i / 12
            cut_pts.append((R * math.cos(t), R * math.sin(t)))
        cutter = xsec("fcut", cut_pts, gl(340.0), gl(378.0))
        cutall(fin, [cutter])
        parts.append(paint(fin, WARHEAD, 0.5))
    # the key stud on top that seats in the muzzle's notch
    stud = box("stud", -2.6, 2.6, 18.8, 25.0, gl(345.0), gl(351.5))
    bev(stud, 0.5, 1)
    parts.append(paint(stud, DARKST, 0.8))
    o = join(parts, "rpg7_grenade")
    bl.set_origin(o, P(0, 0, 0))
    return o


CAP_REAR = 24.0      # the cap's rear rim (grenade station)


def cap():
    """The fuze's safety cap: a brass cup over the nose with a pull ring through its tip."""
    s = 20 if not HI else 40
    cp = lathe("cap", [(gl(1.0), 0.0), (gl(1.0), 4.0), (gl(2.0), 7.0), (gl(4.5), 9.8), (gl(6.0), 10.4), (gl(CAP_REAR), 10.4),
                       (gl(CAP_REAR), 9.4), (gl(9.0), 9.4), (gl(9.0), 0.0)], s)
    rg = torus_ring("ring", (0, 0, gl(-3.5)), (1, 0, 0), (0, 0, 1), 4.6, 0.8, 14 if not HI else 24, 6)
    o = join([paint(cp, BRASS, 0.6), paint(rg, BRASS, 0.8)], "rpg7_cap")
    bl.set_origin(o, P(0, 0, gl(CAP_REAR)))
    return o


def build(hi):
    global HI, SEG
    HI, SEG = hi, (64 if hi else 32)
    return {"rpg7_body": body(), "rpg7_wood": wood(), "rpg7_sight": sight(), "rpg7_hammer": hammer(),
            "rpg7_cover": cover(), "rpg7_grenade": grenade(), "rpg7_cap": cap()}


# ---------------------------------------------------------------- material + bake
def finish(o, name):
    """Every part's colour from its vertex colours: metal edges worn (alpha = wear), a fine mottle;
    where 'wd' says wood, red-brown lacquered birch with fine grain along the gun and chips to bare wood."""
    g = mats._G(o, name)
    at = g.nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    wd = g.nt.nodes.new("ShaderNodeAttribute")
    wd.attribute_name = "wd"
    base = at.outputs["Color"]
    mott = g.ramp(g.noise(140.0, 6, 0.6), (0.86, 0.86, 0.86), (1.06, 1.06, 1.06))
    c = g.mix(base, mott, 1.0, "MULTIPLY")
    geo = g.nt.nodes.new("ShaderNodeNewGeometry")
    edge = g.ramp(geo.outputs["Pointiness"], (0, 0, 0), (1, 1, 1), 0.5, 0.56)
    wear = g.math("MULTIPLY", edge, at.outputs["Alpha"])
    scuff = g.ramp(g.noise(50.0, 8, 0.7), (0.25, 0.25, 0.25), (1.0, 1.0, 1.0), 0.35, 0.7)
    wear = g.math("MULTIPLY", wear, scuff)
    c = g.mix(c, g.mix(base, (0.13, 0.13, 0.135), 0.6), wear)
    # lacquered birch under a red-brown (oxblood) lacquer: B/G ~0.8 as in the reference photos
    # (sRGB ~(150, 75, 65) lit, ~(115, 53, 42) in shade), the grain faint under the lacquer
    v = g.scaled(220.0, 5.0, 220.0)
    w = g.node("ShaderNodeTexWave", Scale=1.0, Distortion=1.2, Detail=3.0, **{"Detail Scale": 1.0})
    w.wave_type = "BANDS"
    w.bands_direction = "X"
    g.nt.links.new(v, w.inputs["Vector"])
    grain = g.ramp(w.outputs["Fac"], (0.15, 0.036, 0.029), (0.2, 0.05, 0.04), 0.1, 0.9)
    streak = g.ramp(g.noise(1.0, 6, 0.6, vec=g.scaled(40.0, 2.5, 40.0)), (0.88, 0.88, 0.88), (1.05, 1.05, 1.05), 0.3, 0.7)
    grain = g.mix(grain, streak, 1.0, "MULTIPLY")
    # the heat shield halves' joint: a dark line along both sides at the bore's height (shields only:
    # |X| > 20 mm; the grips are narrower)
    sep = g.node("ShaderNodeSeparateXYZ")
    g.nt.links.new(g.co, sep.inputs[0])
    dz = g.math("ABSOLUTE", g.math("SUBTRACT", sep.outputs["Z"], BORE_Y))
    line = g.math("LESS_THAN", dz, 0.0007)
    side = g.math("GREATER_THAN", g.math("ABSOLUTE", sep.outputs["X"]), 0.020)
    seamf = g.math("MULTIPLY", line, side)
    grain = g.mix(grain, (0.03, 0.008, 0.006), seamf)
    chips = g.ramp(g.noise(9.0, 8, 0.75, distort=0.4), (0, 0, 0), (1, 1, 1), 0.66, 0.69)
    bare = g.ramp(g.noise(80.0, 4, 0.5), (0.36, 0.25, 0.12), (0.5, 0.36, 0.18))
    grain = g.mix(grain, bare, chips)
    handled = g.ramp(g.edges(0.5, 0.56), (1, 1, 1), (1.5, 1.35, 1.25))
    grain = g.mix(grain, handled, 1.0, "MULTIPLY")
    c = g.mix(c, grain, wd.outputs["Fac"])
    return g.out(c, 0.5, 0.0)


def run(sizes, quick=None):
    bl.reset()
    if quick:
        lo = build(False)
        tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
        print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
        check_render(lo, quick)
        return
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
    tmp = os.environ.get("BL_TMP", "/tmp/rpg7_build")
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        finish(o, n)
        finish(hi[n], n + "_hi")
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=32)
        for h in others:
            h.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.0025, samples=8)
        col = bl.bake(o, "DIFFUSE", size, samples=8)
        a = np.array(ao.pixels[:]).reshape(size, size, 4)
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= 0.4 + 0.6 * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, n + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
        print("baked", n, size, flush=True)
    for h in hi.values():
        bl._drop(h)
    bl.export(list(lo.values()), "rpg7")


def check_render(lo, out):
    """Shapes only: orthographic side (its right, muzzle to the right), top, front (down the muzzle),
    rear (into the bell) and 3/4 views, flat-shaded with the vertex colours (wood drawn red-brown)."""
    from PIL import Image
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = True
    for o in lo.values():
        a = o.data.color_attributes.get("col")
        w = o.data.color_attributes.get("wd")
        o.data.color_attributes.active_color = a
        for i, d in enumerate(a.data):
            r, gg, b, _ = d.color
            if w.data[i].color[0] > 0.5:
                r, gg, b = 0.16, 0.04, 0.015
            k = 2.5
            d.color = (min(1, r * k + 0.06), min(1, gg * k + 0.06), min(1, b * k + 0.06), 1.0)
    sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.clip_end = 10
    ctr = P(-20, -20, 300)
    hp = math.pi / 2
    views = [("side", ctr + Vector((2, 0, 0)), (hp, 0, hp), 1.35, (1600, 420)),
             ("top", ctr + Vector((0, 0, 2)), (0, 0, hp), 1.35, (1600, 300)),
             ("front", P(-20, -20, -2000), (hp, 0, math.pi), 0.3, (500, 500)),
             ("rear", P(-20, -20, 2500), (hp, 0, 0), 0.3, (500, 500)),
             ("q", None, None, 1.2, (1600, 700))]
    tiles = []
    for nm, loc, rot, scl, res in views:
        sc.render.resolution_x, sc.render.resolution_y = res
        if nm == "q":
            loc = ctr + Vector((0.9, 0.75, 0.6)).normalized() * 2.0
            cam.rotation_mode = "QUATERNION"
            cam.rotation_quaternion = (ctr - loc).to_track_quat("-Z", "Y")
        else:
            cam.rotation_mode = "XYZ"
            cam.rotation_euler = rot
        cam.location = loc
        cam.data.ortho_scale = scl
        p = out[:-4] + "_%s.png" % nm
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tiles.append(p)
    ims = [Image.open(p).convert("RGB") for p in tiles]
    W = 1600
    rows = [[ims[0]], [ims[1]], [ims[2], ims[3]], [ims[4]]]
    H = sum(max(i.size[1] for i in r) for r in rows)
    sheet = Image.new("RGB", (W, H), (60, 60, 60))
    y = 0
    for r in rows:
        x = 0
        for im in r:
            sheet.paste(im, (x, y))
            x += im.size[0]
        y += max(i.size[1] for i in r)
    sheet.save(out)
    print("check", out)


if __name__ == "__main__":
    q = bl.arg("--quick")
    run({"rpg7_body": 1024, "rpg7_wood": 1024, "rpg7_sight": 512, "rpg7_hammer": 128, "rpg7_cover": 128,
         "rpg7_grenade": 1024, "rpg7_cap": 128},
        quick=q if isinstance(q, str) else None)
