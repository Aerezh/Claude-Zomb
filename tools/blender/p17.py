"""
The P-17 starter pistol: a Laugo Arms Alien, 9x19 mm (Laugo Arms, Czech Republic;
designer Jan Lucansky). A fixed barrel, gas-delayed blowback, a very low bore axis, a
single-action internal hammer, and the sights on a fixed top rail ("top strap") that sits
in the slide's open top and never moves: only the slide (two finned side walls joined by a
front bridge and the breech block behind the ejection port) cycles.

References (looked at, nothing shipped from them):
  - the side photo ref/p17.webp (2000 px, the gun's left side, muzzle left, cut out);
  - video frames (i.ytimg.com) of: Vickers Tactical review XXtXx_3f5e4, "First look at ALIEN"
    Nn7Ofkm1bAE (right side three-quarter, slide top, ejection port), Field Strip
    PI0i4ONOwoo and Guntuber kRKmK7bYeK4 (top rail, slide and frame apart; front
    three-quarter, right side), qTFos8p9Hbo (the open slide: recoil spring above the barrel),
    2DaNl94IF8A (muzzle and front of the frame, top), 6ps7vj0e4f0 (top from the front,
    the magazine with its witness holes and base pad), World of Guns X6UG7BCLu4I (the slide
    as a U channel, the slide stop plate), mBIi328GXnY, rbGCL3iRm2Y, XoIirPtIdxo;
  - Wikimedia Commons, File:Laugo_Arms_Alien_Full_Kit_Rose_Gold_Edition_July_25_2026_
    Laugo_Alien_Full_Kit_Standard_01.jpg (P1898, CC BY 4.0): right sides from above;
  - spec sheets (Rainier Arms, Brownells Italia, The Outpost, Recoil): length 210 mm,
    height 148 mm (standard pad), width 29 mm, barrel 124 mm (4.8"), 17 rounds, 1120 g.

Real dimensions modelled (mm). The photo is measured at 0.143 mm/px (its 1466 px = 210 mm;
this extended base pad makes the height 151). Widths from the spec sheet's 29 mm and the
three-quarter, top, rear and field-strip frames:
  slide 26 wide (6 mm walls round a 13.6 mm channel open at the top and the bottom), its top
  outer edges chamfered 4.2 mm with 7 + 9 fins a side cut into them (flat machined facets,
  sunk 0.6 mm at the front edge and 2.4 at the back, kept crisp: 0.25 bevel, 14 deg smoothing,
  a lighter machined grey); slide 13.7 tall, 182 long; top rail 13.4 wide in the slide's channel,
  its top 0.5 proud; its front block 26 wide x 15 tall with the takedown pin (6.2 dia); front
  sight blade 3.2 on a 9 mm base, fibre 1.8; rear sight 20 wide, notch 3.6;
  the frame (one solid: dust cover, the frame under the slide, the beavertail, the control
  area and the grip, unioned): 25 wide under the slide and at the controls; dust cover two
  grooves 0.9 wide a side, its lower edges chamfered 2.2; accessory rail 21.2 across the head,
  three cross slots 4.3 wide at 10 mm pitch; barrel 13 OD standing 1.7 proud of the frame nose,
  9 mm bore, crowned; trigger guard bar 10 wide, the frame over the trigger 20;
  beavertail: its top flat against the slide, sides drafted 6 deg, the underside crowned
  (R up to 9), narrowing from 25 to 19 at the tip, the tip rounded;
  grip: a 'D' section, 57.7 deep (horizontal, 55 across the rake), raked 17.45 deg: the sides
  parallel over the front two thirds (27 across the frame round the magazine, 28 across the
  raised panels, which stand 0.5 proud below the guard and 1.5 proud of the 25 mm frame plate
  up in the control area), the front strap rounded into the sides (26.2 across 3 mm behind its
  face), the back strap narrowing to 23.5 and rounded (R ~9); a 0.9 mm flared lip round the
  butt with its bottom edge rounded; panel screws (4.2 heads) where the photo has them, two
  small frame screws; dimples 3.3 across at the photo's own 3.7 mm square lattice (turned 22.5
  deg), concave (baked as domes and turned inside out in the normal map); fine checkering on
  the front strap, grooves down the back strap;
  magazine well: 23.5 x 33 (the magazine plus 0.5 a side), raked with the grip, from the butt
  up under the slide, its mouth flared 1.5, dark inside; the frame keeps 2.25 mm or more of
  wall round the magazine below the controls (1.2 up in the 25 mm control area);
  magazine body 22.5 x 32 (double stack; the front rounded R5 round the cartridge noses, the
  spine R2.5), its axis 1 mm behind the base pad's, lips 13; base pad 30 x 51 x 18 with a 0.8 mm
  recessed window in each side; trigger 7.2 wide; slide stop plate 2.2 thick; magazine release
  2.6 proud; recoil spring 10 OD, 1.2 wire, 13 coils, round the 4.8 mm guide rod.

Built at the real size (the game's old builder had scaled the gun up 1.19x, to 0.17 mm/px).
Measured model: 209.6 long, 151.1 tall, 30.1 wide (the base pad; 28 across the grip panels).

    python3 tools/blender/p17.py [--shapes out_dir]
-> assets/models/p17.glb. Model origin = photo px (1244, 443), Y up, the muzzle toward -Z:
   p17_frame    the frame: one solid of the dust cover/barrel shroud, the frame under the slide,
                the beavertail, the control area and the grip, with the magazine well cut up
                through it; the accessory rail, trigger guard, the barrel's muzzle, the chamber
                block seen through the port, the recoil spring's guide rod (all fixed)
   p17_spring   the recoil spring round the guide rod, between the slide's front bridge and the
                chamber block. Origin at its rear end (px 958, 205); the game scales it along
                its length (Godot Z) as the slide runs back: rest 61.5 mm, 16.5 at the 45 mm lock.
   p17_rail     the top rail: front block with the takedown pin, the sights (fixed)
   p17_slide    THE SLIDE (the rig's bolt). Origin at its breech face on the bore axis
                (px 1215, 300). Slides straight back along +Z (Godot); the real one locks
                open about 45 mm back (its notch at px 935 meets the slide stop at 1250).
   p17_mag      the magazine and its base pad. Origin at the middle of its length on its axis
                (px 1475, 741.5); exported standing upright in its own frame: the game turns it
                back by the rake (17.45 deg about X) so it slides out along its own Y.
   p17_trigger  the trigger. Origin at its pin (px 1106, 368); turns about X (pulled: the blade
                swings back, about 7 deg).
   p17_stop     the slide stop lever on the left. Origin at its pin (px 1260, 338, on the
                frame's left face); turns about X (up a few degrees to hold the slide open).
   p17_release  the magazine release (left button, right paddle). Origin at the left button's
                centre on the frame face (px 1270, 487); slides along +X (pressed in 2.5 mm).
Colour: the photo projected onto the faces turned to the gun's left, and on the grip (its
panels, straps and screws) onto the faces turned right too (the right panel mirrors the left:
same dimples, same screws); a procedural finish (per part, as vertex colours) everywhere else
(the fins' facets a lighter machined grey; the magazine well's inside near-black), times
baked ambient occlusion. The detailed copy's checkering, grooves, knurling, screws and edges
are baked into the normal maps; the panels' dimples are baked as domes and then turned inside
out (2A - B: the bake with them reflected about the bake without them).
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
K = 0.000143                       # m per photo px (1466 px = the real 210 mm)
X0, Y0 = 1244.0, 443.0             # photo px of the model origin (as before)
ph = photo.Photo(os.path.join(HERE, "ref", "p17.webp"), K, X0, Y0)
MM = 0.001
BORE = 300.0                       # photo row of the bore axis
RAKE = math.atan2(110.0, 350.0)    # the magazine (and grip) axis, from vertical: 17.45 deg
MAG_O = (1475.0, 741.5)            # the magazine's origin (middle of its length, on its axis)
MAG_SHIFT = 1.0 * MM               # the magazine body's axis, behind the base pad's (toward the back strap)
FW = 12.5 * MM                     # the frame's half width under the slide and at the controls (25 across)
PLATE = 12.41 * MM                 # the grip loft's frame plate (a hair inside FW: no coplanar faces in the union)
STRAP = 13.5 * MM                  # the frame round the magazine below the guard (27 across the front strap)
PANEL = 14.0 * MM                  # across the raised grip panels (28)
BACKW = 11.75 * MM                 # the back strap (23.5 across)
LIP = 0.9 * MM                     # the flared lip round the butt
WELL = (11.75 * MM, 16.5 * MM, 5.5 * MM, 3.0 * MM)   # the magazine well: half width, half depth, front/back corner radii
WELL_FLARE = 1.5 * MM              # the well's mouth chamfer
PANEL_FRONT = [(1300, 394), (1350, 525), (1400, 712), (1450, 862), (1462, 975)]   # the panels' front edge (photo px)
STIPPLE = [(1342, 530), (1395, 472), (1552, 472), (1600, 640), (1690, 968), (1468, 975), (1400, 800)]   # the dimpled area
GRIP_SCREWS = [(1472, 581, 2.1 * MM), (1581, 856, 2.1 * MM), (1519, 410, 1.3 * MM), (1727, 919, 1.3 * MM)]   # photo px, head radius

# finishes (linear RGB; alpha = how much of the photo shows on left-facing faces)
NITRIDE = (0.075, 0.075, 0.08)     # slide, top rail: black nitrided steel
ANOD = (0.052, 0.052, 0.056)       # frame: black anodised aluminium
GRIPC = (0.045, 0.045, 0.048)
STEEL = (0.32, 0.32, 0.33)         # the chamber block, the guide rod
BLUED = (0.06, 0.06, 0.065)        # barrel crown, magazine body
ALU = (0.28, 0.28, 0.29)           # the trigger
RED = (0.75, 0.03, 0.02)           # fibre optic
WELLC = (0.012, 0.012, 0.013)      # the magazine well's inside
SPRING = (0.30, 0.22, 0.09)        # the recoil spring (brass-toned, as on the real gun)
FACET = (0.16, 0.16, 0.17)         # the slide fins' machined facets


def Y(px):
    return (X0 - px) * K


def Z(py):
    return (Y0 - py) * K


def L(px, py, x=0.0):
    return (x, Y(px), Z(py))


# ------------------------------------------------------------------ mesh helpers
def _obj(name, bm):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def prism(name, pts, a0, a1, axis="y"):
    """A prism of the 2D outline `pts` from a0 to a1 along `axis`: 'y' (along the gun)
    takes (X, Z) points (a cross-section), 'x' takes (Y, Z) (a side outline), 'z' (X, Y)
    (a plan)."""
    def v3(p, a):
        return {"x": (a, p[0], p[1]), "y": (p[0], a, p[1]), "z": (p[0], p[1], a)}[axis]
    if bl._area2(pts) < 0:
        pts = list(reversed(pts))
    bm = bmesh.new()
    A = [bm.verts.new(v3(p, a0)) for p in pts]
    B = [bm.verts.new(v3(p, a1)) for p in pts]
    bm.faces.new(A)
    bm.faces.new(B)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((A[i], A[j], B[j], B[i]))
    return _obj(name, bm)


def side(name, px_pts, w, xc=0.0):
    """A side outline given in photo px, `w` across, centred on X = xc."""
    return prism(name, [(Y(x), Z(y)) for x, y in px_pts], xc - w / 2, xc + w / 2, "x")


def hull(name, pts):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    r = bmesh.ops.convex_hull(bm, input=vs)
    junk = list({g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk:
        bmesh.ops.delete(bm, geom=junk, context="VERTS")
    return _obj(name, bm)


def inter(o, other):
    bpy.context.view_layer.update()
    m = o.modifiers.new("and", "BOOLEAN")
    m.object = other
    m.operation = "INTERSECT"
    m.solver = "EXACT"
    bl.apply(o, m)
    bl._drop(other)
    return o


def rounded(cx, cy, hw, hd, r, n=4):
    """A rounded rectangle [(x, y)] centred on (cx, cy), half sizes hw x hd, corner radius r."""
    out = []
    for qx, qy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + qx * (hw - r), cy + qy * (hd - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            out.append((ox + math.cos(a) * r, oy + math.sin(a) * r))
    return out


def stadium(cx, cy, length, height, ang, n=8):
    """A slot shape in photo px: centre, length, height, tilt (rad, image coords)."""
    r = height / 2
    pts = []
    for end, a0 in ((1, -90), (-1, 90)):
        ox = end * (length / 2 - r)
        for k in range(n + 1):
            a = math.radians(a0 + 180.0 * k / n)
            pts.append((ox + math.cos(a) * r, math.sin(a) * r))
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def rrect(cx, cy, hw, hd, rf, rb, n=4):
    """A rounded rectangle [(x, y)] centred on (cx, cy), half sizes hw x hd, its +y (front)
    corners rounded rf and its -y (back) corners rb."""
    out = []
    for qx, qy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        r = rf if qy > 0 else rb
        ox, oy = cx + qx * (hw - r), cy + qy * (hd - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            out.append((ox + math.cos(a) * r, oy + math.sin(a) * r))
    return out


def mirror(half):
    """A plan or section symmetric about X = 0, from its right half [(x, y)] running from one
    point on the centre line to another."""
    return half + [(-x, y) for x, y in reversed(half[1:-1])]


class Bits:
    """Many small bits (stipple domes, ridges, knurls) in one mesh, built straight in bmesh:
    the detailed copy's texture, baked into the normal map."""

    def __init__(self):
        self.bm = bmesh.new()

    def box(self, size, loc, rot=(0.0, 0.0, 0.0)):
        from mathutils import Euler
        m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)

    def sphere(self, r, loc, seg=10, rings=6):
        bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=rings, radius=r, matrix=Matrix.Translation(loc))

    def obj(self, name):
        return _obj(name, self.bm)


