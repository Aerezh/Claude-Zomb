"""
The shared end of the world-asset scripts (props, structures): like gun.run,
but the colour comes from each part's own procedural material (mats.py), not a
photo. build(hi) -> {export_name: object}; the game copy carries its material.
Each part is unwrapped and baked on its own: ambient occlusion, the detailed
copy's normals, the material's colour (times the occlusion).
"""
import os

import numpy as np

import bl


def run(name, build, sizes, preview=None, ao=0.55):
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
        bl.bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        bl.smooth(o, 35)
    tmp = os.environ.get("BL_TMP", "/tmp/%s_build" % name)
    os.makedirs(tmp, exist_ok=True)
    tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("tris:", ", ".join("%s %d" % (n, tris(lo[n])) for n in lo))
    for n, o in lo.items():
        size = sizes.get(n, 512)
        bl.unwrap(o, 0.006)
        others = [x for x in list(hi.values()) + list(lo.values()) if x is not o]
        for h in others:
            h.hide_render = True
        aoi = bl.bake(o, "AO", size, samples=32)
        for h in others:
            h.hide_render = False
        bl.bake(o, "NORMAL", size, high=hi[n], cage=0.01, samples=8)
        col = bl.bake(o, "DIFFUSE", size, samples=8)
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
    if preview:
        os.makedirs(preview, exist_ok=True)
        from PIL import Image
        tiles = []
        for n, o in lo.items():          # each part alone, three-quarter view, tiled into one sheet
            for x in lo.values():
                x.hide_render = x is not o
            p = os.path.join(preview, "_t_%s.png" % n)
            bl.preview(p, [o], size=(400, 300), side=False)
            tiles.append(Image.open(p).convert("RGB"))
        for x in lo.values():
            x.hide_render = False
        cols = 5
        sheet = Image.new("RGB", (400 * cols, 300 * ((len(tiles) + cols - 1) // cols)))
        for i, t in enumerate(tiles):
            sheet.paste(t, ((i % cols) * 400, (i // cols) * 300))
        sheet.save(os.path.join(preview, name + "_sheet.png"))
    return lo


def G(x, y, z):
    """A Godot point (y up, -z forward) as a Blender one (z up)."""
    return (x, -z, y)
