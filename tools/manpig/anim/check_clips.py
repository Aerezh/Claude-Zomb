# Man Pig clip audit: self-intersection, joint limits, planted-contact sliding, ground penetration, pops.
# usage: python3 -I -B check_clips.py <manpig_decoded.glb> <clips.glb> [clips2.glb ...] [--clips=a,b] [--out=r.json] [--root=check_c.json]
#        [--quiet] [--mesh=assets/enemies/manpig/manpig.glb (audit the game's LOD0 instead of the decoded source mesh)]
# Every clip of the GLBs (the builders' manpig_anim_a.glb / manpig_anim_b.glb) is played on the decoded mesh with
# its real skin weights (Blender armature modifier), frame by frame:
#  - SELF-INTERSECTION: triangle/triangle intersections (BVH overlap of the skinned mesh with itself). A pair is
#    ignored when the two triangles share a vertex, already intersect in the bind pose (hair cards, claws), belong
#    to the same hand or foot, or are a joint fold: their weighted bones are neighbours (parent/child or siblings
#    in the weighted-bone tree, unweighted twist/neck bones collapsed) AND they lie within FOLD_R of each other in
#    the bind pose. Left limb against right limb is never a fold. Flagged pairs are grouped by body-region pair;
#    depth = deepest vertex of one side inside the other (flood-filled from the intersecting triangles, nearest-
#    face normal test), area = area of the triangles involved. ISSUE when depth >= SI_DEPTH.
#  - JOINTS: knee/elbow signed bend (hyperextension = bending past straight the wrong way), bend-plane off the
#    hinge axis, twist of every weighted joint relative to its bind relation (candy-wrapper), shoulder swing.
#  - CONTACTS: any hand/foot whose lowest vertex is within PLANT_Z of the floor is planted; the slide is the
#    accumulated per-frame horizontal motion of the least-moving contact vertex (handles heel/toe roll), in world
#    space with the game's root motion for the clip added (ROOT below).
#  - GROUND: lowest vertex below -GROUND_TOL.
#  - POPS: per-bone angular speed (relative to its weighted parent) spiking against both neighbouring frames (> POP_DEG
#    and > 2.5x both neighbours); the largest vertex accelerations are listed.
# Units in the report: cm IN GAME (the mesh is 1 u tall unscaled, x2 in game: 1 u = 200 cm).
import sys, os, math, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
import mp_common as C

CM = 200.0             # u -> cm in game
FOLD_R = 0.09          # u: joint-fold radius (bind-pose centroid distance) for neighbouring bones
SI_DEPTH = 1.0         # cm: self-intersection issue threshold
SI_DEPTH_FOLD = 3.0    # cm: for parent/child bone regions past FOLD_R (deep flexion squash: armpit, back of knee)
PLANT_Z = 0.008        # u above the floor = planted
SLIDE_MAX = 2.0        # cm
GROUND_TOL = 0.004     # u (0.8 cm)
POP_DEG = 10.0         # deg/frame spike
FPS = 30.0

# game root motion per clip (u, Blender armature space +Y forward): (dx, dy, yaw_deg) of the body at frame f.
def _fwd(v): return lambda f: (0.0, v * f, 0.0)
def _skid(f):          # MC.SKID_DECEL_FRAMES 24: 9.75 m/s (4.875 u/s) -> 0, linear decel
    t = min(f, 24.0) / FPS; T = 24.0 / FPS; v0 = 4.875
    return (0.0, v0 * t - 0.5 * v0 / T * t * t, 0.0)
def _stun(f):          # MC.STUN_KNOCK 0.5 m knocked back over 0-6 (ease-out)
    u = min(f, 6.0) / 6.0; return (0.0, -0.25 * (1 - (1 - u) ** 2), 0.0)
def _bite(f):          # MC.BITE_LUNGE 0.35 m ease-out over 0-7 (all limbs airborne)
    u = min(f, 7.0) / 7.0; return (0.0, 0.175 * (1 - (1 - u) ** 2), 0.0)
