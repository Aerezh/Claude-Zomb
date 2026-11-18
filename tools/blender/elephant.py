"""
ELEPHANT GUN: a British side-by-side double rifle in .577 Nitro Express (3"), the classic
London/Birmingham pattern: an Anson & Deeley boxlock with fences and a scalloped ("fleur")
back to the action, Purdey double underbolt (bites in the lumps), top lever, sliding tang
safety, cocking indicators, ejectors (two legs), double triggers in a long-tanged guard, 25" barrels
on a raised quarter rib carrying the express rear sight (standing leaf + two folding
leaves), a ramp front sight with a gold bead, a barrel-band front swivel, a splinter
fore-end with its iron and Anson push-rod, a walnut pistol-grip stock with a steel grip
cap, a cheekpiece on the left, checkering at the grip and fore-end, and a rubber pad.
Modelled as real solids from the rifle's cross-sections (lofts, lathes, sweeps,
booleans); procedural colour (vertex colours + world-space point-pattern checkering, a
French-grey action with scroll engraving only at its borders, fences and fleur, deep rust
blue, dark figured walnut), baked with AO and normals from a detailed copy.

    python3 tools/blender/elephant.py                  -> assets/models/elephant.glb
    python3 tools/blender/elephant.py --quick out.png  (shapes only: side/top/front/3-4 check render, no bake)
    ELE_REUSE=part,part python3 tools/blender/elephant.py  (those unchanged parts keep their last baked
                                                        textures from assets/models instead of a re-bake)

References (looked at, nothing shipped from them; no photo is used as a texture):
  - Wikimedia Commons: DoubleRifleProfile.jpg (a boxlock double rifle side-on, from its right:
    proportions, action, fences, fleur back, quarter rib + express sight, splinter fore-end,
    front swivel on the barrels, pistol grip + cap, checkering, guard, triggers; levelled by
    2.9 deg and measured at 0.82 mm/px from the 640 mm barrels), DoubleRifleBreech.jpg (top
    view down the open breech: chambers, extractor, fences, top lever swung right, tang
    safety with SAFE), Carabine Express a canons juxtaposes Holland & Holland 1902 01/02
    (sidelock express: grip checkering pattern, fore-end checkering, guard, triggers, quarter
    rib, ramp front sight), 577 Nitro Express.jpg (the cartridge), Westley Richards "The
    Africa Rifle" .600 NE, WRVM guns 01 (double rifles on a wall: barrel/fore-end sections).
  - Video frames (i.ytimg.com, for looking only): Heym/Merkel/Fuchs/Harper .577 and .470
    double rifle reviews: down the muzzles (two bores with the rib between, the band), the
    breech open with a .577 round going in, the action and fences close up, the stock and
    pad, shooting (how it's held: the left hand on the fore-end / barrels).
  - Specs (Westley Richards, Rigby, Holland & Holland listings; accuratereloading.com
    measurements): 24-26" barrels, 13-14 lb, LOP 14 3/4-15", breech 2.12" (54 mm) across
    both barrels, standing breech 2.17" (55 mm), 2 3/8" (60 mm) across the fences, barrel
    walls ~0.25" at the breech. .577 NE 3": rim 19.0 x 1.3, base 16.8, neck 15.6, case 76,
    bullet 14.9 (0.585"), overall 94 mm.

Key dimensions used (mm; X right, Y up from the bore axis, Z back from the breech face):
  barrels 640 long (25.2"), bores 25.0 apart at the breech converging to 23.2 at the muzzle
    (regulation), OD 30.0 at the breech -> 26.8 at 260 -> 23.8 at the muzzle, bore 14.9,
    chambers 17.1 with a 19.5 x 1.5 rim recess, crowned muzzles; pair 55 wide at the breech
  quarter rib 15 wide, Z 0..-175, top Y 19 -> 17.5, cross-filed; express sight at Z -152:
    standing leaf 22 wide, V notch bottom Y 28.6, two folding leaves lying forward
  main rib 9 -> 7.6 wide (swamped, just under the barrel tops); front ramp + blade + 3.4 gold
    bead (top Y 29.6) at Z -619; bottom rib; barrel band + swivel at Z -360
  lumps 17 wide, Z -3..-84, the hook round the 11.6 cross pin at (Y -27, Z -72) = the hinge
  action: bar 52-54 wide, top Y -15.4 (the action flats), knuckle r 16 round the pin;
    standing breech 54.5 wide, top Y 13.5; fences 61 across (domes of r 18 on each bore,
    standing 3.2 proud of the 54.5 body and sweeping back into it over ~10 mm); body tapers to
    50 at the back; the boxlock's back a convex arc (r ~17, its rearmost point Z 107 at Y -30)
    from the strap to the trigger plate with a fleur point at each end, the wood's head cut
    to match; bar slot 18.4 for the lumps; cross-pin and tumbler-pin heads; firing-pin bushings
  top lever on a spindle at Z 16, lies back along the strap to Z 72, flush in a 2 mm recess
    cut in the strap (its top follows the strap's curve), only the thumb piece (rear right)
    3 mm proud; tang safety at Z 80 (slides back 6 to SAFE); cocking indicators (gold pins)
    at Z 40, Y -6
  triggers: flat blades 6 mm across the finger face, 3 mm thick; front face at Z 68.4 / Y -55
    (the game's trigger point), rear 22 behind and straighter; guard bow 9.5 wide to Y -80,
    its tang along the grip to Z 141
  stock: comb drop 1 3/4", heel 2 1/2" from the rib line; wrist 36.5 wide, grip 37.5, comb
    40, butt 43.5 x 146; a full pistol grip raked ~45 deg (front line Z 100 Y -55 to Z 164
    Y -117), its steel cap made from the grip's own end (5 thick, domed, flush with the wood)
    on a plane from Z 164 Y -117 to Z 199 Y -92.5, facing down and back; cheekpiece 6 proud on
    the left (Z 250..420); 20 mm pad, butt at Z 448 (LOP 380 mm = 14.95" from the front
    trigger's face; the makers' 14 3/4 - 15 1/8")
  fore-end (splinter) Z -62..-300, cut round the knuckle (r 16.5 on the pin) so the wood meets
    the action; at its rear it takes the bar's section (53 wide, top level with the flats,
    bottom Y -37) and blends forward into the splinter, 54 -> 49 wide, bottom -34 -> -24; the
    iron let into it: only its belly plate (flush, Z -100 to the knuckle) and finial show
  cartridge .577 NE 3" as above

Parts (each its own object, origin at its pivot; the game hangs them on nodes there):
  elephant_action    action, triggers, guard, tang + trigger plate, grip cap, pins, rear stud
                     (the top lever's recess is cut in the strap)
  elephant_stock     walnut stock, cheekpiece, pad                       (root, origin 0)
  elephant_barrels   barrels, ribs, sights, lumps, band + swivel, fore-end iron + push rod
  elephant_forend    the walnut fore-end            } both on the hinge pin (Y -27, Z -72):
                                                    } the game turns them about X to open
  elephant_ejector_l/_r  the ejector-extractor's two legs (the left and the right barrel's),
                     both with their origin at its face (0, -6, 0): each slides back (+Z) 8 mm
                     on opening, 14 when its kicker throws a fired case
  elephant_lever     the top lever, origin on its spindle (0, TOP(16), 16), modelled in the
                     strap's tilted frame (tilt LEVER_TILT about X): turns about its own Y
  elephant_safety    the tang safety slide, origin at its forward (fire) place (0, TOP(80), 80),
                     in the strap's frame (tilt SAFETY_TILT): slides back (+Z) 6 mm to safe
  elephant_cock      a cocking indicator pin (right side; the left one is the same turned
                     half round Y), origin on the action's side at (27, -6, 40): along +X,
                     1.1 mm proud when cocked, flush when fired
  elephant_round     a .577 NE cartridge, origin at the rim face, bullet along -Z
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

BORE_Y = 0.012          # the game's frame: bore height and the breech face's z (muzzle -0.70, butt 0.398)
BREECH_Z = -0.06
PIN = (0.0, -27.0, -72.0)          # the hinge (cross) pin

# vertex colours (linear) and edge wear
BLUED = (0.017, 0.019, 0.025)
BLUED_DK = (0.010, 0.010, 0.012)
CASE = (0.24, 0.24, 0.25)
GOLD = (0.62, 0.40, 0.11)
BRASS = (0.42, 0.27, 0.075)
NICKEL = (0.32, 0.31, 0.29)
PLAT = (0.55, 0.55, 0.55)
PAD = (0.028, 0.013, 0.009)
WOOD = (1.0, 1.0, 1.0)

HI = False
SEG = 24


def P(X, Y, Z):
    """Real mm (X right, Y up from the bore, Z back from the breech face) -> Blender metres."""
    return Vector((X / 1000.0, -(BREECH_Z + Z / 1000.0), BORE_Y + Y / 1000.0))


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


def smoothstep(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def curve(pts, x):
    """Catmull-Rom through [(x, y)] (x increasing), clamped at the ends."""
    if x <= pts[0][0]:
        return pts[0][1]
    if x >= pts[-1][0]:
        return pts[-1][1]
    for i in range(len(pts) - 1):
        if pts[i][0] <= x <= pts[i + 1][0]:
            break
    p0 = pts[max(i - 1, 0)]
    p1, p2 = pts[i], pts[i + 1]
    p3 = pts[min(i + 2, len(pts) - 1)]
    t = (x - p1[0]) / (p2[0] - p1[0])
    m1 = (p2[1] - p0[1]) / (p2[0] - p0[0]) * (p2[0] - p1[0])
    m2 = (p3[1] - p1[1]) / (p3[0] - p1[0]) * (p2[0] - p1[0])
    t2, t3 = t * t, t * t * t
    return (2 * t3 - 3 * t2 + 1) * p1[1] + (t3 - 2 * t2 + t) * m1 + (-2 * t3 + 3 * t2) * p2[1] + (t3 - t2) * m2


def lerp_tab(pts, x):
    if x <= pts[0][0]:
        return pts[0][1]
    if x >= pts[-1][0]:
        return pts[-1][1]
    for i in range(len(pts) - 1):
        if pts[i][0] <= x <= pts[i + 1][0]:
            t = (x - pts[i][0]) / (pts[i + 1][0] - pts[i][0])
            return pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t


# ---------------------------------------------------------------- the rifle's lines
# the top line (the action's top, the strap, the wrist, the comb to the heel) and the
# stock's bottom line (the action belly, the grip's front, the cap, the throat, the belly
# to the toe), Y at each Z; from the levelled side photo, the drops set to 1 3/4" / 2 1/2"
TOP_PTS = [(0, 13.5), (12, 11.5), (30, 5.0), (50, -1.5), (70, -7.5), (90, -13.0), (110, -18.0), (130, -22.5),
           (150, -26.0), (170, -28.5), (185, -29.5), (195, -29.3), (210, -29.9), (300, -35.6), (400, -42.0), (458, -46.0)]
BOT_PTS = [(0, -40.0), (40, -42.0), (70, -44.0), (86, -47.0), (100, -55.5), (112, -66.0), (126, -78.5), (140, -91.5),
           (152, -103.0), (160, -112.0), (166, -118.5), (172, -124.5), (180, -128.0), (188, -127.0), (194, -121.0), (198, -110.0),
           (200, -100.0), (202, -94.2), (206, -95.6), (214, -98.8), (230, -105.2), (260, -117.0), (300, -132.8), (350, -152.5),
           (400, -172.2), (448, -191.9)]
W_PTS = [(0, 54.5), (20, 54.3), (40, 54.0), (112, 50.0), (130, 44.5), (150, 39.0), (170, 36.5), (190, 36.5), (210, 37.5),
         (240, 39.5), (300, 41.5), (380, 43.0), (428, 43.5), (448, 43.5)]
# the grip cap's plane: its front (lowest) and rear (highest) corners in the side view; the
# cap's face points down and back (CAP_N), and below the plane the wood is replaced by the cap
CAP_F = (164.0, -117.0)
CAP_R = (199.0, -92.5)
_cl = math.hypot(CAP_R[0] - CAP_F[0], CAP_R[1] - CAP_F[1])
CAP_D = ((CAP_R[0] - CAP_F[0]) / _cl, (CAP_R[1] - CAP_F[1]) / _cl)      # along the face, back and up
CAP_N = (CAP_D[1], -CAP_D[0])                                           # out of the face, down and back
CAP_T = 5.0                                                             # the cap's thickness at its centre


def TOP(z):
    return curve(TOP_PTS, z)


def BOT(z):
    return curve(BOT_PTS, z)


def WID(z):
    return curve(W_PTS, z)


# the barrels: radius along the bore (a = mm ahead of the breech face), the bores' X
BARREL_R = [(0, 15.0), (60, 14.9), (90, 14.6), (160, 13.7), (260, 13.4 - 0.5), (400, 12.3), (636, 11.9)]
BLEN = 640.0


def RB(a):
    return lerp_tab(BARREL_R, a)


def BX(a):
    return 12.5 - 0.9 * a / BLEN


# ---------------------------------------------------------------- sections
def resample(poly, n):
    """A closed polyline, n points evenly along it, starting at poly[0]."""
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


def rrect(w, yt, yb, rt, rb, n=40, cx=0.0):
    """A rounded rectangle section (X, Y), n points from the bottom centre round counter-clockwise."""
    hw = w / 2.0
    rt = min(rt, hw - 0.01, (yt - yb) / 2 - 0.01)
    rb = min(rb, hw - 0.01, (yt - yb) / 2 - 0.01)
    pts = [(0.0, yb)]
    m = 24

    def arc(c, r, a0, a1):
        for i in range(1, m + 1):
            a = a0 + (a1 - a0) * i / m
            pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    arc((hw - rb, yb + rb), rb, -math.pi / 2, 0.0)
    arc((hw - rt, yt - rt), rt, 0.0, math.pi / 2)
    arc((-(hw - rt), yt - rt), rt, math.pi / 2, math.pi)
    arc((-(hw - rb), yb + rb), rb, math.pi, 1.5 * math.pi)
    return [(x + cx, y) for x, y in resample(pts, n)]


def egg(w, yt, yb, n=40, p=2.6, comb=0.3, belly=0.12, left=None):
    """The stock's section: a superellipse narrowed toward the comb and a little at the belly.
    left(y) -> mm added on the left (-X) side (the cheekpiece)."""
    a, b = w / 2.0, (yt - yb) / 2.0
    yc = (yt + yb) / 2.0
    pts = []
    for i in range(400):
        t = -math.pi / 2 + 2 * math.pi * i / 400
        c, s = math.cos(t), math.sin(t)
        x = a * math.copysign(abs(c) ** (2 / p), c)
        y = b * math.copysign(abs(s) ** (2 / p), s)
        k = 1.0 - comb * max(0.0, y / b) ** 1.6 - belly * max(0.0, -y / b) ** 2.0
        x *= k
        if left and x < 0:
            x -= left(yc + y) * min(1.0, -x / (0.5 * a))
        pts.append((x, yc + y))
    return resample(pts, n)


def blend(r0, r1, u):
    return [(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for a, b in zip(r0, r1)]


def inset(ring, d, weight=None):
    """Move each point of a closed ring inward by d (weight(x, y) scales it)."""
    n = len(ring)
    s = 1.0 if sum(ring[i][0] * ring[(i + 1) % n][1] - ring[(i + 1) % n][0] * ring[i][1] for i in range(n)) > 0 else -1.0
    out = []
    for i in range(n):
        a, b = ring[i - 1], ring[(i + 1) % n]
        tx, ty = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, ty) or 1.0
        nx, ny = s * ty / L, -s * tx / L          # outward
        k = d * (weight(*ring[i]) if weight else 1.0)
        out.append((ring[i][0] - nx * k, ring[i][1] - ny * k))
    return out


# ---------------------------------------------------------------- solids
def loft(name, stations, caps=True):
    """Rings [(Z, [(X, Y)...])] (same count) joined along the gun; capped with fans."""
    bm = bmesh.new()
    rings = [[bm.verts.new(P(x, y, z)) for x, y in ring] for z, ring in stations]
    n = len(stations[0][1])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps:
        fs = [bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[-1])))]
        bmesh.ops.triangulate(bm, faces=fs)
    return _obj(name, bm)


def lathe(name, prof, seg=None, origin=(0, 0, 0), axis=(0, 0, 1), e1=(1, 0, 0), closed=False, mod=None, scale2=1.0):
    """Revolve [(a, r)] (a along `axis` from `origin`, real mm) round that axis. closed: the
    profile is a loop. mod(theta, a, r) -> r for flutes. scale2 squashes the e1 x axis direction."""
    seg = seg or SEG
    O, d = Vector(origin), Vector(axis).normalized()
    u = Vector(e1)
    u = (u - d * d.dot(u)).normalized()
    v = d.cross(u)
    bm = bmesh.new()
    rings = []
    for a, r in prof:
        ring = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            rr = mod(t, a, r) if (mod and r > 0) else r
            q = O + d * a + (u * math.cos(t) * scale2 + v * math.sin(t)) * rr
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


def box(name, x0, x1, y0, y1, z0, z1):
    return prism(name, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1)


def plan(name, outline, yb, yt):
    """A plan-view outline [(X, Z)] extruded up from yb(Z) to yt(Z) (functions or numbers)."""
    fb = yb if callable(yb) else (lambda z, v=yb: v)
    ft = yt if callable(yt) else (lambda z, v=yt: v)
    if callable(yb) or callable(yt):          # follow the curves: no edge longer than 3 mm
        dense = []
        for i in range(len(outline)):
            a, b = outline[i], outline[(i + 1) % len(outline)]
            k = max(1, int(math.dist(a, b) / 3.0))
            dense += [(a[0] + (b[0] - a[0]) * j / k, a[1] + (b[1] - a[1]) * j / k) for j in range(k)]
        outline = dense
    bm = bmesh.new()
    lo = [bm.verts.new(P(x, fb(z), z)) for x, z in outline]
    hi = [bm.verts.new(P(x, ft(z), z)) for x, z in outline]
    n = len(outline)
    fs = [bm.faces.new(lo), bm.faces.new(list(reversed(hi)))]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.triangulate(bm, faces=fs)
    return _obj(name, bm)


def front_prism(name, outline, z0, z1):
    """A section outline [(X, Y)] from Z = z0 to z1."""
    bm = bmesh.new()
    a = [bm.verts.new(P(x, y, z0)) for x, y in outline]
    b = [bm.verts.new(P(x, y, z1)) for x, y in outline]
    n = len(outline)
    fs = [bm.faces.new(a), bm.faces.new(list(reversed(b)))]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.triangulate(bm, faces=fs)
    return _obj(name, bm)


def sweep(name, path, secs, n=12, x=0.0):
    """A bar along a side-view path [(Z, Y)]: at each point a rounded section (w across X,
    t across the path) from secs[i] = (w, t)."""
    bm = bmesh.new()
    rings = []
    for i, (z, y) in enumerate(path):
        a = path[max(i - 1, 0)]
        b = path[min(i + 1, len(path) - 1)]
        tz, ty = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tz, ty) or 1.0
        nz, ny = -ty / L, tz / L
        w, t = secs[i]
        ring = []
        for px, py in rrect(w, t / 2, -t / 2, min(t, w) / 2 * 0.9, min(t, w) / 2 * 0.9, n):
            ring.append(bm.verts.new(P(x + px, y + ny * py, z + nz * py)))
        rings.append(ring)
    for ra, rb_ in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((ra[i], ra[j], rb_[j], rb_[i]))
    fs = [bm.faces.new(rings[0]), bm.faces.new(list(reversed(rings[-1])))]
    bmesh.ops.triangulate(bm, faces=fs)
    return _obj(name, bm)


def boolean(o, other, op):
    bpy.context.view_layer.update()
    m = o.modifiers.new("b", "BOOLEAN")
    m.object = other
    m.operation = op
    m.solver = "EXACT"
    bl.apply(o, m)
    bl._drop(other)
    return o


def cutall(o, cuts):
    """Carve every cutter out of o in one boolean (the cutters may overlap each other)."""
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


def paint(o, rgb, wear=0.0, wood=0.0, kind=(0.0, 0.0, 0.0)):
    """Vertex colours: col (rgb + edge wear), wd (wood), kind (x checkering allowed,
    y case colours + engraving, z spare)."""
    me = o.data
    for nm, val in (("col", (*rgb, wear)), ("wd", (wood, 0.0, 0.0, 1.0)), ("kind", (*kind, 1.0))):
        a = me.color_attributes.get(nm) or me.color_attributes.new(nm, "FLOAT_COLOR", "CORNER")
        for dd in a.data:
            dd.color = val
    return o


def join(objs, name):
    o = bl.join(objs, name)
    o.data.name = name
    return o


# ---------------------------------------------------------------- barrels (on the hinge)
def barrel_tubes():
    s = SEG if not HI else 48
    parts = []
    for sx in (-1, 1):
        axis = (-sx * 0.9, 0.0, -BLEN)
        prof = [(70, 0.0), (70, 8.55), (1.5, 8.6), (1.5, 9.75), (0, 9.75), (0, 14.3), (0.7, 15.0)]
        prof += [(a, r) for a, r in BARREL_R[1:]]
        prof += [(BLEN - 0.8, 11.85), (BLEN, 11.3), (BLEN, 9.4), (BLEN - 0.9, 8.3), (BLEN - 2.2, 7.45), (BLEN - 60, 7.45), (BLEN - 60, 0.0)]
        t = lathe("tube", prof, s, origin=(sx * 12.5, 0, 0), axis=axis, e1=(1, 0, 0))
        parts.append(paint(t, BLUED, 1.0))
    return parts


def rib_loft(name, z0, z1, top, hw, nst=24, bottom=False):
    """A rib between the barrels from Z z0 to z1: flat top at top(a), half width hw(a),
    reaching down into the valley; bottom=True: the bottom rib (mirrored)."""
    st = []
    for i in range(nst + 1):
        z = z0 + (z1 - z0) * i / nst
        a = -z
        r, bx = RB(a), BX(a)
        valley = math.sqrt(max(r * r - bx * bx, 0.1))
        yt, yb = top(a), valley - 3.0
        h = hw(a)
        ring = [(0, yb), (h, yb), (h, yt - 0.5), (h - 0.5, yt), (-(h - 0.5), yt), (-h, yt - 0.5), (-h, yb)]
        ring = resample(ring, 16)
        if bottom:
            ring = [(x, -y) for x, y in reversed(ring)]
        st.append((z, ring))
    return loft(name, st)


def quarter_rib():
    st = []
    zs = [0.0, -2.0] + [-20.0 - 10.0 * k for k in range(15)] + [-172.0, -175.0, -178.0]
    for z in zs:
        a = -z
        yt = 19.0 - 1.5 * a / 175.0
        if a > 170:
            yt = RB(a) - 0.4 + (yt - RB(a) + 0.4) * max(0.0, (178 - a) / 8.0)    # the front end ramps down
        w = 15.0 if a > 1 else 14.0
        st.append((z, rrect(w, yt, 5.0, 1.0, 0.2, 28)))
    q = loft("qrib", st)
    if HI:          # cross-filed top (no glare)
        cuts = []
        for k in range(100):
            z = -4.0 - k * 1.6
            if z < -168:
                break
            a = -z
            yt = 19.0 - 1.5 * a / 175.0
            cuts.append(box("g", -8, 8, yt - 0.35, yt + 1, z - 0.35, z + 0.35))
        cutall(q, cuts)
    return paint(q, BLUED, 0.6)


def express_sight():
    parts = []
    zc = -152.0
    yq = 19.0 - 1.5 * 152.0 / 175.0           # quarter rib top here (17.7)
    base = box("sbase", -9.0, 9.0, yq - 0.5, yq + 2.3, zc - 10.0, zc + 9.0)
    bev(base, 0.6, 2 if HI else 1)
    parts.append(paint(base, BLUED, 0.7))
    knuckle = lathe("sknuck", [(-9.6, 0.0), (-9.6, 1.9), (9.6, 1.9), (9.6, 0.0)], 12 if not HI else 20,
                    origin=(0, yq + 2.3, zc - 0.6), axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(knuckle, BLUED, 0.7))
    yb = yq + 2.0
    # the standing leaf: a V notch, a platinum line under it
    leaf = [(-11.0, yb), (11.0, yb), (11.0, yb + 9.4), (9.6, yb + 11.0), (2.6, yb + 11.0), (0.0, yb + 8.6 - (yb + 11.0 - 31.2) * 0),
            (-2.6, yb + 11.0), (-9.6, yb + 11.0), (-11.0, yb + 9.4)]
    # (bring the notch bottom to the sight line, Y 28.6)
    dy = 28.6 - (yb + 8.6)
    leaf = [(x, y + (dy if y > yb + 1 else 0.0)) for x, y in leaf]
    L = front_prism("leaf", leaf, zc - 1.1, zc + 1.1)
    bev(L, 0.35, 1, 40.0)
    parts.append(paint(L, BLUED, 0.8))
    line = front_prism("pline", [(-0.45, yb + 4.0), (0.45, yb + 4.0), (0.45, 28.2), (-0.45, 28.2)], zc + 1.05, zc + 1.25)
    parts.append(paint(line, PLAT, 0.0))
    # two folding leaves lying forward on the rib
    for k, (hw, yy) in enumerate(((9.6, yq + 2.3), (8.4, yq + 3.4))):
        z0 = zc - 2.0 - k * 0.6
        fl = plan("fleaf", [(-hw, z0), (hw, z0), (hw, z0 - 18.0 + k * 3), (hw - 2.0, z0 - 21.0 + k * 3), (-hw + 2.0, z0 - 21.0 + k * 3),
                            (-hw, z0 - 18.0 + k * 3)], yy, yy + 1.0)
        bev(fl, 0.3, 1, 40.0)
        parts.append(paint(fl, BLUED, 0.8))
    return parts


def front_sight():
    parts = []
    ramp = prism("ramp", [(-574.0, 9.0), (-574.0, 11.7), (-596.0, 17.6), (-604.0, 18.6), (-630.0, 18.9), (-633.5, 17.6),
                          (-633.5, 9.0)], -3.8, 3.8)
    if HI:
        cuts = []
        for k in range(14):
            z = -598.0 - k * 1.5
            cuts.append(box("rs", -5, 5, 18.3, 20, z - 0.3, z + 0.3))
        cutall(ramp, cuts)
    bev(ramp, 0.7, 2 if HI else 1)
    parts.append(paint(ramp, BLUED, 0.8))
    blade = prism("blade", [(-614.5, 18.0), (-614.5, 25.0), (-616.5, 27.6), (-621.5, 27.6), (-623.5, 24.5), (-623.5, 18.0)], -1.1, 1.1)
    bev(blade, 0.3, 1)
    parts.append(paint(blade, BLUED, 0.6))
    r = 1.7
    bead = lathe("bead", [(-r * math.cos(t), r * math.sin(t)) for t in np.linspace(0.0, math.pi, 7 if not HI else 12)],
                 10 if not HI else 18, origin=(0, 27.9, -618.6), axis=(0, 0, 1), e1=(1, 0, 0))
    parts.append(paint(bead, GOLD, 0.0))
    return parts


def lumps():
    o = box("lump", -8.5, 8.5, -33.5, -6.0, -84.0, -3.0)
    cuts = [box("gap", -9, 9, -40, -27.0, -46.0, -30.0),                 # between the rear and the front (hook) lump
            box("hookopen", -9, 9, -42, -27.0, -78.6, -65.4),            # the hook opens downward over the pin
            box("bite1", -9, 9, -34.5, -29.0, -12.0, -6.0),              # the bites for the underbolt
            box("bite2", -9, 9, -34.5, -29.0, -56.0, -50.0)]
    cuts.append(lathe("pinhole", [(-10, 0.0), (-10, 6.0), (10, 6.0), (10, 0.0)], 20, origin=PIN, axis=(1, 0, 0), e1=(0, 1, 0)))
    cutall(o, cuts)
    bev(o, 0.8 if HI else 0.6, 2 if HI else 1, 35.0)
    return paint(o, BLUED, 0.9)


def band():
    """The barrel band round both barrels with the sling swivel's lug and loop."""
    s = SEG if not HI else 40
    parts = []
    z0, z1 = -353.0, -367.0
    for sx in (-1, 1):
        a0 = -z0
        r = RB(a0)
        ring = lathe("band", [(0, r - 0.6), (0, r + 0.6), (0.7, r + 1.3), (z0 - z1 - 0.7, r + 1.3), (z0 - z1, r + 0.6),
                              (z0 - z1, r - 0.6)], s, origin=(sx * BX(a0), 0, z0), axis=(-sx * 0.9, 0, -BLEN), closed=True)
        parts.append(paint(ring, BLUED, 0.9))
    r = RB(360)
    lug = prism("lug", [(z0 + 1, -r + 4), (z1 - 1, -r + 4), (z1 + 1.5, -r - 7.0), (z0 - 1.5, -r - 7.0)], -3.4, 3.4)
    bev(lug, 0.6, 1)
    parts.append(paint(lug, BLUED, 0.8))
    pin = lathe("lpin", [(-4.2, 0.0), (-4.2, 1.6), (4.2, 1.6), (4.2, 0.0)], 10, origin=(0, -r - 4.2, -360), axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(pin, BLUED, 0.8))
    loop = ring_wire("loop", (0, -r - 13.5, -360), 8.0, 1.5, (1, 0, 0), (0, 1, 0))
    parts.append(paint(loop, BLUED, 1.0))
    return parts


