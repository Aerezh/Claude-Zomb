"""
Blender helpers for Grim Perimeter's models (Blender 5.x as the `bpy` module, headless:
`pip install bpy`). A model script imports this, builds with real modelling tools
(booleans, bevels, subdivision, curves, lofts), bakes detail from a high-poly copy into
textures for the game mesh, and exports a .glb into assets/models/ for Godot.

    python3 tools/blender/<model>.py          # builds + exports
    python3 tools/blender/<model>.py --preview out.png   # also renders a check image
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _active(o):
    for x in bpy.context.scene.objects:
        if x is not None:
            x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def apply(o, mod):
    _active(o)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def box(name, size, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = size
    _active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)   # (keep its own centre: rotations turn about it)
    return o


def cyl(name, r, depth, loc=(0, 0, 0), rot=(0, 0, 0), verts=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    return o


def cut(o, cutter, keep=False):
    """Boolean difference: carve `cutter` out of `o`."""
    bpy.context.view_layer.update()          # (fresh transforms for anything just moved or rotated)
    m = o.modifiers.new("cut", "BOOLEAN")
    m.object = cutter
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    apply(o, m)
    if not keep:
        _drop(cutter)
    return o


def _drop(o):
    me = o.data
    bpy.data.objects.remove(o, do_unlink=True)
    if me and me.users == 0:
        bpy.data.meshes.remove(me)
    bpy.context.view_layer.update()


def union(o, other):
    bpy.context.view_layer.update()
    m = o.modifiers.new("join", "BOOLEAN")
    m.object = other
    m.operation = "UNION"
    m.solver = "EXACT"
    apply(o, m)
    _drop(other)
    return o


def bevel(o, width, segments=2, angle=30.0):
    m = o.modifiers.new("bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angle)
    m.harden_normals = True
    apply(o, m)
    return o


def subsurf(o, levels=1, simple=False):
    m = o.modifiers.new("sub", "SUBSURF")
    if simple:
        m.subdivision_type = "SIMPLE"      # more faces, same shape (for displacing flat boards)
    m.levels = levels
    m.render_levels = levels
    apply(o, m)
    return o


def decimate(o, ratio):
    m = o.modifiers.new("dec", "DECIMATE")
    m.ratio = ratio
    apply(o, m)
    return o


def extrude_outline(name, pts, depth, loc=(0, 0, 0)):
    """A prism from a 2D outline [(x, y), ...] in the XZ plane (side view), `depth` thick along Y."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((x, -depth / 2, y)) for x, y in pts]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    top = [g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=top, vec=(0, depth, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = loc
    return o