ROOT = {"walk": _fwd(0.7 / 30), "walk_back": _fwd(-1.6 / 30), "charge_run": _fwd(4.875 / 30),
        "turn_left": lambda f: (0.0, 0.0, 3.75 * min(24, f)), "turn_right": lambda f: (0.0, 0.0, -3.75 * min(24, f)),
        "skid": _skid, "stun": _stun, "bite": _bite}
EXTRA_ROOT = {}        # tabled root motion of other builders' clips: a builder's check_*.json next to a clip GLB (its
                       # "root_motion_u" {clip: [backward distance u per frame]}) is read automatically; --root=<json> adds more
def _table(tab):       # backward travel table (u, along -Y) -> root fn; held at the last value past the end
    return lambda f: (0.0, -float(tab[min(int(round(f)), len(tab) - 1)]), 0.0)
def load_root_json(path):
    try: d = json.load(open(path))
    except Exception: return
    for k, v in (d.get("root_motion_u") or {}).items(): EXTRA_ROOT[k] = _table(v)
# slides that ARE the motion (reported as "designed", not as issues): the skid (hands and feet fixed in body space while
# the game decelerates the body), the charge windup's two hoof scrapes and its claws raking in before the launch
DESIGNED = {"skid": [("*", 1, 26)], "charge_windup": [("R_foot", 9, 26), ("L_hand", 20, 26), ("R_hand", 15, 26)],
            # death v4: the stuck-hog thrash paddles the under (L) foot and claws the under hand along the floor (28-120)
            "death": [("L_foot", 28, 120), ("L_hand", 26, 100)]}
ADDITIVE = ["add_hit_front", "add_hit_back", "add_twitch_snort", "add_twitch_hackles"]
LOOPS = ["idle", "walk", "walk_back", "charge_run"]

def args():
    a = sys.argv[1:]; o = {"glbs": [], "clips": None, "out": None, "quiet": False}
    o["src"] = a[0]
    for x in a[1:]:
        if x.startswith("--clips="): o["clips"] = x.split("=", 1)[1].split(",")
        elif x.startswith("--out="): o["out"] = x.split("=", 1)[1]
        elif x == "--quiet": o["quiet"] = True
        elif x.startswith("--root="): o.setdefault("roots", []).append(x.split("=", 1)[1])
        elif x.startswith("--mesh="): o["mesh"] = x.split("=", 1)[1]
        else: o["glbs"].append(x)
    return o

# ---------------------------------------------------------------- mesh / regions
MESH = None; TRIS = None; VW = None; BONES = None; DOM = None; TRI_DOM = None; TRI_SET = None
REGION = {}; TRI_REG = None; ADJ = None; REST_CO = None; DIST = None; VNEI = None; BASE = set()
def region_of(b):
    if b in ("Hip", "Pelvis", "Waist", "Spine01", "Spine02"): return "torso"
    if b == "Head": return "head"
    s = b[:2]
    if "Clavicle" in b: return s + "shoulder"
    if "Upperarm" in b: return s + "upperarm"
    if "Forearm" in b: return s + "forearm"
    if b.endswith("Hand") or any(f in b for f in ("Thumb", "Index", "Mid", "Ring", "Pinky")): return s + "hand"
    if "Thigh" in b: return s + "thigh"
    if "Calf" in b: return s + "calf"
    if "Foot" in b or "Toe" in b: return s + "foot"
    return "other"

