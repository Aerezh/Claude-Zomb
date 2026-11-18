"""
The Colt M16A1 (Model 603): 20-inch barrel, the A1 "birdcage" flash hider
with six open slots, A-frame front sight base with its bayonet lug and
sling swivel, triangular (left/right half) handguards under a triangular front
cap and a round slip ring, the weld spring and castellated barrel nut, the A1
upper with its carry handle, A1 rear sight (flip L aperture, windage drum),
teardrop forward assist, ejection port and dust cover, the slick-side A1 lower
with its fixed trigger guard, the A1 pistol grip (checkered sides, no finger
swell), the A1 fixed stock with its trap-door butt plate and sling swivel, and
the 30-round aluminium magazine.

Every part is a solid shaped in section and in plan, not a side silhouette
pushed out to one width: round parts are turned (flash hider with its slots and
bore, barrel steps, slip ring, spring, barrel nut and its teeth), the handguard
is lofted from rounded-triangle sections (point down) that open into a circle at
the slip ring, the upper receiver from its real section (the round bolt-carrier
bulge, the narrower top under the handle, the side walls down to the seam), the
pistol grip from egg-shaped horizontal sections (narrow front strap, wide rear),
the stock from rounded-rectangle sections widening and deepening to the butt,
the magazine along its real path (straight, then a gentle arc) with its pressed
side ribs, the handguard's row of oval vents along its top. Colour is
procedural (black anodised aluminium and phosphated steel worn to bare metal at
the edges, black glass-filled nylon furniture, grey anodised magazine; an even
matte finish with only a fine grain, worn lighter on the sharp edges), baked per
part with ambient occlusion and the detailed copy's normals (grip checkering,
butt plate grooves, knurled windage drum, serrations, pins, seams).

    python3 tools/blender/m16.py            # build, bake, export assets/models/m16.glb
    python3 tools/blender/m16.py --count    # just build, print the triangle counts
    python3 tools/blender/m16.py --views out_dir   # also quick orthographic checks (workbench)

REFERENCES (looked at, never shipped; no texture comes from a photo)
 - tools/blender/ref/m16a1.jpg: the side-on photo (left side, 1024 px, 1.02 mm
   per px): the side profile and the position of every part, measured off its
   silhouette (column and row scans).
 - Wikimedia Commons: File:M16A1 cutaway noBg.jpg (handguard section, vent holes,
   heat shield), File:NMAH-2004-26289-10.jpg, File:M16A1 rifle.jpg, File:M16a1.jpg,
   File:2020-03-29 - Cache flammes de carabine Colt M16A1.jpg (the A1 birdcage:
   front ring, six open slots, rear rings and wrench collar), File:M16A1 rifle rear
   sight FM 3-22.9 (23-9) Fig 2-3.png (the flip aperture), File:M16 front sight post
   P1010030.JPG, File:Mil-Spec AR-15 lower receiver right side view.jpg.
 - YouTube frames (i.ytimg.com hq1-3 / maxres): C1eDBTHAZrg (Colt M16A1 left side
   close up: selector, bolt catch, the pad on the upper, the weld spring),
   1dO_ns_WnwM (right side: ejection port with the cover open, the bolt carrier and
   its forward-assist notches, the teardrop forward assist, the windage drum),
   i6eWJsnMnig / 2op9hxbL7g8 (triangular handguard halves, heat shields, vent
   holes), M5GRubGYksw / 9vt7qk_8ELY (the A1 stock from the side, top and below:
   its taper in width), R6npGYgI3eE, AoBIInJGJl8, dj-BvdB3qHc (three-quarter and
   from above), BpPbvMqYTZs (rear of the upper, charging handle), C-rSVmAoaUg
   (the handguard's scalloped top), 2op9hxbL7g8 (handguard halves: the row of
   oval vents along their top edges).
 - Commons File:NMAH-2004-26289-10.jpg (M16A1 with the 30-round magazine, right
   side): the magazine's length, lean and curve; the forward assist housing, the
   release button behind the well's rib. File:M16A1 Rifle 250703-M-BD822-1014.jpg:
   the handguard's top vents.
 - Magazine length: the USGI 30-round body is about 7.4 in (188 mm) over all, the
   same envelope as the Magpul PMAG 30 (listed 7.5 x 2.36 x 0.98 in).
 - TM 9-1005-249-10 (M16A1 operator's manual) data: length 39 in (990 mm) with the
   flash suppressor, barrel 20 in (508 mm), sight radius 19.75 in.

KEY DIMENSIONS (mm) modelled to: overall 986 (muzzle px 22 to butt px 989);
barrel 15.9 (0.625 in) ahead of the front sight, 17.8 under the handguard, 19 at
the nut; flash hider 22.4 across, 58 long, six 4.5 mm slots; front sight base
23 wide, tower 20 at its foot to 14 at the ears, ears 3.6 thick, post 2.2 square;
handguard 40 wide x 39 tall (rounded triangle, point down) at the cap to a 59
circle at the slip ring (64 across), 11 oval vents 14.5 x 7 at a 23 mm pitch along
its top (cut down into the hollow over the heat shield); barrel nut 43 across,
20 teeth; upper
receiver 31 across the bolt-carrier bulge, 18 across its top under the handle,
25.6 at the seam; ejection port 65 x 15; carry handle bar 15 wide and 6 deep at
the front to 10 at the rear, its window 130 x 24 (px 553-683) with rounded ends,
the rear leg (rear sight housing) 18 wide, sloping down to the charging handle,
the aperture's slot 9.8 between its ears, windage drum 12 across at its top rear;
forward assist housing 14 across and 50 long (px 650-700, at bore height, angled
out 5 mm toward the rear), the A1 teardrop button 11 x 17 x 4 on its plunger;
lower receiver 25 wide; magazine well 29 wide and 70 long outside (px 558-626,
behind the pivot lug), cavity 23.4 x 64.6, its mouth sloping down 13 mm toward the
rear with a flared lip 32 wide, its front lower corner rounded r 4; the right-hand
rib down the well's rear ahead of the release button (px 624, 212, 10 across);
trigger guard 11.5 wide, its opening 50 x 27 (px 630-679, rows 229.5-257);
pistol grip 22 wide at the front strap to 32 at its widest, 34 front to back, its
flat top just under the lower's floor; stock 30 wide x 51 tall at the receiver to
44 x 122 at the butt (it tapers in plan); the USGI 30-round magazine 22.6 wide
(24.2 over its two pressed ribs) x 63.5 front to back all the way down, 185 long
from the feed lips to the floorplate, straight for its top 71 mm (in the well, held
3 deg forward of square to the bore) and then a gentle arc that turns it a further
15 deg, its bottom ~198 mm below the bore; floorplate flat, 25.4 x 67, 4.6 thick.

PARTS (object: what it is; its origin and how it moves)
 m16_body    metal: flash hider, barrel, front sight, handguard cap, slip ring,
             weld spring, barrel nut, upper + carry handle + rear sight, forward
             assist, dust cover hinge rod, lower + magazine well, pins, trigger
             guard, trigger, butt plate, swivels. Fixed.
 m16_furn    nylon: handguards, pistol grip, stock. Fixed.
 m16_mag     the magazine; origin at the well's mouth on its axis (px 592, 251):
             it slides out along its own axis, 3 deg forward of straight down.
 m16_bolt    the bolt carrier and bolt seen through the ejection port; origin on
             the bore at px 600: slides back along +Z (Godot) up to ~0.07 m when
             firing (the rig's "bolt").
 m16_charge  the charging handle (T-handle at the rear of the upper, under the
             rear sight) with its shaft; origin px (744, 165): slides back +Z
             (Godot) up to ~0.07 m when racked; does not move when firing.
 m16_dust    the dust cover; origin on its hinge rod (px 598, 185.6, x +15.8 mm):
             turns about Z (Godot), open = rotation.z -1.75 (hangs down).
 m16_magrel  the magazine release button (right); origin at its root on the well
             side behind the rib (px 624, 212, x +14.5 mm): slides -X (in) 3 mm
             when pressed.
 m16_catch   the bolt catch (left); origin on its pin (px 636, 205, x -14.8 mm):
             turns about X, +0.2 rad lifts the paddle (bolt held open).
 m16_sel     the selector (left); origin on its shaft (px 684, 212, x -12.5 mm):
             turns about X: 0 safe (lever forward), pi/2 semi (up), pi auto (back).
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
from mathutils import Vector

K = 0.00102          # metres per photo pixel
X0, Y0 = 621.0, 183.0
MM = 0.001
BORE = 177.0


def Y(px):
    return (X0 - px) * K


def Z(py):
    return (Y0 - py) * K


ZB = Z(BORE)


def L(px, py, x=0.0):
    return (x, Y(px), Z(py))


def P(px, py):
    return (Y(px), Z(py))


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


def loft(name, rings, caps=True, loop=False):
    """Rings of 3D points (all the same count) joined in order; capped with n-gons
    (or, loop: the last ring joined back to the first, for a closed lathe profile)."""
    n = len(rings[0])
    verts = [p for r in rings for p in r]
    faces = []
    m = len(rings)
    for i in range(m if loop else m - 1):
        a, b = i * n, ((i + 1) % m) * n
        for j in range(n):
            k = (j + 1) % n
            faces.append((a + j, a + k, b + k, b + j))
    if caps and not loop:
        faces.append(tuple(reversed(range(n))))
        faces.append(tuple(range((m - 1) * n, m * n)))
    return mesh_obj(name, verts, faces)


def fillet(corners, nc):
    """A polygon [(u, v, r)] with each corner rounded by radius r (nc+1 points; r = 0: the bare corner)."""
    out = []
    n = len(corners)
    for i in range(n):
        px, pz, r = corners[i]
        Pp = Vector((px, pz))
        if r <= 0.0 or nc < 1:
            out.append((px, pz))
            continue
        A = Vector(corners[i - 1][:2])
        B = Vector(corners[(i + 1) % n][:2])
        u = (A - Pp).normalized()
        v = (B - Pp).normalized()
        ang = math.acos(max(-1.0, min(1.0, u.dot(v))))
        t = r / math.tan(ang / 2)
        t = min(t, (A - Pp).length * 0.49, (B - Pp).length * 0.49)
        rr = t * math.tan(ang / 2)
        c = Pp + (u + v).normalized() * (rr / math.sin(ang / 2))
        p0 = Pp + u * t
        p1 = Pp + v * t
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


def polar(poly, c, n, phase=0.0):
    """Resample a convex-ish closed polygon [(x, z)] as n points on rays from c
    (angle 0 straight up, clockwise seen from behind = toward +x first)."""
    out = []
    m = len(poly)
    for k in range(n):
        th = phase + 2 * math.pi * k / n
        d0, d1 = math.sin(th), math.cos(th)
        best = None
        for i in range(m):
            a = poly[i]
            b = poly[(i + 1) % m]
            ex, ez = b[0] - a[0], b[1] - a[1]
            det = -d0 * ez + ex * d1
            if abs(det) < 1e-14:
                continue
            rx, rz = a[0] - c[0], a[1] - c[1]
            t = (-rx * ez + ex * rz) / det
            s = (d0 * rz - d1 * rx) / det
            if t > 0 and -1e-9 <= s <= 1 + 1e-9:
                best = t if best is None else max(best, t)
        out.append((c[0] + d0 * best, c[1] + d1 * best))
    return out


def resample(poly, n):
    """A closed polygon resampled to n points evenly by arc length."""
    pts = [Vector(p) for p in poly]
    seg = [(pts[(i + 1) % len(pts)] - pts[i]).length for i in range(len(pts))]
    tot = sum(seg)
    out = []
    i, acc = 0, 0.0
    for k in range(n):
        s = tot * k / n
        while acc + seg[i] < s:
            acc += seg[i]
            i += 1
        f = (s - acc) / seg[i] if seg[i] > 0 else 0.0
        p = pts[i].lerp(pts[(i + 1) % len(pts)], f)
        out.append((p.x, p.y))
    return out


def circle(n, r, cx=0.0, cz=None, phase=0.0):
    cz = ZB if cz is None else cz
    return [(cx + math.sin(phase + 2 * math.pi * i / n) * r, cz + math.cos(phase + 2 * math.pi * i / n) * r) for i in range(n)]


def sec_ring(y, pts):
    return [(x, y, z) for (x, z) in pts]


def lathe(name, prof, n, cz=None, cx=0.0, loop=False, phase=0.0):
    """A turned part along the bore from [(px, r_mm)] (r may be a callable(px) -> ring)."""
    rings = []
    for px, r in prof:
        pts = r(px) if callable(r) else circle(n, r * MM, cx, cz, phase)
        rings.append(sec_ring(Y(px), pts))
    return loft(name, rings, caps=not loop, loop=loop)


def prism_x(name, pts_px, w, xc=0.0):
    """A side outline (photo px) w metres across, centred on X = xc."""
    return bl._poly_mesh(name, [P(*p) for p in pts_px], xc - w / 2, xc + w / 2)


def taper_x(o, wfun, xc=0.0):
    """Scale a part's width about X = xc by wfun(z) (a front view that narrows upward)."""
    for v in o.data.vertices:
        v.co.x = xc + (v.co.x - xc) * wfun(v.co.z)
    return o