def ring_wire(name, c, R, r, axis, e1):
    """A torus (a sling loop): centre c, ring radius R, wire r, round `axis`."""
    n1 = 14 if not HI else 28
    prof = [(r * math.sin(2 * math.pi * k / 8), R + r * math.cos(2 * math.pi * k / 8)) for k in range(8)]
    return lathe(name, prof, n1, origin=c, axis=axis, e1=e1, closed=True)


def forend_section(z, nn):
    """The splinter fore-end's section at Z: the barrels' undersides on top (0.5 clear),
    rounded sides and belly. At its rear (against the knuckle) it takes the action bar's
    section (53 wide, its top level with the bar's flats) and blends forward into the
    barrel-hugging splinter over 60 mm."""
    a = -z
    r, bx = RB(a) + 0.5, BX(a)
    u = min(1.0, max(0.0, (a - 84.0) / 216.0))
    k = smoothstep(80.0, 150.0, a)
    ytop_far = -5.0 + 1.0 * u
    hw_far = bx + math.sqrt(r * r - ytop_far * ytop_far) + 0.2
    ytop = -15.2 + (ytop_far + 15.2) * k
    hw = 26.4 + (hw_far - 26.4) * k
    yb = -37.0 + (3.0 + 10.0 * u ** 1.15) * k
    pts = []
    # down the right side to the belly (a superellipse quarter), on round the left side
    p = 2.4
    for i in range(1, 25):
        t = math.pi / 2 * i / 24
        pts.append((hw * abs(math.cos(t)) ** (2 / p), ytop + (yb - ytop) * abs(math.sin(t)) ** (2 / p)))
    pts = list(reversed(pts))       # (0, yb) ... (hw, ytop)
    right_side = pts
    left_side = [(-x, y) for x, y in reversed(pts)]
    # the top: in along the flat (at the rear) to the right barrel's underside, round it to
    # the valley, then the same on the left
    yc = max(-r + 0.05, ytop)
    xc = bx + math.sqrt(max(r * r - yc * yc, 0.0))
    ph0 = math.atan2(yc, xc - bx)
    ph1 = -math.pi + math.acos(min(1.0, bx / r))
    top_r = [(bx + r * math.cos(ph0 + (ph1 - ph0) * k_ / 16), r * math.sin(ph0 + (ph1 - ph0) * k_ / 16)) for k_ in range(17)]
    if hw - xc > 0.3:
        top_r = [(hw - 0.15, ytop)] + top_r
    top_l = [(-x, y) for x, y in reversed(top_r)]
    ring = right_side + top_r + top_l[1:] + left_side
    return resample(ring, nn)