def tube(name, r, px0, px1, py, x=0.0, verts=16):
    """A cylinder along the gun (Blender Y) between photo px0..px1 at row py."""
    o = bl.cyl(name, r, abs(px1 - px0) * K, loc=L((px0 + px1) / 2, py, x), rot=(math.pi / 2, 0, 0), verts=verts)
    return o


def xcyl(name, r, depth, loc, verts=16):
    """A cylinder across the gun (along X)."""
    return bl.cyl(name, r, depth, loc=loc, rot=(0, math.pi / 2, 0), verts=verts)


def paint(o, fn):
    """Vertex colours (attribute 'col', RGBA: the finish, and the photo's weight) from
    fn(world position) -> (r, g, b, a), or one constant colour."""
    me = o.data
    a = me.color_attributes.get("col") or me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
    mw = o.matrix_world
    for i, v in enumerate(me.vertices):
        c = fn(mw @ v.co) if callable(fn) else fn
        a.data[i].color = c if len(c) == 4 else (*c, 1.0)
    return o


def paint_faces(o, fn):
    """Per-face colours (attribute 'col' on the face corners) from fn(face centre, normal)."""
    me = o.data
    a = me.color_attributes.get("col")
    if a:
        me.color_attributes.remove(a)
    a = me.color_attributes.new("col", "FLOAT_COLOR", "CORNER")
    mw = o.matrix_world
    for poly in me.polygons:
        c = fn(mw @ poly.center, (mw.to_3x3() @ poly.normal).normalized())
        c = c if len(c) == 4 else (*c, 1.0)
        for li in poly.loop_indices:
            a.data[li].color = c
    return o


def mboolean(o, other, op):
    """A boolean with Blender's Manifold solver (robust on closed solids that meet at shared
    or nearly shared faces, where the exact solver leaves slivers and holes)."""
    bpy.context.view_layer.update()
    m = o.modifiers.new("b", "BOOLEAN")
    m.object = other
    m.operation = op
    m.solver = "MANIFOLD"
    bl.apply(o, m)
    bl._drop(other)
    return o


