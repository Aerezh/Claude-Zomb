"""
Character animation, made in Blender: an armature built on the game's body
pivots (hips, chest, head, upper/lower arms, thighs/shins: assets/zombies/
walker.json), legs on IK so the feet plant on the ground and stay planted
while the body travels over them, the body posed with key poses on Bezier
curves (contact, down, passing, up), cycles looped with cyclic F-curve
modifiers. Each clip is baked frame by frame into the joint rotations the
game's pivots use (local, in model axes: Godot's x right, y up, -z forward,
as Euler angles the way Node3D.rotation takes them) and the hips' offset from
rest.

    python3 tools/blender/anim.py   -> assets/anim/characters.json

Clips (30 fps):
  idle, shamble, shamble_drag (a dragged right foot), run (the runner's
  sprint), stomp (the brute), grab (two-armed lunge and grab), swipe (a
  one-armed backhand), bite (no arms: a lunge with the teeth); for the
  player's body: walk_gun, run_gun (legs and hips; the arms hold the gun).
A looping clip's "dist" is how far the body travels in one cycle, so the game
can drive it by distance walked and the feet don't slide.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bl  # (imports bpy, which provides mathutils)
from mathutils import Euler, Matrix, Quaternion, Vector

bpy = bl.bpy
ROOT = bl.ROOT
META = json.load(open(os.path.join(ROOT, "assets", "zombies", "walker.json")))
PIV = {k: Vector(v) for k, v in META["pivots"].items()}
PARENT = META["parent"]
JOINTS = ["hips", "chest", "head", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
FPS = 30
ANKLE_Y = 0.085

C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))       # Godot axes -> Blender axes (x, y, z) -> (x, -z, y)


def gv(v):
    return C @ Vector(v)


def godot_rot(x, y, z):
    """A Godot Euler rotation (YXZ, as Node3D.rotation) as a Blender-axes 3x3."""
    q = Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(z, 3, "Z")
    return C @ q @ C.transposed()


# ------------------------------------------------------------------ the rig
def build_rig():
    bl.reset()
    arm = bpy.data.armatures.new("rig")
    ob = bpy.data.objects.new("rig", arm)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    tails = {
        "hips": PIV["chest"], "chest": PIV["head"], "head": PIV["head"] + Vector((0, 0.2, 0)),
        "arm_l": PIV["fore_l"], "fore_l": PIV["fore_l"] + (PIV["fore_l"] - PIV["arm_l"]) * 0.95,
        "arm_r": PIV["fore_r"], "fore_r": PIV["fore_r"] + (PIV["fore_r"] - PIV["arm_r"]) * 0.95,
        "leg_l": PIV["shin_l"], "shin_l": Vector((PIV["shin_l"].x, ANKLE_Y, PIV["shin_l"].z + 0.02)),
        "leg_r": PIV["shin_r"], "shin_r": Vector((PIV["shin_r"].x, ANKLE_Y, PIV["shin_r"].z + 0.02)),
    }
    for j in JOINTS:
        eb = arm.edit_bones.new(j)
        eb.head = gv(PIV[j])
        eb.tail = gv(tails[j])
    for j in JOINTS:
        if j in PARENT:
            arm.edit_bones[j].parent = arm.edit_bones[PARENT[j]]
    bpy.ops.object.mode_set(mode="POSE")
    for pb in ob.pose.bones:
        pb.rotation_mode = "QUATERNION"
    # IK legs: a foot target at each ankle, a pole ahead of each knee
    for sd in ("l", "r"):
        foot = bpy.data.objects.new("foot_" + sd, None)
        bpy.context.collection.objects.link(foot)
        foot.location = gv(tails["shin_" + sd])
        pole = bpy.data.objects.new("pole_" + sd, None)
        bpy.context.collection.objects.link(pole)
        pole.location = gv(PIV["shin_" + sd] + Vector((0, 0, -0.8)))     # (ahead: -z)
        pole["rest"] = list(pole.location)
        c = ob.pose.bones["shin_" + sd].constraints.new("IK")
        c.target = foot
        c.pole_target = pole
        c.chain_count = 2
        c.use_tail = True
    _pick_hinge(ob)
    _pick_pole_angle(ob)
    return ob


def _pick_hinge(ob):
    """Make each knee a hinge: lock the shin's IK twist and its sideways bend
    (which bone axis is which depends on the bone's roll, so try them)."""
    for sd in ("l", "r"):
        pb = ob.pose.bones["shin_" + sd]
        foot = bpy.data.objects["foot_" + sd]
        rest = foot.location.copy()
        best, pick = 1e9, None
        for locks in ((True, False, True), (False, True, True), (True, True, False)):
            pb.lock_ik_x, pb.lock_ik_y, pb.lock_ik_z = locks
            score = 0.0
            for off in ((0, 0.25, -0.1), (0, 0.1, 0.25), (0, 0.3, 0.2)):
                foot.location = rest + gv(off)
                bpy.context.view_layer.update()
                e = local_rots(ob)["shin_" + sd].to_euler("ZXY")
                score += abs(e.y) + abs(e.z) + (0 if e.x < -0.05 else 3)
            if score < best:
                best, pick = score, locks
        pb.lock_ik_x, pb.lock_ik_y, pb.lock_ik_z = pick
        # and it only folds one way (no hyperextending at full stride): find which sign is "back"
        pb.use_ik_limit_x = True
        for lo_, hi_ in ((-2.6, 0.0), (0.0, 2.6)):
            pb.ik_min_x, pb.ik_max_x = lo_, hi_
            foot.location = rest + gv((0, 0.25, 0.1))
            bpy.context.view_layer.update()
            if local_rots(ob)["shin_" + sd].to_euler("ZXY").x < -0.1:
                break
        foot.location = rest
        print("knee", sd, "locks", pick, "score %.3f" % best)


def _pick_pole_angle(ob):
    """The pole angle that keeps each thigh untwisted (it depends on the bones' roll)."""
    for sd in ("l", "r"):
        c = ob.pose.bones["shin_" + sd].constraints[0]
        foot = bpy.data.objects["foot_" + sd]
        rest = foot.location.copy()
        foot.location = rest + gv((0, 0.15, 0))          # bend the knee to test
        best, ba = 1e9, 0.0
        for deg in range(-180, 180, 5):
            c.pole_angle = math.radians(deg)
            bpy.context.view_layer.update()
            r = local_rots(ob)["leg_" + sd]
            e = r.to_euler("ZXY")
            knee = local_rots(ob)["shin_" + sd].to_euler("ZXY")
            # thigh: no twist (y) or splay (z); the knee folds back (negative x)
            score = abs(e.y) + abs(e.z) + (0 if knee.x < 0 else 5)
            if score < best:
                best, ba = score, deg
        c.pole_angle = math.radians(ba)
        foot.location = rest


def local_rots(ob):
    """Each joint's rotation relative to its parent, in Godot axes (a 3x3 per joint)."""
    D = {}
    for j in JOINTS:
        pb = ob.pose.bones[j]
        D[j] = pb.matrix.to_3x3() @ ob.data.bones[j].matrix_local.to_3x3().inverted()
    out = {}
    for j in JOINTS:
        R = D[j] if j not in PARENT else D[PARENT[j]].inverted() @ D[j]
        out[j] = C.transposed() @ R @ C
    return out


# ------------------------------------------------------------------ authoring
class Clip:
    def __init__(self, ob, name, frames, loop, dist=0.0):
        self.ob, self.name, self.frames, self.loop, self.dist = ob, name, frames, loop, dist
        ob.animation_data_create()
        ob.animation_data.action = bpy.data.actions.new(name)
        for sd in ("l", "r"):
            f = bpy.data.objects["foot_" + sd]
            f.animation_data_create()
            f.animation_data.action = bpy.data.actions.new(name + "_foot_" + sd)
        self.ankle = {sd: gv(Vector((PIV["shin_" + sd].x, ANKLE_Y, PIV["shin_" + sd].z + 0.02))) for sd in ("l", "r")}

    def pose(self, t, **joints):
        """Key a pose at normalised time t (0..1): joint=(x, y, z) Godot Euler; hips_off=(x, y, z)."""
        f = 1 + t * self.frames
        for j, e in joints.items():
            if j == "hips_off":
                pb = self.ob.pose.bones["hips"]
                rest = self.ob.data.bones["hips"].matrix_local.to_3x3()
                pb.location = rest.inverted() @ gv(e)
                pb.keyframe_insert("location", frame=f)
                continue
            pb = self.ob.pose.bones[j]
            rest = self.ob.data.bones[j].matrix_local.to_3x3()
            basis = rest.inverted() @ godot_rot(*e) @ rest
            pb.rotation_quaternion = basis.to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=f)

    def foot(self, sd, t, off):
        """Key the ankle at time t, `off` (Godot x, y, z) from its rest."""
        o = bpy.data.objects["foot_" + sd]
        o.location = self.ankle[sd] + gv(off)
        o.keyframe_insert("location", frame=1 + t * self.frames)

    def finish(self):
        acts = [self.ob.animation_data.action] + [bpy.data.objects["foot_" + sd].animation_data.action for sd in ("l", "r")]
        for a in acts:
            for fc in _fcurves(a):
                for k in fc.keyframe_points:
                    k.interpolation = "BEZIER"
                    k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
                if self.loop:
                    fc.modifiers.new("CYCLES")
                fc.update()

    def bake(self):
        sc = bpy.context.scene
        rots = {j: [] for j in JOINTS}
        prev = {}
        hips = []
        n = self.frames if self.loop else self.frames + 1
        rest_h = self.ob.data.bones["hips"].head_local.copy()
        for i in range(n):
            sc.frame_set(1 + i)
            bpy.context.view_layer.update()
            r = local_rots(self.ob)
            for j in JOINTS:
                # Godot's Node3D.rotation (YXZ: the matrix is Ry Rx Rz, which is Blender's "ZXY"),
                # each frame's angles picked continuous with the last (an arm raised overhead doesn't flip)
                e = r[j].to_euler("ZXY", prev[j]) if j in prev else r[j].to_euler("ZXY")
                prev[j] = e
                rots[j].append([round(e.x, 5), round(e.y, 5), round(e.z, 5)])
            d = C.transposed() @ (self.ob.pose.bones["hips"].head - rest_h)
            hips.append([round(d.x, 5), round(d.y, 5), round(d.z, 5)])
        return {"frames": n, "fps": FPS, "loop": self.loop, "dist": round(self.dist, 4), "rot": rots, "hips": hips}