FORE_Z0, FORE_Z1 = -300.5, -62.0     # tip, rear (the wood runs back past the knuckle and is cut round it)
IRON_Z = -100.0                      # the iron's front (its finial runs on forward under the wood)
IRON_TOP = -34.0                     # the iron's belly plate: from the wood's bottom up to here
KNUCKLE_R = 16.5                     # the fore-end's rear is cut round the pin at this radius


def knuckle_cut(r, x=40.0):
    """Side-view region behind the fore-end's rear face: above the bar's flats a vertical face
    just ahead of the knuckle, below it an arc round the pin (radius r) down to the bottom."""
    dy = -15.4 - PIN[1]
    dz = -math.sqrt(max(r * r - dy * dy, 0.0))
    th0 = math.atan2(dy, dz)
    th1 = 1.5 * math.pi
    out = [(PIN[2] + dz, 40.0), (PIN[2] + dz, -15.4)]
    for i in range(1, 25):
        t = th0 + (th1 - th0) * i / 24
        out.append((PIN[2] + r * math.cos(t), PIN[1] + r * math.sin(t)))
    out += [(-20.0, -70.0), (-20.0, 40.0)]
    return prism("kcut", out, -x, x)


def forend_stations(z_from, z_to, nn, nose=False):
    st = []
    zs = list(np.linspace(z_from, z_to, max(2, int(abs(z_to - z_from) / 12) + 1)))
    if nose:
        base = forend_section(FORE_Z0 + 6.0, nn)
        top_c = 0.0
        for z, k in ((FORE_Z0, 0.55), (FORE_Z0 + 0.8, 0.72), (FORE_Z0 + 2.2, 0.86), (FORE_Z0 + 4.0, 0.95)):
            st.append((z, [(x * (0.6 + 0.4 * k), top_c + (y - top_c) * k) for x, y in base]))
        zs = [z for z in zs if z > FORE_Z0 + 5.5]
    for z in zs:
        st.append((z, forend_section(z, nn)))
    return st


