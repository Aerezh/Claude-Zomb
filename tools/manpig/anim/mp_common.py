# Shared Man Pig rig helpers + the canonical poses (STALK, FOURS, REAR). Both animators import this
# v2 (2026-12-13, ANIM-A): IK FIX (see ik()) + re-tuned POSES targets; old file kept as mp_common_v1_buggy_ik.py.txt.
# v1 poses put STALK/FOURS feet ~0.11 u (0.23 m) below the floor and left most hand targets unreachable.
# so every clip starts/ends on the same poses. Import with:
#   import sys; sys.path.insert(0, "/tmp/claude-0/s/101741691846/scratchpad/mp/design/bpy"); import mp_common as C
#   arm = C.load("/tmp/claude-0/s/101741691846/scratchpad/mp/setup/manpig_decoded.glb")
# Coordinates: ARMATURE space, Blender axes: +Y forward (Godot -Z), +Z up, +X = his right. Unscaled (1 u = 0.5 m).
# Body bones: rot()/move() in armature space about the bone head. Limbs: ik() (end effector = Foot/Hand HEAD,
# use_tail False, chain 3 = effector's parent+grandparent, i.e. Calf+Thigh / Forearm+Upperarm), then freeze()
# bakes everything to plain local keys and removes constraints. flat() restores a foot's rest orientation.
import bpy, math
from mathutils import Matrix, Vector, Euler
arm = None; P = None; scn = None; REST = {}; ORDER = []; EMP = {}
def load(src):
    global arm, P, scn, REST, ORDER
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.parent is None: bpy.data.objects.remove(o, do_unlink=True)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    scn = bpy.context.scene; scn.render.fps = 30
    P = arm.pose.bones
    for pb in P: pb.rotation_mode = 'QUATERNION'
    upd(); REST = {pb.name: pb.matrix.copy() for pb in P}; ORDER = [pb.name for pb in P]
    arm.animation_data_create()
    return arm
def upd(): bpy.context.view_layer.update()
# THE YAW FIX (v3): the bind mesh is turned ~30 deg to his right of +Y (hip->head 29-31 deg, shoulder line 30 deg).
# Every pose is authored in that frame as before, then the whole body is turned back about the armature origin
# (yawfix(), called by both builders on every built frame) so the body line, the snout and the stance face +Y,
# the direction the game moves and faces him. Travelling clips keep their stride on +Y with mpa_lib.trav2().
YAW = 30.0
YAW_INV3 = Matrix.Rotation(math.radians(-YAW), 3, 'Z')
def yawfix():
    pb = P["Hip"]; pb.matrix = Matrix.Rotation(math.radians(YAW), 4, 'Z') @ pb.matrix; upd()
def reset():
    for pb in P:
        for c in list(pb.constraints): pb.constraints.remove(c)
        pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)  # v2: scale too (pb.matrix writes drift it)
    upd()
def rot(n, axis, deg):
    pb = P[n]; M = pb.matrix.copy(); h = M.translation.copy()
    pb.matrix = Matrix.Translation(h) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-h) @ M
    upd()
def move(n, d):
    pb = P[n]; M = pb.matrix.copy(); M.translation = M.translation + Vector(d); pb.matrix = M; upd()
def target(name, pos):
    e = EMP.get(name)
    if e is None:
        e = bpy.data.objects.new(name, None); scn.collection.objects.link(e); EMP[name] = e
    e.location = Vector(pos); return e
# FIX (ANIM-A, v2): the Calf/Forearm TAILS are NOT at the Foot/Hand heads on this rig (the unweighted
# *Twist01 bones sit between them), so the old Foot/Hand IK (use_tail False) put the CALF/FOREARM tail on the
# target and left the ankle/wrist ~0.11 u short (STALK feet 0.11 u below the floor). The IK now runs on the
# *Twist01 bone (tail = Foot/Hand head, IK-locked so it stays at identity), chain = Twist01+Calf+Thigh /
# Twist01+Forearm+Upperarm, with pole angles calibrated per limb so knees point at their pole and elbows too.
TW = {"L_Foot": "L_CalfTwist01", "R_Foot": "R_CalfTwist01", "L_Hand": "L_ForearmTwist01", "R_Hand": "R_ForearmTwist01"}
POLE_ANG = {"L_Foot": 70, "R_Foot": 70, "L_Hand": 155, "R_Hand": -70}
def ik(eff, pos, pole_pos, pole_ang=None, chain=3):
    b = P[TW[eff]]; b.lock_ik_x = b.lock_ik_y = b.lock_ik_z = True
    c = b.constraints.new('IK'); c.target = target("t_" + eff, pos)
    c.use_tail = True; c.chain_count = chain
    c.pole_target = target("p_" + eff, pole_pos)
    c.pole_angle = math.radians(POLE_ANG[eff] if pole_ang is None else pole_ang)