def _fcurves(action):
    """The action's F-curves (Blender 5 keeps them in layers / strips / channel bags)."""
    if hasattr(action, "fcurves") and len(getattr(action, "fcurves", [])):
        return list(action.fcurves)
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for cb in strip.channelbags:
                out.extend(cb.fcurves)
    return out


def clear(ob):
    for sd in ("l", "r"):
        pl = bpy.data.objects["pole_" + sd]
        pl.location = Vector(pl["rest"])
    for pb in ob.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for sd in ("l", "r"):
        f = bpy.data.objects["foot_" + sd]
        f.animation_data_clear() if f.animation_data else None
    ob.animation_data_clear() if ob.animation_data else None


# ------------------------------------------------------------------ gait
def feet_cycle(clip, step, lift, duty, drag=None, toe_y=0.0, width=0.0):
    """In-place feet for a looping gait: each foot planted for `duty` of the
    cycle, sliding back under the body at exactly the body's speed (so in the
    game, driven by distance, it stays put on the ground), then lifting and
    swinging forward. drag: the side whose foot scuffs along the ground."""
    D = clip.dist
    n = 24
    for sd, ph in (("l", 0.0), ("r", 0.5)):
        stance = D * duty
        for i in range(n + 1):
            t = i / n
            u = (t - ph) % 1.0
            if u <= duty:            # planted: from the front of the stride to the back
                z = -stance / 2 + stance * (u / duty)
                y = 0.0
            else:                    # swing: up and forward
                s = (u - duty) / (1.0 - duty)
                z = stance / 2 - stance * (0.5 - 0.5 * math.cos(math.pi * s))
                h = lift * (0.2 if drag == sd else 1.0)
                y = h * math.sin(math.pi * s) ** 0.8
            x = width if sd == "r" else -width
            clip.foot(sd, t, (x, y + toe_y, z))


