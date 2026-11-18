"""
The .357 snub ("revolver", DEFS ".357 REVOLVER"): a Taurus 856, the six-shot small-frame
double-action snub-nose (Taurus, Bainbridge GA / Brazil), matte stainless, 2-inch barrel,
laminated wood grip. (The 856 is chambered in .38 Special +P; the game calls it a .357. The
photo this model was traced from reads "856" on the frame.)

References (looked at, nothing shipped from them except the side photo already in the game):
  - ref/snub357.webp: the right side, muzzle right (studio photo, 1350 px; 0.177 mm/px: its
    938 px muzzle-to-butt = the real 166 mm). Its colour is projected onto the gun's right side.
  - Taurus spec sheet (taurususa.com, 856 matte stainless 2"): length 6.55" (166 mm), height
    4.80" (122 mm; this taller wood grip makes the photo's gun 129 mm), width 1.41" (35.8 mm:
    the cylinder), barrel 2", 6 rounds, 22 oz.
  - video frames (i.ytimg.com) of: EuPiMW6AS7c, yxt6lPPJADU, _fqd1XXlVl4, QGslgkOBekY and ia6nVf0QW2c
    (856 Executive Grade: the left side, the cylinder release thumbpiece), c311ODDvsU4,
    XJ3JaWcCjRI (front three-quarter: the cylinder's front face, the flutes, the shroud),
    94XBb34eFQs (two 856s from the left and above: the latch's place, the top strap, the
    ejector rod's channel open down the left of the shroud with the rod's head near the muzzle),
    2Rn4cvbANdU, WJo4r1S9tSI and isQjzFVv-Og (disassembly: the frame without its crane and
    cylinder, the crane on its own, the side plate, the hammer and trigger), T1Hg7X9pVdc
    (the left side close up: the latch, the frame's shoulders), g20lV3cgAvc and wq_S1qu7fR0
    (the cylinder swung out: the crane arm, the extractor star, the short ejector rod),
    UTE7EohzOrA (stainless with wood, left three-quarter), L4GbHZLNmLY, HKwpW7JTSE4 (wood grips
    off the gun: their thickness and the escutcheons on both sides);
  - Wikimedia Commons (looked at only): File:Taurus_856_Executive_Grade_Left.jpg (the left
    side, the latch's place), File:Taurus_Model_85.jpg (the small frame's proportions).

Real dimensions modelled (mm):
  cylinder 35.8 dia (the gun's widest part) x 40.7 long, turned (a lathe profile): the rear
    edge radiused 1.0, the front edge chamfered 1.5; six chambers 9.65 dia on a 24.0 circle,
    six flutes (4.3 radius, 2.9 deep) from the front face 27.8 back, ball ended, the six stop
    notches (3.4 wide) near the rear; its outer surface shaded with true radial normals; the extractor star 26 across,
    1.6 thick, recessed in the rear face; 2.4 between the cylinder's rear face and the recoil
    shield (the cartridge rims sit there).
  frame 26 wide at the side plates and the recoil shield, 16 at its front face round the barrel
    shank (its front corners rounded into the sides in plan), the top strap 15.2 wide x 5.1
    thick over the cylinder with a 2.6 x 1.1 rear sight groove along it, the frame's top
    corners rounded 5.5, the back of the frame behind the hammer 26 tapering to 23.6 and
    rounded 5.5 over the top; the hammer slot 9.2 wide. The frame is one forging with the
    trigger guard: over the last 3.9 mm above the guard its sides round in (a quarter ellipse)
    to a floor 10.4 wide, then narrow onto the guard's 7 mm, fore and aft and over the guard's
    opening; only the trigger's slot (7.5 wide) opens up through the floor. Behind the guard
    the frame keeps its width where the wood grip covers it.
  the window round the cylinder 37 tall, its corners rounded 1.8; its rear edge on the sides is
    the recoil shield's curve (photo px 735 at the top, 753 at the axis, 740 at the bottom),
    the frame turning in from it 2.2 mm toward the shield's face; the cylinder stop stands
    1.2 out of the window's floor under the bottom notch, the hand's tip shows in its slot
    (2.6 x 7) at the lower right of the shield's face.
  barrel and full ejector shroud 16.8 wide: round on top (8.4 radius, 1 mm over the bore line),
    flat sides, the bottom corners rounded 5; 27.9 tall at the muzzle; 9 mm bore, crowned.
  front sight: a black serrated ramp 3.2 wide, pinned.
  trigger guard 7.0 wide, fully rounded; trigger 7.0 wide, smooth, its face rounded.
  hammer: body 6.4 wide, spur 8.4 wide, checkered on top.
  cylinder release latch (left side, behind the window, its middle 4.9 below the axis): a
    teardrop paddle 17 long x 8 tall, its long axis rising 12 deg to the rear, 3.0 proud, its
    edges rounded 1.0; the round slotted head (5 dia) of its screw in the narrow front end, the
    broad rear end checkered (QGslgkOBekY, Commons File:Taurus_856_Executive_Grade_Left.jpg).
  grip: laminated wood, 27.6 wide where it meets the frame, 34 across the belly, the front
    strap and back rounded, a finger groove under the guard, brass escutcheons both sides.
  ejector rod 5.4 dia, knurled head 7.2 dia seated near the muzzle in a channel along the shroud,
    open down its left side (the rod swings out through it); its stroke about 19 (an estimate).

    python3 tools/blender/snub357.py [--shapes out_dir]
-> assets/models/snub357.glb. Model origin = mirrored photo px (750, 219) (as in the game's
   builder: z = 0 near the back of the cylinder), Y up, the muzzle toward -Z:
   r357_body     frame, top strap, barrel and shroud, front sight, trigger guard (fixed)
   r357_grip     the wood grip (fixed; its own mesh so the game gives it a wood finish)
   r357_hammer   THE HAMMER (the rig's bolt). Origin at its pivot pin (px 826, 228); it cocks
                 by turning about X (the spur back and down, about 0.6 rad)
   r357_trigger  the trigger. Origin at its pin (px 690, 372); turns about X (the blade back,
                 about 0.3 rad for a full double-action pull)
   r357_latch    the cylinder release thumbpiece on the frame's left. Origin on the frame's left
                 face at its middle (px 812, 256, X -13 mm); slides forward (Godot -Z) 3 mm to
                 free the crane
   r357_crane    the crane (yoke): the hinge tube, the arm in front of the cylinder, the arbor
                 the cylinder turns on, and the lower-left part of the frame's front it forms.
                 Origin on its hinge axis (px 495, 300, X -10.5 mm), the axis along the bore:
                 it swings out to the left about Z (about 1.5 rad)
   r357_cyl      the cylinder. Origin at its centre (px 613, 228) on its axis: it spins about Z
                 (60 deg a shot)
   r357_ejector  the extractor star and the ejector rod, same origin: it slides back along +Z
                 (Godot) about 19 mm to lift the empties out
   r357_loader   a twist-knob speedloader's body (black polymer), with the post in front that
                 bears on the extractor star. Origin on its axis at the plane its cartridges'
                 rims sit in (the cartridges, the game's own, point along -Z)
   r357_knob     its knob (HKS pattern), behind the body, same origin: it turns about Z (a
                 quarter turn clockwise, seen from behind) to let the rounds go
Colour: the photo projected onto faces turned to the gun's right (frame, barrel) and onto both
sides of the wood (not into the window: its edges and insides are a shaded finish, so the
photo's light window edge draws no line round the cylinder); a procedural finish (vertex colours with noise: streaked along the gun for the
brushed stainless, a grain down the grip for the wood) elsewhere, times baked
ambient occlusion; the detailed copy's checkering, serrations, knurling and edges baked into the
normal maps.
"""
import math
import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
import bmesh
import photo
from mathutils import Matrix, Vector

bpy = bl.bpy
HERE = os.path.dirname(os.path.abspath(__file__))
K = 0.000177                       # m per photo px
X0, Y0 = 750.0, 219.0              # mirrored photo px of the model origin
ph = photo.Photo(os.path.join(HERE, "ref", "snub357.webp"), K, X0, Y0,
                 mirror=True, bg_thresh=0.94, hole_min=3000)