def iron_box():
    """The region the fore-end iron's belly plate takes (the wood is cut away there)."""
    return box("ironbox", -40, 40, -50.0, IRON_TOP, IRON_Z, -40.0)


def forend():
    nn = 40 if not HI else 72
    st = forend_stations(FORE_Z0, -110.0, nn, nose=True)
    st += [(z, forend_section(z, nn)) for z in (-100.0, -92.0, -84.0, -76.0, -68.0, FORE_Z1)]
    o = loft("forend", st)
    # its rear end fits round the knuckle; the iron's belly plate is let into its underside
    cutall(o, [knuckle_cut(KNUCKLE_R), iron_box()])
    if HI:
        bev(o, 0.4, 1, 40.0)
    paint(o, WOOD, 0.15, 1.0, (1.0, 0.0, 0.0))
    bl.set_origin(o, P(*PIN))
    o.name = o.data.name = "elephant_forend"
    return o


def forend_iron():
    """The fore-end iron: inside the wood, only its belly plate (flush with the wood's
    underside, its rear cut round the knuckle) and its finial show, plus the Anson rod."""
    nn = 40 if not HI else 72
    o = loft("iron", [(z, forend_section(z, nn)) for z in (IRON_Z - 1.0, -92.0, -84.0, -76.0, -68.0)])
    boolean(o, iron_box(), "INTERSECT")
    cutall(o, [knuckle_cut(KNUCKLE_R + 0.1)])
    bev(o, 0.3, 1, 40.0)
    parts = [paint(o, BLUED, 0.9)]
    # the iron's finial inlet along the belly
    def yb(z):
        return forend_section(z, 40)[0][1]
    fin = plan("finial", [(-6.5, IRON_Z + 0.5), (6.5, IRON_Z + 0.5), (5.5, IRON_Z - 16), (2.8, IRON_Z - 32), (0.0, IRON_Z - 40),
                          (-2.8, IRON_Z - 32), (-5.5, IRON_Z - 16)], lambda z: yb(z) + 1.2, lambda z: yb(z) - 0.5)
    bev(fin, 0.3, 1, 40.0)
    parts.append(paint(fin, BLUED, 0.8))
    # Anson push rod at the tip
    rod = lathe("anson", [(-2.0, 0.0), (-2.0, 3.0), (3.2, 3.0), (4.0, 2.4), (4.4, 0.0)], 12 if not HI else 20,
                origin=(0, -17.0, FORE_Z0 + 1.0), axis=(0, 0, -1), e1=(1, 0, 0))
    parts.append(paint(rod, BLUED, 1.0))
    return parts


def barrels():
    parts = barrel_tubes()
    parts.append(paint(rib_loft("rib", -170.0, -633.0, lambda a: RB(a) - 0.4, lambda a: 4.5 - 0.7 * (a - 170) / 463.0, 20), BLUED, 0.7))
    parts.append(paint(rib_loft("brib", -280.0, -633.0, lambda a: RB(a) - 0.6, lambda a: 4.0, 14, bottom=True), BLUED, 0.6))
    parts.append(quarter_rib())
    parts += express_sight()
    parts += front_sight()
    parts.append(lumps())
    parts += band()
    parts += forend_iron()
    o = join(parts, "elephant_barrels")
    bl.set_origin(o, P(*PIN))
    return o


EXT_O = (0.0, -6.0, 0.0)


def ejectors():
    """The ejector-extractor, split down the middle into its two legs as on an ejector gun
    (Southgate/Baker-pattern ejectors: each leg carries one rim and is kicked on its own, so
    only a fired case is thrown): the breech-face piece round the two rims, each half with
    its own leg running forward in the lumps. Both origins at its face (0, -6, 0); each
    slides back (+Z) 8 mm on extraction, the fired one's to 14 when its kicker trips."""
    out = {}
    for sx, nm in ((1, "elephant_ejector_r"), (-1, "elephant_ejector_l")):
        pl = front_prism("ext", [(-9.0, -14.5), (9.0, -14.5), (11.0, -11.0), (11.0, 2.5), (-11.0, 2.5), (-11.0, -11.0)], 0.15, -7.0)
        cuts = []
        for cx in (-1, 1):
            cuts.append(lathe("ch", [(-5, 0.0), (-5, 8.6), (12, 8.6), (12, 0.0)], 32, origin=(cx * 12.5, 0, 0), axis=(0, 0, -1)))
            cuts.append(lathe("rim", [(-5, 0.0), (-5, 9.8), (1.5, 9.8), (1.5, 0.0)], 32, origin=(cx * 12.5, 0, 0), axis=(0, 0, -1)))
        # the other leg's half (and a 0.3 mm split down the centre line)
        cuts.append(box("half", -14.0 * sx, -0.15 * sx, -16.0, 4.0, 1.0, -8.0) if sx > 0 else
                    box("half", 0.15, 14.0, -16.0, 4.0, 1.0, -8.0))
        cutall(pl, cuts)
        bev(pl, 0.3, 1, 40.0)
        leg = box("leg", 0.15, 3.2, -13.0, -7.0, -55.0, -6.5) if sx > 0 else box("leg", -3.2, -0.15, -13.0, -7.0, -55.0, -6.5)
        o = join([paint(pl, BLUED, 0.9), paint(leg, BLUED, 0.3)], nm)
        bl.set_origin(o, P(*EXT_O))
        out[nm] = o
    return out


# ---------------------------------------------------------------- the action (on the root)
def action_sec(z, nn):
    w = WID(z)
    yt = TOP(z)
    yb = -40.0 - 4.0 * min(1.0, max(0.0, z) / 70.0)
    return rrect(w, yt, yb, 13.0, 10.0, nn)


def _arc3(p0, p1, p2, n):
    """n+1 points on the circle through p0, p1, p2 (from p0 by way of p1 to p2)."""
    (ax, ay), (bx, by), (cx, cy) = p0, p1, p2
    d = 2 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by))
    ux = ((ax * ax + ay * ay) * (by - cy) + (bx * bx + by * by) * (cy - ay) + (cx * cx + cy * cy) * (ay - by)) / d
    uy = ((ax * ax + ay * ay) * (cx - bx) + (bx * bx + by * by) * (ax - cx) + (cx * cx + cy * cy) * (bx - ax)) / d
    r = math.hypot(ax - ux, ay - uy)
    t0, t1, t2 = (math.atan2(q[1] - uy, q[0] - ux) for q in (p0, p1, p2))
    # go from t0 to t2 the way that passes t1
    def norm(t):
        return (t - t0) % (2 * math.pi)
    span = norm(t2)
    sgn = 1.0 if norm(t1) < span else -1.0
    if sgn < 0:
        span = 2 * math.pi - span
    return [(ux + r * math.cos(t0 + sgn * span * i / n), uy + r * math.sin(t0 + sgn * span * i / n)) for i in range(n + 1)]


# the action's back in the side view (the region kept): the boxlock's scalloped back, a convex
# arc bulging back from the strap down to the trigger plate, with a fleur point at its top and
# its bottom (the stock's head is cut to the same line)
SCALLOP = ([(-5, 40), (-5, -60), (64, -60), (66, -44.0), (98.0, -44.0), (106.5, -44.6), (101.0, -41.2)]
           + _arc3((101.6, -40.2), (107.2, -29.5), (101.8, -18.6), 16)
           + [(100.2, -16.8), (106.5, -13.6), (112, -11.0), (112, 40)])