def gait(ob, name, frames, step, lift, duty, hip_drop, bob, sway, yaw, roll, hunch, arms, head_nod, drag=None, width=0.0, fore=0.3, chest_twist=0.12):
    clip = Clip(ob, name, frames, True, dist=step * 2)
    feet_cycle(clip, step, lift, duty, drag, width=width)
    # body key poses through the cycle (left contact at 0, right contact at 0.5)
    for k in range(9):
        t = k / 8.0
        a = t * math.tau
        sw = math.sin(a)            # + while the left leg swings forward
        bob_k = -math.cos(2 * a)    # down at each contact, up at each passing
        dragk = 1.0 if drag else 0.0
        clip.pose(t,
                  hips_off=(sway * math.sin(a + math.pi / 2), -hip_drop + bob * bob_k * 0.5 - dragk * 0.02 * max(0.0, -math.cos(a)), 0.0),
                  hips=(0.0, yaw * sw, roll * math.cos(a)),
                  chest=(hunch + 0.04 * bob_k, -chest_twist * sw, -roll * 0.6 * math.cos(a)),
                  head=(-hunch * 0.5 + head_nod * math.cos(2 * a + 0.6), 0.06 * sw, roll * 0.4 * math.cos(a)),
                  **arms(a))
    clip.finish()
    return clip


def zombie_arms(reach, swing, spread=0.12, fore=0.3, lag=0.7):
    def f(a):
        return {"arm_l": (reach + swing * math.sin(a + lag), 0.0, -spread), "arm_r": (reach - swing * math.sin(a + lag), 0.0, spread),
                "fore_l": (fore + 0.08 * math.sin(a + lag + 0.5), 0.0, 0.0), "fore_r": (fore + 0.08 * math.sin(a + lag + 2.0), 0.0, 0.0)}
    return f


def pump_arms(a):
    s = math.sin(a)
    return {"arm_l": (-1.0 * s + 0.35, 0.0, -0.22), "arm_r": (1.0 * s + 0.35, 0.0, 0.22),
            "fore_l": (1.25 + 0.25 * s, 0.0, 0.0), "fore_r": (1.25 - 0.25 * s, 0.0, 0.0)}


def hang_arms(a):
    s = math.sin(a)
    return {"arm_l": (0.55 - 0.22 * s, 0.0, -0.32), "arm_r": (0.55 + 0.22 * s, 0.0, 0.32),
            "fore_l": (0.35, 0.0, 0.0), "fore_r": (0.35, 0.0, 0.0)}


def gun_arms(a):
    return {"arm_l": (0.0, 0.0, 0.0), "arm_r": (0.0, 0.0, 0.0), "fore_l": (0.0, 0.0, 0.0), "fore_r": (0.0, 0.0, 0.0)}


# ------------------------------------------------------------------ one-shots
def planted(clip, frames_t, l=(0, 0, -0.08), r=(0, 0, 0.12)):
    for t in frames_t:
        clip.foot("l", t, l)
        clip.foot("r", t, r)


def idle(ob):
    clip = Clip(ob, "idle", 72, True)
    planted(clip, (0.0, 0.5, 1.0), (-0.02, 0, -0.06), (0.03, 0, 0.1))
    for k in range(5):
        t = k / 4.0
        a = t * math.tau
        clip.pose(t, hips_off=(0.03 * math.sin(a), -0.05 + 0.008 * math.cos(2 * a), 0.0),
                  hips=(0.0, 0.05 * math.sin(a), -0.04 * math.sin(a)),
                  chest=(-0.1 + 0.03 * math.cos(2 * a), -0.05 * math.sin(a), 0.05 * math.sin(a)),
                  head=(0.12 + 0.05 * math.sin(a + 1.0), 0.15 * math.sin(a * 0.5 + 0.3), 0.08 * math.sin(a)),
                  arm_l=(1.05 + 0.06 * math.sin(a + 0.4), 0.0, -0.1), arm_r=(1.1 + 0.06 * math.sin(a + 2.0), 0.0, 0.12),
                  fore_l=(0.35, 0.0, 0.0), fore_r=(0.42, 0.0, 0.0))
    clip.finish()
    return clip


def grab(ob):
    # 0.75 s; the hands close on you at 55%
    clip = Clip(ob, "grab", 22, False)
    planted(clip, (0.0, 0.3, 0.55, 1.0), (0, 0, -0.1), (0, 0, 0.15))
    clip.foot("l", 0.45, (0, 0.05, -0.25))
    clip.foot("l", 0.6, (0, 0, -0.32))
    clip.foot("l", 1.0, (0, 0, -0.3))
    keys = [  # t, hips_off, chest, head, arms (l, r), fores
        (0.0, (0, -0.05, 0), (-0.1, 0, 0), (0.1, 0, 0), (1.15, 1.2), (0.35, 0.4)),
        (0.3, (0, -0.02, 0.06), (0.32, 0.08, 0), (0.3, 0, 0), (2.7, 2.6), (0.5, 0.45)),       # rears back, arms up
        (0.5, (0, -0.1, -0.1), (-0.55, -0.05, 0), (-0.25, 0, 0), (1.9, 1.95), (0.15, 0.1)),   # lunges, arms come down
        (0.58, (0, -0.12, -0.14), (-0.62, 0, 0), (-0.3, 0, 0), (1.45, 1.5), (0.55, 0.6)),     # grabs: hands close in
        (0.8, (0, -0.09, -0.1), (-0.4, 0.05, 0), (-0.1, 0, 0), (1.35, 1.4), (0.75, 0.7)),     # drags you in
        (1.0, (0, -0.05, 0), (-0.1, 0, 0), (0.1, 0, 0), (1.15, 1.2), (0.35, 0.4)),
    ]
    for t, h, c, hd, a, f in keys:
        clip.pose(t, hips_off=h, hips=(c[0] * 0.15, 0, 0), chest=c, head=hd, arm_l=(a[0], 0, -0.25), arm_r=(a[1], 0, 0.25),
                  fore_l=(f[0], 0, 0), fore_r=(f[1], 0, 0))
    clip.finish()
    return clip


