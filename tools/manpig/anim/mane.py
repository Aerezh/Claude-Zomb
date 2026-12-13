# The Man Pig's hair curtain: the lank strands that hang from the right side of his head IN FRONT OF HIS RIGHT SHOULDER are
# skinned rigidly to Head in the source, so every forward move of the right arm (swipes, the rage slam, the bite's grab, the
# fours stance with the head down) ran the arm through them. curtain_weights() hands those strands over partly to the right
# shoulder and arm (they rest on it and are pushed by it), fading back to Head towards the scalp. Used by build_manpig.py on
# the game mesh and by check_clips.py on the decoded source mesh, so the audit sees what the game shows.
# Coordinates: the source bind pose (Blender armature space, unscaled, +Y forward, +Z up, +X his right).
import numpy as np

Z_TOP, Z_FULL = 0.80, 0.70      # Head bone at z 0.818: full hand-over below Z_FULL, none above Z_TOP
X_IN, X_FULL = 0.17, 0.22       # right side only (the head's midline is x ~0.04, the R shoulder joint x 0.22)
SHARE = {"R_Upperarm": 0.45, "R_Clavicle": 0.35, "Spine02": 0.20}
MAX_A = 0.5             # Head keeps at least half (it stays the dominant bone: the strands remain "head" for every audit)

def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0); return t * t * (3 - 2 * t)

def curtain_amount(P, hair):
    """per-vertex 0..1: how much of the Head weight moves to the shoulder (P: (n,3) rest positions, hair: bool mask)."""
    a = smooth(Z_TOP, Z_FULL, P[:, 2]) * smooth(X_IN, X_FULL, P[:, 0]) * (P[:, 1] > -0.02)
    return np.where(hair, MAX_A * a, 0.0)

def apply(ob, hair):
    """move curtain_amount() of each hair vertex's Head weight to SHARE (Blender object with vertex groups)."""
    me = ob.data; P = np.array([v.co[:] for v in me.vertices])
    A = curtain_amount(P, hair)
    head = ob.vertex_groups["Head"]; tgt = {n: ob.vertex_groups[n] for n in SHARE}
    n = 0
    for i in np.nonzero(A > 1e-4)[0]:
        v = me.vertices[int(i)]
        hw = next((g.weight for g in v.groups if g.group == head.index), 0.0)
        if hw <= 0: continue
        moved = hw * float(A[i]); head.add([int(i)], hw - moved, "REPLACE")
        for nm, k in SHARE.items():
            cur = next((g.weight for g in v.groups if g.group == tgt[nm].index), 0.0)
            tgt[nm].add([int(i)], cur + moved * k, "REPLACE")
        n += 1
    return n

def hair_mask_from_texture(ob):
    """dark texels on Head-weighted vertices (the build_manpig.py rule: albedo mean < 0.16 and Head weight > 0.3)."""
    me = ob.data; nv = len(me.vertices)
    gname = {g.index: g.name for g in ob.vertex_groups}
    hw = np.zeros(nv)
    for v in me.vertices:
        for g in v.groups:
            if gname[g.group] == "Head": hw[v.index] += g.weight
    tex = next(n for n in me.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE').image
    W, H = tex.size; px = np.array(tex.pixels[:]).reshape(H, W, 4)[:, :, :3]
    uvl = me.uv_layers.active.data; UV = np.zeros(len(uvl) * 2); uvl.foreach_get("uv", UV); UV = UV.reshape(-1, 2)
    LV = np.zeros(len(me.loops), np.int64); me.loops.foreach_get("vertex_index", LV); vuv = np.zeros((nv, 2)); vuv[LV] = UV
    col = px[np.clip((vuv[:, 1] * H).astype(int), 0, H - 1), np.clip((vuv[:, 0] * W).astype(int), 0, W - 1)]
    return (col.mean(1) < 0.16) & (hw > 0.3)
