"""
PUMP-12: a Remington 870-class 12-gauge pump gun (20" vent-rib barrel, 6-shell magazine tube,
4-shell side saddle, grooved wooden pump, walnut stock with a semi-pistol grip and a recoil pad),
modelled as real solids from the gun's cross-sections, procedural colour (no photo shipped):
an even blued black worn only along the edges (a Bevel-node edge mask), a faint lengthwise polish,
oiled walnut with low-contrast grain running along the stock's and the pump's axes.

    python3 tools/blender/pump12.py                 -> assets/models/pump12.glb
    python3 tools/blender/pump12.py --quick out.png  (shapes only: side/top/front/3-4 check render, no bake)

References (looked at, nothing shipped from them):
  - Wikimedia Commons, Category:Remington Model 870: Rem-870-Police.jpg (Picanox, CC BY-SA 4.0; an 870
    Police Magnum, right side square-on: the receiver's outline (its rear rolling down into the tang, the
    rear edge leaning forward), the ejection port, the trigger plate pins, the guard's long sloping front,
    the semi-pistol grip and the stock's lines, the ribbed wood pump on its action bars, the barrel ring and
    cap), Remington_870_Police_(55284788188).jpg (Mitch Barrie, CC BY-SA 4.0; left side with a 6-shell
    saddle: shell pitch and height, scale from the 20.5 mm hulls), Remington_870_Fieldmaster.jpg (the
    receiver's length-to-height ratio, the stock), Remington870-police-1.jpg, Shotgun_shells_and_loading_
    port.jpg (loading port, carrier, release, safety), M870wingmaster.JPEG, Remington_870_with_hunter_barrel.
  - Video frames (i.ytimg.com, for looking only): the forend with its tube and twin action bars off the gun,
    the barrel ring under a vent-rib barrel, the muzzle, bead and rib end on, the ejection port and bolt, the
    loading port with the carrier and shell latches, side saddles on the receiver's left, the trigger plate,
    recoil pads, wood stocks and pumps on the receiver.
  - Remington's spec sheets: length of pull 14", drop at comb 1 1/2", drop at heel 2 1/2"; 18 1/2" barrel =
    38 1/2" overall, 28" barrel = 48 1/2" (bolt face to butt 20-20 1/2"): with this 20" barrel the game's
    1.03 m frame. The trigger's place on the receiver (over its rear pin) is measured off Rem-870-Police;
    with the frame's butt that gives a 13 1/2" pull (Police and tactical 870 stocks run 13-14").

Key real dimensions used (mm; Y up from the bore axis, Z back from the bolt face, X to the right):
  barrel 508 (20") bolt face to muzzle; OD 26.6 at the chamber, 21.0 from ~180 mm out, 20.8 at the
    muzzle; bore 18.5; collar 29.2 just ahead of the receiver; crowned muzzle
  vent rib 7.9 wide, top 16.4 above the bore, posts 4 x 5 every 25.4; brass front bead 3.3, mid bead 2.2
  receiver 225 long (Z -20..205), 35 wide, 66.5 tall (Y +14.5..-52), flat sides, 8 mm top radii, a
    crowned top; its top rolls down over the last 33 mm to the tang (Y 0), the rear edge leans 7 mm
    forward to the bottom (Z 198 at Y -52); 3 mm walls, 6 mm top; ejection port 89 x 24 (Z -3..86, right side, centre Y -3);
    loading port 24 wide underneath (Z -12..86); trigger-plate pins at Z 127 and 185, Y -36
  magazine tube OD 23.8 on Y -29.5, to Z -476; barrel ring 30.6 OD near the muzzle; cap 27.2 OD, knurled
  pump (forend) 210 long (Z -328..-118 at rest, about 100 mm of action bars showing), 46 wide across the
    belly, 40 at the top edges, 52 tall at the nose to 56 at the rear (Y -9..-61/-65), its rear face slanted
    (bottom 4 mm further back); 26 fine grooves 1.6 wide, 1 deep, 5.2 apart over the middle 62% of its
    length, on the lower two thirds of the sides and the belly only (the top third smooth); forend tube
    27.6 OD; twin action bars 2.4 x 7
  trigger guard: one solid piece 12 wide, its tongue from the receiver's bottom at Z 86 sloping down to the
    bow at Y -84, a teardrop opening 50 x 23 (Z 137..187, Y -54.6..-77.9, its rear under the rear pin), a solid rear
    web ending at the receiver's slanted rear edge; trigger 6.2 wide, its face at Z 177, Y -64 (13 1/2"
    pull to the butt), 10 mm ahead of the opening's rear; cross-bolt safety 6.5 dia through the rear web
    at Z 191, Y -57.2,
    clear ahead of the stock, 3.4 mm proud on the right, a red band on the left
  action release: a flat lever on the guard's left face, its pin at Z 130 (Y -52), its tab turned in across
    the opening's front top (Z 136..141, Y -54..-59)
  stock: 35 wide at the receiver, 37-38 at the wrist, 44.5 at the butt; comb Y -21 (1 1/2" drop below the
    sight plane), heel Y -46 (2 1/2"), toe Y -176; semi-pistol grip cap at Z 286, Y -111; the wrist about 50 deep across its axis (a 5 in. wrist);
    25 mm black rubber pad (Z 497..522)
  side saddle on the left: 4 x 2 3/4" shells (rim 22.3, hull 20.5, 63.5 long), pitch 24 mm, heads up at Y +16

Parts (each its own object, origin at its pivot; the game hangs them on nodes there):
  pump12_receiver  receiver, trigger plate + guard + trigger + safety, pins, side-saddle plate + loops
  pump12_barrel    barrel, vent rib + beads, magazine tube, barrel ring, cap
  pump12_stock     wooden stock + recoil pad + sling stud
  pump12_forend    the grooved wooden pump              } both on the pump's origin (Y -34, Z -168):
  pump12_slide     forend tube + nut, action bars, slide, bolt } they slide back +Z together
                   (the bolt bright machined steel, the one bright part in the ejection port)
  pump12_carrier   shell carrier/lifter in the loading port, origin on its pivot tube at the front
                   trigger-plate pin (Y -36, Z 127): turns about X, + lifts its front
  pump12_latch_l / _r  shell latches, origin at their rear (X -/+13.5, Y -47, Z 36): turn about Y
  pump12_release   action (slide) release lever, origin at its pin (X -6, Y -52, Z 130): turns about X;
                   its tab is behind the pin, so a negative angle lifts it
  pump12_shell     a 2 3/4" shell, origin at the head face, hull along -Z (held shell + saddle shells)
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

BORE_Y = 0.016          # the game's frame: bore height and the bolt face's z (muzzle -0.62, butt 0.41)
BREECH_Z = -0.112

# vertex colours (linear) and edge wear
STEEL = (0.021, 0.023, 0.03)
STEEL_DK = (0.012, 0.012, 0.014)
BRIGHT = (0.075, 0.075, 0.08)
BOLT = (0.17, 0.17, 0.175)      # the bolt: polished, unblued steel
ALU = (0.03, 0.03, 0.032)
POLY = (0.018, 0.018, 0.02)
BRASS = (0.42, 0.27, 0.075)
BEAD = (0.5, 0.5, 0.45)
HULL = (0.26, 0.022, 0.016)
RUBBER = (0.013, 0.013, 0.013)
RED = (0.4, 0.02, 0.015)
WOOD = (1.0, 1.0, 1.0)

HI = False
SEG = 20


def P(X, Y, Z):
    """Real mm (X right, Y up from the bore, Z back from the bolt face) -> Blender metres."""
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


def rrect(w, yt, yb, rt, rb, crown=0.0, n=40, cx=0.0):
    """A rounded rectangle section (X, Y), `crown` lowering the top's edges (a crowned top),
    n points from the bottom centre round counter-clockwise (seen from behind)."""
    hw = w / 2.0
    pts = [(0.0, yb)]
    m = 24

    def arc(c, r, a0, a1):
        for i in range(1, m + 1):
            a = a0 + (a1 - a0) * i / m
            pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    arc((hw - rb, yb + rb), rb, -math.pi / 2, 0.0)
    arc((hw - rt, yt - crown - rt), rt, 0.0, math.pi / 2)
    for i in range(1, m):
        x = (hw - rt) * (1 - 2 * i / m)
        pts.append((x, yt - crown * (x / max(hw - rt, 1e-6)) ** 2))
    arc((-(hw - rt), yt - crown - rt), rt, math.pi / 2, math.pi)
    arc((-(hw - rb), yb + rb), rb, math.pi, 1.5 * math.pi)
    return [(x + cx, y) for x, y in resample(pts, n)]


def egg(w, yt, yb, n=40, p=2.6, comb=0.3, belly=0.12):
    """The stock's section: a superellipse narrowed toward the comb and a little at the belly."""
    a, b = w / 2.0, (yt - yb) / 2.0
    yc = (yt + yb) / 2.0
    pts = []
    for i in range(400):
        t = -math.pi / 2 + 2 * math.pi * i / 400
        c, s = math.cos(t), math.sin(t)
        x = a * math.copysign(abs(c) ** (2 / p), c)
        y = b * math.copysign(abs(s) ** (2 / p), s)
        k = 1.0 - comb * max(0.0, y / b) ** 1.6 - belly * max(0.0, -y / b) ** 2.0
        pts.append((x * k, yc + y))
    return resample(pts, n)