def swipe(ob):
    clip = Clip(ob, "swipe", 22, False)
    planted(clip, (0.0, 0.4, 0.7, 1.0), (0, 0, -0.1), (0, 0, 0.15))
    keys = [  # t, chest (x, y twist), arm_r (x, z), fore_r, arm_l
        (0.0, (-0.1, 0.0), (1.2, 0.15), 0.4, 1.15),
        (0.35, (0.05, 0.55), (1.45, 1.0), 0.9, 1.0),    # winds up: twisted away, arm cocked back and out
        (0.55, (-0.35, -0.5), (1.4, -0.6), 0.2, 0.9),   # the backhand comes across
        (0.7, (-0.3, -0.6), (1.1, -0.8), 0.35, 0.95),
        (1.0, (-0.1, 0.0), (1.2, 0.15), 0.4, 1.15),
    ]
    for t, c, ar, fr, al in keys:
        clip.pose(t, hips_off=(0, -0.05 - 0.03 * (1 if 0.3 < t < 0.8 else 0), 0), hips=(0, c[1] * 0.3, 0), chest=(c[0], c[1], 0),
                  head=(0.1, -c[1] * 0.4, 0), arm_r=(ar[0], 0, ar[1]), fore_r=(fr, 0, 0), arm_l=(al, 0, -0.15), fore_l=(0.4, 0, 0))
    clip.finish()
    return clip


def bite(ob):
    clip = Clip(ob, "bite", 22, False)
    planted(clip, (0.0, 0.5, 1.0), (0, 0, -0.1), (0, 0, 0.15))
    clip.foot("l", 0.45, (0, 0.04, -0.2))
    clip.foot("l", 0.6, (0, 0, -0.28))
    clip.foot("l", 1.0, (0, 0, -0.25))
    for t, h, c, hd in [(0.0, (0, -0.05, 0), -0.2, 0.0), (0.35, (0, -0.02, 0.05), 0.15, 0.25),
                        (0.55, (0, -0.12, -0.15), -0.75, -0.45), (0.7, (0, -0.1, -0.12), -0.65, -0.3), (1.0, (0, -0.05, 0), -0.2, 0.0)]:
        clip.pose(t, hips_off=h, chest=(c, 0, 0), head=(hd, 0, 0), arm_l=(0.1, 0, -0.1), arm_r=(0.1, 0, 0.1), fore_l=(0.1, 0, 0), fore_r=(0.1, 0, 0))
    clip.finish()
    return clip



# ------------------------------------------------------------------ contorted zombie gaits
# What makes the dead move wrong: nothing is symmetric (a shoulder dropped, the
# torso bent to one side and twisted, one arm reaching and the other hanging
# dead), the rhythm is broken (uneven steps, a foot that scuffs and drags, a
# hip that hikes), and the heavy parts lag: the head drops a beat after each
# footfall and lolls, dead arms swing late like pendulums, the body lurches.

def _wrap(d):
    return (d + 0.5) % 1.0 - 0.5


def _imp(t, c, delay=0.03, w=0.06):
    """A jolt just after contact c (both in cycle time): 0..1."""
    d = (t - c - delay) % 1.0
    if d > 0.5:
        d -= 1.0
    return math.exp(-(d / w) ** 2)


def _sag(t, c, rise=0.06, fall=0.3):
    """Weak legs taking the weight: after contact c the hips sink fast (the knee gives)
    and only slowly push back up. 0..1."""
    d = (t - c) % 1.0
    if d < rise:
        return math.sin(0.5 * math.pi * d / rise)
    if d < rise + fall:
        u = (d - rise) / fall
        return 0.5 + 0.5 * math.cos(math.pi * u)
    return 0.0


def _zfoot(f, sd, D, t):
    """Where a gait's foot is at cycle time t: (x, y, z) from its rest ankle. f: that foot's
    settings (ph, duty, lift, drag, x, arc, cross); D: the distance travelled a cycle."""
    stance = D * f["duty"]
    u = (t - f["ph"]) % 1.0
    x = f.get("x", 0.0)
    if u <= f["duty"]:
        z = -stance / 2 + stance * (u / f["duty"])
        y = 0.0
    else:
        s = (u - f["duty"]) / (1.0 - f["duty"])
        if f.get("drag"):
            # it barely lifts: the toe scuffs along, swung round in an arc
            e = s * s * (3 - 2 * s)
            z = stance / 2 - stance * e
            y = f["lift"] * 0.3 * math.sin(math.pi * s)
            x += f.get("arc", 0.06) * math.sin(math.pi * s)
        else:
            e = 0.5 - 0.5 * math.cos(math.pi * s)
            z = stance / 2 - stance * e
            y = f["lift"] * math.sin(math.pi * s) ** 0.7
            x += f.get("arc", 0.0) * math.sin(math.pi * s)
    # sloppy placement: it lands a little crossed toward the other foot (scissoring)
    # and stays there through the stance
    x += f.get("cross", 0.0) * (1.0 if sd == "l" else -1.0)
    return (x, y, z)


def zfeet(clip, feet):
    n = 32
    for sd, f in feet.items():
        for i in range(n + 1):
            t = i / n
            clip.foot(sd, t, _zfoot(f, sd, clip.dist, t))