MM = 0.001

BORE = 160.0                       # photo row of the bore
AXIS = 228.0                       # photo row of the cylinder's axis
CYL_F, CYL_B = 498.0, 728.0        # the cylinder's front and rear faces (photo px)
CYL_C = (CYL_F + CYL_B) / 2        # 613: its centre, the cylinder's origin
CL = (CYL_B - CYL_F) * K           # 40.7 mm
CR = 17.9 * MM                     # 35.8 mm diameter
CHR = 12.0 * MM                    # the chambers' circle radius (the top one on the bore)
CH_R = 4.825 * MM                  # chamber radius
SHIELD = 742.0                     # the recoil shield's face
WIN_F = 490.0                      # the window's front edge (the frame's front section)
FW = 13.0 * MM                     # frame half width
PIVOT_PX = (495.0, 300.0)          # the crane's hinge axis, at X = PIVOT_X
PIVOT_X = -10.5 * MM
HAMMER_PIV = (826.0, 228.0)
TRIG_PIV = (690.0, 372.0)
LATCH_C = (812.0, 256.0)          # the latch's middle (4.9 mm below the axis, as the left-side photos show)
LATCH_TILT = math.radians(12.0)    # its long axis rises toward the rear
ROD_HEAD = (206.0, 232.0)          # the ejector rod's knurled head (photo px, front to back), near the muzzle
STROKE = 19.0 * MM

GRIP = [[982, 262], [910, 320], [840, 395], [798, 450], [794, 482], [876, 500], [895, 520], [906, 540], [910, 580], [909, 612],
        [920, 650], [925, 690], [923, 720], [937, 760], [944, 800], [960, 815], [1005, 815], [1049, 782], [1082, 760], [1101, 740],
        [1120, 700], [1130, 650], [1130, 610], [1125, 570], [1115, 525], [1101, 495], [1082, 458], [1057, 420], [1027, 380],
        [1000, 340], [988, 300]]
TRIG = [(624, 392), (714, 392), (708, 470), (684, 508), (640, 520), (620, 510)]
# above this line (the top strap's back, the hammer, behind it) is not the frame
FRAME_BACK = [(784, 84), (905, 84), (905, 236), (888, 233), (862, 218), (838, 194), (818, 160), (801, 128), (788, 100)]
HAMMER = [(797, 129), (805, 124), (814, 135), (826, 140), (846, 133), (866, 124), (880, 125), (887, 131), (881, 140),
          (862, 147), (848, 156), (840, 172), (842, 200), (850, 228), (846, 254), (828, 266), (808, 258), (800, 236),
          (806, 205), (810, 175)]

# finishes (linear RGB; alpha = the photo: 0 none, 0.5 on faces turned to the right, 1 both sides)
STAINLESS = (0.40, 0.40, 0.41)
POLISHED = (0.52, 0.52, 0.53)
WOOD = (0.085, 0.048, 0.03)
BLACK = (0.018, 0.018, 0.02)
DARK = (0.05, 0.05, 0.052)         # inside the bores

rgb = ph.img
wood = ph.mask & ((rgb[..., 0] - rgb[..., 2]) > 0.05) & ph.region(poly=[(x + 0.0, y + 0.0) for x, y in GRIP])
wood = ndimage.binary_closing(wood, iterations=4)
wood = ndimage.binary_fill_holes(wood) | (ph.mask & ph.region(poly=[(x + 0.0, y + 0.0) for x, y in GRIP]))
_jl = np.zeros_like(wood)                                     # the line where the wood meets the frame
for (xa, ya), (xb, yb) in zip(GRIP[:5], GRIP[1:5]):
    from skimage import draw as _draw
    rr, cc = _draw.line(ya, xa, yb, xb)
    _jl[rr, cc] = True
wood_core = wood & ~ndimage.binary_dilation(_jl, iterations=8)   # (the frame runs on 8 px under the wood there)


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


def side(name, px_pts, x0, x1):
    """A side outline given in photo px, from X = x0 to x1."""
    return prism(name, [(Y(x), Z(y)) for x, y in px_pts], x0, x1, "x")