def action_body():
    nn = 44 if not HI else 80
    # the bar under the barrels, its knuckle round the pin
    st = []
    for z in [-92.0, -86.0, -78.0, -60.0, -40.0, -20.0, 0.0, 6.0]:
        u = (z + 92.0) / 98.0
        st.append((z, rrect(52.0 + 2.0 * min(1.0, u * 1.1), -15.4, -38.0 - 2.0 * min(1.0, u * 1.1), 1.2, 10.0, nn)))
    bar = loft("bar", st)
    arc = []
    dy0, dy1 = -15.4 - PIN[1], -40.0 - PIN[1]
    a0 = math.atan2(dy0, -math.sqrt(16.0 ** 2 - dy0 ** 2))           # up and forward of the pin
    a1 = math.atan2(dy1, -math.sqrt(16.0 ** 2 - dy1 ** 2))           # down and forward
    if a1 < a0:
        a1 += 2 * math.pi
    K = 24 if HI else 12
    for k in range(K + 1):
        t = a0 + (a1 - a0) * k / K
        arc.append((PIN[2] + 16.0 * math.cos(t), PIN[1] + 16.0 * math.sin(t)))
    prof = [(arc[0][0], 30.0)] + arc + [(arc[-1][0] + 4, -52.0), (20.0, -52.0), (20.0, 30.0)]
    boolean(bar, prism("knuckle", prof, -40, 40), "INTERSECT")
    # the slot the lumps drop into, and the cross pin across it
    cutall(bar, [box("slot", -9.2, 9.2, -34.5, -15.0, -80.5, -2.5)])
    # the body: the standing breech and the action's sides, tapering back to the fleur
    st = []
    for z in [0.0, 0.6, 12.0, 24.0, 36.0, 48.0, 60.0, 70.0, 80.0, 90.0, 98.0, 106.0, 112.0]:
        sec = action_sec(z, nn)
        if z == 0.0:
            sec = inset(sec, 0.6)
        st.append((z, sec))
    body = loft("body", st)
    boolean(body, prism("fleur", SCALLOP, -40, 40), "INTERSECT")
    # the top lever's recess in the strap (the lever lies flush in it)
    cutall(body, lever_recess())
    # the fences: a domed shell behind each barrel round its striker, 18 mm in radius on the
    # bore axis (61 across both against the 54.5 body), sweeping back into the body's sides
    fences = []
    for sx in (-1, 1):
        prof = [(0.0, 0.0), (0.0, 17.2), (0.5, 17.85), (1.5, 18.0)]
        for a in (3.0, 5.0, 7.0, 9.0, 11.0, 13.0, 14.5, 15.8, 16.8, 17.5):
            prof.append((a, math.sqrt(max(18.0 ** 2 - (a + 0.8) ** 2, 0.0)) * (1.0 - 0.012 * a)))
        prof.append((18.2, 0.0))
        f = lathe("fence", prof, 32 if not HI else 64, origin=(sx * 12.5, 0, 0), axis=(0, 0, 1))
        fences.append(f)
    if HI:
        bev(bar, 0.6, 2, 40.0)
        bev(body, 0.6, 2, 40.0)
    else:
        bev(bar, 0.5, 1, 40.0)
    parts = [paint(bar, CASE, 0.6, 0.0, (0, 1, 0)), paint(body, CASE, 0.6, 0.0, (0, 1, 0))]
    parts += [paint(f, CASE, 0.6, 0.0, (0, 1, 0)) for f in fences]
    # the cross pin in the slot, its heads on both sides; the tumbler pins; firing-pin bushings
    xp = lathe("xpin", [(-27.4, 0.0), (-27.4, 5.8), (27.4, 5.8), (27.4, 0.0)], 16 if not HI else 28, origin=PIN, axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(xp, CASE, 0.4, 0.0, (0, 1, 0)))
    for sx in (-1, 1):
        for (yy, zz, rr) in ((PIN[1], PIN[2], 5.5), (-21.0, 30.0, 3.2), (-29.0, 48.0, 3.2)):
            xw = 26.0 if zz < 0 else WID(zz) / 2.0
            hd = lathe("phead", [(-1.0, 0.0), (-1.0, rr), (0.25, rr), (0.45, rr - 0.6), (0.45, 0.0)], 14 if not HI else 24,
                       origin=(sx * xw, yy, zz), axis=(sx, 0, 0), e1=(0, 1, 0))
            if HI and rr > 4:
                cutall(hd, [box("slot", sx * (xw - 0.2), sx * (xw + 1.0), yy - 0.4, yy + 0.4, zz - 6, zz + 6)])
            parts.append(paint(hd, CASE, 0.5, 0.0, (0, 0.3, 0)))
        bush = lathe("bush", [(-0.8, 0.0), (-0.8, 3.6), (0.05, 3.6), (0.05, 0.0)], 14, origin=(sx * 12.5, 0, 0), axis=(0, 0, -1))
        parts.append(paint(bush, BLUED, 0.5))
        fp = lathe("fpin", [(-0.8, 0.0), (-0.8, 1.0), (0.1, 1.0), (0.1, 0.0)], 8, origin=(sx * 12.5, 0, 0), axis=(0, 0, -1))
        parts.append(paint(fp, BLUED_DK, 0.0))
    return parts


def tangs():
    parts = []
    # the top strap's tang, inlet in the wrist
    tg = plan("tang", [(-7.5, 98.0), (7.5, 98.0), (6.5, 130.0), (5.0, 152.0), (3.0, 160.0), (0.0, 162.0), (-3.0, 160.0),
                       (-5.0, 152.0), (-6.5, 130.0)], lambda z: TOP(z) - 2.0, lambda z: TOP(z) + 0.7)
    bev(tg, 0.6, 2 if HI else 1, 35.0)
    parts.append(paint(tg, CASE, 0.6, 0.0, (0, 1, 0)))
    sc = lathe("tscrew", [(-1, 0.0), (-1, 3.0), (0.3, 3.0), (0.6, 2.4), (0.6, 0.0)], 12, origin=(0, TOP(146) + 0.5, 146),
               axis=(0, 1, 0.3), e1=(1, 0, 0))
    parts.append(paint(sc, CASE, 0.5, 0.0, (0, 0.3, 0)))
    # the trigger plate's tang under the wrist (the guard's front screws into it)
    def pb(z):
        return min(-43.0, BOT(z)) if z > 66 else -42.5
    tp = plan("tplate", [(-7.5, 40.0), (7.5, 40.0), (7.5, 110.0), (6.0, 124.0), (0.0, 130.0), (-6.0, 124.0), (-7.5, 110.0)],
              lambda z: pb(z) - 0.8, lambda z: pb(z) + 2.0)
    bev(tp, 0.5, 1, 35.0)
    parts.append(paint(tp, CASE, 0.5, 0.0, (0, 1, 0)))
    return parts


def guard_and_triggers():
    parts = []
    path = [(44.0, -42.0), (45.5, -49.0), (49.5, -57.0), (56.0, -65.0), (65.0, -72.5), (76.0, -78.0), (88.0, -80.2), (98.0, -79.6),
            (105.0, -76.6), (109.2, -72.4), (111.6, -68.6)]
    secs = [(9.5, 3.4)] * len(path)
    for zt in np.arange(114.0, 141.0, 3.0):          # the tang down the grip's front
        path.append((float(zt), BOT(float(zt)) - 1.1))
        secs.append((max(7.0, 11.0 - (zt - 112.0) * 0.14), 2.4))
    secs[0] = (11.0, 3.4)
    g = sweep("guard", path, secs, 12 if not HI else 20)
    parts.append(paint(g, BLUED, 1.0))
    sc = lathe("gscrew", [(-1, 0.0), (-1, 2.6), (0.3, 2.6), (0.5, 2.0), (0.5, 0.0)], 12, origin=(0, BOT(131) - 2.3, 131),
               axis=(0, -0.77, 0.64), e1=(1, 0, 0))
    parts.append(paint(sc, BLUED, 0.6))
    # the triggers: front (right barrel), rear (left barrel): flat blades, 6 mm across the
    # finger face, 3 mm thick, edges rounded; the front one curved, the rear one straighter
    for path, s0, s1 in (([(70.3, -43.0), (70.4, -48.0), (70.7, -54.0), (71.6, -60.0), (73.3, -65.8), (75.8, -70.6), (78.2, -73.0)], 3.3, 2.6),
                         ([(91.0, -46.0), (91.2, -52.0), (91.8, -57.5), (92.9, -62.8), (94.8, -67.4), (97.2, -70.8), (99.2, -72.4)], 3.3, 2.6)):
        n = len(path)
        secs = [(6.2 - 0.8 * i / (n - 1), s0 - (s0 - s1) * i / (n - 1)) for i in range(n)]
        t = sweep("trigger", path, secs, 12 if not HI else 20)
        parts.append(paint(t, BLUED, 1.0))
    return parts


def _cap_pt(along, out):
    """A side-view point on the grip cap's frame: `along` mm from its front corner CAP_F
    toward CAP_R, `out` mm out of the face (CAP_N)."""
    return (CAP_F[0] + CAP_D[0] * along + CAP_N[0] * out, CAP_F[1] + CAP_D[1] * along + CAP_N[1] * out)


def cap_region(t0, t1, ahead=40.0):
    """Side-view region beyond the cap's plane, from t0 to t1 mm out of it, bounded at the rear
    by the line through CAP_R square to the face (the wood behind there is the belly)."""
    L = _cl
    pts = [_cap_pt(-ahead, t0), _cap_pt(L, t0), _cap_pt(L, t1), _cap_pt(-ahead, t1)]
    return prism("capr", pts, -40, 40)


def grip_cap():
    """The steel grip cap: the grip's own end (the stock's sections below the cap's plane),
    CAP_T thick with a domed face, its rim flush with the wood's edge."""
    nn = 56 if not HI else 112
    o = stock_wood_raw(nn)
    boolean(o, cap_region(0.0, CAP_T + 1.0), "INTERSECT")
    # the domed face: a big sphere whose crown is CAP_T out of the plane at the cap's middle
    Rs = 100.0
    mid = _cap_pt(_cl * 0.5, CAP_T - Rs)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64 if HI else 40, ring_count=32 if HI else 20, radius=Rs / 1000.0,
                                         location=P(0.0, mid[1], mid[0]))
    sph = bpy.context.object
    boolean(o, sph, "INTERSECT")
    bev(o, 0.6 if HI else 0.5, 2 if HI else 1, 35.0)
    return paint(o, BLUED, 0.9)


def rear_stud():
    z = 386.0
    y = BOT(z)
    ax = (0.0, -0.93, -0.37)
    stud = lathe("stud", [(-3.0, 0.0), (-3.0, 5.0), (0.6, 5.0), (1.2, 4.4), (1.2, 3.0), (6.0, 3.0), (6.8, 3.6), (9.4, 3.6), (9.4, 0.0)],
                 12 if not HI else 20, origin=(0, y, z), axis=ax, e1=(1, 0, 0))
    loop = ring_wire("sloop", (0.0, y - 15.0, z - 5.0), 8.5, 1.5, (1, 0, 0), (0, 1, 0))
    return [paint(stud, BLUED, 0.9), paint(loop, BLUED, 1.0)]


def action():
    parts = action_body()
    parts += tangs()
    parts += guard_and_triggers()
    parts.append(grip_cap())
    parts += rear_stud()
    return join(parts, "elephant_action")


# ---------------------------------------------------------------- the stock
def cheek(z):
    """The cheekpiece on the left: an oval raised panel (6 mm) below the comb, Z 250..420."""
    if not 248.0 < z < 422.0:
        return None
    def f(y):
        yc = TOP(z) - 31.0
        r = ((z - 335.0) / 86.0) ** 4 + ((y - yc) / 23.0) ** 4
        return 6.0 * min(1.0, max(0.0, (1.0 - r) * 3.0))
    return f


