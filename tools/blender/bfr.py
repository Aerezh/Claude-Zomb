"""
THE FINEST: a Magnum Research BFR ("Biggest Finest Revolver", Big Frame Revolver;
Magnum Research, Pillager, Minnesota), the LONG-CYLINDER frame with a 7.5" barrel, five
shots: a stainless single action on Ruger Blackhawk lines (transfer-bar lockwork), the
cylinder FIXED in the frame on its base pin, loaded and unloaded one chamber at a time
through the LOADING GATE in the right side of the recoil shield, each case punched out
by the EJECTOR ROD that slides back in its housing under the barrel's right side.
(The game calls it a .600 Nitro; the chambers here are sized like the real gun's
.45-70 / .500 S&W five-shot long cylinder.)

References (looked at, nothing shipped from them; the only texture source is the
procedural finish below):
  - the side photo ref/bfr.png (700 px, its left side, mirrored: muzzle left = the right
    side): the outlines of the grip, the hammer, the trigger and the guard, and the frame's
    rear contour, at 0.59 mm/px, as the old model;
  - Wikimedia Commons File:BFR_45-70_1.jpg (Arthurrh, GFDL / CC BY-SA 3.0; a long-cylinder
    .45-70, left side): the frame window, top strap and front wall, the barrel / cylinder /
    frame proportions, the ejector housing with its rod knob and the base pin head under
    the barrel, the front sight ramp, the bolt-stop notches; File:50_Alaskan_revolver.jpg;
  - video frames (i.ytimg.com): IwfPaKuweZI (POV: from above and behind with the gate open,
    the round recoil shield wider than the top strap, the wide checkered hammer spur, the
    black adjustable rear sight; left side), EDhtVmBo2NY (muzzle end: the ejector housing
    low on the right of the barrel), SsHyfCiSNMI (front three-quarter from the right: the
    frame's front wall, the cylinder face, the housing), wihW359_CoY (rod knob, housing and
    base pin from the right), 1yPz-j3WhA8, d92Vu1oqF3A, WN2yUrJgxKI, ANz2S-OE2Kw,
    JN1-uXu684U and bVu6Ye74At4 (right sides: the gate's rounded outline in the shield),
    l8XvEQIHDpA, v3epHhJwYI8, o5GnMUXu8Gs, sXQ7eepkoDQ;
  - spec sheets (Magnum Research, dealers): long cylinder 7.5" barrel, 15.0" overall,
    6" tall, 1.75" wide, 5 shots, about 4.5 lb.

Real dimensions modelled (mm; Godot axes: x right, y up, z back, origin as before: z = 0
just behind the cylinder, the bore 26 above the origin):
  overall 384 (15.1"; muzzle z -271.8 to the butt at +112), height 150, width 44.5 (the
  cylinder; the recoil shield 44.8);
  barrel 190.5 (7.5") from the cylinder face, 21.5 OD bull barrel, a 23.5 shoulder at the
  frame, 11.6 bore, recessed crown; front sight a black ramp 3.6 wide on a 6.4 base, its
  top 46.3 above the origin;
  cylinder 44.5 dia x 74 long (z -81 to -7), unfluted, its axis 13.5 below the bore; five
  13.0 chambers on a 27 circle (walls 2.25 outside, 2.9 between), 11.8 throats at the
  front; bolt-stop notches between the chambers with lead grooves; front and rear chamfers;
  frame: 38 wide at the window (the cylinder stands 3.25 proud each side), flat sides; the
  top strap 7.2 thick and FLAT on top, 33 across its flat, its shoulders into the sides a
  crisp r 2.5 (the l8XvEQIHDpA close-up and the IwfPaKuweZI POV frames); the front face
  rolling into the sides at r 3.5 and under at r 8 (Commons BFR_45-70_1.jpg, its soft
  highlight down the front edge), the frame's bottom edges rolled at r 3; front wall 17.2
  long, the round recoil shield 44.8 across, the grip frame plate 29 wide, 25 behind the
  shield; window z -81.3 to -6.8;
  loading gate in the shield's right side over the chamber at 3 o'clock, 22 tall;
  ejector housing 8.5 OD, 114 long, axis at the gate chamber (13.5 right, 13.5 under the
  bore), its slot 70 long, the crescent rod knob 11 across;
  base pin head 9.4 across, standing 17 proud of the frame front under the barrel (measured
  on the Commons photo at 0.168 mm/px), ringed with five grooves, relieved on top where it
  hugs the barrel; NO crossbolt latch (the real gun has none): the pin is held by a set
  screw (3.2 head) in the frame front just under it;
  rear sight (black, adjustable) 13.5 wide x 6.5 tall with a 3.2 square notch;
  hammer: 8.6 thick in the frame, its spur 15 wide, checkered; trigger 6.8 wide;
  guard band 8 wide x 3 thick;
  one-piece black rubber grip (as the bVu6Ye74At4 and l8XvEQIHDpA guns): 29 wide at the top
  where it meets the frame, a palm swell of 36 about 40% down, 33.6 lower down and 34.4 at
  the flared, rounded butt; egg-shaped in section (the front 0.72 the width of the back);
  a stippled panel on each side inset 0.35 behind a smooth border 4 wide, a flush round
  medallion 14 across (a ring groove and a generic engraved star, no maker's logo); the
  grip frame's stainless front strap showing as a 3.5 band down the grip's front edge from
  behind the guard to the toe;
  the roll mark: one line of 2.6 capitals on the barrel's left, about 96 long ending 11
  ahead of the frame (where the real maker's line is), a generic fictional legend, in the
  normal map only.

    python3 tools/blender/bfr.py [--shapes out_dir]
-> assets/models/bfr.glb (Y up, the muzzle toward -Z after export):
   bfr_body     frame, barrel, front and rear sights, ejector housing, base pin and its set
                screw, guard, the grip frame's front strap, the pins and the grip frame
                screws (fixed). Origin = the model origin.
   bfr_grip     the black rubber grip (fixed; its own finish in the game). Origin = model origin.
   bfr_cyl      THE CYLINDER: origin on its axis at its middle (0, 12.5, -44); turns about
                the axis (Godot Z): 72 deg a shot. Fixed in the frame (no crane).
   bfr_gate     THE LOADING GATE: origin at its hinge, the bottom-front of the gate
                (18.6, 1.5, -6.0); turns about Z (Godot), open = about -1.75 rad (swings out
                to the right and a little down).
   bfr_ejector  THE EJECTOR ROD and its crescent knob: origin at the knob's centre on the
                housing axis (13.5, 12.5, -202.5); slides back along +Z up to 70 mm (the rod's
                tip then reaches 22 mm short of the cylinder's back face, pushing a case out
                through the open gate).
   bfr_hammer   THE HAMMER: origin at its pivot pin (10.0, -13.3, -- px 517,184); turns about X,
                +0.85 rad = cocked back (the photo, and the mesh, show it down).
   bfr_trigger  THE TRIGGER: origin at its pin (-10.6 z, -22.7 y); turns about X, a few
                degrees back when the hammer falls.
   bfr_round    one cartridge (brass case, lead nose): origin at the centre of its rim's back
                face, the bullet toward -Z; the game seats five in the cylinder.
Colour: procedural (brushed stainless, black sights and rubber, brass) as vertex colours,
baked with ambient occlusion; the detailed copy's checkering, knurling, the grip's stippled
panels and medallion, the roll mark and the bevels baked into the normal maps.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import photo
from mathutils import Matrix, Vector
from scipy import ndimage

bpy = bl.bpy
HERE = os.path.dirname(os.path.abspath(__file__))
MM = 0.001
K = 0.59                                   # mm per photo px
PX0, PY0 = 500.0, 161.6                    # the model origin in the (mirrored) photo
ph = photo.Photo(os.path.join(HERE, "ref", "bfr.png"), K * MM, PX0, PY0, mirror=True)

BORE_Y = 26.0
CYL_Y = 12.5                               # the cylinder's axis
CYL_R = 22.25
CH_R = 13.5                                # the chamber circle's radius
CYL_Z0, CYL_Z1 = -81.0, -7.0               # front and back faces
CYL_ZC = (CYL_Z0 + CYL_Z1) / 2
SHIELD_Z = -6.8                            # the recoil shield's face
WALL_Z = -81.3                             # the frame front wall's back face
FRONT_Z = -98.5                            # the frame's front face
MUZZLE_Z = WALL_Z - 190.5
BAR_R = 10.75
HALF = 19.0                                # the frame's half width at the window
GATE_CH = (CH_R, CYL_Y)                    # the chamber behind the gate (3 o'clock)
EJ_X, EJ_Y = CH_R, CYL_Y                   # the ejector housing's axis
EJ_Z0, EJ_Z1 = FRONT_Z, -212.5             # housing back (in the frame) and front
KNOB_Z = -202.5
BP_Z = FRONT_Z - 17.0                      # the base pin head's front end
BP_SCREW_Y = CYL_Y - 7.2                   # the base pin's set screw, in the frame front under it
STROKE = 70.0
HAM_PIV = (10.0, -13.3)                    # (z, y): photo px (517, 184)
TRIG_PIV = (-10.6, -22.7)                  # photo px (482, 200)
GATE_PIV = (18.6, 1.5, -6.0)               # (x, y, z)

STAINLESS = (0.52, 0.52, 0.53)
DARKSTEEL = (0.30, 0.30, 0.31)
BLACK = (0.035, 0.035, 0.038)
RUBBER = (0.045, 0.045, 0.048)
BRASS = (0.62, 0.42, 0.16)
LEAD = (0.33, 0.33, 0.35)
BORECOL = (0.06, 0.06, 0.065)


# ------------------------------------------------------------------ coordinates
def V(x, y, z):
    """Godot mm (x right, y up, z back) -> Blender metres (x, -z, y)."""
    return Vector((x * MM, -z * MM, y * MM))


def P(px, py):
    """mirrored photo px -> Godot (z, y) mm"""
    return ((px - PX0) * K, (PY0 - py) * K)


# ------------------------------------------------------------------ mesh helpers
def _obj(name, bm):
    me = bpy.data.meshes.new(name)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def _area(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))


def loft(name, secs, cap0=True, cap1=True):
    """Rings of points: secs = [(z, [(x, y), ...]), ...], every ring the same count, all
    turning the same way."""
    bm = bmesh.new()
    rings = []
    for z, pts in secs:
        rings.append([bm.verts.new(V(x, y, z)) for x, y in pts])
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap0:
        bm.faces.new(rings[0])
    if cap1:
        bm.faces.new(list(reversed(rings[-1])))
    return _obj(name, bm)


def loft_y(name, secs):
    """Rings stacked up Y: secs = [(y, [(x, z), ...]), ...] (the grip)."""
    bm = bmesh.new()
    rings = [[bm.verts.new(V(x, y, z)) for x, z in pts] for y, pts in secs]
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj(name, bm)


def lathe(name, prof, cx=0.0, cy=0.0, seg=24, phase=0.0):
    """Turned round the axis parallel to Z through (cx, cy): prof = [(z, r), ...] along
    the part (r = 0 at an end closes it to a point)."""
    bm = bmesh.new()
    rings = []
    for z, r in prof:
        if r <= 1e-6:
            rings.append([bm.verts.new(V(cx, cy, z))])
        else:
            rings.append([bm.verts.new(V(cx + math.cos(phase + math.tau * i / seg) * r,
                                         cy + math.sin(phase + math.tau * i / seg) * r, z)) for i in range(seg)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        if len(a) == 1:
            for i in range(seg):
                bm.faces.new((a[0], b[(i + 1) % seg], b[i]))
        elif len(b) == 1:
            for i in range(seg):
                bm.faces.new((a[i], a[(i + 1) % seg], b[0]))
        else:
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((a[i], a[j], b[j], b[i]))
    if len(rings[0]) > 1:
        bm.faces.new(list(reversed(rings[0])))
    if len(rings[-1]) > 1:
        bm.faces.new(rings[-1])
    return _obj(name, bm)


def prism(name, pts, a0, a1, axis):
    """axis 'x': a side outline [(z, y)] from x = a0 to a1; 'z': a section [(x, y)] from
    z = a0 to a1; 'y': a plan [(x, z)] from y = a0 to a1."""
    def v3(p, a):
        return {"x": V(a, p[1], p[0]), "z": V(p[0], p[1], a), "y": V(p[0], a, p[1])}[axis]
    bm = bmesh.new()
    A = [bm.verts.new(v3(p, a0)) for p in pts]
    B = [bm.verts.new(v3(p, a1)) for p in pts]
    bm.faces.new(A)
    bm.faces.new(list(reversed(B)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((A[i], A[j], B[j], B[i]))
    return _obj(name, bm)


def gcyl(name, r, a, b, verts=16):
    """A cylinder between two Godot points."""
    a, b = V(*a), V(*b)
    o = bl.cyl(name, r * MM, (b - a).length, loc=(a + b) / 2, verts=verts)
    o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    bl._active(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return o


def gbox(name, x0, x1, y0, y1, z0, z1):
    return prism(name, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1, "x")


def rounded(cx, cy, hw, hh, r, n=4):
    out = []
    for qx, qy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + qx * (hw - r), cy + qy * (hh - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            out.append((ox + math.cos(a) * r, oy + math.sin(a) * r))
    return out


def circle(cx, cy, r, n=24, a0=0.0):
    return [(cx + math.cos(a0 + math.tau * i / n) * r, cy + math.sin(a0 + math.tau * i / n) * r) for i in range(n)]


def fillet(pts, r, n=3):
    """Round every corner of a polygon by about r (chamfer cuts, n steps)."""
    out = []
    m = len(pts)
    for i in range(m):
        p0, p1, p2 = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % m])
        a, b = (p0 - p1), (p2 - p1)
        la, lb = a.length, b.length
        if la < 1e-6 or lb < 1e-6:
            continue
        d = min(r, la * 0.45, lb * 0.45)
        A = p1 + a / la * d
        B = p1 + b / lb * d
        for k in range(n + 1):
            t = k / n
            q = (A * (1 - t) + p1 * t) * (1 - t) + (p1 * (1 - t) + B * t) * t     # quadratic bezier
            out.append((q.x, q.y))
    return out


def inter(o, other):
    bpy.context.view_layer.update()
    m = o.modifiers.new("and", "BOOLEAN")
    m.object = other
    m.operation = "INTERSECT"
    m.solver = "EXACT"
    bl.apply(o, m)
    bl._drop(other)
    return o


def cut(o, *cs):
    for c in cs:
        bl.cut(o, c)
    return o


def add(o, *others):
    for c in others:
        bl.union(o, c)
    return o


def paint(o, fn):
    """Vertex colours (attribute 'col', per face corner: crisp edges between finishes) from
    fn(the face's centre, world) -> (r, g, b), or one constant colour."""
    me = o.data
    a = me.color_attributes.get("col") or me.color_attributes.new("col", "FLOAT_COLOR", "CORNER")
    mw = o.matrix_world
    for f in me.polygons:
        c = fn(mw @ f.center) if callable(fn) else fn
        for li in f.loop_indices:
            a.data[li].color = (*c, 1.0)
    return o


def G(p):
    """Blender world point -> Godot mm (x, y, z)"""
    return (p.x / MM, p.z / MM, -p.y / MM)


def bevel(o, w, seg, angle=30.0):
    return bl.bevel(o, w * MM, seg, angle)


# ------------------------------------------------------------------ the frame
def frame_outline():
    """The frame's side outline (z, y): the long-cylinder front laid out to the real
    dimensions, the rear (shield, under the hammer, the grip frame plate) off the photo."""
    pts = [(FRONT_Z, -8.0), (FRONT_Z, 36.0), (FRONT_Z + 0.7, 39.6), (FRONT_Z + 2.9, 41.9), (FRONT_Z + 6.0, 42.5),
           (5.0, 42.5), (7.6, 41.4), (8.6, 38.5), (3.0, 29.0), (3.0, 7.0)]
    pts += [P(px, py) for px, py in [(515, 165), (521, 170), (530, 176), (529, 190), (524, 204), (518, 216), (514, 226), (510, 216),
                                     (480, 213), (440, 208), (425, 203), (412, 197), (402, 191)]]
    pts += [(-62.0, -15.8), (FRONT_Z + 8.0, -15.8), (FRONT_Z + 4.0, -14.6), (FRONT_Z + 1.0, -11.5)]
    return pts


def frame_section():
    """The frame across (x, y): the flat top strap (33 across its flat, crisp r 2.5 shoulders
    into the flat sides), the sides rolling under at the bottom (r 3), the narrower grip
    frame plate under the cylinder frame."""
    half = [(0.0, 42.5)]
    for k in range(5):                   # the top strap's shoulder (r 2.5)
        t = math.radians(90.0 - 90.0 * k / 4)
        half.append((HALF - 2.5 + 2.5 * math.cos(t), 40.0 + 2.5 * math.sin(t)))
    for k in range(1, 5):                # the bottom of the frame rolling under (r 3)
        t = math.radians(-90.0 * k / 4)
        half.append((HALF - 3.0 + 3.0 * math.cos(t), -13.0 + 3.0 * math.sin(t)))
    half += [(14.5, -16.0), (14.5, -60.0), (0.0, -60.0)]
    return half + [(-x, y) for x, y in reversed(half[1:-1])]


def frame_plan():
    """The frame from above (x, z): its front face rolling into the flat sides at r 3.5,
    the tapers behind the recoil shield."""
    half = [(FRONT_Z - 0.5, HALF - 3.5)]    # (the side outline makes the front face itself)
    for k in range(5):                   # the front face's vertical edges (r 3.5)
        t = math.radians(180.0 - 90.0 * k / 4)
        half.append((FRONT_Z + 3.5 + 3.5 * math.cos(t), HALF - 3.5 + 3.5 * math.sin(t)))
    half += [(FRONT_Z + 9.0, HALF + 0.8), (6.0, HALF + 0.8), (9.0, 17.6), (13.0, 14.6), (20.0, 12.8), (40.0, 12.8)]
    pts = [(x, z) for z, x in half]
    pts = [(0.0, FRONT_Z - 0.5)] + pts + [(0.0, 40.0)]
    out = pts + [(-x, z) for x, z in reversed(pts[1:-1])]
    if _area(out) < 0:
        out.reverse()
    return out


def shield_profile():
    return [(SHIELD_Z, 0.0), (SHIELD_Z, 22.4), (0.0, 22.4), (3.0, 22.0), (6.0, 20.4), (8.6, 17.4), (10.6, 13.0),
            (11.8, 7.5), (12.3, 0.0)]


def gate_region(grow=0.0):
    """The gate's outline in the shield's right side: a D, flat at the bottom (z, y)."""
    g = grow
    pts = [(SHIELD_Z - 0.2 - g, 1.5 - g), (9.6 + g, 1.5 - g)]
    for k in range(9):          # the rounded top, from the back down to the front
        a = math.pi * k / 8
        pts.append((1.4 + math.cos(a) * (8.2 + g), 15.5 + math.sin(a) * (8.0 + g)))
    pts.append((SHIELD_Z - 0.2 - g, 15.5))
    return [p for i, p in enumerate(pts) if i == 0 or (abs(p[0] - pts[i - 1][0]) + abs(p[1] - pts[i - 1][1])) > 1e-4]


def build_frame(hi):
    seg = 64 if hi else 32
    f = prism("frame", frame_outline(), -HALF - 1, HALF + 1, "x")
    inter(f, prism("fsec", frame_section(), -140, 60, "z"))
    inter(f, prism("fplan", frame_plan(), -80, 80, "y"))
    sh = lathe("shield", shield_profile(), 0, CYL_Y, seg=seg)
    add(f, sh)
    # the window, the cylinder's room, the barrel's and the base pin's bores, the rod's hole
    win = prism("win", fillet([(WALL_Z, -10.3), (SHIELD_Z, -10.3), (SHIELD_Z, 35.3), (WALL_Z, 35.3)], 2.0, 2), -40, 40, "x")
    room = lathe("room", [(WALL_Z, 22.7), (SHIELD_Z, 22.7)], 0, CYL_Y, seg=seg)
    cut(f, win, room)
    # the hammer's slot, through the top of the shield and down into the grip frame
    slot = prism("slot", [(-3.4, -24.0), (-3.4, 22.0), (3.5, 31.0), (7.0, 46.0), (40.0, 46.0), (40.0, -24.0)], -4.7, 4.7, "x")
    trig = gbox("trigslot", -3.7, 3.7, -40.0, -18.0, -22.0, -2.0)
    pin_hole = lathe("fp", [(SHIELD_Z - 1, 1.6), (SHIELD_Z + 4, 1.6)], 0, BORE_Y, seg=12)     # the firing pin's bushing
    cut(f, slot, trig, pin_hole)
    # the loading port: the gate's room and the channel a round slides in by
    port = prism("port", gate_region(0.25), 10.6, 40.0, "x")
    chan = lathe("chan", [(SHIELD_Z - 0.5, 8.2), (8.0, 8.2)], GATE_CH[0], GATE_CH[1], seg=24)
    rodhole = lathe("rodhole", [(FRONT_Z - 1.0, 2.7), (WALL_Z + 1.0, 2.7)], EJ_X, EJ_Y, seg=12)
    cut(f, port, chan, rodhole)
    bevel(f, 1.2 if hi else 1.0, 3 if hi else 2, 32)
    parts = [f]
    # the barrel: a bull barrel with a shoulder at the frame and a recessed crown
    bseg = 48 if hi else 24
    bar = lathe("barrel", [(FRONT_Z + 6.0, 0.0), (FRONT_Z + 6.0, BAR_R + 1.0), (FRONT_Z - 2.4, BAR_R + 1.0),
                           (FRONT_Z - 3.4, BAR_R), (MUZZLE_Z + 0.9, BAR_R), (MUZZLE_Z, BAR_R - 0.9),
                           (MUZZLE_Z, 7.6), (MUZZLE_Z + 1.9, 5.8), (MUZZLE_Z + 1.9, 0.0)], 0, BORE_Y, seg=bseg)
    bore = lathe("bore", [(MUZZLE_Z - 1, 5.8), (MUZZLE_Z + 40, 5.8)], 0, BORE_Y, seg=bseg // 2)
    cut(bar, bore)
    if hi:
        roll_mark(bar)
    parts.append(bar)
    # the front sight: a black ramp, its tall end at the muzzle, on a saddle base
    top = BORE_Y + BAR_R
    fsp = [(MUZZLE_Z + 3.2, top - 2.0), (MUZZLE_Z + 3.2, 46.3), (MUZZLE_Z + 9.7, 46.3), (MUZZLE_Z + 36.0, top - 0.2),
           (MUZZLE_Z + 36.0, top - 2.0)]
    blade = prism("fsight", fillet(fsp, 0.8, 2), -1.8, 1.8, "x")
    base = prism("fbase", [(MUZZLE_Z + 2.0, top - 2.5), (MUZZLE_Z + 2.0, top + 1.6), (MUZZLE_Z + 37.5, top + 0.3),
                           (MUZZLE_Z + 37.5, top - 2.5)], -3.2, 3.2, "x")
    parts += [blade, base]
    # the rear sight: a black box on the top strap with its square notch, two screws
    rs = prism("rsight", fillet([(-6.5, 41.5), (-6.5, 46.3), (-3.5, 49.0), (7.5, 49.0), (8.2, 41.5)], 0.7, 2), -6.75, 6.75, "x")
    notch = gbox("notch", -1.6, 1.6, 46.4, 52.0, -10.0, 12.0)
    cut(rs, notch)
    bevel(rs, 0.4, 2 if hi else 1)
    parts.append(rs)
    parts.append(gcyl("rs_screw", 1.5, (4.6, 49.0, 2.0), (4.6, 49.6, 2.0), 10))
    parts.append(gcyl("rs_screw2", 1.2, (0.0, 49.0, -4.8), (0.0, 49.5, -4.8), 10))
    # the ejector housing under the barrel's right side: a tube with a closed front end, its
    # slot along the bottom outside (the knob rides in it), a lug and screw to the barrel
    hs = lathe("housing", [(EJ_Z1 - 2.0, 0.0), (EJ_Z1 - 1.6, 2.6), (EJ_Z1 - 0.6, 3.9), (EJ_Z1, 4.25), (EJ_Z0 + 2.0, 4.25),
                           (EJ_Z0 + 2.0, 0.0)], EJ_X, EJ_Y, seg=24 if hi else 16)
    a = math.radians(-60.0)                  # the slot faces down and out
    sx, sy = math.cos(a), math.sin(a)
    sl = []
    for t in (-1.5, 1.5):
        sl.append((EJ_X + sx * 2.0 - sy * t, EJ_Y + sy * 2.0 + sx * t))
    for t in (1.5, -1.5):
        sl.append((EJ_X + sx * 7.0 - sy * t, EJ_Y + sy * 7.0 + sx * t))
    if _area(sl) < 0:
        sl.reverse()
    cut(hs, prism("hslot", sl, KNOB_Z - 4.5, KNOB_Z + STROKE + 4.0, "z"))
    bore2 = lathe("hbore", [(EJ_Z1 + 2.0, 2.7), (EJ_Z0 + 3.0, 2.7)], EJ_X, EJ_Y, seg=12)
    cut(hs, bore2)
    lug = prism("lug", fillet([(4.0, 13.0), (EJ_X - 1.0, 9.6), (EJ_X + 2.0, 14.0), (10.0, BORE_Y - 2.0), (3.0, BORE_Y - 4.0)], 1.2, 2),
                EJ_Z1 + 0.5, EJ_Z1 + 8.5, "z")
    parts += [hs, lug, gcyl("hscrew", 2.2, (EJ_X + 3.6, EJ_Y + 1.6, EJ_Z1 + 2.6), (EJ_X + 5.0, EJ_Y + 1.6, EJ_Z1 + 2.6), 12)]
    # the cylinder's base pin: its head stands 17 proud of the frame front under the barrel,
    # 9.4 across, ringed with grooves (no crossbolt latch on this gun: a set screw in the frame
    # front under the pin holds it); its top is relieved where it hugs the barrel
    prof = [(BP_Z, 0.0), (BP_Z, 3.9), (BP_Z + 0.8, 4.7)]
    for gz in (2.4, 4.4, 6.4, 8.4, 10.4):            # five ring grooves round the head
        prof += [(BP_Z + gz - 0.5, 4.7), (BP_Z + gz - 0.25, 4.2), (BP_Z + gz + 0.25, 4.2), (BP_Z + gz + 0.5, 4.7)]
    prof += [(FRONT_Z - 1.0, 4.7), (FRONT_Z - 0.4, 4.1), (FRONT_Z + 0.5, 4.1), (FRONT_Z + 0.5, 0.0)]
    bp = lathe("basepin", prof, 0, CYL_Y, seg=28 if hi else 14)
    cut(bp, lathe("bprelief", [(BP_Z - 2.0, BAR_R + 0.25), (FRONT_Z - 3.4, BAR_R + 0.25), (FRONT_Z - 2.4, BAR_R + 1.25),
                              (FRONT_Z + 2.0, BAR_R + 1.25)], 0, BORE_Y, seg=bseg))
    parts.append(bp)
    ss = gcyl("setscrew", 1.6, (0.0, BP_SCREW_Y, FRONT_Z + 0.4), (0.0, BP_SCREW_Y, FRONT_Z - 0.45), 14 if hi else 10)
    if hi:
        cut(ss, gbox("ssslot", -1.8, 1.8, BP_SCREW_Y - 0.3, BP_SCREW_Y + 0.3, FRONT_Z - 1.0, FRONT_Z - 0.15))
    parts.append(ss)
    # the stainless front strap of the grip frame, showing along the rubber grip's front edge
    parts.append(build_front_strap(hi))
    # pins: the hammer's and the trigger's, both sides
    for (z, y), hw in ((HAM_PIV, 15.3), (TRIG_PIV, 14.5)):
        parts.append(gcyl("pin", 2.6, (-hw - 0.5, y, z), (hw + 0.5, y, z), 16))
    # the grip frame's two screws on top of the frame behind the hammer, either side of its slot
    for sx in (-1, 1):
        parts.append(gcyl("gscrew", 2.1, (sx * 8.4, -7.6, 14.2), (sx * 8.4, -5.0, 14.2), 14))
    # the gate's hinge pin head (front of the gate, under it)
    parts.append(gcyl("gpin", 1.6, (GATE_PIV[0] - 1.0, GATE_PIV[1], SHIELD_Z - 0.1), (GATE_PIV[0] - 1.0, GATE_PIV[1], SHIELD_Z - 0.6), 10))
    # the trigger guard: an oval band swept round the photo's guard
    parts.append(build_guard(hi))
    body = bl.join(parts, "bfr_body")

    def col(p):
        x, y, z = G(p)
        if z < MUZZLE_Z + 38.0 and y > BORE_Y + BAR_R - 0.6 and abs(x) < 3.3:
            return BLACK                                     # front sight
        if -7.0 < z < 8.4 and y > 41.4 and abs(x) < 6.9:
            return BLACK                                     # rear sight
        if z < MUZZLE_Z + 2.2 and math.hypot(x, y - BORE_Y) < 6.3:
            return BORECOL
        return STAINLESS
    paint(body, col)
    return body


def roll_mark(bar):
    """The maker's line on the barrel's left side (as on the real gun: one line of small
    capitals, about 96 long, ending 11 ahead of the frame, a little above the barrel's
    middle), here a generic fictional legend, 2.6 tall, cut 0.25 deep into the detail copy
    only (it reaches the game through the normal map)."""
    cu = bpy.data.curves.new("roll", "FONT")
    cu.body = "FINEST ARMS CO.   GRIM PERIMETER   CAL .600 NITRO EXP."
    cu.size = 3.6 * MM
    cu.extrude = 1.0 * MM
    cu.align_x = "RIGHT"
    cu.align_y = "CENTER"
    o = bpy.data.objects.new("roll", cu)
    bpy.context.collection.objects.link(o)
    # read from the left side, muzzle to frame: the text's X runs toward the rear (Blender
    # -Y), its Y up (Blender +Z), its face toward -X
    m = Matrix(((0.0, 0.0, -1.0, 0.0), (-1.0, 0.0, 0.0, 0.0), (0.0, 1.0, 0.0, 0.0), (0.0, 0.0, 0.0, 1.0)))
    m.translation = V(-BAR_R, BORE_Y + 3.5, FRONT_Z - 11.0)
    o.matrix_world = m
    bl._active(o)
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for v in o.data.vertices:                     # 0.25 deep into the round surface
        dy = v.co.z / MM - BORE_Y
        xs = -math.sqrt(max(BAR_R ** 2 - dy * dy, 1.0)) * MM
        v.co.x = xs - 0.8 * MM if v.co.x < -BAR_R * MM else xs + 0.25 * MM
    print("roll mark: %.1f mm long" % (o.dimensions.y / MM))
    cut(bar, o)


def build_front_strap(hi):
    """The grip frame's front strap: a stainless band 3.5 deep (in the side view) along the
    rubber grip's front edge from the guard down to the toe, wrapping the front of the
    grip's egg section 0.3 proud of the rubber."""
    rows = grip_rows()
    n = 24 if hi else 12
    step = 3 if hi else 8
    i0 = int(np.nonzero(rows[:, 0] >= 238)[0][0])          # from behind the guard, where the front strap shows
    sel = list(range(i0, len(rows) - 6, step)) + [len(rows) - 6]
    secs = []
    for i in sel:
        py, f, b = rows[i]
        z0, y = P(f, py)
        z1, _ = P(b, py)
        secs.append((y, grip_front(z0 - 0.3, z1 + 0.3, grip_half_width(py), n, 3.5, 0.3)))
    secs.reverse()
    return loft_y("fstrap", secs)


def build_guard(hi):
    path = [P(px, py) for px, py in [(438.5, 209.0), (446.5, 220.0), (448.0, 232.0), (447.0, 248.0), (452.5, 259.5), (462.0, 263.0),
                                     (496.0, 263.0), (505.0, 259.0), (508.5, 248.0), (508.5, 236.0), (511.0, 226.0), (513.5, 218.0)]]
    # sample a smooth path (Catmull-Rom), then sweep an oval round it
    pts = []
    for i in range(len(path) - 1):
        p0 = Vector(path[max(i - 1, 0)])
        p1, p2 = Vector(path[i]), Vector(path[i + 1])
        p3 = Vector(path[min(i + 2, len(path) - 1)])
        for k in range(4 if hi else 2):
            t = k / (4 if hi else 2)
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)
            pts.append(q)
    pts.append(Vector(path[-1]))
    n = 12 if hi else 8
    bm = bmesh.new()
    rings = []
    for i, q in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        nrm = Vector((-d.y, d.x))                         # in the side plane, across the band
        rings.append([])
        for k in range(n):
            a = math.tau * k / n
            w = 4.0 * math.cos(a)                         # across the gun (8 wide)
            t = 1.5 * math.sin(a)                         # in the plane (3 thick)
            zz, yy = q.x + nrm.x * t, q.y + nrm.y * t
            rings[-1].append(bm.verts.new(V(w, yy, zz)))
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj("guard", bm)


# ------------------------------------------------------------------ the grip
def grip_rows():
    """Front and back edges of the black grip, per photo row (smoothed)."""
    dark = ph.mask & (ph.img.max(axis=2) < 0.42) & ph.region(box=(518, 165, 700, 360))
    dark = ndimage.binary_closing(dark, iterations=5)
    dark = ndimage.binary_fill_holes(dark)
    lab, n = ndimage.label(dark)
    dark = lab == (1 + int(np.argmax(ndimage.sum(dark, lab, range(1, n + 1)))))
    rows = []
    for py in range(176, 340, 1):
        r = np.nonzero(dark[py])[0]
        if len(r) > 3:
            rows.append((py, float(r.min()), float(r.max())))
    a = np.array(rows)
    a[:, 1] = ndimage.median_filter(a[:, 1], size=9, mode="nearest")
    a[:, 1] = ndimage.uniform_filter1d(a[:, 1], size=7, mode="nearest")
    a[:, 2] = ndimage.uniform_filter1d(a[:, 2], size=5, mode="nearest")
    a[a[:, 0] <= 233, 1] = 527.0           # the top's front edge against the frame, straight (the photo's is broken by the guard)
    return a


def grip_half_width(py):
    """Half the grip's width (mm) at a photo row: 29 wide at the top where it meets the
    frame, 36 at the palm swell (about 40% down), easing to 33.6 and flaring a touch to
    34.4 at the butt."""
    t = (py - 172.0) / (338.0 - 172.0)
    if t < 0.42:
        return 14.5 + 3.5 * math.sin(t / 0.42 * math.pi / 2)
    u = min((t - 0.42) / 0.40, 1.0)
    w = 18.0 - 1.2 * (3 * u * u - 2 * u ** 3)
    return w + 0.4 * max(t - 0.82, 0.0) / 0.18


EGG_E = 2.0 / 2.4                                    # the section's superellipse exponent


def _egg(zf, zb, hw, a):
    """A point on the grip's egg section at angle a (0 = the back strap, pi = the front):
    the front strap 0.72 the width of the back, squared a little; scaled so its widest
    point is hw."""
    zc, dz = (zf + zb) / 2, (zb - zf) / 2
    cz, sx = math.cos(a), math.sin(a)
    rz = math.copysign(abs(cz) ** EGG_E, cz)
    rx = math.copysign(abs(sx) ** EGG_E, sx)
    return rx * hw * (0.86 + 0.14 * rz) / EGG_PEAK, zc + rz * dz


def _egg_peak():
    best = 0.0
    for i in range(2000):
        a = math.pi * i / 2000
        cz, sx = math.cos(a), math.sin(a)
        best = max(best, abs(sx) ** EGG_E * (0.86 + 0.14 * math.copysign(abs(cz) ** EGG_E, cz)))
    return best


EGG_PEAK = _egg_peak()


def grip_ring(zf, zb, hw, n, squash=1.0):
    """The grip's egg section in (x, z), n points (see _egg); squash < 1 shrinks it about
    its centre (the butt's rounding)."""
    zc = (zf + zb) / 2
    pts = []
    for i in range(n):
        x, z = _egg(zf, zb, hw, math.tau * i / n)
        pts.append((x * squash, zc + (z - zc) * squash))
    return pts


def grip_front(zf, zb, hw, n, depth, proud):
    """The front strap's section: the egg's front (the part within `depth` of its front
    point), `proud` larger than the rubber, closed by a chord inside the grip."""
    def z_at(a):
        return _egg(zf - proud, zb + proud, hw + proud, a)[1]
    lo, hi = 0.0, math.pi                            # z(a) falls from the back to the front
    for _ in range(40):
        m = (lo + hi) / 2
        if z_at(m) > zf - proud + depth:
            lo = m
        else:
            hi = m
    ac = (lo + hi) / 2
    return [_egg(zf - proud, zb + proud, hw + proud, ac + (math.tau - 2 * ac) * i / (n - 1)) for i in range(n)]


def grip_side_at(rows, y):
    """The grip's front and back (z, mm) in the side view at height y (mm)."""
    ys = np.array([P(0, r[0])[1] for r in rows])
    i = int(np.argmin(np.abs(ys - y)))
    py, f, b = rows[i]
    return P(f, py)[0], P(b, py)[0], py


MED_C = P(612, 258)                                  # the medallion's centre (z, y) on the grip's sides
MED_R = 7.0


def grip_detail(g, rows):
    """The detail copy's surface: a stippled panel on each side inset behind a smooth border
    4 wide (the panel 0.35 below it), the flush round medallion (a ring groove and a
    generic engraved mark), the rest smooth rubber. Offsets along the normals."""
    from mathutils import noise
    bm = bmesh.new()
    bm.from_mesh(g.data)
    bm.normal_update()
    ytop, ybot = P(0, rows[0][0])[1], P(0, rows[-1][0])[1]
    moves = []
    for v in bm.verts:
        x, y, z = G(v.co)
        zf, zb, py = grip_side_at(rows, y)
        zf += 3.5                                    # (the front strap's band)
        side = abs(x) / max(grip_half_width(py), 1.0)
        d = min(z - zf, zb - z, ytop - y - 1.5, y - ybot)
        wp = min(max((d - 4.0) / 0.9, 0.0), 1.0) * min(max((side - 0.55) / 0.15, 0.0), 1.0)
        rm = math.hypot(z - MED_C[0], y - MED_C[1])
        wm = min(max((rm - MED_R - 0.9) / 0.6, 0.0), 1.0)      # the medallion's flush land
        off = 0.0
        w = wp * wm
        if w > 0:
            q = Vector((x, y, z)) / 0.75
            st = noise.noise(q) * 0.5 + noise.noise(q * 2.3) * 0.25
            off += w * (-0.35 + 0.13 * st)
        if side > 0.55 and rm < MED_R + 0.9:
            if MED_R - 0.7 < rm < MED_R:                       # the ring groove
                off -= 0.3
            # a generic mark: a raised five-point star in a fine ring
            ang = math.atan2(y - MED_C[1], z - MED_C[0])
            rs = 4.2 * (0.55 + 0.45 * abs(math.cos(2.5 * (ang - math.pi / 2))))
            if 4.6 < rm < 5.0 or rm < rs:
                off -= 0.18
        moves.append((v, off))
    for v, off in moves:
        v.co += v.normal * (off * MM)
    bm.to_mesh(g.data)
    bm.free()


def build_grip(hi):
    rows = grip_rows()
    n = 72 if hi else 22
    step = 2 if hi else 8
    secs = []
    sel = list(range(0, len(rows), step))
    if sel[-1] != len(rows) - 1:
        sel.append(len(rows) - 1)
    for i in sel:
        py, f, b = rows[i]
        z0, y = P(f, py)
        z1, _ = P(b, py)
        secs.append((y, grip_ring(z0 - 0.3, z1 + 0.3, grip_half_width(py), n)))
    # the butt: rounded off in three more rings
    py, f, b = rows[-1]
    z0, y = P(f, py)
    z1, _ = P(b, py)
    for dy, s in ((-1.0, 0.95), (-2.0, 0.86), (-2.6, 0.7)):
        secs.append((y + dy, grip_ring(z0 - 0.3, z1 + 0.3, grip_half_width(py), n, s)))
    secs.reverse()                                   # bottom up
    g = loft_y("grip", secs)
    if hi:
        bl.subsurf(g, 2)
        grip_detail(g, rows)

    paint(g, RUBBER)                                 # (the medallion is the same rubber: it shows in the normal map)
    return g


# ------------------------------------------------------------------ the moving parts
def build_cylinder(hi):
    seg = 64 if hi else 36
    c = lathe("cyl", [(CYL_Z0 - 1.2, 0.0), (CYL_Z0 - 1.2, 6.0), (CYL_Z0, 6.6), (CYL_Z0, CYL_R - 2.2), (CYL_Z0 + 2.2, CYL_R),
                      (CYL_Z1 - 1.0, CYL_R), (CYL_Z1, CYL_R - 1.0), (CYL_Z1, 0.0)], 0, CYL_Y, seg=seg)
    cs = []
    for k in range(5):
        a = math.pi / 2 + k * math.tau / 5
        cx, cy = math.cos(a) * CH_R, CYL_Y + math.sin(a) * CH_R
        cs.append(lathe("ch", [(CYL_Z0 - 2, 6.5), (CYL_Z0, 6.5), (CYL_Z0 + 0.8, 5.9), (CYL_Z0 + 22.0, 5.9),
                               (CYL_Z0 + 22.0, 6.5), (CYL_Z1 - 1.9, 6.5), (CYL_Z1 - 1.9, 7.85), (CYL_Z1 + 2, 7.85)],
                        cx, cy, seg=28 if hi else 16))       # (the rim's counterbore at the back: rims sit flush)
        # the bolt-stop notch between this chamber and the next, with its lead groove ahead of it
        fa = a + math.pi / 5
        nx, ny = math.cos(fa), math.sin(fa)
        tx, ty = -ny, nx
        for z0, z1, d, w in ((-30.5, -24.5, 1.6, 2.1), (-38.0, -30.5, 0.7, 1.4)):
            q = [(nx * (CYL_R - d) - tx * w, ny * (CYL_R - d) - ty * w), (nx * (CYL_R - d) + tx * w, ny * (CYL_R - d) + ty * w),
                 (nx * (CYL_R + 2) + tx * w, ny * (CYL_R + 2) + ty * w), (nx * (CYL_R + 2) - tx * w, ny * (CYL_R + 2) - ty * w)]
            q = [(x, y + CYL_Y) for x, y in q]
            if _area(q) < 0:
                q.reverse()
            cs.append(prism("notch", q, z0, z1, "z"))
    cs.append(lathe("axis", [(CYL_Z0 - 3, 3.7), (CYL_Z1 + 3, 3.7)], 0, CYL_Y, seg=16))
    # the ratchet's teeth at the back, round the axis (a five-step star)
    rat = []
    for k in range(10):
        a = k * math.tau / 10
        r = 8.2 if k % 2 == 0 else 6.0
        rat.append((math.cos(a) * r, CYL_Y + math.sin(a) * r))
    cs.append(prism("rat", rat, CYL_Z1 - 1.0, CYL_Z1 + 1.0, "z"))
    for x in cs:
        cut(c, x)
    bevel(c, 0.35, 2 if hi else 1, 40)
    paint(c, STAINLESS)
    return c


def build_gate(hi):
    g = lathe("gate", shield_profile(), 0, CYL_Y, seg=64 if hi else 32)
    inter(g, prism("greg", gate_region(0.0), 11.4, 40.0, "x"))
    # the hinge lug at its bottom front, round the pin
    g = bl.join([g, gcyl("glug", 1.6, (GATE_PIV[0], GATE_PIV[1], SHIELD_Z - 0.1), (GATE_PIV[0], GATE_PIV[1], SHIELD_Z + 3.5), 12)], "gate")
    bevel(g, 0.35, 2 if hi else 1, 40)
    paint(g, STAINLESS)
    return g


def build_ejector(hi):
    seg = 24 if hi else 14
    # the crescent knob: a ring round the housing, open toward the barrel, on an arm
    # through the slot to the rod inside
    knob = lathe("knob", [(KNOB_Z - 4.5, 4.4), (KNOB_Z - 4.5, 5.2), (KNOB_Z - 3.6, 6.0), (KNOB_Z + 3.6, 6.0),
                          (KNOB_Z + 4.5, 5.2), (KNOB_Z + 4.5, 4.4)], EJ_X, EJ_Y, seg=seg)
    a = math.radians(-60.0)
    keep = prism("keep", [(EJ_X + math.cos(a + t) * 9, EJ_Y + math.sin(a + t) * 9) for t in
                          [math.radians(d) for d in range(-110, 111, 20)]] + [(EJ_X, EJ_Y)], KNOB_Z - 6, KNOB_Z + 6, "z")
    inter(knob, keep)
    hole = lathe("khole", [(KNOB_Z - 7, 4.35), (KNOB_Z + 7, 4.35)], EJ_X, EJ_Y, seg=seg)
    cut(knob, hole)
    if hi:
        for k in range(13):
            z = KNOB_Z - 3.0 + k * 0.5
            ring = lathe("kg", [(z - 0.12, 6.4), (z + 0.12, 6.4)], EJ_X, EJ_Y, seg=seg)
            inner = lathe("kgi", [(z - 0.2, 5.75), (z + 0.2, 5.75)], EJ_X, EJ_Y, seg=seg)
            cut(ring, inner)
            cut(knob, ring)
    arm = prism("arm", [(EJ_X + math.cos(a) * 1.5 - math.sin(a) * 1.3, EJ_Y + math.sin(a) * 1.5 + math.cos(a) * 1.3),
                        (EJ_X + math.cos(a) * 1.5 + math.sin(a) * 1.3, EJ_Y + math.sin(a) * 1.5 - math.cos(a) * 1.3),
                        (EJ_X + math.cos(a) * 5.0 + math.sin(a) * 1.3, EJ_Y + math.sin(a) * 5.0 - math.cos(a) * 1.3),
                        (EJ_X + math.cos(a) * 5.0 - math.sin(a) * 1.3, EJ_Y + math.sin(a) * 5.0 + math.cos(a) * 1.3)],
                KNOB_Z - 3.0, KNOB_Z + 3.0, "z")
    rod = lathe("rod", [(KNOB_Z - 3.0, 0.0), (KNOB_Z - 3.0, 2.3), (FRONT_Z + 6.5, 2.3), (FRONT_Z + 7.0, 1.8), (FRONT_Z + 7.0, 0.0)],
                EJ_X, EJ_Y, seg=12 if hi else 8)
    e = bl.join([knob, arm, rod], "ejector")
    bevel(e, 0.25, 1, 40) if hi else None
    paint(e, STAINLESS)
    return e


HAMMER_PX = [(523.0, 176.5), (520.0, 186.0), (516.0, 192.0), (508.0, 191.0), (499.0, 184.0), (495.5, 175.0), (495.5, 151.0),
             (496.5, 126.0), (510.0, 110.5), (514.0, 113.5), (528.0, 114.5), (535.0, 110.5), (544.0, 101.5), (550.0, 98.5),
             (552.5, 102.0), (549.5, 107.0), (544.0, 113.5), (531.0, 120.5), (528.5, 123.0), (526.5, 131.0), (524.5, 137.0)]


def build_hammer(hi):
    out = [P(px, py) for px, py in HAMMER_PX]
    h = prism("hammer", fillet(out, 0.8, 2), -4.3, 4.3, "x")
    # the spur: widened to 15, its top checkered, flaring from the body in plan
    spur_px = [(512.0, 112.0), (528.0, 113.5), (535.0, 109.5), (544.0, 101.0), (550.5, 97.5), (553.5, 102.0), (549.5, 108.0),
               (544.0, 114.5), (531.0, 121.5), (522.0, 121.0)]
    sp = prism("spur", fillet([P(*q) for q in spur_px], 0.8, 2), -7.5, 7.5, "x")
    z0, _ = P(512, 112)
    z1, _ = P(554, 100)
    plan = [(-4.3, z0 - 2), (4.3, z0 - 2), (7.5, z1 - 6), (7.5, z1 + 4), (-7.5, z1 + 4), (-7.5, z1 - 6)]
    inter(sp, prism("splan", fillet(plan, 1.5, 2), -60, 80, "y"))
    add(h, sp)
    if hi:
        # checkering: grooves across and along the spur's top
        zz0, yy0 = P(528, 114.5)
        zz1, yy1 = P(550, 98.5)
        d = Vector((zz1 - zz0, yy1 - yy0))
        L = d.length
        d /= L
        nrm = Vector((-d.y, d.x))
        if nrm.y < 0:
            nrm = -nrm
        for k in range(14):
            t = 1.0 + k * (L - 2.0) / 13
            c = Vector((zz0, yy0)) + d * t
            q = [c - d * 0.25 - nrm * 0.45, c + d * 0.25 - nrm * 0.45, c + d * 0.25 + nrm * 3.0, c - d * 0.25 + nrm * 3.0]
            cut(h, prism("chk", [(p.x, p.y) for p in q], -9, 9, "x"))
        for k in range(15):
            x = -6.6 + k * 0.94
            q = [Vector((zz0, yy0)) - nrm * 0.4 - d * 2, Vector((zz1, yy1)) - nrm * 0.4 + d * 2,
                 Vector((zz1, yy1)) + nrm * 3 + d * 2, Vector((zz0, yy0)) + nrm * 3 - d * 2]
            cut(h, prism("chk2", [(p.x, p.y) for p in q], x - 0.17, x + 0.17, "x"))
    bevel(h, 0.5, 2 if hi else 1, 35)
    paint(h, STAINLESS)
    return h


TRIG_PX = [(469.0, 207.0), (490.0, 207.0), (492.0, 226.0), (491.0, 239.0), (487.0, 249.0), (480.0, 255.5), (473.5, 257.5),
           (474.5, 255.0), (479.0, 249.5), (482.5, 242.0), (482.5, 233.0), (479.0, 223.5), (472.0, 215.0)]


def build_trigger(hi):
    t = prism("trigger", fillet([P(*q) for q in TRIG_PX], 0.7, 2), -3.4, 3.4, "x")
    bevel(t, 1.3 if hi else 1.1, 3 if hi else 1, 30)
    paint(t, STAINLESS)
    return t


def build_round(hi):
    seg = 24 if hi else 12
    # rim face at z = 0, the bullet toward -Z: rim 15.6, case 12.9 -> 12.3 at the mouth, 53.5 long;
    # a lead flat-nosed bullet 11.6
    r = lathe("round", [(0.0, 0.0), (0.0, 7.3), (-0.4, 7.7), (-1.6, 7.7), (-1.9, 6.0), (-2.9, 6.0), (-3.4, 6.45),
                        (-53.5, 6.15), (-53.5, 5.8), (-60.0, 5.6), (-64.0, 4.2), (-65.0, 2.6), (-65.2, 0.0)], 0, 0, seg=seg)
    if hi:
        pr = lathe("primer", [(0.3, 2.85), (-0.25, 2.85)], 0, 0, seg=20)
        cut(r, pr)
        pr2 = lathe("primer2", [(0.3, 0.0), (0.3, 2.6), (-0.05, 2.6), (-0.05, 0.0)], 0, 0, seg=20)
        r = bl.join([r, pr2], "round")
    paint(r, lambda p: LEAD if G(p)[2] < -53.4 else (0.55, 0.45, 0.3) if (G(p)[2] > -0.2 and math.hypot(G(p)[0], G(p)[1]) < 2.9) else BRASS)
    return r


def build(hi):
    parts = {
        "bfr_body": build_frame(hi),
        "bfr_grip": build_grip(hi),
        "bfr_cyl": build_cylinder(hi),
        "bfr_gate": build_gate(hi),
        "bfr_ejector": build_ejector(hi),
        "bfr_hammer": build_hammer(hi),
        "bfr_trigger": build_trigger(hi),
        "bfr_round": build_round(hi),
    }
    origins = {"bfr_cyl": V(0.0, CYL_Y, CYL_ZC), "bfr_gate": V(*GATE_PIV), "bfr_ejector": V(EJ_X, EJ_Y, KNOB_Z),
               "bfr_hammer": V(0.0, HAM_PIV[1], HAM_PIV[0]), "bfr_trigger": V(0.0, TRIG_PIV[1], TRIG_PIV[0])}
    for n, loc in origins.items():
        bl.set_origin(parts[n], loc)
    return parts


# ------------------------------------------------------------------ colour, bake, export
def gun_material(o, name):
    """The vertex colour (the finish) times a fine brushed grain along the gun."""
    mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.6
    att = nt.nodes.new("ShaderNodeAttribute")
    att.attribute_name = "col"
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vm = nt.nodes.new("ShaderNodeVectorMath")
    vm.operation = "MULTIPLY"
    nt.links.new(geo.outputs["Position"], vm.inputs[0])
    vm.inputs[1].default_value = (900.0, 25.0, 900.0)          # streaks along the gun (Blender Y)
    noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 1.0
    noi.inputs["Detail"].default_value = 4.0
    nt.links.new(vm.outputs[0], noi.inputs["Vector"])
    noi2 = nt.nodes.new("ShaderNodeTexNoise")
    noi2.inputs["Scale"].default_value = 90.0
    noi2.inputs["Detail"].default_value = 6.0
    nt.links.new(geo.outputs["Position"], noi2.inputs["Vector"])

    def mathn(op, a, b):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                nt.links.new(v, n.inputs[i])
        return n.outputs[0]
    var = mathn("ADD", 0.8, mathn("ADD", mathn("MULTIPLY", noi.outputs["Fac"], 0.25), mathn("MULTIPLY", noi2.outputs["Fac"], 0.15)))
    vc = nt.nodes.new("ShaderNodeCombineXYZ")
    for ch in ("X", "Y", "Z"):
        nt.links.new(var, vc.inputs[ch])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(att.outputs["Color"], mix.inputs[6])
    nt.links.new(vc.outputs[0], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def prepare(hi_too=True):
    bl.reset()
    hi = build(True) if hi_too else {}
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
    return hi, lo


def shapes(out_dir):
    """Quick look at the game meshes (no bake), with every part in place: side, other side,
    top, front, rear, three-quarters."""
    _, lo = prepare(False)
    for n, o in lo.items():
        mat = bpy.data.materials.new(n)
        nt = mat.node_tree
        att = nt.nodes.new("ShaderNodeAttribute")
        att.attribute_name = "col"
        nt.links.new(att.outputs["Color"], nt.nodes.get("Principled BSDF").inputs["Base Color"])
        nt.nodes.get("Principled BSDF").inputs["Roughness"].default_value = 0.45
        nt.nodes.get("Principled BSDF").inputs["Metallic"].default_value = 0.5
        o.data.materials.clear()
        o.data.materials.append(mat)
    rnd = lo.pop("bfr_round")
    copies = []
    for k in range(5):         # the rounds in the chambers
        a = math.pi / 2 + k * math.tau / 5
        c = rnd.copy()
        bpy.context.collection.objects.link(c)
        c.location = V(math.cos(a) * CH_R, CYL_Y + math.sin(a) * CH_R, CYL_Z1)
        copies.append(c)
    bl._drop(rnd)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    if os.environ.get("GATE_OPEN"):
        lo["bfr_gate"].rotation_euler = (0.0, 1.75, 0.0)       # (Godot -1.75 about +Z = Blender +1.75 about +Y)
    os.makedirs(out_dir, exist_ok=True)
    objs = list(lo.values()) + copies
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.82, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    for i, (e, en) in enumerate([((0.9, 0.2, 0.6), 2.5), ((-0.6, -0.4, 0.8), 1.2), ((2.6, 0.0, 0.0), 1.0)]):
        Lt = bpy.data.objects.new("sun%d" % i, bpy.data.lights.new("sun%d" % i, "SUN"))
        Lt.data.energy = en
        Lt.rotation_euler = e
        sc.collection.objects.link(Lt)
    bpy.context.view_layer.update()
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for o in objs:
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, p))
            mx = Vector(map(max, mx, p))
    ctr = (mn + mx) / 2
    print("size mm: length %.1f height %.1f width %.1f" % ((mx.y - mn.y) * 1000, (mx.z - mn.z) * 1000, (mx.x - mn.x) * 1000))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    sc.camera = cam
    tgt = bpy.data.objects.new("tgt", None)
    sc.collection.objects.link(tgt)
    tc = cam.constraints.new("TRACK_TO")
    tc.target = tgt
    tc.track_axis = "TRACK_NEGATIVE_Z"
    tc.up_axis = "UP_Y"
    rear = ctr + Vector((0, -0.07, 0))
    views = {"right": ((1, 0.0001, 0.0001), 0.42, (1200, 700), ctr), "left": ((-1, 0.0001, 0.0001), 0.42, (1200, 700), ctr),
             "top": ((0.0001, 0.0001, 1), 0.42, (1200, 300), ctr), "front": ((0.0001, 1, 0.0001), 0.17, (500, 700), ctr),
             "rear": ((0.0001, -1, 0.0001), 0.17, (500, 700), ctr), "q": ((0.75, 0.55, 0.45), 0.42, (1200, 800), ctr),
             "qr": ((0.8, -0.5, 0.5), 0.2, (900, 700), rear), "zoom": ((1, 0.0001, 0.0001), 0.16, (900, 700), rear),
             "zl": ((-1, 0.0001, 0.0001), 0.1, (900, 700), V(0, 10, FRONT_Z)),
             "zq": ((-0.7, 0.6, 0.35), 0.11, (900, 700), V(0, 10, FRONT_Z + 10)),
             "gl": ((-1, 0.0001, 0.0001), 0.12, (900, 700), V(0, -50, 40)),
             "topf": ((0.0001, 0.0001, 1), 0.08, (900, 700), V(0, 10, FRONT_Z + 15))}
    only = os.environ.get("VIEWS")
    for name, (d, scale, res, at) in views.items():
        if only and name not in only.split(","):
            continue
        tgt.location = at
        cam.data.ortho_scale = scale
        sc.render.resolution_x, sc.render.resolution_y = res
        cam.location = at + Vector(d).normalized() * 0.6
        if name.startswith("top"):
            tc.mute = True
            cam.location = at + Vector((0, 0, 0.6))
            cam.rotation_euler = (0.0, 0.0, -math.pi / 2)
        else:
            tc.mute = False
        sc.render.filepath = os.path.join(out_dir, "shape_%s.png" % name)
        bpy.ops.render.render(write_still=True)