def setup_mesh():
    global MESH, TRIS, BONES, DOM, TRI_DOM, TRI_SET, TRI_REG, ADJ, REST_CO, DIST, VNEI
    MESH = bpy.data.objects.get("manpig_lod0") or next(o for o in bpy.data.objects if o.type == 'MESH')
    m = MESH.data; m.calc_loop_triangles()
    TRIS = np.array([t.vertices[:] for t in m.loop_triangles], dtype=np.int64)
    gname = {g.index: g.name for g in MESH.vertex_groups}
    nv = len(m.vertices); BONES = sorted({gname[g.group] for v in m.vertices for g in v.groups if g.weight > 0})
    bi = {b: i for i, b in enumerate(BONES)}
    W = np.zeros((nv, len(BONES)))
    for v in m.vertices:
        for g in v.groups:
            if g.weight > 0 and gname[g.group] in bi: W[v.index, bi[gname[g.group]]] += g.weight
    DOM = W.argmax(1)
    if os.environ.get("MANE") == "0" and "Head" in bi:
        # the game mesh carries the hair-curtain weights (mane.py): for the ignore sets the curtain (Head-dominant vertices)
        # counts as Head only, so its contacts with the R shoulder/arm are measured, never excused as a shared bone
        import mane
        hd = DOM == bi["Head"]
        for n in mane.SHARE:
            if n in bi: W[hd, bi[n]] = 0.0
    tw = W[TRIS].sum(1)                                  # (T, B)
    TRI_DOM = tw.argmax(1)
    TRI_SET = [frozenset(np.nonzero(W[t].max(0) >= 0.05)[0].tolist()) for t in TRIS]
    TRI_REG = np.array([region_of(BONES[d]) for d in TRI_DOM])
    # collapsed weighted-bone tree (unweighted bones skipped), virtual root
    par = {}
    for b in BONES:
        p = C.arm.data.bones[b].parent
        while p is not None and p.name not in bi: p = p.parent
        par[b] = p.name if p is not None else "_root"
    nodes = BONES + ["_root"]; ni = {b: i for i, b in enumerate(nodes)}
    G = {b: set() for b in nodes}
    for b, p in par.items(): G[b].add(p); G[p].add(b)
    DIST = np.full((len(nodes), len(nodes)), 99, dtype=np.int64)
    for s in nodes:
        DIST[ni[s], ni[s]] = 0; fr = [s]; d = 0
        while fr:
            d += 1; nx = []
            for x in fr:
                for y in G[x]:
                    if DIST[ni[s], ni[y]] == 99: DIST[ni[s], ni[y]] = d; nx.append(y)
            fr = nx
    DIST = DIST[:len(BONES), :len(BONES)]
    REST_CO = np.array([v.co[:] for v in m.vertices])
    VNEI = [[] for _ in range(nv)]
    for e in m.edges: a, b = e.vertices; VNEI[a].append(b); VNEI[b].append(a)
    # the game mesh's hair-curtain weights (mane.py, also applied by build_manpig.py) are applied AFTER the regions and the
    # ignore sets are taken from the source weights: the curtain stays "head" and is never excused as sharing a bone with the arm
    if os.environ.get("MANE", "1") != "0":
        import mane; print("MANE curtain vertices reweighted:", mane.apply(MESH, mane.hair_mask_from_texture(MESH)))

def lr(b): return b[:2] if b[:2] in ("L_", "R_") and region_of(b) not in ("L_shoulder", "R_shoulder") else ""
HANDFOOT = {}
def ignored(i, j):
    """structural ignore rule for an intersecting pair (bind-pose geometry is BASE)."""
    a, b = TRI_DOM[i], TRI_DOM[j]; ra, rb = TRI_REG[i], TRI_REG[j]
    if ra == rb and (ra.endswith("hand") or ra.endswith("foot")): return True
    if TRI_SET[i] & TRI_SET[j]:
        return True
    ba, bb = BONES[a], BONES[b]
    cross = lr(ba) and lr(bb) and lr(ba) != lr(bb)
    cd = np.linalg.norm(REST_CO[TRIS[i]].mean(0) - REST_CO[TRIS[j]].mean(0))
    if cross: return cd < 0.03                                    # crotch seam only
    d = min(DIST[x, y] for x in TRI_SET[i] for y in TRI_SET[j])
    return d <= 2 and cd < FOLD_R

def coords():
    dg = bpy.context.evaluated_depsgraph_get(); ev = MESH.evaluated_get(dg); me = ev.to_mesh()
    a = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", a); ev.to_mesh_clear()
    return a.reshape(-1, 3)

def overlaps(co):
    t = BVHTree.FromPolygons([tuple(v) for v in co], TRIS.tolist(), all_triangles=True)
    out = []
    for i, j in t.overlap(t):
        if i >= j: continue
        if set(TRIS[i]) & set(TRIS[j]): continue
        out.append((i, j))
    return out

