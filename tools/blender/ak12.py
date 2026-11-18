"""
The Kalashnikov AK-12 (6P70, the 2018 serial production rifle), 5.45x39: railed
two-piece handguard, AK-12 muzzle brake, hinged receiver cover with a full-length
Picatinny rail ending under the aperture rear sight, side-folding telescoping
stock on a round tube, 30-round polymer magazine.

Every part is a solid shaped in section and in plan, not a side silhouette pushed
out to one width: round parts are turned (barrel, brake, sleeve, gas tube with its
flutes, stock tube), the handguard and receiver cover are lofted along the bore
from their real cross-sections (Picatinny rails with their 45-degree flanks and
cross slots, chamfered shoulders, the lower handguard wider than the upper), the
pistol grip is lofted from oval sections (narrow front strap, wide palm swell,
flared base), the stock's comb is a rounded sleeve wider at the butt over a narrow
skeleton frame, and the magazine, trigger guard, controls and pins stand proud of
the sides at their real thickness. Colour is procedural (an even matte black
phosphate with a fine grain, lighter only on worn sharp edges; dark polymer),
baked per part from the detailed copy (so the edge wear sits on its real bevels)
with ambient occlusion and the detailed copy's normals (rivets, the grip's grooves
and texture, the magazine's grid, rail edges). The magazine's pocket grid and round-count pads are
cut into the game mesh too (they are what reads as this magazine at a distance).

    python3 tools/blender/ak12.py
-> assets/models/ak12.glb

REFERENCES (looked at, not shipped)
 - ref/ak12.jpg: the side-on photo (left side, a 1:1 replica of the 2018 rifle,
   1800 px, levelled 0.65 deg, 0.53 mm/px): positions and side profiles.
 - Wikimedia Commons, File:AK-12.png (CC0; photo Nickel nitride, edit Sumek101,
   from File:Army-2020-302.JPG): the right side of a 6P70 (selector, charging
   handle, ejection port, brake, sling swivel).
 - Commons File:AK-12.jpg, File:Army-2020-305.JPG (rear sight, receiver cover's
   rear from behind), File:Army-2020-306.JPG (brake close-up), File:5.45mm_assault_
   rifle_6P70_02/03/05/06.jpg (Army-2020/2021 expo, three-quarter and top-ish).
   From File:AK-12.png and ak12.jpg also: the cover's rail ending under the rear
   sight and the ~45-degree chamfer behind it down to the latch block; the bottom
   rail covering only the handguard's front ~100 mm; the lower handguard's sunk
   side panel with two ribs and the recessed vent slots; the sling ring hanging
   behind the gas block, the short lug under its front and the D-loop off the gas
   cylinder's front; the brake's crown of tines round the bore; the grip's
   diagonal grooves.
 - YouTube frames (i.ytimg.com hq1-3/maxres) of bBBFjN41OIo (Saiga-AK12, the
   civilian 2018 rifle, three-quarter right), S0LkoxL4KrM (AK-12/15/19 from above
   front-left), 7GbY883pebw, n9D2AZmfjNU (handling).
 - Russian export sheet (Rosoboronexport) / Kalashnikov Concern data: length
   880-940 mm (stock extended, by its 4 positions), 690 mm folded, barrel 415 mm,
   3.5 kg without magazine.

KEY DIMENSIONS (mm) modelled to: overall 940 (photo 0.945 m); barrel OD 15.0
(14.8 in the photo); brake OD 24 (front chamber 21), 73 long, windows 13 x 14,
its crown 9.5 long tapering from 19 to 14 OD, 8 tines between V slots (2.2 wide
at the root, 9 deep), the bore 8 with a countersunk mouth;
front sleeve OD 24; gas tube OD 19.6; front sight tower 19 long, 25 over the gas
cylinder, its base 21 wide, ears 3.5 thick, upright behind (Commons File:AK-12.png);
handguard 71 tall, upper (gas-tube cover) 36 wide, lower 44 wide; Picatinny rails
21.2 wide (MIL-STD-1913: 45-deg flanks, 5.23 slots on a 10.0 pitch), the bottom
one 98 long; handguard side panel sunk 2.2, its ribs 3.2 tall; upper vent slot
68 x 9.5, 2 deep, windows 5.3 wide x 9.5 tall, 8 deep; receiver
(1 mm stamped sheet over trunnions) 31.5 wide, 38 tall; receiver cover 32 wide,
its lip 33.6, its rear chamfer ~45 deg over 25 x 23; latch block 33.6 wide;
rear sight base 70 long, 22 wide; receiver + cover 75 tall; pistol grip 31 wide at the palm swell,
21 at the front strap, 52-57 front to back, 120 tall; magazine body 25 wide (27
over its ribs), floorplate 28; trigger guard 9 wide; stock tube OD 29; stock comb
34 wide at the front to 39 at the butt, skeleton frame 22 (edges rounded 2.6);
butt pad 44 x 132 (34 deep), long edges rounded 5, heel and toe 10, rear face crowned 1.5
with 13 ribs; sling ring 12 x 18 (1.3 wire); front D-loop 11 x 14.

PARTS (object: what it is, its origin and how it moves)
 ak_body   steel: brake, sleeve and bayonet lug, barrel, front sight / gas block,
           its lug, sling ring and front loop, gas tube, receiver, cover hinge
           block, cover and rail, latch block, rear sight, trigger guard and the mag catch's bracket, trigger, stock
           hinge, stock tube. Fixed (origin = the model origin).
 ak_furn   polymer: handguard, pistol grip, stock body, butt pad. Fixed.
 ak_mag    the magazine; origin at its front locking lug (photo px 888, 549):
           it rocks about X there, front lug first, rear onto the catch.
 ak_charge the charging handle (right side, at the front of the ejection port,
           px 854) with the bolt carrier's face seen in the port; origin on its
           slide line (px 854, 485, x 0.026): slides back along +Z (Godot) by up
           to ~0.07 m.
 ak_sel    the safety/selector lever (right side) with the 2018 rifle's index-
           finger tab; origin on its shaft (px 1172, 515, x 0.0163): turns about
           X, 0 = safe (up, covering the charging slot), -0.30 rad auto,
           -0.48 semi (the tip swings down).
 ak_catch  the magazine catch paddle in front of the trigger guard; origin on its
           pin (px 1046, 572): turns about X, + rotation swings the paddle
           forward (~0.3 rad) and lifts the catch off the magazine's rear lug.
 The 2018 AK-12 has no bolt hold-open on the receiver (none is modelled).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bpy
import bmesh
import numpy as np
import mats
import photo
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ph = photo.Photo(os.path.join(HERE, "ref", "ak12.jpg"), 0.00053, 1069.0, 501.0, rotate=0.65)
K = ph.K
BORE = 501.5
MM = 0.001


def Y(px):
    return (ph.X0 - px) * K


def Z(py):
    return (ph.Y0 - py) * K


ZB = Z(BORE)
SEL_X = 16.9 * MM      # the selector's inner face: just outside the cover's lip


def L(px, py, x=0.0):
    return (x, Y(px), Z(py))


# ------------------------------------------------------------------ mesh helpers
def mesh_obj(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def loft(name, rings, caps=True, closed=True):
    """Rings of 3D points (all the same count) joined in order; capped with n-gons."""
    n = len(rings[0])
    verts = [p for r in rings for p in r]
    faces = []
    for i in range(len(rings) - 1):
        a, b = i * n, (i + 1) * n
        for j in range(n if closed else n - 1):
            k = (j + 1) % n
            faces.append((a + j, a + k, b + k, b + j))
    if caps:
        faces.append(tuple(reversed(range(n))))
        faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
    return mesh_obj(name, verts, faces)


def fillet(corners, nc):
    """A polygon [(u, v, r)] with each corner rounded by radius r (nc+1 points; r = 0: the bare corner)."""
    out = []
    n = len(corners)
    for i in range(n):
        px, pz, r = corners[i]
        P = Vector((px, pz))
        if r <= 0.0 or nc < 1:
            out.append((px, pz))
            continue
        A = Vector(corners[i - 1][:2])
        B = Vector(corners[(i + 1) % n][:2])
        u = (A - P).normalized()
        v = (B - P).normalized()
        ang = math.acos(max(-1.0, min(1.0, u.dot(v))))
        t = r / math.tan(ang / 2)
        t = min(t, (A - P).length * 0.49, (B - P).length * 0.49)
        rr = t * math.tan(ang / 2)
        c = P + (u + v).normalized() * (rr / math.sin(ang / 2))
        p0, p1 = P + u * t, P + v * t
        a0 = math.atan2(p0.y - c.y, p0.x - c.x)
        a1 = math.atan2(p1.y - c.y, p1.x - c.x)
        d = a1 - a0
        while d > math.pi:
            d -= 2 * math.pi
        while d < -math.pi:
            d += 2 * math.pi
        for k in range(nc + 1):
            a = a0 + d * k / nc
            out.append((c.x + rr * math.cos(a), c.y + rr * math.sin(a)))
    return out


def mirror_half(half):
    """The right half of a section [(x, z, r)] (top to bottom, x > 0) + its mirror."""
    return half + [(-x, z, r) for (x, z, r) in reversed(half)]


def sec_ring(y, pts, cx=0.0):
    return [(cx + x, y, z) for (x, z) in pts]


def circle(n, r, cz=None, cx=0.0, lat=1.0, phase=0.0):
    cz = ZB if cz is None else cz
    return [(cx + math.sin(phase + 2 * math.pi * i / n) * r * lat, cz + math.cos(phase + 2 * math.pi * i / n) * r) for i in range(n)]


def turned(name, prof, n, cz=None, cx=0.0, caps=True):
    """A round part along the bore from [(px, r_mm)] (r may be a callable ring maker)."""
    rings = []
    for px, r in prof:
        pts = r(Y(px)) if callable(r) else circle(n, r * MM, cz, cx)
        rings.append(sec_ring(Y(px), pts))
    return loft(name, rings, caps)


def prism_x(name, pts_px, w, xc=0.0):
    """A side outline (photo px) w metres across, centred on X = xc."""
    return bl._poly_mesh(name, [ph.P(*p) for p in pts_px], xc - w / 2, xc + w / 2)


def prism_y(name, pts_xz, y0, y1):
    """A section outline [(x, z)] (metres) from Y = y0 to y1."""
    return loft(name, [sec_ring(y0, pts_xz), sec_ring(y1, pts_xz)])


def prism_z(name, pts_xy, z0, z1):
    """A plan outline [(x, y)] (metres) from Z = z0 to z1."""
    return loft(name, [[(x, y, z0) for (x, y) in pts_xy], [(x, y, z1) for (x, y) in pts_xy]])


def boolean(o, other, op, keep=False):
    bpy.context.view_layer.update()
    m = o.modifiers.new("b", "BOOLEAN")
    m.object = other
    m.operation = op
    m.solver = "EXACT"
    bl.apply(o, m)
    if not keep:
        bl._drop(other)
    return o


def inter(o, other):
    return boolean(o, other, "INTERSECT")


def cutall(o, cutters):
    """Carve every cutter out of o in one boolean (the cutters may overlap each other)."""
    if cutters:
        c = bl.cutters(cutters)
        bpy.context.view_layer.update()
        m = o.modifiers.new("cut", "BOOLEAN")
        m.object = c
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.use_self = True
        bl.apply(o, m)
        bl._drop(c)
    return o


def rbevel(o, width, segments=2, angle=30.0, clamp=False):
    """A bevel like bl.bevel, but not clamped by short neighbouring edges (traced
    outlines are full of them, which shrinks bl.bevel's rounding to nothing)."""
    m = o.modifiers.new("bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.use_clamp_overlap = clamp
    m.harden_normals = True
    bl.apply(o, m)
    return o


def boxc(name, size, loc, rot=(0, 0, 0)):
    b = bl.box(name, size, loc=loc)
    b.rotation_euler = rot
    return b


def cylx(name, r, length, loc, verts):
    return bl.cyl(name, r, length, loc=loc, rot=(0, math.pi / 2, 0), verts=verts)


def cyly(name, r, length, loc, verts):
    return bl.cyl(name, r, length, loc=loc, rot=(math.pi / 2, 0, 0), verts=verts)


def cylz(name, r, length, loc, verts):
    return bl.cyl(name, r, length, loc=loc, verts=verts)


def strip(name, path_px, w, t, nc=0, x=0.0, tw=None):
    """A strip swept along a side-view path (photo px): w across (X), t thick in
    the side plane; tw(i) scales the thickness along it. Rounded across if nc."""
    pts = [Vector(ph.P(*p)) for p in path_px]
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        tg = (b - a).normalized()
        nrm = Vector((-tg.y, tg.x))
        th = t * (tw(i / (len(pts) - 1)) if tw else 1.0)
        sec = fillet([(w / 2, th / 2, w * 0.2 * (nc > 0)), (w / 2, -th / 2, w * 0.2 * (nc > 0)),
                      (-w / 2, -th / 2, w * 0.2 * (nc > 0)), (-w / 2, th / 2, w * 0.2 * (nc > 0))], nc)
        rings.append([(x + sx, p.x + nrm.x * sz, p.y + nrm.y * sz) for (sx, sz) in sec])
    return loft(name, rings)


def wire(name, pts3, r, n):
    """A round wire along 3D points (closed loop if the last == the first)."""
    P = [Vector(p) for p in pts3]
    loop = (P[0] - P[-1]).length < 1e-6
    if loop:
        P = P[:-1]
    rings = []
    m = len(P)
    for i in range(m):
        a = P[(i - 1) % m] if loop else P[max(i - 1, 0)]
        b = P[(i + 1) % m] if loop else P[min(i + 1, m - 1)]
        tg = (b - a).normalized()
        up = Vector((1, 0, 0)) if abs(tg.x) < 0.9 else Vector((0, 0, 1))
        u = tg.cross(up).normalized()
        v = tg.cross(u).normalized()
        rings.append([P[i] + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * r for k in range(n)])
    if loop:
        rings.append(rings[0])
    return loft(name, rings, caps=not loop)


def dome(name, px, py, x, r, h, side, n):
    """A rivet head / pin end on a side wall at X = x, standing h out toward `side`."""
    c = cylx(name, r, h * 2, (x, Y(px), Z(py)), n)
    if n >= 12:
        bl.bevel(c, h * 0.7, 2, angle=20)
    return c


def picatinny(name, px0, px1, ztop, body, flip=False, slots=True, seg=1, pitch=10.0, first=None, skip=()):
    """A MIL-STD-1913 rail along the bore (px0 front .. px1 rear): 21.2 mm across
    the top, 45-degree flanks, on a body `body` metres wide; cross slots 5.23 mm on
    a 10 mm pitch. flip: hanging under (a bottom rail)."""
    s = -1.0 if flip else 1.0
    h = [(9.7 * MM, 0.0, 0.0), (10.6 * MM, -0.9 * MM, 0.0), (10.6 * MM, -1.7 * MM, 0.0), (8.2 * MM, -4.1 * MM, 0.0),
         (8.2 * MM, -5.6 * MM, 0.0), (body / 2, -5.6 * MM, 0.0), (body / 2, -7.5 * MM, 0.0)]
    sec = [(x, ztop + s * z) for (x, z) in fillet(mirror_half(h), seg)]
    if flip:
        sec = list(reversed(sec))
    r = prism_y(name, sec, Y(px0), Y(px1))
    if slots:
        cs = []
        y = Y(px0) - (first if first is not None else 4.0 * MM)
        k = 0
        while y > Y(px1) + 4.0 * MM:
            if k not in skip:
                cs.append(boxc("slot", (0.03, 5.23 * MM, 6.4 * MM), (0, y - 2.6 * MM, ztop + s * 0.0)))
            y -= pitch * MM
            k += 1
        cutall(r, cs)
    return r


# ------------------------------------------------------------------ the parts
def brake(hi, n):
    """AK-12 brake: a front chamber with big windows either side and a crown of four
    teeth, the body behind with a small port either side, a stepped collar."""
    # the crown tapers from 9.6 mm at its root to ~7 mm at the tips (ak12.jpg x 12-30 px)
    prof = [(12, 7.0), (13.5, 7.5), (27, 9.6), (30, 10.0), (32, 10.6), (61, 10.6), (64, 11.9), (144, 11.9),
            (149, 11.2), (150, 11.0), (168, 11.0)]
    br = turned("brake", prof, n)
    cs = [cyly("bore", 4.0 * MM, 0.12, L(60, BORE), n)]
    # the bore's mouth countersunk inside the crown (4.9 mm at the face, 4.0 mm 2 mm in)
    cs.append(turned("mouth", [(10, 5.1), (12, 4.9), (15.8, 4.0), (17, 3.8)], n))
    cs.append(boxc("window", (0.06, 12.7 * MM, 13.8 * MM), L(48, 502)))
    cs.append(cylx("port", 2.3 * MM, 0.06, L(80, BORE), max(8, n // 2)))
    # the crown: eight V notches between eight tines, 2.2 mm wide at the root, 9 mm deep
    # (four slabs right across the face), opening to ~3.2 mm at the front
    y0, depth = Y(12), 9.0 * MM
    for k in range(4):
        t = k * math.pi / 4 + math.pi / 8
        w0, w1 = 1.1 * MM, 1.6 * MM
        vs = []
        for (yy, ww) in ((y0 - depth, w0), (y0 + 2 * MM, w1 + 2 * MM * (w1 - w0) / depth)):
            for e in (-1, 1):
                for r in (-0.03, 0.03):
                    # the slab's plane holds the bore axis; its width runs across it
                    ux, uz = math.cos(t), -math.sin(t)          # across the slab
                    rx, rz = math.sin(t), math.cos(t)           # along the slab (radial)
                    vs.append((e * ww * ux + r * rx, yy, ZB + e * ww * uz + r * rz))
        fs = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        cs.append(mesh_obj("notch", vs, fs))
    if hi:
        for px in (64, 146):
            cs.append(turned("ring", [(px - 0.6, 12.3), (px + 0.6, 12.3)], n))
            ring = cs.pop()
            cs.append(boolean(ring, turned("ringi", [(px - 1, 11.4), (px + 1, 11.4)], n), "DIFFERENCE"))
    cutall(br, cs)
    return br


def sleeve(hi, n, bs):
    """The front sleeve behind the brake: retaining detent on top, bayonet lug under."""
    sv = turned("sleeve", [(166, 12.0), (170, 12.0), (230, 12.0), (233, 10.0)], n)
    det = boxc("detent", (8 * MM, Y(172) - Y(214), 7 * MM), L(193, 476))
    bl.bevel(det, 1.2 * MM, bs)
    lug = prism_x("bay_lug", [(205, 506), (238, 506), (240, 547), (222, 547), (205, 528)], 10 * MM)
    bl.bevel(lug, 1.0 * MM, bs)
    out = [sv, det, lug]
    if hi:
        g = []
        for px in (184, 199):
            g.append(turned("groove", [(px - 1.2, 12.6), (px + 1.2, 12.6)], n))
        g.append(cylx("vent", 1.6 * MM, 0.04, L(214, 496), 10))
        for c in g[:2]:
            boolean(c, turned("gi", [(0, 11.3), (400, 11.3)], n), "DIFFERENCE")
        cutall(sv, g)
    return out


def fsb(hi, n, bs):
    """Front sight / gas block: the collar round the barrel (flats either side), the
    web up to the gas cylinder, the sight's protective ears with the post between,
    the swivel lug under it and the sling swivel ring hanging from it."""
    out = []
    col = turned("fsb_collar", [(311, 12.0), (313, 12.6), (378, 12.6), (380, 12.0)], n)
    inter(col, boxc("flats", (22 * MM, 0.1, 0.06), L(345, BORE)))
    bl.bevel(col, 0.8 * MM, bs)
    out.append(col)
    web = prism_x("fsb_web", [(316, 452), (378, 452), (378, 500), (316, 500)], 17 * MM)
    bl.bevel(web, 1.2 * MM, bs)
    out.append(web)
    gc = turned("gas_cyl", [(317, 8.6), (320, 10.2), (384, 10.2), (386, 10.8), (390, 10.8)], n, cz=Z(454.5))
    out.append(gc)
    # the sight's ears: two 3.5 mm plates on a base, open front and back
    # (a square-backed tower, ~19 mm long, rising 25 mm over the gas cylinder: the 6P70 in
    # Commons File:AK-12.png and the side photo both show its rear edge upright, not raked)
    tw = [(318, 440), (318, 395), (322, 387), (350, 387), (356, 394), (358, 432), (362, 440)]
    for sd in (-1, 1):
        ear = prism_x("ear", tw, 3.5 * MM, xc=sd * 8.6 * MM)
        if hi:
            bl.cut(ear, cylx("hole", 1.8 * MM, 0.01, (sd * 8.6 * MM, Y(334), Z(414)), 12))
        bl.bevel(ear, 0.7 * MM, bs)
        out.append(ear)
    base = prism_x("ear_base", [(318, 428), (364, 428), (368, 442), (318, 442)], 20.8 * MM)
    bl.bevel(base, 0.8 * MM, bs)
    out.append(base)
    post = cylz("post", 1.5 * MM, Z(402) - Z(428), L(338, (402 + 428) / 2), 8 if not hi else 12)
    out.append(post)
    out.append(cylz("post_drum", 3.2 * MM, 5 * MM, L(338, 426), n // 2))
    # the short lug under the block's front (~6 mm below the collar; ak12.jpg x 315-336 px)
    lug = prism_x("front_lug", [(314, 518), (336, 518), (335, 537), (316, 537)], 9 * MM)
    bl.bevel(lug, 1.0 * MM, bs)
    out.append(lug)
    out.append(cylx("lug_pin", 1.6 * MM, 10 * MM, L(325, 530), 10))
    # the lower sling ring: hangs under the rear edge of the block (Commons File:AK-12.png:
    # just behind the collar), across the gun (seen nearly edge-on from the side), from a
    # small eye on the collar's underside
    eye = prism_x("ring_eye", [(368, 520), (382, 520), (381, 533), (370, 533)], 6 * MM)
    bl.bevel(eye, 0.8 * MM, bs)
    out.append(eye)
    rc = Vector(L(375.5, 546))
    loop = [tuple(rc + Vector((math.sin(a) * 6.0 * MM, 0, math.cos(a) * 9.0 * MM))) for a in np.linspace(0, 2 * math.pi, 17)]
    out.append(wire("sling_ring", loop, 1.3 * MM, 6 if not hi else 10))
    # the small D-loop standing forward off the gas cylinder's front cap (ak12.jpg x 300-319,
    # py 442-472; Commons File:AK-12.png shows it from the right too), left of centre
    lc = [(321, 446), (309, 444), (302, 448), (300, 457), (302, 466), (309, 470), (321, 468)]
    lp = [L(px, py, -5.5 * MM) for (px, py) in lc]
    out.append(wire("front_loop", lp, 1.4 * MM, 6 if not hi else 10))
    return out


def gas_tube(hi, n):
    """Gas tube, fluted along its exposed front."""
    nf = 8

    def fluted(y):
        pts = []
        m = 3 if not hi else 6
        for f in range(nf):
            for k in range(m):
                t = (f + k / m) / nf * 2 * math.pi
                d = 1.0 if k in ((1,) if m == 3 else (2, 3)) else 0.0
                r = (9.8 - 1.0 * d) * MM
                pts.append((math.sin(t) * r, Z(454.5) + math.cos(t) * r))
        return pts

    def plain(y):
        pts = []
        m = 3 if not hi else 6
        for f in range(nf):
            for k in range(m):
                t = (f + k / m) / nf * 2 * math.pi
                pts.append((math.sin(t) * 9.8 * MM, Z(454.5) + math.cos(t) * 9.8 * MM))
        return pts

    return turned("gas_tube", [(386, plain), (397, plain), (399, fluted), (488, fluted), (490, plain), (512, plain)], n)


def handguard(hi):
    """The two-piece railed handguard, lofted from its section: top rail, the upper
    (gas tube cover) with chamfered shoulders, the wider lower half with a chamfered
    top edge, a rounded belly and the bottom rail; vents, slots, screws."""
    nc = 3 if hi else 2
    zt = Z(417.5)
    zb = Z(551.5)

    def sec(sc=1.0, top=0.0, bot=0.0, belly=0.0, bpy=545.0):
        """belly 0: the flat bottom the rail sits on; 1: the smooth rounded belly
        behind the bottom rail, down to photo row bpy."""
        body_t = zt - 5.6 * MM - top
        zbot = (zb + 5.6 * MM + bot) * (1 - belly) + Z(bpy) * belly
        h = [(12.0 * MM * sc, body_t, 1.5 * MM), (18.0 * MM * sc, body_t - 5.5 * MM, 2.0 * MM),
             (18.0 * MM * sc, Z(477.5), 0.4 * MM), (19.5 * MM * sc, Z(478.6), 0.0), (22.0 * MM * sc, Z(481.5), 1.2 * MM),
             (22.0 * MM * sc, Z(528), (6.0 + 5.0 * belly) * MM), ((13.0 + 3.0 * belly) * MM * sc, zbot, (1.5 + 5.0 * belly) * MM)]
        return fillet(mirror_half(h), nc)

    rings = []
    stations = sorted(set([498, 501, 505] + list(range(512, 800, 9 if hi else 18)) + [688, 694, 700, 706, 712, 800, 805]))
    for px in stations:
        if px == 498:
            s = sec(0.88, 3.0 * MM, 3.0 * MM)
        elif px == 501:
            s = sec(0.95, 1.0 * MM, 1.0 * MM)
        else:
            u = min(max((px - 688) / 24.0, 0.0), 1.0)
            s = sec(belly=u * u * (3 - 2 * u), bpy=543.5 + 6.0 * max(px - 700, 0) / 105.0)
        rings.append(sec_ring(Y(px), s))
    hg = loft("handguard", rings)
    # the rails: the top one full length; the bottom one only on the front ~100 mm
    # (Commons File:AK-12.png / ak12.jpg: teeth from x 510 to 685 px), the rear of the
    # bottom a smooth rounded belly running back into the receiver
    rt = picatinny("hg_rail_t", 505, 800, zt, 24 * MM, first=3.0 * MM)
    rb = picatinny("hg_rail_b", 507, 692, zb, 26 * MM, flip=True, first=3.0 * MM)
    cs = []
    for sd in (-1, 1):
        x = sd * 18.0 * MM
        # the front block's 2 x 2 square recesses, between its two screws
        for (px, py) in ((541, 444), (557, 444), (541, 460), (557, 460)):
            cs.append(boxc("sq", (3.0 * MM, 5.5 * MM, 5.5 * MM), (x, Y(px), Z(py))))
        # the long recessed slot (2 mm into the wall, rounded ends) holding the five
        # windows, which go 8 mm in (dark pockets over the gas tube)
        slot = fillet([(610, 432, 9.0), (738, 432, 9.0), (738, 450, 9.0), (610, 450, 9.0)], 4 if hi else 2)
        cs.append(prism_x("win", slot, 14 * MM, xc=sd * (16.0 + 7.0) * MM))
        for px in (637, 657, 675, 693, 713):
            cs.append(boxc("wslot", (14.0 * MM, 5.3 * MM, Z(435) - Z(453)), (sd * 17.0 * MM, Y(px), Z(444))))
        # a second, shallower rounded slot over the vents at the seam (1.5 mm)
        slot2 = fillet([(612, 463, 7.0), (730, 463, 7.0), (730, 478, 7.0), (612, 478, 7.0)], 4 if hi else 2)
        cs.append(prism_x("win2", slot2, 14 * MM, xc=sd * (16.5 + 7.0) * MM))
        # the lower half's sculpted side: a panel sunk 2.2 mm, its top edge stepping down
        # behind the front chamfer and rising again toward the receiver, its foot rising
        # at the rear; two raised ribs run along it, pointed at the front
        pan = [(512, 487), (560, 492), (718, 492), (765, 485), (797, 485), (797, 521), (722, 521), (692, 528),
               (536, 529), (512, 512)]
        cs.append(prism_x("panel", pan, 10 * MM, xc=sd * (22.0 - 2.2 + 5.0) * MM))
    # the vents at the seam: right through
    for (a, b) in ((616, 660), (686, 730)):
        cs.append(boxc("vent", (0.06, Y(a) - Y(b), Z(471) - Z(479)), (0, Y((a + b) / 2), Z(475))))
    cutall(hg, cs)
    out = [hg, rt, rb]
    for sd in (-1, 1):
        for (py, x0) in ((499.0, 546), (508.0, 554)):
            rib = prism_x("hg_rib", [(x0, py), (x0 + 16, py - 3.0), (743, py - 3.0), (750, py), (743, py + 3.0),
                                     (x0 + 16, py + 3.0)], 2.6 * MM, xc=sd * (19.5 + 1.3) * MM)
            bl.bevel(rib, 0.5 * MM, 1 if not hi else 2, angle=40)
            out.append(rib)
    for sd in (-1, 1):
        for px in (515, 587):
            out.append(dome("screw", px, 449, sd * 18.2 * MM, 3.2 * MM, 0.9 * MM, sd, 16 if hi else 8))
    return out


def receiver(hi, n, bs):
    """The stamped receiver (31.5 mm over its walls), the mag well and the ejection
    port cut in it, its rivets and pins."""
    W = 31.5 * MM
    side = [(800, 481), (1290, 481), (1291, 560), (1160, 562), (1030, 561), (880, 561), (840, 556), (800, 554)]
    rec = prism_x("receiver", side, W)
    # rounded under: a section with radiused bottom corners
    sec = fillet([(W / 2 + 0.001, Z(470), 0.0), (W / 2 + 0.001, Z(562.5), 4.0 * MM), (-W / 2 - 0.001, Z(562.5), 4.0 * MM),
                  (-W / 2 - 0.001, Z(470), 0.0)], 3 if hi else 2)
    inter(rec, prism_y("rsec", sec, Y(795), Y(1296)))
    cs = [boxc("well", (25.4 * MM, Y(878) - Y(1030), Z(526) - Z(566)), L(954, 546)),
          boxc("port", (6 * MM, Y(880) - Y(1002), Z(481) - Z(500)), L(941, 488, 15.75 * MM))]
    if hi:
        # the mag guide's oval dimple pressed in (left), the trunnion lines
        cs.append(boxc("oval", (1.2 * MM, Y(934) - Y(976), 4.5 * MM), L(955, 535, -15.75 * MM)))
    cutall(rec, cs)
    bl.bevel(rec, 1.0 * MM, bs)
    out = [rec]
    if hi:
        out.append(boxc("oval_rim", (0.8 * MM, Y(932) - Y(978), 6.5 * MM), L(955, 535, -15.8 * MM)))
    # rivet heads and pin ends (detail copy), the selector shaft end on the left (both)
    riv = [(820, 532), (852, 501), (875, 502), (915, 532), (945, 515), (962, 515), (1027, 522), (1030, 542),
           (1065, 537), (1087, 517), (1120, 517), (1150, 517), (1200, 527), (1132, 550), (1275, 502),
           (1266, 529), (1267, 552)]
    for sd in (-1, 1):
        for (px, py) in riv:
            if hi:
                out.append(dome("rivet", px, py, sd * 15.75 * MM, 2.0 * MM, 0.6 * MM, sd, 12))
        if sd < 0:
            out.append(dome("sel_shaft", 1172, 515, -15.75 * MM, 4.2 * MM, 1.4 * MM, sd, n // 2))
            out.append(dome("pin", 1132, 550, -15.75 * MM, 2.4 * MM, 1.0 * MM, sd, 8 if not hi else 14))
            out.append(dome("pin", 1200, 527, -15.75 * MM, 2.4 * MM, 1.0 * MM, sd, 8 if not hi else 14))
        else:
            out.append(dome("pin", 1132, 550, 15.75 * MM, 2.4 * MM, 1.0 * MM, sd, 8 if not hi else 14))
    return out


def cover(hi, n, bs):
    """The hinged receiver cover with its full-length rail (hinge block in front),
    the rear sight on it, the latch at its rear."""
    nc = 3 if hi else 1
    zt = Z(417.5)
    body_t = zt - 5.6 * MM
    h = [(12.0 * MM, body_t, 1.2 * MM), (16.0 * MM, body_t - 4.0 * MM, 1.5 * MM), (16.0 * MM, Z(477), 0.0),
         (16.8 * MM, Z(478), 0.0), (16.8 * MM, Z(491.5), 0.5 * MM)]
    sec = fillet(mirror_half(h), nc)
    cv = prism_y("cover", sec, Y(842), Y(1302))
    # its side outline: the lip lower behind px 960; behind the rear sight the top falls
    # away in a long ~45-degree chamfer (ak12.jpg x 1240-1288 px, py 427-470) down to the
    # latch block (Commons File:AK-12.png shows the same from the right)
    inter(cv, prism_x("cside", [(842, 410), (1240, 410), (1240, 427), (1289, 471), (1289, 492.5), (960, 492.5),
                                (955, 481.5), (842, 481.5)], 0.05))
    cs = []
    for sd in (-1, 1):       # the long groove down each side
        cs.append(boxc("groove", (1.6 * MM, Y(852) - Y(1256), Z(440) - Z(446)), L(1054, 443, sd * 16.0 * MM)))
    cs.append(boxc("port", (3 * MM, Y(880) - Y(1002), Z(480) - Z(494)), L(941, 487, 16.8 * MM)))   # (no lip over the port)
    cutall(cv, cs)
    bl.bevel(cv, 0.8 * MM, bs)
    # the rail ends under the rear sight's base (the sight clamps on its last slots)
    rail = picatinny("cv_rail", 846, 1236, zt, 24 * MM, first=3.0 * MM)
    hb = prism_x("hinge_block", [(801, 424), (806, 417.5), (842, 417.5), (842, 490), (801, 490)], 32 * MM)
    hsec = fillet(mirror_half([(11.0 * MM, Z(417.5), 2.0 * MM), (16.0 * MM, Z(428), 2.0 * MM), (16.0 * MM, Z(490), 0.0)]), nc)
    inter(hb, prism_y("hbsec", hsec, Y(796), Y(846)))
    bl.bevel(hb, 0.8 * MM, bs)
    out = [cv, rail, hb]
    out.append(cylx("hinge_pin", 2.6 * MM, 33.2 * MM, L(820, 455), n // 2))
    # the latch block at the cover's rear corner: its top sloping on with the chamfer,
    # the round latch button on its left face
    lb = prism_x("latch_block", [(1264, 469), (1287, 469), (1304, 485), (1304, 494), (1264, 494)], 33.6 * MM)
    bl.bevel(lb, 1.0 * MM, bs)
    out.append(lb)
    out.append(dome("latch", 1286, 482, -16.8 * MM, 3.4 * MM, 1.6 * MM, -1, n // 2))
    return out


def rear_sight(hi, n, bs):
    """The aperture rear sight clamped on the cover's rail: its base and clamp, the
    range drum at the rear with the aperture on top, the windage knob."""
    zt = Z(417.5)
    # (ak12.jpg: the base from x 1096 to 1228 px, the aperture drum at its rear, x 1212)
    base = prism_x("rs_base", [(1096, 418), (1096, 410), (1104, 404), (1224, 404), (1229, 418)], 22 * MM)
    bl.bevel(base, 1.0 * MM, bs)
    out = [base]
    for sd in (-1, 1):
        cl = boxc("rs_clamp", (2.4 * MM, Y(1104) - Y(1220), Z(417) - Z(427)), L(1162, 422, sd * 11.6 * MM))
        bl.bevel(cl, 0.6 * MM, bs)
        out.append(cl)
    drum = cylz("rs_drum", 6.6 * MM, Z(404) - Z(419), L(1212.5, 411.5), n)
    bl.bevel(drum, 0.8 * MM, bs)
    out.append(drum)
    out.append(cylz("rs_ring", 7.4 * MM, 3.0 * MM, L(1212.5, 412), n))
    cap = cyly("rs_cap", 4.0 * MM, 9.0 * MM, L(1212.5, 400), n // 2)
    if hi:
        bl.cut(cap, cyly("ap", 1.0 * MM, 0.02, L(1212.5, 400), 12))
    out.append(cap)
    out.append(cylx("rs_knob", 4.0 * MM, 5.0 * MM, L(1186, 409, 13.5 * MM), n // 2))
    out.append(cylx("rs_screw", 2.2 * MM, 24 * MM, L(1112, 410), 10))
    return out


def lower_parts(hi, n, bs):
    """Trigger guard (a 9 mm stamped strip with its front tab riveted under the
    receiver), the mag catch's bracket on it, the trigger blade."""
    out = []
    outer = [(1040, 557), (1060, 557), (1060, 566), (1061, 620), (1069, 630), (1144, 630), (1151, 623), (1152, 562),
             (1157, 561), (1158, 566), (1157, 624), (1147, 635), (1066, 635), (1056, 624), (1055, 566), (1040, 566)]
    gd = prism_x("guard", outer, 9 * MM)
    bl.bevel(gd, 0.9 * MM, bs, angle=40)
    out.append(gd)
    for sd in (-1, 1):   # the catch's bracket: two ears either side of the paddle's pin
        e = prism_x("bracket", [(1036, 560), (1056, 560), (1056, 580), (1040, 584), (1036, 576)], 1.6 * MM, xc=sd * 6.2 * MM)
        bl.bevel(e, 0.4 * MM, 1)
        out.append(e)
    if hi:
        for px in (1045, 1053):
            out.append(cylz("guard_rivet", 1.8 * MM, 2.0 * MM, L(px, 566.5), 12))
    # the trigger: a curved blade, 7 mm wide, its face where the index pad rests
    path = []
    for i in range(9):
        t = i / 8
        a, b, c = Vector((1131, 560)), Vector((1133, 597)), Vector((1109, 618))
        p = a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t
        path.append((p.x, p.y))
    tr = strip("trigger", path, 7.0 * MM, 4.6 * MM, nc=(2 if hi else 1), tw=lambda u: 1.0 - 0.35 * u)
    out.append(tr)
    return out


def surface_groove(o, pa, pb, depth, w, sd, n=10):
    """A cutter for a groove pressed `depth` into the side (sd) of the mesh o along the
    photo path pa -> pb: ray-cast onto the surface at n stations, a slab whose inner
    face follows the surface `depth` in, w wide, its ends tapered out."""
    bpy.context.view_layer.update()
    ya, za = ph.P(*pa)
    yb, zb = ph.P(*pb)
    d = Vector((yb - ya, zb - za)).normalized()
    nn = Vector((-d.y, d.x)) * w / 2
    inv = o.matrix_world.inverted()
    vs, fs = [], []
    for i in range(n + 1):
        u = i / n
        y, z = ya + (yb - ya) * u, za + (zb - za) * u
        ok, hit, _, _ = o.ray_cast(inv @ Vector((sd * 0.05, y, z)), Vector((-sd, 0, 0)))
        xs = abs(hit.x) if ok else 0.04          # (missed: the cutter stays outside)
        dd = depth * min(1.0, 4 * u, 4 * (1 - u)) + 0.05 * MM
        for e in (-1, 1):
            vs.append((sd * (xs - dd), y + nn.x * e, z + nn.y * e))
            vs.append((sd * (xs + 6 * MM), y + nn.x * e, z + nn.y * e))
    # station i: 4i in-lo, 4i+1 out-lo, 4i+2 in-hi, 4i+3 out-hi
    for i in range(n):
        a, b = 4 * i, 4 * (i + 1)
        fs += [(a, b, b + 1, a + 1), (a + 2, a + 3, b + 3, b + 2), (a, a + 2, b + 2, b), (a + 1, b + 1, b + 3, a + 3)]
    fs += [(0, 1, 3, 2), (4 * n, 4 * n + 2, 4 * n + 3, 4 * n + 1)]
    return mesh_obj("groove", vs, fs)


def grip(hi):
    """The pistol grip, lofted from the photo's front and back edges row by row: an
    oval section, narrow front strap, wide palm swell, flared base."""
    nc = 4 if hi else 2
    reg = ph.region(poly=[(1146, 556), (1325, 556), (1325, 790), (1185, 790), (1146, 630)]) & ph.mask
    rows = []
    step = 4 if hi else 10
    pys = list(range(566, 776, step)) + [776]
    for py in pys:
        c = np.where(reg[py])[0]
        rows.append([py, float(c.min()), float(c.max())])
    f = np.array([r[1] for r in rows])
    b = np.array([r[2] for r in rows])
    from scipy import ndimage
    f = ndimage.uniform_filter1d(f, 3, mode="nearest")
    b = ndimage.uniform_filter1d(b, 3, mode="nearest")
    b[0] = min(b[0], 1296)            # (the photo's top row runs into the hinge block)
    rings = []
    for i, (py, _, _) in enumerate(rows):
        u = (py - 566) / (776 - 566)
        wf = (10.5 + 1.0 * math.sin(u * math.pi)) * MM            # front strap half-width
        wb = (14.0 + 1.6 * math.sin(min(u * 1.25, 1.0) * math.pi * 0.9)) * MM   # palm swell
        if u > 0.93:
            wb += 0.6 * MM
            wf += 0.5 * MM
        a_f, a_b = Y(f[i]) - 0.4 * MM, Y(b[i]) + 0.4 * MM
        d = a_f - a_b
        rf = min(wf * 0.92, d * 0.3)
        rb = min(wb * 0.92, d * 0.42)
        sec = fillet([(a_f, wf, rf), (a_b, wb, rb), (a_b, -wb, rb), (a_f, -wf, rf)], nc)
        rings.append([(x, a, Z(py)) for (a, x) in sec])
    # the top tucked inside the receiver; the bottom closed with a rounded edge
    top = [(x * 0.98, a, Z(556)) for (x, a, z) in rings[0]]
    ca = sum(p[1] for p in rings[-1]) / len(rings[-1])
    bot = [(x * 0.9, ca + (a - ca) * 0.94, Z(779)) for (x, a, z) in rings[-1]]
    g = loft("grip", [top] + rings + [bot])
    if hi:
        cs = []
        # the moulded grooves across both side panels (ak12.jpg, the grip at x 1190-1255 px):
        # five, from the front strap rising toward the back, stopping short of the back
        # strap; ~1.1 mm deep, 2 mm wide, following the curved surface
        for (pa, pb) in (((1190, 638), (1238, 630)), ((1188, 668), (1248, 655)), ((1197, 701), (1253, 690)),
                         ((1207, 731), (1253, 720)), ((1219, 758), (1253, 750))):
            for sd in (-1, 1):
                cs.append(surface_groove(g, pa, pb, 1.1 * MM, 2.0 * MM, sd))
        cutall(g, cs)
        # the stippled texture: a fine displacement
        bl.subsurf(g, 2)
        tex = bpy.data.textures.new("stipple", "CLOUDS")
        tex.noise_scale = 0.0012
        m = g.modifiers.new("disp", "DISPLACE")
        m.texture = tex
        m.strength = 0.35 * MM
        m.mid_level = 0.5
        m.texture_coords = "OBJECT"
        bl.apply(g, m)
    out = [g]
    out.append(dome("grip_screw", 1243, 662, -15.0 * MM, 3.6 * MM, 0.8 * MM, -1, 16 if hi else 8))
    return out


def stock(hi, n, bs):
    """The side-folding telescoping stock: the hinge block on the receiver's rear
    (its knuckle on the left), the round tube with its guide bar, the stock body (a
    rounded comb sleeve, wider toward the butt, over a narrow skeleton frame) and
    the butt pad with its ribbed face."""
    steel, poly = [], []
    hb = prism_x("hinge", [(1288, 486), (1306, 486), (1310, 492), (1310, 566), (1304, 572), (1288, 572)], 31 * MM)
    bl.bevel(hb, 1.6 * MM, bs)
    steel.append(hb)
    kn = cylz("knuckle", 5.2 * MM, Z(490) - Z(570), L(1300, 530, -14.0 * MM), n // 2)
    bl.bevel(kn, 0.8 * MM, bs)
    steel.append(kn)
    steel.append(dome("fold_btn", 1296, 507, -15.5 * MM, 3.6 * MM, 1.6 * MM, -1, n // 2))
    steel.append(turned("tube", [(1305, 13.2), (1308, 14.5), (1452, 14.5)], n, cz=Z(539.5)))
    gb = boxc("guide", (12 * MM, Y(1334) - Y(1452), Z(560) - Z(577)), L(1393, 568.5))
    bl.bevel(gb, 1.0 * MM, bs)
    steel.append(gb)
    # ---- the stock body: the comb sleeve ...
    outer, holes = ph.outline(box=(1436, 500, 1723, 760))
    nc = 3 if hi else 2

    def comb_sec(px):
        u = (px - 1438) / (1722 - 1438)
        hw = (17.0 + 2.5 * u) * MM
        return fillet([(hw, Z(506.5), 11.0 * MM), (hw, Z(592), 3.0 * MM), (-hw, Z(592), 3.0 * MM), (-hw, Z(506.5), 11.0 * MM)], nc)

    cst = [1436, 1450, 1480, 1540, 1600, 1660, 1700, 1724]
    comb = loft("comb", [sec_ring(Y(px), comb_sec(px)) for px in cst])
    side = prism_x("stock_side", outer, 0.06)
    for i, h in enumerate(holes):
        bl.cut(side, bl._poly_mesh("h%d" % i, [ph.P(*p) for p in h], -0.05, 0.05))
    inter(comb, boolean(bl.box("cbox", (0.06, Y(1430) - Y(1730), Z(500) - Z(592)), loc=L(1580, 546)), side, "INTERSECT", keep=True))
    # ... the frame below it: 22 mm, its edges rounded over (~2.5 mm; the outline traced
    # coarser so the bevel isn't clamped by the trace's short segments)
    bl._drop(side)
    fo, fh = ph.outline(box=(1436, 500, 1723, 760), tol=2.2)
    frame = prism_x("stock_frame", fo, 22 * MM)
    for i, h in enumerate(fh):
        bl.cut(frame, bl._poly_mesh("fh%d" % i, [ph.P(*p) for p in h], -0.05, 0.05))
    inter(frame, bl.box("fbox", (0.05, Y(1430) - Y(1730), Z(586) - Z(770)), loc=L(1580, 678)))
    rbevel(frame, 2.6 * MM, 3 if hi else 2, angle=30, clamp=True)
    bl.bevel(comb, 1.2 * MM, bs)
    poly += [comb, frame]
    # the front face of the sleeve, round the tube; the length-adjust lever under it
    lv = prism_x("adj_lever", [(1512, 590), (1532, 590), (1532, 652), (1518, 658), (1512, 650)], 12 * MM)
    bl.bevel(lv, 2.0 * MM, bs)
    poly.append(lv)
    lk = prism_x("lock_bar", [(1588, 618), (1662, 618), (1668, 634), (1660, 652), (1594, 650)], 14 * MM)
    bl.bevel(lk, 3.0 * MM, bs + 1, angle=25)
    if hi:
        rs = [boxc("rib", (0.03, 1.6 * MM, 6 * MM), L(1600 + 8 * k, 650)) for k in range(8)]
        cutall(lk, rs)
    poly.append(lk)
    # ---- the butt pad: 44 mm, lofted top to bottom from plan sections: its four long
    # edges rounded ~5 mm, the heel and toe rounded ~10 mm in side view, the ribbed rear
    # face crowned ~1.5 mm
    pad, rear = butt_pad(hi)
    cs = []
    for k in range(13):
        py = 520 + k * 17.5
        cs.append(boxc("pad_rib", (50 * MM, 4.4 * MM, 2.6 * MM), (0, rear(py), Z(py))))
    cutall(pad, cs)
    poly.append(pad)
    return steel, poly


def butt_pad(hi):
    """The rubber butt pad as a loft of plan sections down its height. Returns the
    mesh and rear(py): the Y of the rear face's crown at photo row py."""
    m = ph.region(box=(1716, 495, 1800, 762)) & ph.mask
    rows = [py for py in range(495, 762) if m[py].any()]
    pt, pb = rows[0] + 0.5, rows[-1] + 0.5
    from scipy import ndimage
    back = np.array([float(np.where(m[py])[0].max()) for py in rows])
    back = ndimage.uniform_filter1d(np.minimum(back, 1781.0), 9, mode="nearest")
    hw, crown = 22.0 * MM, 1.5 * MM
    nc = 4 if hi else 2

    def rear_px(py):
        return float(np.interp(py, rows, back))

    def inset(t, r):
        """How far a radius-r rounding pulls the edge in at t from the end."""
        return r - math.sqrt(max(r * r - (r - t) ** 2, 0.0)) if t < r else 0.0

    ts = [0.0, 0.4, 1.2, 2.5, 4.2, 6.2, 8.5, 11.0] if hi else [0.0, 0.8, 2.6, 5.5, 9.0]
    H = (pb - pt) * K
    ts = [t * MM for t in ts]
    hs = sorted(set(ts + [H - t for t in ts] + [float(v) * MM for v in np.linspace(14.0, H / MM - 14.0, 9 if hi else 5)]))
    rings = []
    for h in hs:
        h = min(max(h, 0.0), H)
        py = pt + h / K
        t = min(h, H - h)
        yr = Y(rear_px(py)) + inset(t, 10 * MM)
        w = hw - inset(t, 5 * MM)
        yf = Y(1716)
        sec = fillet([(w, yf, 1.5 * MM), (w, yr, 5.0 * MM), (-w, yr, 5.0 * MM), (-w, yf, 1.5 * MM)], nc)
        ring = []
        for (x, y) in sec:
            if y < yr + 5.0 * MM:      # on the rear face and its rounded edges: the crown
                y -= crown * max(0.0, 1 - (x / w) ** 2) * min(1.0, (yr + 5.0 * MM - y) / (5.0 * MM))
            ring.append((x, y, Z(py)))
        rings.append(ring)
    pad = loft("butt", rings)
    print("butt pad: %.0f mm tall, %.0f-%.0f mm deep" % (H / MM, (Y(1716) - Y(back.max())) / MM, (Y(1716) - Y(back.min())) / MM))
    return pad, (lambda py: Y(rear_px(py)) - crown)


def magazine(hi, bs):
    """The 30-round polymer magazine: 25 mm body, its rounded spines, the raised ribs
    across it (and, on the detailed copy, the grid of pockets and the round-count
    pads), the wider floorplate."""
    out = []
    o = ph.outline(poly=[(878, 553), (1028, 553), (1012, 660), (918, 880), (762, 880), (765, 820)],
                   extra=ph.region(poly=[(892, 528), (1010, 528), (1010, 560), (892, 560)]))
    body = bl.photo_solid("mag", ph, o, 25 * MM)
    bl.bevel(body, 4.0 * MM, bs + 1, angle=25)
    out.append(body)
    fo = ph.outline(poly=[(740, 868), (930, 868), (930, 925), (740, 925)])
    fp = bl.photo_solid("floor", ph, fo, 28 * MM)
    bl.bevel(fp, 2.2 * MM, bs + 1, angle=25)
    out.append(fp)
    # the bands: a quadratic centreline down the curve; ribs across it either side
    P0, P1, P2 = Vector((955, 566)), Vector((930, 720)), Vector((842, 868))

    def at(t):
        p = P0 * (1 - t) ** 2 + P1 * 2 * t * (1 - t) + P2 * t * t
        d = (P1 - P0) * 2 * (1 - t) + (P2 - P1) * 2 * t
        return p, d.normalized()

    cs = []
    for k in range(7):
        t = 0.08 + k * 0.82 / 6
        p, d = at(t)
        across = Vector((d.y, -d.x))      # toward the front
        ang = math.atan2(across.y, across.x)   # (photo px -> Blender (-Y, -Z): the same line)
        for sd in (-1, 1):
            y, z = ph.P(p.x + across.x * 10, p.y + across.y * 10)
            rb = boxc("mag_rib", (2.0 * MM, 112 * K, 2.4 * MM), (sd * 12.5 * MM, y, z), (ang, 0, 0))
            bl.bevel(rb, 0.6 * MM, 1)
            out.append(rb)
        if k < 6:        # (both copies: the pockets and pads are what reads as this magazine)
            for sd in (-1, 1):
                for c in range(3):
                    tt = t + 0.82 / 12
                    pp, dd = at(tt)
                    ac = Vector((dd.y, -dd.x))
                    q = pp + ac * (-34 + 30 * c)
                    y, z = ph.P(q.x, q.y)
                    cs.append(boxc("pocket", (1.6 * MM, 22 * K, 24 * K), (sd * 12.5 * MM, y, z), (math.atan2(ac.y, ac.x), 0, 0)))
                pp, dd = at(t + 0.82 / 12)
                ac = Vector((dd.y, -dd.x))
                q = pp + ac * -50
                y, z = ph.P(q.x, q.y)
                pad = boxc("pad", (1.6 * MM, 20 * K, 20 * K), (sd * 12.8 * MM, y, z), (math.atan2(ac.y, ac.x), 0, 0))
                bl.bevel(pad, 0.5 * MM, 2 if hi else 1)
                out.append(pad)
    if cs:
        cutall(body, cs)
    # the rear locking lug (the catch's hook bites on it) and the front lug
    rl = boxc("rear_lug", (8 * MM, 5 * MM, 4 * MM), L(1020, 553))
    out.append(rl)
    fl = boxc("front_lug", (10 * MM, 5 * MM, 3.5 * MM), L(886, 549))
    out.append(fl)
    return out


def charge(hi, n, bs):
    """The charging handle on the bolt carrier: a flat stem out of the slot, swept up,
    the round knob; the carrier's face behind it, seen in the ejection port."""
    out = []
    stem = boxc("ch_stem", (14 * MM, 8 * MM, 6 * MM), (21.5 * MM, Y(854), Z(487)), (0, math.radians(-28), 0))
    bl.bevel(stem, 1.0 * MM, bs)
    out.append(stem)
    kd = Vector((math.cos(math.radians(28)), 0, math.sin(math.radians(28))))
    kc = Vector((30.5 * MM, Y(854), Z(482.5)))
    knob = bl.cyl("ch_knob", 7.2 * MM, 13 * MM, loc=kc, verts=n)
    knob.rotation_euler = kd.to_track_quat("Z", "Y").to_euler()
    bl.bevel(knob, 2.4 * MM, bs + 1, angle=25)
    out.append(knob)
    face = boxc("carrier", (2.2 * MM, Y(856) - Y(1003), Z(483) - Z(499)), L(929.5, 491, 13.3 * MM))
    bl.bevel(face, 0.6 * MM, 1)
    out.append(face)
    return out


def selector(hi, bs):
    """The safety/selector: its hub on the shaft, the long blade forward over the
    charging slot (safe: up), the 2018 rifle's index-finger tab under it."""
    out = []
    x = SEL_X
    hub = cylx("sel_hub", 6.6 * MM, 2.4 * MM, L(1172, 515, x + 1.2 * MM), 16 if hi else 10)
    bl.bevel(hub, 0.6 * MM, bs)
    out.append(hub)
    out.append(cylx("sel_nut", 3.0 * MM, 1.6 * MM, L(1172, 515, x + 3.0 * MM), 12 if hi else 8))
    blade = prism_x("sel_blade", [(1172, 503), (998, 485.5), (992, 489), (996, 500), (1100, 512), (1166, 527)], 1.8 * MM, xc=x + 0.9 * MM)
    bl.bevel(blade, 0.5 * MM, bs, angle=40)
    out.append(blade)
    tab = prism_x("sel_tab", [(1160, 520), (1104, 528), (1098, 534), (1103, 540), (1162, 532)], 2.6 * MM, xc=x + 2.2 * MM)
    bl.bevel(tab, 0.6 * MM, bs, angle=40)
    out.append(tab)
    return out


def catch(hi, bs):
    """The magazine catch: its hook on top (onto the magazine's rear lug), the boss
    round its pin, the paddle hanging in front of the guard (bent forward at the tip)."""
    out = []
    hook = prism_x("mc_hook", [(1022, 556), (1036, 556), (1040, 566), (1036, 574), (1024, 574)], 9 * MM)
    bl.bevel(hook, 0.6 * MM, bs)
    out.append(hook)
    out.append(cylx("mc_boss", 3.2 * MM, 10.6 * MM, L(1046, 572), 12 if hi else 8))
    path = [(1045, 576), (1043, 596), (1040, 618), (1037, 636), (1032, 646), (1026, 651)]
    pad = strip("mc_paddle", path, 15 * MM, 2.2 * MM, nc=(2 if hi else 1), tw=lambda u: 1.4 - 0.4 * u)
    out.append(pad)
    if hi:
        cs = [boxc("mc_rib", (16 * MM, 0.8 * MM, 3 * MM), L(1038 - k * 1.5, 626 + k * 6)) for k in range(3)]
        cutall(pad, cs)
    return out


def build(hi):
    n = 32 if hi else 14
    bs = 3 if hi else 1
    steel = []
    steel.append(brake(hi, max(n, 16)))
    steel += sleeve(hi, n, bs)
    steel.append(turned("barrel", [(230, 7.5), (312, 7.5), (380, 7.7), (520, 7.7)], n))
    steel += fsb(hi, n, bs)
    steel.append(gas_tube(hi, n))
    steel += receiver(hi, n, bs)
    steel += cover(hi, n, bs)
    steel += rear_sight(hi, n, bs)
    steel += lower_parts(hi, n, bs)
    st, poly = stock(hi, n, bs)
    steel += st
    poly += handguard(hi)
    poly += grip(hi)
    body = bl.join(steel, "ak_body")
    furn = bl.join(poly, "ak_furn")
    mag = bl.join(magazine(hi, bs), "ak_mag")
    bl.set_origin(mag, L(888, 549))
    ch = bl.join(charge(hi, n, bs), "ak_charge")
    bl.set_origin(ch, L(854, 485, 0.026))
    sel = bl.join(selector(hi, bs), "ak_sel")
    bl.set_origin(sel, L(1172, 515, SEL_X))
    mc = bl.join(catch(hi, bs), "ak_catch")
    bl.set_origin(mc, L(1046, 572))
    return {"ak_body": body, "ak_furn": furn, "ak_mag": mag, "ak_charge": ch, "ak_sel": sel, "ak_catch": mc}


# ------------------------------------------------------------------ finishes
def steel_black(o, name):
    """The 6P70's even matte black phosphate / paint over steel: a fine grain only
    (~2 mm, a few percent), lighter only where it wears on sharp edges (rail teeth,
    the cover's edges, the selector), broken up by a fine noise. Baked from the
    detailed copy, whose bevels confine the edge mask to the real edges."""
    g = mats._G(o, name)
    c = g.mix((0.047, 0.047, 0.051), (0.041, 0.041, 0.045), g.noise(520.0, 4, 0.5))
    wear = g.edges(0.55, 0.63)
    c = g.mix(c, (0.13, 0.13, 0.135), g.math("MULTIPLY", g.ramp(g.noise(260.0, 4, 0.6), (0, 0, 0), (1, 1, 1), 0.4, 0.7), wear))
    return g.out(c, 0.5, 0.5)


def polymer(o, name, col=(0.05, 0.05, 0.052)):
    """Dark polymer: a faint grain, a little lighter on worn edges."""
    g = mats._G(o, name)
    c = g.mix(col, tuple(x * 0.88 for x in col), g.noise(160.0, 5, 0.6))
    c = g.mix(c, tuple(x * 1.6 for x in col), g.math("MULTIPLY", g.edges(0.53, 0.62), 0.6))
    return g.out(c, 0.8, 0.0)


FINISH = {"ak_body": steel_black, "ak_furn": polymer, "ak_mag": lambda o, n: polymer(o, n, (0.06, 0.058, 0.062)),
          "ak_charge": steel_black, "ak_sel": steel_black, "ak_catch": steel_black}
FIXED = ("ak_body", "ak_furn")


def run(name, sizes, ao=0.55, keep=None):
    """As kit.run, with the gun pipeline's tight cage (rails and slots sit 5 mm
    apart) and occlusion between the fixed parts (the handguard shades the barrel)."""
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
    tmp = os.environ.get("BL_TMP", "/tmp/%s_build" % name)
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo),
          "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        FINISH[n](o, n)
        FINISH[n](hi[n], n + "_hi")         # (the colour is baked from the detailed copy)
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        sees = set(FIXED) if n in FIXED else {n}
        for x in list(hi.values()) + list(lo.values()):
            x.hide_render = not (x.name in sees)
        aoi = bl.bake(o, "AO", size, samples=32)
        for x in list(hi.values()) + list(lo.values()):
            x.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.003, samples=8)
        col = bl.bake(o, "DIFFUSE", size, high=hi[n], cage=0.003, samples=8)
        a = np.array(aoi.pixels[:]).reshape(size, size, 4)
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= (1.0 - ao) + ao * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, n + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
    for h in hi.values():
        bl._drop(h)
    bl.export(list(lo.values()), name)
    return lo


if __name__ == "__main__":
    if bl.arg("--count"):        # just build, report the triangle counts
        bl.reset()
        for hi in (False, True):
            parts = build(hi)
            print("hi" if hi else "lo", {n: sum(len(p.vertices) - 2 for p in o.data.polygons) for n, o in parts.items()})
            if not hi:
                for o in parts.values():
                    o.name += "_lo"
        if bl.arg("--blend"):
            bpy.ops.wm.save_as_mainfile(filepath=bl.arg("--blend"))
    else:
        run("ak12", {"ak_body": 2048, "ak_furn": 2048, "ak_mag": 512, "ak_charge": 128, "ak_sel": 128, "ak_catch": 128})
