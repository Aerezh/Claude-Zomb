"""
The world's surface textures, made in Blender: each is a procedural material
(noise, Voronoi cells, bricks, weaves, ramps) baked to a seamless image - its
noise is 4D, sampled round a torus (u and v each go once round a circle), so
the texture wraps perfectly both ways - with its height (for the shader's
bump: mortar, grain, cracks, gravel) in the alpha channel.

    python3 tools/blender/textures.py [names...]   -> assets/textures/<name>.png

Sizes are real: the game box-maps each texture at a known repeat (brick every
2 m, dirt every 2.5 m, wood every 1 m...), so a brick is a brick's size.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import bl

bpy = bl.bpy
OUT = os.path.join(bl.ROOT, "assets", "textures")


class T:
    """A node graph on the bake plane's material, with seamless helpers."""

    def __init__(self, mat):
        self.nt = mat.node_tree
        self.nt.nodes.clear()
        tc = self.nt.nodes.new("ShaderNodeTexCoord")
        sep = self.nt.nodes.new("ShaderNodeSeparateXYZ")
        self.nt.links.new(tc.outputs["UV"], sep.inputs[0])
        self.u, self.v = sep.outputs["X"], sep.outputs["Y"]
        self.cu = self.m("COSINE", self.m("MULTIPLY", self.u, math.tau))
        self.su = self.m("SINE", self.m("MULTIPLY", self.u, math.tau))
        self.cv = self.m("COSINE", self.m("MULTIPLY", self.v, math.tau))
        self.sv = self.m("SINE", self.m("MULTIPLY", self.v, math.tau))
        self.out = self.nt.nodes.new("ShaderNodeOutputMaterial")
        self.emit = self.nt.nodes.new("ShaderNodeEmission")
        self.nt.links.new(self.emit.outputs[0], self.out.inputs[0])

    # ---- plumbing
    def m(self, op, a, b=0.0, c=None):
        n = self.nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, x in enumerate((a, b) if c is None else (a, b, c)):
            if isinstance(x, (int, float)):
                n.inputs[i].default_value = x
            else:
                self.nt.links.new(x, n.inputs[i])
        return n.outputs[0]

    def add(self, *xs):
        r = xs[0]
        for x in xs[1:]:
            r = self.m("ADD", r, x)
        return r

    def mul(self, a, b):
        return self.m("MULTIPLY", a, b)

    def smooth(self, x, lo, hi):
        """0 below lo, 1 above hi, smooth between."""
        n = self.nt.nodes.new("ShaderNodeMapRange")
        n.interpolation_type = "SMOOTHSTEP"
        self.nt.links.new(x, n.inputs["Value"])
        n.inputs["From Min"].default_value = lo
        n.inputs["From Max"].default_value = hi
        return n.outputs[0]

    def vec(self, x, y, z):
        n = self.nt.nodes.new("ShaderNodeCombineXYZ")
        for i, s in enumerate((x, y, z)):
            if isinstance(s, (int, float)):
                n.inputs[i].default_value = s
            else:
                self.nt.links.new(s, n.inputs[i])
        return n.outputs[0]

    def torus(self, ru, rv, off=0.0, warp=None):
        """Seamless 4D coordinates: (Ru cos 2pi u, Ru sin 2pi u, Rv cos 2pi v) and W = Rv sin 2pi v.
        Ru / Rv set how many features fit across / along. warp: (socket, amount) shifts u."""
        cu, su = self.cu, self.su
        if warp is not None:
            a = self.m("MULTIPLY", self.add(self.u, self.mul(warp[0], warp[1])), math.tau)
            cu, su = self.m("COSINE", a), self.m("SINE", a)
        x = self.add(self.mul(cu, ru), off)
        y = self.add(self.mul(su, ru), off * 1.7)
        z = self.add(self.mul(self.cv, rv), off * 2.3)
        w = self.add(self.mul(self.sv, rv), off * 3.1)
        return self.vec(x, y, z), w

    def noise(self, ru, rv, scale=1.0, detail=6.0, rough=0.55, distort=0.0, off=0.0, warp=None):
        v, w = self.torus(ru, rv, off, warp)
        n = self.nt.nodes.new("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        self.nt.links.new(v, n.inputs["Vector"])
        self.nt.links.new(w, n.inputs["W"])
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        return n.outputs["Fac"]

    def cells(self, ru, rv, scale=1.0, feature="F1", off=0.0, rand=1.0, out="Distance"):
        v, w = self.torus(ru, rv, off)
        n = self.nt.nodes.new("ShaderNodeTexVoronoi")
        n.voronoi_dimensions = "4D"
        n.feature = feature
        self.nt.links.new(v, n.inputs["Vector"])
        self.nt.links.new(w, n.inputs["W"])
        n.inputs["Scale"].default_value = scale
        n.inputs["Randomness"].default_value = rand
        return n.outputs[out]

    def crack(self, ru, rv, scale, width, off=0.0):
        """Thin dark lines between Voronoi cells: 1 on a crack, 0 elsewhere."""
        f1 = self.cells(ru, rv, scale, "F1", off)
        f2 = self.cells(ru, rv, scale, "F2", off)
        return self.m("SUBTRACT", 1.0, self.smooth(self.m("SUBTRACT", f2, f1), 0.0, width))

    def ramp(self, fac, stops):
        """stops: [(pos, (r, g, b)), ...] (linear colours)."""
        r = self.nt.nodes.new("ShaderNodeValToRGB")
        els = r.color_ramp.elements
        while len(els) < len(stops):
            els.new(0.5)
        for e, (p, c) in zip(els, stops):
            e.position = p
            e.color = (*c, 1.0)
        self.nt.links.new(fac, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(self, a, b, f, blend="MIX"):
        n = self.nt.nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        for i, x in ((0, f), (6, a), (7, b)):
            if isinstance(x, (int, float)):
                n.inputs[i].default_value = x
            elif isinstance(x, tuple):
                n.inputs[i].default_value = (*x, 1.0)
            else:
                self.nt.links.new(x, n.inputs[i])
        return n.outputs[2]

    def scale_col(self, c, k):
        return self.mix(c, (k, k, k) if isinstance(k, float) else k, 1.0, "MULTIPLY")

    def stripes(self, axis, count, width=0.5):
        """Periodic stripes: count across the tile along u or v (1 in a stripe)."""
        x = self.u if axis == "u" else self.v
        s = self.m("SINE", self.m("MULTIPLY", x, math.tau * count))
        return self.smooth(s, 1.0 - 2.0 * width - 0.05, 1.0 - 2.0 * width + 0.05)

    def bricks(self, nx, ny, mortar, warp_amt=0.0):
        """A running-bond brick pattern, exactly nx bricks by ny courses per tile.
        Returns (mortar mask 0..1 (1 = mortar), per-brick random 0..1)."""
        b = self.nt.nodes.new("ShaderNodeTexBrick")
        b.offset = 0.5
        b.offset_frequency = 2
        b.squash = 1.0
        b.squash_frequency = 1
        uu, vv = self.u, self.v
        if warp_amt:
            uu = self.add(uu, self.mul(self.m("SUBTRACT", self.noise(6, 6, 2.0, 4, 0.5, off=7.0), 0.5), warp_amt))
            vv = self.add(vv, self.mul(self.m("SUBTRACT", self.noise(6, 6, 2.0, 4, 0.5, off=9.0), 0.5), warp_amt))
        self.nt.links.new(self.vec(uu, vv, 0.0), b.inputs["Vector"])
        b.inputs["Scale"].default_value = 1.0
        b.inputs["Brick Width"].default_value = 1.0 / nx
        b.inputs["Row Height"].default_value = 1.0 / ny
        b.inputs["Mortar Size"].default_value = mortar
        b.inputs["Mortar Smooth"].default_value = 0.4
        b.inputs["Bias"].default_value = 0.0
        b.inputs["Color1"].default_value = (0, 0, 0, 1)
        b.inputs["Color2"].default_value = (1, 1, 1, 1)
        b.inputs["Mortar"].default_value = (1, 1, 1, 1)
        sep = self.nt.nodes.new("ShaderNodeSeparateColor")
        self.nt.links.new(b.outputs["Color"], sep.inputs[0])
        return b.outputs["Fac"], sep.outputs[0]


# ---------------------------------------------------------------- the textures
# each returns (colour, height 0..1)

def dirt(t):
    # damp, dark soil: clods, packed patches, gravel and small stones, a few twigs
    base = t.noise(3, 3, 2.0, 8, 0.6)
    col = t.ramp(base, [(0.25, (0.05, 0.035, 0.022)), (0.6, (0.11, 0.08, 0.052)), (0.85, (0.15, 0.115, 0.08))])
    damp = t.smooth(t.noise(2, 2, 1.4, 4, 0.5, off=3.0), 0.5, 0.65)
    col = t.mix(col, t.scale_col(col, 0.55), damp)
    stones = t.cells(18, 18, 1.0, "F1", off=11.0)
    stone_m = t.m("SUBTRACT", 1.0, t.smooth(stones, 0.18, 0.3))
    stone_c = t.ramp(t.noise(30, 30, 1.0, 3, 0.5, off=5.0), [(0.3, (0.12, 0.11, 0.1)), (0.7, (0.26, 0.24, 0.21))])
    col = t.mix(col, stone_c, t.mul(stone_m, t.smooth(t.noise(5, 5, 1.0, 3, 0.5, off=21.0), 0.45, 0.55)))
    grit = t.cells(70, 70, 1.0, "F1", off=31.0)
    grit_m = t.m("SUBTRACT", 1.0, t.smooth(grit, 0.1, 0.25))
    col = t.mix(col, (0.2, 0.18, 0.15), t.mul(grit_m, 0.5))
    twig = t.smooth(t.noise(40, 2, 1.0, 2, 0.4, off=41.0), 0.71, 0.73)
    col = t.mix(col, (0.07, 0.05, 0.03), t.mul(twig, 0.8))
    h = t.add(t.mul(base, 0.5), t.mul(t.mul(stone_m, 0.6), t.smooth(t.noise(5, 5, 1.0, 3, 0.5, off=21.0), 0.45, 0.55)), t.mul(grit_m, 0.15), t.mul(t.noise(25, 25, 1.0, 4, 0.6, off=51.0), 0.25))
    return col, t.m("MULTIPLY", h, 0.7)


def concrete(t):
    base = t.noise(4, 4, 2.0, 8, 0.55)
    col = t.ramp(base, [(0.3, (0.21, 0.205, 0.19)), (0.7, (0.33, 0.32, 0.3))])
    agg = t.cells(60, 60, 1.0, "F1", off=3.0, out="Color")
    sep = t.nt.nodes.new("ShaderNodeSeparateColor")
    t.nt.links.new(agg, sep.inputs[0])
    col = t.mix(col, t.scale_col(col, 0.8), t.smooth(sep.outputs[0], 0.7, 0.75))
    pits = t.m("SUBTRACT", 1.0, t.smooth(t.cells(90, 90, 1.0, "F1", off=9.0), 0.04, 0.1))
    col = t.mix(col, (0.06, 0.06, 0.055), t.mul(pits, t.smooth(t.noise(8, 8, 1.0, 3, 0.5, off=4.0), 0.5, 0.6)))
    stain = t.smooth(t.noise(2, 5, 1.2, 6, 0.6, off=13.0), 0.55, 0.75)
    col = t.mix(col, (0.08, 0.075, 0.06), t.mul(stain, 0.7))
    cr = t.mul(t.crack(4, 4, 1.0, 0.02, off=17.0), t.smooth(t.noise(3, 3, 1.0, 3, 0.5, off=23.0), 0.55, 0.62))
    col = t.mix(col, (0.04, 0.04, 0.04), cr)
    h = t.add(t.mul(base, 0.3), t.mul(t.noise(40, 40, 1.0, 5, 0.6, off=27.0), 0.3), t.mul(pits, -0.3), t.mul(cr, -0.6))
    return col, t.add(t.mul(h, 0.8), 0.4)


def brick(t):
    # 2 m tile: 9 bricks by 30 courses (a 222 x 67 mm module)
    mortar, rnd = t.bricks(9, 30, 0.0035, warp_amt=0.002)
    tone = t.ramp(rnd, [(0.0, (0.17, 0.055, 0.035)), (0.5, (0.24, 0.085, 0.05)), (1.0, (0.3, 0.13, 0.08))])
    face = t.noise(30, 30, 1.0, 6, 0.6, off=3.0)
    col = t.mix(tone, t.scale_col(tone, 0.65), t.smooth(face, 0.55, 0.8))
    soot = t.smooth(t.noise(2, 4, 1.0, 5, 0.6, off=5.0), 0.5, 0.75)
    col = t.mix(col, (0.03, 0.025, 0.02), t.mul(soot, 0.75))
    effl = t.smooth(t.noise(3, 3, 1.0, 5, 0.6, off=9.0), 0.66, 0.8)
    col = t.mix(col, (0.35, 0.33, 0.3), t.mul(effl, 0.45))
    chips = t.smooth(t.noise(60, 60, 1.0, 3, 0.5, off=11.0), 0.66, 0.72)
    mm = t.m("MAXIMUM", mortar, t.mul(chips, t.smooth(mortar, 0.0, 0.2)))
    col = t.mix(col, t.ramp(t.noise(40, 40, 1.0, 4, 0.5, off=13.0), [(0.3, (0.12, 0.115, 0.1)), (0.7, (0.2, 0.19, 0.17))]), mm)
    h = t.add(t.m("SUBTRACT", 1.0, mm), t.mul(face, 0.15))
    return col, t.mul(h, 0.85)


def _wood(t, light, dark, weather=0.4, char=0.0):
    # grain runs along v (the plank's length): features stretched 12:1
    g = t.noise(4, 0.5, 1.0, 4, 0.45, distort=0.15)
    rings = t.m("FRACT", t.mul(g, 22.0))                    # growth rings cut lengthwise: long lines
    lines = t.smooth(rings, 0.55, 0.92)
    fine = t.noise(60, 1.5, 1.0, 3, 0.5, off=31.0)             # the open grain between them
    streak = t.noise(5, 0.25, 1.0, 3, 0.5, off=37.0)           # long lighter and darker streaks: readable from afar
    col = t.mix(light, t.scale_col(light, 0.85), fine)
    col = t.mix(col, t.scale_col(light, 0.55), t.smooth(streak, 0.35, 0.75))
    col = t.mix(col, t.scale_col(dark, 0.6), t.mul(lines, 0.95))
    col = t.mix(col, dark, t.mul(t.smooth(t.noise(14, 2, 1.0, 4, 0.5, off=3.0), 0.6, 0.85), 0.6))
    knot_d = t.cells(2, 1, 1.0, "F1", off=7.0)
    knot = t.m("SUBTRACT", 1.0, t.smooth(knot_d, 0.05, 0.11))
    col = t.mix(col, t.scale_col(dark, 0.6), knot)
    grey = t.smooth(t.noise(2, 1.5, 1.0, 5, 0.6, off=9.0), 0.66 - weather * 0.15, 0.85 - weather * 0.15)
    col = t.mix(col, (0.15, 0.14, 0.125), t.mul(grey, 0.55))
    split = t.smooth(t.noise(24, 0.6, 1.0, 3, 0.5, off=13.0), 0.74, 0.76)
    col = t.mix(col, (0.02, 0.015, 0.01), split)
    if char:
        burnt = t.smooth(t.noise(3, 1.2, 1.0, 4, 0.5, off=19.0), 0.66 - char * 0.1, 0.8 - char * 0.1)
        col = t.mix(col, (0.025, 0.02, 0.016), t.mul(burnt, 0.7))
    nail = t.m("SUBTRACT", 1.0, t.smooth(t.cells(3, 3, 1.0, "F1", off=23.0), 0.01, 0.018))
    col = t.mix(col, (0.06, 0.03, 0.02), nail)
    h = t.add(t.mul(lines, -0.35), t.mul(fine, 0.25), t.mul(t.noise(30, 3, 1.0, 5, 0.6, off=29.0), 0.2), t.mul(split, -0.6), t.mul(nail, -0.5), t.mul(knot, 0.1))
    return col, t.add(h, 0.55)


def wood(t):
    return _wood(t, (0.2, 0.13, 0.07), (0.08, 0.05, 0.025), 0.5)


def darkwood(t):
    return _wood(t, (0.085, 0.055, 0.035), (0.03, 0.02, 0.012), 0.25, char=0.3)


def _paint(t, paint, rust_amt, scratch=0.5):
    base = t.noise(4, 4, 1.0, 6, 0.55)
    col = t.mix(paint, tuple(c * 0.75 for c in paint), base)
    rust_m = t.smooth(t.noise(3, 3, 1.4, 8, 0.65, distort=0.5, off=3.0), 0.66 - rust_amt * 0.25, 0.7 - rust_amt * 0.25)
    rcol = t.ramp(t.noise(30, 30, 1.0, 6, 0.7, off=5.0), [(0.3, (0.06, 0.022, 0.008)), (0.7, (0.2, 0.075, 0.025))])
    col = t.mix(col, rcol, rust_m)
    runs = t.smooth(t.noise(16, 1.5, 1.0, 4, 0.5, off=7.0), 0.66, 0.8)        # streaks down (v)
    col = t.mix(col, rcol, t.mul(runs, rust_amt * 0.7))
    scr = t.smooth(t.noise(60, 2, 1.0, 2, 0.4, off=11.0), 0.77, 0.79)
    col = t.mix(col, (0.3, 0.3, 0.31), t.mul(scr, scratch))
    h = t.add(t.mul(rust_m, -0.25), t.mul(t.noise(20, 20, 1.0, 5, 0.6, off=13.0), 0.2), t.mul(scr, -0.2))
    return col, t.add(h, 0.6)


def metal(t):
    return _paint(t, (0.3, 0.31, 0.32), 0.35)          # (tinted in the game: keep it neutral)


def olive(t):
    return _paint(t, (0.07, 0.08, 0.035), 0.3, 0.7)


def gunmetal(t):
    base = t.noise(1, 30, 1.0, 5, 0.5)                   # brushed across u
    col = t.mix((0.06, 0.06, 0.065), (0.1, 0.1, 0.105), base)
    oil = t.smooth(t.noise(3, 3, 1.0, 5, 0.6, off=3.0), 0.55, 0.75)
    col = t.mix(col, (0.025, 0.025, 0.028), t.mul(oil, 0.7))
    pit = t.smooth(t.noise(5, 5, 1.2, 8, 0.65, off=5.0), 0.7, 0.74)
    col = t.mix(col, (0.12, 0.045, 0.015), pit)
    scr = t.smooth(t.noise(50, 3, 1.0, 2, 0.4, off=11.0), 0.78, 0.8)
    col = t.mix(col, (0.22, 0.22, 0.23), t.mul(scr, 0.6))
    return col, t.add(t.mul(base, 0.15), t.mul(pit, -0.3), 0.6)


def rust(t):
    base = t.noise(6, 6, 1.0, 8, 0.65, distort=0.4)
    col = t.ramp(base, [(0.2, (0.04, 0.012, 0.004)), (0.5, (0.13, 0.045, 0.012)), (0.75, (0.24, 0.09, 0.025)), (0.95, (0.3, 0.16, 0.06))])
    flake = t.crack(10, 10, 1.0, 0.03, off=5.0)
    col = t.mix(col, (0.025, 0.01, 0.005), t.mul(flake, 0.8))
    pits = t.m("SUBTRACT", 1.0, t.smooth(t.cells(50, 50, 1.0, "F1", off=7.0), 0.05, 0.12))
    col = t.mix(col, (0.03, 0.01, 0.005), t.mul(pits, 0.6))
    return col, t.add(t.mul(base, 0.6), t.mul(flake, -0.3), t.mul(pits, -0.3), 0.1)


def rock(t):
    # the mine: dark stone in tilted strata, fractured into blocks, ochre and iron
    # stains seeping down, flecks of mineral, wet where the water runs
    strata = t.noise(1.5, 8, 1.0, 6, 0.6, distort=0.8)
    col = t.ramp(strata, [(0.2, (0.03, 0.028, 0.026)), (0.5, (0.075, 0.068, 0.06)), (0.8, (0.12, 0.105, 0.088))])
    big = t.noise(2, 2, 1.0, 8, 0.6, off=3.0)
    col = t.mix(col, t.scale_col(col, 0.55), t.smooth(big, 0.45, 0.7))
    ochre = t.smooth(t.noise(3, 1.2, 1.0, 6, 0.6, off=5.0), 0.6, 0.78)
    col = t.mix(col, (0.16, 0.085, 0.03), t.mul(ochre, 0.65))
    cr = t.crack(3, 3, 1.0, 0.025, off=7.0)
    blocks = t.cells(3, 3, 1.0, "F1", off=7.0)
    col = t.mix(col, (0.01, 0.01, 0.01), cr)
    fleck = t.m("SUBTRACT", 1.0, t.smooth(t.cells(80, 80, 1.0, "F1", off=11.0), 0.03, 0.07))
    col = t.mix(col, (0.3, 0.28, 0.24), t.mul(fleck, t.smooth(t.noise(6, 6, 1.0, 3, 0.5, off=13.0), 0.55, 0.62)))
    h = t.add(t.mul(blocks, 0.45), t.mul(strata, 0.3), t.mul(cr, -0.6), t.mul(t.noise(25, 25, 1.0, 6, 0.65, off=17.0), 0.25))
    return col, h


def coal(t):
    facets = t.cells(10, 10, 1.0, "F1", off=3.0, out="Color")
    sep = t.nt.nodes.new("ShaderNodeSeparateColor")
    t.nt.links.new(facets, sep.inputs[0])
    col = t.ramp(sep.outputs[0], [(0.0, (0.008, 0.008, 0.01)), (0.8, (0.03, 0.03, 0.035)), (1.0, (0.08, 0.08, 0.09))])
    seam = t.smooth(t.noise(1, 10, 1.0, 5, 0.6, off=5.0), 0.6, 0.66)
    col = t.mix(col, (0.06, 0.05, 0.04), t.mul(seam, 0.6))
    cr = t.crack(10, 10, 1.0, 0.04, off=3.0)
    col = t.mix(col, (0.0, 0.0, 0.0), cr)
    return col, t.add(t.mul(sep.outputs[0], 0.5), t.mul(cr, -0.5), 0.3)


def stone(t):
    base = t.noise(5, 5, 1.0, 8, 0.6)
    col = t.ramp(base, [(0.3, (0.13, 0.13, 0.12)), (0.7, (0.24, 0.235, 0.22))])
    spk = t.cells(70, 70, 1.0, "F1", off=3.0, out="Color")
    sep = t.nt.nodes.new("ShaderNodeSeparateColor")
    t.nt.links.new(spk, sep.inputs[0])
    col = t.mix(col, (0.05, 0.05, 0.05), t.smooth(sep.outputs[0], 0.82, 0.86))
    col = t.mix(col, (0.4, 0.39, 0.37), t.smooth(sep.outputs[1], 0.88, 0.92))
    lichen = t.smooth(t.noise(4, 4, 1.0, 8, 0.65, off=5.0), 0.62, 0.68)
    col = t.mix(col, (0.12, 0.13, 0.06), t.mul(lichen, 0.7))
    grime = t.smooth(t.noise(2, 5, 1.0, 5, 0.6, off=7.0), 0.55, 0.8)
    col = t.mix(col, (0.03, 0.03, 0.025), t.mul(grime, 0.6))
    cr = t.mul(t.crack(3, 3, 1.0, 0.015, off=9.0), t.smooth(t.noise(3, 3, 1.0, 3, 0.5, off=11.0), 0.5, 0.6))
    col = t.mix(col, (0.02, 0.02, 0.02), cr)
    return col, t.add(t.mul(base, 0.4), t.mul(t.noise(40, 40, 1.0, 5, 0.6, off=13.0), 0.3), t.mul(cr, -0.5), 0.2)


def bark(t):
    # pine bark: long plates (along v) split by deep fissures
    plates = t.cells(6, 1.5, 1.0, "F1", off=3.0)
    fis = t.crack(6, 1.5, 1.0, 0.06, off=3.0)
    col = t.ramp(t.noise(12, 3, 1.0, 6, 0.6, off=5.0), [(0.3, (0.07, 0.045, 0.03)), (0.7, (0.14, 0.095, 0.06))])
    col = t.mix(col, (0.18, 0.16, 0.14), t.mul(t.smooth(plates, 0.2, 0.5), 0.35))
    col = t.mix(col, (0.012, 0.008, 0.006), fis)
    moss = t.smooth(t.noise(3, 2, 1.0, 6, 0.6, off=7.0), 0.66, 0.74)
    col = t.mix(col, (0.06, 0.08, 0.03), t.mul(moss, 0.6))
    return col, t.add(t.mul(plates, 0.4), t.mul(fis, -0.7), t.mul(t.noise(30, 8, 1.0, 5, 0.6, off=9.0), 0.25), 0.4)


def snow(t):
    base = t.noise(3, 3, 1.0, 6, 0.55)
    col = t.mix((0.6, 0.64, 0.72), (0.8, 0.83, 0.88), base)
    ripple = t.noise(2, 14, 1.0, 3, 0.5, off=3.0)                  # wind ripples
    col = t.mix(col, (0.52, 0.56, 0.66), t.mul(t.smooth(ripple, 0.55, 0.7), 0.5))
    spark = t.m("SUBTRACT", 1.0, t.smooth(t.cells(120, 120, 1.0, "F1", off=5.0), 0.02, 0.05))
    col = t.mix(col, (1.0, 1.0, 1.0), t.mul(spark, t.smooth(t.noise(30, 30, 1.0, 2, 0.5, off=7.0), 0.6, 0.65)))
    return col, t.add(t.mul(base, 0.4), t.mul(ripple, 0.3), 0.2)


def sandbag(t):
    w = t.mul(t.stripes("u", 64, 0.5), t.stripes("v", 64, 0.5))
    weave = t.add(t.mul(t.stripes("u", 64, 0.5), 0.5), t.mul(t.stripes("v", 64, 0.5), 0.5))
    col = t.mix((0.13, 0.1, 0.06), (0.22, 0.17, 0.1), weave)
    dirt = t.smooth(t.noise(3, 3, 1.0, 6, 0.6, off=3.0), 0.5, 0.75)
    col = t.mix(col, (0.06, 0.045, 0.03), t.mul(dirt, 0.7))
    return col, t.add(t.mul(weave, 0.5), t.mul(w, 0.2), 0.2)


def cloth(t):
    weave = t.add(t.mul(t.stripes("u", 128, 0.5), 0.5), t.mul(t.stripes("v", 128, 0.5), 0.5))
    col = t.mix((0.24, 0.24, 0.23), (0.34, 0.34, 0.33), weave)
    col = t.mix(col, (0.12, 0.11, 0.1), t.mul(t.smooth(t.noise(3, 3, 1.0, 6, 0.6, off=3.0), 0.5, 0.75), 0.6))
    return col, t.add(t.mul(weave, 0.5), 0.3)


def canvas_kit(t):
    weave = t.add(t.mul(t.stripes("u", 96, 0.55), 0.5), t.mul(t.stripes("v", 96, 0.45), 0.5))
    col = t.mix((0.25, 0.25, 0.24), (0.36, 0.36, 0.35), weave)
    col = t.mix(col, (0.15, 0.14, 0.12), t.mul(t.smooth(t.noise(4, 4, 1.0, 5, 0.6, off=3.0), 0.55, 0.8), 0.5))
    return col, t.add(t.mul(weave, 0.5), 0.3)


# gun finishes (the guns not modelled from photos yet): brushed along u
def _gun(t, c, grain, wear):
    b = t.noise(1, 40, 1.0, 5, 0.5)
    col = t.mix(c, tuple(x * (1 + grain) for x in c), b)
    w = t.smooth(t.noise(4, 4, 1.0, 6, 0.6, off=3.0), 0.7 - wear * 0.2, 0.75 - wear * 0.2)
    col = t.mix(col, (0.25, 0.25, 0.26), t.mul(w, wear))
    return col, t.add(t.mul(b, 0.2), 0.5)


def blued(t):
    return _gun(t, (0.02, 0.022, 0.03), 0.6, 0.15)


def parkerized(t):
    col, h = _gun(t, (0.018, 0.02, 0.018), 0.2, 0.3)
    grit = t.noise(80, 80, 1.0, 3, 0.6, off=9.0)
    return t.mix(col, t.scale_col(col, 1.4), t.mul(grit, 0.5)), t.add(t.mul(grit, 0.3), 0.4)


def stainless(t):
    return _gun(t, (0.27, 0.28, 0.3), 0.3, 0.2)


def chrome(t):
    return _gun(t, (0.25, 0.26, 0.28), 0.15, 0.1)


def polymer(t):
    st = t.noise(90, 90, 1.0, 3, 0.6)
    col = t.mix((0.014, 0.014, 0.016), (0.03, 0.03, 0.034), st)
    return col, t.add(t.mul(st, 0.5), 0.3)


def gunwood(t):
    return _wood(t, (0.16, 0.07, 0.03), (0.05, 0.02, 0.01), 0.05)


SPECS = {  # name: (maker, size)
    "dirt": (dirt, 1024), "concrete": (concrete, 1024), "brick": (brick, 1024), "wood": (wood, 1024), "darkwood": (darkwood, 1024),
    "metal": (metal, 1024), "olive": (olive, 512), "gunmetal": (gunmetal, 512), "rust": (rust, 512), "rock": (rock, 1024),
    "coal": (coal, 512), "stone": (stone, 1024), "bark": (bark, 512), "snow": (snow, 1024), "sandbag": (sandbag, 512),
    "cloth": (cloth, 512), "canvas_kit": (canvas_kit, 512), "blued": (blued, 512), "parkerized": (parkerized, 512),
    "stainless": (stainless, 512), "chrome": (chrome, 512), "polymer": (polymer, 512), "gunwood": (gunwood, 512),
}


MEANS = os.path.join(os.path.dirname(__file__), "ref", "texture_means.json")


def match_tone(name, srgb):
    """Bring the texture's average colour (linear) to the old texture's, which every
    material's tint and the lighting were tuned against: same overall tone, new detail."""
    if not os.path.exists(MEANS):
        return srgb
    import json
    ref = json.load(open(MEANS)).get(name)
    if not ref:
        return srgb
    lin = np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)
    k = np.array(ref) / np.maximum(lin.reshape(-1, 3).mean(axis=0), 1e-5)
    lin = np.clip(lin * k, 0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)


def bake(name, maker, size):
    bl.reset()
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    plane = bpy.context.object
    mat = bpy.data.materials.new(name)
    plane.data.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 1
    t = T(mat)
    col, h = maker(t)
    out = []
    for what, sock, data in (("col", col, False), ("h", h, True)):
        if not hasattr(sock, "links"):     # (a colour socket or a value socket)
            pass
        hv = sock
        if what == "h":
            c = t.nt.nodes.new("ShaderNodeCombineXYZ")
            for i in range(3):
                t.nt.links.new(sock, c.inputs[i])
            hv = c.outputs[0]
        t.nt.links.new(hv, t.emit.inputs["Color"])
        img = bpy.data.images.new("%s_%s" % (name, what), size, size, is_data=data)
        tn = t.nt.nodes.new("ShaderNodeTexImage")
        tn.image = img
        t.nt.nodes.active = tn
        bl._active(plane)
        bpy.ops.object.bake(type="EMIT", margin=0)
        a = np.array(img.pixels[:]).reshape(size, size, 4)[::-1]     # (Blender's rows go bottom up)
        out.append(a)
        t.nt.nodes.remove(tn)
    rgba = np.concatenate([match_tone(name, out[0][..., :3]), np.clip(out[1][..., :1], 0, 1)], axis=2)
    os.makedirs(OUT, exist_ok=True)
    p = os.path.join(OUT, name + ".png")
    Image.fromarray((np.clip(rgba, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(p)
    print("wrote", os.path.relpath(p, bl.ROOT))


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(SPECS)
    for n in names:
        mk, size = SPECS[n]
        bake(n, mk, size)


if __name__ == "__main__":
    main()