def tri_area(co, ids):
    if not len(ids): return 0.0
    T = co[TRIS[list(ids)]]; return float(0.5 * np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1).sum())

TRI_OF_V = None
def rings(tris, region, k):
    """triangle set grown by k vertex rings, staying in `region`."""
    global TRI_OF_V
    if TRI_OF_V is None:
        TRI_OF_V = [[] for _ in range(len(REST_CO))]
        for ti, t in enumerate(TRIS):
            for v in t: TRI_OF_V[v].append(ti)
    cur = set(tris)
    for _ in range(k):
        vs = set(TRIS[list(cur)].ravel().tolist()); nxt = set(cur)
        for v in vs:
            for ti in TRI_OF_V[v]:
                if TRI_REG[ti] == region: nxt.add(ti)
        cur = nxt
    return cur

def parity_inside(tb, p, d, maxd=0.4):
    """a ray from p AWAY from the nearest wall must cross the patch an odd number of times (rules out open sheets
    such as the hair cards and the cut ends of a region tube)."""
    d = d.normalized(); o = p + d * 1e-5; hits = 0
    for _ in range(8):
        loc, nor, idx, dist = tb.ray_cast(o, d, maxd)
        if loc is None: break
        hits += 1; o = loc + d * 1e-5
    return hits % 2 == 1

def depth_into(co, tris_a, tris_b):
    """deepest vertex of A's side inside B's surface near the intersection. B patch = the intersecting B triangles
    grown by 8 rings (core = 4 rings); A is flood-filled from its intersecting triangles through its own region,
    a vertex counting as inside when its nearest patch face is a core face and it lies behind that face."""
    rb = TRI_REG[next(iter(tris_b))]; ra = TRI_REG[next(iter(tris_a))]
    core = rings(tris_b, rb, 4); patch = sorted(rings(core, rb, 4)); coreset = set(core)
    tb = BVHTree.FromPolygons([tuple(v) for v in co], TRIS[patch].tolist(), all_triangles=True)
    seed = set(TRIS[list(tris_a)].ravel().tolist()); seen = set(); best = 0.0; stack = list(seed); n = 0
    while stack and n < 3000:
        v = stack.pop()
        if v in seen: continue
        seen.add(v); n += 1
        loc, nor, idx, dist = tb.find_nearest(Vector(co[v]), 0.1)
        if loc is None or patch[idx] not in coreset: continue
        pv = Vector(co[v])
        if (pv - loc).dot(nor) >= 0: continue
        if not parity_inside(tb, pv, pv - loc if dist > 1e-6 else -nor): continue
        best = max(best, dist)
        for w in VNEI[v]:
            if w not in seen and region_of(BONES[DOM[w]]) == ra: stack.append(w)
    return best

CHAIN_PAIRS = {("head", "torso"), ("L_shoulder", "torso"), ("R_shoulder", "torso"), ("L_shoulder", "L_upperarm"),
               ("R_shoulder", "R_upperarm"), ("L_forearm", "L_upperarm"), ("R_forearm", "R_upperarm"), ("L_forearm", "L_hand"),
               ("R_forearm", "R_hand"), ("L_thigh", "torso"), ("R_thigh", "torso"), ("L_calf", "L_thigh"), ("R_calf", "R_thigh"),
               ("L_calf", "L_foot"), ("R_calf", "R_foot")}
def is_fold(ra, rb): return tuple(sorted((ra, rb))) in CHAIN_PAIRS and "head" not in (ra, rb)

REGT = {}
def region_tris(r):
    if r not in REGT: REGT[r] = np.nonzero(TRI_REG == r)[0]
    return REGT[r]

# ---------------------------------------------------------------- joints
CHAIN = {"L_knee": ("L_Thigh", "L_Calf", "L_Foot"), "R_knee": ("R_Thigh", "R_Calf", "R_Foot"),
         "L_elbow": ("L_Upperarm", "L_Forearm", "L_Hand"), "R_elbow": ("R_Upperarm", "R_Forearm", "R_Hand")}