# The long stride: the walking gaits' steps are this much longer than the old 0.44-0.56 m
# (a cycle of 1.2-1.5 m, about one a second at 1.4 m/s, two at 2.8; the old short steps made a
# patter of 4-5 a second at the late waves' speeds). The swinging foot clears the ground
# higher and the arms swing wider to go with it; the legs are kept within reach by the guard.
STRIDE = 1.35
LIFT_K = 1.15
ARM_K = 1.2
# The leg-reach guard: a leg may stretch to at most this much of its length (hip pivot to
# ankle), so the knee keeps a bend and never locks straight or pops. Where a foot planted far
# ahead or behind would need more, the hips dip (at the double support of a long step, like
# a walker's pelvis riding a little lower between its feet).
REACH = 0.95
LEG_THIGH = (PIV["shin_l"] - PIV["leg_l"]).length
LEG_SHIN = (Vector((0.0, ANKLE_Y, 0.02)) - Vector((0.0, PIV["shin_l"].y, 0.0))).length


def _reach_dip(pose, sd, off):
    """How far the hips must drop so leg sd reaches its foot at `off` within REACH."""
    hx, hy, hz = pose["hips"]
    R = Matrix.Rotation(hy, 3, "Y") @ Matrix.Rotation(hx, 3, "X") @ Matrix.Rotation(hz, 3, "Z")
    hip = PIV["hips"] + Vector(pose["hips_off"]) + R @ (PIV["leg_" + sd] - PIV["hips"])
    ank = Vector((PIV["shin_" + sd].x, ANKLE_Y, PIV["shin_" + sd].z + 0.02)) + Vector(off)
    v = hip - ank
    r = REACH * (LEG_THIGH + LEG_SHIN)
    h2 = v.x * v.x + v.z * v.z
    if h2 >= r * r:
        return v.y
    return max(0.0, v.y - math.sqrt(r * r - h2))


def zgait(ob, name, frames, step, feet, body, n=24):
    """A contorted cycle. feet: {"l"/"r": ph, duty, lift, drag, x, arc}. body: the posture
    (biases), the motion (amplitudes) and the lags; see the variants below."""
    feet = {sd: dict(f, lift=f["lift"] * LIFT_K) for sd, f in feet.items()}
    clip = Clip(ob, name, frames, True, dist=step * 2)
    zfeet(clip, feet)
    # knees: knock-kneed (pointing in), bowed (out) or one splayed, by moving each IK pole
    for sd, sg in (("l", 1.0), ("r", -1.0)):
        pl = bpy.data.objects["pole_" + sd]
        pl.location = Vector(pl["rest"]) + gv((sg * feet[sd].get("knee_in", 0.0), 0.0, 0.0))
    cl, cr = feet["l"]["ph"], feet["r"]["ph"]
    b = body
    # The pelvis rocks over each stance leg (roll), but the spine counters it so the chest
    # stays over the hips ("counter" 1: the chest's own roll undoes the pelvis's; the head
    # counters a little more). Leaning with the pelvis instead tipped the whole upper body
    # side to side like an inverted pendulum: a waddle, the head swinging 15-35 cm a stride.
    # The crookedness (roll_bias, lean_bias, the head's set) is the posture and stays.

    def body_pose(t):
        a = math.tau * (t - cl)
        il, ir = _imp(t, cl), _imp(t, cr)
        hl, hr = _imp(t, cl, 0.09, 0.08), _imp(t, cr, 0.09, 0.08)       # the head, a beat later
        hips_y = -b["drop"] - b["bob"] * (b.get("bob_l", 1.0) * il + b.get("bob_r", 1.0) * ir)
        # the knees give under it on each footfall (the IK legs bend to follow)
        hips_y -= b.get("sag", 0.0) * (b.get("sag_l", 1.0) * _sag(t, cl) + b.get("sag_r", 1.0) * _sag(t, cr))
        hroll = b["roll"] * math.sin(a + 0.4)
        pose = {
            "hips_off": (b["sway"] * -math.sin(a - 0.6), hips_y, -b.get("lurch", 0.0) * (il + ir)),
            "hips": (b.get("hips_x", 0.0), b["yaw"] * math.sin(a), b.get("roll_bias", 0.0) + hroll),
            "chest": (b["hunch"] + b.get("jolt", 0.06) * (il + ir) + b.get("chest_x_amp", 0.0) * math.sin(2 * a),
                      b.get("twist_bias", 0.0) - b["twist"] * math.sin(a + b.get("chest_lag", 0.5)),
                      b.get("lean_bias", 0.0) + b.get("lean", 0.05) * math.sin(a + b.get("chest_lag", 0.5)) - b.get("counter", 1.0) * hroll),
            "head": (b["head"][0] + b.get("nod", 0.1) * (hl + hr) + b.get("head_x_amp", 0.0) * math.sin(2 * a + 1.0),
                     b["head"][1] + b.get("loll", 0.1) * math.sin(a - 1.3),
                     b["head"][2] + b.get("loll", 0.1) * b.get("loll_z", 0.4) * math.sin(a - 1.6) - b.get("head_counter", 0.2) * hroll),
        }
        for sd, sg in (("l", 1.0), ("r", -1.0)):
            A = b["arm_" + sd]       # base (x, y, z), swing, swing_z, lag, fore base, fore swing, jolt
            ph = a * sg + A.get("lag", 0.8)
            pose["arm_" + sd] = (A["base"][0] + ARM_K * A.get("swing", 0.1) * math.sin(ph) + A.get("jolt", 0.08) * (il + ir),
                                 A["base"][1] + A.get("swing_y", 0.0) * math.sin(ph + 0.7),
                                 A["base"][2] + A.get("swing_z", 0.0) * math.sin(ph + 0.4))
            pose["fore_" + sd] = (max(0.0, A.get("fore", 0.3) + ARM_K * A.get("fore_swing", 0.08) * math.sin(ph + 0.9) + A.get("fore_jolt", 0.1) * (il + ir)), 0.0, 0.0)
        return pose

    # the reach guard, on a fine grid: the deepest dip needed within a key's spacing either side
    # (so the curve through the keys stays within reach too), eased by a raised-cosine window as
    # wide, so the hips' height has no corners or flats where a dip starts and ends
    m = 8
    need = []
    for i in range(n * m):
        t = i / (n * m)
        p = body_pose(t)
        need.append(max(_reach_dip(p, sd, _zfoot(feet[sd], sd, clip.dist, t)) for sd in ("l", "r")))
    N = n * m
    deep = [max(need[(i + j) % N] for j in range(-m, m + 1)) for i in range(N)]
    win = [1.0 + math.cos(math.pi * j / (m + 1)) for j in range(-m, m + 1)]
    for k in range(n + 1):
        t = k / n
        pose = body_pose(t)
        dip = sum(w * deep[(k * m + j) % N] for w, j in zip(win, range(-m, m + 1))) / sum(win)
        if dip > 0.0:
            x, y, z = pose["hips_off"]
            pose["hips_off"] = (x, y - dip, z)
        clip.pose(t, **pose)
    clip.finish()
    return clip