def prism_y(name, pts_xz, y0, y1):
    return loft(name, [sec_ring(y0, pts_xz), sec_ring(y1, pts_xz)])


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


def boxc(name, size, loc, rot=(0, 0, 0)):
    b = bl.box(name, size, loc=loc)
    b.rotation_euler = rot
    return b


def cylx(name, r, length, loc, verts):
    return bl.cyl(name, r, length, loc=loc, rot=(0, math.pi / 2, 0), verts=verts)


def cyly(name, r, length, loc, verts):
    return bl.cyl(name, r, length, loc=loc, rot=(math.pi / 2, 0, 0), verts=verts)


def strip(name, path_px, w, t, nc=0, x=0.0, tw=None, rw=0.2):
    """A bar swept along a side-view path (photo px): w across (X), t thick in the
    side plane; tw(f) scales the thickness along it. Rounded across if nc."""
    pts = [Vector(P(*p)) for p in path_px]
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        tg = (b - a).normalized()
        nrm = Vector((-tg.y, tg.x))
        th = t * (tw(i / (len(pts) - 1)) if tw else 1.0)
        rr = min(w, th) * rw * (nc > 0)
        sec = fillet([(w / 2, th / 2, rr), (w / 2, -th / 2, rr), (-w / 2, -th / 2, rr), (-w / 2, th / 2, rr)], nc)
        rings.append([(x + sx, p.x + nrm.x * sz, p.y + nrm.y * sz) for (sx, sz) in sec])
    return loft(name, rings)


def wire(name, pts3, r, n):
    """A round wire along 3D points (a closed loop if the last == the first)."""
    Pp = [Vector(p) for p in pts3]
    loop = (Pp[0] - Pp[-1]).length < 1e-6
    if loop:
        Pp = Pp[:-1]
    rings = []
    m = len(Pp)
    for i in range(m):
        a = Pp[(i - 1) % m] if loop else Pp[max(i - 1, 0)]
        b = Pp[(i + 1) % m] if loop else Pp[min(i + 1, m - 1)]
        tg = (b - a).normalized()
        up = Vector((1, 0, 0)) if abs(tg.x) < 0.9 else Vector((0, 0, 1))
        u = tg.cross(up).normalized()
        v = tg.cross(u).normalized()
        rings.append([Pp[i] + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * r for k in range(n)])
    return loft(name, rings, caps=not loop, loop=loop)


def dome(name, px, py, x, r, h, n, side):
    """A pin end / rivet head on a side wall at X = x, standing h out toward `side`."""
    c = cylx(name, r, h * 2, (x, Y(px), Z(py)), n)
    if n >= 12:
        bl.bevel(c, h * 0.6, 2, angle=20)
    return c


def stadium(name, ln, wd, depth, n=6):
    """A cutter: a slot ln long (Y) x wd wide (X) with round ends, depth tall (Z), at the origin."""
    r = wd / 2
    pts = []
    for k in range(n + 1):                       # front end: half circle
        a = math.pi * k / n
        pts.append((math.cos(a) * r, (ln / 2 - r) + math.sin(a) * r))
    for k in range(n + 1):                       # rear end
        a = math.pi + math.pi * k / n
        pts.append((math.cos(a) * r, -(ln / 2 - r) + math.sin(a) * r))
    return loft(name, [[(x, y, -depth / 2) for (x, y) in pts], [(x, y, depth / 2) for (x, y) in pts]])