TWIST_LIM = {"Hand": 75, "Forearm": 75, "Upperarm": 80, "Thigh": 55, "Calf": 40, "Foot": 50, "Head": 70, "Spine": 35, "Waist": 35}
def wparent(b):
    p = C.arm.data.bones[b].parent
    while p is not None and p.name not in BONES: p = p.parent
    return p.name if p is not None else None
REL0 = {}; SIGN0 = {}
def joint_rest():
    for b in BONES:
        p = wparent(b)
        if p: REL0[b] = (C.REST[p].to_3x3().inverted() @ C.REST[b].to_3x3())
    for k, (a, b, c) in CHAIN.items():
        u1 = C.REST[b].translation - C.REST[a].translation; u2 = C.REST[c].translation - C.REST[b].translation
        n = u1.cross(u2); x = C.REST[a].to_3x3().col[0]
        SIGN0[k] = 1.0 if n.dot(x) >= 0 else -1.0
def twist_of(R):
    q = R.to_quaternion(); return math.degrees(2 * math.atan2(q.y, q.w)) if abs(q.w) > 1e-9 or abs(q.y) > 1e-9 else 0.0
def wrap(a): return (a + 180) % 360 - 180
def joints():
    P = C.P; out = {}
    for k, (a, b, c) in CHAIN.items():
        u1 = P[b].head - P[a].head; u2 = P[c].head - P[b].head
        ang = math.degrees(u1.angle(u2)); n = u1.cross(u2); x = P[a].matrix.to_3x3().col[0]
        sg = SIGN0[k] * (1.0 if n.dot(x) >= 0 else -1.0)
        off = math.degrees(min(n.angle(x), n.angle(-x))) if n.length > 1e-6 else 0.0
        out[k] = (round(ang * sg, 1), round(off, 1))
    tw = {}
    for b, R0 in REL0.items():
        p = wparent(b); R = P[p].matrix.to_3x3().inverted() @ P[b].matrix.to_3x3()
        D = R0.inverted() @ R; t = wrap(twist_of(D))
        q = D.to_quaternion(); sw = math.degrees(2 * math.acos(min(1.0, math.sqrt(q.w * q.w + q.y * q.y))))
        tw[b] = (round(t, 1), round(sw, 1))
    return out, tw

# ---------------------------------------------------------------- clips
def import_actions(glbs):
    names = []
    for g in glbs:
        before = set(bpy.data.objects); ab = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=g)
        for o in [o for o in bpy.data.objects if o not in before]: bpy.data.objects.remove(o, do_unlink=True)
        for a in bpy.data.actions:
            if a not in ab: a.use_fake_user = True; names.append(a.name)
    return names

def set_action(act):
    C.reset(); C.arm.animation_data.action = act
    if hasattr(C.arm.animation_data, "action_slot") and len(act.slots): C.arm.animation_data.action_slot = act.slots[0]

def sample_fc(act, f):
    """local (rot, loc) per bone from an action at frame f (for additive clips)"""
    out = {}
    fcs = act.fcurves if hasattr(act, "fcurves") else None
    if fcs is None or not len(fcs):
        fcs = [fc for l in act.layers for s in l.strips for cb in s.channelbags for fc in cb.fcurves]
    for fc in fcs:
        dp = fc.data_path
        if not dp.startswith('pose.bones["'): continue
        b = dp.split('"')[1]; d = out.setdefault(b, {"q": [1, 0, 0, 0], "l": [0, 0, 0]})
        if dp.endswith("rotation_quaternion"): d["q"][fc.array_index] = fc.evaluate(f)
        elif dp.endswith("location"): d["l"][fc.array_index] = fc.evaluate(f)
    return out

def root_tf(name, f):
    fn = ROOT.get(name) or EXTRA_ROOT.get(name)
    if fn is None: return Matrix.Identity(3), Vector((0, 0, 0))
    dx, dy, yaw = fn(f); return Matrix.Rotation(math.radians(yaw), 3, 'Z'), Vector((dx, dy, 0))

