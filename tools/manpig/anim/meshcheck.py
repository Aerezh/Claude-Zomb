# shared measurement helpers (imported by build/probe scripts)
import bpy, numpy as np
dom=None; me=None
def init():
    global dom, me
    me=[o for o in bpy.data.objects if o.type=='MESH'][0]
    vg={g.index:g.name for g in me.vertex_groups}
    d=[]
    for v in me.data.vertices:
        d.append(vg[max(v.groups,key=lambda g:g.weight).group] if v.groups else "")
    dom=np.array(d)
def pts():
    dg=bpy.context.evaluated_depsgraph_get(); ev=me.evaluated_get(dg); m=ev.to_mesh()
    a=np.empty(len(m.vertices)*3); m.vertices.foreach_get("co",a); ev.to_mesh_clear()
    return a.reshape(-1,3)
FING=["Thumb","Index","Mid","Ring","Pinky"]
def part(side, kind):
    if kind=="hand": return np.array([d.startswith(side+"_") and (d.endswith("Hand") or any(f in d for f in FING)) for d in dom])
    if kind=="foot": return np.array([d.startswith(side+"_") and ("Foot" in d or "Toe" in d) for d in dom])
    if kind=="knee": return np.array([d.startswith(side+"_") and ("Calf" in d or "Thigh" in d) for d in dom])
_mm = {}
def mins():
    p=pts(); out={"all":p[:,2].min()}
    if not _mm:
        for s in "LR":
            for k in ["hand","foot","knee"]: _mm[s+k]=part(s,k)
        _mm["body"]=np.array([not (d[:2] in ("L_","R_")) for d in dom])
    for k,m in _mm.items(): out[k]=p[m,2].min()
    return out
_parts = {}
def part_min(side, kind):
    k = (side, kind)
    if k not in _parts: _parts[k] = part(side, kind)
    return pts()[_parts[k], 2].min()