def blend(r0, r1, u):
    return [(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for a, b in zip(r0, r1)]


def inset(ring, d, weight=None):
    """Move each point of a closed ring inward by d (weight(x, y) scales it)."""
    n = len(ring)
    out = []
    for i in range(n):
        a, b = ring[i - 1], ring[(i + 1) % n]
        tx, ty = b[0] - a[0], b[1] - a[1]
        L = math.hypot(tx, ty) or 1.0
        nx, ny = ty / L, -tx / L          # outward for a counter-clockwise ring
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


def lathe(name, prof, seg=None, origin=(0, 0, 0), axis=(0, 0, 1), e1=(1, 0, 0), closed=False, mod=None):
    """Revolve [(a, r)] (a along `axis` from `origin`, real mm) round that axis. closed: the
    profile is a loop (a tube's wall). mod(theta, a, r) -> r for flutes and knurling."""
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
            q = O + d * a + (u * math.cos(t) + v * math.sin(t)) * rr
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


def _ray_hit(poly, c, d):
    """Distance from c along d to where it leaves the closed outline (c inside it)."""
    best = 0.0
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        ex, ey = b[0] - a[0], b[1] - a[1]
        den = d[0] * ey - d[1] * ex
        if abs(den) < 1e-12:
            continue
        t = ((a[0] - c[0]) * ey - (a[1] - c[1]) * ex) / den
        u = ((a[0] - c[0]) * d[1] - (a[1] - c[1]) * d[0]) / den
        if t > 0 and -1e-9 <= u <= 1 + 1e-9:
            best = max(best, t)
    return best


def ring_prism(name, outer, inner, x0, x1, n=96):
    """A side-view outline [(Z, Y)] with a hole through it (both star-shaped round the hole's
    centre), from X = x0 to x1, built as clean quads (no boolean): both caps are rings of quads
    from the hole to the outside, so a bevel rounds the outside and the hole's edges cleanly."""
    c = (sum(p[0] for p in inner) / len(inner), sum(p[1] for p in inner) / len(inner))
    angs = {round(math.atan2(p[1] - c[1], p[0] - c[0]) % (2 * math.pi), 5) for p in list(outer) + list(inner)}
    angs |= {round(2 * math.pi * k / n, 5) for k in range(n)}
    angs = sorted(angs)
    merged = [angs[0]]
    for a in angs[1:]:
        if a - merged[-1] > 0.004:
            merged.append(a)
    bm = bmesh.new()
    rings = {}
    for side, x in (("a", x0), ("b", x1)):
        for kind, poly in (("o", outer), ("i", inner)):
            ring = []
            for a in merged:
                d = (math.cos(a), math.sin(a))
                t = _ray_hit(poly, c, d)
                ring.append(bm.verts.new(P(x, c[1] + d[1] * t, c[0] + d[0] * t)))
            rings[side + kind] = ring
    m = len(merged)
    for k in range(m):
        j = (k + 1) % m
        for s in ("a", "b"):
            bm.faces.new((rings[s + "o"][k], rings[s + "o"][j], rings[s + "i"][j], rings[s + "i"][k]))
        for kind in ("o", "i"):
            bm.faces.new((rings["a" + kind][k], rings["a" + kind][j], rings["b" + kind][j], rings["b" + kind][k]))
    return _obj(name, bm)


def stadium(z0, z1, yc, r, nseg=10):
    """A slot outline in (Z, Y): round ends of radius r."""
    pts = []
    for i in range(nseg + 1):
        a = math.pi / 2 + math.pi * i / nseg
        pts.append((z0 + r + r * math.cos(a), yc + r * math.sin(a)))
    for i in range(nseg + 1):
        a = -math.pi / 2 + math.pi * i / nseg
        pts.append((z1 - r + r * math.cos(a), yc + r * math.sin(a)))
    return pts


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


# ---------------------------------------------------------------- the parts
def barrel():
    s = SEG if not HI else 40
    rr = [(0, 13.3), (-20, 13.3), (-20, 14.6), (-29, 14.6), (-30.5, 13.4), (-70, 13.05), (-120, 11.8), (-180, 10.6),
          (-260, 10.5), (-505.8, 10.4), (-507.3, 10.15), (-508, 9.8), (-508, 9.55), (-506.6, 9.25), (-75, 9.25),
          (-68, 10.45), (-1.0, 10.45), (0, 11.6)]
    parts = [paint(lathe("barrel", rr, s, closed=True), STEEL, 1.0)]
    # the vent rib: a bar on posts (taller near the muzzle, where the barrel is thinner)
    rib = box("rib", -3.95, 3.95, 13.6, 16.4, -507.2, -31.0)
    if HI:
        for k in (-2.4, -0.8, 0.8, 2.4):        # the matted top's lengthwise grooves
            bl.cut(rib, box("g", k - 0.3, k + 0.3, 16.1, 17.0, -510, -28))
        bev(rib, 0.35, 2)
    else:
        bev(rib, 0.4, 1)
    parts.append(paint(rib, STEEL, 0.8))
    z = -40.0
    while z > -500.0:
        rz = 10.4 if z < -260 else (10.6 if z < -180 else 13.2)
        post = box("post", -2.5, 2.5, rz - 1.0, 13.8, z - 2.0, z + 2.0)
        parts.append(paint(post, STEEL, 0.5))
        z -= 25.4
    # beads: brass at the muzzle, a small white one mid-rib
    for zb, rb_, col in ((-505.0, 1.65, BRASS), (-262.0, 1.1, BEAD)):
        bd = lathe("bead", [(-rb_ * 1.0, 0.0)] + [(-rb_ * math.cos(a), rb_ * math.sin(a)) for a in np.linspace(0.3, math.pi - 0.3, 6)]
                   + [(rb_, 0.0)], 10 if not HI else 16, origin=(0, 16.4 + rb_ * 0.75, zb), axis=(0, 1, 0), e1=(1, 0, 0))
        parts.append(paint(bd, col, 0.0))
    # magazine tube, the barrel ring that hangs the barrel on it, the cap
    TY = -29.5
    tube = lathe("tube", [(-14, 0.0), (-14, 10.6), (-14.5, 11.9), (-462, 11.9), (-462, 0.0)], s, origin=(0, TY, 0))
    parts.append(paint(tube, STEEL, 0.6))
    ring = lathe("ring", [(-462, 12.0), (-462, 14.6), (-462.8, 15.3), (-475.2, 15.3), (-476, 14.6), (-476, 12.0)], s,
                 origin=(0, TY, 0), closed=True)
    web = box("web", -5.0, 5.0, -16.0, -9.0, -475.5, -462.5)
    bev(web, 0.8, 1)
    parts += [paint(ring, STEEL, 0.9), paint(web, STEEL, 0.6)]
    knurl = (lambda t, a, r: r - (0.35 * max(0.0, math.cos(t * 12)) ** 3 if -497.5 < a < -478.5 else 0.0)) if HI else None
    cap = lathe("cap", [(-476, 0.0), (-476, 13.0), (-476.8, 13.6), (-497.5, 13.6), (-499.5, 12.6), (-501.2, 10.0), (-501.8, 6.0),
                        (-501.8, 2.5), (-501.0, 2.5), (-501.0, 0.0)],
                (s if not HI else 96), origin=(0, TY, 0), mod=knurl)
    parts.append(paint(cap, STEEL, 1.0))
    o = join(parts, "pump12_barrel")
    return o


REC_TOP, REC_BOT = 14.5, -52.0       # the receiver's top and bottom (Y), front and rear (Z)
REC_Z0, REC_Z1 = -20.0, 205.0
REAR_BOT_Z = 198.0                   # the rear edge leans forward: (205, 0) down to (198, -52) (Rem-870-Police)
TUBE_Y = -29.5
PINS_Z, PINS_Y = (127.0, 185.0), -36.0


def rear_line(y):
    """Z of the receiver's slanted rear edge (and the stock's front face) at height y."""
    return REC_Z1 + (REAR_BOT_Z - REC_Z1) * (-y / -REC_BOT)


def receiver_shell():
    def sec(z):
        n = 44
        if z < REC_Z0 + 1.0:      # the front face's chamfer
            return rrect(33.4, REC_TOP - 1.4, REC_BOT + 1.4, 7.2, 1.6, 1.0, n)
        return rrect(35.0, REC_TOP, REC_BOT, 8.0, 2.4, 1.0, n)
    zs = [REC_Z0, REC_Z0 + 1.0, REC_Z1 + 4.0]
    o = loft("receiver", [(z, sec(z)) for z in zs])
    # the rear, in side view: the top rolls down in a long curve to the tang, the rear edge leans forward
    rear = []
    for i in range(13):
        f = (math.pi / 2) * i / 12
        rear.append((172.0 + 33.0 * math.sin(f), REC_TOP * math.cos(f)))
    rear += [(rear_line(-70.0), -70.0), (260.0, -70.0), (260.0, 40.0), (172.0, 40.0)]
    cuts = [prism("rearcut", rear, -30.0, 30.0)]
    cuts += [box("cav", -14.6, 14.6, REC_BOT + 3.0, REC_TOP - 6.0, -14.0, 184.0),   # the inside: 3 mm walls, 6 mm top
             box("slot", -12.0, 12.0, REC_BOT - 10.0, REC_BOT + 4.0, -12.0, 186.0)]  # the open bottom (loading port + trigger plate)
    cuts.append(prism("port", stadium(-3.0, 86.0, -3.0, 12.0, 12 if HI else 8), 9.0, 30.0))   # ejection port, right side
    cuts.append(lathe("tubehole", [(-26, 0.0), (-26, 12.15), (-8, 12.15), (-8, 0.0)], 20, origin=(0, TUBE_Y, 0)))
    for sx in (-1, 1):
        cuts.append(box("bar", sx * 11.4, sx * 15.0, -34.5, -24.5, -26.0, -8.0))      # the action bars' slots
    cutall(o, cuts)
    bev(o, 0.7 if HI else 0.6, 3 if HI else 1, 40.0)
    return o


def trigger_group():
    parts = []
    plate = box("plate", -12.0, 12.0, REC_BOT - 0.4, -38.0, 86.0, 193.0)
    bev(plate, 0.6, 2 if HI else 1)
    parts.append(paint(plate, ALU, 0.5))
    # the guard, one solid aluminium piece (Rem-870-Police, a trigger plate off the gun): a long
    # tapered tongue from the receiver's bottom at Z 86 sloping down to the bow, a short teardrop
    # opening (Z 137..187, 50 long, 23 tall) whose rear is under the rear trigger-plate pin, the
    # trigger 10 mm ahead of its rear, and a solid rear web carrying the safety that ends at the
    # receiver's slanted rear edge (all measured off Rem-870-Police scaled to the receiver)
    guard_out = [(86, -52.2), (100, -56.5), (115, -62.5), (130, -69), (145, -75.5), (158, -80.5), (170, -83.6), (180, -84.5),
                 (188.0, -83.2), (193.4, -79.0), (196.4, -72.0), (197.3, -64.0), (197.5, -58.0), (197.9, -52.2)]
    guard_in = [(137.0, -54.6), (138.4, -58.6), (141.5, -63.6), (146.5, -68.8), (153.0, -73.2), (161.0, -76.4), (169.0, -77.9),
                (176.0, -77.8), (181.5, -76.0), (185.2, -72.2), (187.0, -66.8), (187.4, -60.8), (186.6, -56.2), (185.0, -54.6)]
    g = ring_prism("guard", guard_out + [(198.1, -48.0), (86, -48.0)], guard_in, -6.0, 6.0, 128 if HI else 72)
    bev(g, 1.4 if HI else 1.2, 3 if HI else 2, 30.0)
    parts.append(paint(g, ALU, 0.8))
    # the trigger: a curved blade, the face (front) concave, the tip curling forward
    trig = prism("trigger", [(z + TRIG_DZ, y) for z, y in
                             [(162.5, -51.5), (164.8, -58), (166.2, -63.5), (166.0, -68), (164.6, -71.5), (162.6, -73.6),
                              (164.8, -74.6), (167.6, -72.0), (169.4, -67.6), (170.0, -62.5), (169.6, -57), (169.0, -51.5)]],
                 -3.1, 3.1)
    bev(trig, 1.0 if HI else 0.9, 2, 30.0)
    parts.append(paint(trig, ALU, 0.9))
    # the cross-bolt safety (6.5 mm) through the guard's rear web, just under the receiver and clear
    # ahead of the stock: proud 3.4 mm on the right; a red band on the left (off safe)
    saf = lathe("safety", [(-8.0, 0.0), (-8.0, 2.85), (-7.6, 3.25), (9.0, 3.25), (9.4, 2.8), (9.4, 0.0)], 14 if not HI else 24,
                origin=(0, SAFETY_YZ[0], SAFETY_YZ[1]), axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(saf, STEEL, 0.9))
    band = lathe("band", [(-7.55, 3.3), (-6.05, 3.3)], 14 if not HI else 24, origin=(0, SAFETY_YZ[0], SAFETY_YZ[1]),
                 axis=(1, 0, 0), e1=(0, 1, 0), closed=False)
    parts.append(paint(band, RED, 0.0))
    return parts


SAFETY_YZ = (-57.2, 191.0)
TRIG_DZ = 10.5          # the blade's face at Z 177, Y -64 (13 1/2" pull to the butt)


def saddle():
    """The side saddle on the receiver's left: a plate held by the trigger-plate pins, four loops."""
    parts = []
    out = rrect(112.0, 4.0, -46.0, 5.0, 5.0, 0.0, 48)           # (X standing in for Z): the plate's outline
    outline = [(SADDLE_ZC + x, y) for x, y in out]
    pl = prism("splate", outline, -21.0, -17.6)
    tail = prism("stail", [(150, -44.5), (190, -44.5), (194, -40.5), (194, -32.5), (190, -28.5), (150, -28.5)], -20.4, -17.6)
    pl = bl.union(pl, tail) if HI else join([pl, tail], "splate")
    bev(pl, 0.7 if HI else 0.6, 2 if HI else 1, 35.0)
    parts.append(paint(pl, POLY, 0.25))
    for zz in PINS_Z:            # the pin screws through the plate
        sc = lathe("screw", [(-0.3, 0.0), (-0.3, 3.6), (0.8, 3.6), (1.6, 2.6), (1.8, 0.0)], 12 if not HI else 20,
                   origin=(-21.0, PINS_Y, zz), axis=(-1, 0, 0), e1=(0, 1, 0))
        if HI:
            bl.cut(sc, lathe("hex", [(0.6, 0.0), (0.6, 1.4), (3.0, 1.4), (3.0, 0.0)], 6, origin=(-21.0, PINS_Y, zz), axis=(-1, 0, 0), e1=(0, 1, 0)))
        parts.append(paint(sc, STEEL, 1.0))
    for zs in SADDLE_Z:
        loop = lathe("loop", [(-36.0, 10.35), (-36.0, 12.0), (-35.0, 12.6), (-7.0, 12.6), (-6.0, 12.0), (-6.0, 10.35)], 16 if not HI else 28,
                     origin=(SADDLE_X, 0, zs), axis=(0, 1, 0), e1=(1, 0, 0), closed=True)
        parts.append(paint(loop, POLY, 0.2))
        bridge = box("bridge", -23.0, -20.6, -34.5, -7.5, zs - 7.0, zs + 7.0)
        parts.append(paint(bridge, POLY, 0.2))
    return parts


SADDLE_Z = (64.0, 88.0, 112.0, 136.0)
SADDLE_ZC = 100.0
SADDLE_X = -31.6
SADDLE_HEAD_Y = 16.0     # each shell stands head up: its head face at Y +16, its crimp down at -47.5


def receiver():
    rc = paint(receiver_shell(), STEEL, 1.0)
    parts = [rc]
    for sx in (-1, 1):       # trigger-plate pins, ends flush on both sides
        for zz in PINS_Z:
            pin = lathe("pin", [(0, 0.0), (0, 2.4), (0.3, 2.3), (0.45, 1.6), (0.5, 0.0)], 10 if not HI else 16,
                        origin=(sx * 17.4, PINS_Y, zz), axis=(sx, 0, 0), e1=(0, 1, 0))
            parts.append(paint(pin, BRIGHT, 0.4))
    parts += trigger_group()
    parts += saddle()
    return join(parts, "pump12_receiver")


# the stock's side profile (Z, top Y, bottom Y, width), from the Commons side photos scaled to a
# 14" length of pull from the old trigger spot and Remington's 1 1/2" / 2 1/2" drops (below the rib's sight plane, Y +17):
# the wrist rolls down off the receiver's tang, the semi-pistol grip curls down behind the guard to
# its cap, the belly steps up behind the cap and runs straight back to the toe.
STOCK = [(186.0, 0.0, -58.0, 35.0), (195.0, -0.6, -58.4, 35.1), (205.0, -1.5, -59.5, 35.3), (212.0, -3.6, -61.0, 35.6),
         (222.0, -8.2, -67.0, 36.0), (235.0, -13.2, -77.5, 36.4), (248.0, -16.8, -88.5, 36.8), (260.0, -19.0, -98.0, 37.2),
         (270.0, -20.2, -105.2, 37.6), (278.0, -20.9, -109.4, 37.9), (286.0, -21.4, -111.2, 38.2), (293.0, -21.8, -110.2, 38.4),
         (300.0, -22.3, -107.4, 38.6), (308.0, -22.9, -105.4, 38.9), (318.0, -23.7, -106.8, 39.2), (340.0, -25.7, -114.5, 39.9),
         (370.0, -28.6, -126.2, 40.9), (400.0, -31.8, -137.9, 41.8), (430.0, -35.6, -149.6, 42.7), (460.0, -40.0, -161.3, 43.5),
         (485.0, -43.9, -171.1, 44.1), (497.0, -46.0, -175.8, 44.5)]
BUTT_Z = 497.0
PAD_Z = 522.0


def stock():
    n = 44 if not HI else 72
    st = []
    for z, yt, yb, w in STOCK:
        u = min(1.0, max(0.0, (z - 200.0) / 34.0))
        head = rrect(w, yt, yb, min(7.0, (yt - yb) / 2 - 1), 2.4, 1.0, n)
        st.append((z, blend(head, egg(w, yt, yb, n), u * u * (3 - 2 * u))))
    # a small round-over where the wood meets the pad
    st[-1] = (st[-1][0], inset(st[-1][1], 0.6))
    wood = loft("stock", st)
    # its front face follows the receiver's slanted rear edge (with a hair's gap)
    face = [(rear_line(20.0) + 0.3, 20.0), (rear_line(-80.0) + 0.3, -80.0), (150.0, -80.0), (150.0, 20.0)]
    cutall(wood, [prism("face", face, -30.0, 30.0)])
    wood = paint(wood, WOOD, 0.15, 1.0)
    # the recoil pad: black rubber, a touch proud of the wood, its butt face a shallow curve
    zt, yt, yb, w = STOCK[-1]
    pr = egg(w + 1.1, yt + 0.6, yb - 0.8, n)
    pst = [(BUTT_Z, inset(pr, 0.3)), (BUTT_Z + 1.0, pr), (PAD_Z - 3.0, pr), (PAD_Z - 0.8, inset(pr, 1.3)), (PAD_Z, inset(pr, 3.2))]
    pad = loft("pad", pst)
    ym = (yt + yb) / 2.0
    hh = (yt - yb) / 2.0
    for v in pad.data.vertices:          # the butt face bows out a little top to bottom
        yy = (v.co.z - BORE_Y) * 1000.0
        if v.co.y < P(0, 0, PAD_Z - 1.5).y:
            v.co.y -= 0.0015 * (1.0 - ((yy - ym) / hh) ** 2)
    if HI:
        grooves = [loft("pg", [(zz - 0.45, egg(w + 5.0, yt + 3.0, yb - 3.0, n)), (zz + 0.45, egg(w + 5.0, yt + 3.0, yb - 3.0, n))])
                   for zz in (BUTT_Z + 4.5 + k * 2.4 for k in range(8))]
        cutter = bl.cutters(grooves)
        bl.cut(cutter, loft("pk", [(zz, inset(pr, 0.45)) for zz in (BUTT_Z - 1.0, PAD_Z + 2.0)]))     # only a 0.45 mm skin
        bl.cut(pad, cutter)
        diam = []
        for k in range(-9, 10):
            for sgn in (-1, 1):
                b = bl.box("dg", (0.2, 0.004, 0.0007), loc=P(0, ym + k * 8.5, PAD_Z + 1.0))
                b.rotation_euler = (0, sgn * 0.8, 0)
                diam.append(b)
        cutall(pad, diam)
    paint(pad, RUBBER, 0.05)
    # the rear sling stud in the belly ahead of the toe (screwed in square to the belly line)
    stud = lathe("stud", [(-2.0, 0.0), (-2.0, 4.2), (1.2, 4.2), (2.0, 3.0), (5.5, 3.0), (6.4, 4.4), (9.0, 4.4), (9.8, 3.5), (9.8, 0.0)],
                 12 if not HI else 20, origin=(0, -155.5, 445.0), axis=(0, -0.93, -0.37), e1=(1, 0, 0))
    paint(stud, STEEL, 1.0)
    return join([wood, pad, stud], "pump12_stock")


PUMP_O = (0.0, -34.0, -168.0)          # the pump's origin (the game's bolt node: (0, -0.018, -0.28))
FORE_Z0, FORE_Z1 = -328.0, -118.0      # the pump at rest: front and rear of the wood (98 mm of action bars showing)


def forend():
    n = 28 if not HI else 56
    # its section: a rounded D round the magazine tube, drawn in a little toward the top edges
    # that flank the barrel (40 mm there, 46 mm across the belly); 4 mm deeper at the rear
    def base(z):
        u = min(1.0, max(0.0, (z - FORE_Z0) / (FORE_Z1 - FORE_Z0)))
        yb = -61.0 - 4.0 * u
        return [(x * (0.88 + 0.12 * min(1.0, max(0.0, (-y - 9.0) / 20.0))), y) for x, y in rrect(46.0, -9.0, yb, 9.0, 21.0, 0.0, n)]
    # the fine grooves run round the lower two thirds of the sides and the belly; the top third is smooth
    wgt = lambda x, y: max(0.0, min(1.0, (-y - 25.0) / 5.0))
    st = []

    def add(z, d, w=wgt):
        st.append((z, inset(base(z), d, w) if d else base(z)))
    # the front: a rounded nose
    for z, d in ((FORE_Z0, 6.0), (FORE_Z0 + 0.6, 4.0), (FORE_Z0 + 1.8, 2.2), (FORE_Z0 + 3.8, 0.9), (FORE_Z0 + 6.5, 0.2), (FORE_Z0 + 9.0, 0.0)):
        add(z, d, None)
    # 26 grooves, 1.6 wide, 1 deep, 5.2 apart over the middle 62% (Rem-870-Police's ribbed wood pump)
    ng, pitch, gw, gd = 26, 5.2, 1.6, 1.0
    g0 = (FORE_Z0 + FORE_Z1) / 2.0 + 4.0 - (ng - 1) * pitch / 2.0 - gw / 2.0
    for k in range(ng):
        z0 = g0 + k * pitch
        if HI:
            for dz, f in ((0.0, 0.0), (0.3, 0.6), (0.55, 0.95), (gw - 0.55, 0.95), (gw - 0.3, 0.6), (gw, 0.0)):
                add(z0 + dz, gd * f)
        else:
            for dz, f in ((0.0, 0.0), (gw / 2.0, 1.0), (gw, 0.0)):
                add(z0 + dz, gd * f)
    # the rear: a rounded-over edge
    for z, d in ((FORE_Z1 - 6.0, 0.0), (FORE_Z1 - 3.0, 0.4), (FORE_Z1 - 1.2, 1.3), (FORE_Z1 - 0.3, 2.6), (FORE_Z1, 3.6)):
        add(z, d, None)
    o = loft("forend", st)
    # the rear face slants: its bottom 4 mm further back than its top, flaring a little at the belly
    zr0 = P(0, 0, FORE_Z1 - 24.0).y
    for v in o.data.vertices:
        if v.co.y < zr0:          # (Blender -Y is +Z, back)
            y_mm = (v.co.z - BORE_Y) * 1000.0
            k = min(1.0, (zr0 - v.co.y) / 0.024)
            v.co.y -= 0.004 * k * max(0.0, min(1.0, (-9.0 - y_mm) / 56.0)) ** 1.3
    cuts = [lathe("bore", [(FORE_Z0 - 5, 0.0), (FORE_Z0 - 5, 13.9), (FORE_Z1 + 9, 13.9), (FORE_Z1 + 9, 0.0)], 24, origin=(0, TUBE_Y, 0)),
            lathe("chan", [(FORE_Z0 - 5, 0.0), (FORE_Z0 - 5, 12.4), (FORE_Z1 + 9, 12.4), (FORE_Z1 + 9, 0.0)], 32, origin=(0, 0, 0))]
    cutall(o, cuts)
    paint(o, WOOD, 0.2, 1.0)
    bl.set_origin(o, P(*PUMP_O))
    o.name = o.data.name = "pump12_forend"
    return o


def slide():
    """Everything that rides with the pump: the forend tube and its nut, the twin action bars,
    the slide in the receiver and the bolt on it."""
    s = SEG if not HI else 36
    parts = []
    ft = lathe("ftube", [(FORE_Z1 - 7.0, 12.2), (FORE_Z1 - 7.0, 13.8), (FORE_Z0 + 2.0, 13.8), (FORE_Z0 + 2.0, 12.2)], s,
               origin=(0, TUBE_Y, 0), closed=True)
    parts.append(paint(ft, STEEL, 0.6))
    notch = (lambda t, a, r: r - (0.9 if (math.cos(t) > 0.97 or math.cos(t) < -0.97) and a < FORE_Z0 - 1.5 else 0.0)) if HI else None
    nut = lathe("nut", [(FORE_Z0 + 2.0, 12.2), (FORE_Z0 + 2.0, 13.4), (FORE_Z0 - 3.6, 13.4), (FORE_Z0 - 4.4, 12.6), (FORE_Z0 - 4.4, 12.2)],
                (s if not HI else 64), origin=(0, TUBE_Y, 0), closed=True, mod=notch)
    parts.append(paint(nut, STEEL, 1.0))
    for sx in (-1, 1):
        bar = box("abar", sx * 12.2, sx * 14.6, -33.0, -26.0, FORE_Z1 - 9.0, 60.0)
        bev(bar, 0.4, 1)
        parts.append(paint(bar, STEEL, 0.8))
    sl = box("slide", -12.0, 12.0, -38.0, -15.0, 20.0, 72.0)
    bev(sl, 1.0, 2 if HI else 1)
    parts.append(paint(sl, STEEL_DK, 0.3))
    # the bolt: its face at the barrel's breech, its right side filling the ejection port
    bsec = rrect(22.4, 10.0, -14.0, 4.0, 2.0, 0.0, 28)
    bo = loft("bolt", [(0.0, inset(bsec, 0.8)), (0.8, bsec), (86.0, bsec), (86.8, inset(bsec, 0.8))])
    cuts = [box("bg", 10.4, 12.0, -1.0, 1.4, 22.0, 90.0)]                                     # a groove down its right side
    if HI:
        cuts.append(lathe("fp", [(-1, 0.0), (-1, 1.0), (3, 1.0), (3, 0.0)], 12, origin=(0, 0, 0), axis=(0, 0, 1)))  # firing pin hole
    cutall(bo, cuts)
    parts.append(paint(bo, BOLT, 0.2))           # bright machined steel: the one bright part in the port
    ext = box("extractor", 10.6, 12.1, -5.5, 2.5, 0.2, 21.0)          # the extractor claw, front right
    bev(ext, 0.4, 1)
    parts.append(paint(ext, BOLT, 0.3))
    o = join(parts, "pump12_slide")
    bl.set_origin(o, P(*PUMP_O))
    return o


CARRIER_O = (0.0, PINS_Y, PINS_Z[0])     # on the carrier pivot tube, round the front trigger-plate pin
LATCH_O = ((-13.5, -47.0, 36.0), (13.5, -47.0, 36.0))
RELEASE_O = (-6.0, -52.0, 130.0)    # its pin in the guard's left face, 7 mm ahead of the opening


def carrier():
    """The shell carrier (lifter): a trough under the loading port, pivoted at its rear;
    it swings its front up to lift a shell to the chamber."""
    n = 20 if not HI else 36
    outer = []
    for i in range(n // 2 + 1):          # the U: round belly outside, the shell's cradle inside
        a = math.pi + math.pi * i / (n // 2)
        outer.append((11.0 * math.cos(a), -41.0 + 11.5 * math.sin(a) * 1.0))
    inner = []
    for i in range(n // 2 + 1):
        a = -math.pi * i / (n // 2)
        inner.append((8.6 * math.cos(a), -38.5 + 8.6 * math.sin(a)))
    ring = [(x, max(y, -52.6)) for x, y in outer] + [(x, y) for x, y in inner]
    ring = resample(ring, n + 4)
    tr = loft("carrier", [(10.0, inset(ring, 0.8)), (11.0, ring), (88.0, ring), (89.0, inset(ring, 0.6))])
    lip = box("lip", -9.0, 9.0, -44.5, -38.0, 8.5, 13.0)          # its upturned front lip
    bev(lip, 0.6, 1)
    parts = [paint(tr, BRIGHT, 0.7), paint(lip, BRIGHT, 0.7)]
    for sx in (-1, 1):            # its arms run back outside the trigger plate to the pivot tube
        ear = prism("ear", [(80.0, -52.0), (112.0, -46.0), (132.0, -40.5), (133.5, -34.5), (128.0, -30.5), (118.0, -33.0),
                            (80.0, -42.0)], sx * 12.2, sx * 14.2)
        bev(ear, 0.5, 1)
        parts.append(paint(ear, BRIGHT, 0.7))
    boss = lathe("boss", [(-14.3, 0.0), (-14.3, 3.4), (14.3, 3.4), (14.3, 0.0)], 12, origin=CARRIER_O, axis=(1, 0, 0), e1=(0, 1, 0))
    parts.append(paint(boss, STEEL_DK, 0.4))
    o = join(parts, "pump12_carrier")
    bl.set_origin(o, P(*CARRIER_O))
    return o


def latch(side):
    """A shell latch: a thin strip inside the receiver wall at the loading port, its rear
    held at the front trigger-plate pin end, its hooked front tip holding the shells in the tube."""
    sx = -1 if side == "l" else 1
    st = prism("latch", [(-12.0, -50.5), (36.0, -50.5), (38.5, -47.0), (36.0, -43.5), (-6.0, -43.5), (-12.0, -45.0)],
               sx * 14.4, sx * 13.0)
    tooth = prism("tooth", [(-12.0, -50.0), (-6.5, -50.0), (-7.5, -45.0), (-12.0, -45.5)], sx * 13.2, sx * 10.8)
    bev(st, 0.3, 1)
    bev(tooth, 0.3, 1)
    o = join([paint(st, BRIGHT, 0.6), paint(tooth, BRIGHT, 0.6)], "pump12_latch_" + side)
    bl.set_origin(o, P(*LATCH_O[0 if side == "l" else 1]))
    return o


def release():
    """The action (slide) release lever on the left of the trigger plate, at the front of the
    guard opening: a flat arm along the guard's left face from its pin, its finger tab turned in
    across the opening's front top, where the trigger finger pushes it up to free the pump."""
    zo = RELEASE_O[2]
    arm = prism("rel", [(zo - 4.0, -50.2), (zo + 5.5, -50.2), (zo + 9.6, -53.4), (zo + 10.2, -57.6), (zo + 8.6, -58.8),
                        (zo + 6.4, -56.8), (zo - 1.0, -54.6), (zo - 4.0, -53.4)], -7.3, -6.0)
    bev(arm, 0.45, 2 if HI else 1)
    tab = prism("tab", [(zo + 6.4, -54.4), (zo + 9.2, -54.4), (zo + 11.2, -56.6), (zo + 10.6, -58.8), (zo + 8.4, -59.0),
                        (zo + 6.6, -57.2)], -6.4, -1.6)
    bev(tab, 0.45, 2 if HI else 1)
    hub = lathe("hub", [(-7.5, 0.0), (-7.5, 2.0), (-7.2, 2.3), (-6.0, 2.3), (-6.0, 0.0)], 12, origin=(0, RELEASE_O[1], RELEASE_O[2]),
                axis=(1, 0, 0), e1=(0, 1, 0))
    o = join([paint(arm, STEEL, 0.8), paint(tab, STEEL, 0.9), paint(hub, BRIGHT, 0.6)], "pump12_release")
    bl.set_origin(o, P(*RELEASE_O))
    return o


def shell():
    """A 2 3/4" 12-gauge shell: brass head with its rim and primer, red hull, star crimp.
    Origin at the head face, the hull along -Z."""
    s = 18 if not HI else 40
    crimp = (lambda t, a, r: r - (0.25 * max(0.0, math.cos(t * 3)) ** 2 if a < -62.0 else 0.0)) if HI else None
    hd = lathe("head", [(0, 0.0), (0, 2.9), (-0.25, 2.9), (-0.25, 3.6), (0.0, 3.8), (0.0, 10.9), (-0.3, 11.15), (-1.3, 11.15),
                        (-1.6, 10.2), (-2.4, 10.2), (-2.6, 10.35), (-12.0, 10.35), (-12.0, 0.0)], s, origin=(0, 0, 0))
    paint(hd, BRASS, 0.3)
    hu = lathe("hull", [(-11.6, 0.0), (-11.6, 10.25), (-61.2, 10.25), (-62.6, 9.9), (-63.5, 9.2), (-63.5, 8.0), (-63.0, 3.0),
                        (-62.8, 0.0)], s, origin=(0, 0, 0), mod=crimp)
    paint(hu, HULL, 0.0)
    o = join([hd, hu], "pump12_shell")
    bl.set_origin(o, P(0, 0, 0))
    return o


def build(hi):
    global HI, SEG
    HI, SEG = hi, (40 if hi else 20)
    return {"pump12_receiver": receiver(), "pump12_barrel": barrel(), "pump12_stock": stock(),
            "pump12_forend": forend(), "pump12_slide": slide(), "pump12_carrier": carrier(),
            "pump12_latch_l": latch("l"), "pump12_latch_r": latch("r"), "pump12_release": release(),
            "pump12_shell": shell()}


# ---------------------------------------------------------------- material + bake
def edge_mask(g, radius=0.0009, lo=0.015, hi=0.09):
    """Convex and concave edges from a Bevel node (the rounded normal against the true one):
    a thin band along each edge whatever the mesh's triangulation (Pointiness smears across the
    long triangles of a boolean-cut face into cloudy patches)."""
    bv = g.node("ShaderNodeBevel", Radius=radius)
    bv.samples = 8
    geo = g.nt.nodes.new("ShaderNodeNewGeometry")
    d = g.node("ShaderNodeVectorMath")
    d.operation = "DOT_PRODUCT"
    g.nt.links.new(bv.outputs["Normal"], d.inputs[0])
    g.nt.links.new(geo.outputs["Normal"], d.inputs[1])
    e = g.math("SUBTRACT", 1.0, d.outputs["Value"])
    return g.ramp(e, (0, 0, 0), (1, 1, 1), lo, hi)


def finish(o, name, tilt=0.0):
    """Every part's colour from its vertex colours: an even blued / anodised black, worn bright
    only along its edges and corners (alpha = how much), a faint lengthwise polish; walnut where
    'wd' says wood: a red-brown oil finish with low-contrast grain running along the gun."""
    g = mats._G(o, name)
    at = g.nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    wd = g.nt.nodes.new("ShaderNodeAttribute")
    wd.attribute_name = "wd"
    base = at.outputs["Color"]
    # a barely-there mottle and a lengthwise polish streak (Blender Y is along the gun)
    mott = g.ramp(g.noise(140.0, 4, 0.5), (0.975, 0.975, 0.975), (1.015, 1.015, 1.015))
    c = g.mix(base, mott, 1.0, "MULTIPLY")
    polish = g.ramp(g.noise(1.0, 3, 0.5, vec=g.scaled(700.0, 12.0, 700.0)), (0.965, 0.965, 0.97), (1.04, 1.04, 1.045), 0.3, 0.7)
    c = g.mix(c, polish, 1.0, "MULTIPLY")
    edge = edge_mask(g)
    wear = g.math("MULTIPLY", edge, at.outputs["Alpha"])
    scuff = g.ramp(g.noise(70.0, 6, 0.6), (0.45, 0.45, 0.45), (1.0, 1.0, 1.0), 0.35, 0.65)
    wear = g.math("MULTIPLY", wear, scuff)
    c = g.mix(c, g.mix(base, (0.16, 0.16, 0.17), 0.65), wear)
    # walnut: long figure lines along the gun (the bands vary across X and Z, barely along Y),
    # low contrast, under an oil finish; fine lengthwise fibre streaks and pores
    # (the stock's grain follows its axis, sloping down from the wrist to the butt: `tilt`)
    mp = g.node("ShaderNodeMapping")
    g.nt.links.new(g.co, mp.inputs["Vector"])
    mp.inputs["Rotation"].default_value = (tilt, 0.0, 0.0)
    mp.inputs["Scale"].default_value = (16.0, 0.9, 26.0)
    w = g.node("ShaderNodeTexWave", Scale=1.0, Distortion=7.0, Detail=3.0, **{"Detail Scale": 0.6, "Detail Roughness": 0.55})
    w.wave_type = "BANDS"
    w.bands_direction = "Z"
    w.wave_profile = "SAW"
    g.nt.links.new(mp.outputs["Vector"], w.inputs["Vector"])
    grain = g.ramp(w.outputs["Fac"], (0.066, 0.026, 0.0105), (0.094, 0.039, 0.0155), 0.05, 0.55)
    w2 = g.node("ShaderNodeTexWave", Scale=3.1, Distortion=5.0, Detail=2.0, **{"Detail Scale": 0.8})
    w2.wave_type = "BANDS"
    w2.bands_direction = "Z"
    g.nt.links.new(mp.outputs["Vector"], w2.inputs["Vector"])
    grain = g.mix(grain, g.ramp(w2.outputs["Fac"], (0.92, 0.92, 0.92), (1.03, 1.03, 1.03), 0.2, 0.8), 1.0, "MULTIPLY")
    fibre = g.ramp(g.noise(1.0, 4, 0.55, vec=g.scaled(600.0, 18.0, 600.0)), (0.88, 0.88, 0.88), (1.06, 1.06, 1.06), 0.3, 0.7)
    grain = g.mix(grain, fibre, 1.0, "MULTIPLY")
    figure = g.ramp(g.noise(1.0, 3, 0.5, vec=g.scaled(14.0, 1.2, 14.0)), (0.86, 0.86, 0.86), (1.08, 1.06, 1.04), 0.35, 0.65)
    grain = g.mix(grain, figure, 1.0, "MULTIPLY")
    pores = g.ramp(g.noise(1.0, 2, 0.5, vec=g.scaled(1500.0, 120.0, 1500.0)), (0.86, 0.86, 0.86), (1.0, 1.0, 1.0), 0.55, 0.65)
    grain = g.mix(grain, pores, 1.0, "MULTIPLY")
    handled = g.ramp(edge_mask(g, 0.0015, 0.01, 0.08), (1, 1, 1), (1.22, 1.16, 1.12))     # handled edges: the finish rubbed lighter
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
    tmp = os.environ.get("BL_TMP", "/tmp/pump12_build")
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        tilt = 0.24 if n == "pump12_stock" else 0.0
        finish(o, n, tilt)
        finish(hi[n], n + "_hi", tilt)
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
    bl.export(list(lo.values()), "pump12")


def check_render(lo, out):
    """Shapes only: orthographic side (its right, muzzle to the right), top (its left side up),
    front (down the muzzle) and 3/4 views, flat-shaded with the vertex colours (wood drawn brown)."""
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
    sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.clip_end = 10
    ctr = P(0, -70, -45)
    hp = math.pi / 2
    views = [("side", ctr + Vector((2, 0, 0)), (hp, 0, hp), 1.2, (1600, 560)),
             ("top", ctr + Vector((0, 0, 2)), (0, 0, hp), 1.2, (1600, 300)),
             ("front", P(-6, -70, -900), (hp, 0, math.pi), 0.28, (600, 600)),
             ("q", None, None, 1.0, (1600, 700))]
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
    H = sum(im.size[1] for im in ims)
    sheet = Image.new("RGB", (W, H), (60, 60, 60))
    y = 0
    for im in ims:
        sheet.paste(im, (0, y))
        y += im.size[1]
    sheet.save(out)
    print("check", out)


if __name__ == "__main__":
    q = bl.arg("--quick")
    run({"pump12_receiver": 1024, "pump12_barrel": 1024, "pump12_stock": 1024, "pump12_forend": 512, "pump12_slide": 512,
         "pump12_carrier": 128, "pump12_latch_l": 64, "pump12_latch_r": 64, "pump12_release": 64, "pump12_shell": 256},
        quick=q if isinstance(q, str) else None)