PARTS = {}
def parts():
    if not PARTS:
        vr = np.array([region_of(BONES[d]) for d in DOM])
        for s in "LR":
            PARTS[s + "_hand"] = np.nonzero(vr == s + "_hand")[0]; PARTS[s + "_foot"] = np.nonzero(vr == s + "_foot")[0]
    return PARTS

def in_designed(name, part, f):
    return any((p == "*" or p == part) and a < f <= b for p, a, b in DESIGNED.get(name, []))

def check_clip(name, act, base=None, quiet=False):
    n = int(round(act.frame_range[1])) if act is not None else 0; scn = bpy.context.scene
    frames = list(range(n + 1)); SI = {}; si_frames = {}; J = []; TW = []; Wco = []; Lco = []; rot = []; minz = []
    for f in frames:
        if act is None:                                  # a static pose (base)
            C.arm.animation_data.action = None
            for pb in C.P: pb.rotation_quaternion, pb.location = base[pb.name]
            C.upd()
        elif base is None:
            set_action(act); scn.frame_set(f)
        else:
            C.arm.animation_data.action = None
            s = sample_fc(act, f)
            for pb in C.P:
                q0, l0 = base[pb.name]; d = s.get(pb.name)
                if d: pb.rotation_quaternion = q0 @ Quaternion(d["q"]); pb.location = l0 + Vector(d["l"])
                else: pb.rotation_quaternion = q0; pb.location = l0
            C.upd()
        co = coords()
        R, T = root_tf(name, f); w = (np.array(R) @ co.T).T + np.array(T)
        Wco.append(w); Lco.append(co); minz.append(float(co[:, 2].min()))
        j, tw = joints(); J.append(j); TW.append(tw)
        rot.append({b: ((C.P[wparent(b)].matrix.to_3x3().inverted() @ C.P[b].matrix.to_3x3()).to_quaternion() if wparent(b)
                        else C.P[b].matrix.to_quaternion()) for b in BONES})       # local to the weighted parent: a pop is reported once
        # self-intersection
        groups = {}
        for i, k in overlaps(co):
            if (i, k) in BASE or ignored(i, k): continue
            ra, rb = sorted((TRI_REG[i], TRI_REG[k]))
            if ra == TRI_REG[i]: ga, gb = i, k
            else: ga, gb = k, i
            g = groups.setdefault((ra, rb), [set(), set()]); g[0].add(ga); g[1].add(gb)
        for (ra, rb), (A, B) in groups.items():
            if ra == rb and ra in ("torso", "head"): continue
            if os.environ.get("SI_DUMP") == "%s:%s~%s:%d" % (name, ra, rb, f):     # debug: the intersecting triangles' bind-pose centroids
                for side, T_ in ((ra, A), (rb, B)):
                    c = REST_CO[TRIS[sorted(T_)]].mean(1)
                    print("SI_DUMP", side, len(T_), "rest centroid mean", np.round(c.mean(0), 3).tolist(), "min", np.round(c.min(0), 3).tolist(),
                          "max", np.round(c.max(0), 3).tolist(), "dominant bones", sorted({BONES[TRI_DOM[t]] for t in T_}),
                          "hair %" if os.environ.get("HAIR_MASK") else "", round(100 * float(np.load(os.environ["HAIR_MASK"])[TRIS[sorted(T_)]].all(1).mean()), 1) if os.environ.get("HAIR_MASK") else "")
            d = max(depth_into(co, A, B), depth_into(co, B, A))
            area = tri_area(co, A | B)
            key = ra + "~" + rb; e = SI.setdefault(key, {"frames": [], "max_depth_cm": 0.0, "max_area_cm2": 0.0, "worst_frame": None,
                                                         "fold": is_fold(ra, rb)})
            dc = d * CM; ac = area * CM * CM
            e["frames"].append(f)
            if dc > e["max_depth_cm"]: e["max_depth_cm"] = round(dc, 2); e["worst_frame"] = f
            e["max_area_cm2"] = round(max(e["max_area_cm2"], ac), 1)
            si_frames.setdefault(f, []).append((key, round(dc, 2), round(ac, 1)))
    # ---- contacts (world, with root motion)
    pt = parts(); slides = []
    for part, idx in pt.items():
        seg = None
        for fi, f in enumerate(frames):
            z = Wco[fi][idx, 2]; planted = z.min() < PLANT_Z
            if planted and seg is None: seg = [f, f, 0.0, 0.0]
            elif planted:
                prev = Wco[fi - 1][idx]; cur = Wco[fi][idx]
                cm = (z < PLANT_Z) & (prev[:, 2] < PLANT_Z)
                if cm.any():
                    dxy = np.linalg.norm((cur - prev)[cm, :2], axis=1).min()
                    if os.environ.get("SLIDE_DUMP") == "%s:%s" % (name, part):
                        print("SLIDE_DUMP f=%d dxy=%.2f cm contacts=%d" % (f, dxy * CM, int(cm.sum())))
                    if in_designed(name, part, f): seg[3] += dxy        # designed slide (skid, scrape): kept apart
                    else: seg[2] += dxy
                seg[1] = f
            if (not planted or fi == len(frames) - 1) and seg is not None:
                if seg[1] > seg[0]: slides.append((part, seg[0], seg[1], round(seg[2] * CM, 2), round(seg[3] * CM, 2)))
                seg = None
    # ---- joints
    jiss = []
    for k in CHAIN:
        ang = [J[i][k][0] for i in range(len(frames))]; off = [J[i][k][1] for i in range(len(frames))]
        lo = min(ang); hi = max(ang)
        jiss.append({"joint": k, "bend_min": lo, "bend_max": hi, "frame_min": frames[int(np.argmin(ang))], "off_hinge_max": max(off),
                     "frame_off": frames[int(np.argmax(off))]})
    twr = {}
    for b in REL0:
        t = [TW[i][b][0] for i in range(len(frames))]; s = [TW[i][b][1] for i in range(len(frames))]
        ia = int(np.argmax(np.abs(t))); twr[b] = {"twist_max": t[ia], "twist_frame": frames[ia], "swing_max": max(s), "swing_frame": frames[int(np.argmax(s))]}
    # ---- pops
    pops = []
    sz = len(frames)
    loop = name in LOOPS
    def ang(a, b): return math.degrees(2 * math.acos(min(1.0, abs(a.dot(b)))))
    for b in BONES:
        sp = [ang(rot[i][b], rot[i + 1][b]) for i in range(sz - 1)]
        if loop and sz > 2: sp = sp + [ang(rot[0][b], rot[1][b])]
        for i in range(len(sp)):
            p = sp[i - 1] if i > 0 else (sp[-1] if loop else 0.0); nx = sp[i + 1] if i + 1 < len(sp) else (sp[0] if loop else 0.0)
            if sp[i] > POP_DEG and sp[i] > 2.5 * max(p, nx, 1.0):
                pops.append((b, i, i + 1, round(sp[i], 1), round(max(p, nx), 1)))
    acc = []
    for i in range(1, sz - 1):
        a = np.linalg.norm(Lco[i + 1] - 2 * Lco[i] + Lco[i - 1], axis=1); acc.append((round(float(a.max()) * CM, 2), i))
    acc.sort(reverse=True)
    res = {"frames": n, "self_intersection": SI, "si_issues": {k: v for k, v in SI.items() if v["max_depth_cm"] >= (SI_DEPTH_FOLD if v["fold"] else SI_DEPTH)},
           "si_per_frame": {f: v for f, v in si_frames.items()},
           "contacts": slides, "slide_issues": [s for s in slides if s[3] > SLIDE_MAX],
           "slide_designed": [s for s in slides if s[4] > 0],
           "ground_min_cm": round(min(minz) * CM, 2), "ground_min_frame": int(np.argmin(minz)),
           "ground_issue_frames": [f for f, z in zip(frames, minz) if z < -GROUND_TOL],
           "joints": jiss, "hyperextension": [j for j in jiss if j["bend_min"] < -2.0],
           "twist": twr, "twist_issues": {b: v for b, v in twr.items() if abs(v["twist_max"]) > next((l for k, l in TWIST_LIM.items() if k in b), 90)},
           "pops": pops, "acc_top_cm": acc[:5]}
    res["n_issues"] = (len(res["si_issues"]) + len(res["slide_issues"]) + (1 if res["ground_issue_frames"] else 0) + len(res["hyperextension"])
                       + len(res["twist_issues"]) + len(pops))
    if not quiet:
        print("CLIP %-20s frames %3d issues %d" % (name, n, res["n_issues"]))
        for k, v in sorted(res["si_issues"].items(), key=lambda kv: -kv[1]["max_depth_cm"]):
            print("   SI   %-26s depth %5.2f cm area %6.1f cm2 frames %d..%d (%d f) worst %s" % (k, v["max_depth_cm"], v["max_area_cm2"], v["frames"][0], v["frames"][-1], len(v["frames"]), v["worst_frame"]))
        for s in res["slide_issues"]: print("   SLIDE %s %d-%d %.2f cm (+%.2f cm designed)" % s)
        if res["ground_issue_frames"]: print("   GROUND min %.2f cm at %d, frames %s" % (res["ground_min_cm"], res["ground_min_frame"], res["ground_issue_frames"][:12]))
        for j in res["hyperextension"]: print("   HYPEREXT", j)
        for b, v in res["twist_issues"].items(): print("   TWIST %s %s" % (b, v))
        for p in pops: print("   POP %s %d->%d %.1f deg (neighbours %.1f)" % p)
    return res