def cap_plane_y(z):
    """The grip cap's plane in the side view: its Y at Z."""
    return CAP_F[1] + (z - CAP_F[0]) * CAP_D[1] / CAP_D[0]


def stock_ring(w, yt, yb, nn, left=None):
    """The stock's section: flat-ish sides, the comb rounded over (and a little narrower) near
    the top, the belly rounded under; the roundings are set in mm from the top and bottom, so
    the sides run on smoothly however the section's height changes along the stock."""
    a = w / 2.0
    H = yt - yb
    Rt, Rb, p = min(17.0, H * 0.45), min(13.0, H * 0.4), 2.3

    def g(d, R):
        u = 1.0 - min(max(d / R, 0.0), 1.0)
        return (1.0 - u ** p) ** (1.0 / p)

    right = []
    M = 60
    for i in range(M + 1):
        y = yb + H * (1.0 - math.cos(math.pi * i / M)) / 2.0
        dt, db = yt - y, y - yb
        hx = a * g(dt, Rt) * g(db, Rb)
        hx *= 1.0 - 0.2 * max(0.0, 1.0 - dt / 26.0) ** 1.5           # the comb narrower
        hx *= 1.0 - 0.07 * max(0.0, 1.0 - db / 22.0) ** 1.5          # the belly a little
        right.append((hx, y))
    lft = []
    for x, y in reversed(right[1:-1]):
        xl = -x
        if left:
            xl -= left(y) * min(1.0, x / (0.5 * a))
        lft.append((xl, y))
    return resample(right + lft, nn)


def stock_sec(z, nn):
    w, yt = WID(z), TOP(z)
    yb = BOT(z)
    if CAP_F[0] - 4.0 < z < CAP_R[0] + 4.0:
        # under the cap the sections only reach a little past its plane (the cut trims them):
        # the grip's sides stay smooth however the line runs below
        yb = max(yb, cap_plane_y(z) - CAP_T - 3.0)
    if z <= 112.0:
        return rrect(w, yt, yb, 13.0, 10.0, nn)
    e = stock_ring(w, yt, yb, nn, left=cheek(z))
    if z < 165.0:
        u = smoothstep(112.0, 165.0, z)
        return blend(rrect(w, yt, yb, 13.0, 10.0, nn), e, u)
    return e


WOOD_END = 428.0
BUTT = 448.0            # LOP 380 mm (14.95") from the front trigger's face


def stock_wood_raw(nn):
    """The stock's wood as one loft of its sections, before any cut."""
    zs = [60.0, 70.0, 80.0, 90.0, 100.0, 106.0, 112.0, 120.0, 128.0, 136.0, 144.0, 152.0, 158.0, 164.0, 170.0, 176.0, 182.0,
          188.0, 193.0, 197.0, 199.0, 201.0, 203.0, 206.0, 210.0, 215.0, 220.0, 226.0, 232.0, 240.0, 248.0, 256.0, 264.0, 272.0,
          280.0, 292.0, 305.0, 320.0, 340.0, 360.0, 375.0, 388.0, 398.0, 406.0, 412.0, 417.0, 421.0, 426.5]
    st = [(z, inset(stock_sec(z, nn), 0.35)) for z in zs]
    st.append((WOOD_END, inset(stock_sec(WOOD_END, nn), 0.6)))
    return loft("stock", st)


def stock():
    nn = 56 if not HI else 112
    wood = stock_wood_raw(nn)
    # the wood starts where the action's fleur back ends (no wood under the steel, which
    # would fight it for depth in the viewmodel's squeezed depth range), and stops at the
    # grip cap's plane
    cutall(wood, [prism("fleurcut", SCALLOP, -40, 40), cap_region(0.0, 40.0)])
    paint(wood, WOOD, 0.15, 1.0, (1.0, 0.0, 0.0))
    # the pad: dark rubber, a touch proud of the wood, the butt face rounded at its edges
    pr = stock_sec(WOOD_END, nn)
    pst = [(WOOD_END, inset(pr, 0.3)), (WOOD_END + 1.0, inset(pr, -0.2)), (BUTT - 2.0, inset(pr, -0.2)), (BUTT - 0.7, inset(pr, 1.2)),
           (BUTT, inset(pr, 3.4))]
    pad = loft("pad", pst)
    if HI:
        grooves = []
        for k in range(6):
            zz = WOOD_END + 3.0 + k * 2.6
            grooves.append(loft("pg", [(zz - 0.4, inset(pr, -3.0)), (zz + 0.4, inset(pr, -3.0))]))
        cutter = bl.cutters(grooves)
        boolean(cutter, loft("pk", [(WOOD_END - 1, inset(pr, 0.25)), (BUTT + 1, inset(pr, 0.25))]), "DIFFERENCE")
        cutall(pad, [cutter])
    paint(pad, PAD, 0.05)
    spacer = loft("spacer", [(WOOD_END - 0.0, inset(pr, 0.35)), (WOOD_END + 1.0, inset(pr, 0.35))])
    paint(spacer, BLUED_DK, 0.0)
    return join([wood, pad, spacer], "elephant_stock")


# ---------------------------------------------------------------- small moving parts
LEVER_Z = 16.0
SAFETY_Z = 80.0
LEVER_TILT = math.atan2(TOP(LEVER_Z) - TOP(70.0), 70.0 - LEVER_Z)         # the strap's slope under the lever (rad)
SAFETY_TILT = math.atan2(TOP(74.0) - TOP(98.0), 24.0)


def local_obj(o, origin, tilt):
    """Turn a part modelled flat at the frame origin (local Y up, +Z back) into place:
    its origin at `origin` (real mm), tilted about X by `tilt` (the strap's slope, rear down),
    the object keeping the turn (the game's node carries it)."""
    o0 = P(0, 0, 0)
    for v in o.data.vertices:
        v.co -= o0
    o.location = P(*origin)
    o.rotation_euler = (tilt, 0.0, 0.0)
    return o


def strap_local(zl, z0, tilt):
    """The strap's surface height (mm) above the flat frame tilted by `tilt` at (0, TOP(z0), z0),
    zl mm back along that frame (the frame touches the strap at zl = 0)."""
    c, s_ = math.cos(tilt), math.sin(tilt)
    y0 = TOP(z0)
    yl = 0.0
    for _ in range(8):
        Z = z0 + zl * c + yl * s_
        Y = y0 + yl * c - zl * s_
        yl += (TOP(Z) - Y) * c
    return yl


# the top lever in its own flat frame (X right, Z back from the spindle): the arm lies back
# along the strap, swinging right into the thumb piece
LEVER_ARM = [(-5.6, 0.0), (5.6, 0.0), (5.0, 30.0), (9.0, 42.0), (11.0, 50.0), (10.6, 55.0), (8.0, 58.0), (2.0, 58.5),
             (-3.2, 56.0), (-4.6, 50.0), (-4.6, 36.0)]
LEVER_R = 9.6           # the boss
LEVER_SINK = 2.0        # how deep the lever lies in its recess (its top flush with the strap)


def _offset_outline(poly, d):
    """A closed outline pushed out by d (mm)."""
    n = len(poly)
    area = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n))
    sg = 1.0 if area > 0 else -1.0
    out = []
    for i in range(n):
        a, b = poly[i - 1], poly[(i + 1) % n]
        tx, ty = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, ty) or 1.0
        out.append((poly[i][0] + sg * ty / L * d, poly[i][1] - sg * tx / L * d))
    return out


def lever_recess():
    """Cutters for the strap: the lever's outline and boss, 0.35 mm round, LEVER_SINK + 0.2 deep."""
    arm = plan("rarm", _offset_outline(LEVER_ARM, 0.35), -LEVER_SINK - 0.2, 8.0)
    boss = lathe("rboss", [(-LEVER_SINK - 0.2, 0.0), (-LEVER_SINK - 0.2, LEVER_R + 0.35), (8.0, LEVER_R + 0.35), (8.0, 0.0)], 32,
                 origin=(0, 0, 0), axis=(0, 1, 0), e1=(1, 0, 0))
    out = []
    for c in (arm, boss):
        local_obj(c, (0.0, TOP(LEVER_Z), LEVER_Z), LEVER_TILT)
        bl._active(c)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        out.append(c)
    return out


def lever():
    """The top lever: set flush into its recess in the strap, its top following the strap's
    curve; only the thumb piece at the rear right stands ~3 mm proud."""
    s = 24 if not HI else 48
    parts = []

    def top(zl):
        return strap_local(zl, LEVER_Z, LEVER_TILT) + 3.0 * smoothstep(36.0, 52.0, zl)
    boss = lathe("boss", [(-LEVER_SINK, 0.0), (-LEVER_SINK, LEVER_R), (-0.6, LEVER_R), (0.0, LEVER_R - 0.6), (0.0, 0.0)], s,
                 origin=(0, 0, 0), axis=(0, 1, 0), e1=(1, 0, 0))
    parts.append(boss)
    spindle = lathe("spindle", [(-7.0, 0.0), (-7.0, 4.2), (0.2, 4.2), (0.2, 0.0)], 12, origin=(0, 0, 0), axis=(0, 1, 0), e1=(1, 0, 0))
    parts.append(spindle)
    arm = plan("arm", LEVER_ARM, -LEVER_SINK, top)
    if HI:
        bev(arm, 0.6, 3, 35.0)
        cutall(arm, [box("tg", 3.0, 12.5, top(48.0) - 0.4, top(48.0) + 3, zz - 0.35, zz + 0.35) for zz in (44.0, 46.4, 48.8, 51.2, 53.6)])
    else:
        bev(arm, 0.6, 1, 35.0)
    parts.append(arm)
    o = join([paint(p, CASE, 0.9, 0.0, (0, 0.5, 0)) for p in parts], "elephant_lever")
    return local_obj(o, (0.0, TOP(LEVER_Z), LEVER_Z), LEVER_TILT)


def safety():
    plate = plan("splate", [(-4.4, -2.0), (4.4, -2.0), (4.4, 16.0), (0.0, 18.5), (-4.4, 16.0)], -0.8, 0.7)
    bev(plate, 0.4, 1, 35.0)
    knob = plan("sknob", [(-4.0, 2.0), (4.0, 2.0), (4.0, 12.0), (-4.0, 12.0)], 0.5, 3.8)
    bev(knob, 1.0 if HI else 0.9, 2, 35.0)
    if HI:
        cutall(knob, [box("kg", -5, 5, 3.3, 5, 2.6 + k * 1.4 - 0.3, 2.6 + k * 1.4 + 0.3) for k in range(7)])
    o = join([paint(plate, BLUED, 0.6), paint(knob, BLUED, 1.0)], "elephant_safety")
    return local_obj(o, (0.0, TOP(SAFETY_Z), SAFETY_Z), SAFETY_TILT)