def run(sizes):
    hi, lo = prepare(True)
    tmp = os.environ.get("BL_TMP", "/tmp/bfr_build")
    os.makedirs(tmp, exist_ok=True)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo),
          "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        gun_material(o, n)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=32)
        hi[n].hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.0025, samples=8)
        for h in others:
            h.hide_render = False
        for h in hi.values():          # (the colour bake: the game mesh's own material only)
            h.hide_render = True
        col = bl.bake(o, "DIFFUSE", size, samples=8)
        for h in hi.values():
            h.hide_render = False
        a = np.array(ao.pixels[:]).reshape(size, size, 4)
        c = np.array(col.pixels[:]).reshape(size, size, 4)
        c[..., :3] *= 0.45 + 0.55 * a[..., :3]
        col.pixels[:] = c.ravel()
        col.filepath_raw = os.path.join(tmp, n + "_col.png")
        col.file_format = "PNG"
        col.save()
        col.pack()
    for h in hi.values():
        bl._drop(h)
    for o in lo.values():
        a = o.data.color_attributes.get("col")
        if a:
            o.data.color_attributes.remove(a)
    bl.export(list(lo.values()), "bfr")
    return lo


if __name__ == "__main__":
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    else:
        run({"bfr_body": 1024, "bfr_grip": 512, "bfr_cyl": 512, "bfr_gate": 128, "bfr_ejector": 256,
             "bfr_hammer": 256, "bfr_trigger": 128, "bfr_round": 128})