def open_edges(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    n = sum(1 for e in bm.edges if not e.is_manifold)
    bm.free()
    return n


def solid(c, photo_w=1.0):
    return (*c, photo_w)


# ------------------------------------------------------------------ the parts
def fin_cutters(hw, c, zt, xs, sd):
    """The slide's fins on one side (sd = -1 left, +1 right). Each is the facet traced off
    the photo (a pentagon on the side face, 38 px = 5.4 mm wide, from the top chamfer down to
    a point at row 243, leaning back): its floor sunk 0.6 mm along its front edge (a crisp step)
    and 2.4 mm along its back edge, where a wall steps back out to the side. Over the top
    chamfer the cut opens up, so from above the shoulder reads as a sawtooth."""
    out = []
    o = 0.004
    d = 2.4 * MM
    for x in xs:
        A, B = (x, 180), (x + 25, 243)                     # the front edge (flush)
        C, D, E = (x + 28, 163), (x + 38, 190), (x + 38, 215)   # the back edge (sunk)
        pts = [(sd * (hw - 0.6 * MM), Y(A[0]), Z(A[1])), (sd * (hw - 0.6 * MM), Y(B[0]), Z(B[1]))]
        pts += [(sd * (hw - d), Y(px), Z(py)) for px, py in (C, D, E)]
        pts += [(sd * (hw + o), Y(px), Z(py)) for px, py in (A, B, C, D, E)]
        # over the chamfer: the notch carried up through the top edge
        pts += [(sd * (hw - c - 0.4 * MM), Y(x + 30), zt + 0.0002), (sd * (hw - c + 0.6 * MM), Y(x + 6), zt + 0.0002),
                (sd * (hw + o), Y(x + 6), zt + o), (sd * (hw + o), Y(x + 30), zt + o)]
        out.append(hull("fin", pts))
    return out


def build_slide(hi):
    bs = 3 if hi else 1
    hw, c, zt, zb = 13.0 * MM, 4.2 * MM, Z(149), Z(245)
    ch = 6.8 * MM                                          # the channel (half)
    b = 0.6 * MM
    sec = [(-hw + b, zb), (hw - b, zb), (hw, zb + b), (hw, zt - c), (hw - c, zt), (-hw + c, zt), (-hw, zt - c), (-hw, zb + b)]
    sl = prism("slide", sec, Y(1747), Y(470), "y")
    # its side outline: the front face leaning back a touch, the rear top corner rounded
    rc = [(1746 - 8 + 8 * math.cos(math.radians(a)), 157 - 8 * math.sin(math.radians(a))) for a in range(90, -1, -15)]
    inter(sl, side("slide_side", [(477, 246), (486, 148)] + rc + [(1747, 246)], 0.04))
    # the channel between the walls (the recoil spring rides in it; the top rail closes it),
    # from the front bridge back to the breech block; the top rail's slot along the whole top
    bl.cut(sl, bl.box("channel", (2 * ch, (1208 - 520) * K, 0.03), loc=L(864, 200)))
    bl.cut(sl, bl.box("slot", (2 * ch, 0.2, 0.006), loc=(0, Y(1100), zt + 0.003 - 3.0 * MM)))
    # the guide rod's hole in the front bridge
    bl.cut(sl, tube("rod_hole", 2.9 * MM, 470, 530, 205, verts=16))
    # ejection port in the right wall, over the chamber: open at the top, its front edge raked
    port = [(992, 140), (1205, 140), (1205, 239), (1003, 239), (985, 200)]
    bl.cut(sl, side("port", port, 0.012, xc=ch + 0.006 - 0.0005))
    # the slide-stop notch in the left wall's lower edge
    bl.cut(sl, xcyl("notch", 17 * K, 0.006, L(935, 249, -hw), verts=20))
    # the fins: 7 at the front, 9 at the back, both sides
    xs = [490 + 51.8 * k for k in range(7)] + [1250 + 53.0 * k for k in range(9)]
    cuts = fin_cutters(hw, c, zt, xs, -1) + fin_cutters(hw, c, zt, xs, 1)
    bl.cut(sl, bl.cutters(cuts))
    bl.bevel(sl, 0.00045 if hi else 0.00025, bs, angle=35)
    # finish: the photo on the left side's outside only; the fins' machined facets a lighter
    # grey than the nitrided flank (per face, so their edges stay crisp)
    def fin_face(c, n):
        a = 1.0 if c.x < -ch - 0.0005 else 0.0
        facet = abs(c.x) > hw - 2.6 * MM and 0.80 < abs(n.x) < 0.996 and c.z < zt - c_ch - 0.2 * MM and c.z > Z(246)
        return solid(FACET if facet else NITRIDE, a)
    c_ch = c
    paint_faces(sl, fin_face)
    bl.set_origin(sl, L(1215, BORE))
    return sl


def build_rail(hi):
    bs = 3 if hi else 1
    parts = []
    # the strip in the slide's channel, its top 0.5 mm proud of the walls; a fine double line along it
    hw, top, bot = 6.7 * MM, Z(145.5), Z(149) - 3.0 * MM
    c = 0.5 * MM
    strip = prism("strip", [(-hw, bot), (hw, bot), (hw, top - c), (hw - c, top), (-hw + c, top), (-hw, top - c)], Y(1746), Y(476), "y")
    if hi:
        for sx in (-1, 1):
            bl.cut(strip, bl.box("line", (0.5 * MM, (1740 - 490) * K, 0.6 * MM), loc=(sx * 1.3 * MM, Y(1115), top)))
    parts.append(strip)
    # the front block (hooks over the frame nose): 26 wide, its front corners rounded,
    # its top edges chamfered; the takedown pin through it, two screws
    bw = 13.0 * MM
    blk = prism("block", [(-bw + 0.8 * MM, Z(246)), (bw - 0.8 * MM, Z(246)), (bw, Z(240)), (bw, Z(146) - 3.0 * MM),
                          (bw - 3.0 * MM, Z(146)), (-bw + 3.0 * MM, Z(146)), (-bw, Z(146) - 3.0 * MM), (-bw, Z(240))],
                Y(480), Y(350), "y")
    inter(blk, prism("block_plan", rounded(0.0, (Y(350) + Y(480)) / 2, bw, (480 - 350) * K / 2, 3.0 * MM, 4)
                     + [], Z(260), Z(130), "z"))
    if hi:
        for sx in (-1, 1):
            for px in (367, 426):
                bl.cut(blk, xcyl("screw", 6 * K, 1.2 * MM, L(px, 176, sx * bw), verts=12))
    bl.bevel(blk, 0.0005, bs, angle=35)
    parts.append(blk)
    pin = xcyl("pin", 21 * K, 2 * bw + 0.8 * MM, L(398, 213, -0.2 * MM), verts=24 if hi else 14)
    bl.bevel(pin, 0.6 * MM, 2 if hi else 1)
    parts.append(pin)
    # front sight: a 9 mm base, a 3.2 mm blade traced off the photo, the fibre through its top
    base = prism("fs_base", [(-4.5 * MM, Z(150)), (4.5 * MM, Z(150)), (4.5 * MM, Z(140)), (3.0 * MM, Z(132)), (-3.0 * MM, Z(132)), (-4.5 * MM, Z(140))],
                 Y(446), Y(352), "y")
    bl.bevel(base, 0.0004, bs)
    parts.append(base)
    blade = bl.photo_solid("fs_blade", ph, ph.outline(box=(340, 100, 450, 140)), 3.2 * MM)
    bl.bevel(blade, 0.0004, bs)
    parts.append(blade)
    fib = tube("fibre", 0.9 * MM, 352, 446, 121, verts=10)
    # rear sight: the adjustable body traced off the photo, 20 wide with chamfered sides,
    # the blade at its back with the notch
    rs = bl.photo_solid("rsight", ph, ph.outline(box=(1545, 98, 1752, 147)), 20.0 * MM)
    inter(rs, prism("rs_sec", [(-10 * MM, Z(160)), (10 * MM, Z(160)), (10 * MM, Z(128)), (7.5 * MM, Z(100)), (-7.5 * MM, Z(100)), (-10 * MM, Z(128))],
                    Y(1760), Y(1530), "y"))
    bl.cut(rs, bl.box("notch", (3.6 * MM, 0.02, 6.0 * MM), loc=(0, Y(1705), Z(108))))
    if hi:
        bl.cut(rs, xcyl("screw", 7 * K, 1.0 * MM, L(1567, 131, -10 * MM), verts=12))
        for k in range(6):          # serrations on the blade's back
            bl.cut(rs, bl.box("serr", (0.03, 0.5 * MM, 0.35 * MM), loc=(0, Y(1745), Z(112 + k * 5.5))))
    bl.bevel(rs, 0.0004, bs)
    parts.append(rs)
    for o in parts:
        paint(o, lambda p: solid(NITRIDE, 1.0))
    paint(fib, solid(RED, 0.0))
    rail = bl.join(parts + [fib], "rail")
    return rail


G_TOP, G_BOT = 330, 1022           # the grip loft's photo rows (the base pad starts at 1024)


def grip_edges():
    """Front and back of the grip per photo row (smoothed), from the silhouette; above the
    trigger guard the front strap's line carried on up into the frame."""
    rows = np.arange(G_TOP, G_BOT + 1)
    fr, bk = [], []
    m = ph.mask
    for y in rows:
        r = np.nonzero(m[y, 1150:1800])[0]
        bk.append(1150 + r.max() if len(r) else np.nan)
        rr = np.nonzero(m[y, 1250:1800])[0]
        fr.append(1250 + rr.min() if len(rr) else np.nan)
    fr, bk = np.array(fr, float), np.array(bk, float)
    # the front strap below the guard (row 575 on); above it, the strap's line carried on up
    a = np.polyfit(rows[(rows >= 580) & (rows <= 700)], fr[(rows >= 580) & (rows <= 700)], 1)
    up = rows < 580
    fr[up] = np.polyval(a, rows[up])
    fr = ndimage.uniform_filter1d(ndimage.median_filter(fr, 9, mode="nearest"), 7, mode="nearest")
    bk = ndimage.uniform_filter1d(ndimage.median_filter(bk, 9, mode="nearest"), 7, mode="nearest")
    return rows, fr, bk


def _ss(e0, e1, x):
    q = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return q * q * (3 - 2 * q)


def _corner(t, p=2.2):
    """A superellipse quarter: 0 at t = 0 rising to 1 at t = 1 (a rounded corner's profile)."""
    t = min(1.0, max(0.0, t))
    return (1.0 - (1.0 - t) ** p) ** (1.0 / p)


def pf(py):
    """The grip panel's front edge (photo px) at row py."""
    return float(np.interp(py, [p[1] for p in PANEL_FRONT], [p[0] for p in PANEL_FRONT]))


def grip_hw(py, px, f, b):
    """Half the grip's width at photo row py, photo column px, where the grip runs from f (the
    front strap's face) to b (the back strap's) on that row. A 'D' section: the sides parallel
    over the front two thirds, the front strap rounded into them (27 across 3 mm behind its
    face), the back strap narrowing to 23.5 and rounded. The frame plate is 24.9 across up in the
    control area; the grip panels stand 0.5 proud of the frame below the guard (28 across them)."""
    s, e = (px - f) * K, (b - px) * K
    base = PLATE + (STRAP - PLATE) * _ss(565.0, 610.0, py)
    pan = (_ss(0.0, 10.0, px - pf(py)) * _ss(0.0, 10.0, (b - 10.5 * MM / K) - px)
           * _ss(390.0, 398.0, py) * _ss(1004.0, 996.0, py))
    w = base + (PANEL - base) * pan
    lip = LIP * _ss(1002.0, 1007.0, py)            # the flared lip round the butt
    w += lip
    # the front strap rounded into the sides (square up in the frame plate, where the
    # control area carries on forward of it)
    rf = _ss(560.0, 600.0, py)
    hf = w - rf * 7.0 * MM * (1.0 - _corner(s / (5.0 * MM)))
    # the back strap: narrowing to 23.5 over its last 12 mm, rounded (R ~9)
    wb = BACKW + lip + (w - BACKW - lip) * _ss(0.0, 12.0 * MM, e)
    hb = wb - 8.5 * MM * (1.0 - _corner(e / (6.5 * MM)))
    return max(0.3 * MM, min(hf, hb))


def grip_rows(hi):
    """The loft's rows: evenly down the grip, then close together over the lip and the butt's
    rounded bottom edge; with the inset (m) that rounds the bottom edge."""
    step = 5 if hi else 24
    rows = list(range(G_TOP, 1001, step))
    if rows[-1] != 1000:
        rows.append(1000)
    tail = [(1004, 0.0), (1008, 0.0), (1015, 0.0), (1019, 0.12), (1021, 0.45), (G_BOT, 1.0)]
    return [(float(r), 0.0) for r in rows] + [(float(r), d * MM) for r, d in tail]


def build_grip(hi):
    rows, fr, bk = grip_edges()
    n = 40 if hi else 15              # points down each side
    bm = bmesh.new()
    rings = []
    for py, ins in grip_rows(hi):
        i = int(round(py - rows[0]))
        f, b = fr[i], bk[i]
        if py > 1002:                  # the lip: about 1 mm out all round (front and back too)
            g = LIP / K * _ss(1002.0, 1007.0, py)
            f, b = f - g * 0.8, b + g * 0.5
        f, b = f + ins / K, b - ins / K
        ring = []
        us = [(1 - math.cos(math.pi * k / n)) / 2 for k in range(n + 1)]
        for u in us:                                   # the left side, front to back
            px = f + (b - f) * u
            ring.append((-(grip_hw(py, px, f, b) - ins), Y(px), Z(py)))
        for u in reversed(us[1:-1]):                    # the right side, back to front
            px = f + (b - f) * u
            ring.append((grip_hw(py, px, f, b) - ins, Y(px), Z(py)))
        rings.append([bm.verts.new(p) for p in ring])
    for a, c in zip(rings, rings[1:]):
        m = len(a)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], c[j], c[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    g = _obj("grip", bm)
    return g, (rows, fr, bk)


def grip_at(edges, px, py, sd, out=0.0):
    """The grip's surface at photo (px, py) on side sd (-1 left, +1 right), `out` metres off it."""
    rows, fr, bk = edges
    i = int(np.clip(round(py - rows[0]), 0, len(rows) - 1))
    return Vector((sd * (grip_hw(py, px, fr[i], bk[i]) + out), Y(px), Z(py)))


def grip_point(edges, py, u, sd, out=0.0):
    rows, fr, bk = edges
    i = int(np.clip(round(py - rows[0]), 0, len(rows) - 1))
    return grip_at(edges, fr[i] + (bk[i] - fr[i]) * u, py, sd, out)


def dimple_centres():
    """The panels' dimples, where the photo has them: a square lattice (3.7 mm pitch, turned
    22.5 deg) fitted to the dimples' highlights on the photo's left panel (each highlight sits
    on its dimple's lower inner wall, 6 px below the centre), kept inside the stippled area and
    clear of the two panel screws."""
    a1, a2 = np.array([10.12, -23.79]), np.array([23.73, 10.39])
    o = np.array([1443.8, 527.8]) + np.array([-3.0, -6.0])
    poly = np.array(STIPPLE)
    from skimage.measure import points_in_poly as inside
    out = []
    for i in range(-40, 41):
        for j in range(-40, 41):
            p = o + i * a1 + j * a2
            if not inside([p], poly)[0]:
                continue
            if any(math.hypot(p[0] - sx, p[1] - sy) < 24 for sx, sy, _ in GRIP_SCREWS[:2]):
                continue
            out.append((float(p[0]), float(p[1])))
    return out


def grip_detail(edges):
    """The detailed copy's grip texture, laid on the surface: fine checkering down the front
    strap, grooves down the back strap, the panel and frame screws. The dimples are built
    separately (grip_dimples): baked once as domes and turned into dimples (see run())."""
    rows, fr, bk = edges
    bits = Bits()
    for sd in (-1, 1):
        # the front strap's checkering: a fine grid over its face and round its corners
        for py in range(622, 886, 5):
            i = int(round(py - rows[0]))
            for s in (0.0, 0.9, 1.8, 2.8, 3.9, 5.1, 6.3):
                if s == 0.0 and sd > 0:
                    continue
                p = grip_at(edges, fr[i] + s * MM / K, py, sd, 0.0)
                bits.box((0.75 * MM, 0.75 * MM, 0.75 * MM), p, (math.radians(45), 0.0, 0.0))
        # the back strap: grooves down its length
        for e in np.linspace(1.2, 9.6, 8):
            for py in range(440, 990, 16):
                i0, i1 = int(round(py - rows[0])), int(round(py + 16 - rows[0]))
                a = grip_at(edges, bk[i0] - e * MM / K, py, sd, 0.0)
                b = grip_at(edges, bk[i1] - e * MM / K, py + 16, sd, 0.0)
                d = b - a
                bits.box((0.0011, 0.00045, d.length + 0.0002), (a + b) / 2, (math.atan2(-d.y, d.z), 0.0, 0.0))
        # the screws: two through each panel (socket heads), two small ones in the frame
        for spx, spy, r in GRIP_SCREWS:
            p = grip_at(edges, spx, spy, sd, -0.0002)
            m = Matrix.Translation(p) @ Matrix.Rotation(sd * math.pi / 2, 4, "Y")
            bmesh.ops.create_cone(bits.bm, cap_ends=True, segments=16, radius1=r, radius2=r * 0.85, depth=0.0011, matrix=m)
    return [bits.obj("grip_bits")]


def grip_dimples(edges):
    """The panels' dimples as domes (radius 2.3, standing 0.7 proud: 3.3 mm across), on both
    panels at the photo's dimple positions."""
    bits = Bits()
    R, h = 2.3 * MM, 0.7 * MM
    for sd in (-1, 1):
        for px, py in dimple_centres():
            bits.sphere(R, grip_at(edges, px, py, sd, -(R - h)), seg=12, rings=8)
    return bits.obj("grip_dimples")


def well_centre(py):
    """The magazine well's axis (photo px) on photo row py (the magazine's axis, moved back by
    the body's offset)."""
    return MAG_O[0] - math.tan(RAKE) * (MAG_O[1] - py) + (MAG_SHIFT / math.cos(RAKE)) / K


def well_flare(py):
    return WELL_FLARE * _ss(G_BOT - 3.0 * MM / K, G_BOT, py) + (WELL_FLARE * (py - G_BOT) * K / (3.0 * MM) if py > G_BOT else 0.0)


def build_well():
    """The cutter for the magazine well: the magazine's section plus clearance (23.5 x 33,
    its front corners rounded like the magazine's), raked with the grip, from the butt up to
    under the slide; its mouth flared 1.5 mm. Lofted from horizontal rings (each a raked
    section stretched by 1/cos(rake) along the gun)."""
    hw, hd, rf, rb = WELL
    st = 1.0 / math.cos(RAKE)
    bm = bmesh.new()
    rings = []
    for py in (300.0, 700.0, G_BOT - 3.0 * MM / K, G_BOT - 1.5 * MM / K, float(G_BOT), G_BOT + 40.0):
        fl = well_flare(py)
        sec = rrect(0.0, 0.0, hw + fl, hd + fl, rf + fl, rb + fl, 4)     # (x across, v toward the front)
        cy = Y(well_centre(py))
        rings.append([bm.verts.new((x, cy + v * st, Z(py))) for x, v in sec])
    for a, c in zip(rings, rings[1:]):
        m = len(a)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], c[j], c[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj("well", bm)


def in_well(p, tol=0.3 * MM):
    """Is this point (Blender) on the magazine well's inside?"""
    px, py = X0 - p.y / K, Y0 - p.z / K
    if py < 290.0:
        return False
    hw, hd, rf, rb = WELL
    fl = well_flare(py)
    v = (well_centre(py) - px) * K * math.cos(RAKE)
    return abs(p.x) < hw + fl + tol and -hd - fl - tol < v < hd + fl + tol


def tang_ring(px, top):
    """One section of the beavertail (the frame's tang under the slide's rear): its top flat
    against the slide, its sides drafted in (6 deg) and its underside crowned (the web of the
    hand sits there), narrowing from 25 to 19 at the tip and rounded off there."""
    m = ph.mask
    col = m[250:420, int(round(px))]
    bot = 250 + (np.argmin(col) if not col.all() else len(col))
    bot = min(float(bot), 345.0)
    hw = (FW - 0.045 * MM) - (FW - 9.5 * MM) * _ss(1600.0, 1742.0, px)
    zt, zb = Z(top), Z(bot)
    tf = 1.0
    if px > 1724.0:                                       # the tip rounded off in plan and elevation
        tf = math.sqrt(max(0.0, 1.0 - ((px - 1724.0) / 19.5) ** 2))
        hw *= 0.35 + 0.65 * tf
        zb = zt - (zt - zb) * (0.3 + 0.7 * tf)
    h = zt - zb
    k = _ss(1590.0, 1640.0, px)
    dr = math.tan(math.radians(6.0)) * k
    r = max(0.6 * MM, min(9.0 * MM, 0.85 * (hw - dr * h), 0.6 * h) * (0.25 + 0.75 * k))
    zc = zb + r
    xb = hw - dr * (zt - zc)
    cx = xb - r
    pts = [(-hw, zt), (hw, zt)]
    na = 6
    for a in range(na + 1):                               # down the right side, round the bottom corner
        t = math.radians(-90.0 * a / na)
        pts.append((cx + r * math.cos(t), zc + r * math.sin(t)))
    for a in range(na + 1):
        t = math.radians(-90.0 - 90.0 * a / na)
        pts.append((-cx + r * math.cos(t), zc + r * math.sin(t)))
    return [(x, Y(px), z) for x, z in pts]


def build_tang():
    bm = bmesh.new()
    rings = []
    for px in (1585, 1600, 1615, 1630, 1650, 1670, 1690, 1708, 1720, 1728, 1734, 1738, 1741, 1743):
        rings.append([bm.verts.new(p) for p in tang_ring(float(px), 244.0)])
    for a, c in zip(rings, rings[1:]):
        m = len(a)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], c[j], c[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj("tang", bm)


def build_spring(hi):
    """The recoil spring round the guide rod, in the slide's channel: 10 OD, 1.2 mm wire, 13
    coils, from the slide's front bridge (px 528) back to the chamber block (px 958). Origin at
    its rear end on the rod; the game squashes it along its length as the slide runs back."""
    R, rw = 4.4 * MM, 0.6 * MM
    y0, y1 = Y(958), Y(528)
    coils = 13
    seg = 16 if hi else 10
    k = 8 if hi else 5
    zc = Z(205)
    bm = bmesh.new()
    rings = []
    nstep = coils * seg
    for i in range(nstep + 1):
        t = i / nstep
        a = 2 * math.pi * coils * t
        c = Vector((R * math.cos(a), y0 + (y1 - y0) * t, zc + R * math.sin(a)))
        rad = Vector((math.cos(a), 0.0, math.sin(a)))
        tan = Vector((-math.sin(a) * R * 2 * math.pi * coils, (y1 - y0), math.cos(a) * R * 2 * math.pi * coils)).normalized()
        bi = tan.cross(rad).normalized()
        rad = bi.cross(tan).normalized()
        rings.append([bm.verts.new(c + rw * (math.cos(2 * math.pi * j / k) * rad + math.sin(2 * math.pi * j / k) * bi)) for j in range(k)])
    for a, c in zip(rings, rings[1:]):
        for j in range(k):
            jj = (j + 1) % k
            bm.faces.new((a[j], a[jj], c[jj], c[j]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    sp = _obj("spring", bm)
    paint(sp, solid(SPRING, 0.0))
    bl.set_origin(sp, L(958, 205))
    return sp


def build_frame(hi, with_dimples=False):
    bs = 3 if hi else 1
    parts = []
    # ---- dust cover / barrel shroud: 25 wide, the bottom edges chamfered, two grooves a side
    hw = 12.5 * MM
    zt, zb = Z(245), Z(372)
    dc = prism("dust", [(-hw + 0.5 * MM, zt), (hw - 0.5 * MM, zt), (hw, zt - 0.5 * MM), (hw, Z(361)), (hw - 2.2 * MM, zb),
                        (-hw + 2.2 * MM, zb), (-hw, Z(361)), (-hw, zt - 0.5 * MM)], Y(1215), Y(325), "y")
    out, holes = ph.outline(poly=[(331, 243), (1212, 243), (1212, 373), (331, 373)])
    inter(dc, side("dust_side", out, 0.04))
    cuts = []
    for sd in (-1, 1):
        for gy, x1 in ((290, 1060), (330, 1200)):
            cuts.append(bl.box("groove", (1.4 * MM, (x1 - 470) * K, 6 * K), loc=L((470 + x1) / 2, gy, sd * hw)))
    bl.cut(dc, bl.cutters(cuts))
    bl.cut(dc, tube("muzzle_seat", 6.6 * MM, 320, 345, BORE, verts=24))
    bl.bevel(dc, 0.0005, bs, angle=35)
    # ---- the barrel's muzzle: 13 OD, 1.7 proud of the nose, 9 mm bore, crowned
    mz = tube("muzzle", 6.5 * MM, 321, 345, BORE, verts=32 if hi else 18)
    bl.bevel(mz, 0.6 * MM, 2 if hi else 1)
    bl.cut(mz, tube("bore", 4.5 * MM, 300, 380, BORE, verts=24 if hi else 14))
    bpy.ops.mesh.primitive_cone_add(vertices=24 if hi else 14, radius1=5.4 * MM, radius2=4.4 * MM, depth=1.6 * MM,
                                    location=(0.0, Y(321) - 0.6 * MM, Z(BORE)), rotation=(math.pi / 2, 0, 0))
    bl.cut(mz, bpy.context.object)                 # the crown
    parts.append(mz)
    # ---- accessory rail under the dust cover: a T head (21.2 across) with 45 deg edges,
    # three cross slots (the photo's outline)
    rail = prism("arail", [(-9.0 * MM, Z(366)), (9.0 * MM, Z(366)), (9.0 * MM, Z(380)), (10.6 * MM, Z(387)), (10.6 * MM, Z(399)),
                           (9.0 * MM, Z(410)), (-9.0 * MM, Z(410)), (-10.6 * MM, Z(399)), (-10.6 * MM, Z(387)), (-9.0 * MM, Z(380))],
                 Y(845), Y(325), "y")
    out, holes = ph.outline(poly=[(331, 366), (840, 366), (840, 416), (331, 416)])
    inter(rail, side("rail_side", out, 0.04))
    bl.bevel(rail, 0.0004, bs, angle=35)
    parts.append(rail)
    # ---- over the trigger (its pin, the hammer's housing behind): 20 wide
    tb = prism("tbar", [(-10 * MM, Z(360)), (10 * MM, Z(360)), (10 * MM, Z(386)), (8.5 * MM, Z(393)), (-8.5 * MM, Z(393)), (-10 * MM, Z(386))],
               Y(1215), Y(828), "y")
    out, holes = ph.outline(poly=[(828, 360), (1212, 360), (1212, 395), (828, 395)])
    inter(tb, side("tbar_side", out, 0.04))
    if hi:
        for sd in (-1, 1):
            for px, py in ((880, 370), (1106, 368)):
                bl.cut(tb, xcyl("pin", 9 * K, 1.0 * MM, L(px, py, sd * 10 * MM), verts=12))
    bl.bevel(tb, 0.0006, bs, angle=35)
    parts.append(tb)
    # ---- the trigger guard: a squared bar 10 wide, rounded, serrated down its front
    out, holes = ph.outline(poly=[(812, 362), (1240, 362), (1240, 590), (812, 590)])
    gh = max(holes, key=lambda h: abs(photo.area(h)))
    gd = side("guard", out, 10.0 * MM)
    bl.cut(gd, side("guard_open", photo.hull([(round(x, 1), round(y, 1)) for x, y in gh]), 0.03))
    if hi:
        for k in range(9):
            bl.cut(gd, bl.box("serr", (0.012, 3.5 * K, 6 * K), loc=L(831, 424 + k * 14.5)))
    bl.bevel(gd, 2.2 * MM if hi else 2.0 * MM, 3 if hi else 2, angle=35)
    parts.append(gd)
    # ---- THE BODY: one solid (union) of the frame under the slide, the beavertail, the control
    # area behind the guard and the grip; the magazine well cut up through it
    g, edges = build_grip(hi)
    rows, fr, bk = edges
    # the frame under the slide, behind the dust cover: 25 wide, out to the beavertail
    uw = FW - 0.03 * MM            # (each solid of the union a hair narrower than the last: no coplanar sides)
    up = prism("upper", [(-uw + 0.6 * MM, Z(244)), (uw - 0.6 * MM, Z(244)), (uw, Z(244) - 0.6 * MM), (uw, Z(345)), (-uw, Z(345)), (-uw, Z(244) - 0.6 * MM)],
               Y(1592), Y(1190), "y")
    out, holes = ph.outline(poly=[(1190, 243), (1592, 243), (1592, 335), (1190, 335)])
    inter(up, side("upper_side", out, 0.04))
    if hi:
        for sd in (-1, 1):
            bl.cut(up, xcyl("pin", 7 * K, 1.0 * MM, L(1500, 300, sd * FW), verts=12))
    bl.bevel(up, 0.0006, bs, angle=35)
    tang = build_tang()
    if hi:
        for sd in (-1, 1):
            bl.cut(tang, xcyl("pin", 7 * K, 1.0 * MM, L(1636, 275, sd * 12.0 * MM), verts=12))
    # the control area behind the guard (the slide stop and the magazine release sit on it):
    # the frame plate, 25 wide, from the guard back to just inside the grip's front line, its
    # lower edge where the guard meets the front strap
    poly = [(1150, 300), (1330, 300), (1330, 372)]
    for py in range(380, 561, 15):
        poly.append((fr[int(py - rows[0])] + 25.0, py))
    poly += [(fr[int(565 - rows[0])] + 12.0, 568), (1150, 568)]
    mw = FW - 0.06 * MM
    mid = prism("mid", [(-mw, Z(300)), (mw, Z(300)), (mw, Z(575)), (-mw, Z(575))], Y(1340), Y(1150), "y")
    out, holes = ph.outline(poly=poly, closing=2)
    inter(mid, side("mid_side", out, 0.04))
    bl.cut(mid, side("guard_open", photo.hull([(round(x, 1), round(y, 1)) for x, y in gh]), 0.03))
    bl.bevel(mid, 1.2 * MM if hi else 1.0 * MM, bs, angle=35)
    body = g
    for o in (up, tang, mid, dc):
        mboolean(body, o, "UNION")
    mboolean(body, build_well(), "DIFFERENCE")
    print("  frame body (%s): %d faces, %d open edges" % ("detail" if hi else "game", len(body.data.polygons), open_edges(body)))
    if os.environ.get("P17_DEBUG"):
        bm = bmesh.new()
        bm.from_mesh(body.data)
        import collections
        c = collections.Counter()
        for e in bm.edges:
            if not e.is_manifold:
                p = (e.verts[0].co + e.verts[1].co) / 2
                c[(int(X0 - p.y / K) // 20 * 20, int(Y0 - p.z / K) // 20 * 20, "R" if p.x > 0 else "L", round(abs(p.x) * 1000, 2))] += 1
        print(sorted(c.items()))
        bm.free()
    assert len(body.data.polygons) > 1000 and open_edges(body) == 0, "the frame body's booleans failed"
    # (the bevels' hardened normals don't survive the booleans cleanly: plain smooth shading)
    bl._active(body)
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    parts.append(body)
    # ---- inside: the chamber block (seen through the ejection port) and the recoil spring's guide rod
    # (the barrel's square chamber block, bright steel, seen through the port: its top under
    # the top rail's strip, rounded over; the extractor's slot and the case mouth's step)
    cb = prism("chamber", [(-6.2 * MM, Z(250)), (6.2 * MM, Z(250)), (6.2 * MM, Z(190)), (4.6 * MM, Z(176)), (-4.6 * MM, Z(176)), (-6.2 * MM, Z(190))],
               Y(1204), Y(960), "y")
    if hi:
        bl.cut(cb, bl.box("ext_slot", (1.6 * MM, (1204 - 1100) * K, 2.2 * MM), loc=L(1152, 205, 6.2 * MM)))
        bl.cut(cb, bl.box("step", (0.03, 0.6 * MM, 0.5 * MM), loc=L(1060, 176)))
    bl.bevel(cb, 0.0006, bs)
    rod = tube("rod", 2.4 * MM, 478, 958, 205, verts=12 if hi else 8)
    # finishes; the photo shows on the outside of the left side, and on the grip (the panels,
    # the straps) on both sides: the right panel mirrors the left
    for o, col, xt in ((rail, ANOD, -9.5 * MM), (tb, ANOD, -8.0 * MM), (gd, ANOD, -1.5 * MM)):
        paint(o, lambda p, col=col, xt=xt: solid(col, 1.0 if p.x < xt else 0.0))

    def body_col(p):
        if in_well(p):
            return solid(WELLC, 0.0)
        px, py = X0 - p.y / K, Y0 - p.z / K
        grip = py > 565.0 or (py > 392.0 and px > pf(py) + 4.0)
        a = 1.0 if p.x < (-8.0 * MM if grip or py > 372.0 else -12.0 * MM) else 0.0
        if grip and p.x > 8.0 * MM:
            a = 2.0                                  # (the photo, mirrored, on the right)
        return solid(GRIPC if grip else ANOD, a)
    paint(body, body_col)
    paint(mz, solid(BLUED, 0.0))
    paint(cb, solid(STEEL, 0.0))
    paint(rod, solid(STEEL, 0.0))
    bits = []
    if hi:
        bits = grip_detail(edges)
        for o in bits:
            paint(o, lambda p: solid(GRIPC, 1.0 if p.x < 0 else 2.0))
    frame = bl.join([body] + [p for p in parts if p is not body] + [cb, rod] + bits, "frame")
    bl.set_origin(frame, (0.0, 0.0, 0.0))          # (the model origin, as the game expects)
    if hi:
        dm = grip_dimples(edges)
        paint(dm, lambda p: solid(GRIPC, 1.0 if p.x < 0 else 2.0))
        return frame, dm
    return frame


def mag_xf(u, v, x=0.0):
    """A point in the magazine's frame (u up its axis, v toward its front, in photo px; x
    across, m) -> Blender."""
    ax, ay = math.sin(RAKE), math.cos(RAKE)          # down the magazine, photo coords
    px = MAG_O[0] - ax * u - ay * v
    py = MAG_O[1] - ay * u + ax * v
    return Vector(L(px, py, x))


def build_mag(hi):
    bs = 3 if hi else 1
    # the body (double stack, 22.5 x 32: its front rounded R5 round the cartridges' noses, a
    # flat spine), its axis 1 mm behind the base pad's; built standing upright about its origin
    # (local Z up its axis, +Y toward its front), then leant forward by the rake
    hw, hd, cy = 11.25 * MM, 16.0 * MM, -MAG_SHIFT
    sec = rrect(0.0, cy, hw, hd, 5.0 * MM, 2.5 * MM, 3)
    u_bot, u_top = -340.0 * K, 444.0 * K
    body = prism("mag_body", sec, u_bot, u_top - 6.0 * MM, "z")
    if hi:
        for k in range(7):        # witness holes down the left side, by the spine
            bl.cut(body, xcyl("hole", 1.3 * MM, 3.0 * MM, (-hw, cy - 11.0 * MM, u_top - 22.0 * MM - k * 6.5 * MM), verts=12))
    bl.bevel(body, 0.0005, bs)
    # the feed lips: the top 6 mm narrowing to 13 across, open over the follower
    lips = prism("lips", sec, u_top - 6.0 * MM - 0.0002, u_top, "z")
    for v in lips.data.vertices:
        if v.co.z > u_top - 0.0001:
            v.co.x *= 6.5 / 11.25
            v.co.y = cy + (v.co.y - cy) * 0.9 - 1.0 * MM
    bl.cut(lips, prism("lips_in", rounded(0.0, cy - 1.5 * MM, 4.6 * MM, 12.0 * MM, 1.5 * MM, 2), u_top - 4.5 * MM, u_top + 0.001, "z"))
    fol = prism("follower", rounded(0.0, cy - 1.0 * MM, 5.2 * MM, 13.0 * MM, 1.5 * MM, 2), u_top - 6.5 * MM, u_top - 2.2 * MM, "z")
    rot = Matrix.Rotation(-RAKE, 4, "X")
    o = Vector(L(*MAG_O))
    for m in (body, lips, fol):
        m.data.transform(rot)
        m.location = o
        bpy.context.view_layer.update()
    paint(body, solid(BLUED, 0.0))
    paint(lips, solid(BLUED, 0.0))
    paint(fol, solid((0.03, 0.03, 0.03), 0.0))
    # the extended base pad, traced off the photo: 31 wide at the back, 27 at the front,
    # its edges chamfered top and bottom
    # (from row 1028: the photo's rows above that are the grip's rounded butt, not the pad)
    out, holes = ph.outline(poly=[(1368, 1028), (1760, 1028), (1760, 1170), (1368, 1170)])
    pad = side("pad", out, 0.04)
    plan = mirror([(0.0, Y(1366)), (11.0 * MM, Y(1368)), (13.2 * MM, Y(1385)), (15.0 * MM, Y(1470)), (15.0 * MM, Y(1700)),
                   (13.6 * MM, Y(1752)), (0.0, Y(1762))])
    mboolean(pad, prism("pad_plan", plan, Z(1180), Z(1025), "z"), "INTERSECT")
    bl.bevel(pad, 2.4 * MM if hi else 2.2 * MM, 3 if hi else 2, angle=30)
    # the recessed window in each side of the pad (its raised border all round), and the
    # small panel at its back with the capacity mark, both 0.8 mm deep
    for sd in (-1, 1):
        for cx, cy, hl, hh, r in ((1565, 1090, 128, 45, 14), (1680, 1090, 22, 40, 8)):
            win = prism("pad_win", rounded(Y(cx), Z(cy), hl * K, hh * K, r * K, 3), sd * 14.2 * MM, sd * 20.0 * MM, "x")
            mboolean(pad, win, "DIFFERENCE")
    paint(pad, solid(GRIPC, 1.0))
    mag = bl.join([body, lips, fol, pad], "mag")
    bl.set_origin(mag, L(*MAG_O))
    return mag


def build_trigger(hi):
    bs = 3 if hi else 2
    out, holes = ph.outline(box=(1040, 391, 1172, 556))
    tr = bl.photo_solid("trigger", ph, (out, holes), 7.2 * MM)
    top = side("trigger_top", [(1090, 362), (1124, 362), (1130, 396), (1084, 396)], 5.0 * MM)
    tr = bl.join([tr, top], "trigger")
    bl.bevel(tr, 1.0 * MM if hi else 0.9 * MM, bs, angle=35)
    paint(tr, lambda p: solid(ALU, 1.0 if p.x < -2.5 * MM else 0.0))
    bl.set_origin(tr, L(1106, 368))
    return tr


def build_stop(hi):
    fw = FW
    t = 2.2 * MM
    pts = [(1203, 266), (1212, 257), (1330, 260), (1345, 272), (1343, 292), (1334, 299), (1292, 301), (1290, 342),
           (1278, 356), (1258, 360), (1240, 352), (1232, 338), (1229, 302), (1214, 293), (1205, 283)]
    st = side("stop", pts, t, xc=-fw - t / 2 + 0.3 * MM)
    if hi:
        for k in range(4):        # ribs across the thumb pad
            bl.cut(st, bl.box("rib", (0.6 * MM, (1340 - 1250) * K, 3 * K), loc=L(1295, 266 + k * 8, -fw - t + 0.3 * MM)))
    bl.bevel(st, 0.5 * MM, 3 if hi else 1, angle=30)
    paint(st, solid(NITRIDE, 1.0))
    bl.set_origin(st, L(1260, 338, -fw))
    return st


def build_release(hi):
    fw = FW
    t = 2.6 * MM
    ang = math.atan2(-27.0, 102.0)
    lb = side("rel_l", stadium(1270, 487, 110, 56, ang), t + 1.0 * MM, xc=-fw - t / 2 + 0.5 * MM)
    bl.bevel(lb, 0.9 * MM, 3 if hi else 2, angle=30)
    rb = side("rel_r", stadium(1262, 490, 84, 42, ang), 2.4 * MM, xc=fw + 0.7 * MM)
    bl.bevel(rb, 0.7 * MM, 3 if hi else 1, angle=30)
    parts = [lb, rb]
    if hi:   # knurling on the left button's back half
        kb = Bits()
        ca, sa = math.cos(ang), math.sin(ang)
        for i in range(7):
            for j in range(4):
                x, y = 1268 + i * 7.0, 476 + j * 8.0
                x, y = 1270 + (x - 1270) * ca - (y - 487) * sa, 487 + (x - 1270) * sa + (y - 487) * ca
                kb.box((0.8 * MM, 0.75 * MM, 0.75 * MM), L(x, y, -fw - t + 0.15 * MM), (math.radians(45), 0.0, 0.0))
        parts.append(kb.obj("knurl"))
    for o in parts:
        paint(o, solid(ANOD, 1.0))
    rel = bl.join(parts, "release")
    bl.set_origin(rel, L(1270, 487, -fw))
    return rel


def build(hi):
    return {
        "p17_frame": build_frame(hi),
        "p17_spring": build_spring(hi),
        "p17_rail": build_rail(hi),
        "p17_slide": build_slide(hi),
        "p17_mag": build_mag(hi),
        "p17_trigger": build_trigger(hi),
        "p17_stop": build_stop(hi),
        "p17_release": build_release(hi),
    }


# ------------------------------------------------------------------ colour, bake, export
def gun_material(o, name, photo_png):
    """The photo projected from the left (as gun.py does) on the faces turned to the gun's
    left, weighted by the vertex colours' alpha; the vertex colour (a finish, with a little
    noise) everywhere else."""
    mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.6

    def mathn(op, a, b=0.0):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                nt.links.new(v, n.inputs[i])
        return n.outputs[0]
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    u = mathn("DIVIDE", mathn("SUBTRACT", ph.X0, mathn("DIVIDE", sep.outputs["Y"], ph.K)), ph.W)
    v = mathn("SUBTRACT", 1.0, mathn("DIVIDE", mathn("SUBTRACT", ph.Y0, mathn("DIVIDE", sep.outputs["Z"], ph.K)), ph.H))
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new(u, comb.inputs["X"])
    nt.links.new(v, comb.inputs["Y"])
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(photo_png)
    tex.extension = "EXTEND"
    tex.interpolation = "Cubic"
    nt.links.new(comb.outputs[0], tex.inputs["Vector"])
    att = nt.nodes.new("ShaderNodeAttribute")
    att.attribute_name = "col"
    ns = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Normal"], ns.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.interpolation_type = "SMOOTHSTEP"
    nt.links.new(mathn("MULTIPLY", ns.outputs["X"], -1.0), mr.inputs["Value"])
    mr.inputs["From Min"].default_value = 0.25
    mr.inputs["From Max"].default_value = 0.7
    # alpha 0..1: that much of the photo on the faces turned left; 1..2: on the faces turned
    # right as well (the grip: its right side mirrors the left)
    mr2 = nt.nodes.new("ShaderNodeMapRange")
    mr2.interpolation_type = "SMOOTHSTEP"
    nt.links.new(ns.outputs["X"], mr2.inputs["Value"])
    mr2.inputs["From Min"].default_value = 0.25
    mr2.inputs["From Max"].default_value = 0.7
    a1 = mathn("MINIMUM", att.outputs["Alpha"], 1.0)
    a2 = mathn("MAXIMUM", mathn("SUBTRACT", att.outputs["Alpha"], 1.0), 0.0)
    w = mathn("ADD", mathn("MULTIPLY", mr.outputs[0], a1), mathn("MULTIPLY", mr2.outputs[0], mathn("MINIMUM", a2, 1.0)))
    noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 260.0
    noi.inputs["Detail"].default_value = 6.0
    nt.links.new(geo.outputs["Position"], noi.inputs["Vector"])
    var = mathn("ADD", 0.86, mathn("MULTIPLY", noi.outputs["Fac"], 0.28))
    base = nt.nodes.new("ShaderNodeMix")
    base.data_type = "RGBA"
    base.blend_type = "MULTIPLY"
    base.inputs["Factor"].default_value = 1.0
    nt.links.new(att.outputs["Color"], base.inputs[6])
    vc = nt.nodes.new("ShaderNodeCombineXYZ")
    for ch in ("X", "Y", "Z"):
        nt.links.new(var, vc.inputs[ch])
    nt.links.new(vc.outputs[0], base.inputs[7])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(w, mix.inputs["Factor"])
    nt.links.new(base.outputs[2], mix.inputs[6])
    nt.links.new(tex.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def stand_mag(o):
    """The magazine's mesh turned upright about its origin (its axis along local +Z): the
    game turns its node back by the rake, so the reload slides it along its own Y."""
    o.data.transform(Matrix.Rotation(RAKE, 4, "X"))


def shapes(out_dir):
    """Quick look at the game meshes (no bake): side, other side, top, front, three-quarter."""
    bl.reset()
    lo = build(False)
    for n, o in lo.items():
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, SMOOTH.get(n, 35))
        mat = bpy.data.materials.new(n)
        nt = mat.node_tree
        att = nt.nodes.new("ShaderNodeAttribute")
        att.attribute_name = "col"
        g = nt.nodes.new("ShaderNodeGamma")
        g.inputs[1].default_value = 0.45
        nt.links.new(att.outputs["Color"], g.inputs[0])
        nt.links.new(g.outputs[0], nt.nodes.get("Principled BSDF").inputs["Base Color"])
        o.data.materials.clear()
        o.data.materials.append(mat)
    print("tris:", ", ".join("%s %d" % (n, tris(o)) for n, o in lo.items()), "total", sum(tris(o) for o in lo.values()))
    os.makedirs(out_dir, exist_ok=True)
    objs = list(lo.values())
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
    tgt.location = ctr
    tc = cam.constraints.new("TRACK_TO")
    tc.target = tgt
    tc.track_axis = "TRACK_NEGATIVE_Z"
    tc.up_axis = "UP_Y"
    views = {"left": ((-1, 0.0001, 0.0001), 0.24, (900, 700)), "right": ((1, 0.0001, 0.0001), 0.24, (900, 700)),
             "top": ((0.0001, 0.0001, 1), 0.24, (900, 300)), "front": ((0.0001, 1, 0.0001), 0.17, (500, 700)),
             "rear": ((0.0001, -1, 0.0001), 0.17, (500, 700)), "q": ((-0.75, 0.55, 0.45), 0.26, (900, 700)),
             "qr": ((0.7, -0.5, 0.5), 0.26, (900, 700)),
             "bottom": ((0.0001, 0.0001, -1), 0.24, (900, 400)),
             "grip_lr": ((-0.6, -0.55, -0.25), 0.13, (700, 700)), "grip_rf": ((0.6, 0.6, -0.3), 0.13, (700, 700)),
             "grip_rr": ((0.55, -0.6, 0.05), 0.13, (700, 700)), "tang": ((0.25, -1.0, -0.35), 0.08, (700, 600))}
    gc = Vector(L(1480, 690))
    if os.environ.get("HIDEMAG"):
        lo["p17_mag"].hide_render = True
    only = os.environ.get("VIEWS")
    for name, (d, scale, res) in views.items():
        if only and name not in only.split(","):
            continue
        cam.data.ortho_scale = scale
        sc.render.resolution_x, sc.render.resolution_y = res
        t = gc if name.startswith("grip") else (Vector(L(1700, 300)) if name == "tang" else ctr)
        tgt.location = t
        cam.location = t + Vector(d).normalized() * 0.6
        if name in ("top", "bottom"):            # straight down (or up), the muzzle to the left
            tc.mute = True
            cam.rotation_euler = (0.0, 0.0, -math.pi / 2) if name == "top" else (math.pi, 0.0, -math.pi / 2)
        else:
            tc.mute = False
            tc.up_axis = "UP_Y"
        sc.render.filepath = os.path.join(out_dir, "shape_%s.png" % name)
        bpy.ops.render.render(write_still=True)


SMOOTH = {"p17_slide": 14.0}        # auto-smooth angles (the fins' facets stay crisp)


def bake_normal_multi(low, highs, size, cage=0.002, samples=8):
    """A tangent-space normal bake of several detail objects at once onto `low` (as bl.bake
    does with one), into a new image that is NOT wired into the material."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    img = bpy.data.images.new("%s_normal_b" % low.name, size, size, is_data=True)
    nt = low.data.materials[0].node_tree
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = img
    nt.nodes.active = n
    bl._active(low)
    for h in highs:
        h.select_set(True)
    bl._active_keep(low)
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.cage_extrusion = cage
    bpy.ops.object.bake(type="NORMAL", margin=8)
    nt.nodes.remove(n)
    return img


def reflect_dimples(nimg_a, nimg_b):
    """Domes -> dimples: A is the normal map baked without the domes, B with them; a dimple is
    a dome turned inside out, so its tangent-space normal is B's reflected about A's
    (2A - B), renormalised. Written into A."""
    n = len(nimg_a.pixels)
    a = np.array(nimg_a.pixels[:]).reshape(-1, 4)
    b = np.array(nimg_b.pixels[:]).reshape(-1, 4)
    va = a[:, :3] * 2.0 - 1.0
    vb = b[:, :3] * 2.0 - 1.0
    vc = 2.0 * va - vb
    vc[:, 2] = np.maximum(vc[:, 2], 0.05)
    vc /= np.linalg.norm(vc, axis=1, keepdims=True)
    a[:, :3] = vc * 0.5 + 0.5
    nimg_a.pixels[:] = a.ravel()
    assert len(nimg_a.pixels) == n


def run(sizes, preview=None):
    bl.reset()
    hi = build(True)
    dimples = None
    if isinstance(hi["p17_frame"], tuple):
        hi["p17_frame"], dimples = hi["p17_frame"]
    for n, o in hi.items():
        o.name = n + "_hi"
    lo = build(False)
    for n, o in lo.items():
        o.name = n
        o.data.name = n
    extra = [dimples] if dimples else []
    for o in list(hi.values()) + list(lo.values()) + extra:
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for n in lo:
        bl.smooth(hi[n], SMOOTH.get(n, 35))
        bl.smooth(lo[n], SMOOTH.get(n, 35))
    if dimples:
        bl.smooth(dimples, 35)
        dimples.hide_render = True
    tmp = os.environ.get("BL_TMP", "/tmp/p17_build")
    os.makedirs(tmp, exist_ok=True)
    sharp = os.path.join(tmp, "p17_sharp.png")
    photo.save(ph.filled(), sharp)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    print("open edges:", ", ".join("%s %d (detail %d)" % (n, open_edges(lo[n]), open_edges(hi[n])) for n in lo))
    for n, o in lo.items():
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        gun_material(o, n, sharp)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=32)
        hi[n].hide_render = False
        if n == "p17_frame" and dimples:
            dimples.hide_render = False        # (the same detail copy, plus the domes)
            nb = bake_normal_multi(o, [hi[n], dimples], size)
            dimples.hide_render = True
        na = bl.bake(o, "NORMAL", size, high=hi[n], cage=0.002, samples=8)
        if n == "p17_frame" and dimples:
            reflect_dimples(na, nb)
        for h in others:
            h.hide_render = False
        na.filepath_raw = os.path.join(tmp, n + "_normal.png")
        na.file_format = "PNG"
        na.save()
        na.pack()
        col = bl.bake(o, "DIFFUSE", size, samples=8)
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
    if dimples:
        bl._drop(dimples)
    stand_mag(lo["p17_mag"])
    for o in lo.values():         # (the bake's colour attribute isn't needed in the game)
        a = o.data.color_attributes.get("col")
        if a:
            o.data.color_attributes.remove(a)
    bl.export(list(lo.values()), "p17")
    return lo


if __name__ == "__main__":
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    else:
        run({"p17_frame": 1024, "p17_slide": 1024, "p17_rail": 512, "p17_mag": 512,
             "p17_trigger": 256, "p17_stop": 256, "p17_release": 256, "p17_spring": 128})