def main():
    o = args(); t0 = time.time()
    if o.get("mesh"):       # audit the GAME mesh (manpig.glb's manpig_lod0: decimated, curtain weights already in it)
        C.load(o["mesh"]); os.environ["MANE"] = "0"
        for ob in [x for x in bpy.data.objects if x.type == 'MESH' and x.name != "manpig_lod0"]: bpy.data.objects.remove(ob, do_unlink=True)
    else:
        C.load(o["src"])
    setup_mesh(); joint_rest()
    MESH.modifiers[0].show_viewport = True
    for i, k in overlaps(coords() if False else np.array([v.co[:] for v in MESH.data.vertices])): BASE.add((i, k))
    for g in o["glbs"]:
        dd = os.path.dirname(os.path.abspath(g))
        for fn in sorted(os.listdir(dd)):
            if fn.startswith("check_") and fn.endswith(".json"): load_root_json(os.path.join(dd, fn))
    for r in o.get("roots", []): load_root_json(r)
    names = import_actions(o["glbs"])
    if o["clips"]: names = [n for n in names if n in o["clips"]]
    base = {}
    for b in ("stalk", "fours", "rear"):
        C.build_pose(C.POSES[b]); C.yawfix(); base[b] = {pb.name: (pb.rotation_quaternion.copy(), pb.location.copy()) for pb in C.P}
    rep = {"_meta": {"units": "cm in game (x2 scale)", "fold_r_u": FOLD_R, "si_depth_cm": SI_DEPTH, "plant_z_u": PLANT_Z,
                     "slide_max_cm": SLIDE_MAX, "baseline_pairs": len(BASE)}}
    for b in base:
        if o["clips"] is None or ("pose_" + b) in o["clips"]: rep["pose_" + b] = check_clip("pose_" + b, None, base[b], o["quiet"])
    for nm in names:
        act = bpy.data.actions[nm]
        if nm in ADDITIVE:
            for b in ("stalk", "fours"): rep[nm + "@" + b] = check_clip(nm + "@" + b, act, base[b], o["quiet"])
        else: rep[nm] = check_clip(nm, act, None, o["quiet"])
    tot = sum(v["n_issues"] for k, v in rep.items() if not k.startswith("_"))
    print("TOTAL issues %d in %d clips, %.0f s" % (tot, len(rep) - 1, time.time() - t0))
    if o["out"]: json.dump(rep, open(o["out"], "w"), indent=1)

if __name__ == "__main__":
    main()