COCK_O = (27.0, -6.0, 40.0)


def cock():
    pin = lathe("cock", [(-3.5, 0.0), (-3.5, 2.3), (0.0, 2.3), (0.5, 2.1), (0.9, 1.5), (1.1, 0.0)], 12 if not HI else 20,
                origin=COCK_O, axis=(1, 0, 0), e1=(0, 1, 0))
    paint(pin, GOLD, 0.0)
    o = join([pin], "elephant_cock")
    bl.set_origin(o, P(*COCK_O))
    return o


def cartridge():
    s = 16 if not HI else 32
    case = lathe("case", [(0.0, 0.0), (0.0, 9.5), (1.35, 9.5), (1.6, 8.4), (70.0, 7.95), (76.0, 7.8), (76.0, 7.2), (60.0, 7.2), (60.0, 0.0)],
                 s, origin=(0, 0, 0), axis=(0, 0, -1))
    if HI:
        cutall(case, [lathe("primer", [(-1, 0.0), (-1, 2.9), (0.15, 2.9), (0.15, 0.0)], 24, origin=(0, 0, 0), axis=(0, 0, -1))])
    paint(case, BRASS, 0.3)
    bullet = lathe("bullet", [(74.0, 0.0), (74.0, 7.42), (84.0, 7.4), (87.5, 7.0), (90.2, 5.9), (92.4, 4.0), (93.6, 2.0), (94.0, 0.0)],
                   s, origin=(0, 0, 0), axis=(0, 0, -1))
    paint(bullet, NICKEL, 0.2)
    pr = lathe("prim", [(-0.1, 0.0), (-0.1, 2.75), (0.1, 2.75), (0.1, 0.0)], s, origin=(0, 0, 0), axis=(0, 0, -1))
    paint(pr, (0.5, 0.33, 0.12), 0.0)
    o = join([case, bullet, pr], "elephant_round")
    bl.set_origin(o, P(0, 0, 0))
    return o


def build(hi):
    global HI, SEG
    HI, SEG = hi, (48 if hi else 24)
    return {"elephant_action": action(), "elephant_stock": stock(), "elephant_barrels": barrels(),
            "elephant_forend": forend(), **ejectors(), "elephant_lever": lever(),
            "elephant_safety": safety(), "elephant_cock": cock(), "elephant_round": cartridge()}


KEEP_TURN = ("elephant_lever", "elephant_safety")     # their meshes stay in the strap's tilted frame


# ---------------------------------------------------------------- material + bake
def finish(o, name, hi):
    """Every part's colour from its vertex colours: metal edges worn bright (alpha = wear), a
    faint mottle, dark figured walnut where 'wd' says wood; world-space point-pattern
    checkering on the wood's grip and fore-end panels; the action French grey with soft
    traces of case colour and fine scroll engraving only at its borders, fences and fleur
    ('kind')."""
    g = mats._G(o, name)
    nt = g.nt
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    wd = nt.nodes.new("ShaderNodeAttribute")
    wd.attribute_name = "wd"
    kd = nt.nodes.new("ShaderNodeAttribute")
    kd.attribute_name = "kind"
    ksep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(kd.outputs["Color"], ksep.inputs[0])
    base = at.outputs["Color"]
    mott = g.ramp(g.noise(90.0, 4, 0.5), (0.95, 0.95, 0.95), (1.03, 1.03, 1.03))
    c = g.mix(base, mott, 1.0, "MULTIPLY")
    # real-mm position (X right, Y up from the bore, Z back from the breech)
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sp = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sp.inputs[0])
    Xr = g.math("MULTIPLY", sp.outputs["X"], 1000.0)
    Zr = g.math("ADD", g.math("MULTIPLY", sp.outputs["Y"], -1000.0), -BREECH_Z * 1000.0)
    Yr = g.math("ADD", g.math("MULTIPLY", sp.outputs["Z"], 1000.0), -BORE_Y * 1000.0)

    def band_(x, a, b, f=1.2):
        lo_ = g.math("MINIMUM", g.math("MAXIMUM", g.math("DIVIDE", g.math("SUBTRACT", x, a), f), 0.0), 1.0)
        hi_ = g.math("MINIMUM", g.math("MAXIMUM", g.math("DIVIDE", g.math("SUBTRACT", b, x), f), 0.0), 1.0)
        return g.math("MULTIPLY", lo_, hi_)

    def lin(kz, ky, c0):
        """kz * Z + ky * Y + c0 (real mm)."""
        return g.math("ADD", g.math("ADD", g.math("MULTIPLY", Zr, kz), g.math("MULTIPLY", Yr, ky)), c0)

    def pos(x, f=1.0):
        return g.math("MINIMUM", g.math("MAXIMUM", g.math("DIVIDE", x, f), 0.0), 1.0)

    # French grey: the action's grey with only the softest traces of case colour
    case = ksep.outputs["Green"]
    m1 = g.noise(14.0, 3, 0.5, distort=0.8)
    tint = g.ramp(m1, (0.9, 0.94, 1.08), (1.06, 1.02, 0.92), 0.35, 0.65)
    tint = g.mix((1.0, 1.0, 1.0), tint, 0.5)
    c = g.mix(c, g.mix(c, tint, 1.0, "MULTIPLY"), case)
    # fine scroll engraving, only in the borders: the fences and standing breech (Z -2..17), the
    # fleur back (Z > 86), along the bottom edge of the sides and the bar's top edge, and under
    # the strap's edges; the flats between stay plain
    # dense scrollwork: an Archimedean spiral round the feature point of each 5 mm Voronoi cell,
    # turning one way or the other cell by cell
    pcs = nt.nodes.new("ShaderNodeVectorMath")
    pcs.operation = "SCALE"
    nt.links.new(geo.outputs["Position"], pcs.inputs[0])
    pcs.inputs["Scale"].default_value = 200.0
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 1.0
    nt.links.new(pcs.outputs[0], vor.inputs["Vector"])
    dv = nt.nodes.new("ShaderNodeVectorMath")
    dv.operation = "SUBTRACT"
    nt.links.new(pcs.outputs[0], dv.inputs[0])
    nt.links.new(vor.outputs["Position"], dv.inputs[1])
    dsp = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(dv.outputs[0], dsp.inputs[0])
    rlen = nt.nodes.new("ShaderNodeVectorMath")
    rlen.operation = "LENGTH"
    nt.links.new(dv.outputs[0], rlen.inputs[0])
    rr_ = rlen.outputs["Value"]
    ang = g.math("ARCTAN2", dsp.outputs["Z"], dsp.outputs["Y"])
    csep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(vor.outputs["Color"], csep.inputs[0])
    turn = g.math("SUBTRACT", g.math("MULTIPLY", g.math("GREATER_THAN", csep.outputs["Red"], 0.5), 2.0), 1.0)
    spiral = g.math("SUBTRACT", g.math("DIVIDE", rr_, 0.12), g.math("MULTIPLY", g.math("DIVIDE", ang, 2 * math.pi), turn))
    stri = g.math("ABSOLUTE", g.math("SUBTRACT", g.math("MULTIPLY", g.math("FRACT", spiral), 2.0), 1.0))
    lines = g.ramp(stri, (0, 0, 0), (1, 1, 1), 0.58, 0.78)
    lines = g.math("MULTIPLY", lines, g.ramp(rr_, (1, 1, 1), (0, 0, 0), 0.4, 0.52))
    zone = g.math("MAXIMUM", band_(Zr, -2.0, 17.0, 1.0), pos(g.math("SUBTRACT", Zr, 86.0), 1.0))
    zone = g.math("MAXIMUM", zone, g.math("MULTIPLY", band_(Zr, -95.0, 0.0), band_(Yr, -21.0, -14.0, 0.8)))   # the bar's top edge
    sides = pos(g.math("SUBTRACT", g.math("ABSOLUTE", Xr), 19.0), 1.0)                 # the action's sides only
    zone = g.math("MAXIMUM", zone, g.math("MULTIPLY", sides, band_(Yr, -41.0, -36.0, 0.8)))
    zone = g.math("MAXIMUM", zone, g.math("MULTIPLY", sides, pos(lin(0.29, 1.0, -13.5 + 9.0), 1.0)))   # under the strap's edge
    zone = g.math("MULTIPLY", zone, band_(Zr, -95.0, 112.0))
    outline = g.math("MULTIPLY", g.ramp(g.math("ABSOLUTE", g.math("SUBTRACT", zone, 0.5)), (1, 1, 1), (0, 0, 0), 0.25, 0.45), band_(Zr, -95.0, 112.0))
    emask = g.math("MULTIPLY", g.math("MULTIPLY", zone, case), lines)
    emask = g.math("MAXIMUM", g.math("MULTIPLY", emask, 0.55), g.math("MULTIPLY", g.math("MULTIPLY", outline, case), 0.7))
    # the border line round the engraved panels (a fine cut)
    c = g.mix(c, (0.025, 0.025, 0.03), emask)
    # edge wear
    edge = g.ramp(geo.outputs["Pointiness"], (0, 0, 0), (1, 1, 1), 0.53, 0.6)
    wear = g.math("MULTIPLY", edge, at.outputs["Alpha"])
    scuff = g.ramp(g.noise(60.0, 8, 0.7), (0.3, 0.3, 0.3), (1.0, 1.0, 1.0), 0.35, 0.7)
    wear = g.math("MULTIPLY", wear, scuff)
    c = g.mix(c, g.mix(base, (0.2, 0.2, 0.21), 0.6), wear)
    # walnut: dark, fine grain along the gun (Blender Y), darker figure streaks, pores
    v = g.scaled(220.0, 5.0, 220.0)
    w = g.node("ShaderNodeTexWave", Scale=1.0, Distortion=6.0, Detail=6.0, **{"Detail Scale": 1.5})
    w.wave_type = "BANDS"
    w.bands_direction = "X"
    nt.links.new(v, w.inputs["Vector"])
    grain = g.ramp(w.outputs["Fac"], (0.03, 0.0115, 0.0045), (0.066, 0.027, 0.0105), 0.2, 0.8)
    streak = g.ramp(g.noise(1.0, 6, 0.65, vec=g.scaled(30.0, 3.0, 22.0), distort=1.5), (0.4, 0.38, 0.36), (1.25, 1.2, 1.15), 0.3, 0.72)
    grain = g.mix(grain, streak, 1.0, "MULTIPLY")
    figure = g.ramp(g.noise(1.0, 3, 0.5, vec=g.scaled(14.0, 60.0, 14.0), distort=0.6), (0.72, 0.7, 0.68), (1.0, 1.0, 1.0), 0.35, 0.6)
    grain = g.mix(grain, figure, 1.0, "MULTIPLY")
    pores = g.ramp(g.noise(1.0, 2, 0.5, vec=g.scaled(1500.0, 120.0, 1500.0)), (0.8, 0.8, 0.8), (1.0, 1.0, 1.0), 0.55, 0.65)
    grain = g.mix(grain, pores, 1.0, "MULTIPLY")
    handled = g.ramp(g.edges(0.5, 0.56), (1, 1, 1), (1.25, 1.18, 1.14))
    grain = g.mix(grain, handled, 1.0, "MULTIPLY")
    # point-pattern checkering: diamonds of two line families in (Z, Y - |X|), 1.8 mm pitch
    wcoord = g.math("SUBTRACT", Yr, g.math("ABSOLUTE", Xr))
    ca, sa, pitch = math.cos(math.radians(32)), math.sin(math.radians(32)), 1.8

    def tri(s_):
        f = g.math("FRACT", s_)
        return g.math("ABSOLUTE", g.math("SUBTRACT", g.math("MULTIPLY", f, 2.0), 1.0))       # 1 on a line, 0 between
    s1 = g.math("DIVIDE", g.math("ADD", g.math("MULTIPLY", Zr, ca), g.math("MULTIPLY", wcoord, sa)), pitch)
    s2 = g.math("DIVIDE", g.math("SUBTRACT", g.math("MULTIPLY", Zr, ca), g.math("MULTIPLY", wcoord, sa)), pitch)
    h = g.math("SUBTRACT", 1.0, g.math("MAXIMUM", tri(s1), tri(s2)))         # 1 at a diamond's point, 0 in the grooves
    # the grip panel: wraps the wrist and the whole pistol grip from just behind the action down
    # to 3 mm above the cap; its rear border runs down the grip with a point reaching back at
    # mid-height (line through (176, -28) and (191, -56), then on to (203, -95))
    front = pos(g.math("SUBTRACT", Zr, 110.0), 1.0)
    capd = lin(-CAP_N[0], -CAP_N[1], CAP_N[0] * CAP_F[0] + CAP_N[1] * CAP_F[1] - 3.0)        # distance above the cap's plane, less 3
    capm = pos(capd, 1.0)

    def side_of(p0, p1):
        """> 0 ahead of the line p0 -> p1 (on the muzzle's side), in mm."""
        dz, dy = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dz, dy)
        nz, ny = dy / L, -dz / L                    # the normal pointing forward (-Z)
        if nz > 0:
            nz, ny = -nz, -ny
        return lin(nz, ny, -(nz * p0[0] + ny * p0[1]))
    r1 = side_of((176.0, -28.0), (191.0, -56.0))
    r2 = side_of((191.0, -56.0), (203.0, -95.0))
    rear = pos(g.math("MINIMUM", r1, r2), 1.0)
    gripm = g.math("MULTIPLY", g.math("MULTIPLY", front, capm), rear)
    # the fore-end panels: most of its sides and belly, pointed at both ends (the points at Y -20)
    ady = g.math("ABSOLUTE", g.math("ADD", Yr, 20.0))
    fz0 = pos(g.math("SUBTRACT", g.math("ADD", Zr, 262.0), g.math("MULTIPLY", ady, 0.9)), 1.0)
    fz1 = pos(g.math("SUBTRACT", g.math("SUBTRACT", -104.0, Zr), g.math("MULTIPLY", ady, 0.9)), 1.0)
    forem = g.math("MULTIPLY", g.math("MULTIPLY", fz0, fz1), band_(Yr, -60.0, -8.0))
    chk = g.math("MULTIPLY", g.math("MAXIMUM", gripm, forem), ksep.outputs["Red"])
    groove = g.math("MULTIPLY", chk, g.math("POWER", g.math("SUBTRACT", 1.0, h), 1.2))
    grain = g.mix(grain, g.mix(grain, (0.0, 0.0, 0.0), 0.38), chk)               # the checkered panel darker
    grain = g.mix(grain, (0.008, 0.004, 0.002), g.math("MULTIPLY", groove, 0.9))
    wsep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(wd.outputs["Color"], wsep.inputs[0])
    c = g.mix(c, grain, wsep.outputs["Red"])
    mat = g.out(c, 0.5, 0.0)
    if hi:
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 1.0
        bump.inputs["Distance"].default_value = 0.0007
        ht = g.math("ADD", g.math("MULTIPLY", g.math("MULTIPLY", h, chk), 1.0), g.math("MULTIPLY", emask, -0.5))
        nt.links.new(ht, bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], g.bsdf.inputs["Normal"])
    return mat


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
        if not any(o.name.startswith(k) for k in KEEP_TURN):
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, 35)
    tmp = os.environ.get("BL_TMP", "/tmp/elephant_build")
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()),
          flush=True)
    only = os.environ.get("ELE_ONLY", "")          # (a test bake of some parts at a small size, no export)
    # ELE_REUSE=part,part: those parts are unchanged, so their textures are taken back from the
    # last import (assets/models/elephant_<part>_col/_normal.png; the unwrap is deterministic)
    # instead of baked again
    reuse = [x for x in os.environ.get("ELE_REUSE", "").split(",") if x]
    for n, o in lo.items():
        size = sizes.get(n, 256)
        if n in reuse and not only:
            bl.unwrap(o, 0.004)
            _reuse_textures(o, n, tmp)
            print("reused", n, flush=True)
            continue
        if only:
            if n not in only.split(","):
                continue
            size = int(os.environ.get("ELE_SIZE", "256"))
        bl.unwrap(o, 0.004)
        finish(o, n, False)
        finish(hi[n], n + "_hi", True)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=64)
        for h in others:
            h.hide_render = False
        for h in others:
            h.hide_render = h is not hi[n]
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.002, samples=8)
        for h in others:
            h.hide_render = False
        col = bl.bake(o, "DIFFUSE", size, samples=8)
        a = np.array(ao.pixels[:]).reshape(size, size, 4)
        # (a light blur takes the bake's grain out of the AO; it is a slow, soft term anyway)
        a = (a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5.0
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= 0.4 + 0.6 * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, n + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
        print("baked", n, size, flush=True)
    if only:
        return
    for h in hi.values():
        bl._drop(h)
    bl.export(list(lo.values()), "elephant")


def _reuse_textures(o, n, tmp):
    """The part's material from its last baked colour and normal maps (as the bake wires them)."""
    import shutil
    imgs = {}
    for kind in ("col", "normal"):
        src = os.path.join(bl.OUT, "elephant_%s_%s.png" % (n, kind))
        dst = os.path.join(tmp, "%s_%s.png" % (n, kind))
        shutil.copyfile(src, dst)
        im = bpy.data.images.load(dst)
        im.name = "%s_%s" % (n, kind)
        if kind == "normal":
            im.colorspace_settings.is_data = True
            im.colorspace_settings.name = "Non-Color"
        im.pack()
        imgs[kind] = im
    mat = bl.material(o, n, image=imgs["col"])
    nt = mat.node_tree
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = imgs["normal"]
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(t.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], nt.nodes.get("Principled BSDF").inputs["Normal"])