# the shambles: three different wrongnesses (each also mirrored in the game)
# (The rhythmic motion is kept small: the pelvis's sideways shift (sway) a few cm, its roll,
# yaw and the chest's twist a few degrees. The game plays these cycles at 1.2-2.5 a second,
# and the loose flop springs on the chest and head pick up whatever rocks at that beat: at
# twice these amplitudes every walker waddled. The wrongness is in the biases and the timing.
# With the long stride (STRIDE) the beat is slower, 0.9-2.5 a second, right where those springs
# swing most, so the pelvis's yaw and the chest's lean are cut again (x0.75, x0.5) and the
# springs damped more (scripts/enemy.gd FLOP_Z); the stances are shorter in time (duty) and the
# hips sit a little lower (drop) so the longer step stays within the legs' reach.)
SHAMBLE_A = dict(   # the reacher: bent to one side, head lolled over, the arms reaching unevenly
    feet={"l": dict(ph=0.0, duty=0.6, lift=0.09, x=0.01, knee_in=0.45, cross=0.04), "r": dict(ph=0.56, duty=0.57, lift=0.06, x=0.0, arc=0.03, knee_in=0.2)},
    body=dict(drop=0.085, bob=0.04, bob_r=1.4, sag=0.045, sag_r=1.4, sway=0.026, yaw=0.06, roll=0.055, roll_bias=0.05, hunch=-0.3, twist=0.07,
              twist_bias=0.12, lean=0.009, lean_bias=0.16, jolt=0.08, head=(0.22, -0.18, -0.34), nod=0.18, loll=0.14,
              arm_l=dict(base=(1.45, -0.15, -0.12), swing=0.1, lag=1.1, fore=0.3, fore_swing=0.12, jolt=0.1),
              arm_r=dict(base=(1.0, 0.45, 0.22), swing=0.18, swing_z=0.08, lag=1.6, fore=0.85, fore_swing=0.2, jolt=0.14)))
SHAMBLE_B = dict(   # the lurcher: pitched over and twisted, one arm dead and swinging, the other clawing
    feet={"l": dict(ph=0.0, duty=0.58, lift=0.07, x=0.03, arc=0.02, knee_in=0.55), "r": dict(ph=0.53, duty=0.6, lift=0.08, x=-0.03, knee_in=0.55, cross=0.05)},
    body=dict(drop=0.09, bob=0.05, bob_l=1.3, sag=0.05, sag_l=1.5, sway=0.034, yaw=0.075, roll=0.075, roll_bias=-0.04, hunch=-0.48, twist=0.08,
              twist_bias=-0.28, lean=0.012, lean_bias=-0.08, jolt=0.1, lurch=0.015, head=(0.55, 0.12, 0.26), nod=0.22, loll=0.12,
              head_x_amp=0.05,
              arm_l=dict(base=(0.95, 0.25, -0.2), swing=0.3, swing_y=0.15, lag=0.9, fore=0.7, fore_swing=0.35, jolt=0.2),
              arm_r=dict(base=(0.12, 0.0, 0.14), swing=0.42, swing_z=0.1, lag=2.2, fore=0.08, fore_swing=0.06, fore_jolt=0.18, jolt=0.25)))
SHAMBLE_DRAG = dict(   # the dragger: the right leg dead, scuffed round, the hip hiked; leaning on the good side
    feet={"l": dict(ph=0.0, duty=0.72, lift=0.1, x=0.0, knee_in=0.3), "r": dict(ph=0.6, duty=0.5, lift=0.06, x=0.07, drag=True, arc=0.16, knee_in=-0.6)},
    body=dict(drop=0.09, bob=0.07, bob_r=2.2, sag=0.04, sag_r=1.8, sway=0.044, yaw=0.0825, roll=0.1, roll_bias=0.12, hunch=-0.4, twist=0.08,
              twist_bias=0.28, lean=0.018, lean_bias=0.32, jolt=0.12, lurch=0.02, head=(0.3, 0.2, 0.22), nod=0.25, loll=0.1,
              arm_l=dict(base=(1.25, -0.1, -0.25), swing=0.12, lag=1.0, fore=0.45, fore_swing=0.15, jolt=0.12),
              arm_r=dict(base=(0.85, 0.35, 0.28), swing=0.22, swing_z=0.1, lag=1.7, fore=0.9, fore_swing=0.2, jolt=0.2)))
RUN = dict(         # the runner: frantic and pitched forward, arms flailing out of step, stumbling
    feet={"l": dict(ph=0.0, duty=0.36, lift=0.26, x=0.0, arc=0.03, knee_in=0.3), "r": dict(ph=0.47, duty=0.4, lift=0.2, x=0.02, knee_in=0.15)},
    body=dict(drop=0.1, bob=0.07, bob_l=1.2, sag=0.03, sway=0.028, yaw=0.1, roll=0.055, roll_bias=0.04, hunch=-0.5, twist=0.13,
              twist_bias=0.1, lean=0.03, lean_bias=0.08, jolt=0.12, head=(0.45, -0.1, -0.2), nod=0.2, loll=0.16, head_x_amp=0.08,
              arm_l=dict(base=(0.9, -0.3, -0.35), swing=1.0, swing_y=0.3, swing_z=0.15, lag=0.6, fore=1.0, fore_swing=0.4, jolt=0.2),
              arm_r=dict(base=(1.2, 0.4, 0.4), swing=0.8, swing_y=0.25, swing_z=0.2, lag=1.4, fore=0.7, fore_swing=0.5, jolt=0.25)))