def place(o, loc, z_axis, y_axis=None):
    """Turn o so its local Z points along z_axis (and its Y toward y_axis), at loc."""
    zv = Vector(z_axis).normalized()
    yv = Vector(y_axis if y_axis else (0, 1, 0))
    xv = yv.cross(zv).normalized()
    yv = zv.cross(xv).normalized()
    from mathutils import Matrix
    m = Matrix((xv, yv, zv)).transposed().to_4x4()
    m.translation = Vector(loc)
    o.matrix_world = m
    bl._active(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def interp(table, x):
    """Piecewise linear through [(x, y)]."""
    if x <= table[0][0]:
        return table[0][1]
    for (xa, ya), (xb, yb) in zip(table, table[1:]):
        if x <= xb:
            return ya + (yb - ya) * (x - xa) / (xb - xa)
    return table[-1][1]


def frange(a, b, step):
    n = max(1, int(round(abs(b - a) / step)))
    return [a + (b - a) * i / n for i in range(n + 1)]


# ------------------------------------------------------------------ the barrel group
def flash_hider(hi, n):
    """The A1 birdcage: front ring, six open slots, rear ring, two grooves either side
    of a collar, the wrench collar, the peel washer; hollow, the barrel's crown inside."""
    prof = [(22.0, 9.6), (22.7, 11.0), (27.0, 11.2), (57.5, 11.2), (63.0, 11.2), (63.4, 9.7), (65.4, 9.7), (65.9, 10.9),
            (69.0, 10.9), (69.4, 9.7), (71.4, 9.7), (71.9, 11.4), (77.6, 11.4), (78.1, 10.4), (80.0, 10.4),
            (80.0, 3.0), (58.6, 3.0), (58.0, 4.6), (57.4, 8.0), (24.2, 8.0), (23.2, 7.3), (22.2, 7.7)]
    fh = lathe("flash_hider", prof, n, loop=True)
    cs = []
    for k in range(6):                      # slots at 30 + 60k deg from the top: a prong straight up
        a = math.radians(30 + 60 * k)
        s = stadium("slot", (56.6 - 28.4) * K, 4.5 * MM, 9 * MM, 6 if hi else 3)
        d = Vector((math.sin(a), 0, math.cos(a)))
        c = Vector((0, Y(42.5), ZB)) + d * 10.5 * MM
        place(s, c, d, (0, 1, 0))
        cs.append(s)
    cutall(fh, cs)
    if hi:
        bl.bevel(fh, 0.0004, 2, angle=40)
    return [fh]


def barrel(hi, n):
    b = lathe("barrel", [(79, 7.95), (178, 7.95), (178.5, 8.9), (236, 8.9), (480, 8.9), (484, 9.5), (534, 9.5)], n)
    gas = cyly("gas_tube", 2.3 * MM, (300 - 226) * K, (0, Y(263), ZB + 13.6 * MM), 8 if hi else 6)
    return [b, gas]


def front_sight(hi, n, bs):
    out = []
    # the base around the barrel: round on top, flat sides, square-ish below
    sec = fillet([(-11.5 * MM, ZB + 12.6 * MM, 9.5 * MM), (11.5 * MM, ZB + 12.6 * MM, 9.5 * MM),
                  (11.5 * MM, ZB - 16.5 * MM, 3 * MM), (-11.5 * MM, ZB - 16.5 * MM, 3 * MM)], 6 if hi else 3)
    base = prism_y("fsb_base", sec, Y(179), Y(237))
    bl.bevel(base, 0.0012, bs, angle=40)
    out.append(base)
    # the A-frame tower, its window through, the ears either side of the post
    tower = prism_x("fsb_tower", [(185, 168), (189, 148), (193.5, 120), (195.5, 112.5), (212, 112.5), (214.5, 117),
                                  (227, 140), (239, 167)], 1.0)
    taper_x(tower, lambda z: (20.0 - 6.0 * min(max((z - Z(166)) / (Z(112) - Z(166)), 0), 1)) * MM)
    win = prism_x("fsb_win", [(198.5, 164), (201.5, 141), (204.5, 125), (208.5, 125), (229.5, 164)], 0.05)
    slot = boxc("ears", (6.8 * MM, (216 - 191) * K, (130 - 105) * K), L(203.5, 117.5))
    cutall(tower, [win, slot])
    bl.bevel(tower, 0.0009, bs, angle=40)
    out.append(tower)
    # the post: a round shank under a square blade; the detent plunger in front
    out.append(bl.cyl("post_shank", 2.6 * MM, (133 - 125) * K, loc=L(204.5, 129), verts=12 if hi else 8))
    post = boxc("post", (2.2 * MM, 2.2 * MM, (126 - 116) * K), L(204.5, 121))
    bl.bevel(post, 0.0003, 1)
    out.append(post)
    out.append(cyly("detent", 1.5 * MM, 4 * MM, L(197.5, 131), 10 if hi else 6))
    # bayonet lug below the front
    lug = prism_x("bayonet_lug", [(177, 189.5), (196, 189.5), (196, 198.5), (179, 198.5), (177, 196.5)], 9.0 * MM)
    bl.bevel(lug, 0.0008, bs)
    out.append(lug)
    flange = prism_x("lug_flange", [(178, 197), (196, 197), (196, 200), (178.5, 200)], 12.5 * MM)
    bl.bevel(flange, 0.0005, 1)
    out.append(flange)
    # the swivel lug under the rear, its rivet, the swivel (a wire loop that hangs)
    sl = prism_x("swivel_lug", [(214, 194), (234, 194), (233, 201.5), (216, 201.5)], 8.5 * MM)
    bl.bevel(sl, 0.0008, bs)
    out.append(sl)
    out.append(cylx("rivet", 1.8 * MM, 10.5 * MM, L(224, 199), 12 if hi else 6))
    loop = fillet([(-7.0, 199.0, 0.0), (7.0, 199.0, 0.0), (7.0, 226.0, 3.0), (-7.0, 226.0, 3.0)], 4 if hi else 2)
    def sw(p):
        x, py = p
        f = (py - 199.0) / 27.0
        return (x * MM, Y(224 + 8.5 * f), Z(py))
    pts = [sw(p) for p in loop]
    out.append(wire("swivel", pts + [pts[0]], 1.6 * MM, 8 if hi else 5))
    # the taper pins through the base
    for px in (190, 230):
        for sd in (-1, 1):
            out.append(dome("taper_pin", px, 172.5, sd * 11.6 * MM, 1.5 * MM, 0.35 * MM, 12 if hi else 6, sd))
    return out


def hg_section(px, n, grow=0.0):
    """The handguard section at photo x: a rounded triangle, point down (the two halves
    meet along the top and the bottom), opening into a circle at the slip ring."""
    t = (px - 240.0) / (506.0 - 240.0)
    W = (40.0 + 14.0 * t + 2 * grow) * MM
    top = ZB + (19.5 + 7.0 * t + grow) * MM
    bot = ZB - (20.0 + 16.0 * t + grow) * MM
    tri = fillet([(-W / 2, top, 0.30 * W), (0.0, top + 1.2 * MM, 0.0), (W / 2, top, 0.30 * W), (0.0, bot, 0.20 * W)], 8)
    # (the roundings eat into the corners: stretch it back out to the real width and depth)
    xs = [p[0] for p in tri]
    zs = [p[1] for p in tri]
    sx = W / (max(xs) - min(xs))
    sz = (top + 1.2 * MM - bot) / (max(zs) - min(zs))
    tri = [(x * sx, top + 1.2 * MM - (max(zs) - z) * sz) for (x, z) in tri]
    c = (0.0, (top + bot) / 2 + 2 * MM)
    pt = polar(tri, c, n)
    pc = circle(n, (29.5 + grow) * MM, 0.0, ZB)
    b = smoothstep(0.5, 1.0, t)
    return [(a[0] * (1 - b) + q[0] * b, a[1] * (1 - b) + q[1] * b) for a, q in zip(pt, pc)]


def handguard(hi):
    n = 64 if hi else 22
    xs = frange(240, 506, 3 if hi else 26.6)
    rings = [sec_ring(Y(px), hg_section(px, n)) for px in xs]
    # the rear end rolls in a little under the slip ring's lip
    rings.append(sec_ring(Y(507.5), [(x * 0.94, ZB + (z - ZB) * 0.94) for (x, z) in hg_section(506, n)]))
    hg = loft("handguard", rings)
    cs = []
    # the row of oval vents along the top, where the halves meet (11, ~23 mm apart):
    # they cut down through the crown into the hollow over the heat shield, so the
    # top line is scalloped from the side
    for i in range(11):
        px = 262.0 + i * 22.6
        t = (px - 240.0) / (506.0 - 240.0)
        top = ZB + (19.5 + 7.0 * t + 1.2) * MM
        s_ = stadium("vent", 14.5 * MM, 7.2 * MM, 14 * MM, 6 if hi else 3)
        s_.location = (0.0, Y(px), top)
        s_.rotation_euler = (math.atan2(7.0 * MM, (506 - 240) * K), 0, 0)
        cs.append(s_)
    if hi:   # the seam between the halves, top and bottom
        for ztop, zr in ((ZB + 19.5 * MM + 1.2 * MM, ZB + 26.5 * MM + 1.2 * MM), (ZB - 20 * MM, ZB - 36 * MM)):
            ang = math.atan2(zr - ztop, Y(506) - Y(240))
            g = boxc("seam", (0.7 * MM, (506 - 238) * K, 1.2 * MM), (0, (Y(240) + Y(506)) / 2, (ztop + zr) / 2), (ang, 0, 0))
            cs.append(g)
    cutall(hg, cs)
    return [hg]


def hg_cap(hi, n):
    """The triangular front cap (steel) the handguard's front end seats in."""
    m = 64 if hi else 22
    a = hg_section(240, m, grow=1.6)
    b = [(x * 0.82, ZB + (z - ZB) * 0.82) for (x, z) in a]
    rings = [sec_ring(Y(232.5), b), sec_ring(Y(233.5), a), sec_ring(Y(243.0), a)]
    cap = loft("hg_cap", rings)
    return [cap]


def slip_ring(hi, n):
    prof = [(502.6, 28.0), (503.2, 30.2), (504.6, 31.4), (507.0, 32.0), (519.0, 32.0), (521.0, 31.0), (522.0, 29.5),
            (522.0, 21.0), (503.4, 26.8)]
    return [lathe("slip_ring", prof, n + 8, loop=True)]


def spring_and_nut(hi, n):
    out = []
    # the weld spring's coils between the slip ring and the barrel nut (ribs on a core)
    prof = []
    for k in range(7):
        x = 522.0 + k * 1.75
        prof += [(x, 19.4), (x + 0.45, 20.7), (x + 1.3, 20.7)]
    prof += [(534.5, 19.4)]
    out.append(lathe("weld_spring", [(521.5, 19.0)] + prof + [(534.6, 19.0)], n))
    # the barrel nut: a flange with 20 teeth (notches) round it, its body into the upper
    def teeth(px):
        pts = []
        m = 40 if hi else 40
        for k in range(m):
            a = 2 * math.pi * k / m
            r = 21.6 if (k % 2 == 0) else 19.6
            pts.append((math.sin(a) * r * MM, ZB + math.cos(a) * r * MM))
        return pts
    nut = lathe("barrel_nut", [(534.2, teeth), (543.5, teeth)], 40)
    bl.bevel(nut, 0.0003, 1, angle=50)
    out.append(nut)
    out.append(lathe("rec_ring", [(542.5, 15.6), (547.5, 15.6)], n))
    return out


# ------------------------------------------------------------------ receivers
SEAM = 196.0


def upper_section(nc):
    half = [(9.2 * MM, Z(155), 3.2 * MM), (14.6 * MM, Z(164.5), 5.0 * MM), (15.5 * MM, ZB - 3 * MM, 4.0 * MM),
            (12.8 * MM, ZB - 12.0 * MM, 2.0 * MM), (12.8 * MM, Z(SEAM), 0.6 * MM)]
    return fillet(mirror_half(half), nc)


def upper(hi, n, bs):
    out = []
    up = prism_y("upper", upper_section(6 if hi else 3), Y(545.5), Y(742))
    cs = []
    # the ejection port through to the bolt carrier (right side), rounded corners
    port = loft("port", [[(x, Y(px), Z(py)) for (px, py) in fillet([(566, 169, 2.5), (630, 169, 2.5), (630, 184.5, 2.5), (566, 184.5, 2.5)], 3)]
                         for x in (4 * MM, 25 * MM)])
    cs.append(port)
    # the shallow seat the dust cover lies in
    seat = loft("seat", [[(x, Y(px), Z(py)) for (px, py) in fillet([(563, 167.4, 2.0), (633.5, 167.4, 2.0), (633.5, 186.7, 1.0), (563, 186.7, 1.0)], 2)]
                         for x in (14.75 * MM, 25 * MM)])
    cs.append(seat)
    # the charging handle's notch at the rear top
    cs.append(boxc("ch_notch", (40 * MM, (746 - 733.5) * K, (172.5 - 150) * K), L(739.75, 161.25)))
    cutall(up, cs)
    bl.bevel(up, 0.0008, bs, angle=35)
    out.append(up)
    # the raised pad on the left of the upper, ahead of the bolt catch
    pad = prism_x("pad", fillet([(573, 158.5, 2), (595, 158.5, 2), (595, 167.5, 2), (573, 167.5, 2)], 3), 3.0 * MM, xc=-14.0 * MM)
    bl.bevel(pad, 0.0007, bs)
    out.append(pad)
    # the dust cover's hinge rod, its ends through the lugs
    out.append(cyly("hinge_rod", 1.15 * MM, (637 - 561) * K, L(599, 185.6, 15.8 * MM), 8 if hi else 6))
    for px in (561.5, 636.5):
        lug = boxc("hinge_lug", (3.2 * MM, 2.6 * MM, 4.0 * MM), L(px, 186.0, 14.6 * MM))
        bl.bevel(lug, 0.0006, 1)
        out.append(lug)
    out += forward_assist(hi, n, bs)
    out += carry_handle(hi, n, bs)
    return out


def forward_assist(hi, n, bs):
    """The A1 forward assist (right side): a round housing ~14 mm across running
    ~50 mm back along the upper at bore height, faired into the receiver at its front
    and angled out toward the rear; the plunger out of its back end and on it the A1
    teardrop button, a flat plate facing rearward with its point hanging down."""
    out = []
    a = Vector(L(650, 175.5, 9.5 * MM))
    b = Vector(L(700, 175.0, 14.5 * MM))
    d = (b - a).normalized()
    u = d.cross(Vector((0, 0, 1))).normalized()
    v = u.cross(d).normalized()
    m = n + 4
    def ring(t, r):
        c = a + (b - a) * t
        return [c + (u * math.cos(2 * math.pi * k / m) + v * math.sin(2 * math.pi * k / m)) * r * MM for k in range(m)]
    prof = [(-0.42, 2.0), (-0.3, 4.6), (-0.17, 6.3), (-0.04, 7.0), (0.97, 7.0), (1.0, 6.5), (1.0, 4.9)]
    h = loft("fa_housing", [ring(t, r) for t, r in prof])
    out.append(h)
    # the plunger and the teardrop button on it
    pl = bl.cyl("fa_plunger", 4.2 * MM, 11 * MM, verts=16 if hi else 10)
    place(pl, b + d * 5.0 * MM, d, (0, 0, 1))
    bl.bevel(pl, 0.0005, 1, angle=40)
    out.append(pl)
    td = fillet([(0.0, 6.2, 5.6), (5.6, 0.0, 5.2), (1.6, -10.6, 1.6), (-1.6, -10.6, 1.6), (-5.6, 0.0, 5.2)], 6 if hi else 3)
    btn = loft("fa_button", [[(x * MM, y * MM, 0.0) for (x, y) in td], [(x * MM, y * MM, 4.0 * MM) for (x, y) in td]])
    place(btn, b + d * 10.0 * MM, d, (0, 0, 1))
    bl.bevel(btn, 0.0011, bs + 1, angle=30)
    if hi:   # the serrated thumb face
        cs = []
        for k in range(5):
            g = boxc("fa_ser", (13 * MM, 0.7 * MM, 0.8 * MM), (0, 0, 0))
            place(g, b + d * 14.1 * MM + v * (3.0 - 2.4 * k) * MM, d, (0, 0, 1))
            cs.append(g)
        cutall(btn, cs)
    out.append(btn)
    return out


def carry_handle(hi, n, bs):
    """The A1 carry handle: a bar over a long window with rounded ends, its rear leg
    slanting down to the charging handle; the leg is the rear sight's housing (wider),
    with the aperture's slot between its ears, the flip aperture standing in it, the
    knurled windage drum at its top rear on the right and the shaft end on the left."""
    out = []
    outer = [(545.5, 157), (545.5, 133), (547.5, 127.5), (552, 124.3), (560, 123.3), (620, 120.0), (660, 116.8),
             (680, 116.2), (681, 157)]
    h = prism_x("handle", outer, 15.0 * MM)
    window = prism_x("window", fillet([(553, 153, 4.5), (553, 129, 9), (667, 126.5, 10), (683, 153, 4)], 6 if hi else 3), 0.05)
    window2 = prism_x("window2", fillet([(553, 153, 4.5), (553, 129, 9), (667, 126.5, 10), (683, 153, 4)], 6 if hi else 3), 0.05)
    # the bar's hollow underside: a shallow channel along it
    chan = prism_x("chan", [(562, 127.2), (658, 125.0), (658, 130), (562, 132)], 8.5 * MM)
    cutall(h, [window, chan])
    bl.bevel(h, 0.0016, bs + 1, angle=35)
    out.append(h)
    # the rear leg (the rear sight housing): 18 wide, its back sloping down to the charging handle
    leg = prism_x("rs_leg", [(670, 157), (670, 116.0), (688, 114.2), (693, 115), (697, 118.5), (705, 132), (712, 144),
                             (718, 152), (722, 157)], 18.0 * MM)
    slot = boxc("rs_slot", (9.8 * MM, (699 - 678) * K, 24 * MM), L(688.5, 119.5))
    cutall(leg, [window2, slot])
    bl.bevel(leg, 0.0014, bs + 1, angle=35)
    out.append(leg)
    # the flip aperture (the long-range leaf up), its peep
    ap = prism_x("aperture", fillet([(686.3, 131, 0), (690.3, 131, 0), (690.3, 117.2, 1.4), (686.3, 117.2, 1.4)], 2), 9.0 * MM)
    cutall(ap, [cyly("peep", 1.0 * MM, 0.03, L(688.3, 121.5), 12 if hi else 8)])
    out.append(ap)
    # the windage drum on the right (knurled rim), the shaft end on the left
    dr = cylx("windage", 6.0 * MM, 3.4 * MM, L(686, 125.5, 10.7 * MM), 32 if hi else 12)
    bl.bevel(dr, 0.0006, bs, angle=40)
    if hi:
        ks = []
        for k in range(36):
            a = 2 * math.pi * k / 36
            g = boxc("knurl", (4.0 * MM, 0.6 * MM, 1.2 * MM), (10.7 * MM, Y(686) + math.sin(a) * 6.1 * MM, Z(125.5) + math.cos(a) * 6.1 * MM), (a, 0, 0))
            ks.append(g)
        cutall(dr, ks)
    out.append(dr)
    out.append(cylx("windage_hub", 2.6 * MM, 1.6 * MM, L(686, 125.5, 12.9 * MM), 12 if hi else 6))
    out.append(dome("shaft_end", 686, 125.5, -9.0 * MM, 2.8 * MM, 0.6 * MM, 12 if hi else 8, -1))
    return out


def lower(hi, n, bs):
    """The A1 lower: the receiver (25 wide) from the front pivot lug to the buffer
    tower, its floor over the trigger guard; the magazine well (29 wide, 68 long
    outside, cavity 23.4 x 64.6) set back behind the pivot lug, its front corner
    rounded, its mouth sloping down toward the rear with a flared lip round it; the
    raised rib down the well's rear on the right (ahead of the release button) and the
    narrow one on the left; the bolt catch's boss; the trigger guard (opening ~50 x
    27); the trigger; the pins."""
    out = []
    nc = 4 if hi else 2
    body = prism_x("lower", [(546, SEAM), (745, SEAM), (745, 216.5), (729, 218.5), (722, 223), (719.5, 229.5), (624, 229.5),
                             (624, 240), (560, 240), (560, 213), (555, 210.5), (549.5, 207), (546.5, 203)], 25.0 * MM)
    well = prism_x("well", fillet([(558, SEAM, 0), (632, SEAM, 0), (632, 227, 1.0), (626.5, 229.5, 1.0), (626.5, 256.5, 2.0),
                                   (558, 243.5, 4.0)], nc), 29.0 * MM)
    bl.bevel(well, 0.0012, bs, angle=35)
    lip = prism_x("well_lip", fillet([(557.0, 237.5, 0), (559.2, 237.5, 0), (559.2, 241.0, 2.0), (563, 243.8, 0), (627.6, 254.4, 0),
                                      (627.6, 258.2, 1.0), (561, 247.4, 2.0), (557.0, 244.0, 2.0)], nc), 32.0 * MM)
    bl.bevel(lip, 0.0007, 1, angle=35)
    ears = prism_x("pivot_ears", [(543.5, SEAM + 1), (545, 188), (550, 184), (557, 184.5), (562, 190), (562.5, SEAM + 1)], 29.0 * MM)
    bl.bevel(ears, 0.0012, bs, angle=35)
    tail = prism_x("takedown_ears", [(716, SEAM + 1), (718, 191), (724, 188.5), (734, 189), (740, 194), (740, SEAM + 1)], 25.0 * MM)
    bl.bevel(tail, 0.001, bs, angle=35)
    # the trigger's slot in the floor over the guard
    cutall(body, [boxc("trig_slot", (8.5 * MM, (677 - 644) * K, 8 * MM), L(660.5, 229.5))])
    bl.bevel(body, 0.0012, bs, angle=35)
    # the magazine's cavity, along the magazine's axis, up to the seam
    d = Vector((0.0, math.sin(MAG_LEAN), -math.cos(MAG_LEAN)))
    M = Vector(L(*MAG_TOP))
    for o in (well, body, lip):
        cutall(o, [boxc("mag_hole", (23.4 * MM, 64.6 * MM, 80 * MM), M - d * 0.032, (MAG_LEAN, 0, 0))])
    out += [body, well, lip, ears, tail]
    # the ribs on the well's sides: the right one between the well and the release button
    rr = prism_x("rib_r", fillet([(609.5, 198.0, 1.0), (616.0, 198.0, 1.0), (616.0, 228.0, 2.0), (609.5, 231.0, 1.5)], nc), 2.6 * MM, xc=15.2 * MM)
    rl = prism_x("rib_l", fillet([(597.5, 198.5, 0.8), (602.5, 198.5, 0.8), (602.5, 245.0, 0.8), (597.5, 244.0, 0.8)], nc), 1.6 * MM, xc=-15.0 * MM)
    for o in (rr, rl):
        bl.bevel(o, 0.0005, 1, angle=35)
        out.append(o)
    # the bolt catch's boss (left), behind the well
    boss = prism_x("bc_boss", fillet([(632, SEAM + 0.5, 0), (643, SEAM + 0.5, 0), (643, 214, 2), (632, 214, 0)], 2), 3.0 * MM, xc=-13.0 * MM)
    bl.bevel(boss, 0.0007, 1)
    out.append(boss)
    # the trigger guard: a bar from its front ear (on its pin in the well's rear) round
    # under the trigger and up into the lower ahead of the grip
    g = strip("guard", [(628.6, 229.0), (628.6, 252.5), (632, 257.4), (640, 258.9), (667, 258.9), (673.5, 256.6), (678.5, 251),
                        (681, 242), (681.2, 229.0)], 11.5 * MM, 3.6 * MM, nc=2 if hi else 1)
    out.append(g)
    out.append(cylx("guard_pin", 1.4 * MM, 30 * MM, L(628.8, 232.5), 10 if hi else 6))
    # the trigger: a curved blade out of the slot, its front face where the finger rests
    tr = strip("trigger", [(654, 220), (656.5, 230), (660, 239), (662.5, 245.5), (663.6, 250), (663.2, 252.5)], 7.0 * MM, 5.6 * MM,
               nc=2 if hi else 1, tw=lambda f: 1.0 - 0.25 * f)
    out.append(tr)
    # pins: front pivot and rear takedown (heads on the left), trigger and hammer pins;
    # flush ends on the right
    for (px, py, r, hl) in ((553.5, 190.5, 3.2, 0.8), (729, 194.5, 3.2, 0.8), (652, 214.5, 2.1, 0.3), (676, 213.5, 2.1, 0.3)):
        out.append(dome("pin_l", px, py, -(14.5 if px < 600 else 12.5) * MM, r * MM, hl * MM, 16 if hi else 8, -1))
        out.append(dome("pin_r", px, py, (14.5 if px < 600 else 12.5) * MM, r * MM * 0.85, 0.25 * MM, 16 if hi else 8, 1))
    # the mag catch's arm end on the left (in line with the button), in its slot
    out.append(dome("catch_end", 607, 214, -14.5 * MM, 2.4 * MM, 0.5 * MM, 12 if hi else 6, -1))
    return out


def grip_F(py):
    return interp([(222, 686), (230, 685.5), (258, 686.5), (264, 689.5), (282, 699.5), (300, 710.5), (318, 720.5), (326, 723)], py)


def grip_R(py):
    return interp([(222, 718), (230, 718.5), (258, 723.5), (276, 733.5), (300, 751), (312, 760), (318, 763), (324, 762.5)], py)


def grip_ring(py, n, scale=1.0):
    f, r = Y(grip_F(py)), Y(grip_R(py))
    yc, d = (f + r) / 2, (f - r) / 2 * scale       # (f > r: the front is +Y)
    pts = []
    p = 2.4
    for k in range(n):
        a = 2 * math.pi * k / n
        cu, sv = math.cos(a), math.sin(a)
        u = math.copysign(abs(cu) ** (2 / p), cu)         # +1 front, -1 rear
        v = math.copysign(abs(sv) ** (2 / p), sv)
        hw = (22.0 + (32.0 - 22.0) * (1 - u) / 2) / 2 * MM * scale
        pts.append((v * hw, yc + u * d, Z(py)))
    return pts


def grip(hi):
    n = 128 if hi else 24
    # its tenon up inside the lower (hidden), the flat top face just under the lower's
    # floor (a clean parting line), then the grip proper
    rings = [grip_ring(222.0, n, 0.72), grip_ring(229.0, n, 0.72), grip_ring(229.8, n, 0.965)]
    rows = frange(230.6, 321, 0.4 if hi else 9.0)
    rings += [grip_ring(py, n) for py in rows]
    for py, s in ((323.5, 0.95), (325.5, 0.84), (326.8, 0.6)):
        rings.append(grip_ring(py, n, s))
    g = loft("grip", rings)
    if hi:      # diamond checkering on both sides
        me = g.data
        pitch = 2.7
        for vt in me.vertices:
            co = vt.co
            py = Y0 - co.z / K
            if not (241 < py < 316) or abs(co.x) < 8.5 * MM:
                continue
            ymm, zmm = co.y / MM, co.z / MM
            def gv(s):
                f = (s / pitch) % 1.0
                return max(0.0, 1.0 - min(f, 1.0 - f) / 0.17)
            dep = 0.32 * max(gv(0.707 * (ymm + zmm)), gv(0.707 * (ymm - zmm)))
            co.x -= math.copysign(dep * MM, co.x)
    # the hollow in the base
    hol = bl.cyl("grip_hollow", 1.0, 16 * MM, loc=(0, (Y(grip_F(318)) + Y(grip_R(318))) / 2 - 1 * MM, Z(326)), verts=16 if hi else 10)
    hol.scale = (6.5 * MM, 13 * MM, 1.0)
    bl._active(hol)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    cutall(g, [hol])
    return [g]


STOCK_BOT = [(742, 219), (767, 222.5), (806, 234.5), (857, 252), (892, 264), (927, 276), (978, 292)]


def stock_sec(px, nc, grow=0.0):
    t = (px - 742.0) / (978.0 - 742.0)
    W = (30.0 + 14.0 * t) * MM + 2 * grow
    top = Z(167.0 + 1.5 * t) + grow
    bot = Z(interp(STOCK_BOT, px)) - grow
    rt = W / 2 - (9.5 + 1.0 * t) * MM
    rb = 0.33 * W
    mid = (top + bot) / 2
    c = [(W / 2, top, rt), (W / 2 + 0.6 * MM, mid, 0.0), (W / 2, bot, rb), (-W / 2, bot, rb), (-W / 2 - 0.6 * MM, mid, 0.0), (-W / 2, top, rt)]
    return fillet(c, nc)


def stock(hi):
    nc = 8 if hi else 3
    xs = [742.0, 744.0] + frange(748, 978, 4 if hi else 23)
    rings = []
    for px in xs:
        s = stock_sec(px, nc)
        if px < 745:            # the front edge rounded over a little where it meets the receiver
            k = 0.965 if px < 743 else 0.99
            cz = sum(p[1] for p in s) / len(s)
            s = [(x * k, cz + (z - cz) * k) for (x, z) in s]
        rings.append(sec_ring(Y(px), s))
    return [loft("stock", rings)]


def butt_plate(hi, bs):
    nc = 8 if hi else 3
    s0 = stock_sec(978, nc, grow=0.3 * MM)
    cz = sum(p[1] for p in s0) / len(s0)
    s1 = [(x * 0.97, cz + (z - cz) * 0.985) for (x, z) in s0]
    bp = loft("butt_plate", [sec_ring(Y(977.0), s0), sec_ring(Y(987.6), s0), sec_ring(Y(989.0), s1)])
    if hi:
        cs = []
        for k in range(30):          # the grooved face
            pz = 172 + k * 3.9
            cs.append(boxc("bp_groove", (60 * MM, 1.2 * MM, 1.1 * MM), L(989.3, pz)))
        # the trap door's outline
        for (dx, dz, sx, sz) in ((0, 196, 26, 0.9), (0, 254, 26, 0.9), (-13, 225, 0.9, 58), (13, 225, 0.9, 58)):
            cs.append(boxc("door", (sx * MM, 2.4 * MM, sz * K), (dx * MM, Y(989.2), Z(dz))))
        cutall(bp, cs)
    return [bp]


def stock_swivel(hi):
    out = []
    br = prism_x("st_swivel_base", [(922, 271.5), (942, 278.5), (941, 282.5), (921, 276)], 9.0 * MM)
    bl.bevel(br, 0.0008, 1)
    out.append(br)
    out.append(cylx("st_rivet", 1.8 * MM, 11 * MM, L(936, 281.5), 12 if hi else 6))
    loop = fillet([(-7.0, 281.0, 0.0), (7.0, 281.0, 0.0), (7.0, 305.0, 3.0), (-7.0, 305.0, 3.0)], 4 if hi else 2)
    def sw(p):
        x, py = p
        f = (py - 281.0) / 24.0
        return (x * MM, Y(936 + 9 * f), Z(py))
    pts = [sw(p) for p in loop]
    out.append(wire("st_swivel", pts + [pts[0]], 1.6 * MM, 8 if hi else 5))
    # the stock's screw into the receiver extension, under the butt plate's door: hidden
    return out


# ------------------------------------------------------------------ magazine
# The USGI 30-round magazine: 185 mm from the feed lips to the floorplate, straight
# for its top 70 mm (in the well, which holds it 3 deg forward of square to the bore),
# then a gentle arc that turns it a further 15 deg by the floorplate.
MAG_LEAN = math.radians(3.0)
MAG_TOP = (592.0, 251.0)      # the well's mouth on the magazine's axis
MAG_TOPS = -62.0              # mm along the axis: the feed lips' top (just under the bolt)
MAG_S0, MAG_S1 = 9.0, 123.0   # mm: straight to s0, then the arc to the floorplate's bottom at s1
MAG_R = (MAG_S1 - MAG_S0) / math.radians(15.0)


def mag_frame(s):
    """Point and axes (tangent down the magazine, u toward its front) at s mm below the mouth."""
    M = Vector(L(*MAG_TOP))
    def dirs(a):
        d = Vector((0.0, math.sin(a), -math.cos(a)))
        u = Vector((0.0, math.cos(a), math.sin(a)))
        return d, u
    if s <= MAG_S0:
        d, u = dirs(MAG_LEAN)
        return M + d * s * MM, d, u
    d0, u0 = dirs(MAG_LEAN)
    p0 = M + d0 * MAG_S0 * MM
    th = (s - MAG_S0) / MAG_R
    c = p0 + u0 * MAG_R * MM          # the curve's centre lies ahead (toward the front)
    a = MAG_LEAN + th
    d, u = dirs(a)
    return c - u * MAG_R * MM, d, u


def mag_section(n, ribs=True, W=22.6, D=63.5, r=2.6):
    sec = fillet([(D / 2, W / 2, r), (D / 2, -W / 2, r), (-D / 2, -W / 2, r), (-D / 2, W / 2, r)], 3)
    pts = resample(sec, n)
    out = []
    for (u, x) in pts:
        if ribs and abs(x) > W / 2 - 0.4:
            bump = 0.0
            for (c0, c1) in ((-6.0, -2.0), (12.5, 16.5)):
                w = 0.9
                e = min(smoothstep(c0 - w, c0 + w, u), 1 - smoothstep(c1 - w, c1 + w, u))
                bump = max(bump, e)
            x += math.copysign(0.8 * bump, x)
        out.append((u, x))
    return out


def magazine(hi, bs):
    n = 160 if hi else 44
    sec = mag_section(n)
    ss = frange(MAG_TOPS + 3.5, MAG_S0, 3 if hi else 66.5) + frange(MAG_S0 + 5, MAG_S1 - 4.0, 2 if hi else 11.4)
    rings = []
    for s in ss:
        p, d, u = mag_frame(s)
        rings.append([p + u * (uu * MM) + Vector((xx * MM, 0, 0)) for (uu, xx) in sec])
    body = loft("mag_body", rings)
    out = [body]
    # the floorplate: steel, flat, 25.4 x 67 (a 1.5 mm lip round the body)
    fp = fillet([(33.5, 12.7, 2.2), (33.5, -12.7, 2.2), (-33.5, -12.7, 2.5), (-33.5, 12.7, 2.5)], 3)
    rings = []
    for s, k in ((MAG_S1 - 4.6, 0.955), (MAG_S1 - 4.0, 1.0), (MAG_S1 - 0.8, 1.0), (MAG_S1, 0.965)):
        p, d, u = mag_frame(s)
        rings.append([p + u * (uu * k * MM) + Vector((xx * k * MM, 0, 0)) for (uu, xx) in fp])
    floor = loft("floorplate", rings)
    out.append(floor)
    # the feed lips and the top round, inside the well (seen with the magazine out)
    p, d, u = mag_frame(MAG_TOPS + 3.5)
    lips = loft("lips", [[p + u * (uu * MM) + Vector((xx * MM, 0, 0)) - d * (h * MM) for (uu, xx) in fillet([(20, 11.3, 1), (20, -11.3, 1), (-31, -11.3, 1), (-31, 11.3, 1)], 1)]
                         for h in (0.0, 3.5)])
    out.append(lips)
    rd = bl.cyl("round", 4.8 * MM, 50 * MM, verts=12 if hi else 8)
    place(rd, p - d * 6.5 * MM + u * (-4.0 * MM), u, (1, 0, 0))
    out.append(rd)
    return out


# ------------------------------------------------------------------ moving parts
def charging_handle(hi, bs):
    """The A1 charging handle: its T across the back of the upper (35 wide), the small
    latch on its left wing, the shaft forward under the carry handle."""
    out = []
    # the T: lofted across X from a rounded section (Y front-back, Z up)
    rings = []
    xs = [-17.5, -16.8, -14.0, -6.0, 6.0, 14.0, 16.8, 17.5]
    for x in xs:
        e = abs(x) / 17.5
        dy = 9.0 if abs(x) < 6 else 9.0 - 2.0 * (abs(x) - 6) / 11.5          # the wings thinner toward the ends
        hz = 8.0 if abs(x) < 6 else 8.0 - 1.0 * (abs(x) - 6) / 11.5
        sw = 1.5 * e * e                                                     # the wings swept back a little
        if abs(x) > 17.0:
            dy, hz = dy * 0.8, hz * 0.8
        sec = fillet([(0, hz / 2, 2.2), (-dy, hz / 2, 2.2), (-dy, -hz / 2, 2.2), (0, -hz / 2, 2.2)], 3 if hi else 1)
        rings.append([(x * MM, Y(741.5) + (yy - sw) * MM, Z(164) + zz * MM) for (yy, zz) in sec])
    t = loft("ch_T", rings)
    out.append(t)
    if hi:     # finger grooves on the wings' rear faces
        cs = []
        for sd in (-1, 1):
            for k in range(4):
                x = sd * (8.5 + k * 2.4) * MM
                cs.append(boxc("ch_groove", (0.9 * MM, 4 * MM, 10 * MM), (x, Y(741.5) - 9.5 * MM - 0.0012, Z(164))))
        cutall(t, cs)
    # the latch on the left wing
    la = prism_x("ch_latch", fillet([(742.2, 160.5, 1), (752.0, 161.5, 1.5), (752.0, 167.5, 1.5), (742.2, 167.5, 1)], 2), 2.4 * MM, xc=-18.4 * MM)
    out.append(la)
    out.append(cylx("ch_latch_pin", 1.1 * MM, 4.5 * MM, L(744.5, 164, -17.5 * MM), 8))
    # the shaft forward (inside the upper; seen as it comes back)
    sh = prism_y("ch_shaft", fillet([(-4.5 * MM, Z(160.5), 1 * MM), (4.5 * MM, Z(160.5), 1 * MM), (4.5 * MM, Z(167.5), 1 * MM), (-4.5 * MM, Z(167.5), 1 * MM)], 1),
                 Y(741.6), Y(620))
    out.append(sh)
    return out


def carrier(hi, n):
    """The bolt carrier and the bolt head, seen through the port."""
    out = []
    c = lathe("carrier", [(558, 11.5), (559.5, 12.35), (700, 12.35)], n + 8)
    cs = []
    # the gas vents and the forward-assist notches on the right side
    for px in (589, 596):
        cs.append(cylx("vent", 1.6 * MM, 10 * MM, L(px, 172.5, 11.5 * MM), 10 if hi else 6))
    for k in range(9 if hi else 0):
        cs.append(boxc("fa_notch", (4 * MM, 1.0 * MM, 9 * MM), L(612 + k * 2.0, 177, 12.6 * MM), (0, 0, math.radians(-30))))
    # the ejection cut (the carrier's flat on the right, low)
    cs.append(boxc("flat", (6 * MM, (610 - 562) * K, 10 * MM), L(586, 183.5, 13.5 * MM)))
    cutall(c, cs)
    out.append(c)
    b = lathe("bolt", [(540, 7.0), (541, 7.5), (559, 7.5)], n)
    out.append(b)
    ex = boxc("extractor", (2.4 * MM, (560 - 545) * K, 3.6 * MM), L(552.5, 177, 7.6 * MM))
    out.append(ex)
    return out


def dust_cover(hi, bs):
    out = []
    pts = fillet([(563.5, 167.6, 2.0), (633.0, 167.6, 2.0), (633.0, 186.4, 0.8), (563.5, 186.4, 0.8)], 3 if hi else 1)
    plate = prism_x("dc_plate", pts, 1.0 * MM, xc=15.35 * MM)
    bl.bevel(plate, 0.0003, 1, angle=40)
    out.append(plate)
    # the stamped stiffening lip along its top, the latch pip toward the rear
    out.append(prism_x("dc_lip", [(566, 168.2), (630.5, 168.2), (630.5, 170.0), (566, 170.0)], 0.8 * MM, xc=16.1 * MM))
    pip = cylx("dc_pip", 2.0 * MM, 1.2 * MM, L(622, 175, 16.2 * MM), 12 if hi else 6)
    out.append(pip)
    for (a, b) in ((564, 571), (626, 633)):          # the hinge knuckles round the rod
        k = cyly("dc_knuckle", 1.9 * MM, (b - a) * K, L((a + b) / 2, 185.6, 15.8 * MM), 10 if hi else 6)
        out.append(k)
    return out


MR = (624.0, 212.0)      # the magazine release button: behind the well's rib, over the guard's front


def mag_release(hi, bs):
    b = cylx("mr_button", 5.0 * MM, 3.2 * MM, L(MR[0], MR[1], 16.1 * MM), 24 if hi else 10)
    bl.bevel(b, 0.0007, bs, angle=40)
    if hi:
        cs = []
        for k in range(-3, 4):
            cs.append(boxc("mr_groove", (1.0 * MM, 0.8 * MM, 12 * MM), (17.7 * MM, Y(MR[0]) + k * 1.5 * MM, Z(MR[1]))))
        cutall(b, cs)
    return [b]


def bolt_catch(hi, bs):
    out = []
    up = prism_x("bc_paddle", fillet([(628, 185.5, 2.5), (641, 185.5, 2.5), (642.5, 191, 2), (641, 199, 2), (637.5, 204, 1), (631, 204, 1), (628, 198, 2)], 2 if hi else 1),
                 1.8 * MM, xc=-15.7 * MM)
    bl.bevel(up, 0.0004, 1, angle=40)
    lo = prism_x("bc_tab", fillet([(631.5, 204, 0), (640, 204, 0), (640.5, 214.5, 1.5), (631, 214.5, 1.5)], 2 if hi else 1), 2.4 * MM, xc=-15.4 * MM)
    bl.bevel(lo, 0.0004, 1, angle=40)
    out += [up, lo]
    if hi:
        cs = []
        for k in range(4):
            cs.append(boxc("bc_ser", (2 * MM, (642 - 630) * K, 0.6 * MM), L(636, 207 + k * 2.2, -16.6 * MM)))
        for k in range(4):
            cs.append(boxc("bc_ser2", (2 * MM, 0.6 * MM, (200 - 187) * K), L(630.5 + k * 3.0, 193, -16.6 * MM)))
        cutall(out[0], cs[4:])
        cutall(out[1], cs[:4])
    out.append(cylx("bc_pin", 1.3 * MM, 3.0 * MM, L(636, 205, -15.6 * MM), 8))
    return out


def selector(hi, bs):
    out = []
    hub = cylx("sel_hub", 5.4 * MM, 2.6 * MM, L(684, 212, -13.9 * MM), 24 if hi else 10)
    bl.bevel(hub, 0.0005, bs, angle=40)
    out.append(hub)
    lev = prism_x("sel_lever", fillet([(684, 208.6, 0), (668.5, 209.6, 2.0), (668.5, 214.4, 2.0), (684, 215.4, 0)], 2 if hi else 1), 2.2 * MM, xc=-16.2 * MM)
    bl.bevel(lev, 0.0005, 1, angle=40)
    out.append(lev)
    out.append(cylx("sel_cap", 3.2 * MM, 1.2 * MM, L(684, 212, -16.6 * MM), 16 if hi else 8))
    return out


# ------------------------------------------------------------------ build
def build(hi):
    n = 32 if hi else 16
    bs = 3 if hi else 1
    metal = []
    metal += flash_hider(hi, n)
    metal += barrel(hi, n)
    metal += front_sight(hi, n, bs)
    metal += hg_cap(hi, n)
    metal += slip_ring(hi, n)
    metal += spring_and_nut(hi, n)
    metal += upper(hi, n, bs)
    metal += lower(hi, n, bs)
    metal += butt_plate(hi, bs)
    metal += stock_swivel(hi)
    furn = handguard(hi) + grip(hi) + stock(hi)
    parts = {
        "m16_body": bl.join(metal, "m16_body"),
        "m16_furn": bl.join(furn, "m16_furn"),
        "m16_mag": bl.join(magazine(hi, bs), "m16_mag"),
        "m16_bolt": bl.join(carrier(hi, n), "m16_bolt"),
        "m16_charge": bl.join(charging_handle(hi, bs), "m16_charge"),
        "m16_dust": bl.join(dust_cover(hi, bs), "m16_dust"),
        "m16_magrel": bl.join(mag_release(hi, bs), "m16_magrel"),
        "m16_catch": bl.join(bolt_catch(hi, bs), "m16_catch"),
        "m16_sel": bl.join(selector(hi, bs), "m16_sel"),
    }
    bl.set_origin(parts["m16_mag"], L(*MAG_TOP))
    bl.set_origin(parts["m16_bolt"], L(600, BORE))
    bl.set_origin(parts["m16_charge"], L(744, 165))
    bl.set_origin(parts["m16_dust"], L(598, 185.6, 15.8 * MM))
    bl.set_origin(parts["m16_magrel"], L(MR[0], MR[1], 14.5 * MM))
    bl.set_origin(parts["m16_catch"], L(636, 205, -14.8 * MM))
    bl.set_origin(parts["m16_sel"], L(684, 212, -12.5 * MM))
    return parts


# ------------------------------------------------------------------ finishes
def sharp_edges(g, radius=0.0009):
    """Only the real edges and corners, 0..1: where the bevel node's rounded normal
    turns away from the face's own (the mesh's pointiness smears across big flat
    faces of a low-poly part, which mottles them)."""
    bev = g.node("ShaderNodeBevel", Radius=radius)
    bev.samples = 8
    geo = g.nt.nodes.new("ShaderNodeNewGeometry")
    dp = g.nt.nodes.new("ShaderNodeVectorMath")
    dp.operation = "DOT_PRODUCT"
    g.nt.links.new(bev.outputs["Normal"], dp.inputs[0])
    g.nt.links.new(geo.outputs["Normal"], dp.inputs[1])
    return g.ramp(dp.outputs["Value"], (1, 1, 1), (0, 0, 0), 0.88, 0.97)


def anodized(o, name, col=(0.05, 0.05, 0.054), wear=(0.24, 0.24, 0.25)):
    """Hard-anodised aluminium / phosphated steel: an even matte grey-black with only
    a fine, faint grain (~5 %), worn lighter only on the sharp edges and corners."""
    g = mats._G(o, name)
    c = g.mix(col, tuple(x * 0.95 for x in col), g.noise(260.0, 4, 0.55))
    c = g.mix(c, tuple(x * 1.04 for x in col), g.ramp(g.noise(9.0, 2, 0.4), (0, 0, 0), (1, 1, 1), 0.4, 0.75))
    w = g.math("MULTIPLY", g.ramp(g.noise(160.0, 3, 0.6), (0, 0, 0), (1, 1, 1), 0.35, 0.65), sharp_edges(g))
    c = g.mix(c, wear, g.math("MULTIPLY", w, 0.75))
    return g.out(c, 0.45, 0.6)


def nylon(o, name, col=(0.042, 0.042, 0.045)):
    """Black glass-filled nylon: a fine grain, scuffed lighter on worn edges."""
    g = mats._G(o, name)
    c = g.mix(col, tuple(x * 0.85 for x in col), g.noise(120.0, 5, 0.65))
    c = g.mix(c, tuple(x * 1.08 for x in col), g.ramp(g.noise(6.0, 2, 0.4), (0, 0, 0), (1, 1, 1), 0.4, 0.75))
    c = g.mix(c, tuple(x * 2.0 for x in col), g.math("MULTIPLY", g.edges(0.53, 0.62), 0.5))
    return g.out(c, 0.75, 0.0)


FINISH = {"m16_body": anodized, "m16_furn": nylon,
          "m16_mag": lambda o, n: anodized(o, n, (0.17, 0.172, 0.16), (0.42, 0.42, 0.4)),
          "m16_bolt": lambda o, n: anodized(o, n, (0.07, 0.068, 0.065), (0.3, 0.3, 0.3)),
          "m16_charge": anodized, "m16_dust": anodized, "m16_magrel": anodized, "m16_catch": anodized, "m16_sel": anodized}
FIXED = ("m16_body", "m16_furn")


def run(name, sizes, ao=0.55):
    """As kit.run, with a tight cage (pins and serrations sit close) and occlusion
    between the fixed parts (the handguard shades the barrel)."""
    bl.reset()
    hi = build(True)
    for nme, o in hi.items():
        o.name = nme + "_hi"
    lo = build(False)
    for nme, o in lo.items():
        o.name = nme
        o.data.name = nme
    for o in list(hi.values()) + list(lo.values()):
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, 35)
    tmp = os.environ.get("BL_TMP", "/tmp/%s_build" % name)
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (nme, tris(lo[nme]), tris(hi[nme])) for nme in lo),
          "total", sum(tris(o) for o in lo.values()), flush=True)
    for nme, o in lo.items():
        FINISH[nme](o, nme)
        size = sizes.get(nme, 256)
        bl.unwrap(o, 0.004)
        sees = set(FIXED) if nme in FIXED else {nme}
        for x in list(hi.values()) + list(lo.values()):
            x.hide_render = not (x.name in sees)
        aoi = bl.bake(o, "AO", size, samples=32)
        for x in list(hi.values()) + list(lo.values()):
            x.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[nme], cage=0.003, samples=8)
        col = bl.bake(o, "DIFFUSE", size, samples=8)
        a = np.array(aoi.pixels[:]).reshape(size, size, 4)
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= (1.0 - ao) + ao * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, nme + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
        print("baked", nme, flush=True)
    for h in hi.values():
        bl._drop(h)
    bl.export(list(lo.values()), name)
    return lo


