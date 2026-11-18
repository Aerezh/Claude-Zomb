"""
The shared end of every gun script: build the detailed copy and the game copy,
then for each part unwrap it, project the photo onto it, bake ambient occlusion,
the detailed copy's normals and the photo's colour, and export the .glb.

    build(hi) -> {export_name: object}   (parts with their own origin: bl.set_origin)
"""
import os

import numpy as np

import bl
import photo


def run(ph, name, build, sizes, preview=None):
    bl.reset()
    hi = build(True)
    for n, o in hi.items():
        o.name = n + "_hi"
    lo = build(False)
    for n, o in lo.items():
        o.name = n
        o.data.name = n
    for o in list(hi.values()) + list(lo.values()):
        bl._active(o)                     # rotations into the mesh: the game uses the meshes, not the nodes
        bl.bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, 35)
    tmp = os.environ.get("BL_TMP", "/tmp/%s_build" % name)
    os.makedirs(tmp, exist_ok=True)
    sharp, soft = os.path.join(tmp, name + "_sharp.png"), os.path.join(tmp, name + "_soft.png")
    photo.save(ph.filled(), sharp)
    photo.save(ph.filled(blur=2.6), soft)
    # the side the photo shows gets it sharp; the far side gets it blurred (its lettering would read mirrored)
    neg, pos = (soft, sharp) if ph.mirrored else (sharp, soft)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d (detail %d)" % (n, tris(lo[n]), tris(hi[n])) for n in lo))
    for n, o in lo.items():
        size = sizes.get(n, 512)
        bl.unwrap(o, 0.004)
        bl.photo_material(o, n, neg, pos, ph)
        # ambient occlusion from the part alone: moving parts (a cylinder, a slide, a mag) leave their housing
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        ao = bl.bake(o, "AO", size, samples=32)
        for h in others:
            h.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.003, samples=8)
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
    bl.export(list(lo.values()), name)
    if preview:
        os.makedirs(preview, exist_ok=True)
        bl.preview(os.path.join(preview, name + "_side.png"), list(lo.values()), size=(1600, 900), side=True)
        bl.preview(os.path.join(preview, name + "_34.png"), list(lo.values()), size=(1600, 900), side=False)
    return lo