FALL = dict(        # the faller: pitched so far over every step is catching a fall: one foot comes
    # quick after the other (a broken step-step... hang rhythm), the head hanging, both arms
    # dead weight swinging late behind the lurches (film and game references: hip-led, the
    # limbs following like dead weight, weight landing at the wrong moment)
    feet={"l": dict(ph=0.0, duty=0.62, lift=0.07, x=0.02, arc=0.02, knee_in=0.35), "r": dict(ph=0.36, duty=0.55, lift=0.05, x=-0.02, arc=0.04, knee_in=0.5)},
    body=dict(drop=0.1, bob=0.06, bob_r=1.5, sag=0.05, sag_r=1.3, sway=0.028, yaw=0.0525, roll=0.065, roll_bias=0.06, hunch=-0.62, twist=0.06,
              twist_bias=-0.1, lean=0.0105, lean_bias=0.1, jolt=0.16, lurch=0.045, head=(0.62, 0.08, 0.3), nod=0.3, loll=0.16,
              arm_l=dict(base=(0.18, 0.0, -0.1), swing=0.45, swing_z=0.08, lag=2.4, fore=0.12, fore_swing=0.1, jolt=0.3, fore_jolt=0.2),
              arm_r=dict(base=(0.3, 0.1, 0.12), swing=0.38, swing_z=0.1, lag=2.0, fore=0.22, fore_swing=0.12, jolt=0.26, fore_jolt=0.18)))
STOMP = dict(       # the brute: lumbering and heavy, rolling side to side, one arm hanging and dragging
    # (low, rolling steps: weight, not stomping, which reads as comic)
    feet={"l": dict(ph=0.0, duty=0.6, lift=0.075, x=-0.05, arc=0.05, knee_in=-0.4), "r": dict(ph=0.52, duty=0.58, lift=0.08, x=0.05, arc=0.05, knee_in=-0.4)},
    body=dict(drop=0.1, bob=0.07, sag=0.03, sway=0.04, yaw=0.06, roll=0.09, roll_bias=-0.03, hunch=-0.16, twist=0.06, twist_bias=0.1,
              lean=0.03, lean_bias=0.06, jolt=0.1, head=(0.28, 0.0, 0.12), nod=0.2, loll=0.08,
              arm_l=dict(base=(0.7, -0.2, -0.38), swing=0.3, lag=1.4, fore=0.5, fore_swing=0.2, jolt=0.15),
              arm_r=dict(base=(0.25, 0.3, 0.45), swing=0.38, swing_z=0.12, lag=2.0, fore=0.25, fore_swing=0.15, jolt=0.25)))


def zidle(ob, name, cfg):
    """Standing wrong: the weight sunk on one leg, twisted, the head lolling slowly,
    and every so often a jerk runs through it."""
    clip = Clip(ob, name, 90, True)
    planted(clip, (0.0, 0.5, 1.0), (-0.04, 0, -0.07), (0.05, 0, 0.12))
    for k in range(13):
        t = k / 12.0
        a = math.tau * t
        jerk = math.exp(-((t - 0.62) / 0.03) ** 2)       # one spasm a loop
        clip.pose(t, hips_off=(0.035 * math.sin(a) + cfg["shift"], -0.07 + 0.01 * math.cos(2 * a), 0.0),
                  hips=(0.0, 0.06 * math.sin(a), cfg["roll"] + 0.04 * math.sin(a)),
                  chest=(cfg["hunch"] + 0.04 * math.cos(2 * a) - 0.12 * jerk, cfg["twist"] - 0.06 * math.sin(a) + 0.2 * jerk, cfg["lean"] + 0.05 * math.sin(a)),
                  head=(cfg["head"][0] + 0.08 * math.sin(a + 1.0) + 0.25 * jerk, cfg["head"][1] + 0.25 * math.sin(a * 0.5 + 0.3) - 0.4 * jerk,
                        cfg["head"][2] + 0.1 * math.sin(a) + 0.2 * jerk),
                  arm_l=(cfg["al"][0] + 0.07 * math.sin(a + 0.4) + 0.3 * jerk, 0.0, cfg["al"][1]),
                  arm_r=(cfg["ar"][0] + 0.07 * math.sin(a + 2.0), 0.15, cfg["ar"][1] - 0.15 * jerk),
                  fore_l=(cfg["fl"] + 0.25 * jerk, 0.0, 0.0), fore_r=(cfg["fr"], 0.0, 0.0))
    clip.finish()
    return clip