def sections(path, objs, cuts):
    """Cross-sections of the meshes drawn to scale, 4 px per mm on a 10 mm grid, one
    panel per cut (px, label[, centre py]): the plane Y = Y(px), seen from the muzzle
    (+X to the right); a label starting "h " is a horizontal cut at Z(px) seen from
    above (the muzzle up the page), centred on photo x = centre."""
    from PIL import Image, ImageDraw
    S, R = 4.0, 260
    im = Image.new("RGB", (R * len(cuts), R + 16), (20, 20, 24))
    d = ImageDraw.Draw(im)
    cols = [(230, 230, 230), (230, 160, 90), (120, 200, 255), (255, 120, 120), (150, 255, 150), (255, 255, 120), (255, 150, 255), (150, 255, 255), (200, 200, 120)]
    for i, cut in enumerate(cuts):
        px, lab = cut[0], cut[1]
        horiz = lab.startswith("h ")
        segs = []
        for oi, o in enumerate(objs):
            mw = o.matrix_world
            V = [mw @ v.co for v in o.data.vertices]
            for poly in o.data.polygons:
                pts = [V[k] for k in poly.vertices]
                hits = []
                for a, b in zip(pts, pts[1:] + pts[:1]):
                    da = (a.z - Z(px)) if horiz else (a.y - Y(px))
                    db = (b.z - Z(px)) if horiz else (b.y - Y(px))
                    if (da < 0) != (db < 0):
                        t = da / (da - db)
                        q = a.lerp(b, t)
                        hits.append((q.x, q.y) if horiz else (q.x, q.z))
                if len(hits) >= 2:
                    segs.append((oi, hits[0], hits[1]))
        if not segs:
            continue
        vs = [p[1] for _, a, b in segs for p in (a, b)]
        xs = [p[0] for _, a, b in segs for p in (a, b)]
        if len(cut) > 2:
            vc = Y(cut[2]) if horiz else Z(cut[2])
        else:
            vc = (max(vs) + min(vs)) / 2
        ox = i * R + R / 2
        oz = R / 2 + 8
        for g in range(-12, 13):
            xg = ox + g * 10 * S
            if abs(xg - ox) < R / 2:
                d.line([(xg, 16), (xg, R + 16)], fill=(60, 60, 70) if g else (100, 100, 120))
            zg = oz + g * 10 * S
            if 16 < zg < R + 16:
                d.line([(i * R, zg), (i * R + R - 2, zg)], fill=(60, 60, 70) if g else (100, 100, 120))
        for oi, a, b in segs:
            d.line([(ox + a[0] / MM * S, oz - (a[1] - vc) / MM * S), (ox + b[0] / MM * S, oz - (b[1] - vc) / MM * S)], fill=cols[oi % len(cols)], width=1)
        d.text((i * R + 4, 2), "%s %d w%.1f %s%.1f" % (lab, px, (max(xs) - min(xs)) / MM, "l" if horiz else "h", (max(vs) - min(vs)) / MM), fill=(255, 255, 0))
    im.save(path)


