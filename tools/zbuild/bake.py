#!/usr/bin/env python3
"""
Paint the zombie skin and bake it to textures with Blender (Cycles).

The skin is a procedural material in object space (so it has no seams):
grey-green dead skin, mottled, with purple-red livor pooled low on the body, a
network of dark veins, raw sores, bruised sunken eye sockets, dark lips, dried
blood round the mouth and down the chin and chest and on the hands, and grime
on the feet, shins and hands. Its bump (pores, wrinkles, raised veins, sunken
sores) is baked to a tangent-space normal map.

Usage: python3 bake.py <variant.obj> <variant.json> <out_dir> [size]
Writes skin_albedo.png and skin_normal.png.
"""
import json
import os
import sys

import bpy


def gd(p):
    """Points in Godot model space, as the bake's object coordinates see them (unchanged)."""
    return (p[0], p[1], p[2])     # texture coordinates are the mesh's own (Godot) space


def lin(c):
    """sRGB (as painted) -> linear (what Blender works in)."""
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c[:3]) + (1.0,)


def build_material(meta):
    mat = bpy.data.materials.new("zskin")
    mat.use_nodes = True
    nt = mat.node_tree
    N = nt.nodes
    L = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    L.new(bsdf.outputs[0], out.inputs[0])
    tc = N.new("ShaderNodeTexCoord")
    pos = tc.outputs["Object"]

    def noise(scale, detail=4.0, rough=0.55, distort=0.0):
        n = N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        L.new(pos, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(fac, a, b, ca=(0, 0, 0, 1), cb=(1, 1, 1, 1)):
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = a
        r.color_ramp.elements[0].color = ca
        r.color_ramp.elements[1].position = b
        r.color_ramp.elements[1].color = cb
        L.new(fac, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(col_a, col_b, fac):
        m = N.new("ShaderNodeMix")
        m.data_type = "RGBA"
        if isinstance(fac, float):
            m.inputs["Factor"].default_value = fac
        else:
            L.new(fac, m.inputs["Factor"])
        for sock, c in ((m.inputs[6], col_a), (m.inputs[7], col_b)):
            if isinstance(c, tuple):
                sock.default_value = c
            else:
                L.new(c, sock)
        return m.outputs[2]

    def math(op, a, b=None, clamp=True):
        m = N.new("ShaderNodeMath")
        m.operation = op
        m.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                L.new(v, m.inputs[i])
        return m.outputs[0]

    def near(point, radius, soft):
        """1 near a point (Godot coords), fading out over `soft`."""
        d = N.new("ShaderNodeVectorMath")
        d.operation = "DISTANCE"
        L.new(pos, d.inputs[0])
        d.inputs[1].default_value = gd(point)
        mr = N.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = radius
        mr.inputs["From Max"].default_value = radius + soft
        mr.inputs["To Min"].default_value = 1.0
        mr.inputs["To Max"].default_value = 0.0
        L.new(d.outputs["Value"], mr.inputs["Value"])
        return mr.outputs["Result"]

    def height_band(lo, hi, rise=True):
        sep = N.new("ShaderNodeSeparateXYZ")
        L.new(pos, sep.inputs[0])
        mr = N.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = lo
        mr.inputs["From Max"].default_value = hi
        mr.inputs["To Min"].default_value = 0.0 if rise else 1.0
        mr.inputs["To Max"].default_value = 1.0 if rise else 0.0
        L.new(sep.outputs["Y"], mr.inputs["Value"])
        return mr.outputs["Result"]

    # Everything here is broad and high-contrast on purpose: the game shows it
    # in 31 dithered levels, mostly in the dark, where fine, subtle detail vanishes.
    # --- base: grey-green dead skin, in bold blotches of pale and dark
    base = mix(lin((0.58, 0.6, 0.5)), lin((0.3, 0.34, 0.27)), ramp(noise(5.0, 5, 0.6), 0.3, 0.68))
    base = mix(base, lin((0.66, 0.6, 0.46)), ramp(noise(2.5, 3), 0.62, 0.78))                 # sallow yellowed patches
    base = mix(base, lin((0.2, 0.22, 0.14)), ramp(noise(9.0, 4, 0.6), 0.6, 0.66))             # rot: hard-edged dark patches
    # livor: purple-red blood pooled low on the body and in blotches
    liv = math("MULTIPLY", ramp(noise(5.0, 4), 0.42, 0.66), height_band(1.1, 0.2, rise=True), True)
    base = mix(base, lin((0.42, 0.2, 0.28)), math("MULTIPLY", liv, 0.9))
    base = mix(base, lin((0.38, 0.18, 0.28)), math("MULTIPLY", ramp(noise(8.0, 3), 0.62, 0.72), 0.8))   # bruises
    # dry, cracked skin: a web of dark creases over everything
    crk = N.new("ShaderNodeTexVoronoi")
    crk.feature = "DISTANCE_TO_EDGE"
    crk.inputs["Scale"].default_value = 30.0
    cw = N.new("ShaderNodeTexNoise")
    cw.inputs["Scale"].default_value = 22.0
    cw.inputs["Detail"].default_value = 4.0
    L.new(pos, cw.inputs["Vector"])
    cws = N.new("ShaderNodeVectorMath")
    cws.operation = "SCALE"
    cws.inputs["Scale"].default_value = 0.035
    L.new(cw.outputs["Color"], cws.inputs[0])
    cwa = N.new("ShaderNodeVectorMath")
    cwa.operation = "ADD"
    L.new(pos, cwa.inputs[0])
    L.new(cws.outputs[0], cwa.inputs[1])
    L.new(cwa.outputs[0], crk.inputs["Vector"])
    crease = math("MULTIPLY", ramp(crk.outputs["Distance"], 0.0, 0.04, (1, 1, 1, 1), (0, 0, 0, 1)), ramp(noise(3.5, 3), 0.5, 0.68))
    base = mix(base, lin((0.18, 0.17, 0.14)), math("MULTIPLY", crease, 0.6))
    # veins: thick, dark, branching
    vor = N.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 9.0
    vd = N.new("ShaderNodeVectorMath")
    vd.operation = "ADD"
    nz = N.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 12.0
    nz.inputs["Detail"].default_value = 3.0
    L.new(pos, nz.inputs["Vector"])
    sc = N.new("ShaderNodeVectorMath")
    sc.operation = "SCALE"
    sc.inputs["Scale"].default_value = 0.05
    L.new(nz.outputs["Color"], sc.inputs[0])
    L.new(pos, vd.inputs[0])
    L.new(sc.outputs[0], vd.inputs[1])
    L.new(vd.outputs[0], vor.inputs["Vector"])
    vein_line = ramp(vor.outputs["Distance"], 0.0, 0.032, (1, 1, 1, 1), (0, 0, 0, 1))
    vein = math("MULTIPLY", vein_line, ramp(noise(3.0, 2), 0.45, 0.62))
    base = mix(base, lin((0.17, 0.18, 0.27)), math("MULTIPLY", vein, 0.9))
    # peeling skin: pale flaps with dark undersides
    peel_n = noise(7.0, 4, 0.6)
    peel = ramp(peel_n, 0.7, 0.72)
    base = mix(base, lin((0.15, 0.08, 0.07)), ramp(peel_n, 0.68, 0.7))
    base = mix(base, lin((0.74, 0.7, 0.6)), peel)
    # raw sores and torn patches, big enough to read
    sore_n = noise(6.0, 6, 0.6)
    # (not on the head: its UVs are packed tight, so a sore there spreads over the whole scalp)
    body_only = height_band(1.72, 1.58, rise=False)
    body_only = math("SUBTRACT", 1.0, body_only)
    sore = math("MULTIPLY", ramp(sore_n, 0.645, 0.68), body_only)
    base = mix(base, lin((0.48, 0.12, 0.1)), sore)
    base = mix(base, lin((0.14, 0.02, 0.02)), math("MULTIPLY", ramp(sore_n, 0.675, 0.71), body_only))
    # sunken, bruised eye sockets and dark lips
    for e in meta["eyes"]:
        base = mix(base, lin((0.25, 0.08, 0.1)), near(e, 0.014, 0.026))
    mouth = meta["mouth"]
    lips = (0, mouth[1] - 0.005, mouth[2] - 0.075)
    base = mix(base, lin((0.2, 0.05, 0.06)), near(lips, 0.012, 0.012))
    # dried blood: round the mouth, running down the chin onto the chest; on the hands
    blood_mouth = math("MULTIPLY", near((0, mouth[1] - 0.04, mouth[2] - 0.07), 0.035, 0.07), ramp(noise(30.0, 4, 0.6, 2.0), 0.3, 0.5))
    base = mix(base, lin((0.36, 0.04, 0.03)), blood_mouth)
    chest_run = math("MULTIPLY", near((0.02, mouth[1] - 0.35, -0.12), 0.06, 0.18), ramp(noise(16.0, 5, 0.6, 3.0), 0.48, 0.62))
    base = mix(base, lin((0.32, 0.04, 0.03)), chest_run)
    for hx in (-1, 1):
        hand = (hx * 0.25, 0.85, 0.0)
        base = mix(base, lin((0.32, 0.05, 0.03)), math("MULTIPLY", near(hand, 0.06, 0.1), ramp(noise(25.0, 4), 0.38, 0.55)))
    # grime on the feet, shins and hands
    grime = math("MULTIPLY", height_band(0.45, 0.0, rise=False), ramp(noise(7.0, 6), 0.3, 0.6))
    base = mix(base, lin((0.27, 0.22, 0.16)), math("MULTIPLY", grime, 0.85))
    L.new(base, bsdf.inputs["Base Color"])

    # --- bump: deep creases, raised veins, lumpy flesh, sunken sores, lifted flaps
    b_lump = noise(14.0, 4, 0.55)
    b_wrink = noise(32.0, 6, 0.65, 0.5)
    h = math("ADD", math("MULTIPLY", b_lump, 0.5, False), math("MULTIPLY", b_wrink, 0.5, False), False)
    h = math("SUBTRACT", h, math("MULTIPLY", crease, 0.7, False), False)
    h = math("ADD", h, math("MULTIPLY", vein, 0.9, False), False)
    h = math("SUBTRACT", h, math("MULTIPLY", sore, 1.2, False), False)
    h = math("ADD", h, math("MULTIPLY", peel, 0.6, False), False)
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 1.0
    bump.inputs["Distance"].default_value = 0.007
    L.new(h, bump.inputs["Height"])
    L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.6
    return mat


def build_cloth(meta):
    """Fabric, a pale neutral the game tints per garment: a fine weave, folds and
    creases, grime working up from the hems, sweat and dirt, dried blood."""
    mat = bpy.data.materials.new("cloth")
    mat.use_nodes = True
    nt = mat.node_tree
    N = nt.nodes
    L = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    L.new(bsdf.outputs[0], out.inputs[0])
    tc = N.new("ShaderNodeTexCoord")
    pos = tc.outputs["Object"]

    def noise(scale, detail=4.0, rough=0.55, distort=0.0, stretch=None):
        n = N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        if stretch:
            m = N.new("ShaderNodeVectorMath")
            m.operation = "MULTIPLY"
            m.inputs[1].default_value = stretch
            L.new(pos, m.inputs[0])
            L.new(m.outputs[0], n.inputs["Vector"])
        else:
            L.new(pos, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(fac, a, b, ca=(0, 0, 0, 1), cb=(1, 1, 1, 1)):
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = a
        r.color_ramp.elements[0].color = ca
        r.color_ramp.elements[1].position = b
        r.color_ramp.elements[1].color = cb
        L.new(fac, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(col_a, col_b, fac):
        m = N.new("ShaderNodeMix")
        m.data_type = "RGBA"
        L.new(fac, m.inputs["Factor"]) if not isinstance(fac, float) else None
        if isinstance(fac, float):
            m.inputs["Factor"].default_value = fac
        for sock, c in ((m.inputs[6], col_a), (m.inputs[7], col_b)):
            if isinstance(c, tuple):
                sock.default_value = c
            else:
                L.new(c, sock)
        return m.outputs[2]

    def math(op, a, b=None, clamp=True):
        m = N.new("ShaderNodeMath")
        m.operation = op
        m.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                L.new(v, m.inputs[i])
        return m.outputs[0]

    def height(lo, hi):
        sep = N.new("ShaderNodeSeparateXYZ")
        L.new(pos, sep.inputs[0])
        mr = N.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = lo
        mr.inputs["From Max"].default_value = hi
        L.new(sep.outputs["Y"], mr.inputs["Value"])
        return mr.outputs["Result"]

    folds = noise(7.0, 5, 0.6, 0.0, (1.0, 1.0, 0.25))           # long creases down the limbs
    base = mix(lin((0.74, 0.71, 0.66)), lin((0.5, 0.48, 0.44)), ramp(folds, 0.3, 0.75))
    base = mix(base, lin((0.42, 0.37, 0.3)), math("MULTIPLY", ramp(noise(5.0, 6), 0.45, 0.75), 0.55))       # sweat and dirt
    low = math("MULTIPLY", math("SUBTRACT", 1.0, height(0.1, 0.9)), ramp(noise(9.0, 5), 0.25, 0.6))
    base = mix(base, lin((0.3, 0.26, 0.2)), math("MULTIPLY", low, 0.85))                                    # grime up from the hems
    blood = ramp(noise(6.0, 7, 0.65, 1.5), 0.64, 0.7)
    base = mix(base, lin((0.36, 0.05, 0.04)), blood)
    base = mix(base, lin((0.22, 0.03, 0.02)), ramp(noise(6.0, 7, 0.65, 1.5), 0.68, 0.74))
    L.new(base, bsdf.inputs["Base Color"])
    weave_a = N.new("ShaderNodeTexWave")
    weave_a.inputs["Scale"].default_value = 260.0
    weave_a.wave_type = "BANDS"
    L.new(pos, weave_a.inputs["Vector"])
    weave_b = N.new("ShaderNodeTexWave")
    weave_b.inputs["Scale"].default_value = 260.0
    weave_b.bands_direction = "Y"
    L.new(pos, weave_b.inputs["Vector"])
    h = math("ADD", math("MULTIPLY", weave_a.outputs["Fac"], 0.15, False), math("MULTIPLY", weave_b.outputs["Fac"], 0.15, False), False)
    h = math("ADD", h, math("MULTIPLY", folds, 1.2, False), False)
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 1.0
    bump.inputs["Distance"].default_value = 0.006
    L.new(h, bump.inputs["Height"])
    L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def build_live(meta):
    """Living skin for the players: warm, uneven tone (ruddier on the face,
    knuckles and knees), a dark stubble shadow over the jaw and upper lip,
    brows, freckles and moles, then the war on top: dirt and soot smudges,
    a few scratches and spatters of someone else's blood. Broad and contrasty,
    like the zombie skin, so it reads through the dither."""
    mat = bpy.data.materials.new("live")
    mat.use_nodes = True
    nt = mat.node_tree
    N = nt.nodes
    L = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    L.new(bsdf.outputs[0], out.inputs[0])
    pos = N.new("ShaderNodeTexCoord").outputs["Object"]

    def noise(scale, detail=4.0, rough=0.55, distort=0.0):
        n = N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        L.new(pos, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(fac, a, b):
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = a
        r.color_ramp.elements[0].color = (0, 0, 0, 1)
        r.color_ramp.elements[1].position = b
        r.color_ramp.elements[1].color = (1, 1, 1, 1)
        L.new(fac, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(col_a, col_b, fac):
        m = N.new("ShaderNodeMix")
        m.data_type = "RGBA"
        L.new(fac, m.inputs["Factor"])
        for sock, c in ((m.inputs[6], col_a), (m.inputs[7], col_b)):
            if isinstance(c, tuple):
                sock.default_value = c
            else:
                L.new(c, sock)
        return m.outputs[2]

    def math(op, a, b):
        m = N.new("ShaderNodeMath")
        m.operation = op
        m.use_clamp = True
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                L.new(v, m.inputs[i])
        return m.outputs[0]

    def near(point, radius, soft, scale=(1.0, 1.0, 1.0)):
        sub = N.new("ShaderNodeVectorMath")
        sub.operation = "SUBTRACT"
        L.new(pos, sub.inputs[0])
        sub.inputs[1].default_value = gd(point)
        mul = N.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        mul.inputs[1].default_value = scale
        L.new(sub.outputs[0], mul.inputs[0])
        ln = N.new("ShaderNodeVectorMath")
        ln.operation = "LENGTH"
        L.new(mul.outputs[0], ln.inputs[0])
        mr = N.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = radius
        mr.inputs["From Max"].default_value = radius + soft
        mr.inputs["To Min"].default_value = 1.0
        mr.inputs["To Max"].default_value = 0.0
        L.new(ln.outputs["Value"], mr.inputs["Value"])
        return mr.outputs["Result"]

    base = mix(lin((0.74, 0.55, 0.44)), lin((0.6, 0.42, 0.33)), ramp(noise(4.0, 5, 0.6), 0.3, 0.72))
    base = mix(base, lin((0.72, 0.42, 0.36)), math("MULTIPLY", ramp(noise(9.0, 4), 0.55, 0.75), 0.6))      # ruddy blotches
    mouth = meta["mouth"]
    eyes = meta["eyes"]
    # ruddier cheeks and nose
    face_c = (0.0, mouth[1] + 0.035, mouth[2] - 0.06)
    base = mix(base, lin((0.72, 0.4, 0.34)), math("MULTIPLY", near(face_c, 0.02, 0.04), 0.55))
    # stubble: a dark shadow over the jaw, chin and upper lip, speckled
    jaw_c = (0.0, mouth[1] - 0.03, mouth[2] - 0.04)
    stub = math("MULTIPLY", near(jaw_c, 0.035, 0.03, (1.0, 1.4, 1.0)), ramp(noise(260.0, 2), 0.35, 0.55))
    base = mix(base, lin((0.24, 0.18, 0.15)), math("MULTIPLY", stub, 0.85))
    # brows
    for e in eyes:
        bc = (e[0], e[1] + 0.022, e[2] - 0.01)
        base = mix(base, lin((0.2, 0.14, 0.1)), math("MULTIPLY", near(bc, 0.004, 0.006, (0.55, 2.2, 1.0)), 0.9))
    # freckles and moles
    base = mix(base, lin((0.48, 0.3, 0.22)), ramp(noise(90.0, 2), 0.72, 0.76))
    # dirt and soot: big smudges, darker low down and on the hands
    base = mix(base, lin((0.3, 0.25, 0.2)), math("MULTIPLY", ramp(noise(5.0, 6, 0.65), 0.55, 0.75), 0.75))
    base = mix(base, lin((0.18, 0.16, 0.15)), ramp(noise(11.0, 5, 0.6, 1.5), 0.7, 0.76))
    # scratches and blood spatter
    base = mix(base, lin((0.5, 0.12, 0.1)), ramp(noise(40.0, 3, 0.6, 3.0), 0.76, 0.79))
    base = mix(base, lin((0.32, 0.03, 0.03)), ramp(noise(18.0, 6, 0.7, 2.0), 0.73, 0.76))
    L.new(base, bsdf.inputs["Base Color"])
    # bump: pores, fine lines, stubble grain
    h = math("ADD", math("MULTIPLY", noise(300.0, 2), 0.3), math("MULTIPLY", noise(40.0, 6, 0.6), 0.5))
    h = math("ADD", h, math("MULTIPLY", stub, 0.25))
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.7
    bump.inputs["Distance"].default_value = 0.004
    L.new(h, bump.inputs["Height"])
    L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def build_veins(meta):
    """A white-on-black mask of veins for the Shade: a branching network of
    trunks with finer vessels off them, thickest over the torso, neck and arms.
    The game makes them glow."""
    mat = bpy.data.materials.new("veins")
    mat.use_nodes = True
    nt = mat.node_tree
    N = nt.nodes
    L = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    L.new(bsdf.outputs[0], out.inputs[0])
    tc = N.new("ShaderNodeTexCoord")
    pos = tc.outputs["Object"]

    def warped(scale, amount):
        nz = N.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = scale
        nz.inputs["Detail"].default_value = 3.0
        L.new(pos, nz.inputs["Vector"])
        sc = N.new("ShaderNodeVectorMath")
        sc.operation = "SCALE"
        sc.inputs["Scale"].default_value = amount
        L.new(nz.outputs["Color"], sc.inputs[0])
        add = N.new("ShaderNodeVectorMath")
        add.operation = "ADD"
        L.new(pos, add.inputs[0])
        L.new(sc.outputs[0], add.inputs[1])
        return add.outputs[0]

    def network(scale, width, warp_scale, warp_amt):
        vor = N.new("ShaderNodeTexVoronoi")
        vor.feature = "DISTANCE_TO_EDGE"
        vor.inputs["Scale"].default_value = scale
        L.new(warped(warp_scale, warp_amt), vor.inputs["Vector"])
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = 0.0
        r.color_ramp.elements[0].color = (1, 1, 1, 1)
        r.color_ramp.elements[1].position = width
        r.color_ramp.elements[1].color = (0, 0, 0, 1)
        L.new(vor.outputs["Distance"], r.inputs["Fac"])
        return r.outputs["Color"]

    def mask(scale, lo, hi):
        nz = N.new("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = scale
        nz.inputs["Detail"].default_value = 2.0
        L.new(pos, nz.inputs["Vector"])
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = lo
        r.color_ramp.elements[1].position = hi
        L.new(nz.outputs["Fac"], r.inputs["Fac"])
        return r.outputs["Color"]

    def mul(a, b):
        m = N.new("ShaderNodeMix")
        m.data_type = "RGBA"
        m.blend_type = "MULTIPLY"
        m.inputs["Factor"].default_value = 1.0
        L.new(a, m.inputs[6])
        L.new(b, m.inputs[7])
        return m.outputs[2]

    def add(a, b):
        m = N.new("ShaderNodeMix")
        m.data_type = "RGBA"
        m.blend_type = "LIGHTEN"
        m.inputs["Factor"].default_value = 1.0
        L.new(a, m.inputs[6])
        L.new(b, m.inputs[7])
        return m.outputs[2]

    trunks = mul(network(6.0, 0.03, 4.0, 0.06), mask(2.0, 0.35, 0.6))
    vessels = mul(network(15.0, 0.022, 9.0, 0.04), mask(3.5, 0.45, 0.65))
    capill = mul(network(32.0, 0.018, 20.0, 0.02), mask(5.0, 0.55, 0.7))
    L.new(add(add(trunks, vessels), capill), bsdf.inputs["Base Color"])
    return mat


def main():
    obj_path, json_path, out = sys.argv[1:4]
    size = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
    meta = json.load(open(json_path))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=obj_path, forward_axis="NEGATIVE_Z", up_axis="Y")
    ob = bpy.context.selected_objects[0]
    bpy.context.view_layer.objects.active = ob
    # only the skin gets baked: drop the teeth and eyes
    me = ob.data
    skin_slot = [i for i, m in enumerate(me.materials) if m and m.name.startswith("skin")]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in me.polygons:
        p.select = p.material_index not in skin_slot
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.delete(type="FACE")
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in me.polygons:
        p.use_smooth = True
    which = sys.argv[5] if len(sys.argv) > 5 else "skin"
    mat = {"skin": build_material, "cloth": build_cloth, "veins": build_veins, "live": build_live}[which](meta)
    me.materials.clear()
    me.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 4
    os.makedirs(out, exist_ok=True)
    passes = (("DIFFUSE", which + "_albedo.png", "sRGB"), ("NORMAL", which + "_normal.png", "Non-Color"))
    if which == "veins":
        passes = (("DIFFUSE", "veins_mask.png", "Non-Color"),)
    for kind, fname, cs in passes:
        img = bpy.data.images.new(kind, size, size, alpha=False)
        img.colorspace_settings.name = cs
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = img
        mat.node_tree.nodes.active = tex
        if kind == "DIFFUSE":
            sc.render.bake.use_pass_direct = False
            sc.render.bake.use_pass_indirect = False
            sc.render.bake.use_pass_color = True
        sc.render.bake.margin = 8
        bpy.ops.object.bake(type=kind)
        img.filepath_raw = os.path.join(out, fname)
        img.file_format = "PNG"
        img.save()
        mat.node_tree.nodes.remove(tex)
        print("baked", fname)


main()
