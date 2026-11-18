"""
Procedural surface materials for the world's assets (Blender node graphs, baked
to textures by kit.run): painted steel that rusts in patches and wears through
at the edges, weathered wood with its grain along an axis, burlap, concrete,
rubber, dirty glass, bare steel. Each takes the object's own coordinates, so a
part's look doesn't depend on where it stands.
"""
import bpy


class _G:
    def __init__(self, o, name):
        self.mat = bpy.data.materials.new(name)
        self.nt = self.mat.node_tree
        self.bsdf = self.nt.nodes.get("Principled BSDF")
        tc = self.nt.nodes.new("ShaderNodeTexCoord")
        self.co = tc.outputs["Object"]
        o.data.materials.clear()
        o.data.materials.append(self.mat)

    def node(self, kind, **inputs):
        n = self.nt.nodes.new(kind)
        for k, v in inputs.items():
            if hasattr(v, "is_linked") or hasattr(v, "links"):     # a socket
                self.nt.links.new(v, n.inputs[k])
            else:
                n.inputs[k].default_value = v
        return n

    def noise(self, scale, detail=6.0, rough=0.6, vec=None, distort=0.0):
        n = self.node("ShaderNodeTexNoise", Scale=scale, Detail=detail, Roughness=rough, Distortion=distort)
        self.nt.links.new(vec or self.co, n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(self, fac, a, b, pa=0.0, pb=1.0):
        r = self.nt.nodes.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = pa
        r.color_ramp.elements[0].color = (*a, 1.0) if len(a) == 3 else a
        r.color_ramp.elements[1].position = pb
        r.color_ramp.elements[1].color = (*b, 1.0) if len(b) == 3 else b
        self.nt.links.new(fac, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(self, a, b, fac, blend="MIX"):
        m = self.nt.nodes.new("ShaderNodeMix")
        m.data_type = "RGBA"
        m.blend_type = blend
        for i, v in ((0, fac), (6, a), (7, b)):
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            elif isinstance(v, tuple):
                m.inputs[i].default_value = (*v, 1.0) if len(v) == 3 else v
            else:
                self.nt.links.new(v, m.inputs[i])
        return m.outputs[2]

    def math(self, op, a, b=0.0):
        n = self.nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                self.nt.links.new(v, n.inputs[i])
        return n.outputs[0]

    def scaled(self, sx, sy, sz):
        m = self.node("ShaderNodeVectorMath")
        m.operation = "MULTIPLY"
        self.nt.links.new(self.co, m.inputs[0])
        m.inputs[1].default_value = (sx, sy, sz)
        return m.outputs[0]

    def edges(self, lo=0.5, hi=0.56):
        """Convex edges (the mesh's pointiness), 0..1: where paint wears through."""
        g = self.nt.nodes.new("ShaderNodeNewGeometry")
        return self.ramp(g.outputs["Pointiness"], (0, 0, 0), (1, 1, 1), lo, hi)

    def out(self, col, rough=0.7, metal=0.0):
        self.nt.links.new(col, self.bsdf.inputs["Base Color"])
        self.bsdf.inputs["Roughness"].default_value = rough
        self.bsdf.inputs["Metallic"].default_value = metal
        return self.mat


def paint_rust(o, paint=(0.5, 0.5, 0.5), rust=0.4, scale=1.0, name="paint"):
    g = _G(o, name)
    var = g.noise(6.0 * scale, 4, 0.5)
    base = g.mix(paint, tuple(c * 0.75 for c in paint), var)
    patches = g.noise(2.2 * scale, 8, 0.65, distort=0.6)
    rmask = g.ramp(patches, (0, 0, 0), (1, 1, 1), 0.62 - rust * 0.25, 0.7 - rust * 0.25)
    rcol = g.ramp(g.noise(18.0 * scale, 6, 0.7), (0.16, 0.07, 0.03), (0.42, 0.2, 0.08))
    wear = g.edges()
    streak = g.noise(1.0, 4, 0.5, vec=g.scaled(14 * scale, 14 * scale, 1.5 * scale))     # run-off streaks, down the sides
    smask = g.ramp(streak, (0, 0, 0), (0.6, 0.6, 0.6), 0.58, 0.75)
    m = g.mix(base, rcol, rmask)
    m = g.mix(m, rcol, smask)
    m = g.mix(m, rcol, wear)
    return g.out(m, 0.6, 0.3)


def wood(o, light=(0.46, 0.34, 0.21), dark=(0.24, 0.16, 0.1), axis="X", weathered=0.4, scale=1.0, name="wood"):
    g = _G(o, name)
    s = {"X": (1.0, 9.0, 9.0), "Y": (9.0, 1.0, 9.0), "Z": (9.0, 9.0, 1.0)}[axis]
    v = g.scaled(s[0] * scale, s[1] * scale, s[2] * scale)
    w = g.node("ShaderNodeTexWave", Scale=3.0, Distortion=6.0, Detail=4.0, **{"Detail Scale": 2.0})
    w.wave_type = "BANDS"
    w.bands_direction = "X" if axis != "X" else "Y"
    g.nt.links.new(v, w.inputs["Vector"])
    grain = g.ramp(w.outputs["Fac"], dark, light, 0.15, 0.85)
    fine = g.noise(1.0, 8, 0.7, vec=g.scaled(*(c * 6 * scale for c in s)))
    grain = g.mix(grain, g.ramp(fine, (0.5, 0.5, 0.5), (1, 1, 1)), 0.5, "MULTIPLY")
    wm = g.ramp(g.noise(1.6 * scale, 6, 0.6), (0, 0, 0), (1, 1, 1), 0.55 - weathered * 0.3, 0.75 - weathered * 0.3)
    m = g.mix(grain, (0.36, 0.34, 0.31), wm)                   # weathered grey
    dirt = g.ramp(g.noise(3.0 * scale, 6, 0.6), (0, 0, 0), (0.5, 0.5, 0.5), 0.55, 0.8)
    m = g.mix(m, (0.1, 0.08, 0.06), dirt)
    return g.out(m, 0.85)


def burlap(o, base=(0.5, 0.42, 0.28), name="burlap"):
    g = _G(o, name)
    a = g.node("ShaderNodeTexWave", Scale=110.0, Distortion=0.6, Detail=1.0)
    a.bands_direction = "X"
    b = g.node("ShaderNodeTexWave", Scale=110.0, Distortion=0.6, Detail=1.0)
    b.bands_direction = "Y"
    g.nt.links.new(g.co, a.inputs["Vector"])
    g.nt.links.new(g.co, b.inputs["Vector"])
    weave = g.math("MULTIPLY", a.outputs["Fac"], b.outputs["Fac"])
    c = g.mix(tuple(x * 0.7 for x in base), base, g.math("POWER", weave, 0.5))
    dirt = g.ramp(g.noise(3.0, 6, 0.6), (0, 0, 0), (0.7, 0.7, 0.7), 0.5, 0.78)
    c = g.mix(c, (0.18, 0.14, 0.1), dirt)
    return g.out(c, 0.95)


def concrete(o, base=(0.55, 0.54, 0.5), stains=0.5, name="concrete"):
    g = _G(o, name)
    c = g.mix(base, tuple(x * 0.82 for x in base), g.noise(9.0, 8, 0.7))
    vor = g.node("ShaderNodeTexVoronoi", Scale=40.0)
    g.nt.links.new(g.co, vor.inputs["Vector"])
    pits = g.ramp(vor.outputs["Distance"], (1, 1, 1), (0, 0, 0), 0.0, 0.08)
    c = g.mix(c, (0.3, 0.3, 0.28), g.math("MULTIPLY", pits, 0.6))
    st = g.ramp(g.noise(1.0, 4, 0.5, vec=g.scaled(6, 6, 0.8)), (0, 0, 0), (stains, stains, stains), 0.55, 0.8)
    c = g.mix(c, (0.2, 0.19, 0.16), st)
    c = g.mix(c, tuple(x * 1.15 for x in base), g.edges(0.5, 0.58))     # chipped edges show fresh
    return g.out(c, 0.9)


def plain(o, col, var=0.15, scale=8.0, rough=0.7, metal=0.0, name="plain"):
    g = _G(o, name)
    c = g.mix(col, tuple(x * (1 - var) for x in col), g.noise(scale, 6, 0.6))
    return g.out(c, rough, metal)


def steel(o, col=(0.3, 0.3, 0.32), rust=0.2, name="steel"):
    g = _G(o, name)
    c = g.mix(col, tuple(x * 0.8 for x in col), g.noise(10.0, 6, 0.6))
    rmask = g.ramp(g.noise(5.0, 8, 0.65), (0, 0, 0), (1, 1, 1), 0.66 - rust * 0.3, 0.72 - rust * 0.3)
    c = g.mix(c, (0.3, 0.14, 0.06), rmask)
    return g.out(c, 0.55, 0.6)