def views(out_dir, objs):
    """Quick orthographic checks (workbench): right side, top, front, rear, three-quarter,
    and sections (the camera's near plane cutting the gun across at a photo x)."""
    os.makedirs(out_dir, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0.55, 0.55, 0.58)
    sc.display.shading.show_cavity = True
    sc.display.shading.show_backface_culling = False
    cam = bpy.data.objects.new("vcam", bpy.data.cameras.new("vcam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cy, cz = 0.118, -0.03
    jobs = [("side", (1.0, cy, cz), (math.pi / 2, 0, math.pi / 2), 1.02, (1600, 560), 0.1),
            ("top", (0.0, cy, 1.0), (0, 0, math.pi / 2), 1.02, (1600, 300), 0.1),
            ("front", (0.0, 1.5, cz), (math.pi / 2, 0, math.pi), 0.36, (600, 600), 0.1),
            ("rear", (0.0, -1.5, cz), (math.pi / 2, 0, 0), 0.36, (600, 600), 0.1),
            ("q", (0.8, -0.55, 0.45), None, 1.0, (1600, 900), 0.1),
            ("rcv_side", (1.0, Y(640), Z(200)), (math.pi / 2, 0, math.pi / 2), 0.32, (1200, 800), 0.1),
            ("rcv_left", (-1.0, Y(640), Z(200)), (math.pi / 2, 0, -math.pi / 2), 0.32, (1200, 800), 0.1),
            ("rcv_top", (0.0, Y(640), 1.0), (0, 0, math.pi / 2), 0.32, (1200, 500), 0.1)]
    for nm, loc, rot, scale, res, clip in jobs:
        sc.render.resolution_x, sc.render.resolution_y = res
        cam.location = loc
        if rot:
            cam.rotation_euler = rot
        else:
            d = (Vector((0, cy, cz)) - Vector(loc)).normalized()
            cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        cam.data.ortho_scale = scale
        cam.data.clip_start = clip
        cam.data.clip_end = 10.0
        if nm.startswith("sec_"):
            px = int(nm[4:])
            zc = Z(200) if px > 520 else ZB
            if px > 740:
                zc = Z(230)
            cam.location = (0.0, 1.0, zc)
        sc.render.filepath = os.path.join(out_dir, nm + ".png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    if bl.arg("--count") or bl.arg("--views"):
        bl.reset()
        for hi in (True, False):
            parts = build(hi)
            print("hi" if hi else "lo", {nme: sum(len(p.vertices) - 2 for p in o.data.polygons) for nme, o in parts.items()},
                  "total", sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in parts.values()), flush=True)
            if hi:
                for o in parts.values():
                    if bl.arg("--views"):
                        o.hide_render = True
                    o.name += "_hi"
        if bl.arg("--views"):
            out = bl.arg("--views")
            lo = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.endswith("_hi")]
            for nm, cuts in (("sec_front", [(45, "flash hider"), (100, "barrel"), (205, "front sight"), (225, "fsb base"), (237, "hg cap"), (260, "handguard"), (330, "handguard"), (420, "handguard")]),
                             ("sec_mid", [(495, "handguard"), (512, "slip ring"), (528, "spring"), (580, "receiver", 165), (600, "port", 175), (640, "rcv/guard", 195), (680, "rear sight", 160), (705, "fa / grip", 190)]),
                             ("sec_rear", [(735, "ch handle", 160), (745, "charging", 165), (760, "stock", 195), (850, "stock", 210), (950, "stock", 230), (983, "butt plate", 230), (250, "h grip top", 715), (280, "h grip", 720), (305, "h grip low", 735), (300, "h mag", 600)])):
                sections(os.path.join(out, nm + ".png"), lo, cuts)
            hi_objs = [o for o in bpy.data.objects if o.name.endswith("_hi")]
            views(out, [])
        if bl.arg("--blend"):
            bpy.ops.wm.save_as_mainfile(filepath=bl.arg("--blend"))
    else:
        run("m16", {"m16_body": 2048, "m16_furn": 1024, "m16_mag": 512, "m16_bolt": 256, "m16_charge": 256,
                    "m16_dust": 128, "m16_magrel": 128, "m16_catch": 128, "m16_sel": 128})