def hull(name, pts):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    r = bmesh.ops.convex_hull(bm, input=vs)
    junk = list({g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk:
        bmesh.ops.delete(bm, geom=junk, context="VERTS")
    return _obj(name, bm)


def inter(o, other, keep=False):
    bpy.context.view_layer.update()
    m = o.modifiers.new("and", "BOOLEAN")
    m.object = other
    m.operation = "INTERSECT"
    m.solver = "EXACT"
    bl.apply(o, m)
    if not keep:
        bl._drop(other)
    return o


def dup(o, name):
    c = o.copy()
    c.data = o.data.copy()
    c.name = name
    bpy.context.collection.objects.link(c)
    return c


def rounded(cx, cy, hw, hd, r, n=4):
    """A rounded rectangle [(x, y)] centred on (cx, cy), half sizes hw x hd, corner radius r."""
    out = []
    for qx, qy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + qx * (hw - r), cy + qy * (hd - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            out.append((ox + math.cos(a) * r, oy + math.sin(a) * r))
    return out


def circle(cx, cy, r, n=16, a0=0.0):
    return [(cx + math.cos(a0 + math.tau * k / n) * r, cy + math.sin(a0 + math.tau * k / n) * r) for k in range(n)]


def ycyl(name, r, y0, y1, x=0.0, z=0.0, verts=16):
    """A cylinder along the gun (Blender Y) from y0 to y1 (metres)."""
    return bl.cyl(name, r, abs(y1 - y0), loc=(x, (y0 + y1) / 2, z), rot=(math.pi / 2, 0, 0), verts=verts)


def tube(name, r, px0, px1, py, x=0.0, verts=16):
    """A cylinder along the gun between photo px0..px1 at row py."""
    return ycyl(name, r, Y(px0), Y(px1), x, Z(py), verts)


def xcyl(name, r, depth, loc, verts=16):
    """A cylinder across the gun (along X)."""
    return bl.cyl(name, r, depth, loc=loc, rot=(0, math.pi / 2, 0), verts=verts)


def cone_y(name, r0, r1, y0, y1, x=0.0, z=0.0, verts=32):
    """A frustum along Y: radius r0 at y0, r1 at y1."""
    bm = bmesh.new()
    a = [bm.verts.new((x + math.cos(math.tau * k / verts) * r0, y0, z + math.sin(math.tau * k / verts) * r0)) for k in range(verts)]
    b = [bm.verts.new((x + math.cos(math.tau * k / verts) * r1, y1, z + math.sin(math.tau * k / verts) * r1)) for k in range(verts)]
    bm.faces.new(a)
    bm.faces.new(b)
    for k in range(verts):
        j = (k + 1) % verts
        bm.faces.new((a[k], a[j], b[j], b[k]))
    return _obj(name, bm)


def paint(o, fn):
    """Colours per face corner (attribute 'col', RGBA: the finish, and the photo's mode) from
    fn(world position) -> (r, g, b, a), or one constant colour."""
    me = o.data
    a = me.color_attributes.get("col") or me.color_attributes.new("col", "FLOAT_COLOR", "CORNER")
    mw = o.matrix_world
    cache = {}
    for i, lp in enumerate(me.loops):
        if callable(fn):
            vi = lp.vertex_index
            if vi not in cache:
                cache[vi] = fn(mw @ me.vertices[vi].co)
            c = cache[vi]
        else:
            c = fn
        a.data[i].color = c if len(c) == 4 else (*c, 1.0)
    return o


def paint_faces(o, test, colour):
    """Repaint whole faces (every corner) where test(world centre, world normal) holds."""
    me = o.data
    a = me.color_attributes.get("col")
    mw = o.matrix_world
    m3 = mw.to_3x3()
    for f in me.polygons:
        if test(mw @ f.center, (m3 @ f.normal).normalized()):
            for li in f.loop_indices:
                a.data[li].color = colour
    return o


def clean(o, dist=2e-6):
    """Drop what the booleans leave behind: doubled vertices, zero-area slivers, loose bits."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=dist)
    loose = [e for e in bm.edges if not e.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context="EDGES")
    lv = [v for v in bm.verts if not v.link_faces]
    if lv:
        bmesh.ops.delete(bm, geom=lv, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    o.data.validate()
    return o


def radial_normals(o, r, tol=0.06 * MM):
    """Shade the cylinder's outer surface as the true cylinder it is: every corner of a face
    lying on radius r (about the object's own Y axis, its origin on the axis) gets the radial
    normal, so the long faces the flutes and notches leave behind shade smoothly however
    they are triangulated. (Applies the object's modifiers first.)"""
    bl._active(o)
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    me = o.data
    cn = [Vector(n.vector) for n in me.corner_normals]
    hits = 0
    for f in me.polygons:
        vs = [me.vertices[i].co for i in f.vertices]
        if all(abs(math.hypot(v.x, v.z) - r) < tol for v in vs):
            hits += 1
            for li in f.loop_indices:
                v = me.vertices[me.loops[li].vertex_index].co
                cn[li] = Vector((v.x, 0.0, v.z)).normalized()
    me.normals_split_custom_set(cn)
    return hits


def fillet(pts, corners, r):
    """The polygon [(x, y)] with the vertices at the indices `corners` rounded to radius r."""
    out = []
    n = len(pts)
    for i, p in enumerate(pts):
        if i not in corners:
            out.append(p)
            continue
        a, b = Vector(pts[i - 1]) - Vector(p), Vector(pts[(i + 1) % n]) - Vector(p)
        a.normalize()
        b.normalize()
        th = a.angle(b) / 2.0
        t = r / math.tan(th)
        c = Vector(p) + (a + b).normalized() * (r / math.sin(th))
        t1, t2 = Vector(p) + a * t, Vector(p) + b * t
        a1, a2 = math.atan2(t1.y - c.y, t1.x - c.x), math.atan2(t2.y - c.y, t2.x - c.x)
        da = (a2 - a1 + math.pi) % math.tau - math.pi
        for k in range(7):
            ang = a1 + da * k / 6
            out.append((c.x + math.cos(ang) * r, c.y + math.sin(ang) * r))
    return out


def fin(c, photo_mode=0.0):
    return (*c, photo_mode)


class Bits:
    """Many small bits (grooves, knurls) in one mesh, built straight in bmesh."""

    def __init__(self):
        self.bm = bmesh.new()

    def box(self, size, loc, rot=(0.0, 0.0, 0.0)):
        from mathutils import Euler
        m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)

    def obj(self, name):
        return _obj(name, self.bm)


# ------------------------------------------------------------------ the frame
TOP_EDGE = [(380, 107), (404, 106), (412, 105), (436, 101), (460, 94.5), (783, 94.5), (788, 100), (801, 128), (818, 160),
            (838, 194), (862, 216), (888, 232), (905, 237), (950, 248), (985, 258), (1020, 270)]


def top_round(r=5.5 * MM, hw=FW, n=8):
    """A solid under the frame's top edge (TOP_EDGE, photo px) whose top corners are rounded
    r (measured down from the edge): intersected with the frame it crowns the top strap and
    rounds the frame's shoulders and the back over the grip."""
    bm = bmesh.new()
    sec = [(hw, -0.12), (hw, -r)]
    for k in range(1, n):
        a = math.radians(90.0 * k / n)
        sec.append((hw - r + math.cos(a) * r, -r + math.sin(a) * r))
    sec += [(-x, z) for x, z in reversed(sec)]
    rings = []
    for px, py in TOP_EDGE:
        rings.append([bm.verts.new((x, Y(px), Z(py) + h + 0.25 * MM)) for x, h in sec])
    for a, c in zip(rings, rings[1:]):
        m = len(a)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], c[j], c[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj("top_round", bm)


def frame_plan():
    """The frame's plan (X, Y): its front face (under the barrel's shank) 16 wide and rounded
    into the sides, 26 from the window back, the back of the frame narrowing to 23.6."""
    hw = [(401, 7.4), (403, 8.4), (406, 9.1), (411, 9.7), (420, 10.4), (435, 11.4), (450, 12.2), (470, 12.8), (490, 13.0),
          (900, 13.0), (950, 12.4), (1005, 11.8)]
    right = [(w * MM, Y(px)) for px, w in hw]
    return right + [(-x, y) for x, y in reversed(right)]


# the frame's lower edge (photo px, row): the top of the trigger guard's opening, and the guard's
# joints fore and aft; the frame narrows into the guard above it
B_EDGE = [(370, 404), (480, 404), (520, 402), (560, 398), (600, 390), (650, 386), (700, 386), (730, 392), (760, 400), (790, 404)]


def wood_front(py):
    """The wood grip's front edge (photo px) at row py: where the frame behind it keeps its
    full width (the wood covers it)."""
    gy, gx = [p[1] for p in GRIP[:5]][::-1], [p[0] for p in GRIP[:5]][::-1]
    return float(np.interp(py, gy, gx))


def frame_low_section(n=6):
    """A loft along the gun whose section is the frame's full width down to 4 mm over its lower
    edge (B_EDGE), then rounds in (a quarter ellipse) to a floor 10.4 wide at the edge and
    narrows on to the guard's 7 mm below it: intersected with the frame it shapes the frame's
    lower section into the trigger guard, as the forging is, with no step. Behind the wood's
    front edge (under the grip) the frame keeps its full width."""
    bm = bmesh.new()
    rings = []
    bx, bz = zip(*B_EDGE)
    for px in list(range(365, 776, 8)) + list(range(776, 832, 4)) + list(range(832, 1017, 12)):
        b = float(np.interp(px, bx, bz))
        hb, hg = 5.2 * MM, 3.5 * MM
        zt, zb = Z(b - 22), Z(b)
        sec = [(FW + 0.5 * MM, Z(20))]
        for k in range(n + 1):
            a = (math.pi / 2) * k / n
            sec.append((hb + (FW - hb) * math.cos(a), zt - (zt - zb) * math.sin(a)))
        sec += [(hg, Z(b + 8 + (540.0 - b - 8) * k / 8)) for k in range(9)] + [(hg, Z(660))]   # (a fixed count: the rings join)
        out = []
        for x, z in sec:
            py = Y0 - z / K
            f = _sm(wood_front(py) - 16.0, wood_front(py) - 1.0, px)
            out.append((x + f * (FW + 0.5 * MM - x), z))
        full = out + [(-x, z) for x, z in reversed(out)]
        rings.append([bm.verts.new((x, Y(px), z)) for x, z in full])
    for r0, r1 in zip(rings, rings[1:]):
        m = len(r0)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    return _obj("low_section", bm)


WIN_T, WIN_B = 123.0, 333.0        # the window's top and bottom (photo rows)


def shield_arc(py):
    """The window's rear edge on the frame's sides (photo px at row py): the recoil shield's
    curve, through (735, 123), (753, 228), (740, 333)."""
    t = (py - AXIS) / 105.0
    return 753.0 + 2.5 * t - 15.5 * t * t


def window_pts(rear, r=10.0, step=7.0):
    """The window's side outline (photo px): its front edge at WIN_F, its rear edge rear(row),
    the four corners rounded r px."""
    rows = [WIN_T] + list(np.arange(WIN_T + 1.5 * r, WIN_B - 1.5 * r, step)) + [WIN_B]   # (room for the corners' arcs)
    pts = [(WIN_F, WIN_T)] + [(rear(py), py) for py in rows] + [(WIN_F, WIN_B)]
    return fillet(pts, {0, 1, len(pts) - 2, len(pts) - 1}, r)


def relief(sx):
    """The recoil shield's flank, one side: the frame's side face ends on the curved edge
    (shield_arc) and turns in toward the shield's face (SHIELD) 2.2 mm in: a loft from the
    window's outline at the face (x = FW + 1) to the plain window (x = FW - 2.2)."""
    outer = window_pts(shield_arc)
    inner = window_pts(lambda py: min(shield_arc(py), SHIELD))
    bm = bmesh.new()
    xs = (sx * (FW + 1.0 * MM), sx * (FW - 2.2 * MM))
    rings = [[bm.verts.new((x, Y(px), Z(py))) for px, py in poly] for x, poly in zip(xs, (outer, inner))]
    m = len(outer)
    for k in range(m):
        j = (k + 1) % m
        bm.faces.new((rings[0][k], rings[0][j], rings[1][j], rings[1][k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[1])))
    return _obj("relief", bm)


def in_window(p, pad=3.0):
    px, py = X0 - p.y / K, Y0 - p.z / K
    return WIN_F - pad < px < shield_arc(min(max(py, WIN_T), WIN_B)) + pad and WIN_T + 1.0 < py < WIN_B + pad


def build_frame(hi):
    """The frame from its front face back past the hammer: the barrel's seat, the window
    round the cylinder, the top strap, the recoil shield, the side plates, its lower section
    narrowing into the trigger guard. Returns the frame and the crane's foot (the part of the
    frame's front the crane forms)."""
    bs = 3 if hi else 1
    region = [(404, 84), (1000, 84), (1000, 520), (404, 520)]
    # (below the guard's top the guard is its own round part; the trigger is its own part)
    minus = wood_core | ph.region(poly=below_edge(8.0)) | ph.region(poly=TRIG) | ph.region(poly=FRAME_BACK)
    out = ph.outline(poly=region, minus=minus, closing=2)
    fr = bl.photo_solid("frame", ph, out, 2 * FW + 0.004)
    inter(fr, prism("plan", frame_plan(), Z(600), Z(40), "z"))
    inter(fr, top_round())
    inter(fr, frame_low_section())
    # the window, its corners rounded; the recoil shield's flanks behind it; the cylinder's bore
    bl.cut(fr, side("window", window_pts(lambda py: min(shield_arc(py), SHIELD)), -0.03, 0.03))
    for sx in (-1, 1):
        bl.cut(fr, relief(sx))
    bl.cut(fr, tube("cyl_bore", CR + 0.5 * MM, WIN_F - 2, SHIELD, AXIS, verts=64 if hi else 40))
    # the top strap: 15.2 wide over the window, its sides straight down to the window
    for sx in (-1, 1):
        bl.cut(fr, bl.box("strap_side", (0.01, (SHIELD - WIN_F - 6) * K, 0.02),
                          loc=(sx * (7.6 * MM + 0.005), Y((SHIELD + WIN_F) / 2), Z(WIN_T) + 0.01 - 0.6 * MM)))
    # the rear sight: a groove down the top strap
    bl.cut(fr, bl.box("groove", (2.6 * MM, (800 - 470) * K, 2.2 * MM), loc=(0, Y(635), Z(94))))
    # the hammer's slot behind the top strap
    bl.cut(fr, side("hslot", [(792, 80), (910, 80), (910, 268), (812, 268), (792, 140)], -4.6 * MM, 4.6 * MM))
    # the firing pin's hole in the recoil shield; the hand's slot (right of the ratchet, low)
    bl.cut(fr, tube("pin", 1.3 * MM, SHIELD - 4, SHIELD + 10, BORE, verts=12))
    bl.cut(fr, bl.box("hand_slot", (2.6 * MM, 3.4 * MM, 7.0 * MM), loc=(4.6 * MM, Y(SHIELD) - 1.6 * MM, Z(AXIS) - 6.0 * MM)))
    # the trigger's slot up through the frame's floor
    bl.cut(fr, side("tslot", [(650, 362), (728, 362), (728, 440), (650, 440)], -3.75 * MM, 3.75 * MM))
    # the ejector rod's channel in the frame's front (the crane carries its left half)
    bl.cut(fr, tube("rodway", 4.2 * MM, 398, WIN_F + 2, AXIS, verts=20 if hi else 12))
    clean(fr)
    bl.bevel(fr, 0.9 * MM if hi else 0.8 * MM, bs, angle=35)
    # the crane's foot: the lower left of the frame's front, below the barrel (its corners
    # rounded, so only a fine seam shows round it)
    foot_pts = fillet([(398, 214), (WIN_F + 1, 214), (WIN_F + 1, 350), (398, 350)], {0, 1, 2, 3}, 9.0)
    foot_box = side("foot_box", foot_pts, -0.02, -0.15 * MM)
    foot = dup(fr, "foot")
    inter(foot, foot_box, keep=True)
    bl.cut(fr, foot_box)
    # the crane's arm, in a slot in the frame's front just ahead of the cylinder
    arm_slot = side("arm_slot", [(480, AXIS - 38.5), (WIN_F + 3, AXIS - 38.5), (WIN_F + 3, 326), (480, 326)], -0.02, 7.0 * MM)
    bl.cut(fr, arm_slot)
    clean(fr)
    clean(foot)
    paint(fr, fin(STAINLESS, 0.5))
    paint(foot, fin(STAINLESS, 0.0))
    shade = fin(tuple(c * 0.32 for c in STAINLESS), 0.0)
    # the window's edges and insides, the slots: in shadow, no photo colour (the photo's light
    # window edge would draw a bright line round the cylinder)
    paint_faces(fr, lambda c, n: (in_window(c) and abs(c.x) < FW - 0.12 * MM)
                or (abs(c.x) < 3.8 * MM and Y(728) < c.y < Y(650) and Z(440) < c.z < Z(360))
                or (2.9 * MM < c.x < 6.4 * MM and c.y < Y(SHIELD) + 0.2 * MM and abs(c.z - Z(AXIS) + 6.0 * MM) < 3.6 * MM), shade)
    paint_faces(foot, lambda c, n: in_window(c) and abs(c.x) < FW - 0.12 * MM, shade)
    # the cylinder stop standing up through the window's floor under the bottom chamber's
    # notch, and the hand's tip in its slot in the recoil shield
    stop = bl.box("stop", (3.0 * MM, 2.4 * MM, 2.8 * MM), loc=(0.0, Y(692), Z(AXIS) - CR - 0.7 * MM))
    hand = bl.box("hand", (1.8 * MM, 3.2 * MM, 5.4 * MM), loc=(4.6 * MM, Y(SHIELD) - 1.4 * MM, Z(AXIS) - 6.6 * MM))
    for o in (stop, hand):
        bl.bevel(o, 0.4 * MM, 2 if hi else 1, angle=30)
        paint(o, fin(tuple(c * 0.7 for c in POLISHED), 0.0))
    parts = [fr, stop, hand]
    if hi:   # screws on the right side plate, the escutcheon of the crane screw
        for (sx, sy, r) in ((594, 353, 2.4),):
            ring = xcyl("screw", r * MM, 0.5 * MM, L(sx, sy, FW + 0.05 * MM), verts=20)
            bl.cut(ring, bl.box("slot", (0.002, 0.6 * MM, 2 * r * MM + 0.001), loc=L(sx, sy, FW + 0.2 * MM), rot=(0.6, 0, 0)))
            paint(ring, fin(STAINLESS, 0.5))
            parts.append(ring)
    fr = bl.join(parts, "frame")
    return fr, foot


def below_edge(d):
    """The photo region below the frame's lower edge (B_EDGE) moved down d px, over the guard."""
    pts = [(px, float(np.interp(px, *zip(*B_EDGE))) + d) for px in range(460, 801, 10)]
    return pts + [(800, 600), (460, 600)]


def build_guard(hi):
    """The trigger guard: a bar 7 wide, its edges rounded over, from inside the frame's
    lower edge (the frame narrows down onto it) round the trigger."""
    out = ph.outline(poly=below_edge(-6.0), minus=ph.region(poly=TRIG))
    gd = bl.photo_solid("guard", ph, out, 7.0 * MM)
    bl.bevel(gd, 2.6 * MM, 4 if hi else 2, angle=30)
    paint(gd, fin(STAINLESS, 0.5))
    return gd


# ------------------------------------------------------------------ the barrel
def build_barrel(hi):
    """The barrel over its full ejector shroud: round on top, flat sided, rounded below;
    the bore, the crowned muzzle; the black ramp front sight."""
    bs = 3 if hi else 1
    hw = 8.4 * MM
    top = Z(107)
    cz = top - hw                                  # the crown's centre: 1 mm over the bore
    bot = Z(265)
    rb = 5.0 * MM
    n = 12 if hi else 8
    sec = [(hw * math.cos(math.pi * k / n), cz + hw * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for k in range(5):
        a = math.pi + math.radians(90.0 * k / 4)
        sec.append((-hw + rb + math.cos(a) * rb, bot + rb + math.sin(a) * rb))
    sec += [(-x, z) for x, z in reversed(sec[n + 1:])]
    bar = prism("barrel", sec, Y(410), Y(190), "y")
    # its side outline: the muzzle face, the rounded top corner, the sloped front of the shroud
    outline = [(193, 150), (194, 132), (198, 119), (205, 111), (214, 107), (412, 107), (412, 265), (226, 265), (218, 262),
               (210, 247), (203, 228), (196, 211), (193, 198)]
    inter(bar, side("bar_side", outline, -0.02, 0.02))
    # the bore and the crown (a shallow recess round it)
    bl.cut(bar, tube("bore", 4.5 * MM, 180, 420, BORE, verts=24 if hi else 14))
    bl.cut(bar, cone_y("crown", 4.5 * MM, 6.0 * MM, Y(193 + 9), Y(193) + 0.0005, z=Z(BORE), verts=24 if hi else 14))
    # the ejector rod's channel along the shroud, open down the left side (the rod swings out
    # through it with the crane), closed at the front where the rod's head seats
    bl.cut(bar, tube("rod_ch", 4.1 * MM, ROD_HEAD[0] - 4, 420, AXIS, verts=20 if hi else 12))
    bl.cut(bar, side("rod_slot", [(ROD_HEAD[0] + 6, AXIS - 21.5), (420, AXIS - 21.5), (420, AXIS + 21.5), (ROD_HEAD[0] + 6, AXIS + 21.5)],
                     -0.012, 0.0))
    bl.bevel(bar, 0.6 * MM if hi else 0.5 * MM, bs, angle=35)
    paint(bar, lambda p: fin(DARK, 0.0) if (math.hypot(p.x, p.z - Z(BORE)) < 4.7 * MM and p.y < Y(196))
          or (math.hypot(max(p.x, 0.0), p.z - Z(AXIS)) < 4.3 * MM and p.x < 7.0 * MM) else fin(STAINLESS, 0.5))
    # the barrel's breech end, showing in the window ahead of the cylinder
    br = tube("breech", 6.4 * MM, WIN_F - 6, CYL_F - 3, BORE, verts=24 if hi else 14)
    bl.cut(br, tube("bore", 4.5 * MM, WIN_F - 10, CYL_F, BORE, verts=24 if hi else 14))
    paint(br, fin(STAINLESS, 0.0))
    # the front sight: the photo's ramp, 3.2 wide, rounded over; serrated (detail copy)
    fs = bl.photo_solid("front_sight", ph, ph.outline(box=(200, 80, 316, 109)), 3.2 * MM)
    if hi:
        for k in range(9):
            px = 236 + 7.5 * k
            bl.cut(fs, bl.box("serr", (0.006, 0.5 * MM, 1.0 * MM), loc=L(px, 86 + (k * 7.5) * 0.27), rot=(-0.26, 0, 0)))
    bl.bevel(fs, 0.5 * MM, bs, angle=30)
    base = side("fs_base", [(208, 106), (312, 106), (312, 112), (208, 112)], -2.0 * MM, 2.0 * MM)
    fs = bl.join([fs, base], "front_sight")
    paint(fs, fin(BLACK, 0.0))
    return [bar, br, fs]


# ------------------------------------------------------------------ the grip
def grip_edges():
    """Per photo row: the wood's front (where it meets the frame, then the front strap) and
    its back, smoothed."""
    rows = np.arange(263, 814)
    fr, bk = [], []
    for y in rows:
        w = np.nonzero(wood[y])[0]
        fr.append(w.min() if len(w) else np.nan)
        bk.append(w.max() if len(w) else np.nan)
    fr, bk = np.array(fr, float), np.array(bk, float)
    ok = ~np.isnan(fr)
    fr = np.interp(rows, rows[ok], fr[ok])
    bk = np.interp(rows, rows[ok], bk[ok])
    fr = ndimage.uniform_filter1d(ndimage.median_filter(fr, 7, mode="nearest"), 5, mode="nearest") - 2.0
    bk = ndimage.uniform_filter1d(ndimage.median_filter(bk, 7, mode="nearest"), 5, mode="nearest")
    return rows, fr, bk


def _sm(e0, e1, x):
    q = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return q * q * (3 - 2 * q)


def grip_hw(py, u, depth):
    """Half the grip's width at photo row py, u across its depth (0 front .. 1 back), depth
    the row's front-to-back (m): 13.8 where it meets the frame, 17 across the belly; the
    front strap and the back rounded, the edge against the frame only eased."""
    hmax = 13.8 * MM + 1.2 * MM * _sm(263, 420, py) + 2.0 * MM * _sm(420, 600, py) - 1.0 * MM * _sm(700, 800, py)
    if py > 790:                                   # the butt: rounded off underneath
        hmax *= math.sqrt(max(0.12, 1.0 - ((py - 790.0) / 24.0) ** 2))
    junction = py < 484                            # the front edge here is against the frame
    rf = 1.6 * MM if junction else 0.75 * hmax
    rb = 0.8 * hmax
    p = 2.3
    df, db = u * depth, (1.0 - u) * depth

    def edge(d, r):
        t = 1.0 - min(1.0, d / r)
        return (1.0 - t ** p) ** (1.0 / p)
    taper = (1.0 - 0.10 * _sm(0.5, 1.0, u)) * (1.0 if junction else (0.86 + 0.14 * _sm(0.0, 0.45, u)))
    return hmax * taper * min(edge(df, rf), edge(db, rb))


def build_grip(hi):
    rows, fr, bk = grip_edges()
    step = 6 if hi else 18
    n = 26 if hi else 12
    sel = list(range(0, len(rows), step))
    if sel[-1] != len(rows) - 1:
        sel.append(len(rows) - 1)
    bm = bmesh.new()
    rings = []
    for i in sel:
        py = float(rows[i])
        f, b = fr[i], bk[i]
        depth = (b - f) * K
        ring = []
        us = [(1 - math.cos(math.pi * k / n)) / 2 for k in range(n + 1)]
        for u in us:                                   # the left side, front to back
            ring.append((-max(grip_hw(py, u, depth), 0.25 * MM), Y(f + (b - f) * u), Z(py)))
        for u in reversed(us[1:-1]):                    # the right side, back to front
            ring.append((max(grip_hw(py, u, depth), 0.25 * MM), Y(f + (b - f) * u), Z(py)))
        rings.append([bm.verts.new(p) for p in ring])
    for a, c in zip(rings, rings[1:]):
        m = len(a)
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], c[j], c[k]))
    bm.faces.new(rings[0])
    bm.faces.new(list(reversed(rings[-1])))
    g = _obj("grip", bm)
    paint(g, fin(WOOD, 1.0))
    parts = [g]
    if hi:   # the brass escutcheons (the grip screw's), both sides, a little proud
        for sx in (-1, 1):
            i = int(565 - rows[0])
            u = (1050 - fr[i]) / (bk[i] - fr[i])
            x = grip_hw(565, u, (bk[i] - fr[i]) * K)
            e = xcyl("esc", 2.4 * MM, 1.0 * MM, L(1050, 565, sx * x), verts=20)
            bl.cut(e, xcyl("hole", 1.2 * MM, 3 * MM, L(1050, 565, sx * x), verts=12))
            paint(e, fin(WOOD, 1.0))
            parts.append(e)
    return bl.join(parts, "grip") if len(parts) > 1 else g


# ------------------------------------------------------------------ moving parts
def build_hammer(hi):
    bs = 2 if hi else 1
    body = side("hammer", HAMMER, -3.2 * MM, 3.2 * MM)
    spur = side("spur", [(838, 129), (866, 122), (881, 124), (888, 131), (882, 141), (862, 148), (846, 156), (836, 150)], -4.2 * MM, 4.2 * MM)
    if hi:   # checkering across the spur's top
        for k in range(7):
            px = 842 + 6.5 * k
            bl.cut(spur, bl.box("chk", (0.012, 0.45 * MM, 0.9 * MM), loc=L(px, 126 + 0.12 * k * 6.5), rot=(0.35, 0, 0)))
        for sx in (-1, 0, 1):
            bl.cut(spur, bl.box("chk2", (0.4 * MM, 0.012, 0.8 * MM), loc=(sx * 2.0 * MM, Y(862), Z(124)), rot=(-0.3, 0, 0)))
    bl.bevel(body, 0.7 * MM, bs, angle=30)
    bl.bevel(spur, 0.6 * MM, bs, angle=30)
    h = bl.join([body, spur], "hammer")
    paint(h, fin(POLISHED, 0.0))
    bl.set_origin(h, L(*HAMMER_PIV))
    return h


def build_trigger(hi):
    out = ph.outline(poly=TRIG)
    t = bl.photo_solid("trigger", ph, out, 7.0 * MM)
    stem = side("stem", [(655, 360), (722, 360), (720, 398), (660, 398)], -2.6 * MM, 2.6 * MM)
    bl.bevel(t, 2.0 * MM, 3 if hi else 2, angle=30)
    t = bl.join([t, stem], "trigger")
    paint(t, fin(POLISHED, 0.0))
    bl.set_origin(t, L(*TRIG_PIV))
    return t


def build_latch(hi):
    """The cylinder release on the frame's left, behind the window a little below the axis: a
    teardrop paddle 17 long and 8 tall, its long axis rising 12 deg to the rear, 3 proud of
    the frame with its edges rounded over; the round slotted head (5 dia) of its screw in the
    narrow front end, the broad rear end checkered (the detail copy, baked into the normals)."""
    cx, cy = LATCH_C
    c, s = math.cos(LATCH_TILT), math.sin(LATCH_TILT)
    yc, zc = Y(cx), Z(cy)

    def P(u, v):      # u mm along the latch toward the rear, v mm up across it
        return (yc + (-u * c + v * s) * MM, zc + (u * s + v * c) * MM)
    circ = []
    for (u0, v0, r) in ((-5.4, -0.4, 3.1), (4.5, 0.0, 4.0)):
        circ += [(u0 + math.cos(math.tau * k / 32) * r, v0 + math.sin(math.tau * k / 32) * r) for k in range(32)]
    outline = [P(u, v) for u, v in photo.hull([(round(u, 5), round(v, 5)) for u, v in circ])]
    x_out = -FW - 3.0 * MM
    la = prism("latch", outline, x_out, -FW + 0.3 * MM, "x")
    bl.bevel(la, 1.1 * MM if hi else 1.0 * MM, 3 if hi else 2, angle=30)
    if hi:   # the paddle's checkering: two sets of fine grooves crossing at 90 deg over its
        # broad rear end (each groove clipped to a circle inside the paddle's rounded edge)
        h = math.sqrt(0.5)
        cu, R = 4.3, 3.3
        for sgn in (-1, 1):
            d = (h, sgn * h)                      # the grooves' direction (u, v)
            nrm = (-sgn * h, h)                   # and across them
            y0_, z0_ = P(0.0, 0.0)
            y1_, z1_ = P(*d)
            ang = math.atan2(z1_ - z0_, y1_ - y0_)
            gr = []
            for k in range(-5, 6):
                o = 0.95 * k                      # the line: (cu, 0) + nrm * o + d * t
                if abs(o) >= R - 0.3:
                    continue
                half = math.sqrt(R * R - o * o)
                gy, gz = P(cu + nrm[0] * o, nrm[1] * o)
                gr.append(bl.box("chk", (0.9 * MM, 2 * half * MM, 0.5 * MM), loc=(x_out, gy, gz), rot=(ang, 0, 0)))
            bl.cut(la, bl.cutters(gr))
    # the screw's head, domed a little, its slot across
    by, bz = P(-5.4, -0.4)
    boss = xcyl("boss", 2.5 * MM, 0.8 * MM, (x_out + 0.1 * MM, by, bz), verts=24 if hi else 14)
    bl.bevel(boss, 0.35 * MM, 2 if hi else 1, angle=30)
    if hi:
        bl.cut(boss, bl.box("slot", (0.8 * MM, 0.7 * MM, 6 * MM), loc=(x_out - 0.3 * MM, by, bz), rot=(0.35, 0, 0)))
    la = bl.join([la, boss], "latch")
    paint(la, fin(POLISHED, 0.0))
    bl.set_origin(la, L(cx, cy, -FW))
    return la


def lathe(name, prof, seg, z=0.0):
    """A solid of revolution about the gun's axis line through (X 0, Z z), along Y: the closed
    profile [(radius, y)] turned through `seg` steps."""
    bm = bmesh.new()
    rings = []
    for k in range(seg):
        a = math.tau * k / seg
        rings.append([bm.verts.new((math.cos(a) * r, y, z + math.sin(a) * r)) for r, y in prof])
    m = len(prof)
    for k in range(seg):
        r0, r1 = rings[k], rings[(k + 1) % seg]
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    return _obj(name, bm)


def chamber_xz(k, r=CHR):
    a = math.pi / 2 + k * math.tau / 6
    return math.cos(a) * r, Z(AXIS) + math.sin(a) * r


def build_cylinder(hi):
    seg = 64 if hi else 36
    cs = 24 if hi else 14
    y0, y1 = Y(CYL_B), Y(CYL_F)
    # the body turned as a lathe would: bored for the arbor (4.8), the rear edge radiused 1.0,
    # the front edge chamfered 1.5
    ra = 4.8 * MM
    na = 6 if hi else 4
    prof = [(ra, y0), (CR - 1.0 * MM, y0)]
    for k in range(1, na):
        a = (math.pi / 2) * k / na
        prof.append((CR - 1.0 * MM + math.sin(a) * 1.0 * MM, y0 + (1.0 - math.cos(a)) * 1.0 * MM))
    prof += [(CR, y0 + 1.0 * MM), (CR, y1 - 1.5 * MM), (CR - 1.5 * MM, y1), (ra, y1)]
    cy = lathe("cyl", prof, seg, Z(AXIS))
    cut = []
    for k in range(6):
        x, z = chamber_xz(k)
        cut.append(ycyl("ch", CH_R, y0 - 0.002, y1 + 0.002, x, z, cs))
    bl.cut(cy, bl.cutters(cut))
    # the flutes, between the chambers: from the front face 27.8 mm back, ball ended
    fl = []
    rf, e = 4.3 * MM, 1.4 * MM
    fend = Y(655)
    for k in range(6):
        a = math.pi / 2 + math.pi / 6 + k * math.tau / 6
        x, z = math.cos(a) * (CR + e), Z(AXIS) + math.sin(a) * (CR + e)
        fl.append(capsule("fl", rf, fend, y1 + 0.003, x, z, cs))
    bl.cut(cy, bl.cutters(fl))
    # the extractor star's recess in the rear face
    rec = star_shape("rec", 0.25 * MM, y0 - 0.001, y0 + 1.7 * MM, hi)
    bl.cut(cy, rec)
    # the stop notches over the chambers near the rear (a ramp leading into each)
    nt = []
    for k in range(6):
        a = math.pi / 2 + k * math.tau / 6
        ca, sa = math.cos(a), math.sin(a)
        o = bl.box("notch", (3.4 * MM, (700 - 684) * K, 3.0 * MM), loc=(ca * (CR + 0.4 * MM), Y(692), Z(AXIS) + sa * (CR + 0.4 * MM)),
                   rot=(0, -(a - math.pi / 2), 0))
        nt.append(o)
        if hi:
            ld = bl.box("lead", (1.6 * MM, (684 - 664) * K, 1.6 * MM), loc=(ca * (CR + 0.3 * MM), Y(674), Z(AXIS) + sa * (CR + 0.3 * MM)),
                        rot=(0, -(a - math.pi / 2), 0))
            nt.append(ld)
    bpy.context.view_layer.update()
    bl.cut(cy, bl.cutters(nt))
    clean(cy)
    bl.bevel(cy, 0.45 * MM if hi else 0.4 * MM, 2 if hi else 1, angle=35)
    paint(cy, fin(POLISHED, 0.0))
    bl.set_origin(cy, L(CYL_C, AXIS))
    return cy


def capsule(name, r, yb, yf, x, z, n=16):
    """A flute's cutter: a rod of radius r from yf back to yb, its back end a half ball."""
    pts = []
    for k in range(n):
        a = math.tau * k / n
        pts.append((x + math.cos(a) * r, yf, z + math.sin(a) * r))
        for j in range(1, n // 4 + 1):
            b = (math.pi / 2) * j / (n // 4)
            pts.append((x + math.cos(a) * r * math.cos(b), yb - r * math.sin(b), z + math.sin(a) * r * math.cos(b)))
        pts.append((x + math.cos(a) * r, yb, z + math.sin(a) * r))
    return hull(name, pts)


def star_shape(name, grow, ya, yb, hi):
    """The extractor star's outline (a disc 26 across, the chambers' rims cut from it) as a
    solid from ya to yb along Y; `grow` enlarges it (the recess)."""
    n = 48 if hi else 30
    st = ycyl(name, 13.0 * MM + grow, ya, yb, 0.0, Z(AXIS), n)
    cut = []
    for k in range(6):
        x, z = chamber_xz(k)
        cut.append(ycyl("rim", CH_R - grow, ya - 0.002, yb + 0.002, x, z, 20 if hi else 12))
    bl.cut(st, bl.cutters(cut))
    return st


def build_ejector(hi):
    y0 = Y(CYL_B)
    star = star_shape("star", 0.0, y0 - 0.1 * MM, y0 + 1.6 * MM, hi)
    stem = ycyl("stem", 4.3 * MM, y0 + 1.5 * MM, y0 + 9.0 * MM, 0.0, Z(AXIS), 20 if hi else 12)
    rod = ycyl("rod", 2.7 * MM, y0 + 8.0 * MM, Y(ROD_HEAD[1]) - 0.2 * MM, 0.0, Z(AXIS), 16 if hi else 10)
    head = ycyl("head", 3.6 * MM, Y(ROD_HEAD[1]), Y(ROD_HEAD[0]), 0.0, Z(AXIS), 24 if hi else 12)
    bl.bevel(head, 0.6 * MM, 2 if hi else 1, angle=30)
    if hi:   # the head's knurling
        for k in range(16):
            a = math.tau * k / 16
            bl.cut(head, bl.box("kn", (0.6 * MM, (ROD_HEAD[1] - ROD_HEAD[0] - 6) * K, 0.6 * MM),
                                loc=(math.cos(a) * 3.6 * MM, Y((ROD_HEAD[0] + ROD_HEAD[1]) / 2), Z(AXIS) + math.sin(a) * 3.6 * MM),
                                rot=(0, -a, 0)))
    bl.bevel(star, 0.25 * MM, 1, angle=35)
    e = bl.join([star, stem, rod, head], "ejector")
    paint(e, fin(POLISHED, 0.0))
    bl.set_origin(e, L(CYL_C, AXIS))
    return e


def build_crane(hi, foot):
    """The crane: its hinge tube in the frame's front, the arm up in front of the cylinder to
    the arbor the cylinder turns on, and the foot (the frame's lower left front)."""
    seg = 24 if hi else 14
    px, py = PIVOT_PX
    hinge = tube("hinge", 2.4 * MM, 468, WIN_F + 3, py, PIVOT_X, seg)     # (inside the foot)
    # the arm: a rounded bar from the hinge up to a hub round the axis, 2 mm ahead of the cylinder
    ya, yb = Y(CYL_F - 1.5), Y(CYL_F - 13)
    pts = []
    for (cx, cz, r) in ((PIVOT_X, Z(py), 3.4 * MM), (0.0, Z(AXIS), 6.6 * MM)):
        for k in range(16):
            a = math.tau * k / 16
            for yy in (ya, yb):
                pts.append((cx + math.cos(a) * r, yy, cz + math.sin(a) * r))
    arm = hull("arm", pts)
    # (kept inside the frame's sides: nothing of it stands proud of the frame when it is shut)
    inter(arm, bl.box("arm_env", (2 * FW - 0.1 * MM, 0.03, 0.06), loc=(0.0, (ya + yb) / 2, Z(AXIS))))
    bl.cut(arm, ycyl("rodhole", 2.9 * MM, yb - 0.001, ya + 0.001, 0.0, Z(AXIS), 12))
    arbor = ycyl("arbor", 4.6 * MM, Y(CYL_B - 12), ya, 0.0, Z(AXIS), seg)
    bl.cut(arbor, ycyl("rodhole", 2.9 * MM, Y(CYL_B), ya + 0.001, 0.0, Z(AXIS), 12))
    for o in (hinge, arm, arbor):
        clean(o)
        bl.bevel(o, 0.4 * MM if o is not arm else 0.2 * MM, 1, angle=35)   # (the arm's face flush with the frame's: a fine seam)
        paint(o, fin(STAINLESS, 0.0))
    c = bl.join([foot, hinge, arm, arbor], "crane")
    bl.set_origin(c, (PIVOT_X, Y(px), Z(py)))
    return c


def build_loader(hi):
    """A twist-knob speedloader (HKS pattern) for six .38s: its body round the rims (a pocket
    for each, the rims' backs at Y = 0), the knob behind it, a post in front that bears on the
    ejector star."""
    seg = 48 if hi else 28
    body = ycyl("ld_body", 17.6 * MM, 1.3 * MM, -8.7 * MM, 0.0, 0.0, seg)
    bl.bevel(body, 1.2 * MM, 2 if hi else 1, angle=30)
    pockets = []
    for k in range(6):
        a = math.pi / 2 + k * math.tau / 6
        pockets.append(ycyl("pk", 5.8 * MM, 2.0 * MM, -0.4 * MM, math.cos(a) * CHR, math.sin(a) * CHR, 20 if hi else 12))
        # the cut-outs between the cartridges round the body's rim
        b = math.pi / 2 + math.pi / 6 + k * math.tau / 6
        pockets.append(ycyl("notch", 4.0 * MM, 2.0 * MM, -10 * MM, math.cos(b) * 19.5 * MM, math.sin(b) * 19.5 * MM, 16 if hi else 10))
    bl.cut(body, bl.cutters(pockets))
    knob = ycyl("knob", 7.0 * MM, -8.3 * MM, -22.3 * MM, 0.0, 0.0, 32 if hi else 16)
    bl.bevel(knob, 1.0 * MM, 2 if hi else 1, angle=30)
    if hi:
        for k in range(20):
            a = math.tau * k / 20
            bl.cut(knob, bl.box("kn", (1.0 * MM, 10.0 * MM, 1.0 * MM), loc=(math.cos(a) * 7.0 * MM, -15.8 * MM, math.sin(a) * 7.0 * MM),
                                rot=(0, -a, 0)))
    post = ycyl("post", 2.4 * MM, 1.0 * MM, 4.5 * MM, 0.0, 0.0, 16 if hi else 10)
    ld = bl.join([body, post], "loader")
    paint(ld, fin(BLACK, 0.0))
    paint(knob, fin(BLACK, 0.0))
    # both origins on the axis at the rims' plane (the body's own centre, 3.7 mm in front of it,
    # was the joined part's origin before), so the knob turns about its own axis in the game
    bl.set_origin(ld, (0.0, 0.0, 0.0))
    bl.set_origin(knob, (0.0, 0.0, 0.0))
    return ld, knob


def build(hi):
    ld, knob = build_loader(hi)
    fr, foot = build_frame(hi)
    body = bl.join([fr, build_guard(hi)] + build_barrel(hi), "body")
    return {"r357_body": body, "r357_grip": build_grip(hi), "r357_hammer": build_hammer(hi),
            "r357_trigger": build_trigger(hi), "r357_latch": build_latch(hi), "r357_crane": build_crane(hi, foot),
            "r357_cyl": build_cylinder(hi), "r357_ejector": build_ejector(hi), "r357_loader": ld, "r357_knob": knob}


# ------------------------------------------------------------------ material, bake, export
def gun_material(o, name, photo_png):
    """The photo projected from the side (as gun.py does) on the faces turned to the gun's
    right (vertex alpha 0.5) or to either side (alpha 1); the vertex colour (a finish, with a
    little noise, streaked along the gun like brushed steel) everywhere else."""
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

    def facing(x):
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.interpolation_type = "SMOOTHSTEP"
        nt.links.new(x, mr.inputs["Value"])
        mr.inputs["From Min"].default_value = 0.25
        mr.inputs["From Max"].default_value = 0.7
        return mr.outputs[0]
    al = att.outputs["Alpha"]
    right = mathn("MULTIPLY", facing(ns.outputs["X"]), mathn("GREATER_THAN", al, 0.25))
    left = mathn("MULTIPLY", facing(mathn("MULTIPLY", ns.outputs["X"], -1.0)), mathn("GREATER_THAN", al, 0.75))
    w = mathn("MAXIMUM", right, left)
    noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = 1.0
    noi.inputs["Detail"].default_value = 6.0
    sc = nt.nodes.new("ShaderNodeVectorMath")
    sc.operation = "MULTIPLY"
    sc.inputs[1].default_value = (900.0, 70.0, 900.0)          # streaked along the gun
    nt.links.new(geo.outputs["Position"], sc.inputs[0])
    nt.links.new(sc.outputs[0], noi.inputs["Vector"])
    var_m = mathn("ADD", 0.88, mathn("MULTIPLY", noi.outputs["Fac"], 0.24))
    # the wood (alpha 1): grain streaked down the grip, darker and stronger
    noi2 = nt.nodes.new("ShaderNodeTexNoise")
    noi2.inputs["Scale"].default_value = 1.0
    noi2.inputs["Detail"].default_value = 8.0
    noi2.inputs["Distortion"].default_value = 0.6
    sc2 = nt.nodes.new("ShaderNodeVectorMath")
    sc2.operation = "MULTIPLY"
    sc2.inputs[1].default_value = (420.0, 160.0, 40.0)
    nt.links.new(geo.outputs["Position"], sc2.inputs[0])
    nt.links.new(sc2.outputs[0], noi2.inputs["Vector"])
    var_w = mathn("ADD", 0.45, mathn("MULTIPLY", noi2.outputs["Fac"], 1.1))
    is_w = mathn("GREATER_THAN", al, 0.75)
    var = mathn("ADD", mathn("MULTIPLY", var_w, is_w), mathn("MULTIPLY", var_m, mathn("SUBTRACT", 1.0, is_w)))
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


def _prep(lo):
    for n, o in lo.items():
        bl._active(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        # triangulated here, so the bake and the game shade the very same triangles
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
        bm.to_mesh(o.data)
        bm.free()
        # edges sharper than 35 deg split, set on the mesh itself (bl.smooth's "Smooth by Angle"
        # modifier is pinned last, where it would undo the weighted normals below)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35.0), keep_sharp_edges=True)
        # big flat faces keep their own normal (the booleans' long n-gons on the frame's sides
        # otherwise shade in streaks toward the small rounded faces next to them)
        m = o.modifiers.new("wn", "WEIGHTED_NORMAL")
        m.mode = "FACE_AREA"
        m.weight = 50
        m.keep_sharp = True


def shapes(out_dir):
    """Quick look at the game meshes (no bake): left, right, top, front, rear, three-quarters;
    VIEWS picks some, OPEN=1 swings the crane out and pushes the ejector."""
    bl.reset()
    lo = build(False)
    _prep(lo)
    print("radial normals on", radial_normals(lo["r357_cyl"], CR), "faces")
    for n, o in lo.items():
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
    lo["r357_loader"].hide_render = True
    lo["r357_knob"].hide_render = True
    for n in os.environ.get("HIDE", "").split(","):      # (e.g. HIDE=r357_cyl,r357_crane to see into the window)
        if n in lo:
            lo[n].hide_render = True
    if os.environ.get("OPEN"):
        cr, cy, ej = lo["r357_crane"], lo["r357_cyl"], lo["r357_ejector"]
        cy.parent = cr
        cy.matrix_parent_inverse = cr.matrix_world.inverted()
        ej.parent = cy
        ej.matrix_parent_inverse = cy.matrix_world.inverted()
        cr.rotation_euler = (0, -1.5, 0)          # (Godot +Z rotation = Blender -Y)
        ej.location.y -= STROKE
    os.makedirs(out_dir, exist_ok=True)
    objs = [o for o in lo.values() if not o.hide_render]
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.82, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.35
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
    tgt.location = ctr
    tc = cam.constraints.new("TRACK_TO")
    tc.target = tgt
    tc.track_axis = "TRACK_NEGATIVE_Z"
    tc.up_axis = "UP_Y"
    views = {"left": ((-1, 0.0001, 0.0001), 0.19, (800, 640)), "right": ((1, 0.0001, 0.0001), 0.19, (800, 640)),
             "top": ((0.0001, 0.0001, 1), 0.19, (800, 300)), "front": ((0.0001, 1, 0.0001), 0.15, (480, 640)),
             "rear": ((0.0001, -1, 0.0001), 0.15, (480, 640)), "q": ((-0.75, 0.55, 0.45), 0.2, (800, 640)),
             "qr": ((0.7, -0.5, 0.5), 0.2, (800, 640)), "fp": ((-0.35, -1.0, 0.45), 0.17, (800, 640)),
             "under": ((-0.6, 0.7, -0.45), 0.2, (800, 640)), "runder": ((0.6, 0.6, -0.5), 0.2, (800, 640)), "win": ((0.25, 0.75, 0.6), 0.2, (800, 640)), "bottom": ((0.0001, 0.0001, -1), 0.19, (800, 300))}
    only = os.environ.get("VIEWS")
    for name, (d, scale, res) in views.items():
        if only and name not in only.split(","):
            continue
        cam.data.ortho_scale = scale * float(os.environ.get("SCALE", "1"))
        sc.render.resolution_x, sc.render.resolution_y = res
        off = Vector([float(v) * MM for v in os.environ.get("OFF", "0,0,0").split(",")])
        tgt.location = ctr + off
        cam.location = ctr + off + Vector(d).normalized() * 0.6
        if name == "top":            # straight down, the muzzle to the left
            tc.mute = True
            cam.rotation_euler = (0.0, 0.0, -math.pi / 2)
        elif name == "bottom":       # straight up from below
            tc.mute = True
            cam.rotation_euler = (math.pi, 0.0, -math.pi / 2)
        else:
            tc.mute = False
        sc.render.filepath = os.path.join(out_dir, "shape_%s.png" % name)
        bpy.ops.render.render(write_still=True)


def run(sizes):
    bl.reset()
    hi = build(True)
    for n, o in hi.items():
        o.name = n + "_hi"
    lo = build(False)
    for n, o in lo.items():
        o.name = n
        o.data.name = n
    _prep(hi)
    _prep(lo)
    for d in (hi, lo):   # (the cylinder's outer surface shaded as the true cylinder it is)
        print("radial normals on", radial_normals(d["r357_cyl"], CR), "faces")
    tmp = os.environ.get("BL_TMP", "/tmp/snub357_build")
    os.makedirs(tmp, exist_ok=True)
    sharp = os.path.join(tmp, "snub357_sharp.png")
    photo.save(ph.filled(), sharp)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo), "total", sum(tris(o) for o in lo.values()))
    for n, o in lo.items():
        size = sizes.get(n, 256)
        bl.unwrap(o, 0.004)
        gun_material(o, n, sharp)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:            # ambient occlusion from the part alone (the moving parts leave their housing)
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=32)
        for h in others:
            h.hide_render = h is not hi[n]
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.002, samples=8)
        for h in others:
            h.hide_render = False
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
    for o in lo.values():         # (the bake's colour attribute isn't needed in the game)
        a = o.data.color_attributes.get("col")
        if a:
            o.data.color_attributes.remove(a)
    for o in lo.values():
        o.data.validate()
    bl.export(list(lo.values()), "snub357")
    return lo


if __name__ == "__main__":
    if bl.arg("--shapes"):
        shapes(bl.arg("--shapes"))
    else:
        run({"r357_body": 1024, "r357_grip": 512, "r357_cyl": 512, "r357_crane": 256, "r357_ejector": 256,
             "r357_hammer": 256, "r357_trigger": 128, "r357_latch": 256, "r357_loader": 256, "r357_knob": 128})