def freeze():
    upd(); final = {n: P[n].matrix.copy() for n in ORDER}
    for pb in P:
        for c in list(pb.constraints): pb.constraints.remove(c)
    upd()
    for n in ORDER: P[n].matrix = final[n]; upd()
def flat(n, pitch=0.0):
    M = P[n].matrix.copy(); R = Matrix.Rotation(math.radians(pitch), 4, 'X') @ REST[n].to_3x3().to_4x4()
    R.translation = M.translation; P[n].matrix = R; upd()
def legs(lf, rf):
    ik("L_Foot", lf, (lf[0] - 0.05, lf[1] + 0.6, 0.35))
    ik("R_Foot", rf, (rf[0] + 0.05, rf[1] + 0.6, 0.35))
def arms(lh, rh, lpole=None, rpole=None):
    ik("L_Hand", lh, lpole or (lh[0] - 0.3, lh[1] - 0.5, 0.6))
    ik("R_Hand", rh, rpole or (rh[0] + 0.3, rh[1] - 0.5, 0.6))
def key(frame, bones=None):
    for pb in P:
        if bones and pb.name not in bones: continue
        pb.keyframe_insert("rotation_quaternion", frame=frame); pb.keyframe_insert("location", frame=frame)
def finish():
    freeze(); flat("L_Foot"); flat("R_Foot")
# ---- canonical poses (thumbnails: ../poses_a.png) ----
# v2 (ANIM-A): data-driven so clip builders can add offsets to exactly the same construction; targets
# re-tuned for the fixed IK: ankles z 0.131 = foot flat on the floor; wrists placed so the hands/claws
# touch the floor (STALK L hand ~0.01 u, R hand hangs ~0.03 u above; FOURS both ~0.003 u) with every
# target reachable; REAR arms reachable with the elbows opened outward/down (no left arm crossing in front).
POSES = {
    "stalk": dict(hip=(0.03, 0.03, -0.04), spine=(-12, -6, -4), head=10,
                  lf=(-0.17, -0.12, 0.131), rf=(0.09, -0.24, 0.131),
                  lh=(-0.200, 0.254, 0.226), rh=(0.315, 0.026, 0.251), lpole=None, rpole=None),   # AUDIT: were (-0.21, 0.15, 0.222) / (0.25, 0.02, 0.251): L forearm lay against the L thigh/shin, R hand under the R shoulder
    "fours": dict(hip=(0.03, 0.04, -0.13), spine=(-30, -12, -8), head=26,
                  lf=(-0.16, -0.18, 0.131), rf=(0.09, -0.26, 0.131),
                  lh=(-0.26, 0.25, 0.222), rh=(0.33, 0.08, 0.220), lpole=None, rpole=None),   # AUDIT: rh was (0.22, 0.23, 0.180): after the yaw fix the R hand sat under the head (R arm through the mane/cheek)
    "rear":  dict(hip=(0.03, 0.0, 0.06), spine=(26, 10, 4), head=18,
                  lf=(-0.17, -0.10, 0.131), rf=(0.09, -0.20, 0.131),
                  lh=(-0.50, 0.14, 0.70), rh=(0.52, 0.10, 0.70),
                  lpole=(-0.62, -0.1, 0.25), rpole=(0.64, -0.1, 0.25)),
}
def build_pose(d):
    reset(); move("Hip", d["hip"]); w, s1, s2 = d["spine"]
    rot("Waist", 'X', w); rot("Spine01", 'X', s1); rot("Spine02", 'X', s2); rot("Head", 'X', d["head"])
    legs(d["lf"], d["rf"]); arms(d["lh"], d["rh"], d["lpole"], d["rpole"]); finish()
def pose_stalk(): build_pose(POSES["stalk"])
def pose_fours(): build_pose(POSES["fours"])
def pose_rear(): build_pose(POSES["rear"])
def clean_for_export():
    for e in list(EMP.values()): bpy.data.objects.remove(e, do_unlink=True)
    EMP.clear(); arm.animation_data.action = None
    for pb in P:
        for c in list(pb.constraints): pb.constraints.remove(c)
        pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)
    for o in list(bpy.data.objects):          # armature-only clip library
        if o.type != 'ARMATURE': bpy.data.objects.remove(o, do_unlink=True)
def export(dst):
    """The ONE export call both animators use (armature only, every fake-user action = one clip)."""
    clean_for_export()
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animations=True,
        export_animation_mode='ACTIONS', export_force_sampling=True, export_frame_step=1,
        export_anim_single_armature=True, export_reset_pose_bones=True, export_def_bones=False,
        export_optimize_animation_size=False, export_skins=True, export_yup=True, export_morph=False)