def check_render(lo, out):
    """Shapes only: orthographic side (its right, muzzle to the right), top, front (down the
    muzzle) and 3/4 views, flat-shaded with the vertex colours (wood drawn brown)."""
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
                r, gg, b = 0.16, 0.07, 0.025
            k = 2.5
            d.color = (min(1, r * k + 0.06), min(1, gg * k + 0.06), min(1, b * k + 0.06), 1.0)
    # place the instanced parts as the game does: the second cocking pin, the chambered rounds
    rnd = lo["elephant_round"]
    for sx in (-1, 1):
        cp = rnd.copy()
        cp.location = P(sx * 12.5, 0, 0)
        sc.collection.objects.link(cp)
    rnd.location = P(150, -60, 600)
    ck = lo["elephant_cock"].copy()
    ck.location = P(-COCK_O[0], COCK_O[1], COCK_O[2])
    ck.rotation_euler = (0, 0, math.pi)
    sc.collection.objects.link(ck)
    sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.clip_end = 10
    ctr = P(0, -70, -120)
    hp = math.pi / 2
    views = [("side", ctr + Vector((2, 0, 0)), (hp, 0, hp), 1.16, (1800, 560)),
             ("top", ctr + Vector((0, 0, 2)), (0, 0, hp), 1.16, (1800, 260)),
             ("front", P(0, -60, -1300), (hp, 0, math.pi), 0.26, (520, 520)),
             ("back", P(0, -60, 1300), (hp, 0, 0), 0.26, (520, 520)),
             ("q", None, None, 1.1, (1800, 800))]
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
    W = 1800
    sheet = Image.new("RGB", (W, 560 + 260 + 520 + 800), (60, 60, 60))
    sheet.paste(ims[0], (0, 0))
    sheet.paste(ims[1], (0, 560))
    sheet.paste(ims[2], (0, 820))
    sheet.paste(ims[3], (560, 820))
    sheet.paste(ims[4], (0, 1340))
    sheet.save(out)
    # close-ups: the action from the right, from above-right-behind, from the left (cheekpiece), under
    zc = P(0, -35, 70)
    close = [("zside", zc + Vector((2, 0, 0)), None, 0.36, (900, 560)),
             ("zq", zc + Vector((0.9, 0.9, 1.0)).normalized() * 2.0, None, 0.32, (900, 560)),
             ("zleft", P(0, -60, 250) + Vector((-2, 0, 0)), None, 0.62, (900, 560)),
             ("zunder", P(0, -40, -60) + Vector((0.5, 0.2, -1.0)).normalized() * 2.0, None, 0.5, (900, 560))]
    tl = []
    for nm, loc, _r, scl, res in close:
        sc.render.resolution_x, sc.render.resolution_y = res
        tgt = zc if nm in ("zside", "zq") else (P(0, -60, 250) if nm == "zleft" else P(0, -40, -60))
        cam.rotation_mode = "QUATERNION"
        cam.rotation_quaternion = (tgt - loc).to_track_quat("-Z", "Y")
        cam.location = loc
        cam.data.ortho_scale = scl
        p = out[:-4] + "_%s.png" % nm
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tl.append(Image.open(p).convert("RGB"))
    z = Image.new("RGB", (1800, 1120))
    for i, im in enumerate(tl):
        z.paste(im, ((i % 2) * 900, (i // 2) * 560))
    z.save(out[:-4] + "_z.png")
    print("check", out)


if __name__ == "__main__":
    q = bl.arg("--quick")
    run({"elephant_action": 1024, "elephant_stock": 1024, "elephant_barrels": 1024, "elephant_forend": 1024,
         "elephant_ejector_r": 128, "elephant_ejector_l": 128, "elephant_lever": 128, "elephant_safety": 64, "elephant_cock": 32, "elephant_round": 256},
        quick=q if isinstance(q, str) else None)
