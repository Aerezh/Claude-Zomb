#!/usr/bin/env python3
"""Render clay previews of a sculpt (PLY, Godot coordinates) with Blender.

Usage: python3 preview.py in.ply out_prefix [glb]
Renders out_prefix_front.png, _three.png, _face.png, _back.png.
"""
import sys
import os
import math
import numpy as np
import bpy
import trimesh


def godot_to_blender(v):
    # Godot (x, y up, z back) -> Blender (x, y forward... ): (x, -z, y)
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)


def load_textured(path, tex):
    bpy.ops.wm.obj_import(filepath=path, forward_axis="NEGATIVE_Z", up_axis="Y")
    ob = bpy.context.selected_objects[0]
    for p in ob.data.polygons:
        p.use_smooth = True
    for i, m in enumerate(ob.data.materials):
        nm = m.name
        mat = bpy.data.materials.new(nm + "_p")
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        if nm.startswith("skin"):
            im = nt.nodes.new("ShaderNodeTexImage")
            im.image = bpy.data.images.load(os.path.join(tex, "skin_albedo.png"))
            nt.links.new(im.outputs[0], bsdf.inputs["Base Color"])
            nm_img = nt.nodes.new("ShaderNodeTexImage")
            nm_img.image = bpy.data.images.load(os.path.join(tex, "skin_normal.png"))
            nm_img.image.colorspace_settings.name = "Non-Color"
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(nm_img.outputs[0], nmap.inputs["Color"])
            nt.links.new(nmap.outputs[0], bsdf.inputs["Normal"])
            bsdf.inputs["Roughness"].default_value = 0.55
            try:
                bsdf.inputs["Subsurface Weight"].default_value = 0.08
            except Exception:
                pass
        elif nm.startswith("teeth"):
            bsdf.inputs["Base Color"].default_value = (0.55, 0.47, 0.3, 1)
            bsdf.inputs["Roughness"].default_value = 0.35
        else:
            bsdf.inputs["Base Color"].default_value = (0.5, 0.45, 0.3, 1)
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.05, 0.02, 1)
            bsdf.inputs["Emission Strength"].default_value = 3.0
        ob.data.materials[i] = mat
    return ob


def load(path):
    if path.endswith(".glb"):
        bpy.ops.import_scene.gltf(filepath=path)
        return None
    m = trimesh.load(path, process=False, force="mesh")
    me = bpy.data.meshes.new("body")
    me.from_pydata(godot_to_blender(np.asarray(m.vertices)).tolist(), [], np.asarray(m.faces).tolist())
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("body", me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("clay")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.55, 0.52, 0.5, 1)
    bsdf.inputs["Roughness"].default_value = 0.6
    me.materials.append(mat)
    return ob


def main():
    src, out = sys.argv[1], sys.argv[2]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    tex = [a[4:] for a in sys.argv[3:] if a.startswith("tex=")]
    if tex:
        load_textured(src, tex[0])
    else:
        load(src)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.device = "CPU"
    try:
        sc.cycles.use_denoising = True
    except Exception:
        pass
    sc.render.resolution_x = 900
    sc.render.resolution_y = 1100
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.06, 1)
    sc.world = world

    tgt = bpy.data.objects.new("tgt", None)
    sc.collection.objects.link(tgt)

    def aim(ob, target):
        tgt_i = bpy.data.objects.new("t_" + ob.name, None)
        sc.collection.objects.link(tgt_i)
        tgt_i.location = target
        c = ob.constraints.new("TRACK_TO")
        c.target = tgt_i
        c.track_axis = "TRACK_NEGATIVE_Z"
        c.up_axis = "UP_Y"
        return tgt_i

    def light(name, loc, energy, size=1.0):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        sc.collection.objects.link(lo)
        aim(lo, (0, 0, 1.2))
        return lo

    light("key", (-1.6, 2.4, 2.6), 260, 1.5)
    light("fill", (2.2, 2.0, 1.4), 60, 2.0)
    light("rim", (0.6, -2.6, 2.4), 260, 1.0)
    cam_d = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam_t = aim(cam, (0, 0, 1))

    def shot(name, loc, target, lens):
        cam.location = loc
        cam_t.location = target
        cam_d.lens = lens
        sc.render.filepath = f"{out}_{name}.png"
        bpy.ops.render.render(write_still=True)

    # Blender coords: forward (Godot -Z) is +Y. Camera in front looks along -Y.
    if "hands" in sys.argv[3:]:
        import json
        m = json.load(open(src.replace(".obj", ".json")))
        for sd in ("r", "l"):
            w = m["hand_" + sd]["fist"]
            t = (w[0], -w[2], w[1])
            shot("hand_" + sd + "_side", (t[0] + (0.45 if sd == "r" else -0.45), t[1] + 0.05, t[2]), t, 85)
            shot("hand_" + sd + "_front", (t[0], t[1] + 0.45, t[2] + 0.05), t, 85)
        return
    if "face" in sys.argv[3:]:
        shot("face", (0.0, 0.85, 1.74), (0, 0, 1.72), 85)
        shot("face34", (0.55, 0.7, 1.76), (0, 0, 1.72), 85)
        shot("side", (0.85, 0.0, 1.74), (0, 0, 1.72), 85)
        return
    shot("front", (0, 4.2, 1.0), (0, 0, 0.95), 50)
    shot("three", (2.4, 3.2, 1.3), (0, 0, 1.0), 55)
    shot("face", (0.25, 0.9, 1.76), (0, 0, 1.72), 85)
    shot("back", (0, -4.2, 1.0), (0, 0, 0.95), 50)


main()