def join(objs, name):
    bpy.context.view_layer.update()
    _active(objs[0])
    for o in objs[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    return o


def smooth(o, angle=40.0):
    _active(o)
    bpy.ops.object.shade_auto_smooth(angle=math.radians(angle))
    return o


def unwrap(o, margin=0.01):
    _active(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")


def material(o, name, color=(0.5, 0.5, 0.5), metallic=0.0, rough=0.6, image=None):
    mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if image:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = image
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


def bake(low, kind="NORMAL", size=1024, high=None, path=None, samples=16, cage=0.01):
    """Bake into a new image on `low`'s first material. With `high`, bakes the high-poly
    detail onto the low-poly mesh (selected-to-active). kind: NORMAL, AO, DIFFUSE, ..."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    img = bpy.data.images.new("%s_%s" % (low.name, kind.lower()), size, size,
                              is_data=(kind == "NORMAL"))
    mat = low.data.materials[0]
    n = mat.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = img
    mat.node_tree.nodes.active = n
    _active(low)
    bk = sc.render.bake
    if high is not None:
        high.select_set(True)
        _active_keep(low)
        bk.use_selected_to_active = True
        bk.cage_extrusion = cage
    else:
        bk.use_selected_to_active = False
    if kind == "DIFFUSE":
        bk.use_pass_direct = False
        bk.use_pass_indirect = False
    bpy.ops.object.bake(type=kind, margin=8)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if kind == "NORMAL":           # wire it in, so the .glb carries it
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    elif kind in ("DIFFUSE", "COMBINED"):
        nt.links.new(n.outputs["Color"], bsdf.inputs["Base Color"])
    else:                          # AO etc: kept as an image, used from Godot
        nt.nodes.remove(n)
    if path:
        img.filepath_raw = path
        img.file_format = "PNG"
        img.save()
    return img


def _active_keep(o):
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def export(objs, name):
    """Write assets/models/<name>.glb (Godot imports it; Y-up, -Z forward)."""
    os.makedirs(OUT, exist_ok=True)
    for x in bpy.context.scene.objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    p = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    print("wrote", os.path.relpath(p, ROOT))
    return p


def preview(path, objs, size=(1200, 600), side=True):
    """A quick check render (Cycles CPU, a few samples, studio lighting): from the side
    and three-quarter, so the silhouette can be compared against the reference photo."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.film_transparent = False
    w = bpy.data.worlds.new("w") if not sc.world else sc.world
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.82, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for o in objs:
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, p))
            mx = Vector(map(max, mx, p))
    ctr = (mn + mx) / 2
    ext = max((mx - mn).length, 0.05)
    for old in [x for x in bpy.data.objects if x.name.startswith(("cam", "sun", "tgt"))]:
        bpy.data.objects.remove(old, do_unlink=True)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ext * 1.05
    d = Vector((-1, 0.0001, 0.0001)) if side else Vector((-0.75, 0.45, 0.5)).normalized()
    cam.location = ctr + d * ext * 2
    tgt = bpy.data.objects.new("tgt", None)
    sc.collection.objects.link(tgt)
    tgt.location = ctr
    tc = cam.constraints.new("TRACK_TO")
    tc.target = tgt
    tc.track_axis = "TRACK_NEGATIVE_Z"
    tc.up_axis = "UP_Y"
    sc.camera = cam
    for i, (e, en) in enumerate([((0.9, 0.2, 0.6), 2.5), ((-0.6, -0.4, 0.8), 1.2)]):
        L = bpy.data.objects.new("sun%d" % i, bpy.data.lights.new("sun%d" % i, "SUN"))
        L.data.energy = en
        L.rotation_euler = e
        sc.collection.objects.link(L)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("preview", path)


def arg(flag, default=None):
    if flag in sys.argv:
        i = sys.argv.index(flag)
        return sys.argv[i + 1] if i + 1 < len(sys.argv) else True
    return default


# ---------------------------------------------------------------- from a photo
def _poly_mesh(name, pts_yz, x0, x1):
    """A prism: the outline [(Y, Z)] from X=x0 to X=x1 (caps as n-gons)."""
    if _area2(pts_yz) < 0:
        pts_yz = list(reversed(pts_yz))
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in pts_yz]
    b = [bm.verts.new((x1, y, z)) for y, z in pts_yz]
    n = len(pts_yz)
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def _area2(p):
    s = 0.0
    for i in range(len(p)):
        s += p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1]
    return s


def photo_solid(name, ph, outline, width, xc=0.0, taper=None):
    """A part from its photo outline (outer, holes) in px, `width` metres across,
    centred at X = xc. taper(Y) -> width scale along the gun (e.g. a stock that
    widens to the butt)."""
    outer, holes = outline
    o = _poly_mesh(name, [ph.P(*p) for p in outer], xc - width / 2, xc + width / 2)
    for i, h in enumerate(holes):
        c = _poly_mesh("%s_h%d" % (name, i), [ph.P(*p) for p in h], xc - width, xc + width)
        cut(o, c)
    if taper:
        for v in o.data.vertices:
            v.co.x = xc + (v.co.x - xc) * taper(v.co.y)
    return o