def zgrab(ob):
    """The lunge: it rears and twists back, throws itself forward a step, the hands
    clawing in one after the other (the left first), head jutting for the bite, then
    drags you in and sags back."""
    clip = Clip(ob, "grab", 22, False)
    planted(clip, (0.0, 0.3), (0, 0, -0.1), (0, 0, 0.15))
    clip.foot("l", 0.42, (0.0, 0.08, -0.28))
    clip.foot("l", 0.52, (0.0, 0.0, -0.38))
    clip.foot("l", 1.0, (0.0, 0.0, -0.36))
    clip.foot("r", 0.55, (0.0, 0.0, 0.15))
    clip.foot("r", 0.75, (0.03, 0.02, 0.05))
    clip.foot("r", 1.0, (0.03, 0.0, 0.0))
    keys = [  # t, hips_off, chest, head, arm_l, arm_r, fore_l, fore_r
        (0.0, (0, -0.07, 0), (-0.3, 0.1, 0.12), (0.2, -0.1, -0.2), (1.2, 0, -0.15), (1.0, 0.3, 0.2), 0.35, 0.8),
        (0.28, (0, -0.03, 0.08), (0.28, -0.35, -0.05), (-0.25, 0.2, 0.1), (2.5, 0.0, -0.35), (2.25, 0.0, 0.35), 0.9, 1.1),
        (0.46, (0, -0.13, -0.16), (-0.7, 0.3, 0.12), (-0.45, -0.15, -0.15), (1.7, 0.1, -0.15), (2.0, 0.0, 0.25), 0.15, 0.6),
        (0.56, (0, -0.15, -0.2), (-0.78, 0.2, 0.08), (-0.55, -0.1, -0.2), (1.35, 0.15, -0.05), (1.6, 0.1, 0.1), 0.6, 0.2),
        (0.7, (0, -0.12, -0.16), (-0.6, -0.1, 0.05), (-0.35, 0.15, -0.1), (1.25, 0.2, 0.05), (1.3, -0.15, 0.0), 0.95, 0.85),
        (0.86, (0, -0.09, -0.1), (-0.42, -0.05, 0.1), (-0.05, 0.05, -0.15), (1.2, 0.05, -0.1), (1.1, 0.2, 0.15), 0.6, 0.7),
        (1.0, (0, -0.07, 0), (-0.3, 0.1, 0.12), (0.2, -0.1, -0.2), (1.2, 0, -0.15), (1.0, 0.3, 0.2), 0.35, 0.8),
    ]
    for t, h, c, hd, al, ar, fl, fr in keys:
        clip.pose(t, hips_off=h, hips=(c[0] * 0.15, c[1] * 0.3, 0), chest=c, head=hd, arm_l=al, arm_r=ar, fore_l=(fl, 0, 0), fore_r=(fr, 0, 0))
    clip.finish()
    return clip


def zswipe(ob):
    clip = Clip(ob, "swipe", 22, False)
    planted(clip, (0.0, 0.35, 0.7, 1.0), (0, 0, -0.12), (0, 0, 0.16))
    keys = [  # t, chest (x, y, z), head (x, y, z), arm_r (x, y, z), fore_r, arm_l
        (0.0, (-0.25, 0.0, 0.1), (0.2, 0.0, -0.2), (1.1, 0.2, 0.2), 0.6, 1.1),
        (0.34, (0.05, 0.7, -0.12), (0.0, -0.45, 0.15), (1.45, 0.4, 1.1), 1.2, 0.9),    # winds right round, the arm cocked back and out
        (0.5, (-0.5, -0.65, 0.15), (-0.3, 0.4, -0.2), (1.4, -0.3, -0.7), 0.15, 0.8),    # the backhand whips across
        (0.62, (-0.45, -0.8, 0.2), (-0.2, 0.5, -0.25), (1.0, -0.4, -0.95), 0.4, 0.85),  # over-rotated: it nearly falls with it
        (0.82, (-0.35, -0.3, 0.15), (0.05, 0.2, -0.2), (1.0, 0.0, -0.2), 0.6, 1.0),
        (1.0, (-0.25, 0.0, 0.1), (0.2, 0.0, -0.2), (1.1, 0.2, 0.2), 0.6, 1.1),
    ]
    for t, c, hd, ar, fr, al in keys:
        clip.pose(t, hips_off=(0, -0.07 - 0.04 * (1 if 0.3 < t < 0.8 else 0), 0), hips=(0, c[1] * 0.35, 0), chest=c, head=hd,
                  arm_r=ar, fore_r=(fr, 0, 0), arm_l=(al, -0.1, -0.2), fore_l=(0.5, 0, 0))
    clip.finish()
    return clip


def main():
    ob = build_rig()
    makers = [
        lambda: zidle(ob, "idle", dict(shift=0.03, roll=0.07, hunch=-0.28, twist=0.15, lean=0.12, head=(0.25, -0.15, -0.3),
                                       al=(1.0, -0.12), ar=(0.55, 0.2), fl=0.4, fr=0.7)),
        # (steps of 0.6-0.76 m, a cycle of 1.2-1.5 m; the runner's 1.15 m: the walkers move at 1.4-3.3 m/s
        # and the gait is driven by distance, so the old ~0.5 m steps made a frantic patter of 4-5 steps a second)
        lambda: zgait(ob, "shamble", 46, 0.52 * STRIDE, SHAMBLE_A["feet"], SHAMBLE_A["body"]),
        lambda: zgait(ob, "shamble_b", 48, 0.5 * STRIDE, SHAMBLE_B["feet"], SHAMBLE_B["body"]),
        lambda: zgait(ob, "shamble_drag", 52, 0.44 * STRIDE, SHAMBLE_DRAG["feet"], SHAMBLE_DRAG["body"]),
        lambda: zgait(ob, "shamble_fall", 44, 0.47 * STRIDE, FALL["feet"], FALL["body"]),
        lambda: zgait(ob, "run", 20, 0.85 * STRIDE, RUN["feet"], RUN["body"]),
        lambda: zgait(ob, "stomp", 48, 0.56 * STRIDE, STOMP["feet"], STOMP["body"]),
        lambda: zgrab(ob),
        lambda: zswipe(ob),
        lambda: bite(ob),
        lambda: gait(ob, "walk_gun", 34, 0.55, 0.11, 0.6, 0.03, 0.035, 0.025, 0.1, 0.05, 0.0, gun_arms, 0.02),
        lambda: gait(ob, "run_gun", 22, 0.95, 0.2, 0.38, 0.06, 0.05, 0.02, 0.14, 0.05, -0.1, gun_arms, 0.03),
    ]
    out = {"joints": JOINTS, "rest_hips": list(PIV["hips"]), "leg": round((PIV["hips"].y - ANKLE_Y), 4), "clips": {}}
    for mk in makers:
        clear(ob)
        clip = mk()
        out["clips"][clip.name] = clip.bake()
        print("baked", clip.name, clip.frames, "frames")
    p = os.path.join(ROOT, "assets", "anim", "characters.json")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    tmp = p + ".tmp"
    json.dump(out, open(tmp, "w"), separators=(",", ":"))
    os.replace(tmp, p)
    print("wrote", os.path.relpath(p, ROOT))


if __name__ == "__main__":
    main()
