"""Checks the Blender pipeline end to end: boolean cuts, bevels, a high-to-low normal
bake, glTF export and a preview render. python3 tools/blender/selftest.py <out_dir>"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bl

out = sys.argv[1]
bl.OUT = out
bl.reset()
# high-poly: a receiver block with an ejection port, a cross-pin hole and rounded edges
hi = bl.box("hi", (0.16, 0.03, 0.05))
bl.cut(hi, bl.box("port", (0.06, 0.02, 0.018), loc=(0.01, -0.016, 0.006)))
bl.cut(hi, bl.cyl("pin", 0.004, 0.05, loc=(-0.05, 0, -0.012), rot=(1.5708, 0, 0)))
bl.bevel(hi, 0.003, segments=3)
bl.smooth(hi)
# low-poly: the plain block, carrying the high-poly's detail in a baked normal map
lo = bl.box("receiver", (0.16, 0.03, 0.05))
bl.bevel(lo, 0.003, segments=1)
bl.unwrap(lo)
bl.material(lo, "steel", (0.1, 0.1, 0.11), metallic=0.8, rough=0.45)
bl.bake(lo, "NORMAL", 512, high=hi, path=os.path.join(out, "receiver_n.png"))
bl.export([lo], "selftest")
print("hi tris", sum(len(p.vertices) - 2 for p in hi.data.polygons), "lo tris", sum(len(p.vertices) - 2 for p in lo.data.polygons))
bl.preview(os.path.join(out, "selftest.png"), [hi], size=(800, 400), side=False)