def photo_loft(name, ph, prof, seg=16, lat=1.0, lobes=0.0, caps=True, xc=0.0):
    """A round part along the bore from a photo profile [(px, centre_py, r_px)]:
    rings of `seg` verts, `lat` = across/up radius ratio, `lobes` > 0 rounds the
    section toward a triangle (point down), as on the M16A1 handguard."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for px, cy, r in prof:
        y, z = ph.P(px, cy)
        R = r * ph.K
        ring = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            k = 1.0 + lobes * math.cos(3 * t)          # t = 0 is straight up
            ring.append(bm.verts.new((xc + math.sin(t) * R * lat * k, y, z + math.cos(t) * R * k)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def at(ph, px, py, x=0.0):
    """Blender location of a photo point, X across."""
    y, z = ph.P(px, py)
    return (x, y, z)


def photo_material(o, name, front_png, back_png, ph, side_base=(0.06, 0.06, 0.065)):
    """Projects the photo onto the part from the side: the photo on the side it
    shows (-X), a blurred copy on the far side (no mirrored lettering), and the
    projection's edge colour on surfaces that face up or down."""
    mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.6
    geo = nt.nodes.new("ShaderNodeNewGeometry")         # world position: parts with their own origin line up
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    # u = (X0 - Y/K) / W ; v = 1 - (Y0 - Z/K) / H
    def mathn(op, a, b):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                nt.links.new(v, n.inputs[i])
        return n.outputs[0]
    u = mathn("DIVIDE", mathn("SUBTRACT", ph.X0, mathn("DIVIDE", sep.outputs["Y"], ph.K)), ph.W)
    v = mathn("SUBTRACT", 1.0, mathn("DIVIDE", mathn("SUBTRACT", ph.Y0, mathn("DIVIDE", sep.outputs["Z"], ph.K)), ph.H))
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new(u, comb.inputs["X"])
    nt.links.new(v, comb.inputs["Y"])
    texs = []
    for p in (front_png, back_png):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(p)
        t.extension = "EXTEND"
        t.interpolation = "Cubic"
        nt.links.new(comb.outputs[0], t.inputs["Vector"])
        texs.append(t)
    ns = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Normal"], ns.inputs[0])
    side = mathn("GREATER_THAN", ns.outputs["X"], 0.0)       # 1 on the far (+X) side
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(side, mix.inputs["Factor"])
    nt.links.new(texs[0].outputs["Color"], mix.inputs[6])
    nt.links.new(texs[1].outputs["Color"], mix.inputs[7])
    # faces turned up or down get the edge colour smeared across them: a little darker
    upd = mathn("SUBTRACT", 1.0, mathn("MULTIPLY", mathn("ABSOLUTE", ns.outputs["Z"], 0.0), 0.25))
    dk = nt.nodes.new("ShaderNodeMix")
    dk.data_type = "RGBA"
    dk.blend_type = "MULTIPLY"
    dk.inputs["Factor"].default_value = 1.0
    nt.links.new(mix.outputs[2], dk.inputs[6])
    cc = nt.nodes.new("ShaderNodeCombineXYZ")
    for ch in ("X", "Y", "Z"):
        nt.links.new(upd, cc.inputs[ch])
    nt.links.new(cc.outputs[0], dk.inputs[7])
    nt.links.new(dk.outputs[2], bsdf.inputs["Base Color"])
    o.data.materials.clear()
    o.data.materials.append(mat)
    return mat


def set_origin(o, loc):
    """Move the object's origin to `loc` (world) without moving its surface."""
    from mathutils import Vector
    _active(o)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)   # (a joined part keeps its first piece's turn)
    v = Vector(loc)
    for p in o.data.vertices:
        p.co -= v - o.location
    o.location = v
    return o


def cutters(objs, name="cutters"):
    """Join many cutters into one, for a single boolean."""
    return join(objs, name) if len(objs) > 1 else objs[0]
